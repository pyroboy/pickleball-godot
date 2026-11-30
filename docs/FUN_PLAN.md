# Fun plan: make a rally fun to play

Written 2026-11-30 by a simulated panel of four reviewers over three rounds: controls and game
feel, difficulty and AI, readability and HUD, art direction. Each read the code, the phone logs
and the earlier plans, and did some web research. In round 2 each checked one cause against the
code and critiqued the other three; in round 3 they voted and wrote the first brick of the item
they own. Nothing was run: no bench, no game, no repo edits. The panel's notes stay in the
session scratchpad; this file is the result.

`docs/GAME_INTERFACE_PLAN_V2.md` is the screens, ranking and meta plan. This plan is about the
rally itself. It is small on purpose: one root problem, five fixes, a scoreboard.

## What the panel found

All numbers are from the five phone sessions of 2026-11-25 (37 points, about 16 minutes, builds
105-118, default Easy). That is old: the phone now runs build 247. **Step B0 redoes it first.**

1. **You lose, and often without a reason.** Your team won 32% of rallies (2 "YOUR POINT"
   stamps against 14 "THEIR POINT"). No session finished a match (side-out to 11).
2. **The biggest leak: short balls die at your feet.** 9 of 37 points (a quarter of all points,
   36% of your losses) were soft balls that bounced twice on your side with nobody swinging.
   The game gave 5 of them to you, they were within reach (run of 0 to 1.16 m), and you pressed
   HIT on all 5. The screen said "DROPPED IN" or "Too slow!" and nothing else.
3. **Root cause (code checked).** The footwork help needs `travel_time + strike <= time to the
   contact`, and `travel_time` always adds a split (0.1 s), a plant (0.32 s), a load (0.08 s) and
   an adjust term, then runs at the 1.55 m/s shuffle within 0.85 m of the kitchen line
   (`scripts/charged_footwork.gd:13-15`, `:390`, `:428`). A 0.35 m step at the line costs about
   1.03 s. A short dink gives 0.3 to 0.7 s after its bounce. So no plan is ever found, the
   queued swing is cancelled when the ball bounces twice (`human_contact_controller.gd:806`) and
   the player sees nothing. Any stick touch also turns the help off for the rest of the hold
   (`charged_footwork.gd:123-131`).
4. **The team claim makes it worse.** Whose ball it is gets worked out from the contact deadline,
   not from how long the human really needs to get there. So the game keeps giving you balls you
   can't reach, and your partner stays put. 3 of the 9 had no owner at all.
5. **Your dinks float.** The dink fit (`game.gd:1312`) only runs when the launch names a soft
   tactic. Yours never does (`shot_physics.solve_aimed_launch`), so `soft_fit` was true on 0 of
   153 of your contacts and on 179 of the AIs'. Your soft shots peak at 0.81 m, theirs at 0.49 m.
   The timing-based float (`DINK_MARGIN_*`) is already written; it just never reaches you.
6. **Timing is not what loses points.** 131 of 140 of your contacts graded GOOD or PERFECT.
   Don't tighten the windows yet.
7. **A hit has no punch.** Nothing vibrates on contact (the only vibration is the RELEASE cue,
   before the swing). One sound sample, scaled by speed. Dinks get almost no feedback.
8. **Ruled out:** the sun-cast ball shadow (it arrived in build 138, after these sessions) and
   stamina (low stamina never cost reach on these balls: the tired speed cap is far above the
   1.55 m/s shuffle). Stamina is still invisible: your bar is off by default (`settings.gd:76`).
9. **Where the effort went.** At the play camera a near player is about 60 texels tall and a far
   one about 30, with eyes 1-2 texels. Most lighting, cloth and pose fidelity can't be seen there
   (the build 119 motion smear was invisible on the phone). About 9 of 327 commits since
   2026-11-20 were hit or rally feel, against about 88 for poses and footwork.

## The fixes, in order

Each brick is reachable in the game, tested and committed before the next starts (the V2 rule).
Bricks that change gameplay go through `docs/BENCH_RULES.md` with a switch in
`scripts/debug/perf_toggles.gd`.

### B0. Fresh data from the current build (S, do first)
- Add the log notes the panel needed and didn't have:
  - `human_swing_end` with outcome (refused / cancelled / whiff / hit), reason, contact time at
    release, footwork state, plan distance and stick use. It is written at `game.gd:1261`,
    `human_contact_controller.gd:806` and the strike end (`:867`).
  - `match_settings` (difficulty, format, point transition) next to `_note_bench_settings`
    (`game.gd:709`).
- Play one 10-minute phone session on the current build, pull `Documents/perf.jsonl` and
  rallies, and fill in the "Today" column of the scoreboard below.

### B1. Every press on a short ball ends in a swing or a named reason (M, gameplay)
- **B1a, short-step footwork (human seat only).** Steps of 0.6 m or less become a lunge step: no
  split, plant 0.12 s, load 0.04 s, no adjust term. After the bounce, forward steps toward the
  net run at full speed instead of the shuffle. A fresh HIT press clears the stick suppression
  once the stick has been idle for 0.1 s. Switch `short_ball_footwork`.
  - Bench: `tools/human_seat_bench.sh`, one seed, Easy, switch on and off. The probe needs a
    "late tap" mode that presses at the first bounce of short balls (the phone pattern).
    `NEED=human_swing_end,probe_outcome,point_ending,team_claim`.
  - PASS: dead presses at 5% or less (13% on the phone); no uncovered points the human owned;
    human hits at least the off run's; stretched contacts and big misses no higher (no free
    gets); `tools/footwork_course.sh` all PASS; all-AI bench IDENTICAL; tick within budget.
- **B1b, an honest failure.** A press that can't make it plays a short lunge that falls short and
  stamps TOO LATE or TOO FAR.
- **B1c, a claim that knows the human's legs.** The team claim uses the human's real
  `travel_time` (`team_shot_coordinator.gd:154`), and short balls nobody owns go to the nearer
  partner. This changes all-AI play, so it gets its own bench.
- Phone question: "Did a ball die at your feet after you pressed HIT? If so, did you see why?"

### B2. See whether you can reach it before it bounces (S, visual only)
- **B2.1 (can ship before B1):** in `match_feel.gd` `_update_landing`, the landing ring stays
  up while the timing cue is showing. It turns grey with "NO TIME" when
  `release_timing_state()` has no plan (0.1 s debounce). A chevron marks short balls landing
  in the kitchen. One `landing_cue` note per state change.
- **B2.2 (after B1c):** the grey test reads B1's travel-time claim. Every lost point gets a
  cause ("Short ball, step in!", "Partner's ball", TOO FAR, TIRED). The release timer moves to
  the YOU ring under your feet (the pad ring stays as a backup). Your own stamina bar is on by
  default.
- Colours: lime is the ball only; cyan in, orange out, grey no time, team blue for you, red for
  opponents and faults. No glow; words carry the meaning. Move the DINK label off `7dff9a`
  (too close to the ball).
- Test: a new headless `tools/landing_cue_tests.gd` (a deep ball you can reach is cyan, a short
  ball out of reach is grey with NO TIME, an out ball is orange OUT); `tools/motion_bench.sh`
  IDENTICAL.
- Phone question: "On the last ball that died at your feet, did you know before it bounced that
  you couldn't get there?"

### B3. Feel every hit (S each, presentation only)
One tier table drives the vibration, the sound, the contact sprite and the hold, on the contact
frame. It builds on `HitFx.tier_for()`. The effects session is already building contact sprites
by tier (Effects 1c and 1d, committed 2026-11-30), so B3 adds to that work instead of
duplicating it.

| Tier | Vibration (your hits) | Sound over the base pop | Contact sprite | Card and paddle hold |
|---|---|---|---|---|
| Soft (dink, reset, drop, block, lob) | 8 ms, light | base | 2-3 frame puff | none |
| Normal | 12 ms | base | small star | none |
| Power | 18 ms | + low thump | medium star | 2 frames |
| PERFECT (lifts one tier) | double pulse | + sweet-spot pop | white star | +1 frame |
| Smash / Big | 20 ms, full | + crack and hall tail | burst, then shockwave | 3 frames |

- **B3.1 contact vibration:** a new `scripts/fx/contact_haptic.gd` on `ball.actor_hit_paddle`,
  and a setting `gameplay.contact_vibration`. Soften the RELEASE buzz so the two pulses don't
  blur. Touches none of the other sessions' uncommitted audio or card-rig files. Test:
  `tools/contact_haptic_tests.gd`, motion bench IDENTICAL. Phone question: "With the sound off,
  could you tell a dink from a drive from a PERFECT?"
- **B3.2 dink puff:** the effects session's brick 1c. Keep the soft-tier puff.
- **B3.3 sound ladder and PERFECT pop,** into `ball_audio_synth.gd` `on_paddle_hit`, once that
  session's audio rework lands.
- **B3.4 hit-stop as a visual hold:** on Big hits, the drawn card, paddle and ball hold for 2-3
  frames while physics runs on. Game time never freezes, so the volley window, the UI timers
  and the bench stay untouched (3 of 4 panelists).
- The PERFECT grade must be known on the contact tick, or the PERFECT pulse lands late.

### B4. A first match that is short and winnable (S)
- **B4.1 defaults:** new players start with rally scoring to 7 (`gameplay.match_format` 2) and
  Quick reset. Aim slow motion defaults to the Short window (0.3 s): the scripted human-seat
  bench `s2rs_2` gave it 180% of Casual's human hits. Existing saves keep their own values.
  Test: rule and fault tests, plus a new doubles rally-scoring check (every rally scores, the
  serve passes when the receiving side wins, the match ends at 7, win by 2).
- **B4.2 an honest ladder:** the result screen offers one step ("Try Medium?" after a win by 4
  or more; "Back to Easy?" after a big loss). For the first 3 matches your partner plays one
  level up, shown on the matchup card (`ai_skill_per_player`). No hidden in-match adjustment.
- **B4.3 Easy's banger quirk:** Easy tries risky speed-ups from low balls sooner and more often
  than Medium (`gameplay_tuning.gd:42-44`). Make Easy no more aggressive than Medium, behind a
  switch, one seed with `DIFF=0`.
- Phone question: "Did you finish a match? Did the score feel like it moved?"

### B5. Dinks that sit down, with a float you earn (S, gameplay)
- **B5.1:** the human soft shots name their tactic before `apply_contact_execution`
  (`game.gd:1467, 1544, 1623`), so the existing dink fit and its timing margins reach you.
  Switch `HUMAN_DINK_FIT`. The touch shot's early window becomes about 0.45 s instead of
  unlimited, so a perfect dink isn't free.
- PASS: `soft_fit` on 80% or more of your soft contacts; your soft-shot apex median 0.6 m or
  less; the AI speeds up or smashes 12-20% of your soft shots on Medium (18% today); mistimed
  taps peak at least 0.12 m higher than PERFECT ones.
- **B5.2, only if attacks fall below 12%:** raise `DINK_MARGIN_GOOD` from 0.14 to 0.17.
- Phone question: "When you timed a dink, did it stay low? When you rushed one, did they punish
  it?"

**Order:** B0 → B4.1 → B1a → B2.1 → B1b → B1c → B2.2 → B5 → B3 bricks. B3.1 and B2.1 touch
no gameplay files, so they can go in between whenever a gameplay brick is waiting on its bench
or the phone.

## Build status (2026-11-30)

| Brick | State | Proof |
|---|---|---|
| B0 log notes | done | `human_swing_end` on every press, `match_settings` on phone play. The phone session itself is still to play |
| B4.1 first-match defaults | done | rally to 7, Quick reset, Short aim for new players; benches keep the old setup |
| B1a short-step footwork | done, switch `short_ball_footwork` | human seat: hits 13 → 21, UNCOVERED 6 → 4; all-AI IDENTICAL |
| B2.1 landing ring | done | ring stays during timing, grey NO TIME, SHORT; plays the same back to back |
| B1b honest failure | stamps done | TOO FAR / TOO LATE / PARTNER'S, and a cause in the banner for a ball that died on your side. The lunge animation is not built |
| B1c claim | done, switch `claim_travel_time` | human seat: UNCOVERED 2 → 0, rallies 8.4 → 14.2 shots; all-AI IDENTICAL |
| B2.2 | ring timer and own stamina bar done | YOU ring closes at the release moment. Mine / Yours stays parked |
| B5.1 dink fit | done, switch `human_dink_fit` | soft apex median 0.43 → 0.25 m. AI attacks 0 of 9 replies, too few to tune B5.2 on |
| B3.1 contact vibration | done | `tools/contact_haptic_tests.gd`; all-AI IDENTICAL |
| B3.2-B3.4 | not built | the puff is the effects session's work; the sound ladder and card hold wait for the other sessions' uncommitted audio and card-rig edits |
| B4.2 ladder | suggestion done | result screen offers one level step. The "partner one level up" part is not built |
| B4.3 Easy patience | done, switch `easy_patience_mono` | inconclusive: the code was never reached in a 180 s bench |

Next: one phone session on a build with all of this (B0), then fill in the scoreboard.

## Scoreboard

Measured on the phone, default level, first 3 matches. B0 fills in today's values.

| Measure | 2026-11-25 | Target |
|---|---|---|
| Rallies won | 32% | 50-60% |
| First match won | never finished | 40-60% |
| Rally length | session medians 6-18 | median 6-12 shots, p90 under 30 |
| Lost points with no cause shown | 68% of endings had no reason | under 10% |
| Dead presses (no swing within 2 s) | 13% | 5% or less |
| First match length | never finished | 5-8 min |
| Gap between points | median 10.5 s | under 6 s |
| Matches per session | not measured | 2 or more |

## Parked

- **A drop dot under the ball:** a faint dot only while the ball is under about 0.6 m and coming
  down on your side, kept next to the sun shadow. It reverses the user's sun-shadow call of
  2026-11-25, so only as an A/B if the user wants one.
- **A point payoff** (bigger reactions, partner chest-bump, camera push-in): after B4, and only
  as a 1 s beat that replaces part of the walk between points, never on top of it.
- **Mine / Yours cue and partner calls:** after B1c, since the claim is wrong today.
- **Tighter timing windows:** after B1 and B5, on fresh data.
- **Spectator gallery in the Club Court:** cut (costs frame time, reverses a user call, doesn't
  fix the rally).
- **Lighting, cloth, dust and pose polish:** resume after B0, the B1 phone check and B3.1, and
  then only for work a player can see at the play camera. Poses that B1's lunge needs are fine
  now.

## Decisions

On 2026-11-30 the user said "build all", so the panel's recommendations were taken:
1. **Decided:** rally scoring to 7, Quick reset and the Short aim window are the defaults for
   new players.
2. **Decided:** B1 and B5 are a deliberate "Gameplay v2" step, including the quicker lunge step
   at the kitchen line and the AI partner taking short balls nobody owns. Each one gets a switch
   and a bench.
3. **Decided:** the hit-stop is a visual hold, not a game-time freeze.
4. **Decided:** this plan comes before the remaining V2 milestones.
5. **Open:** a drop-dot A/B against the sun shadow (parked).
6. **Open:** whether Easy's early speed-ups were a deliberate gift of free errors. B4.3 fixes it
   behind a switch.
