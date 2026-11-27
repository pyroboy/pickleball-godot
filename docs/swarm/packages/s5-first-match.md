# s5-first-match

Stage 5 first-match rule lessons (two-bounce, kitchen, score) taught by doing, the Name and look
screen, and the one-time play-record question, all in the first-launch flow
(docs/GAME_INTERFACE_UPDATE.md Screen map "First launch - Controls lesson - Name and look",
Screens rows 2 and 12; docs/NORTH_STAR.md Rules "the first match is the tutorial").

A first builder was cut off by a network error; its uncommitted work was committed as a
checkpoint (unverified), the branch was merged with swarm/integration (s5-share-card and the
rating prompt edit: no conflicts), then the work was checked, corrected and finished here.

## Built

- **First-launch flow** (`scripts/ui/first_launch.gd`): steps question -> lesson offer -> Name and
  look -> play-record question, each shown only while due (`next_step()`). The lesson offer has
  three choices: "Start the lesson" (controls, then the rules), "I already play pickleball"
  (controls only; profile `knows_rules` = true), "I know the controls" (no lesson; goes straight on
  to Name and look). A lesson closes the overlay and starts the match; back at the title the
  overlay opens again (the title already reopens it while `should_show()` is true) and goes
  straight to the steps still due. `should_show()` = writes allowed and (question due or lesson
  offer due or no saved name or record not asked), so existing testers see the name and record
  steps once. Back: question = Skip (closes), lesson offer = "I know the controls" meaning,
  closes (today's meaning on both); Name and look = saves nothing, moves on (asked again next
  launch); record question = No thanks. Record step words: "Keep a play record?" / "It stays on
  this phone and is sent only if you press Send report. See or delete it in Settings."; "Keep a
  record" (lime) = `Analytics.set_opt_in(true)`, "No thanks" (quiet, has the focus) = false.
  Default off. File re-indented with tabs (it was one-space indented).
- **Name and look** (`scripts/ui/name_look.gd`, a Control the first-launch overlay shows in place
  of its panel): heading, one body line, a LineEdit (max `PlayerName.MAX_LENGTH`, phone keyboard,
  no context menu), PICK A LOOK with six tiles in two columns in `Locker.OPENS_AT.character` order
  (portrait via `CourtBoard.portrait(id, "blue")`, name via `Locker.item_name`), the first picked
  (lime frame + the word PICKED), a "Looks only" note, CONTINUE docked last (lime,
  `UiTheme.make_primary`), enabled once `PlayerName.sanitize(text)` is not empty. Continue:
  `PlayerName.save(text)` then `Locker.set_starter(id)`, emits `finished(true)`. The keyboard:
  `_process` runs only while the field has focus (or the keyboard is still up) and reads
  `DisplayServer.virtual_keyboard_get_height()`; with it up the panel's bottom sits 16 units above
  the keyboard, and when the whole panel cannot fit there the body, tiles and note fold away until
  it goes down (field and CONTINUE stay). Tests fake the height with `keyboard_override_px`.
- **Starter look** (`scripts/progress/locker.gd`): `"starter"` key in the locker state (default "",
  VERSION stays 1, an older save or unknown id reads ""), `starter()`, `set_starter(id)` (saves
  starter + equips it as the character, `apply_to_settings()`; refuses unknown/empty ids). The
  starter is open from Level 1 in `items()` / `is_open()`, never listed by `new_looks()`, and not
  in `next_openings()` (it is open). Looks only, no gameplay key.
- **Your name on screens**: `scripts/ui/top_bar.gd` player card shows `PlayerName.shown(WORDS.you)`
  (set at build and on every view refresh); `scripts/ui/court_board.gd` `you_player()` row name is
  `PlayerName.shown(WORDS.you)`. `CourtBoard.WORDS.you` itself unchanged; matchup and HUD keep "You".
- **Controls lesson done card** (`scripts/ui/controls_lesson.gd`): LEARN THE RULES above KEEP
  PLAYING / MAIN MENU; lime unless profile `knows_rules` (then quiet blue and KEEP PLAYING is the
  lime one). Press: hides the controls coach, adds `rules_lesson.gd` (loaded at press time) to the
  game as "RulesLesson", `setup(game)`; a second press adds nothing.
- **Rules lesson** (`scripts/ui/rules_lesson.gd`), the controls lesson's shape: CanvasLayer 55,
  coach card in the left column under the score/serve pills placed from `Layout.safe_rect`, clear
  of the stick / HIT zones and the right-hand pills (mirrored pads too), SKIP until done, default
  process mode (pause stops it), text changes on events only (`_process` only counts a short note
  down), `proc.rules_lesson` timed with `PerfMonitor.record`, all words in `WORDS`. Steps (RULES n/3):
  - TWO-BOUNCE: done when you hit a ball that had bounced (`not ball.was_volley`) as the 1st or 2nd
    `actor_hit_paddle` of the rally (the return or the third shot: the serve emits none). Your TWO_BOUNCE_RULE fault shows
    the rule line for 3.5 s.
  - KITCHEN: done when you volley (`ball.was_volley`) with `abs(player_left.z)` >
    `PickleballConstants.NON_VOLLEY_ZONE`. Your KITCHEN_VOLLEY fault shows the rule line.
  - SCORE: after a point (deferred, so the score has moved) the card asks "What's the score?" with
    three different calls (right one = server's score first; wrong ones = receiver first and one
    point off), the right one's place moves with the score; the hint explains the doubles third
    number. Right tap completes it; wrong shows "It is x-y: the server's score comes first. Again
    after the next point." and asks again after the next point. A point while the question is up
    re-asks with the new numbers. Never pauses the match.
  - Listens only: `game.point_finished(ending)` (ending.reason, ending.winner, ending.actor) and
    `ball.actor_hit_paddle`; reads `ball.was_volley`, the human's position, the score fields.
  - Done card "YOU KNOW THE RULES" with KEEP PLAYING (lime) / MAIN MENU
    (`PauseController.return_to_title()`). Once, on done or Skip: profile `rules_done` =
    {"two_bounce", "kitchen", "score"} bools and one play-log line {"event": "rules_lesson",
    "result": "done"|"skipped", "steps": n, "seconds": s} (in the analytics whitelist already). A
    match that ends first hides the coach and logs nothing.

## Files

- scripts/ui/first_launch.gd
- scripts/ui/name_look.gd (+ .uid)
- scripts/ui/rules_lesson.gd (+ .uid)
- scripts/ui/controls_lesson.gd
- scripts/progress/locker.gd
- scripts/ui/top_bar.gd
- scripts/ui/court_board.gd
- tools/rules_lesson_test.gd (+ .uid), tools/name_look_test.gd (+ .uid)
- tools/controls_lesson_test.gd, tools/title_screen_test.gd, tools/court_home_test.gd,
  tools/locker_tests.gd, tools/locker_screen_test.gd
- tools/stage4_home_test.gd (outside my files, see below)
- docs/BENCH_LOG.md (bench entry s5fm_off, verdict filled)
- docs/swarm/packages/s5-first-match.md

## Checks

All headless with the Godot 4.6.3 toolchain binary, in this worktree, after the merge.

- Smoke `--quit-after 600`: only `ERROR: 2 resources still in use at exit` (baseline); same with
  `-- --mobile-runtime --beta`.
- `tools/rules_lesson_test.gd -- --mobile-runtime`: 309 checks, 0 failed (controls steps -> LEARN
  THE RULES lime above KEEP PLAYING, >= 44 pt, coach hides, one RulesLesson sibling, layer < 100,
  inherit process mode; pause stops `_process`, unpause resumes; layout at 720x1280 and 375x667,
  also left-handed: inside viewport and safe area, clear of stick/HIT zones, score board, toolbar,
  serve/shot/speed pill regions, targets >= 44 pt, captions fit, text >= 14 pt, buttons stop taps,
  no button centre can start a pad touch; TWO-BOUNCE only on your bounced return or third shot (count driven by emissions);
  KITCHEN only on your volley from behind the line (both kitchens checked); fault lines for your
  own faults only; SCORE wrong then right, three different answers, server first, the buttons show
  them; done card, rules_done all true, one "done" line with 3 steps and seconds; no question after
  done; Skip on a fresh profile logs one "skipped" line and rules_done all false; knows_rules makes
  LEARN THE RULES quiet and KEEP PLAYING lime; test profile removed).
- `tools/name_look_test.gd -- --mobile-runtime --pin-settings`: 160 checks, 0 failed (step order
  for a fresh profile, the same profile after the lesson, an old tester profile, Start the lesson,
  I know the controls; Back on Name and look and on the record question; six tiles, two columns,
  Locker order, first picked, names and portraits; max length 12, phone keyboard; CONTINUE disabled
  for empty / spaces / symbols-only; sanitised name saved; starter saved, equipped, open at Level 1,
  mirrored to Settings; Keep a record turns Analytics on, Back = No thanks; layout at 720x1280 and
  375x667: panel in safe area, targets >= 44 pt, labels and field >= 14 pt, CONTINUE lime and docked;
  a faked keyboard at 42 % of the window: panel bottom above it, top in the safe area, field and
  CONTINUE shown (tiles folded at both sizes), back to centred and unfolded when it goes down).
- `tools/controls_lesson_test.gd`: 147/0. `tools/title_screen_test.gd`: 429/0 (three-choice offer;
  I know the controls -> Name and look; Back -> record question at both sizes; No thanks closes,
  asked and off; next launch only Name and look, Continue closes; nothing due after; after Start
  the lesson the name and record are still due). `tools/court_home_test.gd`: 299/0 (returning player
  has a name and a record answer; the YOU row shows the saved name). `tools/locker_tests.gd`
  110/0 (starter). `tools/locker_screen_test.gd` 440/0 (a starter shows open and ON at Level 1).
- `tools/stage4_home_test.gd` 343/0, `tools/court_board_s4_test.gd` 471/0,
  `tools/open_play_screens_test.gd` 434/0, `tools/you_screen_test.gd` 1440/0,
  `tools/rating_brand_test.gd` 16/0, `tools/rule_tests.gd` 22/0, `tools/fault_tests.gd` 62/0
  (1 known gap, baseline), `tools/flight_tests.gd` 22/0, `tools/pause_menu_test.gd` 153/0,
  `tools/human_shot_choice_tests.gd` 9 checks, 1 failed = the baseline tap/hold boundary FAIL.
- Bench `s5fm_off` (60 s, seed 1, serial under the lock): 0 script errors (match-load compile check;
  game.gd preloads controls_lesson.gd); pose_diff against the swarm base reference IDENTICAL within
  1.00 mm (max 0.000 mm); points 3 / serves 4 / rally 7.0 s as the base. Budget: scoped tick
  2.86 ms (budget 3, OK); worst tick mean 8.2 / p90 8.8 ms (over 6 ms as on the base, s5_final2
  8.1 / 8.7; nothing added per tick).
- Windowed check once (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`) with
  `PIXEL_PROFILE_ROOT=user://swarm_test/windowed/s5-first-match/` (writes landed there; folder
  removed after): no errors; one physics-interpolation warning on the title's menu ball camera
  ("possibly benign"), not from this package's files.

## Not checked

- On the phone: the real iOS keyboard height and the panel moving above it (only faked in tests);
  how the field behaves with the iOS keyboard's return key and autocorrect.
- The rules lesson in a real played match: steps were fed the game's own signals with test payloads
  (no human hits in a headless test). Whether new players actually reach KITCHEN (a volley from
  behind the line) in a short first match is untested.
- MAIN MENU on the rules done card was not pressed in a test (it leaves the match); it calls the
  same `PauseController.return_to_title()` as the controls lesson.
- The windowed run only showed the title with the first-launch question; it did not walk the steps.
- Landscape layouts (the game is portrait).

## Review fixes

All three review findings checked against the code and real; all fixed in `scripts/ui/rules_lesson.gd`,
with `tools/rules_lesson_test.gd` reworked so it catches each one (run against the old lesson code
it fails 17 checks; against the fixed code 318 checks, 0 failed).

1. TWO-BOUNCE counted the wrong contacts (blocking). Confirmed: `ball.serve()` and
   `scripts/game_serve.gd` launch the serve without `_record_paddle_contact` / `hit_by_actor`, so the
   serve emits no `actor_hit_paddle`; the return is contact 1 and the third shot contact 2. The
   window is now `TWO_BOUNCE_CONTACTS := [1, 2]`. The test no longer sets `_rally_contacts` by hand:
   the count comes only from emissions after a point, and a check reads `game_serve.gd` and
   `ball.gd`'s `serve()` to prove the serve path records no contact (the window rests on it). New
   cases: your bounced return when the AI served completes it; your bounced 4th shot does not.
2. A hidden lesson kept running after the match ended (should-fix). Confirmed: only `finished` was
   checked. Now `_on_paddle_hit`, `_on_point_finished`, `_ask_score`, `answer`, `complete` and the
   deferred `_connect_ball` return when `coach_hidden`, and `hide_coach()` disconnects from
   `point_finished`, `match_finished` and `ball.actor_hit_paddle`. Test: a lesson hidden by
   `match_finished` stops listening and, fed a point, a volley from behind the line and direct
   `complete()` calls, finishes, asks, saves and logs nothing; the KEEP PLAYING-hidden one is
   disconnected too.
3. A faulting hit reached the lesson after its own point (should-fix). Confirmed in code:
   `_record_paddle_contact` emits `hit_by_paddle`, the scorer ends the point synchronously
   (`point_finished`, then `_on_point_scored` sets `ball.is_in_play = false`; `_on_rally_pending`
   also clears it), and only then `actor_hit_paddle`. `_on_paddle_hit` now ignores contacts while
   `ball.is_in_play` is false and counts nothing for them. Chosen over `game.game_state` because
   `is_in_play` is cleared on both paths (scored and pending landing check). Test: after your
   TWO_BOUNCE_RULE fault, the volley from behind the line arriving with the ball out of play
   completes neither step and leaves the count at 0.

Checks rerun after the fixes: smoke baseline (one line, "2 resources still in use"), also
`-- --mobile-runtime --beta`; rules_lesson_test 318/0, controls_lesson_test 147/0, name_look_test
160/0, title_screen_test 429/0, court_home_test 299/0, pause_menu_test 153/0, rule_tests 22/0,
fault_tests 62/0 (1 known gap), flight_tests 22/0. No bench: `rules_lesson.gd` is loaded only when
LEARN THE RULES is pressed (`controls_lesson.gd` `load()` at press time), which needs the
controls_lesson meta the bench never sets, so no file a default match loads changed. No windowed
run for this fix round (listener logic only, covered headless).

## Decisions

- All six looks are choosable at the start; the one chosen stays open from Level 1, the others still
  open by Level (brief's call; no new gameplay key, looks only).
- Volley = `ball.was_volley`, not `ball.bounces_since_last_hit == 0` as the brief said: the ball sets
  both before emitting `actor_hit_paddle`, and `bounces_since_last_hit` is already 0 for every
  contact then, so it cannot tell a volley; `was_volley` is "no bounce since the last hit".
- A rule fault is "yours" when the point went to the other team and `ending.actor` (the last hitter,
  the fault's maker for two-bounce and kitchen faults) is you, or unknown (-1). The first builder
  used the winner alone, which would also show the line for a partner's fault in doubles.
- "I know the controls" goes on to Name and look and the record question instead of closing
  (the brief: "if no lesson now: Name and look -> the play-record question -> close"). Back on the
  lesson offer still closes (today's meaning); the name and record are then asked next launch.
- The record question gives the focus to "No thanks" (default off), "Keep a record" is the lime one.
- The LineEdit `max_length` counts raw characters (Godot's own limit), so a typed name with junk
  characters can be cut before sanitising; the saved name is never longer than 12.
- While the keyboard is up and the full panel cannot fit above it, the tiles fold away rather than
  scrolling (both test sizes fold at a 42 % keyboard); they come back when it goes down.
- Score answers: the right call plus the receiver-first call and one point off; the right one's place
  is (server + receiver) % 3 so it is not always in the same spot. Singles (two numbers): the lesson
  match is singles; the hint explains the doubles third number in one sentence.
- No bench beyond the defaults run: the lessons exist only with the controls_lesson meta, which the
  bench never sets, and the rest are menus.

## Plan corrections

- docs/GAME_INTERFACE_UPDATE.md / the brief: "volley - ball.bounces_since_last_hit == 0 at your
  actor_hit_paddle" is always true at that moment; use `ball.was_volley`.

## Hand-off

- Watch new players do the rule lessons on the phone: do they reach all three in a first match,
  is the score question noticed between points, is 3.5 s enough for a fault line.
- The phone keyboard on Name and look: the panel above the keyboard, the fold, the return key.

## Outside my files

- `tools/stage4_home_test.gd` (s4 owner): its returning-player setup now also saves a name and
  answers the record question (two lines, loaded at run time), because `FirstLaunch.should_show()`
  is now true without them and the first-launch overlay would cover the board. 343/0 after.
