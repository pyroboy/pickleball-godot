# s1-photo-clean-view

Stage 1 item 6: does photo mode's HIDE button give a clean view for screen recording?

## Finding

**Works, with these gaps.** After HIDE, the only things drawn on screen are the match picture
(3D view through the PixelPost effect; the focus blur too when the aperture is opened) and the
logo watermark in the bottom right corner; with LOGO off, nothing but the picture. This holds
for the paused moment and for a saved rally playing with PLAY: the rally keeps advancing with
the panel hidden (scrub 135 -> 91 of 139 ticks in 1.2 s, the drawn ball moves), and the panel
stays hidden until a tap. Checked headless at 720x1280 and 375x667 by walking every CanvasItem
in every CanvasLayer and on the root canvas (tools/photo_clean_view_test.gd, 50 checks).

What a screen recording would capture after HIDE: the court picture, the logo (unless LOGO is
off), plus whatever iOS itself draws (status bar, recording indicator), which the game cannot
see from a test.

Gaps:
- A take starts with the panel visible: the tester presses HIDE in the take, and the tap that
  brings the panel back (to stop, scrub or pick another rally) is in the take too. Trim both
  ends in Photos. By the code (not tested to the end), a replay that reaches its end stops on
  its last tick with the panel still hidden, so a take can end without a tap.
- PLAY then HIDE takes two presses: the first frames of the rally play with the panel up.
  Press PLAY, then HIDE, and trim the start.
- Saved rallies only exist if REC was on or the tester answered "SAVE RALLY?" after the point.
- The photo panel's buttons are 54-60 viewport units tall, which is 28-31 pt on a 375 pt wide
  phone: under the 44 pt touch target (reported by the test, not failed: not a new screen).
- Mac only: the F3 frame graph (PerfMonitor) is not hidden by photo mode. Not reachable on the
  phone.

Can testers post replays now? Yes, of their own saved rallies, by iOS screen recording
(Control Center) with HIDE and trimming both ends, once the phone check below confirms the
iOS side. Stage 5's upright replay view is not needed for a first post; what Stage 5 would add
is a take with no panel at its start or end (auto-start hidden) and an upright crop.

## Built

- `tools/photo_clean_view_test.gd`: loads a match, serves for the human seat when it is their
  serve, records one real rally in memory, writes it to `user://photo_clean_view_test/`
  (deleted at the end; never `user://rallies`; the HUD's save handler is disconnected for the
  run), opens pause > Photo mode, then per size (720x1280, 375x667): panel layout, HIDE ->
  only PixelPost and the logo drawn, tap -> panel back, LOGO off + HIDE -> only PixelPost,
  tap -> panel back. Then loads the rally, PLAY + HIDE, samples playback for 1.2 s (advances,
  ball moves, panel stays hidden, clean list with logo on and off), tap -> panel back, DONE ->
  pause menu, Resume -> HUD layer visible and drawing.
- Two small fixes in `scripts/ui/photo_mode.gd` `_place`, found by the test:
  - Safe area through `mobile_layout.gd` `Layout.safe_rect` instead of the raw display safe
    area. Off the phone the raw value is the desktop's (or empty, headless), which put the
    panel and the logo off the bottom of the screen. Same numbers on the phone.
  - The panel is placed again when its minimum size changes (deferred). The preset row only
    wraps once it has a width, so the panel grew by about 120 units after the first layout and
    its bottom row (HIDE / LOGO / DONE) started below the screen until something re-placed it.

## Files

- `tools/photo_clean_view_test.gd` (new)
- `scripts/ui/photo_mode.gd` (layout fix above)
- `docs/swarm/packages/s1-photo-clean-view.md` (this note)
- `docs/BENCH_LOG.md` (bench entry s1pcv_off, appended by tools/bench.sh, verdict filled)

## Checks

- Smoke `godot --headless --path . --quit-after 600 | grep -iE "script error|parse error|error:"`:
  baseline only (`ERROR: 2 resources still in use at exit`).
- `godot --headless --path . --fixed-fps 60 -s tools/photo_clean_view_test.gd -- --mobile-runtime`:
  `PHOTO CLEAN VIEW  50 checks, 0 failed`, exit 0. Before the layout fix: 6 failed (panel and
  logo outside the viewport), then 1 (panel bottom below the screen on entry).
- `tools/pause_menu_test.gd` (fixed-fps, mobile-runtime): 149 checks, 0 failed.
- `tools/wall_drill_test.gd` (fixed-fps, mobile-runtime): exit 0.
- `tools/rule_tests.gd`, `fault_tests.gd`, `flight_tests.gd`, `backhand_serve_tests.gd`,
  `bert_tests.gd`, `body_hit_fx_tests.gd`, `digital_scoreboard_tests.gd`,
  `pair_positioning_tests.gd`, `phone_shot_panel_tests.gd`, `shot_style_tests.gd`: all exit 0.
- `tools/human_shot_choice_tests.gd`: exit 1, the known baseline FAIL only ("tap/hold boundary
  at 0.18 s of a 0.45 s charge").
- `tools/autopose_handles_tests.gd`: exit 0; prints the known studio_viewport.gd:646 script
  error (the same error twice in this run; it is in Pose Studio code this package does not touch).
- Bench (photo_mode.gd is preloaded by the pause menu, so the match loads it):
  `OBJ=... tools/bench.sh s1pcv_off 60`, script errors 0; `tools/pose_diff.py` against
  `bench_swarm_base.pose.jsonl`: IDENTICAL within 1.00 mm. Points 3, serves 4, same as the base.
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`): one warning, the known
  title-screen camera interpolation warning; no errors. (Title screen only: photo mode was
  not opened in the window.)
- Perf: photo mode records no `proc.*` label (it runs only while paused), so there is no
  screen cost line to report.

## Not checked

- Anything iOS draws or does: status bar, the red recording indicator / Dynamic Island,
  Control Center screen recording itself, whether the recording includes game audio.
- Real touch on the phone (the test sends touch events straight to photo mode's `_input`).
- The panel layout on a real notched phone's safe area (headless has none; the formula is the
  same as before on the phone).
- A saved rally from an older build or another match setup (the test records and plays its own).
- Photo mode opened in the Mac window by hand.

## Decisions

- Test sends the human seat's serve (`_perform_serve(0.6)`) when it is their turn: with no
  input the match waits for that serve and no rally is ever recorded.
- The recorded rally is saved with the recorder's own writer (`PickleReplay.save_finished`, or a
  copy of the script format) to a test path: `save_last_rally` only writes to `user://rallies`,
  which the test must not touch, and changing its path is outside this package.
- `video.rally_prompt` is switched on in memory only if REC and the prompt are both off, and put
  back right after the rally: the recorder only runs while a rally could be saved.
- Touch targets under 44 pt are printed as NOTE, not failed: photo mode is not a new screen and
  resizing its panel is visual polish outside this package.
- Fixed the panel layout although the brief limits fixes to the HIDE path: the logo position
  after HIDE comes from the same `_place`, and the entry bug hid the HIDE button itself.

## Plan corrections

- Stage 1 item 6 can be marked: "photo mode's hide button gives a clean view: works with gaps
  (panel is in the first and last frames of a take; logo stays unless LOGO is off)".
  Stage 5's replay view is not needed for testers' first posts; keep it for auto-start-hidden
  takes and the upright crop.

## Hand-off

1. On the iPhone (current build): start a match, play one point and answer SAVE RALLY? (or turn
   REC on); pause > Photo mode > RALLIES, pick it; start Control Center screen recording; press
   PLAY, then HIDE; let the rally end; stop the recording. In Photos check: no game panel or
   label in the middle of the take, the logo in the bottom right corner (or none with LOGO off),
   what the status bar / recording indicator shows, whether game sound was recorded, and that
   the panel's HIDE / LOGO / DONE row sits above the home indicator on entry. Report it in the
   Stage 1 notes; if all is fine, testers can be told how to post replays.

## Outside my files

- `docs/BENCH_LOG.md`: the s1pcv_off entry, appended by `tools/bench.sh`, verdict filled in.

## Review fixes

- Finding (should-fix, `tools/photo_clean_view_test.gd` step 1): real. When no rally was
  recorded within 90 s the test printed a NOTE, skipped every replay check and still exited 0,
  so the replay half (which Stage 5 depends on) could not fail. A rally records headless
  (native recorder, about 5 s), so the fallback the brief allowed does not apply. Fixed: the
  NOTE is now a `_check` "a rally was recorded and written within 90 s" that also checks the
  file exists; a recording failure now fails the test (exit 1). The replay steps still jump
  to the DONE checks after that failure so the rest of the run reports too.
- Checks after the fix: the test `PHOTO CLEAN VIEW  51 checks, 0 failed`, exit 0 (rally 4.9 s,
  native). Negative run (a throwaway copy with the wait cut to 0.1 s, deleted after):
  `FAIL  a rally was recorded and written`, exit 1. Smoke: baseline line only.
  `rule_tests`, `fault_tests`, `flight_tests`: exit 0. `pause_menu_test` (fixed-fps,
  mobile-runtime): exit 0. No bench: only the test file changed, nothing the match loads.
