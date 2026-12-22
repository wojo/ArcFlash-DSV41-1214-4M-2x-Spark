### Summary
- What changed and why?

### Verification
- [ ] `bash -n start.sh stop.sh scripts/config.sh scripts/prepare.sh`
- [ ] `git apply --check` clean on `zig/patches-upstream/` (if engine patches touched)
- [ ] Bit-exactness / quality verified (`logprobs` / needle checks)
- [ ] Benchmarks measured with repeats (median + spread) on 2× DGX Spark
