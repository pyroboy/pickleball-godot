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
