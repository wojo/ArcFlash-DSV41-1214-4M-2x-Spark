#!/usr/bin/env python3
"""Exercise the 1214 launcher in a temporary tree with no local configuration or devices."""
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class PoolSettingsTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        (self.root / "scripts").mkdir()
        for f in ("start.sh", "scripts/config.sh", "scripts/nodes.sh", "scripts/banner.sh",
                  "scripts/memavail.sh"):
            shutil.copy2(ROOT / f, self.root / f)
        # No SSH, Docker daemon or RDMA hardware. Keep the real preflight,
        # environment construction and command formatting for both ranks.
        with (self.root / "scripts/nodes.sh").open("a") as f:
            f.write("""
detect_links() {
    MASTER_ADDR=192.0.2.1
    NODE_DEV=(port0 port1)
    NODE_HCAS=(rail0 rail1)
    NODE_GID=(1 2)
}
""")
        for name in ("ssh", "docker"):
            path = self.root / name
            path.write_text("#!/bin/sh\nexit 1\n")
            path.chmod(0o700)

        if not shutil.which("flock"):
            # macOS has the same advisory lock in the standard library, without the Linux CLI.
            lock = self.root / "flock"
            lock.write_text("""#!/usr/bin/env python3
import fcntl, sys
assert sys.argv[1:] == ["-n", "8"]
fcntl.flock(8, fcntl.LOCK_EX | fcntl.LOCK_NB)
""")
            lock.chmod(0o700)

    def launch(self, **settings):
        env = dict(PATH=f"{self.root}:{os.environ['PATH']}", HOME=str(self.root),
                   DRY_RUN="1", IMAGE="mock", PREPARE="0", VISION="0", SPARK_ATTIC="0", **settings)
        return subprocess.run(["bash", "start.sh"], env=env, cwd=self.root, capture_output=True,
                              text=True, timeout=15)

    def test_wave_defaults_and_rollbacks_on_both_ranks(self):
        for profile in ("quality", "rb-quality", "turbo", "sprint", "balanced", "strict"):
            wide = profile in ("quality", "rb-quality")
            epi = True
            for rollback in (False, True):
                with self.subTest(profile=profile, rollback=rollback):
                    overrides = dict(DS_HEAD2_WIDE3="0", X3LD_T8="0") if rollback else {}
                    result = self.launch(WORKER="test-peer", PROFILE=profile, **overrides)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    commands = [shlex.split(s) for s in result.stdout.splitlines() if "docker run " in s]
                    self.assertEqual(len(commands), 2)
                    expected = dict(DS_HEAD2_WIDE3=wide and not rollback, X3LD_T8=epi and not rollback,
                                    X3LD_MIX8=epi and not rollback, X3LD_ISSUE=epi, LIN3=True,
                                    PF_TABLE=True, CED_DRAFT_VALID=True, CED_DEVICE=True,
                                    DENSE_PDL=True)
                    qkv_val = "0" if profile in ("turbo", "sprint") else "1"
                    for cmd in commands:
                        for key, enabled in expected.items():
                            prefix = f"TF_DSV41_{key}="
                            self.assertEqual([x for x in cmd if x.startswith(prefix)],
                                             [prefix + "1"] if enabled else [])
                        self.assertEqual([x for x in cmd if x.startswith("TF_DSV41_QKV_COLS=")],
                                         [f"TF_DSV41_QKV_COLS={qkv_val}"])
                        self.assertEqual(cmd.count("TF_DSV41_PF_QK=2"), 1)
                        self.assertEqual(cmd.count("TF_DSV41_PF_PIPE=2"), 1)
                        self.assertEqual(cmd.count("TF_DSV41_STREAM_LAYOUT=4"), 1)
                        self.assertEqual(cmd.count(f"TF_DSV41_X3LD_EPI={int(epi)}"), 1)
                        self.assertEqual(cmd.count(f"TF_DSV41_DS_HEAD2_MAX_ROWS={40 if wide else 16}"), 1)

    def test_wave_validation_precedes_worker_setup(self):
        for overrides, key in ((dict(X3LD_T8="1", X3LD_ISSUE="0"), "X3LD_T8"),
                               (dict(DS_HEAD2_WIDE3="1", DS_HEAD2="0"), "DS_HEAD2_WIDE3"),
                               (dict(EXTRA_TF_ENV="TF_DSV41_LIN3=0"), "LIN3")):
            with self.subTest(overrides=overrides):
                result = self.launch(**overrides)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(key, result.stderr)
                self.assertNotIn("WORKER is not set", result.stderr)

    def test_raw_engine_exports_cannot_override_rank_mapping(self):
        for context, pool, slots, split in [(1048576, 4194304, 8, 1), (65536, 131072, 6, 0)]:
            with self.subTest(slots=slots):
                settings = {} if slots == 8 else dict(CONTEXT=str(context), POOL_TOKENS=str(pool),
                                                      PARALLEL=str(slots), KV_SPLIT=str(split))
                expected = {"TF_DSV41_CONTEXT": context, "TF_DSV41_POOL_TOKENS": pool,
                            "TF_DSV41_SLOTS": slots, "TF_DSV41_KV_SPLIT": split}
                result = self.launch(WORKER="test-peer", **settings, **{k: "99" for k in expected})
                self.assertEqual(result.returncode, 0, result.stderr)
                commands = [shlex.split(s) for s in result.stdout.splitlines() if "docker run " in s]
                self.assertEqual(len(commands), 2)
                for rank, cmd in enumerate(reversed(commands)):
                    for key, value in {**expected, "TF_TP_RANK": rank}.items():
                        self.assertEqual([x for x in cmd if x.startswith(key + "=")], [f"{key}={value}"])
                    if rank == 0:
                        self.assertEqual(cmd[cmd.index("--context") + 1], str(context))
                        self.assertEqual(cmd[cmd.index("--parallel") + 1], str(slots))

    def test_session_controls_on_both_ranks(self):
        for disk, value in (("1", "1"), ("1", "0"), ("0", "1")):
            with self.subTest(disk=disk, value=value):
                result = self.launch(WORKER="test-peer", SESSION_DISK=disk, SESSION_ASYNC=value,
                                     SESSION_DISK_KEEP="1")
                self.assertEqual(result.returncode, 0, result.stderr)
                commands = [shlex.split(s) for s in result.stdout.splitlines() if "docker run " in s]
                self.assertEqual(len(commands), 2)
                for cmd in commands:
                    emitted = [x for x in cmd if x.startswith("TF_DSV41_SESSION_ASYNC=")]
                    self.assertEqual(emitted, ["TF_DSV41_SESSION_ASYNC=" + value] if disk == "1" else [])
                    self.assertFalse(any("SESSION_DISK_KEEP" in x for x in cmd))
                    self.assertEqual(any(x.endswith(":/sessions") for x in cmd), disk == "1")

    def test_session_checks_precede_worker_setup(self):
        for key, values in {"SESSION_DISK_KEEP": ("0", "-1", "01", "1.0", "1000", " 1", "2+2", "9" * 80),
                            "SESSION_DISK_GIB": ("-1", "80G", "nan", "17179869184"),
                            "SESSION_ASYNC": ("2", "yes")}.items():
            for value in values:
                with self.subTest(key=key, value=value):
                    result = self.launch(**{key: value})
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn(key + " must be", result.stderr)
                    self.assertNotIn("WORKER is not set", result.stderr)

    def test_bounds_before_worker_setup(self):
        for key, upper in [("CONTEXT", 1048576), ("PARALLEL", 16)]:
            for n in (1, upper, upper + 1, 2**64 + 1, 10**80):
                with self.subTest(setting=key, n=n):
                    result = self.launch(**{key: str(n)})
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn("WORKER is not set" if n <= upper else key + " is ", result.stderr)


if __name__ == "__main__":
    unittest.main()
