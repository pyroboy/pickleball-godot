# s4-foundation

Stage 4, "Reasons to return": the data layer and the one new gameplay switch. Progress format 2,
the first-win bonus, the one daily challenge, per-shot match counts (ShotTracker), the reward list
every screen shows, NEW marks, medals and the King reign record. No new screen; one new row in
Settings > Beta debug. No class_name anywhere: preload by path.

## Built

- `gameplay.shot_locks` (scripts/ui/settings.gd DEFAULTS, default `false`, commented: on = a shot the
  Shot book still has locked is withheld from your own play and plays as its plain parent shot; off =
  every shot plays as today, the book only records). A non-bool saved value reads false. Nothing in
  this package reads it. Settings > Beta debug: a checkbox row right after the court home row,
  caption `S4_WORDS.shot_locks_label` "Lock shots until unlocked (test)", plus a one-line note
  (`S4SwitchNote`, 16 px = 14.1 pt at 375 pt).
- `scripts/progress/progress_book.gd`: `VERSION 2`. New sections in `empty()` and `migrate()`:
  `shots {}` and `badges {}` (owned by shot_book.gd / badges.gd, carried through migrate as deep
  copies when they are Dictionaries, else `{}`), `daily` (`Daily.new_state()` = {date, id, done,
  done_total, first_win_date}), `cup` {played, gold, silver, bronze, best ""|bronze|silver|gold},
  `king` {best_reign}, `seen` {shots: [], badges: []}. Version 1 and version 0 files keep everything
  they had; broken Stage 4 sections reset to defaults; seen ids dedupe, non-strings dropped.
  - `MODES` gains `"tournament"` (counts like open play; rated from `summary.rated`).
  - First-win bonus: a counted, won, not-left-early game whose date differs from
    `daily.first_win_date` doubles its Level XP and sets `first_win_date`; `outcome.first_win_bonus`.
  - Daily: `Daily.apply` on every counted game; when done for the first time today `Daily.BONUS_XP`
    (100) joins the same Level add; `done_total + 1`; `outcome.daily_done`, `outcome.daily` (the view).
  - `outcome.xp_gained` (the whole Level add) and `outcome.rewards`; every Stage 3 key kept.
  - Rewards `{kind, id, big, title, line, tier: int}` from `reward()`: `level_up` (big, id
    `level_<n>`, "Level n"), `first_win` (small, "+n XP"), `daily` (small, "<challenge>: +100 XP"),
    `record` (small, one per `records_broken`, plus `king_reign`), `medal` (small, tier 1-3). Words
    in `REWARD_WORDS`.
  - `apply_event(progress, event)` -> {progress, outcome: {rewards}}: `medal` (cup counts, best),
    `king_reign` (best_reign = max; record reward only when an earlier non-zero best is beaten),
    `trial_passed` and unknown kinds change nothing.
  - `add_new(progress, area, id)` (dedupes; areas shots / badges), `clear_new(progress, area, ids := [])`.
  - `view(progress, today := "")` adds `daily` (Daily.view), `cup`, `king`, `new` {shots: n, badges: n}.
  - Header documents PROGRESS v2, the SUMMARY's new keys and the OUTCOME / REWARD shape.
- `scripts/progress/daily.gd` (new, pure, no clock): 8 challenges in `WORDS` / `CHALLENGES`
  (win a game; 10-shot rally; 5 PERFECT; land 8 dinks from summary.shots DINK and *_DINK; win 5
  points; play a Rated game; win on the challenge court, court_rule 1; 10 PERFECT or GOOD).
  `today_id(date)` from its own FNV-1a 32-bit hash of the date's bytes; `new_state()`,
  `normalized()`, `view(state, date)` -> {id, text, done, first_win_claimed}, `apply(state, summary)`
  -> {state, done_now}, `met(id, summary)`, `dinks_landed(summary)`, `BONUS_XP 100`. No streak field.
- `scripts/progress/shot_tracker.gd` (new RefCounted): `track(ball, you_actor_id, you_team, you_node := null)`,
  `untrack()`, `note_timing(word)`, `point_ended(ending)`, `reset()`, `counts()`, signal
  `shot_done(key, perfect, landed)`, static `in_other_court(position, other_sign)`. Key read
  synchronously in `actor_hit_paddle`: `profile.withheld_style` when non-empty, else
  `ShotNames.classify(...)`; the meta is never removed. Landed as in the brief (bounce inside the
  other half, lines in, or a touch by the other team; own-side or out bounce, own team touch, or your
  own error ending = not landed; a ball still in the air when the point ends counts landed when your
  team won it and it was not your error).
- `scripts/progress/match_stats.gd`: owns a ShotTracker on `game.ball`; SUMMARY gains `shots`,
  `court_rule` (lineup.court_rule, an int; see Review fixes), `event` (lineup.event); `mode()` is `"tournament"` when lineup.event
  is "tournament". Still never created under autoplay; practice and lessons still skipped.
- `scripts/progress/progress_service.gd`: `static var RULE_PATHS` (shot_book.gd, badges.gd); after
  apply_match each existing script with `apply` is called with ctx {summary, outcome, event {}, date};
  rewards appended, sorted big first (`sort_rewards`); saved once. `record_event(event)` ->
  {rewards, saved} (sets `last_event_rewards`). Rewards with `"achievement"` go to
  `CloudSave.backend().report_achievement(id, 100.0)`. `new_items(area)`, `mark_seen(area, ids := [])`,
  `view(today := "")` (fills today's date). `last_outcome` keeps rewards.
- Tests: `tools/progress_model_tests.gd` 52 -> 121 checks; `tools/match_stats_tests.gd` 35 -> 47;
  new `tools/daily_tests.gd` (47); `tools/settings_keys_test.gd` 176 checks (shot_locks added);
  fixtures `tools/fixtures/rule_fixture_a.gd`, `rule_fixture_b.gd`, `rule_no_apply.gd`, and
  `stage3_profile_v1.json` (a real profile.json written by Stage 3's progress_book.gd through
  PlayerProfile.save_progress: envelope, checksum and all).

## Files

- scripts/ui/settings.gd, scripts/ui/settings_panel.gd
- scripts/progress/progress_book.gd, progress_service.gd, match_stats.gd
- scripts/progress/daily.gd (+ .uid), scripts/progress/shot_tracker.gd (+ .uid)
- tools/progress_model_tests.gd, tools/match_stats_tests.gd, tools/settings_keys_test.gd,
  tools/daily_tests.gd (+ .uid)
- tools/fixtures/rule_fixture_a.gd, rule_fixture_b.gd, rule_no_apply.gd (+ .uid each), stage3_profile_v1.json
- docs/swarm/packages/s4-foundation.md, docs/BENCH_LOG.md (bench entry)

## Checks (command and result)

All from the worktree, `G` = the toolchain Godot.

- Smoke `"$G" --headless --path . --quit-after 600 | grep -iE "script error|parse error|error:"`: only
  `ERROR: 2 resources still in use at exit` (baseline).
- `"$G" --headless --path . -s tools/progress_model_tests.gd`: 121 checks, 0 failed, exit 0. Seen: first win
  doubles 76 -> 152 XP; daily + first win on a "win" day = 2 x 88 + 100 = 276 XP; rules ran a then b with the
  missing path and the file without apply skipped; the achievement reached the CloudSave stand-in; the Stage 3
  fixture (4 rated games, 6 games, version 1) loads with save_problem "" and saves back as version 2 with
  5 rated / 7 games, save_problem "".
- `"$G" --headless --path . -s tools/match_stats_tests.gd`: 47 checks, 0 failed, exit 0. Shots from fake hits:
  THIRD_DROP {1,0,1}, DINK {3,2,2}, ROLL_DINK (withheld) {1,1,0}, THIRD_DRIVE {1,0,0}; court_rule 1, event and
  mode tournament; the shot_profile meta is left in place.
- `"$G" --headless --path . -s tools/daily_tests.gd`: 47 checks, 0 failed, exit 0 (hash of 2026-11-27 =
  4279824600; a year of dates uses all 8 challenges).
- `"$G" --headless --path . -s tools/settings_keys_test.gd -- --mobile-runtime`: 176 checks, 0 failed, exit 0
  (shot_locks default false, non-bool reads false, `--set=gameplay.shot_locks=true` pins it in the child run,
  Beta debug row after court home, 14.1 pt label and 50 pt switch at 375x667).
- Every `tools/*test*.gd` (37) with its header's flags, run serially: all exit 0 with no FAIL line except the
  baseline `tools/human_shot_choice_tests.gd` (1 FAIL, "tap/hold boundary at 0.18 s of a 0.45 s charge").
  `tools/autopose_handles_tests.gd` prints its baseline studio_viewport.gd script error and passes;
  `tools/beta_report_test.gd`'s only "SCRIPT ERROR" text is a PASS label. Includes rule_tests, fault_tests,
  flight_tests, pause_menu_test, rating_brand_test (all exit 0).
- Bench `OBJ=... tools/bench.sh s4found_off 60` under the team lock, then
  `python3 tools/pose_diff.py .../bench_swarm_base.pose.jsonl logs/bench_s4found_off.pose.jsonl`: IDENTICAL within
  1.00 mm (1800 of 1800 ticks), 0 script errors, points 3 / serves 4 / rally 7.0 s as the base (this also loads
  the match: the compile check). Budget: scoped tick 2.67 ms (budget 3, OK); worst tick mean 7.8 / p90 8.3 ms
  (over 6 ms, as on the base). No switch-on run: nothing reads gameplay.shot_locks yet.
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`) under the lock: no errors; one title-menu
  physics-interpolation camera warning (benign, not from these files).
- No new screen, so no proc.* cost to report.

## Not checked

- On a phone. The Game Center mirror is checked only against the CloudSave stand-in; the iOS plugin
  does not exist yet (Stage 3 hand-off).
- ShotTracker in a real match with a human seat: the bench runs all-AI under autoplay, where
  MatchStats is not created. The tests drive it with a fake ball emitting the same signals.
- Nothing reads `gameplay.shot_locks` yet, so its "on" behaviour is not checked here (that is the
  shot-style package's switch-on bench).

## Decisions

- Serves are not counted in `shots`. Reason: a serve does not emit `actor_hit_paddle` (scripts/ball.gd `serve` / `set_actor_serve_identity`), and the serve is rally hit 1 as in match_feel.gd.
- `depth` for classify is your seat's z when a Node3D is passed to `track`, else the ball's z at contact. Reason: `track` gets an actor id, not the hitter node; the ball is at the paddle when the signal fires.
- The other team's half comes from `court_side` (0 -> negative z, 1 -> positive z), matching `Ball.record_bounce_side`. Reason: the ball's own rule for "the receiver's side".
- A shot still in the air when the point ends is landed when your team won the point and it was not your error. Reason: the opponents faulted or were hit, so it was a good ball.
- A ball that bounced in and was not returned settles landed on the second bounce. Reason: that is the next event and it is a winner.
- Rule files always run after apply_match; `ctx.outcome.counted` tells them whether the game counted. Reason: the brief puts no condition on the call; a rule decides.
- `ProgressBook.view(progress, today := "")` keeps the old one-argument call; `ProgressService.view()` fills today's date. Reason: the book reads no clock, and the top bar and board already call `view(progress)`.
- Daily challenges are never met by a game left early. Reason: it was not finished.
- `first_win` reward line shows the bonus XP (the base game XP), not the doubled total. Reason: it names what the bonus gave.
- Medal reward tier: bronze 1, silver 2, gold 3; Book rewards otherwise tier 0. Reason: one scale with badge tiers.
- `gameplay.shot_locks` reads false for any non-bool saved value. Reason: the safe default is today's play.
- A short note under the Beta debug switches explains shot_locks. Reason: the other test switches have one.

## Review fixes

- Finding (should-fix, match_stats.gd:248, court_rule read from lineup.rule): real. GDScript
  int("Winners stay and split") is 0 and int("3 wins") is 3, so the display text decided the number,
  and a King package setting lineup.rule = 1 would have printed "1" on the court board and matchup card.
  Fix: `MatchStats._court_rule()` reads `lineup.court_rule` and only when it is an int or float, else 0;
  lineup.rule is never read. progress_book.gd's SUMMARY header says so. Logged under Plan corrections.
- Test: tools/match_stats_tests.gd now sets lineup.court_rule = 1 beside rule text "3 wins and split"
  (expects 1), and a game whose lineup has only rule text "1 game, winners stay" (expects 0; the old code
  gave 1).
- Rerun after the fix: smoke (baseline line only); match_stats_tests 47/0 failed; progress_model_tests
  121/0; daily_tests 47/0; settings_keys_test 176/0; rating_brand_test 16/0; rule_tests 22/0;
  fault_tests 62/0 (1 known gap, as before); flight_tests 22/0; pause_menu_test --mobile-runtime 153/0;
  bench `tools/bench.sh s4found_fix_off 60` under the team lock, pose_diff vs swarm_base IDENTICAL within
  1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s (verdict in docs/BENCH_LOG.md).

## Plan corrections

- The brief's contract "court_rule = int(game.lineup.get("rule", 0))" is wrong: open play already puts
  display text in lineup.rule ("Winners stay and split", open_play_court.gd:39/:241, copied by game.gd:420,
  shown by court_board.gd:274 and matchup_card.gd:56/128). The court's rule NUMBER lives in its own
  field `lineup.court_rule` (int: 0 plain, 1 challenge court); lineup.rule stays display text. A King /
  challenge-court package sets lineup.court_rule = 1 (and may set its own words in lineup.rule).
- Code-level: the brief's "rally_hit" for classify has no serve to count (see Decisions); trial and shot-book packages should expect no SERVE key from ShotTracker.

## Hand-off

- None for this package. (Game Center achievement ids reported by badges.gd reach the plugin only
  once a person builds the iOS plugin with the Apple Developer account: Stage 3's hand-off.)

## Outside my files

- docs/BENCH_LOG.md: the bench script appends its entry; Verdict filled in.
