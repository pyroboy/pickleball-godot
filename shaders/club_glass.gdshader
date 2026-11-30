shader_type spatial;
// Club Court window glass (visual only; scripts/environment/club_court_world.gd): the
// clerestory panes, see-through to the sky (club_sky.gdshader) with a faint blue-grey tint,
// a little dust and streaking on the glass, and more reflection at a glancing angle (Fresnel).
// The sun side's panes glow warm where the sun shines through them. Static.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.8, 0.86, 0.9);
uniform vec3 sun_col : source_color = vec3(1.0, 0.86, 0.66);
uniform vec4 win_band = vec4(-10.95, 8.05, 10.55, 1.0);   // as club_sun_window.gdshaderinc
uniform float gain = 2.2;

varying vec3 world_pos;
varying vec3 world_normal;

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
}

void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - world_pos);
	float cosv = abs(dot(normalize(world_normal), v));
	float fres = pow(1.0 - cosv, 3.0);
	// dust settled toward the bottom of each pane, faint streaks running down
	vec2 q = floor(vec2(world_pos.z, world_pos.y) * 20.0) / 20.0;
	float dirt = 0.6 * vnoise(q * vec2(1.5, 0.6)) * smoothstep(9.6, 8.1, world_pos.y) + 0.4 * vnoise(vec2(q.x * 14.0, q.y * 0.8));
	bool sunny = win_band.w > 0.5 && world_pos.x * win_band.x > 0.0;
	vec3 c = mix(tint, sunny ? sun_col * 1.15 : tint * 1.05, 0.6);
	ALBEDO = c * gain * 0.45;
	ALPHA = clamp(0.04 + 0.3 * fres + 0.12 * dirt + (sunny ? 0.1 : 0.0), 0.0, 0.6);
}
