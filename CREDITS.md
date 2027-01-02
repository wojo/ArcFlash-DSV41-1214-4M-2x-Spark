# Credits & Attribution

**`wojo/ArcFlash-DSV41-1214-4M-2x-Spark`** (`v1.8.0`, Apache-2.0) builds on [`ashhart/TensorFold`](https://github.com/ashhart/TensorFold), [`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark), [`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks) (`v1.5.2`-`v1.7.2`), and [`ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2`](https://github.com/ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2) (PLI Labs), layering our `4.0M` pure FP8 `KV_SPLIT=1` stack, BeastLlama `8-bit` `k2=16` `.lanes` + `DS_HEAD2` support, `Plus-Ten 2.8bpw` support, `CQSP-64` row-owned encoder attention, `PF_16K` fallback, and `v1.0.0` through `v1.8.0` (`338` patches: `0001..0292` and `0294..0339`).

## v1.8.0 Speed, Cache, Grammar & Mia v1.7.2 Ports (`0316..0339`)

- **@micachi** contributed [TensorFold #12630](https://github.com/ashhart/TensorFold/pull/12630) (`0316` opt-in lossless Block Verification `TF_DSV41_BLOCK_VERIFY=1` adapted to ArcFlash `0299`/`0308` TP2 DSpark chains) and [TensorFold #12631](https://github.com/ashhart/TensorFold/pull/12631) (`0318` opt-in volatile cross-request corpus suffix drafting `TF_DSV41_CORPUS_SUFFIX=1` for trusted single-tenant use).
- **@lxman** contributed [Mia #386](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/386) (`0319` joint XGrammar structural tag for `tool_choice: auto` combined with structured outputs, adapted over `0309`).
- **MiaAI-Lab `v1.7.0` (`a80ec72`) through `v1.7.2` (`308cad0`)** contributed `0323..0334`: `0183` `ROCE_WFE` (`0323`, by `@zurih` inspired by Joshua Cartu / `@jcartu` WARMIND MIT), `0178` fast parallel BPE (`0324`), `0186` regime-aware proposal temperature (`0325`), `0190` `ENGRAM_ASYNC` persistent multi-lane `io_uring` worker pool (`0326`, inspired by `@aliasocracy` / Hyperflare), `0171` reuse-only L39 CED replay pruning (`0327`), `0163` comm-backend-keyed CUDA calib (`0328`), `0172`/`0188` `COPY_PREDICT` (`0329`), `v1.7.1`/`v1.7.2` lookup bounds (`0330`), active router/index alignment (`0331`), DSML recovery & alias (`0332`/`0333`), narrow prefill dense GEMM (`0334`, `PF_DENSE_NARROW`, from Mia `#380` / `@totallyareaa`), plus `tools/gb10_health.py` and `tools/parity_ood_check.py`.
- **ArcFlash** authored `0317` (`CED_PREFIX` exact `P = N - 1` consumed-prefix reuse + `TAIL_TIMING` short-tail phase attribution), clean-room `0320..0322` (`COPY_ADAPT`, `TOOL_KEY_ORDER`, `HOST_MEMORY` / `ENGRAM_IDLE_TRIM_S`, inspired by concepts in `ds41-fast v0.22.0`, original Apache-2.0 implementations with zero external code), `0335..0339` (`FIRST_VERIFY_ROWS`, `MAX_DRAFT_B6`/`B8`, `PF_YIELD_ACTIVE_ROWS`, `STREAM_GROUP`, and `CED_REPLY_LOGPROBS`), and the auto-headroom guardrail (`AUTO_HEADROOM_GUARDRAIL`) for non-attic and desktop-GUI Sparks.

## v1.7.1 Upstream & Community Ports

- **@maybegrim** contributed [ArcFlash #4](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/4): `0312` opt-in zero-training Thinkingless (WSP / low-rank) steering (`THINKINGLESS_PATH` + `THINKINGLESS_SCALE`), activation-capture / solver tooling (`tools/thinkingless/`), and tests (`scripts/test_thinkingless.py`), disabled by default with zero runtime overhead when unset.
- **@volfco** contributed [Mia #376](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/376) (`0313` opt-in `PF_SEARCH_SPLIT` / `PF_ROUTER_SPLIT` TP2 prefill row splits for eligible replicated-KV paths) and [Mia #382](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/382) (GB10 hardware and decode-trace research findings).
- **@totallyareaa** contributed [Mia #380](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/380), from which lossless opt-in `0314` (`ENGRAM_BULK` sector-packed multi-ring `io_uring` Engram read-ahead from `0139`) and `0315` (`PF_IX` standalone CUDA RB2 streaming index kernel from `0140`) were selectively ported; `0137`, `0138`, `PF_CSA`, `0140` split-pair wrappers, and lossy `0141` were audited and excluded.
- **@matias-casal** contributed measurement and client hygiene fixes in [Mia #373](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/373) (`tools/cache_usage.py` strict per-request cache accounting), [Mia #377](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/377) (`tools/prefix_lanes.py` cold prefix sharing and interleaved reply isolation probe), [Mia #378](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/378) (multi-stream zero-interval accounting and SSE error rejection in `tools/bench.py`), [Mia #379](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/379) (monotonic finish-time comparison in `tools/prefill_yield_check.py`), and [Mia #383](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/383) (counter validation in `tools/prefix_fanout.py`).

## Community ports after 0307

- @mbicz contributed [ArcFlash #3](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/3) at `35680cbe05abb37b5007ce505a22b778f3ba4ba3` (`0308` full-vocabulary GPU DSpark Markov scoring and per-step GPU merge adapted to ArcFlash `0299`) and [ArcFlash #5](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/5) (documented memory-guard headroom settings for Vision + long sessions in `scripts/local.sh.example`).
- @plotarmordev contributed [Mia #372](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/372) at `d4a0adcd95868d3ff160d44bba8d39b77f025e22`. 0309 adapts whole and streamed DSML parsing to the existing 1214 schema normalization and pacing.
- @volfco contributed [Mia #374](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/374) at `274180f1b4b6002bbe5f774db84073ee7b67e5d7`. 0310 ports the Boolean late-O and reindex-first modes to the split-row and blocked index paths.
- @volfco contributed [Mia #375](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/375) at `3508c492255557604a4d09fb759319587149ec69`. 0311 ports the bus-fill CUDA kernel, argument layout and pacing to the existing immutable lists.
- @volfco contributed [Mia #381](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/381) at `c1e9012915e4bd5d6b685757bfac1a3a49ccadec`. The launcher and 0310 add independent O/F MiB forwarding and decimal budgets. The upstream tuning values remain experimental here.

## Optional 1.7 serving experiments

- RAD v0.102.0 inspired the concurrency audit, the eight-lane block maximum experiment, short-copy chaining and dot-prefixed member renames.
- Random Llama Software's BeastLlama v1.5.1 inspired testing aligned long-prompt chunks and queue pacing.
- Patches `0302..0307` are independent implementations on ArcFlash's pinned TensorFold code, released under Apache-2.0. They incorporate no code or assets from the compared implementations. Existing notices and third-party licenses still apply to earlier patches.

## Unified 1.7 ports

* @volfco supplied the radix selection and parallel FP64 choice in [Mia #371](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/371), `de9f9a047ee419995a81087b093766154aaa8687`. ArcFlash `0299` targets the pinned fixed-width DSpark candidate path and preserves the rank exchange and host fallback.
* @volfco supplied the wider partial stores in [Mia #370](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/370), `6f366e31eaa095f7c04e4fba67e1aabee1dc2faf`. ArcFlash `0300` adapts the two-pass launch and checks TP2 agreement. Both Mia ports retain the Apache-2.0 license. [Mia #369](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/369) was evaluated only. Its shared projection signature is absent from this engine.
* @mbicz contributed [ArcFlash #1](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/1), `abcd758671d9673538b18e60f9b3105c0fe60b3e`, and [ArcFlash #2](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/2), `a9b58c5e150a64802396a8b347ba701bcce938fa`. The launcher detects plain Engram weights in `quality`. Port `0301` adds the GB10 VMM adapter with extra compatibility and error checks. These project changes are Apache-2.0.
* `0301` includes three original headers from [knapcio/ds41-fast](https://github.com/knapcio/ds41-fast/tree/2fc97f78de6a86bcb84a6a58030549b76f2f4702/include). Copyright (c) 2026 ds41-fast contributors. The MIT text travels in `page_sort/LICENSE.ds41-fast` and is installed at `/opt/tensorfold/share/doc/tensorfold/LICENSE.ds41-fast`. Retain it with the adapter and any redistributed image.

## Structured copy and index trials

Patches `0297..0298` are original ArcFlash changes under Apache-2.0 against the pinned TensorFold code.

* `0297-grammar-copy.patch` uses TensorFold's constraint walk, rollback API, budget masks and existing XGrammar integration. It extends the ArcFlash `0278` rewrite accounting and `0294` template planner. The earlier idea credits below still apply. No external grammar source or tokenizer is added.
* `0298-index-rows.patch` extends TensorFold's row table, index scorer, top-k selection and `IDX_SPLIT` int32 exchange. It adapts the earlier ArcFlash query-ownership experiment with alignment-preserving block clipping, independent modes, calibration and protocol checks. It includes no paired-score kernel or third-party weights.

## ArcFlash 1.7 development series

[ArcFlash `36bad31b8f84`](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/commit/36bad31b8f8447598755eded3dbd400ae613ef6d) is the starting point. We kept TensorFold at [`1ce28b9630b8`](https://github.com/ashhart/TensorFold/commit/1ce28b9630b8a76c5a218bcc0b10d3fe15d7537e) and retained the existing `0001..0284` patch files unchanged.

**@volfco** supplied the Engram CPU placement, gap scheduling, front split and packed weight designs in [Mia #368](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/368), [Mia #365](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/365), [Mia #366](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/366) and [Mia #367](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/367). The new X-only cap is an ArcFlash implementation of the experiment in [Mia #364](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/364). Its 9 MiB test value remains optional.

**@npushkarev** supplied bounded Engram waits in [Mia #354](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/354), six-bit split-K eligibility in [Mia #362](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/362) (original patch commit `7e5f336c1968bac6aa2c32198ca0bd82ea3af9ed`, author Zero) and the stop-on-loop launcher option in [Mia #356](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/356). The BF16-only screen in [Mia #361](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/361) was reviewed and excluded. The served EXL3 heads do not use it.

MiaAI-Lab and contributors retain their Apache-2.0 attribution. ArcFlash adaptations include the host preflight, graph and layout guards, exact fallback checks, runtime controls and local tests. The table identifies the original GitHub diff bytes available for each PR. These hashes identify patch content, independent of future branch changes.

| ArcFlash | Contributor and source | Input diff SHA-256 |
|---|---|---|
| 0285 | @volfco [Mia #368](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/368) | `7b5cacd44eb112a9ef8a5c0ddbfa2d79f3a442ff06d65ea9c29b2111e887690d` |
| 0286 | @volfco [Mia #365](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/365) | `5bc9d553ae0c0a3cdf521ebc05393064d7e31eb62c14b9019b0eb00c0beebf11` |
| 0287 | @volfco [Mia #366](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/366) | `43a42e977ab07e117e520df24b179f780f5504317d3e8dd3405fffa80db74bc2` |
| 0288 | @volfco [Mia #367](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/367) | `5101dc83ab7e8fa51a3689e2f15e1be14182a79c8710978a4eb20d836e42978e` |
| 0289 | @npushkarev [Mia #354](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/354) | `e1cdc6b6d47d6ebfb543a4913f305d7faf64d0a099022773e1fb8ec056833a67` |
| 0290 | @npushkarev [Mia #362](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/362) | `7954c55865c46846fc2ca51479895b80b28858a5a465222994842bea0f6a9e9e` |
| excluded | @npushkarev [Mia #361](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/361) | `44f91ef107bf553dac691e67865ca917424c79b2511ae047e582f05ad12d90b6` |
| launcher only | @npushkarev [Mia #356](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/356) | `4c77d2097f50d755a00fe16bdce90c230708e1a0c4f12f3ceeb2746e9ff24c6f` |
| 0291 | @volfco [Mia #364](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/364) | `c092d3d560efa2ac68edddff1b1b780c5e5c28dc5a57e4eecea83919ab74daea` |

### Single-stream and scheduling work, 0292 and 0294..0296

The new ArcFlash code is licensed under Apache-2.0. All files in `0001..0291` are unchanged. Patch `0292` corrects the ArcFlash diagnostic for the packed mirrors introduced by @volfco in Mia #367 and adds independent prefetch selection. TensorFold and the earlier Apache-2.0 contributors retain the credits above.

Cohorra and SmallTide inspired the structural and numeric continuation experiment (`0294`). It uses TensorFold’s own text codec and target verification. No source, model files or tables from those projects are included.

The TensorFold ID-bound idea (`96dd8954`) prompted a check of the second host tokenizer (`0295`). The pinned core already bounds IDs. BeastLlama's Vision work (`32023d32`) prompted the short image finish policy (`0296`) on the existing ArcFlash ending-first scheduler. Neither change imports an external patch.

### ArcFlash development since 1.4

Robert Wojciechowski (@wojo) maintained the intervening ArcFlash series. [`0269..0277`](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/commit/c4135f8086f42e7cf541e05848d87a01aa18484a) brought the 8K workspace, index and prefill paths, CED, dependent launches, expert tiles and QKV partitioning. [`0278..0283`](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/commit/b5e9a032546215e0a0f809e5399a1691fb726e67) added edit-copy drafting, feedback, paired experts, fitted drafts, terminal reuse and chat admission. [`0284`](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/commit/36bad31b8f8447598755eded3dbd400ae613ef6d) extended device replay through 16 slots.

## v1.3.0 Additional Upstream & Community Credits (`0221..0260`)

- **`@volfco` (`MiaAI-Lab` PRs `#331`, `#334`, `#338`, `#339`, `#341`, `#342`, `#344`):** Normalized-role prompt memoization (`0236`), long-chat `replySpans` (`0220`/`0237`), device `top_k` preservation (`0238`), lazy JsonCopy shadow lookup (`0239`), `lin2` multi-tile `17..64` rows (`0240`), session disk reserve (`0241`), strict GPU-scope `router`/`x3ld` memory ordering (`0242`), vision text-only prompt memoization (`0243`), solo prefill fairness (`0244`), startup session cache retention (`SESSION_DISK_KEEP`, PR `#342`), and async background NVMe session parks with foreground restore priority (`0259`/`0260`, PR `#344`).
- **`@Xza85hrf` (`MiaAI-Lab` PR `#340`):** Authenticated `/v1/models` startup readiness and rank-exit liveness checks ported into `start.sh`.
- **`npushkarev` (upstream TensorFold):** Paired router rotations (`0245`).
- **`ashhart` (upstream TensorFold):** Forced-close context room guard (`0246`).
- **`Joshua Warren` (upstream TensorFold):** Fast partial-tag scan (`0247`).
- **`ds41-fast` (MIT):** Architectural inspiration for row-owned encoder attention (`0256`/`0257`) and the MIT page sorter headers in `0301`. See [license details](#unified-17-ports).

## v1.2.0 Additional Upstream & Checkpoint Credits (`0203..0220`)

- **[PLI Labs (`ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2`)](https://github.com/ProprietaryLegal/DGX-2X-AmPLIfy-DeepSeek-V4.1-Flash-1214-EXL3-2xDGX-Spark-TP2)** (Apache-2.0): Upstream kernel and runtime optimizations adapted and extended for `4.0M` `KV_SPLIT=1`, native vision, and `k2=16` 8-bit heads across `0204..0219` (`PLAN_DRAW`, `ATTN_WRITE`, `ATTN_WRITE_FEW`, `ROUTER_WIDE`, `ROUTER_ROUND`, `ROUTER_OWN`, `SEARCH_FIRST`, `ENGRAM_CPU`/`SPIN_US`, `X3LD_EPI` `PD_GU`/`GU_WIDE`/`GU_FILL`, `ENDING_FIRST`/`DEBT_BOUND`, `FATE_THREADS`/`CALIB=measure`, 4-bit `PF_DENSE_FP8`, `SHORT_JOIN`, stream-ordered workspace clears, `DS_HEAD2`, and `IX_WP_KERNEL`).
- **[`Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw`](https://huggingface.co/Plus-Ten/DeepSeek-V4.1-Flash-1214-EXL3-2.8bpw)**: High-fidelity `2.8bpw` EXL3 checkpoint (`1.30574` short NLL, tighter than `2.92bpw` `1.30857`) unlocked on `ArcFlash` via 4-bit `K2=8` `PF_DENSE_FP8` (`0215`) and `DS_HEAD2` (`0218`).
- **`ajbmachon` (`TensorFold 79e082b8ae`)**: Immediate `k4Leave` workspace release on mid-prefill cancel (`0211`).

## Core Engine & Kernel Stacks

- **[`ashhart/TensorFold`](https://github.com/ashhart/TensorFold)** (`@ashhart`, Apache-2.0): native Zig + CUDA inference engine for DeepSeek-V4.1-Flash (`1ce28b9630b8` base), DSpark speculative drafting, MLA paged KV, RoCE v2 tensor parallelism, Engram streaming, and upstream non-lossy patches **`0174`** (split-KV compact union + tie agreement), **`0175`** (Engram demand-group reader priority), **`0179`** (2x TP-sharded long-context indexer selection + ATS zero-copy `embed_mmap`), and **`0246`** (forced-close context guard).
- **`PF_8K` CUDA/FP8 Optimization Stack (`zig/patches-upstream/0001..0147` + `zig/pfdense-table.json`, upstream "Wave 14.2" series)** by **Jay Leaton ([`@jayleaton`](https://github.com/jayleaton), [`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark) @ `5e5598003aba`, Apache-2.0)**: 8K CUDA/FP8 prefill (`PF_8K`, `ATTN_PF_CUDA`, `GM_FP8_V2`, `PF_DENSE_FP8`, `RG_TC`, `STREAM_RB=4`), workspace aliasing (`PF_WS_SHARE`), fused/split FP8-comm mHC, dual-HCA `ROCE_BULK`, `DENSE3_MINB4`, and `DRAFT_TEMP_ADAPT`. Full verbatim upstream notice preserved at [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton), including:
  - **`@Haki0x`**: VL workspace sizing fix (`0146`)
  - **`unpopulist/TensorPop`**, **`kindlingai`**, and all upstream patch contributors listed in `licenses/NOTICE.jayleaton`
  - **`b12x` / RoCEnante** ([`lapp0/b12x`](https://github.com/lapp0/b12x)): CUDA/RoCE kernel techniques referenced by upstream

## Recipe Base, Checkpoints & Community Contributors

- **[`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks)** (`v1.5.2`-`v1.6.1+`, `f8a3630`-`1035d447` & PRs `#324`/`#325`/`#327`/`#331`/`#334`/`#338`/`#339`/`#340`/`#341`/`#342`/`#344`, Apache-2.0): recipe orchestration (`start.sh`, `stop.sh`, `scripts/`, `tools/`), vision sidecar (`tools/vision/`), `2.92 bpw` EXL3 checkpoints (`Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw` stock & DERISKED), and community PR authors:
  - **`@volfco`**: Mia PRs `#331`, `#334`, `#338`, `#339`, `#341`, `#342`, `#344` (`0220`, `0236`..`0244`, `0259`..`0260`, `SESSION_DISK_KEEP`)
  - **`@Xza85hrf`**: Mia PR `#340` (`start.sh` authenticated readiness probe)
  - **`ProprietaryLegal`**: Mia PR `#324` (`0197` `GM_AHEAD`), `#325` (`0198` `ENGRAM_X8`), `#327` (`0199`-`0200` `PREPARED_READERS`/`ADMIT_READERS`)
  - **`hackenschere`**: Mia PR `#287` (`0157`), `0178` (graph-cache backoff), and PR `#314` (`0189` join forked L2 prefetch side streams)
  - **`lxman`**: Mia PRs `#273`, `#274`, `#277`, `#281`, `#292`, `#307`, `#308` (`0156`, `0158`, `0159`, `0162`, `0176`, `0177`, `0184`)
  - **`npushkarev`**: Mia PRs `#262` (`0186`), `#263` (`0187`), and upstream TensorFold `0245`
  - **`olivierzach`**: Mia PR `#285` (`0182`)
  - **`alessio-ds`**: Mia PR `#294` (`0183`)
  - **`NguyenPhan2810`**: Mia PR `#278` (`0185`)
  - **`m4rcde`**: Mia PR `#243` (`0151`)
  - **`krunkosaurus`**: Mia PRs `#239`, `#245`, `#246`, `#247` (`0153`, `0155`, `0160`, `0161`)
  - **`NiloLemos`**: Mia PR `#220` (`0154`) and `0160` (`SESSION_MARKS`)
  - **`MiaAI-Lab`**: `0148`-`0150`, `0152`, `0163`-`0165`, `0188`, `VISION_ON_WORKER=auto` (`#313`), and `fleet-doctor.py`
  - **`blaesus/dsgx10`**: credited by upstream Mia for early DGX Spark packaging & tooling
- **Random Llama Software (`randomllama/DeepSeek-V4.1-Flash-1214-BeastLlama`, MIT)**: `BeastLlama v1.0` (`3.00 bpw` EXL3 checkpoint with 8-bit `lm_head`, shared experts, and dense layers)

## Benchmarks, Ecosystem & Libraries

- **[SparkModelBench](https://sparkmodelbench.com)** (Enntity) & **Alex Ellis / OpenFaaS Ltd** ([`alexellis/rigmark`](https://github.com/alexellis/rigmark), [`alexellis/rigmark-quality`](https://github.com/alexellis/rigmark-quality)): standardized 7-lane serving, fidelity, staggered C4, 2-hop needle, and quality benchmark suite (`SparkIndex 2.3`, Ranked Protocol 5)
- **[ReceiptBench](https://receiptbench.dev)** (`0.4.1`, `ReceiptIndex v0.8`): signed multi-pillar accuracy, safety, tail-latency smoothness, batch-parity, vision, and `1M`-context verification suite
- **[`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic)**: optional GB10 display carveout lending (`~2 GiB` per node into the KV pool)
- **DeepSeek (`deepseek-ai/DeepSeek-V4.1-Flash-1214`)**: base model weights, Engram tables, and reference vision encoder (MIT)
- **turboderp / ExLlamaV3 (`turboderp-org/exllamav3`)**: EXL3 quantization format & kernels (MIT)
- **`mlc-ai/xgrammar`** (`v0.2.8`): structured output & tool-call grammar engine (Apache-2.0)
- **`libjpeg-turbo`** (BSD-3-Clause / IJG / zlib) & **`libwebp`** (BSD-3-Clause): image decoding libraries in the vision container

## `ArcFlash` Engineering (`wojo`)

- **Robert Wojciechowski** (X: [`@rwojo`](https://x.com/rwojo) · GitHub: [`@wojo`](https://github.com/wojo)): patches `0166`-`0173`, `0180`-`0181`, `0190`-`0196`, `0201`-`0203`, `0221`-`0235`, `0248`-`0257`, `0260`-`0268` (`KV_SPLIT=1` + `ATTN_PF_CUDA`/`longpf`, `L20` history reuse, `KV_MIRROR` prefill + batched `emitMulti`, BeastLlama 8-bit `k2=16` `.lanes`, `CQSP-64` Stage A+B row-owned encoder attention, `PF_16K` fallback, register-resident `attn_pf` softmax, `LIN2_ROT` two-tile folded `wo_a`, compact live `x3ld` tiles, `DS_HEAD2_MAX_ROWS`, `HYBRID_FULL_HISTORY` 1M suffix index, numeric `reasoning_effort 1..100`, `GRAPHS_PRIME`, owned-row Engram prefill `ENGRAM_OWN_PF`, `SHARED16_COMBINE`, `PF_QK=2`, `GM_FIXED`, `ENGRAM_X8_TP`, `KV_BULK_PREFIX`, `LIN3`, `X3LD_ISSUE`, `DS_HEAD2_WIDE3`, `X3LD_T8`, and PTX `acq_rel` synchronization), 6 built-in presets (`turbo`/`quality`/`rb-quality`/`sprint`/`balanced`/`strict`), `scripts/switch.sh`, `scripts/session_cache.py`, unencrypted direct CX7 fabric sync + BuildKit Dockerfile, `tools/capability_supplement.py`, and full SparkModelBench Protocol 5 / ReceiptBench `v0.8` verification.
