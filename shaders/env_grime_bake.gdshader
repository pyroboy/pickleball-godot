shader_type spatial;
// Bakes the buildings' weathering into an atlas (visual only; scripts/environment/
// grime_bake.gd). The mesh is drawn flattened into its second UV (texels of an atlas
// `atlas` wide and high), each face in its own rectangle, and every texel works out the
// weathering at its place on the wall: weather(c) = c * M + A (env_weather.gdshaderinc).
// `what` 0 writes M / 2, 1 writes A. Like the floor bake, the value is pre-corrected for
// the renderer's dark-tone dip (see `bake_encode` in env_floor.gdshader).
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_test_disabled;

uniform vec2 atlas = vec2(2048.0, 2048.0);
uniform int what = 0;

#include "res://shaders/env_weather.gdshaderinc"

varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 u = UV2 / atlas;
	POSITION = vec4(u.x * 2.0 - 1.0, u.y * 2.0 - 1.0, 0.5, 1.0);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 a = weather(vec3(0.0), n, world_pos);
	vec3 o = what == 0 ? (weather(vec3(1.0), n, world_pos) - a) * 0.5 : a;
	o = clamp(o, vec3(0.0), vec3(1.0));
	vec3 y = pow((o + 0.055) / 1.055, vec3(2.4));
	vec3 x = pow(y, vec3(0.4545));
	for (int i = 0; i < 6; i++) {
		vec3 f = x * (x * (x * 0.305306011 + 0.682171111) + 0.012522878) - y;
		vec3 d = x * (x * 0.915918033 + 1.364342222) + 0.012522878;
		x = clamp(x - f / d, vec3(0.0), vec3(1.0));
	}
	ALBEDO = x;
}
