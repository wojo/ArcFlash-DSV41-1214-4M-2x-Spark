import argparse
import json
import math
import os
import struct
import numpy as np


def bf16_to_f32(u16):
    return (u16.astype(np.uint32) << 16).view(np.float32)


def write_safetensors(path, tensors, metadata=None):
    header = {}
    if metadata:
        header["__metadata__"] = {str(k): str(v) for k, v in metadata.items()}
    chunks = []
    offset = 0
    for name in sorted(tensors.keys()):
        arr = np.ascontiguousarray(tensors[name])
        if arr.dtype == np.float32:
            dt = "F32"
        elif arr.dtype == np.float16:
            dt = "F16"
        else:
            arr = arr.astype(np.float32)
            dt = "F32"
        raw = arr.tobytes()
        n = len(raw)
        header[name] = {
            "dtype": dt,
            "shape": list(arr.shape),
            "data_offsets": [offset, offset + n],
        }
        chunks.append(raw)
        offset += n
    hdr_bytes = json.dumps(header, separators=(",", ":")).encode("utf-8")
    pad = (8 - (len(hdr_bytes) % 8)) % 8
    if pad:
        hdr_bytes += b" " * pad
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "wb") as f:
        f.write(struct.pack("<Q", len(hdr_bytes)))
        f.write(hdr_bytes)
        for ch in chunks:
            f.write(ch)


def load_layer_stats(capture_dir, layer, hidden):
    cov_path = os.path.join(capture_dir, f"cov0_L{layer}.bin")
    h_path = os.path.join(capture_dir, f"h_sums_L{layer}.bin")
    r_path = os.path.join(capture_dir, f"r_sums_L{layer}.bin")
    s_path = os.path.join(capture_dir, f"samples_L{layer}.bin")
    cov = np.fromfile(cov_path, dtype=np.float32).reshape(hidden, hidden)
    h_sums = np.fromfile(h_path, dtype=np.float64).reshape(6, hidden)
    r_sums = np.fromfile(r_path, dtype=np.float64).reshape(6, hidden)
    samples = None
    if os.path.exists(s_path):
        raw = np.fromfile(s_path, dtype=np.uint16)
        if raw.size > 0 and raw.size % hidden == 0:
            samples = bf16_to_f32(raw.reshape(-1, hidden))
    return cov, h_sums, r_sums, samples


def solve_layer(cov, h_sums, r_sums, counts, samples, sample_labels, ridge_grid, query_mode, v_mode, unembed=None):
    hidden = cov.shape[0]
    n_silent = float(counts[0] + counts[1] + counts[5])
    if n_silent <= 0:
        raise ValueError("zero silent tokens")
    sigma0 = cov.astype(np.float64) / n_silent
    sigma0 = 0.5 * (sigma0 + sigma0.T)
    tr_mean = float(np.trace(sigma0)) / float(hidden)

    h_means = np.zeros_like(h_sums)
    r_means = np.zeros_like(r_sums)
    for b in range(6):
        if counts[b] > 0:
            h_means[b] = h_sums[b] / float(counts[b])
            r_means[b] = r_sums[b] / float(counts[b])

    if query_mode == "late":
        mu = h_means[3].copy()
    elif query_mode == "close":
        mu = h_means[4].copy()
    elif query_mode == "late_minus_early":
        mu = h_means[3] - h_means[1]
    elif query_mode == "close_minus_early":
        mu = h_means[4] - h_means[1]
    else:
        raise ValueError(f"unknown query_mode: {query_mode}")

    if v_mode == "close_minus_early":
        v_raw = r_means[4] - r_means[1]
    elif v_mode == "late_minus_early":
        v_raw = r_means[3] - r_means[1]
    elif v_mode == "close_minus_mid":
        v_raw = r_means[4] - r_means[2]
    elif v_mode == "close_orth_answer":
        v_raw = r_means[4] - r_means[1]
        ans_dir = r_means[5] - r_means[1]
        an = float(np.linalg.norm(ans_dir))
        if an > 1e-8:
            ans_u = ans_dir / an
            v_raw = v_raw - float(np.dot(v_raw, ans_u)) * ans_u
    else:
        raise ValueError(f"unknown v_mode: {v_mode}")

    v_norm = float(np.linalg.norm(v_raw))
    v = (v_raw / v_norm) if v_norm > 1e-12 else np.zeros(hidden, dtype=np.float64)

    best = None
    for gamma in ridge_grid:
        lam = gamma * max(tr_mean, 1e-12)
        mat = sigma0.copy()
        mat.flat[:: hidden + 1] += lam
        k_raw = np.linalg.solve(mat, mu)
        kn = float(np.linalg.norm(k_raw))
        if kn <= 1e-12:
            continue
        k = k_raw / kn
        if float(np.dot(k, h_means[3])) < 0:
            k = -k

        mean_late = float(np.dot(k, h_means[3]))
        mean_close = float(np.dot(k, h_means[4]))
        mean_prompt = float(np.dot(k, h_means[0]))
        mean_early = float(np.dot(k, h_means[1]))
        mean_answer = float(np.dot(k, h_means[5]))
        rms_silent_cov = math.sqrt(max(float(k @ (sigma0 @ k)), 1e-12))

        diag = {
            "gamma": gamma,
            "mean_prompt": round(mean_prompt, 5),
            "mean_early": round(mean_early, 5),
            "mean_late": round(mean_late, 5),
            "mean_close": round(mean_close, 5),
            "mean_answer": round(mean_answer, 5),
            "rms_silent_cov": round(rms_silent_cov, 5),
            "cov_selectivity": round(mean_late / rms_silent_cov, 4),
            "cov_close_selectivity": round(mean_close / rms_silent_cov, 4),
        }

        score = mean_late / rms_silent_cov
        if samples is not None and sample_labels is not None and len(sample_labels) == samples.shape[0]:
            proj = samples.astype(np.float64) @ k
            bucket_rms = {}
            bucket_mean = {}
            for b, name in [(0, "prompt"), (1, "early"), (2, "mid"), (3, "late"), (4, "close"), (5, "answer")]:
                mask = sample_labels == b
                if np.any(mask):
                    vals = proj[mask]
                    bucket_mean[name] = float(np.mean(vals))
                    bucket_rms[name] = float(np.sqrt(np.mean(vals * vals)))
            sil_mask = (sample_labels == 0) | (sample_labels == 1) | (sample_labels == 5)
            val_sil_rms = float(np.sqrt(np.mean(proj[sil_mask] ** 2))) if np.any(sil_mask) else rms_silent_cov
            val_late = bucket_mean.get("late", mean_late)
            val_close = bucket_mean.get("close", mean_close)
            val_sel = val_late / max(val_sil_rms, 1e-8)
            val_close_sel = val_close / max(val_sil_rms, 1e-8)
            diag["val_mean_prompt"] = round(bucket_mean.get("prompt", 0.0), 5)
            diag["val_mean_early"] = round(bucket_mean.get("early", 0.0), 5)
            diag["val_mean_late"] = round(val_late, 5)
            diag["val_mean_close"] = round(val_close, 5)
            diag["val_mean_answer"] = round(bucket_mean.get("answer", 0.0), 5)
            diag["val_rms_prompt"] = round(bucket_rms.get("prompt", 0.0), 5)
            diag["val_rms_early"] = round(bucket_rms.get("early", 0.0), 5)
            diag["val_rms_answer"] = round(bucket_rms.get("answer", 0.0), 5)
            diag["val_rms_silent"] = round(val_sil_rms, 5)
            diag["val_selectivity"] = round(val_sel, 4)
            diag["val_close_selectivity"] = round(val_close_sel, 4)
            score = 0.5 * val_sel + 0.5 * val_close_sel

        if best is None or score > best["score"]:
            best = {"score": score, "k": k, "v": v, "v_norm": v_norm, "diag": diag}

    ans_shift = r_means[5] - r_means[1]
    an = float(np.linalg.norm(ans_shift))
    best["diag"]["v_norm"] = round(v_norm, 4)
    best["diag"]["cos_v_answer"] = round(float(np.dot(v, ans_shift / an)), 4) if an > 1e-12 else 0.0
    if unembed is not None:
        un = float(np.linalg.norm(unembed))
        best["diag"]["cos_v_unembed_think_end"] = round(float(np.dot(v, unembed / un)), 4) if un > 1e-12 else 0.0
    return best


def parse_layer_spec(spec, available, diags):
    if spec == "all":
        return list(available)
    if spec.startswith("top"):
        k = int(spec[3:])
        ranked = sorted(available, key=lambda l: diags[l]["score"], reverse=True)
        return sorted(ranked[:k])
    out = []
    for part in spec.split(","):
        part = part.strip()
        if not part:
            continue
        if "-" in part:
            lo, hi = part.split("-", 1)
            for l in range(int(lo), int(hi) + 1):
                if l in available:
                    out.append(l)
        else:
            l = int(part)
            if l in available:
                out.append(l)
    return sorted(set(out))


def make_orthogonal_control(v, seed, avoid=None):
    rng = np.random.default_rng(seed)
    r = rng.standard_normal(v.shape[0]).astype(np.float64)
    r = r - float(np.dot(r, v)) * v
    if avoid is not None:
        an = float(np.linalg.norm(avoid))
        if an > 1e-12:
            au = avoid / an
            r = r - float(np.dot(r, au)) * au
            r = r - float(np.dot(r, v)) * v
    rn = float(np.linalg.norm(r))
    return (r / rn) if rn > 1e-12 else np.zeros_like(v)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--capture-dir", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--layers", default="22-35")
    ap.add_argument("--query", choices=["late", "close", "late_minus_early", "close_minus_early"], default="close_minus_early")
    ap.add_argument("--v-mode", choices=["close_minus_early", "late_minus_early", "close_minus_mid", "close_orth_answer"], default="close_minus_early")
    ap.add_argument("--ridge", default="0.003,0.01,0.03,0.1,0.3")
    ap.add_argument("--alpha-mode", choices=["natural", "unit", "selectivity"], default="natural")
    ap.add_argument("--export-control", default="")
    ap.add_argument("--export-peft-dir", default="")
    ap.add_argument("--diag-out", default="")
    ap.add_argument("--seed", type=int, default=2026)
    args = ap.parse_args()

    meta = json.load(open(os.path.join(args.capture_dir, "meta.json"), "r", encoding="utf-8"))
    hidden = int(meta["hidden_size"])
    avail_layers = [int(x) for x in meta["layers"]]
    counts = [int(x) for x in meta["counts"]]
    ridge_grid = [float(x) for x in args.ridge.split(",") if x.strip()]

    sample_labels = None
    lbl_path = os.path.join(args.capture_dir, "sample_labels.bin")
    if os.path.exists(lbl_path):
        sample_labels = np.fromfile(lbl_path, dtype=np.uint8)

    unembed = None
    unembed_path = os.path.join(args.capture_dir, "unembed_think_end.bin")
    if os.path.exists(unembed_path):
        unembed = np.fromfile(unembed_path, dtype=np.float32).astype(np.float64)

    solved = {}
    print(f"Solving {len(avail_layers)} captured layers (D={hidden}, counts={counts})...", flush=True)
    print(f"{'L':>3s} {'gamma':>7s} {'m_prmpt':>8s} {'m_early':>8s} {'m_late':>8s} {'m_close':>8s} {'m_ans':>8s} {'cov_sel':>8s} {'val_sel':>8s} {'val_cls':>8s} {'v_norm':>7s} {'cos_ans':>7s} {'cos_u':>7s}", flush=True)
    for l in avail_layers:
        cov, h_sums, r_sums, samples = load_layer_stats(args.capture_dir, l, hidden)
        res = solve_layer(cov, h_sums, r_sums, counts, samples, sample_labels, ridge_grid, args.query, args.v_mode, unembed)
        solved[l] = res
        d = res["diag"]
        print(
            f"{l:3d} {d['gamma']:7.4f} {d['mean_prompt']:8.4f} {d['mean_early']:8.4f} {d['mean_late']:8.4f} "
            f"{d['mean_close']:8.4f} {d['mean_answer']:8.4f} {d['cov_selectivity']:8.3f} "
            f"{d.get('val_selectivity', 0.0):8.3f} {d.get('val_close_selectivity', 0.0):8.3f} "
            f"{d['v_norm']:7.2f} {d['cos_v_answer']:7.3f} {d.get('cos_v_unembed_think_end', 0.0):7.3f}",
            flush=True,
        )

    selected = parse_layer_spec(args.layers, avail_layers, solved)
    if not selected:
        raise ValueError("no layers selected")
    n_sel = len(selected)
    wsp_tensors = {}
    ctrl_tensors = {}
    peft_tensors = {}
    per_layer_alpha = {}

    sel_scores = [max(solved[l]["score"], 1e-6) for l in selected]
    mean_score = sum(sel_scores) / n_sel

    for l in selected:
        res = solved[l]
        k = res["k"].astype(np.float32)
        v = res["v"].astype(np.float32)
        denom = max(res["diag"]["mean_close"], res["diag"]["mean_late"], 1e-4)
        if args.alpha_mode == "natural":
            alpha = float(res["v_norm"] / (denom * n_sel))
        elif args.alpha_mode == "selectivity":
            weight = max(res["score"], 1e-6) / mean_score
            alpha = float(weight * res["v_norm"] / (denom * n_sel))
        else:
            alpha = 1.0 / n_sel
        per_layer_alpha[l] = round(alpha, 6)
        wsp_tensors[f"layers.{l}.wsp.k"] = k
        wsp_tensors[f"layers.{l}.wsp.v"] = v
        wsp_tensors[f"layers.{l}.wsp.alpha"] = np.array([alpha], dtype=np.float32)

        if args.export_control:
            v_orth = make_orthogonal_control(res["v"], args.seed + l, avoid=unembed).astype(np.float32)
            ctrl_tensors[f"layers.{l}.wsp.k"] = k
            ctrl_tensors[f"layers.{l}.wsp.v"] = v_orth
            ctrl_tensors[f"layers.{l}.wsp.alpha"] = np.array([alpha], dtype=np.float32)

        if args.export_peft_dir:
            peft_tensors[f"base_model.model.model.layers.{l}.ffn.lora_A.weight"] = k.reshape(1, hidden)
            peft_tensors[f"base_model.model.model.layers.{l}.ffn.lora_B.weight"] = (v * alpha).reshape(hidden, 1)

    meta_out = {
        "format": "wsp_rank1_v1",
        "target": "ffn",
        "layers": ",".join(str(x) for x in selected),
        "query": args.query,
        "v_mode": args.v_mode,
        "alpha_mode": args.alpha_mode,
    }
    write_safetensors(args.out, wsp_tensors, metadata=meta_out)
    print(f"Wrote WSP safetensors ({n_sel} layers: {selected}) -> {args.out}", flush=True)

    if args.export_control:
        meta_ctrl = dict(meta_out)
        meta_ctrl["control"] = "orthogonal_norm_matched"
        write_safetensors(args.export_control, ctrl_tensors, metadata=meta_ctrl)
        print(f"Wrote orthogonal control -> {args.export_control}", flush=True)

    if args.export_peft_dir:
        os.makedirs(args.export_peft_dir, exist_ok=True)
        write_safetensors(os.path.join(args.export_peft_dir, "adapter_model.safetensors"), peft_tensors, metadata={"format": "pt"})
        cfg = {
            "peft_type": "LORA",
            "r": 1,
            "lora_alpha": 1.0,
            "target_modules": ["ffn"],
            "layers_to_transform": selected,
        }
        with open(os.path.join(args.export_peft_dir, "adapter_config.json"), "w", encoding="utf-8") as f:
            json.dump(cfg, f, indent=2)
        print(f"Wrote PEFT adapter -> {args.export_peft_dir}", flush=True)

    if args.diag_out:
        report = {
            "meta": meta,
            "selected_layers": selected,
            "per_layer_alpha": per_layer_alpha,
            "layers": {str(l): solved[l]["diag"] for l in avail_layers},
        }
        with open(args.diag_out, "w", encoding="utf-8") as f:
            json.dump(report, f, indent=2)
        print(f"Wrote diagnostics -> {args.diag_out}", flush=True)


if __name__ == "__main__":
    main()
