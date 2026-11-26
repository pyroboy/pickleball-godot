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
