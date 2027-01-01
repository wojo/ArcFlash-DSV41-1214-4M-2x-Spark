"""Validate ArcFlash v1.8.0 opt-in runtime controls (0316..0329) without contacting either node."""
import os
import subprocess
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
V180_DSV41_FLAGS = (
    "BLOCK_VERIFY",
    "CED_PREFIX",
    "TAIL_TIMING",
    "CORPUS_SUFFIX",
    "COPY_ADAPT",
    "TOOL_KEY_ORDER",
    "HOST_MEMORY",
    "FAST_BPE",
    "ENGRAM_ASYNC",
    "ENGRAM_TRACE",
    "L39_PRUNE",
    "CALIB_COMM",
    "COPY_PREDICT",
    "PF_DENSE_NARROW",
)
V180_DSV41_VALS = (
    "ENGRAM_IDLE_TRIM_S",
    "DRAFT_TEMP_SCALE_TOPK",
    "DRAFT_TEMP_FLOOR",
    "ENGRAM_IO_LANES",
    "ENGRAM_IO_DEPTH",
)
V180_TP_KEYS = ("ROCE_WFE", "ROCE_WFE_SPIN")
CLEAR_KEYS = (
    V180_DSV41_FLAGS
    + V180_DSV41_VALS
    + V180_TP_KEYS
    + tuple(f"TF_DSV41_{k}" for k in V180_DSV41_FLAGS + V180_DSV41_VALS)
    + ("TF_TP_ROCE_WFE", "TF_TP_ROCE_WFE_SPIN", "EXTRA_TF_ENV", "CED_DEVICE", "TF_DSV41_CED_DEVICE", "ENGRAM_BULK", "TF_DSV41_ENGRAM_BULK")
)


def run_env(extra_env, target="E"):
    env = os.environ.copy()
    for k in CLEAR_KEYS:
        env.pop(k, None)
    env.update(extra_env)
    cmd = [
        "bash",
        "-euc",
        f'source scripts/config.sh; check_v171_knobs; check_v180_knobs; dsv41_engine_env {target}; printf "%s\\n" "${{{target}[@]}}"',
    ]
    return subprocess.run(cmd, cwd=REPO, env=env, capture_output=True, text=True)


class V180SpeedKnobTests(unittest.TestCase):
    def test_strict_profile_emits_nothing(self):
        r = run_env({"PROFILE": "strict"})
        self.assertEqual(r.returncode, 0, r.stderr)
        lines = r.stdout.splitlines()
        for key in V180_DSV41_FLAGS + V180_DSV41_VALS:
            self.assertFalse([ln for ln in lines if f"TF_DSV41_{key}=" in ln], key)
        for key in V180_TP_KEYS:
            self.assertFalse([ln for ln in lines if f"TF_TP_{key}=" in ln], key)
        off_cfg = {"PROFILE": "strict", **{k: "0" for k in V180_DSV41_FLAGS + ("ENGRAM_IDLE_TRIM_S", "ROCE_WFE")}}
        r_off = run_env(off_cfg)
        self.assertEqual(r_off.returncode, 0, r_off.stderr)
        self.assertEqual(r_off.stdout.splitlines(), lines)

    def test_profile_verified_defaults(self):
        # turbo: bit-exact winners on, BV/ROCE_WFE/ENGRAM_ASYNC/copy trials off
        rt = run_env({"PROFILE": "turbo"})
        self.assertEqual(rt.returncode, 0, rt.stderr)
        tl = rt.stdout.splitlines()
        for key in ("FAST_BPE", "L39_PRUNE", "CED_PREFIX", "TOOL_KEY_ORDER", "HOST_MEMORY", "CALIB_COMM", "PF_DENSE_NARROW"):
            self.assertIn(f"TF_DSV41_{key}=1", tl)
        for key in ("BLOCK_VERIFY", "CORPUS_SUFFIX", "COPY_ADAPT", "ENGRAM_ASYNC", "COPY_PREDICT"):
            self.assertFalse([ln for ln in tl if f"TF_DSV41_{key}=" in ln], key)
        self.assertFalse([ln for ln in tl if "TF_TP_ROCE_WFE=" in ln])
        self.assertFalse([ln for ln in tl if "TENSORFOLD_TOOL_NAME_ALIAS=" in ln])

        # quality & rb-quality: bit-exact winners on; BLOCK_VERIFY stays opt-in (0) to protect C4
        for prof in ("quality", "rb-quality"):
            rq = run_env({"PROFILE": prof})
            self.assertEqual(rq.returncode, 0, rq.stderr)
            ql = rq.stdout.splitlines()
            for key in ("FAST_BPE", "L39_PRUNE", "CED_PREFIX", "TOOL_KEY_ORDER", "HOST_MEMORY", "CALIB_COMM", "PF_DENSE_NARROW"):
                self.assertIn(f"TF_DSV41_{key}=1", ql)
            for key in ("BLOCK_VERIFY", "DRAFT_TEMP_SCALE_TOPK", "DRAFT_TEMP_FLOOR"):
                self.assertFalse([ln for ln in ql if f"TF_DSV41_{key}=" in ln], key)

        # sprint: KV_SPLIT=0 gets 0313 PF_SEARCH_SPLIT=all + PF_ROUTER_SPLIT=1; BV stays off
        rs = run_env({"PROFILE": "sprint"})
        self.assertEqual(rs.returncode, 0, rs.stderr)
        sl = rs.stdout.splitlines()
        self.assertIn("TF_DSV41_PF_SEARCH_SPLIT=all", sl)
        self.assertIn("TF_DSV41_PF_ROUTER_SPLIT=1", sl)
        self.assertIn("TF_DSV41_FAST_BPE=1", sl)
        self.assertFalse([ln for ln in sl if "TF_DSV41_BLOCK_VERIFY=" in ln])
        self.assertFalse([ln for ln in sl if "TF_TP_ROCE_WFE=" in ln])

        # explicit override turns off locked defaults cleanly
        ro = run_env({
            "PROFILE": "quality",
            "BLOCK_VERIFY": "0",
            "DRAFT_TEMP_SCALE_TOPK": "",
            "DRAFT_TEMP_FLOOR": "",
            "FAST_BPE": "0",
            "CED_DEVICE": "0",
        })
        self.assertEqual(ro.returncode, 0, ro.stderr)
        ol = ro.stdout.splitlines()
        for key in ("BLOCK_VERIFY", "DRAFT_TEMP_SCALE_TOPK", "DRAFT_TEMP_FLOOR", "FAST_BPE", "CED_PREFIX"):
            self.assertFalse([ln for ln in ol if f"TF_DSV41_{key}=" in ln], key)

    def test_opt_in_forwarding(self):
        cfg = {k: "1" for k in V180_DSV41_FLAGS}
        cfg.update(
            {
                "ENGRAM_IDLE_TRIM_S": "300",
                "ROCE_WFE": "1",
                "ROCE_WFE_SPIN": "2048",
                "DRAFT_TEMP_SCALE_TOPK": "0.88",
                "DRAFT_TEMP_FLOOR": "0.7",
                "ENGRAM_IO_LANES": "2",
                "ENGRAM_IO_DEPTH": "1024",
                "TOOL_NAME_ALIAS": "1",
            }
        )
        r = run_env(cfg)
        self.assertEqual(r.returncode, 0, r.stderr)
        lines = r.stdout.splitlines()
        for key in V180_DSV41_FLAGS:
            self.assertIn(f"TF_DSV41_{key}=1", lines)
        self.assertIn("TENSORFOLD_TOOL_NAME_ALIAS=1", lines)
        self.assertIn("TF_DSV41_ENGRAM_IDLE_TRIM_S=300", lines)
        self.assertIn("TF_TP_ROCE_WFE=1", lines)
        self.assertIn("TF_TP_ROCE_WFE_SPIN=2048", lines)
        self.assertIn("TF_DSV41_DRAFT_TEMP_SCALE_TOPK=0.88", lines)
        self.assertIn("TF_DSV41_DRAFT_TEMP_FLOOR=0.7", lines)
        self.assertIn("TF_DSV41_ENGRAM_IO_LANES=2", lines)
        self.assertIn("TF_DSV41_ENGRAM_IO_DEPTH=1024", lines)

    def test_aot_env_unchanged(self):
        base = run_env({}, target="AOT_ENV")
        cfg = {k: "1" for k in V180_DSV41_FLAGS}
        cfg.update(
            {
                "ENGRAM_IDLE_TRIM_S": "300",
                "ROCE_WFE": "1",
                "ROCE_WFE_SPIN": "2048",
                "DRAFT_TEMP_SCALE_TOPK": "0.88",
                "DRAFT_TEMP_FLOOR": "0.7",
                "ENGRAM_IO_LANES": "2",
                "ENGRAM_IO_DEPTH": "1024",
            }
        )
        opt = run_env(cfg, target="AOT_ENV")
        self.assertEqual(base.returncode, 0, base.stderr)
        self.assertEqual(opt.returncode, 0, opt.stderr)
        self.assertEqual(base.stdout.splitlines(), opt.stdout.splitlines())

    def test_conflicts_fail_closed(self):
        r1 = run_env({"CED_PREFIX": "1", "CED_DEVICE": "0"})
        self.assertNotEqual(r1.returncode, 0)
        self.assertIn("CED_DEVICE=1", r1.stderr)

        r2 = run_env({"ENGRAM_ASYNC": "1", "ENGRAM_BULK": "16"})
        self.assertNotEqual(r2.returncode, 0)
        self.assertIn("ENGRAM_BULK", r2.stderr)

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
            {"ROCE_WFE": "2"},
            {"ROCE_WFE_SPIN": "20000001"},
            {"FAST_BPE": "2"},
            {"DRAFT_TEMP_SCALE_TOPK": "-0.5"},
            {"DRAFT_TEMP_FLOOR": "abc"},
            {"ENGRAM_ASYNC": "2"},
            {"ENGRAM_IO_LANES": "9"},
            {"ENGRAM_IO_DEPTH": "64"},
            {"ENGRAM_IO_DEPTH": "8192"},
            {"L39_PRUNE": "2"},
            {"CALIB_COMM": "2"},
            {"COPY_PREDICT": "2"},
            {"PF_DENSE_NARROW": "off"},
            {"PF_DENSE_NARROW": "2"},
            {"PF_DENSE_NARROW": "1", "TF_DSV41_PF_DENSE_NARROW": "0"},
            {"TOOL_NAME_ALIAS": "false"},
            {"TOOL_NAME_ALIAS": "2"},
            {"TOOL_NAME_ALIAS": "1", "TENSORFOLD_TOOL_NAME_ALIAS": "0"},
            {"EXTRA_TF_ENV": "TF_TP_ROCE_WFE=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_ENGRAM_ASYNC=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_FAST_BPE=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_COPY_PREDICT=1"},
            {"EXTRA_TF_ENV": "TF_DSV41_PF_DENSE_NARROW=0"},
            {"EXTRA_TF_ENV": "TENSORFOLD_TOOL_NAME_ALIAS=1"},
        ):
            with self.subTest(bad=bad):
                r = run_env(bad)
                self.assertNotEqual(r.returncode, 0)


if __name__ == "__main__":
    unittest.main()
