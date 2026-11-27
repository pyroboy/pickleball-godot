# Package s2-settings-probe (Stage 2)

Branch `swarm/s2-settings-probe`, worktree `pickleball-godot-swarm-wt/s2-settings-probe`.

## Built

- **Two settings** in `scripts/ui/settings.gd` `DEFAULTS`, both int, default 0 = today:
  `gameplay.aim_speed` (0 Casual, 1 Real speed, 2 Short window 0.3 s) and
  `gameplay.match_format` (0 To 11 side-out, 1 Side-out to 7, 2 Rally scoring to 7).
  `INT_CHOICES` + `_int_choice()`: any value that is not an int in 0..2 (7, -1, 3, "x", "", 1.5,
  true) reads as 0, from the saved file and from a `--set=` pin alike. Nothing reads them yet in
  this tree: `scripts/solo_aim_focus.gd` (s2-real-speed) and `scripts/match_format.gd`
  (s2-match-core) do.
- **Settings > Gameplay**: "Game format" option row right after AI Difficulty; "Aim speed" option
  row right above the "Rally aim window" slider, then one muted 16 px note ("The rally aim window
  below applies to Casual only. A new game format starts with the next game."). Words in the
  `S2_WORDS` const block at the top of `scripts/ui/settings_panel.gd`.
- **14 pt floor in the settings panel (portrait)**: `_fit_panel` now raises every font to at least
  14 pt, computed from the window's points (`window width / DisplayServer.screen_get_scale()`).
  Before, all Settings text was 13 pt (labels) and 10.4 pt (notes) on a 375 pt phone; the new
  rows could not pass the rule otherwise. 720x1280 is unchanged (the floor is 14 units there).
- **`--pin-settings`**: `RuntimePolicy.pin_settings`. In `settings.gd` `_pinned()` = autoplay or
  pin_settings: the gameplay section returns the `--set=` pin or the default (never the saved
  file), perf switches come only from pins, and `_queue_save` / `_do_save` are no-ops, so a bench
  or tool run cannot change `user://settings.cfg`. Default runs (neither flag) unchanged.
- **Scripted human seat**: `tools/human_seat_bench.sh` always passes `--pin-settings` and pins
  `gameplay.difficulty` (DIFF, default 0) and the four `gameplay.ai_style_*` (STYLES, as
  bench.sh); `SETS=k=v,...` -> `--set=`; `AIM=1` -> `--hp-aim`; with `OBJ` it appends one
  `docs/BENCH_LOG.md` entry (tool=human_seat, data from the probe_outcome note; `WHY` required
  for a seed past 1). Without OBJ it is the timing tool it was.
- **Probe `--hp-aim`** (`tools/_human_perf_probe.gd`): after each HIT press (rally contact and
  serve) it sends one `InputEventScreenDrag` on the HIT pad toward a deep corner, alternating
  left / right, scaled by `aim_controller._end_sign` - the same path a thumb uses
  (`mobile_controls._update_shot_drag` -> `aim_direction` -> `aim_controller.nudge`). The release
  goes back to the pad centre, so it is an aimed hold, not a flick. Checked in the notes: plain
  run targets x = 0.0 every shot, aimed run x = +0.78, -0.80, -0.45, -0.82, -1.2.
- **Outcome summary**: `PROBE outcome:` lines and `PerfMonitor.note("probe_outcome", {...})`:
  game_seconds, human_serves, human_hits, human_misses, human_errors, human_faults, points_won,
  points_lost, points, mean_shots, endings, aim_focus_engagements, aim_focus_real_s
  (frames in aim slow motion / 60), aim_focus_mac_wall_s, frames. The timing table is kept.
- **pause_controller.gd**: the dead title `_hint` / `_toggle_controls` branch is deleted.

## Files

- `scripts/ui/settings.gd`, `scripts/ui/settings_panel.gd`, `scripts/runtime_policy.gd`,
  `scripts/ui/pause_controller.gd`
- `tools/_human_perf_probe.gd`, `tools/human_seat_bench.sh`, `tools/settings_keys_test.gd` (+ `.uid`)
- `docs/BENCH_LOG.md` (three entries with verdicts), this note

## Checks (command and result)

- Smoke `godot --headless --path . --quit-after 600`: only "ERROR: 2 resources still in use at exit".
- `tools/settings_keys_test.gd -- --mobile-runtime`: 67 checks, 0 failed, exit 0 (includes the child
  run `--pin-settings --set=gameplay.aim_speed=1 --set=gameplay.match_format=9`: reads 1 and 0,
  unpinned key reads its default, a set_value during the run does not win and writes nothing;
  settings.cfg mtime unchanged; both rows inside viewport and scroller at 720x1280 and 375x667,
  option buttons 96 units = 96 pt / 50 pt, text >= 14 pt, row order).
- All 21 `tools/*_tests.gd` / `*_test.gd`: exit 0 except `human_shot_choice_tests` (the known
  1 FAIL "tap/hold boundary at 0.18 s of a 0.45 s charge"). `autopose_handles_tests` prints its
  known error (twice, same line, `studio_viewport.gd:646`, file untouched). rule_tests, fault_tests,
  flight_tests, pause_menu_test (149 PASS) all pass. beta_report_test's "SCRIPT ERROR" hit is a
  PASS line's text, not an error.
- `tools/human_seat_bench.sh s2probe_plain 60`: 0 script errors. Outcome: 60 game s, human
  serves 1, hits 3, misses 0, errors 0, faults 0; team 0 won 0 lost 3 of 3, mean 6.00 shots,
  endings UNCOVERED 2 / WINNER 1; aim focus engaged 3 times, 1.10 s. Seat cost 21.6 ms/s of rally.
- `AIM=1 SETS=gameplay.aim_speed=0 tools/human_seat_bench.sh s2probe_aim 60`: 0 script errors.
  Serves 1, hits 3, misses 2, errors 0, faults 0; won 0 lost 4 of 4, mean 3.75 shots, endings
  UNCOVERED 3 / WINNER 1; aim focus engaged 3 times, 1.33 s real time (80 frames). Seat 11.6 ms/s.
- `OBJ=... AIM=1 tools/human_seat_bench.sh s2probe_logcheck 20`: one log entry written with the
  outcome lines; verdict filled.
- Switch-off `OBJ="settings read path unchanged for default runs" tools/bench.sh s2settings_off 60`
  + `pose_diff` vs `bench_swarm_base`: IDENTICAL within 1.00 mm; points 3 / serves 4 / rally 7.0 s.
  Budget: scoped tick 2.67 ms (budget 3, OK; base 2.66), worst tick mean 8.0 / p90 8.3 ms (over 6,
  as the base 8.0 / 8.4). Also the match-load compile check.
- Switch-on `SETS=gameplay.aim_speed=1,gameplay.match_format=2 tools/bench.sh s2settings_on 60`:
  IDENTICAL, nothing moved (no reader in this tree). Scoped tick 2.68 ms, worst tick 8.7 / 10.7.
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`): no errors; one physics
  interpolation warning on the title's menu-ball camera ("possibly benign", not from this package).
- proc.* cost: no new screen with its own proc scope (the settings panel records none).

## Not checked

- On a phone: the 14 pt floor relies on `DisplayServer.screen_get_scale()` returning the iPhone's
  3x / 2x on iOS; checked only headless (scale 1, window sized in points).
- The settings panel opened by hand in the windowed run (the headless test covers layout).
- What Real speed / Short window / short formats do in play: their readers are other packages.
- Probe numbers are one seed and not exactly repeatable: the aim focus window runs on wall time
  (`Time.get_ticks_usec`), so slow motion and so the rally depend on the Mac's speed (two plain
  runs gave mean 4.67 and 6.00 shots).

## Decisions

- `--pin-settings` pins the gameplay section and perf switches only (as the brief); video / audio
  still read the saved file - they do not change play, and pinning them would change render
  settings of a tool run for no gain.
- Saving is also a no-op under `--autoplay` (the brief asked for it): a bench can never write
  settings.cfg; no test relied on bench saves.
- Pinned values of the two new keys are sanitized too (`--set=gameplay.match_format=9` reads 0);
  other pinned keys are still returned raw, so existing benches are untouched.
- Human miss = point lost by a double bounce on an opponent shot that team 0's coordinator (the AI
  partner's last decision) gave to the human seat; lost on the human's own net / out ball is
  counted apart as `human_errors`; human fault = RULE_FAULT whose last contact was the human.
  Reason: point_ending names the last hitter, not who should have played the ball; the
  coordinator owner is the game's own answer to that. Balls nobody could legally reach
  ("no legal reachable offer") are winners, not misses.
- Contacts are counted by steps of `point_ending.shots`, not flight ids: a flight id also changes
  on each bounce (the old "human-side hits" line counts flights and is kept for comparison).
- Real seconds in aim slow motion = rendered frames while active / 60 (what a 60 fps phone shows);
  the Mac wall time is printed beside it.
- Settings panel text floor applied to the whole panel, not only the new rows: the rule is per
  screen and one panel with mixed 13 / 14 pt rows would look broken.

## Plan corrections

- The brief says the probe "never aims, so the rally focus never engages". The code proves
  otherwise: a held HIT with a reachable contact plants the aim by itself
  (`aim_controller.update`, the neutral-direction settle and the urgent plant, lines 74-82), and the
  plain probe engaged aim focus 3 times (1.10 s) in 60 s. `--hp-aim` still matters: it moves the
  target off centre (x 0.0 -> up to +-1.2 m), the way a player aims.
- Settings text was under the 14 pt rule on a 375 pt phone across the whole panel (13 pt labels,
  10.4 pt notes); fixed here in `_fit_panel` (see Built).

## Hand-off

- On a phone (any iPhone build of this branch): open Settings > Gameplay, check the two new rows
  and that the text reads at least as large as the HUD body text; scroll the Gameplay tab to the
  end to see that the larger text still fits. Report the iPhone model if anything wraps badly.

## Outside my files

- `docs/BENCH_LOG.md`: three entries (s2settings_off, s2settings_on, s2probe_logcheck) with
  verdicts, as every bench requires.
- `--import` (to make `tools/settings_keys_test.gd.uid`) also created about 35 `.uid` files for
  other scripts and shaders that had none; they are left untracked and uncommitted.

## Review fixes

- Blocking (real): `_load_perf_toggles` still checked only `RuntimePolicy.autoplay`, so a
  `--pin-settings` run (every `human_seat_bench.sh` run) copied this Mac's saved `perf.*`
  switches into PerfToggles and ignored `--set=perf.x=` pins. Fixed: it now checks `_pinned()`
  (autoplay or pin_settings), so the Built / Decisions lines about perf switches are now true.
  Default runs (neither flag) still read the saved switches; `--autoplay` runs are unchanged.
- New child-run checks in `tools/settings_keys_test.gd`: under `--pin-settings` a saved
  `perf.crowd_offscreen_skip=false` (in-memory config only, never saved) is not applied, and
  `--set=perf.env_bake_cache=false` is. With the old line put back temporarily, both checks FAIL
  (child exit 1); with the fix 67 checks, 0 failed.
- Rerun after the fix: smoke = baseline line only; all `tools/*_tests.gd` and `*_test.gd` exit 0
  except the known `human_shot_choice_tests` 1 FAIL; `autopose_handles_tests` its known error
  line; rule, fault, flight and pause_menu tests pass.
- Switch-off bench `tools/bench.sh s2settings_fix_off 60` (OBJ set, serial, lock): pose_diff vs
  `bench_swarm_base` IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s.
  Budget: scoped tick 2.67 ms (budget 3, OK); worst tick mean 7.4 / p90 8.5 ms (over 6 ms, as the
  base). Verdict filled in `docs/BENCH_LOG.md`. No switch-on bench: no gameplay code touched.
- Probe reruns (now with perf switches at defaults/pins): `s2probe_fix_plain 60`: 0 script errors;
  serves 1, hits 3, misses 0, faults 0; won 0 lost 3, mean 4.67 shots; aim focus engaged 3 times,
  1.10 s. `AIM=1 SETS=gameplay.aim_speed=0 s2probe_fix_aim 60`: 0 script errors; serves 1, hits 3,
  misses 1, faults 0; won 1 lost 3, mean 3.50 shots; aim focus engaged 4 times, 1.17 s.
- Windowed check not rerun: the change only touches the pinned branch, which a normal window run
  never takes.
