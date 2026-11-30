// Club Court hall (visual only; scripts/environment/club_court_world.gd): which points the
// afternoon sun reaches through the clerestory window band on the sun-side wall. A point is
// traced toward the sun to the wall's glass plane: lit if it lands inside the glass, off the
// mullions (every 1.5 m), the transom and the steel columns on the bay lines (every 6 m,
// off z = +-3). The edges soften with the trace length, like a real sun's penumbra (the
// sun is half a degree wide). Shared by the floor (sun patches), the toon props and walls,
// the light shafts and the dust so they all agree. Off (0) unless win_band.w is 1.
//
// win_band: x = the glass plane's x (signed: the sun side), y / z = bottom / top of the
// glass (m), w = 1 to switch it on.
uniform vec4 win_band = vec4(-10.95, 8.05, 10.55, 0.0);
uniform float win_half_len = 18.0;      // the band runs z = -18 .. 18
uniform float win_pane = 1.5;           // mullion spacing along z
uniform float win_mullion = 0.04;       // half a mullion's width
uniform float win_bay = 6.0;            // column spacing (bay lines at +-3, +-9, +-15)
uniform float win_column = 0.2;         // half a column's width

// Where the trace from p toward the sun meets the glass plane, and its length t (t <= 0: no hit).
vec3 club_sun_hit(vec3 p, vec3 to_sun, out float t) {
	t = abs(to_sun.x) > 0.001 ? (win_band.x - p.x) / to_sun.x : -1.0;
	return p + to_sun * t;
}

// The mullion / column / band-end pattern along the glass (z only), with the penumbra `soft`.
float club_sun_frames(float hz, float soft) {
	float m = abs(fract((hz + win_half_len) / win_pane + 0.5) - 0.5) * win_pane;   // to the nearest mullion
	float lit = smoothstep(win_mullion - soft, win_mullion + soft, m);
	float c = abs(fract((hz - win_bay * 0.5) / win_bay + 0.5) - 0.5) * win_bay;    // to the nearest column
	lit *= smoothstep(win_column - soft, win_column + soft, c);
	lit *= 1.0 - smoothstep(win_half_len - 0.45 - soft, win_half_len - 0.45 + soft, abs(hz));   // corner columns
	return lit;
}

// 0..1: how much direct sun reaches p (world space) through the window band.
float club_sun_lit(vec3 p, vec3 to_sun) {
	if (win_band.w < 0.5) return 0.0;
	float t;
	vec3 h = club_sun_hit(p, to_sun, t);
	if (t < 0.3) return 0.0;           // behind or on the window wall itself
	float soft = 0.012 + 0.0045 * t;
	float y = smoothstep(win_band.y - soft, win_band.y + soft, h.y) * (1.0 - smoothstep(win_band.z - soft, win_band.z + soft, h.y));
	float mid = (win_band.y + win_band.z) * 0.5;
	y *= smoothstep(0.03 - soft, 0.03 + soft, abs(h.y - mid));   // transom
	return y * club_sun_frames(h.z, soft);
}
