"""Validate ArcFlash v1.8.0 opt-in runtime controls without contacting either node."""
import os
import subprocess
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
V180_KEYS = (
    "PF_SEARCH_SPLIT",
    "PF_ROUTER_SPLIT",
    "ENGRAM_BULK",
    "PF_IX",
    "TF_DSV41_PF_SEARCH_SPLIT",
    "TF_DSV41_PF_ROUTER_SPLIT",
    "TF_DSV41_ENGRAM_BULK",
    "TF_DSV41_PF_IX",
)


def run_env(extra_env, target="E"):
    env = os.environ.copy()
    for k in list(env.keys()):
        if k in V180_KEYS or k == "EXTRA_TF_ENV":
            del env[k]
    env.update(extra_env)
    cmd = [
        "bash",
        "-euc",
        f'source scripts/config.sh; check_v180_knobs; dsv41_engine_env {target}; printf "%s\\n" "${{{target}[@]}}"',
    ]
    return subprocess.run(cmd, cwd=REPO, env=env, capture_output=True, text=True)


class V180KnobTests(unittest.TestCase):
    def test_all_off_emits_nothing(self):
        r = run_env({})
        self.assertEqual(r.returncode, 0, r.stderr)
        lines = r.stdout.splitlines()
        for key in ("PF_SEARCH_SPLIT", "PF_ROUTER_SPLIT", "ENGRAM_BULK", "PF_IX"):
            self.assertFalse([ln for ln in lines if f"TF_DSV41_{key}=" in ln], key)
        r_off = run_env({"PF_SEARCH_SPLIT": "off", "PF_ROUTER_SPLIT": "0", "ENGRAM_BULK": "0", "PF_IX": "0"})
        self.assertEqual(r_off.returncode, 0, r_off.stderr)
        self.assertEqual(r_off.stdout.splitlines(), lines)

    def test_opt_in_forwarding(self):
        r = run_env({"PF_SEARCH_SPLIT": "all", "PF_ROUTER_SPLIT": "1", "ENGRAM_BULK": "16", "PF_IX": "1"})
        self.assertEqual(r.returncode, 0, r.stderr)
        lines = r.stdout.splitlines()
        self.assertIn("TF_DSV41_PF_SEARCH_SPLIT=all", lines)
        self.assertIn("TF_DSV41_PF_ROUTER_SPLIT=1", lines)
        self.assertIn("TF_DSV41_ENGRAM_BULK=16", lines)
        self.assertIn("TF_DSV41_PF_IX=1", lines)

    def test_aot_env_unchanged(self):
        base = run_env({}, target="AOT_ENV")
        opt = run_env({"PF_SEARCH_SPLIT": "all", "PF_ROUTER_SPLIT": "1", "ENGRAM_BULK": "16", "PF_IX": "1"}, target="AOT_ENV")
        self.assertEqual(base.returncode, 0, base.stderr)
        self.assertEqual(opt.returncode, 0, opt.stderr)
        self.assertEqual(base.stdout.splitlines(), opt.stdout.splitlines())

    def test_invalid_values_rejected(self):
        for bad in (
            {"PF_SEARCH_SPLIT": "both"},
            {"PF_ROUTER_SPLIT": "2"},
            {"ENGRAM_BULK": "65"},
            {"ENGRAM_BULK": "-1"},
            {"PF_IX": "2"},
            {"EXTRA_TF_ENV": "TF_DSV41_ENGRAM_BULK=16"},
            {"EXTRA_TF_ENV": "TF_DSV41_PF_SEARCH_SPLIT=all"},
        ):
            with self.subTest(bad=bad):
                r = run_env(bad)
                self.assertNotEqual(r.returncode, 0)


if __name__ == "__main__":
    unittest.main()
