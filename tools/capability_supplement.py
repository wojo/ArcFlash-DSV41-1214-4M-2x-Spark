#!/usr/bin/env python3
"""Generate a SparkModelBench capability_supplement.json for DeepSeek-V4.1-Flash reasoning modes.

Probes the three model-specific reasoning controls beyond the standard low/high
probes already recorded in capabilities.json:
  1. thinking_off:    chat_template_kwargs.enable_thinking = false
  2. max_effort:      reasoning_effort = "max"
  3. thinking_budget: non-preset integer thinking_budget (default: 96), run on
                      the same multi-step puzzle as max_effort to verify that the
                      numeric budget visibly caps reasoning tokens below max_effort.

The output matches SparkModelBench's leaderboard/capabilities.py:read_receipt()
schema (top-level feature dict with request, response, and check; zero HTTP
headers, credentials, or endpoint URLs recorded in the artifact).
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import sys
import urllib.error
import urllib.request
from typing import Any, Callable

DEFAULT_A = 286
DEFAULT_BUDGET = 96
PUZZLE_PROMPT = (
    "Find the smallest positive integer n such that n is divisible by 7, "
    "n+1 is divisible by 8, and n+2 is divisible by 9. "
    "Show no work, return only the integer."
)
PUZZLE_ANSWER = "7"


def _reasoning_text(message: dict[str, Any]) -> str:
    val = message.get("reasoning_content")
    if not val:
        val = message.get("reasoning")
    return val if isinstance(val, str) else ""


def _answer_text(message: dict[str, Any]) -> str:
    val = message.get("content")
    return val.strip() if isinstance(val, str) else ""


def _reasoning_tokens(response: dict[str, Any]) -> int | None:
    usage = response.get("usage")
    if not isinstance(usage, dict):
        return None
    details = usage.get("completion_tokens_details")
    if isinstance(details, dict) and isinstance(details.get("reasoning_tokens"), int):
        return details["reasoning_tokens"]
    return None


def build_requests(model: str, a: int = DEFAULT_A, budget: int = DEFAULT_BUDGET) -> list[dict[str, Any]]:
    off_messages = [{"role": "user", "content": f"Calculate {a} times 13. Return only the number."}]
    puzzle_messages = [{"role": "user", "content": PUZZLE_PROMPT}]
    return [
        {
            "mode": "thinking_off",
            "path": "/v1/chat/completions",
            "body": {
                "model": model,
                "messages": off_messages,
                "temperature": 0,
                "max_tokens": 256,
                "chat_template_kwargs": {"enable_thinking": False},
            },
        },
        {
            "mode": "max_effort",
            "path": "/v1/chat/completions",
            "body": {
                "model": model,
                "messages": puzzle_messages,
                "temperature": 0,
                "max_tokens": 2048,
                "reasoning_effort": "max",
            },
        },
        {
            "mode": "thinking_budget",
            "path": "/v1/chat/completions",
            "body": {
                "model": model,
                "messages": puzzle_messages,
                "temperature": 0,
                "max_tokens": 2048,
                "thinking_budget": budget,
            },
        },
    ]


def evaluate_response(mode: str, response: dict[str, Any], expected_num: str) -> tuple[bool, str]:
    try:
        choice = response["choices"][0]
        finish_reason = choice.get("finish_reason")
        message = choice["message"]
    except (KeyError, IndexError, TypeError) as exc:
        return False, f"malformed response: {exc}"
    if finish_reason != "stop":
        return False, f"finish_reason={finish_reason!r} (expected 'stop')"
    ans = _answer_text(message)
    if ans != expected_num:
        return False, f"content={ans!r} (expected {expected_num!r})"
    reasoning = _reasoning_text(message)
    if mode == "thinking_off":
        if reasoning:
            return False, f"unexpected reasoning present ({len(reasoning)} chars)"
        return True, "ok"
    if not reasoning:
        return False, "missing reasoning / reasoning_content"
    return True, "ok"


def capture_supplement(
    send: Callable[[str, dict[str, Any]], dict[str, Any]],
    model: str,
    *,
    a: int = DEFAULT_A,
    budget: int = DEFAULT_BUDGET,
    build_note: str = "",
) -> tuple[dict[str, Any], bool]:
    expected_by_mode = {
        "thinking_off": str(a * 13),
        "max_effort": PUZZLE_ANSWER,
        "thinking_budget": PUZZLE_ANSWER,
    }
    requests = build_requests(model, a=a, budget=budget)
    responses: list[dict[str, Any]] = []
    by_mode: dict[str, dict[str, Any]] = {}
    results: dict[str, bool] = {}
    details: dict[str, str] = {}

    for req in requests:
        mode = req["mode"]
        resp = send(req["path"], req["body"])
        responses.append({"mode": mode, "response": resp})
        by_mode[mode] = resp
        ok, detail = evaluate_response(mode, resp, expected_by_mode[mode])
        results[mode] = ok
        details[mode] = detail

    # Verify numeric thinking_budget visibly capped reasoning below max_effort when token counts are reported.
    if results.get("max_effort") and results.get("thinking_budget"):
        max_rt = _reasoning_tokens(by_mode["max_effort"])
        bud_rt = _reasoning_tokens(by_mode["thinking_budget"])
        if max_rt is not None and bud_rt is not None:
            if bud_rt < max_rt and bud_rt <= budget + 16:
                details["thinking_budget"] = f"ok (reasoning_tokens={bud_rt} capped vs max_effort={max_rt})"
            else:
                results["thinking_budget"] = False
                details["thinking_budget"] = (
                    f"budget did not visibly cap reasoning (budget={budget}, "
                    f"thinking_budget_rt={bud_rt}, max_effort_rt={max_rt})"
                )

    passed = all(results.values())
    desc = (
        "Verify remaining DeepSeek-V4.1-Flash reasoning controls beyond the "
        "low/high probes in capabilities.json: chat_template_kwargs.enable_thinking=false, "
        f"reasoning_effort=max, and non-preset numeric thinking_budget={budget} "
        "(demonstrably capping reasoning_tokens below max_effort on the identical prompt)."
    )
    if build_note:
        desc = f"{desc} {build_note.strip()}"

    supplement = {
        "reasoning": {
            "request": requests,
            "response": responses,
            "check": {
                "description": desc,
                "expected": {
                    "thinking_off": f"finish_reason == stop, content == {expected_by_mode['thinking_off']}, and no reasoning/reasoning_content",
                    "max_effort": f"finish_reason == stop, content == {PUZZLE_ANSWER}, and non-empty reasoning/reasoning_content",
                    "thinking_budget": (
                        f"finish_reason == stop, content == {PUZZLE_ANSWER}, "
                        f"non-empty reasoning/reasoning_content, and reasoning_tokens capped near {budget} (< max_effort)"
                    ),
                },
                "results": results,
                "details": details,
                "passed": passed,
            },
        }
    }
    return supplement, passed


def _http_json(base_url: str, path: str, body: dict[str, Any] | None, api_key: str, timeout: float) -> dict[str, Any]:
    url = base_url.rstrip("/") + path
    headers = {"Accept": "application/json"}
    data = None
    if body is not None:
        headers["Content-Type"] = "application/json"
        data = json.dumps(body).encode("utf-8")
    if api_key:
        headers["Authorization"] = f"Bearer {api_key}"
    req = urllib.request.Request(url, data=data, headers=headers, method="POST" if data is not None else "GET")
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def discover_model(base_url: str, api_key: str, timeout: float) -> str:
    data = _http_json(base_url, "/v1/models", None, api_key, timeout)
    models = data.get("data") or []
    if not models or not models[0].get("id"):
        raise RuntimeError("No model IDs returned by /v1/models; pass --model explicitly.")
    return str(models[0]["id"])


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--base-url", default=os.environ.get("OPENAI_BASE_URL", "http://127.0.0.1:8888"),
                    help="OpenAI-compatible server base URL (default: http://127.0.0.1:8888)")
    ap.add_argument("--model", default="", help="Model ID to query (default: auto-discover from /v1/models)")
    ap.add_argument("--api-key", default=os.environ.get("OPENAI_API_KEY", ""),
                    help="Optional Bearer token (never written to the output file)")
    ap.add_argument("--a", type=int, default=DEFAULT_A, help=f"Multiplicand for a*13 check (default: {DEFAULT_A})")
    ap.add_argument("--budget", type=int, default=DEFAULT_BUDGET,
                    help=f"Non-preset integer thinking_budget to test (default: {DEFAULT_BUDGET})")
    ap.add_argument("--build-note", default="", help="Optional build/commit note recorded in check.description")
    ap.add_argument("--timeout", type=float, default=180.0, help="Per-request HTTP timeout in seconds")
    ap.add_argument("--out", required=True, help="Output path for capability_supplement.json")
    ap.add_argument("--allow-fail", action="store_true", help="Exit 0 even if a check fails (still writes JSON)")
    args = ap.parse_args(argv)

    if args.budget <= 0:
        ap.error("--budget must be a positive integer")

    model = args.model or discover_model(args.base_url, args.api_key, args.timeout)

    def send(path: str, payload: dict[str, Any]) -> dict[str, Any]:
        return _http_json(args.base_url, path, payload, args.api_key, args.timeout)

    supplement, passed = capture_supplement(send, model, a=args.a, budget=args.budget, build_note=args.build_note)

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = out_path.with_suffix(out_path.suffix + ".tmp")
    tmp_path.write_text(json.dumps(supplement, indent=2) + "\n", encoding="utf-8")
    tmp_path.replace(out_path)

    for mode, ok in supplement["reasoning"]["check"]["results"].items():
        detail = supplement["reasoning"]["check"]["details"][mode]
        print(f"reasoning/{mode}: {'PASS' if ok else 'FAIL'} ({detail})")
    print(f"Wrote {out_path} (passed={passed})")
    return 0 if (passed or args.allow_fail) else 1


if __name__ == "__main__":
    raise SystemExit(main())
