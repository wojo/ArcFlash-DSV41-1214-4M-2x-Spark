"""Unit tests for tools/capability_supplement.py and SparkModelBench read_receipt() compatibility."""
from __future__ import annotations

import json
from pathlib import Path
import sys
import tempfile
import unittest

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import capability_supplement as cs  # noqa: E402


def _mock_reply(
    content: str,
    reasoning: str | None = None,
    finish_reason: str = "stop",
    reasoning_tokens: int | None = None,
) -> dict:
    msg = {"role": "assistant", "content": content}
    if reasoning is not None:
        msg["reasoning_content"] = reasoning
    usage: dict = {"prompt_tokens": 25, "completion_tokens": 12, "total_tokens": 37}
    if reasoning_tokens is not None:
        usage["completion_tokens_details"] = {"reasoning_tokens": reasoning_tokens}
    return {
        "id": "chatcmpl-test",
        "object": "chat.completion",
        "created": 1798114962,
        "model": "DeepSeek-V4.1-Flash-1214",
        "choices": [{"index": 0, "message": msg, "finish_reason": finish_reason}],
        "usage": usage,
    }


def _read_receipt_schema_check(folder: Path, required: set[str]) -> dict:
    """Exact mirror of SparkModelBench leaderboard/capabilities.py:read_receipt()."""
    receipt = json.loads((folder / "capabilities.json").read_text())
    if "supplement" in receipt:
        raise ValueError("keep supplementary evidence separate from the probe receipt")
    extra = folder / "capability_supplement.json"
    if extra.exists():
        supplement = json.loads(extra.read_text())
        if not isinstance(supplement, dict) or not set(supplement) <= set(required):
            raise ValueError("supplement must describe features from the reference profile")
        for evidence in supplement.values():
            if not isinstance(evidence, dict) or not all(evidence.get(k) for k in ("request", "response", "check")):
                raise ValueError("supplements require request, response and check")
        receipt["supplement"] = supplement
    return receipt


class CapabilitySupplementTest(unittest.TestCase):
    def test_capture_passes_all_three_modes_and_matches_read_receipt_schema(self):
        seen = []

        def send(path: str, body: dict) -> dict:
            seen.append((path, body))
            if body.get("chat_template_kwargs", {}).get("enable_thinking") is False:
                return _mock_reply("3718", reasoning=None, reasoning_tokens=0)
            if body.get("reasoning_effort") == "max":
                return _mock_reply("7", reasoning="n=7 satisfies 7|7, 8|8, 9|9.", reasoning_tokens=172)
            if body.get("thinking_budget") == 96:
                return _mock_reply("7", reasoning="Check n=7: 7, 8, 9.", reasoning_tokens=97)
            raise AssertionError(f"Unexpected payload: {body}")

        supplement, passed = cs.capture_supplement(
            send,
            "DeepSeek-V4.1-Flash-1214",
            a=286,
            budget=96,
            build_note="Captured on ArcFlash v1.2.0.",
        )
        self.assertTrue(passed)
        self.assertEqual(len(seen), 3)
        self.assertEqual([r["mode"] for r in supplement["reasoning"]["request"]],
                         ["thinking_off", "max_effort", "thinking_budget"])
        self.assertTrue(supplement["reasoning"]["check"]["passed"])
        self.assertIn("ArcFlash v1.2.0", supplement["reasoning"]["check"]["description"])

        # Validate against exact SparkModelBench read_receipt() contract.
        required = {"text", "chat", "tools", "reasoning", "context", "vision"}
        with tempfile.TemporaryDirectory() as td:
            folder = Path(td)
            (folder / "capabilities.json").write_text(json.dumps({"version": 1, "checks": {}}))
            (folder / "capability_supplement.json").write_text(json.dumps(supplement, indent=2))
            merged = _read_receipt_schema_check(folder, required)
            self.assertIn("supplement", merged)
            self.assertIn("reasoning", merged["supplement"])
            # If SparkModelBench checkout is present locally, verify against it directly too.
            smb_cap = Path("/tmp/smb-pr-submit/leaderboard/capabilities.py")
            if smb_cap.exists():
                sys.path.insert(0, str(smb_cap.parent))
                try:
                    import capabilities as smb_mod
                    direct = smb_mod.read_receipt(folder, required)
                    self.assertEqual(direct["supplement"], supplement)
                finally:
                    sys.path.remove(str(smb_cap.parent))

    def test_detects_failures_for_each_mode(self):
        # thinking_off leaking reasoning must fail.
        ok, detail = cs.evaluate_response("thinking_off", _mock_reply("3718", reasoning="oops"), "3718")
        self.assertFalse(ok)
        self.assertIn("unexpected reasoning", detail)

        # max_effort missing reasoning must fail.
        ok, detail = cs.evaluate_response("max_effort", _mock_reply("3718", reasoning=None), "3718")
        self.assertFalse(ok)
        self.assertIn("missing reasoning", detail)

        # thinking_budget with wrong answer or truncated finish_reason must fail.
        ok, detail = cs.evaluate_response("thinking_budget", _mock_reply("9999", reasoning="calc"), "3718")
        self.assertFalse(ok)
        self.assertIn("content='9999'", detail)
        ok, detail = cs.evaluate_response("thinking_budget", _mock_reply("3718", reasoning="calc", finish_reason="length"), "3718")
        self.assertFalse(ok)
        self.assertIn("finish_reason='length'", detail)


if __name__ == "__main__":
    unittest.main()
