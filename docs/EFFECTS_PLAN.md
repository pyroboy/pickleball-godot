# Effects and hit light plan (Club Court)

Roadmap Phase 4 (effects and feel), built now, one pack at a time, each brick reachable in a
match, tested and committed before the next. User's calls (2026-11-30):

- **Indoor court only.** Everything is designed, tuned and checked on the Club Court
  (`scripts/environment/club_court_world.gd`: polished maple and acrylic floor, sun shafts with
  dust, LED panels, no audience). The effects code is shared, so the barangay court still shows
  it, but nothing is tuned or checked there and its own items (concrete dust, crowd) are out.
- **Light the scene, not the ball.** A hit sends a short flash of light from the contact point
  onto the paddle, the player cards and the floor. The ball stays plain neon yellow-green, with no
  halo, bloom or rim light (the no-glow rule from 2026-11-23 still holds).
- **Tiered by shot.** Soft play stays quiet so it reads; power and great timing go big.
- **First pack: hits and smashes.** Then footwork, then ball events.

A simulated 50-gamer panel reviewed the first draft (score 6.6/10). Its changes on flash
safety, presets, tiers, ball readability, old-phone cost and pixel crispness are folded in below.

## Rules every brick keeps

| Rule | Why |
|---|---|
| Visual only. Nothing under a player's `BodyPivot`; effects live under `Game` / `FXPool`. | Gameplay scans meshes there. |
| Own `RandomNumberGenerator` per effect. No new `CPUParticles3D`/`GPUParticles3D`. | Engine particles draw from the global RNG the seeded AI uses: a burst would change the bench. |
| Tick on game time in `_process`, read `get_global_transform_interpolated()`. Paused = frozen, slow motion = slow. | Physics is 30 Hz interpolated; paused means stopped. |
| Start on the contact frame. The light and sprite fire from `ball.actor_hit_paddle`; the tier upgrade (shot name) lands a frame later and only grows what is already playing. | A one-frame-late flash reads as lag. |
| **Flash limit:** at most 3 strong light flashes a second. Hits under 0.33 s apart get half light (Crisp) or none. Nothing flashes the whole screen. | Photosensitive players; net exchanges would strobe. |
| **No new camera shake.** The existing shake on fast hits (`game.gd`) is left as it is. | Motion-sensitive players. |
| **Ball stays readable.** Contact sprites draw behind the ball (offset back along the swing). The floor light is cut out in a small circle round the ball's shadow. Rings never look like the landing ring or the bounce ring. | The ball is the game. |
| Pooled, fixed caps, no allocation per hit. One `MultiMeshInstance3D` per effect kind. | Phone frame budget; 60 fps always. |
| Zero cost when idle: the light code in each shader exits early at strength 0. | Old iPhones pay per pixel. |
| Drawn in the pixel viewport (1/3 res). Spark ends snap to that pixel grid; nothing smaller than 2 render pixels. No post bloom. | Pixel look without shimmer; cheap fill. |
| Settings > Video: **Effects: Full / Calm / Off** preset above one checkbox per effect (all on in Full). Calm = no sparks, half light, sprites only on Big. | One choice for most players, fine control for the rest. |
| `PerfMonitor.record("fx_*", usec)` around each new update loop. | The phone is the judge. |

## Shot tiers

Read from `ShotNames.classify` in `match_feel.gd` `_handle_hit`, plus the PERFECT grade from
`rally_moments.gd` `_on_grade`.

| Tier | Shots | Hit light | Contact sprite | Sparks |
|---|---|---|---|---|
| Quiet | dink, reset, drop, block, soft lob, **serve** | none | tiny puff (2-3 frames) | none |
| Quiet+ | a PERFECT on a Quiet shot | faint white | white puff + small star | none |
| Crisp | drive, volley, return, speed-up | small, warm white, ~0.08 s | 4-frame pixel star | 4-6, sized to show at 1/3 res |
| Big | smash, Erne, PERFECT on a Crisp or Big shot | strong, ~0.14 s, smash orange / PERFECT white | 6-frame burst + floor shockwave | 12-20 "welding" sparks |

On PERFECT the new white light **replaces** the existing white card flash (`flash_white` in
`rally_moments.gd`), it does not add to it. On Big the burst, shockwave, sparks and shot label
start one or two frames apart, not all at once.

## Shared core (built in pack 1, reused later)

1. **Hit light** (`scripts/fx/hit_light.gd` + one include `shaders/hit_light.gdshaderinc`).
   Two global shader uniforms (`hit_light_pos` = xyz + radius, `hit_light_col` = rgb + strength),
   one light at a time (latest hit wins). Smooth fall-off `(1 - d²/r²)²`, no stepped bands, faces
   turned to the light get more (card normals where the card has them). Added to
   `pixel_card_body.gdshaderinc` and `club_floor.gdshader`, where it also shows
   in the floor's gloss as a short streak (like the LED rows already do). No real `OmniLight3D`
   (Compatibility renderer: per-object light limits, cost on mobile).
2. **FX sprite sheet** (`assets/fx/fx_sheet.png`): first drawn by a new `tools/make_fx_sheet.py` in
   the card palette, then hand-finished. Contact puff, pixel star (3 sizes), smash burst, rubber
   scuff, skid streak. Played as camera-facing flipbook quads from one pooled `MultiMesh`
   (`scripts/fx/fx_sprites.gd`).
3. **Sparks** (`scripts/fx/fx_sparks.gd`): pool of 64. Each is a short line stretched along its
   on-screen velocity, born white, cooling to yellow and orange (never ending in a dull red that
   disappears on the green run-off or the maple); gravity, air drag, one bounce off the court
   losing most of its speed, gone within 0.6 s. One `MultiMesh`, own RNG.

## Pack 1: hits and smashes (build order)

| Brick | Reachable as | Test (`tools/fx_tests.gd`, on the Club Court) |
|---|---|---|
| 1a Hit light core, Crisp/Big tiers on cards, floor and floor gloss (done 2026-11-30; the paddle keeps its shared standard materials, a few pixels at 1/3 res) | play a drive / smash | light decays to 0, paused holds, fires on the contact frame, flash limit, cut-out round the ball |
| 1b Spark pool + Big-tier sparks (done 2026-11-30, 0.02 ms worst frame on the Mac) | smash, PERFECT | sparks fall, bounce once, die; cap holds; **global RNG state unchanged after a burst** |
| 1c Sprite sheet + contact sprites by tier (behind the ball); retire `match_feel` flash quad; PERFECT light kept under the strong level when the card flash overlaps (done 2026-11-30; the sheet is the script draft, to hand-finish) | every hit | sheet loads, frame timing, pool cap, sprite never in front of the ball |
| 1d Smash floor shockwave (radial dashes in smash orange, not a ring) + Crisp sparks + Big stagger (done 2026-11-30) | smash, drive | opens and fades, paused holds |
| 1e Smash stirs the sun-shaft dust: global uniforms `dust_gust` (place, age) and `dust_gust_power` in `club_dust.gdshader` push nearby motes out and up, they glint more and settle within 5 s. No new particles (done 2026-11-30) | smash near a shaft | gust decays to 0, paused holds |
| 1f Effects preset (Full / Calm / Off) + one checkbox per effect + phone check (preset and switches done 2026-11-30; first-launch offer and phone check still open) | Settings > Video | 3-10 min phone match on the Club Court, `perf.jsonl` `fx_*` within budget; oldest iPhone at hand too |
| 1g Swap the old CPU-particle hit and bounce burst (`impact_burst.gd` via `hit_feedback.gd`) for own-RNG sprites (done 2026-11-30: bench fx1g, diverged once as expected, rules PASS) | every hit / bounce | one bench: AI rolls shift once (the visuals no longer draw from its RNG); report what moved. **Ask before starting** |

Until 1g the old burst stayed, so 1a-1f kept the bench `IDENTICAL`. Since 1g no hit or bounce effect draws from the global RNG.

## Pack 2: footwork on the Club Court (done 2026-11-30: `scripts/fx/footwork_fx.gd`)

Driven by real foot plants (`pose_foot_contacts.gd` / `footwork_motion_state.gd`), not by body
speed as `match_feel.gd` dust does now. Indoors on acrylic and maple there is no dust puff:
hard stops and lunges leave a dark rubber scuff and a short skid streak that fade within a few
seconds (capped, so the court never fills up). A slide through a sun shaft kicks a few motes
(the 1e gust, small). Split-step landing: a tiny scuff pair. Jump landings (overheads, Erne): a
small floor mark under each foot. Check with `tools/footwork_course.sh` (every motion fires its
effect) on the Club Court. Result: 40 of 40 scenarios PASS; marks land 0.3 m (median) from the
body; a 40 s doubles match drew 29 split pairs and 1 hard-stop scuff, 0.08 ms worst frame.

## Pack 3: ball events (done 2026-11-30, in `scripts/fx/hit_fx.gd`)

Bounce on acrylic as a small sprite tick, not dust; net-tape hit (net fabric shakes through a
`net_fabric` uniform); post hit sparks (Crisp size); out-ball skid mark on the run-off; serve
contact puff (Quiet). The net already rippled on every contact (`net_runtime.gd` impacts), so
the net only gained a white puff where a ball clips the tape.

## Ideas held back (ask first)

- Haptic tap by tier (none / light / medium), extending the existing vibration in
  `scripts/ui/hit_timing_feedback.gd`, with its own switch.
- Scoreboard and LED panels pulse when a rally is won.
- Replaying effects in photo-mode rallies.

## After the first phone look (build 248, 2026-11-30)

User: the hit effects were too fast to enjoy, and the skid marks useless. Now a drive's star
shows about 0.8 s and a smash burst about 1 s (fewer frames a second, last frame held, dithered
fade); lights hold near their peak for a quarter of their life and glow down over 0.25 / 0.35 /
0.6 s (Quiet+ / Crisp / Big); sparks live 0.8-1.4 s (Big) and fall a little floatier; the
shockwave runs about 0.9 s. Skid streaks (sprint stops and out balls) are gone; scuffs and bounce
ticks stay.

