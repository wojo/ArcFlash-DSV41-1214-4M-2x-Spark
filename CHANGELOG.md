# Changelog

## 2027-01-01 (`ArcFlash v1.8.0`)

**Major lossless cache, prefill, grammar, Mia `v1.7.0`-`v1.7.2` backport, and reliability release (`338` clean sequential patches `0001..0292` and `0294..0339`, retaining the `0293` gap; unified image `tensorfold-dsv41:dsv41-mul1-tp2-stage3-3da3aff45295`; `22/22` native Linux Bash 5 unit test suites PASS; all-off parity verified `39/39` `exact.py` IDENTICAL and `OOD-15` `240/240` `KL=0.000000`). Reclaims `#1 OVERALL TP=2` on SparkModelBench Protocol 6 (`75.30` SI 2.3 / `75.7` SI 2.4 preview on latest `Enntity/sparkmodelbench` anchors, PR `#336`, `+0.65` over `RAD v0.102.0 Turbo` `74.64` and `+3.28` over matched-quant `PlusTen 1.0.38` `72.02` on the exact same `2.80 bpw` weights and hardware), sets `#1 Unpruned 6/6` on BeastLlama `3.00 bpw` `4.0M` Pure FP8 (`71.90` SI 2.3 / `74.0` SI 2.4, PR `#337` merged via `#341`), delivers `73.15` SI 2.3 on Mia `2.92 bpw` `sprint` (PR `#338` merged via `#341`), and sets new ReceiptBench `0.4.1` (`level: valid`, `46/46` PASS, `routing_exact=true`, `1M` ctx, `3/3` vision) records across all three checkpoints: BeastLlama `4.0M` Pure FP8 (`c88f27f0`, `4,920.5` 32K cold prefill `+9.8%` vs `v1.7.0`, `265.6 ms` warm replay, `178.42 ms` stagger gap WR, `1.0000` parity, `94/93` Tool-Eval, `1.642861` NLL), Plus-Ten `2.80 bpw` exact `6/6` (`dec5e580`, `75.05` C1d `+10.2%`, `62.28` C1a `+10.9%`, `129.36` C4, `6,021.3` 32K prefill `2.16x`, `242.2 ms` warm replay `3.07x` vs matched-quant `PlusTen 1.0.38`, `1.0000` parity), and Mia `2.90 bpw` exact `6/6` (`3436dc92`, `5,505.4` 32K prefill `+91.2%`, `259.8 ms` replay `37.9x` faster, `154.64` C8 `+24.3%` vs stock Mia `v1.7.2`).**

### Hardware-Validated Defaults Promoted in `v1.8.0` (`0316..0339`, Bit-Exact GB10 Gates)
- **Tool-Call JSON Key-Order Cache Preservation (`0321`, `TOOL_KEY_ORDER=1`, ArcFlash clean-room):** Remembers exact model-emitted JSON key serialization order for recent tool calls and restores it when clients resend reordered keys with identical values. Verified live on 2x GB10: reordered tool calls before a 24.5K tool result jump from `0 / 24,583` cached (`4.737 s`) to **`24,576 / 24,583` cached (`99.97%`, `0.207 s`, `22.9x` faster)** with `21/21` exact SHAs.
- **Joint Auto Tool Grammar + Structured Outputs (`0319`, always active, `@lxman` [Mia #386](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/386)):** Combines `tool_choice: auto` with `response_format` JSON schemas via XGrammar structural tags over `0309`. Verified live on SM121 GPU with pinned `libtfgrammar.so` (`tool_branch_ok=true`, `json_branch_ok=true`).
- **Exact Prefix CED Reuse (`0317`, `CED_PREFIX=1`), Layer-39 CED Replay Pruning (`0327`, `L39_PRUNE=1`, Mia `v1.7.0` `0171`), and CED Reply Logprobs Reuse (`0339`, `CED_REPLY_LOGPROBS=1`, ArcFlash):** Reuses exact `P = N - 1` consumed prefixes across changed-final-token requests, prunes redundant L39 replay work (`-14%` to `-15%` 58.8K warm replay; ReceiptBench 32K warm replay cut from `282.2 ms` to **`265.6 ms`** on BeastLlama `4.0M` and **`242.2 ms`** on Plus-Ten), and preserves exact CED warm hits on `logprobs: true` requests (`0.00000000` max cold-vs-warm top-20 logprobs delta across `4,697` cached tokens; `parity_ood_check --mode logprobs` Gate C `PASS`).
- **Mia `v1.7.1`/`v1.7.2` Lossless Backports (`0330..0334`, MiaAI-Lab `a80ec72..308cad0`):** Always-active `0330` copy-lookup bounds hardening, `0331` active router/index row alignment, `0332` DSML malformed-markup recovery, and default-ON `0334` (`PF_DENSE_NARROW=1`) narrow prefill dense GEMM dispatch for short prompt tails and replay chunks (`160/223` sprint encoder calls at 127 rows; `0333` `TOOL_NAME_ALIAS=0` opt-in).
- **Fast Parallel DeepSeek BPE (`0324`, `FAST_BPE=1`, Mia `v1.7.0` `0178`), Live Host Memory Telemetry (`0322`, `HOST_MEMORY=1`), and Comm-Keyed Calibration (`0328`, `CALIB_COMM=1`, Mia `v1.7.0` `0163`):** Active across `turbo`/`quality`/`rb-quality`/`sprint` (`21/21` exact SHAs; `host_mem_available_bytes` reported in `/health`; `roce` vs `nccl` calibration caches cleanly separated).
- **TP2 Prefill Context Search & Router Row Splits (`0313`, `PF_SEARCH_SPLIT=all` + `PF_ROUTER_SPLIT=1`) and `GRAPHS_PRIME=1` on `sprint`:** Promoted to default ON for `PROFILE=sprint` (`KV_SPLIT=0`) after GB10 gates verified exact parity and `+1.48%` 32K / `+1.60%` 96K / `+1.00%` 131K cold prefill gains (remains `0` on `KV_SPLIT=1`).
- **Auto-Headroom Guardrail & Memory Sizing Guide (`AUTO_HEADROOM_GUARDRAIL=1`) + Cluster Diagnostics (`tools/gb10_health.py`, `tools/parity_ood_check.py`):** Protects non-attic and desktop-GUI Sparks from big-image vision OOMs by stepping non-explicit `4.0M` `POOL_TOKENS` down cleanly (`2.0M` headless no-attic, `1.5M` tight host, `1.0M` desktop GUI) while keeping headless `spark-attic` rigs (`>= 114 GiB` pre-boot; `117.2 GiB` measured live) untouched at full `4.0M`.

### Opt-In `v1.8.0` Switches Kept Off by Default (Audited on 2x GB10)
- `PF_YIELD_ACTIVE_ROWS=0` (`0337`, ArcFlash): Active-decode-aware prefill chunk yielding (`PF_YIELD_ACTIVE_ROWS=1024` for `KV_SPLIT=0` `sprint`). Cuts synthetic stagger gap `1,248.68 -> 273.39 ms` (`4.57x`) and ReceiptBench `sprint` stagger gap `1,267.8 -> 674.3 ms` (`1.88x`, `2.22x` smoother than `PlusTen 1.0.38`'s `1,497.9 ms`) while holding `5,995-6,021 tok/s` solo 32K cold prefill and `OOD-15 KL=0.0`. Kept opt-in (`0` default) to avoid SMB C4 wall-time trade-offs when max batch wall time is prioritized over interactive ITL smoothness.
- `BLOCK_VERIFY=0` (`0316`, `@micachi` [TensorFold #12630](https://github.com/ashhart/TensorFold/pull/12630)) + `DRAFT_TEMP_SCALE_TOPK` / `DRAFT_TEMP_FLOOR` (`0325`, Mia `0186`): Mathematically exact `T > 0` block verification lifted C1 `T=0.6` (`+2.05%`, `nuc_t06_p95 +5.2%`) on unpruned `6/6` BeastLlama, but host whole-row gather contention regressed C4 on both ReceiptBench (`120.14 -> 114.98`, `-4.3%`) and `sprint` (`133.70 -> 127.00`, `-5.0%`); kept opt-in for C1-heavy `T > 0` workloads.
- `FIRST_VERIFY_ROWS=0` (`0335`, ArcFlash), `MAX_DRAFT_B6=0` / `MAX_DRAFT_B8=0` (`0336`, ArcFlash), `STREAM_GROUP=0` (`0338`, ArcFlash): GB10 hardware gates measured `-7.5 ms` TTFT p50 vs `-1.8%` decode on `0335`, `-0.24%` to `-0.62%` on `0336` ABBA, and `-0.7%` across `32K..131K` on `0338`; kept cleanly opt-in (`0` default) with zero all-off hot-path cost.
- `ROCE_WFE=0` (`0323`, Mia `0183` / `@jcartu` WARMIND MIT): Engine already naps at `4.5%` idle CPU; `spin=2048` added `-0.5%` decode / `-1.7%` C4 wakeup overhead on fast `sprint` steps (`21/21` exact SHAs; opt-in available).
- `ENGRAM_ASYNC=0` (`0326`, Mia `0190` / `@aliasocracy` Hyperflare): Regressed `-1.0%` to `-1.4%` vs our warm RAM-cached `io_uring` path (`21/21` SHAs; opt-in for cold NVMe Engram setups).
- `TOOL_NAME_ALIAS=0` (`0333`, Mia `v1.7.2`), `COPY_ADAPT=0` (`0320`), `COPY_PREDICT=0` (`0329`, Mia `0172`/`0188`), `CORPUS_SUFFIX=0` (`0318`, `@micachi` [TensorFold #12631](https://github.com/ashhart/TensorFold/pull/12631), single-tenant opt-in only, strictly `0` on benchmarks), `ENGRAM_IDLE_TRIM_S=0` (`0322`), `TAIL_TIMING=0` (`0317`).

### Verified Benchmark Receipts (`v1.8.0`, `SESSION_DISK=0`, `CORPUS_SUFFIX=0`, `VISION=1`)
- **SparkModelBench Protocol 6 (`TP=2`, scored on latest `Enntity/sparkmodelbench` anchors, `6/6` capabilities + `4/4` reasoning supplement + `#281` `8/8`+`8/8` generation capture):**
  - **Plus-Ten `2.80 bpw` `sprint` (`PR #336`, `31792230c4ab` `r3`, `12/12` Quality):** **`75.30` SI 2.3 / `75.7` SI 2.4 (`#1 OVERALL TP=2`**, `+0.65` vs `RAD v0.102.0 Turbo` `74.64`, **`+3.28` vs matched-quant `PlusTen 1.0.38` `72.02`**), `30.8/55` serving pillars (`C4 11.2`, `PF 8.7`, `Decode 6.8`, `Conc 4.1`), `20.0` Fidelity (`1.30574` / `0.56150`, `24/24` needles in **`73.51 s`** vs `PlusTen 1.0.38` `231.88 s`), **`5,797 / 6,778 / 6,920 / 6,900 / 6,770`** cold prefill (`+42%` over `PlusTen 1.0.38` `4,860`), **`4.43M tok/s` (`59 ms`)** 256K warm replay, **`21.72 s` med / `21.16 s` best C4** (`1.24 s` gap vs `PlusTen` `29.63 s`), **`107.02` code / `71.50` prose / `136.07` struct**, **`213.92` C=8**. *(Final `3da3aff45295` `r2` verification hit even faster speed marks: `107.26` code / `73.85` prose / `138.66` struct, `6,932` peak PF, `71.80 s` needles, `21.85 s` C4, `212.35` C8.)*
  - **Mia `2.92 bpw` `sprint` (`PR #338`, merged via `#341`, `1d41c4f73d43`):** **`73.15` SI 2.3 / `73.8` SI 2.4**, `30.2/55` serving pillars, `20.0` Fidelity (`1.30858` / `0.56040`, `24/24` needles in **`85.51 s`** vs stock Mia `v1.7.2` `306.4 s`), **`5,698..6,652`** cold prefill, **`22.85 s` C4** (vs Mia `v1.7.2` `47.90 s`), **`102.76` code / `69.12` prose / `132.09` struct**, **`212.93` C=8** (vs Mia `v1.7.2` `128.1`).
  - **BeastLlama `3.00 bpw` `4.0M` Pure FP8 `quality` (`PR #337`, merged via `#341`, `1d41c4f73d43`, UNPRUNED `6/6`, `12/12` Quality):** **`71.90` SI 2.3 / `74.0` SI 2.4 (`#1 Unpruned 6/6 TP=2`**, `+0.95` vs `v1.5.0`, `+1.80` vs `knapcio ds41-fast v0.20.0` `70.10`, `+2.46` vs `BeastLlama v1.5` `69.44`), `20.0` Fidelity (`1.29885` / `0.55840`, `24/24` needles in `88.69 s`), `4,626..5,659` cold prefill, `28.12 s` C4 (`0.97 s` gap), `84.93 / 56.43 / 113.67` decode, **`194.43` C=8**.
- **ReceiptBench `0.4.1` / `v0.8` (`spark-2x`, all `level: valid`, `46/46` PASS, `routing_exact=true`, `pruning_flags=[]`, `3/3` vision, `1,048,528` native ctx):**
  - **BeastLlama `3.00 bpw` `4.0M` Pure FP8 `rb-quality` (`c88f27f0`, `1d41c4f73d43`):** **`4,920.5 tok/s` 32K cold prefill (`+9.8%` vs `v1.7.0`)**, **`265.6 ms` (`21.98x`) 32K warm replay**, **`178.42 ms` stagger gap (WR)**, `63.58` C1d, `51.16` C1a, `116.74` C4, `148.28` C8, `123.92 ms` C8 ITL p95, `310.0 / 769.2 ms` TTFT, `1.642861` NLL, `94/93` Tool-Eval (`93.0`), **`1.0000` parity**.
  - **Plus-Ten `2.80 bpw` `sprint` exact `6/6` (`dec5e580`, `1d41c4f73d43`):** **`75.05` C1d (`+10.2%` vs matched-quant `PlusTen 1.0.38` `68.08`)**, **`62.28` C1a (`+10.9%` vs `56.15`)**, **`129.36` C4 (`+0.7%` vs `128.40`)**, `162.60` C8, **`6,021.3` 32K cold prefill (`2.16x` vs `2,786.2`)**, **`242.2 ms` warm replay (`3.07x` vs `743.0 ms`)**, `1,267.8 ms` stagger (vs `1,497.9 ms`), **`1.643391` NLL (vs `1.6505`)**, **`91.0` tools (`92/91` vs `90.0`)**, **`1.0000` parity**. *(With opt-in `0337` `PF_YIELD_ACTIVE_ROWS=1024`, `1b3d9fb9` on `3da3aff45295`: `75.60` C1d, `61.03` C1a, `130.60` C4, `165.84` C8, `287 ms` TTFT, `5,995.1` 32K PF, `248.9 ms` replay, **`674.3 ms` stagger `2.22x` smoother**, `92.0` tools.)*
  - **Mia `2.90 bpw` `sprint` exact `6/6` (`3436dc92`, `1d41c4f73d43`):** **`5,505.4` 32K cold prefill (`+91.2%` vs stock Mia `v1.7.2`)**, **`259.8 ms` warm replay (`37.9x` faster than Mia `9,838.4 ms`)**, **`154.64` C8 (`+24.3%`)**, `70.62` C1d, `57.88` C1a, `123.98` C4, `1.721041` NLL, `92.0` tools (`90/92`).

## 2026-12-30 (`ArcFlash v1.7.1`)

**Feature, upstream-parity, and tooling release (`314` clean sequential patches `0001..0292` and `0294..0315`, retaining the `0293` gap; image `tensorfold-dsv41:dsv41-mul1-tp2-stage3-9175258e331a`; `181/181` native Linux Bash 5 unit tests PASS). Adds four hardware-gated opt-in engine capabilities (`0312` Thinkingless WSP steering, `0313` TP2 prefill row splits for `KV_SPLIT=0`, `0314` sector-packed multi-ring `io_uring` Engram bulk read-ahead, `0315` standalone CUDA RB2 streaming index kernel) plus five upstream client/benchmark accounting fixes (`Mia #373`, `#377`, `#378`, `#379`, `#383`) with `21/21` exact 64-hex SHA parity and zero all-off overhead vs `v1.7.0`. Retains our active `#1` SparkModelBench Protocol 6 `v1.7.0` submission (`77.18` SI 2.3 / `76.65` SI 2.4, PR `#287`) with bit-exact default parity verified on `v1.7.1` (`76.90` SI 2.3 / `76.48` SI 2.4 pre-review, PERFECT `25.0/25.0` Quality, native `#281` `8/8`+`8/8` first-pass decode fidelity) and ReceiptBench `0.4.1` `4.0M` Pure FP8 verification (`level: valid`, `22/22` `[rank]` checks PASS, `65.26` C1d, `51.40` C1a, `4,657.2` 32K prefill, `183.42 ms` stagger gap, `1.642861` NLL, `94/93` Tool-Eval, `1.0000` C8-vs-C1 parity).**

### Hardware-Gated Opt-In Engine Capabilities (`0312..0315`, All Default Off)
- **Opt-in Zero-Training Thinkingless WSP / PEFT Steering (`0312`, `THINKINGLESS_PATH` + `THINKINGLESS_SCALE`, `@maybegrim` [ArcFlash #4](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/4)):** Loads compact rank-1 WSP `.safetensors` or PEFT directories read-only onto both ranks (`ffn` or TP-sharded `shared_w2`), plus offline `tf-dsv41 capture-wsp` and `tools/thinkingless/{build_manifest.py,solve_wsp.py}` solver tooling. Verified live on 2x GB10 (`loaded 1 layers target=ffn scale=1.000`, `tools/smoke.py` `smoke: OK`) with zero device buffers, launches, or env vars emitted when unset (`scripts/test_thinkingless.py` PASS).
- **TP2 Prefill Context Search & Router Row Splits (`0313`, `PF_SEARCH_SPLIT=0|off|1|stream|all`, `PF_ROUTER_SPLIT=0|1`, `@volfco` [Mia #376](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/376) `0183`):** Opt-in row-halving for eligible replicated-KV (`KV_SPLIT=0`) segments (`RG_TC=1` supported). Hardware-gated `21/21` exact SHAs; cleanly inactive under `KV_SPLIT=1` (`warning(dsv41): prompt row split inactive`); kept opt-in because stock ArcFlash `sprint` already owns prefill rows via `IDX_SPLIT=all` + `ROUTER_OWN=1` + `MHC_PF_SPLIT=1` + `CQSP-64`.
- **Sector-Packed Multi-Ring `io_uring` Engram Bulk Read-Ahead (`0314`, `ENGRAM_BULK=0..64`, `@totallyareaa` [Mia #380](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/380) `0139`):** Offloads non-urgent Engram read-ahead batches exceeding 512 merged extents to dedicated `io_uring` reader threads. Hardware-gated `21/21` exact SHAs on both BeastLlama `quality` (`+0.3%` 128K cold prefill at `ENGRAM_BULK=16`) and Plus-Ten `sprint` (`+0.2%` across 32K/96K/128K with zero decode cost); kept opt-in (`0` default) because ArcFlash already runs `ENGRAM_OWN_PF=1` + `ENGRAM_POLL=1` + `ENGRAM_REAP_BATCH=1`.
- **Standalone CUDA RB2 Streaming Index Kernel (`0315`, `PF_IX=0|1`, `@totallyareaa` [Mia #380](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/380) `0140`):** Drop-in CUDA replacement (`dsv41_ix_pf`) for Triton `_stream_rb2` with paged FP8 keys (`PSH>=7`, `KV_SPLIT=1` compatible) and automatic Triton fallback. Verified `32/32` bit-exact (`tf-dsv41-test stream-rb /assets/aot --ix` `stream-rb: PASS`) on SM121 GPU; kept opt-in (`0` default) because shipped profiles run native CUDA `STREAM_RB=4`.
- **Audited & Excluded from Mia `#380`:** `0137` (`PF_COMPACT`, superseded by `GM_FP8=1`), `0138` (`tp.swap`, unused), `PF_CSA` (dormant behind `ATTN_PF_CUDA=1` + `CQSP`), `0140` `PF_PAIR`/`PF_SPLIT` wrappers, and lossy `0141`.

### Upstream Client & Benchmark Accounting Fixes (`@matias-casal`)
- **Strict per-request cache accounting ([Mia #373](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/373)):** Added `tools/cache_usage.py` and updated `tools/bench.py` so missing `cached_tokens` stays `None` (distinct from explicit `0`) and invalid counts fail closed.
- **Cold prefix sharing & interleaved isolation probe ([Mia #377](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/377)):** Added `tools/prefix_lanes.py` and `first_content_only` notification support in `tools/checklib.py`.
- **Multi-stream zero-interval & SSE error handling ([Mia #378](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/378)):** Updated `tools/bench.py` to avoid `StatisticsError` on 1-token/buffered streams and reject non-null SSE `error` payloads.
- **Monotonic prefill yield & fan-out counter validation ([Mia #379](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/379), [#383](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/383)):** Fixed finish-time ordering in `tools/prefill_yield_check.py` and counter validation in `tools/prefix_fanout.py` (`30/30` new unit tests PASS).
- **GB10 hardware findings ([Mia #382](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/382), `@volfco`):** Incorporated verified 20-core GB10 topology, `231-236 GB/s` scattered-read planning floor, and Phison E27T full-disk `fstrim` ops guidance.

### Verified Benchmark Receipts (`9175258e331a`, commit `182954e9d125fecea0b5dd0c1efc8d6ef3ef4843`, `SESSION_DISK=0`)
- **SparkModelBench Protocol 6 (`TP=2`, `Plus-Ten 2.8bpw` `PROFILE=sprint`, `VISION=1`, `Enntity/sparkmodelbench @ fe5c0a9`, native `#281` `8/8` serial + `8/8` four-client generation capture on first pass with `0` warnings, `6/6` capabilities + `4/4` supplement, scored via `leaderboard/build.py` `errors={}`):**
  - **SparkIndex 2.3: `76.8984` (`#1 OVERALL`, `+0.95` over `RAD v0.102.0` `75.95`; shares identical bit-exact active defaults with `v1.7.0 r3` `77.18` within normal `decode/code` sampling variance)**
  - **SparkIndex 2.4 (`70/30`, pre-review): `76.4819` (`#1 OVERALL`, `+0.34` over `RAD v0.102.0` `76.15`, Speed `18.482` vs RAD `18.329`, `ded={}`)**
  - **PERFECT `25.0/25.0` Quality (`12/12`, `statement-redact` `132.2 s`, `task_speed=3.9683`, `15/15` decode gates)**, `20.0` Fidelity (`1.305739` / `0.561502`, `24/24` needles in `74.19 s`), Staggered C4 `11.7` (`21.91 s` median, `21.37 s` best), Prefill `8.7` (`5,677 / 6,668 / 6,872 / 6,904 / 6,777` tok/s), Decode `6.8` (`109.5` code / `70.8` prose / `135.3` struct), Concurrency `4.7` (**`162.32` C=4** / `207.08` C=8).
- **ReceiptBench `0.4.1` / `v0.8` (`spark-2x`, `BeastLlama 3.00bpw`, `PROFILE=rb-quality`, `TOP_P=0.95`, `4.0M` Pure FP8 `KV_SPLIT=1`, `VISION=1`, `run_id` `0a5792a5-96dd-4e41-94a6-003bcb9e1aa2`):**
  - **`level: valid` (`22/22` `[rank]` checks PASS, `routing_exact=true`, `pruning_flags=[]`, `0` errors):** **`65.26` C1 draftable (`+2.34%` vs `v1.7.0`, new record)**, **`51.40` C1 adversarial (new record)**, **`4,657.2` 32K cold prefill (`+3.93%` vs `v1.7.0`, new record)**, **`183.42 ms` staggered `4x16K` max gap (new record)**, `118.24` C4, `144.64` C8, `284.6 ms` (`21.68x`) 32K warm replay, `94/93` Tool-Eval, **`1.642861` bit-exact NLL**, **`1.0000` C8-vs-C1 parity**, `3/3` vision, `1,048,528` native ctx boundary PASS.

## 2026-12-30 (`ArcFlash v1.7.0`)

**Double `#1 OVERALL` across SparkModelBench Protocol 6 (`77.18` SparkIndex 2.3, `+1.20` over `v1.6.0`, `+1.23` over `RAD v0.102.0`; `76.65` SparkIndex 2.4 pre-review, `+0.50` over RAD, with `#281` `8/8` serial + `8/8` four-client generation capture) AND ReceiptBench `0.4.1` on FULL-TILT `4.0M` Pure FP8 KV (`level: valid`, `22/22` `[rank]` checks PASS, `+15.2%` C1 adversarial `44.54 -> 51.33`, `+9.3%` C4 `109.92 -> 120.14`, `+6.8%` C8 `138.68 -> 148.08`, `+5.1%` C1 draftable `60.68 -> 63.77`, `183.7 ms` stagger gap, `282.2 ms` 32K warm replay, `1.642861` bit-exact NLL, `94/93` Tool-Eval, `1.0000` C8-vs-C1 parity, `3/3` vision, `1M` native ctx).**

`310` clean sequential patches (`0001..0292` and `0294..0311`, retaining the `0293` gap; image `tensorfold-dsv41:dsv41-mul1-tp2-stage3-b12bb769b9ca`; locked engine commit `2447c709c14b39668aba8bc24104dc2bc1408401`; `134/134` native Linux Bash 5 unit tests PASS).

### Hardware-Validated Defaults Enabled in `v1.7.0`
- **Full-vocab GPU semi-autoregressive DSpark Markov (`0308`, `DRAFT_FULL_MARKOV=1`, `@mbicz` [ArcFlash #3](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/3)):** Runs full `129,280`-vocab GPU Markov transitions natively alongside `0299` (`DRAFT_TOPK=1`, `CHOOSE=par`) and `DS_HEAD2=1` with `0` extra VRAM (`6.9/7.0 GiB` free on `4.0M` BeastLlama). Lifts tokens/round `2.77 -> 2.99` (`+7.9%`), verified `17/17` greedy + `3/3` sampled bit-exact on unpruned `6/6` BeastLlama.
- **Deterministic MoE accumulation across all active presets (`GM_FIXED=1` on `sprint` & `turbo` matching `quality`/`rb-quality`):** Eliminates verify-batch-size accumulation drift under `EXPERT_TOPP=0.85` when paired with `DRAFT_FULL_MARKOV=1`, turning `statement-redact` from a deterministic 1-ULP near-tie timeout into a clean `170.2 s` PASS (`23 s` faster than without Markov) while lifting C=1 general to `85.27` (`+9.6%`) and prose to `84.81` (`+12.2%`).
- **L2 prefetch scheduling, bus-friendly pieces, and profile-matched caps (`0310`, `0311`, `@volfco` [Mia #374](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/374), [#375](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/375), [#381](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/381)):** Enables `L2PF_O_LATE=1`, `REINDEX_FIRST=1`, `BUS_PIECES=4`, `BUS_LEAD_US=18` across `turbo`/`quality`/`rb-quality`/`sprint`, plus `L2PF_O_MB=6`, `L2PF_F_MB=10.75`, `L2PF_PACE_GBPS=200` on `quality`/`rb-quality` (sweeping every BeastLlama metric over `12/12/150`) while keeping default `12/12/150` on `sprint`/`turbo`.
- **12-bit reversible router/mHC mirrors + L2 prefetch alignment (`0288`/`0292`, `PACK12=both`, `PACK12_L2PF_F=1`, `@volfco` [Mia #367](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/367)):** Exact 12-bit mirrors verified via device readback (`tf-dsv41-test pack12-bits` PASS) with site-f prefetch pointed at the active weight representation.
- **Tiled DSpark top-64 & parallel keyed choice (`0299`, `DRAFT_TOPK=1`, `CHOOSE=par`, `@volfco` [Mia #371](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/371)) and wider mHC stores (`0300`, `PF_MHC_STORES=1`, `@volfco` [Mia #370](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/370)):** Active across all four performance presets (`17/17` greedy + `3/3` sampled bit-exact).
- **Structured, grammar-aware, chained & member-rename copy drafting (`0294` `C1_TEMPLATE_DRAFT=1`, `0297` `GRAMMAR_COPY=2`, `0305` `COPY_CHAIN=1`, `0306` `COPY_DOT=1`):** Verified bit-exact across JSON/Markdown/XGrammar/code-edit suites (`COPY_REWRITE=4` + full history).
- **Sprint retained 16K prefill workspace (`PF_KEEP_WS=1` on `sprint` only):** Eliminates per-prompt 16K workspace alloc/free overhead (`8K` cold prefill `4,867 -> 5,708 tok/s` `+17.3%`, staggered C4 wall `23.11 -> 21.80 s`, max gap `1.44 -> 1.25 s`). Kept `0` on `4.0M` profiles for RAM headroom.
- **Automatic plain-BF16 Engram WKV detection in `quality` (`ENGRAM_X8=auto`, `ENGRAM_OWN_PF=auto`, `@mbicz` [ArcFlash #1](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/1)) and vision cut-in (`0296` `VISION_CUT_IN=1` on `quality`/`turbo`):** Safe auto-detection from `model.safetensors.index.json`; EXL3/scaled checkpoints stay on the original loader.
- **Unoffered DSML tool-call parser (`0309`, `@plotarmordev` [Mia #372](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/372)) & bounded Engram I/O waits (`0289`, `@npushkarev` [Mia #354](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/354)):** Verified live on GPU in both non-streaming and streaming modes (`finish_reason: tool_calls`); Engram gate waits bounded at 60 s (45 s per aio/io_uring reap).

### Opt-In / Kept Off by Default (Audited on Hardware)
- `PAGE_SORT=0` (`0301`, `@mbicz` [ArcFlash #2](https://github.com/wojo/ArcFlash-DSV41-1214-4M-2x-Spark/pull/2): effective on 64 KiB Linux kernels / R595; no-op on 4 KiB stock kernels), `FRONT_SPLIT=off` (`0287`, `QKV_COLS=1` wins on GB10), `GAP=0` (`0286`), `DENSE_K12_W8=0` (`0290`), `ENGRAM_OFF_PLAN=0` (`0285`), `LOOP_GUARD_STOP=0` ([Mia #356](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/356)), `IDX_ROWS=0` (`0298`), `VERIFY40=0` (`0302`), `IDX_BLK8=0` (`0303`), `IDX_DIRECT=0` (`0304`), `PREFILL_LONG_512=0` / `PREFILL_PACE2=0` (`0307`). See [PATCHES.md](PATCHES.md) and [CREDITS.md](CREDITS.md).

### Verified Benchmark Receipts (`b12bb769b9ca`, build commit `2447c709c14b39668aba8bc24104dc2bc1408401`, `SESSION_DISK=0`)
- **SparkModelBench Protocol 6 (`TP=2`, `Plus-Ten 2.8bpw` `PROFILE=sprint`, `VISION=1`, `6/6` capabilities + `4/4` supplement + `#281` `generation_supplement.json` `8/8` serial / `8/8` four-client usable pairs, scored via live `leaderboard/build.py`):**
  - **SparkIndex 2.3: `77.1796` (`#1 OVERALL`, `+1.20` over `v1.6.0` `75.98`, `+1.23` over `RAD v0.102.0` `75.95`)**
  - **SparkIndex 2.4 (`70/30`, pre-review): `76.6460` (`#1 OVERALL`, `+0.50` over `RAD v0.102.0` `76.15`, `+0.60` over `v1.6.0` `76.04`, Speed pillar `18.646` vs RAD `18.329`, `ded={}`)**
  - `12/12` Quality (`24.90`, `spd=3.885`), `20.0` Fidelity (`1.30574` short / `0.56150` long NLL, `24/24` needles), Decode **`7.1`** (**`119.52` code** `+18.5%` vs `v1.6.0` / `+42.2%` vs RAD, **`71.94` prose**, **`138.14` struct**, `15/15` gates), Staggered C4 **`11.7`** (**`21.80 s` wall**, `21.74 s` best, **`1.25 s` gap**), Prefill **`8.7`** (`cold=2.70`, `5,708 / 6,755 / 6,908 / 6,911 / 6,771` tok/s), Concurrency **`4.8`** (**`160.62` C=4**, **`210.43` C=8**).
- **ReceiptBench `0.4.1` / `v0.8` (`spark-2x`, `BeastLlama 3.00bpw`, `PROFILE=rb-quality`, `TOP_P=0.95`, `4.0M` Pure FP8 `KV_SPLIT=1`, `VISION=1`, `run_id` `bb0d167a-3030-446c-9aeb-a288efcdd0cb`):**
  - **`level: valid` (`22/22` `[rank]` checks PASS, `routing_exact=true`, `pruning_flags=[]`, `0` errors):** **`51.33` C1 adversarial (`+15.2%` vs `v1.6.0`)**, **`63.77` C1 draftable (`+5.1%`)**, **`120.14` C4 (`+9.3%`)**, **`148.08` C8 (`+6.8%`)**, **`183.73 ms` staggered `4x16K` max gap (`-7.8 ms`)**, **`282.2 ms` (`22.72x`) 32K warm replay (`-10.0 ms`)**, `94/93` Tool-Eval, **`1.642861` bit-exact NLL**, **`1.0000` C8-vs-C1 parity**, `3/3` vision, `1,048,528` native ctx boundary PASS, `<3.8%` repeat noise across every concurrency.

## 2026-12-28 (`ArcFlash v1.6.1`)

**Native `PARALLEL=1..16` support for `CED_DEVICE` warm replay (`0284-ced-all-slots`, `284` patches total, image `tensorfold-dsv41:dsv41-mul1-tp2-stage3-d02d492c92ef`).**

- **`0284-ced-all-slots.patch`:** Extends `ced_reuse.zig` (`State.initWays` + `Cmd.decode` + ring base & slot-set verification + rank slot-count agreement) to support **every `PARALLEL` slot count from `1` through `16`** (slot IDs `0..15`) instead of restricting `CED_DEVICE` to `1` or `8`. Wrong-slot vetoes fire before any decoder DMA copy; reassigned encoders gracefully fall back on decoder replay without errors.
- **Launcher & tests:** Updated `scripts/config.sh` (`wave_ced_device_ready`) and `tools/test_profiles.py` so all `PARALLEL=1..16` configurations enable `CED_DEVICE` cleanly while retaining fail-fast validation for missing `DRAFTS`/`SESSIONS`/`PREFILL_MODE=replay`/`PREFILL_PIECES`/`SESSION_SLOTS` prerequisites.
- **Verification:** `117/117` native Linux Bash 5 unit tests (`38.1s`), `279` Zig tests + `4,752` paired host-rank scenarios (`144` wrong-slot injections), and **5 live 2x DGX Spark hardware arms** (`BeastLlama 3.00bpw 4.0M quality`, `CQSP-64` on both ranks): `PARALLEL=4` (`CED_DEVICE=0` control `216.6 ms` -> `CED_DEVICE=1` **`49.7 ms`**, `4.4x` faster, `ROT 4x16K 208.5 -> 100.4 ms`), `PARALLEL=2` (`49.4 ms`), `PARALLEL=16` (`50.7 ms` on full `4.0M` KV!), and `PARALLEL=8` (`49.9 ms`) all hit `saves=9 hits=8 final_hits=4 declines=0`, `0/0` cross-salt leakage, and `100%` bit-exact `token_sha256` matching the `CED_DEVICE=0` control.

## 2026-12-28 (`ArcFlash v1.6.0`)

**`#1 OVERALL` on BOTH ReceiptBench `v0.8` boards on FULL-TILT `4.0M` Pure FP8 KV (`86.922` Shared / `88.221` Full, `191.56 ms` staggered gap record; plus `86.970 / 88.306` on `1.0M` Pure FP8) AND `#1 OVERALL` SparkModelBench v2 (`76.92` Sprint `12/12`, `6,810` 128K / `6,705` 256K cold prefill, `61 ms` / `4.31M tok/s` warm 256K chat replay, `206.1` C=8).** `283` clean sequential patches (`0001..0283`, image `tensorfold-dsv41:dsv41-mul1-tp2-stage3-36ebb0c9b72d`, build commit `b5e9a032546215e0a0f809e5399a1691fb726e67`).

### What's New (`0278..0283` + `rb-quality` Smoothness + Layout Guard)
- **`0278` `COPY_REWRITE=4` (all 6 presets):** Copy-aware speculative rewrite drafting (`+23.8%` variable rename `125.8 -> 155.7 tok/s`, `+8.5%` partial refactor, `+6.8%` refactor suite, `0%` fresh overhead, `100%` exact `token_sha256`).
- **`0280` `PF_EXPERT_PAIR=2` (`sprint`):** Routed MoE expert pairing during long prefill (`+66.7 tok/s` Cold 256K -> `6,705.4 tok/s`, `+54 tok/s` Cold 128K -> `6,809.6 tok/s`, first EXL3 over `6,700` at 256K).
- **`0282` + `0283-ced-plain-chat` (`CED_FINAL=1`, `CED_DEVICE_WAYS=4`, `CED_REPLAY_IMAGE=1`, `CED_CHAT=2` across all 6 presets):** Unlocks GPU-side exact terminal-ring reuse on `/v1/chat/completions` (salted + isolated public chat, `0` cross-salt leakage): `6.1x-6.2x` faster isolated 16K/64K warm chat (`196-204 ms -> 32-33 ms`), `1.85x-1.87x` faster SMB Warm 256K (`114-132 ms -> 61-73 ms`), `2.4x` faster 4-client 32K rotation (`198.6 -> 81.7 ms`), and `-35.7%` session snapshot RAM (`12.56 -> 8.07 MiB`).
- **`rb-quality` smoothness (`PREFILL_DECODE_ROWS=128`, `PREFILL_SHARE=0.50`):** Cuts staggered C4 max gap `-21.9 ms` (`213.4 -> 191.6 ms`, all-time record), TTFT p95 `-20.7 ms` (`778 -> 757 ms`), and worst repeat spread `4.43% -> 2.41%`.
- **`scripts/config.sh` graceful `CED_DEVICE` layout guard:** Auto-disables `CED_DEVICE` when `PARALLEL` is not `1` or `8` (such as `PARALLEL=4`, keeping compact session replay active) and fails fast on explicit contradictory flags instead of crashing at boot with `TerminalFailed`.
- **Opt-in / default-OFF (`0279` `DRAFT_LEARN=0`, `0281` `DRAFT_CENSUS=0`) and pruned hardware trials:** Dropped `0284-cutlass-x3ld-epi` (`-0.3%..-1.2%` decode regression despite `0` spills), parked `DS41_PAGE_KINDS` (`0` classified pages on 4 KiB kernel / R580), and dropped flat `MHC_PROJ_DEFER=13/14`.

### Verified Benchmark Receipts (`36ebb0c9b72d`, `b5e9a032546215e0a0f809e5399a1691fb726e67`)
- **ReceiptBench `0.4.1` / `v0.8` (`spark-2x`, `level: valid`, `mean_kl=0.0`, `94/93` tools, `1.642861` NLL, `3/3` vision, `1M` native ctx):**
  - `4.0M` Pure FP8 `KV_SPLIT=1` locked defaults (`128/0.50`, `run_id` `b3ca3fad`): **`86.922` (`#1 OVERALL` Shared) / `88.221` (`#1` All-Time Full)**, **`191.56 ms` stagger (WR)**, **`2.41%` spread**, **`757.3 ms` TTFT p95**, `45.81 ms` C1 p99, **`4,681 tok/s` cold 32K**, **`109.92` C4**, **`138.68` C8**.
  - `1.0M` Pure FP8 `KV_SPLIT=0` (`128/0.50`, `run_id` `90cc1ca2`): **`86.970` Shared / `88.306` Full**, **`62.04` C1d**, **`110.46` C4**, **`140.64` C8**, **`4,944 tok/s` cold 32K**, `2.49%` spread.
- **SparkModelBench v2 (`TP=2`, Ranked Protocol 5, `6/6` capabilities + `4/4` supplement with numeric `reasoning_effort 1..100`, scored via live `leaderboard/build.py`):**
  - `Plus-Ten 2.8bpw` `sprint` (`1.89M`, `PF_16K=1` + `PF_EXPERT_PAIR=2` + `CED_CHAT=2`): **`76.92` (`#1 OVERALL`, `12/12`, `+2.41` vs Ocean's 12 `74.51`, `+0.29` vs `v1.5.0` Sprint)**, **`6,810` 128K / `6,705` 256K cold prefill**, **`61 ms` (`4.31M tok/s`) warm 256K (`102.5x` at 32K)**, `100.9` code / **`68.4` prose** / **`140.2` struct**, `23.11 s` C4 (`1.44 s` max gap), **`206.1` C=8** (peak `207.9`), `20.0/20.0` fidelity, `24/24` needles.

## 2026-12-28 (`ArcFlash v1.5.0`)

**Double `#1 OVERALL` on BOTH community leaderboards: `#1 OVERALL` SparkModelBench v2 (`76.89` Everyday `4.0M` Turbo `12/12` & `76.65` Sprint `12/12`, `#1` Serving `32.1/55`, Full Features `6/6 + 4/4`, `+2.38` over `#2` Ocean's 12 `74.51`; plus `#1` Unpruned `6/6` BeastLlama Quality `4.0M` at `72.69`, `91.2` Code, `174.6` C=8) AND `#1 OVERALL` ReceiptBench `v0.8` Shared (`86.853`, HF PR `#29`, `1.0M` Pure FP8 `KV_SPLIT=0`) + `#1` All-Time Full (`87.956`, `4.0M` Pure FP8 `KV_SPLIT=1`).** `277` clean sequential patches (`0001..0277`, image `tensorfold-dsv41:dsv41-mul1-tp2-stage3-9e66594193f1`, build commit `c4135f8086f42e7cf541e05848d87a01aa18484a`): **eight hardware-verified, 100% SHA-256 bit-exact GB10 levers enabled by default, Arm D fast bit-exact `rb-quality`, RAM/disk QoL defaults, and zero dead knobs.**

### Eight Enabled GB10 Kernel, Memory & Warm-Replay Winners (`0269..0277`)
- **`0269` (prereq):** Register-ID RB4 barrier fix and tiled index view foundation.
- **`0270` `PF_ENGRAM_REUSE=2` (all `PF_8K` presets):** Compact 8K prefill workspace aliasing Engram buffers (`-740 MiB/Spark` BeastLlama, `-488 MiB/Spark` Plus-Ten), eliminating `2K` fallbacks at `GRAPHS_MAX=48`.
- **`0271` `STREAM_LAYOUT=4` (all 6 presets):** 8-row prepared index search (`+3.0%` / `-1.45 s` Plus-Ten 307K, `+1.3%` BeastLlama 307K).
- **`0272` `PF_TABLE=1 + PF_PIPE=2` (all 6 presets):** Prefill attention conversion table + 2-stage pipelined conversion (`+2.9%` Plus-Ten 128K, `+1.6%` BeastLlama 128K).
- **`0273` `SHARED16_DUAL=1` (`quality`, `rb-quality`):** Dual-CTA BeastLlama `K2=16` shared+routed W2 combine stacking orthogonally with `PF_PIPE=2`.
- **`0274` `CED_DRAFT_VALID=1 + CED_DEVICE=1` (all 6 presets):** Device-side CED terminal ring reuse doubling warm prefix cache replay speed (`256K` in `114-132 ms`, `2.0x-2.4x` vs `v1.4.0`).
- **`0275` `DENSE_PDL=1` (all 6 presets):** Blackwell Programmatic Dependent Launch (PDL) early weight loads for small-row decode (`R1..8`).
- **`0276` `X3LD_MIX8=1` (all 6 presets):** Dynamic CTA ballot taking `T8` transpose for thin expert groups in `R9..64` (`-3.0 ms` BL `R16`, `+5-16%` C4/C8 & Code).
- **`0277` `QKV_COLS=1` (all 6 presets):** Narrow `R1..8` QKV column split eliminating all 32 `R1` transposes (`-0.60 ms` BL / `-0.30 ms` PT at `R1`).
- **Arm D `rb-quality` + QoL Defaults:** Enabled `X3LD_EPI=1`, `ATTN_WRITE=1`, `ATTN_WRITE_FEW=1`, `ROUTER_WIDE=1`, `ROUTER_ROUND=1`, `ROUTER_OWN=1`, `HYBRID_FULL_HISTORY=1`, and `ADMIT_COALESCE_MS=3` in `rb-quality` (keeping `IX_WP_KERNEL=0`, `SEARCH_FIRST=0`, `COEF_LATE=0` for `mean_kl=0.0` & `94/93` tools); raised `GRAPHS_MAX=48` on `quality`, `SESSION_RAM_MIB=128`, `SESSION_DISK_KEEP=2`; documented `PREPARED_ONLY=1` (`~199 GiB/Spark` raw-shard reclaim) and required headless + `spark-attic` for `4.0M` BeastLlama.

### Verified Benchmark Receipts (`9e66594193f1`, `c4135f8086f42e7cf541e05848d87a01aa18484a`)
- **SparkModelBench v2 (`TP=2`, Ranked Protocol 5, `6/6` capabilities + `4/4` supplement with numeric `reasoning_effort 1..100`, scored via live `leaderboard/build.py`):**
  - `Plus-Ten 2.8bpw` `turbo` (`4.0M` + async disk): **`76.89` (`#1 OVERALL`, `12/12`, `+2.38` vs Ocean's 12 `74.51`)**, `102.2` code / **`68.0` prose** / **`140.8` struct**, `6,647` 128K / `6,516` 256K cold prefill, **`115 ms` (`2.28M tok/s`) warm 256K**, **`23.55 s` C4 (`1.43 s` gap)**, **`203.6` C=8**, `20.0/20.0` fidelity, `24/24` needles.
  - `Plus-Ten 2.8bpw` `sprint` (`1.89M`, `PF_16K=1` + `PF_PIPE=2`): **`76.65` (`#2 OVERALL` & `#1` Serving `32.1/55`, `12/12`)**, **`105.4` code (`#1` TP=2)** / `66.8` prose / `138.5` struct, **`6,756` 128K / `6,675` 256K cold prefill (EXL3 records)**, **`114 ms` (`2.30M tok/s`) warm 256K**, **`23.07 s` C4 (2x DGX Spark record)**, **`204.1` C=8**.
  - `BeastLlama 3.00bpw` `quality` (`4.0M` unpruned `6/6` + async disk): **`72.69` (`#1` Unpruned `6/6`, `12/12`, beats `knapcio v0.20.0` `71.80` & `BeastLlama v1.4` 4-bit KV `70.99`)**, **`91.2` code (`+16.2%` vs `v1.3.0`)** / `53.6` prose / `110.0` struct, **`5,614` 128K / `5,569` 256K cold**, **`132 ms` (`1.98M tok/s`) warm 256K**, **`28.81 s` C4 (`1.04 s` gap)**, **`174.6` C=8**.
- **ReceiptBench `0.4.1` / `v0.8` (`spark-2x`, `level: valid`, `mean_kl=0.0`, `94/93` tools, `1.642861` NLL, `3/3` vision, `1M` native ctx):**
  - `1.0M` Pure FP8 `KV_SPLIT=0` (Submitted HF PR `#29`, `run_id` `0873a596`): **`86.853` (`#1 OVERALL` Shared, beats `#26` `86.809`) / `87.724` Full**, `4,935 tok/s` cold 32K (`+26.9%` vs `v1.3.0`), `61.87` C1d / `44.94` C1a / `107.84` C4 / `139.64` C8, `217.1 ms` stagger.
  - `4.0M` Pure FP8 `KV_SPLIT=1` locked defaults (`3/0.50/192`, `run_id` `04679bd8`): **`87.956` (`#1` All-Time Full, `+1.45` vs `#26`) / `86.674` Shared**, **`213.43 ms` stagger (record)**, **`45.59 ms` C1 p99**, **`45.40` C1a**, **`108.66` C4**, `4,543 tok/s` 32K, `778.2 ms` TTFT p95.

## 2026-12-27 (`ArcFlash v1.4.0`)

**`#1 OVERALL` on SparkModelBench v2 (`79.87` Everyday `4.0M` Turbo `12/12` & `78.53` Sprint, Full Features `6/6 + 4/4`, `+1.82` over `#2` `78.05`, `+2.16` over `v1.3.0`).** `268` clean sequential patches (`0001..0268`, image `tensorfold-dsv41:dsv41-mul1-tp2-stage3-aeea648e1a42`, build commit `28bd4787592c`): **nine hardware-verified bit-exact GB10 optimizations enabled by default in presets, and nine dead or flat experimental controls completely pruned** (including `v1.3.0`'s unused `0252` `MXFP8` knob).

### Nine Enabled GB10 Kernel & Transport Winners (`0260..0268`)
- **`0260` `SHARED16_COMBINE` (`quality`, `rb-quality`):** Fuses BeastLlama `K2=16` shared-expert output with routed contributions.
- **`0261` `PF_QK=2` (all 6 presets):** Register-resident Q in native CUDA prefill attention (`+1.8-4.8%` cold prefill, 100% SHA-256 bit-exact).
- **`0262` `GM_FIXED` (`quality`, `rb-quality`):** Fixed-width `K2=6` grouped FP8 prefill GEMM specialization on BeastLlama.
- **`0263` `ENGRAM_X8_TP` (`turbo`, `sprint`):** Column-sharded row-mode Engram X8 across TP2 (`-157.9 MB/rank/step` unique packed traffic).
- **`0264` `KV_BULK_PREFIX` (`quality`, `rb-quality`, `turbo`, `balanced`, `strict`):** Deduplicated variable-prefix split-KV RoCE bulk transfers with exact dense restoration on rank mismatch.
- **`0265` `LIN3` (all 6 presets):** Single-pass `3x16` dense weight loads at the production `R48` bucket (`+5.2-6.5%` C=4/C=8).
- **`0266` `X3LD_ISSUE` (`quality`, `turbo`, `sprint`, `balanced`, `strict`):** Hoisted L2 cache policy handles and predicated activation loads in `x3ld` decode (`-10%` static HMMA loop span, `0` spills).
- **`0267` `DS_HEAD2_WIDE3` (`quality`, `rb-quality`):** Wide two-step DSpark output head on BeastLlama `M=20/40`.
- **`0268` `X3LD_T8` (`quality`, `turbo`, `sprint`, `balanced`, `strict`):** Single-pass transposed 8-row `x3ld` MMA for `R1..8` (`147 -> 114` regs, `+5.2-5.4%` code decode).
- **Pruned (zero references left):** `0252` (`TF_CUDA_SM121A_MXFP8`), `CQSP_LOCAL_FUSE`, `PF_SCRATCH_DEEP`, `PF_32K`, `GM_ROT16`, `STREAM_PACKED`, `INDEX_PAIR`, `ATTN_SECTORS`, `ENGRAM_OWNER_A2A`.

### Verified Benchmark Receipts (`aeea648e1a42`, `28bd4787592c`)
- **SparkModelBench v2 (`TP=2`, Ranked Protocol 5, `6/6` capabilities + `4/4` supplement with numeric `reasoning_effort 1..100`):**
  - `Plus-Ten 2.8bpw` `turbo` (`4.0M` + async disk): **`79.87` (`#1 OVERALL`, `12/12` EVERY TASK PASSED, `+2.16` vs `v1.3.0`)**, **`102.1` code (`+5.2%`) / `65.1` prose (`+3.6%`) / `134.7` struct**, **`6,345` 128K / `6,171` 256K prefill**, **`24.54 s` C4**, **`193.5` C=8**, `20.0/20.0` fidelity, `24/24` needles.
  - `Plus-Ten 2.8bpw` `sprint` (`1.89M`, `PF_16K=1` + `PF_QK=2`): **`78.53` (`#2 OVERALL`, `+0.86` pure serving speed vs `v1.3.0`)**, **`103.3` code (`+5.4%`) / `66.1` prose (`+5.1%`) / `134.8` struct**, **`6,446` 128K / `6,300` 256K prefill (EXL3 records)**, **`23.81 s` C4 (2x Spark record, `-4.0%`)**, **`197.2` C=8 (`+5.2%`)**, `35.4/55` `#1` serving pillars.
  - `BeastLlama 3.00bpw` `quality` (`4.0M` unpruned `6/6`): verified `+3.5%` 128K (`5,324`), `+4.2%` 256K (`5,265`), `+6.5%` C=4 (`121.8`), `+4.8%` C=8 (`171.4`), `30.16 s` C4, `12/12` tasks, `+0.31` task speed (`v1.3.0` `75.01` retained on SMB pending a clean decode-prose `r2`).
- **ReceiptBench `0.4.1` / `v0.8` local preview (`rb-quality`, `r2`, `level: valid`):** `32K` cold prefill jumped **`3,888 -> 4,396 tok/s` (`+13.1%`)**, C8 `135.60`, C8 ITL p95 `120.1 ms` (`-2.3%`), staggered wall `34.18 s`, fairness p10 `8.680`, `mean_kl = 0.0`, `94/93` tool-eval, `3/3` vision (formal submission targeting `#1` on both boards follows in `v1.4.1`).

## 2026-12-26 (`ArcFlash v1.3.0`)

**`#1 OVERALL` on BOTH ReceiptBench v0.8 boards (`87.79` Full / `86.69` Shared at full `4.0M` pure FP8 KV, `mean_kl = 0.0`, `11.12/12` Smoothness) and `#1` SparkModelBench v2 Ranked Protocol 5 + First Full Features `6/6 + 4/4` (`77.72` Everyday `4.0M` Turbo / `77.70` Sprint / `75.12` BeastLlama Quality `4.0M` `12/12`).** `+40` stacked patches (`0221..0260`, `260` total) on one unified Docker image (`tensorfold-dsv41:dsv41-mul1-tp2-stage3-e6f14bbb838e`).

### Engine, Kernel & Quality-of-Life Highlights (`0221..0260`)
- **`0256` + `0257` CQSP-64 Stage A+B Row-Owned Encoder Attention (inspired by `ds41-fast` MIT):** Rank-symmetric peer-weight admission (`L0..19` Plus-Ten, `L4..19` BeastLlama `4.0M`) with modulus-16 segment coverage (`99.2%` at 128K), cutting cross-rank swaps with **100% SHA-256 bit-exactness** on BeastLlama (`+5.0%` Quality, `+9.7%` Turbo, `+12.3%` Sprint at 128K).
- **`0229` + `0231` `PF_16K=1` 16,256-Row Prefill Tier:** Unanimous `16,256 -> 8,064 -> 2,048` fallback with materialized index-scratch sizing (`6,333 tok/s` 128K and `6,197 tok/s` 256K on `sprint`).
- **`0254` + `0250` + `0258` + `0249` + `0245` + `0248` Bit-Exact CUDA Wins:** Register-resident `attn_pf` online softmax (`0254`), two-tile `ROT_FOLD` `LIN2_ROT=1` (`0250`), compact live `x3ld` tiles (`0258`, `-50%` to `-75%` static CUDA-graph grids), `DS_HEAD2_MAX_ROWS=40` on BeastLlama (`0249`), paired router rotations (`0245`, `npushkarev`), and owned-row Engram prefill `ENGRAM_OWN_PF=1` (`0248`).
- **`0228` Full Numeric `reasoning_effort` (`1..100`):** First TP=2 1214 build passing all `6/6` SparkModelBench capabilities + `4/4` reasoning supplement probes (`--numeric-effort 37`, `reasoning: reported`).
- **`0255` Full-History Suffix Copy Index (`HYBRID_FULL_HISTORY=1`):** Bounded 1M-token ring with 3/5-gram hash chains (`+11.9%` on 21K code-edit replays, 100% bit-exact, enabled on `quality` and `turbo`).
- **`0259` + `0260` Async NVMe Session Parks & `SESSION_DISK_KEEP` (`@volfco`, Mia PRs `#344` & `#342`):** Background NVMe session writes with foreground restore priority (`SESSION_ASYNC=1` when `SESSION_DISK=1`) and safe opt-in startup retention (`SESSION_DISK_KEEP=all` default via `scripts/session_cache.py`).
- **`0236`..`0244`, `0246`..`0247`, `0253`, `start.sh`:** Ported Mia PRs `#331`, `#334`, `#338`, `#339`, `#340` (`@Xza85hrf`), `#341` (`@volfco`), plus `ashhart` `0246`, `Joshua Warren` `0247`, `0234`/`0242` strict PTX `acq_rel` synchronization, `0253` startup graph priming (`GRAPHS_PRIME=1`), profile-isolated calibration hashes, and `PROFILE=rb-quality` preset.

### Verified Benchmark Receipts (`e6f14bbb838e`, `1d9666698719`)
- **ReceiptBench `0.4.1` / ReceiptIndex `v0.8` (`spark-2x`, `level: valid`, `run_id` `67616eef`):**
  - `BeastLlama 3.00bpw` `PROFILE=rb-quality` (`4.0M` `KV_SPLIT=1`, unpruned `6/6` exact routing): **`87.79` Full (`#1 OVERALL`, `+1.50` vs BeastLlama v1.3 `#24` `86.29`, `+0.66` vs `#23`)** and **`86.69` Shared (`#1 OVERALL`, `+0.14` vs `#24`)**, **`11.12/12` Smoothness (`+1.89` vs `#24`)**, `231.5 ms` staggered `4x16K`, `106.5` C4, `134.5` C8 (`+8.7%` vs `#24`), `3,888 tok/s` cold `32K` (`+6.8%` vs `#23`), `100.00%` batch parity (`273/273`, `mean_kl = 0.0`), `3/3` vision, `1,048,576` native context.
- **SparkModelBench v2 (`TP=2`, Ranked Protocol 5, `6/6` capabilities + `4/4` supplement with numeric `reasoning_effort 1..100` on all 3 runs):**
  - `Plus-Ten 2.8bpw` `turbo` (`4.0M` + async disk): **`77.72`** (`#1` Protocol 5 & `#1` `4.0M`, `+0.72` vs `v1.2.0` Turbo), **`24.89 s` C4**, **`6,221 tok/s` 128K**, **`191.9` C=8**.
  - `Plus-Ten 2.8bpw` `sprint` (`1.89M`, `PF_16K=1` + `CQSP-64`): **`77.70`** (`34.5/55` `#1` serving pillars), **`24.80 s` C4**, **`6,333 tok/s` 128K / `6,197 tok/s` 256K** (`876K` warm), `187.4` C=8.
  - `BeastLlama 3.00bpw` `quality` (`4.0M` unpruned `6/6` + async disk): **`75.12`** (`+0.95` vs `v1.2.0` `74.17`), **`12/12` task checks (`16.0/16.0`)**, **`5,146 tok/s` 128K / `5,051 tok/s` 256K**, **`6.9` decode (`+0.6`)**, `163.6` C=8.

## 2026-12-25 (`ArcFlash v1.2.0`)

**Double `#1 OVERALL` on BOTH SparkModelBench v2 (`TP=2`, `77.85`) and ReceiptBench v0.8 (`spark-2x`, `87.13` Full / `86.49` Shared at full `4.0M` pure FP8 KV).** `+18` stacked patches (`0203..0220`, `220` total) on one unified Docker image (`tensorfold-dsv41:dsv41-mul1-tp2-stage3-ceec6a3fe710`) supporting `BeastLlama 3.00bpw`, `Plus-Ten 2.8bpw`, and `Mia 2.92bpw` with zero 4-bit KV, zero Coal4/Coal6, and active GPU vision.

### Engine & Kernel Highlights (`0203..0220`)
- **`0218` `DS_HEAD2=1` & `0219` `IX_WP_KERNEL=1`:** Two-step DSpark output head supporting both `.lanes` 4/6-bit (`Plus-Ten` / `Mia`) and 8-bit `k2=16` (`BeastLlama`), paired with native `sm_121` bit-exact `attn.ix_wp` (`-16.3%` draft pass `4.06 -> 3.40 ms`, `-8.8%` 16-row verify `71.7 -> 65.4 ms`).
- **`0205` `ATTN_WRITE` & `0214` `ATTN_WRITE_FEW`:** Native `sm_121` CUDA decode attention kernels for `1..64` rows with fused `ROT_FOLD` variants.
- **`0206` `ROUTER_WIDE`, `0207` `ROUTER_ROUND`, `0213` `ROUTER_OWN` (vision-safe), `0210` `X3LD_EPI` (`PD_GU=2/GU_WIDE=1/GU_FILL=4` with `K2=(2,16)`):** Accelerated routing and fused MoE gate/up epilogues.
- **`0203` `longpf` 1M fused-`wo_a` fix, `0204` `PLAN_DRAW`, `0208` `SEARCH_FIRST`, `0209` `ENGRAM_CPU=auto` (`5000us`), `0211` `k4Leave` + `ENDING_FIRST` + `DEBT_BOUND`, `0212` `FATE_THREADS` + `CALIB=measure`, `0215` 4-bit `K2=8` `PF_DENSE_FP8`, `0216` `SHORT_JOIN`, `0217` stream-ordered clears, `0220` single-pass `replySpans` (Mia PR `#331`).**
- **Presets & Memory Defaults:** Added `PROFILE=sprint` (`1.85M` FP8 KV peak preset), auto-zeroed `KV_MIRROR=0` when `KV_SPLIT=0`, set `GRAPHS_MAX=16`, `MEMGUARD_GIB=1.0/0.65`, and `SERVE_DIP_GIB=1.2` (keeps `PF_8K` `8064`-row segments active on `4.0M` `BeastLlama` alongside `DS_HEAD2=1`).

### Verified Benchmark Receipts
- **SparkModelBench v2 (`TP=2`, Protocol 4, `6/6` capabilities + `3/3` reasoning supplement on all 3 runs):**
  - `Plus-Ten 2.8bpw` `sprint` (`1.85M`): **`77.85` (`#1 OVERALL`, `+0.68` over PLI Labs `77.17`)**, `12/12` tasks, `20.0/20.0` fidelity (`1.30574` short NLL).
  - `Plus-Ten 2.8bpw` `turbo` (`4.0M` + `SESSION_DISK=1`, `sparkgov balanced`): **`77.02` (`#1` `4.0M` everyday)**, **`103.4` code (peak `112.5`)**, **`183.0` C=8**, `26.68s` C4.
  - `BeastLlama 3.00bpw` `quality` (`4.0M` unpruned `6/6` + `SESSION_DISK=1`, `sparkgov balanced`): **`74.19`**, **`12/12` tasks (`16.0/16.0`)**, **`#1` Fidelity (`1.29885`)**.
- **ReceiptBench v0.8 (`spark-2x`, `46/46 PASS`, `level: valid`, `run_id` `92c1da4f`):**
  - `BeastLlama 3.00bpw` `quality 6/6` (`4.0M` `KV_SPLIT=1`, exact routing, `sparkgov balanced`): **`87.13` Full bundle/2 (`#1 OVERALL`, `+1.52` over `#1` competitor `c66a` `85.61`)** and **`86.49` Shared Board (`#1 OVERALL`, `+0.40`)**, **`10.58` `#1` Smoothness**, `58.81` C1 draft (`+5.0%` vs `v1.1.0`), `1,273 ms` TTFT p95, `1.0000` batch parity (`kl=0.0`), `3/3` vision, `1,048,527` native context.

---

# Changelog (Prior Releases)

## 2026-12-20 (v1.5.2)

Root-caused and eliminated `~3.5–5.2 GiB` per Spark (`~7–10 GiB` cluster-wide) of avoidable engine host/GPU memory overhead with **zero Docker/Zig image rebuild**, **100% lossless greedy parity (`6/6` exact SHA-256 hashes)**, and **zero speed regression** (`+7.1%` faster at 128K needle prefill), plus fixed vision lazy-load OOM and `VISION_ON_WORKER=1` memory pressure ([#284](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/284)).

- **Engine memory reclaim defaults (`scripts/config.sh`, `start.sh`, `scripts/local.sh.example`, `scripts/test_vision_malloc.py`):**
  - **`ENGINE_NCCL_TRIM=1` (default, opt-out `0`):** Caps NCCL from `128` NET/IB connections (`1,177 MiB` of `/dev/zero` shmem + IB QP/MR slab per Spark) to `8` (`NCCL_MAX_NCHANNELS=4`, `NCCL_BUFFSIZE=2097152`, and `NCCL_PROTO=Simple` when `COMM_BACKEND=roce`, since RoCE already handles all decode and `<= 1 MiB` collectives). Reclaims **`~1.13 GiB` shmem per Spark**; explicit `NCCL_*` overrides take precedence without duplication.
  - **`ENGINE_MALLOC_TUNING=1` (default, opt-out `0`):** Sets `MALLOC_ARENA_MAX=2`, `MALLOC_MMAP_THRESHOLD_=131072`, and `MALLOC_TRIM_THRESHOLD_=131072` on both engine containers so temporary weight-loading and `rope.bin` reads return immediately via `munmap()` instead of stranding `~1.4 GiB` in `[heap]` and 20+ 64 MiB glibc thread arenas.
  - **`ARENA=pack` (`TF_DSV41_ARENA=pack`, default, opt-out `0`):** Packs all `~3,090` permanent boot GPU buffers into `1` contiguous mapping (`0.9–2.1 MiB` slack) instead of thousands of individual 2 MiB-rounded `cuMemAlloc` calls.
  - **`EX_STACKS=1` (`TF_DSV41_EX_STACKS=1`, default, opt-out `0`):** Uploads routed and shared expert `suh`/`svh` adjacent so `258` expert stacks are read in place (**`0.55 GiB` GPU RAM saved per Spark**).
  - **`STREAM_LAZY=1` (`TF_DSV41_STREAM_LAZY=1`, default, opt-out `0`):** Allocates the `256 MiB` 1M-context stream top-k scratch only while streaming prefills run and releases it immediately afterward.
- **Vision worker memory & lazy-load OOM fix (`tools/vision/vision_encoder.py`, `scripts/config.sh`, `start.sh`, [#284](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/284)):**
  - Streams vision tensors from the `5.42 GiB` safetensors shard directly into pre-allocated GPU parameters with strict key/shape checks, drops shard page cache via `posix_fadvise(POSIX_FADV_DONTNEED)`, and frees CPU/CUDA staging caches — fixing first-request lazy-load CUDA OOM when `VISION_PRELOAD=0` and saving `~800 MiB` RAM even with `VISION_PRELOAD=1`.
  - Defaults `VISION_IDLE_UNLOAD_S=60` when `VISION_ON_WORKER=1` (and sets `VISION_PRELOAD=0` whenever `VISION_IDLE_UNLOAD_S > 0`).
- **Verification (`spark5` + `spark6`, `v1.5.1` → `v1.5.2`):**
  - `spark5` (rank 0) boot `MemAvailable`: `5.50 → 7.84 GiB` (`+2.34 GiB`, worst serving point `3.50 → 5.84 GiB`, swap `-2.93 GiB`, zero floor warnings); `6.70 GiB` available even after 128K needle + full multi-slot decode.
  - `spark6` (rank 1) boot `MemAvailable`: `9.19 → 11.53 GiB` (`+2.34 GiB` at boot, `10.67 GiB` after 128K + full load); `tf-dsv41` host RSS `4.45 → 2.06 GiB` (`-2.39 GiB`); active CUDA memory `104.92 → 104.06 GiB` (`-0.86 GiB`).
  - `6/6` exact greedy SHA-256 hash matches; `32K` prefill `2864 tok/s` (`0%` diff); `128K` needle `1/1 CORRECT` at `2667.3 tok/s` (`45.97s` vs `49.26s`, `+7.1%`); `vision_order.py` `22/22 PASS`; `161/161` script unit tests pass.

## 2026-12-19 (v1.5.1)

Live-reproduced and fixed six real bugs from open issues and community PRs, verified 100% lossless (`6/6` exact greedy SHA-256 hash parity vs `v1.4.6` and `v1.5.0`) on `spark5` + `spark6`.

- **Patch `0114`** (PR [#277](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/277), fixes [#272](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/272), by `@lxman`): Keep offered tools in the rendered prompt on `tool_choice: "none"` (OpenAI Chat, `/tokenize`, Anthropic Messages, Responses) while keeping reply-time tool calls forbidden — live verified `cached=0` (`1.25s`) → `cached=3,120/3,145` (`0.45s`, `tool_calls=None`).
- **Patch `0115`** (fixes [#265](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/265), by `@jds1-ai`): Preserve a grid-aligned pre-image text snapshot at `text_end` across whole-prefill (`target.zig`) and piece-prefill (`vision_pieces.zig`) for both `SESSION_MARKS=0` and `=1` with `r.gap=512` RAM-safe deduplication and warm-resume guard — live verified image swap `cached=0` (`1.47s`) → `cached=3,008/3,211` (`0.80s`) with zero cross-image leakage (`vision_order.py` `22/22 PASS`).
- **Patch `0116`** (PR [#273](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/273), fixes [#266](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/266), by `@lxman`): Support native unspaced `<｜DSML｜parameter>` inside `<｜DSML｜function_calls>` and balanced nested DSML blocks/invokes/parameters inside string and typed tool arguments across both whole and streaming parsers.
- **Patch `0117`** (PR [#281](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/281), addresses [#279](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/279), by `@lxman`): Flush active decode streams' newly sampled tokens (`deliverReady`) before blocking on joiners' non-join `runFinals()` in `lane_rounds.zig`, reducing client-visible SSE gap stacking.
- **Patch `0118`** (PR [#271](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/271), by `@matrixfede`): Respect the absolute image read deadline on the active vision socket (and handle `EINTR`/`EAGAIN` on `poll`/`recv`) instead of aborting slow image batches with HTTP `503 VisionIo` after 3 missed health probes — live verified with a 24-image batch (`8.06s`, HTTP `200`).
- **Vision startup fail-fast (`start.sh`, `scripts/test_scripts.py`, `README.md`)** (PR [#268](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/268), addresses [#256](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/256), by `@lxman`): Fail fast with container logs and CUDA diagnostics when `dsv41-vision` exits early instead of waiting up to `VISION_WAIT` (`180s`) silently.

## 2026-12-19 (v1.5.0)

Ported strictly lossless engine, vision, config, and 2-Spark fleet operations improvements from `pico-dgx-ds4` (`v1.5`–`v1.6` / `lossless-opt-w4`), hardened via adversarial review and verified bit-for-bit identical against `v1.4.6`.

- **Patch `0111` (RoCE extended verbs, Thread Domain, and 924B inline RC writes):** Uses Linux `rdma-core` extended verbs (`ibv_alloc_td`, `ibv_alloc_parent_domain`, `ibv_create_cq_ex`, `ibv_create_qp_ex`, `ibv_wr_*`) verified against `rdma-core 50.0` ABI offsets to eliminate per-QP/CQ mutex contention on the dedicated poller thread and negotiate inline RC writes up to `924 B` (`ROCE_INLINE`, fallback ladder `912/768/512/256/16`, escape hatch `ROCE_EXT_VERBS=0`). Hardened with single-thread proxy ownership on abort (`proxy_alive` + `abort_flag`), exact legacy `post_send` partial-accept accounting/poisoning, and strict fail-closed reverse-order teardown in `closeQueues()`.
- **Patch `0112` (Decode site `.x` L2PF `skip_ix`):** Adds dedicated `s.L{d}.pf.x.noix` L2 prefetch tables (`8` tables, `L2PF_SKIP_IX=1` default) used exclusively by short-context decode (`prefetchXDecode()`) when `skipIndexFor()` bypasses the indexer, warming `wq_b` directly instead of unused `ix_wq_b`. Prefill (`prefetchX()`) continues warming `ix_wq_b`, and `block.Options` is kept unchanged so persistent KV session hashes remain compatible.
- **Patch `0113` (Engram `io_uring` `flushSq()` bounded deadline hardening):** Handles both `error.SystemResources` (`EAGAIN`) and `error.CompletionQueueOvercommitted` (`EBUSY`), replaces untimed blocking `r.reap(1)` with non-blocking `reapReady(r)` plus bounded `nanosleep` backoff (`50µs → 500µs`) against an enforceable 30s monotonic deadline, and flushes pending SQEs in both `drain()` and `wait()`.
- **Default `MAX_TOKENS=262144` & config wiring (`scripts/config.sh`, `start.sh`, `scripts/local.sh.example`):** Raises default `MAX_TOKENS` from `32768` to `262144` (preventing silent 32K reasoning truncation while TensorFold continues auto-clamping omitted `max_tokens` to remaining context room) and wires validated `ROCE_EXT_VERBS`, `ROCE_INLINE`, and `L2PF_SKIP_IX` overrides.
- **Vision sidecar truncated-JPEG recovery (`tools/vision/jpeg_recovery.py`, `tools/vision/inference/image_processor.py`):** Recovers truncated JPEGs (missing EOI markers) in an isolated CPU-only subprocess (`RLIMIT_AS=256 MiB`, `RLIMIT_CPU=12s`, max `16 MiB` input / `16M` pixels / `24 MiB` output), gated on JPEG SOI magic (`0xFF 0xD8`), preserving parent Pillow state and re-raising the original `OSError` on non-JPEG or unrecoverable images.
- **2-Spark fleet diagnostics & integrity tools (`scripts/fleet-doctor.py`, `scripts/weights-integrity.py`, `scripts/hang-capture.sh`):** Adds live 2-Spark fleet health & drift auditing (RAM, page size, GPU thermals/clocks, dual-rail RoCE, `spark-attic`, vision sidecar, container image/env parity), fast/full SHA-256 weight/shard manifest verification, and two-node hang diagnostic capture bundles, with offline tests in `scripts/test_fleet_doctor.py`.
- **Verification (2× DGX Spark `spark5` + `spark6`, `v1.4.6` → `v1.5.0`):** `6/6` exact greedy SHA-256 hash matches; multi-concurrency decode speedups of `+16.9%` (`bench.py multi x4`: `114.49 → 133.81 tok/s`), `+8.3%` (`c4_prose_t1`: `108.30 → 117.30 tok/s`), `+7.2%` (`c8_prose_t1`: `106.89 → 114.61 tok/s`), `+6.7%` (`c4_code_t0`: `128.18 → 136.78 tok/s`), `+7.1%` (`smoothness.py steady_c2`: `91.3 → 97.8 tok/s`), and `+4.0%` (`prefill 2K`: `2157.71 → 2243.64 tok/s`); `194/194` offline unit tests; `toolcheck`, `anthropiccheck` (7/7), `vision_order` (22/22), live truncated-JPEG E2E, `needle` (8K/32K/64K/128K), `concurrent_check`, `prefill_yield_check`, `prefix_fanout`, `prompt_reuse`, `end_of_turn`; and a **30-minute sustained mixed soak (`733/733 OK`, `0` errors, flat RAM, `0` kernel/RoCE faults, `6/6` post-soak exact hashes)**.

## 2026-12-19 (v1.4.6)

- **Runtime memory guardrails (`scripts/config.sh`, `start.sh`):** Keep the existing `4.0 GiB` boot gate (`FLOOR_HARD_GIB=2.0`, `SERVE_DIP_GIB=2.0`, `POST_BOOT_GIB` unset) while raising default runtime ceilings away from `MEMGUARD_GIB=2.0`: `GRAPH_FLOOR_GIB=3.5` (derived `max(3.5, FLOOR_HARD_GIB+0.0625, PF_WS_FLOOR_GIB+0.125)` instead of inheriting `2.125 GiB`), `PF_WS_FLOOR_GIB=3.0` (`max(3.0, FLOOR_HARD_GIB)`), `GRAPHS_MAX=24` (up to `48` split row graphs instead of `96`), `PROGRAMS_MAX=64` (instead of `128`), and `VISION_MALLOC_TUNING=1` by default. Exposes opt-in `DRAFT_GRAPHS_MAX` and `VISION_IDLE_UNLOAD_S` (PR [#254](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/254)), preserves raw `TF_DSV41_*` override precedence, warns when `CONTEXT < 1048576` leaves `POOL_TOKENS` at its `1.5M` default, and requires **no Docker/Zig image rebuild** (`image_hash` and `prepared_state` unchanged).
- **Resilient foreground & systemd lifecycle (`start.sh`, `scripts/nodes.sh`, `systemd/supervise.sh`):** Eliminates false-positive teardown on transient SSH/`docker inspect` hiccups, `docker logs -f` disconnects (e.g. log rotation), or `docker wait` errors. Adds shared `container_wait_code` and direct-SSH-PID tri-state `worker_container_state` helpers, requires two consecutive confirmed worker exits before stopping rank 0 (with stop retries), decouples log following from lifecycle control, and terminates child SSH/Docker helpers cleanly on `SIGTERM`.
- **Vision sidecar memory & idle-unload safety (`tools/vision/vision_encoder.py`):** Streams segmented BF16 replies without full-batch payload copies and releases per-frame buffers between requests (PR [#270](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/270)), runs `gc.collect()` on idle unload, and updates the monotonic activity timestamp under `_lock` to prevent idle-unload races.
- **`memguard` diagnostics (`scripts/memguard.sh`):** Captures a concurrent pre-kill `/proc/meminfo` summary alongside top-RSS processes, logs `trigger=hard|sustained`, elapsed time under floor, and failed `docker kill` exit codes (retrying immediately on failed kills while rate-limiting failure logs), and avoids deleting `/dev/null` when `mktemp` fails.
- **Tests & Docs (`scripts/test_scripts.py`, `scripts/test_vision_malloc.py`, `scripts/test_systemd_unit.py`, `tools/vision/test_vision_cache.py`, `README.md`, `scripts/local.sh.example`):** Expanded offline regression suite to `156` passing tests covering runtime floor derivation/precedence, `image_hash`/`prepared_state` invariance, `memguard` triggers/retries, foreground/systemd resilience, and vision segmented framing + idle-unload concurrency.

## 2026-12-18 (v1.4.5)

- **Patch `0107`** (PR [#247](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/247)): Reuse an earlier shared system boundary in `kv/marks.zig` when a short user turn places the prompt end mark within `Rules.gap` (default 512 rows) of the last system mark.
- **Patch `0108`** (PR [#246](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/246), hardened): Withhold a bare DSML tool-call opener cut at `finish_reason=length` in non-streamed chat replies (`chat_generation.zig`), and switch `reply_text.zig::payloadOf` to `pyLstrip` so whole-reply and SSE streaming match on Unicode whitespace (`\u00a0`, `\u3000`, `\x0b`).
- **Patch `0109`** (PR [#251](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/251), hardened): Raise CUDA index top-k `MAXEPT` from `31` (`126,976` keys) to `45` (`184,320` keys — selected odd-rounded CUDA dispatch ceiling, `92,160 B` dynamic + `3,232 B` static shared memory) and update `dsv41_pending_2.zig` launch contracts and `rows_test.zig` production boundary coverage.
- **Patch `0110`** (PR [#252](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/252), hardened): Add PTX L2 eviction hints (`evict_first` for streaming EXL3 weights, coherent `evict_last` for reused activations) across `dense3.cu`, `linear.cu`, `x3ld.cu`, `x3seg.cu`, and `cp_async.cuh`, switching `x3ld.cu::ldg_pair` to coherent `ld_evict_last32` with `"memory"` clobber for PDL safety.
- **`tools/anthropiccheck.py`** (PR [#253](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/253), hardened): Forward `Authorization: Bearer` on the raw chunked-body test request via a scheme-safe `post_chunked()` helper (`HTTPConnection`/`HTTPSConnection` via `urllib.parse.urlsplit`, IPv6- and path-safe, never downgrading HTTPS to plaintext HTTP), with unit tests in `tools/test_anthropiccheck.py`.

## 2026-12-18 (v1.4.4)

- **Vision gallery checker (`tools/vision_order.py`):** Frame each centered `224×160` solid color swatch on a neutral `#808080` gray surround with a 4 px `#282828` border (still unmarked, text-free, pure stdlib PNG) so zero-spatial-gradient flat cards no longer collapse in ViT LayerNorm; verified `22/22` live pass (`single: 6/6`, `mixed: 8/8`, `similar: 8/8`, `repeated_first: 0`).

## 2026-12-17 (v1.4.3)

### Critical & High Fixes
- **Patch `0094`** (fixes [#242](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/242), PR [#243](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/243)): Open the Engram table via `engramSource()` before checking `f.engram_rows == null` in `batch_engram.zig`, preventing a TP2 fail-fast crash when the first request after restart resumes a saved session at `N-1` tokens.
- **Patch `0095`** (PR [#236](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/236), hardened): Replace the single global `pfd_fp8_scratch` buffer with a `Kernels`-owned 8-slot per-stream `PfdFp8Scratch` table freed in `Kernels.deinit()`, fixing the `PF_TBO=1` + `PF_DENSE_FP8=1` multi-stream CUDA race and avoiding leaked device allocations on teardown.
- **Patch `0096`** (PR [#229](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/229)): Retry vision sidecar connection setup independently of the cached 250 ms `/health` probe, preventing spurious `503 vision_unavailable` responses.
- **Patch `0097`** (PR [#231](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/231)): Preserve queued SSE bursts and tool-call boundaries during pacing, and ensure keepalive test threads always join on failure.
- **Patch `0098`** (PR [#228](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/228) Part A): Publish the `prediction` capability in `core/engine_capabilities.zig`.
- **Patch `0099`** (fixes [#238](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/238), PR [#239](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/239)): Add opt-in `PREFILL_OLDEST_PCT` (`TF_DSV41_PREFILL_OLDEST_PCT`, default `0`, `0`–`100`) to reserve a grid-aligned prefill share for the oldest admitted prompt while returning unused rows to shortest-first.
- **`scripts/memguard.sh`** (fixes [#224](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/224), PR [#226](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/226)): Export `LC_ALL=C` in `run_guard()` so decimal-comma locales do not break `EPOCHREALTIME` hold timing.

### Medium & Low Fixes, Vision, Config & Diagnostics
- **Patch `0100`** (fixes [#176](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/176)): Accept DSML parameters omitting `string="true"|"false"` (parsing strictly finite JSON if valid, else string) in both whole and streaming parsers, keeping whole-block rejection on malformed syntax and hardening cross-chunk streaming rollback.
- **Patch `0101`** (fixes [#240](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/issues/240), PR [#241](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/241)): Preserve the second system message cache mark on both text and vision prompts (`tools/session_marks_check.py`).
- **Patches `0102`–`0104`** (PR [#230](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/230), PR [#234](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/234)): Update session-mark decode-budget KV tests for `decode_rows=512`, repair BF16 host fixtures and NVRTC option lifetime, and cover 69 missing 1214 SM121 CUDA launch contracts.
- **Patch `0105`** (PR [#245](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/245)): Preserve idle chat LRU eviction order when sibling chats share a hot prefix.
- **Patch `0106`** (PR [#220](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/220), hardened): Add opt-in per-effort reasoning token caps (`THINKING_BUDGET_LOW` / `THINKING_BUDGET_MEDIUM`, default `0`) selected on pre-coercion requested effort, refusing negative/overflow explicit `thinking_budget` values while preserving TensorFold's `thinking_budget: 0` inherit contract and fingerprinting enabled budgets in `witness_parts.zig`.
- **Vision & Launcher** (PRs [#181](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/181), [#194](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/194), [#201](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/201), [#206](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/206), [#211](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/211), [#225](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/225), [#232](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/232)): Pre-stop vision validation + `./start.sh vision` standalone sidecar restart with safe worker staging/quoting, consistent `PREFILL_ROWS` across AOT and serving, opt-in `VISION_WARMUP`, `VISION_MALLOC_TUNING`, and `VISION_EMBED_CACHE_MIB` (default `0`), oversized `CONTEXT`/`PARALLEL` Bash wrap guards, and updated pool/RDMA/vision startup tests.
- **Config & Tools** (PRs [#171](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/171), [#182](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/182), [#184](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/184), [#204](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/204), [#212](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/212), [#233](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/233), [#235](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1214-2x-DGX-Sparks/pull/235)): Forward and validate `POST_BOOT_GIB`, `SESSION_RESIDENT_GIB`, `LOOKUP_MAX_ROWS`, and `LOOP_GUARD=1`; remove stale `EXACT_MC`; add `tools/vision_order.py`, `tools/concurrent_check.py`, and `scripts/local.sh.c1-example`.

## 2026-12-16 (v1.4.2)

- **Content-keyed image prompt caching & image-aware prefill pieces (`0088`, `0090`–`0093`, #189, #214, fixes #190, #168, #177):**
  - `0088`: Content-keys image rows in the session store so multi-turn agent conversations with early screenshots reuse the prompt cache *past* images instead of re-prefilling from the first image.
  - `0090`–`0092`: Adds opt-in multi-mark session snapshots (`SESSION_MARKS=1`, default `0`) for system-prefix and long-prompt rewind reuse, and unifies `sched_host.lookFn` + `target.begin` through `kv.vision_pieces.Plan` so resuming cached prompts with images under `PREFILL_PIECES=1` never desyncs into `error.NotAChain`.
  - `0093`: Hardening from Codex review — accepts bounded virtual image IDs on NVMe session restore (`session_codec.zig`), bumps TP session protocol identity `5 → 6` for the new `op_sess_admit` key payload, excludes image-reading segments from batched `pieces()`/`replays()` independently of `IMAGES_MODE`, includes `images`/`image_bias` in persistent `session_identity`, clears borrowed `slot_images` on `clearMedia()`, rejects malformed sidecar hashes instead of collapsing to `0`, and preserves `0077`'s `decode_rows=512` default.
- **Smoothness benchmark (`tools/smoothness.py`, #219 + M6):** Uses `client.MODEL` default (honoring `SERVED_NAME` / `DERISKED=1`), supports `--suite all`, and reads SSE lines via `resp.readline()` so HTTP/1.1 chunked responses decode cleanly.

## 2026-12-16 (v1.4.1)

- **Multi-stream CUDA data races (`0079`, #217, fixes #216, #173, #210):** Awaits deferred mHC coefficients before `ced_stash` in `Seg.encoderEnd` (`TensorFold#9460`) and gives `0005` `PlainBlas` per-stream cuBLASLt workspaces instead of sharing one 8 MiB workspace across `b.stream` and `main`, fixing `<｜begin▁of▁sentence｜>` token-0 loops, cache poisoning, and cluster hangs under concurrent load.
- **Host program cache memory leak (`0080`, #215, fixes #187, #193):** Bounds DeepSeek-V4.1 row and decode host program caches (`Batch.program()` / `Graphed.program()`) so CUDA graph eviction no longer leaks host allocations until `memguard` kills the server after hours of serving.
- **Vision multi-image routing, video budget, EXIF & sidecar timeouts (`0074` update #188, `0081`–`0082` #175, `0087` #179, #199, fixes #195, #198):**
  - Wires `Forward.images` / `Forward.image_bias` so multi-image requests use visual MoE bias and skip text Engram (`0081`), fixes `"max_frames"` vs `"frame_budget"` mismatch (`0082`), updates stale `"20 MB"` limit text to `128 MiB` (`#188`), applies `ImageOps.exif_transpose()` before vision grid planning (`#199`), and adds bounded vision sidecar connect/IO deadlines + `/health` vision reporting (`0087`).
- **RoCE boot barrier & transport resilience (`0083` #200, `0084` #180, fixes #158):** Synchronizes ranks before boot-time RoCE collectives (`TensorFold#8461`) so skewed weight-load times don't trigger false `PoolExhausted`, and bounds full RoCE send-ring waits with `reapWait` deadlines while surfacing transport failures to the model supervisor.
- **Anthropic Messages thinking & cut tool calls (`0085` #202, `0086` #185, fixes #203):** Ports `0029-anthropic-budget-default.patch` so Anthropic `thinking: {"type": "enabled"}` without `budget_tokens` uses the server default instead of HTTP 400 (plus docs in `README.md`), and withholds incomplete unparseable tool calls cut by `max_tokens` in non-streamed chat replies (`TensorFold#8507`).
- **Launcher & script fixes (#183, #218):** Runs remote worker SSH commands under `bash -c` so workers with `zsh` as login shell work cleanly (`#183`), and rejects failed checkpoint `sha256sum` reads instead of emitting an empty-stdin fingerprint (`#218`).

## 2026-12-16 (v1.4)

- **Concurrent streaming smoothness (`zig/patches-upstream/0077`–`0078`, `tools/smoothness.py`):**
  - `0077`: Adaptive prefill chunking (`PREFILL_PIECES=1`, `PREFILL_DECODE_ROWS=512` → `TF_DSV41_PREFILL_DECODE_ROWS=512`) keeps full 2048-row prefill chunks when idle and caps prefill pieces to 512 rows while decoders are active; adds admission fairness yielding a decode round between back-to-back prompt admissions, and vision-safe per-slot `begin`/`piece`/`finish` handling.
  - `0078`: Enables `TCP_NODELAY` on HTTP server sockets, cancels engine work immediately on client disconnect during prefill/hidden generation, and adds a bounded per-stream adaptive SSE pacer (`SSE_PACE=1` → `TF_SSE_PACE=1`, EMA-paced with `<=35 ms` max hold, immediate flush on first token / tool-call start / completion, fast drain on copy/spec bursts).
  - Verified live on 2× DGX Spark via `tools/smoothness.py`: interrupted `C=2` max freeze `13.88 s → 641 ms` (`21.7×` lower), interrupted `C=3` max freeze `6.38 s → 487 ms` (`13.1×` lower, `0` stalls `>500 ms`), steady `C=2` P50 `58.7 → 18.0 ms` (`-69%`) / P99 `121.2 → 50.3 ms` (`-59%`), steady `C=4` P50 `63.1 → 24.2 ms` (`-62%`), tool-call streaming P99 `105.3 → 43.7 ms` (`0` gaps `>100 ms`).
- **Optional `spark-attic` GB10 display-carveout support (`SPARK_ATTIC=auto|1|0`):**
  - Auto-detects [`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic) (`atticd`) per rank in `start.sh` and wires TensorFold's native `TF_CUDA_CARVEOUT` daemon source to offload KV pool family tensors into unused GB10 display memory (~2 GiB/Spark on headless nodes; measured `+2.20 GiB` free RAM on a `2,044 MiB` node).
  - Completely transparent when `spark-attic` is not installed (or when a display is active): silently falls back per rank to ordinary device memory with zero extra mounts or env vars.

## 2026-12-15 (v1214)

- Add `DERISKED=0|1` flag (default `0`) in `scripts/config.sh`, `scripts/prepare.sh`, `scripts/local.sh.example`, and `README.md`: setting `DERISKED=1` selects [`Mia-AiLab/DeepSeek-V4.1-Flash-1214-DERISKED-EXL3-v3-2.9bpw`](https://huggingface.co/Mia-AiLab/DeepSeek-V4.1-Flash-1214-DERISKED-EXL3-v3-2.9bpw) (`MODEL_DIR=~/models/hf/DeepSeek-V4.1-Flash-1214-DERISKED-EXL3-v3-2.9bpw`, `SERVED_NAME=DeepSeek-V4.1-Flash-1214-DERISKED`), isolates per-model caches (`prepared`, `assets`, `sessions`, `cache`), guards against accidentally reusing the stock `MODEL_DIR`, and reuses the packed 1214 Engram shards.
- Lower default shared FP8 MLA KV pool (`POOL_TOKENS`) from `2,097,152` (2.0M, `3.50 GiB/rank`) to `1,572,864` (1.5M, `2.62 GiB/rank`) in `scripts/config.sh`, `scripts/local.sh.example`, and `README.md`, freeing `~0.88 GiB/rank` of head/worker RAM headroom under multi-stream + vision workloads while retaining native 1M per-stream context (`CONTEXT=1048576`).
- `zig/patches-upstream/0075` (fixes #163 — `Error: SharedFeedbackLost` under concurrent decoding):
  - `dsv41` attaches its own DSpark row policy (`e.trim = x.policy.rows()`), which causes `windows.allocate()` to return early via `trimmed()` and skip `shared_reprobe.keep()`. Previously, `shared_reprobe.apply()` still ran on concurrent rounds, stranding `t.rows != null` (`inflight = true`) forever until `t.idle > cap + cap * peers` (385 rounds at `C=2`) aborted all streams in the round with `SharedFeedbackLost`.
  - Adding `if (e.trim != null) return;` in `shared_reprobe.apply()` (matching `shared_price.zig` and `lone_copy.zig`) eliminates the bug cleanly.
- `zig/patches-upstream/0076` (fixes #169 — prompt cache skipped for requests with images):
  - Patch `0074` disabled session lookup and snapshot whenever `imgs.len > 0`, forcing full re-prefill from token 0 on every turn after an image entered a conversation.
  - Now resumes and saves the pure-text prefix strictly before the first image (`text_end`), preserving exact prefix reuse without ever caching image pseudo-IDs.
- Script, config, and tooling fixes (#160, #161, #162, #164, #166, #167, #172):
  - Auto-disable `DRAFT_CHAIN` / `DRAFT_CHAIN_CUDA` when `PARALLEL=1` so single-slot launches don't fail AOT with `ChainWithoutSlotDrafts` (#162); forward optional `GRAPH_FLOOR_GIB` / `GRAPHS_MAX` in `scripts/config.sh` (#158).
  - Add configurable `VISION_WAIT` (default `300s`), allow `max` in `REASONING_EFFORT`, and replace remaining hardcoded `DeepSeek-V4.1-Flash-1017` strings with `SERVED_NAME` / `DeepSeek-V4.1-Flash-1214` (#166).
  - Support `API_KEY` / `API_KEY_FILE` in `tools/validate.py` via `client.open_url` (#160).
  - Print exact `hf download` instructions when `MODEL_DIR` is missing in `scripts/prepare.sh` and add EXL3 download + troubleshooting docs to `README.md` (#161, #167).
  - Add boot-safe `systemd/supervise.sh` wrapper for `systemd/dsv41-tensorfold.service` (#172).
- Enable multi-slot prefix KV caching (`SESSION_SLOTS=1` → `TF_DSV41_SESSION_SLOTS=1` in `scripts/config.sh`, #162, #164):
  - Previously, `scripts/config.sh` set `TF_DSV41_SESSIONS=1` and mounted `/sessions`, but with the default `PARALLEL=4`,
    TensorFold automatically disabled sessions (`sessions: off with 4 live slots`) unless `TF_DSV41_SESSION_SLOTS=1` was also
    passed — causing every multi-turn request to re-prefill from scratch (`cached=0`).
  - Forwarding `SESSION_SLOTS` (default `1`) activates prefix caching across all live slots (~0.1 GiB boot delta).
    Verified on 2× DGX Spark (`PARALLEL=4`, `DRAFTS=1`, `VISION=1`): `tools/prompt_reuse.py 40000 --require-counter` PASS
    (`0%` → `99%` cached, `11.6 s` → `0.6–0.7 s`), ~94K-token multi-turn `33.54 s` → `0.48 s` (`100%` cached), interleaved
    7-image vision + 4-slot concurrent text/vision clean, `toolcheck.py` PASS, `needle.py` (194,871 tok) PASS.
- Vision sidecar memory & cluster balance (`tools/vision/vision_encoder.py`, `scripts/config.sh`, `start.sh`, `stop.sh`):
  - Release PyTorch CUDA activation cache in `vision_encoder.py`: `handle()` now deletes per-image intermediate tensors (`patches`, `types`, `span`) and runs `gc.collect()` + `torch.cuda.empty_cache()` in a `finally:` block after every request while keeping ViT/aligner weights preloaded and warm, preventing permanent ~1.4 GiB unified-memory growth after multi-image batches.
  - Added optional `VISION_ON_WORKER=1` (default `0`): runs `dsv41-vision` on the worker Spark over CX7 (auto-binding to `LINK_WORKER_ADDR[1]` / `FABRIC_PEER`, or explicit `VISION_ADDR`) to balance head vs worker memory when the head carries extra host services. `stop.sh` now stops and removes `dsv41-vision` on both head and workers so no orphan container is left behind.
  - Lowered default `MEMGUARD_GIB` from `2.5` to `2.0` (aligned with `FLOOR_HARD_GIB=2.0`, `FLOOR_GIB=3.5`, `SERVE_DIP_GIB=2.0`) to prevent false `memguard` kills during normal serving dips on 121 GiB Sparks.
- `zig/patches-upstream/0074` + `tools/vision/` (`VISION=1`, `VISION_MAX_IMAGES=50`, `VISION_MAX_ROWS=40000`, `POOL_TOKENS=2097152`):
  adds full vision (up to **50 images/request**) and **video (`video_url`)** support to CUDA `dsv41-serve`. Four zero-spill CUDA
  kernels (`dsv41_vision_fill`, `dsv41_image_keep`, `dsv41_image_split`, `dsv41_image_merge`) wire TensorFold's `forward_hooks.Vision`
  (Engram keep + `bias_vl` MoE routing + rank-0 embedding injection), bridged to a rank-0 GPU sidecar (`dsv41-vision`, DeepSeek's
  reference `vision.py` + `image_processor.py` + PyAV `video_frames.py`). Verified single-image OCR (`0.45s`), 50-image batch
  (`7.62s`, 9,778 tok), 51-image HTTP 400 refusal, MP4 `video_url` (`1.98s`), and post-vision text with `5.4 GiB` free on both Sparks.
  Default `SERVED_NAME` updated to `DeepSeek-V4.1-Flash-1214`.
- `zig/patches-upstream/0070` (`MARKOV_FP8=1`, default on): rank-local FP8 E4M3+UE8M0 `dspark.markov.w2` packing and scoring
  (`dsv41_ds_markov_pack_fp8`, `dsv41_ds_markov_scores_full_fp8`, 0 register spills on `sm_121a`, `+15.8 MiB/rank`). Halves `W2`
  read traffic (`33.1 → 16.56 MB/rank`), cutting calibrated draft latency (`W3 S=1: 4.08 → 3.55 ms`, `W5 S=1: 4.29 → 3.95 ms`).
- `zig/patches-upstream/0071` & `0072` (`COPY_DRAFTER=1`, `COPY_FIRST=1`, `PREDICTION=1`, `PREDICTION_MAX=65536`, default on):
  wires `copy_first` to skip the DSpark pass on priced copy hits and adds OpenAI `"prediction"` field support (string or text-part
  array, 4 MiB / 65,536-token cap, sentinel-separated before prompt). Verified `95.0 → 196.4 tok/s` (`2.07×`, 0 diffs) on exact
  external predictions and 0 diffs across multi-part, partial, wrong, and malformed predictions.
- `zig/patches-upstream/0073` (always on): DeepSeek-V4.1-Flash-1214 `tokenize_prompt` control-token boundaries — keeps the 8
  grounding markers (`<｜ref｜>`, `<｜box｜>`, `<｜point｜>`, `<｜polygon｜>` and closing tags) unmasked in assistant content,
  reasoning, and tool parameter keys/values while keeping all user/system/tool control-token spellings masked as ordinary BPE text.
  Verified exact token-count parity (`85 / 85 / 30 / 29`) against `DeepSeek-V4.1-Flash-1214/encoding/encoding.py` on both
  `/v1/chat/completions` and `/v1/messages/count_tokens`, plus `anthropiccheck.py` passing.

## v1017 (Archive)

- `start.sh` warns when `GRAPHS=1` and the pool (`POOL`, else `CONTEXT`) is not a multiple of 4096. A round's context
  bucket is capped at the pool (`round.zig` `bucketFor`), and an off-grid cap gives the indexer an `_index_score` tile
  count the kit has no captured variant for: at `CONTEXT=400000` a prompt past 262,144 positions failed with
  `MissingTritonVariant` and later requests with `CudaFailed (901)` (issues #65, #63; 524,288 and 1,048,576 did not).
  The engine side (ending a failed capture on the side stream too) is still open in #65. Test in
  `scripts/test_scripts.py`. Reported by **Cristiano Revil ([cristianorevil](https://github.com/cristianorevil))** and
  **XueYun ([xueyuenet](https://github.com/xueyuenet))**, with the window data from **ldenaeyer**.
- `zig/patches/0059-lane-thread-binds-context.patch` (always on): the lane host's thread makes its CUDA context
  current as it starts. With the spill tier on, the first request after a start that resumed a state from disk
  reached the tier's restore (through the prompt cache, whose calls are not wrapped) before any backend call had bound
  the context on that thread: the restore failed with `CUDA_ERROR_INVALID_CONTEXT` and the request prefilled from 0.
  Host test: `lane_host_tier_test.zig` (fails without the change). Not yet run on a pair. Reported with the
  diagnosis by **Phan Quý Nguyên ([NguyenPhan2810](https://github.com/NguyenPhan2810))**, issue #102.
- `zig/patches/0058-responses-include-encrypted.patch` (always on): `/v1/responses` accepts and ignores
  `include: ["reasoning.encrypted_content"]`, which Pi and other Responses-API clients send with every reasoning
  request; before, each such request was refused with a 400. Other `include` values are still refused. Test:
  `zig/src/server/responses_include_test.zig` (fails without the change). Reported by **Unitea
  ([unitea1992](https://github.com/unitea1992))**, issue #99.
- `zig/patches/0057-drop-reasoning-history.patch` (`DROP_REASONING_HISTORY=1`, off by default): rank 0's
  `--drop-reasoning-history` removes `reasoning_content` from every assistant turn before the chat template renders, for
  clients that replay each turn's reasoning in a tool loop (long agent runs drifted into flat, then repeating reasoning:
  3 of 6 replayed replies looped without it, 0 of 6 with it). With it on, each turn re-prefills the previous reply.
  `start.sh` accepts only `0`/`1`. Sent as `0049`; renumbered (0049-0051 are Lukasz Raczylo's). By **marknx
  ([marknx](https://github.com/marknx))**, [pull request #116](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/116).
- `start.sh`'s Engram pre-flight (`port_engram_check`, issue #61) lists a folder the way the engine's rank fingerprint
  now does: every entry but a directory, dotfiles included, its size read through symlinks (rebased `0016`,
  `rank_identity.zig`'s `listing()` stats through links since the move to `fbbc971`). It still skipped symlinks, so with
  `SPILL_GIB` on and `HEAD_ENGRAM_DIR` empty it refused a start the engine accepts: rank 0's HF snapshot listed nothing
  against the worker's copied files. `HEAD_ENGRAM_DIR` is now optional (local Engram reads); folders that really differ
  are still refused before anything is stopped. `scripts/port_test.sh` covers a symlinked snapshot, a directory in it and
  a dotfile. Reported by **Kyungtaek Lee ([lastingchild](https://github.com/lastingchild))**.
- `zig/patches/0040-restore-room.patch` (on with `SPILL_GIB` or `KV_SHARD=1`, no switch): a disk restore or a memory
  resume that the KV pool has no room for while other streams run now gets its room the way a prompt pass does, instead
  of the prompt running from 0. A restore refused with `ContextFull` goes back to the queue's front and asks again, for
  `TF_SPILL_LOAD_WAIT_MS` (30 s) at most, then takes what memory holds as before; `/metrics` counts
  `prompt_cache_restores_room_waits` and `prompt_cache_restores_room_wait_expired`. With `KV_SHARD=1` a restore whose
  part no eviction frees moves one live stream to the other part first, and, with carries on (the default), a hit its
  part cannot keep resumes in place (the kept states over its tail give their room, one live stream moves, or it waits
  up to 10 s) instead of being dropped. While it waits, the request holds the queue as a waiting prompt pass does.
  Before it, one conversation of about 600K tokens ran from 0 fourteen times in 36 hours on a pair (4 restores, 10
  hits). Host tests in `lane_host_robust_test.zig` (each also with the prompt pass in pieces and cut-ins),
  `kv_lanes.zig` and `parts.zig` ("11 room", three mutants). By **[nuk3s](https://github.com/nuk3s)**.
- `zig/patches/0041-service-between-pieces.patch` (always on): with the spill tier on (`SPILL_GIB`) and `TF_FILL_CHUNKS`
  set, the run loop asked for the service of parked work (restores, staged writes, deferred retries) on every loop while
  a prompt pass waited for its next piece, and the service fence (`0020`) refused it each time: `tensorfold:service_refused`
  went up, the log called it "an engine bug" once, a debug build panicked, and parked work moved only inside a piece. The
  run loop now services it between two pieces, as `Stream.between` does inside one. Nothing changes without
  `TF_FILL_CHUNKS`, with `SPILL_GIB=0` or with `KV_SHARD=1`. A host test that panics without the fix.
  By **[nuk3s](https://github.com/nuk3s)**.
- `zig/patches/0047-replayed-reasoning.patch` (always on): an assistant message's `reasoning` field reaches the chat
  template as its `reasoning_content`, as vLLM's `chat_utils` reads it. The engine read only `reasoning_content`, and
  LiteLLM's `hosted_vllm` provider (1.103.4) removes that field from assistant messages and keeps `reasoning`, so a
  client behind it lost all of its replayed thinking and every history turn rendered as `<think></think>` and the
  answer. In one 22-turn tool session that grows from 0.6K to 171K tokens (temperature 0, on a pair), the next reply
  thought at 22 of 22 points with the reasoning in history and at 6 of 22 without it (0 of 9 above 100K). A client's own
  `reasoning_content` wins; a request without an assistant `reasoning` field renders byte for byte as before. Two host
  tests in `messages.zig` fail without the change. By **[nuk3s](https://github.com/nuk3s)**.
- `zig/patches/0048-stream-tool-calls.patch` (always on): DeepSeek-V4.1's DSML tool calls stream as they decode. The
  engine sent each call whole when the reply ended, so a client saw nothing while the model wrote it: on a pair, a Write
  call's 869 characters of arguments came through LiteLLM's `/v1/messages` as one `input_json_delta` after 4.1 s without
  an event. Now a call's header goes out when its invoke name is whole, string values go out as JSON-escaped pieces while
  they decode, and other values when their parameter closes. The pieces join to the parsed arguments byte for byte, and
  the finish checks what went out against the parse and sends nothing twice. On a pair with the patch, a Write call with
  1,014 characters of arguments streamed as 47 argument deltas on the chat route and 48 `input_json_delta` on
  `/v1/messages` (1 and 1 on the image before it), and as 46 through LiteLLM's `/v1/messages`. Requests without tools,
  whole replies and `parallel_tool_calls: false` are unchanged. Route tests with real DeepSeek-V4.1 token sequences (10 of
  14 fail without the patch), a golden stream and a fuzz test of 14,000 replies. By **[nuk3s](https://github.com/nuk3s)**.
- `zig/patches/0051-prompt-rows.patch` (`TF_DS_PROMPT_WINDOW_ROWS`, `TF_DS_PROMPT_GEMM_ROWS`; unset: the engine unchanged): two switches choose the kernels a short prompt chunk takes. On a GB10 pair `TF_DS_PROMPT_WINDOW_ROWS=128` took about 40 ms off the first token of prompts of 64 to 127 tokens (greedy replies unchanged, the author's engine line). By **Lukasz Raczylo ([lukaszraczylo](https://github.com/lukaszraczylo))**, [pull request #106](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/106).
- `zig/patches/0050-draft-calibration.patch` (`TF_DS_T25_DRAFT_CAL=w`, off unless set): each stream calibrates its draft survival by the acceptance its verifies realise, so a stream whose text accepts fewer drafts than the prior expects is granted fewer, and one that accepts more is granted more. On a GB10 pair with `w=0.05`, greedy prose went from 79.7 to 85.4 tok/s and code stayed at 115.9 (the author's engine line, same hardware and model), and replies were unchanged. `TF_DS_T25_CAL_LOG=n` prints every n-th calibrated verify. By **Lukasz Raczylo ([lukaszraczylo](https://github.com/lukaszraczylo))**, [pull request #105](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/105).
- `zig/patches/0049-first-draft-depth.patch` (always on): a stream's first drafts after its prompt take the head's depth, as every later round does. The learned-cost rule priced them from the load-time table before any round was measured, so the first request after boot drafted 3 where the same request warm drafted 5, and its greedy reply could differ from the warm reply. On a GB10 pair the first greedy reply after boot matched the warm one for all 8 prompts of a fixed set at six consecutive builds after the fix, and for 7 of 8 before it. By **Lukasz Raczylo ([lukaszraczylo](https://github.com/lukaszraczylo))**, [pull request #104](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/104).
- `zig/patches/0056-server-picture-prepare-scratch.patch` (always on): `spans()` (`zig/src/server/prompt.zig`) prepared every picture
  of a request in the request's arena, whose frees reclaim almost nothing, so a 1024x650 screenshot kept ~16 MiB until the request ended,
  for every picture on every turn (the cached prefix's pictures are prepared again for their digests). A scratch arena on the
  server's allocator now holds one picture's preparation at a time and only the payload is copied out; a refusal's message is
  copied out first. On a pair, a cold request with 30 screenshots took the head's `MemAvailable` 0.23 GiB under its level
  just before, against 0.71 GiB without the patch (~16 MiB a picture).
  By **marknx ([marknx](https://github.com/marknx))**, [pull request #112](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/112).
- `zig/patches/0046-server-get-delete-body-discard.patch` (always on): a `GET` or `DELETE` that carries a request body has
  it read and dropped before its route. The dispatch read no body on either method, so the bytes stayed in the socket and
  the next request on that connection was parsed from them: on the image before this patch, a `GET /models` after a
  body-carrying one answered `501 Unsupported method ('probe=0044&scanner=1GET')`. By **Christopher A. Williamson
  ([cawilliamson](https://github.com/cawilliamson))**, [pull request #37](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1017-4x-DGX-Sparks-TensorFold/pull/37)
  of the 4-Spark recipe, where it is `0044`; carried as sent. `tools/claims/0046-server-get-delete-body-discard.sh`, written
  by **Hector Isaza ([hecisaza](https://github.com/hecisaza))** with the verify step of
  [inference-agent-kit](https://github.com/hecisaza/inference-agent-kit), checks it on a running server: on a pair it exits 1 on
  the image before the patch and 0 on `exl3-tp2-9d0f4a04af7f`, whose replies to `tools/exact.py`'s 39 prompts are identical
  (measurements (`docs/measurements.md`, upstream Mia archive)).
- `zig/patches/0042-kv-shard-pieces.patch` (no switch of its own): with `KV_SHARD=1` a prompt pass runs in pieces, so
  `TF_FILL_CHUNKS`, `TF_FILL_CUT_IN` and the rest work with KV sharding. Before, `Lanes.prefillPart` ran every sharded
  pass whole: a short request waited for a cold long prompt (25.7 s for one sent 8 s into a 70K-token prompt; 0.37-0.5 s
  with `0042` and `TF_FILL_CHUNKS=1 TF_FILL_CUT_IN=8192`, the long reply's tokens unchanged), and
  `TF_FILL_CHUNKS` still turned `0005`'s interleave off. A pass keeps its extent and part between its pieces; its
  borrowed twins are pinned only while a chunk runs, so a placement between two pieces may give them back (the pass
  then fetches). A pass a short prompt cut into binds its twins again as it resumes, on rank 0 and on the follower at
  the `fill_resume` frame: before, the planner's fill stayed the cut-in's, and the cut-in's first decode round would
  have re-made the view at the cut-in's extent on the paused pass's slot. Without `TF_FILL_*` nothing changes. By
  **Robert Wojciechowski ([wojo](https://github.com/wojo) on GitHub, [@rwojo](https://x.com/rwojo) on X)**.
- `zig/patches/0043-picture-resume-skip.patch` (always on, issue #90): a prompt pass that resumes a kept state no longer runs
  the vision tower for, or sends rank 1 the rows of, the pictures wholly before the kept state's end. Since the pin
  moved to `fbbc971`, every turn of a conversation that carries pictures re-ran the tower on all of them and sent all
  their rows across, ~5.5 s per request on a pair regardless of the prompt's length, although those rows are never read
  (embedding, image routing and the Engram mask only touch the spans that overlap the chunk being computed). `0021`
  skipped them on the `629c524` pin (`pictureNeedsRows`); the rebase onto `fbbc971` kept the helper and its test but
  lost the call in `fillOpen`, which this restores. Pictures that straddle the resume point, and passes that do not
  resume, are handled as before.
  By **Dick Lai ([laidick](https://github.com/laidick))**, [pull request #93](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/93).
- `zig/patches/0045-cut-in-tail.patch` (with `TF_FILL_CUT_IN`): a queued prompt cuts in between another pass's pieces when the tokens
  it computes past the kept state it resumes fit `TF_FILL_CUT_IN`, not its whole length; a turn of a 300K-token conversation with 1.5K
  new tokens now cuts in. A prompt with pictures cuts in when every picture is inside that kept state (no tower run, no rows: the
  `pictureNeedsRows` test). Unchanged: one cut-in at a time, none into a pass with pictures, and a prompt that needs picture rows waits.
  The bound stays hard: if the kept state is gone when the pass opens (stale, or no room to move it), dsv41's `fillOpen` refuses the
  cut-in (`error.FillBusy`) before anything changes, and it waits for the pass in pieces as a long prompt does (it used to be dropped).
  By **Dick Lai ([laidick](https://github.com/laidick))**, [pull request #95](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/95).
- README: the front page keeps the performance tables, requirements, quick start and the main settings (246 lines, was 595); the rest moved,
  unchanged except where it was out of date, to `docs/`: `requirements.md`, `how-it-works.md`, `configuration.md`, `memory-and-safety.md`,
  `spill-and-kv-sharding.md`, `abliterated.md` and `measurements.md` (which now records the 29 October 2026 checks on the current image).
- `zig/patches/0035-engram-lead-failure-paths.patch` (always on): Engram prompt reads fail safely with
  `TF_DS_ENGRAM_LEAD` and without it. A read that fails on one rank only (a disk or memory fault) left that rank out of
  the layer's collective while the other waited in it; it now ends the pair (`EngramRankFault`, status 75 for the
  supervisor to restart both ranks). A table shorter than the hasher's row range is refused at start, the follower
  joins its Engram readers on every exit, an AIO allocation failure records no batch, and `Model.open`, `Pool.init` and
  `Tables.open` release what they made on failure. A read failure on both ranks now restarts the pair too, instead of
  failing one request. By **Hector Isaza ([hecisaza](https://github.com/hecisaza))**.
- The engine pin moves to `fbbc971` (BertholomusAI's `deepseek-v41-zig` tip of 2026-10-23, was `629c524`), with the
  series rebased onto it: `0002` and `0006` are gone (the engine's `TF_DS_ENGRAM_LEAD` and `3de79d8` do their jobs),
  twelve patches are adapted to the engine's prompt pass in pieces (`TF_FILL_CHUNKS`, `TF_FILL_CUT_IN`; `start.sh` passes
  `TF_FILL_*`), and `0034` holds two follow-ups. Details in `zig/patches/README.md`. By **eleata**.
  Three behaviour changes come with the pin even with every switch off: a DSML call to a tool the request did not
  offer is now returned as a `tool_calls` entry under the model's own name (`tool_parse.zig`, as #67 asks), so a client
  that runs call names without checking them against its own tool list should check them; the prompt cache's `tail`
  rule passes over a kept state within the window's rows of the prompt's end (`prompt_cache.zig` `find`); and prompts
  with pictures keep and resume states by default, keyed by the pictures' SHA-256 digests (`TF_DS_IMAGE_CACHE=0` turns
  it off). Also from the engine: a malformed `TF_FILL_*` value is ignored silently (the pass then runs whole), and
  `TF_DS_SOLO_OVERHEAD` / `TF_DS_NO_COPIES` count as on for any set value other than `0`, an empty one included.
- `zig/patches/0038-aligned-index-views.patch` (always on): the prompt pass's indexer scores rows in blocks, and a block
  size that was not a multiple of 16 (137,612 compressed keys gave 121-row blocks) put a later block's views off the
  16-byte boundary the kit's kernels were captured for: no matching variant, `MissingTritonVariant`. Blocks are now a
  multiple of 16 rows (a row's scores are its own: no bits change), and a replay cut with an odd first row copies the
  positions to an aligned buffer. From the 4x recipe's `0005` and `0007` (Mia's AI Lab), carried onto the `fbbc971` pin;
  a host test for the block size. It may be related to #65 and #36, but that is not shown.
- `zig/patches/0037-rendezvous-ports-early.patch` (on): rank 0 opens its follower's port before its weights load and takes
  the connection afterwards. It used to listen only after its own weights had loaded, while the worker retried its
  connect for a fixed 300 s, so a worker that finished loading more than 300 s before the head (the head reading its
  weights cold, say) exited with `ConnectFailed`; now it waits in the port's backlog. `TF_DS_CONNECT_S` (default 300)
  sets that retry window on both ranks; `start.sh` refuses a value that is not 1 to 86400. Host tests: a peer that
  connects before the accept (also through `Fan`) is linked once rank 0 takes its port, and the setting's parsing; a
  `scripts/port_test.sh` check that it reaches both ranks. After the 4x recipe's `0035` (Mia's AI Lab), which found it
  there (its issue #3, diagnosed by shanedertrain).
- `zig/patches/0036-metrics-cached-prompt-tokens.patch` (always on, issue #58): `/metrics` publishes
  `prompt_tokens_cached_total`, the prompt tokens of finished requests restored from kept prompt states (they are in
  `prompt_tokens_total` too), repeated under vLLM's `prefix_cache_hits_total` / `prefix_cache_queries_total`; `/health`
  carries `prompt_tokens_total`, `cached_tokens_total` (the name sparkDash reads) and `generation_tokens_total`, read
  together with the `/metrics` counters so a scraper never subtracts a cached count from another moment's prompt count;
  `/v1/models` names `max_model_len` (the context window; sparkDash's Context tile reads it). Computed prompt tokens
  are `prompt_tokens_total - cached_tokens_total`. Counters are left out for an engine that keeps no prompt states. The
  counter and its vLLM names are by **manuel1618 ([manuel1618](https://github.com/manuel1618))**
  ([pull request #8](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1017-4x-DGX-Sparks-TensorFold/pull/8) of the 4x recipe, a backport of the TensorFold commit `ce0d9053` by juliankang4), adapted here with
  `/health` and `/v1/models` added; host tests in `zig/src/server/status_totals_test.zig` and `metrics.zig`.
- `./stop.sh` exits 1 when a rank could not be stopped or a Spark's containers could not be listed (ssh or `docker ps`
  failed), and says which Spark it left alone. Before, such a Spark counted as having no container, stop.sh exited 0,
  and `./start.sh restart` went on to launch a rank while the old one might still hold the GPU's memory. The prepared
  marker (`scripts/config.sh`, `prepared_state`) now covers the chat template's sha256, `HF_CACHE`, `NFS_PATH`,
  `NFS_VOLUME` and each `NFS_SERVER`, quotes every field, is swapped in whole, and a state that cannot be computed
  (the template cannot be hashed) stops `start.sh` instead of comparing equal to a missing marker, which read as "ready".
  The marker's text changes: the next `./start.sh` on a running pair asks for one `./start.sh restart`. By **[SvangenStudios](https://github.com/SvangenStudios)**
  ([pull request #4](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1017-4x-DGX-Sparks-TensorFold/pull/4) of the 4x recipe), adapted to two ranks; offline tests `scripts/test_scripts.py`
  (fake `ssh` and `docker`, no Spark): 22 of 26 fail on the previous scripts.
- `tools/validate.py` passes a check only on a real completion: an HTTP error, an `error` object, a reply that is not
  the assistant's, a tool call without an id, a function name or JSON-object arguments, and a short, empty or non-list
  `--compare` reference now fail with a message instead of passing or crashing, and an option without a value stops with
  one. By **[SvangenStudios](https://github.com/SvangenStudios)** ([pull request #5](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1017-4x-DGX-Sparks-TensorFold/pull/5) of the 4x recipe, without its `TF_DEBUG_PROMPT_FILE` option);
  offline tests `tools/test_validate.py` (a mock server, 28 tests; 31 checks fail on the previous script).
- `zig/patches/0030-anthropic-context-management-lenient.patch` (always on): the Anthropic frontend accepts any
  `clear_thinking_<date>` edit in `context_management` with any `keep`. It accepted only `clear_thinking_20251015` with
  `keep: "all"`, so a client that clears earlier thinking when the user sends a message mid-conversation (the original
  `clear_thinking_20250929` with `keep: "none"`, which the cloud API takes) got a non-retryable 400. Other edit types are
  still refused. By **Maciej Kowalik ([koniaik](https://github.com/koniaik))**, [pull request #71](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/71); a host test in `late_system_test.zig`.
- `zig/patches/0031-anthropic-system-anywhere.patch` (always on): a `system` turn inside `messages` is accepted anywhere,
  as on the cloud API. It had to follow a user or system turn and precede an assistant turn or the end, so a client that
  injects a reminder before the newest user turn got a 400; turn-scoped `clear_at` and per-message `output_config` are
  still refused. By **Maciej Kowalik ([koniaik](https://github.com/koniaik))**, [pull request #72](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/72); the placement assertion in `late_system_test.zig` now
  expects the new behaviour.
- `zig/patches/0032-stream-keepalive-ping.patch` (always on): while a streaming reply waits for the engine and nothing has
  been sent for 25 s, it sends a keep-alive (`event: ping` on Messages, a `: ping` comment on the OpenAI frontends), so a
  proxy that closes an idle stream at about 126 s no longer cuts a long cold prefill. Replies are unchanged; a warm
  prompt sends no ping. By **Maciej Kowalik ([koniaik](https://github.com/koniaik))**, [pull request #76](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/76), measured on a pair behind such a proxy.
- `zig/patches/0033-graph-cap.patch` (on, `GRAPH_CAP=128`): the CUDA graph cache keeps at most `GRAPH_CAP` captured
  stretches a rank and destroys the least recently replayed one past it (issue #69). Before, every graph stayed until
  the process ended, so both ranks' device and host memory grew for days with growing conversations until memguard
  killed rank 0. Replies are unchanged (`tools/exact.py` 31/31 with an eviction almost every stretch) and decode at the
  default equals uncapped graphs; `GRAPH_CAP=0` keeps the old behavior. `scripts/port_test.sh` checks that both ranks
  get the setting. By **E-Zou Shen ([ezoushen](https://github.com/ezoushen))**, [pull request #70](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/70);
  renumbered 0031 to 0033.
- `start.sh` compares the two ranks' Engram folders before anything is stopped when the spill tier is on
  (`port_engram_check`, `scripts/port.sh`). The engine's rank fingerprint covers the folder's regular files by name and
  size (`zig/patches/0016`, `fingerprint.zig`'s `listing()`), and a Hugging Face snapshot holds symlinks into `blobs/`:
  with the default empty `HEAD_ENGRAM_DIR` rank 0 listed nothing against the worker's four files, so the pair refused
  to load with `FingerprintMismatch` in `engram` — after the running server had already been stopped (issue #61). The
  check refuses before the stop, naming both listings and the fix (`HEAD_ENGRAM_DIR` on a local folder holding the same
  files, hardlinked: no extra disk, and rank 0 then reads Engram locally); it stays silent while a folder is not there
  yet, warns when the worker cannot be reached, and does nothing with the tier off (KV sharding alone marks `engram`
  `shard-only`, `0018`). `scripts/port_test.sh` covers the listing, the refusal and its message, both silent paths and
  the warning. By **Qingchen Yu ([markyu0401](https://github.com/markyu0401))**,
  [pull request #64](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/64).
- `ABLIT=1` on a read-only Hugging Face blob cache: `prepare.sh` gives the overlay's work folder its own writable copy of
  the checkpoint index (the shards stay hard links), so the graft no longer fails with `PermissionError` when it rewrites
  the index (issue #42, reported by unitea1992). By **Robert Wojciechowski ([wojo](https://github.com/wojo) on GitHub,
  [@rwojo](https://x.com/rwojo) on X)**, [pull request #45](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/45);
  regression test `scripts/test_ablit_index_writable.sh`.
- Each rank's container log rotates (`LOG_MAX_SIZE`, default `100m`, and `LOG_MAX_FILE`, 3; `LOG_MAX_SIZE=` leaves the
  docker daemon's settings): the engine writes an access line for every response, so a 1 s monitoring poll grew rank 0's
  log by ~265k lines a day for as long as it ran (issue #49, reported by eleata). Checked by the `start.sh` dry-run
  golden test (`scripts/port_test.sh`).
- README: what one stream reserves out of the pool at admission (`prompt + max_tokens + ROUND_ROWS + 2`, aligned to
  2,048), with a measurement of four concurrent 500,601-token prompts in a 2,097,152-position pool. By **Maciej Kowalik
  ([koniaik](https://github.com/koniaik))**, [pull request #56](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/56).
- `zig/patches/0029-anthropic-budget-default.patch` (always on): the Anthropic frontend accepts `thinking: {"type":
  "enabled"}` without `budget_tokens`; such a request gets the server's `--thinking-budget` default, as an OpenAI-format
  request without `thinking_budget` already does (stock refused it: `thinking.budget_tokens must be positive and less than
  max_tokens`). A `budget_tokens` that is sent is checked and passed on as before (zero, negative, not an integer or not
  below `max_tokens` is still refused). By **Maciej Kowalik ([koniaik](https://github.com/koniaik))**, [pull request #53](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/53) (sent as `0014`; the refusal of a `budget_tokens` that is sent but invalid kept when ported).
- `zig/patches/0028-plain-request-text.patch` (always on): a request's own text never becomes a control token (issue #21).
  The server renders the chat template to text and encodes it with the added vocabulary, so a control token's spelling
  in request text came back as the token: a tool result holding `<｜User｜>`, a DSML call or `</think>` gave the model a
  role marker, a call or the end of its thinking. Every string of the request's messages and tools now gets the
  tokenizer's plain mark inside each such spelling before rendering (`Tokenizer.maskAdded`, `messages.maskControls`), and
  the encoder drops the mark before the pre-tokenizer. Measured through `/tokenize` on a pair: four prompts whose tool
  result spells role markers, think tags, a DSML call or the sequence tokens held 30-34 control ids before, 28 after
  (the template's own); three clean conversations (plain, Unicode, JSON) give identical ids; reply ids unchanged
  (greedy, seeded temperature 1, thinking, a tool call, a 10K-token prompt); `tools/validate.py` passes (video aside).
  The output side (`reply_text.splitThinking` reads `</think>` from text) is not changed. The Anthropic `count_tokens` route masks the same way (added when ported). By **[Coinupbtc](https://github.com/Coinupbtc)**, [pull request #43](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/43) (sent as `0013`).
- `zig/patches/0027-tool-call-prose.patch` (always on): the text a reply writes before its tool calls is the reply's
  content, without the two newlines that start the calls, as the checkpoint's reference parser reads it
  (`encoding/encoding.py`, `parse_message_from_completion_text`: the calls start at `\n\n<｜DSML｜ calls`; `render_message`
  writes `content + "\n\n" + calls` back). A reply without streaming used to return `"content": null` whenever it made
  calls, so the client never saw the text (in one case a 3,671-character plan) and sent the turn back without it. A
  streamed reply sent the two newlines as content, so a client that keeps the content as it arrived sent back
  `text\n\n\n\n<｜DSML｜ calls>`. Measured on a pair: three long tool-calling replies (thinking high, 780-4,757 characters of
  reasoning, 2,369-3,645 of text) sent back as they streamed now give the next prompt exactly the generated tokens (3 of 3;
  before: 0 of 3, each diverging right before the calls), and the non-streamed reply's turn sent back as returned does
  too. Reply ids are unchanged (greedy, seeded temperature 1, thinking, a tool call, a 10K-token prompt). A streamed
  paragraph break now waits for the next token before it is sent. By **[Coinupbtc](https://github.com/Coinupbtc)**, [pull request #44](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/44) (sent as `0012`).
- **Rank 0's memory with long prompts:** `zig/patches/0023-server-prepare-memory.patch`, a fix to the base engine after
  the port's series (also offered alone as its own pull request). A prompt's render and tokenization kept their scratch
  in the request's memory until the reply ended: a resumed ~948K-token conversation held ~1.3-1.5 GB on rank 0, and
  eight at once took its MemAvailable from 6 GiB to 0.16 GiB until the memory guard killed it. The tokenizer and the
  template give their scratch back, a prepare waits while others are in flight and MemAvailable would fall under
  `TENSORFOLD_PREPARE_FLOOR_GIB` (default 3; `0` off), and a kept-alive connection keeps at most 1 MiB between its
  requests. Replies are unchanged (`zig build test-golden`). By **Robert Wojciechowski ([wojo](https://github.com/wojo) on GitHub, [@rwojo](https://x.com/rwojo) on X)**.
- **Port of Robert Wojciechowski's (**[wojo](https://github.com/wojo)** on GitHub, **[@rwojo](https://x.com/rwojo)** on X) GLM-5.3-Flash patches, off by default**
  (docs/PORT-RECIPE.md (`docs/PORT-RECIPE.md`, upstream Mia archive), README "Spill v2 and KV sharding"): the spill tier and its v2 block store
  with quotas and crash recovery (GLM `0088`/`0110`, PRs #78 and #124, on **[BadAd84](https://github.com/BadAd84)**'s
  block-tier design, #118), chat continuation (`0111`, #128), KV sharding with prompt borrowing and the ring exchange
  (`0118`, #152) and the parked-page startup budget (`0119`, #149), ported to the native engine as twelve
  patches, `zig/patches/0011` to `0022`, one per feature with a header in the GLM recipe's style (each checked with
  `git apply --check` on a clean `TF_REF` after `0001`-`0010` and the ones before it; the new `scripts/port-patches.sh`
  exports later engine work on top). **KV sharding builds on `0008`'s pool:** one `POOL` setting; with
  `KV_SHARD=1` the same pool is cut into one part a Spark, each holding a whole window (empty `POOL`: the pool that
  needs, 2,101,248 at the 1M window), and each Spark keeps only its part's compressed KV, about half the KV memory a
  Spark for the same `POOL` (measured at 2,101,248: 1,062 MiB a rank against 1,783 MiB replicated; decode 1-4%
  slower). Settings `SPILL_GIB`, `SPILL_DIR`, `WORKER_SPILL_DIR`, `SPILL_FLOOR_GIB`, `SPILL_QUOTA_GIB`, `KV_SHARD`,
  `KV_SHARD_DECODE` and friends, mapped in one place (`scripts/port.sh`) and passed to both ranks alike; each Spark's
  own spill folder checked on both (local disk, outside the NFS export, the model folders and archives, not
  root-owned, above the floor) and mounted at `/spill`; a set setting that cannot run refuses the start. With
  everything off the only change in the docker commands is a `tf.recipe.port=off` label. Also: a broken rank pair
  ends rank 0 with status 75 instead of hanging it (`0020`; on with two ranks whatever the settings, since it acts only
  after a failure; `TF_DS_PAIR_BROKEN=degrade` opts out), for a supervisor such as the systemd service below to restart,
  and `start.sh` hands an exited container to `stop.sh`, which saves its log before it is removed; spill files are
  handed back to the folder's owner by a minimal container (only the marked folder, root-owned files and directories
  only, no symlinks, no network, `CHOWN` + `DAC_READ_SEARCH` only); `MIN_AVAIL_GIB` counts parked per-CPU pages
  (`scripts/memavail.sh`); the end-to-end tools in `tools/` read an API key only from `API_KEY` or `--api-key-file`
  and never write it to receipts; `ZIG_MIRRORS` for the compiler download. Validated on the pair:
  replies byte-identical to the stock engine in every configuration; resuming a 237k-token conversation from disk
  after a restart takes 1.7 s against 118 s recomputed. By **Robert Wojciechowski** ([wojo](https://github.com/wojo) on GitHub, [@rwojo](https://x.com/rwojo) on X), pull request
  [#30](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/30).
- The default checkpoint stays EAQ v1 (`Mia-AiLab/DeepSeek-V4.1-Flash-1017-EXL3-EAQ-v1-2.9-bpw` @ `45ee5d0f`, 39 shards,
  ~196 GiB); the experimental EAQ v1.1 pack is opt-in with `EAQ_V1_1=1` (`...-EXL3-EAQ-v1.1-2.9-bpw` @ `aee640e2`). v1.1
  keeps EAQ v1's widths but stores 27 indexer/compressor linears as BF16, so the engine must have the mixed-pack loader.
  `ABLIT=1` works with the v1 default and is refused when v1.1 is selected. `scripts/test_checkpoint_pin.py` checks both
  pins. The recorded `tools/exact.py` token hashes are EAQ v1's; v1.1's weights differ, so record a new baseline before
  comparing replies. EAQ v1.1 support by **Mykhailo Tamarin** ([MykhailoTamarin](https://github.com/MykhailoTamarin)), pull request
  [#57](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/57) (this entry and the three below; its engine
  patches rebased after the port's series as `0024`-`0026`).
- Mixed-pack loader: `zig/patches/0024-mixed-pack.patch` and `zig/patches-inputs/0001-mixed-pack-rank-cache.patch`.
  The rank-cache planner reads the checkpoint's headers and, for a whole replicated linear stored as a BF16 `.weight`
  instead of trellis/suh/svh, plans one plain entry. The serving engine loads that entry as a plain BF16 linear and runs
  it through cuBLAS (`cublas.Blas.linearBf16`, torch's bf16 `nn.Linear`) in decode and prefill, with the exact
  bf16 -> fp32 widen where the caller wants fp32. EAQ v1.1's 27 linears are 8 `attn.wq_a`, 8 `attn.indexer.wq_b`,
  4 `attn.compressor.wkv`, 3 `attn.compressor.wgate` and 4 `attn.indexer.wk`; the load prints
  `mixed pack: 27 float linears`. An EXL3-only pack (EAQ v1) plans no plain entries and runs exactly as before, so the
  same image serves both. The patch is checked against `TF_REF`/`INPUTS_REF` by `scripts/test_mixed_pack_patch.py`. (#57)
- BF16 sources widen to the f32 entries the loaders plan: `zig/patches-inputs/0002-widen-bf16.patch` in the rank-cache
  writer, and `zig/patches/0025-widen-bf16.patch` in the engine's checkpoint reader. EAQ v1.1 (as v1) stores the eight
  `attn.indexer.weights_proj.weight` tensors as BF16 while both plans ask for f32, so the first rank-cache write stopped
  with `error: UnsupportedConversion`; the widen is exact (BF16's bits in the high half, zeros below), the loader's
  `.to(torch.float32)`. `scripts/test_mixed_pack_patch.py` checks both patches. (#57)
- A mixed pack's plain (cuBLAS) linear runs over a fixed number of rows: `zig/patches/0026-plain-rows.patch` and
  `TF_DS_PLAIN_ROWS` (default 16, never beyond a round's rows; `0` turns the padding off). cuBLAS picks its kernel and
  split-K from the GEMM's shape and its rounding follows the pick, so a decode round whose row count changes with the
  streams or the draft block could change a token's bits. On the pair, without it, drafts-on and drafts-off replies
  matched 4 of 8 `tools/validate.py` prompts, and its 8-concurrent check matched 4 of 8 with drafts off (6 of 8 with
  drafts on); with it, the saved replies matched 8 of 8, the 8-at-once check matched 8 of 8 with drafts on and off, and
  all 31 `tools/exact.py` cases were identical with drafts on vs off. The EXL3 linears are untouched: their kernels
  compute each row in a fixed order, which is why EAQ v1 kept the same bits across round shapes. (#57)

- Optional `systemd/dsv41-tensorfold.service` and `docs/systemd.md`: a manually configured user service for the existing
  foreground launcher, with `PREPARE=0`, a 60-second failure restart delay and at most three starts in 30 minutes.
  Nothing installs or enables it automatically. Unit validation and opt-in transient stub tests cover failure exits,
  the start limit, successful exit and an explicit stop. Requested by **m-naoki-m**, issue
  [#32](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/issues/32).

- Document shared-pool residency (#20, **meleesciony**), cached versus computed prefill, and effort/budget limits for recurring reasoning-loop questions (#33, **Lcys**; #37, **koniaik**).

- Bound RDMA idle/nap settings in both the launcher and engine; reject invalid or excessively long sleeps. Added regressions fail on the original #26 parser. The idle back-off is by **MykhailoTamarin**, pull request [#26](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/26).
- Keep both ranks' pool and RoPE window consistent: raw `TF_DS_POOL` / `TF_DS_WINDOW` exports cannot override the launcher's `POOL` / `CONTEXT` mapping. A regression exercises conflicting exports against both rank settings.

- Repair the default checkpoint pin independently of #38's credential-handling changes: the removed `6d54be4f` revision returns HTTP 404, while `45ee5d0f` resolves with all 39 checkpoint shards. Reported by **ajbmachon** (#36) and **yume-arasaki** (#38). `RUN_HF_PIN_CHECK=1 python3 scripts/test_checkpoint_pin.py` checks the public Hub revision and required files; it fails on the removed pin.

- Reject `ROUND_ROWS` above 16 before starting: the pinned kit has no `_rowmm_parts` specialization above 16, so larger configured rounds could fail with `CudaFailed` (issue [#23](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/issues/23), reported by **Nollio**). CPU regression tests cover the unsupported settings; wider kernels remain under review in #31.

- Check the worker's model/kit/token-map file view before stopping or launching ranks, including cached preparation; reject directories as required files. By **aoeu10**, pull request [#25](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/25), with CPU regression coverage.

- Worker cache cleanup handles login shells that reject unmatched globs; regression tests cover an empty cache and stale-file cleanup. By **mvandergrift**, pull request [#19](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/19).

- `tools/bench.py` uses the port the server actually listens on when neither `--url` nor `API_URL` is given: `PORT` from the
  environment, then from `scripts/local.sh` (the file the README says to put settings in), then the recipe's 8888. A pair that
  moved `PORT` no longer gets a page of `Connection refused` from the recipe's own bench. `--url`, `API_URL` and `PORT` keep
  their precedence. By **yume-arasaki**, pull request [#39](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/39); regression coverage also checks repeated assignments and avoids evaluating shell text.
- `zig/patches/0008-pool-window.patch` and `POOL` (empty: `CONTEXT`, as before): the shared pool may be larger than the window. A kept prompt holds its extent, so at the default 1,048,576
  positions three 386K-token conversations cannot all stay resident (issue [#16](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/issues/16) is the picture case of the same
  placement). The RoPE tables are sized by the window now, not the pool (the kit's tables already hold 1,114,112 rows). The extra KV is host memory: about 0.9 GiB a rank per 1,048,576 positions
  (`POOL=2097152`: head idle `MemAvailable` 6.76 to 5.71 GiB, lowest during a cold 96K-token prompt 5.89 to 4.49 GiB; worker 8.63 to 7.43 and 8.60 to 7.33). The patch applies on its own. By **ezoushen**, pull request [#10](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/10).
- `zig/patches/0001` (the prefill indexer split between the two ranks) runs by default in prompt chunks that end at 65,536
  compressed keys or more (token 131,072), where the indexer's work outgrows the all-gather of its selections; below that the
  replicated loop runs as before. Cold prefill against the image without it (three alternating pairs, both images built on the
  head): +4.25% at 256K and +7.46% at 400K; 8K/32K prefill, decode and four streams within 0.9%. Replies keep their bits.
  `TF_DS_IDX_SPLIT=1` splits every eligible chunk as before, any other value turns it off. By **aaa4xu**, pull request [#35](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/35).

- `zig/patches/0010-rdma-idle-nap.patch` and `RDMA_IDLE_S` / `RDMA_NAP_US` (on by default; recipe 2 s quiet, 500 µs
  nap; the patch's engine fallback is 100 µs): the RDMA gather's proxy naps once the engine is idle instead of spinning a
  core on each rank (the logic of [TensorFold PR #27](https://github.com/bertholomus/TensorFold/pull/27), ported to the
  Zig ring). A decode round's gathers come microseconds apart, so they never see a nap; the first gather after a quiet
  spell waits at most one nap (0.5 ms at 500 µs). `RDMA_IDLE_S=0` keeps the stock always-spinning proxy for an A/B. The
  patch applies after 0001, 0002 and 0004-0006; `zig fmt --check` and `zig ast-check` pass. Measured on this pair with
  `RDMA_NAP_US=100`: the proxy thread used 11.2% (rank 0) and 8.8% (rank 1) over a 20 s window with the lane host idle,
  against ~100% a rank before. The Zig ring's two CQ polls per wake cost more than PR #27's Python line (3.9-5.2% at
  100 µs), so the recipe sets 500 µs; the wake rate falls 5x and the proxy should sit near 2% a rank. 2 s is enough that
  active decode never naps.
- `prepare.sh`'s "cannot mount ... over NFS" error shows the last four lines of docker's output, not only the last (which was always
  docker's "Run 'docker run --help'" line, never the reason); the README's NFS section says what to check (issue
  [#15](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/issues/15), reported by **aoeu10**). The README's memory note now
  records the 464K-token head kill at `CONTEXT=655360` and keeps the 512K guidance (issue
  [#17](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/issues/17), reported by **tanchunsiong**).
- `ABLIT=1`: the drafter drafts again (**sunlinhua-dotcom**, issue [#11](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/issues/11) and
  [pull request #12](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/12); the same finding, with a second measurement
  on stock-vs-grafted decode, was reported by **Ye1806431561** in issue [#13](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/issues/13)
  and pull request [#14](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/14), which relinks the unedited shards to stock instead;
  #12 is the one taken). The overlay's `apply_mia29_wo_b_graft.py` casts four MTP tensors from F16 to F32 for another
  engine; this one uploads `mtp.2.confidence_head.proj.weight` as stored and reads it as F16 (`draft.zig`), so from the F32 copy the
  confidence head computed garbage and the engine drafted 0.2-0.8 tokens a round while acceptance stayed high. `scripts/ablit_stock_dtypes.py`
  (prepare.sh, after the overlay, and once on a checkpoint prepared before) gives the four tensors stock's F16 bytes back after checking that
  each is a pure cast (`scripts/test_ablit_stock_dtypes.py`, run in the image, covers the give-back, the untouched hardlinked stock shard, the second run and the refusal); every other tensor, the 104 overlay tensors included, is left as it is, and the checkpoint's headers then match stock's.
  A checkpoint prepared before this rebuilds both ~106 GB weight files on the next start. **Measured on the pair** (the same F16 bytes written
  into both ranks' weight files in place; after and stock back to back, same script): ABLIT decode is back at stock's speed, default sampling
  50.8 -> 68.6 tok/s (stock 69.1, 99%), code 60.8 -> 114.8 (stock 110.8), prose 52.5 -> 70.7 (stock 75.1), structured 48.7 -> 142.1 (stock 137.8),
  single stream; 4 streams prose 104 -> 134.9 (131.0), code 112 -> 157.4 (155.6); acceptance equal to stock's.
  The script was run on copies of the real shards 38 and 39: four tensors given back, equal to stock's bytes, the other 9,788 equal to the
  overlay's, the originals untouched, a second run writes nothing; a tensor that is not a pure cast is refused (exit 1).
- `start.sh` re-reads the memory available on both Sparks for up to `MIN_AVAIL_WAIT_S` seconds (default 30; 0 reads once) before it
  refuses a start under `MIN_AVAIL_GIB`. Right after an image build or a large copy the page cache is counted as available only as it
  is written back: 111.1 to 111.6 GiB was read on a worker a few seconds after a build, 119 GiB once it settled, and the 112 GiB check
  refused a start the Spark could take. The README's `MIN_AVAIL_GIB` default reads 112, as `scripts/config.sh` has it (it said 109).
  By **ezoushen**, [pull request #7](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/7).
- `THINKING_BUDGET` (empty by default): passes `--thinking-budget` to rank 0's `tensorfold-native serve`, so a turn that would spend its whole `MAX_TOKENS` thinking
  has its think block closed after that many reasoning tokens and the answer continues (a request's own `thinking_budget` wins). Checked on the pair: a budget of 1,500
  gave about 1.5K reasoning tokens and a finished answer. README: the engine refuses a `top_k` above 56 (`TooManyCandidates`) and `top_k` 0 or -1.
  By **ezoushen**, [pull request #8](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/8).

- Issues #3 and #2 in the engine (patches, both **off or on as noted, not yet merged**): `zig/patches/0005-prefill-interleave.patch` (**Coinupbtc**,
  [pull request #5](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/pull/5)) gives the streams already live decode rounds and their cancels between the
  chunks of a long prompt pass, `PREFILL_INTERLEAVE_MS` (default 0: off); `0006-image-prompt-cache.patch` lets a prompt with pictures resume and keep prompt states,
  keyed by the pictures' content (on; `TF_DS_IMAGE_CACHE=0` turns it off). The patches apply in order on the pin, and the engine's host tests pass with all five (21/21 steps).
  **Measured on the pair** (2026-10-19, image `exl3-tp2-8eb5919ff0a4`, interleave 250 ms): a 120K-token cold prompt no longer freezes a decoding stream (longest gap 1.3 s, was
  90 s; the prompt takes 99 s, was 91 s) and a cancel is answered 0.74 s after the client leaves, inside the other prompt's pass; a conversation with a picture resumes
  26,624 of 27,142 tokens on turn 2 (0.8 s, cold 14 s) and another picture with the same text stays cold; `tools/exact.py`: 31 of 31 cases IDENTICAL to the previous
  image (4 concurrent equal to the 4 solo, resumes, 100K prompt). `PREFILL_INTERLEAVE_MS` defaults to 250 (0: off).
  An earlier version of 0005 written here was dropped for the pull request's, which joins the Engram read-ahead only when another stream wants a round.
- memguard is looser (issue #4): the default floor goes from 4 to 2.5 GiB and a kill needs the memory to stay under it for `MEMGUARD_HOLD_S` (4)
  seconds without once coming back over it; under `MEMGUARD_HARD_GIB` (1) in two samples 0.25 s apart it still kills at once. A dip that
  recovers is logged with its length and lowest value, not killed. Measured here: a 120K-token cold prompt beside a decoding stream took
  the head to 3.3 GiB, over the old 4 GiB floor. The decision logic was tested with a fake `/proc/meminfo` and a stub `docker` (a dip that
  recovers, a sustained dip, a crash under the hard floor, flapping); no rank was killed or spared by it on the pair yet.
- Issues [#2](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/issues/2),
  [#3](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/issues/3),
  [#4](https://github.com/MiaAI-Lab/DeepSeek-v4.1-Flash-1017-2x-DGX-Sparks/issues/4) (reported by lukemdanastasi): `TF_REF` moves from
  `3ff3b2ac` to `629c524` (the branch tip of 2026-10-19). It brings `9f82099` (a long prompt pass lets streams near their
  `max_tokens` finish before the next pass; kept prompts hold their extent), `629c524` (a shared prefix no longer stales the first
  conversation's kept states) and the template and JSON-writer fixes. `zig/patches/0003` (cache placement) is removed: the engine does this
  itself now and the patch no longer applies. Image `tensorfold-dsv41:exl3-tp2-bd95cdfc712d`; the engine's host tests pass with patches 0001, 0002 and 0004
  applied (`zig build test`: 21/21 steps, 221/221 tests). **Served on the pair** (2026-10-19, `tools/smoke.py` passes): cold prompts of 131K and 262K
  tokens prefill at 1,608 and 1,868 tok/s; `tools/prompt_reuse.py` resumes 99-100% of a 159K and a 261K-token history after another
  conversation's request (1.5-1.9 s a turn). `MemAvailable` on the head (6.5 GiB after the load) fell to 4.9 GiB at 159K, 4.2 GiB at 261K and
  **3.3 GiB** while a 120K-token cold prompt prefilled beside a decoding stream: under the default 4 GiB `MEMGUARD_GIB` (this pair runs 2.5).
  Issue #3 is **not** helped by the pin: that decoding stream got no token for 90.1 s while the other prompt prefilled (16 tokens in 90 s). Not fixed, because they are engine behaviour: prompts with images run whole and keep nothing (#2); a prompt pass runs
  to completion before other streams decode and a cancel waits for it (#3, only the tip's narrow mitigation applies).
  For #4 `start.sh` now reports `MemAvailable` on both Sparks after the load and warns when it is within 3 GiB of `MEMGUARD_GIB`, and the
  README says what holds the memory above the floor (nothing at run time) and what to do on a shared head.
- First version: DeepSeek-V4.1-Flash-1017 EXL3 2.9 bpw on two DGX
  Sparks, TensorFold's native Zig engine with BertholomusAI's `dsv41` family (`deepseek-v41-zig` @ `3ff3b2ac`), their kit
  (`abe07c7`) and their weight-file tool (`deepseek-v41-zig-tp4` @ `5940208`). Scripts adapted from the GLM-5.3-Flash
  recipe. Not served yet: see the README's Status.
- From the GLM-5.3-Flash recipe: the node and NFS helpers, `stop.sh`, the start banner, the layered settings,
  `scripts/zig_flags.py` (run by `start.sh` against the image's `capabilities --json` before anything is stopped),
  `scripts/publish-image.sh` and the registry pull, the API checks in `tools/` (`toolcheck.py`, `needle.py`,
  `end_of_turn.py`, `anthropiccheck.py`), the Hermes Agent page and the `.github` templates. Not ported, because they read
  the GLM Python engine's `/health` counters or its prompt cache, patches or settings: `tools/hermes_benchmark.py`,
  the pool, kept-state, display-KV and CPU/GPU tests, the spill tier, `SHARED_PREFIX`, the three and four Spark scripts,
  and the Ablit weights. (`tools/prompt_reuse.py` is ported since, with its cached-token lookup adapted.)
- `model/chat_template.jinja` writes each piece of the prompt out as it is made instead of adding it to one growing
  string (fix by hashd1ve, issue #1): rank 0's host memory no longer grows with messages x prompt length (40K tokens in
  2,000 messages: +1,555 MiB before, +244 MiB after, as the issue measured). The rendered prompt is identical (3,000 random
  conversations compared on jinja2).
- `stop.sh` counts running requests from the native server's `/health` (`live.connections`).
- Served and measured on one pair of Sparks (README, Status). With sparkDash's real prompts:
  prefill ~2,140-2,180 tok/s from 8K to 64K prompts (2,000 at 256K), decode 74.9 tok/s (prose) and 109.9 tok/s
  (code) for one stream, 130.0 and 155.5 tok/s for four. `tools/bench.py`'s random-word prompts give less decode (55-61 tok/s, 113-117 for four): the drafter
  cannot predict them.
- Both GPUs must share one clock ceiling: a Spark locked at 1,800 MHz against 2,200 MHz on the other cost ~3-6% of prefill
  and ~3% of decode (TP=2 meets twice a layer, so the slower GPU sets the pace).
- Rank 0 reads Engram's tables from local disk (`HEAD_ENGRAM_DIR`): over NFS a random read took ~940 us against ~90 us
  locally, and prefill was ~690-890 tok/s instead of ~1,500-2,000.
- Memory safety: `scripts/memguard.sh` (kills a rank's container under `MEMGUARD_GIB`), the `MIN_AVAIL_GIB` preflight, setup
  stops a running server before it builds or downloads, and `HEAD_ENGRAM_DIR` is checked (both shards, exact sizes) before
  anything starts.
- `HEAD_NFS_SERVER` / `HEAD_NFS_VOLUME`: rank 0 reads the checkpoint over NFS through a docker volume (sshfs does not work:
  it lists files as type "unknown" and the engine skips them).
- `API_KEY=1`: an opt-in API key (off by default; the API is open on the network otherwise).
- `tools/bench.py`, `tools/smoke.py` and `tools/prompt_reuse.py`.
- Engine patches in `zig/patches/` (off by default; bit-identical to the unpatched image on 31 of 31 prompts): prompt-cache placement
  (`TF_DS_CACHE_PLACEMENT=1`, **on**: a resumed turn no longer misses the cache because another conversation's kept rows were in
  the way), a second Engram AIO ring (`TF_DS_ENGRAM_LANES=2`, off: 1.5-2.6% slower) and a prefill indexer row split
  (`TF_DS_IDX_SPLIT=1`, off: no measurable gain). `tools/exact.py` records and compares replies.
- `zig/patches/0004-call-gate.patch`: the engine enforces `tool_choice` `"required"` and a named function (taken from the spark1/spark2
  deployment's copy; built into the running image `exl3-tp2-7c9bf5d36350`: required, named, streaming and thinking-on requests
  return valid tool calls, auto/none/absent are unchanged).
- `RANK1_PROFILE` (rank 1 `--profile`); both GPUs must share one clock ceiling; each Spark can run from a local copy of the
  cache (no NFS), with `PREPARE=0`.
- `zig/patches/0064-dsml-opener-short-payload.patch` (always on): a tool-call block (`<tool_call>`, `<|tool_call>` or
  `<x:tool_call>`) whose payload opens with a DSML opener but is shorter than that opener and its closer together made
  the parser cut both from it, a slice past the payload's start; a safety-checked build panics there, and the served
  build has no such checks and reads out of bounds. Such a payload now reads as no DSML block, and the block is handled
  as any other tool-call block that is not a call. Every payload long enough parses exactly as before: the guard returns
  the same slice. Tests in `zig/src/server/tool_parse_test.zig` and, end to end through the chat, Responses and
  Messages routes, `zig/src/server/dsml_stream_test.zig`. The same fix as `0053` of the 4-Spark recipe
  ([pull request #50](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1017-4x-DGX-Sparks-TensorFold/pull/50)). By **Hector Isaza ([hecisaza](https://github.com/hecisaza))**.
- `zig/patches/0065-dsml-value-holds-closer.patch` (always on): DeepSeek-V4.1 writes DSML parameter values unescaped, so
  a value can hold its block's own closer (a file about DSML). The parser ended the block at that closer, inside the value:
  the call was lost and the tags after the value reached the reply's text. The parse now reads a reply two ways,
  its blocks ended at their first closer and ended past any closer inside a parameter value, and takes the second
  reading only when it gives more calls after the call limit, so the reading taken never has fewer calls; on a tie, and
  for a block it cannot read, the first closer ends the block as before, and a reply whose blocks read the same both ways
  parses exactly as before. `TENSORFOLD_TOOL_STREAM` (read at startup) picks how a stream with tools sends the calls.
  `live`, the default, keeps `0048`'s live streaming (a call's header when its invoke name is whole, string values as
  they decode): at a closer inside a value the stream sends the value up to that closer, waits until the text says where
  the block ends and streams the rest of the value, and completes such a block's calls when the reply ends, only if the
  whole reply's parse returns exactly those calls (otherwise they stay open). A stream that hits `max_tokens` ends as
  `length` (Messages `max_tokens`, Responses `incomplete`) whatever calls it sent. A reply cut inside a call or a
  misformatted block can still leave a partial call, as before this patch.
  `hold` sends the prose up to the first tool-call opener and, when the reply ends, the rest of the content and the
  calls the whole reply has (the 4-Spark recipe's streaming): no partial calls, at the cost of the call's first bytes
  arriving at the reply's end. On a pair, The Grill's streamed fixed-tool step (a 41-token call): first tool bytes
  587/592 ms live, 813 ms hold (main 599 ms); a 14,896-character Write's first bytes at 0.8 s live, 45.7 s hold. In
  both modes the keep-alive ping counts the silence the client hears, and `/v1/responses` streams get it too; requests
  without tools and non-streamed replies are the same in both. Tests in `zig/src/server/tool_parse_test.zig`,
  `dsml_stream_test.zig` (the chat, Responses and Messages routes, every two-round split, replies cut by `max_tokens`,
  an end token or a stop string), `dsml_fuzz_test.zig` (6,000 random replies whose values hold the closer stream the
  parse's calls byte for byte) and `dsml_hold_test.zig` (`hold` against the hold-only build, event for event). The same
  parse as `0052` of the 4-Spark recipe
  ([pull request #49](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1017-4x-DGX-Sparks-TensorFold/pull/49)); the
  live streaming is `0048`, by **[nuk3s](https://github.com/nuk3s)**. By **Hector Isaza ([hecisaza](https://github.com/hecisaza))**.
- `zig/patches/0066-load-prefetch.patch` (`TF_DS_LOAD_PREFETCH`, on; `0` turns it off): the rank cache is read ahead of
  the weight loader. The loader reads the entries it does not read as a span one at a time, in file order, each read
  waiting on the disk; eight threads now `pread` those parts of the file in 32 MiB chunks up to 4 GiB past the loader's
  furthest read and drop the bytes, so the loader's own reads come from the page cache. The weights are unchanged.
  This engine reads each layer's expert entries whole with direct reads, which the page cache does not serve, so the
  read-ahead skips them, and the gain is smaller than on the 4-Spark recipe: on a pair, each rank's weight file evicted
  from the page cache before each of three cold starts, rank 0 loaded in 34.9 s on average against 36.5 s without the
  patch (36.8 s with `TF_DS_LOAD_PREFETCH=0`); greedy replies identical, prefill, decode and The Grill's tool step
  unchanged. A `pread` cannot be interrupted, so on a hard-mounted NFS file an outage would hold the load's end until the
  read returns; the recipe reads its weight files from local disk. Tests in `zig/src/families/dsv41/weights.zig` (the
  plan; the threads read every planned byte before the loader, which reads the same bytes; the lead holds them back
  until the loader's reads move it; finish while they wait; a chunk past the file's end; a read that fails). The 4-Spark
  recipe's `0046` ([pull request #20](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1017-4x-DGX-Sparks-TensorFold/pull/20)),
  by **[shalk3](https://github.com/shalk3)**; ported by **Hector Isaza ([hecisaza](https://github.com/hecisaza))**.
- `zig/patches/0067-orphan-dsml-closer-diagnostic.patch` (always on): a reply whose whole answer is DSML closing tags (both
  spellings) and whitespace, with tools offered, gets `tensorfold.tool_parse_warning: "orphan_dsml_closers"` in the whole
  reply, in a chat stream's finish chunk and in a `/v1/responses` stream's final response (Messages carries no
  `tensorfold` fields), and a log line with the reply id. Diagnostic only: content, token ids, usage and the finish reason
  are unchanged, no call is invented and no retry started. The check reads the answer the finish parses (after the think
  split, or the Harmony split with thinking off), which for such a reply holds no opener, so the parse returns no call in
  either `TENSORFOLD_TOOL_STREAM` mode. On a pair, ordinary and tool-call replies logged no warning. Tests in
  `zig/src/server/output_diagnostics.zig` and `zig/src/server/dsml_stream_test.zig` (the three routes, live and hold,
  whole and streamed, thinking on and off, with and without tools, ended by the end token or cut by `max_tokens`, and
  Harmony answers: every reply the same with and without the diagnostic once ids and times are set aside). `0043` of the
  4-Spark recipe ([pull request #32](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1017-4x-DGX-Sparks-TensorFold/pull/32)),
  by **[SvangenStudios](https://github.com/SvangenStudios)**; ported by **Hector Isaza ([hecisaza](https://github.com/hecisaza))**.
- `zig/patches/0068-rdma-proxy-cpus.patch` (off unless set): `TF_DS_RDMA_CPUS` pins the RDMA ring's proxy thread to one
  CPU. The proxy busy-polls while the ranks decode and holds a core at 100%; unset, it keeps the affinity it inherits, as
  before. The value is read as on the 4-Spark recipe, `a,b,c` in the four-node order; the pair's one proxy takes the
  first, so `TF_DS_RDMA_CPUS=0` pins it to CPU 0 (on a GB10, CPUs 0-4 and 10-14 are Cortex-A725 at 2.8 GHz, 5-9 and 15-19
  Cortex-X925 at 3.9 GHz). A word that is not a CPU number, or a CPU the kernel refuses, leaves the proxy unpinned with no
  message. The proxy thread is named `tf-rdma-proxy`, so `ps -L` shows it and `taskset -pc <tid>` shows where it runs.
  The main thread is not pinned. `start.sh` forwards `TF_DS_*` to both ranks, so `export TF_DS_RDMA_CPUS=0` in
  `scripts/local.sh` is enough. On a pair, one run per setting under a four-stream load, the proxy pinned to a
  Cortex-A725 core showed no large temperature change (the thread that drives the GPU also holds an X925 core at 100%),
  so the default stays unpinned. Tests in `zig/src/families/dsv41/rdma_env.zig` and `rdma.zig`. The setting comes from
  `0001` of the 4-Spark recipe, by Mia's AI Lab, after **[making](https://github.com/making)**'s measurement there
  ([#40](https://github.com/MiaAI-Lab/DeepSeek-V4.1-Flash-1017-4x-DGX-Sparks-TensorFold/issues/40)): 59-67 °C pinned
  against 70-81 °C unpinned with three proxies on a four-GB10 ring, no throughput change. Ported by **Hector Isaza
  ([hecisaza](https://github.com/hecisaza))**.
