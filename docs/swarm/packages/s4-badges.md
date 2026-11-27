# s4-badges

## Built

- `scripts/progress/badges.gd` (no class_name, pure, no I/O, no clock, no network): 15 badges with
  Bronze / Silver / Gold targets in one `BADGES` const; every word in one `WORDS` const; Game Center
  ids in one `GAME_CENTER_IDS` const.
- `static func apply(progress: Dictionary, ctx: Dictionary) -> Dictionary` returns
  `{"progress", "rewards"}`. It re-checks every badge from progress (plus `ctx.summary` for the
  partner count), raises tiers only, and gives one reward per new tier:
  `{kind: "badge", id, tier, big: tier == 3, title ("Silver Regular"), line ("50 games played"), achievement}`.
  New badge ids are added to `progress.seen.badges` with no duplicates. The progress passed in is not changed.
- `view(progress) -> Array` of `{id, name, tier, tier_word, how, next_text, new}`, earned badges first
  (highest tier first), then the rest. `earned_count(progress)`. Helpers: `value_of`, `tier_of`,
  `next_text`, `find`, `achievement_id`, `normalized`, `new_state`.
- Looks only: a badge gives only its chip. The line is `WORDS.looks_only` ("Badges change how your card
  looks, never how you play").
- `tools/badges_tests.gd`: 150 checks.

Badges and targets (bronze / silver / gold):

| id | reads | targets |
|---|---|---|
| rally_keeper | records.longest_rally | 10 / 20 / 30 |
| on_time | stats.timing.PERFECT | 25 / 100 / 300 |
| regular | records.games | 10 / 50 / 150 |
| winner | records.wins | 5 / 25 / 75 |
| hot_streak | records.best_streak | 3 / 5 / 8 |
| level_climber | level.level | 5 / 10 / 20 |
| collector | shots unlocked with by "trial" or "matches" | 5 / 12 / 20 |
| trialist | shots unlocked with by "trial" | 1 / 5 / 10 |
| kitchen | landed on DINK, DINK_VOLLEY, *_DINK | 50 / 200 / 500 |
| put_away | shots.SMASH.landed | 10 / 50 / 150 |
| cup | cup.best (word or place) and the gold/silver/bronze counts | bronze / silver / gold |
| king | king.best_reign | 2 / 4 / 6 |
| daily | daily.done_total | 1 / 7 / 30 |
| milestone | records.best_rating, tier kept if the rating falls | 3.00 / 3.50 / 4.00 |
| good_partner | distinct summary.partner.id on won games (badges.counts.partner_wins) | 2 / 4 / 6 |

## Files

- scripts/progress/badges.gd, scripts/progress/badges.gd.uid
- tools/badges_tests.gd, tools/badges_tests.gd.uid
- docs/swarm/packages/s4-badges.md

## Checks (command and result)

- `"$G" --headless --path . --import`: done (class cache refreshed).
- `"$G" --headless --path . -s tools/badges_tests.gd`: 150 checks, 0 failed, exit 0, no warnings.
- `tools/rating_brand_test.gd`: 16 checks, 0 failed (it scans badges.gd: no literal rating name).
- `tools/progress_model_tests.gd`: 52 checks, 0 failed.
- `tools/rule_tests.gd`: 22 checks, 0 failed. `tools/fault_tests.gd`: 62 checks, 0 failed, 1 known gap (baseline).
  `tools/flight_tests.gd`: 22 checks, 0 failed.
- `tools/pause_menu_test.gd -- --mobile-runtime` (`--fixed-fps 60`): 153 checks, 0 failed.
- Smoke (`--quit-after 600`): only the baseline line "ERROR: 2 resources still in use at exit".
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`): no errors. One warning, already in the
  base: the title's menu-ball camera is moved outside physics.
- Match load / bench: not run. Nothing the match loads changed. No script or scene uses badges.gd yet
  (grep of scripts/ and scenes/), so the match plays exactly as on the base and an IDENTICAL bench would test nothing.

## Not checked

- The wiring into ProgressService and the call that mirrors achievements (s4-foundation's job).
  There is no test of `apply` with the real shot book, cup or King data, because those
  packages are built in parallel. The tests use progress built by hand to the brief's schema.
- No screen: badges are shown on You (s4-you-hub). No proc.* cost to report.
- Game Center itself (needs the plugin and Apple setup).

## Decisions

- Tiers in GAME_CENTER_IDS use the tier word (`pp_badge_regular_silver`), not the number. Reason: the id reads clearly in App Store Connect.
- "collector" counts shots with `unlocked` true and `by` "trial" or "matches". Reason: basics are always open with `by` "", so `by` is what marks a non-basic shot in the schema.
- `seen.badges` is read as the list of badges with a tier not yet looked at: `view().new` is true when the id is in it, and the You screen clears it. Reason: the brief says to append new ids. The plan says red marks clear when seen.
- `counts.partner_wins` is `{partner_id: date of first win}`. Reason: a second apply of the same game does not count twice. Only distinct partners count.
- A summary counts for good_partner only when it is won, not left early, has a partner id, and the outcome is not `counted: false`. Reason: the brief says wins only, and a game left early is a loss.
- `cup.best` is read as a word ("gold") or a place (1 = gold). The gold/silver/bronze counts also count. Reason: s4-cup-model's form for `best` is not fixed yet.
- A jump of several tiers in one apply gives one reward per tier, and only Gold is big. Reason: the brief asks for one reward per new tier.
- The earned date comes from `ctx.date`, else `ctx.summary.date`. The first date a tier was reached is kept.
- milestone's how line says "rating", never the name. Reason: WORDS must not contain RatingBrand.NAME. The screen can add the name from rating_brand.gd if it wants.

## Plan corrections

- None.

## Hand-off (what a person must do, exactly)

In App Store Connect > the app > Game Center > Achievements, create these 45 achievements. Use
these exact Achievement IDs, one per badge tier, each fully earned at 100 percent (the game
reports 100.0). Names and descriptions can come from `WORDS.names` and `WORDS.earned_line` in
scripts/progress/badges.gd.

```
pp_badge_rally_keeper_bronze   pp_badge_rally_keeper_silver   pp_badge_rally_keeper_gold
pp_badge_on_time_bronze        pp_badge_on_time_silver        pp_badge_on_time_gold
pp_badge_regular_bronze        pp_badge_regular_silver        pp_badge_regular_gold
pp_badge_winner_bronze         pp_badge_winner_silver         pp_badge_winner_gold
pp_badge_hot_streak_bronze     pp_badge_hot_streak_silver     pp_badge_hot_streak_gold
pp_badge_level_climber_bronze  pp_badge_level_climber_silver  pp_badge_level_climber_gold
pp_badge_collector_bronze      pp_badge_collector_silver      pp_badge_collector_gold
pp_badge_trialist_bronze       pp_badge_trialist_silver       pp_badge_trialist_gold
pp_badge_kitchen_bronze        pp_badge_kitchen_silver        pp_badge_kitchen_gold
pp_badge_put_away_bronze       pp_badge_put_away_silver       pp_badge_put_away_gold
pp_badge_cup_bronze            pp_badge_cup_silver            pp_badge_cup_gold
pp_badge_king_bronze           pp_badge_king_silver           pp_badge_king_gold
pp_badge_daily_bronze          pp_badge_daily_silver          pp_badge_daily_gold
pp_badge_milestone_bronze      pp_badge_milestone_silver      pp_badge_milestone_gold
pp_badge_good_partner_bronze   pp_badge_good_partner_silver   pp_badge_good_partner_gold
```

- Game Center allows 100 achievements and 1000 points per app. 45 achievements fit. Suggested
  points: 5 / 10 / 20 per tier, which is 525 in all.
- Each achievement needs an image (512x512 or 1024x1024) and a name and description in English.
- The Game Center plugin and entitlement are in the Stage 3 hand-off (scripts/save/cloud_save.gd).
  Until they are in, achievements go to the local stand-in and nothing reaches Apple.

## Outside my files

- None. The other untracked `.uid` files that `--import` made in the worktree are not mine and are not staged.
