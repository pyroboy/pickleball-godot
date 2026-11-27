# V2 baseline (Step 0)

Measured 2026-11-27 on `swarm/v2-integration` at `99a1ba9` (= `main`: Stage 5 + the V2 plan files), in
`/Users/arjomagno/Documents/github-repos/pickleball-godot-v2`, Godot 4.6.3 at
`$HOME/Documents/Codex/2026-10-15/task/duos-integration/toolchain/Godot.app/Contents/MacOS/Godot`.
`.godot/` was already present, so no `--import` was run. **No package may add to this baseline.**

## Result against the expected baseline

Matches the brief's expected baseline: smoke prints only "2 resources still in use at exit"; of 60 test scripts
59 exit 0 and `human_shot_choice_tests` fails 1 of 9 checks (the 0.18 s tap / hold boundary);
`autopose_handles_tests` passes (54 / 0) and prints its known Pose Studio script error. One run-method note: run with
`--pin-settings` added, `settings_keys_test` fails 7 of 193 because it tests unpinned settings itself; with its own Run
line it passes 193 / 0 (note 2).

## Smoke check

| Command | Output (grep `script error / parse error / error:`) |
|---|---|
| `godot --headless --path . --quit-after 600` | `ERROR: 2 resources still in use at exit (run with --verbose for details).` |
| `godot --headless --path . --quit-after 600 -- --mobile-runtime --beta` | `ERROR: 2 resources still in use at exit (run with --verbose for details).` |

The smoke ran as `CLAUDE.md` gives it (no `--profile-root`); it starts at the title screen.

## Test scripts (60: `tools/*_tests.gd` 31 + `tools/*_test.gd` 29)

Each ran with its own `## Run:` line (optional `[...]` parts dropped), plus `--pin-settings` and
`--profile-root=user://swarm_v2/base/` after `--`, one after another, each capped at 600 s.
Totals: 59 exit 0, 1 exit 1 (`human_shot_choice_tests`). Script error lines: only `autopose_handles_tests` (2, known).

| Test | Exit | Checks line | Note |
|---|---|---|---|
| `ai_skill_tests` | 0 | ai_skill_tests: 62 checks, 0 failed |  |
| `analytics_tests` | 0 | analytics_tests: 34 checks, 0 failed |  |
| `autopose_handles_tests` | 0 | 54 checks, 0 failed | known Pose Studio script error, 2 lines (`studio_viewport.gd:646`, index 3 on PackedByteArray) |
| `backhand_serve_tests` | 0 | 25 checks, 0 failed |  |
| `badges_tests` | 0 | 150 checks, 0 failed |  |
| `bert_tests` | 0 | 29 checks, 0 failed |  |
| `beta_report_test` | 0 | BETA REPORT  76 checks, 0 failed | its one "SCRIPT ERROR" hit is a PASS label, not an error |
| `boards_tests` | 0 | BOARDS  45 checks, 0 failed |  |
| `body_hit_fx_tests` | 0 | body hit fx tests: 16 checks, 0 failed |  |
| `controls_lesson_test` | 0 | CONTROLS LESSON  147 checks, 0 failed |  |
| `court_board_s4_test` | 0 | COURT BOARD S4  471 checks, 0 failed |  |
| `court_home_test` | 0 | COURT HOME  299 checks, 0 failed |  |
| `daily_tests` | 0 | DAILY  47 checks, 0 failed |  |
| `digital_scoreboard_tests` | 0 | digital scoreboard tests: 7 checks, 0 failed |  |
| `export_presets_test` | 0 | 7/7 checks passed |  |
| `fault_tests` | 0 | fault tests: 62 checks, 0 failed, 1 known gaps | 1 known gap (switch-off kitchen line, intended) |
| `flight_tests` | 0 | flight tests: 22 checks, 0 failed |  |
| `hud_guide_test` | 0 | HUD GUIDE  81 checks, 0 failed |  |
| `human_shot_choice_tests` | 1 | human shot choice tests: 9 checks, 1 failed | baseline FAIL: "tap/hold boundary at 0.18 s of a 0.45 s charge" |
| `left_handed_test` | 0 | left_handed_test: 317 checks, 0 failed |  |
| `lineup_swap_test` | 0 | 69/69 checks passed |  |
| `locker_screen_test` | 0 | LOCKER SCREEN  440 checks, 0 failed |  |
| `locker_tests` | 0 | LOCKER  110 checks, 0 failed |  |
| `match_format_tests` | 0 | 83/83 checks passed |  |
| `match_stats_tests` | 0 | MATCH STATS  47 checks, 0 failed |  |
| `name_look_test` | 0 | NAME AND LOOK  160 checks, 0 failed |  |
| `open_play_screens_test` | 0 | OPEN PLAY SCREENS  434 checks, 0 failed |  |
| `open_play_tests` | 0 | 67 checks, 0 failed |  |
| `pair_positioning_tests` | 0 | 25 checks, 0 failed |  |
| `pause_menu_test` | 0 | PAUSE MENU  153 checks, 0 failed |  |
| `phone_shot_panel_tests` | 0 | 24 checks, 0 failed |  |
| `photo_clean_view_test` | 0 | PHOTO CLEAN VIEW  51 checks, 0 failed |  |
| `platform_tests` | 0 | 75/75 checks passed |  |
| `player_name_tests` | 0 | player_name_tests: 31 checks, 0 failed |  |
| `player_profile_tests` | 0 | 46/46 checks passed |  |
| `progress_model_tests` | 0 | 126 checks, 0 failed |  |
| `rated_tag_test` | 0 | RATED TAG  19 checks, 0 failed |  |
| `rating_brand_test` | 0 | 16 checks, 0 failed |  |
| `real_speed_tests` | 0 | real_speed_tests: 52/52 passed |  |
| `replay_view_test` | 0 | REPLAY VIEW  137 checks, 0 failed |  |
| `result_card_share_test` | 0 | RESULT CARD SHARE  45 checks, 0 failed |  |
| `result_screen_test` | 0 | RESULT SCREEN  163 checks, 0 failed |  |
| `reward_ui_test` | 0 | REWARD UI  238 checks, 0 failed |  |
| `rule_tests` | 0 | rule tests: 22 checks, 0 failed |  |
| `rules_lesson_test` | 0 | RULES LESSON  318 checks, 0 failed |  |
| `save_store_tests` | 0 | 83/83 checks passed |  |
| `settings_keys_test` | 0 | settings_keys_test: 193 checks, 0 failed | run without `--pin-settings` (see note 2); with it, 7 checks fail by design |
| `settings_s5_test` | 0 | settings_s5_test: 131 checks, 0 failed |  |
| `shot_book_screen_test` | 0 | SHOT BOOK SCREENS  1083 checks, 0 failed |  |
| `shot_book_tests` | 0 | SHOT BOOK  125 checks, 0 failed |  |
| `shot_locks_tests` | 0 | SHOT LOCKS  72 checks, 0 failed |  |
| `shot_style_tests` | 0 | 2834 checks, 0 failed |  |
| `shot_trial_test` | 0 | SHOT TRIAL  86 checks, 0 failed |  |
| `stage4_home_test` | 0 | STAGE 4 HOME  343 checks, 0 failed |  |
| `team_colours_test` | 0 | team_colours_test: 94 checks, 0 failed |  |
| `title_screen_test` | 0 | TITLE SCREEN  429 checks, 0 failed |  |
| `tournament_screen_test` | 0 | TOURNAMENT SCREEN  223 checks, 0 failed |  |
| `tournament_tests` | 0 | 28 checks, 0 failed |  |
| `wall_drill_test` | 0 | (no checks line) | prints no checks line; ends with the ObjectDB leak warning |
| `you_screen_test` | 0 | YOU SCREEN  1440 checks, 0 failed |  |

Not tests and not run (they have a Run line but are probes, windowed or filming tools): `_human_perf_probe`,
`human_walkback_probe`, `walk_shape_probe`, `walk_start_repro`, `windup_feet_probe`, `rally_shape_report`,
`swing_speed`, `shot_style_play_check`, `cine`, `photo_shoot`, `replay_film`, `replay_record`,
`phone_studio_screens`, `shoe_view_shots`, `track_match`.

Notes:
1. `--profile-root` only accepts a `user://` path (`scripts/player_profile.gd` `_initial_root`): an absolute
   path such as `.../pickleball-godot-v2-wt/scratch/base` is silently ignored and the run falls back to the real
   `user://`. Use `--profile-root=user://swarm_v2/<package>/` (a folder of its own inside `user://`, not the real
   profile). Most tests also set their own `user://swarm_test/...` root.
2. `settings_keys_test` checks that an unpinned run reads saved values and that its own `--pin-settings` child
   writes no `user://settings.cfg`; adding `--pin-settings` to the parent makes 7 "reads N" checks fail
   (aim_speed 1, 2; match_format 1, 2; assist_level 1, 2, 3). Run it with its own Run line:
   `godot --headless --path . -s tools/settings_keys_test.gd -- --mobile-runtime --profile-root=user://swarm_v2/<package>/`.
   It checks itself that `user://settings.cfg` is not written.

## Defaults reference bench

`v2_base` (seed 1, 60 s, Easy, `SERIAL=1`, under the team lock): 0 script errors, points 3 (ball_in_net 2,
body_hit 1), serves 4 (0 faulted at the hit), rally 7.0 s, AI hits 22; animation rules all PASS except
stretched contacts 2 of 22 (9.1%, the base's own figure). Scoped tick 2.89 ms (budget 3, OK); worst tick mean
8.1 / p90 8.7 ms (budget 6, OVER as on every Stage 5 run). IDENTICAL (max 0.000 mm) to the Stage 5 swarm base
reference. Pose file and the comparison command: `/Users/arjomagno/Documents/github-repos/pickleball-godot-v2-wt/ref/README.md`.
