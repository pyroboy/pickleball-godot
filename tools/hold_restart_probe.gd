extends SceneTree
## Your player's HIT hold: does the pose carry on from the pre-pose (the automatic preparation as
## the ball comes) or go back toward Ready first? The scripted human seat waits until the ball is
## close (so the pre-pose has started), then holds HIT. Per hold: how far the paddle had travelled
## from its ready spot when the hold began, and how far it went BACK toward that spot in the
## 0.35 s after (a restart). Run:
## godot --headless --path . --fixed-fps 60 -s tools/hold_restart_probe.gd -- --mobile-runtime --doubles --seed=1 [--secs=240] [--old]
var _game: Node
var _t := 0.0
var _secs := 240.0
var _held := false
var _ready_local := Vector3.INF
var _track: Array = []      # [t, paddle local] while a hold is being watched
var _hold_t := -1.0
var _hold_local := Vector3.ZERO
var _rows: Array = []

class Driver extends Node:
	var bench
	func _physics_process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="): _secs = float(a.trim_prefix("--secs="))
		if a == "--old": PerfToggles.hold_continues_prepose = false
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
	var local: Vector3 = me.global_transform.affine_inverse() * me.paddle_node.global_position
	var incoming: bool = ball.is_in_play and ball.linear_velocity.z > 0.5 and ball.last_hit_by != me.player_num
	var want := false
	if incoming:
		var to_player: Vector3 = me.global_position - ball.global_position
		var dist: float = Vector2(to_player.x, to_player.z).length()
		want = dist >= 1.4 and dist <= 4.5   # late hold: the pre-pose has had time to start
		if _held and dist >= 1.4: want = true
	elif state in [int(_game.GameState.SERVING), int(_game.GameState.WAITING)] and int(_game.serving_team) == int(me.player_num):
		want = fmod(_t, 1.2) < 0.6
	if not incoming and ball.is_in_play and me.posture.human_contact.phase < 0 and not me.hitting.charge_visual_active: _ready_local = local
	if want and not _held:
		_set_hit(true); _held = true
		if incoming and _ready_local.is_finite(): _hold_t = _t; _hold_local = local; _track = []
	elif not want and _held: _set_hit(false); _held = false
	if _hold_t >= 0.0:
		_track.append(local)
		if _t - _hold_t >= 0.35:
			var along: Vector3 = _hold_local - _ready_local
			var pre: float = along.length()
			var back := 0.0
			# "Back" = how much nearer the paddle came to its ready spot than it was when the hold
			# began (a wind-up that swings the other way past the body is not a restart).
			for p in _track: back = maxf(back, pre - (p - _ready_local).length())
			_rows.append({"pre": pre, "back": back, "pose": str(me.posture.transition_pose_blend.display_name) if me.posture.transition_pose_blend != null else "?"})
			_hold_t = -1.0
	if _t >= _secs: _report()

func _report() -> void:
	var with_pre: Array = _rows.filter(func(r): return r.pre > 0.08)
	print("holds watched: %d; with a pre-pose under way (paddle over 8 cm from its ready spot): %d" % [_rows.size(), with_pre.size()])
	if not with_pre.is_empty():
		var backs: Array = with_pre.map(func(r): return r.back); backs.sort()
		var pres: Array = with_pre.map(func(r): return r.pre); pres.sort()
		print("pre-pose travel at hold start: median %.2f m" % pres[pres.size() / 2])
		print("paddle went BACK toward ready after the hold began: median %.3f m, worst %.3f m; over 3 cm in %d of %d" % [backs[backs.size() / 2], backs[-1], with_pre.filter(func(r): return r.back > 0.03).size(), with_pre.size()])
		for r in with_pre:
			if r.back > 0.03: print("  back %.2f m of %.2f m pre-pose: %s" % [r.back, r.pre, r.pose])
	quit(0)
