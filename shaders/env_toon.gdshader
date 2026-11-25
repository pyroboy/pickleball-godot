shader_type spatial;
// Environment props and figures (visual only): real 3D geometry with pixel-art shading.
// Colour comes from vertex colours (merged prop meshes) or MultiMesh instance colours
// (figures), already tonemap-compensated by scripts/environment/env_palette.gd. Light is
// three flat bands from the shared golden-hour sun (scripts/graphics/sun_light.gd, set by
// barangay_world.gd): the lit side warms, the side away from it cools toward blue-violet,
// never black, no outlines; the low-resolution PixelPost turns the edges into hard pixels.
// Vertex alpha < 1 marks swaying parts (flag, banderitas, laundry): 1 - alpha is the sway
// weight. The sway steps at 8 Hz so its pixels change in clean jumps instead of crawling.
// Its clock is `sway_time`, fed by barangay_world.gd, not the built-in TIME: a shader that
// reads TIME makes the engine redraw every frame, which kept the screen drawing while paused.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

uniform float gain = 2.2;
// Toward the sun, world space (Sun.to_sun()); barangay_world.gd sets it again when the
// sun turns with the camera after a change of ends.
uniform vec3 light_dir = vec3(-0.46, 0.64, 0.61);
// Band multipliers in linear light. Sun at 40 deg: the bands split at
// lit > 0.3 > sky-lit > -0.45 > shade: roofs and sun-facing walls warm, walls the sun
// grazes take the cool sky, the sides away from it are in shade. The shade band is the
// lit band times the cast shadows' own multiply (Sun.SHADOW_COLOR at Sun.SHADOW_OPACITY,
// set by barangay_world.gd), so a wall in shade matches the ground in a prop's shadow.
uniform vec3 lit_band = vec3(1.07, 1.0, 0.88);
uniform vec3 mid_band = vec3(0.8, 0.78, 0.92);
uniform vec3 dark_band = vec3(0.499, 0.467, 0.477);
uniform vec2 band_split = vec2(0.3, -0.45);
uniform float sway_amount = 0.12;
// Distance fog (aerial perspective, golden hour): by distance outward from the pickleball
// court lines (both ends and the sides alike), colours lean toward the warm peach horizon
// (fog_col, the sky's own horizon colour): nothing for the first fog.x metres, then an
// exponential approach (fog.y per metre) to at most fog.z. Near props stay at full
// colour; far rows of houses and trees recede into the horizon. Players, ball, net and
// the court use other shaders and get none. Same values: env_floor, env_shadow and the
// env_people.gd crowd (barangay_world.gd FOG / FOG_COL).
uniform vec3 fog_col : source_color = vec3(0.8, 0.66, 0.53);
uniform vec2 court_half = vec2(3.05, 6.705);
uniform vec3 fog = vec3(8.0, 0.02, 0.7);
uniform float sway_time = 0.0;                    // s, already stepped (barangay_world.gd SWAY_HZ)
// Weathering (buildings only, 0 elsewhere): mottled paint, dirt splashed up the base of
// the walls, rain streaks running down, peeling paint showing bare concrete, rust on the
// roofs. Worked out on a 5 cm world grid so it reads as pixels, like the floor.
uniform float grime = 0.0;
// Baked weathering (scripts/environment/grime_bake.gd): weather(c) = c * M + A, with M / 2
// in `grime_m` and A in `grime_a`, found through the mesh's second UV (in texels of an
// atlas `grime_atlas` wide and high). (0, 0) = not baked: weather() runs per pixel.
uniform sampler2D grime_m : filter_nearest, repeat_disable;
uniform sampler2D grime_a : filter_nearest, repeat_disable;
uniform vec2 grime_atlas = vec2(0.0);

#include "res://shaders/env_weather.gdshaderinc"

varying vec3 world_normal;
varying vec3 world_pos;
varying vec3 tint;
varying vec2 atlas_uv;

void vertex() {
	float sway = 1.0 - COLOR.a;
	if (sway > 0.001) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float t = sway_time;
		float w = sin(t * 2.3 + wp.x * 0.9 + wp.z * 0.4) + 0.5 * sin(t * 4.1 + wp.x * 2.1);
		VERTEX.x += w * sway * sway_amount;
		VERTEX.z += w * sway * sway_amount * 0.5;
	}
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = COLOR.rgb;
	atlas_uv = UV2;
}

void fragment() {
	// The renderer hands vertex and instance colours over already in linear light
	// (measured 2026-11-22: converting again crushed every dark colour to black).
	vec3 base = tint;
	// faces are drawn from both sides: light the side the camera sees
	vec3 n = normalize(world_normal);
	if (dot(n, CAMERA_POSITION_WORLD - world_pos) < 0.0) n = -n;
	float d = dot(n, normalize(light_dir));
	vec3 c;
	if (d > band_split.x) c = base * lit_band;
	else if (d > band_split.y) c = base * mid_band;
	else c = base * dark_band;
	if (grime > 0.5 && dot(base, vec3(0.333)) > 0.03) {   // not on dark glass
		if (grime_atlas.x > 0.5) {
			vec2 u = atlas_uv / grime_atlas;
			c = c * (textureLod(grime_m, u, 0.0).rgb * 2.0) + textureLod(grime_a, u, 0.0).rgb;
		} else {
			c = weather(c, n, world_pos);
		}
	}
	float out_d = length(max(abs(world_pos.xz) - court_half, vec2(0.0)));
	float k = fog.z * (1.0 - exp(-fog.y * max(out_d - fog.x, 0.0)));
	c = mix(c, fog_col, k);
	ALBEDO = c * gain;
}
