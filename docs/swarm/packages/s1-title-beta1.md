# Package s1-title-beta1 (Stage 1, wave 2)

Branch `swarm/s1-title-beta1`. Stage 1 item 2 (layout rows), the screen side of items 1 and 3 (BETA
tag, founder note, version line, the first-launch question) and the menu entries to the controls
lesson and Send report.

## Built

- `scripts/ui/title_screen.gd` rebuilt as rows in the existing scroller, top to bottom: title art;
  BETA pill under it (gold plate, dark "BETA" in the pixel font; beta only); founder note (two lines,
  beta only); PLAY DOUBLES (`UiTheme.make_primary`) with "You + AI partner vs 2 AI" / "Casual ·
  slow-motion aiming" under it; Singles | Practice (HBox, equal widths); Controls lesson | Settings
  (`make_quiet(BLUE)`); Send report (beta only, `make_quiet(GOLD)`, opens `beta_report.gd` in
  `_overlay`, loaded at press time); Pose Studio only when `mobile_runtime and not beta_build`; status
  label, progress bar, version line `BuildInfo.label()` (+ " beta").
- Every button goes through `_button()` into `_buttons` (loading disables them), pixel font, centred.
- New mode `start_match("lesson")`: sets tree meta `controls_lesson` true and loads like singles
  (`local_doubles` false). Every other mode and `_fail` remove the meta.
- Removed: `_toggle_controls`, the Topspin/Slice Controls paragraph (`_hint`), the
  `_guard_controls_reflow` guard and `_dispatch_title_action` (only the old Controls toggle used them),
  the ">" focus marker (`_mark_button`).
- `_fit_content` sizes for the rows (portrait canvas units; 1 pt = 1.92 units on a 375 pt phone):
  buttons 88 (45.8 pt), PLAY DOUBLES 104, body text 28 (14.6 pt; the status line was 26), button fonts
  45 / 36 / 27 (PLAY DOUBLES / Singles, Practice / quiet rows), BETA 27. Landscape (Mac windows only)
  uses about half.
- All title words, loading and failure messages included, in one `const WORDS` block at the top.
- `scripts/ui/first_launch.gd` (new CanvasLayer, SettingsPanel contract, own `WORDS` / `ANSWERS`
  block): on a profile without `heard_from` it asks "Where did you hear about Pixel Pickleball?" with
  A friend, A club or group chat, A creator, A social video, Other, and a quiet Skip ("skipped"). One
  tap calls `PlayerProfile.record_heard_from` (profile.cfg + play_log.jsonl). Then, if `lesson_done`
  and `lesson_offer_seen` are both false: "New here? Learn the controls in a short first match."
  [Start the lesson] -> `start_match("lesson")`, [I know the controls] -> `lesson_offer_seen`.
  The title calls `PlayerProfile.start_session()` in `_ready` and opens the overlay deferred in
  `_overlay` (so the menu cannot start a match behind it). No `_process`: costs nothing per frame.
- `tools/title_screen_test.gd`: 284 checks (see below).

Kept as they were: `start_match` flow, `_enter_match`, `request_loading_back`,
`_complete_loading_quit`, MatchEntryGate, AimPrewarm, `_fail`, `_open_settings` / `_overlay`,
`Layout.safe_rect`, MenuBallScene, the shade, `_logo`, the 30 fps menu cap, PerfMonitor
`proc.title_screen`, and the names `_panel`, `_content`, `_scroll`, `_buttons`, `_overlay`. The only
edits inside the flow functions are string literals swapped for `WORDS.*` and the two
`controls_lesson` meta lines.

## Files

scripts/ui/title_screen.gd, scripts/ui/first_launch.gd, tools/title_screen_test.gd,
docs/swarm/packages/s1-title-beta1.md.

## Checks

G = the toolchain Godot; every command from the package worktree.

| Command | Result |
|---|---|
| Smoke `--headless --path . --quit-after 600 \| grep -iE "script error\|parse error\|error:"` | only "ERROR: 2 resources still in use at exit" (baseline) |
| Smoke with `-- --mobile-runtime --beta` | same single baseline line |
| `--fixed-fps 60 -s tools/title_screen_test.gd -- --mobile-runtime` | exit 0, "TITLE SCREEN 284 checks, 0 failed" (the last one: request_loading_back accepted); the threaded load is drained by `request_loading_back` and the title quits cleanly (no load errors at exit); `user://s1_tests/` removed |
| `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime` | exit 0, 149 checks, 0 failed (includes the title after Main menu: panel inside viewport, every caption fits in the pixel font) |
| `-s tools/rule_tests.gd` | exit 0, 22 checks, 0 failed |
| `-s tools/fault_tests.gd` | exit 0, 62 checks, 0 failed, 1 known gap (baseline) |
| `-s tools/flight_tests.gd` | exit 0, 22 checks, 0 failed |
| The other 13 tool tests (autopose_handles, backhand_serve, bert, body_hit_fx, digital_scoreboard, hud_guide, human_shot_choice, pair_positioning, phone_shot_panel, photo_clean_view, player_profile, shot_style, wall_drill) | baseline only: human_shot_choice 1 known FAIL (0.18 s boundary); autopose_handles prints its known script error and passes; all others exit 0. (body_hit_fx and player_profile failed when I first ran them with `--fixed-fps 60 -- --mobile-runtime`, which their run lines do not use; with their own run lines both exit 0.) |
| Windowed entry probe (lock; scratch script, not committed: title -> press PLAY DOUBLES, then title -> press Controls lesson, `-- --mobile-runtime --beta`) | PLAY DOUBLES: `local_doubles` true, game.tscn entered in 2.8 s, `doubles_mode` true, no ControlsLesson. Controls lesson: meta true, game entered, `ControlsLesson` node present, `controls_lesson_active` true, meta used up |
| Windowed check (lock): `"$G" --path . -- --mobile-runtime --beta > logs/game.log 2>&1 &`, 25 s, `pkill`, `tools/game_errors.sh` | one warning, the known "[Physics interpolation] MultiMesh interpolation ... outside physics process" from barangay_world.gd (also in the s1-foundation run). No script errors. `tools/run_mac.sh` cannot pass `--beta` (its `--phone` adds only `--mobile-runtime`), so I ran the same Godot command it runs, with both user args |
| `python3 tools/perf_report.py` on that windowed run | `proc.title_screen` 0.00 ms avg, worst 0.0 ms, 1 call/frame |
| `proc.title_screen` base vs new, headless (`--max-fps 60 --quit-after 720 -- --mobile-runtime --beta --perf-out=...`, two runs each, base = this tree before my edits) | base: 0.00 avg, worst 0.01 ms every second; new: 0.00 avg, worst 0.01-0.02 ms. No growth; `_process` / `_perf_process` unchanged, the overlay has no `_process` |
| Match load / bench | not needed: nothing the match loads changed (game.tscn does not reference title_screen.gd or first_launch.gd; game.gd names title_screen.gd only in a comment). The match still compiled and loaded in pause_menu_test, title_screen_test (threaded load to the end) and the entry probe |

## Not checked

- Real safe-area insets: headless and Mac `Layout.safe_rect` return the full view, so the notch / home
  bar inset is only covered by the code path, not by a measured phone layout.
- The phone look of the menu (pixel crispness, colours over the 3D ball, the BETA pill) on a real
  iPhone, and finger scrolling of the menu.
- Landscape: only the Mac-window code path; the phone is portrait-locked and my test checks portrait.
- `tools/title_pose_studio_smoke.gd` (needs a window): not run. The Pose Studio entry is unchanged
  and the test reads captions with the ">" trimmed, so it still matches "Pose Studio" (non-beta only).
- Send report contents: `beta_report.gd` is still the s1-foundation stub in this tree; I tested only
  that it opens in `_overlay` and `_on_close()` removes it.
- A real tester answering the question.

## Decisions

- Boxed, centred buttons with the theme's accent focus ring instead of the ">" caption marker: the brief's `make_primary` / `make_quiet` are boxed, and fixed captions keep `_text_fit_check` stable.
- Three button font sizes (45 PLAY DOUBLES, 36 Singles / Practice, 27 quiet rows): "Controls lesson" at 36 is 320 units against about 292 of room in a half row; 27 (14 pt) fits and puts the quiet row below the play rows.
- BETA pill sits under the art, left-aligned, gold with dark text: the art spans the full column, so there is no room beside it.
- Send report is quiet GOLD (ties it to the BETA pill, not a warning colour); Pose Studio is quiet MUTED (developer entry).
- The status line starts empty: its old text ("Doubles: you + AI partner vs 2 AI") now sits under PLAY DOUBLES.
- Loading and failure messages also moved into `WORDS` ("all title words in one block"); the flow functions changed only by those literal swaps.
- The first-launch overlay does not open when the profile cannot be saved (`PlayerProfile._writes_allowed()` false: bench, or a tool script on the real `user://`): the answer would be lost and asked again, and it would block `start_match` in pause_menu_test and title_pose_studio_smoke.
- Skip records "skipped" and goes on to the lesson offer; Back on the question records "skipped" and closes the overlay (the offer then shows once on the next launch); Back on the offer counts as "I know the controls".
- Start the lesson also sets `lesson_offer_seen`, so the offer is shown once whichever button is chosen.
- The lesson mode sets `local_doubles` false (a singles court), as the brief says ("loads like singles").
- Body labels use the sans theme font at 28 units; the pixel font is only for buttons, the BETA pill and the question heading.

## Plan corrections

None. (Note for the integrator: `scripts/ui/pause_controller.gd` lines 154-157 still look up the
title's `_hint` and call `_toggle_controls`. Both are gone; `scene.get("_hint")` returns null, so that
branch is now dead and harmless. It can be deleted when someone owns pause_controller.gd.)

## Hand-off

1. On a beta phone build (the `beta` export feature), open the app and check the menu at a glance: every row visible
   without clipping under the notch or home bar, BETA pill and founder note readable, Send report
   present, no Pose Studio. Then check it on the smallest supported iPhone (375 pt wide, e.g. an
   iPhone SE). An agent cannot run the phone or read its safe area.
2. On a fresh install, a tester answers "Where did you hear about Pixel Pickleball?" once, then
   confirms it does not come back after closing and reopening the app. The answer line is in
   `Documents/play_log.jsonl` (`"event":"heard_from"`) and `profile.cfg` `[profile] heard_from`.
   An agent cannot install a TestFlight build or watch a person.
3. On this Mac, the first-launch question now shows when the game is run from source (the real
   `user://` profile has no `heard_from` yet); answer or Skip it once.

## Outside my files

None.
