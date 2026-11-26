# s4-you-hub

Stage 4, Screens row 7 (You: badges), the way into rows 8, 9 and 11 while there is no tab bar
("Before that, You opens from the player card"), and rule 9 (red badges cleared when seen).
Branch `swarm/s4-you-hub`.

## Built

- `scripts/ui/you_screen.gd`:
  - `setup(progress_view, options := {})` (the one-argument call of top_bar.gd / court_board.gd
    `open_you()` / title_screen.gd `_open_you()` works unchanged) and `set_options(opts)`.
    Options (`DEFAULT_OPTS`): `{"locker_entry": true, "in_match": false}`.
  - **Hub entries**: row `Entries` right under the rating badge with two quiet blue buttons, `Shot book`
    and `Locker`, side by side, 88 units (45.8 pt) tall, 176 pt wide each on a 375 pt phone.
    `{"locker_entry": false}` hides the Locker entry (the Shot book then takes the full row) and makes
    `open_locker()` a no-op.
  - **Red dots** (`RedDot.attach`, text "NEW" for one, the number for more): Shot book =
    `ProgressService.new_items("shots").size()`, Locker = `Locker.new_looks(level).size()`. Re-placed
    at the end of each fit and once on the next frame. Refreshed when a sub-screen closes and when a
    shot detail opens.
  - **Sub-screens** as You's own child, one at a time (`sub`): `open_shot_book()` builds
    `ShotBookScreen` from `ShotBook.view(saved progress)` with `{"in_match": opts.in_match}`;
    `open_locker()` builds `LockerScreen.setup(level)`. Back in either returns to You (meta
    `on_close`). `You._on_close()` (Back key / swipe, and Escape, which the court board and the
    title's PauseController route to `_on_close`) closes the open sub-screen first. The Shot book in
    turn closes an open detail first, so the order is detail, then book, then You.
  - **Shot book host**: `detail_opened(key)` -> `ProgressService.mark_seen("shots", [key])` and the
    dot follows. The book's `watch_requested(key, speed)` / `trial_requested(key)` /
    `practise_requested(key)` come out as the new signal
    `shot_action(kind: String, key: String, speed: float)`, with kind `watch` / `trial` / `practise`
    and speed 0.0 for the last two.
  - **Badges section** (replaces the Stage 3 "coming later" card), from `Badges.view(saved progress)`:
    the looks-only line (`Badges.WORDS.looks_only`), then the earned badges, highest tier first. Each
    is a row with its name, a gold `NEW` word while unseen, a tier chip with the tier word
    (Bronze / Silver / Gold, chip edge from `ShotBookScreen.tier_colour`), and its next target
    ("Gold: the top tier" at Gold). Then "Still to earn" and the rest, each with its next target
    ("3 of 5 wins to Bronze"). A fresh profile gets the designed empty card `BadgesEmpty`: "No badges
    yet. Your first targets:" with Regular 10 games, Winner 5 wins and Rally Keeper 10 shots, each
    "for Bronze". After the section is built while You is visible (or when You becomes visible),
    `ProgressService.mark_seen("badges")` clears the saved marks once. The NEW words stay on that build.
  - The Boards empty state (Stage 5) is unchanged. Words are in `WORDS`, colours and buttons come from
    `UiTheme`. There is no `_process`, no print, no network and no rating name.
- `tools/you_screen_test.gd` (1040 checks; it was 411): five progress states (empty, placement 3,
  settled, provisional, news) at 720x1280, 375x667 and 390x844, plus the hub behaviour at
  720x1280 and 375x667. It writes only under `user://swarm_test/s4-you-hub/`.

## Files

- scripts/ui/you_screen.gd
- tools/you_screen_test.gd
- docs/swarm/packages/s4-you-hub.md
- docs/BENCH_LOG.md (the bench's own entry and its Verdict)

## Checks (command and result)

All checks ran in `/Users/arjomagno/Documents/github-repos/pickleball-godot-swarm-wt/s4-you-hub`, with `G` = the toolchain Godot.

- Smoke: `"$G" --headless --path . --quit-after 600 | grep -iE "script error|parse error|error:"`.
  Result: exactly `ERROR: 2 resources still in use at exit` (the baseline).
- `"$G" --headless --path . --fixed-fps 60 -s tools/you_screen_test.gd -- --mobile-runtime`: **1040 checks,
  0 failed**, exit 0. Besides the "ObjectDB instances leaked" warning (the same as on the base), it printed nothing else.
  - Fresh profile: badges empty state with the three first targets; entries present; no red dots.
  - News profile (settled, `Badges.apply` earned 7 badges, one shot opened in matches and unseen, Level 7
    with 6 new looks): the Shot book dot reads "NEW" and the Locker dot reads "6". Each dot sits inside its
    entry, clear of the caption, in white sans at 14 pt or more. The earned chips carry the tier word,
    highest tier first, and the NEW word shows. Showing the badges cleared `seen.badges`.
  - A tap on Shot book opens it as You's child, covering You. Its Back returns to You, and the dot stays.
    `open_detail(key)` clears the saved mark and the dot. `shot_action` gives
    `[watch, key, 0.25]`, `[trial, key, 0.0]`, `[practise, key, 0.0]`.
  - `_on_close` closes the detail, then the book, then You. A tap on Locker opens it. A second open while it
    is up does nothing. Back from the Locker returns to You and clears its dot. Reopened, You shows no dots
    and no NEW words.
  - `{"in_match": true}`: the detail of a locked trial shot (CHIP_RETURN) shows Back only. The default shows TRIAL.
  - `{"locker_entry": false}`: no Locker entry and `open_locker` does nothing. The Shot book entry
    measures 354 x 45.8 pt, inside the viewport and safe area. `set_options({})` brings the Locker entry back.
  - At every size and state: every action is inside the viewport and safe area, touch targets are at least
    44 pt, body text is at least 14 pt, the pixel font is on headings only, nothing is wider than the column,
    the scroller reaches the last section and Back stays docked.
- Every `tools/*test*.gd` (44) was run with its header's flags, serially. All exited 0 with no FAIL line except
  the baseline `tools/human_shot_choice_tests.gd` (1 FAIL, "tap/hold boundary at 0.18 s of a 0.45 s
  charge"). Other output:
  - `tools/autopose_handles_tests.gd` prints its baseline studio PackedByteArray script error (the same line
    twice) and passes, 54/0.
  - `beta_report_test`'s only "script error" text is a PASS label.
  - The runs include: rating_brand_test 16/0, court_home_test 224/0, title_screen_test 371/0 (the player card
    opens You), open_play_screens_test 322/0, rule_tests 22/0, fault_tests 62/0 (1 known gap),
    flight_tests 22/0, pause_menu_test 153/0, shot_book_screen_test 1083/0, locker_screen_test 436/0,
    reward_ui_test 234/0.
- Bench (switch-off, also the match load / compile check), under the team lock:
  `OBJ=... WHY=... tools/bench.sh s4youhub_off 60`. Result: 0 script errors; points 3, serves 4, rally 7.0 s.
  `python3 tools/pose_diff.py .../pickleball-godot-swarm/logs/bench_swarm_base2.pose.jsonl.gz logs/bench_s4youhub_off.pose.jsonl.gz`:
  **IDENTICAL within 1.00 mm**. Budget: scoped tick 2.83 ms (budget 3, OK); worst tick mean 8.3 / p90
  8.6 ms (over 6 ms, as on the base). The Verdict is filled in docs/BENCH_LOG.md.
- Windowed check (`with_lock.sh bash -c 'tools/run_mac.sh; sleep 25; pkill ...; tools/game_errors.sh'`): no
  errors. The one line was the title's existing MenuBallScene "Interpolated Camera3D ... (possibly benign)" warning.
- proc.* cost: none. You records no PerfMonitor label. It is event-driven with no `_process`: work
  happens only on build, taps and one one-shot `process_frame` re-place of the dots.

## Not checked

- On a phone: real safe-area insets, touch scrolling of the longer You page (15 badge rows now),
  and the look of the dots.
- The full menu path driven in one test (title -> player card -> You -> Shot book -> detail). title_screen_test
  proves player card -> You (YouScreen in `_overlay`), and you_screen_test proves You -> Shot book -> detail
  and You -> Locker on a YouScreen built the same way. Not joined, because a title test on a fresh profile
  goes through first launch and settings writes.
- Escape as a key event on You itself: You has no key handler. The court board's `_unhandled_input`
  and the title's PauseController call `_on_close`, and the test checks the close order through `_on_close`.
- Nothing listens to `shot_action` yet. Until s4-trials-locks / s4-home-wiring connect it, Watch / Trial /
  Practise in a detail reached from You emit into nothing.

## Decisions

- Entries sit inside the Rating section, right under the rating badge, not after the whole section. Reason: the trend and confidence lines would push them below the fold on a 667 pt phone; "near the top, under the rating".
- You reads the saved raw progress (`PlayerProfile.get_progress()`, migrated) for Badges.view and ShotBook.view. Reason: callers pass ProgressBook.view, which has no `badges.earned` or `shots`; keeping `setup(view)` unchanged means You loads them itself.
- The badge NEW words stay on the build that cleared them. Reason: the player should see what was new the one time it is shown (rule 9: cleared when seen, not before).
- Badge marks clear when built while visible or when You turns visible (`visibility_changed`). Reason: s4-home-wiring may host You as a hidden tab; a hidden build is not "seen".
- Fresh-profile first targets are Regular, Winner and Rally Keeper. Reason: they are the Bronzes a new player reaches first by just playing; listed in `FIRST_TARGETS`.
- The rest of the badges are listed under the empty card too, each with its target. Reason: the brief asks for the rest with their next target; the card says where to start.
- Dots get meta `own_sizes`, and You re-places them after each fit and on the next frame. Reason: CourtBoard.apply_sizes otherwise re-sized the dot's label, and a caption can move without its entry resizing, which left the dot partly outside the entry (found by the test).
- `shot_action` speed is 0.0 for trial and practise. Reason: one signal shape; only watch has a speed.
- `in_match` defaults to false for every caller today, including the court board in a match. Reason: the brief names the option; which host sets it is the wiring packages' call.

## Plan corrections

- None.

## Hand-off (what a person must do, exactly)

- In the Stage 4 TestFlight phone pass:
  1. Tap the player card, then Shot book, then a shot.
  2. Tap Back twice. You should be back on You.
  3. Tap Locker, then Back.
  4. Check that the red dots sit clear of the captions and inside the notch-safe area.
  5. Scroll to the badges.

## Outside my files

- docs/BENCH_LOG.md: the bench script appended its entry, and I filled in its Verdict (the bench rules require it).
