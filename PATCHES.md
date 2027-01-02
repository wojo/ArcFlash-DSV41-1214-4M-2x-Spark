# Patch inventory for `zig/patches-upstream`

ArcFlash `v1.8.0` carries **338 patches** against [ashhart/TensorFold `1ce28b9630b8`](https://github.com/ashhart/TensorFold/commit/1ce28b9630b8a76c5a218bcc0b10d3fe15d7537e). Patches `0001..0292` and `0294..0315` match [ArcFlash-DSV41-1214-4M-2x-Spark `v1.7.1`](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/commit/08dfe060) byte for byte. Apply `0001..0292` and `0294..0339` in filename order. The intentional gap at `0293` keeps shipped test identifiers stable.

Build input hashes are `3da3aff45295` for the default recipe and `0a5c4ae03368` with `CUDA_135=1` (from `v1.7.1` `9175258e331a` / `7793f142658d`). All-off parity is verified `39/39` `exact.py` IDENTICAL and `OOD-15` `240/240` `coarse_KL=0.000000` (`Top1=100.0%`) on 2x GB10.

---

### v1.8.0 Speed, Cache, Grammar, Mia `v1.7.2` Backports & Gap-Closers (`0316..0339`)

Proven GB10 hardware-gated winners resolve automatically per profile in `scripts/config.sh` (`v180_defaults()`); unpromoted trials stay `0`/off by default. See [credits](CREDITS.md#v180-speed-cache-grammar--mia-v172-ports-03160339).

| Patch | Origin | Control & Default | Scope |
|---|---|---|---|
| `0316-dsv41-block-verify.patch` | `@micachi` ([TensorFold #12630](https://github.com/ashhart/TensorFold/pull/12630)) | `BLOCK_VERIFY=0\|1` (default `0`, opt-in) | Mathematically exact Block Verification for `T > 0` sampling adapted to `0299`/`0308` TP2 DSpark chains (`+2.05%` C1 `T=0.6` / `+5.2%` `nuc T=0.6` when paired with `0325`; kept opt-in after live ReceiptBench C4 `-4.3%` and sprint C4 `-5.0%` gates showed host whole-row gather contention at C=4). |
| `0317-dsv41-ced-prefix-and-tail-timing.patch` | ArcFlash | `CED_PREFIX=0\|1` (`1` when `CED_DEVICE=1`), `TAIL_TIMING=0\|1` (`0`) | Exact `P = N - 1` consumed-prefix CED reuse across sampled/changed-final-token requests plus opt-in synchronized short-tail phase attribution (`21/21` exact SHAs; `-14%` to `-15%` 58.8K warm replay paired with `0327`). |
| `0318-dsv41-corpus-suffix.patch` | `@micachi` ([TensorFold #12631](https://github.com/ashhart/TensorFold/pull/12631)) | `CORPUS_SUFFIX=0\|1` (default `0`, opt-in single-tenant only) | Volatile 3 MiB/owner cross-request corpus suffix drafting behind Hybrid Contains; strictly `0` on benchmarks and shared service. |
| `0319-dsv41-auto-tools-with-format.patch` | `@lxman` ([Mia #386](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/386)) | Always active (parser/grammar) | Joint XGrammar structural tag allowing `tool_choice: auto` alongside `response_format` JSON schemas over `0309` (live SM121 `libtfgrammar.so` gate PASS). |
| `0320-dsv41-copy-adapt.patch` | ArcFlash (clean-room) | `COPY_ADAPT=0\|1` (default `0`) | Guarded C1 adaptive verbatim continuation widening; kept opt-in because existing `HYBRID_MAX_ROWS=64` + `COPY_SKIP_DRAFT` already widens cleanly. |
| `0321-dsv41-tool-key-order.patch` | ArcFlash (clean-room) | `TOOL_KEY_ORDER=0\|1` (default `1` on `turbo`/`quality`/`rb-quality`/`sprint`) | Remembers model-emitted JSON key serialization order for recent tool calls and restores it when clients resend reordered keys with identical values (`21/21` SHAs; `0 -> 24,576 / 24,583` cached, `4.737 s -> 0.207 s`, `22.9x` faster on live GB10). |
| `0322-dsv41-host-memory-and-engram-trim.patch` | ArcFlash (clean-room) | `HOST_MEMORY=0\|1` (`1` on active presets), `ENGRAM_IDLE_TRIM_S=0..86400` (`0`) | Reports live `host_mem_available_bytes` in `/health` with zero overhead (`21/21` SHAs); optional idle Engram page reclaim stays `0` by default. |
| `0323-dsv41-roce-wfe.patch` | Mia `v1.7.0` `0183` (`@zurih` / `@jcartu` MIT) | `ROCE_WFE=0\|1` (`0`), `ROCE_WFE_SPIN` (`2048`) | Opt-in `aarch64` `FEAT_WFxT` `WFET` RoCE doorbell parking (`21/21` SHAs; kept `0` by default because our engine already naps at `4.5%` idle CPU and `spin=2048` adds `-0.5%` wakeup overhead on fast `sprint` steps). |
| `0324-dsv41-fast-bpe.patch` | Mia `v1.7.0` `0178` | `FAST_BPE=0\|1` (`1` on active presets) | Fast parallel DeepSeek BPE tokenizer (`matched=true`, `21/21` exact SHAs on both checkpoints). |
| `0325-dsv41-draft-temp-floor.patch` | Mia `v1.7.0` `0186` | `DRAFT_TEMP_SCALE_TOPK` (unset), `DRAFT_TEMP_FLOOR` (unset) | Opt-in regime-aware top-k/nucleus draft proposal temperature scaling and floor (e.g. `0.88` / `0.7`, useful when enabling `BLOCK_VERIFY=1` for C1-heavy `T > 0` workloads). |
| `0326-dsv41-engram-async.patch` | Mia `v1.7.0` `0190` (`@aliasocracy` / Hyperflare) | `ENGRAM_ASYNC=0\|1` (`0`), `ENGRAM_IO_LANES`, `ENGRAM_IO_DEPTH`, `ENGRAM_TRACE` | Persistent multi-lane `io_uring` Engram worker pool (conflicts with `ENGRAM_BULK`); kept `0` by default after regressing `-1.0%` to `-1.4%` vs our warm RAM-cached `io_uring` path (useful for cold NVMe Engram setups). |
| `0327-dsv41-l39-ced-prune.patch` | Mia `v1.7.0` `0171` | `L39_PRUNE=0\|1` (`1` on active presets) | Reuse-only layer-39 CED decoder replay pruning (`21/21` exact SHAs; `-14%` to `-15%` 58.8K warm replay paired with `0317`). |
| `0328-dsv41-calib-comm.patch` | Mia `v1.7.0` `0163` | `CALIB_COMM=0\|1` (`1` on active presets) | Keys automatic CUDA draft calibration cache filenames by comm backend (`roce` vs `nccl`). |
| `0329-dsv41-copy-predict.patch` | Mia `v1.7.0` `0172`/`0188` | `COPY_PREDICT=0\|1` (`0`) | Opt-in widening for confirmed lone greedy OpenAI `prediction` drafts; kept `0` after neutral/`-0.6%` live GB10 gate. |
| `0330-dsv41-lookup-bounds.patch` | Mia `v1.7.1`/`v1.7.2` | Always active | Hardens copy-lookup span bounds checks with zero runtime overhead. |
| `0331-dsv41-router-rows.patch` | Mia `v1.7.1`/`v1.7.2` | Always active | Aligns active router/index row counts cleanly across partial decode/prefill batches. |
| `0332-server-dsml-recovery.patch` | Mia `v1.7.1`/`v1.7.2` | Always active | Recovers malformed DSML tool-call markup cleanly across whole and streamed responses. |
| `0333-server-dsml-alias.patch` | Mia `v1.7.1`/`v1.7.2` | `TOOL_NAME_ALIAS=0\|1` (`0`, opt-in) | Opt-in DSML tool-name alias mapping; kept off by default. |
| `0334-dsv41-pfdense-narrow.patch` | Mia `v1.7.2` (`PR #380`) | `PF_DENSE_NARROW=0\|1` (`1` on active presets) | Narrow prefill dense GEMM dispatch accelerating short prompt tails and replay chunks (`160/223` sprint encoder calls at 127 rows; verified bit-exact on GB10). |
| `0335-dsv41-first-verify-rows.patch` | ArcFlash | `FIRST_VERIFY_ROWS=0\|1\|2` (`0`, opt-in) | Opt-in first-round verify row cap (`-7.5 ms` TTFT p50 vs `-1.8%` decode on GB10; kept opt-in). |
| `0336-dsv41-wide-draft-ceilings.patch` | ArcFlash | `MAX_DRAFT_B6=0..7`, `MAX_DRAFT_B8=0..7` (`0`, opt-in) | Opt-in ForeSpark draft depth ceilings at `B >= 6` / `B >= 8` (conflicts with `LANE_ALLOC=1`; kept opt-in after ABBA gate). |
| `0337-dsv41-active-prefill-yield.patch` | ArcFlash | `PF_YIELD_ACTIVE_ROWS=0\|512..` (`0`, opt-in for `KV_SPLIT=0`) | Active-decode-aware prefill chunk yielding (`1024` cuts synthetic stagger `4.57x` and ReceiptBench `sprint` stagger `1.88x` `1,267.8 -> 674.3 ms` while keeping `5,995-6,021` 32K solo prefill and `OOD-15 KL=0.0`; kept opt-in for interactive low-stagger `sprint`). |
| `0338-dsv41-stream-group.patch` | ArcFlash | `STREAM_GROUP=0\|1` (`0`, opt-in) | Opt-in grouped RB8 streaming histogram kernel for `STREAM_LAYOUT=4` / `STREAM_RB=4` / `ATTN_PF_CUDA=1` (`-0.7%` on `32K..131K` GB10 gate; kept opt-in). |
| `0339-dsv41-ced-reply-logprobs.patch` | ArcFlash | `CED_REPLY_LOGPROBS=0\|1` (`1` when `CED_PREFIX=1` + `CED_FINAL=1` + `CED_CHAT=1\|2`) | Preserves exact CED warm-prefix reuse on `logprobs: true` requests (`0.00000000` cold-vs-warm top-20 logprobs delta across `4,697` cached tokens; `parity_ood_check --mode logprobs` Gate C PASS). |

Note on `0313` (`PF_SEARCH_SPLIT=all`, `PF_ROUTER_SPLIT=1`) and `GRAPHS_PRIME=1`: promoted to default ON on `PROFILE=sprint` (`KV_SPLIT=0`) in `v1.8.0` after GB10 hardware gating verified exact parity and `+1.48%` 32K / `+1.60%` 96K / `+1.00%` 131K cold prefill gains (`0313` remains `0` on `KV_SPLIT=1` profiles).

---

### v1.7.1 Upstream & Community Ports (`0312..0315`)

All four patches are opt-in and default to off/unset. See [credits](CREDITS.md#v171-upstream--community-ports).

| Patch | Origin | Control | Scope |
|---|---|---|---|
| `0312-dsv41-thinkingless-wsp.patch` | `@maybegrim` ([ArcFlash #4](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/4)) | `THINKINGLESS_PATH` (unset), `THINKINGLESS_SCALE=1.0` | Opt-in zero-training WSP / low-rank PEFT steering (`ffn` or TP-sharded `shared_w2`) plus `tf-dsv41 capture-wsp` activation capture. Zero buffers, launches, or graph nodes emitted when unset. |
| `0313-dsv41-prefill-row-split.patch` | `@volfco` ([Mia #376](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/376) `0183`) | `PF_SEARCH_SPLIT=0\|off\|1\|stream\|all`, `PF_ROUTER_SPLIT=0\|1` | TP2 row-halving for eligible replicated-KV (`KV_SPLIT=0`) prefill context searches and unowned router calls (`RG_TC=1` supported). Inactive under `KV_SPLIT=1`; existing row owners keep priority. |
| `0314-dsv41-engram-bulk.patch` | `@totallyareaa` ([Mia #380](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/380) `0139`) | `ENGRAM_BULK=0..64` (default `0`) | Multi-ring Linux `io_uring` sector-packed read-ahead threads for non-urgent Engram batches exceeding 512 merged extents. Independent of `PREPARED_READERS` and `ADMIT_READERS`. |
| `0315-dsv41-prefill-ix.patch` | `@totallyareaa` ([Mia #380](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/380) `0140`) | `PF_IX=0\|1` (default `0`) | Standalone CUDA prefill streaming index kernel (`dsv41_ix_pf`) for `STREAM_RB=2` with paged contiguous FP8 keys (`PSH>=7`), including `KV_SPLIT=1`, with Triton fallback. Inactive on the shipped `STREAM_RB=4` path. |

Explicit exclusions from Mia `#380`: `0137` (`PF_COMPACT`, superseded by `GM_FP8=1` on `>=1024`-row prefill), `0138` (`tp.swap`, unused by selected paths), `PF_CSA` (dormant because `ATTN_PF_CUDA=1` + `CQSP` bypass Triton `_fused`), `0140` `PF_PAIR`/`PF_SPLIT` wrappers (incompatible with our `PF_8K`/`PF_16K`/`GM_FP8`/`PF_DENSE_FP8` stack), and `0141` (lossy FP16 expert outputs and prefill pruning).

---

### Full Markov, DSML and prefetch experiments

This overlay preserves all 306 patch files in `acbbd409d6747981da18bd8416c5160b15e2d2e2`. The earlier default build input hash was `6445bea52ff4`. All five new switches default to zero. See [credits](CREDITS.md#community-ports-after-0307).

| Patch | Control | Scope |
|---|---|---|
| `0308-draft-full-markov.patch` | `DRAFT_FULL_MARKOV=1` | TP2 device drafting at 1..16 slots. Apply Markov over the sharded vocabulary, refine an eligible DS_HEAD2 scan after bias and select the local shortlist at each step. DRAFT_TOPK remains independent. CHOOSE still controls the target. |
| `0309-dsml-unoffered-tools.patch` | Parser correction, always active | Whole and streamed chat report well-formed undeclared DSML invokes after the block closes. Preserve explicit tool suppression and incomplete Unicode markers during paced output. Clients must validate names and arguments against their own allowlist before any execution. |
| `0310-l2pf-o-late-reindex-first.patch` | `L2PF_O_LATE=1`, `REINDEX_FIRST=1` | Independently move O behind local score reads and reindex queries to main. Requires branches. New-key SEARCH_FIRST stays independent. Add optional O/F MiB overrides with the same 16-byte alignment as the common budget. |
| `0311-bus-pieces.patch` | `BUS_PIECES=1..64`, `BUS_LEAD_US=0..63` | Alternate L2 hint kernel over the existing O, F and X lists including xc and relocated O. Lead requires pieces. F and X include 410 ns per row after the first. |

The shell previously declared O and F values of 16 and 11 without forwarding them. Unset O/F still inherit `L2PF_MB`, normally 12 MiB. Explicit `L2PF_O_MB=6 L2PF_F_MB=10.75 L2PF_PACE_GBPS=200` is a test configuration. The existing pace default is 150. The X cap, PACK12 alternate F tables and independent head settings retain their prior scope.

For sampled drafts, each next shortlist uses a greedy provisional predecessor. The chain uses its actual preceding token. The proposal distribution can change. Target verification is unchanged. Measure acceptance, elapsed time and output correctness on both ranks before enabling any experiment.

## 1. Base Optimization Stack: `jayleaton` `PF_8K` CUDA/FP8 Kernel Stack (`0001..0147`, 64,575 lines)

- **Source:** [`jayleaton/deepseek-v41-tensorfold-spark`](https://github.com/jayleaton/deepseek-v41-tensorfold-spark) @ `5e5598003aba` (upstream "Wave 14.2" release series, Apache-2.0)
- **Authors:** Jay Leaton (`@jayleaton`), Haki0x (`@Haki0x`, `0146` VL workspace fix), and upstream TensorFold / community contributors — verbatim upstream notice preserved at [`licenses/NOTICE.jayleaton`](licenses/NOTICE.jayleaton).
- **Copied verbatim** alongside `zig/pfdense-table.json`.
- **Highlights:** 8K prefill segments (`PF_8K=1`), workspace aliasing (`PF_WS_SHARE=1`), native CUDA CSA2/SWA prefill attention (`ATTN_PF_CUDA=1`, extended to `KV_SPLIT=1` by patch `0166`), 4-row streaming top-k (`STREAM_RB=4`), E4M3 Tensor Core routed-MoE (`GM_FP8_V2=1`) and dense prefill (`PF_DENSE_FP8=1`), BF16 TC router (`RG_TC=1`), fused/split FP8-comm mHC (`MHC_PF_FUSED`/`SPLIT`/`FP8_COMM`, `MHC_PFDEC=17`), dual-HCA bulk RoCE (`ROCE_BULK=1`), bit-exact `DENSE3_MINB4=1`, `DRAFT_TEMP_ADAPT=1`, VL workspace fix (`0146`), and AOT short-tail enumeration fix (`0147`).

---

## 2. Ported MiaAI-Lab Overlay (`0148..0165`, 5,459 lines)

Ported cleanly from [`MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks`](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks) (`v1.5.2`, `f8a3630`, Apache-2.0) onto `1ce28b9630b8` + `0001..0147`:

| Patch | Upstream Origin | Author(s) | Summary |
|---|---|---|---|
| `0148-mia-0078-server-tcp-nodelay.patch` | Mia `0078` | MiaAI-Lab | Enable `TCP_NODELAY` on HTTP sockets & bounded adaptive SSE flush (`SSE_PACE`) |
| `0149-mia-0085-anthropic-budget-default.patch` | Mia `0085` (PR `#202`) | MiaAI-Lab | Anthropic `thinking: {"type": "enabled"}` accepts omitted `budget_tokens` |
| `0150-mia-0086-whole-reply-withholds-cut-call.patch` | Mia `0086` (PR `#185`) | MiaAI-Lab | Non-streamed chat replies withhold unparseable tool calls cut at `max_tokens` |
| `0151-mia-0094-open-engram-before-check.patch` | Mia `0094` (PR `#243`, fixes `#242`) | **m4rcde** | Open Engram table via `engramSource()` before checking `f.engram_rows == null` |
| `0152-mia-0100-dsml-malformed-param-recovery.patch` | Mia `0100` (fixes `#176`) | MiaAI-Lab | Recover DSML parameters omitting `string="true"\|"false"` |
| `0153-mia-0105-sessions-idle-recency.patch` | Mia `0105` (PR `#245`) | **krunkosaurus** | Preserve idle chat LRU eviction order when sibling chats share a hot prefix |
| `0154-mia-0106-server-effort-budgets.patch` | Mia `0106` (PR `#220`) | **NiloLemos** | Opt-in per-effort reasoning token caps (`--thinking-budget-low` / `--thinking-budget-medium`) |
| `0155-mia-0108-hide-dsml-opener-at-token-limit.patch` | Mia `0108` (PR `#246`) | **krunkosaurus** | Hide bare DSML tool-call opener cut at token limit + Unicode whitespace parity |
| `0156-mia-0117-core-deliver-decode-before-finals.patch` | Mia `0117` (PR `#281`, `#279`) | **lxman** | Deliver active decode tokens (`deliverReady`) before blocking on non-join `runFinals()` |
| `0157-mia-pr287-0119-count-piece-gpu-time-as-prefill.patch` | Mia PR `#287` (fixes `#286`) | **hackenschere** *(tested & ported by wojo)* | Count piece GPU time as prefill so `PREFILL_SHARE` keeps active decoders smooth |
| `0158-mia-pr292-0119-sessions-forget-damaged.patch` | Mia PR `#292` (fixes `#289`) | **lxman** | Backport TensorFold `#9830` `forgetDamaged()` and slot growth recovery |
| `0159-mia-0116-dsml-nested-markup.patch` | Mia `0116` (PR `#273`, fixes `#266`) | **lxman** | Support unspaced `<｜DSML｜parameter>` and balanced nested DSML tool-call markup |
| `0160-mia-0090-0092-0107-session-marks.patch` | Mia `0090`+`0092`+`0107` (PR `#247`) | **NiloLemos**, **krunkosaurus**, MiaAI-Lab | `TF_DSV41_SESSION_MARKS=1` (system/rewind snapshots + short shared prefix fallback, adapted to `max_slots=32` & `vision_cuda`) |
| `0161-mia-0099-prefill-oldest-share.patch` | Mia `0099` (PR `#239`, fixes `#238`) | **krunkosaurus** | `TF_DSV41_PREFILL_OLDEST_PCT` anti-starvation floor for oldest admitted prompt |
| `0162-mia-0114-tool-choice-none-keep-prompt-tools.patch` | Mia `0114` (PR `#277`, fixes `#272`) | **lxman** | Keep rendered tools in prompt when `tool_choice="none"` to preserve prefix cache |
| `0163-mia-0001-float-linear-engram-wkv.patch` | Mia `0001` | MiaAI-Lab | `engram.wkv` BF16 float-linear and MoE prefill plain dispatch for `2.92 bpw` weights |
| `0164-mia-0002-exl3-v2-markov-and-ape.patch` | Mia `0002` | MiaAI-Lab | EXL3 v2/v3 `markov_w1/w2` and `compressor.ape` checkpoint loading |
| `0165-mia-0005-0079-fast-plain-bf16-cublaslt.patch` | Mia `0005`+`0079` (PR `#217`) | MiaAI-Lab, **wojo** | cuBLASLt BF16 Tensor Core `PlainBlas` (4×8 MiB per-stream workspaces; keeps `.ix_wp` FP32 so `RG_TC=1` stays active) |

---

## 3. 4M Turbo Custom Patches (`0166..0173`, 3,068 lines)

Authored by Robert Wojciechowski (`@wojo`, Apache-2.0) to make **`4.0M` `KV_SPLIT=1`** match or outperform unsplit `2.0M` (`KV_SPLIT=0`) across `8K–256K` prefill, concurrent TTFT, and multi-stream decode, and to add native `cache_salt` isolation and `prompt_logprobs` / `echo=true` scoring on `dsv41-cuda`:

| Patch | Lines | Files | Summary & Role |
|---|---:|---|---|
| `0166-dsv41-attn-pf-cuda-kv-split.patch` | 131 | `block_prefill_attn.zig`, `kv_emit_check.zig`, `longpf.zig` | Lifts `!e.o.pool.?.split` guards so `ATTN_PF_CUDA=1`, fused `wo_a`, and `longpf` union-cap overflow run under `KV_SPLIT=1`, unlocking full native CUDA `PF_8K` prefill on a `4.0M` split KV pool. |
| `0167-dsv41-kv-split-history-reuse.patch` | 204 | `cuda_kv.zig`, `kernels_ops.zig`, `kv/split.zig` | Caches `KV_SPLIT_HISTORY` `w.kx.recv` across shared-source index layers (`L20 → L24/28/32/36`), eliminating 4 of 5 `L20` `hist_gather` + RoCE `allGather` passes per chunk (`-61.5%` split-KV prefill RoCE bytes). |
| `0168-dsv41-kv-mirror-prefill-and-emit-multi.patch` | 124 | `block_prefill_attn.zig`, `block_prefill_emit.zig`, `kv_mirror_test.zig` | Reads directly from the local `KV_MIRROR` during prefill when queried spans fit inside the mirror, unlocks batched `emitMulti` (`piece_runs` + `replay_runs`) under `KV_SPLIT=1`, and skips wasted `mirrorStore` writes past `KV_MIRROR`. |
| `0169-dsv41-skip-mirror-fill-past-mirror.patch` | 57 | `cuda_kv.zig`, `cuda_kv_mirror.zig`, `sessions_gpu.zig` | Short-circuits dead RoCE `Mirror.fill()` rebuilds when restoring cached prefixes past `KV_MIRROR`. |
| `0170-dsv41-k4-skip-redundant-memset.patch` | 25 | `forward_prefill_k4.zig` | Drops a redundant `3.2 GiB` full-slab memset inside `k4Acquire()` (`1,017 ms → 132–148 ms` per cold `>8K` allocation), making `PF_KEEP_WS=0` essentially free while preserving idle RAM headroom. |
| `0171-dsv41-adaptive-plain-streams.patch` | 161 | `draft/calib_env.zig`, `draft/depth.zig`, `draft/lanes.zig`, `draft/policy.zig`, `env_validate_test.zig` | Fixes upstream `HeldMismatch` crash in `DRAFT_PLAIN_STREAMS` (`draft/policy.zig`) and adds `TF_DSV41_PLAIN_CONF_MAX` adaptive cutoff (opt-in via `DRAFT_PLAIN_STREAMS=6`; default `0` runs full DSpark drafting across all concurrency levels). |
| `0172-dsv41-cache-salt.patch` | 758 | 16 files (`sessions/prefix.zig`, `sessions/store*.zig`, `sessions_gpu.zig`, `target.zig`, `vision_key.zig`, `forward*.zig`, `lane_rounds.zig`, …) | Native `cache_salt` isolation in the `dsv41-cuda` prefix KV store (RAM, GPU, and NVMe session tiers) so multi-tenant clients and SparkModelBench v2 cold-prefill verification (`cold_cache_verified: true`) isolate prefix namespaces cleanly without flushing the shared pool. |
| `0173-dsv41-prompt-logprobs.patch` | 1,608 | 22 files (`pointwise.cu`, `prompt_logprobs.zig`, `forward_prefill.zig`, `block_prefill*.zig`, `target.zig`, `draft/lanes.zig`, …) | Native `prompt_logprobs` and `/v1/completions` `echo=true` CUDA kernel across `TP=1..4` (handles multi-piece 8K prefill, distributed vocabulary log-softmax over TP ranks, and exact token-aligned logprob reporting; `0` non-finite tokens across `54,957` scored tokens). |

---

## 4. Verified Non-Lossy Upstream & Community Patches (`0174..0179`, 2,748 lines)

Backported cleanly onto `1ce28b9630b8` + `0001..0173` (Apache-2.0):

| Patch | Lines | Author(s) | Upstream Origin | Summary & Role |
|---|---:|---|---|---|
| `0174-dsv41-split-kv-compact-union.patch` | 676 | **ashhart** | TensorFold upstream | Omits padding from negotiated split-KV prefill unions (`KV_SPLIT_COMPACT=1`) and verifies exact top-k selection tie agreement across TP ranks before packing. |
| `0175-dsv41-engram-demand-priority.patch` | 272 | **ashhart** | TensorFold upstream | Prioritizes full Engram demand groups ahead of queued read-ahead in both Linux and Darwin reader pools, preserving extent order and payload bytes. |
| `0176-server-tool-grammar-defs-pattern.patch` | 398 | **lxman** | Mia PR `#307` (fixes `#303`/`#304`/`#305`) | Fixes DeepSeek DSML tool grammar probe, hoists local `$defs`/`definitions` in `.json` mode, rewrites unanchored regex patterns for xgrammar v0.2.8, and orders required object properties first. |
| `0177-server-tool-choice-none-dsml-strip.patch` | 275 | **lxman** | Mia PR `#308` | Strips suppressed DSML/tool-call envelopes on whole and streamed replies under `tool_choice="none"` while keeping tools in the rendered prompt for prefix cache hits. |
| `0178-cuda-graph-cache-retry.patch` | 305 | **hackenschere** | TensorFold upstream | One failed CUDA graph capture no longer disables graphs for the lifetime of the server: held graphs stay active, new keys retry after 64 steps with exponential backoff (disabling only after 8 consecutive failures). |
| `0179-dsv41-index-tp-shard-embed-mmap.patch` | 822 | **ashhart** | TensorFold upstream | **2× faster** O(N²) TP-sharded long-context indexer selection (`TF_DSV41_INDEX_TP_SHARD`, default `1` on `TP>1`, bit-exact `[h, topk]` all-gather with zero new Triton cubins) + zero-copy reclaimable ATS file-mmap of BF16 `embed.weight` (`TF_DSV41_EMBED_MMAP`, auto on Linux ATS GPUs, reclaiming **`~644 MiB/rank`** / `~1.26 GiB` across 2× GB10). |

---

## 4b. BeastLlama `k2=16`, Mia `v1.6.0`/`v1.6.1` Backports & `v1.0.0` 4M Turbo Wins (`0180..0196`)

| Patch | Author(s) | Upstream Origin | Summary & Role |
|---|---|---|---|
| `0180-dsv41-x3-k2-16-shared-expert.patch` | **wojo** | BeastLlama `v1.0` | Instantiate `x3ld`/`x3pf`/`x3ld_epi` `K2` range `(2, 16)` for 8-bit (`k2=16`) shared experts. |
| `0181-dsv41-k2-16-strips-fallback.patch` | **wojo** | BeastLlama `v1.0` | Fall back to `.strips`/`x3seg` for 8-bit (`k2=16`) dense projections (`block_attn`, `block_fused`, `block_prefill`, `block_prefill_attn`). |
| `0182-mia-0121-cancel-whole-replay-prefill.patch` | **olivierzach** *(ported by wojo)* | Mia `0121` (PR `#285`) | Cancel whole-prompt replay prefill promptly on client disconnect between complete Forward segments (adapted to `pf.segmentRows` for 2K/4K/8K). |
| `0183-mia-0122-body-read-deadline-slow-uploads.patch` | **alessio-ds** | Mia `0122` (PR `#294`) | Bounded `600 s` HTTP body read deadline (`4 KiB/s` budget) for slow uploads. |
| `0184-mia-0126-prepared-only-boot.patch` | **lxman** *(ported by wojo)* | Mia `0126` (PR `#274`) | Opt-in `PREPARED_ONLY=1` checkpoint-free boot with manifest publication & verification (adapted to `1ce28b96` 5-arg `prepared.keyFor`). |
| `0185-mia-0128-vision-sidecar-single-copy.patch` | **NguyenPhan2810** *(ported by wojo)* | Mia `0128` (PR `#278`) | Single-copy f32-aligned vision sidecar BF16 image rows. |
| `0186-mia-0131-dsml-orphan-param-recovery.patch` | **npushkarev** | Mia `0131` (PR `#262`) | Recover self-aborted orphan DSML parameter openers in both whole and streaming parsers. |
| `0187-mia-0132-cuda-fusedec-and-x3seg-rotin.patch` | **npushkarev** *(ported by wojo)* | Mia `0132` (PR `#263`) | Bit-exact native sm_121 CUDA Engram `_fuse_dec` (`TF_DSV41_CUDA_FUSE_DEC=1` default) + `x3seg.cu` branchless exact `bf16_sq_f64` RMSNorm & L2 `evict_last`/`evict_first` hints (verified 100% compatible with BeastLlama `k2=16`; leaves 8-bit/BF16 `engram.wkv` untouched). |
| `0188-mia-0133-anthropic-system-reminder-attach.patch` | **MiaAI-Lab** | Mia `0133` | Attach trailing `<system-reminder>` blocks to `tool_result` on Anthropic `/v1/messages`. |
| `0189-mia-0135-prompt-window-joins-its-prefetches.patch` | **hackenschere** | Mia `0135` (PR `#314`) | Join forked L2 prefetch side streams at end of `longpf.window` (and `dropForks()` on error), fixing `CUDA_ERROR_STREAM_CAPTURE_ISOLATION (905)` on wide captures. |
| `0190-cuda-host-mmap-populate-dontfork.patch` | **wojo** | Tier-1 Lossless | Linux `mmap(MAP_PRIVATE\|MAP_ANONYMOUS\|MAP_POPULATE)` + `madvise(MADV_DONTFORK)` + `cuMemHostRegister_v2` in `zig/src/cuda/memory.zig` (`HostBuffer`) & `download_stage.zig` to eliminate `kcompactd` compaction stalls and protect RDMA buffers from fork CoW. |
| `0191-dsv41-dense3-k2-16-lanes.patch` | **wojo** | BeastLlama `v1.0` | Promote BeastLlama `v1.0`'s 325 8-bit (`K2=16`) multi-strip dense projections (`attn.*`, `head`, `engram.wkv`, `shared`, `comp`) from `0181`'s `.strips`/`x3seg` fallback up to full fast `.lanes` across `dense3`, `dense3_m8`, `dense3_rot`, `lin2`/`lanesc`, `pfdense_k16` FP16 `.lanes`, and `pfdense_fp8` E4M3 `.lanes` (keeping `0181` intact as fallback for `n=128` / non-`dense3` widths). |
| `0192-dsv41-engram-wkv-tp-col.patch` | **wojo** | `v1.0.0` 4M Turbo | Column-parallel TP=2 sharding of BF16 `engram.wkv` across ranks (`-315 MiB` cluster UMA saved, halves per-rank Engram DRAM bandwidth, bit-exact). |
| `0193-dsv41-marks-close-end-gap.patch` | **wojo** | `v1.0.0` 4M Turbo | 16-token end-gap cut in `kv/marks.zig` for near-100% (`99.91%`) prefix cache reuse on warm replays. |
| `0194-dsv41-prefill-decode-rows.patch` | **wojo** | `v1.0.0` 4M Turbo | Wire `TF_DSV41_PREFILL_DECODE_ROWS` (default `2048`) so solo prompts run full `8064`-row `PF_8K` chunks while concurrent prefill-during-decode caps chunks to `2048` rows (sub-second stream gap + full FP8 prefill speed). |
| `0195-dsv41-draft-attn-split-rows.patch` | **wojo** | `v1.0.0` 4M Turbo | Add `TF_DSV41_DRAFT_ATTN_SPLIT_ROWS` (default `5`, occupying 40/48 SMs on GB10) for lossless DSpark draft attention speedup. |
| `0196-dsv41-prefill-fp8-tc-min-rows-1024.patch` | **wojo** | `v1.0.0` 4M Turbo | Unify all 4 prefill reduced-precision thresholds (`RG_TC`, `PF_DENSE_FP8`, `GM_FP8`, `mhc_split`) at `>= 1024` rows (zero extra VRAM under `PF_WS_SHARE=1`), keeping short batches in pure FP16/BF16 while running long `PF_8K` prefills at full FP8/TC throughput. |
| `0197-dsv41-gm-ahead-x3gm3-l2-prefetch.patch` | **ProprietaryLegal** *(ported by wojo)* | Mia PR `#324` (`0141`) | Bit-exact `cp.async.bulk.prefetch.L2.global` weight prefetch (`TF_DSV41_GM_AHEAD=1`) in `x3gm v3` routed-MoE prefill experts (`<1024`-row chunks; `8K` cold prefill `+9%`, zero bit changes). |
| `0198-dsv41-engram-x8-exact-small-windows.patch` | **ProprietaryLegal** *(ported by wojo)* | Mia PR `#325` (`0142`) | Bit-exact 8-bit E4M3 `engram.wkv` packing (`TF_DSV41_ENGRAM_X8=1`, verified exact against cuBLASLt at boot) for `2..16`-row DSpark decode on float-linear BF16 `engram.wkv` checkpoints (Mia `2.92 bpw` ONLY: `+3.4–4.3 tok/s` decode, `94.3` peak code, `167.9` peak `C=8`, `0.0000` fidelity drift; default `0` for BeastLlama `3.00 bpw` compatibility). |
| `0199-dsv41-prepared-readers-direct-io.patch` | **ProprietaryLegal** *(ported by wojo)* | Mia PR `#327` (`0144`) | Multi-threaded `8 MiB` `O_DIRECT` prepared-weight boot reads (`TF_DSV41_PREPARED_READERS=4`), bypassing page cache and cutting warm restart time by `-60%` (`102s → 41.9s` on BeastLlama). |
| `0200-dsv41-admit-readers-parallel-marks.patch` | **ProprietaryLegal** *(ported by wojo)* | Mia PR `#327` (`0145`) | Multi-threaded startup codebook mark validation (`TF_DSV41_ADMIT_READERS=16`), cutting ~47,887 quantized-group mark checks from `~10s → ~1s` while preserving exact first-in-plan error reporting. |
| `0201-dsv41-gm-fp8-l2-prefetch.patch` | **wojo** | `v1.1.0` 4M Turbo | Extends bit-exact `cp.async.bulk.prefetch.L2.global` L2 weight prefetch (`TF_DSV41_GM_FP8_AHEAD=1`) to all `x3gm_fp8 v2` routed-MoE prefill kernels (`gu128`, `dn256`, `dn128`, `acc16`) used on `>=1024`-row prefill chunks across BOTH Mia `2.92 bpw` and BeastLlama `3.00 bpw`. |
| `0202-dsv41-marks-min-rewind-threshold.patch` | **wojo** | `v1.1.0` 4M Turbo | Require `n >= r.rewind_min` (`4096`) before saving extra mid-prompt system marks in `kv/marks.zig`, preventing arbitrary mid-turn splits on short multi-turn prompts while keeping `99.9%+` warm replay reuse above `4,096` tokens. |
| `0203-dsv41-longpf-fused-woa-shape-and-min-rows-test.patch` | **wojo** | `v1.2.0` Bugfix | Slice `shape[1] = b - a` on args `12, 17, 18` (`out`, `x8`, `xsc`) inside `longpf.zig:blockCall()` when `KV_SPLIT=1 + PF_8K=1` splits a 20-arg fused `wo_a` `tf_dsv41_attn_cuda_v1.pf` launch, fixing the Mia `1M` context probe (`1,048,575 % 8064 = 255` rows) `error.WrongArgument` crash + updating `block_prefill_attn.zig`'s test threshold to `1024`. |
| `0204-tp-plan-draw-awake-cpu.patch` | **PLI Labs** *(ported by wojo)* | PLI `0241` | `TF_TP_PLAN_DRAW=1`: re-open the follower RDMA plan socket (up to 32 tries) until its NIC RX queue hashes onto an awake/spinning CPU core (`cfg.resolvedRoceCpu()` / `plan_pin`), eliminating idle-core wakeup jitter on every TP round. |
| `0205-dsv41-attn-write-cuda-kernel.patch` | **PLI Labs** *(ported & extended by wojo)* | PLI `0243` | `TF_DSV41_ATTN_WRITE=1`: native sm_121 CUDA decode attention kernel (`90,240 B` SMEM, Tensor Core `qmm_frag`) for 2..64-row decode rounds, extended with fused `ROT_FOLD` bit-1 (`RotIn`) variants (`tf_dsv41_attn_wr_rot*`) wired into both `kernels_ops.zig` and `kernels_attn_rot.zig`. Bit-exact. |
| `0206-dsv41-router-wide-kernel.patch` | **PLI Labs** *(ported by wojo)* | PLI `0227` | `TF_DSV41_ROUTER_WIDE=1`: multi-row wide CUDA router GEMV (`router_wide.cuh`) accelerating 17..1023-row prefill chunks and 17..64-row `C=8` decode rounds alongside `RG_TC=1`. Bit-exact. |
| `0207-dsv41-router-round-kernel.patch` | **PLI Labs** *(ported by wojo)* | PLI `0238` | `TF_DSV41_ROUTER_ROUND=1`: fused single-launch 512-thread router + group-selection kernel (`router_round.cuh`) replacing 2 launches (`narrow` + `select_group`) on 9..16-row backbone decode rounds. Bit-exact. |
| `0208-dsv41-search-first-side-stream.patch` | **PLI Labs** *(ported by wojo)* | PLI `0236` | `TF_DSV41_SEARCH_FIRST=1`: overlap index-key search projection (`ix_wp`, `ix_k`, `idx_store`, `idx_topk`) on the side stream ahead of main attention while preserving Triton `_plain`, `KV_MIRROR`, `IDX_IOTA`, and graceful fallback for EXL3 compressors (BeastLlama `K2=16`). Bit-exact. |
| `0209-dsv41-engram-worker-core-affinity.patch` | **PLI Labs** *(ported by wojo)* | PLI `0209` | `TF_DSV41_ENGRAM_CPU=auto` + `TF_DSV41_ENGRAM_SPIN_US=5000`: pin the Engram gate worker off the launch thread's core onto a fast core excluding pinned RoCE/plan CPUs, with optional brief spin between rounds. Bit-exact. |
| `0210-dsv41-x3ld-epi-gu-ahead-wide-fill.patch` | **PLI Labs** *(ported & extended by wojo)* | PLI `0211` / Mia PR `#328` | Opt-in `TF_DSV41_X3LD_EPI_PD_GU`, `_GU_WIDE`, `_GU_FILL` gate/up read-ahead, wide tiles, and idle-CTA tail fill under `X3LD_EPI=1` (extended with `K2=(2, 16)` instantiations for BeastLlama and `C=8` `nexp < P` safety). Bit-exact. |
| `0211-dsv41-k4-leave-ending-first-debt-bound.patch` | **PLI Labs**, **ajbmachon** *(ported by wojo)* | PLI `0231`/`0232`/`0233`/`0239`, TensorFold `79e082b8ae` | Immediate `k4Leave` 4K/8K workspace release on mid-prefill slot cancel + `TF_DSV41_ENDING_FIRST=1` (short-prompt TTFT priority with 4-turn anti-starvation cap) + opt-in `TF_DSV41_DEBT_BOUND` (cap solo prefill fair-share debt). Bit-exact. |
| `0212-tp-fate-threads-and-calib-measure-file.patch` | **PLI Labs** *(ported by wojo)* | PLI `0210`/`0240` | `TF_TP_FATE_THREADS=1` (zero-overhead `/proc` thread wait-point dump on rank failure before abort hooks) + `TF_DSV41_CALIB=measure` with `TF_DSV41_CALIB_FILE` (measure/store this boot while pricing drafts from a fixed table for reproducible A/B testing). |
| `0213-dsv41-router-own-with-vision.patch` | **PLI Labs** *(ported by wojo)* | PLI `0250`+`0255` | `TF_DSV41_ROUTER_OWN=1` (with vision `splitText` plan fix): under `MHC_PF_SPLIT=1`, each rank routes its own half of a text segment's rows before gathering the experts' input and routes (works with `PF_8K=1`, `RG_TC=1`, `ROUTER_WIDE=1`, `IMAGES=native`, and both BF16/FP8 split-comm paths). Bit-exact. |
| `0214-dsv41-attn-write-few-cuda-kernel.patch` | **PLI Labs** *(ported & extended by wojo)* | PLI `0252` | `TF_DSV41_ATTN_WRITE_FEW=1`: specialized sm_121 CUDA decode attention kernel (`attn_wh.cuh`, `87,680 B` SMEM, 16 heads/block, 4 clusters/row at 1..2 rows and 2 clusters/row at 3..4 rows) extended with fused `ROT_FOLD` bit-1 (`RotIn`) variants (`tf_dsv41_attn_wh_rot*`) wired ahead of `attn_wr` in both `kernels_ops.zig` and `kernels_attn_rot.zig`. Bit-exact. |
| `0215-dsv41-pfdense-fp8-4bit.patch` | **PLI Labs** *(ported by wojo)* | PLI `0257` | Extends `TF_DSV41_PF_DENSE_FP8=1` (`pfdense_fp8.cuh` + `pfdense_fp8_dec.cuh` + `pfdense_k8.cu` 128/256/`acc16` variants) to 4-bit (`K2=8`) EXL3 dense weights (`Plus-Ten 2.8bpw`), automatically covering `rot_quant2`, `swiglu_rot_quant`, fused `attn_pf` `wo_a`, and FP8 GEMMs. |
| `0216-dsv41-short-join.patch` | **PLI Labs** *(ported by wojo)* | PLI `0261` | `TF_DSV41_SHORT_JOIN=1`: joins short prompt pieces (33..511 rows, in classes 33..127 / 128..255 / 256..511) and decoder replay tails (33..127 rows) from concurrent chats into one multi-segment program while preserving exact per-piece kernel choices via `Emitter.like`/`kind()` and per-piece failure isolation (`Piece.failed`). Compatible with `PF_8K=1` and `KV_SPLIT=1 + KV_MIRROR=16384`. Bit-exact. |
| `0217-dsv41-stream-ordered-workspace-clear.patch` | **PLI Labs** *(ported by wojo)* | PLI `0263` | Stream-orders boot/setup clears (`engram_x8.pack`, `plain_blas.compareTwin`, `dspark_dev.Chain.init`, `cuda_kv.initDedup`) onto their non-blocking CUDA streams and synchronizes after `Runner.bind` default-stream zeroing (`forward_prefill_k4.zig` already dropped its redundant clear in `0170`). |
| `0218-dsv41-ds-head2.patch` | **PLI Labs** *(ported & extended by wojo)* | PLI `0245` | `TF_DSV41_DS_HEAD2=1`: two-step DSpark output head (`ds_head2.cuh`, 2-bit scan + in-place 6-bit top-4/2048 refinement before `dsCandidates`, `~260 MB/rank`, `-0.59 ms/round`), extended to support both R1 `.dense3` (`.lanes`, including BeastLlama 8-bit `k2=16`, Plus-Ten 4/6-bit, Mia 6-bit via `lanesUnpack`) and upstream `.linear` (`.strips`) with lockstep cross-rank fallback on unsupported heads. |
| `0219-dsv41-ix-wp-kernel.patch` | **PLI Labs** *(ported & extended by wojo)* | PLI `0235`+`0242` | `TF_DSV41_IX_WP_KERNEL=1`: native sm_121 CUDA `attn.ix_wp` kernel (`ix_wp.cuh`) for 2..12-row decode windows (and cuBLASLt BF16 elsewhere) over exact BF16 twins (`+6.4 MiB/rank`), verified bit-exact against cuBLASLt at boot while keeping original `.f32_via_bf16` weights intact for prefill `RG_TC=1`. |
| `0220-server-single-pass-reply-spans.patch` | **MiaAI-Lab** *(ported by wojo)* | Mia PR `#331` (`0147`) | Single-pass `replySpans` (`spansBetween` in `zig/src/server/prompt.zig`): remembers each opener's next offset instead of rescanning from turn `i` on every turn, cutting multi-turn TTFT overhead from O(turns × len) to O(len). |
| `0221-dsv41-session-rewind.patch` | **hackenschere** *(ported & adapted by wojo)* | Mia PR `#316` (`0138`) | `TF_DSV41_SESSION_REWIND=1`: edited, shortened, or forked prompts resume at the last shared KV page boundary inside a longer RAM/NVMe entry by re-running 2,672 read-only encoder rows (rebuilding rings, carries, Engram tail, and CED stash). Adapted for `KV_SPLIT=1` + `KV_MIRROR=16384`, `MHC_PF_SPLIT=1`, `0172` `cache_salt`, `vision_key`, and opcode `51`. |
| `0222-dsv41-configurable-session-min.patch` | **wojo** | `v1.3.0` | `TF_DSV41_SESSION_MIN` sets the minimum aligned snapshot position (multiple of 16, default 64). At 512 the first eligible prompt has **513 tokens**. A 148-token prompt avoids the 144+3 split even after a damaged restore. Arrivals can still span rounds. |
| `0223-dsv41-rg-tc-min-rows.patch` | **wojo** | `v1.3.0` | `TF_DSV41_RG_TC_MIN_ROWS` (16..1024, default 1024) controls BF16 tensor-core routing and `ix_wp`. Mixed-threshold `SHORT_JOIN` runs fall back to individual pieces. Forward, K4 and TBO reserve full-row fallback scratch. AOT and TP agreement use the serving threshold. Test quality before lowering it. |
| `0224-dsv41-kv-mirror-skip-past-bound.patch` | **wojo** | `v1.3.0` | For `PARALLEL=1` single-slot decode, omit discard-page stores at or beyond `endOf(bucketOf(mirror)) + 64` using validated graph settings. `PARALLEL > 1` uses row mode (`e.o.rows == true`) and keeps all stores even with one active request. |
| `0225-dsv41-prefill-even-rows.patch` | **wojo** | `v1.3.0` | `PREFILL_EVEN_ROWS` balances nonzero tails below the threshold within the available budget. Use multiples of 16 in 0..16256. Default 0. |
| `0226-core-admit-coalesce-window.patch` | **wojo** | `v1.3.0` | `ADMIT_COALESCE_MS` waits 0..50 ms on a partially filled idle queue. Engine default 0, measured profiles 3 ms. A lone arrival can pay the full delay. |
| `0227-dsv41-pf16k-prefill-workspace.patch` | **wojo** | `v1.3.0` | Set both `PF_16K=1 PF_16K_MEMORY_OK=1`. Requires PF_4K and PF_8K off. The implicit PF_8K default turns off automatically. Prepare AOT assets for 16,256 rows. |
| `0228-server-dsv41-numeric-reasoning-effort.patch` | **wojo** | `v1.3.0` | Native DeepSeek accepts integers and canonical decimal strings from 1 to 100 in chat `reasoning_effort` (including `chat_template_kwargs`), Responses `reasoning.effort` and Messages `output_config.effort` with thinking enabled. Named presets and `thinking_budget` stay independent. Use `tools/capability_supplement.py --numeric-effort 37` to check the reported effort. |
| `0229-dsv41-pf16k-8k-fallback.patch` | **wojo** | `v1.3.0` | With `PF_16K=1`, prepare AOT assets for both 16,256 and 8,064 rows. Every rank must fit the selected workspace above the floor. Otherwise retry at 8,064 rows, then use the 2,048-row forward. Only one workspace is resident. |
| `0230-dsv41-encoder-phase-profile.patch` | **wojo** | `v1.3.0` | `PF_PHASE_PROFILE=1` or `TF_DSV41_PF_PHASE_PROFILE=1` enables rank-zero CUDA timing summaries for encoder layers 0 through 19 at 1,024 or more rows. Default off. Profiling runs separate segments instead of TBO pairs. |
| `0231-dsv41-pf16k-materialized-index.patch` | **wojo** | `v1.3.0` | Seed short materialized index programs before sizing and sharing the workspace. Covers the 3,952-row first segment at a 64 MiB index budget. |
| `0232-dsv41-forespark-blend-and-host-ms.patch` | **wojo** | `v1.3.0` | Sweep `FORESPARK_BLEND` (default 0.35) and `FORESPARK_HOST_MS` (default 0) without rebuilding. |
| `0233-dsv41-prefill-expert-topp.patch` | **wojo** | `v1.3.0` | `PF_EXPERT_TOPP` is off by default. A value in (0.5, 1] prunes EXL3 prefill independently of decode, retaining at least three routed experts. Invalid slots map to the masked bucket and carry zero weight. |
| `0234-cuda-x3ld-down-acq-rel.patch` | **wojo** | `v1.3.0` | Publish x3ld down slots with the wide gate/up GPU acquire-release atomic between CTA barriers. The last arrival resets the ticket. Slot counting and FMA order stay unchanged. |
| `0235-dsv41-attn-wr-33-48-rows.patch` | **wojo** | `v1.3.0` | With `ATTN_WRITE=1`, set `ATTN_WR_MAX_ROWS=48` or `TF_DSV41_ATTN_WR_MAX_ROWS=48` to test longer written rounds. Range 32..64, default 32. Only P=1 is eligible above 32. The same 256-thread kernel uses 90,240 bytes of shared memory per block. |
| `0236-mia-0146-normalized-role-memo.patch` | MiaAI-Lab | [#331](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/331) | Use separate memo keys for masked text between normalized role tokens. The dedicated 0038 cache takes precedence when enabled. |
| `0237-mia-0147-long-chat-reply-spans.patch` | MiaAI-Lab | [#331](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/331) | Exercise 4,096 turns with one absent opener and a partial last turn. Patch 0220 already implements Mia 0147. |
| `0238-mia-0148-device-top-k.patch` | MiaAI-Lab | [#334](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/334) | Check slot, anchor and position before reusing device candidates. This branch draws after reuse, so the chain receives the current top_k. Cover 0, 1, 20 and 64. |
| `0239-mia-0150-json-copy-shadow.patch` | MiaAI-Lab | [#338](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/338) | Consult the escaped prompt index after weak raw matches. Preserve numbered-line boundaries, indexed suffix lookup and prediction offsets. No new switch. |
| `0240-mia-0151-lin2-multi-tile.patch` | MiaAI-Lab | [#339](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/339) | Extend the existing `LIN2=1` lanes kernel to 17..64 rows in 32-row passes. Keep the linear and cluster dispatch limits. |
| `0241-mia-0152-session-disk-floor.patch` | MiaAI-Lab | [#341](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/341) | Drop a cache entry across ranks when disk parking fails. The engine reserves 8 GiB per filesystem by default. |
| `0242-mia-0153-router-x3ld-fences.patch` | MiaAI-Lab | [#341](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/341) | Reuse the 0234 acquire-release atomic in x3ld. Fence before arrival and after the winning barrier, then reset tickets. Apply the same ordering to the router. |
| `0243-mia-0154-vision-text-prompt-memo.patch` | MiaAI-Lab | [#341](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/341) | Allow text-only prompt memo hits with `VISION=1`. Bypass media and files. The memo key still includes the effort from 0228. |
| `0244-mia-0155-prefill-fairness.patch` | MiaAI-Lab | [#341](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/341) | Bill final prompt passes as prefill. Make debt for solo prefill optional and reconcile the environment inventory. |
| `0245-cuda-dsv41-paired-router-rotations.patch` | npushkarev | [064d4b6d2](https://github.com/ashhart/TensorFold/commit/064d4b6d252e9ee8728dafdc5b984f9ec29a561a) | Assign one warp to each pick and 128-column block. Reuse its BF16 load for gate and up, keeping the FWHT and FP16 rounding order. The launch test covers 17, 24, 32, 33, 48 and 64 rows at both slot counts. |
| `0246-core-bound-forced-close-room.patch` | ashhart | [68c90a708](https://github.com/ashhart/TensorFold/commit/68c90a7085dac718ee8e46176cd5eb880df606cc) | Bound forced thinking-close drafts by the remaining context of each lane. A peer with room continues decoding. |
| `0247-server-fast-partial-tag-scan.patch` | Joshua Warren | [b04ef1125](https://github.com/ashhart/TensorFold/commit/b04ef1125277107373afa685cf7433b1e4dade26) | Skip impossible starts when retaining a partial streaming marker. Compare against the longest proper prefix over short strings, overlapping markers and fragmented UTF-8. |
| `0248-dsv41-engram-own-prefill.patch` | wojo | `v1.3.0` | With `ENGRAM_OWN_PF=1`, limit plain Engram WKV to the rows consumed by this rank’s split text fusion. Preserve the full gather, workspace and strides. Image, unsplit and EXL3 paths retain their original launches. |
| `0249-dsv41-ds-head2-multi-slot.patch` | wojo | `v1.4.0` | With `DS_HEAD2=1`, raise `DS_HEAD2_MAX_ROWS` from 16 to 40 for four or eight five-row slots. Keep a single DSpark pass, split only scan and refinement into groups of up to 16 rows, then select candidates in the original row order. The allowed range is 16 to 64. |
| `0250-cuda-dsv41-dense3-rot-two-tile.patch` | wojo | `v1.4.0` | Set `LIN2_ROT=1` with bit 0 of `ROT_FOLD` enabled to share decoded `wo_a` weights across pairs of 16-row tiles at 17 to 64 rows. This switch is independent of `LIN2` and defaults to 0. Each tile retains its own accumulation order, split counters and rotation. |
| `0251-server-dsv41-thinking-max-pct.patch` | wojo | `v1.4.0` | `THINKING_MAX_PCT` defaults to 0. When the effective reply limit is at least 4,096 tokens after context clamping and any reserve, values 1 to 95 cap default thinking at that percentage of the limit, rounded down. Shorter replies are exempt. Tighter budgets still win. An integer `thinking_budget` bypasses this cap, including 0, which keeps its usual inheritance. Thinking-off requests are unchanged. |
| `0252-dsv41-graphs-prime.patch` | wojo | `v1.4.0` | `GRAPHS_PRIME=1` primes CUDA graphs before serving. It detaches sessions, prefills each slot, runs context bucket 0 from widest to narrowest with at most 16 rows per slot, then warms enabled DSpark passes. It releases every slot and resets the drafter before restoring sessions. The default is 0. The patch also keys draft calibration by `DS_HEAD2_MAX_ROWS` and `LIN2_ROT`. |
| `0253-cuda-dsv41-attn-pf-reg-softmax.patch` | wojo | `v1.4.0` | Each lane of warp zero keeps its running FP32 maximum and sum across key tiles. The operation order, sink and final factors, shared offsets, barriers and 224-byte CUDA argument layout stay unchanged. |
| `0254-dsv41-w12b-full-history-suffix-index.patch` | wojo | `v1.4.0` | `HYBRID_FULL_HISTORY=1` searches committed text using 3-gram and 5-gram chains. It bounds each lookup to 64 probes and each match to 15 tokens. Target verification still decides acceptance. |
| `0255-dsv41-enc-cqsp64-stages-ab.patch` | wojo | `v1.4.0` | `ENC_CQSP64=1` computes both attention panels for each rank's rows. Mode 2 adds owner-only front projections. `ENC_CQSP64_START=0..19` sets the first replicated layer. The default mode is 0. |
| `0256-dsv41-cqsp64-even-rows-and-wave2-polish.patch` | wojo | `v1.4.0` | Support balanced CQSP-64 segments through 16,256 rows. Vote on allocation failure and share split-KV block fetches. Keep Hybrid Spark's recent search on index allocation failure and for media. |
| `0257-cuda-dsv41-x3ld-compact-live-tiles.patch` | wojo | `v1.4.0` | `X3LD_COMPACT_TILES=1` packs live 16-member groups for both gate/up and down above 16 decode rows. |
| `0258-mia-0157-async-nvme-session-parks.patch` | MiaAI-Lab / volfco | [#344](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/344) | Write evicted sessions in the background, prioritize independent restores and agree on progress across ranks. Recheck rewind hits and handle failed parks under the 0241 disk floor. |
| `0259-mia-0158-async-park-restore-priority.patch` | MiaAI-Lab / volfco | [#344](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/344) | Wait for pending writes in submission order only until the new slot has enough pages. Leave later writes running. |
| `0260-dsv41-shared16-combine.patch` | ArcFlash | `v1.4.0` | `SHARED16_COMBINE`. Fuse the K2=16 shared down projection with the routed sum. Other widths keep their existing path. |
| `0261-dsv41-pf-qk.patch` | ArcFlash | `v1.4.0` | `PF_QK`. Specialize compressed prefill query loads. The launcher selects mode 2 when CUDA prefill attention is active. |
| `0262-dsv41-gm-fixed.patch` | ArcFlash | `v1.4.0` | `GM_FIXED`. Specialize routed FP8 prefill for homogeneous expert widths. |
| `0263-dsv41-engram-x8-tp.patch` | ArcFlash | `v1.4.0` | `ENGRAM_X8_TP`. Shard eligible X8 Engram projections over the two ranks. |
| `0264-dsv41-kv-bulk-prefix.patch` | ArcFlash | `v1.4.0` | `KV_BULK_PREFIX`. Exchange only the valid split-KV prefixes over bulk RoCE. Both ranks check geometry before enabling the collective. |
| `0265-dsv41-lin3.patch` | ArcFlash | `v1.4.0` | `LIN3`. Reuse decoded dense weights across three 16-row tiles on eligible LIN2 paths. |
| `0266-dsv41-x3ld-issue.patch` | ArcFlash | `v1.4.0` | `X3LD_ISSUE`. Use predicated issue on the fused X3LD decode path. |
| `0267-dsv41-ds-head2-wide3.patch` | ArcFlash | `v1.4.0` | `DS_HEAD2_WIDE3`. Use wider DSpark head scans on eligible draft windows within the existing row cap. |
| `0268-dsv41-x3ld-t8.patch` | ArcFlash | `v1.4.0` | `X3LD_T8`. Use transposed MMA on eligible fused expert groups with a physical pitch of 1 through 8. Includes stack-wide calibration and agreement tests. |
| `0269-dsv41-register-ID-RB4-barrier-fix-and-tiled-index-vi.patch` | ArcFlash | `v1.5.0` | Register-ID RB4 barrier fix and tiled index view prerequisite for compact 8K workspace (`0270`) and 8-row prepared index search (`0271`). |
| `0270-dsv41-compact-8K-prefill-workspace-and-short-selecto.patch` | ArcFlash | `v1.5.0` | `PF_ENGRAM_REUSE=2` (all `PF_8K` presets): aliases Engram prefill buffers inside the 8K workspace (`-740 MiB/Spark` BeastLlama, `-488 MiB/Spark` Plus-Ten) with short-selector capacity fix. |
| `0271-dsv41-opt-in-8-row-prepared-index-search-STREAM_LAYO.patch` | ArcFlash | `v1.5.0` | `STREAM_LAYOUT=4` (all 6 presets): 8-row prepared index search layout accelerating 128K-307K long prefill (`+3.0%` PT / `+1.3%` BL 307K). |
| `0272-dsv41-prefill-attention-table-and-pipelined-conversi.patch` | ArcFlash | `v1.5.0` | `PF_TABLE=1`, `PF_PIPE=2` (all 6 presets): prefill attention conversion table and 2-stage pipelined conversion (`+2.9%` PT / `+1.6%` BL 128K). |
| `0273-dsv41-dual-CTA-shared16-W2-combine-SHARED16_DUAL.patch` | ArcFlash | `v1.5.0` | `SHARED16_DUAL=1` (`quality`, `rb-quality`): dual-CTA BeastLlama `K2=16` shared+routed W2 combine stacking with `PF_PIPE=2`. |
| `0274-dsv41-opt-in-device-side-CED-terminal-ring-reuse-for.patch` | ArcFlash | `v1.5.0` | `CED_DRAFT_VALID=1`, `CED_DEVICE=1` (all 6 presets): device-side CED terminal ring reuse (`2.0x-2.4x` faster warm prefix replay: `114-132 ms` at 256K). |
| `0275-dsv41-Blackwell-PDL-early-weight-loads-for-small-row.patch` | ArcFlash | `v1.5.0` | `DENSE_PDL=1` (all 6 presets): Blackwell Programmatic Dependent Launch early weight loads for small-row decode (`R1..8`). |
| `0276-dsv41-dynamic-CTA-ballot-taking-T8-transpose-for-thi.patch` | ArcFlash | `v1.5.0` | `X3LD_MIX8=1` (all 6 presets): dynamic CTA ballot taking `T8` transpose for thin expert groups in `R9..64`. |
| `0277-dsv41-narrow-R1.8-QKV-column-split-avoiding-R1-trans.patch` | ArcFlash | `v1.5.0` | `QKV_COLS=1` (all 6 presets): narrow `R1..8` QKV column split avoiding all 32 `R1` transposes (`-0.60 ms` BL / `-0.30 ms` PT at `R1`). |
| `0278-spec-edit-copy.patch` | ArcFlash | `v1.6.0` | `COPY_REWRITE=4` (all 6 presets): copy-aware speculative rewrite drafting (`+23.8%` variable rename, `+8.5%` partial refactor, `+6.8%` suite, `0%` fresh overhead, `100%` exact `token_sha256`). |
| `0279-spec-feedback.patch` | ArcFlash | `v1.6.0` | `DRAFT_LEARN=0` (opt-in, default-OFF): online draft-feedback runtime. |
| `0280-prefill-expert-pair.patch` | ArcFlash | `v1.6.0` | `PF_EXPERT_PAIR=2` (`sprint`): routed MoE expert pairing during long prefill (`+66.7 tok/s` Cold 256K -> `6,705` tok/s, `+54 tok/s` Cold 128K -> `6,810` tok/s). |
| `0281-fitted-dspark.patch` | ArcFlash | `v1.6.0` | `DRAFT_CENSUS=0` (opt-in, default-OFF): offline draft census & fitted DSpark runtime. |
| `0282-ced-warm-replay.patch` | ArcFlash | `v1.6.0` | `CED_FINAL=1`, `CED_DEVICE_WAYS=4`, `CED_REPLAY_IMAGE=1` (all 6 presets): final-window device reuse, 4-way GPU companion LRU, and `-35.7%` compact session replay images (`8.07 MiB` vs `12.56 MiB`). |
| `0283-ced-plain-chat.patch` | ArcFlash | `v1.6.0` | `CED_CHAT=2` (all 6 presets): safe `/v1/chat/completions` admission (`0`=off, `1`=salted, `2`=salted + isolated public chat, `0` cross-salt leakage; `6.1x-6.2x` faster isolated 16K/64K warm chat, `61-73 ms` SMB Warm 256K). |
| `0284-ced-all-slots.patch` | ArcFlash | `v1.6.1` | Native `PARALLEL=1..16` `CED_DEVICE` support (slot IDs `0..15`, ring base & slot-set verification, wrong-slot veto before decoder DMA, rank slot-count agreement). |

### ArcFlash 1.7 development ports

| Patch | Source | Trial or default | Behavior |
|---|---|---|---|
| `0285-engram-off-plan.patch` | @volfco [Mia #368](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/368) | `ENGRAM_OFF_PLAN=1` | Exclude reserved CPUs from the threaded Engram reader pool within the saved Linux mask. The gate already uses its own guard. This pin has no separate NVMe keepalive worker. |
| `0286-gap.patch` | @volfco [Mia #365](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/365) | `GAP=1` | Overlap draft collection, safe keeps, pending-row warmup and eligible graph heads. Keep copy scoring and draft-depth returns. Compare scheduler settings before starting TP2. |
| `0287-front-split.patch` | @volfco [Mia #366](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/366) | `FRONT_SPLIT=mhc,wkv` | Share mHC sums and eligible Q/KV projections across two ranks through 16 rows. Carry the whole group split into sliced projections. Refuse double partitioning. |
| `0288-pack12.patch` | @volfco [Mia #367](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/367) | `PACK12=both` | Build exact packed mirrors at load and require device readback and rank agreement. Keep raw router logits, existing dispatch priority and fallback BF16 weights. |
| `0289-engram-reap.patch` | @npushkarev [Mia #354](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/354) | `TF_DSV41_ENGRAM_WAIT_S` | Bound Linux io_uring and native AIO completion waits. The gate default is 60 seconds and the normal per-reap deadline is 45 seconds. Keep outstanding buffers owned after failure. |
| `0290-dense-k12-w8.patch` | @npushkarev [Mia #362](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/362) | `DENSE_K12_W8=1` | Trial a different split-K plan for eligible six-bit R1 dense projections through 16 rows on 48 SMs. Separate parity gate required because accumulation order can change. |
| `0291-l2pf-x-budget.patch` | @volfco [Mia #364](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/364) | `L2PF_X_MB=9` | Wire a site-specific X/xc prefetch cap into allocation and upload. Inherit the global cap when unset. Other prefetch sites retain their existing budgets. |

### ArcFlash single-stream and scheduling trials

The first 291 patches match the `cebd0122bfb7` development series byte for byte. Each performance switch defaults to 0. One build includes these changes. Set a switch on both ranks at process start. The launcher also accepts the `TF_DSV41_` spelling. The table gives the original ArcFlash implementation and its inspiration.

| Patch | Origin | Enable | Scope |
|---|---|---|---|
| `0292-pack12-router-prefetch.patch` | ArcFlash, following the Mia #367 port | `PACK12_L2PF_F=1` with `PACK12=router` or `both` and `L2PF=1` | Keep packed prefetch for narrow consumers and select an alternate BF16 gate span for the other windows. Includes the two-warp PACK12 diagnostic correction. |
| `0294-c1-template-draft.patch` | Cohorra and SmallTide, idea only | `C1_TEMPLATE_DRAFT=1` | Offer a short numeric or structural continuation after three complete reply records. Needs drafts, copy drafter, lookup and room for at least five rows. Bypass shared and grammar-constrained rounds. |
| `0295-host-tokenizer-bounds.patch` | ArcFlash following the TensorFold core ID ceiling | Always checked | Bound vocabulary and added IDs in the separate host reader before dense table allocation. |
| `0296-vision-cut-in.patch` | BeastLlama, idea only | `VISION_CUT_IN=1` | Use the existing shortest-first finish rule for an admitted image with up to 2,048 rows remaining that fits the round. Needs multiple slots, owned pieces, a verify tail and zero oldest percentage. Global `ENDING_FIRST=1` already covers this case. |

No new plain GEMM or graph-cache policy is included. The original graph floor defaults to `hold` and already supports `shed`. Test each change with its prerequisites held constant. Check target outputs, accepted tokens, C4/C8 wall time and memory before enabling any combination in a preset.

Launcher support for [Mia #356](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/356) (@npushkarev) adds `LOOP_GUARD_STOP=1`. [Mia #361](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/361) is excluded because the BF16 head path cannot serve the current EXL3 checkpoints. For the exact diff hashes and carried commits see [credits](CREDITS.md).

The `prefill-phase-profile` line reports main-stream milliseconds, including waits for overlapping work. For two ranks, `removable_cqsp64_est` divides half the replicated projection time through RMS2 plus the attention swap time by the number of measured layers. This estimate excludes head-sharded projections, core attention, mHC computation and any new communication cost. It is not a measured speedup.

---

### Unified 1.7 additions

| Patch or launcher | Selection | Scope |
|---|---|---|
| Community PR #1 | `PROFILE=quality` | Resolve Engram X8 and own-row prefill from the plain WKV index. Enable TP sharding with X8 unless explicitly overridden. |
| `0299-draft-topk-choose.patch` | `DRAFT_TOPK=1` or `CHOOSE=par` | Independent controls for tile selection before DSpark gathering and parallel sample choice. Both require TP2, `DRAFTS=1` and draft graphs. |
| `0300-prefill-mhc-stores.patch` | `PF_MHC_STORES=1` | Preserve all partials and padding for the two-pass mHC site. Use scalar writes on unaligned views. |
| `0301-gb10-vmm-page-sort.patch` | `PAGE_SORT=1` | Optional `libtfpagesort.so` for `ARENA=pack`, built with the image. The sorter requires R595 or newer, 64 KiB host pages and 2 MiB CUDA allocation granularity. |
| `0302-target-verify40.patch` | `VERIFY40=1` | Only 33 to 40 live target rows from the 48-row bucket on TP2 R1 EXL3 with LIN3 and a cap of at least 48. Draft depth and head thresholds stay fixed. |
| `0303-index-blk8.patch` | `IDX_BLK8=1,2` | For paired L20 bounded selection, 1 uses cooperative maxima, 2 shares the dense load. Keep the score producer unchanged. Compare both ordered ID lists. |
| `0304-direct-index-blocks.patch` | `IDX_DIRECT=1` | Use native selection on budgeted score tiles in row mode with INDEX_BOUND=1. Compare each tiled merge with the original path. |
| `0305-copy-chain.patch` | `COPY_CHAIN=1` | Extend a priced copy with a matching paid DSpark chain when the planner has room. Never schedule a second draft pass. |
| `0306-copy-dot.patch` | `COPY_DOT=1` | With COPY_REWRITE=4, project a consistent rename to one verified dot-prefixed spelling. Missing request codecs or split IDs use the parent offer. |
| `0307-concurrent-prefill.patch` | `PREFILL_LONG_512=1 or PREFILL_PACE2=1` | Independently widen eligible concurrent long text reads to 512 rows or require two decode steps under a real queue with multiple decoders. Both retain the time debt. |

The draft selector keeps the full 64 candidates per rank at widths 64 through 65536, with 16 KiB of extra scratch per capacity row. Target verification, template proposals and grammar mask checks keep their existing code paths. A host-deferred choice still goes to the host. For the mHC control check multi-slot decode with `MHC_PFDEC=17`. The fused encoder skips these writes.

The page sorter attempts classification only during weight loading. Missing support, insufficient memory or an inconclusive classification preserves normal packing. Unsafe release or GPU failures stop startup. Check both rank logs and compare boot time, available KV memory and repeated throughput separately.

### Structured copy and index trials

The controls default to zero, work independently in a single build and accept the equivalent `TF_DSV41_` names. Set them directly on both ranks, outside `EXTRA_TF_ENV`. Each change needs a restart, fresh rank agreement and graph capture. Automatic calibration distinguishes each `IDX_ROWS` mode. Trial tables use `idx-rows-calib-zig-*.json` so older versions skip them on rollback. An explicit `CALIB_FILE` still pins a table.

| Patch | Control | Scope |
|---|---|---|
| `0297-grammar-copy.patch` | `GRAMMAR_COPY=1` or `2` | Check a priced linear copy, including any enabled rewrite, against each parent mask after applying the answer budget. Mode 2 also permits single-stream templates while the grammar is active. |
| `0298-index-rows.patch` | `IDX_ROWS=1` or `2` | Split long decode scoring by query. Each rank exchanges selected IDs and recomputes visible counts. Layer 20 candidates remain on their owner's rank across four rescans. |

For `GRAMMAR_COPY` use TP2, `GRAMMAR=1 DRAFTS=1 LOOKUP=1 COPY_DRAFTER=1`. Mode 2 requires at least five lookup rows and a text codec. `C1_TEMPLATE_DRAFT` remains independent for unconstrained replies. The target still checks every position. Forced text, trees and history proposals keep their existing paths. When a rejected suffix is replaced by grammar drafts, only the checked copy prefix contributes to rewrite and template statistics.

For `IDX_ROWS` use a complete TP2 EXL3 backbone with `PARALLEL>=2 INDEX_BOUND=1` and no layer trace. Mode 1 covers row buckets 16, 24, 32, 48 and 64 at emitted context ends 131072 through 1048576. Mode 2 adds buckets 6, 8 and 12. Six rows use two overlapping four-row slices. Padding and odd block boundaries can reduce the savings. Other cases retain the original selection path. Prefill and key storage are unchanged. Each eligible round adds eight gathers. Require identical long-context selections, counts, output and accepted-path state plus a measured speed win before adoption.

See [credits](CREDITS.md#structured-copy-and-index-trials) for provenance. This series includes no `DRAFT_TREE` control.

### v1.8.0 Speed, Cache & Grammar Additions (`0316..0334`, opt-in default `0` except `0319`, `0330..0332`)

| Patch | Origin | Enable | Scope |
|---|---|---|---|
| `0316-dsv41-block-verify.patch` | @micachi [TensorFold #12630](https://github.com/ashhart/TensorFold/pull/12630) | `BLOCK_VERIFY=1` (`TF_DSV41_BLOCK_VERIFY=1`) | Opt-in lossless ICLR 2025 Block Verification for filtered (`top_p`/`top_k`/`min_p`) and unfiltered `T > 0` speculative decoding, integrated with `DRAFT_TOPK=1`, `CHOOSE=par`, `DRAFT_FULL_MARKOV=1`, and TP=2 collective lockstep. Greedy `T = 0` remains unchanged. |
| `0317-dsv41-ced-prefix.patch` | ArcFlash | `CED_PREFIX=1` (requires `CED_DEVICE=1`), `TAIL_TIMING=1` | Exact `P = N - 1` consumed-prefix CED reuse when only the pending token changes (preserving exact `R0` SWA replay geometry and recomputing fresh query logits/taps) plus opt-in synchronized short-tail phase attribution (`TAIL_TIMING=1`, diagnostic only). |
| `0318-dsv41-corpus-suffix.patch` | @micachi [TensorFold #12631](https://github.com/ashhart/TensorFold/pull/12631) | `CORPUS_SUFFIX=1` (`TF_DSV41_CORPUS_SUFFIX=1`) | Opt-in volatile cross-request corpus suffix drafting (`3 MiB` host ring per owning `Lanes`, `0` bytes when off, sentinel-isolated, lower priority than in-context Hybrid Contains). **Trusted single-tenant use only; keep `0` on benchmarks and shared traffic.** |
| `0319-server-auto-tools-format.patch` | @lxman [Mia #386](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/386) | Always on | Builds a single joint XGrammar structural tag `or(calls, out_fmt)` when `tools` (`tool_choice: auto`) is combined with `response_format`, `guided_*`, or `structured_outputs`, preserving `0309` unoffered DSML handling. |
| `0320-dsv41-copy-adapt.patch` | ArcFlash (clean-room) | `COPY_ADAPT=1` (`TF_DSV41_COPY_ADAPT=1`) | Guarded C1 greedy adaptive continuation for verified literal history copies (keep `LOOKUP_MAX_ROWS`/`MAX_ROWS` unset so `HYBRID_MAX_ROWS=64` applies; resets on mismatch; mixed/grammar/`T > 0` paths bypass). |
| `0321-server-tool-key-order.patch` | ArcFlash (clean-room) | `TOOL_KEY_ORDER=1` (`TF_DSV41_TOOL_KEY_ORDER=1`) | Bounded per-process tool-call JSON key-order preservation cache (whole + streamed DSML IDs); restores original model key serialization order when client history reorders keys with identical values so long coding-agent KV prefixes stay warm. |
| `0322-dsv41-engram-idle.patch` | ArcFlash (clean-room) | `HOST_MEMORY=1`, `ENGRAM_IDLE_TRIM_S=1..86400` | Opt-in local Linux `host_mem_available_bytes` detailed health field (`HOST_MEMORY=1`) and coordinated idle-turn best-effort Engram cache trim (`ENGRAM_IDLE_TRIM_S`, up to `~264 MiB/rank`, zero hot-path overhead). |
| `0323-tp-roce-wfet.patch` | Mia `0183` (@zurih, inspired by @jcartu WARMIND MIT) | `ROCE_WFE=1`, `ROCE_WFE_SPIN=2048` | Opt-in Linux AArch64 `FEAT_WFxT` `WFET` doorbell parking on direct TP2/multi RoCE proxies (reduces idle CPU toward `~2%` while preserving CQ progress and link-idle checks). |
| `0324-dsv41-fast-bpe.patch` | Mia `0178` | `FAST_BPE=1` (`TF_DSV41_FAST_BPE=1`) | Opt-in fast parallel DeepSeek-V4.1 BPE tokenizer scanner (falls back safely if tokenizer profile does not match). |
| `0325-dsv41-proposal-temp.patch` | Mia `0186` | `DRAFT_TEMP_SCALE_TOPK`, `DRAFT_TEMP_FLOOR` | Opt-in regime-aware proposal-side temperature floor/scaling for `T > 0` DSpark drafts (target verification keeps output distribution exact). |
| `0326-dsv41-engram-async.patch` | Mia `0190` (inspired by @aliasocracy / Hyperflare) | `ENGRAM_ASYNC=1`, `ENGRAM_IO_LANES=1..8`, `ENGRAM_IO_DEPTH=128..4096`, `ENGRAM_TRACE=0\|1` | Opt-in persistent parked multi-lane `io_uring` Engram worker pool with strict urgent-over-prefetch priority (conflicts fail-closed with `ENGRAM_BULK>0`; requires `io_uring`). |
| `0327-dsv41-replay-l39.patch` | Mia `0171` | `L39_PRUNE=1` (`TF_DSV41_L39_PRUNE=1`) | Opt-in reuse-only Layer-39 CED decoder replay pruning (retains identical SWA ring stores and DSpark taps; full replay preserved when tracing). |
| `0328-dsv41-calib-comm.patch` | Mia `0163` | `CALIB_COMM=1` (`TF_DSV41_CALIB_COMM=1`) | Opt-in comm-backend-keyed automatic CUDA calibration cache (`meta.comm` + `meta.shape.id`; explicit `CALIB_FILE` untouched). |
| `0329-dsv41-copy-predict.patch` | Mia `0172`/`0188` | `COPY_PREDICT=1` (`TF_DSV41_COPY_PREDICT=1`) | Opt-in adaptive lone greedy OpenAI `prediction` copy widening within existing hybrid row caps (independent of `0320` `COPY_ADAPT`). |
| `0330-dsv41-lookup-bounds.patch` | Mia `03b2a8a` (`#338`) | Always on | Saturating history-end bounds and prediction-prefix clipping in `draft/lookup.zig` for JSON copy indexing. |
| `0331-dsv41-router-rows.patch` | Mia `82ea9ee` (`#343`) | Always on | Active dispatch view/alignment validation for fused router and index projections (`kernels_replay_ops.zig`). |
| `0332-server-dsml-recovery.patch` | Mia `v1.7.1` `0196` (`#329`/`#353`) | Always on | Three native DSML auto-grammar triggers (`function_calls`, spaced ` calls`, compact `tool_calls`), shared final block boundaries, and strict unambiguous `tool_call` wrapper recovery. |
| `0333-server-dsml-alias.patch` | Mia `v1.7.1` `0193` (`#297`/`#315`) | `TOOL_NAME_ALIAS=1` (`TENSORFOLD_TOOL_NAME_ALIAS=1`, opt-in default `0`) | Opt-in rank-0 tool-name alias repair (`prefix_name` and bidirectional `bash/shell`, `read_file/read`, `write_file/write`, `edit_file/edit`) guarded by `0332` strict schema checks. |
| `0334-dsv41-pfdense-narrow.patch` | Mia `v1.7.2` `0200` (isolated tile) | `PF_DENSE_NARROW=1` (`TF_DSV41_PF_DENSE_NARROW=1`, promoted ON for `turbo`/`quality`/`rb-quality`/`sprint`) | SM121 `BM=32, WM=1, WN=8, KS=4, NST=3` FP16 dense tile (config 8) for short prefill prompts and residual tails (`0 < M < 1024`), leaving full `8K`/`16K` FP8 chunks unchanged. Verified `21/21` exact SHAs and `-6.0%` to `-6.2%` short-prompt TTFT / `-4%` to `-8%` 32K warm-replay tail latency on both BeastLlama and Plus-Ten. |

- **Audited and excluded:** [TensorFold #12644](https://github.com/ashhart/TensorFold/pull/12644) (`SHORT_IDX_SKIP=1` + `mhc_cuda.cu` already cover CUDA); [Mia #382](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/382) MoE repartitioning (TP=2 already splits every expert `1152+1152`); Mia `0184` (`KV_FP4`, lossy 4-bit KV); Mia `0177`/`0179` (`CED_FOLD`, new GEMM row shape + `SHORT_JOIN` excludes `REPLAY_RUNS`); Mia `0185` (`Q_DECAY`, missing compact-width scheduler); Mia `0168`/`0169`/`0173` (already covered by `0209`/`0285`/`0299`/`0313`); Mia `0180`/`0187`/`0189` (external checkpoint-specific sidecars/trained stop model not shipped in repo); Mia `0191` (dropping XML length bounds weakens schema validation); Mia `0197`/`0198`/`0200` paired scheduler (conflicts with ArcFlash `PF_16K`/FP8/CQSP/split-KV stack); Mia `0201` (`PF_Y16`/`PF_TOPP`, lossy prefill precision/pruning); and global `K <= 7` draft cap (ArcFlash already caps neural drafts at 5 while preserving extended copy drafts).

---

## 5. Recipe, Preset & Ops Additions (`scripts/`, `start.sh`, `tools/vision/`)

- **Six built-in presets (`PROFILE=turbo` / `quality` / `rb-quality` / `balanced` / `strict` / `sprint`) + `./scripts/switch.sh`:** Safe single-command preset & checkpoint switcher (`./scripts/switch.sh <turbo|quality|rb-quality|balanced|strict|sprint> [--derisked 0|1] [--no-restart]`) that clears profile-managed overrides in `scripts/local.sh`. For ReceiptBench r3, use `rb-quality` with BeastLlama 3.00bpw and client `--top-p 0.95`.
- **Shared family `ASSETS_DIR` & `RUNTIME_CACHE_DIR` + `aot-needs.stamp` (`scripts/generate_assets.sh`):** Shares `assets-dsv41-1214-ctx${CONTEXT}` and `cache-dsv41-1214` across `DERISKED=0` and `DERISKED=1` (keeping `PREPARED_DIR` and `SESSIONS_DIR` strictly per-checkpoint) and hashes `(IMAGE, sigs.json, CONTEXT, POOL_TOKENS, PARALLEL, DRAFTS, sorted AOT_ENV)` into `aot-needs.stamp` to skip redundant 22-minute AOT re-enumeration (`FORCE_AOT=1` bypasses).
- **`tools/vision/vision_proxy.py` & `HOME=/cache`:** Pure-stdlib worker TCP proxy (`~9.5–12 MiB` idle RSS, reaps PyTorch after `60s` idle) and persistent `/cache` digest/NV cache for `~3.2×` faster warm restarts.

### Preset controls and overrides (`v1.4.0` + `v1.5.0` + `v1.6.0` + `v1.6.1`)

The table shows all wave controls enabled by default in `v1.6.1` (`0260..0284`). Zero disables a control and omits its engine entry. Each short name accepts a `TF_DSV41_` alias. An explicit short name takes priority, including `0`. All allocated `PARALLEL` counts from `1` through `16` support `CED_DEVICE` natively; if prerequisites (`DRAFTS=1`, `SESSIONS=1`, `PREFILL_MODE=replay`, `PREFILL_PIECES=1`, `SESSION_SLOTS=1` for `PARALLEL>1`) are turned off, `scripts/config.sh` gracefully disables `CED_DEVICE` (and rejects explicit contradictory flags up front).

| Control | quality | rb-quality | turbo | sprint | balanced | strict |
|---|---:|---:|---:|---:|---:|---:|
| `SHARED16_COMBINE` | 1 | 1 | 0 | 0 | 0 | 0 |
| `SHARED16_DUAL` | 1 | 1 | 0 | 0 | 0 | 0 |
| `PF_QK` | 2 | 2 | 2 | 2 | 2 | 2 |
| `PF_TABLE` | 1 | 1 | 1 | 1 | 1 | 1 |
| `PF_PIPE` | 2 | 2 | 2 | 2 | 2 | 2 |
| `PF_EXPERT_PAIR` | 0 | 0 | 0 | 2 | 0 | 0 |
| `PF_ENGRAM_REUSE` | 2 | 2 | 2 | 0 | 2 | 2 |
| `STREAM_LAYOUT` | 4 | 4 | 4 | 4 | 4 | 4 |
| `GM_FIXED` | 1 | 1 | 0 | 0 | 0 | 0 |
| `COPY_REWRITE` | 4 | 4 | 4 | 4 | 4 | 4 |
| `CED_DRAFT_VALID` | 1 | 1 | 1 | 1 | 1 | 1 |
| `CED_DEVICE` | 1 | 1 | 1 | 1 | 1 | 1 |
| `CED_FINAL` | 1 | 1 | 1 | 1 | 1 | 1 |
| `CED_DEVICE_WAYS` | 4 | 4 | 4 | 4 | 4 | 4 |
| `CED_REPLAY_IMAGE` | 1 | 1 | 1 | 1 | 1 | 1 |
| `CED_CHAT` | 2 | 2 | 2 | 2 | 2 | 2 |
| `DENSE_PDL` | 1 | 1 | 1 | 1 | 1 | 1 |
| `QKV_COLS` | 1 | 1 | 1 | 1 | 1 | 1 |
| `ENGRAM_X8_TP` | 0 | 0 | 1 | 1 | 0 | 0 |
| `KV_BULK_PREFIX` | 1 | 1 | 1 | 0 | 1 | 1 |
| `LIN3` | 1 | 1 | 1 | 1 | 1 | 1 |
| `X3LD_ISSUE` | 1 | 1 | 1 | 1 | 1 | 1 |
| `DS_HEAD2_WIDE3` | 1 | 1 | 0 | 0 | 0 | 0 |
| `X3LD_T8` | 1 | 1 | 1 | 1 | 1 | 1 |
| `X3LD_MIX8` | 1 | 1 | 1 | 1 | 1 | 1 |

- `quality` and `rb-quality` enable wide DSpark scans with `DS_HEAD2=1` and `DS_HEAD2_MAX_ROWS=40`. The wide scan handles 20 or 40 rows. Other sizes use the original scan, and refinement keeps its original chunks. The other presets keep the 16-row cap.
- `X3LD_T8` follows `X3LD_ISSUE=1` and `X3LD_EPI=1`. Only `rb-quality` disables the epilogue by default. Eligible fused groups use transposed MMA for a physical pitch of 1 through 8. Larger groups keep the original path. Setting `X3LD_ISSUE=0` turns off the T8 default too.
- Disabling `ENGRAM_X8`, `ATTN_PF_CUDA` or `LIN2` suppresses the corresponding default. The prefix path requires compact, deduplicated split KV and unchunked bulk RoCE. Explicit incompatible settings fail validation before worker setup.

Both ranks must agree on all nine settings. The calibration identity includes `ENGRAM_X8_TP`, `KV_BULK_PREFIX`, `LIN3`, `X3LD_ISSUE`, `DS_HEAD2_WIDE3` and `X3LD_T8`. An all-zero override preserves the prior identity.

The launch catalog covers 980 resolved symbols. The 30 new and 36 previously missing SM121 entries record launch geometry. Their compiler resource measurements remain pending.

### v1.4.0 NVMe sessions

Patches `0258..0259` port Mia 0157 and 0158 from [82e7949d9bf4](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/commit/82e7949d9bf4a8b1e1f696646ec72793b64b9bee). With `SESSION_DISK=1`, `SESSION_ASYNC` (alias `TF_DSV41_SESSION_ASYNC`) defaults to `1`. Set it to `0` for synchronous writes. With `SESSION_DISK=0`, including the stock `sprint` and `rb-quality` profiles, the launcher omits the flag. The existing `SESSION_REWIND`, `SESSION_MIN` and `SESSION_DISK_FLOOR_GIB` settings still apply.

The port treats a closed peer as a fatal transport failure during rank agreement. Host compatibility fixes skip Linux affinity calls elsewhere and stage 4 KiB prepared payloads correctly on systems with wider direct reads. The tests account for the existing short-prompt threshold, FP8 eligibility and workspace sizes. Decode and DSpark calls, rank files and plans are pinned to measurements on `cb94f4e0a`, including the Engram split in `0192`. Neither patch changes a CUDA source file.

The launcher adapts volfco's [Mia PR #342](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/342) at [240de2127546](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/commit/240de21275468fc3be61630ae6a3f3847f2fcdac) directly in ArcFlash. **`SESSION_DISK_KEEP=all` is the default and never deletes a cache.** Set a count from `1` to `999` to keep that many newest session identities per model on each rank. This local retention setting survives profile switches.

On a fresh start with disk sessions enabled, cleanup waits for the server to answer so TensorFold holds its active directory locks. Each rank skips cleanup if it sees no active lock. It protects the newest identity and every locked identity, including an older one reused after a rollback. If space is below `SESSION_DISK_GIB` plus `SESSION_DISK_FLOOR_GIB` (defaults of 64 and 8 GiB), it can trim additional older identities and warns if space is still short. Cleanup only unlinks recognized session files inside an exclusively locked rank directory. It skips unexpected layouts, symlinks and hard links.

### Earlier prefill and history controls

The release enables full-history search in `quality` and `turbo`. These profiles, `rb-quality` and `sprint` use CQSP-64 and compact decode. Short names take precedence over their `TF_DSV41_` equivalents. Switching profiles clears both spellings.

- `HYBRID_FULL_HISTORY=1` extends Hybrid Spark's context-copy search beyond 8,192 tokens. A text slot allocates its tables at admission, up to 12 MiB for 1,048,576 tokens. The index stores positions and verifies matches against committed tokens. New admissions, including session restores, get a fresh index. Virtual tokens end the searchable history. Draft tokens enter the index only after commit. Image and audio streams, and text slots whose index allocation fails, keep the 8,192-token search. Copying stops before a virtual token.
- `ENC_CQSP64=1` keeps the original normalized attention gathers. Each rank processes its half of the rows with two 32-head panels in TP order and omits the post-attention swap. With `MHC_PF_FP8_COMM=1`, the former peer partial takes the same row codec locally.
- `ENC_CQSP64=2` also skips normalized attention gathers at eligible L1..19 sites, applies the local row codec when enabled and projects only the owner's rows. Each rank exchanges 128 SWA records (74,752 bytes per direction per layer). L2, L8 and L14 exchange owner FP32 projections before the existing compression and carry steps, plus int32 selections. FFN and MoE communication stays in place.

Both modes require EXL3, TP2, replay prefill, active `MHC_PF_SPLIT=1` and `ATTN_PF_CUDA=1`. A single-slot text encoder segment must have row offset zero and an even start. Its length must be divisible by 16 and fall between 2,048 rows and the active workspace limit, up to 16,256 rows. The power-of-two SWA ring must cover the segment plus 127 history rows. Images, short or unaligned segments and multi-slot prefill keep the ordinary TP2 path.

A 7,664-row segment gives each owner 3,832 rows. Eight-row alignment keeps whole compressor pairs. Attention works row by row, dense FP8 masks the last row tile, and mHC and Engram use the actual half length. The SWA swap copies the final 128 records across ring wrap. With `FP8_ACC16=1`, require at least 5,648 rows and at most 48 SMs per rank to retain the BM256 accumulation path. Both ranks agree on the feature version, stage, start, accumulation mode and weight widths. A replica allocation error votes against admission, so both ranks fall back together.

With `KV_SPLIT=1`, when selected history exceeds the configured union buffer, each rank fetches each history block once and runs both panels in TP order before the next fetch reuses that buffer. Both ranks participate even for blocks outside one owner's rows. The actual union budget and selections determine the split. There is no fixed context cutoff.

`ENC_CQSP64_START` defaults to 0. Estimated peer weights for L0..19 are about 569 MiB per rank on Plus-Ten and 892 MiB on BeastLlama. For the smaller BeastLlama test, set `ENC_CQSP64_START=4` to replicate L4..19 (about 672 MiB per rank). Check the boot log for the actual byte count. Compare target tokens, prefill time and available memory against mode 0 using identical prompts and settings. Host launch-plan tests do not measure GPU parity or speed.

### v1.4.0 compact decode

Rebuild both grouping kernels with patch `0257`. Set `X3LD_COMPACT_TILES=1` or `TF_DSV41_X3LD_COMPACT_TILES=1` for EXL3 decode above 16 rows. Both the fused router/rotation path and standalone grouping emit one expert ID and 16 ordered member codes per live tile, padding with `-1`. The repeated ID's position identifies the tile within that expert. Narrow windows keep the original program. Gate/up tickets use the compact index, down tickets still use the output row, and the x3ld arithmetic and slot reduction order are unchanged.

For `R` rows, `E` experts and `P` picks including shared slots, let `K = min(E, P)`. Each active expert needs one pick for its first tile and 16 more for each additional tile. The bound increases or stays constant as more experts become active. CUDA graphs therefore use `min(K * ceil(R / 16), K + floor((P - K) / 16))` groups and read the live count from the device on every replay. Surplus blocks skip computation. The optional gate/up fill path retains its extra read-ahead plane.

With 384 routed experts and one shared expert, the backbone has `E = 385` and `P = 7R`. At 24 rows the static group count drops from 336 to 168, and at 64 rows from 1,540 to 388. These are grid sizes. GPU output parity and throughput require a device run with the rebuilt image.

### Earlier runtime comparisons

The four earlier runtime controls `DS_HEAD2_MAX_ROWS`, `LIN2_ROT`, `THINKING_MAX_PCT` and `GRAPHS_PRIME` also accept their `TF_DSV41_` names. Switching profiles clears runtime overrides and retains the toolkit selection. An explicit `IMAGE` overrides automatic selection.

**The thinking percentage can change the answer.** Disclose it with benchmark results. With `THINKING_MAX_PCT=50`, limits of 256 and 4,095 tokens stay unchanged. Effective limits of 4,096, 16,384 and 262,144 tokens give cuts at 2,048, 8,192 and 131,072 tokens unless an existing limit is tighter. Omitted and null request budgets use the default. The existing forced-close guard controls whether the marker fits.

With `CALIB=zig`, changing either kernel setting selects a matching cost table or measures a new one. The defaults of `DS_HEAD2_MAX_ROWS=16` and `LIN2_ROT=0` retain existing filenames and match older tables. An explicit `CALIB_FILE` still pins prices.

The engine skips priming after a fresh measurement, including `CALIB=measure` with a pinned price file and a `CALIB=zig` cache miss. It respects graph enablement, row caps, cache limits and memory floors. For enabled draft graphs, eight single-slot checks precede passes from one slot through the configured slot count. Compare startup and first-request latency separately using the same cached table.

Keep the model, profile, prompts and sampling fixed. Compare accepted target tokens for the grouped draft head and both folded outputs byte for byte for `LIN2_ROT`.

### v1.3.0 startup and prefill

- Following [Mia #340](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/340), `./start.sh` checks both running ranks and waits for `/v1/models` within `WAIT_TIMEOUT`. With `API_KEY=1`, it uses the existing key. A timeout, lost rank or missing key fails the check without restarting the pair.
- TensorFold writes shape-specific calibration tables under `/cache/calib-zig/$PROFILE/$MODEL_NAME` by default. A fresh profile can measure its own table. `CALIB_FILE` or `TF_DSV41_CALIB_FILE` still selects an existing input table, including across profile switches.
- `ENGRAM_OWN_PF` (`TF_DSV41_ENGRAM_OWN_PF`) defaults to `0` on every profile. Setting it to `1` requires both ranks to agree. The switcher clears both forms. `ENGRAM_X8` is independent. A shorter GEMM may change cuBLASLt algorithm selection, so check output parity and timing on GPUs before changing defaults.

### v1.3.0 serving defaults

All six profiles set `PREFILL_OWE_ALONE=0`. Set it to `1` to charge solo prefill against later decoders as the bare engine does. The existing `DEBT_BOUND` still limits carryover.
With `SESSION_DISK=1`, `SESSION_DISK_FLOOR_GIB` accepts 0 through 17179869183, including fractions. Leave it unset for the engine default of 8 GiB or set it to 0 to disable the reserve check. Disk-disabled profiles omit this setting. Both controls accept the `TF_DSV41_` prefix.

All four measured profiles use `SESSION_MIN=512`, `ADMIT_COALESCE_MS=3`, `L2PF_ROWS=32` and `PF_8K=1`. The 16K tier still requires explicit memory consent. Prefill expert pruning stays off pending live NLL and 24/24 needle qualification.

| Profile | Pack | Graph cap | Workspace floor | Split mHC communication | `PREFILL_DECODE_ROWS` | `PREFILL_SHARE` |
|---|---|---:|---:|---|---:|---:|
| quality | BeastLlama 3.00 bpw | 16 | 2.2 GiB | BF16 | 4096 | 0.92 |
| rb-quality | BeastLlama 3.00 bpw | 16 | 2.2 GiB | BF16 | 256 | 0.50 |
| turbo, sprint | Plus-Ten 2.8 bpw | 32 | 3.2 GiB | FP8 | 8064 | 0.95 |

Turbo now uses sprint’s C4 prefill settings. Larger chunks during active decode may lengthen gaps between streamed tokens. Set `PREFILL_DECODE_ROWS=4096 PREFILL_SHARE=0.92` to restore the previous turbo schedule.

Explicit settings override these defaults. The derived workspace floor respects a higher hard floor. Switching profiles clears both short and engine-prefixed overrides for these settings.

### Earlier releases

- **`v1.2.0` `scripts/config.sh` defaults:** `POOL_TOKENS=4194304` (`4.0M`), `CONTEXT=1048576`, `PARALLEL=8`, `KV_SPLIT=1` (`KV_MIRROR=0` auto-forced whenever `KV_SPLIT=0`), `KV_SPLIT_COMPACT=1`, `KV_MIRROR=16384`, `PF_KEEP_WS=0`, `PF_WS_FLOOR_GIB=3.2`, `PF_8K=1` (`8064`), `PREFILL_DECODE_ROWS=4096` (`0194`), `PF_DENSE_FP8=1` (4/5/6-bit via `0215`) & `GM_FP8=1` & `GM_FP8_V2=1` & `RG_TC=1` (`>= 1024` rows via `0196`), `GM_AHEAD=1` (`0197`), `GM_FP8_AHEAD=1` (`0201`), `ENGRAM_X8=0` (`0198`, opt-in `=1` for Mia `2.92 bpw`), `PREPARED_READERS=4` (`0199`), `ADMIT_READERS=16` (`0200`), `PLAN_DRAW=1` (`0204`), `ATTN_WRITE=1` (`0205`), `ATTN_WRITE_FEW=1` (`0214`), `ROUTER_WIDE=1` (`0206`), `ROUTER_ROUND=1` (`0207`), `ROUTER_OWN=1` (`0213`), `SHORT_JOIN=1` (`0216`, with `PIECE_RUNS=0`/`REPLAY_RUNS=0`), `SEARCH_FIRST=1` (`0208`), `DS_HEAD2=1` (`0218`), `IX_WP_KERNEL=1` (`0219`), `COEF_LATE=1`, `MHC_PROJ_MIN_ROWS=2`, `ENGRAM_CPU=auto` + `ENGRAM_SPIN_US=5000` (`0209`), `ENDING_FIRST=0` (toggleable; `1` in `PROFILE=sprint`) + `DEBT_BOUND=1` (`0211`), `FATE_THREADS=1` (`0212`), `X3LD_EPI=1` (`X3LD_EPI_PD_GU=2`, `X3LD_EPI_GU_WIDE=1`, `X3LD_EPI_GU_FILL=4` via `0210`), `PREFILL_CONCURRENT=6`, `PREFILL_SHARE=0.92`, `PF_OVERLAP=0`, `MHC_PF_FP8_COMM=0`, `ROUTER_SK=0`, `X3LD_GU_SK=0`, `CUDA_FUSE_DEC=1`, `LIN2_CLUSTER=1`, `DENSE3_MINB4=1`, `ROUND_GRAPH=split,gate`, `BRANCHES=1`, `GRAPHS_MAX=16`, `SESSION_RAM_MIB=64`, `MEMGUARD_GIB=1.0`, `MEMGUARD_HARD_GIB=0.65`, `DRAFT_ATTN_SPLIT_ROWS=5` (`0195`), `DRAFT_TEMP_SCALE=0.7`, `CODE_ACCEPT=1`, `ATTN_SWA_DIRECT=1`, `ENGRAM_POLL=1`, `BATCH_SHORT=512`, `PREFILL_OLDEST_PCT=0`, `DRAFT_PLAIN_STREAMS=0`, `SPEC_NUCLEUS=1`, `STREAM_LAZY=1`, `SESSION_MARKS=1` (`0193`+`0202`), `SESSION_REWIND=1` (`0221`), `SESSION_SKIP_COVERED=1`, `SESSION_DELTA=1`, `VISION_ON_WORKER=1`, `LOOP_GUARD=1`, `TOOL_THINK_CLOSE=1`, `THINKING_RESERVE=0`, `THINKING_BUDGET_LOW=0`, `THINKING_BUDGET_MEDIUM=0` (uncapped).

## Stage 2 experiments

Run `tools/phase1_knob_screen.sh --dry-run --profile sprint --image "$IMAGE" stage2` to inspect the sequence. Use a prepared quickwins image. The original `all` list stays compatible with older images. The workspace case and the following baseline re-enumerate assets. Profile switches clear these experiments.

At 8,064 available rows and a threshold of 2,048, an 8,192-token prompt reads 4,096 then 4,095 rows before decode. A snapshot at 8,176 changes this to 4,096, 4,080 and 15. A 32,768-token prompt reads 6,560 three times, then 6,544 and 6,543. The planner keeps balancing until the target is reached or the available budget changes.

### 16K static audit

- Router launches use 8,064, 8,064 and 128 rows. Each uses at most 126 of 128 tile counters and a slice of full-length logits.
- Six routed experts give 97,536 pairs. The x3gm plan stores offsets and order in 32-bit integers, with one byte per warp count (at most 32). The 512-thread scatter resets these counts every iteration. FP8 and ordinary passes size tables as `P / bm + experts + 1`. Rotation uses grid X. Dense kernels tile M, and split mHC partitions into 8,128 rows per rank.
- The 16,256 rows plus 127 history rows fit a power-of-two ring of 16,384. Long-prefill selection and split-KV unions retain their byte budgets. Workspace layout uses 64-bit byte offsets. If either rank declines 16,256 rows, both try 8,064 before falling back to the forward's 2,048 rows.
- Hardware qualification is pending. Compare greedy output, NLL, peak memory, fallback logs, cancellation and latency at C=1 and C=8 before promotion.

### Opt-in CUDA build

Keep `CUDA_135=0` for the existing CUDA 13.0 path. After both nodes have driver 595.91.07 (R595) or newer, select `CUDA_135=1 CUDA_TOOLKIT_TAG=13.5.79` for preparation and startup. The tag defaults to that pin when enabled. Use a base with a signed NVIDIA arm64 apt source providing `cuda-nvcc-13-5=13.5.79-1` and `libcublas-13-5=13.11.0.59-1` plus development packages. Preparation checks both drivers before the build. The optional BuildKit stage supplies the compiler and runtime libraries, with separate image and Zig cache identities. It leaves host toolkits and drivers alone.

Keep `-Dsm=121` so TensorFold selects `sm_121a` for architecture-specific units. Check PTX 9.1/9.2 assembly, loaded cuBLASLt, generated cubins and startup on both ranks before benchmarking. These are qualification targets. The opt-in path has not been built or measured locally.
