shader_type spatial;
// Club Court floor (visual only; scripts/environment/club_court_world.gd), used by the hall's
// floor plane and by CourtSurface so the two meet without a seam: a fresh acrylic pickleball
// court (deep steel blue, the kitchen a lighter blue) on a green acrylic run-off with a thin
// white border, laid on polished maple boards (staggered planks, fine grain, a few darker
// boards) out to the walls. Ceiling lights show as soft glossy streaks in the varnish. Fine
// sand grit in the acrylic keeps it from reading as flat colour. The bright pickleball lines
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
uniform vec3 gloss : source_color;
uniform float gain = 2.2;
uniform float grid = 20.0;
uniform vec2 court_half = vec2(3.05, 6.705);
uniform vec2 kitchen_half = vec2(3.05, 2.134);
uniform vec2 runoff_half = vec2(5.2, 9.75);
uniform float border_w = 0.05;
uniform float plank_w = 0.15;      // m, boards run along z
uniform float plank_len = 2.4;
uniform vec3 light_rows = vec3(-5.0, 0.0, 5.0);   // x of the ceiling light rows (gloss streaks)
uniform vec2 pattern_offset = vec2(0.0);
// Afternoon sun through the clerestory windows (club_sun_window.gdshaderinc): warm patches
// striped by the mullions, broken by the columns, softer the further the light has come.
#include "res://shaders/club_sun_window.gdshaderinc"
uniform vec3 light_dir = vec3(-0.46, 0.64, 0.61);   // toward the sun (Sun.to_sun())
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
		// seams: the side seam on the column's first texel row, the end joint a texel wide
		float along = fract((p.y + off) / plank_len) * plank_len;
		if (fract(p.x / plank_w) * plank_w < 1.0 / grid || along < 1.0 / grid) c = seam;
	}
	// varnish gloss: the ceiling light rows reflect as soft streaks along z (stepped, two tones)
	float best = min(min(abs(p.x - light_rows.x), abs(p.x - light_rows.y)), abs(p.x - light_rows.z));
	float streak = (1.0 - smoothstep(0.15, 0.6, best)) * (0.55 + 0.45 * vnoise(vec2(p.x * 0.5, p.y * 0.35)));
	if (streak > 0.55) c = mix(c, gloss, 0.16);
	else if (streak > 0.3) c = mix(c, gloss, 0.08);
	// sun patches, then the varnish catching them a little brighter on the boards
	float sun = club_sun_lit(vec3(p.x + pattern_offset.x, world_pos.y, p.y + pattern_offset.y), normalize(light_dir));
	c *= mix(vec3(1.0), sun_patch, sun);
	// the shade along the wall foot, two steps like the gloss
	vec2 to_wall = hall_half - abs(p + pattern_offset);
	float wall = min(to_wall.x, to_wall.y);
	if (wall < 0.25) c *= wall_shade;
	else if (wall < 0.6) c *= mix(wall_shade, 1.0, 0.5);
	if (haze.z > 0.0) {
		float hd = max(distance(world_pos, CAMERA_POSITION_WORLD) - haze.x, 0.0);
		float lift = mix(0.65, 1.35, smoothstep(1.0, 11.0, world_pos.y));   // hazier up under the roof
		c = mix(c, haze_col, min(haze.z * lift, 0.6) * (1.0 - exp(-haze.y * hd)));
	}
	ALBEDO = c * gain;
}
