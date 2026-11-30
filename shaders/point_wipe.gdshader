// Between-point wipe (scripts/fast_point_transition.gd, Quick reset). The cover's COLOR.a is
// the wipe's progress (0 = court in full view, 1 = fully covered). A calm curtain: a deep
// navy pixel gradient (dithered bands, soft vignette) slides in from the left with a soft
// dithered leading edge that catches a little light, and on the reveal (`reveal`) carries on
// to the right, so the motion always goes one way. Small pixels (`px`, about the 3D view's
// pixel), no checker, nothing that flickers. At progress 1 every pixel is drawn, so the reset
// behind it is never seen.
shader_type canvas_item;

uniform float px = 6.0;            // screen pixels per wipe pixel (set from the screen height)
uniform bool reveal = false;
uniform vec3 top : source_color = vec3(0.085, 0.13, 0.19);
uniform vec3 bottom : source_color = vec3(0.03, 0.05, 0.08);
uniform vec3 edge : source_color = vec3(0.2, 0.3, 0.38);
const float BAND = 0.24;           // share of the screen the soft edge spans
const float BANDS = 14.0;          // gradient steps, dithered between

float bayer4(vec2 c) {
	int i = int(mod(c.x, 4.0)) + int(mod(c.y, 4.0)) * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	float p = clamp(COLOR.a, 0.0, 1.0);
	float e = p * p * (3.0 - 2.0 * p);
	vec2 cell = floor(FRAGCOORD.xy / px);
	float dither = bayer4(cell);
	vec2 uv = SCREEN_UV;
	float sweep = clamp(uv.x * 0.82 + (1.0 - uv.y) * 0.18, 0.0, 1.0);
	if (reveal) sweep = 1.0 - sweep;
	float d = (e * (1.0 + BAND) - sweep) / BAND;   // > 1 inside the curtain, 0..1 in its edge
	if (p < 0.999 && (d <= 0.0 || d < dither)) discard;
	// pixel gradient: BANDS steps top to bottom, dithered so the steps blend
	float g = floor(uv.y * BANDS + dither) / BANDS;
	vec3 c = mix(top, bottom, clamp(g, 0.0, 1.0));
	float v = distance(uv, vec2(0.5));
	c *= 1.0 - 0.28 * smoothstep(0.35, 0.85, v);
	if (p < 0.999) c = mix(c, edge, (1.0 - clamp(d, 0.0, 1.0)) * 0.55);
	COLOR = vec4(c, 1.0);
}
