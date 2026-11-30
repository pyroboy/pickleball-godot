extends MultiMeshInstance3D
## Effects sprites (visual only; docs/EFFECTS_PLAN.md shared core 2): flipbook quads from the
## sheet assets/fx/fx_sheet.png (drawn by tools/make_fx_sheet.py, layout SHEET below kept in
## step with it). One pooled MultiMesh per instance of this node: camera-facing (contact flashes)
## or, with `flat`, lying on the court (scuffs, skids). Shown at one sheet texel per render pixel
## at any distance, so the art stays crisp. Runs on game time in _process: a pause holds it.

const SHEET_TEXTURE := preload("res://assets/fx/fx_sheet.png")
const SpriteShader := preload("res://shaders/fx_sprite.gdshader")
const SHEET_SIZE := Vector2(192.0, 96.0)
# name: [x, y, cell w, cell h, frames] in sheet pixels (tools/make_fx_sheet.py SHEET)
const SHEET := {
	"puff": [0, 0, 16, 16, 3],
	"star_small": [48, 0, 16, 16, 3],
	"star": [0, 16, 16, 16, 4],
	"scuff": [64, 16, 16, 16, 1],
	"skid": [80, 16, 32, 16, 1],
	"tick": [112, 16, 16, 16, 3],
	"burst": [0, 32, 32, 32, 6],
	"shock": [0, 64, 32, 32, 4],
}

var pool := 24
var flat := false
var alive := 0
var _name: Array[String] = []
var _at: PackedVector3Array = PackedVector3Array()
var _tint: PackedColorArray = PackedColorArray()
var _age: PackedFloat32Array = PackedFloat32Array()
var _fps: PackedFloat32Array = PackedFloat32Array()
var _hold: PackedFloat32Array = PackedFloat32Array()   # s the last frame stays, then fades
var _fade: PackedFloat32Array = PackedFloat32Array()   # s of fading after the hold
var _size: PackedFloat32Array = PackedFloat32Array()   # texel scale (1 = one render pixel), or metres per texel when flat
var _yaw: PackedFloat32Array = PackedFloat32Array()
var _next := 0
var _px_angle := 0.004

func _init(pool_size := 24, lie_flat := false) -> void:
	pool = pool_size
	flat = lie_flat
	name = "FxDecals" if flat else "FxSprites"
	for i in pool:
		_name.append("")
	_at.resize(pool)
	_tint.resize(pool)
	_age.resize(pool)
	_fps.resize(pool)
	_hold.resize(pool)
	_fade.resize(pool)
	_size.resize(pool)
	_yaw.resize(pool)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = pool
	mm.visible_instance_count = 0
	mm.mesh = QuadMesh.new()
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = SpriteShader
	m.set_shader_parameter("sheet", SHEET_TEXTURE)
	m.set_shader_parameter("lie_flat", flat)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-20, -2, -30), Vector3(40, 14, 60))
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

## Plays sprite `sprite` at `at`. `fps` frames a second; the last frame holds `hold` s then fades
## over `fade` s. `size`: texels per render pixel (billboards) or metres per texel (flat).
func play(sprite: String, at: Vector3, tint: Color, fps := 24.0, size := 1.0, hold := 0.0, fade := 0.0, yaw := 0.0) -> int:
	if not SHEET.has(sprite): return -1
	var i := _next
	_next = (_next + 1) % pool
	_name[i] = sprite
	_at[i] = at
	_tint[i] = tint
	_age[i] = 0.0
	_fps[i] = maxf(fps, 1.0)
	_hold[i] = hold
	_fade[i] = fade
	_size[i] = size
	_yaw[i] = yaw
	return i

## Total seconds a sprite shows.
static func duration(sprite: String, fps: float, hold: float, fade: float) -> float:
	return float(SHEET[sprite][4]) / maxf(fps, 1.0) + hold + fade

func clear() -> void:
	for i in pool: _name[i] = ""
	alive = 0
	multimesh.visible_instance_count = 0

func count_playing(sprite: String) -> int:
	var n := 0
	for i in pool:
		if _name[i] == sprite: n += 1
	return n

func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	step(delta, get_viewport().get_camera_3d() if is_inside_tree() else null)
	if alive > 0: PerfMonitor.record("fx_sprites", Time.get_ticks_usec() - t0)

func step(delta: float, cam: Camera3D) -> void:
	var mm := multimesh
	var shown := 0
	var cam_at := Vector3.ZERO
	if cam != null:
		cam_at = cam.get_global_transform_interpolated().origin
		var vp := get_viewport()
		var rows: float = maxf(float(vp.get_visible_rect().size.y) * clampf(vp.scaling_3d_scale, 0.1, 1.0), 120.0)
		_px_angle = 2.0 * tan(deg_to_rad(cam.fov) * 0.5) / rows
	for i in pool:
		var sprite: String = _name[i]
		if sprite == "": continue
		_age[i] += delta
		var entry: Array = SHEET[sprite]
		var frames: int = int(entry[4])
		var run: float = float(frames) / _fps[i]
		if _age[i] >= run + _hold[i] + _fade[i]:
			_name[i] = ""
			continue
		var f: int = mini(int(_age[i] * _fps[i]), frames - 1)
		var alpha := 1.0
		if _age[i] > run + _hold[i] and _fade[i] > 0.0: alpha = 1.0 - (_age[i] - run - _hold[i]) / _fade[i]
		var w: float = float(entry[2])
		var h: float = float(entry[3])
		var basis: Basis
		if flat:
			basis = Basis(Vector3.UP, _yaw[i]) * Basis(Vector3.RIGHT, -PI * 0.5)
			basis = basis.scaled_local(Vector3(w * _size[i], h * _size[i], 1.0))
		else:
			var dist: float = _at[i].distance_to(cam_at) if cam != null else 8.0
			var texel: float = dist * _px_angle * _size[i]
			basis = Basis.IDENTITY.scaled(Vector3(w * texel, h * texel, 1.0))
		mm.set_instance_transform(shown, Transform3D(basis, _at[i]))
		var c: Color = _tint[i]
		c.a = alpha
		mm.set_instance_color(shown, c)
		mm.set_instance_custom_data(shown, Color((float(entry[0]) + w * f) / SHEET_SIZE.x, float(entry[1]) / SHEET_SIZE.y, w / SHEET_SIZE.x, h / SHEET_SIZE.y))
		shown += 1
	mm.visible_instance_count = shown
	alive = shown
