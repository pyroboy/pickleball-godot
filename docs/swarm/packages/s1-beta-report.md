# Package s1-beta-report (Stage 1, wave 2)

Branch `swarm/s1-beta-report`. Stage 1 item 4 (Send report) and the export side of item 1 (the beta build).

## Built

- `scripts/ui/beta_report.gd` (replaces the stub, names kept: CanvasLayer, meta `on_close`, `_on_close()`,
  `static func build_report() -> Dictionary`).
  - `build_report()` returns `{ok, path, bytes, files, error}`. One zip (ZIPPacker) at
    `<root>reports/report-YYYYMMDD-HHMMSS.zip` (`_2`, `_3` ... if two land in one second). Keeps the 5 newest
    `report-*.zip`; never touches other files in the folder.
  - Contents: `perf.jsonl` plus PerfMonitor's rotated `perf.1.jsonl` ... `perf.5.jsonl` when present;
    `errors.txt` (ERROR / SCRIPT ERROR / USER ERROR lines from `logs/godot.log` and its rotated
    `godot<date>.log` copies, deduplicated, most frequent first, with counts and the first `at:` line;
    "no log file" when there is none); the 3 newest `rallies/*.rally` by modified time; `device.txt` (model,
    OS and version, processor name and count, video adapter, screen size and scale, locale,
    `BuildInfo.label()`, beta flag, date); `play_log.jsonl` and `profile.cfg` (PlayerProfile paths).
  - `static var root := "user://"` like PlayerProfile.root. Files are streamed in 64 KB chunks, the log is
    read line by line. A failed write deletes the half-made zip and returns the error in words.
  - Records `proc.beta_report` with PerfMonitor once per button press (no per-frame work at all).
- The screen: words in one `WORDS` const block. Heading "Send report", the consent line, a result area,
  MAKE REPORT (primary, docked at the bottom) and a quiet Back below it. After a report: "Saved
  report-....zip (N KB)." and the Files app share instructions. A failure reads "Could not make the report:
  <reason>" in coral. Sized in points of a 375 pt phone (1 pt = viewport width / 375), inside the safe area.
  Back, ESC and pause_controller's back (via the title's `_overlay`) close it through `_on_close()`.
- `project.godot`: `[debug] file_logging/enable_file_logging=true` (nothing else).
- `export_presets.cfg`: preset.0 "iPhone" unchanged. New preset.1 "iPhone Beta": same bundle id, version
  0.3.28 (31), options and filters, `custom_features="beta"`, `user_data/accessible_from_files_app=true`,
  `user_data/accessible_from_itunes_sharing=true`, `runnable=false`, `ITSAppUsesNonExemptEncryption` kept.
- `tools/beta_report_test.gd`: 70 checks (report contents, dedup, rally choice, pruning, empty case,
  layout at 720x1280 and 375x667, MAKE REPORT, failure text, `_on_close`, ESC). `-- --beta --live` runs the
  windowed Mac check (title, then the overlay over it, one real report).

## Files

scripts/ui/beta_report.gd (+ .uid), tools/beta_report_test.gd (+ .uid), project.godot, export_presets.cfg,
docs/swarm/packages/s1-beta-report.md, docs/BENCH_LOG.md (bench entry, see Outside my files).

## Checks

- Smoke `--headless --quit-after 600`: only "ERROR: 2 resources still in use at exit" (baseline).
- `tools/beta_report_test.gd --fixed-fps 60 -- --mobile-runtime`: 70 checks, 0 failed, exit 0 (an
  "ObjectDB instances leaked" warning at exit is an AudioStreamWAV from the SFX autoload, not this screen).
- rule_tests 22/0, fault_tests 62/0 (1 known gap), flight_tests 22/0, player_profile_tests 36/36,
  pause_menu_test 149/0, body_hit_fx 16/0, digital_scoreboard 7/0, phone_shot_panel 24/0,
  autopose_handles 54/0 (its one baseline script error), backhand_serve, bert, pair_positioning, shot_style
  exit 0; human_shot_choice_tests 1 failure = the baseline "tap/hold boundary at 0.18 s".
- Bench `s1br_off` (60 s, seed 1, Easy, under the lock): 0 script errors, `pose_diff` against
  `bench_swarm_base` IDENTICAL within 1.00 mm, points 3 / serves 4 as the base. Verdict written.
- Export check (scratch copy of this worktree in the scratchpad with the team id set, since the committed
  presets have an empty team id and Godot refuses: "App Store Team ID not specified"):
  `--export-release "iPhone Beta"` Info.plist has `LSSupportsOpeningDocumentsInPlace` true and
  `UIFileSharingEnabled` true; `--export-release "iPhone"` has both false. Both keep
  `ITSAppUsesNonExemptEncryption` false. The beta pck carries `_custom_features` "beta"; the iPhone pck has
  none. Scratch copy deleted afterwards.
- Windowed check (lock held, `-s tools/beta_report_test.gd -- --beta --live`): title loads, Send report
  opens over it, MAKE REPORT wrote
  `~/Library/Application Support/Godot/app_userdata/Pickleball Game/reports/report-20261127-022911.zip`,
  781 bytes: errors.txt ("5 log file(s) ... no errors"), device.txt (Mac17,2, macOS 26.6.2, Apple M5 x10,
  build 0.3.28 (31), beta: true), play_log.jsonl, profile.cfg. No perf.jsonl or rallies there: on the Mac
  from source PerfMonitor writes res://logs/perf.jsonl and the dev user dir had no rallies. Exit 0, no script
  errors.
- `proc.beta_report`: recorded once per press; the screen adds nothing per frame. The bench does not open it,
  so `perf_report.py` has no sample; the build took well under a frame for the small Mac report.

## Not checked

- On the phone: the Files app folder, press-and-hold Share, and a real report with perf logs and rallies.
- The title's Send report button: built by s1-title-beta1 (same wave), not on this branch. The live check
  opens the overlay the same way the title will.
- Full Xcode build of the exported beta project: the export logs "_export_additional_assets" errors because
  `native/bin/libgodot-cpp.ios.xcframework` is not in git (it exists in the main checkout); both presets hit
  it equally, it is not from this package.

## Decisions

- Rallies go into the zip under `rallies/`: keeps the zip root readable and the names (unix times) intact.
- `errors.txt` and `device.txt` are always present, so an empty phone still gives a useful zip (the brief's
  "still makes a zip with device.txt" case holds 2 entries).
- Rotated perf copies (`perf.N.jsonl`) are all included: the crash or hot match is often in an earlier launch.
- `errors.txt` keeps the first `at:` line under each error: the message alone rarely names the script.
- `preset.1` is `runnable=false`: Godot allows one runnable preset per platform, and one-click deploy should
  stay the developer's own build.
- Sizes use the narrowest iPhone (375 pt): 15 pt pixel buttons (27 canvas units), 16 pt body, 52 pt tall
  targets, so every phone passes 14 pt and 44 pt.
- PerfMonitor is found by node path, not the autoload name: tool scripts compile the screen before
  autoloads exist ("Identifier not found: PerfMonitor").

## Plan corrections

- Item 4 export: `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` come from Godot's own
  options `user_data/accessible_from_itunes_sharing` and `user_data/accessible_from_files_app`, not from
  `additional_plist_content`; adding them there would duplicate the keys. They are on only in the new
  "iPhone Beta" preset, which keeps file sharing to beta builds as Stage 3 asks.
- Item 1: the `beta` feature is set by a committed preset "iPhone Beta" (`custom_features="beta"`), not a
  scratch export copy; preset "iPhone" keeps the developer's own builds (Pose Studio, no file sharing).
- Item 4 needs `debug/file_logging/enable_file_logging=true` (off on mobile by default), or the report has
  no errors to read. Now on in project.godot.

## Hand-off

1. Export "iPhone Beta" from the main checkout (it has `libgodot-cpp.ios.xcframework`), with
   `application/app_store_team_id` set in the scratch copy as usual, build and install on the phone.
2. Play one match, open Send report from the title, press MAKE REPORT. Then Files app › On My iPhone ›
   Pixel Pickleball › reports: the zip should be there; press and hold, Share (AirDrop to the Mac), unzip and
   check it holds perf.jsonl, errors.txt, rallies/, device.txt, play_log.jsonl, profile.cfg.
3. Check the developer "iPhone" build does not show its folder in the Files app.
4. The project name ("Pickleball Game" in project.godot) and the bundle id stay a person's decision before the
   first upload; the Mac user dir name follows the project name.
5. Note: the exported Info.plist carries `ITSAppUsesNonExemptEncryption` twice (Godot writes it, and
   `additional_plist_content` adds it again), in both presets as before; harmless, could be dropped from
   `additional_plist_content` if App Store Connect complains.

## Outside my files

- `docs/BENCH_LOG.md`: the `s1br_off` entry `tools/bench.sh` appends, with its Verdict (bench rules require it).
