shader_type spatial;
// Club Court dust (visual only; scripts/environment/club_court_world.gd _build_dust): motes
// drifting in the hall air, never more than one render pixel, snapped to the pixel grid so
// it steps cleanly instead of shimmering. Real dust is far smaller than a pixel: a mote only
// shows where the sun reaches it through the windows (club_sun_window.gdshaderinc), it is
// faint most of the time and glints now and then as it tumbles, and it fades fast with
// distance (its light is spread over a pixel that covers more and more air), so close to the
// camera there are a few sparkles and further off only the shafts' own dusty haze.
// Every mote is four vertices at its own home point: VERTEX is the home, UV the corner
// (-1..1), COLOR.rgb three phases, COLOR.a its size and brightness. Its clock is
// `dust_time` from the script, never TIME, so a pause draws nothing.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://shaders/club_sun_window.gdshaderinc"

uniform vec3 light_dir = vec3(-0.46, 0.64, 0.61);   // toward the sun (Sun.to_sun())
uniform vec3 sun_col : source_color = vec3(1.0, 0.86, 0.66);
uniform float dust_time = 0.0;      // s (club_court_world.gd)
uniform vec2 render_px = vec2(640.0, 360.0);   // the 3D render's size in pixels (PixelPost scale)
uniform float bright = 0.6;
uniform float near_ref = 7.0;       // m: closer than this a mote is at full strength
uniform float drift = 0.35;         // m, how far a mote wanders from its home
// A gust (scripts/fx/hit_fx.gd): a smash, or a hard slide, stirs the motes near it out and up,
// then they settle back. xyz the place, w the seconds since (game time; < 0 = none).
global uniform vec4 dust_gust;
global uniform float dust_gust_power;   // 1 = a smash
const float GUST_PUSH = 0.9;            // m at the centre, at the peak
const float GUST_REACH = 1.6;           // m: the push falls by e over this

varying float glow;

void vertex() {
	vec3 ph = COLOR.rgb * 6.2832;
	float t = dust_time;
	// slow wandering, a little lift and settle (warm air rising off the floor)
	vec3 home = VERTEX;
	vec3 p = home + drift * vec3(
		sin(t * 0.11 + ph.x) + 0.5 * sin(t * 0.27 + ph.y * 1.7),
		0.6 * sin(t * 0.07 + ph.y) + 0.3 * sin(t * 0.19 + ph.z * 2.3),
		sin(t * 0.09 + ph.z) + 0.5 * sin(t * 0.23 + ph.x * 1.3));
	vec3 wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	float stir = 0.0;
	if (dust_gust.w >= 0.0 && dust_gust_power > 0.0) {
		vec3 off = wp - dust_gust.xyz;
		float d = length(off);
		float a = dust_gust.w;
		float env = (1.0 - exp(-a * 9.0)) * exp(-a * 0.9);   // out fast, settling over a few seconds
		stir = env * exp(-d / GUST_REACH) * dust_gust_power;
		vec3 dir = d > 0.01 ? off / d : vec3(0.0, 1.0, 0.0);
		wp += (dir * vec3(1.0, 0.6, 1.0) + vec3(0.0, 0.25, 0.0)) * (GUST_PUSH * stir);
	}
	float lit = club_sun_lit(wp, normalize(light_dir));
	// glints: a mote turning a flat face to the sun flashes now and then
	float spin = 0.5 + 0.5 * sin(t * (0.8 + 1.6 * fract(ph.x * 3.1)) + ph.z * 5.0);
	float glint = pow(spin, 7.0);
	float g = lit * (0.15 + 0.85 * glint) * COLOR.a * (1.0 + 1.5 * stir);   // stirred dust tumbles and glints
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
	float dist = clip.w;
	float fall = clamp(near_ref / max(dist, 0.01), 0.0, 1.0);
	g *= fall * fall;                  // a sub-pixel speck: its light spreads with distance
	g *= smoothstep(1.0, 2.5, dist);   // none right in the camera's face
	if (g < 0.015 || clip.w <= 0.0) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);   // off screen: costs nothing to fill
	} else {
		vec2 pix = (clip.xy / clip.w * 0.5 + 0.5) * render_px;
		pix = floor(pix) + 0.5;
		vec2 ndc = pix / render_px * 2.0 - 1.0 + UV / render_px;
		POSITION = vec4(ndc * clip.w, clip.z, clip.w);
	}
	glow = g;
}

void fragment() {
	ALBEDO = sun_col;
	ALPHA = clamp(glow * bright, 0.0, 1.0);
}
