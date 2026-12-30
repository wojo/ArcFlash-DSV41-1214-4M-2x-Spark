import argparse
import json
import os
from tokenizers import Tokenizer


BOS = "<｜begin▁of▁sentence｜>"
EOS = "<｜end▁of▁sentence｜>"
SYSTEM = "<｜System｜>"
USER = "<｜User｜>"
ASSISTANT = "<｜Assistant｜>"
THINK_OPEN = "<think>"
THINK_END = "</think>"


def render_parts(prompt, reasoning, content, effort=75):
    prefix = (
        f"{BOS}{SYSTEM}"
        f"Reasoning Effort: {effort} (range 1-100, the higher the value, the more thorough the reasoning)\n\n"
        f"{USER}{prompt}{ASSISTANT}{THINK_OPEN}"
    )
    suffix = f"{THINK_END}{content}{EOS}"
    return prefix, reasoning, suffix


def assign_buckets(n_prefix, n_reason, n_suffix, early_frac=0.30, late_frac=0.20, close_tokens=16):
    buckets = [0] * n_prefix
    if n_reason > 0:
        early_end = max(1, int(n_reason * early_frac))
        close_start = max(early_end, n_reason - close_tokens)
        late_start = max(early_end, min(close_start, int(n_reason * (1.0 - late_frac))))
        for i in range(n_reason):
            if i < early_end:
                buckets.append(1)
            elif i < late_start:
                buckets.append(2)
            elif i < close_start:
                buckets.append(3)
            else:
                buckets.append(4)
    buckets.extend([5] * n_suffix)
    return buckets


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--traces", required=True)
    ap.add_argument("--tokenizer", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--layer-lo", type=int, default=16)
    ap.add_argument("--layer-hi", type=int, default=39)
    ap.add_argument("--min-reason-tokens", type=int, default=120)
    ap.add_argument("--min-content-tokens", type=int, default=8)
    ap.add_argument("--max-seq-len", type=int, default=8192)
    ap.add_argument("--max-samples-per-bucket", type=int, default=256)
    ap.add_argument("--effort", type=int, default=75)
    ap.add_argument("--early-frac", type=float, default=0.30)
    ap.add_argument("--late-frac", type=float, default=0.20)
    ap.add_argument("--close-tokens", type=int, default=16)
    args = ap.parse_args()

    tok = Tokenizer.from_file(args.tokenizer)
    seqs = []
    counts = [0] * 6
    skipped = 0

    with open(args.traces, "r", encoding="utf-8") as f:
        for ln in f:
            ln = ln.strip()
            if not ln:
                continue
            rec = json.loads(ln)
            if rec.get("finish_reason") != "stop":
                skipped += 1
                continue
            reasoning = rec.get("reasoning") or ""
            content = rec.get("content") or ""
            prompt = rec.get("prompt") or ""
            if not reasoning.strip() or not content.strip():
                skipped += 1
                continue

            prefix_str, reason_str, suffix_str = render_parts(prompt, reasoning, content, args.effort)
            p_ids = tok.encode(prefix_str, add_special_tokens=False).ids
            r_ids = tok.encode(reason_str, add_special_tokens=False).ids
            s_ids = tok.encode(suffix_str, add_special_tokens=False).ids

            if len(r_ids) < args.min_reason_tokens or len(s_ids) < args.min_content_tokens:
                skipped += 1
                continue
            ids = p_ids + r_ids + s_ids
            if len(ids) > args.max_seq_len:
                skipped += 1
                continue
            buckets = assign_buckets(
                len(p_ids),
                len(r_ids),
                len(s_ids),
                early_frac=args.early_frac,
                late_frac=args.late_frac,
                close_tokens=args.close_tokens,
            )
            assert len(ids) == len(buckets)
            for b in buckets:
                counts[b] += 1
            seqs.append({"ids": ids, "buckets": buckets})

    total_toks = sum(counts)
    stride = max(1, (counts[1] // max(args.max_samples_per_bucket, 1)))
    manifest = {
        "layer_lo": args.layer_lo,
        "layer_hi": args.layer_hi,
        "max_samples_per_bucket": args.max_samples_per_bucket,
        "sample_stride": stride,
        "seqs": seqs,
    }
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(manifest, f)
    print(f"Built manifest: {len(seqs)} clean traces ({skipped} skipped), {total_toks} tokens, buckets={counts}, stride={stride} -> {args.out}")


if __name__ == "__main__":
    main()
