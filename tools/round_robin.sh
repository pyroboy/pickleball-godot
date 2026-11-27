#!/bin/bash
# All-AI round robin of the six open play regulars (data/open_play/regulars.json), for their
# placeholder ratings (tools/round_robin_fit.py -> data/open_play/regular_ratings.json).
# Usage: OBJ="..." [WHY="..."] tools/round_robin.sh <game> [game ...]     games 1-6, at most 3 a batch
# Each game is one tools/bench.sh run (BENCH_CHILD=1: no own log line): logs/bench_rr_g<N>.*,
# seed 1, 180 s, DIFF=0 (Easy, every regular at one AI level), STYLES = the four regulars' styles
# on actors 0..3. The batch appends ONE docs/BENCH_LOG.md entry (tool=round_robin); fill its Verdict.
# Looks do not change play, so in practice this rates the styles (rafa and pia share style 0).
# LEVELS=1: each game also pins every actor's AI level from the regulars' "level" (SETS=
# gameplay.ai_skill_per_player=true,gameplay.ai_level_0..3, from round_robin_fit.py --game N --levels),
# logs go to logs/bench_rrl_g<N>.* and the fit is per AI level (round_robin_fit.py --levels).
# Only games 4-6 put a level gap between the teams; games 1-3 have equal level sums.
#
# Schedule (team A = actors 0 and 2, team B = actors 1 and 3; source of truth: SCHEDULE in
# tools/round_robin_fit.py). Each regular plays 4 games and sits 2; games 1-3 and 4-6 each give
# every regular 2 games; 12 different partner pairs.
#   game  team A          team B        sit out
#   1     lito + rafa     june + pia    mara, dex
#   2     mara + pia      dex + rafa    lito, june
#   3     mara + lito     dex + june    rafa, pia
#   4     mara + june     rafa + pia    dex, lito
#   5     mara + dex      lito + pia    june, rafa
#   6     dex + lito      june + rafa   pia, mara
set -uo pipefail
cd "$(dirname "$0")/.."
: "${OBJ:?set OBJ=\"what this round robin must answer\" (docs/BENCH_RULES.md)}"
[ $# -ge 1 ] && [ $# -le 3 ] || { echo "give 1-3 game numbers (1-6)"; exit 1; }
SECS=${SECS:-180}
for g in "$@"; do
  case "$g" in 1|2|3|4|5|6) ;; *) echo "game $g: not 1-6"; exit 1 ;; esac
done
ERR=0
P=rr_g; LV=()
[ "${LEVELS:-}" = 1 ] && { P=rrl_g; LV=(--levels); }
for g in "$@"; do
  ST=$(python3 tools/round_robin_fit.py --game "$g")
  if [ "${LEVELS:-}" = 1 ]; then
    LS=$(python3 tools/round_robin_fit.py --game "$g" --levels)
    echo "== game $g: STYLES=$ST SETS=$LS"
    BENCH_CHILD=1 KEEP=${KEEP:-40} DIFF=0 STYLES="$ST" SETS="$LS" tools/bench.sh "$P$g" "$SECS" 1 | tee "logs/$P$g.summary.txt"
  else
    echo "== game $g: STYLES=$ST"
    BENCH_CHILD=1 KEEP=${KEEP:-40} DIFF=0 STYLES="$ST" tools/bench.sh "$P$g" "$SECS" 1 | tee "logs/$P$g.summary.txt"
  fi
  E=$(grep -oE "script errors: [0-9]+" "logs/$P$g.summary.txt" | grep -oE "[0-9]+$")
  ERR=$((ERR + ${E:-1}))
  [ "${E:-1}" = 0 ] || { echo "game $g had script errors: batch stopped"; break; }
done
python3 tools/round_robin_fit.py ${LV[@]+"${LV[@]}"} --summary "$@" | tee "logs/${P%_g}_batch.summary.txt"
python3 tools/round_robin_fit.py ${LV[@]+"${LV[@]}"} | tee -a "logs/${P%_g}_batch.summary.txt"
NAMES=$(printf "$P%s+" "$@"); NAMES=${NAMES%+}
python3 tools/bench_log.py name="$NAMES" tool=round_robin obj="$OBJ" seeds="1" ran="1" secs="$SECS" \
  why="${WHY:-}" wall="$SECONDS" stop="$([ "$ERR" = 0 ] || echo "$ERR script errors")" < "logs/${P%_g}_batch.summary.txt"
