import os
import shutil
import subprocess
import sys
import tempfile
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "tools", "thinkingless"))


def run_config_env(extra_env):
    with tempfile.TemporaryDirectory() as td:
        sdir = os.path.join(td, "scripts")
        os.makedirs(sdir)
        for name in ("config.sh", "switch.sh"):
            src = os.path.join(REPO, "scripts", name)
            if os.path.exists(src):
                shutil.copy2(src, os.path.join(sdir, name))
        env = {"PATH": os.environ["PATH"], "HOME": td, "IMAGE": "mock"}
        env.update(extra_env)
        cmd = ["bash", "-c", "source scripts/config.sh; dsv41_engine_env E; printf '%s\\n' \"${E[@]}\""]
        return subprocess.run(cmd, cwd=td, env=env, capture_output=True, text=True)


class ThinkinglessConfigTests(unittest.TestCase):
    def test_disabled_by_default_emits_no_env(self):
        r = run_config_env({})
        self.assertEqual(r.returncode, 0, r.stderr)
        lines = [ln for ln in r.stdout.splitlines() if "THINKINGLESS" in ln]
        self.assertEqual(lines, [])

    def test_safetensors_file_forwarding(self):
        r = run_config_env({"THINKINGLESS_PATH": "/tmp/demo.safetensors", "THINKINGLESS_SCALE": "0.75"})
        self.assertEqual(r.returncode, 0, r.stderr)
        lines = r.stdout.splitlines()
        self.assertIn("TF_DSV41_THINKINGLESS_PATH=/thinkingless/adapter.safetensors", lines)
        self.assertIn("TF_DSV41_THINKINGLESS_SCALE=0.75", lines)

    def test_peft_dir_forwarding_default_scale(self):
        r = run_config_env({"THINKINGLESS_PATH": "/tmp/peft_dir"})
        self.assertEqual(r.returncode, 0, r.stderr)
        lines = r.stdout.splitlines()
        self.assertIn("TF_DSV41_THINKINGLESS_PATH=/thinkingless", lines)
        self.assertIn("TF_DSV41_THINKINGLESS_SCALE=1.0", lines)

    def test_invalid_scale_rejected(self):
        r = run_config_env({"THINKINGLESS_PATH": "/tmp/demo.safetensors", "THINKINGLESS_SCALE": "nan"})
        self.assertNotEqual(r.returncode, 0)

    def test_dry_run_mounts_both_ranks(self):
        env = os.environ.copy()
        env["DRY_RUN"] = "1"
        env["PREPARE"] = "0"
        env["THINKINGLESS_PATH"] = "/tmp/demo.safetensors"
        env["THINKINGLESS_SCALE"] = "0.5"
        r = subprocess.run(["./start.sh"], cwd=REPO, env=env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("/tmp/demo.safetensors:/thinkingless/adapter.safetensors:ro", r.stdout)
        self.assertIn("TF_DSV41_THINKINGLESS_PATH=/thinkingless/adapter.safetensors", r.stdout)
        self.assertIn("TF_DSV41_THINKINGLESS_SCALE=0.5", r.stdout)


class ThinkinglessSolverTests(unittest.TestCase):
    def test_solver_nullspace_and_orthogonal_control(self):
        try:
            import numpy as np
        except ImportError:
            self.skipTest("numpy not installed on host")
        import solve_wsp

        rng = np.random.default_rng(7)
        D = 32
        h_silent = rng.standard_normal((200, D))
        h_silent[:, 0] *= 0.01
        h_late = rng.standard_normal((40, D)) * 0.1
        h_late[:, 0] += 3.0

        cov0 = (h_silent.T @ h_silent).astype(np.float32)
        h_sums = np.zeros((6, D), dtype=np.float64)
        h_sums[0] = h_silent[:80].sum(axis=0)
        h_sums[1] = h_silent[80:140].sum(axis=0)
        h_sums[2] = h_late[:10].sum(axis=0)
        h_sums[3] = h_late.sum(axis=0)
        h_sums[4] = h_late.sum(axis=0)
        h_sums[5] = h_silent[140:].sum(axis=0)
        r_sums = np.zeros((6, D), dtype=np.float64)
        r_sums[1] = np.zeros(D)
        r_sums[4] = np.zeros(D)
        r_sums[4][3] = 40.0 * 2.0
        counts = [80, 60, 10, 40, 40, 60]

        res = solve_wsp.solve_layer(cov0, h_sums, r_sums, counts, None, None, [0.01, 0.1], "late", "close_minus_early")
        self.assertGreater(abs(res["k"][0]), 0.95)
        self.assertGreater(res["diag"]["cov_selectivity"], 10.0)
        self.assertAlmostEqual(float(np.linalg.norm(res["k"])), 1.0, places=5)
        self.assertAlmostEqual(float(np.linalg.norm(res["v"])), 1.0, places=5)

        v_orth = solve_wsp.make_orthogonal_control(res["v"], 123)
        self.assertAlmostEqual(float(np.linalg.norm(v_orth)), 1.0, places=5)
        self.assertAlmostEqual(float(np.dot(v_orth, res["v"])), 0.0, places=5)


if __name__ == "__main__":
    unittest.main()
