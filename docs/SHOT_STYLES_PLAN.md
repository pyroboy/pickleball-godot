# Shot styles: named shots over the contact poses

User's request (2026-11-26): editable poses for the widely used shot list (serves, baseline,
dinks, volleys, overheads, trick shots), the code for them to play in game, and a strategy for
when each one triggers. User's calls: a **mix** (a style layer for ordinary shots, new full
poses only where a shot needs a new contact point), styles change **the look and the ball**,
the game picks the variant **by situation plus a player trait**, and all four trick groups are
wanted.

## How it works

- The 21 contact poses (`data/postures` 00-20) still decide **where** the paddle meets the
  ball. They are picked by geometry, as before. Nothing about reach changed.
- A **style** decides **how** the swing looks and what spin the ball gets. Each style with a
  pose file (`data/postures/30+`) is a full, editable stroke with no reach zone, so the contact
  planner never picks it and its cost does not grow with the number of styles (18 zoned poses
  before and after).
- In game the style plays as the **difference from its parent pose**, on whatever contact pose
  the ball asked for (`scripts/shot_style.gd` `styled`): wind-up and finish get longer or
  shorter by the same ratio and turn the same way, the body fields of those two keys shift by
  the same amount, and the finish lasts longer or shorter. A backhand mirrors a style made on a
  forehand. The Contact key, the time to contact and the reach zone of a style file are not used.
- The style is picked once per stroke when the shot is known (`shot_style.gd` `pick`, called
  from `shot_motion_context.gd` `commit`). The pick never reads spin, so the spin a style asks
  for cannot change the pick.
- Your held wind-up keeps the contact pose's own key (the shot is only known at release); the
  style shows from the swing on. AI players show it from the wind-up.
- Switches in `gameplay_tuning.gd`: `SHOT_STYLES_ON`, `SHOT_STYLE_SPIN`.

## Trigger and ball effect: in the pose, editable (2026-11-26)

User's request: shot condition triggers and a "ball effect" (spin, trajectory, speed) that
applies when the animation is used, with an effect strength slider in the pose editor.

Every style pose carries these fields (`posture_definition.gd`, group "Shot Style"; in the pose
editors they are in the stroke's "Motion timing" group, labelled "Shot style · ..."):

- **Trigger** (`style_trigger` on / off): the style is a candidate when all of these fit, and
  the highest `style_priority` plays: shot kind (soft, hard, return, lob, lob under pressure,
  smash), volley or after the bounce, court zone, contact height from / to, incoming ball speed
  from / to, hold from / to, how wide the shot is aimed. `style_favoured_by` names a player
  trait that uses the style whenever kind, air and zone fit (ignoring the ranges) and gains 10
  priority.
- **Ball effect**: `style_spin` (keep / flat / topspin / slice), `style_spin_amount` (x the
  usual spin), `style_speed` (-1 softer .. +1 harder; 1 = a quarter of a full hold),
  `style_arc` (-1 flatter and quicker .. +1 higher and slower; not on tap shots).
- **`style_effect_strength`** (0 to 2): scales the whole ball effect. 0 = the ball flies as it
  would without the style, 1 = as set, 2 = double.

The launch is still solved to the planned target with these values (`shot_physics.style_effect`),
so a harder or higher shot lands where it was aimed. Still decided in code: no style on serves,
the half-volley timing rule, the jammed block, and the name-only two-handed shots and drive.
The "Triggers when" column below is the draft written into the files by
`tools/make_shot_styles.py` (`RULES`); the files are the truth once edited. Bench `style_v2`.

## When a parent pose changes

A style plays as its difference from its parent pose, so editing the PARENT (for example a
phone sync that changes pose 15) silently changes what every style made from it does. After a
parent changes: an unedited style is rebuilt from the new parent (delete its file, run
`python3 tools/make_shot_styles.py`); an edited style has to be checked by hand. Parents in
use: 00, 01, 04, 05, 10, 13, 15. Done once on 2026-11-26 for style 52 after pose 15 was synced.
A proper fix (each style file remembering the parent values it was made from) is not built.

## Editing a style

- Pose Studio lists them as "Style: ..." strokes (ids 30-64). Edit the **Wind-up** and
  **Finish** keys and the finish timing. The phone can save them (id limit raised to 89).
- Command line: `python3 tools/pose_set.py s43 windup.crouch_amount=0.2 contact.ft_paddle_offset.y=0.1`.
- `python3 tools/make_shot_styles.py` wrote the first drafts and keeps existing files
  (`--force` rewrites them from the draft table and loses edits).
- The drafts are numbers, not looked-at poses: wind-up and finish length as a share of the
  parent, a lift or drop of the finish, a slower or quicker finish, a little crouch.

## The list, and where each shot stands

Built = has an editable style pose and triggers in game. Name = triggers and shows its name,
plays the contact pose's own keys. Exists = already in the game before this work.

| Shot | Status | Pose | Spin | Triggers when |
|---|---|---|---|---|
| Deep return | Built | s30 | topspin | Return of serve, hard |
| Chip return | Built | s31 | slice | Return of serve met at waist or higher, or soft, or by a slicer |
| Drive | Name | contact pose | topspin | Hold from the back, or the AI's drive |
| Twoey drive | Name | two-handed poses | topspin | Drive from a two-handed backhand pose |
| Third-shot drop / drop | Built | s34 | as planned | Soft shot from behind 5.2 m (third shots keep "3RD SHOT DROP") |
| Drip | Built | s35 | topspin | Medium hold (45-75%) from mid-court |
| Passing shot | Built | s36 | topspin | Hard and aimed 2 m or more from the centre line |
| Half volley | Built | s37 | flat | Ball met under 0.5 m within 0.22 s of its bounce (existing rule) |
| Topspin lob | Built | s38 | topspin | A lob from a comfortable ball |
| Defensive lob | Built | s39 | flat | A lob when the ball is behind you, fast, or met at 0.45 m or lower |
| Push dink | Built | s40 | slice | Dink, default |
| Lift dink | Built | s41 | flat | Dink met at 0.3 m or lower |
| Roll dink | Built | s42 | topspin | Dink met at 0.45 m or higher by a roller (or 0.6 m by an all-rounder) |
| Slice dink | Built | s43 | slice | Dink met at 0.45 m or higher by a slicer |
| Dink volley | Built | s44 | flat | Dink taken in the air at the kitchen, 0.95 m or lower |
| Twoey dink | Name | two-handed poses | topspin | Dink from a two-handed backhand pose |
| Dead dink | Not built | | | A mistake, not a choice: would be a label on a poor dink |
| Punch volley | Built | s50 | flat | Volley with a short hold |
| Block | Built | s51 | flat | Fast ball (8 m/s or more), no swing |
| Reset | Built | s52 | slice | Soft shot from mid-court, or a soft volley off a fast ball |
| Drop volley | Built | s53 | slice | Soft volley met at 0.8 m or higher |
| Roll volley | Built | s54 | topspin | Low volley (0.95 m or lower) by a roller or with a long hold |
| Swinging volley | Built | s55 | topspin | Volley met at 1.1 m or higher, away from the kitchen, long hold |
| Speed-up | Built | s56 | topspin | Attack from the kitchen |
| Flick | Built | s57 | topspin | Speed-up at net height by a roller or all-rounder |
| Counter | Built | s58 | flat | Fast ball, with a swing |
| Overhead smash | Name | overhead poses | as planned | Overhead put-away |
| Slice overhead | Built | s64 | slice | Overhead by a slicer, or aimed 1.9 m or more wide |
| Jump smash | Exists | base poses 15-17 | | Jump under a high ball (no separate name yet) |
| Erne | Exists | code-driven | | `match_erne_action.gd` |
| Serves: power, topspin, lob, slice, screwball, banana, drop | Exist | code-built, tuned in `data/serve_tuning.json` | | The 7 serve styles (`serve_style.gd`): FLAT, TOPSPIN, HIGH_SOFT, SLICE, SCREWBALL, BANANA, DROP_DRIVE |
| Backhand serve | Not built | | | Needs an eighth serve style |
| Chainsaw | Not built | | | Banned |
| Backhand overhead, scorpion, chicken wing, around the post, poach finish | Built | see "Added 2026-11-26" below | | |
| Bert | Not built | new movement | | An Erne launched across the partner's side |
| Tweener | Not built | new contact pose | | Ball behind a retreating player, between the legs |
| Behind-the-back | Not built | new contact pose | | Ball behind the hip |

Placement names (body serve, T serve, cross-court dink) and plays (shake and bake, Nasty
Nelson) are targets and tactics, not swings: no pose.

## Player traits (2026-11-26)

`scripts/player_traits.gd`. A player holds a set of traits; a style names the trait that
favours it (`style_favoured_by`). A favoured style gets +10 priority whenever its conditions
fit, and a style marked "only the favoured trait" is never played by anyone else.

| Trait | Leans to |
|---|---|
| Roller | roll dink, roll volley, flick, drip |
| Slicer | slice dink, chip return, slice overhead (slicers only) |
| Plain | push dink |
| Banger | deep return, passing shot, swinging volley |
| Trickster | scorpion, around the post |
| Poacher | poach finish, Bert |
| Lobber | topspin lob |

- AI: from the playing style (All-Rounder none, Power Attacker = banger + roller, Patient
  Dinker = slicer, Counterpuncher = plain, Lob Tactician = lobber + slicer) plus a seat
  signature: the first opponent is a trickster, your partner a poacher.
- You: Settings > Gameplay > "Your shot trait" (`gameplay.player_trait`, default all-round).
- Traits never change reach, speed or accuracy: only which variant plays.

## Added 2026-11-26: body balls, poach, around the post, backhand overhead

| Shot | How | Triggers when |
|---|---|---|
| Poach finish | style s66 | Hard volley at 0.9 m or higher met on the partner's side of the pair |
| Chicken wing | style s67 | Fast ball (6 m/s+) in the air at the body, 1.15-1.45 m high. Weak block (speed -0.4) |
| Scorpion | style s68 | The same at 1.45 m or higher. Squat in Wind-up and Finish; "also at contact" is off (it raised snap-backs, bench `style_v3b`) |
| Around the post | style s69 | Any shot met more than 3.43 m from the centre line (outside the post). Hit flat (arc -1); the solver already lets a ball pass beside the post. Not seen in a bench yet |
| Backhand overhead | **new contact pose 70** | A new reach zone above the non-paddle shoulder (x -0.5 to -0.04, 1.78-2.5 m). A copy of High Overhead moved across: its arm and body keys are still the forehand's and need shaping |

New trigger fields for these: `style_side` (paddle side / backhand side / at the body), shot
kinds "Poach" and "Body ball", court zone "Outside the net post", and `style_contact_body`.

**Tweener and behind-the-back: first attempt, switched off** (`BEHIND_CONTACT_ON` in
`gameplay_tuning.gd`). Poses 71 and 72 have a `zone_behind` field: the ball may be met up to
that far behind the body. `incoming_contact_planner.gd` `point_fits` allows it only for those
poses and only for AI players with the Trickster trait (`may_contact_behind`); your own player
cannot use it yet, because the hold and aim tracking stop when the ball is behind you. With
the switch on, one 300 s seed had behind-the-back once and tweener never, and the match ended
worse (momentum faults 4 against 1, body hits 2 against 0, rally 15.9 s against 20.4 s). With
it off the game is shot-for-shot what it was before (benches `behind_v1`, `behind_off`). Both
poses still face the net and use their parents' arm keys: they need shaping before a look.

**Bert** (`match_erne_action.gd`, `bert_plan.gd`, `BERT_*` tunables): AI poachers only. Not
seen in 300 s of play, and neither was an Erne; only `tools/bert_tests.gd` covers it.

**Backhand serve** (serve style 7, `serve_backhand.gd`): played for 90 s as every serve
(`tools/backhand_serve_play_smoke.gd`): serves went in and were returned, 0 script errors.
How the motion looks is unchecked.

## Phone Pose Studio (2026-11-26)

- Pose list grouped: Contact poses, then Styles by family (baseline, dinks, volleys,
  overheads, net and trick shots).
- A **Shot** tab for style poses (`scripts/studio/phone_shot_panel.gd`): a sentence saying when
  the style plays and what it does to the ball, the ball effect controls (strength slider
  first), the trigger controls, and a **situation tester** ("Who plays it": set a shot kind,
  height, speed, hold, zone and player trait; it names the style that plays, the runners-up
  with their priorities, and whether the open pose plays, loses or does not fit).
- Not built: the parent pose as a ghost, previewing a style on another contact pose, and a
  "Try it" button. Tests: `tools/phone_shot_panel_tests.gd`, `tools/phone_studio_shot_smoke.gd`.

## Tested in play and fixed (2026-11-26, benches shots_v1 to shots_v4, 3 seeds x 300 s each)

Tools: `python3 tools/shot_report.py <bench>` (per shot: count, speed, net clearance, apex,
landing depth, net / out endings) and `python3 tools/pose_timeline.py <bench_sN> --swings
--by-shot` (snap-backs, wobbly wind-ups and far contacts per shot). Baseline: the same seeds
with `SHOT_STYLES_ON` off.

| Found | Fix | After |
|---|---|---|
| Scorpion hit at 2.06 m: overhead balls counted as body balls | Body ball capped at 1.9 m and never a smash | No scorpion above head height |
| A style could shrink a small wind-up to centimetres, blow one up to 3 m, or turn it any way | Limits when a style is carried to another pose: at least 0.2 m, at most 1.1 m, at most 40 deg; exact on its own parent | Topspin lob wobble 6 of 13 -> 3 of 12 |
| Half-volley style: 4 snap-backs of 35, flew faster and higher than without it | Its trigger is off (the old half-volley plays) | 0 of 27 |
| Block style put 4 of 45 in the net (0 of 30 without) | Softening -0.5 -> -0.2, spin as planned | 3 of 40 |
| Deep / chip return flew as lobs (apex 2.7-3.0 m) | Arc +0.3 / +0.2 -> -0.3 / -0.2; arc scale 0.2 -> 0.5 | Deep return apex 1.84 m |
| Chicken wing left at 12.5 m/s | Half a hold softer | 9.3 m/s |
| Roll dink into the net 7.6% (plain dinks 1.7%) | Its topspin removed: look only | Not re-benched |
| Backhand overhead: 7 of 10 contacts stretched | Reach zone narrowed (x -0.5 -> -0.3, top 2.5 -> 2.3 m) | Still 6 of 9 |

Open: reset wind-ups wobble more with the style (28%) than without (18%), cause not found
(not wind-up length); backhand overhead reach; a late pose switch 1-2 times per 900 s, also
there with the styles off. Never seen in 900 s of play, so only unit-tested: passing shot,
drip, lift dink, flick, roll volley, drop shot, poach finish, around the post, Bert.

## Checks

- `tools/shot_style_tests.gd`: every style loads with no zone, one check per trigger, the pick
  ignores spin, a styled pose keeps its contact point and time to contact, the style on its own
  parent plays exactly as edited, and no style puts a wind-up in front of the ball on any pose.
- Bench `style_v1` (1 seed, 120 s, Easy): 0 errors, all animation rules PASS, 86 named shots:
  roll dink 16, slice dink 16, push dink 5, chip return 3, slice overhead 2, punch 2 and
  others. Not answered: whether style spin changes faults (2 points in the seed), and how any
  of it looks (no pose was looked at).

## Next

1. Look at the drafts in Pose Studio and correct them (they are numbers only).
2. New contact poses, each a gameplay change with its own bench: backhand overhead, chicken
   wing and scorpion first (they sit inside today's hands battles), then tweener and
   behind-the-back (contact behind the body: the reach rules forbid it today), then ATP and
   Bert (movement outside the court and a ball path beside the net).
3. Poach finish and a jump smash name: style-only, small.
4. Backhand serve as an eighth serve style.
5. A swipe on release for spin, if the situation pick feels out of your hands.
