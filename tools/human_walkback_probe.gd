extends SceneTree
## Human-seat footwork probe: plays the match as the human (HIT held for incoming balls; no
## presses between points unless it is your serve), and reports your player's feet and hips while
## walking between points: a foot far from its hip ("left behind") or the hips low while moving.
## Run: godot --headless --path . --fixed-fps 60 -s tools/human_walkback_probe.gd -- --mobile-runtime --doubles --seed=1 [--hp-seconds=150]
var _game: Node
var _t := 0.0
var _seconds := 150.0
var _held := false
var _rows: Array = []      # between points: [t, state, speed, hips y, worst foot reach, torso lean, held, stroke id]
var _prev := Vector3.INF
var _who_prev := Vector3.INF
var _roots: Dictionary = {}
var _jumps: Array = []
var _state_seen := -1
var _state_since := 0.0
var _points := 0
var _last_state := -1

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

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and _game.is_inside_tree(): current_scene = _game
	if _t < 2.0: return
	var ball = _game.ball
	var player = _game.player_left
	var state: int = int(_game.game_state)
	if state != _last_state:
		if state == int(_game.GameState.POINT_SCORED): _points += 1
		_last_state = state
	var want := false
	if ball.is_in_play:
		var to_player: Vector3 = player.global_position - ball.global_position
		want = ball.linear_velocity.z > 0.5 and ball.last_hit_by != player.player_num and Vector2(to_player.x, to_player.z).length() >= 1.4
	elif state in [int(_game.GameState.SERVING), int(_game.GameState.WAITING)] and int(_game.serving_team) == int(player.player_num):
		want = fmod(_t, 1.2) < 0.6   # your serve: pulse HIT
	if want and not _held: _set_hit(true); _held = true
	elif not want and _held: _set_hit(false); _held = false
	# Between points: your player's body.
	var pos: Vector3 = player.global_position
	var speed: float = Vector2(pos.x - _prev.x, pos.z - _prev.z).length() / maxf(delta, 0.001) if _prev.is_finite() else 0.0
	_prev = pos
	if state != _state_seen: _state_seen = state; _state_since = _t
	# A jump of the root in one tick (a snap, not a walk), for every player.
	for q in _game.get_players():
		var id: int = q.get_actor_id()
		var was: Vector3 = _roots.get(id, Vector3.INF)
		_roots[id] = q.global_position
		if was.is_finite() and Vector2(q.global_position.x - was.x, q.global_position.z - was.z).length() > 0.25:
			var bc = _game.get("between_point_controller")
			var reach := 0.0
			for leg in [q.right_leg_node, q.left_leg_node]:
				reach = maxf(reach, Vector2(leg.foot_pivot.global_position.x - leg.thigh_pivot.global_position.x, leg.foot_pivot.global_position.z - leg.thigh_pivot.global_position.z).length())
			_jumps.append("JUMP t %.2f s  player %d  moved %.2f m in one tick (%.2f, %.2f) -> (%.2f, %.2f)  state %d for %.2f s  ball in play %s  between phase %s  foot from hip after %.2f m" % [
				_t, id, Vector2(q.global_position.x - was.x, q.global_position.z - was.z).length(), was.x, was.z, q.global_position.x, q.global_position.z, state, _t - _state_since, str(ball.is_in_play), str(bc.get("_phase")) if bc != null else "-", reach])
	if not ball.is_in_play and state != int(_game.GameState.PLAYING):
		# As DRAWN: the pixel cards add their own motion on top of the gameplay joints
		# (card_motion_layer.gd: stances, reactions, footwork flow). --who=N looks at player N.
		var who = player
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--who="): who = _game.get_player_by_actor_id(int(a.substr(6)))
		var rig = null
		for n in who.get_parent().get_children():
			if str(n.name) == "PixelCards_%d" % who.get_instance_id(): rig = n
		var motion = rig.get("_motion") if rig != null else null
		var drawn := func(node: Node3D) -> Vector3:
			return motion.apply(node, node.global_transform).origin if motion != null and motion.has_motion() else node.global_position
		var wpos: Vector3 = who.global_position
		var wspeed: float = Vector2(wpos.x - _who_prev.x, wpos.z - _who_prev.z).length() / maxf(delta, 0.001) if _who_prev.is_finite() else 0.0
		_who_prev = wpos
		var reach := 0.0
		var plain_reach := 0.0
		for leg in [who.right_leg_node, who.left_leg_node]:
			var a3: Vector3 = drawn.call(leg.thigh_pivot)
			var c3: Vector3 = drawn.call(leg.foot_pivot)
			reach = maxf(reach, Vector2(c3.x - a3.x, c3.z - a3.z).length())
			plain_reach = maxf(plain_reach, Vector2(leg.foot_pivot.global_position.x - leg.thigh_pivot.global_position.x, leg.foot_pivot.global_position.z - leg.thigh_pivot.global_position.z).length())
		var hips_node: Node3D = who.body_pivot.get_node("HipsMesh")
		var hips: Vector3 = drawn.call(hips_node)
		var chest: Vector3 = drawn.call(who.body_pivot.get_node("TorsoMesh"))
		var what: String = ""
		if motion != null: what = "reaction '%s' expression '%s' stance '%s' standing %.2f" % [str(motion.reaction()), str(motion.expression()), str(motion.stance()), float(motion.standing())]
		var shown = who.posture.transition_pose_blend if who.posture != null else null
		var human = who.posture.human_contact if who.posture != null else null
		what += " | shown pose %s crouch %.2f | human phase %s | follow-through %s | owner %s | body y %.2f" % [
			str(shown.posture_id) if shown != null else "-", float(shown.crouch_amount) if shown != null else -1.0,
			str(human.phase) if human != null and not who.is_ai else "-", str(who.hitting.is_in_follow_through),
			str(who._between_point_owner() != null), who.body_pivot.position.y]
		_rows.append([_t, state, wspeed, hips.y, reach, Vector2(chest.x - hips.x, chest.z - hips.z).length(), _held, plain_reach, hips.y - hips_node.global_position.y, what])
	if _t > _seconds: _report()

func _set_hit(down: bool) -> void:
	var mobile = _game.get("mobile_controls")
	if mobile == null or not mobile.enabled:
		if down: Input.action_press("ui_accept")
		else: Input.action_release("ui_accept")
		return
	var ev := InputEventScreenTouch.new()
	ev.index = 3; ev.pressed = down; ev.position = mobile._charge_center
	mobile._input(ev)

func _report() -> void:
	if _held: _set_hit(false)
	var moving: Array = _rows.filter(func(r): return float(r[2]) > 0.8)
	var hips: Array = moving.map(func(r): return float(r[3])); hips.sort()
	var reach: Array = moving.map(func(r): return float(r[4])); reach.sort()
	print("WALK points %d | between-point ticks %d, walking (> 0.8 m/s) %d" % [_points, _rows.size(), moving.size()])
	if moving.size() > 0:
		print("WALK walking: hips height median %.2f m, lowest %.2f | foot from hip median %.2f m, p99 %.2f, worst %.2f" % [hips[hips.size() / 2], hips[0], reach[reach.size() / 2], reach[int(reach.size() * 0.99)], reach[-1]])
	var bad: Array = moving.filter(func(r): return float(r[3]) < 0.74 or float(r[4]) > 0.65 or float(r[5]) > 0.3)
	print("WALK walking with the hips under 0.74 m (normal walk 0.89), a drawn foot over 0.65 m from its hip, or the chest over 0.30 m off the hips: %d ticks" % bad.size())
	# The lowest and the most stretched walking moments, whatever the limits say.
	var by_low: Array = moving.duplicate(); by_low.sort_custom(func(a, b): return float(a[3]) < float(b[3]))
	var by_reach: Array = moving.duplicate(); by_reach.sort_custom(func(a, b): return float(a[4]) > float(b[4]))
	bad = by_low.slice(0, 40) + by_reach.slice(0, 40)
	bad.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var shown := 0
	var last_t := -9.0
	for r in bad:
		if float(r[0]) - last_t < 0.5: continue
		last_t = float(r[0]); shown += 1
		if shown > 7: break
		print("WALK   t %.1f s  state %d  speed %.1f m/s  drawn hips %.2f m (%.2f vs gameplay)  drawn foot reach %.2f m (gameplay %.2f)  chest off hips %.2f m  %s" % [r[0], r[1], r[2], r[3], r[8], r[4], r[7], r[5], r[9]])
	print("WALK root jumps over 25 cm in one tick: %d" % _jumps.size())
	for j in _jumps.slice(0, 14): print("WALK ", j)
	quit()
