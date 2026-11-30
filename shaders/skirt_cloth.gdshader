// A player's 3D miniskirt (scripts/graphics/skirt_cloth.gd), drawn into the pixel card stack.
// The cards are flat and sit at layer depths in front of or behind the chest's plane, not at
// their real depth: the bottom card is 1 to 3 mm behind the chest even when the hips sit 20 cm
// back. A skirt at its real depth would be behind the panty in every forward bend. So each
// vertex stays where it is on the screen and is slid along its line of sight to `over` metres in
// front of the given plane (plane_point, plane_z: pixel_card_rig.gd skirt_plane, between the
// waist and the bottom card, each frame); the skirt's own front-to-back depth is kept,
// squashed, so its near side covers its far side. Drawn: the near half's outside only (the far
// half is behind the body, the inside is never shown). One cloth colour; per vertex COLOR.r a
// tone (the waistband), COLOR.g the folds' occlusion (skirt_cloth.gd _occlude, each frame from
// the bent mesh). UV.x is the
// drawn column round the skirt. UV2.x lifts a tier in front of the one it lies over (it would
// fight it for depth after the squash), UV2.y marks a tier's edge for its trim.
// Light (user, 2026-11-28: "improve how its lit ... looks good and natural"): as the cards, a
// face side-on to the sun shows the cloth's own colour, toward the sun it rises smoothly to the
// cards' lit tone, away from it it falls smoothly to their shade. Lit per pixel on the mesh's own
// normals: the ruffles bend the mesh (user: "dont bake textures or normals it should bend by
// mesh and have its own cast shadows"). Cast shadows: shadow_map is the skirt's own mesh seen
// from the sun this frame (skirt_cloth.gd shadow_map); cloth with cloth nearer the sun in front
// of it gets the full shade, with soft edges (four texels blended). No bands, no glow.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_opaque, skip_vertex_transform;
// The waist card and the skirt (user, 2026-11-28: "make sure the waist always renders on top of the
// skirt"; 2026-11-29, the Home hero close up: "the waist is drawing over the skirt"): the waist
// card reaches well down over the hips, so the whole skirt behind it lost its top to a slanted
// cut of skin. Now only a strip at the waistband (UV.y under BAND_UNDER: the drawn rows' index,
// 0 at the band, 1 at the yoke's middle row) stays at the skirt's plane, under the waist, so the
// waist still covers the skirt's top edge; the rest of the skirt writes the depth of the same
// screen point FRONT metres nearer, just in front of the waist card's layer (pixel_card_rig.gd
// LAYER_WAIST.y -0.004, LAYER_SKIRT -0.021) and still behind the near arm (LAYER_ARM_NEAR 0.02).
// Same pixels, only their depth: no extra vertices, a depth write on the skirt's own pixels.
const float BAND_UNDER = 0.3;
const float FRONT = 0.0203;

uniform vec3 cloth : source_color = vec3(0.2, 0.4, 0.8);
uniform vec3 hem : source_color = vec3(0.16, 0.32, 0.64);   // a tier edge's trim
uniform float gain = 1.0;
uniform float flash = 0.0;                 // 1 = drawn white (the cards' hit flash)
uniform float shading = 1.0;
uniform vec3 plane_point = vec3(0.0);      // world: a point of the skirt's plane (LAYER_SKIRT)
uniform vec3 plane_z = vec3(0.0, 0.0, 1.0);   // world, unit: that plane's normal, toward the camera
uniform float over = 0.0;                  // metres in front of the given plane (the rig gives the skirt's own, LAYER_SKIRT)
// The skirt's own depth kept, per metre: its near half's folds and tiers 0.2 to 0.6 mm apart,
// over a depth step of the 24-bit buffer for a far player (0.4 mm at 18 m, near plane 4 cm).
// The whole skirt stays inside the 15 mm between the panty card and the waist (pixel_card_rig.gd LAYER_SKIRT).
uniform float squash = 0.015;
uniform float hem_from = 0.86;             // UV2.y from which a tier edge's trim is drawn
uniform vec3 to_sun = vec3(-0.809, 0.469, -0.354);
uniform vec3 shadow_color : source_color = vec3(0.231, 0.227, 0.361);
uniform float shade_mix = 0.32;
uniform float shade_dark = 0.94;
uniform float lit_boost = 1.14;
uniform float debug_parts = 0.0;           // PICKLEBALL_CARD_DEBUG=parts: one flat colour (pink)
// The skirt's own shadow map (twins: skirt_cloth.gd SHADOW_*, shadow_at).
uniform sampler2D shadow_map : filter_nearest, repeat_disable;
uniform float shadow_on = 0.0;
uniform vec3 shadow_centre = vec3(0.0);
uniform vec3 shadow_x = vec3(1.0, 0.0, 0.0);
uniform vec3 shadow_y = vec3(0.0, 1.0, 0.0);
uniform vec3 shadow_z = vec3(0.0, 0.0, 1.0);   // toward the sun
const float SHADOW_SIZE = 64.0;
const float SHADOW_HALF = 0.36;
const float SHADOW_DEPTH = 0.5;
const float SHADOW_BIAS = 0.006;
const float SHADOW_OFFSET = 0.006;
const float SHADE_AT = -0.6;               // facing away from the sun this much: full shade (side-on: the cloth's own colour)
const float LIT_AT = 1.0;                  // ... and straight at it: the cards' lit tone (a gradient over the whole sunny side: the folds' sides differ)
const float SKY = 0.05;                    // faces turned up catch this much more of the sky
const float AO_DARK = 0.3;                 // a fully sunk point in the shade this much darker (half that in full sun)
const float LINING = 0.82;                 // the inside, in the skirt's own shade: a little darker again than full shade
varying vec3 world_at;
varying vec3 world_n;
varying float tone;
varying float trim;
varying float occl;
// Only the half of the skirt toward the camera is drawn (user, 2026-11-28: "make sure that the far
// end of the skirt isnt rendered"): the far half lay a squashed 1.5 mm behind the near one and
// its ruffles, turned toward the camera, fought it and the panty for depth (flicker).
uniform float lining = 0.0;
uniform vec3 hips_mid = vec3(0.0);         // world: the hips' middle (skirt_cloth.gd update)
const float FAR_CUT = -0.08;               // drawn up to a little past the sides (the silhouette)
varying vec3 from_mid;
varying vec2 zw_back;    // clip z, w at the skirt's plane (what is drawn: FRAGCOORD.z)
varying vec2 zw_front;   // ... and FRONT nearer along the same line of sight

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	tone = COLOR.r;
	occl = COLOR.g;
	trim = UV2.y;
	from_mid = world_at - hips_mid;
	vec3 seen = (VIEW_MATRIX * vec4(world_at, 1.0)).xyz;
	vec3 z_seen = normalize((VIEW_MATRIX * vec4(plane_z, 0.0)).xyz);
	vec3 point_seen = (VIEW_MATRIX * vec4(plane_point, 1.0)).xyz;
	float want = over + UV2.x + dot(world_at - plane_point, plane_z) * squash;
	float along = dot(seen, z_seen);
	// The eye is the origin: seen * t stays on this vertex's line of sight.
	vec3 front = seen;
	if (abs(along) > 1e-5) {
		front = seen * (dot(point_seen, z_seen) + want + FRONT) / along;
		seen *= (dot(point_seen, z_seen) + want) / along;
	}
	vec4 clip_back = PROJECTION_MATRIX * vec4(seen, 1.0);
	vec4 clip_front = PROJECTION_MATRIX * vec4(front, 1.0);
	zw_back = clip_back.zw;
	zw_front = clip_front.zw;
	VERTEX = seen;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// How much of world point p (cloth normal n) lies in the skirt's own shadow, 0 to 1.
// Twin: skirt_cloth.gd shadow_at.
float sun_shadow(vec3 p, vec3 n) {
	vec3 ns = dot(n, shadow_z) >= 0.0 ? n : -n;
	vec3 q = p + ns * SHADOW_OFFSET - shadow_centre;
	vec2 t = (vec2(dot(q, shadow_x), dot(q, shadow_y)) / (2.0 * SHADOW_HALF) + 0.5) * SHADOW_SIZE - 0.5;
	float depth = dot(q, shadow_z);
	ivec2 i0 = ivec2(floor(t));
	vec2 f = t - vec2(i0);
	float lit[4];
	for (int k = 0; k < 4; k++) {
		ivec2 ij = clamp(i0 + ivec2(k % 2, k / 2), ivec2(0), ivec2(int(SHADOW_SIZE) - 1));
		vec2 rg = texelFetch(shadow_map, ij, 0).rg;
		float qv = floor(rg.r * 255.0 + 0.5) * 256.0 + floor(rg.g * 255.0 + 0.5);
		float occ = qv / 65535.0 * 2.0 * SHADOW_DEPTH - SHADOW_DEPTH;
		lit[k] = (qv < 0.5 || depth >= occ - SHADOW_BIAS) ? 1.0 : 0.0;
	}
	return 1.0 - mix(mix(lit[0], lit[1], f.x), mix(lit[2], lit[3], f.x), f.y);
}

void fragment() {
	vec2 to_cam = (CAMERA_POSITION_WORLD - hips_mid).xz;
	vec2 out_xz = from_mid.xz;
	bool far_half = dot(to_cam, to_cam) > 0.01 && dot(out_xz, out_xz) > 1e-6 && dot(normalize(out_xz), normalize(to_cam)) < FAR_CUT;
	// Only the outside of the near half. The inside is never drawn (user, 2026-11-28: "the
	// inside of skirt shouldnt be rendered at all"): as a lining on the far half it filled the
	// opening seen from above, but it also showed as loose patches over the arms and the back
	// from high side views. `lining` = 1 draws it again (tools/skirt_bench.sh LINING=1, to compare).
	if (far_half ? (FRONT_FACING || lining < 0.5) : !FRONT_FACING) discard;
	vec3 rgb = (trim > hem_from ? hem : cloth) * tone;
	vec3 shade_tint = mix(vec3(1.0), shadow_color / max(shadow_color.b, 1e-3), shade_mix) * shade_dark;
	if (!FRONT_FACING) {
		rgb = rgb * shade_tint * LINING;
		if (shading < 0.5) rgb = cloth * tone * LINING;
	} else if (shading > 0.5) {
		vec3 n = normalize(world_n);
		if (dot(n, CAMERA_POSITION_WORLD - world_at) < 0.0) n = -n;
		float l = dot(n, to_sun);
		// In the skirt's own shadow: as a face turned fully from the sun.
		if (shadow_on > 0.5) l = mix(l, min(l, SHADE_AT), sun_shadow(world_at, n));
		vec3 lit_rgb = rgb * lit_boost;
		vec3 shade_rgb = rgb * shade_tint;
		float sunlit = smoothstep(0.0, LIT_AT, l);
		rgb = l >= 0.0 ? mix(rgb, lit_rgb, sunlit) : mix(rgb, shade_rgb, smoothstep(0.0, -SHADE_AT, -l));
		rgb *= 1.0 - AO_DARK * occl * (1.0 - 0.5 * sunlit);
		rgb *= 1.0 + SKY * n.y;
	}
	// Below the waistband strip: in front of the waist card (see BAND_UNDER).
	float lift_ndc = UV.y > BAND_UNDER ? zw_front.x / zw_front.y - zw_back.x / zw_back.y : 0.0;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DEPTH = FRAGCOORD.z + 0.5 * lift_ndc;   // OpenGL: depth = ndc z * 0.5 + 0.5
#else
	DEPTH = FRAGCOORD.z + lift_ndc;
#endif
	ALBEDO = mix(min(rgb * gain, vec3(1.0)), vec3(1.0), flash);
	if (debug_parts > 0.5) ALBEDO = vec3(0.98, 0.45, 0.72);
}
