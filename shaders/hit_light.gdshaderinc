// Hit light (visual only; driven by scripts/fx/hit_light.gd, docs/EFFECTS_PLAN.md shared core 1).
// A short flash of light from the point where a paddle meets the ball, falling on the player
// cards (pixel_card_body.gdshaderinc) and the Club Court floor (club_floor.gdshader). Never on
// the ball. One light at a time, three global uniforms (project.godot [shader_globals]):
//   hit_light_pos  = xyz world place, w radius (m)
//   hit_light_col  = rgb colour, a strength (0 = off: every function returns at once)
//   hit_light_hole = xy world x/z under the ball, z radius (m): the floor stays unlit there so
//                    the ball's shadow keeps its contrast
// Smooth fall-off (1 - d^2/r^2)^2, no stepped bands.

global uniform vec4 hit_light_pos;
global uniform vec4 hit_light_col;
global uniform vec4 hit_light_hole;

float hit_light_falloff(vec3 world, float radius) {
	vec3 d = world - hit_light_pos.xyz;
	float q = clamp(1.0 - dot(d, d) / max(radius * radius, 1e-4), 0.0, 1.0);
	return q * q;
}

// A camera-facing card: lit by distance, less when the light is behind the card (further from
// the camera than this pixel), so a hit behind a player does not light their front.
vec3 hit_light_card(vec3 rgb, vec3 view_pos, mat4 inv_view, mat4 view) {
	if (hit_light_col.a <= 0.0) return rgb;
	vec3 world = (inv_view * vec4(view_pos, 1.0)).xyz;
	float q = hit_light_falloff(world, hit_light_pos.w);
	if (q <= 0.0) return rgb;
	float light_z = (view * vec4(hit_light_pos.xyz, 1.0)).z;
	float front = mix(0.35, 1.0, smoothstep(-0.35, 0.25, light_z - view_pos.z));
	vec3 add = hit_light_col.rgb * (hit_light_col.a * q * front);
	return min(rgb * (vec3(1.0) + add * 0.9) + add * 0.12, vec3(1.0));
}

// The floor: a pool of light under the hit, and its reflection in the varnish (`gloss` = the
// floor's gloss x Fresnel at this pixel) as a streak toward the camera, like the LED rows.
vec3 hit_light_floor(vec3 c, vec3 wp, vec3 camera, float gloss) {
	if (hit_light_col.a <= 0.0) return c;
	float hole = smoothstep(hit_light_hole.z * 0.55, hit_light_hole.z, distance(wp.xz, hit_light_hole.xy));
	if (hole <= 0.0) return c;
	float q = hit_light_falloff(wp, hit_light_pos.w * 1.15);
	vec3 lit = c * (vec3(1.0) + hit_light_col.rgb * (hit_light_col.a * q * 0.75));
	vec3 v = normalize(camera - wp);
	vec3 r = vec3(-v.x, v.y, -v.z);
	float height = hit_light_pos.y - wp.y;
	if (r.y > 0.02 && height > 0.02) {
		float t = height / r.y;
		vec2 seen = wp.xz + r.xz * t;
		float blur = 0.06 + 0.035 * t;
		float spot = 1.0 - smoothstep(0.03, 0.03 + blur, distance(seen, hit_light_pos.xz));
		lit += hit_light_col.rgb * (hit_light_col.a * spot * gloss * 1.6);
	}
	return mix(c, lit, hole);
}
