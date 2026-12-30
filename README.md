# `ArcFlash-DSV41-1214-4M-2x-Spark` (`v1.7.0`)

[![Follow @rwojo on X](https://img.shields.io/badge/Follow_%40rwojo_on_X-000000?style=for-the-badge&logo=x&logoColor=white)](https://x.com/rwojo) [![GitHub @wojo](https://img.shields.io/badge/GitHub-%40wojo-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/wojo)

> [!TIP]
> **Hello, human (and your AI agent)!**
>
> If ArcFlash helps you get more out of your Sparks, I'd appreciate a star on this repo. Follow [@rwojo on X](https://x.com/rwojo) or [@wojo on GitHub](https://github.com/wojo) for benchmarks, CUDA kernel experiments, and new releases.
>
> **Installing ArcFlash with an AI agent?** Point it at [AGENTS.md](AGENTS.md). The guide covers setup and verification on both Sparks, from headless `spark-attic` setup and choosing a model/preset to testing the first reply. It also explains when to stop and ask you.

**ArcFlash v1.7.0 · `#1 OVERALL` SparkModelBench Protocol 6 (`77.18` SparkIndex 2.3, `+1.20` over `v1.6.0`, `+1.23` over `RAD v0.102.0`; `76.65` SparkIndex 2.4 pre-review, `+0.50` over RAD, `12/12` Quality, `6/6 + 4/4` Features, `#281` `8/8`+`8/8` Generation Capture) · `#1 OVERALL` ReceiptBench `0.4.1` on FULL-TILT `4.0M` Pure FP8 KV (`level: valid`, `22/22` `[rank]` checks PASS, `+15.2%` C1 adversarial `51.33`, `+9.3%` C4 `120.14`, `+6.8%` C8 `148.08`, `+5.1%` C1 draftable `63.77`, `183.7 ms` stagger gap, `282.2 ms` 32K warm replay, `1.642861` NLL, `94/93` Tool-Eval, `1.0000` C8-vs-C1 parity) · DeepSeek-V4.1-Flash-1214 EXL3 on 2x DGX Spark / GB10 · `310` Clean Patches (`0001..0292`, `0294..0311`, image `b12bb769b9ca`)**

![ArcFlash v1.7.0 No-Compromise Scorecard](images/no_compromise_scorecard.png)

> ### What's New in `v1.7.0` (`b12bb769b9ca`, build commit `2447c709c14b`)
> - **Full-vocab GPU DSpark Markov (`0308` `DRAFT_FULL_MARKOV=1`, `@mbicz` #3) + Tiled Top-64 / Parallel Choice (`0299` `DRAFT_TOPK=1`, `CHOOSE=par`, `@volfco` #371) + `GM_FIXED=1` across all active presets:** Lifts tokens/round `2.77 -> 2.99` (`+7.9%`) with `0` extra VRAM (`17/17` greedy + `3/3` sampled bit-exact on unpruned `6/6` BeastLlama). Drives **`+18.5%` code decode (`100.9 -> 119.52 tok/s`)** on Sprint and **`+15.2%` C1 adversarial (`44.54 -> 51.33`) / `+9.3%` C4 (`109.92 -> 120.14`) / `+6.8%` C8 (`138.68 -> 148.08`)** on `4.0M` Pure FP8 `rb-quality`!
> - **12-bit Reversible Router/mHC Mirrors (`0288`/`0292` `PACK12=both`, `PACK12_L2PF_F=1`) + Bus-Friendly L2 Prefetch (`0310` `L2PF_O_LATE=1`, `REINDEX_FIRST=1`; `0311` `BUS_PIECES=4`, `BUS_LEAD_US=18`; `#381` `6/10.75/200` on `quality`/`rb-quality`) + Wider mHC Stores (`0300` `PF_MHC_STORES=1`):** Verified 100% bit-exact (`17/17` + `3/3`), stacking cleanly on top of Markov across both BeastLlama and Plus-Ten.
> - **Structured, Grammar & Code-Edit Copy Drafting (`0294` `C1_TEMPLATE_DRAFT=1`, `0297` `GRAMMAR_COPY=2`, `0305` `COPY_CHAIN=1`, `0306` `COPY_DOT=1`) + Sprint Retained 16K Workspace (`PF_KEEP_WS=1` on `sprint` only):** Pushes `8K` cold prefill `+17.3%` (`4,867 -> 5,708 tok/s`), `64K/131K` to `6,908 / 6,911 tok/s`, and staggered C4 to **`21.80 s` (`1.25 s` max gap)**.
> - **Daily-Driver QoL:** Automatic plain-BF16 Engram WKV detection in `quality` (`@mbicz` #1), `VISION_CUT_IN=1` (`0296`), unoffered DSML tool-call parser whole & streamed (`0309`, `@plotarmordev` #372), bounded Engram I/O waits (`0289`, `@npushkarev` #354), and opt-in `PAGE_SORT=1` (`0301`, `@mbicz` #2, for 64 KiB kernels / R595).
>
> ### Verified Official `v1.7.0` Results (`0001..0292`, `0294..0311`, image `b12bb769b9ca`, build commit `2447c709c14b`, `SESSION_DISK=0`)
> - **SparkModelBench Protocol 6 (`TP=2 · 256 GB`, `Plus-Ten 2.8bpw` `sprint`, `VISION=1`, `6/6 + 4/4` Features, `#281` `8/8` serial + `8/8` 4-client generation supplement, scored via live `leaderboard/build.py`):**
>   - **SparkIndex 2.3: `77.18` (`77.1796`, `#1 OVERALL`, `12/12` EVERY TASK PASSED, `+1.20` over `v1.6.0` `75.98`, `+1.23` over `RAD v0.102.0` `75.95`)**
>   - **SparkIndex 2.4 (`70/30`, pre-review): `76.65` (`76.6460`, `#1 OVERALL`, `+0.50` over `RAD v0.102.0` `76.15`, `+0.60` over `v1.6.0` `76.04`; Speed pillar `18.646` vs RAD `18.329`, `ded={}`)**
>   - **`119.52` code (`+18.5%` vs `v1.6.0`, `+42.2%` vs RAD) / `71.94` prose / `138.14` struct (`15/15` gates, Decode `7.1`)**, **`21.80 s` staggered C4 (`1.25 s` gap, C4 `11.7`)**, **`5,708 / 6,755 / 6,908 / 6,911 / 6,771` cold prefill (`8.7`, `cold=2.70`)**, **`160.62` C=4 / `210.43` C=8 (`4.8`)**, **`20.0/20.0` fidelity (`1.30574` / `0.56150`)**, **`24/24` needles**.
> - **ReceiptBench `0.4.1` / `v0.8` (`spark-2x`, `BeastLlama 3.00bpw`, `PROFILE=rb-quality`, `TOP_P=0.95`, `4.0M` Pure FP8 `KV_SPLIT=1`, `VISION=1`, `run_id` `bb0d167a-3030-446c-9aeb-a288efcdd0cb`):**
>   - **`level: valid` (`22/22` `[rank]` checks PASS, `routing_exact=true`, `pruning_flags=[]`, `0` errors):** **`51.33` C1 adversarial (`+15.2%` vs `v1.6.0`)**, **`63.77` C1 draftable (`+5.1%`)**, **`120.14` C4 (`+9.3%`)**, **`148.08` C8 (`+6.8%`)**, **`183.73 ms` staggered `4x16K` max gap (`-7.8 ms`)**, **`282.2 ms` (`22.72x`) 32K warm replay (`-10.0 ms`)**, `94/93` Tool-Eval, **`1.642861` bit-exact NLL**, **`1.0000` C8-vs-C1 parity**, `3/3` vision, `1,048,528` native ctx boundary PASS, `<3.8%` repeat noise.
>
> ### Our Goal & Quality-First Ethos
> **Push 2x NVIDIA DGX Spark (GB10) running DeepSeek-V4.1-Flash-1214 to `#1` on BOTH community leaderboards while staying 100% open source and honest about every precision trade-off: pure FP8 MLA KV (zero 4-bit `fp8-q4` KV), zero Coal4/Coal6 shortcuts, full unpruned `6/6` exact-routing presets, simultaneous active GPU vision, `1M` native context, full numeric `reasoning_effort` (`1..100`), and `100%` batch-invariant arithmetic (`mean_kl = 0.0`) across `BeastLlama 3.00 bpw`, `Plus-Ten 2.8 bpw`, and `Mia 2.92 bpw` on a single unified Docker image.**

### Opt-In `v1.7.0` Experimental Switches (Default Off)

All hardware-proven winners above are enabled automatically per profile in `scripts/config.sh` (`v170_defaults()`). The remaining research/diagnostic switches stay `0`/`off` by default and can be toggled cleanly at launch without rebuilding `b12bb769b9ca`:

- `PAGE_SORT=1` (`0301`, GB10 2 MiB VMM page-kind sorting for 64 KiB kernels / R595), `LOOP_GUARD_STOP=1` (stop on loop guard), `IDX_ROWS=1|2` (`0298`, TP2 long-context decode index split), `VERIFY40=1` (`0302`), `IDX_BLK8=1|2` (`0303`), `IDX_DIRECT=1` (`0304`), `PREFILL_LONG_512=1` / `PREFILL_PACE2=1` (`0307`), `FRONT_SPLIT=mhc|wkv` (`0287`), `GAP=1` (`0286`), `DENSE_K12_W8=1` (`0290`), `ENGRAM_OFF_PLAN=1` (`0285`). See [PATCHES.md](PATCHES.md) and [CREDITS.md](CREDITS.md).

### Standing on Giant Shoulders (Base Recipe & Full Upstream Credits)

This repository is derived directly from **[`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks)** (`v1.5.2`-`v1.6.1+` orchestration, `start.sh`/`stop.sh`/`scripts/`, vision sidecar, `2.92 bpw` EXL3 checkpoints, and community PRs including `#331`, `#334`, `#338`, `#339`, `#340`, `#341`, `#342`, `#344`), combined with:

- **[`ashhart/TensorFold`](https://github.com/ashhart/TensorFold)** (`1ce28b9630b8`): Native Zig + CUDA inference engine, DSpark speculative drafting, MLA paged KV, RoCE v2 TP, Engram streaming, and upstream patches `0174`, `0175`, `0179`, `0211` (`ajbmachon`), `0245` (`npushkarev`), `0246` (`ashhart`), and `0247` (`Joshua Warren`).
- **[`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark)** (`5e5598003aba`, `0001..0147` + `zig/pfdense-table.json`): The `64,575`-line `PF_8K` CUDA/FP8 prefill & RoCE optimization stack (plus `Haki0x`, `unpopulist/TensorPop`, `kindlingai`, and `b12x`/RoCEnante; verbatim notice in [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton)).
- **[PLI Labs (`ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2`)](https://github.com/ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2)**: Upstream kernel and runtime optimizations adapted and extended across `0197..0200` and `0204..0219` (`DS_HEAD2`, `IX_WP_KERNEL`, `ATTN_WRITE`/`FEW`, `ROUTER_WIDE`/`ROUND`/`OWN`, `X3LD_EPI`, `SHORT_JOIN`, `SEARCH_FIRST`, `PLAN_DRAW`, `ENGRAM_CPU`, 4-bit `PF_DENSE_FP8`, `CALIB=measure`).
- **`ds41-fast` (MIT):** Architectural inspiration for row-owned encoder attention (`CQSP-64` Stage A+B, `0255`/`0256`).
- **Three Supported High-Fidelity Checkpoints on One Image:**
  - **[`randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama`](https://huggingface.co/randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama)** (`v1.0` MIT, `3.00 bpw`, 8-bit `lm_head`/shared/dense, **`1.29885` short NLL**): Best accuracy and tool calling, unlocked at full speed via `k2=16` `.lanes` (`0180+0181+0191`) + `DS_HEAD2` `k2=16` (`0218`/`0249`) + `SHARED16_DUAL` (`0273`).
  - **[`Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw`](https://huggingface.co/Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw)** (`2.8 bpw`, **`1.30574` short NLL**, tighter than `2.92bpw` `1.30857`): Fastest overall throughput (`6,756 tok/s` 128K, `23.07 s` C4, `204.1` C=8), unlocked via 4-bit `K2=8` `PF_DENSE_FP8` (`0215`).
  - **[`Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw`](https://huggingface.co/Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw)** (`2.92 bpw`, `1.30857` short NLL, stock & DERISKED).
- **Community PR contributors ported from MiaAI-Lab & TensorFold:** `@volfco` (PRs `#331`, `#334`, `#338`, `#339`, `#341`, `#342`, `#344`), `@Xza85hrf` (PR `#340`), `ProprietaryLegal`, `hackenschere`, `lxman`, `npushkarev`, `Joshua Warren`, `olivierzach`, `alessio-ds`, `NguyenPhan2810`, `m4rcde`, `krunkosaurus`, `NiloLemos`, `ajbmachon`, and `MiaAI-Lab`.

Full Apache-2.0 attribution, license texts, and patch-by-patch history live in [`CREDITS.md`](CREDITS.md), [`NOTICE`](NOTICE), [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton), [`PATCHES.md`](PATCHES.md), and [`CHANGELOG.md`](CHANGELOG.md).

---

## Design Philosophy & Built-In Presets (`turbo` / `quality` / `rb-quality` / `sprint` / `balanced` / `strict`)

All presets share the same pure-FP8-KV, zero-Coal4/Coal6 serving core (`310` stacked patches `0001..0292` and `0294..0311`, image `b12bb769b9ca`):

- **Zero 4-bit `fp8-q4` KV & zero Coal4/Coal6 approximations:** Everyday `turbo` / `quality` presets serve a full **`4,194,304`-token pure FP8 MLA KV pool** (`KV_SPLIT=1` + `KV_SPLIT_COMPACT=1`, `1M` per request or `524K/slot` across `8` live slots, plus `KV_MIRROR=16384`, `SESSION_DISK=1`, `SESSION_ASYNC=1`, `SESSION_RAM_MIB=128`, `SESSION_DISK_KEEP=2`) with active on-demand GPU vision.
- **No quality below Mia `2.92 bpw` (`1.30857` short NLL):** All three supported checkpoints score **`20.0 / 20.0` Fidelity**, `24 / 24` 2-hop needles (`16K-128K`), and `0` non-finite tokens: **BeastLlama `3.00 bpw`** (`+0.0033` short / `+0.0042` 32K Delta-NLL, `#1` EXL3 fidelity), **Plus-Ten `2.8 bpw`** (`+0.0102` short / `+0.0073` 32K, cleaner than Mia `2.92bpw`), and **Mia `2.92 bpw`** (`+0.0131` short / `+0.0062` 32K).
- **Verified `v1.7.0` bit-exact GB10 drafter, kernel & scheduler wins (`0285..0311` stacked on `0001..0284`):**
  - **Full-vocab GPU DSpark Markov (`0308` `DRAFT_FULL_MARKOV=1`) + Tiled Top-64 / Parallel Choice (`0299` `DRAFT_TOPK=1`, `CHOOSE=par`) + `GM_FIXED=1` across all 4 active presets:** Lifts tokens/round `2.77 -> 2.99` (`+7.9%`) with `0` extra VRAM (`17/17` greedy + `3/3` sampled bit-exact on unpruned `6/6` BeastLlama). Drives **`119.52` Code / `71.94` Prose** on Sprint and **`+15.2%` C1a / `+9.3%` C4 / `+6.8%` C8** on `4.0M` Pure FP8 `rb-quality`.
  - **12-bit Reversible Mirrors (`0288`/`0292` `PACK12=both`, `PACK12_L2PF_F=1`) + Bus-Friendly L2 Prefetch (`0310` `L2PF_O_LATE=1`, `REINDEX_FIRST=1`; `0311` `BUS_PIECES=4`, `BUS_LEAD_US=18`; `#381` `6/10.75/200` on `quality`/`rb-quality`) + Wider mHC Stores (`0300` `PF_MHC_STORES=1`):** Verified bit-exact via `tf-dsv41-test pack12-bits` and live `17/17` + `3/3` hardware gates.
  - **Structured, Grammar & Edit Copy Drafting (`0294` `C1_TEMPLATE_DRAFT=1`, `0297` `GRAMMAR_COPY=2`, `0305` `COPY_CHAIN=1`, `0306` `COPY_DOT=1`):** Extends `COPY_REWRITE=4` (`0278`) and full-history suffix copy across structured JSON, XGrammar-masked responses, chained DSpark tails, and dot-prefixed member renames.
  - **Sprint Retained 16K Workspace (`PF_KEEP_WS=1` on `sprint` only) + Native `PARALLEL=1..16` Plain-Chat CED Warm Replay (`0282..0284`):** Lifts `8K` cold prefill `+17.3%` (`4,867 -> 5,708 tok/s`), `64K/131K` to `6,908 / 6,911 tok/s`, staggered C4 to `21.80 s` (`1.25 s` max gap), and sustains `60 ms` (`4.36M tok/s`) warm `256K` chat replay.
  - **Daily-Driver QoL & Reliability:** Auto plain-BF16 Engram WKV detection in `quality` (`#1`), `VISION_CUT_IN=1` (`0296`), live-verified unoffered DSML tool-call parser whole & streamed (`0309`), bounded Engram I/O waits (`0289`), and opt-in `PAGE_SORT=1` (`0301`) for 64 KiB kernels / R595.

### Built-In Presets (`./scripts/switch.sh <profile>`)

Switch profiles cleanly in one command with `./scripts/switch.sh <turbo|quality|rb-quality|sprint|balanced|strict>` (zero image rebuild):

| Profile | Routing / KV / Sessions | Verified Official Score | Best For |
|---|---|---:|---|
| **`sprint`** | `expert top-p 0.85` · `1.89M` FP8 KV (`PF_16K=1` + `PF_KEEP_WS=1` + `GM_FIXED=1` + `DRAFT_FULL_MARKOV=1`) | **`77.18` SI 2.3 / `76.65` SI 2.4 (`#1 OVERALL`!)** *(v1.7.0 SMB P6 · `12/12` · `6/6 + 4/4` · `#281` `8/8`+`8/8` · `119.5` code · `21.80s` C4 · `6,911` 131K · `210.4` C=8)* | Peak EXL3 prefill, decode & serving throughput |
| **`turbo`** *(default)* | `expert top-p 0.85` · **`4.0M` FP8 KV + Async Disk** | **`76.91` (`#2` Everyday `4.0M`!)** *(v1.5.0 SMB P5 baseline; v1.7.0 adds `DRAFT_FULL_MARKOV=1` + `GM_FIXED=1` + `PACK12` + `BUS_PIECES=4`)* | Everyday multi-agent coding + `4.0M` context + async disk sessions |
| **`quality`** | **Unpruned 6/6** · **`4.0M` FP8 KV + Async Disk** | **`+6.6%` gen / `+7.5%` samp / `+4.7%` C=8 vs `v1.6.1`** *(17/17 + 3/3 bit-exact gate; auto plain-BF16 Engram WKV)* | Maximum accuracy, zero expert pruning, full `4.0M` persistence |
| **`rb-quality`** | **Unpruned 6/6** · **Pure FP8 KV · Bit-Exact Logits** | **`v1.7.0` `level: valid` (`22/22` `[rank]` PASS, `4.0M`!)** *(C1a `51.33` `+15.2%` · C1d `63.77` `+5.1%` · C4 `120.14` `+9.3%` · C8 `148.08` `+6.8%` · `183.7 ms` stagger · `94/93` tools · `1.642861` NLL)* | Bit-exact `T=0` tool-calling & ultra-smooth tail latency |
| **`balanced`** | `expert top-p 0.90` · `4.0M` FP8 KV + Async Disk | *middle ground* | Light expert pruning (`expert top-p 0.90`) |
| **`strict`** | **Unpruned 6/6** · **Pure FP16/BF16 Prefill** | *zero-FP8 prefill* | Strict BF16/FP16 prefill parity |

![Prompt Fidelity Delta NLL](images/fidelity_delta_nll.png)

> **Full precision disclosure (why our charts hatch pruned / reduced builds):**
> - **`EXPERT_TOPP=0.85`** (`turbo` and `sprint`, labeled **`expert top-p 0.85`** and shown **hatched `///`** in all charts) prunes low-mass routed experts during decode for `+8-14%` throughput while keeping pure FP8 KV and `20.0/20.0` prompt fidelity. **`PROFILE=quality`** and **`PROFILE=rb-quality`** (shown **solid**) disable pruning completely (`EXPERT_TOPP=""`, full `6/6` routed experts), pass ReceiptBench `0.4.1` `level: valid` (`22/22` rank checks, `routing_exact=true`, `1.642861` NLL, `94/93` tools) on full `4.0M` Pure FP8 KV, and hold `#1` Unpruned `6/6` on SparkModelBench (`72.71`, `12/12`).
> - **`PF_DENSE_FP8=1` + `GM_FP8=1` + `RG_TC=1`** apply E4M3/BF16 Tensor Cores only to `>= 1024`-row prefill chunks (all decode and `< 1024`-row batches stay 16-bit/EXL3). Set `PROFILE=strict` for pure FP16/BF16 prefill with zero rebuild.

---

## Official SparkModelBench Protocol 6 Results (`TP=2 · 256 GB`)

Our **`v1.7.0`** Protocol 6 submission (`commit 2447c70`, image `b12bb769b9ca`, `SESSION_DISK=0`, `VISION=1`) passes **`12/12` quality tasks**, `15/15` decode gates, `24/24` 2-hop needles, `20.0/20.0` Fidelity (`0` non-finite tokens), `cold_cache_verified: true`, unlocked GB10 clocks (`gpu_clock_capped: false`), **`6/6` capabilities (`capabilities.json`)**, **`4/4` reasoning supplement checks including numeric `reasoning_effort 1..100` (`capability_supplement.json`)**, and the `#281` **`generation_supplement.json` decode-fidelity capture (`8/8` usable serial + `8/8` usable four-client pairs, `0` warnings)** on the exact same un-restarted server.

### 1. SparkModelBench Standings (`#1` SparkIndex 2.3 at `77.18` & `#1` SparkIndex 2.4 Pre-Review at `76.65`)
![SparkModelBench Standings](images/sparkindex_standings.png)

### 2. Staggered C4 (`4 x 16K + 400 tok`, 1s Stagger: `21.80 s` Sprint WR, `1.25 s` Max Gap)
![Staggered C4](images/staggered_c4.png)

### 3. Cold Prefill Throughput (`8K -> 256K`: `5,708` 8K, `6,908` 64K, `6,911` 131K, `6,771` 262K)
![Cold Prefill Throughput](images/cold_prefill.png)

### 4. Shared MLA KV Pool Capacity (`4.19M` Pure FP8 KV + Async NVMe Sessions + `0` Extra VRAM for Full Markov)
![Shared MLA KV Pool Capacity](images/kv_capacity.png)

### 5. Single-Stream Decode (`119.5` Code `+18.5%` vs `v1.6.0` / `+42.2%` vs RAD, `71.9` Prose, `138.1` Struct)
![Single-Stream Decode](images/decode_single_stream.png)

### 6. Multi-Stream Concurrency Scaling (`160.6` C=4 `+5.7%` & `210.4` C=8 `+2.1%` vs `v1.6.0`)
![Multi-Stream Concurrency Scaling](images/concurrency_scaling.png)

### 7. Warm Prefix Cache Replay (`8K -> 256K`: `60 ms` / `4.36M tok/s` at 256K, `44 ms` / `186K tok/s` at 8K)
![Warm Prefix Cache Replay](images/warm_prefix_replay.png)

### 8. Serving Pillar Breakdown (`32.3/55` Sprint Leads Every `2x DGX Spark` Entry)
![Serving Pillar Breakdown](images/serving_pillars.png)

---

### All `TP=2 · 256 GB` DeepSeek-V4.1-Flash Standings (Scored via live `leaderboard/build.py` on `Enntity/sparkmodelbench` `main`)

| Rank | Build / Config | Precision / KV / Pool | SI 2.3 | SI 2.4* | Qual | Fidel | C4 | PF | Dec | Conc | Code | C=8 Agg | C4 Wall |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **`#1`** | **`ArcFlash v1.7.0`** *(Plus-Ten `2.8bpw` · `sprint` `1.89M` · **P6 + `#281` `8/8`+`8/8`**)* | `2.8 bpw` (`1.30574`) · **FP8 KV · `1.89M`** *(expert top-p `0.85`, open source)* | **`77.18`** | **`76.65`** | **`24.9`** *(12/12)* | **`20.0`** | **`11.7`** | **`8.7`** | **`7.1`** | **`4.8`** | **`119.5`** | **`210.4`** | **`21.80 s`** |
| `#2` | `ArcFlash v1.5.0` *(Plus-Ten `2.8bpw` · `turbo` `4.0M` + Disk · P5)* | `2.8 bpw` (`1.30574`) · **FP8 KV · `4.0M`** *(expert top-p `0.85`, open source)* | `75.99` | `75.85` | `24.9` *(12/12)* | `20.0` | `11.3` | `8.6` | `6.6` | `4.6` | `102.2` | `203.6` | `23.55 s` |
| `#3` | `ArcFlash v1.6.0` *(Plus-Ten `2.8bpw` · `sprint` `1.89M` · P5)* | `2.8 bpw` (`1.30574`) · **FP8 KV · `1.89M`** *(superseded by `v1.7.0`)* | `75.98` | `76.04` | `24.8` *(12/12)* | `20.0` | `11.4` | `8.6` | `6.6` | `4.6` | `100.9` | `206.1` | `23.11 s` |
| `#4` | RAD `v0.102.0` Turbo *(P5)* | Pruned · `19.8` fidelity | `75.95` | `76.15` | `25.0` *(12/12)* | `19.8` | `11.0` | `8.7` | `6.0` | `5.5` | `84.1` | `248.8` | `~25.0 s` |
| `#5` | `ArcFlash v1.4.0` *(Plus-Ten `2.8bpw` · `turbo` `4.0M` · P5)* | `2.8 bpw` (`1.30574`) · **FP8 KV · `4.0M`** | `75.22` | `75.49` | `24.8` *(12/12)* | `20.0` | `11.1` | `8.5` | `6.4` | `4.4` | `102.1` | `193.5` | `24.54 s` |
| `#6` | RAD `v0.102.0` Quality *(P5)* | `19.8` fidelity | `74.71` | `75.52` | `24.9` *(12/12)* | `19.8` | `10.8` | `8.7` | `5.7` | `4.8` | n/a | n/a | n/a |
| `#7` | Ocean's 12 `3bpw` *(P5)* | `524K` KV / `270K` ctx *(30% trim, closed binaries)* | `73.73` | n/a | `25.0` *(12/12)* | `19.8` | `10.7` | `7.9` | `6.4` | `4.0` | `94.0` | `173.4` | `26.79 s` |
| **`#8`** | **`ArcFlash v1.5.0`** *(BeastL `3.00bpw` · `quality 6/6` · `4.0M` + Disk · P5)* | Full `3.00 bpw` 8b (`1.29885`) · **FP8 KV · `4.0M`** *(**SOLID unpruned 6/6**)* | **`72.71`** | `73.97` | `24.2` *(12/12)* | **`20.0`** | `10.6` | `8.2` | `5.6` | `4.2` | `91.2` | `174.6` | `28.81 s` |
| `#9` | `knapcio` `ds41-fast` `v0.20.0` | Native MXFP4 `4.25 bpw` *(NVMe expert offload)* | `71.89` | n/a | `22.8` *(11/12)* | `20.0` | `10.6` | `9.0` | `5.8` | `3.7` | `78.9` | `154.7` | `28.09 s` |
| `#10` | BeastLlama `v1.4` (TensorFold) | `3.00 bpw` · *Reduced* 4-bit `fp8-q4` KV · `1.05M` | `71.08` | n/a | `23.7` *(12/12)* | `20.0` | `10.2` | `8.3` | `5.4` | `3.4` | `70.3` | `141.5` | `31.60 s` |

*\*SI 2.4 scores are pre-review (`generation = 0.0` awaiting maintainer reference comparison; `v1.7.0` includes full `#281` `generation_supplement.json` with `8/8` serial + `8/8` four-client usable pairs).*

---

## Official ReceiptBench `0.4.1` Results (`spark-2x`, Full `4.0M` Pure FP8 KV)

Running **`ArcFlash v1.7.0` (`310` patches, `b12bb769b9ca`, commit `2447c70`)** on **BeastLlama `3.00 bpw`** with **`PROFILE=rb-quality`** (**UNPRUNED `6/6` exact routing (`--routing-exact`)** and **FULL-TILT `4.0M` Pure FP8 MLA KV, zero 4-bit KV, `SESSION_DISK=0`, `VISION=1`**) passes **`level: valid` (`22/22` `[rank]` checks PASS, `run_id` `bb0d167a-3030-446c-9aeb-a288efcdd0cb`)** and beats our prior `#1` live `v1.6.0` receipt (`#30`: `86.922` Shared / `88.221` Full) across **every throughput, stagger-gap, and 32K warm-replay metric** with `0.000000` NLL drift:

![ReceiptBench 0.4.1 4.0M Pure FP8 Progression](images/receiptbench_standings.png)

![ReceiptBench 0.4.1 Serving & Tail-Latency Gains](images/receiptbench_pillars.png)

| Measured Metric (`4.0M` Pure FP8 `KV_SPLIT=1`, 6/6 Exact) | **`ArcFlash v1.7.0` (`2447c70`, `bb0d167a`)** | `ArcFlash v1.6.0` (live `#30`, `b3ca3fad`) | Delta (`v1.7.0` vs `v1.6.0`) | `v1.7.0` Repeat Spread |
|---|---:|---:|---:|---:|
| **Validation & Routing** | **`level: valid` (`22/22` PASS, `routing_exact=true`)** | `level: valid` (`86.922` Shared / `88.221` Full) | Pending live index | `0` errors |
| **`c1_adversarial_toks` (C1a)** | **`51.33 tok/s`** | `44.54 tok/s` | **`+15.24%` (`+6.79`)** | `3.45%` |
| **`c1_draftable_toks` (C1d)** | **`63.77 tok/s`** | `60.68 tok/s` | **`+5.09%` (`+3.09`)** | `2.05%` |
| **`c4_agg_toks` (C4)** | **`120.14 tok/s`** | `109.92 tok/s` | **`+9.30%` (`+10.22`)** | `1.80%` |
| **`c8_agg_toks` (C8)** | **`148.08 tok/s`** | `138.68 tok/s` | **`+6.78%` (`+9.40`)** | `3.78%` |
| **Staggered `4x16K` Max Gap** | **`183.73 ms`** | `191.56 ms` | **`-7.83 ms` (`-4.1%`)** | n/a |
| **32K Warm Prefix Replay TTFT** | **`282.2 ms` (`22.72x`)** | `292.2 ms` | **`-10.0 ms` (`-3.4%`)** | n/a |
| **Tool-Eval Hard (`think` / `no_think`)** | **`94 / 93`** | `94 / 93` | Exact | `0` ungraded |
| **Fidelity NLL / C8-vs-C1 Parity / Vision / Ctx** | **`1.642861` / `1.0000` / `3/3` / `1,048,528`** | `1.642861` / `1.0000` / `3/3` / `1M` | **Bit-exact (`0.000000` drift)** | `0.62%` TTFT p50 |

- **Verification gates:** **`level: valid`**, `Signed model lineage: Detected · deepseek-ai/DeepSeek-V4.1-Flash-1214`, **`pruning_flags: []`**, **`batch_parity`: `1.0000` PASS**, **`vision`: `3/3` VERIFIED**, **`context`: `1,048,528` boundary accepted (`200`) & over-limit rejected (`400`)**, **`Fidelity NLL`: `1.642861`**, `0` request errors, `0` truncated streams.

---

## Verified `4.0M` Pure FP8 KV + `PF_8K` + Simultaneous Active GPU Vision Stress Proof

A `4,194,304`-token pure FP8 MLA KV pool (`KV_SPLIT=1`) with `PF_8K=1` (`8064`-row prefill) and on-demand worker GPU vision runs tightly on dedicated `2x 128 GB` DGX Sparks. **`v1.5.0` cuts 8K workspace memory by `740 MiB/Spark` via `PF_ENGRAM_REUSE=2` (`0270`)**, allowing `GRAPHS_MAX=48` on `quality` and `rb-quality` alongside `PF_WS_FLOOR_GIB=1.4`, `GRAPHS_PRIME=1`, `ENC_CQSP64_START=4`, `SESSION_RAM_MIB=128`, `MEMGUARD_GIB=1.0`, and `MEMGUARD_HARD_GIB=0.65`.

> **Required for full `4.0M` BeastLlama (`quality` / `rb-quality`):** Run both Sparks **headless (no desktop GUI)** with **[`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic) (`v0.1.9+`)** enabled (`SPARK_ATTIC=auto`). `spark-attic` hosts `~1.96 GiB` of the `4.14 GiB` `4.0M` KV pool in its dedicated carveout, leaving **`6.5-7.1 GiB` `MemAvailable`** at boot (`5.3+ GiB` worst serving point) with zero `2K` prefill fallbacks and headroom for active GPU Vision. Headless + `spark-attic` is also strongly recommended for `Plus-Ten` `turbo 4.0M`.

| Live Stress Test (`4.0M` Pure FP8 KV · `PF_8K=1`) | Load / Race Condition | Result | Min `MemAvailable` (Rank 0 / Rank 1) |
|---|---|---|---|
| **Worst-Case `1M` + Mid-Flight Vision Race** | `1,004,564`-tok prompt on `PF_8K` + forced GPU Vision wakeup at `t+15s` | **PASS** (`2/2` passkeys + `1/1` Vision `19.5 s` accurate; auto-stepped to `2K` while Vision warm, auto-returned to `PF_8K` on unload) | **`3.34 GiB / 2.22 GiB`** |
| **Full `4.0M` Pool Saturation + `2x` Vision** | `4 x ~987K = 3,946,976` simultaneous live KV tokens (**`94.1%` of `4.0M`**) + `2x` mid-flight Vision wakeups | **PASS** (`4/4` passkeys + `2/2` Vision `23.2 s` / `14.1 s`; **`3,826.2 tok/s`** aggregate over `17m 12s`; **`0` memguard dips, `0` restarts, `0` CUDA/RoCE errors**) | **`2.68 GiB / 2.62 GiB`** |

> **Dedicated-Spark tip:** After running local `docker build` / BuildKit builds or `docker load` syncs (`./scripts/prepare.sh`), restart `docker` once on **both** Sparks while stopped (`sudo systemctl restart docker`) so `dockerd` releases BuildKit/load cache RSS before serving `4.0M` + `CQSP-64` + Vision.

---

## What's New in `v1.7.0` (`0285..0311`, `310` Clean Patches Total, Image `b12bb769b9ca`)

Hardware-validated, 100% bit-exact / target-lossless GB10 upgrades enabled by default across active presets (`turbo`, `quality`, `rb-quality`, `sprint`; `balanced` and `strict` retain their minimal baselines). See [PATCHES.md](PATCHES.md) for the full `0001..0292, 0294..0311` inventory and [CREDITS.md](CREDITS.md) for complete contributor attribution.

| Patch | Control | Default Presets | Role & Measured Effect |
|---|---|---|---|
| **`0308`** | `DRAFT_FULL_MARKOV=1` (`@mbicz` #3) | **`turbo`, `quality`, `rb-quality`, `sprint`** | Full `129,280`-vocab GPU semi-autoregressive DSpark Markov + native `DS_HEAD2=1` & `0299` (`0` extra VRAM, tokens/round `2.77 -> 2.99`, `+15.2%` RB C1a, `+18.5%` SMB code, `17/17` + `3/3` bit-exact on `6/6`). |
| **`0262`** | `GM_FIXED=1` | **`turbo`, `quality`, `rb-quality`, `sprint`** | Extended deterministic MoE accumulation from `quality`/`rb-quality` to `sprint` and `turbo`, eliminating verify-batch-size accumulation drift under `EXPERT_TOPP=0.85` when paired with `DRAFT_FULL_MARKOV=1`. |
| **`0310`** | `L2PF_O_LATE=1`, `REINDEX_FIRST=1` (`@volfco` Mia #374) | **`turbo`, `quality`, `rb-quality`, `sprint`** | Keeps context search clear of competing L2 prefetch reads and reorders reindex cleanly. |
| **`0311`** | `BUS_PIECES=4`, `BUS_LEAD_US=18` (`@volfco` Mia #375) | **`turbo`, `quality`, `rb-quality`, `sprint`** | Paced bus-friendly L2 prefetch pieces (`17/17` + `3/3` bit-exact, lifts every decode bucket across BeastLlama and Plus-Ten). |
| **#381** | `L2PF_O_MB=6`, `L2PF_F_MB=10.75`, `L2PF_PACE_GBPS=200` (`@volfco` Mia #381) | **`quality`, `rb-quality`** | Profile-matched L2 caps for 6/6 unpruned BeastLlama (`+1.1 tok/s` C=1 gen over `12/12/150`; `sprint`/`turbo` keep default `12/12/150`). |
| **`0288`/`0292`** | `PACK12=both`, `PACK12_L2PF_F=1` (`@volfco` Mia #367) | **`turbo`, `quality`, `rb-quality`, `sprint`** | Reversible 12-bit mirrors for eligible BF16 router gates & mHC mixers with matched site-f prefetch (`tf-dsv41-test pack12-bits` PASS). |
| **`0299`/`0300`** | `DRAFT_TOPK=1`, `CHOOSE=par`, `PF_MHC_STORES=1` (`@volfco` Mia #371/#370) | **`turbo`, `quality`, `rb-quality`, `sprint`** | Tiled rank-local DSpark top-64, parallel keyed choice, and wider aligned mHC partial stores. |
| **`0294`/`0297`/`0305`/`0306`** | `C1_TEMPLATE_DRAFT=1`, `GRAMMAR_COPY=2`, `COPY_CHAIN=1`, `COPY_DOT=1` | **`turbo`, `quality`, `rb-quality`, `sprint`** | Structured-output templates, XGrammar-masked copy drafting, paid DSpark tail chaining, and dot-prefixed member rename projection. |
| **`0309`/`0289`** | Unoffered DSML tool parser (`@plotarmordev` Mia #372) & bounded Engram waits (`@npushkarev` Mia #354) | **All 6 presets** | Parses well-formed unoffered DSML tool calls whole and streamed (verified live on GPU); bounds Engram gate waits to 60 s (45 s per aio/io_uring reap). |
| **`#1`/`0296`/`0301`** | `ENGRAM_X8=auto` (`@mbicz` #1), `VISION_CUT_IN=1`, opt-in `PAGE_SORT=1` (`@mbicz` #2) | `quality` / `turbo` (`PAGE_SORT=0` opt-in) | Auto-enables bit-exact `ENGRAM_X8` on plain-BF16 Engram checkpoints; short-image cut-in; opt-in GB10 2 MiB VMM page-kind sorting for 64 KiB kernels / R595. |
| **`sprint`** | `PF_KEEP_WS=1` | **`sprint` only** | Retains 16K prefill workspace between prompts (`8K` cold prefill `4,867 -> 5,708 tok/s` `+17.3%`, staggered C4 `23.11 -> 21.80 s`). |

*Prior `v1.6.1` (`0284`), `v1.6.0` (`0278..0283`), `v1.5.0` (`0269..0277`), `v1.4.0` (`0260..0268`), and `v1.3.0` (`0221..0259`) highlights are preserved in [CHANGELOG.md](CHANGELOG.md).*

---

## Quick Start

### Prerequisites
- **2x NVIDIA DGX Spark (GB10)** (`128 GB` unified memory each) linked via **200 GbE ConnectX-7 RoCE v2** (`MTU 9000`, passwordless SSH from rank 0 to rank 1).
- **Linux with Bash 5+**, NVIDIA Container Toolkit (`docker run --gpus all`), `python3`, `git`, `rsync`, and Hugging Face CLI (`hf`).
- **Required for full `4.0M` BeastLlama (`quality` / `rb-quality`), strongly recommended for `Plus-Ten` `turbo 4.0M`:** Run both Sparks **headless (no desktop GUI)** with **[`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic) (`v0.1.9+`)** enabled (`SPARK_ATTIC=auto`), plus `sparkgov --profile balanced --no-cpu`.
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

> **Optional Disk Reclaim (`~199 GiB` per Spark):** Once prepared tensors are built and verified in `PREPARED_DIR` on both Sparks, you can set `PREPARED_ONLY=1` in `scripts/local.sh` to boot directly from verified prepared images and reclaim `~199 GiB` per Spark of raw safetensors shards.

### 4. Start or switch presets
```bash
./start.sh --top-p 0.95
```
- Let active requests finish before running `./stop.sh`.
- Switching presets updates `scripts/local.sh` and restarts both ranks. Add `--no-restart` to save the change for later.
  ```bash
  ./scripts/switch.sh turbo      # everyday 4.0M FP8 KV + async disk, expert top-p 0.85 (+ Full Markov + GM_FIXED + PACK12 + BUS_PIECES)
  ./scripts/switch.sh quality    # everyday 4.0M FP8 KV + async disk, UNPRUNED 6/6 (+ Full Markov + 6/10.75/200 L2PF + auto ENGRAM_X8)
  ./scripts/switch.sh rb-quality # ReceiptBench FULL 4.0M Pure FP8 bit-exact 6/6 (C1a 51.33 +15.2%, C4 120.14 +9.3%, C8 148.08 +6.8%)
  ./scripts/switch.sh sprint     # peak 1.89M RAM-only PF_16K + PF_KEEP_WS=1 + Full Markov + GM_FIXED (77.18 SI 2.3 / 76.65 SI 2.4 #1)
  ./scripts/switch.sh balanced   # expert top-p 0.90 middle ground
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
- Keep volatile per-thread worktree paths out of the system prompt so parallel agents share a 100% identical system+tools KV prefix (`61-73 ms` warm replay up to `256K` via `CED_CHAT=2` + `CED_FINAL=1`, with `CED_DEVICE_WAYS=4` + `CED_REPLAY_IMAGE=1` + `SESSION_RAM_MIB=128` accelerating 4 rotating 32K coding sessions by `2.4x` at `-35.7%` snapshot RAM).

---

## Repository Layout

- `start.sh`, `stop.sh`, `scripts/prepare.sh`, `scripts/config.sh`, `scripts/switch.sh`, `scripts/session_cache.py`, `scripts/generate_assets.sh`, `scripts/local.sh.example`: cluster lifecycle, 6 built-in presets, unencrypted CX7 sync, `aot-needs.stamp` caching, RoCE detection, async session retention, memory guard
- `zig/Dockerfile`, `zig/pfdense-table.json`, `zig/patches-upstream/0001..0292, 0294..0311`: reproducible Docker build applying all `310` patches onto `ashhart/TensorFold @ 1ce28b9630b8` (image `b12bb769b9ca`)
- `tools/vision/vision_proxy.py`, `tools/vision/vision_encoder.py`: on-demand worker vision TCP proxy & encoder
- `tools/bench.py`, `tools/validate.py`, `tools/exact.py`, `tools/capability_supplement.py`, `tools/generate_charts.py`: verification, benchmarking, numeric-effort capability supplement, and chart generation tools
- `images/`: 12 publication 2x-retina charts (SparkModelBench Protocol 6, ReceiptBench `0.4.1`, and the No-Compromise Scorecard, consistent solid-vs-hatched quality convention)
- `PATCHES.md`, `CHANGELOG.md`, `TODO.md`, `CREDITS.md`, `NOTICE`, `licenses/NOTICE.jayleaton`, `LICENSE`: full patch inventory, release history, and Apache-2.0 attribution
