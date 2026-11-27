# s5-accessibility (Stage 5, wave 1)

Branch `swarm/s5-accessibility`. Plan items: Stage 5 "left-handed controls, colour-blind-safe team
colours"; docs/CONTROLS_PLAN.md section 5 ("left-handed layout (mirror the pads)"), rule 4 (colour
never carries a meaning alone), rule 10 (the team colour always shows). Both switches read
s5-foundation's keys with fallbacks, so this branch works before foundation merges:
`Settings.get_value("gameplay.left_handed", false)` and `int(Settings.get_value("video.team_colours", 0))`.
Both defaults are today's game exactly (golden numbers + IDENTICAL bench).

## Built

- **Left-handed controls** (`gameplay.left_handed`, off). `scripts/ui/mobile_controls.gd`:
  - `_layout()` mirrors the pads about the deck centre: move stick at `_deck_rect.end.x - 122*_s`,
    HIT pad at `_deck_rect.position.x + 136*_s` (same y). `left_handed` (bool) and `_side` (+1 / -1)
    are public state other HUD reads.
  - Every x offset tied to the pad's side flips with `_side`: the timing caption
    (`Vector2(-100, -246)`), CANCEL (`Vector2(64, -294)`), the stamina cost chip (`+0.95 r`), and the
    classic shot-button ring angles (`180 - a`: -170/-130/-90 become -10/-50/-90).
  - The timing ring's edge clipping and the footer width measure to the screen edge on the pad's
    side (`_pad_side_room()`); the ring's angles are worked out in the right-hand frame and mirrored
    back (`a -> PI - a`), the corner arc too.
  - Re-lays out on `Settings.settings_changed` for the key (it already re-lays out on resize).
  - Gesture meaning does not change: the drag is measured from the press point, so a drag to the
    screen's right is still a +x flick (`last_flick`, `aim_direction`); the stick still maps +x to
    `move_right`.
- `scripts/ui/hud.gd` `_place_photo_button`: PHOTO / REC sit at -0.75 reach from the pad (mirror of
  +0.75) and clamp to the safe area's left edge + 4 (today: the viewport's right edge - 4); the
  save-rally question goes to REC's right instead of its left. Re-placed (deferred, after the pads)
  when `gameplay.left_handed` changes.
- Other readers of the pad geometry checked: hud.gd rect list (reads the zones: fine),
  stamina_display.gd:212 (a square around `_charge_center`: symmetric), doubles_identity_cues.gd:64
  (the zones), input_handler.gd:72 (aim from `aim_direction`: side-free), game_trajectory.gd:367
  (`_cancel_armed`), camera (`camera_occlusion_regions`, built from the moved centres). None assumes
  a side; none needed a change.
- **Colour-blind-safe team colours** (`video.team_colours`, 0 = today, 1 = safe; visual only).
  `scripts/ui/game_ui_theme.gd`: `team_colours_mode()`, `team_colour(team, mode = -1)` (fills; today
  TEAM_BLUE / TEAM_RED), `team_text_colour(team, mode = -1)` (words; today BLUE / RED),
  `team_accent(team, mode = -1)` (cards; today pixel_card_rig ACCENT_DISPLAY exactly). Without a ready
  Settings autoload (tool scripts) the mode is 0. Safe set: fills sky blue `56b4e9` / vermillion
  `d55e00`, words `74c0f8` / `f08a50`, accents `56b4e9` / orange `e69f00` (Okabe-Ito).
- Used at: scoreboard_ui.gd:79 (rally banner fill), matchup_card.gd:169/174 (card edges) and :215
  (team headings), hud.gd `show_rally_result` default, the serve label, the `YOU · BLUE` /
  `AI · RED` labels (build and refresh, and on settings_changed), doubles_identity_cues.gd (your ring;
  repaints on settings_changed), pixel_card_rig.gd (`apply_accent(UiTheme.team_accent(team))` at setup
  and on settings_changed, never per frame). The baked outfits (cards_blue.png / cards_red.png) stay.
- Every team colour on screen has its words: banners say YOUR POINT / THEIR POINT, the serve label
  names the server, the matchup cards are headed YOUR TEAM / OPPONENTS, the labels say BLUE / RED,
  your ring has the YOU tag, partner / opponents have their tags.
- Tests: `tools/left_handed_test.gd` (doubles match, 263 checks), `tools/team_colours_test.gd` (pure,
  69 checks).

## Files

- scripts/ui/mobile_controls.gd, scripts/ui/hud.gd, scripts/ui/game_ui_theme.gd,
  scripts/scoreboard_ui.gd, scripts/ui/matchup_card.gd, scripts/ui/doubles_identity_cues.gd,
  scripts/graphics/pixel_card_rig.gd
- Review fixes: scripts/ui/digital_scoreboard.gd, scripts/ui/controls_lesson.gd,
  scripts/ui/result_screen.gd, scripts/ui/result_card.gd, scripts/ui/tournament_screen.gd
- tools/left_handed_test.gd, tools/team_colours_test.gd (new)
- docs/BENCH_LOG.md (two verdicts), docs/swarm/packages/s5-accessibility.md

## Checks (command and result)

`G=.../toolchain/Godot.app/Contents/MacOS/Godot`, all in the worktree.

- Smoke `"$G" --headless --path . --quit-after 600 | grep -iE "script error|parse error|error:"`:
  baseline only ("ERROR: 2 resources still in use at exit").
- `-s tools/left_handed_test.gd -- --mobile-runtime --fixed-fps 60`: 263 checks, 0 failed, exit 0.
  Off: stick (138,1112), HIT (568,1112), caption (468,866), CANCEL (632,818), zones, ring nodes,
  PHOTO (588,921 78x78), REC (588,864 78x48), save (368,864 211x48) equal the golden taken on the
  base tree (base mobile_controls.gd / hud.gd swapped in, `--dump`). On: all mirrored about the deck
  centre; everything inside viewport and safe area and clear of each other; timing ring inside the
  screen edges at r = 78 / 194 / 253; left HIT press starts a charge, a +x drag gives flick (0.8, 0);
  the stick on the right presses move_right; switching back restores the golden; team colours
  switched at run time repaint the HUD words, your ring and 2 accented cards, and 0 brings today's
  back. 720x1280 and 375x667 (the canvas stays 720 wide, so both lay out the same canvas numbers).
- `-s tools/team_colours_test.gd`: 69 checks, 0 failed. NOTE lines (OKLab distance, normal / protan /
  deutan / tritan): today fills 0.271 / 0.198 / 0.228 / 0.312; today words 0.215 / 0.161 / 0.163 /
  0.257; today accents 0.279 / 0.193 / 0.172 / 0.325; safe fills 0.309 / 0.298 / 0.251 / 0.349; safe
  words 0.257 / 0.231 / 0.220 / 0.299; safe accents 0.271 / 0.239 / 0.263 / 0.262; baked outfits
  (mean of opaque pixels, 65536f vs 84494d) 0.073 / 0.055 / 0.064 / 0.086.
- rule_tests 22/0, fault_tests 62/0 (1 known gap), flight_tests 22/0, phone_shot_panel_tests 24/0,
  human_shot_choice_tests 9 checks 1 failed (the baseline "tap/hold boundary at 0.18 s" only),
  pause_menu_test 153/0, controls_lesson_test 137/0, hud_guide_test 81/0, rated_tag_test 19/0,
  photo_clean_view_test 51/0, wall_drill_test exit 0 (no FAIL lines).
- Bench off `OBJ=... WHY=... with_lock.sh tools/bench.sh s5acc_off 60`: 0 script errors (also the
  match-load compile check), pose_diff vs `scratchpad/ref/bench_swarm_base.pose.jsonl` IDENTICAL within
  1.00 mm; points 3 / serves 4 / rally 7.0 s.
- Bench on `SETS=gameplay.left_handed=true ... s5acc_on 60`: IDENTICAL to the same reference, nothing
  moved (points 3, ball_in_net 2, body_hit 1, serves 4, faults at the hit 0, rally 7.0 s).
- Budget (both runs): scoped tick 2.67 ms (budget 3, OK); worst tick mean 7.7 / 7.5, p90 8.4 ms (over 6
  ms as on the base, not raised); draw.mobile_controls 0.28 / 0.30 ms. No new screen, so no proc.* cost.
- Windowed check (`run_mac.sh`, 25 s, `game_errors.sh`): one line, the known benign title-camera
  physics-interpolation warning; no script errors.

## Not checked

- A real phone: the safe area on the Mac equals the viewport, so a notch / home-bar inset on the left
  edge (landscape is not used) is untested on device. The left clamp uses the safe rect.
- The scripted human-seat bench with the setting on (the all-AI bench sends no touches); the touch
  path is covered by tools/left_handed_test.gd instead.
- Readability of the safe colours on the real screen and in sunlight; how the vermillion banner and
  the orange accents look next to the art.
- Colours left on today's constants on purpose (not team meanings, or never shown): pause_menu.gd
  banner (TEAM_BLUE as a plain panel colour), red_dot.gd (a notice dot), hud_chrome.gd (the old score
  wings and pill dots: hidden in both layouts since the LED board became the score surface),
  court_board.gd player rows (the baked outfit portraits and the AI tag, which is a word).
  See "Review fixes" for the screens now routed.

## Decisions

- Red team safe fill is vermillion `d55e00`, not orange `e69f00`: orange sits 0.142 from the ball's
  neon under deutan, vermillion 0.273; sky vs vermillion is the widest pair under all three.
- Safe word colours are lighter tints (`74c0f8` / `f08a50`): the pure Okabe-Ito pair is too dark for
  14 pt words on the navy panel; the tints keep >= 0.22 apart under all three.
- Card accents keep a separate safe pair (sky `56b4e9` / orange `e69f00`, the brief's pair): the
  accent marks the partner and second opponent against the team's own outfit, so it stays a lighter,
  more yellow tone than the fill.
- The functions take an optional `mode` (-1 reads the setting) so the pure test can check both sets
  without the autoload.
- `team_colours_mode()` returns 0 when Settings is not ready: tool scripts load the autoload node but
  not its config before `_initialize`.
- Callers pass `0 if x == 0 else 1` so a team of -1 still gets today's red, as the old `if` did.
- PHOTO, CANCEL and REC keep today's sizes (40.6, 41.7 and 25.0 pt): off must equal today and on
  mirrors the same layout. The test prints them as NOTE (see Plan corrections).
- The name-tag tints in doubles_identity_cues (pale c9e7ff / ffc9c2) stay: they are words on a dark
  outline, near white; the meaning is the word.
- pixel_banner.gd is unchanged: every caller passes its own fill, and the default (4f8ee0) is never
  shown as a team fill.
- left_handed_test runs a doubles match (as the title starts it) so the ring and accents exist; the
  golden is the same in singles and doubles.
- At the end the test leaves the overrides set to off / 0 instead of clearing them: clearing a key
  that Settings has no default for yet logs an error (settings.gd clear_session_override calls
  get_value without a fallback). This goes away when s5-foundation adds the defaults.

## Plan corrections

- Touch targets under 44 pt exist today: PHOTO 78 units (40.6 pt on a 375 pt phone), CANCEL 80 units
  (41.7 pt), REC and save-rally 48 units tall (25.0 pt). The left-handed layout keeps them as they
  are; enlarging them is a separate (visual + CANCEL hit-test) change for a later package.
- The baked outfits are close in colour (mean 0.055-0.086 OKLab apart under the three simulations):
  the cards themselves do not tell the teams apart for a colour-blind player; the HUD words, the ring
  and the court side do. New art is the fix, not a recolour.
- At 375x667 the canvas stays 720 wide (stretch), so "check 375x667" lays out the same canvas numbers
  as 720x1280; only the pt conversion differs.

## Review fixes

Both findings were real; both are fixed.

1. **LED scoreboard ignored video.team_colours** (scripts/ui/digital_scoreboard.gd:99). The board is
   the score surface in both layouts and drew its own 4eb8ff / ff6278. New
   `UiTheme.team_board_colour(team, mode = -1)`: today exactly 4eb8ff / ff6278 (`TEAM_BOARD_TODAY`),
   safe = the safe word tints 74c0f8 / f08a50 (bright on the dark face like today's pair). The board
   reads it into `_team_colours` at `_ready` and on `settings_changed` for the key (then one redraw),
   never per draw; rim, name and flash face all use it; `team_box_colour(team)` lets tests read it.
   The boxes carry their words (YOU / OPP and the names). Also routed (same gap, every line has its
   words): result_screen.gd "With ..." / "Against ..." lines, result_card.gd (Open Play result)
   YourTeam / TheirTeam lines, tournament_screen.gd NEXT OPPONENTS card edge + heading and the "Your
   team" line, all through `UiTheme.team_text_colour` (today = BLUE / RED exactly). These screens are
   built when shown, so they pick up the setting the next time they open.
2. **Controls words named the wrong thumb when left-handed** (hud.gd GUIDE, controls_lesson.gd WORDS).
   hud.gd: `GUIDE.left_handed_swaps` (left stick -> right stick, right button -> left button, right
   thumb -> left thumb, upper-left of HIT -> upper-right of HIT) applied by `_handed_words()` to the
   phone guide (tap / hold and classic) and the portrait hint line; the hint is re-set when the
   setting changes. controls_lesson.gd: `move_left_handed` / `move_hint_left_handed` words ("Drag the
   right stick to move", "Right thumb, any direction") picked by `prompt_words(key)`; the lesson
   refreshes on the setting's change. Off = today's words exactly (test checks string equality).

Tests grown: team_colours_test 69 -> 94 checks (board today exact, safe board pair >= 0.12 apart under
protan 0.231 / deutan 0.220 / tritan 0.299; NOTE today's board 0.309 / 0.216 / 0.199 / 0.359; source
scan now covers digital_scoreboard, result_screen, result_card, tournament_screen). left_handed_test
263 -> 317 checks (guide, classic guide, MOVE / PREPARE / AIM hints and lesson words off and on at
both sizes and after switching back; LED board boxes switch to the safe pair and back to 4eb8ff /
ff6278).

Checks after the fixes (worktree, `G=.../Godot`): smoke baseline only; team_colours_test 94/0;
left_handed_test 317/0; digital_scoreboard_tests 7/0; rule 22/0; fault 62/0 (1 known gap); flight
22/0; phone_shot_panel 24/0; human_shot_choice 9 checks 1 failed (baseline only); pause_menu 153/0;
controls_lesson 137/0; hud_guide 81/0; rated_tag 19/0; photo_clean_view 51/0; wall_drill exit 0;
result_screen 122/0; tournament_screen 223/0; open_play_screens 434/0; court_board_s4 471/0. Bench
`s5acc_rf_off` (switches off): 0 script errors, pose_diff vs the swarm reference IDENTICAL within
1.00 mm, points 3 / serves 4 / rally 7.0 s; scoped tick 2.66 ms (budget 3, OK), worst tick mean 8.0 /
p90 8.3 ms (over 6 ms as on the base, not raised). No switch-on bench: the fixes are words and
colours only and read nothing gameplay uses. The windowed check was not re-run for these fixes (the
package's one windowed run was before them; the match-loading tests and bench cover the compile).

Review-fix decisions:
- Safe LED board colours reuse the safe word tints, not the fills: today's board pair is brighter
  than the fills (rim and name on a near-black face), and the tints keep that.
- Words are mirrored by a swap list, not rewritten side-neutral: off must show today's words exactly.

Review-fix plan corrections:
- The package's file list was short: the controls lesson (controls_lesson.gd) names the stick's side,
  and the LED board (digital_scoreboard.gd), the result screens (result_screen.gd, result_card.gd)
  and the cup screen (tournament_screen.gd) colour team words. No other Stage 5 package touches these
  files, so they were changed here; the stage plan should list them under the accessibility item.

## Hand-off

1. A left-handed person plays two matches on the phone with Settings > left-handed on (after
   s5-foundation's settings row merges; before that it can only be set by a session override): is
   the HIT pad under the left thumb comfortable, do PHOTO / REC sit out of the thumb's way, does the
   save-rally question read to REC's right, and do the timing ring and MOVE CLOSER caption stay on
   screen near the left edge and notch-free?
2. A colour-blind tester (protan or deutan, ideally also a tritan) plays a doubles match with team
   colours set to colour-blind safe and once with today's colours: can they tell which banner is
   theirs, which card is the partner, which team serves, without reading the words? Note anything
   that only colour tells them.
3. A person looks at the vermillion banner and the sky / orange accents on the phone in daylight and
   says whether they read as the game's look.

## Outside my files

- docs/BENCH_LOG.md (the bench appends; verdicts filled in, as every package does).
