# Science reel S1: "Same swing. One's out. One's in." (why topspin dives)

Status: v1 filmed 2026-11-30 with Sunny on the Club Court (`logs/trailer/science_topspin/`, not in git;
how it was made: `source/README.md` there). No game files changed. The filmed shot is Sunny's return
of serve, not a baseline drive: 40 mph, 15 degrees up, from 5.5 m; the engine measured topspin landing
64 cm in, no spin 30 cm out (94 cm). Those engine numbers replace the plan's sim numbers below.
Not done yet: the gameplay beat from the real game's physics (v1's real-speed beat is the demo copy).
First reel of a possible "physics of pickleball" series: real science, filmed in the game's engine.

## 1. Pin

| Item | Setting |
|---|---|
| Format | New: science explainer (closest template: T2 explainer). Labelled **physics demo**, not gameplay, so it sits outside the weekly gameplay feed rules, like a labelled trailer |
| Audience | Pickleball players (the "why does my drive go long" crowd) |
| Voice | Solo dev, first person, on-screen text carries every claim (sound off) |
| Length | 20-25 s |
| Stake | One swing, two balls, the only difference is spin: no spin lands 22 cm long, topspin lands 69 cm in. Computed from published pickleball measurements, and the engine has to reproduce it |

## 2. The numbers (all checked; what each one rests on)

The demo shot: 40 mph (17.9 m/s), 14 degrees up, contact 0.8 m high at the baseline, flat drive line.

| Claim | Value | Source |
|---|---|---|
| Drag of an outdoor (40-hole) ball | Cd = 0.33 | Lindsey, Tennis Warehouse University, 12 May 2025: 86 filmed flights, fitted ("effective" value) |
| Lift from spin | CL = 0.195 x S, S = r w / v | Steyn et al. 2025 (arXiv 2501.00163), cited by Lindsey |
| Ball | r = 0.037 m, 26 g | Radius from Lindsey; mass: outdoor ball, **check against USA Pickleball's equipment spec (22.1-26.5 g) before posting** |
| Air | 1.21 kg/m3 | Lindsey |
| Topspin | about 1,000 rpm | **Soft number.** No study measures a player's drive. Paddle rigs: 1,100-1,650 rpm; a vendor puts drives at 500-900; a podcast calls under 1,200 "low". Say "about 1,000 rpm" and never more precise |
| No spin, 14 deg | lands 13.63 m: **22 cm out** | Sim: `docs/marketing/science_topspin_sim.py` |
| 1,000 rpm, 14 deg | lands 12.72 m: **69 cm in** | Same sim |
| Difference | 91 cm (3 ft) shorter | Same sim |
| Spin's push at 40 mph | 1.35 m/s2 down, about 1/7 of gravity | Same model |

**The studies disagree.** Lindsey's fit gives topspin an effective lift of about 0.24 even at low spin.
With that value the same shot lands 10.0 m, 3.6 m shorter, not 0.9 m. The reel uses the
conservative model (Steyn) and says "at least"; the caption says the research is new and not settled.
Don't put a single "the truth" number on screen beyond what the conservative model gives.

**The game is on the strong side.** `scripts/ball.gd` uses `MAGNUS_COEFFICIENT * w x v`, the same shape
as Steyn's model (both are linear in w times v), but stronger: 0.0003 x 0.79 against 1.9e-5, about 12x per rpm.
Drives get 45 rad/s (430 rpm, `shot_physics.gd`), so a game drive dives about like a 5,400 rpm ball under the
conservative model, or about like Lindsey's measured effective lift. That is a gameplay call, not a bug claim:
**not changed, and not said on screen in this reel.** It could be its own devlog reel later, if the user wants it.

## 3. Hooks (score: curiosity / specificity / emotion, ship 7+)

| # | Hook (first 1.5 s) | Score |
|---|---|---|
| 1 | Two balls already in flight, side view. Text: **"Same swing. One's out. One's in."** OUT / IN stamps as they land | 3/2/2 = **7** |
| 2 | "Why your drive keeps going long" over the no-spin ball sailing out | 2/2/3 = 7 |
| 3 | "Topspin isn't magic. It's 1/7 of gravity." | 2/3/1 = 6 |
| 4 | "Scientists still can't agree on this ball" | 3/1/2 = 6 |
| 5 | "My game's topspin is 5x too strong" (devlog confession) | 3/3/2 = 8, **rejected**: only true under one of two studies |

**Pick: 1.** It shows the whole result in the first second with no explanation needed. Hook 2 becomes
the caption's first line, because "tag the friend whose drives go long" drives sends.

## 4. The cut (9:16, 30 fps master, slow parts from a 90 fps render)

| Time | Picture | Overlay text | Notes |
|---|---|---|---|
| 0.0-1.5 | Side camera, both balls mid-flight to landing. No-spin ball (ghost, flat blue-grey) lands past the baseline; the real yellow-green ball lands in | "Same swing. One's out. One's in." Then **OUT** / **IN** at the bounces | First frame is mid-flight, no intro |
| 1.5-3.0 | Hard cut back to contact: the player card's drive, one ball | "Same speed. Same angle. 40 mph." | Labelled corner tag all reel: "physics demo" |
| 3.0-8.0 | Topspin ball at 1/3 speed. Spin marker on the ball turning over; air arrow over the top | "Topspin ≈ 1,000 rpm" then "the top of the ball throws air up..." | Real slow motion from the 90 fps pass, no freeze |
| 8.0-13.0 | Same, a down arrow grows on the ball (Magnus force), both traces drawn | "...so the air pushes the ball down. ≈ 1/7 of gravity." | Arrow length to scale with the real force |
| 13.0-17.0 | Both traces complete, top-down mini map of the landing spots | "91 cm shorter. That's the line." | The 91 cm is the stake |
| 17.0-21.0 | Gameplay camera, HUD on, a real drive from a match dipping into the court | "I'm building this into Pixel Pickleball." | Real match footage (moment miner), real speed |
| 21.0-22.0 | Back to the side view as both balls launch | | Loops into frame 1 |

Beat sheet for the trending sound: contacts at 1.5 s and 17.5 s (gameplay), OUT/IN stamps at 1.0 / 1.3 s,
arrow reveal at 8.0 s, the "91 cm" hit at 13.0 s, loop point at 22.0 s.

## 5. What has to be built (scratch copy only; never the game's files)

1. `tools/film_copy.sh` scratch copy.
2. In the copy's `ball.gd`: `DRAG_COEFFICIENT 0.33`, `MAGNUS_COEFFICIENT 1.88e-5` (= 0.5 x 1.21 x pi r^2 x 0.195 x r),
   `AERO_EFFECT_SCALE 1.0`, `AIR_DENSITY 1.21`, `BALL_MASS 0.026`, `BALL_RADIUS 0.037`. Spin decay is
   unmeasured; over a 1-second flight it barely matters, so leave it.
3. A demo script (`science_demo.gd` in the copy): one player card in its drive pose (staged, and the reel
   says "physics demo"), the ball launched with a fixed velocity and spin. Pass A: 0 rpm, pass B: 1,000 rpm,
   positions recorded per frame. **Check:** the engine's landing spots match the sim within 5 cm, or stop.
4. Pass C renders both: the real ball from pass B, a ghost ball replaying pass A. Plain colours, no glow
   (house rule); the ghost is blue-grey so the real ball keeps the standard yellow-green.
5. Overlay layer: trajectory traces (thin unshaded line mesh), the force arrow (length to scale), a spin
   marker on the ball, OUT/IN stamps. Text in the full-resolution UI layer, inside the safe zone.
6. 90 fps movie-writer render at 1080x1920, side camera at net height, about 4 m off the sideline.
7. The gameplay beat: mine a real drive that dips in from a recorded match (`replay_scout.py` / the skill's miner).
8. Cut with `tools/reel_cut.py`; cover frame = both traces with OUT / IN.

## 6. Captions

- **TikTok:** Why your drive keeps going long. Same swing, same speed, only spin changes: topspin pulls the ball
  down about 3 ft sooner. Physics demo in my pickleball game's engine, real measured ball data (Lindsey 2025,
  Steyn et al. 2025). Follow to see it ship. #pickleball #physics #gamedev
- **Instagram:** Same swing. One's out, one's in. Topspin makes the air push the ball down, about 1/7 of gravity
  at 40 mph. Built with real pickleball measurements in the engine of the game I'm making. The research on
  pickleball lift is new and the studies disagree, so this uses the conservative one. Tag the friend whose drives go long.
- **Shorts titles:** (1) Why topspin drives land in (2) Same swing: one's out, one's in (3) The 3 feet topspin buys you
- **Facebook:** Ever wonder why topspin drives stay in? I simulated it with real pickleball measurements in the game I'm building. Same swing; spin alone moves the landing 3 feet.

## 7. Refinement passes (done on this plan)

- **Scroller:** the first frame must already show two balls; added "mid-flight, no intro" to 0.0 s.
- **Player:** "1,000 rpm" invites "my drive is 2,000"; kept "about", and the caption does not claim a typical rpm.
- **Skeptic:** the 5x confession hook is only true under one study; rejected. "At least" wording, sources in the caption.
- **Competitor:** physics-explainer accounts use real footage; the edge here is the same swing twice, which real footage can't give. Kept that as the hook.
- **Editor:** dropped a "topspin lets you swing 2 mph harder" beat: true under the model (39.5 to 41.8 mph) but too small to land.
- **Believer:** the demo is not gameplay, so it is labelled in the corner all reel, and the only gameplay beat is a real match drive with the HUD.

Disclosure: no AI-generated people or voices; the player is staged for the demo and labelled; the physics
values are from cited studies, and the one soft number (rpm) is said as "about".
