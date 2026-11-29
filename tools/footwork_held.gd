extends SceneTree
## Held-shot footwork: the second pass of tools/footwork_course.sh, on your own seat (not the AI).
## The practice DRIVE drill feeds real balls with the game running as it does in practice. As
## each feed leaves, the player is stood off the ball's line (aside, deeper or closer) and HIT is
## held the way a thumb holds it, released when the ball is near. The held shot's own footwork
## (scripts/charged_footwork.gd: split, shuffle or crossover, stutter steps, plant, load, swing,
## recover) is reported for each feed, with the split step, the drive stances, the lunge stance
## and the feet at contact. tools/footwork_course.py checks each feed.
## Args (after --): --fc-out=<abs json path>

const SETTLE_FRAMES := 150
const TAIL_TIME := 0.9        # s recorded after the hit
const GIVE_UP := 4.0          # s: a feed that is never hit ends here
const SKIP_START := 0.25      # s not recorded after the player is stood at the feed's start place (the cards blend in from the between-points stance)
const PRESS_AFTER := 0.10      # s after the feed leaves: HIT goes down
const RELEASE_DISTANCE := 1.4 # m: HIT is released when the ball is this near (as tools/_human_perf_probe.gd does)
# offset: [forehand m, deeper m] the player stands from the drill's own spot when the feed leaves
const FEEDS := [
	{"name": "held shot: ball at the body", "offset": [0.0, 0.0], "checks": [["hit"], ["both_down_at_contact"], ["split_seen"]]},
	{"name": "held shot: 0.8 m aside", "offset": [-0.8, 0.0], "checks": [["hit"], ["both_down_at_contact"], ["split_seen"], ["wide_min", 0.8]]},
	{"name": "held shot: 0.8 m aside, other side", "offset": [0.8, 0.0], "checks": [["hit"], ["both_down_at_contact"], ["split_seen"], ["wide_min", 0.8]]},
	{"name": "held shot: 1.0 m aside", "offset": [-1.0, 0.0], "checks": [["split_seen"]]},
	{"name": "held shot: 1.0 m aside, other side", "offset": [1.0, 0.0], "checks": [["split_seen"]]},
	{"name": "held shot: short ball (move in)", "offset": [0.0, 1.0], "checks": [["hit"], ["both_down_at_contact"], ["state_prefix", "drive_hold"]]},
	{"name": "held shot: deep ball (move back)", "offset": [0.0, -0.9], "checks": [["hit"], ["both_down_at_contact"]]},
]

var _out := ""
var _game: Node
var _p
var _rig
var _frame := 0
var _phase := "load"
var _index := -1
var _t := 0.0
var _fwd := Vector3.ZERO
var _fh := Vector3.ZERO
var _seen_flight := -1
var _held := false
var _contact_t := -1.0
var _rows: Array = []
var _results: Array = []
var _t0 := 0
var _wait := 0.0
var _pressed := false
var _split_seen := false

class Driver extends Node:
	var bench
	func _physics_process(delta: float) -> void: bench._physics(delta)
	func _process(_delta: float) -> void: bench._sample()

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fc-out="): _out = a.trim_prefix("--fc-out=")
	_t0 = Time.get_ticks_msec()
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new()
	d.bench = self
	d.process_priority = 2000
	d.process_physics_priority = -100
	root.add_child.call_deferred(d)

## HIT through the touch pad, like a thumb (mobile_controls.gd); the ui_accept action without it.
func _set_hit(down: bool) -> void:
	if down == _held: return
	_held = down
	var mobile = _game.get("mobile_controls")
	if mobile == null or not mobile.enabled:
		if down: Input.action_press("ui_accept")
		else: Input.action_release("ui_accept")
		return
	var ev := InputEventScreenTouch.new()
	ev.index = 3
	ev.pressed = down
	ev.position = mobile._charge_center
	mobile._input(ev)

func _held_state() -> String:
	var human = _p.posture.human_contact if _p.posture != null else null
	if human == null or human.footwork == null or not human.footwork.active: return ""
	return str(human.footwork.state)

func _physics(delta: float) -> void:
	_frame += 1
	if _phase == "load":
		if _frame >= SETTLE_FRAMES and _game.is_inside_tree() and _game.ball != null and _game.get("practice_launcher") != null:
			_p = _game.player_left
			_fwd = _p._get_forward_axis()
			_fh = _p._get_forehand_axis()
			_rig = _p.get_parent().get_node_or_null("PixelCards_%d" % _p.get_instance_id())
			_phase = "start"   # the drill is started from a rendered frame, as the practice panel does
		return
	if _phase == "start": return
	var ball = _game.ball
	if _phase == "wait":
		_wait += delta
		if _wait > 20.0:   # the drill stopped feeding
			_phase = "done"
			_finish()
			return
		if ball.is_in_play and int(ball.flight_id) != _seen_flight and int(ball.last_hit_by) == 1:
			_seen_flight = int(ball.flight_id)
			_index += 1
			var off: Array = FEEDS[_index].offset
			_p.global_position += _fh * float(off[0]) - _fwd * float(off[1])
			_t = 0.0
			_contact_t = -1.0
			_rows = []
			_pressed = false
			_split_seen = false
			_phase = "run"
		return
	if _phase != "run": return
	_t += delta
	var to_ball: Vector3 = ball.global_position - _p.global_position
	# HIT goes down a moment after the feed (a player sees the ball first), and up when it is near.
	if not _pressed and _t >= PRESS_AFTER:
		_pressed = true
		_set_hit(true)
	if _held and Vector2(to_ball.x, to_ball.z).length() < RELEASE_DISTANCE: _set_hit(false)
	if _contact_t < 0.0 and ball.is_in_play and int(ball.last_hit_by) == int(_p.player_num): _contact_t = _t
	if _p.pose_controller != null and str(_p.pose_controller.split_step.phase) != "ready": _split_seen = true   # the split step at the feed's contact
	var over: bool = (_contact_t >= 0.0 and _t > _contact_t + TAIL_TIME) or (_contact_t < 0.0 and not ball.is_in_play and _t > 0.6) or _t > GIVE_UP
	if over:
		_set_hit(false)
		_results.append({"name": FEEDS[_index].name, "drive": "you", "checks": FEEDS[_index].checks, "contact_t": _contact_t, "spot": null, "split_seen": _split_seen, "rows": _rows})
		_wait = 0.0
		_phase = "wait"
		if _index + 1 >= FEEDS.size():
			_phase = "done"
			_finish()

func _side(v: Vector3) -> Array:   # player frame: [forehand m, m from the net, height over the floor]
	return [snappedf(v.dot(_fh), 0.0001), snappedf(-v.dot(_fwd), 0.0001), snappedf(v.y - _p.ground_y, 0.0001)]

func _sample() -> void:
	if _phase == "start":
		# Outside the physics tick: the launcher then feeds inside its own tick, which the contact
		# referee accepts (a ball fed from another node's tick is rejected and replayed forever).
		_game.practice_launcher.start_drill("DRIVE")
		_phase = "wait"
		return
	if _phase != "run" or _p == null or _t < SKIP_START: return
	var legs = _p.leg_ik
	var m = _rig.get("_motion") if _rig != null else null
	var row := {"t": snappedf(_t, 0.001), "k": Engine.get_physics_frames(), "p": _side(_p.global_position), "v": [snappedf(_p.current_velocity.dot(_fh), 0.001), snappedf(_p.current_velocity.dot(_fwd), 0.001)],
		"st": str(legs.locomotion_state), "g": str(legs.locomotion_gait), "ph": str(legs.locomotion_phase), "fl": legs.foot_flags(),
		"pu": 1 if legs._side_push else 0, "lu": 1 if float(legs.side_stride_recent) > 0.5 and float(legs.side_lunge) > 0.5 else 0, "re": 1 if legs._side_reach else 0,
		"hd": snappedf(float(legs.locomotion_hip_yaw_deg), 0.1), "bp": int(_p.base_pose_state), "eta": snappedf(float(legs.bench_contact_in), 0.001),
		"j": 1 if _p.is_jumping else 0, "sk": 1 if legs._stroke_def != null else 0, "hs": _held_state()}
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
	_set_hit(false)
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"scenarios": _results, "kitchen": PickleballConstants.NON_VOLLEY_ZONE, "wall_ms": Time.get_ticks_msec() - _t0, "tail": TAIL_TIME}))
		f.close()
	quit()
