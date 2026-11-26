# Replay video tools

Three tools that make videos (trailers, reels) with the game's own rally replay and photo-mode
camera. Nothing in the game's files changes; all three are in `tools/`.

| Step | Tool | Does |
|---|---|---|
| 1 | `tools/replay_record.gd` | Plays a seeded AI match, saves each rally as a replay file, logs the match. With `--write-movie` the same run is a gameplay take (HUD on, real speed, the camera you choose). |
| 2 | `tools/replay_film.gd` | Opens the real pause menu > Photo mode, loads a rally and films it from a shot list: any speed, a camera that knows the ball's path, photo mode's lens. |
| 3 | `tools/replay_cut.py` | Joins replay shots and gameplay takes, with the game's sound, captions and the wordmark. |

Two helpers: `tools/film_copy.sh <dir>` makes the scratch copy to film from (window size and the
two clock patches that make a seed repeat exactly), and `tools/replay_scout.py <scan>/s*/track.jsonl`
ranks rallies, hands battles and special shots across recorded seeds. How to use it all, with shot
recipes and what failed: `docs/REPLAY_SHOT_GUIDE.md`.

Godot is not on PATH: `G` below is the binary `tools/bench.sh` uses. Film from a scratch copy
whose `window_width_override` / `window_height_override` in `project.godot` match the movie size
(1080x1920): the project's 540x960 override caps the movie otherwise. A window cannot be larger
than the screen, so a 2160x3840 window on this Mac draws the HUD double-size and cropped. For a
sharper picture set `PICKLEBALL_PIXEL_SCALE=0.6667` (the 3D drawn at 720x1280 instead of 360x640)
and let the cut scale 2x to 2160x3840.

## 1. Record

```bash
# The match and its rallies (headless is fine: about 20 s per 1500 ticks)
"$G" --headless --path . --fixed-fps 30 -s tools/replay_record.gd -- --mobile-runtime --autoplay \
  --doubles --seed=11 --rec-out=/abs/work/r11 --rec-ticks=1500
# A gameplay take of the same match: HUD on, real speed, one of the game's four cameras
"$G" --path . --resolution 1080x1920 --fixed-fps 30 --write-movie /abs/work/take3/take.avi \
  -s tools/replay_record.gd -- --mobile-runtime --autoplay --doubles --seed=11 \
  --rec-out=/abs/work/take3 --rec-ticks=1335 --cam-mode=3 --looks=power,rookie,ace,speedster --hide=line,buttons
```

- `--cam-mode`: 0 Center + serve, 1 Third person, 2 POV: ball lock, 3 First person.
- `--looks=id0,id1,id2,id3`: the game gives each AI player a random look per run; this pins them
  (by actor id) so every take and the replay show the same four players. Ids: `ace`, `bruiser`,
  `power`, `rookie`, `speedster`, `veteran`; a run's looks are the `looks` row of its `track.jsonl`.
- `--hide=line,buttons`: takes the ball's height line and the photo and REC buttons out of the
  picture (drawing only).
- `--blur=1.4`: the game's "Motion blur strength" setting (0 to 2) for this run only; it is not
  saved to the settings file. `tools/replay_film.gd` takes the same option.
- `--names=random` (or `name0,,name2`): player name tags in place of PARTNER. `--touch=1`: the
  on-screen stick and HIT button are drawn as if held, following what the player in your seat
  really does. The seat is still the AI: say "AI vs AI" wherever such a take is shown.
- Output: `rally_NN.rally` (the game's own replay format) and `track.jsonl`: frame rows, hit rows
  (`tick`, player, `mph`, `shot`: the name the game shows, e.g. DINK, ERNE, SMASH), and one `rally` row per rally with `first_tick` (the match tick of the replay's first record; a
  rally longer than a minute keeps only its newest minute).
- Check that a take is the same match as the recording: its hit rows must equal the recording's.
  A camera mode or window size can change a match; a take that differs is a different rally.

## 2. Film

```bash
"$G" --path . --resolution 1080x1920 --fixed-fps 30 --write-movie /abs/work/film/film.avi \
  -s tools/replay_film.gd -- --mobile-runtime --autoplay --doubles --seed=11 \
  --rally=/abs/work/r11/rally_01.rally --shots=/abs/work/film/shots.json --film-log=/abs/work/film/film.jsonl
```

Use the seed and options the rally was recorded with. `film.jsonl` has one row per filmed frame
(movie frame `pf`, shot, match tick, speed, camera, where the ball is on screen).

`shots.json`:

```json
{"first_tick": 26, "fps": 30, "looks": ["power", "rookie", "ace", "speedster"], "shots": [
  {"name": "smash_orbit", "from": 1219, "to": 1238,
   "speed": [[1219, 0.3], [1223, 0.15], [1229, 0.15], [1238, 0.8]],
   "orbit": {"around": "player:3", "radius": [3.2, 2.8], "height": [-0.4, 0.3], "deg": [20, 80]},
   "look": {"at": "player:3", "off": [0, 0.55, 0]}, "fov": [50, 44], "f": 2.8, "focus": "player:3"},
  {"name": "ball_ride", "from": 1227, "to": 1243, "speed": 0.45,
   "eye": {"at": "ball", "avg": 1, "along": -0.9, "up": 0.25},
   "look": {"at": "ball", "lead": 8, "avg": 2}, "fov": 70, "f": 4, "focus": "player:2"}
]}
```

| Field | Meaning |
|---|---|
| `from`, `to` | Match ticks (as in `track.jsonl`). `first_tick` is the rally's, from its `rally` row |
| `speed` | A number, or `[tick, speed]` keys for a ramp. Moments between ticks are blended, so any speed is smooth |
| `eye`, `eye_to` | Where the camera is; with `eye_to` it moves there over the shot |
| `orbit` | Instead of `eye`: circle an anchor (`radius`, `height`, `deg`, each a value or `[start, end]`) |
| `look`, `look_to` | What it looks at |
| `fov`, `roll` | Degrees, a value or `[start, end]` |
| `f`, `focus` | Photo mode's aperture (1.4 very blurry .. 22 all sharp) and what stays sharp (an anchor or metres) |
| `shutter` | Motion blur on cards, paddle and ball: 1 = as in play, 2 = double, 0 = none |
| `eye_smooth`, `look_smooth` | Seconds of lag on the camera or its aim (0 = locked on) |
| `ease` | `sine` (default), `linear`, `in`, `out` |
| `first_person` | Actor id drawn as the eye-view arms (for a shot from `head:N`) |

Anchors: `"ball"`, `"player:2"` (waist), `"head:2"`, `"paddle:2"`, `[x, y, z]`, or
`{"at": "ball", "lead": 6, "avg": 4, "off": [0, 0.3, 0], "along": -1.2, "side": 0.5, "up": 0.2}`.
`lead` looks that many ticks into the ball's future, `avg` averages ticks either side (a steadier
path), `along` / `side` / `up` are metres along the ball's direction of travel, to its right, and up.

Recipes that worked:

| Shot | Anchors |
|---|---|
| Ball's-eye ride | `eye` ball, `along` -0.9, `up` 0.25; `look` ball with `lead` 8 |
| Chase | `eye` ball `avg` 6, `along` -2.2, `side` 0.8, `up` 0.7, `eye_smooth` 0.25; `look` ball `lead` 2 |
| Hero orbit, slow | `orbit` round a player, 3 m, 60 degrees, speed ramp to 0.15 at the contact, `f` 2.8 |
| Spiral in, then out | `orbit` with `radius` shrinking (3.0 to 1.8), `deg` sweeping 100, `roll` 0 to 22, `ease` in; the next shot orbits the next subject from the same angle with `roll` 22 to 0, `ease` out |
| Flight arc | `eye` ball `avg` 3, `along` -2, `side` 1.6; slow at the top of the lob |
| Feet | `eye` a player with `off` 0.75 m down and 2 m away, `look` the same player 0.5 m down |

The camera stays inside photo mode's own limits (0.25 m off the ground, 14 x 18 m around the court).
Replays hold the players and the ball: hit flashes, shot-name callouts, the crowd's reactions and
sound are live effects and are not in a replay (the cut takes the sound from a gameplay take).

## 3. Cut

```bash
python3 tools/replay_cut.py /abs/work/edit.json
```

`edit.json` lists segments (`{"shot": name}`, `{"take": name, "from": tick, "to": tick}`,
`{"black": frames}`), captions and the logo; the format is at the top of `tools/replay_cut.py`.
Clips can come from several rallies: name each film under `"films"` and give a shot its `"film"`
and the `"sound"` take of that rally. Under a replay shot the sound is the gameplay take's audio for the same ticks, slowed with the
picture. The tool prints each segment's start time: that table is the beat sheet.

## Honesty rules (from the reel playbook)

- A replay shot is the recorded rally, shown by the game's own photo mode: say "replay camera" and
  "AI vs AI" on the video or in the caption.
- Gameplay takes are real speed with the HUD; slow motion only in replay shots.
- Numbers on screen come from `track.jsonl` or the HUD.

## A worked example

`logs/trailer/v2/source/` (not in git) holds the 2026-11-26 trailer: both shot lists, the edit list and
the render commands. Film from a copy of the build you want to show: the working copy for the
latest play, patched as in `docs/REEL_TOOLS.md` (two wall-clock reads) so a seed repeats exactly.
