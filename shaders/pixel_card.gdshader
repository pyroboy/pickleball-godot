// 2.5D pixel card: the whole player is ONE mesh (one quad per body part, built by
// pixel_card_rig.gd) sampling a team atlas with exact UVs. Hard alpha cut (scissor,
// no blending), no lighting, no fog. Colours in the atlas are pre-compensated for
// the game's Filmic tonemap (see bake_pixel_cards.py); `gain` lets bright pixels
// reach full white.
//
// Per-actor accent: the team atlas and the other team's atlas differ only on the
// team-coloured pixels (shirt, sleeves, trim). Where they differ and the pixel is
// coloured (a white shirt on one team's atlas is red on the other's: it stays white), the
// pixel is re-tinted with `accent_color` keeping its shade, so one set of art gives partner
// and opponents their own look. accent_mix = 0 keeps the authored art untouched.
//
// Golden-hour sun (scripts/graphics/sun_light.gd, `shading` = 1 set by the rig): stepped,
// not smooth. The sun's direction is taken to screen space; each pixel looks a few atlas
// texels toward the sun and away from it along its own part's silhouette:
//   - 1 render pixel from the sun-side edge: thin warm rim (players only; never the ball),
//   - within SUN_BAND texels of the sun-side edge: lit band,
//   - within SHADE_BAND texels of the far edge: shade band tinted toward the shadow colour,
//   - everything else: the authored (calibrated) colour, unchanged.
// `to_sun` follows SunLight.version (the rig re-reads it when the sun turns at a change of ends).
// The material's next_pass (card_shadow.gdshader) draws the same mesh as the player's ground shadow.
// shading = 0 (the default, tools/calibrate_cards.gd) is the plain calibrated card. No TIME:
// nothing here changes while the game is paused. 4 extra texture reads per card pixel.
//
// Far tier: pixel_card_rig.gd swaps `atlas` / `atlas_other` / `atlas_px` to the profile's
// half-size far set; nothing changes here.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_opaque;

uniform sampler2D atlas : source_color, filter_nearest;
uniform sampler2D atlas_other : source_color, filter_nearest;
uniform vec2 atlas_px = vec2(640.0, 440.0);
uniform float gain = 1.0;
uniform float accent_mix = 0.0;
uniform vec3 accent_color : source_color = vec3(1.0);
uniform float team_ref_lum = 0.2;
uniform float flash = 0.0;   // 1 = card drawn white (hit flash, rally_moments.gd)
uniform float shading = 0.0;   // 1 = stepped golden-hour sun bands + rim
uniform vec3 to_sun = vec3(-0.809, 0.469, -0.354);   // world, unit (SunLight.to_sun())
// Atlas-space colours (before `gain`; screen ~ (218, 200, 160) warm light, cool violet shade).
uniform vec3 rim_color : source_color = vec3(0.51, 0.38, 0.27);
// Shade band: toward the one shadow colour (SunLight.SHADOW_COLOR #3b3a5c), hue only (its
// brightest channel kept), by shade_mix, then a little darker.
uniform vec3 shadow_color : source_color = vec3(0.231, 0.227, 0.361);
uniform float shade_mix = 0.32;
uniform float shade_dark = 0.94;
uniform float lit_boost = 1.14;
uniform float rim_mix = 0.7;
const float SUN_BAND = 2.0;
const float SHADE_BAND = 3.0;

vec3 accent(vec3 rgb, vec2 uv) {
	if (accent_mix > 0.5) {
		vec3 o = texture(atlas_other, uv).rgb;
		float hi = max(rgb.r, max(rgb.g, rgb.b));
		float sat = (hi - min(rgb.r, min(rgb.g, rgb.b))) / max(hi, 0.001);
		if (distance(rgb, o) > 0.02 && sat > 0.25) {
			float shade = dot(rgb, vec3(0.2126, 0.7152, 0.0722)) / team_ref_lum;
			rgb = accent_color * clamp(shade, 0.25, 1.0);
		}
	}
	return rgb;
}

void fragment() {
	vec2 uv = UV;
	vec4 c = texture(atlas, uv);
	if (c.a < 0.5) discard;
	vec3 rgb = accent(c.rgb, uv);
	if (shading > 0.5) {
		// Sun direction on screen, in the sign convention of this renderer's derivatives.
		vec3 sv = (VIEW_MATRIX * vec4(to_sun, 0.0)).xyz;
		vec2 s = vec2(sv.x * sign(dFdx(VERTEX.x) + 1e-9), sv.y * sign(dFdy(VERTEX.y) + 1e-9));
		if (dot(s, s) > 1e-6) {
			s = normalize(s);
			vec2 px_uv = dFdx(uv) * s.x + dFdy(uv) * s.y;   // one render pixel toward the sun, in UV
			vec2 tex_dir = px_uv * atlas_px;
			float tl = length(tex_dir);
			if (tl > 1e-6) {
				vec2 t_uv = tex_dir / tl / atlas_px;   // one atlas texel toward the sun, in UV
				bool rim = texture(atlas, uv + px_uv).a < 0.5;
				bool lit = texture(atlas, uv + t_uv * SUN_BAND).a < 0.5 || texture(atlas, uv + t_uv).a < 0.5;
				bool shade = texture(atlas, uv - t_uv * SHADE_BAND).a < 0.5;
				// Sun behind the drawn face (toward the camera's far side): the whole card leans to shade.
				float front = sv.z;
				if (rim) rgb = mix(rgb, rim_color, rim_mix);
				else if (lit) rgb = rgb * lit_boost;
				else if (shade || front < -0.35) rgb = rgb * mix(vec3(1.0), shadow_color / max(shadow_color.b, 1e-3), shade_mix) * shade_dark;
			}
		}
	}
	ALBEDO = mix(rgb * gain, vec3(1.0), flash);
}
