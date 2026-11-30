extends SceneTree
## Ray-traced light bake for the Club Court hall (visual only; scripts/environment/club_court_world.gd).
## Builds the hall on a bare court, turns its meshes into ray targets, and traces from every
## floor texel and every cell of a grid filling the hall:
##   - the LED panels are the lamps: each panel is three sample points on its face, traced
##     directly with a shadow ray (so the trusses and the duct shade the floor under them),
##   - the sky shows through the clerestory openings (a ray that leaves the hall),
##   - every other surface bounces a share of the room's light (one bounce),
##   - surfaces in direct sun (the sun's trace through the windows, with a real shadow ray, so
##     benches, columns and trusses shade it) bounce warm light, baked once for each end of
##     the match (the sun comes in from -x, or from +x after a change of ends).
## Writes assets/club_light/ (Image resources; the world stacks each volume into an
## ImageTexture3D, since a headless bake has no GPU to hold one):
##   volume_a.res  RGBA = light arriving on faces turned +x, -x, +y, -y  (ambient cube), the
##                 y layers stacked down the image (width x, height z per layer)
##   volume_b.res  RGBA = +z, -z, warm sun bounce (sun from -x), (sun from +x)
##   floor.res     RGBA = light on the floor, sun bounce (-x), sun bounce (+x), contact shade
##   bake.json     grid sizes, the reference level and the hall's vertex count (stale check)
## Stored light is relative: 0.5 = the floor's median, so the shaders multiply by 2 * value.
## Run: godot --headless --path . -s tools/bake_club_light.gd   (about a minute)

const OUT_DIR := "res://assets/club_light"
const CELL := 0.5                     # volume grid, m
const FLOOR_TEXEL := 0.1              # floor map, m
const VOL_RAYS := 48
const FLOOR_RAYS := 40
const MAX_DIST := 60.0
# radiance of what a ray finds (relative units)
const LED := 14.0                     # a panel face's brightness (direct light, area-weighted)
const LED_POINTS := 3                 # sample points along each 2.5 m panel
const LED_BEAM := 3.0                 # high-bay optics: brightness falls as cos^this off straight down
const SKY := 1.5
const BOUNCE := 0.45                  # a lit surface's share (albedo x the room's light)
const SUN := 3.0                      # direct sun on a surface, before its albedo
const ALBEDO := 0.5
const CONTACT := 0.9                  # m: what counts as close for the floor's contact shade

class FakeGame extends Node3D:
	var score_left := 0
	var score_right := 0
	func view_flipped() -> bool: return false

var _space: PhysicsDirectSpaceState3D
var _q := PhysicsRayQueryParameters3D.new()
var _lights_rid: RID
var _world
var _to_sun := [Vector3.ZERO, Vector3.ZERO]   # [sun from -x, sun from +x]
var _sphere: Array = []
var _hemi: Array = []
var _lamps: Array = []                # [point on a panel face, its area share]


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var Club = load("res://scripts/environment/club_court_world.gd")
	var game := FakeGame.new()
	root.add_child(game)
	var surface := MeshInstance3D.new()
	surface.name = "CourtSurface"
	surface.mesh = PlaneMesh.new()
	game.add_child(surface)
	var holder := Node3D.new()
	game.add_child(holder)
	_world = Club.new()
	_world.setup(game, holder)
	await process_frame
	_to_sun[0] = Club._to_sun_for(false)
	_to_sun[1] = Club._to_sun_for(true)
	# ray targets: the hall (walls, roof, trusses, furniture), the lamps, the floor
	var hall: MeshInstance3D = _world.get_node("ClubHall")
	var lights: MeshInstance3D = _world.get_node("ClubLights")
	_body(hall.mesh)
	_lights_rid = _body(lights.mesh)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30.0, 1.0, 44.0)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, _world.GROUND_Y - 0.5, 0)
	root.add_child(floor_body)
	await physics_frame
	await physics_frame
	_space = root.get_world_3d().direct_space_state
	_q.collide_with_areas = false
	_q.hit_back_faces = true
	_make_dirs()
	var bays: Array = _world.BAYS
	for x: float in _world.LIGHT_ROWS:
		for i in bays.size() - 1:
			var zc: float = (bays[i] + bays[i + 1]) * 0.5
			for k in LED_POINTS:
				var z := zc + (float(k) + 0.5) / LED_POINTS * 2.5 - 1.25
				_lamps.append([Vector3(x, _world.HEIGHT - 1.6 - 0.03, z), 0.6 * 2.5 / LED_POINTS])
	var half: Vector2 = _world.HALF
	var height: float = _world.HEIGHT
	# ---- the volume
	var nx := int(round(half.x * 2.0 / CELL))
	var ny := int(round(height / CELL))
	var nz := int(round(half.y * 2.0 / CELL))
	var vol := PackedFloat32Array()
	vol.resize(nx * ny * nz * 8)
	for iy in ny:
		for iz in nz:
			for ix in nx:
				var p := Vector3(-half.x + (ix + 0.5) * CELL, (iy + 0.5) * CELL, -half.y + (iz + 0.5) * CELL)
				var v := _trace_cell(p)
				var o := ((iy * nz + iz) * nx + ix) * 8
				for k in 8: vol[o + k] = v[k]
		if iy % 4 == 0: print("volume layer %d / %d  (%.0f s)" % [iy, ny, (Time.get_ticks_msec() - t0) / 1000.0])
	_blur_volume(vol, nx, ny, nz)
	# ---- the floor
	var fw := int(round(half.x * 2.0 / FLOOR_TEXEL))
	var fh := int(round(half.y * 2.0 / FLOOR_TEXEL))
	var flo := PackedFloat32Array()
	flo.resize(fw * fh * 4)
	for j in fh:
		for i in fw:
			var p := Vector3(-half.x + (i + 0.5) * FLOOR_TEXEL, _world.GROUND_Y + 0.02, -half.y + (j + 0.5) * FLOOR_TEXEL)
			var v := _trace_floor(p, i * 7919 + j * 104729)
			var o := (j * fw + i) * 4
			for k in 4: flo[o + k] = v[k]
		if j % 60 == 0: print("floor row %d / %d  (%.0f s)" % [j, fh, (Time.get_ticks_msec() - t0) / 1000.0])
	_blur_floor(flo, fw, fh)
	# ---- normalise: 0.5 = the median light on the open floor (inside the walls' shade band)
	var samples: Array = []
	for j in range(10, fh - 10, 3):
		for i in range(10, fw - 10, 3): samples.append(flo[(j * fw + i) * 4])
	samples.sort()
	var ref: float = maxf(float(samples[samples.size() / 2]), 0.0001)
	var bounce_ref := ref * 0.5      # warm bounce is stored at twice the scale (it is small)
	var vimgs: Array[Image] = []
	var vimgs_b: Array[Image] = []
	for iy in ny:
		var ia := Image.create(nx, nz, false, Image.FORMAT_RGBA8)
		var ib := Image.create(nx, nz, false, Image.FORMAT_RGBA8)
		for iz in nz:
			for ix in nx:
				var o := ((iy * nz + iz) * nx + ix) * 8
				ia.set_pixel(ix, iz, Color(_n(vol[o], ref), _n(vol[o + 1], ref), _n(vol[o + 2], ref), _n(vol[o + 3], ref)))
				ib.set_pixel(ix, iz, Color(_n(vol[o + 4], ref), _n(vol[o + 5], ref), _n(vol[o + 6], bounce_ref), _n(vol[o + 7], bounce_ref)))
		vimgs.append(ia)
		vimgs_b.append(ib)
	var fimg := Image.create(fw, fh, false, Image.FORMAT_RGBA8)
	for j in fh:
		for i in fw:
			var o := (j * fw + i) * 4
			fimg.set_pixel(i, j, Color(_n(flo[o], ref), _n(flo[o + 1], bounce_ref), _n(flo[o + 2], bounce_ref), clampf(flo[o + 3], 0.0, 1.0)))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var ok := ResourceSaver.save(_stack(vimgs), OUT_DIR + "/volume_a.res", ResourceSaver.FLAG_COMPRESS) == OK
	ok = ok and ResourceSaver.save(_stack(vimgs_b), OUT_DIR + "/volume_b.res", ResourceSaver.FLAG_COMPRESS) == OK
	ok = ok and ResourceSaver.save(fimg, OUT_DIR + "/floor.res", ResourceSaver.FLAG_COMPRESS) == OK
	var meta := {"cell": CELL, "grid": [nx, ny, nz], "floor_texel": FLOOR_TEXEL, "floor": [fw, fh], "reference": ref,
		"hall_vertices": hall.mesh.surface_get_array_len(0), "lights_vertices": lights.mesh.surface_get_array_len(0)}
	var f := FileAccess.open(OUT_DIR + "/bake.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "  "))
	f.close()
	print("CLUB LIGHT BAKE %s  volume %dx%dx%d, floor %dx%d, reference %.3f, %.0f s" % ["ok" if ok else "FAILED", nx, ny, nz, fw, fh, ref, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(0 if ok else 1)


## The layers one under another in a single image.
func _stack(layers: Array[Image]) -> Image:
	var w := layers[0].get_width()
	var h := layers[0].get_height()
	var out := Image.create(w, h * layers.size(), false, Image.FORMAT_RGBA8)
	for i in layers.size(): out.blit_rect(layers[i], Rect2i(0, 0, w, h), Vector2i(0, h * i))
	return out


func _n(v: float, ref: float) -> float:
	return clampf(v / ref * 0.5, 0.0, 1.0)


func _body(mesh: Mesh) -> RID:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var tri := mesh.create_trimesh_shape()
	tri.backface_collision = true
	shape.shape = tri
	body.add_child(shape)
	root.add_child(body)
	return body.get_rid()


## Fixed, evenly spread directions: a Fibonacci sphere, and a cosine-weighted hemisphere (up).
func _make_dirs() -> void:
	var golden := PI * (3.0 - sqrt(5.0))
	for i in VOL_RAYS:
		var y := 1.0 - (i + 0.5) / VOL_RAYS * 2.0
		var r := sqrt(1.0 - y * y)
		_sphere.append(Vector3(cos(golden * i) * r, y, sin(golden * i) * r))
	for i in FLOOR_RAYS:
		var u := (i + 0.5) / FLOOR_RAYS
		var r := sqrt(u)
		var a := golden * i
		_hemi.append(Vector3(cos(a) * r, sqrt(1.0 - u), sin(a) * r))


## What one ray from `o` along `d` finds: [neutral light, sun bounce -x, sun bounce +x, distance].
func _ray(o: Vector3, d: Vector3) -> Array:
	_q.from = o
	_q.to = o + d * MAX_DIST
	var hit := _space.intersect_ray(_q)
	if hit.is_empty(): return [SKY, 0.0, 0.0, MAX_DIST]   # out through the window band
	var h: Vector3 = hit.position
	var dist := o.distance_to(h)
	if hit.rid == _lights_rid and h.y > 9.5: return [BOUNCE, 0.0, 0.0, dist]   # lamps: traced directly
	var n: Vector3 = hit.normal
	if n.dot(d) > 0.0: n = -n
	var sun := [0.0, 0.0]
	for s in 2: sun[s] = _sun_on(h, n, _to_sun[s]) * SUN * ALBEDO
	return [BOUNCE, sun[0], sun[1], dist]


## Direct sun on a surface point: facing the sun, the trace lands in the glass, nothing in between.
func _sun_on(h: Vector3, n: Vector3, to_sun: Vector3) -> float:
	var facing := n.dot(to_sun)
	if facing <= 0.02: return 0.0
	var glass_x: float = _world.GLASS_X * (-1.0 if to_sun.x < 0.0 else 1.0)
	var t := (glass_x - h.x) / to_sun.x
	if t < 0.3: return 0.0
	var w := h + to_sun * t
	if w.y < _world.GLASS_Y.x or w.y > _world.GLASS_Y.y or absf(w.z) > _world.HALF.y - 0.45: return 0.0
	var m := absf(fposmod((w.z + _world.HALF.y) / 1.5 + 0.5, 1.0) - 0.5) * 1.5
	if m < 0.04: return 0.0
	_q.from = h + n * 0.03
	_q.to = w - to_sun * 0.3          # stop short of the mullions and the glass frame
	if not _space.intersect_ray(_q).is_empty(): return 0.0
	return facing


func _trace_cell(p: Vector3) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(8)
	var axes := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	var wsum := PackedFloat32Array([0, 0, 0, 0, 0, 0])
	var bl := 0.0
	var br := 0.0
	for d: Vector3 in _sphere:
		var r := _ray(p, d)
		for k in 6:
			var w: float = maxf(d.dot(axes[k]), 0.0)
			out[k] += float(r[0]) * w
			wsum[k] += w
		bl += float(r[1])
		br += float(r[2])
	for k in 6: out[k] /= maxf(wsum[k], 0.0001)
	# the lamps, directly: each face direction takes what reaches it from its side
	for lamp in _lamps:
		var e := _lamp(p, lamp)
		if e.w <= 0.0: continue
		var dir := Vector3(e.x, e.y, e.z)
		for k in 6: out[k] += e.w * maxf(dir.dot(axes[k]), 0.0) * 2.0   # x2: hemisphere-normalised
	out[6] = bl / _sphere.size()
	out[7] = br / _sphere.size()
	return out


func _trace_floor(p: Vector3, seed_i: int) -> PackedFloat32Array:
	var out := PackedFloat32Array([0, 0, 0, 0])
	var rot := Basis(Vector3.UP, float(seed_i % 1000) / 1000.0 * TAU)   # per-texel turn: noise, not stripes
	var close := 0.0
	for d0: Vector3 in _hemi:
		var d: Vector3 = rot * d0
		var r := _ray(p, d)
		out[0] += float(r[0])
		out[1] += float(r[1])
		out[2] += float(r[2])
		if float(r[3]) < CONTACT: close += 1.0 - float(r[3]) / CONTACT
	for k in 3: out[k] /= _hemi.size()
	for lamp in _lamps:
		var e := _lamp(p, lamp)
		if e.w > 0.0: out[0] += e.w * maxf(e.y, 0.0)
	out[3] = 1.0 - close / _hemi.size()
	return out


## Light from one lamp point at p: xyz = the direction to it, w = irradiance before the
## receiver's own cosine (0 if something is in the way). The panel faces straight down.
func _lamp(p: Vector3, lamp: Array) -> Vector4:
	var l: Vector3 = lamp[0]
	var to := l - p
	var r2 := to.length_squared()
	var d := to / sqrt(r2)
	var cos_l := maxf(d.y, 0.0)          # the face looks down: lit below it
	if cos_l <= 0.0: return Vector4(d.x, d.y, d.z, 0.0)
	_q.from = p
	_q.to = l - d * 0.05
	if not _space.intersect_ray(_q).is_empty(): return Vector4(d.x, d.y, d.z, 0.0)
	return Vector4(d.x, d.y, d.z, LED * (LED_BEAM + 1.0) * 0.5 * float(lamp[1]) * pow(cos_l, LED_BEAM) / maxf(r2, 0.25) / PI)


## 3x3x3 blur of the volume (smooths what the fixed ray set leaves between cells).
func _blur_volume(v: PackedFloat32Array, nx: int, ny: int, nz: int) -> void:
	var src := v.duplicate()
	for iy in ny:
		for iz in nz:
			for ix in nx:
				var acc := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
				var c := 0
				for dy in range(-1, 2):
					for dz in range(-1, 2):
						for dx in range(-1, 2):
							var x := ix + dx
							var y := iy + dy
							var z := iz + dz
							if x < 0 or y < 0 or z < 0 or x >= nx or y >= ny or z >= nz: continue
							var o := ((y * nz + z) * nx + x) * 8
							for k in 8: acc[k] += src[o + k]
							c += 1
				var o2 := ((iy * nz + iz) * nx + ix) * 8
				for k in 8: v[o2 + k] = acc[k] / c


## 3x3 blur of the floor channels (the per-texel turns leave fine noise).
func _blur_floor(f: PackedFloat32Array, w: int, h: int) -> void:
	var src := f.duplicate()
	for j in h:
		for i in w:
			for k in 4:
				var s := 0.0
				var c := 0
				for dj in range(-1, 2):
					for di in range(-1, 2):
						var ii := i + di
						var jj := j + dj
						if ii < 0 or jj < 0 or ii >= w or jj >= h: continue
						s += src[(jj * w + ii) * 4 + k]
						c += 1
				f[(j * w + i) * 4 + k] = s / c
