# Credits & Attribution

**`wojo/ArcFlash-DSV41-1214-4M-2x-Spark`** (`v1.2.0`, Apache-2.0) builds on [`ashhart/TensorFold`](https://github.com/ashhart/TensorFold), [`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark), [`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks) (`v1.5.2`-`v1.6.1+`), and [`ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2`](https://github.com/ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2) (PLI Labs), layering our `4.0M` pure FP8 `KV_SPLIT=1` stack, BeastLlama `8-bit` `k2=16` `.lanes` + `DS_HEAD2` support, `Plus-Ten 2.8bpw` support, and `v1.0.0`-`v1.2.0` patches (`0001..0220`). Everything here stands on the shoulders of the open-source engineers below:

## v1.2.0 Additional Upstream & Checkpoint Credits (`0203..0220`)

- **[PLI Labs (`ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2`)](https://github.com/ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2)** (Apache-2.0): Upstream kernel and runtime optimizations adapted and extended for `4.0M` `KV_SPLIT=1`, native vision, and `k2=16` 8-bit heads across `0204..0219` (`PLAN_DRAW`, `ATTN_WRITE`, `ATTN_WRITE_FEW`, `ROUTER_WIDE`, `ROUTER_ROUND`, `ROUTER_OWN`, `SEARCH_FIRST`, `ENGRAM_CPU`/`SPIN_US`, `X3LD_EPI` `PD_GU`/`GU_WIDE`/`GU_FILL`, `ENDING_FIRST`/`DEBT_BOUND`, `FATE_THREADS`/`CALIB=measure`, 4-bit `PF_DENSE_FP8`, `SHORT_JOIN`, stream-ordered workspace clears, `DS_HEAD2`, and `IX_WP_KERNEL`).
- **[`Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw`](https://huggingface.co/Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw)**: High-fidelity `2.8bpw` EXL3 checkpoint (`1.30574` short NLL, tighter than `2.92bpw` `1.30857`) unlocked on `ArcFlash v1.2.0` via 4-bit `K2=8` `PF_DENSE_FP8` (`0215`) and `DS_HEAD2` (`0218`).
- **`MiaAI-Lab` PR `#331` (`0147`)**: Single-pass `replySpans` opener scan (`0220`) cutting multi-turn prompt parsing overhead from `O(turns x len)` to `O(len)`.
- **`ajbmachon` (`TensorFold 79e082b8ae`)**: Immediate `k4Leave` workspace release on mid-prefill cancel (`0211`).

## Core Engine & Kernel Stacks

- **[`ashhart/TensorFold`](https://github.com/ashhart/TensorFold)** (`@ashhart`, Apache-2.0) — native Zig + CUDA inference engine for DeepSeek-V4.1-Flash (`1ce28b9630b8` base), DSpark speculative drafting, MLA paged KV, RoCE v2 tensor parallelism, Engram streaming, and upstream non-lossy patches **`0174`** (split-KV compact union + tie agreement), **`0175`** (Engram demand-group reader priority), and **`0179`** (2× TP-sharded long-context indexer selection + ATS zero-copy `embed_mmap`).
- **`PF_8K` CUDA/FP8 Optimization Stack (`zig/patches-upstream/0001..0147` + `zig/pfdense-table.json`, upstream "Wave 14.2" series)** by **Jay Leaton ([`@jayleaton`](https://github.com/jayleaton), [`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark) @ `5e5598003aba`, Apache-2.0)** — 8K CUDA/FP8 prefill (`PF_8K`, `ATTN_PF_CUDA`, `GM_FP8_V2`, `PF_DENSE_FP8`, `RG_TC`, `STREAM_RB=4`), workspace aliasing (`PF_WS_SHARE`), fused/split FP8-comm mHC, dual-HCA `ROCE_BULK`, `DENSE3_MINB4`, and `DRAFT_TEMP_ADAPT`. Full verbatim upstream notice preserved at [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton), including:
  - **`@Haki0x`** — VL workspace sizing fix (`0146`)
  - **`unpopulist/TensorPop`**, **`kindlingai`**, and all upstream patch contributors listed in `licenses/NOTICE.jayleaton`
  - **`b12x` / RoCEnante** ([`lapp0/b12x`](https://github.com/lapp0/b12x)) — CUDA/RoCE kernel techniques referenced by upstream

## Recipe Base, Checkpoints & Community Contributors

- **[`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks)** (`v1.5.2`–`v1.6.1+`, `f8a3630`–`1035d447` & PRs `#324`/`#325`/`#327`, Apache-2.0) — recipe orchestration (`start.sh`, `stop.sh`, `scripts/`, `tools/`), vision sidecar (`tools/vision/`), `2.92 bpw` EXL3 checkpoints (`Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw` stock & DERISKED), and community PR authors ported across `0148..0165`, `0176..0178`, `0182..0189`, and `0197..0200`:
  - **`ProprietaryLegal`** — Mia PR `#324` (**`0197`**: `TF_DSV41_GM_AHEAD` bit-exact `x3gm v3` L2 weight prefetch), Mia PR `#325` (**`0198`**: `TF_DSV41_ENGRAM_X8` bit-exact 8-bit `engram.wkv` for 2..16-row decode), and Mia PR `#327` (**`0199`–`0200`**: `TF_DSV41_PREPARED_READERS` multi-threaded `O_DIRECT` prepared reads & `TF_DSV41_ADMIT_READERS` parallel codebook mark checks)
  - **`hackenschere`** — Mia PR `#287` (`0157`: count piece GPU time as prefill so decoders keep `PREFILL_SHARE`), **`0178`** (CUDA graph-cache retry backoff), and Mia PR `#314` (**`0189`**: join forked L2 prefetch side streams in `longpf.window`)
  - **`lxman`** — Mia PRs `#273`, `#274`, `#277`, `#281`, `#292`, `#307`, `#308` (`0156` deliver decode before finals, `0158` `forgetDamaged` session recovery, `0159` nested DSML markup, `0162` keep tools on `tool_choice="none"`, **`0176`** forced tool grammar `$defs`/pattern/property order, **`0177`** strip suppressed DSML/tool envelopes under `tool_choice="none"`, **`0184`** `PREPARED_ONLY=1` checkpoint-free boot)
  - **`npushkarev`** — Mia PR `#262` (**`0186`**: recover self-aborted orphan DSML parameter openers) and Mia PR `#263` (**`0187`**: native `sm_121` CUDA Engram `_fuse_dec` + branchless `bf16_sq_f64` RMSNorm & L2 eviction hints)
  - **`olivierzach`** — Mia PR `#285` (**`0182`**: cancel whole-prompt replay prefill promptly on client disconnect)
  - **`alessio-ds`** — Mia PR `#294` (**`0183`**: bounded `600 s` HTTP body read deadline for slow uploads)
  - **`NguyenPhan2810`** — Mia PR `#278` (**`0185`**: single-copy f32-aligned vision sidecar BF16 image rows)
  - **`m4rcde`** — Mia PR `#243` (`0151`: open Engram table before checking `f.engram_rows == null`)
  - **`krunkosaurus`** — Mia PRs `#239`, `#245`, `#246`, `#247` (`0153` idle-chat LRU recency, `0155` hide bare DSML opener at token limit, `0160` short-prefix `0107` fallback, `0161` `PREFILL_OLDEST_PCT`)
  - **`NiloLemos`** — Mia PR `#220` (`0154`: `--thinking-budget-low` / `--thinking-budget-medium`) and `0160` (`SESSION_MARKS`)
  - **`MiaAI-Lab`** — `0148`–`0150`, `0152`, `0163`–`0165`, `0188` (Anthropic `<system-reminder>` attach), `VISION_ON_WORKER=auto` (`#313`), and `fleet-doctor.py`
  - **`blaesus/dsgx10`** — credited by upstream Mia for early DGX Spark packaging & tooling
- **Random Llama Software (`randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama`, MIT)** — `BeastLlama v1.0` (`3.00 bpw` EXL3 checkpoint with 8-bit `lm_head`, shared experts, and dense layers)

## Benchmarks, Ecosystem & Libraries

- **[SparkModelBench](https://sparkmodelbench.com)** (Enntity) & **Alex Ellis / OpenFaaS Ltd** ([`alexellis/rigmark`](https://github.com/alexellis/rigmark), [`alexellis/rigmark-quality`](https://github.com/alexellis/rigmark-quality)) — standardized 7-lane serving, fidelity, staggered C4, 2-hop needle, and quality benchmark suite (`SparkIndex 2.3`)
- **[ReceiptBench](https://receiptbench.dev)** (`0.4.0`, `ReceiptIndex v0.8`) — signed multi-pillar accuracy, safety, tail-latency smoothness, batch-parity, vision, and `1M`-context verification suite
- **[`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic)** — optional GB10 display carveout lending (`~2 GiB` per node into the KV pool)
- **DeepSeek (`deepseek-ai/DeepSeek-V4.1-Flash-1214`)** — base model weights, Engram tables, and reference vision encoder (MIT)
- **turboderp / ExLlamaV3 (`turboderp-org/exllamav3`)** — EXL3 quantization format & kernels (MIT)
- **`mlc-ai/xgrammar`** (`v0.2.8`) — structured output & tool-call grammar engine (Apache-2.0)
- **`libjpeg-turbo`** (BSD-3-Clause / IJG / zlib) & **`libwebp`** (BSD-3-Clause) — image decoding libraries in the vision container

## `ArcFlash` Engineering (`wojo`)

- **Robert Wojciechowski** — **X: [`@rwojo`](https://x.com/rwojo)** · **GitHub: [`@wojo`](https://github.com/wojo)** — patches `0166`–`0173`, `0180`–`0181`, `0190`–`0196`, `0201`–`0202` (`KV_SPLIT=1` + `ATTN_PF_CUDA`/`longpf`, `L20` history reuse, `KV_MIRROR` prefill + batched `emitMulti`, `Mirror.fill()` skip, `k4Acquire` memset skip, adaptive `DRAFT_PLAIN_STREAMS`, native `cache_salt` isolation, native `prompt_logprobs` + `/v1/completions` `echo=true` across `TP=1..4`, BeastLlama 8-bit `k2=16` `.lanes`, `mmap(MAP_POPULATE)` + `cuMemHostRegister_v2`, column-parallel TP=2 `engram.wkv`, 16-tok `marks` cut + `rewind_min` guard, `PREFILL_DECODE_ROWS`, `DRAFT_ATTN_SPLIT_ROWS`, unified `1024`-row FP8/TC floor, `x3gm_fp8 v2` L2 weight prefetch `GM_FP8_AHEAD`), `PROFILE=turbo`/`quality`/`balanced`/`strict` presets, `scripts/switch.sh`, unencrypted direct CX7 fabric sync + BuildKit Dockerfile, `aot-needs.stamp` + shared family cache dirs, `tools/vision/vision_proxy.py`, `HOME=/cache` digest persistence, `PlainBlas` PR `#217` (`0165`), porting & integration of `0148`–`0165`, `0174`–`0179`, `0182`–`0189`, `0197`–`0200`, and SparkModelBench v2 / ReceiptBench `v0.8` verification.
