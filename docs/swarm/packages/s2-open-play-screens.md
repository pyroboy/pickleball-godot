# s2-open-play-screens (Stage 2)

Branch `swarm/s2-open-play-screens`. The court board and the matchup screen (Screens rows 3 and
4, Stage 2 form), open play as one button on the Beta 1 menu, and the match-side open play node
that shows the board after each game and starts the next game without loading.

## Built

- `scripts/ui/court_board.gd` (Control, no class_name, preload by path; no `_process`). Header:
  "OPEN PLAY", "Court 1 · AI level Easy" (from `gameplay.difficulty`), "Winners stay and split ·
  Side-out to 7, win by 2" (format from `MatchFormat.display_name`). Scrolled body: this game's
  result card on top in the match ("YOUR GAME · WON 7-0", who beat whom; lime or coral edge, the
  word says it); WHO IS HERE: six rows, each a look portrait (the head cell, front column 0, of the
  look's card atlas as an AtlasTexture), name, style name and an "AI" tag (blue, the word says
  it); PADDLE RACK: numbered chips in order, "You" in lime once your paddle is in, a gold line
  "Your paddle is not in yet. PLAY puts it in." before; ON COURT: "Mara & Dex vs Lito & June";
  LAST RESULTS: games you sat out, newest first, "A & B beat C & D 7-4", with a designed empty
  state. Dock at the bottom of the safe area: quiet Back (title) / Leave court (match) beside the
  lime PLAY. No rating anywhere. Signals `play_pressed`, `back_requested`; `_on_close()` for the
  title's overlay contract. Shared parts (player row, portrait, chips, sizes, placement) are
  static functions the matchup reuses.
- `scripts/ui/matchup_card.gd` (Control, no `_process`): "MATCHUP", the court and rules line
  ("Court 1 · Side-out to 7, win by 2 · Winners stay and split"), YOUR TEAM card (blue edge): You,
  then the partner with "Partner, drawn at random"; VS; OPPONENTS card (coral edge, red-team
  atlas). Status line above the dock: "Loading the court… 40%", then "The court is ready.";
  "Tap when ready" (lime) disabled until `set_ready()`; quiet Back beside it. `info_for(court,
  four, format, ready)` builds its data from the court.
- `scripts/ui/title_screen.gd`: full-width "Open play" button under PLAY DOUBLES and its note,
  with the note "Six AI regulars · partner drawn · games to 7" (both in `WORDS`, button in
  `_buttons`). Open play -> board in `_overlay`. PLAY -> `paddle_in`, `play_unseen_games`,
  `draw_next`, the matchup in `_overlay`, tree metas `local_doubles` = true and
  `open_play_lineup` = `lineup_for(four, format)`, and the threaded load starts at once:
  `start_match` keeps its overlay guard and calls the split-out `_begin_load(mode)`. When the
  load completes in open play the title does not enter: the matchup turns ready, and its tap runs
  the existing `_enter_match` (prewarm, MatchEntryGate, scene change, all unchanged). Back on the
  matchup while loading (or once the entry runs) = the existing `request_loading_back`; back on a
  ready, untapped matchup = the loaded scene is taken from the loader and dropped, back to the
  board. `_fail` and leaving remove `open_play_lineup` (and `_fail` closes the matchup so the
  message shows); `start_match` also clears a stale one.
- `scripts/open_play/open_play_match.gd` (Node "OpenPlay", `setup(game)`, no `_process`): on
  `match_finished` -> `court.record_result(winner == your team, [yours, theirs])`, then after
  1.2 s (a pausable SceneTreeTimer, so the last point lands) the board on its own CanvasLayer
  (layer 95: above the HUD, banners 60 and transitions 50; below the pause menu 100) with this
  game's result on top. PLAY -> `play_unseen_games`, `draw_next`, matchup ready at once -> "Tap
  when ready" -> `game.start_next_game(lineup)`, screens freed. Leave court ->
  `PauseController.return_to_title()` (the pause menu's Main menu path). `is_open()` is true
  from the end of the game until the next one starts; `handle_back()`: matchup -> board (true),
  board -> false (the pause menu opens).
- Tests: `tools/open_play_screens_test.gd` (new), `tools/title_screen_test.gd` (Open play row).

## Files

scripts/ui/court_board.gd, scripts/ui/court_board.gd.uid, scripts/ui/matchup_card.gd,
scripts/ui/matchup_card.gd.uid, scripts/open_play/open_play_match.gd,
scripts/open_play/open_play_match.gd.uid, scripts/ui/title_screen.gd, tools/title_screen_test.gd,
tools/open_play_screens_test.gd, tools/open_play_screens_test.gd.uid,
docs/swarm/packages/s2-open-play-screens.md; docs/BENCH_LOG.md and tools/lineup_swap_test.gd (see Outside my files).

## Checks (command and result)

Godot runs with `< /dev/null` from a background shell (without it a headless `-s` run waited on
stdin and timed out; nothing to do with the game).

| Command | Result |
|---|---|
| Smoke `--headless --quit-after 600` | exactly the baseline line `ERROR: 2 resources still in use at exit` |
| `--fixed-fps 60 -s tools/open_play_screens_test.gd -- --mobile-runtime` | 185 checks, 0 failed, exit 0, 0 script errors. Real flow title -> Open play -> board -> Back -> board -> PLAY -> matchup (disabled, "Loading the court…") -> ready -> tap -> match (OpenPlay, open_play_active, names on the cues) -> game over -> board with the result on top -> PLAY -> matchup ready at once -> Back -> board -> PLAY -> tap -> same instance, 0-0, new names -> game 2 over -> Leave court -> title (unpaused) -> board -> PLAY -> ready -> Back (board, load dropped, metas cleared) -> PLAY -> Back while loading -> the title's loading back drains and quits. Exits with 3 resources in use (the test script itself, held by its suspended coroutine, plus the baseline two) |
| Layout in that test, board and matchup, on the title and in the match, 720x1280 and 375x667 | every button inside the viewport and the safe area; touch targets 54.2 pt (PLAY, Tap when ready) and 45.8 pt (Back / Leave court) at 375 wide; pixel captions fit; smallest text 14.1 pt (27 units); main action ends in the lowest 15% of the safe area, Back beside it, scroller above the dock; no "PUPR". Board content 1134 units (title) / 1264 (match) in a 972-unit scroller, matchup 601 in 937 (fits) |
| Numbers (headless Mac, that test) | board opens in 9.8-14.2 ms (first open, six atlas portraits); title tap -> first serve 1155-1183 ms (entry gate + serve wait; cold load runs under the matchup); **CHECK 2 in the real flow: "Tap when ready" -> next first serve 175-177 ms**, the tap handler itself (start_next_game + freeing the screens) 18.6-22.2 ms |
| Play log in that test | one `open_play` match entry per game, `format` "sideout7" (2 games, 2 entries), in user://swarm_test/s2-open-play-screens/ (removed after) |
| `--fixed-fps 60 -s tools/title_screen_test.gd -- --mobile-runtime` (and with `--beta`) | 330 checks, 0 failed both; Open play row under PLAY DOUBLES, note, full width, in `_buttons`, at 720x1280 and 375x667, beta and not beta (no scroll needed at either size); board opens and `_on_close()` closes it |
| All 26 `tools/*_tests.gd` / `*_test.gd` (each with its Run line's flags) | all exit 0 except the known `human_shot_choice_tests` (1 fail "tap/hold boundary at 0.18 s of a 0.45 s charge"); `autopose_handles_tests` prints its known script error (`studio_viewport.gd:646`, two lines) and passes; `beta_report_test`'s "SCRIPT ERROR" hit is its own PASS label. `lineup_swap_test` failed once ("OpenPlay node present") because its check could not pass once `open_play_match.gd` exists; fixed (Outside my files), now 69/69, CHECK2 swap mean 7.7 ms / max 19.9 ms, node count 594 flat |
| `tools/rule_tests.gd`, `fault_tests.gd`, `flight_tests.gd`, `pause_menu_test.gd` | exit 0, 0 FAIL lines (in the run above) |
| Bench `s2screens_load` 20 s (lock), objective "open play scripts compile" | 0 script errors |
| Bench `s2screens_off` 60 s (lock), seed 1 | pose_diff vs swarm_base **IDENTICAL** within 1.00 mm; points 3, serves 4, rally 7.0 s; scoped tick 2.65 ms (budget 3, OK); worst tick mean 8.0 / p90 8.2 ms (over 6, as on the base) |
| Windowed check (lock, `tools/run_mac.sh`, 25 s, `tools/game_errors.sh`) | title ran; one known camera physics-interpolation warning on the title ball scene, no errors; `proc.title_screen` 0.00 ms/frame avg in `perf_report.py` |

`proc.*` cost: the board, the matchup and OpenPlay have no `_process`, so they record none and
cost nothing per frame (or while paused); the title's own `proc.title_screen` is unchanged.

## Not checked

- A phone: real safe area (headless Mac returns the full screen as safe), touch, frame cost, the 30 fps menu while the matchup waits.
- The windowed check opened the title only; open play was not clicked through in a window (the headless test drives the real flow, with a stand-in for the draw loop under MatchEntryGate).
- The human seat: the test plays all four seats as AI (autoplay during the load), so a person serving after "Tap when ready" was not tried.
- Rally scoring to 7 in open play (the test runs with the setting at 0 -> side-out to 7; the format line and lineup take `open_play_format` for 2 too, by code reading only).
- Back while the title entry runs (after the tap, before the scene change): routed to `request_loading_back` as before, not driven by a test.
- Exit after open play prints one more "resource still in use" (the session court's script, `open_play_court.session`); harmless, not my file.

## Decisions

- Back is a visible quiet button beside the main action on both screens. Reason: an iPhone has no system back; rule 8 wants back one tap away.
- The matchup's visible Back is disabled while the court loads; system back while loading still calls `request_loading_back` (drains, then quits, as the brief says). Reason: a tap on a visible Back must never quit the app on iOS; once loaded, Back returns to the board.
- Back on a ready, untapped title matchup drops the loaded scene and returns to the board (the court keeps its state; PLAY again re-draws partners). Reason: nothing is lost and no quit; re-loading is fast once the scene's parts are cached (about 0.7 s on the Mac).
- Board order: (your result), who is here, rack, on court, last results. Reason: the plan's "Shows" column order; your result first because it is the news.
- Games you sit out are drawn on PLAY (as the brief says), so they show on the next board, not the matchup. Reason: kept the brief's call order; the board after your game still lists every earlier one.
- The board covers the court 1.2 s after the last point, not at once. Reason: the winning point and its banner stay readable; the timer pauses with the game.
- Portraits: the head cell, front view (column 0, the camera-facing column in `pixel_card_rig._cell_for`), of the blue atlas on the board and in your team, the red atlas for opponents. Reason: the look's own pixels, team colour matching the court; team-neutral on the board means the base (blue) atlas, which has no team paint.
- You show as a lime "YOU" chip with "Your own shots" and a YOU tag (no look). Reason: the court model has no look for you yet (Name and look is Stage 5).
- One column up to 680 units wide, scale = min(width/720, height/1280). Reason: portrait phones get 1:1 canvas units; landscape Mac windows keep the same column instead of doubling.
- Results show winners first and the score high-low ("A & B beat C & D 7-4"). Reason: words carry who won, not colour or order alone.

## Plan corrections

- MatchEntryGate waits for drawn frames (`RenderingServer.frame_post_draw`), which headless Godot never sends, so no headless test could enter the match from the title before. `tools/open_play_screens_test.gd` stands in for the draw loop (one pre/post signal pair per frame, only while a gate exists). Worth knowing for any later title-to-match test.

## Hand-off

- On the phone: Open play from the menu, the board and matchup at the phone's real safe area (headless Mac has no notch, so `safe_rect` is the full screen there), a game to 7, the board after it, PLAY -> Tap when ready -> the next serve. Read `open_play.lineup_swap` in `Documents/perf.jsonl`.
- On the phone: whether a tap on the board's buttons also reaches the touch controls underneath (they read touches on their own; after the game nothing serves, but check the first serve after "Tap when ready").

## Outside my files

- `docs/BENCH_LOG.md`: the two bench entries (s2screens_load, s2screens_off) and their verdicts, written by `tools/bench.sh` as the bench rules require.
- `tools/lineup_swap_test.gd` (s2-match-core's test), one line: its OpenPlay check always asserted "no node" and only changed the label when `open_play_match.gd` exists, so it failed as soon as this package added the file. The condition now follows the file too.
