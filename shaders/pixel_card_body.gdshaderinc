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
// Joint smoothing (user, 2026-11-27): limb drawings taper toward their far joint and their ends
// are rounded. limb_rows[row] = (joint, next joint) as shares of the cell height, the width at
// the next joint (0 = not a limb row), set by pixel_card_rig.gd from cards_meta.json. The width
// narrows by sampling the art wider (edge columns drop out in steps, as hand-drawn pixel art
// tapers), and each end carries on past its joint as a rounded cap (a capsule limb).
uniform vec4 limb_rows[48];
uniform float near_cell_tx = 40.0;   // texels down a cell of the near grid (joint card rows are in these)
const float JOINT_CAP = 1.5;   // texels of rounded cap past a capped joint (limb_rows.w: caps 1 = own joint, 2 = far joint, 3 = both; + 10 x texels dropped below the own joint)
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

void fragment() {
	vec2 uv = UV;
	// A joint card (pixel_card_rig.gd JOINT_*) carries u + 4 * (1 + art_to + 64 * art_from): its own
	// art rows, rounded as one patch at both ends, no taper, whatever the limb table says.
	bool joint_card = UV.x >= 3.5;
	vec4 joint_rows = vec4(0.0);
	if (joint_card) {
		float n = floor(UV.x / 4.0);
		float code = n - 1.0;
		uv.x -= 4.0 * n;
		joint_rows = vec4(floor(code / 64.0) / near_cell_tx, mod(code, 64.0) / near_cell_tx, 1.0, 0.0);   // flat: its rows as drawn
	}
	vec2 cell_at = floor(uv / cell_uv);
	int limb_row = int(cell_at.y);
	vec4 limb = joint_card ? joint_rows : ((limb_row >= 0 && limb_row < 48) ? limb_rows[limb_row] : vec4(0.0));
	if (limb.z > 0.0) {
		// Capsule limb: the drawing between its two joints, tapered, plus a rounded cap of
		// JOINT_CAP texels past each joint (the first / last art row carried on, narrowing as a
		// half circle). At a knee or elbow the two caps overlap and fill the corner of the bend; at
		// the shoulder and hip the round top meets the torso or the skirt instead of a square edge.
		vec2 loc = uv / cell_uv - cell_at;
		float cell_tx = cell_uv.y * atlas_px.y;   // texels down the cell
		float ly = loc.y * cell_tx;
		float j0 = limb.x * cell_tx;
		float j1 = limb.y * cell_tx;
		float t = clamp((ly - j0) / max(j1 - j0, 1e-4), 0.0, 1.0);
		float w = mix(1.0, limb.z, t);
		float caps = mod(limb.w, 10.0);
		float drop = floor(limb.w / 10.0);   // the drawing starts this many texels below its own joint (upper arm)
		j0 += drop;
		float d = max(j0 - ly, ly - j1);   // texels past the nearer joint (<= 0 between them)
		bool capped = (ly < j0) ? mod(caps, 2.0) >= 1.0 : caps >= 2.0;
		if (d > 0.0 && !capped) {   // no cap at this end (wrist, ankle): the art as drawn
			d = 0.0;
		} else if (d > JOINT_CAP) discard;
		if (d > 0.0) {
			w *= sqrt(max(1.0 - (d / JOINT_CAP) * (d / JOINT_CAP), 0.0));
			ly = ly < j0 ? j0 + 0.5 : j1 - 0.5;   // the joint's own art row
		}
		if (w < 1e-3) discard;
		loc.x = 0.5 + (loc.x - 0.5) / w;
		if (loc.x < 0.0 || loc.x >= 1.0) discard;
		loc.y = ly / cell_tx;
		uv = (cell_at + loc) * cell_uv;
	}
	vec4 c = texture(atlas, uv);
	// How far the art moved over this pixel during the exposure, in atlas texels.
	float blur_len = 0.0;
	vec2 blur_dir = vec2(0.0);
	if (smear > 0.0) {
		float mx = dFdx(VERTEX.x);
		float my = dFdy(VERTEX.y);
		if (abs(mx) > 1e-7 && abs(my) > 1e-7) {
			vec2 moved = (dFdx(uv) * (tick_motion.x / mx) + dFdy(uv) * (tick_motion.y / my)) * atlas_px;   // texels this tick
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
	rgb = accent(c.rgb, uv);
	if (shading > 0.5) {
		// Sun direction on screen, in the sign convention of this renderer's derivatives.
		vec3 sv = (VIEW_MATRIX * vec4(to_sun, 0.0)).xyz;
		vec2 s = vec2(sv.x * sign(dFdx(VERTEX.x) + 1e-9), sv.y * sign(dFdy(VERTEX.y) + 1e-9));
		if (dot(s, s) > 1e-6) {
			s = normalize(s);
			vec2 px_uv = dFdx(uv) * s.x + dFdy(uv) * s.y;   // one render pixel toward the sun, in UV
			vec2 tex_dir = px_uv * atlas_px;
			float tl = length(tex_dir);
			if (tl > 1e-6) {
				vec2 t_uv = tex_dir / tl / atlas_px;   // one atlas texel toward the sun, in UV
				bool rim = texture(atlas, uv + px_uv).a < 0.5;
				bool lit = texture(atlas, uv + t_uv * SUN_BAND).a < 0.5 || texture(atlas, uv + t_uv).a < 0.5;
				bool shade = texture(atlas, uv - t_uv * SHADE_BAND).a < 0.5;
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
	ALBEDO = mix(hit_light_card(rgb * gain, VERTEX, INV_VIEW_MATRIX, VIEW_MATRIX), vec3(1.0), flash);
	ALPHA = alpha;
#else
	if (alpha < 0.999) discard;
	ALBEDO = mix(hit_light_card(rgb * gain, VERTEX, INV_VIEW_MATRIX, VIEW_MATRIX), vec3(1.0), flash);
#endif
}
