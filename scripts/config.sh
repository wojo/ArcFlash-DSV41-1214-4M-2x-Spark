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

# Only the explicit opt-in selects the pinned toolkit stage.
CUDA_135="${CUDA_135:-0}"
case "$CUDA_135" in
  0) CUDA_TOOLKIT_TAG=13.0 ;;
  1) CUDA_TOOLKIT_TAG="${CUDA_TOOLKIT_TAG:-13.5.79}"
     [[ "$CUDA_TOOLKIT_TAG" == 13.5.79 ]] || { echo "CUDA_135 requires CUDA_TOOLKIT_TAG=13.5.79" >&2; return 1; } ;;
  *) echo "CUDA_135 must be 0 or 1" >&2; return 1 ;;
esac

cuda_driver_ok() {
  local version=$1
  [[ "$version" =~ ^[0-9]+[.][0-9]+[.][0-9]+$ ]] &&
    [[ "$(printf '%s\n' 595.91.07 "$version" | LC_ALL=C sort -V | head -1)" == 595.91.07 ]]
}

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
    if [[ "$CUDA_135" == 1 ]]; then echo "cuda-$CUDA_TOOLKIT_TAG"; fi
    echo "$TF_REPO $TF_REF zig-$ZIG_VERSION $ZIG_SHA256 $BASE_IMAGE"
  ) | sha256sum | cut -c1-12
}
TAG_BASE="dsv41-mul1-tp2"
IMAGE="${IMAGE:-tensorfold-dsv41:${TAG_BASE}-stage3-$(image_hash)}"
CONTAINER_NAME="${CONTAINER_NAME:-dsv41-1017-exl3-tf}"

# ---------------------------------------------------------------- serving
# Preset profiles (override any individual knob in scripts/local.sh or the environment):
#   PROFILE=turbo    (default): EXPERT_TOPP=0.85, PF_DENSE_FP8=1, GM_FP8=1, ENGRAM_X8=1, ENGRAM_OWN_PF=1, ENC_CQSP64=2 (L0..19), LIN2_ROT=1, X3LD_COMPACT_TILES=1, HYBRID_FULL_HISTORY=1, GRAPHS_PRIME=1, PREFILL_EVEN_ROWS=2048, PREFILL_SHARE=0.95, PREFILL_DECODE_ROWS=8064, PACK12=both, PACK12_L2PF_F=1, DRAFT_TOPK=1, CHOOSE=par, PF_MHC_STORES=1, C1_TEMPLATE_DRAFT=1, GRAMMAR_COPY=2, VISION_CUT_IN=1, COPY_CHAIN=1, COPY_DOT=1  (4.0M KV_SPLIT=1 + SESSION_DISK=1)
#   PROFILE=quality           : EXPERT_TOPP="",   PF_DENSE_FP8=1, GM_FP8=1, ENGRAM_X8=auto (+ ENGRAM_X8_TP=1 & ENGRAM_OWN_PF=auto on plain-BF16 engram.wkv checkpoints), ENC_CQSP64=2 (L4..19), LIN2_ROT=1, X3LD_COMPACT_TILES=1, DS_HEAD2_MAX_ROWS=40, HYBRID_FULL_HISTORY=1, GRAPHS_PRIME=1, PREFILL_SHARE=0.92, PREFILL_DECODE_ROWS=4096, GRAPHS_MAX=48, PF_WS_FLOOR_GIB=1.4, PACK12=both, PACK12_L2PF_F=1, DRAFT_TOPK=1, CHOOSE=par, PF_MHC_STORES=1, C1_TEMPLATE_DRAFT=1, GRAMMAR_COPY=2, VISION_CUT_IN=1, COPY_CHAIN=1, COPY_DOT=1  (4.0M KV_SPLIT=1, unpruned 6/6 experts, MHC_PF_FP8_COMM=0)
#   PROFILE=rb-quality        : ReceiptBench v0.8 server preset (unpruned 6/6, MHC_PF_FP8_COMM=0, exact r3 target kernels + bit-exact ENC_CQSP64=2 L4..19, LIN2_ROT=1, X3LD_COMPACT_TILES=1, DS_HEAD2_MAX_ROWS=40, GRAPHS_PRIME=1, PACK12=both, PACK12_L2PF_F=1, DRAFT_TOPK=1, DRAFT_FULL_MARKOV=1, CHOOSE=par, PF_MHC_STORES=1, C1_TEMPLATE_DRAFT=1, GRAMMAR_COPY=2, COPY_CHAIN=1, COPY_DOT=1, L2PF_O_LATE=1, REINDEX_FIRST=1, BUS_PIECES=4, BUS_LEAD_US=18, L2PF_O_MB=6, L2PF_F_MB=10.75, L2PF_PACE_GBPS=200, 128/0.50, BATCH_SHORT=2048, ADMIT_COALESCE_MS=3, GRAPHS_MAX=48, PF_WS_FLOOR_GIB=1.4). Select BeastLlama 3.00bpw and run client with --top-p 0.95.
#   PROFILE=balanced          : EXPERT_TOPP=0.90, PF_DENSE_FP8=1, GM_FP8=1, ADAPT_BYPASS=0  (middle ground: 11/12 Q, 4.0M KV_SPLIT=1)
#   PROFILE=strict            : EXPERT_TOPP="",   PF_DENSE_FP8=0, GM_FP8=0, ADAPT_BYPASS=4  (unpruned 6/6 experts + pure BF16/FP16 prefill)
#   PROFILE=sprint            : benchmark sprint preset (EXPERT_TOPP=0.85, KV_SPLIT=0, POOL_TOKENS=1894400, SESSION_DISK=0, ENDING_FIRST=1, ENGRAM_X8=1, ENGRAM_OWN_PF=1, ENC_CQSP64=2 L0..19, PF_16K=1, PF_KEEP_WS=1, LIN2_ROT=1, X3LD_COMPACT_TILES=1, PREFILL_EVEN_ROWS=2048, GRAPHS_MAX=48, PREFILL_SHARE=0.95, PREFILL_DECODE_ROWS=8064, BATCH_SHORT=2048, GM_GU2=1, PACK12=both, PACK12_L2PF_F=1, DRAFT_TOPK=1, DRAFT_FULL_MARKOV=1, CHOOSE=par, PF_MHC_STORES=1, C1_TEMPLATE_DRAFT=1, GRAMMAR_COPY=2, COPY_CHAIN=1, COPY_DOT=1, L2PF_O_LATE=1, REINDEX_FIRST=1, BUS_PIECES=4, BUS_LEAD_US=18, CALIB=measure, ROCE_CPU=18, NCCL_MAX_NCHANNELS=8)
# ArcFlash v1.7.0. Opt-in trials stay 0/off by default; proven bit-exact winners resolve per profile in v170_defaults().
ENGRAM_OFF_PLAN="${ENGRAM_OFF_PLAN:-${TF_DSV41_ENGRAM_OFF_PLAN:-0}}"
GAP="${GAP:-${TF_DSV41_GAP:-0}}"
DENSE_K12_W8="${DENSE_K12_W8:-${TF_DSV41_DENSE_K12_W8:-0}}"
IDX_ROWS="${IDX_ROWS:-${TF_DSV41_IDX_ROWS:-0}}"
# Optional post-0301 serving trials (keep out of AOT settings). COPY_CHAIN and COPY_DOT resolve per profile in v170_defaults().
VERIFY40="${VERIFY40-${TF_DSV41_VERIFY40-0}}"
IDX_BLK8="${IDX_BLK8-${TF_DSV41_IDX_BLK8-0}}"
IDX_DIRECT="${IDX_DIRECT-${TF_DSV41_IDX_DIRECT-0}}"
PREFILL_LONG_512="${PREFILL_LONG_512-${TF_DSV41_PREFILL_LONG_512-0}}"
PREFILL_PACE2="${PREFILL_PACE2-${TF_DSV41_PREFILL_PACE2-0}}"
# ArcFlash v1.7.1 / v1.8.0 opt-in runtime trials (0313..0339). Proven GB10 winners resolve per profile in v180_defaults();
# all unpromoted trials remain 0/off by default (zero env emitted when off).
ENGRAM_BULK="${ENGRAM_BULK:-${TF_DSV41_ENGRAM_BULK:-0}}"
PF_IX="${PF_IX:-${TF_DSV41_PF_IX:-0}}"
BLOCK_VERIFY="${BLOCK_VERIFY:-${TF_DSV41_BLOCK_VERIFY:-0}}"
TAIL_TIMING="${TAIL_TIMING:-${TF_DSV41_TAIL_TIMING:-0}}"
CORPUS_SUFFIX="${CORPUS_SUFFIX:-${TF_DSV41_CORPUS_SUFFIX:-0}}"
COPY_ADAPT="${COPY_ADAPT:-${TF_DSV41_COPY_ADAPT:-0}}"
ENGRAM_IDLE_TRIM_S="${ENGRAM_IDLE_TRIM_S:-${TF_DSV41_ENGRAM_IDLE_TRIM_S:-0}}"
ROCE_WFE="${ROCE_WFE:-${TF_TP_ROCE_WFE:-0}}"
ROCE_WFE_SPIN="${ROCE_WFE_SPIN-${TF_TP_ROCE_WFE_SPIN-}}"
DRAFT_TEMP_SCALE_TOPK="${DRAFT_TEMP_SCALE_TOPK-${TF_DSV41_DRAFT_TEMP_SCALE_TOPK-}}"
DRAFT_TEMP_FLOOR="${DRAFT_TEMP_FLOOR-${TF_DSV41_DRAFT_TEMP_FLOOR-}}"
ENGRAM_ASYNC="${ENGRAM_ASYNC:-${TF_DSV41_ENGRAM_ASYNC:-0}}"
ENGRAM_IO_LANES="${ENGRAM_IO_LANES-${TF_DSV41_ENGRAM_IO_LANES-}}"
ENGRAM_IO_DEPTH="${ENGRAM_IO_DEPTH-${TF_DSV41_ENGRAM_IO_DEPTH-}}"
ENGRAM_TRACE="${ENGRAM_TRACE:-${TF_DSV41_ENGRAM_TRACE:-0}}"
COPY_PREDICT="${COPY_PREDICT:-${TF_DSV41_COPY_PREDICT:-0}}"
TOOL_NAME_ALIAS="${TOOL_NAME_ALIAS:-${TENSORFOLD_TOOL_NAME_ALIAS:-0}}"
FIRST_VERIFY_ROWS="${FIRST_VERIFY_ROWS-${TF_DSV41_FIRST_VERIFY_ROWS-0}}"
MAX_DRAFT_B6="${MAX_DRAFT_B6-${TF_DSV41_MAX_DRAFT_B6-0}}"
MAX_DRAFT_B8="${MAX_DRAFT_B8-${TF_DSV41_MAX_DRAFT_B8-0}}"
PF_YIELD_ACTIVE_ROWS="${PF_YIELD_ACTIVE_ROWS-${TF_DSV41_PF_YIELD_ACTIVE_ROWS-0}}"
STREAM_GROUP="${STREAM_GROUP-${TF_DSV41_STREAM_GROUP-0}}"
CED_REPLY_LOGPROBS="${CED_REPLY_LOGPROBS-${TF_DSV41_CED_REPLY_LOGPROBS-}}"
LOOP_GUARD_STOP="${LOOP_GUARD_STOP:-0}"
# Explicit FRONT_SPLIT overrides still seed matched controls before profile defaults; default FRONT_SPLIT resolves after PROFILE.
_explicit_front_split="${FRONT_SPLIT-${TF_DSV41_FRONT_SPLIT-}}"
case "$_explicit_front_split" in
  mhc|wkv|mhc,wkv|wkv,mhc)
    R1="${R1:-${TF_DSV41_R1:-1}}"
    KV_NORM_STORE="${KV_NORM_STORE:-${TF_DSV41_KV_NORM_STORE:-1}}"
    ;;
esac
case "$_explicit_front_split" in
  mhc|mhc,wkv|wkv,mhc)
    COEF_LATE="${COEF_LATE:-${TF_DSV41_COEF_LATE:-0}}"
    MHC_DEFER_AT="${MHC_DEFER_AT:-${TF_DSV41_MHC_DEFER_AT:-off}}"
    ;;
esac
case "$_explicit_front_split" in
  wkv|mhc,wkv|wkv,mhc) QKV_COLS="${QKV_COLS:-${TF_DSV41_QKV_COLS:-0}}" ;;
esac
unset _explicit_front_split

# Capture whether POOL_TOKENS / GRAPHS_MAX were explicitly set by the caller before profile defaults run.
_POOL_TOKENS_EXPLICIT=0
[[ -n "${POOL_TOKENS:-}" ]] && _POOL_TOKENS_EXPLICIT=1
_GRAPHS_MAX_EXPLICIT=0
[[ -n "${GRAPHS_MAX:-${TF_DSV41_GRAPHS_MAX:-}}" ]] && _GRAPHS_MAX_EXPLICIT=1

PROFILE="${PROFILE:-turbo}"
case "$PROFILE" in
  turbo)
    EXPERT_TOPP="${EXPERT_TOPP-0.85}"
    PF_DENSE_FP8="${PF_DENSE_FP8:-1}"
    GM_FP8="${GM_FP8:-1}"
    GM_FP8_V2="${GM_FP8_V2:-1}"
    ADAPT_BYPASS="${ADAPT_BYPASS:-0}"
    ENGRAM_X8="${ENGRAM_X8:-${TF_DSV41_ENGRAM_X8:-1}}"
    ENGRAM_OWN_PF="${ENGRAM_OWN_PF:-${TF_DSV41_ENGRAM_OWN_PF:-1}}"
    ENC_CQSP64="${ENC_CQSP64:-${TF_DSV41_ENC_CQSP64:-2}}"
    ENC_CQSP64_START="${ENC_CQSP64_START:-${TF_DSV41_ENC_CQSP64_START:-0}}"
    LIN2_ROT="${LIN2_ROT:-${TF_DSV41_LIN2_ROT:-1}}"
    X3LD_COMPACT_TILES="${X3LD_COMPACT_TILES:-${TF_DSV41_X3LD_COMPACT_TILES:-1}}"
    HYBRID_FULL_HISTORY="${HYBRID_FULL_HISTORY:-${TF_DSV41_HYBRID_FULL_HISTORY:-1}}"
    GRAPHS_PRIME="${GRAPHS_PRIME:-${TF_DSV41_GRAPHS_PRIME:-1}}"
    PREFILL_EVEN_ROWS="${PREFILL_EVEN_ROWS:-${TF_DSV41_PREFILL_EVEN_ROWS:-2048}}"
    PREFILL_DECODE_ROWS="${PREFILL_DECODE_ROWS:-${TF_DSV41_PREFILL_DECODE_ROWS:-8064}}"
    PREFILL_SHARE="${PREFILL_SHARE:-${TF_DSV41_PREFILL_SHARE:-0.95}}"
    ;;
  quality)
    EXPERT_TOPP="${EXPERT_TOPP-}"
    PF_DENSE_FP8="${PF_DENSE_FP8:-1}"
    GM_FP8="${GM_FP8:-1}"
    GM_FP8_V2="${GM_FP8_V2:-1}"
    ADAPT_BYPASS="${ADAPT_BYPASS:-4}"
    ENGRAM_X8="${ENGRAM_X8:-${TF_DSV41_ENGRAM_X8:-auto}}"
    ENGRAM_OWN_PF="${ENGRAM_OWN_PF:-${TF_DSV41_ENGRAM_OWN_PF:-auto}}"
    ENC_CQSP64="${ENC_CQSP64:-${TF_DSV41_ENC_CQSP64:-2}}"
    ENC_CQSP64_START="${ENC_CQSP64_START:-${TF_DSV41_ENC_CQSP64_START:-4}}"
    LIN2_ROT="${LIN2_ROT:-${TF_DSV41_LIN2_ROT:-1}}"
    X3LD_COMPACT_TILES="${X3LD_COMPACT_TILES:-${TF_DSV41_X3LD_COMPACT_TILES:-1}}"
    DS_HEAD2_MAX_ROWS="${DS_HEAD2_MAX_ROWS:-${TF_DSV41_DS_HEAD2_MAX_ROWS:-40}}"
    HYBRID_FULL_HISTORY="${HYBRID_FULL_HISTORY:-${TF_DSV41_HYBRID_FULL_HISTORY:-1}}"
    GRAPHS_PRIME="${GRAPHS_PRIME:-${TF_DSV41_GRAPHS_PRIME:-1}}"
    PREFILL_DECODE_ROWS="${PREFILL_DECODE_ROWS:-${TF_DSV41_PREFILL_DECODE_ROWS:-4096}}"
    PREFILL_SHARE="${PREFILL_SHARE:-${TF_DSV41_PREFILL_SHARE:-0.92}}"
    ;;
  rb-quality)
    EXPERT_TOPP="${EXPERT_TOPP-}"
    PF_DENSE_FP8="${PF_DENSE_FP8:-1}"
    GM_FP8="${GM_FP8:-1}"
    GM_FP8_V2="${GM_FP8_V2:-1}"
    ADAPT_BYPASS="${ADAPT_BYPASS:-4}"
    X3LD_EPI="${X3LD_EPI:-1}"
    COEF_LATE="${COEF_LATE:-0}"
    ATTN_WRITE="${ATTN_WRITE:-1}"
    ATTN_WRITE_FEW="${ATTN_WRITE_FEW:-1}"
    ROUTER_WIDE="${ROUTER_WIDE:-1}"
    ROUTER_ROUND="${ROUTER_ROUND:-1}"
    ROUTER_OWN="${ROUTER_OWN:-1}"
    IX_WP_KERNEL="${IX_WP_KERNEL:-0}"
    SEARCH_FIRST="${SEARCH_FIRST:-0}"
    ENDING_FIRST="${ENDING_FIRST:-1}"
    DS_HEAD2="${DS_HEAD2:-1}"
    DS_HEAD2_MAX_ROWS="${DS_HEAD2_MAX_ROWS:-${TF_DSV41_DS_HEAD2_MAX_ROWS:-40}}"
    ENC_CQSP64="${ENC_CQSP64:-${TF_DSV41_ENC_CQSP64:-2}}"
    ENC_CQSP64_START="${ENC_CQSP64_START:-${TF_DSV41_ENC_CQSP64_START:-4}}"
    LIN2_ROT="${LIN2_ROT:-${TF_DSV41_LIN2_ROT:-1}}"
    X3LD_COMPACT_TILES="${X3LD_COMPACT_TILES:-${TF_DSV41_X3LD_COMPACT_TILES:-1}}"
    HYBRID_FULL_HISTORY="${HYBRID_FULL_HISTORY:-${TF_DSV41_HYBRID_FULL_HISTORY:-1}}"
    GRAPHS_PRIME="${GRAPHS_PRIME:-${TF_DSV41_GRAPHS_PRIME:-1}}"
    PLAN_DRAW="${PLAN_DRAW:-1}"
    ENGRAM_CPU="${ENGRAM_CPU:-auto}"
    SHORT_JOIN="${SHORT_JOIN:-1}"
    KV_SPLIT="${KV_SPLIT:-1}"
    KV_MIRROR="${KV_MIRROR:-16384}"
    POOL_TOKENS="${POOL_TOKENS:-4194304}"
    SESSION_DISK="${SESSION_DISK:-0}"
    SESSION_REWIND="${SESSION_REWIND:-0}"
    PREFILL_DECODE_ROWS="${PREFILL_DECODE_ROWS:-128}"
    PREFILL_SHARE="${PREFILL_SHARE:-0.50}"
    BATCH_SHORT="${BATCH_SHORT:-2048}"
    ADMIT_COALESCE_MS="${ADMIT_COALESCE_MS:-${TF_DSV41_ADMIT_COALESCE_MS:-3}}"
    ENGRAM_SPIN_US="${ENGRAM_SPIN_US:-5000}"
    SERVE_DIP_GIB="${SERVE_DIP_GIB:-1.2}"
    ROCE_CPU="${ROCE_CPU:-18}"
    NCCL_MAX_NCHANNELS="${NCCL_MAX_NCHANNELS:-8}"
    export NCCL_MAX_NCHANNELS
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
    ENGRAM_X8="${ENGRAM_X8:-${TF_DSV41_ENGRAM_X8:-1}}"
    ENGRAM_OWN_PF="${ENGRAM_OWN_PF:-${TF_DSV41_ENGRAM_OWN_PF:-1}}"
    ENC_CQSP64="${ENC_CQSP64:-${TF_DSV41_ENC_CQSP64:-2}}"
    ENC_CQSP64_START="${ENC_CQSP64_START:-${TF_DSV41_ENC_CQSP64_START:-0}}"
    PF_16K="${PF_16K:-${TF_DSV41_PF_16K:-1}}"
    PF_16K_MEMORY_OK="${PF_16K_MEMORY_OK:-${TF_DSV41_PF_16K_MEMORY_OK:-1}}"
    PF_KEEP_WS="${PF_KEEP_WS:-${TF_DSV41_PF_KEEP_WS:-1}}"
    LIN2_ROT="${LIN2_ROT:-${TF_DSV41_LIN2_ROT:-1}}"
    X3LD_COMPACT_TILES="${X3LD_COMPACT_TILES:-${TF_DSV41_X3LD_COMPACT_TILES:-1}}"
    PREFILL_EVEN_ROWS="${PREFILL_EVEN_ROWS:-${TF_DSV41_PREFILL_EVEN_ROWS:-2048}}"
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
    GRAPHS_PRIME="${GRAPHS_PRIME:-${TF_DSV41_GRAPHS_PRIME:-1}}"
    CALIB="${CALIB:-measure}"
    ROCE_CPU="${ROCE_CPU:-18}"
    NCCL_MAX_NCHANNELS="${NCCL_MAX_NCHANNELS:-8}"
    export NCCL_MAX_NCHANNELS
    ;;
  *)
    printf '[config.sh] ERROR: PROFILE must be turbo, quality, rb-quality, balanced, strict, or sprint (got: %s)\n' "$PROFILE" >&2
    exit 1
    ;;
esac

# v1.3.0 measured presets. Keep balanced and strict on their previous defaults.
case "$PROFILE" in
  quality|rb-quality|turbo|sprint)
    SESSION_MIN="${SESSION_MIN:-${TF_DSV41_SESSION_MIN:-512}}"
    ADMIT_COALESCE_MS="${ADMIT_COALESCE_MS:-${TF_DSV41_ADMIT_COALESCE_MS:-3}}"
    L2PF_ROWS="${L2PF_ROWS:-${TF_DSV41_L2PF_ROWS:-32}}"
    ;;
  *)
    SESSION_MIN="${SESSION_MIN:-${TF_DSV41_SESSION_MIN:-}}"
    ADMIT_COALESCE_MS="${ADMIT_COALESCE_MS:-${TF_DSV41_ADMIT_COALESCE_MS:-0}}"
    L2PF_ROWS="${L2PF_ROWS:-${TF_DSV41_L2PF_ROWS:-}}"
    ;;
esac
case "$PROFILE" in
  sprint)
    GRAPHS_MAX="${GRAPHS_MAX:-${TF_DSV41_GRAPHS_MAX:-48}}"
    MHC_PF_FP8_COMM="${MHC_PF_FP8_COMM:-${TF_DSV41_MHC_PF_FP8_COMM:-1}}"
    ;;
  turbo)
    GRAPHS_MAX="${GRAPHS_MAX:-${TF_DSV41_GRAPHS_MAX:-32}}"
    MHC_PF_FP8_COMM="${MHC_PF_FP8_COMM:-${TF_DSV41_MHC_PF_FP8_COMM:-1}}"
    ;;
  quality)
    GRAPHS_MAX="${GRAPHS_MAX:-${TF_DSV41_GRAPHS_MAX:-48}}"
    MHC_PF_FP8_COMM="${MHC_PF_FP8_COMM:-${TF_DSV41_MHC_PF_FP8_COMM:-0}}"
    FLOOR_HARD_GIB="${FLOOR_HARD_GIB:-1.4}"
    ;;
  rb-quality)
    GRAPHS_MAX="${GRAPHS_MAX:-${TF_DSV41_GRAPHS_MAX:-48}}"
    MHC_PF_FP8_COMM="${MHC_PF_FP8_COMM:-${TF_DSV41_MHC_PF_FP8_COMM:-0}}"
    FLOOR_HARD_GIB="${FLOOR_HARD_GIB:-1.4}"
    ;;
  *)
    GRAPHS_MAX="${GRAPHS_MAX:-${TF_DSV41_GRAPHS_MAX:-16}}"
    MHC_PF_FP8_COMM="${MHC_PF_FP8_COMM:-${TF_DSV41_MHC_PF_FP8_COMM:-0}}"
    ;;
esac

HOST="${HOST:-0.0.0.0}"
PORT="${PORT:-8888}"
CONTEXT="${CONTEXT:-1048576}"
_POOL_TOKENS_DEFAULTED=0
if (( ! _POOL_TOKENS_EXPLICIT )) && [[ "$PROFILE" != sprint ]]; then
  _POOL_TOKENS_DEFAULTED=1
fi
POOL_TOKENS="${POOL_TOKENS:-4194304}"
# Auto-headroom guardrail (v1.8.0): when POOL_TOKENS is not explicitly set on a 4.0M split-KV profile,
# step default POOL_TOKENS (and non-explicit floors/graphs/vision idle) down if spark-attic is inactive
# or pre-boot MemAvailable is below the headless band (e.g. desktop GUI). Set 0 to disable.
AUTO_HEADROOM_GUARDRAIL="${AUTO_HEADROOM_GUARDRAIL:-1}"
PARALLEL="${PARALLEL:-8}"
MAX_TOKENS="${MAX_TOKENS:-262144}"
THINKING="${THINKING:-1}"
REASONING_EFFORT="${REASONING_EFFORT:-high}"
# 0106: optional per-effort reasoning token caps when a request omits thinking_budget (0 = disabled)
THINKING_BUDGET_LOW="${THINKING_BUDGET_LOW:-0}"
THINKING_BUDGET_MEDIUM="${THINKING_BUDGET_MEDIUM:-0}"
# Optional cap on default reasoning when the effective reply limit is at least 4096. Can change answers.
THINKING_MAX_PCT="${THINKING_MAX_PCT:-${TF_DSV41_THINKING_MAX_PCT:-0}}"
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
# Opt-in zero-training Thinkingless (WSP / low-rank) steering (@maybegrim, PR #4); unset = zero overhead
THINKINGLESS_PATH="${THINKINGLESS_PATH-${TF_DSV41_THINKINGLESS_PATH-}}"
THINKINGLESS_SCALE="${THINKINGLESS_SCALE:-${TF_DSV41_THINKINGLESS_SCALE:-1.0}}"
DRAFTS="${DRAFTS:-1}"
COMM_BACKEND="${COMM_BACKEND:-roce}"
GRAPHS="${GRAPHS:-1}"
GRAPHS_PRIME="${GRAPHS_PRIME:-${TF_DSV41_GRAPHS_PRIME:-0}}"
# Profile-specific history and encoder settings fall back to zero.
HYBRID_FULL_HISTORY="${HYBRID_FULL_HISTORY:-${TF_DSV41_HYBRID_FULL_HISTORY:-0}}"
ENC_CQSP64="${ENC_CQSP64:-${TF_DSV41_ENC_CQSP64:-0}}"
ENC_CQSP64_START="${ENC_CQSP64_START:-${TF_DSV41_ENC_CQSP64_START:-0}}"
# Pack live 16-member EXL3 tiles on wide decode windows. Narrow decode stays unchanged.
X3LD_COMPACT_TILES="${X3LD_COMPACT_TILES:-${TF_DSV41_X3LD_COMPACT_TILES:-0}}"
# Runtime graph and host program caps (override via recipe names or TF_DSV41_*; 0 disables graphs / keeps all programs).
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
# Independent of decode pruning. Keep off until prefill quality is qualified.
PF_EXPERT_TOPP="${PF_EXPERT_TOPP:-${TF_DSV41_PF_EXPERT_TOPP:-0}}"
PF_PHASE_PROFILE="${PF_PHASE_PROFILE:-${TF_DSV41_PF_PHASE_PROFILE:-0}}"
PF_16K="${PF_16K:-${TF_DSV41_PF_16K:-0}}"
PF_16K_MEMORY_OK="${PF_16K_MEMORY_OK:-${TF_DSV41_PF_16K_MEMORY_OK:-0}}"
if [[ "$PF_16K" == 1 ]]; then PF_8K="${PF_8K:-0}"; fi
if [[ -z "${PF_8K:-}" ]]; then
  if [[ -n "${PREFILL_CHUNK:-}" && "${PREFILL_CHUNK}" != 8064 ]] || \
     [[ -n "${PREFILL_ROWS:-}" && "${PREFILL_ROWS}" != 8064 ]]; then
    PF_8K=0
  else
    PF_8K=1
  fi
fi
if [[ "$PF_16K" == 1 ]]; then
  PREFILL_CHUNK="${PREFILL_CHUNK:-16256}"
  PREFILL_ROWS="${PREFILL_ROWS:-16256}"
elif [[ "$PF_8K" == 1 ]]; then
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
DENSE3_MINB4="${DENSE3_MINB4:-1}"
CODE_ACCEPT="${CODE_ACCEPT:-${TF_DSV41_CODE_ACCEPT:-1}}"
ATTN_SWA_DIRECT="${ATTN_SWA_DIRECT:-${TF_DSV41_ATTN_SWA_DIRECT:-1}}"
ENGRAM_POLL="${ENGRAM_POLL:-${TF_DSV41_ENGRAM_POLL:-1}}"
ENGRAM_DEDUP="${ENGRAM_DEDUP:-1}"
TOKEN_CACHE="${TOKEN_CACHE:-1}"
BATCH_SHORT="${BATCH_SHORT:-${TF_DSV41_BATCH_SHORT:-512}}"
PREFILL_SHARE="${PREFILL_SHARE:-0.92}"
# 0244: charge prompt work only when a decoder was already active.
PREFILL_OWE_ALONE="${PREFILL_OWE_ALONE:-${TF_DSV41_PREFILL_OWE_ALONE:-0}}"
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
SESSION_RAM_MIB="${SESSION_RAM_MIB:-128}"
# 0090: extra prompt snapshots at the system block and a rewind point (0 = off, 1 = on)
SESSION_MARKS="${SESSION_MARKS:-1}"
# 0223 (v1.3.0): minimum prefill rows (16..1024) using router_tc.cuh instead of FP64 Triton _plain (default unset -> 1024; test 64)
RG_TC_MIN_ROWS="${RG_TC_MIN_ROWS:-${TF_DSV41_RG_TC_MIN_ROWS:-}}"
# 0221 (Mia PR #316 / 0138): resume edited, shortened or forked chats at the shared page boundary after 2,672 encoder rows (0 = off, 1 = on)
SESSION_REWIND="${SESSION_REWIND:-${TF_DSV41_SESSION_REWIND:-1}}"
# NVMe session persistence tier (1: write/resume under /sessions on both Sparks; 0: RAM-only sessions, no disk writes)
SESSION_DISK="${SESSION_DISK:-1}"
SESSION_DISK_GIB="${SESSION_DISK_GIB:-64}"
# 0258/0259: the tier thread only exists for NVMe sessions.
if [[ "$SESSION_DISK" == 1 ]]; then
  SESSION_ASYNC="${SESSION_ASYNC:-${TF_DSV41_SESSION_ASYNC:-1}}"
else
  SESSION_ASYNC=0
fi
# Keep the 2 newest NVMe session caches on startup (active locked caches are always preserved; set 'all' to disable).
SESSION_DISK_KEEP="${SESSION_DISK_KEEP:-2}"
# 0241: leave the engine's 8 GiB reserve in effect unless explicitly overridden.
SESSION_DISK_FLOOR_GIB="${SESSION_DISK_FLOOR_GIB:-${TF_DSV41_SESSION_DISK_FLOOR_GIB:-}}"
# NVMe session write-amp reducers (default 1: skip covered turns & write deltas)
SESSION_SKIP_COVERED="${SESSION_SKIP_COVERED:-${TF_DSV41_SESSION_SKIP_COVERED:-1}}"
SESSION_DELTA="${SESSION_DELTA:-${TF_DSV41_SESSION_DELTA:-1}}"
# Bit-exact native sm_121 CUDA Engram _fuse_dec epilogue (Mia 0132 / 0187; verified 100% batch-invariant)
CUDA_FUSE_DEC="${CUDA_FUSE_DEC:-${TF_DSV41_CUDA_FUSE_DEC:-1}}"
# 0197/0201: bit-exact L2 weight prefetch hints in x3gm v3 (<1024 rows) and x3gm_fp8 v2 (>=1024 rows)
GM_AHEAD="${GM_AHEAD:-${TF_DSV41_GM_AHEAD:-1}}"
GM_FP8_AHEAD="${GM_FP8_AHEAD:-${TF_DSV41_GM_FP8_AHEAD:-1}}"
# 0198: bit-exact 8-bit engram.wkv for 2..16-row decode windows (float-linear BF16 engram.wkv checkpoints only;
# auto resolves to 1 when MODEL_DIR/model.safetensors.index.json has plain .engram.wkv.weight without EXL3/FP8 keys, else 0)
checkpoint_has_plain_engram_wkv() {
  local idx="${MODEL_DIR:-}/model.safetensors.index.json"
  [[ -r "$idx" ]] || return 1
  python3 -I -B - "$idx" <<'PY'
import json, sys
try:
    wm = json.load(open(sys.argv[1], "rb")).get("weight_map")
except Exception:
    raise SystemExit(1)
if not isinstance(wm, dict):
    raise SystemExit(1)
# A mixed, malformed or unfamiliar WKV mapping must stay on the normal loader.
wkv = [(k, v) for k, v in wm.items() if ".engram.wkv." in k]
plain = wkv and all(k.endswith(".engram.wkv.weight") and isinstance(v, str) and v.strip() for k, v in wkv)
raise SystemExit(0 if plain else 1)
PY
}
ENGRAM_X8="${ENGRAM_X8:-${TF_DSV41_ENGRAM_X8:-0}}"
ENGRAM_OWN_PF="${ENGRAM_OWN_PF:-${TF_DSV41_ENGRAM_OWN_PF:-0}}"
if [[ "$ENGRAM_X8" == auto || "$ENGRAM_OWN_PF" == auto ]]; then
  _plain_engram=0
  checkpoint_has_plain_engram_wkv && _plain_engram=1 || true
  [[ "$ENGRAM_X8" != auto ]] || ENGRAM_X8="$_plain_engram"
  [[ "$ENGRAM_OWN_PF" != auto ]] || ENGRAM_OWN_PF="$_plain_engram"
  unset _plain_engram
fi
# 0199/0200: multi-threaded O_DIRECT prepared-weight reads & parallel codebook mark validation (-60% warm boot)
PREPARED_READERS="${PREPARED_READERS:-${TF_DSV41_PREPARED_READERS:-4}}"
ADMIT_READERS="${ADMIT_READERS:-${TF_DSV41_ADMIT_READERS:-16}}"
# 0204..0220 (ArcFlash v1.2.0): bit-exact decode/prefill/scheduler/diagnostics wins (all individually toggleable for A/B)
PLAN_DRAW="${PLAN_DRAW:-${TF_TP_PLAN_DRAW:-1}}"
ATTN_WRITE="${ATTN_WRITE:-${TF_DSV41_ATTN_WRITE:-1}}"
ATTN_WRITE_FEW="${ATTN_WRITE_FEW:-${TF_DSV41_ATTN_WRITE_FEW:-1}}"
ATTN_WR_MAX_ROWS="${ATTN_WR_MAX_ROWS:-${TF_DSV41_ATTN_WR_MAX_ROWS:-}}"
ROUTER_WIDE="${ROUTER_WIDE:-${TF_DSV41_ROUTER_WIDE:-1}}"
ROUTER_ROUND="${ROUTER_ROUND:-${TF_DSV41_ROUTER_ROUND:-1}}"
ROUTER_OWN="${ROUTER_OWN:-${TF_DSV41_ROUTER_OWN:-1}}"
SEARCH_FIRST="${SEARCH_FIRST:-${TF_DSV41_SEARCH_FIRST:-1}}"
DS_HEAD2="${DS_HEAD2:-${TF_DSV41_DS_HEAD2:-1}}"
# Total rows eligible for DS_HEAD2. The standard coarse scan uses up to 16 rows.
DS_HEAD2_MAX_ROWS="${DS_HEAD2_MAX_ROWS:-${TF_DSV41_DS_HEAD2_MAX_ROWS:-16}}"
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
PREFILL_EVEN_ROWS="${PREFILL_EVEN_ROWS:-${TF_DSV41_PREFILL_EVEN_ROWS:-0}}"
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
SSE_PACE="${SSE_PACE:-${TF_SSE_PACE:-1}}"
GRAPH_BUCKET="${GRAPH_BUCKET:-${TF_DSV41_GRAPH_BUCKET:-}}"
PLAN_SPIN_US="${PLAN_SPIN_US:-${TF_TP_PLAN_SPIN_US:-}}"
ENGRAM_GATE="${ENGRAM_GATE:-1}"
ENGRAM_WARM="${ENGRAM_WARM:-1}"
ENGRAM_REAP_BATCH="${ENGRAM_REAP_BATCH:-1}"
ENGRAM_CACHE="${ENGRAM_CACHE:-524288}"
L2PF="${L2PF:-1}"
L2PF_MB="${L2PF_MB:-12}"
# acbbd40 declared 16/11 here but sent neither. Only explicit caps (or quality/rb-quality profile defaults in v170_defaults) override the shared budget.
_v170_o_mb="${L2PF_O_MB:-${TF_DSV41_L2PF_O_MB:-}}"
_v170_f_mb="${L2PF_F_MB:-${TF_DSV41_L2PF_F_MB:-}}"
_v170_pace_explicit="${L2PF_PACE_GBPS:-${TF_DSV41_L2PF_PACE_GBPS:-}}"
L2PF_O_MB="${_v170_o_mb:-16}"
L2PF_F_MB="${_v170_f_mb:-11}"
L2PF_X_MB="${L2PF_X_MB:-${TF_DSV41_L2PF_X_MB:-}}"  # unset inherits L2PF_MB
L2PF_HEAD_MB="${L2PF_HEAD_MB:-16}"
L2PF_DELAY_US="${L2PF_DELAY_US:-}"
L2PF_ENGRAM_LATE="${L2PF_ENGRAM_LATE:-1}"
ENGRAM_WKV_SHARD="${ENGRAM_WKV_SHARD:-1}"
L2PF_PACE_GBPS="${_v170_pace_explicit:-150}"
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
# Pair folded wo_a tiles at 17..64 rows independently of the regular LIN2 kernels.
LIN2_ROT="${LIN2_ROT:-${TF_DSV41_LIN2_ROT:-0}}"
ROUND_GRAPH="${ROUND_GRAPH:-split,gate}"
ROUND_GRAPH_HEAD="${ROUND_GRAPH_HEAD:-}"
CALIB="${CALIB:-zig}"
DEPTH_JOINT="${DEPTH_JOINT:-2}"
FORESPARK_BLEND="${FORESPARK_BLEND:-${TF_DSV41_FORESPARK_BLEND:-}}"
FORESPARK_HOST_MS="${FORESPARK_HOST_MS:-${TF_DSV41_FORESPARK_HOST_MS:-}}"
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
#   PAGE_SORT=0            : opt-in GB10 2 MiB VMM physical page-kind sorting during ARENA=pack weight load (R595 + 64 KiB kernel; auto-falls back if two kinds are not detected)
#   EX_STACKS=1            : read routed+shared expert suh/svh stacks in place (~0.45 GiB saved)
#   STREAM_LAZY=1          : allocate 256 MiB 1M-ctx stream top-k scratch only while streaming prefills run
#   ENGINE_NCCL_TRIM=1     : cap NCCL from 128 NET/IB connections (1.15 GiB shmem) to 8 (4 ch x 2 MiB); Simple proto under RoCE
ENGINE_MALLOC_TUNING="${ENGINE_MALLOC_TUNING:-1}"
ENGINE_NCCL_TRIM="${ENGINE_NCCL_TRIM:-1}"
ARENA="${ARENA:-${TF_DSV41_ARENA:-pack}}"
PAGE_SORT="${PAGE_SORT:-${TF_DSV41_PAGE_SORT:-0}}"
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
# Reserve 1.2 GiB of serve headroom so 4.0M BeastLlama (k2=16) + DS_HEAD2=1 keeps full PF_8K 8064-row segments active.
SERVE_DIP_GIB="${SERVE_DIP_GIB:-1.2}"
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
# TensorFold writes shape-specific filenames in CALIB_DIR. CALIB_FILE pins an existing input table.
CALIB_DIR="${CALIB_DIR:-${TF_DSV41_CALIB_DIR:-/cache/calib-zig/$PROFILE/$MODEL_NAME}}"
RUNTIME_CACHE_DIR="${RUNTIME_CACHE_DIR:-$CACHE_ROOT/cache-${ASSETS_FAMILY}}"
WORKER_RUNTIME_CACHE_DIR="${WORKER_RUNTIME_CACHE_DIR:-\$HOME/.cache/dsv41-tensorfold/cache-${ASSETS_FAMILY}}"

STATE_DIR="${STATE_DIR:-$HOME/.local/state/dsv41-tensorfold}"
LOG_DIR="${LOG_DIR:-$CACHE_ROOT/logs}"
LOG_KEEP="${LOG_KEEP:-10}"
LOG_MAX_SIZE="${LOG_MAX_SIZE-100m}"
LOG_MAX_FILE="${LOG_MAX_FILE:-3}"
HF_HUB_OFFLINE="${HF_HUB_OFFLINE:-1}"

# Resolve the preset after its dependencies. A short name overrides its engine alias, including an explicit 0.
_WAVE_FLAGS=(SHARED16_COMBINE SHARED16_DUAL PF_TABLE GM_FIXED
             CED_DRAFT_VALID CED_DEVICE CED_FINAL CED_REPLAY_IMAGE DENSE_PDL QKV_COLS
             ENGRAM_X8_TP KV_BULK_PREFIX LIN3 X3LD_ISSUE
             DS_HEAD2_WIDE3 X3LD_T8 X3LD_MIX8)
_WAVE_KNOBS=("${_WAVE_FLAGS[@]}" CED_CHAT CED_DEVICE_WAYS PF_QK PF_PIPE PF_ENGRAM_REUSE STREAM_LAYOUT)

wave_bulk_ready() {
  [[ "$COMM_BACKEND" == roce && "$ROCE_BULK" == 1 && "$ROCE_CHUNKED_KB" == 0 ]]
}

wave_kv_ready() {
  wave_bulk_ready && [[ "$KV_SPLIT" == 1 && "${KV_SPLIT_COMPACT,,}" =~ ^(1|on|yes|true)$ && "$KV_SPLIT_DEDUP" == 1 ]]
}

# ReplayImage.validLayout needs sessions, replay and the DSpark blocks.
wave_ced_image_ready() {
  [[ "$DRAFTS" == 1 && "$SESSIONS" == 1 && "$PREFILL_MODE" == replay &&
     ( "$PARALLEL" == 1 || "$SESSION_SLOTS" == 1 ) ]]
}

# Match the allocated slot count checked in start.sh. Replay banks are configured separately.
wave_ced_device_ready() {
  wave_ced_image_ready && [[ "$PREFILL_PIECES" == 1 && "$PARALLEL" =~ ^([1-9]|1[0-6])$ ]]
}

wave_defaults() {
  local name alias eff_qk eff_tbl eff_issue eff_ced_draft eff_ced_dev default_ced_dev=0
  local -A defaults=()
  case "$PROFILE" in
    quality|rb-quality)
      defaults[SHARED16_COMBINE]=1
      defaults[SHARED16_DUAL]="${SHARED16_COMBINE:-${TF_DSV41_SHARED16_COMBINE:-1}}"
      defaults[GM_FIXED]=1
      if [[ "$DS_HEAD2" == 1 && "$DS_HEAD2_MAX_ROWS" == 40 ]]; then
        defaults[DS_HEAD2_WIDE3]=1
      fi
      if [[ "$PROFILE" == quality && "$ENGRAM_X8" == 1 ]]; then
        defaults[ENGRAM_X8_TP]=1
      fi
      ;;
    turbo|sprint)
      defaults[GM_FIXED]=1
      [[ "$ENGRAM_X8" != 1 ]] || defaults[ENGRAM_X8_TP]=1
      ;;
  esac
  if [[ "$ATTN_PF_CUDA" == 1 ]]; then
    defaults[PF_QK]=2
    eff_qk="${PF_QK:-${TF_DSV41_PF_QK:-2}}"
    if [[ "$eff_qk" == 2 ]]; then
      defaults[PF_TABLE]=1
      eff_tbl="${PF_TABLE:-${TF_DSV41_PF_TABLE:-1}}"
      if [[ "$eff_tbl" == 1 ]]; then defaults[PF_PIPE]=2; fi
    fi
    if [[ "$STREAM_RB" == 4 ]]; then defaults[STREAM_LAYOUT]=4; fi
  fi
  if [[ "$PF_16K" == 0 && "$PF_8K" == 1 ]]; then defaults[PF_ENGRAM_REUSE]=2; fi
  defaults[CED_DRAFT_VALID]=1
  eff_ced_draft="${CED_DRAFT_VALID:-${TF_DSV41_CED_DRAFT_VALID:-1}}"
  if wave_ced_image_ready; then defaults[CED_REPLAY_IMAGE]=1; fi
  if wave_ced_device_ready; then default_ced_dev="$eff_ced_draft"; fi
  defaults[CED_DEVICE]="$default_ced_dev"
  eff_ced_dev="${CED_DEVICE:-${TF_DSV41_CED_DEVICE:-$default_ced_dev}}"
  if [[ "$eff_ced_draft" == 1 && "$eff_ced_dev" == 1 ]]; then
    defaults[CED_FINAL]=1
    defaults[CED_DEVICE_WAYS]=4
    defaults[CED_CHAT]=2
  else
    defaults[CED_DEVICE_WAYS]=1
  fi
  [[ "$DENSE3_MINB4" != 1 ]] || defaults[DENSE_PDL]=1
  if [[ "$R1" == 1 && "$KV_NORM_STORE" == 1 && "$DENSE3_MINB4" == 1 ]]; then defaults[QKV_COLS]=1; fi
  [[ "$LIN2" != 1 && "$LIN2" != 2 ]] || defaults[LIN3]=1
  if [[ "$X3LD_EPI" == 1 ]]; then
    defaults[X3LD_ISSUE]=1
    # Respect either spelling of the issue/t8 overrides before enabling dependent kernels.
    eff_issue="${X3LD_ISSUE:-${TF_DSV41_X3LD_ISSUE:-1}}"
    defaults[X3LD_T8]="$eff_issue"
    if [[ "$eff_issue" == 1 ]]; then
      defaults[X3LD_MIX8]="${X3LD_T8:-${TF_DSV41_X3LD_T8:-1}}"
    fi
  fi
  if [[ "$PROFILE" != sprint ]] && wave_kv_ready; then defaults[KV_BULK_PREFIX]=1; fi
  for name in "${_WAVE_KNOBS[@]}"; do
    alias=TF_DSV41_$name
    printf -v "$name" '%s' "${!name:-${!alias:-${defaults[$name]:-0}}}"
  done
}
# Resolve default FRONT_SPLIT before wave_defaults() so sprint/turbo FRONT_SPLIT=wkv disables QKV_COLS cleanly
# unless QKV_COLS=1 was explicitly requested.
_v170_set_default() {
  local name=$1 def=$2 alias="TF_DSV41_$1"
  if [[ -z "${!name+x}" ]]; then
    if [[ -n "${!alias+x}" ]]; then
      printf -v "$name" '%s' "${!alias}"
    else
      printf -v "$name" '%s' "$def"
    fi
  fi
}
_v170_set_default FRONT_SPLIT off
case "$FRONT_SPLIT" in
  wkv|mhc,wkv|wkv,mhc) QKV_COLS="${QKV_COLS:-${TF_DSV41_QKV_COLS:-0}}" ;;
esac
wave_defaults

v170_defaults() {
  local active=0
  case "$PROFILE" in turbo|quality|rb-quality|sprint) active=1 ;; esac
  local pack12_def=off pack12_l2f_def=0 topk_def=0 choose_def=serial mhc_st_def=0
  local c1_tpl_def=0 gcopy_def=0 vcut_def=0 cchain_def=0 cdot_def=0
  local max_rows_ok=0
  [[ -z "$LOOKUP_MAX_ROWS" || "$LOOKUP_MAX_ROWS" =~ ^([5-9]|1[0-6])$ ]] && max_rows_ok=1
  if (( active )); then
    pack12_def=both
    mhc_st_def=1
    if [[ "$TP" == 2 && "$DRAFTS" == 1 && "${TF_DSV41_DRAFT_GRAPHS:-1}" == 1 ]]; then
      topk_def=1
      choose_def=par
    fi
    if [[ "$DRAFTS" == 1 && "$LOOKUP" == 1 && "$COPY_DRAFTER" == 1 ]]; then
      (( max_rows_ok )) && c1_tpl_def=1
      if [[ "$TP" == 2 && "$GRAMMAR" == 1 ]] && (( max_rows_ok )); then
        gcopy_def=2
      fi
      [[ "${TF_DSV41_LANE_ALLOC:-0}" == 0 ]] && cchain_def=1
      [[ "${COPY_REWRITE:-${TF_DSV41_COPY_REWRITE:-4}}" == 4 ]] && cdot_def=1
    fi
  fi
  if [[ ( "$PROFILE" == quality || "$PROFILE" == turbo ) && "$PARALLEL" =~ ^([2-9]|1[0-6])$ &&
        "$PREFILL_PIECES" == 1 && "$OWN_PREFILL" == 1 && "${PREFILL_OLDEST_PCT:-0}" == 0 ]]; then
    vcut_def=1
  fi
  _v170_set_default PACK12 "$pack12_def"
  if (( active )) && [[ ( "$PACK12" == router || "$PACK12" == both ) && "$L2PF" == 1 ]]; then
    pack12_l2f_def=1
  fi
  _v170_set_default PACK12_L2PF_F "$pack12_l2f_def"
  _v170_set_default DRAFT_TOPK "$topk_def"
  local markov_def=0 l2_olate_def=0 reindex_def=0 bus_pieces_def=0 bus_lead_def=0
  if (( active )); then
    if [[ "$TP" == 2 && "$DRAFTS" == 1 && "$PARALLEL" =~ ^([1-9]|1[0-6])$ &&
          "${DRAFT_GRAPHS:-1}" == 1 && "${TF_DSV41_DRAFT_GRAPHS:-1}" == 1 &&
          "${TF_DSV41_DRAFTS:-1}" == 1 && "${TF_DSV41_SLOTS:-$PARALLEL}" == "$PARALLEL" &&
          "${TF_DSV41_SLOT_DRAFTS:-1}" == 1 &&
          "${EXTRA_TF_ENV:-}" != *TF_DSV41_SLOT_DRAFTS=0* &&
          "${EXTRA_TF_ENV:-}" != *TF_DSV41_DRAFT_GRAPHS=0* ]]; then
      markov_def=1
    fi
    if [[ "$TP" == 2 && "$BRANCHES" == 1 ]]; then
      reindex_def=1
      [[ "$L2PF" == 1 ]] && l2_olate_def=1
    fi
    if [[ "$TP" == 2 && "$L2PF" == 1 ]]; then
      bus_pieces_def=4
      if [[ "$PROFILE" == quality || "$PROFILE" == rb-quality ]]; then
        if [[ -z "$_v170_o_mb" ]]; then _v170_o_mb=6; L2PF_O_MB=6; fi
        if [[ -z "$_v170_f_mb" ]]; then _v170_f_mb=10.75; L2PF_F_MB=10.75; fi
        if [[ -z "$_v170_pace_explicit" ]]; then L2PF_PACE_GBPS=200; fi
      fi
    fi
  fi
  _v170_set_default DRAFT_FULL_MARKOV "$markov_def"
  _v170_set_default L2PF_O_LATE "$l2_olate_def"
  _v170_set_default REINDEX_FIRST "$reindex_def"
  _v170_set_default BUS_PIECES "$bus_pieces_def"
  [[ "$BUS_PIECES" != 0 ]] && (( active )) && [[ "$TP" == 2 && "$L2PF" == 1 ]] && bus_lead_def=18
  _v170_set_default BUS_LEAD_US "$bus_lead_def"
  _v170_set_default CHOOSE "$choose_def"
  _v170_set_default PF_MHC_STORES "$mhc_st_def"
  _v170_set_default C1_TEMPLATE_DRAFT "$c1_tpl_def"
  _v170_set_default GRAMMAR_COPY "$gcopy_def"
  _v170_set_default VISION_CUT_IN "$vcut_def"
  _v170_set_default COPY_CHAIN "$cchain_def"
  _v170_set_default COPY_DOT "$cdot_def"
}
v170_defaults

# Resolve GB10-verified ArcFlash v1.8.0 defaults per profile (explicit overrides including 0 or empty always win).
# BLOCK_VERIFY (0316) + DRAFT_TEMP_SCALE_TOPK/FLOOR (0325) stay opt-in (0/unset) after live ReceiptBench C4 (-4.3%)
# and sprint C4 (-5.0%) gates showed host whole-row gather contention at C=4 despite C1 T=0.6 gains.
v180_defaults() {
  local active=0
  case "$PROFILE" in turbo|quality|rb-quality|sprint) active=1 ;; esac
  local fast_bpe_def=0 l39_def=0 ced_pfx_def=0 ced_lp_def=0 tko_def=0 hmem_def=0 ccomm_def=0 pfd_narrow_def=0
  local pf_search_def=0 pf_router_def=0
  if (( active )); then
    fast_bpe_def=1
    l39_def=1
    tko_def=1
    hmem_def=1
    ccomm_def=1
    pfd_narrow_def=1
    [[ "${CED_DEVICE:-0}" == 1 ]] && ced_pfx_def=1
  fi
  # 0313: dual-rank prefill search & router split (+1.5% 32K, +1.6% 96K, +1.0% 131K, 21/21 SHAs on sprint KV_SPLIT=0)
  if [[ "$PROFILE" == sprint && "${KV_SPLIT:-0}" == 0 ]]; then
    pf_search_def=all
    pf_router_def=1
  fi
  _v170_set_default FAST_BPE "$fast_bpe_def"
  _v170_set_default L39_PRUNE "$l39_def"
  _v170_set_default CED_PREFIX "$ced_pfx_def"
  # 0339: CED prefix reuse on reply-logprobs requests (0.00000000 max_abs_lp_delta cold-vs-warm top-20 on GB10)
  if (( active )) && [[ "${CED_DEVICE:-0}" == 1 && "${CED_PREFIX:-0}" == 1 && "${CED_FINAL:-0}" == 1 && ( "${CED_CHAT:-0}" == 1 || "${CED_CHAT:-0}" == 2 ) ]]; then
    ced_lp_def=1
  fi
  _v170_set_default CED_REPLY_LOGPROBS "$ced_lp_def"
  _v170_set_default TOOL_KEY_ORDER "$tko_def"
  _v170_set_default HOST_MEMORY "$hmem_def"
  _v170_set_default CALIB_COMM "$ccomm_def"
  _v170_set_default PF_DENSE_NARROW "$pfd_narrow_def"
  _v170_set_default PF_SEARCH_SPLIT "$pf_search_def"
  _v170_set_default PF_ROUTER_SPLIT "$pf_router_def"
}
v180_defaults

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
  local hard=2.0 ws default_ws=3.2
  case "$PROFILE" in quality|rb-quality) default_ws=1.4 ;; esac
  if [[ "$FLOOR_HARD_GIB" =~ ^[0-9]+(\.[0-9]+)?$ ]] && LC_ALL=C awk -v v="$FLOOR_HARD_GIB" 'BEGIN { exit !(v + 0 == v + 0 && v >= 0) }'; then
    hard=$FLOOR_HARD_GIB
  fi
  if [[ -z "$PF_WS_FLOOR_GIB" ]]; then
    PF_WS_FLOOR_GIB=$(LC_ALL=C awk -v h="$hard" -v floor="$default_ws" 'BEGIN {
      v = (h > floor ? h : floor)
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

# Auto-headroom guardrail for 4.0M split-KV profiles (KV_SPLIT=1, default POOL_TOKENS=4194304):
# Protects non-attic and desktop-GUI Sparks from OOM / memguard kills when PF_8K (3.02 GiB) or
# dsv41-vision big-image wakeups (~3.0-4.5 GiB spike on worker) collide with a 4.14 GiB KV pool.
# Headless rigs with spark-attic active on both ranks and >=114 GiB pre-boot stay untouched at 4.0M.
# Usage: apply_headroom_guardrail <attic_r0:0|1> <attic_r1:0|1> [min_preboot_gib]
apply_headroom_guardrail() {
  local attic0="${1:-0}" attic1="${2:-0}" min_gib="${3:-}"
  [[ "${AUTO_HEADROOM_GUARDRAIL:-1}" == 1 ]] || return 0
  (( _POOL_TOKENS_DEFAULTED )) || return 0
  [[ "${KV_SPLIT:-0}" == 1 ]] || return 0
  (( POOL_TOKENS > 2097152 )) || return 0

  local have_attic=0
  (( attic0 == 1 && attic1 == 1 )) && have_attic=1
  local low_band=0 heavy_gui=0
  if [[ "$min_gib" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    LC_ALL=C awk -v m="$min_gib" 'BEGIN { exit !(m < 114.0) }' && low_band=1
    LC_ALL=C awk -v m="$min_gib" 'BEGIN { exit !(m < 111.0) }' && heavy_gui=1
  fi

  if (( have_attic && ! low_band )); then
    return 0
  fi

  local old_pool="$POOL_TOKENS" target_pool reason tip=""
  if (( heavy_gui )); then
    target_pool=1048576
    reason="low pre-boot MemAvailable (${min_gib} GiB < 111 GiB, likely desktop GUI)"
    tip=" Also consider VISION_ADAPTIVE_TOKENS=1 for large images."
  elif (( low_band )); then
    target_pool=1572864
    reason="tight pre-boot MemAvailable (${min_gib} GiB < 114 GiB)"
    tip=" Also consider VISION_ADAPTIVE_TOKENS=1 for large images."
  else
    target_pool=2097152
    reason="spark-attic inactive on rank(s) (rank0=$attic0 rank1=$attic1; -1.91 GiB carveout)"
  fi

  POOL_TOKENS="$target_pool"
  local extra=""
  if (( low_band )); then
    if (( ! _PF_WS_FLOOR_EXPLICIT )) && LC_ALL=C awk -v w="${PF_WS_FLOOR_GIB:-0}" 'BEGIN { exit !(w < 2.0) }'; then
      PF_WS_FLOOR_GIB="2.0"
      extra+=", PF_WS_FLOOR_GIB=2.0"
    fi
    if (( ! _GRAPH_FLOOR_EXPLICIT )) && LC_ALL=C awk -v g="${GRAPH_FLOOR_GIB:-0}" 'BEGIN { exit !(g < 4.0) }'; then
      GRAPH_FLOOR_GIB="4.0"
      extra+=", GRAPH_FLOOR_GIB=4.0"
    fi
    if (( ! _GRAPHS_MAX_EXPLICIT && GRAPHS_MAX > 32 )); then
      GRAPHS_MAX=32
      extra+=", GRAPHS_MAX=32"
    fi
    if (( ! _VISION_IDLE_UNLOAD_EXPLICIT )) && [[ "${VISION:-0}" == 1 ]] && (( VISION_IDLE_UNLOAD_S == 0 || VISION_IDLE_UNLOAD_S > 15 )); then
      VISION_IDLE_UNLOAD_S=15
      extra+=", VISION_IDLE_UNLOAD_S=15"
    fi
  fi
  warn "Auto-headroom guardrail: ${reason}; stepping default POOL_TOKENS ${old_pool} -> ${POOL_TOKENS}${extra}. Install spark-attic (headless) or set POOL_TOKENS=4194304 explicitly to override.${tip}"
}

check_session_disk_knobs() {
  [[ "$SESSION_ASYNC" =~ ^[01]$ ]] || die "SESSION_ASYNC must be 0 or 1"
  [[ "$SESSION_DISK_KEEP" == all || "$SESSION_DISK_KEEP" =~ ^[1-9][0-9]{0,2}$ ]] ||
    die "SESSION_DISK_KEEP must be all or an integer from 1 to 999"
  check_nonneg_finite_gib SESSION_DISK_GIB "$SESSION_DISK_GIB"
}

check_session_fairness() {
  check_nonneg_finite_gib SESSION_DISK_FLOOR_GIB "$SESSION_DISK_FLOOR_GIB"
  [[ "$PREFILL_OWE_ALONE" =~ ^[01]$ ]] || die "PREFILL_OWE_ALONE must be 0 or 1"
}

# Experimental proposal and prefill settings. Read before restart and
# apply only to ENGINE_ENV. Leave the shared AOT settings untouched.
arc_trial_check() {
  local name alias extra def
  for name in DRAFT_LEARN COPY_REWRITE PF_EXPERT_PAIR; do
    alias="TF_DSV41_$name"
    if [[ -n "${!name-}" && -n "${!alias-}" && "${!name}" != "${!alias}" ]]; then
      die "Conflicting $name and $alias"
    fi
    def=0
    if [[ "$name" == COPY_REWRITE && "$COPY_DRAFTER" == 1 && "$LOOKUP" == 1 ]]; then
      def=4
    elif [[ "$name" == PF_EXPERT_PAIR && "$PROFILE" == sprint && "$TP" == 2 && "$KV_SPLIT" == 0 && "$PF_16K" == 1 &&
            "$ENC_CQSP64" == 2 && "$ENC_CQSP64_START" == 0 && "$PF_EXPERT_TOPP" == 0 &&
            "${PREFILL_MODE:-replay}" == replay && "${PF_TBO:-0}" == 0 && "$PF_OVERLAP" == 0 &&
            "$PF_OVERLAP_SITE" == 0 && "$PF_PHASE_PROFILE" == 0 && "$PF_ENGRAM_REUSE" == 0 &&
            "${GM_FIXED:-0}" == 0 && "${SHARED16_COMBINE:-0}" == 0 && "${PREFILL_ROWS:-16256}" == 16256 &&
            "$GM_V2" == 1 && "$GM_FP8" == 1 && "$GM_FP8_V2" == 1 && "$PF_DENSE_FP8" == 1 &&
            "$MHC_PF_SPLIT" == 1 && "$MHC_PF_FUSED" == 1 && "$ROUTER_OWN" == 1 && "$ATTN_PF_CUDA" == 1 ]]; then
      def=2
    fi
    printf -v "$name" '%s' "${!name:-${!alias:-$def}}"
    case "${!name}" in
      0|1|2) ;;
      3|4) [[ "$name" != PF_EXPERT_PAIR ]] || die "$name outside trial range" ;;
      *) die "$name outside trial range" ;;
    esac
  done
  COPY_HISTORY="${COPY_HISTORY:-profile}"
  case "$COPY_HISTORY" in profile|0|1) ;; *) die "COPY_HISTORY must be profile, 0 or 1" ;; esac
  for extra in ${EXTRA_TF_ENV:-}; do
    case "${extra%%=*}" in
      TF_DSV41_DRAFT_LEARN|TF_DSV41_COPY_REWRITE|TF_DSV41_PF_EXPERT_PAIR)
        die "Pass the trial flags directly so both ranks validate them" ;;
      TF_DSV41_HYBRID_FULL_HISTORY)
        [[ "$COPY_HISTORY" == profile ]] || die "Remove the extra history setting before using COPY_HISTORY" ;;
      TF_DSV41_TREE|TF_DSV41_LANE_ALLOC)
        [[ "$DRAFT_LEARN" == 0 || "${extra#*=}" == 0 ]] || die "DRAFT_LEARN needs straight-line draft windows" ;;
    esac
  done
  if [[ "$DRAFT_LEARN" != 0 ]]; then
    [[ "$DRAFTS" == 1 ]] || die "DRAFT_LEARN requires DRAFTS=1"
  fi
  if [[ "$COPY_REWRITE" != 0 ]]; then
    [[ "$COPY_DRAFTER" == 1 && "$LOOKUP" == 1 ]] || die "COPY_REWRITE requires COPY_DRAFTER=1 and LOOKUP=1"
  fi
  if [[ "$COPY_HISTORY" != profile ]]; then
    [[ "$HYBRID_SPARK" == 1 ]] || die "COPY_HISTORY requires HYBRID_SPARK=1"
  fi
  if [[ "$PF_EXPERT_PAIR" != 0 ]]; then
    [[ "$PROFILE" == sprint && "$TP" == 2 && "$KV_SPLIT" == 0 && "$PF_16K" == 1 &&
       "$ENC_CQSP64" == 2 && "$ENC_CQSP64_START" == 0 && "$PF_EXPERT_TOPP" == 0 &&
       "${PREFILL_MODE:-replay}" == replay && "${PF_TBO:-0}" == 0 && "$PF_OVERLAP" == 0 &&
       "$PF_OVERLAP_SITE" == 0 && "$PF_PHASE_PROFILE" == 0 && "$PF_ENGRAM_REUSE" == 0 &&
       "${GM_FIXED:-0}" == 0 && "${SHARED16_COMBINE:-0}" == 0 && "${PREFILL_ROWS:-16256}" == 16256 &&
       "$GM_V2" == 1 && "$GM_FP8" == 1 && "$GM_FP8_V2" == 1 && "$PF_DENSE_FP8" == 1 &&
       "$MHC_PF_SPLIT" == 1 && "$MHC_PF_FUSED" == 1 && "$ROUTER_OWN" == 1 && "$ATTN_PF_CUDA" == 1 ]] ||
      die "PF_EXPERT_PAIR requires the unmodified Sprint TP2 16K replay path with profiling off"
  fi
}

arc_trial_apply() {
  local name arg
  local -a kept=()
  for name in VERIFY40 IDX_BLK8 IDX_DIRECT COPY_CHAIN COPY_DOT PREFILL_LONG_512 PREFILL_PACE2; do
    [[ "${!name}" == 0 ]] || ENGINE_ENV+=("TF_DSV41_$name=${!name}")
  done
  for name in DRAFT_LEARN COPY_REWRITE PF_EXPERT_PAIR; do
    [[ "${!name}" == 0 ]] || ENGINE_ENV+=("TF_DSV41_$name=${!name}")
  done
  if [[ "$COPY_HISTORY" != profile ]]; then
    for arg in "${ENGINE_ENV[@]}"; do
      [[ "${arg%%=*}" == TF_DSV41_HYBRID_FULL_HISTORY ]] || kept+=("$arg")
    done
    ENGINE_ENV=("${kept[@]}")
    [[ "$COPY_HISTORY" == 0 ]] || ENGINE_ENV+=("TF_DSV41_HYBRID_FULL_HISTORY=1")
  fi
}
# End of runtime trial settings.

# Runtime-only learned proposals. Paths are basenames in rank zero's
# private cache. No side files are needed on the follower or at prepare.
arc_fit_check() {
  local name alias extra value base file
  for name in DRAFT_CENSUS DRAFT_SELECTOR DRAFT_ADAPTER DRAFT_EXTRA DRAFT_GAIN DRAFT_STAGES DRAFT_MAX_GREEDY_SLOTS DRAFT_MAX_SAMPLED_SLOTS DRAFT_RECORDS DRAFT_PACK; do
    alias="TF_DSV41_$name"
    if [[ -n "${!name-}" && -n "${!alias-}" && "${!name}" != "${!alias}" ]]; then
      die "Conflicting $name and $alias"
    fi
    case "$name" in
      DRAFT_PACK) base="" ;;
      DRAFT_RECORDS) base=4096 ;;
      DRAFT_MAX_GREEDY_SLOTS|DRAFT_MAX_SAMPLED_SLOTS) base=32 ;;
      DRAFT_GAIN) base=100 ;;
      DRAFT_STAGES) base=5 ;;
      *) base=0 ;;
    esac
    value="${!name:-${!alias:-$base}}"
    printf -v "$name" '%s' "$value"
    if [[ "$name" != DRAFT_PACK ]]; then
      [[ "$value" =~ ^(0|[1-9][0-9]{0,6})$ ]] || die "Invalid unsigned decimal $name"
    fi
  done
  [[ -z "${TF_DSV41_DRAFT_TAG:-}" && -z "${DRAFT_TAG:-}" ]] || die "Draft identity is computed from the model"
  (( DRAFT_CENSUS <= 2 && DRAFT_SELECTOR <= 2 && DRAFT_ADAPTER <= 2 &&
     DRAFT_STAGES >= 1 && DRAFT_STAGES <= 5 && DRAFT_EXTRA <= 64 && DRAFT_GAIN <= 300 &&
     DRAFT_MAX_GREEDY_SLOTS <= 32 && DRAFT_MAX_SAMPLED_SLOTS <= 32 &&
     DRAFT_RECORDS >= 1 && DRAFT_RECORDS <= 1000000 )) || die "Learned draft control outside supported range"
  (( ! DRAFT_CENSUS || ! (DRAFT_ADAPTER || DRAFT_SELECTOR) )) || die "Collect the baseline with both fitted components disabled"
  (( ! DRAFT_ADAPTER || ! DRAFT_SELECTOR || DRAFT_ADAPTER == DRAFT_SELECTOR )) || die "Both fitted components must use the same mode"
  (( ! DRAFT_EXTRA || DRAFT_ADAPTER )) || die "Extra proposals require the adapter"
  for extra in ${EXTRA_TF_ENV:-}; do
    case "${extra%%=*}" in
      TF_DSV41_DRAFT_CENSUS|TF_DSV41_DRAFT_SELECTOR|TF_DSV41_DRAFT_ADAPTER|TF_DSV41_DRAFT_PACK|TF_DSV41_DRAFT_TAG|TF_DSV41_DRAFT_EXTRA|TF_DSV41_DRAFT_RECORDS|TF_DSV41_DRAFT_GAIN|TF_DSV41_DRAFT_STAGES|TF_DSV41_DRAFT_MAX_GREEDY_SLOTS|TF_DSV41_DRAFT_MAX_SAMPLED_SLOTS)
        die "Pass fitted draft controls directly" ;;
      TF_DSV41_TREE|TF_DSV41_LANE_ALLOC)
        (( ! (DRAFT_CENSUS || DRAFT_SELECTOR || DRAFT_ADAPTER) )) || [[ "${extra#*=}" == 0 ]] || die "Learned draft requires flat DSpark windows" ;;
      TF_DSV41_EXPERT_TOPP|TF_DSV41_PF_EXPERT_TOPP|TF_DSV41_PREPARED_KEY)
        (( ! (DRAFT_CENSUS || DRAFT_SELECTOR || DRAFT_ADAPTER) )) || die "Set target and expert settings directly for fitted drafts" ;;
    esac
  done
  if (( ! (DRAFT_CENSUS || DRAFT_SELECTOR || DRAFT_ADAPTER) )); then return 0; fi
  [[ "$DRAFTS" == 1 && "$DRAFT_LEARN" == 0 ]] || die "Fitted drafts need DRAFTS=1 and DRAFT_LEARN=0"
  if [[ "$DRAFT_CENSUS" == 1 ]]; then return 0; fi
  [[ "$DRAFT_PACK" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,119}$ ]] || die "DRAFT_PACK must be a single cache filename"
  file="$RUNTIME_CACHE_DIR/$DRAFT_PACK"
  if [[ "$DRAFT_CENSUS" == 2 ]]; then
    [[ ! -e "$file" && ! -L "$file" ]] || die "Use a new DRAFT_PACK filename for collection"
  else
    [[ -f "$file" && -r "$file" && ! -L "$file" ]] || die "DRAFT_PACK must be a readable regular cache file"
  fi
  # All checks here run before either service is stopped. Match a normal
  # HF snapshot by metadata, model, profile and effective expert controls.
  ARC_FIT_TAG="$(python3 -I -B - "$MODEL_DIR" "$MODEL_REPO" "$MODEL_NAME" "$PROFILE" "${EXPERT_TOPP:-}" \
    "$PF_EXPERT_TOPP" "${PREPARED_KEY:-}" "${ENGRAM_REVISION:-}" "$DRAFT_CENSUS" "$file" "$DRAFT_SELECTOR" "$DRAFT_ADAPTER" "$DRAFT_EXTRA" <<'PYFIT'
import hashlib, os, stat, struct, sys
root, *values = sys.argv[1:9]
census, path, selector, adapter, extra = sys.argv[9:]
digest = hashlib.sha256(b"arcflash-fit-0281-v3\0")
for key in values:
    digest.update(os.fsencode(key) + b"\0")
for name in ("config.json", "model.safetensors.index.json"):
    with open(os.path.join(root, name), "rb") as meta:
        body = meta.read(128 * 1024 * 1024 + 1)
        if not 0 < len(body) <= 128 * 1024 * 1024:
            raise SystemExit("Invalid checkpoint metadata size")
        digest.update(hashlib.sha256(body).digest())
if census != "2":
    def checked(f, size):
        b = f.read(size)
        if len(b) != size or hashlib.sha256(b).digest() != f.read(32):
            raise SystemExit("Incomplete or corrupt draft pack")
        return b
    with os.fdopen(os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK), "rb") as f:
        if not stat.S_ISREG(os.fstat(f.fileno()).st_mode):
            raise SystemExit("Invalid draft pack")
        magic, target, v, d, c, mask, rank, block = struct.unpack("<8s32s6I", checked(f, 64))
        requested = (int(selector) != 0) + 2 * (int(adapter) != 0)
        if (magic != b"AFDSPK03" or target != digest.digest() or rank != 8 or block != 5
            or mask not in (1, 2, 3) or requested & mask != requested
            or not (2 <= v <= 262144 and 1 <= d <= 5120 and 1 <= c <= 128)):
            raise SystemExit("Draft pack target, dimensions or components differ")
        ids = struct.unpack("<64I", checked(f, 256))
        live = [i for i in ids if i != 0xffffffff]
        if (ids[:len(live)] != tuple(live) or len(set(live)) != len(live)
            or any(i >= v for i in live) or len(live) < int(extra) or (live and not mask & 2)):
            raise SystemExit("Draft pack extra IDs differ")
        n = (2*v+d+1 if mask & 1 else 0) + (v+d+64 if mask & 2 else 0)
        checked(f, n*32)
        if f.read(1):
            raise SystemExit("Draft pack has trailing bytes")
print(digest.hexdigest())
PYFIT
)" || die "Check the draft pack and model metadata before starting"
  [[ "$ARC_FIT_TAG" =~ ^[a-f0-9]{64}$ ]] || die "Missing draft fingerprint"
}

arc_fit_apply() {
  local name
  if (( ! (DRAFT_CENSUS || DRAFT_SELECTOR || DRAFT_ADAPTER) )); then return 0; fi
  for name in DRAFT_CENSUS DRAFT_SELECTOR DRAFT_ADAPTER DRAFT_GAIN DRAFT_STAGES DRAFT_EXTRA DRAFT_MAX_GREEDY_SLOTS DRAFT_MAX_SAMPLED_SLOTS DRAFT_RECORDS; do
    ENGINE_ENV+=("TF_DSV41_$name=${!name}")
  done
  if [[ "$DRAFT_CENSUS" != 1 ]]; then
    ENGINE_ENV+=("TF_DSV41_DRAFT_PACK=/cache/$DRAFT_PACK" "TF_DSV41_DRAFT_TAG=$ARC_FIT_TAG")
  fi
}
# End of fitted proposal settings.

check_v170_knobs() {
  local key extra raw
  for key in PACK12_L2PF_F C1_TEMPLATE_DRAFT VISION_CUT_IN DRAFT_TOPK PF_MHC_STORES PAGE_SORT DRAFT_FULL_MARKOV L2PF_O_LATE REINDEX_FIRST; do
    raw=TF_DSV41_$key
    [[ "${!key}" == 0 || "${!key}" == 1 ]] || die "$key must be 0 or 1"
    [[ "${!raw:-${!key}}" == "${!key}" ]] || die "$key conflicts with $raw"
    [[ "${!key}" == 0 || "$TP" == 2 ]] || die "$key requires TP=2"
  done
  local l2_trial=0
  for key in BUS_PIECES BUS_LEAD_US L2PF_O_MB L2PF_F_MB L2PF_PACE_GBPS; do
    raw=TF_DSV41_$key
    [[ "${!raw:-${!key}}" == "${!key}" ]] || die "$key conflicts with $raw"
  done
  [[ "$BUS_PIECES" =~ ^(0|[1-9]|[1-5][0-9]|6[0-4])$ ]] || die "BUS_PIECES must be 0..64"
  [[ "$BUS_LEAD_US" =~ ^(0|[1-9]|[1-5][0-9]|6[0-3])$ ]] || die "BUS_LEAD_US must be 0..63"
  [[ "$BUS_PIECES" != 0 || "$BUS_LEAD_US" == 0 ]] || die "BUS_LEAD_US needs BUS_PIECES=1..64"
  [[ "$L2PF_O_LATE$REINDEX_FIRST" == 00 || "$BRANCHES" == 1 ]] || die "L2PF_O_LATE and REINDEX_FIRST require BRANCHES=1"
  if [[ "$BUS_PIECES" != 0 || "$L2PF_O_LATE" == 1 || -n "$_v170_o_mb$_v170_f_mb" ]]; then
    l2_trial=1
    [[ "$TP" == 2 && "$L2PF" == 1 ]] || die "Site budgets, L2PF_O_LATE and BUS_PIECES require TP=2 L2PF=1"
  fi
  for key in L2PF_O_MB L2PF_F_MB L2PF_PACE_GBPS; do
    [[ "$key" != L2PF_O_MB || -n "$_v170_o_mb" ]] || continue
    [[ "$key" != L2PF_F_MB || -n "$_v170_f_mb" ]] || continue
    [[ "${!key}" =~ ^([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$ ]] || die "$key must be numeric"
    if [[ "$key" == L2PF_PACE_GBPS ]]; then
      LC_ALL=C awk -v v="${!key}" 'BEGIN { exit !(v+0 >= 1 && v+0 <= 1800) }' || die "$key must be 1..1800"
    else
      LC_ALL=C awk -v v="${!key}" 'BEGIN { exit !(v*1048576 >= 15.5 && v+0 <= 128) }' || die "$key must round to at least 16 bytes and be at most 128 MiB"
    fi
  done
  if [[ "$DRAFT_FULL_MARKOV" == 1 ]]; then
    [[ "$DRAFTS" == 1 && "$PARALLEL" =~ ^([1-9]|1[0-6])$ && "${DRAFT_GRAPHS:-1}" == 1 &&
       "${TF_DSV41_DRAFT_GRAPHS:-1}" == 1 && "${TF_DSV41_DRAFTS:-1}" == 1 &&
       "${TF_DSV41_SLOTS:-$PARALLEL}" == "$PARALLEL" && "${TF_DSV41_SLOT_DRAFTS:-1}" == 1 ]] ||
      die "DRAFT_FULL_MARKOV requires DRAFTS=1 DRAFT_GRAPHS=1 and PARALLEL=1..16"
  fi
  if [[ "$PACK12_L2PF_F" == 1 ]]; then
    [[ ( "$PACK12" == router || "$PACK12" == both ) && "$L2PF" == 1 ]] ||
      die "PACK12_L2PF_F requires L2PF=1 with PACK12=router or both"
  fi
  case "$CHOOSE" in
    0|off|serial|par) ;;
    *) die "CHOOSE must be serial, 0, off or par" ;;
  esac
  [[ "${TF_DSV41_CHOOSE:-$CHOOSE}" == "$CHOOSE" ]] || die "CHOOSE conflicts with TF_DSV41_CHOOSE"
  local sampling=0
  if [[ "$DRAFT_TOPK" == 1 || "$CHOOSE" == par || "$DRAFT_FULL_MARKOV" == 1 ]]; then
    sampling=1
    [[ "$TP" == 2 && "$DRAFTS" == 1 && "${TF_DSV41_DRAFT_GRAPHS:-1}" == 1 ]] ||
      die "DRAFT_TOPK, CHOOSE=par or DRAFT_FULL_MARKOV requires TP=2 and DRAFTS=1 with draft graphs"
  fi
  if [[ "$PAGE_SORT" == 1 ]]; then
    [[ "$ARENA" == pack && "${TF_DSV41_ARENA:-pack}" == pack ]] || die "PAGE_SORT requires ARENA=pack"
  fi
  if [[ "$C1_TEMPLATE_DRAFT" == 1 ]]; then
    [[ "$DRAFTS" == 1 && "$LOOKUP" == 1 && "$COPY_DRAFTER" == 1 ]] ||
      die "C1_TEMPLATE_DRAFT requires DRAFTS=1 LOOKUP=1 COPY_DRAFTER=1"
    [[ -z "$LOOKUP_MAX_ROWS" || "$LOOKUP_MAX_ROWS" =~ ^([5-9]|1[0-6])$ ]] ||
      die "C1_TEMPLATE_DRAFT requires LOOKUP_MAX_ROWS unset or 5..16"
  fi
  if [[ "$VISION_CUT_IN" == 1 ]]; then
    [[ "$PARALLEL" =~ ^([2-9]|1[0-6])$ && "$PREFILL_PIECES" == 1 && "$OWN_PREFILL" == 1 && "${PREFILL_OLDEST_PCT:-0}" == 0 ]] ||
      die "VISION_CUT_IN requires PARALLEL=2..16 PREFILL_PIECES=1 OWN_PREFILL=1 PREFILL_OLDEST_PCT=0"
  fi
  for key in ENGRAM_OFF_PLAN GAP DENSE_K12_W8 LOOP_GUARD_STOP; do
    [[ "${!key}" == 0 || "${!key}" == 1 ]] || die "$key must be 0 or 1"
  done
  [[ "$LOOP_GUARD_STOP" == 0 || "$LOOP_GUARD" == 1 ]] || die "LOOP_GUARD_STOP requires LOOP_GUARD=1"
  [[ "$DENSE_K12_W8" == 0 || "$R1" == 1 ]] || die "DENSE_K12_W8 requires R1=1"
  case "$PACK12" in 0|off|router|mhc|both) ;; *) die "PACK12 must be off, router, mhc or both" ;; esac
  case "$FRONT_SPLIT" in
    0|off) ;;
    mhc|wkv|mhc,wkv|wkv,mhc)
      [[ "$TP" == 2 && "$R1" == 1 && "$KV_NORM_STORE" == 1 ]] ||
        die "FRONT_SPLIT requires TP=2 R1=1 KV_NORM_STORE=1"
      [[ "$FRONT_SPLIT" == mhc || "$QKV_COLS" == 0 ]] ||
        die "FRONT_SPLIT wkv conflicts with QKV_COLS=1"
      if [[ "$FRONT_SPLIT" != wkv ]]; then
        [[ "${MHC_DEFER:-${TF_DSV41_MHC_DEFER:-1}}" == 1 && ( "$MHC_DEFER_AT" == off || "$MHC_DEFER_AT" == 0 ) && "$COEF_LATE" == 0 ]] ||
          die "FRONT_SPLIT mhc requires MHC_DEFER=1 MHC_DEFER_AT=off COEF_LATE=0"
      fi ;;
    *) die "FRONT_SPLIT must be off, mhc, wkv or mhc,wkv" ;;
  esac
  if [[ -n "$L2PF_X_MB" ]]; then
    [[ "$L2PF" == 1 && "$L2PF_X_MB" =~ ^[1-9][0-9]{0,2}$ ]] && (( 10#$L2PF_X_MB <= 128 )) ||
      die "L2PF_X_MB requires L2PF=1 and 1..128 whole MiB"
  fi
  for extra in ${EXTRA_TF_ENV:-}; do
    case "${extra%%=*}" in
      TF_DSV41_DRAFT_FULL_MARKOV|TF_DSV41_L2PF_O_LATE|TF_DSV41_REINDEX_FIRST|TF_DSV41_BUS_PIECES|TF_DSV41_BUS_LEAD_US|\
      TF_DSV41_L2PF_O_MB|TF_DSV41_L2PF_F_MB|TF_DSV41_L2PF_PACE_GBPS|\
      TF_DSV41_PACK12_L2PF_F|TF_DSV41_C1_TEMPLATE_DRAFT|TF_DSV41_VISION_CUT_IN|\
      TF_DSV41_DRAFT_TOPK|TF_DSV41_CHOOSE|TF_DSV41_PF_MHC_STORES|TF_DSV41_PAGE_SORT)
        die "Set ${extra%%=*} directly so both ranks validate it" ;;
      TF_DSV41_SLOTS)
        [[ "$sampling$VISION_CUT_IN" == 00 || "${extra#*=}" == "$PARALLEL" ]] || die "Trial conflicts with ${extra%%=*}" ;;
      TF_DSV41_DRAFTS)
        [[ "$sampling$C1_TEMPLATE_DRAFT" == 00 || "${extra#*=}" == 1 ]] || die "Trial conflicts with ${extra%%=*}" ;;
      TF_DSV41_DRAFT_GRAPHS)
        [[ "$sampling" == 0 || "${extra#*=}" == 1 ]] || die "Draft selection requires DRAFT_GRAPHS=1" ;;
      TF_DSV41_ARENA)
        [[ "$PAGE_SORT" == 0 || "${extra#*=}" == pack ]] || die "PAGE_SORT requires ARENA=pack" ;;
      TF_DSV41_COPY_DRAFTER|TF_DSV41_LOOKUP)
        [[ "$C1_TEMPLATE_DRAFT" == 0 || "${extra#*=}" == 1 ]] || die "C1_TEMPLATE_DRAFT conflicts with ${extra%%=*}" ;;
      TF_DSV41_MAX_ROWS)
        [[ "$C1_TEMPLATE_DRAFT" == 0 || "${extra#*=}" =~ ^([5-9]|1[0-6])$ ]] || die "C1_TEMPLATE_DRAFT needs at least five lookup rows" ;;
      TF_DSV41_OWN_PREFILL|TF_DSV41_PREFILL_PIECES)
        [[ "$VISION_CUT_IN" == 0 || "${extra#*=}" == 1 ]] || die "VISION_CUT_IN conflicts with ${extra%%=*}" ;;
      TF_DSV41_PROMPT_TAIL) [[ "$VISION_CUT_IN" == 0 || "${extra#*=}" == verify ]] || die "VISION_CUT_IN needs the verify tail" ;;
      TF_DSV41_PREFILL_OLDEST_PCT) [[ "$VISION_CUT_IN" == 0 || "${extra#*=}" == 0 ]] || die "VISION_CUT_IN conflicts with ${extra%%=*}" ;;
      TF_DSV41_ENGRAM_OFF_PLAN|TF_DSV41_GAP|TF_DSV41_FRONT_SPLIT|TF_DSV41_PACK12|TF_DSV41_DENSE_K12_W8|TF_DSV41_L2PF_X_MB)
        die "Set ${extra%%=*} directly so both ranks validate it" ;;
      TF_DSV41_R1|TF_DSV41_KV_NORM_STORE|TF_DSV41_MHC_DEFER|TF_DSV41_MHC_DEFER_AT|TF_DSV41_COEF_LATE)
        [[ "$FRONT_SPLIT" == off || "$FRONT_SPLIT" == 0 ]] || die "FRONT_SPLIT conflicts with ${extra%%=*} in EXTRA_TF_ENV" ;;
      TF_DSV41_SLOT_DRAFTS)
        [[ "$DRAFT_FULL_MARKOV" == 0 || "${extra#*=}" == 1 ]] || die "DRAFT_FULL_MARKOV needs slot drafts" ;;
      TF_DSV41_BRANCHES)
        [[ "$L2PF_O_LATE$REINDEX_FIRST" == 00 || "${extra#*=}" == 1 ]] || die "Search ordering needs BRANCHES=1" ;;
      TF_DSV41_L2PF)
        [[ "$l2_trial" == 0 || "${extra#*=}" == 1 ]] || die "Prefetch trials need L2PF=1"
        [[ -z "$L2PF_X_MB" ]] || die "L2PF_X_MB conflicts with TF_DSV41_L2PF in EXTRA_TF_ENV"
        [[ "$PACK12_L2PF_F" == 0 || "${extra#*=}" == 1 ]] || die "PACK12_L2PF_F conflicts with ${extra%%=*}" ;;
    esac
  done
}

check_structured_knobs() {
  local extra
  [[ "$IDX_ROWS" =~ ^[012]$ ]] || die "IDX_ROWS must be 0, 1 or 2"
  [[ "${TF_DSV41_IDX_ROWS:-$IDX_ROWS}" == "$IDX_ROWS" ]] || die "IDX_ROWS conflicts with TF_DSV41_IDX_ROWS"
  if [[ "$IDX_ROWS" != 0 ]]; then
    [[ "$TP" == 2 && "$PARALLEL" =~ ^([2-9]|[12][0-9]|3[0-2])$ && "$INDEX_BOUND" == 1 && -z "${TF_DSV41_LAYER_HASH:-}" ]] ||
      die "IDX_ROWS requires TP=2 PARALLEL=2..32 INDEX_BOUND=1 and no layer trace"
  fi
  [[ "$GRAMMAR_COPY" =~ ^[012]$ ]] || die "GRAMMAR_COPY must be 0, 1 or 2"
  [[ "${TF_DSV41_GRAMMAR_COPY:-$GRAMMAR_COPY}" == "$GRAMMAR_COPY" ]] ||
    die "GRAMMAR_COPY conflicts with TF_DSV41_GRAMMAR_COPY"
  if [[ "$GRAMMAR_COPY" != 0 ]]; then
    [[ "$TP" == 2 && "$GRAMMAR" == 1 && "$DRAFTS" == 1 && "$LOOKUP" == 1 && "$COPY_DRAFTER" == 1 ]] ||
      die "GRAMMAR_COPY requires TP=2 GRAMMAR=1 DRAFTS=1 LOOKUP=1 COPY_DRAFTER=1"
    [[ "$GRAMMAR_COPY" != 2 || -z "$LOOKUP_MAX_ROWS" || "$LOOKUP_MAX_ROWS" =~ ^([5-9]|1[0-6])$ ]] ||
      die "GRAMMAR_COPY=2 needs LOOKUP_MAX_ROWS unset or 5..16"
  fi
  for extra in ${EXTRA_TF_ENV:-}; do
    case "${extra%%=*}" in
      TF_DSV41_IDX_ROWS) die "Set IDX_ROWS directly so both ranks validate it" ;;
      TF_DSV41_SLOTS|TF_DSV41_CONTEXT|TF_DSV41_ROWS_CAP|TF_DSV41_LAYER_HASH|TF_DSV41_INDEX_BOUND|TF_DSV41_INDEX_BUDGET_MIB)
        [[ "$IDX_ROWS" == 0 ]] || die "IDX_ROWS conflicts with ${extra%%=*} in EXTRA_TF_ENV" ;;
      TF_DSV41_GRAMMAR_COPY) die "Set GRAMMAR_COPY directly so both ranks validate it" ;;
      TF_DSV41_GRAMMAR|TF_DSV41_DRAFTS|TF_DSV41_LOOKUP|TF_DSV41_COPY_DRAFTER)
        [[ "$GRAMMAR_COPY" == 0 || "${extra#*=}" == 1 ]] || die "GRAMMAR_COPY conflicts with ${extra%%=*}" ;;
      TF_DSV41_MAX_ROWS)
        [[ "$GRAMMAR_COPY" != 2 || "${extra#*=}" =~ ^([5-9]|1[0-6])$ ]] || die "GRAMMAR_COPY=2 needs at least five lookup rows" ;;
    esac
  done
}

check_plus_knobs() {
  local key raw extra alias
  local caps="${ROWS_CAP:-64}" graph="${GRAPH_BUCKET:-2048}"
  for key in VERIFY40 IDX_BLK8 IDX_DIRECT COPY_CHAIN COPY_DOT PREFILL_LONG_512 PREFILL_PACE2; do
    raw=TF_DSV41_$key
    [[ "${!key}" == 0 || "${!key}" == 1 || ( "$key" == IDX_BLK8 && "${!key}" == 2 ) ]] ||
      die "Invalid value for $key. Use 0 or 1, or 2 for IDX_BLK8"
    [[ "${!raw-${!key}}" == "${!key}" ]] || die "$key conflicts with $raw"
    [[ "${!key}" == 0 || "$TP" == 2 ]] || die "$key requires TP=2"
  done
  if [[ "$VERIFY40" == 1 ]]; then
    [[ "$R1" == 1 && "$LIN3" == 1 && "${TF_DSV41_LIN3:-1}" == 1 && "${TF_DSV41_R1:-1}" == 1 &&
       "$PARALLEL" =~ ^([2-9]|[12][0-9]|3[0-2])$ && -z "${TF_DSV41_LAYER_HASH:-}" &&
       "$caps" =~ ^[0-9]{2,3}$ && "$graph" =~ ^[0-9]{2,10}$ ]] &&
      (( 10#$caps >= 48 && 10#$caps <= 128 && 10#$graph >= 48 )) ||
      die "VERIFY40 requires TP2 R1 LIN3, multiple slots, ROWS_CAP and GRAPH_BUCKET >= 48, no layer trace"
  fi
  if [[ "$IDX_DIRECT" == 1 || "$IDX_BLK8" != 0 ]]; then
    [[ "$INDEX_BOUND" == 1 && "${TF_DSV41_INDEX_BOUND:-1}" == 1 && -z "${TF_DSV41_LAYER_HASH:-}" ]] ||
      die "Index trials require INDEX_BOUND=1 and no layer trace"
    [[ "$IDX_DIRECT" == 0 || "$PARALLEL" =~ ^([2-9]|[12][0-9]|3[0-2])$ ]] ||
      die "IDX_DIRECT requires at least two slots"
  fi
  if [[ "$COPY_CHAIN$COPY_DOT" != 00 ]]; then
    [[ "$DRAFTS" == 1 && "$LOOKUP" == 1 && "$COPY_DRAFTER" == 1 && "${TF_DSV41_DRAFTS:-1}" == 1 &&
       "${TF_DSV41_LOOKUP:-1}" == 1 && "${TF_DSV41_COPY_DRAFTER:-1}" == 1 ]] ||
      die "Copy trials require DRAFTS=1 LOOKUP=1 COPY_DRAFTER=1"
    [[ "$COPY_DOT" == 0 || ( "${COPY_REWRITE:-4}" == 4 && "${TF_DSV41_COPY_REWRITE:-4}" == 4 ) ]] ||
      die "COPY_DOT requires COPY_REWRITE=4"
    [[ "$COPY_CHAIN" == 0 || "${TF_DSV41_LANE_ALLOC:-0}" == 0 ]] ||
      die "COPY_CHAIN requires LANE_ALLOC=0"
  fi
  if [[ "$PREFILL_LONG_512$PREFILL_PACE2" != 00 ]]; then
    [[ "$PARALLEL" =~ ^([2-9]|[12][0-9]|3[0-2])$ && "$PREFILL_PIECES" == 1 && "$OWN_PREFILL" == 1 &&
       "${TF_DSV41_PROMPT_TAIL:-verify}" == verify && "${PREFILL_OLDEST_PCT:-0}" == 0 ]] ||
      die "Concurrent prefill trials require multiple slots, owned pieces, verify tail and no oldest reserve"
    [[ "$PREFILL_PACE2" == 0 || "$PARALLEL" != 2 ]] || die "PREFILL_PACE2 needs two decoders and a reader"
  fi
  for extra in ${EXTRA_TF_ENV:-}; do
    alias=${extra%%=*}
    case "$alias" in
      TF_DSV41_VERIFY40|TF_DSV41_IDX_BLK8|TF_DSV41_IDX_DIRECT|TF_DSV41_COPY_CHAIN|TF_DSV41_COPY_DOT|\
      TF_DSV41_PREFILL_LONG_512|TF_DSV41_PREFILL_PACE2)
        die "Set $alias directly so both ranks validate it" ;;
      TF_DSV41_SLOTS)
        [[ "$VERIFY40$IDX_DIRECT$PREFILL_LONG_512$PREFILL_PACE2" == 0000 || "${extra#*=}" == "$PARALLEL" ]] ||
          die "Concurrent trials conflict with $alias" ;;
      TF_DSV41_LIN2|TF_DSV41_LIN3|TF_DSV41_R1|TF_DSV41_ROWS_CAP|TF_DSV41_GRAPH_BUCKET)
        [[ "$VERIFY40" == 0 ]] || die "Set $alias directly for VERIFY40" ;;
      TF_DSV41_LAYER_HASH)
        [[ "$VERIFY40$IDX_DIRECT$IDX_BLK8" == 000 ]] || die "Trial conflicts with $alias" ;;
      TF_DSV41_INDEX_BOUND)
        [[ "$IDX_DIRECT$IDX_BLK8" == 00 || "${extra#*=}" == 1 ]] || die "Index trials require $alias=1" ;;
      TF_DSV41_DRAFTS|TF_DSV41_LOOKUP|TF_DSV41_COPY_DRAFTER)
        [[ "$COPY_CHAIN$COPY_DOT" == 00 || "${extra#*=}" == 1 ]] || die "Copy trials require $alias=1" ;;
      TF_DSV41_LANE_ALLOC)
        [[ "$COPY_CHAIN" == 0 || "${extra#*=}" == 0 ]] || die "COPY_CHAIN requires $alias=0" ;;
      TF_DSV41_PREFILL_PIECES|TF_DSV41_OWN_PREFILL|TF_DSV41_PREFILL_DECODE_ROWS|TF_DSV41_PROMPT_TAIL|TF_DSV41_PREFILL_OLDEST_PCT)
        [[ "$PREFILL_LONG_512$PREFILL_PACE2" == 00 ]] || die "Set $alias directly for concurrent prefill trials" ;;
    esac
  done
}

check_v171_knobs() {
  local extra
  [[ "$PF_SEARCH_SPLIT" =~ ^(0|off|1|stream|all)$ ]] || die "PF_SEARCH_SPLIT must be 0, off, 1, stream or all, not $PF_SEARCH_SPLIT"
  [[ "${TF_DSV41_PF_SEARCH_SPLIT:-$PF_SEARCH_SPLIT}" == "$PF_SEARCH_SPLIT" ]] || die "PF_SEARCH_SPLIT conflicts with TF_DSV41_PF_SEARCH_SPLIT"
  [[ "$PF_ROUTER_SPLIT" =~ ^[01]$ ]] || die "PF_ROUTER_SPLIT must be 0 or 1, not $PF_ROUTER_SPLIT"
  [[ "${TF_DSV41_PF_ROUTER_SPLIT:-$PF_ROUTER_SPLIT}" == "$PF_ROUTER_SPLIT" ]] || die "PF_ROUTER_SPLIT conflicts with TF_DSV41_PF_ROUTER_SPLIT"
  [[ "$ENGRAM_BULK" =~ ^([0-9]|[1-5][0-9]|6[0-4])$ ]] || die "ENGRAM_BULK must be 0..64, not $ENGRAM_BULK"
  [[ "${TF_DSV41_ENGRAM_BULK:-$ENGRAM_BULK}" == "$ENGRAM_BULK" ]] || die "ENGRAM_BULK conflicts with TF_DSV41_ENGRAM_BULK"
  [[ "$PF_IX" =~ ^[01]$ ]] || die "PF_IX must be 0 or 1, not $PF_IX"
  [[ "${TF_DSV41_PF_IX:-$PF_IX}" == "$PF_IX" ]] || die "PF_IX conflicts with TF_DSV41_PF_IX"
  for extra in ${EXTRA_TF_ENV:-}; do
    case "${extra%%=*}" in
      TF_DSV41_PF_SEARCH_SPLIT|TF_DSV41_PF_ROUTER_SPLIT|TF_DSV41_ENGRAM_BULK|TF_DSV41_PF_IX|\
      TF_DSV41_THINKINGLESS_PATH|TF_DSV41_THINKINGLESS_SCALE)
        die "Set ${extra%%=*} directly so both ranks validate it" ;;
    esac
  done
}

check_v180_knobs() {
  local extra key
  for key in BLOCK_VERIFY CED_PREFIX TAIL_TIMING CORPUS_SUFFIX COPY_ADAPT TOOL_KEY_ORDER HOST_MEMORY \
             FAST_BPE ENGRAM_ASYNC ENGRAM_TRACE L39_PRUNE CALIB_COMM COPY_PREDICT PF_DENSE_NARROW; do
    local val="${!key}" tf="TF_DSV41_$key"
    [[ "$val" =~ ^[01]$ ]] || die "$key must be 0 or 1, not $val"
    [[ "${!tf:-$val}" == "$val" ]] || die "$key conflicts with $tf"
  done
  for key in STREAM_GROUP CED_REPLY_LOGPROBS; do
    local val="${!key}" tf="TF_DSV41_$key"
    [[ "$val" =~ ^[01]$ ]] || die "$key must be 0 or 1, not $val"
    [[ "${!tf-$val}" == "$val" ]] || die "$key conflicts with $tf"
  done
  [[ "$TOOL_NAME_ALIAS" =~ ^[01]$ ]] || die "TOOL_NAME_ALIAS must be 0 or 1, not $TOOL_NAME_ALIAS"
  [[ "${TENSORFOLD_TOOL_NAME_ALIAS:-$TOOL_NAME_ALIAS}" == "$TOOL_NAME_ALIAS" ]] || die "TOOL_NAME_ALIAS conflicts with TENSORFOLD_TOOL_NAME_ALIAS"
  [[ "$FIRST_VERIFY_ROWS" =~ ^[012]$ ]] || die "FIRST_VERIFY_ROWS must be 0, 1, or 2, not $FIRST_VERIFY_ROWS"
  [[ "${TF_DSV41_FIRST_VERIFY_ROWS-$FIRST_VERIFY_ROWS}" == "$FIRST_VERIFY_ROWS" ]] || die "FIRST_VERIFY_ROWS conflicts with TF_DSV41_FIRST_VERIFY_ROWS"
  for key in MAX_DRAFT_B6 MAX_DRAFT_B8; do
    local val="${!key}" tf="TF_DSV41_$key"
    [[ "$val" =~ ^[0-5]$ ]] || die "$key must be 0..5, not $val"
    [[ "${!tf-$val}" == "$val" ]] || die "$key conflicts with $tf"
  done
  if [[ "$MAX_DRAFT_B6$MAX_DRAFT_B8" != 00 ]]; then
    [[ "${TF_DSV41_LANE_ALLOC:-0}" == 0 ]] || die "MAX_DRAFT_B6/MAX_DRAFT_B8 require TF_DSV41_LANE_ALLOC=0"
  fi
  [[ -n "$PF_YIELD_ACTIVE_ROWS" ]] || die "PF_YIELD_ACTIVE_ROWS must be 0 or 1024..2048 in steps of 16, not empty"
  check_nonneg_int_range PF_YIELD_ACTIVE_ROWS "$PF_YIELD_ACTIVE_ROWS" 2048
  if (( PF_YIELD_ACTIVE_ROWS != 0 )) && (( PF_YIELD_ACTIVE_ROWS < 1024 || (PF_YIELD_ACTIVE_ROWS % 16) != 0 )); then
    die "PF_YIELD_ACTIVE_ROWS must be 0 or 1024..2048 in steps of 16, not $PF_YIELD_ACTIVE_ROWS"
  fi
  [[ "${TF_DSV41_PF_YIELD_ACTIVE_ROWS-$PF_YIELD_ACTIVE_ROWS}" == "$PF_YIELD_ACTIVE_ROWS" ]] || die "PF_YIELD_ACTIVE_ROWS conflicts with TF_DSV41_PF_YIELD_ACTIVE_ROWS"
  if (( PF_YIELD_ACTIVE_ROWS != 0 )); then
    [[ "$KV_SPLIT" == 0 && "$PARALLEL" =~ ^([2-9]|[12][0-9]|3[0-2])$ && "${PF_ENGRAM_REUSE:-0}" == 0 && \
       "${PREFILL_MODE:-replay}" == replay && "${PF_16K:-0}" == 1 && "${ENGRAM_X8:-0}" != 0 && \
       "${ENGRAM_OWN_PF:-0}" != 0 && "${MHC_PF_SPLIT:-1}" == 1 && "${SHORT_JOIN:-1}" == 1 ]] || \
      die "PF_YIELD_ACTIVE_ROWS requires KV_SPLIT=0, PARALLEL>=2, PF_ENGRAM_REUSE=0, PF_16K=1, PREFILL_MODE=replay, ENGRAM_X8=1, ENGRAM_OWN_PF=1, MHC_PF_SPLIT=1, SHORT_JOIN=1"
  fi
  if [[ "$STREAM_GROUP" == 1 ]]; then
    [[ "${STREAM_LAYOUT:-0}" == 4 && "${STREAM_RB:-4}" == 4 && "${ATTN_PF_CUDA:-1}" == 1 ]] || \
      die "STREAM_GROUP=1 requires STREAM_LAYOUT=4, STREAM_RB=4, and ATTN_PF_CUDA=1"
  fi
  if [[ "$CED_REPLY_LOGPROBS" == 1 ]]; then
    [[ "$CED_DEVICE" == 1 && "$CED_PREFIX" == 1 && "${CED_FINAL:-0}" == 1 && ( "${CED_CHAT:-0}" == 1 || "${CED_CHAT:-0}" == 2 ) ]] || \
      die "CED_REPLY_LOGPROBS=1 requires CED_DEVICE=1, CED_PREFIX=1, CED_FINAL=1, and CED_CHAT=1|2"
  fi
  [[ "$ROCE_WFE" =~ ^[01]$ ]] || die "ROCE_WFE must be 0 or 1, not $ROCE_WFE"
  [[ "${TF_TP_ROCE_WFE:-$ROCE_WFE}" == "$ROCE_WFE" ]] || die "ROCE_WFE conflicts with TF_TP_ROCE_WFE"
  if [[ -n "$ROCE_WFE_SPIN" ]]; then
    check_nonneg_int_range ROCE_WFE_SPIN "$ROCE_WFE_SPIN" 20000000
    [[ "${TF_TP_ROCE_WFE_SPIN:-$ROCE_WFE_SPIN}" == "$ROCE_WFE_SPIN" ]] || die "ROCE_WFE_SPIN conflicts with TF_TP_ROCE_WFE_SPIN"
  fi
  for key in DRAFT_TEMP_SCALE_TOPK DRAFT_TEMP_FLOOR; do
    local val="${!key}" tf="TF_DSV41_$key"
    if [[ -n "$val" ]]; then
      [[ "$val" =~ ^[0-9]+([.][0-9]+)?$ ]] || die "$key must be a finite nonnegative number, not $val"
      [[ "${!tf:-$val}" == "$val" ]] || die "$key conflicts with $tf"
    fi
  done
  if [[ -n "$ENGRAM_IO_LANES" ]]; then
    [[ "$ENGRAM_IO_LANES" =~ ^[1-8]$ ]] || die "ENGRAM_IO_LANES must be 1..8, not $ENGRAM_IO_LANES"
    [[ "${TF_DSV41_ENGRAM_IO_LANES:-$ENGRAM_IO_LANES}" == "$ENGRAM_IO_LANES" ]] || die "ENGRAM_IO_LANES conflicts with TF_DSV41_ENGRAM_IO_LANES"
  fi
  if [[ -n "$ENGRAM_IO_DEPTH" ]]; then
    check_nonneg_int_range ENGRAM_IO_DEPTH "$ENGRAM_IO_DEPTH" 4096
    (( ENGRAM_IO_DEPTH >= 128 )) || die "ENGRAM_IO_DEPTH must be 128..4096, not $ENGRAM_IO_DEPTH"
    [[ "${TF_DSV41_ENGRAM_IO_DEPTH:-$ENGRAM_IO_DEPTH}" == "$ENGRAM_IO_DEPTH" ]] || die "ENGRAM_IO_DEPTH conflicts with TF_DSV41_ENGRAM_IO_DEPTH"
  fi
  [[ "$ENGRAM_ASYNC" == 0 || "${ENGRAM_BULK:-0}" == 0 ]] || die "ENGRAM_ASYNC=1 conflicts with ENGRAM_BULK=${ENGRAM_BULK}; set ENGRAM_BULK=0"
  [[ "$ENGRAM_ASYNC" == 0 || "${TF_DSV41_ENGRAM_URING:-1}" != 0 ]] || die "ENGRAM_ASYNC=1 conflicts with TF_DSV41_ENGRAM_URING=0"
  check_nonneg_int_range ENGRAM_IDLE_TRIM_S "$ENGRAM_IDLE_TRIM_S" 86400
  [[ "${TF_DSV41_ENGRAM_IDLE_TRIM_S:-$ENGRAM_IDLE_TRIM_S}" == "$ENGRAM_IDLE_TRIM_S" ]] ||
    die "ENGRAM_IDLE_TRIM_S conflicts with TF_DSV41_ENGRAM_IDLE_TRIM_S"
  [[ "$CED_PREFIX" == 0 || "$CED_DEVICE" == 1 ]] || die "CED_PREFIX=1 requires CED_DEVICE=1"
  for extra in ${EXTRA_TF_ENV:-}; do
    if [[ "$ENGRAM_ASYNC" == 1 ]]; then
      case "$extra" in
        TF_DSV41_ENGRAM_URING|TF_DSV41_ENGRAM_URING=0)
          die "ENGRAM_ASYNC=1 conflicts with $extra in EXTRA_TF_ENV" ;;
      esac
    fi
    if [[ "$MAX_DRAFT_B6$MAX_DRAFT_B8" != 00 && "$extra" == TF_DSV41_LANE_ALLOC=* && "$extra" != "TF_DSV41_LANE_ALLOC=0" ]]; then
      die "MAX_DRAFT_B6/MAX_DRAFT_B8 conflict with $extra in EXTRA_TF_ENV"
    fi
    case "${extra%%=*}" in
      TF_DSV41_EXPERT_TOPP|TF_DSV41_PF_EXPERT_TOPP|\
      TF_DSV41_BLOCK_VERIFY|TF_DSV41_CED_PREFIX|TF_DSV41_TAIL_TIMING|TF_DSV41_CORPUS_SUFFIX|\
      TF_DSV41_COPY_ADAPT|TF_DSV41_TOOL_KEY_ORDER|TF_DSV41_HOST_MEMORY|TF_DSV41_ENGRAM_IDLE_TRIM_S|\
      TF_TP_ROCE_WFE|TF_TP_ROCE_WFE_SPIN|TF_DSV41_FAST_BPE|TF_DSV41_DRAFT_TEMP_SCALE_TOPK|\
      TF_DSV41_DRAFT_TEMP_FLOOR|TF_DSV41_ENGRAM_ASYNC|TF_DSV41_ENGRAM_IO_LANES|TF_DSV41_ENGRAM_IO_DEPTH|\
      TF_DSV41_ENGRAM_TRACE|TF_DSV41_L39_PRUNE|TF_DSV41_CALIB_COMM|TF_DSV41_COPY_PREDICT|\
      TF_DSV41_PF_DENSE_NARROW|TENSORFOLD_TOOL_NAME_ALIAS|\
      TF_DSV41_FIRST_VERIFY_ROWS|TF_DSV41_MAX_DRAFT_B6|TF_DSV41_MAX_DRAFT_B8|\
      TF_DSV41_PF_YIELD_ACTIVE_ROWS|TF_DSV41_STREAM_GROUP|TF_DSV41_CED_REPLY_LOGPROBS)
        die "Set ${extra%%=*} directly so both ranks validate it" ;;
    esac
  done
}

check_wave_knobs() {
  check_v180_knobs
  check_v171_knobs
  check_plus_knobs
  check_v170_knobs
  check_structured_knobs
  local name extra
  # Reject duplicate settings before a restart can stop either rank.
  for extra in ${EXTRA_TF_ENV:-}; do
    if [[ "$CED_DEVICE" == 1 ]]; then
      case "$extra" in
        TF_DSV41_SLOTS="$PARALLEL"|TF_DSV41_DRAFTS=1|TF_DSV41_SESSIONS=1|TF_DSV41_SESSION_SLOTS="$SESSION_SLOTS"|TF_DSV41_PREFILL=replay|TF_DSV41_PREFILL_PIECES=1) ;;
        TF_DSV41_SLOTS=*|TF_DSV41_DRAFTS=*|TF_DSV41_SESSIONS=*|TF_DSV41_SESSION_SLOTS=*|TF_DSV41_PREFILL=*|TF_DSV41_PREFILL_PIECES=*)
          die "CED_DEVICE conflicts with ${extra%%=*} in EXTRA_TF_ENV. Set the layout directly" ;;
      esac
    fi
    for name in "${_WAVE_KNOBS[@]}"; do
      [[ "${extra%%=*}" != "TF_DSV41_$name" ]] || die "Set $name directly so both ranks validate it"
    done
  done
  for name in "${_WAVE_FLAGS[@]}"; do
    [[ "${!name}" =~ ^[01]$ ]] || die "$name must be 0 or 1"
  done
  [[ "$CED_DEVICE_WAYS" =~ ^[1-8]$ ]] || die "CED_DEVICE_WAYS must be 1..8"
  [[ "$CED_CHAT" =~ ^[012]$ ]] || die "CED_CHAT must be 0, 1 or 2"
  [[ "$CED_DEVICE" == 0 || "$CED_DRAFT_VALID" == 1 ]] || die "CED_DEVICE requires CED_DRAFT_VALID=1"
  if [[ "$CED_DEVICE" == 1 || "$CED_REPLAY_IMAGE" == 1 ]]; then
    wave_ced_image_ready || die "CED_DEVICE and CED_REPLAY_IMAGE need DRAFTS=1 SESSIONS=1 PREFILL_MODE=replay and SESSION_SLOTS=1 for multiple slots"
  fi
  if [[ "$CED_DEVICE" == 1 ]]; then
    wave_ced_device_ready || die "CED_DEVICE needs PREFILL_PIECES=1 and PARALLEL=1..16"
  fi
  if [[ "$CED_CHAT" != 0 || "$CED_FINAL" == 1 || "$CED_DEVICE_WAYS" != 1 ]]; then
    [[ "$CED_DRAFT_VALID" == 1 && "$CED_DEVICE" == 1 ]] || die "Chat, final or multi-entry replay requires CED_DRAFT_VALID=1 CED_DEVICE=1"
  fi
  [[ "$SHARED16_DUAL" == 0 || "$SHARED16_COMBINE" == 1 ]] || die "SHARED16_DUAL requires SHARED16_COMBINE=1"
  [[ "$PF_QK" =~ ^[012]$ ]] || die "PF_QK must be 0, 1 or 2"
  [[ "$PF_QK" == 0 || "$ATTN_PF_CUDA" == 1 ]] || die "PF_QK requires ATTN_PF_CUDA=1"
  [[ "$PF_TABLE" == 0 || "$ATTN_PF_CUDA" == 1 ]] || die "PF_TABLE requires ATTN_PF_CUDA=1"
  [[ "$PF_TABLE" == 0 || "$PF_QK" == 2 ]] || die "PF_TABLE requires PF_QK=2"
  [[ "$PF_PIPE" =~ ^[012]$ ]] || die "PF_PIPE must be 0, 1 or 2"
  [[ "$PF_PIPE" == 0 || "$PF_TABLE" == 1 ]] || die "PF_PIPE requires PF_TABLE=1"
  [[ "$PF_ENGRAM_REUSE" =~ ^[0123]$ ]] || die "PF_ENGRAM_REUSE must be 0, 1, 2 or 3"
  [[ "$STREAM_LAYOUT" =~ ^[012345]$ ]] || die "STREAM_LAYOUT must be 0..5"
  [[ "$DENSE_PDL" == 0 || "$DENSE3_MINB4" == 1 ]] || die "DENSE_PDL requires DENSE3_MINB4=1"
  [[ "$QKV_COLS" == 0 || ( "$R1" == 1 && "$KV_NORM_STORE" == 1 && "$DENSE3_MINB4" == 1 ) ]] ||
    die "QKV_COLS requires R1=1 KV_NORM_STORE=1 DENSE3_MINB4=1"
  [[ "$ENGRAM_X8_TP" == 0 || "$ENGRAM_X8" == 1 ]] || die "ENGRAM_X8_TP requires ENGRAM_X8=1"
  [[ "$KV_BULK_PREFIX" == 0 ]] || wave_kv_ready ||
    die "KV_BULK_PREFIX requires compact, deduplicated split KV and unchunked bulk RoCE"
  [[ "$LIN3" == 0 || "$LIN2" == 1 || "$LIN2" == 2 ]] || die "LIN3 requires LIN2 lanes (1 or 2)"
  [[ "$X3LD_ISSUE" == 0 || "$X3LD_EPI" == 1 ]] || die "X3LD_ISSUE requires X3LD_EPI=1"
  [[ "$X3LD_T8" == 0 || ( "$X3LD_ISSUE" == 1 && "$X3LD_EPI" == 1 ) ]] ||
    die "X3LD_T8 requires X3LD_ISSUE=1 and X3LD_EPI=1"
  [[ "$X3LD_MIX8" == 0 || "$X3LD_T8" == 1 ]] || die "X3LD_MIX8 requires X3LD_T8=1"
  [[ "$DS_HEAD2_WIDE3" == 0 || "$DS_HEAD2" == 1 ]] || die "DS_HEAD2_WIDE3 requires DS_HEAD2=1"
}

check_prefill_rows() {
  check_wave_knobs
  local v name
  [[ "$DS_HEAD2_MAX_ROWS" =~ ^[0-9]{2}$ ]] && (( 10#$DS_HEAD2_MAX_ROWS >= 16 && 10#$DS_HEAD2_MAX_ROWS <= 64 )) ||
    die "DS_HEAD2_MAX_ROWS must be 16..64"
  [[ "$GRAPHS_PRIME" =~ ^[01]$ ]] || die "GRAPHS_PRIME must be 0 or 1"
  [[ "$HYBRID_FULL_HISTORY" =~ ^[01]$ ]] || die "HYBRID_FULL_HISTORY must be 0 or 1"
  [[ "$X3LD_COMPACT_TILES" =~ ^[01]$ ]] || die "X3LD_COMPACT_TILES must be 0 or 1"
  [[ "$ENC_CQSP64" =~ ^[012]$ ]] || die "ENC_CQSP64 must be 0, 1 or 2"
  [[ "$ENC_CQSP64_START" =~ ^([0-9]|1[0-9])$ ]] || die "ENC_CQSP64_START must be 0..19"
  [[ "$LIN2_ROT" =~ ^[01]$ ]] || die "LIN2_ROT must be 0 or 1"
  check_nonneg_int_range THINKING_MAX_PCT "$THINKING_MAX_PCT" 95
  if [[ -n "$ATTN_WR_MAX_ROWS" ]]; then
    [[ "$ATTN_WR_MAX_ROWS" =~ ^[0-9]{2}$ ]] && (( 10#$ATTN_WR_MAX_ROWS >= 32 && 10#$ATTN_WR_MAX_ROWS <= 64 )) ||
      die "ATTN_WR_MAX_ROWS must be 32..64"
  fi
  [[ "$PREFILL_EVEN_ROWS" =~ ^[0-9]{1,5}$ ]] && (( 10#$PREFILL_EVEN_ROWS <= 16256 && 10#$PREFILL_EVEN_ROWS % 16 == 0 )) ||
    die "PREFILL_EVEN_ROWS must be 0..16256 in multiples of 16"
  [[ "$ADMIT_COALESCE_MS" =~ ^[0-9]{1,2}$ ]] && (( 10#$ADMIT_COALESCE_MS <= 50 )) ||
    die "ADMIT_COALESCE_MS must be 0..50"
  [[ "$PF_EXPERT_TOPP" =~ ^([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$ ]] &&
    LC_ALL=C awk -v p="$PF_EXPERT_TOPP" 'BEGIN { exit !(p+0 == 0 || (p+0 > 0.5 && p+0 <= 1)) }' ||
    die "PF_EXPERT_TOPP must be 0 (off) or in (0.5, 1]"
  [[ "$PF_PHASE_PROFILE" =~ ^[01]$ ]] || die "PF_PHASE_PROFILE must be 0 or 1"
  [[ "$ENGRAM_OWN_PF" =~ ^[01]$ ]] || die "ENGRAM_OWN_PF must be 0 or 1"
  [[ "$PF_16K" =~ ^[01]$ && "$PF_16K_MEMORY_OK" =~ ^[01]$ ]] || die "PF_16K and PF_16K_MEMORY_OK must be 0 or 1"
  if [[ "$PF_16K" == 1 ]]; then
    [[ "$PF_16K_MEMORY_OK" == 1 ]] || die "PF_16K=1 requires PF_16K_MEMORY_OK=1"
    [[ "$PF_4K" == 0 && "$PF_8K" == 0 ]] || die "PF_16K conflicts with PF_4K and PF_8K"
  fi
  for name in PREFILL_ROWS PREFILL_CHUNK; do
    v="${!name:-}"
    [[ -n "$v" ]] || continue
    if [[ "$PF_16K" == 1 ]]; then
      [[ "$v" == 16256 ]] || die "PF_16K=1 requires $name unset or 16256"
    elif [[ "${PF_8K:-0}" == 1 ]]; then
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
  local knob
  check_wave_knobs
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
    "TF_DSV41_DS_HEAD2_MAX_ROWS=$DS_HEAD2_MAX_ROWS"
    "TF_DSV41_SLOT_DRAFTS=$DRAFTS"
    "TF_DSV41_SPEC_DRAFT=$DRAFTS"
    "TF_DSV41_DRAFT_GRAPHS=$DRAFTS"
    "TF_DSV41_GRAPHS=$GRAPHS"
    "TF_DSV41_GRAPHS_PRIME=$GRAPHS_PRIME"
    "TF_DSV41_R1=$R1"
    "TF_DSV41_OWN_PREFILL=$OWN_PREFILL"
    "TF_DSV41_SAMPLING=1"
    "TF_DSV41_THINKING_MAX_PCT=$THINKING_MAX_PCT"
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
    "TF_DSV41_X3LD_COMPACT_TILES=$X3LD_COMPACT_TILES"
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
    "TF_DSV41_LIN2_ROT=$LIN2_ROT"
    "TF_DSV41_ROUND_GRAPH=${ROUND_GRAPH:-split,gate}"
    "TF_DSV41_CALIB=${CALIB:-zig}"
    "TF_DSV41_CALIB_DIR=$CALIB_DIR"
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
      "TF_DSV41_SESSION_ASYNC=$SESSION_ASYNC"
      "TF_DSV41_SESSION_DISK_GIB=$SESSION_DISK_GIB"
      "TF_DSV41_SESSION_DISK_MIN=1024"
    )
    [[ -z "$SESSION_DISK_FLOOR_GIB" ]] || _out+=("TF_DSV41_SESSION_DISK_FLOOR_GIB=$SESSION_DISK_FLOOR_GIB")
  fi
  [[ -z "$SESSION_SKIP_COVERED" ]] || _out+=("TF_DSV41_SESSION_SKIP_COVERED=$SESSION_SKIP_COVERED")
  [[ -z "$SESSION_DELTA" ]] || _out+=("TF_DSV41_SESSION_DELTA=$SESSION_DELTA")
  [[ -z "$MHC_PROJ_DEFER" ]] || _out+=("TF_DSV41_MHC_PROJ_DEFER=$MHC_PROJ_DEFER")
  [[ -z "$MHC_PROJ_MIN_ROWS" ]] || _out+=("TF_DSV41_MHC_PROJ_MIN_ROWS=$MHC_PROJ_MIN_ROWS")
  [[ -z "${COEF_LATE:-}" ]] || _out+=("TF_DSV41_COEF_LATE=$COEF_LATE")
  [[ "${GM_GU2:-0}" != "1" ]] || _out+=("TF_DSV41_GM_GU2=1")
  [[ "$PF_PHASE_PROFILE" != 1 ]] || _out+=("TF_DSV41_PF_PHASE_PROFILE=1")
  [[ "$PF_16K" != 1 ]] || _out+=("TF_DSV41_PF_16K=1" "TF_DSV41_PF_16K_MEMORY_OK=$PF_16K_MEMORY_OK")
  [[ "$PREFILL_EVEN_ROWS" == 0 ]] || _out+=("TF_DSV41_PREFILL_EVEN_ROWS=$PREFILL_EVEN_ROWS")
  [[ "$ADMIT_COALESCE_MS" == 0 ]] || _out+=("TF_DSV41_ADMIT_COALESCE_MS=$ADMIT_COALESCE_MS")
  [[ "${PF_8K:-0}" != "1" ]] || _out+=("TF_DSV41_PF_8K=1" "TF_DSV41_PF_8K_MEMORY_OK=1")
  [[ "${PF_4K:-0}" != "1" ]] || _out+=("TF_DSV41_PF_4K=1" "TF_DSV41_PF_4K_MEMORY_OK=1")
  [[ -z "${PREFILL_CHUNK:-}" ]] || _out+=("TF_DSV41_PREFILL_CHUNK=$PREFILL_CHUNK")
  [[ -z "${PREFILL_ROWS:-}" ]] || _out+=("TF_DSV41_PREFILL_ROWS=$PREFILL_ROWS")
  [[ -z "${PREFILL_DECODE_ROWS:-}" ]] || _out+=("TF_DSV41_PREFILL_DECODE_ROWS=$PREFILL_DECODE_ROWS")
  [[ -z "${RG_TC:-}" ]] || _out+=("TF_DSV41_RG_TC=$RG_TC")
  [[ -z "${FP8_ACC16:-}" ]] || _out+=("TF_DSV41_FP8_ACC16=$FP8_ACC16")
  [[ -z "${RG_TC_MIN_ROWS:-}" ]] || _out+=("TF_DSV41_RG_TC_MIN_ROWS=$RG_TC_MIN_ROWS")
  [[ -z "${SESSION_MIN:-}" ]] || _out+=("TF_DSV41_SESSION_MIN=$SESSION_MIN")
  [[ -z "${SSE_PACE:-}" ]] || _out+=("TF_SSE_PACE=$SSE_PACE")
  [[ -z "${GRAPH_BUCKET:-}" ]] || _out+=("TF_DSV41_GRAPH_BUCKET=$GRAPH_BUCKET")
  [[ -z "${L2PF_ROWS:-}" ]] || _out+=("TF_DSV41_L2PF_ROWS=$L2PF_ROWS")
  [[ -z "${PLAN_SPIN_US:-}" ]] || _out+=("TF_TP_PLAN_SPIN_US=$PLAN_SPIN_US")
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
  [[ -z "$FORESPARK_BLEND" ]] || _out+=("TF_DSV41_FORESPARK_BLEND=$FORESPARK_BLEND")
  [[ -z "$FORESPARK_HOST_MS" ]] || _out+=("TF_DSV41_FORESPARK_HOST_MS=$FORESPARK_HOST_MS")
  [[ -z "${DEPTH_HOST_MS:-}" ]] || _out+=("TF_DSV41_DEPTH_HOST_MS=$DEPTH_HOST_MS")
  [[ -z "${DEPTH_FAIR:-}" ]] || _out+=("TF_DSV41_DEPTH_FAIR=$DEPTH_FAIR")
  [[ -z "${BRANCHES_PRIO:-}" ]] || _out+=("TF_DSV41_BRANCHES_PRIO=$BRANCHES_PRIO")
  [[ -z "${CODE_ACCEPT:-}" ]] || _out+=("TF_DSV41_CODE_ACCEPT=$CODE_ACCEPT")
  [[ -z "${ATTN_SWA_DIRECT:-}" ]] || _out+=("TF_DSV41_ATTN_SWA_DIRECT=$ATTN_SWA_DIRECT")
  [[ -z "${ENGRAM_POLL:-}" ]] || _out+=("TF_DSV41_ENGRAM_POLL=$ENGRAM_POLL")
  [[ -z "${BATCH_SHORT:-}" ]] || _out+=("TF_DSV41_BATCH_SHORT=$BATCH_SHORT")
  [[ -z "${PREFILL_CONCURRENT:-}" ]] || _out+=("TF_DSV41_PREFILL_CONCURRENT=$PREFILL_CONCURRENT")
  # Mia multi-agent fairness & memory knobs
  _out+=("TF_DSV41_PREFILL_OWE_ALONE=$PREFILL_OWE_ALONE")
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
  [[ "$PF_EXPERT_TOPP" == 0 ]] || _out+=("TF_DSV41_PF_EXPERT_TOPP=$PF_EXPERT_TOPP")
  [[ -z "${EXPERT_TOPP:-}" ]] || _out+=("TF_DSV41_EXPERT_TOPP=$EXPERT_TOPP")
  [[ -z "${NUCLEUS:-}" ]] || _out+=("TF_DSV41_NUCLEUS=$NUCLEUS")
  [[ "${ROCE_CHUNKED_KB:-0}" == 0 ]] || _out+=("TF_TP_ROCE_CHUNKED_KB=$ROCE_CHUNKED_KB")
  [[ -z "${ROCE_BLOCKS:-${TF_TP_ROCE_BLOCKS:-}}" ]] || _out+=("TF_TP_ROCE_BLOCKS=${ROCE_BLOCKS:-$TF_TP_ROCE_BLOCKS}")
  [[ -z "${ROCE_EXT_VERBS:-${TF_TP_ROCE_EXT_VERBS:-}}" ]] || _out+=("TF_TP_ROCE_EXT_VERBS=${ROCE_EXT_VERBS:-$TF_TP_ROCE_EXT_VERBS}")
  [[ -z "${ROCE_INLINE:-${TF_TP_ROCE_INLINE:-}}" ]] || _out+=("TF_TP_ROCE_INLINE=${ROCE_INLINE:-$TF_TP_ROCE_INLINE}")
  [[ -z "${L2PF_SKIP_IX:-${TF_DSV41_L2PF_SKIP_IX:-}}" ]] || _out+=("TF_DSV41_L2PF_SKIP_IX=${L2PF_SKIP_IX:-$TF_DSV41_L2PF_SKIP_IX}")
  [[ -z "$ARENA" || "$ARENA" == 0 || "$ARENA" == off ]] || _out+=("TF_DSV41_ARENA=$ARENA")
  case "${PAGE_SORT:-0}" in
    0|"") ;;
    1) _out+=("TF_DSV41_PAGE_SORT=1") ;;
    *) die "PAGE_SORT must be 0 or 1 (got: $PAGE_SORT)" ;;
  esac
  [[ "$EX_STACKS" != 1 ]] || _out+=("TF_DSV41_EX_STACKS=1")
  [[ "$STREAM_LAZY" != 1 ]] || _out+=("TF_DSV41_STREAM_LAZY=1")
  [[ "${ENGRAM_DEDUP:-0}" != "1" ]] || _out+=("TF_DSV41_ENGRAM_DEDUP=1")
  [[ "${TOKEN_CACHE:-0}" != "1" ]] || _out+=("TF_DSV41_TOKEN_CACHE=1")
  [[ "${DENSE3_MINB4:-0}" != "1" ]] || _out+=("TF_DSV41_DENSE3_MINB4=1")
  [[ "${GM_AHEAD:-0}" != "1" ]] || _out+=("TF_DSV41_GM_AHEAD=1")
  [[ "${GM_FP8_AHEAD:-0}" != "1" ]] || _out+=("TF_DSV41_GM_FP8_AHEAD=1")
  [[ "${ENGRAM_X8:-0}" != "1" ]] || _out+=("TF_DSV41_ENGRAM_X8=1")
  [[ "$ENGRAM_OWN_PF" != 1 ]] || _out+=("TF_DSV41_ENGRAM_OWN_PF=1")
  [[ "$HYBRID_FULL_HISTORY" != 1 ]] || _out+=("TF_DSV41_HYBRID_FULL_HISTORY=1")
  if [[ "$ENC_CQSP64" != 0 ]]; then
    _out+=("TF_DSV41_ENC_CQSP64=$ENC_CQSP64")
    [[ "$ENC_CQSP64_START" == 0 ]] || _out+=("TF_DSV41_ENC_CQSP64_START=$ENC_CQSP64_START")
  fi
  [[ -z "${PREPARED_READERS:-}" ]] || _out+=("TF_DSV41_PREPARED_READERS=$PREPARED_READERS")
  [[ -z "${ADMIT_READERS:-}" ]] || _out+=("TF_DSV41_ADMIT_READERS=$ADMIT_READERS")
  # 0204..0220 (ArcFlash v1.2.0) knobs
  [[ "${PLAN_DRAW:-0}" != "1" ]] || _out+=("TF_TP_PLAN_DRAW=1")
  [[ -z "${ATTN_WRITE:-}" ]] || _out+=("TF_DSV41_ATTN_WRITE=$ATTN_WRITE")
  [[ -z "$ATTN_WR_MAX_ROWS" ]] || _out+=("TF_DSV41_ATTN_WR_MAX_ROWS=$ATTN_WR_MAX_ROWS")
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
  if [[ -n "${THINKINGLESS_PATH:-}" ]]; then
    [[ "$THINKINGLESS_SCALE" =~ ^-?[0-9]+([.][0-9]+)?$ ]] || die "THINKINGLESS_SCALE must be a finite real number, not $THINKINGLESS_SCALE"
    if [[ "$THINKINGLESS_PATH" == *.safetensors ]]; then
      _out+=("TF_DSV41_THINKINGLESS_PATH=/thinkingless/adapter.safetensors")
    else
      _out+=("TF_DSV41_THINKINGLESS_PATH=/thinkingless")
    fi
    _out+=("TF_DSV41_THINKINGLESS_SCALE=$THINKINGLESS_SCALE")
  fi
  # The same list drives AOT and both ranks. Zero chooses the original path without adding an environment entry.
  # Keep both the prepared and the serving environment byte-for-byte unchanged when the trials are off.
  [[ "$ENGRAM_OFF_PLAN" == 0 ]] || _out+=("TF_DSV41_ENGRAM_OFF_PLAN=$ENGRAM_OFF_PLAN")
  [[ "$GAP" == 0 ]] || _out+=("TF_DSV41_GAP=$GAP")
  [[ "$FRONT_SPLIT" == off || "$FRONT_SPLIT" == 0 ]] || _out+=("TF_DSV41_FRONT_SPLIT=$FRONT_SPLIT")
  [[ "$PACK12" == off || "$PACK12" == 0 ]] || _out+=("TF_DSV41_PACK12=$PACK12")
  [[ "$DENSE_K12_W8" == 0 ]] || _out+=("TF_DSV41_DENSE_K12_W8=$DENSE_K12_W8")
  [[ -z "$L2PF_X_MB" ]] || _out+=("TF_DSV41_L2PF_X_MB=$L2PF_X_MB")
  # These are runtime switches. They add no AOT shapes.
  if [[ "$1" != AOT_ENV ]]; then
    [[ -z "$_v170_o_mb" ]] || _out+=("TF_DSV41_L2PF_O_MB=$_v170_o_mb")
    [[ -z "$_v170_f_mb" ]] || _out+=("TF_DSV41_L2PF_F_MB=$_v170_f_mb")
    for knob in DRAFT_FULL_MARKOV L2PF_O_LATE REINDEX_FIRST BUS_PIECES BUS_LEAD_US; do
      [[ "${!knob}" == 0 ]] || _out+=("TF_DSV41_$knob=${!knob}")
    done
    [[ "$PF_SEARCH_SPLIT" == 0 || "$PF_SEARCH_SPLIT" == off ]] || _out+=("TF_DSV41_PF_SEARCH_SPLIT=$PF_SEARCH_SPLIT")
    [[ "$PF_ROUTER_SPLIT" == 0 ]] || _out+=("TF_DSV41_PF_ROUTER_SPLIT=$PF_ROUTER_SPLIT")
    [[ "$ENGRAM_BULK" == 0 ]] || _out+=("TF_DSV41_ENGRAM_BULK=$ENGRAM_BULK")
    [[ "$PF_IX" == 0 ]] || _out+=("TF_DSV41_PF_IX=$PF_IX")
    for knob in BLOCK_VERIFY CED_PREFIX TAIL_TIMING CORPUS_SUFFIX COPY_ADAPT TOOL_KEY_ORDER HOST_MEMORY \
                FAST_BPE ENGRAM_ASYNC ENGRAM_TRACE L39_PRUNE CALIB_COMM COPY_PREDICT PF_DENSE_NARROW \
                STREAM_GROUP CED_REPLY_LOGPROBS; do
      [[ "${!knob}" == 0 ]] || _out+=("TF_DSV41_$knob=1")
    done
    for knob in FIRST_VERIFY_ROWS MAX_DRAFT_B6 MAX_DRAFT_B8 PF_YIELD_ACTIVE_ROWS; do
      [[ "${!knob}" == 0 ]] || _out+=("TF_DSV41_$knob=${!knob}")
    done
    [[ "$TOOL_NAME_ALIAS" == 0 ]] || _out+=("TENSORFOLD_TOOL_NAME_ALIAS=1")
    [[ "$ENGRAM_IDLE_TRIM_S" == 0 ]] || _out+=("TF_DSV41_ENGRAM_IDLE_TRIM_S=$ENGRAM_IDLE_TRIM_S")
    [[ "$ROCE_WFE" == 0 ]] || _out+=("TF_TP_ROCE_WFE=1")
    [[ -z "$ROCE_WFE_SPIN" ]] || _out+=("TF_TP_ROCE_WFE_SPIN=$ROCE_WFE_SPIN")
    [[ -z "$DRAFT_TEMP_SCALE_TOPK" ]] || _out+=("TF_DSV41_DRAFT_TEMP_SCALE_TOPK=$DRAFT_TEMP_SCALE_TOPK")
    [[ -z "$DRAFT_TEMP_FLOOR" ]] || _out+=("TF_DSV41_DRAFT_TEMP_FLOOR=$DRAFT_TEMP_FLOOR")
    [[ -z "$ENGRAM_IO_LANES" ]] || _out+=("TF_DSV41_ENGRAM_IO_LANES=$ENGRAM_IO_LANES")
    [[ -z "$ENGRAM_IO_DEPTH" ]] || _out+=("TF_DSV41_ENGRAM_IO_DEPTH=$ENGRAM_IO_DEPTH")
  fi
  [[ "$CHOOSE" != par ]] || _out+=("TF_DSV41_CHOOSE=par")
  for knob in PACK12_L2PF_F C1_TEMPLATE_DRAFT VISION_CUT_IN DRAFT_TOPK PF_MHC_STORES; do
    [[ "${!knob}" == 0 ]] || _out+=("TF_DSV41_$knob=1")
  done
  [[ "$GRAMMAR_COPY" == 0 ]] || _out+=("TF_DSV41_GRAMMAR_COPY=$GRAMMAR_COPY")
  [[ "$IDX_ROWS" == 0 ]] || _out+=("TF_DSV41_IDX_ROWS=$IDX_ROWS")
  # Prevent any inherited partition from slicing an already split projection.
  [[ "$FRONT_SPLIT" != *wkv* ]] || _out+=("TF_DSV41_QKV_COLS=0")
  for knob in "${_WAVE_KNOBS[@]}"; do
    [[ "$knob" != CED_DEVICE_WAYS || "$CED_DEVICE_WAYS" != 1 ]] || continue
    [[ "${!knob}" == 0 ]] || _out+=("TF_DSV41_$knob=${!knob}")
  done
  if [[ -n "${EXTRA_TF_ENV:-}" ]]; then
    local _kv
    for _kv in $EXTRA_TF_ENV; do
      [[ "$SESSION_DISK" == 1 || "$_kv" != TF_DSV41_SESSION_ASYNC=* ]] || continue
      _out+=("$_kv")
    done
  fi
  [[ "$VISION" != "1" ]] || _out+=(
    "TF_DSV41_VISION_ADDR=${VISION_ADDR:-127.0.0.1:$VISION_PORT}"
    "TF_DSV41_VISION_MAX_IMAGES=$VISION_MAX_IMAGES"
    "TF_DSV41_VISION_MAX_ROWS=$VISION_MAX_ROWS"
  )
  if [[ "${ENGINE_NCCL_TRIM:-1}" == 1 ]]; then
    [[ -n "${NCCL_MAX_NCHANNELS:-}" ]] || _out+=("NCCL_MAX_NCHANNELS=4")
    [[ -n "${NCCL_BUFFSIZE:-}" ]] || _out+=("NCCL_BUFFSIZE=2097152")
    [[ -n "${NCCL_PROTO:-}" || "$COMM_BACKEND" != roce ]] || _out+=("NCCL_PROTO=Simple")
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
