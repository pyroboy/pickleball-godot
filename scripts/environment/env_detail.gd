extends RefCounted
## Scene detail pass for the barangay court (visual only, 2026-11-25): the small things
## that make each end read as a lived-in place, sized for what the game camera resolves
## (tools/scene_audit.sh: the centre view shows the court, the far curb and the far end up
## to about 7.4 m; one render pixel is 4 to 7 cm at the far end, so nothing here is thinner
## than about 5 cm there).
##
## Per end: a home-made basketball hoop behind the baseline (the slab already carries faded
## basketball lines), coconut palms and banana plants that sway, plants in paint tins, chalk
## games on the cement, tar-sealed cracks, fallen leaves, weeds along the curb, slippers,
## a ball, a broom; painted words; mayas that perch on the roofs and fly off on a big point.
##
## Cost: everything static is written into the world's existing merged meshes (no new draw
## calls), the two hoops are one small mesh each (only the far one is shown, so the near one
## never stands in front of the serve camera), and the birds are instances in the world's
## figure MultiMesh, stepped at its 12 Hz tick. No shader work is added.
##
## Authored like both ends, "far = -z"; the world's `_build_end` says which end is being
## built, and shadows go through `w._shadow*` into the baked mask. Randomness uses this
## file's own seeded generators so the world's existing layout does not shift.

const Kit := preload("res://scripts/environment/env_mesh_kit.gd")
const SignPaint := preload("res://scripts/environment/sign_paint.gd")
const NetProfile := preload("res://scripts/net_profile.gd")

const DECAL_Y := 0.072           # on the apron (0.066), under the shadow mask layer (0.078)
const BIRD_PARTS := 4            # body, head, two wings
const BIRD_SCALE := 1.6          # drawn larger than life so they read at the far end

var w                             # the BarangayWorld node
var _hoops: Array = []           # per end: [MeshInstance3D, first caster index, caster count]
var _birds: Array = []
var _bird_base := 0
var _rt := RandomNumberGenerator.new()   # runtime randomness of its own (birds)
## `-- --no-scene-detail` leaves the whole pass out (before / after measurements).
var off := OS.get_cmdline_user_args().has("--no-scene-detail")


func _init(world) -> void:
	w = world
	_rt.seed = 9918


# ------------------------------------------------------------------ building blocks

## Painted capitals (sign_paint.gd's 3x5 letters) as flat quads in a merged mesh: no
## texture, no draw call. `center` is the middle of the text, `texel` metres per letter
## pixel. `wear` (0..1) drops that share of pixels, like old paint. Returns the width.
func paint_text(st: SurfaceTool, text: String, center: Vector3, texel: float, ink: Color, right := Vector3.RIGHT,
		up := Vector3.UP, wear := 0.0, rng: RandomNumberGenerator = null) -> float:
	var cols := 0
	for ch in text: cols += (SignPaint.GLYPHS[ch][0] as String).length() + 1
	cols -= 1
	var origin := center - right * (cols * texel * 0.5) + up * (SignPaint.ROWS * texel * 0.5)
	var x := 0
	for ch in text:
		var rows: Array = SignPaint.GLYPHS[ch]
		for r in SignPaint.ROWS:
			var row: String = rows[r]
			var c := 0
			while c < row.length():
				if row[c] != "#" or (wear > 0.0 and rng != null and rng.randf() < wear):
					c += 1
					continue
				var c1 := c
				while c1 + 1 < row.length() and row[c1 + 1] == "#": c1 += 1
				var tl := origin + right * ((x + c) * texel) - up * (r * texel)
				var tr := origin + right * ((x + c1 + 1) * texel) - up * (r * texel)
				Kit.quad(st, tl - up * texel, tr - up * texel, tr, tl, ink)
				c = c1 + 1
		x += (rows[0] as String).length() + 1
	return cols * texel


## Flat mark on the cement (chalk, tar, a leaf): a quad lying on the apron.
func _decal(st: SurfaceTool, at: Vector2, size: Vector2, yaw: float, col: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var c := Vector3(at.x, DECAL_Y, at.y)
	var hx := b * Vector3(size.x * 0.5, 0, 0)
	var hz := b * Vector3(0, 0, size.y * 0.5)
	Kit.quad(st, c - hx + hz, c + hx + hz, c + hx - hz, c - hx - hz, col)


## A line of chalk or tar from a to b (ground x, z).
func _stroke(st: SurfaceTool, a: Vector2, b: Vector2, width: float, col: Color) -> void:
	var d := b - a
	_decal(st, (a + b) * 0.5, Vector2(d.length() + width, width), -atan2(d.y, d.x), col)


## Coconut palm: a leaning ringed trunk and a crown of drooping fronds that sway.
func palm(st: SurfaceTool, cloth: SurfaceTool, base: Vector3, height: float, lean: Vector2, rng: RandomNumberGenerator) -> void:
	var bark := [w._c("#9a8566"), w._c("#86725a")]
	var p := base
	var n := 7
	for i in n:
		var t := float(i + 1) / n
		var q := base + Vector3(lean.x * t * t, height * t, lean.y * t * t)
		Kit.beam(st, p, q, lerpf(0.3, 0.17, t), bark[i % 2])
		p = q
	var greens := [w._c("#4f8a49"), w._c("#5f9a55"), w._c("#6fab5e"), w._c("#7fa356")]
	var fronds := 9
	for k in fronds:
		var ang := TAU * k / fronds + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var side := Vector3(-dir.z, 0, dir.x)
		var droop := rng.randf_range(0.8, 1.25)
		# cross-sections along the frond: [reach, height, half-width, sway]
		var cuts := [[0.0, 0.1, 0.12, 0.1], [0.95, 0.5, 0.3, 0.3], [1.8, 0.15 * droop, 0.26, 0.6], [2.45, -0.75 * droop, 0.06, 1.0]]
		var col: Color = greens[(k + int(base.x * 3.0)) % greens.size()]
		if k == 4 and rng.randf() < 0.6: col = w._c("#b39a55")      # one dry frond
		for s in cuts.size() - 1:
			var a: Array = cuts[s]
			var b: Array = cuts[s + 1]
			var pa := p + dir * float(a[0]) + Vector3(0, float(a[1]), 0)
			var pb := p + dir * float(b[0]) + Vector3(0, float(b[1]), 0)
			Kit.quad(cloth, pa - side * float(a[2]), pb - side * float(b[2]), pb + side * float(b[2]), pa + side * float(a[2]),
				col if s != 1 else col.darkened(0.08), (float(a[3]) + float(b[3])) * 0.5, true)
	for k in 3:   # coconuts under the crown
		var ca := TAU * k / 3.0 + 0.4
		Kit.box(st, p + Vector3(cos(ca) * 0.2, -0.22, sin(ca) * 0.2), Vector3(0.24, 0.26, 0.24), w._c("#6f7f3f") if k else w._c("#8a6a3c"), Basis(Vector3.UP, ca))
	w._shadow(base + Vector3(lean.x * 0.5, 0, lean.y * 0.5), Vector2(0.3, 0.3), false, height)
	w._shadow(p, Vector2(3.6, 3.6), false, 0.5, 0.0)       # crown, lifted by its own height (p.y)


## Banana plant: a fat pale stalk and broad leaves, one of them torn.
func banana(st: SurfaceTool, cloth: SurfaceTool, base: Vector3, height: float, rng: RandomNumberGenerator) -> void:
	Kit.beam(st, base, base + Vector3(0, height, 0), 0.2, w._c("#8fa868"))
	Kit.beam(st, base + Vector3(0.05, 0, 0.02), base + Vector3(0.05, height * 0.6, 0.02), 0.21, w._c("#7a8f58"))
	var greens := [w._c("#6fab5e"), w._c("#5f9a55"), w._c("#86b866")]
	var top := base + Vector3(0, height, 0)
	var leaves := 6
	for k in leaves:
		var ang := TAU * k / leaves + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var side := Vector3(-dir.z, 0, dir.x)
		var len_f := rng.randf_range(0.85, 1.15)
		var a := top
		var b := top + dir * 0.55 * len_f + Vector3(0, 0.55, 0)
		var c := top + dir * 1.35 * len_f + Vector3(0, 0.25 - 0.5 * rng.randf(), 0)
		var col: Color = greens[k % greens.size()]
		Kit.quad(cloth, a - side * 0.08, b - side * 0.26, b + side * 0.26, a + side * 0.08, col, 0.15, true)
		if k == 2:   # torn leaf: two strips with a gap
			Kit.quad(cloth, b - side * 0.26, c - side * 0.2, c - side * 0.04, b - side * 0.04, col.darkened(0.06), 0.45, true)
			Kit.quad(cloth, b + side * 0.06, c + side * 0.1, c + side * 0.22, b + side * 0.26, col.darkened(0.06), 0.45, true)
		else:
			Kit.quad(cloth, b - side * 0.26, c - side * 0.12, c + side * 0.12, b + side * 0.26, col.darkened(0.06), 0.45, true)
	Kit.box(st, top + Vector3(0.18, -0.35, 0.1), Vector3(0.14, 0.3, 0.14), w._c("#7a3f5a"))      # puso (banana heart)
	w._shadow(base, Vector2(0.25, 0.25), false, height)
	w._shadow(top, Vector2(2.2, 2.2), false, 0.4)


## A plant in an old paint tin or a cut plastic container.
func tin_plant(st: SurfaceTool, at: Vector3, tin: Color, flower: Color, rng: RandomNumberGenerator) -> void:
	Kit.cylinder(st, at, 0.13, 0.15, 0.26, tin, 6)
	var greens := [w._c("#5f9a55"), w._c("#6fab5e"), w._c("#4f8a49")]
	for k in 3:
		Kit.box(st, at + Vector3(rng.randf_range(-0.07, 0.07), 0.36 + k * 0.1, rng.randf_range(-0.05, 0.05)),
			Vector3(0.24 - k * 0.04, 0.2, 0.22 - k * 0.04), greens[k], Basis(Vector3.UP, rng.randf() * PI))
	if flower.a > 0.0:
		for k in 2: Kit.box(st, at + Vector3(-0.08 + k * 0.15, 0.52 + k * 0.1, 0.1), Vector3(0.08, 0.08, 0.06), flower)
	w._shadow(at, Vector2(0.3, 0.3), false, 0.6)


## A pair of slippers left on the cement.
func slippers(st: SurfaceTool, at: Vector3, yaw: float, col: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	for k in 2:
		var p := at + b * Vector3(-0.07 + k * 0.15, 0.02, k * 0.06)
		var bb := b * Basis(Vector3.UP, 0.25 * k)
		Kit.box(st, p, Vector3(0.11, 0.03, 0.27), col, bb)
		Kit.box(st, p + bb * Vector3(0, 0.025, 0.05), Vector3(0.11, 0.02, 0.05), col.darkened(0.35), bb)


# ------------------------------------------------------------------ shared by both ends

## The basketball hoop of one end: a pipe set in an old tyre full of concrete behind the
## baseline, a plank backboard with a painted square, a rim and what is left of the net.
## Its own small mesh, shown only at the end the camera faces.
func hoop(material: Material, parent: Node3D) -> void:
	var st := Kit.begin()
	var first: int = w._casters.size()
	var zp := -14.55
	var steel: Color = w._c("#6f8296")
	Kit.cylinder(st, Vector3(0, 0, zp), 0.36, 0.36, 0.2, w._c("#2a272a"), 8)
	Kit.cylinder(st, Vector3(0, 0.2, zp), 0.23, 0.23, 0.03, w._c("#a29d93"), 8)
	Kit.cylinder(st, Vector3(0, 0.2, zp), 0.07, 0.07, 3.45, steel, 6)
	Kit.cylinder(st, Vector3(0, 1.2, zp), 0.075, 0.075, 0.35, w._c("#9a5a3c"), 6)       # rust band
	var zb := -13.3
	Kit.beam(st, Vector3(0, 3.6, zp), Vector3(0, 3.55, zb - 0.04), 0.1, steel)
	Kit.beam(st, Vector3(0, 2.55, zp), Vector3(0, 3.2, zb - 0.04), 0.07, steel.darkened(0.12))
	var planks := [w._c("#e6e2d6"), w._c("#d6d0c0"), w._c("#e0dccf")]
	for k in 3:
		var wd := 1.8 if k != 2 else 1.62          # the top plank has lost an end
		Kit.box(st, Vector3((wd - 1.8) * 0.5, 3.08 + k * 0.35, zb), Vector3(wd, 0.34, 0.05), planks[k])
	for xb: float in [-0.6, 0.6]: Kit.box(st, Vector3(xb, 3.43, zb - 0.045), Vector3(0.08, 1.0, 0.04), w._c("#8f6643"))
	var paint: Color = w._c("#d2553a")
	for edge in [[Vector3(0, 3.62, 0), Vector3(0.62, 0.06, 0.01)], [Vector3(0, 3.2, 0), Vector3(0.62, 0.06, 0.01)],
			[Vector3(-0.28, 3.41, 0), Vector3(0.06, 0.42, 0.01)], [Vector3(0.28, 3.41, 0), Vector3(0.06, 0.42, 0.01)]]:
		Kit.box(st, Vector3(0, 0, zb + 0.03) + edge[0], edge[1], paint)
	# rim and net
	var rc := Vector3(0, 3.05, zb + 0.32)
	Kit.box(st, Vector3(0, 3.05, zb + 0.06), Vector3(0.12, 0.06, 0.1), paint)
	var segs := 8
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		var p0 := rc + Vector3(cos(a0), 0, sin(a0)) * 0.23
		var p1 := rc + Vector3(cos(a1), 0, sin(a1)) * 0.23
		Kit.beam(st, p0, p1, 0.05, paint)
		if k % 2 == 0 or k == 3:   # a torn net: some strings are gone
			Kit.beam(st, p0, rc + Vector3(cos(a0) * 0.14, -0.38, sin(a0) * 0.14), 0.035, w._c("#efe9da"), 0.25)
	w._shadow(Vector3(0, 0, zp), Vector2(0.16, 0.16), false, 3.6)
	w._shadow_box(Vector3(0, 3.43, zb), Vector3(1.8, 1.05, 0.06))
	w._shadow_box(Vector3(0, 3.55, (zp + zb) * 0.5), Vector3(0.1, 0.1, zb - zp))
	var mi := MeshInstance3D.new()
	mi.name = "Hoop%d" % int(w._build_end)
	mi.mesh = st.commit()
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var opacities: Array = []
	for i in range(first, w._casters.size()): opacities.append(w._casters[i][1])
	_hoops.append([mi, first, opacities])


## Only the hoop at the end the camera faces is drawn and casts into the shadow mask.
## Call before the mask is baked.
func apply_view(live_end: int) -> void:
	for e in _hoops.size():
		var h: Array = _hoops[e]
		var on := e == live_end
		(h[0] as MeshInstance3D).visible = on
		var opacities: Array = h[2]
		for i in opacities.size(): w._casters[int(h[1]) + i][1] = opacities[i] if on else 0.0


## Ground life around one end's half of the slab: tar-sealed cracks, leaves, weeds along
## the curb and gutter. Stays off the playing court.
func court_side(st: SurfaceTool, cloth: SurfaceTool, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var tar: Color = w._c("#5c5a58")
	# tar seams: wandering lines on the apron behind the baseline and beside the court
	for start in [Vector2(-5.9, -8.4), Vector2(4.3, -12.9), Vector2(-1.6, -9.6), Vector2(5.4, -4.4)]:
		var p: Vector2 = start + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.3))
		var ang := rng.randf() * TAU
		for s in rng.randi_range(4, 6):
			ang += rng.randf_range(-0.7, 0.7)
			var q := p + Vector2(cos(ang), sin(ang)) * rng.randf_range(0.45, 0.95)
			if absf(q.x) < 3.7 and q.y > -7.4: break       # never onto the court
			if absf(q.x) > 7.2 or q.y < -13.7: break
			_stroke(st, p, q, 0.06, tar)
			p = q
	# fallen leaves, mostly near the edges
	var leaf := [w._c("#b39a55"), w._c("#9c7a45"), w._c("#8a9a55"), w._c("#c2a862")]
	for k in 34:
		var at := Vector2(rng.randf_range(-7.3, 7.3), rng.randf_range(-13.8, -0.6))
		if absf(at.x) < 3.9 and at.y > -7.6: at.x = (1.0 if at.x >= 0.0 else -1.0) * rng.randf_range(4.2, 7.3)
		_decal(st, at, Vector2(0.11, 0.07), rng.randf() * TAU, leaf[k % leaf.size()])
	# weeds pushing up along the curb, the far edge and the gutter
	var grass := [w._c("#7fa356"), w._c("#668c47"), w._c("#8fb060")]
	for k in 26:
		var at: Vector3
		var r := rng.randf()
		if r < 0.4: at = Vector3(rng.randf_range(-7.4, 7.4), 0.07, -14.32 - rng.randf() * 0.25)
		elif r < 0.7: at = Vector3(-7.82 - rng.randf() * 0.2, 0.07, rng.randf_range(-14.0, -0.5))
		else: at = Vector3(8.36 + rng.randf() * 0.2, 0.07, rng.randf_range(-14.0, -0.5))
		for b in 3:
			var ang := rng.randf() * TAU
			var out := Vector3(cos(ang), 0, sin(ang))
			var hgt := rng.randf_range(0.16, 0.32)
			Kit.tri(cloth, at - out * 0.05, at + out * 0.05, at + out * rng.randf_range(-0.08, 0.12) + Vector3(0, hgt, 0), grass[(k + b) % 3], 0.0, true)
	# things hung on the net poles: a towel, a water bottle, a spare paddle against a block
	if int(w._build_end) == 0:
		var h := NetProfile.post_height() + 0.18
		var xr := NetProfile.HALF_SPAN
		Kit.box(cloth, Vector3(xr + 0.085, h - 0.24, 0), Vector3(0.05, 0.42, 0.24), w._c("#e86f6f"), Basis.IDENTITY, false, 0.12)
		Kit.box(cloth, Vector3(xr + 0.112, h - 0.36, 0), Vector3(0.01, 0.06, 0.24), w._c("#f2efe6"), Basis.IDENTITY, false, 0.12)
		Kit.cylinder(st, Vector3(xr + 0.52, NetProfile.FLOOR_Y, -0.22), 0.05, 0.05, 0.24, w._c("#5fa8d8"), 6)
		Kit.cylinder(st, Vector3(xr + 0.52, NetProfile.FLOOR_Y + 0.24, -0.22), 0.03, 0.03, 0.04, w._c("#f2efe6"), 5)
		var lean := Basis(Vector3.FORWARD, 0.3)
		var pb := Vector3(-xr - 0.52, NetProfile.FLOOR_Y + 0.24, 0.02)
		Kit.box(st, pb, Vector3(0.03, 0.26, 0.2), w._c("#d23b34"), lean)
		Kit.box(st, pb + lean * Vector3(0, -0.2, 0), Vector3(0.035, 0.14, 0.04), w._c("#2e2c30"), lean)


# ------------------------------------------------------------------ hall end

func build_hall_end(bld: SurfaceTool, st: SurfaceTool, cloth: SurfaceTool) -> void:
	if off: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5511
	court_side(st, cloth, 5512)
	hoop(w._toon, w)
	# greenery in the gaps: palms behind the store and beside the house, bananas between
	# the hall and the store and at the store's right
	palm(st, cloth, Vector3(9.4, 0, -23.6), 6.3, Vector2(-0.9, 0.5), rng)
	palm(st, cloth, Vector3(1.9, 0, -25.2), 5.9, Vector2(0.7, 0.9), rng)
	palm(st, cloth, Vector3(-8.9, 0, -24.6), 6.6, Vector2(0.5, 0.3), rng)
	banana(st, cloth, Vector3(1.5, 0, -22.6), 1.7, rng)
	banana(st, cloth, Vector3(2.15, 0, -23.4), 2.0, rng)
	banana(st, cloth, Vector3(9.25, 0, -19.6), 1.8, rng)
	# plants in paint tins along the house front, gumamela by the hall steps
	var tins := ["#d9d4c6", "#3e6fb2", "#c9332c", "#e6b93c"]
	for k in 4:
		tin_plant(st, Vector3(-9.05 + k * 0.32, 0, -17.72 + (k % 2) * 0.08), w._c(tins[k]),
			w._c("#e0473b") if k % 2 == 0 else Color(0, 0, 0, 0), rng)
	# whitewashed stones round the flagpole
	for k in 8:
		var a := TAU * k / 8.0
		Kit.box(st, Vector3(0.4 + cos(a) * 0.62, 0.07, -19.0 + sin(a) * 0.62), Vector3(0.2, 0.14, 0.16), w._c("#e8e6e0") if k % 3 else w._c("#cfcabd"), Basis(Vector3.UP, -a))
	# trompa: two horn speakers on a pipe at the hall's porch corner
	var tp := Vector3(-0.72, 3.18, -19.3)
	Kit.cylinder(st, tp, 0.05, 0.05, 1.1, w._c("#8e9396"), 6)
	for side: float in [-1.0, 1.0]:
		var hb := Basis(Vector3.UP, side * 0.55)
		for k in 3:
			var s := 0.14 + k * 0.1
			Kit.box(st, tp + Vector3(0, 1.0, 0) + hb * Vector3(side * 0.08, 0, 0.1 + k * 0.11), Vector3(s, s, 0.12), w._c("#b9bcc0").darkened(0.06 * k), hb)
	# a tarp banner tied across the porch balustrade, right of the steps
	var fh: float = w.HALL.floor
	var pf: float = float(w.HALL.zf) + float(w.HALL.porch)
	var tc := Vector3(-1.72, fh + 0.5, pf - 0.03)
	Kit.box(st, tc, Vector3(1.6, 0.62, 0.02), w._c("#f2c84b"))
	Kit.box(st, tc + Vector3(0, 0.27, 0.012), Vector3(1.6, 0.06, 0.01), w._c("#d23b34"))
	paint_text(st, "LIGA", tc + Vector3(0, -0.03, 0.014), 0.075, w._c("#c42e22"))
	# sari-sari store front: an ICE board on legs, a yellow coin wifi box, stacked chairs
	var ic := Vector3(6.0, 0, -17.15)
	var tilt := Basis(Vector3.RIGHT, -0.22)
	Kit.box(st, ic + Vector3(0, 0.55, 0), Vector3(1.0, 0.66, 0.04), w._c("#f1e9d2"), tilt)
	Kit.box(st, ic + Vector3(0, 0.55, -0.01), Vector3(1.08, 0.74, 0.03), w._c("#3e6fb2"), tilt)
	paint_text(st, "ICE", ic + tilt * Vector3(0, 0.02, 0.03) + Vector3(0, 0.55, 0), 0.085, w._c("#2f5fb8"), Vector3.RIGHT, tilt * Vector3.UP)
	for lx: float in [-0.42, 0.42]: Kit.beam(st, ic + Vector3(lx, 0, -0.32), ic + Vector3(lx, 0.8, -0.1), 0.05, w._c("#7d5638"))
	w._shadow_box(ic + Vector3(0, 0.45, -0.1), Vector3(1.05, 0.9, 0.3))
	var vb := Vector3(8.72, 0, -18.25)
	Kit.box(st, vb + Vector3(0, 0.5, 0), Vector3(0.1, 1.0, 0.1), w._c("#8e9396"))
	Kit.box(st, vb + Vector3(0, 1.25, 0), Vector3(0.42, 0.6, 0.3), w._c("#f2c84b"))
	Kit.box(st, vb + Vector3(0, 1.36, 0.155), Vector3(0.3, 0.2, 0.01), w._c("#2e2c30"))
	Kit.box(st, vb + Vector3(0, 1.1, 0.155), Vector3(0.3, 0.08, 0.01), w._c("#d23b34"))
	w._shadow_box(vb + Vector3(0, 0.78, 0), Vector3(0.42, 1.55, 0.3))
	for k in 4:   # a stack of spare Monobloc chairs by the house door
		Kit.box(st, Vector3(-6.45, 0.43 + k * 0.09, -17.55), Vector3(0.46, 0.05, 0.44), w._c("#e8e7e0").darkened(0.03 * k))
		Kit.box(st, Vector3(-6.45, 0.72 + k * 0.09, -17.76 - k * 0.012), Vector3(0.44, 0.5, 0.05), w._c("#e8e7e0").darkened(0.03 * k), Basis(Vector3.RIGHT, -0.15))
	for lx: float in [-0.22, 0.22]:
		for lz: float in [-0.2, 0.2]: Kit.box(st, Vector3(-6.45 + lx, 0.21, -17.55 + lz), Vector3(0.05, 0.42, 0.05), w._c("#d9d8d0"))
	w._shadow(Vector3(-6.45, 0, -17.6), Vector2(0.55, 0.55), true, 1.2)
	# a kite caught on the store's service wire
	var kp := Vector3(7.95, 3.9, -18.1)
	Kit.tri(cloth, kp + Vector3(0, 0.36, 0), kp + Vector3(-0.28, 0, 0), kp + Vector3(0.28, 0, 0), w._c("#e0473b"), 0.2, true)
	Kit.tri(cloth, kp + Vector3(-0.28, 0, 0), kp + Vector3(0, -0.5, 0), kp + Vector3(0.28, 0, 0), w._c("#f2c84b"), 0.3, true)
	for k in 3: Kit.box(cloth, kp + Vector3(0.05 * k, -0.62 - k * 0.2, 0), Vector3(0.1, 0.08, 0.01), w._c("#f2efe6") if k % 2 else w._c("#3e7fd0"), Basis.IDENTITY, false, 0.5 + 0.2 * k)
	# by the crowd: slippers kicked off, a basketball under the bench, a walis and dustpan
	slippers(st, Vector3(-3.7, DECAL_Y, -11.75), 0.3, w._c("#3e7fd0"))
	slippers(st, Vector3(-2.2, DECAL_Y, -11.85), -0.5, w._c("#e0473b"))
	slippers(st, Vector3(-6.45, DECAL_Y, -11.3), 0.1, w._c("#f2c84b"))
	var ball := Vector3(-4.75, 0.2, -12.05)
	for k in 3: Kit.box(st, ball, Vector3(0.2, 0.2, 0.2), w._c("#d9742f") if k != 1 else w._c("#c2622a"), Basis(Vector3(1, 1, 0).normalized(), k * 0.7) * Basis(Vector3.UP, k * 0.5), false)
	w._shadow(ball - Vector3(0, 0.2, 0), Vector2(0.26, 0.26), false, 0.26)
	Kit.beam(st, Vector3(0.0, 0.07, -12.62), Vector3(0.1, 1.15, -12.78), 0.045, w._c("#b99a5a"))
	Kit.box(st, Vector3(-0.01, 0.2, -12.6), Vector3(0.22, 0.3, 0.06), w._c("#a8873f"), Basis(Vector3.RIGHT, 0.14))
	Kit.box(st, Vector3(0.3, 0.1, -12.7), Vector3(0.26, 0.06, 0.24), w._c("#3f8f6a"))
	# piko: a chalk hopscotch on the apron by the ball kid
	var chalk: Color = w._c("#dcdad0")
	var o := Vector2(4.95, -7.3)
	var cell := 0.46
	var rows := [1, 2, 1, 2, 1]
	var z := o.y
	for r in rows.size():
		var n: int = rows[r]
		var x0 := o.x - cell * n * 0.5
		for c in n + 1: _stroke(st, Vector2(x0 + c * cell, z), Vector2(x0 + c * cell, z - cell), 0.05, chalk)
		_stroke(st, Vector2(x0, z), Vector2(x0 + n * cell, z), 0.05, chalk)
		_stroke(st, Vector2(x0, z - cell), Vector2(x0 + n * cell, z - cell), 0.05, chalk)
		z -= cell
	for k in 5:   # the rounded "moon" at the top
		var a0 := PI * k / 5.0
		var a1 := PI * (k + 1) / 5.0
		_stroke(st, Vector2(o.x + cos(a0) * cell * 0.5, z - sin(a0) * cell * 0.5), Vector2(o.x + cos(a1) * cell * 0.5, z - sin(a1) * cell * 0.5), 0.05, chalk)
	_decal(st, Vector2(o.x + 0.1, o.y - cell * 1.4), Vector2(0.1, 0.08), 0.5, w._c("#8a8680"))     # the pamato (a flat stone)
	# scorer's table: a bell, a jug and a clipboard (seen from the serve view)
	var tb := Vector3(6.1, 0.765, -3.2)
	Kit.cylinder(st, tb + Vector3(-0.1, 0, -0.42), 0.07, 0.03, 0.1, w._c("#d8b84a"), 6)
	Kit.cylinder(st, tb + Vector3(0.12, 0, -0.38), 0.09, 0.09, 0.26, w._c("#5fa8d8"), 6)
	Kit.box(st, tb + Vector3(-0.05, 0.012, 0.46), Vector3(0.24, 0.02, 0.32), w._c("#7d5c3e"), Basis(Vector3.UP, 0.3))
	Kit.box(st, tb + Vector3(-0.05, 0.026, 0.46), Vector3(0.2, 0.01, 0.27), w._c("#f2efe6"), Basis(Vector3.UP, 0.3))


# ------------------------------------------------------------------ pandesal end

func build_pandesal_end(bld: SurfaceTool, st: SurfaceTool, cloth: SurfaceTool) -> void:
	if off: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711
	court_side(st, cloth, 7712)
	hoop(w._toon_n, w._near)
	# greenery: palms between the shops, bananas by the wall and behind the waiting shed
	palm(st, cloth, Vector3(-5.6, 0, -27.4), 6.4, Vector2(0.8, 0.6), rng)
	palm(st, cloth, Vector3(9.9, 0, -25.6), 6.0, Vector2(-1.0, 0.7), rng)
	palm(st, cloth, Vector3(-11.0, 0, -29.6), 6.7, Vector2(0.9, 0.3), rng)
	banana(st, cloth, Vector3(-5.15, 0, -25.3), 1.9, rng)
	banana(st, cloth, Vector3(-5.8, 0, -24.7), 1.6, rng)
	banana(st, cloth, Vector3(-1.3, 0, -26.3), 1.8, rng)
	# POST NO BILL in old white paint along the low hollow-block wall
	paint_text(st, "POST NO", Vector3(-0.75, 0.6, -25.29), 0.065, w._c("#e6e2d6"), Vector3.RIGHT, Vector3.UP, 0.08, rng)
	paint_text(st, "BILL", Vector3(-0.75, 0.22, -25.29), 0.065, w._c("#e6e2d6"), Vector3.RIGHT, Vector3.UP, 0.08, rng)
	# plants in tins at the panaderya's door and along the wall's foot
	var tins := ["#c9332c", "#d9d4c6", "#3e6fb2", "#e6b93c"]
	for k in 4:
		tin_plant(st, Vector3(-6.5 + k * 0.36, 0, -23.25 + (k % 2) * 0.1), w._c(tins[k]),
			w._c("#f29ac0") if k % 2 else Color(0, 0, 0, 0), rng)
	# sacks of flour stacked by the bakery, a bread crate on top
	for k in 3:
		Kit.box(st, Vector3(-7.25 + (k % 2) * 0.12, 0.13 + k * 0.24, -23.5), Vector3(0.7, 0.24, 0.42), w._c("#e6dfcc").darkened(0.05 * k), Basis(Vector3.UP, 0.15 * k))
	Kit.box(st, Vector3(-7.2, 0.86, -23.5), Vector3(0.5, 0.18, 0.36), w._c("#e0473b"))
	w._shadow(Vector3(-7.2, 0, -23.5), Vector2(0.75, 0.45), true, 0.95)
	# a drum for rubbish and a tied sack by the sticker post
	Kit.cylinder(st, Vector3(2.9, 0, -15.3), 0.28, 0.28, 0.8, w._c("#3f8f6a"), 8)
	Kit.cylinder(st, Vector3(2.9, 0.8, -15.3), 0.24, 0.24, 0.02, w._c("#2e2c30"), 8)
	Kit.box(st, Vector3(3.35, 0.2, -15.15), Vector3(0.38, 0.4, 0.34), w._c("#d9d4c6"), Basis(Vector3.UP, 0.4))
	Kit.box(st, Vector3(3.35, 0.44, -15.15), Vector3(0.14, 0.1, 0.14), w._c("#c9c2b2"), Basis(Vector3.UP, 0.4))
	w._shadow(Vector3(2.9, 0, -15.3), Vector2(0.56, 0.56), false, 0.8)
	w._shadow(Vector3(3.35, 0, -15.15), Vector2(0.4, 0.36), true, 0.45)
	# by the audience: slippers, and a sipa ball of rattan on the cement
	slippers(st, Vector3(-4.9, DECAL_Y, -12.3), -0.2, w._c("#7cc490"))
	slippers(st, Vector3(-0.2, DECAL_Y, -12.1), 0.6, w._c("#3e7fd0"))
	slippers(st, Vector3(-2.0, DECAL_Y, -12.6), 0.2, w._c("#e0473b"))
	# holen: a chalk ring with marbles, and tumbang preso (a can and a slipper to throw)
	var chalk: Color = w._c("#dcdad0")
	var o := Vector2(4.7, -9.3)
	for k in 10:
		var a0 := TAU * k / 10.0
		var a1 := TAU * (k + 1) / 10.0
		_stroke(st, o + Vector2(cos(a0), sin(a0)) * 0.6, o + Vector2(cos(a1), sin(a1)) * 0.6, 0.05, chalk)
	var marbles := ["#3e7fd0", "#e0473b", "#f2c84b", "#7cc490", "#f2efe6"]
	for k in 5: Kit.box(st, Vector3(o.x + cos(k * 1.9) * 0.28, DECAL_Y + 0.03, o.y + sin(k * 2.3) * 0.25), Vector3(0.07, 0.07, 0.07), w._c(marbles[k]), Basis(Vector3.UP, k * 0.6))
	_stroke(st, Vector2(2.7, -11.2), Vector2(4.1, -11.2), 0.05, chalk)                  # the throwing line
	Kit.cylinder(st, Vector3(3.4, DECAL_Y, -12.6), 0.07, 0.07, 0.16, w._c("#c4c9cc"), 6)   # the can
	Kit.cylinder(st, Vector3(3.4, DECAL_Y + 0.05, -12.6), 0.072, 0.072, 0.06, w._c("#d23b34"), 6)
	slippers(st, Vector3(3.1, DECAL_Y, -11.9), 1.2, w._c("#f29ac0"))


# ------------------------------------------------------------------ birds

## Mayas on the roofs of both ends. `perches`: end-local spots. Call before the figure
## MultiMesh is sized; `place` after, with the first free instance.
func build_birds() -> void:
	if off: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 9917
	var spots := [
		[0, Vector3(-4.6, 4.72, -24.0)], [0, Vector3(-4.1, 4.72, -24.0)], [0, Vector3(-1.9, 4.72, -24.0)],
		[0, Vector3(4.4, 3.5, -18.75)], [0, Vector3(6.3, 3.5, -18.8)], [0, Vector3(-5.6, 3.62, -19.28)],
		[1, Vector3(-3.6, 2.78, -24.85)], [1, Vector3(-2.3, 2.78, -24.85)], [1, Vector3(3.1, 3.5, -27.35)],
		[1, Vector3(1.2, 3.5, -27.35)], [1, Vector3(7.6, 3.12, -24.2)], [1, Vector3(-9.0, 3.96, -23.02)]]
	for s in spots:
		var perch: Vector3 = w._end_pos(s[1], int(s[0]))
		_birds.append({"end": int(s[0]), "perch": perch, "pos": perch, "yaw": rng.randf() * TAU, "mode": "sit",
			"next": rng.randf_range(1.0, 6.0), "t0": 0.0, "from": perch, "to": perch, "dur": 1.0, "step": rng.randi() % 8, "hop": 0.0})


func figure_count() -> int:
	return _birds.size() * BIRD_PARTS


func place(base: int) -> void:
	_bird_base = base
	var brown: Color = w._c("#8a5a3a")
	var cream: Color = w._c("#e6dcc6")
	var dark: Color = w._c("#4a3426")
	for i in _birds.size():
		var b := base + i * BIRD_PARTS
		w._mm_fig.set_instance_color(b, brown)
		w._mm_fig.set_instance_color(b + 1, cream if i % 3 else dark)
		w._mm_fig.set_instance_color(b + 2, dark)
		w._mm_fig.set_instance_color(b + 3, dark)
		_pose_bird(i)


func _pose_bird(i: int) -> void:
	var bird: Dictionary = _birds[i]
	var b := _bird_base + i * BIRD_PARTS
	var s := BIRD_SCALE
	var root := Transform3D(Basis(Vector3.UP, float(bird.yaw)), Vector3(bird.pos) + Vector3(0, float(bird.hop), 0))
	var mm: MultiMesh = w._mm_fig
	mm.set_instance_transform(b, root * Transform3D(Basis.from_scale(Vector3(0.07, 0.07, 0.13) * s), Vector3(0, 0.05 * s, 0)))
	mm.set_instance_transform(b + 1, root * Transform3D(Basis.from_scale(Vector3(0.055, 0.055, 0.06) * s), Vector3(0, 0.1 * s, 0.07 * s)))
	var flying: bool = bird.mode != "sit"
	for side: float in [-1.0, 1.0]:
		var up := int(bird.step) % 2 == 0
		var wing := Basis(Vector3.FORWARD, side * ((0.9 if up else -0.5) if flying else 1.45))
		var span := Vector3(0.13 if flying else 0.02, 0.02 if flying else 0.06, 0.09) * s
		var at := Vector3(side * (0.09 if flying else 0.04) * s, (0.07 + (0.03 if flying and up else 0.0)) * s, 0)
		mm.set_instance_transform(b + (2 if side < 0.0 else 3), root * Transform3D(wing * Basis.from_scale(span), at))


## Fright: the birds of the end in view take off for a while. `chance` per bird.
func scare(chance := 1.0) -> void:
	for bird in _birds:
		if int(bird.end) != int(w._live_end) or bird.mode != "sit": continue
		if _rt.randf() > chance: continue
		var perch: Vector3 = bird.perch
		bird.mode = "away"
		bird.from = bird.pos
		bird.to = perch + Vector3((1.0 if perch.x >= 0.0 else -1.0) * _rt.randf_range(7.0, 11.0), _rt.randf_range(3.5, 5.0), signf(perch.z) * _rt.randf_range(2.0, 5.0))
		bird.t0 = float(w._t) + _rt.randf_range(0.0, 0.35)
		bird.dur = _rt.randf_range(1.6, 2.3)
		bird.next = float(bird.t0) + float(bird.dur) + _rt.randf_range(7.0, 16.0)


## One 12 Hz tick: only the end in view moves.
func step() -> void:
	var t: float = w._t
	for i in _birds.size():
		var bird: Dictionary = _birds[i]
		if int(bird.end) != int(w._live_end): continue
		bird.step = int(bird.step) + 1
		match str(bird.mode):
			"sit":
				if float(bird.hop) > 0.0:
					bird.hop = 0.0
					_pose_bird(i)
				if t > float(bird.next):
					# a hop and a turn; now and then a short flight to look around
					bird.next = t + _rt.randf_range(1.5, 7.0)
					if _rt.randf() < 0.06:
						scare_one(bird, t)
					else:
						bird.yaw = float(bird.yaw) + _rt.randf_range(-1.4, 1.4)
						bird.hop = 0.05
					_pose_bird(i)
			"away", "back":
				var k := clampf((t - float(bird.t0)) / float(bird.dur), 0.0, 1.0)
				var e := k * k * (3.0 - 2.0 * k)
				var from: Vector3 = bird.from
				var to: Vector3 = bird.to
				var pos := from.lerp(to, e)
				pos.y += sin(k * PI) * (1.2 if bird.mode == "away" else 0.8)
				var d := to - from
				if k > 0.0: bird.yaw = atan2(d.x, d.z)
				bird.pos = pos
				if k >= 1.0:
					if bird.mode == "away":
						if t > float(bird.next):
							bird.mode = "back"
							bird.from = bird.pos
							bird.to = bird.perch
							bird.t0 = t
							bird.dur = _rt.randf_range(1.8, 2.6)
					else:
						bird.mode = "sit"
						bird.pos = bird.perch
						bird.next = t + _rt.randf_range(2.0, 6.0)
				_pose_bird(i)


func scare_one(bird: Dictionary, t: float) -> void:
	var perch: Vector3 = bird.perch
	bird.mode = "away"
	bird.from = bird.pos
	bird.to = perch + Vector3(_rt.randf_range(-2.5, 2.5), _rt.randf_range(1.0, 2.2), _rt.randf_range(-2.0, 0.5))
	bird.t0 = t
	bird.dur = _rt.randf_range(1.0, 1.5)
	bird.next = t + float(bird.dur) + _rt.randf_range(0.6, 1.5)
