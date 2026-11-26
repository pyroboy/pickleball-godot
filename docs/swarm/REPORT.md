# Swarm report

Run started 2026-11-27. Scope: Stages 1 to 5 of `docs/GAME_INTERFACE_UPDATE.md`.
Branches: `swarm/base` (copy of the main checkout's working tree), `swarm/integration` (the result).

## Baseline (on `swarm/base`, before any package)

- Headless smoke check: one line, `ERROR: 2 resources still in use at exit` (present before the swarm).
- Tool tests: all pass except
  - `tools/human_shot_choice_tests.gd`: 9 checks, 1 failed ("tap/hold boundary at 0.18 s of a 0.45 s charge"). Present before the swarm.
  - `tools/autopose_handles_tests.gd`: passes (54 checks) but prints one script error (`Invalid access of index '3' on ... PackedByteArray`). Present before the swarm.
  - `tools/fault_tests.gd`: 41 checks, 0 failed, 1 known gap (the kitchen-line serve).
- Bench `swarm_base` (seed 1, 60 s, Easy): 3 points, 0 script errors. A second run of the same seed is `IDENTICAL`, so `IDENTICAL` against it proves "plays as today".

## Stage 1

Verified on `swarm/integration` at the merge of all seven packages (`s1-foundation`, `s1-guide-text`,
`s1-kitchen-line-serve`, `s1-photo-clean-view`, `s1-title-beta1`, `s1-controls-lesson`,
`s1-beta-report`); every package branch is fully merged. Package notes: `docs/swarm/packages/s1-*.md`.

### What was built, by plan item

1. Beta flag: `RuntimePolicy.beta_build` (`beta` export feature, or `--beta` user arg); `scripts/build_info.gd`
   (`0.3.28 (31)`); export preset "iPhone Beta" with `custom_features="beta"` and Files-app sharing; preset
   "iPhone" unchanged. Test: `tools/player_profile_tests.gd`, `tools/title_screen_test.gd -- --beta`.
2. Layout rows: `scripts/ui/title_screen.gd` rebuilt as rows (art, BETA pill, founder note, PLAY DOUBLES with
   two sub-lines, Singles | Practice, Controls lesson | Settings, Send report beta only, Pose Studio only off
   beta on mobile, status, progress, version line), all words in one `WORDS` block, loading flow kept.
   Test: `tools/title_screen_test.gd` (284 checks, 720x1280 and 375x667).
3. Founder record and play log: `scripts/player_profile.gd` (`user://profile.cfg`, `user://play_log.jsonl`,
   format version on both), `scripts/play_log_recorder.gd` (one entry per match: mode, result, score, minutes,
   ended, first_serve_s, between_s, build), new `game.gd` signals `match_finished`, `match_reset`,
   `human_shot_chosen`; first-launch question `scripts/ui/first_launch.gd` (five answers + Skip, logged).
   Tests: `tools/player_profile_tests.gd` (36), `tools/title_screen_test.gd`.
4. Send report: `scripts/ui/beta_report.gd` (one zip in `user://reports/` with perf logs, errors.txt,
   3 newest rallies, device.txt, play log, profile; consent line; Files app instructions), file logging on
   in `project.godot`. Test: `tools/beta_report_test.gd` (70).
5. Controls: guide text in `scripts/ui/hud.gd` matches the live tap / hold / swipe / serve-wheel controls,
   words in one `GUIDE` block (test `tools/hud_guide_test.gd`, 81). Lesson `scripts/ui/controls_lesson.gd`:
   five steps (move, serve, tap, hold, aim) taught by doing in a normal singles match, Skip, done card,
   logged; reached from the title's Controls lesson button and the first-launch offer
   (test `tools/controls_lesson_test.gd`, 137).
6. Before outside testers: photo mode clean view checked (works with gaps; `tools/photo_clean_view_test.gd`,
   51, plus two layout fixes in `scripts/ui/photo_mode.gd`); kitchen-line serve rule built behind
   `gameplay.serve_kitchen_line_short` (off; `tools/fault_tests.gd` 62 checks). Watching players, the minimum
   iPhone, the PUPR trademark search and TestFlight's outside-tester needs are in the hand-off.
7. Verify: see the checks below; the phone build and Files app check are in the hand-off.

### Checks (stage verifier, on the merged tree)

| Check | Result |
|---|---|
| Smoke `--headless --quit-after 600` | baseline only: `ERROR: 2 resources still in use at exit` |
| Smoke with `-- --mobile-runtime --beta` | baseline only |
| `tools/*_tests.gd` (13) | all exit 0 except `human_shot_choice_tests` (exit 1, the one baseline FAIL "tap/hold boundary at 0.18 s of a 0.45 s charge"). `autopose_handles_tests` passes and prints its baseline `studio_viewport.gd:646` script error (twice in this run, the same error; Pose Studio code the stage does not touch). `fault_tests` 62 checks, 0 failed, 1 known gap (switch-off kitchen line, intended) |
| `tools/*_test.gd` with `--fixed-fps 60 -- --mobile-runtime` | beta_report 70/0, controls_lesson 137/0, hud_guide 81/0, pause_menu 149/0, photo_clean_view 51/0, title_screen 284/0, wall_drill exit 0 |
| `title_screen_test` and `beta_report_test` with `-- --mobile-runtime --beta` | both exit 0, 0 failed |
| Windowed run (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`) | no errors; one known benign warning (title menu ball camera interpolated outside physics) |
| `proc.title_screen` (`perf_report.py` on that run) | 0.00 ms avg, worst 0.0 ms; title at 91 fps median |
| Defaults bench `s1_final` (seed 1, 60 s, Easy) + `pose_diff` vs `swarm_base` | IDENTICAL within 1.00 mm; points 3, serves 4, rally 7.0 s, 0 script errors. Scoped tick 2.70 ms (budget 3, OK); worst tick 8.1 / p90 8.4 ms (over 6 ms, as on the base). Tests ran beside it, so timing means "no worse". No bisect needed |
| Switch-on bench (package `s1-kitchen-line-serve`, `s1_kline_on`) | IDENTICAL to off: no serve in the bench reaches the line |
| Hard limits across `git diff swarm/base..HEAD` | no network calls (no HTTP / socket / shell_open / URLs); no `print` in game scripts (only in `tools/` test summaries); nothing under BodyPivot; new always-on nodes: `ControlsLesson` uses the default process mode (stops on pause, test proves it), `PlayLog` has no `_process`, the two `PROCESS_MODE_ALWAYS` overlays (`first_launch`, `beta_report`) live on the title and have no `_process`; no purchase code added; writes only under `user://` |

### Not checked

- Anything on a phone: notch and home-bar safe area, Files app folder and sharing, iOS screen recording,
  the beta export built in Xcode (the integration tree lacks `native/bin/libgodot-cpp.ios.xcframework`;
  the main checkout has it).
- A match played to 11 by hand with its line in the real play log (checked headless on `scenes/game.tscn`).
- The lesson's five steps with real touches (the test sends the game's own signals; MOVE is real movement).
- A windowed run with `--beta` in this verifier pass (`tools/run_mac.sh` cannot pass it; `s1-title-beta1` ran it
  by hand; here the beta path ran headless in the smoke and two screen tests).
- Real people answering the first-launch question or using the lesson.

### NOT DONE

- Nothing in Stage 1 is silently missing. Items that only a person can do are in `HANDOFF.md`.
- Small leftover: `scripts/ui/pause_controller.gd` lines 154-157 still look up the title's removed `_hint` /
  `_toggle_controls`; the branch is dead and harmless (`get("_hint")` is null). Left for whoever owns that file.

## Stage 2

Verified on `swarm/integration` at `6dfca9b` plus this verifier's commit, with all seven packages merged
(`s2-real-speed`, `s2-settings-probe`, `s2-match-core`, `s2-open-play-model`, `s2-open-play-screens`,
`s2-checks`, `s2-round-robin`); every package branch is fully merged (0 commits ahead). Package notes:
`docs/swarm/packages/s2-*.md`. No rating is shown and nothing new is saved, as the plan says.

### What was built, by plan item

1. **Real speed.** `gameplay.aim_speed` (0 Casual = today, 1 Real speed, 2 Short window 0.3 s; any other
   value reads 0) in `scripts/ui/settings.gd`, read by `scripts/solo_aim_focus.gd` (mode cached per hold and
   per flight). Settings > Gameplay row "Aim speed" with a note; the whole settings panel now has a 14 pt
   text floor on a 375 pt phone. Tests: `tools/real_speed_tests.gd` (52), `tools/settings_keys_test.gd` (67).
   Scripted human-seat run: `tools/human_seat_bench.sh` (`--pin-settings`, `AIM=1` aims through the HIT pad,
   outcome summary) and `tools/real_speed_report.py`: Casual 5 hits, Real speed 8 (160 %), Short window 9;
   0 script errors (package s2-checks). Testers are in the hand-off.
2. **The short game.** `gameplay.match_format` (0 To 11 = today, 1 Side-out to 7, 2 Rally scoring to 7),
   `scripts/match_format.gd`; rally scoring in the doubles ledger (`scripts/doubles_match_state.gd`) and in
   singles; end change at 4 for games to 7; score calls, HUD pill, scoreboard and banner say the rally-scoring
   call; the format applies from the next game. The play log entry carries `format` beside `minutes`.
   Tests: `tools/match_format_tests.gd` (83: real matches through the rally scorer for both formats, singles
   and doubles, and the default to 11), `tools/player_profile_tests.gd` (39). Benches: side-out to 7 took
   8.8 game min (7-2), rally scoring to 7 11.2 min (12-10), To 11 was 8-6 after 20 min (one all-AI game each).
3. **The smallest open play court.** Model `scripts/open_play/open_play_court.gd` with six AI regulars in
   `data/open_play/regulars.json` (one AI level, the menu's difficulty; styles give the variety), winners stay
   and split (nobody plays three in a row), drawn scores for games you sit out (test `tools/open_play_tests.gd`,
   33). Screens: court board `scripts/ui/court_board.gd` (who is here with look portraits and an AI tag, the
   rack, on court, last results, your result on top after a game, PLAY docked) and matchup
   `scripts/ui/matchup_card.gd` (your team with the drawn partner, opponents, court and rules, "Tap when ready"
   enabled once loaded), reached from a new "Open play" row on the Beta 1 menu; in the match
   `scripts/open_play/open_play_match.gd` shows the board after each game and starts the next without loading.
   Words in one const block per screen. Test: `tools/open_play_screens_test.gd` (185: the real flow title >
   board > matchup > match > board > next game > Leave court, layout at 720x1280 and 375x667),
   `tools/title_screen_test.gd` (330).
4. **Three checks.**
   - Partner quality (`tools/partner_report.py`, five `--bench-human` runs, one per style, plus one scripted
     seat run): misses pass for every style but the Lob Tactician (one miss against zero, a single event);
     "both went" 6-13 per 100 for every style; "neither went" 2.9 per 100 (scripted seat, upper bound); the
     share mark cannot be judged by either harness (plan correction applied). Needs people.
   - Changing all four players between games without the loading step (`tools/lineup_swap_test.gd`, 69):
     `start_next_game` 8.4 ms mean / 24.6 ms max on the Mac, worst frame after a swap under 9 ms, node count
     flat; in the real flow "Tap when ready" to the next serve 0.18 s. Mac numbers; the phone decides.
   - Regulars' PUPRs from an all-AI round robin (`tools/round_robin.sh`, `tools/round_robin_fit.py`, 6 games,
     25 rallies): the styles do not separate at Easy (null test p 0.26); all six keep a placeholder 3.0 in
     `data/open_play/regular_ratings.json`, never shown. Plan correction applied.

### Checks (stage verifier, on the merged tree)

| Check | Result |
|---|---|
| Smoke `--headless --quit-after 600` | baseline only: `ERROR: 2 resources still in use at exit` |
| Smoke with `-- --mobile-runtime --beta` | baseline only |
| `tools/*_tests.gd` (16), each with its own Run line | all exit 0 except `human_shot_choice_tests` (9 checks, the one baseline FAIL "tap/hold boundary at 0.18 s of a 0.45 s charge"). `autopose_handles_tests` 54/0 with its baseline `studio_viewport.gd:646` script error (two lines). `fault_tests` 62/0, 1 known gap. New: `match_format_tests` 83/83, `open_play_tests` 33/0, `real_speed_tests` 52/52; `player_profile_tests` 39/39 |
| `tools/*_test.gd` (10) with `--fixed-fps 60 -- --mobile-runtime` | all exit 0, 0 failed: beta_report 70, controls_lesson 137, hud_guide 81, pause_menu 151, photo_clean_view 51, title_screen 330, wall_drill exit 0; new: lineup_swap 69/69, open_play_screens 185, settings_keys 67 (beta_report's "SCRIPT ERROR" hit is a PASS label) |
| `title_screen_test`, `beta_report_test` with `-- --mobile-runtime --beta` | both exit 0, 330 and 70 checks, 0 failed |
| New screen tests at 720x1280 and 375x667 (`open_play_screens_test`, `title_screen_test`, `settings_keys_test`) | every action inside the viewport and safe area; targets 54.2 pt (PLAY, Tap when ready) and 45.8 pt (Back / Leave court) at 375 wide; smallest text 14.1 pt; no "PUPR" |
| Windowed run (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`) | no errors; the one known benign warning (title menu ball camera interpolated outside physics). `proc.title_screen` 0.00 ms avg |
| Defaults bench `s2_final` (seed 1, 60 s, Easy, serial, nothing beside it) + `pose_diff` vs `swarm_base` | IDENTICAL within 1.00 mm; points 3, serves 4, rally 7.0 s, 0 script errors. Scoped tick 2.68 ms (budget 3, OK; base 2.66); worst tick mean 7.8 / p90 8.2 ms (over 6 ms, as on the base 8.0 / 8.4). No bisect needed |
| Switch-on benches (packages) | `gameplay.aim_speed=1` (`s2rs_on`): IDENTICAL, the all-AI bench cannot see aim focus; human-seat runs `s2rs_0/1/2` above. `gameplay.match_format=1` (`s2core_so7`) and `=2` (`s2core_r7_long`): games end at 7 win by 2, numbers above; scoped tick 2.69-2.70 ms, no budget rise |
| Hard limits across `git diff swarm/stage-1..HEAD` (scripts, data) | no network calls (no HTTP / socket / shell_open / URLs / OS.execute); no `print` in game scripts (four one-off `push_warning` on open play error paths, not per frame); nothing under BodyPivot (the look change rebuilds the card rig and paddle skin, which live outside it); no new `_process`, `_physics_process` or `PROCESS_MODE_ALWAYS`: board, matchup and OpenPlay are event-driven, the board delay is a pausable SceneTreeTimer; no purchase code; no saving: the court lives for the app session, files only under `res://data` (read) and the existing `user://` settings and play log; tests write only under `user://swarm_test/` and remove it |

### Not checked

- Anything on a phone: the real safe area (headless Mac reports the full screen as safe), touch on the board
  and matchup (and whether a board tap reaches the touch controls under it), the 14 pt settings floor with the
  phone's own screen scale, swap time and frames after it, frame rate at Real speed.
- Open play clicked through in a window (the headless test drives the real flow with a stand-in for the draw
  loop under MatchEntryGate); the human seat serving after "Tap when ready".
- Rally scoring to 7 inside open play (the test runs side-out to 7; rally is read from code).
- How a person aims at Real speed, and how a person shares the court with the AI partner (scripted timing and
  a seat that sends no movement).
- Run-to-run spread of the human-seat numbers (aim focus runs on wall time; one seed each).

### NOT DONE

- Nothing in Stage 2 is silently missing. What only a person can do is in `HANDOFF.md`.
- Found, not fixed (gameplay, needs its own package and bench): a paddle touch that is not a shot
  (`scripts/match_contact_authority.gd` about line 809, `ball.hit_by_actor` without `apply_contact_execution`)
  changes the ball's last hitter but not `point_ending`'s last contact, so the point stamp can name the wrong
  player (6 / 3 / 2 of 11 points in the human-seat runs). Details in `docs/swarm/packages/s2-checks.md`.
- Small leftover: leaving the game after open play prints one more "resource still in use" at exit (the
  session court's script held by `open_play_court.session`); harmless.
