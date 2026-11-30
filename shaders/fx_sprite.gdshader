// Effects sprites (visual only; scripts/fx/fx_sprites.gd, sheet assets/fx/fx_sheet.png drawn by
// tools/make_fx_sheet.py). One MultiMesh of quads; each instance's custom data is the UV rect of
// the frame it shows, its colour the tint. A sheet "core" texel (255) shows near white, an
// "edge" texel (128) the tint. Hard pixels: alpha cut, no blending, nearest filter. Billboard
// (camera-facing, keeping the instance's scale) unless `lie_flat` (decals lying on the court).
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_opaque, shadows_disabled;

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform bool lie_flat = false;

varying vec4 frame;

void vertex() {
	frame = INSTANCE_CUSTOM;
	if (!lie_flat) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
	}
}

void fragment() {
	vec4 t = texture(sheet, frame.xy + UV * frame.zw);
	if (t.a < 0.5 || COLOR.a < 0.02) discard;
	// Fading: an ordered 2x2 pattern drops texels as the alpha falls (pixel art, no blend).
	vec2 cellpx = floor(UV * vec2(textureSize(sheet, 0)) * frame.zw);
	float order = mod(cellpx.x, 2.0) * 0.5 + mod(cellpx.y, 2.0) * 0.25 + 0.125;
	if (COLOR.a < order) discard;
	ALBEDO = t.r > 0.75 ? mix(COLOR.rgb, vec3(1.0), 0.75) : COLOR.rgb;
}
