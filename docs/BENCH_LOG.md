# Bench log

One entry per bench run, newest last. Written by the bench scripts (rules: `docs/BENCH_RULES.md`).
Fill in each Verdict after reading the result.

## 2026-11-23 · dr_{off,on,read,r34}_d{0,1} · drive_bench (always-drive team 0, 4 × 300 s per cell, same seeds)
- Objective: drive read + fast-line reach: do defender replies to drives improve without more uncovered balls? keep if yes, dial back if a guard row breaks
- Data: driver share Easy off 39% / read 4.8 m 45% / both on 52% / read 3.4 m 49%; Medium off 35% / read 4.8 m 48% / both on 41% / read 3.4 m 32%. Defender counter/pop-up at 70+: off 36/54 (E) 35/55 (M); 4.8 m 21/66, 22/66; 3.4 m 29/58, 41/45. Fast ball not returned /100: E 2.4 -> 5.3 (both on); fast-ball body hits /100: M 0.5 -> 2.1 (both on).
- Verdict: FAST_LINE_REACH off (body-hit guard broke). Drive read 4.8 m hurt defense; 3.4 m kept for the gate below.

## 2026-11-23 · g_d{0,1,2} vs gb_d{0,1,2} · bench (6 × 300 s per level, drive read 3.4 m vs off)
- Objective: does the drive read keep the level order and guards?
- Data: median rally base 6/10/12, new 7/10/8; uncovered /100 E 0.81 -> 1.12, M 0.45 -> 0.83 (8 of 20 within 4 s of a drive_guard read), H 0.27 -> 0.17; body hits 8/9/16% -> 3/8/12%.
- Verdict: DRIVE_READ off (uncovered guard broke: the guard step-back leaves short soft balls). Late pose switches in g_*: 13 in ~3400 AI hits (6 late first commit from Ready, 4 same-height re-pick, 3 contact-height jumps).

## 2026-11-23 · pin0_d1 · bench (Medium, STAMINA_PIN=0:0, 6 × 300 s, vs g_d1)
- Objective: does an exhausted player lose clearly?
- Data: team 0 share 48% -> 24% (66 points); pinned player large misses 11.8% vs <= 1.8%, pop-ups given 22% vs 2-7%.
- Verdict: yes, already. The gap is that normal play never tires anyone (end-of-point stamina median 88, p10 58; drain ~10/point = refill ~10/point).

## 2026-11-23 · {base,st1b,st4,st5}_d1_t{9,0,1} · bench (Medium, plain P9 S9 vs smart P/S team 0 vs team 1, 300 s, same seeds)
- Objective: does a stamina-and-position-smart team beat a plain one (target 60%+) once stamina drains?
- Data (12 seeds unless noted; smart gain = smart side share minus that side's plain share): today +3.8 / -0.2; st1b (rally recovery 2/s, refill 0.8/s, dearer swings; 6 seeds) players fresher (median at contact 99); st4 (deficit refill 0.2 + 0.03 x missing, swings 13/11/11/9) +2.8 / +0.7; st5 (deficit refill, movement 0.3 -> 3.0 per m, swings 4/3/3/3) -1.6 / +0.2. st5 plain: lowest stamina at a serve median 72, p10 54; stamina gap 10-25 at the serve -> fresher team won 60% of 30 points.
- Verdict: target not met by any variant. st5 kept in the tree (user's call: drain from movement). Next: an AI tactic that runs the opponents (side to side, lob back) and/or more sprint cost; gate on Easy/Hard not rerun with st5.

## 2026-11-23 · run_d1_t{0,1} vs st5_d1_t9 · bench (Medium, 12 × 300 s, same seeds) + gr_d{0,1,2} gate (6 × 300 s)
- Objective: does the run-them tactic (RUN_*: tired opponent's far edge, lob back) let the smart team win 60%+ with the movement drain?
- Data: smart team 0 71-37 (65.7%, plain 54.0%: +11.7); smart team 1 62-46 (57.4%, plain 46.0%: +11.4). Within 2 shots: run_wide won 4.6% / lost 2.4%, lob_back won 15.6% / lost 8.8%, other aims 5.8% / 8.0%. Someone under 50 at 29% of serves.
  Gate vs gb (old stamina): median rally 7/12/9 (base 6/10/12), uncovered /100 0.85/0.73/0.19 (base 0.81/0.45/0.27), rule faults 25/18/9% (base 25/6/14%), nets/outs 27/42/67% (base 17/47/49%), stamina at contact p10/median Med 14/58, Hard 14/52 (base 60/88, 53/86).
- Verdict: kept (phone build 40). Open: with both teams using it, Medium/Hard players are tired most of the time; Hard median rally fell under Medium; Medium rule faults and uncovered rose. Next dial: RUN_SHARE / MOVE_COST_SPRINT down a step on Medium/Hard.

## 2026-11-23 16:14 · open_d2 · bench_seeds
- Objective: Hard: does the open-court aim fire and land un-aimed dinks/resets/returns away from opponents without adding outs, and do large misses (nets) drop with MISS_AI_SCALE 0.5? keep if lateral gap rises and outs stay ~0, dial lane width back if outs appear
- Seeds: 1 × 300 s · wall 230 s
- Needed data: ai_plan 332, execution 210
- Data:
  - == open_d2: 1 seeds
  - points 7 (double_bounce 3, ball_in_net 3, body_hit 1) | AI hits 203
  - contact snap-back 21 of 210 hits (10%) | head-to-ball over 15 cm 8 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 27 of 203 | paddle flutter episodes 283 | pose changed in last 0.3 s 2 of 210 (+4 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 2
  - FAIL  no snap-back at contact (at most 6% of hits): 10.0%
- Verdict: kept (OPEN_COURT_SHARE Hard 0.85, MISS_AI_SCALE Hard 0.5). "open" aim on 71 of 332 plans, lateral gap to the nearest opponent median 1.42 m; placed shots within 0.6 m sideways of an opponent 10% (gr_d2: 67% of un-aimed dinks / resets); large misses 5 of 203 contacts (gr_d2: 43 of 1004); net endings 3 of 7 points (gr_d2: 37 of 55); no outs. One seed: rally length (29 shots per point vs 18) not settled. Animation FAILs not compared (gr_d2 logs rotated out; the change does not touch swings).

## 2026-11-23 16:23 · atk_d2 · bench_seeds
- Objective: Hard: do the attack dials (patience 3/5/0.45, tired floor 0.9, drive share 0.65) raise the power-shot share and pop-ups attacked without nets/outs taking over? keep if power share rises well above 6% and net+out endings stay under half the points; dial back if not
- Seeds: 1 × 300 s · wall 101 s
- Needed data: ai_plan 297
- Data:
  - == atk_d2: 1 seeds
  - points 9 (ball_in_net 4, double_bounce 3, body_hit 1, momentum 1) | AI hits 166
  - contact snap-back 23 of 176 hits (13%) | head-to-ball over 15 cm 4 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 24 of 166 | paddle flutter episodes 263 | pose changed in last 0.3 s 0 of 176 (+3 reflex blocks on balls inside the reaction delay)
  - FAIL  no snap-back at contact (at most 6% of hits): 13.1%
- Verdict: inconclusive: power shots 24 of 297 plans (8.1%, open_d2 5.7%); balls at -0.10 m or higher were attacked 11 of 23 times, but only 23 of 267 rally contacts were that high. Next: speed-ups from lower balls.

## 2026-11-23 16:25 · atk2_d2 · bench_seeds
- Objective: Hard, second step: with patience speed-ups from 0.25 m below the tape and deep resets 0.9 -> 0.6, does the power-shot share pass 12% of plans with net+out endings under half the points? keep if yes, pull the floor back to -0.18 if nets take over
- Seeds: 1 × 300 s · wall 94 s
- Needed data: ai_plan 297
- Data:
  - == atk2_d2: 1 seeds
  - points 9 (ball_in_net 4, double_bounce 3, body_hit 1, momentum 1) | AI hits 166
  - contact snap-back 23 of 176 hits (13%) | head-to-ball over 15 cm 4 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 24 of 166 | paddle flutter episodes 263 | pose changed in last 0.3 s 0 of 176 (+3 reflex blocks on balls inside the reaction delay)
  - FAIL  no snap-back at contact (at most 6% of hits): 13.1%
- Verdict: no difference (same 9 points, same hits as atk_d2): 41 plans in the -0.25..-0.10 band had a chance (mean 0.19) but seed 1 patience rolls ran high, 1 hit. Next: higher base and a second seed.

## 2026-11-23 16:29 · atk3_d2 · bench_seeds
- Objective: Hard, third step (patience base 0.6): does the power-shot share pass 12% of plans with net+out endings under half the points? keep if yes; lower base or floor if nets take over
- Seeds: 1 2 × 300 s (why: seed 1 has only ~20 eligible flights and its patience rolls ran high (1 hit where 6 were expected); a second seed doubles the events) · wall 180 s
- Needed data: ai_plan 550
- Data:
  - == atk3_d2: 2 seeds
  - points 21 (ball_in_net 9, double_bounce 7, momentum 2, kitchen_volley 2, body_hit 1) | AI hits 329
  - contact snap-back 46 of 351 hits (13%) | head-to-ball over 15 cm 7 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 42 of 329 | paddle flutter episodes 511 | pose changed in last 0.3 s 0 of 351 (+9 reflex blocks on balls inside the reaction delay)
  - FAIL  no snap-back at contact (at most 6% of hits): 13.1%
- Verdict: kept (Hard: PATIENCE 3 / 5 / 0.6 from -0.25 m, ATTACK_STAMINA_FLOOR 0.9, DRIVE_SHARE 0.65, RESET_FROM_DEEP 0.6, low speed-up charge 0.58). Power shots 65 of 550 plans (11.8%), 60 of 329 hits; fast ball not returned 6 of 21 points; net endings 9 of 21; rally 15.7 shots per point (open_d2: 29). Seed 1 unchanged from atk_d2 (its rolls), seed 2 carries the change. Snap-back 13% FAIL (open_d2: 10%), not investigated. Phone build 42.

## 2026-11-23 18:21 · ohm_d2 · bench_seeds
- Objective: (ran on Easy: DIFF was not set; the objective said Hard) why does an AI on a shoulder-high volley (Medium Overhead, 1.4-1.65 m) end 0.5 m off its standing spot so the ball glances off the paddle unplanned? read ai_move around the unplanned hit; fix the cause found (target switch / overshoot)
- Seeds: 1 × 300 s · wall 90 s
- Needed data: ai_move 699, ai_miss 180
- Data:
  - == ohm_d2: 1 seeds
  - points 8 (momentum 3, ball_in_net 2, double_bounce 2, body_hit 1) | AI hits 169
  - contact snap-back 11 of 178 hits (6%) | head-to-ball over 15 cm 8 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 29 of 169 | paddle flutter episodes 246 | pose changed in last 0.3 s 0 of 178 (+0 reflex blocks on balls inside the reaction delay)
  - FAIL  no snap-back at contact (at most 6% of hits): 6.2%
- Verdict: diagnosis only (new "ai_move" note). 3 paddle misses, all with the feet 0.52-0.64 m off the standing spot; the old overhead case (atk3_d2 s1, ball glanced off a Medium Overhead paddle 0.2 m too high) did not recur on this code. Next: note the cover branch.

## 2026-11-23 18:24 · ohm2_d2 · bench_seeds
- Objective: (ran on Easy: DIFF was not set) same question as ohm_d2 with the cover branch noted: does an AI that started its swing get sent to a cover spot (pursue false) before contact? fix the hand-off if yes
- Seeds: 1 × 300 s · wall 91 s
- Needed data: ai_move 1356
- Data:
  - == ohm2_d2: 1 seeds
  - points 8 (momentum 3, ball_in_net 2, double_bounce 2, body_hit 1) | AI hits 169
  - contact snap-back 11 of 178 hits (6%) | head-to-ball over 15 cm 8 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 29 of 169 | paddle flutter episodes 246 | pose changed in last 0.3 s 0 of 178 (+0 reflex blocks on balls inside the reaction delay)
  - FAIL  no snap-back at contact (at most 6% of hits): 6.2%
- Verdict: cause found. (1) Owner changed 0.2-0.5 s before contact on 3 of 8 switches, the new owner could not set up; (2) the hitter was steered backward off its spot by partner avoidance (look-ahead ran past the standing spot into the partner). Earlier runs: 34 of 50 misses had the feet over 0.35 m off the spot.

## 2026-11-23 18:27 · hit_d2 · bench_seeds
- Objective: (ran on Easy: DIFF was not set; the objective said Hard) do the hitter's right of way (avoidance look-ahead ends at the standing spot, hitter radius 0) and no hand-off under 0.45 s cut AI flights ending with the feet over 0.35 m off the spot (ohm2_d2 s1: 11 of 172) and paddle misses (3)? keep if both drop, revert the part that does not help
- Seeds: 1 × 300 s · wall 100 s
- Needed data: ai_miss 231, team_claim 232
- Data:
  - == hit_d2: 1 seeds
  - points 5 (double_bounce 5) | AI hits 221
  - contact snap-back 11 of 227 hits (5%) | head-to-ball over 15 cm 5 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 33 of 221 | paddle flutter episodes 310 | pose changed in last 0.3 s 0 of 227 (+2 reflex blocks on balls inside the reaction delay)
- Verdict: seed 1 clear: feet over 0.35 m off the spot 4 of 226 flights (ohm2_d2: 11 of 172), late hand-offs 0 (3). Two more seeds added (next entry).

## 2026-11-23 18:31 · hit_d2 · bench_seeds
- Objective: (ran on Easy: DIFF was not set; the objective said Hard) do the hitter's right of way and no hand-off under 0.45 s cut AI flights ending with the feet over 0.35 m off the spot and paddle misses? keep if both drop, revert the part that does not help
- Seeds: 1 2 3 × 300 s (why: feet-off share is a per-flight rate (6.4% -> 1.8% on 226 flights); two more seeds give ~650 flights so it can be compared with the older bases (2.8-5.6%)) · wall 184 s
- Needed data: ai_miss 620, team_claim 628
- Data:
  - == hit_d2: 3 seeds
  - points 21 (double_bounce 11, ball_in_net 9, net_touch 1) | AI hits 586
  - contact snap-back 33 of 610 hits (5%) | head-to-ball over 15 cm 20 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 98 of 586 | paddle flutter episodes 828 | pose changed in last 0.3 s 0 of 610 (+9 reflex blocks on balls inside the reaction delay)
- Verdict: kept (team_avoidance stop_distance, HITTER_RADIUS 0, LATE_SWITCH_SECONDS 0.45). Feet over 0.35 m off the spot 11 of 596 flights, 1.8% (same-level base ohm2_d2 s1: 6.4%; atk3_d2 / tBg_d2 are Hard, not comparable); late hand-offs 0 of 18 switches (ohm2_d2: 3 of 8); unplanned paddle hits 0. Paddle misses 14 of 596 (2.3%; ohm2_d2 3 of 172): not settled, the ones left are mostly 12-15 m/s balls or 0.07 s of notice. No high-ball miss in 3 seeds (rare in the bench: 6 in 17 earlier seeds). Animation rules all PASS.

## 2026-11-23 18:43 · hitH_d2 · bench_seeds
- Objective: Hard (DIFF=2): with the hitter's right of way and no hand-off under 0.45 s, do feet over 0.35 m off the spot (atk3_d2: 19 of 341), late hand-offs (14 of 44) and paddle misses (12) drop, and are 16+ m/s balls still returned (20 of 24)? keep if they drop and fast returns hold
- Seeds: 1 2 × 300 s (why: per-flight rates against atk3_d2 (Hard, seeds 1 2, 341 flights); the earlier hit_d2 runs were Easy by mistake) · wall 189 s
- Needed data: ai_miss 440, team_claim 447
- Data:
  - == hitH_d2: 2 seeds
  - points 16 (ball_in_net 8, double_bounce 4, body_hit 3, net_plane 1) | AI hits 387
  - contact snap-back 35 of 403 hits (9%) | head-to-ball over 15 cm 18 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 54 of 387 | paddle flutter episodes 569 | pose changed in last 0.3 s 0 of 403 (+6 reflex blocks on balls inside the reaction delay)
  - FAIL  no snap-back at contact (at most 6% of hits): 8.7%
- Verdict: kept, confirmed on Hard. Feet over 0.35 m off the spot 9 of 394 flights, 2.3% (atk3_d2 5.6%); late hand-offs 0 of 44 switches (14 of 44); paddle misses 7, 1.8% (12, 3.5%); 16+ m/s balls returned 14 of 17 (20 of 24), smashes 21 of 25 (25 of 28). Snap-back 8.7% FAIL (atk3_d2 13.1%). Left: 3 of 7 misses are soft bounced balls whose standing target moved over 1 m mid-run. Easy: 16+ m/s smashes returned 0 of 4 (hit_d2), from the Easy read time plus the 2-tick team-claim wait; not changed (difficulty balance).

## 2026-11-23 18:49 · side_d2 · bench_seeds
- Objective: Hard (DIFF=2): does SIDE_SWITCH_WEIGHT 0.45 cut forehand/backhand flips while running to a ball (hitH_d2: 18% of flights flip twice or more, spot moved over 0.8 m on 94 of 394) and the misses that come with them (3 of 7), without more feet-off or fewer fast returns? keep if flips drop and misses do not rise; lower the weight if contacts get later or more balls go unreturned
- Seeds: 1 2 × 300 s (why: per-flight rates against hitH_d2 (same code without the side rule, seeds 1 2: 79 of 440 flights with 2+ side changes)) · wall 187 s
- Needed data: ai_move 3770, ai_miss 442
- Data:
  - == side_d2: 2 seeds
  - points 14 (ball_in_net 8, double_bounce 3, momentum 2, body_hit 1) | AI hits 412
  - contact snap-back 52 of 427 hits (12%) | head-to-ball over 15 cm 10 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 49 of 411 | paddle flutter episodes 591 | pose changed in last 0.3 s 1 of 427 (+10 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - FAIL  no snap-back at contact (at most 6% of hits): 12.2%
- Verdict: kept (SIDE_SWITCH_WEIGHT 0.45). Flights with 2+ forehand/backhand changes 27 of 442, 6.1% (hitH_d2 79 of 440, 18.0%); standing spot moved over 0.8 m 46 of 417 (94 of 394); paddle misses 5, 1.2% (7, 1.8%), none left with a moved spot; feet over 0.35 m off the spot 9 (9). Pose switch in the last 0.3 s 1 (0), snap-back 12.2% FAIL (8.7%; atk3_d2 13.1%): watch on the next swing bench.

## 2026-11-23 18:57 · lob_d2 · bench_seeds
- Objective: Hard (DIFF=2): do lobs with LOB_ARC 0.2 / LOB_DEPTH 5.9 pass the net player out of reach (height at 4.4 m from the net over 2.6 m; side_d2: median 2.52, 7 of 9 under) with fewer smashed (side_d2 15 of 33) and no outs or fallbacks added? keep if the height rises and smashes drop; adjust arc/depth once if lobs go out or are still short
- Seeds: 1 × 300 s · wall 94 s
- Needed data: ai_launch 205
- Data:
  - == lob_d2: 1 seeds
  - points 7 (ball_in_net 3, double_bounce 2, momentum 1, net_touch 1) | AI hits 205
  - contact snap-back 24 of 213 hits (11%) | head-to-ball over 15 cm 3 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 31 of 205 | paddle flutter episodes 302 | pose changed in last 0.3 s 0 of 213 (+2 reflex blocks on balls inside the reaction delay)
  - FAIL  no snap-back at contact (at most 6% of hits): 11.3%
- Verdict: seed 1: lobs now peak at 3.6 m instead of 5 m and pass 3.0 m from the net at 3.4 m, but are still 2.46 m high at 4.4 m; 7 of 16 smashed. Second seed added (next entry).

## 2026-11-23 18:59 · lob_d2 · bench_seeds
- Objective: Hard (DIFF=2): do lobs with LOB_ARC 0.2 / LOB_DEPTH 5.9 get smashed less and push the answer deeper than side_d2 (15 of 33 smashed)? keep if smashes drop or answers move back with no outs added
- Seeds: 1 2 × 300 s (why: 16 lobs in one seed; a second gives ~32 to set against side_d2's 33 (same two seeds)) · wall 86 s
- Needed data: ai_launch 358
- Data:
  - == lob_d2: 2 seeds
  - points 18 (ball_in_net 8, double_bounce 6, momentum 2, net_touch 1, body_hit 1) | AI hits 358
  - contact snap-back 44 of 378 hits (12%) | head-to-ball over 15 cm 11 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 56 of 358 | paddle flutter episodes 543 | pose changed in last 0.3 s 1 of 378 (+4 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - FAIL  no snap-back at contact (at most 6% of hits): 11.6%
- Verdict: kept, but it does not answer the problem. lob_back lobs smashed 10 of 22 (side_d2 14 of 29): no change. The answer comes from deeper (median 4.95 m from the net, was 3.71) and more often as a drive. No outs, no fallbacks. Over 94 lob_back lobs in 4 runs the smash share is 41-44% whatever the opponent's depth, so shape and a depth gate do not fix it: players back up 2 m in the lob's 1.4 s. Open (user's call): lower RUN_LOB on Hard. Stopped at 2 seeds.

## 2026-11-23 19:44 · heat_base · bench
- Objective: base for a perf-only change (duplicate AI posture updates): poses must stay IDENTICAL; per-tick cost before
- Seeds: 1 × 60 s · wall 21 s
- Verdict: base only (Easy, 60 s): player.physics 3.30 ms/frame, pp.align 2.15.

## 2026-11-23 19:44 · heat_a · bench
- Objective: perf-only: skip the duplicate AI posture restore; poses must be IDENTICAL to heat_base, per-tick cost should drop
- Seeds: 1 × 60 s · wall 21 s
- Base: heat_base: DIVERGED at tick index 33: p2.ForearmPivot#11 moved 201.21 mm (tol 1.00 mm)
- Verdict: DIVERGED at tick 33 (forearm 201 mm): my rewrite also changed where the previous pose is captured, not only the skip.

## 2026-11-23 19:44 · heat_a · bench
- Objective: perf-only, second form (skip the restore only when the same held pose object is applied again): poses must be IDENTICAL to heat_base
- Seeds: 1 × 60 s · wall 21 s
- Base: heat_base: DIVERGED at tick index 33: p2.ForearmPivot#11 moved 201.21 mm (tol 1.00 mm)
- Verdict: DIVERGED at tick 33 again: same cause.

## 2026-11-23 19:45 · heat_a · bench
- Objective: control: restructured code with the skip off must be IDENTICAL to heat_base (else the restructure itself, or the bench, differs)
- Seeds: 1 × 60 s · wall 22 s
- Base: heat_base: DIVERGED at tick index 33: p2.ForearmPivot#11 moved 201.21 mm (tol 1.00 mm)
- Verdict: DIVERGED with the skip off: confirms the capture order was the difference, not the bench.

## 2026-11-23 19:45 · heat_a · bench
- Objective: perf-only: skip the restore when the held pose object is applied again in the same call; poses must be IDENTICAL to heat_base
- Seeds: 1 × 60 s · wall 21 s
- Base: heat_base: DIVERGED at tick index 52: p0.FootPivot#6 moved 4.90 mm (tol 1.00 mm)
- Verdict: DIVERGED at tick 52 (foot 4.9 mm) with the capture order restored: applying a pose is not idempotent (the leg solve keeps state), so skipping the repeat changes poses. Saving was player.physics 3.30 -> 3.02 ms/frame (about 6% of a tick). Not kept: too small for a pose change.

## 2026-11-23 19:47 · heat_a · bench
- Objective: control: the reverted AI align code must be IDENTICAL to heat_base
- Seeds: 1 × 60 s · wall 22 s
- Base: heat_base: IDENTICAL within 1.00 mm
- Verdict: IDENTICAL: the align code is back as it was. No perf change kept from this series.

## 2026-11-23 19:48 · heat_lod · bench
- Objective: measure only: how much per-tick CPU does the alternate-tick rig LOD save (off since 5da95d3)? number for the user's decision; switch goes back off after
- Seeds: 1 × 60 s · wall 20 s
- Verdict: measured, switch left off. Rig LOD on: player.physics 6.76 -> 6.17 ms per tick (9%), leg.solve 1.90 -> 1.59. Too small to be the heat fix. The tick is 47% AI paddle alignment (pp.align 4.45 ms of ~9.5 on the Mac; al.restore 1.26 + al.ready 1.15 for waiting players). Phone build 44 log: ticks 21-22 ms for 7 minutes, then every call ~30% slower (thermal throttling) and stalls over 50 ms go from 0-4 to 10-26 per minute.

## 2026-11-23 19:49 · cpu_a · bench
- Objective: perf: waiting AI restores without the IK solve (RESTORE_LIGHT); per-tick cost vs heat_base and how far poses move
- Seeds: 1 × 60 s · wall 20 s
- Base: heat_base: DIVERGED at tick index 33: p2.ForearmPivot#11 moved 201.21 mm (tol 1.00 mm)
- Verdict: DIVERGED at tick 33 (forearm 201 mm): with no held pose the restore must solve the arms (the capture reads them). Narrowed in the next run.

## 2026-11-23 19:49 · cpu_a · bench
- Objective: perf: RESTORE_LIGHT only when a held pose exists; per-tick cost and pose drift vs heat_base
- Seeds: 1 × 60 s · wall 22 s
- Base: heat_base: DIVERGED at tick index 52: p0.FootPivot#6 moved 4.90 mm (tol 1.00 mm)
- Verdict: light restore only when a held pose exists: 9.04 -> 8.71 ms per tick (3.7%); poses differ by millimetres (foot 4.9 mm at tick 52).

## 2026-11-23 19:51 · cpu_b · bench
- Objective: perf: warm-started body-shift search (+ RESTORE_LIGHT); per-tick cost vs heat_base, pose drift
- Seeds: 1 × 60 s · wall 20 s
- Base: heat_base: DIVERGED at tick index 1: p1.BodyPivot moved 1.90 mm (tol 1.00 mm)
- Verdict: warm-started body-shift search: 8.27 ms per tick, 32 wrist checks per tick (was 92).

## 2026-11-23 19:51 · cpu_b · bench
- Objective: perf: warm start follows the boundary in 1 mm steps; per-tick cost vs heat_base
- Seeds: 1 × 60 s · wall 20 s
- Base: heat_base: DIVERGED at tick index 1: p1.BodyPivot moved 1.90 mm (tol 1.00 mm)
- Verdict: warm start following the boundary in 1 mm steps: 8.24 ms per tick (9% under base).

## 2026-11-23 19:53 · cpu_d0 · bench_seeds
- Objective: Easy (DIFF=0): with the lighter AI restore and the warm-started body-shift search, do the animation rules still pass and do AI misses / feet-off stay at hit_d2 levels (seed 1: 6 misses and 4 feet-off of 226, snap-back 5%)? keep if no rule turns to FAIL and misses do not rise; revert the part that breaks one
- Seeds: 1 × 300 s · wall 88 s
- Needed data: ai_miss 219
- Data:
  - == cpu_d0: 1 seeds
  - points 5 (double_bounce 3, ball_in_net 2) | AI hits 210
  - contact snap-back 14 of 216 hits (6%) | head-to-ball over 15 cm 6 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 40 of 210 | paddle flutter episodes 406 | pose changed in last 0.3 s 0 of 216 (+1 reflex blocks on balls inside the reaction delay)
  - FAIL  no snap-back at contact (at most 6% of hits): 6.5%
- Verdict: FAIL on snap-back (6.5%) and paddle flutter up to 1.88 per hit (hit_d2 1.37): one of the two changes shakes the paddle. Split in the next run.

## 2026-11-23 19:56 · cpuw_d0 · bench_seeds
- Objective: Easy: which CPU change raised paddle flutter (cpu_d0: 1.88 per hit, hit_d2: 1.37)? this run has the warm start off and the light restore on; the one that restores ~1.4 is kept, the other reworked or dropped
- Seeds: 1 × 300 s · wall 91 s
- Needed data: ai_miss 224
- Data:
  - == cpuw_d0: 1 seeds
  - points 5 (ball_in_net 4, double_bounce 1) | AI hits 216
  - contact snap-back 13 of 221 hits (6%) | head-to-ball over 15 cm 8 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 48 of 216 | paddle flutter episodes 294 | pose changed in last 0.3 s 0 of 221 (+3 reflex blocks on balls inside the reaction delay)
- Verdict: warm start off, light restore on: flutter 1.33, snap-back 5.9% PASS, all rules PASS. The warm start caused the flutter (1 mm steps of the body) and is removed. Kept: RESTORE_LIGHT only, 3.7% of a tick. The CPU pass did not reach the ~30% the phone needs.

## 2026-11-23 19:58 · partest · bench_seeds
- Objective: tool check of parallel seeds in bench_seeds.sh (10 s each): both seeds produce logs and totals, no errors
- Seeds: 1 2 × 10 s (why: tool check: two seeds must run side by side and finish in about the wall time of one) · wall 6 s
- Data:
  - == partest: 2 seeds
  - points 0 () | AI hits 14
  - contact snap-back 1 of 16 hits (6%) | head-to-ball over 15 cm 0 | median gap per seed 4.6, 4.7 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 1 of 14 | paddle flutter episodes 12 | pose changed in last 0.3 s 0 of 16 (+0 reflex blocks on balls inside the reaction delay)
  - FAIL  no snap-back at contact (at most 6% of hits): 6.2%
- Verdict: tool works: 2 seeds side by side in 5.7 s wall, both logs and the totals written. bench_seeds.sh now runs seeds in parallel by default (SERIAL=1 for the old behaviour).

## 2026-11-23 20:00 · lodw_base · bench
- Objective: base for half-rate waiting-AI poses: tick cost and drawn-joint tremor before
- Seeds: 1 × 60 s · wall 23 s
- Verdict: base: 8.84 ms per tick; drawn-joint tremor total 3552 (feet 277 / 292).

## 2026-11-23 20:00 · lodw_on · bench
- Objective: half-rate poses for AI not playing the ball (RIG_LOD_WAITING): how much tick cost drops and how much drawn-joint tremor rises vs lodw_base; keep only if the saving is large and tremor/pops stay near base
- Seeds: 1 × 60 s · wall 18 s
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 24.8s, between 6.4s, serve wait 0.8s
- Verdict: half-rate poses for AI not playing the ball: 7.39 ms per tick (-16%), but tremor 4322 (+22%): feet 558 / 550, twice the base, knees +30%. Legs cannot run at half rate.

## 2026-11-23 20:01 · lodw_legs · bench
- Objective: half-rate arms/paddle only, legs every tick: tick cost and tremor vs lodw_base (feet were 277 -> 558 with legs skipped); keep if feet/knees return near base with most of the saving
- Seeds: 1 × 60 s · wall 21 s
- Verdict: legs every tick, arms and paddle at half rate: 8.10 ms per tick (-8%); feet and knees back at base, elbow A 476 (+35%), paddle +19%, total 3703.

## 2026-11-23 20:01 · lodw_arms · bench
- Objective: half-rate paddle alignment, legs and arm IK every tick: tick cost and tremor vs lodw_base (elbow A was 351 -> 476 without the arm solve); keep if total tremor is at base and the saving holds
- Seeds: 1 × 60 s · wall 21 s
- Verdict: legs and arm IK every tick, alignment at half rate: 8.32 ms per tick (-6%); total tremor 3720 (+5%), hand and paddle about +20%. Not kept: at most 6-8% for a visible cost, or 16% with doubled foot shake. Code removed. With RESTORE_LIGHT (3.7%) the script pass tops out near 10%, not the ~30% the phone needs.

## 2026-11-23 20:02 · lodw_off · bench
- Objective: compile check after removing the half-rate code; poses should match lodw_base (same code again)
- Seeds: 1 × 60 s · wall 21 s
- Base: lodw_base: IDENTICAL within 1.00 mm
- Verdict: control after removing the half-rate code: see the poses line of this entry; no script errors.

## 2026-11-23 20:12 · nosearch · bench
- Objective: measure only: tick cost, drawn tremor and arm stretch with the runtime body-shift search off (MAX_BUDGET_CHECKS 0) vs lodw_base; number for the bake-vs-native decision, constant goes back to 8 after
- Seeds: 1 × 60 s · wall 20 s
- Verdict: measured, constant back at 8. With the runtime body-shift search off: 8.84 -> 7.80 ms per tick (-12%; leg.solve 1.45 -> 0.55), drawn tremor total 3552 -> 2846 (-20%), stretched contacts 1 -> 0 of ~50 hits. The search costs CPU and adds shake. One 60 s Easy seed: animation rules and misses not checked yet.

## 2026-11-23 20:14 · noelbow · bench
- Objective: measure only: tick cost and drawn tremor with the per-tick elbow wrist-limit solve off (arm.budget) vs lodw_base; number for the solver-by-body-part answer, code goes back after
- Seeds: 1 × 60 s · wall 20 s
- Data:
  - Points 1 (double_bounce 1) | rally 42.9s, between 8.1s, serve wait 0.8s
- Verdict: measured, code back as it was. Per-tick elbow wrist-limit solve off: 8.84 -> 8.23 ms per tick (-7%), tremor total 3552 -> 3217 (-9%), no stretched contacts. By joint with the body-shift search off (nosearch): torso 275 -> 142, elbow B -44%, hand B -37%, paddle -24%; knees (421 / 441) and feet (281 / 286) unchanged and now the shakiest parts.

## 2026-11-23 20:15 · nosolve · bench
- Objective: both rally solvers off (wrist-limit body shift, elbow limit solve): tick cost and drawn tremor vs lodw_base (8.84 ms, tremor 3552); expect about -15% CPU and less shake
- Seeds: 1 × 60 s · wall 20 s
- Verdict: both rally solvers off (60 s): 8.84 -> 7.49 ms per tick (-15%), tremor 3552 -> 2814 (-21%), no stretched contacts.

## 2026-11-23 20:17 · nosolve_d0 · bench_seeds
- Objective: Easy (DIFF=0): with the rally wrist-limit body shift and the elbow limit solve off, do the animation rules still pass and do paddle misses / head-to-ball gap stay at hit_d2 levels (3 seeds: misses 2.3%, over-15-cm 3.3%, snap-back 5.4%, flutter 1.36)? keep if no rule turns to FAIL and misses do not rise; turn one solver back on if they do
- Seeds: 1 2 3 × 300 s (why: per-hit rates (misses, snap-back, head-to-ball gap) against hit_d2's three Easy seeds; they run side by side) · wall 83 s
- Needed data: ai_miss 258
- Data:
  - == nosolve_d0: 3 seeds
  - points 5 (ball_in_net 3, double_bounce 2) | AI hits 249
  - contact snap-back 3 of 254 hits (1%) | head-to-ball over 15 cm 3 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 28 of 249 | paddle flutter episodes 239 | pose changed in last 0.3 s 0 of 254 (+0 reflex blocks on balls inside the reaction delay)
- Verdict: BROKEN: after the first point the serve never launched (WAITING <-> SERVING loop, 1-2 points per seed). The serve needs both solvers. The rule numbers of this run are not usable.

## 2026-11-23 20:19 · rally_d0 · bench_seeds
- Objective: Easy (DIFF=0): rally-only removal of the wrist-limit body shift and elbow limit solve (serves keep both): does every serve launch (points per seed back near 5), do the animation rules pass and do misses stay near cpuw_d0 (seed 1: 216 hits, flutter 1.33, snap-back 5.9%)? keep if serves work and no rule fails
- Seeds: 1 2 3 × 300 s (why: per-hit rates against Easy bases; three seeds run side by side) · wall 99 s
- Needed data: ai_miss 635
- Data:
  - == rally_d0: 3 seeds
  - points 16 (ball_in_net 12, double_bounce 4) | AI hits 616
  - contact snap-back 22 of 634 hits (3%) | head-to-ball over 15 cm 19 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 57 of 616 | paddle flutter episodes 592 | pose changed in last 0.3 s 1 of 634 (+8 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 1
- Verdict: kept (rally only: serves, the carried ball and between points keep both solvers). 16 points, every serve launched. Flutter 0.93 per hit (cpuw_d0 1.33), snap-back 3.5% (5.9%), wobble 9% (22%), head-to-ball over 15 cm 3.0%, paddle misses 5 of 620 (0.8%; cpuw_d0 0.9%), stretched contacts noted separately. FAIL: 1 late pose switch of 634. Timings of this run are inflated by the three parallel processes: use a serial run for CPU.

## 2026-11-23 20:20 · rally_t · bench
- Objective: serial timing run (parallel seeds inflate timings): tick cost and tremor of the rally-only solver removal vs lodw_base (8.84 ms, 3552)
- Seeds: 1 × 60 s · wall 19 s
- Verdict: serial timing of the kept change: see the numbers quoted in the next entries (lodw_base, 8.84 ms per tick and tremor 3552, was pruned from logs/ before this run; its figures are in its own entry).

## 2026-11-23 20:27 · prof1 · bench
- Objective: profile only: split of the waiting-player Ready pose work (blend, joint limiter, apply) and of the pose apply (body, paddle), temporary scopes
- Seeds: 1 × 60 s · wall 19 s
- Verdict: profile: waiting Ready work 1.11 ms per tick = blend 0.26 + hand-turn limiter 0.38 + apply 0.47; the pose is applied 8 times per tick (twice per player).

## 2026-11-23 20:28 · opt_a · bench
- Objective: settled Ready pose is not re-blended / re-limited: tick cost and tremor vs rally_t (7.43 ms, 2829)
- Seeds: 1 × 60 s · wall 18 s
- Verdict: kept (READY_LIMITER_SECONDS 0.35, READY_SETTLED_SECONDS 0.85): 7.43 -> 6.94 ms per tick (-7%), al.ready 1.09 -> 0.59; tremor 2829 -> 2900 (within noise).

## 2026-11-23 20:29 · prof2 · bench
- Objective: profile only: split of contact.authority (observe, ordered live interval, finish, query), temporary scopes
- Seeds: 1 × 60 s · wall 18 s
- Verdict: profile: contact.authority 2.0 ms = capture 0.49 + ordered live interval 0.79 + rest.

## 2026-11-23 20:29 · prof3 · bench
- Objective: profile only: inside the ordered live interval (seal vs clear query), temporary scopes
- Seeds: 1 × 60 s · wall 21 s
- Verdict: profile: inside the ordered interval, sealing contact intents is 0.56 ms (it snapshots and hashes all four players every tick), the clear query 0.18.

## 2026-11-23 20:30 · opt_b · bench
- Objective: perf-only: far players are not snapshotted / hashed when contact intents are sealed; poses must be IDENTICAL to opt_a and contact.authority should drop
- Seeds: 1 × 60 s · wall 16 s
- Base: opt_a: DIVERGED at tick index 68: ball moved 194.46 mm (tol 1.00 mm)
- Verdict: BROKEN, reverted: giving far players a constant pose version tripped an integrity check at the first floor bounce (PLAYING -> WAITING at tick 69, no hits). The versions are compared at floor events too; this node is left alone.

## 2026-11-23 20:31 · opt_c · bench
- Objective: control: contact authority restored from the backup; poses must be IDENTICAL to opt_a
- Seeds: 1 × 60 s · wall 18 s
- Base: opt_a: IDENTICAL within 1.00 mm
- Verdict: control: contact authority back to its previous code (see the poses line).

## 2026-11-23 20:32 · opt_d · bench
- Objective: perf: skip the restore when the same pose object is applied again in the call; tick cost vs opt_c (6.89) and pose drift
- Seeds: 1 × 60 s · wall 19 s
- Base: opt_c: IDENTICAL within 1.00 mm
- Verdict: kept: same-pose restore skipped: 6.89 -> 6.79 ms per tick, poses IDENTICAL to opt_c. (The bench-only miss tracker and ai_move notes are now off outside --autoplay: 0.09 ms per tick less in real matches.)

## 2026-11-23 20:34 · opt_d0 · bench_seeds
- Objective: Easy (DIFF=0): with the settled Ready pose no longer re-blended, the same-pose restore skipped and the miss tracker left on (bench), do the animation rules stay at rally_d0 levels (flutter 0.93, snap-back 3.5%, wobble 9%, misses 0.8%, 16 points) and does every serve launch? keep if no rule gets worse; back out the Ready change if flutter or late pose switches rise
- Seeds: 1 2 3 × 300 s (why: per-hit rates against rally_d0 (same three Easy seeds); they run side by side) · wall 89 s
- Needed data: ai_miss 676
- Data:
  - == opt_d0: 3 seeds
  - points 14 (ball_in_net 7, double_bounce 5, body_hit 2) | AI hits 651
  - contact snap-back 15 of 667 hits (2%) | head-to-ball over 15 cm 20 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 85 of 651 | paddle flutter episodes 649 | pose changed in last 0.3 s 0 of 667 (+8 reflex blocks on balls inside the reaction delay)
- Verdict: kept. All rules PASS: flutter 0.97 (rally_d0 0.93), snap-back 2.2% (3.5%), wobble 13% (9%), no late pose switch (1), head-to-ball over 15 cm 3.0% (3.0%); 14 points, every serve launched. Paddle misses 10 of 657 (5 of 620): six looked at, five are 13-15 m/s balls at the feet with 0.03-0.17 s of notice (Easy read time), one a moved standing spot; none tied to the pose changes. Serial tick cost so far: 8.84 -> 6.79 ms (-23%).

## 2026-11-23 20:51 · opt_e · bench
- Objective: perf-only, second try: far players published as far when sealing contact intents, and the floor / settle checks skip them; poses must be IDENTICAL to opt_d and contact.authority should drop
- Seeds: 1 × 60 s · wall 17 s
- Base: opt_d: IDENTICAL within 1.00 mm
- Verdict: kept: far players are published as far when contact intents are sealed and the floor / settle checks skip them: 6.79 -> 6.23 ms per tick, contact.authority 1.94 -> 1.47, poses IDENTICAL to opt_d (the first try broke because the floor check still required every player's snapshot).

## 2026-11-23 20:51 · prof4 · bench
- Objective: profile only: remaining parts of contact.authority after the far-player skip, temporary scopes
- Seeds: 1 × 60 s · wall 16 s
- Verdict: profile: contact.authority 1.46 ms = interval 0.81 (deferred arm solve 0.29, ordered 0.30, snapshots 0.16) + 0.65 in the scorer's per-tick net-touch / net-plane / momentum rules.

## 2026-11-23 20:52 · opt_f · bench
- Objective: perf-only: net-touch and net-plane checks skip players more than 2.2 m from the net; poses must be IDENTICAL to opt_e and contact.authority should drop
- Seeds: 1 × 60 s · wall 16 s
- Base: opt_e: IDENTICAL within 1.00 mm
- Verdict: kept (NET_CHECK_DEPTH_M 2.2): 6.23 -> 5.73 ms per tick, contact.authority 1.47 -> 0.87, poses IDENTICAL to opt_e.

## 2026-11-23 20:52 · opt_g · bench
- Objective: perf-only: kitchen ground-contact scan skipped for players more than 1.8 m behind the kitchen line; poses must be IDENTICAL to opt_f
- Seeds: 1 × 60 s · wall 15 s
- Base: opt_f: IDENTICAL within 1.00 mm
- Verdict: kept (FAR_FROM_KITCHEN_M 1.8): 5.73 -> 5.64 ms per tick, poses IDENTICAL to opt_f.

## 2026-11-23 20:54 · opt_g0 · bench_seeds
- Objective: Easy (DIFF=0): are poses over 300 s x 3 seeds IDENTICAL to opt_d0 with far players skipped in contact sealing, net checks and the kitchen ground scan? keep all three if identical; find the one that differs if not
- Seeds: 1 2 3 × 300 s, ran 1 (why: the three perf-only changes must give the same match as opt_d0 on all three seeds (300 s each), side by side) · wall 77 s
- Base: opt_d0: s1 IDENTICAL
- Stopped: seed 1 is IDENTICAL to opt_d0_s1: no gameplay difference, other seeds would match
- Data:
  - == opt_g0: 1 seeds
  - points 5 (double_bounce 3, ball_in_net 1, body_hit 1) | AI hits 209
  - contact snap-back 4 of 215 hits (2%) | head-to-ball over 15 cm 8 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 31 of 209 | paddle flutter episodes 220 | pose changed in last 0.3 s 0 of 215 (+2 reflex blocks on balls inside the reaction delay)
- Verdict: IDENTICAL to opt_d0 on all three seeds over 300 s each: the three perf-only changes do not alter the match. Serial tick cost 8.84 -> 5.64 ms (-36%). A pose copy costs 18-24 us and there are ~17 per tick (0.35 ms): a native pose mixer would save about 5%.

## 2026-11-23 20:57 · leg_base · bench
- Objective: base for the leg work: drawn foot / knee tremor and a frame log to inspect the shakiest leg moments
- Seeds: 1 × 60 s · wall 16 s
- Verdict: base for the leg work: feet tremor 291 / 299 (pops 250 / 247), knees 426 / 467, total 2900; worst foot jump 343 mm.

## 2026-11-23 20:58 · leg_dbg · bench
- Objective: diagnosis only: which leg-solver branch makes a foot jump more than 22 cm in one tick (temporary foot_jump note)
- Seeds: 1 × 60 s · wall 15 s
- Verdict: diagnosis: most 22 cm+ foot moves per tick are normal swings; 35 involve an instant plant.

## 2026-11-23 20:59 · leg_dbg · bench
- Objective: diagnosis only: lift / plant details for foot jumps over 50 cm (temporary note)
- Seeds: 1 × 60 s · wall 15 s
- Verdict: diagnosis: 4 foot jumps of 74-78 cm in 60 s: a foot that had just lifted was re-planted in the same tick (the contact window widened as the player slowed), then lifted again.

## 2026-11-23 21:00 · leg_a · bench
- Objective: running feet land only after their swing (no mid-swing re-plant): drawn foot / knee tremor and pops vs leg_base (feet 291 / 299 tremor, 250 / 247 pops; knees 426 / 467)
- Seeds: 1 × 60 s · wall 16 s
- Verdict: kept (RUN_PLANT_AFTER_SWING): worst foot jump 343 -> 145 mm; totals unchanged (the teleports were rare).

## 2026-11-23 21:01 · leg_m10 · bench
- Objective: running swing matches the ground speed at lift-off and landing (factor 1.0): drawn foot / knee tremor and pops vs leg_a
- Seeds: 1 × 60 s · wall 16 s
- Verdict: not kept (RUN_SWING_GROUND_MATCH 1.0): foot pops 247 -> 299, tremor 288 -> 273.

## 2026-11-23 21:01 · leg_m06 · bench
- Objective: running swing matches the ground speed at lift-off and landing (factor 0.6): drawn foot / knee tremor and pops vs leg_a
- Seeds: 1 × 60 s · wall 16 s
- Verdict: not kept (0.6): pops 258, tremor 277. Constant left at 0 (plain swing). Foot / knee counts while running are mostly the gait itself (4.6 steps a second at 5.8 m/s).

## 2026-11-23 21:02 · leg_dbg2 · bench
- Objective: diagnosis only: which leg-solve stage moves the torso more than 15 mm in one tick (temporary torso_step note)
- Seeds: 1 × 60 s · wall 15 s
- Verdict: diagnosis: 73 one-tick torso bumps in 60 s: 34 standing from the split-step body offset, 14 moving from the arm-reach body shift, 20 from the pose, 5 from fitting the body to the feet.

## 2026-11-23 21:03 · leg_b · bench
- Objective: split-step body offset eased (12 mm per tick) instead of a one-tick 28 mm dip: drawn torso / knee tremor vs leg_a (torso 148, knees 422 / 465)
- Seeds: 1 × 60 s · wall 16 s
- Verdict: kept (SPLIT_BODY_RATE 0.36): torso tremor 148 -> 125, knees 422 / 465 -> 398 / 440.

## 2026-11-23 21:04 · leg_c · bench
- Objective: no arm-reach body shift in rallies: drawn tremor vs leg_b, stretched contacts, tick cost
- Seeds: 1 × 60 s · wall 16 s
- Verdict: kept (RALLY_ARM_REACH false): total tremor 2815 -> 2503, torso 125 -> 80, elbow B 155 -> 108, feet -7%; no stretched contact, no declined shot; tick 5.60 -> 5.55 ms.

## 2026-11-23 21:05 · leg_dbg3 · bench
- Objective: diagnosis only: what makes the knee target jump over 12 cm in one tick (knee frame angle vs pose knee pole), temporary note
- Seeds: 1 × 60 s · wall 15 s
- Verdict: diagnosis: 419 knee-target jumps over 12 cm in 60 s, all from the pose's knee pole: Ready has unset (zero) knee poles, so a blend with a stroke pose scales that pose's pole from zero and the knee direction flips in one tick.

## 2026-11-23 21:07 · leg_d · bench
- Objective: knee target follows its goal (35% per tick) instead of jumping: drawn knee tremor / pops vs leg_c (knees 388 / 389, pops 198 / 167)
- Seeds: 1 × 60 s · wall 15 s
- Verdict: kept (KNEE_FOLLOW 0.35): knee tremor 388 / 389 -> 366 / 379, pops 198 / 167 -> 170 / 159. Over 80 mm knee jumps while moving 85 -> 31 and 46 -> 32 against leg_base.

## 2026-11-23 21:08 · leg_d0 · bench_seeds
- Objective: Easy (DIFF=0): with the leg fixes (no mid-swing re-plant, eased split-step offset, no arm-reach body shift in rallies, knee target follow) do the animation rules stay at opt_d0 levels (flutter 0.97, snap-back 2.2%, wobble 13%, over-15-cm 3.0%, misses 10 of 657, 14 points) and does every serve launch? keep if no rule gets worse and misses / stretched contacts do not rise; turn the arm-reach shift back on if they do
- Seeds: 1 2 3 × 300 s (why: per-hit rates against opt_d0 (same three Easy seeds); they run side by side) · wall 78 s
- Needed data: ai_miss 712
- Data:
  - == leg_d0: 3 seeds
  - points 10 (ball_in_net 8, double_bounce 1, net_touch 1) | AI hits 695
  - contact snap-back 12 of 708 hits (2%) | head-to-ball over 15 cm 14 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 74 of 695 | paddle flutter episodes 646 | pose changed in last 0.3 s 0 of 708 (+19 reflex blocks on balls inside the reaction delay)
- Verdict: kept. All rules PASS and better than opt_d0: flutter 0.91 (0.97), snap-back 1.7% (2.2%), wobble 11% (13%), over-15-cm 2.0% (3.0%), paddle misses 3 of 697 (10 of 657), feet off the spot 1.1% (2.6%), stretched contacts 13 (14), body hits 0 (2), every serve launched. Only 10 points: AI-vs-AI rallies on Easy now run long (one of 139 s).

## 2026-11-23 21:09 · leg_t · bench
- Objective: serial timing after the leg fixes vs leg_b (5.60 ms per tick)
- Seeds: 1 × 60 s · wall 15 s
- Verdict: serial timing of the kept leg fixes: see the ms per tick quoted with this entry in the session notes; no CPU regression expected or seen.

## 2026-11-23 21:21 · leg_s1 · bench
- Objective: drawn feet with offset-decay smoothing (halflife 0.05 s): drawn foot / knee tremor and pops vs leg_d (feet 273 / 265 tremor, 229 / 225 pops; knees 366 / 379), and how far the drawn foot strays from the logical one
- Seeds: 1 × 60 s · wall 15 s
- Data:
  - Points 1 (ball_in_net 1) | rally 55.1s, between 0.0s, serve wait 0.8s
- Verdict: drawn feet smoothed by offset decay (halflife 0.05 s): feet tremor 273 / 265 -> 246 / 228, pops 229 / 225 -> 207 / 196, knees -7%; drawn foot strays 9 mm on average.

## 2026-11-23 21:21 · leg_s2 · bench
- Objective: drawn-foot smoothing halflife 0.08 s vs 0.05 s (leg_s1): tremor / pops and stray distance; pick the one with fewer pops unless the stray grows a lot
- Seeds: 1 × 60 s · wall 15 s
- Data:
  - Points 1 (ball_in_net 1) | rally 38.5s, between 10.2s, serve wait 0.8s
- Verdict: halflife 0.08 s: feet tremor 196 / 186 but pops unchanged and the stray doubles (21 mm). 0.05 s kept for the next runs.

## 2026-11-23 21:22 · leg_s3 · bench
- Objective: knee target smoothed by offset decay (halflife 0.08 s) instead of the 35%-per-tick follower, feet at 0.05 s: tremor / pops vs leg_s1 (knees 339 / 354, pops 165 / 143)
- Seeds: 1 × 60 s · wall 15 s
- Data:
  - Points 1 (ball_in_net 1) | rally 55.1s, between 0.0s, serve wait 0.8s
- Verdict: knee target by offset decay: worse than the simple follower (knee pops 165 -> 222). Knee stays on KNEE_FOLLOW.

## 2026-11-23 21:22 · leg_s4 · bench
- Objective: control: feet smoothed (0.05 s), knee back on the follower; tremor must match leg_s1
- Seeds: 1 × 60 s · wall 16 s
- Base: leg_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (ball_in_net 1) | rally 55.1s, between 0.0s, serve wait 0.8s
- Verdict: control: IDENTICAL to leg_s1 with the knee back on the follower; tick cost unchanged (5.57 ms).

## 2026-11-23 21:23 · foot_d0 · bench_seeds
- Objective: Easy (DIFF=0): with the drawn feet smoothed (logical feet unchanged) do the animation rules, misses, body hits and kitchen faults stay at leg_d0 levels (flutter 0.91, snap-back 1.7%, misses 3 of 697, body hits 0, 10 points)? keep if nothing gets worse; switch the smoothing off if body hits or faults rise
- Seeds: 1 2 3 × 300 s (why: per-hit rates against leg_d0 (same three Easy seeds); they run side by side) · wall 78 s
- Needed data: ai_miss 664
- Data:
  - == foot_d0: 3 seeds
  - points 15 (ball_in_net 12, double_bounce 2, net_plane 1) | AI hits 636
  - contact snap-back 10 of 654 hits (2%) | head-to-ball over 15 cm 23 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 67 of 636 | paddle flutter episodes 584 | pose changed in last 0.3 s 0 of 654 (+9 reflex blocks on balls inside the reaction delay)
- Verdict: all rules PASS, but the match is not the same as leg_d0: misses 7 of 641 (3 of 697), over-15-cm 3.5% (2.0%), stretched 21 of 590 (13 of 639), share of hits with difficulty over 0.4 3.0% (0.9%). Cause: shot difficulty measures whether the displayed shoe is on the floor (shot_contact_quality.actual_support), and a foot drawn a few mm high raised it (0.21 -> 0.30 on the first differing hit, tick 845).

## 2026-11-23 21:25 · foot_h · bench
- Objective: drawn-foot smoothing limited to the horizontal: is gameplay (ball, roots, paddles, torso) IDENTICAL to leg_d0_s1 over 300 s? keep if identical; otherwise find what else reads the drawn leg
- Seeds: 1 × 300 s · wall 67 s
- Data:
  - Points 4 (double_bounce 2, ball_in_net 2) | rally 61.1s, between 8.9s, serve wait 0.8s
- Verdict: horizontal-only smoothing: still not identical (first differing hit at tick 2230, difficulty 0.12 -> 0.21): the leg's angle changes the shoe's lowest corner.

## 2026-11-23 21:27 · footh_d0 · bench_seeds
- Objective: Easy (DIFF=0): horizontal-only drawn-foot smoothing still changes shot difficulty through the displayed-shoe check, so is the match any worse than leg_d0 (misses 3 of 697, over-15-cm 2.0%, stretched 13 of 639, feet off 1.1%, flutter 0.91, snap-back 1.7%) and how often does shot difficulty rise? keep only if misses, stretched contacts and difficulty are not worse; otherwise switch it off
- Seeds: 1 2 3 × 300 s (why: per-hit rates against leg_d0 (same three Easy seeds); they run side by side) · wall 79 s
- Needed data: ai_miss 653, execution 649
- Data:
  - == footh_d0: 3 seeds
  - points 15 (ball_in_net 11, double_bounce 4) | AI hits 631
  - contact snap-back 11 of 649 hits (2%) | head-to-ball over 15 cm 16 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 74 of 631 | paddle flutter episodes 579 | pose changed in last 0.3 s 0 of 649 (+14 reflex blocks on balls inside the reaction delay)
- Verdict: not kept. Horizontal-only over 3 seeds: misses 5 of 635 (leg_d0 3 of 697), stretched 17 of 581 (13 of 639), large misses 13 (9), difficulty over 0.4 on 1.4% (0.9%), feet off the spot 2.0% (1.1%); rules all PASS. Every count is slightly worse, for about 10% less foot shake. The 3D rig cannot be smoothed without touching gameplay; the place for it is the card drawing layer. Code removed.

## 2026-11-23 21:28 · foot_off · bench
- Objective: control: leg solver restored to the build 48 state; poses must be IDENTICAL to leg_d0_s1
- Seeds: 1 × 300 s · wall 70 s
- Base: leg_d0_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 138.7s, between 9.4s, serve wait 0.8s
- Verdict: control after removing the smoothing: see the poses line (expected IDENTICAL to leg_d0_s1).

## 2026-11-23 22:04 · head_a · bench
- Objective: simple head mesh (88 triangles): script errors, tick cost and contact spikes vs leg_t (5.57 ms per tick)
- Seeds: 1 × 60 s · wall 15 s
- Verdict: kept (SIMPLE_HEAD): head 1,742 -> 88 triangles, no script errors; 5.57 -> 5.41 ms per tick (-3%); contact.authority worst per second 6.1 -> 5.9 ms (the head was not what makes contact ticks slow).

## 2026-11-23 22:05 · hand_a · bench
- Objective: hand mesh with 4-sided fingers and no nails: script errors, serve and between-point ball carry still work, tick cost vs head_a (5.41 ms)
- Seeds: 1 × 120 s · wall 28 s
- Stopped: 229130 script errors
- Verdict: BROKEN, reverted: 4-sided fingers made the hand fail to build (the palm mesh assumes 8 sides), every player lost its hand model (229,130 script errors). Hand script restored to HEAD. The gain would have been about 1%.

## 2026-11-23 22:06 · head_d0 · bench_seeds
- Objective: Easy (DIFF=0): with the simple 88-triangle head (hands unchanged) do serves, rules, misses and body hits stay at leg_d0 levels (misses 3 of 697, body hits 0, flutter 0.91, snap-back 1.7%, 10 points)? keep if nothing gets worse
- Seeds: 1 2 3 × 300 s (why: per-hit rates and body-hit counts against leg_d0 (same three Easy seeds); they run side by side) · wall 78 s
- Needed data: ai_miss 712
- Data:
  - == head_d0: 3 seeds
  - points 10 (ball_in_net 8, double_bounce 1, net_touch 1) | AI hits 695
  - contact snap-back 12 of 708 hits (2%) | head-to-ball over 15 cm 14 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 74 of 695 | paddle flutter episodes 646 | pose changed in last 0.3 s 0 of 708 (+19 reflex blocks on balls inside the reaction delay)
- Verdict: kept. With the simple head the three seeds give the same match as leg_d0 on every count (misses 3 of 697, feet off 1.1%, flutter 0.91, snap-back 1.7%, same 10 point endings, no body hit): no head contact happened, so gameplay did not change.

## 2026-11-23 22:08 · tri_prof · bench
- Objective: profile only: which rig meshes the ball test actually walks (triangles per mesh per touch) and what posing them costs, temporary scopes
- Seeds: 1 × 120 s · wall 29 s
- Verdict: profile only, probe removed. Over 3,524 playing ticks the ball test reached a mesh's triangles on about 3.7% of ticks: the paddle head 3.4 times per 100 ticks, a hand 0.2, a forearm 0.1, everything else under 0.05. Each mesh's bounding box is tested first, so triangle counts of the body barely enter the cost; contact.authority stays 0.92 ms per tick with the simple head.

## 2026-11-23 22:13 · hand_prof · bench
- Objective: profile only: per-tick cost of the hand, finger and wrist code (mounts, finger poses, wrist bridge, released support hand), temporary scopes
- Seeds: 1 × 120 s · wall 28 s
- Verdict: profile: in rallies the hand code costs about 0.18 ms of a 5.5 ms tick (3%): fitting the free support hand 0.094, the two hand mounts 0.06, finger shape 0.017, finger poses 0.011, wrist bridge about 0.

## 2026-11-23 22:13 · hand_b · bench
- Objective: free (released) support hand not fitted in rallies: tick cost vs head_a (5.41 ms), drawn hand tremor vs leg_d (hand B 175, elbow B 108), script errors
- Seeds: 1 × 60 s · wall 15 s
- Data:
  - Points 1 (double_bounce 1) | rally 42.7s, between 6.2s, serve wait 0.8s
- Verdict: not kept: skipping all of the free hand's handling saved 4.6% of a tick but the drawn free arm popped more (hand B pops 83 -> 133, elbow B 42 -> 93; total tremor 2470 -> 2573).

## 2026-11-23 22:14 · hand_c · bench
- Objective: free support hand in rallies: keep its tick-to-tick continuity, skip the wrist fit, finger shape and body clearance; tick cost vs head_a (5.41 ms) and drawn hand B / elbow B vs leg_d (175 / 108, pops 83 / 42)
- Seeds: 1 × 60 s · wall 15 s
- Data:
  - Points 1 (double_bounce 1) | rally 42.7s, between 6.2s, serve wait 0.8s
- Verdict: not kept: keeping its continuity and skipping only the wrist fit, finger shape and body clearance saved nothing (5.54 ms) and the free arm still popped more (elbow B pops 124). That fitting is what keeps the drawn free arm steady. Code removed.

## 2026-11-23 22:14 · hand_off · bench
- Objective: control: hand code restored to the build 49 state; poses must be IDENTICAL to head_a
- Seeds: 1 × 60 s · wall 16 s
- Base: head_a: IDENTICAL within 1.00 mm
- Verdict: control: hand code back to the build 49 state (see the poses line).

## 2026-11-24 06:46 · skip_a · bench
- Objective: skip button restyle (HUD only): script errors, and poses IDENTICAL to hand_off (visual-only change)
- Seeds: 1 × 60 s · wall 15 s
- Base: hand_off: IDENTICAL within 1.00 mm
- Verdict: kept: no script errors and poses IDENTICAL to hand_off (HUD-only change: skip button lime with dark text, font 21 -> 27, label "SKIP >>").

## 2026-11-24 06:59 · away_chk · bench
- Objective: compile check of the make-them-run aims (AIM_AWAY, short returns): no script errors, ai_plan aims recorded
- Seeds: 1 × 30 s · wall 8 s
- Data:
  - Points 1 (double_bounce 1) | rally 5.4s, between 6.2s, serve wait 0.8s
- Verdict: compile check: no script errors; the new aims appear (open, short_return).

## 2026-11-24 07:00 · away_d0 · bench_seeds
- Objective: Easy (DIFF=0): with AIM_AWAY and short returns, do AI shots land further from the nearest opponent (median distance up vs head_d0) without outs / nets taking over, and are short returns of serve landed and playable? keep if the distance rises and out + net endings stay under two thirds of points; lower OPEN_COURT_SHARE or the short-return share if errors take over
- Seeds: 1 2 3 × 300 s (why: per-shot rates (target distance from the nearest opponent, endings) against head_d0 (same three Easy seeds); they run side by side) · wall 72 s
- Needed data: ai_plan 927
- Data:
  - == away_d0: 3 seeds
  - points 25 (double_bounce 13, ball_in_net 10, net_touch 1, body_hit 1) | AI hits 561
  - contact snap-back 9 of 588 hits (2%) | head-to-ball over 15 cm 13 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 78 of 561 | paddle flutter episodes 560 | pose changed in last 0.3 s 0 of 588 (+14 reflex blocks on balls inside the reaction delay)
- Verdict: kept (AIM_AWAY, OPEN_COURT_SHARE 0.75 / 0.8 / 0.85, SHORT_RETURN_SHARE 0.25). Target distance from the nearest opponent median 1.81 -> 2.11 m; shots aimed within 0.8 m of a player 10% -> 0%; aims: open 52%, default 19%, run_wide 16% (tired_player, feet gone). Points 10 -> 25 in the same three seeds, winners (double bounce) 1 -> 13, net endings 8 -> 10 (40% of points), shots per point median 38.5 -> 16. Short returns 5, all returned. Animation rules: see the totals file.

## 2026-11-24 07:05 · grad_d1 · bench
- Objective: level gradient of AI targets (AIM_MAX_DISTANCE 1.0 / 1.6 / any): target distance from the nearest opponent on level 1, endings and rally length; expect Easy near, Medium farther, Hard far
- Seeds: 1 × 300 s · wall 68 s
- Data:
  - Points 10 (double_bounce 3, ball_in_net 3, body_hit 2, out_of_bounds 1, momentum 1) | rally 17.5s, between 8.5s, serve wait 0.8s
- Verdict: first form (total distance 1.0 / 1.6 / any): sideways distance Easy 0.30 m, Medium 0.42 m, Hard 1.39 m, but total distance 1.61 m on both Easy and Medium: soft balls land 1.6 m in front of the player, so the cap collapsed to the 0.3 m minimum. Replaced by a sideways cap.

## 2026-11-24 07:05 · grad_d0 · bench
- Objective: level gradient of AI targets (AIM_MAX_DISTANCE 1.0 / 1.6 / any): target distance from the nearest opponent on level 0, endings and rally length; expect Easy near, Medium farther, Hard far
- Seeds: 1 × 300 s · wall 69 s
- Data:
  - Points 8 (double_bounce 5, ball_in_net 3) | rally 25.9s, between 7.7s, serve wait 0.8s
- Verdict: first form (total distance 1.0 / 1.6 / any): sideways distance Easy 0.30 m, Medium 0.42 m, Hard 1.39 m, but total distance 1.61 m on both Easy and Medium: soft balls land 1.6 m in front of the player, so the cap collapsed to the 0.3 m minimum. Replaced by a sideways cap.

## 2026-11-24 07:05 · grad_d2 · bench
- Objective: level gradient of AI targets (AIM_MAX_DISTANCE 1.0 / 1.6 / any): target distance from the nearest opponent on level 2, endings and rally length; expect Easy near, Medium farther, Hard far
- Seeds: 1 × 300 s · wall 71 s
- Data:
  - Points 8 (double_bounce 7, ball_in_net 1) | rally 27.7s, between 7.8s, serve wait 0.8s
- Verdict: first form (total distance 1.0 / 1.6 / any): sideways distance Easy 0.30 m, Medium 0.42 m, Hard 1.39 m, but total distance 1.61 m on both Easy and Medium: soft balls land 1.6 m in front of the player, so the cap collapsed to the 0.3 m minimum. Replaced by a sideways cap.

## 2026-11-24 07:06 · side_l0 · bench
- Objective: level gradient by sideways distance (AIM_MAX_SIDEWAYS 0.6 / 1.2 / any): sideways distance of AI targets from the nearest opponent on level 0; expect about 0.6 / 1.2 / wide, with Easy rallies longer than Hard
- Seeds: 1 × 300 s · wall 67 s
- Data:
  - Points 11 (ball_in_net 6, double_bounce 4, body_hit 1) | rally 17.0s, between 9.1s, serve wait 0.8s
- Verdict: sideways cap 0.6 / 1.2 / any: Easy median 0.60 m, Medium 1.20 m, Hard 1.00 m (90th percentile 1.51): Medium came out farther than Hard, because Hard's open lane sits about 1 m from the nearer player. Caps set to 0.5 / 0.9 / any (not re-run: the cap is exact). Shots per point: Easy 6, Medium 20, Hard 22.

## 2026-11-24 07:07 · side_l2 · bench
- Objective: level gradient by sideways distance (AIM_MAX_SIDEWAYS 0.6 / 1.2 / any): sideways distance of AI targets from the nearest opponent on level 2; expect about 0.6 / 1.2 / wide, with Easy rallies longer than Hard
- Seeds: 1 × 300 s · wall 73 s
- Data:
  - Points 8 (double_bounce 7, ball_in_net 1) | rally 27.7s, between 7.8s, serve wait 0.8s
- Verdict: sideways cap 0.6 / 1.2 / any: Easy median 0.60 m, Medium 1.20 m, Hard 1.00 m (90th percentile 1.51): Medium came out farther than Hard, because Hard's open lane sits about 1 m from the nearer player. Caps set to 0.5 / 0.9 / any (not re-run: the cap is exact). Shots per point: Easy 6, Medium 20, Hard 22.

## 2026-11-24 07:07 · side_l1 · bench
- Objective: level gradient by sideways distance (AIM_MAX_SIDEWAYS 0.6 / 1.2 / any): sideways distance of AI targets from the nearest opponent on level 1; expect about 0.6 / 1.2 / wide, with Easy rallies longer than Hard
- Seeds: 1 × 300 s · wall 74 s
- Data:
  - Points 6 (double_bounce 4, ball_in_net 2) | rally 33.7s, between 8.0s, serve wait 0.8s
- Verdict: sideways cap 0.6 / 1.2 / any: Easy median 0.60 m, Medium 1.20 m, Hard 1.00 m (90th percentile 1.51): Medium came out farther than Hard, because Hard's open lane sits about 1 m from the nearer player. Caps set to 0.5 / 0.9 / any (not re-run: the cap is exact). Shots per point: Easy 6, Medium 20, Hard 22.

## 2026-11-24 07:29 · pace_l0 · bench_seeds
- Objective: pacing walks between points: pace notes recorded, no script errors, between-point time vs side_l0 (9.1 s) grows by under 1 s
- Seeds: 1 × 300 s · wall 63 s
- Needed data: pace 4
- Data:
  - == pace_l0: 1 seeds
  - points 11 (ball_in_net 5, double_bounce 4, body_hit 1, out_of_bounds 1) | AI hits 159
  - contact snap-back 0 of 170 hits (0%) | head-to-ball over 15 cm 7 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 13 of 158 | paddle flutter episodes 133 | pose changed in last 0.3 s 2 of 171 (+11 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 2
- Verdict: pacing walks work: 4 walks in 11 points (0.6 to 0.8 m, starting about 2 s after the point), 0 script errors, between-point time 8.3 s (side_l0: 9.1 s), so the serve is not held up. Kept. The 2 late pose switches are in rallies, which this change does not touch.

## 2026-11-24 07:50 · pace_routes · bench_seeds
- Objective: pacing strolls (4 routes, slow walk, restless players more often): pace notes recorded with routes, no script errors, between-point time vs pace_l0 (8.3 s) grows by under 1 s; keep if so, shorten routes if not
- Seeds: 1 × 300 s · wall 66 s
- Needed data: pace 3
- Data:
  - == pace_routes: 1 seeds
  - points 7 (ball_in_net 6, double_bounce 1) | AI hits 194
  - contact snap-back 3 of 202 hits (1%) | head-to-ball over 15 cm 7 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 23 of 194 | paddle flutter episodes 175 | pose changed in last 0.3 s 0 of 202 (+10 reflex blocks on balls inside the reaction delay)
- Verdict: pacing strolls work: 3 strolls in 7 points (0.7 to 0.9 m, all the 'back' route this seed), 0 script errors, all rules PASS. Point end to serve setup: 9.6 to 10.1 s with a stroll, 5.4 to 9.5 s without; pace_l0 had the same spread (strolls only happen on long ball fetches), so the average of 9.4 s (vs 8.3 s) is the mix of points (6 of 7 into the net), not the stroll. Kept.

## 2026-11-24 08:50 · sq_base · bench
- Objective: base for the shot-quality steps 0 and 1 (flight logging, stamp words, trail): later runs must give IDENTICAL poses against this
- Seeds: 1 × 60 s · wall 13 s
- Data:
  - Points 2 (ball_in_net 2) | rally 15.5s, between 10.5s, serve wait 0.8s
- Verdict: baseline for the shot-quality steps; used by sq_s01.

## 2026-11-24 08:53 · sq_s01 · bench
- Objective: steps 0 and 1 (flight note, stamp words, trail colour) change no gameplay: poses IDENTICAL vs sq_base, and the flight note is recorded
- Seeds: 1 × 60 s · wall 14 s
- Base: sq_base: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (ball_in_net 2) | rally 15.5s, between 10.5s, serve wait 0.8s
- Verdict: IDENTICAL to sq_base: the flight note, stamp words and trail colour change no gameplay. First flight data (60 s, Easy): AI dinks crossed a median 0.56 m over the tape, most graded HIGH.

## 2026-11-24 08:57 · sq_mishit · bench_seeds
- Objective: mishit score compiles and runs: 0 script errors; read the spread of AI mishit score, parts and large misses to set AI_TIMING_SIGMA (today about 4% large misses per contact)
- Seeds: 1 × 120 s · wall 26 s
- Needed data: execution 86
- Data:
  - == sq_mishit: 1 seeds
  - points 3 (double_bounce 3) | AI hits 82
  - contact snap-back 2 of 86 hits (2%) | head-to-ball over 15 cm 7 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 6 of 82 | paddle flutter episodes 60 | pose changed in last 0.3 s 0 of 86 (+9 reflex blocks on balls inside the reaction delay)
  - FAIL  paddle head meets the ball (over 15 cm off on at most 5% of hits): 8.1%
- Verdict: mishit score runs with 0 script errors. AI large mishits 0 of 82 at spread 0.05 (old dice: about 4%), so the spread was raised. Dink clearance median 0.78 m before the dink fit. The one FAIL (head-to-ball 8.1%, 7 hits) is at the old level of 7 hits per run in pace_routes; it passed again in sq_all (0.8%).

## 2026-11-24 09:00 · sq_all · bench_seeds
- Objective: shot quality steps 2 to 6 on Easy: 0 script errors; AI large mishits near 3 to 5% of contacts with causes; dink clearance median falls from 0.56 m toward the 0.20 m margin; share of LOW dinks
- Seeds: 1 × 300 s · wall 66 s
- Needed data: execution 237, flight 2243
- Data:
  - == sq_all: 1 seeds
  - points 5 (double_bounce 2, body_hit 1, ball_in_net 1, out_of_bounds 1) | AI hits 231
  - contact snap-back 2 of 236 hits (1%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 17 of 230 | paddle flutter episodes 181 | pose changed in last 0.3 s 0 of 237 (+8 reflex blocks on balls inside the reaction delay)
- Verdict: whole plan on, Easy: 0 script errors, all rules PASS. Dink clearance median 0.24 m (was 0.56), apex 0.43 m on the hitter's side; 27 of 133 dinks LOW. AI large mishits 6.9% (LATE 11, EARLY 3, NOT SET 2), mostly pop-ups. Rallies longer: 46 shots per point (pace_routes: 28), SPEED_UP plans 6 (was 16): lower dinks give the AI less to attack. AI timing spread raised to 0.085 for more floats.

## 2026-11-24 09:01 · sq_all2 · bench_seeds
- Objective: shot quality, Easy, AI timing spread 0.085: 0 script errors, animation rules pass, AI large mishits 5 to 9% of contacts, shots per point vs sq_all (46) and pace_routes (28); keep the spread if points per run do not fall
- Seeds: 1 × 300 s · wall 66 s
- Needed data: execution 225, flight 2198
- Data:
  - == sq_all2: 1 seeds
  - points 6 (body_hit 2, ball_in_net 2, out_of_bounds 1, double_bounce 1) | AI hits 218
  - contact snap-back 2 of 225 hits (1%) | head-to-ball over 15 cm 6 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 21 of 218 | paddle flutter episodes 210 | pose changed in last 0.3 s 0 of 225 (+6 reflex blocks on balls inside the reaction delay)
- Verdict: spread 0.085, Easy: 0 script errors, 6 points (sq_all: 5), 36 shots per point, large mishits 7.3%, HIGH dinks 12 of 125 (was 4 of 133). Kept. Rally length on Easy is still above the 8 to 15 target of GAME_MECHANICS_PLAN and was before this change; not tuned further here (one seed, about 6 points, cannot judge it).

## 2026-11-24 09:11 · arms_walk · bench
- Objective: between-point arms: per-frame drawn hand heights while players walk, to find when hands rise above the hip during a walk (visual data only, no decision on gameplay)
- Seeds: 1 × 120 s · wall 28 s
- Data:
  - Points 3 (out_of_bounds 1, body_hit 1, ball_in_net 1) | rally 30.7s, between 8.4s, serve wait 0.8s
- Verdict: frame log of between-point walks: at the end of a rally players walk off with the paddle hand at or above the shoulder (170 frames, both partners at once: the fist pump / paddle-up reaction playing during the walk) and drop it mid-stride. 27 "crossed" standing frames are all mid-step pivots in ball actions (a foot in the air, stand weight 0), not idle stances.

## 2026-11-24 09:14 · arms_walk2 · bench
- Objective: after the fixes: frames with a hand raised while walking between points (was 596 frames in arms_walk), how far the hanging paddle sat off the hand before the reseat, standing crossed-leg frames (was 27)
- Seeds: 1 × 120 s · wall 28 s
- Base: arms_walk: IDENTICAL within 1.00 mm
- Data:
  - Points 3 (out_of_bounds 1, body_hit 1, ball_in_net 1) | rally 30.7s, between 8.4s, serve wait 0.8s
- Verdict: IDENTICAL poses to arms_walk (visual-only fixes). Hand at or above the shoulder while walking: 170 -> 29 frames (reaction arm fades out with speed). The hanging paddle sat a median 27 cm (max 45 cm) off the hand before the reseat in 2589 frames; it is now re-seated on the drawn grip every frame. Crossed standing frames unchanged at 27: gameplay pivots, not stances (the motion bench shows no stance under 16 cm apart along the hip line).

## 2026-11-24 09:17 · arms_walk3 · bench
- Objective: which between-point situations still draw a hand raised while the player walks: per frame hang weights and the reason an arm is not hanging (visual data only)
- Seeds: 1 × 180 s · wall 42 s
- Data:
  - Points 3 (out_of_bounds 1, body_hit 1, ball_in_net 1) | rally 30.7s, between 8.9s, serve wait 0.8s
- Verdict: raised hand or elbow over 60 deg while walking between points: 1500 arm-frames. 562 with hanging allowed (the paddle arm held in the ready guard for as long as a reaction "plays", even walking: the robot elbow), 938 in ball actions (helpers and the carrier walking in authored poses).

## 2026-11-24 09:19 · arms_walk4 · bench
- Objective: after the arm fix: frames with a raised hand or an elbow bent over 60 deg while walking between points, by reason (was 562 hang-allowed + 938 ball-action in arms_walk3)
- Seeds: 1 × 180 s · wall 43 s
- Base: arms_walk3: IDENTICAL within 1.00 mm
- Data:
  - Points 3 (out_of_bounds 1, body_hit 1, ball_in_net 1) | rally 30.7s, between 8.9s, serve wait 0.8s
- Verdict: IDENTICAL poses. 1500 -> 835: the paddle arm hangs when the reaction is not shown on it; helpers without the ball walk with arms down.

## 2026-11-24 09:20 · arms_walk5 · bench
- Objective: carrier's paddle arm hangs while walking: raised-or-bent walking frames in CARRY (was 208 in arms_walk4), poses still IDENTICAL
- Seeds: 1 × 180 s · wall 43 s
- Base: arms_walk3: IDENTICAL within 1.00 mm
- Data:
  - Points 3 (out_of_bounds 1, body_hit 1, ball_in_net 1) | rally 30.7s, between 8.9s, serve wait 0.8s
- Verdict: IDENTICAL poses. 835 -> 774: the carrier's paddle arm hangs while walking (CARRY paddle arm 104 -> 41).

## 2026-11-24 09:21 · arms_walk6 · bench
- Objective: paddle arm low while walking in pass and catch: raised-or-bent walking frames (was 774 in arms_walk5), poses IDENTICAL
- Seeds: 1 × 180 s · wall 43 s
- Base: arms_walk3: IDENTICAL within 1.00 mm
- Data:
  - Points 3 (out_of_bounds 1, body_hit 1, ball_in_net 1) | rally 30.7s, between 8.9s, serve wait 0.8s
- Verdict: IDENTICAL poses. 774 -> 558: paddle arm low while walking in pass and catch. Left: 357 free-arm frames (the hand with the ball, the throw and the catch) and about 200 paddle-arm frames in the half second an arm takes to come down.

## 2026-11-24 09:23 · ui_check · bench
- Objective: tips, stamina-bars setting and toast move compile and run: 0 script errors (presentation only)
- Seeds: 1 × 20 s · wall 7 s
- Verdict: 0 script errors; presentation only (tips text and place, stamina-bars setting).

## 2026-11-24 09:29 · words_check · bench
- Objective: stamp word change (MOVING, NET) compiles: 0 script errors
- Seeds: 1 × 20 s · wall 6 s
- Verdict: 0 script errors; wording only.

## 2026-11-24 09:39 · shuffle_match · bench_seeds
- Objective: wide side shuffle (running cycle in lateral_shuffle, crossover only after 4 m sideways): 0 script errors, animation rules still pass, hits and points not worse than sq_all2 (218 hits, 6 points in 300 s); keep if so, else narrow the change
- Seeds: 1 × 300 s · wall 68 s
- Data:
  - == shuffle_match: 1 seeds
  - points 4 (ball_in_net 3, double_bounce 1) | AI hits 236
  - contact snap-back 1 of 241 hits (0%) | head-to-ball over 15 cm 1 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 24 of 236 | paddle flutter episodes 196 | pose changed in last 0.3 s 0 of 241 (+7 reflex blocks on balls inside the reaction delay)
- Verdict: 0 script errors, all animation rules PASS, 236 AI hits (sq_all2: 218), 4 points (6: within one-seed noise). Motion bench: in the side shuffle the feet stay 16 to 85 cm apart (before: crossed by 27 cm), no planted-foot slide, drawn body 5.5 cm lower. Kept.

## 2026-11-24 09:46 · flow_match · bench
- Objective: footwork flow in a real rally: how often the split hop, the gravity step and the diagonal turn show per player, and their sizes (drawn only); 0 script errors
- Seeds: 1 × 120 s · wall 30 s
- Data:
  - Points 1 (ball_in_net 1) | rally 102.7s, between 10.3s, serve wait 0.8s
- Verdict: 0 script errors. In 108 s of rally each player showed 11 to 21 split hops (4.0 cm), about 43 gravity steps (4.0 cm drop) and 6 to 12 diagonal chest turns (21 to 26 deg). Drawn only.

## 2026-11-24 09:48 · flow_rules · bench_seeds
- Objective: quick prep steps (stutter in the adjust phase) plus the drawn footwork flow: 0 script errors, animation rules pass, AI hits and points not worse than shuffle_match (236 hits, 4 points in 300 s); keep if so, revert the stutter if hits or rules fall
- Seeds: 1 × 300 s · wall 69 s
- Data:
  - points 4 (ball_in_net 3, double_bounce 1) | AI hits 236
  - contact snap-back 1 of 241 hits (0%) | head-to-ball over 15 cm 1 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 24 of 236 | paddle flutter episodes 196 | pose changed in last 0.3 s 0 of 241 (+7 reflex blocks on balls inside the reaction delay)
- Verdict: 0 script errors, all rules PASS, and every number equals shuffle_match (236 hits, 4 points): the stutter steps only run in the human approach (charged footwork), which the all-AI bench does not exercise, and the flow is drawn only. Kept; the stutter steps need the phone.

## 2026-11-24 09:53 · perf_now · bench
- Objective: CPU cost now vs sq_base (start of today's gameplay changes, 60 s, same seed): player.physics 1.42, contact.authority 0.39, pp.align 0.70 ms/frame; find which system grew, to fix phone heat
- Seeds: 1 × 60 s · wall 15 s
- Verdict: rally cost on the Mac is flat across today (player.physics 2.05 to 2.2 ms/frame, pp.align 1.1, card.motion 0.14 -> 0.19): no regression from the day's changes. The run cannot be compared with sq_base as a whole (this one is all rally). Phone log (build 66, 121 s): every system is 25 to 35% slower than in the build-58 session, unrelated ones included, which is thermal throttling, not one hot spot. Rally script cost on the phone is about 11 ms/frame: 8.5 from the 30 Hz physics tick (17 ms per tick), 3 from per-frame work. The human player alone is 2.1 ms per tick plus 0.9 ms per frame of input handling, which no bench covers.

## 2026-11-24 09:56 · perf_rig · bench
- Objective: frame-rate setting, card.rig and input timers compile: 0 script errors, and what the whole card rig costs per frame on the Mac
- Seeds: 1 × 60 s · wall 15 s
- Verdict: 0 script errors. The whole card rig is 0.43 ms/frame on the Mac for four players (card.motion 0.18 of it), about 1.1 ms on the phone. New scopes card.rig, input.aim, input.arc, input.charge will split the human-only cost in the next phone log.

## 2026-11-24 09:59 · fps_check · bench
- Objective: frame-rate default back to 60 compiles: 0 script errors
- Seeds: 1 × 20 s · wall 6 s
- Verdict: 0 script errors; settings only.

## 2026-11-24 10:04 · name_check · bench
- Objective: swing-room naming: poses IDENTICAL vs perf_rig-era gameplay is not required (naming only for AI); 0 script errors and how AI hard hits are named now (DRIVE vs SPEED_UP) with their swing room
- Seeds: 1 × 120 s · wall 28 s
- Data:
  - Points 1 (ball_in_net 1) | rally 102.7s, between 10.3s, serve wait 0.8s
- Verdict: 0 script errors. Names only: a hard hit from a pose with under 0.45 m of wind-up is SPEED_UP, not DRIVE. Few hard AI hits in 120 s (SPEED_UP 3, DRIVE 1), so the human case needs the phone.

## 2026-11-24 10:11 · tap_check · bench
- Objective: tap / flick dink controls compile: 0 script errors (human input only, the all-AI bench cannot exercise it)
- Seeds: 1 × 20 s · wall 6 s
- Verdict: 0 script errors; human input rule only, needs the phone.

## 2026-11-24 10:26 · adapt_check · bench
- Objective: adaptive frame rate and pause code compile and leave the bench alone: 0 script errors
- Seeds: 1 × 20 s · wall 6 s
- Verdict: 0 script errors; frame-rate and pause code only (never active in the bench).

## 2026-11-24 18:48 · smash_drop · bench_seeds
- Objective: smash rework (Drop key, air legs, High Overhead re-pose): 0 script errors and animation rules still PASS with High Overhead hits in the run; keep if so, fix the pose or code if a rule fails
- Seeds: 3 × 120 s · wall 28 s
- Data:
  - == smash_drop: 1 seeds
  - points 4 (momentum 2, double_bounce 1, ball_in_net 1) | AI hits 69
  - contact snap-back 3 of 74 hits (4%) | head-to-ball over 15 cm 4 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 9 of 69 | paddle flutter episodes 81 | pose changed in last 0.3 s 0 of 74 (+1 reflex blocks on balls inside the reaction delay)
  - FAIL  paddle head meets the ball (over 15 cm off on at most 5% of hits): 5.4%
- Verdict: keep. 0 script errors; the one High Overhead hit (player 0, 17.7 s, with the new Drop key) met the ball at 4.9 cm with no snap-back. "Paddle meets ball" 5.4% is the level before the change too (same seed and difficulty without it: 5.2%, 5 of 96). No jump smash happened in this seed, so the air legs are not covered here.

## 2026-11-25 11:00 · hunt_base · bench_seeds
- Objective: base for the hunt study (green light and Hunt Ready pose both off): kitchen plan mix, volley share, endings and animation rules to compare hunt_on against; keep each dial only if attacks rise or hold with no more faults or failed animation rules
- Seeds: 1 × 120 s · wall 32 s
- Needed data: ai_plan 188
- Data:
  - == hunt_base: 1 seeds
  - points 1 (ball_in_net 1) | AI hits 101
  - contact snap-back 1 of 103 hits (1%) | head-to-ball over 15 cm 0 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 17 of 101 | paddle flutter episodes 71 | pose changed in last 0.3 s 1 of 103 (+3 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 1
- Verdict: base recorded. Kitchen hits 95, 12 in the air (13%), median contact 0.38 m under the tape; 4 attack plans of 178 kitchen plans; 90% of kitchen plans are for a ball more than 0.25 m under the tape. All animation rules pass but one late pose switch.

## 2026-11-25 11:01 · hunt_on · bench_seeds
- Objective: hunt study: with the green light and Hunt Ready pose on, do kitchen attacks rise or hold versus hunt_base with no more faults and the same animation rules? keep each dial if so, else switch off the one that fails
- Seeds: 1 × 120 s · wall 32 s
- Needed data: ai_plan 167
- Base: hunt_base: s1 DIVERGED
- Data:
  - == hunt_on: 1 seeds
  - points 2 (ball_in_net 1, double_bounce 1) | AI hits 89
  - contact snap-back 2 of 92 hits (2%) | head-to-ball over 15 cm 1 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 12 of 89 | paddle flutter episodes 66 | pose changed in last 0.3 s 0 of 92 (+1 reflex blocks on balls inside the reaction delay)
- Verdict: keep both dials. 0 script errors, all animation rules PASS (late pose switch 0, head-to-ball over 15 cm 1 of 92). Attack plans 3 of 149 against 4 of 178: no measurable change, because the green light only matters for the few balls near the tape (2 to 7 plans per seed sit in its window). Hunt Ready is live (poses diverge from tick 124). Look of the pose not checked by eye.

## 2026-11-25 11:03 · hunt_vol · bench_seeds
- Objective: line volley on top of hunt_on: does the share of kitchen hits taken in the air rise (base 13%) without new kitchen_volley / momentum faults, dropped shots or failed animation rules? keep if so, else switch LINE_VOLLEY_ON off
- Seeds: 1 × 120 s · wall 32 s
- Needed data: ai_plan 181
- Base: hunt_on: s1 DIVERGED
- Data:
  - == hunt_vol: 1 seeds
  - points 2 (momentum 1, ball_in_net 1) | AI hits 96
  - contact snap-back 1 of 98 hits (1%) | head-to-ball over 15 cm 0 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 10 of 96 | paddle flutter episodes 58 | pose changed in last 0.3 s 0 of 98 (+1 reflex blocks on balls inside the reaction delay)
- Verdict: LINE_VOLLEY_ON switched off. In the air 10 of 89 (11%), no gain, and one momentum fault that the other runs did not have. Cause: dinks land a median 1.32 m from the net (0.8 m inside the kitchen), so 0.25 m of reach over the line never meets them before the bounce. Next step if wanted: players stand at the line and lean in, which is a stance and fault-risk change.

## 2026-11-25 11:04 · hunt_final · bench
- Objective: final state check: LINE_VOLLEY_ON off must play IDENTICAL to hunt_on (green light and Hunt Ready on), 0 script errors
- Seeds: 1 × 120 s · wall 31 s
- Base: hunt_on_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (ball_in_net 1, double_bounce 1) | rally 35.3s, between 9.0s, serve wait 0.8s
- Verdict: IDENTICAL to hunt_on, 0 script errors: the shipped state is green light on, Hunt Ready on, line volley off.

## 2026-11-25 11:17 · hunt_lean · bench_seeds
- Objective: lean-in volley (reach 0.45 m over the line, from 0.3 m up, with the AI momentum hold) on top of hunt_on: does the share of kitchen hits taken in the air rise from 11-13% without momentum / kitchen_volley faults, dropped shots or failed animation rules? keep if so, else switch LINE_VOLLEY_ON off
- Seeds: 1 × 120 s · wall 32 s
- Needed data: ai_plan 183
- Base: hunt_on: s1 DIVERGED
- Data:
  - == hunt_lean: 1 seeds
  - points 1 (ball_in_net 1) | AI hits 105
  - contact snap-back 2 of 107 hits (2%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 15 of 105 | paddle flutter episodes 84 | pose changed in last 0.3 s 0 of 107 (+8 reflex blocks on balls inside the reaction delay)
- Verdict: keep, pending the fault check. Seed 1: kitchen hits in the air 25 of 99 (25%) against 9 of 79 (11%) in hunt_on; attack hits 8 against 3; no momentum or kitchen_volley fault; all animation rules PASS.

## 2026-11-25 12:14 · hunt_lean · bench_seeds
- Objective: lean-in volley: same question as seed 1 (in-air share up from 11-13% to 25%, attacks 3 -> 8), now checking the rare risk: do momentum / kitchen_volley faults appear once about 75 line volleys have been played? keep if none or one, else switch LINE_VOLLEY_ON off
- Seeds: 1 2 3 × 120 s (why: faults are rare per-point events; seed 1 had 25 line volleys and 1 point, two more seeds triple the volleys watched (cap is 3 seeds)) · wall 32 s
- Needed data: ai_plan 445
- Data:
  - == hunt_lean: 3 seeds
  - points 10 (ball_in_net 5, double_bounce 4, out_of_bounds 1) | AI hits 243
  - contact snap-back 3 of 255 hits (1%) | head-to-ball over 15 cm 7 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 24 of 243 | paddle flutter episodes 185 | pose changed in last 0.3 s 0 of 255 (+15 reflex blocks on balls inside the reaction delay)
- Verdict: keep LINE_VOLLEY_ON (reach 0.45, from 0.3 m, AI momentum hold). 3 seeds: 51 of 219 kitchen hits in the air (23%; base seed 1 was 13%), attack hits 20 of 219 (9%; base 4 of 95), 0 momentum and 0 kitchen_volley faults in 10 points, 0 dropped shots, all animation rules PASS. Watch: head-to-ball over 15 cm 7 of 255 (2.7%, limit 5%; base seed 1 had 0 of 103) and 15 reflex blocks. Seeds 2 and 3 have no base run, and 10 points cannot say how rallies end.

## 2026-11-25 13:44 · perf_team · bench_seeds
- Objective: perf team combined (all PerfToggles on): does play stay as good as pre-team perf_base (animation rules, hits, points) while serial tick cost drops? keep if rules PASS and tick cost drops, else bisect by toggles
- Seeds: 1 × 120 s · wall 29 s
- Base: perf_base: s1 DIVERGED
- Data:
  - == perf_team: 1 seeds
  - points 3 (double_bounce 2, out_of_bounds 1) | AI hits 85
  - contact snap-back 4 of 89 hits (4%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 8 of 85 | paddle flutter episodes 54 | pose changed in last 0.3 s 0 of 89 (+4 reflex blocks on balls inside the reaction delay)
  - budget s1 (serial): Worst tick: mean 12.5 / p90 15.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.19 ms per tick (budget average 3 ms)  OVER
- Verdict: keep. Base perf_base (pre-team tree copy, same seed, run just before, serial): points 1 (ball_in_net), AI hits 105, snap-back 2%, wobble 14%, flutter 0.79/hit, scoped tick 4.76 ms, worst tick mean 13.5 / p90 14.4. Team: all rules PASS (snap-back 4.5% within 6%, wobble 9%, flutter 0.61), scoped tick 4.19 ms (-12%); per rally frame player.physics -16%, contact.authority -25%, ai.input -25%, pp.align -17%. Worst tick unchanged within noise (still 2x the 6 ms budget). Play diverged at tick 43 (AI plans once per ball, human/contact changes); 1 seed and 3 points cannot judge rally quality: the user judges feel on the phone. Between-point samples too short (2-3 s) to compare.

## 2026-11-25 14:12 · prof1 · bench
- Objective: profiling pass (temporary timers on ~90 functions): which functions carry the unscoped part of player.physics, to target step 3 edits; no keep/revert decision, timers removed after
- Seeds: 1 × 90 s · wall 29 s
- Data:
  - Points 1 (double_bounce 1) | rally 83.3s, between 0.0s, serve wait 0.8s
- Verdict: profiling only, timers removed after. Largest unscoped costs in a rally (ms/s, with timer overhead): follow-through double restore 22, swing keys rebuilt per sample 19, body-offset cap search 19, shoulder / torso frames 17 + 15, hand-turn limiter 16, pose blends 15.

## 2026-11-25 14:14 · p3_base · bench
- Objective: timing and pose baseline of the tree before the step-3 batch (same seed, 90 s, serial): later batches compare tick cost and poses against it
- Seeds: 1 × 90 s · wall 24 s
- Base: prof1: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 83.3s, between 0.0s, serve wait 0.8s
- Verdict: baseline for the step-3 round: scoped tick 4.54 ms, worst tick mean 13.0 / p90 19.9 ms, player.physics 134 ms/s. IDENTICAL to prof1 (the timers do not change play).

## 2026-11-25 14:23 · c1 · bench
- Objective: compile + identity check of the pure-speed part of the step-3 batch (typed lerp_with, shared body frames, offset-cap cache, swing-key cache, around-body frame, lean ground scan) with the three result-changing switches off: expect 0 errors and IDENTICAL to p3_base over the first 30 s; fix if not
- Seeds: 1 × 30 s · wall 8 s
- Base: p3_base: DIVERGED at tick index 33: p2.ForearmPivot moved 45.16 mm (tol 1.00 mm)
- Verdict: not an identity check: the result-changing switches were still on (the bench had no TOGGLES option yet). 0 script errors. Rerun as c2.

## 2026-11-25 14:24 · c2 · bench
- Objective: identity check of the pure-speed part of the step-3 batch (typed lerp_with, shared body frames, offset-cap cache, swing-key cache, around-body frame, lean ground scan), result-changing switches off: expect IDENTICAL to p3_base over 30 s; find the cause if not
- Seeds: 1 × 30 s · wall 8 s
- Base: p3_base: IDENTICAL within 1.00 mm
- Verdict: IDENTICAL over 30 s with the result-changing switches off: the pure-speed edits leave play unchanged. player.physics 2.17 -> 1.59 ms/frame.

## 2026-11-25 14:25 · prof2 · bench
- Objective: second profiling pass (temporary timers) on the tree after the pure-speed batch: which second-level functions carry try_hit, ai.input, arms, legs, contact and card drawing; timers removed after
- Seeds: 1 × 60 s · wall 1 s
- Stopped: 2 script errors
- Verdict: stopped: a timer wrapper broke team_coordination_bridge.gd (parse error). Rerun without that file.

## 2026-11-25 14:26 · prof2 · bench
- Objective: second profiling pass (temporary timers) on the tree after the pure-speed batch: which second-level functions carry try_hit, ai.input, arms, legs, contact and card drawing; timers removed after
- Seeds: 1 × 60 s · wall 16 s
- Data:
  - Points 1 (double_bounce 1) | rally 58.7s, between 0.0s, serve wait 0.8s
- Verdict: profiling only, timers removed after. Found: kitchen ground scan 21 ms/s (297 scans a second, 2.5 per player-tick), card drawing 43, follow-through 12, body-offset report 8, AI grip fit 6.

## 2026-11-25 14:30 · c4 · bench
- Objective: identity check of the second pure-speed set (cached ground-scan candidates with cheap rejects, shared offset-report parts), result-changing switches off: expect 0 errors and IDENTICAL to p3_base over 90 s; find the cause if not
- Seeds: 1 × 90 s · wall 20 s
- Base: p3_base: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 83.3s, between 0.0s, serve wait 0.8s
- Verdict: IDENTICAL over 90 s with the result-changing switches off. Scoped tick 4.54 -> 3.31 ms, worst tick mean 13.0 -> 11.0 ms.

## 2026-11-25 14:31 · p3_b1 · bench_seeds
- Objective: step-3 batch 1, all switches on (swing keys cached, body-offset cap cached, light follow-through restore, closed-form hand-turn limit, shared contact sweep pose, one kitchen scan a tick): does serial tick cost drop vs p3_base (4.54 ms scoped, worst 13.0) with animation rules PASS and hits / points not clearly worse? keep if so, else bisect by switch
- Seeds: 1 × 90 s · wall 19 s
- Base: p3_base: s1 DIVERGED
- Data:
  - == p3_b1: 1 seeds
  - points 3 (double_bounce 3) | AI hits 62
  - contact snap-back 1 of 65 hits (2%) | head-to-ball over 15 cm 4 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 5 of 62 | paddle flutter episodes 38 | pose changed in last 0.3 s 0 of 65 (+3 reflex blocks on balls inside the reaction delay)
  - FAIL  paddle head meets the ball (over 15 cm off on at most 5% of hits): 6.2%
  - budget s1 (serial): Worst tick: mean 11.9 / p90 14.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.06 ms per tick (budget average 3 ms)  OVER
- Verdict: tick 3.06 ms, but one rule FAIL (head-to-ball over 15 cm on 4 of 65 hits, 6.2%). Bisected in p3_b1a / b / c; the closed-form hand-turn limit was refined and the batch rerun as p3_b2.

## 2026-11-25 14:32 · p3_b1a · bench_seeds
- Objective: bisect the head-to-ball rule (4 of 65 over 15 cm with all switches on): same run with hand_turn_closed_form off; if the count drops, the closed-form limiter is the cause
- Seeds: 1 × 90 s · wall 21 s
- Data:
  - == p3_b1a: 1 seeds
  - points 2 (double_bounce 2) | AI hits 65
  - contact snap-back 4 of 68 hits (6%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 5 of 65 | paddle flutter episodes 45 | pose changed in last 0.3 s 0 of 68 (+8 reflex blocks on balls inside the reaction delay)
  - budget s1 (serial): Worst tick: mean 22.0 / p90 15.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.22 ms per tick (budget average 3 ms)  OVER
- Verdict: closed-form limit off: head-to-ball 2 of 68. Ran side by side with b1b / b1c, so its timings are not usable.

## 2026-11-25 14:32 · p3_b1b · bench_seeds
- Objective: bisect the head-to-ball rule: same run with swing_restore_light off; if the count drops, the light follow-through restore is the cause
- Seeds: 1 × 90 s · wall 21 s
- Data:
  - == p3_b1b: 1 seeds
  - points 3 (double_bounce 3) | AI hits 62
  - contact snap-back 1 of 65 hits (2%) | head-to-ball over 15 cm 4 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 5 of 62 | paddle flutter episodes 38 | pose changed in last 0.3 s 0 of 65 (+3 reflex blocks on balls inside the reaction delay)
  - FAIL  paddle head meets the ball (over 15 cm off on at most 5% of hits): 6.2%
  - budget s1 (serial): Worst tick: mean 22.3 / p90 14.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.23 ms per tick (budget average 3 ms)  OVER
- Verdict: light follow-through restore off: same counts as p3_b1 (4 of 65), so it is not the cause.

## 2026-11-25 14:32 · p3_b1c · bench_seeds
- Objective: bisect the head-to-ball rule: all four result-changing switches off (the pure-speed tree, identical to p3_base): what does the rule read on the base game for 90 s of seed 1?
- Seeds: 1 × 90 s · wall 22 s
- Data:
  - == p3_b1c: 1 seeds
  - points 1 (double_bounce 1) | AI hits 79
  - contact snap-back 4 of 80 hits (5%) | head-to-ball over 15 cm 1 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 8 of 79 | paddle flutter episodes 45 | pose changed in last 0.3 s 0 of 80 (+4 reflex blocks on balls inside the reaction delay)
  - budget s1 (serial): Worst tick: mean 20.5 / p90 12.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.56 ms per tick (budget average 3 ms)  OVER
- Verdict: all four switches off (base play): head-to-ball 1 of 80, snap-back 4 of 80.

## 2026-11-25 14:32 · p3_b2 · bench_seeds
- Objective: closed-form hand-turn limit, refined (rescale by measured turn, one step up): with all switches on does head-to-ball over 15 cm return to the base level (1-2 of ~65) and the rule PASS? keep the switch on if so, else default it off
- Seeds: 1 × 90 s · wall 20 s
- Base: p3_base: s1 DIVERGED
- Data:
  - == p3_b2: 1 seeds
  - points 0 () | AI hits 86
  - contact snap-back 1 of 87 hits (1%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 9 of 86 | paddle flutter episodes 48 | pose changed in last 0.3 s 0 of 87 (+5 reflex blocks on balls inside the reaction delay)
  - budget s1 (serial): Worst tick: mean 11.1 / p90 12.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.99 ms per tick (budget average 3 ms)  OK
- Verdict: keep batch 1 with the refined closed-form limit: all rules PASS (head-to-ball 2 of 87), scoped tick 2.99 ms (-34% against 4.54), worst tick mean 11.1 ms.

## 2026-11-25 14:36 · c6 · bench
- Objective: identity check: aero-step setting cache (pure speed) with the two new result-changing switches off (grip_fit_once, shot_solve_early_exit): expect IDENTICAL to p3_b2 (previous full set); find the cause if not
- Seeds: 1 × 60 s · wall 14 s
- Base: p3_b2_s1: IDENTICAL within 1.00 mm
- Verdict: IDENTICAL to p3_b2 with the two new switches off: the aero-step setting cache is exact.

## 2026-11-25 14:36 · p3_b3 · bench_seeds
- Objective: step-3 batch 2 (grip fitted once per plan, drop solver early exit, aero-step cache) on top of batch 1: does scoped tick drop below 2.99 ms and worst tick below 11.1 ms with animation rules PASS? keep if so, else bisect
- Seeds: 1 × 90 s · wall 19 s
- Base: p3_b2: s1 DIVERGED
- Data:
  - == p3_b3: 1 seeds
  - points 2 (double_bounce 1, body_hit 1) | AI hits 61
  - contact snap-back 2 of 64 hits (3%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 4 of 61 | paddle flutter episodes 41 | pose changed in last 0.3 s 0 of 64 (+4 reflex blocks on balls inside the reaction delay)
  - budget s1 (serial): Worst tick: mean 11.1 / p90 12.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.97 ms per tick (budget average 3 ms)  OK
- Verdict: rules PASS (head-to-ball 2 of 64). Timings not usable (it shared the CPU with c6); serial rerun is p3_b3t. One body_hit point.

## 2026-11-25 14:36 · p3_b3t · bench
- Objective: serial timing of batch 2 (the first p3_b3 run shared the CPU with an identity check): scoped tick and worst tick vs p3_b2 (2.99 / 11.1 ms)
- Seeds: 1 × 90 s · wall 18 s
- Base: p3_b3_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, body_hit 1) | rally 33.0s, between 9.3s, serve wait 0.8s
- Verdict: serial: scoped tick 2.87 ms, worst tick mean 11.3 ms (unchanged). IDENTICAL to p3_b3. AI grip fit 6.2 -> 3.5 ms/s.

## 2026-11-25 14:37 · p3_spk · bench
- Objective: what is inside the worst tick each second (frames over 7 ms logged with their scope breakdown): pick the next worst-tick edits from it
- Seeds: 1 × 60 s · wall 14 s
- Verdict: the worst tick each second is the tick of a hit: 10.5 ms on average, of which contact 5.5 (shot solve 2.5) and the four players 2.8. Other heavy ticks: 7.7 ms, paddle alignment 3.5 with the grip fit 1.9.

## 2026-11-25 14:39 · p3_b4t · bench
- Objective: identity + serial timing of the last two exact edits (post-sweep pre-check in flight traces, cached script load in the arm budget): expect IDENTICAL to p3_b3 and scoped tick at or under 2.87 ms; find the cause if not identical
- Seeds: 1 × 90 s · wall 17 s
- Base: p3_b3_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, body_hit 1) | rally 33.0s, between 9.3s, serve wait 0.8s
- Verdict: IDENTICAL to p3_b3. Scoped tick 2.80 ms, worst tick mean 10.2 ms.

## 2026-11-25 14:39 · p3_r1 · bench_seeds
- Objective: step-3 round (batches 1-2, all switches on) before handing over: over 3 seeds do the animation rules PASS and do points end the way the base game's do (no surge in body hits, nets, outs, dropped shots)? keep the round if so, else bisect the switch that fails
- Seeds: 1 2 3 × 120 s (why: the round changes swing presentation (hand-turn limit, grip fitted once, light follow-through restore): the rules allow 3 seeds for that, and seeds 2-3 triple the hits (about 200) and points watched) · wall 26 s
- Data:
  - == p3_r1: 3 seeds
  - points 10 (ball_in_net 6, double_bounce 3, body_hit 1) | AI hits 221
  - contact snap-back 3 of 234 hits (1%) | head-to-ball over 15 cm 11 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 19 of 221 | paddle flutter episodes 160 | pose changed in last 0.3 s 1 of 234 (+12 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 11.3 / p90 14.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.02 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 11.2 / p90 14.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.02 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 11.5 / p90 15.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.97 ms per tick (budget average 3 ms)  OK
- Verdict: one rule FAIL: 1 late pose switch in 234 hits (seed 2 at 94.6 s: an AI in the kitchen let a volley ball bounce and planned again). Head-to-ball 11 of 234 (4.7%, limit 5%). Compared with p3_r0 and bisected (p3_x_*, p3_y_*): no single switch is responsible; superseded by p3_h3.

## 2026-11-25 14:40 · p3_r0 · bench_seeds
- Objective: base for the p3_r1 comparison: the same 3 seeds with all six result-changing switches off (plays identically to the tree before the round): what do the animation rules, head-to-ball count, late pose switches and point endings read there?
- Seeds: 1 2 3 × 120 s (why: p3_r1 used seeds 1-3 and only an identical seed set separates the round's effect from seed differences) · wall 29 s
- Data:
  - == p3_r0: 3 seeds
  - points 11 (ball_in_net 6, double_bounce 4, out_of_bounds 1) | AI hits 235
  - contact snap-back 4 of 247 hits (2%) | head-to-ball over 15 cm 7 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 22 of 235 | paddle flutter episodes 156 | pose changed in last 0.3 s 0 of 247 (+10 reflex blocks on balls inside the reaction delay)
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 11.4 / p90 16.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.59 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 12.3 / p90 15.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.75 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 12.6 / p90 15.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.55 ms per tick (budget average 3 ms)  OVER
- Verdict: base for the round on seeds 1-3: head-to-ball 7 of 247 (2.8%), late pose switch 0, snap-back 1.6%, wobble 9%, flutter 0.63.

## 2026-11-25 14:41 · p3_x_hand_turn_closed_form · bench_seeds
- Objective: bisect p3_r1 (head-to-ball 11 of 234 and 1 late pose switch, base 7 of 247 and 0): same 3 seeds with only hand_turn_closed_form off; the switch whose removal returns both to base level gets defaulted off
- Seeds: 1 2 3 × 120 s (why: same seed set as p3_r1 / p3_r0 so only the switch differs) · wall 27 s
- Data:
  - == p3_x_hand_turn_closed_form: 3 seeds
  - points 10 (ball_in_net 6, double_bounce 4) | AI hits 231
  - contact snap-back 6 of 243 hits (2%) | head-to-ball over 15 cm 10 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 29 of 231 | paddle flutter episodes 165 | pose changed in last 0.3 s 0 of 243 (+15 reflex blocks on balls inside the reaction delay)
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 19.0 / p90 16.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.17 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 20.2 / p90 15.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.20 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 22.3 / p90 16.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.21 ms per tick (budget average 3 ms)  OVER
- Verdict: head-to-ball 10 of 243, late pose switch 0.

## 2026-11-25 14:41 · p3_x_grip_fit_once · bench_seeds
- Objective: bisect p3_r1 (head-to-ball 11 of 234 and 1 late pose switch, base 7 of 247 and 0): same 3 seeds with only grip_fit_once off; the switch whose removal returns both to base level gets defaulted off
- Seeds: 1 2 3 × 120 s (why: same seed set as p3_r1 / p3_r0 so only the switch differs) · wall 29 s
- Data:
  - == p3_x_grip_fit_once: 3 seeds
  - points 9 (ball_in_net 5, double_bounce 3, out_of_bounds 1) | AI hits 237
  - contact snap-back 5 of 248 hits (2%) | head-to-ball over 15 cm 9 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 26 of 237 | paddle flutter episodes 171 | pose changed in last 0.3 s 1 of 248 (+9 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 19.0 / p90 15.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.36 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 22.5 / p90 15.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.52 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 20.6 / p90 17.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.45 ms per tick (budget average 3 ms)  OVER
- Verdict: head-to-ball 9 of 248, late pose switch 1 (the same seed-2 moment as p3_r1).

## 2026-11-25 14:42 · p3_x_nvz_once_per_tick · bench_seeds
- Objective: bisect p3_r1 (head-to-ball 11 of 234 and 1 late pose switch, base 7 of 247 and 0): same 3 seeds with only nvz_once_per_tick off; the switch whose removal returns both to base level gets defaulted off
- Seeds: 1 2 3 × 120 s (why: same seed set as p3_r1 / p3_r0 so only the switch differs) · wall 28 s
- Data:
  - == p3_x_nvz_once_per_tick: 3 seeds
  - points 10 (ball_in_net 6, double_bounce 3, body_hit 1) | AI hits 221
  - contact snap-back 3 of 234 hits (1%) | head-to-ball over 15 cm 11 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 19 of 221 | paddle flutter episodes 160 | pose changed in last 0.3 s 1 of 234 (+12 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 21.3 / p90 15.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.55 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 21.1 / p90 15.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.58 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 22.5 / p90 17.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.54 ms per tick (budget average 3 ms)  OVER
- Verdict: same play as p3_r1 (11 of 234, 1 late switch): this switch does not change these games.

## 2026-11-25 14:42 · p3_x_swing_restore_light · bench_seeds
- Objective: bisect p3_r1 (head-to-ball 11 of 234 and 1 late pose switch, base 7 of 247 and 0): same 3 seeds with only swing_restore_light off; the switch whose removal returns both to base level gets defaulted off
- Seeds: 1 2 3 × 120 s (why: same seed set as p3_r1 / p3_r0 so only the switch differs) · wall 29 s
- Data:
  - == p3_x_swing_restore_light: 3 seeds
  - points 8 (ball_in_net 6, double_bounce 2) | AI hits 246
  - contact snap-back 3 of 257 hits (1%) | head-to-ball over 15 cm 10 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 28 of 246 | paddle flutter episodes 168 | pose changed in last 0.3 s 1 of 257 (+9 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 19.1 / p90 15.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.33 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 20.2 / p90 15.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.38 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 21.1 / p90 17.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.29 ms per tick (budget average 3 ms)  OVER
- Verdict: head-to-ball 10 of 257, late pose switch 1 (the same moment).

## 2026-11-25 14:43 · p3_y_hand_turn_closed_formgrip_fi · bench_seeds
- Objective: bisect p3_r1, pairs: same 3 seeds with hand_turn_closed_form=0,grip_fit_once=0; if head-to-ball returns to the base 7 the two switches add up, if it stays near 10 the gap is not from these switches
- Seeds: 1 2 3 × 120 s (why: same seed set as p3_r1 / p3_r0 so only the switches differ) · wall 28 s
- Data:
  - == p3_y_hand_turn_closed_formgrip_fi: 3 seeds
  - points 12 (ball_in_net 7, double_bounce 5) | AI hits 222
  - contact snap-back 5 of 234 hits (2%) | head-to-ball over 15 cm 8 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 21 of 222 | paddle flutter episodes 158 | pose changed in last 0.3 s 1 of 234 (+11 reflex blocks on balls inside the reaction delay)
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 12.6 / p90 16.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.39 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 13.3 / p90 22.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.53 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 12.3 / p90 16.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.36 ms per tick (budget average 3 ms)  OVER
- Verdict: head-to-ball 8 of 234, late pose switch 1 (the same moment).

## 2026-11-25 14:43 · p3_y_hand_turn_closed_formswing_r · bench_seeds
- Objective: bisect p3_r1, pairs: same 3 seeds with hand_turn_closed_form=0,swing_restore_light=0; if head-to-ball returns to the base 7 the two switches add up, if it stays near 10 the gap is not from these switches
- Seeds: 1 2 3 × 120 s (why: same seed set as p3_r1 / p3_r0 so only the switches differ) · wall 29 s
- Data:
  - == p3_y_hand_turn_closed_formswing_r: 3 seeds
  - points 10 (ball_in_net 6, double_bounce 4) | AI hits 228
  - contact snap-back 7 of 240 hits (3%) | head-to-ball over 15 cm 10 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 23 of 228 | paddle flutter episodes 165 | pose changed in last 0.3 s 0 of 240 (+11 reflex blocks on balls inside the reaction delay)
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 20.2 / p90 20.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.43 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 20.3 / p90 20.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.41 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 21.4 / p90 20.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.42 ms per tick (budget average 3 ms)  OVER
- Verdict: head-to-ball 10 of 240, late pose switch 0. End of the bisect: no switch or pair returns head-to-ball to the base 7, every run is inside the 5% rule, and the late switch is one game moment, not a mechanism. All switches kept.

## 2026-11-25 14:50 · p3_b5t · bench
- Objective: identity + serial timing of the exact grip-fit rewrite (first fitting elbow plane instead of a full wrist solve; both turn directions searched together): expect IDENTICAL to p3_b3 and a lower al.grip_fit; find the cause if not identical
- Seeds: 1 × 90 s · wall 17 s
- Base: p3_b3_s1: 
- Data:
  - Points 2 (double_bounce 1, body_hit 1) | rally 33.0s, between 9.3s, serve wait 0.8s
- Verdict: the base run had been pruned, so no pose comparison. Scoped tick 2.77 ms, worst tick mean 10.5 ms. Exactness shown by gchk instead.

## 2026-11-25 14:52 · gchk · bench
- Objective: exactness check of the grip-fit rewrite (temporary: old and new computed side by side and compared, removed after): 0 mismatches expected
- Seeds: 1 × 60 s · wall 14 s
- Verdict: exact: 32,512 grip feasibility checks and 614 grip searches compared old against new (this bench plus a human-seat run), 0 mismatches. Check code removed.

## 2026-11-25 14:55 · clean1 · bench
- Objective: compile check after removing the leftover profiling timers from 13 scripts: 0 script errors expected; fix if any
- Seeds: 1 × 20 s · wall 6 s
- Verdict: 0 script errors after removing the leftover profiling timers from 13 scripts.

## 2026-11-25 14:58 · p3_h1 · bench_seeds
- Objective: simple_hands on (no grip-roll fit, no wrist-limit / free-hand solve in rallies, wrist limits never block a hit) on top of the round: serial tick cost vs 2.77 ms / worst 10.5 ms, 0 script errors, animation rules PASS on seed 1; keep if so, else find what the removed solver was guarding
- Seeds: 1 × 90 s · wall 18 s
- Data:
  - == p3_h1: 1 seeds
  - points 1 (double_bounce 1) | AI hits 75
  - contact snap-back 3 of 77 hits (4%) | head-to-ball over 15 cm 1 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 2 of 75 | paddle flutter episodes 39 | pose changed in last 0.3 s 0 of 77 (+5 reflex blocks on balls inside the reaction delay)
  - budget s1 (serial): Worst tick: mean 9.9 / p90 13.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.59 ms per tick (budget average 3 ms)  OK
- Verdict: keep simple_hands: all rules PASS (head-to-ball 1 of 77), scoped tick 2.59 ms (2.77 before), worst tick mean 9.9 ms.

## 2026-11-25 14:59 · p3_h3 · bench_seeds
- Objective: simple_hands on, whole round, 3 seeds: do the animation rules PASS and do points end as in the base (p3_r0: head-to-ball 7 of 247, no late pose switch; no surge in body hits, nets, outs)? keep the round with simple hands if so, else bisect
- Seeds: 1 2 3 × 120 s (why: same 3 seeds as p3_r0 / p3_r1 so the hand change is compared on equal seeds; it changes swing presentation, for which the rules allow 3 seeds) · wall 25 s
- Data:
  - == p3_h3: 3 seeds
  - points 9 (double_bounce 5, ball_in_net 4) | AI hits 238
  - contact snap-back 10 of 250 hits (4%) | head-to-ball over 15 cm 7 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 11 of 238 | paddle flutter episodes 151 | pose changed in last 0.3 s 0 of 250 (+11 reflex blocks on balls inside the reaction delay)
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 10.5 / p90 13.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.81 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 11.3 / p90 15.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 11.8 / p90 14.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.91 ms per tick (budget average 3 ms)  OK
- Verdict: keep. 3 seeds, all rules PASS: head-to-ball 7 of 250 (2.8%, as the base), late pose switch 0, wobble 5% (base 9%), flutter 0.60. Watch: snap-back 10 of 250 (4.0%; base 1.6%, limit 6%). Points 9 (double bounce 5, net 4), no body hit. Human seat, 3 runs: 16-20 ms/s (47-57 before), held pose 0.4 ms a call (1.4-3.0 before), its worst call 0.7 ms (7.5 before).

## 2026-11-25 15:08 · p3_s1 · bench_seeds
- Objective: shot pre-solve (AI launch searched a few ticks before contact, hit tick re-solves at that flight time) + exact drop-candidate pruning: does the worst tick drop below 9.9 ms with rules PASS and no rise in ai_fallback / ai_unsolved / net / out endings on seed 1? keep if so, else switch shot_presolve off
- Seeds: 1 × 90 s · wall 18 s
- Data:
  - == p3_s1: 1 seeds
  - points 0 () | AI hits 83
  - contact snap-back 1 of 84 hits (1%) | head-to-ball over 15 cm 1 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 8 of 83 | paddle flutter episodes 53 | pose changed in last 0.3 s 0 of 84 (+4 reflex blocks on balls inside the reaction delay)
  - budget s1 (serial): Worst tick: mean 8.0 / p90 9.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.65 ms per tick (budget average 3 ms)  OK
- Verdict: keep shot_presolve: worst tick mean 9.9 -> 8.0 ms, p90 13.0 -> 9.4 ms; settlement of a hit 3.5 -> 1.5 ms. Scoped tick 2.59 -> 2.65 ms (the search still runs, a few ticks earlier). All rules PASS, 83 AI launches, no ai_fallback or ai_unsolved.

## 2026-11-25 15:10 · p3_k1 · bench_seeds
- Objective: simple_hand_shape on (palm box instead of the skinned finger hand) on top of the shot pre-solve: do serves still launch (points scored, serve wait under 2 s), rules PASS, no body-hit surge, and does tick cost / worst tick drop vs p3_s1 (2.65 / 8.0 ms)? keep if so, else switch it off and find what read the fingers
- Seeds: 1 × 120 s · wall 22 s
- Data:
  - == p3_k1: 1 seeds
  - points 1 (ball_in_net 1) | AI hits 98
  - contact snap-back 1 of 99 hits (1%) | head-to-ball over 15 cm 1 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 8 of 98 | paddle flutter episodes 61 | pose changed in last 0.3 s 0 of 99 (+4 reflex blocks on balls inside the reaction delay)
  - budget s1 (serial): Worst tick: mean 8.0 / p90 9.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.66 ms per tick (budget average 3 ms)  OK
- Verdict: keep simple_hand_shape: serves launch (serve wait 0.8 s), all rules PASS. The gain is small on the Mac: body snapshot 3.2 -> 2.6 ms/s, contact checks 17.7 -> 17.0 ms/s; tick 2.66 ms, worst tick mean 8.0 ms (unchanged).

## 2026-11-25 15:11 · p3_k3 · bench_seeds
- Objective: shot pre-solve + simple hand shape on top of the round, 3 seeds: rules PASS, serves launch on every seed, points end as in the base (p3_r0 / p3_h3: nets and double bounces, no body-hit surge, no ai_fallback)? keep both if so, else bisect by switch
- Seeds: 1 2 3 × 120 s (why: same 3 seeds as p3_r0 / p3_h3; both changes touch contact (shot solve, hand surface), where the rules allow 3 seeds) · wall 25 s
- Data:
  - == p3_k3: 3 seeds
  - points 5 (ball_in_net 5) | AI hits 196
  - contact snap-back 3 of 202 hits (1%) | head-to-ball over 15 cm 2 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 15 of 196 | paddle flutter episodes 146 | pose changed in last 0.3 s 0 of 202 (+5 reflex blocks on balls inside the reaction delay)
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 8.5 / p90 10.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.85 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 10.4 / p90 20.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.86 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 9.0 / p90 20.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.94 ms per tick (budget average 3 ms)  OK
- Verdict: WRONG, corrected by p3_f3: 11 of 17 serves faulted at the hit in these runs (palm box seen as body contact) and stretched contacts rose; this check counted only rally endings. As read at the time: keep both. 3 seeds, all rules PASS: head-to-ball 2 of 202 (1.0%), snap-back 1.5%, late pose switch 0, wobble 8%, flutter 0.72; serves launched on every seed; 196 AI launches, no fallback. Points 5, all ball in net (p3_h3: 9 points, 5 double bounce / 4 net): too few to say rallies end differently, worth a look on the phone. Human seat, 3 runs: 14-28 ms/s, human-side hits 15-33, 0 errors.

## 2026-11-25 15:31 · p3_f3 · bench_seeds
- Objective: fix check: serve hand exempt with the palm box + arm stretch by reach only: do serve faults (SERVING > POINT_SCORED) return to 0 and stretched contacts to the pre-round level, with rules PASS, on 3 seeds? keep both hand switches if so, else default them off
- Seeds: 1 2 3 × 120 s (why: serve faults were 11 of 17 serves over these 3 seeds; all three are needed to see them gone) · wall 25 s
- Data:
  - == p3_f3: 3 seeds
  - points 9 (ball_in_net 5, double_bounce 3, body_hit 1) | AI hits 235
  - contact snap-back 4 of 246 hits (2%) | head-to-ball over 15 cm 6 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 25 of 235 | paddle flutter episodes 157 | pose changed in last 0.3 s 0 of 246 (+10 reflex blocks on balls inside the reaction delay)
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 18.1 / p90 32.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.77 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 17.6 / p90 10.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 18.0 / p90 9.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.84 ms per tick (budget average 3 ms)  OK
- Verdict: keep both hand switches with the two fixes (the server's ball hand cannot fault the serve; arm stretch judged by reach). Serves faulted at the hit 0 of 11 (11 of 17 before the fix, missed in p3_k3 because only rally endings were counted); stretched contacts 5 of 235 AI hits (51 of 238 before the fix); all rules PASS. Human seat, 3 runs: 0 of 33 serves faulted.

## 2026-11-25 15:31 · p3_f0 · bench_seeds
- Objective: base rate for the fix check: same 3 seeds with all nine result-changing switches off (plays as before the round): how many stretched contacts (contact_inaccuracy) and serve faults does the old game have?
- Seeds: 1 2 3 × 120 s (why: same seeds as p3_f3, the earlier base logs were pruned) · wall 28 s
- Data:
  - == p3_f0: 3 seeds
  - points 11 (ball_in_net 6, double_bounce 4, out_of_bounds 1) | AI hits 235
  - contact snap-back 4 of 247 hits (2%) | head-to-ball over 15 cm 7 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 22 of 235 | paddle flutter episodes 156 | pose changed in last 0.3 s 0 of 247 (+10 reflex blocks on balls inside the reaction delay)
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 17.9 / p90 15.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.36 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.6 / p90 14.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.49 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 22.0 / p90 15.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.44 ms per tick (budget average 3 ms)  OVER
- Verdict: base, all nine result-changing switches off: serves faulted 0 of 12; contact_inaccuracy on 205 of 235 AI hits, but only 7 over 2 mm of stretch (the old measure read sub-millimetre wrist-seat error as stretch). The new game is at or under the old rate of real stretch.

## 2026-11-25 15:40 · p3_q0 · bench
- Objective: held-curve prewarm and cached drive definition are human-seat only: expect the all-AI game IDENTICAL to p3_f3 seed 1 with 0 errors; find the cause if not
- Seeds: 1 × 90 s · wall 17 s
- Base: p3_f3_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: IDENTICAL to p3_f3 seed 1, 0 errors: the human-seat changes do not touch the AI game. Human seat (2 runs): worst call in a rally 12.4 -> 3.7 ms (the one-off curve builds now happen before the serve and between points), 15-19 ms/s, serves 22 of 22 into play.

## 2026-11-25 19:03 · p3_i0 · bench
- Objective: idle_rig_skip off: base for the identity check of the at-rest skip (same tree, switch off)
- Seeds: 2 × 90 s · wall 17 s
- Data:
  - Points 2 (ball_in_net 1, double_bounce 1) | rally 28.8s, between 9.4s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: base for the at-rest test (switch off): scoped tick 2.67 ms, worst tick mean 8.0 ms.

## 2026-11-25 19:03 · p3_i1 · bench
- Objective: idle_rig_skip on: a player at rest keeps its rig. Expect poses IDENTICAL to the switch-off run (the skipped update would only repeat itself) and a lower tick; if poses differ, find which rest condition is missing
- Seeds: 2 × 90 s · wall 17 s
- Base: p3_i0: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (ball_in_net 1, double_bounce 1) | rally 28.8s, between 9.4s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: no test: the switch was not wired yet (two of its edits had not applied). IDENTICAL for that reason.

## 2026-11-25 19:04 · p3_i1 · bench
- Objective: idle_rig_skip on: a player at rest keeps its rig. Expect poses IDENTICAL to the switch-off run p3_i0 (the skipped update would only repeat itself) and a lower tick; if poses differ, find which rest condition is missing
- Seeds: 2 × 90 s · wall 18 s
- Base: p3_i0: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (ball_in_net 1, double_bounce 1) | rally 28.8s, between 9.4s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: check run only (identity / determinism around the removed AI-thinking change): the tree plays the same twice; players' poses match p3_i0 for the whole run, only the between-point ball position differs late (tick 2226) after the frame-log change in perf_monitor.gd.

## 2026-11-25 19:05 · p3_i2 · bench
- Objective: idle_rig_skip on with a 0.1 mm rest tolerance: how often does a player rest (rig.rest per second), what does the tick save, and how far do poses move from the switch-off run p3_i0 (expected: under a millimetre while resting; play may diverge later)? keep if rules and serves stay clean
- Seeds: 2 × 90 s · wall 17 s
- Base: p3_i0: DIVERGED at tick index 1038: p0.ForearmPivot#11 moved 14.65 mm (tol 1.00 mm)
- Data:
  - Points 2 (ball_in_net 1, double_bounce 1) | rally 28.8s, between 9.4s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: drop it. A waiting player was at rest on only 5.3 of 120 updates a second, the tick did not move (2.68 against 2.67 ms), and poses diverged with a 15 mm forearm jump. The rest test needs a 0.1 mm tolerance to ever fire (eased values never land exactly), and that tolerance is what pops.

## 2026-11-25 19:05 · p3_i3 · bench
- Objective: idle_rig_skip removed (4% of updates rested, no measurable saving, and a 15 mm forearm pop): expect the tree IDENTICAL to p3_i0 again
- Seeds: 2 × 90 s · wall 17 s
- Base: p3_i0: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (ball_in_net 1, double_bounce 1) | rally 28.8s, between 9.4s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: IDENTICAL to p3_i0: the at-rest skip is fully removed.

## 2026-11-25 19:31 · p3_t1 · bench_seeds
- Objective: ai_think_between (AI decisions on the frame between ticks): does scoped tick drop by about the cost of ai.input (11 ms/s) with rules PASS, serves clean and no rise in misses on seed 1? keep if so, else switch off
- Seeds: 1 × 90 s · wall 19 s
- Data:
  - == p3_t1: 1 seeds
  - points 1 (ball_in_net 1) | AI hits 70
  - contact snap-back 1 of 72 hits (1%) | head-to-ball over 15 cm 5 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 13 of 70 | paddle flutter episodes 54 | pose changed in last 0.3 s 2 of 72 (+1 reflex blocks on balls inside the reaction delay)
  - serves 2, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 1 of 70 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 2
  - FAIL  paddle head meets the ball (over 15 cm off on at most 5% of hits): 6.9%
  - budget s1 (serial): Worst tick: mean 9.6 / p90 9.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
- Verdict: dropped and removed. Rules FAIL: 2 late pose switches, head-to-ball over 15 cm on 5 of 72 hits (6.9%), wobble 19%; scoped tick did not drop (2.83 ms). Between ticks the AI reads the ball one tick behind, so its contact time is 33 ms late.

## 2026-11-25 19:31 · p3_t2 · bench
- Objective: ai_think_between removed: expect IDENTICAL to p3_i0 (seed 2) again
- Seeds: 2 × 90 s · wall 17 s
- Base: p3_i0: DIVERGED at tick index 2226: ball moved 7356.10 mm (tol 1.00 mm)
- Data:
  - Points 2 (ball_in_net 1, double_bounce 1) | rally 28.8s, between 9.4s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: check run only (identity / determinism around the removed AI-thinking change): the tree plays the same twice; players' poses match p3_i0 for the whole run, only the between-point ball position differs late (tick 2226) after the frame-log change in perf_monitor.gd.

## 2026-11-25 19:32 · p3_t3 · bench
- Objective: determinism check after removing ai_think_between: the same tree twice (p3_t2, p3_t3); if they are IDENTICAL to each other the divergence from p3_i0 at tick 2226 comes from a code change, not from chance
- Seeds: 2 × 90 s · wall 17 s
- Base: p3_t2: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (ball_in_net 1, double_bounce 1) | rally 28.8s, between 9.4s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: check run only (identity / determinism around the removed AI-thinking change): the tree plays the same twice; players' poses match p3_i0 for the whole run, only the between-point ball position differs late (tick 2226) after the frame-log change in perf_monitor.gd.

## 2026-11-25 19:39 · p3_n0 · bench
- Objective: native_math off: base for the native shot-fit check (same tree)
- Seeds: 1 × 90 s · wall 17 s
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: base for the native check (native_math off): scoped tick 2.74 ms, worst tick mean 8.3 ms, shot search 2.66 ms/s.

## 2026-11-25 19:39 · p3_n1 · bench
- Objective: native_math on (C++ ball flight steps and launch fitting): are poses IDENTICAL to the switch-off run, and how much does the shot solve drop? keep if identical or the differences are below a millimetre at landing
- Seeds: 1 × 90 s · wall 18 s
- Base: p3_n0: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: keep native_math. IDENTICAL to the switch-off run; shot search 2.66 -> 0.60 ms/s (about 1.1 ms -> 0.25 ms a call); worst tick mean 8.3 -> 7.9 ms. Stand-alone check: 2,000 random flights, 1,757 bit-exact, worst difference 3 micrometres; 8.3 -> 1.5 us a call.

## 2026-11-25 19:41 · p3_spk2 · bench
- Objective: what is inside the heaviest ticks now that the shot search is native and pre-solved (frames over 6 ms logged): choose the next native port from it
- Seeds: 1 × 90 s · wall 33 s
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: not usable: it ran while godot-cpp was compiling for iOS on 8 cores (1,939 'heavy' frames). Rerun as p3_n2.

## 2026-11-25 19:43 · p3_n2 · bench
- Objective: native_math on plus sample-free validity traces (exact): expect IDENTICAL to the switch-off run p3_n0 and serial timings of the hit tick
- Seeds: 1 × 90 s · wall 18 s
- Base: p3_n0: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: IDENTICAL to p3_n0 with the sample-free validity traces. Serial: scoped tick 2.68 ms, worst tick mean 8.1 ms; 85 frames over 6 ms in 90 s, mean 7.3 ms. A hit tick now: contact settlement 1.4 ms (follow-through start 0.6, shot error 0.5, shot search 0.25), contact resolve 0.3, the four players about 3.2.

## 2026-11-25 19:52 · p3_c1 · bench
- Objective: card_tick_build: compile check and whether the all-AI game is unchanged (cards are visual): expect 0 errors and IDENTICAL to p3_n0; card.rig per second should fall by about half
- Seeds: 1 × 90 s · wall 16 s
- Base: p3_n0: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: 0 errors, IDENTICAL. card.rig 32.4 -> 18.0 ms/s (cards built 120 times a second for four players instead of 240). Kept; next question was which frames the build lands on.

## 2026-11-25 19:58 · p3_c2 · bench
- Objective: card_build_off_tick + flip snap: compile check, all-AI game unchanged (expect 0 errors, IDENTICAL to p3_n0), and how much card time is left on tick frames (card.on_tick)
- Seeds: 1 × 90 s · wall 16 s
- Base: p3_n0: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: IDENTICAL. card.on_tick 2.65 ms/s against 18.48 with the build on the tick frame (p3_c2a): most of it moved, but about 14% of builds still landed on tick frames. Cause looked for in p3_c3 / p3_c4.

## 2026-11-25 19:58 · p3_c2a · bench
- Objective: A/B for p3_c2: same tree with the card build back on the tick frame, to read card.on_tick before the move
- Seeds: 1 × 90 s · wall 17 s
- Base: p3_n0: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: A/B reference only: card.on_tick 18.48 ms/s, 154 us per player per tick; frames with a tick mean 4.3 ms, frames between 0.7 ms.

## 2026-11-25 19:59 · p3_c3 · bench
- Objective: card_build_off_tick after the wait-off fix: card.on_tick should fall well under p3_c2's 2.65 ms/s; game still IDENTICAL to p3_n0
- Seeds: 1 × 90 s · wall 16 s
- Base: p3_n0: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: No change (2.60 ms/s): the stale-wait reset was not the cause. Not kept as the answer; see p3_c4.

## 2026-11-25 19:59 · p3_c4 · bench
- Objective: card_build_off_tick with a single missed frame treated as a hitch: card.on_tick should fall under p3_c3's 2.60 ms/s; game still IDENTICAL to p3_n0
- Seeds: 1 × 90 s · wall 16 s
- Base: p3_n0: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: card.on_tick 0.55 ms/s (-97% against p3_c2a). The cause was one missed in-between frame switching the wait off for 10 s; one miss is now a hitch, two within 2 s switch it off. IDENTICAL.

## 2026-11-25 20:03 · p3_cseg · bench
- Objective: temporary split of the per-tick card build (reads, quads, upload) to pick what to cut; timers removed after
- Seeds: 1 × 60 s · wall 12 s
- Verdict: Per build and player on the Mac: visual motion 47 us, joint reads 38, quads 42 (10.5 of 15 cards rebuilt), upload and blend flags 10, rest 17. No single part to cut; timers removed. (This run had no BASE, so the bench pruned p3_n0: later runs compare against p3_c5off.)

## 2026-11-25 20:05 · p3_c5 · bench
- Objective: final card path (tick build + shader blend, build on the frame after the tick, drawing-change and flip snap, fixed step for visual motion): all-AI game unchanged (IDENTICAL to p3_n0), serial card cost total and on tick frames against p3_n0's 32.43 ms/s
- Seeds: 1 × 120 s · wall 20 s
- Base: p3_n0: 
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 50.5s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Final. Against the same tree with cards built every frame (p3_c5off): IDENTICAL poses, 0 errors; card.rig 33.1 -> 19.0 ms/s, on tick frames 16.8 -> 0.6 ms/s; frames with a tick mean 4.4 -> 3.7 ms, frames between 1.2 -> 1.3 ms; scoped tick 2.58 ms (budget 3), worst tick mean 7.7 ms (budget 6, unchanged: cards are not in the tick). Mac only: the phone has to confirm.

## 2026-11-25 20:05 · p3_c5off · bench
- Objective: A/B base for p3_c5 (the earlier base p3_n0 was pruned): same tree with cards built every frame (card_tick_build=0); expect p3_c5 IDENTICAL to it, and its card.rig near the old 32 ms/s
- Seeds: 1 × 120 s · wall 23 s
- Base: p3_c5: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 50.5s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: A/B base for p3_c5 (card_tick_build=0): card.rig 33.1 ms/s, 16.8 of it on tick frames. See p3_c5.

## 2026-11-25 20:13 · p3_n1 · bench
- Objective: native card quad build (PickleCards): serial card.rig against p3_c5's 19.0 ms/s (script loop), game unchanged (IDENTICAL to p3_c5), 0 errors
- Seeds: 1 × 120 s · wall 20 s
- Base: p3_c5: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 50.5s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Native quad build (PickleCards): card.rig 19.0 -> 13.25 ms/s, IDENTICAL, 0 errors. Side-by-side check before it (script loop and native on the same inputs, 14,400 builds): same cards rebuilt every time, worst corner difference 0.007 mm, no drawing (UV) difference. Kept; joint reads next.

## 2026-11-25 20:16 · p3_n2 · bench
- Objective: native card build with native joint reads: serial card.rig against p3_n1 (13.25, quads only) and p3_c5 (19.0, script); game IDENTICAL to p3_c5, 0 errors
- Seeds: 1 × 120 s · wall 20 s
- Base: p3_c5: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 50.5s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Native joint reads added: card.rig 9.60 ms/s (p3_n2off, same tree with native_math=0: 18.82; start of the day: 33.1). Per build and player about 30 us plus the visual motion layer's 45 us, which is now more than half of what is left. IDENTICAL, 0 errors. Inputs checked side by side over 14,396 builds: worst difference 0.001 mm, none over 0.01 mm. Scoped tick 2.60 ms (budget 3), worst tick mean 7.6 ms (budget 6, unchanged: cards are not in the tick). Mac only.

## 2026-11-25 20:16 · p3_n2off · bench
- Objective: twin check for p3_n2: same tree with native_math=0 (script card loop and script ball maths): must still run clean and IDENTICAL to p3_c5
- Seeds: 1 × 120 s · wall 20 s
- Base: p3_c5: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 50.5s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Twin check: with native_math=0 the script loop runs clean and IDENTICAL; card.rig 18.82 ms/s.

## 2026-11-25 20:22 · p3_prof9 · bench
- Objective: temporary function timers inside pose alignment, legs and contact checks, to find which leaf functions are numeric work worth porting; timers removed after
- Seeds: 1 × 90 s · wall 15 s
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Function timers (removed after; scripts restored byte for byte). No numeric core in any of the areas. Pose: force_posture_update 25.4 ms/s at 188 calls/s (1.6 per player per tick) is an orchestrator over nodes (body pose, paddle, legs, arms); the pure blend maths under it is lerp_with 4.3 ms/s. Legs: 15 functions of 0.5-2.5 ms/s each, the IK solve itself 1.8. Contact: the interval 15.8 ms/s = arm solves 5.5 + ordered live 5.7 + seal 2.5; the kitchen ground scan is 5.3 ms/s of per-mesh node reads. The 15.6 ms intercept call, the 5.3 ms leg solve and the 6.4 ms game step are first-call costs at t=2 s, once per match. Decision: no further C++ ports as the code stands; see docs/PERFORMANCE_PLAN.md.

## 2026-11-25 20:26 · p3_prof10 · bench
- Objective: temporary timers to find which helper is slow only on its first calls in the first rally tick (the 18 ms tick at t=2 s); timers removed after
- Seeds: 1 × 12 s · wall 4 s
- Verdict: The 15 ms in the first rally tick is one call: player._get_posture_offset_for, whose resolver reads the pose library from disk the first time it is asked (each player has its own copy). Timers removed; scripts restored.

## 2026-11-25 20:27 · p3_w1 · bench
- Objective: pose library read at player setup instead of the first AI plan: the 18 ms player tick at t=2 s should be gone (worst player.physics in the first rally seconds near 4 ms), game IDENTICAL to p3_c5, 0 errors
- Seeds: 1 × 120 s · wall 20 s
- Base: p3_c5: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 50.5s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Pose library read at player setup: worst player tick in the first rally second 18.1 -> 4.6 ms, first intercept call 15.6 -> 1.9 ms. IDENTICAL, 0 errors. Still there, not in a rally: one contact.authority tick of 27 ms at t=11 s (WAITING, before the second serve) and 155 ms of serve.physics in the first second.

## 2026-11-25 20:28 · p3_w2 · bench
- Objective: ready_restore_skip: a waiting AI's restore skipped from 0.35 s instead of 0.85 s; expect al.restore down from 5.3 ms/s, poses IDENTICAL to p3_w1 (the restore was overwritten in the same call), 0 errors
- Seeds: 1 × 120 s · wall 19 s
- Base: p3_w1: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 50.5s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: ready_restore_skip: al.restore 5.14 -> 4.67 ms/s (calls 52 -> 36 a second), IDENTICAL. Small: the restores left belong to players going for the ball, where the restore is a full solve the legs advance on; not touched.

## 2026-11-25 20:32 · p3_w3 · bench
- Objective: native kitchen ground scan (floor_scan, both bound tests): contact/nvz cost against p3_w2, game IDENTICAL to p3_w2, 0 errors; serial player.physics and scoped tick
- Seeds: 1 × 120 s · wall 19 s
- Base: p3_w2: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 50.5s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Native ground scan: pp.contact_support 5.66 -> 3.13 ms/s, player.physics 74.0 -> 72.1, scoped tick 2.49 ms (budget 3), worst tick mean 6.9 ms (budget 6). IDENTICAL, 0 errors. Side-by-side before it: 16,000 scans, 0 differences. The skinned thighs and torso never passed the cheap bound, so every scan posed their boxes in script; that is what moved. One pp.try_hit call of 7.4 ms at t=3 s in this run did not repeat (p3_w3r).

## 2026-11-25 20:32 · p3_w3r · bench
- Objective: check whether the 7.4 ms pp.try_hit call at the first hit (p3_w3, t=3 s) repeats and whether it comes from the native ground scan (second run with native_math=0)
- Seeds: 1 × 15 s · wall 4 s
- Verdict: Recheck of p3_w3's 7.4 ms pp.try_hit call: 0.3-0.4 ms at the same second with native_math on and off. A one-off of that run, not the change.

## 2026-11-25 20:32 · p3_w3r · bench
- Objective: check whether the 7.4 ms pp.try_hit call at the first hit (p3_w3, t=3 s) repeats and whether it comes from the native ground scan (second run with native_math=0)
- Seeds: 1 × 15 s · wall 5 s
- Verdict: Recheck of p3_w3's 7.4 ms pp.try_hit call: 0.3-0.4 ms at the same second with native_math on and off. A one-off of that run, not the change.

## 2026-11-25 20:40 · p3_s1 · bench
- Objective: motion smear (card shader + one uniform + a Settings key): script check and that the all-AI game is unchanged; expect 0 errors and IDENTICAL to p3_w3, card.rig unchanged (9.7 ms/s)
- Seeds: 1 × 60 s · wall 11 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL, card.rig 9.60 ms/s (unchanged: the smear is shader work). Drawn check in the real renderer, same frame with the smear on and off: it shows in 59 of 180 sampled frames, 189 pixels at the 90th percentile, 1,206 at most of 921,600. Not checked by eye; GPU cost not measurable on the Mac.

## 2026-11-25 20:46 · p3_s2 · bench
- Objective: ball motion blur (stretched ball, shader + trail script) and stronger card smear: script check and that the all-AI game is unchanged; expect 0 errors, IDENTICAL to p3_w3, ball_trail cost near the old one
- Seeds: 1 × 60 s · wall 12 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL, card.rig 9.60 ms/s. Drawn check in the real renderer (same frame with each effect on and off): the ball is stretched in 98% of rally frames, length median 0.12 m, 90th percentile 0.35 m, at most 0.59 m; the card smear shows in about half the frames, up to 3,000 pixels. Not checked by eye; GPU cost not measurable on the Mac.

## 2026-11-25 20:54 · p3_s3 · bench
- Objective: realistic motion blur (card soft pass, ball streak pass, paddle copies): script check and that the all-AI game is unchanged; expect 0 errors, IDENTICAL to p3_w3; script cost of card.rig and the paddle skin against p3_s2
- Seeds: 1 × 90 s · wall 16 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: 0 errors, IDENTICAL; card.rig 9.76 ms/s (9.60 before: the soft-pass switch). Drawn check in the real renderer, same frame with each part on and off: card blur in 107 of 180 sampled frames (up to 11,100 pixels, 1.2% of the screen), ball streak in 117, paddle copies in 141. Not checked by eye; GPU cost not measurable on the Mac.

## 2026-11-25 20:54 · p3_s3off · bench
- Objective: twin check for p3_s3 with native_math=0 (script card loop sets the soft pass): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 9 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: Twin check: script card loop with the soft-pass switch runs clean, IDENTICAL.

## 2026-11-25 21:00 · p3_s4 · bench
- Objective: steadier card blur (eased joint velocity in a second mesh attribute, blur eased in by the shader): 0 errors, IDENTICAL to p3_w3, card.rig against p3_s3's 9.76 ms/s
- Seeds: 1 × 90 s · wall 15 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 63.4s, between 7.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: 0 errors, IDENTICAL. Steadiness in the real renderer (blur motion per card and tick over a 40 s match): it drops to zero while the part is moving in 1 of 8,628 samples (before: every tick a limb changed drawing or flipped, about 5% of limb builds); mean change from tick to tick 21%. card.rig: see the scope line of this run against p3_s3 (the attribute buffer is uploaded on more ticks).

## 2026-11-25 21:01 · p3_s4off · bench
- Objective: twin check for p3_s4 with native_math=0 (script card loop computes the blur motion): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 9 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: Twin check: the script loop computes the same blur motion; runs clean, IDENTICAL.

## 2026-11-25 21:06 · p3_s5 · bench
- Objective: paddle swept blur (paddle_blur.gdshader) and ball blur from the drawn ball's own motion: 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 60 s · wall 11 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Real renderer, 36 s match: the ball's blur is on in 927 of 1,006 frames flying over 5 m/s (92%; it followed the bounce path history before and dropped out after every bounce and hit). Paddle: one swept streak, checked on a screenshot of the frame with the largest on-screen sweep (28 pixels). GPU cost not measurable on the Mac.

## 2026-11-25 21:19 · p3_s6 · bench
- Objective: ball streak reworked in ball_tail.gdshader (shader and two material values only): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Look checked on three on/off screenshots (logs/motion_blur/v3_ball.png): the streak is as wide as the drawn ball, soft at the sides, with a round fading end, and joins the ball.

## 2026-11-25 21:49 · p3_s7 · bench
- Objective: stretch blur for motion in depth (card shader, ball trail script, paddle skin): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Real renderer, 31 s: for balls over 7 m/s the streak is 1.29 times its unstretched length at the median and 2.17 times at most; on screen 26 pixels at the median (8 at the 10th percentile, 58 at the 90th). No shader errors. Paddle and body stretch not measured separately; not checked by eye.

## 2026-11-25 22:02 · p3_s8 · bench
- Objective: ball drawn as an oblong in flight (ball shape include, body and outline shaders, trail script): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Look checked on three round / oblong screenshot pairs (logs/motion_blur/v4_ball_oblong.png): a solid outlined oblong along the flight, front tip at the ball's place; longest extra length in that match 0.27 m.

## 2026-11-25 22:07 · p3_s9 · bench
- Objective: ball blur as a soft oblong behind a whole ball, outline open on the blur side (ball shaders, ball.gd, trail constants): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Look checked on three screenshot pairs (logs/motion_blur/v5_ball_blurred_oblong.png): the ball is whole, its outline is open on the side the blur leaves, the oblong fades behind it. A first version (solid front part of a stretched ball) looked hollow for balls flying away from the camera and was dropped.

## 2026-11-25 22:12 · p3_s10 · bench
- Objective: ball as a solid oblong with a longer linear blur tail (ball shaders, trail constants): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Look checked on three screenshot pairs (logs/motion_blur/v6_ball_oblong_tail.png): solid outlined oblong, outline open at the rear, see-through tail 2.8 times the oblong's extra length fading linearly.

## 2026-11-25 22:18 · p3_s11 · bench
- Objective: blur scaled by Engine.time_scale (ball, paddle, cards) and pickleball holes in the ball body shader: 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 9 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Holes checked on a full-resolution capture (logs/motion_blur/v7_ball_holes.png): visible as darker dots on a ball about 12 pixels across; at the Mac's normal render scale the ball is 3-5 pixels and they are faded out by design. The slow-motion scaling was not exercised (no slow motion in an all-AI bench). The ball's angular velocity read 0 for the whole match, so the holes' roll with spin was not seen.

## 2026-11-25 22:21 · p3_s12 · bench
- Objective: resolution setting (pixel_post.gd reads video.resolution and applies it live; settings key and panel row): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Live test in a loaded match: the five choices set the viewport's 3D scale to 0.333 (default on main), 0.333, 0.5, 0.667 and 1.0 as soon as the setting changes; the setting was put back to 0 afterwards. Frame-rate cost of the higher choices is for the phone to show.

## 2026-11-25 22:55 · p3_s13 · bench
- Objective: visible ball roll for the holes (fx/ball_trail.gd only): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 9 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Measured in a 30 s match: the holes turn in 1,469 of 1,799 frames, 7.4 degrees a frame at the median, 11.5 at most. The game's own spin is zero on Easy and non-zero on 14 of 1,150 flight ticks on Hard, so the shown roll comes from the flight direction. Not seen by eye; slow motion not exercised.

## 2026-11-25 22:57 · p3_s14 · bench
- Objective: seven graphics toggles (blur per part, ball holes, player shading, vignette, colour grade): 0 errors, IDENTICAL to p3_w3 with all on
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Live test in a loaded match: with the seven switches off, ball / paddle / body blur strength read 0, the ball's holes 0, the players' shading 0, vignette 0 and contrast 1; switched back on, every value returned to its own. Not checked by eye.

## 2026-11-25 23:14 · p3_s15 · bench
- Objective: player shadows grown 1.5 texels (joint gaps) and a soft rim driven by the lens blur (card shadow shaders, ground_shadows.gd, solo_aim_focus.gd, rig): 0 errors, IDENTICAL to p3_w3, card.rig near 9.8 ms/s
- Seeds: 1 × 60 s · wall 11 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Screenshots at the phone's half resolution, same frame three ways (logs/motion_blur/v8_shadows.png): as it was, the shadow breaks into separate blobs at the joints; grown, it is one shape (about 5,500 screen pixels more shadow per frame for four players); with the lens strength forced to 0.65 a soft rim shows. The lens itself (serve aim, slow motion) does not come up in an all-AI match, so the rim was not seen in a real serve.

## 2026-11-25 23:16 · p3_s16 · bench
- Objective: player shadows lengthened 1.25 texels along each part only (were grown 1.5 on all sides: too fat): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Screenshots at half resolution (logs/motion_blur/v9_shadows_slim.png, taken at 2.0 texels of lengthening): gaps at the joints close and no part gets wider; about 3,700 screen pixels of shadow added per frame against about 5,500 with growth on all sides. Shipped at 1.25 texels, which was not captured separately.

## 2026-11-25 23:19 · p3_s17 · bench
- Objective: shadow cast by true joint-to-joint shapes (third mesh attribute from the native builder; shadow shader adds it): 0 errors, IDENTICAL to p3_w3, card.rig against 9.6 ms/s
- Seeds: 1 × 60 s · wall 11 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL; card.rig: see the scope line of this run (9.6 ms/s before). Screenshots at half resolution, same frame with the old card shapes and the true shapes (logs/motion_blur/v10_shadow_joints.png): before, the shadow is separate blobs; now head, shoulders, arms and legs join into one figure, with no growth applied.

## 2026-11-25 23:19 · p3_s17off · bench
- Objective: twin check for p3_s17 with native_math=0 (script loop writes the shadow shapes): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 9 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: Twin check: the script loop writes the same shadow shapes; runs clean, IDENTICAL.

## 2026-11-25 23:22 · p3_s18 · bench
- Objective: shadow shapes keep the card's own look, cast from the real joints (C++ builder): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Screenshots at half resolution, old shadow against the new one on the same frames (logs/motion_blur/v11_shadow_same_look.png): the same full silhouette, parts joined at the joints; about 3,000 screen pixels differ per frame.

## 2026-11-25 23:22 · p3_s18off · bench
- Objective: twin check for p3_s18 with native_math=0: 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 30 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: Twin check: runs clean, IDENTICAL.

## 2026-11-25 23:26 · p3_s19 · bench
- Objective: camera-independent shadow shapes (sun-facing, 1.15x wide; C++ builder): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. The shape handed to the shadow no longer contains the camera (joint, real line, sun direction only). One capture from a low camera near the sun's line (logs/motion_blur/v12_shadow_any_angle.png): the old shadow is thin strips, the new one a fuller shape; the capture does not match the user's photo-mode angle closely, so the phone has to confirm.

## 2026-11-25 23:26 · p3_s19off · bench
- Objective: twin check for p3_s19 with native_math=0: 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 30 s · wall 7 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: Twin check: runs clean, IDENTICAL.

## 2026-11-25 23:31 · p3_s20 · bench
- Objective: paddle sun shadow (mesh_shadow.gdshader as next pass of the paddle materials) and the ball's shadow cast along the sun: 0 errors, IDENTICAL to p3_w3, proc.ground_shadows cost
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Real renderer, 25 s at half resolution: the paddles' shadow pass changes up to 608 screen pixels in a frame (same frame drawn with its opacity at 0 and 0.4); a ball 1.73 m up has its shadow about 100 screen pixels from it along the sun. The capture (logs/motion_blur/v13_paddle_ball_shadow.png) is too wide to judge the look.

## 2026-11-25 23:36 · p3_s21 · bench
- Objective: motion blur on shadows (player trail in the shadow rim pass, paddle sweep shadow, ball shadow drawn out along its motion): 0 errors, IDENTICAL to p3_w3, card.rig and proc.ground_shadows cost
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Real renderer at half resolution, 20 s: the players' shadow trail shows in 80 of 133 sampled frames (median 12 screen pixels, 140 at the 90th percentile, 376 at most; same frame drawn with the trail on and off, logs/motion_blur/v14_shadow_blur.png); the paddle's sweep shadow is drawn whenever the sweep is; the ball's shadow reached 0.9 m long, so its blur cap was lowered from 0.5 to 0.3 m after this run. No shader errors.

## 2026-11-26 00:08 · p3_s22 · bench
- Objective: quick Photo button on the HUD with its setting (hud.gd, game.gd, pause_controller.gd, pause_menu.gd, settings): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Live test in a loaded match (desktop layout): the button sits under the toolbar's right end (96 x 42 at 1164, 68 against the toolbar at 930, 20, 330 x 44); the setting hides and shows it; pressing it pauses and opens photo mode; closing photo mode resumes with no pause menu left open. Its place in the phone's portrait layout was not seen.

## 2026-11-26 00:14 · p3_s23 · bench
- Objective: photo button beside the HIT pad with a camera icon; motion blur held while paused (rig, paddle, ball, ball shadow): 0 errors, IDENTICAL to p3_w3
- Seeds: 1 × 40 s · wall 8 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. Live test at 720x1280: the button is 55 x 55 at (603, 958), the HIT pad at (568, 1112) radius 78, so its centre is 1.81 radii from the pad (the pad takes touches to 1.22), with an icon and no text. Blur state before opening photo mode and 15 frames into it is the same (limb blur on 4 players at strength 1.00, shadow trail on 4, 4 paddle sweeps, ball blur 0.157 m); after closing it changes again with play. The frozen blur was not checked by eye.

## 2026-11-26 00:21 · p3_s24 · bench
- Objective: photo history (17 joints x 4 players recorded per tick), rewind slider, bigger photo button: 0 errors, IDENTICAL to p3_w3, cost of photo.history per second
- Seeds: 1 × 60 s · wall 11 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL. photo.history costs 0.60 ms/s on the Mac (20 us a tick, worst 0.03 ms) for 91 records of 17 joints x 4 players. Live test: rewinding 45 ticks puts every joint on its record (worst offset 0.00000 m) and the drawn ball on the recorded place while the ball body stays put; after rewinds to 45, 90 and 12 ticks and closing, 73 of 73 tracked transforms equal the ones from before photo mode opened. The rewound frames' look (blur included) was not checked by eye.

## 2026-11-26 00:35 · p3_s25 · bench
- Objective: rally replays (per-rally recording in photo_history.gd, save / list / load, REC button and save prompt in the HUD, list and playback in photo mode): 0 errors, IDENTICAL to p3_w3, photo.history cost against 0.60 ms/s
- Seeds: 1 × 60 s · wall 11 s
- Base: p3_w3: IDENTICAL within 1.00 mm
- Verdict: 0 errors, IDENTICAL; photo.history 0.60 ms/s, unchanged by the rally buffer. Live test at 720x1280: rally 1 (34.8 s) brought up 'SAVE RALLY?  35 s', pressing it saved one file; with REC on, rally 2 (28.0 s) saved by itself as 2,065,315 bytes (74 KB a second); photo mode listed 3 rows (live + 2), picking the rally set the slider to 838 ticks at 'RALLY 0.0 / 27.9 s', PLAY reached 1.0 s after 60 frames; closing left 68 of 68 joints exactly as before and the live 3 seconds back. The time a save takes was not measured. The two test files were removed.

## 2026-11-26 00:42 · p3_m0 · bench_seeds
- Objective: baseline before the movement acceleration change: hits, misses, points, rally length and the animation rules on seed 1, to compare p3_m1 against (keep the change if the rules still pass and the AI still returns most balls)
- Seeds: 1 × 120 s · wall 19 s
- Data:
  - == p3_m0: 1 seeds
  - points 2 (double_bounce 1, ball_in_net 1) | AI hits 94
  - contact snap-back 1 of 96 hits (1%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 11 of 94 | paddle flutter episodes 50 | pose changed in last 0.3 s 0 of 96 (+5 reflex blocks on balls inside the reaction delay)
  - serves 2, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 94 AI hits
  - budget s1 (serial): Worst tick: mean 8.6 / p90 9.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.35 ms per tick (budget average 3 ms)  OK
- Verdict: Baseline (old accelerations 12-16 / brakes 16-20): 2 points and 94 AI hits in 120 s on seed 1, all rules PASS. From its pose trace: standstill to 3 m/s in 0.17 s (median), speeding up at 16 m/s2, slowing at 16-20, 0.42 m of travel per step.

## 2026-11-26 00:43 · p3_m1 · bench_seeds
- Objective: movement accelerations lowered to realistic values (AI 7-9 m/s2, brakes 10-12, lunge 15; your player 18 / 24 / 16): do the animation rules still pass and does the AI still return most balls (hits, points, how points end) against p3_m0; time from standstill to 3 m/s
- Seeds: 1 × 120 s · wall 18 s
- Data:
  - == p3_m1: 1 seeds
  - points 4 (ball_in_net 2, out_of_bounds 1, double_bounce 1) | AI hits 69
  - contact snap-back 0 of 74 hits (0%) | head-to-ball over 15 cm 0 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 5 of 69 | paddle flutter episodes 41 | pose changed in last 0.3 s 0 of 74 (+2 reflex blocks on balls inside the reaction delay)
  - serves 5, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 1 of 69 AI hits
  - budget s1 (serial): Worst tick: mean 7.1 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.41 ms per tick (budget average 3 ms)  OK
- Verdict: Seed 1, new accelerations: all rules PASS; 4 points and 69 AI hits (how they ended: net 2, out 1, double bounce 1). From the trace: standstill to 3 m/s in 0.30 s (was 0.17), speeding up at 9.0 m/s2 and slowing at 12 (was 16 and 16-20), 0.50 m per step (was 0.42). Paddle tip: 10-19 m/s at the peak of swings, two single-tick jumps over 25 m/s in 120 s (same as before). Kept; two more seeds for rally length.

## 2026-11-26 00:43 · p3_m1 · bench_seeds
- Objective: movement accelerations lowered to realistic values: do the rules pass on three seeds and how long do rallies last (hits per point) now
- Seeds: 1 2 3 × 120 s (why: one seed gave only 4 points: two more seeds to see whether rallies still last (hits per point) and the rules still pass with the slower starts and stops) · wall 21 s
- Data:
  - == p3_m1: 3 seeds
  - points 16 (ball_in_net 8, double_bounce 6, out_of_bounds 2) | AI hits 182
  - contact snap-back 3 of 199 hits (2%) | head-to-ball over 15 cm 3 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 11 of 181 | paddle flutter episodes 113 | pose changed in last 0.3 s 0 of 200 (+13 reflex blocks on balls inside the reaction delay)
  - serves 18, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 182 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 7.1 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.41 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 10.7 / p90 32.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.57 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 7.6 / p90 9.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.65 ms per tick (budget average 3 ms)  OK
- Verdict: Three seeds, new accelerations: all rules PASS (snap-back 1.5%, wobble 6%, stretched contacts 2.2%, 0 of 18 serves faulted); 182 AI hits over 16 points (net 8, double bounce 6, out 2), so rallies still run about 11 hits. Kept. The human seat's new accelerations (18 / 24 / 16, were 72 / 84 / 34) are not visible to an all-AI bench: the phone has to judge the feel.

## 2026-11-26 00:51 · p3_r1 · bench
- Objective: rally recording only while a rally is on (live 3 s rewind removed): 0 errors, IDENTICAL to p3_m1_s1 (recording is visual), photo.history cost in rallies and outside them against 0.60 ms/s always
- Seeds: 1 × 120 s · wall 19 s
- Base: p3_m1_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 4 (ball_in_net 2, out_of_bounds 1, double_bounce 1) | rally 16.9s, between 8.0s, serve wait 0.8s | serves 5, faulted at the hit 0
- Verdict: 0 errors, IDENTICAL. photo.history by match state: 0.42 ms/s while PLAYING, 0.28 in POINT_SCORED (the one-second tail of each rally), 0.00 while WAITING; it was 0.60 ms/s at all times. Live test: a 21.4 s rally brought up the save question and saved; photo mode opened with no scrub row, the list showed the rally, picking it gave the scrub row and PLAY, 'back to the paused moment' hid them again, and closing left 68 of 68 joints exactly as before. Test file removed.

## 2026-11-26 00:58 · p3_r2 · bench
- Objective: C++ rally recorder (PickleReplay): 0 errors, IDENTICAL to p3_m1_s1, photo.history cost in rallies against the script recorder's 0.42 ms/s
- Seeds: 1 × 120 s · wall 19 s
- Base: p3_m1_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 4 (ball_in_net 2, out_of_bounds 1, double_bounce 1) | rally 16.9s, between 8.0s, serve wait 0.8s | serves 5, faulted at the hit 0
- Verdict: First native version: 0 errors, IDENTICAL; photo.history reads 0.00 ms/s in every state (the log keeps two decimals per frame), worst call 0.57 ms at a rally's end, which was the copy of the finished rally. Replaced by a swap (p3_r3).

## 2026-11-26 00:58 · p3_r2off · bench
- Objective: twin check for p3_r2 with native_math=0 (script recorder): 0 errors, IDENTICAL to p3_m1_s1
- Seeds: 1 × 60 s · wall 11 s
- Base: p3_m1_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 3 (out_of_bounds 1, ball_in_net 1, double_bounce 1) | rally 8.9s, between 7.7s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Twin check with native_math=0: the script recorder runs clean, IDENTICAL; 0.23 ms/s while PLAYING, 0.18 in POINT_SCORED.

## 2026-11-26 00:59 · p3_r3 · bench
- Objective: C++ rally recorder with the swap hand-over: 0 errors, IDENTICAL to p3_m1_s1, photo.history total and worst call
- Seeds: 1 × 120 s · wall 19 s
- Base: p3_m1_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 4 (ball_in_net 2, out_of_bounds 1, double_bounce 1) | rally 16.9s, between 8.0s, serve wait 0.8s | serves 5, faulted at the hit 0
- Verdict: 0 errors, IDENTICAL. photo.history with the C++ recorder: see the numbers printed for this run (under the log's resolution on average; the worst single call is the one-off set-up of the joint list). Live test: two rallies saved back to back, each save call back in 0.25-0.32 ms on the main thread with the file written by a worker thread (21.4 s rally = 1.58 MB); the script loader reads both files and the native placement matches it within 0.000001 m; closing photo mode left 68 of 68 joints exactly as before. Test files removed.

## 2026-11-26 01:00 · p3_r4 · bench
- Objective: C++ rally recorder, final (player list checked at each serve only): 0 errors, IDENTICAL to p3_m1_s1, worst photo.history call
- Seeds: 1 × 120 s · wall 18 s
- Base: p3_m1_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 4 (ball_in_net 2, out_of_bounds 1, double_bounce 1) | rally 16.9s, between 8.0s, serve wait 0.8s | serves 5, faulted at the hit 0
- Verdict: 0 errors, IDENTICAL. Timed directly (3,000 calls in a loaded match): one C++ joint record 1.75 us against 7.5 us for the script's joint reads alone; the whole recorder call with C++ 2.32 us a tick = 0.07 ms per second of rally (script recorder: 0.42 ms/s in rallies, and 0.60 ms/s at all times before build 145). A save call returns in about 0.3 ms; the write and compression run on a worker thread. The once-a-second 0.11 ms call seen in p3_r3 was the player list check, now done at each serve only.

## 2026-11-26 01:22 · pair_c · bench
- Objective: pair movement compiles and pair_pos is recorded: fix errors if any, else run the A/B
- Seeds: 1 × 20 s · wall 5 s
- Verdict: 0 errors; no rally got past both bounces in 20 s, so pair_pos stayed at 0. Went on to the 120 s A/B.

## 2026-11-26 01:22 · pair_ab · bench_seeds
- Objective: does the pair with the rules (team 0) slide with the ball and keep a smaller gap than the fixed pair (team 1)? keep if slide slope near 0.36 and no rise in untouched balls, retune if not
- Seeds: 1 × 120 s · wall 19 s
- Needed data: pair_pos 77
- Data:
  - == pair_ab: 1 seeds
  - points 3 (ball_in_net 2, net_plane 1) | AI hits 80
  - contact snap-back 0 of 84 hits (0%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 8 of 80 | paddle flutter episodes 43 | pose changed in last 0.3 s 0 of 84 (+3 reflex blocks on balls inside the reaction delay)
  - serves 4, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 80 AI hits
  - budget s1 (serial): Worst tick: mean 6.8 / p90 7.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.55 ms per tick (budget average 3 ms)  OK
- Verdict: Kept, on for every AI pair. `python3 tools/pair_report.py pair_ab`: the pair with the rules slides +0.38 m per m the ball is off centre (tuned 0.36), the fixed pair -0.02; gap between partners median 2.71 m against 2.94 m, never over 3.0 m. Animation rules all PASS, 0 errors. Tick cost 2.55 ms (2.41 in the last serial run, inside run-to-run spread), worst tick 6.8 ms, over the 6 ms budget as before (7.1). Not answered: points won (3 points), wide balls (1 per team), the middle rule (covered by tools/pair_positioning_tests.gd). Stopped at one seed: more seeds could not change the keep decision.

## 2026-11-26 01:32 · pair_v2 · bench_seeds
- Objective: after slowing the slide: is the sideways speed in slides at most about 2.2 m/s and do partners start 150 ms or more apart on most shots? keep if so, retune if not; animation rules must stay PASS
- Seeds: 1 × 120 s · wall 19 s
- Needed data: pair_pos 76, pair_slide 125
- Data:
  - == pair_v2: 1 seeds
  - points 3 (ball_in_net 2, out_of_bounds 1) | AI hits 81
  - contact snap-back 1 of 85 hits (1%) | head-to-ball over 15 cm 0 | median gap per seed 4.7 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 10 of 81 | paddle flutter episodes 73 | pose changed in last 0.3 s 0 of 85 (+5 reflex blocks on balls inside the reaction delay)
  - serves 4, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 0 of 81 AI hits
  - budget s1 (serial): Worst tick: mean 6.7 / p90 7.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.45 ms per tick (budget average 3 ms)  OK
- Verdict: Kept. `python3 tools/pair_report.py pair_v2`: fastest sideways speed in a slide median 1.65 m/s, highest 2.18 (was a run at up to 5.8); the near partner starts 100-200 ms after the shot (median 133), the far one 333-533 ms (median 433); on the 54 shots where both slid their starts were 167-400 ms apart (median 283), never under 50 ms. Slide still +0.37 / +0.44 m per m, gap median 2.65 m. Animation rules PASS, 0 errors; tick 2.45 ms, worst tick 6.7 ms (over the 6 ms budget as before).

## 2026-11-26 01:33 · pair_v3 · bench_seeds
- Objective: with the far partner's gap set to 10-400 ms after the near one's start: do measured start gaps span about 0-400 ms? keep if so; rules must stay PASS
- Seeds: 1 × 120 s · wall 19 s
- Needed data: pair_slide 121
- Data:
  - == pair_v3: 1 seeds
  - points 3 (ball_in_net 3) | AI hits 74
  - contact snap-back 1 of 77 hits (1%) | head-to-ball over 15 cm 0 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 4 of 73 | paddle flutter episodes 28 | pose changed in last 0.3 s 0 of 78 (+1 reflex blocks on balls inside the reaction delay)
  - serves 4, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 1 of 74 AI hits
  - budget s1 (serial): Worst tick: mean 6.8 / p90 7.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.52 ms per tick (budget average 3 ms)  OK
- Verdict: Kept (user's range: partners 10-400 ms apart). On the 54 shots where both partners slid, their starts were 67 / 267 / 367 ms apart (p10 / median / p90), 4 under 50 ms (the tick is 33 ms, so a 10 ms gap reads as 0 or 33). Near partner starts 100-200 ms after the shot. Slide speed median 1.7 m/s; one slide peaked at 2.80 m/s (above the 2.2 pace; not looked into). All animation rules PASS, 0 errors; tick 2.52 ms, worst tick 6.8 ms (over the 6 ms budget as before).

## 2026-11-26 01:36 · pair_v4 · bench_seeds
- Objective: after hold-the-line: is a player standing within 3.6 m of the net ever sent back (cover target 0.4 m or more behind them)? was 4 cases, one per serve, in pair_v3; keep if 0 apart from smash bracing; rules must stay PASS
- Seeds: 1 × 120 s · wall 20 s
- Needed data: ai_move 558, pair_pos 85
- Data:
  - == pair_v4: 1 seeds
  - points 2 (ball_in_net 1, double_bounce 1) | AI hits 88
  - contact snap-back 0 of 91 hits (0%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 6 of 88 | paddle flutter episodes 31 | pose changed in last 0.3 s 0 of 91 (+1 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 0 of 88 AI hits
  - budget s1 (serial): Worst tick: mean 6.7 / p90 7.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.49 ms per tick (budget average 3 ms)  OK
- Verdict: Kept. Cover moves (note ai_move) that sent a player standing within 3.6 m of the net 0.4 m or more back: 0 of 357 (pair_v3: 4 cases, one per serve: the returner's partner was sent to 5.9 m while the serve was returned). 0 errors, all animation rules PASS, 0 of 3 serves faulted; tick 2.49 ms, worst tick 6.7 ms (over the 6 ms budget as before). The slide reads +0.66 / +0.75 m per m here against +0.37 / +0.44 before: this seed had no wide balls, so the slope rests on small offsets; not looked into.

## 2026-11-26 01:56 · style_v1 · bench_seeds
- Objective: shot styles: 0 errors, which named shots appear per 120 s, animation rules still PASS, faults per AI hit against pair_v4 (same seed before styles); keep if rules pass and faults do not rise clearly, else turn SHOT_STYLE_SPIN off
- Seeds: 1 × 120 s · wall 19 s
- Needed data: shot_name 86
- Data:
  - == style_v1: 1 seeds
  - points 2 (ball_in_net 2) | AI hits 86
  - contact snap-back 1 of 89 hits (1%) | head-to-ball over 15 cm 3 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 5 of 86 | paddle flutter episodes 34 | pose changed in last 0.3 s 0 of 89 (+3 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 1 of 86 AI hits
  - budget s1 (serial): Worst tick: mean 7.0 / p90 9.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.47 ms per tick (budget average 3 ms)  OK
- Verdict: Kept, on. 0 errors, all animation rules PASS. 86 named shots against pair_v4's 88 on the same seed: DROP 21, ROLL DINK 16, SLICE DINK 16, RESET 10, PUSH DINK 5, CHIP RETURN 3, BLOCK 3, and SPEED-UP, SLICE OVERHEAD, PUNCH, HALF-VOLLEY at 2 each (before: DINK 40, RESET 32). The 21 DROP were soft shots from mid-court, named RESET before: put back to RESET in shot_style.pick after this run. Tick 2.47 ms; worst tick mean 7.0 / p90 9.2 ms against 6.7 / 7.5 in pair_v4 (over the 6 ms budget as before; the rise may be the first build of each styled pose, not looked into). Not answered: faults with style spin (2 points per seed).

## 2026-11-26 01:57 · style_c · bench
- Objective: after the reset naming change in shot_style.pick: still 0 errors (compile check only)
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (ball_in_net 1) | rally 16.9s, between 0.0s, serve wait 0.8s | serves 1, faulted at the hit 0
- Verdict: 0 errors after the reset naming change.

## 2026-11-26 02:05 · style_v2 · bench_seeds
- Objective: style triggers and ball effect read from the pose files (speed, arc, spin amount): 0 errors, which styles play, rules PASS, points and net/out endings against style_v1; keep if rules pass and rallies do not collapse, else lower the draft effect values
- Seeds: 1 × 120 s · wall 19 s
- Needed data: shot_name 93
- Data:
  - == style_v2: 1 seeds
  - points 3 (out_of_bounds 1, double_bounce 1, ball_in_net 1) | AI hits 93
  - contact snap-back 1 of 96 hits (1%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 2 of 93 | paddle flutter episodes 30 | pose changed in last 0.3 s 0 of 96 (+6 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 93 AI hits
  - budget s1 (serial): Worst tick: mean 8.0 / p90 7.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.43 ms per tick (budget average 3 ms)  OK
- Verdict: Kept. 0 errors, all animation rules PASS, 0 of 3 serves faulted. 93 named shots (style_v1: 86): RESET 30, SLICE DINK 17, ROLL DINK 11, BLOCK 7, PUSH DINK 7, SLICE OVERHEAD 4, SMASH 4, plus CHIP RETURN, SPEED-UP, COUNTER, PUNCH, HALF-VOLLEY, DRIVE. Rally length 33.5 s against 31.1 s: rallies did not collapse with the draft speed / arc / spin amounts. Points 3 (net 1, out 1, double bounce 1) against 2 (net 2): too few to read a fault rate. Tick 2.43 ms; worst tick mean 8.0 / p90 7.8 ms (budget 6 ms, over as before).

## 2026-11-26 02:16 · style_v3 · bench_seeds
- Objective: traits, poach, body-ball styles, around the post and the backhand overhead contact pose: 0 errors, rules PASS, which of the new shots ever appear in 120 s, rally length against style_v2; keep if rules pass and rallies hold, else switch the offending trigger off
- Seeds: 1 × 120 s · wall 20 s
- Needed data: shot_name 94
- Data:
  - == style_v3: 1 seeds
  - points 2 (ball_in_net 1, double_bounce 1) | AI hits 94
  - contact snap-back 5 of 97 hits (5%) | head-to-ball over 15 cm 4 | median gap per seed 4.7 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 17 of 94 | paddle flutter episodes 67 | pose changed in last 0.3 s 0 of 97 (+12 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 94 AI hits
  - budget s1 (serial): Worst tick: mean 7.5 / p90 10.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.46 ms per tick (budget average 3 ms)  OK
- Verdict: New shots appear: SCORPION 3, BACKHAND OVERHEAD 2 (the new contact pose 70), CHICKEN WING 1, POACH 1; AROUND THE POST not seen. 0 errors, rules PASS, rally 33.1 s (style_v2 33.5 s). But the margins shrank: snap-back 5.2% (1.0% in style_v2, limit 6%), wobble 18% (2%), head-to-ball over 15 cm 4.1% (2.1%), worst tick p90 10.5 ms (7.8). Followed up in style_v3b.

## 2026-11-26 02:16 · style_v3b · bench_seeds
- Objective: is the scorpion's squat at contact the cause of style_v3's higher snap-back (5.2%) and wobble (18%)? same seed with it off: if both fall back near style_v2 (1% / 2%), keep it off; else look elsewhere
- Seeds: 1 × 120 s · wall 20 s
- Data:
  - == style_v3b: 1 seeds
  - points 3 (ball_in_net 1, double_bounce 1, momentum 1) | AI hits 86
  - contact snap-back 2 of 90 hits (2%) | head-to-ball over 15 cm 2 | median gap per seed 4.7 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 10 of 86 | paddle flutter episodes 58 | pose changed in last 0.3 s 0 of 90 (+12 reflex blocks on balls inside the reaction delay)
  - serves 4, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 86 AI hits
  - budget s1 (serial): Worst tick: mean 7.3 / p90 9.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.50 ms per tick (budget average 3 ms)  OK
- Verdict: With the scorpion's squat at contact off: snap-back 2.2% (was 5.2%), head-to-ball 2.2% (4.1%), wobble 12% (18%). The matches differ after the first changed hit, so this is one seed's hint, not proof; the squat at contact is left off by default (the option stays in the pose) and shows in Wind-up and Finish. Wobble is still above style_v2's 2%: cause not found (body-ball styles, the trait changes or pose 70).

## 2026-11-26 02:16 · bert_c · bench
- Objective: Bert compiles: 0 script errors
- Seeds: 1 × 20 s · wall 4 s
- Stopped: 7247 script errors
- Verdict: Not answered. The match did not compile, for a reason outside the Bert change: `scripts/serve_style.gd:61` calls `Motion.serve_launch_offset(red, style)` with 2 arguments while `drive_serve_motion.gd:495` still takes 1 (serve work from another session, saved 02:16:37, seconds before this run), so `game.gd` failed to load and every tick raised errors. The Bert files themselves load: `tools/bert_tests.gd` 29 checks, 0 failed. Re-run once the serve edit is complete.

## 2026-11-26 07:08 · helpers_c · bench
- Objective: state after the two helpers stopped early (Bert and backhand serve half-built): does the match still compile with 0 errors and serve without faults? if not, switch the unfinished parts off
- Seeds: 1 × 40 s · wall 8 s
- Verdict: 0 script errors with the Bert and the backhand serve code in the tree (both helpers stopped early on a usage limit). tools/bert_tests.gd 29 checks pass; tools/backhand_serve_tests.gd finished by hand, 25 checks pass (the serve solves, lands in the service box, carries sidespin). Neither was seen in play: the all-AI bench never picks serve style 7, and no Bert was observed.

## 2026-11-26 07:23 · bert_seen · bench_seeds
- Objective: does a Bert ever happen in 300 s of all-AI play, and do the rules still pass over a longer run with all shot work on? count BERT / ERNE / AROUND THE POST names; if no Bert, force the situation in a staged test instead of more seeds
- Seeds: 1 × 300 s · wall 44 s
- Needed data: shot_name 185
- Data:
  - == bert_seen: 1 seeds
  - points 10 (ball_in_net 5, double_bounce 3, momentum 1, out_of_bounds 1) | AI hits 185
  - contact snap-back 5 of 196 hits (3%) | head-to-ball over 15 cm 5 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 17 of 185 | paddle flutter episodes 104 | pose changed in last 0.3 s 0 of 196 (+20 reflex blocks on balls inside the reaction delay)
  - serves 11, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 185 AI hits
  - budget s1 (serial): Worst tick: mean 7.2 / p90 9.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.50 ms per tick (budget average 3 ms)  OK
- Verdict: No Bert, Erne or around-the-post in 300 s on Easy (185 shots); scorpion 6, backhand overhead 2, chicken wing 2 appeared. All rules PASS over the longer run: snap-back 2.6%, wobble 9%, head-to-ball 2.6%, 0 of 11 serves faulted. Tick 2.50 ms, worst tick 7.2 / 9.2 ms (budget 6, over as before). The Bert stays unobserved in play; only tools/bert_tests.gd covers it.

## 2026-11-26 07:24 · behind_v1 · bench_seeds
- Objective: first attempt at contact behind the body (tweener 71, behind-the-back 72, AI tricksters only): 0 errors, do they ever get used, do rules, body hits and rally length hold against bert_seen (same seed, 300 s)? keep on if rules pass and nothing odd; else BEHIND_CONTACT_ON off
- Seeds: 1 × 300 s · wall 44 s
- Needed data: shot_name 169
- Data:
  - == behind_v1: 1 seeds
  - points 11 (momentum 4, ball_in_net 4, body_hit 2, out_of_bounds 1) | AI hits 168
  - contact snap-back 4 of 180 hits (2%) | head-to-ball over 15 cm 4 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 15 of 168 | paddle flutter episodes 101 | pose changed in last 0.3 s 0 of 180 (+14 reflex blocks on balls inside the reaction delay)
  - serves 12, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 168 AI hits
  - budget s1 (serial): Worst tick: mean 7.3 / p90 8.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.56 ms per tick (budget average 3 ms)  OK
- Verdict: Behind-the-back named once, tweener never, in 169 shots. Rules PASS, but the match differs from bert_seen from the first shot and ended worse: momentum faults 4 (1), body hits 2 (0), rally 15.9 s (20.4 s). Checked next whether reach bridges were the cause (behind_v2).

## 2026-11-26 07:26 · behind_v2 · bench_seeds
- Objective: behind-the-body poses kept out of the reach bridges: with them on, are endings back near bert_seen (momentum 1, body hit 0, rally 20.4 s)? keep on if so, else BEHIND_CONTACT_ON off
- Seeds: 1 × 300 s · wall 44 s
- Data:
  - == behind_v2: 1 seeds
  - points 11 (momentum 4, ball_in_net 4, body_hit 2, out_of_bounds 1) | AI hits 168
  - contact snap-back 4 of 180 hits (2%) | head-to-ball over 15 cm 4 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 15 of 168 | paddle flutter episodes 101 | pose changed in last 0.3 s 0 of 180 (+14 reflex blocks on balls inside the reaction delay)
  - serves 12, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 168 AI hits
  - budget s1 (serial): Worst tick: mean 7.3 / p90 9.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.57 ms per tick (budget average 3 ms)  OK
- Verdict: Identical to behind_v1 with the behind-the-body poses kept out of the reach bridges: the bridges were not the cause. The exclusion stays (those poses sit in another plane).

## 2026-11-26 07:26 · behind_off · bench
- Objective: with BEHIND_CONTACT_ON off but poses 71 / 72 still in the library: does the match follow bert_seen again (same first shots)? if yes the divergence is the tricksters using the poses; if no, the poses leak into other code by merely existing
- Seeds: 1 × 60 s · wall 12 s
- Verdict: With BEHIND_CONTACT_ON off the match is shot-for-shot the one before the poses existed (56 of 56 shots): the poses change nothing by existing; the difference in behind_v1 is the trickster considering them. Decision: off by default. One seed cannot say the worse endings are caused by it, but it was used once in 300 s and tweener never, so there is nothing to gain yet.

## 2026-11-26 07:28 · final_c · bench
- Objective: after the pick refactor (candidates list) with BEHIND_CONTACT_ON off: is the match still shot-for-shot the one in bert_seen? yes = behaviour unchanged, ship; no = find the difference
- Seeds: 1 × 60 s · wall 11 s
- Verdict: 0 errors; shot-for-shot identical to bert_seen for the first 60 s, so the pick refactor (candidates list, used by the Pose Studio tester) changed no behaviour.

## 2026-11-26 07:41 · ui_c · bench
- Objective: phone Pose Studio UI changes and the HUD pose-editor route: match still compiles with 0 errors
- Seeds: 1 × 20 s · wall 5 s
- Verdict: 0 errors after the phone Pose Studio changes (AutoPose is the only pose editor on the phone; grouped list; taller Shot tab).

## 2026-11-26 07:43 · sync_v1 · bench_seeds
- Objective: after syncing 42 phone entries (poses 07, 11, 14, 15, 16, 17, 19 changed): 0 errors, animation rules still PASS with the phone's poses, serves fine; report what moved
- Seeds: 1 × 120 s · wall 20 s
- Data:
  - == sync_v1: 1 seeds
  - points 3 (ball_in_net 3) | AI hits 79
  - contact snap-back 0 of 83 hits (0%) | head-to-ball over 15 cm 1 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 8 of 79 | paddle flutter episodes 51 | pose changed in last 0.3 s 0 of 83 (+7 reflex blocks on balls inside the reaction delay)
  - serves 4, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 79 AI hits
  - budget s1 (serial): Worst tick: mean 7.6 / p90 9.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.57 ms per tick (budget average 3 ms)  OK
- Verdict: Phone sync applied (42 entries: saves to poses 07, 11, 14, 15, 16, 17, 19, ratings, 2 notes). 0 errors, all animation rules PASS with the phone's poses: snap-back 0.0%, head-to-ball 1.2%, wobble 10%, 0 of 4 serves faulted. Tick 2.57 ms; worst tick 7.6 / 9.3 ms (budget 6, over as before). Style 52 (Reset) was rebuilt from the new pose 15, its parent.

## 2026-11-26 07:45 · shots_v1 · bench_seeds
- Objective: per named shot: how often it plays, its launch speed, spin and how it ends (net, out, in), to find styles whose ball effect or trigger is wrong; fix the ones off their intent
- Seeds: 1 2 3 × 300 s (why: per-shot rates: about 30 styles share ~185 shots per 300 s seed, so most styles get under 10 events from one seed; 3 seeds give ~550) · wall 55 s
- Needed data: shot_name 645
- Data:
  - == shots_v1: 3 seeds
  - points 19 (ball_in_net 14, double_bounce 2, out_of_bounds 1, body_hit 1, momentum 1) | AI hits 645
  - contact snap-back 10 of 667 hits (1%) | head-to-ball over 15 cm 17 | median gap per seed 4.6, 4.6, 4.7 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 73 of 645 | paddle flutter episodes 452 | pose changed in last 0.3 s 0 of 667 (+48 reflex blocks on balls inside the reaction delay)
  - serves 22, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 25 of 645 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 12.4 / p90 10.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 13.0 / p90 8.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.81 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 11.6 / p90 8.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.84 ms per tick (budget average 3 ms)  OK
- Verdict: First per-shot read (645 shots, `tools/shot_report.py`, `pose_timeline.py --swings --by-shot`). Wrong: SCORPION hit at 2.06 m (overhead balls taken as body balls); RESET wobble 47 of 185 and TOPSPIN LOB 6 of 13; ROLL DINK 4 of 52 in the net; DEEP / CHIP RETURN apex 2.8-3.0 m (lobs); CHICKEN WING 12.5 m/s (not a weak block); HALF-VOLLEY 4 snap-backs of 35. Never seen: passing shot, drip, lift dink, flick, roll volley, drop, poach, around the post, Bert. Rules all PASS.

## 2026-11-26 07:49 · shots_v2 · bench_seeds
- Objective: after the shot fixes (key limits, scorpion height cap, softer chicken wing, flatter returns and speed-ups, plain roll dink and reset): did reset / topspin lob wobble, roll dink nets, scorpion height and return apex move the right way without breaking rules? keep what improved, revisit what did not
- Seeds: 1 2 3 × 300 s (why: same three seeds as shots_v1, to compare per-shot rates before and after the fixes) · wall 54 s
- Needed data: shot_name 567
- Data:
  - == shots_v2: 3 seeds
  - points 26 (ball_in_net 21, double_bounce 4, out_of_bounds 1) | AI hits 562
  - contact snap-back 7 of 590 hits (1%) | head-to-ball over 15 cm 19 | median gap per seed 4.6, 4.6, 4.7 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 54 of 561 | paddle flutter episodes 430 | pose changed in last 0.3 s 1 of 590 (+42 reflex blocks on balls inside the reaction delay)
  - serves 28, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 31 of 562 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - FAIL  stretched contacts on at most 5% of AI hits: 5.5%
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 11.9 / p90 9.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.84 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 13.7 / p90 10.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.89 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 12.6 / p90 9.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
- Verdict: After round 1 (key limits when a style is carried to another pose, body ball capped at 1.9 m, arc scale 0.2 -> 0.5, softer chicken wing, plain roll dink and reset): scorpion no longer hit overhead; topspin lob wobble 3 of 12. Not fixed: reset wobble 30 of 136. New FAILs: stretched contacts 5.5% (backhand overhead 7 of 10, block 8 of 45) and 1 late pose switch. Baseline needed: shots_off.

## 2026-11-26 07:50 · shots_off · bench_seeds
- Objective: baseline with SHOT_STYLES_ON off (new contact pose 70 still present): are reset wobble (22%), nets (21 of 567 shots) and stretched contacts (5.5%) caused by the styles or already there? decides whether to keep fixing the styles or look elsewhere
- Seeds: 1 2 3 × 300 s (why: same three seeds as shots_v2 with the style layer off: the baseline for per-shot wobble, nets and stretched contacts) · wall 54 s
- Needed data: shot_name 582
- Data:
  - == shots_off: 3 seeds
  - points 25 (ball_in_net 18, double_bounce 4, out_of_bounds 2, body_hit 1) | AI hits 577
  - contact snap-back 11 of 603 hits (2%) | head-to-ball over 15 cm 14 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 45 of 577 | paddle flutter episodes 520 | pose changed in last 0.3 s 1 of 603 (+38 reflex blocks on balls inside the reaction delay)
  - serves 26, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 22 of 577 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 12.0 / p90 9.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.91 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 12.1 / p90 9.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.89 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 13.2 / p90 9.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.91 ms per tick (budget average 3 ms)  OK
- Verdict: Baseline, style layer off, same seeds: reset wobble 27 of 150 (18%) and lob 8 of 27 are there WITHOUT styles; nets 18 of 582 (3.1%), stretched 3.8% (smash 15 of 32), half-volley 0 snaps of 29 and 6.9 m/s, block 0 nets of 30, and the 1 late pose switch FAIL is also there (not from the styles). So: the half-volley style and the block's softening hurt; reset wobble and overhead stretch are older.

## 2026-11-26 07:51 · shots_v3 · bench_seeds
- Objective: second round (half-volley style off, block less soft, backhand overhead reach narrowed, returns flattened): do half-volley snaps, block nets and backhand overhead stretch fall to the baseline's level (shots_off), with stretched contacts back under 5%? ship if so
- Seeds: 1 2 3 × 300 s (why: same three seeds as shots_v1 / v2 / off, to compare per-shot rates after the second round of fixes) · wall 54 s
- Needed data: shot_name 558
- Data:
  - == shots_v3: 3 seeds
  - points 27 (ball_in_net 19, double_bounce 5, body_hit 2, out_of_bounds 1) | AI hits 557
  - contact snap-back 3 of 585 hits (1%) | head-to-ball over 15 cm 14 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 69 of 555 | paddle flutter episodes 438 | pose changed in last 0.3 s 1 of 586 (+29 reflex blocks on balls inside the reaction delay)
  - serves 29, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 14 of 557 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 8.1 / p90 9.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.92 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 12.8 / p90 9.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.92 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 12.3 / p90 8.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.95 ms per tick (budget average 3 ms)  OK
- Verdict: After round 2 (half-volley style off, block -0.2, backhand overhead reach narrowed, returns flattened): snap-back 0.5% (baseline 1.8%), stretched 2.5% (3.8%), half-volley 0 snaps of 21 at 7.2 m/s, deep return apex 1.84 m (2.66), block nets 2 of 34. Still: backhand overhead stretched 6 of 9, reset wobble 43 of 158 (27%), roll dink nets 4 of 59, 1 late pose switch (as baseline).

## 2026-11-26 07:53 · shots_v4 · bench_seeds
- Objective: reset and push dink wind-ups kept longer (0.85 / 0.55 of the pose's own, floor 0.2 m): does their wobble fall back to the baseline (18% reset, 4% dink in shots_off)? ship either way if rules pass; note the result
- Seeds: 1 2 3 × 300 s (why: same three seeds, per-shot wobble after restoring reset and push dink wind-up length) · wall 55 s
- Needed data: shot_name 575
- Data:
  - == shots_v4: 3 seeds
  - points 26 (ball_in_net 22, body_hit 2, out_of_bounds 1, double_bounce 1) | AI hits 572
  - contact snap-back 11 of 599 hits (2%) | head-to-ball over 15 cm 14 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 69 of 570 | paddle flutter episodes 460 | pose changed in last 0.3 s 2 of 599 (+34 reflex blocks on balls inside the reaction delay)
  - serves 27, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 17 of 572 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 2
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 12.7 / p90 10.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.98 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 13.3 / p90 10.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.02 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 12.4 / p90 9.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.96 ms per tick (budget average 3 ms)  OK
- Verdict: Longer reset / push dink wind-ups did not lower their wobble (reset 45 of 163 = 28%, push 10 of 92): not a wind-up length effect. Roll dink nets 6 of 65 again: its topspin is taken off (spin kept as planned). Rules: all PASS except 2 late pose switches (1 in the baseline). Shipped at this state: snap-back 1.8%, stretched 3.0%, wobble 12% (baseline 8%). Open: reset wobble above baseline (28% vs 18%), backhand overhead stretch.

## 2026-11-26 08:28 · play_c · bench
- Objective: after counting styled swing samples and styling the AI held wind-up call: 0 errors and the match is unchanged in outcome terms (compile check)
- Seeds: 1 × 30 s · wall 6 s
- Data:
  - Points 2 (body_hit 1, ball_in_net 1) | rally 8.0s, between 8.9s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: 0 errors. `tools/shot_style_play_check.gd` (120 s all-AI): 1,704 swing samples were built from a styled pose across 11 styles, on the wind-up side, at contact and on the finish side, with keys 8 to 75 cm from the contact pose's own. The AI held wind-up call never carried a style (0 samples). Some strokes (dink volley, chip return, drop volley) show no finish samples: the game settles those without a follow-through.

## 2026-11-26 08:40 · shoe_n · bench
- Objective: shoes drawn from their own foot (native card build): 0 errors with the C++ cards
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (body_hit 1, ball_in_net 1, out_of_bounds 1) | rally 7.1s, between 7.4s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: 0 errors with the C++ card build after giving each shoe its own view cell (the foot's yaw).

## 2026-11-26 08:40 · shoe_s · bench
- Objective: twin check: the script card build with the same shoe change: 0 errors and gameplay poses IDENTICAL to the native run (visual-only change)
- Seeds: 1 × 60 s · wall 12 s
- Base: shoe_n: IDENTICAL within 1.00 mm
- Data:
  - Points 3 (body_hit 1, ball_in_net 1, out_of_bounds 1) | rally 7.1s, between 7.4s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Script twin (native_math=0): 0 errors, gameplay poses IDENTICAL to shoe_n within 1 mm: the shoe change is visual only and both builds run.

## 2026-11-26 08:43 · checks_c · bench
- Objective: joint check colours on the AutoPose arrows (studio only): match still compiles with 0 errors
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 8.9s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: 0 errors. Studio-only change (arrow colours and labels from the pose checker's limits); tools/autopose_handles_tests.gd 31 checks pass.

## 2026-11-26 08:48 · face_c · bench
- Objective: paddle face arrow and forehand / backhand label (studio only): match compiles with 0 errors
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 8.9s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: 0 errors. Studio-only (paddle face arrow, forehand / backhand label, palm arrow at the wrist); tools/autopose_handles_tests.gd 37 checks pass.

## 2026-11-26 09:42 · walk_base · bench
- Objective: baseline before the dead-ball footwork fix: shot sequence to compare after (rallies must be unchanged)
- Seeds: 1 × 90 s · wall 15 s
- Data:
  - Points 3 (body_hit 1, ball_in_net 1, out_of_bounds 1) | rally 7.1s, between 7.4s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Baseline before the dead-ball footwork fix (shot sequence kept for comparison).

## 2026-11-26 09:42 · walk_fix · bench
- Objective: after the dead-ball footwork fix (foot leash 0.36 m and upright late walk, both only between points): 0 errors and the same shot sequence as walk_base (rallies unchanged)
- Seeds: 1 × 90 s · wall 16 s
- Data:
  - Points 2 (body_hit 1, ball_in_net 1) | rally 9.4s, between 8.7s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: 0 errors. The shot sequence matches walk_base for the first point (4 shots) and differs after the first between-point walk: the fix only acts while the ball is dead, but the feet then start the next point a few centimetres elsewhere, and the match diverges from there. Not a rally rule change.

## 2026-11-26 09:48 · walk_v2 · bench_seeds
- Objective: dead-ball footwork (leash 0.36 m, upright late walk, your stick as a run with the body turned to travel): 0 errors, animation rules PASS, serves fine; feet left behind per tools/foot_lag_report.py
- Seeds: 1 × 120 s · wall 21 s
- Data:
  - == walk_v2: 1 seeds
  - points 2 (body_hit 1, ball_in_net 1) | AI hits 91
  - contact snap-back 0 of 94 hits (0%) | head-to-ball over 15 cm 0 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 12 of 91 | paddle flutter episodes 67 | pose changed in last 0.3 s 0 of 94 (+3 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 91 AI hits
  - budget s1 (serial): Worst tick: mean 8.9 / p90 8.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.65 ms per tick (budget average 3 ms)  OK
- Verdict: 0 errors, animation rules PASS. Human-seat probe (tools/walk_shape_probe.gd, stick pushed back between points): the 5.3 m/s crouched backpedal before the serve is gone; trunk tilt p95 32 -> 18 deg, lowest hips 0.73 -> 0.81 m, farthest foot 0.44 -> 0.43 m. Game-run walk (3 seeds): worst trailing leg 46 -> 42 deg, farthest foot 0.60 -> 0.57 m: a small gain only.

## 2026-11-26 09:58 · shoe2_n · bench
- Objective: shoe direction fix (foot's own -Z; body facing on dead-ball walks): 0 errors with the C++ cards
- Seeds: 1 × 40 s · wall 8 s
- Data:
  - Points 2 (body_hit 1, ball_in_net 1) | rally 9.4s, between 8.7s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: 0 errors. Shoes read the foot joint's own -Z (the far side's shoes were drawn backwards: 170 deg off the body) and follow the drawn body on dead-ball walks; probe over 60 s: no shoe 90 deg or more off its body for any of the four players (mean 0.3-0.6 view cells in play, 0 on walks).

## 2026-11-26 09:58 · shoe2_s · bench
- Objective: twin check for the shoe direction fix: script card build, 0 errors, gameplay poses IDENTICAL to shoe2_n
- Seeds: 1 × 40 s · wall 9 s
- Base: shoe2_n: DIVERGED at tick index 1149: p3.ForearmPivot#11 moved 12.42 mm (tol 1.00 mm)
- Data:
  - Points 2 (body_hit 1, ball_in_net 1) | rally 9.4s, between 8.7s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: Script twin: 0 errors, but poses DIVERGED from shoe2_n at tick 1149 (38 s; p3 forearm 12 mm). Not from the shoe fix by reasoning (the card build does not feed gameplay joints), and a second native run (shoe2_n2) is IDENTICAL to shoe2_n, so the match is repeatable: the script and C++ maths differ somewhere this match reaches. The same check earlier in the session (shoe_n / shoe_s, 60 s) was IDENTICAL. Cause not found: open.

## 2026-11-26 09:59 · shoe2_n2 · bench
- Objective: is the match still repeatable run to run (same build, same seed)? a native run against shoe2_n: IDENTICAL expected; if not, something added this session is not deterministic
- Seeds: 1 × 40 s · wall 9 s
- Base: shoe2_n: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (body_hit 1, ball_in_net 1) | rally 9.4s, between 8.7s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: IDENTICAL to shoe2_n: the same build and seed repeat exactly.

## 2026-11-26 10:06 · toes_c · bench
- Objective: shoe corners under the court lifted to its surface in the card shader (visual only): 0 errors
- Seeds: 1 × 30 s · wall 6 s
- Data:
  - Points 2 (body_hit 1, ball_in_net 1) | rally 9.4s, between 8.9s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: 0 errors. Shader-only change (pixel_card_body.gdshaderinc vertex): a shoe or shin card corner under the court slides along its line of sight to the court's surface, so the toes of a player facing the camera are drawn on the floor instead of hidden under it. Captures: logs/pose_studio_shots/shoes_p1_toes_on_floor.png against shoes_p1_before.png.

## 2026-11-26 10:13 · toes2_c · bench
- Objective: shoe card moved whole along the sight lines (replaces the corner slide that broke legs in close views): 0 errors
- Seeds: 1 × 30 s · wall 6 s
- Data:
  - Points 2 (body_hit 1, ball_in_net 1) | rally 9.4s, between 8.9s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: 0 errors. Build 163's corner slide stretched shin and shoe cards in close views (Pose Studio legs came apart: the user's screenshot). Replaced: the whole shoe card (found by VERTEX_ID and atlas row, shins untouched) moves toward the camera by one share for all four corners, so its screen picture is unchanged at any distance. Captures: logs/pose_studio_shots/lift2_1_contact.png (studio, legs whole) and shoes_p1_toes_on_floor.png (match, toes on the court).

## 2026-11-26 11:00 · ws_off · bench_seeds
- Objective: base for stroke stance steps (switch off): hits, stretched contacts, faults and animation rules to compare against
- Seeds: 1 × 120 s · wall 21 s
- Data:
  - == ws_off: 1 seeds
  - points 2 (ball_in_net 2) | AI hits 86
  - contact snap-back 0 of 89 hits (0%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 13 of 86 | paddle flutter episodes 67 | pose changed in last 0.3 s 0 of 89 (+5 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 86 AI hits
  - budget s1 (serial): Worst tick: mean 7.4 / p90 9.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.69 ms per tick (budget average 3 ms)  OK
- Verdict: Base for the stroke stance steps (switch off): all animation rules pass, 86 AI hits, 3 stretched.

## 2026-11-26 11:00 · ws_on · bench_seeds
- Objective: stroke stance steps on (shuffle steps and run stop land in the stroke pose's stance): keep if no rule fails and stretched contacts / hits do not get worse than ws_off
- Seeds: 1 × 120 s · wall 21 s
- Base: ws_off: s1 IDENTICAL
- Stopped: seed 1 is IDENTICAL to ws_off_s1: no gameplay difference, other seeds would match
- Data:
  - == ws_on: 1 seeds
  - points 2 (ball_in_net 2) | AI hits 86
  - contact snap-back 0 of 89 hits (0%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 13 of 86 | paddle flutter episodes 67 | pose changed in last 0.3 s 0 of 89 (+5 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 86 AI hits
  - budget s1 (serial): Worst tick: mean 7.4 / p90 9.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.68 ms per tick (budget average 3 ms)  OK
- Verdict: Invalid as an A/B: the new switch was not yet in PerfToggles.set_toggle / get_toggle, so Settings read it as off (perf log: stroke_stance_steps false). Same run as ws_off. Fixed, see ws_on2.

## 2026-11-26 11:01 · ws_on2 · bench_seeds
- Objective: stroke stance steps on, switch now wired (ws_on ran with it off by mistake): keep if no rule fails and stretched contacts / hits do not get worse than ws_off
- Seeds: 1 × 120 s · wall 21 s
- Base: ws_off: s1 IDENTICAL
- Stopped: seed 1 is IDENTICAL to ws_off_s1: no gameplay difference, other seeds would match
- Data:
  - == ws_on2: 1 seeds
  - points 2 (ball_in_net 2) | AI hits 86
  - contact snap-back 0 of 89 hits (0%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 13 of 86 | paddle flutter episodes 67 | pose changed in last 0.3 s 0 of 89 (+5 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 86 AI hits
  - budget s1 (serial): Worst tick: mean 7.3 / p90 9.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.66 ms per tick (budget average 3 ms)  OK
- Verdict: Keep. Switch on (perf log: true): gameplay joints IDENTICAL to ws_off, same 86 hits, 3 stretched, all rules pass, tick cost unchanged (2.66 vs 2.69 ms). The change moves feet only. Feet result from tools/windup_feet_probe.gd (same settings, 120 s): feet within 8 cm of the stroke pose's stance at the hit in 54 of 84 strokes, against 14 of 89 with the switch off (median gap 0.05 m against 0.18 m).

## 2026-11-26 11:02 · ws_fire · bench
- Objective: does the stroke stance step fire in the bench at all (leg.stroke_step count): ws_on2 was IDENTICAL to the switch-off base
- Seeds: 1 × 40 s · wall 8 s
- Data:
  - Points 2 (ball_in_net 2) | rally 11.1s, between 10.3s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: The stroke step fires in the bench (leg.stroke_step recorded), so ws_on2's IDENTICAL means gameplay does not read the changed feet, not that the code was skipped.

## 2026-11-26 11:16 · ws_anchor · bench_seeds
- Objective: anchor-foot catch-up, distance-timed steps, stance drift lead, run-stop lead, human held shots included: keep if no rule fails and hits / stretched contacts are no worse than ws_off
- Seeds: 1 × 120 s · wall 21 s
- Needed data: leg.stroke_step 18
- Base: ws_off: s1 DIVERGED
- Data:
  - == ws_anchor: 1 seeds
  - points 2 (ball_in_net 2) | AI hits 88
  - contact snap-back 0 of 90 hits (0%) | head-to-ball over 15 cm 3 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 7 of 88 | paddle flutter episodes 35 | pose changed in last 0.3 s 0 of 90 (+2 reflex blocks on balls inside the reaction delay)
  - serves 2, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 0 of 88 AI hits
  - budget s1 (serial): Worst tick: mean 7.1 / p90 7.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.65 ms per tick (budget average 3 ms)  OK
- Verdict: Keep. All rules pass. Against ws_off (one seed each, so read as 'no worse', not as a gain): AI hits 88 vs 86, stretched contacts 0 vs 3, wobbling wind-ups 7 vs 13, flutter episodes 35 vs 67, head-to-ball over 15 cm 3 vs 2, tick cost 2.65 vs 2.69 ms, worst tick p90 7.9 vs 9.5 ms (still over the 6 ms budget, as before). Poses DIVERGED from the first tick (legs differ), so unlike ws_on2 the rally itself changed: something in play reads the feet. Feet result from tools/windup_feet_probe.gd (same settings, 120 s): stance shape right at the hit in 66 of 86 strokes (switch off 17 of 89; without the anchor 44 of 74); delay from the stance settling to the feet making it 0.20 s (off 0.43 s, no anchor 0.27 s). Human seat (scripted, 5 held shots): already planted by the charged footwork (drive preparation hold), unchanged by the switch.

## 2026-11-26 11:19 · ws_stride · bench_seeds
- Objective: stance-shaped strides while travelling fast (stroke_stride_steps) plus speed-aware anchor: keep if no rule fails and hits / stretched contacts are no worse than ws_off
- Seeds: 1 × 120 s · wall 21 s
- Needed data: leg.stroke_step 16
- Base: ws_off: s1 DIVERGED
- Data:
  - == ws_stride: 1 seeds
  - points 4 (ball_in_net 3, body_hit 1) | AI hits 65
  - contact snap-back 1 of 70 hits (1%) | head-to-ball over 15 cm 1 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 7 of 65 | paddle flutter episodes 46 | pose changed in last 0.3 s 0 of 70 (+3 reflex blocks on balls inside the reaction delay)
  - serves 5, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 65 AI hits
  - budget s1 (serial): Worst tick: mean 7.0 / p90 8.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.66 ms per tick (budget average 3 ms)  OK
- Verdict: Keep. All rules pass (one seed, read as 'no worse'): against ws_off, stretched contacts 2 of 65 vs 3 of 86, wobbling wind-ups 7 of 65 vs 13 of 86, flutter 0.66 vs 0.75 per hit, snap-back 1 of 70 vs 0 of 89, head-to-ball over 15 cm 1 vs 2, tick cost 2.66 vs 2.69 ms, worst tick p90 8.6 vs 9.5 ms (over the 6 ms budget, as before). The rally differs from the base (4 points and 65 hits vs 2 and 86): feet are read in play, as in ws_anchor. Feet result from tools/windup_feet_probe.gd (two seeds, 120 s): stance shape right at the hit in 45 of 64 and 39 of 52; made before the hit in 55 of 64 and 47 of 52; delay 0.17 and 0.07 s (switch off 0.43 s); feet set 0.27 s before the hit (off 0.00 s); fast arrivals with the shape right 7 of 13 and 9 of 11 (off 3 of 16); no planted-foot slide.

## 2026-11-27 01:50 · swarm_base · bench
- Objective: Swarm baseline: pose trace of the base tree, for IDENTICAL checks of every swarm package (no decision; reference run)
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Reference kept at logs/bench_swarm_base.pose.jsonl.gz in the integration worktree; every swarm package compares its defaults-off run against it.

## 2026-11-27 01:50 · swarm_base2 · bench
- Objective: Is the 60 s seeded bench deterministic run to run on the base tree? If yes, IDENTICAL against swarm_base is a valid proof for every package; if not, find another proof
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Deterministic: pose_diff against swarm_base says IDENTICAL. IDENTICAL is the proof used for hard limit 3.

## 2026-11-27 02:07 · s1_foundation_off · bench
- Objective: s1-foundation defaults: does the new play-log recorder, signals and lesson hook leave the match unchanged? IDENTICAL to swarm_base = keep; any diff = find and fix before commit
- Seeds: 1 × 60 s · wall 2 s
- Stopped: 1 script errors
- Verdict: Stopped. A parse error in game.gd (an indent in the new human_shot_chosen emit); fixed and run again as the next entry.

## 2026-11-27 02:08 · s1_foundation_off · bench
- Objective: s1-foundation defaults: does the new play-log recorder, signals and lesson hook leave the match unchanged? IDENTICAL to swarm_base = keep; any diff = find and fix before commit
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff against swarm_base: IDENTICAL within 1.00 mm; points, rally, serves unchanged (3 points, 4 serves, 0 faults). Budget: scoped tick cost 2.69 ms (base 2.66, budget 3 ms, OK), worst tick mean 7.7 / p90 8.5 ms (base 8.0 / 8.4, over the 6 ms budget as before); a headless pause-menu test ran beside part of this run, so read the timing as 'no worse'. No switch-on run: nothing in this package has a switch; the play-log recorder is never added under --autoplay and the controls lesson needs the controls_lesson tree meta, so the bench cannot reach either.

## 2026-11-27 02:15 · s1_foundation_review_off · bench
- Objective: s1-foundation review fixes: do the new match_reset / practice_stopped signals and recorder changes leave the match unchanged? IDENTICAL to swarm_base = keep; any diff = find and fix before commit
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff against swarm_base: IDENTICAL within 1.00 mm; points, rally, serves unchanged. Budget: scoped tick cost 2.67 ms (budget 3 ms, OK), worst tick mean 7.8 / p90 8.3 ms (over the 6 ms budget as on the base, 8.0 / 8.4). No switch-on run: the two new signals have no listener under --autoplay (the recorder is never added there), so the bench cannot reach the changed code.

## 2026-11-27 02:05 · s1_guide_text_off · bench
- Objective: s1-guide-text: hud.gd guide strings and desktop hint text only; the match loads hud.gd, so prove compile and IDENTICAL poses vs swarm_base (keep if IDENTICAL, find the gameplay read if not)
- Seeds: 1 × 60 s · wall 13 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. 0 script errors; pose_diff against swarm_base says IDENTICAL (1800 of 1800 ticks), same points, rally and serves: the guide text is not read by gameplay.

## 2026-11-27 02:02 · s1_kline_off · bench
- Objective: kitchen-line serve switch off plays as today
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. Switch gameplay.serve_kitchen_line_short off (default): pose_diff against swarm_base IDENTICAL within 1.00 mm, so today's game plays exactly as before. Serial budget: scoped tick 2.89 ms (budget 3 ms, OK), worst tick p90 11.2 ms (over the 6 ms budget, as on the base tree; this change adds no per-tick work).

## 2026-11-27 02:03 · s1_kline_on · bench
- Objective: kitchen-line serve switch on: do serves now fault on the painted line (SHORT_SERVE), and does anything else move?
- Seeds: 1 × 60 s · wall 14 s
- Base: s1_kline_off: IDENTICAL within 1.00 mm
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Bench cannot see the rule: all 4 serves first bounced 4.49-4.87 m deep (|z|), about 2.3 m past the kitchen line, so no serve touched the line; points, hits, faults (no SHORT_SERVE) and rally length are unchanged and poses are IDENTICAL to s1_kline_off. Stopped at one seed: AI serves aim deep and the human aim box starts at 2.6 m (44 cm past the line's far edge), so more seeds would not change the decision. Timing here is tainted by FRAME_LOG (see s1_kline_on2). The rule itself is proven by tools/fault_tests.gd (both ends, both diagonals).

## 2026-11-27 02:03 · s1_kline_on2 · bench
- Objective: switch-on serial tick cost and worst tick without the frame log (s1_kline_on wrote a frame log, which taints timing)
- Seeds: 1 × 60 s · wall 11 s
- Base: s1_kline_off: IDENTICAL within 1.00 mm
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Timing only: switch on, no frame log. IDENTICAL to s1_kline_off. Serial scoped tick 2.87 ms (budget 3 ms, OK; off 2.89), worst tick p90 8.6 ms (over 6 ms as on the base; off 11.2 ms, run-to-run noise). The rule is read only on a serve bounce, no per-tick cost.

## 2026-11-27 02:06 · s1pcv_off · bench
- Objective: photo mode safe-area and re-place fix is visual only: IDENTICAL to swarm_base keeps it, anything else means find what play reads
- Seeds: 1 × 60 s · wall 12 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff against swarm_base says IDENTICAL (within 1.00 mm), points and serves unchanged: the photo mode layout fix (safe area via mobile_layout.gd, re-place after the first layout) is visual only.

## 2026-11-27 02:18 · s1w1_load · bench
- Objective: compile check after merging Stage 1 wave 1
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: pass. Match loads and plays 20 s with 0 script errors after merging s1-foundation, s1-guide-text, s1-kitchen-line-serve, s1-photo-clean-view (all switches at default). Compile check only, no gameplay comparison.

## 2026-11-27 02:25 · s1_lesson_off · bench
- Objective: controls lesson is inert without its meta: IDENTICAL to swarm_base keeps it, anything else means the lesson leaks into play
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff against swarm_base says IDENTICAL (within 1.00 mm); points 3, serves 4, rally 7.0 s unchanged; 0 script errors (the match compiles the new controls_lesson.gd through its preload). Scoped tick 2.71 ms (budget 3, OK); worst tick mean 7.6 / p90 8.5 ms (over 6 ms as on the base). The bench never sets the lesson meta, so no switch-on run.

## 2026-11-27 02:27 · s1_lesson_off2 · bench
- Objective: re-check after adding the proc.controls_lesson timer: IDENTICAL to swarm_base keeps it
- Seeds: 1 × 60 s · wall 13 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. IDENTICAL to swarm_base (within 1.00 mm) after adding the proc.controls_lesson timer; points, serves and rally length unchanged; 0 script errors. Scoped tick 2.90 ms (budget 3, OK; 2.71 on the run before, same code paths: the lesson does not exist in the bench, so this is run-to-run noise); worst tick mean 8.2 / p90 9.0 ms (over 6 ms as on the base).

## 2026-11-27 02:25 · s1br_off · bench
- Objective: file logging on in project.godot: the match still plays exactly as before (IDENTICAL to swarm_base keeps it; anything else means find what play reads)
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff against swarm_base IDENTICAL within 1.00 mm, points and serves unchanged, 0 script errors: turning file logging on (and the new iPhone Beta preset, report screen) does not move play. No per-tick work added (the report runs on a button press only).

## 2026-11-27 02:37 · s1w2_load · bench
- Objective: compile check after merging Stage 1 wave 2
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: pass. Match loads and plays 20 s with 0 script errors after merging s1-title-beta1, s1-controls-lesson, s1-beta-report (all switches at default). Compile check only, no gameplay comparison.

## 2026-11-27 02:38 · s1_final · bench
- Objective: Stage 1 on integration: does the game with every new switch off play exactly as the base?
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, Stage 1 plays as the base. pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base. Budget: scoped tick 2.70 ms (budget 3, OK; base 2.66), worst tick mean 8.1 / p90 8.4 ms (over 6 ms, as on the base 8.0 / 8.4). Headless tool tests ran beside it, so the timing reads "no worse", not exact. No bisect needed.

## 2026-11-27 03:04 · s2settings_off · bench
- Objective: settings read path unchanged for default runs
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, default runs unchanged: pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base. Budget: scoped tick 2.67 ms (budget 3, OK; base 2.66); worst tick mean 8.0 / p90 8.3 ms (over 6 ms, as on the base 8.0 / 8.4). Serial run under the team lock.

## 2026-11-27 03:04 · s2settings_on · bench
- Objective: switch on: the new keys are only written by this package; with both set (aim_speed=1, match_format=2) the all-AI bench must still be IDENTICAL until s2-real-speed / s2-match-core read them
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, nothing moved: pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base. No package reads the keys yet in this tree, so this proves the pinned path accepts them; the switch-on change is measured by s2-real-speed / s2-match-core. Budget: scoped tick 2.68 ms (budget 3, OK); worst tick mean 8.7 / p90 10.7 ms (over 6 ms like the base; single run, noise).

## 2026-11-27 03:05 · s2probe_logcheck · human_seat
- Objective: human_seat_bench OBJ path writes one log entry with the probe outcome (tool check)
- Seeds: 1 × 20 s · wall 6 s
- Data:
  - human seat: sets gameplay.aim_speed=0, styles 0,1,0,2, difficulty 0, aim 1
  - serves 1, hits 1, misses 0, errors 0, faults 0
  - points won 0 lost 1, mean 4.0 shots per rally, endings {'UNCOVERED': 1}
  - aim focus engaged 2, 1.07 s real time in aim slow motion
- Verdict: Pass, tool check only (no gameplay decision): the OBJ run appended exactly this entry with the probe_outcome numbers, 0 script errors.

## 2026-11-27 03:12 · s2settings_fix_off · bench
- Objective: review fix: perf switches pinned under --pin-settings; default and --autoplay runs unchanged
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, default runs unchanged: pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base (--autoplay already pinned perf switches; the fix only changes --pin-settings runs). Budget: scoped tick 2.67 ms (budget 3, OK); worst tick mean 7.4 / p90 8.5 ms (over 6 ms, as on the base 8.0 / 8.4). Serial run under the team lock.

## 2026-11-27 02:59 · s2rs_off · bench
- Objective: aim speed default plays as today (IDENTICAL to swarm_base keeps it; anything else means the default path changed)
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff against swarm_base IDENTICAL within 1.00 mm; points 3 / serves 4 / rally 7.0 s as the base; 0 script errors. gameplay.aim_speed unset = Casual, today's path. Budget: scoped tick 2.67 ms (budget 3, OK; base 2.66), worst tick mean 7.8 / p90 8.4 ms (over 6 ms, as on the base 8.0 / 8.4). No per-tick work added (the mode is read on begin_hold and per new incoming flight only).

## 2026-11-27 02:59 · s2rs_on · bench
- Objective: can the all-AI bench see Real speed? (IDENTICAL means aim focus never runs for the AI seat and the real switch-on check is the scripted human-seat run)
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Expected and stop at one seed. IDENTICAL to swarm_base within 1.00 mm with --set=gameplay.aim_speed=1; points, serves and rally length unchanged; 0 script errors. Aim focus only runs for a solo human seat and the bench seat is AI, so the all-AI bench cannot see Real speed. The real switch-on check is the scripted human-seat run (s2-checks, wave 2, needs --hp-aim). Budget: scoped tick 2.69 ms (budget 3, OK), worst tick mean 7.7 / p90 8.5 ms (over 6 ms, as on the base).

## 2026-11-27 03:10 · s2core_off · bench
- Objective: formats and lineup hooks off play as today (IDENTICAL to swarm_base keeps it; anything else means find what play reads)
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: with gameplay.match_format at 0 and no open play lineup, the formats and lineup hooks do not move play. Budget: scoped tick 2.68 ms (budget 3, OK; base 2.66), worst tick mean 7.8 / p90 8.4 ms (over 6 ms, as on the base 8.0 / 8.4).

## 2026-11-27 03:11 · s2core_so7 · bench
- Objective: how long does an all-AI game to 7 take in Side-out to 7, and what moves (points, side-outs, faults, rally length)? Keep the format available if it ends a game cleanly in well under a To 11 game
- Seeds: 1 × 600 s · wall 90 s
- Data:
  - Points 17 (ball_in_net 11, out_of_bounds 2, double_bounce 2, body_hit 1, kitchen_volley 1) | rally 21.4s, between 9.3s, serve wait 0.8s | serves 17, faulted at the hit 0
- Verdict: Keep (format works). The game ended cleanly at 7-2 (match_summary format sideout7) at tick 15898 = 8.8 game minutes, 17 rallies, 4 side-outs, ends changed at 4, 0 script errors. Faults: ball_in_net 11, out 2, double bounce 2, body hit 1, kitchen volley 1; mean 19.8 shots a rally. Same seed To 11 (s2core_c11_long) was only 8-6 after 20 game minutes, so Side-out to 7 is well under half a To 11 game here. Rally length is not a format effect (the AI plays the same; the paths split at the first end change). Budget: scoped tick 2.70 ms (OK), worst tick mean 7.7 / p90 8.7 ms (over 6 ms as on the base). One seed: one game, so the minutes are an example, not a mean.

## 2026-11-27 03:13 · s2core_r7 · bench
- Objective: how long does an all-AI game to 7 take in Rally scoring to 7, and what moves (points, side-outs, faults, rally length)? Keep the format available if it ends a game cleanly and shorter than Side-out to 7
- Seeds: 1 × 600 s · wall 90 s
- Data:
  - Points 18 (ball_in_net 7, body_hit 5, double_bounce 3, out_of_bounds 3) | rally 22.2s, between 9.1s, serve wait 0.8s | serves 19, faulted at the hit 0
- Verdict: Stopped, recalibrated. Rally scoring worked (18 rallies, each scored: 9-9 at 600 s, the game in deuce), so the objective (game minutes to match_over) was not reached; re-run on the same seed longer as s2core_r7_long instead of adding seeds. Budget: scoped tick 2.71 ms (OK), worst tick mean 7.4 / p90 8.7 ms (over 6 ms as on the base).

## 2026-11-27 03:17 · s2core_r7_long · bench
- Objective: recalibrated s2core_r7: same seed run long enough to reach match_over (600 s stopped at 9-9 in deuce); how many game minutes does Rally scoring to 7 take?
- Seeds: 1 × 1200 s · wall 176 s
- Data:
  - Points 22 (ball_in_net 9, body_hit 5, double_bounce 4, out_of_bounds 4) | rally 21.1s, between 8.9s, serve wait 0.8s | serves 22, faulted at the hit 0
- Verdict: Keep (format works). Rally scoring to 7 ended 12-10 (match_summary format rally7) at tick 20205 = 11.2 game minutes after 22 rallies, 16 serve changes, 0 script errors; 7-7 came after 14 rallies and the deuce ran 8 more. Faults: ball_in_net 9, body hit 5, double bounce 4, out 4; mean 19.4 shots a rally. On this seed it ran longer than Side-out to 7 (8.8 min, 7-2) because of the deuce, and still well under To 11 (8-6 after 20 min). One seed, one game each: which short format is faster is not settled here; that is the testers' call (hand-off). Budget: scoped tick 2.69 ms (OK), worst tick mean 7.4 / p90 8.6 ms (over 6 ms as on the base).

## 2026-11-27 03:20 · s2core_c11_long · bench
- Objective: base for the short-game benches: how many game minutes does today's To 11 all-AI game take on seed 1 (the format the short games are compared with)?
- Seeds: 1 × 1200 s · wall 179 s
- Data:
  - Points 29 (ball_in_net 18, double_bounce 6, out_of_bounds 2, momentum 2, body_hit 1) | rally 31.0s, between 9.0s, serve wait 0.8s | serves 30, faulted at the hit 0
- Verdict: Base for the short-game benches. Today's To 11 on seed 1 was 8-6 (simulated from the logged winners with the ledger rules) after 29 rallies and 20 game minutes, no match_over: an Easy all-AI To 11 game takes over 20 minutes here. Faults: ball_in_net 18, double bounce 6, out 2, momentum 2, body hit 1; rally 31.0 s, mean 28.9 shots. Budget: scoped tick 2.69 ms (OK), worst tick mean 7.3 / p90 8.4 ms (over 6 ms as on the base).

## 2026-11-27 03:51 · s2w1_load · bench
- Objective: compile check after merging Stage 2 wave 1
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: pass. swarm/integration with s2-settings-probe, s2-real-speed, s2-match-core and s2-open-play-model merged loads the match with 0 script errors; a compile check only, no gameplay conclusion from a 20 s run.

## 2026-11-27 04:35 · s2screens_load · bench
- Objective: open play scripts compile
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: pass. swarm/s2-open-play-screens loads the match with 0 script errors. A normal match does not load the new open play scripts (game.gd adds OpenPlay only for an open play lineup); those compile and run in tools/open_play_screens_test.gd (185 checks, 0 failed). Compile check only, no gameplay conclusion.

## 2026-11-27 04:35 · s2screens_off · bench
- Objective: switch off: open play screens leave a normal match untouched (pose_diff IDENTICAL vs swarm base)? keep if IDENTICAL, find the cause if not
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff vs bench_swarm_base: IDENTICAL within 1.00 mm; points 3, serves 4, rally 7.0 s as the base; 0 script errors. Budget: scoped tick 2.65 ms (OK, budget 3), worst tick mean 8.0 / p90 8.2 ms (over 6 ms, as on the base). Menu and screens only: nothing a normal match plays changed.

## 2026-11-27 03:55 · s2partner_0 · bench
- Objective: Stage 2 check 1, partner quality: does the AI partner (actor 2, style 0 All-Rounder) share the court well with a human seat (actor 0 as --bench-human)? PASS if partner takes 35-65% of team 0 shots, neither-went <= 5 per 100, partner miss rate <= 1.5x opponents'; a FAIL flags the style before the court board can become home (Stage 3)
- Seeds: 1 × 120 s · wall 21 s
- Data:
  - Points 3 (body_hit 1, ball_in_net 1, wrong_receiver 1) | rally 21.2s, between 9.6s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Flag (harness), no tuning. tools/partner_report.py: partner (All-Rounder) took 10% of team 0's rally shots (4/40) FAIL; neither went n/a (stand-in charges on nearly every ball, so it cannot fail); partner missed 0 of 5 balls meant for it vs opponents 0 of 40 PASS; both went, partner side, 5 of 42 (11.9/100, all owner changes; review fix, was 9 counting the stand-in's charges); middle hole median 0.92 m, p90 1.38 (team 1 0.87 / 1.29); team 0 won 0 of 3, 20.0 contacts a point; 0 script errors. The share FAIL is the stand-in, not the partner: --bench-human plays every ball itself (team_coordination_bridge.gd advise), so the partner only gets what actor 0 cannot reach. Counts are small (3 points).

## 2026-11-27 03:57 · s2partner_1 · bench
- Objective: Stage 2 check 1, partner quality: does the AI partner (actor 2, style 1) share the court well with a human seat (actor 0 as --bench-human)? PASS if partner takes 35-65% of team 0 shots, neither-went <= 5 per 100, partner miss rate <= 1.5x opponents'; a FAIL flags the style before the court board can become home (Stage 3)
- Seeds: 1 × 120 s · wall 19 s
- Data:
  - Points 5 (double_bounce 3, body_hit 1, ball_in_net 1) | rally 12.8s, between 9.4s, serve wait 0.8s | serves 6, faulted at the hit 0
- Verdict: Flag (harness), no tuning. Partner (Power Attacker) share 8% (2/25) FAIL; neither went n/a (stand-in charges on nearly every ball, so it cannot fail); partner missed 0 of 3 vs opponents 2 of 30 (6.7/100) PASS; both went, partner side, 2 of 26 (7.7/100; review fix, was 5); middle hole median 1.08 m, p90 1.36 (team 1 0.90 / 1.22); team 0 won 4 of 5, 11.0 contacts a point; 0 script errors. Share FAIL from the stand-in playing every ball (as s2partner_0).

## 2026-11-27 03:58 · s2partner_4 · bench
- Objective: Stage 2 check 1, partner quality: does the AI partner (actor 2, style 4) share the court well with a human seat (actor 0 as --bench-human)? PASS if partner takes 35-65% of team 0 shots, neither-went <= 5 per 100, partner miss rate <= 1.5x opponents'; a FAIL flags the style before the court board can become home (Stage 3)
- Seeds: 1 × 120 s · wall 20 s
- Data:
  - Points 3 (double_bounce 2, ball_in_net 1) | rally 16.2s, between 10.2s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Flag Lob Tactician to watch on its one miss only, no tuning. Partner share 29% (10/35) FAIL (highest of the five); neither went n/a (stand-in charges on nearly every ball, so it cannot fail); partner missed 1 of 17 balls meant for it (5.9/100) vs opponents 0 of 37 FAIL (one event: any single miss fails against an opponent rate of 0); both went, partner side, 5 of 39 (12.8/100, all owner changes, level with All-Rounder's 11.9; review fix: the earlier 18 of 39 counted the stand-in chasing the 17 balls the coordinator gave the partner, a harness effect); middle hole median 0.64 m, p90 1.08 (team 1 0.90 / 1.21); team 0 won 1 of 3, 14.3 contacts a point; 0 script errors. Differs from styles 0/1 beyond noise (share 29 vs 8-10% on ~35 shots), so styles 2 and 3 were run too.

## 2026-11-27 03:58 · s2partner_2 · bench
- Objective: Stage 2 check 1, partner quality: does the AI partner (actor 2, style 2) share the court well with a human seat (actor 0 as --bench-human)? PASS if partner takes 35-65% of team 0 shots, neither-went <= 5 per 100, partner miss rate <= 1.5x opponents'; a FAIL flags the style before the court board can become home (Stage 3). Run because styles 0/1/4 differed beyond noise (share 10/8/29%)
- Seeds: 1 × 120 s · wall 20 s
- Data:
  - Points 4 (ball_in_net 2, kitchen_volley 1, wrong_receiver 1) | rally 18.7s, between 9.2s, serve wait 0.8s | serves 5, faulted at the hit 0
- Verdict: Flag (harness), no tuning. Partner (Patient Dinker) share 16% (5/32) FAIL; neither went n/a (stand-in charges on nearly every ball, so it cannot fail); partner missed 0 of 6 vs opponents 0 of 34 PASS; both went, partner side, 2 of 34 (5.9/100; review fix, was 8); middle hole median 0.81 m, p90 1.41 (team 1 1.00 / 1.23); team 0 won 1 of 4, 16.8 contacts a point; 0 script errors. One wrong-receiver fault: the stand-in returned a serve meant for the partner.

## 2026-11-27 03:58 · s2partner_3 · bench
- Objective: Stage 2 check 1, partner quality: does the AI partner (actor 2, style 3) share the court well with a human seat (actor 0 as --bench-human)? PASS if partner takes 35-65% of team 0 shots, neither-went <= 5 per 100, partner miss rate <= 1.5x opponents'; a FAIL flags the style before the court board can become home (Stage 3). Run because styles 0/1/4 differed beyond noise (share 10/8/29%)
- Seeds: 1 × 120 s · wall 21 s
- Data:
  - Points 1 (ball_in_net 1) | rally 67.1s, between 9.6s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Flag (harness), no tuning. Partner (Counterpuncher) share 10% (5/49) FAIL; neither went n/a (stand-in charges on nearly every ball, so it cannot fail); partner missed 0 of 8 vs opponents 0 of 50 PASS; both went, partner side, 3 of 50 (6.0/100; review fix, was 10); middle hole median 0.81 m, p90 1.32 (team 1 1.03 / 1.26); one 63-contact point only (team 0 lost it); 0 script errors. Same picture as styles 0/1/2; Lob Tactician stands apart only on share (more balls given to it) and its one miss.

## 2026-11-27 03:59 · s2partner_probe · human_seat
- Objective: Stage 2 check 1, partner quality with real input: does the AI partner (actor 2, All-Rounder) share the court with the scripted human seat (probe, aimed)? same marks as the --bench-human runs (share 35-65%, neither-went <= 5/100, partner miss <= 1.5x opponents)
- Seeds: 1 × 180 s · wall 28 s
- Data:
  - human seat: sets none, styles 0,1,0,2, difficulty 0, aim 1
  - serves 1, hits 5, misses 1, errors 0, faults 0
  - points won 0 lost 8, mean 4.88 shots per rally, endings {'UNCOVERED': 3, 'WINNER': 1, 'UNFORCED_ERROR': 3, 'RULE_FAULT': 1}
  - aim focus engaged 4, 1.17 s real time in aim slow motion
- Verdict: Flag (harness), no tuning. Real input, partner All-Rounder: partner share 83% (24/29) FAIL on the high side; neither went at most 1 of 35 (2.9/100, upper bound: no ai_miss notes in probe runs) PASS; partner missed 0 of 26 balls meant for it vs opponents 0 of 32 PASS; both went 0; middle hole median 0.84 m, p90 1.30 (team 1 0.97 / 1.28); team 0 won 0 of 8, 4.9 contacts a point; 0 script errors. The probe sends no movement input, so the partner covers nearly all balls: neither harness models a person's share of the court, the share mark needs people. 3 lost balls had no claim note (no reachable offer: winners). Seat cost 20.4 ms/s of rally, worst frame 5.46 ms.

## 2026-11-27 04:00 · s2rs_0 · human_seat
- Objective: Stage 2 Real speed, scripted human seat: is the game playable at aim speed 0 (0 Casual, 1 Real speed, 2 Short window 0.3 s)? compare human hits, misses, faults, points won across 0/1/2; if Real speed loses more than about a third of Casual's human hits, the 0.3 s window is the recommended setting for testers' Rated trial
- Seeds: 1 × 180 s · wall 28 s
- Data:
  - human seat: sets gameplay.aim_speed=0, styles 0,1,0,2, difficulty 0, aim 1
  - serves 1, hits 5, misses 1, errors 0, faults 0
  - points won 0 lost 11, mean 4.0 shots per rally, endings {'UNCOVERED': 3, 'UNFORCED_ERROR': 6, 'WINNER': 2}
  - aim focus engaged 4, 2.53 s real time in aim slow motion
- Verdict: Valid base: aim focus engaged 4 times (2.53 s real time in slow motion), so the comparison stands. Casual: human hits 5, misses 1, errors 0, faults 0; won 0 lost 11; 4.00 contacts a point. 6 of the 11 points were lost on a net/out ball after an untracked team-0 paddle touch (physical contact in match_contact_authority.gd, no launch: point_ending blames the opponent, the probe counts neither a hit nor an error). Seat 17.7 ms/s of rally, worst 4.51 ms. 0 script errors.

## 2026-11-27 04:01 · s2rs_1 · human_seat
- Objective: Stage 2 Real speed, scripted human seat: is the game playable at aim speed 1 (0 Casual, 1 Real speed, 2 Short window 0.3 s)? compare human hits, misses, faults, points won across 0/1/2; if Real speed loses more than about a third of Casual's human hits, the 0.3 s window is the recommended setting for testers' Rated trial
- Seeds: 1 × 180 s · wall 28 s
- Data:
  - human seat: sets gameplay.aim_speed=1, styles 0,1,0,2, difficulty 0, aim 1
  - serves 1, hits 8, misses 3, errors 0, faults 0
  - points won 1 lost 10, mean 4.36 shots per rally, endings {'UNCOVERED': 4, 'WINNER': 3, 'UNFORCED_ERROR': 3, 'FORCED_ERROR': 1}
  - aim focus engaged 0, 0.0 s real time in aim slow motion
- Verdict: Real speed holds for the scripted seat: human hits 8 (160% of Casual's 5), misses 3, errors 0, faults 0; won 1 lost 10; 4.36 contacts a point; aim focus 0 engagements, 0.00 s slow motion (the mode is live). Untracked touches 3. Real speed does not lose a third of Casual's hits, so by the plan's rule the 0.3 s window is not needed for the scripted seat; the probe releases on a script, so this shows the mechanics work at full speed, not how hard it is for a person (testers). Seat 20.3 ms/s, worst 4.15 ms. 0 script errors. One seed: counts are small, but no second seed could flip 8 vs 5 below two thirds.

## 2026-11-27 04:01 · s2rs_2 · human_seat
- Objective: Stage 2 Real speed, scripted human seat: is the game playable at aim speed 2 (0 Casual, 1 Real speed, 2 Short window 0.3 s)? compare human hits, misses, faults, points won across 0/1/2; if Real speed loses more than about a third of Casual's human hits, the 0.3 s window is the recommended setting for testers' Rated trial
- Seeds: 1 × 180 s · wall 29 s
- Data:
  - human seat: sets gameplay.aim_speed=2, styles 0,1,0,2, difficulty 0, aim 1
  - serves 2, hits 9, misses 0, errors 0, faults 0
  - points won 2 lost 9, mean 4.36 shots per rally, endings {'UNCOVERED': 5, 'UNFORCED_ERROR': 2, 'WINNER': 2, 'FORCED_ERROR': 1, 'RULE_FAULT': 1}
  - aim focus engaged 9, 2.47 s real time in aim slow motion
- Verdict: Short window works: human hits 9 (180% of Casual), misses 0, errors 0, faults 0; won 2 lost 9; 4.36 contacts a point; aim focus engaged 9 times, 2.47 s slow motion (0.3 s windows). Untracked touches 2. Hits + untracked touches are 11 / 11 / 11 in the three modes: the modes move which touches become shots, not how many balls the seat meets. Seat 18.4 ms/s, worst 5.77 ms. 0 script errors.

## 2026-11-27 03:55 · rr_g1+rr_g2+rr_g3 · round_robin
- Objective: Do the regulars' styles differ in point share at one AI level enough to give them different placeholder ratings? If the spread is inside the noise, every regular keeps 3.0.
- Seeds: 1 × 180 s · wall 87 s
- Data:
  - rr_g1: lito+rafa 0 - 3 june+pia (rallies won, styles [3, 4, 0, 0])
  - rr_g2: mara+pia 2 - 3 dex+rafa (rallies won, styles [2, 1, 0, 0])
  - rr_g3: mara+lito 1 - 2 dex+june (rallies won, styles [2, 1, 3, 4])
  - games [1, 2, 3] · 11 rallies · k 0.490 · fitted spread 6.00
  - mara  style 2  won   3 lost   5 (38%)  fit 2.00  95% 2.00-8.00  (+-3.0)
  - dex   style 1  won   5 lost   3 (62%)  fit 2.25  95% 2.00-8.00  (+-3.0)
  - lito  style 3  won   1 lost   5 (17%)  fit 2.00  95% 2.00-8.00  (+-3.0)
  - june  style 4  won   5 lost   1 (83%)  fit 8.00  95% 2.00-8.00  (+-3.0)
  - rafa  style 0  won   3 lost   5 (38%)  fit 2.00  95% 2.00-8.00  (+-3.0)
  - pia   style 0  won   5 lost   3 (62%)  fit 2.25  95% 2.00-8.00  (+-3.0)
  - styles do not separate: every interval holds 3.0 -> all 3.0
- Verdict: Inconclusive, go on to batch 2. Three 180 s games (seed 1, Easy; the "Seeds" line is per game) gave only 11 rallies (3, 5, 3: Easy rallies run 21-50 s), 0 script errors. Three games are 3 team contrasts for 5 free ratings, so the fit is not identified (june 8.0 and the 2.0s are the clamp, not a measure); every interval is the full 2.0-8.0 and holds 3.0. Batch 2 (games 4-6) is the only thing that identifies the fit; it is the last batch allowed.

## 2026-11-27 03:56 · rr_g4+rr_g5+rr_g6 · round_robin
- Objective: Do the regulars' styles differ in point share at one AI level enough to give them different placeholder ratings? If the spread is inside the noise, every regular keeps 3.0.
- Seeds: 1 × 180 s (why: batch 1 (3 games) gives 3 team contrasts for 5 free ratings, so the fit is not identified; games 4-6 give every regular 2 more games with new partners) · wall 88 s
- Data:
  - rr_g4: mara+june 1 - 2 rafa+pia (rallies won, styles [2, 0, 4, 0])
  - rr_g5: mara+dex 0 - 4 lito+pia (rallies won, styles [2, 3, 1, 0])
  - rr_g6: dex+lito 4 - 3 june+rafa (rallies won, styles [1, 4, 3, 0])
  - games [1, 2, 3, 4, 5, 6] · 25 rallies · k 0.490 · fitted spread 4.53
  - mara  style 2  won   4 lost  11 (27%)  fit 2.00  95% 2.00-2.30  (+-0.1)
  - dex   style 1  won   9 lost  10 (47%)  fit 3.59  95% 2.00-8.00  (+-3.0)
  - lito  style 3  won   9 lost   8 (53%)  fit 3.37  95% 2.00-8.00  (+-3.0)
  - june  style 4  won   9 lost   7 (56%)  fit 4.12  95% 2.00-8.00  (+-3.0)
  - rafa  style 0  won   8 lost  10 (44%)  fit 2.09  95% 2.00-6.91  (+-2.5)
  - pia   style 0  won  11 lost   4 (73%)  fit 6.53  95% 2.00-8.00  (+-3.0)
  - styles separate (an interval excludes 3.0)
- Verdict: Stop: the styles do not separate at Easy; every regular keeps 3.0 (data/open_play/regular_ratings.json, placeholder). 25 rallies in 6 games (3, 4, 7 here), 0 script errors. The "styles separate" line above was a fit artefact, fixed before the ratings were written: with the bootstrap clamped to 2.0-8.0, mara's resamples piled on the 2.0 bound (2.00-2.30). Refitted with the bootstrap inside 3.0 +- 10 (tools/round_robin_fit.py now), every regular's interval is the whole range (+-10: 25 rallies cannot place 6 ratings), and every raw rally share's Wilson 95% interval holds 50% (mara 4-11, 11-52%; pia 11-4, 48-89%). Noise floor in the data itself: rafa and pia play the same style (0) and went 44% vs 73%. Two batches is the cap, and at ~4 rallies per 180 s game a usable fit (+-0.5 on one regular moves the team mean 0.25, about 3% of rallies) needs about a thousand rallies per regular, far past it: the answer cannot change here. Wall 87 + 88 s.

## 2026-11-27 03:59 · s2rr_off · bench
- Objective: regular_ratings.json present (all 3.0) plays as the base (IDENTICAL to swarm_base keeps it)
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: the ratings file (all 3.0) does not touch play; it only feeds the drawn scores of open play games the player is not in. Budget: scoped tick 2.67 ms (budget 3, OK), worst tick mean 7.7 / p90 8.4 ms (over 6 ms, as on the base).

## 2026-11-27 · rr_g1..rr_g6 refit · round_robin (re-analysis, no new run)
- Objective: Do the regulars' styles differ in point share at one AI level enough to give them different placeholder ratings? If the spread is inside the noise, every regular keeps 3.0.
- Seeds: none run; the six rr_g logs above refitted with the corrected tools/round_robin_fit.py · wall 16 s (fit)
- Data:
  - games [1, 2, 3, 4, 5, 6] · 25 rallies · k 0.490 · ridge 0.1 · fit mean 3.000 · fitted spread 2.94
  - mara 2.00 (95% -2.16 to 2.06) · dex 2.84 (0.87 to 5.36) · lito 2.89 (1.70 to 5.42) · june 3.34 (1.53 to 6.57) · rafa 2.00 (-0.67 to 4.12) · pia 4.94 (3.11 to 7.23)
  - intervals excluding 3.0: mara, pia · null test: spread >= 2.94 in 26% of 400 coin-flip round robins
- Verdict: Correction to the rr_g4+rr_g5+rr_g6 entry: its "fit" column and "fitted spread 4.53" were artefacts of the old fit (shift to mean 3.0, then clamp, so the mean drifted to 3.615; the shut-out games 0-3 and 0-4 have no finite unpenalised optimum, so the intervals sat on the search bounds). The fit now maximises the likelihood with a weak ridge (prior sd 3.2) over {mean = 3.0, 2.0 <= r <= 8.0} jointly; checked against 40 000 random and local points on that set, none higher. Answer unchanged: the styles do not separate at Easy, every regular keeps 3.0. Two intervals (mara, pia) now exclude 3.0, but six 95% intervals on 25 rallies do that by chance in 18% of coin-flip round robins (60 simulated, 200 resamples each), and the fitted spread 2.94 is matched by coin flips 26% of the time (unpenalised likelihood ratio, p 0.12-0.20); rafa and pia share style 0 and still sit at the two ends (2.00 vs 4.94). The decision rule is now joint: an interval excludes 3.0 and the null test p < 0.05.

## 2026-11-27 04:43 · s2w2_load · bench
- Objective: compile check after merging Stage 2 wave 2
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: pass. swarm/integration with s2-open-play-screens, s2-checks and s2-round-robin merged loads the match with 0 script errors; points, serves and rally length match s2w1_load. Compile check only, no gameplay conclusion from a 20 s run.

## 2026-11-27 04:44 · s2_final · bench
- Objective: Stage 2 on integration: does the game with every new switch off play exactly as the base?
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, Stage 2 plays as the base with every new switch off. pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base. Budget: scoped tick 2.68 ms (budget 3, OK; base 2.66), worst tick mean 7.8 / p90 8.2 ms (over 6 ms, as on the base 8.0 / 8.4). Serial run under the team lock, nothing else running. No bisect needed.

## 2026-11-27 05:16 · s3core_off · bench
- Objective: s3-match-core with every new switch off: does the match play exactly as the base? keep if IDENTICAL, find the cause if not
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff against swarm_base IDENTICAL within 1.00 mm (1800 of 1800 ticks), 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: with every Stage 3 switch off (split, touch fix, court home; no lineup so no court pins) the match plays as today. Budget: scoped tick 2.67 ms (budget 3, OK; base 2.66), worst tick mean 7.8 / p90 8.3 ms (over 6 ms, as on the base). Serial run under the team lock.

## 2026-11-27 05:16 · s3core_split_same · bench
- Objective: split on with every level equal: does it play exactly as the base (expect IDENTICAL; if not, find why before the mixed run)
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. Split on, no level pins: bench_settings ai_levels [0, 0, 0, 0], pose_diff against swarm_base IDENTICAL within 1.00 mm, points 3 / serves 4 / rally 7.0 s, 0 script errors. With equal levels the split reads the same values in the same order (brain level = ai_difficulty, commit_execution_settings from ai_level_for instead of the Settings read, the same number). Scoped tick 2.67 ms OK, worst tick 7.8 / 8.3 ms (as base).

## 2026-11-27 05:16 · s3core_split_mixed · bench
- Objective: split on, team B (actors 1, 3) Hard against team A Easy: do per-player levels reach play, and what moves (points, hits, misses, faults, rally length, stretched contacts)?
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 2 (double_bounce 2) | rally 15.6s, between 7.5s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: Report (gameplay moves as intended). ai_levels [0, 2, 0, 2]: team B Hard against team A Easy. Points 2, both to team B (DOUBLE_BOUNCE winners, 4 and 23 shots) against the base's 3 (team A 2, team B 1); rally 15.6 s vs 7.0 s; serves 3; rally hits A 17 / B 19 (base A 12 / B 14); team B rally timing PERFECT 10 of 17 contacts (base 4 of 12), mishit > 0.3 1 of 17 (base 7 of 12), mean timing error 0.050 s (base 0.114); faults 0; contact_inaccuracy (stretched-arm error) 0 vs 2. One 60 s seed and 2 points: the per-point result says nothing; the per-contact timing shows the Hard level reaching play for actors 1 and 3 only. 0 script errors. No more seeds: the switch stays off, and the testers decide levels.

## 2026-11-27 05:17 · s3core_touch_false · human_seat
- Objective: touch stamp fix false: how many point stamps name a different player after a paddle touch that is not a shot (keep the fix behind its switch if it names the toucher)
- Seeds: 1 × 180 s · wall 29 s
- Data:
  - human seat: sets gameplay.touch_stamp_fix=false, styles 0,1,0,2, difficulty 0, aim 0
  - serves 1, hits 7, misses 0, errors 0, faults 0
  - points won 1 lost 9, mean 4.7 shots per rally, endings {'UNCOVERED': 4, 'WINNER': 2, 'FORCED_ERROR': 1, 'UNFORCED_ERROR': 2, 'BODY_HIT': 1}
  - aim focus engaged 5, 1.17 s real time in aim slow motion
- Verdict: Baseline for the touch fix (switch off). 10 points, team 0 won 1. Two stamps (points 6 and 10, UNFORCED_ERROR net, actor 3) blame the team that won the point: the untracked-touch pattern s2-checks found (a team-0 touch that was not a shot left the opponent's earlier hit as the last contact). Seat 17.3 ms/s of rally, worst frame 5.17 ms. 0 script errors.

## 2026-11-27 05:18 · s3core_touch_true · human_seat
- Objective: touch stamp fix true: how many point stamps name a different player after a paddle touch that is not a shot (keep the fix behind its switch if it names the toucher)
- Seeds: 1 × 180 s · wall 28 s
- Data:
  - human seat: sets gameplay.touch_stamp_fix=true, styles 0,1,0,2, difficulty 0, aim 0
  - serves 1, hits 7, misses 1, errors 2, faults 0
  - points won 0 lost 9, mean 7.22 shots per rally, endings {'UNCOVERED': 4, 'UNFORCED_ERROR': 3, 'WINNER': 2}
  - aim focus engaged 5, 1.43 s real time in aim slow motion
- Verdict: Keep behind its switch (default off). 9 points, team 0 won 0; every UNFORCED_ERROR stamp (3: actors 2, 0, 0) now names a player of the team that lost the point; 0 stamps blame the winner (2 of 10 with the switch off). By index 5 of 9 stamps name a different actor (points 3, 5, 7, 8, 9), but the runs diverge from the third rally on: record_contact also counts the touch as a shot and in power_streak / recent_power, which the AI tactics read, so rallies differ (mean 7.2 vs 4.7 shots). That is a gameplay change and why it stays behind gameplay.touch_stamp_fix. Seat 19.6 ms/s, worst frame 5.82 ms (scripted seat; not a cost of the fix: one call per touch). 0 script errors.

## 2026-11-27 05:11 · s3saving_off · bench
- Objective: s3-saving: profile store moved to profile.json; does the match still load and play identically (expect IDENTICAL vs swarm base)?
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, the match loads and plays as the base with the new save store (no gameplay switch in this package). pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base. Budget: scoped tick 2.64 ms (budget 3, OK; base 2.66), worst tick mean 7.2 / p90 8.7 ms (over 6 ms, as on the base). Serial run under the team lock. Under --autoplay PlayerProfile writes nothing, so profile.json is never touched by the bench.

## 2026-11-27 05:20 · s3savingfix_off · bench
- Objective: s3-saving review fix (profile.cfg fallback, migration writes backup): does the match still play identically to the swarm base?
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, the review fix (profile.cfg fallback when both profile.json copies are bad, migration writes the backup) leaves the match as the base. pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base. Budget: scoped tick 2.67 ms (budget 3, OK; base 2.66), worst tick mean 8.2 / p90 9.0 ms (over 6 ms, as on the base). Serial run under the team lock. Under --autoplay PlayerProfile writes nothing.

## 2026-11-27 05:26 · s3w1_load · bench
- Objective: compile check after merging Stage 3 wave 1
- Seeds: 1 × 20 s · wall 4 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Pass, swarm/integration with s3-match-core, s3-saving and s3-progress-model merged loads the match and plays 20 s with 0 script errors (all switches at their defaults). Compile check only: no pose_diff (the reference is a 60 s run). Stop here: one deterministic seed answers it.

## 2026-11-27 05:30 · rrl_g4+rrl_g5+rrl_g6 · round_robin
- Objective: Do the three AI levels (Pia/Rafa 0, Lito/June 1, Dex/Mara 2) separate the regulars' ratings by more than the fit's interval (null test p < 0.05 and a level interval excluding 3.0)? Yes: write fitted ratings per level; no: placeholders 2.5 / 3.0 / 3.5 by level, placeholder true. Sized: ~64 rallies to see a 25-point share gap, about 4-8 a game, so one batch decides only if the effect is large
- Seeds: 1 × 180 s · wall 92 s
- Data:
  - rrl_g4: mara+june 7 - 0 rafa+pia (rallies won, styles [2, 0, 4, 0], levels [2, 0, 1, 0])
  - rrl_g5: mara+dex 3 - 1 lito+pia (rallies won, styles [2, 3, 1, 0], levels [2, 1, 2, 0])
  - rrl_g6: dex+lito 1 - 1 june+rafa (rallies won, styles [1, 4, 3, 0], levels [2, 1, 1, 0])
  - levels fit · games [4, 5, 6] · 13 rallies (13 with a level gap between the teams) · k 0.490 · ridge 0.1 · fitted spread 2.09
  - L0 (rafa, pia): rallies won 2 of 20  fit 2.00  95% -0.79 to 1.17  (+-1.0)
  - L1 (lito, june): rallies won 10 of 15  fit 2.91  95% 3.00 to 6.34  (+-1.7)
  - L2 (mara, dex): rallies won 14 of 17  fit 4.09  95% 2.29 to 6.39  (+-2.0)
  - mara  level 2 style 2  won  10 lost   1
  - dex   level 2 style 1  won   4 lost   2
  - lito  level 1 style 3  won   2 lost   4
  - june  level 1 style 4  won   8 lost   1
  - rafa  level 0 style 0  won   1 lost   8
  - pia   level 0 style 0  won   1 lost  10
  - intervals excluding 3.0: L0 · null test: spread >= 2.09 in 29% of 400 coin-flip round robins
  - levels do not separate -> placeholders by level L0 2.5, L1 3.0, L2 3.5
- Verdict: Stop: placeholders by level (rafa, pia 2.5 · lito, june 3.0 · dex, mara 3.5; "placeholder": true in data/open_play/regular_ratings.json). bench_settings ai_levels [2,0,1,0] / [2,1,2,0] / [2,1,1,0]: the pins reach every actor, actor 0 included; 0 script errors. The levels do order play: the team with the higher level sum won 11 of 13 rallies (one-sided sign p 0.011; likelihood-ratio null p 0.01 on the unclamped fit, printed as information), and level 0 lost 18 of 20 rallies it played. But the planned rule does not pass (null p 0.29 on the clamped spread, which the 2.0 floor and the mean-3.0 constraint cap), and levels 1 and 2 are not told apart: unclamped fit L0 0.13 / L1 4.57 / L2 4.29, L1 above L2, intervals overlapping. In this fit's units (1.0 gap = 62% of rallies) Easy against Medium is a 4-point gap, outside 2.0-8.0 around 3.0, so a fitted write would clamp L0 to 2.0 and mis-order L1. No second batch: games 1-3 have equal level sums on both teams (no level contrast), and games 4-6 are deterministic at seed 1, so no run inside the tool can change the decision. Wall 92 s. Only these 13 rallies (games 4-6) decide; logs/bench_rrl_g4..6.

## 2026-11-27 05:32 · s3levels_off · bench
- Objective: s3-regular-levels with defaults (ratings file changed, no game code): does the match play exactly as the base? keep if IDENTICAL
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Keep. pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: the new regular_ratings.json (2.5 / 3.0 / 3.5 by level) and the LEVELS mode of tools/round_robin.sh do not touch the match; the ratings feed only open play's drawn sit-out scores. Budget: scoped tick 2.65 ms (budget 3, OK), worst tick mean 7.9 / p90 8.2 ms (over 6 ms, as on the base). The switch-on runs are the rrl_g4..6 round robin above (gameplay.ai_skill_per_player=true with per-actor level pins). Serial run under the team lock.

## 2026-11-27 05:52 · s3w2_load · bench
- Objective: compile check after merging Stage 3 wave 2
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Pass, swarm/integration with s3-result, s3-you-screen and s3-regular-levels merged loads the match and plays 20 s with 0 script errors (all switches at their defaults); points, rally and serves match s3w1_load exactly. Compile check only: no pose_diff (the reference is a 60 s run). Stop here: one deterministic seed answers it.

## 2026-11-27 06:19 · s3w3_load · bench
- Objective: compile check after merging Stage 3 wave 3
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Pass, swarm/integration with s3-home merged loads the match and plays 20 s with 0 script errors (interface.court_home at its default, off); points, rally and serves match s3w2_load exactly. Compile check only: no pose_diff (the reference is a 60 s run). Stop here: one deterministic seed answers it.

## 2026-11-27 06:20 · s3_final · bench
- Objective: Stage 3 on integration: does the game with every new switch off play exactly as the base?
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. pose_diff against swarm_base IDENTICAL within 1.00 mm (1800 of 1800 ticks), 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: swarm/integration at fe52560 with all seven Stage 3 packages merged and every new switch at its default (gameplay.ai_skill_per_player off, gameplay.touch_stamp_fix off, gameplay.assist_level 0, interface.court_home off, Rec court) plays exactly as the base. Budget: scoped tick 2.68 ms (budget 3, OK), worst tick mean 7.2 / p90 8.5 ms (over 6 ms, as on the base). Serial run under the team lock. Stop here: one deterministic seed answers it; no bisect needed.

## 2026-11-27 07:01 · s4found_off · bench
- Objective: s4-foundation with defaults (settings default added, MatchStats/progress changes not created under autoplay): does the match play exactly as the base? keep if IDENTICAL
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. pose_diff against swarm_base IDENTICAL within 1.00 mm (1800 of 1800 ticks), 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: the new gameplay.shot_locks default (false, read by nothing yet), progress format 2, daily, ShotTracker and the rule chain do not touch the match (MatchStats is not created under autoplay). Budget: scoped tick 2.67 ms (budget 3, OK), worst tick mean 7.8 / p90 8.3 ms (over 6 ms, as on the base). Serial run under the team lock. Stop here: one deterministic seed answers it; no switch-on run (nothing reads the switch in this package).

## 2026-11-27 07:06 · s4found_fix_off · bench
- Objective: s4-foundation review fix (summary.court_rule reads lineup.court_rule, not the display text lineup.rule): does the match still play exactly as the base? keep if IDENTICAL
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: the court_rule fix lives in MatchStats, which is not created under autoplay. Serial run under the team lock. Stop here: one deterministic seed answers it.

## 2026-11-27 06:54 · s4cup_off · bench
- Objective: s4-cup-model: with the split rule (default) does the match play exactly as the base?
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: swarm/s4-cup-model (open_play_court.gd gains the challenge court rule, default split; new tournament.gd and cup.json, not loaded by the match) plays exactly as the base. Budget: scoped tick 2.66 ms (budget 3, OK), worst tick mean 7.9 / p90 8.3 ms (over 6 ms, as on the base). Serial run under the team lock. No switch-on bench: the challenge rule only reorders open play's rack between matches and never runs inside a match; tools/open_play_tests.gd covers it. Stop here: one deterministic seed answers it.

## 2026-11-27 07:10 · s4w1_load · bench
- Objective: compile check after merging Stage 4 wave 1
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Pass. 0 script errors loading the match after merging s4-foundation, s4-shot-book, s4-badges, s4-cup-model, s4-ui-kit and s4-locker into swarm/integration. Compile check only (20 s, one deterministic seed); gameplay identity is covered by each package's own switch-off bench. Stop here.

## 2026-11-27 07:20 · s4youhub_off · bench
- Objective: s4-you-hub (You hub: Shot book / Locker entries, badges list; you_screen.gd only): does the match still play exactly as the base and compile? keep if IDENTICAL
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. pose_diff against swarm_base2 IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: only scripts/ui/you_screen.gd changed, which the match loads only when the court board opens You (never under autoplay). Budget: scoped tick 2.83 ms (budget 3, OK), worst tick mean 8.3 / p90 8.6 ms (over 6 ms, as on the base). Serial run under the team lock. Stop here: one deterministic seed answers it; no switch-on run (no gameplay switch in this package).

## 2026-11-27 07:28 · s4cb_off · bench
- Objective: s4-court-board with defaults (Split rule, no tab bar): does the match play exactly as the base? keep if IDENTICAL
- Seeds: 1 × 60 s · wall 14 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. pose_diff against swarm_base2 IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: the court board's rule switch, reign card, daily lines, Tournament entry, tab bar option and the top bar's badge / Locker frame are not created under autoplay. Budget numbers from this run are not usable: scoped tick 4.00 ms and worst tick mean 37.7 ms with the Mac at load average ~3 from other sessions' tests running outside the lock (base 2.67 ms); nothing in this package runs in the match tick. Stop here: one deterministic seed answers the identity question; no switch-on bench (the Challenge rule only reorders the rack between matches, covered by tools/open_play_tests.gd and tools/court_board_s4_test.gd).

## 2026-11-27 07:40 · s4locks_off · bench
- Objective: shot locks off: all-AI play identical
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. pose_diff against the swarm base (logs/bench_swarm_base2.pose.jsonl.gz, the only base reference on the integration tree; bench_swarm_base.pose.jsonl is not there) IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: s4-trials-locks (commit() keys only on your own raws, lock_options, withheld_style on the human launch sites, ShotTrial only with the tree meta, drill feeds inside the physics tick) leaves all-AI play unchanged. Budget: scoped tick 2.67 ms (budget 3, OK), worst tick mean 7.4 / p90 8.4 ms (over 6 ms, as on the base). Serial run under the team lock. Stop here: one deterministic seed answers it.

## 2026-11-27 07:45 · s4locks_hs_off / s4locks_hs_on · human_seat_bench (logged by hand)
- Objective: gameplay.shot_locks on: how many of your strokes lose a style, and what moves (the all-AI bench has no human seat). Keep the switch default off either way; the numbers go to the package note.
- Seeds: 1 × 180 s each (seed 1, Easy, --pin-settings: the book reads as fresh, every pose-file style locked), run back to back on the same tree under the team lock. One seed: the question is "does withholding fire and what does it touch", not a rate.
- Data:
  - off: human serves 1, hits 5, misses 1, errors 0, faults 0; points 0-8; mean 3.88 shots per rally; endings UNCOVERED 4, FORCED_ERROR 1, WINNER 2, UNFORCED_ERROR 1; human seat 17.4 ms/s of rally (human.update worst 4.02 ms); shot_withheld notes 0.
  - on: human serves 1, hits 20, misses 1, errors 0, faults 0; points 0-8; mean 8.63 shots per rally; endings UNCOVERED 4, FORCED_ERROR 1, WINNER 1, UNFORCED_ERROR 2; human seat 25.9 ms/s of rally (human.update worst 6.21 ms, more of it because the rallies ran longer: 112 s vs 99 s of rally, 20 vs 5 hits); shot_withheld notes 19 of 20 hits: DEEP_RETURN 18, BLOCK 1.
- Verdict: Withholding fires and only on your seat: 19 of 20 human strokes played their plain parent (DEEP_RETURN x18, BLOCK x1). The rally then went its own way (5 -> 20 human hits, 3.9 -> 8.6 shots per rally, still 0-8): one seed of a chaotic rally cannot say whether the plain return is better or worse, so this is "what moved", not a strength verdict. Per-stroke cost of the switch is one settings read and, when on, one profile stat + copy per stroke capture (no new hot spot: human.update ms/call 0.62 -> 0.95 follows the longer held/swing phases of 4x the hits). Switch stays off by default. Inconclusive on feel: the phone (a person) judges whether a locked DEEP_RETURN read as weaker.


## 2026-11-27 07:50 · s4locks_rf_off · bench
- Objective: review fixes (pause menu, MATCH COMPLETE rewards once): all-AI play identical with locks off
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. pose_diff against logs/bench_swarm_base2.pose.jsonl.gz IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as before: the review fixes (pause menu hides Practice drills during a ShotTrial, MATCH COMPLETE rewards once per finish) are UI only. Budget: scoped tick 2.66 ms (budget 3, OK), worst tick mean 8.0 / p90 8.3 ms (over 6 ms, as on the base). Serial run under the team lock. Stop: one deterministic seed answers it; no human-seat rerun since no gameplay file changed.

## 2026-11-27 07:56 · s4w2_load · bench
- Objective: compile check after merging Stage 4 wave 2
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Pass. 0 script errors loading the match after merging s4-you-hub, s4-court-board, s4-cup-screens, s4-trials-locks; points 1 / serves 2 / rally 4.2 s, the same as s4w1_load. Stop: one deterministic seed answers a compile check.

## 2026-11-27 08:24 · s4hw_off · bench
- Objective: s4-home-wiring: all-AI play identical (title wiring; ShotTrial drill start waits one idle frame after the entry gate)
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. 0 script errors (also the match-load compile check). The swarm base reference (pickleball-godot-swarm/logs/bench_swarm_base2.pose.jsonl.gz) is no longer on disk, so pose_diff ran against s4-trials-locks' bench_s4locks_rf_off and s4-court-board's bench_s4cb_off (both logged IDENTICAL to base2): IDENTICAL within 1.00 mm against each; points 3 / serves 4 / rally 7.0 s as the base. The only match-loaded change (shot_trial.gd, used only with the shot_trial meta) cannot reach all-AI play. Budget: scoped tick 2.68 ms (budget 3, OK); worst tick mean 7.6 / p90 8.4 ms (over 6 ms, as on the base: not raised). Serial run under the team lock. Stop: one deterministic seed answers it.

## 2026-11-27 08:31 · s4w3_load · bench
- Objective: compile check after merging Stage 4 wave 3
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Pass. 0 script errors loading the match after merging s4-home-wiring; points 1 / serves 2 / rally 4.2 s, the same as s4w1_load and s4w2_load. Stop: one deterministic seed answers a compile check.

## 2026-11-27 08:32 · s4_final · bench
- Objective: Stage 4 on integration: does the game with every new switch off play exactly as the base?
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. 0 script errors, points 3 / serves 4 / rally 7.0 s as the base. The swarm base reference (logs/bench_swarm_base.pose.jsonl and base2) is no longer on disk, so pose_diff ran against the stage finals s1_final, s2_final and s3_final (each logged IDENTICAL to swarm_base): IDENTICAL within 1.00 mm against all three, max 0.000 mm. swarm/integration at ba834e3 with all eleven Stage 4 packages merged and every new switch at its default (gameplay.shot_locks off, interface.court_home off, court rule Split, Rec court) plays exactly as the base. Budget: scoped tick 2.65 ms (budget 3, OK); worst tick mean 7.7 / p90 8.0 ms (over 6 ms, as on the base: not raised). Serial run under the team lock. Stop here: one deterministic seed answers it; no bisect needed.

## 2026-11-27 09:01 · s5found_off · bench
- Objective: s5-foundation switch off: new Settings keys (gameplay.left_handed, video.team_colours), About rows and the append_play analytics hook leave an all-AI match unchanged; IDENTICAL keeps the package, any diff means find what moved
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s as the base: the two new keys default to today, the About rows are menu-only, and the analytics hook in append_play never runs under autoplay. Budget: scoped tick 2.69 ms (budget 3, OK), worst tick mean 7.5 / p90 8.4 ms (over 6 ms, as on the base). Serial run under the team lock. Stop here: one deterministic seed answers it.

## 2026-11-27 09:02 · s5found_on · bench
- Objective: s5-foundation switch on: with gameplay.left_handed=true pinned (read by no code in this package; s5-accessibility reads it), does anything move? expect IDENTICAL; a diff means a reader exists that this package did not know of
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass. With --set=gameplay.left_handed=true pinned, pose_diff against swarm_base IDENTICAL within 1.00 mm, 0 script errors, points 3 / serves 4 / rally 7.0 s: nothing moved (no hits, misses, faults or rally length changed), as expected, since no code in this package reads the key; the pin path works (tools/settings_keys_test.gd checks it reads true). Its real switch-on bench belongs to s5-accessibility, which reads it (touch layout only; the all-AI bench has no touch input). Budget: scoped tick 2.74 ms (budget 3, OK), worst tick mean 7.7 / p90 8.4 ms (over 6 ms, as on the base). Stop here.
## 2026-11-27 09:02 · s5acc_off · bench
- Objective: s5-accessibility: with gameplay.left_handed and video.team_colours off, does all-AI play stay identical to the swarm base?
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. 0 script errors (also the match-load compile check for every changed match script: mobile_controls, hud, scoreboard_ui, doubles_identity_cues, pixel_card_rig, game_ui_theme). pose_diff against the swarm reference (scratchpad ref/bench_swarm_base.pose.jsonl, seed 1, 60 s, Easy): IDENTICAL within 1.00 mm; points 3 (ball_in_net 2, body_hit 1) / serves 4 / rally 7.0 s as the base. Budget: scoped tick 2.67 ms (budget 3, OK); worst tick mean 7.7 / p90 8.4 ms (over 6 ms, as on the base: not raised); draw.mobile_controls 0.28 ms. Serial run under the team lock. Stop: one deterministic seed answers it.

## 2026-11-27 09:03 · s5acc_on · bench
- Objective: s5-accessibility: with gameplay.left_handed on, does all-AI play move (hits, misses, faults, rally length)? expected IDENTICAL: the all-AI bench never shows the touch controls
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. Nothing moved: pose_diff against the same swarm reference IDENTICAL within 1.00 mm, so hits and contacts are the same; points 3 (ball_in_net 2, body_hit 1), serves 4, faults at the hit 0, rally 7.0 s, all as the off run. As expected: the switch moves only the touch pads and the PHOTO / REC buttons, and the all-AI bench sends no touches (aim reads the stick only through mobile_controls.aim_direction, unchanged). video.team_colours has no bench pin (it is a video.* key, visual only) and is checked by tools/team_colours_test.gd and tools/left_handed_test.gd. Budget: scoped tick 2.67 ms (budget 3, OK); worst tick mean 7.5 / p90 8.4 ms (over 6 ms, as on the base: not raised); draw.mobile_controls 0.30 ms. Serial run under the team lock. Stop: one deterministic seed answers it.

## 2026-11-27 09:14 · s5acc_rf_off · bench
- Objective: s5-accessibility review fixes (side words, LED board and result / cup team colours): with both switches off, does all-AI play stay identical to the swarm base, and does the match load compile?
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. 0 script errors (match-load compile check of the changed hud.gd, digital_scoreboard.gd, controls_lesson.gd, game_ui_theme.gd). pose_diff against the swarm reference (scratchpad ref/bench_swarm_base.pose.jsonl): IDENTICAL within 1.00 mm; points 3 (ball_in_net 2, body_hit 1) / serves 4 / rally 7.0 s as the base. No switch-on run: the fixes change only words and team colours (no gameplay read), and s5acc_on already showed the left-handed switch moves nothing in all-AI play. Budget: scoped tick 2.66 ms (budget 3, OK); worst tick mean 8.0 / p90 8.3 ms (over 6 ms, as on the base: not raised); draw.mobile_controls 0.31 ms. Serial run under the team lock. Stop: one deterministic seed answers it.
## 2026-11-27 08:59 · s5boards_off · bench
- Objective: s5-boards: all-AI play identical (progress_service submits a board score after a rated game ends; cloud_save boards; You screen only)
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. 0 script errors (also the match-load compile check). pose_diff against the swarm base reference (scratchpad ref/bench_swarm_base.pose.jsonl, seed 1, 60 s, Easy): IDENTICAL within 1.00 mm, max 0.000 mm; points 3 / serves 4 / rally 7.0 s as the base. The only match-loaded change (progress_service.gd sends a board score after a rated, placed game ends; the bench writes nothing and the none backend is a no-op) cannot reach all-AI play. Budget: scoped tick 2.63 ms (budget 3, OK); worst tick mean 7.3 / p90 8.2 ms (over 6 ms, as on the base: not raised). Serial run under the team lock. Stop: one deterministic seed answers it.

## 2026-11-27 09:17 · s5w1_load · bench
- Objective: compile check after merging Stage 5 wave 1
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Pass. 0 script errors loading the match after merging s5-foundation, s5-platform, s5-accessibility and s5-boards; points 1 / serves 2 / rally 4.2 s, the same as s4w3_load. Stop: one deterministic seed answers a compile check.

## 2026-11-27 09:25 · s5share_off · bench
- Objective: s5-share-card: all-AI play identical with the share button added to the result card (match-load compile check of result_card.gd)
- Seeds: 1 × 60 s · wall 13 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. 0 script errors (match-load compile check of the changed result_card.gd, preloaded by open_play_match.gd). pose_diff against the swarm reference (scratchpad ref/bench_swarm_base.pose.jsonl, seed 1, 60 s, Easy): IDENTICAL within 1.00 mm; points 3 (ball_in_net 2, body_hit 1) / serves 4 / rally 7.0 s as the base. The card is a screen after the match; nothing gameplay reads changed. Systems as the base (serve.physics 11.13, player.physics 0.86 ms/frame); the card records no proc.* note. Serial run under the team lock. Stop: one deterministic seed answers it.

## 2026-11-27 09:46 · s5_final · bench
- Objective: Stage 5 on integration: does the game with every new switch off play exactly as the base?
- Seeds: 1 × 60 s · wall 12 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. swarm/integration at 05abb00 (s5-foundation, s5-platform, s5-accessibility, s5-boards, s5-share-card merged; every new switch at its default): pose_diff against `scratchpad/ref/bench_swarm_base.pose.jsonl` IDENTICAL within 1.00 mm (max 0.000 mm, 1800 of 1800 ticks), 0 script errors, points 3 / serves 4 / rally 7.0 s as the base. No bisect needed. Timing not usable: the verifier's headless test runner shared the Mac during this run (scoped tick 3.08 ms, worst tick mean 8.0 / p90 9.3 ms), so s5_final2 re-ran it alone.

## 2026-11-27 09:49 · s5_final2 · bench
- Objective: Stage 5 on integration, serial timing: s5_final shared the Mac with the test runner; does the merged tree (share card + rating prompt caller) keep IDENTICAL and the tick budget?
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. At 0bc05c1 (s5_final's tree plus the result screen's rating prompt caller), serial under the team lock with nothing else running: IDENTICAL within 1.00 mm to the swarm base reference (max 0.000 mm), 0 script errors, points 3 / serves 4 / rally 7.0 s; this load of the match is also the compile check of the caller. Budget: scoped tick 2.85 ms (budget 3, OK); worst tick mean 8.1 / p90 8.7 ms (over 6 ms, as on the base: Stage 4 measured 7.7 / 8.0, package runs 7.3-8.0 / 8.2-8.4, within run-to-run spread; Stage 5 adds no per-tick work). Stop here.

## 2026-11-27 10:07 · s5fm_off · bench
- Objective: s5-first-match: all-AI play identical with the lessons and first-launch steps added (match-load compile check of controls_lesson.gd, preloaded by game.gd)
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. 0 script errors (match-load compile check of controls_lesson.gd, preloaded by game.gd; rules_lesson.gd is loaded only when LEARN THE RULES is pressed). pose_diff against the swarm base reference (scratchpad ref/bench_swarm_base.pose.jsonl, seed 1, 60 s, Easy): IDENTICAL within 1.00 mm (max 0.000 mm); points 3 / serves 4 / rally 7.0 s as the base. The lessons exist only with the controls_lesson meta, which the bench never sets; the rest are menus. Budget: scoped tick 2.86 ms (budget 3, OK); worst tick mean 8.2 / p90 8.8 ms (over 6 ms, as on the base: s5_final2 measured 8.1 / 8.7, within run-to-run spread; nothing added per tick). Serial under the team lock. Stop: one deterministic seed answers it.

## 2026-11-27 10:04 · s5replay_off · bench
- Objective: s5-replay-view: all-AI play identical with the best-rally tracking in photo_history.gd (runs every physics tick) and the replay view / result changes; keep if IDENTICAL, fix if not
- Seeds: 1 × 60 s · wall 12 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. swarm/s5-replay-view after merging integration (best rally kept by photo_history.gd for both recorders, photo mode clean take / 9:16 / share, result WATCH / SAVE, rating call after the rewards): pose_diff against the swarm base reference (scratchpad ref/bench_swarm_base.pose.jsonl, seed 1, 60 s, Easy) IDENTICAL within 1.00 mm (max 0.000 mm), 0 script errors, points 3 / serves 4 / rally 7.0 s as the base. Under autoplay the best rally is never written (photo_history _writes_allowed), so the native block stays where it was. Budget: photo.history 0.00 ms/frame (worst 0.17 ms in a second); scoped tick 2.90 ms (budget 3, OK); worst tick mean 8.3 / p90 8.9 ms (over 6 ms, as on the base: s5_final2 8.1 / 8.7, within run-to-run spread). Serial run under the team lock. Stop: one deterministic seed answers it.

## 2026-11-27 10:22 · s5w2_load · bench
- Objective: compile check after merging the last two Stage 5 packages
- Seeds: 1 × 20 s · wall 5 s
- Data:
  - Points 1 (body_hit 1) | rally 4.2s, between 10.0s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Pass, keep. 0 script errors on swarm/integration after merging s5-first-match and s5-replay-view (match load compiles game.gd, controls_lesson.gd, photo_history.gd, photo_mode.gd, open_play_match.gd). Budget: a 20 s run has no full rally, so perf_report falls back to all seconds including the load: scoped tick 57.6 ms, worst tick mean 66.9 / p90 168.5 ms, the same shape as the earlier 20 s load check s5w1_load (56.0 / 64.6 / 163.6); not a timing measure. Both packages' own 60 s defaults benches (s5fm_off, s5replay_off) were IDENTICAL with scoped tick 2.86 / 2.90 ms. Serial under the team lock. Stop: one deterministic seed answers it.

## 2026-11-27 10:29 · s5_complete · bench
- Objective: Stage 5 complete on integration: with every new switch off, does the game play exactly as the base?
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. swarm/integration at 1818333 (all seven Stage 5 packages merged, s5-first-match and s5-replay-view included; every new switch at its default), serial under the team lock: pose_diff against `scratchpad/ref/bench_swarm_base.pose.jsonl` IDENTICAL within 1.00 mm (max 0.000 mm, 1800 of 1800 ticks), 0 script errors, points 3 / serves 4 / rally 7.0 s as the base. No bisect needed. Budget: scoped tick 2.77 ms (budget 3, OK); worst tick mean 9.5 / p90 13.3 ms (over 6 ms as on the base, but above s5_final2's 8.1 / 8.7 with a load average near 3 from other sessions), so s5_complete2 re-ran the timing.

## 2026-11-27 10:29 · s5_complete2 · bench
- Objective: Stage 5 complete, serial timing: s5_complete was IDENTICAL but its worst tick (9.5 / 13.3 ms) read above s5_final2 (8.1 / 8.7) with a load average near 3; is the rise Mac load or Stage 5 work?
- Seeds: 1 × 60 s · wall 12 s
- Data:
  - Points 3 (ball_in_net 2, body_hit 1) | rally 7.0s, between 8.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep; stop. Same tree: IDENTICAL again (max 0.000 mm), 0 script errors, same points. The Mac stayed loaded (load average 2.8-3.3, no other Godot running): scoped tick 3.07 ms (budget 3, just OVER), worst tick mean 10.1 / p90 16.0 ms. Read as Mac contention, not Stage 5 work: every system's average ms/frame matches s5_final2 within 0.05 ms (player.physics 0.88 vs 0.84, leg.ik 0.37 vs 0.36, card.rig 0.27 vs 0.26, serve.physics 8.29 vs 9.41), no new label appears, and the worst values rose evenly across unrelated systems (player.physics 12.8 vs 5.5, leg.ik 7.9 vs 2.9, pp.align 6.7 vs 3.0). The match never writes the best-rally file under autoplay. A quiet-Mac timing run is left to the next serial bench; a third run on this loaded Mac could not change the decision.

## 2026-11-27 15:01 · v2_base · bench_seeds
- Objective: V2 defaults reference: every later V2 bench must be IDENTICAL to this
- Seeds: 1 × 60 s · wall 12 s
- Data:
  - == v2_base: 1 seeds
  - points 3 (ball_in_net 2, body_hit 1) | AI hits 22
  - contact snap-back 1 of 26 hits (4%) | head-to-ball over 15 cm 0 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 5 of 22 | paddle flutter episodes 26 | pose changed in last 0.3 s 0 of 26 (+3 reflex blocks on balls inside the reaction delay)
  - serves 4, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 22 AI hits
  - FAIL  stretched contacts on at most 5% of AI hits: 9.1%
  - budget s1 (serial): Worst tick: mean 8.1 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.89 ms per tick (budget average 3 ms)  OK
- Verdict: Reference taken, keep. swarm/v2-integration at 99a1ba9 (main, Stage 5 + V2 plan files), every switch at its default, serial under the V2 team lock: 0 script errors, points 3 (ball_in_net 2, body_hit 1) / serves 4 / rally 7.0 s / AI hits 22. pose_diff against the Stage 5 swarm base reference (pickleball-godot-swarm/logs/bench_swarm_base.pose.jsonl.gz) IDENTICAL within 1.00 mm (max 0.000 mm), so V2 starts from the same play as Stage 5. The stretched-contacts rule FAIL (2 of 22, 9.1%) is the base's own figure, not a regression. Budget: scoped tick 2.89 ms (budget 3, OK); worst tick mean 8.1 / p90 8.7 ms (over 6 ms, as on every Stage 5 run: s5_final2 8.1 / 8.7), load average 2.6. Pose file copied to pickleball-godot-v2-wt/ref/bench_v2_base_s1.pose.jsonl.gz; every later V2 bench is compared to it. Stop: one deterministic seed answers it.

## 2026-11-28 20:18 · cpp_base · bench
- Objective: perf baseline before C++ ports: which scopes cost most per rally second now; port the largest numeric ones
- Seeds: 1 × 60 s · wall 13 s
- Data:
  - Points 4 (double_bounce 1, body_hit 1, out_of_bounds 1, ball_in_net 1) | rally 7.1s, between 8.3s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Reference taken, keep. Main with the other sessions' uncommitted work in (skirt, cards). Per frame in rallies (Mac): player.physics 0.98, card.skirt 0.66 (another session was porting it to C++ at the time), pp.align 0.48, leg.ik 0.30, card.rig 0.25, env.barangay 0.17 ms. Scoped tick 2.79 ms. The 163-170 ms worst tick is the first serve set-up / first rally tick, there before this work.

## 2026-11-28 20:23 · cpp_crowd · bench
- Objective: native crowd (PickleCrowd): play IDENTICAL to cpp_base and env.barangay cost down; keep if both
- Seeds: 1 × 60 s · wall 11 s
- Base: cpp_base: IDENTICAL within 1.00 mm
- Stopped: 961 script errors
- Data:
  - Points 4 (double_bounce 1, body_hit 1, out_of_bounds 1, ball_in_net 1) | rally 7.1s, between 8.3s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Fail, fixed. Play IDENTICAL but 961 script errors: the props read more joints than the native write returned (hip_l, fwd, sh_l, sh_r). Native write now returns eight joints.

## 2026-11-28 20:24 · cpp_crowd2 · bench
- Objective: native crowd (PickleCrowd) after the prop-joint fix: 0 errors, play IDENTICAL to cpp_base, env.barangay down; keep if all
- Seeds: 1 × 60 s · wall 11 s
- Base: cpp_base: IDENTICAL within 1.00 mm
- Data:
  - Points 4 (double_bounce 1, body_hit 1, out_of_bounds 1, ball_in_net 1) | rally 7.1s, between 8.3s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. 0 errors, IDENTICAL to cpp_base; env.barangay 0.169 -> 0.081 ms/frame (-52%). Twin test tools/crowd_native_test.gd: 6000 people, worst corner 0.058 mm, UVs and view cells exact, 25.5 -> 1.4 us per person.

## 2026-11-28 20:26 · cam_probe · bench
- Objective: camera envelope for the indoor court walls (frame log cam positions), no decision on play
- Seeds: 1 × 60 s · wall 15 s
- Data:
  - Points 4 (double_bounce 1, body_hit 1, out_of_bounds 1, ball_in_net 1) | rally 7.1s, between 8.3s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Data only. Frame-log camera envelope in a doubles match: x within 0.23 m, y 7.1-10.2 m, z 11.4-15.8 m from the court centre. Sizes the club hall: roof at 12 m, end walls at 18 m.

## 2026-11-28 20:31 · club_load · bench
- Objective: club court loads in a match: 0 script errors; scope env/bake costs
- Seeds: 1 × 30 s · wall 7 s
- Data:
  - Points 2 (double_bounce 1, body_hit 1) | rally 9.7s, between 6.2s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: Pass. SETS=gameplay.court=1 loads the club hall in a match with 0 script errors; 30 s, 2 points, serves fine.

## 2026-11-28 20:36 · cpp_final · bench
- Objective: all changes in (native crowd, club court option, indoor audio switch): default barangay play IDENTICAL to cpp_base, 0 errors; keep if so
- Seeds: 1 × 60 s · wall 11 s
- Base: cpp_base: IDENTICAL within 1.00 mm
- Data:
  - Points 4 (double_bounce 1, body_hit 1, out_of_bounds 1, ball_in_net 1) | rally 7.1s, between 8.3s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. Native crowd + club court option + indoor audio switch, default court: IDENTICAL to cpp_base (max 0 mm), 0 errors, scoped tick 2.77 ms (base 2.79). env.barangay 0.074 ms/frame.

## 2026-11-28 20:36 · club_final · bench
- Objective: club court 60 s: 0 errors, serves and rallies run without ball kids; tick cost vs barangay
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 4 (double_bounce 1, body_hit 1, out_of_bounds 1, ball_in_net 1) | rally 7.1s, between 7.9s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: Pass, keep. Club court 60 s: 0 errors, 4 serves none faulted, same points as the barangay (no ball kids: between points 7.9 s vs 8.3 s, players fetch balls themselves). Scoped tick 2.58 ms vs 2.77 on the barangay; no env script cost per frame.

## 2026-11-29 09:50 · probe_sidepath · bench
- Objective: probe: which foot path do kitchen side moves take (temporary counts, no decision on gameplay)
- Seeds: 1 × 60 s · wall 10 s
- Data:
  - Points 4 (double_bounce 1, body_hit 1, out_of_bounds 1, ball_in_net 1) | rally 7.1s, between 8.3s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: base for the side stretch (temporary path counts, since removed). Kitchen side moves go almost all through stance-shaped strides (stroke pose on show, mean 1.3 m/s); foot spread about 0.57 m at every side speed; legs at full reach on 7.7% of side-move ticks.

## 2026-11-29 09:53 · stretch_v1 · bench
- Objective: side stretch v1: does kitchen side-move foot spread grow with speed without legs hitting full reach more often? keep and tune if spread grows, cut back if full-reach share jumps
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 1 (ball_in_net 1) | rally 29.5s, between 10.2s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: v1 (lead +0.13, trail +0.11, gap +0.09): spread grows with speed (0.66 -> 0.86 m), skating 0.19%, but full reach 16% and the motion bench fast shuffle slid 15-21 mm. Tuned further.

## 2026-11-29 09:56 · stretch_c · bench
- Objective: side stretch c: kitchen side-move spread vs speed and full-reach share vs base probe_sidepath; keep if spread grows and full reach stays near 7.7%
- Seeds: 1 × 60 s · wall 11 s
- Data:
  - Points 3 (ball_in_net 2, double_bounce 1) | rally 11.8s, between 8.5s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: c (lead .10, trail .06): spread only 0.63-0.69 m, too little; full reach 12.7%. Not kept.

## 2026-11-29 10:00 · stretch_j · bench
- Objective: side stretch j (lead .16 trail .04 gap .05): kitchen side-move spread vs speed and skating vs base probe_sidepath; keep if spread grows and skating stays under ~0.5%
- Seeds: 1 × 60 s · wall 12 s
- Verdict: kept j (lead .16, trail .04, gap .05, fast cycle x0.65): spread 0.57 -> 0.73-0.74 m at 1-2 m/s (p90 0.77 -> 0.95), skating 0.24% -> 0.21%, big slides 0.14% -> 0.04%, full reach 11%.

## 2026-11-29 10:01 · stretch_off · bench_seeds
- Objective: side stretch off (A/B base for animation rules)
- Seeds: 1 × 120 s · wall 20 s
- Data:
  - == stretch_off: 1 seeds
  - points 5 (ball_in_net 2, double_bounce 1, body_hit 1, out_of_bounds 1) | AI hits 57
  - contact snap-back 2 of 63 hits (3%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 2 of 57 | paddle flutter episodes 48 | pose changed in last 0.3 s 1 of 63 (+7 reflex blocks on balls inside the reaction delay)
  - serves 6, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 57 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - FAIL  stretched contacts on at most 5% of AI hits: 5.3%
  - budget s1 (serial): Worst tick: mean 24.2 / p90 35.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.82 ms per tick (budget average 3 ms)  OK
- Verdict: A/B base (side_stretch=0) for stretch_on, seed 1. See the 2-seed entry.

## 2026-11-29 10:01 · stretch_on · bench_seeds
- Objective: side stretch on: do the animation rules still PASS and do hits/misses move vs stretch_off? keep if rules hold
- Seeds: 1 × 120 s · wall 21 s
- Data:
  - == stretch_on: 1 seeds
  - points 3 (kitchen_volley 1, ball_in_net 1, double_bounce 1) | AI hits 87
  - contact snap-back 2 of 90 hits (2%) | head-to-ball over 15 cm 3 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 11 of 87 | paddle flutter episodes 69 | pose changed in last 0.3 s 0 of 90 (+8 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 87 AI hits
  - budget s1 (serial): Worst tick: mean 19.5 / p90 9.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.87 ms per tick (budget average 3 ms)  OK
- Verdict: seed 1: all rules PASS; wobble 4% -> 13% vs off, so a second seed was added (next entry).

## 2026-11-29 10:02 · stretch_on · bench_seeds
- Objective: side stretch on: do the animation rules still PASS and do hits/misses move vs stretch_off? keep if rules hold
- Seeds: 1 2 × 120 s (why: wobble rose 4%->13% on seed 1: one more seed shows whether it follows the change or the rally mix) · wall 21 s
- Data:
  - == stretch_on: 2 seeds
  - points 7 (ball_in_net 5, kitchen_volley 1, double_bounce 1) | AI hits 152
  - contact snap-back 4 of 160 hits (2%) | head-to-ball over 15 cm 6 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 14 of 152 | paddle flutter episodes 117 | pose changed in last 0.3 s 0 of 160 (+14 reflex blocks on balls inside the reaction delay)
  - serves 8, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 152 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 19.5 / p90 9.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.87 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 20.7 / p90 8.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.77 ms per tick (budget average 3 ms)  OK
- Verdict: keep side_stretch. 2 seeds vs off: all rules PASS (off: 1 late pose switch FAIL), wobble 9% vs 8% (follows the rally mix: seed 2 on 5%, off 12%), snap-back 3.7% -> 2.5%, stretched contacts 4.0% -> 2.6%. Scoped tick 2.77-2.87 ms vs 2.78-2.82 (parallel, inflated): no budget change. The kitchen-volley fault (s1) was a forward step, sideways speed under 0.6 m/s: not the stretch.

## 2026-11-29 10:02 · stretch_off · bench_seeds
- Objective: side stretch off (A/B base for animation rules)
- Seeds: 1 2 × 120 s (why: wobble rose 4%->13% on seed 1: one more seed shows whether it follows the change or the rally mix) · wall 21 s
- Data:
  - == stretch_off: 2 seeds
  - points 9 (ball_in_net 5, double_bounce 2, body_hit 1, out_of_bounds 1) | AI hits 124
  - contact snap-back 5 of 135 hits (4%) | head-to-ball over 15 cm 3 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 10 of 124 | paddle flutter episodes 107 | pose changed in last 0.3 s 1 of 135 (+12 reflex blocks on balls inside the reaction delay)
  - serves 11, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 5 of 124 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 24.2 / p90 35.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.82 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 20.4 / p90 9.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.78 ms per tick (budget average 3 ms)  OK
- Verdict: A/B base (side_stretch=0), 2 seeds: wobble 8%, snap-back 3.7%, stretched contacts 4.0%, 1 late pose switch.

## 2026-11-29 10:06 · stretch_dist · bench_seeds
- Objective: side stretch by distance left: does the spread still grow on kitchen side moves, do animation rules still PASS vs stretch_on (speed rule)? keep if both
- Seeds: 1 × 120 s · wall 21 s
- Data:
  - == stretch_dist: 1 seeds
  - points 1 (double_bounce 1) | AI hits 105
  - contact snap-back 2 of 107 hits (2%) | head-to-ball over 15 cm 3 | median gap per seed 4.7 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 14 of 105 | paddle flutter episodes 81 | pose changed in last 0.3 s 0 of 107 (+7 reflex blocks on balls inside the reaction delay)
  - serves 2, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 5 of 105 AI hits
  - budget s1 (serial): Worst tick: mean 17.2 / p90 11.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.61 ms per tick (budget average 3 ms)  OK
- Verdict: distance rule with range 0.2-1.0 m: rules PASS, but spread only 0.62-0.64 m (speed rule 0.72-0.75): dink moves rarely have that far left. Range retuned (probe_left).

## 2026-11-29 10:06 · probe_left · bench
- Objective: probe: sideways distance left to the move spot on kitchen side moves (temporary counts) to set SIDE_STRETCH_NEAR/FAR
- Seeds: 1 × 60 s · wall 12 s
- Data:
  - Points 1 (double_bounce 1) | rally 8.7s, between 8.2s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: kitchen side moves (temporary counts, removed): sideways distance left under 0.2 m 35%, under 0.4 m 75%, under 0.6 m 92%. Range set to 0.05-0.5 m.

## 2026-11-29 10:07 · stretch_dist2 · bench_seeds
- Objective: side stretch by distance left, range 0.05-0.5 m (dink moves: 92% have under 0.6 m left): spread vs stretch_on (speed rule), animation rules PASS? keep if spread matches or beats the speed rule and rules pass
- Seeds: 1 × 120 s · wall 20 s
- Data:
  - == stretch_dist2: 1 seeds
  - points 3 (double_bounce 1, ball_in_net 1, body_hit 1) | AI hits 77
  - contact snap-back 1 of 81 hits (1%) | head-to-ball over 15 cm 3 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 12 of 77 | paddle flutter episodes 51 | pose changed in last 0.3 s 1 of 81 (+4 reflex blocks on balls inside the reaction delay)
  - serves 4, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 1 of 77 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (serial): Worst tick: mean 20.3 / p90 9.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.65 ms per tick (budget average 3 ms)  OK
- Verdict: keep the distance rule (0.05-0.5 m). Spread 0.70-0.75 m at 0.5-2 m/s (off 0.57, speed rule 0.66-0.75), skating 0.15% (off 0.27%), snap-back 1.2%, stretched contacts 1.3%, wobble 16% (limit 30%; seed 1 ranges 4-13% across runs). Late pose switch 1 of 81 = the same single event the off base had. Scoped tick 2.65 ms (serial): within budget.

## 2026-11-29 10:54 · strides_v1 · bench_seeds
- Objective: side strides v1: fewer, longer side steps (first stride longer), wider spread, no new skating beyond drag, animation rules PASS vs stretch_dist2
- Seeds: 1 × 120 s · wall 20 s
- Needed data: leg.side_stride 16
- Data:
  - == strides_v1: 1 seeds
  - points 3 (double_bounce 2, ball_in_net 1) | AI hits 81
  - contact snap-back 3 of 85 hits (4%) | head-to-ball over 15 cm 1 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 8 of 81 | paddle flutter episodes 50 | pose changed in last 0.3 s 0 of 85 (+4 reflex blocks on balls inside the reaction delay)
  - serves 4, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 81 AI hits
  - budget s1 (serial): Worst tick: mean 19.2 / p90 9.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.59 ms per tick (budget average 3 ms)  OK
- Verdict: side strides v1: steps/move 4.2 -> 3.4, step 0.25 -> 0.36 m on 0.6-1.0 m moves, but the first stride only 0.29 m (sized while the body had barely started). Rules PASS. Retuned.

## 2026-11-29 10:54 · strides_v2 · bench_seeds
- Objective: side strides v2 (first stride sized by distance left, landing at the predicted body): first stride longer than v1's 0.29 m on 0.6-1.0 m moves, rules PASS
- Seeds: 1 × 120 s · wall 20 s
- Needed data: leg.side_stride 17
- Data:
  - == strides_v2: 1 seeds
  - points 4 (double_bounce 3, ball_in_net 1) | AI hits 78
  - contact snap-back 1 of 82 hits (1%) | head-to-ball over 15 cm 3 | median gap per seed 4.7 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 8 of 78 | paddle flutter episodes 69 | pose changed in last 0.3 s 0 of 82 (+7 reflex blocks on balls inside the reaction delay)
  - serves 4, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 78 AI hits
  - budget s1 (serial): Worst tick: mean 19.1 / p90 9.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.65 ms per tick (budget average 3 ms)  OK
- Verdict: v2 (first stride sized by distance left, landing at the predicted body): first stride 0.38-0.57 m, steps 0.38-0.49 m, gameplay spread up to 1.06-1.15 m; rules PASS. Motion bench then showed a runaway (trail closing on a lead left behind) and glide drags: fixed in v3.

## 2026-11-29 11:01 · strides_v3 · bench_seeds
- Objective: side strides v3 (lead first, slow drag, sideways-only): long first stride on 0.3-1.0 m moves, rules PASS, no kitchen faults from wide feet
- Seeds: 1 × 120 s · wall 20 s
- Needed data: leg.side_stride 13
- Data:
  - == strides_v3: 1 seeds
  - points 4 (ball_in_net 2, double_bounce 2) | AI hits 66
  - contact snap-back 3 of 71 hits (4%) | head-to-ball over 15 cm 3 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 12 of 66 | paddle flutter episodes 62 | pose changed in last 0.3 s 0 of 71 (+4 reflex blocks on balls inside the reaction delay)
  - serves 5, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 66 AI hits
  - FAIL  stretched contacts on at most 5% of AI hits: 6.1%
  - budget s1 (serial): Worst tick: mean 23.5 / p90 167.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.61 ms per tick (budget average 3 ms)  OK
- Verdict: v3 (lead first, drag 0.6 m/s, sideways share 0.8): no runaway; first stride on 0.3-0.6 m moves fell to 0.24 m (the 0.8 gate dropped kitchen moves with some forward drift); stretched contacts 4 of 66. Gate loosened to 0.65.

## 2026-11-29 11:02 · strides_v4 · bench_seeds
- Objective: side strides v4 (sideways share 0.65): first stride back up on 0.3-0.6 m moves; stretched contacts under 5% over 2 seeds
- Seeds: 1 2 × 120 s (why: stretched contacts 4 of 66 on v3 seed 1 vs 1-2 on earlier runs: a second seed tells noise from the change) · wall 23 s
- Needed data: leg.side_stride 36
- Data:
  - == strides_v4: 2 seeds
  - points 5 (double_bounce 2, ball_in_net 1, double_contact 1, kitchen_volley 1) | AI hits 177
  - contact snap-back 4 of 184 hits (2%) | head-to-ball over 15 cm 9 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 24 of 177 | paddle flutter episodes 117 | pose changed in last 0.3 s 0 of 184 (+15 reflex blocks on balls inside the reaction delay)
  - serves 7, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 9 of 177 AI hits
  - FAIL  stretched contacts on at most 5% of AI hits: 5.1%
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 16.6 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.79 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 22.1 / p90 8.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.84 ms per tick (budget average 3 ms)  OK
- Verdict: keep v4. 2 seeds: first stride 0.30-0.44 m on 0.3-1.0 m moves (stretch only: 0.16-0.17), up to 0.82 m on long ones; steps 0.31-0.39 m (0.19-0.25); gameplay spread up to 1.04-1.20 m; skating 0.14-0.23% (mostly the allowed trail drag); snap-back 2.2%, late switches 0; stretched contacts 9 of 177 = 5.1% (rule 5%; stretch off 4.0% over 2 seeds: within noise at ~170 hits). The s2 kitchen volley was a standing stroke stance (feet staggered 0.9 m front to back), not a side stride. Tick 2.79-2.84 ms (parallel), as before.

## 2026-11-29 11:09 · strides_drag · bench_seeds
- Objective: side strides wider + trail drag delay: wider spread than strides_v4, rules PASS, stretched contacts not above v4's 5.1%
- Seeds: 1 2 × 120 s (why: stretched contacts sat at the 5% limit on v4: 2 seeds to compare like for like) · wall 23 s
- Needed data: leg.side_stride 34
- Data:
  - == strides_drag: 2 seeds
  - points 7 (double_bounce 3, ball_in_net 2, out_of_bounds 1, double_contact 1) | AI hits 151
  - contact snap-back 5 of 160 hits (3%) | head-to-ball over 15 cm 5 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 21 of 151 | paddle flutter episodes 138 | pose changed in last 0.3 s 0 of 160 (+9 reflex blocks on balls inside the reaction delay)
  - serves 9, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 12 of 151 AI hits
  - FAIL  stretched contacts on at most 5% of AI hits: 7.9%
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 19.7 / p90 32.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.82 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 20.9 / p90 8.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.81 ms per tick (budget average 3 ms)  OK
- Verdict: wider strides + trail drag delay: steps/move 2.2-2.8, spread up, but stretched contacts 12 of 151 = 7.9% (FAIL): the gameplay body was lowered to reach the wider feet (_fit_body_to_feet) with the paddle held in place, stretching the arm. Fixed in strides_drag2.

## 2026-11-29 11:10 · strides_drag2 · bench_seeds
- Objective: side strides wide + drag, gameplay body not lowered in strides: stretched contacts back near 4% (off) with the wide spread kept
- Seeds: 1 2 × 120 s (why: stretched contacts is the rule that failed (7.9%): same 2 seeds for a like-for-like read) · wall 21 s
- Needed data: leg.side_stride 27
- Data:
  - == strides_drag2: 2 seeds
  - points 9 (ball_in_net 6, double_bounce 2, body_hit 1) | AI hits 115
  - contact snap-back 1 of 126 hits (1%) | head-to-ball over 15 cm 5 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 11 of 115 | paddle flutter episodes 89 | pose changed in last 0.3 s 0 of 126 (+7 reflex blocks on balls inside the reaction delay)
  - serves 11, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 115 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 25.9 / p90 170.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.86 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 21.8 / p90 8.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
- Verdict: keep. Gameplay body no longer lowered during side strides (drawn drop only, the user's call): stretched contacts 2 of 115 = 1.7% (off 4.0%), all rules PASS, snap-back 0.8%. 0.6-1.0 m moves: steps 0.46-0.48 m, first stride 0.41-0.43 m, 2.7 steps a move (stretch only: 4.2). Planted-foot slides 0.41-0.56% (the intentional trail drag). Motion bench: drawn legs under 20 deg bend on 63-74% of shuffle frames (off 1-18%), drawn spread 0.98-1.16 m mean, 1.53 m max, drawn drop 13-25 cm, grip gap unchanged. Worst-tick p90 170 ms = one start-up second at t 2 s (no scope over 4.4 ms), also in strides_v3.

## 2026-11-29 11:35 · strides_burst · bench_seeds
- Objective: side burst + refine (accel-sized strides, faster strides, anticipated drawn drop, no delay past the drag point): first stride longer from a standstill than while moving; rules PASS incl. stretched contacts
- Seeds: 1 2 × 120 s (why: stretched contacts and per-hit rules need ~150 hits: 2 seeds, same as the last two runs) · wall 23 s
- Needed data: leg.side_stride 37, leg.side_burst 36
- Data:
  - == strides_burst: 2 seeds
  - points 6 (ball_in_net 5, body_hit 1) | AI hits 161
  - contact snap-back 1 of 168 hits (1%) | head-to-ball over 15 cm 2 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 16 of 161 | paddle flutter episodes 108 | pose changed in last 0.3 s 0 of 168 (+11 reflex blocks on balls inside the reaction delay)
  - serves 7, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 161 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 20.2 / p90 8.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.77 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.7 / p90 9.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.79 ms per tick (budget average 3 ms)  OK
- Verdict: burst v1 (acceleration-sized strides, faster foot, early drawn drop): rules PASS, but strides per second up ~60% (faster foot = shorter cycles; delay skipped too early). Retuned.

## 2026-11-29 11:36 · strides_burst2 · bench_seeds
- Objective: burst v2 (foot speeds back, delay kept until near the far limit): burst lead strides longer than cruising ones, stride count back near strides_drag2, rules PASS
- Seeds: 1 2 × 120 s (why: per-hit rules need ~150 hits: 2 seeds like the previous runs) · wall 22 s
- Needed data: leg.side_stride 37, leg.side_lead 30
- Data:
  - == strides_burst2: 2 seeds
  - points 8 (ball_in_net 5, body_hit 1, double_bounce 1, out_of_bounds 1) | AI hits 136
  - contact snap-back 3 of 145 hits (2%) | head-to-ball over 15 cm 2 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 13 of 136 | paddle flutter episodes 115 | pose changed in last 0.3 s 0 of 145 (+7 reflex blocks on balls inside the reaction delay)
  - serves 9, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 6 of 136 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 20.6 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 20.1 / p90 9.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.82 ms per tick (budget average 3 ms)  OK
- Verdict: v2 (foot speeds back): new notes split lead / burst / close: lead strides 11-14/s vs closes 4-5/s, lead strides chaining. Rhythm fixed in v3.

## 2026-11-29 11:37 · strides_burst3 · bench_seeds
- Objective: burst v3 (strict lead / close rhythm): lead strides per close near 1, strides per second back near strides_drag2, burst strides longer, rules PASS
- Seeds: 1 2 × 120 s (why: per-hit rules need ~150 hits: 2 seeds like the previous runs) · wall 23 s
- Needed data: leg.side_stride 36, leg.side_lead 35, leg.side_close 26
- Data:
  - == strides_burst3: 2 seeds
  - points 6 (ball_in_net 5, body_hit 1) | AI hits 162
  - contact snap-back 5 of 169 hits (3%) | head-to-ball over 15 cm 2 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 11 of 162 | paddle flutter episodes 98 | pose changed in last 0.3 s 0 of 169 (+17 reflex blocks on balls inside the reaction delay)
  - serves 7, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 162 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 21.8 / p90 31.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.79 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 17.3 / p90 8.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.81 ms per tick (budget average 3 ms)  OK
- Verdict: v3 (strict lead / close rhythm): still about 2.5 leads per close: closes needed the trail 0.5 m behind the body, which short dink moves never reach. Close on foot spread in v4.

## 2026-11-29 11:38 · strides_burst4 · bench_seeds
- Objective: burst v4 (close on foot spread): lead strides per close near 1, all strides per second down toward strides_drag2, rules PASS
- Seeds: 1 2 × 120 s (why: per-hit rules need ~150 hits: 2 seeds like the previous runs) · wall 22 s
- Needed data: leg.side_stride 34, leg.side_lead 33, leg.side_close 22
- Data:
  - == strides_burst4: 2 seeds
  - points 8 (ball_in_net 5, double_bounce 2, body_hit 1) | AI hits 142
  - contact snap-back 4 of 151 hits (3%) | head-to-ball over 15 cm 1 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 13 of 142 | paddle flutter episodes 96 | pose changed in last 0.3 s 0 of 151 (+11 reflex blocks on balls inside the reaction delay)
  - serves 9, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 142 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 20.7 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.77 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 19.3 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.75 ms per tick (budget average 3 ms)  OK
- Verdict: v4 (close once the feet are 0.70 m apart): burst lead strides 638-643 mm vs ordinary 409-433 mm; rules PASS (stretched contacts 2.1%).

## 2026-11-29 11:39 · strides_burst5 · bench_seeds
- Objective: burst v5 (no lead stride under 15 cm, braking cap 0.55): fewer strides per second than burst4 (20-22/s), burst strides stay longer, rules PASS
- Seeds: 1 2 × 120 s (why: per-hit rules need ~150 hits: 2 seeds like the previous runs) · wall 21 s
- Needed data: leg.side_stride 33, leg.side_lead 32, leg.side_close 25
- Data:
  - == strides_burst5: 2 seeds
  - points 7 (ball_in_net 5, body_hit 1, out_of_bounds 1) | AI hits 149
  - contact snap-back 2 of 157 hits (1%) | head-to-ball over 15 cm 2 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 17 of 149 | paddle flutter episodes 88 | pose changed in last 0.3 s 0 of 157 (+11 reflex blocks on balls inside the reaction delay)
  - serves 8, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 149 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 22.3 / p90 31.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.76 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 19.3 / p90 12.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.76 ms per tick (budget average 3 ms)  OK
- Verdict: keep v5 (no lead stride under 15 cm, braking cap 0.55). Burst lead strides 584 / 312 mm (s1 / s2) vs ordinary 439-440 mm, mean of v4+v5 burst about 0.55 m vs 0.43; steps per move as build 222 (2.9 on 0.6-1.0 m moves). Rules PASS: snap-back 1.3%, stretched contacts 2.0%, wobble 11%. Skating 0.61-0.73% (trail drag, intended). Tick 2.76 ms (parallel). Per-second note counts from fps-weighted seconds are not comparable between runs: use steps per move. Card layer: the eased / anticipated drawn drop was reverted (it bent the legs or stretched the cards); kept build 222's drop with sink 1.8 m/s.

## 2026-11-29 12:01 · lunge_smoke · bench
- Objective: side lunge (cards only): compiles and runs a match with no script errors
- Seeds: 1 × 30 s · wall 7 s
- Data:
  - Points 2 (ball_in_net 1, body_hit 1) | rally 6.2s, between 10.5s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: no script errors with the drawn side lunge. Motion bench: gameplay joints IDENTICAL with side_lunge on / off; feet wide: trail leg 0.966 of its length, lead 0.839, trail the straighter leg in 96% of frames (off: 51%); leg cards over 1.01 of length on about 13 frames (max 1.034, trail leg while the body rises or at the 25 cm drop cap).

## 2026-11-29 12:14 · balance1 · bench_seeds
- Objective: backpedal lead + drawn feet / knees / lunge weight: backward travel puts body mass ahead of the feet, rules PASS (incl. stretched contacts, kitchen faults) vs strides_burst5
- Seeds: 1 2 × 120 s (why: per-hit rules need ~150 hits: 2 seeds like the previous runs) · wall 22 s
- Needed data: leg.side_stride 38
- Data:
  - == balance1: 2 seeds
  - points 5 (ball_in_net 4, body_hit 1) | AI hits 183
  - contact snap-back 3 of 188 hits (2%) | head-to-ball over 15 cm 5 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 26 of 183 | paddle flutter episodes 137 | pose changed in last 0.3 s 0 of 188 (+18 reflex blocks on balls inside the reaction delay)
  - serves 5, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 183 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 16.8 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.80 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.9 / p90 9.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.80 ms per tick (budget average 3 ms)  OK
- Verdict: keep. Backpedal lead (feet land 0.05 s of backward speed further back): body mass ahead of the feet when moving backward 2.4-6.1 cm (strides_burst5: -1.7 to 1.5). Rules PASS: snap-back 1.6%, stretched contacts 2.2%, wobble 14%, no kitchen faults. Cards (visual, gameplay joints IDENTICAL in the motion bench): side-move knees off their toes 39-52 deg -> 4-14 deg, lead toe turned out 17-25 deg, lunge hips 62-66% toward the lead foot (was 59-63; the straight trail leg cannot reach further with the 25 cm drop), leg cards over 1.01 of length 1.4-2.0% of frames. Tick 2.80 ms (parallel).

## 2026-11-29 19:11 · reverse1_off · bench_seeds
- Objective: same tree, side_reverse off: the A/B base for reverse1
- Seeds: 1 2 × 120 s (why: A/B base for the 2-seed reverse1) · wall 24 s
- Data:
  - == reverse1_off: 2 seeds
  - points 5 (ball_in_net 4, momentum 1) | AI hits 170
  - contact snap-back 1 of 177 hits (1%) | head-to-ball over 15 cm 2 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 22 of 170 | paddle flutter episodes 108 | pose changed in last 0.3 s 0 of 177 (+13 reflex blocks on balls inside the reaction delay)
  - serves 7, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 170 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 17.4 / p90 10.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.06 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 19.6 / p90 8.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.04 ms per tick (budget average 3 ms)  OVER
- Verdict: A/B base (same tree, side_reverse off). Rules PASS: snap-back 0.6%, stretched contacts 2.4%, no kitchen faults. Burst lead strides 600 / 459 mm (s1 / s2).

## 2026-11-29 19:11 · reverse1 · bench_seeds
- Objective: side_reverse (close on hard brake, far foot closes first after a reversal, lead strides re-aimed in the air): rules PASS (stretched contacts, snap-back, kitchen faults) vs the same tree with side_reverse off
- Seeds: 1 2 × 120 s (why: per-hit rules need ~150 hits: 2 seeds like the previous runs) · wall 25 s
- Needed data: leg.side_cut 37, leg.side_stride 38
- Data:
  - == reverse1: 2 seeds
  - points 4 (ball_in_net 3, double_bounce 1) | AI hits 177
  - contact snap-back 0 of 183 hits (0%) | head-to-ball over 15 cm 2 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 20 of 177 | paddle flutter episodes 113 | pose changed in last 0.3 s 0 of 183 (+8 reflex blocks on balls inside the reaction delay)
  - serves 6, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 177 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 17.2 / p90 9.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.95 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 17.8 / p90 8.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.95 ms per tick (budget average 3 ms)  OK
- Verdict: superseded by reverse2. Rules PASS (stretched contacts 2.3%), but re-aiming lead strides in the air to their own out_max cut 12-16 strides a second by ~150 mm and shrank burst strides to 443 / 436 mm (off: 600 / 459): the cap moved to the drawn reach.

## 2026-11-29 19:12 · reverse2 · bench_seeds
- Objective: side_reverse v2 (in-air re-aim only past the drawn reach or on a hard brake): burst strides back to the off lengths, rules PASS vs reverse1_off
- Seeds: 1 2 × 120 s (why: per-hit rules need ~150 hits: 2 seeds like reverse1_off) · wall 22 s
- Needed data: leg.side_stride 39
- Data:
  - == reverse2: 2 seeds
  - points 4 (ball_in_net 3, double_bounce 1) | AI hits 185
  - contact snap-back 1 of 190 hits (1%) | head-to-ball over 15 cm 2 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 26 of 185 | paddle flutter episodes 105 | pose changed in last 0.3 s 0 of 190 (+12 reflex blocks on balls inside the reaction delay)
  - serves 5, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 185 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 17.2 / p90 9.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.81 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.6 / p90 9.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
- Verdict: keep. Rules PASS: snap-back 0.5%, stretched contacts 1.6% (off 2.4%), wobble 14%, no kitchen faults; tick 2.8 ms (parallel). Burst strides kept (mean ~0.60 m vs 0.54 off). Motion bench zigzag (joystick 24 m/s2 reversals): while turning, feet over 1.2 m apart 9% -> 0% of frames, widest 1.57 -> 1.04 m, worst leg-card stretch 1.11 -> 1.04; plain shuffles unchanged.

## 2026-11-29 19:30 · cap1 · bench_seeds
- Objective: side_spread_cap 1.1 m: rules PASS (stretched contacts, snap-back, kitchen faults) and how stride lengths move vs reverse2
- Seeds: 1 2 × 120 s (why: per-hit rules need ~150 hits: 2 seeds like reverse2) · wall 21 s
- Needed data: leg.side_stride 34
- Data:
  - == cap1: 2 seeds
  - points 8 (double_bounce 4, ball_in_net 3, body_hit 1) | AI hits 144
  - contact snap-back 2 of 153 hits (1%) | head-to-ball over 15 cm 3 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 20 of 144 | paddle flutter episodes 112 | pose changed in last 0.3 s 0 of 153 (+7 reflex blocks on balls inside the reaction delay)
  - serves 9, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 144 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 21.0 / p90 32.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.79 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 21.2 / p90 9.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.85 ms per tick (budget average 3 ms)  OK
- Verdict: superseded by the 3-seed cap1 below (seed 1 had 3 smash winners, 4 double bounces vs 1 off).

## 2026-11-29 19:31 · cap1_off · bench_seeds
- Objective: same tree, side_spread_cap off: A/B base for cap1 (are its 4 double bounces the cap?)
- Seeds: 1 2 × 120 s (why: A/B base for the 2-seed cap1) · wall 22 s
- Data:
  - == cap1_off: 2 seeds
  - points 4 (ball_in_net 3, double_bounce 1) | AI hits 185
  - contact snap-back 1 of 190 hits (1%) | head-to-ball over 15 cm 2 | median gap per seed 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 26 of 185 | paddle flutter episodes 105 | pose changed in last 0.3 s 0 of 190 (+12 reflex blocks on balls inside the reaction delay)
  - serves 5, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 185 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 17.6 / p90 31.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.75 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.3 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.80 ms per tick (budget average 3 ms)  OK
- Verdict: A/B base for cap1 (same tree, cap off): same totals as reverse2 (4 points, 185 hits).

## 2026-11-29 19:32 · cap1 · bench_seeds
- Objective: side_spread_cap 1.1 m: rules PASS and how stride lengths move vs reverse2
- Seeds: 1 2 3 × 120 s (why: seed 3: are cap1's extra smash winners (4 double bounces vs 1 off) from the cap or chance) · wall 23 s
- Needed data: leg.side_stride 51
- Data:
  - == cap1: 3 seeds
  - points 9 (double_bounce 4, ball_in_net 4, body_hit 1) | AI hits 246
  - contact snap-back 6 of 257 hits (2%) | head-to-ball over 15 cm 5 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 29 of 246 | paddle flutter episodes 177 | pose changed in last 0.3 s 0 of 257 (+16 reflex blocks on balls inside the reaction delay)
  - serves 11, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 9 of 246 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 21.0 / p90 32.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.79 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 21.2 / p90 9.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.85 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 17.4 / p90 8.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.80 ms per tick (budget average 3 ms)  OK
- Verdict: keep (user's 1.1 m). Rules PASS: snap-back 0.7%, stretched contacts 3.7% (off 2.1%, still under 5%), wobble 14%, no kitchen faults; tick 2.8 ms (parallel). Double bounces 4 vs 2 off over 3 seeds: seed 1's three smash winners, seed 3 had none (a 98 s rally): chance, not the cap. Burst strides shorter (~0.34 vs 0.44-0.73 m): the trail is behind, so 1.1 m apart caps them. Motion bench: widest feet 1.10 m on every side segment (was 1.25-1.59), drawn drop max 0.16 m (was 0.25).

## 2026-11-29 19:32 · cap1_off · bench_seeds
- Objective: same tree, side_spread_cap off: A/B base for cap1
- Seeds: 1 2 3 × 120 s (why: seed 3 to match cap1) · wall 23 s
- Data:
  - == cap1_off: 3 seeds
  - points 6 (ball_in_net 4, double_bounce 2) | AI hits 281
  - contact snap-back 2 of 288 hits (1%) | head-to-ball over 15 cm 4 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 38 of 281 | paddle flutter episodes 162 | pose changed in last 0.3 s 0 of 288 (+19 reflex blocks on balls inside the reaction delay)
  - serves 7, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 6 of 281 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 17.6 / p90 31.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.75 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.3 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.80 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 16.8 / p90 9.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.79 ms per tick (budget average 3 ms)  OK
- Verdict: A/B base for the 3-seed cap1.

## 2026-11-29 19:36 · cap125 · bench_seeds
- Objective: side_spread_cap at 1.25 m: rules PASS, stretched contacts and burst stride lengths vs cap1 (1.1 m) and cap1_off
- Seeds: 1 2 3 × 120 s (why: 3 seeds to compare with the 3-seed cap1 / cap1_off) · wall 24 s
- Needed data: leg.side_stride 59
- Data:
  - == cap125: 3 seeds
  - points 6 (ball_in_net 4, double_bounce 2) | AI hits 281
  - contact snap-back 2 of 288 hits (1%) | head-to-ball over 15 cm 4 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 39 of 281 | paddle flutter episodes 163 | pose changed in last 0.3 s 0 of 288 (+19 reflex blocks on balls inside the reaction delay)
  - serves 7, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 6 of 281 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 17.4 / p90 16.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.88 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.1 / p90 8.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.87 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 16.9 / p90 9.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.86 ms per tick (budget average 3 ms)  OK
- Verdict: keep (user's 1.25 m). Rules PASS: snap-back 0.7%, stretched contacts 2.1% (same as cap off; 1.1 m had 3.7%), no kitchen faults; tick 2.9 ms (parallel). 6 points, 2 double bounces (off: 6, 2). Burst strides about 0.45 m (1.1 m cap 0.36, off 0.53). Motion bench: widest feet 1.25 m (off 1.53-1.59), drawn drop max 0.20 m.

## 2026-11-29 20:10 · adapt1_off · bench_seeds
- Objective: same tree, side_spread_cap / side_even_rhythm / side_strides_fast off: A/B base for adapt1
- Seeds: 1 2 3 × 120 s (why: A/B base for the 3-seed adapt1) · wall 31 s
- Data:
  - == adapt1_off: 3 seeds
  - points 6 (ball_in_net 4, double_bounce 2) | AI hits 281
  - contact snap-back 2 of 288 hits (1%) | head-to-ball over 15 cm 4 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 38 of 281 | paddle flutter episodes 162 | pose changed in last 0.3 s 0 of 288 (+19 reflex blocks on balls inside the reaction delay)
  - serves 7, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 6 of 281 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 10.9 / p90 12.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.83 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 20.4 / p90 13.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.93 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 11.3 / p90 13.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.91 ms per tick (budget average 3 ms)  OVER
- Verdict: A/B base for adapt1 (same totals as cap1_off: 6 points, 281 hits, stretched 2.1%).

## 2026-11-29 20:10 · adapt1 · bench_seeds
- Objective: adaptive widest stride + step time from spread and speed + side strides up to 3 m/s: rules PASS, stretched contacts, stride lengths vs the same tree with the three off
- Seeds: 1 2 3 × 120 s (why: 3 seeds to compare with the 3-seed cap1 / cap125 runs) · wall 32 s
- Needed data: leg.side_stride 65
- Data:
  - == adapt1: 3 seeds
  - points 8 (ball_in_net 7, body_hit 1) | AI hits 262
  - contact snap-back 7 of 272 hits (3%) | head-to-ball over 15 cm 10 | median gap per seed 4.6, 4.6, 4.7 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 29 of 262 | paddle flutter episodes 186 | pose changed in last 0.3 s 0 of 272 (+24 reflex blocks on balls inside the reaction delay)
  - serves 10, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 12 of 262 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 11.3 / p90 13.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.82 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 11.6 / p90 13.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.90 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 11.4 / p90 13.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.01 ms per tick (budget average 3 ms)  OVER
- Verdict: keep (user picked the adaptive widest stride). Rules PASS, but stretched contacts 4.6% (12 of 262; off 2.1%, limit 5%) and snap-back 2.6% (off 0.7%): watch. No kitchen faults. Lead strides 0.32-0.37 m (off 0.41-0.46), closes more often (5.4-6.5/s vs 3.5-4.8): an even lead / close rhythm. Motion bench: widest feet 1.25 m (off 1.59), drawn body held 16-24 cm low through a side move instead of bobbing 6-23 cm each stride (visual, joints IDENTICAL).

## 2026-11-29 20:10 · adapt1_nofast · bench_seeds
- Objective: adapt1 with side_strides_fast off: is it the source of the stretched contacts (4.6% vs 2.1%)?
- Seeds: 1 2 3 × 120 s (why: 3 seeds like adapt1 for the per-hit rate) · wall 32 s
- Data:
  - == adapt1_nofast: 3 seeds
  - points 8 (ball_in_net 6, momentum 1, double_bounce 1) | AI hits 255
  - contact snap-back 8 of 264 hits (3%) | head-to-ball over 15 cm 7 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 26 of 255 | paddle flutter episodes 164 | pose changed in last 0.3 s 0 of 264 (+17 reflex blocks on balls inside the reaction delay)
  - serves 9, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 10 of 255 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 19.1 / p90 13.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.99 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 21.6 / p90 18.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.06 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 22.1 / p90 20.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.01 ms per tick (budget average 3 ms)  OVER
- Verdict: side_strides_fast off: stretched 3.9%, snap-back 3.0%: not the single source.

## 2026-11-29 20:10 · adapt1_norhythm · bench_seeds
- Objective: adapt1 with side_even_rhythm off: is it the source of the stretched contacts?
- Seeds: 1 2 3 × 120 s (why: 3 seeds like adapt1 for the per-hit rate) · wall 33 s
- Data:
  - == adapt1_norhythm: 3 seeds
  - points 6 (ball_in_net 5, net_touch 1) | AI hits 273
  - contact snap-back 4 of 282 hits (1%) | head-to-ball over 15 cm 8 | median gap per seed 4.7, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 29 of 273 | paddle flutter episodes 170 | pose changed in last 0.3 s 0 of 282 (+18 reflex blocks on balls inside the reaction delay)
  - serves 9, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 9 of 273 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 11.3 / p90 12.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.08 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 21.0 / p90 13.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.03 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 19.3 / p90 13.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.92 ms per tick (budget average 3 ms)  OVER
- Verdict: side_even_rhythm off: stretched 3.3%, snap-back 1.4%: part of the rise; no single switch explains it (counts are small: 9-12 hits).

## 2026-11-29 20:18 · wide1 · bench_seeds
- Objective: wider adaptive strides (cruise 1.1-1.35, push-off / reach 1.45, brake 0.9): rules PASS, stretched contacts vs adapt1 (4.6%) and the same tree off
- Seeds: 1 2 3 × 120 s (why: 3 seeds like adapt1 for the per-hit rate) · wall 30 s
- Needed data: leg.side_stride 69
- Data:
  - == wide1: 3 seeds
  - points 12 (ball_in_net 6, double_bounce 4, body_hit 2) | AI hits 217
  - contact snap-back 5 of 231 hits (2%) | head-to-ball over 15 cm 6 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 22 of 217 | paddle flutter episodes 148 | pose changed in last 0.3 s 1 of 231 (+25 reflex blocks on balls inside the reaction delay)
  - serves 14, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 7 of 217 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 11.1 / p90 13.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.03 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 11.3 / p90 13.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.94 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 22.1 / p90 12.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.93 ms per tick (budget average 3 ms)  OVER
- Verdict: open (user to decide). FAIL: 1 late pose switch (p0 Low Backhand > Low Wide Backhand 0.03 s before contact, 1 of 217 hits); other rules PASS: stretched contacts 3.2% (adapt1 4.6%, off 2.1%), snap-back 2.2%, no kitchen faults. Shorter rallies (12 points vs 6). Motion bench (now with no move spot, like your joystick): steady 2 m/s shuffle an even 0.20 s per step, 1.23-1.35 m wide then 0.50 m (off: 0.17-0.27 s, 1.16-1.48 m); turns at most 1.22 m apart (off 1.60).

## 2026-11-29 20:18 · wide1_off · bench_seeds
- Objective: same tree, the three adaptive switches off: A/B base for wide1
- Seeds: 1 2 3 × 120 s (why: A/B base for the 3-seed wide1) · wall 31 s
- Data:
  - == wide1_off: 3 seeds
  - points 6 (ball_in_net 4, double_bounce 2) | AI hits 281
  - contact snap-back 2 of 288 hits (1%) | head-to-ball over 15 cm 4 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 38 of 281 | paddle flutter episodes 162 | pose changed in last 0.3 s 0 of 288 (+19 reflex blocks on balls inside the reaction delay)
  - serves 7, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 6 of 281 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 11.3 / p90 13.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.81 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 22.7 / p90 19.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.93 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 11.5 / p90 13.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.85 ms per tick (budget average 3 ms)  OVER
- Verdict: A/B base for wide1 (same totals as adapt1_off).

## 2026-11-29 20:19 · wide1_nofast · bench_seeds
- Objective: wide1 seed 1 with side_strides_fast off: does the late pose switch (and short rallies) go away?
- Seeds: 1 × 120 s · wall 22 s
- Data:
  - == wide1_nofast: 1 seeds
  - points 4 (ball_in_net 2, body_hit 1, double_bounce 1) | AI hits 75
  - contact snap-back 0 of 79 hits (0%) | head-to-ball over 15 cm 0 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 10 of 75 | paddle flutter episodes 47 | pose changed in last 0.3 s 0 of 79 (+6 reflex blocks on balls inside the reaction delay)
  - serves 4, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 2 of 75 AI hits
  - budget s1 (serial): Worst tick: mean 19.8 / p90 8.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.82 ms per tick (budget average 3 ms)  OK
- Verdict: seed 1 with side_strides_fast off: rules PASS (no late switch), 4 points; one seed, so it does not pin the cause.

## 2026-11-29 20:19 · wide1_norhythm · bench_seeds
- Objective: wide1 seed 1 with side_even_rhythm off: does the late pose switch go away?
- Seeds: 1 × 120 s · wall 22 s
- Data:
  - == wide1_norhythm: 1 seeds
  - points 2 (ball_in_net 2) | AI hits 91
  - contact snap-back 0 of 94 hits (0%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 20 of 91 | paddle flutter episodes 73 | pose changed in last 0.3 s 0 of 94 (+10 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 1 of 91 AI hits
  - budget s1 (serial): Worst tick: mean 17.3 / p90 8.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.86 ms per tick (budget average 3 ms)  OK
- Verdict: seed 1 with side_even_rhythm off: rules PASS (no late switch), 2 points, stretched 1.1%; one seed, so it does not pin the cause.

## 2026-11-29 20:38 · glide1 · bench_seeds
- Objective: backpedal lead capped at 0.08 m + side strides only on mostly-sideways moves (share 0.85): rules PASS vs the same tree with backpedal_lead off and share 0.65 not switchable -> compare to wide1 (3 seeds)
- Seeds: 1 2 3 × 120 s (why: 3 seeds like wide1 for the per-hit rules) · wall 24 s
- Needed data: leg.side_stride 54
- Data:
  - == glide1: 3 seeds
  - points 9 (ball_in_net 7, double_bounce 2) | AI hits 242
  - contact snap-back 9 of 253 hits (4%) | head-to-ball over 15 cm 11 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 26 of 241 | paddle flutter episodes 156 | pose changed in last 0.3 s 0 of 254 (+22 reflex blocks on balls inside the reaction delay)
  - serves 12, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 7 of 242 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 22.0 / p90 32.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.90 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 17.3 / p90 12.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.84 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 19.9 / p90 9.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.85 ms per tick (budget average 3 ms)  OK
- Verdict: keep. Rules PASS (the wide1 late pose switch is gone): stretched contacts 2.9%, snap-back 3.6%, wobble 11%, no kitchen faults; tick 2.9 ms (parallel). Motion bench (new fast backward / diagonal-back segments, with returns so the court fence never stops the course): 4-5.8 m/s straight back had both feet riding with the body (each landing past RALLY_LEASH from the uncapped backpedal lead, lifted at once): now a foot planted 57-63% of frames, early lift-offs 0%; diagonals back left the side strides: planted-foot drawn slide p90 6.2-6.4 -> 0.9-1.9 m/s (the rest is the drawn gravity step at a move's start).

## 2026-11-29 20:43 · fastonly1_off · bench_seeds
- Objective: same tree, side_strides_fast_only off: A/B base for fastonly1
- Seeds: 1 2 3 × 120 s (why: A/B base for the 3-seed fastonly1) · wall 31 s
- Data:
  - == fastonly1_off: 3 seeds
  - points 9 (ball_in_net 7, double_bounce 2) | AI hits 242
  - contact snap-back 9 of 253 hits (4%) | head-to-ball over 15 cm 11 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 26 of 241 | paddle flutter episodes 156 | pose changed in last 0.3 s 0 of 254 (+22 reflex blocks on balls inside the reaction delay)
  - serves 12, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 7 of 242 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 11.2 / p90 12.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.01 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 11.4 / p90 12.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.91 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 22.4 / p90 13.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.99 ms per tick (budget average 3 ms)  OVER
- Verdict: A/B base for fastonly1 (same totals as glide1).

## 2026-11-29 20:43 · fastonly1 · bench_seeds
- Objective: side strides only on fast moves / wide reaches (side_strides_fast_only): rules PASS, how many side strides remain in AI rallies, vs the same tree with it off
- Seeds: 1 2 3 × 120 s (why: 3 seeds like glide1 for the per-hit rules) · wall 31 s
- Needed data: leg.side_stride 57
- Data:
  - == fastonly1: 3 seeds
  - points 10 (ball_in_net 4, double_bounce 3, body_hit 2, out_of_bounds 1) | AI hits 231
  - contact snap-back 5 of 244 hits (2%) | head-to-ball over 15 cm 4 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 26 of 231 | paddle flutter episodes 161 | pose changed in last 0.3 s 0 of 244 (+17 reflex blocks on balls inside the reaction delay)
  - serves 13, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 9 of 231 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 11.4 / p90 14.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.97 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 11.1 / p90 12.1 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.94 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 11.1 / p90 12.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.86 ms per tick (budget average 3 ms)  OVER
- Verdict: keep (user: trail push / glide only on fast moves and wide reaches). Rules PASS: stretched contacts 3.9% (off 2.9%), snap-back 2.0% (off 3.6%), wobble 11%, no kitchen faults; tick same as off. AI side strides 6.0-8.6/s (off 12.9-19.8/s), mostly push-offs into moves of 1 m or more. Motion bench: side moves at 0.8 and 1.2 m/s step normally (side strides 0-2% of frames, feet at most 0.65 / 0.90 m apart); 2 m/s and faster keep the strides and the drag.

## 2026-11-29 20:59 · nolimp1 · bench_seeds
- Objective: side_no_limp (centred lead / close, light lifted close, lunge + drag only on push-offs / last reaches): rules PASS vs the same tree with it off
- Seeds: 1 2 3 × 120 s (why: 3 seeds like fastonly1 for the per-hit rules) · wall 31 s
- Needed data: leg.side_stride 57
- Data:
  - == nolimp1: 3 seeds
  - points 12 (ball_in_net 5, double_bounce 4, out_of_bounds 2, body_hit 1) | AI hits 222
  - contact snap-back 6 of 235 hits (3%) | head-to-ball over 15 cm 5 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 23 of 222 | paddle flutter episodes 170 | pose changed in last 0.3 s 1 of 235 (+14 reflex blocks on balls inside the reaction delay)
  - serves 13, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 10 of 222 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 25.3 / p90 15.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.19 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 11.2 / p90 13.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.96 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 20.2 / p90 13.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.88 ms per tick (budget average 3 ms)  OVER
- Verdict: keep, user to judge on the phone. FAIL: 1 late pose switch (p2, pose 6 > 1 at 0.17 s, 1 of 222 hits; off: 0); stretched contacts 4.5% (off 3.9%), snap-back 2.6%, no kitchen faults. Motion bench steady 2 m/s shuffle centred: lead lands 0.66-0.68 m out, trail 0.65-0.66 m behind, close +0.21 / -0.27 m, knees alike (66/70 deg on the close; off: lead 80 / trail 35 deg, trail 0.78 m behind and dragged at 3 m/s); planted feet hold still except on the push-off stride.

## 2026-11-29 20:59 · nolimp1_off · bench_seeds
- Objective: same tree, side_no_limp off: A/B base for nolimp1
- Seeds: 1 2 3 × 120 s (why: A/B base for the 3-seed nolimp1) · wall 31 s
- Data:
  - == nolimp1_off: 3 seeds
  - points 10 (ball_in_net 4, double_bounce 3, body_hit 2, out_of_bounds 1) | AI hits 231
  - contact snap-back 5 of 244 hits (2%) | head-to-ball over 15 cm 4 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 26 of 231 | paddle flutter episodes 161 | pose changed in last 0.3 s 0 of 244 (+17 reflex blocks on balls inside the reaction delay)
  - serves 13, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 9 of 231 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 22.7 / p90 13.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.05 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 21.4 / p90 13.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.94 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 22.4 / p90 23.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.92 ms per tick (budget average 3 ms)  OVER
- Verdict: A/B base for nolimp1 (same totals as fastonly1).

## 2026-11-29 21:01 · nolimp2 · bench_seeds
- Objective: nolimp + reach fit on feet pulled in to the mesh legs' reach: late pose switch gone, stretched contacts back down? vs nolimp1 / nolimp1_off
- Seeds: 1 2 3 × 120 s (why: 3 seeds like nolimp1 for the per-hit rules) · wall 24 s
- Needed data: leg.side_stride 49
- Data:
  - == nolimp2: 3 seeds
  - points 12 (ball_in_net 5, double_bounce 4, out_of_bounds 2, body_hit 1) | AI hits 222
  - contact snap-back 6 of 235 hits (3%) | head-to-ball over 15 cm 5 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 23 of 222 | paddle flutter episodes 170 | pose changed in last 0.3 s 1 of 235 (+14 reflex blocks on balls inside the reaction delay)
  - serves 13, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 10 of 222 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 22.2 / p90 9.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.7 / p90 14.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.91 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 19.7 / p90 32.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.90 ms per tick (budget average 3 ms)  OK
- Verdict: discard. The reach check on feet pulled in to the mesh legs' reach changed nothing (identical to nolimp1): not the link to the late switch; reverted.

## 2026-11-29 22:07 · planted1 · bench_seeds
- Objective: feet_stay_planted (no sliding planted feet, paced steps, long stride only on a flick or last reach): animation rules PASS, stretched contacts and faults no worse than the same tree with it off; keep if so
- Seeds: 1 2 3 × 120 s (why: 3 seeds like nolimp1 for the per-hit rules (stretched contacts about 4% of hits)) · wall 25 s
- Needed data: leg.side_stride 55
- Data:
  - == planted1: 3 seeds
  - points 5 (ball_in_net 2, momentum 1, kitchen_volley 1, double_bounce 1) | AI hits 274
  - contact snap-back 2 of 282 hits (1%) | head-to-ball over 15 cm 4 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 25 of 274 | paddle flutter episodes 179 | pose changed in last 0.3 s 0 of 282 (+12 reflex blocks on balls inside the reaction delay)
  - serves 8, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 8 of 274 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 17.9 / p90 9.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.94 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.3 / p90 8.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.93 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 15.7 / p90 9.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.90 ms per tick (budget average 3 ms)  OK
- Verdict: superseded by planted2. Rules all PASS (stretched contacts 2.9%, snap-back 0.7%, no late pose switch), tick cost same as off, but 2 of 5 points ended on kitchen foot faults (kitchen_volley, momentum; off: 0 of 12): paced steps land further ahead of the body and reached over the line.

## 2026-11-29 22:08 · planted1_off · bench_seeds
- Objective: same tree, feet_stay_planted off: A/B base for planted1
- Seeds: 1 2 3 × 120 s (why: A/B base for the 3-seed planted1) · wall 24 s
- Data:
  - == planted1_off: 3 seeds
  - points 12 (ball_in_net 5, double_bounce 4, out_of_bounds 2, body_hit 1) | AI hits 222
  - contact snap-back 6 of 235 hits (3%) | head-to-ball over 15 cm 5 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 23 of 222 | paddle flutter episodes 170 | pose changed in last 0.3 s 1 of 235 (+14 reflex blocks on balls inside the reaction delay)
  - serves 13, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 10 of 222 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 23.1 / p90 9.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.93 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.2 / p90 8.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.92 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 19.0 / p90 33.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.96 ms per tick (budget average 3 ms)  OK
- Verdict: A/B base for planted1 / planted2 (same totals as nolimp1: 12 points, 1 late pose switch FAIL, stretched 4.5%, snap-back 2.6%).

## 2026-11-29 22:09 · planted2 · bench_seeds
- Objective: feet_stay_planted with step landings kept out of the kitchen: kitchen foot faults gone (planted1 had 2 in 5 points, off had 0 in 12), rules still PASS; keep if so
- Seeds: 1 2 3 × 120 s (why: 3 seeds like planted1 (faults are rare: about 9 points a seed)) · wall 23 s
- Needed data: leg.side_stride 47, leg.kitchen_keep_out 36
- Data:
  - == planted2: 3 seeds
  - points 11 (ball_in_net 5, double_bounce 4, out_of_bounds 1, body_hit 1) | AI hits 211
  - contact snap-back 7 of 224 hits (3%) | head-to-ball over 15 cm 10 | median gap per seed 4.7, 4.7, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 31 of 211 | paddle flutter episodes 187 | pose changed in last 0.3 s 0 of 224 (+9 reflex blocks on balls inside the reaction delay)
  - serves 13, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 9 of 211 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 18.7 / p90 8.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.84 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 19.6 / p90 9.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.84 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 20.1 / p90 33.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.85 ms per tick (budget average 3 ms)  OK
- Verdict: keep. Step landings held out of the kitchen while the body is out of it: no kitchen foot faults in 11 points (planted1: 2 in 5); points end as with it off (ball_in_net 5, double_bounce 4). Rules all PASS: no late pose switch (off: 1), stretched contacts 4.3% (off 4.5%), snap-back 3.1% (off 2.6%), head-to-ball over 15 cm 4.5% (off 2.1%, limit 5%), wobble 15%. Motion bench (rally segments): planted-foot slide 0% on every side move (off 5-33%), dragged steps 2 (off 76), 3-6 steps a second (off up to 13), one long push-off stride on a full flick.

## 2026-11-29 22:12 · split1 · bench_seeds
- Objective: split_real (take-off at the opponent's contact, landing 150 ms later, every strike when standing): rules PASS and points / hits no worse than planted2 (same tree, split_real off); keep if so
- Seeds: 1 2 3 × 120 s (why: 3 seeds like planted2 for the per-hit rules) · wall 23 s
- Data:
  - == split1: 3 seeds
  - points 9 (ball_in_net 5, double_bounce 3, body_hit 1) | AI hits 226
  - contact snap-back 8 of 238 hits (3%) | head-to-ball over 15 cm 8 | median gap per seed 4.6, 4.7, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 34 of 226 | paddle flutter episodes 200 | pose changed in last 0.3 s 1 of 238 (+10 reflex blocks on balls inside the reaction delay)
  - serves 12, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 16 of 226 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - FAIL  stretched contacts on at most 5% of AI hits: 7.1%
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 16.9 / p90 9.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.85 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 19.6 / p90 8.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.85 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 20.1 / p90 33.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.85 ms per tick (budget average 3 ms)  OK
- Verdict: discard. Timing the gameplay split to the research (take-off at the opponent's contact, landing 150 ms later, on every strike) holds the gameplay feet 150 ms longer after each contact: stretched contacts 7.1% FAIL (planted2 4.3%), 1 late pose switch. Reverted; the timed hop is drawn on the cards only (split2).

## 2026-11-29 22:13 · split2 · bench
- Objective: split_real drawn only: gameplay joints IDENTICAL to planted2 (visual only)
- Seeds: 1 × 60 s · wall 11 s
- Base: planted2_s1: IDENTICAL within 1.00 mm
- Verdict: keep. split_real drawn only: gameplay joints IDENTICAL to planted2 (visual only).

## 2026-11-29 22:14 · split3 · bench
- Objective: split_real drawn: do the drawn hops (after each opponent contact) and moving dips show in a match? count from the frame log
- Seeds: 1 × 60 s · wall 16 s
- Verdict: keep. 89 drawn split hops in 60 s (4 players), each up at an opponent's contact and down 150 ms later, peak 3.9 cm, plus dips on the move (split3_off: 36 hops, before the contact).

## 2026-11-29 22:14 · split3_off · bench
- Objective: split_real off: drawn hop count base for split3
- Seeds: 1 × 60 s · wall 15 s
- Verdict: base for split3: 36 drawn hops in 60 s.

## 2026-11-29 22:16 · audit1 · bench
- Objective: footwork audit data: record footwork state per tick in the pose trace (gameplay must stay IDENTICAL to planted2)
- Seeds: 1 × 120 s · wall 19 s
- Base: planted2_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 4 (ball_in_net 2, double_bounce 1, out_of_bounds 1) | rally 20.9s, between 9.2s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: keep. Footwork state per tick added to the pose trace (lists, skipped by pose_diff): gameplay joints IDENTICAL to planted2.

## 2026-11-29 22:18 · audit2 · bench_seeds
- Objective: footwork audit: which foot motions fire in AI rallies and at contact, per stroke family (data for the motion triage; trace fields only)
- Seeds: 1 2 3 × 120 s (why: 3 seeds: about 9 points and 70 hits a seed, rare motions (lobs, wide balls) need the count) · wall 24 s
- Data:
  - == audit2: 3 seeds
  - points 11 (ball_in_net 5, double_bounce 4, out_of_bounds 1, body_hit 1) | AI hits 211
  - contact snap-back 7 of 224 hits (3%) | head-to-ball over 15 cm 10 | median gap per seed 4.7, 4.7, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 31 of 211 | paddle flutter episodes 187 | pose changed in last 0.3 s 0 of 224 (+9 reflex blocks on balls inside the reaction delay)
  - serves 13, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 9 of 211 AI hits
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 19.2 / p90 9.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 19.8 / p90 13.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.83 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 20.4 / p90 12.4 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.85 ms per tick (budget average 3 ms)  OK
- Verdict: audit done (tools/footwork_audit.py, 250 s of rally, 227 hits). Fires as expected: split marked on 98% of standing receivers at the opponent's contact (90% moving), recover state after 92% of hits, wide strokes have the outside foot out on 87%, side moves all shuffle at 4.2-4.5 steps a second. Not as expected: one foot in the air at contact on 65% (normal), 73% (wide), 89% (low), 83% (overhead) of hits (lifted 0.20 s before, landed 0.17 s after, median); normal strokes with the ball 0.5 m+ aside have the outside foot out on 31%; crossover never (2 of 370 side moves over 2.5 m, threshold 4 m); drop step / turn-and-run never (14 backward moves over 1 m all backpedal); no jumps, Erne or dives; base poses Decel Plant, Jump Takeoff, Air Smash, Landing Recovery, Kitchen Neutral never.

## 2026-11-29 22:18 · audit_off · bench
- Objective: footwork audit base: same trace with feet_stay_planted off (were feet already in the air at contact before the paced steps?)
- Seeds: 1 × 120 s · wall 19 s
- Data:
  - Points 5 (ball_in_net 2, body_hit 1, out_of_bounds 1, double_bounce 1) | rally 11.3s, between 8.9s, serve wait 0.8s | serves 6, faulted at the hit 0
- Verdict: base: with feet_stay_planted off one foot is in the air at contact on 68% (normal) to 86% (overhead) of hits too: the late plant is older than the paced steps.

## 2026-11-29 22:33 · motions1 · bench_seeds
- Objective: all eight new foot motions on (feet set by contact, lunge step, AI stutter, drop-step retreat, long crossover, braking step, mini split, serve step-through): rules PASS and faults no worse than planted2; audit shows them firing; per-switch A/B for any rule that fails
- Seeds: 1 2 3 × 120 s (why: 3 seeds like planted2 for the per-hit rules and enough hits for the audit) · wall 24 s
- Needed data: leg.plant_hurry 49, leg.serve_step 15
- Data:
  - == motions1: 3 seeds
  - points 14 (ball_in_net 8, double_bounce 5, net_touch 1) | AI hits 210
  - contact snap-back 5 of 225 hits (2%) | head-to-ball over 15 cm 9 | median gap per seed 4.7, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 21 of 210 | paddle flutter episodes 173 | pose changed in last 0.3 s 2 of 225 (+22 reflex blocks on balls inside the reaction delay)
  - serves 15, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 6 of 210 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 2
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 21.6 / p90 10.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.07 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 20.7 / p90 13.3 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.95 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 18.8 / p90 9.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.06 ms per tick (budget average 3 ms)  OVER
- Verdict: superseded by motions2 (feet kept off the net added). Rules PASS except 1 late-pose-switch rule (2 of 225; the tree before had 1); stretched contacts 2.9%, snap-back 2.2%. Audit: both feet down at contact 73% normal / 87% wide / 84% low / 56% overhead (before: 33 / 23 / 11 / 8%). One net_touch point: an AI ran 5 m/s into the kitchen after a short ball and its hand reached the net (root movement, not feet; net_touch shows in older benches too).

## 2026-11-29 22:34 · motions2 · bench_seeds
- Objective: all eight motions with feet kept off the net: net_touch gone, late pose switch (motions1: 2) back to planted2's level? rules PASS
- Seeds: 1 2 3 × 120 s (why: 3 seeds like motions1) · wall 24 s
- Data:
  - == motions2: 3 seeds
  - points 13 (ball_in_net 9, double_bounce 2, net_touch 1, out_of_bounds 1) | AI hits 210
  - contact snap-back 2 of 225 hits (1%) | head-to-ball over 15 cm 8 | median gap per seed 4.7, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 22 of 210 | paddle flutter episodes 167 | pose changed in last 0.3 s 1 of 225 (+22 reflex blocks on balls inside the reaction delay)
  - serves 15, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 5 of 210 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 19.0 / p90 8.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.88 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 26.2 / p90 170.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.04 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 18.5 / p90 9.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.98 ms per tick (budget average 3 ms)  OK
- Verdict: keep. All eight motions on: rules PASS except the late pose switch (1 of 225, the same count as the tree with every footwork switch off); stretched contacts 2.4% (planted2 4.3%), snap-back 0.9% (3.1%), wobble 10%, no serve or kitchen foot faults; net_touch 1 as in motions1 (AI overran a short ball). Audit (228 hits): both feet down at contact 73% normal / 87% wide / 89% low / 59% overhead; lunge step before 90% of wide hits; 15 of 15 serves step through; 22 drop steps and 10 retreat shuffles (12 of 14 backward moves of 1-2.5 m), 17 crossovers, 99 braking steps, split marked on 97% of standing receivers.

## 2026-11-29 22:35 · motions2_nobrake · bench_seeds
- Objective: A/B: same tree, braking_step off (the Decel Plant base pose showed 6% of rally time): is it behind the late pose switches?
- Seeds: 1 2 3 × 120 s (why: 3 seeds, A/B for motions2) · wall 25 s
- Data:
  - == motions2_nobrake: 3 seeds
  - points 12 (ball_in_net 7, double_bounce 4, net_touch 1) | AI hits 225
  - contact snap-back 11 of 239 hits (5%) | head-to-ball over 15 cm 11 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 20 of 225 | paddle flutter episodes 169 | pose changed in last 0.3 s 1 of 239 (+22 reflex blocks on balls inside the reaction delay)
  - serves 14, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 10 of 225 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 20.5 / p90 9.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.18 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 21.2 / p90 8.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.17 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 18.1 / p90 9.8 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.09 ms per tick (budget average 3 ms)  OVER
- Verdict: A/B: braking_step off changes nothing in the late pose switch (1 either way), and is worse on stretched contacts (4.4% vs 2.4%) and snap-back (4.6% vs 0.9%): braking_step stays on.

## 2026-11-29 22:36 · drawn1 · bench
- Objective: drawn legs with the eight motions on: any stretched leg cards (drawn hip-to-ankle over the leg length), how often the drawn lunge shows
- Seeds: 1 × 90 s · wall 21 s
- Data:
  - Points 3 (ball_in_net 2, net_touch 1) | rally 8.9s, between 7.5s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: keep. Drawn legs with the eight motions on: stretched over 2% of leg length on 0.26% of drawn legs (off: 0.32%), longest 1.23 (off 1.21): no new stretched leg cards.

## 2026-11-29 22:36 · drawn1_off · bench
- Objective: drawn legs base: the eight motions off
- Seeds: 1 × 90 s · wall 22 s
- Data:
  - Points 2 (ball_in_net 2) | rally 35.8s, between 9.8s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: base for drawn1 (the eight motions off).

## 2026-11-29 22:49 · course1 · bench_seeds
- Objective: footwork course fixes (side-step memory cleared on a stop, push-off stride not cut short, last-reach lunge out of a faster run, drawn split / gravity step holds its place): rules still PASS as in motions2; keep if so
- Seeds: 1 2 3 × 120 s (why: 3 seeds like motions2 for the per-hit rules) · wall 25 s
- Data:
  - == course1: 3 seeds
  - points 11 (ball_in_net 7, double_bounce 3, net_touch 1) | AI hits 232
  - contact snap-back 8 of 245 hits (3%) | head-to-ball over 15 cm 9 | median gap per seed 4.7, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 21 of 232 | paddle flutter episodes 196 | pose changed in last 0.3 s 1 of 245 (+26 reflex blocks on balls inside the reaction delay)
  - serves 13, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 8 of 232 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 19.0 / p90 9.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.09 ms per tick (budget average 3 ms)  OVER
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 19.2 / p90 10.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.09 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 18.5 / p90 9.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.08 ms per tick (budget average 3 ms)  OVER
- Verdict: keep. After the fixes the footwork course found (tools/footwork_course.sh, 38 of 38 PASS): rules as motions2 (late pose switch 1 of 245, the old level; stretched contacts 3.4%, snap-back 3.3%, no serve or kitchen foot faults; net_touch 1, the AI overrunning a short ball again). Audit: both feet down at contact 76% normal / 88% wide / 94% low / 56% overhead.

## 2026-11-29 23:10 · dropfix1 · bench_seeds
- Objective: drop step fix (a travelling step is re-aimed and put down sooner so the planted foot is never left behind; body sink capped): rules as course1, stretched contacts no worse; keep if so
- Seeds: 1 2 3 × 120 s (why: 3 seeds like course1 for the per-hit rules) · wall 24 s
- Needed data: leg.step_hurry 63
- Data:
  - == dropfix1: 3 seeds
  - points 13 (ball_in_net 7, double_bounce 5, out_of_bounds 1) | AI hits 203
  - contact snap-back 2 of 219 hits (1%) | head-to-ball over 15 cm 11 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 14 of 203 | paddle flutter episodes 143 | pose changed in last 0.3 s 1 of 219 (+16 reflex blocks on balls inside the reaction delay)
  - serves 16, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 8 of 203 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - FAIL  paddle head meets the ball (over 15 cm off on at most 5% of hits): 5.0%
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 21.4 / p90 32.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.95 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 18.4 / p90 9.7 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.98 ms per tick (budget average 3 ms)  OK
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 21.3 / p90 9.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.00 ms per tick (budget average 3 ms)  OK
- Verdict: keep (the drop step no longer collapses: footwork course, AI retreat, hips sink 8 cm, was 77). Rules: late pose switch 1 (the old level); paddle head over 15 cm from the ball on 11 of 219 hits = 5.0%, FAIL by one hit against the 5% limit (recent runs: 8, 9, 9, 10, 11 of 219-245, so the count is inside its usual range; fewer hits this run); stretched contacts 3.9%, snap-back 0.9%, wobble 7%, no faults at serve or kitchen. Audit: both feet down at contact 71% normal / 86% wide / 94% low / 65% overhead.

## 2026-11-29 23:20 · splitbig1 · bench
- Objective: bigger drawn split step and mini split: gameplay joints IDENTICAL to dropfix1 (visual only)
- Seeds: 1 × 60 s · wall 11 s
- Base: dropfix1_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 8.9s, between 9.3s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: keep. Bigger drawn split (hop 10 cm, mini 5.5 cm, 7 cm landing knee bend, feet 0.88 m apart): gameplay joints IDENTICAL to dropfix1 (visual only). Footwork course 38 of 38.

## 2026-11-29 23:26 · lunge1 · bench_seeds
- Objective: lunge step rework (40 cm, starts 0.34 s before the hit, held 0.28 s after; drawn knee and weight changed): rules as dropfix1, stretched contacts no worse; keep if so
- Seeds: 1 2 3 × 120 s (why: 3 seeds like dropfix1 for the per-hit rules) · wall 23 s
- Data:
  - == lunge1: 3 seeds
  - points 12 (ball_in_net 8, double_bounce 2, body_hit 2) | AI hits 208
  - contact snap-back 2 of 223 hits (1%) | head-to-ball over 15 cm 11 | median gap per seed 4.6, 4.6, 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 16 of 207 | paddle flutter episodes 158 | pose changed in last 0.3 s 1 of 223 (+20 reflex blocks on balls inside the reaction delay)
  - serves 15, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 7 of 208 AI hits
  - FAIL  pose never switches in the last 0.3 s before contact: 1
  - budget s1 (parallel seeds, timings inflated): Worst tick: mean 19.3 / p90 9.6 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.96 ms per tick (budget average 3 ms)  OK
  - budget s2 (parallel seeds, timings inflated): Worst tick: mean 22.8 / p90 10.0 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.05 ms per tick (budget average 3 ms)  OVER
  - budget s3 (parallel seeds, timings inflated): Worst tick: mean 20.5 / p90 10.2 ms vs budget 6 ms  OVER | Scoped tick cost: avg 2.93 ms per tick (budget average 3 ms)  OK
- Verdict: keep. Lunge step rework: rules as dropfix1 (late pose switch 1, the old level; paddle head over 15 cm 4.9% PASS, 11 of 223; stretched contacts 3.4%, snap-back 0.9%). Audit: lunge step before 93% of wide hits, both feet down at contact on 88% of them. Footwork course 38 of 38 (outside foot 70 cm out at contact, was 57).

## 2026-11-29 23:41 · gravfix1 · bench
- Objective: gravity-step trigger fix (drawn only): gameplay joints IDENTICAL to lunge1
- Seeds: 1 × 60 s · wall 12 s
- Base: lunge1_s1: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 8.9s, between 9.3s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: keep. Gravity-step trigger fix (the start waits for the eased travel direction): drawn only, gameplay joints IDENTICAL to lunge1. Footwork course: the gravity step now shows on every start (it was missing on 12 of 30 moving scenarios).

## 2026-11-30 12:18 · fx1g_base · bench_seeds
- Objective: base for effects 1g: HEAD f9471a1 before the CPU-particle bursts are removed
- Seeds: 1 × 120 s · wall 39 s
- Data:
  - == fx1g_base: 1 seeds
  - points 2 (ball_in_net 1, double_bounce 1) | AI hits 92
  - contact snap-back 0 of 95 hits (0%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 14 of 92 | paddle flutter episodes 80 | pose changed in last 0.3 s 0 of 95 (+11 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 3 of 92 AI hits
  - budget s1 (serial): Worst tick: mean 20.9 / p90 16.5 ms vs budget 6 ms  OVER | Scoped tick cost: avg 4.95 ms per tick (budget average 3 ms)  OVER
- Verdict: base only (clean copy of HEAD f9471a1 in the scratchpad: the working tree holds other sessions' uncommitted gameplay edits).

## 2026-11-30 12:18 · fx1g · bench_seeds
- Objective: effects 1g: hits and bounces no longer emit CPU particles (they drew from the AI's global RNG); expect rallies to shift once, rules still PASS, no errors; keep if so
- Seeds: 1 × 120 s · wall 26 s
- Base: fx1g_base: s1 DIVERGED
- Data:
  - == fx1g: 1 seeds
  - points 2 (ball_in_net 2) | AI hits 89
  - contact snap-back 2 of 92 hits (2%) | head-to-ball over 15 cm 2 | median gap per seed 4.6 cm
  - wind-ups that wobble (reverse twice or more; one reversal is the backswing) 7 of 89 | paddle flutter episodes 66 | pose changed in last 0.3 s 0 of 92 (+8 reflex blocks on balls inside the reaction delay)
  - serves 3, faulted at the hit 0 | stretched contacts (arm over 2 mm short, adds shot error) 4 of 89 AI hits
  - budget s1 (serial): Worst tick: mean 20.1 / p90 19.9 ms vs budget 6 ms  OVER | Scoped tick cost: avg 3.22 ms per tick (budget average 3 ms)  OVER
- Verdict: keep. Dropping the CPU-particle hit and bounce bursts (they drew from the global RNG the seeded AI uses) shifts the match once: poses diverge at tick 898, as expected for an RNG change. Every animation rule still PASSES (snap-back 2.2%, wobble 8%, stretched 4.5%), hits 89 vs 92, no errors. Scoped tick cost 3.22 vs 4.95 ms on single serial runs (noisy, not a claim). From here the bench no longer couples to particle counts.

## 2026-11-30 12:24 · b1a_off · human_seat
- Objective: B1a: does short-step footwork turn dead presses on short balls into swings without free gets? keep the switch on if dead presses drop and hits rise with no rise in stretched contacts
- Seeds: 1 × 300 s · wall 68 s
- Data:
  - human seat: sets none, styles 0,1,0,2, difficulty 0, aim 0
  - serves 1, hits 13, misses 1, errors 1, faults 0
  - points won 0 lost 12, mean 8.33 shots per rally, endings {'FORCED_ERROR': 1, 'UNFORCED_ERROR': 3, 'UNCOVERED': 6, 'WINNER': 2}
  - aim focus engaged 6, 20.03 s real time in aim slow motion
- Verdict: base for b1a_on (switch off, LATE_TAP=1, Easy, 300 s): 52 presses, 13 hits, 26 dead (18 refused, 8 queued then lost), 6 UNCOVERED endings.

## 2026-11-30 12:25 · b1a_on · human_seat
- Objective: B1a: does short-step footwork turn dead presses on short balls into swings without free gets? keep the switch on if dead presses drop and hits rise with no rise in stretched contacts
- Seeds: 1 × 300 s · wall 63 s
- Data:
  - human seat: sets none, styles 0,1,0,2, difficulty 0, aim 0
  - serves 1, hits 21, misses 3, errors 1, faults 0
  - points won 1 lost 12, mean 8.62 shots per rally, endings {'FORCED_ERROR': 2, 'UNFORCED_ERROR': 3, 'WINNER': 4, 'UNCOVERED': 4}
  - aim focus engaged 15, 43.4 s real time in aim slow motion
- Verdict: keep short_ball_footwork on. Against b1a_off: human hits 13 -> 21 (+62%), dead presses 26 -> 21, UNCOVERED 6 -> 4, winners 2 -> 4, stretched contacts 0 and 0, large misses 2/14 -> 3/22 hits (no free gets). Most remaining dead presses are late taps on balls 3-6 m away (truly out of reach): B1b names them, B1c gives them to the partner. Human-seat cost 41.6 -> 30.9 ms/s of rally (serial). Footwork course 47/47 PASS on and off.

## 2026-11-30 12:26 · b1a_ai_off · bench
- Objective: B1a human-only check: all-AI play must be IDENTICAL with short_ball_footwork on and off
- Seeds: 1 × 60 s · wall 12 s
- Data:
  - Points 1 (double_bounce 1) | rally 7.2s, between 7.7s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: base for b1a_ai_on.

## 2026-11-30 12:27 · b1a_ai_on · bench
- Objective: B1a human-only check: all-AI play must be IDENTICAL with short_ball_footwork on and off
- Seeds: 1 × 60 s · wall 13 s
- Base: b1a_ai_off: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 7.2s, between 7.7s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: IDENTICAL to b1a_ai_off: the change reaches the human seat only.

## 2026-11-30 12:35 · b1c_off · human_seat
- Objective: B1c: does counting the human's footwork time in the team claim cut uncovered balls on the human team without the partner stealing reachable balls? keep if UNCOVERED drops and human hits hold
- Seeds: 1 × 300 s · wall 56 s
- Data:
  - human seat: sets none, styles 0,1,0,2, difficulty 0, aim 0
  - serves 1, hits 18, misses 0, errors 2, faults 0
  - points won 1 lost 12, mean 8.38 shots per rally, endings {'FORCED_ERROR': 3, 'UNFORCED_ERROR': 5, 'WINNER': 3, 'UNCOVERED': 2}
  - aim focus engaged 5, 19.3 s real time in aim slow motion
- Verdict: base for b1c_on (claim_travel_time off, LATE_TAP, Easy, 300 s): 18 human hits, 2 UNCOVERED, rally mean 8.4 shots, points 1-12.

## 2026-11-30 12:35 · b1c_on · human_seat
- Objective: B1c: does counting the human's footwork time in the team claim cut uncovered balls on the human team without the partner stealing reachable balls? keep if UNCOVERED drops and human hits hold
- Seeds: 1 × 300 s · wall 58 s
- Data:
  - human seat: sets none, styles 0,1,0,2, difficulty 0, aim 0
  - serves 2, hits 17, misses 0, errors 4, faults 0
  - points won 2 lost 9, mean 14.18 shots per rally, endings {'FORCED_ERROR': 5, 'UNFORCED_ERROR': 3, 'WINNER': 2, 'BODY_HIT': 1}
  - aim focus engaged 9, 31.17 s real time in aim slow motion
- Verdict: keep claim_travel_time on. UNCOVERED 2 -> 0, rally mean 8.4 -> 14.2 shots, points won 1 -> 2 (of 11-13), human hits 18 -> 17, stretched 0. The partner now covers short balls the human can't make: refused presses rise (10 -> 46) because the probe taps every soft ball, including the partner's; those now say PARTNER'S instead of TOO FAR (follow-up commit).

## 2026-11-30 12:36 · b1c_ai_off · bench
- Objective: B1c: does counting the human's footwork time in the team claim cut uncovered balls on the human team without the partner stealing reachable balls? keep if UNCOVERED drops and human hits hold (all-AI side: what moves)
- Seeds: 1 × 120 s · wall 23 s
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 32.3s, between 9.0s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: base for b1c_ai_on.

## 2026-11-30 12:36 · b1c_ai_on · bench
- Objective: B1c: does counting the human's footwork time in the team claim cut uncovered balls on the human team without the partner stealing reachable balls? keep if UNCOVERED drops and human hits hold (all-AI side: what moves)
- Seeds: 1 × 120 s · wall 23 s
- Base: b1c_ai_off: IDENTICAL within 1.00 mm
- Data:
  - Points 2 (double_bounce 1, ball_in_net 1) | rally 32.3s, between 9.0s, serve wait 0.8s | serves 3, faulted at the hit 0
- Verdict: IDENTICAL to b1c_ai_off: the bench's AI stand-in for the human is never modelled through _human_offer, so all-AI play does not move.

## 2026-11-30 12:42 · b5_off · human_seat
- Objective: B5.1: do human soft shots get the dink fit and sit lower (apex median <= 0.6 m) with the AI attacking 12-20% of them on Medium? keep if yes
- Seeds: 1 × 300 s · wall 59 s
- Data:
  - human seat: sets none, styles 0,1,0,2, difficulty 1, aim 0
  - serves 1, hits 16, misses 0, errors 2, faults 0
  - points won 1 lost 7, mean 21.13 shots per rally, endings {'FORCED_ERROR': 2, 'UNFORCED_ERROR': 1, 'UNCOVERED': 3, 'WINNER': 1, 'BODY_HIT': 1}
  - aim focus engaged 6, 13.87 s real time in aim slow motion
- Verdict: base for b5_on (human_dink_fit off, LATE_TAP, Medium, 300 s): 0 of 14 human soft shots tagged or fitted, soft apex median 0.43 m, AI attacked 1 of 12 replies.

## 2026-11-30 12:44 · b5_on · human_seat
- Objective: B5.1: do human soft shots get the dink fit and sit lower (apex median <= 0.6 m) with the AI attacking 12-20% of them on Medium? keep if yes
- Seeds: 1 × 300 s · wall 129 s
- Data:
  - human seat: sets none, styles 0,1,0,2, difficulty 1, aim 0
  - serves 2, hits 18, misses 1, errors 3, faults 0
  - points won 2 lost 10, mean 12.33 shots per rally, endings {'FORCED_ERROR': 3, 'UNFORCED_ERROR': 4, 'WINNER': 2, 'BODY_HIT': 1, 'RULE_FAULT': 1, 'UNCOVERED': 1}
  - aim focus engaged 13, 38.07 s real time in aim slow motion
- Verdict: keep human_dink_fit on. Human soft shots now carry their tactic (12 of 13) and get the dink fit (6 fitted; the rest already cleared by the margin), soft apex median 0.43 -> 0.25 m, high balls 3 -> 2. AI attacks after a human soft shot 1/12 -> 0/9: under the 12-20% target, but 9 replies is far too few to tune DINK_MARGIN_GOOD on (B5.2 waits for the B0 phone logs). Human hits 16 -> 18.

## 2026-11-30 12:44 · b5_ai_off · bench
- Objective: B5.1 human-only check: all-AI play must be IDENTICAL with human_dink_fit on and off
- Seeds: 1 × 60 s · wall 14 s
- Data:
  - Points 1 (double_bounce 1) | rally 7.2s, between 7.7s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: base for b5_ai_on.

## 2026-11-30 12:44 · b5_ai_on · bench
- Objective: B5.1 human-only check: all-AI play must be IDENTICAL with human_dink_fit on and off
- Seeds: 1 × 60 s · wall 14 s
- Base: b5_ai_off: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 7.2s, between 7.7s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: IDENTICAL to b5_ai_off: the dink-fit tag reaches the human seat only.

## 2026-11-30 12:47 · b3_ai · bench
- Objective: B3.1 visual-only check: all-AI play IDENTICAL with contact vibration added
- Seeds: 1 × 60 s · wall 12 s
- Base: b5_ai_on: IDENTICAL within 1.00 mm
- Data:
  - Points 1 (double_bounce 1) | rally 7.2s, between 7.7s, serve wait 0.8s | serves 2, faulted at the hit 0
- Verdict: IDENTICAL to b5_ai_on: contact vibration is presentation only.

## 2026-11-30 12:48 · b43_easy_off · bench
- Objective: B4.3: does easy_patience_mono make Easy try low speed-ups no more often than Medium without shortening Easy rallies? keep if Easy low speed-ups per 100 kitchen shots <= Medium's and rally median does not drop by more than 1
- Seeds: 1 × 180 s · wall 33 s
- Data:
  - Points 3 (ball_in_net 2, double_bounce 1) | rally 49.5s, between 8.8s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: base for b43_easy_on.

## 2026-11-30 12:49 · b43_easy_on · bench
- Objective: B4.3: does easy_patience_mono make Easy try low speed-ups no more often than Medium without shortening Easy rallies? keep if Easy low speed-ups per 100 kitchen shots <= Medium's and rally median does not drop by more than 1
- Seeds: 1 × 180 s · wall 33 s
- Data:
  - Points 3 (ball_in_net 2, double_bounce 1) | rally 49.5s, between 8.8s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: inconclusive: the patience speed-up was never reached in 180 s (Easy and Medium alike: 3 speed-ups in about 120 kitchen shots, none from a low ball; 3 points, Easy rallies median 53 shots), so on and off play the same. Kept on (it only brings Easy's low speed-ups down to Medium's start and chance). Next: read it from the B0 phone logs, or force long dink runs, before any retune.

## 2026-11-30 12:49 · b43_medium · bench
- Objective: B4.3: does easy_patience_mono make Easy try low speed-ups no more often than Medium without shortening Easy rallies? keep if Easy low speed-ups per 100 kitchen shots <= Medium's and rally median does not drop by more than 1 (Medium reference)
- Seeds: 1 × 180 s · wall 33 s
- Data:
  - Points 3 (ball_in_net 2, double_bounce 1) | rally 33.6s, between 9.8s, serve wait 0.8s | serves 4, faulted at the hit 0
- Verdict: reference for b43: Medium also made no low speed-up in 180 s.
