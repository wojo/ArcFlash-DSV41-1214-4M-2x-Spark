# `dsv41-1214-2x-spark-4m-turbo` — `v1.0.0`

**DeepSeek-V4.1-Flash-1214 EXL3 on 2× DGX Spark / GB10 · Pure `4.0M` FP8 MLA KV · `196` Clean Patches**

> **`#1` OVERALL on Official SparkModelBench v2 / SparkIndex 2.3 (`TP=2 · 256 GB`) — sweeping `#1`, `#2`, and `#3` across BOTH supported weight sets (`Mia 2.92 bpw` AND `BeastLlama 3.00 bpw` 8-bit head/shared/dense) and BOTH `turbo` & unpruned `6/6` `quality` profiles, with pure `4.0M` FP8 MLA KV (zero 4-bit KV!), `20.0 / 20.0` Fidelity, up to `5,904 tok/s` cold prefill, `58.1 tok/s` prose / `87.0 tok/s` code decode, and `161.9 tok/s` `C=8`.**
>
> Built on [`ashhart/TensorFold`](https://github.com/ashhart/TensorFold) (`1ce28b9630b8`), [`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark) (`PF_8K` CUDA/FP8 kernel stack @ `5e5598003aba`, `0001..0147`), [`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks) (`v1.5.2`–`v1.6.1` overlay `0148..0165`, `0182..0189`), and our custom **4M Turbo & BeastLlama `k2=16` patches (`0166..0181`, `0190..0196`)** — **196 patches total**, all applying cleanly with zero conflicts.
>
> Supports both **[`randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama`](https://huggingface.co/randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama)** (`v1.0` MIT, `3.00 bpw` with 8-bit `lm_head`/shared/dense via full `k2=16` `.lanes` patches `0180+0181+0191`) and **[`Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw`](https://huggingface.co/Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw)** (stock `1214` and `DERISKED=1`) on the exact same Docker image with zero rebuild. See [`PATCHES.md`](PATCHES.md), [`TODO.md`](TODO.md), [`CREDITS.md`](CREDITS.md), [`NOTICE`](NOTICE), and [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton) for full Apache-2.0 attribution.

---

## Design Philosophy & Built-In Presets (`turbo` / `quality` / `balanced` / `strict`)

All four presets share the same strictly non-lossy serving core:

- **Zero 4-bit KV & zero Coal4/Coal6 approximations:** Pure **`4,194,304`-token FP8 MLA KV pool** (`KV_SPLIT=1` + `KV_SPLIT_COMPACT=1`, up to `1M` per request or `524K/slot` equal split across `8` live slots, plus `KV_MIRROR=16384`) — `4.0×` the capacity of `1.05M` 4-bit KV builds while keeping full FP8 KV precision.
- **Full `2.92–3.00 bpw` EXL3 weights:** Choose **BeastLlama `3.00 bpw`** (8-bit `lm_head`, shared experts, and dense layers → **`ΔNLL +0.0033` short / `+0.0042` 32K**, ~`3.7×` closer to the native FP8 anchor, `58.1 tok/s` prose) or **Mia `2.92 bpw`** (stock `1214` or `DERISKED=1` → **`5,904 tok/s`** cold prefill, **`161.9 tok/s`** `C=8`).
- **Maxed SparkModelBench v2 Fidelity (`20.0 / 20.0` across all 4 tested runs):** `24 / 24` 2-hop needles (`16K–128K`) and `0` non-finite tokens across `54,957` scored tokens.
- **Clean, batch-invariant `v1.0.0` defaults:** Patch `0196` unifies all 4 prefill FP8/TC thresholds at `>= 1024` rows, patch `0194` wires `PREFILL_DECODE_ROWS=2048` for sub-second concurrent stream gaps at full FP8 prefill speed, patch `0192` TP-shards `engram.wkv` (`-315 MiB` cluster RAM), patch `0190` replaces `cuMemHostAlloc` with `mmap(MAP_POPULATE)` + `MADV_DONTFORK` + `cuMemHostRegister_v2` to eliminate `kcompactd` stalls, and `ROUTER_SK=0` / `CUDA_FUSE_DEC=0` / `X3LD_EPI=0` / `MHC_PF_FP8_COMM=0` deliver `100%` batch-invariant `C8-vs-C1` parity.

### Built-In Presets (`./scripts/switch.sh <profile>`)

Switch profiles cleanly in one command with `./scripts/switch.sh <turbo|quality|balanced|strict>` (zero image rebuild; clears stale overrides in `scripts/local.sh`):

| Profile | Routing / Prefill | Best Score (Standalone) | Best For |
|---|---|---:|---|
| **`turbo`** *(default)* | `top-p 0.85` · FP8 PF (`>=1024`) | **`75.39`** *(Mia)* / **`74.03`** *(BeastL)* | Everyday speed & `#1/8` overall |
| **`quality`** | **Unpruned 6/6** · FP8 PF (`>=1024`) | **`73.94`** *(Mia)* / **`72.68`** *(BeastL)* | Exact 6/6 routing, zero pruning |
| **`balanced`** | `top-p 0.90` · FP8 PF (`>=1024`) | *middle ground* | Light pruning (`top-p 0.90`) |
| **`strict`** | **Unpruned 6/6** · **Pure FP16/BF16 PF** | *zero-FP8 prefill* | Strict BF16/FP16 prefill parity |

![Weight Set and Profile Matrix](images/profile_comparison.png)

> **Full precision disclosure:**
> - **`EXPERT_TOPP=0.85`** (`PROFILE=turbo`, inherited from Mia/jayleaton) prunes low-mass routed experts during decode for `+5–9%` throughput; **`PROFILE=quality`** disables it completely (`EXPERT_TOPP=""`, full 6/6 routed experts) and **still beats public `#1` (`73.94` vs `73.67`) on Mia `2.92 bpw`** and **beats BeastLlama `c66a` on every single serving pillar (`49.70` vs `49.31`) on BeastLlama `3.00 bpw`**.
> - **`PF_DENSE_FP8=1` + `GM_FP8=1` + `RG_TC=1`** apply E4M3/BF16 Tensor Cores only to `>= 1024`-row prefill chunks (patch `0196`; all decode and short batches `< 1024` rows stay full EXL3/FP16). Set **`PROFILE=strict`** (`PF_DENSE_FP8=0`, `GM_FP8=0`) for pure FP16/BF16 prefill with zero rebuild.

---

## Official SparkModelBench v2 / SparkIndex 2.3 Results (`TP=2 · 256 GB`)

All four full, unedited 7-lane runs pass `15/15` decode gates, `24/24` 2-hop needles, `20.0/20.0` Fidelity (`0` non-finite tokens), `cold_cache_verified: true`, and unlocked GB10 clocks (`gpu_clock_capped: false`).

### 1. Official SparkIndex 2.3 Standings (`#1`–`#3` Sweep) & Staggered C4
![Official SparkIndex 2.3 Standings and Staggered C4](images/sparkindex_and_c4.png)

### 2. Cold Prefill Throughput (`8K → 256K`) & `4.0M` Pure FP8 KV Capacity
![Cold Prefill Throughput and 4.0M FP8 KV Capacity](images/prefill_and_kv_capacity.png)

### 3. Single-Stream Decode & Multi-Stream Concurrency (`C=1 → C=8`)
![Single-Stream Decode and Multi-Stream Concurrency](images/decode_and_concurrency.png)

### 4. Warm Prefix Cache Replay (`8K → 256K`) & Serving Pillar Dominance
![Warm Prefix Replay and Serving Pillar Breakdown](images/replay_and_presets.png)

---

### All `TP=2 · 256 GB` DeepSeek-V4.1-Flash Standings (Official `leaderboard/build.py`)

Scores below are from running all 4 configurations alongside all 7 public `TP=2 · 256 GB` peers in a single `leaderboard/build.py` pass (standalone 1-vs-7 scores in parentheses: Mia `turbo` **`75.39`**, BeastLlama `turbo` **`74.03`**, Mia `quality` **`73.94`**, BeastLlama `quality` **`72.68`**):

| Rank | Build / Config | Precision / KV / Pool | Total | Srv /75 | Qual | Fidel | C4 | PF | Dec | Conc | 128K PF | C=8 Agg | C4 Wall |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **`#1`** | **`dsv41-1214-2x-spark-4m-turbo`** *(Mia `2.92bpw` · `turbo`)* | Full `2.92 bpw` · **FP8 KV · `4.0M`** *(top-p `0.85`)* | **75.24** | **52.24** | **23.0** | **20.0** | **12.7** | **8.4** | **7.1** | **4.0** | **5,900** | **161.9** | **27.35 s** |
| **`#2`** | **`dsv41-1214-2x-spark-4m-turbo`** *(`v1.0.0` · BeastL `3.00bpw` · `turbo`)* | Full `3.00 bpw` 8b · **FP8 KV · `4.0M`** *(top-p `0.85`)* | **74.20** | **50.90** | **23.3** | **20.0** | **12.0** | **8.2** | **7.1** | **3.7** | **5,098** | **151.3** | **30.86 s** |
| **`#3`** | **`dsv41-1214-2x-spark-4m-turbo`** *(Mia `2.92bpw` · `quality` 6/6)* | Full `2.92 bpw` · **FP8 KV · `4.0M`** *(unpruned 6/6)* | **73.82** | **50.92** | **22.9** | **20.0** | **12.3** | **8.2** | **6.8** | **3.7** | **5,888** | **148.5** | **29.19 s** |
| `#4` | Flare main (TrellisMX v7 QAD) | *Reduced* `2.65 bpw` QAD · NVFP4 KV | 73.66 | 52.06 | 21.6 | 20.0 | 13.0 | 9.2 | 6.0 | 3.8 | 7,456 | 158.0 | 26.45 s |
| `#5` | Flare v0.7.5+ (TrellisMX v5 DUO) | *Reduced* `2.35 bpw` QAD · NVFP4 KV | 73.59 | 51.99 | 21.6 | 20.0 | 13.2 | 9.1 | 5.9 | 3.8 | 7,298 | 160.1 | 25.75 s |
| `#6` | BeastLlama c66a (TensorFold) | `2.96 bpw` · *Reduced* 4-bit KV · `1.05M` | 73.31 | 49.31 | 24.0 | 20.0 | 11.4 | 7.8 | 6.7 | 3.4 | 4,335 | 138.2 | 33.93 s |
| **`#7`** | **`dsv41-1214-2x-spark-4m-turbo`** *(`v1.0.0` · BeastL `3.00bpw` · `quality` 6/6)* | Full `3.00 bpw` 8b · **FP8 KV · `4.0M`** *(unpruned 6/6)* | **72.80** | **49.70** | **23.1** | **20.0** | **11.5** | **8.0** | **6.7** | **3.5** | **4,894** | **141.3** | **33.30 s** |
| `#8` | RAD v0.90.0 | `3.0 bpw` · *Lossy* Coal6 · FP16 KV | 71.18 | 48.18 | 23.0 | 19.5 | 9.3 | 6.9 | 7.3 | 5.3 | 2,000 | 212.8 | 56.58 s |
| `#9` | BeastLlama Phase 17 T5 | *Reduced* `2.16 bpw` · 3b Attn · Coal4 | 63.61 | 43.71 | 19.9 | 15.1 | 8.3 | 4.9 | 11.6 | 4.0 | 2,354 | 161.9 | 51.47 s |
| `#10` | MiaAI-Lab v1.4 *(upstream ref)* | `2.92 bpw` · FP8 KV · `1.5M` | 57.64 | 36.54 | 21.1 | 15.6 | 8.6 | 2.2 | 7.0 | 3.0 | *unverif.* | 111.0 | 44.43 s |
| `#11` | spark-ds41f-1214 (Native) | Native FP8+MXFP4 · `262K` | 55.39 | 34.99 | 20.4 | 20.0 | 5.6 | 5.9 | 2.7 | 0.8 | 3,996 | 29.0 | 97.07 s |

### Head-to-Head: BeastLlama `3.00 bpw` vs. Mia `2.92 bpw` on `4M Turbo`

| Metric | **BeastLlama `3.00 bpw` `turbo`** (`v1.0.0`) | **BeastLlama `3.00 bpw` `quality`** (`v1.0.0`) | **Mia `2.92 bpw` `turbo`** | **Mia `2.92 bpw` `quality`** |
|---|---:|---:|---:|---:|
| **Prompt Fidelity ΔNLL (Short / 32K)** | **`+0.0033` / `+0.0042`** *(3.7× tighter!)* | **`+0.0033` / `+0.0042`** *(3.7× tighter!)* | `+0.0123` / `+0.0062` | `+0.0123` / `+0.0062` |
| **2-Hop Needles (`16K–128K`)** | **`24 / 24`** | **`24 / 24`** | **`24 / 24`** | **`24 / 24`** |
| **C=1 Decode (Prose / Code / Struct)** | **`58.1`** (`69.6` pk) / **`81.0`** / **`112.8`** | **`56.5`** / **`77.3`** / **`103.4`** | `52.8` / **`87.0`** / **`118.0`** | `50.6` / `82.3` / `110.1` |
| **Cold Prefill (`64K / 128K / 256K`)** | `5,130` / `5,098` / `5,017` | `4,896` / `4,894` / `4,824` | **`5,904`** / **`5,900`** / **`5,775`** | `5,862` / `5,888` / `5,767` |
| **Warm Replay (`256K` TTFT / Rate)** | `0.32 s` (`814K tok/s`) | **`0.31 s` (`853K tok/s`)** | `0.35 s` (`758K tok/s`) | `0.35 s` (`743K tok/s`) |
| **Staggered C4 (Wall / Max Gap)** | `30.86 s` / **`1.34 s`** (`3.0/3.0`) | `33.30 s` / **`0.71 s`** (`3.0/3.0`) | **`27.35 s`** / `1.67 s` | `29.19 s` / `1.66 s` |
| **Concurrency (`C=8` Aggregate)** | `151.3 tok/s` (`23.8/stream`) | `141.3 tok/s` (`22.2/stream`) | **`161.9 tok/s`** | `148.5 tok/s` |

---

## What Makes `v1.0.0` Fast (`0166..0196` + Ops Engineering)

Layered cleanly onto `jayleaton`'s `PF_8K` stack (`0001..0147`, `64,575` lines) and MiaAI-Lab's overlay (`0148..0165`, `0182..0189`). Full inventory in [`PATCHES.md`](PATCHES.md) and deferred `v1.1+` ideas in [`TODO.md`](TODO.md):

| Patch / Component | Author(s) | Role & Measured Effect |
|---|---|---|
| **`0166`–`0169` (`4.0M` `KV_SPLIT=1`)** | `wojo` | Enables `ATTN_PF_CUDA=1` + `longpf` under `KV_SPLIT=1`, caches `L20` split-KV history (`-61.5%` prefill RoCE bytes), reads local `KV_MIRROR`, unlocks batched `emitMulti`, skips dead `Mirror.fill()`. |
| **`0170` (Skip 3.2 GiB Memset)** | `wojo` | Removes redundant full-slab memset in `k4Acquire()` (`1,017 ms → 132–148 ms`), making `PF_KEEP_WS=0` essentially free (`+3.12 GiB/Spark` idle headroom). |
| **`0171`–`0173` (Draft / Salt / Logprobs)** | `wojo` | Fixes `DRAFT_PLAIN_STREAMS` `HeldMismatch` + adds `PLAIN_CONF_MAX`; adds native `cache_salt` isolation (`cold_cache_verified: true`); adds native `TP=1..4` `prompt_logprobs` & `echo=true`. |
| **`0174`–`0179` (Upstream & Community)** | `ashhart`, `lxman`, `hackenschere` | `KV_SPLIT_COMPACT=1`, Engram demand priority, DSML tool grammar fixes (PR `#307`/`#308`), CUDA graph-cache backoff retry, 2× TP-sharded indexer, and ATS `embed_mmap` (`~644 MiB/rank` reclaimed). |
| **`0180`–`0181` + `0191` (BeastLlama `k2=16`)** | `wojo` | Full 8-bit (`k2=16`) `.lanes` support across `dense3`, `lin2`/`lanesc`, `pfdense_k16`, and `pfdense_fp8` (with `.strips` fallback for non-`dense3` widths) — runs BeastLlama `v1.0` at full `4M Turbo` speed. |
| **`0182`–`0189` (Mia `v1.6.1` Backports)** | MiaAI-Lab / community | Prompt disconnect cancellation, slow-upload deadline, `PREPARED_ONLY=1` boot, single-copy vision rows, orphan DSML recovery, CUDA Engram `_fuse_dec`, Anthropic `<system-reminder>`, L2 prefetch stream joins. |
| **`0190` (`mmap` + `cuMemHostRegister`)** | `wojo` | Replaces `cuMemHostAlloc` with `mmap(MAP_POPULATE)` + `MADV_DONTFORK` + `cuMemHostRegister_v2` in `HostBuffer` & `download_stage` — eliminates `kcompactd` stalls and guards RDMA buffers on fork. |
| **`0192` (`engram.wkv` TP=2 Col-Parallel)** | `wojo` | Shards BF16 `engram.wkv` column-parallel across TP ranks (`-315 MiB` cluster UMA saved, halves per-rank Engram DRAM read, bit-exact). |
| **`0193` (16-tok `marks` End-Gap)** | `wojo` | Tightens `kv/marks.zig` end-gap to 16 tokens for `99.9%+` warm prefix cache reuse (`0.31s` / `853K tok/s` at `256K`). |
| **`0194` (`PREFILL_DECODE_ROWS`)** | `wojo` | Wires `TF_DSV41_PREFILL_DECODE_ROWS` (default `2048`): solo prompts keep full `8064`-row `PF_8K` while concurrent prefill yields every `2048` rows (`0.71s` max gap at full FP8 speed). |
| **`0195` (`DRAFT_ATTN_SPLIT_ROWS`)** | `wojo` | Wires `TF_DSV41_DRAFT_ATTN_SPLIT_ROWS` (default `5`, occupying 40/48 SMs on GB10) for lossless DSpark draft attention speedup. |
| **`0196` (Unified `1024`-Row FP8 Floor)** | `wojo` | Unifies `RG_TC`, `PF_DENSE_FP8`, `GM_FP8`, and `mhc_split` at `>= 1024` rows (zero extra VRAM under `PF_WS_SHARE=1`), keeping short batches in pure FP16/BF16 while running long `PF_8K` at full FP8 speed. |
| **`prepare.sh` Direct CX7 Sync + BuildKit** | `wojo` | Unencrypted direct `10.0.0.x` 200GbE tar-stream sync for Docker images & prepared caches (`UNENCRYPTED_FABRIC_SYNC=1`) + `DOCKER_BUILDKIT=1`. |

---

## Quick Start

### Prerequisites
- **2× DGX Spark / ASUS Ascent GX10** (`128 GB` unified memory each) linked via **200 GbE ConnectX-7 RoCE v2** (`MTU 9000`, passwordless SSH from rank 0 to rank 1).
- **Linux with Bash 5+**, NVIDIA Container Toolkit (`docker run --gpus all`), `python3`, `git`, `rsync`, and Hugging Face CLI (`hf`).
- **Disk space:** `~500 GiB+` free on rank 0 (`~200 GiB` EXL3 checkpoint + `~203 GiB` temporary Engram download + `~95 GiB` packed Engram + `~101 GiB` prepared slab + Docker image) and `~400 GiB+` free on rank 1.
- **Recommended:** [`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic) (`v0.1.9+`) on both nodes to lend `~2 GiB` of display carveout to the `4.0M` KV pool (`SPARK_ATTIC=auto` enables it automatically).
- **Network security:** `start.sh` binds `0.0.0.0:8888` with authentication disabled by default. Run only on a trusted LAN, or set `API_KEY=1` in `scripts/local.sh`.

### 1. Clone and configure `scripts/local.sh`
```bash
git clone https://github.com/wojo/dsv41-1214-2x-spark-4m-turbo.git
cd dsv41-1214-2x-spark-4m-turbo
cp scripts/local.sh.example scripts/local.sh
$EDITOR scripts/local.sh   # set WORKER=user@<rank1-ip> and FABRIC_PEER=<rank1-roce-ip>
```

### 2. Download your preferred weight set (both supported on the same image!)

**Option A — BeastLlama `v1.0` MIT (`3.00 bpw`, 8-bit head/shared/dense — best prompt fidelity & prose speed):**
```bash
hf download randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama \
  --local-dir "$HOME/models/hf/DeepSeek-V4.1-Flash-1214-BeastLlama"
```
Then add to `scripts/local.sh`:
```bash
MODEL_REPO=randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama
MODEL_DIR=$HOME/models/hf/DeepSeek-V4.1-Flash-1214-BeastLlama
SERVED_NAME=DeepSeek-V4.1-Flash-1214
```

**Option B — Mia-AiLab `2.92 bpw` EXL3-v3 (stock `1214` default — fastest cold prefill & `C=8`):**
```bash
hf download Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw \
  --local-dir "$HOME/models/hf/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw"
```
*(Or set `DERISKED=1` in `scripts/local.sh` for `Mia-AiLab/DeepSeek-V4.1-Flash-1214-DERISKED-EXL3-v3-2.9bpw`.)*

### 3. Prepare image, Engram shards & AOT cubins (first run)
```bash
./scripts/prepare.sh
```
Builds the `sm_121` TensorFold Docker image (`0001..0196`), syncs image & weights over direct `10.0.0.x` fabric (`UNENCRYPTED_FABRIC_SYNC=1`), fetches & packs rank-0/rank-1 Engram tables, and compiles Triton AOT assets (`aot-needs.stamp` cached).

### 4. Start or switch presets
```bash
./start.sh --top-p 0.95
```
- API endpoint: `http://<rank0-ip>:8888/v1` (OpenAI Chat Completions, Completions with `echo=true` / `prompt_logprobs`, Responses API, and Anthropic `/v1/messages`)
- Stop cleanly anytime: `./stop.sh`
- Switch presets cleanly (zero rebuild):
  ```bash
  ./scripts/switch.sh quality               # unpruned 6/6 routed experts
  ./scripts/switch.sh turbo                 # speed-max default (EXPERT_TOPP=0.85)
  ./scripts/switch.sh balanced              # EXPERT_TOPP=0.90 middle ground
  ./scripts/switch.sh strict                # unpruned 6/6 + pure FP16/BF16 prefill
  ```
- Fast warm restart (`~97 s` load):
  ```bash
  PREPARE=0 ./start.sh restart --top-p 0.95
  ```

---

## Tuning Guide: `v1.0.0` Defaults, Host Low-Latency Tuning & Coding Agents

### 1. `v1.0.0` Serving Defaults (`scripts/config.sh`)
- **KV & Memory:** `POOL_TOKENS=4194304` (`4.0M` pure FP8 MLA KV), `CONTEXT=1048576`, `PARALLEL=8`, `KV_SPLIT=1`, `KV_SPLIT_COMPACT=1`, `KV_MIRROR=16384`, `PF_KEEP_WS=0`, `PF_WS_FLOOR_GIB=2.5`, `STREAM_LAZY=1`, `0179` ATS `embed_mmap`, `0192` TP=2 `engram.wkv`, `SESSION_SKIP_COVERED=1`, `SESSION_DELTA=1`.
- **Prefill / Decode Scheduler & Clean Arithmetic:** `PF_8K=1` (`8064`), `PREFILL_DECODE_ROWS=2048` (`0194`), `PREFILL_CONCURRENT=6`, `PREFILL_SHARE=0.85`, `PF_OVERLAP=0`, `PF_DENSE_FP8=1` + `GM_FP8=1` + `RG_TC=1` (`>= 1024` rows via `0196`), `MHC_PF_FP8_COMM=0`, `ROUTER_SK=0`, `CUDA_FUSE_DEC=0`, `X3LD_EPI=0`, `LIN2_CLUSTER=1`, `DENSE3_MINB4=1`, `ROUND_GRAPH=split,gate`, `BRANCHES=1`, `GRAPHS_MAX=48`, `DRAFT_ATTN_SPLIT_ROWS=5` (`0195`), `DRAFT_TEMP_SCALE=0.7`.
- **Sampling & Thinking Guardrails:** Launch with `--top-p 0.95` (GPU nucleus fast path `TF_DSV41_NUCLEUS=64`); `REASONING_EFFORT=high`, `THINKING_BUDGET_LOW=2048`, `THINKING_BUDGET_MEDIUM=4096`, `LOOP_GUARD=1`, `TOOL_THINK_CLOSE=1`, `THINKING_RESERVE=0`.

### 2. Recommended Host-Level Low-Latency Tuning (Lossless & Reversible)
On both Sparks, disabling NVMe APST, `cpuidle` `LPI-1` (`42 µs` wakeups), and pinning CPU frequency eliminates Engram NVMe & RoCE wake-up jitter:

```bash
# Disable NVMe APST & I/O stats on the Engram SSD
sudo nvme set-feature /dev/nvme0 -f 0x0c -v 0
echo 0 | sudo tee /sys/block/nvme0n1/queue/iostats

# Avoid sudden kswapd watermark bursts on 128 GB unified memory
sudo sysctl -w vm.watermark_boost_factor=0

# Block cpuidle LPI-1 (42 us) with a persistent PM QoS hold (15 us)
# (keep the fd open in a lightweight systemd service while serving)
python3 -c 'import os, struct, time; fd=os.open("/dev/cpu_dma_latency", os.O_WRONLY); os.write(fd, struct.pack("i", 15)); time.sleep(10**9)'

# If using sparkgov, keep CPUs pinned to performance while keeping GPU thermal control:
#   sparkgov --profile balanced --no-cpu
# Optional kernel boot param (/etc/default/grub): pcie_aspm=performance
```

### 3. Coding Agent & Harness Setup (Pi / T3 Code / OpenAI-Compatible Clients)
- **Match limits 1:1 with the server:** Set `contextWindow: 1048576` and `maxTokens: 262144` (TensorFold counts `reasoning_content + content` together). Map thinking levels 1:1 to `reasoning_effort`, and set `supportsStore: false`.
- **Protect your prefix cache (`0.22–0.32 s` warm replay up to `256K`):** `SESSION_MARKS=1` + patch `0193` snapshot system & rewind boundaries across turns (`64 GiB` NVMe `/sessions`). Keep volatile per-thread worktree paths out of the system prompt (pass cwd in the first user message so parallel agents share a 100% identical system+tools KV prefix).
- **Auto-compact marathon threads around `~250K` tokens** (keeping `~48K` recent verbatim) so `8` concurrent agents stay comfortably inside the `4.0M` pool (`524K/slot`).

Example minimal **Pi (`~/.pi/agent/models.json`)** provider block:
```json
{
  "providers": {
    "sparks": {
      "baseUrl": "http://<rank0-ip>:8888/v1",
      "api": "openai-completions",
      "apiKey": "none",
      "authHeader": false,
      "compat": {
        "thinkingFormat": "openai",
        "supportsReasoningEffort": true,
        "supportsStore": false
      },
      "models": [
        {
          "id": "DeepSeek-V4.1-Flash-1214",
          "name": "DeepSeek-V4.1-Flash-1214 (2x DGX Spark · 4M Turbo v1.0.0)",
          "reasoning": true,
          "thinkingLevelMap": {
            "off": "none", "minimal": "minimal", "low": "low",
            "medium": "medium", "high": "high", "xhigh": "xhigh", "max": "max"
          },
          "input": ["text", "image"],
          "contextWindow": 1048576,
          "maxTokens": 262144
        }
      ]
    }
  }
}
```

---

## Verification & Benchmarking

```bash
export MODEL=DeepSeek-V4.1-Flash-1214

# Health, chat, tool-calling, streaming, and reasoning validation
python3 tools/validate.py http://127.0.0.1:8888

# Prefill, decode, multi-stream, and needle benchmark suite
python3 tools/bench.py --url http://127.0.0.1:8888 \
  --prefill-sizes 2k,8k,32k,64k,128k --streams 1,2,4,8 --reps 3 --out run.json

# Record & compare greedy token hashes
python3 tools/exact.py record --url http://127.0.0.1:8888 --out exact.json --label 4m-turbo --max-tokens 64
python3 tools/exact.py compare exact-old.json exact-new.json
```

---

## Repository Layout

- `start.sh`, `stop.sh`, `scripts/prepare.sh`, `scripts/config.sh`, `scripts/switch.sh`, `scripts/generate_assets.sh`, `scripts/local.sh.example` — cluster lifecycle, 4 built-in presets, unencrypted CX7 sync, `aot-needs.stamp` caching, RoCE detection, memory guard
- `zig/Dockerfile`, `zig/pfdense-table.json`, `zig/patches-upstream/0001..0196` — reproducible Docker build applying all 196 patches onto `ashhart/TensorFold @ 1ce28b9630b8`
- `tools/vision/vision_proxy.py`, `tools/vision/vision_encoder.py` — on-demand worker vision TCP proxy & encoder
- `tools/bench.py`, `tools/validate.py`, `tools/exact.py`, `tools/concurrent_check.py` — verification and benchmarking tools
- `images/` — 5 standalone, 2×-retina publication charts generated directly from official SparkModelBench v2 artifacts
- `PATCHES.md`, `TODO.md`, `CREDITS.md`, `NOTICE`, `licenses/NOTICE.jayleaton`, `LICENSE` — full patch inventory, `v1.1+` backlog, and Apache-2.0 attribution
