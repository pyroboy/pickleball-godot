class_name PlayerAIBrain extends Node
const WristReach = preload("res://scripts/paddle_wrist_reach.gd")
const PaddleDimensions = preload("res://scripts/paddle_dimensions.gd")
const PlannedGrip = preload("res://scripts/held_preparation_reach.gd")
const MotionContext = preload("res://scripts/rally_motion_context.gd")
const DriveMotion = preload("res://scripts/drive_serve_motion.gd")
const Movement = preload("res://scripts/ai_match_movement.gd")
const MatchTactics = preload("res://scripts/ai_match_tactics.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const _EarlyTuning = preload("res://scripts/gameplay_tuning.gd")
const _HuntReady = preload("res://scripts/hunt_ready.gd")


const _PC = preload("res://scripts/player.gd")

const PP_FOREHAND: int = _PC.PaddlePosture.FOREHAND
const PP_FORWARD: int = _PC.PaddlePosture.FORWARD
const PP_BACKHAND: int = _PC.PaddlePosture.BACKHAND
const PP_MEDIUM_OVERHEAD: int = _PC.PaddlePosture.MEDIUM_OVERHEAD
const PP_HIGH_OVERHEAD: int = _PC.PaddlePosture.HIGH_OVERHEAD
const PP_LOW_FOREHAND: int = _PC.PaddlePosture.LOW_FOREHAND
const PP_LOW_FORWARD: int = _PC.PaddlePosture.LOW_FORWARD
const PP_LOW_BACKHAND: int = _PC.PaddlePosture.LOW_BACKHAND
const PP_CHARGE_FOREHAND: int = _PC.PaddlePosture.CHARGE_FOREHAND
const PP_CHARGE_BACKHAND: int = _PC.PaddlePosture.CHARGE_BACKHAND
const PP_WIDE_FOREHAND: int = _PC.PaddlePosture.WIDE_FOREHAND
const PP_WIDE_BACKHAND: int = _PC.PaddlePosture.WIDE_BACKHAND
const PP_VOLLEY_READY: int = _PC.PaddlePosture.VOLLEY_READY
const PP_MID_LOW_FOREHAND: int = _PC.PaddlePosture.MID_LOW_FOREHAND
const PP_MID_LOW_BACKHAND: int = _PC.PaddlePosture.MID_LOW_BACKHAND
const PP_MID_LOW_FORWARD: int = _PC.PaddlePosture.MID_LOW_FORWARD
const PP_MID_LOW_WIDE_FOREHAND: int = _PC.PaddlePosture.MID_LOW_WIDE_FOREHAND
const PP_MID_LOW_WIDE_BACKHAND: int = _PC.PaddlePosture.MID_LOW_WIDE_BACKHAND
const PP_LOW_WIDE_FOREHAND: int = _PC.PaddlePosture.LOW_WIDE_FOREHAND
const PP_LOW_WIDE_BACKHAND: int = _PC.PaddlePosture.LOW_WIDE_BACKHAND
const PP_READY: int = _PC.PaddlePosture.READY


const AI_RECEIVE_X_TOLERANCE: = 0.25
const AI_RECEIVE_Z_TOLERANCE: = 0.2
const AI_WEAK_SERVE_SPEED_THRESHOLD: = 7.2
const AI_STRONG_SERVE_SPEED_THRESHOLD: = 11.2
const AI_WEAK_SERVE_FORWARD_BIAS: = 0.55
const AI_STRONG_SERVE_BACK_BIAS: = 0.7
const AI_FOREHAND_PREFERENCE: = 1.0
const AI_FORWARD_PREFERENCE: = 0.78
const AI_BACKHAND_PREFERENCE: = 0.55
const AI_OVERHEAD_PREFERENCE: = 0.92
const AI_LOW_FOREHAND_PREFERENCE: = 0.95
const AI_LOW_FORWARD_PREFERENCE: = 0.7
const AI_LOW_BACKHAND_PREFERENCE: = 0.45
const AI_WIDE_FOREHAND_PREFERENCE: = 0.62
const AI_WIDE_BACKHAND_PREFERENCE: = 0.28
const AI_VOLLEY_READY_PREFERENCE: = 0.7
const AI_MID_LOW_FOREHAND_PREFERENCE: = 0.9
const AI_MID_LOW_BACKHAND_PREFERENCE: = 0.45
const AI_MID_LOW_FORWARD_PREFERENCE: = 0.65
const AI_MID_LOW_WIDE_FOREHAND_PREFERENCE: = 0.48
const AI_MID_LOW_WIDE_BACKHAND_PREFERENCE: = 0.2
const AI_LOW_WIDE_FOREHAND_PREFERENCE: = 0.6
const AI_LOW_WIDE_BACKHAND_PREFERENCE: = 0.22
const AI_INTERCEPT_BODY_BACK_OFFSET: = 0.28
const AI_INTERCEPT_PADDLE_CLEARANCE: = 0.12
const AI_INTERCEPT_BODY_LATERAL_WEIGHT: = 0.2
const MEDIUM_OVERHEAD_TRIGGER_HEIGHT: = 1.05
const HIGH_OVERHEAD_TRIGGER_HEIGHT: = 1.4
const OVERHEAD_TRIGGER_RADIUS: = 1.7
const OVERHEAD_RELEASE_HEIGHT: = 0.62
const OVERHEAD_RELEASE_RADIUS: = 2.0
const JUMP_VELOCITY: = PickleballConstants.JUMP_VELOCITY
const JUMP_GRAVITY: = PickleballConstants.JUMP_GRAVITY
const _Ball: = preload("res://scripts/ball.gd")
const _Flight: = preload("res://scripts/ball_flight_predictor.gd")
const SMASH_FORCE_BONUS: = 1.35
const SMASH_DOWNWARD_BIAS: = 0.22
const AI_MARKER_HEIGHT: = 0.09
const AI_TARGET_RECOMMIT_DISTANCE: = 0.55
const AI_TARGET_POST_BOUNCE_RECOMMIT_DISTANCE: = 0.45
const AI_RECEIVE_MARKER_LANE_OFFSET: = 0.16
const AI_RECEIVE_MARKER_BOUNCE_PULL: = 0.72
const AI_HIT_COOLDOWN: = 0.16
const AI_HIT_CONTACT_WINDOW: = 0.34
const AI_CHARGE_DURATION: = 0.32
const AI_CHARGE_START_DISTANCE: = 2.4
const AI_TRAJECTORY_DURATION: = 0.6
const COURT_FLOOR_Y: = PickleballConstants.FLOOR_Y


enum AIState{
	INTERCEPT_POSITION, 
	CHARGING, 
	HIT_BALL, 
}

var ai_state: int = AIState.INTERCEPT_POSITION
var ai_desired_posture: int = 0
var ai_target_position: Vector3 = Vector3.ZERO
var ai_predicted_bounce_position: Vector3 = Vector3.ZERO
var ai_predicted_contact_position: Vector3 = Vector3.ZERO
var ai_selected_contact_reachable: bool = false
var ai_selected_contact_time: float = -1.0
var _charge_contact_position: Vector3 = Vector3.ZERO
var _charge_contact_deadline: float = -1.0
var _charge_contact_flight: int = -1
var last_contact_execution: Dictionary = {}
var _execution_commit_token: int = 0
var _execution_commit_flight: int = -1
var _execution_commit_active := false
var _execution_reaction_latency := -1.0
var _charge_target_position: Vector3 = Vector3.ZERO
var _charge_posture: int = PP_READY
var last_ai_contact_correction: float = 0.0

var last_ai_support_refresh_evidence: Dictionary = {}
var _last_support_attempt_tick: int = -1
var _exchange_align_head: = Vector3.ZERO
var _exchange_align_flight: = -1
var incoming_pose_override: PostureDefinition
var ai_reach_pose: PostureDefinition
var _charge_reach_pose: PostureDefinition
var last_kitchen_tactic: = "NORMAL"
var extra_reaction_delay: = 0.0
var _tactic_rng: = RandomNumberGenerator.new()
var playing_style_id: int = 0





var _ball_history: Array = []
var _observation_time: float = 0.0
var _observed_opponent: Vector3 = Vector3(0, 0, 6.0)
var _movement_plan: Dictionary = {}
var _movement_plan_due: float = 0.0
var last_match_tactic: String = "RETURN"
var last_match_shot: Dictionary = {}
var motion_context: Dictionary = {}
var _planned_shot: Dictionary = {}
var _planned_flight: int = -1
var _planned_bounces: int = -1
var _planned_contact_grip: PostureDefinition
var _observed_flight_id: int = -1
var _perception_ready: bool = false
# Availability of this callback's coherent opponent observation is separate
# from the already delayed, flight-bound Ball perception.
var _opponent_sample_available: bool = true
var _perceived_state: Dictionary = {}
var _predicted_flight: Dictionary = {}
var _predicted_flight_frame: int = -1
const REACTION_LATENCY_FRAMES_EASY: = 18
const REACTION_LATENCY_FRAMES_MED: = 12
const REACTION_LATENCY_FRAMES_HARD: = 8
# Reflex read: a hard-hit ball (drive, smash) is read off the opponent's swing, so the
# AI reacts faster to it. Without this the 0.2-0.3 s delay used up most of the
# 0.4-0.5 s a 19 m/s drive takes to reach the kitchen line (bench: 62% returned).
const FAST_READ_SPEED := 10.0                                 # m/s at the first look
const FAST_READ_SECONDS: Array[float] = [0.16, 0.13, 0.10]    # easy, medium, hard
var _incoming_fast := false
var ai_committed_target_position: Vector3 = Vector3.ZERO
var ai_committed_bounce_position: Vector3 = Vector3.ZERO
var ai_committed_contact_position: Vector3 = Vector3.ZERO
var ai_hit_cooldown: float = 0.0
var ai_charge_time: float = 0.0
var ai_is_charging: bool = false
var ai_swing_threshold: float = 0.2
var ai_difficulty: int = 0
var ai_ball_bounced_on_side: bool = false
var _game_node = null
var ai_trajectory_mesh_instance: MeshInstance3D = null

var ai_trajectory_mesh: ImmediateMesh = null
var ai_trajectory_material: StandardMaterial3D = null
var ai_trajectory_timer: float = 0.0
var ai_movement_enabled: bool = true
var _ai_debug_frame: int = 0
var _ai_last_state: int = -1


var ai_target_indicator_position: Vector3 = Vector3.ZERO
var ai_bounce_indicator_position: Vector3 = Vector3.ZERO
var ai_contact_indicator_position: Vector3 = Vector3.ZERO

var _player

const OVERHEAD_PREFER_HEIGHT := 1.4   # m above the floor: take it in the air from here
const RISE_CONTACT_HEIGHT := 0.5    # m above the floor a bounced ball is ideally met at
const RISE_CONTACT_WEIGHT := 2.5    # score (~seconds) per metre below that
const RUN_SLACK := 0.6           # m of spare run a contact should leave
const RUN_SLACK_WEIGHT := 1.2    # score (~seconds) per metre short of that
const OVERHEAD_PREFERENCE := 1.0     # score bonus (~seconds): a reachable high ball beats letting it drop

const SIDE_SWITCH_WEIGHT := 0.45   # score (~seconds) per metre the contact moves across the body vs the running plan
const LUNGE_ALLOWANCE := 0.45   # m of the final approach a lunge / reach covers
const LUNGE_WINDOW_SECONDS := 0.4   # fast ball: lunge over the last 0.4 s before contact

func _ready() -> void :
	_player = get_parent() as CharacterBody3D
	RuntimePolicy.seed_rng(_tactic_rng, 13)


func ground_velocity(input_dir: Vector3, delta: float) -> Vector3:
	var lunge: bool = _incoming_fast and ai_selected_contact_reachable and ai_selected_contact_time >= 0.0 and ai_selected_contact_time <= LUNGE_WINDOW_SECONDS
	_player.move_speed = Movement.speed(ai_difficulty) * (Movement.LUNGE_SPEED_MUL if lunge else 1.0)
	var desired: Vector3 = Movement.velocity(_player.current_velocity, input_dir, ai_target_position - _player.global_position, ai_difficulty, delta, lunge)
	# A pair slide is a side shuffle at its own pace, not a run (unless there is depth to cover).
	if _pair_tick == Engine.get_physics_frames() and absf(ai_target_position.z - _player.global_position.z) < _EarlyTuning.PAIR_SLIDE_ONLY_Z and desired.length() > _pair_speed:
		var flat: Vector3 = Vector3(_player.current_velocity.x, 0.0, _player.current_velocity.z)
		desired = flat.move_toward(desired.normalized() * _pair_speed, Movement.BRAKES[2] * maxf(delta, 0.0))
	var coordination = _team_coordination()
	return coordination.filter_ground_velocity(self, desired, delta) if coordination != null else desired

func _team_coordination():
	return _game_node.team_coordination if _game_node != null and "team_coordination" in _game_node else null

func get_ai_input(delta: float = -1.0) -> Vector3:
	var _pt := Time.get_ticks_usec()
	var _pr = _perf_get_ai_input(delta)
	PerfMonitor.record("ai.input", Time.get_ticks_usec() - _pt)
	return _pr

func _perf_get_ai_input(delta: float = -1.0) -> Vector3:
	var input_dir: Vector3 = Vector3.ZERO

	var ball: RigidBody3D = _player._get_ball_ref()

	if ball == null:
		return input_dir

	_update_foot_legality()


	_player.move_speed = Movement.speed(ai_difficulty)
	_sample_ball_history(ball, delta)

	var _ball_pos: Vector3 = ball.global_position
	var my_pos: Vector3 = _player.global_position
	var target_x: float = my_pos.x
	var target_z: float = my_pos.z


	if ball.has_method("get_last_hit_by") and ball.get_last_hit_by() == _player.player_num:
		ai_selected_contact_reachable = false
		ai_selected_contact_time = -1.0
		var coordination = _team_coordination()
		var brace: float = maxf(_brace_depth(ball), _drive_guard_depth(ball))
		if coordination != null:
			var decision: Dictionary = coordination.advise(self, {}, delta)
			if brace > 0.0:
				# Smash coming: give ground to block it (POSITION_PLAN.md, bracing).
				var t: Vector3 = decision.get("target", _player.global_position)
				var own_sign: float = -1.0 if _player.court_side == 1 else 1.0
				if absf(t.z) < brace: t.z = own_sign * brace
				decision = decision.duplicate(); decision["target"] = t
			decision = _pair_slide(ball, decision, delta)
			return coordination.cover_input(self, decision)
		var ready_z: float = (_player.min_z + _player.max_z) * 0.6
		# Follow a soft ball/return toward a legal kitchen-line position. Keep the
		# server back until the compulsory return bounce has happened.
		if ball.both_bounces_complete or ball.serve_team != _player.player_num:
			var recovery_depth: float = 4.4 if last_match_tactic == "DRIVE" else PickleballConstants.NON_VOLLEY_ZONE + 0.75
			ready_z = (-1.0 if _player.court_side == 1 else 1.0) * recovery_depth
		if brace > 0.0: ready_z = (-1.0 if _player.court_side == 1 else 1.0) * maxf(absf(ready_z), brace)
		var ready_x: float = 0.0
		var practice = _exchange_practice()
		if practice:
			var home: Vector3 = practice.get_exchange_home(_player.team_id)
			ready_x = home.x
			ready_z = home.z
		target_x = ready_x
		target_z = ready_z
		_commit_ai_target_position(Vector3(target_x, _player.ground_y, target_z))
		ai_predicted_contact_position = Vector3(ready_x, _player.ground_y + 0.5, ready_z)
		var ready_x_tol: float = 0.4
		var ready_z_tol: float = 0.4
		if my_pos.x > target_x + ready_x_tol:
			input_dir.x = -1
		elif my_pos.x < target_x - ready_x_tol:
			input_dir.x = 1
		if my_pos.z > target_z + ready_z_tol:
			input_dir.z = -1
		elif my_pos.z < target_z - ready_z_tol:
			input_dir.z = 1
		return input_dir
	if not _perception_ready:
		return input_dir

	var predicted_landing: Vector3
	var intercept_solution: Dictionary
	if not _opponent_sample_available:
		if not _has_latched_observed_stroke(ball):
			ai_selected_contact_reachable = false
			ai_selected_contact_time = -1.0
			return input_dir
		# Continue only the actual previously captured stroke. Do not run a new
		# intercept/tactical choice using unavailable opponent observations.
		predicted_landing = ai_predicted_bounce_position
		intercept_solution = {"target": _charge_target_position, "contact": _charge_contact_position,
			"posture": _charge_posture, "def": _charge_reach_pose, "reachable": true,
			"time": maxf(0.0, _charge_contact_deadline - _observation_time)}
	else:
		predicted_landing = _predict_first_bounce_position(ball)
		# Reconsider foot travel at a human cadence; contact support may still track
		# continuously inside the physically reachable paddle envelope.
		# Perf: an intercept solve can cost ~25 ms (select_extended fallback). After a
		# hit every AI re-plans on the same tick, stacking into one long frame, so at
		# most one AI re-plans per physics tick; the others keep their plan (or hold
		# position) for a tick or two, like a slightly longer reaction.
		var tick: int = Engine.get_physics_frames()
		# Last moments before contact: keep the reachable plan (contact point and pose) instead
		# of re-solving onto a different point of the same flight, which switched the pose
		# right as the swing began (tools/pose_timeline.py --flights).
		var plan_left: float = float(_movement_plan.get("time", -1.0)) - (_observation_time - float(_movement_plan.get("observed_at", _observation_time)))
		var plan_locked: bool = not _movement_plan.is_empty() and bool(_movement_plan.get("reachable", false))\
			and int(_movement_plan.get("flight_id", -1)) == ball.flight_id and plan_left > 0.0 and plan_left < PLAN_LOCK_SECONDS
		# Plan once per ball (PerfToggles.ai_plan_once): past the human re-read cadence, a plan is
		# only solved again when the read flight changed (bounce, net, new read off the real
		# ball), it was not reachable, or the player can no longer get to its spot in time.
		var replan: bool = _observation_time >= _movement_plan_due and not plan_locked
		if replan and PerfToggles.ai_plan_once and not _movement_plan.is_empty():
			replan = _plan_stale(ball, plan_left)
		if (_movement_plan.is_empty() or replan) and _intercept_slot_tick != tick:
			_intercept_slot_tick = tick
			_movement_plan = _get_ai_intercept_solution(predicted_landing)
			_movement_plan_due = _observation_time + Movement.REPLAN_SECONDS[clampi(ai_difficulty, 0, 2)]
			_movement_plan["observed_at"] = _observation_time
			_movement_plan["flight_id"] = ball.flight_id
			_movement_plan["trace_serial"] = _base_flight_serial
			if PerfToggles.ai_plan_once and bool(_movement_plan.get("reachable", false)) and _base_lookup(float(_movement_plan.get("time", -1.0))):
				_movement_plan["contact_bounces"] = _lookup_bounces
		if _movement_plan.is_empty():
			intercept_solution = {"target": _player.global_position, "posture": PP_READY, "contact": predicted_landing,
				"time": -1.0, "reachable": false, "observed_at": _observation_time, "deferred": true}
		else:
			intercept_solution = _movement_plan.duplicate()
		if float(intercept_solution.time) > 0.0:
			intercept_solution.time = maxf(0.0, float(intercept_solution.time) - (_observation_time - float(intercept_solution.observed_at)))
		if not intercept_solution.get("deferred", false): _retire_uncommitted_unreachable_charge(ball, intercept_solution)
	var coordination = _team_coordination()
	if coordination != null:
		var decision: Dictionary = coordination.advise(self, intercept_solution, delta)
		if not decision.pursue:
			ai_selected_contact_reachable = false
			ai_selected_contact_time = -1.0
			var cover_dir: Vector3 = coordination.cover_input(self, decision)
			var cover_key: Array = [ball.flight_id, "cover", ai_is_charging, snappedf(ai_target_position.x, 0.2), snappedf(ai_target_position.z, 0.2)]
			if cover_key != _move_note_key:
				_move_note_key = cover_key
				PerfMonitor.note("ai_move", {"actor": _player.get_actor_id(), "flight": ball.flight_id, "cover": true, "charging": ai_is_charging, "reason": str(decision.get("reason", "")),
					"owner": int(decision.get("owner", -1)), "target": [snappedf(ai_target_position.x, 0.01), snappedf(ai_target_position.z, 0.01)],
					"root": [snappedf(_player.global_position.x, 0.01), snappedf(_player.global_position.z, 0.01)]})
			return cover_dir
	var intercept_target: Vector3 = intercept_solution["target"] as Vector3
	ai_desired_posture = int(intercept_solution["posture"])
	ai_reach_pose = intercept_solution.get("def")
	var selected_contact: Vector3 = intercept_solution["contact"]
	ai_selected_contact_reachable = bool(intercept_solution["reachable"])
	ai_selected_contact_time = float(intercept_solution["time"])
	# Jump smash: a reachable High Overhead contact gets the same small jump the
	# human uses, timed by request_contextual_jump to peak at contact.
	if ai_selected_contact_reachable and ai_desired_posture == PP_HIGH_OVERHEAD and ai_reach_pose != null and not _player.is_jumping:
		_player.request_contextual_jump({"posture": PP_HIGH_OVERHEAD, "def": ai_reach_pose, "point": selected_contact,
			"time": ai_selected_contact_time, "bounces": ball.bounces_since_last_hit}, 1.0)
	if ai_is_charging and ai_state == AIState.CHARGING and _charge_contact_position != Vector3.ZERO:
		selected_contact = _charge_contact_position
		intercept_target = _charge_target_position
		ai_desired_posture = _charge_posture
		ai_reach_pose = _charge_reach_pose
		ai_selected_contact_reachable = true
		ai_selected_contact_time = maxf(0.0, _charge_contact_deadline - _observation_time)


	# Ordinary prediction and its movement/contact policy have priority. Special
	# actions see the same real flight only when that ordinary route is absent.
	# The Erne has its own switch (gameplay_tuning ERNE_ON); MATCH_SPECIAL_ACTIONS also
	# enables the grounded reach below.
	if not ai_selected_contact_reachable and (PickleballConstants.MATCH_SPECIAL_ACTIONS or _EarlyTuning.ERNE_ON):
		if _player.erne_action != null and _player.erne_action.maybe_start_ai(ball, _get_predicted_flight(ball), {"normal_reachable": false, "flight_id": ball.flight_id}):
			PerfMonitor.note("special_action", {"kind": "ERNE", "actor": _player.player_num})
			return Vector3.ZERO
	# Erne as an attack (chance rule): a reachable wide ball with room beside the post.
	if _EarlyTuning.ERNE_ON and ai_selected_contact_reachable and _player.erne_action != null and not _player.erne_action.active \
			and absf(_player.global_position.x) >= PickleballConstants.COURT_WIDTH * 0.5 - 0.85 and _special_roll(ball) < float(_EarlyTuning.ERNE_CHANCE[clampi(ai_difficulty, 0, 2)]):
		if _player.erne_action.maybe_start_ai(ball, _get_predicted_flight(ball), {"normal_reachable": false, "flight_id": ball.flight_id}):
			PerfMonitor.note("special_action", {"kind": "ERNE", "actor": _player.player_num, "attack": true})
			return Vector3.ZERO
	if not ai_selected_contact_reachable and PickleballConstants.MATCH_SPECIAL_ACTIONS:
		# The reach driver refuses a call without the AI's delayed view of the
		# ball; it was called with none, so the AI never lunged for a ball it
		# could not walk to.
		if _player.special_reach_driver != null:
			var seen: Dictionary = preload("res://scripts/special_action_identity.gd").annotate(_player,
				{"ready": _perception_ready, "bounces": _observed_contact_bounces(), "flight_id": _observed_flight_id})
			if _player.special_reach_driver.maybe_start_ai(_get_predicted_flight(ball), seen):
				PerfMonitor.note("special_action", {"kind": "REACH", "actor": _player.player_num})
				return Vector3.ZERO

	# Momentum hold: after a volley the player stays behind the kitchen line until balanced
	# (stepping in before that is a momentum fault). More volleys at the line need it.
	if _EarlyTuning.LINE_VOLLEY_ON and _game_node != null and _game_node.rally_scorer.momentum_watched(_player.get_actor_id()):
		intercept_target.z = _outside_kitchen_depth(intercept_target.z, PickleballConstants.NON_VOLLEY_ZONE + 0.42)
	intercept_target.x = clamp(intercept_target.x, _player.min_x, _player.max_x)
	intercept_target.z = clamp(intercept_target.z, _player.min_z, _player.max_z)

	var paddle_target_position: Vector3 = intercept_target + _player._get_posture_offset_for(ai_desired_posture)



	var _state_changed: bool = ai_state != _ai_last_state
	_ai_debug_frame += 1
	if _state_changed or _ai_debug_frame >= 120:
		_ai_debug_frame = 0
		_ai_last_state = ai_state
		var _posture_name: String = _player.DEBUG_POSTURE_NAMES[ai_desired_posture] if ai_desired_posture < _player.DEBUG_POSTURE_NAMES.size() else "??"
		var _state_name: String = ["INTERCEPT", "CHARGING", "HIT"][ai_state] if ai_state < 3 else "??"
		if RuntimePolicy.developer_tools: print("[AI] %s %s | bodyZ=%.1f ballZ=%.1f tgtZ=%.1f p2b=%.1f ballY=%.2f bnc=%s bos=%s chg=%s" % [
			_state_name, _posture_name, my_pos.z, ball.global_position.z, 
			intercept_target.z, my_pos.distance_to(ball.global_position), 
			ball.global_position.y, ball.ball_bounced_since_last_hit, 
			ai_ball_bounced_on_side, ai_is_charging])


	if ai_state != AIState.CHARGING:
		if bool(intercept_solution["reachable"]) and paddle_target_position.distance_to(selected_contact) <= 0.5:
			ai_state = AIState.HIT_BALL
		else:
			ai_state = AIState.INTERCEPT_POSITION
	target_x = intercept_target.x
	target_z = intercept_target.z
	ai_committed_target_position = Vector3(target_x, _player.ground_y, target_z)
	ai_committed_bounce_position = predicted_landing
	ai_committed_contact_position = selected_contact
	ai_target_position = ai_committed_target_position
	ai_predicted_bounce_position = predicted_landing
	ai_predicted_contact_position = selected_contact
	_note_move_plan(ball, selected_contact)


	var x_tol: float = AI_RECEIVE_X_TOLERANCE
	var z_tol: float = AI_RECEIVE_Z_TOLERANCE
	if ai_state == AIState.CHARGING:
		x_tol = 0.06
		z_tol = 0.06

	if my_pos.x > target_x + x_tol:
		input_dir.x = -1
	elif my_pos.x < target_x - x_tol:
		input_dir.x = 1

	if my_pos.z > target_z + z_tol:
		input_dir.z = -1
	elif my_pos.z < target_z - z_tol:
		input_dir.z = 1

	return input_dir


# Bench diagnostic: one "ai_move" note each time the standing target, contact pose or
# charge state of the pursued ball changes (not per tick).
var _move_note_key: Array = []
func _note_move_plan(ball, contact: Vector3) -> void:
	if not MISS_TRACKING: return   # bench diagnostic
	var key: Array = [ball.flight_id, ai_desired_posture, ai_is_charging, ai_selected_contact_reachable, snappedf(ai_target_position.x, 0.2), snappedf(ai_target_position.z, 0.2)]
	if key == _move_note_key: return
	_move_note_key = key
	PerfMonitor.note("ai_move", {"actor": _player.get_actor_id(), "flight": ball.flight_id, "posture": ai_desired_posture, "charging": ai_is_charging,
		"reachable": ai_selected_contact_reachable, "in": snappedf(ai_selected_contact_time, 0.01),
		"target": [snappedf(ai_target_position.x, 0.01), snappedf(ai_target_position.z, 0.01)],
		"contact": [snappedf(contact.x, 0.01), snappedf(contact.y, 0.01), snappedf(contact.z, 0.01)],
		"root": [snappedf(_player.global_position.x, 0.01), snappedf(_player.global_position.z, 0.01)],
		"vel": [snappedf(_player.current_velocity.x, 0.1), snappedf(_player.current_velocity.z, 0.1)]})

func _get_posture_for_height(rel_height: float) -> Array[int]:


	var candidates: Array[int] = []
	for def in PostureLibrary.instance().all_definitions():
		if def.has_zone and rel_height >= def.zone_y_min - 0.03 and rel_height <= def.zone_y_max + 0.03:
			candidates.append(def.posture_id)
	return candidates


static var _intercept_slot_tick: int = -1   # physics tick of the last AI intercept solve (any AI)

func _get_ai_intercept_solution(predicted_ball_pos: Vector3) -> Dictionary:
	var _pt := Time.get_ticks_usec()
	var _pr = _perf_get_ai_intercept_solution(predicted_ball_pos)
	PerfMonitor.record("ai.get_ai_intercept_solution", Time.get_ticks_usec() - _pt)
	return _pr

func _perf_get_ai_intercept_solution(predicted_ball_pos: Vector3) -> Dictionary:
	var ball: RigidBody3D = _player._get_ball_ref()
	var best_target: Vector3 = _player.global_position
	var best_score: float = INF
	var best_posture: int = PP_READY
	var best_contact: Vector3 = predicted_ball_pos
	var best_time: float = -1.0
	var flight: Dictionary = _get_predicted_flight(ball)
	var samples: Array = flight.get("samples", [])
	var bounce_origin: int = _observed_contact_bounces()
	if bounce_origin < 0 or bounce_origin >= 2 or not ball.is_in_play or ball.bounces_since_last_hit >= 2:
		return {"target": best_target, "posture": best_posture, "contact": best_contact, "time": -1.0, "reachable": false}
	# A read-only public ball-state view changes only the forecast's bounce base.
	# The extended planner must not add current live bounces to delayed samples.
	var forecast_ball := {"bounces_since_last_hit": bounce_origin, "is_in_play": ball.is_in_play,
		"last_hit_by": ball.last_hit_by, "last_hit_court_side": ball.last_hit_court_side,
		"both_bounces_complete": ball.both_bounces_complete, "global_position": ball.global_position,
		"linear_velocity": ball.linear_velocity, "wall_practice_active": ball.wall_practice_active,
		"wall_return_ready": ball.wall_return_ready, "BALL_RADIUS": ball.BALL_RADIUS}

	var zone_library: PostureLibrary = PostureLibrary.instance()
	var forehand_axis: Vector3 = _player._get_forehand_axis()
	var forward_axis: Vector3 = _player._get_forward_axis()
	var shoulder_offset: Vector3 = PaddleReach.shoulder_world(_player) - _player.global_position
	var move_speed: float = _player.move_speed
	var legal_after: float = 0.0
	if not ball.both_bounces_complete and bounce_origin == 0:
		legal_after = INF
		for bounce in flight.get("bounce_events", []):
			if _on_own_half(bounce["pos"]):
				legal_after = bounce["time"]
				break

	var fast_at_line: bool = _EarlyTuning.FAST_LINE_REACH_ON and ball.linear_velocity.length() >= _EarlyTuning.FAST_BALL_SPEED \
		and absf(_player.global_position.z) <= _EarlyTuning.FAST_LINE_DEPTH and ball.both_bounces_complete
	var soft_line_volley: bool = _EarlyTuning.LINE_VOLLEY_ON and ball.both_bounces_complete and ball.linear_velocity.length() < _EarlyTuning.HUNT_MAX_SPEED
	# Hitting side of the plan already being run for this flight (contact left / right of the
	# standing spot, m along the forehand axis).
	var keep_side: bool = not _movement_plan.is_empty() and bool(_movement_plan.get("reachable", false)) and int(_movement_plan.get("flight_id", -1)) == ball.flight_id
	var kept_lateral: float = (Vector3(_movement_plan.contact) - Vector3(_movement_plan.target)).dot(forehand_axis) if keep_side else 0.0
	var practice = _exchange_practice()
	var zone_defs: Array = zone_library.all_definitions()
	var behind_ok: bool = preload("res://scripts/incoming_contact_planner.gd").may_contact_behind(_player)
	for sample_index in range(1, samples.size(), 3):
		var sample: Dictionary = samples[sample_index]
		var contact_point: Vector3 = sample["pos"]
		var contact_time: float = sample["time"]
		var total_bounces: int = bounce_origin + int(sample.get("bounces", 0))
		if total_bounces >= 2: continue
		if practice and practice.needs_bounce() and total_bounces == 0:
			continue
		if contact_time < legal_after or contact_point.z < _player.min_z or contact_point.z > _player.max_z:
			continue
		if contact_point.x < _player.min_x or contact_point.x > _player.max_x:
			continue
		if contact_point.y < _Flight.FLOOR_REST_Y + 0.12:
			continue
		# Kitchen guard: a rally volley met far inside the kitchen plane carried the
		# AI over the line (momentum / kitchen-volley faults). Let that ball bounce.
		# Line volley: a soft ball may be met a little inside the plane (arm over the line,
		# feet behind it), so a dink can be taken out of the air.
		var line_volley: bool = soft_line_volley and total_bounces == 0 and contact_point.y - COURT_FLOOR_Y >= _EarlyTuning.LINE_VOLLEY_MIN_HEIGHT
		if _EarlyTuning.KITCHEN_GUARD_ON and total_bounces == 0 and ball.both_bounces_complete \
				and absf(contact_point.z) < PickleballConstants.NON_VOLLEY_ZONE - (_EarlyTuning.LINE_VOLLEY_REACH if line_volley else _EarlyTuning.KITCHEN_GUARD_REACH):
			continue
		var rel_height: float = contact_point.y - COURT_FLOOR_Y
		# Same postures and order as _get_posture_for_height, without an array per sample.
		for zone_def in zone_defs:
			if not (zone_def.has_zone and rel_height >= zone_def.zone_y_min - 0.03 and rel_height <= zone_def.zone_y_max + 0.03): continue
			if zone_def.zone_behind > 0.0 and not behind_ok: continue   # tweener / behind-the-back: tricksters only
			var posture: int = zone_def.posture_id
			var def: PostureDefinition = zone_library.get_def(posture)
			if def == null or not def.has_zone:
				continue
			var posture_offset: Vector3 = _player._get_posture_offset_for(posture)
			var candidate_target: Vector3 = contact_point - posture_offset
			candidate_target.y = _player.ground_y
			candidate_target.x = clampf(candidate_target.x, _player.min_x, _player.max_x)
			candidate_target.z = clampf(candidate_target.z, _player.min_z, _player.max_z)
			if practice and practice.drill_mode == "HANDS":
				candidate_target.z = _outside_kitchen_depth(candidate_target.z, practice.HANDS_SAFE_Z)
				candidate_target.x = clampf(candidate_target.x, -0.14, 0.14)
			if total_bounces == 0:


				candidate_target.z = _outside_kitchen_depth(candidate_target.z, PickleballConstants.NON_VOLLEY_ZONE + 0.42)
			var travel_distance: float = Vector2(candidate_target.x - _player.global_position.x, 
				candidate_target.z - _player.global_position.z).length()
			var travel_direction: Vector3 = candidate_target - _player.global_position
			# Lunge allowance: the last ~0.45 m is covered by a lunge / arm reach,
			# not footwork (was 0.12 m). Over 5 bench matches the AI let balls hit
			# its body after falling short by only 0.12-0.51 m; the physical
			# contact check still decides whether the paddle really meets the ball.
			var run_bound: float = Movement.travel_distance(_player.current_velocity, travel_direction, contact_time, ai_difficulty)
			if travel_distance > run_bound + LUNGE_ALLOWANCE:
				continue
			# Fast ball at the kitchen line: only what comes at the body is blocked there.
			if fast_at_line and travel_distance > _EarlyTuning.FAST_LINE_REACH:
				continue
			var local: Vector3 = contact_point - candidate_target
			var lateral: float = local.dot(forehand_axis)
			var forward: float = local.dot(forward_axis)
			if lateral < def.zone_x_min - 0.06 or lateral > def.zone_x_max + 0.06:
				continue
			if rel_height < def.zone_y_min - 0.06 or rel_height > def.zone_y_max + 0.06:
				continue
			if absf(forward - def.zone_forward_offset) > 0.25:
				continue
			if contact_point.distance_to(candidate_target + shoulder_offset) > PaddleReach.MAX_HEAD_DISTANCE + 0.03:
				continue


			var travel_fraction: float = travel_distance / maxf(move_speed * contact_time, 0.1)
			var score: float = contact_time + travel_fraction * 0.15 + travel_distance * 0.10 - _get_ai_posture_preference(posture) * 0.03
			# A small numerical prediction change must not make the body alternate
			# between running forward and backward on successive observations.
			if not _movement_plan.is_empty():
				score += candidate_target.distance_to(_movement_plan.target) * 0.18
			# Stay on the side already chosen: each replan flipped forehand / backhand for the
			# same contact, moving the standing spot ~1 m across the ball, and the player
			# arrived 0.4-0.85 m off (bench hitH_d2: 3 of 7 misses, spot moved 1.1-1.7 m).
			if keep_side: score += absf(lateral - kept_lateral) * SIDE_SWITCH_WEIGHT
			if _player.current_velocity.length() > 1.0 and _player.current_velocity.dot(travel_direction) < -0.10:
				score += 0.25


			if posture == ai_desired_posture: score -= 0.025
			# Take a high ball in the air when the rally allows it (both bounces
			# done): an overhead contact scores better, which opens the smash.
			# Without this the earliest-time score always let it drop low.
			if total_bounces == 0 and ball.both_bounces_complete and rel_height >= OVERHEAD_PREFER_HEIGHT:
				score -= OVERHEAD_PREFERENCE
			if _EarlyTuning.EARLY_VOLLEY_ON and total_bounces == 0 and ball.both_bounces_complete and absf(contact_point.z) <= 3.4:
				var over: float = contact_point.y - _Flight.net_clear_y_at(contact_point.x) + _EarlyTuning.EARLY_VOLLEY_BELOW
				if over >= 0.0: score -= _EarlyTuning.EARLY_VOLLEY_BONUS * clampf(0.5 + over / 0.3, 0.5, 1.0)
			if line_volley and absf(contact_point.z) <= 3.4: score -= _EarlyTuning.LINE_VOLLEY_BONUS
			# Let a bounced ball come up when there is time. The earliest reachable
			# sample is right after the bounce, 0.2-0.3 m off the floor, below the
			# tip of a hanging blade: the ball met the tip, the planned lift was
			# dropped and it went into the net (bench: 37 of 42 net faults).
			if total_bounces == 1 and rel_height < RISE_CONTACT_HEIGHT:
				score += (RISE_CONTACT_HEIGHT - rel_height) * RISE_CONTACT_WEIGHT
			# The run bound is optimistic (no braking), so a contact that needs all of
			# it is usually missed: bench misses on soft balls were 0.6-1.4 m short of
			# the standing spot at contact time, on runs of 2-3 m planned for 0.77 s.
			# Prefer a later contact the player can actually stand under.
			var run_slack: float = run_bound - travel_distance
			if run_slack < RUN_SLACK:
				score += (RUN_SLACK - run_slack) * RUN_SLACK_WEIGHT
			# Exact same ordering score; an uncompetitive candidate cannot win.
			# The skipped checks are pure geometry/dependency-cache work.
			if not score < best_score: continue

			var relative_contact: Vector3 = contact_point - candidate_target + _player.global_position
			if not preload("res://scripts/incoming_contact_planner.gd").point_fits(_player, def, relative_contact):
				continue
			var supported_shoulder: Vector3 = preload("res://scripts/stroke_body_pose.gd").shoulder_world(_player, def)
			var contact_wrist: Vector3 = WristReach.wrist_from_head(relative_contact, preload("res://scripts/stroke_swing_path.gd").paddle_basis(_player, def), def)
			# Keep a little arm room for a real paddle-face contact, rather than
			# planning an edge-of-reach graze that cannot be legally seated.
			if contact_wrist.distance_to(supported_shoulder) > WristReach.link_budget(_player, def) - 0.035:
				continue



			if score < best_score:
				best_score = score
				best_target = candidate_target
				best_posture = posture
				best_contact = contact_point
				best_time = contact_time

	if best_score == INF:
		var exchange = _exchange_practice()
		var extended: Dictionary = preload("res://scripts/incoming_contact_planner.gd").select_extended(_player, forecast_ball, flight, ai_desired_posture, exchange != null and exchange.needs_bounce())
		if not extended.is_empty():
			return {"target": _player.global_position, "posture": extended.posture, "contact": extended.point, 
				"time": extended.time, "reachable": true, "def": extended.def}
		best_target = predicted_ball_pos - _player._get_posture_offset_for(PP_READY)
		if _incoming_fast:
			# No contact fits yet: step toward the nearest point of the ball's path
			# on this side, not its bounce spot (behind a kitchen-line player on a
			# smash), so the partner nearer the line takes it and can block.
			var nearest := INF
			for sample in samples:
				var p: Vector3 = sample["pos"]
				if bounce_origin + int(sample.get("bounces", 0)) >= 2 or not _on_own_half(p) or p.y < _Flight.FLOOR_REST_Y + 0.12: continue
				var gap: float = Vector2(p.x - _player.global_position.x, p.z - _player.global_position.z).length()
				if gap < nearest:
					nearest = gap
					best_target = p - _player._get_posture_offset_for(PP_READY)
		best_target.y = _player.ground_y
		best_target.x = clampf(best_target.x, _player.min_x, _player.max_x)
		best_target.z = clampf(best_target.z, _player.min_z, _player.max_z)
	return {
		"target": best_target, 
		"posture": best_posture, 
		"contact": best_contact, 
		"time": best_time, 
		"reachable": best_score != INF, 
	}


func _get_ai_posture_preference(posture: int) -> float:
	match posture:
		PP_FOREHAND: return AI_FOREHAND_PREFERENCE
		PP_FORWARD: return AI_FORWARD_PREFERENCE
		PP_BACKHAND: return AI_BACKHAND_PREFERENCE
		PP_MEDIUM_OVERHEAD: return AI_OVERHEAD_PREFERENCE
		PP_HIGH_OVERHEAD: return AI_OVERHEAD_PREFERENCE
		PP_LOW_FOREHAND: return AI_LOW_FOREHAND_PREFERENCE
		PP_LOW_FORWARD: return AI_LOW_FORWARD_PREFERENCE
		PP_LOW_BACKHAND: return AI_LOW_BACKHAND_PREFERENCE
		PP_WIDE_FOREHAND: return AI_WIDE_FOREHAND_PREFERENCE
		PP_WIDE_BACKHAND: return AI_WIDE_BACKHAND_PREFERENCE
		PP_VOLLEY_READY: return AI_VOLLEY_READY_PREFERENCE
		PP_MID_LOW_FOREHAND: return AI_MID_LOW_FOREHAND_PREFERENCE
		PP_MID_LOW_BACKHAND: return AI_MID_LOW_BACKHAND_PREFERENCE
		PP_MID_LOW_FORWARD: return AI_MID_LOW_FORWARD_PREFERENCE
		PP_MID_LOW_WIDE_FOREHAND: return AI_MID_LOW_WIDE_FOREHAND_PREFERENCE
		PP_MID_LOW_WIDE_BACKHAND: return AI_MID_LOW_WIDE_BACKHAND_PREFERENCE
		PP_LOW_WIDE_FOREHAND: return AI_LOW_WIDE_FOREHAND_PREFERENCE
		PP_LOW_WIDE_BACKHAND: return AI_LOW_WIDE_BACKHAND_PREFERENCE
		PP_READY:
			return 0.5
		PP_CHARGE_FOREHAND, PP_CHARGE_BACKHAND:
			return 0.0
	return 0.3





func _selected_reaction_seconds() -> float:
	var base: int = REACTION_LATENCY_FRAMES_MED
	if ai_difficulty == 0: base = REACTION_LATENCY_FRAMES_EASY
	elif ai_difficulty == 2: base = REACTION_LATENCY_FRAMES_HARD
	var seconds: float = base / 60.0
	if _incoming_fast: seconds = minf(seconds, FAST_READ_SECONDS[clampi(ai_difficulty, 0, 2)])
	return seconds + clampf(extra_reaction_delay, 0.0, 0.5)

func _get_latency_frames() -> int:
	# A committed stroke cannot forget the already observed incoming ball
	# when the user changes difficulty while paused. New flights use the new setting.
	var seconds: float = _execution_reaction_latency if _execution_commit_active and _execution_commit_flight == _observed_flight_id else _selected_reaction_seconds()
	return roundi(seconds * Engine.physics_ticks_per_second)

func _sample_ball_history(ball: RigidBody3D, delta: float = -1.0) -> void:
	var _pt := Time.get_ticks_usec()
	_perf_sample_ball_history(ball, delta)
	PerfMonitor.record("ai.sample_ball_history", Time.get_ticks_usec() - _pt)

func _perf_sample_ball_history(ball: RigidBody3D, delta: float = -1.0) -> void:
	if ball == null or not is_instance_valid(ball):
		return
	var flight_id: int = ball.flight_id if ball is Ball else 0
	if _exchange_practice() and _execution_commit_active: cancel_execution_commit()
	if flight_id != _observed_flight_id:
		cancel_execution_commit()
		_observed_flight_id = flight_id
		_planned_shot = {}
		motion_context = {}
		_planned_flight = -1
		_planned_contact_grip = null
		MotionContext.clear_feet(_player)
		incoming_pose_override = _HuntReady.ready_for(_player, ball) if ball.is_in_play and ball.last_hit_by != _player.player_num else null
		ai_reach_pose = null
		_charge_reach_pose = null
		_ball_history.clear()
		_incoming_fast = false
		_observation_time = 0.0
		_movement_plan.clear()
		_movement_plan_due = 0.0
		_perception_ready = false
		_predicted_flight = {}
		_predicted_flight_frame = -1
		_base_flight = {}
		ai_is_charging = false
		if not _player.hitting.is_in_follow_through and not _player.hitting.serving_visual_active:
			_player.hitting.charge_visual_active = false
		ai_charge_time = 0.0
		ai_selected_contact_reachable = false
		ai_selected_contact_time = -1.0
		_charge_contact_position = Vector3.ZERO
		_charge_target_position = Vector3.ZERO
	# Physics delta is scaled by focus. Counting rendered/physics frames instead
	# made a 0.30 s old sample advance 0.30 s even when only 0.02 s had passed.
	var step: float = 1.0 / float(Engine.physics_ticks_per_second) if delta < 0.0 else maxf(delta, 0.0)
	if not _ball_history.is_empty(): _observation_time += step
	_opponent_sample_available = true
	var opponent_position: Vector3 = _observed_opponent
	if _game_node != null:
		var coordination = _team_coordination()
		if coordination != null:
			var opponent_sample: Dictionary = coordination.opponent_centroid_for_frame(_player)
			if not bool(opponent_sample.get("valid", false)):
				# No fresh opponent row or new tactical choice is authorized here.
				# Existing same-flight Ball history still advances on its old clock.
				_opponent_sample_available = false
				_advance_recorded_ball_history()
				return
			opponent_position = opponent_sample.position
		else:
			# Singles has no doubles world snapshot; retain its existing path.
			var opponents: Array = _game_node.get_team_players(1 - _player.team_id)
			if not opponents.is_empty():
				opponent_position = Vector3.ZERO
				for opponent in opponents: opponent_position += opponent.global_position
				opponent_position /= float(opponents.size())
	if _ball_history.is_empty() and _observation_time == 0.0:
		_incoming_fast = ball.is_in_play and ball.last_hit_by != _player.player_num and ball.linear_velocity.length() >= FAST_READ_SPEED
	_ball_history.append({"pos": ball.global_position, "vel": ball.linear_velocity, "omega": ball.angular_velocity,
		"time": _observation_time, "opponent": opponent_position, "bounces": ball.bounces_since_last_hit})
	_advance_recorded_ball_history()

func _advance_recorded_ball_history() -> void:
	# Empty history cannot establish readiness. Flight/reset admission already
	# clears it in the sampler; this helper never revives a canceled observation.
	if _ball_history.is_empty(): return
	var latency: float = _get_latency_frames() / float(Engine.physics_ticks_per_second)
	while _ball_history.size() > 1 and _observation_time - float(_ball_history[1].time) >= latency - 0.000001:
		_ball_history.pop_front()
	var oldest: Dictionary = _ball_history.front()
	var age: float = _observation_time - float(oldest.time)
	_perception_ready = age >= latency - 0.000001
	if not _perception_ready: return
	_perceived_state = _Flight.advance(oldest.pos, oldest.vel, oldest.omega, age)
	_observed_opponent = oldest.opponent
	_predicted_flight_frame = -1
	_perceived_serial += 1

func _perceived_ball_pos(ball: RigidBody3D) -> Vector3:
	return _perceived_state.get("pos", ball.global_position if ball else Vector3.ZERO)

func _perceived_ball_vel(ball: RigidBody3D) -> Vector3:
	return _perceived_state.get("vel", ball.linear_velocity if ball else Vector3.ZERO)

func _perceived_ball_omega(ball: RigidBody3D) -> Vector3:
	return _perceived_state.get("omega", ball.angular_velocity if ball else Vector3.ZERO)

func _observed_contact_bounces() -> int:
	if not _perception_ready or _ball_history.is_empty(): return -1
	var ball = _player._get_ball_ref()
	if ball == null or ball.flight_id != _observed_flight_id: return -1
	var base: int = int(_ball_history.front().get("bounces", -1))
	var advanced: int = int(_perceived_state.get("bounces", -1))
	if base < 0 or advanced < 0: return -1
	return base + advanced

func _get_predicted_flight(ball: RigidBody3D) -> Dictionary:
	var _pt := Time.get_ticks_usec()
	var _pr = _perf_get_predicted_flight(ball)
	PerfMonitor.record("ai.get_predicted_flight", Time.get_ticks_usec() - _pt)
	return _pr

func _perf_get_predicted_flight(ball: RigidBody3D) -> Dictionary:
	if ball == null:
		return {}
	var frame: int = Engine.get_physics_frames()
	if _predicted_flight_frame != frame or _predicted_flight.is_empty():
		if PerfToggles.ai_plan_once:
			_refresh_base_flight(ball)
			var offset: float = _observation_time - _base_flight_time
			_predicted_flight = _base_flight if offset <= FLIGHT_TIME_EPSILON else _shifted_base_flight(ball, offset)
		else:
			_predicted_flight = _Flight.trace(_perceived_ball_pos(ball), _perceived_ball_vel(ball),
				_perceived_ball_omega(ball), 3.0, 2, true)
		_predicted_flight_frame = frame
	return _predicted_flight

# --- Plan once per ball (PerfToggles.ai_plan_once) ---------------------------------
# The read flight is traced once and kept while each new (delayed) read of the real ball
# still lies on it. A bounce, net touch or any drift past the tolerances below traces it
# again, which also marks the contact plan stale (_base_flight_serial).
const FLIGHT_TIME_EPSILON := 0.000001
const FLIGHT_KEEP_POS := 0.03     # m between the new read and the kept trace
const FLIGHT_KEEP_VEL := 0.15     # m/s
var _base_flight: Dictionary = {}
var _base_flight_time := 0.0       # _observation_time the kept trace starts at
var _base_flight_id := -1
var _base_flight_origin := -1      # observed bounces since the hit at the trace start
var _base_flight_serial := 0       # bumped on every new trace
var _base_cursor := 0              # last kept sample at or before now
var _base_checked_serial := -1
var _perceived_serial := 0

func _refresh_base_flight(ball: RigidBody3D) -> void:
	if _base_checked_serial == _perceived_serial and not _base_flight.is_empty() and _base_flight_id == _observed_flight_id: return
	_base_checked_serial = _perceived_serial
	if _base_flight_matches(): return
	_base_flight = _Flight.trace(_perceived_ball_pos(ball), _perceived_ball_vel(ball), _perceived_ball_omega(ball), 3.0, 2, true)
	_base_flight_time = _observation_time
	_base_flight_id = _observed_flight_id
	_base_flight_origin = _observed_contact_bounces()
	_base_flight_serial += 1
	_base_cursor = 0

## True when the current read of the ball still lies on the kept trace.
func _base_flight_matches() -> bool:
	if _base_flight.is_empty() or _base_flight_id != _observed_flight_id or _perceived_state.is_empty(): return false
	var offset: float = _observation_time - _base_flight_time
	if offset < -FLIGHT_TIME_EPSILON: return false
	var samples: Array = _base_flight.samples
	var n: int = samples.size()
	var i: int = mini(_base_cursor, n - 1)
	while i + 1 < n and float(samples[i + 1].time) <= offset + FLIGHT_TIME_EPSILON: i += 1
	_base_cursor = i
	if i + 1 >= n: return offset <= FLIGHT_TIME_EPSILON and n > 0
	var a: Dictionary = samples[i]
	var b: Dictionary = samples[i + 1]
	if int(a.bounces) != int(b.bounces) and float(a.time) < offset - FLIGHT_TIME_EPSILON: return false   # read inside a bounce step
	var span: float = float(b.time) - float(a.time)
	var f: float = clampf((offset - float(a.time)) / span, 0.0, 1.0) if span > FLIGHT_TIME_EPSILON else 0.0
	if _base_flight_origin + int(a.bounces) != _observed_contact_bounces(): return false
	var pos: Vector3 = Vector3(a.pos).lerp(b.pos, f)
	var vel: Vector3 = Vector3(a.vel).lerp(b.vel, f)
	return pos.distance_squared_to(_perceived_state.pos) <= FLIGHT_KEEP_POS * FLIGHT_KEEP_POS \
		and vel.distance_squared_to(_perceived_state.vel) <= FLIGHT_KEEP_VEL * FLIGHT_KEEP_VEL

## The kept trace as a trace started now: same keys, times and bounce counts from now.
func _shifted_base_flight(ball: RigidBody3D, offset: float) -> Dictionary:
	var src: Array = _base_flight.samples
	var shift_bounces: int = int(src[mini(_base_cursor, src.size() - 1)].bounces) if not src.is_empty() else 0
	var start_pos: Vector3 = _perceived_ball_pos(ball)
	var samples: Array[Dictionary] = [{"time": 0.0, "pos": start_pos, "vel": _perceived_ball_vel(ball), "omega": _perceived_ball_omega(ball), "bounces": 0}]
	var peak_y: float = start_pos.y
	for j in range(_base_cursor + 1, src.size()):
		var s: Dictionary = src[j]
		var t: float = float(s.time) - offset
		if t <= FLIGHT_TIME_EPSILON: continue
		var p: Vector3 = s.pos
		peak_y = maxf(peak_y, p.y)
		samples.append({"time": t, "pos": p, "vel": s.vel, "omega": s.omega, "bounces": int(s.bounces) - shift_bounces})
	var events: Array[Dictionary] = []
	var first_bounce: Vector3 = Vector3.ZERO
	var first_bounce_time: float = -1.0
	for event in _base_flight.bounce_events:
		var t: float = float(event.time) - offset
		if t <= FLIGHT_TIME_EPSILON: continue
		events.append({"time": t, "pos": event.pos})
		if first_bounce_time < 0.0:
			first_bounce = event.pos
			first_bounce_time = t
	var crossing: Dictionary = _base_flight.net_crossing
	var net_crossing: Dictionary = {}
	if not crossing.is_empty() and float(crossing.time) - offset > FLIGHT_TIME_EPSILON:
		net_crossing = {"time": float(crossing.time) - offset, "pos": crossing.pos}
	var post: Dictionary = _base_flight.post_hit
	var post_hit: Dictionary = {}
	if not post.is_empty() and float(post.get("time", -1.0)) - offset > FLIGHT_TIME_EPSILON:
		post_hit = post.duplicate()
		post_hit.time = float(post.time) - offset
	return {"samples": samples, "peak_y": peak_y, "first_bounce": first_bounce, "first_bounce_time": first_bounce_time,
		"bounce_events": events, "net_crossing": net_crossing,
		"net_hit": bool(_base_flight.net_hit) and (not net_crossing.is_empty() or not post_hit.is_empty()), "post_hit": post_hit}

const PLAN_KEEP_CONTACT := 0.12   # m the planned contact may move on a new read before a re-solve
var _lookup_pos := Vector3.ZERO
var _lookup_bounces := 0

## Ball on the kept trace `seconds` from now: sets _lookup_pos and _lookup_bounces (observed
## bounces since the hit). False when the trace does not reach that far.
func _base_lookup(seconds: float) -> bool:
	if _base_flight.is_empty() or seconds < 0.0: return false
	var at: float = _observation_time - _base_flight_time + seconds
	var samples: Array = _base_flight.samples
	var n: int = samples.size()
	var i: int = mini(_base_cursor, n - 1)
	while i + 1 < n and float(samples[i + 1].time) <= at: i += 1
	if i + 1 >= n: return false
	var a: Dictionary = samples[i]
	var b: Dictionary = samples[i + 1]
	var span: float = float(b.time) - float(a.time)
	var f: float = clampf((at - float(a.time)) / span, 0.0, 1.0) if span > FLIGHT_TIME_EPSILON else 0.0
	_lookup_pos = Vector3(a.pos).lerp(b.pos, f)
	_lookup_bounces = _base_flight_origin + int(a.bounces)
	return true

## Plan once per ball: should the kept contact plan be solved again? (Called only when the
## human re-read cadence would have re-solved it.)
func _plan_stale(ball: RigidBody3D, plan_left: float) -> bool:
	if int(_movement_plan.get("flight_id", -1)) != ball.flight_id: return true
	if _movement_plan.get("deferred", false) or not bool(_movement_plan.get("reachable", false)) or plan_left <= 0.0: return true
	if int(_movement_plan.get("trace_serial", -1)) != _base_flight_serial:
		# The read flight changed: keep the plan only if the ball still passes its contact
		# point at the same time, on the same bounce (it then follows the new read).
		if not _base_lookup(plan_left) or _lookup_bounces != int(_movement_plan.get("contact_bounces", -99)) \
				or _lookup_pos.distance_to(_movement_plan.contact) > PLAN_KEEP_CONTACT:
			return true
		_movement_plan["contact"] = _lookup_pos
		_movement_plan["trace_serial"] = _base_flight_serial
	# Own situation: can the player still reach the planned spot before the contact?
	var to_target: Vector3 = Vector3(_movement_plan.target) - _player.global_position
	to_target.y = 0.0
	var gap: float = to_target.length()
	if gap <= LUNGE_ALLOWANCE: return false
	return gap > Movement.travel_distance(_player.current_velocity, to_target, plan_left, ai_difficulty) + LUNGE_ALLOWANCE

func _predict_first_bounce_position(ball: RigidBody3D) -> Vector3:
	var _pt := Time.get_ticks_usec()
	var _pr = _perf_predict_first_bounce_position(ball)
	PerfMonitor.record("ai.predict_first_bounce_position", Time.get_ticks_usec() - _pt)
	return _pr

func _perf_predict_first_bounce_position(ball: RigidBody3D) -> Vector3:
	if PerfToggles.ai_plan_once and ball != null:
		# Read straight off the kept trace: no shifted copy just for the landing spot.
		_refresh_base_flight(ball)
		var offset: float = _observation_time - _base_flight_time
		for event in _base_flight.get("bounce_events", []):
			if float(event.time) - offset > FLIGHT_TIME_EPSILON: return event.pos
		var kept: Array = _base_flight.get("samples", [])
		return kept.back()["pos"] if not kept.is_empty() else ball.global_position
	var flight: Dictionary = _get_predicted_flight(ball)
	var bounce: Vector3 = flight.get("first_bounce", Vector3.ZERO)
	if bounce != Vector3.ZERO:
		return bounce
	var samples: Array = flight.get("samples", [])
	return samples.back()["pos"] if not samples.is_empty() else ball.global_position


func _commit_ai_target_position(new_target: Vector3) -> void:
	var _pt := Time.get_ticks_usec()
	_perf_commit_ai_target_position(new_target)
	PerfMonitor.record("ai.commit_ai_target_position", Time.get_ticks_usec() - _pt)

func _perf_commit_ai_target_position(new_target: Vector3) -> void:
	var recommit_distance: float = AI_TARGET_POST_BOUNCE_RECOMMIT_DISTANCE
	if ai_committed_target_position == Vector3.ZERO or ai_committed_target_position.distance_to(new_target) >= recommit_distance:
		ai_committed_target_position = new_target
	else:
		ai_committed_target_position = ai_committed_target_position.lerp(new_target, 0.1)


var coordination_forward_progress: float = 0.0
var _pose_alignment_tick: = -1
var _pose_alignment_flight: = -1

const ALIGN_LEAD_SECONDS := 0.6
const AI_WINDUP_FULL_MARGIN := 0.15   # preparation reaches the full Wind-up this long before alignment starts
## The contact plan stops re-solving this long before contact (unless it turns unreachable).
const PLAN_LOCK_SECONDS := 0.45
## Swing playback takes over from the tracking smoothing over this long (see _playback_weight).
const PLAYBACK_BLEND_SECONDS := 0.1
var _playback_weight := 0.0
var _hold_local := Vector3.ZERO   # contact head relative to the body on arrival, frozen per hold
var _hold_flight := -1
var _hold_windup := Vector3.ZERO  # Wind-up head offset at hold start, frozen per hold
var _hold_bounces := -1
var _playback_flight := -1
const AI_PRESENTATION_CHARGE := 0.5   # Wind-up scale before the shot plan (and its charge) exists
const WINDUP_OFFSET_MAX_SPEED := 2.5  # m/s the held Wind-up head may move when a replan changes its key
var _windup_offset_smoothed := Vector3.ZERO
var _windup_offset_flight: int = -1
var _windup_offset_bounces: int = -1
var _windup_offset_tick: int = -100
const DISPLAY_MAX_STEP := 0.1          # m per physics tick the displayed head may follow an anchor jump
const DISPLAY_MAX_CORRECTION := 0.6    # m; scaled by (1 - strike) so Contact is exact
var _display_correction := Vector3.ZERO
var _display_anchor_local := Vector3.ZERO
var _display_flight: int = -1
var _display_tick: int = -100
var _align_desired: PostureDefinition = null   # last intended (pre wrist-correction) aligned pose
var _align_desired_flight: int = -1
var _align_desired_tick: int = -100
const READY_LIMITER_SECONDS := 0.35
const READY_SETTLED_SECONDS := 0.85
var _wait_seconds := 0.0
var _wait_tick := -100
var _wait_hunt := false   # waiting pose target was Hunt Ready (hunt_ready.gd)
const RESTORE_LIGHT := true   # false: solve legs and arms on the restore too (as before)
const GRIP_REFIT_M := 0.06   # contact point (relative to the body) may move this far before the grip is fitted again
var _grip_fit_key: Array = []
var _grip_fit_point := Vector3.INF
var _grip_base: PostureDefinition = null   # last grip-fitted contact pose (align_paddle_to_contact)
var _grip_base_values: Array = []          # what it was built from: source id + content, grip values
func align_paddle_to_contact(delta: float) -> void :
	# Receipt describes this actual presentation call, never a prior flight.
	coordination_forward_progress = 0.0
	if not _player.is_ai or _player.paddle_node == null:
		incoming_pose_override = null
		return
	if _player.hitting.present_live_swing_physics(delta): return
	var ball: RigidBody3D = _player._get_ball_ref()
	if ball == null or not ball.is_in_play:
		incoming_pose_override = null
		return
	if _player.hitting.serving_visual_active: return
	var previous_support: PostureDefinition = incoming_pose_override if incoming_pose_override != null else _player.posture.capture_displayed_pose()
	var coordination = _team_coordination()
	var waits: bool = ball.get_last_hit_by() == _player.player_num or coordination != null and not coordination.may_begin_stroke(_player)
	var holds: bool = _player.hitting.is_in_follow_through or _player.hitting.serving_visual_active
	# Perf: a player who is not going for this ball applies one more pose right below (the
	# Ready blend, or the same held pose). Its restore then only places the body and paddle;
	# the leg and arm solve runs once, on that final pose, instead of twice per tick
	# (phone: a tick cost 21-22 ms against a 16.6 ms frame and the phone throttled from heat).
	var solves_below: bool = RESTORE_LIGHT and incoming_pose_override != null and (waits and not holds or not waits and not ai_selected_contact_reachable)
	# Legacy paddle-only tracking ran earlier in Player.physics. Restore the
	# actual owner before feet advance, so body fitting sees its seated grip.
	# ... and when the very same pose object is applied again below (a settled Ready, or the
	# held pose of a player with no reachable contact), the restore is skipped altogether.
	# The waiting target switches between Ready and Hunt Ready: restart the settle clock.
	var hunt_now: bool = waits and _HuntReady.hunting(_player, ball)
	if hunt_now != _wait_hunt:
		_wait_hunt = hunt_now
		_wait_tick = -100
	# Perf (PerfToggles.ready_restore_skip): the restore only matters to what reads the rig before
	# the Ready pose is applied below, and with a kept pose that is the hand-turn limiter alone
	# (first READY_LIMITER_SECONDS of waiting). After that the restore was written and replaced
	# in the same call, so it is skipped from there on, not only once the pose has settled.
	var restore_until: float = READY_LIMITER_SECONDS if PerfToggles.ready_restore_skip else READY_SETTLED_SECONDS
	var same_pose_below: bool = solves_below and (not waits or _wait_tick == Engine.get_physics_frames() - 1 and _wait_seconds + delta >= restore_until)
	if not same_pose_below:
		var _al_restore := Time.get_ticks_usec()
		_player.posture.transition_pose_blend = previous_support
		_player.posture.force_posture_update(previous_support, not solves_below)
		PerfMonitor.record("al.restore", Time.get_ticks_usec() - _al_restore)
	if waits:
		if holds: return
		var ready: PostureDefinition = _HuntReady.ready_for(_player, ball)
		var previous: PostureDefinition = incoming_pose_override if incoming_pose_override != null else _player.posture.capture_displayed_pose()
		var _al_ready := Time.get_ticks_usec()
		# A waiting player eases to Ready (half-life 0.07 s). The hand-turn limiter can only bite
		# in the first moments (after READY_LIMITER_SECONDS under 3% of the turn is left), and
		# after READY_SETTLED_SECONDS the pose is Ready to a tenth of a millimetre: stop
		# re-blending and re-limiting a pose that no longer changes (was 9% of a physics tick).
		var tick: int = Engine.get_physics_frames()
		_wait_seconds = _wait_seconds + delta if _wait_tick == tick - 1 else 0.0
		_wait_tick = tick
		if _wait_seconds >= READY_SETTLED_SECONDS and incoming_pose_override != null:
			ready = previous
		else:
			ready = preload("res://scripts/incoming_ready_motion.gd").blend_pose(previous, ready, delta, .07)
			if _wait_seconds < READY_LIMITER_SECONDS:
				ready = preload("res://scripts/live_joint_preparation_path.gd").sample(_player, ready, previous, delta)
		incoming_pose_override = ready
		_player.posture.transition_pose_blend = ready
		_player.posture.force_posture_update(ready)
		PerfMonitor.record("al.ready", Time.get_ticks_usec() - _al_ready)
		return


	if not ai_selected_contact_reachable:
		if incoming_pose_override != null:
			_player.posture.transition_pose_blend = incoming_pose_override
			_player.posture.force_posture_update(incoming_pose_override)
		return
	var contact: Vector3 = ai_predicted_contact_position
	var base: PostureDefinition = ai_reach_pose if ai_reach_pose else PostureLibrary.instance().get_def(ai_desired_posture)
	if ai_selected_contact_time <= 0.35:
		# Retain the existing plan-selection clock and random sequence, but
		# capture its context before fitting the Contact endpoint this frame.
		var _al_motion_plan := Time.get_ticks_usec()
		var had_plan: bool = _planned_flight == ball.flight_id and not _planned_shot.is_empty()
		_prepare_motion_plan(ball, base, contact)
		PerfMonitor.record("al.motion_plan", Time.get_ticks_usec() - _al_motion_plan)
		# Not on the tick the plan was made, and not on the last two ticks before contact.
		if had_plan and ai_selected_contact_time > SHOT_PRESOLVE_MIN_SECONDS: _presolve_shot(ball, contact)
	# Simple hands (PerfToggles.simple_hands): the contact pose keeps its posed grip, so there is no
	# grip to fit and no fitted copy of the pose to make.
	if not PerfToggles.simple_hands and ai_selected_contact_time <= 0.65 and preload("res://scripts/incoming_contact_planner.gd").point_fits(_player, base, contact):
		var compact_reception: bool = base.height_tier == 0 or str(motion_context.get("profile", "")) == "JAMMED"
		# Perf (PerfToggles.grip_fit_once): the grip for this contact is fitted once per plan, not
		# every tick of the last 0.65 s (the fit builds the contact pose and searches grip turns:
		# 0.5 ms a tick on the Mac, up to 5 ms in one). It is fitted again when the ball, the
		# contact pose, the shot plan or the contact point relative to the body changes.
		var fit_point: Vector3 = contact - _player.global_position
		var fit_key: Array = [ball.flight_id, ball.bounces_since_last_hit, base.get_instance_id(), compact_reception, motion_context.is_empty(), str(motion_context.get("profile", ""))]
		var refit: bool = not PerfToggles.grip_fit_once or _planned_contact_grip == null or fit_key != _grip_fit_key or fit_point.distance_to(_grip_fit_point) > GRIP_REFIT_M
		if refit:
			var _al_intended_pose := Time.get_ticks_usec()
			var intended: PostureDefinition = preload("res://scripts/incoming_contact_planner.gd").pose_at(_player, base, contact)
			PerfMonitor.record("al.intended_pose", Time.get_ticks_usec() - _al_intended_pose)
			if not motion_context.is_empty():
				intended = DriveMotion.sample_drive(intended, .5, float(motion_context.charge), bool(motion_context.is_volley), int(motion_context.spin_mode), bool(motion_context.near_kitchen), str(motion_context.shot_intent), motion_context)
			var preferred: PostureDefinition = _planned_contact_grip
			if compact_reception and preferred == null:
				preferred = incoming_pose_override if incoming_pose_override != null else _player.posture.capture_displayed_pose()
			var _al_grip_fit := Time.get_ticks_usec()
			_planned_contact_grip = PlannedGrip.fit_planned_contact_grip(_player, intended, preferred, compact_reception)
			PerfMonitor.record("al.grip_fit", Time.get_ticks_usec() - _al_grip_fit)
			_grip_fit_key = fit_key; _grip_fit_point = fit_point
		# Perf: the grip-fitted contact pose is the same from tick to tick while its source pose
		# and the fitted grip are unchanged. Keeping that one object (instead of a new copy a tick)
		# lets the swing-key cache (DriveMotion._drive_entry) serve the whole stroke.
		var plane: bool = compact_reception and absf(float(_planned_contact_grip.get_meta("planned_live_grip_plane_deg", 0.0))) > .00001
		var grip_values: Array = [base.get_instance_id(), base.content_signature(), _planned_contact_grip.main_grip_rotation_deg, plane]
		if plane:
			for field in preload("res://scripts/paddle_rotation.gd").BASE + preload("res://scripts/paddle_rotation.gd").SIGNED:
				grip_values.append(_planned_contact_grip.get(field))
		if PerfToggles.pose_math_cache and _grip_base != null and grip_values == _grip_base_values:
			base = _grip_base
		else:
			base = base.duplicate(false)
			base.main_grip_rotation_deg = _planned_contact_grip.main_grip_rotation_deg
			if plane:
				for field in preload("res://scripts/paddle_rotation.gd").BASE + preload("res://scripts/paddle_rotation.gd").SIGNED:
					base.set(field, _planned_contact_grip.get(field))
			_grip_base = base; _grip_base_values = grip_values
	if ai_selected_contact_time <= 0.35:
		if not motion_context.is_empty():
			# Team-coordination receipt only (team_coordination_bridge reads it); keep its clock.
			# The displayed stroke sweep is _strike_progress below.
			coordination_forward_progress = 0.5 * (1.0 - clampf(ai_selected_contact_time / 0.18, 0.0, 1.0))


	var tick: int = Engine.get_physics_frames()
	var pose_delta: float = delta if tick != _pose_alignment_tick or ball.flight_id != _pose_alignment_flight else 0.0
	_pose_alignment_tick = tick
	_pose_alignment_flight = ball.flight_id
	# Low and mid-low receptions turn the blade from up (ready) to down, a joined
	# grip change of ReadyMotion.GRIP_TRANSITION_TIME (0.32 s). Starting it at
	# 0.35 s left the paddle mid-turn, edge-on to the ball, at contact (bench: 53
	# planned shots dropped, 51 of 57 net faults). Start those earlier.
	# The same holds for every pose: at 0.35 s the Forward pose was still lying
	# flat mid-turn on deep balls (29 of 30 baseline drops), so all poses lead.
	var align_from: float = ALIGN_LEAD_SECONDS
	if ai_selected_contact_time > align_from and ball.global_position.distance_to(contact) > 0.75:


		var ready: PostureDefinition = _HuntReady.ready_for(_player, ball)
		# Prepare into the stroke's full (power-scaled) Wind-up key, reached by
		# ALIGN_LEAD_SECONDS + AI_WINDUP_FULL_MARGIN; the rate-limited blend below
		# leaves a partial wind-up when the reaction is too short (contact never waits).
		var windup: PostureDefinition = _stroke_presentation_pose(base, 0.0, ball) if ai_selected_contact_time < preload("res://scripts/incoming_ready_motion.gd").PREP_START_TIME else null
		var prepare: PostureDefinition = preload("res://scripts/incoming_ready_motion.gd").prepare(base, ready, ai_selected_contact_time, ball.bounces_since_last_hit == 0, absf(_player.global_position.z) <= PickleballConstants.NON_VOLLEY_ZONE + 0.65, windup, ALIGN_LEAD_SECONDS + AI_WINDUP_FULL_MARGIN)
		var previous_preparation: PostureDefinition = incoming_pose_override if incoming_pose_override else ready
		incoming_pose_override = preload("res://scripts/incoming_ready_motion.gd").blend_pose(incoming_pose_override if incoming_pose_override else ready, prepare, pose_delta)
		var _al_prep := Time.get_ticks_usec()
		incoming_pose_override = preload("res://scripts/live_joint_preparation_path.gd").sample(_player, incoming_pose_override, previous_preparation, pose_delta)
		_player.posture.transition_pose_blend = incoming_pose_override
		_player.posture.force_posture_update(incoming_pose_override)
		PerfMonitor.record("al.prep", Time.get_ticks_usec() - _al_prep)
		_player.hitting.charge_visual_active = false
		_exchange_align_flight = -1
		return

	# Stroke presentation: hold the Wind-up, then sweep Wind-up -> Contact over the
	# stroke's strike time, landing on Contact one update before the planned contact.
	# The contact-point tracking (_exchange_align_head) is unchanged; the Wind-up
	# head offset rides on top like the half-volley approach arc and is zero at Contact.
	var _al_stroke := Time.get_ticks_usec()
	var contact_pose: PostureDefinition = _stroke_presentation_pose(base, 0.5, ball, true)
	var strike: float = _strike_progress(base, ai_selected_contact_time, delta)
	# Swing playback (like the human swing, human_swing_playback.gd): once charging with the
	# contact plan locked, the strike plays straight onto the fixed contact target instead of a
	# lagging chase, so the paddle meets the ball (bench, 3 seeds: contacts over 15 cm off the ball
	# 30 -> few). Eased in over PLAYBACK_BLEND_SECONDS so nothing pops when it takes over.
	var playback_on: bool = ai_is_charging and ai_selected_contact_time < PLAN_LOCK_SECONDS
	_playback_weight = move_toward(_playback_weight if _playback_flight == ball.flight_id else 0.0, 1.0 if playback_on else 0.0, maxf(delta, 0.0) / PLAYBACK_BLEND_SECONDS)
	_playback_flight = ball.flight_id
	var windup_offset := Vector3.ZERO
	var windup_raw := Vector3.ZERO
	if strike < 1.0:
		var swing_pose: PostureDefinition = _stroke_presentation_pose(base, 0.5 * strike, ball, true)
		var swing_path = preload("res://scripts/stroke_swing_path.gd")
		var contact_head: Vector3 = swing_path.world_transform(_player, contact_pose) * PaddleDimensions.HEAD_OFFSET
		windup_offset = swing_path.world_transform(_player, swing_pose) * PaddleDimensions.HEAD_OFFSET - contact_head
		# Replans switch the contact posture (and plan/no-plan charge) while the ball is
		# in flight, and each posture has its own Wind-up: the raw offset jumped 0.4 m
		# back and forth (bench: paddle flicker every 4-5 ticks). Rate-limit the full
		# Wind-up offset and fade the correction out with the strike, so Contact is exact.
		var full_offset: Vector3 = windup_offset if strike <= 0.0 else swing_path.world_transform(_player, _stroke_presentation_pose(base, 0.0, ball, true)) * PaddleDimensions.HEAD_OFFSET - contact_head
		if _windup_offset_flight != ball.flight_id or _windup_offset_bounces != ball.bounces_since_last_hit or Engine.get_physics_frames() - _windup_offset_tick > 3:
			_windup_offset_smoothed = full_offset
		else:
			_windup_offset_smoothed += (full_offset - _windup_offset_smoothed).limit_length(WINDUP_OFFSET_MAX_SPEED * maxf(delta, 0.0))
		_windup_offset_flight = ball.flight_id; _windup_offset_bounces = ball.bounces_since_last_hit; _windup_offset_tick = Engine.get_physics_frames()
		windup_raw = windup_offset
		windup_offset += (_windup_offset_smoothed - full_offset) * (1.0 - strike)
		base = swing_pose
	else:
		base = contact_pose
		_windup_offset_flight = -1
	PerfMonitor.record("al.stroke", Time.get_ticks_usec() - _al_stroke)
	# Last tick: aim at where the ball will be at contact (its current position moved on by the
	# remaining time), not where it is now. Aiming at the current position pulled the paddle back
	# toward the incoming ball on the tick before the hit (bench: snap-back on 58% of AI hits).
	var meet: Vector3 = ball.global_position + ball.linear_velocity * clampf(ai_selected_contact_time, 0.0, maxf(delta, 0.0))
	if ai_selected_contact_time <= maxf(delta, 0.0) and meet.distance_to(contact) < 0.55 and preload("res://scripts/incoming_contact_planner.gd").point_fits(_player, base, meet):
		contact = meet
	var shoulder: Vector3 = PaddleReach.shoulder_world(_player)
	var contact_on_arrival := false
	if shoulder.distance_to(contact) > PaddleReach.MAX_HEAD_DISTANCE + 0.05:
		# Still running to the ball: set the paddle where the contact will be
		# relative to the body on arrival. Before, the arm only started once the
		# ball was within arm's reach, a few ticks before contact, and the paddle
		# arrived late (bench: the AI ran to soft middle balls and let them pass
		# 0.7 m from the paddle).
		var arrival: Vector3 = ai_target_position - _player.global_position
		arrival.y = 0.0
		contact -= arrival
		contact_on_arrival = true
		if shoulder.distance_to(contact) > PaddleReach.MAX_HEAD_DISTANCE + 0.05:
			return
	var head: Vector3 = PaddleReach.head_world(_player)
	if _exchange_align_flight != ball.flight_id:
		_exchange_align_flight = ball.flight_id
		_exchange_align_head = head - windup_offset
	head = _exchange_align_head
	var target_head: Vector3 = PaddleReach.clamp_head_with_floor(contact - _hitting_face_offset(contact_pose), shoulder,
		_player.COURT_FLOOR_Y + 0.06)
	var rate: float = 42.0 if ball.global_position.distance_to(contact) < 0.55 else 22.0
	var blend: float = 1.0 - exp( - maxf(delta, 0.0) * rate)
	var aligned: Vector3 = head.lerp(target_head, blend)
	# A low reception passes the handle around the planted front thigh.
	# The small approach arc is zero before the physical Contact deadline.
	var approach_offset := Vector3.ZERO
	if str(motion_context.get("profile", "")) == "HALF_VOLLEY" and ai_selected_contact_time > .033333333333333 and ai_selected_contact_time < .20:
		var approach_phase: float = (.20 - ai_selected_contact_time) / (.20 - .033333333333333)
		approach_offset = _player._get_forward_axis() * (.04 * sin(PI * approach_phase))
		aligned += approach_offset
	aligned += windup_offset
	# A replan can move the contact target ~0.9 m in one tick (posture/contact sample
	# flips while the ball is in flight); the anchor then jumped half of that, and the
	# Wind-up hold plus the strike made it read as a back-and-forth flicker. Absorb
	# body-relative anchor motion past DISPLAY_MAX_STEP per tick into a presentation
	# correction that eases out, capped to zero by Contact (contact targets unchanged).
	var anchor_local: Vector3 = aligned - approach_offset - windup_offset - _player.global_position
	if _display_flight != ball.flight_id or Engine.get_physics_frames() - _display_tick > 3:
		# First aligned tick (often a late reaction): start from where the paddle was.
		_display_correction = Vector3.ZERO
		_display_anchor_local = head - _player.global_position
	_display_correction -= anchor_local - _display_anchor_local
	_display_flight = ball.flight_id; _display_tick = Engine.get_physics_frames(); _display_anchor_local = anchor_local
	_display_correction = _display_correction.move_toward(Vector3.ZERO, DISPLAY_MAX_STEP * maxf(delta, 0.0) * float(Engine.physics_ticks_per_second))
	_display_correction = _display_correction.limit_length(DISPLAY_MAX_CORRECTION * (1.0 - strike))
	aligned += _display_correction
	if _playback_weight > 0.0:
		# Swing playback (the human swing's model): the Wind-up holds in the body's frame and
		# the strike alone travels to the world contact. At hold start the contact spot relative
		# to the body on arrival is captured once and frozen; the held Wind-up rides on it, so
		# the AI stepping in no longer drags the paddle back and forth (bench, 3 seeds: 78% of
		# wobble reversals were in the hold while the body moved). The strike blends from there
		# onto the live contact point: exact at Contact (strike 1, Wind-up offset 0).
		if _hold_flight != ball.flight_id or _hold_bounces != ball.bounces_since_last_hit:
			var arrival_step: Vector3 = Vector3.ZERO if contact_on_arrival else ai_target_position - _player.global_position
			arrival_step.y = 0.0
			# Relative to the player root. (Anchoring to the body pivot was tried: it is read
			# before this tick's body animation, so the paddle trailed the gait sway; bench wobble
			# 31% vs 25%.)
			_hold_local = target_head - arrival_step - _player.global_position
			_hold_windup = windup_offset
			_hold_flight = ball.flight_id; _hold_bounces = ball.bounces_since_last_hit
		# The held Wind-up offset is frozen too: the fitted contact pose under it is re-fitted
		# every tick and its raw offset jittered. The strike hands over to the live swing,
		# whose offset reaches zero at Contact.
		var swing_offset: Vector3 = _hold_windup.lerp(windup_offset, strike)
		var hold_point: Vector3 = _player.global_position + _hold_local + swing_offset
		var strike_point: Vector3 = target_head + swing_offset
		var playback_point: Vector3 = hold_point.lerp(strike_point, strike) + approach_offset
		aligned = aligned.lerp(playback_point, _playback_weight)



	# Blend from last tick's intended pose, not the wrist-corrected one shown: feeding
	# the correction back flipped the blade ~15 deg every tick (corrected past the
	# wrist limit, then inside it, then past again), so the AI paddle fluttered and
	# every flip re-ran the costly arm solve.
	var blend_from: PostureDefinition = incoming_pose_override
	if _align_desired != null and _align_desired_flight == ball.flight_id and Engine.get_physics_frames() - _align_desired_tick <= 3:
		blend_from = _align_desired
	base = preload("res://scripts/incoming_ready_motion.gd").blend_pose(blend_from, base, pose_delta, 0.035)


	var wrist_offset: Vector3 = WristReach.head_to_wrist_offset(preload("res://scripts/stroke_swing_path.gd").paddle_basis(_player, base), base)
	var supported_shoulder: Vector3 = preload("res://scripts/stroke_body_pose.gd").shoulder_world(_player, base)
	var wrist_delta: Vector3 = aligned + wrist_offset - supported_shoulder
	var preparation_budget: float = maxf(0.0, WristReach.link_budget(_player, base) - 0.002)
	if wrist_delta.length() > preparation_budget:
		aligned = supported_shoulder + wrist_delta.normalized() * preparation_budget - wrist_offset
	_exchange_align_head = aligned
	var _al_final_pose := Time.get_ticks_usec()
	var _al_pa := Time.get_ticks_usec()
	var pose: PostureDefinition = preload("res://scripts/incoming_contact_planner.gd").pose_at(_player, base, aligned)
	PerfMonitor.record("al.pose_at", Time.get_ticks_usec() - _al_pa)
	_align_desired = pose; _align_desired_flight = ball.flight_id; _align_desired_tick = Engine.get_physics_frames()
	var _al_js := Time.get_ticks_usec()
	pose = preload("res://scripts/live_joint_preparation_path.gd").sample(_player, pose, incoming_pose_override, pose_delta)
	PerfMonitor.record("al.joint_path", Time.get_ticks_usec() - _al_js)
	PerfMonitor.record("al.final_pose", Time.get_ticks_usec() - _al_final_pose)
	aligned = preload("res://scripts/stroke_swing_path.gd").world_transform(_player, pose) * PaddleDimensions.HEAD_OFFSET
	_exchange_align_head = aligned - approach_offset - windup_offset - _display_correction
	pose.set_meta("live_approach_offset", approach_offset)
	incoming_pose_override = pose
	_player.hitting.charge_visual_active = false
	_player.posture.transition_pose_blend = pose
	var _al_final_update := Time.get_ticks_usec()
	_player.posture.force_posture_update(pose)
	PerfMonitor.record("al.final_update", Time.get_ticks_usec() - _al_final_update)
	_player.paddle_node.global_position = aligned - _player.paddle_node.global_transform.basis.y * PaddleDimensions.HEAD_CENTER_Y
# Head centre sits behind the ball along the hitting face (ball radius + half
# the head thickness), like the dive / grounded reach. Aimed at the ball centre,
# a rising soft ball met an open face on its underside and the shot was dropped
# (bench: 31 of 694 hits, nearly all ended the point in the net).
## Wind-up (0) -> Contact (1) of the displayed stroke at this time to contact: the
## strike part's authored duration and speed ramp (Pose Studio), ending `lead`
## (one alignment update) before the planned contact so the contact interval
## itself is presented at Contact, as before.
func _strike_progress(def: PostureDefinition, time_to_contact: float, delta: float) -> float:
	var lead: float = maxf(delta, 1.0 / float(Engine.physics_ticks_per_second))
	var x: float = clampf(1.0 - (time_to_contact - lead) / preload("res://scripts/stroke_playback_clock.gd").strike_duration(def), 0.0, 1.0)
	return preload("res://scripts/stroke_speed_ramp.gd").normalized(def, preload("res://scripts/stroke_speed_ramp.gd").STRIKE, x)

## The stroke pose at swing progress (0 Wind-up, 0.5 Contact) through DriveMotion, so the
## committed plan's power, volley/kitchen/compact and tactical rules apply. Before the
## plan exists the AI shows a medium charge.
## `shared`: the caller only reads the pose (DriveMotion.sample_drive_shared).
func _stroke_presentation_pose(contact_def: PostureDefinition, progress: float, ball, shared: bool = false) -> PostureDefinition:
	if shared:
		if not motion_context.is_empty():
			return DriveMotion.sample_drive_shared(contact_def, progress, float(motion_context.charge), bool(motion_context.is_volley), int(motion_context.spin_mode), bool(motion_context.near_kitchen), str(motion_context.shot_intent), motion_context)
		return DriveMotion.sample_drive_shared(contact_def, progress, AI_PRESENTATION_CHARGE, ball.bounces_since_last_hit == 0, 0, absf(_player.global_position.z) <= PickleballConstants.NON_VOLLEY_ZONE + 0.65)
	if not motion_context.is_empty():
		return DriveMotion.sample_drive(contact_def, progress, float(motion_context.charge), bool(motion_context.is_volley), int(motion_context.spin_mode), bool(motion_context.near_kitchen), str(motion_context.shot_intent), motion_context)
	return DriveMotion.sample_drive(contact_def, progress, AI_PRESENTATION_CHARGE, ball.bounces_since_last_hit == 0, 0, absf(_player.global_position.z) <= PickleballConstants.NON_VOLLEY_ZONE + 0.65)

func _hitting_face_offset(pose: PostureDefinition) -> Vector3:
	var normal: Vector3 = preload("res://scripts/stroke_swing_path.gd").paddle_basis(_player, pose).z.normalized()
	var toward_net: Vector3 = Vector3(0.0, 0.3, -signf(_player.global_position.z) if absf(_player.global_position.z) > 0.01 else 1.0)
	if normal.dot(toward_net) < 0.0: normal = -normal
	return normal * (_Ball.BALL_RADIUS + PaddleDimensions.HEAD_HALF_THICKNESS)

func _ball_at_reachable_indicator(ball: RigidBody3D) -> bool:
	if not ai_selected_contact_reachable or not _on_own_half(ball.global_position):
		return false
	if ball.global_position.y < _Flight.FLOOR_REST_Y + 0.015:
		return false
	if ball.global_position.distance_to(ai_predicted_contact_position) > AI_HIT_CONTACT_WINDOW:
		return false
	return PaddleReach.shoulder_world(_player).distance_to(ball.global_position) <= PaddleReach.MAX_HEAD_DISTANCE + 0.03

func _on_hitbox_body_entered(_body: Node3D, _paddle: StaticBody3D) -> void :



	pass

func _refresh_raw_contact_support(ball: RigidBody3D) -> void :



	if not _player.is_ai or not _perception_ready or not ai_is_charging or ai_hit_cooldown > 0.0: return
	if not ball.is_in_play or ball.last_hit_by == _player.player_num or ball.flight_id != _observed_flight_id: return
	if not _on_own_half(ball.global_position) or ball.bounces_since_last_hit >= 2: return
	if not ball.both_bounces_complete and not ball.ball_bounced_since_last_hit: return
	var tick: int = Engine.get_physics_frames()
	if _last_support_attempt_tick == tick: return
	var raw_paddle: Transform3D = _player.paddle_node.global_transform
	var raw_ball: Vector3 = ball.global_position
	var geometry = preload("res://scripts/paddle_clearance.gd")
	var raw_gap: float = geometry.distance_to_head_shape(raw_paddle.affine_inverse() * raw_ball) - _Ball.BALL_RADIUS
	if raw_gap > geometry.contact_surface_tolerance(): return
	var pose: PostureDefinition = _active_contact_pose()
	var raw_shoulder: Vector3 = WristReach.live_shoulder(_player, pose)
	var raw_wrist_distance: float = WristReach.wrist_world(raw_paddle, pose).distance_to(raw_shoulder)
	var raw_velocity: Vector3 = ball.linear_velocity
	_last_support_attempt_tick = tick
	var refreshed: bool = _player.refresh_contact_support(pose)
	last_ai_support_refresh_evidence = {"physics_tick": tick, "flight": ball.flight_id, 
		"raw_paddle": raw_paddle, "raw_ball": raw_ball, "raw_velocity": raw_velocity, "raw_head_gap": raw_gap, 
		"raw_shoulder": raw_shoulder, "raw_wrist_distance": raw_wrist_distance, 
		"refreshed": refreshed, "after_paddle": _player.paddle_node.global_transform, 
		"after_ball": ball.global_position, "after_velocity": ball.linear_velocity, "after_shoulder": WristReach.live_shoulder(_player, pose), 
		"after_wrist_distance": WristReach.wrist_world(_player.paddle_node.global_transform, pose).distance_to(WristReach.live_shoulder(_player, pose))}

var _contact_sweep: Dictionary = {}
var last_swept_contact_evidence: Dictionary = {}

func _try_ai_hit_ball() -> void:
	_try_ai_hit_ball_owned()
	_publish_two_phase_intent()
	var ball = _player._get_ball_ref()
	_contact_sweep = {}
	if ball == null or not ball.is_in_play or ball.last_hit_by == _player.player_num: return
	if incoming_pose_override == null or _player.paddle_node == null: return
	_contact_sweep = {"ball": ball.global_position, "paddle": _player.paddle_node.global_transform,
		"pose": incoming_pose_override if PerfToggles.contact_sweep_share else incoming_pose_override.duplicate(false), "flight": ball.flight_id,
		"bounces": ball.bounces_since_last_hit, "tick": Engine.get_physics_frames()}

func _contact_sweep_valid(ball) -> bool:
	return not _contact_sweep.is_empty() and int(_contact_sweep.tick) == Engine.get_physics_frames() - 1 \
		and int(_contact_sweep.flight) == ball.flight_id and int(_contact_sweep.bounces) == ball.bounces_since_last_hit \
		and incoming_pose_override != null

func _try_swept_ai_contact(ball, delta: float, charge: float) -> bool:
	if _game_node.contact_authority != null and _game_node.contact_authority.uses_two_phase_contact(_player): return false
	if delta <= 0.0 or not _contact_sweep_valid(ball): return false
	var finite = preload("res://scripts/finite_paddle_contact.gd")
	var path = preload("res://scripts/stroke_swing_path.gd")
	var endpoint: PostureDefinition = incoming_pose_override
	var current_ball: Vector3 = ball.global_position
	var current_paddle: Transform3D = _player.paddle_node.global_transform
	# Preview tolerance must not pull a full-extension contact outward. Use
	# the earliest physical sphere/head contact inside this same interval.
	var fraction: float = finite.physical_sweep_fraction(_contact_sweep.ball, current_ball, _contact_sweep.paddle, current_paddle, ball.BALL_RADIUS)
	if fraction < 0.0:
		last_swept_contact_evidence = {"no_sweep": true, "ball_from": _contact_sweep.ball, "ball_to": current_ball}
		return false
	var swept: Transform3D = finite.interpolate_head_transform(_contact_sweep.paddle, current_paddle, fraction)
	var pose: PostureDefinition = path.blend_pose(endpoint, _contact_sweep.pose, 1.0 - fraction)
	pose = preload("res://scripts/paddle_pose_encoding.gd").encode(_player, pose, swept)
	incoming_pose_override = pose
	_player.posture.transition_pose_blend = pose
	_player.posture.force_posture_update(pose)
	ball.global_position = Vector3(_contact_sweep.ball).lerp(current_ball, fraction)
	last_swept_contact_evidence = {"swept": true, "fraction": fraction, "full_delta": delta, "ball_from": _contact_sweep.ball,
		"ball_to": current_ball, "paddle_from": _contact_sweep.paddle, "paddle_to": current_paddle, "swept_paddle": swept}
	var actual: Transform3D = _player.paddle_node.global_transform
	var reproduced: bool = actual.origin.distance_to(swept.origin) <= .0001 and actual.basis.x.distance_to(swept.basis.x) <= .0001 and actual.basis.y.distance_to(swept.basis.y) <= .0001 and actual.basis.z.distance_to(swept.basis.z) <= .0001
	var incoming_flight: int = ball.flight_id
	var callback_epoch: int = ball.contact_callback_epoch()
	if reproduced: _apply_ai_hit(ball, charge, last_swept_contact_evidence)
	else: last_swept_contact_evidence["reject"] = "reproduction"
	if callback_epoch != ball.contact_callback_epoch(): return false
	var accepted: bool = ball.flight_id != incoming_flight and ball.last_hit_by == _player.player_num
	incoming_pose_override = endpoint
	_player.posture.transition_pose_blend = endpoint
	_player.posture.force_posture_update(endpoint)
	if not accepted:
		ball.global_position = current_ball
		return false
	if not _player.hitting._live_swing_presentation.is_empty():
		_player.hitting._live_swing_presentation.presented = endpoint
	var authority = _game_node.contact_authority
	if authority != null:
		authority.capture_remainder_endpoint()
		last_swept_contact_evidence["remainder"] = authority.continue_paddle_remainder(_player, delta, fraction)
	return true

# Bench diagnostic: for each incoming flight this AI planned to play, the closest
# its paddle head came to the ball. Written as an "ai_miss" note when the flight
# ends without this AI hitting it (tools/shot_report.py reads it).
## The miss tracker is a bench diagnostic: it runs under --autoplay only, not in real matches.
static var MISS_TRACKING: bool = RuntimePolicy.autoplay and not OS.get_cmdline_user_args().has("--no-miss-tracking")
var _miss_flight: int = -1
var _miss_distance: float = INF
var _miss_state: Dictionary = {}
var _miss_first: Dictionary = {}
var _miss_peak_speed: float = 0.0
var _miss_flight_tick: int = 0

func _track_miss(ball) -> void:
	if ball == null or not MISS_TRACKING: return
	if ball.flight_id != _miss_flight or not ball.is_in_play:
		if _miss_flight >= 0 and not _miss_state.is_empty() and is_finite(_miss_distance):
			_miss_state["closest"] = snappedf(_miss_distance, 0.01)
			_miss_state["flight"] = _miss_flight
			PerfMonitor.note("ai_miss", _miss_state)
		_miss_flight = ball.flight_id if ball.is_in_play and ball.get_last_hit_by() != _player.player_num else -1
		_miss_distance = INF
		_miss_state = {}
		_miss_first = {}
		_miss_peak_speed = 0.0
		_miss_flight_tick = Engine.get_physics_frames()
		return
	if _miss_flight < 0 or not ai_selected_contact_reachable: return
	var run: float = Vector2(ai_target_position.x - _player.global_position.x, ai_target_position.z - _player.global_position.z).length()
	if _miss_first.is_empty():
		_miss_first = {"tick": Engine.get_physics_frames(), "run": run, "time": ai_selected_contact_time, "flight_tick": _miss_flight_tick, "target": ai_target_position}
	_miss_peak_speed = maxf(_miss_peak_speed, Vector2(_player.current_velocity.x, _player.current_velocity.z).length())
	var head: Vector3 = PaddleReach.head_world(_player)
	var distance: float = head.distance_to(ball.global_position)
	if distance >= _miss_distance: return
	_miss_distance = distance
	var coordination = _team_coordination()
	var gap: Vector3 = ball.global_position - head
	_miss_state = {"actor": _player.get_actor_id(), "posture": ai_desired_posture, "charging": ai_is_charging, "planned_in": snappedf(ai_selected_contact_time, 0.01),
		"owner": coordination == null or coordination.may_begin_stroke(_player), "bounces": ball.bounces_since_last_hit, "cooldown": ai_hit_cooldown > 0.0,
		"ball": [snappedf(ball.global_position.x, 0.01), snappedf(ball.global_position.y, 0.01), snappedf(ball.global_position.z, 0.01)],
		"gap": [snappedf(gap.x, 0.01), snappedf(gap.y, 0.01), snappedf(gap.z, 0.01)],
		"plan_gap": snappedf(ai_predicted_contact_position.distance_to(ball.global_position), 0.01),
		"root_to_target": snappedf(Vector2(ai_target_position.x - _player.global_position.x, ai_target_position.z - _player.global_position.z).length(), 0.01),
		"first_run": snappedf(float(_miss_first.run), 0.01), "first_time": snappedf(float(_miss_first.time), 0.01),
		"since_first": snappedf(float(Engine.get_physics_frames() - int(_miss_first.tick)) / float(Engine.physics_ticks_per_second), 0.01),
		"seen_after": snappedf(float(int(_miss_first.tick) - int(_miss_first.flight_tick)) / float(Engine.physics_ticks_per_second), 0.01),
		"target_moved": snappedf(Vector3(_miss_first.target).distance_to(ai_target_position), 0.01),
		"peak_speed": snappedf(_miss_peak_speed, 0.1), "move_speed": snappedf(_player.move_speed, 0.1), "state": ai_state,
		"speed": snappedf(ball.linear_velocity.length(), 0.1), "follow_through": _player.hitting.is_in_follow_through,
		"feet_ok": _feet_established_outside_kitchen(), "bounced_on_side": ai_ball_bounced_on_side}

## Rally over: write the pending miss note now (the tracker stops once play stops, so
## the ball that ended the rally was never noted). Bench diagnostic only.
func flush_miss_note() -> void:
	if _miss_flight >= 0 and not _miss_state.is_empty() and is_finite(_miss_distance):
		_miss_state["closest"] = snappedf(_miss_distance, 0.01)
		_miss_state["flight"] = _miss_flight
		_miss_state["rally_end"] = true
		PerfMonitor.note("ai_miss", _miss_state)
	_miss_flight = -1
	_miss_state = {}

func _try_ai_hit_ball_owned() -> void :
	_track_miss(_player._get_ball_ref())
	var coordination = _team_coordination()
	if coordination != null and not coordination.may_begin_stroke(_player): return
	if not _player.is_ai or not _perception_ready or _player.paddle_hitbox == null or ai_hit_cooldown > 0.0:
		return
	var ball: RigidBody3D = _player._get_ball_ref()
	if ball == null:
		return
	if ball.get_last_hit_by() == _player.player_num:
		return

	if not _opponent_sample_available and not _has_latched_observed_stroke(ball): return

	var practice = _exchange_practice()
	if practice and practice.needs_bounce() and not ball.ball_bounced_since_last_hit:
		return



	var can_volley_now: bool = ball.both_bounces_complete
	if not can_volley_now and not ai_ball_bounced_on_side:
		return


	if not ball.both_bounces_complete and not ball.ball_bounced_since_last_hit:
		return

	_refresh_raw_contact_support(ball)



	if not ball.ball_bounced_since_last_hit and not _feet_established_outside_kitchen():
		return

	var paddle_distance: float = PaddleReach.head_world(_player).distance_to(ball.global_position)




	if not ai_is_charging and not _charge_reentry_blocked_by_recovery_offer(ball) and _on_own_half(ball.global_position) and (paddle_distance <= AI_CHARGE_START_DISTANCE
			or ai_selected_contact_reachable and ball.global_position.distance_to(ai_predicted_contact_position) < 1.2):
		ai_is_charging = true
		ai_charge_time = 0.0
		ai_state = AIState.CHARGING
		_charge_contact_position = ai_predicted_contact_position
		_charge_contact_deadline = _observation_time + maxf(ai_selected_contact_time, 0.0)
		_charge_contact_flight = ball.flight_id
		_charge_target_position = ai_committed_target_position
		_charge_posture = ai_desired_posture
		_charge_reach_pose = ai_reach_pose

		match ai_difficulty:
			0:
				if randf() < 0.6:
					ai_swing_threshold = randf_range(0.35, 0.55)
				else:
					ai_swing_threshold = randf_range(0.55, 0.75)
			1:
				if randf() < 0.4:
					ai_swing_threshold = randf_range(0.4, 0.6)
				else:
					ai_swing_threshold = randf_range(0.6, 0.8)
			2:
				if randf() < 0.35:
					ai_swing_threshold = randf_range(0.5, 0.7)
				else:
					ai_swing_threshold = randf_range(0.7, 0.9)
		if practice: ai_swing_threshold = 0.25


		if incoming_pose_override == null:
			if _player.ai_desired_posture in _player.BACKHAND_POSTURES:
				var _is_low_bh: bool = (
					_player.ai_desired_posture == PP_LOW_BACKHAND or 
					_player.ai_desired_posture == PP_LOW_WIDE_BACKHAND or 
					_player.ai_desired_posture == PP_MID_LOW_BACKHAND or 
					_player.ai_desired_posture == PP_MID_LOW_WIDE_BACKHAND
				)
				if not _is_low_bh:
					_player.paddle_posture = PP_CHARGE_BACKHAND

			elif _player.ai_desired_posture in _player.FOREHAND_POSTURES:


				var _is_low: bool = (
					_player.ai_desired_posture == PP_LOW_FOREHAND or 
					_player.ai_desired_posture == PP_LOW_WIDE_FOREHAND or 
					_player.ai_desired_posture == PP_MID_LOW_FOREHAND or 
					_player.ai_desired_posture == PP_MID_LOW_WIDE_FOREHAND
				)
				if not _is_low:
					_player.paddle_posture = PP_CHARGE_FOREHAND

			else:

				_player.paddle_posture = PP_CHARGE_FOREHAND


	if ai_is_charging:
		var delta: float = get_physics_process_delta_time()
		ai_charge_time += delta
		var charge_ratio: float = clamp(ai_charge_time / AI_CHARGE_DURATION, 0.0, 1.0)


		if incoming_pose_override == null and ai_selected_contact_time > 0.3 and ball.global_position.distance_to(ai_predicted_contact_position) > 0.75:
			_player.set_serve_charge_visual(charge_ratio)
		if _pose_alignment_tick != Engine.get_physics_frames() or _pose_alignment_flight != ball.flight_id:
			align_paddle_to_contact(delta)
		_refresh_raw_contact_support(ball)


		# A valid physical interval owns its earliest contact. A later endpoint
		# overlap cannot retry an earlier rejected body/anatomy intersection.
		if _contact_sweep_valid(ball):
			_try_swept_ai_contact(ball, delta, charge_ratio)
			return

		var ready_to_swing: bool = charge_ratio >= ai_swing_threshold
		var close_enough: bool = paddle_distance <= 0.3
		var ball_very_close: bool = paddle_distance <= 0.18

		var at_indicator: bool = _ball_at_reachable_indicator(ball)


		paddle_distance = PaddleReach.head_world(_player).distance_to(ball.global_position)
		close_enough = _exchange_surface_contact(ball)
		ball_very_close = close_enough
		at_indicator = at_indicator and close_enough
		if (ready_to_swing and close_enough) or ball_very_close or at_indicator:
			_apply_ai_hit(ball, charge_ratio)
			return


		if charge_ratio >= 1.0 and paddle_distance > AI_CHARGE_START_DISTANCE:
			cancel_execution_commit()
			ai_is_charging = false
			_player.hitting.charge_visual_active = false
			ai_charge_time = 0.0
			ai_state = AIState.INTERCEPT_POSITION
			_charge_contact_position = Vector3.ZERO
			_charge_target_position = Vector3.ZERO


	if ai_ball_bounced_on_side or can_volley_now:
		var overlapping_bodies: Array[Node3D] = _player.paddle_hitbox.get_overlapping_bodies()
		for body in overlapping_bodies:
			if body == ball:
				if not ai_is_charging:
					ai_is_charging = true
					ai_charge_time = AI_CHARGE_DURATION * 0.5
				_apply_ai_hit(ball, clamp(ai_charge_time / AI_CHARGE_DURATION, 0.0, 1.0))
				return

func _apply_ai_hit(body: Node3D, charge_ratio: float = 0.55, contact_evidence: Dictionary = {}) -> bool :
	if _game_node.contact_authority != null and _game_node.contact_authority.uses_two_phase_contact(_player): return false
	if ai_hit_cooldown > 0.0:
		last_swept_contact_evidence["reject"] = "cooldown"
		return false
	if not (body is RigidBody3D):
		last_swept_contact_evidence["reject"] = "not_ball"
		return false
	if body.has_method("get_last_hit_by") and body.get_last_hit_by() == _player.player_num:
		last_swept_contact_evidence["reject"] = "own_outgoing"
		return false
	_refresh_raw_contact_support(body)


	if not preload("res://scripts/incoming_contact_planner.gd").legal_contact(_player, body):
		last_swept_contact_evidence["reject"] = "illegal_contact"
		return false
	if body.flight_id != _observed_flight_id:
		last_swept_contact_evidence["reject"] = "unobserved_flight"
		return false
	var practice = _exchange_practice()
	var active_pose: PostureDefinition = _active_contact_pose()
	if not body.is_in_play or not _on_own_half(body.global_position) or not _exchange_surface_contact(body, active_pose):
		last_swept_contact_evidence["reject"] = "not_finite_contact"
		return false
	if not body.ball_bounced_since_last_hit and ( not body.both_bounces_complete or not _feet_established_outside_kitchen()):
		last_swept_contact_evidence["reject"] = "illegal_volley"
		return false
	if practice: charge_ratio = 0.25
	var surface_pose: PostureDefinition = preload("res://scripts/paddle_clearance.gd").contact_surface_pose(_player, active_pose, body.global_position, body.linear_velocity, WristReach.live_shoulder(_player, active_pose))
	if surface_pose == null:
		last_swept_contact_evidence["reject"] = "unreachable_seating"
		last_swept_contact_evidence["reach"] = WristReach.wrist_world(_player.paddle_node.global_transform, active_pose).distance_to(WristReach.live_shoulder(_player, active_pose))
		last_swept_contact_evidence["actual"] = _player.paddle_node.global_transform
		last_swept_contact_evidence["expected"] = preload("res://scripts/stroke_swing_path.gd").world_transform(_player, active_pose)
		last_swept_contact_evidence["rig"] = preload("res://scripts/live_arm_budget.gd").displayed_report(_player)
		return false
	_player.posture.transition_pose_blend = surface_pose
	_player.posture.force_posture_update(surface_pose)


	if not _exchange_surface_contact(body, surface_pose):
		_player.posture.transition_pose_blend = active_pose
		_player.posture.force_posture_update(active_pose)
		last_swept_contact_evidence["reject"] = "seating_not_finite"
		return false
	if "contact_authority" in _game_node and _game_node.contact_authority != null:
		if not _game_node.contact_authority.before_paddle(_player, contact_evidence):
			last_swept_contact_evidence["reject"] = "earlier_surface_or_rig"
			return false
	# A reach refresh may leave desired posture at READY even while the
	# accepted finite contact is LOW/WIDE. Recovery starts from that real pose.
	_player.ai_desired_posture = surface_pose.posture_id
	incoming_pose_override = surface_pose
	var contact_transform: Transform3D = _player.paddle_node.global_transform


	# Solve before starting a committed motion. The accepted launch plan is
	# shared by this contact, follow-through and the planted-foot controller.
	var charge: float = clamp(ai_charge_time / AI_CHARGE_DURATION, 0.05, 1.0)
	var ai_paddle_vel: Vector3 = _player.hitting.get_paddle_velocity().limit_length(15.0)
	var paddle_pos: Vector3 = _player.global_position + _player._get_posture_offset_for(_player.ai_desired_posture)
	var launch: Dictionary = _game_node.solve_ai_launch(body.global_position, charge,
		_player.ai_desired_posture, paddle_pos, ai_paddle_vel, _player.hitting.PADDLE_VEL_TRANSFER, _player)
	if launch.is_empty():
		last_swept_contact_evidence["reject"] = "no_physical_launch"
		return false
	var accepted: Dictionary = launch.get("motion_plan", {"kind": str(launch.get("tactic", "")),
		"charge": charge_ratio, "intent": str(launch.get("profile", {}).get("shot_intent", "AUTO")),
		"shot_type": str(launch.get("profile", {}).get("shot_type", "GROUNDSTROKE")),
		"target": launch.get("target", body.global_position), "arc": 0.0})
	if not _same_motion_plan(motion_context, accepted):
		motion_context = _capture_plan_context(body, surface_pose, body.global_position, 0.0, accepted)
	# Compare the actual TOI clock with the incoming flight's predicted
	# deadline. Preserve signed lateness and the consumed subframe fraction.
	var timing_error := -maxf(ai_selected_contact_time, 0.0)
	if _charge_contact_flight == body.flight_id and _charge_contact_deadline >= 0.0:
		timing_error = _observation_time - _charge_contact_deadline
	if contact_evidence.get("swept", false):
		timing_error -= (1.0 - float(contact_evidence.fraction)) * float(contact_evidence.get("full_delta", 0.0))
	# Cooperative exchanges keep their scripted feeds and consume no error draw.
	if not practice and _game_node.has_method("apply_contact_execution"):
		_commit_execution_for_motion(body)
		launch = _game_node.apply_contact_execution(_player, launch, float(motion_context.charge), timing_error, false)
		last_contact_execution = {"incoming_flight": body.flight_id, "commit_token": _execution_commit_token, "rng_draw_count": _game_node.shot_physics.accuracy.samples, "deadline": _charge_contact_deadline,
			"observation_time": _observation_time, "fraction": contact_evidence.get("fraction", 1.0),
			"full_delta": contact_evidence.get("full_delta", 0.0), "timing_error_seconds": timing_error,
			"profile": launch.get("profile", {}).duplicate(true)}
	_player.hitting.committed_motion_context = motion_context
	MotionContext.apply_feet(_player, motion_context)
	_player.animate_serve_release(float(motion_context.charge))
	_player.paddle_node.global_transform = contact_transform
	body.suppress_paddle_collision(_player.paddle_node)
	if _player.posture: _player.posture.notify_ball_hit()
	if launch.has("profile"):
		launch["profile"] = launch.profile.duplicate(true)
		launch.profile["motion_profile"] = motion_context.profile
		launch.profile["style"] = str(motion_context.get("style", ""))
	var shot_velocity: Vector3 = launch["velocity"]
	body.linear_velocity = shot_velocity
	body.angular_velocity = launch["omega"]
	var shot_impulse: Vector3 = shot_velocity.normalized()
	var event: Dictionary = {}
	if body.has_method("hit_by_player"):
		var recorded: bool = body.hit_by_actor(_player) if body.has_method("hit_by_actor") else body.hit_by_player(_player.player_num)
		if not recorded: return false
		event = body.paddle_contact_context()
		_player.set_meta("legal_net_followthrough_flight", body.flight_id)
		if "contact_authority" in _game_node and _game_node.contact_authority: _game_node.contact_authority.note_paddle_contact(_player)
	var stamina_kind: String = str(launch.get("tactic", launch.get("profile", {}).get("shot_type", "")))
	_player.stamina.spend_contact(stamina_kind, shot_velocity.length())
	ai_hit_cooldown = AI_HIT_COOLDOWN
	_player.hit_ball.emit(body, shot_impulse.normalized())
	if not event.is_empty() and not body.paddle_contact_is_current(event): return false


	ai_is_charging = false
	ai_charge_time = 0.0
	_charge_contact_position = Vector3.ZERO
	_charge_target_position = Vector3.ZERO
	ai_ball_bounced_on_side = false
	ai_state = AIState.INTERCEPT_POSITION
	if RuntimePolicy.developer_tools: print("[BOS] reset by _apply_ai_hit")

	_draw_ai_trajectory(body.global_position, body.linear_velocity, body.angular_velocity)

	return true

func _setup_ai_trajectory() -> void :
	ai_trajectory_mesh_instance = MeshInstance3D.new()
	ai_trajectory_mesh_instance.name = "AITrajectoryPredictor"
	ai_trajectory_mesh = ImmediateMesh.new()
	ai_trajectory_mesh_instance.mesh = ai_trajectory_mesh
	ai_trajectory_material = StandardMaterial3D.new()
	ai_trajectory_material.albedo_color = Color(1.0, 0.4, 0.2, 0.85)
	ai_trajectory_material.emission_enabled = true
	ai_trajectory_material.emission = Color(1.0, 0.35, 0.1, 1.0)
	ai_trajectory_material.emission_energy_multiplier = 0.7
	ai_trajectory_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ai_trajectory_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ai_trajectory_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ai_trajectory_mesh_instance.visible = false
	get_tree().root.call_deferred("add_child", ai_trajectory_mesh_instance)

func _draw_ai_trajectory(ball_pos: Vector3, ball_vel: Vector3, spin: Vector3) -> void :
	if _game_node and not _game_node.debug_visuals_visible:
		if ai_trajectory_mesh_instance:
			ai_trajectory_mesh_instance.visible = false
		return
	if ai_trajectory_mesh == null:
		_setup_ai_trajectory()
	ai_trajectory_mesh.clear_surfaces()
	ai_trajectory_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, ai_trajectory_material)
	var flight: Dictionary = _Flight.trace(ball_pos, ball_vel, spin, 3.0, 1, true)
	for sample in flight["samples"]:
		ai_trajectory_mesh.surface_add_vertex(sample["pos"] + Vector3(0.0, 0.03, 0.0))
	ai_trajectory_mesh.surface_end()
	ai_trajectory_mesh_instance.visible = true
	ai_trajectory_timer = AI_TRAJECTORY_DURATION

func _update_ai_trajectory_fade(delta: float) -> void :
	if ai_trajectory_timer > 0.0:
		ai_trajectory_timer -= delta
		if ai_trajectory_timer <= 0.0 and ai_trajectory_mesh_instance != null:
			ai_trajectory_mesh_instance.visible = false





func _exchange_practice():
	var _pt := Time.get_ticks_usec()
	var practice = _perf_exchange_practice()
	PerfMonitor.record("ai.exchange_practice", Time.get_ticks_usec() - _pt)
	return practice

func _perf_exchange_practice():
	if _game_node and "practice_launcher" in _game_node and _game_node.practice_launcher and _game_node.practice_launcher.is_exchange():
		return _game_node.practice_launcher
	return null

func _active_contact_pose() -> PostureDefinition:
	if incoming_pose_override != null: return incoming_pose_override
	if _player.posture.transition_pose_blend != null: return _player.posture.transition_pose_blend
	return PostureLibrary.instance().get_def(ai_desired_posture)

func _exchange_surface_contact(ball, active_pose: PostureDefinition = null) -> bool:
	var base: PostureDefinition = active_pose if active_pose != null else _active_contact_pose()
	if not WristReach.fits(_player.paddle_node.global_transform, base, WristReach.live_shoulder(_player, base), WristReach.link_budget(_player, base)): return false
	var local: Vector3 = _player.paddle_node.to_local(ball.global_position)
	var geometry = preload("res://scripts/paddle_clearance.gd")
	return geometry.distance_to_head_shape(local) <= _Ball.BALL_RADIUS + geometry.contact_surface_tolerance()

func _update_foot_legality() -> void:
	var _pt := Time.get_ticks_usec()
	_perf_update_foot_legality()
	PerfMonitor.record("ai.update_foot_legality", Time.get_ticks_usec() - _pt)

func _perf_update_foot_legality() -> void:
	_player.can_volley_from_feet()

func _feet_established_outside_kitchen() -> bool:

	return _player.can_volley_from_feet()

func set_tactic_seed(value: int) -> void :
	cancel_execution_commit()
	_tactic_rng.seed = value
	_planned_shot = {}
	_planned_flight = -1
	motion_context = {}


func set_playing_style(value: int) -> void:
	# Existing plans and motion_context remain latched until their normal expiry.
	playing_style_id = preload("res://scripts/ai_playing_styles.gd").valid_id(value)

func style_position_preferences() -> Dictionary:
	var data: Dictionary = preload("res://scripts/ai_playing_styles.gd").profile(_style_for_incoming_flight(_player._get_ball_ref()))
	return {"cover_depth": data.cover_depth, "poach_tendency": data.poach_tendency}

func _style_for_incoming_flight(ball) -> int:
	if ball != null and _planned_flight == ball.flight_id and not _planned_shot.is_empty():
		return int(_planned_shot.get("style_id", playing_style_id))
	return playing_style_id

## Flight grade of the ball the other team just hit (flight_grade.gd), or "".
func _incoming_grade(ball) -> String:
	if ball == null: return ""
	var graded = ball.get_meta("flight_grade", null)
	if not (graded is Dictionary) or int(graded.get("team", -1)) == _player.team_id or bool(graded.get("serve", false)): return ""
	return str(graded.get("grade", ""))

func match_context(ball_pos: Vector3) -> Dictionary:
	var ball = _player._get_ball_ref()
	var balanced: bool = _game_node.rally_scorer._has_regained_balance(_player) if _game_node else true
	return {"origin": ball_pos, "player_num": _player.team_id, "actor_id": _player.get_actor_id(), "team_id": _player.team_id, "court_side": _player.court_side, "opponent": _observed_opponent,
		"style_id": _style_for_incoming_flight(ball), "difficulty": ai_difficulty, "ball_height": ball_pos.y, "net_height": _Flight.net_clear_y_at(ball_pos.x),
		"net_distance": absf(ball_pos.z), "contact_distance": PaddleReach.shoulder_world(_player).distance_to(ball_pos),
		"contact_horizontal": Vector2(ball_pos.x - _player.global_position.x, ball_pos.z - _player.global_position.z).length(),
		"incoming_speed": ball.linear_velocity.length() if ball else 0.0, "time_to_contact": ai_selected_contact_time, "movement_speed": _player.current_velocity.length(),
		"opening_return": ball != null and not ball.both_bounces_complete, "balanced": balanced,
		"near_kitchen": absf(ball_pos.z) <= 3.4, "legal_volley": ball != null and ball.both_bounces_complete and _feet_established_outside_kitchen(),
		"reachable": ai_selected_contact_reachable, "reaction_ready": _perception_ready, "opponents": _opponent_positions(),
		"soft_run": int(_game_node.point_ending.soft_run) if _game_node != null and "point_ending" in _game_node else 0,
		"patience_roll": _patience_roll(ball), "risk_roll": _risk_roll(ball),
		"stamina": float(_player.stamina.value), "position_roll": _position_roll(ball), "opponents_vel": _opponent_velocities(), "opponents_stamina": _opponent_stamina(),
		"bounced": ball != null and ball.both_bounces_complete and ball.bounces_since_last_hit >= 1,
		"incoming_grade": _incoming_grade(ball),
		"opp_strain": float(_game_node.point_ending.opponent_strain(_player.team_id)) if _game_node != null and "point_ending" in _game_node else 0.0,
		"opp_power_streak": int(_game_node.point_ending.power_streak[1 - _player.team_id]) if _game_node != null and "point_ending" in _game_node and _player.team_id in [0, 1] else 0}

## Smash bracing (POSITION_PLAN.md): our ball will reach the other team high enough to be
## smashed. Returns the depth to back off to (m from the net) once this AI has read it, else
## -1. One trace and one read roll per flight.
var _brace_flight := -1
var _brace_info: Dictionary = {}
var _brace_rng: RandomNumberGenerator = null
func _brace_depth(ball) -> float:
	if not _EarlyTuning.BRACE_ON or ball == null or not ball.is_in_play or _exchange_practice(): return -1.0
	if not RuntimePolicy.position_rules_for(_player.team_id): return -1.0
	if _brace_flight != ball.flight_id:
		_brace_flight = ball.flight_id
		_brace_info = {}
		var fl: Dictionary = _Flight.trace(ball.global_position, ball.linear_velocity, ball.angular_velocity, 3.0, 1, false)
		var own_sign: float = -1.0 if _player.court_side == 1 else 1.0
		for smp in fl.get("samples", []):
			var p: Vector3 = smp.pos
			if p.z * own_sign >= 0.0 or int(smp.get("bounces", 0)) > 0: continue   # still our side / bounced
			var depth: float = absf(p.z)
			if depth >= 1.6 and depth <= 6.0 and p.y >= _Flight.net_clear_y_at(p.x) + _EarlyTuning.BRACE_MIN_OVER and p.y <= 2.7:
				# A smash needs a smasher: an opponent within reach of that point, with
				# volleys legal (both bounces done).
				var smasher := false
				for o in _opponent_positions():
					if Vector2(o.x - p.x, o.z - p.z).length() <= _EarlyTuning.BRACE_REACH: smasher = true
				if smasher and ball.both_bounces_complete:
					_brace_info = {"at": float(smp.time)}
					break
		if not _brace_info.is_empty():
			if _brace_rng == null:
				_brace_rng = RandomNumberGenerator.new()
				RuntimePolicy.seed_rng(_brace_rng, _EarlyTuning.SALT_BRACE + _player.get_actor_id())
			var reads: bool = ai_difficulty > 0 or _brace_rng.randf() < _EarlyTuning.BRACE_EASY_READS
			_brace_info["reads"] = reads
			_brace_info["since_tick"] = Engine.get_physics_frames()
			PerfMonitor.note("brace_seen", {"actor": _player.get_actor_id(), "flight": ball.flight_id, "reads": reads, "smash_in": snappedf(float(_brace_info.at), 0.01)})
	if _brace_info.is_empty() or not bool(_brace_info.reads): return -1.0
	var elapsed: float = float(Engine.get_physics_frames() - int(_brace_info.since_tick)) / float(Engine.physics_ticks_per_second)
	if elapsed < float(_EarlyTuning.BRACE_READ_AT[clampi(ai_difficulty, 0, 2)]) * float(_brace_info.at): return -1.0
	return _EarlyTuning.BRACE_DEPTH

## Drive read (POSITION_PLAN.md): the other team keeps driving, so recover deeper. One read
## roll per flight on the brace stream; -1 = no.
var _guard_flight := -1
var _guard_reads := false
func _drive_guard_depth(ball) -> float:
	if not _EarlyTuning.DRIVE_READ_ON or ball == null or _game_node == null or not ("point_ending" in _game_node): return -1.0
	if not RuntimePolicy.position_rules_for(_player.team_id) or _player.team_id not in [0, 1]: return -1.0
	var share: float = _game_node.point_ending.power_share(1 - _player.team_id, _EarlyTuning.DRIVE_READ_WINDOW)
	if share < _EarlyTuning.DRIVE_READ_SHARE: return -1.0
	if _guard_flight != ball.flight_id:
		_guard_flight = ball.flight_id
		if _brace_rng == null:
			_brace_rng = RandomNumberGenerator.new()
			RuntimePolicy.seed_rng(_brace_rng, _EarlyTuning.SALT_BRACE + _player.get_actor_id())
		_guard_reads = _brace_rng.randf() < float(_EarlyTuning.DRIVE_READ_CHANCE[clampi(ai_difficulty, 0, 2)])
		if _guard_reads: PerfMonitor.note("drive_guard", {"actor": _player.get_actor_id(), "share": snappedf(share, 0.01)})
	return _EarlyTuning.DRIVE_GUARD_DEPTH if _guard_reads else -1.0

var _special_rng: RandomNumberGenerator = null
var _special_flight: int = -1
var _special_value: float = 1.0
func _special_roll(ball) -> float:
	if ball == null: return 1.0
	if _special_flight != ball.flight_id:
		if _special_rng == null:
			_special_rng = RandomNumberGenerator.new()
			RuntimePolicy.seed_rng(_special_rng, preload("res://scripts/gameplay_tuning.gd").SALT_SPECIAL + _player.get_actor_id())
		_special_flight = ball.flight_id
		_special_value = _special_rng.randf()
	return _special_value

func _opponent_velocities() -> Array:
	var out: Array = []
	if _game_node == null or not _game_node.has_method("get_players"): return out
	for p in _game_node.get_players():
		if p.team_id != _player.team_id: out.append(p.current_velocity)
	return out

func _opponent_stamina() -> Array:
	var out: Array = []
	if _game_node == null or not _game_node.has_method("get_players"): return out
	for p in _game_node.get_players():
		if p.team_id != _player.team_id: out.append(float(p.stamina.value))
	return out

var _position_rng: RandomNumberGenerator = null
var _position_flight: int = -1
var _position_value: float = 1.0
func _position_roll(ball) -> float:
	if ball == null: return 1.0
	if _position_flight != ball.flight_id:
		if _position_rng == null:
			_position_rng = RandomNumberGenerator.new()
			RuntimePolicy.seed_rng(_position_rng, preload("res://scripts/gameplay_tuning.gd").SALT_POSITION + _player.get_actor_id())
		_position_flight = ball.flight_id
		_position_value = _position_rng.randf()
	return _position_value

var _risk_rng: RandomNumberGenerator = null
var _risk_flight: int = -1
var _risk_value: float = 0.5
func _risk_roll(ball) -> float:
	if not preload("res://scripts/gameplay_tuning.gd").RISK_ON or ball == null: return 0.5
	if _risk_flight != ball.flight_id:
		if _risk_rng == null:
			_risk_rng = RandomNumberGenerator.new()
			RuntimePolicy.seed_rng(_risk_rng, preload("res://scripts/gameplay_tuning.gd").SALT_RISK + _player.get_actor_id())
		_risk_flight = ball.flight_id
		_risk_value = _risk_rng.randf()
	return _risk_value

## Patience: one roll per incoming flight on this AI's own stream (ground rules 2, 3).
## With the dial off nothing is drawn.
var _patience_rng: RandomNumberGenerator = null
var _patience_flight: int = -1
var _patience_value: float = 1.0
func _patience_roll(ball) -> float:
	if not preload("res://scripts/gameplay_tuning.gd").PATIENCE_ON or ball == null: return 1.0
	if _patience_flight != ball.flight_id:
		if _patience_rng == null:
			_patience_rng = RandomNumberGenerator.new()
			RuntimePolicy.seed_rng(_patience_rng, preload("res://scripts/gameplay_tuning.gd").SALT_PATIENCE + _player.get_actor_id())
		_patience_flight = ball.flight_id
		_patience_value = _patience_rng.randf()
	return _patience_value

## Pair movement while the other team has our ball (gameplay_tuning PAIR_*, pair_positioning.gd):
## slide with the ball (near player the line, far player the middle, a beat later), stay linked
## to the partner sideways and in depth. Serve formations (before both bounces) are left alone.
const _Pair = preload("res://scripts/pair_positioning.gd")
const _ShotStyle = preload("res://scripts/shot_style.gd")
var _pair_flight := -1
var _pair_clock := 0.0
var _pair_x := INF
var _pair_rng: RandomNumberGenerator = null
var _pair_start := 0.1    # s this player waits before sliding on this shot
var _pair_follow := 0.3   # s more when it is the far partner
var _pair_speed := 1.8    # m/s of this slide
var _pair_tick := -1      # physics frame the slide last set the target
var _pair_began := -1.0   # s into the shot this player's slide started (-1: none yet)
var _pair_was_far := false
var _pair_peak := 0.0     # m/s: fastest sideways speed in the slide (bench)
var _pair_moved := 0.0    # m the slide set out to cover (bench)
func _pair_slide(ball, decision: Dictionary, delta: float) -> Dictionary:
	if not _EarlyTuning.PAIR_ON or ball == null or not ball.is_in_play or not ball.both_bounces_complete or not decision.has("target"): return decision
	if _exchange_practice() or not RuntimePolicy.pair_rules_for(_player.team_id) or _game_node == null or not _game_node.has_method("get_players"): return decision
	var partner = null
	var opponent_depth := 0.0
	var opponents := 0
	for p in _game_node.get_players():
		if p == _player: continue
		if p.team_id == _player.team_id: partner = p
		else:
			opponent_depth += absf(p.global_position.z)
			opponents += 1
	if partner == null or opponents == 0: return decision
	if _pair_flight != ball.flight_id:
		# Bench note for the slide just finished: when it started, its pace, how fast the player really went.
		if _pair_began >= 0.0:
			PerfMonitor.note("pair_slide", {"actor": _player.get_actor_id(), "team": _player.team_id, "flight": _pair_flight, "began": _pair_began, "far": _pair_was_far, "pace": _pair_speed, "peak": _pair_peak, "moved": _pair_moved})
		_pair_began = -1.0
		_pair_peak = 0.0
		_pair_moved = 0.0
		_pair_flight = ball.flight_id
		_pair_clock = 0.0
		_pair_x = INF
		if _pair_rng == null:
			_pair_rng = RandomNumberGenerator.new()
			RuntimePolicy.seed_rng(_pair_rng, _EarlyTuning.SALT_PAIR + _player.get_actor_id())
		_pair_start = _pair_rng.randf_range(_EarlyTuning.PAIR_START_DELAY[0], _EarlyTuning.PAIR_START_DELAY[1])
		_pair_follow = _pair_rng.randf_range(_EarlyTuning.PAIR_FOLLOW_DELAY[0], _EarlyTuning.PAIR_FOLLOW_DELAY[1])
		_pair_speed = _pair_rng.randf_range(_EarlyTuning.PAIR_SLIDE_SPEED[0], _EarlyTuning.PAIR_SLIDE_SPEED[1])
	_pair_clock += delta if delta > 0.0 else 1.0 / float(Engine.physics_ticks_per_second)
	var target: Vector3 = decision.target
	var own_sign: float = -1.0 if _player.court_side == 1 else 1.0
	var my: Vector3 = _player.global_position
	var mate: Vector3 = partner.global_position
	var side: float = _Pair.lane(my.x, mate.x, target.x)
	var threat: float = _Pair.threat_x(ball.global_position, ball.linear_velocity, opponent_depth / float(opponents), own_sign)
	var x: float = _Pair.link_x(_Pair.slide_x(side, threat), side, mate.x)
	x = clampf(x, _player.min_x, _player.max_x)
	# The far partner follows a beat later; the spot moves in steps, so nobody shuffles on the spot.
	# The far partner starts PAIR_FOLLOW_DELAY after the near one's own start (not after its own roll),
	# so the gap between the two starts is exactly that range.
	var start: float = _pair_start
	if _Pair.is_far(side, threat):
		var mate_brain = partner.get("ai_brain") if partner.is_ai else null
		if mate_brain != null and mate_brain._pair_flight == _pair_flight: start = mate_brain._pair_start
		start += _pair_follow
	var waiting: bool = _pair_clock < start
	if not is_finite(_pair_x): _pair_x = my.x if waiting else x
	elif not waiting and absf(x - _pair_x) >= _EarlyTuning.PAIR_STEP: _pair_x = x
	target.x = _pair_x
	_pair_tick = Engine.get_physics_frames()
	if not waiting and _pair_began < 0.0 and absf(_pair_x - my.x) > 0.2:
		_pair_began = _pair_clock
		_pair_was_far = _Pair.is_far(side, threat)
		_pair_moved = absf(_pair_x - my.x)
	if _pair_began >= 0.0 and absf(target.z - my.z) < _EarlyTuning.PAIR_SLIDE_ONLY_Z: _pair_peak = maxf(_pair_peak, absf(_player.current_velocity.x))
	target.z = own_sign * clampf(_Pair.linked_depth(absf(target.z), absf(my.z), absf(mate.z)), absf(target.z), 7.5)
	decision = decision.duplicate(); decision["target"] = target
	return decision

## Both opponents' true positions, for the plan note (gap share) and the middle target.
func _opponent_positions() -> Array:
	var out: Array = []
	if _game_node == null or not _game_node.has_method("get_players"): return out
	for p in _game_node.get_players():
		if p.team_id != _player.team_id: out.append(p.global_position)
	return out

var _rethought_flight := -1
func solve_match_launch(ball_pos: Vector3) -> Dictionary:
	var context: Dictionary = match_context(ball_pos)
	var ball = _player._get_ball_ref()
	# The plan is made once per flight from an early contact estimate. If the
	# actual contact turns out smash-high, choose again once: otherwise a lob
	# taken overhead was still hit as the earlier drive / drop plan.
	var smash_high: bool = ball != null and ball.both_bounces_complete and float(context.ball_height) >= float(context.net_height) + MatchTactics.SMASH_MIN_OVER_NET
	var rethink: bool = smash_high and not _planned_shot.is_empty() and str(_planned_shot.get("kind", "")) != "SMASH" and _rethought_flight != (ball.flight_id if ball else -1)
	if rethink: _rethought_flight = ball.flight_id
	if rethink or _planned_shot.is_empty() or ball == null or _planned_flight != ball.flight_id or _planned_bounces != ball.bounces_since_last_hit:
		if not _opponent_sample_available: return {}
		_planned_shot = MatchTactics.plan(context, _tactic_rng.randf(), _tactic_rng.randf())
		_planned_flight = ball.flight_id if ball else -1
		_planned_bounces = ball.bounces_since_last_hit if ball else -1
	_game_node.shot_physics.style_effect = _ShotStyle.effect(str(motion_context.get("style", "")))
	var launch: Dictionary = MatchTactics.solve_plan(_game_node.shot_physics, ball_pos, context, _planned_shot)
	_game_node.shot_physics.style_effect = {}
	if not launch.is_empty():
		last_match_tactic = launch.tactic
		last_kitchen_tactic = last_match_tactic
		last_match_shot = {"kind": last_match_tactic, "target": launch.target, "velocity": launch.velocity,
			"opponent_observed": _observed_opponent, "origin": ball_pos}
	return launch


func solve_practice_launch(ball_pos: Vector3) -> Dictionary:
	# Keep drill patterns and cooperative/demo feeds authored by the practice
	# controller, while retaining its legal kitchen attacks and defensive reset.
	var practice = _game_node.practice_launcher
	var context: Dictionary = practice.kitchen_context(ball_pos, _player.player_num)
	var response: String = preload("res://scripts/ai_kitchen_tactics.gd").response_kind(context, _tactic_rng.randf())
	if response in ["SMASH", "SPEED_UP"]:
		return practice.solve_kitchen_attack(ball_pos, _player.player_num, context)
	last_kitchen_tactic = response
	return practice.solve_exchange_launch(ball_pos, _player.player_num)

func _capture_plan_context(ball, base: PostureDefinition, point: Vector3, time: float, shot: Dictionary) -> Dictionary:
	var options: Dictionary = {
		"charge": float(shot.get("charge", 0.5)), "spin_mode": int(shot.get("spin_mode", 0)),
		"shot_intent": str(shot.get("intent", "AUTO")), "shot_type": str(shot.get("shot_type", "GROUNDSTROKE")),
		"tactic": str(shot.get("kind", "")), "target": shot.get("target", Vector3.ZERO), "arc": float(shot.get("arc", 0.0)),
		"trait": preload("res://scripts/player_traits.gd").for_ai(playing_style_id, _player.get_actor_id())}
	var context: Dictionary = MotionContext.capture(_player, ball, base, point, time, options)
	# The named shot also sets the ball's spin (shot_style.gd): the plan carries it, so the
	# launch is solved with that spin and still lands on the planned target.
	var spin: int = _ShotStyle.spin_mode(str(context.get("style", "")), int(options.spin_mode))
	if spin != int(options.spin_mode) and not shot.is_read_only():
		shot["spin_mode"] = spin
		options["spin_mode"] = spin
		context = MotionContext.capture(_player, ball, base, point, time, options)
	return context

func get_or_commit_motion_intent(point: Vector3, time: float) -> Dictionary:
	# A validated special-reach opportunity may precede ordinary pose selection.
	# It shares one actual tactical decision with the eventual accepted launch.
	var ball = _player._get_ball_ref()
	if ball == null or not ball.is_in_play or ball.last_hit_by == _player.player_num or not point.is_finite() or time < 0.0: return {}
	if _planned_flight != ball.flight_id or _planned_shot.is_empty():
		if not _opponent_sample_available: return {}
		_planned_shot = MatchTactics.plan(match_context(point), _tactic_rng.randf(), _tactic_rng.randf())
		_planned_flight = ball.flight_id
		_planned_bounces = ball.bounces_since_last_hit
		var base: PostureDefinition = ai_reach_pose if ai_reach_pose != null else PostureLibrary.instance().get_def(ai_desired_posture)
		motion_context = _capture_plan_context(ball, base, point, time, _planned_shot)
		_commit_execution_for_motion(ball)
	return _planned_shot.duplicate(true)

func _prepare_motion_plan(ball, base: PostureDefinition, point: Vector3) -> void:
	# Cooperative drill feeds retain their authored pacing. Their accepted
	# launch still gets an exact snapshot before follow-through at contact.
	if _exchange_practice(): return
	if _planned_flight != ball.flight_id or _planned_bounces != ball.bounces_since_last_hit or _planned_shot.is_empty():
		if not _opponent_sample_available: return
		_planned_shot = MatchTactics.plan(match_context(point), _tactic_rng.randf(), _tactic_rng.randf())
		_planned_flight = ball.flight_id
		_planned_bounces = ball.bounces_since_last_hit
		motion_context = _capture_plan_context(ball, base, point, ai_selected_contact_time, _planned_shot)
		_commit_execution_for_motion(ball)
		MotionContext.apply_feet(_player, motion_context)

## Perf (PerfToggles.shot_presolve): the launch search for the planned shot (2.5 ms on the Mac,
## the largest single piece of a hit tick) runs here, once per plan, a few ticks before contact
## and from the predicted contact point. Only its flight time is kept: the hit tick then solves
## that one flight time from the real contact point (settle_contact_intent), so the shot still
## starts exactly where the ball was met.
const SHOT_PRESOLVE_MIN_SECONDS := 0.07
const SHOT_HINT_MAX_M := 0.5   # real contact further than this from the predicted one: full search
var _shot_hint: Dictionary = {}

func _shot_plan_key(plan: Dictionary) -> Array:
	return [plan.get("target"), plan.get("charge"), plan.get("intent"), plan.get("shot_type"), plan.get("arc"), int(plan.get("spin_mode", 0))]

func _presolve_shot(ball, point: Vector3) -> void:
	if not PerfToggles.shot_presolve or _planned_shot.is_empty() or _planned_flight != ball.flight_id or _exchange_practice(): return
	var key: Array = _shot_plan_key(_planned_shot)
	if int(_shot_hint.get("flight", -1)) == ball.flight_id and _shot_hint.get("key") == key: return
	_game_node.shot_physics.style_effect = _ShotStyle.effect(str(motion_context.get("style", "")))
	var launch: Dictionary = _game_node.shot_physics.solve_aimed_launch(point, _planned_shot.target, _planned_shot.charge, _player.court_side,
		int(_planned_shot.get("spin_mode", 0)), _planned_shot.intent, _planned_shot.shot_type, _planned_shot.arc)
	_game_node.shot_physics.style_effect = {}
	_shot_hint = {"flight": ball.flight_id, "key": key, "origin": point,
		"duration": float(launch.get("duration", -1.0)) if not launch.is_empty() and bool(launch.get("feasible", false)) else -1.0}

func _same_motion_plan(context: Dictionary, shot: Dictionary) -> bool:
	if context.is_empty(): return false
	return str(context.tactic) == str(shot.get("kind", "")) \
		and str(context.shot_intent) == str(shot.get("intent", "AUTO")) \
		and str(context.shot_type) == str(shot.get("shot_type", "GROUNDSTROKE")) \
		and int(context.spin_mode) == int(shot.get("spin_mode", 0)) \
		and is_equal_approx(float(context.charge), float(shot.get("charge", 0.5))) \
		and is_equal_approx(float(context.arc), float(shot.get("arc", 0.0))) \
		and Vector3(context.target).is_equal_approx(shot.get("target", Vector3.ZERO))

func cancel_execution_commit() -> void:
	# Cancellation invalidates only the pending execution latch, not a live
	# visual recovery or a completed contact's replay evidence.
	_execution_commit_active = false
	_execution_reaction_latency = -1.0
	_execution_commit_flight = -1
	_charge_contact_deadline = -1.0
	_charge_contact_flight = -1

func _commit_execution_for_motion(ball) -> void:
	if ball == null or not _game_node.has_method("commit_execution_settings"): return
	var existing: Dictionary = _game_node._execution_commits.get(_player.get_actor_id(), {})
	if _execution_commit_active and _execution_commit_flight == ball.flight_id and int(existing.get("flight_id", -1)) == ball.flight_id: return
	_game_node.commit_execution_settings(_player)
	_execution_commit_token += 1
	_execution_reaction_latency = _selected_reaction_seconds()
	_execution_commit_flight = ball.flight_id
	_execution_commit_active = true


func _on_own_half(point: Vector3) -> bool:
	return point.z < 0.0 if _player.court_side == 1 else point.z > 0.0

func _outside_kitchen_depth(z: float, minimum_depth: float) -> float:
	return minf(z, -minimum_depth) if _player.court_side == 1 else maxf(z, minimum_depth)

func _has_latched_observed_stroke_core(ball) -> bool:
	return ball != null and ball.is_in_play and ball.flight_id == _observed_flight_id \
		and ai_is_charging and ai_hit_cooldown <= 0.0 and _charge_contact_flight == ball.flight_id \
		and _execution_commit_active and _execution_commit_flight == ball.flight_id \
		and _planned_flight == ball.flight_id \
		and not _planned_shot.is_empty() and not motion_context.is_empty()

func _has_latched_observed_stroke(ball) -> bool:
	return _has_latched_observed_stroke_core(ball) and _planned_bounces == ball.bounces_since_last_hit

func _publish_two_phase_intent() -> void:
	if not _player.is_ai or _game_node == null: return
	var ball = _player._get_ball_ref()
	var authority = _game_node.contact_authority
	if authority == null or not authority.uses_two_phase_contact(_player) or ball == null or not ai_is_charging or ai_hit_cooldown > 0.0 or not _perception_ready or ball.flight_id != _observed_flight_id: return
	if not _opponent_sample_available and not _has_latched_observed_stroke(ball): return
	if ball.get_last_hit_team_id() == _player.team_id: return
	var coordination = _team_coordination()
	if coordination != null and not coordination.may_begin_stroke(_player): return
	var pose: PostureDefinition = _active_contact_pose()
	if pose == null: return
	authority.publish_contact_intent(_player, {"kind": "ai", "flight": ball.flight_id, "observed_flight": _observed_flight_id,
		"execution_token": _execution_commit_token, "execution_active": _execution_commit_active, "execution_flight": _execution_commit_flight, "charge_time": ai_charge_time, "observation_time": _observation_time,
		"deadline": _charge_contact_deadline, "deadline_flight": _charge_contact_flight, "posture": pose.posture_id,
		"selected_time": ai_selected_contact_time, "context": match_context(ball.global_position),
		"planned_shot": _planned_shot.duplicate(true) if _planned_flight == ball.flight_id else {},
		"motion_context": motion_context.duplicate(true)})

func contact_intent_is_current(intent: Dictionary, certificate: Dictionary = {}) -> bool:
	var ball = _player._get_ball_ref()
	if ball == null or not ball.is_in_play or not ai_is_charging or ai_hit_cooldown > 0.0 or not _perception_ready: return false
	if not _opponent_sample_available and not _has_latched_observed_stroke(ball):
		# No planning/publication privilege: only the selected event's already
		# sealed stroke can explain its authority-owned first floor transition.
		if not _has_latched_observed_stroke_core(ball) or _planned_bounces != 0 or intent.get("planned_shot", {}) != _planned_shot or intent.get("motion_context", {}) != motion_context: return false
		if _game_node == null or _game_node.contact_authority == null or not _game_node.contact_authority.validates_owned_first_floor_intent(_player, intent, certificate): return false
	if ball.flight_id != int(intent.get("flight", -1)) or _observed_flight_id != int(intent.get("observed_flight", -1)) or _execution_commit_token != int(intent.get("execution_token", -1)): return false
	if _execution_commit_active != bool(intent.get("execution_active", false)) or _execution_commit_flight != int(intent.get("execution_flight", -1)): return false
	if ai_charge_time != float(intent.get("charge_time", -1.0)) or _observation_time != float(intent.get("observation_time", -1.0)): return false
	if not certificate.is_empty():
		return _game_node != null and _game_node.contact_authority != null and _game_node.contact_authority.validates_intent_settlement(_player, intent, certificate)
	var coordination = _team_coordination()
	return coordination == null or coordination.may_begin_stroke(_player)

func finish_contact_intent(_intent: Dictionary) -> void:
	pass

var last_settle_decline: String = ""   # bench evidence: why the last settle returned nothing
func settle_contact_intent(intent: Dictionary, certificate: Dictionary) -> Dictionary:
	last_settle_decline = ""
	if not contact_intent_is_current(intent, certificate) or not _game_node.contact_authority.validates_settlement(_player, certificate): last_settle_decline = "not_current"; return {}
	var body = _player._get_ball_ref()
	var endpoint_pose: PostureDefinition = _player.posture.transition_pose_blend
	if endpoint_pose == null: last_settle_decline = "no_pose"; return {}
	var practice = _exchange_practice()
	if practice and practice.needs_bounce() and not body.ball_bounced_since_last_hit: return {}
	var launch: Dictionary
	var context: Dictionary = intent.context.duplicate(true)
	# The tactical target/input is frozen. Only physical origin and current
	# ordered bounce facts are supplied by the actual contact event.
	context.origin = body.global_position
	context.ball_height = body.global_position.y
	context.net_height = _Flight.net_clear_y_at(body.global_position.x)
	context.net_distance = absf(body.global_position.z)
	context.incoming_speed = body.linear_velocity.length()
	context.opening_return = not body.both_bounces_complete
	var plan: Dictionary = intent.planned_shot.duplicate(true)
	if practice:
		launch = _game_node.solve_ai_launch(body.global_position, clampf(float(intent.charge_time) / AI_CHARGE_DURATION, .05, 1.0), int(intent.posture), certificate.paddle.origin, Vector3.ZERO, 0.0, _player)
	else:
		if plan.is_empty(): plan = MatchTactics.plan(context, _tactic_rng.randf(), _tactic_rng.randf())
		if PerfToggles.shot_presolve and float(_shot_hint.get("duration", -1.0)) > 0.0 and int(_shot_hint.get("flight", -1)) == body.flight_id \
				and _shot_hint.get("key") == _shot_plan_key(plan) and Vector3(_shot_hint.origin).distance_to(body.global_position) <= SHOT_HINT_MAX_M:
			_game_node.shot_physics.duration_hint = float(_shot_hint.duration)
		_game_node.shot_physics.style_effect = _ShotStyle.effect(str(motion_context.get("style", "")))
		launch = MatchTactics.solve_plan(_game_node.shot_physics, body.global_position, context, plan)
		_game_node.shot_physics.style_effect = {}
		_game_node.shot_physics.duration_hint = -1.0
	if launch.is_empty(): last_settle_decline = "unsolved_" + str(plan.get("kind", "")); return {}
	# Contact rule (match_contact_authority.contact_launch): the planned trajectory
	# wins while the face is within tolerance; too far off is a pop-up mishit.
	launch = _game_node.contact_authority.contact_launch(_player, certificate, launch, "authored")
	if launch.is_empty(): return {"accepted": false, "passive_fallback": true}
	var mishit: bool = bool(launch.get("mishit", false))
	var accepted: Dictionary = launch.get("motion_plan", {"kind": str(launch.get("tactic", "")), "charge": .25,
		"intent": str(launch.get("profile", {}).get("shot_intent", "AUTO")), "shot_type": str(launch.get("profile", {}).get("shot_type", "GROUNDSTROKE")), "target": launch.get("target", body.global_position), "arc": 0.0})
	motion_context = intent.motion_context.duplicate(true)
	if not _same_motion_plan(motion_context, accepted): motion_context = _capture_plan_context(body, endpoint_pose, body.global_position, 0.0, accepted)
	var timing_error: float = -maxf(float(intent.selected_time), 0.0)
	if int(intent.deadline_flight) == body.flight_id and float(intent.deadline) >= 0.0: timing_error = float(intent.observation_time) - float(intent.deadline)
	timing_error -= (1.0 - float(certificate.evidence.fraction)) * float(certificate.control_seconds)
	if not practice and not mishit and _game_node.has_method("apply_contact_execution"):
		_commit_execution_for_motion(body)
		launch = _game_node.apply_contact_execution(_player, launch, float(motion_context.charge), timing_error, false, certificate)
		last_contact_execution = {"incoming_flight": body.flight_id, "commit_token": _execution_commit_token,
			"rng_draw_count": _game_node.shot_physics.accuracy.samples, "deadline": intent.deadline,
			"observation_time": intent.observation_time, "fraction": certificate.evidence.fraction,
			"full_delta": certificate.physical_seconds, "control_delta": certificate.control_seconds,
			"timing_error_seconds": timing_error, "profile": launch.get("profile", {}).duplicate(true)}
	if not mishit:
		launch = _game_node.contact_authority.contact_launch(_player, certificate, launch, "executed")
		if launch.is_empty(): return {"accepted": false, "passive_fallback": true}
	_player.hitting.committed_motion_context = motion_context
	MotionContext.apply_feet(_player, motion_context)
	_player.hitting.begin_settled_recovery(float(motion_context.charge), endpoint_pose)
	body.suppress_paddle_collision(_player.paddle_node)
	if _player.posture: _player.posture.notify_ball_hit()
	if launch.has("profile"):
		launch.profile = launch.profile.duplicate(true); launch.profile["motion_profile"] = motion_context.profile
		launch.profile["style"] = str(motion_context.get("style", ""))
	body.linear_velocity = launch.velocity; body.angular_velocity = launch.omega
	# Shot name for the on-court label (scripts/shot_names.gd); gameplay never reads it.
	var named_profile: Dictionary = launch.get("profile", {}).duplicate()
	named_profile["tactic"] = str(launch.get("tactic", ""))
	if launch.get("mishit", false): named_profile["mishit"] = true
	body.set_meta("shot_profile", named_profile)
	if not body.hit_by_actor(_player): return {"accepted": true, "interrupted": true}
	var event: Dictionary = body.paddle_contact_context()
	if int(certificate.epoch) != _game_node.contact_authority._interval_reset_epoch: return {"accepted": true, "interrupted": true}
	_player.set_meta("legal_net_followthrough_flight", body.flight_id)
	_player.stamina.spend_contact(str(launch.get("tactic", launch.get("profile", {}).get("shot_type", ""))), body.linear_velocity.length())
	ai_hit_cooldown = AI_HIT_COOLDOWN
	_player.hit_ball.emit(body, body.linear_velocity.normalized())
	if not body.paddle_contact_is_current(event) or int(certificate.epoch) != _game_node.contact_authority._interval_reset_epoch: return {"accepted": true, "interrupted": true}
	ai_is_charging = false; ai_charge_time = 0.0
	_charge_contact_position = Vector3.ZERO; _charge_target_position = Vector3.ZERO
	ai_ball_bounced_on_side = false; ai_state = AIState.INTERCEPT_POSITION
	last_swept_contact_evidence = certificate.evidence.duplicate(true)
	last_swept_contact_evidence["settled"] = true
	_draw_ai_trajectory(body.global_position, body.linear_velocity, body.angular_velocity)
	return {"accepted": true}

func _retire_uncommitted_unreachable_charge(ball, ordinary_offer: Dictionary) -> bool:
	var _pt := Time.get_ticks_usec()
	var _pr = _perf_retire_uncommitted_unreachable_charge(ball, ordinary_offer)
	PerfMonitor.record("ai.retire_uncommitted_unreachable_charge", Time.get_ticks_usec() - _pt)
	return _pr

func _perf_retire_uncommitted_unreachable_charge(ball, ordinary_offer: Dictionary) -> bool:
	# A fresh failed prediction can retire an uncommitted charge, without
	# canceling the previous accepted contact's still-continuous recovery.
	# The predicted timestamp is never treated as a physical contact cutoff.
	if ball == null or not ball.is_in_play or not ai_is_charging: return false
	if not _perception_ready or not _opponent_sample_available or _observed_flight_id != ball.flight_id or _charge_contact_flight != ball.flight_id: return false
	if _execution_commit_active or not _planned_shot.is_empty() or not motion_context.is_empty(): return false
	if not ordinary_offer.has("observed_at") or float(ordinary_offer.observed_at) != _observation_time: return false
	var offer_time: float = float(ordinary_offer.get("time", 0.0))
	if not is_finite(offer_time) or bool(ordinary_offer.get("reachable", true)) or offer_time >= 0.0: return false
	cancel_execution_commit()
	ai_is_charging = false
	ai_charge_time = 0.0
	ai_state = AIState.INTERCEPT_POSITION
	_charge_contact_position = Vector3.ZERO
	_charge_target_position = Vector3.ZERO
	_charge_reach_pose = null
	_planned_flight = -1
	_planned_bounces = -1
	_planned_contact_grip = null
	ai_selected_contact_reachable = false
	ai_selected_contact_time = -1.0
	# Do not clear the just-refreshed movement plan, support clocks, incoming
	# pose, live recovery, contact sweep or any passive collision geometry.
	return true

func _charge_reentry_blocked_by_recovery_offer(ball) -> bool:
	# A queued, uncommitted charge must not immediately re-arm from proximity
	# while the old physical recovery owns the rig and the current offer failed.
	# Real overlapping/paddle-sweep contact and already committed strokes keep
	# their existing paths. A new reachable observation admits charge normally.
	if ai_is_charging or ball == null or not ball.is_in_play or _player == null or _player.hitting == null: return false
	if _player.hitting._live_swing_presentation.is_empty(): return false
	if not _perception_ready or not _opponent_sample_available or _observed_flight_id != ball.flight_id: return false
	if _execution_commit_active or not _planned_shot.is_empty() or not motion_context.is_empty(): return false
	if not _movement_plan.has("observed_at"): return false
	var observed_at: float = float(_movement_plan.observed_at)
	var offer_time: float = float(_movement_plan.get("time", 0.0))
	return is_finite(observed_at) and observed_at >= 0.0 and observed_at <= _observation_time \
		and is_finite(offer_time) and offer_time < 0.0 and not bool(_movement_plan.get("reachable", true))
