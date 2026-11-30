shader_type spatial;
// Club Court sky (visual only; scripts/environment/club_court_world.gd _build_sky): the
// afternoon sky around the hall, seen only through the clerestory windows. A dome around the
// building: pale warm horizon to clear blue overhead, a glow and a small disc where the sun
// is (the same sun as the shafts), soft fair-weather clouds lit from the sun's side, and a
// hazy line of trees and rooftops on the horizon. Its cloud clock is `sky_time` from the
// script, never TIME, so a pause draws nothing.
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_opaque;

uniform vec3 light_dir = vec3(-0.46, 0.64, 0.61);   // toward the sun (Sun.to_sun())
uniform vec3 zenith : source_color = vec3(0.3, 0.5, 0.82);
uniform vec3 horizon : source_color = vec3(0.86, 0.82, 0.76);
uniform vec3 sun_col : source_color = vec3(1.0, 0.86, 0.66);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.96, 0.9);
uniform vec3 cloud_shade : source_color = vec3(0.7, 0.72, 0.82);
uniform vec3 trees : source_color = vec3(0.42, 0.52, 0.5);
uniform vec3 roofs : source_color = vec3(0.56, 0.58, 0.64);
uniform float gain = 0.95;
uniform float sky_time = 0.0;      // s (club_court_world.gd)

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

float fbm(vec2 p) {
	return 0.5 * vnoise(p) + 0.27 * vnoise(p * 2.1 + 3.7) + 0.15 * vnoise(p * 4.3 - 1.3) + 0.08 * vnoise(p * 8.9);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = normalize(world_pos - vec3(0.0, 2.0, 0.0));
	vec3 l = normalize(light_dir);
	float up = max(d.y, 0.0);
	vec3 c = mix(horizon, zenith, pow(up, 0.55));
	// sun: a wide warm glow, a tighter halo and the disc
	float s = max(dot(d, l), 0.0);
	c += sun_col * (0.25 * pow(s, 6.0) + 0.5 * pow(s, 60.0));
	c = mix(c, vec3(1.0, 0.97, 0.9) * 1.4, smoothstep(0.9993, 0.9996, s));
	// clouds on a flat layer above: denser toward the horizon, lit from the sun's side
	if (d.y > 0.01) {
		vec2 q = d.xz / (d.y + 0.12) * 1.3 + vec2(sky_time * 0.004, sky_time * 0.0015);
		float n = fbm(q);
		float cover = smoothstep(0.5, 0.72, n) * smoothstep(0.01, 0.12, d.y);
		float lit = clamp(0.5 + 3.0 * (fbm(q + l.xz * 0.06) - n) + 0.4 * s, 0.0, 1.0);
		vec3 cc = mix(cloud_shade, cloud_lit, lit) + sun_col * 0.3 * pow(s, 4.0);
		c = mix(c, cc, cover * mix(0.5, 0.95, smoothstep(0.05, 0.4, d.y)));
	}
	// the horizon: a tree line with blocky rooftops in front, hazy with distance
	float az = atan(d.z, d.x);
	float tree_h = 0.035 + 0.035 * fbm(vec2(az * 9.0, 0.5));
	float slot = floor(az * 26.0);
	float roof_h = hash(vec2(slot, 7.0)) > 0.45 ? 0.02 + 0.045 * hash(vec2(slot, 1.0)) : 0.0;
	if (d.y < roof_h) c = mix(roofs, horizon, 0.35);
	else if (d.y < tree_h) c = mix(trees, horizon, 0.3);
	if (d.y < 0.0) c = mix(trees * 0.8, horizon, 0.45);
	ALBEDO = c * gain;
}
