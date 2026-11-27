# s1-kitchen-line-serve

Stage 1 item 6, last bullet: the painted kitchen line counts as kitchen for a serve, behind a switch that is off.

## Built

- `RallyScorer.serve_line_short()` reads `gameplay.serve_kitchen_line_short` (fallback false) from `/root/Settings`
  on each serve bounce only. `serve_line_short_override` (null / true / false) lets tests pin it without Settings.
- `check_service_ball_landed`: switch on, the kitchen bound becomes `NON_VOLLEY_ZONE + LINE_WIDTH * 0.5 + COURT_LINE_EPSILON`
  (same epsilon style as `is_outside_painted_court`), both court sides. Switch off: the comparison is unchanged.
- `tools/fault_tests.gd`: the switch-off gap line stays a GAP (now pinned off so the user's settings never decide it);
  20 switch-on checks (both serving ends, both diagonals: far half of the line short, the line's far edge short,
  just beyond the paint good, deep good, wrong box still a fault) and one switch-off check after it.
- `tools/bench.sh`: `SETS="gameplay.a=v,gameplay.b=v"` appends `--set=<key>=<value>` pins (documented in the header).

## Files

- scripts/rally_scorer.gd
- tools/fault_tests.gd
- tools/bench.sh
- docs/BENCH_LOG.md (s1_kline_off, s1_kline_on, s1_kline_on2 with verdicts)
- docs/swarm/packages/s1-kitchen-line-serve.md

## Checks

- Smoke (`--headless --quit-after 600`): only `ERROR: 2 resources still in use at exit` (baseline).
- `-s tools/fault_tests.gd`: 62 checks, 0 failed, 1 known gap (the switch-off kitchen-line gap, as intended).
- `-s tools/rule_tests.gd`: 22 checks, 0 failed (no serve-landing section there: it tests `doubles_match_state.gd` scoring only).
- `-s tools/flight_tests.gd`: 22 checks, 0 failed.
- `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime`: 149 checks, 0 failed.
- Match load / switch off: `tools/bench.sh s1_kline_off 60` 0 script errors; `pose_diff` vs `bench_swarm_base.pose.jsonl.gz`: IDENTICAL within 1.00 mm.
- Switch on: `SETS=gameplay.serve_kitchen_line_short=true FRAME_LOG=1 BASE=s1_kline_off tools/bench.sh s1_kline_on 60`: IDENTICAL to off.
  Points 3 (ball_in_net 2, body_hit 1), serves 4, no SHORT_SERVE, rally 7.0 s: nothing moved. The frame log shows all 4 serves
  first bounced 4.49-4.87 m deep, about 2.3 m past the line: the bench cannot see this rule. Stopped at one seed.
- Timing (serial, `s1_kline_on2`, switch on, no frame log): scoped tick 2.87 ms (budget 3 ms, OK; off 2.89 ms),
  worst tick p90 8.6 ms (over the 6 ms budget, as on the base tree; off 11.2 ms). No per-tick work added.
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`): no errors; one known benign physics-interpolation warning from the title menu ball camera.

## Not checked

- A real serve landing on the line in play (no bench seed produces one; the rule is proven only by the unit checks).
- The phone; the human serve seat.
- The Settings toggle path end to end: the key is added to Settings DEFAULTS by s1-foundation, not here; this branch reads it with fallback false.

## Decisions

- The line's far edge itself (exactly `NVZ + LINE_WIDTH/2`, within 1e-6 m) is short: matches the out-of-bounds epsilon where the edge counts as line.
- The switch-off gap check is pinned off with the override: a user who turned the switch on must not change the test result.
- `serve_line_short()` returns false when the scorer is not in the tree or Settings has no `get_value`: today's rule is the safe default.
- Stopped the switch-on bench at one seed: serves aim far from the line, so more seeds cannot show a line serve.

## Plan corrections

- None to the rule. Note for the aim question: the human serve aim depth is clamped to at least 2.6 m (`aim_controller.gd` line 127),
  44 cm past the line's far edge, and the AI serves in the bench land about 4.5 m deep, so the aim does not need to move for this switch.
  A serve reaches the line only through flight error.

## Hand-off

- The developer decides whether to turn `gameplay.serve_kitchen_line_short` on (as the default, or as a player setting once s1-foundation's
  Settings key lands). Before turning it on by default, play a few matches with short serves aimed at the 2.6 m minimum to see how often
  flight error now faults on the line.

## Outside my files

- None.
