# s5-boards

Stage 5 "Game Center boards: Friends and World PUPR" (Screens row 7) and "the founder period's end
date announced" (docs/NORTH_STAR.md "How it earns", founder's items). Branch `swarm/s5-boards`,
wave 1. No plugin is built or downloaded; nothing opens a network connection.

## Built

- `scripts/save/cloud_save.gd` (same interface as saving):
  - `BOARD_RATING := "pp_rating"`: one Game Center leaderboard; Friends and World are its two
    scopes (`SCOPES := ["friends", "world"]`). The id spells no rating name.
  - `BOARD_SCALE := {"pp_rating": 100}`: Game Center keeps integers, so 3.47 is sent as 347.
    `PluginBackend.submit_score` scales (`roundi(value * 100)`); the stand-in keeps the float.
  - `load_scores(board_id, scope, limit) -> {"state": "ok"|"empty"|"offline"|"signed_out", "rows":
    [{rank, name, value, you}]}` on all three backends. None: always `offline`. Stand-in: from
    `<folder>/boards.json` (`{board_id: {"friends": [rows], "world": [rows]}}`), and its
    `submit_score` also writes your row on both scopes there (re-ranked by value). Plugin: `offline`
    when unavailable, missing `load_scores`, or its cache is empty / not JSON; `signed_out` when not
    signed in (or when the plugin itself says so); values divided by the scale.
  - Every backend returns at most `limit` rows from the top plus your own row when it is lower
    (`CloudSave.board_result`, shared through the inner class `Boards`).
  - The header comment states the plugin contract for `load_scores` and the integer `submit_score`.
- `scripts/progress/progress_service.gd`: `record_match` calls the new
  `submit_to_boards(outcome)` once, after saving: a counted, rated game whose rating is placed
  (`not outcome.unrated`) sends `rating_after` to `CloudSave.BOARD_RATING`. Rec games, placement
  games 1-4, practice and lessons (no summary or a mode outside `ProgressBook.MODES`) and trials
  (`record_event`) never send.
- `scripts/progress/founder.gd` (no class_name): `END_DATE := ""`, `WORDS`, `is_set()`,
  `is_founder()` (first local day played on or before END_DATE), `announcement(today := "")`:
  `""` while unset; on or before the date "Founder period: everyone who plays before March 1, 2027
  keeps the founder's items."; after it the founder line for founders
  ("You are a founder: you played before ..., so the founder's items are yours for good.") and `""`
  for everyone else. Optional extra arguments (an end date, a first-played time) and
  `static var test_end_date` let tests drive it; the shipped behaviour reads only END_DATE.
- `scripts/ui/you_screen.gd`:
  - Section `Boards` now sits right after `Rating` (it was last as a "later update" card). Its
    head row is the heading FRIENDS AND WORLD with a `RATED` tag (`Brand.RATED_TAG`, rule 5).
  - States, words in `WORDS`: offline ("Boards open with Game Center." + "Your rating still saves
    on this phone."), signed out ("Sign in to Game Center in the iPhone Settings app to see Friends
    and World."), not placed ("Finish placement to join the boards: n of 5 rated games.", n from
    the view's rated games, N from `Pupr.PLACEMENT_GAMES`, shown above the boards while unrated),
    Friends empty ("No friends on this board yet. Game Center friends who play show up here."),
    World empty.
  - Otherwise two cards, FRIENDS and WORLD, each with up to `BOARD_ROWS` (5) rows of rank (#n),
    name (one line, ellipsis when long) and value (`Brand.value_text`); your row is lime and
    carries a `You` chip (rule 4: the word as well as the colour), added under the top rows when
    you are lower.
  - Scores load once per You (`load_boards()`, a synchronous cache read on the first build; a
    rebuild for a new size reuses them). No `_process`.
  - The founder announcement, when not `""`, is a gold-framed card (`FounderCard`) as the first
    section, above the rating.

## Files

- `scripts/save/cloud_save.gd`, `scripts/progress/progress_service.gd`, `scripts/ui/you_screen.gd`
- new: `scripts/progress/founder.gd` (+ `.uid`), `tools/boards_tests.gd` (+ `.uid`)
- tests: `tools/you_screen_test.gd`, `tools/progress_model_tests.gd`
- `docs/BENCH_LOG.md` (the s5boards_off entry and verdict), this note

## Checks

All in the worktree, `G` = the toolchain Godot.

| Command | Result |
|---|---|
| smoke `--headless --path . --quit-after 600` | baseline only: `ERROR: 2 resources still in use at exit` |
| `--import` once (founder.gd, boards_tests.gd) | done |
| `-s tools/boards_tests.gd` | 45 checks, 0 failed, exit 0 |
| `-s tools/progress_model_tests.gd` | 126 checks, 0 failed, exit 0 (new: Rec game sends no score; board submit block) |
| `--fixed-fps 60 -s tools/you_screen_test.gd -- --mobile-runtime` | 1440 checks, 0 failed, exit 0 (boards: not_placed, offline, signed_out, ok, friends_empty, founder at 720x1280, 375x667, 390x844) |
| `-s tools/rating_brand_test.gd` | exit 0, 0 failed |
| `-s tools/save_store_tests.gd`, `-s tools/player_profile_tests.gd` | exit 0, 0 failed |
| `-s tools/rule_tests.gd`, `fault_tests.gd`, `flight_tests.gd` | exit 0, 0 failed |
| `open_play_screens_test.gd -- --mobile-runtime` (loads the match, plays rated games: the submit path compiles and runs) | 434 checks, 0 failed |
| `result_screen_test.gd`, `stage4_home_test.gd`, `pause_menu_test.gd` (`--mobile-runtime`) | exit 0, 0 failed |
| bench `s5boards_off` 60 s, seed 1, under the lock + `pose_diff` vs `ref/bench_swarm_base.pose.jsonl` | IDENTICAL within 1.00 mm (max 0.000); points 3 / serves 4 / rally 7.0 s; 0 script errors; scoped tick 2.63 ms (budget 3, OK), worst tick mean 7.3 / p90 8.2 ms (over 6 as on the base, not raised) |
| windowed `tools/run_mac.sh` 25 s + `tools/game_errors.sh` | one known benign line (MenuBallScene camera interpolation warning), no script errors |

proc.* cost: You records no `PerfMonitor` label (it builds once per open, no per-frame work), so
there is no proc.* line to report.

## Not checked

- A real Game Center: no plugin exists, so the plugin path is tested only against fake plugin
  objects (signed out, scaling, rows array or object, missing method, empty cache).
- The You screen on a phone (the headless test checks sizes and the safe area at three sizes).
- No switch-on bench: nothing here has a gameplay switch; progress_service runs after a game ends.

## Decisions

- The game that finishes placement (rated game 5) submits: `unrated` turns false on it and the
  rating is shown from then; "not placed" means games 1-4. Reason: "Finish placement to join the
  boards" promises the board as soon as placement ends.
- Provisional ratings (games 5-19) submit too. Reason: with SETTLE_GAMES 20, waiting would leave
  the launch boards empty for weeks; the board shows the value players already see.
- A rated game left early (a counted rated loss) submits its new rating. Reason: it moved the
  rating; the board must match the rating shown.
- Offline and signed-out replace both cards (one card for the whole board), while "not placed"
  is shown above the boards. Reason: without Game Center there is nothing to rank; unplaced
  players can still see others' boards.
- Boards moved from the end of You to right after Rating, as the brief says; the you_screen test's
  "last section" check now checks that the last section's bottom shows (Badges is taller than the
  scroller).
- `is_founder()` is false while END_DATE is unset. Reason: nobody is told they are a founder
  before a person sets the period.
- The date in the words reads "March 1, 2027" (month day, year). Reason: launch is the United
  States and Canada.
- Plugin cache empty or not JSON counts as offline (not empty). Reason: an unknown board must not
  tell a player "no friends yet".
- Up to 5 rows per board plus your row. Reason: two cards fit a 667 pt phone with one scroll.
- `founder.gd` takes optional end-date / first-played arguments and a `test_end_date` static, so
  tests can show the card without changing the shipped constant.

## Plan corrections

- None to the plan. One note for the verifier: the founder words say "plays before <date>" while
  `is_founder` counts the date itself ("on or before", as the brief says). A person approving the
  words may prefer "plays by <date>" or a date one day later.

## Hand-off (what a person must do)

1. App Store Connect, Game Center: create one classic leaderboard with id `pp_rating`, score
   format **Integer** shown as **fixed point, 2 decimals** (347 shows as 3.47), sort high to low,
   score range 200-800 (the rating's 2.00-8.00). Its display name is the rating's name, entered
   there (not in code).
2. The iOS plugin (the singleton `PixelCloud` from s3-saving's hand-off) adds
   `load_scores(board: String, scope: String, limit: int) -> String`: JSON from its own cache,
   never waiting on the network (`{"rows": [{"rank", "name", "value" (raw integer), "you"}]}` or the
   rows array; `""` until it has a cache; `{"state": "signed_out"}` allowed), refreshing the cache in
   the background for scopes "friends" (GKLeaderboard.PlayerScope.friendsOnly) and "world"
   (.global), all time; and `submit_score(board: String, value: int)` taking the scaled integer.
3. Info.plist: the Game Center friends usage string `NSGKFriendListUsageDescription`, for example
   "Your Game Center friends' ratings show on the Friends board." (needed to read friends' scores).
4. Set the founder period: `END_DATE` in `scripts/progress/founder.gd` ("YYYY-MM-DD", the last
   local day that counts) and approve or change its two lines in `WORDS` ("before" and
   "founder"). Until then nothing is announced.

## Outside my files

- `docs/BENCH_LOG.md`: the bench's own entry and its verdict (every bench appends there).
