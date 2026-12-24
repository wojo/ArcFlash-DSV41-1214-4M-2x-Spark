# `ArcFlash-DSV41-1214-4M-2x-Spark` — `v1.1.0`

[![Follow @rwojo on X](https://img.shields.io/badge/Follow_%40rwojo_on_X-000000?style=for-the-badge&logo=x&logoColor=white)](https://x.com/rwojo) [![GitHub @wojo](https://img.shields.io/badge/GitHub-%40wojo-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/wojo)

**Follow [@rwojo on X](https://x.com/rwojo)** for live 2× DGX Spark benchmark drops, TensorFold CUDA kernel experiments, and new release updates — or reach out on [GitHub (`@wojo`)](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark)!

**ArcFlash · `#1` Overall ReceiptBench `v0.8` · `#1` SparkModelBench v2 Serving Subtotal & `#1` TensorFold · DeepSeek-V4.1-Flash-1214 EXL3 on 2× DGX Spark / GB10 · Pure `4.0M` FP8 MLA KV + Simultaneous Vision · `202` Clean Patches**

> ### Our Goal & Engineering Ethos
> **Push 2× NVIDIA DGX Spark (GB10) running DeepSeek-V4.1-Flash-1214 to `#1` real-world serving speed, `#1` tail-latency smoothness, AND verified `4.0M` context capacity with simultaneous GPU vision and ZERO quality compromises — pure `4.0M` FP8 MLA KV (no 4-bit KV), zero Coal4/Coal6 shortcuts, full unpruned `6/6` exact-routing presets, and `100%` batch-invariant arithmetic across BOTH `BeastLlama 3.00 bpw` (8-bit head/shared/dense) and `Mia 2.92 bpw` checkpoints on a single unified image.**
>
> **Built through `202` stacked patches and dozens of controlled A/B kernel, scheduler, RoCE, memory-layout, and quantization experiments** — keeping only changes verified across fidelity, 2-hop needle, concurrency, `4.0M`+Vision soak, and batch-parity gates, and rejecting lossy or racy shortcuts (4-bit KV, Coal4/Coal6, `MHC_PROJ_DEFER` side-stream races, and `ROUTER_SK=1` parity drift).
>
> **Verified Results (Pending Official Leaderboard Submissions):**
> - **ReceiptBench `0.4.0` / ReceiptIndex `v0.8` (`spark-2x`):** **`#1 OVERALL` on ALL THREE full boards — `86.90` Full `bundle/2` (`+1.29` over `#2 c66a`), `86.28` Shared Board (`+0.19`), and `84.13` `no_think` Full `bundle/2` (`+0.08`)**, winning **all 4 pillars** (`Quality & Safety`, `Smoothness & Tail`, `Speed`, `Long Context`) with **`46/46 PASS`**, `level: valid`, **`100.00%` `batch_parity` (`277/277`, `kl = 0.0`)**, **`3/3` `vision` VERIFIED**, **pure FP8 MLA KV** (zero 4-bit KV), and **unpruned `6/6` `--routing-exact`**.
> - **SparkModelBench v2 / SparkIndex 2.3 (`TP=2 · 256 GB`, live `9705e4d`):** **`#1 OVERALL` Serving Subtotal (`52.39/75` Mia `turbo`, `#2` `52.28/75` UNPRUNED `6/6` Mia `quality` — both ahead of Flare `52.04`/`51.92` and `PLI Labs 1214` `51.82`)**, **`#1` TensorFold / Pure FP8 EXL3 (`75.59` `#3` overall & `75.28` UNPRUNED `6/6` `#4` overall — both beating `PLI Labs 1214` `74.92`)**, and **`#1` BeastLlama (`74.41` & `73.35` — both beating `BeastLlama c66a` `73.17`)**. Delivers `4.0×` the KV pool (`4.0M` pure FP8), `20.0 / 20.0` Fidelity, up to `5,903 tok/s` cold prefill, `905K tok/s` (`0.29 s`) warm `256K` replay, `61.4` prose / `89.8` code / `124.6` structured decode, `166.6 tok/s` `C=8`, and **`41.9 s` warm restarts (`-60%`)**. *(Flare's `76.82`/`76.74` totals use sub-2.7bpw QAD + NVFP4 latent KV and Protocol-4 manual `10→12` quality regrades; on raw `11/12` `T=0` runs and the 75-point Serving Subtotal, ArcFlash leads the field.)*
> - **Verified `4.0M` Pure FP8 KV + Full `PF_8K` + Simultaneous Active GPU Vision:** Empirically stress-tested on dedicated 2× DGX Sparks up to **`3,946,976` simultaneous live KV tokens (`94.1%` of `4.0M`)** with mid-flight Vision wakeups (`4/4` passkeys + `2/2` Vision, **`3,826.2 tok/s`** aggregate, `>= 2.62 GiB` min free RAM) and worst-case `1,004,564`-token `PF_8K` + `t+15s` Vision race (`2/2` passkeys + `1/1` Vision, `>= 2.22 GiB` min free RAM) — **`0` memguard dips, `0` restarts, `0` errors**.

### Standing on Giant Shoulders (Base Recipe & Full Upstream Credits)

This repository is derived directly from the **[`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks)** base recipe (`v1.5.2`–`v1.6.1+` orchestration, `start.sh`/`stop.sh`/`scripts/`, vision sidecar, `2.92 bpw` EXL3 checkpoints, and community PRs — itself crediting `blaesus/dsgx10` for early DGX Spark packaging), combined with:

- **[`ashhart/TensorFold`](https://github.com/ashhart/TensorFold)** (`1ce28b9630b8`) — native Zig + CUDA inference engine, DSpark speculative drafting, MLA paged KV, RoCE v2 TP, Engram streaming, and upstream patches `0174`, `0175`, `0179`
- **[`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark)** (`5e5598003aba`, `0001..0147` + `zig/pfdense-table.json`) — the massive `64,575`-line `PF_8K` CUDA/FP8 prefill & RoCE optimization stack (plus `Haki0x`, `unpopulist/TensorPop`, `kindlingai`, and `b12x`/RoCEnante; verbatim notice in [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton))
- **Community PR contributors ported from MiaAI-Lab (`0148..0165`, `0176..0178`, `0182..0189`, `0197..0200`):** `ProprietaryLegal`, `hackenschere`, `lxman`, `npushkarev`, `olivierzach`, `alessio-ds`, `NguyenPhan2810`, `m4rcde`, `krunkosaurus`, `NiloLemos`, and `MiaAI-Lab`
- **[`randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama`](https://huggingface.co/randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama)** (`v1.0` MIT) — `3.00 bpw` EXL3 checkpoint with 8-bit `lm_head`, shared experts, and dense layers, unlocked at full speed via our `k2=16` `.lanes` patches (`0180+0181+0191`)
- **Custom ArcFlash engineering (`0166..0173`, `0180..0181`, `0190..0196`, `0201..0202`):** `4.0M` `KV_SPLIT=1` native CUDA prefill + `L20` history reuse + local `KV_MIRROR` prefill, BeastLlama 8-bit `k2=16` `.lanes`, native `cache_salt` & `TP=1..4` `prompt_logprobs`, `mmap(MAP_POPULATE)` + `cuMemHostRegister_v2`, TP=2 column-parallel `engram.wkv`, `PREFILL_DECODE_ROWS`, `DRAFT_ATTN_SPLIT_ROWS`, unified `1024`-row FP8 floor, `x3gm_fp8 v2` L2 weight prefetch (`0201`), and `rewind_min` session-mark guard (`0202`).

Full Apache-2.0 attribution, license texts, and patch-by-patch history live in [`CREDITS.md`](CREDITS.md), [`NOTICE`](NOTICE), [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton), [`PATCHES.md`](PATCHES.md), and [`TODO.md`](TODO.md).

---

## Design Philosophy & Built-In Presets (`turbo` / `quality` / `balanced` / `strict`)

All four presets share the same strictly non-lossy serving core:

- **Zero 4-bit KV & zero Coal4/Coal6 approximations:** Pure **`4,194,304`-token FP8 MLA KV pool** (`KV_SPLIT=1` + `KV_SPLIT_COMPACT=1`, up to `1M` per request or `524K/slot` equal split across `8` live slots, plus `KV_MIRROR=16384`) — `4.0×` the capacity of `1.05M` 4-bit KV builds while keeping full FP8 KV precision.
- **Full `2.92–3.00 bpw` EXL3 weights:** Choose **BeastLlama `3.00 bpw`** (8-bit `lm_head`, shared experts, and dense layers → **`ΔNLL +0.0033` short / `+0.0042` 32K**, ~`4×` closer to the native FP8 anchor, **`58.8 tok/s` prose**, **`905K tok/s` warm `256K` replay**, **`41.9 s` warm boot**) or **Mia `2.92 bpw`** (stock `1214` or `DERISKED=1` + `ENGRAM_X8=1` → **`5,903 tok/s`** cold prefill, **`89.8 tok/s` code**, **`166.6 tok/s` `C=8`**).
- **Maxed SparkModelBench v2 Fidelity (`20.0 / 20.0` across all 4 tested runs):** `24 / 24` 2-hop needles (`16K–128K`) and `0` non-finite tokens across `54,957` scored tokens.
- **Clean, batch-invariant `v1.1.0` defaults:** Patches `0197` + `0201` add bit-exact `cp.async.bulk.prefetch.L2.global` weight prefetch across both `<1024`-row (`x3gm v3`) and `>=1024`-row (`x3gm_fp8 v2`) prefill experts; `0199` + `0200` add multi-threaded `O_DIRECT` prepared reads & parallel mark validation (`-60%` warm boot: **`102 s → 41.9 s`** on BeastLlama); `0198` adds opt-in bit-exact 8-bit `engram.wkv` (`ENGRAM_X8=1` for Mia `2.92 bpw`); `0196` unifies all 4 prefill FP8/TC thresholds at `>= 1024` rows; `0194` wires `PREFILL_DECODE_ROWS=4096` (`PREFILL_SHARE=0.92`); `0193` + `0202` preserve `99.9%+` warm prefix replay (`0.29 s` at `256K`) while guarding short multi-turn conversations; and `ROUTER_SK=0` / `CUDA_FUSE_DEC=1` / `X3LD_EPI=0` / `MHC_PF_FP8_COMM=0` deliver `100%` batch-invariant `C8-vs-C1` parity.

### Built-In Presets (`./scripts/switch.sh <profile>`)

Switch profiles cleanly in one command with `./scripts/switch.sh <turbo|quality|balanced|strict>` (zero image rebuild; clears stale overrides in `scripts/local.sh`):

| Profile | Routing / Prefill | Live SMB `9705e4d` (Total / Srv) | Best For |
|---|---|---:|---|
| **`turbo`** *(default)* | `top-p 0.85` · FP8 PF (`>=1024`) | **`75.59` / `52.39`** *(Mia)* · **`74.41` / `51.21`** *(BeastL)* | Everyday speed & `#1` Serving Subtotal |
| **`quality`** | **Unpruned 6/6** · FP8 PF (`>=1024`) | **`75.28` / `52.28`** *(Mia)* · **`73.35` / `50.15`** *(BeastL)* | Exact 6/6 routing, `#1` ReceiptBench (`86.90`) |
| **`balanced`** | `top-p 0.90` · FP8 PF (`>=1024`) | *middle ground* | Light pruning (`top-p 0.90`) |
| **`strict`** | **Unpruned 6/6** · **Pure FP16/BF16 PF** | *zero-FP8 prefill* | Strict BF16/FP16 prefill parity |

![Prompt Fidelity Delta NLL](images/fidelity_delta_nll.png)

> **Full precision disclosure:**
> - **`EXPERT_TOPP=0.85`** (`PROFILE=turbo`, inherited from Mia/jayleaton) prunes low-mass routed experts during decode for `+5–9%` throughput; **`PROFILE=quality`** disables it completely (`EXPERT_TOPP=""`, full 6/6 routed experts) and **still beats `PLI Labs 1214` (`75.28` vs `74.92`) and holds `#2` overall Serving Subtotal (`52.28/75`) on Mia `2.92 bpw`**, while on **BeastLlama `3.00 bpw`** it **beats `BeastLlama c66a` on total score (`73.35` vs `73.17`) and every serving pillar (`50.15` vs `49.27`)** and takes **`#1 OVERALL` on ReceiptBench `v0.8` (`86.90` / `86.28`)**.
> - **`PF_DENSE_FP8=1` + `GM_FP8=1` + `RG_TC=1`** apply E4M3/BF16 Tensor Cores only to `>= 1024`-row prefill chunks (patch `0196`; all decode and short batches `< 1024` rows stay full EXL3/FP16). Set **`PROFILE=strict`** (`PF_DENSE_FP8=0`, `GM_FP8=0`) for pure FP16/BF16 prefill with zero rebuild.

---

## Official SparkModelBench v2 / SparkIndex 2.3 Results (`TP=2 · 256 GB`)

All four full, unedited 7-lane runs pass `15/15` decode gates, `24/24` 2-hop needles, `20.0/20.0` Fidelity (`0` non-finite tokens), `cold_cache_verified: true`, and unlocked GB10 clocks (`gpu_clock_capped: false`). **Projected leaderboard placements below are scored locally via official `leaderboard/build.py` from `SHA256SUMS`-verified receipts and are pending official submission.** Across every chart, **solid bars/lines** denote unpruned `6/6` routing with pure FP8 KV, while **hatched (`///`) bars / dashed lines** denote reduced-quality quants, 4-bit/NVFP4 KV, Coal6, or top-p pruned routing.

### 1. Projected SparkIndex 2.3 Standings (Live `9705e4d` — Pending Submission)
![Projected SparkIndex 2.3 Standings](images/sparkindex_standings.png)

### 2. Staggered C4 (`4 × 16K + 400 tok`, 1s Stagger)
![Staggered C4](images/staggered_c4.png)

### 3. Cold Prefill Throughput (`8K → 256K`)
![Cold Prefill Throughput](images/cold_prefill.png)

### 4. Shared MLA KV Pool Capacity (`4.19M` Pure FP8 KV)
![Shared MLA KV Pool Capacity](images/kv_capacity.png)

### 5. Single-Stream Decode (`Prose / Code / Structured JSON`)
![Single-Stream Decode](images/decode_single_stream.png)

### 6. Multi-Stream Concurrency Scaling (`C=1 → C=8`)
![Multi-Stream Concurrency Scaling](images/concurrency_scaling.png)

### 7. Warm Prefix Cache Replay (`8K → 256K`)
![Warm Prefix Cache Replay](images/warm_prefix_replay.png)

### 8. Serving Pillar Dominance (`#1` & `#2` Serving Subtotal)
![Serving Pillar Dominance](images/serving_pillars.png)

---

### All `TP=2 · 256 GB` DeepSeek-V4.1-Flash Standings (Official `leaderboard/build.py` @ `9705e4d`)

Scores below are from running all 4 `v1.1.0` (`0001..0202`) configurations alongside all 8 live public `TP=2 · 256 GB` peers in a single `leaderboard/build.py` pass against SparkModelBench commit `9705e4d` (note: Flare's `12/12` quality scores include Protocol-4 manual regrades from raw `10/12`; **on the 75-point Serving Subtotal, ArcFlash Mia `turbo` (`52.39`) and unpruned `6/6` Mia `quality` (`52.28`) rank `#1` and `#2` overall**):

| Rank | Build / Config | Precision / KV / Pool | Total | Srv /75 | Qual | Fidel | C4 | PF | Dec | Conc | 128K PF | C=8 Agg | C4 Wall |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `#1` | Flare v0.7.5+ (TrellisMX v5 DUO) | *Reduced* `2.35 bpw` QAD · NVFP4 KV | 76.82 | 51.92 | 24.9 *(P4 10→12)* | 20.0 | 13.2 | 9.1 | 5.9 | 3.8 | 7,298 | 160.1 | 25.75 s |
| `#2` | Flare main (TrellisMX v7 QAD) | *Reduced* `2.65 bpw` QAD · NVFP4 KV | 76.74 | 52.04 | 24.7 *(P4 10→12)* | 20.0 | 13.0 | 9.2 | 6.0 | 3.8 | 7,456 | 158.0 | 26.45 s |
| **`#3`** | **`ArcFlash-DSV41-1214-4M-2x-Spark`** *(`v1.1.0` · Mia `2.92bpw` · `turbo`)* | Full `2.92 bpw` · **FP8 KV · `4.0M`** *(top-p `0.85`)* | **75.59** | **52.39 `#1`** | **23.2** *(11/12)* | **20.0** | **12.5** | **8.2** | **7.5** | **4.2** | **5,830** | **166.6** | **28.51 s** |
| **`#4`** | **`ArcFlash-DSV41-1214-4M-2x-Spark`** *(`v1.1.0` · Mia `2.92bpw` · `quality` 6/6)* | Full `2.92 bpw` · **FP8 KV · `4.0M`** *(unpruned 6/6)* | **75.28** | **52.28 `#2`** | **23.0** *(11/12)* | **20.0** | **12.4** | **8.5** | **7.4** | **4.0** | **5,842** | **161.9** | **28.70 s** |
| `#5` | PLI Labs 1214 (Mia `v1.6.1`) | Full `2.92 bpw` · FP8 KV *(top-p `0.85`)* | 74.92 | 51.82 | 23.1 *(11/12)* | 19.8 | 11.7 | 8.0 | 7.9 | 4.3 | 4,987 | 173.0 | 32.29 s |
| **`#6`** | **`ArcFlash-DSV41-1214-4M-2x-Spark`** *(`v1.1.0` · BeastL `3.00bpw` · `turbo`)* | Full `3.00 bpw` 8b · **FP8 KV · `4.0M`** *(top-p `0.85`)* | **74.41** | **51.21** | **23.2** *(11/12)* | **20.0** | **12.1** | **8.2** | **7.1** | **3.8** | **5,122** | **157.0** | **30.39 s** |
| **`#7`** | **`ArcFlash-DSV41-1214-4M-2x-Spark`** *(`v1.1.0` · BeastL `3.00bpw` · `quality` 6/6)* | Full `3.00 bpw` 8b · **FP8 KV · `4.0M`** *(unpruned 6/6)* | **73.35** | **50.15** | **23.2** *(11/12)* | **20.0** | **11.9** | **8.0** | **6.8** | **3.5** | **5,120** | **141.7** | **31.37 s** |
| `#8` | BeastLlama c66a (TensorFold) | `2.96 bpw` · *Reduced* 4-bit KV · `1.05M` | 73.17 | 49.27 | 23.9 *(12/12 xhigh)* | 20.0 | 11.4 | 7.8 | 6.7 | 3.4 | 4,335 | 138.2 | 33.93 s |
| `#9` | RAD v0.90.0 | `3.0 bpw` · *Lossy* Coal6 · FP16 KV | 71.20 | 48.20 | 23.0 *(11/12)* | 19.5 | 9.3 | 6.9 | 7.3 | 5.3 | 2,000 | 212.8 | 56.58 s |
| `#10` | BeastLlama Phase 17 T5 | *Reduced* `2.16 bpw` · 3b Attn · Coal4 | 63.54 | 43.74 | 19.8 *(10/12)* | 15.1 | 8.3 | 4.9 | 11.6 | 4.0 | 2,354 | 161.9 | 51.47 s |
| `#11` | MiaAI-Lab v1.4 *(upstream ref)* | `2.92 bpw` · FP8 KV · `1.5M` | 57.45 | 36.45 | 21.0 *(10/12)* | 15.6 | 8.6 | 2.2 | 7.0 | 3.0 | *unverif.* | 111.0 | 44.43 s |
| `#12` | spark-ds41f-1214 (Native) | Native FP8+MXFP4 · `262K` | 55.35 | 35.05 | 20.3 *(11/12)* | 20.0 | 5.6 | 5.9 | 2.7 | 0.8 | 3,996 | 29.0 | 97.07 s |

### Head-to-Head: BeastLlama `3.00 bpw` vs. Mia `2.92 bpw` on `ArcFlash` (`v1.1.0`)

| Metric | **BeastLlama `3.00 bpw` `turbo`** | **BeastLlama `3.00 bpw` `quality` (6/6)** | **Mia `2.92 bpw` `turbo`** (`ENGRAM_X8=1`) | **Mia `2.92 bpw` `quality` (6/6)** (`ENGRAM_X8=1`) |
|---|---:|---:|---:|---:|
| **Prompt Fidelity ΔNLL (Short / 32K)** | **`+0.0033` / `+0.0042`** *(4× tighter!)* | **`+0.0033` / `+0.0042`** *(4× tighter!)* | `+0.0131` / `+0.0062` | `+0.0131` / `+0.0062` |
| **2-Hop Needles (`16K–128K`)** | **`24 / 24`** | **`24 / 24`** | **`24 / 24`** | **`24 / 24`** |
| **C=1 Decode (Prose / Code / Struct)** | **`58.8`** / **`81.6`** / **`113.5`** | **`57.0`** / **`78.2`** / **`104.8`** | `55.6` / **`89.8`** / **`124.6`** | **`61.4`** / `83.1` / `116.1` |
| **Cold Prefill (`64K / 128K / 256K`)** | `5,134` / `5,122` / `5,066` | `5,084` / `5,120` / `5,052` | `5,800` / `5,830` / `5,744` | **`5,903`** / **`5,842`** / `5,700` |
| **Warm Replay (`256K` TTFT / Rate)** | `0.29 s` (`898K tok/s`) | **`0.29 s` (`905K tok/s`)** | `0.30 s` (`871K tok/s`) | `0.31 s` (`855K tok/s`) |
| **Staggered C4 (Wall / Max Gap)** | `30.39 s` / `1.21 s` (`3.0/3.0`) | `31.37 s` / `1.23 s` (`3.0/3.0`) | **`28.51 s`** / `1.45 s` (`3.0/3.0`) | `28.70 s` / **`1.10 s`** (`3.0/3.0`) |
| **Concurrency (`C=8` Aggregate)** | `157.0 tok/s` | `141.7 tok/s` | **`166.6 tok/s`** | `161.9 tok/s` |
| **Warm Restart Load Time (`0199`+`0200`)** | **`41.2 s`** (`-60%`) | **`41.9 s`** (`-60%`) | `78 s` | `78 s` |

---

## Official ReceiptBench `0.4.0` / ReceiptIndex `v0.8` Results (`spark-2x`)

Running the exact same `v1.1.0` (`0001..0202`) image on **BeastLlama `3.00 bpw`** with **unpruned `6/6` exact routing (`--routing-exact`)** and **pure FP8 MLA KV** (zero 4-bit KV!) projects **`#1 OVERALL` on both the Shared Board and Full `bundle/2` (pending official submission)**, beating the current `#1` (`c66a` 4-bit KV) on **all 4 pillars**:

![Projected ReceiptBench v0.8 Standings](images/receiptbench_standings.png)

![ReceiptBench v0.8 Pillar Lead vs c66a](images/receiptbench_pillars.png)

| Board / Pillar | **`ArcFlash-DSV41-1214-4M-2x-Spark`** *(`v1.1.0` · BeastLlama `3.00bpw` · UNPRUNED `6/6` · Pure FP8 KV)* | Prior `#1` (`c66a` · 4-bit KV) | Margin |
|---|---:|---:|---:|
| **Shared Board (`ReceiptIndex v0.8`)** | **`#1` `86.28`** | `86.09` | **`+0.19`** |
| **Full `bundle/2` (`ReceiptIndex v0.8`)** | **`#1` `86.90`** | `85.61` | **`+1.29`** |
| **Quality & Safety** | **`62.76`** (`think 94` `101/109`, `no_think 93` `98/109`) | `62.45` | **`+0.31`** |
| **Smoothness & Tail** | **`10.26`** (`C1 p99 47.7 ms` `2.00/2.00`, `stagger gap 215.3 ms` `3.00/3.00`, `C4 wall 23.45 s`, `TTFT p95 1,598 ms`) | `9.43` | **`+0.83`** |
| **Speed** | **`6.51`** (`c1d 56.2`, `c1a 42.2`, `c4 102.36`, `c8 125.92`, `timing 1.46`) | `6.45` | **`+0.06`** |
| **Long Context** | **`7.37`** (`4,109.4` cold `32K`, `3.00/3.00` warm replay `99.90%`, `2.00/2.00` `1,048,527` verified ctx) | `7.27` | **`+0.10`** |

- **Verification gates:** **`46/46 PASS`**, `level: valid`, `Signed model lineage: Detected · deepseek-ai/DeepSeek-V4.1-Flash-1214`, **`batch_parity`: `100.00% PASS` (`277/277`, `kl = 0.0`)**, **`vision`: `3/3 VERIFIED`**.
- **Low-tail-latency profile overrides (`scripts/local.sh`, zero image rebuild):** Set `PROFILE=quality`, `KV_SPLIT=0`, `POOL_TOKENS=1572864` (pure FP8 replicated KV), `PREFILL_DECODE_ROWS=256`, `PREFILL_SHARE=0.50` (keeping `GM_AHEAD=1`, `GM_FP8_AHEAD=1`, `CUDA_FUSE_DEC=1`, `ROUTER_SK=0`, `X3LD_EPI=0`, `MHC_PF_FP8_COMM=0`, `SESSION_MARKS=1` with `0202` `n >= 4096` guard).

---

## Verified `4.0M` Pure FP8 KV + `PF_8K` + Simultaneous Active GPU Vision Stress Proof

A `4,194,304`-token pure FP8 MLA KV pool (`KV_SPLIT=1`) with `PF_8K=1` (`8064`-row prefill) and on-demand worker GPU vision runs tightly on dedicated `2× 128 GB` DGX Sparks — so `v1.1.0` bakes in empirically stress-tested memory guardrails (`PF_WS_FLOOR_GIB=3.2`, `GRAPHS_MAX=24`, `SESSION_RAM_MIB=64`, `MEMGUARD_GIB=1.25`, `MEMGUARD_HARD_GIB=0.75`) verified on live hardware (`BeastLlama 3.00 bpw` unpruned `6/6` `quality`) with **zero `POOL_TOKENS` reduction and zero decode/prefill regression**:

| Live Stress Test (`4.0M` Pure FP8 KV · `PF_8K=1`) | Load / Race Condition | Result | Min `MemAvailable` (Rank 0 / Rank 1) |
|---|---|---|---|
| **Baseline Speed Check** | `64K` cold prefill + `C=1` decode (`GRAPHS_MAX=24`) | **`4,530.2 tok/s` PF** (`0` fallbacks) · **`51.6 tok/s`** decode | `8.8 GiB / 8.7 GiB` idle |
| **Worst-Case `1M` + Mid-Flight Vision Race** | `1,004,564`-tok prompt on `PF_8K` + forced GPU Vision wakeup at `t+15s` | **PASS** (`2/2` passkeys + `1/1` Vision `19.5 s` accurate; auto-stepped to `2K` while Vision warm, auto-returned to `PF_8K` on unload) | **`3.34 GiB / 2.22 GiB`** |
| **Full `4.0M` Pool Saturation + `2×` Vision** | `4 × ~987K = 3,946,976` simultaneous live KV tokens (**`94.1%` of `4.0M`**) + `2×` mid-flight Vision wakeups | **PASS** (`4/4` passkeys + `2/2` Vision `23.2 s` / `14.1 s`; **`3,826.2 tok/s`** aggregate over `17m 12s`; **`0` memguard dips, `0` restarts, `0` CUDA/RoCE errors**) | **`2.68 GiB / 2.62 GiB`** |

> **Dedicated-Spark tip:** After running local `docker build` / BuildKit builds on rank 0 (`./scripts/prepare.sh`), restart `docker` once while stopped (`sudo systemctl restart docker`) so `dockerd` releases `~800 MiB` of BuildKit RSS before serving `4.0M` + Vision.

---

## What Makes `v1.1.0` Fast (`0166..0202` + Ops Engineering)

Layered cleanly onto `jayleaton`'s `PF_8K` stack (`0001..0147`, `64,575` lines) and MiaAI-Lab's overlay (`0148..0165`, `0182..0189`, `0197..0200`). Full inventory in [`PATCHES.md`](PATCHES.md) and open backlog in [`TODO.md`](TODO.md):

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
| **`0197` + `0201` (L2 Weight Prefetch)** | `ProprietaryLegal`, `wojo` | Bit-exact `cp.async.bulk.prefetch.L2.global` weight prefetch in BOTH `x3gm v3` (`<1024` rows, `GM_AHEAD=1`, Mia PR `#324`) and `x3gm_fp8 v2` (`>=1024` rows, `GM_FP8_AHEAD=1`, `wojo`) across both weight sets. |
| **`0198` (`ENGRAM_X8` 8-Bit `engram.wkv`)** | `ProprietaryLegal` | Opt-in bit-exact 8-bit E4M3 `engram.wkv` for 2..16-row decode (`ENGRAM_X8=1` for Mia `2.92 bpw` ONLY: `+3.4–4.3 tok/s` decode, `166.6` `C=8`, `0.0000` fidelity drift; default `0` for BeastLlama). |
| **`0199` + `0200` (Parallel `O_DIRECT` Boot)** | `ProprietaryLegal` | Multi-threaded `8 MiB` `O_DIRECT` prepared-weight reads (`PREPARED_READERS=4`) & parallel codebook mark checks (`ADMIT_READERS=16`) — cuts warm restart time **`102 s → 41.9 s` (`-60%`)** on BeastLlama. |
| **`0202` (Short-Prompt Mark Guard)** | `wojo` | Require `n >= rewind_min` (`4096`) before saving extra mid-prompt system marks in `kv/marks.zig`, avoiding mid-turn splits on short multi-turn chats while keeping `99.9%+` warm replay (`905K tok/s` @ `256K`). |
| **`prepare.sh` Direct CX7 Sync + BuildKit** | `wojo` | Unencrypted direct `10.0.0.x` 200GbE tar-stream sync for Docker images & prepared caches (`UNENCRYPTED_FABRIC_SYNC=1`) + `DOCKER_BUILDKIT=1`. |

---

## Quick Start

### Prerequisites
- **2× NVIDIA DGX Spark (GB10)** (`128 GB` unified memory each) linked via **200 GbE ConnectX-7 RoCE v2** (`MTU 9000`, passwordless SSH from rank 0 to rank 1).
- **Linux with Bash 5+**, NVIDIA Container Toolkit (`docker run --gpus all`), `python3`, `git`, `rsync`, and Hugging Face CLI (`hf`).
- **Disk space:** `~500 GiB+` free on rank 0 (`~200 GiB` EXL3 checkpoint + `~203 GiB` temporary Engram download + `~95 GiB` packed Engram + `~101 GiB` prepared slab + Docker image) and `~400 GiB+` free on rank 1.
- **Recommended:** [`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic) (`v0.1.9+`) on both nodes to lend `~2 GiB` of display carveout to the `4.0M` KV pool (`SPARK_ATTIC=auto` enables it automatically).
- **Network security:** `start.sh` binds `0.0.0.0:8888` with authentication disabled by default. Run only on a trusted LAN, or set `API_KEY=1` in `scripts/local.sh`.

### 1. Clone and configure `scripts/local.sh`
```bash
git clone https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark.git
cd ArcFlash-DSV41-1214-4M-2x-Spark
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
Builds the `sm_121` TensorFold Docker image (`0001..0202`), syncs image & weights over direct `10.0.0.x` fabric (`UNENCRYPTED_FABRIC_SYNC=1`), fetches & packs rank-0/rank-1 Engram tables, and compiles Triton AOT assets (`aot-needs.stamp` cached).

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
- Fast warm restart (**`~42 s` load** on BeastLlama via `0199`+`0200`):
  ```bash
  PREPARE=0 ./start.sh restart --top-p 0.95
  ```

---

## Tuning Guide: `v1.1.0` Defaults, Host Low-Latency Tuning & Coding Agents

### 1. `v1.1.0` Serving Defaults (`scripts/config.sh`)
- **KV & Memory (Verified `4.0M` + Vision Safe):** `POOL_TOKENS=4194304` (`4.0M` pure FP8 MLA KV), `CONTEXT=1048576`, `PARALLEL=8`, `KV_SPLIT=1`, `KV_SPLIT_COMPACT=1`, `KV_MIRROR=16384`, `PF_KEEP_WS=0`, `PF_WS_FLOOR_GIB=3.2`, `GRAPHS_MAX=24`, `SESSION_RAM_MIB=64`, `MEMGUARD_GIB=1.25`, `MEMGUARD_HARD_GIB=0.75`, `STREAM_LAZY=1`, `0179` ATS `embed_mmap`, `0192` TP=2 `engram.wkv`, `PREPARED_READERS=4` (`0199`), `ADMIT_READERS=16` (`0200`), `SESSION_MARKS=1` (`0193`+`0202`), `SESSION_SKIP_COVERED=1`, `SESSION_DELTA=1`.
- **Prefill / Decode Scheduler & Clean Arithmetic:** `PF_8K=1` (`8064`), `PREFILL_DECODE_ROWS=4096` (`0194`), `PREFILL_CONCURRENT=6`, `PREFILL_SHARE=0.92`, `PF_OVERLAP=0`, `PF_DENSE_FP8=1` + `GM_FP8=1` + `RG_TC=1` (`>= 1024` rows via `0196`), `GM_AHEAD=1` (`0197`), `GM_FP8_AHEAD=1` (`0201`), `ENGRAM_X8=0` (`0198`; set `=1` for Mia `2.92 bpw`), `MHC_PF_FP8_COMM=0`, `ROUTER_SK=0`, `CUDA_FUSE_DEC=1`, `X3LD_EPI=0`, `LIN2_CLUSTER=1`, `DENSE3_MINB4=1`, `ROUND_GRAPH=split,gate`, `BRANCHES=1`, `DRAFT_ATTN_SPLIT_ROWS=5` (`0195`), `DRAFT_TEMP_SCALE=0.7`.
- **Sampling & Thinking Guardrails:** Launch with `--top-p 0.95` (GPU nucleus fast path `TF_DSV41_NUCLEUS=64`); `REASONING_EFFORT=high`, `THINKING_BUDGET_LOW=0` & `THINKING_BUDGET_MEDIUM=0` (uncapped; set explicit token budgets in `scripts/local.sh` if desired), `LOOP_GUARD=1`, `TOOL_THINK_CLOSE=1`, `THINKING_RESERVE=0`.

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
          "name": "DeepSeek-V4.1-Flash-1214 (2x DGX Spark · ArcFlash v1.1.0)",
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
- `zig/Dockerfile`, `zig/pfdense-table.json`, `zig/patches-upstream/0001..0202` — reproducible Docker build applying all 202 patches onto `ashhart/TensorFold @ 1ce28b9630b8`
- `tools/vision/vision_proxy.py`, `tools/vision/vision_encoder.py` — on-demand worker vision TCP proxy & encoder
- `tools/bench.py`, `tools/validate.py`, `tools/exact.py`, `tools/concurrent_check.py` — verification and benchmarking tools
- `images/` — 11 single-graph, 2×-retina publication charts (SparkModelBench v2 & ReceiptBench `v0.8`, consistent solid-vs-hatched quality convention)
- `PATCHES.md`, `TODO.md`, `CREDITS.md`, `NOTICE`, `licenses/NOTICE.jayleaton`, `LICENSE` — full patch inventory, open backlog, and Apache-2.0 attribution
