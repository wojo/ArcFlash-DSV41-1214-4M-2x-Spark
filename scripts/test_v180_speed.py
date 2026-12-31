"""Validate ArcFlash v1.8.0 opt-in runtime controls without contacting either node."""
import os
import subprocess
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
V180_FLAGS = (
    "BLOCK_VERIFY",
    "CED_PREFIX",
    "TAIL_TIMING",
    "CORPUS_SUFFIX",
    "COPY_ADAPT",
    "TOOL_KEY_ORDER",
    "HOST_MEMORY",
)
V180_ALL = V180_FLAGS + ("ENGRAM_IDLE_TRIM_S",)
V180_KEYS = V180_ALL + tuple(f"TF_DSV41_{k}" for k in V180_ALL)


def run_env(extra_env, target="E"):
    env = os.environ.copy()
    for k in list(env.keys()):
        if k in V180_KEYS or k in ("EXTRA_TF_ENV", "CED_DEVICE", "TF_DSV41_CED_DEVICE"):
            del env[k]
    env.update(extra_env)
    cmd = [
        "bash",
        "-euc",
        f'source scripts/config.sh; check_v180_knobs; dsv41_engine_env {target}; printf "%s\\n" "${{{target}[@]}}"',
    ]
    return subprocess.run(cmd, cwd=REPO, env=env, capture_output=True, text=True)


class V180SpeedKnobTests(unittest.TestCase):
    def test_all_off_emits_nothing(self):
        r = run_env({})
        self.assertEqual(r.returncode, 0, r.stderr)
        lines = r.stdout.splitlines()
        for key in V180_ALL:
            self.assertFalse([ln for ln in lines if f"TF_DSV41_{key}=" in ln], key)
        r_off = run_env({k: "0" for k in V180_ALL})
        self.assertEqual(r_off.returncode, 0, r_off.stderr)
        self.assertEqual(r_off.stdout.splitlines(), lines)

    def test_opt_in_forwarding(self):
        cfg = {k: "1" for k in V180_FLAGS}
        cfg["ENGRAM_IDLE_TRIM_S"] = "300"
        r = run_env(cfg)
        self.assertEqual(r.returncode, 0, r.stderr)
        lines = r.stdout.splitlines()
        for key in V180_FLAGS:
            self.assertIn(f"TF_DSV41_{key}=1", lines)
        self.assertIn("TF_DSV41_ENGRAM_IDLE_TRIM_S=300", lines)

    def test_aot_env_unchanged(self):
        base = run_env({}, target="AOT_ENV")
        cfg = {k: "1" for k in V180_FLAGS}
        cfg["ENGRAM_IDLE_TRIM_S"] = "300"
        opt = run_env(cfg, target="AOT_ENV")
        self.assertEqual(base.returncode, 0, base.stderr)
        self.assertEqual(opt.returncode, 0, opt.stderr)
        self.assertEqual(base.stdout.splitlines(), opt.stdout.splitlines())

    def test_ced_prefix_requires_ced_device(self):
        r = run_env({"CED_PREFIX": "1", "CED_DEVICE": "0"})
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("CED_DEVICE=1", r.stderr)

    def test_invalid_values_rejected(self):
        for bad in (
            {"BLOCK_VERIFY": "2"},
            {"CED_PREFIX": "yes"},
            {"TAIL_TIMING": "-1"},
            {"CORPUS_SUFFIX": "2"},
            {"COPY_ADAPT": "2"},
            {"TOOL_KEY_ORDER": "yes"},
            {"HOST_MEMORY": "2"},
            {"ENGRAM_IDLE_TRIM_S": "86401"},
            {"ENGRAM_IDLE_TRIM_S": "-5"},
            {"ENGRAM_IDLE_TRIM_S": "abc"},
            {"BLOCK_VERIFY": "1", "TF_DSV41_BLOCK_VERIFY": "0"},
            {"ENGRAM_IDLE_TRIM_S": "300", "TF_DSV41_ENGRAM_IDLE_TRIM_S": "60"},
            {"EXTRA_TF_ENV": "TF_DSV41_BLOCK_VERIFY=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_CED_PREFIX=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_TAIL_TIMING=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_CORPUS_SUFFIX=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_COPY_ADAPT=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_TOOL_KEY_ORDER=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_HOST_MEMORY=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_ENGRAM_IDLE_TRIM_S=300"},
        ):
            with self.subTest(bad=bad):
                r = run_env(bad)
                self.assertNotEqual(r.returncode, 0)


if __name__ == "__main__":
    unittest.main()
