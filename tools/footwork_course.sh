#!/bin/bash
# Footwork course: one player runs a crash course of every foot motion (your stick's moves, AI
# moves to a spot, staged contacts, split steps, serve, jumps) and each scenario is checked:
# PASS / FAIL per scenario, exit code 1 when any fails. About 40 s.
# Usage: tools/footwork_course.sh <name> [only-text]
#   only-text   run only the scenarios whose name has this text
#   TOGGLES=a=0,b=0   PerfToggles switched for this run (scripts/debug/perf_toggles.gd)
#   TRACE="text"      also print that scenario tick by tick
# -> logs/footwork_course/<name>.json (+ .perf.jsonl for the legs' cost); report: python3 tools/footwork_course.py <name>
# Scenarios and what each must show: COURSE in tools/footwork_course.gd.
set -uo pipefail
cd "$(dirname "$0")/.."
NAME=${1:?name}; ONLY=${2:-}
mkdir -p logs/footwork_course
if [ -z "${GODOT:-}" ]; then
  for c in "$(command -v godot 2>/dev/null)" /Applications/Godot.app/Contents/MacOS/Godot \
           "$HOME/Documents/Codex/2026-10-15/task/duos-integration/toolchain/Godot.app/Contents/MacOS/Godot"; do
    [ -n "$c" ] && [ -x "$c" ] && GODOT="$c" && break
  done
fi
PIN=()
IFS=, read -ra TG <<< "${TOGGLES:-}"
for kv in ${TG[@]+"${TG[@]}"}; do PIN+=(--set=perf.${kv%%=*}=$([ "${kv#*=}" = 0 ] && echo false || echo true)); done
OUT="$PWD/logs/footwork_course/$NAME.json"
LOG="logs/footwork_course/$NAME.log"
rm -f "$OUT"
"$GODOT" --headless --path . --fixed-fps 60 -s tools/footwork_course.gd -- --mobile-runtime --autoplay --doubles \
  --seed=1 --viewport=720x1280 --fc-out="$OUT" --perf-out="$PWD/logs/footwork_course/$NAME.perf.jsonl" ${ONLY:+--fc-only="$ONLY"} ${PIN[@]+"${PIN[@]}"} > "$LOG" 2>&1
ERRS=$(grep -cE 'SCRIPT ERROR|Parse Error' "$LOG")
echo "[$NAME] script errors: $ERRS"
grep -hE 'SCRIPT ERROR|Parse Error' -A2 "$LOG" | sort | uniq -c | sort -rn | head -6
[ "$ERRS" = 0 ] && rm -f "$LOG"
[ -f "$OUT" ] || { echo "no output (see $LOG)"; exit 1; }
python3 tools/footwork_course.py "$NAME" ${TRACE:+--trace "$TRACE"}
