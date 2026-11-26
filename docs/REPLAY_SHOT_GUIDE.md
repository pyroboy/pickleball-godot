# Making trailer shots: notes for a new session

How to get from "make me a trailer" to a finished vertical video with the replay video tools,
and what was learned making the first two (2026-11-26). Tool reference (every option and field):
`docs/REPLAY_VIDEO_TOOLS.md`. Worked examples: `logs/trailer/v2/source/` (trailer A) and
`logs/trailer/b/source/` (trailer B); `logs/` is not in git, so they may be gone.

## What the owner wants (said while reviewing the first cuts)

- The video is about the play. No "barangay" wording, no shots that are about the town; the
  court's buildings may only be background, small or blurred.
- Cinematic camera work: ball rides, ball's point of view, orbits, spiral transitions, slow
  motion, motion blur (game setting 1.4), lens blur (f/2.8, f/5.6 or f/8).
- Real gameplay in the mix: the HUD and the game's own cameras (Center, Third person, First person).
- Few captions, each naming a real gameplay feature on the beat that shows it (footwork, cross-court
  dinks, a hands battle, a shot's name and speed). No slogans.
- Interesting play: hard cross-court dinks, hands battles, special shots.
- The latest build (the working copy), 9:16, sharper than the phone default.
- In gameplay takes: player names in place of PARTNER, the stick and HIT button shown as held, no
  height line under the ball, no photo or REC buttons.
- The trailer logo is `logs/trailer/v2/logo_v2.png` (no banderitas). The game's title art is unchanged.

Honesty lines that never bend: every frame is a real moment of a real seeded rally; every number
on screen comes from the data; say "AI vs AI · replay camera" once on the video.

## The pipeline in six steps

`G` is the Godot binary `tools/bench.sh` uses. Work in a scratch folder, never in the repo.

```bash
# 1. A film copy of the build to show (the working copy = latest build; add "head" for the last commit)
tools/film_copy.sh /abs/work/film
# 2. Scout: record many seeds headless (about 25 s each for 9000 ticks; 8 at a time is fine)
"$G" --headless --path /abs/work/film --fixed-fps 30 -s tools/replay_record.gd -- --mobile-runtime \
  --autoplay --doubles --seed=12 --rec-out=/abs/work/scan/s12 --rec-ticks=9000
python3 tools/replay_scout.py /abs/work/scan/s*/track.jsonl          # rallies, hands battles, special shots
python3 tools/replay_scout.py /abs/work/scan/s*/track.jsonl --hits 12:720:760   # one stretch, hit by hit
# 3. Write shots.json for each chosen rally (first_tick from its rally row), then film
PICKLEBALL_PIXEL_SCALE=0.6667 "$G" --path /abs/work/film --resolution 1080x1920 --fixed-fps 30 \
  --write-movie /abs/work/t/film/film.avi -s tools/replay_film.gd -- --mobile-runtime --autoplay --doubles \
  --seed=12 --blur=1.4 --rally=/abs/work/scan/s12/rally_02.rally --shots=/abs/work/t/film/shots.json \
  --film-log=/abs/work/t/film/film.jsonl
# 4. Gameplay takes of the same seed, one per camera you will use (0 center, 1 third, 3 first person)
PICKLEBALL_PIXEL_SCALE=0.6667 "$G" --path /abs/work/film --resolution 1080x1920 --fixed-fps 30 \
  --write-movie /abs/work/d0/take.avi -s tools/replay_record.gd -- --mobile-runtime --autoplay --doubles \
  --seed=12 --rec-out=/abs/work/d0 --rec-ticks=2495 --cam-mode=0 --looks=power,rookie,ace,speedster \
  --hide=line,buttons --blur=1.4 --names=migs_07,,dinkqueen, --touch=1
# 5. Look at frames (below), fix shots.json, film again (a film run is about a minute)
# 6. Cut
python3 tools/replay_cut.py /abs/work/edit.json
```

Checks that must pass before cutting:
- Each take's hits equal the scouted match's (same tick, same player) up to the take's last tick.
  A camera mode, window size or frame rate can change a match; a take that differs is another rally.
- The film copy repeats: the same seed twice gives the same hits (the script's patches make this so).
- Create the take's folder before `--write-movie`, or the movie fails to open.

## Choosing what to film

Pick from data, not by watching. `replay_scout.py` gives four lists:

- **Rallies** by variety. Under a minute is best: the game keeps only the newest minute of a
  rally, so a replay of a longer one starts late (`first_tick` in the rally row says where).
- **Hands battles**: 4 or more volleys, each within 0.67 s. The best ones run straight into a lob
  and a smash; film the lot.
- **Special shots**: check the flight before captioning a name. One "ATP" in the scan crossed
  over the middle of the net; a player would call that wrong.
- **Cheap ticks**: a take must run from tick 0 to the moment (about 30 s of render per 1000
  ticks), so early rallies cost less. Replay shots cost the same wherever they are.

Clips may come from several seeds: pin the players' looks with `--looks` and they are the same four.
Default difficulty gives the most varied play; Hard mostly makes dink rallies longer.

## Shot recipes that worked

All in `shots.json` terms. Court: net at z = 0, your pair (players 0 and 2) at z > 0, opponents
(1 and 3) at z < 0, x across (-3 to 3), y up. `fov` is across the screen (the short side).

| Shot | Recipe | Use |
|---|---|---|
| Ball ride in | `eye` ball `avg` 2, `along` -1.5, `up` 0.5; `look` the hitter it is flying to, `off` y 0.5; `fov` [50, 38]; speed 0.7 easing to 0.25 at the contact | Opener; ends on the hit |
| Spiral in | `orbit` the hitter, `radius` [3.0, 1.8], `height` [-0.6, -0.2], `deg` sweeping 100, `roll` [0, 22], `ease` in; speed 0.3, 0.12 across the contact (4 ticks); f/2.8 | The peak hit |
| Spiral out | Next shot orbits the next subject (the ball, or the receiver) from the same angle, `roll` [22, 0], `radius` growing, `ease` out | Transition out of a spiral in |
| Spiral on the ball | `orbit` the ball (`avg` 2), `radius` [2.8, 1.4], `deg` [0, 140], `roll` [0, -20] | Into a hands battle |
| Battle orbit | `orbit` one player, `radius` [1.5, 3.6], `deg` sweeping 180, `look_to` the ball; speed 0.7 with 0.25 for 3 ticks around each contact | 5 hits in one move |
| Diagonal dinks | Fixed `eye` behind the cross-court hitter, outside the sideline, 1.5 m up, e.g. [-3.7, 1.5, 4.7]; `look` ball `avg` 4, `look_smooth` 0.25; `fov` 26; 0.4 for 4 ticks at each contact | Cross-court dinks: the ball travels up the frame |
| Pair shift | Fixed `eye` near a net post on your side, 1.6 m up, e.g. [-3.6, 1.6, 0.6]; `look` a point between the pair at shin height; `fov` 36 | Both players moving together |
| Feet | `eye` the player `off` [0.3, -0.7, -2.6] (in front, low); `look` the same player `off` [0, -0.62, 0]; `fov` 22; speed 0.6; `shutter` 0.7 | Footwork |
| Worm's eye | `eye` the hitter `off` [0.5, -0.65, 1.9], sliding to [-0.6, -0.65, 1.7]; `look` `paddle:N`; `fov` [44, 38] | Overheads: the background is sky |
| Lob from ahead | `eye` ball `avg` 3, `along` +2.8, `side` 0.8, `up` -0.35; `look` ball; slow at the top | A lob without the town behind it |
| Low baseline | Fixed `eye` low in the gap between your pair, e.g. [0.5, 0.4, 6.2]; `look` ball; `fov` 30 | A put-away coming at the lens |
| Top-down end card | `eye` [0, 13, 1.2] to [0, 9, 0.8], `look` [0, 0, 0] fixed, `roll` [-30, 0] | Under the logo: court only, no town |
| High orbit end card | `orbit` the winner, `radius` [3.5, 5], `height` [2.5, 5.5]; `look` `off` [0.8, -0.6, 0.8] | Same job, a player in frame |

Speed: slow only around a contact, and come back up. A whole shot at 0.3x drags; 0.12 to 0.25
for 3 or 4 ticks at the hit, 0.6 to 1.0 elsewhere, reads as intent.
Lens: f/2.8 for one player close, f/4 to f/5.6 for a ball in flight or a pair, f/8 for top-down,
f/22 only when nothing should blur. Set `focus` to the subject, not the default.

## What failed, so don't repeat it

- **Rendering faster than 30 fps for slow motion**: in this build 60 and 90 fps play a different
  rally. Slow motion comes from the replay (ticks are blended), never from the frame rate.
- **A 2160x3840 window**: larger than the Mac's screen, so the HUD draws double-size and cropped.
  Film at 1080x1920 with `PICKLEBALL_PIXEL_SCALE=0.6667`; the cut scales exactly 2x.
- **Level cameras in portrait**: a camera at standing height looking level puts the horizon at
  mid-frame, with half the picture empty sky or floor. Go low and look up, or go high and look down.
- **Cameras at the net tape or a post**: the tape or post fills the frame as the camera pans.
  Stand off the net by a metre or more.
- **An orbit that crosses the net**: for a player 2.5 m from the net keep the radius under 2 m,
  or the lens ends up behind the mesh.
- **Tracking the ball from straight above**: the court spins under it. Fix the look point and use `roll`.
- **A chase across several hits**: the camera whips over the net each time. One flight per chase.
- **Looking toward the far end from behind a lob**: the hall becomes the subject. Shoot from ahead
  of the ball, or from below.
- **A fixed camera behind a player**: a head or back walks into the lens. Trim the start (`from_k`
  in the edit) or stand in the gap between the pair.
- **Showing the same hit three times** (ride, orbit, real speed, then again later): twice at most,
  slow once and real speed with the HUD once.
- **Two HUD takes back to back**: split them with replay shots and give each one job.
- **Wide dink shots at real speed from above**: the dinks look weak. Get low, long lens, slow at contact.

## Checking framing without guessing

1. `film.jsonl` has the ball's place on screen per frame (`ball`: fractions of width and height):
   count the frames it is inside, and inside the safe zone (out of the top 10%, right 15%, bottom 20%).
2. Contact sheet per shot (six frames each) with ffmpeg `select` + `tile`, read as an image. Look
   for: subject size, cropped players, anything against the lens, empty sky, the town in focus.
3. For a second opinion, give a fresh agent the sheets, `film.jsonl`, `shots.json` and the hit list
   and ask for a table of fixes in recipe terms. Two that worked: a storyboard manager (structure,
   pacing, caption plan) and a photo director (framing per shot, with numbers).
4. Fix, film again, look again. Budget two or three rounds.

## Structures that worked

- **Trailer A, one highlight reel (30 s):** special-shot opener (ride in, spiral in, spiral out),
  first-person take, footwork (pair, then feet), cross-court dinks, third-person take, hands battle
  (spiral on the ball, battle orbit), the same battle at real speed with the HUD running into a
  smash, a put-away at a low lens, end card. Captions: SCORPION · 40.4 mph, FIRST PERSON,
  FOOTWORK, CROSS-COURT DINKS, HANDS BATTLE · 5 shots in 1.8 s.
- **Trailer B, the shot list (21 s):** one rally as eight bits of 1.5 to 2.5 s, each a different
  named shot with its own camera idea and its name and speed as the caption, three short HUD
  takes between them, end card "EVERY SHOT HAS A NAME".
- Open on the best moment, no logo first. The slow-motion beat and its real-speed HUD replay are
  a pair: the second proves the first. End on the wordmark over a court-only frame.

## Captions

- Main line 4 words at most, optional small sub-line (a speed, a count, the shot names).
- Top-left (`y` 0.12) over sky; `y` 0.6 to 0.66 when the subject is high in frame. Never over the HUD.
- Speeds and counts from `track.jsonl` (`mph`, tick gaps: 30 ticks = 1 s).
- Shot names as the game labels them (`shot` in the hit rows), underscores as spaces.

## Gotchas

- The film copy shares the game's user folder. The tools never write there: `--blur` is set in
  memory only, rallies are saved to the folder you name. Don't call the game's own save paths.
- The film copy is a snapshot. If the owner asks for "the latest build", make a new copy and scout again:
  rallies differ between builds.
- Replays hold players and ball only: no hit flashes, shot labels, crowd reactions or sound. The cut
  takes sound from a gameplay take of the same seed (`"sound"` per segment for other rallies).
- `--touch=1` draws the controls as held but the seat is still the AI. Keep the AI line on the video.
- Files over 30 MB don't reach a phone viewer: also make a smaller copy (`-crf 25`).
- Put deliverables in `logs/trailer/<name>/` (opens in the app, ignored by git, add `.gdignore`).
