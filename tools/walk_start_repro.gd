extends SceneTree
## Reproduces what the phone's rally recording 1795650189 shows at its end: a sprint back, a stop,
## a third of a second standing, then the game's walk at 1 m/s. On the phone the feet stayed
## planted for 0.4 s: one foot ended 0.73 m from its hip and the hips sank from 0.86 to 0.51 m.
## Plays that course twice on a frozen court: as a rally walk (the old rules) and as a dead-ball
## walk (player.gd dead_ball_walk: the foot leash), and prints the farthest foot and lowest hip.
## Run: godot --headless --path . --fixed-fps 60 -s tools/walk_start_repro.gd -- --mobile-runtime --doubles --seed=1
const COURSE := [["stand", 0.6, 0.0, 0.0], ["sprint_back", 1.0, 0.5, -5.0], ["stop", 0.25, 0.0, 0.0], ["stand2", 0.33, 0.0, 0.0], ["walk", 1.4, 0.7, -0.7], ["end", 0.6, 0.0, 0.0]]
const ACCEL := 9.0

class CourseMove extends RefCounted:
	var active := true
	var _taken_off := false
	var vel := Vector3.ZERO
	var plan := {}
	func before_physics(_d, _b) -> void: pass
	func ground_velocity() -> Vector3: return vel
	func maybe_start_ai(_a = null, _b = null, _c = null) -> bool: return false
	func notify_hit() -> void: pass
	func reset() -> void: pass
	func cancel(_why := "") -> void: pass
	func contact_opportunity(_b) -> Dictionary: return {}

class Driver extends Node:
	var bench
	func _physics_process(delta: float) -> void: bench._physics(delta)

var _game: Node
var _p
var _move := CourseMove.new()
var _frame := 0
var _phase := "load"
var _pass := 0          # 0 rally rules, 1 dead-ball rules
var _seg := 0
var _seg_t := 0.0
var _vel := Vector3.ZERO
var _fwd := Vector3.ZERO
var _fh := Vector3.ZERO
var _stats: Array = [{}, {}]
var _start := Vector3.ZERO

func _initialize() -> void:
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new(); d.bench = self; d.process_physics_priority = -100
	root.add_child.call_deferred(d)

func _freeze() -> void:
	var players: Array = _game.get_players()
	_p = players[0]
	for pl in players:
		if pl != _p: pl.set_physics_process(false)
	_p.erne_action = _move
	var ball = _game.ball
	ball.set_physics_process(false); ball.freeze = true; ball.is_in_play = false
	ball.global_position = Vector3(0.0, 1.0, -40.0)
	_game.set_physics_process(false)
	var bpc = _game.get("between_point_controller")
	if bpc != null and is_instance_valid(bpc):
		bpc.set("_active", false); bpc.set_process(false); bpc.set_physics_process(false)
	_fwd = _p._get_forward_axis(); _fh = _p._get_forehand_axis()
	_p.global_position = Vector3(0.5, _p.global_position.y, 3.0)
	_p.reset_physics_interpolation()
	_start = _p.global_position

func _physics(delta: float) -> void:
	_frame += 1
	if _phase == "load":
		if _frame >= 90 and _game.is_inside_tree() and _game.ball != null:
			_freeze(); _phase = "run"
		return
	if _phase != "run": return
	# Rally rules: the game says a rally is on. Dead-ball rules: the point is over.
	_game.game_state = _game.GameState.PLAYING if _pass == 0 else _game.GameState.POINT_SCORED
	var seg: Array = COURSE[_seg]
	_vel = _vel.move_toward(_fh * float(seg[2]) + _fwd * float(seg[3]), ACCEL * delta)
	_move.vel = _vel
	# The state the phone recording shows as the walk begins: the left foot planted 0.43 m from
	# its hip on the side the body is about to leave, and the right foot in the middle of a step.
	if str(seg[0]) == "walk" and _seg_t == 0.0:
		var ik = _p.leg_ik
		var base := Vector3(_p.global_position.x, ik.ANKLE_HEIGHT, _p.global_position.z)
		var travel: Vector3 = (_fh * float(seg[2]) + _fwd * float(seg[3])).normalized()
		var far: Vector3 = base - travel * 0.43 - Vector3(-travel.z, 0, travel.x) * 0.1
		ik.left_foot_smooth = far; ik.left_foot_lock_pos = far; ik.left_foot_locked = true
		ik._begin_step(0, base + travel * 0.15 + Vector3(-travel.z, 0, travel.x) * 0.15, 0.26, 0.035, travel)
	if str(seg[0]) in ["walk", "end"]:
		var s: Dictionary = _stats[_pass]
		for leg in [_p.right_leg_node, _p.left_leg_node]:
			var v: Vector3 = leg.foot_pivot.global_position - leg.thigh_pivot.global_position
			s["reach"] = maxf(float(s.get("reach", 0.0)), Vector2(v.x, v.z).length())
			s["leg"] = maxf(float(s.get("leg", 0.0)), rad_to_deg(v.angle_to(Vector3.DOWN)))
		s["hip"] = minf(float(s.get("hip", 9.0)), _p.right_leg_node.thigh_pivot.global_position.y)
		s["dead"] = _p.dead_ball_walk()
	_seg_t += delta
	if _seg_t >= float(seg[1]):
		_seg_t = 0.0; _seg += 1
		if _seg >= COURSE.size():
			_seg = 0; _vel = Vector3.ZERO; _move.vel = Vector3.ZERO
			_p.global_position = _start; _p.reset_physics_interpolation()
			_pass += 1
			if _pass >= 2: _report()

func _report() -> void:
	_phase = "done"
	for i in 2:
		var s: Dictionary = _stats[i]
		print("REPRO %s: farthest foot from its hip %.2f m, leg up to %.0f deg from straight down, lowest hip joint %.2f m  (dead-ball rules active: %s)" % [
			"rally rules (as on the phone, build 160)" if i == 0 else "dead-ball rules (build 161)        ", float(s.get("reach", 0.0)), float(s.get("leg", 0.0)), float(s.get("hip", 0.0)), str(s.get("dead", "?"))])
	quit()
