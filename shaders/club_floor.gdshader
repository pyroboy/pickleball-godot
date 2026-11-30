shader_type spatial;
// Club Court floor (visual only; scripts/environment/club_court_world.gd), used by the hall's
// floor plane and by CourtSurface so the two meet without a seam: a fresh acrylic pickleball
// court (deep steel blue, the kitchen a lighter blue) on a green acrylic run-off with a thin
// white border, laid on polished maple boards (staggered planks, fine grain, a few darker
// boards, eased edges, a slight crown) out to the walls. The varnish mirrors the LED panels
// and the window band (view dependent, Fresnel); the acrylic is matte, with sand grit and
// faint roller marks so it does not read as flat colour. The bright pickleball lines
// are their own mesh (court.gd CourtLines). Worked out on a 5 cm world grid like the barangay
// floor so the pattern matches the pixel look. Static: no TIME, nothing per frame.
// Colours are tonemap-compensated (scripts/environment/env_palette.gd).
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 court : source_color;
uniform vec3 court_lt : source_color;
uniform vec3 kitchen : source_color;
uniform vec3 kitchen_lt : source_color;
uniform vec3 runoff : source_color;
uniform vec3 runoff_lt : source_color;
uniform vec3 border : source_color;
uniform vec3 wood : source_color;
uniform vec3 wood_lt : source_color;
uniform vec3 wood_dk : source_color;
uniform vec3 seam : source_color;
uniform float gain = 2.2;
uniform float grid = 20.0;
uniform vec2 court_half = vec2(3.05, 6.705);
uniform vec2 kitchen_half = vec2(3.05, 2.134);
uniform vec2 runoff_half = vec2(5.2, 9.75);
uniform float border_w = 0.05;
uniform float plank_w = 0.15;      // m, boards run along z
uniform float plank_len = 2.4;
uniform vec3 light_rows = vec3(-5.0, 0.0, 5.0);   // x of the ceiling light rows (reflections)
// Varnish reflections (view dependent, Fresnel): the LED panels (face at led_y, 0.6 x 2.5 m,
// centred between the 6 m bays) and the clerestory glass band on each side, blurred more the
// further the reflected ray travels. The maple is glossy, the acrylic matte.
uniform float led_y = 10.395;
uniform vec3 led_col : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 sky_col : source_color = vec3(0.78, 0.86, 0.95);   // the shaded side's glass
uniform vec3 sun_glass : source_color = vec3(1.0, 0.9, 0.72);   // the sun side's glass
uniform vec2 gloss_amount = vec2(0.55, 0.18);                   // wood, acrylic
uniform vec2 pattern_offset = vec2(0.0);
// Afternoon sun through the clerestory windows (club_sun_window.gdshaderinc): warm patches
// striped by the mullions, broken by the columns, softer the further the light has come.
#include "res://shaders/club_sun_window.gdshaderinc"
#include "res://shaders/hit_light.gdshaderinc"   // hit light from paddle contacts (fx/hit_light.gd)
uniform vec3 light_dir = vec3(-0.46, 0.64, 0.61);   // toward the sun (Sun.to_sun())
// The ray-traced light bake (tools/bake_club_light.gd): R = light on the floor (pools under
// the LED rows, less under the trusses' shade and by the walls), G / B = warm bounce for the
// sun from -x / +x, A = contact shade where the floor meets walls and furniture. 0.5 = median.
// gi_on as in club_gi.gdshaderinc; without a bake the wall foot falls back to a fixed band.
uniform sampler2D gi_floor : filter_linear, repeat_disable;
uniform vec4 gi_on = vec4(0.0);
uniform vec4 gi_floor_rect = vec4(-11.0, -18.0, 22.0, 36.0);
uniform vec3 gi_bounce_col : source_color = vec3(1.0, 0.78, 0.56);
uniform vec2 gi_range = vec2(0.5, 1.45);
uniform float contact_min = 0.55;
uniform vec3 sun_patch = vec3(1.5, 1.3, 1.05);
// A darker band where the floor meets the walls and pads (the corner gets less light).
uniform vec2 hall_half = vec2(11.0, 18.0);
uniform float wall_shade = 0.82;
// The hall's haze by distance from the camera (as env_toon.gdshader `haze`).
uniform vec3 haze = vec3(0.0);
uniform vec3 haze_col : source_color = vec3(0.8, 0.77, 0.72);

varying vec3 world_pos;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p0 = world_pos.xz - pattern_offset;
	vec2 cell = floor(p0 * grid);
	vec2 p = (cell + 0.5) / grid;
	float n = hash(cell);
	vec2 a = abs(p);
	vec3 c;
	if (a.x < runoff_half.x && a.y < runoff_half.y) {
		// acrylic: the sand grit is single texels a shade lighter, very sparse
		if (a.x < kitchen_half.x && a.y < kitchen_half.y) c = n > 0.93 ? kitchen_lt : kitchen;
		else if (a.x < court_half.x && a.y < court_half.y) c = n > 0.93 ? court_lt : court;
		else c = n > 0.93 ? runoff_lt : runoff;
		// roller marks in the coat: broad faint bands along the court, a little mottling
		float roll = vnoise(vec2(p.x * 1.6, p.y * 0.18)) * 0.6 + vnoise(p * 0.9) * 0.4;
		c *= 0.965 + 0.07 * roll;
		if (n < 0.05) c *= 0.93;   // grit pits: the odd texel a shade darker
		// thin white border where the run-off meets the boards
		if (runoff_half.x - a.x < border_w || runoff_half.y - a.y < border_w) c = border;
	} else {
		// maple boards: each column of planks has its own joint offset; a few boards darker
		float col = floor(p.x / plank_w);
		float off = hash(vec2(col, 5.0)) * plank_len;
		float row = floor((p.y + off) / plank_len);
		float board = hash(vec2(col, row));
		c = board > 0.86 ? wood_dk : (board < 0.22 ? wood_lt : wood);
		// fine grain along the board
		float g = vnoise(vec2(p.x * 40.0, p.y * 2.5) + board * 13.0);
		if (g > 0.78) c = mix(c, wood_dk, 0.5);
		// seams: the side seam on the column's first texel row, the end joint a texel wide.
		// The board edges are eased: the texel beside a seam catches light on one side and
		// falls into shade on the other, and each board has a slight crown.
		float along = fract((p.y + off) / plank_len) * plank_len;
		float across = fract(p.x / plank_w) * plank_w;
		float texel = 1.0 / grid;
		if (across < texel || along < texel) c = seam;
		else if (across < 2.0 * texel) c *= 1.07;
		else if (across > plank_w - texel) c *= 0.9;
		else c *= 0.97 + 0.06 * (1.0 - abs(across / plank_w * 2.0 - 1.0));
		c *= 0.97 + 0.06 * hash(vec2(row, col * 1.7));   // boards at very slightly different heights
	}
	// varnish reflections (view dependent): what the floor mirrors, faded by Fresnel
	vec3 wp = vec3(p.x + pattern_offset.x, world_pos.y, p.y + pattern_offset.y);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 r = vec3(-v.x, v.y, -v.z);
	float fres = mix(0.06, 1.0, pow(1.0 - clamp(v.y, 0.0, 1.0), 4.0));
	float glossy = (a.x < runoff_half.x && a.y < runoff_half.y) ? gloss_amount.y : gloss_amount.x;
	vec3 refl = vec3(0.0);
	if (r.y > 0.02) {
		// LED panels
		float tl = (led_y - wp.y) / r.y;
		vec3 hl = wp + r * tl;
		float blur = 0.08 + 0.025 * tl;
		float rx = min(min(abs(hl.x - light_rows.x), abs(hl.x - light_rows.y)), abs(hl.x - light_rows.z));
		float rz = abs(fract(hl.z / 6.0 + 0.5) - 0.5) * 6.0;
		refl += led_col * (1.0 - smoothstep(0.3 - blur, 0.3 + blur, rx)) * (1.0 - smoothstep(1.25 - blur, 1.25 + blur, rz))
			* (1.0 - smoothstep(15.0 - blur, 15.0 + blur, abs(hl.z)));
		// the glass band on the side the ray heads to: the sun side warm and bright, the other sky
		if (abs(r.x) > 0.02) {
			float side = sign(r.x);
			float tw = (side * abs(win_band.x) - wp.x) / r.x;
			vec3 hw = wp + r * tw;
			float bw = 0.06 + 0.03 * tw;
			float glass = smoothstep(win_band.y - bw, win_band.y + bw, hw.y) * (1.0 - smoothstep(win_band.z - bw, win_band.z + bw, hw.y))
				* club_sun_frames(hw.z, bw * 0.5);
			bool sunny = win_band.w > 0.5 && side * win_band.x > 0.0;
			refl += (sunny ? sun_glass : sky_col) * glass;
		}
	}
	c = mix(c, c + refl * 0.5, glossy * fres);
	// sun patches, then the varnish catching them a little brighter on the boards
	float sun = club_sun_lit(vec3(p.x + pattern_offset.x, world_pos.y, p.y + pattern_offset.y), normalize(light_dir));
	c *= mix(vec3(1.0), sun_patch, sun);
	if (gi_on.x > 0.5) {
		// baked light: the LED pools, the contact shade, the warm bounce off sunlit walls
		vec4 g = texture(gi_floor, (wp.xz - gi_floor_rect.xy) / gi_floor_rect.zw);
		float light = clamp(mix(1.0, g.r * 2.0, gi_on.z), gi_range.x, gi_range.y);
		c *= light * mix(contact_min, 1.0, g.a);
		c += c * gi_bounce_col * (gi_on.y < 0.0 ? g.g : g.b) * 2.0 * gi_on.w;
	} else {
		// the shade along the wall foot, two steps like the gloss
		vec2 to_wall = hall_half - abs(p + pattern_offset);
		float wall = min(to_wall.x, to_wall.y);
		if (wall < 0.25) c *= wall_shade;
		else if (wall < 0.6) c *= mix(wall_shade, 1.0, 0.5);
	}
	// the flash of a paddle contact: a pool of light and its streak in the varnish
	c = hit_light_floor(c, wp, CAMERA_POSITION_WORLD, glossy * fres);
	if (haze.z > 0.0) {
		float hd = max(distance(world_pos, CAMERA_POSITION_WORLD) - haze.x, 0.0);
		float lift = mix(0.65, 1.35, smoothstep(1.0, 11.0, world_pos.y));   // hazier up under the roof
		c = mix(c, haze_col, min(haze.z * lift, 0.6) * (1.0 - exp(-haze.y * hd)));
	}
	ALBEDO = c * gain;
}
