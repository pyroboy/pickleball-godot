# s3-home (Stage 3)

Branch `swarm/s3-home`. The court board as the home screen behind `interface.court_home` (default
off: the Beta 1 menu stays the entry), the top bar on the board and the menu, You from the player
card, the Rec / Rated switch with RATED tags, the regulars' rating on the board and the matchup,
and the TODAY card. Screens only: no gameplay file changed, nothing new has `_process`.

## Built

- **Court home** (`scripts/ui/title_screen.gd`). `_court_home()` reads
  `Settings.get_value("interface.court_home", false)`. On: `_open_first_launch` opens the board
  (`_open_home`) when no first-launch overlay is due; when one is, `_first_launch_closed` opens the
  board deferred (so "Start the lesson", which loads right after the close, wins). Every new title
  opens it, so Leave court (the pause menu's Main menu path) returns to the board. The board's Back
  reads "Menu" (`WORDS.home_back`) and closes the board over the Beta 1 menu; the menu's Open play
  brings it back. Off: today's menu exactly; the board's Back still reads "Back". The loading and
  entry flow (start_match, `_begin_load`, `_enter_match`, MatchEntryGate, request_loading_back,
  settings overlay, safe area, 3D backdrop, 30 fps cap) is untouched.
- **Top bar.** On the Beta 1 menu: the player card only (`show_settings: false`), the first visible
  row of `_content`, above the title art; the card opens You in `_overlay` (Back / `_on_close()`
  returns to the menu). On the court board (title and in-match): the full bar (card + Settings) at
  the top of the column, i.e. the top of the safe area. The board hosts You and the SettingsPanel as
  its own children (`open_you()`, `open_settings()`, `has_open_screen()`), so both work the same on
  the title's overlay and on the match's OpenPlayLayer without touching `open_play_match.gd`. The
  board's `_on_close()` (PauseController back on the title) closes an open You / Settings first;
  the board's `_unhandled_input` closes You on Escape before the PauseController sees it (in the
  match it would otherwise open the pause menu over You). Closing either refreshes the board (and
  the bar).
- **Rec / Rated switch** (`court_board.gd`, node "RatedSwitch" between the scroller and the dock):
  two segments "Rec" / "Rated" (the chosen one a filled blue plate, the other quiet), and one line
  under them saying which court it is in words: "Rec · nothing counts" or "Rated · Real speed,
  counts for " + `RatingBrand.NAME`. Remembered in the profile (`PlayerProfile.get_value /
  set_value("open_play_rated")`, `CourtBoard.RATED_KEY`), applied with `court.set_rated(on)` when the
  board opens, on every toggle and again on PLAY before the owner draws, so `lineup_for` carries
  `rated` and game.gd applies the Rated pins. Default Rec = today's open play.
- **RATED tags.** Board header: "OPEN PLAY" + a gold `RatingBrand.RATED_TAG` chip, only while Rated;
  the header line reads "Court 1 · AI level Easy" on Rec and "Court 1 · Each regular plays at their
  own level" on Rated (the WHO IS HERE note follows). Matchup (`matchup_card.gd`): `info_for` adds
  `rated` (court.is_rated()) and `stake`; while Rated the title carries the RATED chip and a gold
  line "Rating at stake · your <NAME> 3.47", or "Rating at stake · Placement game n of 5" while
  unrated (`MatchupCard.stake_text(view)`).
- **Ratings on rows.** WHO IS HERE now starts with your row (YOU plate, "Your own shots · Unrated"
  or "· <NAME> 3.47"), then each regular "Style · <NAME> 3.00" (`CourtBoard.regular_rating_text`,
  `you_rating_text`, `you_view`). The matchup's four rows show the same. The name and value only
  come from `rating_brand.gd` (`tools/rating_brand_test.gd` still passes).
- **TODAY card** (board, under your game card, above WHO IS HERE): "n games · n wins" from
  `PlayerProfile.read_play_log()` (event `match`, ended `finished`, `date` on today's local date;
  every mode counts), designed empty state "No games yet today". `CourtBoard.today_counts(log,
  today)` and `today_text(n)` are static for tests.
- Words: every new word sits in the screens' WORDS blocks (board, matchup, title); the rating's name
  and tags only through `RatingBrand`.

## Files

scripts/ui/title_screen.gd, scripts/ui/court_board.gd, scripts/ui/matchup_card.gd,
tools/court_home_test.gd, tools/court_home_test.gd.uid, tools/title_screen_test.gd,
tools/open_play_screens_test.gd, docs/swarm/packages/s3-home.md.

## Checks (command and result)

From the worktree, `G` = the toolchain Godot, each with `< /dev/null`.

| Command | Result |
|---|---|
| Smoke `--headless --path . --quit-after 600` | exactly `ERROR: 2 resources still in use at exit` (baseline) |
| Smoke `... --quit-after 600 -- --mobile-runtime --beta` | the same single baseline line |
| `--fixed-fps 60 -s tools/court_home_test.gd -- --mobile-runtime` (new) | **206 checks, 0 failed, exit 0**. Home off: no overlay, Beta 1 rows, Open play's board Back reads "Back". Home on: board first in `_overlay`, Back reads "Menu", top bar on the board, Rec by default (no RATED tag, "AI level Easy", "Rec · nothing counts"); YOU row Unrated; each regular "Style · <NAME> 3.00"; TODAY empty, `today_counts` (finished, today only), wording, then "2 games · 1 win" from the play log; player card -> You on the board -> Back; back request and Escape close You and keep the board; Settings opens the panel and closes; Rated: board, court and profile, RATED tag, Rated lines; Menu -> the menu; Open play -> Rated as saved; PLAY -> matchup with RATED tag and "Rating at stake · Placement game 1 of 5", lineup rated true; Back after the load -> board; Rec -> matchup without tag or stake, lineup rated false; a new title opens the board; fresh profile: first-launch question first, the board after it closes. Layout of board (Rec and Rated), You and matchup at 720x1280 and 375x667: every action inside viewport and safe area, >= 44 pt (smallest 45.8 pt), captions fit, text >= 14 pt (smallest 14.1 pt), top bar at the top of the safe area, switch just above PLAY, PLAY docked. Settings switch set with `set_session_override` only; profile in `user://swarm_test/s3-home/`, removed (checked) |
| `--fixed-fps 60 -s tools/title_screen_test.gd -- --mobile-runtime` (updated) | **371 checks, 0 failed** (was 330): adds the top bar row (first visible row above the art, card >= 44 pt, no Settings in the bar, card and PLAY DOUBLES visible at scroll 0, both sizes, beta and not), player card -> You -> `_on_close()`; court home pinned off for the session. Same with `-- --mobile-runtime --beta`: exit 0, 0 failed |
| `--fixed-fps 60 -s tools/open_play_screens_test.gd -- --mobile-runtime` (updated) | **322 checks, 0 failed** (was 214). The "shows no rating" checks became "rating only through rating_brand" (every label with the name is the bar's brand label, a "NAME 3.00" tail, the Rated line or the stake line); 7 rows (you + six), each regular's rating beside the style; 6 actions on the board, switch between scroller and PLAY, top bar at the top of the safe area; TODAY empty, then "1 game · ..." after game 1 and "3 games · ..." on the title; game 1 Rec (lineup and game), Rated switched on the in-match board (tag, court, profile), You on the in-match board closes on Escape with no pause menu, Settings opens and closes there; Rated matchup tag and stake; lineup 2 rated, `game.rated_match` true, game 2's result RATED; Rec again before Leave court; the title board opens Rec. NUMBERS: board_open_ms 11.1, check2_tap_to_first_serve_ms 162.3. Same baseline exit lines as before (ObjectDB leak warning, 3 resources) |
| Every other `tools/*test*.gd` (36 in all; screen tests with `--fixed-fps 60 -- --mobile-runtime`, the others plain or with their documented flags) | all exit 0 with 0 failed, except the known baseline: `human_shot_choice_tests` 1 failure ("tap/hold boundary at 0.18 s of a 0.45 s charge"); `autopose_handles_tests` exit 0 with its known Pose Studio script error (`studio_viewport.gd:646`, printed twice in this run; no studio file changed). `ai_skill_tests` (`--pin-settings`) and `lineup_swap_test` (`--mobile-runtime`) pass when run with their documented flags. `rule_tests`, `fault_tests`, `flight_tests`, `pause_menu_test`, `rating_brand_test`, `you_screen_test`, `result_screen_test`, `rated_tag_test`, `beta_report_test` (also `--beta`): 0 failed |
| Windowed check with the lock and `PIXEL_PROFILE_ROOT=user://swarm_test/windowed/` | `game_errors.sh`: one line, the menu ball camera's physics-interpolation warning ("possibly benign"; the 3D backdrop, untouched). No script errors |
| `python3 tools/perf_report.py` after the windowed run | `proc.title_screen 0.00` ms (unchanged: no `_process` added; the board, matchup, bar and You have none) |
| Bench | none: screens only, and no file the all-AI bench match loads changed (see Not checked) |

## Not checked

- No phone run: the real safe area (notch, home indicator) is the full viewport headless and in the
  Mac window; the board places its column with `CourtBoard.place_column` (safe rect) as before.
- No gameplay bench (screens only, as the brief says). No file the all-AI bench match loads changed:
  `court_board.gd` / `matchup_card.gd` are reached only through `open_play_match.gd`, which game.gd
  loads by path for an open play lineup; `tools/open_play_screens_test.gd` loads the real match and
  plays three open play games through them (one Rec, two Rated).
- Native Back on Android / iOS swipe: only the keyboard Escape and `PauseController._handle_back_request`
  are exercised.
- People: whether the board as home reads better than the menu (that is the hand-off question).

## Decisions

- The menu's top bar shows the player card only (`show_settings: false`). Reason: the menu already
  has a Settings row; two Settings buttons on one screen is noise.
- At 375x667 (and 720x1280) the beta menu now scrolls (content 1236 of 1152 units: the 112-unit bar
  plus a gap); the top bar and PLAY DOUBLES stay fully visible at scroll 0 and everything below is
  reachable (title_screen_test checks it). The non-beta menu still fits. Reason: the brief's fallback;
  shrinking the title art or the buttons would break Stage 1's checked layout.
- You and Settings open on the board itself (its own children), in both places. Reason: the board is
  the title's `_overlay` (one overlay at a time) and `open_play_match.gd` may not change; this keeps
  one code path and Back returns to the board.
- Settings stays on the in-match board (not hidden). Reason: the SettingsPanel is its own CanvasLayer
  (101) above the board's layer, closes on its dim, its Close and Escape, and the test opens and
  closes it in the match.
- The switch's segments say "Rec" / "Rated" in the pixel font and the full meaning sits on one line
  under them. Reason: "Rated · Real speed, counts for PUPR" does not fit half a row in the pixel
  font at 27 px; the line carries the state in words, so colour is not the only cue.
- The switch is on the board whether or not court home is on, default Rec. Reason: the brief puts it
  on the board, and Rec is today's open play, so nothing changes until a player picks Rated.
- Your row is added to WHO IS HERE. Reason: the brief's "YOU row shows your rating or Unrated"; you
  are on the court too.
- TODAY counts every mode's finished matches (not only open play). Reason: "games and wins today"
  is about the player's day; quits do not count (ended must be "finished").
- The menu's player card is not in `_buttons` (it sizes itself); `_open_you` refuses while loading or
  while an overlay is open, as every other menu action does. Reason: the title's `_fit_content`
  resizes every `_buttons` entry to a menu button.
- `settings_panel.gd` is loaded by path in the board, not preloaded. Reason: it names the Settings
  autoload, which fails to compile when a tool script preloads the board.

## Plan corrections

- Stage 3 / Screens row 3 say "the court board as the home screen, if Stage 2's partner and line-up
  checks pass". Stage 2 could not judge partner quality, so it is built behind
  `interface.court_home` (default off), as the lead decided; the plan should say the switch exists
  and stays off until testers judge it.
- Stage 1 item 6 says "Beta 1 shows no rating"; with this package the court board and matchup show
  ratings (regulars' and yours) on Rec courts too, and the menu's top bar shows the player card with
  the rating. Beta builds will show the rating name as soon as this merges: the trademark search
  (hand-off) is due before a beta with this build goes outside the friends group.

## Hand-off

- Phone check (a person, on an iPhone build with this branch merged): open Settings > Court board as
  home (test) on, relaunch, and check the board with the top bar inside the notch / home-indicator
  safe area on a 667 pt phone and a notched phone; tap the player card (You, Back), Settings (opens,
  closes), Rec / Rated, PLAY (matchup with the RATED tag on Rated), play a game, Leave court (back
  to the board). Also check the Beta 1 menu with the top bar row (it now scrolls a little on a
  667 pt phone; PLAY DOUBLES must be visible without scrolling).
- Decide whether to turn court home on for testers (`interface.court_home` default in
  `scripts/ui/settings.gd`), after watching people play both entries.
- The trademark search for the rating name before a build with ratings on the board goes to
  outside testers (USPTO, IPOPHL).

## Outside my files

None.

## Review fixes

1. **Board kept the setup's AI level and format after its own Settings closed** (should-fix,
   `court_board.gd` `_sub_closed`): real. The board's header line read `options.level` and the rule
   line `options.format` from `setup`, and the court's format was not reapplied, so after switching
   to Medium or rally scoring in the board's Settings the header still said "AI level Easy", the
   rule line kept the old format and `play_unseen_games` drew sat-out scores in it (on the title
   `_open_play_go` read the format fresh, so the board contradicted the game it started). Fix:
   the panel's `on_close` now goes to `_settings_closed()`, which calls the new
   `reread_settings()` (gameplay.difficulty -> `options.level` through a `WORDS.levels` list,
   the same Easy / Medium / Hard mapping as `title_screen.gd` and `open_play_match.gd`;
   gameplay.match_format -> `court.set_format(...)`, `options.format = court.current_format()`)
   and then the usual refresh. Same path for the title board and the in-match board (one board
   script); `open_play_match.gd` is untouched. Closing You does not re-read (nothing there changes
   the settings). Test: `tools/court_home_test.gd` opens the board's Settings, sets difficulty 1
   and rally scoring with `Settings.set_session_override` (a row would save this Mac's
   settings.cfg), closes it, and checks "AI level Medium", `court.current_format()` rally and the
   rule line naming rally scoring; then clears the overrides, reopens and closes Settings and
   checks Easy and side-out again.

Checks rerun after the fix (worktree, toolchain Godot):

| Command | Result |
|---|---|
| Smoke, plain and `-- --mobile-runtime --beta` | each exactly `ERROR: 2 resources still in use at exit` |
| `tools/court_home_test.gd` `--fixed-fps 60 -- --mobile-runtime` | **212 checks, 0 failed**, exit 0 (was 206; the 6 new Settings checks pass) |
| `title_screen_test` (`--mobile-runtime`, and `--mobile-runtime --beta`), `open_play_screens_test`, `pause_menu_test`, `rule_tests`, `fault_tests`, `flight_tests`, `beta_report_test` (also `--beta`), `you_screen_test`, `result_screen_test`, `rated_tag_test`, `rating_brand_test`, every other `tools/*test*.gd` | exit 0, 0 failed, except the known baseline: `human_shot_choice_tests` 1 failure (tap/hold boundary), `autopose_handles_tests` its known studio script error. `body_hit_fx_tests` and `player_profile_tests` fail only when forced through `--fixed-fps 60 -- --mobile-runtime`; run plain as documented they pass (16/16, 42/42). `ai_skill_tests` passes with its `--pin-settings` (62, 0 failed) |
| Bench | none: `court_board.gd` is reached only through `open_play_match.gd`, which `game.gd` loads by path for an open play lineup; the all-AI bench match never loads it, so the switch-off IDENTICAL bench cannot move |
| Windowed check | not rerun (the fix adds no node, no `_process`, nothing on the title's entry path; the earlier windowed run stands) |
