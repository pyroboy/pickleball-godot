# s3-regular-levels (Stage 3)

Branch `swarm/s3-regular-levels`. Answer: **the AI levels order play, but the bench cannot set
ratings from them; the regulars get placeholders by level** (Pia, Rafa 2.5 · Lito, June 3.0 ·
Dex, Mara 3.5), `"placeholder": true`.

## Built

- `tools/round_robin.sh`: `LEVELS=1` mode. Each game also passes
  `SETS=gameplay.ai_skill_per_player=true,gameplay.ai_level_0..3=<level>` from the four regulars'
  `level` in `data/open_play/regulars.json` (printed by `round_robin_fit.py --game N --levels`), logs
  to `logs/bench_rrl_g<N>.*` (so style-only `rr_g` logs never mix in), batch summary
  `logs/rrl_batch.summary.txt`, and runs the per-level fit. Without `LEVELS` the commands, names
  and files are exactly today's.
- `tools/round_robin_fit.py --levels`: same model, ridge, bootstrap and null test as the per-player
  fit, on three level ids (L0, L1, L2; mean 3.0); every regular gets their level's rating. Prints
  rallies with a level gap, per-level fit and interval, each regular's tally, the planned decision
  rule, and (information only) the order evidence: higher-level team's rally share with a one-sided
  sign test and a likelihood-ratio null test on the unclamped (3.0 +- 10) fit. `--write` writes the
  fitted ratings when the rule passes, else the level placeholders (`LEVEL_PLACEHOLDER`).
- `data/open_play/regular_ratings.json`: same shape; `"level": "per player"`, `placeholder: true`,
  source names the batch (`rrl_g4,rrl_g5,rrl_g6`), points = rallies won-lost per regular in that
  batch, `spread_ci` = their level's bootstrap half-width.

**Effect:** open play games the player is not in draw their scores from these ratings
(`open_play_court.gd` `draw_score`), so the board's sit-out results now lean toward Dex and Mara and
away from Pia and Rafa. Open play only: private games and the bench never read the file.

## Numbers (batch rrl_g4+rrl_g5+rrl_g6, seed 1, 180 s, DIFF=0 + level pins)

| game | team A (levels) | score | team B (levels) |
|---|---|---|---|
| 4 | mara 2 + june 1 | 7 - 0 | rafa 0 + pia 0 |
| 5 | mara 2 + dex 2 | 3 - 1 | lito 1 + pia 0 |
| 6 | dex 2 + lito 1 | 1 - 1 | june 1 + rafa 0 |

`bench_settings` ai_levels [2,0,1,0], [2,1,2,0], [2,1,1,0]: the pins reach every actor, actor 0
included. 13 rallies, all with a level gap; the higher-level team won 11 (sign p 0.011; LR null p
0.01). Level 0 won 2 of the 20 rally-slots it played. Planned rule: L0 interval excludes 3.0, but
null p 0.29 on the clamped spread -> does not separate. Unclamped fit L0 0.13 / L1 4.57 / L2 4.29:
L1 and L2 are not told apart (L1 above L2), and the Easy gap is about 4 rating points, outside 2.0-8.0.

## Files

- tools/round_robin.sh
- tools/round_robin_fit.py
- data/open_play/regular_ratings.json
- docs/swarm/packages/s3-regular-levels.md (this note)
- docs/BENCH_LOG.md (two entries with verdicts: rrl_g4+rrl_g5+rrl_g6, s3levels_off)

## Checks

G = the toolchain Godot, all in the worktree.

| Command | Result |
|---|---|
| `LEVELS=1 OBJ=... with_lock.sh tools/round_robin.sh 4 5 6` | 0 script errors in all three games; 13 rallies; logged, verdict filled |
| `python3 tools/round_robin_fit.py --levels --write` | wrote the ratings file (placeholders by level) |
| `python3 tools/round_robin_fit.py --game 4` / `--game 4 --levels` | `2,0,4,0` (unchanged) / the SETS pins |
| `python3 tools/bench_plan.py point_ending --rate 0.5 --detect 0.25 --secs 180` | ~64 rallies per side needed; a batch gives 13 |
| scratch script: `open_play_court.gd` `new(1)`, `rating_of` | mara 3.5, dex 3.5, lito 3.0, june 3.0, rafa 2.5, pia 2.5 |
| smoke (`--quit-after 600`) | baseline only: `ERROR: 2 resources still in use at exit` |
| `-s tools/open_play_tests.gd` | 44 checks, 0 failed |
| `-s tools/progress_model_tests.gd` | 52 checks, 0 failed |
| `tools/rule_tests.gd` / `fault_tests.gd` / `flight_tests.gd` | 22 / 62 (1 known gap) / 22 checks, 0 failed, exit 0 |
| `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime` | 151 checks, 0 failed |
| `OBJ=... with_lock.sh tools/bench.sh s3levels_off 60` + pose_diff vs swarm_base | IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s; scoped tick 2.65 ms (budget 3 OK), worst tick 7.9 / p90 8.2 ms (over 6, as on the base) |
| windowed check (run_mac.sh 25 s, game_errors.sh) | one line: the known title menu ball camera physics-interpolation warning; no errors |

The switch-on bench is the round robin itself (split on, per-actor level pins). No screen built,
so no proc.* cost.

## Not checked

- Games 1-3 in LEVELS mode: their two teams have equal level sums, so they carry no level contrast.
- Other seeds (the tool runs seed 1; the bench cap is 3 seeds and the batch already decided).
- Level 1 against level 2 in isolation (no game in the schedule pits a pure 1 against a pure 2).
- The open play board on a phone with the new ratings.

## Decisions

- First batch = games 4-6: only they put a level gap between the teams; games 1-3 would add rallies with no level information.
- Fit per level, not per player: within a level the regulars share the AI skill and Stage 2 showed styles do not separate; 3 ratings (2 free) instead of 6 from 13 rallies.
- No second batch: games 1-3 have no contrast and games 4-6 are deterministic at seed 1, so nothing the tool can run changes the decision.
- Kept the planned decision rule (interval excludes 3.0 and clamped-spread null p < 0.05) rather than switching to the LR / sign test after seeing the data; those are printed as information only.
- Placeholders 2.5 / 3.0 / 3.5 by level: half a point a level around the 3.0 centre, inside 2.0-8.0, in the order the batch measured (level 0 clearly last; 1 vs 2 unresolved, so the plan's order is kept).
- `placeholder: true`: the numbers are chosen, not fitted.
- `points` in the file are this batch's rallies (the Stage 2 style-only rallies are not mixed in: different AI setup).
- LEVELS runs log as `rrl_g<N>`: keeps the Stage 2 `rr_g` fit reproducible.

## Plan corrections

- The fit's scale (1.0 rating gap = 62% of rallies) does not fit AI levels: Easy against Medium/Hard
  is about a 4-point gap on that scale (unclamped fit L0 0.13 vs L1 4.57), far outside a 2.0-8.0
  range centred on 3.0. Even with far more rallies, fitted per-level ratings would clamp. A PUPR per
  level is a product choice (the placeholder), not something the all-AI bench can measure.
- The Stage 2 schedule has no game with a pure level 1 pair against a pure level 2 pair and games
  1-3 have equal level sums; a level measurement needs its own schedule (e.g. L1+L1 vs L2+L2) and
  more seeds than the 3-seed cap.

## Hand-off

- Decide whether the cast keeps these levels and names (Pia, Rafa Easy · Lito, June Medium ·
  Dex, Mara Hard) and the 2.5 / 3.0 / 3.5 ratings, or wants a different split (e.g. a wider gap such
  as 2.5 / 3.5 / 4.5, since the bench shows Easy far behind). Change them in
  `data/open_play/regulars.json` (`level`) and `LEVEL_PLACEHOLDER` in `tools/round_robin_fit.py`,
  then `python3 tools/round_robin_fit.py --levels --write`.
- From testers playing open play: whether the board's sit-out results feel right with these ratings.

## Outside my files

- `docs/BENCH_LOG.md`: two bench entries and their verdicts (rrl_g4+rrl_g5+rrl_g6, s3levels_off), written by the bench tools as the rules require.
- No test pinned the old 3.0 values in the real ratings file (open_play_tests uses its own files and the missing-file default).
