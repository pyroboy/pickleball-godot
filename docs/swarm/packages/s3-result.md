# s3-result (Stage 3)

Branch `swarm/s3-result`. The per-match stats that feed PUPR, Level, records and the You screen;
the service that saves them; the result screen (Screens row 6) and the result card; open play now
shows the result after each game instead of the board. No gameplay change: nothing here runs under
the bench, and every new node is signal-driven (no `_process`).

## Built

- `scripts/progress/match_stats.gd` (Node "MatchStats", `setup(game)`, no `_process`). Listens to
  `point_finished`, `human_timing_read`, `match_finished`, `match_reset`. Builds the SUMMARY of
  `progress_book.gd` exactly: mode (`open_play` / `doubles` / `singles`), rated (`game.rated_match`),
  won, left_early, score ours first, target and format (`match_format_id`), partner and opponents
  (open play: from `game.lineup` with id, name, rating, level; private games: the names the match
  shows, `game.actor_label`, no ratings), points won / lost, your own misses by cause
  (`miss_cause(ending)`: the stamp word `ending.why` when it is EARLY / LATE / MOVING / TOO LOW TO
  DRIVE / LOW STAMINA, else NET / OUT from `ending.cause`), timing counts (PERFECT / GOOD / EARLY /
  LATE), longest rally (`ending.shots`), minutes, date. On `match_finished` it calls
  `ProgressService.record_match(summary)` once. A rated game that had served and is left before its
  end (`_exit_tree`, or `match_reset` mid-game) records `left_early = true`. Practice, the open
  practice wall and the controls lesson record nothing. Keeps `last_summary` / `last_outcome`.
- `scripts/progress/progress_service.gd` (static, no class_name). `record_match(summary)`:
  `PlayerProfile.get_progress()` (empty -> `ProgressBook.empty()`) -> `ProgressBook.apply_match` ->
  `PlayerProfile.save_progress`, plus one play-log line `{"event":"progress", rated, counted,
  games (the rating's game count), rating, provisional, placement_game, level, mode, left_early}`.
  Statics `last_outcome`, `last_summary`, `last_frame` (physics frame of the record), `last_saved`;
  `view()`, `clear_last()`. Writes follow PlayerProfile's rules; the outcome is computed either way.
- `scripts/ui/result_screen.gd` (Control, no `_process`). Head card: YOU WON / YOU LOST (lime or
  coral edge and word), the score, RATED tag (gold) or REC tag (blue) or none (private), "With
  <partner>", "Against <A & B>". Steps, each faded in `STEP_S` 0.4 s apart by a tween bound to the
  node (stops while paused): rating (placement "Placement game n of 5" + "Your PUPR shows after
  game 5."; game 5 "Placement done"; after placement the rating badge with "Up 0.12 this game" /
  "Down ..." / "No change"), on a Rec court the line `Brand.NOTHING_COUNTS` and no rating change;
  the Level bar filling (level up wraps the bar and calls out "Level up! You reached Level n.");
  ONE THING (the takeaway text); "Longest rally: N shots". Any tap outside the buttons reveals all
  (`reveal_all()`). Dock: quiet "Court board" and "Result card" side by side above the lime ONE MORE.
  Signals `one_more`, `show_board`, `show_card`. `info_for(summary, outcome, rec_court)`,
  `badge_view(outcome)`, `names_text(names)` static. Words in `WORDS`; the rating's name only via
  `Brand.NAME`.
- `scripts/ui/result_card.gd` (Control). A 9:16 framed picture inside the safe area: the logo
  (`assets/branding/title-logo.png`), WON / LOST, the score, RATED tag when it counted, "You & <partner>"
  vs "<A & B>", the rating badge only once placement is done, the date, and the hint "Take a
  screenshot · tap to close" that fades after 2 s (pausable tween). No buttons; a tap anywhere emits
  `closed`. Words in `WORDS`.
- `scripts/open_play/open_play_match.gd`: after `_on_match_finished` and the 1.2 s pausable delay
  the result screen shows (layer 95) instead of the board. Its info comes from
  `ProgressService.last_summary` / `last_outcome` when `last_frame` equals the physics frame of this
  game's `match_finished` and the mode is open_play; otherwise from the court's result with no rating
  or Level rows. ONE MORE = `_on_play` (paddle in, unseen games, the matchup of who you play next);
  Court board -> `_show_board()`; Result card -> the card over the result. `handle_back`: card ->
  result, result -> board, matchup -> board, board -> false (pause menu). `is_open` covers all four.
- Tests: `tools/match_stats_tests.gd` (new, 35 checks), `tools/result_screen_test.gd` (new, 96
  checks), `tools/open_play_screens_test.gd` (updated, 185 -> 214 checks).

## Files

scripts/progress/match_stats.gd (+ .uid), scripts/progress/progress_service.gd (+ .uid),
scripts/ui/result_screen.gd (+ .uid), scripts/ui/result_card.gd (+ .uid),
scripts/open_play/open_play_match.gd, tools/match_stats_tests.gd (+ .uid),
tools/result_screen_test.gd (+ .uid), tools/open_play_screens_test.gd,
docs/swarm/packages/s3-result.md; tools/ai_skill_tests.gd (one line, see Outside my files).

## Checks

G = the toolchain Godot, every command from the worktree, `< /dev/null`.

| Command | Result |
|---|---|
| Smoke `--headless --path . --quit-after 600 \| grep -iE "script error\|parse error\|error:"` | exactly `ERROR: 2 resources still in use at exit` (baseline) |
| `-s tools/match_stats_tests.gd` | 35 checks, 0 failed, exit 0; `user://swarm_test/s3-result/` removed |
| `--fixed-fps 60 -s tools/result_screen_test.gd -- --mobile-runtime` | 96 checks, 0 failed, exit 0. 720x1280 and 375x667: three actions inside viewport and safe area, ONE MORE 54.2 pt, options 45.8 pt at 375 wide, smallest text 14.1 pt, pixel font only on headings / buttons / the badge's name; steps 733 units in a 734-unit scroller; card picture 688x1223 (9:16) with content 1084 (badge) / 765 (placement) inside it |
| `--fixed-fps 60 -s tools/open_play_screens_test.gd -- --mobile-runtime` | 214 checks, 0 failed, exit 0. Real flow: title -> board -> matchup -> match -> game 1 over -> **result** (Rec line, outcome counted, 1 progress line) -> Back -> board (its card, layout, Back false) -> PLAY -> matchup -> game 2 -> result -> Result card -> Back -> result -> card tap closes -> **ONE MORE -> matchup ready -> game 3 serves** -> result -> **Court board -> board** -> Leave court -> title -> ... as before. NUMBERS check2 tap -> next serve 173.5 ms, tap handler 18.1 ms. Exits with 3 resources in use, as its baseline |
| `-s` rule_tests / fault_tests / flight_tests | 22/0, 62/0 (1 known gap), 22/0, exit 0 |
| `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime` | 151 checks, 0 failed |
| Every other `tools/*_test.gd` / `*_tests.gd` (flags as their notes) | see the table below |
| Windowed (lock, `PIXEL_PROFILE_ROOT=user://swarm_test/windowed/ tools/run_mac.sh`, 25 s, `tools/game_errors.sh`) | one known benign physics-interpolation warning (title menu ball camera), no errors |

Full tools sweep (all 34 `tools/*_test.gd` / `*_tests.gd`; `-s` alone for the logic tests, else
`--fixed-fps 60 -- --mobile-runtime`): every one exits 0 with 0 FAIL lines except the baseline
`human_shot_choice_tests` (1 fail, "tap/hold boundary at 0.18 s of a 0.45 s charge");
`autopose_handles_tests` prints its known script error and passes; `beta_report_test`'s one
"SCRIPT ERROR" hit is its own PASS label. `ai_skill_tests` failed 2 checks in the sweep: one
because the sweep ran it without its `--pin-settings` flag, one real ("MatchStats node present",
its check always asserted no node); after the one-line fix (Outside my files) its documented run
`--fixed-fps 60 -s tools/ai_skill_tests.gd -- --mobile-runtime --pin-settings` gives 62 checks,
0 failed (child 23, 0 failed), exit 0.

Bench: none. The all-AI bench loads none of these files (game.gd adds MatchStats only when not
under autoplay, and OpenPlay only in open play), so a switch-off bench cannot differ; the brief's
compile bench was not needed because `tools/open_play_screens_test.gd` loads `scenes/game.tscn`
and the match compiles and runs `match_stats.gd`, `open_play_match.gd`, `result_screen.gd` and
`result_card.gd` there (0 script errors).

proc.* cost: none recorded. The result screen, the card and MatchStats have no `_process`; they
cost nothing per frame and nothing while paused.

## Not checked

- A phone: the reveal's feel, the card as a real screenshot, the real safe area (headless Mac
  returns the full screen), whether a tap on the result also reaches the touch controls underneath.
- A Rated court in the real flow: nothing in the game turns the court Rated yet (s3-home's switch);
  the rated result, the placement line, the badge and the card's rating are tested on outcomes
  from `ProgressBook.apply_match`, not from a played rated game.
- A person in the human seat: the screens tests play all four seats as AI, so MatchStats takes
  player_left as "you"; your misses and timing reads came only from the fake game in
  `match_stats_tests.gd`.
- Private games: MatchStats records them (tested on the fake game), but no test plays a private
  match to its end in the real scene.
- `ObjectDB instances leaked at exit` in result_screen_test and open_play_screens_test: verbose
  shows an AudioStreamWAV and its playback (the UI tap sound of the buttons the tests press) at
  quit, not a node of these screens.

## Decisions

- Misses are only UNFORCED_ERROR / FORCED_ERROR endings whose actor is you; body hits, rule faults and uncovered balls are not. Reason: the takeaway names stroke causes; a fault is a rule, not a miss.
- A stamp word outside the visible miss words falls back to NET / OUT from the ending's cause; an ending with neither is not counted. Reason: every counted miss has a cause the player saw.
- With no human actor (all seats AI, as in headless tests) "you" is player_left. Reason: that is the human seat.
- A reset of an unfinished rated game that had served (the pause menu's Restart) is leaving early too. Reason: otherwise a restart dodges a rated loss.
- Private games name people as the match shows them (`actor_label`: "Partner", "Opponent 1") instead of the HUD's team names ("Your team" / "Opponents"). Reason: the HUD names teams, not people; the summary lists people.
- `minutes` is wall time from the match start (setup or reset) to the end, pauses included. Reason: no `_process` to count play time; it is a log figure only.
- The play-log line's `games` is the rating's game count (rated games), plus `mode` and `left_early`. Reason: it measures placement and settling.
- The result names the placement game just played ("Placement game 2 of 5"), not the badge's next one. Reason: the result is about this game.
- The card shows the badge whenever the rating is placed (a Rec game too, value unchanged); the RATED tag only when this game counted. Reason: the plan's "the rating once placement is done".
- The result has no Back button: Court board is its way out, and system Back goes to the board. Reason: one main action; options above it.
- Buttons work during the reveal; a tap outside them reveals the rest. Reason: never make a returning player wait.
- Private games keep today's Rematch panel (no result screen); their Level and records still save through MatchStats. Reason: the brief; the result screen belongs to the court loop.
- The board after a game still shows this game's card on top (reached through Court board). Reason: unchanged court_board.gd (s3-home owns it).
- The open play node takes ProgressService's outcome only when it was made on the same physics frame as this game's `match_finished`. Reason: OpenPlay connects before MatchStats (game.gd adds it first), so it cannot read the outcome in its handler; the frame stamp ties the outcome to the game.

## Plan corrections

- Best rally Watch / Save: `scripts/fx/photo_history.gd` only saves the LAST rally (`save_last_rally()`, and only while REC or the save question is on) and replays saved rallies inside photo mode (`view(path)` with photo mode open). There is no one-call replay or save of the longest rally, so the result shows "Longest rally: N shots" only. Suggested wording: "best rally as a line; Watch / Save once photo history can keep the longest rally of a game".
- Rec court "nothing counts" (already noted by s3-progress-model): the result follows it, showing `Brand.NOTHING_COUNTS` ("Rec game: your PUPR does not move") while Level, records and stats move.

## Hand-off

- On the phone: finish an open play game and watch the result reveal (0.4 s steps, a tap shows all); tap Result card and take a real screenshot of the card; send the screenshot to check the logo, the words and the 9:16 frame at the phone's real safe area.
- On the phone: check that a tap on the result or the card does not also swing or move in the match underneath (the touch controls read touches on their own), and that ONE MORE -> Tap when ready starts the next serve.
- Once s3-home adds the Rated switch: play a rated game on the phone and look at the RATED tag, "Placement game 1 of 5" and, after five games, the badge on the result and the card.

## Outside my files

- `tools/ai_skill_tests.gd` (s3-match-core's test), one line: its MatchStats check asserted "no
  node" whatever the file, changing only the label, so it failed once `match_stats.gd` exists. The
  condition now follows the file (as s2 did for `lineup_swap_test.gd`).
- `git status` also lists `.uid` files the import created for other people's scripts; not staged.
