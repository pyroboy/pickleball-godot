extends SceneTree
## Pixel card review shots (card rendering work: layering, tapering, pixelation). One windowed run:
## an autoplay doubles match, frozen at each --at time; one player shot from six angles at a
## match-like height (front, 3/4 left, left, back, right, 3/4 right) plus the match camera.
## Writes logs/card_views/<name>/<at>_<view>.png; tools/card_views.py makes the contact sheet.
## Needs a window (Godot cannot render headless).
## --ab also saves every close view with the joint blend off (the limbs as drawn) to
## logs/card_views/<name>_off/: the same frozen pose, for before / after sheets.
## Run: godot --path . --resolution 720x1280 -s tools/card_views.gd -- --mobile-runtime --autoplay --doubles --seed=1 --name=base [--who=0] [--at=6,9.5] [--dist=5.5] [--ab]
var _game
var _t := 0.0
var _who := 0
var _ats: Array[float] = [6.0, 9.5]
var _next := 0
var _name := "base"
var _dist := 5.5
var _busy := false
var _ab := false

class D extends Node:
	var b
	func _process(d): b._tick(d)

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): _who = int(a.substr(6))
		if a.begins_with("--name="): _name = a.substr(7)
		if a.begins_with("--dist="): _dist = float(a.substr(7))
		if a == "--ab": _ab = true
		if a.begins_with("--set="):   # --set=video.card_pixel_grid=0,video.motion_smear=0 (session only)
			for kv in a.substr(6).split(","):
				var parts := kv.split("=")
				var val: Variant = float(parts[1]) if parts[1].is_valid_float() else parts[1]
				if parts[1] in ["0", "1"] and parts[0].ends_with("grid"): val = parts[1] == "1"
				root.get_node("Settings").set_session_override(parts[0], val)
		if a.begins_with("--at="):
			_ats.clear()
			for v in a.substr(5).split(","): _ats.append(float(v))
	DirAccess.make_dir_recursive_absolute("res://logs/card_views/" + _name)
	if _ab: DirAccess.make_dir_recursive_absolute("res://logs/card_views/" + _name + "_off")
	_game = load("res://scenes/game.tscn").instantiate()
	_game.ready.connect(_pin_looks)   # every run draws the same looks (the rigs attach after this)
	root.add_child.call_deferred(_game)
	var d := D.new()
	d.b = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

const LOOKS := ["ace", "bruiser", "rookie", "veteran"]
func _pin_looks() -> void:
	var i := 0
	for q in _game.get_players():
		q.set_meta("look_id", LOOKS[i % LOOKS.size()])
		i += 1

func _tick(delta: float) -> void:
	if _busy: return
	_t += delta
	if current_scene != _game and _game.is_inside_tree(): current_scene = _game
	if _next >= _ats.size():
		quit()
		return
	if _t < _ats[_next]: return
	_busy = true
	await _shots(_ats[_next])
	_next += 1
	_busy = false

func _shots(at: float) -> void:
	var p = _game.get_player_by_actor_id(_who)
	var game_cam: Camera3D = root.get_viewport().get_camera_3d()
	paused = true
	# The match stays frozen; only the card rigs and paddle skins keep running, so every view
	# shows the same pose rebuilt for its own camera.
	for q in _game.get_players():
		for n in q.get_parent().get_children():
			if str(n.name).begins_with("PixelCards_") or str(n.name).begins_with("PaddleSkin_"): n.process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://logs/card_views/%s/%04.1f_match.png" % [_name, at])
	var hidden: Array = []   # UI layers off for the close views (the pixel post layer stays: it is the look)
	for n in root.find_children("*", "CanvasLayer", true, false):
		var sc: Script = n.get_script()
		if n.visible and not (sc != null and sc.resource_path.ends_with("pixel_post.gd")):
			n.visible = false
			hidden.append(n)
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	cam.current = true
	var fwd: Vector3 = p._get_forward_axis()
	var centre: Vector3 = p.global_position
	centre.y = 0.95
	var views := [["front", 0.0], ["q34l", 45.0], ["left", 90.0], ["back", 180.0], ["right", -90.0], ["q34r", -45.0]]
	for v in views:
		var dir: Vector3 = fwd.rotated(Vector3.UP, deg_to_rad(float(v[1])))
		cam.global_position = centre + dir * _dist + Vector3.UP * 1.3   # about 27 degrees down, as the match camera
		cam.look_at(centre, Vector3.UP)
		for i in 3: await process_frame   # the rigs rebuild their cards for this camera
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://logs/card_views/%s/%04.1f_%s.png" % [_name, at, v[0]])
		if _ab:
			_joint_blend(false)
			for i in 2: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://logs/card_views/%s_off/%04.1f_%s.png" % [_name, at, v[0]])
			_joint_blend(true)
	cam.queue_free()
	for n in hidden: n.visible = true
	if game_cam != null: game_cam.current = true
	for q in _game.get_players():
		for n in q.get_parent().get_children():
			if str(n.name).begins_with("PixelCards_") or str(n.name).begins_with("PaddleSkin_"): n.process_mode = Node.PROCESS_MODE_INHERIT
	paused = false

func _joint_blend(on: bool) -> void:
	for q in _game.get_players():
		for n in q.get_parent().get_children():
			if str(n.name).begins_with("PixelCards_"): n._card_param("joint_blend", 1.0 if on else 0.0)
