# s4-trials-locks

Stage 4: trials, practise and watch for one shot (Screens row 9), the `gameplay.shot_locks` switch that
withholds locked shots from your own play, and rewards after private games. Branch `swarm/s4-trials-locks`.

## Built

- `scripts/shot_motion_context.gd` `commit()`: after the style pick, only when the raw carries the keys
  (AI raws never do; checked byte-for-byte against an empty list in the tests): raw `force_style` that
  `ShotStyle.exists` -> style = it; else a picked style inside raw `withheld_styles` -> `context.withheld_style`
  = that key and `style = ""` (the contact pose's own keys, no style spin: the plain parent shot).
- `scripts/human_contact_controller.gd`: new `lock_options(game)`, merged into both raw captures
  (`_capture_motion_context` and the `phase < 0` capture in `_fit_planned_contact_grip`). `force_style` while a
  `ShotTrial` node forces one; `withheld_styles = ShotBook.withheld_now()` only when
  `Settings.get_value("gameplay.shot_locks", false)` and not `game._is_practice()`. Switch off and no trial = `{}`.
- `scripts/game.gd`: both human launch sites call `_note_withheld_style`: `launch.profile.withheld_style` set only
  when the context has one (ShotTracker then counts that chance toward the shot's unlock) plus a
  `PerfMonitor.note("shot_withheld", {style})` (only fires with the switch on). Tree meta `shot_trial`
  `{key, mode, speed}` read once in `_setup_game` (removed; keeps the match singles and stops the controls lesson);
  in `_ready` a `ShotTrial` node is added (name "ShotTrial") instead of any picker.
- `scripts/progress/shot_trial.gd` (new, Node, signal-driven, no `_process`): own CanvasLayer coach card
  (layer 55, left column under the score pill, like the controls lesson; WORDS const; UiTheme) with heading
  (`TRIAL · ROLL DINK`), counter (`Land 5 ROLL DINKS: 2 of 5`), hint and a LEAVE button. Waits for the match entry
  gate's `completed`, then `practice_launcher.start_drill(entry.trial, mode == "watch")`. `forced_style()` = the key
  when it is a STYLES key. Counts with its own ShotTracker (`shot_done`, timing from `human_timing_read`; attempts
  settle the shot in the air through the new `practice_launcher.attempt_finished`). Trial: on the fifth landed,
  `ProgressService.record_event({"kind": "trial_passed", "shot": key})` once; big rewards via `RewardPopup.queue` on
  the card layer (the drill is held with `PauseController.hold_overlay` while it shows), small via `RewardToast`.
  Practise: same drill and counter, nothing recorded. Watch: exchange demo plays your seat;
  speed 0.25 = `TimeScale.request_slowmo("shot_demo", 0.25)`, released on `NOTIFICATION_PAUSED`, asked again on
  `NOTIFICATION_UNPAUSED`, released on leave and `_exit_tree`. Leaving (LEAVE, the pause menu's Main menu, or the
  drill being stopped) goes to the title; `_exit_tree` sets tree meta `return_to_shot` = key.
- `scripts/practice_launcher.gd`: signal `attempt_finished(winner, reason)`; and a fix: a drill feed requested
  outside a physics tick (button, loop timer in `_process`, the referee's deferred replay) waits for the next tick
  (`_repeat_pending`). See Plan corrections: without it every exchange drill stalled.
- `scripts/ui/practice_panel.gd`: MATCH COMPLETE of a private game shows `ProgressService.last_outcome.rewards`
  when `last_frame` equals this panel's `match_finished` frame: big ones as pop-ups on the panel, then small ones as
  toasts (layer 111, above the panel; pausable). Rematch panel unchanged. `open_practice()` does nothing while a
  `ShotTrial` exists (no picker during a trial).
- Tests: `tools/shot_locks_tests.gd` (72 checks), `tools/shot_trial_test.gd` (77 checks).

## Files

- scripts/shot_motion_context.gd, scripts/human_contact_controller.gd, scripts/game.gd, scripts/practice_launcher.gd,
  scripts/ui/practice_panel.gd
- scripts/progress/shot_trial.gd (+ .uid)
- tools/shot_locks_tests.gd (+ .uid), tools/shot_trial_test.gd (+ .uid)
- docs/BENCH_LOG.md, docs/swarm/packages/s4-trials-locks.md

## Checks (command and result)

All from the worktree, `G` = the toolchain Godot.

- Smoke `"$G" --headless --path . --quit-after 600 | grep -iE "script error|parse error|error:"`: only the baseline line.
- `"$G" --headless --path . -s tools/shot_locks_tests.gd -- --pin-settings`: 72 checks, 0 failed. Picked-and-locked
  styles found on real contact poses: LIFT_DINK, COUNTER, DINK_VOLLEY (withheld -> style "", only `style` changes plus
  `withheld_style`); force_style wins; unknown force_style ignored; basics never withheld; switch off adds nothing.
- `"$G" --headless --path . --fixed-fps 60 -s tools/shot_trial_test.gd -- --mobile-runtime`: 77 checks, 0 failed (coach
  card inside viewport and safe area at 720x1280 and 375x667, LEAVE 65.6 x 45.8 pt, text 14.1-14.6 pt, clear of stick,
  HIT pad, board, toolbar; forced style in your motion context; count 0 -> 5; one trial_passed recorded, profile shows
  ROLL_DINK unlocked by trial; NEW SHOT pop-up; LEAVE -> title with return_to_shot; watch 0.25: demo stroke plays
  ROLL_DINK, pause -> 1.0 and source released, resume -> 0.25, Main menu -> released + return_to_shot; private MATCH
  COMPLETE: no toast for another game's frame, "First win" toast for this one's).
- Every `tools/*test*.gd` (48) serially with its header flags: all exit 0 / 0 FAIL except the baseline
  `human_shot_choice_tests` (1 FAIL, "tap/hold boundary at 0.18 s of a 0.45 s charge"); `autopose_handles_tests` prints
  its baseline script error and passes; `beta_report_test`'s "SCRIPT ERROR" text is a PASS label. Includes rule_tests 22,
  fault_tests 62 (1 known gap), flight_tests 22, shot_style_tests 2834, pause_menu_test 153, wall_drill_test,
  controls_lesson_test 137.
- Bench switch off: `OBJ="shot locks off: all-AI play identical" WHY="first seed" with_lock.sh tools/bench.sh s4locks_off 60`,
  then `pose_diff.py .../pickleball-godot-swarm/logs/bench_swarm_base2.pose.jsonl.gz logs/bench_s4locks_off.pose.jsonl.gz`:
  IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s. Also the match-load compile check.
  Budget: scoped tick 2.67 ms (budget 3, OK); worst tick mean 7.4 / p90 8.4 ms (over 6 ms, as on the base: not raised).
- Bench switch on (human seat, back to back, lock): `SETS=gameplay.shot_locks=false tools/human_seat_bench.sh s4locks_hs_off 180`
  and `...=true ... s4locks_hs_on 180`. Off: hits 5, misses 1, faults 0, 3.88 shots/rally, 0-8, 0 withheld. On: hits 20,
  misses 1, faults 0, 8.63 shots/rally, 0-8; 19 of 20 strokes lost their style: DEEP_RETURN 18, BLOCK 1. Human seat
  17.4 -> 25.9 ms/s of rally (longer rallies, 4x hits). Verdicts in docs/BENCH_LOG.md.
- Windowed check (lock, `tools/run_mac.sh`, 25 s, `tools/game_errors.sh`): one line, the title's existing camera
  physics-interpolation warning.
- Perf: the coach card and the panel additions have no `_process`, so no new proc.* label; `proc.practice_panel` unchanged.

## Not checked

- On a phone: the real safe area, the feel at 1/4 speed, a person actually landing five ROLL DINKS.
- The title side: setting `shot_trial` and reading `return_to_shot` is s4-home-wiring; the test sets the meta itself.
- A trial passed from a profile that already has the shot (no reward expected; `ShotBook.apply` keeps it unlocked).
- Every trial shot's drill producing its contact in practice: only ROLL_DINK (DINK) was played end to end. With
  `force_style` the stroke always plays the trial's style, so any drill whose feed you can return produces it;
  HANDS / DRIVE / RETURN trials were not run.
- Whether locks-on makes the human weaker or stronger in feel: one seed's rally diverged (see bench).

## Decisions

- `mode` falls back to "practise" for a basic shot asked as "trial" and for "watch" on a shot without a demo. Reason: the book only offers those; a bad meta must still give a working screen.
- A shot without a drill shows "This shot has no drill yet. It opens in your matches." and only LEAVE. Reason: nothing to start.
- Trial DINK runs the drill's own default (live dinking with attacks); watch runs the cooperative demo. Reason: same as the practice picker's buttons.
- After a pass the drill keeps running as practise and the card says "Trial passed". Reason: no dead end; LEAVE is one tap.
- The reward pop-up holds the drill (overlay pause) while it shows. Reason: a full-screen pop-up over a live ball would cost a point-less miss and confuse.
- A volley drill's "MISSED VOLLEY" on a ball you hit that bounced in the other court counts as landed. Reason: the drill calls every bounce a miss, but that one was the other side's.
- `return_to_shot` is set in `_exit_tree`. Reason: one place covers LEAVE, the pause menu's Main menu and the drill being stopped.
- The withheld note goes to perf.jsonl (`shot_withheld`). Reason: the bench needs "how many strokes lost a style and which"; it only fires with the switch on.
- Private-game toasts use layer 111 and PAUSABLE. Reason: the toast's own layer (98) sits under the MATCH COMPLETE panel (110), and the panel runs ALWAYS.

## Plan corrections

- Exchange drills (Practice picker: crosscourt dinking, fast hands, every demo) stalled on this tree: a feed set outside
  a physics tick is rejected by the contact referee ("ordered native interval identity changed") and replayed forever
  (the replay itself runs deferred, outside a tick). Seen headless: 0 human hits in 6000 frames, a warning flood. Fixed
  in `practice_launcher.repeat_drill` (feeds wait for the next physics tick, as the Pose Studio test feed already did);
  this changes practice drills only (the bench and matches never feed). The plan's trial / watch items depend on it.
- The brief's base reference `logs/bench_swarm_base.pose.jsonl` does not exist on the integration tree; the reference
  there is `bench_swarm_base2.pose.jsonl.gz` (used).
- "Rule 10: never stronger" is true of the stroke (plain pose, no style spin) but one human-seat seed showed the rally
  going longer with locks on (5 -> 20 hits): outcome strength is not measured, only that the withheld stroke is plainer.

## Hand-off

- Phone: start a trial from the Shot book once s4-home-wiring is merged; check the coach card under the notch and the 1/4x watch feel.
- Phone: play a few practice drills (dinking, fast hands, a demo): they now feed inside the physics tick; confirm they loop on the device.

## Outside my files

- `scripts/ui/pause_menu.gd` (review fix 2): "Practice drills" is not built while a ShotTrial node exists (`_shot_trial_active()`).
  The pause menu is rebuilt on every open, so the check holds for the whole trial. One line plus a helper.
- None else. (The `--import` runs created untracked `.uid` files for other scripts; not mine, not staged.)

## Review fixes

1. Blocking, real: MATCH COMPLETE replayed a private game's rewards each time it was shown again (pause/resume, focus
   pause, the drills picker and Back / Return to match), stacking RewardPopups. `practice_panel.gd` now keeps
   `_rewards_shown_for` (the finish frame whose rewards were queued) and `_show_match_rewards()` returns at once for
   it; `reward_shows` counts real queues. A rematch has a new finish frame, so its own rewards still show.
   Test (`tools/shot_trial_test.gd` steps 15-19): rewards queued once, pause at MATCH COMPLETE hides it, resume shows
   it again with `reward_shows == 1` and no extra toast / pop-up nodes, the picker round trip keeps 1. With the guard
   removed the test fails (2 then 3 shows), so it catches the bug.
2. Should-fix, real: the pause menu's "Practice drills" did nothing during a ShotTrial (open_practice returns). The
   button is now left out while a ShotTrial exists (leave the trial from its coach card or Main menu; Restart drill
   still repeats the trial's drill). Test: step 9 (watch trial paused) has no "Practice drills"; step 16 (a match
   without a trial) still has it.
3. Found on the rerun: `tools/shot_locks_tests.gd` printed a SCRIPT ERROR (passing) from
   `Settings.clear_session_override` in `_initialize` (it emits `get_value`, and the config is not loaded before the
   autoload's `_ready`). The test now drops its override directly; 72 checks, no error.

Checks rerun: smoke (baseline line only); shot_trial_test 86 checks 0 failed; shot_locks_tests 72/0; rule_tests 22/0;
fault_tests 62/0 (1 known gap); flight_tests 22/0; shot_style_tests 2834/0; human_shot_choice_tests 1 failure (the
baseline tap/hold boundary); pause_menu_test 153/0; controls_lesson_test 137/0; wall_drill_test exit 0. Bench
`s4locks_rf_off` (seed 1, 60 s, serial, team lock): IDENTICAL vs `bench_swarm_base2`, scoped tick 2.66 ms (budget 3, OK),
worst tick mean 8.0 / p90 8.3 ms (over 6 as on the base). No gameplay file changed, so no human-seat rerun.
Not run: the windowed Mac check (UI-only fix; the package's earlier run stands).
