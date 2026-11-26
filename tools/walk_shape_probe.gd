extends SceneTree
## Between points, as DRAWN (pixel cards with their own motion): how far each player's trunk tilts
## and how far a leg trails, per walking tick. Human seat driven as in human_walkback_probe.gd.
## Run: godot --headless --path . --fixed-fps 60 -s tools/walk_shape_probe.gd -- --mobile-runtime --doubles --seed=1 [--hp-seconds=200]
var _game: Node
var _t := 0.0
var _seconds := 200.0
var _held := false
var _stick := false
var _prev: Dictionary = {}
var _rows: Array = []
var _state_seen := -1
var _state_since := 0.0

class Driver extends Node:
	var bench
	func _physics_process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hp-seconds="): _seconds = float(a.trim_prefix("--hp-seconds="))
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new(); d.bench = self; d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _set_hit(down: bool) -> void:
	var mobile = _game.get("mobile_controls")
	if mobile == null or not mobile.enabled:
		if down: Input.action_press("ui_accept")
		else: Input.action_release("ui_accept")
		return
	var ev := InputEventScreenTouch.new()
	ev.index = 3; ev.pressed = down; ev.position = mobile._charge_center
	mobile._input(ev)

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and _game.is_inside_tree(): current_scene = _game
	if _t < 2.0: return
	var ball = _game.ball
	var me = _game.player_left
	var state: int = int(_game.game_state)
	if state != _state_seen: _state_seen = state; _state_since = _t
	var want := false
	if ball.is_in_play:
		var to_player: Vector3 = me.global_position - ball.global_position
		want = ball.linear_velocity.z > 0.5 and ball.last_hit_by != me.player_num and Vector2(to_player.x, to_player.z).length() >= 1.4
	elif state in [int(_game.GameState.SERVING), int(_game.GameState.WAITING)] and int(_game.serving_team) == int(me.player_num):
		want = fmod(_t, 1.2) < 0.6
	if want and not _held: _set_hit(true); _held = true
	elif not want and _held: _set_hit(false); _held = false
	# --manual: between points you push the stick back toward your own baseline, as a player who
	# walks back by hand would.
	if "--manual" in OS.get_cmdline_user_args():
		var back: bool = not ball.is_in_play and state != int(_game.GameState.PLAYING) and me.global_position.z < 6.4
		if back and not _stick: Input.action_press("move_down"); _stick = true
		elif not back and _stick: Input.action_release("move_down"); _stick = false
	var bc = _game.get("between_point_controller")
	for p in _game.get_players():
		var id: int = p.get_actor_id()
		var pos: Vector3 = p.global_position
		var was: Vector3 = _prev.get(id, Vector3.INF)
		_prev[id] = pos
		if not was.is_finite() or ball.is_in_play or state == int(_game.GameState.PLAYING): continue
		var speed: float = Vector2(pos.x - was.x, pos.z - was.z).length() / maxf(delta, 0.001)
		if speed < 0.6: continue
		var rig = p.get_parent().get_node_or_null("PixelCards_%d" % p.get_instance_id())
		var motion = rig.get("_motion") if rig != null else null
		var drawn := func(node: Node3D) -> Vector3:
			return motion.apply(node, node.global_transform).origin if motion != null and motion.has_motion() else node.global_position
		var hips: Vector3 = drawn.call(p.body_pivot.get_node("HipsMesh"))
		var head: Vector3 = drawn.call(p.body_pivot.get_node("TorsoMesh/HeadMesh"))
		var trunk: Vector3 = head - hips
		var tilt: float = rad_to_deg(trunk.angle_to(Vector3.UP))
		var trail := 0.0; var trail_m := 0.0
		for leg in [p.right_leg_node, p.left_leg_node]:
			var v: Vector3 = drawn.call(leg.foot_pivot) - drawn.call(leg.thigh_pivot)
			var ang: float = rad_to_deg(v.angle_to(Vector3.DOWN))
			if ang > trail: trail = ang; trail_m = Vector2(v.x, v.z).length()
		var shown = p.posture.transition_pose_blend if p.posture != null else null
		var base = p.pose_controller.get_base_pose_def() if p.get("pose_controller") != null else null
		_rows.append([_t, id, speed, tilt, trail, trail_m, hips.y, str(bc.phase) if bc != null else "", _t - _state_since,
			int(shown.posture_id) if shown != null else -1, str(base.display_name) if base != null else "-",
			str(motion.reaction()) if motion != null else "", str(p.leg_ik.get("locomotion_state")) if p.get("leg_ik") != null else "",
			p._between_point_owner() != null, state, p.dead_ball_walk() if p.has_method("dead_ball_walk") else false])
	if _t > _seconds: _report()

func _report() -> void:
	if _held: _set_hit(false)
	var tilt: Array = _rows.map(func(r): return float(r[3])); tilt.sort()
	var trail: Array = _rows.map(func(r): return float(r[4])); trail.sort()
	print("SHAPE walking ticks between points (4 players): %d" % _rows.size())
	if _rows.is_empty(): quit(); return
	print("SHAPE trunk tilt from upright: median %.0f deg, p95 %.0f, worst %.0f | trailing leg from straight down: median %.0f deg, p95 %.0f, worst %.0f" % [
		tilt[tilt.size() / 2], tilt[int(tilt.size() * 0.95)], tilt[-1], trail[trail.size() / 2], trail[int(trail.size() * 0.95)], trail[-1]])
	var odd: Array = _rows.filter(func(r): return float(r[3]) > 30.0 or float(r[4]) > 45.0)
	print("SHAPE trunk over 30 deg or a leg over 45 deg while walking: %d ticks (%.1f%%)" % [odd.size(), 100.0 * odd.size() / _rows.size()])
	var by: Dictionary = {}
	for r in odd:
		var k: String = "phase %s | base pose %s | feet %s | stroke pose %d" % [r[7], r[10], r[12], r[9]]
		by[k] = int(by.get(k, 0)) + 1
	var keys: Array = by.keys(); keys.sort_custom(func(a, b): return int(by[a]) > int(by[b]))
	for k in keys.slice(0, 8): print("SHAPE   %4d ticks  %s" % [by[k], k])
	# Per walk phase and feet mode: the worst trailing leg and how low the hips get.
	var modes: Dictionary = {}
	for r in _rows:
		var k2: String = "p%d %s / feet %s / %s" % [r[1], r[7], r[12], ("walked by the game" if r[13] else "free") + " state %d dead-ball %s" % [r[14], str(r[15])]]
		var m: Array = modes.get(k2, [0, 0.0, 0.0, 9.0])
		m[0] += 1; m[1] = maxf(m[1], float(r[4])); m[2] = maxf(m[2], float(r[5])); m[3] = minf(m[3], float(r[6]))
		modes[k2] = m
	var mk: Array = modes.keys(); mk.sort_custom(func(a, b): return float(modes[a][1]) > float(modes[b][1]))
	for k3 in mk.slice(0, 10): print("SHAPE   mode %-44s %5d ticks  worst leg %.0f deg  foot %.2f m from hip  lowest hips %.2f m" % [k3, modes[k3][0], modes[k3][1], modes[k3][2], modes[k3][3]])
	odd = _rows.duplicate()
	odd.sort_custom(func(a, b): return float(a[4]) > float(b[4]))
	for r in odd.slice(0, 6):
		print("SHAPE   worst: t %.1f s player %d speed %.1f m/s trunk %.0f deg leg %.0f deg (foot %.2f m from hip) hips %.2f m, %.1f s into state, phase %s, base %s, feet %s, stroke pose %d, reaction '%s'" % [r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[8], r[7], r[10], r[12], r[9], r[11]])
	quit()
