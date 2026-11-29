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
| 12 | Split step by the numbers (switch `split_real`): up at the opponent's contact, down 150 ms later, on every contact while standing; feet land 0.76 m apart; a 3 cm dip instead when already moving | `card_motion_layer.gd` `_footwork_flow` | drawn only |
| 13 | Gravity step the right way round: on the read the near foot pulls 7 cm in under the body while the body drops and leans toward the ball (it stepped out before: the slow jab step) | same | drawn only |

Measured (`tools/foot_skate.py`, rally segments): planted-foot slide 0% on every side move
(was 5-33%), dragged steps 2 (was 76), floating feet 3% (was 11%). Match bench `planted2`: rules
PASS, no kitchen foot faults.
Split step: 89 drawn hops in a 60 s match, each after an opponent's contact (was 36, before it).

## Next, in order (sequences in `docs/FOOTWORK_RESEARCH.md` section 4)

1. Split step: far foot down first (one physics tick apart at most, so it may not show); the
   gameplay feet keep their own timing (moving them to the research timing stretched contacts:
   bench `split1`).
2. (done: rows 12-13)
3. Backward: drop step, then a side-on shuffle; crossover and run for a deep lob. No long backpedal.
4. Moves of 2 m or more: crossover first step, running steps, big outside-foot plant.
5. Last reach: outside-foot lunge timed to contact, a hop when there is no time for two steps,
   push back off the outside leg, crossover step to recover.
6. Plant timing against the paddle keys: outside foot down before the forward swing starts.

## Not built

- A real diagonal crossover in the gameplay legs (outside leg driving across with the hips
  turned). The legs still run facing the net; only the drawn hips and chest turn.
- A semi-open or neutral hitting stance chosen on arrival. Drives already pick open or closed
  (`drive_preparation_state.gd`); other strokes use the authored pose.
- Uneven landing in the air (see the second limit).
