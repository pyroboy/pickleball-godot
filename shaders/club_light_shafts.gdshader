shader_type spatial;
// Club Court sun shafts (visual only; scripts/environment/club_court_world.gd _build_shafts):
// the afternoon sun through each clerestory pane, seen in the hall's haze. Each pane is a
// prism from the glass down along the sunlight to the floor; its faces add a little warm
// light, soft at the face edges (no hard prism outline) and grazing faces fading, so the
// overlap reads as a volume. Inside, finer streaks run along the light (uneven dust), slow
// clouds of denser dust drift through the beams (the dust itself, seen as a volume), and
// the steel columns cut gaps like they cut the floor patches (club_sun_window.gdshaderinc).
// The haze is thin near the glass and dies out just above the floor, where the floor's own
// sun patch takes over. COLOR.r is the pane's own strength (glass a little dirtier here and
// there). Its clock is `haze_time` from the script, never TIME, so a pause draws nothing.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://shaders/club_sun_window.gdshaderinc"

uniform vec3 light_dir = vec3(-0.46, 0.64, 0.61);   // toward the sun (Sun.to_sun())
uniform vec3 sun_col : source_color = vec3(1.0, 0.86, 0.66);
uniform float strength = 0.07;      // added light per face at its densest
uniform float haze_time = 0.0;      // s (club_court_world.gd)

varying vec3 world_pos;
varying vec3 world_normal;
varying vec2 face_uv;
varying float pane;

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
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	face_uv = UV;
	pane = COLOR.r;
}

void fragment() {
	vec3 to_cam = CAMERA_POSITION_WORLD - world_pos;
	float dist = length(to_cam);
	vec3 n = normalize(world_normal);
	float facing = abs(dot(n, to_cam / dist));
	// soft across the face and at its ends; thin by the glass, gone just above the floor
	float edge = smoothstep(0.0, 0.3, face_uv.x) * smoothstep(1.0, 0.7, face_uv.x);
	float along = smoothstep(0.0, 0.12, face_uv.y);
	float low = smoothstep(0.1, 1.4, world_pos.y);
	// streaks along the light: noise on the plane across the beam, drifting slowly
	vec3 l = normalize(light_dir);
	vec3 a = normalize(cross(l, vec3(0.0, 1.0, 0.0)));
	vec3 b = cross(a, l);
	vec2 q = vec2(dot(world_pos, a), dot(world_pos, b));
	float drift = haze_time * 0.04;
	float s = 0.6 * vnoise(q * 1.7 + vec2(drift, 0.0)) + 0.4 * vnoise(q * 5.3 - vec2(0.0, drift * 1.6));
	s = mix(0.45, 1.35, s);
	// drifting dust clouds (about 1-3 m): two noise slices through the air, carried slowly on
	// a draught across the hall and rising a little, so the beams thicken and thin as they pass
	vec3 air = world_pos + vec3(-0.11, -0.03, 0.07) * haze_time;
	float cloud = 0.55 * vnoise(air.xz * 0.45 + air.y * 0.3) + 0.45 * vnoise(vec2(air.x + air.z, air.y) * 0.6 + 5.0);
	s *= mix(0.55, 1.6, smoothstep(0.3, 0.75, cloud));
	// the columns' gaps (the trace back to the glass, z only)
	float t;
	vec3 h = club_sun_hit(world_pos, l, t);
	float frames = club_sun_frames(h.z, 0.03 + 0.0045 * max(t, 0.0));
	float near = smoothstep(1.5, 4.0, dist);   // a camera inside a shaft is not washed out
	float k = strength * pane * edge * along * low * s * frames * near * mix(0.35, 1.0, facing);
	ALBEDO = sun_col;
	ALPHA = clamp(k, 0.0, 1.0);
}
