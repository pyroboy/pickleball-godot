# Package s1-foundation (Stage 1, wave 1)

Branch `swarm/s1-foundation`. Stage 1 items 1 (beta flag) and 3 (founder record and play log, the
data side), plus the shared interfaces the wave-2 packages build on. No screens.

## Built

- `RuntimePolicy.beta_build`: true with the `beta` export feature or the `--beta` user arg.
- `scripts/build_info.gd`: `VERSION "0.3.28"`, `BUILD 31`, `label()` -> "0.3.28 (31)".
- `scripts/player_profile.gd`: the static API from the brief, names exact: `FORMAT_VERSION`, `root`,
  `profile_path()`, `play_log_path()`, `start_session()`, `get_value()`, `set_value()`,
  `HEARD_FROM`, `heard_from_answered()`, `record_heard_from()`, `append_play()`, `read_play_log()`,
  `last_match_end_msec`, `first_serve_logged`. profile.cfg holds `[meta] format`, `[founder]
  first_played, first_build` (written once) and `[profile]` keys. Every log line gets `v`, `date`,
  `unix`, `build`. No writes under `--autoplay`.
- `scripts/play_log_recorder.gd`: one entry per match (mode, result, score, minutes, ended,
  first_serve_s, between_s), signal-driven, no `_process`. Backgrounded entry once; readers keep
  the last entry per `match_id`.
- `scripts/game.gd` (additive): signals `match_finished(winner_team, score)` (once per false->true
  change of `match_over`, singles and doubles) and `human_shot_chosen(info)` (rally shots, and serve
  releases with `serve: true`); `controls_lesson_active` and the `controls_lesson` tree meta, which
  adds `ControlsLesson`; the `PlayLog` child when not autoplay.
- `scripts/ui/settings.gd`: default `gameplay.serve_kitchen_line_short = false`.
- Stubs: `scripts/ui/controls_lesson.gd` (`setup(game)`), `scripts/ui/beta_report.gd` (SettingsPanel
  close contract, `build_report()` returns `{"ok": false, "error": "not built"}`).
- `tools/player_profile_tests.gd`: 29 checks.

## Files

scripts/runtime_policy.gd, scripts/build_info.gd, scripts/player_profile.gd,
scripts/play_log_recorder.gd, scripts/game.gd, scripts/ui/settings.gd, scripts/ui/controls_lesson.gd,
scripts/ui/beta_report.gd, tools/player_profile_tests.gd, docs/BENCH_LOG.md (bench entries),
docs/swarm/packages/s1-foundation.md.

## Checks

| Command | Result |
|---|---|
| Smoke (`--headless --quit-after 600`) | only the baseline line "2 resources still in use at exit" |
| `-s tools/player_profile_tests.gd` | 29/29 PASS, exit 0; `user://s1_tests/` removed afterwards |
| `-s tools/rule_tests.gd` | 22 checks, 0 failed |
| `-s tools/fault_tests.gd` | 41 checks, 0 failed (1 known gap, baseline) |
| `-s tools/flight_tests.gd` | 22 checks, 0 failed |
| `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime` | exit 0, 149 PASS, no FAIL; it loads the match and wrote no profile.cfg / play_log.jsonl in the real user dir |
| `tools/bench.sh s1_foundation_off 60` (lock) | first try stopped on my parse error (logged); second run 0 script errors, the match loaded |
| `pose_diff.py bench_swarm_base.pose.jsonl.gz bench_s1_foundation_off.pose.jsonl.gz` | IDENTICAL within 1.00 mm |
| Budget (perf_report on that run) | scoped tick 2.69 ms (base 2.66, budget 3 OK); worst tick mean 7.7 / p90 8.5 ms (base 8.0 / 8.4; over 6 ms as before). A headless test overlapped part of the run, so the timing means "no worse", not an exact number |
| Scratch check on the real match scene (`scenes/game.tscn`, root pointed at `user://s1_tests/hook/`; script not committed) | singles 11-0 through `_on_point_scored`: `match_finished` once, no second emit after the end; recorder wrote `finished / win / singles`; rematch, then free: a `quit` entry with `between_s`; with the meta: `ControlsLesson` added, meta removed, mode `lesson`. All PASS |
| Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`) | one warning: "[Physics interpolation] MultiMesh interpolation is being triggered from outside physics process" (title backdrop). No script errors |

No `proc.*` cost: no screen in this package.

## Not checked

- One singles match played to the end by hand on the Mac, with its line in the real
  `play_log.jsonl`. Not done: there was no way to play 11 points by hand in this run. The same path
  was checked headless on the real match scene (row above). Moved to the hand-off.
- Doubles `match_finished` in a real match: a headless doubles point needs an active rally in
  `doubles_match_state`, and the 60 s bench ends before any match does. The code path is the same
  helper (`_note_match_over`) called right after `settle_rally` is accepted.
- `NOTIFICATION_APPLICATION_PAUSED` on a phone (tested by sending the notification by hand).
- A serve release on a phone emitting `human_shot_chosen` with `serve: true` (no headless human serve).

## Decisions

- The `--beta` user arg also turns on `beta_build`: custom features exist only in an export, so headless tests and Mac runs need another way in.
- `PlayerProfile.start_session()` is called by the recorder when a match scene loads (idempotent), so the founder record exists even before the menu package calls it from the title.
- No writes to the real `user://` files from a tool script (`godot -s`, main loop with a script): tests that load the match (pause_menu_test) would otherwise write the developer's own play log. A test that wants writes sets `root`.
- `match_finished` uses a "seen" flag reset at the start of each accepted point, so it fires once per false->true change even when practice restores a snapshot.
- `minutes` counts wall time from the match's first serve, pauses included: it answers "how long did the match take", and the bench never writes it.
- The match mode is read at its first serve; a drill opened mid-match does not change the entry's mode.
- The serve emit sits in `_on_player_swing_release` (WAITING branch) and fires only when a charged human serve was released; `hold_s` is the serve charge time, `target` the aim target.
- Quit and backgrounded entries carry result `none` and the score at that moment.
- `record_heard_from` turns an unknown answer into `other` (the file only ever holds the listed answers).
- `read_play_log` parses with a `JSON` instance: a bad line is skipped without an engine error line.

## Plan corrections

- Stage 1 item 1 says `OS.has_feature("beta")` alone; the code also needs `--beta` for Mac and headless runs (above).
- Stage 1 item 3: the play log is written only when a match scene loads (the recorder is a child of the match); a session opened and closed on the menu writes nothing until the menu package calls `PlayerProfile.start_session()` from `title_screen.gd`.

## Review fixes

Both findings were real; both fixed.

1. Practice entry swallowed the following match (`play_log_recorder.gd`). Practice never emits
   `match_finished`, so an entry opened by a drill serve stayed open and the real match ran inside it.
   Fix: `practice_launcher.gd` gets `signal practice_stopped` (emitted at the end of `stop_practice`,
   used by Return to match and the pause-menu Reset); the recorder closes an open practice entry
   there (`ended "finished"`, result `none`, score `[0, 0]`). Fallback without the signal: a serve
   whose mode is not practice while a practice entry is open closes it and opens a new entry. A drill
   opened mid-match still leaves the open match entry alone (its drill serves are ignored).
2. Pause-menu Reset merged two matches (`play_log_recorder.gd`). Fix: `game.gd` gets
   `signal match_reset(score_before: Array)`, emitted at the START of `_reset_match` (so the score
   being thrown away comes with it; emitting after the reset gave 0-0, caught by the scratch check
   below). The recorder writes a `quit` entry with that score and closes; the next serve opens a new
   match. A rematch after a finished match emits it too, with nothing open, so nothing is written.

Checks after the fixes:

| Command | Result |
|---|---|
| Smoke | only the baseline line |
| `-s tools/player_profile_tests.gd` | 36/36 PASS (7 new: practice closes on stop, match after practice is its own singles win, fallback without the signal, drill mid-match writes nothing, reset writes quit with the old score, match after reset is its own entry, rematch after finish writes nothing) |
| rule / fault / flight tests | 22 / 41 (1 known gap) / 22 checks, 0 failed |
| pause_menu_test (`--mobile-runtime`) | exit 0, 149 PASS, no FAIL |
| Scratch check on `scenes/game.tscn` (root `user://s1_tests/review/`, removed; script not committed) | real `start_drill` + `stop_practice` closes the practice entry; real `request_match_reset` at 4-2 writes `quit` with score [4, 2]; the next match finished through `_on_point_scored` is its own entry; `request_rematch` writes nothing. All PASS |
| `tools/bench.sh s1_foundation_review_off 60` (lock) + pose_diff vs swarm_base | IDENTICAL within 1.00 mm; scoped tick 2.67 ms (budget 3, OK); worst tick mean 7.8 / p90 8.3 ms (base 8.0 / 8.4) |

Decisions (review fixes):
- A practice entry that ends because practice stopped is `ended "finished"` (the player left the drill normally); `quit` stays for leaving the scene.
- Practice entries log score `[0, 0]`: drills keep no score, and the game score at stop time is the restored match score.
- Closing a practice entry sets `last_match_end_msec`, so the next match's `between_s` counts from the drill's end.
- The practice hook is a one-line signal in `practice_launcher.gd` (no Stage 1 owner): `practice_panel.gd` calls `stop_practice` directly, so game.gd alone cannot see it.

## Hand-off

- Play one singles match to 11 on the Mac (`tools/run_mac.sh`, Singles), then check its last line in
  `~/Library/Application Support/Godot/app_userdata/Pickleball Game/play_log.jsonl`: `"event":"match"`,
  `"mode":"singles"`, `"ended":"finished"`. Only a person can play the match.
- On the phone (after a TestFlight or devicectl build): start a match, send the app to the background,
  come back and finish; the pulled `Documents/play_log.jsonl` should hold a `backgrounded` and a
  `finished` entry with one `match_id`.

## Outside my files

- `docs/BENCH_LOG.md`: two entries appended by `tools/bench.sh` (the stopped run and the kept run), verdicts filled in; one more for the review-fix run.
- `scripts/practice_launcher.gd`: `signal practice_stopped`, emitted at the end of `stop_practice` (review fix 1).
