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

All presets share the same pure-FP8-KV, zero-Coal4/Coal6 serving core (`284` stacked patches `0001..0284`):

- **Zero 4-bit `fp8-q4` KV & zero Coal4/Coal6 approximations:** Everyday `turbo` / `quality` presets serve a full **`4,194,304`-token pure FP8 MLA KV pool** (`KV_SPLIT=1` + `KV_SPLIT_COMPACT=1`, `1M` per request or `524K/slot` across `8` live slots, plus `KV_MIRROR=16384`, `SESSION_DISK=1`, `SESSION_ASYNC=1`, `SESSION_RAM_MIB=128`, `SESSION_DISK_KEEP=2`) with active on-demand GPU vision.
- **No quality below Mia `2.92 bpw` (`1.30857` short NLL):** All three supported checkpoints score **`20.0 / 20.0` Fidelity**, `24 / 24` 2-hop needles (`16K-128K`), and `0` non-finite tokens: **BeastLlama `3.00 bpw`** (`+0.0033` short / `+0.0042` 32K Delta-NLL, `#1` EXL3 fidelity), **Plus-Ten `2.8 bpw`** (`+0.0102` short / `+0.0073-0.0083` 32K, cleaner than Mia `2.92bpw`!), and **Mia `2.92 bpw`** (`+0.0131` short / `+0.0062` 32K).
- **Verified `v1.5.0` bit-exact GB10 kernel, memory & warm-replay wins (`0269..0277`, `8` proven winners ON, `0` dead knobs):**
  - **Prefill pipelining, dual-CTA shared combine & 8-row index search (`0271` `STREAM_LAYOUT=4`, `0272` `PF_TABLE=1 + PF_PIPE=2`, `0273` `SHARED16_DUAL=1`):** Pipelined FP8/BF16 attention conversion tables, dual-CTA BeastLlama `K2=16` shared+routed combine, and 8-row prepared index search push cold prefill to **`6,756` 128K / `6,675` 256K** on Sprint, **`6,647` / `6,516`** on Turbo `4.0M`, and **`5,614` / `5,569`** on Unpruned `6/6` Quality `4.0M` (`+9.1% / +10.3%` vs `v1.3.0`).
  - **Device-side CED terminal ring reuse (`0274` `CED_DRAFT_VALID=1 + CED_DEVICE=1`):** Doubles warm prefix cache replay speed across every profile (`256K` warm TTFT drops to **`114 ms` / `2.30M tok/s`** on Sprint, **`115 ms`** on Turbo `4.0M`, and **`132 ms`** on Unpruned `6/6` Quality `4.0M`, `2.0x-2.4x` faster than `v1.4.0`).
  - **Blackwell PDL, narrow QKV column split & thin-T8 ballot (`0275` `DENSE_PDL=1`, `0276` `X3LD_MIX8=1`, `0277` `QKV_COLS=1`):** Early Blackwell PDL weight loads (`R1..8`), R1 transpose elimination via narrow QKV column splitting (`-0.60 ms` R1 on BeastLlama, `-0.30 ms` on Plus-Ten), and CTA ballot taking `T8` transpose for thin expert groups in `R9..64` push decode to **`105.4` Code / `68.0` Prose / `140.8` JSON**, **`91.2` Unpruned `6/6` Code**, **`204.1` C=8**, and **`23.07 s` C4**.
  - **Compact 8K workspace (`0270` `PF_ENGRAM_REUSE=2`):** Aliases Engram prefill buffers inside the 8K workspace (`-740 MiB/Spark` BeastLlama, `-488 MiB/Spark` Plus-Ten), raising `GRAPHS_MAX` to `48` with zero `2K` fallbacks.
  - **Arm D `rb-quality` upgrade:** Enables the 8 bit-exact fast decode kernels (`X3LD_EPI+ISSUE+T8+MIX8`, `ATTN_WRITE+FEW`, `ROUTER_WIDE+ROUND+OWN`, `HYBRID_FULL_HISTORY=1`, `ADMIT_COALESCE_MS=3`) while keeping `IX_WP_KERNEL=0`, `SEARCH_FIRST=0`, `COEF_LATE=0` for `100%` bit-exact `T=0` Tool-Eval (`94/93`, `mean_kl = 0.0`).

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
> - **`EXPERT_TOPP=0.85`** (`turbo` and `sprint`, labeled **`expert top-p 0.85`** and shown **hatched `///`** in all charts) prunes low-mass routed experts during decode for `+8-14%` throughput while keeping pure FP8 KV and `20.0/20.0` prompt fidelity. **`PROFILE=quality`** and **`PROFILE=rb-quality`** (shown **solid**) disable pruning completely (`EXPERT_TOPP=""`, full `6/6` routed experts) and win **`#1 OVERALL` on BOTH ReceiptBench `v0.8` boards (`86.853` Shared / `87.956` Full)** and **`#1` Unpruned `6/6`** on SparkModelBench (`72.69`, `12/12`, `91.2` Code).
> - **`PF_DENSE_FP8=1` + `GM_FP8=1` + `RG_TC=1`** apply E4M3/BF16 Tensor Cores only to `>= 1024`-row prefill chunks (all decode and `< 1024`-row batches stay 16-bit/EXL3). Set `PROFILE=strict` for pure FP16/BF16 prefill with zero rebuild.

---

## Official SparkModelBench v2 Results (`TP=2 · 256 GB`, Ranked Protocol 5)

All `v1.5.0` submissions pass **`12/12` quality tasks**, `15/15` decode gates, `24/24` 2-hop needles, `20.0/20.0` Fidelity (`0` non-finite tokens), `cold_cache_verified: true`, unlocked GB10 clocks (`gpu_clock_capped: false`), **`6/6` capabilities (`capabilities.json`)**, and **`4/4` reasoning supplement checks including numeric `reasoning_effort 1..100` (`capability_supplement.json`)** on the exact same un-restarted server (with external telemetry disabled during runs).

### 1. SparkModelBench v2 Standings (`#1` & `#2` Overall, Full `6/6` Features, `12/12` All Profiles)
![SparkModelBench v2 Standings](images/sparkindex_standings.png)

### 2. Staggered C4 (`4 x 16K + 400 tok`, 1s Stagger: `23.07 s` Sprint WR / `23.55 s` Turbo `4.0M`)
![Staggered C4](images/staggered_c4.png)

### 3. Cold Prefill Throughput (`8K -> 256K`: `6,810 tok/s` 128K / `6,705 tok/s` 256K Sprint EXL3 Records)
![Cold Prefill Throughput](images/cold_prefill.png)

### 4. Shared MLA KV Pool Capacity (`4.19M` Pure FP8 KV + Async NVMe Sessions + `-35.7%` Compact Session RAM)
![Shared MLA KV Pool Capacity](images/kv_capacity.png)

### 5. Single-Stream Decode (Protocol 5 15-Prompt Varied Decode + `+23.8%` Code Rename via `COPY_REWRITE=4`)
![Single-Stream Decode](images/decode_single_stream.png)

### 6. Multi-Stream Concurrency Scaling (`206.1` Sprint / `203.6` Turbo `4.0M` / `174.6` Unpruned 6/6 at `C=8`)
![Multi-Stream Concurrency Scaling](images/concurrency_scaling.png)

### 7. Warm Prefix Cache Replay (`8K -> 256K`: `61 ms` / `4.31M tok/s` Sprint, `1.87x` Faster via `CED_CHAT=2` + `CED_FINAL=1`)
![Warm Prefix Cache Replay](images/warm_prefix_replay.png)

### 8. Serving Pillar Breakdown (`32.1/55` Sprint & `32.0/55` Turbo `4.0M` Lead Every `2x DGX Spark` Entry)
![Serving Pillar Breakdown](images/serving_pillars.png)

---

### All `TP=2 · 256 GB` DeepSeek-V4.1-Flash Standings (Scored via live `leaderboard/build.py` on `upstream/main`)

| Rank | Build / Config | Precision / KV / Pool | Total | Qual | Fidel | C4 | PF | Dec | Conc | Code | C=8 Agg | C4 Wall |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **`#1`** | **`ArcFlash v1.6.0`** *(Plus-Ten `2.8bpw` · `sprint` `1.89M` `PF_16K` · **P5 Full 6/6**)* | `2.8 bpw` (`1.30574`) · **FP8 KV · `1.89M`** *(expert top-p `0.85`, open source)* | **`76.92`** | **`24.9`** *(12/12)* | **`20.0`** | **`11.7`** | **`8.6`** | **`6.8`** | **`5.0`** | `100.9` | **`206.1`** | `23.11 s` |
| **`#2`** | **`ArcFlash v1.5.0`** *(Plus-Ten `2.8bpw` · `turbo` `4.0M` + Disk · **P5 Full 6/6**)* | `2.8 bpw` (`1.30574`) · **FP8 KV · `4.0M`** *(expert top-p `0.85`, open source)* | **`76.91`** | **`24.9`** *(12/12)* | **`20.0`** | `11.6` | **`8.6`** | **`6.8`** | **`5.0`** | `102.2` | `203.6` | `23.55 s` |
| `#3` | `ArcFlash v1.5.0` *(Plus-Ten `2.8bpw` · `sprint` `1.89M`, superseded)* | `2.8 bpw` (`1.30574`) · **FP8 KV · `1.89M`** *(superseded by `v1.6.0`)* | `76.63` | `24.6` *(12/12)* | `20.0` | `11.7` | `8.6` | `6.8` | `5.0` | `105.4` | `204.1` | **`23.07 s`** |
| `#4` | Ocean's 12 B.E. | `JANGHT3.0` (`1.3173`) · `524K` KV / `270K` ctx *(30% trim, closed binaries, limited)* | `74.51` | `25.0` *(12/12)* | `19.8` | `10.9` | `8.0` | `6.5` | `4.4` | `94.0` | `173.4` | `26.79 s` |
| `#5` | PLI Labs `megaspeed-honeypot` | `2.8 bpw` (`1.31518`) · FP8 KV · `1.5M` *(expert top-p `0.85`, limited caps)* | `73.51` | `23.2` *(11/12)* | `19.8` | `11.2` | `8.3` | `6.4` | `4.5` | `98.4` | `179.5` | `25.14 s` |
| `#6` | Flare TrellisMX `2.35bpw` DUO | Sub-2.8bpw `2.35 bpw` QAD · native NVFP4 KV *(unverified)* | `73.16` | `24.8` *(12/12)* | `20.0` | `11.1` | `8.9` | `4.6` | `3.8` | `70.7` | `160.1` | `25.75 s` |
| `#7` | `ArcFlash v1.1.0` *(Mia `2.92bpw` · `quality 6/6` · `4.0M`)* | Full `2.92 bpw` · **FP8 KV · `4.0M`** *(**SOLID unpruned 6/6**)* | `73.07` | `24.7` *(12/12)* | `20.0` | `10.6` | `8.2` | `5.4` | `4.1` | `81.1` | `163.5` | `28.64 s` |
| **`#8`** | **`ArcFlash v1.5.0`** *(BeastL `3.00bpw` · `quality 6/6` · `4.0M` + Disk · **P5 Full 6/6**)* | Full `3.00 bpw` 8b (`1.29885`) · **FP8 KV · `4.0M`** *(**SOLID unpruned 6/6**)* | **`72.71`** | `24.2` *(12/12)* | **`20.0`** | `10.6` | `8.2` | **`5.6`** | **`4.2`** | **`91.2`** | **`174.6`** | `28.81 s` |
| `#9` | `knapcio` `ds41-fast` `v0.20.0` | Native MXFP4 `4.25 bpw` *(NVMe expert offload, unverified)* | `71.80` | `22.8` *(11/12)* | `20.0` | `10.7` | `9.3` | `5.3` | `3.8` | `78.9` | `154.7` | `28.09 s` |
| `#10` | BeastLlama `v1.4` (TensorFold) | `3.00 bpw` · *Reduced* 4-bit `fp8-q4` KV · `1.05M` *(unverified)* | `70.99` | `23.7` *(12/12)* | `20.0` | `10.2` | `8.3` | `5.4` | `3.4` | `70.3` | `141.5` | `31.60 s` |
| `#11` | RAD `v0.90.0` | `3.0 bpw` · *Lossy* Coal6 · `264K` ctx *(limited)* | `68.56` | `22.9` *(11/12)* | `19.5` | `8.3` | `6.9` | `5.7` | `5.3` | `88.5` | `212.8` | `56.58 s` |
| `#12` | `christopherowen/spark-ds41f` | Native FP8/BF16 · `262K` ctx cap *(TP=2)* | `54.02` | `20.2` *(11/12)* | `20.0` | `5.0` | `5.8` | `2.1` | `0.8` | `27.5` | `29.0` | `97.07 s` |

---

## Official ReceiptBench `0.4.1` / ReceiptIndex `v0.8` Results (`spark-2x`)

Running **`ArcFlash v1.6.0` (`0001..0283`, `36ebb0c9b72d`)** on **BeastLlama `3.00 bpw`** with **`PROFILE=rb-quality`** (**UNPRUNED `6/6` exact routing (`--routing-exact`)** and **FULL-TILT `4.0M` Pure FP8 MLA KV (zero 4-bit KV)**) takes **`#1 OVERALL` on BOTH the Shared Board (`86.922`) AND Full Board (`88.221`)** with zero `1.0M` compromise (`191.56 ms` staggered gap, `2.41%` spread, `4,681` Cold 32K, `757 ms` TTFT p95), and sets a new **`1.0M` Pure FP8 overall record (`86.970` Shared / `88.306` Full, `110.5` C4 / `140.6` C8)**:

![ReceiptBench v0.8 Standings](images/receiptbench_standings.png)

![ReceiptBench v0.8 Serving & Long-Context Gains](images/receiptbench_pillars.png)

| Board / Pillar | **`ArcFlash v1.6.0` `4.0M` Defaults** *(`4.0M` Pure FP8 `KV_SPLIT=1`, `b3ca3fad`)* | **`ArcFlash v1.6.0` `1.0M` Pure FP8** *(`1.0M` Pure FP8 `KV_SPLIT=0`, `90cc1ca2`)* | Prior `v1.5.0` PR `#29` (`1.0M`) | `#1` Competitor (`BeastLlama v1.4` `#26` · 4-bit KV) |
|---|---:|---:|---:|---:|
| **Shared Board (`ReceiptIndex v0.8`)** | **`#1` `86.922`** | **`86.970`** | `86.853` | `86.809` |
| **Full `bundle/2` (`ReceiptIndex v0.8`)** | **`#1` `88.221`** | **`88.306`** | `87.724` | `86.809` |
| **Quality & Safety** | `62.76` (`94/93` tools) | `62.76` (`94/93` tools) | `62.76` (`94/93`) | `63.36` |
| **Throughput (`C1d / C1a / C4 / C8`)** | `60.68 / 44.54` / **`109.92`** / `138.68` | **`62.04`** / `45.37` / **`110.46`** / **`140.64`** | `61.87 / 44.94 / 107.84 / 139.64` | `~59 / 44 / 106 / 135` |
| **Long Context (`32K Cold / Warm`)** | **`4,681 tok/s`** / `292.2 ms` (`1M` ctx) | **`4,944 tok/s`** / `289.3 ms` (`1M` ctx) | `4,935` / `281.4 ms` | `~4,800` / `290 ms` |
| **Smoothness & Tail (`Stagger / TTFT p95 / C1 p99 / Spread`)** | **`191.56 ms` (WR!)** / **`757.3 ms`** / `45.81 ms` / **`2.41%`** | `219.60 ms` / `774.5 ms` / `46.15 ms` / `2.49%` | `217.1 ms` / `~775 ms` / `45.85 ms` / `3.48%` | `9.35/12` |

- **Verification gates (both runs):** **`level: valid`**, `Signed model lineage: Detected · deepseek-ai/DeepSeek-V4.1-Flash-1214`, **`batch_parity`: `100.00% PASS` (`mean_kl = 0.0`)**, **`vision`: `3/3 VERIFIED`**, **`Fidelity NLL`: `1.642861`**, `0` request errors, `0` truncated streams.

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

## What's New in `v1.6.1` / `v1.6.0` (`0278..0284`, `284` Clean Patches Total)

Five hardware-verified, 100% bit-exact / target-lossless GB10 upgrades are enabled by default in presets, and **`v1.6.1` (`0284-ced-all-slots`, image `d02d492c92ef`) extends native `CED_DEVICE` warm replay to every `PARALLEL=1..16` slot count** (verified bit-exact on GB10 across `PARALLEL=2, 4, 8, 16` with `declines=0` and `4.4x` faster 16K warm chat vs `CED_DEVICE=0`). See [PATCHES.md](PATCHES.md) for the full `0001..0284` inventory.

| Patch | Control | Default Presets | Role & Measured Effect |
|---|---|---|---|
| **`0284`** | Native `PARALLEL=1..16` `CED_DEVICE` (`v1.6.1`) | **All 6 presets** | Extends `ced_reuse.zig` (`State.initWays` + `Cmd.decode`) to every allocated slot count `1..16` (IDs `0..15`), verified bit-exact on GB10 at `PARALLEL=2, 4, 8, 16` (`49-53 ms` vs `216 ms` 16K warm chat, `declines=0`, `0/0` cross-salt leaks). |
| **`0278`** | `COPY_REWRITE=4` | **All 6 presets** | Copy-aware speculative rewrite drafting for code edits & renames (`+23.8%` variable rename `125.8 -> 155.7 tok/s`, `+8.5%` partial refactor, `+6.8%` refactor suite, `0%` fresh overhead, `100%` exact `token_sha256`). |
| **`0279`** | `DRAFT_LEARN=0` *(opt-in)* | Default-OFF | Online draft-feedback runtime (`0` default; hardware-gated flat on GB10). |
| **`0280`** | `PF_EXPERT_PAIR=2` | **`sprint`** | Routed MoE expert pairing during long prefill (`+66.7 tok/s` Cold 256K -> `6,705.4 tok/s`, `+54 tok/s` Cold 128K -> `6,809.6 tok/s`). |
| **`0281`** | `DRAFT_CENSUS=0` *(opt-in)* | Default-OFF | Offline draft census & fitted DSpark runtime (`0` default). |
| **`0282`** | `CED_FINAL=1`, `CED_DEVICE_WAYS=4`, `CED_REPLAY_IMAGE=1` | **All 6 presets** | Final-window device reuse, 4-way GPU companion LRU (`2.4x` faster 4-client 32K rotation), and `-35.7%` compact session replay images (`12.56 -> 8.07 MiB`). |
| **`0283`** | `CED_CHAT=2` | **All 6 presets** | Safe plain-chat admission for `/v1/chat/completions` (`0`=off, `1`=salted only, `2`=salted + isolated public chat, `0` cross-salt leakage): `6.1x-6.2x` faster isolated 16K/64K warm chat (`196-204 ms -> 32-33 ms`) and `1.85x-1.87x` faster SMB Warm 256K (`114-132 ms -> 61-73 ms`). |
| **`rb-quality`** | `PREFILL_DECODE_ROWS=128`, `PREFILL_SHARE=0.50` | **`rb-quality`** | Finer prefill interleaving cuts staggered C4 max gap `-21.9 ms` (`213.4 -> 191.6 ms`) and lifts full-tilt `4.0M` Pure FP8 to `#1` on BOTH ReceiptBench boards (`86.922` Shared / `88.221` Full). |

*Prior `v1.5.0` (`0269..0277`), `v1.4.0` (`0260..0268`), and `v1.3.0` (`0221..0259`) highlights are preserved in [CHANGELOG.md](CHANGELOG.md).*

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
  ./scripts/switch.sh turbo      # everyday 4.0M FP8 KV + async disk, expert top-p 0.85 (76.91 SMB P5, 62 ms warm 256K)
  ./scripts/switch.sh quality    # everyday 4.0M FP8 KV + async disk, UNPRUNED 6/6 exact routing (72.71, 91.2 Code, 73 ms warm 256K)
  ./scripts/switch.sh rb-quality # ReceiptBench FULL 4.0M Pure FP8 bit-exact 6/6 (86.922 #1 Shared / 88.221 #1 Full)
  ./scripts/switch.sh sprint     # peak 1.89M RAM-only PF_16K + PF_EXPERT_PAIR=2 preset (76.92 #1 SMB P5, 6,810 128K, 6,705 256K, 61 ms warm)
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
- `zig/Dockerfile`, `zig/pfdense-table.json`, `zig/patches-upstream/0001..0284`: reproducible Docker build applying all 284 patches onto `ashhart/TensorFold @ 1ce28b9630b8`
- `tools/vision/vision_proxy.py`, `tools/vision/vision_encoder.py`: on-demand worker vision TCP proxy & encoder
- `tools/bench.py`, `tools/validate.py`, `tools/exact.py`, `tools/capability_supplement.py`: verification, benchmarking, and numeric-effort capability supplement tools
- `images/`: 12 publication 2x-retina charts (SparkModelBench v2, ReceiptBench `v0.8`, and the No-Compromise Scorecard, consistent solid-vs-hatched quality convention)
- `PATCHES.md`, `CHANGELOG.md`, `TODO.md`, `CREDITS.md`, `NOTICE`, `licenses/NOTICE.jayleaton`, `LICENSE`: full patch inventory, release history, and Apache-2.0 attribution
