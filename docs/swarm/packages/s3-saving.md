# Package s3-saving (Stage 3, "Saving first")

Branch `swarm/s3-saving`. A local save store with a version number, a backup copy and a checksum;
the player profile moved onto it (profile.json, format 2) with a one-time migration from the
Stage 1 profile.cfg; Game Center and iCloud behind one small interface with a local stand-in;
file sharing locked to beta builds by a test. No screens, no gameplay change.

## Built

- `scripts/save/save_store.gd` (RefCounted, static, no class_name). Envelope
  `{"format":"pixel-pickleball-save","version":V,"saved_unix":int,"build":BuildInfo.BUILD,"checksum":hex,"data":...}`.
  `data` is `JSON.from_native(data)`, so ints stay ints, floats stay floats, Vector2 stays Vector2.
  Checksum = SHA-256 of a fixed salt + the sorted-key JSON of the stored data (normalised through
  one parse, so it is the same before writing and after reading).
  `write(path, data, version)`: `<path>.tmp`, read back to verify, the current main copied to
  `<path>.bak` only when it verifies, then the tmp renamed over the main; false on any failure.
  `read(path, version)` -> `{ok, data, version, source, problem, envelope}`: main first; a main that
  fails parse or checksum is copied to `<path>.bad` (latest only) and the backup is tried; both bad
  -> ok false, source none. A newer version reads its data and marks `newer_version`. A leftover
  .tmp is never read. Also `make_envelope`, `write_envelope`, `verify_envelope`, `decode`,
  `games_played`, and the conflict rule `pick_copy(a, b)` (more `progress.records.games` wins;
  tie -> newer `saved_unix`; a copy that does not verify loses).
- `scripts/player_profile.gd` (built on, not forked): profile values, founder record and progress in
  `root + "profile.json"` at `FORMAT_VERSION 2`; play log lines keep `v = PLAY_LOG_VERSION 1`.
  Every Stage 1 function and signature kept (`start_session`, `get_value`, `set_value`,
  `heard_from_answered`, `record_heard_from`, `append_play`, `read_play_log`, `profile_path`,
  `play_log_path`, `_writes_allowed`, `HEARD_FROM`, `SECTION`, the session statics).
  New: `get_progress()`, `save_progress(progress) -> bool`, `save_problem()`, `profile_json_path()`,
  `get_founder()`, `migrate(data, from_version)`, `drop_cache()`.
  Loaded data cached in a static, reloaded when `root` changes or profile.json's modified time
  changes (one stat, no read). Migration: profile.json missing and profile.cfg present -> read once,
  written as profile.json v2, profile.cfg left untouched. A v1 envelope goes through the same
  `migrate()` and is rewritten as v2 (the v1 copy stays as the .bak).
  Restore order: main -> backup -> cloud copy (only when its checksum verifies). Each restore
  appends one `{"event":"save_restored","from":"backup"|"cloud","problem":...}` line and repairs
  profile.json. When the local copy is fine and a cloud backend holds a copy, `pick_copy` decides.
  Both local copies bad and no verified cloud copy on a Stage 1 phone: profile.cfg is migrated
  again (`from: "profile_cfg"`). The migration saves twice, so profile.json.bak exists at once.
  A newer_version file is read but never saved over (`save_progress`, `set_value`, founder all refuse).
- Path override: `root` starts from the user arg `--profile-root=user://...` or the environment
  variable `PIXEL_PROFILE_ROOT=user://...` (anything not starting with `user://` is ignored); tests
  still set `PlayerProfile.root`. Every later package's windowed check runs:

  `PIXEL_PROFILE_ROOT=user://swarm_test/windowed/ tools/run_mac.sh`

- `scripts/save/cloud_save.gd`: `CloudSave.backend()` returns an object with `kind()`
  ("none" | "standin" | "ios_plugin"), `available()`, `signed_in()`, `push(envelope)`, `pull()`,
  `submit_score(board_id, value)`, `report_achievement(id, percent)`. Default "none" (no-ops) unless
  `Engine.has_singleton` finds a name in `PLUGIN_SINGLETONS = ["PixelCloud"]`; the `PluginBackend`
  class comment names the methods the plugin must expose. `use_standin(folder)` / `clear_standin()`
  keep the envelope in `<folder>/cloud_save.json` (scores and achievements in `events`). No network.
  `PlayerProfile` pushes every saved envelope when the backend is available.
- `scripts/ui/beta_report.gd`: also packs profile.json, profile.json.bak and profile.json.bad when
  present (profile.cfg kept).
- `tools/export_presets_test.gd`: fails if "iPhone" shares files (Files app or iTunes), if
  "iPhone Beta" lacks the `beta` custom feature, or if bundle ids differ; prints game_center.
- `tools/save_store_tests.gd` (75 checks), `tools/player_profile_tests.gd` (now on profile.json,
  42 checks, build-number check kept), `tools/beta_report_test.gd` (save files in the zip, the .tmp not).

## Files

scripts/save/save_store.gd (+ .uid), scripts/save/cloud_save.gd (+ .uid), scripts/player_profile.gd,
scripts/ui/beta_report.gd, tools/save_store_tests.gd (+ .uid), tools/export_presets_test.gd (+ .uid),
tools/player_profile_tests.gd, tools/beta_report_test.gd, docs/swarm/packages/s3-saving.md.
Outside the list: tools/title_screen_test.gd, docs/BENCH_LOG.md (see "Outside my files").
export_presets.cfg and project.godot: no change, as expected.

## Checks

| Command | Result |
|---|---|
| Smoke `--headless --path . --quit-after 600 \| grep -iE "script error\|parse error\|error:"` | only `ERROR: 2 resources still in use at exit` (baseline); the real profile.cfg / play_log.jsonl mtimes unchanged across the run |
| `-s tools/save_store_tests.gd` | 75/75 PASS, exit 0; `user://swarm_test/s3-saving/` removed |
| `-s tools/player_profile_tests.gd` | 42/42 PASS, exit 0 |
| `-s tools/export_presets_test.gd` | 7/7 PASS, exit 0; prints game_center=false on both presets, Beta shares files (true/true) |
| `--fixed-fps 60 -s tools/beta_report_test.gd -- --mobile-runtime` (and with `--beta`) | 70 checks, 0 failed, exit 0 (both) |
| `--fixed-fps 60 -s tools/title_screen_test.gd -- --mobile-runtime` | 330 PASS, 0 FAIL, exit 0 (baseline 2 resources line) |
| `--fixed-fps 60 -s tools/controls_lesson_test.gd -- --mobile-runtime` | 137 checks, 0 failed, exit 0 |
| `--fixed-fps 60 -s tools/open_play_screens_test.gd -- --mobile-runtime` | 185 PASS, 0 FAIL, exit 0 (3 resources line, as its baseline) |
| `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime` | 0 FAIL, exit 0 |
| `-s tools/rule_tests.gd` / `fault_tests.gd` / `flight_tests.gd` | 22/0, 62/0 (1 known gap), 22/0, exit 0 |
| `-s tools/real_speed_tests.gd` | 52/52, exit 0 |
| `-s tools/human_shot_choice_tests.gd` / `autopose_handles_tests.gd` | baseline only: the one tap/hold 0.18 s failure / the studio_viewport script error, passes |
| `OBJ=... WHY=... with_lock.sh tools/bench.sh s3saving_off 60` + `pose_diff.py bench_swarm_base vs bench_s3saving_off` | IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base; scoped tick 2.64 ms (budget 3, OK; base 2.66), worst tick mean 7.2 / p90 8.7 ms (over 6, as the base). Verdict filled in docs/BENCH_LOG.md |
| Windowed: `with_lock.sh bash -c 'PIXEL_PROFILE_ROOT=user://swarm_test/windowed/ tools/run_mac.sh; sleep 25; pkill ...; tools/game_errors.sh'` | game_errors: one benign physics-interpolation warning (menu ball camera), no errors. Real profile.cfg mtime 1795717524 and play_log.jsonl 1795727531 before = after; `swarm_test/windowed/` got profile.json (517 B, v2) and play_log.jsonl (one session line) |

proc.* cost: no new screen; the only timed path is the existing `proc.beta_report` (one sample per
MAKE REPORT press), not measured here.

## Not checked

- Anything on a phone: atomic rename and the Files-app view on iOS, a real reinstall, iCloud and
  Game Center (no plugin exists yet).
- The `PluginBackend` class against a real singleton (only its "absent" path runs here).
- A full disk mid-write (the read-back check covers a short file; not forced in a test).

## Decisions

- Data stored through `JSON.from_native` (text like `"i:5"`), not plain JSON. Reason: exact types
  back (ints, floats, Vectors) without per-key typed reads; a hand edit is still possible and is
  caught by the checksum anyway.
- `saved_unix`, `build` and `version` are outside the checksum. Reason: they describe the copy, not
  the progress; the checksum guards the data that matters, as the brief's formula says.
- `write` reads the tmp back before the rename. Reason: a full phone can leave a short file without
  an error, and that must never replace a good main.
- After a backup or cloud restore the main file is rewritten at once. Reason: otherwise every launch
  logs another save_restored until the next save.
- The conflict rule also runs at load when the local copy is fine and a backend holds a copy.
  Reason: that is the only time two copies meet (another phone); with backend "none" it never runs.
- `drop_cache()`, not `reload()`. Reason: `PlayerProfile.reload()` on a preloaded script calls the
  engine's `Script.reload()` and resets every static (root back to user://), found by the test.
- Cache keyed on root and profile.json's modified time. Reason: tests (and other packages' tests)
  that wipe their folder mid-run get a fresh profile without knowing about the cache.
- `_writes_allowed()` is also false on the real `user://` root in a headless run. Reason: the smoke
  check runs the title as a real main loop and was writing session lines into this Mac's play log
  (every agent's smoke did, since Stage 1), and with this package would migrate the real profile.cfg;
  a phone is never headless.
- One plugin singleton name, `PixelCloud`, for both Game Center and iCloud. Reason: one interface on
  the game side means one binding on the native side; the old godot-ios-plugins GameCenter/ICloud
  singletons use an async event queue this interface does not speak.
- `pull()` must answer from the plugin's own cache. Reason: the profile loads synchronously on the
  title; waiting on iCloud there would stall the menu.

## Plan corrections

- Stage 1 already keeps file sharing to beta builds: export_presets.cfg preset "iPhone" has
  `user_data/accessible_from_files_app=false` and `accessible_from_itunes_sharing=false`, "iPhone
  Beta" has both true. Stage 3 only locks it with `tools/export_presets_test.gd`.
- Smoke checks were writing to the developer's real play log (Stage 1 behaviour, `_writes_allowed`
  only blocked `-s` tool scripts and `--autoplay`); headless runs are now blocked too.

## Hand-off (what a person must do)

1. **iOS plugin.** Write or adopt an iOS plugin (GDExtension or Godot iOS plugin) that registers an
   Engine singleton named `PixelCloud` with: `is_available() -> bool`, `is_signed_in() -> bool`
   (Game Center player authenticated), `push_save(text: String) -> bool` (store the envelope text in
   iCloud key-value storage or a ubiquity container file), `pull_save() -> String` (the last envelope
   text held locally by the plugin, "" if none, no waiting), `submit_score(board: String, value: float)`,
   `report_achievement(id: String, percent: float)`. It binds in `scripts/save/cloud_save.gd`
   (`PluginBackend`); add it to the iOS export plugins list in export_presets.cfg.
2. **Entitlements.** In export_presets.cfg set `entitlements/game_center=true` on the presets that
   ship it; add the iCloud entitlement (key-value store and/or iCloud Documents) through the plugin's
   .gdip / Xcode capabilities; regenerate the provisioning profiles.
3. **Apple setup.** In the Apple Developer portal enable Game Center and iCloud for bundle id
   `com.arjomagno.arjostylepickleball.ios`, create the iCloud container (e.g.
   `iCloud.com.arjomagno.arjostylepickleball`), and in App Store Connect create the leaderboards and
   achievements whose ids the game will send.
4. **Phone reinstall check** (beta build with the plugin): play 2 matches, check profile.json in the
   Files app, delete the app, reinstall, open it: progress is back and the Send report zip's
   play_log.jsonl has `"event":"save_restored","from":"cloud"`.
5. **Hand-edit check** (beta build, no plugin needed): Files app > On My iPhone > Pixel Pickleball,
   edit one value in profile.json (e.g. a `"i:1"` to `"i:9"`), reopen the game: the old values are
   back (from profile.json.bak), a profile.json.bad holds the edited file, and the play log has
   `"event":"save_restored","from":"backup","problem":"checksum"`.

## Review fixes

1. **Blocking, real: a migrated Stage 1 tester had no backup, so a hand-edit lost the founder
   record.** Confirmed in the code: `_load` migrated profile.cfg with one `_save()`, and
   `SaveStore.write` only makes a `.bak` on the second write; a tester whose founder record and
   heard_from already exist never saves again, so after a hand-edit both copies were bad, `_load`
   took the "nothing usable" path without looking at profile.cfg, and the next `start_session`
   wrote a new founder record (first_played now, build 31). Fixed both ways the reviewer named, in
   `scripts/player_profile.gd`:
   - `_from_cfg()`: the migration saves twice, so the migrated copy is also profile.json.bak at once.
   - When profile.json and its backup are both unusable and no verified cloud copy exists, but
     profile.cfg is on disk, profile.cfg is migrated again and one play-log line
     `{"event":"save_restored","from":"profile_cfg","problem":...}` is added. A verified cloud copy
     still wins over profile.cfg (it was written after the migration, so it is never older).
   Test `_profile_migrated_damage` in `tools/save_store_tests.gd` plays the reviewer's probe:
   cfg with first_played 1763000000 / build 30, `start_session`, the .bak exists, a hand-edit of
   first_build (checksum) -> founder and heard_from back from the backup; then both copies damaged
   -> profile.cfg migrated again, founder intact, `save_restored` from `profile_cfg`, main and
   backup repaired, the next `start_session` keeps the founder record.
   Decision: the re-migration's `from` value is `"profile_cfg"` (the brief names only backup and
   cloud; this third source is new and kept distinct in the play log).

Checks rerun after the fix:

| Command | Result |
|---|---|
| Smoke | only `ERROR: 2 resources still in use at exit` (baseline) |
| `-s tools/save_store_tests.gd` | 83/83 PASS, exit 0 (75 before + 8 new) |
| `-s tools/player_profile_tests.gd` / `export_presets_test.gd` | 42/42, 7/7, exit 0 |
| `-s tools/rule_tests.gd` / `fault_tests.gd` / `flight_tests.gd` | 22/0, 62/0 (1 known gap), 22/0, exit 0 |
| `--fixed-fps 60 -- --mobile-runtime`: title_screen, controls_lesson (137/0), beta_report (70/0, also `--beta`), open_play_screens, pause_menu | 0 FAIL, exit 0, baseline resource lines only |
| `with_lock.sh tools/bench.sh s3savingfix_off 60` + pose_diff vs bench_swarm_base | IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s; scoped tick 2.67 ms (budget 3, OK), worst tick mean 8.2 / p90 9.0 ms (over 6, as the base). Verdict in docs/BENCH_LOG.md |

Not rerun: the windowed check (the fix only changes a damaged-file path the window never meets).
The real profile.cfg mtime stayed 1795717524 across these runs and no real profile.json appeared;
the real play_log.jsonl mtime moved from 1795727531 (first pass) to 1795727933 before this fix
started, i.e. from another session on this Mac, not from these runs.

## Outside my files

- `tools/title_screen_test.gd`: `_cfg_value()` read profile.cfg directly; it now reads back through
  `PlayerProfile.drop_cache()` + `get_value()` (profile.json), and two labels say profile.json.
  Needed because the answer is no longer written to profile.cfg.
- `docs/BENCH_LOG.md`: the `s3saving_off` entry `tools/bench.sh` appends, with its verdict.
- This Mac's real user dir: my first smoke run (before the headless guard) migrated the real
  profile.cfg into a new `profile.json` there; I deleted that profile.json (it was mine). profile.cfg
  was never touched. One `session` line from that smoke may sit in the real play_log.jsonl, like
  every earlier agent smoke run. `swarm_test/windowed/` is left in place for later packages.
