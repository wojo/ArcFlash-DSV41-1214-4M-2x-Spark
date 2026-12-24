# Post-`v1.0.0` Optimization & Feature Backlog (`v1.1+`)

Tracked ideas from upstream TensorFold, MiaAI-Lab `v1.6.1`, and community research that were intentionally deferred past `v1.0.0` to keep `v1.0.0` strictly non-lossy, rock-solid, and maintainable.

---

## Tier 1 — High-ROI Lossless Engine Candidates

- [ ] **Lossless `sm_121a` MXFP4 (`E2M1`, 4.25 bpw) for DSpark Drafter Only:** Target verifies every token (100% lossless on target output distribution), while native Blackwell block-scaled MMA cuts draft pass latency (`~3.6 ms → ~2.5–3.0 ms`) and trims draft UMA. Requires bumping `zig/Dockerfile` `ARG SM=121a` (`compute_121a,code=sm_121a`) and validating `spark-attic` / driver compatibility.
- [ ] **Fixed-Shape Confidence-Masked DSpark Verify:** Keep CUDA graph shapes fixed at `k+1`, but remap trailing low-confidence draft rows' MoE top-k expert IDs to the anchor row's experts with weight `0` (zero extra distinct expert DRAM reads) and `-1` in rejection sampling (distribution-exact). Complements `0171` (`PLAIN_CONF_MAX`) for `C=1..4` prose decode.
- [ ] **Full-History `O(1)` 6-Gram / Suffix Automaton (SAM) Draft Extension:** Pair existing 3-gram lookup + copy drafter with a 6-gram hash index or per-request CPU suffix automaton extending DSpark past `k=5` on verbatim code/tool-edit spans (`T=1.0`, 45K–256K coding agent loops).
- [ ] **Zero-Split-K BF16→FP32 Warp Router GEMV (`M <= 8`):** Dedicated batch-invariant warp-reduction router kernel matching `ROUTER_SK=0` exactness while recovering the small latency overhead vs `ROUTER_SK=1`.
- [ ] **Decode `mHC` / TP AllReduce Overlap (Safe Re-implementation):** Upstream Wave 14.2 `MHC_PROJ_DEFER=13/14` showed a side-stream race on `C8-vs-C1` parity (`mean_kl = 8+`), so it stays disabled in `v1.0.0`. Revisit with proper event synchronization to overlap prenorm + Sinkhorn coefficients while `wo_b`/MoE AllReduce runs over RoCE.

---

## Tier 2 — Startup, Packaging & Ecosystem

- [ ] **Striped 2-Node `O_DIRECT` + Unencrypted RoCE Weight Co-Loading:** Eliminate cold-start page-cache thrash and cut warm/cold boot from `~97s` toward `~50–60s`.
- [ ] **Container Base / CUDA Toolchain Re-evaluation:** Current `nvcr.io/nvidia/pytorch:26.07-py3` already ships CUDA `13.3` + `cuda-compat-13-3`. Re-benchmark when a newer NGC PyTorch base brings measurable Triton `sm_121a` / cuBLASLt improvements (verify against host driver + `spark-attic` compatibility).
- [ ] **Anthropic `/v1/messages` Extended Parity & Responses API:** Track upstream TensorFold & MiaAI-Lab patches for tool-use edge cases and streaming parity.

---

## Tier 3 — Track Upstream Only (Do Not DIY Downstream)

- [ ] **Physically Packed FP4 (`E2M1`) MLA KV Cache:** `~2.3×` denser KV (`~920 B/tok` vs `2,120 B/tok` split FP8) would allow `4.0M` KV to fit replicated (`KV_SPLIT=0`), removing split-KV RoCE overhead and halving deep-context KV bandwidth — too invasive for a downstream patch series (touches attention, indexer, prefill, decode, and session codecs). Track upstream TensorFold.
- [ ] **Batched/Stacked `mtp_seed` + Fused Markov Tail:** Minor `~3–6%` `C=4..8` upside since TensorFold already CUDA-graphs DSpark rounds (`ROUND_GRAPH=split,gate`).
- [ ] **Emergency UMA Valves (Keep Ready if Needed):** Calibrated DSpark draft-only expert pruning (`~9.4 MB/expert/rank`, 100% target-lossless) and asymmetric embedding placement if head UMA ever gets tight.
