# s4-home-wiring

Stage 4 wired into the title: the tab bar where it can exist, the Locker and the Shot book reachable, trials
started through the existing loading flow, and the tournament from the title's court board. Plan items: "The
tab bar appears: Play · You · Locker"; "No tab bar until three tabs exist ... Before that, You opens from the
player card"; rule 8 "Nothing more than three taps from PLAY"; every Stage 4 screen reachable.
Branch `swarm/s4-home-wiring`.

## Built

`scripts/ui/title_screen.gd` (every new path is event-driven; no new `_process`; no new words, so `WORDS` is unchanged):

- `_ready`: `Locker.apply_to_settings()` once after `PlayerProfile.start_session()` (writes nothing when
  nothing is equipped). The menu's top bar gets `{"looks_dot": not court_home}`.
- `_show_court_board`: passes `"tab_bar": _court_home()` and connects `tab_pressed`, `shot_action` and
  `tournament_pressed`. With court home on the board carries Play · You · Locker; off it has none.
- Tabs (`_on_tab`): "you" opens You with `{"locker_entry": false}` and "locker" opens `LockerScreen`, each
  over the board via `_open_over_board`: the screen becomes `_overlay` (so Back, the PauseController's back
  and Escape reach it) and the board waits in `_home_board`. Back runs `_over_board_closed`: the board is
  `_overlay` again, refreshed (tab dots) with focus on PLAY. "play" does nothing. Tabs are ignored while
  the board's own You / Settings is open or a load runs.
- Menu You (`_open_you`) connects `shot_action`. The board's own You re-emits through `board.shot_action`.
- `_start_shot(kind, key, speed)`: closes the screens, clears `open_play_lineup`, sets tree meta
  `shot_trial = {key, mode: kind, speed}` and calls `_begin_load("trial")`. Mode "trial" loads like
  singles (`local_doubles` false) and clears `open_practice` and `controls_lesson`. Every other mode
  drops a stale `shot_trial`. `_fail` clears `shot_trial` too.
- Return: `_open_home` (after the first-launch check) calls `_reopen_shot`. When tree meta
  `return_to_shot` is set, it is removed and You -> Shot book -> that shot's detail opens: over the
  board when court home is on, on the menu when off.
- Tournament from the title's board (`_open_tournament`): `TournamentScreen` over the board with the
  saved cup (`Tournament.from_dict(profile "cup_active")`, or none, which is its START CUP state),
  `{"format", "rated": board.is_rated()}`. START CUP / NEW CUP (`_on_new_cup`) starts a fresh cup with
  the board's Rec / Rated choice and saves it. PLAY SEMIFINAL / FINAL (`_on_cup_play`) runs
  `cup.play_unseen()`, `lineup_for()` and the save, then shows the matchup
  (`MatchupCard.info_for_cup`, round line), sets `open_play_lineup` and starts the open play load.
  "Tap when ready" is the existing `_open_play_enter`. Back on a ready cup matchup (`_matchup_back`)
  drops the load and returns to the cup screen over a fresh board. Back on the cup screen returns to
  the board. In the match, open_play_match.gd's cup flow takes over (s4-cup-screens).
- `_close_overlay` frees the waiting board too.

`tools/stage4_home_test.gd` (new, 281 checks) and `tools/title_screen_test.gd` (381 checks, was 371; profile moved to
`user://swarm_test/s4-home-wiring/title/`).

## Files

- scripts/ui/title_screen.gd
- tools/title_screen_test.gd
- tools/stage4_home_test.gd, tools/stage4_home_test.gd.uid
- docs/swarm/packages/s4-home-wiring.md
- outside: scripts/progress/shot_trial.gd, docs/BENCH_LOG.md (see "Outside my files")

## Checks (command and result)

All run in `/Users/arjomagno/Documents/github-repos/pickleball-godot-swarm-wt/s4-home-wiring`, with `G` = the toolchain Godot and `< /dev/null`.

| Command | Result |
|---|---|
| smoke `"$G" --headless --path . --quit-after 600 \| grep -iE "script error\|parse error\|error:"` | only `ERROR: 2 resources still in use at exit` (baseline) |
| smoke `... --quit-after 600 -- --mobile-runtime --beta` | only the baseline line |
| `--fixed-fps 60 -s tools/stage4_home_test.gd -- --mobile-runtime` | **281 checks, 0 failed**, exit 0 |
| `--fixed-fps 60 -s tools/title_screen_test.gd -- --mobile-runtime` and `... --beta` | 381, 0 failed / 381, 0 failed |
| every `tools/*test*.gd` (49) serially with its header flags | all exit 0 with 0 FAIL, except the baseline: human_shot_choice_tests 1 FAIL ("tap/hold boundary at 0.18 s of a 0.45 s charge"); autopose_handles_tests prints its studio_viewport.gd:646 script error and passes (54, 0 failed); beta_report_test's "SCRIPT ERROR" text is a PASS label. Includes rule_tests 22, fault_tests 62 (1 known gap), flight_tests 22, pause_menu_test 153, shot_trial_test 86, court_home_test, open_play_screens_test 434, you_screen_test, locker_screen_test, tournament_screen_test |
| `OBJ=... WHY=... with_lock.sh tools/bench.sh s4hw_off 60` + `pose_diff` | 0 script errors (also the match-load compile check); IDENTICAL within 1.00 mm against s4-trials-locks' `bench_s4locks_rf_off` and s4-court-board's `bench_s4cb_off`. The named reference `pickleball-godot-swarm/logs/bench_swarm_base2.pose.jsonl.gz` is no longer on disk, and both of those runs were logged IDENTICAL to it. Points 3 / serves 4 / rally 7.0 s. Verdict in docs/BENCH_LOG.md |
| budget (same run) | scoped tick 2.68 ms (budget 3, OK); worst tick mean 7.6 / p90 8.4 ms (over 6 ms, as on the base: not raised) |
| windowed (lock, `PIXEL_PROFILE_ROOT=user://swarm_test/windowed/`, run_mac.sh, 25 s, game_errors.sh) | one line: the title's existing MenuBallScene "Interpolated Camera3D ... (possibly benign)" warning |
| `python3 tools/perf_report.py` (windowed run) | `proc.title_screen` 0.00 ms avg per frame, 0.0 worst (no new per-frame work). Title 0.7 ms per frame |

What stage4_home_test proves, at 720x1280, 375x667 and 390x844 where layout is checked:
- Court home on: the board has the tab bar. Each of Play / You / Locker is inside the viewport and safe area
  and >= 44 pt both ways. PLAY is docked above the bar, and the bar sits at the bottom of the safe area. The
  whole board passes the layout checks with the tabs. The menu's and the board's player cards have no
  looks dot.
- The Play tab keeps the board. The You tab opens You over the board (in `_overlay`, board in
  `_home_board`, no Locker entry), and Back returns to the board with its tab bar. The same goes for the
  Locker tab and for the PauseController's back. A tab under the board's own You does nothing. You and the
  Locker pass layout at all three sizes.
- Tournament: the cup opens over the board. START CUP saves a cup with the board's Rated flag, and the cup
  screen passes layout. PLAY SEMIFINAL shows the matchup with "Semifinal" in its round line and sets the
  `open_play_lineup` event "tournament", and the court loads. Back on the ready matchup returns to the
  cup with the load dropped, and Back on the cup returns to the board. The same holds with court home
  off, from the Open play board.
- You (tab) -> Shot book -> ROLL_DINK detail -> TRIAL sets `shot_trial` {ROLL_DINK, trial, speed} and starts
  the load, with `local_doubles` false and no practice / lesson / lineup metas. The real entry
  (prewarm, MatchEntryGate, with a draw stand-in because headless has no renderer, as
  open_play_screens_test does) opens the match with `ShotTrial` (key ROLL_DINK, mode trial), and the
  drill starts. 90 frames later the match runs: not paused, no held contact continuation. The pause
  menu's Main menu returns to the title, which takes `return_to_shot` and reopens You -> Shot book ->
  ROLL_DINK detail over the board. Three backs return to the board, which still has its tab bar.
- Court home off: no tab bar anywhere, and the player card carries the looks dot. `return_to_shot` reopens
  the detail on the menu's You. The player card opens You with its Locker entry; You -> Locker, and back,
  back returns to the menu. The trial goes the same way from the menu's You, through the match and back.
- title_screen_test, court home off: the menu has exactly today's rows (beta: player card, PLAY DOUBLES,
  Open play, Singles, Practice, Controls lesson, Settings, Send report; not beta: Pose Studio in place
  of Send report). No tab bar on the menu, and the Open play board has none. `_fail` clears `shot_trial`.

Taps from the home screen (the one with PLAY), counted by the test:

| Screen | Court home on (board home) | Court home off (menu home) |
|---|---|---|
| You (badges) | 1 | 1 |
| Locker | 1 | 2 |
| Shot book | 2 | 2 |
| Shot detail | 3 | 3 |
| Trial / Practise / Watch running (the action on the detail) | 4 | 4 |
| Settings | 1 | 1 (menu row) |
| Court board | home | 1 |
| Tournament | 1 | 2 |
| Cup matchup, saved cup (cup screen opens on PLAY SEMIFINAL) | 2 | 3 |
| Cup matchup, first cup (START CUP counted) | 3 | 4 |

## Not checked

- On a phone: the tab bar against the home indicator, and the trial entry from the title with a real renderer
  (the headless entry gate needs the draw stand-in).
- A full trial to its fifth landed shot from the title: shot_trial_test covers the drill itself.
- `Locker.apply_to_settings()` with something equipped on a real profile at title start (locker_tests covers apply).
- Watch 1/4x and Practise from the title: they use the same `_start_shot` path. Only kind "trial" was run end to end.

## Decisions

- The tab bar lives on the home board, so it shows only with `interface.court_home` on. With it off the Beta 1 menu is exactly today's and You opens from the player card. In a match the board keeps its top bar and no tab bar. Reason: the lead's point (f); the tabs are home navigation.
- You and the Locker from a tab cover the board, tab bar included, and Back returns to it. The bar does not stay visible over them. Reason: both screens own a full-screen backdrop and a docked Back (other packages' files), and rule 8's "back is one tap" holds either way.
- Rule 8 is read as "every screen within three taps of the screen with PLAY". Starting the drill is the action on the third screen (the detail), the fourth tap. Reason: the trial is a match, not a menu screen, and `return_to_shot` brings you back to the detail in zero taps.
- Back on a ready cup matchup returns to the cup screen, not the board. Reason: the matchup came from the cup. In the match, open_play_match.gd does the same.
- The cup screen with no saved cup shows its designed START CUP state; the title does not create a cup on open. Reason: opening a screen should not write the save; START CUP does.
- Rule 8 does not apply to the first-time START CUP: with no saved cup and court home off, Open play -> Tournament -> START CUP -> PLAY SEMIFINAL is 4 taps to the matchup (3 with court home on). START CUP is a one-time setup action, like the trial's start on the detail; every later visit opens on the saved cup and reaches the matchup in 3 (2 with court home on). Reason: creating the cup on open would write the save without a tap (decision above), and the cup screen is another package's file.
- Mode "trial" loads like singles and drops `open_practice`, `controls_lesson` and `open_play_lineup`. Reason: game.gd forces singles for a trial anyway, and a stale entry meta would start the wrong flow.
- The title test's profile moved from `user://s1_tests/title/` to `user://swarm_test/s4-home-wiring/title/`. Reason: the brief keeps tests under the package folder. user:// is shared by every worktree.

## Plan corrections

- None to docs/GAME_INTERFACE_UPDATE.md. One integration bug was found and fixed (see Outside my files). A trial started from the title through `MatchEntryGate` held the match: the gate emits `completed` from the start of a physics frame, and `ShotTrial._begin` fed the drill right there. The contact authority then raised "Unresolved contact continuation: ordered native interval identity changed" every few frames, and `contact_reset_required()` kept the tree paused. shot_trial_test could not see it, because it instantiates game.tscn without the gate.

## Hand-off

- On the phone, with Settings > `interface.court_home` on: check that the Play · You · Locker bar clears the home indicator and is easy to reach. Open Shot book > a locked open shot > TRIAL from the title, check that the drill starts and plays, then tap LEAVE and check that you land back on that shot's detail.
- Same on the phone with court home off (the default): player card > You > Shot book > TRIAL, and Open play > Tournament > START CUP > PLAY SEMIFINAL > Tap when ready.

## Outside my files

- `scripts/progress/shot_trial.gd` (s4-trials-locks' file), one line in `_begin_when_ready`. After the entry gate's `completed`, the drill now starts on the next `process_frame` (as the direct entry does) instead of inside the gate's physics-frame release. Without it, every trial started from the title holds the match (see Plan corrections). shot_trial_test still passes (86, 0 failed). The match loads this file, so the switch-off bench was run: IDENTICAL.
- `docs/BENCH_LOG.md`: the s4hw_off entry and its verdict.

## Review fixes

- tools/stage4_home_test.gd, cup tap count (should-fix, real): `_cup_flow` reset `_taps` to `menu_taps + 1` after START CUP, so the START CUP tap was never counted and the first-cup matchup logged 3 / 2 against a `<= 3` check that could not fail. Now START CUP counts like every tap. The test runs the cup twice per home: first cup (profile `cup_active` cleared, START CUP pressed, limit menu taps + 3, logged "first cup") and saved cup (limit 3). Counts measured: home on 3 / 2, home off 4 / 3. The tap table and a Decision line now say this. No game file changed, so no bench.
- Rerun after the fix: smoke and smoke `-- --mobile-runtime --beta` (baseline line only); stage4_home_test 343 checks, 0 failed; title_screen_test 381 / 0 with and without `--beta`; rule_tests 22 / 0; fault_tests 62 / 0 (1 known gap); flight_tests 22 / 0; pause_menu_test 153 / 0.
