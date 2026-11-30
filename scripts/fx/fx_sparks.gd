extends MultiMeshInstance3D
## Welding-style sparks (visual only; docs/EFFECTS_PLAN.md shared core 3). A fixed pool of short
## lines, each stretched along its own velocity: born white, cooling to yellow and orange (never
## a dull red, which vanishes on the green run-off and the maple), pulled by gravity and air drag,
## one bounce off the court losing most of its speed, then sliding to a stop as it fades (about a
## second for a Big hit).
## Pooled (POOL lines, the oldest is reused), one MultiMesh, own RNG: the seeded AI's global
## generator is never drawn from. Runs in _process on game time, so a pause holds it.

const POOL := 64
const GRAVITY := 7.0          # a little floaty: the sparks hang long enough to enjoy
const DRAG := 1.8               # 1/s
const BOUNCE := 0.32            # vertical speed kept off the court
const SKID := 0.45              # floor speed kept at the bounce
const MIN_PIXELS := 1.6         # a line is never thinner than this many render pixels
const COLORS := [Color(1.0, 1.0, 0.94), Color(1.0, 0.92, 0.45), Color(1.0, 0.62, 0.2), Color(0.96, 0.46, 0.12)]

var floor_y := 0.075
var alive := 0                  # lines shown last step (tests, perf)
var _pos: PackedVector3Array = PackedVector3Array()
var _vel: PackedVector3Array = PackedVector3Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _bounced: PackedByteArray = PackedByteArray()
var _next := 0
var _rng := RandomNumberGenerator.new()
var _px_angle := 0.004          # radians per render pixel (set from the camera each step)

func _init() -> void:
	name = "FxSparks"
	_rng.seed = 90211   # fixed: the look repeats, and the global RNG is never touched
	_pos.resize(POOL)
	_vel.resize(POOL)
	_age.resize(POOL)
	_life.resize(POOL)
	_bounced.resize(POOL)
	for i in POOL:
		_age[i] = 1.0
		_life[i] = 0.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = POOL
	mm.visible_instance_count = 0
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.0, 1.0)   # scaled per line: thickness x thickness x length
	mm.mesh = box
	multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-20, -2, -30), Vector3(40, 14, 60))
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

## Throw `count` sparks from `at`, around `direction` (any length) within `spread_deg`, at
## `speed_min`..`speed_max` m/s, each living `life_min`..`life_max` s.
func burst(at: Vector3, direction: Vector3, count: int, spread_deg: float, speed_min: float, speed_max: float, life_min := 0.8, life_max := 1.4) -> void:
	var forward := direction.normalized() if direction.length() > 0.01 else Vector3.UP
	var side := forward.cross(Vector3.UP)
	if side.length() < 0.1: side = forward.cross(Vector3.RIGHT)
	side = side.normalized()
	for k in count:
		var i := _next
		_next = (_next + 1) % POOL
		var d := forward.rotated(side, deg_to_rad(_rng.randf_range(0.0, spread_deg)))
		d = d.rotated(forward, _rng.randf_range(0.0, TAU))
		_pos[i] = at
		_vel[i] = d * _rng.randf_range(speed_min, speed_max) + Vector3.UP * _rng.randf_range(0.4, 1.4)
		_age[i] = 0.0
		_life[i] = _rng.randf_range(life_min, life_max)
		_bounced[i] = 0

func clear() -> void:
	for i in POOL: _age[i] = _life[i] + 1.0
	alive = 0
	multimesh.visible_instance_count = 0

func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	step(delta, cam)
	if alive > 0: PerfMonitor.record("fx_sparks", Time.get_ticks_usec() - t0)

## Moves and draws every live spark. `cam` may be null (tests): then lines keep a fixed width.
func step(delta: float, cam: Camera3D) -> void:
	var mm := multimesh
	var shown := 0
	var cam_at := Vector3.ZERO
	if cam != null:
		cam_at = cam.get_global_transform_interpolated().origin
		var rows: float = maxf(float(get_viewport().get_visible_rect().size.y) * _render_share(), 120.0)
		_px_angle = 2.0 * tan(deg_to_rad(cam.fov) * 0.5) / rows
	var keep: float = exp(-DRAG * delta)
	for i in POOL:
		if _age[i] >= _life[i]: continue
		_age[i] += delta
		if _age[i] >= _life[i]: continue
		var v: Vector3 = _vel[i]
		v.y -= GRAVITY * delta
		v *= keep
		var p: Vector3 = _pos[i] + v * delta
		if p.y < floor_y:
			p.y = floor_y
			if _bounced[i] == 0 and v.y < -0.3:
				v = Vector3(v.x * SKID, -v.y * BOUNCE, v.z * SKID)
				_bounced[i] = 1
			else:
				v = Vector3(v.x * 0.9, 0.0, v.z * 0.9)   # sliding on the court
		_pos[i] = p
		_vel[i] = v
		var share: float = _age[i] / _life[i]
		var speed: float = v.length()
		var length: float = clampf(speed * 0.022, 0.04, 0.2)
		var dist: float = p.distance_to(cam_at) if cam != null else 8.0
		var thick: float = maxf(0.012, dist * _px_angle * MIN_PIXELS)
		var along: Vector3 = v / speed if speed > 0.05 else Vector3.RIGHT
		var up := Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT
		var basis := Basis.looking_at(along, up).scaled(Vector3(thick, thick, maxf(length, thick)))
		mm.set_instance_transform(shown, Transform3D(basis, p - along * length * 0.5))
		mm.set_instance_color(shown, spark_color(share))
		shown += 1
	mm.visible_instance_count = shown
	alive = shown

## Colour over a spark's life (0 = born): white, yellow, orange, fading out at the end.
static func spark_color(share: float) -> Color:
	var s: float = clampf(share, 0.0, 1.0) * float(COLORS.size() - 1)
	var k: int = mini(int(s), COLORS.size() - 2)
	var c: Color = (COLORS[k] as Color).lerp(COLORS[k + 1], s - float(k))
	c.a = 1.0 - smoothstep(0.6, 1.0, share)
	return c

func _render_share() -> float:
	# The 3D view is drawn at a share of the screen (graphics/pixel_post.gd: the root viewport's
	# own 3D scaling, 1/3 by default).
	var vp := get_viewport()
	return clampf(vp.scaling_3d_scale, 0.1, 1.0) if vp != null else 1.0 / 3.0
