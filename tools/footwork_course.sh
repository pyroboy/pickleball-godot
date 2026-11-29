#!/bin/bash
# Footwork course: one player runs a crash course of every foot motion (your stick's moves, AI
# moves to a spot, staged contacts, split steps, serve, jumps) and each scenario is checked:
# PASS / FAIL per scenario, exit code 1 when any fails. About 40 s.
# Usage: tools/footwork_course.sh <name> [only-text]
#   only-text   run only the scenarios whose name has this text
#   TOGGLES=a=0,b=0   PerfToggles switched for this run (scripts/debug/perf_toggles.gd)
#   TRACE="text"      also print that scenario tick by tick
#   HELD=0            skip the second pass (your seat's held shots with real balls, about 10 s)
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
# Second pass: your own seat's held-shot footwork, with real balls from the practice drill.
if [ -z "$ONLY" ] && [ "${HELD:-1}" = 1 ]; then
  HOUT="$PWD/logs/footwork_course/${NAME}_held.json"; HLOG="logs/footwork_course/${NAME}_held.log"
  rm -f "$HOUT"
  "$GODOT" --headless --path . --fixed-fps 60 -s tools/footwork_held.gd -- --mobile-runtime \
    --seed=1 --viewport=720x1280 --fc-out="$HOUT" ${PIN[@]+"${PIN[@]}"} > "$HLOG" 2>&1
  HERRS=$(grep -cE 'SCRIPT ERROR|Parse Error' "$HLOG")
  echo "[$NAME held shots] script errors: $HERRS"
  grep -hE 'SCRIPT ERROR|Parse Error' -A2 "$HLOG" | sort | uniq -c | sort -rn | head -6
  [ "$HERRS" = 0 ] && rm -f "$HLOG"
fi
python3 tools/footwork_course.py "$NAME" ${TRACE:+--trace "$TRACE"}
