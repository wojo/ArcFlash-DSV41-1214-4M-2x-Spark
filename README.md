# `ArcFlash-DSV41-1214-4M-2x-Spark` (`v1.2.0`)

[![Follow @rwojo on X](https://img.shields.io/badge/Follow_%40rwojo_on_X-000000?style=for-the-badge&logo=x&logoColor=white)](https://x.com/rwojo) [![GitHub @wojo](https://img.shields.io/badge/GitHub-%40wojo-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/wojo)

> [!TIP]
> **Hello, human (and your AI agent)! 👋**
>
> If ArcFlash helps you get more out of your Sparks, I'd appreciate a ⭐ **star on this repo**. Follow [@rwojo on X](https://x.com/rwojo) or [@wojo on GitHub](https://github.com/wojo) for benchmarks, CUDA kernel experiments, and new releases.
>
> **Installing ArcFlash with an AI agent?** Point it at [AGENTS.md](AGENTS.md). The guide covers setup and verification on both Sparks, from choosing a model and preset to testing the first reply. It also explains when to stop and ask you.
>
> **Agents, start there.** Your human will thank you.

**ArcFlash v1.2.0 · `#1 OVERALL` SparkModelBench v2 (`77.85` Sprint / `77.02` Everyday `4.0M`) · `#1 OVERALL` ReceiptBench `v0.8` (`87.13` Full / `86.49` Shared at Full `4.0M` Unpruned `6/6`) · DeepSeek-V4.1-Flash-1214 EXL3 on 2x DGX Spark / GB10 · Pure `4.0M` FP8 MLA KV + Simultaneous GPU Vision · `220` Clean Patches**

> ### Our Goal & Quality-First Ethos
> **Push 2x NVIDIA DGX Spark (GB10) running DeepSeek-V4.1-Flash-1214 to `#1` overall on BOTH community leaderboards while staying honest about every precision trade-off: pure FP8 MLA KV (zero 4-bit/NVFP4 KV), zero Coal4/Coal6 shortcuts, full unpruned `6/6` exact-routing presets, simultaneous active GPU vision, `1M` native context, and `100%` batch-invariant arithmetic across `BeastLlama 3.00 bpw`, `Plus-Ten 2.8 bpw`, and `Mia 2.92 bpw` on a single unified Docker image.**
>
> **Visual honesty across every chart:** Every graph in this repo distinguishes **SOLID bars/lines** (**Unpruned `6/6` routing + Pure FP8 KV, zero compromises**) from **HATCHED (`///`) bars / dashed lines** (**Top-P `0.85` pruned routing, reduced 4-bit/NVFP4 KV, Coal6, or sub-2.8bpw QAD**), so you can tell at a glance where speed comes from kernels vs quality cuts.
>
> **Verified Official `v1.2.0` Results (`0001..0220`, image `ceec6a3fe710`):**
> - **SparkModelBench v2 (`TP=2 · 256 GB`, Protocol 4 `818ce278`):**
>   - **`#1 OVERALL` (`77.85`, `+0.68` over prior `#1` PLI Labs `77.17`) · `Plus-Ten 2.8bpw` `sprint` (`1.85M` FP8 KV):** `12/12` quality tasks, `20.0/20.0` fidelity (`1.30574` short NLL, cleaner than `Mia 2.92bpw` `1.30857`), `97.8` code / `137.3` structured / `180.3` C=8, **`6/6` capabilities + `3/3` reasoning supplement**!
>   - **`#1` Everyday `4.0M` (`77.02`, `#3` overall) · `Plus-Ten 2.8bpw` `turbo` (`4.0M` `KV_SPLIT=1` + `SESSION_DISK=1`, `sparkgov balanced`):** **`103.4` tok/s code (peak `112.5`)**, **`136.7` structured**, **`183.0` C=8**, `26.68s` C4, `20.0/20.0` fidelity, **`6/6` capabilities + `3/3` supplement** (beats PLI Labs' `1.5M` RAM-only build in both Decode `8.0` vs `7.9` and C=8 `183.0` vs `179.5` while serving `4.0M` FP8 KV + disk sessions!).
>   - **`#1` Fidelity (`1.29885` short NLL) · `BeastLlama 3.00bpw` `quality 6/6` (`74.19`, UNPRUNED `6/6` + `4.0M` FP8 KV + `SESSION_DISK=1`):** **`12/12` tasks (`16.0/16.0`)**, `30.93s` C4, `154.1` C=8, **`6/6` capabilities + `3/3` supplement**.
>   - *(`ArcFlash v1.1.0` `Mia 2.92bpw` `quality 6/6` `76.29` remains `#1` unpruned `6/6` solid build on the board.)*
> - **ReceiptBench `0.4.0` / ReceiptIndex `v0.8` (`spark-2x`, `run_id` `92c1da4f`):**
>   - **`#1 OVERALL` on BOTH boards at FULL `4.0M` pure FP8 KV (`KV_SPLIT=1`, unpruned `6/6` exact routing, `sparkgov balanced`):** **`87.13` Full `bundle/2` (`+1.52` over `#1` competitor `c66a` `85.61`, `+0.40` over live `v1.1.0` `86.73`)** and **`86.49` Shared Board (`+0.40` over `c66a` `86.09`)**!
>   - **`#1` Smoothness & Tail (`10.58` vs `c66a` `9.43`):** `46.9 ms` C1 p99 ITL, `1,273 ms` TTFT p95 (`-26%` vs `v1.1.0`), `239.2 ms` staggered `4x16K` max gap, **`58.81` tok/s C1 draftable (`+5.0%` vs `v1.1.0`)**, **`46/46 PASS`**, `level: valid`, **`100.00%` `batch_parity` (`kl = 0.0`)**, **`3/3` vision VERIFIED**, **`1,048,527` native context**.
> - **Verified `4.0M` Pure FP8 KV + `PF_8K` + Simultaneous Active GPU Vision:** Empirically stress-tested on dedicated 2x DGX Sparks up to **`3,946,976` simultaneous live KV tokens (`94.1%` of `4.0M`)** with mid-flight Vision wakeups (`4/4` needle recall + `2/2` Vision, **`3,826.2 tok/s`** aggregate, `0` memguard dips, `0` crashes).

### Standing on Giant Shoulders (Base Recipe & Full Upstream Credits)

This repository is derived directly from **[`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks)** (`v1.5.2`-`v1.6.1+` orchestration, `start.sh`/`stop.sh`/`scripts/`, vision sidecar, `2.92 bpw` EXL3 checkpoints, and community PRs including PR `#331`), combined with:

- **[`ashhart/TensorFold`](https://github.com/ashhart/TensorFold)** (`1ce28b9630b8`): Native Zig + CUDA inference engine, DSpark speculative drafting, MLA paged KV, RoCE v2 TP, Engram streaming, and upstream patches `0174`, `0175`, `0179`, `0211` (`ajbmachon` `k4Leave`).
- **[`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark)** (`5e5598003aba`, `0001..0147` + `zig/pfdense-table.json`): The `64,575`-line `PF_8K` CUDA/FP8 prefill & RoCE optimization stack (plus `Haki0x`, `unpopulist/TensorPop`, `kindlingai`, and `b12x`/RoCEnante; verbatim notice in [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton)).
- **[PLI Labs (`ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2`)](https://github.com/ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2)**: Upstream kernel and runtime optimizations adapted and extended across `0197..0200` and `0204..0219` (`DS_HEAD2`, `IX_WP_KERNEL`, `ATTN_WRITE`/`FEW`, `ROUTER_WIDE`/`ROUND`/`OWN`, `X3LD_EPI`, `SHORT_JOIN`, `SEARCH_FIRST`, `PLAN_DRAW`, `ENGRAM_CPU`, 4-bit `PF_DENSE_FP8`, `CALIB=measure`).
- **Three Supported High-Fidelity Checkpoints on One Image:**
  - **[`randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama`](https://huggingface.co/randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama)** (`v1.0` MIT, `3.00 bpw`, 8-bit `lm_head`/shared/dense, **`1.29885` short NLL**): Best accuracy and tool calling, unlocked at full speed via `k2=16` `.lanes` (`0180+0181+0191`) + `DS_HEAD2` `k2=16` (`0218`).
  - **[`Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw`](https://huggingface.co/Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw)** (`2.8 bpw`, **`1.30574` short NLL**, tighter than `2.92bpw` `1.30857`): Fastest overall throughput (`103.4` code / `183.0` C=8 on `4.0M`), unlocked via 4-bit `K2=8` `PF_DENSE_FP8` (`0215`).
  - **[`Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw`](https://huggingface.co/Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw)** (`2.92 bpw`, `1.30857` short NLL, stock & DERISKED).
- **Community PR contributors ported from MiaAI-Lab:** `ProprietaryLegal`, `hackenschere`, `lxman`, `npushkarev`, `olivierzach`, `alessio-ds`, `NguyenPhan2810`, `m4rcde`, `krunkosaurus`, `NiloLemos`, and `MiaAI-Lab`.

Full Apache-2.0 attribution, license texts, and patch-by-patch history live in [`CREDITS.md`](CREDITS.md), [`NOTICE`](NOTICE), [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton), [`PATCHES.md`](PATCHES.md), and [`CHANGELOG.md`](CHANGELOG.md).

---

## Design Philosophy & Built-In Presets (`turbo` / `quality` / `sprint` / `balanced` / `strict`)

All presets share the same pure-FP8-KV, zero-Coal4/Coal6 serving core (`220` stacked patches `0001..0220`):

- **Zero 4-bit KV & zero Coal4/Coal6 approximations:** Everyday `turbo` / `quality` presets serve a full **`4,194,304`-token pure FP8 MLA KV pool** (`KV_SPLIT=1` + `KV_SPLIT_COMPACT=1`, `1M` per request or `524K/slot` across `8` live slots, plus `KV_MIRROR=16384` and `SESSION_DISK=1`) with active on-demand GPU vision.
- **No quality below Mia `2.92 bpw` (`1.30857` short NLL):** All three supported checkpoints score **`20.0 / 20.0` Fidelity**, `24 / 24` 2-hop needles (`16K-128K`), and `0` non-finite tokens: **BeastLlama `3.00 bpw`** (`+0.0033` short / `+0.0042` 32K Delta-NLL, `#1` fidelity), **Plus-Ten `2.8 bpw`** (`+0.0102` short / `+0.0083` 32K, cleaner than Mia `2.92bpw`!), and **Mia `2.92 bpw`** (`+0.0131` short / `+0.0062` 32K).
- **Verified `v1.2.0` speedups (`0203..0220`):** `0218` `DS_HEAD2=1` (two-step draft head for both 4/6-bit and 8-bit `k2=16` heads) + `0219` `IX_WP_KERNEL=1` (bit-exact `sm_121` `attn.ix_wp`) + `COEF_LATE=1` + `MHC_PROJ_MIN_ROWS=2` cut draft passes by **`-16.3%`** (`4.06 -> 3.40 ms`) and 16-row verify by **`-8.8%`** (`71.7 -> 65.4 ms`), alongside `ATTN_WRITE`/`FEW` (`0205`/`0214`), `ROUTER_WIDE`/`ROUND`/`OWN` (`0206`/`0207`/`0213`), `X3LD_EPI` (`0210`), 4-bit `PF_DENSE_FP8` (`0215`), `SHORT_JOIN` (`0216`), `PLAN_DRAW` (`0204`), `ENGRAM_CPU=auto` (`0209`), and single-pass `replySpans` (`0220`).

### Built-In Presets (`./scripts/switch.sh <profile>`)

Switch profiles cleanly in one command with `./scripts/switch.sh <turbo|quality|sprint|balanced|strict>` (zero image rebuild):

| Profile | Routing / KV / Sessions | Verified `v1.2.0` SMB v2 Score | Best For |
|---|---|---:|---|
| **`turbo`** *(default)* | `top-p 0.85` · **`4.0M` FP8 KV + Disk** (`balanced` clocks) | **`77.02`** *(Plus-Ten · `103.4` code / `183.0` C=8 · `6/6` Caps)* | Everyday multi-agent coding + `4.0M` context + disk sessions |
| **`quality`** | **Unpruned 6/6** · **`4.0M` FP8 KV + Disk** (`balanced` clocks) | **`74.19`** *(BeastL · `12/12` · `#1` Fidelity · `6/6` Caps)* + **`#1` RB `87.13`** | Maximum accuracy, tool calling, zero expert pruning |
| **`sprint`** | `top-p 0.85` · `1.85M` FP8 KV (`KV_SPLIT=0`, RAM-only) | **`77.85` (`#1 OVERALL`!)** *(Plus-Ten · `12/12` · `6/6` Caps)* | Peak benchmark throughput (`C4 25.04s` at `8064/0.95`) |
| **`balanced`** | `top-p 0.90` · `4.0M` FP8 KV + Disk | *middle ground* | Light expert pruning (`top-p 0.90`) |
| **`strict`** | **Unpruned 6/6** · **Pure FP16/BF16 Prefill** | *zero-FP8 prefill* | Strict BF16/FP16 prefill parity |

![Prompt Fidelity Delta NLL](images/fidelity_delta_nll.png)

> **Full precision disclosure (why our charts hatch pruned / reduced builds):**
> - **`EXPERT_TOPP=0.85`** (`turbo` and `sprint`, shown **hatched `///`** in all charts) prunes low-mass routed experts during decode for `+8-14%` throughput while keeping pure FP8 KV and `20.0/20.0` prompt fidelity. **`PROFILE=quality`** (shown **solid**) disables pruning completely (`EXPERT_TOPP=""`, full `6/6` routed experts) and wins **`#1 OVERALL` on ReceiptBench `v0.8` (`87.13` Full / `86.49` Shared at `4.0M` pure FP8 KV)** and **`#1` Fidelity (`1.29885`)** on SparkModelBench.
> - **`PF_DENSE_FP8=1` + `GM_FP8=1` + `RG_TC=1`** apply E4M3/BF16 Tensor Cores only to `>= 1024`-row prefill chunks (all decode and `< 1024`-row batches stay 16-bit/EXL3). Set `PROFILE=strict` for pure FP16/BF16 prefill with zero rebuild.

---

## Official SparkModelBench v2 Results (`TP=2 · 256 GB`, Protocol 4 `818ce278`)

All three `v1.2.0` submissions pass `15/15` decode gates, `24/24` 2-hop needles, `20.0/20.0` Fidelity (`0` non-finite tokens), `cold_cache_verified: true`, unlocked GB10 clocks (`gpu_clock_capped: false`), **`6/6` capabilities (`capabilities.json`)**, and **`3/3` numeric reasoning budget probes (`capability_supplement.json`)** on the exact same un-restarted server.

### 1. SparkModelBench v2 Standings (`#1 OVERALL` `77.85` + `#1` `4.0M` `77.02`)
![SparkModelBench v2 Standings](images/sparkindex_standings.png)

### 2. Staggered C4 (`4 x 16K + 400 tok`, 1s Stagger)
![Staggered C4](images/staggered_c4.png)

### 3. Cold Prefill Throughput (`8K -> 256K`)
![Cold Prefill Throughput](images/cold_prefill.png)

### 4. Shared MLA KV Pool Capacity (`4.19M` Pure FP8 KV)
![Shared MLA KV Pool Capacity](images/kv_capacity.png)

### 5. Single-Stream Decode (`103.4` Code / `137.3` Structured)
![Single-Stream Decode](images/decode_single_stream.png)

### 6. Multi-Stream Concurrency Scaling (`183.0` tok/s at `C=8` on `4.0M`!)
![Multi-Stream Concurrency Scaling](images/concurrency_scaling.png)

### 7. Warm Prefix Cache Replay (`8K -> 256K`)
![Warm Prefix Cache Replay](images/warm_prefix_replay.png)

### 8. Serving Pillar Breakdown (`Decode 8.0` & `Conc 4.5` on Everyday `4.0M`)
![Serving Pillar Breakdown](images/serving_pillars.png)

---

### All `TP=2 · 256 GB` DeepSeek-V4.1-Flash Standings (Scored via `leaderboard/build.py @ ddf2841`)

| Rank | Build / Config | Precision / KV / Pool | Total | Qual | Fidel | C4 | PF | Dec | Conc | Code | C=8 Agg | C4 Wall |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **`#1`** | **`ArcFlash v1.2.0`** *(Plus-Ten `2.8bpw` · `sprint` `1.85M` · `6/6` Caps)* | `2.8 bpw` (`1.30574`) · **FP8 KV · `1.85M`** *(top-p `0.85`)* | **`77.85`** | **`24.9`** *(12/12)* | **`20.0`** | `12.2` | `8.4` | `7.9` | `4.4` | `97.8` | `180.3` | `29.25 s` |
| `#2` | PLI Labs `megaspeed-honeypot` | `2.8 bpw` (`1.31518`) · FP8 KV · `1.5M` *(top-p `0.85`, limited caps)* | `77.17` | `23.2` *(11/12)* | `19.8` | `13.3` | `8.4` | `7.9` | `4.5` | `98.4` | `179.5` | `25.14 s` |
| **`#3`** | **`ArcFlash v1.2.0`** *(Plus-Ten `2.8bpw` · `turbo` `4.0M` + Disk · `6/6` Caps)* | `2.8 bpw` (`1.30574`) · **FP8 KV · `4.0M`** *(top-p `0.85`, balanced)* | **`77.02`** | `23.3` *(11/12)* | **`20.0`** | `12.8` | `8.4` | **`8.0`** | **`4.5`** | **`103.4`** | **`183.0`** | `26.68 s` |
| `#4` | Flare TrellisMX `2.35bpw` DUO | *Reduced* `2.35 bpw` QAD · NVFP4 4-bit KV *(unverified)* | `76.44` | `24.8` *(12/12)* | `20.0` | `13.1` | `9.1` | `5.6` | `3.8` | `70.7` | `160.1` | `25.75 s` |
| `#5` | Flare TrellisMX `2.65bpw` | *Reduced* `2.65 bpw` QAD · NVFP4 4-bit KV *(unverified)* | `76.38` | `24.7` *(12/12)* | `20.0` | `12.9` | `9.2` | `5.8` | `3.8` | `73.7` | `158.0` | `26.45 s` |
| **`#6`** | **`ArcFlash v1.1.0`** *(Mia `2.92bpw` · `quality 6/6` · `4.0M`)* | Full `2.92 bpw` · **FP8 KV · `4.0M`** *(**SOLID unpruned 6/6**)* | **`76.29`** | `24.8` *(12/12)* | **`20.0`** | `12.4` | `8.4` | `6.6` | `4.1` | `81.1` | `163.5` | `28.64 s` |
| **`#8`** | **`ArcFlash v1.2.0`** *(BeastL `3.00bpw` · `quality 6/6` · `4.0M` + Disk · `6/6` Caps)* | Full `3.00 bpw` 8b (`1.29885`) · **FP8 KV · `4.0M`** *(**SOLID unpruned 6/6**)* | **`74.19`** | `24.2` *(12/12)* | **`20.0` (`#1`)** | `11.9` | `8.0` | `6.3` | `3.7` | `77.0` | `154.1` | `30.93 s` |
| `#10` | BeastLlama `c66a` (TensorFold) | `2.96 bpw` · *Reduced* 4-bit KV · `1.05M` *(unverified)* | `72.66` | `23.7` *(12/12)* | `20.0` | `11.4` | `7.8` | `6.4` | `3.4` | `72.7` | `138.2` | `33.93 s` |
| `#11` | RAD `v0.90.0` | `3.0 bpw` · *Lossy* Coal6 · `264K` ctx *(limited)* | `70.86` | `23.0` *(11/12)* | `19.5` | `9.2` | `6.9` | `7.0` | `5.3` | `88.5` | `212.8` | `56.58 s` |
| `#14` | `spark-ds41f-1214` (Reference) | Native FP8+MXFP4 · Unpruned · `256K` ctx | `55.16` | `20.3` *(11/12)* | `20.0` | `5.6` | `5.9` | `2.6` | `0.8` | `27.5` | `29.0` | `97.07 s` |

*(Note: `PROFILE=sprint` at `HEAD` defaults to `PREFILL_DECODE_ROWS=8064` / `PREFILL_SHARE=0.95`, which also scored `77.49` `#1` with `C4 = 25.04s` beating PLI Labs `25.14s` and `101.2` code decode.)*

---

## Official ReceiptBench `0.4.0` / ReceiptIndex `v0.8` Results (`spark-2x`)

Running the exact same **`ArcFlash v1.2.0` (`0001..0220`, `ceec6a3fe710`)** image on **BeastLlama `3.00 bpw`** with **UNPRUNED `6/6` exact routing (`--routing-exact`)** and **FULL `4.0M` pure FP8 MLA KV (`KV_SPLIT=1`, zero 4-bit KV)** takes **`#1 OVERALL` on BOTH ReceiptBench `v0.8` boards** (`run_id` `92c1da4f`):

![ReceiptBench v0.8 Standings](images/receiptbench_standings.png)

![ReceiptBench v0.8 Pillar Margin vs c66a](images/receiptbench_pillars.png)

| Board / Pillar | **`ArcFlash v1.2.0`** *(BeastLlama `3.00bpw` · UNPRUNED `6/6` · `4.0M` Pure FP8 KV)* | Prior Live `v1.1.0` (`f36d9c29`) | `#1` Competitor (`c66a` · 4-bit KV) | Margin vs `c66a` |
|---|---:|---:|---:|---:|
| **Full `bundle/2` (`ReceiptIndex v0.8`)** | **`#1` `87.13`** | `86.73` | `85.61` | **`+1.52`** |
| **Shared Board (`ReceiptIndex v0.8`)** | **`#1` `86.49`** | `86.09` | `86.09` | **`+0.40`** |
| **Quality & Safety** | **`62.76`** (`think 94` `101/109`, `no_think 93` `98/109`) | `62.76` | `62.45` | **`+0.31`** |
| **Smoothness & Tail** | **`10.58` (`#1`)** (`C1 p99 46.9 ms`, `TTFT p95 1,273 ms`, `4x16K gap 239 ms`) | `10.08` | `9.43` | **`+1.15`** |
| **Speed** | **`6.54`** (`C1 draft 58.81` `+5.0%`, `C1 adv 42.72`, `C4 102.02`, `C8 125.80`) | `6.49` | `6.45` | **`+0.09`** |
| **Long Context** | **`7.25`** (`3,642` cold `32K`, `300.6 ms` warm replay `99.91%`, `1,048,527` native ctx) | `7.41` | `7.27` | `-0.02` |

- **Verification gates:** **`46/46 PASS`**, `level: valid`, `Signed model lineage: Detected · deepseek-ai/DeepSeek-V4.1-Flash-1214`, **`batch_parity`: `100.00% PASS` (`kl = 0.0`)**, **`vision`: `3/3 VERIFIED`**, **`Fidelity NLL`: `1.642861`**.
- **Exact `v1.2.0` ReceiptBench overrides (zero rebuild, same `ceec6a3fe710` image):** `PROFILE=quality KV_SPLIT=1 POOL_TOKENS=4194304 SESSION_DISK=0 PREFILL_DECODE_ROWS=256 PREFILL_SHARE=0.50 ENDING_FIRST=1 BATCH_SHORT=2048 DS_HEAD2=1 PLAN_DRAW=1 ENGRAM_CPU=auto ENGRAM_SPIN_US=5000 SHORT_JOIN=1 X3LD_EPI=0 COEF_LATE=0 ATTN_WRITE=0 ATTN_WRITE_FEW=0 ROUTER_WIDE=0 ROUTER_ROUND=0 ROUTER_OWN=0 IX_WP_KERNEL=0 SEARCH_FIRST=0 ROCE_CPU=18 NCCL_MAX_NCHANNELS=8 SERVE_DIP_GIB=1.2` (preserves `v1.1.0`'s exact 1-ULP greedy tool-eval trajectory while adding `DS_HEAD2`, `PLAN_DRAW`, `ENGRAM_CPU`, `SHORT_JOIN`, `ENDING_FIRST`, and `replySpans` speed/smoothness gains).

---

## Verified `4.0M` Pure FP8 KV + `PF_8K` + Simultaneous Active GPU Vision Stress Proof

A `4,194,304`-token pure FP8 MLA KV pool (`KV_SPLIT=1`) with `PF_8K=1` (`8064`-row prefill) and on-demand worker GPU vision runs tightly on dedicated `2x 128 GB` DGX Sparks, so `v1.2.0` bakes in empirically tested memory guardrails (`PF_WS_FLOOR_GIB=3.2`, `GRAPHS_MAX=16`, `SERVE_DIP_GIB=1.2`, `SESSION_RAM_MIB=64`, `MEMGUARD_GIB=1.0`, `MEMGUARD_HARD_GIB=0.65`):

| Live Stress Test (`4.0M` Pure FP8 KV · `PF_8K=1`) | Load / Race Condition | Result | Min `MemAvailable` (Rank 0 / Rank 1) |
|---|---|---|---|
| **Worst-Case `1M` + Mid-Flight Vision Race** | `1,004,564`-tok prompt on `PF_8K` + forced GPU Vision wakeup at `t+15s` | **PASS** (`2/2` passkeys + `1/1` Vision `19.5 s` accurate; auto-stepped to `2K` while Vision warm, auto-returned to `PF_8K` on unload) | **`3.34 GiB / 2.22 GiB`** |
| **Full `4.0M` Pool Saturation + `2x` Vision** | `4 x ~987K = 3,946,976` simultaneous live KV tokens (**`94.1%` of `4.0M`**) + `2x` mid-flight Vision wakeups | **PASS** (`4/4` passkeys + `2/2` Vision `23.2 s` / `14.1 s`; **`3,826.2 tok/s`** aggregate over `17m 12s`; **`0` memguard dips, `0` restarts, `0` CUDA/RoCE errors**) | **`2.68 GiB / 2.62 GiB`** |

> **Dedicated-Spark tip:** After running local `docker build` / BuildKit builds on rank 0 (`./scripts/prepare.sh`), restart `docker` once while stopped (`sudo systemctl restart docker`) so `dockerd` releases `~800 MiB` of BuildKit RSS before serving `4.0M` + Vision.

---

## What's New in `v1.2.0` (`0203..0220`, `220` Stacked Patches Total)

Full patch-by-patch inventory (`0001..0220`) lives in [`PATCHES.md`](PATCHES.md):

| Patch | Author(s) | Role & Measured Effect |
|---|---|---|
| **`0203`** | `wojo` | Fixes `longpf` 20-arg fused-`wo_a` slice on 1M tail segments (`1,048,575 % 8064 = 255` rows) under `KV_SPLIT=1 + PF_8K=1`. |
| **`0204`** | PLI Labs *(ported by wojo)* | `TF_TP_PLAN_DRAW=1`: binds follower RDMA plan socket onto an awake CPU core, cutting TP round jitter. |
| **`0205` + `0214`** | PLI Labs *(ported & extended by wojo)* | `ATTN_WRITE=1` (`attn_wr.cuh`) & `ATTN_WRITE_FEW=1` (`attn_wh.cuh`, `1..4` rows) native `sm_121` CUDA decode attention + fused `ROT_FOLD` variants. |
| **`0206` + `0207` + `0213`** | PLI Labs *(ported by wojo)* | `ROUTER_WIDE=1`, `ROUTER_ROUND=1`, and vision-safe `ROUTER_OWN=1` (`splitText` plan fix). |
| **`0208` + `0209`** | PLI Labs *(ported by wojo)* | `SEARCH_FIRST=1` side-stream index-key search overlap + `ENGRAM_CPU=auto` (`ENGRAM_SPIN_US=5000`) worker core affinity. |
| **`0210`** | PLI Labs *(extended by wojo)* | `X3LD_EPI` `PD_GU=2 / GU_WIDE=1 / GU_FILL=4` read-ahead, wide tiles, and idle-CTA tail fill (extended with `K2=(2,16)` for BeastLlama). |
| **`0211` + `0212`** | PLI Labs, `ajbmachon` | Immediate `k4Leave` workspace release + `ENDING_FIRST` / `DEBT_BOUND` + `FATE_THREADS=1` + `CALIB=measure` / `CALIB_FILE`. |
| **`0215`** | PLI Labs *(ported by wojo)* | Extends `PF_DENSE_FP8=1` to 4-bit (`K2=8`) EXL3 dense weights (`Plus-Ten 2.8bpw`). |
| **`0216` + `0217`** | PLI Labs *(ported by wojo)* | `SHORT_JOIN=1` multi-segment short prompt join (compatible with `PF_8K` + `KV_SPLIT=1`) + stream-ordered workspace clears. |
| **`0218`** | PLI Labs *(extended by wojo)* | `DS_HEAD2=1`: 2-step DSpark output head supporting **both** 4/6-bit `.lanes` (`Plus-Ten`/`Mia`) and 8-bit `k2=16` (`BeastLlama`); cuts draft pass `-16.3%` (`4.06 -> 3.40 ms`). |
| **`0219`** | PLI Labs *(extended by wojo)* | `IX_WP_KERNEL=1`: native `sm_121` CUDA `attn.ix_wp` for `2..12`-row decode windows, verified bit-exact against cuBLASLt at boot. |
| **`0220`** | MiaAI-Lab PR `#331` *(ported by wojo)* | Single-pass `replySpans` opener scan in `prompt.zig` (`O(turns x len) -> O(len)`). |

---

## Quick Start

### Prerequisites
- **2x NVIDIA DGX Spark (GB10)** (`128 GB` unified memory each) linked via **200 GbE ConnectX-7 RoCE v2** (`MTU 9000`, passwordless SSH from rank 0 to rank 1).
- **Linux with Bash 5+**, NVIDIA Container Toolkit (`docker run --gpus all`), `python3`, `git`, `rsync`, and Hugging Face CLI (`hf`).
- **Recommended:** [`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic) (`v0.1.9+`) on both nodes (`SPARK_ATTIC=auto`) and `sparkgov --profile balanced --no-cpu`.
- **Network security:** `start.sh` binds `0.0.0.0:8888` with auth disabled by default. Run only on a trusted LAN, or set `API_KEY=1` in `scripts/local.sh`.

### 1. Clone and configure `scripts/local.sh`

If you're replacing a running setup, let requests finish and run `./stop.sh` with the existing settings before changing the worker or container names.

```bash
git clone https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark.git
cd ArcFlash-DSV41-1214-4M-2x-Spark
test -e scripts/local.sh || cp scripts/local.sh.example scripts/local.sh
$EDITOR scripts/local.sh   # set WORKER=user@<rank1-ip> and FABRIC_PEER=<rank1-roce-ip>
```

### 2. Download your preferred weight set (all 3 supported on the same image!)

Choose **one** checkpoint. For BeastLlama or Plus-Ten, set `MODEL_REPO` and `MODEL_DIR` in `scripts/local.sh` to match the download command. The default is Mia. Changing `PROFILE` alone keeps the same weights.

**Option A (Best Accuracy & Tool Calling): BeastLlama `v1.0` MIT (`3.00 bpw`, 8-bit head/shared/dense, `1.29885` NLL):**
```bash
hf download randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama \
  --local-dir "$HOME/models/hf/DeepSeek-V4.1-Flash-1214-BeastLlama"
```

**Option B (Fastest Overall Speed, Higher Fidelity than `2.92bpw`): Plus-Ten `2.8 bpw` (`1.30574` NLL):**
```bash
hf download Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw \
  --local-dir "$HOME/models/hf/DeepSeek-V4.1-Flash-1214-EXL3-plusten-2.8bpw"
```
Check the [six Engram projections for Plus-Ten](AGENTS.md#plus-ten-weights) before preparing the model.

**Option C (Classic Stock Default): Mia-AiLab `2.92 bpw` EXL3-v3 (`1.30857` NLL):**
```bash
hf download Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw \
  --local-dir "$HOME/models/hf/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw"
```

### 3. Prepare image, Engram shards & AOT cubins (first run)

Make sure both ranks are stopped and `WORKER_MODEL_DIR` and `WORKER_ASSETS_DIR` are dedicated to ArcFlash. Preparation mirrors these directories with `rsync --delete`, which removes extra files on the worker.

```bash
./scripts/prepare.sh
```

### 4. Start or switch presets
```bash
./start.sh --top-p 0.95
```
- Let active requests finish before running `./stop.sh`.
- Switching presets updates `scripts/local.sh` and restarts both ranks. Add `--no-restart` to save the change for later.
  ```bash
  ./scripts/switch.sh turbo      # everyday 4.0M FP8 KV + disk, top-p 0.85 (103.4 code / 183 C8)
  ./scripts/switch.sh quality    # everyday 4.0M FP8 KV + disk, UNPRUNED 6/6 exact routing
  ./scripts/switch.sh sprint     # peak 1.85M RAM-only benchmark preset (#1 SMB 77.85)
  ./scripts/switch.sh balanced   # top-p 0.90 middle ground
  ./scripts/switch.sh strict     # UNPRUNED 6/6 + pure FP16/BF16 prefill
  ```
- Fast warm restart:
  ```bash
  PREPARE=0 ./start.sh restart --top-p 0.95
  ```

---

## Tuning Guide: Host Low-Latency Tuning & Coding Agents

### 1. Recommended Host-Level Low-Latency Tuning (Lossless & Reversible)
```bash
sudo nvme set-feature /dev/nvme0 -f 0x0c -v 0
echo 0 | sudo tee /sys/block/nvme0n1/queue/iostats
sudo sysctl -w vm.watermark_boost_factor=0
python3 -c 'import os, struct, time; fd=os.open("/dev/cpu_dma_latency", os.O_WRONLY); os.write(fd, struct.pack("i", 15)); time.sleep(10**9)'
# Keep CPUs on performance with thermal GPU control:
#   sparkgov --profile balanced --no-cpu
```

### 2. Coding Agent & Harness Setup (Pi / T3 Code / OpenAI-Compatible Clients)
- Match limits 1:1 with the server: `contextWindow: 1048576`, `maxTokens: 262144`, `supportsStore: false`.
- Keep volatile per-thread worktree paths out of the system prompt so parallel agents share a 100% identical system+tools KV prefix (`0.28s` warm replay up to `256K`).

---

## Repository Layout

- `start.sh`, `stop.sh`, `scripts/prepare.sh`, `scripts/config.sh`, `scripts/switch.sh`, `scripts/generate_assets.sh`, `scripts/local.sh.example`: cluster lifecycle, 5 built-in presets, unencrypted CX7 sync, `aot-needs.stamp` caching, RoCE detection, memory guard
- `zig/Dockerfile`, `zig/pfdense-table.json`, `zig/patches-upstream/0001..0220`: reproducible Docker build applying all 220 patches onto `ashhart/TensorFold @ 1ce28b9630b8`
- `tools/vision/vision_proxy.py`, `tools/vision/vision_encoder.py`: on-demand worker vision TCP proxy & encoder
- `tools/bench.py`, `tools/validate.py`, `tools/exact.py`, `tools/capability_supplement.py`: verification, benchmarking, and capability supplement tools
- `images/`: 11 single-graph, 2x-retina publication charts (SparkModelBench v2 & ReceiptBench `v0.8`, consistent solid-vs-hatched quality convention)
- `PATCHES.md`, `CHANGELOG.md`, `TODO.md`, `CREDITS.md`, `NOTICE`, `licenses/NOTICE.jayleaton`, `LICENSE`: full patch inventory, release history, and Apache-2.0 attribution
