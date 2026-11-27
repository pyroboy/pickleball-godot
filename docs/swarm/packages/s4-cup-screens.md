# s4-cup-screens

Stage 4, "Reasons to return": the tournament screen and the in-match Court 1 Cup flow, King of the
Court reigns recorded, and rewards (rule 7: toasts and full-screen pop-ups) on the result after an
open play or cup game. Screens only; the cup and court models are s4-cup-model's.

## Built

- `scripts/ui/tournament_screen.gd` (new, Control, no class_name): top title COURT 1 CUP with a RATED
  chip on a rated cup, the format line ("Four pairs · Semifinals and final · Side-out to 7, win by 2"),
  a scroller, and a docked dock: quiet Back beside the lime main action (PLAY SEMIFINAL / PLAY FINAL,
  NEW CUP when over, START CUP with no cup). Body by state:
  - before (no cup, or a drawn cup before your first match): WHAT THE CUP IS (four pairs from this
    court, semis and final, partners drawn, which medal for what);
  - NEXT OPPONENTS: the round line ("Court 1 Cup · Semifinal"), both players with portrait
    (CourtBoard.player_row / portrait, red team atlas), name, AI tag, style, "AI level Easy" and the
    rating through `CourtBoard.regular_rating_text`, and "Your team: You & ...";
  - BRACKET: both semifinals and the final (the final shows "Winners of the semifinals" until it is
    drawn), each pair with its score, the winner said in words ("Mara & Dex won 7-4", loser muted),
    "Not played yet" / "Your match: not played yet", your pair marked with a YOU chip;
  - over: YOUR MEDAL ("GOLD MEDAL" / "SILVER MEDAL" / "BRONZE MEDAL" in the pixel font, gold colour,
    with a line saying why) and MEDALS (Gold · pair, Silver · pair, Bronze · both semifinal losers).
  - `setup(cup, opts)`, signals `play_pressed`, `new_cup_pressed`, `back_requested`; `_on_close()`
    emits back. `static state_of(cup)` ("before" / "mid" / "over"), `static main_caption(cup)`.
    WORDS const holds every word. No _process, no tween.
- `scripts/open_play/open_play_match.gd`:
  - the board gets `"in_match": true`; `tournament_pressed` is connected when the board has the
    signal (s4-court-board adds it) -> `open_tournament()` (public): the cup in memory, else
    `Tournament.from_dict(PlayerProfile.get_value("cup_active"))`, else a new cup with the court's
    Rated flag and `_format()`, saved at once.
  - tournament screen PLAY -> `cup.play_unseen()`, `cup.lineup_for()`, cup saved, the matchup
    (`MatchupCard.info_for_cup`) -> Tap when ready -> `game.start_next_game(lineup)` (no load).
    Back on a cup matchup -> the tournament screen; Back on the tournament screen -> the board.
  - `_on_match_finished`: when `game.lineup.event == "tournament"`, before the court's
    `next_game_has_you()` check: `cup.record_result`, `cup.play_unseen`, cup_active saved; when the
    cup ends (and only on that transition) `ProgressService.record_event({"kind": "medal", ...})`
    and cup_active cleared (saved as {}, which `from_dict` reads as no cup). The court is not touched.
    Court games: after `court.record_result`, on the challenge court with you in `court.reign().team`,
    `record_event({"kind": "king_reign", "games": n})`.
  - the result's info: the outcome's rewards plus every record_event reward (big first,
    `ProgressService.sort_rewards`) and `"cup": {round, won, medal}`; ONE MORE goes to the
    tournament screen after a cup game (the board path otherwise). MatchStats names a cup game's
    mode "tournament": the result takes that outcome too.
- `scripts/ui/matchup_card.gd`: `static info_for_cup(cup, four, fmt, ready)` (four = cup.next_match())
  with players from `cup.player()` (the guest included), RATED and stake as for the court, and a
  `"round"` key shown as a gold "Round" line above the rules ("Court 1 Cup · Semifinal").
- `scripts/ui/result_screen.gd`: `info_for` adds `rewards` and `cup`; once every step shows (the
  reveal's end + one fade, or a tap / `reveal_all`) the small rewards go to `RewardToast.show_rewards`
  and the big ones to `RewardPopup.queue` over the result, once (`rewards_shown()`); a result with no
  steps shows them at once. The Level step adds "First win today: double Level progress" and
  "Daily challenge done +100" (Daily.BONUS_XP) when the outcome says so. The head card adds the cup
  line ("Court 1 Cup · Semifinal won · Final next", "... · Final lost · Silver medal"). New shot
  pop-ups offer "See shot" only when `shot_book_reachable` is true (signal `see_shot(id)`); in a
  match it is false, so the pop-up has Nice only. Every Stage 3 behaviour kept (steps, ONE MORE,
  Court board, Result card).
- `scripts/ui/result_card.gd`: the picture's frame in `Locker.colour()` (the result word keeps
  lime / coral); a medal line ("Court 1 Cup · Silver medal") for a finished cup.

## Files

- scripts/ui/tournament_screen.gd, scripts/ui/tournament_screen.gd.uid (new)
- scripts/open_play/open_play_match.gd (changed)
- scripts/ui/matchup_card.gd (changed)
- scripts/ui/result_screen.gd (changed)
- scripts/ui/result_card.gd (changed)
- tools/tournament_screen_test.gd, tools/tournament_screen_test.gd.uid (new)
- tools/open_play_screens_test.gd (changed; test folder now user://swarm_test/s4-cup-screens/open_play/)
- tools/result_screen_test.gd (changed; profile root user://swarm_test/s4-cup-screens/result/, never written)
- docs/swarm/packages/s4-cup-screens.md (this note)

## Checks

All from the worktree, Godot 4.6.3 headless.

- Smoke `--headless --quit-after 600 | grep -iE "script error|parse error|error:"`: only
  "ERROR: 2 resources still in use at exit" (baseline).
- `--fixed-fps 60 -s tools/tournament_screen_test.gd -- --mobile-runtime`: 223 checks, 0 failed.
  No cup / before / mid / over (gold) at 720x1280, 375x667 and 390x844; bronze Rec cup; signals.
- `--fixed-fps 60 -s tools/result_screen_test.gd -- --mobile-runtime`: 122 checks, 0 failed (every
  Stage 3 check kept; the dock-signal check now presses only the dock's buttons).
- `--fixed-fps 60 -s tools/open_play_screens_test.gd -- --mobile-runtime`: 391 checks, 0 failed
  (322 before). Real games in scenes/game.tscn: cup opened from the board, saved, reopened from the
  save with the same pairs, Back paths, semifinal won -> cup line -> cup_active with the final next
  -> ONE MORE -> tournament screen -> final lost -> silver recorded once (progress cup.played 1,
  silver 1), cup_active cleared, medal toast after the reveal, card medal line, NEW CUP (medal still
  once); two challenge-court wins -> king.best_reign 1 then 2, the record reward as a toast; a fake
  outcome's badge pop-up and toast only after the reveal. NUMBERS line unchanged in shape
  (check2 tap to first serve 172.6 ms on the Mac).
- `-s tools/rule_tests.gd` 22/0; `tools/fault_tests.gd` 62/0 (1 known gap, baseline);
  `tools/flight_tests.gd` 22/0; `tools/tournament_tests.gd` 28/0; `tools/open_play_tests.gd` 67/0.
- `--fixed-fps 60 ... -- --mobile-runtime`: `pause_menu_test` 153/0, `court_home_test` 212/0,
  `lineup_swap_test` 69/69, `rated_tag_test` 19/0, `reward_ui_test` 234/0.
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`) under the team lock: one line,
  the title-screen "Physics interpolation ... MenuBallScene Camera3D (possibly benign)" warning; no
  error. (It opens the title only; the cup screens are reached in the match.)

## Not checked

- No bench, by the brief: open_play_match.gd and these screens load only for an open play lineup
  (game.gd loads open_play_match.gd by path in `_start_open_play_node`, only when
  `open_play_active`); the all-AI bench match never loads them, so a bench could not see them and a
  switch-off pose diff would be IDENTICAL by construction. The real-match load and compile of every
  changed script is covered by tools/open_play_screens_test.gd, which plays six games in game.tscn.
- No proc.* cost: none of these screens records a PerfMonitor label (they build once per open, no
  per-frame work). The lineup swap keeps its own `open_play.lineup_swap` record.
- The board's Tournament entry itself (button, `tournament_pressed`) is s4-court-board's: the test
  uses the signal when the board has it and `open_tournament()` otherwise, so on this branch it
  calls `open_tournament()` directly. After both merge, the same test emits the real signal.
- Not played on the phone; not seen with eyes (data checks only).

## Decisions

- A new cup is saved to cup_active as soon as it is drawn: reopening the tournament screen (or the
  app) shows the same draw, so a player cannot redraw by backing out.
- The tournament screen shows WHAT THE CUP IS until your first match is played, not only with no
  cup: in the match a cup always exists (the entry draws one), so this is where a new player meets it.
- START CUP exists for a null cup (emits `new_cup_pressed`) so the screen has a designed state even
  if an owner opens it with no cup.
- Back on a cup matchup returns to the tournament screen (the screen it came from), not the board.
- After a cup game the board's "YOUR GAME" card is left off: cup results live on the tournament
  screen, and the board's names come from the court (no guest).
- Cup game outcomes are taken from ProgressService when MatchStats' mode is "tournament" as well as
  "open_play" (MatchStats names cup games "tournament" from the lineup's event).
- The King reign is recorded after every game you win on top (`games` n each time): ProgressBook keeps
  the maximum, so a record reward comes only when an earlier best is beaten; nothing is recorded on a
  loss or under split.
- Rewards show after the last step's fade (one FADE_S after it), so the last line is readable before
  a pop-up covers it; a result with no steps shows them at once.
- "See shot" is offered only where the Shot book can open (`shot_book_reachable`); in a match the new
  shot's pop-up has Nice only, because a button that does the same as Nice would mislead.
- Toasts and pop-ups are children of the result screen, so leaving the result (Court board, ONE MORE,
  Back) removes them with it; the toast keeps its own layer (98) under the pause menu.
- The result card's frame takes the Locker colour; the WON / LOST word keeps lime / coral, so the win
  or loss is still said in words and colour.
- Matchup words for the cup: court "Court 1", rule "Knockout", round "Court 1 Cup · Semifinal".

## Plan corrections

- None to the plan's text from this package. (Screens row 10's "quarters" is corrected by
  s4-cup-model's note: four pairs, semifinals and final, which this screen draws.)

## Hand-off

- Play a cup on the phone from the court board once s4-court-board's Tournament entry is merged:
  check the bracket reads at 375 pt, the medal pop-in after the final, and that the toasts do not
  cover anything you need on the result.
- Tournament guest name and look: still s4-cup-model's hand-off (data/open_play/cup.json `guest`,
  `"placeholder": true`).

## Outside my files

- None changed. Found in scripts/ui/reward_popup.gd (s4-ui-kit, not changed here): its eyebrow words
  are keyed "level", but ProgressBook's level-up reward kind is "level_up"
  (`REWARD_LEVEL_UP := "level_up"`), so a level-up pop-up's eyebrow reads "REWARD" instead of
  "LEVEL UP". One-word fix for the owner: key `WORDS.kinds` by "level_up" (or add it).
