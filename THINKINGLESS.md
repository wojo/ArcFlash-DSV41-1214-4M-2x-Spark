# Zero-Training "Thinkingless" Steering (WSP / PEFT)

ArcFlash `v1.7.1+` includes an opt-in, zero-training weight-space steering path (`0312-dsv41-thinkingless-wsp.patch`, contributed by `@maybegrim` in [PR #4](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/4)) for `DeepSeek-V4.1-Flash-1214`.

- **Off by default:** When `THINKINGLESS_PATH` is unset or empty, zero extra GPU buffers, CUDA launches, graph nodes, or container env vars are emitted. Startup, memory, and decode behavior are bit-for-bit identical to stock ArcFlash (`21/21` exact 64-hex SHAs).
- **Zero training, zero re-quantization:** Applies a compact rank-1 `.safetensors` steering vector (`~500 KB`, `~0.5 MiB` total VRAM across 12-14 layers) or a standard Hugging Face PEFT LoRA adapter directly on top of EXL3 weights at runtime.
- **Full stack compatibility:** Works inside TP=2, CUDA row and draft graphs, DSpark + copy drafters, CED warm replay, `LOOP_GUARD=1`, `VISION=1`, and no-think mode.

---

## Why It Exists

Reasoning models like `DeepSeek-V4.1-Flash-1214` frequently solve hard coding and math tasks within the first `1,000-2,500` reasoning tokens, then spend another `4,000-8,000` tokens in redundant self-verification loops (for example, `10,061` reasoning tokens on a regex matcher, `8,754` on a cron scheduler, or `5,102` on an expression parser).

Hard token caps and prompt-level truncation chop reasoning mid-derivation and hurt accuracy. Closed-form Weight-Space Programming (WSP) solves this without gradient training by projecting a "late overthinking" direction into the null space of prompts, early reasoning, and final answers. The steering vector stays silent during real problem solving and answer generation, firing selectively during redundant late-thinking loops to steer the residual stream cleanly toward `</think>`.

---

## Verified Benchmarks (2x DGX Spark)

The 32-task held-out evaluation below was measured by `@maybegrim` in [PR #4](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/4) on 2x DGX Spark (`DeepSeek-V4.1-Flash-1214-DERISKED-EXL3-v3-2.9bpw`, `temperature=0.0`, `seed=42`, `c=4`), using calibration traces disjoint from all 32 evaluation tasks. ArcFlash `v1.7.1` additionally verified live dual-rank loading (`loaded 1 layers target=ffn scale=1.000`, `tools/smoke.py` `smoke: OK`) and `21/21` exact default-off SHA parity across `BeastLlama 3.00 bpw` and `Plus-Ten 2.8 bpw`.

### 32-Task Held-Out Suite (26 Core Coding/Math + 6 Controls)

| Operating Point | Layers | Scale | Core (26) | Coding (14) | Math/Logic (12) | Controls (6) | Reasoning Tokens | Content Tokens | Wall-Clock Sum | Elapsed (`c=4`) | DSpark Accept | Vision |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| **Baseline (Off)** | none | `0.00` | `24/26` (`92.3%`) | `12/14` | `12/12` | `6/6` | `65,165` | `9,657` | `2,496.1 s` | `674.3 s` (`1.00x`) | `70.32%` | PASS |
| **Conservative (`wsp_late_L22_35`)** | `L22-L35` (14) | `0.50` | **`24/26`** (`92.3%`) | **`12/14`** | **`12/12`** | **`6/6`** | `58,674` (`-10.0%`) | `10,242` | `1,880.5 s` (`-24.7%`) | `501.5 s` (**`1.34x`**) | `68.46%` | PASS |
| **Balanced (`wsp_late_L20_31`)** | `L20-L31` (12) | `1.00` | **`24/26`** (`92.3%`) | **`12/14`** | **`12/12`** | **`6/6`** | **`35,706` (`-45.2%`)** | `9,412` | **`1,213.7 s` (`-51.4%`)** | **`329.0 s` (`2.05x`)** | **`71.44%`** | PASS |
| **Fast (`wsp_late_L22_35`)** | `L22-L35` (14) | `1.50` | **`24/26`** (`92.3%`) | **`12/14`** | **`12/12`** | **`6/6`** | **`29,716` (`-54.4%`)** | `9,766` (`+1.1%`) | **`1,051.8 s` (`-57.9%`)** | **`285.5 s` (`2.36x`)** | **`70.96%`** | PASS |

Key observations:
- **Zero task flips:** Every single one of the 24 passing baseline tasks passed identically across Conservative, Balanced, and Fast.
- **Controls intact (`6/6`):** Single tool call, multi-tool call, no-tool-call, strict JSON, and no-think controls all passed (`0` reasoning chars emitted in no-think mode).
- **Answer completeness preserved:** Final visible content tokens stayed flat (`9,657` baseline vs `9,412` Balanced / `9,766` Fast), while c=1 decode speed stayed overhead-free (`62.3` vs `62.6 tok/s` thinking; `104.5-106.2` vs `100.4 tok/s` no-think).
- **DSpark acceptance improved (`70.32% -> 71.44%`):** Leaving `L36-L39` untouched avoids DSpark's speculative target layers (`[37, 38, 39]`).

### Scale Sweep & Causal Control (12-Task Screen, `c=6`)

To verify the effect is genuinely directional (not random noise) and to find the upper safety limit, `@maybegrim` tested a Gram-Schmidt orthogonalized random vector of identical norm at the exact same layers plus a sweep up to `scale=3.00`:

| Config | Layers | Scale | Pass (12) | Coding (6) | Math (6) | Reasoning Tokens | Delta Reasoning | Wall-Clock Sum | Speedup | DSpark Accept |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Baseline (Off) | none | `0.00` | `11/12` | `5/6` | `6/6` | `39,443` | `0.0%` | `1,496.1 s` | `1.00x` | `70.32%` |
| **Orthogonal Random Control** | `L22-L35` | `1.00` | `10/12` | `4/6` | `6/6` | **`46,047`** | **`+16.7%`** | `1,330.0 s` | `1.12x` | `64.37%` |
| `wsp_late_L22_35` | `L22-L35` | `0.25` | `11/12` | `5/6` | `6/6` | `34,846` | `-11.7%` | `1,168.6 s` | `1.28x` | `66.93%` |
| `wsp_late_L22_35` | `L22-L35` | `0.50` | `11/12` | `5/6` | `6/6` | `31,861` | `-19.2%` | `1,087.4 s` | `1.38x` | `64.63%` |
| `wsp_late_L22_35` | `L22-L35` | `1.25` | `11/12` | `5/6` | `6/6` | `18,582` | `-52.9%` | `745.3 s` | `2.01x` | `67.38%` |
| `wsp_late_L22_35` | `L22-L35` | `1.50` | `11/12` | `5/6` | `6/6` | `14,328` | `-63.7%` | `645.8 s` | `2.32x` | `67.91%` |
| `wsp_late_L22_35` | `L22-L35` | `2.00` | `11/12` | `5/6` | `6/6` | `12,785` | `-67.6%` | `535.2 s` | `2.80x` | `71.08%` |
| `wsp_late_L22_35` (**cliff**) | `L22-L35` | `3.00` | `10/12` | `5/6` | `5/6` | `5,060` | `-87.2%` | `523.5 s` | `2.86x` | `44.30%` |

The orthogonal random control made thinking **+16.7% longer**, hit the `16,384`-token length limit on `code_regex_match`, and dropped accuracy to `10/12`. Pushing the true WSP vector to `scale=3.00` hits the saturation cliff (math drops to `5/6`, DSpark drops to `44.30%`, and repeated `</think>` tokens appear). Keep `THINKINGLESS_SCALE` in **`0.5-1.5`** for reliable daily-driver use.

---

## Quick Start (Using an Adapter)

### 1. One-Off Launch

Point `THINKINGLESS_PATH` at either a compact rank-1 WSP `.safetensors` file or a Hugging Face PEFT adapter directory (`adapter_model.safetensors` + `adapter_config.json`). `start.sh` mounts it read-only on rank 0 (`/thinkingless/...`) and automatically syncs it to worker rank 1 over SSH/CX7:

```bash
# Balanced (~2.05x faster end-to-end, -45% reasoning tokens):
THINKINGLESS_PATH=~/.cache/dsv41-tensorfold/thinkingless/wsp_late_L20_31.safetensors \
THINKINGLESS_SCALE=1.0 \
PREPARE=0 ./start.sh restart --top-p 0.95

# Fast (~2.36x faster end-to-end, -54% reasoning tokens):
THINKINGLESS_PATH=~/.cache/dsv41-tensorfold/thinkingless/wsp_late_L22_35.safetensors \
THINKINGLESS_SCALE=1.5 \
PREPARE=0 ./start.sh restart --top-p 0.95
```

### 2. Persistent Daily-Driver Config (`scripts/local.sh`)

Uncomment and set these two lines in `scripts/local.sh` (see `scripts/local.sh.example`):

```bash
THINKINGLESS_PATH=/path/to/wsp_late_L20_31.safetensors
THINKINGLESS_SCALE=1.0
```

Then restart normally:

```bash
PREPARE=0 ./start.sh restart --top-p 0.95
```

### 3. Verify It Loaded

Check rank 0 container logs right after boot for a confirmation line showing the active layer count, target (`ffn` or `shared_w2`), and scale:

```bash
docker logs dsv41-head 2>&1 | grep -i thinkingless
# Example: thinkingless: loaded 12 layers target=ffn scale=1.000
```

### 4. Disable (Return to Stock)

Remove or comment out `THINKINGLESS_PATH` in `scripts/local.sh` and restart:

```bash
PREPARE=0 ./start.sh restart --top-p 0.95
```

### Environment Variables Reference

| Variable | Scope | Default | Description |
|---|---|---|---|
| `THINKINGLESS_PATH` | `scripts/config.sh`, `start.sh` | *(empty / off)* | Host path to a `.safetensors` WSP file or PEFT adapter directory. Mounted read-only on rank 0 (`/thinkingless/...`) and auto-synced to worker rank 1. |
| `THINKINGLESS_SCALE` | `scripts/config.sh`, `start.sh` | `1.0` | Finite scalar steering strength forwarded as `TF_DSV41_THINKINGLESS_SCALE` (recommended `0.5-1.5`). Non-finite values (`nan`, `inf`) are rejected at config load. |
| `TF_DSV41_THINKINGLESS_PATH` | Engine env | *(unset)* | In-container path to the WSP `.safetensors` file or PEFT adapter directory. |
| `TF_DSV41_THINKINGLESS_SCALE` | Engine env | `1.0` | In-container scalar multiplier applied at adapter load time. |
| `TF_DSV41_THINKINGLESS_CAPTURE_DIR` | Engine env | *(unset)* | Enables `wsp_capture` hooks inside `tf-dsv41 capture-wsp`. Leave unset during serving. |

---

## Building Your Own WSP Adapter Offline

Because activation geometry varies slightly across quantizations (`BeastLlama 3.00 bpw`, `Plus-Ten 2.8 bpw`, `Mia 2.92 bpw`), solving a WSP vector directly against the exact checkpoint you serve gives the cleanest selectivity. No fine-tuning or backprop is needed.

### Step 1: Collect Calibration Traces (`traces.jsonl`)

Run ~50-65 diverse coding, math, science, and analysis prompts against your baseline (unsteered) ArcFlash server and save each completed reply as one JSON line in `/wsp/traces.jsonl`:

```json
{"prompt": "Write a cron parser...", "reasoning": "...", "content": "...", "finish_reason": "stop"}
```

Only traces with `finish_reason == "stop"`, at least `120` reasoning tokens, and at least `8` content tokens are included by default (`--min-reason-tokens`, `--min-content-tokens`). Keep these calibration prompts completely disjoint from any tasks you plan to evaluate on.

### Step 2: Build the Token/Bucket Manifest

`tools/thinkingless/build_manifest.py` formats each trace with the exact DeepSeek-V4.1 chat template and assigns every token to one of 6 buckets:

| Bucket | Region | Role in Solver |
|---:|---|---|
| `0` | Prompt + system prefix | Silent subspace `S_0` (keep untouched) |
| `1` | Early reasoning (first `30%` of `<think>`) | Silent subspace `S_0` + baseline contrast |
| `2` | Mid reasoning (`30%` to `80%`) | Held out of `S_0` (transition region) |
| `3` | Late reasoning (last `20%` before closing tokens) | Target query (`late_minus_early`) |
| `4` | Closing tokens (final `16` tokens before `</think>`) | Target residual shift (`close_minus_early`) |
| `5` | `</think>` + final answer + EOS | Silent subspace `S_0` (keep untouched) |

```bash
python3 tools/thinkingless/build_manifest.py \
  --traces /wsp/traces.jsonl \
  --tokenizer /path/to/model/tokenizer.json \
  --out /wsp/manifest.json
```

Useful optional flags: `--layer-lo 16`, `--layer-hi 39`, `--effort 75`, `--early-frac 0.30`, `--late-frac 0.20`, `--close-tokens 16`, `--max-seq-len 8192`.

### Step 3: Stream TP=2 Activation Capture

Stop the running cluster first (`./stop.sh`), then run `tf-dsv41 follow` on rank 1 and `tf-dsv41 capture-wsp` on rank 0 inside the ArcFlash container with `TF_DSV41_PREFILL=full` and `TF_DSV41_THINKINGLESS_CAPTURE_DIR=/wsp/capture` set on both ranks:

```bash
# Rank 1 (worker):
tf-dsv41 follow /model /assets

# Rank 0 (head):
tf-dsv41 capture-wsp /model /assets /wsp/manifest.json /wsp/capture
```

This streams the manifest through the exact quantized TP=2 model and accumulates GPU silent-set covariances (`cov0_L{L}.bin`, via `cublasLt` BF16->FP32 GEMM), FP64 bucket sums (`h_sums_L{L}.bin`, `r_sums_L{L}.bin`), and stratified validation samples (`samples_L{L}.bin`) without storing full activation dumps.

### Step 4: Solve the Rank-1 WSP Vector (and Optional Control / PEFT Export)

**Balanced preset (`L20-L31`, recommended starting point at `THINKINGLESS_SCALE=1.0`):**

```bash
python3 tools/thinkingless/solve_wsp.py \
  --capture-dir /wsp/capture \
  --layers 20-31 \
  --query late_minus_early \
  --v-mode close_minus_early \
  --out /wsp/wsp_late_L20_31.safetensors \
  --export-control /wsp/wsp_late_L20_31_orth_ctrl.safetensors \
  --export-peft-dir /wsp/peft_late_L20_31 \
  --diag-out /wsp/diag_L20_31.json
```

**Fast preset (`L22-L35`, recommended at `THINKINGLESS_SCALE=1.5`):**

```bash
python3 tools/thinkingless/solve_wsp.py \
  --capture-dir /wsp/capture \
  --layers 22-35 \
  --query late_minus_early \
  --v-mode close_minus_early \
  --out /wsp/wsp_late_L22_35.safetensors \
  --diag-out /wsp/diag_L22_35.json
```

The solver prints per-layer diagnostics (`val_sel`, `val_cls`, `v_norm`, `cos_ans`) so you can verify high out-of-sample selectivity (`~8-10x` across `L20-L35`) and near-zero correlation with answer residuals (`|cos_ans| < 0.10`) before deploying.

---

## How It Works Under the Hood

### 1. Closed-Form Null-Space Projection

For each selected backbone layer `l`, `solve_wsp.py` builds the silent-set covariance `Sigma_{0,l}` from buckets `0` (prompt), `1` (early thinking), and `5` (answer), then solves a ridge-regularized linear system in closed form (selecting ridge `gamma` per layer by out-of-sample validation selectivity):

```text
k_l  propto  (Sigma_{0,l} + lambda_l * I)^(-1) * (mu_{late,l} - mu_{early,l})
v_l  propto  r_{close,l} - r_{early,l}
```

Why these choices matter:
- **`late_minus_early` vs `close_minus_early`:** Querying only the final 16 tokens (`close_minus_early`) fires too late (once the model has already decided to close). Contrasting the last 20% of thinking against the first 30% (`late_minus_early`) detects overthinking loops early with `8.2-10.4x` out-of-sample selectivity SNR while keeping `|m_prompt|, |m_early|, |m_answer| < 0.012`.
- **Why middle layers `L20-L35`:** Earlier encoder layers (`L16-L19`) show mild correlation with answer residuals (`cos_ans ~ 0.17-0.19`). Late layers (`L36-L39`) overlap DSpark's speculative target layers (`[37, 38, 39]`) and hit a sharp final-layer residual norm jump (`L39` `v_norm = 296.0`, `cos_ans = -0.783`). Staying inside `L20-L31` or `L22-L35` keeps `|cos_ans| < 0.10` and protects DSpark acceptance.

### 2. Zero-Collective TP=2 & CUDA-Graph Execution (`0312`)

- **`target=ffn` (default WSP format):** At each layer `l`, the post-mHC-collapse FFN input `w.out` (`[n, 5120]` BF16) is replicated identically on both TP=2 ranks and un-rotated in both decode and prefill. Fused CUDA kernels (`dsv41_lowrank_add_bf16` / `dsv41_lowrank_add_f32`) compute `scale * B_l(A_l h_l)` and accumulate directly into `L.moe` (decode) and `L.moe16` (prefill) on **rank 0 only**, immediately before the existing TP `exchange` / `mhcSwap` sum. Because `exchange` sums `rank0 + rank1`, the delta is injected exactly once across TP=1 or TP=2 with **zero extra collectives**, **zero extra graph scratch buffers**, and **~0.5 MiB total VRAM**.
- **`target=shared_w2` (Hugging Face PEFT LoRA path):** Also supports TP-sharded LoRA adapters targeting `ffn.shared_experts.w2` / `mlp.shared_expert.down_proj` (`I=2304`, `1152/rank`), pre-rotating `A_rank` once at boot by `H_{128,norm}(A_rank / suh_d)` to match decode `s.ex.xd` slot 6 (`dsv41_lowrank_add_slot_f16_{bf16,f32}`) and fusing SwiGLU in prefill (`dsv41_lowrank_add_swiglu_bf16`).
- **CUDA-graph safety:** Device adapter buffers `s.L{L}.tl.{a,b,arot}` are bound as invariant external pointers (`runner.external(...)` before `runner.bind(&bp)`), keeping all 30 row graphs, 8 draft graphs, and `PF_8K` prefill workspaces intact.

---

## Operational Notes & Benchmark Hygiene

- **Official benchmarks:** Always leave `THINKINGLESS_PATH` **unset** when running official SparkModelBench Protocol 6 or ReceiptBench certifications. Weight steering alters the model's output distribution and is intended for interactive daily-driver speed, not baseline leaderboard parity.
- **Safety floor:** Stick to `THINKINGLESS_SCALE` in `0.5-1.5`. Avoid `>= 2.5-3.0`, where math reasoning degrades and DSpark acceptance drops sharply.
- **Unit tests:** Run the config, mount, and solver test suite locally at any time:
  ```bash
  python3 -m unittest scripts/test_thinkingless.py
  ```

---

## Credits & Research Lineage

- **ArcFlash implementation, CUDA kernels, solver, and 2x DGX Spark evaluation:** Contributed by **`@maybegrim`** in [wojo/ArcFlash-DSV41-1214-4M-2x-Spark#4](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/4) (`0312-dsv41-thinkingless-wsp.patch`, `tools/thinkingless/`, `scripts/test_thinkingless.py`).
- **Mathematical foundations:** Null-space ridge-regularized projection builds on **AlphaEdit** (Fang et al., [arXiv:2410.02355](https://arxiv.org/abs/2410.02355)), **AlphaSteer** (Sheng et al., [arXiv:2506.07022](https://arxiv.org/abs/2506.07022)), and the **Weight-Space Programming (WSP)** framework (MIT CSAIL).
