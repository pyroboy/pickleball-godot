# s1-controls-lesson: the controls lesson

Stage 1 item 5, second half. Branch `swarm/s1-controls-lesson`.

## Built

- `scripts/ui/controls_lesson.gd` replaces the stub (same `setup(game)` contract). A CanvasLayer
  (layer 55: above the HUD, below banners 60 and the pause menu 100) with a small coach card that
  teaches five steps by doing, in any order:
  - MOVE: the human walks 1.5 m with the move input held (`Input.get_vector` of the move actions,
    which the left stick presses). Polled in `_process` from `player_left.get_global_transform_interpolated()`;
    a jump over 0.75 m in one frame (point reset) does not count.
  - SERVE: `human_shot_chosen` with `serve: true` (foundation's serve emit).
  - TAP: a `human_shot_chosen` with `touch: true`, then `ball.actor_hit_paddle` for the human's actor id
    within 1.5 s of lesson game time.
  - HOLD: the same with `touch: false`.
  - AIM: a shot that met the paddle whose flick was past `HumanShotChoice.FLICK_DEADZONE` (0.25) or whose
    target was 1 m or more off the centre line. One aimed contact can finish AIM and TAP/HOLD together.
- The prompt is the next undone step that fits the moment: SERVE first while the game waits for the
  human's serve; otherwise MOVE, TAP, HOLD, AIM; then "Serve when it is your turn" if only SERVE is left.
  Each prompt is one line plus a muted gesture hint, in the words of the guide-text package's Beta 1 list
  (left stick, Tap HIT, Hold HIT, swipe, hold HIT / drag to aim / let go, the small wheel, the ring turns
  green). A done step shows its tick ("✓ Touch shot") for 1.2 s, then the next prompt.
- Heading "CONTROLS n/5" in the pixel font; a SKIP button (88 units = 45.8 pt) always on the coach.
- After the fifth step: the card widens to "YOU HAVE THE CONTROLS" with KEEP PLAYING (hides the coach, the
  match goes on) and MAIN MENU (`PauseController.return_to_title()`).
- Skip and done each set `lesson_done = true` and append one play-log line
  `{"event":"lesson","result":"done|skipped","steps":n,"seconds":s}`, once.
- The match is a normal match: the lesson only listens (two signals, one position read). No ball, AI,
  timing or scoring code is touched. Default process mode, so pause stops it; text changes only on
  events (never per frame); no print. `proc.controls_lesson` is recorded.
- All words in one `const WORDS` block at the top of the script.
- `tools/controls_lesson_test.gd` (137 checks).

## Files

- `scripts/ui/controls_lesson.gd` (replaces the stub)
- `tools/controls_lesson_test.gd` (new)
- `docs/swarm/packages/s1-controls-lesson.md` (this note)
- `docs/BENCH_LOG.md` (two bench entries and their verdicts, written by tools/bench.sh)

## Checks (command and result)

- Smoke `--headless --quit-after 600 | grep errors`: only "ERROR: 2 resources still in use at exit" (baseline), before and after the last edit.
- `--fixed-fps 60 -s tools/controls_lesson_test.gd -- --mobile-runtime`: 137 checks, 0 failed, exit 0, no script errors.
  Covers: node exists with the meta, meta consumed, `controls_lesson_active` set, first prompt = current step;
  pause stops `_process` (tick counter unchanged while paused, runs again after); layout at 720x1280 and 375x667
  (coach 456x234 at (16,158); done card 688x230): inside viewport and safe area, clear of `stick_zone`, `hit_zone`,
  the score board, the toolbar and the serve / shot / speed pill regions; Skip / Keep playing / Main menu 45.8 pt,
  captions fit; heading and hint 14.1 pt, prompt and body 14.6 pt; MOVE by holding the move action (1.5 m in 0.6 s);
  another actor's contact and a contact 1.8 s late do not count; a serve completes only SERVE; TAP and HOLD
  without aim; a small flick on a centred target is not aimed; a 0.6 flick completes AIM; done card, `lesson_done`,
  one "done" line with 5 steps; Keep playing hides the coach and logs nothing more; a second lesson's Skip
  (pressed twice) logs one "skipped" line and sets `lesson_done`; a match without the meta has no ControlsLesson.
  `user://s1_tests/` is removed afterwards (checked: not left in the project's user dir).
- Same test windowed (`--path . --fixed-fps 60 -s tools/controls_lesson_test.gd -- --mobile-runtime`, under the lock): 137 checks, 0 failed.
- `-s tools/rule_tests.gd`, `fault_tests.gd`, `flight_tests.gd`, `player_profile_tests.gd`: exit 0, no FAIL, no script errors.
- `-s tools/human_shot_choice_tests.gd`: exit 1 with the one baseline failure ("tap/hold boundary at 0.18 s of a 0.45 s charge"), nothing new.
- `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime` and `tools/hud_guide_test.gd -- --mobile-runtime`: exit 0, no FAIL.
- Bench `tools/bench.sh s1_lesson_off 60` and, after adding the perf timer, `s1_lesson_off2 60` (lock, OBJ/WHY): 0 script errors;
  `pose_diff` against `bench_swarm_base` IDENTICAL within 1.00 mm both times; points 3, serves 4, rally 7.0 s (unchanged).
  Budget (off2): scoped tick 2.90 ms (budget 3, OK); worst tick mean 8.2 / p90 9.0 ms (over 6 ms, as on the base). Verdicts filled in.
- `proc.controls_lesson` (windowed test run, `--perf-out`): 0.00-0.05 ms avg per frame; worst 4.2 ms in one second, the frame a
  step completed (label text change and card refit). Headless run: 0.01 ms avg.
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`): no errors; one benign physics-interpolation warning on the
  title menu ball camera (same as the other packages).

## Not checked

- Starting the lesson from the title menu: on this branch the title has no Controls lesson button or first-launch offer yet
  (that is `s1-title-beta1`, built in parallel; its `start_match("lesson")` must set the tree meta `controls_lesson = true`).
  The windowed run therefore stopped at the title; the lesson itself ran in a real window through the test, which sets the
  meta the same way the menu will.
- The five steps played by hand with real touches: the test emits the game's own signals with test payloads for SERVE / TAP /
  HOLD / AIM (MOVE was real movement from the held move action). A real swipe's `flick` and a real contact were not driven.
- A phone with a notch (headless `safe_rect` is the full view); the card is placed from `safe_rect` with the same top band
  offsets as `hud.gd`, so it should follow, but it was not seen on a device.
- Landscape (desktop) layout: the card is placed at scale 1 under the same offsets; not checked against the desktop HUD.

## Decisions

- MOVE counts only frames with the move input held: a point reset teleports the player and an assist could move it; neither is the player moving.
- One aimed contact can finish AIM and TAP or HOLD together: an aimed touch shot is both, and making the player repeat it teaches nothing.
- The contact window runs on lesson game time (stops while paused, slows with slow-motion aiming): the 1.5 s is about the ball's flight, not the clock.
- SERVE is shown first whenever the human may serve and the game waits: that is the only moment it can be done.
- A match that ends before the five steps hides the coach and logs nothing, `lesson_done` stays false: the lesson was neither done nor skipped, so the menu can offer it again.
- Coach sits in the left column under the score pill (top = safe top + 158 units), clear of the shot / speed pills; the done card takes the full width for its two buttons for the moment it shows: the controls are at the bottom, so the top band is the only free space.
- Layer 55: above the HUD, below the cinematic banner and offscreen indicator (60) and the pause menu (100).
- Skip is a quiet (muted) button, Keep playing primary, Main menu quiet: Skip must be there without pulling the eye from the court.
- `PerfMonitor` is looked up at `/root/PerfMonitor` instead of the global name: a test script preloading the lesson compiles it before autoload names exist.

## Plan corrections

- None to the plan text. Note for the stage verifier: the lesson is reachable only once `s1-title-beta1` lands the menu button and
  first-launch offer calling `start_match("lesson")` (setting `controls_lesson`), and `local_doubles` false so the lesson is singles.

## Hand-off

- Watch new players use the lesson on the iPhone (at least one who has never played): note which prompt each gets stuck on, whether
  the SWIPE step is found without help, and whether anyone presses Skip by mistake. Only a person can watch people play.
- On the phone, check the coach card under the notch sits below the score pill and does not hide the far player.

## Outside my files

- `docs/BENCH_LOG.md`: the two bench runs append their entries by rule; I filled in the Verdict lines only.
