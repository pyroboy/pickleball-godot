# s5-foundation

Stage 5 "Launch", wave 1: the shared Settings keys and rows, the opt-in local play record
(analytics), the player's name store, the support / privacy constants and three draft documents.
No class_name anywhere: preload by path.

## Built

- **Settings keys** (`scripts/ui/settings.gd` DEFAULTS, after the Stage 4 key):
  - `"gameplay.left_handed": false`: on = move stick on the right, HIT pad on the left (read by
    `scripts/ui/mobile_controls.gd`, package s5-accessibility). Gameplay section, so benches and
    `--pin-settings` pin it: `tools/bench.sh SETS=gameplay.left_handed=true` works (checked). A
    non-bool saved value reads false.
  - `"video.team_colours": 0`: 0 Classic (today), 1 Colour-blind safe (read by
    `UiTheme.team_colour`, s5-accessibility). In `INT_CHOICES` with count 2: anything but 0 / 1 reads 0.
- **Rows** (`scripts/ui/settings_panel.gd`, words in `S5_WORDS`):
  - Gameplay: `_checkbox_row(.., "Left-handed controls", "gameplay.left_handed")` right after
    "Vibrate when release is ready", with the muted note `S5LeftHandedNote` "Move stick on the
    right, HIT on the left" right under it.
  - Video: `_option_row(.., "Team colours", "video.team_colours", ["Classic", "Colour-blind safe"])`
    at the end of the tab.
  - **About**: a section (`VBoxContainer` "About") at the end of the Gameplay tab: title, version
    line "Pixel Pickleball 0.3.28 (31)" (`BuildInfo.label()`), "Keep a play record" switch bound to
    Analytics (`AboutRecordToggle`, not a Settings key), muted "Stays on this phone. Sent only if you
    press Send report.", the line count ("n lines" / "1 line"), SEE (opens the play record view) and
    DELETE (first tap turns it into CONFIRM and the count line into "Tap CONFIRM to delete n lines.";
    the second tap deletes the file; disabled while there are 0 lines). Support and privacy lines
    (`AboutSupport`, `AboutPrivacy`) from LaunchInfo, hidden while their constant is "". Plain text:
    no link, no `OS.shell_open`, no network.
- **`scripts/launch_info.gd`**: `SUPPORT_CONTACT := ""`, `PRIVACY_POLICY_URL := ""` (each commented
  "a person fills this in before launch (hand-off)"), `WORDS` {support "Help and feedback: %s",
  privacy "Privacy policy: %s"}, `support_line()`, `privacy_line()` ("" while unset), and
  `line_for(template, value)` (the set case, for tests).
- **`scripts/progress/player_name.gd`**: `KEY "player_name"`, `MAX_LENGTH 12`, `sanitize()` (drops
  control characters and anything outside A-Z a-z, Latin-1 letters except × ÷, Latin Extended-A,
  0-9, space and - ' . _; collapses inner spaces; strips; cuts to 12 and strips again), `saved()`
  ("" when none; sanitised again on read, so a hand edit or a non-string reads safely),
  `has_name()`, `save(text)` (stores sanitize(text) via PlayerProfile.set_value, returns it; "" for a
  blank result or when nothing could be saved, e.g. under the bench), `shown(fallback := "You")`.
- **`scripts/save/analytics.gd`** (opt-in, local only): consent in profile.json
  `PlayerProfile.set_value("analytics", {version 1, asked, on, since})`, default not asked and off.
  API: `asked()`, `enabled()` (version 1 and on == true), `set_opt_in(on)` (marks asked; on keeps an
  earlier `since`; off deletes the file), `note(line)`, `path()` (= PlayerProfile.root +
  "analytics.jsonl"), `lines(limit := 200)` (the newest `limit`, oldest first), `line_count()`,
  `delete_all()`. `note()` writes only when `enabled()` and `PlayerProfile._writes_allowed()`.
  `EVENTS` = session, match, lesson, heard_from, rules_lesson; `FIELDS` = event, date, unix, build,
  mode, result, ended, minutes, format, steps, seconds, answer; plus `day` = whole days since
  founder.first_played. Only plain values kept (no arrays / dictionaries). Missing date / unix /
  build are filled in for a direct `note()` call.
  - Hook: `PlayerProfile.append_play` calls `_analytics().note(line)` after the play-log line is
    written; `_analytics()` loads `res://scripts/save/analytics.gd` once into a static var, so the two
    files do not preload each other. The play log itself is unchanged.
- **`scripts/ui/analytics_view.gd`**: full-screen CanvasLayer (layer 102) listing the record in plain
  words, newest first ("2026-11-27 10:00 · day 3 / Played a game, doubles, won, to 11, 5.0 min"),
  in a ScrollContainer, Back docked at the bottom; "Nothing kept yet." when empty. Words in `WORDS`.
  Built once; no `_process`. Close contract as SettingsPanel's overlays: `_on_close()` calls the
  "on_close" meta once, then frees; ESC closes it and not Settings (checked). SettingsPanel adds it
  as its own child.
- **`scripts/ui/beta_report.gd`**: `analytics.jsonl` goes into the zip when it exists and the player
  opted in. `WORDS.consent_record` "It also holds your play record, because you keep one." is
  appended to the consent line while the record is on (`consent_text()`).
  - Fixed on the way (my file): the report name after a pruned report could reuse a low number
    (`report-…_2.zip` after `_7` was kept) and the plain sort put `_10` before `_2`; either way more
    than ten reports in one second pruned the newest one at once. Now the number goes past every
    one used that second and pruning sorts in natural order.
- **Drafts** (each starts with DRAFT, not legal advice, a person reviews):
  `docs/PRIVACY_POLICY_DRAFT.md`, `docs/APP_PRIVACY_LABELS_DRAFT.md`, `docs/AGE_RATING_DRAFT.md`.

## Files

- scripts/ui/settings.gd, scripts/ui/settings_panel.gd, scripts/player_profile.gd, scripts/ui/beta_report.gd (changed)
- scripts/launch_info.gd, scripts/progress/player_name.gd, scripts/save/analytics.gd, scripts/ui/analytics_view.gd (new, with .uid)
- tools/analytics_tests.gd, tools/player_name_tests.gd, tools/settings_s5_test.gd (new, with .uid)
- tools/settings_keys_test.gd, tools/player_profile_tests.gd, tools/beta_report_test.gd (extended)
- docs/PRIVACY_POLICY_DRAFT.md, docs/APP_PRIVACY_LABELS_DRAFT.md, docs/AGE_RATING_DRAFT.md (new)
- docs/BENCH_LOG.md (two entries with verdicts), docs/swarm/packages/s5-foundation.md (this note)

## Checks (command and result)

`G=.../toolchain/Godot.app/Contents/MacOS/Godot`, all in the worktree.

- `"$G" --headless --path . --import`: no errors.
- Smoke `"$G" --headless --path . --quit-after 600`: baseline line only ("2 resources still in use at exit").
- Smoke `... --quit-after 600 -- --mobile-runtime --beta`: baseline line only.
- `-s tools/analytics_tests.gd`: 34 checks, 0 failed (off by default, nothing written while off,
  whitelist, unknown events dropped, day = 3, no write or delete under autoplay, off deletes,
  delete_all, append_play mirrors, no network or browser call in the four new scripts).
- `-s tools/player_name_tests.gd`: 31 checks, 0 failed (emoji, control chars, 30 chars, spaces,
  accents, Cyrillic dropped; save / shown / has_name; profile.json round trip; hand edit; autoplay).
- `--fixed-fps 60 -s tools/settings_s5_test.gd -- --mobile-runtime`: 131 checks, 0 failed at 720x1280
  and 375x667 (rows found, inside viewport / safe area / scroller, targets >= 44 pt, text >= 14 pt,
  captions fit; record on, 3 lines, SEE view newest first with Back docked, ESC and Back close it,
  DELETE twice removes the file, off deletes; support / privacy hidden; settings.cfg untouched).
- `-s tools/settings_keys_test.gd -- --mobile-runtime`: 193 checks, 0 failed (two new keys, defaults,
  INT_CHOICES, bad values, `--set=gameplay.left_handed=true` pin in the child run).
- `-s tools/player_profile_tests.gd`: 46/46 (hook: off writes nothing, on mirrors whitelisted fields,
  play log line unchanged, off deletes).
- `--fixed-fps 60 -s tools/beta_report_test.gd -- --mobile-runtime`: 76 checks, 0 failed (record off
  stays out, on is in the zip with its content, consent sentence; the existing checks unchanged).
- `rule_tests` 0 failed; `fault_tests` 62 checks, 0 failed, 1 known gap (as before); `flight_tests`
  0 failed; `pause_menu_test -- --mobile-runtime` exit 0; `title_screen_test` exit 0;
  `court_home_test` exit 0; `rating_brand_test` exit 0; `human_shot_choice_tests` 9 checks, 1 failed
  (the baseline "tap/hold boundary at 0.18 s of a 0.45 s charge" only).
- Bench off (team lock): `OBJ=... WHY=... with_lock.sh tools/bench.sh s5found_off 60`: 0 script errors,
  points 3 / serves 4 / rally 7.0 s; `pose_diff` vs the swarm reference: **IDENTICAL within 1.00 mm**.
  Scoped tick 2.69 ms (budget 3, OK); worst tick mean 7.5 / p90 8.4 ms (over 6, as on the base).
  This load of the match is also the compile check.
- Bench on: `SETS=gameplay.left_handed=true ... tools/bench.sh s5found_on 60`: IDENTICAL within
  1.00 mm, 0 script errors, nothing moved (hits, misses, faults, rally length as the base); scoped
  tick 2.74 ms. Both verdicts filled in docs/BENCH_LOG.md.
- Windowed check (team lock, `PIXEL_PROFILE_ROOT=user://swarm_test/windowed/`): `tools/game_errors.sh`
  shows one physics-interpolation camera warning from the title's menu ball ("possibly benign"),
  no errors.
- proc.* cost: none recorded. The play record view builds once when SEE is pressed and has no
  per-frame work; Settings rows add no per-frame work.

## Not checked

- On a phone: the About section's look and the Settings scroll length on a real iPhone; the Files
  app view of analytics.jsonl in a beta build.
- The windowed check opened the title only; I did not tap through Settings in the window (the
  headless screen test drives it).
- The switch-on behaviour of `gameplay.left_handed` and `video.team_colours`: no code in this
  package reads them (s5-accessibility does). The on bench only proves the pin is harmless.
- Whether the draft answers match Apple's questionnaire as it stands on the day of filing.

## Decisions

- About is a section at the end of the Gameplay tab, not a fifth tab. Reason: measured at 720x1280 and 375x667, the four tabs already use 606 of the 608-unit tab bar and an "About" caption needs 123 more.
- The left-handed row sits right after "Vibrate when release is ready". Reason: it sits with the other touch-control rows.
- Team colours is the last Video row. Reason: Video lists display options in no strict order and the end keeps the existing order intact for older tests.
- `answer` is in the analytics field whitelist. Reason: heard_from is a whitelisted event and its only content is the channel word; without it the line says nothing.
- Analytics lines carry no `v` field. Reason: the brief's field list has none; the consent record carries the version.
- `lines()` returns oldest first; the view reverses. Reason: file order is what a reader of the jsonl expects; the screen shows newest first.
- `delete_all()` refuses (returns false) under the bench or on the real user:// from a tool script. Reason: the same rule as every other write; a tool must never delete a player's data.
- Turning the record on again keeps its first `since`. Reason: `since` answers "since when do we have lines".
- DELETE does not turn the record off. Reason: the brief keeps them separate; turning it off already deletes.
- DELETE's confirm caption is "CONFIRM" with the count line explaining. Reason: a longer pixel caption does not fit the half-width button at 375 pt.
- `PlayerName.save` returns "" when the write did not happen (bench, real profile from a tool). Reason: callers should not show a name that was not saved.
- Letters outside Latin (Cyrillic, CJK) are dropped by sanitize. Reason: the brief's list is Latin letters with accents; the pixel font draws Latin only.
- LaunchInfo gained `line_for()`. Reason: the constants are "" in this build, so the visible case can only be tested through a helper.
- The beta_report pruning fix. Reason: the new zip test makes more than ten reports in one second and the newest was deleted; it is my file and a real (if rare) data loss.

## Plan corrections

- None to the plan text. Code-level for other packages: s5-first-match logs its lesson with
  `PlayerProfile.append_play({"event": "rules_lesson", ...})`; the mirror into the play record is
  automatic, so it must not also call `Analytics.note` (that would write the line twice). Fields
  kept for it: steps, seconds, result (and the always-kept date, unix, build, day).

## Hand-off

- Fill in `scripts/launch_info.gd` `SUPPORT_CONTACT` (an email address or page you will answer) and
  `PRIVACY_POLICY_URL` before launch; the About lines appear by themselves.
- Review `docs/PRIVACY_POLICY_DRAFT.md`, fill [DEVELOPER], [DATE], [SUPPORT_CONTACT], host it at a
  public address, and enter that address in App Store Connect and in `PRIVACY_POLICY_URL`.
- App Store Connect › App Privacy: answer from `docs/APP_PRIVACY_LABELS_DRAFT.md` (Data Not
  Collected for this build); open the exported Xcode project and check `PrivacyInfo.xcprivacy`
  (tracking false, required-reason APIs listed).
- App Store Connect › Age Rating: answer from `docs/AGE_RATING_DRAFT.md` (proposed 4+); decide
  whether to choose the Kids category (not proposed).
- Confirm on a phone that the developer Pose Studio link (`--pose-studio=`, 127.0.0.1) cannot start
  in the release build.

## Outside my files

- docs/BENCH_LOG.md: the bench script appended two entries; verdicts filled in.
