extends SceneTree
## Footwork course: one player on a quiet court runs a crash course of every foot motion, driven
## the way your stick drives it (the stick's own speed-up, reverse and brake) and the way the AI
## moves (its own velocity law to a known spot), with staged events: an opponent's contact (split
## step), a contact of the player's own to come (feet set, lunge step, stutter steps, last reach),
## a serve just hit, a jump. No AI play, ball flight or scoring. Each scenario lists what must
## fire; tools/footwork_course.py checks it and prints PASS / FAIL per scenario.
## Run through tools/footwork_course.sh. Args (after --): --fc-out=<abs json path> [--fc-only=text]

const Movement = preload("res://scripts/ai_match_movement.gd")
const SETTLE_FRAMES := 90
const PLACE_TIME := 0.9    # s standing at the start place before a scenario runs (the jump there reads as speed to the cards for about half a second: a shorter stand hid the gravity step of the next start)
const TAIL_TIME := 1.0     # s after the last step (stick released / AI at its spot): stops and recoveries

# drive   "stick": steps are [seconds, stick forehand -1..1, stick forward -1..1] (forward = to the net)
#         "ai":    steps are [seconds, spot forehand m, spot forward m] from the start place
# place   [forehand m from the centre line, m from the net]
# events  [at seconds, "strike"]                     an opponent hits the ball
#         [at, "contact", lead s, aside m, front m, "body" | "spot"]   the player's own contact, lead
#                                                    seconds later, met that far from the body / spot
#         [at, "serve"]                              this player's serve was just hit
#         [at, "jump", 0 | 1]                        a jump (0 two-foot leap, 1 scissor kick)
#         [at, "ball", aside m, behind m, height m]  the ball is put there from the player (a lob going over)
# checks  see tools/footwork_course.py
const COURSE := [
	{"name": "ready stance", "drive": "stick", "place": [0.0, 5.0], "steps": [[1.0, 0.0, 0.0]], "checks": [["still"]]},
	{"name": "split step, baseline", "drive": "stick", "place": [0.0, 6.4], "steps": [[1.2, 0.0, 0.0]], "events": [[0.3, "strike"]], "checks": [["hop", 0.08, 0.12], ["dip", 0.05, 0.09], ["wide_min", 0.8], ["still"]]},
	{"name": "mini split, kitchen line", "drive": "stick", "place": [0.0, 2.5], "steps": [[1.2, 0.0, 0.0]], "events": [[0.3, "strike"]], "checks": [["hop", 0.04, 0.07], ["dip", 0.025, 0.055], ["still"]]},
	{"name": "split while moving (dip)", "drive": "stick", "place": [-1.0, 5.0], "steps": [[1.0, 0.25, 0.0]], "events": [[0.5, "strike"]], "checks": [["dip", 0.04, 0.07], ["hop", -0.03, 0.012]]},
	{"name": "full flick right", "drive": "stick", "place": [-2.0, 5.0], "steps": [[0.5, 1.0, 0.0]], "checks": [["push", 1], ["first_step", 0.65, 1.45], ["wide_min", 1.15]]},
	{"name": "full flick left", "drive": "stick", "place": [2.0, 5.0], "steps": [[0.5, -1.0, 0.0]], "checks": [["push", 1], ["first_step", 0.65, 1.45], ["wide_min", 1.15]]},
	{"name": "half stick side step", "drive": "stick", "place": [-2.0, 5.0], "steps": [[1.0, 0.35, 0.0]], "checks": [["push", 0], ["state", "lateral_shuffle"], ["rate", 3.0, 6.5], ["gap", 0.2, 1.15], ["gravity", 0.03, 0.05], ["base", "Lateral Shuffle"]]},
	{"name": "slow side step", "drive": "stick", "place": [-1.0, 5.0], "steps": [[1.4, 0.14, 0.0]], "checks": [["push", 0], ["rate", 2.2, 4.6], ["gap", 0.2, 1.0]]},
	{"name": "quick side to side", "drive": "stick", "place": [0.0, 5.0], "steps": [[0.4, 0.45, 0.0], [0.4, -0.45, 0.0], [0.4, 0.45, 0.0], [0.4, -0.45, 0.0], [0.4, 0.45, 0.0]], "checks": [["push", 0], ["gap", 0.15, 1.2]]},
	{"name": "full-speed side to side", "drive": "stick", "place": [0.0, 5.0], "steps": [[0.35, 1.0, 0.0], [0.35, -1.0, 0.0], [0.35, 1.0, 0.0], [0.35, -1.0, 0.0]], "checks": [["push", 1], ["gap", 0.1, 1.5]]},
	{"name": "walk forward", "drive": "stick", "place": [0.0, 6.0], "steps": [[1.2, 0.0, 0.2]], "checks": [["state", "advance"], ["rate", 2.0, 4.2], ["gravity", 0.03, 0.05]]},
	{"name": "sprint and brake", "drive": "stick", "place": [0.0, 6.6], "steps": [[0.7, 0.0, 1.0]], "checks": [["flag", "b"], ["base", "Decel Plant"]]},
	{"name": "run up to the kitchen line", "drive": "stick", "place": [0.0, 4.6], "steps": [[0.6, 0.0, 0.6]], "checks": [["kitchen_clear"], ["end_net", 2.2, 2.8]]},
	{"name": "short backpedal", "drive": "stick", "place": [0.0, 4.0], "steps": [[0.22, 0.0, -0.4]], "checks": [["state", "backpedal"], ["no_state", "drop_step"]]},
	{"name": "long retreat (drop step)", "drive": "stick", "place": [0.0, 3.2], "steps": [[1.0, 0.0, -0.6]], "checks": [["state_within", "drop_step", 0.6], ["state", "retreat_shuffle"], ["turn_max", 45.0, 66.0], ["turn_end_max", 8.0]]},
	{"name": "long diagonal retreat", "drive": "stick", "place": [1.0, 3.2], "steps": [[1.0, -0.4, -0.55]], "checks": [["state_within", "drop_step", 0.6], ["state", "retreat_shuffle"], ["turn_max", 45.0, 66.0], ["turn_end_max", 8.0]]},
	{"name": "forward diagonal run", "drive": "stick", "place": [-1.5, 6.2], "steps": [[0.8, 0.5, 0.5]], "checks": [["chest_turn", 8.0, 35.0]]},
	{"name": "long side run (crossover)", "drive": "stick", "place": [-2.8, 5.5], "steps": [[1.0, 1.0, 0.0]], "checks": [["push", 1], ["state", "lateral_crossover"]]},
	{"name": "limit: right", "drive": "stick", "place": [-1.5, 4.5], "steps": [[0.45, 1.0, 0.0]], "checks": [["flight", 8.0]]},
	{"name": "limit: forward right", "drive": "stick", "place": [-1.5, 5.5], "steps": [[0.45, 0.71, 0.71]], "checks": []},
	{"name": "limit: forward", "drive": "stick", "place": [0.0, 5.8], "steps": [[0.45, 0.0, 1.0]], "checks": [["flight", 8.0], ["base", "Crossover Run"]]},
	{"name": "limit: forward left", "drive": "stick", "place": [1.5, 5.5], "steps": [[0.45, -0.71, 0.71]], "checks": []},
	{"name": "limit: left", "drive": "stick", "place": [1.5, 4.5], "steps": [[0.45, -1.0, 0.0]], "checks": []},
	{"name": "limit: back left", "drive": "stick", "place": [1.5, 3.5], "steps": [[0.45, -0.71, -0.71]], "checks": []},
	{"name": "limit: back", "drive": "stick", "place": [0.0, 3.5], "steps": [[0.45, 0.0, -1.0]], "checks": []},
	{"name": "limit: back right", "drive": "stick", "place": [-1.5, 3.5], "steps": [[0.45, 0.71, -0.71]], "checks": []},
	{"name": "lob over the head (turn and run)", "drive": "stick", "place": [0.0, 3.2], "steps": [[1.0, 0.0, -0.8]], "events": [[0.0, "ball", 0.3, 2.5, 3.0]], "tail": 1.8,
		"checks": [["state_within", "lob_drop_step", 0.5], ["state", "lob_pivot_run"], ["state_after", "lob_replant", "lob_pivot_run"], ["turn_max", 90.0, 181.0], ["turn_end_max", 8.0]]},
	{"name": "lob, back diagonal", "drive": "stick", "place": [1.0, 3.2], "steps": [[1.0, -0.5, -0.7]], "events": [[0.0, "ball", -1.0, 2.5, 3.0]], "tail": 1.8,
		"checks": [["state_within", "lob_drop_step", 0.5], ["state", "lob_pivot_run"], ["turn_max", 70.0, 181.0], ["turn_end_max", 8.0]]},
	{"name": "AI short side move + hit", "drive": "ai", "place": [0.0, 5.0], "steps": [[1.7, 0.8, 0.0]], "events": [[0.0, "contact", 1.2, 0.5, 0.3, "spot"]],
		"checks": [["arrive", 0.15], ["state", "lateral_shuffle"], ["no_state", "lateral_crossover"], ["phase", "adjust"], ["both_down_at_contact"], ["no_flag", "l"]]},
	{"name": "AI long side move + hit", "drive": "ai", "place": [-2.0, 5.0], "steps": [[2.3, 3.4, 0.0]], "events": [[0.0, "contact", 1.9, 0.5, 0.3, "spot"]],
		"checks": [["arrive", 0.2], ["state_within", "lateral_crossover", 0.4], ["state_after", "lateral_shuffle", "lateral_crossover"], ["both_down_at_contact"]]},
	{"name": "AI retreat + hit", "drive": "ai", "place": [0.0, 3.0], "steps": [[2.2, 0.0, -2.6]], "events": [[0.0, "contact", 1.8, 0.5, 0.2, "spot"]],
		"checks": [["arrive", 0.2], ["state", "drop_step"], ["state", "retreat_shuffle"], ["turn_max", 45.0, 66.0], ["turn_at_contact_max", 20.0], ["both_down_at_contact"]]},
	{"name": "AI forward run + hit", "drive": "ai", "place": [0.0, 6.4], "steps": [[2.0, 0.0, 2.6]], "events": [[0.0, "contact", 1.6, 0.5, 0.3, "spot"]],
		"checks": [["arrive", 0.2], ["both_down_at_contact"], ["phase", "adjust"]]},
	{"name": "AI wide ball (lunge step)", "drive": "ai", "place": [0.0, 5.0], "steps": [[1.7, 0.0, 0.0]], "events": [[0.2, "contact", 0.5, 1.05, 0.2, "body"]],
		"checks": [["flag", "l"], ["outside_foot_at_contact", 0.55], ["both_down_at_contact"], ["end_gap_max", 0.85]]},
	{"name": "AI wide ball, other side", "drive": "ai", "place": [0.0, 5.0], "steps": [[1.7, 0.0, 0.0]], "events": [[0.2, "contact", 0.5, -1.05, 0.2, "body"]],
		"checks": [["flag", "l"], ["outside_foot_at_contact", 0.55], ["both_down_at_contact"], ["end_gap_max", 0.85]]},
	{"name": "AI short ball (step-in)", "drive": "ai", "place": [0.0, 5.0], "steps": [[1.7, 0.0, 0.0]], "events": [[0.2, "contact", 0.5, 0.45, 0.95, "body"]],
		"checks": [["flag", "l"], ["both_down_at_contact"]]},
	{"name": "AI ball at the body (no lunge)", "drive": "ai", "place": [0.0, 5.0], "steps": [[1.7, 0.0, 0.0]], "events": [[0.2, "contact", 0.5, 0.45, 0.3, "body"]],
		"checks": [["no_flag", "l"], ["both_down_at_contact"]]},
	{"name": "AI last reach on the run", "drive": "ai", "place": [-1.0, 5.0], "steps": [[1.6, 1.6, 0.0]], "events": [[0.0, "contact", 0.45, 0.6, 0.2, "spot"]],
		"checks": [["reach_stride"], ["drag_max", 0.3]]},
	{"name": "serve step-through", "drive": "stick", "place": [1.0, 6.95], "steps": [[1.6, 0.0, 0.0]], "events": [[0.2, "serve"]], "checks": [["flag", "s"], ["serve_through", 0.18]]},
	{"name": "jump (two-foot leap)", "drive": "stick", "place": [0.0, 5.0], "steps": [[1.2, 0.0, 0.0]], "events": [[0.2, "jump", 0]], "checks": [["jump_height", 0.12, 0.45], ["land_both_down"]]},
	{"name": "jump moving back (scissor kick)", "drive": "stick", "place": [0.0, 4.0], "steps": [[0.8, 0.0, -0.3]], "events": [[0.35, "jump", 1]], "checks": [["jump_height", 0.12, 0.45], ["land_both_down"]]},
]

var _out := ""
var _only := ""
var _game: Node
var _p
var _rig
var _frame := 0
var _phase := "load"
var _index := -1
var _t := 0.0            # s into the scenario (negative while standing at the place)
var _step := 0
var _step_t := 0.0
var _vel := Vector3.ZERO
var _fwd := Vector3.ZERO
var _fh := Vector3.ZERO
var _place := Vector3.ZERO
var _spot := Vector3.INF
var _contact_at := -1.0
var _contact_point := Vector3.INF
var _fired: Array = []
var _results: Array = []
var _rows: Array = []
var _contact_t := -1.0
var _t0 := 0

class CourseMove extends RefCounted:
	var active := true
	var vel := Vector3.ZERO
	var wish := Vector3.ZERO
	func before_physics(_d, _b) -> void: pass
	func ground_velocity() -> Vector3: return vel
	func wish_velocity() -> Vector3: return wish
	func maybe_start_ai(_a = null, _b = null, _c = null) -> bool: return false
	func notify_hit() -> void: pass
	func reset() -> void: pass
	func cancel(_why := "") -> void: pass
	func contact_opportunity(_b) -> Dictionary: return {}

var _move := CourseMove.new()

class Driver extends Node:
	var bench
	func _physics_process(delta: float) -> void: bench._physics(delta)
	func _process(_delta: float) -> void: bench._sample()

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fc-out="): _out = a.trim_prefix("--fc-out=")
		if a.begins_with("--fc-only="): _only = a.trim_prefix("--fc-only=")
	_t0 = Time.get_ticks_msec()
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new()
	d.bench = self
	d.process_priority = 2000
	d.process_physics_priority = -100
	root.add_child.call_deferred(d)

func _freeze_match() -> void:
	var players: Array = _game.get_players()
	_p = players[0]
	for pl in players:
		if pl != _p: pl.set_physics_process(false)
	_p.erne_action = _move
	var ball = _game.ball
	ball.set_physics_process(false)
	ball.freeze = true
	ball.is_in_play = true
	ball.global_position = Vector3(0.0, 1.0, -40.0 if _p.global_position.z > 0.0 else 40.0)
	_game.set_physics_process(false)
	var scorer = _game.get("rally_scorer")
	if scorer != null and scorer.has_signal("rally_ended"):
		for c in scorer.rally_ended.get_connections(): scorer.rally_ended.disconnect(c.callable)
	var bpc = _game.get("between_point_controller")
	if bpc != null and is_instance_valid(bpc):
		bpc.set("_active", false)
		bpc.set_process(false)
		bpc.set_physics_process(false)
	_fwd = _p._get_forward_axis()
	_fh = _p._get_forehand_axis()
	_rig = _p.get_parent().get_node_or_null("PixelCards_%d" % _p.get_instance_id())

func _begin(index: int) -> void:
	_index = index
	while _index < COURSE.size() and _only != "" and not str(COURSE[_index].name).contains(_only): _index += 1
	if _index >= COURSE.size():
		_phase = "done"
		_finish()
		return
	var sc: Dictionary = COURSE[_index]
	_place = _fh * float(sc.place[0]) - _fwd * float(sc.place[1]) + Vector3.UP * _p.ground_y
	_p.global_position = _place
	_p.vertical_velocity = 0.0
	_p.is_jumping = false
	_vel = Vector3.ZERO
	_t = -PLACE_TIME
	_step = 0
	_step_t = 0.0
	_spot = Vector3.INF
	_contact_at = -1.0
	_contact_point = Vector3.INF
	_contact_t = -1.0
	_fired = []
	_rows = []
	_p.leg_ik.bench_contact_in = -1.0
	_p.leg_ik.bench_contact_point = Vector3.INF
	_game.ball.global_position = Vector3(0.0, 1.0, -40.0 if _p.global_position.z > 0.0 else 40.0)   # far away again (a staged lob moved it)

func _physics(delta: float) -> void:
	_frame += 1
	if _phase == "load":
		if _frame >= SETTLE_FRAMES and _game.is_inside_tree() and _game.ball != null:
			_freeze_match()
			_phase = "run"
			_begin(0)
		return
	if _phase != "run": return
	var sc: Dictionary = COURSE[_index]
	var steps: Array = sc.steps
	var brain = _p.get("ai_brain")
	var legs = _p.leg_ik
	_game.ball.is_in_play = true
	var wish := Vector3.ZERO
	if _t >= 0.0:
		# events
		for i in (sc.get("events", []) as Array).size():
			var ev: Array = sc.events[i]
			if i in _fired or _t < float(ev[0]): continue
			_fired.append(i)
			match str(ev[1]):
				"strike":
					_game.ball.last_hit_by = 1 - int(_p.player_num)
					_game.ball.flight_id += 1
				"contact":
					_contact_at = _t + float(ev[2])
					var from: Vector3 = _p.global_position
					if str(ev[5]) == "spot" and steps.size() > 0: from = _place + _fh * float(steps[0][1]) + _fwd * float(steps[0][2])
					_contact_point = from + _fh * float(ev[3]) + _fwd * float(ev[4]) + Vector3.UP * 0.8
				"ball":
					_game.ball.global_position = _p.global_position + _fh * float(ev[2]) - _fwd * float(ev[3]) + Vector3.UP * (float(ev[4]) - 1.0)
				"serve":
					_game.ball.last_hit_actor_id = int(_p.get_actor_id())
					legs._serve_step_pending = 0.25
				"jump":
					_p.jump_style = int(ev[2])
					_p.vertical_velocity = sqrt(2.0 * PickleballConstants.JUMP_GRAVITY * 0.24)
					_p.is_jumping = true
					_p.jump_takeoff_position = _p.global_position
		# drive
		if _step < steps.size():
			var st: Array = steps[_step]
			if str(sc.drive) == "ai":
				_spot = _place + _fh * float(st[1]) + _fwd * float(st[2])
			else:
				wish = (_fh * float(st[1]) + _fwd * float(st[2])).limit_length(1.0) * float(_p.move_speed)
			_step_t += delta
			if _step_t >= float(st[0]):
				_step_t = 0.0
				_step += 1
	if str(sc.drive) == "ai" and _spot.is_finite():
		# The AI's own velocity law toward its move target.
		var offset: Vector3 = _spot - _p.global_position
		offset.y = 0.0
		var dir: Vector3 = offset.normalized() if offset.length() > 0.03 else Vector3.ZERO
		_vel = Movement.velocity(_vel, dir, offset, int(brain.ai_difficulty) if brain != null else 0, delta)
		wish = dir * float(_p.move_speed)
	else:
		# Your stick: player.gd _manual_ground_velocity (speed-up, reverse, brake).
		var has_input: bool = wish.length_squared() > 0.0001
		var accel: float = _p.MANUAL_ACCEL if has_input else _p.MANUAL_BRAKE
		if has_input and _vel.dot(wish) < 0.0: accel = _p.MANUAL_REVERSE_ACCEL
		_vel = _vel.move_toward(wish, accel * delta)
	_move.vel = _vel
	_move.wish = wish
	if brain != null: brain.ai_target_position = _spot
	# the staged contact
	if _contact_at >= 0.0:
		if _t >= _contact_at:
			_contact_t = _contact_at
			_contact_at = -1.0
			legs.bench_contact_in = -1.0
			legs.bench_contact_point = Vector3.INF
		else:
			legs.bench_contact_in = _contact_at - _t
			legs.bench_contact_point = _contact_point
	_t += delta
	if _step >= steps.size() and _step_t >= 0.0:
		_step_t += delta
		if _step_t >= float(sc.get("tail", TAIL_TIME)):
			_results.append({"name": sc.name, "drive": sc.drive, "checks": sc.checks, "contact_t": _contact_t, "spot": (_side(_spot) if _spot.is_finite() else null), "rows": _rows})
			_begin(_index + 1)

func _side(v: Vector3) -> Array:   # player frame: [forehand m, m from the net, height over the floor]
	return [snappedf(v.dot(_fh), 0.0001), snappedf(-v.dot(_fwd), 0.0001), snappedf(v.y - _p.ground_y, 0.0001)]

func _sample() -> void:
	if _phase != "run" or _p == null or _t < 0.0: return
	var legs = _p.leg_ik
	var m = _rig.get("_motion") if _rig != null else null
	var row := {"t": snappedf(_t, 0.001), "k": Engine.get_physics_frames(), "p": _side(_p.global_position), "v": [snappedf(_vel.dot(_fh), 0.001), snappedf(_vel.dot(_fwd), 0.001)],
		"st": str(legs.locomotion_state), "g": str(legs.locomotion_gait), "ph": str(legs.locomotion_phase), "fl": legs.foot_flags(),
		"pu": 1 if legs._side_push else 0, "lu": 1 if float(legs.side_stride_recent) > 0.5 and float(legs.side_lunge) > 0.5 else 0, "re": 1 if legs._side_reach else 0,
		"hd": snappedf(float(legs.locomotion_hip_yaw_deg), 0.1), "bp": int(_p.base_pose_state), "eta": snappedf(float(legs.bench_contact_in), 0.001),
		"j": 1 if _p.is_jumping else 0, "sk": 1 if legs._stroke_def != null else 0}
	if m != null: row["flow"] = [snappedf(m.flow.x, 0.0001), snappedf(m.flow.y, 0.0001), snappedf(m.flow.z, 0.1)]
	# Hip height over the floor: the gameplay body, and as drawn (the cards may sit lower over wide feet).
	var pivot: Node3D = _p.body_pivot
	if pivot != null: row["hip"] = [snappedf(pivot.global_position.y - PickleballConstants.FLOOR_Y, 0.001), snappedf((_rig._xf(pivot).origin.y if _rig != null else pivot.global_position.y) - PickleballConstants.FLOOR_Y, 0.001)]
	for side in ["right", "left"]:
		var leg = _p.get(side + "_leg_node")
		var real: Vector3 = legs.get(side + "_foot_smooth")
		var drawn: Vector3 = _rig._xf(leg.foot_pivot).origin if _rig != null else leg.foot_pivot.global_position
		var length: float = leg.thigh_pivot.global_position.distance_to(leg.shin_pivot.global_position) + leg.shin_pivot.global_position.distance_to(leg.foot_pivot.global_position)
		var stretch: float = (_rig._xf(leg.thigh_pivot).origin.distance_to(drawn) if _rig != null else length) / maxf(length, 0.01)
		row[side[0].to_upper()] = {"ik": _side(real), "d": _side(drawn), "lk": 1 if bool(legs.get(side + "_foot_locked")) else 0, "s": snappedf(stretch, 0.001)}
	_rows.append(row)

func _finish() -> void:
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"scenarios": _results, "kitchen": PickleballConstants.NON_VOLLEY_ZONE, "wall_ms": Time.get_ticks_msec() - _t0, "tail": TAIL_TIME}))
		f.close()
	quit()
