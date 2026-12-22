# Credits & Attribution

This repository (**`wojo/dsv41-1214-2x-spark-4m-turbo`**) is a fork of [`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks) (`v1.5.2`), combining `jayleaton`'s `PF_8K` CUDA/FP8 kernels on `ashhart/TensorFold`, Mia's multi-agent & `2.92 bpw` EXL3 overlay, our `4.0M` `KV_SPLIT=1` + `cache_salt` + `prompt_logprobs` stack (`0166..0173`), and 6 verified non-lossy upstream & community patches (`0174..0179`). Everything here stands on the shoulders of the open-source engineers below:

## Core Engine & Kernel Stacks

- **[`ashhart/TensorFold`](https://github.com/ashhart/TensorFold)** (`@ashhart`, Apache-2.0) — native Zig + CUDA inference engine for DeepSeek-V4.1-Flash (`1ce28b9630b8` base), DSpark speculative drafting, MLA paged KV, RoCE v2 tensor parallelism, Engram streaming, and upstream non-lossy patches **`0174`** (split-KV compact union + tie agreement), **`0175`** (Engram demand-group reader priority), and **`0179`** (2× TP-sharded long-context indexer selection + ATS zero-copy `embed_mmap`).
- **`PF_8K` CUDA/FP8 Optimization Stack (`zig/patches-upstream/0001..0147` + `zig/pfdense-table.json`, upstream "Wave 14.2" series)** by **Jay Leaton ([`@jayleaton`](https://github.com/jayleaton), [`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark) @ `5e5598003aba`, Apache-2.0)** — 8K CUDA/FP8 prefill (`PF_8K`, `ATTN_PF_CUDA`, `GM_FP8_V2`, `PF_DENSE_FP8`, `RG_TC`, `STREAM_RB=4`), workspace aliasing (`PF_WS_SHARE`), fused/split FP8-comm mHC, dual-HCA `ROCE_BULK`, `DENSE3_MINB4`, and `DRAFT_TEMP_ADAPT`. Full verbatim upstream notice preserved at [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton), including:
  - **`@Haki0x`** — VL workspace sizing fix (`0146`)
  - **`unpopulist/TensorPop`**, **`kindlingai`**, and all upstream patch contributors listed in `licenses/NOTICE.jayleaton`
  - **`b12x` / RoCEnante** ([`lapp0/b12x`](https://github.com/lapp0/b12x)) — CUDA/RoCE kernel techniques referenced by upstream

## Upstream Fork Base, Weights & Multi-Agent Overlay

- **[`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks)** (`v1.5.2`, `f8a3630`, Apache-2.0) — recipe orchestration (`start.sh`, `stop.sh`, `scripts/`, `tools/`), vision sidecar (`tools/vision/vision_encoder.py`), `2.92 bpw` EXL3 checkpoints (`Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw` stock & DERISKED), and community PR authors:
  - **`hackenschere`** — Mia PR `#287` (`0157`, fixes `#286`: count piece GPU time as prefill so decoders keep `PREFILL_SHARE`; tested & ported by `wojo`) and **`0178`** (CUDA graph-cache retry backoff so one failed capture no longer disables graphs for good)
  - **`lxman`** — Mia PRs `#273`, `#277`, `#281`, `#292`, `#307`, `#308` (`0156` deliver decode before finals, `0158` `forgetDamaged` session recovery, `0159` nested DSML markup, `0162` keep tools on `tool_choice="none"`, **`0176`** forced tool grammar `$defs`/pattern/property order, **`0177`** strip suppressed DSML/tool envelopes under `tool_choice="none"`)
  - **`m4rcde`** — Mia PR `#243` (`0151` / Mia `0094`: open Engram table before checking `f.engram_rows == null`)
  - **`krunkosaurus`** — Mia PRs `#239`, `#245`, `#246`, `#247` (`0153` idle-chat LRU recency, `0155` hide bare DSML opener at token limit, `0160` short-prefix `0107` fallback, `0161` `PREFILL_OLDEST_PCT`)
  - **`NiloLemos`** — Mia PR `#220` (`0154` / Mia `0106`: `--thinking-budget-low` / `--thinking-budget-medium`) and `0160` (`SESSION_MARKS` `0090`/`0092`)
  - **`MiaAI-Lab`** — `0148`–`0150`, `0152`, `0163`–`0165`
  - **`blaesus/dsgx10`** — credited by upstream Mia for early DGX Spark packaging & tooling

## Benchmarks, Ecosystem & Libraries

- **[SparkModelBench](https://sparkmodelbench.com)** (Enntity) & **Alex Ellis / OpenFaaS Ltd** ([`alexellis/rigmark`](https://github.com/alexellis/rigmark), [`alexellis/rigmark-quality`](https://github.com/alexellis/rigmark-quality)) — standardized 7-lane serving, fidelity, staggered C4, 2-hop needle, and quality benchmark suite (`SparkIndex 2.3`)
- **[ReceiptBench](https://receiptbench.dev)** (`0.4.0`), **SparkLab** (`harshilmathur/sparklab`), and **Tool-Eval Hard Mode** (`SeraphimSerapis/tool-eval-bench`) — signed hardware-provenance, multi-repeat throughput, and 109-scenario tool-calling verification
- **[`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic)** — optional GB10 display carveout lending (`~1.91 GiB` per node into the KV pool)
- **DeepSeek (`deepseek-ai/DeepSeek-V4.1-Flash-1214`)** — base model weights, Engram tables, and reference vision encoder (MIT)
- **turboderp / ExLlamaV3 (`turboderp-org/exllamav3`)** — EXL3 quantization format & kernels (MIT)
- **`mlc-ai/xgrammar`** (`v0.2.8`) — structured output & tool-call grammar engine (Apache-2.0)
- **`libjpeg-turbo`** (BSD-3-Clause / IJG / zlib) & **`libwebp`** (BSD-3-Clause) — image decoding libraries in the vision container

## 4M Turbo Fork Additions (`wojo`)

- **Robert Wojciechowski (`@wojo`)** — patches `0166`–`0173` (`KV_SPLIT=1` + `ATTN_PF_CUDA`/`longpf`, `L20` history reuse, `KV_MIRROR` prefill + batched `emitMulti`, `Mirror.fill()` skip, `k4Acquire` memset skip, adaptive `DRAFT_PLAIN_STREAMS`, native `cache_salt` isolation, native `prompt_logprobs` + `/v1/completions` `echo=true` across `TP=1..4`), `PROFILE=turbo`/`quality`/`balanced`/`strict` presets, `scripts/switch.sh`, `aot-needs.stamp` + shared family cache dirs, `tools/vision/vision_proxy.py`, `HOME=/cache` digest persistence, `PlainBlas` PR `#217` (`0165`), testing & porting PR `#287` (`0157`) and `0174`–`0179`, and SparkModelBench v2 + ReceiptBench `0.4.0` verification.
