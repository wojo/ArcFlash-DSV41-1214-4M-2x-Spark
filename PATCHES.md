# Patch Inventory (`zig/patches-upstream/0001..0212`)

All **212 patches** apply cleanly in order (`git apply --check`) onto [`ashhart/TensorFold`](https://github.com/ashhart/TensorFold) at commit **`1ce28b9630b8`** (`zig/Dockerfile`). Includes `0001..0147` (`jayleaton` Wave 14.2), `0148..0165` (Mia `v1.5.2` overlay), `0166..0173` (custom 4M Turbo), `0174..0179` (verified upstream/community), `0180..0181` + `0191` (BeastLlama 8-bit `k2=16` full `.lanes`), `0182..0189` (Mia `v1.6.0`/`v1.6.1` non-superseded engine wins), `0190` (Linux `mmap(MAP_POPULATE)` + `MADV_DONTFORK` + `cuMemHostRegister_v2`), `0192..0196` (`v1.0.0` 4M Turbo wins), `0197..0202` (`v1.1.0` L2 prefetch, bit-exact `engram.wkv` x8, parallel `O_DIRECT` boot, and short-conversation mark safety), and `0203..0212` (`v1.2.0` 1M fused-`wo_a` split fix, `ATTN_WRITE` + `ROT_FOLD` kernel, `ROUTER_WIDE`/`ROUTER_ROUND`, `SEARCH_FIRST`, `PLAN_DRAW`, `ENGRAM_CPU`/`SPIN_US`, `X3LD_EPI` read-ahead/fill, `k4Leave` + `ENDING_FIRST` + `DEBT_BOUND`, `FATE_THREADS`, and `CALIB=measure` + `CALIB_FILE`).

---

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

---

## 5. Recipe, Preset & Ops Additions (`scripts/`, `start.sh`, `tools/vision/`)

- **Four built-in presets (`PROFILE=turbo` / `quality` / `balanced` / `strict`) + `./scripts/switch.sh`:** Safe single-command preset & checkpoint switcher (`./scripts/switch.sh <turbo|quality|balanced|strict> [--derisked 0|1] [--no-restart]`) that cleans stale `EXPERT_TOPP=` / `PF_DENSE_FP8=` / `ADAPT_BYPASS=` overrides in `scripts/local.sh`.
- **Shared family `ASSETS_DIR` & `RUNTIME_CACHE_DIR` + `aot-needs.stamp` (`scripts/generate_assets.sh`):** Shares `assets-dsv41-1214-ctx${CONTEXT}` and `cache-dsv41-1214` across `DERISKED=0` and `DERISKED=1` (keeping `PREPARED_DIR` and `SESSIONS_DIR` strictly per-checkpoint) and hashes `(IMAGE, sigs.json, CONTEXT, POOL_TOKENS, PARALLEL, DRAFTS, sorted AOT_ENV)` into `aot-needs.stamp` to skip redundant 22-minute AOT re-enumeration (`FORCE_AOT=1` bypasses).
- **`tools/vision/vision_proxy.py` & `HOME=/cache`:** Pure-stdlib worker TCP proxy (`~9.5–12 MiB` idle RSS, reaps PyTorch after `60s` idle) and persistent `/cache` digest/NV cache for `~3.2×` faster warm restarts.
- **`v1.2.0` `scripts/config.sh` defaults:** `POOL_TOKENS=4194304` (`4.0M`), `CONTEXT=1048576`, `PARALLEL=8`, `KV_SPLIT=1`, `KV_SPLIT_COMPACT=1`, `KV_MIRROR=16384`, `PF_KEEP_WS=0`, `PF_WS_FLOOR_GIB=3.2`, `PF_8K=1` (`8064`), `PREFILL_DECODE_ROWS=4096` (`0194`), `PF_DENSE_FP8=1` & `GM_FP8=1` & `RG_TC=1` (`>= 1024` rows via `0196`), `GM_AHEAD=1` (`0197`), `GM_FP8_AHEAD=1` (`0201`), `ENGRAM_X8=0` (`0198`, opt-in `=1` for Mia `2.92 bpw`), `PREPARED_READERS=4` (`0199`), `ADMIT_READERS=16` (`0200`), `PLAN_DRAW=1` (`0204`), `ATTN_WRITE=1` (`0205`), `ROUTER_WIDE=1` (`0206`), `ROUTER_ROUND=1` (`0207`), `SEARCH_FIRST=1` (`0208`), `ENGRAM_CPU=auto` + `ENGRAM_SPIN_US=5000` (`0209`), `ENDING_FIRST=1` + `DEBT_BOUND=0` (`0211`), `FATE_THREADS=1` (`0212`), `X3LD_EPI=0` (opt-in `X3LD_EPI_PD_GU`/`_GU_WIDE`/`_GU_FILL` via `0210`), `PREFILL_CONCURRENT=6`, `PREFILL_SHARE=0.92`, `PF_OVERLAP=0`, `MHC_PF_FP8_COMM=0`, `ROUTER_SK=0`, `CUDA_FUSE_DEC=1`, `LIN2_CLUSTER=1`, `DENSE3_MINB4=1`, `ROUND_GRAPH=split,gate`, `BRANCHES=1`, `GRAPHS_MAX=24`, `SESSION_RAM_MIB=64`, `MEMGUARD_GIB=1.25`, `MEMGUARD_HARD_GIB=0.75`, `DRAFT_ATTN_SPLIT_ROWS=5` (`0195`), `DRAFT_TEMP_SCALE=0.7`, `CODE_ACCEPT=1`, `ATTN_SWA_DIRECT=1`, `ENGRAM_POLL=1`, `BATCH_SHORT=512`, `PREFILL_OLDEST_PCT=0`, `DRAFT_PLAIN_STREAMS=0`, `SPEC_NUCLEUS=1`, `STREAM_LAZY=1`, `SESSION_MARKS=1` (`0193`+`0202`), `SESSION_SKIP_COVERED=1`, `SESSION_DELTA=1`, `VISION_ON_WORKER=1`, `LOOP_GUARD=1`, `TOOL_THINK_CLOSE=1`, `THINKING_RESERVE=0`, `THINKING_BUDGET_LOW=0`, `THINKING_BUDGET_MEDIUM=0` (uncapped).
