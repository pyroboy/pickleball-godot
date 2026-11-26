# s4-locker: the Locker (Stage 4)

Branch `swarm/s4-locker`. Plan items: Screens row 11, "The Locker with three slots; Level opens
looks", rule 10 "Looks only".

## Built

- **Model `scripts/progress/locker.gd`** (no class_name, static only). Saved in the save store
  as `PlayerProfile.get_value/set_value("locker")`:
  `{"version": 1, "character": "", "paddle": "", "colour": "", "seen_level": 1}`. `""` in a slot is
  today's behaviour. `SLOTS`, `OPENS_AT` (every Level in one place), `COLOURS` (id, word, Color).
  API: `state()`, `items(slot, level)` -> `[{id, name, open, opens_at, equipped}]`,
  `equip(slot, id, level) -> bool` (refuses locked or unknown ids; saves only on a change; mirrors
  character to `video.player_profile` and paddle to `video.paddle` only when the value
  differs), `apply_to_settings()`, `new_looks(level)`, `mark_seen(level)`,
  `next_openings(level, n)`, `colour() -> Color` (the equipped colour, else `UiTheme.BLUE`), plus
  `equipped_id`, `is_open`, `item_name`, `paddle_colours`, `colour_of`, `paddle_designs`.
- **Openings:** characters rookie 1, ace 1, speedster 3, veteran 6, power 9, bruiser 12. Paddles:
  lilac_print 1, raw_carbon 1 (the two Level-1 looks' own paddles), walnut 2, sunset_fade 5,
  graphite_red 8, ember_edge 11. Colours: sky 1 (= UiTheme.BLUE, the start), violet 1, rose 4,
  sand 7, silver 10, indigo 12.
- **Screen `scripts/ui/locker_screen.gd`** (Control, same overlay contract as `you_screen.gd`:
  `setup(level = -1)` (default: the saved Level through `TopBar.view_now()`), signals `closed`
  and `equipped`, `_on_close()`, meta `on_close`). It shows the title LOCKER; a preview card (your
  portrait from `CourtBoard.portrait(look, "blue")` or a blank "?" face, the paddle's name with
  its two colour swatches, "Your colour: X" with a swatch, and the card frame in your colour); the
  looks-only line; three sections, each a two-column grid of six items; and "What each Level opens"
  with your Level and the next three openings. EQUIP is lime and docked at the bottom, with a quiet
  Back beside it and a reason line above. Open items are tappable. Their status word is ON when
  equipped, PICKED when picked (each with a frame, so colour never carries it alone), NEW for items
  opened since you last looked, Open otherwise. Locked items are disabled and dimmed, and show
  "Level n". Picks are kept per slot, and EQUIP equips all of them at once. The preview shows the
  picks before you equip. The new looks are marked seen when the screen is shown. All the words
  are in `WORDS`, and colours and buttons come from `UiTheme`. No `_process`, no print.
- **Tests:** `tools/locker_tests.gd` (95 checks) and `tools/locker_screen_test.gd` (436 checks).

## Files

- scripts/progress/locker.gd, scripts/progress/locker.gd.uid
- scripts/ui/locker_screen.gd, scripts/ui/locker_screen.gd.uid
- tools/locker_tests.gd, tools/locker_tests.gd.uid
- tools/locker_screen_test.gd, tools/locker_screen_test.gd.uid
- docs/swarm/packages/s4-locker.md

## Checks (command and result)

`G` = the toolchain Godot. Every run was in this worktree.

- Smoke: `"$G" --headless --path . --quit-after 600 | grep -iE "script error|parse error|error:"`.
  Result: exactly `ERROR: 2 resources still in use at exit` (the baseline).
- `"$G" --headless --path . -s tools/locker_tests.gd -- --pin-settings`: **95 checks, 0 failed**,
  exit 0. Covers: opens by Level (two per slot at Level 1, the last at about 12); equip refuses
  locked, unknown and empty ids and writes nothing; equip saves to profile.json (checksum
  envelope, read back after a cache drop) and mirrors to Settings; a no-change equip and
  `apply_to_settings` with matching values emit no `settings_changed`; after a settings reset,
  apply re-mirrors exactly one key; with nothing equipped it writes nothing; bad saved ids fall
  back to nothing equipped; `new_looks` / `mark_seen` (never lowered, no write when not raised);
  every colour keeps at least 0.15 RGB distance from `pixel_card_rig.gd ACCENT_DISPLAY`,
  `UiTheme.TEAM_BLUE` / `TEAM_RED` and the ball's d2ee2c; `locker.gd` names no gameplay key;
  `user://settings.cfg` mtime unchanged; the test root is removed.
- `"$G" --headless --path . --fixed-fps 60 -s tools/locker_screen_test.gd -- --mobile-runtime --pin-settings`:
  **436 checks, 0 failed**, exit 0, with Level 1 and Level 12 profiles at 720x1280, 375x667 and
  390x844. Every action and item sits inside the viewport and safe area; EQUIP measures 241.7 x
  54.2 pt and Back 104.2 x 54.2 pt at 375x667, and every item is at least 44 pt. The smallest
  body text is 14.1 pt, and the pixel font is used on headings and buttons only. Further checks:
  locked items are disabled and say "Level n"; Sky is ON with a frame; tapping gives PICKED with
  a frame; EQUIP saves all three slots and mirrors them to Settings; the `equipped` signal fires
  once; after EQUIP the button is disabled with its reason line; tapping a locked item does
  nothing; new looks are seen once shown (12 NEW at Level 12); the scroller reaches the last
  section while the dock stays put; Back and `_on_close` close once and free the screen;
  settings.cfg is untouched. The only other output is the
  "ObjectDB instances leaked at exit" warning, which `tools/you_screen_test.gd` prints too.
- `tools/rule_tests.gd`: 22 checks, 0 failed. `tools/fault_tests.gd`: 62 checks, 0 failed, 1
  known gap. `tools/flight_tests.gd`: 22 checks, 0 failed. `tools/pause_menu_test.gd -- --mobile-runtime`:
  153 checks, 0 failed.
- Windowed check (`with_lock.sh bash -c 'tools/run_mac.sh; sleep 25; pkill ...; tools/game_errors.sh'`):
  no errors. The one line was the title screen's "Interpolated Camera3D triggered from outside
  physics process" warning from MenuBallScene, which is not in my files.
- Bench: **not run, not needed**. No file the match loads was changed: the four new scripts are
  loaded only by each other and by the two tests, so the match cannot have moved.

## Not checked

- On a phone: nothing. TestFlight ships after the stage merges.
- Reaching the Locker inside the game. s4-you-hub (from You) and s4-home-wiring (the Locker tab)
  wire it, using the names above. Until they do, the windowed run cannot show the screen.
- That an equipped look and paddle really show in a match. Nothing here changes that path: the
  existing Settings keys are read by `pixel_card_rig.gd _pick_profile` and `paddle_skin.gd
  _pick_design` as today.
- proc.* cost: the screen records none. It is event-driven and has no `_process`, so there is no
  per-frame cost to report.

## Decisions

- **Colours slot = your own colour on the screens only** (the player card frame in the top bar,
  your YOU row on the court board, the result card frame). There are six colours, none a team
  colour or the ball's neon. It never recolours a player on court: that would need new baked art
  and could hide the team colour (rule 10). s4-court-board and s4-cup-screens read
  `Locker.colour()`.
- **"sky" (= UiTheme.BLUE) is one of the six and counts as on when nothing is saved**, so
  `colour()` and the screen agree, and a new player sees one colour already ON.
- **Each Level-1 character's own paddle opens at Level 1** (rookie with lilac_print, ace with
  raw_carbon): this way a new player's look is complete with no locked parts.
- **Picks are kept per slot, and one EQUIP applies them all**: this takes fewer taps (rule 8),
  and the preview shows the whole look before you commit.
- **No "back to random" item**: `""` stays the default until the first equip. A random look is
  today's behaviour for players who never open the Locker, and it is not a look a player chooses.
- **locker.gd reads data/paddles.json itself** (`paddle_designs()`, the same file and key as
  `paddle_skin.gd`) and does not preload paddle_skin.gd. That script names the `Settings`
  autoload, which a tool script cannot compile against through a preload. The same reason
  applies to the test, which loads pixel_card_rig.gd at run time for `ACCENT_DISPLAY`.
- **Settings is reached as the `/root/Settings` node**, not through the global identifier, for
  the same compile reason. When the node is missing, mirroring is skipped.
- **The shown Level is read from the saved progress (`TopBar.view_now().level`)** when the owner
  passes no Level, so the hub and home wiring can open the screen with no arguments.
- **NEW is a gold status word, not a red badge**, and it is cleared when the screen is shown
  (rules 7 and 9: new looks are a small reward, not an action).

## Plan corrections

- None to the plan text. One note for wiring: the brief's colour list is "neither team colour
  nor the ball". The display team colours are two sets: `ACCENT_DISPLAY` teal and orange on
  court, and `UiTheme.TEAM_BLUE` / `TEAM_RED` on banners. The test keeps the colours away from
  all four.

## Hand-off (what a person must do)

- Nothing for this package alone. When the Locker is wired (s4-you-hub / s4-home-wiring), check
  it on the phone with the Stage 4 TestFlight build:
  1. Open the Locker.
  2. Pick Ace, Raw carbon and Violet, then tap EQUIP.
  3. Start a match. You should play as Ace with the Raw carbon paddle, your team colour should
     still show, and the ball should stay neon.

## Outside my files

- None.

## For the wiring packages

- Open the screen with `LockerScreen.new()`, then optionally `setup(level)`, connect `closed`
  (and `equipped` to refresh a top bar), and add it to the overlay parent. Its back key is
  `_on_close()`.
- At launch, call `Locker.apply_to_settings()` once (home wiring) so a settings reset cannot
  undo an equipped look. It writes nothing when nothing is equipped.
- To show a NEW badge on the Locker tab: `not Locker.new_looks(level).is_empty()`. Opening the
  screen clears it.
