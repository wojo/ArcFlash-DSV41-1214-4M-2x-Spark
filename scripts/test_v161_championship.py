"""Regression tests for the v1.6.1+ 4M Championship profiles, knobs, and unencrypted fabric sync."""

import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent


def _run_bash(script: str, env_extra: dict[str, str] | None = None) -> subprocess.CompletedProcess:
    env = os.environ.copy()
    # Strip any ambient overrides that could leak into config.sh defaults.
    for k in list(env):
        if k.startswith(("PROFILE", "EXPERT_TOPP", "PF_DENSE_FP8", "GM_FP8", "GM_AHEAD",
                         "ENGRAM_X8", "ADMIT_READERS", "ADAPT_BYPASS", "EXTRA_TF_ENV",
                         "CUDA_FUSE_DEC", "PREPARED_", "SESSION_", "VISION_", "UNENCRYPTED_",
                         "FABRIC_SYNC_", "MHC_PROJ_", "MHC_DEFER_", "TOOL_GRAMMAR", "TEMPERATURE",
                         "TOP_", "MIN_P", "TF_DSV41_", "POOL_TOKENS", "KV_SPLIT", "KV_MIRROR",
                         "PREFILL_", "ATTN_SPLIT_", "DRAFT_", "DEPTH_", "BRANCHES_",
                         "X3LD_EPI", "DENSE3_MINB4", "ROUTER_SK", "TAIL_JOIN", "CALIB",
                         "PLAN_DRAW", "ATTN_WRITE", "ROUTER_WIDE", "ROUTER_ROUND",
                         "ROUTER_OWN", "SHORT_JOIN", "PIECE_RUNS", "REPLAY_RUNS",
                         "SEARCH_FIRST", "ENGRAM_CPU", "ENGRAM_SPIN_US", "ENDING_FIRST",
                         "DEBT_BOUND", "FATE_THREADS", "MHC_PF_", "TF_TP_",
                         "DS_HEAD2", "IX_WP_KERNEL", "COEF_LATE", "GM_GU2",
                         "BATCH_SHORT", "ROCE_CPU", "NCCL_")):
            env.pop(k, None)
    if env_extra:
        env.update(env_extra)
    return subprocess.run(
        ["bash", "-euo", "pipefail", "-c", script],
        cwd=REPO,
        env=env,
        text=True,
        capture_output=True,
    )


def _engine_env(env_extra: dict[str, str] | None = None) -> dict[str, str]:
    p = _run_bash(
        "source ./scripts/config.sh; E=(); dsv41_engine_env E; printf '%s\\n' \"${E[@]}\"",
        env_extra,
    )
    assert p.returncode == 0, f"config.sh failed: {p.stderr}"
    out = {}
    for line in p.stdout.splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            out[k] = v
    return out


class ChampionshipProfilesTest(unittest.TestCase):
    def test_four_profiles_matrix(self):
        cases = {
            "turbo":    {"topp": "0.85", "pf_dense": "1", "gm_fp8": "1", "gm_v2": "1", "bypass": "0"},
            "balanced": {"topp": "0.90", "pf_dense": "1", "gm_fp8": "1", "gm_v2": "1", "bypass": "0"},
            "quality":  {"topp": None,   "pf_dense": "1", "gm_fp8": "1", "gm_v2": "1", "bypass": "4"},
            "strict":   {"topp": None,   "pf_dense": "0", "gm_fp8": "0", "gm_v2": "0", "bypass": "4"},
        }
        for profile, want in cases.items():
            with self.subTest(profile=profile):
                env = _engine_env({"PROFILE": profile})
                self.assertEqual(env.get("TF_DSV41_EXPERT_TOPP"), want["topp"])
                self.assertEqual(env["TF_DSV41_PF_DENSE_FP8"], want["pf_dense"])
                self.assertEqual(env["TF_DSV41_GM_FP8"], want["gm_fp8"])
                self.assertEqual(env["TF_DSV41_GM_FP8_V2"], want["gm_v2"])
                self.assertEqual(env["TF_DSV41_CUDA_FUSE_DEC"], "1")
                self.assertEqual(env["TF_DSV41_ROUTER_SK"], "0")
                self.assertEqual(env["TF_DSV41_MHC_PF_FP8_COMM"], "0")
                self.assertEqual(env["TF_DSV41_GM_AHEAD"], "1")
                self.assertEqual(env["TF_DSV41_GM_FP8_AHEAD"], "1")
                self.assertNotIn("TF_DSV41_ENGRAM_X8", env)
                self.assertEqual(env["TF_DSV41_PREPARED_READERS"], "4")
                self.assertEqual(env["TF_DSV41_ADMIT_READERS"], "16")
                self.assertEqual(env["TF_TP_PLAN_DRAW"], "1")
                self.assertEqual(env["TF_DSV41_ATTN_WRITE"], "1")
                self.assertEqual(env["TF_DSV41_ATTN_WRITE_FEW"], "1")
                self.assertEqual(env["TF_DSV41_ROUTER_WIDE"], "1")
                self.assertEqual(env["TF_DSV41_ROUTER_ROUND"], "1")
                self.assertEqual(env["TF_DSV41_ROUTER_OWN"], "1")
                self.assertEqual(env["TF_DSV41_DS_HEAD2"], "1")
                self.assertEqual(env["TF_DSV41_IX_WP_KERNEL"], "1")
                self.assertEqual(env["TF_DSV41_COEF_LATE"], "1")
                self.assertEqual(env["TF_DSV41_MHC_PROJ_MIN_ROWS"], "2")
                self.assertNotIn("TF_DSV41_GM_GU2", env)
                self.assertEqual(env["NCCL_MAX_NCHANNELS"], "4")
                self.assertEqual(env["TF_DSV41_SHORT_JOIN"], "1")
                self.assertEqual(env["TF_DSV41_PIECE_RUNS"], "0")
                self.assertEqual(env["TF_DSV41_REPLAY_RUNS"], "0")
                self.assertEqual(env["TF_DSV41_SEARCH_FIRST"], "1")
                self.assertEqual(env["TF_DSV41_ENGRAM_CPU"], "auto")
                self.assertEqual(env["TF_DSV41_ENGRAM_SPIN_US"], "5000")
                self.assertEqual(env["TF_DSV41_ENDING_FIRST"], "0")
                self.assertEqual(env["TF_DSV41_DEBT_BOUND"], "1")
                self.assertEqual(env["TF_TP_FATE_THREADS"], "1")
                self.assertEqual(env["TF_DSV41_X3LD_EPI"], "1")
                self.assertEqual(env["TF_DSV41_X3LD_EPI_PD_GU"], "2")
                self.assertEqual(env["TF_DSV41_X3LD_EPI_GU_WIDE"], "1")
                self.assertEqual(env["TF_DSV41_X3LD_EPI_GU_FILL"], "4")
                self.assertEqual(env["TF_DSV41_X3LD_GU_SK"], "0")
                self.assertNotIn("TF_DSV41_CALIB_FILE", env)
                self.assertEqual(env["TF_DSV41_POOL_TOKENS"], "4194304")
                self.assertEqual(env["TF_DSV41_KV_SPLIT"], "1")
                self.assertEqual(env["TF_DSV41_KV_MIRROR"], "16384")
                self.assertEqual(env["TF_DSV41_PF_WS_FLOOR_GIB"], "3.2")
                self.assertEqual(env["TF_DSV41_GRAPHS_MAX"], "16")
                self.assertEqual(env["TF_DSV41_SESSION_RAM_MIB"], "64")
                self.assertEqual(env["TF_DSV41_SESSION_MARKS"], "1")
                self.assertEqual(env["TF_DSV41_SESSION_REWIND"], "1")
                self.assertEqual(env["TF_DSV41_PREFILL_SHARE"], "0.92")
                self.assertEqual(env["TF_DSV41_PREFILL_DECODE_ROWS"], "4096")
                self.assertEqual(env["TF_DSV41_PREFILL_CONCURRENT"], "6")
                self.assertEqual(env["TF_DSV41_DRAFT_ATTN_SPLIT_ROWS"], "5")
                self.assertEqual(env["TF_DSV41_DRAFT_TEMP_SCALE"], "0.7")
                self.assertEqual(env["TF_DSV41_PF_8K"], "1")
                self.assertEqual(env["TF_DSV41_RG_TC"], "1")
                self.assertNotIn("TF_DSV41_ENGRAM_WKV_FP8", env)
                p = _run_bash("source ./scripts/config.sh; echo \"$ADAPT_BYPASS\"", {"PROFILE": profile})
                self.assertEqual(p.returncode, 0, p.stderr)
                self.assertEqual(p.stdout.strip(), want["bypass"])

    def test_prepared_only_and_session_and_audit_b_knobs(self):
        key = "a" * 64
        env = _engine_env({
            "PREPARED_ONLY": "1",
            "PREPARED_KEY": key,
            "SESSION_DISK": "0",
            "SESSION_REWIND": "0",
            "SESSION_SKIP_COVERED": "1",
            "SESSION_DELTA": "1",
            "MHC_PROJ_DEFER": "14",
            "MHC_PROJ_MIN_ROWS": "6",
            "TOOL_GRAMMAR": "1",
            "CUDA_FUSE_DEC": "0",
        })
        self.assertEqual(env["TF_DSV41_PREPARED_ONLY"], "1")
        self.assertNotIn("TF_DSV41_PREPARED_WRITE", env)
        self.assertEqual(env["TF_DSV41_PREPARED_KEY"], key)
        self.assertNotIn("TF_DSV41_SESSION_DISK", env)
        self.assertEqual(env["TF_DSV41_SESSION_REWIND"], "0")
        self.assertEqual(env["TF_DSV41_SESSION_SKIP_COVERED"], "1")
        self.assertEqual(env["TF_DSV41_SESSION_DELTA"], "1")
        self.assertEqual(env["TF_DSV41_MHC_PROJ_DEFER"], "14")
        self.assertEqual(env["TF_DSV41_MHC_PROJ_MIN_ROWS"], "6")
        self.assertEqual(env["TENSORFOLD_TOOL_GRAMMAR"], "1")
        self.assertEqual(env["TF_DSV41_CUDA_FUSE_DEC"], "0")

    def test_prepared_knobs_validation(self):
        bad_only = _run_bash("source ./scripts/config.sh; check_prepared_knobs", {"PREPARED_ONLY": "2"})
        self.assertNotEqual(bad_only.returncode, 0)
        bad_key = _run_bash("source ./scripts/config.sh; check_prepared_knobs", {"PREPARED_KEY": "not-hex"})
        self.assertNotEqual(bad_key.returncode, 0)

    def test_unencrypted_fabric_sync_toggle_and_helpers(self):
        prep_text = (REPO / "scripts/prepare.sh").read_text()
        self.assertIn("fabric_sync_dir", prep_text)
        self.assertIn("fabric_sync_image", prep_text)
        self.assertIn("use_unencrypted_fabric_sync", prep_text)
        self.assertIn("DOCKER_BUILDKIT=1", prep_text)

        # Default ON with valid port; toggleable to 0 cleanly.
        p = _run_bash(
            "source ./scripts/config.sh; echo \"$UNENCRYPTED_FABRIC_SYNC $FABRIC_SYNC_PORT\"",
            {},
        )
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertEqual(p.stdout.strip(), "1 18730")

        # Verify use_unencrypted_fabric_sync logic under 1 + peers vs 0 vs missing peer.
        helper_src = re.search(
            r"(fabric_peer_ip\(\).*?^\})",
            prep_text,
            re.S | re.M,
        )
        self.assertIsNotNone(helper_src)
        code = helper_src.group(1)
        ok = _run_bash(
            f"source ./scripts/config.sh; {code}; HEAD_ADDR=10.0.0.1; WORKER_ADDR=10.0.0.2; use_unencrypted_fabric_sync",
            {"UNENCRYPTED_FABRIC_SYNC": "1"},
        )
        self.assertEqual(ok.returncode, 0)
        off = _run_bash(
            f"source ./scripts/config.sh; {code}; HEAD_ADDR=10.0.0.1; WORKER_ADDR=10.0.0.2; use_unencrypted_fabric_sync",
            {"UNENCRYPTED_FABRIC_SYNC": "0"},
        )
        self.assertNotEqual(off.returncode, 0)
        no_peer = _run_bash(
            f"source ./scripts/config.sh; {code}; HEAD_ADDR=10.0.0.1; WORKER_ADDR=''; FABRIC_PEER=''; use_unencrypted_fabric_sync",
            {"UNENCRYPTED_FABRIC_SYNC": "1"},
        )
        self.assertNotEqual(no_peer.returncode, 0)

    def test_prefill_chunk_and_share_overrides(self):
        # Setting PREFILL_CHUNK<=2048 with PF_8K unset auto-disables PF_8K and syncs PREFILL_ROWS.
        env = _engine_env({"PREFILL_CHUNK": "2048", "PREFILL_SHARE": "0.75"})
        self.assertNotIn("TF_DSV41_PF_8K", env)
        self.assertEqual(env["TF_DSV41_PREFILL_CHUNK"], "2048")
        self.assertEqual(env["TF_DSV41_PREFILL_ROWS"], "2048")
        self.assertEqual(env["TF_DSV41_PREFILL_SHARE"], "0.75")
        # Explicit PF_8K=1 with PREFILL_CHUNK=2048 must still fail preflight validation.
        bad = _run_bash("source ./scripts/config.sh; check_prefill_rows", {"PF_8K": "1", "PREFILL_CHUNK": "2048"})
        self.assertNotEqual(bad.returncode, 0)
        self.assertIn("PF_8K=1 requires PREFILL_CHUNK", bad.stderr)

    def test_extra_forwarded_engine_knobs(self):
        env = _engine_env({
            "DRAFT_TEMP_SCALE": "0.7",
            "ATTN_SPLIT_P2": "0",
            "ATTN_SPLIT_ROWS": "4",
            "ATTN_SPLIT_SWA_ROWS": "2",
            "DRAFT_ATTN_SPLIT_ROWS": "5",
            "DEPTH_HOST_MS": "1.2",
            "DEPTH_FAIR": "0.25",
            "BRANCHES_PRIO": "side",
            "PREFILL_DECODE_ROWS": "640",
            "MHC_DEFER_AT": "0",
            "MHC_PROJ_DEFER": "14",
            "X3LD_EPI": "1",
            "DENSE3_MINB4": "0",
            "ROUTER_SK": "0",
            "TAIL_JOIN": "0",
            "CALIB": "none",
            "ENGRAM_X8": "1",
            "GM_AHEAD": "0",
            "GM_FP8_AHEAD": "0",
            "PREPARED_READERS": "8",
            "ADMIT_READERS": "8",
            "EXTRA_TF_ENV": "TF_CUSTOM_A=1 TF_CUSTOM_B=foo",
        })
        self.assertEqual(env["TF_DSV41_DRAFT_TEMP_SCALE"], "0.7")
        self.assertEqual(env["TF_DSV41_ATTN_SPLIT_P2"], "0")
        self.assertEqual(env["TF_DSV41_ATTN_SPLIT_ROWS"], "4")
        self.assertEqual(env["TF_DSV41_ATTN_SPLIT_SWA_ROWS"], "2")
        self.assertEqual(env["TF_DSV41_DRAFT_ATTN_SPLIT_ROWS"], "5")
        self.assertEqual(env["TF_DSV41_DEPTH_HOST_MS"], "1.2")
        self.assertEqual(env["TF_DSV41_DEPTH_FAIR"], "0.25")
        self.assertEqual(env["TF_DSV41_BRANCHES_PRIO"], "side")
        self.assertEqual(env["TF_DSV41_PREFILL_DECODE_ROWS"], "640")
        self.assertEqual(env["TF_DSV41_MHC_DEFER_AT"], "0")
        self.assertEqual(env["TF_DSV41_MHC_PROJ_DEFER"], "14")
        self.assertEqual(env["TF_DSV41_X3LD_EPI"], "1")
        self.assertNotIn("TF_DSV41_DENSE3_MINB4", env)
        self.assertEqual(env["TF_DSV41_ROUTER_SK"], "0")
        self.assertEqual(env["TF_DSV41_TAIL_JOIN"], "0")
        self.assertEqual(env["TF_DSV41_CALIB"], "none")
        self.assertEqual(env["TF_DSV41_ENGRAM_X8"], "1")
        self.assertNotIn("TF_DSV41_GM_AHEAD", env)
        self.assertNotIn("TF_DSV41_GM_FP8_AHEAD", env)
        self.assertEqual(env["TF_DSV41_PREPARED_READERS"], "8")
        self.assertEqual(env["TF_DSV41_ADMIT_READERS"], "8")
        self.assertEqual(env["TF_CUSTOM_A"], "1")
        self.assertEqual(env["TF_CUSTOM_B"], "foo")

    def test_v120_knobs_and_interactions(self):
        # All v1.2.0 knobs can be toggled individually for A/B testing.
        env = _engine_env({
            "PLAN_DRAW": "0",
            "ATTN_WRITE": "0",
            "ATTN_WRITE_FEW": "0",
            "ROUTER_WIDE": "0",
            "ROUTER_ROUND": "0",
            "ROUTER_OWN": "0",
            "DS_HEAD2": "0",
            "IX_WP_KERNEL": "0",
            "COEF_LATE": "0",
            "MHC_PROJ_MIN_ROWS": "0",
            "GM_GU2": "1",
            "NCCL_PROXY_CPUSET": "5-9,15-17",
            "SHORT_JOIN": "0",
            "SEARCH_FIRST": "0",
            "ENGRAM_CPU": "off",
            "ENGRAM_SPIN_US": "5000",
            "ENDING_FIRST": "1",
            "DEBT_BOUND": "0",
            "FATE_THREADS": "0",
            "X3LD_EPI": "1",
            "X3LD_EPI_PD_GU": "2",
            "X3LD_EPI_GU_WIDE": "1",
            "X3LD_EPI_GU_FILL": "4",
            "CALIB": "measure",
            "CALIB_FILE": "/cache/calib-zig/fixed.json",
        })
        self.assertNotIn("TF_TP_PLAN_DRAW", env)
        self.assertEqual(env["TF_DSV41_ATTN_WRITE"], "0")
        self.assertEqual(env["TF_DSV41_ATTN_WRITE_FEW"], "0")
        self.assertEqual(env["TF_DSV41_ROUTER_WIDE"], "0")
        self.assertEqual(env["TF_DSV41_ROUTER_ROUND"], "0")
        self.assertEqual(env["TF_DSV41_ROUTER_OWN"], "0")
        self.assertEqual(env["TF_DSV41_DS_HEAD2"], "0")
        self.assertEqual(env["TF_DSV41_IX_WP_KERNEL"], "0")
        self.assertEqual(env["TF_DSV41_COEF_LATE"], "0")
        self.assertEqual(env["TF_DSV41_MHC_PROJ_MIN_ROWS"], "0")
        self.assertEqual(env["TF_DSV41_GM_GU2"], "1")
        self.assertEqual(env["NCCL_PROXY_CPUSET"], "5-9,15-17")
        self.assertEqual(env["TF_DSV41_SHORT_JOIN"], "0")
        self.assertEqual(env["TF_DSV41_PIECE_RUNS"], "1")
        self.assertEqual(env["TF_DSV41_REPLAY_RUNS"], "1")
        self.assertEqual(env["TF_DSV41_SEARCH_FIRST"], "0")
        self.assertEqual(env["TF_DSV41_ENGRAM_CPU"], "off")
        self.assertNotIn("TF_DSV41_ENGRAM_SPIN_US", env)
        self.assertEqual(env["TF_DSV41_ENDING_FIRST"], "1")
        self.assertNotIn("TF_DSV41_DEBT_BOUND", env)
        self.assertEqual(env["TF_TP_FATE_THREADS"], "0")
        self.assertEqual(env["TF_DSV41_X3LD_EPI_PD_GU"], "2")
        self.assertEqual(env["TF_DSV41_X3LD_EPI_GU_WIDE"], "1")
        self.assertEqual(env["TF_DSV41_X3LD_EPI_GU_FILL"], "4")
        self.assertEqual(env["TF_DSV41_CALIB"], "measure")
        self.assertEqual(env["TF_DSV41_CALIB_FILE"], "/cache/calib-zig/fixed.json")
        # Setting PREFILL_OLDEST_PCT > 0 forces ENDING_FIRST=0 even if ENDING_FIRST=1 was set.
        oldest = _engine_env({"PREFILL_OLDEST_PCT": "25", "ENDING_FIRST": "1"})
        self.assertEqual(oldest["TF_DSV41_PREFILL_OLDEST_PCT"], "25")
        self.assertEqual(oldest["TF_DSV41_ENDING_FIRST"], "0")
        # BRANCHES=0 suppresses SEARCH_FIRST cleanly; MHC_PF_SPLIT=0 suppresses ROUTER_OWN cleanly.
        no_br = _engine_env({"BRANCHES": "0", "MHC_PF_SPLIT": "0"})
        self.assertNotIn("TF_DSV41_SEARCH_FIRST", no_br)
        self.assertNotIn("TF_DSV41_ROUTER_OWN", no_br)
        # Explicit PIECE_RUNS=1 or KV_SPLIT=1 + KV_MIRROR=0 auto-disables SHORT_JOIN cleanly.
        legacy_runs = _engine_env({"PIECE_RUNS": "1"})
        self.assertEqual(legacy_runs["TF_DSV41_SHORT_JOIN"], "0")
        self.assertEqual(legacy_runs["TF_DSV41_PIECE_RUNS"], "1")
        no_mirror = _engine_env({"KV_SPLIT": "1", "KV_MIRROR": "0"})
        self.assertEqual(no_mirror["TF_DSV41_SHORT_JOIN"], "0")
        # KV_SPLIT=0 must auto-zero KV_MIRROR so it never hits MirrorNeedsSplit.
        no_split = _engine_env({"KV_SPLIT": "0"})
        self.assertEqual(no_split["TF_DSV41_KV_SPLIT"], "0")
        self.assertEqual(no_split["TF_DSV41_KV_MIRROR"], "0")
        self.assertEqual(no_split["TF_DSV41_SHORT_JOIN"], "1")

    def test_sprint_profile(self):
        env = _engine_env({"PROFILE": "sprint"})
        self.assertEqual(env["TF_DSV41_EXPERT_TOPP"], "0.85")
        self.assertEqual(env["TF_DSV41_PF_DENSE_FP8"], "1")
        self.assertEqual(env["TF_DSV41_GM_FP8"], "1")
        self.assertEqual(env["TF_DSV41_GM_FP8_V2"], "1")
        self.assertEqual(env["TF_DSV41_KV_SPLIT"], "0")
        self.assertEqual(env["TF_DSV41_KV_MIRROR"], "0")
        self.assertEqual(env["TF_DSV41_POOL_TOKENS"], "1894400")
        self.assertNotIn("TF_DSV41_SESSION_DISK", env)
        self.assertEqual(env["TF_DSV41_PREFILL_SHARE"], "0.95")
        self.assertEqual(env["TF_DSV41_ENDING_FIRST"], "1")
        self.assertEqual(env["TF_DSV41_PREFILL_DECODE_ROWS"], "8064")
        self.assertEqual(env["TF_DSV41_BATCH_SHORT"], "2048")
        self.assertEqual(env["TF_DSV41_GM_GU2"], "1")
        self.assertEqual(env["TF_DSV41_COEF_LATE"], "1")
        self.assertEqual(env["TF_DSV41_MHC_PROJ_MIN_ROWS"], "2")
        self.assertEqual(env["TF_DSV41_CALIB"], "measure")
        self.assertEqual(env["TF_TP_ROCE_CPU"], "18")
        self.assertEqual(env["NCCL_MAX_NCHANNELS"], "8")
        self.assertEqual(env["TF_DSV41_DS_HEAD2"], "1")
        self.assertEqual(env["TF_DSV41_IX_WP_KERNEL"], "1")
        p = _run_bash("source ./scripts/config.sh; echo \"$ADAPT_BYPASS\"", {"PROFILE": "sprint"})
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertEqual(p.stdout.strip(), "0")

    def test_vision_on_worker_auto_and_sampling_flags_validation(self):
        # Invalid sampling flags must be refused cleanly by start.sh preflight.
        p = _run_bash("bash start.sh --help")
        self.assertEqual(p.returncode, 0)
        bad_temp = _run_bash("DRY_RUN=1 WORKER=test-peer bash start.sh", {"TEMPERATURE": "-1"})
        self.assertNotEqual(bad_temp.returncode, 0)
        self.assertIn("TEMPERATURE must be", bad_temp.stderr)
        bad_topp = _run_bash("DRY_RUN=1 WORKER=test-peer bash start.sh", {"TOP_P": "1.5"})
        self.assertNotEqual(bad_topp.returncode, 0)
        self.assertIn("TOP_P must be", bad_topp.stderr)


if __name__ == "__main__":
    unittest.main()
