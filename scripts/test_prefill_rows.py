#!/usr/bin/env python3
"""Tests for PREFILL_ROWS, PF_4K, and PF_8K configuration and validation."""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class PrefillRows(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="tf-prefill-rows-"))
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.repo = self.tmp / "repo"
        self.home = self.tmp / "home"
        self.home.mkdir()
        shutil.copytree(ROOT / "scripts", self.repo / "scripts")
        for name in ("start.sh", "stop.sh"):
            shutil.copy2(ROOT / name, self.repo / name)
        (self.repo / "scripts/local.sh").unlink(missing_ok=True)

    def run_bash(self, cmd, **extra):
        env = dict(os.environ, HOME=str(self.home), IMAGE="test-image")
        for k in ("PREFILL_ROWS", "PF_4K", "PF_8K", "TF_DSV41_PREFILL_ROWS"):
            env.pop(k, None)
        env.update(extra)
        return subprocess.run(
            ["bash", "-euo", "pipefail", "-c", cmd],
            cwd=self.repo, env=env, capture_output=True, text=True, timeout=15,
        )

    def settings(self, **extra):
        cmd = (
            'source scripts/config.sh\n'
            'image_ident() { echo test-image; }\n'
            'printf "MARKER=%s\\n" "$(prepared_state)"\n'
            'dsv41_engine_env E\n'
            'printf "%s\\n" "${E[@]}"\n'
        )
        result = self.run_bash(cmd, **extra)
        self.assertEqual(result.returncode, 0, result.stderr)
        lines = result.stdout.splitlines()
        marker = next(l.split("=", 1)[1] for l in lines if l.startswith("MARKER="))
        vals = [l for l in lines if l.startswith(("TF_DSV41_PREFILL_ROWS=", "TF_DSV41_PF_4K", "TF_DSV41_PF_8K"))]
        return marker, vals

    def test_default_pf_8k_and_marker(self):
        default_marker, default_vals = self.settings()
        self.assertIn("prefill_rows=8064", default_marker)
        self.assertIn("TF_DSV41_PF_8K=1", default_vals)
        self.assertIn("TF_DSV41_PF_8K_MEMORY_OK=1", default_vals)
        self.assertIn("TF_DSV41_PREFILL_ROWS=8064", default_vals)

    def test_opt_in_and_marker_without_pf_8k(self):
        default, vals = self.settings(PF_8K="0")
        self.assertNotIn("prefill_rows=", default)
        self.assertEqual(vals, [])
        custom, vals2 = self.settings(PF_8K="0", PREFILL_ROWS="1024")
        self.assertIn("prefill_rows=1024", custom)
        self.assertEqual(vals2, ["TF_DSV41_PREFILL_ROWS=1024"])

    def test_environment_overrides_local(self):
        (self.repo / "scripts/local.sh").write_text("PF_8K=0\nPREFILL_ROWS=1024\n")
        self.assertEqual(self.settings()[1], ["TF_DSV41_PREFILL_ROWS=1024"])
        self.assertEqual(self.settings(PREFILL_ROWS="2048")[1], ["TF_DSV41_PREFILL_ROWS=2048"])

    def test_four_k(self):
        _, values = self.settings(PF_8K="0", PF_4K="1")
        self.assertIn("TF_DSV41_PF_4K=1", values)
        self.assertIn("TF_DSV41_PF_4K_MEMORY_OK=1", values)
        self.assertIn("TF_DSV41_PREFILL_ROWS=4032", values)

    def test_reject_before_preparation_or_restart(self):
        for arg in ("16", "0016", "-32", "1025", "2064", "4096", "1024+0", "bad"):
            with self.subTest(arg=arg):
                result = self.run_bash("bash start.sh restart", PF_8K="0", PREFILL_ROWS=arg)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("PREFILL_ROWS must be", result.stderr)
        for command in ("bash start.sh restart", "bash scripts/prepare.sh", "bash scripts/generate_assets.sh"):
            with self.subTest(mode="pf4k", command=command):
                result = self.run_bash(command, PF_8K="0", PREFILL_ROWS="1024", PF_4K="1")
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("PF_4K=1 requires PREFILL_ROWS", result.stderr)
            with self.subTest(mode="pf8k", command=command):
                result = self.run_bash(command, PREFILL_ROWS="1024", PF_8K="1")
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("PF_8K=1 requires PREFILL_ROWS", result.stderr)


if __name__ == "__main__":
    unittest.main()
