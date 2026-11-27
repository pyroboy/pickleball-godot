# Package s2-checks (Stage 2)

Branch `swarm/s2-checks`, worktree `pickleball-godot-swarm-wt/s2-checks`. Two of the "Three checks":
check 1, partner quality, and the Real speed scripted human-seat run. No game code changed.

## Built

- `tools/partner_report.py <runs>`: reads `logs/bench_<name>.perf.jsonl` or
  `logs/human_seat_<name>.perf.jsonl`. Per run: partner (actor 2) share of team 0's rally shots;
  misses per 100 balls meant for the partner next to the opponents' rate; partner errors per 100 of
  its shots; claim problems per 100 balls at team 0 (both went / neither went); lost-in balls with
  no claim note; the middle hole (pair_pos); points won by team 0; contacts per point; PASS / FAIL
  against the provisional marks. Definitions are in the script header.
- `tools/real_speed_report.py <runs>`: one row per human-seat run from `probe_outcome` and
  `point_ending`: human hits, hits kept against Casual, misses, errors, faults, points won / lost,
  untracked touches, contacts per point, aim focus engagements, slow-motion seconds, seat tick cost
  (ms per second of rally and worst frame, summed as `tools/human_seat_bench.sh` does); then the
  plan's two-thirds rule as a sentence and the scripted-timing caveat.
- Nine runs, each logged in `docs/BENCH_LOG.md` with its verdict: five `--bench-human` partner
  benches, one scripted human-seat partner run, three Real speed runs.

## Files

- `tools/partner_report.py` (new), `tools/real_speed_report.py` (new)
- `docs/swarm/packages/s2-checks.md` (this note)
- `docs/BENCH_LOG.md`: nine entries with their verdicts (union merge)

## Check 1: partner quality

Objective: does the AI partner share the court well with a human seat for each regular's style? A
style that misses the marks is flagged before the court board can become home (Stage 3).
Marks (provisional): partner share 35-65 %, neither went <= 5 per 100, partner miss rate <= 1.5x
the opponents'. Seed 1, Easy, 120 s (`HUMAN=0 STYLES=0,1,<p>,2 tools/bench.sh s2partner_<p> 120`),
plus `AIM=1 STYLES=0,1,0,2 tools/human_seat_bench.sh s2partner_probe 180`.

| Run | Partner style | Share | Miss /100 partner / opp | Both went /100 (partner side) | Neither went /100 | Middle hole med / p90 m (team 1) | Team 0 won | Contacts / point | Share / Neither / Miss |
|---|---|---|---|---|---|---|---|---|---|
| s2partner_0 | 0 All-Rounder | 10 % (4/40) | 0.0 (0/5) / 0.0 (0/40) | 11.9 (5/42) | n/a | 0.92 / 1.38 (0.87 / 1.29) | 0 of 3 | 20.0 | FAIL / n/a / PASS |
| s2partner_1 | 1 Power Attacker | 8 % (2/25) | 0.0 (0/3) / 6.7 (2/30) | 7.7 (2/26) | n/a | 1.08 / 1.36 (0.90 / 1.22) | 4 of 5 | 11.0 | FAIL / n/a / PASS |
| s2partner_4 | 4 Lob Tactician | 29 % (10/35) | 5.9 (1/17) / 0.0 (0/37) | 12.8 (5/39) | n/a | 0.64 / 1.08 (0.90 / 1.21) | 1 of 3 | 14.3 | FAIL / n/a / FAIL |
| s2partner_2 | 2 Patient Dinker | 16 % (5/32) | 0.0 (0/6) / 0.0 (0/34) | 5.9 (2/34) | n/a | 0.81 / 1.41 (1.00 / 1.23) | 1 of 4 | 16.8 | FAIL / n/a / PASS |
| s2partner_3 | 3 Counterpuncher | 10 % (5/49) | 0.0 (0/8) / 0.0 (0/50) | 6.0 (3/50) | n/a | 0.81 / 1.32 (1.03 / 1.26) | 0 of 1 | 63.0 | FAIL / n/a / PASS |
| s2partner_probe | 0 All-Rounder, real input | 83 % (24/29) | 0.0 (0/26) / 0.0 (0/32) | 0.0 (0/35) | 2.9* (1/35) | 0.84 / 1.30 (0.97 / 1.28) | 0 of 8 | 4.9 | FAIL / PASS / PASS |

In the five `--bench-human` runs the stand-in (actor 0) charges a stroke on 25-49 of its 27-49
planned flights (93-100 %), so both went counts partner-side evidence only (owner changes, the
partner charging on / hitting a ball the coordinator gave the stand-in; in these runs every case
but one is an owner change), and neither went has no mark: it cannot fail while the stand-in is
charging on the ball. Stand-in side, not marked (the stand-in charging on / hitting a ball given to
the partner): 4 / 3 / 13 / 6 / 7. Partner idle on its own lost, reachable ball: 0 in every run.

\* upper bound: the miss tracker (`ai_miss`) runs under `--autoplay` only, so the probe run has no
stroke data and every lost, reachable, owned ball counts. Partner errors (own shot into the net or
out): 0 in every run (opponents 0-10 per 100 shots). Probe run: 3 lost balls had no claim note
(the coordinator named no owner: no reachable offer, so winners). Probe seat cost 20.4 ms/s of
rally, worst frame 5.46 ms. All runs 0 script errors.

Styles 2 and 3 were run because 0, 1 and 4 differed beyond noise (share 10 / 8 / 29 % on about 35
team-0 shots, binomial SD about 6 points; both went as first counted 21 / 19 / 46 per 100, SD
about 7; after the review fix both went no longer differs, 12 / 8 / 13, and share alone justified it).

**Reading.** The partner's miss rate passes for every style except one: the Lob Tactician missed
1 of 17 balls meant for it while the opponents missed none, and against a zero opponent rate any
single miss fails the 1.5x mark, so that FAIL is one event. Both went, counted from the partner's
side, is 6-13 per 100 for all five styles (Lob Tactician 12.8, All-Rounder 11.9), nearly all owner
changes: no style stands apart on it. Neither went is only measured by the scripted seat run (2.9
per 100, an upper bound, PASS for All-Rounder); the `--bench-human` runs cannot fail it, so they
give no neither-went result for any style. The Lob Tactician has the smallest middle hole (0.64 m)
and was given more balls (17 meant against 3-8). The share mark fails everywhere, and for opposite reasons in the two harnesses, so it says
nothing about the partner yet: `--bench-human` plays every ball itself, never coordinated
(`team_coordination_bridge.gd` `advise`), so the partner only gets what actor 0 cannot reach
(8-29 %); the scripted seat sends no movement input, so the partner covers nearly everything
(83 %). Flag: Lob Tactician, for its one miss only (a single event, read as "watch"). No style is cleared on share until
people play it (hand-off). Counts are small (1-8 points per run): read misses and neither went as
counts.

## Real speed, scripted human seat

Objective: is the game playable at Real speed for the scripted seat? Compare hits, misses, faults
and points won for aim speed 0 (Casual), 1 (Real speed), 2 (Short window). If Real speed loses more
than about a third of Casual's human hits, the 0.3 s window is the recommended setting for testers'
Rated trial. `AIM=1 SETS=gameplay.aim_speed=<m> tools/human_seat_bench.sh s2rs_<m> 180`, seed 1,
Easy, styles 0,1,0,2. Aim focus engaged in the m = 0 run (4 times), so the comparison stands.

| Run | Aim speed | Human hits | Kept vs Casual | Misses | Errors | Faults | Won | Lost | Untracked touches | Contacts / point | Aim focus engagements | Slow motion s | Seat ms/s of rally | Worst frame ms |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| s2rs_0 | 0 Casual | 5 | 100 % | 1 | 0 | 0 | 0 | 11 | 6 | 4.00 | 4 | 2.53 | 17.7 | 4.51 |
| s2rs_1 | 1 Real speed | 8 | 160 % | 3 | 0 | 0 | 1 | 10 | 3 | 4.36 | 0 | 0.00 | 20.3 | 4.15 |
| s2rs_2 | 2 Short window | 9 | 180 % | 0 | 0 | 0 | 2 | 9 | 2 | 4.36 | 9 | 2.47 | 18.4 | 5.77 |

Human serves 1 / 1 / 2; 180 game s each (67 / 71 / 53 s of rally); 0 script errors. Untracked =
points lost on a net / out ball after a team-0 paddle touch that was not a shot (see Plan
corrections).

**Reading.** Real speed kept 160 % of Casual's human hits (8 against 5), so it does not lose a
third of them and, by the plan's rule, the 0.3 s window is not needed for the scripted seat. The
modes behave as built: Real speed never slowed time (0 engagements, 0.00 s), the Short window
engaged most often (9 times) in short bursts. Hits plus untracked touches are 11 in all three
modes: the mode changes which touches become shots, not how many balls the seat meets. The probe
releases HIT on a script, at the same moment in every mode, so this shows that the mechanics work
at full speed (the aim plants, contacts land, no errors), not how hard Real speed is for a person;
that is the testers' call. One seed per mode: small counts, but no second seed could plausibly
move 8 against 5 below two thirds, so none was run. The seat cost is within 17.7-20.3 ms per second
of rally (earlier probe runs 11.6-21.6).

## Checks (command and result)

- Smoke `--headless --path . --quit-after 600`: only `ERROR: 2 resources still in use at exit`.
- `tools/rule_tests.gd`: 22 checks, 0 failed, exit 0. `tools/fault_tests.gd`: 62 checks, 0 failed,
  1 known gap, exit 0. `tools/flight_tests.gd`: 22 checks, 0 failed, exit 0.
  `tools/pause_menu_test.gd --fixed-fps 60 -- --mobile-runtime`: 149 PASS, 0 FAIL, exit 0.
- `python3 tools/partner_report.py s2partner_0 s2partner_1 s2partner_4 s2partner_2 s2partner_3 s2partner_probe`:
  the table above. `python3 tools/real_speed_report.py s2rs_0 s2rs_1 s2rs_2`: the table above.
  Both scripts were checked by hand against the note stream of one run (claims, flights and
  endings dumped tick by tick for s2partner_0 and s2partner_probe).
- Nine runs under the team lock, one at a time, each with an objective and a filled verdict; 0
  script errors in all nine.
- Match-load compile bench and switch-off IDENTICAL bench: not run, because no file the match
  loads was changed (two Python tools and docs only).
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`): no errors; the one known
  physics-interpolation warning from the title's menu-ball camera ("possibly benign").
- proc.* cost: no new screen.

## Not checked

- How a person shares the court with the partner: neither harness models it (see the reading).
- How hard Real speed is for a person: scripted release timing.
- Phone frame rate and heat at Real speed.
- Run-to-run spread of the human-seat numbers: one seed each, and the aim focus window runs on
  wall time, so human-seat runs are not exactly repeatable (s2partner_probe and s2rs_0 are the same
  setup and gave 8 and 11 points).
- Opponent partner shares on Medium / Hard (all runs Easy, the bench default).

## Decisions

- Shares count rally contacts only, serves left out: who serves is fixed by the rotation.
- A ball "meant for" an actor = the last owner team_claim named for that flight (the receiver on a
  serve): it is the coordinator's own answer, as the probe's human-miss rule already uses.
- A miss = an `ai_miss` note (coordinator owner) on a flight the team never touched, lost on a ball
  that landed in (WINNER / UNCOVERED, DOUBLE_BOUNCE); `ai_miss` is written for every planned flight,
  hits included, so the note alone is not a miss.
- Both went = both partners charging a stroke on the same ball, or the owner changing mid-flight, or
  the non-owner hitting it: the three ways two players go for one ball that the notes can show. With
  the bench stand-in (detected by `ai_miss` notes of the human actor), partner-side evidence only:
  owner changes, or the partner charging on / hitting a stand-in ball (review fix).
- Neither went has no mark in stand-in runs (shown n/a): the stand-in charges on nearly every ball
  (review fix).
- Neither went counts only balls the coordinator had a reachable offer for: a ball nobody could
  reach is a winner, not a claim problem.
- The middle hole is computed in `partner_report.py` from pair_pos (ball to the nearer partner, shots
  struck between them): `tools/pair_report.py` names it in its header but does not print it.
- No second seed for any run: each partner style had one run by the brief; the Real speed answer
  cannot flip on one more seed; a probe re-run would add spread, not settle the share question.
- Probe left unchanged: it is not broken (aim focus engaged, counts correct for what it tracks);
  moving the human seat would be a new feature, not the smallest fix.

## Plan corrections

- The partner check as planned ("bench with `--bench-human`") cannot judge the share mark: the
  stand-in plays every ball itself, never coordinated, so the partner's share is what actor 0
  leaves (8-29 %). The scripted seat cannot either: it sends no movement, so the partner covers
  83 %. The share mark needs people (or a probe that moves the human seat); neither went, misses
  and the middle hole are what the bench can answer.
- Found a recording gap that the plan does not know about: a physical paddle touch that is not a
  shot (`scripts/match_contact_authority.gd` ~809 `ball.hit_by_actor` with no
  `apply_contact_execution`) changes the ball's last hitter but not `point_ending`'s last contact
  and writes no `flight` note. The point then ends as "UNFORCED_ERROR, NET, actor = the opponent who
  hit before" while the opponent wins it, so the point stamp names the wrong player, and the
  probe counts the touch as neither a hit nor an error. In the human-seat runs this was 6 / 3 / 2 of
  11 points (Casual / Real / Short). It touches the point stamp a player sees, so it belongs to a
  gameplay package with a bench: record physical touches in `point_ending.record_contact` (or skip
  the stamp when the last toucher is unknown). Not fixed here.
- Real speed: the plan's fallback (0.3 s window if Real speed loses over a third of Casual's hits)
  is not triggered by the scripted seat; the decision moves to the testers.

## Review fixes

- Both went in `--bench-human` runs read a stand-in effect as a style property: real. The stand-in
  plays every ball (`team_coordination_bridge.gd` `advise`, "bench human") and charges on 93-100 % of
  them, so "all mates charging" reduced to "the partner charged". `tools/partner_report.py` now
  detects stand-in runs and counts both went from the partner's side only (owner changes, partner on
  a stand-in ball); the stand-in's own going for partner balls is printed apart, not marked. New
  numbers: 11.9 / 7.7 / 12.8 / 5.9 / 6.0 per 100 (were 21.4 / 19.2 / 46.2 / 23.5 / 20.0). The Lob
  Tactician's 46 was mostly the stand-in chasing the 17 balls given to the partner (13 stand-in side).
  Its "both went" flag is withdrawn; the flag now rests on its one miss only, said as one event. Table,
  reading, BENCH_LOG verdicts (s2partner_0, _1, _4, _2, _3) and the hand-off are corrected.
- Neither went could not fail in `--bench-human` runs: real. It counts a ball only when no team-0
  mate charged, and the stand-in charges on nearly all. The mark now prints n/a for stand-in runs
  (BENCH_LOG verdicts corrected); only the probe run (2.9 / 100, upper bound) reports it. The script
  also prints "partner idle" (lost, reachable, partner-owned balls the partner did not charge on),
  the partner-side half of neither went: 0 in all five runs, shown, not marked.
- Rechecked after the fixes: smoke (only `ERROR: 2 resources still in use at exit`); rule_tests 22
  checks 0 failed, fault_tests 62 checks 0 failed 1 known gap, flight_tests 22 checks 0 failed, all
  exit 0; pause_menu_test 149 PASS 0 FAIL exit 0; both report scripts rerun on the logged runs (no
  new bench: the fixes are in a Python tool and docs, no file the match loads). Real speed numbers
  unchanged.
- WHY for styles 2 and 3 stands: it rested on share (29 against 8-10 % on about 35 shots) as well
  as both went, and the share difference is real in the data (more balls given to the Lob Tactician).

## Hand-off

- Testers (TestFlight build of this branch): set Settings > Gameplay > Aim speed to Real speed and
  play at least three full games with an AI partner, then three on Short window; for each, say
  whether you could aim without the slow motion, and how many returns you missed that you think
  you would have made on Casual. If Real speed feels clearly worse than Short window, testers'
  Rated trial uses Short window.
- Watch two or three people play doubles with an AI partner (one game with each regular's
  style if possible, Lob Tactician first, for its one miss and closest spacing): note balls both went for and balls neither went for,
  and whether the partner took about its half. This is the only check of the 35-65 % share mark.
- Phone check: one 3-10 minute match on Real speed, then pull `Documents/perf.jsonl`
  (recipe in `docs/PERFORMANCE_PLAN.md`) to confirm frame rate with no slow motion.

## Outside my files

- `docs/BENCH_LOG.md`: nine entries appended by the bench tools (s2partner_0, _1, _4, _2, _3,
  s2partner_probe, s2rs_0, _1, _2) with verdicts filled, as every bench requires.
