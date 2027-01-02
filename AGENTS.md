# Setting up ArcFlash with an AI agent

Run commands from the repository root on the **head Spark (rank 0)**. Its scripts manage the **worker (rank 1)** over SSH. The [Quick Start](README.md#quick-start) has the clone and download commands.

For a review, code change, or documentation task, skip installation. Keep checks local unless the user asks for a live test.

## 1. Check the pair before changing anything

- Confirm the two hostnames and which Spark will serve the API. Check `git status --short --branch` and `git rev-parse --short HEAD`. Preserve local edits. Review `scripts/local.sh` before running project tools that source it as Bash.
- On **both Sparks**, check `nvidia-smi -L`, `docker info`, `docker ps -a`, `free -h`, and `df -h`. Expect one GB10 per host, 128 GB of unified memory per Spark, and Docker with NVIDIA GPU support. Identify existing workloads and anything listening on the requested API port (default `8888`).
- **Required for full `4.0M` BeastLlama (`quality` / `rb-quality`), strongly recommended for `Plus-Ten` `turbo 4.0M`:** Verify both Sparks run **headless (no active desktop GUI)** with [`bertholomus/spark-attic`](https://github.com/bertholomus/spark-attic) (`v0.1.9+`) active (`SPARK_ATTIC=auto`, hosting `~1.96 GiB` of the `4.14 GiB` `4.0M` KV pool in its carveout so `GRAPHS_MAX=48`, `CQSP-64`, and Vision run without `2K` prefill fallbacks). Stop before launching `4.0M` BeastLlama if a desktop session is consuming memory or `spark-attic` is absent.
- Check for Bash 5+, Python 3, and rsync on both hosts, plus Git, curl, and the Hugging Face CLI (`hf`) on the head. Check the actual filesystems for models, caches, and Docker.
- Verify passwordless SSH from head to worker. On both ends, check that the route to the other Spark's **fabric IPv4 address** uses the 200 GbE ConnectX-7 interface with RoCE v2 and MTU 9000. The SSH address can be different.

A fresh build needs space for the checkpoint on each Spark, Docker images, prepared weights, and sessions. [Preparation](scripts/prepare.sh) can also download about **203 GB** of Engram shards on the head, pack about **94 GiB per rank**, and temporarily stage the worker's pack on the head.

**Before proceeding**, summarize what is running, available space, expected downloads, and downtime. Unless already authorized, ask before large downloads, interruptions, host or network changes, or exposing the API beyond the head.

## 2. Pick a checkpoint and a preset

`MODEL_REPO` identifies the download, `MODEL_DIR` selects the local weights, and `PROFILE` controls how ArcFlash serves them. These are suggested pairings.

| Goal | Checkpoint | Preset | Trade-off |
|---|---|---|---|
| Start with the defaults | Mia 2.92 bpw | `turbo` | Expert top-p 0.85 with a 4M shared KV pool + async disk sessions |
| Favor accuracy and tool calls | BeastLlama 3.00 bpw | `quality` | All six routed experts, 4M shared pool + async disk sessions |
| Bit-exact T=0 tool calls / ReceiptBench | BeastLlama 3.00 bpw | `rb-quality` | Bit-exact target logits, all six experts, 4M pool, RAM-only sessions |
| Favor throughput | Plus-Ten 2.8 bpw | `turbo` | Expert pruning, 4M pool + async disk, and an extra [projection check](#plus-ten-weights) |
| Benchmark peak speed | Plus-Ten 2.8 bpw | `sprint` | 1.89M KV pool (`PF_16K=1` + `CQSP-64`) and RAM-only sessions |

For lighter pruning, use `balanced` (expert top-p 0.90). For all six experts and BF16/FP16 prefill, use `strict`. The launch flag `--top-p 0.95` controls token sampling separately from expert routing. The 4M pool is shared across requests. Each request has a maximum context of 1,048,576 tokens, and `v1.8.0` (`338` patches `0001..0292`, `0294..0339`, image `3da3aff45295`) builds on all `v1.7.1` bit-exact defaults (full-vocab GPU DSpark Markov `DRAFT_FULL_MARKOV=1`, deterministic MoE accumulation `GM_FIXED=1`, 12-bit router/mHC mirrors `PACK12=both` + `PACK12_L2PF_F=1`, bus-friendly L2 prefetch `BUS_PIECES=4`, `BUS_LEAD_US=18`, `L2PF_O_LATE=1`, `REINDEX_FIRST=1`, plus `6/10.75/200` caps on `quality`/`rb-quality`, tiled DSpark top-64 / parallel choice `DRAFT_TOPK=1` + `CHOOSE=par`, structured/grammar/chained/dot copy drafting, `PF_KEEP_WS=1` on `sprint`, unoffered DSML tool parsing `0309`, auto plain-BF16 Engram detection in `quality`, async NVMe session parks `SESSION_ASYNC=1` when `SESSION_DISK=1`, default `SESSION_DISK_KEEP=2`, and opt-in `PREPARED_ONLY=1`) by adding default-ON `0317` `CED_PREFIX=1`, `0319` joint auto tool grammar + structured outputs, `0321` `TOOL_KEY_ORDER=1`, `0322` `HOST_MEMORY=1`, `0324` `FAST_BPE=1`, `0327` `L39_PRUNE=1`, `0328` `CALIB_COMM=1`, `0330..0332` Mia `v1.7.2` bounds/alignment/DSML fixes, `0334` `PF_DENSE_NARROW=1`, `0339` `CED_REPLY_LOGPROBS=1`, `0313` `PF_SEARCH_SPLIT=all` + `PF_ROUTER_SPLIT=1` + `GRAPHS_PRIME=1` on `sprint`, and `AUTO_HEADROOM_GUARDRAIL=1` (plus opt-in switches including `0312` Thinkingless WSP `THINKINGLESS_PATH`, `0316` `BLOCK_VERIFY`, `0323` `ROCE_WFE`, `0326` `ENGRAM_ASYNC`, and `0337` `PF_YIELD_ACTIVE_ROWS`).

## 3. Configure and download

**Existing installation?** If the requested model is already running and only needs verification, [skip to the checks](#5-verify-and-hand-off). For a change of worker or container names, stop the old pair with its current settings before editing. See [how to stop safely](#4-prepare-and-start).

Create `scripts/local.sh` from [the example](scripts/local.sh.example) only if missing. Keep it and `.env` private. [Configuration](scripts/config.sh) takes exported environment values first, then `scripts/local.sh`, `.env`, and built-in defaults.

- Set `WORKER` to the worker's SSH alias or `user@host` and `FABRIC_PEER` to its ConnectX-7 IPv4 address. Replace both example values.
- Set `PROFILE` and match `MODEL_REPO` and `MODEL_DIR` to **one** [Quick Start](README.md#quick-start) download. Use a distinct directory per checkpoint. The worker defaults to the same absolute model path. Set `WORKER_MODEL_DIR` explicitly if its layout differs.
- For local use, set `HOST=127.0.0.1`. The default is `0.0.0.0:8888` with authentication off. For approved LAN access, restrict reachability and enable `API_KEY=1`. Never print or commit keys. Set `UNENCRYPTED_FABRIC_SYNC=0` for SSH transfers unless the direct fabric is private and trusted.

Check the effective settings and connectivity before downloading.

```bash
bash -n scripts/local.sh && bash -e -c '
  source ./scripts/config.sh
  declare -p WORKER FABRIC_PEER MODEL_REPO MODEL_DIR WORKER_MODEL_DIR WORKER_ASSETS_DIR PROFILE HOST PORT
  timeout 20 ssh -n -o BatchMode=yes "$WORKER" hostname
  ip -4 route get "$FABRIC_PEER"
  ping -c 3 -W 2 -M do -s 8972 "$FABRIC_PEER"
' && python3 scripts/fleet-doctor.py
```

Expect **both hosts** in the fleet report and an active RoCE port on each. A stopped engine is normal before startup. Resolve missing hosts, wrong routes, or link errors first.

Reuse a complete checkpoint or run the selected `hf download` command on the head. Verify `config.json` reports `quant_method=exl3` and `codebook=mul1` under `quantization_config`. Check `tokenizer.json` and every shard named in `model.safetensors.index.json`.

### Plus-Ten weights

Check the index's `weight_map` for `layers.1.engram.` and `layers.14.engram.`, each with `k_weight`, `q_weight`, and `wkv.weight`. Verify that the referenced files contain all six tensors. The large Engram tables packed by `prepare.sh` serve a separate purpose.

If projections are missing, stop before preparation. With approval, use the matching Mia 2.92 bpw checkpoint as the source. Work in a separate copy of Plus-Ten, preserve the six tensors' original types, shapes, and bytes in a new safetensors shard, and map them to it in the copy's index. Verify the copy and point `MODEL_DIR` at it. Keep both originals intact.

## 4. Prepare and start

**Check the worker destinations first.** The normal sync uses `rsync --delete` for `WORKER_MODEL_DIR` and `WORKER_ASSETS_DIR`. Resolve them on the worker and inspect their contents. If either contains unrelated files or points to shared storage, stop and select a dedicated path.

1. **Stop safely.** Resolve any unreachable rank first. If ArcFlash is running, get approval and let active requests finish. Run [`./stop.sh`](stop.sh) with the current configuration. It removes both rank containers and can cut off requests. Confirm both are down before preparing.
2. **Prepare.** Run [`./scripts/prepare.sh`](scripts/prepare.sh). Look for identical images on both Sparks, verified EXL3 weights, packed Engram shards, and `Preparation complete!`. On failure, fix the failed step and rerun preparation. Preserve cached downloads and built images. After a fresh local Docker build or `docker load` sync, restart Docker once on both Sparks while stopped (`sudo systemctl restart docker`) so `dockerd` releases BuildKit/load cache RSS before serving `4.0M` + `CQSP-64`.
3. **Start.** Run [`./start.sh --top-p 0.95`](start.sh). Startup can repeat preparation if the saved configuration no longer matches. Wait for authenticated `/v1/models` readiness and the startup chat check. Verify that `17 * 23` returned `391` and confirm `CQSP-64 rank 0/1 stage ab` is active in container logs. The script accepts any nonempty reply.

## 5. Verify and hand off

On the head, for the default port and model name, run these checks in a fresh shell.

```bash
python3 scripts/fleet-doctor.py
env -u API_KEY python3 -I tools/smoke.py --url http://127.0.0.1:8888
```

Confirm that [fleet doctor](scripts/fleet-doctor.py) sees both ranks running the same image. A stopped pair can still pass its hardware checks. The [smoke test](tools/smoke.py) checks chat, streaming, and a tool call round trip. Expect `smoke: OK`.

For custom settings, use the actual base URL without `/v1` and pass `--model` with the served name. The client reads the generated key file automatically. Set `API_KEY_FILE` if its path differs.

- **Benchmark hygiene (speed, quality, and leaderboard runs):** Keep NVMe / disk-backed KV session caching disabled (`SESSION_DISK=0`) during all speed A/Bs, quality parity checks, and leaderboard runs (ReceiptBench, SparkModelBench) so disk I/O and cross-restart cache hits never contaminate cold-prefill or decode numbers. `PROFILE=rb-quality` and `PROFILE=sprint` already default `SESSION_DISK=0`; explicitly pass `SESSION_DISK=0` whenever benchmarking `quality`, `turbo`, `balanced`, or `strict`, and pin a matched `CALIB_FILE` across paired A/B arms.
- **Vision and longer prompts** can be checked with `env -u API_KEY python3 tools/validate.py http://127.0.0.1:8888` when vision is enabled and the pair is free for concurrent requests. Report skipped video checks separately. A short test does not establish full context capacity.
- **If startup fails**, inspect the last 80 log lines on each Spark with `docker logs --tail 80 dsv41-1017-exl3-tf` (substitute the configured `CONTAINER_NAME` if different). Check port conflicts, image versions, memory pressure, and RoCE errors before retrying. Redact private data in reports.
- **For later preset changes**, `./scripts/switch.sh quality --no-restart` edits local settings and removes conflicting overrides. Review the changes. Omitting `--no-restart` stops and starts both ranks.

Give the user the client URL ending in `/v1`, served model name, checkpoint, preset, and the checks that passed, failed, or were skipped. Include the stop command (`./stop.sh`) and any unresolved issues.
