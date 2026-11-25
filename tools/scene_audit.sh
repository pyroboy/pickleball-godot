#!/bin/bash
# Scene audit: a windowed all-AI doubles match at the phone's portrait size, real frame
# times (no fixed fps), with the scene audit on (tools/scene_audit.gd).
# Usage: tools/scene_audit.sh <name> [seconds=60] [seed=1]
#   SWAP=1        face the pandesal end (like the pause menu's Court view)
#   BASE=1        leave the scene detail pass out (scripts/environment/env_detail.gd)
#   RES=WxH       window size (default 590x1278, the iPhone's 19.5:9 portrait)
#   -> logs/audit_<name>.json (places, meshes, draws), logs/audit_<name>.perf.jsonl
# Then: python3 tools/scene_audit.py logs/audit_<name>.json [logs/audit_<base>.json]
set -uo pipefail
cd "$(dirname "$0")/.."
NAME=${1:?name}; SECS=${2:-60}; SEED=${3:-1}
mkdir -p logs
if [ -z "${GODOT:-}" ]; then
  for c in "$(command -v godot 2>/dev/null)" /Applications/Godot.app/Contents/MacOS/Godot \
           "$HOME/Documents/Codex/2026-10-15/task/duos-integration/toolchain/Godot.app/Contents/MacOS/Godot"; do
    [ -n "$c" ] && [ -x "$c" ] && GODOT="$c" && break
  done
fi
"$GODOT" --path . --resolution ${RES:-590x1278} --quit-after $((SECS * 60)) res://scenes/game.tscn -- \
  --mobile-runtime --autoplay --doubles --seed=$SEED $([ "${SWAP:-0}" = 1 ] && echo --scene-audit-swap) $([ "${BASE:-0}" = 1 ] && echo --no-scene-detail) \
  --perf-out="$PWD/logs/audit_$NAME.perf.jsonl" --scene-audit="$PWD/logs/audit_$NAME.json" > "logs/audit_$NAME.log" 2>&1
echo "script errors: $(grep -cE 'SCRIPT ERROR|Parse Error' "logs/audit_$NAME.log")"
grep -hE 'SCRIPT ERROR|Parse Error|ERROR:' "logs/audit_$NAME.log" | sort | uniq -c | sort -rn | head -5
python3 tools/scene_audit.py "logs/audit_$NAME.json"
python3 tools/perf_report.py --short "logs/audit_$NAME.perf.jsonl"
