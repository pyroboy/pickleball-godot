shader_type spatial;
// Player cast shadow (visual only): the next_pass of a player's card material
// (pixel_card.gdshader), so it reuses that one dynamic mesh as drawn this frame, same
// vertices and UVs, no extra mesh build. Each world vertex is slid along the sun's light
// direction `light_dir` (= -SunLight.to_sun()) down to the court:
//     x' = x - h * (d.x / d.y), z' = z - h * (d.z / d.y), y' = shadow_y, h = y - ground_y
// so the shadow is the exact silhouette of the pose (feet touch it, jumps and dives lift off).
// The atlas alpha cut (nearest, discard) is the card's own: transparent padding never casts.
//
// One layer, never darker where shadows cross: every shadow pixel tests and writes the
// stencil (`stencil_mode`, value STENCIL_REF), so a pixel already darkened by any player's
// shadow this frame is skipped. Multiplies the ground (court lines stay visible) by
// lerp(1, shadow_color, opacity), and only by what the baked static shadows
// (shadow_mask.gd: texel = opacity there) have not already applied, so a player standing in
// a prop's shadow is not darker: output lerp(1,C,op) / lerp(1,C,mask) = the union by max.
// Opaque cards are already in the depth buffer (this pass is transparent), so the shadow
// never darkens a card in front of it. No TIME: nothing here changes while paused.
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mul, world_vertex_coords;
stencil_mode read, write, compare_not_equal, 64;

uniform sampler2D atlas : source_color, filter_nearest;
uniform vec3 light_dir = vec3(-0.46, -0.643, 0.613);   // world, unit, y < 0
uniform float ground_y = 0.075;    // court surface (Ball.FLOOR_Y)
uniform float shadow_y = 0.085;    // drawn this little above it
uniform vec3 shadow_color : source_color = vec3(0.231, 0.227, 0.361);
uniform float opacity = 0.4;
uniform float cast = 1.0;          // 0 = this player casts nothing (first person)
uniform sampler2D shadow_mask : filter_nearest, repeat_disable;
uniform bool has_mask = false;
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);   // world x, z of the min corner; size x, z

varying vec2 world_xz;

void vertex() {
	float k = (VERTEX.y - ground_y) / min(light_dir.y, -1e-3);
	VERTEX = vec3(VERTEX.x - k * light_dir.x, shadow_y, VERTEX.z - k * light_dir.z);
	world_xz = VERTEX.xz;
}

void fragment() {
	if (cast < 0.5 || texture(atlas, UV).a < 0.5) discard;
	float mask = 0.0;
	if (has_mask) {
		vec2 m = (world_xz - mask_rect.xy) / mask_rect.zw;
		if (all(greaterThanEqual(m, vec2(0.0))) && all(lessThanEqual(m, vec2(1.0)))) mask = texture(shadow_mask, m).r;
	}
	if (mask >= opacity - 0.002) discard;
	ALBEDO = mix(vec3(1.0), shadow_color, opacity) / mix(vec3(1.0), shadow_color, mask);
}
