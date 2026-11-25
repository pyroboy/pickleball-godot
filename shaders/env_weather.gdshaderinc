// Weathering of the barangay buildings (visual only), shared by shaders/env_toon.gdshader
// (the per-pixel fallback) and shaders/env_grime_bake.gdshader (which bakes it into
// textures, scripts/environment/grime_bake.gd): mottled paint, dirt splashed up the base of
// the walls, rain streaks running down, peeling paint showing bare concrete, rust on the
// roofs. Worked out on a 5 cm world grid so it reads as pixels, like the floor.
// Every step is a per-channel "multiply and add" on the colour it is given and none of
// its choices depend on that colour, so weather(c) = c * M + A with M and A fixed per
// place: that is what the bake stores.
uniform vec3 grime_dirt : source_color = vec3(0.45, 0.36, 0.27);
uniform vec3 grime_bare : source_color = vec3(0.62, 0.6, 0.56);
uniform vec3 grime_rust : source_color = vec3(0.55, 0.32, 0.2);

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

vec3 weather(vec3 c, vec3 n, vec3 wp) {
	vec3 q = (floor(wp * 20.0) + 0.5) / 20.0;
	float cell = hash(floor(wp.xz * 20.0) + floor(wp.y * 20.0) * 17.0);
	if (abs(n.y) > 0.6) {
		// roofs and ledges: mottling and rust blooms
		float m = vnoise(q.xz * 1.3) + 0.5 * vnoise(q.xz * 4.0);
		if (m > 1.05) c = mix(c, grime_rust, 0.45);
		else if (m < 0.45) c *= 0.9;
		return c;
	}
	// walls: a 2D coordinate along the wall (u) and up it (v)
	float u = abs(n.x) > abs(n.z) ? q.z : q.x;
	float v = q.y;
	float m = vnoise(vec2(u, v) * 0.9) + 0.5 * vnoise(vec2(u, v) * 3.3);
	if (m > 1.1) c *= 0.86;                      // patchy, faded paint
	else if (m < 0.42) c = mix(c, c * 1.08, 0.6);
	// peeling paint: bare concrete with a darker rim
	float peel = vnoise(vec2(u, v) * 3.2 + 7.0) * vnoise(vec2(u, v) * 0.7 + 3.0);
	if (peel > 0.62) c = mix(c, grime_bare, 0.8);
	else if (peel > 0.58) c *= 0.84;
	// rain streaks running down from ledges and window sills
	float col = floor(u * 9.0);
	float streak = vnoise(vec2(col * 1.37, v * 0.7 + hash(vec2(col, 3.0)) * 9.0));
	if (hash(vec2(col, 1.0)) > 0.72 && streak > 0.55) c = mix(c, c * grime_dirt * 1.6, 0.35);
	// dirt splashed up from the ground
	float splash = 0.55 + 0.35 * vnoise(vec2(u * 2.0, 1.0));
	if (v < splash) c = mix(c, grime_dirt, clamp((splash - v) / splash, 0.0, 1.0) * (0.55 + 0.25 * cell));
	if (cell > 0.985) c *= 0.75;                 // specks
	return c;
}
