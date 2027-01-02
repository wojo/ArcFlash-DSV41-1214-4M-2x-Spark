# `ArcFlash-DSV41-1214-4M-2x-Spark` (`v1.8.0`)

[![Follow @rwojo on X](https://img.shields.io/badge/Follow_%40rwojo_on_X-000000?style=for-the-badge&logo=x&logoColor=white)](https://x.com/rwojo) [![GitHub @wojo](https://img.shields.io/badge/GitHub-%40wojo-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/wojo)

> [!TIP]
> **Hello, human (and your AI agent)!**
>
> If ArcFlash helps you get more out of your Sparks, I'd appreciate a star on this repo. Follow [@rwojo on X](https://x.com/rwojo) or [@wojo on GitHub](https://github.com/wojo) for benchmarks, CUDA kernel experiments, and new releases.
>
> **Installing ArcFlash with an AI agent?** Point it at [AGENTS.md](AGENTS.md). The guide covers setup and verification on both Sparks, from headless `spark-attic` setup and choosing a model/preset to testing the first reply. It also explains when to stop and ask you.

**ArcFlash v1.8.0 · `#1 OVERALL TP=2` SparkModelBench Protocol 6 (`75.30` SI 2.3 / `75.7` SI 2.4 preview on latest `Enntity/sparkmodelbench` anchors, PR `#336`, `+0.65` vs `RAD v0.102.0 Turbo`, `+3.28` vs matched-quant `PlusTen 1.0.38`; `#1 Unpruned 6/6` BeastLlama `4.0M` `71.90` / `74.0` SI 2.4 PR `#337` merged; Mia `2.92 bpw` `73.15` PR `#338` merged) · New ReceiptBench `0.4.1` Records Across All 3 Checkpoints (`level: valid`, `46/46` PASS, `routing_exact=true`, `1M` ctx, `3/3` vision: BeastLlama `4.0M` Pure FP8 `4,920.5` 32K PF / `265.6 ms` replay / `178.42 ms` stagger WR / `1.0000` parity; Plus-Ten `2.80 bpw` `6/6` `75.05` C1d / `62.28` C1a / `6,021.3` 32K PF `2.16x` vs `PlusTen 1.0.38`; Mia `2.90 bpw` `6/6` `5,505.4` 32K PF `+91.2%` / `259.8 ms` replay `37.9x` faster vs stock Mia `v1.7.2`) · DeepSeek-V4.1-Flash-1214 EXL3 on 2x DGX Spark / GB10 · `338` Clean Patches (`0001..0292`, `0294..0339`, image `3da3aff45295`)**

![ArcFlash v1.8.0 No-Compromise Scorecard](images/no_compromise_scorecard.png)

> ### What's New in `v1.8.0` (`3da3aff45295`, `338` patches `0001..0292, 0294..0339`, `39/39` `exact.py` + `OOD-15` `KL=0.000000` all-off parity)
> - **Tool-Call JSON Key-Order Cache Preservation (`0321`, `TOOL_KEY_ORDER=1`, ArcFlash clean-room):** Remembers model-emitted JSON key serialization order for recent tool calls and restores it when clients resend reordered keys with identical values. Verified live on 2x GB10: reordered tool calls before a 24.5K tool result jump from `0 / 24,583` cached (`4.737 s`) to **`24,576 / 24,583` cached (`99.97%`, `0.207 s`, `22.9x` faster)**.
> - **CED Warm-Replay Triple Upgrade (`0317` `CED_PREFIX=1` + `0327` `L39_PRUNE=1` + `0339` `CED_REPLY_LOGPROBS=1`):** Reuses exact `P = N - 1` consumed prefixes across changed-final-token requests, prunes redundant layer-39 replay work (`-14%` to `-15%` 58.8K warm replay; cuts ReceiptBench 32K warm replay to **`265.6 ms`** on BeastLlama `4.0M` and **`242.2 ms`** on Plus-Ten), and preserves exact CED warm hits on `logprobs: true` requests (`0.00000000` max cold-vs-warm top-20 logprobs delta across `4,697` cached tokens).
> - **Full Lossless Mia `v1.7.0`-`v1.7.2` Backports & Joint Auto Tool Grammar (`0319`, `0323..0334`):** Integrates joint XGrammar structural tags for `tool_choice: auto` + `response_format` JSON schemas (`0319`, `@lxman` Mia `#386`), fast parallel DeepSeek BPE (`0324`, `FAST_BPE=1`), comm-keyed CUDA calibration (`0328`, `CALIB_COMM=1`), Mia `v1.7.2` lookup-bounds / router-row / DSML-recovery fixes (`0330..0332`), and narrow prefill dense GEMM dispatch (`0334`, `PF_DENSE_NARROW=1`), plus `tools/gb10_health.py` and `tools/parity_ood_check.py`.
> - **Sprint Prefill Row Splits (`0313`) + Graph Priming (`GRAPHS_PRIME=1`) & Opt-In Active Prefill Yield (`0337`):** Promotes `PF_SEARCH_SPLIT=all` + `PF_ROUTER_SPLIT=1` + `GRAPHS_PRIME=1` on `PROFILE=sprint` (`KV_SPLIT=0`, lifting 64K/131K cold prefill to `6,920` / `6,900 tok/s`, C4 best `21.16 s`, C=8 `213.92`, and needles `73.51 s`). Adds opt-in `0337` (`PF_YIELD_ACTIVE_ROWS=1024`) cutting synthetic stagger gap **`4.57x`** (`1,248.7 -> 273.4 ms`) and ReceiptBench `sprint` stagger **`1.88x`** (`1,267.8 -> 674.3 ms`) while holding `5,995-6,021 tok/s` solo 32K prefill.
> - **Auto-Headroom Guardrail & Live Memory Telemetry (`AUTO_HEADROOM_GUARDRAIL=1`, `0322` `HOST_MEMORY=1`):** Protects non-attic and desktop-GUI Sparks from big-image vision OOMs by stepping non-explicit `4.0M` `POOL_TOKENS` down cleanly (`2.0M` / `1.5M` / `1.0M`) while leaving headless `spark-attic` rigs (`>= 114 GiB` pre-boot) completely untouched at full `4.0M`.
>
> ### Verified Official `v1.8.0` Results (`338` patches `0001..0292, 0294..0339`, `SESSION_DISK=0`, `VISION=1`)
> - **SparkModelBench Protocol 6 (`TP=2 · 256 GB`, latest `Enntity/sparkmodelbench` anchors, `6/6 + 4/4` Features, `#281` `8/8`+`8/8` Decode Fidelity):**
>   - **`#1 OVERALL TP=2` (`Plus-Ten 2.80 bpw` `sprint`, PR `#336`, `12/12` Q): SparkIndex 2.3 = `75.30` (`75.2950`, `+0.65` vs `RAD v0.102.0 Turbo` `74.64`, `+3.28` vs matched-quant `PlusTen 1.0.38` `72.02`), SparkIndex 2.4 preview = `75.7` (`#1`), `30.8/55` serving pillars, `107.02` code / `71.50` prose / `136.07` struct, `21.72 s` med / `21.16 s` best C4, `6,920` 64K / `6,900` 131K cold PF, `213.92` C=8, `24/24` needles in `73.51 s` (`3.15x` faster than `PlusTen 1.0.38` `231.88 s`).**
>   - **`#1 Unpruned 6/6 TP=2` (`BeastLlama 3.00 bpw` `quality` `4.0M` Pure FP8, PR `#337` merged via `#341`, `12/12` Q): `71.90` SI 2.3 / `74.0` SI 2.4 preview (`+0.95` vs `v1.5.0`, `+1.80` vs `knapcio ds41-fast v0.20.0` `70.10`, `+2.46` vs `BeastLlama v1.5` `69.44`), `20.0` Fidelity, `5,659` peak PF, `28.12 s` C4 (`0.97 s` gap), `194.43` C=8.**
>   - **Matched-Quant Mia `2.92 bpw` `sprint` (PR `#338` merged via `#341`): `73.15` SI 2.3 / `73.8` SI 2.4 preview, `30.2/55` serving pillars, `6,652` peak PF, `22.85 s` C4 (vs stock Mia `v1.7.2` `47.90 s`), `212.93` C=8 (vs `128.1`), `85.51 s` needles (vs `306.4 s`).**
> - **ReceiptBench `0.4.1` / `v0.8` (`spark-2x`, all `level: valid`, `46/46` PASS, `routing_exact=true`, `pruning_flags=[]`, `3/3` vision, `1,048,528` native ctx):**
>   - **BeastLlama `3.00 bpw` `4.0M` Pure FP8 `rb-quality` (`c88f27f0`):** **`4,920.5 tok/s` 32K cold PF (`+9.8%` vs `v1.7.0`)**, **`265.6 ms` (`21.98x`) 32K warm replay**, **`178.42 ms` stagger gap (WR)**, `63.58` C1d, `51.16` C1a, `116.74` C4, `148.28` C8, `1.642861` NLL, `94/93` Tool-Eval, **`1.0000` parity**.
>   - **Plus-Ten `2.80 bpw` `sprint` exact `6/6` (`dec5e580`):** **`75.05` C1d (`+10.2%` vs matched-quant `PlusTen 1.0.38` `68.08`)**, **`62.28` C1a (`+10.9%` vs `56.15`)**, **`129.36` C4 (`+0.7%`)**, **`6,021.3` 32K cold PF (`2.16x` vs `2,786.2`)**, **`242.2 ms` warm replay (`3.07x` vs `743.0 ms`)**, **`1.643391` NLL**, `91.0` tools (`92/91`), **`1.0000` parity**. *(With opt-in `0337` `PF_YIELD_ACTIVE_ROWS=1024`, `1b3d9fb9`: `75.60` C1d, `130.60` C4, `165.84` C8, **`674.3 ms` stagger `2.22x` smoother than `PlusTen 1.0.38`**, `92.0` tools.)*
>   - **Mia `2.90 bpw` `sprint` exact `6/6` (`3436dc92`):** **`5,505.4` 32K cold PF (`+91.2%` vs stock Mia `v1.7.2`)**, **`259.8 ms` warm replay (`37.9x` faster than Mia `9,838.4 ms`)**, **`154.64` C8 (`+24.3%`)**, `70.62` C1d, `57.88` C1a, `123.98` C4, `92.0` tools (`90/92`).
>
> ### Our Goal & Quality-First Ethos
> **Push 2x NVIDIA DGX Spark (GB10) running DeepSeek-V4.1-Flash-1214 to `#1` on BOTH community leaderboards while staying 100% open source and honest about every precision trade-off: pure FP8 MLA KV (zero 4-bit `fp8-q4` or FP4 KV), zero Coal4/Coal6 shortcuts, full unpruned `6/6` exact-routing presets, simultaneous active GPU vision, `1M` native context, full numeric `reasoning_effort` (`1..100`), and `100%` batch-invariant arithmetic (`mean_kl = 0.0`) across `BeastLlama 3.00 bpw`, `Plus-Ten 2.8 bpw`, and `Mia 2.92 bpw` on a single unified Docker image.**

### Opt-In `v1.8.0` Switches & Research Controls (Default Off)

All hardware-proven defaults resolve automatically per profile in `scripts/config.sh` (`v170_defaults()` + `v180_defaults()`). Opt-in switches stay `0`/unset by default and can be toggled cleanly at launch without rebuilding `3da3aff45295`:

- **New in `v1.8.0` (`0316..0339`):** `PF_YIELD_ACTIVE_ROWS=1024` (`0337`, active-decode-aware prefill yield for `KV_SPLIT=0` `sprint`: `4.57x` synthetic / `1.88x` RB stagger cut while holding `6,000+` solo 32K prefill), `BLOCK_VERIFY=1` (`0316`, `@micachi` TensorFold `#12630` lossless `T > 0` block verify, optional pairing with `0325` `DRAFT_TEMP_SCALE_TOPK=0.88` / `DRAFT_TEMP_FLOOR=0.7` for C1-heavy sampled workloads), `ROCE_WFE=1` (`0323`, `aarch64` `WFET` doorbell parking), `ENGRAM_ASYNC=1` (`0326`, persistent multi-lane `io_uring` Engram pool for cold NVMe), `ENGRAM_IDLE_TRIM_S=300` (`0322`, idle Engram page reclaim), `CORPUS_SUFFIX=1` (`0318`, single-tenant volatile cross-request copy drafting, strictly `0` on benchmarks), `COPY_ADAPT=1` (`0320`), `COPY_PREDICT=1` (`0329`), `TOOL_NAME_ALIAS=1` (`0333`), `FIRST_VERIFY_ROWS=1|2` (`0335`), `MAX_DRAFT_B6`/`B8` (`0336`), `STREAM_GROUP=1` (`0338`), `TAIL_TIMING=1` (`0317`).
- **Carried from `v1.7.0` / `v1.7.1`:** `THINKINGLESS_PATH=/path/to/adapter` + `THINKINGLESS_SCALE=1.0` (`0312`, zero-training WSP / PEFT steering, `@maybegrim` #4; see [THINKINGLESS.md](THINKINGLESS.md)), `ENGRAM_BULK=16` (`0314`), `PF_IX=1` (`0315`), `PAGE_SORT=1` (`0301`, GB10 2 MiB VMM page-kind sorting for 64 KiB kernels / R595), `LOOP_GUARD_STOP=1`, `IDX_ROWS=1|2` (`0298`), `VERIFY40=1` (`0302`), `IDX_BLK8=1|2` (`0303`), `IDX_DIRECT=1` (`0304`), `PREFILL_LONG_512=1` / `PREFILL_PACE2=1` (`0307`), `FRONT_SPLIT=mhc|wkv` (`0287`), `GAP=1` (`0286`), `DENSE_K12_W8=1` (`0290`), `ENGRAM_OFF_PLAN=1` (`0285`). See [PATCHES.md](PATCHES.md) and [CREDITS.md](CREDITS.md).

### Standing on Giant Shoulders (Base Recipe & Full Upstream Credits)

This repository is derived directly from **[`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks)** (`v1.5.2`-`v1.7.2` orchestration, `start.sh`/`stop.sh`/`scripts/`, vision sidecar, `2.92 bpw` EXL3 checkpoints, `tools/gb10_health.py`, `tools/parity_ood_check.py`, and community PRs), combined with:

- **[`ashhart/TensorFold`](https://github.com/ashhart/TensorFold)** (`1ce28b9630b8`): Native Zig + CUDA inference engine, DSpark speculative drafting, MLA paged KV, RoCE v2 TP, Engram streaming, and upstream patches (`ajbmachon`, `npushkarev`, `ashhart`, `Joshua Warren`, `@micachi` `#12630`/`#12631`).
- **[`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark)** (`5e5598003aba`, `0001..0147` + `zig/pfdense-table.json`): The `64,575`-line `PF_8K` CUDA/FP8 prefill & RoCE optimization stack (plus `Haki0x`, `unpopulist/TensorPop`, `kindlingai`, and `b12x`/RoCEnante; verbatim notice in [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton)).
- **[PLI Labs (`ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2`)](https://github.com/ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2)**: Upstream kernel and runtime optimizations adapted and extended across `0197..0200` and `0204..0219`.
- **`ds41-fast` (MIT):** Architectural inspiration for row-owned encoder attention (`CQSP-64` Stage A+B, `0255`/`0256`) and MIT page-sort headers (`0301`).
- **Three Supported High-Fidelity Checkpoints on One Image:**
  - **[`randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama`](https://huggingface.co/randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama)** (`v1.0` MIT, `3.00 bpw`, 8-bit `lm_head`/shared/dense, **`1.29885` short NLL**): Best accuracy and tool calling, unlocked at full speed via `k2=16` `.lanes` (`0180+0181+0191`) + `DS_HEAD2` `k2=16` (`0218`/`0249`) + `SHARED16_DUAL` (`0273`).
  - **[`Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw`](https://huggingface.co/Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw)** (`2.8 bpw`, **`1.30574` short NLL**, tighter than `2.92bpw` `1.30857`): Fastest overall throughput (`6,920 tok/s` 64K / `6,900` 131K, `21.72 s` C4, `213.92` C=8), unlocked via 4-bit `K2=8` `PF_DENSE_FP8` (`0215`).
  - **[`Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw`](https://huggingface.co/Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw)** (`2.92 bpw`, `1.30857` short NLL, stock & DERISKED).
- **Community PR contributors ported from MiaAI-Lab, TensorFold, and ArcFlash:** `@volfco`, `@lxman`, `@micachi`, `@mbicz`, `@maybegrim`, `@totallyareaa`, `@matias-casal`, `@plotarmordev`, `@npushkarev`, `@zurih` / `@jcartu` (MIT), `@aliasocracy` / Hyperflare, `@Xza85hrf`, `ProprietaryLegal`, `hackenschere`, `Joshua Warren`, `olivierzach`, `alessio-ds`, `NguyenPhan2810`, `m4rcde`, `krunkosaurus`, `NiloLemos`, `ajbmachon`, and `MiaAI-Lab`.

Full Apache-2.0 attribution, license texts, and patch-by-patch history live in [`CREDITS.md`](CREDITS.md), [`NOTICE`](NOTICE), [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton), [`PATCHES.md`](PATCHES.md), and [`CHANGELOG.md`](CHANGELOG.md).

---

## Design Philosophy & Built-In Presets (`turbo` / `quality` / `rb-quality` / `sprint` / `balanced` / `strict`)

All presets share the same pure-FP8-KV, zero-Coal4/Coal6 serving core (`338` stacked patches `0001..0292` and `0294..0339`, image `3da3aff45295`):

- **Zero 4-bit `fp8-q4` / FP4 KV & zero Coal4/Coal6 approximations:** Everyday `turbo` / `quality` presets serve a full **`4,194,304`-token pure FP8 MLA KV pool** (`KV_SPLIT=1` + `KV_SPLIT_COMPACT=1`, `1M` per request or `524K/slot` across `8` live slots, plus `KV_MIRROR=16384`, `SESSION_DISK=1`, `SESSION_ASYNC=1`, `SESSION_RAM_MIB=128`, `SESSION_DISK_KEEP=2`) with active on-demand GPU vision.
- **No quality below Mia `2.92 bpw` (`1.30857` short NLL):** All three supported checkpoints score **`20.0 / 20.0` Fidelity**, `24 / 24` 2-hop needles (`16K-128K`), and `0` non-finite tokens: **BeastLlama `3.00 bpw`** (`+0.0033` short / `+0.0042` 32K Delta-NLL, `#1` EXL3 fidelity), **Plus-Ten `2.8 bpw`** (`+0.0102` short / `+0.0073` 32K, cleaner than Mia `2.92bpw`), and **Mia `2.92 bpw`** (`+0.0131` short / `+0.0062` 32K).
- **Verified `v1.8.0` bit-exact GB10 cache, prefill, grammar & scheduler wins (`0316..0339` stacked on `0001..0315`):**
  - **22.9x Tool-Call Key-Order Cache Preservation (`0321` `TOOL_KEY_ORDER=1`) + Joint Auto Tool Grammar (`0319`):** Prevents prefix cache busting when clients re-serialize tool-call JSON keys (`0 -> 24,576 / 24,583` cached, `4.737 s -> 0.207 s`), and supports `tool_choice: auto` combined with `response_format` JSON schemas.
  - **CED Prefix + L39 Prune + Reply Logprobs (`0317` `CED_PREFIX=1`, `0327` `L39_PRUNE=1`, `0339` `CED_REPLY_LOGPROBS=1`):** Cuts warm prefix replay latency by `-14%` to `-15%` (`265.6 ms` BeastLlama `4.0M`, `242.2 ms` Plus-Ten, `59 ms` / `4.43M tok/s` at 256K) and preserves exact warm CED hits on `logprobs: true` requests (`0.00000000` top-20 logprob delta).
  - **Mia `v1.7.0`-`v1.7.2` Backports (`0324` `FAST_BPE=1`, `0328` `CALIB_COMM=1`, `0330..0332` bounds/alignment/DSML fixes, `0334` `PF_DENSE_NARROW=1`) + Sprint Row Splits (`0313`) + `GRAPHS_PRIME=1`:** Accelerates short prompt tails, replay chunks, and cold prefill (`5,797` 8K / `6,920` 64K / `6,900` 131K on Plus-Ten `sprint`; `4,920.5` 32K on BeastLlama `4.0M` `+9.8%` vs `v1.7.0`).
  - **Carries Forward Every `v1.7.0`/`v1.7.1` Winner:** Full-vocab GPU DSpark Markov (`0308`), `GM_FIXED=1`, `0299` `DRAFT_TOPK=1` + `CHOOSE=par`, `0288`/`0292` `PACK12=both` + `PACK12_L2PF_F=1`, `0310`/`0311` `L2PF_O_LATE=1` + `REINDEX_FIRST=1` + `BUS_PIECES=4` + `BUS_LEAD_US=18` (`6/10.75/200` on `quality`/`rb-quality`), `0294`/`0297`/`0305`/`0306` structured/grammar/chained/dot copy drafting, `0309` unoffered DSML tool parser, `0312` opt-in Thinkingless WSP steering, and `AUTO_HEADROOM_GUARDRAIL=1`.

### Built-In Presets (`./scripts/switch.sh <profile>`)

Switch profiles cleanly in one command with `./scripts/switch.sh <turbo|quality|rb-quality|sprint|balanced|strict>` (zero image rebuild):

| Profile | Routing / KV / Sessions | Verified Official `v1.8.0` Score | Best For |
|---|---|---:|---|
| **`sprint`** | `expert top-p 0.85` · `1.89M` FP8 KV (`PF_16K=1` + `PF_KEEP_WS=1` + `PF_SEARCH_SPLIT=all` + `PF_ROUTER_SPLIT=1` + `GRAPHS_PRIME=1`) | **`75.30` SI 2.3 / `75.7` SI 2.4 (`#1 OVERALL TP=2`!)** *(SMB P6 `#336` · `12/12` Q · `30.8/55` serving · `6,920` 64K · `21.72 s` C4 · `213.92` C=8 · `73.51 s` needles)* | Peak EXL3 prefill, decode & serving throughput (add `PF_YIELD_ACTIVE_ROWS=1024` for `2.2x` smoother interactive stagger) |
| **`turbo`** *(default)* | `expert top-p 0.85` · **`4.0M` FP8 KV + Async Disk** | **`4.0M` Everyday Speed** *(carries `v1.5.0` `74.83` `#2` baseline + all `v1.7.0`/`v1.8.0` Markov, L2PF, `TOOL_KEY_ORDER=1`, `CED_PREFIX=1`, `L39_PRUNE=1`, `PF_DENSE_NARROW=1` wins)* | Everyday multi-agent coding + `4.0M` context + async disk sessions |
| **`quality`** | **Unpruned 6/6** · **`4.0M` FP8 KV + Async Disk** | **`71.90` SI 2.3 / `74.0` SI 2.4 (`#1 Unpruned 6/6 TP=2`!)** *(SMB P6 `#337` merged · `12/12` Q · `20.0` F · `5,659` PF · `28.12 s` C4 · `194.43` C=8)* | Maximum accuracy, zero expert pruning, full `4.0M` persistence |
| **`rb-quality`** | **Unpruned 6/6** · **Pure FP8 KV · Bit-Exact Logits** | **ReceiptBench `0.4.1` `level: valid` (`46/46` PASS, `4.0M`!)** *(`4,920.5` 32K PF `+9.8%` · `265.6 ms` replay · **`178.42 ms` stagger WR** · `63.58` C1d · `51.16` C1a · `116.74` C4 · `148.28` C8 · `94/93` tools · `1.642861` NLL · `1.0000` parity)* | Bit-exact `T=0` tool-calling & ultra-smooth tail latency |
| **`balanced`** | `expert top-p 0.90` · `4.0M` FP8 KV + Async Disk | *middle ground* | Light expert pruning (`expert top-p 0.90`) |
| **`strict`** | **Unpruned 6/6** · **Pure FP16/BF16 Prefill** | *zero-FP8 prefill* | Strict BF16/FP16 prefill parity |

![Prompt Fidelity Delta NLL](images/fidelity_delta_nll.png)

> **Full precision disclosure (why our charts hatch pruned / reduced builds):**
> - **`EXPERT_TOPP=0.85`** (`turbo` and `sprint`, labeled **`expert top-p 0.85`** and shown **hatched `///`** in all charts) prunes low-mass routed experts during decode for `+8-14%` throughput while keeping pure FP8 KV and `20.0/20.0` prompt fidelity. **`PROFILE=quality`** and **`PROFILE=rb-quality`** (shown **solid**) disable pruning completely (`EXPERT_TOPP=""`, full `6/6` routed experts), pass ReceiptBench `0.4.1` `level: valid` (`46/46` checks, `routing_exact=true`, `1.642861` NLL, `94/93` tools) on full `4.0M` Pure FP8 KV, and hold `#1` Unpruned `6/6` on SparkModelBench (`71.90` SI 2.3 / `74.0` SI 2.4, `12/12` Q).
> - **`PF_DENSE_FP8=1` + `GM_FP8=1` + `RG_TC=1`** apply E4M3/BF16 Tensor Cores only to `>= 1024`-row prefill chunks (all decode and `< 1024`-row batches stay 16-bit/EXL3). Set `PROFILE=strict` for pure FP16/BF16 prefill with zero rebuild.

---

## Official SparkModelBench Protocol 6 Results (`TP=2 · 256 GB`)

All three `v1.8.0` Protocol 6 runs (`SESSION_DISK=0`, `CORPUS_SUFFIX=0`, `VISION=1`) pass `20.0/20.0` Fidelity (`0` non-finite tokens), `24/24` 2-hop needles, `cold_cache_verified: true`, unlocked GB10 clocks (`gpu_clock_capped: false`), **`6/6` capabilities (`capabilities.json`)**, **`4/4` reasoning supplement checks including numeric `reasoning_effort 1..100` (`capability_supplement.json`)**, and **`#281` `generation_supplement.json` decode-fidelity capture (`8/8` serial + `8/8` four-client pairs, `0` warnings)** on the exact same un-restarted server. All standings below are scored on the **exact same latest `Enntity/sparkmodelbench` anchors** (`leaderboard/build.py`).

### 1. SparkModelBench Standings (`#1` SparkIndex 2.3 at `75.30` & `#1` SparkIndex 2.4 at `75.7`, `+3.28` vs Matched-Quant `PlusTen 1.0.38`)
![SparkModelBench Standings](images/sparkindex_standings.png)

### 2. Staggered C4 (`4 x 16K + 400 tok`, 1s Stagger: `21.72 s` med / `21.16 s` best Sprint WR, `22.85 s` Mia, `28.12 s` BeastLlama `6/6`)
![Staggered C4](images/staggered_c4.png)

### 3. Cold Prefill Throughput (`8K -> 256K`: `5,797` 8K, `6,778` 32K, `6,920` 64K, `6,900` 131K, `6,770` 262K; `+42%` over `PlusTen 1.0.38`)
![Cold Prefill Throughput](images/cold_prefill.png)

### 4. Shared MLA KV Pool Capacity (`4.19M` Pure FP8 KV + Async NVMe Sessions + `AUTO_HEADROOM_GUARDRAIL`)
![Shared MLA KV Pool Capacity](images/kv_capacity.png)

### 5. Single-Stream Decode (`107.0` Code / `71.5` Prose / `136.1` Struct on Plus-Ten; `102.8 / 69.1 / 132.1` on Mia; `84.9 / 56.4 / 113.7` Unpruned `6/6`)
![Single-Stream Decode](images/decode_single_stream.png)

### 6. Multi-Stream Concurrency Scaling (`213.9` C=8 Plus-Ten, `212.9` C=8 Mia, `194.4` C=8 Unpruned `6/6` BeastLlama `4.0M`)
![Multi-Stream Concurrency Scaling](images/concurrency_scaling.png)

### 7. Warm Prefix Cache Replay (`8K -> 256K`: `59 ms` / `4.43M tok/s` at 256K, `45 ms` / `180K tok/s` at 8K)
![Warm Prefix Cache Replay](images/warm_prefix_replay.png)

### 8. Serving Pillar Breakdown (`30.8/55` Plus-Ten Sprint & `30.2/55` Mia Sprint Lead Every `2x DGX Spark` Entry)
![Serving Pillar Breakdown](images/serving_pillars.png)

---

### All `TP=2 · 256 GB` DeepSeek-V4.1-Flash Standings (Scored on Identical Latest `Enntity/sparkmodelbench` Anchors)

| Rank | Build / Config | Precision / KV / Pool | SI 2.3 | SI 2.4* | Qual | Fidel | C4 | PF | Dec | Conc | Code | C=8 Agg | C4 Wall |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **`#1`** | **`ArcFlash v1.8.0`** *(Plus-Ten `2.80bpw` · `sprint` `1.89M` · **P6 PR `#336`**)* | `2.80 bpw` (`1.30574`) · **FP8 KV · `1.89M`** *(expert top-p `0.85`, open source)* | **`75.30`** | **`75.7`** | `24.5` *(12/12)* | **`20.0`** | **`11.2`** | **`8.7`** | **`6.8`** | `4.1` | **`107.0`** | **`213.9`** | **`21.72 s`** |
| `#2` | `ArcFlash v1.5.0` *(Plus-Ten `2.80bpw` · `turbo` `4.0M` + Disk · P5)* | `2.80 bpw` (`1.30574`) · **FP8 KV · `4.0M`** *(expert top-p `0.85`)* | `74.83` | `75.4` | `24.9` *(12/12)* | `20.0` | `10.8` | `8.6` | `6.6` | `3.9` | `102.2` | `203.6` | `23.55 s` |
| `#3` | `ArcFlash v1.6.0` *(Plus-Ten `2.80bpw` · `sprint` `1.89M` · P5)* | `2.80 bpw` (`1.30574`) · **FP8 KV · `1.89M`** *(superseded by `v1.8.0`)* | `74.83` | `75.6` | `24.9` *(12/12)* | `20.0` | `10.9` | `8.6` | `6.6` | `3.9` | `100.9` | `206.1` | `23.11 s` |
| `#4` | RAD `v0.102.0` Turbo *(P5)* | Pruned · `19.8` fidelity | `74.64` | `75.6` | `25.0` *(12/12)* | `19.8` | `10.5` | `8.7` | `6.0` | `4.6` | `84.1` | `248.8` | `25.01 s` |
| `#5` | RAD `v0.102.0` Quality *(P5)* | `19.8` fidelity | `73.51` | `75.0` | `24.9` *(12/12)* | `19.8` | `10.4` | `8.7` | `5.7` | `4.0` | `74.7` | `216.9` | `25.84 s` |
| **`#6`** | **`ArcFlash v1.8.0`** *(Mia `2.92bpw` · `sprint` `1.89M` · **P6 PR `#338` merged**)* | `2.92 bpw` (`1.30858`) · **FP8 KV · `1.89M`** *(expert top-p `0.85`)* | **`73.15`** | `73.8` | `23.0` *(11/12)* | **`20.0`** | **`11.0`** | **`8.7`** | `6.5` | `4.0` | `102.8` | `212.9` | **`22.85 s`** |
| `#7` | Ocean's 12 `3bpw` *(P5)* | `524K` KV / `270K` ctx *(30% trim, closed binaries)* | `72.62` | `67.4` | `24.9` *(12/12)* | `19.8` | `10.2` | `7.9` | `6.4` | `3.4` | `94.1` | `173.4` | `26.79 s` |
| `#8` | PlusTen `1.0.38` *(Same `2.80bpw` weights · P6 PR `#335`)* | `2.80 bpw` · *Reduced* FP8/FP4 KV (`other-reduced`, same 2x rig) | `72.02` | n/a | `24.1` *(12/12)* | `20.0` | `9.6` | `7.6` | `6.2` | `4.5` | `91.9` | `196.4` | `29.63 s` |
| **`#9`** | **`ArcFlash v1.8.0`** *(BeastL `3.00bpw` · `quality 6/6` `4.0M` · **P6 PR `#337` merged**)* | Full `3.00 bpw` 8b (`1.29885`) · **FP8 KV · `4.0M`** *(**SOLID unpruned 6/6**)* | **`71.90`** | **`74.0`** | `24.6` *(12/12)* | **`20.0`** | `10.0` | `8.2` | `5.4` | `3.6` | `84.9` | **`194.4`** | `28.12 s` |
| `#10` | PLI Labs honeypot *(P5)* | `2.80 bpw` · FP8 KV · `1.50M` | `71.61` | `69.9` | `23.2` *(11/12)* | `19.8` | `10.5` | `8.2` | `6.3` | `3.5` | `98.4` | `179.5` | `25.14 s` |
| `#11` | `knapcio` `ds41-fast` `v0.20.0` | Native MXFP4 `4.25 bpw` *(Unpruned 6/6, NVMe offload)* | `70.10` | `72.5` | `22.8` *(11/12)* | `20.0` | `10.0` | `9.2` | `5.2` | `2.9` | `78.9` | `154.7` | `28.09 s` |
| `#12` | BeastLlama `v1.5` Standard *(P5)* | `3.00 bpw` · *Reduced* 4-bit `fp8-q4` KV | `69.44` | `73.1` | `23.7` *(12/12)* | `20.0` | `9.6` | `8.2` | `5.3` | `2.7` | `73.4` | `140.4` | `31.57 s` |

*\*SI 2.4 scores are pre-review (`Enntity/sparkmodelbench` `leaderboard/build.py`); all `v1.8.0` Protocol 6 runs include full `#281` `generation_supplement.json` (`8/8` serial + `8/8` four-client usable pairs).*

---

## Official ReceiptBench `0.4.1` Results (`spark-2x`, Matched-Quant & `4.0M` Pure FP8 KV)

Every `ArcFlash v1.8.0` ReceiptBench `0.4.1` bundle below passes **`level: valid` (`46/46` checks PASS, `routing_exact=true`, `pruning_flags=[]`, `0` errors, `3/3` vision, `1,048,528` native context)** with **100% Pure FP8 MLA KV** (zero FP4/4-bit KV):

![ReceiptBench 0.4.1 Matched-Quant & 4.0M Progression](images/receiptbench_standings.png)

![ReceiptBench 0.4.1 Serving & Tail-Latency Gains](images/receiptbench_pillars.png)

### 1. Full `4.0M` Pure FP8 Progression (`BeastLlama 3.00 bpw`, `PROFILE=rb-quality`, Unpruned `6/6`)

| Measured Metric (`4.0M` Pure FP8 `KV_SPLIT=1`, 6/6 Exact) | **`ArcFlash v1.8.0` (`c88f27f0`, `1d41c4f73d43`)** | `ArcFlash v1.7.0` (`bb0d167a`, HF `#31`) | `ArcFlash v1.6.0` (live `#30`, `b3ca3fad`) |
|---|---:|---:|---:|
| **Validation & Routing** | **`level: valid` (`46/46` PASS, `routing_exact=true`)** | `level: valid` (`22/22` PASS) | `level: valid` (`86.922` Shared / `88.221` Full) |
| **32K Cold Prefill** | **`4,920.5 tok/s` (`+9.8%` vs `v1.7.0`)** | `4,481.0 tok/s` | `4,681.0 tok/s` |
| **32K Warm Prefix Replay TTFT** | **`265.6 ms` (`21.98x`, `-16.6 ms` vs `v1.7.0`)** | `282.2 ms` (`22.72x`) | `292.2 ms` |
| **Staggered `4x16K` Max Gap** | **`178.42 ms` (All-Time WR)** | `183.73 ms` | `191.56 ms` |
| **`c1_draftable_toks` (C1d) / `c1_adversarial_toks` (C1a)** | `63.58` / `51.16 tok/s` | `63.77` / `51.33 tok/s` | `60.68` / `44.54 tok/s` |
| **`c4_agg_toks` (C4) / `c8_agg_toks` (C8)** | `116.74` / **`148.28 tok/s`** | `120.14` / `148.08 tok/s` | `109.92` / `138.68 tok/s` |
| **TTFT p50 / p95** | **`310.0 ms` / `769.2 ms`** | `325.0 ms` / `790.0 ms` | `328.0 ms` / `757.3 ms` |
| **Tool-Eval Hard (`think` / `no_think`)** | **`94 / 93`** | **`94 / 93`** | `94 / 93` |
| **Fidelity NLL / C8-vs-C1 Parity / Vision / Ctx** | **`1.642861` / `1.0000` / `3/3` / `1,048,528`** | `1.642861` / `1.0000` / `3/3` / `1,048,528` | `1.642861` / `1.0000` / `3/3` / `1M` |

### 2. Direct Matched-Quant Apples-to-Apples (`spark-2x`, Same Checkpoints, Same 2x DGX Spark Hardware)

| Measured Metric (`level: valid`) | **`ArcFlash v1.8.0` Plus-Ten `2.80`** (`dec5e580`, 6/6, Pure FP8) | **`ArcFlash v1.8.0` + `0337` Yield** (`1b3d9fb9`, 6/6, `PF_YIELD=1024`) | `PlusTen 1.0.38` (`03dde86d`, HF `#35`, 6/6, FP8/FP4 KV) | **`ArcFlash v1.8.0` Mia `2.90`** (`3436dc92`, 6/6, Pure FP8) | Stock Mia `v1.7.2` (`02e7c09e`, stock `top-p 0.85`, `P=4`) |
|---|---:|---:|---:|---:|---:|
| **`c1_draftable_toks` (C1d)** | **`75.05`** (`+10.2%`) | **`75.60`** (`+11.0%`) | `68.08` | `70.62` *(6/6 exact)* | `75.28` *(pruned 0.85)* |
| **`c1_adversarial_toks` (C1a)** | **`62.28`** (`+10.9%`) | `61.03` | `56.15` | `57.88` *(6/6 exact)* | `59.03` *(pruned 0.85)* |
| **`c4_agg_toks` (C4)** | **`129.36`** (`+0.7%`) | **`130.60`** (`+1.7%`) | `128.40` | `123.98` *(6/6 exact)* | `124.18` *(pruned 0.85)* |
| **`c8_agg_toks` (C8)** | `162.60` | `165.84` | **`169.20`** | **`154.64`** (`+24.3%`) | `124.40` (`P=4` cap) |
| **32K Cold Prefill (tok/s)** | **`6,021.3`** (**`2.16x`**) | **`5,995.1`** (**`2.15x`**) | `2,786.2` | **`5,505.4`** (**`+91.2%`**) | `2,879.8` |
| **32K Warm Prefix Replay TTFT** | **`242.2 ms`** (**`3.07x`**) | **`248.9 ms`** (**`2.99x`**) | `743.0 ms` | **`259.8 ms`** (**`37.9x`**) | `9,838.4 ms` (`0%` reuse) |
| **Staggered `4x16K` Max Gap** | **`1,267.8 ms`** | **`674.3 ms`** (**`2.22x`**) | `1,497.9 ms` | `1,314.1 ms` | `319.9 ms` (`TTFT p95 9.76 s`) |
| **Fidelity NLL / Tool-Eval / Parity** | **`1.643391` / `91.0` / `1.0000`** | **`1.6434` / `92.0`** | `1.6505` / `90.0` | **`1.721041` / `92.0`** | `n/a (pruned)` / `92.0` |

---

## Verified `4.0M` Pure FP8 KV + `PF_8K` + Simultaneous Active GPU Vision Stress Proof

A `4,194,304`-token pure FP8 MLA KV pool (`KV_SPLIT=1`) with `PF_8K=1` (`8064`-row prefill) and on-demand worker GPU vision runs tightly on dedicated `2x 128 GB` DGX Sparks. **`PF_ENGRAM_REUSE=2` (`0270`)** cuts 8K workspace memory by `740 MiB/Spark`, allowing `GRAPHS_MAX=48` on `quality` and `rb-quality` alongside `PF_WS_FLOOR_GIB=1.4`, `GRAPHS_PRIME=1`, `ENC_CQSP64_START=4`, `SESSION_RAM_MIB=128`, `MEMGUARD_GIB=1.0`, and `MEMGUARD_HARD_GIB=0.65`.

> **Required for full `4.0M` BeastLlama (`quality` / `rb-quality`):** Run both Sparks **headless (no desktop GUI)** with **[`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic) (`v0.1.9+`)** enabled (`SPARK_ATTIC=auto`). `spark-attic` hosts `~1.91 GiB` of the `4.14 GiB` `4.0M` KV pool in its dedicated carveout, leaving **`6.5-7.2 GiB` `MemAvailable`** at boot (`5.3+ GiB` worst serving point) with zero `2K` prefill fallbacks and headroom for active GPU Vision. Headless + `spark-attic` is also strongly recommended for `Plus-Ten` `turbo 4.0M`.

| Live Stress Test (`4.0M` Pure FP8 KV · `PF_8K=1`) | Load / Race Condition | Result | Min `MemAvailable` (Rank 0 / Rank 1) |
|---|---|---|---|
| **Worst-Case `1M` + Mid-Flight Vision Race** | `1,004,564`-tok prompt on `PF_8K` + forced GPU Vision wakeup at `t+15s` | **PASS** (`2/2` passkeys + `1/1` Vision `19.5 s` accurate; auto-stepped to `2K` while Vision warm, auto-returned to `PF_8K` on unload) | **`3.34 GiB / 2.22 GiB`** |
| **Full `4.0M` Pool Saturation + `2x` Vision** | `4 x ~987K = 3,946,976` simultaneous live KV tokens (**`94.1%` of `4.0M`**) + `2x` mid-flight Vision wakeups | **PASS** (`4/4` passkeys + `2/2` Vision `23.2 s` / `14.1 s`; **`3,826.2 tok/s`** aggregate over `17m 12s`; **`0` memguard dips, `0` restarts, `0` CUDA/RoCE errors**) | **`2.68 GiB / 2.62 GiB`** |

> **Dedicated-Spark tip:** After running local `docker build` / BuildKit builds or `docker load` syncs (`./scripts/prepare.sh`), restart `docker` once on **both** Sparks while stopped (`sudo systemctl restart docker`) so `dockerd` releases BuildKit/load cache RSS before serving `4.0M` + `CQSP-64` + Vision.

### Memory & Big-Image Sizing Guide (Measured GB10 Per-Rank Footprints)

Measured per-rank unified-memory accounting (`1,060 B/tok` for `KV_SPLIT=1` pure FP8 MLA KV; `1,790 B/tok` for `KV_SPLIT=0` `sprint`; `1.91 GiB` offloaded to the GB10 display carveout when `spark-attic` is active; `3.02 GiB` transient `PF_8K` slab falling back cleanly to `~0.85 GiB` `2K` segments; `~2.9-4.5 GiB` transient `dsv41-vision` big-image wakeup spike on the vision node):

- **Steady-state engine UMA (excluding `1.91 GiB` `spark-attic` carveout, `4.0M` `KV_SPLIT=1`):**
  - **BeastLlama `3.00 bpw`:** `~110.3 GiB` with attic (`~112.2 GiB` without attic) -> `7.0 / 7.2 GiB` post-boot `MemAvailable` at `117.3 GiB` pre-boot
  - **Mia `2.92 bpw`:** `~108.7 GiB` with attic (`~110.6 GiB` without attic) -> `~8.5-8.6 GiB` post-boot `MemAvailable` at `117.3 GiB` pre-boot
  - **Plus-Ten `2.80 bpw`:** `~107.1 GiB` with attic (`~109.0 GiB` without attic) -> `~10.2 GiB` post-boot `MemAvailable` at `117.3 GiB` pre-boot

| Host Setup (Pre-Boot `MemAvailable`) | Auto-Guardrail `POOL_TOKENS` (`KV_SPLIT=1`) | KV UMA Saved vs `4.0M` No-Attic | BeastLlama / Mia / Plus-Ten Post-Boot Free | Recommended Big-Image / Guardrail Settings |
|---|---|---|---|---|
| **Headless + `spark-attic`** (`117-120 GiB`) | **`4,194,304` (`4.0M`, unchanged)** | `1.91 GiB` (carveout) | `~7.0 / 8.5 / 10.2 GiB` | Default (`GRAPHS_MAX=48`, `PF_WS_FLOOR_GIB=1.4`, `VISION_IDLE_UNLOAD_S=60`); add `VISION_ADAPTIVE_TOKENS=1` for very large multi-tile images |
| **Headless without `spark-attic`** (`114-116 GiB`) | **`2,097,152` (`2.0M`, auto-capped)** | `+2.07 GiB/rank` | `~6.0-7.2 / 7.5-8.7 / 9.2-10.4 GiB` | Auto-applied when `POOL_TOKENS` unset; add `VISION_ADAPTIVE_TOKENS=1` if feeding large multi-image batches |
| **Light Desktop / Tight Host** (`111-113.9 GiB`) | **`1,572,864` (`1.5M`, auto-capped)** | `+2.59 GiB/rank` | `~4.5-6.2 / 6.0-7.7 / 7.7-9.4 GiB` | Auto-tightens non-explicit `PF_WS_FLOOR_GIB=2.0`, `GRAPH_FLOOR_GIB=4.0`, `GRAPHS_MAX=32`, `VISION_IDLE_UNLOAD_S=15`; recommend `VISION_ADAPTIVE_TOKENS=1` |
| **Desktop GUI (GNOME/Xorg)** (`108-110.9 GiB`) | **`1,048,576` (`1.0M`, auto-capped)** | `+3.10 GiB/rank` | `~3.0-5.1 / 4.5-6.6 / 6.2-8.3 GiB` | Full `1M` single-stream context retained; auto-tightens floors/graphs/vision idle; strongly recommend `VISION_ADAPTIVE_TOKENS=1` (or `VISION=0` if unused) |

Explicit `POOL_TOKENS=...` in `scripts/local.sh` (or `AUTO_HEADROOM_GUARDRAIL=0`) always overrides the auto-guardrail, and `PROFILE=sprint` (`KV_SPLIT=0`, `POOL_TOKENS=1894400`) is untouched.

---

## What's New in `v1.8.0` (`0316..0339`, `338` Clean Patches Total, Image `3da3aff45295`)

Hardware-validated, 100% bit-exact / target-lossless GB10 upgrades enabled by default across active presets (`turbo`, `quality`, `rb-quality`, `sprint`; `balanced` and `strict` retain their minimal baselines). See [PATCHES.md](PATCHES.md) for the full `0001..0292, 0294..0339` inventory and [CREDITS.md](CREDITS.md) for complete contributor attribution.

| Patch | Control | Default Presets | Role & Measured Effect |
|---|---|---|---|
| **`0321`** | `TOOL_KEY_ORDER=1` (ArcFlash) | **`turbo`, `quality`, `rb-quality`, `sprint`** | Remembers model-emitted tool-call JSON key order and restores it on reordered client resends (`0 -> 24,576 / 24,583` cached, `4.737 s -> 0.207 s`, **`22.9x`** faster). |
| **`0319`** | Always active (`@lxman` Mia `#386`) | **All 6 presets** | Joint XGrammar structural tag allowing `tool_choice: auto` alongside `response_format` JSON schemas over `0309`. |
| **`0317`/`0327`/`0339`** | `CED_PREFIX=1`, `L39_PRUNE=1`, `CED_REPLY_LOGPROBS=1` | **`turbo`, `quality`, `rb-quality`, `sprint`** | Exact `P = N - 1` consumed-prefix CED reuse, reuse-only L39 pruning (`-14%` to `-15%` warm replay; `265.6 ms` BeastLlama `4.0M`, `242.2 ms` Plus-Ten), and exact warm CED hits on `logprobs: true` (`0.00000000` top-20 delta). |
| **`0334`** | `PF_DENSE_NARROW=1` (Mia `v1.7.2`) | **`turbo`, `quality`, `rb-quality`, `sprint`** | Narrow prefill dense GEMM dispatch accelerating short prompt tails and replay chunks (`160/223` sprint encoder calls at 127 rows; bit-exact). |
| **`0330..0332`** | Always active (Mia `v1.7.1`/`v1.7.2`) | **All 6 presets** | Copy-lookup bounds hardening (`0330`), active router/index row alignment (`0331`), and malformed DSML recovery (`0332`). |
| **`0324`/`0328`/`0322`** | `FAST_BPE=1`, `CALIB_COMM=1`, `HOST_MEMORY=1` | **`turbo`, `quality`, `rb-quality`, `sprint`** | Fast parallel DeepSeek BPE tokenizer, comm-backend-keyed CUDA calibration caches (`roce` vs `nccl`), and live `host_mem_available_bytes` in `/health`. |
| **`0313` + `sprint`** | `PF_SEARCH_SPLIT=all`, `PF_ROUTER_SPLIT=1`, `GRAPHS_PRIME=1` | **`sprint` (`KV_SPLIT=0`)** | TP2 prefill context search and router row splits (`+1.48%` 32K / `+1.60%` 96K / `+1.00%` 131K) plus startup graph priming (`6,920` 64K PF, `21.72 s` C4, `213.92` C=8). |
| **`0337`** | `PF_YIELD_ACTIVE_ROWS=1024` (ArcFlash) | **Opt-in (`0` default)** | Active-decode-aware prefill yield for `KV_SPLIT=0` `sprint` (`4.57x` synthetic / `1.88x` RB stagger cut `1,267.8 -> 674.3 ms` while keeping `6,000+` solo 32K prefill and `KL=0.0`). |
| **`0316`/`0325`/`0323`/`0326`** | `BLOCK_VERIFY`, `DRAFT_TEMP_SCALE_TOPK`, `ROCE_WFE`, `ENGRAM_ASYNC` | **Opt-in (`0` default)** | Hardware-gated research and workload-specific knobs (C1-heavy `T > 0` block verify, `WFET` doorbell parking, cold NVMe multi-lane Engram pool). |
| **Guardrail & Tools** | `AUTO_HEADROOM_GUARDRAIL=1`, `tools/gb10_health.py`, `tools/parity_ood_check.py` | **All `4.0M` profiles** | Auto-caps non-explicit `POOL_TOKENS` on non-attic / desktop-GUI hosts to prevent big-image vision OOMs; adds cluster health and OOD parity diagnostics. |

*Prior `v1.7.1` (`0312..0315`), `v1.7.0` (`0285..0311`), `v1.6.1` (`0284`), `v1.6.0` (`0278..0283`), `v1.5.0` (`0269..0277`), `v1.4.0` (`0260..0268`), and `v1.3.0` (`0221..0259`) highlights are preserved in [CHANGELOG.md](CHANGELOG.md).*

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
  ./scripts/switch.sh turbo      # everyday 4.0M FP8 KV + async disk, expert top-p 0.85 (+ v1.8.0 cache/prefill/grammar defaults)
  ./scripts/switch.sh quality    # everyday 4.0M FP8 KV + async disk, UNPRUNED 6/6 (71.90 SI 2.3 / 74.0 SI 2.4 #1 unpruned)
  ./scripts/switch.sh rb-quality # ReceiptBench FULL 4.0M Pure FP8 bit-exact 6/6 (4,920 32K PF, 265.6 ms replay, 178.4 ms stagger WR)
  ./scripts/switch.sh sprint     # peak 1.89M RAM-only PF_16K + row splits (75.30 SI 2.3 / 75.7 SI 2.4 #1 OVERALL TP=2)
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
sudo sysctl -w vm.watermark_boost_factor=0 vm.swappiness=1 vm.vfs_cache_pressure=200
python3 -c 'import os, struct, time; fd=os.open("/dev/cpu_dma_latency", os.O_WRONLY); os.write(fd, struct.pack("i", 15)); time.sleep(10**9)'
# Keep CPUs on performance with thermal GPU control:
#   sparkgov --profile balanced --no-cpu
```

### 2. Coding Agent & Harness Setup (Pi / T3 Code / OpenAI-Compatible Clients)
- Match limits 1:1 with the server: `contextWindow: 1048576`, `maxTokens: 262144`, `supportsStore: false`.
- Keep volatile per-thread worktree paths out of the system prompt so parallel agents share a 100% identical system+tools KV prefix (`59-73 ms` warm replay up to `256K` via `CED_CHAT=2` + `CED_FINAL=1` + `CED_PREFIX=1` + `L39_PRUNE=1`, plus `22.9x` reordered tool-arg cache preservation via `TOOL_KEY_ORDER=1`).

### 3. Opt-In Zero-Training Thinkingless Steering (`THINKINGLESS.md`)
- Cuts redundant late-stage `<think>` self-verification loops by **`45%-54%`** (`2.05x-2.36x` faster end-to-end turns, `0` regressions on `24/26` held-out coding/math tasks, DSpark acceptance `70.32% -> 71.44%`) using a `~500 KB` closed-form null-space WSP vector (`0312`, `@maybegrim` #4) with zero fine-tuning and zero overhead when disabled.
- Quick enable via `THINKINGLESS_PATH=/path/to/wsp_late_L20_31.safetensors THINKINGLESS_SCALE=1.0 PREPARE=0 ./start.sh restart --top-p 0.95`. Keep unset for official SparkModelBench / ReceiptBench runs. See **[THINKINGLESS.md](THINKINGLESS.md)** for full usage, offline vector capture/solve steps, benchmarks, and safety limits.

---

## Repository Layout

- `start.sh`, `stop.sh`, `scripts/prepare.sh`, `scripts/config.sh`, `scripts/switch.sh`, `scripts/session_cache.py`, `scripts/generate_assets.sh`, `scripts/local.sh.example`: cluster lifecycle, 6 built-in presets, `AUTO_HEADROOM_GUARDRAIL`, unencrypted CX7 sync, `aot-needs.stamp` caching, RoCE detection, async session retention, memory guard
- `zig/Dockerfile`, `zig/pfdense-table.json`, `zig/patches-upstream/0001..0292, 0294..0339`: reproducible Docker build applying all `338` patches onto `ashhart/TensorFold @ 1ce28b9630b8` (image `3da3aff45295`)
- `THINKINGLESS.md`, `tools/thinkingless/{build_manifest.py,solve_wsp.py}`, `scripts/test_thinkingless.py`: zero-training Thinkingless WSP / PEFT steering guide, offline solver tooling, and unit tests
- `tools/vision/vision_proxy.py`, `tools/vision/vision_encoder.py`: on-demand worker vision TCP proxy & encoder
- `tools/bench.py`, `tools/validate.py`, `tools/exact.py`, `tools/gb10_health.py`, `tools/parity_ood_check.py`, `tools/capability_supplement.py`, `tools/generate_charts.py`: verification, benchmarking, cluster health, OOD parity, numeric-effort capability supplement, and chart generation tools
- `images/`: 12 publication 2x-retina charts (SparkModelBench Protocol 6, ReceiptBench `0.4.1`, and the No-Compromise Scorecard, consistent solid-vs-hatched quality convention)
- `PATCHES.md`, `CHANGELOG.md`, `TODO.md`, `CREDITS.md`, `NOTICE`, `licenses/NOTICE.jayleaton`, `LICENSE`: full patch inventory, release history, and Apache-2.0 attribution
