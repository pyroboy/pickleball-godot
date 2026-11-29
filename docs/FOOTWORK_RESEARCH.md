# Footwork research: how feet really move, and the rules the game steps by

Written 2026-11-29. Asked for: real pickleball footwork with proper sequences (diagonals, split
step, backward, wide split, hop reach, a proper foot drag), timed with the paddle poses, and no
more slippery feet. This file is the research and the rules taken from it; what is built is in
`docs/FOOTWORK_PLAN.md`.

Source tags: **[paper]** full text read, **[abstract]** abstract only, **[coach]** coaching or
federation material, **[2nd]** read in another paper that quotes it, **[ours]** our own
arithmetic or inference. Nothing here is from memory alone.

## 1. What was wrong (measured before any change)

`tools/motion_bench.sh` + `tools/foot_skate.py`, drawn feet, per physics tick:

| Finding | Number | Cause |
|---|---|---|
| Planted feet slide in side moves | 10-33% of planted ticks at 1.5-2 m/s, 25-80% in quick side-to-side | Any speed-up over 5 m/s² made a "lunge" stride 0.27 s long; the trail foot slid 35 cm behind it, then was pulled in along the floor |
| Planted feet float | 11% of planted ticks, up to 11 cm off the floor | The hidden leg cannot reach a far foot and holds it up; the cards copied that height |
| Micro steps | 12 steps a second, 10 cm long, at 0.8 m/s; 7 a second walking | A foot re-stepped every 7 cm of travel |
| Dragged steps | 50-76 steps never lifted (9-12 m of floor drag per bench run) | Closes were drawn as drags |
| A foot planted ahead was lifted at once | hung in the air 0.3 s | The running cycle lifted any foot over 0.5 m from the body, ahead or behind |

## 2. What the research says

### Split step
- Take-off is at the opponent's contact (+9 ± 36 ms), landing 152 ± 25 ms after it, flight about
  142 ms. Landing is the most consistent event. [paper] Mecheri et al. 2019, J Sports Sci,
  https://pure.port.ac.uk/ws/files/13666713/Mecheri_et_al._Accepted.pdf
- Hop height follows from the flight time: about 2.5 cm for 142 ms, 5 cm for 200 ms. [ours]
- First foot movement toward the ball comes 266 ± 43 ms after contact (110-160 ms after
  landing); first racket movement at 187 ms. [paper] Mecheri 2019
- Badminton: hop 14-37 ms after the hit, landing 117-138 ms after; the leg away from the ball
  gives the main push, peaking at 0.27-0.39 s. [paper] Hsueh, Pan & Tsai 2016,
  https://ojs.ub.uni-konstanz.de/cpa/article/view/6891
- It works: target reached in 764 ms with a split step, 868 ms without; landing too early gives
  7.8% wrong-way starts vs 0.8%. [abstract] Uzu, Shinya & Oda 2009,
  https://doi.org/10.1080/02640410903233222
- Players do not stop for it: 83% of 18,856 tennis actions had one, at 0.6-1.9 m/s body speed
  (fastest when coming to the net). [paper] Filipčič et al. 2017,
  https://pmc.ncbi.nlm.nih.gov/articles/PMC5304280
- Width: top badminton players land about half their body height apart. [paper] Shishido &
  Nishijima 2025, https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11698525/
- Uneven landing: good players land first on the foot away from the ball; the near foot lands a
  moment later, turned out. [coach] Kovacs, Roetert & Ellenbecker,
  https://us.humankinetics.com/blogs/excerpt/major-movements
- Pickleball: land as you hear the pop; heels barely leave the ground; "move, split, in" through
  the transition zone; wide and low at the kitchen line. [coach] USA Pickleball / The Dink,
  https://www.thedinkpickleball.com/the-split-step-in-pickleball-fix-your-timing-now/

### First step
- Three ways to start sideways: jab (near foot steps out), pivot (near foot turns in place),
  gravity step (near foot pulls in under the body so the body falls toward the ball). On hard wide
  balls players reached 52% with the gravity step, 49% pivot, 34% jab. The body leaves its base
  after 0.15 s (gravity), 0.3 s (pivot), 0.5 s (jab). On easy balls it made no difference.
  [paper] Bragg & Andriacchi 2001, https://ojs.ub.uni-konstanz.de/cpa/article/view/3761
- Volleys: reaction 205-226 ms; a same-side step before any crossover in 34-45% of trials; fast
  balls get a hard push from the far foot. [abstract] Chow et al. 1999

### Side movement
- Shuffle when one or two steps from the ball; cross over for more distance. [coach] Dougherty,
  TennisPlayer.net
- At 3 m/s (the top comfortable speed for both) the side step and the crossover each have a
  moment with both feet off the ground after the lead foot leaves; the trail foot lands on its
  forefoot. So a fast shuffle is lifted and placed, never dragged. [paper] Kuntze, Sellers &
  Mansfield 2009, https://www.jssm.org/jssm-08-1.xml-Fulltext
- A shuffle's braking step: approach 2.0-2.1 m/s, foot on the ground 0.32-0.36 s. [paper] Han et
  al. 2026, https://kjss.sports.re.kr/assets/pdf/1084/journal-37-2-367.pdf
- Lower hips at foot contact explain 35% of side-cut performance. [abstract] Shimokochi 2013
- Not found: a paper giving shuffle step length, the smallest foot gap, or the distance where
  players switch to a crossover. Those numbers below are ours.

### Backward and diagonal
- Backward running is 26-29% slower than forward, with shorter steps and less time in the air.
  [abstract] Uthoff et al. 2021, https://pubmed.ncbi.nlm.nih.gov/33711913/
- "Never backpedal to hit an overhead": turn side-on and shuffle. A lob that beats you: turn
  fully, run, curve round behind the ball. [coach] USA Pickleball 2025
- Drop step (the back foot opens the hips) + shuffle for a ball a couple of steps away; drop step
  + crossover run for deeper. At the kitchen: the hitting-side foot drops half a step back at 45°,
  hit, then slides back up to the line. [coach] The Dink 2026; USA Pickleball

### Last steps before the hit
- Lunge within one step: the outside foot steps, about 70% of the weight on it, push off the
  inside leg to recover; never lunge off the inside foot. A bigger "load" plant when pulled wide.
  [coach] Pickleball Union 2025
- Kitchen line: shuffle, no crossing on the forehand side, a crossover only for a short wide
  backhand dink; small adjustment steps no longer than a shoe. [coach] USA Pickleball
- Badminton lunge: lead foot lands heel first and stays down 0.69 s (skilled); reach up to 1.2-1.5
  body heights from the start with the approach. [paper] Lam et al. 2018,
  https://www.ncbi.nlm.nih.gov/pmc/articles/PMC6185854/
- Arriving fast costs the swing: at 4 m/s entry, 9° less trunk turn and 14% less racket speed.
  [abstract] Giles & Reid 2021
- Not found: millisecond timing of the plant against the wind-up and contact.

### Recovery
- Tennis: one direction change every 2.7-3.1 s; a go-and-recover cycle is 4.2-4.5 m. [abstract]
  Giles 2024; [paper] Armstrong 2024
- Recover on a diagonal toward the middle; stop, split and set the feet at every opponent
  contact. [coach]

### When a foot really drags
- Hard courts grip: "most changes of direction in hard court tennis are achieved through step
  movements". Elite slides exist but are 0.41-0.72 m at 2.8-4.7 m/s. [paper] Hale, Lewis & Carré
  2021, https://doi.org/10.1007/s12283-021-00343-4
- The lunge is the real drag: "rear leg slides in to assist recovery", rear foot turned out.
  [coach] Badminton England
- Rule taken [ours]: a toe drag only (a) on the trail foot of a deep lunge, a few tens of cm,
  slow; (b) the dropped foot sliding back to the kitchen line; (c) a rare slide stop. Never in
  shuffles, crossovers, adjustment steps or the split step.

### How games step procedural feet
- Land the foot under where the body will be at the middle of the step's time on the ground:
  `landing = body_at_landing + stance_place`. [paper] Johansen 2009, §7.2,
  https://runevision.com/thesis/rune_skovbo_johansen_thesis.pdf. Same idea in robotics:
  `landing = hip + v * T_stance / 2 + k (v - v_wanted)`. [2nd] Raibert, in Kim et al. 2019
- A stop step lands at `v * sqrt(height / g)` ahead (about 0.3 m per m/s). [paper] Pratt & Goswami
- Step when a foot is too far from its home; never drag: when the body outruns the legs, real
  systems lengthen the stride, shorten the swing, lower the hips, then let the foot go into the
  air early. [2nd] Paragon / Unreal stride warping; [paper] Kovar et al. 2002
- Step period 0.2-1.0 s; step length = speed × period. Swing 0.30 s walking to 0.15 s fast run.
  [paper] Coros et al. 2010; Yin et al. 2007
- Running adds speed with longer strides, not quicker ones (+0.06-0.09 Hz per m/s). [paper] Patoz 2021
- Small real steps instead of slides for small corrections. [coach] NBA 2K21 foot planting notes
- Foot skate is measured as: share of contact frames with foot speed over 0.2-0.3 m/s; total
  slide distance. [paper] NVIDIA Kimodo metrics; Xie et al. 2024. `tools/foot_skate.py` does this.

## 3. The rules the game uses

1. **A planted foot never slides or floats.** Before it passes the leg's reach, the foot in the
   air is put down and this one steps.
2. **Every step is lifted** (3-4 cm side steps, more running). A toe drag only on the trail foot
   of the last reach for a ball: at most 25 cm, 1 m/s.
3. **Steps are paced by speed**: 2.6 steps a second plus 0.75 per m/s, up to 5; step length =
   2 × speed × step time, at most 0.9 m forward, 0.6 m backward. A step lands ahead of the body
   by its own travel time, so the body sits over its feet.
4. **The long wide stride happens once**: on a full-speed flick from planted feet (stick pushed
   over 80% from a standstill of 0.12 s or more), or as the last reach for a ball. The lead foot
   strides 0.18 s to about 0.7 m out while the trail foot stays planted and pushes; then quick
   steps.
5. **Side moves step lead / close**: lead foot out, trail foot in to hip width (0.26-0.32 m,
   never together), feet at most 0.85-1.05 m apart. Over 2.3 m/s sideways the running shuffle
   takes over, with both feet briefly in the air as in real fast side steps.
6. **Feet are drawn where they stand** in every move.
7. **Split step, drawn**: up at the opponent's contact, down 180 ms later, feet 10 cm off the
   floor (5.5 cm at the kitchen line), a 7 cm knee bend on landing, feet landing 0.88 m apart.
   That is larger than a real split (2.5-5 cm) on purpose: at real size it was about one card
   pixel and did not show; on the read the near foot pulls in under the body and the body falls
   toward the ball (gravity step). A player already moving dips 5 cm instead of hopping. The
   gameplay feet keep their own small split: timing them this way held them 150 ms longer and
   stretched contacts (bench `split1`).

## 4. Situation → foot sequence (target for the game)

Right-hander, ball to the right unless said. Each starts from a split step landing about 150 ms
after the opponent's contact; the first foot moves about 110-160 ms after landing. [ours, from §2]

| Situation | Foot sequence | Where the hit falls |
|---|---|---|
| Ball at me | Even split, no travel; at most the hitting-side foot half a step back at 45° | Block on planted feet; the foot slides back up after |
| 0.5 m to the side | Far foot lands first; outside foot one lunge step, 70% weight; inside foot is the anchor | Paddle set during the step; contact as the outside foot loads; push back off it |
| 1 m to the side | One shuffle (outside foot out, trail lifts and closes to hip width), then the outside-foot lunge | Wind-up during the shuffle; contact on the lunge plant |
| 2 m or more | Gravity step (near foot pulls in), crossover, 1-2 running steps, big outside-foot plant; trail toe may drag | Wind-up during the crossover; contact on or just after the plant |
| Short ball in front | 1-3 forward steps, small adjustment steps, lunge onto the paddle-side foot heel first | Contact at the lunge plant; rear leg slides in, then steps back |
| Forward diagonal | Far foot turns out, crossover or run 2-3 steps, outside-foot plant | Contact at the plant; a slower entry keeps the trunk turn |
| Lob over my head | Drop step, side-on shuffle 2-3 steps; deeper: crossover and run, curve behind the ball | Side-on overhead off the back foot; never a backpedal |
| Deep ball, back diagonal | Hitting-side foot drops back at 45°, 1-2 shuffles back | Contact with weight on the dropped foot; then it steps forward |
| Kitchen dink exchange | Small split at each opponent contact; micro steps; one outside-foot step per dink | Contact on the outside-foot plant; back to the middle before their next contact |
| Baseline to kitchen | Run while the ball flies; split (still drifting forward about 1 m/s) at each opponent contact | Volley or reset from the split; 2-3 splits to reach the line |
| Recover after a wide hit | Push off the outside leg, one crossover step, 1-2 shuffles on a diagonal | In the split by the opponent's contact |

## 5. How to check

- `tools/motion_bench.sh <name>` then `python3 tools/foot_skate.py <name> [base]`: slide, float,
  drags, steps a second, feet widest / narrowest per segment. The rally segments (ball in play)
  start at `live_stand`: flicks, pushes, side moves at 0.8-2.5 m/s, turns, diagonals, backward.
  `--steps <segment>` lists every step. `TOGGLES=feet_stay_planted=0` gives the old behaviour.
- Targets: slide and float 0-3% while moving; drags only on a lunge; 3-6 steps a second.
