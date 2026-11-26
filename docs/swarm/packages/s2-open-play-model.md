# s2-open-play-model

Stage 2, "The smallest open play court" and "Open play on the court board": the court's pure
logic and data. No screens, no game.gd, no rating, no saving (the court lives for the app session).

## Built

- `data/open_play/regulars.json` (version 1): six AI regulars. Each has an id, name, look (a
  profile in `assets/pixel_cards/cards_meta.json`) and style (`scripts/ai_playing_styles.gd` id):
  Mara veteran Patient Dinker, Dex bruiser Power Attacker, Lito speedster Counterpuncher, June ace
  Lob Tactician, Rafa power All-Rounder, Pia rookie All-Rounder.
- `scripts/open_play/open_play_court.gd` (RefCounted, no class_name; preload by path):
  - `static var session`, `current()`, `reset_session()`; `_init(rng_seed := -1, ratings_path := RATINGS_PATH)`.
    It uses its own seeded RandomNumberGenerator and never touches the global RNG.
  - `YOU`, `WORDS` (court "Court 1", rule "Winners stay and split", "You"), format consts
    `FORMAT_FULL=0`, `FORMAT_SIDE_OUT=1`, `FORMAT_RALLY=2`.
  - `regulars()`, `paddle_in()`, `is_paddle_in()`, `rack()`, `on_court()`, `next_game_has_you()`,
    `play_unseen_games(max_games := 10)`, `draw_next()`, `lineup_for(four, format)`,
    `record_result(you_won, score)`, `board()`, `static open_play_format(setting)`,
    `static draw_score(rating_a, rating_b, format, rng)`. Extras: `set_format(setting)`,
    `current_format()`, `streak(id)`.
  - Ratings come from `data/open_play/regular_ratings.json` if it exists (`{"version":1,"ratings":{id: float}}`),
    else 3.0 each. They only feed `draw_score` for games you are not in, and are never shown.
  - Rule, winners stay and split: after a game every player on court adds one to their run of games.
    The losers come off to the rack end (run reset). Winners whose run is now 2 come off after the
    losers. Staying winners each partner a newcomer drawn at random. The rest come from the rack
    front and are paired at random. You always end up in team_a, listed first.
- `tools/open_play_tests.gd`: 30 checks, all from the brief, plus a ratings-file read and the session lifecycle.

## Files

- data/open_play/regulars.json
- scripts/open_play/open_play_court.gd, scripts/open_play/open_play_court.gd.uid
- tools/open_play_tests.gd, tools/open_play_tests.gd.uid
- docs/swarm/packages/s2-open-play-model.md

## Checks (command and result)

- `"$G" --headless --path . -s tools/open_play_tests.gd`: 30 checks, 0 failed, exit 0, no warnings
  or errors. Partner counts over 200 seeds: mara 37, dex 40, lito 19, june 40, pia 33, rafa 31
  (share 33, limit 66). With a 1.0 rating gap the better team won 432 of 500 (side-out) and 405 of 500 (rally).
- Smoke `--quit-after 600`: only the baseline line `ERROR: 2 resources still in use at exit`.
- `tools/rule_tests.gd`, `tools/fault_tests.gd`, `tools/flight_tests.gd`: exit 0, no FAIL lines.
- `tools/pause_menu_test.gd -- --mobile-runtime`: 149 checks, 0 failed.
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`): no errors. One existing
  warning on the title-screen camera's physics interpolation, which this package does not touch.
- No bench and no match load: nothing the match loads was changed, and no one reads this model yet.

## Not checked

- No phone run. This package has no screen to show on the phone yet.
- No `proc.*` cost: the model has no screen and no per-frame work.
- Real use from game.gd (package s2-match-core takes the `lineup_for` dict). I followed the
  shape the brief gives; I did not test it against that package's code.

## Decisions

- `on_court()` is the game on court now or next. `play_unseen_games` plays it if you are not in it, so
  `draw_next()` re-draws the partners of those four under the rule (staying winners still split,
  you still in team_a). Reason: after a game the rule already fixes who plays next, so the only
  thing left to draw is the partners.
- Format numbers: 0 = full game to 11 (private game), 1 = side-out to 7, 2 = rally scoring to 7.
  `draw_score` plays side-out for any format that is not 2. Reason: the brief maps 0 to 1, and
  side-out is closest to today.
- Side-out simulation: the first serving team is drawn at random and starts with one server
  (0-0-2). After that each side gets two servers. Reason: simplified doubles service, as the brief asks.
- Your rating is 3.0 and is not used: your games are played, not drawn.
- The two-game cap applies to you too (you come off after two wins in a row). Reason: the rule says
  "a player", and it keeps the rack moving.
- `record_result` keeps the `score` you pass as [your team, their team], and says who won by
  `you_won`. It does not check that the score is legal. Reason: the match is the authority.
- The constructor takes an optional `ratings_path`. Reason: tests need a missing file and a test
  file without touching `data/`.
- The court starts with a random rack order and a random first regulars' game. Reason: "partners are drawn at random".
- `results` keeps only the last 5 games. Reason: the board shows only those, and it keeps the session small.

## Plan corrections

- None. The plan says 6 to 8 regulars, and this stage ships six as the brief asks. The JSON list can grow.

## Hand-off

- Nothing for a person in this package. Choosing between the two short formats (side-out or rally
  scoring to 7) is still the person's call, as the plan says. `open_play_format` falls back to
  side-out until it is made.

## Outside my files

- None. `--import` left untracked `.uid` files for existing scripts and shaders in the worktree.
  They are not mine and are not committed.
