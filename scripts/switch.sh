#!/usr/bin/env bash
# Switch between built-in serving presets (turbo / quality / balanced / strict / sprint) and optionally toggle DERISKED=0|1.
# Updates scripts/local.sh in place, removes stale hardcoded EXPERT_TOPP= / PF_DENSE_FP8= / ADAPT_BYPASS= overrides
# so PROFILE takes effect cleanly, and restarts the cluster unless --no-restart is passed.
#
# Usage:
#   ./scripts/switch.sh <turbo|quality|balanced|strict|sprint> [--derisked 0|1] [--no-restart]
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."

usage() {
  cat <<'EOF'
Usage: ./scripts/switch.sh <turbo|quality|balanced|strict|sprint> [--derisked 0|1] [--no-restart]

Options:
  turbo              Speed-max preset (EXPERT_TOPP=0.85, PF_DENSE_FP8=1, GM_FP8=1, ADAPT_BYPASS=0; 4.0M KV_SPLIT=1)
  quality            Unpruned 6/6 experts (EXPERT_TOPP="", PF_DENSE_FP8=1, GM_FP8=1, ADAPT_BYPASS=4; 4.0M KV_SPLIT=1)
  balanced           Middle ground (EXPERT_TOPP=0.90, PF_DENSE_FP8=1, GM_FP8=1, ADAPT_BYPASS=0; 4.0M KV_SPLIT=1)
  strict             Unpruned 6/6 experts + pure BF16/FP16 prefill (EXPERT_TOPP="", PF_DENSE_FP8=0, GM_FP8=0, ADAPT_BYPASS=4)
  sprint             Benchmark sprint preset (EXPERT_TOPP=0.85, KV_SPLIT=0, POOL_TOKENS=1894400, SESSION_DISK=0, ENDING_FIRST=1, CALIB=measure)
  --derisked 0|1     Optionally set DERISKED=0 (stock 1214, default) or DERISKED=1 (DERISKED)
  --no-restart       Update scripts/local.sh without restarting the cluster
  -h, --help         Show this help
EOF
}

PROFILE_TARGET=""
DERISKED_TARGET=""
NO_RESTART=0

while (( $# > 0 )); do
  case "$1" in
    turbo|quality|balanced|strict|sprint)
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
  turbo|quality|balanced|strict|sprint) ;;
  *)
    printf '[switch.sh] ERROR: first argument must be turbo, quality, balanced, strict, or sprint\n' >&2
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
re_stale = re.compile(r'^[ \t]*(?:export[ \t]+)?(EXPERT_TOPP|PF_DENSE_FP8|GM_FP8|GM_FP8_V2|ADAPT_BYPASS)=.*$')

out = []
saw_profile = False
saw_derisked = False
removed_overrides = []

for line in lines:
    stripped = line.rstrip("\r\n")
    if re_stale.match(stripped):
        removed_overrides.append(stripped.strip())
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
