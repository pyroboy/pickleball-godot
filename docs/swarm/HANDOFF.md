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
