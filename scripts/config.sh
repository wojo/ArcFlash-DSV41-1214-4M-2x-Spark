# Shared settings for start.sh, stop.sh and scripts/*.sh. A setting's value comes from the first of these that sets it:
#   1. the environment: `PORT=9000 ./start.sh`
#   2. scripts/local.sh (this setup's own values, above all WORKER and MODEL_DIR; sourced as bash), then ./.env
#   3. the defaults below
_cfg_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
if [[ -f "$_cfg_root/scripts/local.sh" ]]; then
  declare -A _cfg_env=()
  while IFS= read -r _n; do _cfg_env[$_n]=${!_n}; done < <(compgen -e)
  source "$_cfg_root/scripts/local.sh"
  for _n in "${!_cfg_env[@]}"; do [[ "${!_n-}" == "${_cfg_env[$_n]}" ]] || export "$_n=${_cfg_env[$_n]}"; done
  unset _cfg_env
  # Plain local.sh assignments suppress the trim defaults. Export them so
  # nccl_extra_collect validates and forwards the overrides to both ranks.
  for _n in NCCL_MAX_NCHANNELS NCCL_BUFFSIZE NCCL_PROTO NCCL_PROXY_CPUSET; do
    [[ -z "${!_n:-}" ]] || export "$_n"
  done
fi
if [[ -f "$_cfg_root/.env" ]]; then
  while IFS= read -r _line || [[ -n "$_line" ]]; do
    [[ "$_line" =~ ^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]] || continue
    _key=${BASH_REMATCH[2]}; _value=${BASH_REMATCH[3]}
    if [[ "$_value" =~ ^\"([^\"]*)\"[[:space:]]*(#.*)?$ || "$_value" =~ ^\'([^\']*)\'[[:space:]]*(#.*)?$ ]]; then
      _value=${BASH_REMATCH[1]}
    else
      _value=${_value%%#*}; _value=${_value%"${_value##*[![:space:]]}"}
    fi
    [[ -n "${!_key+set}" ]] || export "$_key=$_value"
  done < "$_cfg_root/.env"
fi
unset _n _line _key _value

# ---------------------------------------------------------------- the two Sparks
TP=2
WORKER="${WORKER:-}"; FABRIC_PEER="${FABRIC_PEER:-}"
MASTER_PORT="${MASTER_PORT:-29571}"
MASTER_ADDR="${MASTER_ADDR:-}"
SOCKET_IFNAME="${SOCKET_IFNAME:-}"

# ---------------------------------------------------------------- weights & Engram
# DERISKED=0: Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw (default — stock non-DERISKED, rev 8aa45ea4118e)
# DERISKED=1: Mia-AiLab/DeepSeek-V4.1-Flash-1214-DERISKED-EXL3-v3-2.9bpw
DERISKED="${DERISKED:-0}"
if [[ "$DERISKED" == 1 ]]; then
  MODEL_REPO="${MODEL_REPO:-Mia-AiLab/DeepSeek-V4.1-Flash-1214-DERISKED-EXL3-v3-2.9bpw}"
  MODEL_DIR="${MODEL_DIR:-$HOME/models/hf/DeepSeek-V4.1-Flash-1214-DERISKED-EXL3-v3-2.9bpw}"
  SERVED_NAME="${SERVED_NAME:-DeepSeek-V4.1-Flash-1214-DERISKED}"
elif [[ "$DERISKED" == 0 ]]; then
  MODEL_REPO="${MODEL_REPO:-Mia-AiLab/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw}"
  MODEL_DIR="${MODEL_DIR:-$HOME/models/hf/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw}"
  SERVED_NAME="${SERVED_NAME:-DeepSeek-V4.1-Flash-1214}"
else
  printf '[config.sh] ERROR: DERISKED must be 0 or 1 (got: %s)\n' "$DERISKED" >&2
  exit 1
fi
if [[ "$DERISKED" == 1 && "$MODEL_DIR" == "$HOME/models/hf/DeepSeek-V4.1-Flash-1214-EXL3-v3-2.9bpw" ]]; then
  printf '[config.sh] ERROR: DERISKED=1 cannot reuse the regular MODEL_DIR (%s); remove MODEL_DIR from scripts/local.sh or set a separate path.\n' "$MODEL_DIR" >&2
  exit 1
fi
WORKER_MODEL_DIR="${WORKER_MODEL_DIR:-$MODEL_DIR}"
MODEL_NAME="${MODEL_NAME:-$(basename "$MODEL_DIR")}"

# External Engram tables (layers 1 & 14) from the base release, packed per rank via tf-dsv41-engram-pack.
ENGRAM_ID="${ENGRAM_ID:-deepseek-ai/DeepSeek-V4.1-Flash-1214}"
_erev=""; [[ "$ENGRAM_ID" == deepseek-ai/DeepSeek-V4.1-Flash-1214 ]] && _erev=1589ebaad349c28fa53ee02584ff0b48c1728522
ENGRAM_REVISION="${ENGRAM_REVISION-$_erev}"
ENGRAM_SHARDS="${ENGRAM_SHARDS:-model-00047-of-00048.safetensors model-00048-of-00048.safetensors}"
declare -A ENGRAM_SHARD_SIZE=([model-00047-of-00048.safetensors]=101535150936 [model-00048-of-00048.safetensors]=101537926640)

# ---------------------------------------------------------------- upstream TensorFold engine
TF_REPO="${TF_REPO:-https://github.com/ashhart/TensorFold.git}"
TF_REF="${TF_REF:-1ce28b9630b8a76c5a218bcc0b10d3fe15d7537e}"
ZIG_VERSION="${ZIG_VERSION:-0.17.0}"
ZIG_SHA256="${ZIG_SHA256:-9e8d11661d4ae3bd57702a3832781e23ad151dde5798e16a5ccd503f65234ff8}"
ZIG_MIRRORS="${ZIG_MIRRORS-https://zig.linus.dev/zig}"
BASE_IMAGE="${BASE_IMAGE:-nvcr.io/nvidia/pytorch:26.07-py3}"

# Build-only reference tools for Triton AOT cubins (aot/) and RoPE tables (rope.bin)
REF_TF_REV="${REF_TF_REV:-c4646171139ee8a3c38103eaa1699dad226ec12b}"
REF_RECIPE_REPO="${REF_RECIPE_REPO:-https://github.com/jayleaton/deepseek-v41-tensorfold-spark.git}"
REF_RECIPE_REV="${REF_RECIPE_REV:-5e5598003aba781f2a272eb8b93c9ca9317ae58c}"
REF_PATCHES_REV="${REF_PATCHES_REV:-391d677b300d9b53e64f4265a261c0b329ea58e0}"

image_hash() {
  ( cd "$_cfg_root" || exit 1
    cat zig/patches-upstream/*.patch 2>/dev/null
    cat zig/Dockerfile
    cat zig/pfdense-table.json 2>/dev/null
    echo "$TF_REPO $TF_REF zig-$ZIG_VERSION $ZIG_SHA256 $BASE_IMAGE"
  ) | sha256sum | cut -c1-12
}
TAG_BASE="dsv41-mul1-tp2"
IMAGE="${IMAGE:-tensorfold-dsv41:${TAG_BASE}-stage3-$(image_hash)}"
CONTAINER_NAME="${CONTAINER_NAME:-dsv41-1017-exl3-tf}"

# ---------------------------------------------------------------- serving
# Preset profiles (override any individual knob in scripts/local.sh or the environment):
#   PROFILE=turbo    (default): EXPERT_TOPP=0.85, PF_DENSE_FP8=1, GM_FP8=1, ADAPT_BYPASS=0  (4.0M KV_SPLIT=1 + SESSION_DISK=1)
#   PROFILE=quality           : EXPERT_TOPP="",   PF_DENSE_FP8=1, GM_FP8=1, ADAPT_BYPASS=4  (4.0M KV_SPLIT=1, unpruned 6/6 experts)
#   PROFILE=balanced          : EXPERT_TOPP=0.90, PF_DENSE_FP8=1, GM_FP8=1, ADAPT_BYPASS=0  (middle ground: 11/12 Q, 4.0M KV_SPLIT=1)
#   PROFILE=strict            : EXPERT_TOPP="",   PF_DENSE_FP8=0, GM_FP8=0, ADAPT_BYPASS=4  (unpruned 6/6 experts + pure BF16/FP16 prefill)
#   PROFILE=sprint            : benchmark sprint preset (EXPERT_TOPP=0.85, KV_SPLIT=0, POOL_TOKENS=1894400, SESSION_DISK=0, ENDING_FIRST=1, PREFILL_SHARE=0.80, PREFILL_DECODE_ROWS=1024, BATCH_SHORT=2048, GM_GU2=1, CALIB=measure, ROCE_CPU=18, NCCL_MAX_NCHANNELS=8)
PROFILE="${PROFILE:-turbo}"
case "$PROFILE" in
  turbo)
    EXPERT_TOPP="${EXPERT_TOPP-0.85}"
    PF_DENSE_FP8="${PF_DENSE_FP8:-1}"
    GM_FP8="${GM_FP8:-1}"
    GM_FP8_V2="${GM_FP8_V2:-1}"
    ADAPT_BYPASS="${ADAPT_BYPASS:-0}"
    ;;
  quality)
    EXPERT_TOPP="${EXPERT_TOPP-}"
    PF_DENSE_FP8="${PF_DENSE_FP8:-1}"
    GM_FP8="${GM_FP8:-1}"
    GM_FP8_V2="${GM_FP8_V2:-1}"
    ADAPT_BYPASS="${ADAPT_BYPASS:-4}"
    ;;
  balanced)
    EXPERT_TOPP="${EXPERT_TOPP-0.90}"
    PF_DENSE_FP8="${PF_DENSE_FP8:-1}"
    GM_FP8="${GM_FP8:-1}"
    GM_FP8_V2="${GM_FP8_V2:-1}"
    ADAPT_BYPASS="${ADAPT_BYPASS:-0}"
    ;;
  strict)
    EXPERT_TOPP="${EXPERT_TOPP-}"
    PF_DENSE_FP8="${PF_DENSE_FP8:-0}"
    GM_FP8="${GM_FP8:-0}"
    GM_FP8_V2="${GM_FP8_V2:-0}"
    ADAPT_BYPASS="${ADAPT_BYPASS:-4}"
    ;;
  sprint)
    EXPERT_TOPP="${EXPERT_TOPP-0.85}"
    PF_DENSE_FP8="${PF_DENSE_FP8:-1}"
    GM_FP8="${GM_FP8:-1}"
    GM_FP8_V2="${GM_FP8_V2:-1}"
    ADAPT_BYPASS="${ADAPT_BYPASS:-0}"
    KV_SPLIT="${KV_SPLIT:-0}"
    KV_MIRROR="${KV_MIRROR:-0}"
    POOL_TOKENS="${POOL_TOKENS:-1894400}"
    SESSION_DISK="${SESSION_DISK:-0}"
    PREFILL_SHARE="${PREFILL_SHARE:-0.95}"
    ENDING_FIRST="${ENDING_FIRST:-1}"
    PREFILL_DECODE_ROWS="${PREFILL_DECODE_ROWS:-8064}"
    BATCH_SHORT="${BATCH_SHORT:-2048}"
    GM_GU2="${GM_GU2:-1}"
    COEF_LATE="${COEF_LATE:-1}"
    MHC_PROJ_MIN_ROWS="${MHC_PROJ_MIN_ROWS:-2}"
    CALIB="${CALIB:-measure}"
    ROCE_CPU="${ROCE_CPU:-18}"
    NCCL_MAX_NCHANNELS="${NCCL_MAX_NCHANNELS:-8}"
    export NCCL_MAX_NCHANNELS
    ;;
  *)
    printf '[config.sh] ERROR: PROFILE must be turbo, quality, balanced, strict, or sprint (got: %s)\n' "$PROFILE" >&2
    exit 1
    ;;
esac

HOST="${HOST:-0.0.0.0}"
PORT="${PORT:-8888}"
CONTEXT="${CONTEXT:-1048576}"
_POOL_TOKENS_DEFAULTED=0
[[ -n "${POOL_TOKENS:-}" ]] || _POOL_TOKENS_DEFAULTED=1
POOL_TOKENS="${POOL_TOKENS:-4194304}"
PARALLEL="${PARALLEL:-8}"
MAX_TOKENS="${MAX_TOKENS:-262144}"
THINKING="${THINKING:-1}"
REASONING_EFFORT="${REASONING_EFFORT:-high}"
# 0106: optional per-effort reasoning token caps when a request omits thinking_budget (0 = disabled)
THINKING_BUDGET_LOW="${THINKING_BUDGET_LOW:-0}"
THINKING_BUDGET_MEDIUM="${THINKING_BUDGET_MEDIUM:-0}"
# Optional extra thinking-token headroom above max_tokens (0 = strict max_tokens compliance, default)
THINKING_RESERVE="${THINKING_RESERVE:-0}"
LOOP_GUARD="${LOOP_GUARD:-1}"            # 1: tensorfold --loop-guard closes reasoning that repeats itself verbatim
TOOL_THINK_CLOSE="${TOOL_THINK_CLOSE:-1}" # 1: tensorfold --tool-think-close closes thinking in time for required/named tool calls
# Optional default sampling flags forwarded to `tensorfold-dsv41 serve` (unset: engine defaults)
TEMPERATURE="${TEMPERATURE:-}"
TOP_P="${TOP_P:-}"
TOP_K="${TOP_K:-}"
MIN_P="${MIN_P:-}"
# 0 (default): keep tool_choice="auto" unconstrained; 1: pass TENSORFOLD_TOOL_GRAMMAR=1 for auto tool grammar enforcement
TOOL_GRAMMAR="${TOOL_GRAMMAR:-${TENSORFOLD_TOOL_GRAMMAR:-0}}"
DRAFTS="${DRAFTS:-1}"
COMM_BACKEND="${COMM_BACKEND:-roce}"
GRAPHS="${GRAPHS:-1}"
# Runtime graph and host program caps (override via recipe names or TF_DSV41_*; 0 disables graphs / keeps all programs).
GRAPHS_MAX="${GRAPHS_MAX:-${TF_DSV41_GRAPHS_MAX:-16}}"
PROGRAMS_MAX="${PROGRAMS_MAX:-${TF_DSV41_PROGRAMS_MAX:-64}}"
DRAFT_GRAPHS_MAX="${DRAFT_GRAPHS_MAX:-${TF_DSV41_DRAFT_GRAPHS_MAX:-}}"
KV_SPLIT="${KV_SPLIT:-1}"
KV_SPLIT_COMPACT="${KV_SPLIT_COMPACT:-1}"
KV_SPLIT_DEDUP="${KV_SPLIT_DEDUP:-1}"
KV_SPLIT_EARLY="${KV_SPLIT_EARLY:-1}"
KV_SPLIT_HISTORY="${KV_SPLIT_HISTORY:-1}"
if [[ "$KV_SPLIT" == 0 ]]; then
  KV_MIRROR=0
else
  KV_MIRROR="${KV_MIRROR:-16384}"
fi
KV_SPLIT_UNION_MIB="${KV_SPLIT_UNION_MIB:-256}"
# 4M Turbo defaults (override any knob to 0 in scripts/local.sh).
# To A/B smaller prefill chunks for low decode-gap staggered multi-agent workloads,
# set PREFILL_CHUNK=2048 (and e.g. PREFILL_SHARE=0.75) in scripts/local.sh; when PF_8K is unset
# and PREFILL_CHUNK/PREFILL_ROWS <= 2048 is requested, PF_8K auto-defaults to 0 so serve_knobs
# and kv/sched stay in sync.
PF_4K="${PF_4K:-0}"
if [[ -z "${PF_8K:-}" ]]; then
  if [[ -n "${PREFILL_CHUNK:-}" && "${PREFILL_CHUNK}" != 8064 ]] || \
     [[ -n "${PREFILL_ROWS:-}" && "${PREFILL_ROWS}" != 8064 ]]; then
    PF_8K=0
  else
    PF_8K=1
  fi
fi
if [[ "$PF_8K" == 1 ]]; then
  PREFILL_CHUNK="${PREFILL_CHUNK:-8064}"
  PREFILL_ROWS="${PREFILL_ROWS:-8064}"
elif [[ "$PF_4K" == 1 ]]; then
  PREFILL_CHUNK="${PREFILL_CHUNK:-4096}"
  PREFILL_ROWS="${PREFILL_ROWS:-4096}"
else
  PREFILL_CHUNK="${PREFILL_CHUNK:-}"
  PREFILL_ROWS="${PREFILL_ROWS:-$PREFILL_CHUNK}"
fi
RG_TC="${RG_TC:-1}"
GM_FP8="${GM_FP8:-1}"
GM_FP8_V2="${GM_FP8_V2:-1}"
ATTN_PF_CUDA="${ATTN_PF_CUDA:-1}"
STREAM_RB="${STREAM_RB:-4}"
MHC_PF_FUSED="${MHC_PF_FUSED:-1}"
MHC_PF_SPLIT="${MHC_PF_SPLIT:-1}"
MHC_PF_FP8_COMM="${MHC_PF_FP8_COMM:-0}"
DENSE3_MINB4="${DENSE3_MINB4:-1}"
CODE_ACCEPT="${CODE_ACCEPT:-${TF_DSV41_CODE_ACCEPT:-1}}"
ATTN_SWA_DIRECT="${ATTN_SWA_DIRECT:-${TF_DSV41_ATTN_SWA_DIRECT:-1}}"
ENGRAM_POLL="${ENGRAM_POLL:-${TF_DSV41_ENGRAM_POLL:-1}}"
ENGRAM_DEDUP="${ENGRAM_DEDUP:-1}"
TOKEN_CACHE="${TOKEN_CACHE:-1}"
BATCH_SHORT="${BATCH_SHORT:-${TF_DSV41_BATCH_SHORT:-512}}"
PREFILL_SHARE="${PREFILL_SHARE:-0.92}"
PREFILL_CONCURRENT="${PREFILL_CONCURRENT:-${TF_DSV41_PREFILL_CONCURRENT:-6}}"
ROUTER_SK="${ROUTER_SK:-0}"
BRANCHES="${BRANCHES:-1}"
ROCE_BULK="${ROCE_BULK:-1}"
ROCE_CPU="${ROCE_CPU:-auto}"
PLAN_PIN="${PLAN_PIN:-auto}"
FORMS_INPLACE="${FORMS_INPLACE:-1}"
IMAGES_MODE="${IMAGES_MODE:-native}"
GRAMMAR="${GRAMMAR:-1}"
SESSIONS="${SESSIONS:-1}"
SESSION_SLOTS="${SESSION_SLOTS:-1}"
# Optional limit on idle session state in the KV pool (GiB; unset = unlimited, 0 = none idle).
SESSION_RESIDENT_GIB="${SESSION_RESIDENT_GIB:-${TF_DSV41_SESSION_RESIDENT_GIB:-}}"
SESSION_RAM_MIB="${SESSION_RAM_MIB:-64}"
# 0090: extra prompt snapshots at the system block and a rewind point (0 = off, 1 = on)
SESSION_MARKS="${SESSION_MARKS:-1}"
# 0221 (Mia PR #316 / 0138): resume edited, shortened or forked chats at the shared page boundary after 2,672 encoder rows (0 = off, 1 = on)
SESSION_REWIND="${SESSION_REWIND:-${TF_DSV41_SESSION_REWIND:-1}}"
# NVMe session persistence tier (1: write/resume under /sessions on both Sparks; 0: RAM-only sessions, no disk writes)
SESSION_DISK="${SESSION_DISK:-1}"
SESSION_DISK_GIB="${SESSION_DISK_GIB:-64}"
# NVMe session write-amp reducers (default 1: skip covered turns & write deltas)
SESSION_SKIP_COVERED="${SESSION_SKIP_COVERED:-${TF_DSV41_SESSION_SKIP_COVERED:-1}}"
SESSION_DELTA="${SESSION_DELTA:-${TF_DSV41_SESSION_DELTA:-1}}"
# Bit-exact native sm_121 CUDA Engram _fuse_dec epilogue (Mia 0132 / 0187; verified 100% batch-invariant)
CUDA_FUSE_DEC="${CUDA_FUSE_DEC:-${TF_DSV41_CUDA_FUSE_DEC:-1}}"
# 0197/0201: bit-exact L2 weight prefetch hints in x3gm v3 (<1024 rows) and x3gm_fp8 v2 (>=1024 rows)
GM_AHEAD="${GM_AHEAD:-${TF_DSV41_GM_AHEAD:-1}}"
GM_FP8_AHEAD="${GM_FP8_AHEAD:-${TF_DSV41_GM_FP8_AHEAD:-1}}"
# 0198: bit-exact 8-bit engram.wkv for 2..16-row decode windows (Mia 2.92bpw float-linear engram.wkv ONLY; keep 0 on BeastLlama 3.00bpw)
ENGRAM_X8="${ENGRAM_X8:-${TF_DSV41_ENGRAM_X8:-0}}"
# 0199/0200: multi-threaded O_DIRECT prepared-weight reads & parallel codebook mark validation (-60% warm boot)
PREPARED_READERS="${PREPARED_READERS:-${TF_DSV41_PREPARED_READERS:-4}}"
ADMIT_READERS="${ADMIT_READERS:-${TF_DSV41_ADMIT_READERS:-16}}"
# 0204..0220 (ArcFlash v1.2.0): bit-exact decode/prefill/scheduler/diagnostics wins (all individually toggleable for A/B)
PLAN_DRAW="${PLAN_DRAW:-${TF_TP_PLAN_DRAW:-1}}"
ATTN_WRITE="${ATTN_WRITE:-${TF_DSV41_ATTN_WRITE:-1}}"
ATTN_WRITE_FEW="${ATTN_WRITE_FEW:-${TF_DSV41_ATTN_WRITE_FEW:-1}}"
ROUTER_WIDE="${ROUTER_WIDE:-${TF_DSV41_ROUTER_WIDE:-1}}"
ROUTER_ROUND="${ROUTER_ROUND:-${TF_DSV41_ROUTER_ROUND:-1}}"
ROUTER_OWN="${ROUTER_OWN:-${TF_DSV41_ROUTER_OWN:-1}}"
SEARCH_FIRST="${SEARCH_FIRST:-${TF_DSV41_SEARCH_FIRST:-1}}"
DS_HEAD2="${DS_HEAD2:-${TF_DSV41_DS_HEAD2:-1}}"
IX_WP_KERNEL="${IX_WP_KERNEL:-${TF_DSV41_IX_WP_KERNEL:-1}}"
ENGRAM_CPU="${ENGRAM_CPU:-${TF_DSV41_ENGRAM_CPU:-auto}}"
ENGRAM_SPIN_US="${ENGRAM_SPIN_US:-${TF_DSV41_ENGRAM_SPIN_US:-5000}}"
DEBT_BOUND="${DEBT_BOUND:-${TF_DSV41_DEBT_BOUND:-1}}"
FATE_THREADS="${FATE_THREADS:-${TF_TP_FATE_THREADS:-1}}"
X3LD_EPI_PD_GU="${X3LD_EPI_PD_GU:-${TF_DSV41_X3LD_EPI_PD_GU:-2}}"
X3LD_EPI_GU_WIDE="${X3LD_EPI_GU_WIDE:-${TF_DSV41_X3LD_EPI_GU_WIDE:-1}}"
X3LD_EPI_GU_FILL="${X3LD_EPI_GU_FILL:-${TF_DSV41_X3LD_EPI_GU_FILL:-4}}"
CALIB_FILE="${CALIB_FILE:-${TF_DSV41_CALIB_FILE:-}}"
# Opt-in decode mHC proj_coef/AllReduce overlap (Wave 14.2 0066: e.g. 13/14 = backbone-only wob/exchange overlap; unset = off)
MHC_DEFER_AT="${MHC_DEFER_AT:-${TF_DSV41_MHC_DEFER_AT:-exchange}}"
MHC_PROJ_DEFER="${MHC_PROJ_DEFER:-${TF_DSV41_MHC_PROJ_DEFER:-}}"
MHC_PROJ_MIN_ROWS="${MHC_PROJ_MIN_ROWS:-${TF_DSV41_MHC_PROJ_MIN_ROWS:-2}}"
BRANCHES_PRIO="${BRANCHES_PRIO:-${TF_DSV41_BRANCHES_PRIO:-}}"
PREFILL_PIECES="${PREFILL_PIECES:-1}"
PREFILL_DECODE_ROWS="${PREFILL_DECODE_ROWS:-${TF_DSV41_PREFILL_DECODE_ROWS:-4096}}"
# 0216: short prompts (33..511 rows) of concurrent requests read in one bit-exact program; replaces legacy PIECE_RUNS/REPLAY_RUNS
if [[ -z "${SHORT_JOIN+x}" ]]; then
  if [[ -n "${TF_DSV41_SHORT_JOIN+x}" ]]; then
    SHORT_JOIN="$TF_DSV41_SHORT_JOIN"
  elif [[ "${PARALLEL:-8}" -ge 2 && "${PREFILL_PIECES:-1}" == "1" && ( "${KV_SPLIT:-1}" == "0" || "${KV_MIRROR:-16384}" != "0" ) && "${PIECE_RUNS:-0}" != "1" && "${REPLAY_RUNS:-0}" != "1" ]]; then
    SHORT_JOIN=1
  else
    SHORT_JOIN=0
  fi
fi
if [[ -z "${PIECE_RUNS+x}" ]]; then
  if [[ -n "${TF_DSV41_PIECE_RUNS+x}" ]]; then
    PIECE_RUNS="$TF_DSV41_PIECE_RUNS"
  elif [[ "$SHORT_JOIN" == "1" ]]; then
    PIECE_RUNS=0
  else
    PIECE_RUNS=1
  fi
fi
if [[ -z "${REPLAY_RUNS+x}" ]]; then
  if [[ -n "${TF_DSV41_REPLAY_RUNS+x}" ]]; then
    REPLAY_RUNS="$TF_DSV41_REPLAY_RUNS"
  elif [[ "$SHORT_JOIN" == "1" ]]; then
    REPLAY_RUNS=0
  else
    REPLAY_RUNS=1
  fi
fi
# 0099: optional % of an eligible prefill round kept for the oldest admitted prompt (0 = off, default)
PREFILL_OLDEST_PCT="${PREFILL_OLDEST_PCT-${TF_DSV41_PREFILL_OLDEST_PCT-0}}"
# 0211: short prompts that can finish within a round go before longer ones (4-turn starvation cap; refused if PREFILL_OLDEST_PCT > 0).
# Default 0 (toggleable): ENDING_FIRST=1 delayed req2 TTFT on C4 SparkModelBench (10.98s -> 13.18s).
ENDING_FIRST="${ENDING_FIRST:-${TF_DSV41_ENDING_FIRST:-0}}"
if [[ -n "${PREFILL_OLDEST_PCT:-}" && "${PREFILL_OLDEST_PCT}" != "0" ]]; then
  ENDING_FIRST=0
fi
SSE_PACE="${SSE_PACE:-1}"
ENGRAM_GATE="${ENGRAM_GATE:-1}"
ENGRAM_WARM="${ENGRAM_WARM:-1}"
ENGRAM_REAP_BATCH="${ENGRAM_REAP_BATCH:-1}"
ENGRAM_CACHE="${ENGRAM_CACHE:-524288}"
L2PF="${L2PF:-1}"
L2PF_MB="${L2PF_MB:-12}"
L2PF_O_MB="${L2PF_O_MB:-16}"
L2PF_F_MB="${L2PF_F_MB:-11}"
L2PF_X_MB="${L2PF_X_MB:-16}"
L2PF_HEAD_MB="${L2PF_HEAD_MB:-16}"
L2PF_DELAY_US="${L2PF_DELAY_US:-}"
L2PF_ENGRAM_LATE="${L2PF_ENGRAM_LATE:-1}"
ENGRAM_WKV_SHARD="${ENGRAM_WKV_SHARD:-1}"
L2PF_PACE_GBPS="${L2PF_PACE_GBPS:-150}"
L2PF_SITE_MASK="${L2PF_SITE_MASK:-}"
L2PF_O_NO_IX="${L2PF_O_NO_IX:-}"
L2PF_F2="${L2PF_F2:-1}"
ATTN_SPLIT_P2="${ATTN_SPLIT_P2:-1}"
DENSE_GB10="${DENSE_GB10:-1}"
MHC_SITE_ROWS="${MHC_SITE_ROWS:-512}"
DSPARK_WIDTH="${DSPARK_WIDTH:-5}"
DSPARK_NARROW="${DSPARK_NARROW:-3}"
MARKOV_FULL="${MARKOV_FULL:-2}"
DRAFT_ALPHA="${DRAFT_ALPHA:-}"
DRAFT_BETA="${DRAFT_BETA:-}"
DRAFT_TOPP="${DRAFT_TOPP:-}"
PREFETCH_AHEAD="${PREFETCH_AHEAD:-1}"
R1="${R1:-1}"
OWN_PREFILL="${OWN_PREFILL:-1}"
PREFILL_MODE="${PREFILL_MODE:-replay}"
PF_DENSE="${PF_DENSE:-fused}"
GM_V2="${GM_V2:-1}"
GM_V3="${GM_V3:-1}"
PF_OVERLAP="${PF_OVERLAP:-0}"
PF_OVERLAP_SITE="${PF_OVERLAP_SITE:-0}"
PF_WS_SHARE="${PF_WS_SHARE:-1}"
GM_GU2="${GM_GU2:-${TF_DSV41_GM_GU2:-0}}"
INDEX_BUDGET_MIB="${INDEX_BUDGET_MIB:-64}"
INDEX_BOUND="${INDEX_BOUND:-1}"
SHORT_IDX_SKIP="${SHORT_IDX_SKIP:-1}"
KV_NORM_STORE="${KV_NORM_STORE:-1}"
KV_SKIP_CLEAN_SYNC="${KV_SKIP_CLEAN_SYNC:-1}"
ROUTER_GROUP_ROT="${ROUTER_GROUP_ROT:-1}"
X3LD_EPI="${X3LD_EPI:-1}"
ATTN_SPLIT_ROWS="${ATTN_SPLIT_ROWS:-}"
ATTN_SPLIT_SWA_ROWS="${ATTN_SPLIT_SWA_ROWS:-}"
DRAFT_ATTN_SPLIT_ROWS="${DRAFT_ATTN_SPLIT_ROWS:-5}"
MHC_PFDEC="${MHC_PFDEC:-17}"
COEF_LATE="${COEF_LATE:-${TF_DSV41_COEF_LATE:-1}}"
LIN2="${LIN2:-1}"
LIN2_CLUSTER="${LIN2_CLUSTER:-1}"
ROUND_GRAPH="${ROUND_GRAPH:-split,gate}"
ROUND_GRAPH_HEAD="${ROUND_GRAPH_HEAD:-}"
CALIB="${CALIB:-zig}"
DEPTH_JOINT="${DEPTH_JOINT:-2}"
DEPTH_HOST_MS="${DEPTH_HOST_MS:-0.5}"
DEPTH_FAIR="${DEPTH_FAIR:-0.0}"
ROCE_CHUNKED_KB="${ROCE_CHUNKED_KB:-0}"
SAMPLED_CAL="${SAMPLED_CAL:-1}"
SAMP_BATCH="${SAMP_BATCH:-1}"
DRAFT_BATCH_PROJ="${DRAFT_BATCH_PROJ:-1}"
if [[ -z "${DRAFT_CHAIN+x}" ]]; then
  if [[ "$PARALLEL" == 1 ]]; then DRAFT_CHAIN=0; else DRAFT_CHAIN=1; fi
fi
if [[ -z "${DRAFT_CHAIN_CUDA+x}" ]]; then
  if [[ "$PARALLEL" == 1 ]]; then DRAFT_CHAIN_CUDA=0; else DRAFT_CHAIN_CUDA=1; fi
fi
MARGIN_CAL="${MARGIN_CAL:-1}"
NUCLEUS="${NUCLEUS:-64}"
DRAFT_OVERLAP="${DRAFT_OVERLAP:-1}"
DRAFT_CAPTURE="${DRAFT_CAPTURE:-1}"
SPEC_NUCLEUS="${SPEC_NUCLEUS:-1}"
DRAFT_PLAIN_STREAMS="${DRAFT_PLAIN_STREAMS:-0}"
PLAIN_CONF_MAX="${PLAIN_CONF_MAX:-0.52}"
PF_KEEP_WS="${PF_KEEP_WS:-0}"
if [[ -z "${ADAPT_BYPASS+x}" ]]; then
  if [[ -z "$EXPERT_TOPP" ]]; then ADAPT_BYPASS=4; else ADAPT_BYPASS=0; fi
fi
DRAFT_TEMP_SCALE="${DRAFT_TEMP_SCALE:-0.7}"
DRAFT_TEMP_ADAPT="${DRAFT_TEMP_ADAPT:-1}"
HYBRID_SPARK="${HYBRID_SPARK:-1}"
MARKOV_FP8="${MARKOV_FP8:-1}"
COPY_DRAFTER="${COPY_DRAFTER:-1}"
COPY_FIRST="${COPY_FIRST:-1}"
LOOKUP="${LOOKUP:-1}"
LOOKUP_MIN="${LOOKUP_MIN:-4}"
LOOKUP_MAX_ROWS="${LOOKUP_MAX_ROWS:-${TF_DSV41_MAX_ROWS:-}}"
PREDICTION="${PREDICTION:-1}"
PREDICTION_MAX="${PREDICTION_MAX:-65536}"
VISION="${VISION:-1}"
# 0: run dsv41-vision on head; 1: always on worker over CX7 (default); auto: place on worker when >= VISION_AUTO_MARGIN_GIB freer
VISION_ON_WORKER="${VISION_ON_WORKER:-1}"
VISION_AUTO_MARGIN_GIB="${VISION_AUTO_MARGIN_GIB:-1.0}"
VISION_WARMUP="${VISION_WARMUP:-0}"
VISION_ADAPTIVE_TOKENS="${VISION_ADAPTIVE_TOKENS:-0}"
VISION_PORT="${VISION_PORT:-18950}"
VISION_ADDR="${VISION_ADDR:-}"
VISION_MAX_IMAGES="${VISION_MAX_IMAGES:-50}"
VISION_MAX_ROWS="${VISION_MAX_ROWS:-40000}"
VISION_CONTAINER="${VISION_CONTAINER:-dsv41-vision}"
VISION_MALLOC_TUNING="${VISION_MALLOC_TUNING:-1}"
# Engine host/device memory reclaim defaults (zero speed/quality loss; all overridable):
#   ENGINE_MALLOC_TUNING=1 : glibc MALLOC_* on engine containers so ~1.4 GiB boot scratch returns to Linux
#   ARENA=pack             : pack permanent boot GPU buffers into 1 contiguous mapping (2 MiB slack vs ~3600 cuMemAlloc)
#   EX_STACKS=1            : read routed+shared expert suh/svh stacks in place (~0.45 GiB saved)
#   STREAM_LAZY=1          : allocate 256 MiB 1M-ctx stream top-k scratch only while streaming prefills run
#   ENGINE_NCCL_TRIM=1     : cap NCCL from 128 NET/IB connections (1.15 GiB shmem) to 8 (4 ch x 2 MiB); Simple proto under RoCE
ENGINE_MALLOC_TUNING="${ENGINE_MALLOC_TUNING:-1}"
ENGINE_NCCL_TRIM="${ENGINE_NCCL_TRIM:-1}"
ARENA="${ARENA:-${TF_DSV41_ARENA:-pack}}"
EX_STACKS="${EX_STACKS:-${TF_DSV41_EX_STACKS:-1}}"
STREAM_LAZY="${STREAM_LAZY:-${TF_DSV41_STREAM_LAZY:-1}}"
VISION_EMBED_CACHE_MIB="${VISION_EMBED_CACHE_MIB:-0}"
_VISION_IDLE_UNLOAD_EXPLICIT=0
[[ -n "${VISION_IDLE_UNLOAD_S:-}" ]] && _VISION_IDLE_UNLOAD_EXPLICIT=1
VISION_IDLE_UNLOAD_S="${VISION_IDLE_UNLOAD_S:-$([[ "$VISION_ON_WORKER" == 1 ]] && echo 60 || echo 0)}"
VISION_WAIT="${VISION_WAIT:-300}"
SECCOMP_IO_URING="${SECCOMP_IO_URING:-1}"
# spark-attic (https://github.com/bertholomus/spark-attic): lend unused GB10 display carveout to KV pool.
#   auto : enable per rank where atticd is ready with free carveout memory (default)
#   1    : require spark-attic on both ranks (fail fast if atticd is unavailable)
#   0    : disable display carveout
SPARK_ATTIC="${SPARK_ATTIC:-auto}"
SPARK_ATTIC_SOCKET="${SPARK_ATTIC_SOCKET:-/run/spark-attic/attic.sock}"
SPARK_ATTIC_KEY_FILE="${SPARK_ATTIC_KEY_FILE:-/etc/spark-attic/key}"
SPARK_ATTIC_STATUS_FILE="${SPARK_ATTIC_STATUS_FILE:-/run/spark-attic/status.json}"
SPARK_ATTIC_MIB="${SPARK_ATTIC_MIB:-auto}"
SPARK_ATTIC_MAX_MIB="${SPARK_ATTIC_MAX_MIB:-2044}"
FLOOR_GIB="${FLOOR_GIB:-3.5}"
FLOOR_HARD_GIB="${FLOOR_HARD_GIB:-2.0}"
SERVE_DIP_GIB="${SERVE_DIP_GIB:-2.0}"
_PF_WS_FLOOR_EXPLICIT=0
[[ -n "${PF_WS_FLOOR_GIB:-${TF_DSV41_PF_WS_FLOOR_GIB:-}}" ]] && _PF_WS_FLOOR_EXPLICIT=1
PF_WS_FLOOR_GIB="${PF_WS_FLOOR_GIB:-${TF_DSV41_PF_WS_FLOOR_GIB:-}}"
_GRAPH_FLOOR_EXPLICIT=0
[[ -n "${GRAPH_FLOOR_GIB:-${TF_DSV41_GRAPH_FLOOR_GIB:-}}" ]] && _GRAPH_FLOOR_EXPLICIT=1
GRAPH_FLOOR_GIB="${GRAPH_FLOOR_GIB:-${TF_DSV41_GRAPH_FLOOR_GIB:-}}"
# Optional reserve for memory that grows once after startup (graphs, host programs, Engram cache, held sessions). Unset: engine default (0).
POST_BOOT_GIB="${POST_BOOT_GIB:-${TF_DSV41_POST_BOOT_GIB:-}}"
PLAN_TIMEOUT="${PLAN_TIMEOUT:-1800}"
STALL_EXIT_S="${STALL_EXIT_S:-300}"

# ---------------------------------------------------------------- files & directories
HF_CACHE="${HF_CACHE:-${HF_HOME:-$HOME/.cache/huggingface}}"
NFS_PATH="${NFS_PATH:-$HF_CACHE}"
NFS_SERVER="${NFS_SERVER:-}"
NFS_VOLUME="${NFS_VOLUME:-dsv41-1017-exl3-hf}"
HEAD_NFS_SERVER="${HEAD_NFS_SERVER:-}"
HEAD_NFS_VOLUME="${HEAD_NFS_VOLUME:-dsv41-hf-head}"

CACHE_ROOT="${CACHE_ROOT:-$HOME/.cache/dsv41-tensorfold}"
HEAD_ENGRAM_DIR="${HEAD_ENGRAM_DIR:-$CACHE_ROOT/engram-${ENGRAM_REVISION:0:8}-r0}"
WORKER_ENGRAM_DIR="${WORKER_ENGRAM_DIR:-\$HOME/.cache/dsv41-tensorfold/engram-${ENGRAM_REVISION:0:8}-r1}"
# Shared across DERISKED=0 and DERISKED=1 (token map, RoPE tables, Triton AOT cubins, CUDA JIT & digest caches are identical)
ASSETS_FAMILY="${ASSETS_FAMILY:-dsv41-1214}"
ASSETS_DIR="${ASSETS_DIR:-$CACHE_ROOT/assets-${ASSETS_FAMILY}-ctx${CONTEXT}}"
WORKER_ASSETS_DIR="${WORKER_ASSETS_DIR:-\$HOME/.cache/dsv41-tensorfold/assets-${ASSETS_FAMILY}-ctx${CONTEXT}}"
# Per-checkpoint (weights-dependent prepared tensors & KV session snapshots stay strictly isolated per MODEL_NAME)
PREPARED_DIR="${PREPARED_DIR:-$CACHE_ROOT/prepared-${MODEL_NAME}}"
WORKER_PREPARED_DIR="${WORKER_PREPARED_DIR:-\$HOME/.cache/dsv41-tensorfold/prepared-${MODEL_NAME}}"
PREPARED_ONLY="${PREPARED_ONLY:-0}" # 1: boot from verified prepared images + manifest.json without raw checkpoint shards
PREPARED_KEY="${PREPARED_KEY:-}"    # optional 64-hex key selector when PREPARED_DIR holds multiple prepared keys
# Unencrypted direct fabric sync over the point-to-point CX7 DAC link (1 = fast direct rsync/TCP on FABRIC_PEER; 0 = SSH)
UNENCRYPTED_FABRIC_SYNC="${UNENCRYPTED_FABRIC_SYNC:-1}"
FABRIC_SYNC_PORT="${FABRIC_SYNC_PORT:-18730}"
SESSIONS_DIR="${SESSIONS_DIR:-$CACHE_ROOT/sessions-${MODEL_NAME}}"
WORKER_SESSIONS_DIR="${WORKER_SESSIONS_DIR:-\$HOME/.cache/dsv41-tensorfold/sessions-${MODEL_NAME}}"
RUNTIME_CACHE_DIR="${RUNTIME_CACHE_DIR:-$CACHE_ROOT/cache-${ASSETS_FAMILY}}"
WORKER_RUNTIME_CACHE_DIR="${WORKER_RUNTIME_CACHE_DIR:-\$HOME/.cache/dsv41-tensorfold/cache-${ASSETS_FAMILY}}"

STATE_DIR="${STATE_DIR:-$HOME/.local/state/dsv41-tensorfold}"
LOG_DIR="${LOG_DIR:-$CACHE_ROOT/logs}"
LOG_KEEP="${LOG_KEEP:-10}"
LOG_MAX_SIZE="${LOG_MAX_SIZE-100m}"
LOG_MAX_FILE="${LOG_MAX_FILE:-3}"
HF_HUB_OFFLINE="${HF_HUB_OFFLINE:-1}"

# ---------------------------------------------------------------- memory guards
MIN_AVAIL_GIB="${MIN_AVAIL_GIB:-110}"
MIN_AVAIL_WAIT_S="${MIN_AVAIL_WAIT_S:-120}"
MEMGUARD_GIB="${MEMGUARD_GIB:-1.0}"
MEMGUARD_HOLD_S="${MEMGUARD_HOLD_S:-4}"
MEMGUARD_HARD_GIB="${MEMGUARD_HARD_GIB:-0.65}"

# See serve_knobs.prefillRows. Validate before a restart can stop either rank.
# Keep stop.sh usable even if a value in local.sh needs correcting.
# Validate optional finite non-negative GiB values before a restart can stop either rank.
check_nonneg_finite_gib() {
  local name=$1 val=$2 max=${3:-17179869183}
  [[ -z "$val" ]] && return 0
  [[ "$val" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "$name must be a non-negative number, not $val"
  LC_ALL=C awk -v v="$val" -v m="$max" 'BEGIN { exit !(v + 0 == v + 0 && v >= 0 && v <= m) }' \
    || die "$name must be a finite number from 0 to $max, not $val"
}

check_nonneg_int_range() {
  local name=$1 val=$2 max=$3 max_digits=${#3}
  [[ -z "$val" ]] && return 0
  [[ "$val" =~ ^(0|[1-9][0-9]*)$ ]] && (( ${#val} <= max_digits && val <= max )) \
    || die "$name must be an integer from 0 to $max, not $val"
}

# Derive safe runtime floors when unset so lowering FLOOR_HARD_GIB to 2.0 does not drag graph/workspace
# floors down onto MEMGUARD_GIB, while preserving explicit overrides (including higher hard/workspace floors).
resolve_runtime_floors() {
  local hard=2.0 ws
  if [[ "$FLOOR_HARD_GIB" =~ ^[0-9]+(\.[0-9]+)?$ ]] && LC_ALL=C awk -v v="$FLOOR_HARD_GIB" 'BEGIN { exit !(v + 0 == v + 0 && v >= 0) }'; then
    hard=$FLOOR_HARD_GIB
  fi
  if [[ -z "$PF_WS_FLOOR_GIB" ]]; then
    PF_WS_FLOOR_GIB=$(LC_ALL=C awk -v h="$hard" 'BEGIN {
      v = (h > 3.2 ? h : 3.2)
      if (v == int(v)) printf "%.1f", v; else printf "%.10g", v
    }')
  fi
  ws=3.2
  if [[ "$PF_WS_FLOOR_GIB" =~ ^[0-9]+(\.[0-9]+)?$ ]] && LC_ALL=C awk -v v="$PF_WS_FLOOR_GIB" 'BEGIN { exit !(v + 0 == v + 0 && v >= 0) }'; then
    ws=$PF_WS_FLOOR_GIB
  fi
  if [[ -z "$GRAPH_FLOOR_GIB" ]]; then
    GRAPH_FLOOR_GIB=$(LC_ALL=C awk -v h="$hard" -v w="$ws" 'BEGIN {
      a = h + 0.0625
      b = w + 0.125
      v = 3.5
      if (a > v) v = a
      if (b > v) v = b
      if (v == int(v)) printf "%.1f", v; else printf "%.10g", v
    }')
  fi
}

check_runtime_memory_knobs() {
  check_nonneg_finite_gib FLOOR_GIB "$FLOOR_GIB"
  check_nonneg_finite_gib FLOOR_HARD_GIB "$FLOOR_HARD_GIB"
  check_nonneg_finite_gib SERVE_DIP_GIB "$SERVE_DIP_GIB"
  check_nonneg_finite_gib POST_BOOT_GIB "$POST_BOOT_GIB"
  check_nonneg_finite_gib SESSION_RESIDENT_GIB "$SESSION_RESIDENT_GIB"
  check_nonneg_finite_gib PF_WS_FLOOR_GIB "$PF_WS_FLOOR_GIB"
  check_nonneg_finite_gib GRAPH_FLOOR_GIB "$GRAPH_FLOOR_GIB"
  LC_ALL=C awk -v h="$FLOOR_HARD_GIB" -v f="$FLOOR_GIB" 'BEGIN { exit !(h > 0 && h <= f) }' \
    || die "FLOOR_HARD_GIB ($FLOOR_HARD_GIB) must be > 0 and <= FLOOR_GIB ($FLOOR_GIB)"
  check_nonneg_int_range GRAPHS_MAX "$GRAPHS_MAX" 2147483647
  check_nonneg_int_range PROGRAMS_MAX "$PROGRAMS_MAX" 4294967295
  check_nonneg_int_range DRAFT_GRAPHS_MAX "$DRAFT_GRAPHS_MAX" 4294967295
  resolve_runtime_floors
  if (( _PF_WS_FLOOR_EXPLICIT )) && LC_ALL=C awk -v w="$PF_WS_FLOOR_GIB" -v h="$FLOOR_HARD_GIB" 'BEGIN { exit !(w < h) }'; then
    warn "PF_WS_FLOOR_GIB=$PF_WS_FLOOR_GIB is below FLOOR_HARD_GIB=$FLOOR_HARD_GIB"
  fi
  if (( _GRAPH_FLOOR_EXPLICIT )); then
    local derived
    derived=$(LC_ALL=C awk -v h="$FLOOR_HARD_GIB" -v w="$PF_WS_FLOOR_GIB" 'BEGIN {
      a = h + 0.0625; b = w + 0.125; v = (a > b ? a : b)
      if (v == int(v)) printf "%.1f", v; else printf "%.10g", v
    }')
    if LC_ALL=C awk -v g="$GRAPH_FLOOR_GIB" -v d="$derived" 'BEGIN { exit !(g < d) }'; then
      warn "GRAPH_FLOOR_GIB=$GRAPH_FLOOR_GIB is below the derived capture floor (${derived} GiB from FLOOR_HARD_GIB=$FLOOR_HARD_GIB, PF_WS_FLOOR_GIB=$PF_WS_FLOOR_GIB)"
    fi
  fi
  if [[ "$MEMGUARD_GIB" =~ ^[0-9]+(\.[0-9]+)?$ ]] && LC_ALL=C awk -v g="$GRAPH_FLOOR_GIB" -v m="$MEMGUARD_GIB" 'BEGIN { exit !(m > 0 && g <= m) }'; then
    warn "GRAPH_FLOOR_GIB=$GRAPH_FLOOR_GIB is at or below MEMGUARD_GIB=$MEMGUARD_GIB; graph captures may trip memguard"
  fi
}

check_prefill_rows() {
  local v name
  for name in PREFILL_ROWS PREFILL_CHUNK; do
    v="${!name:-}"
    [[ -n "$v" ]] || continue
    if [[ "${PF_8K:-0}" == 1 ]]; then
      [[ "$v" == 8064 ]] || die "PF_8K=1 requires $name unset or 8064"
    elif [[ "${PF_4K:-0}" == 1 ]]; then
      [[ "$v" == 4096 ]] || die "PF_4K=1 requires $name unset or 4096"
    elif ! [[ "$v" =~ ^[1-9][0-9]{1,3}$ ]] || \
         (( v < 32 || v > 2048 || v % 16 != 0 )); then
      die "$name must be a multiple of 16 from 32 to 2048 (4096 with PF_4K=1, 8064 with PF_8K=1)"
    fi
  done
}

# 4M Turbo shared engine env vars passed to both ranks AND to tf-dsv41-assets aot-needs.
# Every TF_DSV41_* name here is strictly verified against zig/src/platform/environment*.zig.
dsv41_engine_env() {
  local -n _out=$1
  resolve_runtime_floors
  _out=(
    "TF_EXPERIMENTAL=deepseek"
    "TF_TP_WORLD=$TP"
    "TF_COMM_BACKEND=$COMM_BACKEND"
    "TF_DSV41_ASSETS=/assets"
    "TF_DSV41_ENGRAM_DIR=/engram"
    "TF_DSV41_PREPARED=/prepared"
    $( [[ "$PREPARED_ONLY" == 1 ]] && echo "TF_DSV41_PREPARED_ONLY=1" || echo "TF_DSV41_PREPARED_WRITE=1" )
    "TF_DSV41_CONTEXT=$CONTEXT"
    "TF_DSV41_POOL_TOKENS=$POOL_TOKENS"
    "TF_DSV41_SLOTS=$PARALLEL"
    "TF_DSV41_ROWS_CAP=${ROWS_CAP:-64}"
    "TF_DSV41_DRAFTS=$DRAFTS"
    "TF_DSV41_SLOT_DRAFTS=$DRAFTS"
    "TF_DSV41_SPEC_DRAFT=$DRAFTS"
    "TF_DSV41_DRAFT_GRAPHS=$DRAFTS"
    "TF_DSV41_GRAPHS=$GRAPHS"
    "TF_DSV41_R1=$R1"
    "TF_DSV41_OWN_PREFILL=$OWN_PREFILL"
    "TF_DSV41_SAMPLING=1"
    "TF_DSV41_KV_SPLIT=$KV_SPLIT"
    "TF_DSV41_KV_SPLIT_COMPACT=${KV_SPLIT_COMPACT:-1}"
    "TF_DSV41_KV_SPLIT_EARLY=${KV_SPLIT_EARLY:-0}"
    "TF_DSV41_KV_MIRROR=${KV_MIRROR:-16384}"
    "TF_DSV41_SPEC_NUCLEUS=${SPEC_NUCLEUS:-1}"
    "TF_DSV41_DRAFT_PLAIN_STREAMS=${DRAFT_PLAIN_STREAMS:-0}"
    "TF_DSV41_PLAIN_CONF_MAX=${PLAIN_CONF_MAX:-0.52}"
    "TF_DSV41_KV_SPLIT_HISTORY=${KV_SPLIT_HISTORY:-1}"
    "TF_DSV41_KV_SPLIT_DEDUP=${KV_SPLIT_DEDUP:-1}"
    "TF_DSV41_KV_SPLIT_UNION_MIB=${KV_SPLIT_UNION_MIB:-256}"
    "TF_DSV41_FORMS_INPLACE=$FORMS_INPLACE"
    "TF_DSV41_FLOAT_LINEAR=1"
    "TF_DSV41_IMAGES=$IMAGES_MODE"
    "TF_DSV41_BIAS_VL=1"
    "TF_DSV41_GRAMMAR=$GRAMMAR"
    "TENSORFOLD_TOOL_GRAMMAR=$TOOL_GRAMMAR"
    "TF_DSV41_SESSIONS=$SESSIONS"
    "TF_DSV41_SESSION_SLOTS=$SESSION_SLOTS"
    "TF_DSV41_SESSION_RAM_MIB=$SESSION_RAM_MIB"
    "TF_DSV41_SESSION_MARKS=$SESSION_MARKS"
    "TF_DSV41_SESSION_REWIND=$SESSION_REWIND"
    "TF_DSV41_CUDA_FUSE_DEC=$CUDA_FUSE_DEC"
    "TF_DSV41_PREFILL_PIECES=${PREFILL_PIECES:-1}"
    "TF_DSV41_SHORT_JOIN=${SHORT_JOIN:-1}"
    "TF_DSV41_PIECE_RUNS=${PIECE_RUNS:-0}"
    "TF_DSV41_REPLAY_RUNS=${REPLAY_RUNS:-0}"
    "TF_DSV41_TAIL_JOIN=${TAIL_JOIN:-1}"
    "TF_DSV41_JOIN_DRAFTS=${JOIN_DRAFTS:-1}"
    "TF_DSV41_ENGRAM_GATE=${ENGRAM_GATE:-1}"
    "TF_DSV41_ENGRAM_WARM=${ENGRAM_WARM:-1}"
    "TF_DSV41_ENGRAM_AIO=${ENGRAM_AIO:-1}"
    "TF_DSV41_ENGRAM_REAP_BATCH=${ENGRAM_REAP_BATCH:-1}"
    "TF_DSV41_ENGRAM_PREFETCH=${ENGRAM_PREFETCH:-1}"
    "TF_DSV41_ENGRAM_CACHE=${ENGRAM_CACHE:-524288}"
    "TF_DSV41_L2PF=${L2PF:-1}"
    "TF_DSV41_L2PF_MB=${L2PF_MB:-12}"
    "TF_DSV41_L2PF_PACE_GBPS=${L2PF_PACE_GBPS:-150}"
    "TF_DSV41_PREFETCH_AHEAD=${PREFETCH_AHEAD:-1}"
    "TF_DSV41_PREFILL=${PREFILL_MODE:-replay}"
    "TF_DSV41_PF_DENSE=${PF_DENSE:-fused}"
    "TF_DSV41_PF_DENSE_TABLE=${PF_DENSE_TABLE:-/opt/tensorfold/share/pfdense-table.json}"
    "TF_DSV41_GM_V2=${GM_V2:-1}"
    "TF_DSV41_GM_V3=${GM_V3:-1}"
    "TF_DSV41_PF_OVERLAP=${PF_OVERLAP:-0}"
    "TF_DSV41_PF_TBO=${PF_TBO:-0}"
    "TF_DSV41_BRANCHES=${BRANCHES:-1}"
    "TF_DSV41_X3LD_EPI=${X3LD_EPI:-1}"
    "TF_DSV41_ROUTER_SK=${ROUTER_SK:-0}"
    "TF_DSV41_X3LD_GU_SK=${X3LD_GU_SK:-0}"
    "TF_DSV41_INDEX_BUDGET_MIB=${INDEX_BUDGET_MIB:-64}"
    "TF_DSV41_INDEX_BOUND=${INDEX_BOUND:-1}"
    "TF_DSV41_IDX_SPLIT=${IDX_SPLIT:-1}"
    "TF_DSV41_IDX_IOTA=${IDX_IOTA:-1}"
    "TF_DSV41_ROT_FOLD=${ROT_FOLD:-3}"
    "TF_DSV41_PF_SCRATCH_ALIAS=${PF_SCRATCH_ALIAS:-1}"
    "TF_DSV41_PF_WS_SHARE=${PF_WS_SHARE:-1}"
    "TF_DSV41_PF_KEEP_WS=${PF_KEEP_WS:-0}"
    "TF_DSV41_STREAM_RB=${STREAM_RB:-4}"
    "TF_DSV41_KV_NORM_STORE=${KV_NORM_STORE:-1}"
    "TF_DSV41_KV_SKIP_CLEAN_SYNC=${KV_SKIP_CLEAN_SYNC:-1}"
    "TF_DSV41_ROUTER_GROUP_ROT=${ROUTER_GROUP_ROT:-1}"
    "TF_DSV41_MHC_DEFER=1"
    "TF_DSV41_MHC_DEFER_AT=${MHC_DEFER_AT:-exchange}"
    "TF_DSV41_MHC_PFDEC=${MHC_PFDEC:-17}"
    "TF_DSV41_LIN2=${LIN2:-1}"
    "TF_DSV41_LIN2_CLUSTER=${LIN2_CLUSTER:-1}"
    "TF_DSV41_ROUND_GRAPH=${ROUND_GRAPH:-split,gate}"
    "TF_DSV41_CALIB=${CALIB:-zig}"
    "TF_DSV41_CALIB_DIR=/cache/calib-zig"
    "TF_DSV41_SAMPLED_CAL=${SAMPLED_CAL:-1}"
    "TF_DSV41_SAMP_BATCH=${SAMP_BATCH:-1}"
    "TF_DSV41_DRAFT_BATCH_PROJ=${DRAFT_BATCH_PROJ:-1}"
    "TF_DSV41_DRAFT_CHAIN=${DRAFT_CHAIN:-1}"
    "TF_DSV41_DRAFT_OVERLAP=${DRAFT_OVERLAP:-1}"
    "TF_DSV41_DRAFT_CAPTURE=${DRAFT_CAPTURE:-1}"
    "TF_DSV41_DRAFT_TIMED=${DRAFT_TIMED:-1}"
    "TF_DSV41_DRAFT_TEMP_ADAPT=${DRAFT_TEMP_ADAPT:-1}"
    "TF_DSV41_HYBRID_SPARK=${HYBRID_SPARK:-1}"
    "TF_DSV41_HYBRID_MAX_ROWS=${HYBRID_MAX_ROWS:-64}"
    "TF_DSV41_HYBRID_CONTAINS=${HYBRID_CONTAINS:-1}"
    "TF_DSV41_COPY_DRAFTER=${COPY_DRAFTER:-1}"
    "TF_DSV41_COPY_SKIP_DRAFT=${COPY_SKIP_DRAFT:-1}"
    "TF_DSV41_DEPTH_JOINT=${DEPTH_JOINT:-2}"
    "TF_DSV41_FORESPARK=${FORESPARK:-1}"
    "TF_DSV41_LOOKUP=${LOOKUP:-1}"
    "TF_DSV41_LOOKUP_PLAN=${LOOKUP_PLAN:-1}"
    "TF_DSV41_PREDICTION=${PREDICTION:-1}"
    "TF_DSV41_GREEDY_GPU=1"
    "TF_DSV41_SCHEMA_PROMPT=1"
    "TF_DSV41_GRAPH_FLOOR=${GRAPH_FLOOR:-hold}"
    "TF_DSV41_FLOOR_GIB=$FLOOR_GIB"
    "TF_DSV41_FLOOR_HARD_GIB=$FLOOR_HARD_GIB"
    "TF_DSV41_STALL_EXIT_S=$STALL_EXIT_S"
    "TF_TP_MAILBOX_MAX_KB=1024"
    "TF_TP_PLAN_LINK=rdma"
    "TF_TP_PLAN_PIN=${PLAN_PIN:-auto}"
    "TF_TP_PLAN_TIMEOUT=$PLAN_TIMEOUT"
    "TF_TP_ROCE_FAST=1"
    "TF_TP_ROCE_POLLERS=1"
    "TF_TP_ROCE_STAGGER_NS=150"
    "TF_TP_ROCE_CPU=${ROCE_CPU:-${TF_TP_ROCE_CPU:-auto}}"
    "TF_TP_ROCE_BULK=${ROCE_BULK:-1}"
    "TF_TP_KERNEL_IMAGE=/opt/tensorfold/share/tp_mailbox.fatbin"
    "TF_CUDA_HOST_WFE=${CUDA_HOST_WFE:-1}"
    "TF_DRAIN_S=20"
    "TF_SSE_KEEPALIVE_S=15"
    "NCCL_CUMEM_ENABLE=0"
    "NCCL_CUMEM_HOST_ENABLE=0"
    "HF_HUB_OFFLINE=$HF_HUB_OFFLINE"
  )
  # 4M Turbo PF_8K prefill acceleration knobs
  [[ -z "$PREPARED_KEY" ]] || _out+=("TF_DSV41_PREPARED_KEY=$PREPARED_KEY")
  if [[ "$SESSION_DISK" == 1 ]]; then
    _out+=(
      "TF_DSV41_SESSION_DISK=/sessions"
      "TF_DSV41_SESSION_DISK_GIB=$SESSION_DISK_GIB"
      "TF_DSV41_SESSION_DISK_MIN=1024"
    )
  fi
  [[ -z "$SESSION_SKIP_COVERED" ]] || _out+=("TF_DSV41_SESSION_SKIP_COVERED=$SESSION_SKIP_COVERED")
  [[ -z "$SESSION_DELTA" ]] || _out+=("TF_DSV41_SESSION_DELTA=$SESSION_DELTA")
  [[ -z "$MHC_PROJ_DEFER" ]] || _out+=("TF_DSV41_MHC_PROJ_DEFER=$MHC_PROJ_DEFER")
  [[ -z "$MHC_PROJ_MIN_ROWS" ]] || _out+=("TF_DSV41_MHC_PROJ_MIN_ROWS=$MHC_PROJ_MIN_ROWS")
  [[ -z "${COEF_LATE:-}" ]] || _out+=("TF_DSV41_COEF_LATE=$COEF_LATE")
  [[ "${GM_GU2:-0}" != "1" ]] || _out+=("TF_DSV41_GM_GU2=1")
  [[ "${PF_8K:-0}" != "1" ]] || _out+=("TF_DSV41_PF_8K=1" "TF_DSV41_PF_8K_MEMORY_OK=1")
  [[ "${PF_4K:-0}" != "1" ]] || _out+=("TF_DSV41_PF_4K=1" "TF_DSV41_PF_4K_MEMORY_OK=1")
  [[ -z "${PREFILL_CHUNK:-}" ]] || _out+=("TF_DSV41_PREFILL_CHUNK=$PREFILL_CHUNK")
  [[ -z "${PREFILL_ROWS:-}" ]] || _out+=("TF_DSV41_PREFILL_ROWS=$PREFILL_ROWS")
  [[ -z "${PREFILL_DECODE_ROWS:-}" ]] || _out+=("TF_DSV41_PREFILL_DECODE_ROWS=$PREFILL_DECODE_ROWS")
  [[ -z "${RG_TC:-}" ]] || _out+=("TF_DSV41_RG_TC=$RG_TC")
  [[ -z "${GM_FP8:-}" ]] || _out+=("TF_DSV41_GM_FP8=$GM_FP8")
  [[ -z "${GM_FP8_V2:-}" ]] || _out+=("TF_DSV41_GM_FP8_V2=$GM_FP8_V2")
  [[ -z "${ATTN_PF_CUDA:-}" ]] || _out+=("TF_DSV41_ATTN_PF_CUDA=$ATTN_PF_CUDA")
  [[ -z "${MHC_PF_FUSED:-}" ]] || _out+=("TF_DSV41_MHC_PF_FUSED=$MHC_PF_FUSED")
  [[ -z "${MHC_PF_SPLIT:-}" ]] || _out+=("TF_DSV41_MHC_PF_SPLIT=$MHC_PF_SPLIT")
  [[ -z "${MHC_PF_FP8_COMM:-}" ]] || _out+=("TF_DSV41_MHC_PF_FP8_COMM=$MHC_PF_FP8_COMM")
  [[ -z "${PF_DENSE_FP8:-}" ]] || _out+=("TF_DSV41_PF_DENSE_FP8=$PF_DENSE_FP8")
  # 4M Turbo decode & scheduler tuning knobs
  [[ -z "${ATTN_SPLIT_P2:-}" ]] || _out+=("TF_DSV41_ATTN_SPLIT_P2=$ATTN_SPLIT_P2")
  [[ -z "${ATTN_SPLIT_ROWS:-}" ]] || _out+=("TF_DSV41_ATTN_SPLIT_ROWS=$ATTN_SPLIT_ROWS")
  [[ -z "${ATTN_SPLIT_SWA_ROWS:-}" ]] || _out+=("TF_DSV41_ATTN_SPLIT_SWA_ROWS=$ATTN_SPLIT_SWA_ROWS")
  [[ -z "${DRAFT_ATTN_SPLIT_ROWS:-}" ]] || _out+=("TF_DSV41_DRAFT_ATTN_SPLIT_ROWS=$DRAFT_ATTN_SPLIT_ROWS")
  [[ -z "${DRAFT_TEMP_SCALE:-}" ]] || _out+=("TF_DSV41_DRAFT_TEMP_SCALE=$DRAFT_TEMP_SCALE")
  [[ -z "${DEPTH_HOST_MS:-}" ]] || _out+=("TF_DSV41_DEPTH_HOST_MS=$DEPTH_HOST_MS")
  [[ -z "${DEPTH_FAIR:-}" ]] || _out+=("TF_DSV41_DEPTH_FAIR=$DEPTH_FAIR")
  [[ -z "${BRANCHES_PRIO:-}" ]] || _out+=("TF_DSV41_BRANCHES_PRIO=$BRANCHES_PRIO")
  [[ -z "${CODE_ACCEPT:-}" ]] || _out+=("TF_DSV41_CODE_ACCEPT=$CODE_ACCEPT")
  [[ -z "${ATTN_SWA_DIRECT:-}" ]] || _out+=("TF_DSV41_ATTN_SWA_DIRECT=$ATTN_SWA_DIRECT")
  [[ -z "${ENGRAM_POLL:-}" ]] || _out+=("TF_DSV41_ENGRAM_POLL=$ENGRAM_POLL")
  [[ -z "${BATCH_SHORT:-}" ]] || _out+=("TF_DSV41_BATCH_SHORT=$BATCH_SHORT")
  [[ -z "${PREFILL_CONCURRENT:-}" ]] || _out+=("TF_DSV41_PREFILL_CONCURRENT=$PREFILL_CONCURRENT")
  # Mia multi-agent fairness & memory knobs
  [[ -z "${PREFILL_SHARE:-}" ]] || _out+=("TF_DSV41_PREFILL_SHARE=$PREFILL_SHARE")
  [[ -z "${PREFILL_OLDEST_PCT:-}" ]] || _out+=("TF_DSV41_PREFILL_OLDEST_PCT=$PREFILL_OLDEST_PCT")
  [[ -z "${SERVE_DIP_GIB:-}" ]] || _out+=("TF_DSV41_SERVE_DIP_GIB=$SERVE_DIP_GIB")
  [[ -z "${POST_BOOT_GIB:-}" ]] || _out+=("TF_DSV41_POST_BOOT_GIB=$POST_BOOT_GIB")
  [[ -z "${SESSION_RESIDENT_GIB:-}" ]] || _out+=("TF_DSV41_SESSION_RESIDENT_GIB=$SESSION_RESIDENT_GIB")
  [[ -z "${PF_WS_FLOOR_GIB:-}" ]] || _out+=("TF_DSV41_PF_WS_FLOOR_GIB=$PF_WS_FLOOR_GIB")
  [[ -z "${GRAPH_FLOOR_GIB:-}" ]] || _out+=("TF_DSV41_GRAPH_FLOOR_GIB=$GRAPH_FLOOR_GIB")
  [[ -z "${GRAPHS_MAX:-}" ]] || _out+=("TF_DSV41_GRAPHS_MAX=$GRAPHS_MAX")
  [[ -z "${PROGRAMS_MAX:-}" ]] || _out+=("TF_DSV41_PROGRAMS_MAX=$PROGRAMS_MAX")
  [[ -z "${DRAFT_GRAPHS_MAX:-}" ]] || _out+=("TF_DSV41_DRAFT_GRAPHS_MAX=$DRAFT_GRAPHS_MAX")
  [[ -z "${LOOKUP_MAX_ROWS:-}" ]] || _out+=("TF_DSV41_MAX_ROWS=$LOOKUP_MAX_ROWS")
  [[ -z "${EXPERT_TOPP:-}" ]] || _out+=("TF_DSV41_EXPERT_TOPP=$EXPERT_TOPP")
  [[ -z "${NUCLEUS:-}" ]] || _out+=("TF_DSV41_NUCLEUS=$NUCLEUS")
  [[ "${ROCE_CHUNKED_KB:-0}" == 0 ]] || _out+=("TF_TP_ROCE_CHUNKED_KB=$ROCE_CHUNKED_KB")
  [[ -z "${ROCE_BLOCKS:-${TF_TP_ROCE_BLOCKS:-}}" ]] || _out+=("TF_TP_ROCE_BLOCKS=${ROCE_BLOCKS:-$TF_TP_ROCE_BLOCKS}")
  [[ -z "${ROCE_EXT_VERBS:-${TF_TP_ROCE_EXT_VERBS:-}}" ]] || _out+=("TF_TP_ROCE_EXT_VERBS=${ROCE_EXT_VERBS:-$TF_TP_ROCE_EXT_VERBS}")
  [[ -z "${ROCE_INLINE:-${TF_TP_ROCE_INLINE:-}}" ]] || _out+=("TF_TP_ROCE_INLINE=${ROCE_INLINE:-$TF_TP_ROCE_INLINE}")
  [[ -z "${L2PF_SKIP_IX:-${TF_DSV41_L2PF_SKIP_IX:-}}" ]] || _out+=("TF_DSV41_L2PF_SKIP_IX=${L2PF_SKIP_IX:-$TF_DSV41_L2PF_SKIP_IX}")
  [[ -z "$ARENA" || "$ARENA" == 0 || "$ARENA" == off ]] || _out+=("TF_DSV41_ARENA=$ARENA")
  [[ "$EX_STACKS" != 1 ]] || _out+=("TF_DSV41_EX_STACKS=1")
  [[ "$STREAM_LAZY" != 1 ]] || _out+=("TF_DSV41_STREAM_LAZY=1")
  [[ "${ENGRAM_DEDUP:-0}" != "1" ]] || _out+=("TF_DSV41_ENGRAM_DEDUP=1")
  [[ "${TOKEN_CACHE:-0}" != "1" ]] || _out+=("TF_DSV41_TOKEN_CACHE=1")
  [[ "${DENSE3_MINB4:-0}" != "1" ]] || _out+=("TF_DSV41_DENSE3_MINB4=1")
  [[ "${GM_AHEAD:-0}" != "1" ]] || _out+=("TF_DSV41_GM_AHEAD=1")
  [[ "${GM_FP8_AHEAD:-0}" != "1" ]] || _out+=("TF_DSV41_GM_FP8_AHEAD=1")
  [[ "${ENGRAM_X8:-0}" != "1" ]] || _out+=("TF_DSV41_ENGRAM_X8=1")
  [[ -z "${PREPARED_READERS:-}" ]] || _out+=("TF_DSV41_PREPARED_READERS=$PREPARED_READERS")
  [[ -z "${ADMIT_READERS:-}" ]] || _out+=("TF_DSV41_ADMIT_READERS=$ADMIT_READERS")
  # 0204..0220 (ArcFlash v1.2.0) knobs
  [[ "${PLAN_DRAW:-0}" != "1" ]] || _out+=("TF_TP_PLAN_DRAW=1")
  [[ -z "${ATTN_WRITE:-}" ]] || _out+=("TF_DSV41_ATTN_WRITE=$ATTN_WRITE")
  [[ -z "${ATTN_WRITE_FEW:-}" ]] || _out+=("TF_DSV41_ATTN_WRITE_FEW=$ATTN_WRITE_FEW")
  [[ -z "${ROUTER_WIDE:-}" ]] || _out+=("TF_DSV41_ROUTER_WIDE=$ROUTER_WIDE")
  [[ -z "${ROUTER_ROUND:-}" ]] || _out+=("TF_DSV41_ROUTER_ROUND=$ROUTER_ROUND")
  [[ -z "${DS_HEAD2:-}" ]] || _out+=("TF_DSV41_DS_HEAD2=$DS_HEAD2")
  [[ -z "${IX_WP_KERNEL:-}" ]] || _out+=("TF_DSV41_IX_WP_KERNEL=$IX_WP_KERNEL")
  if [[ "${MHC_PF_SPLIT:-1}" != "0" && -n "${ROUTER_OWN:-}" ]]; then
    _out+=("TF_DSV41_ROUTER_OWN=$ROUTER_OWN")
  fi
  if [[ "${BRANCHES:-1}" != "0" && -n "${SEARCH_FIRST:-}" ]]; then
    _out+=("TF_DSV41_SEARCH_FIRST=$SEARCH_FIRST")
  fi
  [[ -z "${ENGRAM_CPU:-}" ]] || _out+=("TF_DSV41_ENGRAM_CPU=$ENGRAM_CPU")
  if [[ "${ENGRAM_CPU:-off}" == "auto" && -n "${ENGRAM_SPIN_US:-}" ]]; then
    _out+=("TF_DSV41_ENGRAM_SPIN_US=$ENGRAM_SPIN_US")
  fi
  [[ -z "${ENDING_FIRST:-}" ]] || _out+=("TF_DSV41_ENDING_FIRST=$ENDING_FIRST")
  [[ "${DEBT_BOUND:-0}" != "1" ]] || _out+=("TF_DSV41_DEBT_BOUND=1")
  [[ -z "${FATE_THREADS:-}" ]] || _out+=("TF_TP_FATE_THREADS=$FATE_THREADS")
  [[ -z "${X3LD_EPI_PD_GU:-}" ]] || _out+=("TF_DSV41_X3LD_EPI_PD_GU=$X3LD_EPI_PD_GU")
  [[ -z "${X3LD_EPI_GU_WIDE:-}" ]] || _out+=("TF_DSV41_X3LD_EPI_GU_WIDE=$X3LD_EPI_GU_WIDE")
  [[ -z "${X3LD_EPI_GU_FILL:-}" ]] || _out+=("TF_DSV41_X3LD_EPI_GU_FILL=$X3LD_EPI_GU_FILL")
  [[ -z "${CALIB_FILE:-}" ]] || _out+=("TF_DSV41_CALIB_FILE=$CALIB_FILE")
  if [[ -n "${EXTRA_TF_ENV:-}" ]]; then
    local _kv
    for _kv in $EXTRA_TF_ENV; do _out+=("$_kv"); done
  fi
  [[ "$VISION" != "1" ]] || _out+=(
    "TF_DSV41_VISION_ADDR=${VISION_ADDR:-127.0.0.1:$VISION_PORT}"
    "TF_DSV41_VISION_MAX_IMAGES=$VISION_MAX_IMAGES"
    "TF_DSV41_VISION_MAX_ROWS=$VISION_MAX_ROWS"
  )
  if [[ "${ENGINE_NCCL_TRIM:-1}" == 1 ]]; then
    _out+=("NCCL_MAX_NCHANNELS=${NCCL_MAX_NCHANNELS:-4}")
    [[ -n "${NCCL_BUFFSIZE:-}" ]] || _out+=("NCCL_BUFFSIZE=2097152")
    [[ -n "${NCCL_PROTO:-}" || "$COMM_BACKEND" != roce ]] || _out+=("NCCL_PROTO=Simple")
  elif [[ -n "${NCCL_MAX_NCHANNELS:-}" ]]; then
    _out+=("NCCL_MAX_NCHANNELS=$NCCL_MAX_NCHANNELS")
  fi
  [[ -z "${NCCL_PROXY_CPUSET:-}" ]] || _out+=("NCCL_PROXY_CPUSET=$NCCL_PROXY_CPUSET")
  if [[ "${ENGINE_MALLOC_TUNING:-1}" == 1 ]]; then
    _out+=("MALLOC_ARENA_MAX=2" "MALLOC_MMAP_THRESHOLD_=131072" "MALLOC_TRIM_THRESHOLD_=131072")
  fi
}


# Compatibility stubs for stop.sh (formerly scripts/port.sh)
port_stop_timeout() { echo "${STOP_TIMEOUT:-30}"; }
spill_fix_target() { :; }
spill_fix_owner() { :; }
spill_fix_container() { :; }

# Colours only on a terminal.
_c() { [[ -t "$1" ]] && printf '\033[%sm' "$2" || true; }
log()  { printf '%s[%s]%s %s\n' "$(_c 1 '1;36')" "$(basename "$0")" "$(_c 1 0)" "$*"; }
warn() { printf '%s[%s] WARN:%s %s\n' "$(_c 2 '1;33')" "$(basename "$0")" "$(_c 2 0)" "$*" >&2; }
die()  { printf '%s[%s] ERROR:%s %s\n' "$(_c 2 '1;31')" "$(basename "$0")" "$(_c 2 0)" "$*" >&2; exit 1; }

[[ -z "${HF_TOKEN:-}" ]] || export HF_TOKEN
hub_dir()         { echo "$HF_CACHE/hub/models--${1//\//--}"; }
engram_cache_dir() { hub_dir "$ENGRAM_ID"; }
engram_rev()      { local rev=$ENGRAM_REVISION; [[ -n "$rev" ]] || rev=$(cat "$(engram_cache_dir)/refs/main" 2>/dev/null); echo "$rev"; }

check_prepared_knobs() {
  [[ "$PREPARED_ONLY" =~ ^[01]$ ]] || die "PREPARED_ONLY must be 0 or 1, not $PREPARED_ONLY"
  [[ -z "$PREPARED_KEY" || "$PREPARED_KEY" =~ ^[0-9a-fA-F]{64}$ ]] || \
    die "PREPARED_KEY must be a 64-character hex digest, not $PREPARED_KEY"
}

model_fingerprint() {
  if [[ -f "$MODEL_DIR/config.json" && -f "$MODEL_DIR/model.safetensors.index.json" ]]; then
    sha256sum "$MODEL_DIR/config.json" "$MODEL_DIR/model.safetensors.index.json" | sha256sum | cut -c1-16
  elif [[ "$PREPARED_ONLY" == 1 && -f "$MODEL_DIR/config.json" ]]; then
    sha256sum "$MODEL_DIR/config.json" | cut -c1-16
  else
    echo "missing"
  fi
}

PREPARED_MARKER="$STATE_DIR/prepared"
prepared_state() {
  # A later substitution in the array would mask a failed checkpoint read.
  local fingerprint
  fingerprint=$(set -o pipefail; model_fingerprint) || return 1
  local f
  f=("engine=ashhart/TensorFold@${TF_REF:0:12}"
     "image=$(image_ident "$IMAGE")"
     "model=$MODEL_DIR@$fingerprint"
     "wmodel=$WORKER_MODEL_DIR"
     "engram=$ENGRAM_ID@$(engram_rev)"
     "henrgam=$HEAD_ENGRAM_DIR"
     "wengram=$WORKER_ENGRAM_DIR"
     "assets=$ASSETS_DIR"
     "context=$CONTEXT"
     "pool=$POOL_TOKENS"
     "kv_split=$KV_SPLIT"
     "parallel=$PARALLEL"
     "drafts=$DRAFTS"
     "w=$(worker_host 1)")
  # Segment size changes AOT ring variants. Keep the stock marker byte-for-byte.
  if [[ "$PF_4K" == 1 ]]; then
    f+=("prefill_rows=4096")
  elif [[ -n "$PREFILL_ROWS" ]]; then
    f+=("prefill_rows=$PREFILL_ROWS")
  fi
  (export LC_ALL=C; printf '%q ' "${f[@]}"; echo)
}
write_prepared_marker() {
  local state
  state=$(prepared_state) || return 1
  printf '%s\n' "$state" > "$PREPARED_MARKER.new" && mv -f "$PREPARED_MARKER.new" "$PREPARED_MARKER"
}

# ---------------------------------------------------------------- API key
API_KEY="${API_KEY:-0}"
API_KEY_FILE="${API_KEY_FILE:-$STATE_DIR/api-key}"
API_KEY_IN_CONTAINER=/run/secrets/tensorfold-api-key
api_key_ensure() {
  [[ -e "$API_KEY_FILE" ]] && { [[ "$(stat -c %a "$API_KEY_FILE")" =~ ^[0-7]00$ ]] || chmod 600 "$API_KEY_FILE"; return 0; }
  mkdir -p "$(dirname "$API_KEY_FILE")"
  ( umask 077; python3 -c 'import secrets; print("sk-tf-" + secrets.token_urlsafe(32))' > "$API_KEY_FILE" ) || die "could not write $API_KEY_FILE"
  log "Generated an API key in $API_KEY_FILE (mode 600); clients send it as Authorization: Bearer \$(cat $API_KEY_FILE)"
}
api_header_file() {
  local h="$STATE_DIR/curl-auth-header"
  ( umask 077; printf 'Authorization: Bearer %s\n' "$(head -n 1 "$API_KEY_FILE" | sed 's/^[^:]*: *//')" > "$h" ) && echo "$h"
}
