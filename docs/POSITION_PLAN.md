# Position plan: advantage and disadvantage on the court

User idea (2026-11-23): a smash pushes the defender back, so the AI should see it coming and
give ground to block. That leaves the defender deep, which is a positional disadvantage: the
next short ball into the kitchen makes them run forward and hit up. Difficulty should be how
well the AI uses position (its own and yours), not how fast it runs. Movement speed should be
the same, natural, at every level.

## What the code does today

- **Speed is the difficulty knob**: AI top speed is 4.35 / 5.0 / 5.8 m/s on Easy / Medium /
  Hard (`ai_match_movement.gd` `SPEEDS`), acceleration 12 / 14 / 16, brakes 16 / 18 / 20,
  re-plan every 0.15 / 0.12 / 0.10 s. You move at 5.8 m/s. Easy is easy partly because it
  is physically slow.
- **Fixed recovery spots**: after its own shot, the AI walks back to the kitchen line + 0.75 m
  (4.4 m after a drive), whatever the opponent is about to do (`player_ai_brain.gd`).
- **Nobody braces for a smash**: a defender at the kitchen line stays there while an overhead
  is set up. It either reflex-blocks from 2.5 m or gets beaten.
- **Targets barely read position**: one feet target exists (an opponent caught between 3.0 and
  5.5 m, `FEET_ON`); otherwise lanes and depths come from the roll and the risk level, not
  from where the opponents stand or where they are moving.

## Mechanics

### 1. Same movement at every level
- All AI players run like you: top speed 5.8 m/s, the same acceleration and brakes. The
  low-stamina slowdown stays (it is earned, not a level setting).
- What changes by level is **reading**: reaction time (time to see the shot, about 0.33 /
  0.27 / 0.22 s), how early it re-plans, and the mechanics below.

### 2. Bracing for a smash (defender)
- When an opponent is set up under a high ball (contact predicted at least 0.6 m over the
  tape, the hitter within reach of it), the receiving pair **gives ground**: they step back
  to about 3.5 to 4 m from the net, split to cover both lanes, and lower into a block stance.
- **When they start** is the level: Hard reads it as soon as the high ball is struck, Medium
  half-way through its flight, Easy late or not at all (stays at the line and often gets beaten).
- Backing off buys time to block (more balls come back) but costs position: the blocker is
  deep when the rally goes on.

### 3. Recovering from a deep spot
- A deep AI (beyond 3.5 m, or still moving back) replies with a **reset**: a soft ball into the
  kitchen that buys time, then moves up behind it. It does not try to drive from there unless
  the ball sits up.
- Hard almost always resets and moves up. Easy sometimes drives from deep (risky, and it stays
  back).

### 4. Using the opponent's position (attacker)
Every AI shot first reads both opponents: depth from the net, which way they are moving, and
the gap between them. The shot it picks follows a table:

| Opponent read | Shot |
|---|---|
| Deep (beyond 3.5 m) or moving back | Short soft ball into the kitchen ("drop on them"): they must run forward and hit up, often popping it up |
| Running forward, in transition | At the feet (exists today as `FEET_ON`) |
| Both at the line, close together | Lob over the weaker side, or a sharp angle wide |
| Split wide | Through the middle gap |
| One up, one back | At the back player's feet, or the gap between them |
| Just smashed and still recovering | Behind them (the side they came from) |

How often the read wins over the default roll is the level: about 80% of shots on Hard, 50%
on Medium, 20% on Easy. The roll still adds variety, so it is never fully predictable.

### 5. Position as a fact the game knows
- Each player gets a position score: distance from their ideal spot (kitchen line in a dink
  rally, centre of their half), movement direction, and whether they are recovering. The pair
  gets an advantage value (who owns the kitchen line).
- Uses: the AI's choices (above), the float (a player who runs forward 2 m to dig out a short
  ball already counts as moving), and the bench report.
- The same rules apply to you: smash, and the AI backs off; then a drop short wins the point
  if you follow it in.

### 6. Readable for you
- The AI's shuffle back before a smash and its sprint forward after a drop should read as
  body language (the existing walk and stance poses). No new UI.
- Maybe later: a small arrow on the opponent who is out of position (training aid, off by default).

## How to check (all-AI bench, per level)
- Defender depth when a smash lands: Hard backs off early, Easy late.
- Smashes returned: Hard more than Easy.
- Share of AI shots chosen by position read: about 80 / 50 / 20%.
- After a team is pushed deep: how often it loses the point within the next 2 shots.
- Run-forward contacts (a player covering 1.5 m or more toward the net to reach the ball) and
  their pop-up rate.
- Movement: the same top speed for every level in the motion bench; the pose rules stay PASS.
- Rally lengths stay in the current targets, and Easy is still the easiest (see risk below).

## Risks
- **Easy gets harder** once it runs at 5.8 m/s. Its slower reading, late bracing and 20%
  position read have to make up for that. Check the order Easy < Medium < Hard on points won
  against a fixed opponent.
- **Hard gets too defensive** if it backs off for every high ball. Bracing only triggers on a
  real smash set-up.
- **Animation**: backing off quickly needs the back-pedal walk to look right (motion bench).

## Open questions
- Equal speed for Easy too, or keep Easy a little slower (say 5.3 m/s) as a beginner's aid?
- Should your partner AI also brace and recover by these rules (yes, the same rules is the plan)?
- The out-of-position arrow: wanted, or body language only?
- "Weak link at the kitchen" read here as "a short soft ball into the kitchen that the deep
  player must run up to". Is that what you meant?

## Status (2026-11-23, build 36 on the phone)

Built, all in `gameplay_tuning.gd`: `EQUAL_MOVEMENT` (every level runs at 5.8 m/s with Hard's
acceleration; reaction time stays 18 / 12 / 8 frames), smash bracing (`BRACE_*`: back off to
3.7 m when our ball will reach an opponent within 1.6 m of it, 0.6 m or more over the tape,
volleys legal; Easy reads half of them, late), deep recovery reset (`RESET_FROM_DEEP`), and
the position read (`POSITION_READ`, `ai_match_tactics.position_target`: short in front of a
deep player, at the feet of a runner, the back player's feet, the middle, a sharp angle;
targets offset 0.35-0.6 m to the open side so they are not body shots). Body language only,
no arrow.

All-AI, 6 x 300 s: median rally Easy 7 / Medium 14 / Hard 17 (order holds), p90 35 / 52 / 58;
position-read shots 8 / 16 / 32%; body hits 8 / 4 / 10%; nets/outs 22 / 52 / 52%; stamina p10
64 / 61 / 68, lowest 20-25. Easy rule faults 22% (noisy: 31% / 11% by half). Animation rules
PASS (snap-back 5.9%, limit 6%), tool tests pass.

## Status (2026-11-23, build 40 on the phone)

Drive read (`DRIVE_READ_*`) and fast-ball line reach (`FAST_LINE_*`) are built but off: the
always-drive bench showed the guard depth hurt the defense at 4.8 m (counters 35% -> 22%),
fast-line reach raised fast-ball body hits 0.5 -> 2.1 per 100 shots, and at 3.4 m the guard
step-back left short soft balls uncovered (Medium 0.45 -> 0.83 per 100). New: run them
(`RUN_*`, part of the stamina strategy): 20 / 35 / 50% of soft shots and drives go to the edge of
the more tired opponent's half farther from where they are heading, and 4 / 8 / 12% of soft
shots lob back over them when both are at the line. Smart vs plain on Medium: +11.7 / +11.4
points of share (12 seeds per side).

## Pair movement (2026-11-26)

Doubles partners move as a pair (user's call: all four mechanics, all three AI players, the
same amount at every level, about 1 to 1.2 m). Values are `PAIR_*` in `gameplay_tuning.gd`,
the maths is `scripts/pair_positioning.gd`.

- **Slide with the ball**: while the other team has the ball (after both bounces), both
  partners shift toward its side by 0.36 m per metre the ball is off the centre line, up to
  1.1 m. The near partner guards the line, the far one the middle (`player_ai_brain.gd`
  `_pair_slide`). It is a side shuffle, not a run, and never in step: each player rolls, per
  shot, a start delay (0.06 to 0.20 s), for the far partner a gap after the near one's start (0.01 to
  0.40 s, the user's range) and a pace (1.4 to 2.2 m/s). User, 2026-11-26: the first version (full speed, a
  fixed 0.18 s) was too fast and too synchronized. Run `pair_v2`: starts 167 to 400 ms apart.
- **Close the gap**: partners stay 1.7 to 3.0 m apart. The AI follows a partner who is pulled
  wide (you included), and while a partner hits wide the other slides toward the opening, at
  most 0.4 m past the centre line (`team_shot_coordinator.gd` `_cover_target`).
- **Up and back together**: a player not yet set at the line (beyond 3.6 m) stays within one
  step (1.0 m) of a partner who is still back. A player already at the line holds it.
- **Hold the kitchen line** (user, 2026-11-26): a player within 3.6 m of the net is never sent
  back to pair up: not while the partner returns the serve (the old cover rule sent the
  returner's partner to 5.9 m), not while the partner hits from deep, and not to wait for a
  partner who is still back. Only smash bracing gives ground. Run `pair_v4`: 0 back-offs.
- **Middle ball**: between the partners (0.5 m each side of half-way) the forehand player is
  favoured by 0.2 s in the claim; the other gives way to its lane. A ball on your side of the
  pair is still yours.
- **Drawn**: the side shuffle and the split step at the opponent's contact were already there;
  new is a small chest turn toward the ball (up to 14 deg) while the other team has it
  (`card_motion_layer.gd`, visual only).

Check: `PAIR_TEAM=0 NEED=pair_pos tools/bench_seeds.sh <name>` gives one pair the rules and
leaves the other on fixed spots; `python3 tools/pair_report.py <name>` prints slide, gap and
depth difference per team. First run (`pair_ab`): slide +0.38 against -0.02, gap 2.71 m against
2.94 m. Maths and the middle rule: `tools/pair_positioning_tests.gd`. Not yet judged: feel on
the phone, and whether the sliding pair wins more points (too few points per seed).
