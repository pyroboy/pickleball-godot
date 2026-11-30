# Pixel card lighting plan: flat art, high-detail normal maps, full light fall-off

Status (2026-11-28): brick 0 done (body base, garments per attire, body check: in the game art); lighting is a prototype outside
the game. Full report with real-game captures, the hidden 3D body and the prototype on the real
art: `docs/PIXEL_CARD_LIGHTING_PLAN.pdf` (v7). Side track to the V2 plan.

## What is in the game and what is not (2026-11-28)

In the game: the new body, garments, and the torso's cards (ribcage, shoulder girdles, waist, neck,
webs), still lit the old way (3 baked tones, outline, sun bands). Only in the report: the flat colour
atlas, the normal atlas and the fall-off light pass (bricks 1-3). The game also differs from the
report's card-art sheets by its sun bands, grade and tonemap, pixel post, real camera and poses,
team accents, and close captures being about 3 times nearer than the match camera.

## Goal (user's requirements)

- The card art carries **flat colour and shape only**.
- **A full, smooth fall-off of light over the whole character** (no steps), computed by the shader
  from the real sun.
- **Normal maps with more detail than the art, that follow the body and clothes properly.**
- **Correct anatomy first**, then garments fitted per attire type, then the lighting.
- No baked outline: light and shade separate the parts.

Gameplay is untouched (visual only): same cards, same rig, same joints.

## Where we are today

| Piece | Today | File |
|---|---|---|
| Tones | Baker lights each solid with a fixed light (`LIGHT`) and quantises to 3 tones per material | `tools/bake_pixel_cards.py` `render()` |
| Outline | Every silhouette texel is colour x 0.62 (`OUTLINE`) | `colourise()` |
| Runtime sun | Stepped bands 1-3 texels from the silhouette: rim, lit band, shade band; 4 extra atlas reads | `shaders/pixel_card_body.gdshaderinc` |
| Joints | Joint melt rules exist mainly to hide the baked outline at joints | same shader + `limb_tables()` in `scripts/graphics/pixel_card_rig.gd` |
| Atlases | 640 x 1760 RGBA per profile per team, near + far: 24 PNGs | `assets/pixel_cards/profiles/` |

The baker renders real 3D solids and has the surface normal of every sub-sample (`nc` in `render()`,
4 x 4 per texel). It throws it away after picking a tone.

## Brick 0: body base and garments (done 2026-11-28)

In `tools/bake_pixel_cards.py`:

- **ANATOMY block (hips):** real half-widths (waist 0.140 / 0.125, hip top 0.146 / 0.150, hips
  0.165 / 0.172 m, male / female, scaled softly by the profile's factors); the bottom ends at the
  crotch (split between the legs, seat at the back) instead of hanging 13 cm below the hip joints as
  one tube; thighs are their real width at the top and lean in from the hip joint so the legs meet.
  Limb art is the player's right side; the rig mirrors it. The skeleton's hip joints (0.12 m,
  gameplay) were not moved.
- **GARMENTS block (each kind of attire is its own shape on the body):**
  - tops: loose (tee, polo) hang from the chest, clear the waist and fall over the waistband, with
    sleeves off the arm; fitted (tank, racerback, muscle tank) a few millimetres off; tight
    (compression) the body itself (`TOP_FIT`, `SLEEVE_OFF`);
  - shorts: loose legs are tubes that widen to the hem, baggy (thigh_cover >= 0.6) longer and wider,
    bottom type `compression` tight (`SHORTS_OFF`);
  - skirts: one garment (`Implicit` solid, `skirt_shape`) from the top of the hips over both thighs,
    with folds in the shape so they reach the normals: pleated (sharp folds), a-line (six soft
    folds), ruffle (three flaring tiers); the legs wear tight under-shorts (`under`, default a
    darker tone of the skirt). The skirt hangs `SKIRT_DROP` x the profile's `length`.
- The baker's preview sheet now layers like the rig (bottom over both thighs).
- **Body check (every part measured from the shapes against a 1.70 m adult):** neck 7.5 -> 10.5 /
  10 cm (`neck_radius`, collars sized to it); ribcage about 3 cm wider (`chest_half_width`,
  `rib_half_width`); the shin swells into a calf and thins to the ankle and the forearm thins to the
  wrist (`shaped_limb`, `SHIN_SHAPE`, `FOREARM_SHAPE`); the elbow is the width of the arm. Left on
  purpose: `LIMB_THICK` (limbs 16-36% thicker than life), the round, larger head (due its own card),
  women's shoulder joints shared with the men (gameplay).

- **Torso split (user, 2026-11-28: "divided ribcage shape and collar bone / shoulder blade shape so
  that the shoulders connect better to the torso"):** the torso drawing is the ribcage alone
  (widest under the arms, narrowing to the neck, no shoulder stubs); each shoulder has its own
  drawing, atlas row `shoulder` (+ `_low`, `_top`; rows 44-46, appended so no row moved; atlas is
  640 x 1880, 47 rows): collar bone and the slope to the neck, shoulder cap, shoulder blade, the chest's
  edge in front of the armpit (`shoulder_part`). In `scripts/graphics/pixel_card_rig.gd` each is a
  hub card (`_add_girdle`, `_girdles`) on the rig's own node: the shoulder joint's place, the
  torso's turn; its outline goes behind (`HUB_PARTS`). Layer code 12 (both twins:
  `layer_depth()` in the rig and in `native/src/pickle_cards.cpp`, native rebuilt for Mac and
  iOS): just behind the chest seen square on and on the far side; the near shoulder in a 3/4
  view draws over the chest and under its own arm (user: "I don't see it at 3/4 angles"). It
  turns up to 24 degrees and rises up to 2.5 cm with a raised arm (`GIRDLE_TILT`, `GIRDLE_LIFT`). `PICKLEBALL_CARD_DEBUG=nogirdle` hides them. `tools/motion_bench.sh`: gameplay joints
  IDENTICAL with the girdles on and off. The shoulder web and the chest's shoulder trim stay (the
  trim has nothing left to cut).
- **Elbows and knees (user, 2026-11-28: "not connected or bones sticking out"):** a limb card ends
  flat at its joint, so a bend left an open wedge outside the joint (the old run filled one texel)
  and, past a right angle, one limb's square end corner stood out. Now both limbs of an elbow or a
  knee carry their end row past the joint as a half disc (`joint_cap` in
  `shaders/pixel_card_body.gdshaderinc`; radius = half the thinner limb's drawn width there, from
  `limb_tables()`; kept round on screen whatever the card's stretch; drawn `CAP_BEHIND` behind its
  own card), whatever the two materials. Side-on drawings only (end-on rows keep the old run). In
  the baker the two limbs of a joint are the same width at it after the shader's taper (`ELBOW_R`,
  `KNEE_R`) and the knee / elbow knobs are the limb's width. `PICKLEBALL_CARD_DEBUG=nocaps` = the
  old run. Motion bench IDENTICAL; live frames with motion blur checked for streaks.
- **Limbs on their joint lines (user, 2026-11-28: "an offset where the joints are", seen on the
  Home hero):** a limb's joint line is a texel boundary (anchor x 20.0), so a row an odd number of
  texels wide sat half a texel to one side: limbs stepped sideways where their width changed and at
  the next limb. `centre_rows()` in the baker makes every limb row an even width, the same on both
  sides of the line (two texels under `CENTRE_THIN`, else four up to five, else the nearest even);
  the thigh's lean now ends at `LEAN_OVER` of its length and it runs straight on its joint line
  below. Measured over all six profiles and 16 views: 0 limb drawings off-centre at the elbow,
  knee, wrist or ankle end (before: 14 of 96 side-on thighs at the knee, 182 of 384 end-on); the
  thigh's hip end keeps its lean on purpose.
- **Knees (user, 2026-11-28: "focus on the knees"):** three causes, measured on the Home hero.
  (1) The thigh's fixed taper (0.85) left it 0.6 texel narrower than the shin at the knee: an
  upper arm and a thigh now take their taper from the art (`limb_tables` in the rig: the next
  limb's width at its top over this one's at its far end, `TAPER_RANGE`), so both are the same
  width on screen at the joint. (2) The joint cap was 0.35 texel larger than the limbs
  (`CAP_EDGE`, now 0). (3) The thigh's drawn width stepped from six texels to four just above the
  knee: `centre_rows(flat_from)` keeps one width from where the garment ends (thigh_part
  `flat_from`) to the knee and the shader narrows it smoothly. `centre_rows` now also centres a
  leaning thigh's upper rows on the nearest texel boundary and drops single rows out of step.
- **Shoulders and girdle (user, 2026-11-28: "apply it to the shoulder and its girdle, upgrade the
  rig"):** measured on the Home hero. (1) The upper arm's drawing started flat at its joint: a
  square shoulder corner. The shader now cuts its top to a half disc as wide as the arm, its
  highest point still on the joint (`shoulder_round`, from `limb_tables`: half the arm's drawn
  width). (2) The girdle's cap is that same disc half a texel larger round the same centre
  (`shoulder_part`: `arm_top_radius`, `drawn_half_width`), so a rim of shoulder shows round the
  arm at every arm angle. (3) The chest's old shoulder trim still ran with nothing to cut and
  drew its closing line as a flat dark shelf across the top of the chest: off when the rig has
  girdles (`_update_joint_rules`). (4) Girdle drawings are tidied (`tidy_blob`: single-texel
  spurs go, notches fill). The arm's dark "shoulder line" row is gone with the round top. The
  shoulder web is kept (with and without it looked the same on the hero).
- **Home peek:** a tap on the court, off every button, hides the Home's controls and dark bands
  (`hero_home.gd` `set_peek`, `PeekCatcher`); the next tap or Back brings them back. Test:
  `tools/home_peek_test.gd` (8 checks).
- **The torso's cards now:** ribcage (chest card), two shoulder girdles, waist (the torso drawing
  below `WAIST_SPLIT`, stretched chest to hips), neck (skin strip), two shoulder webs. On the lit
  path the waist uses the same rows of the torso's normal atlas, the neck and webs their strip's
  normals, the girdles their own.

All six profiles rebaked; checked in the game with `tools/card_views.gd`. The skirt is still a rigid
card (no swing with the legs: that needs a skirt card in the rig). Brick 0 is done.

## The new data

- **Colour atlas** `<id>_<team>.png`: one flat colour per material, decals kept, no 3-tone shading, no outline.
- **Normal atlas** `<id>_n.png`, one per profile (not per team), at **2x the art grid** (4x possible):
  - RG = normal x, y in the card's own frame (right, up, out of the card), the art's camera elevation taken out;
  - B = crease darkness from the depth (cleared at limb ends); A free / cut;
  - built from the sub-sample normals, smoothed across shape seams with a depth-aware filter (never
    across a depth step), and carried a few points past the silhouette so the shader can filter it;
  - limb normals without end caps.
- Memory per player (640 x 1880): 1x 4.8 MB, 2x 19 MB (10 MB as two channels), 4x 77 MB.

## The shader (lit path)

1. One filtered read of the normal atlas; mirror x on the left-side cards.
2. The sun (`SunLight.to_sun()`) into the card's frame, from the quad's own derivatives.
3. Form: per-part share of the real roundness (head / chest 0.9, bottom / shoes 0.85, hands 0.8,
   limbs 0.7), drawn slightly stronger than life (x, y of the normal x 1.25).
4. Fall-off: one continuous curve; `k = clamp((N.L + wrap) / (1 + wrap))`, light = `mix(shade, lit, k^1.3)`;
   the authored colour sits at about three quarters light; shade leans to #3b3a5c, lit is slightly warm.
5. Sky fill in the shade (surfaces facing up stay lighter).
6. Crease channel; court bounce on surfaces facing down.
7. Whole-character fall-off: toward the feet, and across the body away from the sun (from the
   pixel's place in the body).
8. Optional thin sun-side rim. Never a glow.

Cost: 1 filtered normal read replaces the 4 band reads. Motion blur taps read colour only and use
the centre pixel's light.

## Joint mixing

| Today's rule | Lit path |
|---|---|
| 1. End border melt | Not needed: no border to melt |
| 2. Run past the joint | Stays; flat colour + the limb's last normal row |
| 3. Outline drawn behind (reach, bend rule, hub rule) | Not needed; the optional soft edge is found against the court only |
| 4. Sun bands read past the joint | Not needed: cap-less normals put no band across a joint |
| 5. Shoulder line trim + shoulder web | Stays (shape, not border) |
| Draw order, 4% overlap, taper | Stay |

- **J1.** No caps and no crease at limb ends: two limbs in line get the same light across the joint.
- **J2.** A bend shows as a change of light, not a line.
- **J3.** (only if a seam shows in the game) half-turn of the normals toward the other limb near a
  joint; needs the signed bend per card: touches both card-build twins, so it waits for evidence.

## Prototype findings (v3, Python, real baker shapes, standing pose)

- The full fall-off works on the whole body, all 16 views, six profiles.
- High-detail, shape-following normals remove the blotches of the per-texel version.
- Limbs read as soft tubes with a full gradient: close to the rounded look rejected on 2026-11-27.
  The per-part roundness share is the control; the user decides on real poses (brick 4).
- The match camera shows a near player at about 2 screen pixels per art texel: 2x normals are enough
  for play; 4x only pays in close-ups.
- No cast shadows between parts (arm on chest): not in this plan.
- Skin on skin is separated only by light: check real poses before the outline goes.

## Bricks (each reachable, tested, committed before the next)

0. Body base (above).
1. Normal atlas at 2x with the crease channel; debug view in the game; script check of coverage, edge
   carry, smooth seams, kept depth steps.
2. Flat colour atlas beside the current files.
3. Lit shader path behind a switch. Data test: sun from the left lights the left of every card in
   every view. `tools/card_views.gd` old vs lit. `tools/motion_bench.sh` IDENTICAL.
4. Tuning with the user: roundness per part, curve, tints, sky fill, whole-character fall-off, rim.
5. Borders and joints: lit path skips the outline rules; edge choice; J3 only if needed.
6. Coverage: hands, low / top / end-on rows, blur and soft passes, accent, first person.
7. Phone check (3-10 minute match, `perf.jsonl`), then the user decides whether to retire the old path.

No `tools/bench.sh`: nothing here changes gameplay.

## Decisions for the user

1. Normal map detail: 1x / 2x / 4x. Recommended: 2x as two channels.
2. Roundness of limbs. Recommended: 0.7, decided on real poses in brick 4.
3. Edge: none / soft outer edge / today's outline kept on limbs. Recommended: soft outer edge.
4. Next: the normal atlas (brick 1), or first a swinging skirt card in the rig. Recommended: the normal atlas.
