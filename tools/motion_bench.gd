extends SceneTree
## Motion bench: one player on a quiet court walks a fixed course (stand, walk, run, stop,
## backpedal, shuffle, diagonal) while the card motion and the gameplay joints are recorded.
## No AI, ball or scoring: the match is loaded, then frozen, and the player is moved directly.
## Run through tools/motion_bench.sh (report + compare). About 10-20 s.
## Args (after --): --mb-out=<abs json path> [--mb-actor=0]

const SETTLE_FRAMES := 90
const ACCEL := 7.0            # m/s^2 toward each segment's target velocity
# name, seconds, forehand m/s, forward m/s (player frame: forward = toward the net)
const COURSE := [
	["stand", 1.5, 0.0, 0.0],
	["walk", 2.0, 0.0, 1.2],
	["stop", 1.0, 0.0, 0.0],
	["run", 1.6, 0.0, 3.6],
	["run_stop", 1.0, 0.0, 0.0],
	["backpedal", 1.8, 0.0, -1.6],
	["shuffle_r", 1.0, 2.0, 0.0],
	["shuffle_l", 2.0, -2.0, 0.0],
	["shuffle_r2", 1.0, 2.0, 0.0],
	["shuffle_fast_r", 1.0, 3.4, 0.0],
	["shuffle_fast_l", 1.0, -3.4, 0.0],
	["stop2", 0.8, 0.0, 0.0],
	["diag_fwd_r", 1.2, 2.3, 2.3],
	["diag_fwd_l", 1.2, -2.3, 2.3],
	["diagonal", 1.4, 1.8, -2.4],
	["settle", 1.2, 0.0, 0.0],
]
## Quick side-to-side zigzag at the joystick's own acceleration (player.gd MANUAL_ACCEL 18,
## MANUAL_REVERSE_ACCEL 24): checks the feet do not split on fast reversals.
## Slow side moves: normal steps, no side strides or trail drag (user, 2026-11-29).
const SLOW_SIDE := [["side_slow_r", 1.4, 0.8, 0.0], ["side_slow_l", 1.4, -0.8, 0.0], ["side_mid_r", 1.2, 1.2, 0.0], ["side_mid_l", 1.2, -1.2, 0.0], ["side_slow_stop", 0.8, 0.0, 0.0]]
const ZIGZAG := [["zig", 0.40, 2.6, 6], ["zig_fast", 0.26, 2.4, 8], ["zig_full", 0.40, 5.8, 6]]   # name, s per leg, m/s, legs
const ZIG_ACCEL := 24.0
## Fast backward and diagonal-backward moves at the joystick's acceleration (user, 2026-11-29: "looks
## like gliding backward with both feet planted"). name, seconds, forehand m/s, forward m/s.
const BACK_FAST := [["ret_a", 1.8, 0.0, 4.0], ["ret_a_stop", 0.6, 0.0, 0.0], ["back_fast", 1.0, 0.0, -4.0], ["back_stop", 0.8, 0.0, 0.0],
	["ret_b", 1.2, 0.0, 4.0], ["ret_b_stop", 0.6, 0.0, 0.0], ["back_full", 0.8, 0.0, -5.8], ["back_full_stop", 0.8, 0.0, 0.0],
	["ret_c", 1.2, -1.5, 4.0], ["ret_c_stop", 0.6, 0.0, 0.0], ["diag_back_r", 0.9, 3.0, -3.0], ["diag_back_r_stop", 0.8, 0.0, 0.0],
	["ret_d", 0.9, 0.0, 4.0], ["ret_d_stop", 0.6, 0.0, 0.0], ["diag_back_l", 0.9, -3.0, -3.0], ["diag_back_l_stop", 0.8, 0.0, 0.0],
	["ret_e", 1.0, 0.0, 4.0], ["ret_e_stop", 0.6, 0.0, 0.0], ["diag_back_full", 0.7, 4.1, -4.1], ["diag_back_full_stop", 0.8, 0.0, 0.0]]

## Rally footwork, with the ball in play (the segments above run between points, where a standing
## player is drawn in an idle stance and the first steps blend out of it). name, seconds, forehand
## m/s, forward m/s, acceleration. Full-speed flicks from planted feet (the stick pushed all the
## way, player.gd MANUAL_ACCEL 18): one long push-off stride, then quick steps. "push" and the
## side_NN moves ask for less than top speed: paced lead / close steps, no long stride.
const LIVE := [["live_stand", 0.8, 0.0, 0.0, 30.0],
	["flick_r", 0.55, 5.8, 0.0, 18.0], ["flick_r_stop", 0.9, 0.0, 0.0, 30.0], ["flick_l", 0.55, -5.8, 0.0, 18.0], ["flick_l_stop", 0.9, 0.0, 0.0, 30.0],
	["push_r", 0.9, 2.0, 0.0, 18.0], ["push_r_stop", 0.8, 0.0, 0.0, 30.0], ["push_l", 0.9, -2.0, 0.0, 18.0], ["push_l_stop", 0.8, 0.0, 0.0, 30.0],
	["side_08_r", 1.4, 0.8, 0.0, 18.0], ["side_08_l", 1.4, -0.8, 0.0, 18.0], ["side_15_r", 1.4, 1.5, 0.0, 18.0], ["side_15_l", 1.4, -1.5, 0.0, 18.0],
	["side_25_r", 1.2, 2.5, 0.0, 18.0], ["side_25_l", 1.2, -2.5, 0.0, 18.0], ["side_stop", 0.8, 0.0, 0.0, 30.0],
	["turn_r", 0.4, 2.6, 0.0, 24.0], ["turn_l", 0.4, -2.6, 0.0, 24.0], ["turn_r", 0.4, 2.6, 0.0, 24.0], ["turn_l", 0.4, -2.6, 0.0, 24.0], ["turn_stop", 0.8, 0.0, 0.0, 30.0],
	["fwd_12", 1.2, 0.0, 1.2, 18.0], ["fwd_stop", 0.6, 0.0, 0.0, 30.0], ["back_15", 1.2, 0.0, -1.5, 18.0], ["back_15_stop", 0.6, 0.0, 0.0, 30.0],
	["fwd_diag_r", 1.0, 1.6, 1.6, 18.0], ["fwd_diag_stop", 0.6, 0.0, 0.0, 30.0], ["back_diag_l", 1.0, -1.6, -1.6, 18.0], ["back_diag_stop", 0.6, 0.0, 0.0, 30.0],
	["back_diag_fast_r", 0.8, 3.0, -3.0, 18.0], ["back_diag_fast_stop", 0.8, 0.0, 0.0, 30.0], ["fwd_run", 0.9, 0.0, 4.5, 18.0], ["fwd_run_stop", 0.8, 0.0, 0.0, 30.0],
	# Moves to a known spot (7th value: metres to it along the move, as the AI's move target):
	# a long side move crosses over, a long retreat opens with a drop step, a hard stop brakes.
	# "place" puts the player at (forehand m from the centre line, m from the net) first, so the move has room.
	["place", 0.5, 0.0, 5.0, 30.0], ["cross_r", 0.9, 4.2, 0.0, 14.0, 3.2], ["cross_r_stop", 0.8, 0.0, 0.0, 16.0], ["cross_l", 0.9, -4.2, 0.0, 14.0, 3.2], ["cross_l_stop", 0.8, 0.0, 0.0, 16.0],
	["place", 0.5, 0.0, 3.2, 30.0], ["retreat", 1.1, 0.0, -2.6, 14.0, 2.6], ["retreat_stop", 0.8, 0.0, 0.0, 16.0],
	["place", 0.5, 0.0, 3.2, 30.0], ["retreat_diag", 1.1, -1.6, -2.4, 14.0, 2.8], ["retreat_diag_stop", 0.8, 0.0, 0.0, 16.0],
	["place", 0.5, 0.0, 3.2, 30.0], ["back_short", 0.5, 0.0, -1.8, 14.0, 0.7], ["back_short_stop", 0.6, 0.0, 0.0, 16.0],
	["place", 0.5, 0.0, 7.0, 30.0], ["run_brake", 0.8, 0.0, 4.5, 14.0], ["brake_stop", 0.8, 0.0, 0.0, 16.0]]

var _course: Array = []   # COURSE plus one standing segment per reaction ("react:<name>")
var _out := ""
var _actor := 0
var _game: Node
var _p
var _rig
var _frame := 0
var _phase := "load"
var _seg := 0
var _seg_t := 0.0
var _vel := Vector3.ZERO
var _spot := Vector3.INF   # the move target given to the footwork for this segment (INF: none, a plain stick move)
var _fwd := Vector3.ZERO
var _fh := Vector3.ZERO
var _frames: Array = []
var _prev_feet := {}
var _t0 := 0
var _cost_sum := 0.0
var _cost_n := 0.0
var _cost_max := 0

## Stands in for the player's special-movement hook (match_erne_action.gd): while "active",
## player.gd takes this ground velocity, so its own physics step moves and steps the player.
class CourseMove extends RefCounted:
	var active := true
	var _taken_off := false
	var vel := Vector3.ZERO
	var wish := Vector3.ZERO   # the velocity the course asks for (the stick's push)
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
	func _process(delta: float) -> void: bench._sample(delta)

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mb-out="): _out = a.trim_prefix("--mb-out=")
		if a.begins_with("--mb-actor="): _actor = int(a.trim_prefix("--mb-actor="))
	_t0 = Time.get_ticks_msec()
	_course = COURSE.duplicate(true)
	for z in ZIGZAG:
		for i in int(z[3]):
			_course.append(["%s_%s" % [z[0], "r" if i % 2 == 0 else "l"], z[1], z[2] * (1.0 if i % 2 == 0 else -1.0), 0.0, ZIG_ACCEL])
		_course.append(["%s_stop" % z[0], 0.8, 0.0, 0.0])
	for b in SLOW_SIDE: _course.append([b[0], b[1], b[2], b[3], ZIG_ACCEL])
	for b in BACK_FAST: _course.append([b[0], b[1], b[2], b[3], ZIG_ACCEL])
	for b in LIVE: _course.append([b[0], b[1], b[2], b[3], b[4], true, float(b[5]) if b.size() > 5 else 0.0])
	var R = load("res://scripts/graphics/card_reactions.gd")
	for name in R.REACTIONS:
		_course.append(["react:" + name, R.duration(name) + 0.4, 0.0, 0.0])
	for name in load("res://scripts/graphics/card_expressions.gd").NAMES:
		_course.append(["expr:" + name, 3.0, 0.0, 0.0])
	for i in load("res://scripts/graphics/card_stance.gd").STANCES.size():
		_course.append(["stance:%d" % i, 2.5, 0.0, 0.0])
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new()
	d.bench = self
	d.process_priority = 2000          # after the card rig (1000) and paddle skin (1001)
	d.process_physics_priority = -100  # before anything that reads the player this tick
	root.add_child.call_deferred(d)

func _freeze_match() -> void:
	var players: Array = _game.get_players()
	_p = players[clampi(_actor, 0, players.size() - 1)]
	for pl in players:
		if pl != _p: pl.set_physics_process(false)   # the others stand still
	_p.erne_action = _move   # ours walks the course through its own physics step
	var ball = _game.ball
	ball.set_physics_process(false)
	ball.freeze = true
	ball.is_in_play = false
	ball.global_position = Vector3(0.0, 1.0, -40.0 if _p.global_position.z > 0.0 else 40.0)
	_game.set_physics_process(false)
	var scorer = _game.get("rally_scorer")
	if scorer != null and scorer.has_signal("rally_ended"):
		for c in scorer.rally_ended.get_connections(): scorer.rally_ended.disconnect(c.callable)   # no stray reactions
	var bpc = _game.get("between_point_controller")
	if bpc != null and is_instance_valid(bpc):
		bpc.set("_active", false)
		bpc.set_process(false)
		bpc.set_physics_process(false)
	_fwd = _p._get_forward_axis()
	_fh = _p._get_forehand_axis()
	_rig = _p.get_parent().get_node_or_null("PixelCards_%d" % _p.get_instance_id())

func _physics(delta: float) -> void:
	_frame += 1
	if _phase == "load":
		if _frame >= SETTLE_FRAMES and _game.is_inside_tree() and _game.ball != null:
			_freeze_match()
			_phase = "run"
		return
	if _phase != "run": return
	var seg: Array = _course[_seg]
	if _seg_t == 0.0 and str(seg[0]).begins_with("react:") and _rig != null and _rig.get("_motion") != null:
		var m = _rig._motion
		if m._reactions == null: m._reactions = m.CardReactionsScript.new(_p)
		m._reactions.play(str(seg[0]).trim_prefix("react:"))
	if _seg_t == 0.0 and _rig != null and _rig.get("_motion") != null and _rig._motion._expressions != null:
		_rig._motion._expressions.force(str(seg[0]).trim_prefix("expr:") if str(seg[0]).begins_with("expr:") else ("idle" if str(seg[0]).begins_with("stance:") else ""))
		if _rig._motion._stance != null: _rig._motion._stance.force(int(str(seg[0]).trim_prefix("stance:")) if str(seg[0]).begins_with("stance:") else -1)
	if _game.ball != null: _game.ball.is_in_play = seg.size() > 5 and bool(seg[5])   # rally footwork segments: the ball is in play
	if str(seg[0]) == "place":   # stand at a court position (a jump: the feet reset there)
		if _seg_t == 0.0: _p.global_position = _fh * float(seg[2]) - _fwd * float(seg[3]) + Vector3.UP * _p.global_position.y
		_vel = Vector3.ZERO
		_move.vel = _vel; _move.wish = _vel
		_seg_t += delta
		if _seg_t >= float(seg[1]):
			_seg_t = 0.0
			_seg += 1
		return
	var target: Vector3 = _fh * float(seg[2]) + _fwd * float(seg[3])
	_vel = _vel.move_toward(target, (float(seg[4]) if seg.size() > 4 else ACCEL) * delta)
	_move.vel = _vel
	_move.wish = target
	# No move spot, like your own joystick moves: the player is AI-driven (autoplay), and its frozen
	# AI move target read as a spot the course walks past (side strides then stopped mid-move).
	var brain = _p.get("ai_brain")
	if _seg_t == 0.0: _spot = _p.global_position + target.normalized() * float(seg[6]) if seg.size() > 6 and float(seg[6]) > 0.0 else Vector3.INF
	if brain != null: brain.ai_target_position = _spot
	_seg_t += delta
	if _seg_t >= float(seg[1]):
		_seg_t = 0.0
		_seg += 1
		if _seg >= _course.size():
			_phase = "done"
			_finish()

func _drawn(n: Node3D) -> Vector3:
	return _rig._xf(n).origin if _rig != null else n.get_global_transform_interpolated().origin

func _v(v: Vector3) -> Array: return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]

func _sample(_delta: float) -> void:
	if _phase != "run" or _p == null: return
	var m = _rig.get("_motion") if _rig != null else null
	var row := {"seg": _course[_seg][0], "speed": snappedf(_vel.length(), 0.001), "body": _v(_p.global_position), "vel": _v(_vel)}
	if m != null:
		row["w"] = snappedf(m._weight, 0.001)
		row["stride"] = snappedf(m._stride, 0.001)
		row["react"] = m.reaction()
		row["expr"] = m.expression()
		var lc: Dictionary = m.last_channels
		row["look"] = snappedf(float(lc.get("look", 0.0)), 0.01)
		row["shrug"] = snappedf(float(lc.get("shrug", 0.0)), 0.0001)
		row["head"] = snappedf(float(lc.get("head", 0.0)), 0.01)
		row["torso"] = snappedf(float(lc.get("torso", 0.0)), 0.01)
		row["raise"] = snappedf(m.stand_raise, 0.0001)
		var bends := []
		for side in ["right", "left"]:
			var leg = _p.get(side + "_leg_node")
			for drawn in [true, false]:
				var h: Vector3 = _drawn(leg.thigh_pivot) if drawn else leg.thigh_pivot.get_global_transform_interpolated().origin
				var k: Vector3 = _drawn(leg.shin_pivot) if drawn else leg.shin_pivot.get_global_transform_interpolated().origin
				var a: Vector3 = _drawn(leg.foot_pivot) if drawn else leg.foot_pivot.get_global_transform_interpolated().origin
				bends.append(180.0 - rad_to_deg((h - k).angle_to(a - k)))
		row["knee"] = snappedf(maxf(bends[0], bends[2]), 0.1)        # drawn, the more bent leg
		row["knee_r"] = snappedf(bends[0], 0.1)
		row["knee_l"] = snappedf(bends[2], 0.1)
		row["stance"] = m.stance()
		row["low"] = snappedf(m.shuffle_drop, 0.0001)
		row["hop"] = snappedf(m.flow.x, 0.0001)
		row["drop"] = snappedf(m.flow.y, 0.0001)
		row["turn"] = snappedf(m.flow.z, 0.01)
		row["loco"] = str(_p.leg_ik.locomotion_state) if _p.leg_ik != null else ""
		# Paddle in the hand: how far the drawn grip is from the drawn paddle hand, beyond the gameplay gap.
		var parm = _rig.get("_paddle_arm")
		var pad: Node3D = _p.get("paddle_node")
		if parm != null and pad != null:
			var pxf: Transform3D = pad.get_global_transform_interpolated()
			var hraw: Vector3 = parm.hand_pivot.get_global_transform_interpolated().origin
			row["grip_gap"] = snappedf(absf((m.paddle_delta(parm) * pxf.origin).distance_to(_drawn(parm.hand_pivot)) - pxf.origin.distance_to(hraw)), 0.0001)
		var fr: Vector3 = _drawn(_p.right_leg_node.foot_pivot)
		var fl: Vector3 = _drawn(_p.left_leg_node.foot_pivot)
		var hipc: Vector3 = (_drawn(_p.right_leg_node.thigh_pivot) + _drawn(_p.left_leg_node.thigh_pivot)) * 0.5
		row["feet_wide"] = snappedf(absf((fr - fl).dot(_fh)), 0.001)
		row["feet_fwd"] = snappedf((fr - fl).dot(_fwd), 0.001)    # + = right foot ahead
		row["hip_side"] = snappedf((hipc - (fr + fl) * 0.5).dot(_fh) * signf((fr - fl).dot(_fh)), 0.001)   # + = toward the right foot
		row["heel"] = snappedf(maxf(fr.y, fl.y) - minf(fr.y, fl.y), 0.001)
		var hip_line: Vector3 = _drawn(_p.right_leg_node.thigh_pivot) - _drawn(_p.left_leg_node.thigh_pivot)
		hip_line.y = 0.0
		if hip_line.length() > 0.001: row["feet_side"] = snappedf((fr - fl).dot(hip_line.normalized()), 0.001)   # negative = crossed
		row["knee_game"] = snappedf(maxf(bends[1], bends[3]), 0.1)   # gameplay legs
		row["spin"] = snappedf(rad_to_deg(m.paddle_spin()), 0.1)
		var body_raw: Vector3 = _p.body_pivot.get_global_transform_interpolated().origin
		row["bob"] = snappedf(_drawn(_p.body_pivot).y - body_raw.y, 0.0001)
	var paddle_arm = _rig.get("_paddle_arm") if _rig != null else null
	var arms := {}
	for side in ["right", "left"]:
		var arm = _p.get(side + "_arm_node")
		if arm == null: continue
		var raw: Vector3 = arm.hand_pivot.get_global_transform_interpolated().origin
		var drawn: Vector3 = _drawn(arm.hand_pivot)
		arms[side] = {"free": arm != paddle_arm, "drawn": _v(drawn), "off": snappedf((drawn - raw).dot(_fwd), 0.0001),
			"moved": snappedf((drawn - raw).length(), 0.0001)}
	row["arms"] = arms
	var feet := {}
	for side in ["right", "left"]:
		var leg = _p.get(side + "_leg_node")
		var pos: Vector3 = leg.foot_pivot.global_position
		var locked: bool = bool(_p.leg_ik.get(side + "_foot_locked"))
		var slide := 0.0
		if locked and _prev_feet.has(side) and _prev_feet[side][1]:
			var d: Vector3 = pos - _prev_feet[side][0]
			slide = Vector2(d.x, d.z).length()
		# The drawn foot (the cards: it can sit past the hidden mesh leg's reach in side strides).
		var drawn: Vector3 = _drawn(leg.foot_pivot)
		var dslide := 0.0
		if locked and _prev_feet.has(side) and _prev_feet[side][1]:
			var dd: Vector3 = drawn - _prev_feet[side][2]
			dslide = Vector2(dd.x, dd.z).length()
		_prev_feet[side] = [pos, locked, drawn]
		# Drawn leg stretch: drawn hip to drawn foot over the leg's length (1 = straight; over 1 = the cards stretch).
		var length: float = leg.thigh_pivot.global_position.distance_to(leg.shin_pivot.global_position) + leg.shin_pivot.global_position.distance_to(leg.foot_pivot.global_position)
		var stretch: float = _drawn(leg.thigh_pivot).distance_to(drawn) / maxf(length, 0.01)
		feet[side] = {"locked": locked, "slide": snappedf(slide, 0.00001), "dslide": snappedf(dslide, 0.00001), "drawn": _v(drawn), "stretch": snappedf(stretch, 0.001), "z": snappedf((pos - _p.global_position).dot(_fwd), 0.0001)}
	row["feet"] = feet
	var lik = _p.leg_ik
	if lik != null:   # which stepping system moves the feet (side strides, stance strides, run cycle)
		row["leg"] = {"side": snappedf(float(lik.side_stride_recent), 0.01), "run": bool(lik._run_active), "stroke": lik._stroke_def != null, "fast": bool(lik._side_fast), "phase": str(lik.locomotion_phase), "gait": str(lik.locomotion_gait), "spot": (_v(lik._move_spot() - _p.global_position) if lik._move_spot().is_finite() else null), "amount": snappedf(lik._side_stride_amount(_vel), 0.01), "early_lift": [lik._run_early_liftoff[0], lik._run_early_liftoff[1]], "lunge": snappedf(lik.side_lunge, 0.01), "state": str(lik.locomotion_state), "flags": lik.foot_flags(), "heading": snappedf(float(lik.locomotion_hip_yaw_deg), 0.1), "burst": snappedf(lik.side_burst, 0.01), "ik": [_v(lik.right_foot_smooth), _v(lik.left_foot_smooth)]}
	# Orientation and balance, drawn (the cards): each foot's toe direction against the body's
	# facing (deg, + = turned out, away from the body's middle), each knee against its toes (deg
	# between the knee's push-out direction and the foot's, on the floor), and where the drawn hips
	# sit over the feet.
	if _rig != null:
		var orient := {}
		var hips := Vector3.ZERO
		var dfeet := {}
		for side in ["right", "left"]:
			var leg = _p.get(side + "_leg_node")
			var hip: Vector3 = _drawn(leg.thigh_pivot)
			var knee: Vector3 = _drawn(leg.shin_pivot)
			var ankle: Vector3 = _drawn(leg.foot_pivot)
			hips += hip * 0.5
			dfeet[side] = ankle
			var toe: Vector3 = _rig._xf(leg.foot_pivot).basis * Vector3(0, 0, -1)
			toe.y = 0.0
			var out := 0.0
			var line: Vector3 = ankle - hip
			var along: Vector3 = hip + line * (knee - hip).dot(line) / maxf(line.length_squared(), 1e-6)
			var push: Vector3 = knee - along
			push.y = 0.0
			var knee_toe := 0.0
			if toe.length() > 0.01:
				var side_sign := 1.0 if side == "right" else -1.0
				out = rad_to_deg(_fwd.signed_angle_to(toe.normalized(), Vector3.UP)) * -side_sign
				if push.length() > 0.01: knee_toe = rad_to_deg(push.normalized().angle_to(toe.normalized()))
			orient[side] = {"toe_out": snappedf(out, 0.1), "knee_toe": snappedf(knee_toe, 0.1), "knee_push": snappedf(push.length(), 0.001)}
		row["orient"] = orient
		var mid: Vector3 = (dfeet["right"] + dfeet["left"]) * 0.5
		var span: Vector3 = dfeet["right"] - dfeet["left"]
		span.y = 0.0
		var t: float = 0.5
		if span.length() > 0.05: t = (hips - dfeet["left"]).dot(span) / span.length_squared()
		# Whole-body centre of mass (rough segment masses: torso 50%, pelvis 12%, thighs 2x10%,
		# shins 2x5.5%, upper arms 2x2.8%, forearms 2x2.2%), drawn and gameplay, against the feet.
		var com := {}
		for kind in ["drawn", "game"]:
			var at := func(n: Node3D) -> Vector3: return _drawn(n) if kind == "drawn" else n.global_position
			var ra = _p.right_arm_node
			var la = _p.left_arm_node
			var shoulders: Vector3 = (at.call(ra.upper_pivot) + at.call(la.upper_pivot)) * 0.5
			var sum: Vector3 = (at.call(_p.body_pivot) + shoulders) * 0.5 * 0.50
			var w := 0.50
			var rl = _p.right_leg_node
			var ll = _p.left_leg_node
			sum += (at.call(rl.thigh_pivot) + at.call(ll.thigh_pivot)) * 0.5 * 0.12; w += 0.12
			var fsum := Vector3.ZERO
			for lg in [rl, ll]:
				sum += (at.call(lg.thigh_pivot) + at.call(lg.shin_pivot)) * 0.5 * 0.10
				sum += at.call(lg.shin_pivot).lerp(at.call(lg.foot_pivot), 0.45) * 0.055
				w += 0.155
				fsum += at.call(lg.foot_pivot) * 0.5
			for ar in [ra, la]:
				sum += (at.call(ar.upper_pivot) + at.call(ar.forearm_pivot)) * 0.5 * 0.028
				sum += (at.call(ar.forearm_pivot) + at.call(ar.hand_pivot)) * 0.5 * 0.022
				w += 0.05
			var c: Vector3 = sum / w
			com[kind] = [snappedf((c - fsum).dot(_fwd), 0.001), snappedf((c - fsum).dot(_fh), 0.001)]
		row["cog"] = {"between": snappedf(t, 0.01), "fwd": snappedf((hips - mid).dot(_fwd), 0.001), "side": snappedf((hips - mid).dot(_fh), 0.001), "com": com}
	# Gameplay joints (what bench pose traces hold): must not change for visual-only work.
	var g := []
	for n in [_p.body_pivot, _p.right_arm_node.hand_pivot, _p.left_arm_node.hand_pivot, _p.right_arm_node.upper_pivot,
			_p.left_arm_node.upper_pivot, _p.right_leg_node.foot_pivot, _p.left_leg_node.foot_pivot, _p.paddle_node]:
		g.append(_v(n.global_position))
	row["g"] = g
	if _rig != null:
		var torso: Node3D = _p.body_pivot.get_node_or_null("TorsoMesh")
		var rs: Vector3 = _drawn(_p.right_arm_node.upper_pivot)
		var ls: Vector3 = _drawn(_p.left_arm_node.upper_pivot)
		var rr: Vector3 = _p.right_arm_node.upper_pivot.get_global_transform_interpolated().origin
		var lr: Vector3 = _p.left_arm_node.upper_pivot.get_global_transform_interpolated().origin
		var a: Vector3 = rs - ls; a.y = 0.0
		var b: Vector3 = rr - lr; b.y = 0.0
		row["twist"] = snappedf(rad_to_deg(b.signed_angle_to(a, Vector3.UP)), 0.01) if a.length() > 0.01 and b.length() > 0.01 and torso != null else 0.0
	var pm = root.get_node_or_null("PerfMonitor")
	if pm != null:
		var c: Array = pm.get_script().get("_frame_costs").get("card.motion", [])
		if not c.is_empty():
			_cost_sum += float(c[1]); _cost_n += 1.0; _cost_max = maxi(_cost_max, int(c[2]))
	_frames.append(row)

func _finish() -> void:
	var out := {"course": _course, "frames": _frames, "wall_ms": Time.get_ticks_msec() - _t0,
		"perf": {"card_motion_us_mean": snappedf(_cost_sum / maxf(_cost_n, 1.0), 0.1), "card_motion_us_max": _cost_max}}
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		f.close()
	quit()
