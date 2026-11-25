shader_type spatial;
// Barangay court floor, baked (visual only). The pattern of shaders/env_floor.gdshader is
// drawn once at start-up into two textures (scripts/environment/floor_bake.gd); this draws
// the floor from them: one nearest texture read per pixel instead of the crack network and
// noise layers. `near_tex` holds the slab and its surround at the 5 cm pattern grid,
// `far_tex` the dirt and grass out to the far houses at 10 cm; past that, plain dirt under
// the fog. `flip`, the fog and the gain work as in env_floor.gdshader.
render_mode unshaded, fog_disabled, shadows_disabled;

// (the textures hold the pattern's exact colours as plain bytes: see `bake_encode` in
// env_floor.gdshader for how the renderer's dark-tone dip is undone while baking)
uniform sampler2D near_tex : filter_nearest, repeat_disable;
uniform sampler2D far_tex : filter_nearest, repeat_disable;
uniform vec4 near_rect = vec4(-20.0, -34.0, 40.0, 68.0);     // pattern x, z, size (m)
uniform vec4 far_rect = vec4(-52.525, -76.525, 105.0, 153.0);
uniform vec3 dirt : source_color;
uniform vec3 fog_col : source_color = vec3(0.8, 0.66, 0.53);
uniform vec3 fog = vec3(8.0, 0.02, 0.7);
uniform float gain = 2.2;
uniform float flip = 1.0;
uniform vec2 court_half = vec2(3.05, 6.705);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz * flip;
	vec2 u = (p - near_rect.xy) / near_rect.zw;
	vec3 c;
	if (u.x > 0.0 && u.x < 1.0 && u.y > 0.0 && u.y < 1.0) {
		c = textureLod(near_tex, u, 0.0).rgb;
	} else {
		u = (p - far_rect.xy) / far_rect.zw;
		c = (u.x > 0.0 && u.x < 1.0 && u.y > 0.0 && u.y < 1.0) ? textureLod(far_tex, u, 0.0).rgb : dirt;
	}
	float out_d = length(max(abs(world_pos.xz) - court_half, vec2(0.0)));
	float k = fog.z * (1.0 - exp(-fog.y * max(out_d - fog.x, 0.0)));
	ALBEDO = mix(c, fog_col, k) * gain;
}
