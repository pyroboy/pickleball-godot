# Hand-off: what a person must do

In order. Each line says what to do and why an agent could not.

## Stage 1

Switches added in Stage 1 (all off by default; the defaults bench `s1_final` is IDENTICAL to the base):

| Switch | Default | Bench with it on |
|---|---|---|
| `gameplay.serve_kitchen_line_short` (kitchen-line serve counts short) | false | `s1_kline_on`: IDENTICAL to off, points 3, serves 4, no short serve; serves land 4.5-4.9 m deep, so the bench cannot see the rule. Proven only by the 20 switch-on checks in `tools/fault_tests.gd` |
| `beta` export feature / `--beta` arg (beta menu rows, Send report, Files sharing, no Pose Studio) | off (preset "iPhone") | menu only, no gameplay; title and report tests pass with `--beta` |

In order:

1. Before the first TestFlight upload, settle the bundle id (`export_presets.cfg`, now `com.arjomagno.arjostylepickleball.ios`). It cannot change once the app exists in App Store Connect. A new id installs as a new app on your phone, so copy the saved poses (`user://mobile_*_v1.json`) across first.
2. Settle the project name: `project.godot` `config/name` says "Pickleball Game" and `config/name.ios` says "Pixel Pickleball". If you change `config/name`, the Mac user data folder changes too (`app_userdata/<name>`), so move your Mac settings and poses across.
3. In Apple Developer / App Store Connect: create the app record, then export with the new "iPhone Beta" preset from the main checkout (it has `native/bin/libgodot-cpp.ios.xcframework`, which the swarm worktrees lack). Set the team id only in a scratch copy, as in the iPhone build memory. Sign and upload to TestFlight. Before each upload, bump `application/version` (and `short_version`) in both presets and in `scripts/build_info.gd`; `tools/player_profile_tests.gd` fails if they differ.
4. On a phone with the beta build: check the menu at a glance (every row clear of the notch and home bar, BETA pill and founder note readable, Send report present, no Pose Studio), also on a 375 pt iPhone if you have one. Play one match, then Send report > MAKE REPORT. Open Files > On My iPhone > Pixel Pickleball: `reports/` holds the zip, and it shares by AirDrop or Mail; unzip it and check perf.jsonl, errors.txt, rallies/, device.txt, play_log.jsonl, profile.cfg. Also confirm your own non-beta build still shows Pose Studio and no Files folder.
5. On the phone: start a match, send the app to the background, come back and finish; the pulled `Documents/play_log.jsonl` should hold a `backgrounded` and a `finished` entry with one `match_id`. On the Mac, answer or skip the first-launch question once (your source profile has no answer yet), then play one Singles match to 11 and check the last line of `~/Library/Application Support/Godot/app_userdata/Pickleball Game/play_log.jsonl` (`"mode":"singles"`, `"ended":"finished"`).
6. For outside TestFlight testers: get through beta app review, give a contact email, and write and host a privacy policy, then add its link. Tell testers not to delete the app: progress is local until iCloud (Stage 3).
7. Confirm on the phone that the guide text (Guide button in a match; check it scrolls under the thumb) and the controls lesson describe the controls you want in Beta 1 (tap = touch shot, hold = power shot, swipe = aim, plus the serve wheel). Play the lesson once from a fresh install, and check its coach card sits under the score pill below the notch. The first-launch question and the lesson offer only show on a fresh profile.
8. Watch three people play with no help, one of them an older player. Note where each gets stuck (which lesson prompt, whether the swipe step is found, any Skip pressed by mistake); the play log cannot show why.
9. Name the minimum iPhone and run Beta 1 on it for a 3-10 minute match. Pull `Documents/perf.jsonl` and read it with `python3 tools/perf_report.py` (the recipe is in `docs/PERFORMANCE_PLAN.md`). Build 108 did not hold 60 fps on an iPhone 15 Pro.
10. Search the USPTO and IPOPHL registers for PUPR before its first public use, ideally with a trademark lawyer before launch. Beta 1 shows no rating.
11. Check photo mode screen recording on the phone: pause > Photo mode > RALLIES (after saving a rally), PLAY, then HIDE, and record with Control Center. Look for the iOS status bar and recording indicator, whether game sound is recorded, whether the HIDE / LOGO / DONE row sits above the home indicator, and whether the tap that brings the panel back spoils a take. Read the finding in `docs/swarm/packages/s1-photo-clean-view.md` first.
12. Decide whether to turn on `gameplay.serve_kitchen_line_short` (the kitchen-line serve fix, off by default) after reading the switch-on bench in `docs/BENCH_LOG.md` (`s1_kline_on`: nothing moved, the bench never serves near the line). Before making it the default, play a few matches with short serves aimed at the 2.6 m minimum to see how often flight error now faults on the line.
13. If App Store Connect complains about `ITSAppUsesNonExemptEncryption` appearing twice in Info.plist (Godot writes it and `additional_plist_content` adds it again, in both presets as before), drop it from `additional_plist_content`.

## Stage 2

Switches added in Stage 2 (all at today's behaviour by default; the defaults bench `s2_final` is IDENTICAL to the base):

| Switch | Default | Bench with it on |
|---|---|---|
| `gameplay.aim_speed` (Settings > Gameplay > Aim speed: 0 Casual, 1 Real speed, 2 Short window 0.3 s) | 0 Casual | all-AI `s2rs_on`: IDENTICAL (the bench cannot see aim focus). Scripted human seat, 180 s each: Casual 5 hits / 1 miss, Real speed 8 / 3, Short window 9 / 0; 0 script errors. Scripted timing only |
| `gameplay.match_format` (Settings > Gameplay > Game format: 0 To 11, 1 Side-out to 7, 2 Rally scoring to 7) | 0 To 11 | `s2core_so7`: 7-2 in 8.8 game min; `s2core_r7_long`: 12-10 in 11.2 game min; To 11 was 8-6 after 20 min. One all-AI game each; scoped tick 2.69-2.70 ms, no budget rise |
| Open play (a new "Open play" row on the menu; plays side-out to 7 unless the setting says rally) | reachable, new mode only | `s2screens_off`: IDENTICAL for the menu's games; the swap between games 8.4 ms mean / 24.6 ms max on the Mac |
| `--pin-settings` (tool flag: gameplay settings and perf switches from pins only, no saving) | off | tool runs only |

In order:

1. Stage 1 hand-off items still open come first: bundle id, project name, outside-tester review, contact email, privacy policy.
2. Build and upload a Stage 2 TestFlight build: after the stage is merged, export with the "iPhone Beta" preset from the main checkout (it has `native/bin/libgodot-cpp.ios.xcframework`), bump `application/version` and `short_version` in both presets and in `scripts/build_info.gd` (`tools/player_profile_tests.gd` fails if they differ), sign with your team id in a scratch copy, upload.
3. Phone check of open play: Title > Open play > board > PLAY > matchup (Tap when ready) > match > board > next game, on your iPhone and a 375 pt iPhone if you have one: every button clear of the notch and home bar, text readable (also Settings > Gameplay, the two new rows and the larger text, scrolled to the end). Check that a tap on the board or matchup does not also reach the touch controls under it, and that the first serve after "Tap when ready" is yours to make. Play 3-10 minutes of open play, pull `Documents/perf.jsonl` and read the `open_play.lineup_swap` timing and the frames after it with `python3 tools/perf_report.py`: the phone, not the Mac, decides whether the swap between games hitches. Also one 3-10 minute match on Real speed, to confirm the frame rate with no slow motion.
4. Real speed with people: have testers set Settings > Gameplay > Aim speed to Real speed (and the Short window 0.3 s as fallback) and play several games. Gate: do they finish Real speed games and choose it again? The scripted run (package s2-checks) only shows the game works at full speed with scripted timing.
5. The short game: have testers play Side-out to 7 and Rally scoring to 7 (Settings > Gameplay > Game format), read match minutes per format from the play log `format` field in their Send report zips, ask whether they accept the scoring, then choose one (open question 2 in `docs/GAME_INTERFACE_UPDATE.md`). The choice is yours; once made, open play's default is one line (`OpenPlayCourt.open_play_format`) and the setting default can follow.
6. Read from testers' play logs whether people play more games in a sitting at open play (mode `open_play`) than from the menu (mode `doubles`), and, with the partner-quality and line-up checks in `docs/swarm/packages/s2-checks.md`, decide whether the court board becomes the home screen in Stage 3.
7. Watch a few people use the court board and the matchup screen without help: can they say who they play next and who their partner is, and do they find Tap when ready. In the same sessions, watch two or three people play doubles with an AI partner (one game per regular's style if possible, the Lob Tactician first): note balls both went for and balls neither went for, and whether the partner took about its half. This is the only check of the 35-65 % share mark.
8. Review the six regulars' names and looks in `data/open_play/regulars.json` (Mara, Dex, Lito, June, Rafa, Pia) and rename any you do not want; naming the cast is your call. Whether they get different placeholder ratings by hand, for flavour, is also yours: the round robin found no difference at Easy, so all six are 3.0.
9. Before any rating is shown to players (Stage 3), the PUPR trademark search in the USPTO and IPOPHL registers (from Stage 1) must be done; Stage 2 shows no rating.
10. Decide whether to open a gameplay package for the point stamp that can name the wrong player after a paddle touch that is not a shot (`docs/swarm/packages/s2-checks.md`, Plan corrections); it needs a bench.
