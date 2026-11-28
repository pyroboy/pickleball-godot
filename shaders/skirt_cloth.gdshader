// A player's 3D miniskirt (scripts/graphics/skirt_cloth.gd), drawn into the pixel card stack.
// The cards are flat and sit at layer depths in front of or behind the chest's plane, not at
// their real depth: the bottom card is 1 to 3 mm behind the chest even when the hips sit 20 cm
// back. A skirt at its real depth would be behind the panty in every forward bend. So each
// vertex stays where it is on the screen and is slid along its line of sight to `over` metres in
// front of the given plane (plane_point, plane_z: pixel_card_rig.gd skirt_plane, between the
// waist and the bottom card, each frame); the skirt's own front-to-back depth is kept,
// squashed, so its near side covers its far side. Drawn: the near half's outside only (the far
// half is behind the body, the inside is never shown). One cloth colour; per vertex COLOR.r a
// tone (the waistband, the shadow just under each ruffle tier's edge), COLOR.g how wavy the row
// is (0 to 1 of RUFFLE_AMP), COLOR.b the tier's wave phase (half a wave per tier). UV.x is the
// drawn column round the skirt. UV2.x lifts a tier in front of the one it lies over (it would
// fight it for depth after the squash), UV2.y marks a tier's edge for its trim.
// Light (user, 2026-11-28: "improve how its lit ... looks good and natural"): as the cards, a
// face side-on to the sun shows the cloth's own colour, toward the sun it rises smoothly to the
// cards' lit tone, away from it it falls smoothly to their shade (the first skirt sat in shade
// from every side the sun did not face, and read grey-lilac beside the body). The ruffles are
// lit per pixel: the mesh's normals are the bell without its waves (skirt_cloth.gd shape_mesh),
// and the fragment tilts them by each wave's own slope, so a fold has a sunny side and a shaded
// side and a soft crease, at any mesh density (the waves were 4 vertices each: soft diamonds).
// No bands, no glow.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_opaque, skip_vertex_transform;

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
const float SHADE_AT = -0.6;               // facing away from the sun this much: full shade (side-on: the cloth's own colour)
const float LIT_AT = 0.75;                 // ... and toward it this much: the cards' lit tone
const float SKY = 0.05;                    // faces turned up catch this much more of the sky
const float LINING = 0.82;                 // the inside, in the skirt's own shade: a little darker again than full shade
// The ruffles (twins of skirt_cloth.gd WAVES, DC, RUFFLE_AMP; fold_shade is the crease's CPU twin).
const float WAVES = 12.0;
const float DC = 48.0;
const float RUFFLE_AMP = 0.016;
const float FOLD_DARK = 0.34;              // a crease at a tier's edge, whatever the sun (the sun adds the fold's sides)
const float CREASE_SHARP = 1.6;            // a crease narrower than the crest (cloth gathers into thin dark lines)
const float FOLD_TOP = 0.45;               // ... share of that where the tier starts
const float MAX_SLOPE = 1.2;               // a fold's steepest side (about 50 degrees off the bell)
varying vec3 world_at;
varying vec3 world_n;
varying float tone;
varying float trim;
varying float wavy;
varying float phase_at;
// Only the half of the skirt toward the camera is drawn (user, 2026-11-28: "make sure that the far
// end of the skirt isnt rendered"): the far half lay a squashed 1.5 mm behind the near one and
// its ruffles, turned toward the camera, fought it and the panty for depth (flicker).
uniform float lining = 0.0;
uniform vec3 hips_mid = vec3(0.0);         // world: the hips' middle (skirt_cloth.gd update)
const float FAR_CUT = -0.08;               // drawn up to a little past the sides (the silhouette)
varying vec3 from_mid;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	tone = COLOR.r;
	wavy = COLOR.g;
	phase_at = 6.2831853 * WAVES * UV.x / DC + 3.1415927 * round(COLOR.b * 2.0);
	trim = UV2.y;
	from_mid = world_at - hips_mid;
	vec3 seen = (VIEW_MATRIX * vec4(world_at, 1.0)).xyz;
	vec3 z_seen = normalize((VIEW_MATRIX * vec4(plane_z, 0.0)).xyz);
	vec3 point_seen = (VIEW_MATRIX * vec4(plane_point, 1.0)).xyz;
	float want = over + UV2.x + dot(world_at - plane_point, plane_z) * squash;
	float along = dot(seen, z_seen);
	// The eye is the origin: seen * t stays on this vertex's line of sight.
	if (abs(along) > 1e-5) seen *= (dot(point_seen, z_seen) + want) / along;
	VERTEX = seen;
	NORMAL = vec3(0.0, 0.0, 1.0);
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
	// The fold this pixel lies on: w 1 on a crest, -1 in a crease.
	float w = sin(phase_at);
	float strength = wavy >= 0.15 ? mix(FOLD_TOP, 1.0, wavy) : wavy * 2.0;
	float crease = FOLD_DARK * strength * pow(0.5 - 0.5 * w, CREASE_SHARP);
	vec3 rgb = (trim > hem_from ? hem : cloth) * tone * (1.0 - crease);
	vec3 shade_tint = mix(vec3(1.0), shadow_color / max(shadow_color.b, 1e-3), shade_mix) * shade_dark;
	if (!FRONT_FACING) {
		rgb = rgb * shade_tint * LINING;
		if (shading < 0.5) rgb = cloth * tone * LINING;
	} else if (shading > 0.5) {
		vec3 n = normalize(world_n);
		if (dot(n, CAMERA_POSITION_WORLD - world_at) < 0.0) n = -n;
		// Tilt the bell's normal by the wave's slope round the skirt (r = R + a sin(WAVES theta)).
		vec3 round_dir = cross(n, vec3(0.0, 1.0, 0.0));
		float rl = length(round_dir);
		if (rl > 1e-3) {
			float radius = max(length(from_mid.xz), 0.05);
			float slope = clamp(wavy * RUFFLE_AMP * cos(phase_at) * WAVES / radius, -MAX_SLOPE, MAX_SLOPE);
			n = normalize(n - round_dir / rl * slope);
		}
		float l = dot(n, to_sun);
		vec3 lit_rgb = rgb * lit_boost;
		vec3 shade_rgb = rgb * shade_tint;
		rgb = l >= 0.0 ? mix(rgb, lit_rgb, smoothstep(0.0, LIT_AT, l)) : mix(rgb, shade_rgb, smoothstep(0.0, -SHADE_AT, -l));
		rgb *= 1.0 + SKY * n.y;
	}
	ALBEDO = mix(min(rgb * gain, vec3(1.0)), vec3(1.0), flash);
	if (debug_parts > 0.5) ALBEDO = vec3(0.98, 0.45, 0.72);
}
