"""Validate ArcFlash v1.8.0 opt-in runtime controls (0316..0339) without contacting either node."""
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
    "STREAM_GROUP",
    "CED_REPLY_LOGPROBS",
)
V180_DSV41_VALS = (
    "ENGRAM_IDLE_TRIM_S",
    "DRAFT_TEMP_SCALE_TOPK",
    "DRAFT_TEMP_FLOOR",
    "ENGRAM_IO_LANES",
    "ENGRAM_IO_DEPTH",
    "FIRST_VERIFY_ROWS",
    "MAX_DRAFT_B6",
    "MAX_DRAFT_B8",
    "PF_YIELD_ACTIVE_ROWS",
)
V180_TP_KEYS = ("ROCE_WFE", "ROCE_WFE_SPIN")
CLEAR_KEYS = (
    V180_DSV41_FLAGS
    + V180_DSV41_VALS
    + V180_TP_KEYS
    + tuple(f"TF_DSV41_{k}" for k in V180_DSV41_FLAGS + V180_DSV41_VALS)
    + (
        "PROFILE",
        "KV_SPLIT",
        "PARALLEL",
        "EXPERT_TOPP",
        "TF_DSV41_EXPERT_TOPP",
        "PF_EXPERT_TOPP",
        "TF_DSV41_PF_EXPERT_TOPP",
        "TOOL_NAME_ALIAS",
        "TENSORFOLD_TOOL_NAME_ALIAS",
        "THINKINGLESS_PATH",
        "TF_DSV41_THINKINGLESS_PATH",
        "TF_TP_ROCE_WFE",
        "TF_TP_ROCE_WFE_SPIN",
        "EXTRA_TF_ENV",
        "CED_DEVICE",
        "TF_DSV41_CED_DEVICE",
        "CED_FINAL",
        "CED_CHAT",
        "ENGRAM_BULK",
        "TF_DSV41_ENGRAM_BULK",
        "TF_DSV41_ENGRAM_URING",
        "TF_DSV41_LANE_ALLOC",
        "STREAM_LAYOUT",
        "STREAM_RB",
        "ATTN_PF_CUDA",
    )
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
    def test_strict_and_balanced_profiles(self):
        for prof in ("strict", "balanced"):
            r = run_env({"PROFILE": prof})
            self.assertEqual(r.returncode, 0, f"{prof}: {r.stderr}")
            lines = r.stdout.splitlines()
            for key in (
                "BLOCK_VERIFY",
                "FIRST_VERIFY_ROWS",
                "MAX_DRAFT_B6",
                "MAX_DRAFT_B8",
                "PF_YIELD_ACTIVE_ROWS",
                "STREAM_GROUP",
                "CED_REPLY_LOGPROBS",
            ):
                self.assertFalse([ln for ln in lines if f"TF_DSV41_{key}=" in ln], f"{prof}:{key}")

        r = run_env({"PROFILE": "strict"})
        lines = r.stdout.splitlines()
        for key in V180_DSV41_FLAGS + V180_DSV41_VALS:
            self.assertFalse([ln for ln in lines if f"TF_DSV41_{key}=" in ln], key)
        for key in V180_TP_KEYS:
            self.assertFalse([ln for ln in lines if f"TF_TP_{key}=" in ln], key)
        self.assertFalse([ln for ln in lines if "TENSORFOLD_TOOL_NAME_ALIAS=" in ln])
        off_cfg = {
            "PROFILE": "strict",
            **{
                k: "0"
                for k in V180_DSV41_FLAGS
                + (
                    "ENGRAM_IDLE_TRIM_S",
                    "ROCE_WFE",
                    "TOOL_NAME_ALIAS",
                    "FIRST_VERIFY_ROWS",
                    "MAX_DRAFT_B6",
                    "MAX_DRAFT_B8",
                    "PF_YIELD_ACTIVE_ROWS",
                )
            },
        }
        r_off = run_env(off_cfg)
        self.assertEqual(r_off.returncode, 0, r_off.stderr)
        self.assertEqual(r_off.stdout, r.stdout)

    def test_profile_verified_defaults(self):
        for prof in ("turbo", "quality", "rb-quality", "sprint"):
            r = run_env({"PROFILE": prof})
            self.assertEqual(r.returncode, 0, f"{prof}: {r.stderr}")
            lines = r.stdout.splitlines()
            for key in ("FAST_BPE", "L39_PRUNE", "CED_PREFIX", "CED_REPLY_LOGPROBS", "TOOL_KEY_ORDER", "HOST_MEMORY", "CALIB_COMM", "PF_DENSE_NARROW"):
                self.assertEqual(lines.count(f"TF_DSV41_{key}=1"), 1, f"{prof}:{key}")
            for key in (
                "BLOCK_VERIFY",
                "CORPUS_SUFFIX",
                "COPY_ADAPT",
                "ENGRAM_ASYNC",
                "COPY_PREDICT",
                "FIRST_VERIFY_ROWS",
                "MAX_DRAFT_B6",
                "MAX_DRAFT_B8",
                "PF_YIELD_ACTIVE_ROWS",
                "STREAM_GROUP",
            ):
                self.assertFalse([ln for ln in lines if f"TF_DSV41_{key}=" in ln], f"{prof}:{key}")
            self.assertFalse([ln for ln in lines if "TF_TP_ROCE_WFE=" in ln])
            self.assertFalse([ln for ln in lines if "TENSORFOLD_TOOL_NAME_ALIAS=" in ln])

        # sprint default vs sprint exact (EXPERT_TOPP="")
        rs = run_env({"PROFILE": "sprint"})
        sl = rs.stdout.splitlines()
        self.assertIn("TF_DSV41_EXPERT_TOPP=0.85", sl)
        self.assertIn("TF_DSV41_PF_SEARCH_SPLIT=all", sl)
        self.assertIn("TF_DSV41_PF_ROUTER_SPLIT=1", sl)
        self.assertIn("TF_DSV41_GRAPHS_PRIME=1", sl)

        rse = run_env({"PROFILE": "sprint", "EXPERT_TOPP": "", "CED_REPLY_LOGPROBS": "0"})
        self.assertEqual(rse.returncode, 0, rse.stderr)
        sel = rse.stdout.splitlines()
        self.assertFalse([ln for ln in sel if "TF_DSV41_EXPERT_TOPP=" in ln])
        self.assertFalse([ln for ln in sel if "TF_DSV41_PF_EXPERT_TOPP=" in ln])
        self.assertFalse([ln for ln in sel if "TF_DSV41_CED_REPLY_LOGPROBS=" in ln])

        # explicit empty nullable override suppresses inherited TF_DSV41_* alias; CED_DEVICE=0 suppresses CED_PREFIX and CED_REPLY_LOGPROBS
        rnull = run_env({
            "PROFILE": "quality",
            "DRAFT_TEMP_FLOOR": "",
            "TF_DSV41_DRAFT_TEMP_FLOOR": "0.7",
            "THINKINGLESS_PATH": "",
            "TF_DSV41_THINKINGLESS_PATH": "/tmp/fake.safetensors",
            "BLOCK_VERIFY": "0",
            "FAST_BPE": "0",
            "CED_DEVICE": "0",
        })
        self.assertEqual(rnull.returncode, 0, rnull.stderr)
        nl = rnull.stdout.splitlines()
        for key in ("BLOCK_VERIFY", "DRAFT_TEMP_FLOOR", "THINKINGLESS_PATH", "FAST_BPE", "CED_PREFIX", "CED_REPLY_LOGPROBS"):
            self.assertFalse([ln for ln in nl if f"TF_DSV41_{key}=" in ln], key)

    def test_opt_in_forwarding(self):
        # Test on PROFILE=sprint where PF_YIELD_ACTIVE_ROWS=1024 prerequisites (KV_SPLIT=0, PF_16K=1, ENGRAM_X8=1, etc.) hold
        cfg = {"PROFILE": "sprint", **{k: "1" for k in V180_DSV41_FLAGS}}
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
                "FIRST_VERIFY_ROWS": "2",
                "MAX_DRAFT_B6": "3",
                "MAX_DRAFT_B8": "2",
                "PF_YIELD_ACTIVE_ROWS": "1024",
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
        self.assertIn("TF_DSV41_FIRST_VERIFY_ROWS=2", lines)
        self.assertIn("TF_DSV41_MAX_DRAFT_B6=3", lines)
        self.assertIn("TF_DSV41_MAX_DRAFT_B8=2", lines)
        self.assertIn("TF_DSV41_PF_YIELD_ACTIVE_ROWS=1024", lines)

        # Boundary step-16 values 1040 and 2048 pass on sprint
        for val in ("1040", "2048"):
            r_step = run_env({"PROFILE": "sprint", "PF_YIELD_ACTIVE_ROWS": val})
            self.assertEqual(r_step.returncode, 0, r_step.stderr)
            self.assertIn(f"TF_DSV41_PF_YIELD_ACTIVE_ROWS={val}", r_step.stdout.splitlines())

    def test_aot_env_unchanged(self):
        for prof in ("turbo", "quality", "rb-quality", "sprint"):
            base = run_env({"PROFILE": prof}, target="AOT_ENV")
            cfg = {"PROFILE": prof, **{k: "1" for k in V180_DSV41_FLAGS}}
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
                    "FIRST_VERIFY_ROWS": "1",
                    "MAX_DRAFT_B6": "3",
                    "MAX_DRAFT_B8": "2",
                }
            )
            if prof == "sprint":
                cfg["PF_YIELD_ACTIVE_ROWS"] = "1024"
            opt = run_env(cfg, target="AOT_ENV")
            self.assertEqual(base.returncode, 0, f"{prof}: {base.stderr}")
            self.assertEqual(opt.returncode, 0, f"{prof}: {opt.stderr}")
            self.assertEqual(base.stdout, opt.stdout, prof)

    def test_conflicts_fail_closed(self):
        for cfg, needle in (
            ({"PROFILE": "turbo", "CED_PREFIX": "1", "CED_DEVICE": "0"}, "CED_DEVICE=1"),
            ({"PROFILE": "turbo", "ENGRAM_ASYNC": "1", "ENGRAM_BULK": "16"}, "ENGRAM_BULK"),
            ({"PROFILE": "turbo", "CED_REPLY_LOGPROBS": "1", "CED_DEVICE": "0"}, "CED_DEVICE=1"),
            ({"PROFILE": "turbo", "CED_REPLY_LOGPROBS": "1", "CED_PREFIX": "0"}, "CED_PREFIX=1"),
            ({"PROFILE": "strict", "CED_REPLY_LOGPROBS": "1"}, "CED_PREFIX=1"),
            ({"PROFILE": "turbo", "PF_YIELD_ACTIVE_ROWS": "1024"}, "KV_SPLIT=0"),
            ({"PROFILE": "sprint", "PARALLEL": "1", "PF_YIELD_ACTIVE_ROWS": "1024"}, "PARALLEL>=2"),
            ({"PROFILE": "sprint", "STREAM_GROUP": "1", "STREAM_RB": "2"}, "STREAM_RB=4"),
            ({"PROFILE": "sprint", "STREAM_GROUP": "1", "ATTN_PF_CUDA": "0"}, "ATTN_PF_CUDA=1"),
            ({"PROFILE": "sprint", "MAX_DRAFT_B8": "2", "TF_DSV41_LANE_ALLOC": "1"}, "LANE_ALLOC"),
            ({"PROFILE": "sprint", "MAX_DRAFT_B6": "3", "EXTRA_TF_ENV": "TF_DSV41_LANE_ALLOC=1"}, "LANE_ALLOC"),
            ({"PROFILE": "turbo", "ENGRAM_ASYNC": "1", "TF_DSV41_ENGRAM_URING": "0"}, "TF_DSV41_ENGRAM_URING=0"),
            ({"PROFILE": "turbo", "ENGRAM_ASYNC": "1", "EXTRA_TF_ENV": "TF_DSV41_ENGRAM_URING=0"}, "TF_DSV41_ENGRAM_URING=0"),
            ({"PROFILE": "turbo", "ENGRAM_ASYNC": "1", "EXTRA_TF_ENV": "TF_DSV41_ENGRAM_URING"}, "TF_DSV41_ENGRAM_URING"),
        ):
            with self.subTest(cfg=cfg):
                r = run_env(cfg)
                self.assertNotEqual(r.returncode, 0, cfg)
                self.assertIn(needle, r.stderr)

    def test_invalid_values_rejected(self):
        for bad in (
            {"PROFILE": "turbo", "BLOCK_VERIFY": "2"},
            {"PROFILE": "turbo", "CED_PREFIX": "yes"},
            {"PROFILE": "turbo", "TAIL_TIMING": "-1"},
            {"PROFILE": "turbo", "CORPUS_SUFFIX": "2"},
            {"PROFILE": "turbo", "COPY_ADAPT": "2"},
            {"PROFILE": "turbo", "TOOL_KEY_ORDER": "yes"},
            {"PROFILE": "turbo", "HOST_MEMORY": "2"},
            {"PROFILE": "turbo", "ENGRAM_IDLE_TRIM_S": "86401"},
            {"PROFILE": "turbo", "ENGRAM_IDLE_TRIM_S": "05000"},
            {"PROFILE": "turbo", "ROCE_WFE": "2"},
            {"PROFILE": "turbo", "ROCE_WFE_SPIN": "20000001"},
            {"PROFILE": "turbo", "ROCE_WFE_SPIN": "18446744073709551616"},
            {"PROFILE": "turbo", "FAST_BPE": "2"},
            {"PROFILE": "turbo", "DRAFT_TEMP_SCALE_TOPK": "-0.5"},
            {"PROFILE": "turbo", "DRAFT_TEMP_FLOOR": "abc"},
            {"PROFILE": "turbo", "ENGRAM_ASYNC": "2"},
            {"PROFILE": "turbo", "ENGRAM_IO_LANES": "9"},
            {"PROFILE": "turbo", "ENGRAM_IO_DEPTH": "64"},
            {"PROFILE": "turbo", "ENGRAM_IO_DEPTH": "8192"},
            {"PROFILE": "turbo", "ENGRAM_IO_DEPTH": "05000"},
            {"PROFILE": "turbo", "L39_PRUNE": "2"},
            {"PROFILE": "turbo", "CALIB_COMM": "2"},
            {"PROFILE": "turbo", "COPY_PREDICT": "2"},
            {"PROFILE": "turbo", "PF_DENSE_NARROW": "off"},
            {"PROFILE": "turbo", "PF_DENSE_NARROW": "2"},
            {"PROFILE": "turbo", "PF_DENSE_NARROW": "1", "TF_DSV41_PF_DENSE_NARROW": "0"},
            {"PROFILE": "turbo", "TOOL_NAME_ALIAS": "false"},
            {"PROFILE": "turbo", "TOOL_NAME_ALIAS": "2"},
            {"PROFILE": "turbo", "TOOL_NAME_ALIAS": "1", "TENSORFOLD_TOOL_NAME_ALIAS": "0"},
            {"PROFILE": "sprint", "FIRST_VERIFY_ROWS": "3"},
            {"PROFILE": "sprint", "FIRST_VERIFY_ROWS": ""},
            {"PROFILE": "sprint", "FIRST_VERIFY_ROWS": "", "TF_DSV41_FIRST_VERIFY_ROWS": "2"},
            {"PROFILE": "sprint", "FIRST_VERIFY_ROWS": "2", "TF_DSV41_FIRST_VERIFY_ROWS": ""},
            {"PROFILE": "sprint", "FIRST_VERIFY_ROWS": "1", "TF_DSV41_FIRST_VERIFY_ROWS": "2"},
            {"PROFILE": "sprint", "MAX_DRAFT_B6": "6"},
            {"PROFILE": "sprint", "MAX_DRAFT_B6": "2", "TF_DSV41_MAX_DRAFT_B6": "3"},
            {"PROFILE": "sprint", "MAX_DRAFT_B8": "6"},
            {"PROFILE": "sprint", "MAX_DRAFT_B8": "2", "TF_DSV41_MAX_DRAFT_B8": "3"},
            {"PROFILE": "sprint", "PF_YIELD_ACTIVE_ROWS": ""},
            {"PROFILE": "sprint", "PF_YIELD_ACTIVE_ROWS": "512"},
            {"PROFILE": "sprint", "PF_YIELD_ACTIVE_ROWS": "1025"},
            {"PROFILE": "sprint", "PF_YIELD_ACTIVE_ROWS": "2064"},
            {"PROFILE": "sprint", "PF_YIELD_ACTIVE_ROWS": "01024"},
            {"PROFILE": "sprint", "PF_YIELD_ACTIVE_ROWS": "02000"},
            {"PROFILE": "sprint", "PF_YIELD_ACTIVE_ROWS": "18446744073709552640"},
            {"PROFILE": "sprint", "PF_YIELD_ACTIVE_ROWS": "1024", "TF_DSV41_PF_YIELD_ACTIVE_ROWS": "1152"},
            {"PROFILE": "sprint", "STREAM_GROUP": "2"},
            {"PROFILE": "sprint", "STREAM_GROUP": "1", "TF_DSV41_STREAM_GROUP": "0"},
            {"PROFILE": "sprint", "CED_REPLY_LOGPROBS": "2"},
            {"PROFILE": "sprint", "CED_REPLY_LOGPROBS": "1", "TF_DSV41_CED_REPLY_LOGPROBS": "0"},
            {"PROFILE": "sprint", "EXTRA_TF_ENV": "TF_DSV41_EXPERT_TOPP=0.85"},
            {"PROFILE": "sprint", "EXTRA_TF_ENV": "TF_DSV41_PF_EXPERT_TOPP=0.85"},
            {"PROFILE": "turbo", "EXTRA_TF_ENV": "TF_TP_ROCE_WFE=1"},
            {"PROFILE": "turbo", "EXTRA_TF_ENV": "TF_DSV41_ENGRAM_ASYNC=1"},
            {"PROFILE": "turbo", "EXTRA_TF_ENV": "TF_DSV41_FAST_BPE=1"},
            {"PROFILE": "turbo", "EXTRA_TF_ENV": "TF_DSV41_COPY_PREDICT=1"},
            {"PROFILE": "turbo", "EXTRA_TF_ENV": "TF_DSV41_PF_DENSE_NARROW=0"},
            {"PROFILE": "turbo", "EXTRA_TF_ENV": "TENSORFOLD_TOOL_NAME_ALIAS=1"},
            {"PROFILE": "sprint", "EXTRA_TF_ENV": "TF_DSV41_FIRST_VERIFY_ROWS=1"},
            {"PROFILE": "sprint", "EXTRA_TF_ENV": "TF_DSV41_MAX_DRAFT_B6=3"},
            {"PROFILE": "sprint", "EXTRA_TF_ENV": "TF_DSV41_MAX_DRAFT_B8=2"},
            {"PROFILE": "sprint", "EXTRA_TF_ENV": "TF_DSV41_PF_YIELD_ACTIVE_ROWS=1024"},
            {"PROFILE": "sprint", "EXTRA_TF_ENV": "TF_DSV41_STREAM_GROUP=1"},
            {"PROFILE": "sprint", "EXTRA_TF_ENV": "TF_DSV41_CED_REPLY_LOGPROBS=1"},
        ):
            with self.subTest(bad=bad):
                r = run_env(bad)
                self.assertNotEqual(r.returncode, 0)


if __name__ == "__main__":
    unittest.main()
