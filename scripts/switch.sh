#!/usr/bin/env bash
# Switch between built-in serving presets (turbo / quality / rb-quality / balanced / strict / sprint) and optionally toggle DERISKED=0|1.
# Updates scripts/local.sh in place, removes active overrides managed by any preset
# so PROFILE takes effect cleanly, and restarts the cluster unless --no-restart is passed.
#
# Usage:
#   ./scripts/switch.sh <turbo|quality|rb-quality|balanced|strict|sprint> [--derisked 0|1] [--no-restart]
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."

usage() {
  cat <<'EOF'
Usage: ./scripts/switch.sh <turbo|quality|rb-quality|balanced|strict|sprint> [--derisked 0|1] [--no-restart]

Options:
  turbo              Speed-max preset (EXPERT_TOPP=0.85, PF_DENSE_FP8=1, GM_FP8=1, ADAPT_BYPASS=0; 4.0M KV_SPLIT=1)
  quality            Unpruned 6/6 experts (EXPERT_TOPP="", PF_DENSE_FP8=1, GM_FP8=1, ADAPT_BYPASS=4; 4.0M KV_SPLIT=1)
  rb-quality         ReceiptBench v0.8 r3 settings (requires BeastLlama 3.00bpw and client --top-p 0.95)
  balanced           Middle ground (EXPERT_TOPP=0.90, PF_DENSE_FP8=1, GM_FP8=1, ADAPT_BYPASS=0; 4.0M KV_SPLIT=1)
  strict             Unpruned 6/6 experts + pure BF16/FP16 prefill (EXPERT_TOPP="", PF_DENSE_FP8=0, GM_FP8=0, ADAPT_BYPASS=4)
  sprint             Benchmark sprint preset (EXPERT_TOPP=0.85, KV_SPLIT=0, POOL_TOKENS=1894400, SESSION_DISK=0, ENDING_FIRST=1, CALIB=measure)
  --derisked 0|1     Optionally set DERISKED=0 (stock 1214, default) or DERISKED=1 (DERISKED)
  --no-restart       Update scripts/local.sh without restarting the cluster
  -h, --help         Show this help

Disk reclaim tip: once prepared tensors are built in PREPARED_DIR, set PREPARED_ONLY=1 in scripts/local.sh
to boot directly from verified prepared images and reclaim ~199 GiB per Spark of raw safetensors shards.
EOF
}

PROFILE_TARGET=""
DERISKED_TARGET=""
NO_RESTART=0

while (( $# > 0 )); do
  case "$1" in
    turbo|quality|rb-quality|balanced|strict|sprint)
      [[ -z "$PROFILE_TARGET" ]] || { printf '[switch.sh] ERROR: profile already set (%s); unexpected arg: %s\n' "$PROFILE_TARGET" "$1" >&2; exit 1; }
      PROFILE_TARGET="$1"
      shift
      ;;
    --derisked)
      (( $# >= 2 )) || { printf '[switch.sh] ERROR: --derisked requires 0 or 1\n' >&2; exit 1; }
      DERISKED_TARGET="$2"
      shift 2
      ;;
    --derisked=*)
      DERISKED_TARGET="${1#--derisked=}"
      shift
      ;;
    --no-restart)
      NO_RESTART=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf '[switch.sh] ERROR: unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

case "$PROFILE_TARGET" in
  turbo|quality|rb-quality|balanced|strict|sprint) ;;
  *)
    printf '[switch.sh] ERROR: first argument must be turbo, quality, rb-quality, balanced, strict, or sprint\n' >&2
    usage >&2
    exit 1
    ;;
esac

if [[ -n "$DERISKED_TARGET" && "$DERISKED_TARGET" != 0 && "$DERISKED_TARGET" != 1 ]]; then
  printf '[switch.sh] ERROR: --derisked must be 0 or 1 (got: %s)\n' "$DERISKED_TARGET" >&2
  exit 1
fi

LOCAL_SH="$PWD/scripts/local.sh"
if [[ ! -f "$LOCAL_SH" ]]; then
  touch "$LOCAL_SH"
fi

# Update PROFILE (and optionally DERISKED) atomically, removing stale active preset knob overrides.
python3 - "$LOCAL_SH" "$PROFILE_TARGET" "$DERISKED_TARGET" <<'PY'
import os, re, sys, tempfile

path, profile, derisked = sys.argv[1:4]
with open(path, "r", encoding="utf-8") as f:
    lines = f.read().splitlines(keepends=True)

re_profile = re.compile(r'^([ \t]*(?:export[ \t]+)?)PROFILE=.*$')
re_derisked = re.compile(r'^([ \t]*(?:export[ \t]+)?)DERISKED=.*$')
managed = set("""
EXPERT_TOPP PF_DENSE_FP8 GM_FP8 GM_FP8_V2 ADAPT_BYPASS X3LD_EPI COEF_LATE
ATTN_WRITE ATTN_WRITE_FEW ROUTER_WIDE ROUTER_ROUND ROUTER_OWN IX_WP_KERNEL
SEARCH_FIRST ENDING_FIRST DS_HEAD2 PLAN_DRAW ENGRAM_CPU ENGRAM_SPIN_US SHORT_JOIN
DS_HEAD2_MAX_ROWS LIN2_ROT THINKING_MAX_PCT GRAPHS_PRIME
TF_DSV41_DS_HEAD2_MAX_ROWS TF_DSV41_LIN2_ROT TF_DSV41_THINKING_MAX_PCT TF_DSV41_GRAPHS_PRIME
HYBRID_FULL_HISTORY ENC_CQSP64 ENC_CQSP64_START X3LD_COMPACT_TILES
TF_DSV41_HYBRID_FULL_HISTORY TF_DSV41_ENC_CQSP64 TF_DSV41_ENC_CQSP64_START TF_DSV41_X3LD_COMPACT_TILES
KV_SPLIT KV_MIRROR POOL_TOKENS SESSION_DISK SESSION_REWIND PREFILL_SHARE
SESSION_ASYNC TF_DSV41_SESSION_ASYNC
PREFILL_EVEN_ROWS ADMIT_COALESCE_MS PF_16K PF_16K_MEMORY_OK PF_KEEP_WS TF_DSV41_PF_KEEP_WS
FORESPARK_BLEND FORESPARK_HOST_MS TF_DSV41_FORESPARK_BLEND TF_DSV41_FORESPARK_HOST_MS
SESSION_MIN L2PF_ROWS GRAPHS_MAX PF_WS_FLOOR_GIB MHC_PF_FP8_COMM
TF_DSV41_SESSION_MIN TF_DSV41_L2PF_ROWS TF_DSV41_GRAPHS_MAX TF_DSV41_PF_WS_FLOOR_GIB TF_DSV41_MHC_PF_FP8_COMM
PF_EXPERT_TOPP TF_DSV41_PF_EXPERT_TOPP
PREFILL_OWE_ALONE TF_DSV41_PREFILL_OWE_ALONE SESSION_DISK_FLOOR_GIB TF_DSV41_SESSION_DISK_FLOOR_GIB
ATTN_WR_MAX_ROWS TF_DSV41_ATTN_WR_MAX_ROWS
PF_PHASE_PROFILE TF_DSV41_PF_PHASE_PROFILE
ENGRAM_X8 TF_DSV41_ENGRAM_X8 ENGRAM_OWN_PF TF_DSV41_ENGRAM_OWN_PF
TF_DSV41_PREFILL_EVEN_ROWS TF_DSV41_ADMIT_COALESCE_MS TF_DSV41_PF_16K TF_DSV41_PF_16K_MEMORY_OK
TF_DSV41_PREFILL_DECODE_ROWS TF_DSV41_PREFILL_SHARE
PREFILL_DECODE_ROWS BATCH_SHORT GM_GU2 MHC_PROJ_MIN_ROWS CALIB ROCE_CPU
NCCL_MAX_NCHANNELS SERVE_DIP_GIB
LOOP_GUARD_STOP
""".split())
wave = """
SHARED16_COMBINE SHARED16_DUAL PF_QK PF_TABLE PF_PIPE PF_ENGRAM_REUSE STREAM_LAYOUT
GM_FIXED CED_DRAFT_VALID CED_DEVICE CED_FINAL CED_CHAT CED_DEVICE_WAYS CED_REPLAY_IMAGE DENSE_PDL QKV_COLS
ENGRAM_X8_TP KV_BULK_PREFIX LIN3 X3LD_ISSUE
DS_HEAD2_WIDE3 X3LD_T8 X3LD_MIX8
ENGRAM_OFF_PLAN GAP FRONT_SPLIT PACK12 DENSE_K12_W8 L2PF_X_MB
PACK12_L2PF_F C1_TEMPLATE_DRAFT VISION_CUT_IN
DRAFT_TOPK CHOOSE PF_MHC_STORES PAGE_SORT
DRAFT_FULL_MARKOV L2PF_O_LATE REINDEX_FIRST BUS_PIECES BUS_LEAD_US
L2PF_O_MB L2PF_F_MB L2PF_PACE_GBPS
GRAMMAR_COPY IDX_ROWS
VERIFY40 IDX_BLK8 IDX_DIRECT COPY_CHAIN COPY_DOT PREFILL_LONG_512 PREFILL_PACE2
PF_SEARCH_SPLIT PF_ROUTER_SPLIT ENGRAM_BULK PF_IX
BLOCK_VERIFY CED_PREFIX TAIL_TIMING CORPUS_SUFFIX
COPY_ADAPT TOOL_KEY_ORDER HOST_MEMORY ENGRAM_IDLE_TRIM_S
FAST_BPE DRAFT_TEMP_SCALE_TOPK DRAFT_TEMP_FLOOR ENGRAM_ASYNC ENGRAM_IO_LANES ENGRAM_IO_DEPTH ENGRAM_TRACE
L39_PRUNE CALIB_COMM COPY_PREDICT PF_DENSE_NARROW
FIRST_VERIFY_ROWS MAX_DRAFT_B6 MAX_DRAFT_B8 PF_YIELD_ACTIVE_ROWS STREAM_GROUP CED_REPLY_LOGPROBS
""".split()
managed.update(("ROCE_WFE", "ROCE_WFE_SPIN", "TF_TP_ROCE_WFE", "TF_TP_ROCE_WFE_SPIN", "TOOL_NAME_ALIAS", "TENSORFOLD_TOOL_NAME_ALIAS"))
managed.update(wave)
managed.update("TF_DSV41_" + key for key in wave)
assignment = re.compile(r'^[ \t]*(?:export[ \t]+)?([A-Za-z_][A-Za-z_0-9]*)=')

# A pinned 16K row count becomes invalid once the workspace opt-in is cleared.
if any(re.match(r"""^\s*(?:export\s+)?(?:TF_DSV41_)?PF_16K=["']?1["']?\s*(?:#.*)?$""", line) for line in lines):
    managed.update(("PREFILL_ROWS", "PREFILL_CHUNK", "PF_4K", "PF_8K"))

out = []
saw_profile = False
saw_derisked = False
removed_overrides = []

for line in lines:
    stripped = line.rstrip("\r\n")
    match = assignment.match(stripped)
    if match and match[1] in managed:
        removed_overrides.append(match[1])
        continue
    m_p = re_profile.match(stripped)
    if m_p:
        if not saw_profile:
            out.append(f"{m_p.group(1)}PROFILE={profile}\n")
            saw_profile = True
        continue
    if derisked != "":
        m_d = re_derisked.match(stripped)
        if m_d:
            if not saw_derisked:
                out.append(f"{m_d.group(1)}DERISKED={derisked}\n")
                saw_derisked = True
            continue
    out.append(line if line.endswith("\n") else line + "\n")

if not saw_profile:
    out.append(f"PROFILE={profile}\n")
if derisked != "" and not saw_derisked:
    out.append(f"DERISKED={derisked}\n")

dir_name = os.path.dirname(os.path.abspath(path))
fd, tmp_path = tempfile.mkstemp(prefix=".local.sh.", dir=dir_name)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.writelines(out)
    os.replace(tmp_path, path)
except Exception:
    os.unlink(tmp_path)
    raise

for removed in removed_overrides:
    print(f"[switch.sh] Note: removed stale '{removed}' from scripts/local.sh so PROFILE={profile} takes effect")
PY

if [[ -n "$DERISKED_TARGET" ]]; then
  printf '[switch.sh] Updated scripts/local.sh: PROFILE=%s, DERISKED=%s\n' "$PROFILE_TARGET" "$DERISKED_TARGET"
else
  printf '[switch.sh] Updated scripts/local.sh: PROFILE=%s\n' "$PROFILE_TARGET"
fi

if (( NO_RESTART )); then
  printf '[switch.sh] --no-restart set; skipping cluster restart.\n'
  exit 0
fi

./stop.sh
./start.sh

# Reload config to read effective PORT / API_KEY for verification
source ./scripts/config.sh
AUTH=()
if [[ "${API_KEY:-0}" == 1 && -s "${API_KEY_FILE:-}" ]]; then
  AUTH=(-H "@$(api_header_file)")
fi
URL="http://127.0.0.1:${PORT:-8888}/v1/models"
printf '[switch.sh] Verifying %s ...\n' "$URL"
curl -fsS --max-time 15 "${AUTH[@]}" "$URL" >/dev/null
printf '[switch.sh] Verified live endpoint: %s (PROFILE=%s, SERVED_NAME=%s)\n' "$URL" "$PROFILE" "$SERVED_NAME"
