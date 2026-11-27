# s3-progress-model

Stage 3, "The loop": the rating (PUPR) with five placement games and a provisional mark, Level,
the one takeaway, the rating's name in one place with its own look, and the regulars' levels in
the court model. Pure logic and data: no file I/O, no game.gd, no new screen. s3-result,
s3-you-screen and s3-home build on this API. No class_name anywhere: preload by path.

## Built

- `scripts/progress/rating_brand.gd`: `NAME := "PUPR"` (the only code string with the name),
  `TAGLINE := "The Pixel Pickleball rating system"`, `UNRATED`, `PLACEMENT := "Placement game %d of %d"`,
  `PROVISIONAL`, `RATED_TAG := "RATED"`, `REC_TAG := "REC"`, `NOTHING_COUNTS` (built from NAME),
  `DECIMALS := 2`, `static value_text(rating) -> String` ("3.47").
- `scripts/progress/pupr.gd`: `MIN 2.0`, `MAX 8.0`, `START 3.0`, `PLACEMENT_GAMES 5`, `SETTLE_GAMES 20`,
  `HISTORY_KEPT 20`, `SCALE 2.0`, `K_START 0.60`, `K_SETTLED 0.12`, `MARGIN_WEIGHT 0.25`.
  - `new_state()` -> {games, rating, history, placement_done, provisional, settled_at_games (0 until settled)}.
  - `apply(state, team_avg_partner, opp_avg, won, margin, target)` -> {state, before, after, delta,
    placement_game (1..5, 0 after), unrated, provisional}. Elo-style: expected = 1/(1+10^((theirs-ours)/SCALE)),
    ours = mean(you, partner), theirs = opp_avg; delta = k(games) * (result - expected) * (1 + MARGIN_WEIGHT * |margin|/target);
    k shrinks in a straight line from K_START to K_SETTLED over SETTLE_GAMES, then holds. Clamped 2.0-8.0.
    No clock input anywhere. The state passed in is not changed.
  - `confidence(state)` = 1 - exp(-3 * games / SETTLE_GAMES) (0 at 0 games, 0.95 at settle).
  - Extras: `expected(ours, theirs)`, `k_for(games_before)`, `is_unrated(state)`, `placement_left(state)`, `normalized(state)`.
- `scripts/progress/level.gd`: `xp_for_game(won, points_won)` = 40 + 4 per point (up to 30) + 20 for a win;
  `needed(level)` = 200 + 50 * (level - 1); `add(state, xp)` -> {state, level_before, level_after,
  xp_before, xp_after, needed, levelled_up}; negative XP counts as 0; several levels in one gain carry over.
  State {level, xp (inside the level), total_xp}. Extras: `new_state()`, `normalized(state)`.
- `scripts/progress/takeaway.gd`: `pick(summary)` -> {cause, text}. The most frequent own miss cause
  (EARLY, LATE, MOVING, TOO LOW TO DRIVE, LOW STAMINA, NET, OUT; LONG / WIDE / JUST ... fold into OUT;
  ties go in that order); with no misses and at least 4 timing reads: TIMING_ON from 70 % on time,
  EARLY / LATE (timing-worded lines) under 50 %; else a neutral line (cause ""). Every line is in `WORDS`;
  none says forced, partner or luck.
- `scripts/progress/progress_book.gd`: `VERSION 1`, the PROGRESS and SUMMARY schemas as the header doc comment.
  `empty()`, `apply_match(progress, summary)` -> {progress, outcome {counted, rated, rating_before,
  rating_after, delta, placement_game, unrated, provisional, level_before, level_after, xp_before,
  xp_after, xp_needed, levelled_up, takeaway {cause, text}, records_broken}}, `view(progress)` -> {rating,
  rating_text, unrated, placement_left, provisional, confidence, trend, level, xp, xp_needed, timing_share,
  records, misses, games, rated_games}, `migrate(progress)`. Extras: `timing_share(timing)`, `MODES`,
  record names `RECORD_STREAK`, `RECORD_RALLY`, `RECORD_RATING`.
- `scripts/ui/rating_badge.gd`: `make(view, scale := 1.0) -> Control` (a PanelContainer "RatingBadge"):
  gold frame (UiTheme.GOLD on the kit panel), a "MascotSlot" plain panel (96 px), the name in the pixel
  font (gold), the value (56 px) or "Unrated · Placement game n of 5" (30 px), a PROVISIONAL word mark
  in blue, the tagline (28 px, muted). `value_line(view)`. Sizes are 720-canvas px times `scale`; 28 px is
  14.6 pt on a 375 pt phone.
- Court model (`scripts/open_play/open_play_court.gd`, `data/open_play/regulars.json`): every regular has
  `"level"` (Pia 0, Rafa 0, Lito 1, June 1, Dex 2, Mara 2); `valid_level(v)` (bad = 0); `regulars()` and
  `_actor()` carry `level` and `rating`; `set_rated(on)`, `is_rated()` (default false = Rec);
  `lineup_for()` adds top-level `"rated": is_rated()`; public `rating_of(id)` and `team_rating(ids)`.
  Constants `LEVEL_EASY/MEDIUM/HARD`. Unseen-game draws, the rule and the RNG calls are unchanged.
- Tests: `tools/progress_model_tests.gd` (52 checks), `tools/rating_brand_test.gd` (16 checks), and
  `tools/open_play_tests.gd` extended (33 -> 44 checks).

## Files

- scripts/progress/rating_brand.gd, pupr.gd, level.gd, takeaway.gd, progress_book.gd (+ .uid each)
- scripts/ui/rating_badge.gd (+ .uid)
- scripts/open_play/open_play_court.gd
- data/open_play/regulars.json
- tools/progress_model_tests.gd, tools/rating_brand_test.gd (+ .uid each), tools/open_play_tests.gd
- docs/swarm/packages/s3-progress-model.md

## Checks (command and result)

All from the worktree, `G` = the toolchain Godot.

- `"$G" --headless --path . -s tools/progress_model_tests.gd`: 52 checks, 0 failed, exit 0. Numbers seen:
  4 placement wins from 3.0 compute 4.09 (shown Unrated); an upset at 8 games gains 0.332 vs 0.105 over a
  weaker pair; margin by 7 vs by 1: 0.255 vs 0.211; a rated game left early at 8 games: -0.258;
  level 8 after 40 games.
- `"$G" --headless --path . -s tools/rating_brand_test.gd`: 16 checks, 0 failed, exit 0 (357 scripts scanned,
  no hit outside rating_brand.gd; data/ and scenes/ clean; config/name "Pickleball Game", config/name.ios
  "Pixel Pickleball", presets "iPhone" / "iPhone Beta", icon `res://assets/branding/app-icon.png` clean;
  badge words, pixel font on the name only, smallest text 14.6 pt at 375 pt, min width 206 px).
  Proven to catch a hit: a temporary `scripts/_tmp_brand_probe.gd` with the name in a string (and in a
  comment) failed the test on the string line only, exit 1; the probe was then deleted.
- `"$G" --headless --path . -s tools/open_play_tests.gd`: 44 checks, 0 failed, exit 0. The fixed-seed draws
  (seeds 77, 5, 123, missing ratings file) match the output captured on the base tree before any change,
  with the court Rated or Rec; the global RNG is untouched.
- Smoke `--quit-after 600`: only `ERROR: 2 resources still in use at exit` (baseline).
- `tools/rule_tests.gd` exit 0 (22 PASS), `tools/fault_tests.gd` exit 0 (62 checks, 0 failed, 1 known gap),
  `tools/flight_tests.gd` exit 0 (22 checks, 0 failed).
- `--fixed-fps 60 -- --mobile-runtime`: `pause_menu_test` 151 checks 0 failed; `open_play_screens_test`
  185 checks 0 failed (it loads the match with a lineup that now carries `rated`, `level`, `rating`: game.gd
  accepts it; "shows no rating" still holds); `lineup_swap_test` 69/69; `title_screen_test` 330 checks 0 failed.

## Not checked

- No bench and no 20 s match load: game.gd is unchanged, and the all-AI bench never loads the court
  (game.gd `load()`s open_play_match.gd only in open play). The open play screens test loaded the match
  with the new lineup keys instead.
- No windowed run: this package adds no reachable screen (the badge is used by s3-you-screen / s3-home).
- No `proc.*` cost: no screen, no per-frame work.
- No phone run; the badge's look on a phone is checked by the screens that place it.
- The SUMMARY producer (s3-result's MatchStats) is not built yet; I tested against hand-made summaries.

## Decisions

- `value_text` uses two decimals: one game moves the rating by hundredths (0.05-0.3), one decimal would hide it.
- `SETTLE_GAMES = 20`: "well over a dozen" for a doubles player with a drawn partner; 15 is barely over a dozen.
- Settling is by game count, not by confidence, so `settled_at_games` is the gate's plain number.
- `team_avg_partner` is read as the partner's rating (your team = mean of you and them); singles pass your own rating (progress_book does this when `partner` is `{}`).
- `SCALE 2.0`: a team 1.0 better expects 0.76, the same feel as the court's draw_score (0.5 + 0.1 per point, capped).
- `K 0.60 -> 0.12` over 20 games: placement can move a player about a point; a settled even win moves about 0.06.
- `MARGIN_WEIGHT 0.25`: a whole-target margin adds at most a quarter, so the result matters far more than the score.
- `confidence = 1 - exp(-3 g / 20)`: grows with every game, 0.95 at settle, never falls; nothing reads time.
- Level 200 + 50 per level, 40 per game + 4 per point + 20 for a win: level 2 after about three games, level 8 after about 40.
- A rated game left early: a rated loss and a lost game in the records (streak ends), no Level XP (not finished). A Rec game left early counts for nothing.
- `records_broken` names a record only when an earlier non-zero record is beaten (the first game "breaks" nothing); `best_rating` starts at placement's end.
- Practice / lesson: any `mode` outside open_play / doubles / singles counts for nothing; whether a private game is rated is the caller's `rated` flag.
- Takeaway: a cause needs one miss; timing lines need 4 reads; LONG / WIDE / JUST ... count as OUT (point_ending.gd's words); ties in the cause order.
- Regular levels Pia 0, Rafa 0, Lito 1, June 1, Dex 2, Mara 2 as the brief gives; the cast is the developer's to change in regulars.json.
- The brand scan matches the name case-sensitively inside string literals: lowercase file paths (`pupr.gd`) are not the shown name; it also scans scenes/.
- `migrate` treats anything without a version as version 0 and also reads bare-number `rating` / `level` (no older schema shipped; this is the defensive reading).
- Badge: PROVISIONAL is a blue word, not a colour; the mascot slot is an empty framed square.

## Plan corrections

- GAME_INTERFACE_UPDATE "Open play on the court board" says the Rec court means "nothing counts". The
  North Star's PUPR vs Level table (Level moves from everything played) and its Rules table (Rec counts for
  personal bests and badges) say otherwise, and this package follows them: on Rec, Level, records and
  stats move, the rating does not. Suggested wording: "Rec court: the Casual assists are on and nothing
  counts for PUPR." (`NOTHING_COUNTS` reads "Rec game: your PUPR does not move".)

## Hand-off

- The mascot (open question 1, suggested the court dog): draw it and put it in the badge's `MascotSlot`
  (`scripts/ui/rating_badge.gd`, 96 px square at scale 1).
- Before the rating's first public use, search the USPTO and IPOPHL registers for the name (ideally with a
  trademark lawyer). If a fallback is needed, change `NAME` in `scripts/progress/rating_brand.gd` (one line);
  `tools/rating_brand_test.gd` then keeps it in one place.
- Check the regulars' levels in `data/open_play/regulars.json` against how they play once s3-match-core
  plays per-player levels.

## Outside my files

- None.
