#!/bin/zsh
# Film copy: a scratch copy of the game for filming videos (docs/REPLAY_SHOT_GUIDE.md).
# The game repo itself is never changed. The copy differs from it in three ways only:
#   - the window override is 1080x1920 (the project's 540x960 caps the movie size);
#   - two wall-clock reads use game time (game_serve.gd waiting tick, match_erne_action.gd AI
#     retry), so a seed replays exactly even when filming runs slower than real time.
# Usage: tools/film_copy.sh <target dir> [head]
#   default: the working copy as it is now (the latest build, uncommitted work included)
#   head:    the last commit only
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$1"
[ -n "$OUT" ] || { echo "usage: tools/film_copy.sh <target dir> [head]"; exit 1; }
rm -rf "$OUT"; mkdir -p "$OUT"
if [ "$2" = "head" ]; then
  git -C "$ROOT" archive HEAD | tar -x -C "$OUT"
  cp -R "$ROOT/.godot" "$OUT/.godot"
  (cd "$ROOT" && find . -name "*.import" -not -path "./.godot/*" -not -path "./.git/*" | rsync -a --files-from=- . "$OUT/")
else
  rsync -a --exclude .git --exclude logs --exclude "native/godot-cpp" --exclude "*.avi" --exclude export --exclude exports "$ROOT/" "$OUT/"
fi
python3 - "$OUT" <<'PY'
import sys
out = sys.argv[1]
def patch(path, pairs):
    p = f"{out}/{path}"; s = open(p).read(); n = 0
    for a, b in pairs:
        n += s.count(a); s = s.replace(a, b)
    open(p, "w").write(s); return n
n1 = patch("scripts/game_serve.gd", [
    ("return Time.get_ticks_usec() - _waiting_tick_usec < WAITING_TICK_STALE_USEC", "return Engine.get_physics_frames() - _waiting_tick_usec < 4"),
    ("_waiting_tick_usec = Time.get_ticks_usec()", "_waiting_tick_usec = Engine.get_physics_frames()")])
n2 = patch("scripts/match_erne_action.gd", [
    ("var now: int = Time.get_ticks_msec()", "var now: int = int(Engine.get_physics_frames() * 1000.0 / 30.0)")])
n3 = patch("project.godot", [("window_width_override=540", "window_width_override=1080"), ("window_height_override=960", "window_height_override=1920")])
print(f"film copy at {out}: serve clock {n1}/2, erne clock {n2}/1, window {n3}/2 patched")
if (n1, n2, n3) != (2, 1, 2): print("WARNING: a patch did not match: the game code changed; check that a seed still repeats exactly")
PY
