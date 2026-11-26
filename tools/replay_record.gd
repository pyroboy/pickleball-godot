extends SceneTree
## Replay recorder (video tools, step 1): plays a seeded all-AI doubles match through the game's
## own camera and saves every rally as a replay file in the game's own format (the one photo
## mode plays, scripts/fx/photo_history.gd), outside the game's user folder. Also writes a track
## of the match (ticks, states, ball, players, hits with speed) so shots can be planned from data.
## With --write-movie the same run is the gameplay take: HUD on, real speed, the chosen camera.
## Run: godot --path . --resolution 1080x1920 --fixed-fps 30 [--write-movie <take.avi>]
##        -s tools/replay_record.gd -- --mobile-runtime --autoplay --doubles --seed=11
##        --rec-out=/abs/dir [--rec-ticks=1500] [--cam-mode=0] [--looks=id0,id1,id2,id3] [--hide=line,buttons] [--blur=1.4]
##        [--names=random | name0,,name2]  [--touch=1]
##   --names: player name tags by actor id in place of PARTNER / OPP (empty = keep; "random" names
##   your pair). --touch=1: the on-screen stick and HIT button are drawn as if held, following what
##   the player in your seat really does (its movement, its swing charge). Drawing only: the seat is
##   still the AI, so say "AI vs AI" wherever the take is shown.
##   --blur: the game's "Motion blur strength" setting (0 .. 2) for this run only (not saved).
##   --hide: line = the height line under the ball; buttons = the photo and REC buttons (the game's
##   own "photo button" setting hides the same two). Drawing only: check the hits still match.
##   --cam-mode: 0 Center + serve, 1 Third person, 2 POV: ball lock, 3 First person.
## -> <dir>/rally_NN.rally, <dir>/track.jsonl (rows: frames {pf,t,st,b,p}, hits {hit,...},
##    rallies {rally,file,first_tick,ticks}). A rally's record k is physics tick first_tick + k.
## Film a replay with tools/replay_film.gd; cut with tools/replay_cut.py. Guide: docs/REPLAY_VIDEO_TOOLS.md

var _game: Node
var _f: FileAccess
var _out := ""
var _ticks := 1500
var _cam_mode := -1
var _on := false
var _rallies := 0
var _serve_tick := -1
var _last_state := -1
var _score := Vector2i(-1, -1)
var _hide: PackedStringArray = []
var _blur := -1.0
var _names: PackedStringArray = []
var _touch := false
var _touch_stick := Vector2.ZERO
var _touch_charge := 0.0
const RANDOM_NAMES := ["migs_07", "dinkqueen", "kitchen_kev", "lobster_jun", "ate_joy", "smashley", "tito_ben", "pickle_rae"]

class Driver extends Node:
	var d
	var early := false
	func _process(_delta: float) -> void:
		if early: d._early()
		else: d._frame()
	func _physics_process(_delta: float) -> void: d._physics()

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rec-out="): _out = arg.trim_prefix("--rec-out=")
		if arg.begins_with("--rec-ticks="): _ticks = int(arg.trim_prefix("--rec-ticks="))
		if arg.begins_with("--cam-mode="): _cam_mode = int(arg.trim_prefix("--cam-mode="))
		if arg.begins_with("--names="): _names = arg.trim_prefix("--names=").split(",", true)
		if arg == "--touch=1": _touch = true
		if arg.begins_with("--blur="): _blur = float(arg.trim_prefix("--blur="))
		if arg.begins_with("--hide="): _hide = arg.trim_prefix("--hide=").split(",")
		if arg.begins_with("--looks="): _looks = arg.trim_prefix("--looks=").split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	_pin_looks()
	_f = FileAccess.open(_out.path_join("track.jsonl"), FileAccess.WRITE)
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var dr := Driver.new()
	dr.d = self
	dr.process_mode = Node.PROCESS_MODE_ALWAYS
	dr.process_priority = 10000
	dr.process_physics_priority = 200000   # after the replay recorder's own tick
	root.add_child.call_deferred(dr)
	var first := Driver.new()
	first.d = self
	first.early = true
	first.process_mode = Node.PROCESS_MODE_ALWAYS
	first.process_priority = -10000   # before the game's own shot label reads the plan
	first.set_physics_process(false)
	root.add_child.call_deferred(first)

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

func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]

## A hit is written a frame later, as the game's own shot label does it (fx/match_feel.gd): the
## velocity is final then. The shot's plan (ball meta "shot_profile") is read before the label
## code consumes it; nothing is removed or changed.
var _pending: Dictionary = {}
var _rally_hits := 1

func _on_hit(actor_id: int, team: int, _side: int) -> void:
	_flush_hit()
	_pending = {"hit": actor_id, "team": team, "tick": Engine.get_physics_frames(), "pos": _game.ball.global_position, "profile": _peek_profile()}

func _peek_profile() -> Dictionary:
	var profile = _game.ball.get_meta("shot_profile") if _game.ball.has_meta("shot_profile") else null
	return (profile as Dictionary).duplicate() if profile is Dictionary else {}

func _early() -> void:
	if _on and not _pending.is_empty() and (_pending.profile as Dictionary).is_empty(): _pending.profile = _peek_profile()

func _flush_hit() -> void:
	if _pending.is_empty(): return
	var vel: Vector3 = _game.ball.linear_velocity
	var at: Vector3 = _pending.pos
	var hitter = _game.get_player_by_actor_id(int(_pending.hit))
	var depth: float = absf(hitter.global_position.z) if hitter != null else 6.0
	_rally_hits += 1
	var shot: String = "SERVE" if _rally_hits == 1 else load("res://scripts/shot_names.gd").classify(_pending.profile, vel, bool(_game.ball.was_volley), _rally_hits, depth, at.y)
	_f.store_line(JSON.stringify({"hit": _pending.hit, "team": _pending.team, "tick": _pending.tick,
		"pos": _v(at), "vel": _v(vel), "mph": snappedf(vel.length() * 2.23694, 0.1), "shot": shot}))
	_pending = {}

## The rally that just ended, written where we want it (the game's own writer keeps its files
## in the user folder and only the newest ten).
func _on_rally_ready(_seconds: float) -> void:
	var history: Node = _game.get("photo_history")
	if history == null or not history.has_unsaved_rally(): return
	_rallies += 1
	var path: String = _out.path_join("rally_%02d.rally" % _rallies)
	var native = history.get("_native")
	var ticks := 0
	if native != null:
		ticks = int(native.finished_ticks())
		native.save_finished(path, Engine.physics_ticks_per_second)
	else:
		var last: Array = history.get("_last_rally")
		ticks = last.size()
		_write_script_rally(path, last)
	# The record ends on this tick and holds `ticks` ticks: the whole rally from the tick its serve
	# began, or only the newest minute of a longer one (the recorder's own limit).
	var end_tick: int = Engine.get_physics_frames()
	_f.store_line(JSON.stringify({"rally": _rallies, "file": path, "first_tick": end_tick - ticks + 1, "ticks": ticks,
		"end_tick": end_tick, "serve_tick": _serve_tick}))
	_f.flush()

## Same layout as photo_history.gd save_last_rally (script path, when the native library is off).
func _write_script_rally(path: String, records: Array) -> void:
	var file := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null or records.is_empty(): return
	var rows: Array = records[0][0]
	file.store_32(1)
	file.store_32(Engine.physics_ticks_per_second)
	file.store_32(records.size())
	file.store_32(rows.size())
	for row in rows: file.store_32((row as Array).size())
	for record in records:
		var numbers := PackedFloat32Array()
		for row in record[0]:
			for xf: Transform3D in row:
				numbers.append_array(PackedFloat32Array([xf.basis.x.x, xf.basis.x.y, xf.basis.x.z, xf.basis.y.x, xf.basis.y.y, xf.basis.y.z, xf.basis.z.x, xf.basis.z.y, xf.basis.z.z, xf.origin.x, xf.origin.y, xf.origin.z]))
		var at: Vector3 = record[1]
		var motion: Vector3 = record[2] if record[2] is Vector3 else Vector3.ZERO
		var turn: Basis = record[3] if record[3] is Basis else Basis.IDENTITY
		numbers.append_array(PackedFloat32Array([at.x, at.y, at.z, motion.x, motion.y, motion.z, turn.x.x, turn.x.y, turn.x.z, turn.y.x, turn.y.y, turn.y.z, turn.z.x, turn.z.y, turn.z.z]))
		file.store_buffer(numbers.to_byte_array())
	file.close()

func _physics() -> void:
	if not _on: return
	var state: int = int(_game.game_state)
	# Same rule as the recorder: a rally's first record is the tick the serve state begins.
	if state == 1 and _last_state != 1 and _last_state != 2:
		_serve_tick = Engine.get_physics_frames()
		_rally_hits = 0   # the serve is hit 1
	_last_state = state

## The game's "Motion blur strength" setting (0 .. 2) for this run only: set in memory and
## announced, never saved to the settings file.
func _set_blur(value: float) -> void:
	var settings: Node = root.get_node_or_null("Settings")
	var config = settings.get("_config") if settings != null else null
	if config == null: return
	config.set_value("video", "motion_smear", value)
	settings.settings_changed.emit("video.motion_smear", value)

## The game sets these every frame, so they are taken out of the picture every frame: the line by
## its render layers, the buttons by full transparency (their places and touch areas stay).
func _apply_hide() -> void:
	if _hide.is_empty(): return
	if _hide.has("line"):
		var feel = _game.get_node_or_null("MatchFeel")
		var line = feel.get("_height_line") if feel != null else null
		if is_instance_valid(line): line.layers = 0
	if _hide.has("buttons"):
		var hud = _game.get("hud")
		if hud != null:
			for name in ["_photo_button", "_rec_button", "_save_rally_button"]:
				var button = hud.get(name)
				if is_instance_valid(button): button.modulate = Color(1, 1, 1, 0)

## Name tags (ui/doubles_identity_cues.gd builds each tag's two texts once: name, name · SERVE).
func _apply_names() -> void:
	if _names.is_empty(): return
	var cues = _game.get_node_or_null("DoublesIdentityCues")
	if cues == null: return
	if _names.size() == 1 and _names[0] == "random":
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var pool: Array = RANDOM_NAMES.duplicate()
		var first: String = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		_names = PackedStringArray([first, "", str(pool[rng.randi_range(0, pool.size() - 1)]), ""])
	for row in cues.get("rows"):
		var id: int = int(row.actor.get_actor_id())
		if id >= _names.size() or _names[id] == "": continue
		var text: String = _names[id]
		row.names = [text, text + " · SERVE"]
		row.half_w = [cues._half_width(row.label, row.names[0]), cues._half_width(row.label, row.names[1])]
		row.label.text = text
		row.serving = -1
	_f.store_line(JSON.stringify({"names": Array(_names)}))

## The touch controls drawn as if a thumb were on them (ui/mobile_controls.gd draws from these
## fields): the stick leans the way the player in your seat is moving, the HIT button is held
## while that player's swing is charging. Set after the controls' own frame, every frame.
func _draw_touch() -> void:
	var controls = _game.get("mobile_controls")
	var me = _game.get("player_left")
	if controls == null or me == null: return
	var vel: Vector3 = me.velocity
	var want := Vector2(vel.x, vel.z) / 3.2
	if want.length() > 1.0: want = want.normalized()
	if want.length() < 0.12: want = Vector2.ZERO
	_touch_stick = _touch_stick.lerp(want, 0.3)
	var moving: bool = _touch_stick.length() > 0.08
	controls.set("_stick_vector", _touch_stick if moving else Vector2.ZERO)
	controls.set("_stick_active", moving)
	controls.set("_stick_id", 999 if moving else -1)
	# The AI in your seat charges its swing the way a held HIT does: its own charge clock.
	var held: bool = bool(me.get("ai_is_charging")) and int(_game.game_state) == 2
	_touch_charge = clampf(float(me.get("ai_charge_time")) / 0.8, 0.05, 1.0) if held else 0.0
	controls.set("_charge_id", 998 if held else -1)
	controls.set("_charge_owns_action", true)
	var hud = _game.get("hud")
	var bar = hud.get("_charge_bar") if hud != null else null
	if bar != null: bar.value = _touch_charge
	controls.queue_redraw()

func _frame() -> void:
	if not _on:
		if is_instance_valid(_game) and _game.is_inside_tree() and _game.get("ball") != null:
			current_scene = _game
			_game.ball.actor_hit_paddle.connect(_on_hit)
			var history: Node = _game.get("photo_history")
			if history != null: history.rally_ready.connect(_on_rally_ready)
			if _blur >= 0.0: _set_blur(_blur)
			_apply_names()
			if _cam_mode >= 0:
				var rig = _game.get("camera_rig")
				if rig != null: rig.set_gameplay_camera_mode(_cam_mode)
			_f.store_line(JSON.stringify({"looks": _looks_in_use(_game)}))
			_on = true
		return
	_apply_hide()
	if _touch: _draw_touch()
	_flush_hit()
	var tick: int = Engine.get_physics_frames()
	var bpos: Vector3 = _game.ball.get_global_transform_interpolated().origin
	var row := {"pf": Engine.get_process_frames(), "t": tick, "st": int(_game.game_state), "b": _v(bpos)}
	var sc := Vector2i(int(_game.get("score_left")), int(_game.get("score_right")))
	if sc != _score:
		_score = sc
		row["score"] = [sc.x, sc.y]
	var ps: Array = []
	for p in _game.get_players():
		ps.append([p.get_actor_id(), p.team_id, _v(p.get_global_transform_interpolated().origin)])
	row["p"] = ps
	_f.store_line(JSON.stringify(row))
	if tick >= _ticks:
		_f.flush()
		quit()
