#!/bin/bash
# Skirt bench (visual only): a doubles match, every player in the Sunny look, rendered in a
# window with the card debug colours; per frame the panty showing round one player's hips,
# flicker between skirt and panty, and the cloth's pops, shimmer, depth in the legs and stretch.
# Runs, same seed: the match camera, the Home hero's three-quarter view, and "orbit": 24 camera
# angles round the player (8 directions x 3 heights) in turn, with a line per angle.
# Usage: tools/skirt_bench.sh <name> [base_name] [secs=20]   (VIEWS="hero" runs one view; orbit runs 4x secs;
#   LINING=1 draws the skirt's inside on its far half, which the game does not, to compare)
# -> logs/skirt_bench/<name>_{match,hero,orbit}.json; report (and the change from base) by tools/skirt_bench_report.py
set -uo pipefail
cd "$(dirname "$0")/.."
NAME=${1:?name}; BASE=${2:-}; SECS=${3:-20}
mkdir -p logs/skirt_bench
if [ -z "${GODOT:-}" ]; then
  for c in "$(command -v godot 2>/dev/null)" /Applications/Godot.app/Contents/MacOS/Godot \
           "$HOME/Documents/Codex/2026-10-15/task/duos-integration/toolchain/Godot.app/Contents/MacOS/Godot"; do
    [ -n "$c" ] && [ -x "$c" ] && GODOT="$c" && break
  done
fi
# The views run side by side (nothing is timed here; same seed, fixed 60 fps: the same play).
VIEWS=${VIEWS:-match hero orbit}
for VIEW in $VIEWS; do
  RUN_SECS=$SECS; [ "$VIEW" = orbit ] && RUN_SECS=$((SECS * 4))
  OUT="$PWD/logs/skirt_bench/${NAME}_$VIEW.json"
  rm -f "$OUT"
  "$GODOT" --path . --fixed-fps 60 --resolution 540x960 -s tools/skirt_bench.gd -- --mobile-runtime --autoplay --doubles \
    --seed=1 --sb-out="$OUT" --sb-view=$VIEW --sb-secs=$RUN_SECS ${LINING:+--sb-lining} > "logs/skirt_bench/${NAME}_$VIEW.log" 2>&1 &
done
wait
for VIEW in $VIEWS; do
  LOG="logs/skirt_bench/${NAME}_$VIEW.log"
  ERRS=$(grep -cE 'SCRIPT ERROR|Parse Error' "$LOG")
  [ "$ERRS" != 0 ] && { echo "[$NAME $VIEW] script errors: $ERRS"; grep -hE 'SCRIPT ERROR|Parse Error' -A2 "$LOG" | head -6; }
  [ "$ERRS" = 0 ] && rm -f "$LOG"
  [ -f "logs/skirt_bench/${NAME}_$VIEW.json" ] || { echo "no output for $VIEW"; exit 1; }
done
python3 tools/skirt_bench_report.py "$NAME" ${BASE:+"$BASE"}
