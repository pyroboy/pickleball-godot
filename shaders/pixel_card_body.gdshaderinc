// Body of the pixel card shader, shared by its solid pass (pixel_card.gdshader) and its soft
// motion-blur pass (pixel_card_soft.gdshader, which defines SOFT_PASS before including this).

#include "res://shaders/hit_light.gdshaderinc"   // hit light from paddle contacts (fx/hit_light.gd)

uniform sampler2D atlas : source_color, filter_nearest;
uniform sampler2D atlas_other : source_color, filter_nearest;
uniform vec2 atlas_px = vec2(640.0, 440.0);
uniform float gain = 1.0;
uniform float accent_mix = 0.0;
uniform vec3 accent_color : source_color = vec3(1.0);
uniform float team_ref_lum = 0.2;
uniform float flash = 0.0;   // 1 = card drawn white (hit flash, rally_moments.gd)
uniform float shading = 0.0;   // 1 = stepped golden-hour sun bands + rim
uniform vec3 to_sun = vec3(-0.809, 0.469, -0.354);   // world, unit (SunLight.to_sun())
// Atlas-space colours (before `gain`; screen ~ (218, 200, 160) warm light, cool violet shade).
uniform vec3 rim_color : source_color = vec3(0.51, 0.38, 0.27);
// Shade band: toward the one shadow colour (SunLight.SHADOW_COLOR #3b3a5c), hue only (its
// brightest channel kept), by shade_mix, then a little darker.
uniform vec3 shadow_color : source_color = vec3(0.231, 0.227, 0.361);
uniform float shade_mix = 0.32;
uniform float shade_dark = 0.94;
uniform float lit_boost = 1.14;
uniform float rim_mix = 0.7;
// Cards built once per physics tick (pixel_card_rig.gd, PerfToggles.card_tick_build): VERTEX is
// this tick's corner, CUSTOM0 the same corner one tick ago, tick_blend the share of the tick
// that has passed (the engine's physics interpolation fraction). 1 = VERTEX as it is.
uniform float tick_blend = 1.0;
uniform float ground_y = 0.075;                    // court surface (Ball.FLOOR_Y)
uniform vec3 shoe_rows = vec3(8.0, 15.0, 19.0);    // atlas rows of the shoe drawings (mid, low and top view)
uniform float shoe_sink = 0.15;                    // m of a front-view shoe drawing that would be under the court
uniform float floor_lift = 1.0;                    // 0 = shoe cards stay where they stand (the old look)
// Motion blur (pixel_card_rig.gd, Settings video.motion_smear; 0 = off). The two corners above
// give each part's real motion this tick for free. For a part that moved, every card pixel
// averages BLUR_TAPS reads of the art along the way that part came during the shutter time
// (BLUR_SHUTTER of a tick, times `smear`): what a camera's exposure does. Pixels the part
// covered for the whole exposure stay solid and are drawn here; pixels it covered for part
// of it (both edges of a moving limb) are drawn by the soft pass with that share as their
// opacity (pixel_card_soft.gdshader, same code, alpha blended). Slow parts take the plain
// path below and cost nothing extra.
uniform float smear = 0.0;                        // blur strength: 1 = the shutter below
uniform vec2 cell_uv = vec2(0.0625, 0.0909);      // one atlas cell in UV: a read never leaves the part's own cell
const float BLUR_SHUTTER = 0.5;                   // exposure as a share of a tick (0.5 = 1/60 s)
const float BLUR_EASE = 3.0;                      // texels of blur over which it comes in
const float BLUR_FROM = 0.75;                      // texels of blur before the blur path is taken
const float BLUR_MAX = 14.0;                      // longest blur, texels
const int BLUR_TAPS = 8;
const float DEPTH_STRETCH = 0.7;                  // share of the missing on-screen motion given back to motion in depth
const float DEPTH_STRETCH_MAX = 2.5;              // at most this much longer
const float SUN_BAND = 2.0;
// Joint melt (user, 2026-11-27: "the borders upper and bottom of the limb cards melted so they
// render properly"). Limbs stay flat cards with a taper toward their far joint; no joint cards.
// Every limb drawing has a darker outline all round, so two limbs met with a dark band across the
// joint and each with its own sun band. At each end of a limb drawing:
//   1. End border: the outline texels that close the drawing's end take the colour of the texel
//      inside them. The limb keeps its drawn shape; the line across the joint is gone.
//   2. Run (only where both drawings of the joint are one material, skin to skin): the first
//      full row inside the outline is carried on, flat, a little past the joint: the in-between
//      piece that fills the outer corner of a bend with the limb's own pixels.
//   3. Outline behind: within JOINT_REACH of the joint the side outline texels are drawn
//      JOINT_BEHIND metres further from the camera than the card. Another card's fill covers them
//      (the arm melts into the chest, the thigh into the shin); against the court they still
//      show: the outline follows the whole body's silhouette, not each card's.
//   4. Sun bands look along the limb as if it carried on past the joint: no lit or shaded band
//      and no rim across it.
// Bend rule (user: "blends better at 90 or less"): in a bend the two limbs lie over each other
// for longer, so at the elbow and the knee the reach of 3 grows by joint_fold texels (the
// overlap of a bend as seen: half the limb's width x tan(half the bend), from the rig).
// Hub rule: the chest, waist and shorts are what the limbs hang from, so their whole outline is
// drawn behind in the same way: a border of theirs never crosses the shoulder or the hip of a
// limb that comes out from under them, and still closes the body against the court.
// Shoulder line (user: "the shoulder blades make the characters look like hunchbacks"): the chest
// drawing carries a stub of each shoulder that stands up beside the neck, and the arm drawing a
// rounded top two texels above its joint; together they put the shoulders at chin height. The
// chest's stubs are not drawn above the shoulder joint's own row (torso_shoulders, from the rig)
// and the arm starts at its joint (its run is 0), so the shoulder line is the joint's height.
// What joins the arm to the chest is the rig's shoulder web (pixel_card_rig.gd WEB_*): a strip of
// the arm's own drawing behind both. (Widening the chest drawing itself was tried first: it put
// the chest's colour in the armpit of a raised arm.)
// limb_rows[row] = (joint, far joint) as shares of the cell height, the width at the far joint
// (0 = not a limb row), the part (1 upper arm, 2 forearm, 3 thigh, 4 shin, 5 hub, 6 the chest
// at the match camera's height: a hub with the shoulder line). limb_blend[row] = the art rows carried on at the own / far joint (row
// centres, shares of the cell height) and each end's run past its joint in near-grid texels
// (-75 = no run, steps 1, 3, 4 only; -100 = that end untouched). Both from pixel_card_rig.gd
// limb_tables(), per atlas set (measured from the drawings when the atlas loads).
uniform vec4 limb_rows[48];
uniform vec4 limb_blend[48];
uniform float near_cell_tx = 40.0;   // texels down a cell of the near grid (the runs and the reach are in these)
uniform float joint_blend = 1.0;     // 0 = limbs as drawn (the look before the melt), for comparison
// Joint caps (user, 2026-11-28: elbows and knees "not connected or bones sticking out"). A limb
// card ends flat at its joint, so in a bend the outside of the joint was an open wedge (the old
// run filled one texel of it) and, past a right angle, the square corner of one limb's end stood
// out beyond the other limb. At an elbow or a knee each of the two limbs now carries its end row
// on past the joint as a half disc as wide as the limb is there (limb_blend z / w = its radius in
// near texels, measured from the drawing; round on the screen, whatever the card's stretch), and
// nothing else of it is drawn past the joint. The half disc is drawn CAP_BEHIND further away
// than its card: a bend shows it exactly where the wedge was, in the limb's own colour, whatever
// the two materials are. 0 = the old one-texel flat run.
uniform float joint_cap = 1.0;
// Round shoulder (user, 2026-11-28: "apply it to the shoulder and its girdle"). The upper arm's
// drawing starts flat at its joint, so the shoulder was a square corner, most of all with the
// arm held out. Its top is now cut to a half disc as wide as the arm (shoulder_round = that
// radius, near texels; 0 = the flat top), its highest point still on the joint: the shoulder is
// no higher than before. The girdle card behind it is drawn half a texel larger round the same
// centre (tools/bake_pixel_cards.py shoulder_part), so a rim of shoulder shows round the arm.
uniform float shoulder_round = 0.0;
// Card colours (PICKLEBALL_CARD_DEBUG=parts, PixelCardRig.debug_parts): every card is drawn in one
// flat colour of its own, its outline darker, so the draw order of the cards can be read (which
// card covers which: the pelvis over the thighs, the girdle under the arm ...). Nothing else
// changes: the same texels are drawn at the same depth. row_part[row] = which part an atlas row
// draws (1 head, 2 torso, 3 bottom, 4 upper arm, 5 forearm, 6 hand, 7 thigh, 8 shin, 9 shoe,
// 10 shoulder girdle), from the rig. The torso's rows below the waist line are the waist card's
// (yellow); the player's left side (mirrored cards) is drawn darker than the right.
uniform float debug_parts = 0.0;
uniform float row_part[48];
// Debug: the cards of one part are not drawn (hide_part = its row_part number; 3 = the bottom
// card, PICKLEBALL_CARD_DEBUG=nobottom: the skin cards under a brief, to check how they join).
uniform float hide_part = 0.0;
uniform float calf_shape = 1.0;      // 0 = the shin as a straight taper (PICKLEBALL_CARD_DEBUG=nocalf)
const float SHIN_KNEE = 0.82;        // the shin's width at the knee, as a share of its calf (pixel_card_rig.gd SHIN_KNEE)
const float CALF_AT = 0.32;          // how far down the shin the calf is widest
uniform vec4 joint_fold = vec4(0.0); // texels added to the reach in a bend: elbow (right, left), knee (right, left)
const float JOINT_REACH = 1.5;       // near texels on the limb's side of a joint where its outline goes behind
const float SHOULDER_REACH = 3.0;    // ... at the shoulder: over the chest's own shoulder and the pecs
const float HIP_REACH = 2.5;         // ... at the hip
uniform vec4 torso_shoulders = vec4(-100.0);   // the two shoulder joints in the chest drawing: (column, row) each, near texels
const float CHEST_CORE = 3.5;        // near texels each side of the chest drawing's middle that are never trimmed (neck, collar, straps)
const float SIDE_ON = 3.0;           // a shoulder seen this close to the drawing's middle (the body side-on) trims nothing: texels x texels
const float OPEN_EDGE = 0.62;        // the outline's darkness on a trimmed edge (tools/bake_pixel_cards.py OUTLINE)
const float CAP_BEHIND = 0.012;      // metres a joint cap is drawn behind its own card
const float CAP_EDGE = 0.0;          // near texels added to a joint cap's radius (0.35 at first: the knee stood out a third of a texel past both limbs)
// Fill texels (the baker's FILL: art written with an alpha between 0.5 and FILL_ALPHA; the bare
// pelvis under the waist's hem, tools/bake_pixel_cards.py pelvis_fill) are drawn fill_behind metres
// behind their card: just behind the farther thigh card (pixel_card_rig.gd _update_fill_depth,
// each build), still in front of the outlines sent JOINT_BEHIND back. Skin for the gaps between
// the waist and the two thigh cards, where the court showed (or, before, their dark outlines).
const float FILL_ALPHA = 0.9;
uniform float fill_behind = 0.19;
const float JOINT_BEHIND = 0.2;      // metres: more than two cards of one limb are ever apart in depth
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float NDC_DEPTH = 0.5;         // window depth per unit of clip-space depth (-1 .. 1 here)
#else
const float NDC_DEPTH = 1.0;
#endif
varying vec3 tick_motion;                         // this corner's move this tick, view space, metres

void vertex() {
	tick_motion = (VIEW_MATRIX * MODEL_MATRIX * vec4(CUSTOM1.xyz, 0.0)).xyz;   // eased joint motion (pixel_card_rig.gd / pickle_cards.cpp)
	// Stretch blur: motion toward or away from the camera hardly crosses the screen, so a part
	// running into the court would barely blur. Its on-screen motion is lengthened toward what
	// the same speed would show sideways (direction unchanged), by DEPTH_STRETCH of the way.
	float across = length(tick_motion.xy);
	if (across > 1e-5) tick_motion.xy *= mix(1.0, min(length(tick_motion) / across, DEPTH_STRETCH_MAX), DEPTH_STRETCH);
	VERTEX = mix(CUSTOM0.xyz, VERTEX, tick_blend);
	// Toes on the floor. A shoe seen from the front and from above is drawn below its ankle (the
	// toe is nearer the camera), but the card stands upright at the ankle, so that part of it was
	// under the court and hidden: players facing the camera had no feet (user, 2026-11-26).
	// The whole shoe card moves toward the camera along the lines of sight, all four corners by
	// the same share: its picture on the screen is exactly the same (no stretch at any distance;
	// the first version moved only the corners under the court and broke the legs in close views),
	// and the part that was `shoe_sink` under the court now sits on it, in front of the floor.
	float atlas_row = UV.y / cell_uv.y;
	float card_row = (VERTEX_ID % 4 < 2) ? floor(atlas_row + 0.001) : floor(atlas_row - 0.001);   // corners 0, 1 are the top edge
	if (floor_lift > 0.5 && (card_row == shoe_rows.x || card_row == shoe_rows.y || card_row == shoe_rows.z)) {
		float above = CAMERA_POSITION_WORLD.y - ground_y;
		float sink = shoe_sink * smoothstep(0.2, 0.6, above);   // a camera near the floor sees the shoe from the side: nothing to lift
		if (sink > 0.0) {
			vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
			world = CAMERA_POSITION_WORLD + (world - CAMERA_POSITION_WORLD) * max(above / (above + sink), 0.75);
			VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
		}
	}
}
const float SHADE_BAND = 3.0;

vec3 part_colour(float id) {
	if (id < 1.5) return vec3(0.94, 0.78, 0.63);   // head
	if (id < 2.5) return vec3(0.31, 0.56, 0.91);   // ribcage (chest card): blue
	if (id < 3.5) return vec3(0.61, 0.44, 0.88);   // pelvis / bottom: purple
	if (id < 4.5) return vec3(0.44, 0.81, 0.59);   // upper arm: green
	if (id < 5.5) return vec3(0.18, 0.59, 0.55);   // forearm (and the neck strip): teal
	if (id < 6.5) return vec3(0.75, 0.92, 0.84);   // hand
	if (id < 7.5) return vec3(0.90, 0.30, 0.30);   // thigh: red
	if (id < 8.5) return vec3(0.55, 0.16, 0.30);   // shin: dark red
	if (id < 9.5) return vec3(0.98, 0.98, 0.98);   // shoe
	return vec3(0.95, 0.55, 0.16);                 // shoulder girdle: orange
}

vec3 accent(vec3 rgb, vec2 uv) {
	if (accent_mix > 0.5) {
		vec3 o = texture(atlas_other, uv).rgb;
		float hi = max(rgb.r, max(rgb.g, rgb.b));
		float sat = (hi - min(rgb.r, min(rgb.g, rgb.b))) / max(hi, 0.001);
		if (distance(rgb, o) > 0.02 && sat > 0.25) {
			float shade = dot(rgb, vec3(0.2126, 0.7152, 0.0722)) / team_ref_lum;
			rgb = accent_color * clamp(shade, 0.25, 1.0);
		}
	}
	return rgb;
}

// The art at `at`, read as if the limb carried on past its blended joints (rows `band`, atlas v).
vec4 art(vec2 at, vec2 band) {
	at.y = clamp(at.y, band.x, band.y);
	return texture(atlas, at);
}

void fragment() {
	vec2 uv = UV;
	vec2 card_dx = dFdx(UV);   // before any branch: the card's stretch, for the joint caps
	vec2 card_dy = dFdy(UV);
	vec2 cell_at = floor(uv / cell_uv);
	int limb_row = int(cell_at.y);
	bool in_table = limb_row >= 0 && limb_row < 48;
	if (hide_part > 0.5 && in_table && abs(row_part[limb_row] - hide_part) < 0.5) discard;
	vec4 limb = in_table ? limb_rows[limb_row] : vec4(0.0);
	vec4 blend = (in_table && joint_blend > 0.5) ? limb_blend[limb_row] : vec4(0.0, 1.0, -100.0, -100.0);
	vec2 band = vec2(-8.0, 8.0);   // atlas rows the sun bands may read (all of them)
	vec2 wide = vec2(1.0);          // UV per card UV: the taper samples the art wider
	bool at_joint = false;          // within reach of a joint: the side outline goes behind
	bool at_end = false;            // beside one of the drawing's ends
	bool hub = in_table && limb.w > 4.5 && joint_blend > 0.5;   // chest, waist, shorts
	bool open_edge = false;         // the first row of a trimmed shoulder: drawn as outline, behind
	bool cap = false;               // in a joint cap: drawn behind
	float end_step = 0.0;           // -1 / +1: beside the drawing's top / bottom end, whose border melts
	// A bare hip: the waist's hem is not an edge of the body (the thighs carry on below it in the
	// same skin), so the sun bands read the art as if the waist carried on down: no shaded or lit
	// band and no rim along the hem (limb.y = the lowest row they may read, from the rig; 0 = all).
	if (hub && limb.y > 0.0) band.y = (cell_at.y + limb.y) * cell_uv.y;
	if (hub && limb.w > 5.5) {
		// The chest's shoulder stubs end at the shoulder joint's row: outside the drawing's core,
		// nothing is drawn above the row of the shoulder on that side, and the row itself closes
		// the new edge as outline.
		float tx = cell_uv.y * atlas_px.y / near_cell_tx;
		vec2 at = (uv / cell_uv - cell_at) * cell_uv * atlas_px / tx;   // near texels in the cell
		float from_mid = at.x - 0.5 * cell_uv.x * atlas_px.x / tx;
		if (abs(from_mid) > CHEST_CORE) {
			float mid = at.x - from_mid;
			float line = -100.0;
			if (from_mid * (torso_shoulders.x - mid) > SIDE_ON) line = torso_shoulders.y;
			if (from_mid * (torso_shoulders.z - mid) > SIDE_ON) line = max(line, torso_shoulders.w);
			if (at.y < line) discard;
			open_edge = at.y < line + 1.0;
		}
	}
	if (limb.z > 0.0) {
		vec2 loc = uv / cell_uv - cell_at;
		float cell_tx = cell_uv.y * atlas_px.y;   // texels down the cell
		float tx = cell_tx / near_cell_tx;        // this set's texels per near texel
		float ly = loc.y * cell_tx;
		float j0 = limb.x * cell_tx;
		float j1 = limb.y * cell_tx;
		float along = clamp((ly - j0) / max(j1 - j0, 1e-4), 0.0, 1.0);
		float w = mix(1.0, limb.z, along);
		// The lower leg has a shape, not a straight taper (user, 2026-11-28: "the knees and lower
		// leg need tapering, keep in mind drawing the calves"): narrow at the knee, widest at the
		// calf a third of the way down, then in to the ankle (limb.z). The drawing is one width
		// (the calf's); the narrowing is done here, so it is smooth at any size.
		if (calf_shape > 0.5 && limb.w > 3.5 && limb.w < 4.5) {
			w = along < CALF_AT ? mix(SHIN_KNEE, 1.0, smoothstep(0.0, CALF_AT, along)) : mix(1.0, limb.z, smoothstep(CALF_AT, 1.0, along));
		}
		float row = ly;
		// One texel down the limb over one texel across it, as long on the screen (a limb's drawing
		// is stretched to its joints): the caps are measured with it, so they stay round.
		float stretch = clamp(length(vec2(card_dx.x, card_dy.x) * atlas_px.x) / max(length(vec2(card_dx.y, card_dy.y) * atlas_px.y), 1e-6), 0.4, 3.0);
		// How far up the limb from each joint its outline goes behind (near texels). The right
		// side's cards face the camera with their front, the left side's are the same art mirrored.
		int side = FRONT_FACING ? 0 : 1;
		vec2 reach = vec2(JOINT_REACH);
		if (limb.w < 1.5) reach = vec2(SHOULDER_REACH, JOINT_REACH + joint_fold[side]);
		else if (limb.w < 2.5) reach.x += joint_fold[side];
		else if (limb.w < 3.5) reach = vec2(HIP_REACH, JOINT_REACH + joint_fold[2 + side]);
		else reach.x += joint_fold[2 + side];
		if (blend.z > -90.0) {   // own joint
			band.x = (cell_at.y + blend.x) * cell_uv.y;
			if (ly < j0 + reach.x * tx) at_joint = true;
			if (ly < j0 + JOINT_REACH * tx) {
				at_end = true;
				end_step = -1.0;
			}
			if (blend.z > -50.0) {   // the run: the first full row carried on
				float run = (joint_cap > 0.5 || blend.z < 0.25) ? blend.z : 1.0;
				if (ly < j0 - run * tx) discard;
				if (joint_cap > 0.5 && blend.z > 0.25 && ly < j0) {   // the joint cap: a half disc
					vec2 off = vec2((loc.x - 0.5) * near_cell_tx, (j0 - ly) / tx * stretch);
					if (dot(off, off) > (blend.z + CAP_EDGE) * (blend.z + CAP_EDGE)) discard;
					cap = true;
				}
				row = max(row, blend.x * cell_tx);
				if (limb.w < 1.5 && shoulder_round > 0.25) {   // the arm's top: a half disc under the joint
					float down = (ly - j0) / tx * stretch;       // near texels below the joint, as wide as they show
					if (down < shoulder_round) {
						vec2 off = vec2((loc.x - 0.5) * near_cell_tx, shoulder_round - down);
						if (dot(off, off) > shoulder_round * shoulder_round) discard;
					}
				} else if (limb.w < 1.5) open_edge = ly < j0 - blend.z * tx + tx;   // the arm's top is the shoulder line
			}
		}
		if (blend.w > -90.0) {   // far joint
			band.y = (cell_at.y + blend.y) * cell_uv.y;
			if (ly > j1 - reach.y * tx) at_joint = true;
			if (ly > j1 - JOINT_REACH * tx) {
				at_end = true;
				end_step = 1.0;
			}
			if (blend.w > -50.0) {
				float run = (joint_cap > 0.5 || blend.w < 0.25) ? blend.w : 1.0;
				if (ly > j1 + run * tx) discard;
				if (joint_cap > 0.5 && blend.w > 0.25 && ly > j1) {
					vec2 off = vec2((loc.x - 0.5) * near_cell_tx, (ly - j1) / tx * stretch);
					if (dot(off, off) > (blend.w + CAP_EDGE) * (blend.w + CAP_EDGE)) discard;
					cap = true;
				}
				row = min(row, blend.y * cell_tx);
			}
		}
		loc.x = 0.5 + (loc.x - 0.5) / w;
		if (loc.x < 0.0 || loc.x >= 1.0) discard;
		loc.y = row / cell_tx;
		uv = (cell_at + loc) * cell_uv;
		wide.x = 1.0 / w;
	}
	vec4 c = texture(atlas, uv);
	vec2 paint_uv = uv;   // where this pixel's colour is read (uv stays its place in the art)
	// The art's own UV steps per screen pixel. Taken from the card's UV (uv is flat along a run).
	vec2 uv_dx = dFdx(UV) * wide;
	vec2 uv_dy = dFdy(UV) * wide;
	bool behind = false;
	bool near_set = atlas_px.y * cell_uv.y >= near_cell_tx - 0.5;   // not the far set: its limbs are two texels wide, all outline, and would go behind whole
	if (at_end && c.a >= 0.5) {
		// The end border: the texel inside it instead (a corner's stays: the side outline is there).
		vec2 out_step = vec2(0.0, end_step / atlas_px.y);
		if (texture(atlas, uv + out_step).a < 0.5) {
			vec4 inner = texture(atlas, uv - out_step);
			if (inner.a >= 0.5) {
				c = inner;
				paint_uv = uv - out_step;
			}
		}
	}
	if (near_set && c.a >= 0.5 && (at_joint || hub)) {
		// The outline: drawn behind whatever card of the body is there. A limb's is at its sides,
		// a hub's all round it.
		vec2 side_step = vec2(1.0 / atlas_px.x, 0.0);
		behind = texture(atlas, uv + side_step).a < 0.5 || texture(atlas, uv - side_step).a < 0.5;
		if (hub && !behind) {
			vec2 up_step = vec2(0.0, 1.0 / atlas_px.y);
			behind = texture(atlas, uv + up_step).a < 0.5 || texture(atlas, uv - up_step).a < 0.5;
		}
	}
	float line_shade = 1.0;
	if (open_edge && near_set && c.a >= 0.5) {
		behind = true;
		line_shade = OPEN_EDGE;
	}
	// A joint cap goes only just behind its own card: behind its neighbour limb where the two lie
	// level, still in front of whatever the limb itself is in front of (an elbow held before the
	// chest). An outline texel goes JOINT_BEHIND back as before.
	// A fill texel (the bare pelvis under the waist's hem) goes behind both thighs: seen only
	// where the waist and the thigh cards leave a gap.
	bool fill = c.a >= 0.5 && c.a < FILL_ALPHA;
	float push = behind ? JOINT_BEHIND : (fill ? fill_behind : (cap ? CAP_BEHIND : 0.0));
	float depth = FRAGCOORD.z;
	if (push > 0.0) {
		vec4 here = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
		vec4 back = PROJECTION_MATRIX * vec4(VERTEX + normalize(VERTEX) * push, 1.0);
		depth += (back.z / back.w - here.z / here.w) * NDC_DEPTH;
	}
	DEPTH = depth;
	// How far the art moved over this pixel during the exposure, in atlas texels.
	float blur_len = 0.0;
	vec2 blur_dir = vec2(0.0);
	if (smear > 0.0) {
		float mx = dFdx(VERTEX.x);
		float my = dFdy(VERTEX.y);
		if (abs(mx) > 1e-7 && abs(my) > 1e-7) {
			vec2 moved = (uv_dx * (tick_motion.x / mx) + uv_dy * (tick_motion.y / my)) * atlas_px;   // texels this tick
			float texels = length(moved);
			if (texels > 1e-4) {
				blur_len = min(texels * BLUR_SHUTTER * smear, BLUR_MAX);
				blur_dir = moved / texels / atlas_px;   // one texel along the motion, in UV
			}
		}
	}
	float solid = c.a >= 0.5 ? 1.0 : 0.0;
	vec3 rgb = vec3(0.0);
	if (solid > 0.5) {
	rgb = accent(c.rgb, paint_uv);
	if (shading > 0.5) {
		// Sun direction on screen, in the sign convention of this renderer's derivatives.
		vec3 sv = (VIEW_MATRIX * vec4(to_sun, 0.0)).xyz;
		vec2 s = vec2(sv.x * sign(dFdx(VERTEX.x) + 1e-9), sv.y * sign(dFdy(VERTEX.y) + 1e-9));
		if (dot(s, s) > 1e-6) {
			s = normalize(s);
			vec2 px_uv = uv_dx * s.x + uv_dy * s.y;   // one render pixel toward the sun, in UV
			vec2 tex_dir = px_uv * atlas_px;
			float tl = length(tex_dir);
			if (tl > 1e-6) {
				vec2 t_uv = tex_dir / tl / atlas_px;   // one atlas texel toward the sun, in UV
				bool rim = art(uv + px_uv, band).a < 0.5;
				bool lit = art(uv + t_uv * SUN_BAND, band).a < 0.5 || art(uv + t_uv, band).a < 0.5;
				bool shade = art(uv - t_uv * SHADE_BAND, band).a < 0.5;
				// Sun behind the drawn face (toward the camera's far side): the whole card leans to shade.
				float front = sv.z;
				if (rim) rgb = mix(rgb, rim_color, rim_mix);
				else if (lit) rgb = rgb * lit_boost;
				else if (shade || front < -0.35) rgb = rgb * mix(vec3(1.0), shadow_color / max(shadow_color.b, 1e-3), shade_mix) * shade_dark;
			}
		}
	}
	}
	// The blur eases in over BLUR_EASE texels: from the sharp, sun-shaded pixel to the exposure's
	// average, in colour and in coverage, so a part crossing the threshold does not switch looks.
	float alpha = solid;
	if (blur_len >= BLUR_FROM) {
		// The part was here earlier in the exposure wherever the art further along its motion is solid.
		vec2 cell_id = floor(uv / cell_uv);
		vec3 sum = vec3(0.0);
		float covered = 0.0;
		for (int k = 0; k < BLUR_TAPS; k++) {
			vec2 at = uv + blur_dir * (blur_len * (float(k) + 0.5) / float(BLUR_TAPS));
			if (floor(at / cell_uv) != cell_id) continue;
			// The art as drawn: read as if the limb carried on (the sun bands' rule), every empty
			// pixel in line with a moving limb found art and drew a long faint streak.
			vec4 tap = texture(atlas, at);
			if (tap.a >= 0.5) {
				sum += accent(tap.rgb, at);
				covered += 1.0;
			}
		}
		float share = covered / float(BLUR_TAPS);
		float w = smoothstep(BLUR_FROM, BLUR_FROM + BLUR_EASE, blur_len);
		float sharp_part = solid * (1.0 - w);
		float blur_part = share * w;
		alpha = sharp_part + blur_part;
		if (alpha > 0.001) rgb = (rgb * sharp_part + (covered > 0.0 ? sum / covered : rgb) * blur_part) / alpha;
	}
#ifdef SOFT_PASS
	if (alpha <= 0.004 || alpha >= 0.999) discard;
	ALBEDO = mix(hit_light_card(min(rgb * gain, vec3(1.0)) * line_shade, VERTEX, INV_VIEW_MATRIX, VIEW_MATRIX), vec3(1.0), flash);
	if (debug_parts > 0.5 && in_table) {
		float id = row_part[limb_row];
		vec3 flat_rgb = part_colour(id);
		if (id > 1.5 && id < 2.5 && (UV.y / cell_uv.y - cell_at.y) * near_cell_tx >= 26.0) flat_rgb = vec3(0.96, 0.84, 0.24);   // the waist card: yellow
		if (!FRONT_FACING) flat_rgb *= 0.72;   // the mirrored (left) side
		vec2 tx = 1.0 / atlas_px;
		if (texture(atlas, uv + vec2(tx.x, 0.0)).a < 0.5 || texture(atlas, uv - vec2(tx.x, 0.0)).a < 0.5 || texture(atlas, uv + vec2(0.0, tx.y)).a < 0.5 || texture(atlas, uv - vec2(0.0, tx.y)).a < 0.5) flat_rgb *= 0.55;
		ALBEDO = flat_rgb;
	}
	ALPHA = alpha;
#else
	if (alpha < 0.999) discard;
	// line_shade darkens the colour as shown: before `gain` a bright channel is still over 1, and
	// darkening there only lowered the others (an orange sleeve's edge came out red).
	ALBEDO = mix(hit_light_card(min(rgb * gain, vec3(1.0)) * line_shade, VERTEX, INV_VIEW_MATRIX, VIEW_MATRIX), vec3(1.0), flash);
	if (debug_parts > 0.5 && in_table) {
		float id = row_part[limb_row];
		vec3 flat_rgb = part_colour(id);
		if (id > 1.5 && id < 2.5 && (UV.y / cell_uv.y - cell_at.y) * near_cell_tx >= 26.0) flat_rgb = vec3(0.96, 0.84, 0.24);   // the waist card: yellow
		if (!FRONT_FACING) flat_rgb *= 0.72;   // the mirrored (left) side
		vec2 tx = 1.0 / atlas_px;
		if (texture(atlas, uv + vec2(tx.x, 0.0)).a < 0.5 || texture(atlas, uv - vec2(tx.x, 0.0)).a < 0.5 || texture(atlas, uv + vec2(0.0, tx.y)).a < 0.5 || texture(atlas, uv - vec2(0.0, tx.y)).a < 0.5) flat_rgb *= 0.55;
		ALBEDO = flat_rgb;
	}
#endif
}
