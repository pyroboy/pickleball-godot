// Between-point pixel wipe (scripts/fast_point_transition.gd, Quick reset). The cover's
// COLOR.a is the wipe's progress (0 = court in full view, 1 = fully covered): chunky pixel
// blocks fill in along a diagonal sweep broken by an ordered 4x4 pattern, eased, and leave in
// the same order on the reveal. At progress 1 every block is drawn, so the reset behind it
// is never seen. Two close shades in a checker give the blocks a pixel-art texture.
shader_type canvas_item;

uniform float block_px = 18.0;     // screen pixels per block (set from the screen height)
uniform vec3 ink : source_color = vec3(0.035, 0.055, 0.085);
uniform vec3 ink_light : source_color = vec3(0.06, 0.09, 0.13);

float bayer4(vec2 c) {
	int x = int(mod(c.x, 4.0));
	int y = int(mod(c.y, 4.0));
	int i = x + y * 4;
	// 4x4 ordered dither matrix, row by row, /16
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	float p = clamp(COLOR.a, 0.0, 1.0);
	float e = p * p * (3.0 - 2.0 * p);
	vec2 cell = floor(FRAGCOORD.xy / block_px);
	float sweep = clamp(SCREEN_UV.x * 0.35 + (1.0 - SCREEN_UV.y) * 0.65, 0.0, 1.0);
	float threshold = sweep * 0.6 + bayer4(cell) * 0.4;
	if (p < 0.999 && threshold >= e) discard;
	bool alt = mod(cell.x + cell.y, 2.0) > 0.5;
	COLOR = vec4(alt ? ink_light : ink, 1.0);
}
