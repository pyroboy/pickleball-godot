extends SceneTree
## Replay film (video tools, step 2): films a saved rally with the game's own replay and photo
## mode camera, from a shot list. It opens the real pause menu > Photo mode, loads the rally
## (scripts/fx/photo_history.gd) and then, for every movie frame, shows the rally at that moment
## and places photo mode's camera and lens (FOV, APERTURE, FOCUS). Nothing in gameplay runs: the
## match is paused, exactly as in photo mode.
##
## What this adds to photo mode's PLAY button:
##  - any speed, with speed ramps: a moment between two recorded ticks is the blend of the two
##    (every joint and the ball), so slow motion is smooth at any frame rate;
##  - a camera that knows the whole rally (the ball's future path), so it can ride the ball,
##    lead it, chase it or orbit a player;
##  - `shutter`: how much motion blur the cards, paddle and ball carry (1 = as in play).
##
## Run: godot --path . --resolution 1080x1920 --fixed-fps 30 --write-movie <film.avi>
##        -s tools/replay_film.gd -- --mobile-runtime --autoplay --doubles --seed=11
##        --rally=/abs/rally_01.rally --shots=/abs/shots.json --film-log=/abs/film.jsonl
##        [--blur=1.4]   the game's "Motion blur strength" setting (0 .. 2), this run only
##        [--looks=id0,id1,id2,id3]   the players' looks by actor id (or "looks" in shots.json)
## Use the seed (and options) the rally was recorded with: the players must be the same.
## The movie also holds the frames before the first shot (the match starting, then the pause):
## film.jsonl says which movie frame (`pf`) belongs to which shot; tools/replay_cut.py cuts by it.
##
## shots.json: {"first_tick": 26, "fps": 30, "shots": [ ... ]}   (first_tick: from track.jsonl)
## A shot (ticks are match ticks, as in track.jsonl):
##   "name": "smash", "from": 1205, "to": 1240,
##   "speed": 1.0  or  [[1205, 1.0], [1222, 0.2], [1230, 0.2], [1240, 1.0]]   (tick, speed)
##   "eye": ANCHOR, "eye_to": ANCHOR     camera position (eye_to: move there over the shot)
##   "orbit": {"around": ANCHOR, "radius": [3.4, 2.8], "height": [0.2, 0.9], "deg": [20, 110]}
##   "look": ANCHOR, "look_to": ANCHOR   what the camera looks at
##   "fov": 50 or [60, 40], "roll": [0, 8] (degrees), "ease": "sine" | "linear" | "in" | "out"
##   "f": 2.8 (aperture; 22 = everything sharp), "focus": ANCHOR (default: what it looks at)
##   "shutter": 1.0, "eye_smooth": 0.0, "look_smooth": 0.15 (seconds of movie time)
##   "first_person": 0 (that player is drawn as the eye-view arms; -1 = nobody)
## ANCHOR: "ball", "player:2", "head:2", "paddle:2", [x, y, z], or
##   {"at": "ball", "lead": 6, "avg": 4, "off": [0, 0.3, 0], "along": -1.2, "side": 0.5, "up": 0.2}
##   lead: ticks into the future (ball only); avg: ticks either side averaged (ball only);
##   along / side / up: metres along the ball's direction of travel, to its right, and up.
## Guide and examples: docs/REPLAY_VIDEO_TOOLS.md

const F_STOPS := [1.4, 2.0, 2.8, 4.0, 5.6, 8.0, 11.0, 16.0, 22.0]

var _game: Node
var _photo: Node
var _history: Node
var _log: FileAccess
var _rally := ""
var _first_tick := 0
var _fps := 30.0
var _shots: Array = []
var _stage := 0
var _wait := 0
var _shot_i := 0
var _frame_k := 0
var _plan: Array = []          # record times (ticks into the rally, fractional) of the current shot's frames
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _blur := -1.0
var _by_actor: Dictionary = {} # actor id -> index in the replay's player list

class Driver extends Node:
	var d
	var late := false
	func _process(_delta: float) -> void:
		if late: d._after_frame()
		else: d._frame()

func _initialize() -> void:
	var shots_path := ""
	var log_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rally="): _rally = arg.trim_prefix("--rally=")
		if arg.begins_with("--shots="): shots_path = arg.trim_prefix("--shots=")
		if arg.begins_with("--film-log="): log_path = arg.trim_prefix("--film-log=")
		if arg.begins_with("--blur="): _blur = float(arg.trim_prefix("--blur="))
		if arg.begins_with("--looks="): _looks = arg.trim_prefix("--looks=").split(",")
	var plan = JSON.parse_string(FileAccess.get_file_as_string(shots_path))
	if not (plan is Dictionary) or not plan.has("shots"):
		push_error("replay_film: cannot read the shot list %s" % shots_path)
		quit(1)
		return
	_first_tick = int(plan.get("first_tick", 0))
	_fps = float(plan.get("fps", 30))
	_shots = plan.shots
	_log = FileAccess.open(log_path, FileAccess.WRITE)
	if _looks.is_empty() and plan.get("looks") is Array: _looks = PackedStringArray(plan.looks)
	_pin_looks()
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	for late in [false, true]:
		var dr := Driver.new()
		dr.d = self
		dr.late = late
		dr.process_mode = Node.PROCESS_MODE_ALWAYS
		dr.process_priority = 100000 if late else -100000   # before / after photo mode's own frame
		root.add_child.call_deferred(dr)

func _fail(why: String) -> void:
	push_error("replay_film: " + why)
	_log.store_line(JSON.stringify({"error": why}))
	_log.flush()
	quit(1)

# ---------------------------------------------------------------- the same four players every run
## The game gives each AI player a random look per run. --looks=id0,id1,id2,id3 (by actor id;
## the ids are in track.jsonl's "looks" row) pins them, from outside the game: while a player's
## card rig is being added, the list of looks it may pick from holds only the wanted one.
var _looks: PackedStringArray = []
var _all_looks: Dictionary = {}
var _look_meta: Dictionary = {}
var _rig_script: Script

func _pin_looks() -> void:
	_rig_script = load("res://scripts/graphics/pixel_card_rig.gd")
	_look_meta = _rig_script._load_meta()
	_all_looks = _look_meta.get("profiles", {})
	node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
	if node.get_script() != _rig_script or _all_looks.is_empty(): return
	var player = node.get("_player")
	var actor: int = int(player.get("actor_id")) if player != null and player.get("actor_id") != null else -1
	var wanted: String = _looks[actor] if actor >= 0 and actor < _looks.size() else ""
	_look_meta["profiles"] = {wanted: _all_looks[wanted]} if _all_looks.has(wanted) else _all_looks

func _looks_in_use(game: Node) -> Array:
	if not _all_looks.is_empty(): _look_meta["profiles"] = _all_looks
	var out: Array = []
	for p in game.get_players():
		var rig: Node = game.get_node_or_null("PixelCards_%d" % p.get_instance_id())
		out.append([p.get_actor_id(), str(rig.get_meta("sprite_profile", "")) if rig != null else ""])
	return out

## The game's "Motion blur strength" setting (0 .. 2) for this run only: set in memory and
## announced, never saved to the settings file.
func _set_blur(value: float) -> void:
	var settings: Node = root.get_node_or_null("Settings")
	var config = settings.get("_config") if settings != null else null
	if config == null: return
	config.set_value("video", "motion_smear", value)
	settings.settings_changed.emit("video.motion_smear", value)

# ---------------------------------------------------------------- opening photo mode
func _frame() -> void:
	match _stage:
		0:
			if is_instance_valid(_game) and _game.is_inside_tree() and _game.get("ball") != null and _game.get_players().size() >= 2:
				current_scene = _game
				if _blur >= 0.0: _set_blur(_blur)
				_stage = 1
				_wait = 45   # let the match draw its first frames (cards, court) before pausing
		1:
			_wait -= 1
			if _wait > 0: return
			root.get_node("PauseController").open()
			_stage = 2
			_wait = 8
		2:
			_wait -= 1
			if _wait > 0: return
			var menu = root.get_node("PauseController").get("_menu")
			if not is_instance_valid(menu): return _fail("the pause menu did not open")
			menu._on_photo_mode()
			_photo = menu.get("_photo_mode")
			if not is_instance_valid(_photo): return _fail("photo mode did not open")
			_stage = 3
			_wait = 20   # photo mode checks its distance map over a few frames
		3:
			_wait -= 1
			if _wait > 0: return
			_photo._hide_panel()
			_photo.set("_logo_on", false)
			_photo._place()
			_history = _photo.get("_history")
			if _history == null: return _fail("this build has no rally replay (photo_history)")
			_photo._pick_rally(_rally)
			if not bool(_history.viewing_saved): return _fail("the rally does not load here (other players or match setup?): %s" % _rally)
			var players: Array = _history.get("_players")
			for i in players.size(): _by_actor[int(players[i].get_actor_id())] = i
			_log.store_line(JSON.stringify({"rally": _rally, "ticks": _count(), "first_tick": _first_tick, "fps": _fps,
				"native": _history.get("_native") != null, "looks": _looks_in_use(_game), "size": [root.size.x, root.size.y]}))
			_stage = 4
			_start_shot()
		4:
			_film_frame()
		5:
			_wait -= 1
			if _wait > 0: return
			_log.flush()
			if is_instance_valid(_photo): _photo.finish()
			quit()

## After photo mode's own frame: it lowers the focus blur's quality while the view moves (for
## speed on a phone); a film takes the full quality every frame.
func _after_frame() -> void:
	if _stage != 4 or not is_instance_valid(_photo): return
	var material = _photo.get("_blur_material")
	if material != null: material.set_shader_parameter("taps", _photo.TAPS_STILL)

# ---------------------------------------------------------------- the rally at a moment
func _count() -> int:
	return int(_history.count())

func _apply_tick(i: int) -> void:
	i = clampi(i, 0, _count() - 1)
	var native = _history.get("_native")
	if native != null:
		native.apply(i)
		return
	var record: Array = _history.get("_records")[i]
	var all: Array = _history.get("_joints")
	for p in all.size():
		var joints: Array = all[p]
		var row: Array = record[0][p]
		for j in mini(joints.size(), row.size()): (joints[j] as Node3D).global_transform = row[j]

func _read_pose() -> Array:
	var out: Array = []
	for joints in _history.get("_joints"):
		var row: Array[Transform3D] = []
		for joint: Node3D in joints: row.append(joint.global_transform)
		out.append(row)
	return out

## Every joint at record time `tf` (ticks into the rally): the blend of the two ticks around it.
func _pose(tf: float) -> void:
	tf = clampf(tf, 0.0, float(_count() - 1))
	var i: int = int(floor(tf))
	var f: float = tf - float(i)
	_apply_tick(i)
	if f < 0.002 or i + 1 >= _count(): return
	var a: Array = _read_pose()
	_apply_tick(i + 1)
	var b: Array = _read_pose()
	var all: Array = _history.get("_joints")
	for p in all.size():
		var joints: Array = all[p]   # parents before children
		for j in joints.size(): (joints[j] as Node3D).global_transform = (a[p][j] as Transform3D).interpolate_with(b[p][j], f)

## Ball record at a whole tick: [position, blur motion, hole turn].
func _ball_tick(i: int) -> Array:
	i = clampi(i, 0, _count() - 1)
	var native = _history.get("_native")
	if native != null:
		var b: PackedFloat32Array = native.ball(i)
		if b.size() == 15:
			return [Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), Basis(Vector3(b[6], b[7], b[8]), Vector3(b[9], b[10], b[11]), Vector3(b[12], b[13], b[14]))]
		return [Vector3.ZERO, Vector3.ZERO, Basis.IDENTITY]
	var record: Array = _history.get("_records")[i]
	return [record[1], record[2] if record[2] is Vector3 else Vector3.ZERO, record[3] if record[3] is Basis else Basis.IDENTITY]

func _ball(tf: float) -> Vector3:
	tf = clampf(tf, 0.0, float(_count() - 1))
	var i: int = int(floor(tf))
	return (_ball_tick(i)[0] as Vector3).lerp(_ball_tick(i + 1)[0], tf - float(i))

## The ball's direction of travel around `tf` (unit; flat = on the ground plane).
func _ball_dir(tf: float, flat: bool) -> Vector3:
	var d: Vector3 = _ball(tf + 2.0) - _ball(tf - 2.0)
	if flat: d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3(0, 0, -1)

## Shows record time `tf`: the two moments before it are drawn first, as ticks, so the cards and
## the paddle carry that moment's motion blur (as photo_history.show_back does); `shutter` is how
## far back those two moments are, in ticks (1 = the blur of real play).
func _show(tf: float, shutter: float) -> void:
	var players: Array = _history.get("_players")
	var rigs: Array = []
	var skins: Array = []
	for player in players:
		rigs.append(_history._rig(player))
		skins.append(_history._skin(player))
	# Skirt cloth follows the replay as in photo mode (photo_history.show_back): stepped tick by tick
	# up to the shown tick (restarting at rest a little earlier after a jump back or between shots).
	_history._step_skirts(rigs, int(floor(clampf(tf, 0.0, float(_count() - 1)))), _count())
	var gap: float = maxf(shutter, 0.02)
	var paddle_before: Array = []
	for back in [2.0, 1.0, 0.0]:
		if back == 0.0:
			for player in players: paddle_before.append((player.paddle_node as Node3D).global_transform)
		_pose(tf - back * gap)
		for rig in rigs:
			if rig == null: continue
			rig.photo_tick = true
			rig._draw_cards(1.0 / float(Engine.physics_ticks_per_second))
			rig.photo_tick = false
	for index in players.size():
		if skins[index] != null: skins[index].photo_sweep(paddle_before[index], (players[index].paddle_node as Node3D).global_transform)
	var c: float = clampf(tf, 0.0, float(_count() - 1))
	var i: int = int(floor(c))
	var a: Array = _ball_tick(i)
	var b: Array = _ball_tick(i + 1)
	var f: float = c - float(i)
	var turn: Basis = Basis((a[2] as Basis).orthonormalized().get_rotation_quaternion().slerp((b[2] as Basis).orthonormalized().get_rotation_quaternion(), f))
	_history._show_ball((a[0] as Vector3).lerp(b[0], f), (a[1] as Vector3).lerp(b[1], f) * clampf(shutter, 0.0, 3.0), turn, true)

# ---------------------------------------------------------------- shots
static func _ease(kind: String, x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	match kind:
		"linear": return x
		"in": return x * x
		"out": return 1.0 - (1.0 - x) * (1.0 - x)
	return 0.5 - 0.5 * cos(PI * x)

static func _pair(value, fallback: float) -> Array:
	if value is Array and value.size() >= 2: return [float(value[0]), float(value[1])]
	if value is float or value is int: return [float(value), float(value)]
	return [fallback, fallback]

func _speed_at(shot: Dictionary, tick: float) -> float:
	var sp = shot.get("speed", 1.0)
	if sp is float or sp is int: return maxf(float(sp), 0.01)
	var keys: Array = sp
	if keys.is_empty(): return 1.0
	if tick <= float(keys[0][0]): return maxf(float(keys[0][1]), 0.01)
	for k in range(1, keys.size()):
		if tick <= float(keys[k][0]):
			var u: float = (tick - float(keys[k - 1][0])) / maxf(float(keys[k][0]) - float(keys[k - 1][0]), 0.001)
			return maxf(lerpf(float(keys[k - 1][1]), float(keys[k][1]), u), 0.01)
	return maxf(float(keys[-1][1]), 0.01)

func _start_shot() -> void:
	if _shot_i >= _shots.size():
		_stage = 5
		_wait = 3
		return
	var shot: Dictionary = _shots[_shot_i]
	_plan.clear()
	var tick: float = float(shot.get("from", _first_tick))
	var to: float = float(shot.get("to", tick + 30.0))
	var step: float = float(Engine.physics_ticks_per_second) / _fps
	while tick <= to and _plan.size() < 20000:
		_plan.append(tick - float(_first_tick))
		tick += _speed_at(shot, tick) * step
	_frame_k = 0
	var players: Array = _history.get("_players")
	var fp: int = int(shot.get("first_person", -1))
	for i in players.size():
		var rig = _history._rig(players[i])
		if rig != null: rig.first_person = int(players[i].get_actor_id()) == fp

func _joint(kind: String, actor: int) -> Node3D:
	if not _by_actor.has(actor): return null
	var player: Node = _history.get("_players")[_by_actor[actor]]
	match kind:
		"head": return player.body_pivot.get_node_or_null("TorsoMesh/HeadMesh")
		"paddle": return player.paddle_node
	return player.body_pivot

## A point in the world for an anchor, at record time `tf` (the players are already posed there).
func _anchor(spec, tf: float) -> Vector3:
	if spec is Array and spec.size() >= 3: return Vector3(float(spec[0]), float(spec[1]), float(spec[2]))
	var d: Dictionary = spec if spec is Dictionary else {"at": str(spec)}
	var at: String = str(d.get("at", "ball"))
	var t: float = tf + float(d.get("lead", 0.0))
	var p := Vector3.ZERO
	if at == "ball":
		var avg: int = int(d.get("avg", 0))
		if avg > 0:
			for k in range(-avg, avg + 1): p += _ball(t + float(k))
			p /= float(2 * avg + 1)
		else:
			p = _ball(t)
	elif at == "point":
		var q: Array = d.get("p", [0, 0, 0])
		p = Vector3(float(q[0]), float(q[1]), float(q[2]))
	else:
		var parts: PackedStringArray = at.split(":")
		var node: Node3D = _joint(parts[0], int(parts[1]) if parts.size() > 1 else 0)
		if node != null: p = node.global_position
	var off: Array = d.get("off", [0, 0, 0])
	p += Vector3(float(off[0]), float(off[1]), float(off[2]))
	if d.has("along") or d.has("side"):
		var dir: Vector3 = _ball_dir(t, not bool(d.get("along3d", false)))
		var right: Vector3 = dir.cross(Vector3.UP)
		right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
		p += dir * float(d.get("along", 0.0)) + right * float(d.get("side", 0.0))
	p.y += float(d.get("up", 0.0))
	return p

func _film_frame() -> void:
	var shot: Dictionary = _shots[_shot_i]
	if _frame_k >= _plan.size():
		_shot_i += 1
		_start_shot()
		if _stage != 4: return
		shot = _shots[_shot_i]
	var tf: float = _plan[_frame_k]
	var u: float = _ease(str(shot.get("ease", "sine")), float(_frame_k) / maxf(float(_plan.size() - 1), 1.0))
	_show(tf, float(shot.get("shutter", 1.0)))
	# Camera position.
	var eye: Vector3
	if shot.has("orbit"):
		var o: Dictionary = shot.orbit
		var around: Vector3 = _anchor(o.get("around", "ball"), tf)
		var radius: Array = _pair(o.get("radius"), 3.0)
		var height: Array = _pair(o.get("height"), 0.5)
		var deg: Array = _pair(o.get("deg"), 0.0)
		var ang: float = deg_to_rad(lerpf(deg[0], deg[1], u))
		eye = around + Vector3(sin(ang), 0.0, cos(ang)) * lerpf(radius[0], radius[1], u) + Vector3.UP * lerpf(height[0], height[1], u)
	else:
		eye = _anchor(shot.get("eye", [0, 6, 13]), tf)
		if shot.has("eye_to"): eye = eye.lerp(_anchor(shot.eye_to, tf), u)
	var look: Vector3 = _anchor(shot.get("look", "ball"), tf)
	if shot.has("look_to"): look = look.lerp(_anchor(shot.look_to, tf), u)
	var dt: float = 1.0 / _fps
	var es: float = float(shot.get("eye_smooth", 0.0))
	var ls: float = float(shot.get("look_smooth", 0.0))
	_eye = eye if _frame_k == 0 or es <= 0.0 else _eye.lerp(eye, 1.0 - exp(-dt / es))
	_look = look if _frame_k == 0 or ls <= 0.0 else _look.lerp(look, 1.0 - exp(-dt / ls))
	var at: Vector3 = _eye.clamp(_photo.BOUNDS_MIN, _photo.BOUNDS_MAX)   # photo mode's own limits
	var aim: Vector3 = _look
	if aim.distance_to(at) < 0.05: aim = at + Vector3(0, 0, -1)
	var up: Vector3 = Vector3.UP if absf((aim - at).normalized().dot(Vector3.UP)) < 0.995 else Vector3(0, 0, -1)
	var cam: Camera3D = _photo.get("_camera")
	var xf: Transform3D = Transform3D(Basis.IDENTITY, at).looking_at(aim, up)
	var roll: Array = _pair(shot.get("roll"), 0.0)
	var roll_now: float = lerpf(roll[0], roll[1], u)
	if absf(roll_now) > 0.01: xf.basis = xf.basis.rotated(xf.basis.z, deg_to_rad(roll_now))
	cam.global_transform = xf
	_photo._read_angles()
	# Lens: photo mode's own controls (the sliders keep its labels true), then the exact FOV.
	var fov: Array = _pair(shot.get("fov"), 55.0)
	var fov_now: float = clampf(lerpf(fov[0], fov[1], u), 5.0, 120.0)
	_photo.get("_fov_slider").set_value_no_signal(clampf(fov_now, _photo.FOV_MIN, _photo.FOV_MAX))
	_photo.get("_zoom_slider").set_value_no_signal(1.0)
	cam.fov = fov_now
	var stop: float = float(shot.get("f", 22.0))
	var stop_i := 0
	for k in F_STOPS.size():
		if absf(F_STOPS[k] - stop) < absf(F_STOPS[stop_i] - stop): stop_i = k
	_photo.get("_aperture_slider").set_value_no_signal(stop_i)
	var focus_spec = shot.get("focus", null)
	var focus_m: float
	if focus_spec is float or focus_spec is int: focus_m = float(focus_spec)
	else: focus_m = (((_anchor(focus_spec, tf) if focus_spec != null else aim)) - at).dot(-cam.global_basis.z)
	_photo.get("_focus_slider").set_value_no_signal(clampf(focus_m, _photo.FOCUS_MIN, _photo.FOCUS_MAX))
	_photo._update_lens()
	_photo.set("_dirty", true)   # photo mode redraws the cards for this view and refreshes its distance map
	var ball: Vector3 = _ball(tf)
	var screen: Array = []
	if not cam.is_position_behind(ball):
		var sp: Vector2 = cam.unproject_position(ball)
		var vis: Vector2 = root.get_visible_rect().size
		screen = [snappedf(sp.x / vis.x, 0.001), snappedf(sp.y / vis.y, 0.001)]
	_log.store_line(JSON.stringify({"pf": Engine.get_process_frames(), "shot": str(shot.get("name", "shot%d" % _shot_i)), "i": _shot_i, "k": _frame_k,
		"tick": snappedf(tf + float(_first_tick), 0.001), "sp": snappedf(_speed_at(shot, tf + float(_first_tick)), 0.001),
		"eye": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)], "fov": snappedf(fov_now, 0.1),
		"ball": screen, "ball_m": snappedf(ball.distance_to(at), 0.01)}))
	_frame_k += 1
