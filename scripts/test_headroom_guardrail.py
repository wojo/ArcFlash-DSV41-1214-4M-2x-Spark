"""Validate ArcFlash v1.8.0 auto-headroom guardrail without contacting either node."""
import os
import subprocess
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLEAR_KEYS = (
    "PROFILE",
    "POOL_TOKENS",
    "GRAPHS_MAX",
    "TF_DSV41_GRAPHS_MAX",
    "PF_WS_FLOOR_GIB",
    "TF_DSV41_PF_WS_FLOOR_GIB",
    "GRAPH_FLOOR_GIB",
    "TF_DSV41_GRAPH_FLOOR_GIB",
    "VISION",
    "VISION_IDLE_UNLOAD_S",
    "AUTO_HEADROOM_GUARDRAIL",
)


def run_guardrail(attic0, attic1, min_gib="", extra_env=None):
    env = os.environ.copy()
    for k in CLEAR_KEYS:
        env.pop(k, None)
    if extra_env:
        env.update(extra_env)
    script = (
        'source scripts/config.sh; '
        'resolve_runtime_floors; '
        f'apply_headroom_guardrail "{attic0}" "{attic1}" "{min_gib}"; '
        'dsv41_engine_env E; '
        'printf "POOL_TOKENS=%s\\nPF_WS_FLOOR_GIB=%s\\nGRAPH_FLOOR_GIB=%s\\nGRAPHS_MAX=%s\\nVISION_IDLE_UNLOAD_S=%s\\n" '
        '"$POOL_TOKENS" "$PF_WS_FLOOR_GIB" "$GRAPH_FLOOR_GIB" "$GRAPHS_MAX" "$VISION_IDLE_UNLOAD_S"; '
        'printf "%s\\n" "${E[@]}" | grep -E "^TF_DSV41_(POOL_TOKENS|PF_WS_FLOOR_GIB|GRAPH_FLOOR_GIB|GRAPHS_MAX)="'
    )
    return subprocess.run(["bash", "-euc", script], cwd=REPO, env=env, capture_output=True, text=True)


def parse_kv(stdout):
    out = {}
    for line in stdout.splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            out[k] = v
    return out


class HeadroomGuardrailTests(unittest.TestCase):
    def test_headless_with_attic_keeps_4m_untouched(self):
        for profile in ("quality", "rb-quality", "turbo"):
            with self.subTest(profile=profile):
                r = run_guardrail(1, 1, "117.3", {"PROFILE": profile})
                self.assertEqual(r.returncode, 0, r.stderr)
                kv = parse_kv(r.stdout)
                self.assertEqual(kv["POOL_TOKENS"], "4194304")
                self.assertEqual(kv["TF_DSV41_POOL_TOKENS"], "4194304")
                self.assertNotIn("Auto-headroom guardrail", r.stderr)

    def test_headless_without_attic_caps_to_2m(self):
        for profile in ("quality", "rb-quality", "turbo"):
            with self.subTest(profile=profile):
                r = run_guardrail(1, 0, "115.4", {"PROFILE": profile})
                self.assertEqual(r.returncode, 0, r.stderr)
                kv = parse_kv(r.stdout)
                self.assertEqual(kv["POOL_TOKENS"], "2097152")
                self.assertEqual(kv["TF_DSV41_POOL_TOKENS"], "2097152")
                self.assertIn("Auto-headroom guardrail", r.stderr)
                self.assertIn("2097152", r.stderr)

    def test_tight_memavail_caps_to_1_5m_and_tightens_defaults(self):
        r = run_guardrail(0, 0, "112.5", {"PROFILE": "quality"})
        self.assertEqual(r.returncode, 0, r.stderr)
        kv = parse_kv(r.stdout)
        self.assertEqual(kv["POOL_TOKENS"], "1572864")
        self.assertEqual(kv["PF_WS_FLOOR_GIB"], "2.0")
        self.assertEqual(kv["GRAPH_FLOOR_GIB"], "4.0")
        self.assertEqual(kv["GRAPHS_MAX"], "32")
        self.assertEqual(kv["VISION_IDLE_UNLOAD_S"], "15")
        self.assertIn("VISION_ADAPTIVE_TOKENS=1", r.stderr)

    def test_desktop_gui_low_memavail_caps_to_1m(self):
        r = run_guardrail(0, 0, "109.2", {"PROFILE": "quality"})
        self.assertEqual(r.returncode, 0, r.stderr)
        kv = parse_kv(r.stdout)
        self.assertEqual(kv["POOL_TOKENS"], "1048576")
        self.assertEqual(kv["PF_WS_FLOOR_GIB"], "2.0")
        self.assertEqual(kv["GRAPH_FLOOR_GIB"], "4.0")
        self.assertEqual(kv["GRAPHS_MAX"], "32")
        self.assertEqual(kv["VISION_IDLE_UNLOAD_S"], "15")

    def test_explicit_overrides_never_clobbered(self):
        r = run_guardrail(0, 0, "109.0", {"PROFILE": "quality", "POOL_TOKENS": "4194304"})
        self.assertEqual(r.returncode, 0, r.stderr)
        kv = parse_kv(r.stdout)
        self.assertEqual(kv["POOL_TOKENS"], "4194304")
        self.assertNotIn("Auto-headroom guardrail", r.stderr)

        r2 = run_guardrail(0, 0, "112.0", {"PROFILE": "quality", "GRAPHS_MAX": "48", "VISION_IDLE_UNLOAD_S": "60"})
        self.assertEqual(r2.returncode, 0, r2.stderr)
        kv2 = parse_kv(r2.stdout)
        self.assertEqual(kv2["POOL_TOKENS"], "1572864")
        self.assertEqual(kv2["GRAPHS_MAX"], "48")
        self.assertEqual(kv2["VISION_IDLE_UNLOAD_S"], "60")

    def test_sprint_and_disable_flag_untouched(self):
        r_sprint = run_guardrail(0, 0, "109.0", {"PROFILE": "sprint"})
        self.assertEqual(r_sprint.returncode, 0, r_sprint.stderr)
        self.assertEqual(parse_kv(r_sprint.stdout)["POOL_TOKENS"], "1894400")

        r_off = run_guardrail(0, 0, "109.0", {"PROFILE": "quality", "AUTO_HEADROOM_GUARDRAIL": "0"})
        self.assertEqual(r_off.returncode, 0, r_off.stderr)
        self.assertEqual(parse_kv(r_off.stdout)["POOL_TOKENS"], "4194304")


if __name__ == "__main__":
    unittest.main()
