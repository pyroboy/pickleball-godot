extends RefCounted
## Low-poly 3D building blocks for the environment (visual only). Everything is written
## into one SurfaceTool per material with flat normals and per-vertex colour, so a whole
## street of props is a single draw call. Vertex alpha < 1 marks swaying vertices
## (shaders/env_toon.gdshader: weight = 1 - alpha).

const _CUBE_FACES := [
	[Vector3(1, 0, 0), [Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(1, -1, 1)]],
	[Vector3(-1, 0, 0), [Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1), Vector3(-1, -1, -1)]],
	[Vector3(0, 1, 0), [Vector3(-1, 1, -1), Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1)]],
	[Vector3(0, -1, 0), [Vector3(-1, -1, 1), Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1)]],
	[Vector3(0, 0, 1), [Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(-1, -1, 1)]],
	[Vector3(0, 0, -1), [Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, -1, -1)]],
]


# Atlas for baked weathering (scripts/environment/grime_bake.gd). While one SurfaceTool is
# the atlas target, every face written into it gets its own rectangle in a texture atlas
# through the second UV (in texels): 5 cm a texel near the court, 20 cm for faces further
# than ATLAS_FAR from its centre. Rectangles sit on shelves by height so little is wasted.
const ATLAS_WIDTH := 2048
const ATLAS_NEAR_TEXEL := 0.05
const ATLAS_FAR_TEXEL := 0.2
const ATLAS_FAR := 45.0
static var _atlas_st: SurfaceTool = null
static var _atlas_shelves: Dictionary = {}     # shelf height (texels) -> [next x, y]
static var _atlas_next_y := 0
static var _uv2 := Vector2.ZERO


## Start a SurfaceTool whose faces are laid out in a weathering atlas. One at a time.
static func begin_atlas() -> SurfaceTool:
	var st := begin()
	_atlas_st = st
	_atlas_shelves = {}
	_atlas_next_y = 0
	return st


## Finish the atlas started with begin_atlas(): returns its height in texels.
static func end_atlas() -> int:
	_atlas_st = null
	return maxi(_atlas_next_y, 1)


static func _atlas_rect(w: int, h: int) -> Vector2i:
	var shelf := 1
	while shelf < h: shelf *= 2
	var at: Array = _atlas_shelves.get(shelf, [ATLAS_WIDTH, 0])
	if int(at[0]) + w > ATLAS_WIDTH:
		at = [0, _atlas_next_y]
		_atlas_next_y += shelf
	_atlas_shelves[shelf] = [int(at[0]) + w, at[1]]
	return Vector2i(int(at[0]), int(at[1]))


## Atlas texel coordinates for the corners of a quad a-b-c-d (or a triangle a-b-c when
## `d_is_c`): [uv a, uv b, uv c, uv d].
static func _atlas_face(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Array:
	var mid := (a + b + c + d) * 0.25
	var texel := ATLAS_FAR_TEXEL if Vector2(mid.x, mid.z).length() > ATLAS_FAR else ATLAS_NEAR_TEXEL
	var along := b - a
	var len_u := along.length()
	var up := d - a
	if len_u < 0.0001:
		along = c - a
		len_u = along.length()
	var u_dir := along / maxf(len_u, 0.0001)
	# height: how far c and d reach from the a-b edge
	var cv := (c - a) - u_dir * (c - a).dot(u_dir)
	var dv := up - u_dir * up.dot(u_dir)
	var len_v := maxf(cv.length(), dv.length())
	var w := maxi(1, ceili(len_u / texel))
	var h := maxi(1, ceili(len_v / texel))
	var at := Vector2(_atlas_rect(w, h))
	var out: Array = []
	for p: Vector3 in [a, b, c, d]:
		var rel := p - a
		var pu := clampf(rel.dot(u_dir) / maxf(len_u, 0.0001), 0.0, 1.0)
		var pv := clampf((rel - u_dir * rel.dot(u_dir)).length() / maxf(len_v, 0.0001), 0.0, 1.0)
		out.append(at + Vector2(pu * w, pv * h))
	return out


static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _v(st: SurfaceTool, p: Vector3, n: Vector3, c: Color, sway: float) -> void:
	st.set_normal(n)
	st.set_color(Color(c.r, c.g, c.b, 1.0 - sway))
	if st == _atlas_st: st.set_uv2(_uv2)
	st.add_vertex(p)


## Quad a-b-c-d (counter-clockwise seen from the front).
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, sway := 0.0, two_sided := false) -> void:
	var n := (b - a).cross(c - a).normalized()
	var pts := [a, b, c, d]
	var uv: Array = _atlas_face(a, b, c, d) if st == _atlas_st else []
	for i in [0, 1, 2, 0, 2, 3]:
		if not uv.is_empty(): _uv2 = uv[i]
		_v(st, pts[i], n, col, sway)
	if two_sided:
		for i in [0, 2, 1, 0, 3, 2]:
			if not uv.is_empty(): _uv2 = uv[i]
			_v(st, pts[i], -n, col, sway)


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, sway := 0.0, two_sided := false) -> void:
	var n := (b - a).cross(c - a).normalized()
	var pts := [a, b, c]
	var uv: Array = _atlas_face(a, b, c, c) if st == _atlas_st else []
	for i in [0, 1, 2]:
		if not uv.is_empty(): _uv2 = uv[i]
		_v(st, pts[i], n, col, sway)
	if two_sided:
		for i in [0, 2, 1]:
			if not uv.is_empty(): _uv2 = uv[i]
			_v(st, pts[i], -n, col, sway)


## Box of `size` at `center`, rotated by `basis`. `skip_bottom` drops the unseen floor face.
static func box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, basis := Basis.IDENTITY, skip_bottom := true, sway := 0.0) -> void:
	var h := size * 0.5
	for face in _CUBE_FACES:
		var n: Vector3 = face[0]
		if skip_bottom and n.y < -0.5: continue
		var pts: Array = []
		for corner in face[1]:
			pts.append(center + basis * (corner * h))
		var wn := (basis * n).normalized()
		var uv: Array = _atlas_face(pts[0], pts[1], pts[2], pts[3]) if st == _atlas_st else []
		for i in [0, 1, 2, 0, 2, 3]:
			if not uv.is_empty(): _uv2 = uv[i]
			_v(st, pts[i], wn, col, sway)


## Box spanning from `a` to `b` (a beam, pole, leg or rope) with a square cross-section.
static func beam(st: SurfaceTool, a: Vector3, b: Vector3, thickness: float, col: Color, sway := 0.0) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.0001: return
	var y := dir / length
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	box(st, (a + b) * 0.5, Vector3(thickness, length, thickness), col, Basis(x, y, z), false, sway)


## Upright cylinder (or cone) from `base` up `height`, with a top cap.
static func cylinder(st: SurfaceTool, base: Vector3, r_bottom: float, r_top: float, height: float, col: Color, segments := 6, cap := true) -> void:
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var p0 := base + Vector3(cos(a0) * r_bottom, 0, sin(a0) * r_bottom)
		var p1 := base + Vector3(cos(a1) * r_bottom, 0, sin(a1) * r_bottom)
		var q0 := base + Vector3(cos(a0) * r_top, height, sin(a0) * r_top)
		var q1 := base + Vector3(cos(a1) * r_top, height, sin(a1) * r_top)
		quad(st, p1, q1, q0, p0, col)
		if cap: tri(st, base + Vector3(0, height, 0), q0, q1, col)


## Sagging rope/wire from a to b, as `steps` thin beams.
static func rope(st: SurfaceTool, a: Vector3, b: Vector3, sag: float, thickness: float, col: Color, steps := 6, sway := 0.0) -> void:
	var prev := a
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		beam(st, prev, p, thickness, col, sway)
		prev = p


## Point on the same sag curve (for hanging things off a rope).
static func rope_point(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3:
	return a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)


static func commit(st: SurfaceTool) -> ArrayMesh:
	return st.commit()
