# DeepSeek-V4.1-Flash-1214 EXL3 on 2× DGX Spark / GB10 — 4M Turbo

> **`#1 / 7` OVERALL on Official SparkIndex 2.3 (`TP=2 · 256 GB`) — BOTH `PROFILE=turbo` (`75.39`) AND UNPRUNED `PROFILE=quality` (`73.94`) beat every peer on the leaderboard, with `4.0M` FP8 MLA KV, `5,904 tok/s` cold prefill, `161.9 tok/s` `C=8`, `20.0 / 20` Fidelity, and ReceiptBench `0.4.0` Certified (`43/43` PASS, Tool-Eval Hard `92.0 / 90.0`).**
>
> Built on [`ashhart/TensorFold`](https://github.com/ashhart/TensorFold) (`1ce28b9630b8`), [`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark) (`PF_8K` CUDA/FP8 kernel stack @ `5e5598003aba`, `0001..0147`), [`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks) (`v1.5.2`, `2.92 bpw` EXL3 weights & multi-agent overlay `0148..0165`), our **8 custom 4M Turbo patches (`0166..0173`)**, and **6 verified non-lossy upstream & community patches (`0174..0179`)** — **179 patches total** (`75,850` lines), all applying cleanly with zero conflicts.
>
> Defaults to **stock non-DERISKED `DeepSeek-V4.1-Flash-1214`** (`Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw`, rev `8aa45ea4118e`), with `DERISKED=1` supported cleanly via `./scripts/switch.sh` and shared family AOT/JIT caches (`aot-needs.stamp`). See [`PATCHES.md`](PATCHES.md), [`CREDITS.md`](CREDITS.md), [`NOTICE`](NOTICE), and [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton) for full Apache-2.0 attribution.

---

## Design Philosophy & Four Built-In Presets (`turbo` / `quality` / `balanced` / `strict`)

All four presets share the same strictly non-lossy core:

- **Full `2.92 bpw` EXL3 (`mul1`) weights** (stock `1214` default, or `DERISKED=1` opt-in) — zero sub-2.7 bpw QAD weight compression.
- **Full `FP8` MLA KV cache** (`4,194,304` shared tokens via `KV_SPLIT=1` + `KV_SPLIT_COMPACT=1`, up to `1M` per request or `524K/slot` equal split across `8` live slots, plus `KV_MIRROR=16384`) — **zero 4-bit KV**, **zero Coal6 / Coal4** attention approximations, and every emitted token verified by the full target model.
- **Maxed SparkModelBench v2 Fidelity (`20.0 / 20.0`):** `24 / 24` 2-hop needles (`16K–128K`) and prompt NLL **`ΔNLL +0.0123`** short / **`+0.0062`** 32K vs. the TP=4 native FP8+MXFP4 anchor (`0` non-finite tokens across `54,957` scored tokens; well inside the `0.015` green threshold).
- **Zero-copy ATS embeddings + `PF_KEEP_WS=0` headroom:** Patch `0179` (`ashhart`) mmaps BF16 `embed.weight` read-only on Linux ATS GPUs (`~644 MiB/rank` / `~1.26 GiB` reclaimed across 2× GB10) and 2× TP-shards long-context O(N²) indexer selection; patch `0170` drops a redundant `3.2 GiB` memset in `k4Acquire()` so `PF_KEEP_WS=0` returns `3.12 GiB/Spark` between prefills; `tools/vision/vision_proxy.py` idles at `~9.5–12 MiB` RSS and reaps PyTorch after `60s`.

### Built-In Presets (`./scripts/switch.sh <profile>`)

`PROFILE=turbo` is the **default everyday profile** (`#1 / 7` overall at `75.39`). Switch profiles in one command with `./scripts/switch.sh <turbo|quality|balanced|strict>` (zero image rebuild; clears stale `EXPERT_TOPP=` / `PF_DENSE_FP8=` / `ADAPT_BYPASS=` overrides in `scripts/local.sh`):

| Profile | Routing / Prefill | SparkIndex | C4 / C8 | Best For |
|---|---|---:|---:|---|
| **`turbo`** *(default)* | `top-p 0.85` · FP8 dense PF | **`75.39` (`#1/7`)** | `27.35s` / `161.9` | Everyday speed & multi-agent throughput |
| **`quality`** | **Unpruned 6/6** · FP8 dense PF | **`73.94` (`#1/7`)** | `29.19s` / `148.5` | Exact 6/6 routing (`RB 0.4.0` `43/43` valid) |
| **`balanced`** | `top-p 0.90` · FP8 dense PF | *middle ground* | `28.29s` / `157.2` | Light pruning (`11/12` Q) |
| **`strict`** | **Unpruned 6/6** · **BF16 dense PF** | *zero-FP8 dense* | *zero rebuild* | Strict BF16 prefill parity (`PF_DENSE_FP8=0`) |

![Built-In Serving Profiles Comparison](images/profile_comparison.png)

> **Full precision disclosure:**
> - **`EXPERT_TOPP=0.85`** (`PROFILE=turbo`, inherited from Mia/jayleaton) prunes low-mass routed experts during decode for `+5.4%` to `+8.3%` throughput (`161.9` vs `148.5 tok/s` at `C=8`); **`PROFILE=quality`** disables it completely (`EXPERT_TOPP=""`, full 6/6 routed experts) and **still takes `#1 / 7 OVERALL` (`73.94` vs `#2 Flare 2.65b` `73.89`)**.
> - **`PF_DENSE_FP8=1`** (active in `turbo`, `quality`, and `balanced`) applies E4M3 Tensor Cores only to `>=128`-row dense prefill (all decode `<128` rows stays full EXL3/BF16). Its measured prompt NLL is **`ΔNLL +0.0062`** at 32K vs. the TP=4 native FP8+MXFP4 anchor — only **`+0.0017` nats over BF16 dense prefill**. Set **`PROFILE=strict`** (or `PF_DENSE_FP8=0`) for pure BF16 dense prefill with zero rebuild.

---

## Official SparkModelBench v2 / SparkIndex 2.3 Results (`TP=2 · 256 GB`)

Both full unedited 7-lane runs use **stock `DeepSeek-V4.1-Flash-1214`** (`rev 8aa45ea4118e`), patches `0001..0179`, `validation_errs: []`, `lossy: null`, `incomplete: null`, `cold_cache_verified: true`, and stock unlocked GB10 clocks:

### 1. Official SparkIndex 2.3 Standings — `#1 / 7` Overall (`Turbo` & Unpruned `Quality`)
![Official SparkIndex 2.3 Standings and Staggered C4](images/sparkindex_and_c4.png)

### 2. Cold Prefill Throughput (`8K → 256K`) & `4.0M` FP8 KV Capacity
![Cold Prefill Throughput and 4.0M FP8 KV Capacity](images/prefill_and_kv_capacity.png)

### 3. Single-Stream Decode & Multi-Stream Concurrency (`C=1 → C=8`)
![Single-Stream Decode and Multi-Stream Concurrency](images/decode_and_concurrency.png)

### 4. Prefix Cache Warm Replay (`8K → 256K`), `turbo` vs. `quality` A/B & ReceiptBench `0.4.0`
![Prefix Cache Warm Replay, Presets and ReceiptBench 0.4.0](images/replay_and_presets.png)

---

### Full 7-Lane Official Scorecard (`4M Turbo 0179` vs. Unpruned `4M Quality 0179`)

| Pillar / Lane | **`4M Turbo 0179` (`PROFILE=turbo`)** | **`4M Quality 0179` (`PROFILE=quality`, Unpruned)** |
|---|---|---|
| **Official SparkIndex 2.3 (`TP=2` DeepSeek-V4.1-Flash)** | **`75.39 / 100` (`#1 / 7` OVERALL)** | **`73.94 / 100` (`#1 / 7` OVERALL)** |
| **Serving Subtotal (Non-Quality `/75`)** | **`52.49 / 75`** (beats BeastLlama c66a `49.49` on every pillar) | **`51.14 / 75`** (beats BeastLlama c66a `49.53` on every pillar) |
| **RigMark Quality (`12` tasks + `15/15` decode gates)** | **`22.9 / 25`** (`11/12` passed in `666.0 s`; only `statement-redact` hit 8K cap) | **`22.8 / 25`** (`11/12` passed in `717.6 s`; only `statement-redact` timed out) |
| **Fidelity (Prompt NLL + 2-Hop Needles)** | **`20.0 / 20`** (`24/24` needles in `102.0 s`; Short `Δ +0.0123`, 32K `Δ +0.0062`, `0` non-finite) | **`20.0 / 20`** (`24/24` needles in **`42.7 s`**; bit-identical Short `Δ +0.0123`, 32K `Δ +0.0062`) |
| **Staggered C4 (`4 × 16K + 400`, `1 s` stagger)** | **`12.7 / 20`** — **`27.35 s`** median wall, **`1.67 s`** max gap, `100%` complete | **`12.3 / 20`** — **`29.19 s`** median wall, **`1.66 s`** max gap, `100%` complete |
| **Cold Prefill (`8K / 32K / 64K / 128K / 256K`)** | **`8.4 / 15`** — **`4,589 / 5,689 / 5,904 / 5,900 / 5,775 tok/s`** (`256K` in **`45.39 s`**) | **`8.2 / 15`** — **`3,645 / 5,678 / 5,862 / 5,888 / 5,767 tok/s`** (`256K` in **`45.46 s`**) |
| **Warm Prefix Replay TTFT (`8K → 256K`)** | **`0.249 → 0.346 s`** (`21.8×` @ `32K`, `131.2×` @ `256K` / `758.2K tok/s`) | **`0.244 → 0.353 s`** (`21.1×` @ `32K`, `128.8×` @ `256K` / `743.4K tok/s`) |
| **Single-Stream Decode (`C=1` Code / Prose / Struct)** | **`7.1 / 12`** — **`87.01 / 52.79 / 118.02 tok/s`** (`15/15` gates) | **`6.8 / 12`** — **`82.29 / 50.62 / 110.11 tok/s`** (`15/15` gates) |
| **Concurrency (`C=1 / 2 / 4 / 8`, 256 tok code)** | **`4.2 / 8`** — **`60.2 / 86.5 / 126.1 / 161.9 tok/s`** (beats Flare 2.65b & 2.35b!) | **`3.9 / 8`** — **`55.1 / 81.1 / 116.3 / 148.5 tok/s`** (`+7.4%` vs BeastL c66a) |

---

### All `TP=2 · 256 GB` DeepSeek-V4.1-Flash Peers (Official SparkIndex 2.3)

| Rank | Build / Engine | Precision / KV / Pool | Total | Srv /75 | Qual | Fidel | C4 | PF | Dec | Conc | 128K Cold PF | C=8 Agg | C4 Wall |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **`#1`** | **`4M Turbo 0179` (`PROFILE=turbo`)** | **Full `2.92 bpw` · FP8 KV · `4.0M`** *(top-p `0.85`)* | **75.39** | **52.49** | **22.9** | **20.0** | **12.7** | **8.4** | **7.1** | **4.2** | **5,900** | **161.9** | **27.35 s** |
| **`#1*`** | **`4M Quality 0179` (`PROFILE=quality`)** | **Full `2.92 bpw` · FP8 KV · `4.0M`** *(unpruned 6/6)* | **73.94** | **51.14** | **22.8** | **20.0** | **12.3** | **8.2** | **6.8** | **3.9** | **5,888** | **148.5** | **29.19 s** |
| `#2` | Flare main (TrellisMX v7 QAD) | *Reduced* **`2.65 bpw` QAD** · NVFP4 KV | 73.89 | 52.29 | 21.6 | 20.0 | 13.0 | 9.2 | 6.0 | 4.1 | 7,456 | 158.0 | 26.45 s |
| `#3` | Flare v0.7.5+ (TrellisMX v5 DUO) | *Reduced* **`2.35 bpw` QAD** · NVFP4 KV | 73.82 | 52.12 | 21.7 | 20.0 | 13.2 | 9.1 | 5.9 | 4.0 | 7,298 | 160.1 | 25.75 s |
| `#4` | BeastLlama c66a (TensorFold) | `2.96 bpw` · *Reduced* **4-bit KV** · `1.05M` | 73.39 | 49.49 | 23.9 | 20.0 | 11.4 | 7.8 | 6.7 | 3.6 | 4,335 | 138.2 | 33.93 s |
| `#5` | RAD v0.90.0 | `3.0 bpw` · *Lossy* **Coal6** · FP16 KV | 71.45 | 48.55 | 22.9 | 19.5 | 9.3 | 6.9 | 7.3 | 5.6 | 2,000 | 212.8 | 56.58 s |
| `#6` | BeastLlama Phase 17 T5 | *Reduced* **`2.16 bpw` · 3b Attn · Coal4** | 63.83 | 43.93 | 19.9 | 15.1 | 8.3 | 4.9 | 11.6 | 4.2 | 2,354 | 161.9 | 51.47 s |
| *ref* | MiaAI-Lab v1.4 *(upstream ref)* | `2.92 bpw` · FP8 KV · `1.5M` | 57.80 | 36.70 | 21.1 | 15.6 | 8.9 | 2.2 | 7.3 | 3.2 | *unverif.* | 111.0 | 44.43 s |
| `#7` | spark-ds41f-1214 (Native) | Native FP8+MXFP4 · `262K` | 55.38 | 35.08 | 20.3 | 20.0 | 5.6 | 5.9 | 2.7 | 0.9 | 3,996 | 29.0 | 97.07 s |

> **Mia v1.5.2 Published Reference\* (different Spark pair, `DERISKED=0`, `PARALLEL=4`, SparkDash):** MiaAI-Lab's published `v1.5.2` README reports `2,985 → 2,656 tok/s` cold prefill (`2K → 128K`) and `2,328 tok/s` (`112.9 s`) at `256K` with `1.5M` default KV pool. Included strictly as a published reference — not a same-machine measurement. Our SparkModelBench v2 cold prefill reaches **`5,904 tok/s`** (`64K`) / **`5,900 tok/s`** (`128K`, **`2.22×`**) and **`5,775 tok/s`** (`45.4 s`) at `256K` (**`2.48×`**).

---

## ReceiptBench `0.4.0` Certified Verification (`43 / 43` Checks PASS)

Full signed `receiptbench-bundle/2` run (`quality-4m-0179-exact.rbz`, **`level: valid`**, `43 / 43` integrity & rank checks passed, `0` request errors, `0` truncated streams, `0` malformed SSE lines) verified on unpruned **`PROFILE=quality`** (`routing_exact: true`, `pruning_flags: []`, `EXL3-2.92bpw`, `kv_cache_dtype: fp8`):

- **Local Verified Bundle:** `quality-4m-0179-exact.rbz` (run UUID `848ba004-892c-4ea0-9c02-c308655d861d`, `receiptbench validate` → `43 / 43` PASS, `level: valid`)
- **Tool-Eval Hard Mode (109 scenarios):** **`92.0`** (thinking off) / **`90.0`** (thinking on) — `0` ungraded, `0` errors
- **SparkLab Throughput (3 repeats × ≥45 s windows):** `C=1` draftable **`59.0 tok/s`**, adversarial **`42.7 tok/s`**, `C=4` **`102.6 tok/s`**, `C=8` **`127.8 tok/s`**, TTFT p50 **`405 ms`**
- **Probes:** 32K prefill `4,646 tok/s` → `629 ms` warm replay (`9.8×`, `replay_parity_match: true`, `96.4%` reuse), Staggered 4×16K max gap `1,752 ms`, Vision **`3 / 3` verified**, Context boundary **`1,048,527` tokens probed (`1M`)**, Fidelity NLL `1.7345` nats

---

## What Makes 4M Turbo Fast (`0166..0179` + Ops Engineering)

Layered onto `jayleaton`'s `PF_8K` stack (`0001..0147`, `64,575` lines) and MiaAI-Lab's 18-patch overlay (`0148..0165`, `5,459` lines):

| Patch / Component | Author(s) | Role & Measured Effect |
|---|---|---|
| **`0166` (`ATTN_PF_CUDA` + `KV_SPLIT=1`)** | `wojo` | Lifts `!e.o.pool.?.split` guards so native CUDA CSA2/SWA prefill attention, fused `wo_a`, and `longpf` run under `4.0M` `KV_SPLIT=1`. |
| **`0167` (`L20` Split-KV History Reuse)** | `wojo` | Caches `KV_SPLIT_HISTORY` `w.kx.recv` across `L20 → L24/28/32/36` (`-61.5%` split-KV prefill RoCE bytes). |
| **`0168`–`0169` (`KV_MIRROR` + `emitMulti`)** | `wojo` | Local `KV_MIRROR` prefill reads, batched `emitMulti` under `KV_SPLIT=1`, skips wasted `mirrorStore` and dead `Mirror.fill()` past mirror. |
| **`0170` (Drop Redundant 3.2 GiB Memset)** | `wojo` | Removes redundant full-slab memset in `k4Acquire()` (`1,017 ms → 132–148 ms`), making `PF_KEEP_WS=0` essentially free. |
| **`0171` (Adaptive `DRAFT_PLAIN_STREAMS`)** | `wojo` | Fixes `HeldMismatch` crash in `draft/policy.zig` and adds opt-in `TF_DSV41_PLAIN_CONF_MAX` cutoff (default `DRAFT_PLAIN_STREAMS=0`). |
| **`0172` (Native `cache_salt` Isolation)** | `wojo` | Native `cache_salt` namespace isolation across RAM, GPU, and NVMe prefix KV stores (`cold_cache_verified: true`). |
| **`0173` (Native `prompt_logprobs` & `echo`)** | `wojo` | Native `prompt_logprobs` & `/v1/completions` `echo=true` CUDA kernel across `TP=1..4` (`0` non-finite across `54,957` tokens). |
| **`0174` (Split-KV Compact Union)** | `ashhart` | Omits padding from negotiated split-KV prefill unions (`KV_SPLIT_COMPACT=1`) + exact top-k tie agreement across TP ranks. |
| **`0175` (Engram Demand Priority)** | `ashhart` | Prioritizes full Engram demand groups ahead of read-ahead in Linux/Darwin reader pools. |
| **`0176` (Tool Grammar `$defs`/Patterns)** | `lxman` *(Mia PR `#307`)* | Fixes DeepSeek DSML grammar probe, local `$defs` hoisting, unanchored regex patterns, and required-first property ordering. |
| **`0177` (`tool_choice=none` DSML Strip)** | `lxman` *(Mia PR `#308`)* | Strips suppressed DSML/tool envelopes under `tool_choice="none"` while keeping tools in prompt for prefix cache hits. |
| **`0178` (CUDA Graph-Cache Retry)** | `hackenschere` | One failed CUDA graph capture no longer permanently disables graphs (exponential backoff retry, 8-in-a-row cap). |
| **`0179` (2× TP-Sharded Indexer + ATS mmap)** | `ashhart` | **2× faster** O(N²) TP-sharded long-context indexer (`TF_DSV41_INDEX_TP_SHARD=1`) + zero-copy ATS file-mmap embeddings (`TF_DSV41_EMBED_MMAP`, reclaims **`~644 MiB/rank`**). |
| **`scripts/switch.sh` + `aot-needs.stamp`** | `wojo` | One-command preset/checkpoint switcher, shared family `ASSETS_DIR` / `RUNTIME_CACHE_DIR` across `DERISKED=0/1`, and SHA-256 stamp cache eliminating redundant 22-minute AOT re-enumeration. |
| **`vision_proxy.py` + `HOME=/cache`** | `wojo` | On-demand worker vision TCP proxy (`~10 MiB` idle RSS, reaps PyTorch after `60s`) + persistent `/cache` digests (`~3.2×` faster warm restarts). |

---

## Quick Start

### Prerequisites
- **2× DGX Spark (or any dual-GB10 pair)** (`128 GB` unified memory each) linked via **200 GbE ConnectX-7 RoCE v2** (`MTU 9000`, passwordless SSH from rank 0 to rank 1).
- **Linux with Bash 5+**, NVIDIA Container Toolkit (`docker run --gpus all`), `python3`, `git`, `rsync`, and Hugging Face CLI (`hf` / `huggingface-hub`).
- **Disk space:** `~500 GiB+` free on rank 0 (`~199 GiB` EXL3 checkpoint + `~203 GiB` temporary Engram shard download + `~95 GiB` packed Engram + `~101 GiB` prepared cache + Docker images) and `~400 GiB+` free on rank 1.
- **Recommended:** [`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic) (`v0.1.9+`) running on both nodes to lend `~1.91 GiB` of display carveout to the `4.0M` KV pool (`SPARK_ATTIC=auto` enables it automatically when present).
- **Network security:** `start.sh` binds `0.0.0.0:8888` with authentication disabled by default. Run only on a trusted, restricted LAN — or set `API_KEY=1` in `scripts/local.sh` to require bearer authentication.

### 1. Clone and configure `scripts/local.sh`
```bash
git clone https://github.com/wojo/dsv41-1214-2x-spark-4m-turbo.git
cd dsv41-1214-2x-spark-4m-turbo
cp scripts/local.sh.example scripts/local.sh
$EDITOR scripts/local.sh   # set WORKER=user@<rank1-ip> and FABRIC_PEER=<rank1-roce-ip>
```

### 2. Download the Stock `2.92 bpw` EXL3 checkpoint (`DERISKED=0` default)
`scripts/prepare.sh` verifies that `MODEL_DIR` exists (it only auto-downloads the external Engram shards, `~203 GB`). Download the stock `1214` checkpoint (rev `8aa45ea4118eefed38765e226634c1ea4e34279a`):
```bash
hf download Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw \
  --local-dir "$HOME/models/hf/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw"
```
*(To use the DERISKED variant instead, set `DERISKED=1` in `scripts/local.sh` or pass `--derisked 1` to `./scripts/switch.sh` and download `Mia-AiLab/DeepSeek-V4.1-Flash-1214-DERISKED-EXL3-v3-2.9bpw`.)*

### 3. Prepare image, Engram shards & AOT cubins (first run)
```bash
./scripts/prepare.sh
```
This builds the `sm_121` TensorFold Docker image (applying `zig/patches-upstream/0001..0179`), syncs the image and checkpoint to rank 1, fetches & packs rank-0/rank-1 Engram tables, and compiles the `sm_121` Triton AOT assets (`~113` cubins, cached via `aot-needs.stamp` in the shared family `ASSETS_DIR`). **Note:** `prepare.sh` uses `rsync --delete` to mirror `MODEL_DIR` and `ASSETS_DIR` to the worker node.

### 4. Start or switch presets on the cluster
```bash
./start.sh --top-p 0.95
```
- API endpoint: `http://<rank0-ip>:8888/v1` (OpenAI Chat Completions, Completions with `echo=true` / `prompt_logprobs`, Responses API, and Anthropic Messages API)
- Served model ID: `DeepSeek-V4.1-Flash-1214` (or `DeepSeek-V4.1-Flash-1214-DERISKED` when `DERISKED=1`)
- Stop cleanly anytime: `./stop.sh`
- Switch presets (or toggle `DERISKED=0`/`1`) cleanly in one command — updates `scripts/local.sh`, clears stale preset knob overrides, restarts, and verifies `/v1/models`:
  ```bash
  ./scripts/switch.sh quality               # unpruned 6/6 routed experts (#1/7: 73.94)
  ./scripts/switch.sh turbo                 # speed-max default (#1/7: 75.39)
  ./scripts/switch.sh balanced              # EXPERT_TOPP=0.90 middle ground
  ./scripts/switch.sh strict                # unpruned 6/6 experts + pure BF16 dense prefill
  ./scripts/switch.sh turbo --derisked 1    # switch checkpoint (reuses shared AOT/JIT caches)
  ./scripts/switch.sh quality --no-restart  # update scripts/local.sh only
  ```
- Fast warm restart (skips `prepare.sh` and reuses cached digests in `~106–110 s` load / `~125–130 s` total):
  ```bash
  PREPARE=0 ./start.sh restart --top-p 0.95
  ```

---

## Tuning Guide: Championship Knobs, Optional Host NVMe/PCIe Tuning & Coding Agents

### 1. Championship Serving Defaults (`scripts/config.sh`)
Verified across official SparkModelBench v2 & ReceiptBench `0.4.0`:
- **KV & Memory:** `POOL_TOKENS=4194304` (`4.0M`), `CONTEXT=1048576`, `PARALLEL=8`, `KV_SPLIT=1`, `KV_SPLIT_COMPACT=1`, `KV_MIRROR=16384`, `PF_KEEP_WS=0`, `PF_WS_FLOOR_GIB=2.5`, `STREAM_LAZY=1`, plus `0179` automatic ATS `embed_mmap` (`~644 MiB/rank` reclaimed).
- **Prefill / Decode Scheduler & Kernels:** `PF_8K=1` (`8064`), `PREFILL_CONCURRENT=6`, `PREFILL_SHARE=0.92` (with Mia PR `#287` by `hackenschere`), `PF_OVERLAP=0`, `BATCH_SHORT=512`, `PREFILL_OLDEST_PCT=0`, `ROUTER_SK=1`, `LIN2_CLUSTER=1`, `DENSE3_MINB4=1`, `ROUND_GRAPH=split,gate`, `BRANCHES=1`, `GRAPHS_MAX=48`, `CODE_ACCEPT=1`, `ATTN_SWA_DIRECT=1`, `ENGRAM_POLL=1`, `DRAFT_PLAIN_STREAMS=0`, `SPEC_NUCLEUS=1`.
- **Sampling & Thinking Guardrails:** Launch with `--top-p 0.95` (stays on GPU nucleus fast path `TF_DSV41_NUCLEUS=64` + graphed DSpark drafting); default `REASONING_EFFORT=high`, `THINKING_BUDGET_LOW=2048`, `THINKING_BUDGET_MEDIUM=4096`, `LOOP_GUARD=1`, `TOOL_THINK_CLOSE=1`, `THINKING_RESERVE=0` (opt in via `THINKING_RESERVE=4096` if your harness sends small `max_tokens`).

### 2. Optional Host-Level NVMe / PCIe Low-Latency Tuning (Non-Lossy & Reversible)
Engram streaming (`engram-l{1,14}` NVMe reads) and unified-memory page reclaim benefit from eliminating NVMe power-state wakeups and PCIe ASPM latency on both Sparks. All four knobs below are strictly non-lossy and reversible on reboot:

```bash
# Disable NVMe APST (Autonomous Power State Transitions) on the Engram SSD
sudo nvme set-feature /dev/nvme0 -f 0x0c -v 0

# Disable per-I/O stats accounting on the NVMe queue
echo 0 | sudo tee /sys/block/nvme0n1/queue/iostats

# Avoid sudden kswapd watermark bursts on 128 GB unified memory
sudo sysctl -w vm.watermark_boost_factor=0

# Optional kernel boot parameter (in /etc/default/grub GRUB_CMDLINE_LINUX_DEFAULT):
#   pcie_aspm=performance
```

### 3. Coding Agent & Harness Setup (Pi / T3 Code / OpenAI-Compatible Clients)
- **Match limits 1:1 with the server:** Set `contextWindow: 1048576` and `maxTokens: 262144` (TensorFold counts `reasoning_content + content` together and auto-clamps to remaining context room). Map thinking levels 1:1 to `reasoning_effort` (`off → none`, `minimal..max` verbatim), and set `supportsStore: false`.
- **Protect your prefix cache (`0.249–0.346 s` warm replay up to `256K`):**
  - `SESSION_MARKS=1` automatically snapshots the system block and rewind point across turns and restarts (`64 GiB` NVMe `/sessions`).
  - **Don't inject volatile strings into the system prompt** — DeepSeek's chat template renders tool schemas *after* the system message, so a unique per-thread git worktree path embedded early in the system prompt busts the KV prefix cache for the entire system prompt and tool schemas (`20K–45K` tokens). Normalize worktree paths to a deterministic repo-scoped placeholder inside the system message and pass the concrete cwd in the first user message.

  <details>
  <summary><strong>Example prompt: ask Pi (in T3 Code) to create a worktree prefix-cache extension</strong></summary>

  ```text
  Create a lightweight Pi extension in ~/.pi/agent/extensions/worktree-cache-fix.ts
  for T3 Code worktree sessions so parallel agents on the same repo share a 100%
  identical KV prefix cache:

  1. Hook `context_with_system` and inspect the leading `system` message
     (`sections` and/or `content`) for a T3 worktree path matching
     `/<prefix>/.t3/worktrees/<repo>/<worktree-id>`. If not present, return
     without modifying anything.
  2. In every `system` message (`sections` and `content`), replace
     `<worktree-root>/` with `./` and any bare `<worktree-root>` with a
     deterministic repo-scoped placeholder such as `<worktree:<repo>>`.
  3. Prepend `<workspace_cwd><worktree-root></workspace_cwd>\n\n` once to the
     first `user` message (supporting both string and content-block arrays),
     which sits AFTER the system prompt and tool schemas so prefix caching stays
     intact while the model still knows its exact working directory and tool
     execution cwd is unchanged.
  4. Keep the extension read-only/stateless and add a quick test verifying that
     two different worktree hashes for the same repo produce byte-identical
     system messages.
  ```
  </details>

- **Auto-compact marathon threads around `~250K` tokens (keeping `~48K` recent verbatim):** Even with a `1M` context window and `4.0M` shared KV pool, compacting around `~250K` keeps attention sharp, keeps warm TTFT under `350 ms`, and lets `8` concurrent agents coexist comfortably inside the `4.0M` pool (`524K`/slot equal split).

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
          "name": "DeepSeek-V4.1-Flash-1214 (2x DGX Spark · 4M Turbo)",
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

`tools/validate.py`, `tools/bench.py`, and `tools/exact.py` take the **server root URL (no `/v1`)**:

```bash
export MODEL=DeepSeek-V4.1-Flash-1214   # or DeepSeek-V4.1-Flash-1214-DERISKED if DERISKED=1

# Quick health, chat, tool-calling, streaming, and reasoning validation
python3 tools/validate.py http://127.0.0.1:8888

# Prefill, decode, multi-stream, and needle benchmark suite
python3 tools/bench.py --url http://127.0.0.1:8888 \
  --prefill-sizes 2k,8k,32k,64k,128k --streams 1,2,4,8 --reps 3 --out run.json

# Record greedy token hashes for reproducibility / regression checks
python3 tools/exact.py record --url http://127.0.0.1:8888 \
  --out exact.json --label 4m-turbo --max-tokens 64

# Compare two saved exactness records (exits 1 on any mismatch)
python3 tools/exact.py compare exact-old.json exact-new.json
```

---

## Repository Layout

- `start.sh`, `stop.sh`, `scripts/prepare.sh`, `scripts/config.sh`, `scripts/switch.sh`, `scripts/generate_assets.sh`, `scripts/local.sh.example` — cluster lifecycle, 4 built-in presets, `aot-needs.stamp` caching, shared family cache paths, RoCE detection, memory guard
- `zig/Dockerfile`, `zig/pfdense-table.json`, `zig/patches-upstream/0001..0179` — reproducible Docker build applying all 179 patches onto `ashhart/TensorFold @ 1ce28b9630b8`
- `tools/vision/vision_proxy.py`, `tools/vision/vision_encoder.py` — on-demand worker vision TCP proxy & encoder
- `tools/bench.py`, `tools/validate.py`, `tools/exact.py`, `tools/concurrent_check.py` — verification and benchmarking tools
- `images/` — 5 standalone, 2×-retina publication charts generated directly from raw SparkModelBench v2 & ReceiptBench `0.4.0` artifacts
- `PATCHES.md`, `CREDITS.md`, `NOTICE`, `licenses/NOTICE.jayleaton`, `LICENSE` — complete patch inventory and Apache-2.0 attribution
