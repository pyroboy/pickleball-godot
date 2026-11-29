# Diagonal footwork plan

Asked 2026-11-24: are the flow split step, gravity step, crossover, V-cut and prep steps in
the game? Mostly not. This is what was there, what was built, and what is left.

## What the code had

- `split_step_timing.gd`: one neutral split per opponent strike: load, a 2.5 cm unweight, land
  on the same spots, then `push_off` once the ball's direction is read, then recover. Both feet
  together; under one card pixel (2.8 cm), so it does not show.
- `footwork_motion_state.gd`: travel is forward, sideways, backward or backward-sideways,
  always facing the net. No forward-diagonal state, no hip turn.
- `charged_footwork.gd`: approach to the hitting spot is shuffle, crossover (over 0.85 m, not at
  the kitchen), then slow `adjust` steps inside 0.3 m, plant, load.
- A drop step exists only for a lob behind the player.

## Limits that shape the build

- **The cards cannot show a foot turning.** The shoe card is drawn along the shin, so "the
  inside foot pivots open" has to be shown as where the foot lands, not which way it points.
- **Direction is not known mid-air.** The hop lands 25 ms after the opponent's strike and the
  AI reads direction after its reaction delay, so "land outside foot first" is shown at
  `push_off` (the moment the direction is read): the inside foot is the one that moves.
- **Ball in play: hands and paddle stay where gameplay has them.** Body moves are drawn on
  hips, torso, head, shoulders and legs only.

## Built

| # | Move | Where | Kind |
|---|---|---|---|
| 1 | Flow split step: a hop that shows, landing wider | `card_motion_layer.gd` `_footwork_flow` | drawn only |
| 2 | Gravity step: on the read, the inside foot lifts and lands toward the ball while the body drops and leans into the move | same | drawn only |
| 3 | Diagonal travel and V-cut: hips and chest turn toward a forward-diagonal run | same | drawn only |
| 4 | Prep steps: quick small stutter steps inside 0.3 m of the hitting spot | `player_leg_ik.gd` (`STUTTER_*`) | gameplay feet |
| - | Side shuffle: feet wide, never crossing, body lower | `player_leg_ik.gd` (`SHUFFLE_*`), `_shuffle_low` | gameplay feet + drawn |

Dials are constants at the top of each file. Check with `tools/motion_bench.sh` (columns
`hop`, `drop`, `turn`) and, for the split, a match frame log (`flow` in the drawn joints).

## Built 2026-11-29: feet stay planted

Research and rules: `docs/FOOTWORK_RESEARCH.md`. Switch `feet_stay_planted` (`perf_toggles.gd`).

| # | Change | Where | Kind |
|---|---|---|---|
| 5 | A planted foot never slides: the foot in the air is put down before the planted one passes the leg's reach | `player_leg_ik.gd` `_side_drag` | gameplay feet |
| 6 | The long push-off stride (and the drawn lunge) only on a full-speed flick from planted feet, once, or the last reach for a ball | `_side_flick`, `_side_stride_pick` | gameplay feet |
| 7 | Every close is a lifted step; a toe drag (25 cm, 1 m/s at most) only on the last reach | same | gameplay feet |
| 8 | Steps paced by speed: 2.6-5 steps a second, at most 0.9 m forward / 0.6 m backward (was up to 13 a second, 10 cm long) | `_step_period` | gameplay feet |
| 9 | Side moves at any speed step lead / close, feet 0.26-1.05 m apart; the running shuffle from 2.3 m/s | `_side_stride_amount` | gameplay feet |
| 10 | Step landings stay out of the kitchen while the body is out of it | `_keep_out_of_kitchen` | gameplay feet |
| 11 | Planted feet drawn where they stand, at floor height, in every move | `card_motion_layer.gd` `_shuffle_low` | drawn only |
| 12 | Split step by the numbers (switch `split_real`): up at the opponent's contact, down 180 ms later, on every contact while standing: feet 10 cm off the floor, a 7 cm knee bend on landing, feet 0.88 m apart; a 5 cm dip instead when already moving (sizes raised after "too subtle": the hop was 4 cm, 1.4 card pixels) | `card_motion_layer.gd` `_footwork_flow` | drawn only |
| 13 | Gravity step the right way round: on the read the near foot pulls 7 cm in under the body while the body drops and leans toward the ball (it stepped out before: the slow jab step) | same | drawn only |

Measured (`tools/foot_skate.py`, rally segments): planted-foot slide 0% on every side move
(was 5-33%), dragged steps 2 (was 76), floating feet 3% (was 11%). Match bench `planted2`: rules
PASS, no kitchen foot faults.
Split step: 89 drawn hops in a 60 s match, each after an opponent's contact (was 36, before it).

## Audit 2026-11-29: are the motions used when expected?

`python3 tools/footwork_audit.py <bench seeds>` (footwork state per tick is in the pose trace).
3 seeds of AI rallies, 250 s, 227 hits (`audit2` in `docs/BENCH_LOG.md`):

| Check | Result |
|---|---|
| Split at the opponent's contact | 98% of standing receivers, 90% of moving ones (a dip) |
| Recovery after a hit | 92% |
| Side moves | 370, all shuffle, 4.2-4.5 steps a second, 30 cm steps |
| Wide strokes: outside foot out toward the ball | 87% |
| Normal strokes, ball 0.5 m or more aside: outside foot out | 31% |
| **Both feet down at contact** | normal 33%, wide 23%, low 11%, overhead 8% (the foot lifts 0.20 s before and lands 0.17 s after) |
| Crossover | never (2 side moves over 2.5 m; it needs 4 m) |
| Drop step, turn-and-run | never (14 backward moves over 1 m were all backpedals) |
| Jumps, scissor kick, Erne, dive | none in AI rallies |
| Base poses never shown | Decel Plant, Jump Takeoff, Air Smash, Landing Recovery, Kitchen Neutral, Punch Volley Ready |

Your own seat (scripted, `tools/_human_perf_probe.gd` with `--pose-trace`): both feet down on
92% of normal hits; it barely moves, so its moves are not covered.

## Built 2026-11-29: eight motions from the audit

One switch each in `perf_toggles.gd`. Match bench `motions2`, audit of 228 hits.

| # | Motion (switch) | What it does | Seen in the audit |
|---|---|---|---|
| 14 | Feet set by contact (`feet_set_contact`) | Inside 0.4 s of your own contact a step in the air lands 60 ms before it; a nearly standing player starts no step that cannot | Both feet down at contact: normal 73%, wide 87%, low 89%, overhead 59% (was 33 / 23 / 11 / 8%) |
| 15 | Lunge step, step-in and step-out (`lunge_step`) | AI: contact 0.65 m or more aside, or 0.6 m in front: the outside foot steps toward it (up to 40 cm aside, 20 cm in) 0.34 s before the hit and stays out 0.28 s after it; drawn as a lunge with the knee over the toes and 60% of the weight on that leg (reworked after "looks weird": it was 28 cm, 0.4 s early, back the tick after the hit, with the hips slid over the foot and the knee folded out sideways) | Before 90% of wide hits, 15% of normal and low |
| 16 | AI stutter steps (`ai_stutter`) | Last 0.3 m to the spot with a hit coming: quick small steps | 0.1 s bursts, 3.6% of rally time |
| 17 | Drop step and retreat shuffle (`retreat_drop_step`) | A retreat with 1.2 m to go (or 0.6 m gone): hips open 60 deg, drop step 0.22 s, side-on shuffle, facing the net again 0.45 s before contact | 22 drop steps; 12 of 14 backward moves of 1-2.5 m |
| 18 | Long-move crossover (`crossover_long`) | 2 m or more to go sideways: cross over and run, shuffle inside 0.9 m of the spot | 17 in 228 s |
| 19 | Braking step (`braking_step`) | Hard stop from a run: steps land 16 cm further ahead, the Decel Plant pose shows | 99; Decel Plant 6% of rally time (was never) |
| 20 | Mini split (`split_mini`) | Split hop 5.5 cm near the kitchen line, 10 cm at the baseline | drawn only |
| 21 | Serve step-through (`serve_step_through`) | Once the serve is hit the back foot steps 28 cm past the front foot, holds 0.6 s | 15 of 15 serves |

Also: step landings never come within 35 cm of the net.

Rules PASS (stretched contacts 2.4%, snap-back 0.9%), except the late-pose-switch rule at 1 of
225 hits, the same as with every footwork switch off. Drawn legs: no new stretched leg cards
(bench `drawn1`).

## The footwork course (one bench for every motion)

`tools/footwork_course.sh <name>` (about 20 s): one player runs 47 scenarios in two passes and each
is checked, PASS / FAIL, exit code 1 on any fail. Scenarios and their checks: `COURSE` in
`tools/footwork_course.gd`; `TRACE="text"` prints one tick by tick.

- **Your stick**: the stick's own speed-up, reverse and brake. Ready stance, full flicks,
  half and slow side steps, quick and full-speed side to side, walk, sprint and brake, run up
  to the kitchen line, short backpedal, long retreats, forward diagonal, long side run, and
  top speed in all eight directions.
- **AI**: its own velocity law to a spot, with a staged contact: short and long side moves,
  retreat, forward run, wide ball (lunge step, both sides), short ball (step-in), ball at the
  body (no lunge), last reach on the run.
- **Staged events**: an opponent's contact (split at the baseline, mini split at the kitchen,
  dip while moving), a serve just hit, a jump and a scissor-kick jump.
- **Always checked**: planted feet do not slide or float, no drawn leg over 10% past its
  length, at most 7.5 steps a second. It also prints the legs' cost per tick.

- **Old steps added (second round)**: a lob going over the head (the original lob drop step,
  turn-and-run, replant and facing the net again), the gravity step on a start, the running
  cycle's airborne phase, and the shuffle and run base poses.
- **Second pass, your own seat with real balls** (`tools/footwork_held.gd`): the practice drive
  drill feeds seven balls (at the body, 0.8 and 1.0 m aside on both sides, short, deep) while HIT
  is held and released like a thumb. Checked: the split step at the feed, the ball hit, both feet
  down at contact, the wide stance on a wide ball, the drive stance. `HELD=0` skips this pass.

47 of 47 PASS; with the footwork switches off, 10 of the first 38 (it catches the old behaviour).

Found by the old-step scenarios:
- The gravity step fired on only some starts (flick right yes, left no; slow side step yes, walk
  forward no): fixed, it now shows on every start.
- **The held shot's own footwork never starts** (split, shuffle or crossover, stutter steps,
  plant, load in `charged_footwork.gd`): not in any of the seven feeds, and not once in an 83 s
  scripted match. At 0.8 m aside the ball is reached from the lunge pose; at 1.0 m aside one side
  hits and the other misses, and the plan that would carry the player comes back as
  "preparation only". Not changed: whether it should start is a design call. Legs'
cost 0.14 ms a tick, the same with the new footwork on or off. Bugs it found and that were fixed:
a full flick after an earlier side move got no push-off stride; the push-off stride was cut 20 cm
short on the first tick of a flick from a dead stop; the split's wide landing and the gravity
step slid the drawn foot back along the floor; the last-reach lunge never came out of a side run
over 2.3 m/s. Not in the course: Erne, dive, the serve stance, the jammed and emergency recoveries, and the
walk between points (the motion bench has the standing stances).

Drop step fix (after "the drop step looks bad"): on an AI retreat the hips sank from 108 to 54 cm
(drawn: 32 cm). A paced step was timed and aimed for the slow start of the move, so while the body
sped up one foot hung in the air and the other was left 0.7 m behind, and the body dropped to reach
both. Now a travelling step is re-aimed every tick to where the body will be and put down before the
planted foot is 0.36 m behind (`_keep_step_in_reach`), and the body never lowers more than 22 cm to
reach its feet. The course checks it on every scenario: the drawn body may sit at most 25 cm below
its standing height (AI retreat: 8 cm).

## Still open

- Overheads: both feet down on 59% (players are still moving at 0.7 m/s on average).
- Turn-and-run for a deep lob fired once; jumps, scissor kick, Erne and dive did not come up in
  AI rallies: test from your own seat.
- Your own joystick moves are not covered by a bench (the scripted seat barely moves).
- Far foot down first in the split: one physics tick apart at most, so it may not show.

## Not built

- A real diagonal crossover in the gameplay legs (outside leg driving across with the hips
  turned). The legs still run facing the net; only the drawn hips and chest turn.
- A semi-open or neutral hitting stance chosen on arrival. Drives already pick open or closed
  (`drive_preparation_state.gd`); other strokes use the authored pose.
- Uneven landing in the air (see the second limit).
