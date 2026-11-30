extends SceneTree
## The 3D miniskirt (scripts/graphics/skirt_cloth.gd). Part 1, the cloth alone: it settles, stays
## out of the thighs in a stand, a lunge and a raised knee, does not stretch, repeats exactly, and
## only its outside faces are drawn. Part 2, in a match with every player in the Sunny look: each
## rig has a skirt that simulates, it is drawn in front of the bottom card and behind the near arm
## from eight camera angles, it covers the panty's cloth, it stops while paused and resets on a jump.
## Run: godot --headless --fixed-fps 60 --path . -s tools/skirt_cloth_tests.gd -- --mobile-runtime --autoplay --doubles --seed=1

var SkirtCloth: GDScript      # loaded in _initialize: these scripts name autoloads, which a -s script cannot at compile time
var PixelCardRig: GDScript
const META := "res://assets/pixel_cards/cards_meta.json"

var _fails := 0
var _checks := 0
var _game
var _frames := 0
var _stage := 0
var _steps_at_pause: Array = []
var _acc: Dictionary = {}          # _layers' totals over the moments sampled
var _samples: int = 0
var _sim_checks: Array = []     # [ok, label] taken at frame 240, reported with the rest

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _spec() -> Dictionary:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(META))
	return meta.profiles.sunny.skirt

func _legs(knee_right: Vector3) -> Array:
	return [[Vector3(-0.12, 1.04, 0.0), knee_right], [Vector3(0.12, 1.04, 0.0), Vector3(0.12, 0.61, 0.03)]]

## Slow motion (user, 2026-11-29: "the skirt is not updating well during slow motion, it lags
## behind frames"): at a quarter speed the cloth steps every 4th frame. Frames of 1/240 s of game
## time while the hips walk at 1.2 m/s and turn: the drawn waistband stays on the hips every frame
## and the hem moves every frame (drawn between steps), against the cloth drawn as last stepped.
## Also the C++ blend against the script's.
func _slow_motion(spec: Dictionary) -> void:
	var stride: int = SkirtCloth.DC + 1
	var results: Array = []
	for blended in [false, true]:
		var cloth = SkirtCloth.new()
		cloth.build(spec)
		var hips0 := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0))
		cloth.reset(hips0)
		cloth.shape_mesh(hips0)
		var band_local := Vector3.ZERO   # the drawn waistband's middle on the hips
		for c in SkirtCloth.DC: band_local += cloth.drawn()[c]
		band_local = hips0.affine_inverse() * (band_local / float(SkirtCloth.DC))
		var band_off: float = 0.0
		var moves: Array = []
		var was := Vector3.INF
		for f in 240:
			var t: float = float(f) / 240.0
			var hips := Transform3D(Basis(Vector3.UP, 0.6 * sin(TAU * t)), Vector3(1.2 * t, 1.0, 0.0))
			var legs: Array = _legs(Vector3(-0.12, 0.61, 0.03))
			for leg in legs:
				leg[0] += hips.origin - hips0.origin
				leg[1] += hips.origin - hips0.origin
			cloth.advance(hips, legs, 1.0 / 240.0)
			if blended: cloth.shape_shown(hips)
			else: cloth.shape_mesh(cloth._step_hips_b)   # as before: the cloth as last stepped, on the hips it stepped on
			var dv: PackedVector3Array = cloth.drawn()
			var band := Vector3.ZERO
			for c in SkirtCloth.DC: band += dv[c]
			band /= float(SkirtCloth.DC)
			if f > 30: band_off = maxf(band_off, band.distance_to(hips * band_local))
			var hem := Vector3.ZERO
			var last: int = (cloth.drawn_rows() - 1) * stride
			for c in SkirtCloth.DC: hem += dv[last + c]
			hem /= float(SkirtCloth.DC)
			if was.is_finite() and f > 30: moves.append(hem.distance_to(was))
			was = hem
		var still: int = 0
		for m in moves: if m < 0.0002: still += 1
		results.append([band_off, still, moves.size()])
		cloth.free()
	_check(results[1][0] < 0.002 and results[1][1] == 0 and results[0][1] > results[0][2] / 2,
		"slow motion (a quarter speed): the waistband stays on the hips (%.1f mm off, was %.1f) and the hem moves in every frame (%d of %d frames still, was %d)" % [results[1][0] * 1000.0, results[0][0] * 1000.0, results[1][1], results[1][2], results[0][1]])
	# The C++ blend against the script's, from the same cloth state.
	var nat = SkirtCloth.new()
	nat.build(spec)
	if nat._nat == null:
		nat.free()
		return
	var scr = SkirtCloth.new()
	scr.native_ok = false
	scr.build(spec)
	var h0 := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0))
	nat.reset(h0)
	for i in 20: nat.sim_step(Transform3D(Basis(Vector3.UP, 0.03 * i), Vector3(0.02 * i, 1.0, 0.0)), _legs(Vector3(-0.12, 0.61, 0.03)))
	scr._pts = nat.points()
	scr._prev = nat._nat.prev_points()
	var ha := Transform3D(Basis(Vector3.UP, 0.03 * 18), Vector3(0.02 * 18, 1.0, 0.0))
	var hb := Transform3D(Basis(Vector3.UP, 0.03 * 19), Vector3(0.02 * 19, 1.0, 0.0))
	var shown: Transform3D = ha.interpolate_with(hb, 0.5).translated(Vector3(0.01, 0.0, 0.0))
	nat.shape_blended(shown, ha, hb, 0.37)
	scr.shape_blended(shown, ha, hb, 0.37)
	var diff: float = 0.0
	var dn: PackedVector3Array = nat.drawn()
	var ds: PackedVector3Array = scr.drawn()
	for k in dn.size(): diff = maxf(diff, dn[k].distance_to(ds[k]))
	_check(dn.size() == ds.size() and diff < 0.0001, "the C++ blend between steps matches the script's (%.3f mm at most)" % (diff * 1000.0))
	nat.free()
	scr.free()

func _initialize() -> void:
	SkirtCloth = load("res://scripts/graphics/skirt_cloth.gd")
	PixelCardRig = load("res://scripts/graphics/pixel_card_rig.gd")
	var hips := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0))
	var spec: Dictionary = _spec()
	_check(spec.has("body") and float(spec.body.hip) > 0.1, "the meta carries Sunny's skirt and the body it hangs on")
	var poses := {"stand": Vector3(-0.12, 0.61, 0.03), "lunge": Vector3(-0.14, 0.86, 0.36), "raised knee": Vector3(-0.12, 1.06, 0.42)}
	for name in poses:
		var cloth = SkirtCloth.new()
		cloth.build(spec)
		cloth.reset(hips)
		var thighs: Array = _legs(poses[name])
		for i in 119: cloth.sim_step(hips, thighs)   # 2 s: the loose cloth (2026-11-28) swings on longer than the first one
		var before: PackedVector3Array = cloth.points().duplicate()
		cloth.sim_step(hips, thighs)
		var moved: float = 0.0
		for n in before.size(): moved = maxf(moved, before[n].distance_to(cloth.points()[n]))
		# A knee raised past the waistband: the petticoat and the thigh both hold the cloth there; it may shimmer under a tenth of a texel.
		_check(moved < (0.0025 if name == "raised knee" else 0.001), "%s: settled within 2 s (last step moved %.2f mm)" % [name, moved * 1000.0])
		# A thigh raised past the waistband cannot be cleared by cloth that does not stretch: there the length wins.
		# The legs push cloth out a share of the way each pass (skirt_cloth.gd PUSH_SHARE: all the way
		# at once made it flip and pop), so it rests a little in a leg: hidden, the skirt is drawn over the thigh cards.
		var deep_ok: float = 0.01 if name == "stand" else 0.035
		if name != "raised knee": _check(cloth.deepest_in_body(hips, thighs) < deep_ok, "%s: no point more than %.0f mm inside a thigh (deepest %.2f mm)" % [name, deep_ok * 1000.0, cloth.deepest_in_body(hips, thighs) * 1000.0])
		_check(cloth.worst_stretch() < 0.05, "%s: no segment stretched over 5%% (worst %.1f%%)" % [name, cloth.worst_stretch() * 100.0])
		# Never standing up: no free point above its own waistband.
		var band_y: float = cloth.points()[0].y
		var top: float = -INF
		for n in range(SkirtCloth.COLS, cloth.points().size()): top = maxf(top, cloth.points()[n].y)
		_check(top < band_y, "%s: no cloth above the waistband (highest point %.1f cm under it)" % [name, (band_y - top) * 100.0])
		if name == "lunge":
			# The cloth over the lunging thigh sits higher than the same columns over the standing leg.
			var pts: PackedVector3Array = cloth.points()
			var hem: int = (SkirtCloth.ROWS - 1) * SkirtCloth.COLS
			var lifted: float = -INF
			var hanging: float = INF
			for i in SkirtCloth.COLS:
				if pts[hem + i].x < -0.03: lifted = maxf(lifted, pts[hem + i].y)
				if pts[hem + i].x > 0.03: hanging = minf(hanging, pts[hem + i].y)
			_check(lifted > hanging + 0.03, "lunge: the hem rides up over that thigh (%.1f cm higher)" % [(lifted - hanging) * 100.0])
		cloth.free()
	var a = SkirtCloth.new()
	var b = SkirtCloth.new()
	for cloth in [a, b]:
		cloth.build(spec)
		cloth.reset(hips)
		for i in 90: cloth.sim_step(Transform3D(Basis(Vector3.UP, 0.01 * i), Vector3(0.02 * i, 1.0, 0.0)), _legs(Vector3(-0.12, 0.61, 0.03)))
	_check(a.points() == b.points(), "two runs of the same motion give the same cloth")
	_slow_motion(spec)
	# Only the outside is drawn: every triangle is clockwise seen from outside the ring.
	a.reset(hips)
	var inward: int = 0
	var pts: PackedVector3Array = a.points()
	for r in SkirtCloth.ROWS - 1:
		for i in SkirtCloth.COLS:
			var p0: Vector3 = pts[r * SkirtCloth.COLS + i]
			var p1: Vector3 = pts[r * SkirtCloth.COLS + (i + 1) % SkirtCloth.COLS]
			var p2: Vector3 = pts[(r + 1) * SkirtCloth.COLS + i]
			var p3: Vector3 = pts[(r + 1) * SkirtCloth.COLS + (i + 1) % SkirtCloth.COLS]
			var out: Vector3 = (p0 + p3) * 0.5 - Vector3(0.0, (p0.y + p3.y) * 0.5, 0.0)
			if (p1 - p0).cross(p2 - p0).dot(out) <= 0.0: inward += 1   # triangle (p0, p2, p1)
			if (p3 - p1).cross(p2 - p1).dot(out) <= 0.0: inward += 1   # triangle (p1, p2, p3)
	_check(inward == 0, "every triangle faces out of the ring (%d face in)" % inward)
	# The drawn mesh: ruffle tiers, normals out of the ring, wavy edges, tiers over the ones below.
	a.shape_mesh(hips)
	var dv: PackedVector3Array = a.drawn()
	var dn: PackedVector3Array = a.drawn_normals()
	var stride: int = SkirtCloth.DC + 1
	_check(int(spec.get("ruffles", 0)) == 2 and a.drawn_rows() == 2 + 3 * 2, "Sunny's skirt has two ruffle tiers (%d drawn rows)" % a.drawn_rows())
	var facing_in: int = 0
	var outer_rows: int = 0
	for d in a.drawn_rows():
		var row: Dictionary = a._rows[d]
		if d > 0 and float(row.out) == 0.0 and bool(a._rows[d - 1].edge): continue   # tucked under a tier: faces down and in
		outer_rows += 1
		for c in SkirtCloth.DC:
			var radial: Vector3 = dv[d * stride + c] - hips.origin
			radial.y = 0.0
			if dn[d * stride + c].dot(radial) <= 0.0: facing_in += 1
	_check(facing_in == 0, "every drawn normal on the outside faces out (%d of %d rows' points face in)" % [facing_in, outer_rows])
	for d in a.drawn_rows():
		if not bool(a._rows[d].edge): continue
		# A crest against the troughs half a wave either side (the skirt's own oval cancels out).
		var wave: float = 0.0
		var half: int = SkirtCloth.DC / SkirtCloth.WAVES / 2
		for c in SkirtCloth.DC:
			var r_at := func(k: int) -> float:
				var v: Vector3 = dv[d * stride + posmod(k, SkirtCloth.DC)] - hips.origin
				return Vector2(v.x, v.z).length()
			wave = maxf(wave, r_at.call(c) - 0.5 * (r_at.call(c - half) + r_at.call(c + half)))
		_check(wave > 0.012, "tier edge (row %d) waves in and out by %.1f cm" % [d, wave * 100.0])
	# The ruffles bend the mesh and its normals (user, 2026-11-28: "dont bake textures or normals
	# it should bend by mesh"): along a tier's edge the normals swing either way off the radial.
	var swing: float = 0.0
	var edge_d: int = a.drawn_rows() - 1
	for c in SkirtCloth.DC:
		var radial: Vector3 = dv[edge_d * stride + c] - hips.origin
		radial.y = 0.0
		var nn: Vector3 = dn[edge_d * stride + c]
		nn.y = 0.0
		swing = maxf(swing, rad_to_deg(radial.angle_to(nn)))
	_check(swing > 25.0, "the hem's normals follow its folds: up to %.0f degrees off the radial" % swing)
	# ... and so does the occlusion: deep in the hem's dips, none on its crests.
	var occ: PackedFloat32Array = a.occlusion()
	var occ_max: float = 0.0
	var occ_crest: float = 0.0
	for c in SkirtCloth.DC:
		var o: float = occ[edge_d * stride + c]
		occ_max = maxf(occ_max, o)
		if SkirtCloth.ruffle(float(c), int(a._rows[edge_d].tier)).z > 0.9: occ_crest = maxf(occ_crest, o)
	_check(occ_max > 0.5 and occ_crest < 0.05, "the hem's dips are occluded (up to %.2f), its crests not (%.2f)" % [occ_max, occ_crest])
	# Its own cast shadows: the band of shadow under the upper tier's edge on the lower tier,
	# measured down from that edge, in the game's sun (40 degrees: sun_light.gd ELEVATION_DEG) and a steep one (68), both from
	# the front; the upper tier's edge itself in the sun.
	var fwd: Vector3 = hips.basis.z
	var lower_top: int = -1
	for d in a.drawn_rows():
		if int(a._rows[d].tier) == 1 and lower_top < 0: lower_top = d
	var bands: Array = []
	var edge_lit: int = 0
	var facing: int = 0
	for up_k in [tan(deg_to_rad(40.0)), 2.5]:
		var sun: Vector3 = (fwd + Vector3.UP * up_k).normalized()
		a.shadow_map(SkirtCloth.shadow_axes(hips.origin, sun))
		var band: float = 0.0
		facing = 0
		edge_lit = 0
		for c in SkirtCloth.DC:
			var edge_p: Vector3 = dv[(lower_top - 1) * stride + c]
			if (edge_p - hips.origin).dot(fwd) < 0.08: continue
			facing += 1
			if a.shadow_at(edge_p, dn[(lower_top - 1) * stride + c]) < 0.5: edge_lit += 1
			var reach: float = 0.0
			for k in 21:   # down the lower tier: its top, middle and edge rows
				var f: float = float(k) / 10.0
				var d0: int = lower_top + mini(int(f), 1)
				var ff: float = f - float(mini(int(f), 1))
				var p: Vector3 = dv[d0 * stride + c].lerp(dv[(d0 + 1) * stride + c], ff)
				var nrm: Vector3 = dn[d0 * stride + c].lerp(dn[(d0 + 1) * stride + c], ff)
				if a.shadow_at(p, nrm) < 0.5: break
				reach = edge_p.y - p.y
			band += reach
		bands.append(band / maxf(float(facing), 1.0))
	_check(facing > 6 and edge_lit >= facing * 0.7 and bands[0] > 0.004 and bands[1] > bands[0] + 0.005,
		"cast shadows: the upper tier shades the lower one %.1f cm down from its edge in the game's sun, %.1f cm in a steep one (the edge lit in %d of %d columns)" % [bands[0] * 100.0, bands[1] * 100.0, edge_lit, facing])
	var sun: Vector3 = (fwd + Vector3.UP * 2.5).normalized()
	if ClassDB.class_exists("PickleSkirt") and NativeMath.lib() != null:
		var twin_s = SkirtCloth.new()
		twin_s.native_ok = false
		twin_s.build(spec)
		twin_s._pts = a.points()
		twin_s.shape_mesh(hips)
		var axes: Array = SkirtCloth.shadow_axes(hips.origin, sun)
		var m_nat: PackedByteArray = a.shadow_map(axes)
		var m_scr: PackedByteArray = twin_s.shadow_map(axes)
		var differ: int = 0
		var worst: int = 0
		for k in m_nat.size() / 2:
			var qa: int = (m_nat[k * 2] << 8) | m_nat[k * 2 + 1]
			var qb: int = (m_scr[k * 2] << 8) | m_scr[k * 2 + 1]
			if (qa == 0) != (qb == 0): differ += 1
			elif qa != 0: worst = maxi(worst, absi(qa - qb))
		var occ_n: PackedFloat32Array = a.occlusion()
		var occ_s: PackedFloat32Array = twin_s.occlusion()
		var occ_diff: float = 0.0
		for k in occ_n.size(): occ_diff = maxf(occ_diff, absf(occ_n[k] - occ_s[k]))
		_check(occ_diff <= 2.0 / 255.0, "the C++ fold occlusion matches the script's (%.3f at most)" % occ_diff)
		var dv_n: PackedVector3Array = a.drawn()
		var dv_s: PackedVector3Array = twin_s.drawn()
		var v_diff: float = 0.0
		for k in dv_n.size(): v_diff = maxf(v_diff, dv_n[k].distance_to(dv_s[k]))
		_check(dv_n.size() == dv_s.size() and v_diff < 0.0001, "the C++ drawn mesh (folds and uneven hem) matches the script's (%.3f mm at most)" % (v_diff * 1000.0))
		_check(differ <= 4 and worst <= 4, "the C++ shadow map matches the script's (%d texels covered differently, depths within %.3f mm)" % [differ, float(worst) / 65535.0 * 2.0 * SkirtCloth.SHADOW_DEPTH * 1000.0])
		twin_s.free()
	# Gathered cloth (user, 2026-11-28: "make the ruffles realistic"): folds of uneven width and
	# depth, each tier its own, seamless at the back.
	var widths: Array = []
	var depths: Array = []
	var crests: Array = [[], []]
	for k in 2:
		var prev_u: float = -1.0
		for i in 960:
			var u: float = float(i) * SkirtCloth.DC / 960.0
			var r0: Vector4 = SkirtCloth.ruffle(u, k)
			var r1: Vector4 = SkirtCloth.ruffle(u + SkirtCloth.DC / 960.0, k)
			if r0.y > 0.0 and r1.y <= 0.0:
				crests[k].append(u)
				if k == 0: depths.append(r0.x)
				if prev_u >= 0.0 and k == 0: widths.append(u - prev_u)
				prev_u = u
	var seam: float = absf(SkirtCloth.ruffle(0.0, 0).x - SkirtCloth.ruffle(float(SkirtCloth.DC), 0).x)
	var lined_up: int = 0
	for u in crests[0]:
		for v in crests[1]: if absf(u - v) < 0.5: lined_up += 1
	_check(crests[0].size() == SkirtCloth.FOLD_COUNTS[0] and crests[1].size() == SkirtCloth.FOLD_COUNTS[1] and widths.max() > 1.5 * widths.min() and depths.max() > 2.5 * depths.min() and seam < 1e-4 and lined_up <= 2,
		"uneven folds (user, 2026-11-29: \"too uniform\"): %d and %d a tier, widths %.1f to %.1f columns, crests %.2f to %.2f, %d of the tiers' crests line up, seam %.5f" % [crests[0].size(), crests[1].size(), widths.min(), widths.max(), depths.min(), depths.max(), lined_up, seam])
	# ... and the hem line is not level (no star of petals): it rises and falls round the skirt on its own.
	var hem_lo: float = 1.0
	var hem_hi: float = 0.0
	var crest_drops: Array = []
	for c in SkirtCloth.DC:
		var h: float = SkirtCloth.hem_drop(float(c), 1)
		hem_lo = minf(hem_lo, h)
		hem_hi = maxf(hem_hi, h)
		if SkirtCloth.ruffle(float(c), 1).z > 0.8: crest_drops.append(h)
	_check(hem_hi - hem_lo > 0.006 and hem_hi < 0.02 and crest_drops.max() - crest_drops.min() > 0.003,
		"the hem hangs unevenly: %.1f to %.1f mm lower round the skirt, its crests %.1f mm apart" % [hem_lo * 1000.0, hem_hi * 1000.0, (crest_drops.max() - crest_drops.min()) * 1000.0])
	_check(a.lift_of(0) > a.lift_of(dv.size() - 1), "the upper tier is drawn in front of the lower one (%.1f mm)" % [(a.lift_of(0) - a.lift_of(dv.size() - 1)) * 1000.0])
	# A strong stroke: the hips whip 100 degrees in 0.15 s and come back. The hem opens and lifts
	# (user, 2026-11-28: the panty seen under the skirt on strong shots, the hem opening on fast turns).
	a.reset(hips)
	var o: Vector3 = hips.origin
	var hem_i: int = (SkirtCloth.ROWS - 1) * SkirtCloth.COLS
	var whip_legs := func(bs: Basis) -> Array: return [[o + bs * Vector3(-0.12, 0.04, 0.0), o + bs * Vector3(-0.12, -0.39, 0.03)], [o + bs * Vector3(0.12, 0.04, 0.0), o + bs * Vector3(0.12, -0.39, 0.03)]]
	var hem_at := func(bs: Basis) -> Vector2:   # the hem's average (radius, lift) in the hips' frame, metres
		var inv := Transform3D(bs, o).affine_inverse()
		var r := 0.0
		var up_m := 0.0
		for k in SkirtCloth.COLS:
			var l: Vector3 = inv * a.points()[hem_i + k]
			r += Vector2(l.x, l.z).length() / float(SkirtCloth.COLS)
			up_m += (l.y - a._rest[hem_i + k].y) / float(SkirtCloth.COLS)
		return Vector2(r, up_m)
	for i in 120: a.sim_step(hips, whip_legs.call(Basis.IDENTITY))
	var still_hem: Vector2 = hem_at.call(Basis.IDENTITY)
	var most := Vector2.ZERO
	var peak_at: int = 0
	var lifts := PackedFloat32Array()
	for i in 120:
		var t: float = i / 60.0
		var deg: float = 100.0 * smoothstep(0.0, 0.15, t) if t < 0.25 else 100.0 * (1.0 - smoothstep(0.25, 0.6, t))
		var turn := Basis(Vector3.UP, deg_to_rad(deg))
		a.sim_step(Transform3D(turn, o), whip_legs.call(turn))
		var now: Vector2 = hem_at.call(turn)
		if now.y > most.y: peak_at = i
		most = Vector2(maxf(most.x, now.x), maxf(most.y, now.y))
		lifts.append(now.y - still_hem.y)
	_check(most.x > still_hem.x * 1.25 and most.y - still_hem.y > 0.10, "a strong stroke opens the hem %.0f%% and lifts it %.0f cm" % [100.0 * (most.x / still_hem.x - 1.0), (most.y - still_hem.y) * 100.0])
	# Eased, on air: it does not snap up and drop (user, 2026-11-28: "the lift and drop is too instant").
	var down_at: int = lifts.size()
	for i in range(peak_at, lifts.size()):
		if lifts[i] < lifts[peak_at] * 0.25:
			down_at = i
			break
	_check(peak_at >= 15 and down_at - peak_at >= 27 and down_at < lifts.size(), "... the lift peaks %.2f s into the stroke and sinks back over %.2f s (it was 0.22 and 0.17 s)" % [peak_at / 60.0, (down_at - peak_at) / 60.0])
	# A run, then a stop: the loose cloth still comes to rest.
	a.reset(hips)
	for i in 40: a.sim_step(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.05 * i)), _legs(Vector3(-0.12, 0.61, 0.03)))
	var stop := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.05 * 39))
	var hem0: int = (SkirtCloth.ROWS - 1) * SkirtCloth.COLS
	for i in 120: a.sim_step(stop, [[stop.origin + Vector3(-0.12, 0.04, 0.0), stop.origin + Vector3(-0.12, -0.39, 0.03)], [stop.origin + Vector3(0.12, 0.04, 0.0), stop.origin + Vector3(0.12, -0.39, 0.03)]])
	var before: PackedVector3Array = a.points().duplicate()
	a.sim_step(stop, [[stop.origin + Vector3(-0.12, 0.04, 0.0), stop.origin + Vector3(-0.12, -0.39, 0.03)], [stop.origin + Vector3(0.12, 0.04, 0.0), stop.origin + Vector3(0.12, -0.39, 0.03)]])
	var still: float = 0.0
	for n in before.size(): still = maxf(still, before[n].distance_to(a.points()[n]))
	# Loose: a quick quarter turn of the hips leaves the hem behind and it swishes on after it.
	# Between the first, stiffer cloth (41 degrees, 0.67 s) and the loosest (53, 1.08: user, 2026-11-28 "its too loose").
	a.reset(hips)
	var lag: float = 0.0
	var swish: int = 0
	for i in 240:
		var turned := Transform3D(Basis(Vector3.UP, PI * 0.5 * clampf(i / 12.0, 0.0, 1.0)), hips.origin)
		var legs: Array = [[turned * Vector3(-0.12, 0.04, 0.0), turned * Vector3(-0.12, -0.39, 0.03)], [turned * Vector3(0.12, 0.04, 0.0), turned * Vector3(0.12, -0.39, 0.03)]]
		var was: PackedVector3Array = a.points().duplicate()
		a.sim_step(turned, legs)
		var step_m: float = 0.0
		var behind: float = 0.0
		for c in SkirtCloth.COLS:
			step_m = maxf(step_m, was[hem0 + c].distance_to(a.points()[hem0 + c]))
			var want: Vector3 = turned * a._rest[hem0 + c] - hips.origin
			var have: Vector3 = a.points()[hem0 + c] - hips.origin
			behind += Vector2(want.x, want.z).angle_to(Vector2(have.x, have.z)) / float(SkirtCloth.COLS)
		lag = maxf(lag, absf(behind))
		if i > 12 and step_m > 0.0015: swish = i - 12
	# Since the cloth rests on the legs without a hold (2026-11-28 bench work), turning legs carry it: about 20 degrees.
	_check(rad_to_deg(lag) > 15.0 and rad_to_deg(lag) < 50.0 and swish > 20 and swish < 130, "a quarter turn: the hem lags %.0f degrees and swishes on %.2f s after it" % [rad_to_deg(lag), swish / 60.0])
	_check(still < 0.002, "after a 3 m/s run stops, the cloth is still within 2 s (last step moved %.2f mm)" % (still * 1000.0))
	a.free()
	b.free()
	_game = load("res://scenes/game.tscn").instantiate()
	_game.ready.connect(func():
		for q in _game.get_players(): q.set_meta("look_id", "sunny"))
	root.add_child.call_deferred(_game)

func _rigs() -> Array:
	var out: Array = []
	for q in _game.get_players():
		var rig: Node = q.get_parent().get_node_or_null("PixelCards_%d" % q.get_instance_id())
		if rig != null: out.append([q, rig])
	return out

func _process(_delta: float) -> bool:
	if _game == null or not _game.is_inside_tree(): return false
	if current_scene != _game: current_scene = _game
	_frames += 1
	if _stage == 0 and _frames == 240:
		var pairs: Array = _rigs()
		var with_skirt: int = 0
		var right: int = 0
		var near: int = 0
		var cam_at: Vector3 = root.get_viewport().get_camera_3d().global_position
		for pair in pairs:
			var skirt = pair[1].get("_skirt")
			if skirt == null: continue
			with_skirt += 1
			var in_range: bool = cam_at.distance_to(pair[1]._pos(pair[1]._hips_node)) < skirt.sim_range() - 1.0
			var out_range: bool = cam_at.distance_to(pair[1]._pos(pair[1]._hips_node)) > skirt.sim_range() + 1.0
			if in_range: near += 1
			if (in_range and int(skirt.steps_run) > 60) or (out_range and int(skirt.steps_run) == 0) or not (in_range or out_range): right += 1
		_sim_checks.append([pairs.size() >= 2 and with_skirt == pairs.size(), "every Sunny rig has a skirt (%d of %d)" % [with_skirt, pairs.size()] ])
		_sim_checks.append([right == with_skirt and near >= 1, "skirts in range simulate (%.0f m: the whole court with the C++ cloth), far ones keep their rest shape (%d of %d as expected, %d in range)" % [pairs[0][1]._skirt.sim_range(), right, with_skirt, near] ])
	if _stage == 0 and _frames >= 240 and _frames < 840 and _frames % 60 == 0:
		_layers(_rigs(), false)   # the panty's cover at 10 moments of play, 1 s apart
	if _stage == 0 and _frames >= 840:
		_stage = 1
		var pairs: Array = _rigs()
		for line in _sim_checks: _check(line[0], line[1])
		_layers(pairs, true)
		# White: the cloth as the cards' tone map shows it (card_tonemap_lut.json, top 218 of 255).
		var lut: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pixel_cards/card_tonemap_lut.json"))
		var cloth: Color = pairs[0][1]._skirt._mat.get_shader_parameter("cloth")
		var shown := func(atlas: float) -> int:
			var i: int = clampi(roundi(atlas * 255.0), 0, 255)
			var k: int = 0
			while k < 255 and int(lut.atlas[k]) < i: k += 1
			return int(lut.screen[k])
		var lo_ch: float = minf(cloth.r, minf(cloth.g, cloth.b))
		_check(shown.call(lo_ch) >= 208 and absf(cloth.r - cloth.b) < 0.02, "the skirt shows white: %d of the cards' top 218 (lit %d, full shade %d)" % [shown.call(lo_ch), shown.call(lo_ch * 1.14), shown.call(lo_ch * 0.94 * 0.9 * 0.88)])
		paused = true
		_steps_at_pause.clear()
		for pair in pairs: _steps_at_pause.append(int(pair[1]._skirt.steps_run))
		_frames = 0
	elif _stage == 1 and _frames >= 30:
		_stage = 2
		var pairs: Array = _rigs()
		var same: bool = true
		for i in pairs.size(): same = same and int(pairs[i][1]._skirt.steps_run) == int(_steps_at_pause[i])
		_check(same, "no cloth steps while paused")
		paused = false
		# A jump of the hips: the cloth is put back at rest on them, not dragged across the court.
		var q = pairs[0][0]
		var rig = pairs[0][1]
		q.global_position += Vector3(2.0, 0.0, 0.0)
		q.reset_physics_interpolation()
		_frames = 0
	elif _stage == 2 and _frames >= 3:
		_stage = 3
		var pair: Array = _rigs()[0]
		var skirt = pair[1]._skirt
		var hips: Vector3 = pair[1]._pos(pair[1]._hips_node)
		var far: float = 0.0
		for p in skirt.points(): far = maxf(far, p.distance_to(hips))
		_check(far < 0.45, "after a 2 m jump the cloth is on the hips (farthest point %.2f m)" % far)
		print("%d checks, %d failed" % [_checks, _fails])
		quit(1 if _fails > 0 else 0)
	return false

static func _in_tri(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1: float = (p - b).cross(a - b)
	var d2: float = (p - c).cross(b - c)
	var d3: float = (p - a).cross(c - a)
	return not ((d1 < 0.0 or d2 < 0.0 or d3 < 0.0) and (d1 > 0.0 or d2 > 0.0 or d3 > 0.0))

## The shader's slide, in numbers: where each skirt vertex ends up for a camera, against the
## bottom card's plane and the layers round it; and whether the skirt covers the panty's cloth.
## Called at several moments of the match (`report` false) and once more to check the totals.
func _layers(pairs: Array, report: bool) -> void:
	var q = pairs[0][0]
	var rig = pairs[0][1]
	var skirt = rig._skirt
	var grid: Dictionary = rig._grid
	var s: float = float(grid.meters_per_texel)
	var info: Dictionary = grid.parts.shorts
	var cell := Vector2i(int(grid.cell[0]), int(grid.cell[1]))
	var img: Image = PixelCardRig._atlas_cache[rig._skirt_tex].img
	var centre: Vector3 = rig._pos(rig._hips_node)
	var torso: Vector3 = rig._xf(rig._torso_node).origin
	var worst_front: float = _acc.get("worst_front", INF)
	var worst_arm: float = _acc.get("worst_arm", -INF)
	var uncovered: int = _acc.get("uncovered", 0)
	var cloth_texels: int = _acc.get("cloth_texels", 0)
	var showing: int = _acc.get("showing", 0)      # panty texels under the skirt's near waistband that no drawn skirt triangle covers
	var under: int = _acc.get("under", 0)
	var under_hem: int = _acc.get("under_hem", 0)    # ... of them below the near hem's line (seen up from under the skirt)
	var showing_high: int = _acc.get("showing_high", 0) # ... of them from the match camera's height
	var on_hem: int = _acc.get("on_hem", 0)       # ... of them within a texel of the hem line
	var under_high: int = _acc.get("under_high", 0)
	var worst_view: String = _acc.get("worst_view", "")
	var worst_view_n: int = _acc.get("worst_view_n", -1)
	for view in 16:
		var step: int = view % 8
		var high: bool = view >= 8   # the match camera's height (about 42 degrees down), then a low one
		var dir := Vector3(sin(TAU * step / 8.0), 0.0, cos(TAU * step / 8.0))
		var cam: Vector3 = centre + dir * (5.5 if not high else 5.0) + Vector3.UP * (1.3 if not high else 4.5)
		var plane: Array = rig.brief_plane(cam)
		var point: Vector3 = plane[0]
		var z: Vector3 = plane[1]
		var own: Vector3 = rig.skirt_plane(cam)[0]
		var up: Vector3 = (Vector3.UP - z * z.y).normalized()
		var across: Vector3 = up.cross(z).normalized()
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var slid: Array = []
		var verts: PackedVector3Array = skirt.drawn()
		var squash: float = skirt.SQUASH
		var to_cam := Vector2(cam.x - centre.x, cam.z - centre.z).normalized()
		for n in verts.size():
			var w: Vector3 = verts[n]
			var want: float = skirt.lift_of(n) + (w - own).dot(z) * squash
			var t: float = ((own - cam).dot(z) + want) / (w - cam).dot(z)
			var at: Vector3 = cam + (w - cam) * t
			# Depth only for the near half (the far half is not drawn: the shader's FAR_CUT); the
			# outline below is the whole ring's, its far rim the top of the opening (the waist covers it).
			if Vector2(w.x - centre.x, w.z - centre.z).normalized().dot(to_cam) >= -0.08:
				worst_front = minf(worst_front, (at - point).dot(z))
				worst_arm = maxf(worst_arm, (at - torso).dot(z))   # as the rig layers a card at hip height: along this plane's own line of sight (the waist and the near arm are placed so)
			var flat := Vector2((at - point).dot(across), (at - point).dot(up))
			slid.append(flat)
			lo = Vector2(minf(lo.x, flat.x), minf(lo.y, flat.y))
			hi = Vector2(maxf(hi.x, flat.x), maxf(hi.y, flat.y))
		# The drawn triangles of the near half, flat, and the near waistband's line.
		var stride: int = SkirtCloth.DC + 1
		var near_v := PackedByteArray()
		near_v.resize(verts.size())
		for n in verts.size(): near_v[n] = 1 if Vector2(verts[n].x - centre.x, verts[n].z - centre.z).normalized().dot(to_cam) >= -0.08 else 0
		var tris: Array = []
		for d in skirt.drawn_rows() - 1:
			for i in SkirtCloth.DC:
				var a_n: int = d * stride + i
				for tri in [[a_n, a_n + stride, a_n + 1], [a_n + 1, a_n + stride, a_n + stride + 1]]:
					if near_v[tri[0]] == 1 and near_v[tri[1]] == 1 and near_v[tri[2]] == 1: tris.append([slid[tri[0]], slid[tri[1]], slid[tri[2]]])
		var rim: Array = []
		for i in SkirtCloth.DC:
			if near_v[i] == 1: rim.append(slid[i])
		rim.sort_custom(func(p_a, p_b): return p_a.x < p_b.x)
		var hem_line: Array = []
		var last_row: int = (skirt.drawn_rows() - 1) * stride
		for i in SkirtCloth.DC:
			if near_v[last_row + i] == 1: hem_line.append(slid[last_row + i])
		hem_line.sort_custom(func(p_a, p_b): return p_a.x < p_b.x)
		var view_showing: int = 0
		# The panty's cloth texels of the view this camera sees, on the card's plane.
		var k: int = int(rig._cells.get("shorts", rig._cells.get("body", 0))) if rig.get("_cells") != null else 0
		k = posmod(roundi(rad_to_deg(Vector2(dir.x, dir.z).angle_to(Vector2(q._get_forward_axis().x, q._get_forward_axis().z))) / 22.5), 16)
		for ty in cell.y:
			for tx in cell.x:
				if img.get_pixel(k * cell.x + tx, int(info.row) * cell.y + ty).a < 0.5: continue
				cloth_texels += 1
				var flat := Vector2((tx + 0.5 - float(info.anchor[0])) * s, (float(info.anchor[1]) - ty - 0.5) * s)
				if flat.x < lo.x - s or flat.x > hi.x + s or flat.y < lo.y - s or flat.y > hi.y + s: uncovered += 1
				if rim.size() < 2 or flat.x < rim[0].x or flat.x > rim[-1].x: continue
				var j: int = 1
				while j < rim.size() - 1 and rim[j].x < flat.x: j += 1
				var rim_y: float = lerpf(rim[j - 1].y, rim[j].y, clampf((flat.x - rim[j - 1].x) / maxf(rim[j].x - rim[j - 1].x, 1e-6), 0.0, 1.0))
				if flat.y > rim_y: continue   # above the near waistband: the opening, under the waist card
				under += 1
				if high: under_high += 1
				var hit: bool = false
				for tri in tris:
					if _in_tri(flat, tri[0], tri[1], tri[2]):
						hit = true
						break
				if not hit:
					if high: showing_high += 1
					var below: bool = false
					if hem_line.size() >= 2 and flat.x >= hem_line[0].x and flat.x <= hem_line[-1].x:
						var h: int = 1
						while h < hem_line.size() - 1 and hem_line[h].x < flat.x: h += 1
						var hem_y: float = lerpf(hem_line[h - 1].y, hem_line[h].y, clampf((flat.x - hem_line[h - 1].x) / maxf(hem_line[h].x - hem_line[h - 1].x, 1e-6), 0.0, 1.0))
						below = flat.y < hem_y
						if flat.y > hem_y - s: on_hem += 1   # within a texel of the hem line: its pixel edge
					if below: under_hem += 1
					showing += 1
					view_showing += 1
		if view_showing > worst_view_n:
			worst_view_n = view_showing
			worst_view = "%s %d deg" % ["high" if high else "low", step * 45]
	_acc.worst_front = worst_front
	_acc.worst_arm = worst_arm
	_acc.uncovered = uncovered
	_acc.cloth_texels = cloth_texels
	_acc.showing = showing
	_acc.under = under
	_acc.under_hem = under_hem
	_acc.showing_high = showing_high
	_acc.on_hem = on_hem
	_acc.under_high = under_high
	_acc.worst_view = worst_view
	_acc.worst_view_n = worst_view_n
	_samples += 1
	if not report: return
	# Margins in depth steps of the 24-bit buffer for a far player: 18 m away, near plane 4 cm (0.39 mm a step).
	var step_m: float = 18.0 * 18.0 / (0.04 * 16777216.0)
	_check(worst_front > 3.0 * step_m, "from 8 angles the drawn skirt is in front of the bottom card (least %.1f mm, %.0f depth steps at 18 m)" % [worst_front * 1000.0, worst_front / step_m])
	_check(PixelCardRig.LAYER_WAIST.x - worst_arm > 3.0 * step_m, "... %.0f depth steps at 18 m behind the waist card" % ((PixelCardRig.LAYER_WAIST.x - worst_arm) / step_m))
	_check(skirt.LIFT_STEP > 3.0 * step_m, "the upper tier lies %.0f depth steps at 18 m over the lower one" % (skirt.LIFT_STEP / step_m))
	_check(worst_arm < PixelCardRig.LAYER_WAIST.x - 0.002, "... and behind the waist card, so the waist is drawn over it (most %.1f mm from the chest plane, waist from %.0f mm)" % [worst_arm * 1000.0, PixelCardRig.LAYER_WAIST.x * 1000.0])
	_check(rig._layer_code({"part": "shorts"}) == int(PixelCardRig.LAYER_CODE.shorts), "with a skirt the panty card takes the shorts layer, behind the waist")
	print("      %d moments: panty under the skirt's waistband not covered by cloth: %d of %d texels (worst view %s: %d), %d of them below the near hem, %d from the match camera's height, %d within a texel of the hem line" % [_samples, showing, under, worst_view, worst_view_n, under_hem, showing_high, on_hem])
	# Report only: this flat-texel estimate of the panty's cover disagreed with real renders (it
	# maps the panty card's texels onto the screen roughly). The judge is the rendered bench,
	# tools/skirt_bench.sh (panty pixels showing and flicker, match and hero views).
	_check(cloth_texels > 0 and uncovered * 20 <= cloth_texels, "the skirt's box covers the panty's cloth (%d of %d texels outside it)" % [uncovered, cloth_texels])
