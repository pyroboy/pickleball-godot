# s2-round-robin: the regulars' placeholder PUPRs from an all-AI round robin

Stage 2, check 3 of docs/GAME_INTERFACE_UPDATE.md. Answer: **the styles do not separate at Easy;
every regular keeps 3.0.** The ratings file is committed with all six at 3.0, marked placeholder.

## Built

- `tools/round_robin.sh <game> [game ...]` (1-3 games a batch, `OBJ` required, `WHY` for a second
  batch): runs each game as one `tools/bench.sh` run (`BENCH_CHILD=1`, `DIFF=0`, seed 1, 180 s,
  `STYLES` = the four regulars' styles on actors 0..3, `KEEP=40` so the six runs are not pruned),
  stops on script errors, prints the per-game score and the fit, and appends one
  `docs/BENCH_LOG.md` entry per batch (`tool=round_robin`).
- Schedule (header of the script; source of truth `SCHEDULE` in the fit script). Team A = actors
  0 and 2, team B = actors 1 and 3. Each regular plays 4 games and sits 2; games 1-3 and 4-6 each
  give every regular 2 games; 12 of the 15 possible pairs partner once.

  | game | team A | team B | sit out |
  |---|---|---|---|
  | 1 | lito + rafa | june + pia | mara, dex |
  | 2 | mara + pia | dex + rafa | lito, june |
  | 3 | mara + lito | dex + june | rafa, pia |
  | 4 | mara + june | rafa + pia | dex, lito |
  | 5 | mara + dex | lito + pia | june, rafa |
  | 6 | dex + lito | june + rafa | pia, mara |

- `tools/round_robin_fit.py [--write]` (`--game N` prints the styles, `--summary` the scores):
  rallies won per team from the `point_ending` notes (`winner`), a per-rally logistic on team
  means with k = ln(0.62/0.38) = 0.490 (1.0 gap = 62%), maximum likelihood with a weak ridge
  toward 3.0 (0.1, prior sd 3.2) over {mean = 3.0, 2.0 <= r <= 8.0} jointly (projected gradient
  ascent with an exact projection onto that set), rounded to 0.1; a 400-resample bootstrap over
  rallies gives the 95% half-width; a null test (400 coin-flip round robins on the same schedule)
  gives how often noise alone makes the fitted spread; also prints each regular's raw rally share
  with a Wilson 95% interval. The styles separate only if an interval excludes 3.0 and the null
  test p < 0.05; otherwise all ratings are written as 3.0.
- `data/open_play/regular_ratings.json`: `{"version":1,"placeholder":true,"source":...,"level":"Easy","points":{id:[won,lost]},"ratings":{id:3.0},"spread_ci":{id:half-width}}` (1.9-2.5).
  `scripts/open_play/open_play_court.gd` reads it (checked: a default court gives every regular 3.0).

Looks do not change play, so this rates the **styles**: rafa and pia are both style 0.

## Numbers

25 rallies in 6 games (3, 5, 3, 3, 4, 7), all Easy, seed 1, 180 s each, 0 script errors.

| game | team A | score | team B |
|---|---|---|---|
| 1 | lito + rafa | 0 - 3 | june + pia |
| 2 | mara + pia | 2 - 3 | dex + rafa |
| 3 | mara + lito | 1 - 2 | dex + june |
| 4 | mara + june | 1 - 2 | rafa + pia |
| 5 | mara + dex | 0 - 4 | lito + pia |
| 6 | dex + lito | 4 - 3 | june + rafa |

| regular | style | rallies won-lost | share (Wilson 95%) | fit | bootstrap 95% | written |
|---|---|---|---|---|---|---|
| mara | 2 Patient Dinker | 4-11 | 27% (11-52%) | 2.00 | -2.16 to 2.06 (+-2.1) | 3.0 |
| dex | 1 Power Attacker | 9-10 | 47% (27-68%) | 2.84 | 0.87 to 5.36 (+-2.2) | 3.0 |
| lito | 3 Counterpuncher | 9-8 | 53% (31-74%) | 2.89 | 1.70 to 5.42 (+-1.9) | 3.0 |
| june | 4 Lob Tactician | 9-7 | 56% (33-77%) | 3.34 | 1.53 to 6.57 (+-2.5) | 3.0 |
| rafa | 0 All-Rounder | 8-10 | 44% (25-66%) | 2.00 | -0.67 to 4.12 (+-2.4) | 3.0 |
| pia | 0 All-Rounder | 11-4 | 73% (48-89%) | 4.94 | 3.11 to 7.23 (+-2.1) | 3.0 |

Fit mean 3.000; fitted spread 2.94 (2.00 to 4.94), inside the noise: coin-flip round robins on
the same schedule and rally counts give a spread this large 26% of the time, every raw share
interval holds 50%, and the two regulars with the same style sit at the two ends (rafa 2.00, pia
4.94). Mara's and pia's bootstrap intervals exclude 3.0, but with six intervals on 25 rallies
that happens in 18% of coin-flip round robins, so it is not evidence on its own. Wall time:
batch 1 87 s, batch 2 88 s, IDENTICAL bench 11 s (benches 186 s), refit 16 s.

## Files

- tools/round_robin.sh (new)
- tools/round_robin_fit.py (new)
- data/open_play/regular_ratings.json (new)
- docs/BENCH_LOG.md (3 entries with verdicts: rr_g1+rr_g2+rr_g3, rr_g4+rr_g5+rr_g6, s2rr_off)
- docs/swarm/packages/s2-round-robin.md (this note)

## Checks

| Command | Result |
|---|---|
| `OBJ=... with_lock.sh tools/round_robin.sh 1 2 3` | 0 script errors, 11 rallies, fit not identified; logged, verdict filled |
| `OBJ=... WHY=... with_lock.sh tools/round_robin.sh 4 5 6` | 0 script errors, 25 rallies total; logged, verdict filled (stop: all 3.0) |
| `python3 tools/round_robin_fit.py --write` | wrote the ratings file, all 3.0 |
| `Godot --headless -s tools/open_play_tests.gd` | 33 checks, 0 failed, exit 0 |
| scratch script: `open_play_court.gd` `_load_ratings(RATINGS_PATH)` and `Court.new(1)` | reads the file; every regular rating 3.0 |
| smoke (`--quit-after 600`) | baseline only: `ERROR: 2 resources still in use at exit` |
| `tools/rule_tests.gd`, `tools/fault_tests.gd`, `tools/flight_tests.gd` | exit 0 each (fault tests 62 checks, 0 failed, 1 known gap) |
| `tools/pause_menu_test.gd -- --mobile-runtime` | 149 checks, 0 failed |
| `OBJ=... with_lock.sh tools/bench.sh s2rr_off 60` + `pose_diff` vs swarm_base | IDENTICAL within 1.00 mm, 0 script errors; scoped tick 2.67 ms (budget 3 OK), worst tick mean 7.7 / p90 8.4 ms (over 6 as on the base) |
| windowed check (`run_mac.sh`, 25 s, `game_errors.sh`) | one line: the title menu ball camera physics-interpolation warning ("possibly benign"); no errors |

## Not checked

- Other AI levels (Medium, Hard): out of brief (one level, Easy).
- Other seeds: every game is seed 1 as the brief sets; side effects of actor 0 being the human's
  slot (AI under `--autoplay`) or of team A serving first are not separated from style.
- No screen was built, so there is no proc.* cost to report.

## Decisions

- Rallies won count as points (`winner` of every `point_ending`), not only scored points: side-out scoring scores only on serve, so rallies double the data and measure the same play.
- Ran batch 2 (WHY): three games are 3 team contrasts for 5 free ratings, so batch 1 alone cannot identify a fit.
- Bootstrap refits inside 3.0 +- 10, not the 2.0-8.0 clamp: with the clamp, resamples pile on the bound and give a fake tight interval.
- `spread_ci` is written as the bootstrap half-width, not trimmed to look smaller.
- A weak ridge (0.1) on top of maximum likelihood: two games are shut-outs (0-3, 0-4), so plain maximum likelihood has no finite optimum in the wide bootstrap box; the ridge is small next to the data once it separates.
- Decision rule is joint (an interval excludes 3.0 and the null test p < 0.05), not "any interval excludes 3.0": measured, that rule alone fires in 18% of coin-flip round robins here.
- Stopped after two batches (the cap): about a thousand rallies per regular would be needed for +-0.5, at about 4 rallies a 180 s Easy game.

## Plan corrections

- docs/GAME_INTERFACE_UPDATE.md (Stage 2, "the regulars' PUPRs set from an all-AI round robin"):
  at Easy an all-AI 180 s game gives only 3-7 rallies, and a bench run is capped at 3 seeds, so a
  round robin of this size cannot set different PUPRs; the styles do not separate and all six
  regulars stay at 3.0. Different regular PUPRs need different AI levels (the plan already says
  each needs its own level) or a much longer run budget, not a style round robin at one level.

## Review fixes

- Finding (should-fix, tools/round_robin_fit.py fit(): not centred, not maximum likelihood):
  real. The old loop took a diagonal Newton step, shifted the mean to 3.0, then clamped, so the
  mean drifted (3.615 on these logs) and the result was neither centred nor the box optimum; with
  shut-out games the unpenalised steps ran to the bounds, which is why every bootstrap interval
  was the whole search range. Fixed: `fit()` now maximises log-likelihood minus a weak ridge
  (0.1/2 * sum (r - 3)^2) over {mean = 3.0, 2.0 <= r <= 8.0} by projected gradient ascent with
  backtracking and an exact Euclidean projection onto that set (`project()`, bisection on the
  shift). Concave objective on a convex set, so one optimum. Checked: fit mean 3.0000; 40 000
  random and local points on the set never beat it (ridge 0.1: -15.5518; ridge 0: -15.1733, which
  is higher than the reviewer's -15.24 box optimum, so this one is the true one).
- Corrected numbers: the "fit, clamped" column and "fitted spread 4.53" were artefacts; now
  2.00 / 2.84 / 2.89 / 3.34 / 2.00 / 4.94, spread 2.94, intervals +-1.9 to +-2.5 (table above;
  correction entry appended to docs/BENCH_LOG.md rather than editing the logged entries).
- Knock-on found while fixing: with a working fit, mara's and pia's intervals exclude 3.0, so
  the brief's "any interval excludes 3.0" rule would have flipped the answer on noise. Measured
  its false-positive rate on coin-flip data with this schedule: 18% (60 simulations x 200
  resamples), not 5%. Added a null test (fitted spread vs 400 coin-flip round robins: p 0.26;
  unpenalised likelihood ratio p 0.12-0.20) and made separation need both. Answer unchanged:
  styles do not separate at Easy, all six ratings 3.0. The ratings file now carries real
  `spread_ci` half-widths (1.9-2.5) instead of 10.0; `ratings` unchanged.
- Rechecked: open_play_tests 33/0 exit 0, rule/fault/flight tests exit 0 (fault 62 checks, 0
  failed, 1 known gap), pause menu 149/0, smoke baseline only. No IDENTICAL bench: the change is a
  Python tool and the `spread_ci` field, which no script reads (`open_play_court.gd` reads
  `ratings`, still all 3.0); nothing the match loads changed.

## Hand-off

- None needed for this package. Whether regulars should get different placeholder ratings
  anyway (set by hand, for flavour) is a design call for the user; the data does not support it.

## Outside my files

- docs/BENCH_LOG.md: three appended entries (union merge), as the brief allows.
