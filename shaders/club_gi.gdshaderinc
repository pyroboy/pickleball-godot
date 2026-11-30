// Club Court baked light (visual only; tools/bake_club_light.gd, set by club_court_world.gd):
// the hall's ray-traced light read back at a surface. The volume (0.5 m cells over the hall)
// holds the light arriving from each of the six axis directions (LED panels, sky through the
// windows, one bounce off the room) and the warm bounce off sunlit surfaces for each end of the
// match. A face reads the light from the directions it faces (an ambient cube), sampled a little
// in front of it. Stored relative: 0.5 = the floor's median. Off unless gi_on.x is 1.
//
// gi_on: x = 1 on, y = the sun side (-1: sun from -x, +1: from +x), z = how strongly the baked
// light shades (0 = flat, 1 = all of it), w = how much of the warm bounce to add.
uniform sampler3D gi_a : filter_linear, repeat_disable;     // +x, -x, +y, -y
uniform sampler3D gi_b : filter_linear, repeat_disable;     // +z, -z, bounce (sun -x), bounce (sun +x)
uniform vec4 gi_on = vec4(0.0);
uniform vec3 gi_min = vec3(-11.0, 0.0, -18.0);
uniform vec3 gi_size = vec3(22.0, 12.0, 36.0);
uniform vec3 gi_bounce_col : source_color = vec3(1.0, 0.78, 0.56);
uniform vec2 gi_range = vec2(0.5, 1.45);                     // the multiplier's floor and ceiling

// The light multiplier (rgb) for a face at p with normal n.
vec3 club_gi(vec3 p, vec3 n) {
	if (gi_on.x < 0.5) return vec3(1.0);
	vec3 q = clamp(p + n * 0.35, gi_min + 0.01, gi_min + gi_size - 0.01);
	vec3 uvw = (q - gi_min) / gi_size;
	vec4 a = texture(gi_a, uvw.xzy);   // texture width = x, height = z, depth = y
	vec4 b = texture(gi_b, uvw.xzy);
	vec3 n2 = n * n;
	float e = n2.x * (n.x > 0.0 ? a.r : a.g) + n2.y * (n.y > 0.0 ? a.b : a.a) + n2.z * (n.z > 0.0 ? b.r : b.g);
	float light = clamp(mix(1.0, e * 2.0, gi_on.z), gi_range.x, gi_range.y);
	float bounce = (gi_on.y < 0.0 ? b.b : b.a) * 2.0;
	return vec3(light) + gi_bounce_col * bounce * gi_on.w;
}
