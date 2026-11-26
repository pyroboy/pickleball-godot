# s4-court-board (Stage 4)

Branch `swarm/s4-court-board`. The court board's Stage 4 parts and the top bar's red badge. Plan items:
Screens row 3 ("today (games, wins, first-win bonus, daily challenge); entries for Tournament"), "Two rules
... the board shows the current reign and your best", the tab bar "Play · You · Locker" (the board side).

## Built

- `scripts/ui/court_board.gd`
  - **Rule switch** `RuleSwitch` (segments `Split` / `Challenge`, line `RuleNote`: "Winners stay and split,
    off after two games" / "Challenge court: winners stay together until beaten"), built like Rec / Rated and
    placed just above it (both above PLAY, outside the scroller). Saved in the profile under
    `CourtBoard.RULE_KEY := "open_play_rule"` (0 split, default = today; anything else reads as split;
    nothing is written while it stays Split). Applied with `court.set_rule()` when the board opens (`_ready`,
    and `setup` on a board already in the tree), on every toggle and on PLAY before `play_pressed`.
    API: `set_rule(r)`, `current_rule()`, `static saved_rule()`. The header's rule line reads the court's
    own words (`board().rule`), so it says "Challenge court · ..." under Challenge.
  - **Reign card** `Reign` (Challenge only, after WHO IS HERE, above the rack): `ReignLine` "REIGN · Mara &
    Dex · 3 wins in a row" (1 win / n wins), or "No reign yet: win to start one"; `BestReign` "Your best
    reign: n wins" from `ProgressService.view().king.best_reign` (max with the court's session
    `best_reign`), empty state "Your best reign: none yet. Hold the court to set one."
  - **TODAY** card: adds `DailyLine` "Today's challenge: <daily text> · Done / Not yet" and `FirstWinLine`
    "First win today: double Level progress" / "First win bonus claimed today", from
    `ProgressService.view()` (local date, `Time.get_date_string_from_system()`).
  - **Tournament entry** `Cup` (in the scroller, right under TODAY, visible at scroll 0): a quiet gold
    button `Tournament` and `CupLine`: an active cup's next round from
    `Tournament.from_dict(PlayerProfile.get_value("cup_active"))` ("Court 1 Cup · Semifinal next: You &
    Mara vs Lito & June"), else "Court 1 Cup · four pairs from this court". Emits `tournament_pressed`;
    the board never opens the cup.
  - **Option `tab_bar`**: a `scripts/ui/tab_bar.gd` (loaded at use time: it preloads this file) named
    `TabBar`, selected "play", docked under the PLAY dock inside the safe area; dots You = new shots + new
    badges (`ProgressService.new_items`), Locker = `Locker.new_looks(level)`, refreshed on every
    `refresh()`. Emits `tab_pressed(id)` for "you" and "locker" (not for "play", nor while busy or while You
    / Settings is open).
  - **You**: `open_you()` passes `{"in_match": options.in_match, "locker_entry": not tab_bar}` when You's
    `setup` takes two arguments, and re-emits You's `shot_action(kind, key, speed)` as the board's
    `shot_action` when You has that signal. The Stage 3 You (one-argument setup, no signal) still opens.
    `var you_script: Script` lets a test (or an owner) point You at another script.
  - YOU row plate framed in `Locker.colour()` (the YOU word kept; the matchup card shares the row).
  - Kept: `play_pressed`, `back_requested`, `setup(court, options)`, `open_you`, `open_settings`,
    `has_open_screen`, `_on_close`, the docked PLAY, the top bar at the top of the safe area.
- `scripts/ui/top_bar.gd`: a RedDot on `PlayerCard` with the count of new shots + new badges (plus new
  Locker looks with option `{"looks_dot": true}`; the board passes it when it has no tab bar), cleared when
  the count is 0 (after `ProgressService.mark_seen`); the card's frame (normal, hover, pressed) in
  `Locker.colour()`. Height and layout unchanged (the badge sits inside the card; the card's height is its
  fixed minimum). `dot_count()` public.
- Words: each screen's `WORDS` const (court_board.gd, top_bar.gd unchanged). Colours and buttons from
  `game_ui_theme.gd`. No `_process`, no print, no network.

## Files

scripts/ui/court_board.gd, scripts/ui/top_bar.gd, tools/court_home_test.gd, tools/court_board_s4_test.gd,
tools/court_board_s4_test.gd.uid, docs/swarm/packages/s4-court-board.md; outside: tools/open_play_screens_test.gd,
docs/BENCH_LOG.md.

## Checks (command and result)

From the worktree, `G` = the toolchain Godot, each with `< /dev/null`.

| Command | Result |
|---|---|
| smoke `"$G" --headless --path . --quit-after 600` | only `ERROR: 2 resources still in use at exit` (baseline) |
| `-s tools/court_board_s4_test.gd -- --mobile-runtime` (new) | 471 checks, 0 failed (720x1280, 375x667, 390x844) |
| `-s tools/court_home_test.gd -- --mobile-runtime` | 256 checks, 0 failed (was 212; the new board buttons add layout checks, plus 4 new checks) |
| `-s tools/open_play_screens_test.gd -- --mobile-runtime` | 364, 0 failed (after the action count 6 -> 9) |
| `-s tools/title_screen_test.gd -- --mobile-runtime` and `... --beta` | 371, 0 failed / 371, 0 failed |
| `-s tools/you_screen_test.gd -- --mobile-runtime` | 537, 0 failed |
| `-s tools/pause_menu_test.gd -- --mobile-runtime` | 153, 0 failed |
| rule_tests, fault_tests, flight_tests | 22 / 62 (1 known gap) / 22, 0 failed |
| every other tools/*_test.gd and *_tests.gd with its header flags (45 scripts) | all pass, except the baseline: human_shot_choice_tests 1 failed (tap/hold boundary), autopose_handles_tests one script error, passes |
| `OBJ=... tools/bench.sh s4cb_off 60` (lock) + `pose_diff` vs `bench_swarm_base2.pose.jsonl.gz` | 0 script errors, IDENTICAL within 1.00 mm, points 3 / serves 4 / rally 7.0 s; verdict in docs/BENCH_LOG.md |
| windowed check (lock): run_mac.sh, 25 s, game_errors.sh | no errors; one physics-interpolation warning on the title's menu ball camera ("possibly benign"), not from this package |

The board records no `proc.*` perf label (event-driven, no per-frame work), so there is no proc cost to report.
Budget: the bench run's timing (scoped tick 4.00 ms, worst tick mean 37.7 ms) was taken with the Mac at load
average ~3 from other sessions; it does not measure this package, which adds nothing to the match tick.

## Not checked

- On a phone: the board with two switches, and the tab bar against the home indicator (part of the stage's phone pass).
- The tab bar in a real owner (s4-home-wiring) and You's Stage 4 contract (s4-you-hub): tested with an
  in-memory stand-in You with `setup(view, opts)` and `shot_action`.
- A serial timing run on a quiet Mac (see Budget).
- user://settings.cfg: my first test sweep ran under zsh, which passed the header flags as one word, so
  locker_screen_test, locker_tests, shot_book_tests and ai_skill_tests ran once without `--pin-settings`;
  locker_screen_test rewrote this Mac's `Pickleball Game/settings.cfg` (it puts back the two values it changes,
  video.player_profile and video.paddle). The rerun with the flags (bash) passes and left the file alone.

## Decisions

- The rule switch sits above Rec / Rated, both outside the scroller: the plan says "the switches sit just above PLAY".
- Toggling Split while the profile has no key writes nothing: as Rec / Rated, today's profile stays untouched.
- Your best reign is the max of the saved `king.best_reign` and the court's session `best_reign()`: a reign won in this session shows before its event is recorded.
- Tournament entry inside the scroller right under TODAY, not in the dock: it is a quiet entry, and the dock keeps one main action.
- Tab "you" / "locker" only emit `tab_pressed`; the board does not open You or the Locker itself: where the tabs lead is the owner's call (s4-home-wiring).
- `looks_dot` is on when the board has no tab bar: without a Locker tab, new looks are reached through You.
- `you_script` var: lets the forwarding be tested before s4-you-hub's You lands, without a file outside the test folder.

## Plan corrections

- None to the plan. Note for the brief: the merged You (`scripts/ui/you_screen.gd`) still has the Stage 3
  `setup(view)` and no `shot_action`; the board passes options and re-emits only when You has them, so it
  works before and after s4-you-hub.

## Hand-off

- Nothing for a person in this package alone. In the stage's phone pass: open the court board on the phone,
  switch Split / Challenge and Rec / Rated, and check PLAY is still in thumb reach above the home indicator
  with and without the tab bar.

## Outside my files

- `tools/open_play_screens_test.gd`: the board's expected action count 6 -> 9 (Tournament, Split,
  Challenge added); one line plus its comment.
- `docs/BENCH_LOG.md`: the s4cb_off entry and its verdict (written by tools/bench.sh, required by the bench rules).
