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

## Stage 3

Verified on `swarm/integration` at `fe52560` plus this verifier's commit, with all seven packages merged
(`s3-progress-model`, `s3-saving`, `s3-match-core`, `s3-result`, `s3-you-screen`, `s3-regular-levels`,
`s3-home`); every package branch is fully merged (0 commits ahead). Package notes:
`docs/swarm/packages/s3-*.md`. Every new switch is off by default and the defaults bench is IDENTICAL.

### What was built, by plan item

1. **Saving first.** `scripts/save/save_store.gd`: an envelope with format, version, build, saved time and a
   SHA-256 checksum of the data; writes go to `.tmp`, are read back, the good main becomes `.bak`, then the
   rename; a main that fails parse or checksum is kept as `.bad` and the backup is read; a newer version is
   read but never saved over; `pick_copy` settles two copies (more games, then newer). `scripts/player_profile.gd`
   now saves `profile.json` (format 2) through it, migrates the Stage 1 `profile.cfg` once (and again if both
   copies are ever bad), restores main -> backup -> verified cloud copy with a `save_restored` play-log line,
   and keeps every Stage 1 function. `--profile-root` / `PIXEL_PROFILE_ROOT` move the save for windowed runs;
   headless runs no longer write the real `user://`. Game Center and iCloud: `scripts/save/cloud_save.gd`
   (`backend()`: none / standin / ios_plugin through one `PixelCloud` singleton; push, pull, scores,
   achievements; no network) with a local stand-in; the plugin itself is hand-off. File sharing stays on the
   "iPhone Beta" preset only, locked by `tools/export_presets_test.gd`; `entitlements/game_center` is still
   false in both presets. Send report also packs profile.json and its .bak / .bad. Tests: `save_store_tests`
   (83), `player_profile_tests` (42), `export_presets_test` (7), `beta_report_test` (70).
2. **Court board as home.** Behind `interface.court_home` (off; Settings > Beta debug > "Court board as home
   (test)"): on, every new title opens the board (after the first-launch question), the board's Back reads
   "Menu", Leave court returns to the board. Off: today's menu. Test: `court_home_test` (212).
3. **AI skill per player.** Behind `gameplay.ai_skill_per_player` (off), split from your own timing help
   (`gameplay.assist_level`: 0 follow AI difficulty = today, 1 Wide, 2 Normal, 3 Tight; Settings > Gameplay
   "Your timing help"). game.gd routes AI timing sigma, dink margin, loose spread, execution and shot velocity
   through `ai_level_for(actor)` and the human's timing window, PERFECT flash, Reaction button and stamina
   through `assist_level()`; off, every expression is today's. Lineups carry a per-regular `level` and `rated`.
   Rec / Rated court rules: `scripts/open_play/court_mode.gd` `RATED_PINS` as session overrides
   (`Settings.set_session_override`, memory only), shown in Settings as "Set by the Rated court". RATED tag in
   the HUD (`hud.set_rated_tag`). The regulars play at their own levels (`data/open_play/regulars.json`: Pia,
   Rafa Easy; Lito, June Medium; Dex, Mara Hard) with placeholder ratings 2.5 / 3.0 / 3.5 from the
   `LEVELS=1` round robin (`tools/round_robin.sh`, `tools/round_robin_fit.py --levels`). Stage 2's found bug,
   the point stamp after a paddle touch, is fixed behind `gameplay.touch_stamp_fix` (off). Tests:
   `ai_skill_tests` (62, child 23), `rated_tag_test` (19), `settings_keys_test` (159), `open_play_tests` (44).
4. **Result screen and PUPR.** `scripts/progress/pupr.gd` (Elo-style, 2.0-8.0, start 3.0, five placement games
   shown as "Placement game n of 5", provisional until 20 rated games, confidence from the game count, no clock),
   `level.gd`, `takeaway.gd` (one own-miss cause or timing line; never forced, partner or luck),
   `progress_book.gd` (versioned progress, records, misses, timing share, migrate). The name lives only in
   `scripts/progress/rating_brand.gd` (`NAME`, `TAGLINE` "The Pixel Pickleball rating system");
   `tools/rating_brand_test.gd` scans every script, scene and data file and the app title, iOS name, presets
   and icon path. `scripts/ui/rating_badge.gd`: gold frame, the name in the pixel font, an empty `MascotSlot`
   for the mascot art (hand-off). `scripts/progress/match_stats.gd` (signal-driven) builds each match's
   summary and `progress_service.gd` saves it (one `progress` play-log line); a rated game left early is a
   loss. `scripts/ui/result_screen.gd`: win / loss, score, who you played, RATED / REC tag, then in 0.4 s steps
   (pausable tween, a tap shows all) the rating or placement line, the Level bar, ONE THING, longest rally;
   ONE MORE docked, Court board and Result card above it; open play shows it after every game.
   Tests: `progress_model_tests` (52), `rating_brand_test` (16), `match_stats_tests` (35),
   `result_screen_test` (96), `open_play_screens_test` (322).
5. **Result card.** `scripts/ui/result_card.gd`: a 9:16 picture inside the safe area with the logo, WON /
   LOST, the score, RATED tag when it counted, both pairs, the badge once placement is done, the date and a
   fading "Take a screenshot · tap to close". No plugin. Tested in `result_screen_test` (688x1223 frame).
6. **Level, top bar, You.** `scripts/ui/top_bar.gd`: one PlayerCard button (You, Level n and bar, the rating
   or Unrated, PROVISIONAL) and Settings; on the menu it shows the card only, on the board card + Settings.
   `scripts/ui/you_screen.gd`: rating badge with placement, confidence and trend steps; Level; timing share;
   records; misses by cause; badges and Friends / World boards as designed empty states (Stage 4 / 5). The
   board gained the Rec / Rated switch, RATED tags on the board and matchup ("Rating at stake"), ratings on
   every row and a TODAY card. Tests: `you_screen_test` (537), `court_home_test` (212), `title_screen_test`
   (371), `open_play_screens_test` (322).

### Checks (stage verifier, on the merged tree)

| Check | Result |
|---|---|
| Smoke `--headless --quit-after 600` | baseline only: `ERROR: 2 resources still in use at exit` |
| Smoke with `-- --mobile-runtime --beta` | baseline only |
| `tools/*_tests.gd` and the logic `*_test.gd`, each with its own Run line | all exit 0, 0 failed, except the baseline `human_shot_choice_tests` (9 checks, 1 FAIL "tap/hold boundary at 0.18 s of a 0.45 s charge"); `autopose_handles_tests` 54/0 with its baseline `studio_viewport.gd:646` script error (two lines). ai_skill 62/0 (`--fixed-fps 60 -- --mobile-runtime --pin-settings`, child 23/0), backhand_serve 25, bert 29, body_hit_fx 16, digital_scoreboard 7, export_presets 7/7, fault 62 (1 known gap), flight 22, match_format 83/83, match_stats 35, open_play 44, pair_positioning 25, phone_shot_panel 24, player_profile 42/42, progress_model 52, rating_brand 16, real_speed 52/52, rule 22, save_store 83/83, settings_keys 159 (`-- --mobile-runtime`), shot_style 2834 |
| Screen tests with `--fixed-fps 60 -- --mobile-runtime` | all exit 0, 0 failed: beta_report 70, controls_lesson 137, court_home 212, hud_guide 81, lineup_swap 69/69, open_play_screens 322, pause_menu 153, photo_clean_view 51, rated_tag 19, result_screen 96, title_screen 371, wall_drill exit 0, you_screen 537 (beta_report's "SCRIPT ERROR" hit is a PASS label; result, you, open play and wall drill print the known ObjectDB leak warning from the UI tap sound) |
| `title_screen_test`, `beta_report_test` with `-- --mobile-runtime --beta` | both exit 0, 371 and 70 checks, 0 failed |
| New screens at 720x1280 and 375x667 (court_home, result_screen, you_screen, open_play_screens, rated_tag, title_screen) | every action inside the viewport and safe area; smallest target 45.8 pt (ONE MORE and PLAY 54.2 pt); smallest body text 14.1 pt; the pixel font on headings, buttons and the rating's name only |
| Windowed run (`PIXEL_PROFILE_ROOT=user://swarm_test/windowed/ tools/run_mac.sh`, 25 s, `tools/game_errors.sh`) | no errors; the one known benign warning (title menu ball camera interpolated outside physics). `proc.title_screen` 0.00 ms avg |
| Defaults bench `s3_final` (seed 1, 60 s, Easy, serial, under the lock) + `pose_diff` vs `swarm_base` | IDENTICAL within 1.00 mm (1800 of 1800 ticks); points 3, serves 4, rally 7.0 s, 0 script errors. Scoped tick 2.68 ms (budget 3, OK); worst tick mean 7.2 / p90 8.5 ms (over 6 ms, as on the base). No bisect needed |
| Switch-on benches (packages) | `s3core_split_same` (split on, all levels 0): IDENTICAL. `s3core_split_mixed` (split on, team B Hard): rally 15.6 s vs 7.0, points 2 vs 3, team B PERFECT 10/17 vs 4/12, mistimed > 0.3 s 1/17 vs 7/12, 0 faults. `s3core_touch_false / _true` (scripted human seat, 180 s): off 2 of 10 stamps blamed the winning team, on 0 of 9; runs diverge from rally 3 (the touch counts as a shot). LEVELS round robin `rrl_g4..6`: the higher-level team won 11 of 13 rallies, levels 1 and 2 not told apart. `s3saving_off`, `s3savingfix_off`, `s3levels_off`, `s3core_off`: IDENTICAL. Scoped tick 2.64-2.68 ms throughout, no budget rise |
| Hard limits across `git diff swarm/stage-2..HEAD` (82 files: scripts, tools, data, docs) | no network calls (no HTTP / socket / shell_open / URL; the cloud interface is a no-op without the plugin, the stand-in writes a local file); no `print` in game scripts (prints only in tools); nothing under BodyPivot; no new `_process` / `_physics_process`: MatchStats, result screen, card, top bar, You and the board are signal-driven, the reveal and hint fades are node-bound tweens and the result delay a pausable SceneTreeTimer, so nothing ticks while paused; one `PROCESS_MODE_ALWAYS` on the Settings panel the board opens (the same as the title's settings overlay); no purchase code (none exists yet; Stage 5); no file outside the repository in the diff. Tests write only under `user://swarm_test/` and remove it |

### Not checked

- Anything on a phone: the real safe area of the top bar, board, result, card and You (headless the full
  screen is safe); the result card as a real iOS screenshot; whether a tap on the result or card reaches the
  touch controls under it; atomic rename and the Files-app view on iOS.
- Game Center, iCloud and a reinstall: no plugin exists; only the interface's "absent" path and the stand-in run.
  The Stage 3 gate "progress survives a reinstall" is not met until the plugin ships (hand-off).
- A person playing: a rated game in the human seat (the screens tests play all four seats as AI, so "you" is
  player_left), the timing help levels' feel, how many rated games placement takes to settle, whether the
  board as home reads better than the menu.
- A private game played to its end in the real scene (MatchStats records it in the fake-game test only).
- Run-to-run spread of the human-seat touch-stamp runs (one seed each; wall-time aim focus).
- The s3-saving agent's first smoke (before its headless guard) migrated this Mac's real profile.cfg into a
  real profile.json, which it deleted; profile.cfg was never touched. One `session` line from that smoke may
  sit in the real play_log.jsonl, as from earlier agents' smokes.

### NOT DONE

- Nothing in Stage 3 is silently missing. What only a person can do is in `HANDOFF.md`: the Game Center /
  iCloud plugin, entitlements and Apple setup (and with them the reinstall gate), the mascot art, the
  trademark search.
- Not built, plan corrected: the result's best rally Watch / Save (`photo_history.gd` keeps only the last
  rally); the result shows "Longest rally: N shots".
- Not built by design: private games keep today's Rematch panel rather than the result screen (their Level
  and records still save).
- Measured, not settled: the regulars' ratings by level are placeholders (2.5 / 3.0 / 3.5); the all-AI bench
  cannot measure ratings across AI levels within the bench limits.

## Stage 4

Verified on `swarm/integration` at `ba834e3` plus this verifier's commit, with all eleven packages merged
(`s4-foundation`, `s4-shot-book`, `s4-badges`, `s4-cup-model`, `s4-ui-kit`, `s4-locker`, `s4-you-hub`,
`s4-cup-screens`, `s4-court-board`, `s4-trials-locks`, `s4-home-wiring`). Package notes:
`docs/swarm/packages/s4-*.md`. Every new switch is off by default and the defaults bench is IDENTICAL.

### What was built, by plan item

1. **Shot book, shot detail and trials (shots unlock by trial or in matches).** Model
   `scripts/progress/shot_book.gd`: 41 entries (8 basics always open, 27 open-able, 6 hidden "???" with a hint),
   unlock by 10 landed in matches (hidden: 1) or a passed trial (5 landed), tiers at 10 / 50 / 150 landed
   (looks only), aliases and ignored keys, NEW marks in `progress.seen.shots`. Per-shot counts come from
   `scripts/progress/shot_tracker.gd` inside MatchStats (used, PERFECT, landed; serves not counted).
   Screens `scripts/ui/shot_book_screen.gd` (BASICS, YOUR SHOTS, LOCKED, ???, designed empty states) and
   `scripts/ui/shot_detail_screen.gd` (counts, how it opens, Watch 1x / 1/4x where a drill can show it, tiers,
   TRIAL / PRACTISE docked). Trials: `scripts/progress/shot_trial.gd` (coach card, counter, LEAVE, forced
   style, `trial_passed` once, new-shot pop-up, 1/4x through `TimeScale` released on pause) in the practice
   drills, started from the title (`title_screen.gd _start_shot`, tree meta `shot_trial`) and returning to the
   shot's detail (`return_to_shot`). Locks: `gameplay.shot_locks` (off) withholds a locked style from your own
   strokes only (`shot_motion_context.gd`, `human_contact_controller.gd lock_options`), and the situation's
   style still counts toward its unlock (`withheld_style`). Tests: `shot_book_tests` (125),
   `shot_book_screen_test` (1083), `shot_trial_test` (86), `shot_locks_tests` (72), `stage4_home_test` (343).
2. **About 15 badges, mirrored to Game Center.** `scripts/progress/badges.gd`: 15 badges x Bronze / Silver /
   Gold, words in one const, 45 Game Center ids; `ProgressService` runs it after every counted game and sends
   each reward's `achievement` to `CloudSave.backend().report_achievement(id, 100.0)` (no-op / local stand-in
   until the plugin). Shown on You (`you_screen.gd`: earned first with tier chips, "Still to earn" with next
   targets, empty state with three first targets, marks cleared when seen). Tests: `badges_tests` (150),
   `progress_model_tests` (121, achievement reaches the stand-in), `you_screen_test` (1040).
3. **The tournament with the open play cast; the challenge court rule (King of the Court).** Model
   `scripts/open_play/tournament.gd` (Court 1 Cup: four pairs, semis and final, you + a drawn partner, five
   regulars and one placeholder guest from `data/open_play/cup.json`; seeded, saved as `cup_active`, medals).
   Challenge court in `open_play_court.gd` (`RULE_CHALLENGE`; split unchanged, held by a byte-identical golden).
   Screens: `scripts/ui/tournament_screen.gd` (what the cup is, next opponents with styles, bracket, medal),
   cup matchup round line, in-match cup flow in `open_play_match.gd`, the board's Tournament entry, rule switch
   (saved `open_play_rule`, default Split), reign card and best reign (saved `king.best_reign`), reached from
   the title's board too. Tests: `tournament_tests` (28), `open_play_tests` (67), `tournament_screen_test`
   (223), `court_board_s4_test` (471), `open_play_screens_test` (434, plays a cup to its silver medal and two
   challenge-court reigns), `stage4_home_test`.
4. **One daily challenge and the first-win bonus.** `scripts/progress/daily.gd` (8 challenges, picked by a hash
   of the date, +100 Level XP once a day, `done_total`), first win of the day doubles that game's Level XP
   (`progress_book.gd`); shown on the board's TODAY card and the result's Level step, rewarded as toasts.
   Tests: `daily_tests` (47), `progress_model_tests`, `court_board_s4_test`, `result_screen_test` (122).
5. **The Locker with three slots; Level opens looks; the tab bar Play · You · Locker.**
   `scripts/progress/locker.gd` (character, paddle, colour; `OPENS_AT` Levels 1-12; equip mirrors to
   `video.player_profile` / `video.paddle`; colour is your colour on the screens) and
   `scripts/ui/locker_screen.gd` (preview, three two-column grids, locked items show "Level n", one EQUIP).
   Reached from You (menu home) and from the Locker tab. Shared kit: `reward_toast.gd`, `reward_popup.gd`,
   `red_dot.gd`, `tab_bar.gd`. The tab bar shows on the court board as home (`interface.court_home`, off);
   with the menu as home, You opens from the player card. Rewards (rule 7) show on the result after open play
   and cup games, after a private game's MATCH COMPLETE and after a trial. Tests: `locker_tests` (95),
   `locker_screen_test` (436), `reward_ui_test` (238), `stage4_home_test` (343, tap counts for rule 8),
   `title_screen_test` (381).

### Checks (stage verifier, on the merged tree)

| Check | Result |
|---|---|
| Smoke `--headless --quit-after 600` | baseline only: `ERROR: 2 resources still in use at exit` |
| Smoke with `-- --mobile-runtime --beta` | baseline only |
| Every `tools/*_tests.gd` (26) and `tools/*_test.gd` (23), each with its header's Run line | all exit 0, 0 failed, except the baseline `human_shot_choice_tests` (9 checks, 1 FAIL "tap/hold boundary at 0.18 s of a 0.45 s charge"); `autopose_handles_tests` 54/0 with its baseline `studio_viewport.gd:646` script error; `beta_report_test`'s "SCRIPT ERROR" hit is a PASS label. New in Stage 4: badges 150, daily 47, locker 95, shot_book 125, shot_locks 72, tournament 28, court_board_s4 471, locker_screen 436, reward_ui 238, shot_book_screen 1083, shot_trial 86, stage4_home 343, tournament_screen 223. Grown: progress_model 121, match_stats 47, open_play 67, settings_keys 176, court_home 298, open_play_screens 434, result_screen 122, title_screen 381, you_screen 1040. The rest as in Stage 3 (ai_skill 62, shot_style 2834, pause_menu 153, controls_lesson 137, fault 62 with 1 known gap, flight 22, rule 22, ...) |
| Screen tests with `--fixed-fps 60 -- --mobile-runtime` (every new screen) | all exit 0, 0 failed; each checks 720x1280 and 375x667 (most also 390x844): every action inside the viewport and safe area, targets >= 44 pt (smallest 45.8 pt), body text >= 14 pt (smallest 14.1 pt), pixel font on headings and buttons only |
| `title_screen_test`, `beta_report_test` with `-- --mobile-runtime --beta` | both exit 0, 381 and 70 checks, 0 failed |
| Windowed run (`PIXEL_PROFILE_ROOT=user://swarm_test/windowed/ tools/run_mac.sh`, 25 s, `tools/game_errors.sh`, under the lock) | no errors; the one known benign warning (title menu ball camera interpolated outside physics). `proc.title_screen` 0.00 ms avg, Title 0.9 ms per frame |
| Defaults bench `s4_final` (seed 1, 60 s, Easy, serial, under the lock) + `pose_diff` | the swarm base reference is no longer on disk (`bench_swarm_base.pose.jsonl` and `base2`); compared with s1_final, s2_final and s3_final (each logged IDENTICAL to swarm_base): IDENTICAL within 1.00 mm against all three, max 0.000 mm, 1800 of 1800 ticks; points 3, serves 4, rally 7.0 s, 0 script errors. Scoped tick 2.65 ms (budget 3, OK); worst tick mean 7.7 / p90 8.0 ms (over 6 ms, as on the base). No bisect needed |
| Switch-on benches (packages) | `s4locks_hs_off` / `s4locks_hs_on` (scripted human seat, 180 s): off 5 hits, 1 miss, 0 faults, 3.9 shots/rally, 0-8; on 20 hits, 1 miss, 0 faults, 8.6 shots/rally, 0-8, 19 of 20 human strokes withheld. Switch-off runs `s4found_off`, `s4found_fix_off`, `s4cup_off`, `s4youhub_off`, `s4cb_off`, `s4locks_off`, `s4locks_rf_off`, `s4hw_off`: IDENTICAL. Scoped tick 2.65-2.83 ms where the Mac was quiet; no budget rise |
| Hard limits across `git diff swarm/stage-3..HEAD` (105 files) | no network calls (no HTTP / socket / WebSocket / shell_open / OS.execute / URL in scripts or data); no `print` in game scripts; nothing under BodyPivot; no new `_process` / `_physics_process` in any new screen or model (the drill feed waits inside practice_launcher's existing physics hook); toasts PAUSABLE and node-bound tweens, the pop-up has no tween; the trial's coach layer is PROCESS_MODE_ALWAYS so its pop-up works over its own drill hold, with nothing ticking on it; the private-game toast is PAUSABLE under the ALWAYS MATCH COMPLETE panel; no purchase code (Stage 5); no file outside the repository in the diff. Tests write under `user://swarm_test/` |

Fix by this verifier: `scripts/ui/reward_popup.gd`'s eyebrow read "REWARD" for ProgressBook's `level_up`
kind (found by s4-cup-screens) and for a gold shot tier; now LEVEL UP and SHOT BADGE, with two checks in
`tools/reward_ui_test.gd` (238 checks, 0 failed).

### Not checked

- Anything on a phone: real safe areas (headless the full screen is safe), the tab bar against the home
  indicator, touch scrolling of the 41-row Shot book and the longer You page, the 1/4x watch feel, whether taps
  on toasts, pop-ups and the trial coach card reach the touch controls under them, practice drills looping on
  the device.
- Game Center: no plugin exists; achievements reach only the no-op backend / local stand-in.
- A person: landing five trial shots, finding the Shot book, reading the bracket, the feel of locked shots;
  every screen test plays the seats as AI or drives taps by code.
- Trials other than ROLL_DINK (DINK drill) end to end; HANDS / DRIVE / RETURN trials were not played. Watch 1/4x
  and Practise from the title (same path as Trial, which was run).
- Whether shot locks make the human stronger or weaker: one human-seat seed per side; the rally diverged.
- An equipped look and paddle shown in a real match (the existing settings path is unchanged; equip mirrors to it).
- Verifier run side effect: one test line of this verifier's runner first lacked `--headless` (a header with
  text before "Run:") and opened the title in a window for about 100 s without the lock before it was killed;
  one `session` line at 2026-11-27T08:33:51 sits in this Mac's real play_log.jsonl (from that run or the
  windowed check), as from earlier agents' smokes. No profile or settings file was written.

### NOT DONE

- Nothing in Stage 4 is silently missing. What only a person can do is in `HANDOFF.md`: the 45 Game Center
  achievements and the plugin route, naming the cup guest and the cup, the pace numbers, the colours slot,
  the shot locks default, the TestFlight build, the phone check, watching people play, the Stage 4 gate.
- Not built, plan corrected: the tournament is four pairs (semis, final) with one cup guest, not quarters
  (seven people cannot fill them); the tab bar only on the court board as home; Watch only for shots a drill
  can set up.
- Still not built (carried from Stage 3): the result's best rally Watch / Save (`photo_history.gd` keeps only
  the last rally); a person decides now or in Stage 5's replay view.
- Unswitched by design: the practice drill feed fix (exchange drills stalled; feeds now wait for the physics
  tick). It changes practice drills only; matches never feed, and the defaults bench is IDENTICAL.

## Stage 5

Verified on `swarm/integration` at `0bc05c1` plus this verifier's docs commit. Merged: `s5-foundation`,
`s5-platform`, `s5-accessibility`, `s5-boards` (by the lead) and `s5-share-card` (by this verifier: it was
committed and tested on its branch, its bench IDENTICAL, but not merged). **Not merged:** `s5-first-match`
and `s5-replay-view`: their branches have no commits past `da9f088`; their work sits uncommitted in their
own worktrees (last touched 09:28), which the verifier leaves alone. Package notes:
`docs/swarm/packages/s5-*.md`. Every new switch is off by default and the defaults bench is IDENTICAL.

### What was built, by plan item

1. **First-match rule lessons (two-bounce, kitchen, scoring); name and look.** NOT DONE (see below). Built
   underneath: `scripts/progress/player_name.gd` (sanitised name, 12 characters, saved in profile.json;
   `tools/player_name_tests.gd` 31), shown on the result card as "<name> & <partner>" once saved. No screen
   asks for the name yet. The look is chosen in the Stage 4 Locker.
2. **Game Center boards: Friends and World.** `scripts/save/cloud_save.gd` `load_scores` / `BOARD_RATING
   "pp_rating"` (scale 100) on the none / stand-in / plugin backends; `progress_service.gd` submits a placed
   rating after each counted rated game; You shows FRIENDS AND WORLD with a RATED tag and designed offline,
   signed-out, not-placed and empty states. Tests: `boards_tests` (45), `progress_model_tests` (126),
   `you_screen_test` (1440).
3. **A replay view for the phone's own screen recording (upright, clean HUD); sharing a rally file after
   it.** NOT DONE (see below). What exists: photo mode's HIDE (Stage 1, `photo_clean_view_test` 51) leaves
   only the court picture and the logo, with a saved rally playing.
4. **Opt-in analytics, privacy policy and labels, age rating, left-handed controls, colour-blind-safe team
   colours, a support contact, the App Store rating prompt.**
   - Opt-in play record (local only): `scripts/save/analytics.gd` (off and not asked by default, whitelisted
     fields, mirrored from `PlayerProfile.append_play`, written only when on, deleted when turned off) and
     `scripts/ui/analytics_view.gd`; Settings > Gameplay > About: "Keep a play record", SEE, DELETE (twice);
     the beta report's zip holds it only when on. Tests: `analytics_tests` (34), `player_profile_tests`,
     `settings_s5_test` (131), `beta_report_test` (76). The first-launch play-record question is part of
     the unmerged s5-first-match.
   - Drafts for a person: `docs/PRIVACY_POLICY_DRAFT.md`, `docs/APP_PRIVACY_LABELS_DRAFT.md` (Data Not
     Collected), `docs/AGE_RATING_DRAFT.md` (4+).
   - Left-handed controls `gameplay.left_handed` (off): pads, caption, CANCEL, PHOTO / REC, the timing ring
     and the guide words mirror; gestures keep their meaning. `left_handed_test` (317).
   - Team colours `video.team_colours` (0 Classic): Okabe-Ito based safe set for fills, words, accents and
     the LED board, through `UiTheme.team_colour` / `team_text_colour` / `team_accent` /
     `team_board_colour`. `team_colours_test` (94, with OKLab distances under protan / deutan / tritan).
   - Support contact and privacy URL: `scripts/launch_info.gd` (both "" today, their About lines hidden).
   - Rating prompt: `scripts/platform/rating_prompt.gd` (wins in open play or a cup only, not in the first
     session, 120 days apart, 3 a year, singleton `PixelReview`); this verifier wired its caller: the result
     screen considers it once when its reveal ends (`result_screen_test` +4 checks).
5. **Purchase code in place but off; the founder period's end date announced.** `scripts/platform/store.gd`
   (`PURCHASES_ON := false`, `PRODUCT_IDS := []`, buy / restore refuse "store_closed"; no caller, no price
   string in the UI: `platform_tests` scans). `scripts/progress/founder.gd` (`END_DATE := ""`): the You
   screen shows the founder card once a person sets the date; nothing is announced until then.
6. **A share button on the result card and on a saved rally.** Result card: done (`s5-share-card`): SHARE and
   Back under the picture only when a share sheet exists; capture without buttons or hint, PNG under
   `PlayerProfile.root/share/`, handed to `scripts/platform/share_sheet.gd` (`PixelShare` plugin, Mac
   stand-in). `result_card_share_test` (45) at 720x1280 and 375x667. Saved rally: NOT DONE (s5-replay-view).
7. **Soft launch first (Canada, then the United States).** Hand-off items 17 and 18: App Store Connect only.

### Checks (stage verifier, on the merged tree)

| Check | Result |
|---|---|
| `--import` after the merge | no errors |
| Smoke `--headless --quit-after 600` | baseline only: `ERROR: 2 resources still in use at exit` |
| Smoke with `-- --mobile-runtime --beta` | baseline only |
| Every `tools/*_tests.gd` (30) and `tools/*_test.gd` (27), each with its header's Run line, headless | all exit 0, 0 failed, except the baseline `human_shot_choice_tests` (9 checks, 1 FAIL "tap/hold boundary at 0.18 s of a 0.45 s charge"); `autopose_handles_tests` 54/0 with its baseline `studio_viewport.gd:646` script error; `beta_report_test`'s "SCRIPT ERROR" hit is a PASS label. New in Stage 5: analytics 34, player_name 31, platform 75, boards 45, settings_s5 131, left_handed 317, team_colours 94, result_card_share 45. Grown: settings_keys 193, player_profile 46, beta_report 76, progress_model 126, you_screen 1440, result_screen 126. The rest as in Stage 4 (open_play_screens 434, pause_menu 153, controls_lesson 137, title_screen 381, shot_style 2834, fault 62 with 1 known gap, ...) |
| Screen tests with `--fixed-fps 60 -- --mobile-runtime` (settings_s5, left_handed, result_card_share, you_screen, result_screen, beta_report) | all exit 0, 0 failed; each checks 720x1280 and 375x667 (you_screen also 390x844): actions inside the viewport and safe area, new targets >= 44 pt, body text >= 14 pt (smallest 14.1 pt). Existing match buttons under 44 pt are reported, not failed (plan corrected) |
| Windowed run (`PIXEL_PROFILE_ROOT=user://swarm_test/windowed/ tools/run_mac.sh`, 25 s, `tools/game_errors.sh`, under the lock) | no errors, 0 SCRIPT ERROR lines in logs/game.log; the one known benign warning (title menu ball camera interpolated outside physics) |
| Defaults bench `s5_final` (seed 1, 60 s, Easy, under the lock) + `pose_diff` vs `scratchpad/ref/bench_swarm_base.pose.jsonl` | IDENTICAL within 1.00 mm, max 0.000 mm, 1800 of 1800 ticks; points 3, serves 4, rally 7.0 s, 0 script errors. No bisect needed. Its timing shared the Mac with the test runner |
| Serial re-run `s5_final2` (after the rating prompt caller) | IDENTICAL, 0 script errors, same points. Scoped tick 2.85 ms (budget 3, OK); worst tick mean 8.1 / p90 8.7 ms (over 6 ms, as on the base; Stage 4 7.7 / 8.0, within run-to-run spread; Stage 5 adds no per-tick work) |
| Switch-on benches (packages) | `s5found_on` and `s5acc_on` (`SETS=gameplay.left_handed=true`): IDENTICAL, nothing moved (the all-AI bench sends no touches; the touch path is `left_handed_test`). `video.team_colours` is colours only. Switch-off runs `s5found_off`, `s5acc_off`, `s5acc_rf_off`, `s5boards_off`, `s5share_off`: IDENTICAL |
| Hard limits across `git diff swarm/stage-4..HEAD` (64 files at 0bc05c1) | no network calls (no HTTPRequest / HTTPClient / socket / WebSocket / shell_open / OS.execute / URL in scripts; the only hit is platform_tests' scan list); no `print` in game scripts; nothing under BodyPivot (pixel_card_rig.gd only reads the accent colour at setup and on the setting's change); no new `_process` / `_physics_process`; the play record view is PROCESS_MODE_ALWAYS like Settings' other overlays, with nothing ticking on it; purchases off (`PURCHASES_ON := false`, empty `PRODUCT_IDS`, no caller); no file outside the repository in the diff. Tests write under `user://swarm_test/` |

Fix by this verifier: `RatingPrompt.consider` had no caller (s5-platform said the result screen would call it;
no package did). `scripts/ui/result_screen.gd` now considers it once, when the reveal ends, mode "tournament"
for a cup game, else "open_play"; without the `PixelReview` plugin it does nothing. Checks: not before the
reveal, a loss never asks, a cup win passes the mode rule and the first session holds it, two reveal_all
calls ask at most once.

### Not checked

- Anything on a phone: real safe areas (headless the full screen is safe), the left-handed pads against the
  notch and home bar, team colours in daylight and by a colour-blind tester, the About section's scroll.
- Any iOS plugin: `PixelShare`, `PixelReview`, `PixelStore` and the `PixelCloud` boards method do not exist;
  the plugin paths are tested only against fake objects. The real viewport capture for SHARE on a real
  renderer and the Mac stand-in pressed by hand in a window.
- The windowed run opened the title only; Settings, You and the result card were driven by headless tests.
- The scripted human-seat bench with left-handed on (the all-AI bench sends no touches).
- Whether the draft privacy, label and age-rating answers match Apple's forms on the day of filing.

### NOT DONE

- **First-match rule lessons (two-bounce, kitchen, scoring) and the name and look screen**, with the
  first-launch lesson offer and the play-record question: package `s5-first-match` did not commit
  (uncommitted `scripts/ui/rules_lesson.gd`, `scripts/ui/name_look.gd`, `tools/rules_lesson_test.gd` and
  changes to `first_launch.gd`, `controls_lesson.gd`, `court_board.gd`, `top_bar.gd`, `locker.gd` in its
  worktree). Missing in the game: any rule lesson, any screen to type the name, the first-launch question
  for the play record.
- **The upright replay view for screen recording and the share button on a saved rally**, with the result's
  best rally Watch / Save carried from Stage 3: package `s5-replay-view` did not commit (uncommitted changes
  to `photo_history.gd`, `photo_mode.gd`, `result_screen.gd`, `open_play_match.gd`, new
  `tools/replay_view_test.gd`). Missing: CLEAN PLAY (auto-hidden take), the 9:16 crop, keeping more than the
  last rally, SHARE on a saved rally. Photo mode's HIDE remains the clean view for now.
- Hand-off items that depend on these (13 first launch and lessons, 14 CLEAN PLAY and WATCH / SAVE, 15
  watching new players do the lessons) cannot be done until both packages land.
- Everything else in Stage 5 is built or in `HANDOFF.md`.
