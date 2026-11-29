class_name PlayerLegIK extends Node



const _PostureSkeletonApplier = preload("res://scripts/posture_skeleton_applier.gd")
const BodyPose = preload("res://scripts/stroke_body_pose.gd")
const Dimensions = preload("res://scripts/player_body_dimensions.gd")
const MotionState = preload("res://scripts/footwork_motion_state.gd")
const ShotFootwork = preload("res://scripts/shot_footwork_profile.gd")
const DrivePreparation = preload("res://scripts/drive_preparation_state.gd")
const FootPitchGrounding = preload("res://scripts/foot_pitch_grounding.gd")
const SplitTiming = preload("res://scripts/split_step_timing.gd")
const BackhandReach = preload("res://scripts/backhand_reach_profile.gd")
const WideBackhandReach = preload("res://scripts/wide_backhand_reach_profile.gd")
const LiveArmReach = preload("res://scripts/live_transition_arm_reach.gd")
const COURT_FLOOR_Y: = PickleballConstants.FLOOR_Y
const HIP_HEIGHT: = Dimensions.HIP_HEIGHT
const THIGH_LENGTH: = Dimensions.THIGH_LENGTH
const SHIN_LENGTH: = Dimensions.SHIN_LENGTH
const STRIDE_LEN_WALK: = 0.24
const STRIDE_LEN_RUN: = 0.4
const MAX_STEP_DISTANCE: = 0.8
const STEP_DURATION_WALK: = 0.3
const STEP_DURATION_RUN: = 0.14
const STANCE_STEP_DURATION: = 0.18
const STEP_LIFT_HEIGHT: = 0.035
const STEP_RUN_LIFT_HEIGHT: = 0.065
const RUN_ENTER_SPEED: = 1.65
const RUN_EXIT_SPEED: = 1.35
const RUN_CONTACT_TRAVEL: = 0.64
const RUN_SETTLE_DURATION: = 0.14
const RUN_SWING_GROUND_MATCH := 0.0   # 0: plain smoothstep swing (as before); 1: lift-off and landing fully match the ground speed
const RUN_PLANT_AFTER_SWING := true   # false: a lifted foot may be re-planted mid-swing (as before)
const STANCE_STEP_LIFT: = 0.035
const FOOT_UNLOCK_RADIUS: = 0.35
const MIN_FOOT_SEPARATION: = 0.18
const STANCE_REPLANT_DISTANCE: = 0.04
const TELEPORT_DISTANCE: = 0.85
## Between points (the ball is dead and the walk is not gameplay): a planted foot may trail the
## body by this much before it must step. In a rally the run cycle allows 0.5 m; on the walk back
## that left a foot 0.6 m behind and the hips sank onto it ("it left the feet behind", user,
## 2026-11-26). 0.36 m is about where a walker's back foot leaves the ground.
const DEAD_BALL_LEASH := 0.36
const RALLY_LEASH := 0.5
const MAX_SUBSTEP: = 1.0 / 120.0
const ANKLE_HEIGHT: = COURT_FLOOR_Y + 0.04
const SUPPORT_READY_SPEED: = 0.18
const SUPPORT_READY_POSITION_TOLERANCE: = 0.065
const SUPPORT_READY_YAW_TOLERANCE: = 10.0


var right_step_origin: = Vector3.ZERO
var right_step_target: = Vector3.ZERO
var left_step_origin: = Vector3.ZERO
var left_step_target: = Vector3.ZERO
var right_step_t: = 1.0
var left_step_t: = 1.0
var step_foot: = 0
var gait_arc_length: = 0.0
var double_support_timer: = 0.0
var dist_since_last_step: = 0.0
var right_foot_locked: = false
var left_foot_locked: = false
var right_foot_lock_pos: = Vector3.ZERO
var left_foot_lock_pos: = Vector3.ZERO
var right_foot_smooth: = Vector3.ZERO
var left_foot_smooth: = Vector3.ZERO
var right_foot_was_swing: = false
var left_foot_was_swing: = false
var feet_initialized: = false
var hip_shift: = 0.0
var hip_shift_applied: = Vector3.ZERO
var _live_stance_initialized: = false
var _live_step_side: = 0
var _live_step_progress: = 1.0
var _live_step_origin: = Vector3.ZERO
var _live_step_target: = Vector3.ZERO

var _player
var _last_body_position: = Vector3.ZERO
var _blocked_time: = 0.0
var _moving: = false
var _active_side: = -1
var _step_elapsed: = 0.0
var _step_duration: = STANCE_STEP_DURATION
var _step_lift: = STANCE_STEP_LIFT
var _step_velocity: = Vector3.ZERO
var _travel_velocity: = Vector3.ZERO
var _run_active: = false
var _run_phase: = 0.0
var _run_stopping: = false
var _run_stop_elapsed: = 0.0
var _run_stop_duration := RUN_SETTLE_DURATION
var _run_forward := Vector3.FORWARD
var _turn_cadence_remaining := 0.0
var _crossover_entry_side := -1
var crossover_entry_count := 0
var _run_origins: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _run_swing_starts: Array[float] = [0.0, 0.0]
var _run_previous_phases: Array[float] = [0.0, 0.0]
var _run_early_liftoff: Array[bool] = [false, false]
var _run_stop_targets: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _right_yaw: = 0.0
var _left_yaw: = 0.0


var right_contact_serial: = 0
var left_contact_serial: = 0
var _yaw_from: Array[float] = [0.0, 0.0]
var _yaw_target: Array[float] = [0.0, 0.0]
# Captured knee headings exclude authored toe-out, already present in poles.
var _knee_yaw: Array[float] = [0.0, 0.0]
var _knee_yaw_from: Array[float] = [0.0, 0.0]
var _knee_yaw_target: Array[float] = [0.0, 0.0]
var _heading_forward: = Vector3.FORWARD
var _landing_forward: = Vector3.FORWARD
var _ready_facing_deg := 0.0
var _retreat_distance := 0.0
var _heading_angle := 0.0
var _body_turn_reference_deg := 0.0
var _route_distance := 0.0
var _route_direction := Vector3.ZERO
var drive_preparation := DrivePreparation.new()
var _drive_lifecycle := "invalid"
var _split_pose_active := false
var _split_support_released := false
var _split_ground_feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _split_body_offset := 0.0
var _split_body_applied := false
var _split_ankle_pitch := 0.0
var applied_foot_pitch_deg: Array[float] = [0.0, 0.0]
var _pitch_reported: Array[bool] = [false, false]
var _pitch_requested: Array[float] = [0.0, 0.0]
var _pitch_procedural: Array[float] = [0.0, 0.0]
var _pitch_limited: Array[bool] = [false, false]
var _pitch_grounded: Array[bool] = [true, true]
var motion_state := MotionState.new()
var _shot_context: Dictionary = {}
var locomotion_state := "ready"
# A planted knee may oppose a modest athletic hip opening, never a half turn.
const MAX_SUPPORT_TURN_DEGREES := 42.0
var locomotion_phase := "ready"
var locomotion_gait := "stance"
const LATERAL_SHUFFLE_DISTANCE := 0.48
## Fast side shuffle (the running foot cycle while the state is lateral_shuffle): each foot lands
## this far out on its own side, and is on the ground for a shorter stretch at a quicker beat, so
## the trailing foot closes toward the lead foot but never reaches or passes it. Before, both feet
## landed 0.13 m either side of the body and travelled 0.55 m on the ground: they crossed by 0.27 m.
## Prep steps (charged footwork "adjust": the last 0.3 m to the hitting spot): quick, small
## stutter steps to set the spacing, instead of two slow ones.
const STUTTER_STRIDE := 0.15
const STUTTER_TIME := 0.10
const STUTTER_LIFT := 0.022
const SHUFFLE_HALF_WIDTH := 0.26
const SHUFFLE_CONTACT_TRAVEL := 0.30
const SHUFFLE_CADENCE := 1.65
const LATERAL_RUN_DISTANCE := 1.20
const TURN_RATE := 300.0
var locomotion_hip_yaw_deg := 0.0
var locomotion_body_weight := 1.0
var locomotion_mode: = "stance"
var _heading_def
var _locomotion_body_applied: = false
var _airborne: = false
const AIR_LEGS_FULL_HEIGHT := 0.12   # jump height (m) at which authored air legs are fully applied
var _air_time: = 0.0
var _air_right_offset: = Vector3.ZERO
var _air_left_offset: = Vector3.ZERO
var _landing_remaining: = 0.0
const LANDING_DURATION: = 0.24

func _ready() -> void :
	_player = get_parent() as CharacterBody3D

func _stance_targets(def, base: Vector3, authored: bool = false) -> Array[Vector3]:
	# Foot placement is independent of body translation and rotation.
	# Only explicit stance/foot edits or locomotion author new contacts.
	base += drive_preparation.offset if drive_preparation.active() else BodyPose.foot_position_offset(_player, def)
	var fh: Vector3 = _player._get_forehand_axis()
	var fwd: Vector3 = _player._get_forward_axis()
	if not authored and absf(_ready_facing_deg) > 0.001:
		fh = fh.rotated(Vector3.UP, -deg_to_rad(_ready_facing_deg))
		fwd = fwd.rotated(Vector3.UP, -deg_to_rad(_ready_facing_deg))
	var targets: Array[Vector3] = []
	for i: int in 2:
		var side: int = 1 - 2 * i
		var right: bool = side == 1
		var foot: Vector3 = base + fh * side * 0.27
		if (drive_preparation.state == "setup" or drive_preparation.state == "hold"):
			var local: Vector3 = drive_preparation.profile.right if right else drive_preparation.profile.left
			# The authored profile already describes court-space foot placement;
			# do not rotate it a second time by its body/hip setup heading.
			foot = base + _player._get_forehand_axis() * local.x + _player._get_forward_axis() * local.z
		elif drive_preparation.state == "recover":
			var ready = PostureLibrary.instance().get_def(20)
			var lead: bool = (right and ready.lead_foot == 0) or (not right and ready.lead_foot == 1)
			foot = base + fh * side * ready.stance_width * 0.5 + fwd * (ready.front_foot_forward if lead else ready.back_foot_back)
			foot += _PostureSkeletonApplier.stance_offset(ready.right_foot_offset if right else ready.left_foot_offset, fh, fwd)
		elif def != null:
			var lead: bool = (right and def.lead_foot == 0) or ( not right and def.lead_foot == 1)
			var forward: float = def.front_foot_forward if lead else def.back_foot_back
			var offset: Vector3 = def.right_foot_offset if right else def.left_foot_offset
			foot = base + fh * side * def.stance_width * 0.5 + fwd * forward + _PostureSkeletonApplier.stance_offset(offset, fh, fwd)


		if not authored:
			foot.y = maxf(ANKLE_HEIGHT, foot.y)
			var lateral: float = (foot - base).dot(fh) * side
			if lateral < MIN_FOOT_SEPARATION * 0.5:
				foot += fh * side * (MIN_FOOT_SEPARATION * 0.5 - lateral)
		targets.append(foot)
	return targets

func _landing_yaw(side: int) -> float:
	var authored: float = 0.0
	if (drive_preparation.state == "setup" or drive_preparation.state == "hold"):
		authored = float(drive_preparation.profile.right_yaw if side == 0 else drive_preparation.profile.left_yaw) - drive_preparation.facing_deg
	elif drive_preparation.state == "recover":
		var ready = PostureLibrary.instance().get_def(20)
		authored = ready.right_foot_yaw_deg if side == 0 else ready.left_foot_yaw_deg
	elif _heading_def != null:
		# Legacy rotated guards authored their gaze yaw into both toes. Strip
		# that visual-only yaw; it is not permission to move a planted foot.
		authored = (_heading_def.right_foot_yaw_deg if side == 0 else _heading_def.left_foot_yaw_deg) - float(_heading_def.get_meta("ready_facing_yaw_deg", 0.0))
	return atan2( - _landing_forward.x, - _landing_forward.z) - deg_to_rad(authored)

func _start_yaw_swing(side: int) -> void :
	_yaw_from[side] = _right_yaw if side == 0 else _left_yaw
	_yaw_target[side] = _landing_yaw(side)
	_knee_yaw_from[side] = _knee_yaw[side]
	_knee_yaw_target[side] = atan2(-_landing_forward.x,-_landing_forward.z)

func _swing_yaw(side: int, progress: float) -> void :
	# Re-aim only the airborne shoe. A wall reversal or braking turn can change
	# intent before touchdown; keeping the old captured target leaves a newly
	# planted knee facing the previous route for an entire extra step.
	_yaw_target[side] = _landing_yaw(side)
	_knee_yaw_target[side] = atan2(-_landing_forward.x, -_landing_forward.z)
	var angle: float = lerp_angle(_yaw_from[side],_yaw_target[side],smoothstep(0.0,1.0,progress))
	_knee_yaw[side] = lerp_angle(_knee_yaw_from[side],_knee_yaw_target[side],smoothstep(0.0,1.0,progress))
	if side == 0: _right_yaw = angle
	else: _left_yaw = angle

func _plant_yaw(side: int) -> void :
	_swing_yaw(side, 1.0)
	if side == 0: right_contact_serial += 1
	else: left_contact_serial += 1


func _charged_footwork():
	if _player == null or not "posture" in _player or _player.posture == null: return null
	if not "human_contact" in _player.posture or _player.posture.human_contact == null: return null
	var contact = _player.posture.human_contact
	return contact.footwork if "footwork" in contact else null



## Context from the committed tactical shot. It never changes player axes,
## root position, authored assets, contact legality, or limb limits.
func set_shot_context(context: Dictionary) -> void:
	_shot_context = context.duplicate(true)

func clear_shot_context() -> void:
	_shot_context.clear()

func shot_context() -> Dictionary:
	var result: Dictionary = _shot_context.duplicate()
	var charged = _charged_footwork()
	if charged != null and "active" in charged and charged.active and charged.has_method("motion_context"):
		result.merge(charged.motion_context(), true)
	elif "posture" in _player and _player.posture != null:
		var human = _player.posture.human_contact if "human_contact" in _player.posture else null
		if human != null and "contact" in human and "anticipated_contact" in human:
			var selected: Dictionary = human.contact if not human.contact.is_empty() else human.anticipated_contact
			result.merge(ShotFootwork.context_from(selected), true)
			if not selected.is_empty(): result["time_to_contact"] = selected.get("time", INF)
	if _player.has_method("_get_ball_ref"):
		var ball = _player._get_ball_ref()
		if ball != null:
			if result.has("flight_id") and int(result.flight_id) != ball.flight_id:
				result.erase("lob_retrieval"); result.erase("time_to_contact")
			result["flight_id"] = ball.flight_id
			if not ball.is_in_play or ball.last_hit_by == _player.player_num:
				result["lob_retrieval"] = false
	return result

func is_support_ready(side: int) -> bool:
	if side < 0 or side > 1 or not feet_initialized: return false
	if _airborne or _landing_remaining > 0.0 or _active_side >= 0 or _run_active or _run_stopping: return false
	if Vector2(_player.current_velocity.x, _player.current_velocity.z).length() > SUPPORT_READY_SPEED: return false
	var locked: bool = right_foot_locked if side == 0 else left_foot_locked
	var foot: Vector3 = right_foot_smooth if side == 0 else left_foot_smooth
	if not locked or absf(foot.y - ANKLE_HEIGHT) > 0.005: return false
	var yaw: float = _right_yaw if side == 0 else _left_yaw
	if absf(angle_difference(yaw, _landing_yaw(side))) > deg_to_rad(SUPPORT_READY_YAW_TOLERANCE): return false
	if absf(_player._get_forward_axis().rotated(Vector3.UP, -deg_to_rad(_ready_facing_deg)).signed_angle_to(_heading_forward, Vector3.UP)) > deg_to_rad(SUPPORT_READY_YAW_TOLERANCE): return false
	var base: = Vector3(_player.global_position.x, ANKLE_HEIGHT, _player.global_position.z)
	var targets: Array[Vector3] = _stance_targets(_heading_def, base)
	if foot.distance_to(targets[side]) > SUPPORT_READY_POSITION_TOLERANCE: return false


	var other: int = 1 - side
	var other_foot: Vector3 = right_foot_smooth if other == 0 else left_foot_smooth
	var other_locked: bool = right_foot_locked if other == 0 else left_foot_locked
	var other_yaw: float = _right_yaw if other == 0 else _left_yaw
	return other_locked and other_foot.distance_to(targets[other]) <= SUPPORT_READY_POSITION_TOLERANCE and absf(angle_difference(other_yaw, _landing_yaw(other))) <= deg_to_rad(SUPPORT_READY_YAW_TOLERANCE)

func _ready_facing_for(_def) -> float:
	var owner = _player._between_point_owner()
	if owner != null and owner.has_method("ready_facing_for_actor"): return owner.ready_facing_for_actor(_player)
	return drive_preparation.facing_deg if drive_preparation.active() else 0.0

var _updating := false
var _split_sample_ready := false
var _split_sample: Dictionary = {}
func _split_step_sample() -> Dictionary:
	# Perf: sampled once per leg update (was up to 3 dictionaries); a split-step
	# cancel inside the update clears it (_cancel_split_step).
	if _split_sample_ready: return _split_sample
	_split_sample = _read_split_step_sample()
	_split_sample_ready = _updating
	return _split_sample

func _read_split_step_sample() -> Dictionary:
	if "pose_controller" not in _player or _player.pose_controller == null or "split_step" not in _player.pose_controller: return {}
	var split = _player.pose_controller.split_step
	return split.sample() if split != null else {}

func _cancel_split_step(reason: String) -> void:
	_player.pose_controller.split_step.cancel(reason)
	_split_sample_ready = false

func _split_hard_interrupted() -> bool:
	if _motion_context() == "pickup": return true
	if "posture" in _player and _player.posture != null:
		if _player.posture.editor_preview_mode: return true
		var human = _player.posture.human_contact if "human_contact" in _player.posture else null
		if human != null:
			if human.phase in [0, 1, 2, 3]: return true
			var preparation: Dictionary = human.preparation_contact()
			if not preparation.is_empty() and float(preparation.get("time", INF)) <= SplitTiming.CONTACT_GUARD: return true
	if "hitting" in _player and _player.hitting != null:
		if _player.hitting.serving_visual_active or _player.hitting.is_in_follow_through: return true
	if "is_jumping" in _player and _player.is_jumping: return true
	if "pose_controller" in _player and _player.pose_controller != null and "split_observer" in _player.pose_controller:
		var context: Dictionary = _player.pose_controller.split_observer.last_context
		if bool(context.get("own_stroke", false)) or float(context.get("time_to_contact", INF)) <= SplitTiming.CONTACT_GUARD: return true
	if _player.has_method("_get_ball_ref"):
		var ball = _player._get_ball_ref()
		if ball == null: return true
		if not ball.is_in_play:
			var game = _player.get_parent()
			var receiving: bool = game != null and "game_serve" in game and game.game_serve != null and game.game_serve.is_release_pending() and game.serving_team != _player.player_num
			if not receiving: return true
	return false

func _finish_split_pose() -> void:
	if not _split_pose_active: return
	right_foot_smooth = _split_ground_feet[0]; left_foot_smooth = _split_ground_feet[1]
	if _split_support_released:
		# A new landing contact, never a dragged continuation of the old plant.
		right_contact_serial += 1; left_contact_serial += 1
	right_foot_lock_pos = right_foot_smooth; left_foot_lock_pos = left_foot_smooth
	right_foot_locked = true; left_foot_locked = true
	right_step_t = 1.0; left_step_t = 1.0
	_split_pose_active = false; _split_support_released = false; _split_body_offset = 0.0; _split_ankle_pitch = 0.0

func _apply_split_step(sample: Dictionary, delta: float, base: Vector3, velocity: Vector3, def) -> bool:
	var phase: String = str(sample.get("phase", "ready"))
	var can_present: bool = sample.get("active", false) and phase in ["split_load", "split_unweight", "split_land"]
	can_present = can_present and not _split_hard_interrupted()
	can_present = can_present and velocity.length() <= MotionState.IDLE_SPEED and not drive_preparation.active() and _motion_context() != "pickup"
	can_present = can_present and not ("hitting" in _player and _player.hitting != null and (_player.hitting.serving_visual_active or _player.hitting.is_in_follow_through))
	can_present = can_present and not ("is_jumping" in _player and _player.is_jumping)
	if not can_present:
		_finish_split_pose(); return false
	if not _split_pose_active:
		if _active_side >= 0 or _run_active or not right_foot_locked or not left_foot_locked: return false
		_split_ground_feet = [right_foot_smooth, left_foot_smooth]
		_split_pose_active = true; _split_support_released = false
	var lift: float = clampf(float(sample.get("foot_lift", 0.0)), 0.0, 0.025)
	right_foot_smooth = _split_ground_feet[0] + Vector3.UP * lift
	left_foot_smooth = _split_ground_feet[1] + Vector3.UP * lift
	if lift > 0.00001:
		_split_support_released = true
		right_foot_locked = false; left_foot_locked = false
		right_step_t = 0.5; left_step_t = 0.5
	elif _split_support_released:
		right_contact_serial += 1; left_contact_serial += 1
		_split_support_released = false
		right_foot_locked = true; left_foot_locked = true
		right_foot_lock_pos = right_foot_smooth; left_foot_lock_pos = left_foot_smooth
		right_step_t = 1.0; left_step_t = 1.0
	_split_body_offset = clampf(float(sample.get("body_lift", 0.0)), 0.0, 0.025) - clampf(float(sample.get("crouch", 0.0)), 0.0, 0.028)
	_split_ankle_pitch = clampf(float(sample.get("ankle_pitch_deg", 0.0)), 0.0, 12.0) if lift > 0.00001 else 0.0
	_update_heading(delta, Vector3.ZERO, 0.0)
	locomotion_state = phase; locomotion_phase = "split"; locomotion_gait = "stance"
	_last_body_position = base
	right_foot_was_swing = lift > 0.00001; left_foot_was_swing = right_foot_was_swing
	_solve_legs(delta, def)
	return true

# Perf: the drive-preparation input is written to these fields (was a new
# Dictionary per tick). _dp_candidate is empty unless a setup candidate is valid.
var _dp_lifecycle := "reset"
var _dp_authored := false
var _dp_candidate: Dictionary = {}
var _dp_no_candidate: Dictionary = {}
var _dp_ai_candidate: Dictionary = {}
func _drive_preparation_input() -> void:
	_dp_lifecycle = "reset"; _dp_authored = false; _dp_candidate = _dp_no_candidate
	if _motion_context() == "pickup" or not _player.has_method("_get_ball_ref"): return
	if "is_jumping" in _player and _player.is_jumping: return
	var split := _split_step_sample()
	if split.get("active", false):
		var phase: String = str(split.get("phase", ""))
		if phase == "split_load" or phase == "split_unweight" or phase == "split_land" and float(split.get("crouch", 0.0)) > 0.00001:
			_dp_lifecycle = "pause"; return
	if "posture" not in _player or _player.posture == null or _player.posture.editor_preview_mode: return
	if "hitting" in _player and _player.hitting != null and _player.hitting.serving_visual_active: return
	var ball = _player._get_ball_ref()
	if ball == null:
		_dp_lifecycle = "invalid"; return
	var human = _player.posture.human_contact if "human_contact" in _player.posture else null
	var candidate: Dictionary = _dp_no_candidate
	var lifecycle := "receive"
	var authored := false
	if human != null:
		authored = _player.hitting.charge_visual_active or human.phase >= 0
		if human._charge_cancel_recovering: lifecycle = "cancel"
		elif human.phase == 2 or human.phase == 3: lifecycle = "finish"
		elif human.phase == 4: lifecycle = "recover"
		elif human.phase == 1: lifecycle = "swing"
		if lifecycle == "receive": candidate = human.preparation_contact()
	elif "is_ai" in _player and _player.is_ai and "ai_brain" in _player and _player.ai_brain != null:
		var brain = _player.ai_brain
		authored = _player.hitting.charge_visual_active or _player.hitting.is_in_follow_through
		if _player.hitting.is_in_follow_through: lifecycle = "finish"
		elif brain.ai_selected_contact_reachable:
			var pose = brain.ai_reach_pose if brain.ai_reach_pose != null else PostureLibrary.instance().get_def(brain.ai_desired_posture)
			# Reused each tick (read only below); same four keys every time.
			_dp_ai_candidate["def"] = pose
			_dp_ai_candidate["point"] = brain.ai_predicted_contact_position
			_dp_ai_candidate["time"] = brain.ai_selected_contact_time
			_dp_ai_candidate["bounces"] = 0
			candidate = _dp_ai_candidate
	if lifecycle != "finish" and lifecycle != "recover" and (not ball.is_in_play or ball.last_hit_by == _player.player_num or ball.bounces_since_last_hit >= 2): lifecycle = "invalid"
	if lifecycle == "receive" and not candidate.is_empty():
		var def = candidate.get("def")
		var point: Vector3 = candidate.get("point", Vector3.INF)
		var valid: bool = def != null and def.family in [0, 1] and not candidate.get("directional_only", false) and point.is_finite()
		valid = valid and ball.bounces_since_last_hit + int(candidate.get("bounces", 0)) > 0
		# Central/overhead/volley preparations use compact Ready rather than
		# switching setup sides whenever the prediction crosses the midline.
		valid = valid and absf((point - _player.global_position).dot(_player._get_forehand_axis())) >= 0.18
		valid = valid and point.y - COURT_FLOOR_Y >= 0.30 and point.y - COURT_FLOOR_Y <= 1.50
		if valid and drive_preparation.state == "idle":
			valid = preload("res://scripts/incoming_contact_planner.gd").point_fits(_player, def, point)
		if valid:
			var profile: Dictionary = drive_preparation.profile
			if drive_preparation.state == "idle":
				var preparation_pose = preload("res://scripts/stroke_swing_path.gd").sample(def, 0.0)
				profile = DrivePreparation.profile_from(preparation_pose)
			_dp_lifecycle = lifecycle; _dp_authored = authored
			_dp_candidate = {"flight": ball.flight_id, "family": def.family, "time": candidate.get("time", 0.0), "profile": profile, "offset": BodyPose.foot_position_offset(_player, _heading_def)}
			return
	_dp_lifecycle = lifecycle; _dp_authored = authored

func _update_drive_preparation(delta: float, velocity: Vector3) -> void:
	_drive_preparation_input()
	_drive_lifecycle = _dp_lifecycle
	var was_active := drive_preparation.active()
	drive_preparation.update(delta, _dp_candidate, _drive_lifecycle, velocity.length() > MotionState.IDLE_SPEED, _dp_authored)
	if not was_active and drive_preparation.state == "setup" and _split_step_sample().get("active", false):
		_cancel_split_step("selected stance setup after grounded landing")

var _motion_context_ready := false
var _motion_context_value := "rally"
func _motion_context() -> String:
	# Perf: read once per leg update (up to 4 callers per update); see update_leg_ik.
	if _motion_context_ready: return _motion_context_value
	_motion_context_value = _read_motion_context()
	_motion_context_ready = _updating
	return _motion_context_value

func _read_motion_context() -> String:
	# The dead-ball walk: the game's between-point walk, or your own stick while the ball is dead
	# (player.gd dead_ball_walk). The body turns to where it is going instead of backpedalling.
	if _player.has_method("dead_ball_walk") and _player.dead_ball_walk():
		return "pickup"
	if _player.has_method("_between_point_owner") and _player._between_point_owner() != null:
		return "pickup"
	if _player.has_method("get_parent"):
		var game = _player.get_parent()
		if game != null and "practice_launcher" in game and game.practice_launcher != null and game.practice_launcher.is_wall():
			return "wall"
	return "rally"

func _ball_is_behind() -> bool:
	if not _player.has_method("_get_ball_ref"): return false
	var ball = _player._get_ball_ref()
	return ball != null and ball.is_in_play and (ball.global_position - _player.global_position).dot(_player._get_forward_axis()) < -0.40

func _support_limited_heading(desired: float) -> float:
	if not feet_initialized or _airborne: return desired
	var court: Vector3 = _player._get_forward_axis()
	var limit := deg_to_rad(MAX_SUPPORT_TURN_DEGREES)
	var lower := -INF
	var upper := INF
	for side: int in 2:
		if not (right_foot_locked if side == 0 else left_foot_locked): continue
		var knee_forward := Vector3.FORWARD.rotated(Vector3.UP, _knee_yaw[side])
		var support: float = court.signed_angle_to(knee_forward, Vector3.UP)
		support = _heading_angle + angle_difference(_heading_angle, support)
		lower = maxf(lower, support - limit)
		upper = minf(upper, support + limit)
	# Normally contact frames overlap. A previously airborne opposite foot can
	# land during a reversal; move towards their midpoint rather than snapping.
	if lower > upper: return (lower + upper) * 0.5
	return clampf(desired, lower, upper)

var _heading_inputs_ready := false
var _heading_charged_phase := "idle"
var _heading_motion_context := "rally"
var _heading_ball_behind := false
var _heading_shot_context: Dictionary = {}
func _update_heading(delta: float, velocity: Vector3, traveled: float) -> void:
	var court: Vector3 = _player._get_forward_axis()
	var speed := velocity.length()
	# Perf: the charged phase, ball side and shot context cannot change while the
	# legs sub-step one update, so they are read once per update (were per sub-step).
	if not _heading_inputs_ready:
		var charged = _charged_footwork()
		_heading_charged_phase = charged.state if charged != null else "idle"
		_heading_motion_context = _motion_context()
		_heading_ball_behind = _ball_is_behind()
		_heading_shot_context = shot_context()
		_heading_inputs_ready = _updating
	var ready_angle := -deg_to_rad(_ready_facing_deg)
	var unsettled := _run_active or _active_side >= 0 or absf(angle_difference(_heading_angle, ready_angle)) > deg_to_rad(2.0)
	var spot: Vector3 = _move_spot()
	motion_state.spot_offset = spot - _player.global_position if spot.is_finite() else Vector3.INF
	motion_state.spot_offset.y = 0.0 if spot.is_finite() else INF
	motion_state.contact_in = _contact_in()
	motion_state.update(delta, velocity, traveled, court.rotated(Vector3.UP, ready_angle), _heading_motion_context, _heading_charged_phase, _heading_ball_behind, unsettled, _heading_shot_context)
	locomotion_state = motion_state.state
	locomotion_phase = motion_state.phase
	locomotion_gait = motion_state.gait
	if PerfToggles.ai_stutter and _player.is_ai and locomotion_phase == "travel" and speed > 0.3 and speed < RUN_ENTER_SPEED and spot.is_finite() \
			and motion_state.contact_in < STUTTER_ETA and motion_state.spot_offset.length() < STUTTER_DISTANCE:
		locomotion_phase = "adjust"   # the last bit to the spot: quick small steps
	if drive_preparation.active() and speed <= SUPPORT_READY_SPEED:
		locomotion_state = "drive_" + drive_preparation.state + "_" + drive_preparation.stance_kind
		locomotion_phase = "plant_load" if (drive_preparation.state == "setup" or drive_preparation.state == "hold") else "recover"
	locomotion_mode = locomotion_state
	_route_distance = motion_state.route_distance
	_route_direction = motion_state.route_direction
	# Keep the body in its locomotion frame until recovery steps finish. Fading
	# it early turns the hips to court while the soles still face the old route.
	var motion_owned := speed > 0.10 or unsettled or drive_preparation.body_alignment_active
	locomotion_body_weight = move_toward(locomotion_body_weight, 1.0 if motion_owned else 0.0, (4.0 if motion_owned else 1.0) * delta)
	var desired: float = _heading_angle + angle_difference(_heading_angle, motion_state.desired_heading + ready_angle)
	# At an exact half turn the shortest-arc tie must unwind the opening,
	# rather than continuing into an unnecessary complete spin.
	if motion_state.lob_active and motion_state.lob_replant and absf(_heading_angle - ready_angle) <= PI + 0.01:
		desired = ready_angle
	var landing_angle: float = _heading_angle + clampf(angle_difference(_heading_angle, desired), -deg_to_rad(MAX_SUPPORT_TURN_DEGREES), deg_to_rad(MAX_SUPPORT_TURN_DEGREES))
	_landing_forward = court.rotated(Vector3.UP, landing_angle)
	desired = _support_limited_heading(desired)
	_heading_angle = move_toward(_heading_angle, desired, deg_to_rad(TURN_RATE) * delta)
	_heading_forward = court.rotated(Vector3.UP, _heading_angle)
	locomotion_hip_yaw_deg = -rad_to_deg(_heading_angle)
	var authored: float = _heading_def.body_yaw_deg + _heading_def.hip_yaw_deg if _heading_def != null else 0.0
	var difference: float = wrapf(locomotion_hip_yaw_deg - authored, -180.0, 180.0)
	if BodyPose.locomotion_weight(_player, _heading_def) >= .999:
		_body_turn_reference_deg = difference
	else:
		_body_turn_reference_deg += wrapf(difference - _body_turn_reference_deg, -180.0, 180.0)

func _reset_feet(targets: Array[Vector3], reset_heading: bool = true) -> void :
	if reset_heading:
		motion_state.reset()
		locomotion_state = "ready"
		_heading_angle = -deg_to_rad(_ready_facing_deg)
		_heading_forward = _player._get_forward_axis().rotated(Vector3.UP, _heading_angle)
		_landing_forward = _heading_forward
		_body_turn_reference_deg = 0.0
		_route_distance = 0.0
		_route_direction = Vector3.ZERO
		_retreat_distance = 0.0
		locomotion_hip_yaw_deg = _ready_facing_deg
		locomotion_body_weight = 0.0
		for side: int in 2:
			_yaw_from[side] = _landing_yaw(side); _yaw_target[side] = _yaw_from[side]
			_knee_yaw_from[side] = atan2(-_heading_forward.x,-_heading_forward.z)
			_knee_yaw_target[side] = _knee_yaw_from[side]
			_plant_yaw(side)
	right_foot_smooth = targets[0]
	left_foot_smooth = targets[1]
	right_step_origin = targets[0]
	left_step_origin = targets[1]
	right_step_target = targets[0]
	left_step_target = targets[1]
	right_step_t = 1.0
	left_step_t = 1.0
	right_foot_lock_pos = targets[0]
	left_foot_lock_pos = targets[1]
	right_foot_locked = targets[0].y <= ANKLE_HEIGHT + .00001
	left_foot_locked = targets[1].y <= ANKLE_HEIGHT + .00001
	right_foot_was_swing = false
	left_foot_was_swing = false
	feet_initialized = true
	_active_side = -1
	_step_elapsed = 0.0
	_live_step_progress = 1.0
	_live_stance_initialized = false
	_moving = false
	_blocked_time = 0.0
	_travel_velocity = Vector3.ZERO
	_run_active = false
	_run_stopping = false
	_crossover_entry_side = -1
	_turn_cadence_remaining = 0.0
	step_foot = 0
	gait_arc_length = 0.0
	dist_since_last_step = 0.0
	double_support_timer = 0.0
	hip_shift = 0.0
	hip_shift_applied = Vector3.ZERO



## Plant a ready stance facing the current ready direction at once (no stepping
## turn). Change of ends: a player reaching their new spot faces the net immediately.
func face_ready_now(def: PostureDefinition) -> void:
	if def == null: def = _heading_def
	if def == null: return
	_ready_facing_deg = _ready_facing_for(def)
	var base: = Vector3(_player.global_position.x, ANKLE_HEIGHT, _player.global_position.z)
	_reset_feet(_stance_targets(def, base))
	_last_body_position = base
	# Feet face the new direction too, or the legs step around to turn them.
	_right_yaw = _landing_yaw(0); _left_yaw = _landing_yaw(1)

func initialize_serve_stance(def: PostureDefinition) -> void :
	clear_shot_context()
	_finish_split_pose()
	drive_preparation.reset()
	_heading_def = def
	_ready_facing_deg = 0.0
	var base: = Vector3(_player.global_position.x, ANKLE_HEIGHT, _player.global_position.z)
	_reset_feet(_stance_targets(def, base))
	_last_body_position = base
	_solve_legs(0.0, def)
	if _player.has_method("reset_support_clock"): _player.reset_support_clock()

func _separate_target(target: Vector3, side: int, moving_axis: Vector3 = Vector3.ZERO) -> Vector3:
	var fh: Vector3 = _player._get_forehand_axis().rotated(Vector3.UP, -deg_to_rad(_ready_facing_deg)) if moving_axis.length_squared() < 0.5 else moving_axis
	var sign_side: float = 1.0 if side == 0 else -1.0
	var support: Vector3 = left_foot_smooth if side == 0 else right_foot_smooth
	var gap: float = (target - support).dot(fh) * sign_side
	if gap < MIN_FOOT_SEPARATION:
		target += fh * sign_side * (MIN_FOOT_SEPARATION - gap)
	target.y = ANKLE_HEIGHT
	return target

## Feet stay out of the kitchen while the body is out of it and not on its way in: paced steps
## land further ahead of the body than the old short ones, and a foot over the line is a fault on
## a volley (first bench: 2 of 5 points ended on kitchen foot faults; none before).
const KITCHEN_FOOT_CLEAR := 0.17   # m from the kitchen line to the ankle (half a shoe is 0.13)
const KITCHEN_ENTRY_TIME := 0.25   # s: a body that will be inside the kitchen by then is going in
## ...and never up to the net: a braking step, a lunge step or a long paced step toward the net
## could put a shoe into it (bench motions1: one net_touch point; none before).
const NET_FOOT_CLEAR := 0.35   # m from the net to the ankle
func _keep_out_of_kitchen(target: Vector3) -> Vector3:
	if not PerfToggles.feet_stay_planted: return target
	var line: float = PickleballConstants.NON_VOLLEY_ZONE
	var body_z: float = _player.global_position.z
	var side_of_net: float = signf(body_z)
	if side_of_net != 0.0 and target.z * side_of_net < NET_FOOT_CLEAR and absf(body_z) >= NET_FOOT_CLEAR:
		PerfMonitor.record("leg.net_keep_off", 0)   # count: step landings held back from the net
		target.z = side_of_net * NET_FOOT_CLEAR
	if side_of_net == 0.0 or absf(body_z) < line: return target
	if absf(body_z + _player.current_velocity.z * KITCHEN_ENTRY_TIME) < line: return target
	if target.z * side_of_net < line + KITCHEN_FOOT_CLEAR:
		PerfMonitor.record("leg.kitchen_keep_out", 0)   # count: step landings held back from the kitchen line
		target.z = side_of_net * (line + KITCHEN_FOOT_CLEAR)
	return target

## Time to this player's own contact, s (INF: none coming): the AI's chosen contact, or your held shot's.
## Bench only (tools/footwork_course.gd): a contact to come, without a ball. Seconds to it
## (-1: none, the game's own) and where it will be met (INF: none).
var bench_contact_in := -1.0
var bench_contact_point := Vector3.INF
func _contact_in() -> float:
	if bench_contact_in >= 0.0: return bench_contact_in
	var pc = _player.get("pose_controller")
	if pc == null or pc.get("split_observer") == null: return INF
	var eta: float = float(pc.split_observer.last_context.get("time_to_contact", INF))
	return eta if eta >= 0.0 else INF

## Feet set by contact (PerfToggles.feet_set_contact; docs/FOOTWORK_RESEARCH.md: the hit comes
## off a planted outside foot). Audit before: one foot in the air at 65% (normal) to 89% (low)
## of AI hits, lifted 0.20 s before contact and landed 0.17 s after. Inside PLANT_WINDOW of the
## player's own contact a step in the air lands PLANT_BEFORE ahead of it, and a nearly standing
## player starts no step that cannot. The steps left over play after the hit (the follow-through).
const PLANT_WINDOW := 0.40      # s before contact
const PLANT_BEFORE := 0.06      # s: both feet down this long before contact
const PLANT_MIN_STEP := 0.07    # s: the shortest step worth starting
const PLANT_HURRY_MIN := 0.03   # s: the soonest a foot in the air is put down
const PLANT_MAX_SPEED := 0.5    # m/s: faster than this the feet must keep stepping
var _plant_tick := -10          # last tick a step was held back or put down early for a contact

## Lunge step (PerfToggles.lunge_step): the AI's contact is wide of the body or well in front, and
## the player is nearly standing: the outside foot (the ball's side) steps toward it before the
## hit, the other foot is the anchor; after the hit it steps back (lunge return, dink step-in
## and step-out). The gameplay body stays up; the cards draw the lunge (card_motion_layer.gd).
## Timing and size (user, 2026-11-29: "lunge step looks weird"): the foot went out 28 cm 0.4 s
## before the hit, waited, and snapped back the tick after it, while the drawn hips slid 30 cm
## over it (the knee folded out past the foot). Now it steps LUNGE_WINDOW before the hit, up to
## LUNGE_SIDE_MAX, and stays out LUNGE_HOLD after it.
const LUNGE_WINDOW := 0.34      # s before contact: the step starts (it lands about 0.2 s before the hit)
const LUNGE_HOLD := 0.28        # s after the hit the foot stays out
const LUNGE_MAX_SPEED := 0.8    # m/s
const LUNGE_SIDE_FROM := 0.65   # m the contact is aside of the body: the step starts (a normal swing meets the ball about 0.6 m out)
const LUNGE_SIDE_MAX := 0.40    # m the outside foot steps out at most
const LUNGE_FWD_FROM := 0.60    # m the contact is in front of the body
const LUNGE_FWD_MAX := 0.20     # m the foot steps in at most
var lunge_step_side := 0        # +1: the right foot is out, -1: the left, 0: none
var _lunge_hold := 0.0
var _lunge_foot := 0
var _lunge_out := 0.0
var _lunge_ahead := 0.0
var _lunge_tick := -10
var _lunge_was := false

## Braking step (PerfToggles.braking_step): stopping hard from a run, the running feet land
## BRAKE_AHEAD further in front of the body (a stop step lands about 0.3 m per m/s ahead).
const BRAKE_DECEL := Vector2(5.0, 12.0)   # m/s2 slow-down: braking starts / is full
const BRAKE_AHEAD := 0.16
var braking := 0.0

## Serve step-through (PerfToggles.serve_step_through): once the serve is hit, the back foot
## steps SERVE_STEP_PAST beyond the front foot, holds SERVE_STEP_HOLD, then the feet recover.
const SERVE_STEP_PAST := 0.28
const SERVE_STEP_TIME := 0.30
const SERVE_STEP_HOLD := 0.60
var _was_serving := false
var _serve_step_pending := 0.0
var _serve_hold := 0.0

## AI stutter steps (PerfToggles.ai_stutter): the last STUTTER_DISTANCE to the AI's spot, with a
## hit coming inside STUTTER_ETA, is stepped as quick small adjustment steps (STUTTER_*).
const STUTTER_DISTANCE := 0.30
const STUTTER_ETA := 1.2

## What the footwork is doing this tick, for the bench trace: p feet held / put down for a
## contact, l lunge step out, b braking, s serve step-through.
func foot_flags() -> String:
	var flags := ""
	if Engine.get_physics_frames() - _plant_tick <= 1: flags += "p"
	if lunge_step_side != 0: flags += "l"
	if braking > 0.3: flags += "b"
	if _serve_hold > 0.0: flags += "s"
	return flags

func _try_serve_step(delta: float) -> void:
	_serve_step_pending -= delta
	if _active_side >= 0 or not (right_foot_locked and left_foot_locked): return
	var ball = _player._get_ball_ref() if _player.has_method("_get_ball_ref") else null
	if ball == null or not ball.is_in_play or not "last_hit_actor_id" in ball or int(ball.last_hit_actor_id) != int(_player.get_actor_id()): return
	_serve_step_pending = 0.0
	var forward: Vector3 = _player._get_forward_axis()
	var feet: Array[Vector3] = [right_foot_smooth, left_foot_smooth]
	var rear: int = 0 if feet[0].dot(forward) <= feet[1].dot(forward) else 1
	var target: Vector3 = feet[rear] + forward * ((feet[1 - rear] - feet[rear]).dot(forward) + SERVE_STEP_PAST)
	PerfMonitor.record("leg.serve_step", 0)   # count: serve step-throughs
	_begin_step(rear, target, SERVE_STEP_TIME, 0.05, Vector3.ZERO)
	if _active_side == rear:
		_live_stance_initialized = true
		_serve_hold = SERVE_STEP_HOLD

## A travelling step keeps up with the body (feet stay planted). A paced step is timed and aimed
## for the speed at its start; when the body then speeds up (the AI at 9 m/s2, a drop step at up
## to 3.3 m/s), the foot in the air hung back for its 0.33 s while the planted one was left 0.7 m
## behind, and the body sank to reach both: hips 108 -> 54 cm on an AI retreat (footwork course;
## "the drop step looks bad"). Each tick the step in the air is re-aimed to land where the body
## will be, and put down sooner when the planted foot is about to pass STEP_LEASH behind.
const STEP_LEASH := 0.36        # m behind the body (along the travel): the planted foot must be free to step
const STEP_HURRY_MIN := 0.03    # s
var _step_rel := Vector3.ZERO   # the landing place from the body's place at landing, as the step was aimed
func _keep_step_in_reach(velocity: Vector3) -> void:
	if not PerfToggles.feet_stay_planted or _active_side < 0 or _step_velocity.length() < 0.2 or _dead_ball_walk(): return
	var speed: float = velocity.length()
	var rest: float = _step_duration - _step_elapsed
	if speed < 0.3 or rest <= 0.02 or _step_elapsed <= 0.0: return
	var done: float = _step_elapsed / _step_duration
	var s: float = smoothstep(0.0, 1.0, done)
	if s > 0.85: return   # nearly down
	var base := Vector3(_player.global_position.x, ANKLE_HEIGHT, _player.global_position.z)
	var way: Vector3 = velocity / speed
	var other: int = 1 - _active_side
	var allow: float = rest
	if right_foot_locked if other == 0 else left_foot_locked:
		var planted: Vector3 = right_foot_smooth if other == 0 else left_foot_smooth
		allow = clampf((STEP_LEASH - (base - planted).dot(way)) / speed, STEP_HURRY_MIN, rest)
	var target: Vector3 = _keep_out_of_kitchen(base + velocity * allow + _step_rel)
	target.y = _live_step_target.y
	if allow >= rest - 0.004 and target.distance_to(_live_step_target) < 0.02: return
	var foot: Vector3 = right_foot_smooth if _active_side == 0 else left_foot_smooth
	foot.y = _live_step_origin.lerp(_live_step_target, s).y
	_live_step_origin = (foot - target * s) / (1.0 - s)   # the path still passes where the foot is now
	_live_step_target = target
	if _active_side == 0:
		right_step_origin = _live_step_origin; right_step_target = target
	else:
		left_step_origin = _live_step_origin; left_step_target = target
	if allow < rest - 0.004:
		_step_duration = allow / (1.0 - done)
		_step_elapsed = done * _step_duration
		PerfMonitor.record("leg.step_hurry", int(rest * 1000.0))   # count + ms that were left

func _begin_step(side: int, target: Vector3, duration: float, lift: float, velocity: Vector3) -> void :
	var plant_cap := INF
	if PerfToggles.feet_set_contact and not _dead_ball_walk():
		var eta: float = _contact_in()
		if eta <= PLANT_WINDOW and Vector2(_player.current_velocity.x, _player.current_velocity.z).length() < PLANT_MAX_SPEED:
			plant_cap = eta - PLANT_BEFORE
			_plant_tick = Engine.get_physics_frames()
			if plant_cap < PLANT_MIN_STEP:
				PerfMonitor.record("leg.plant_hold", 0)   # count: steps held back until after the hit
				return
			duration = minf(duration, plant_cap)
	_side_lead_dir = Vector3.ZERO
	_start_yaw_swing(side)
	_active_side = side
	_step_elapsed = 0.0
	_step_duration = maxf(duration, 0.025)
	var charged = _charged_footwork()
	if velocity.length_squared() <= 0.01 and (charged == null or charged.state == "idle"):
		var turn := maxf(absf(angle_difference(_yaw_from[side], _yaw_target[side])), absf(angle_difference(_knee_yaw_from[side], _knee_yaw_target[side])))
		_step_duration = maxf(_step_duration, 1.5 * turn / deg_to_rad(TURN_RATE))
	_step_duration = minf(_step_duration, plant_cap)   # a turning step too lands before the contact
	_step_lift = lift
	_step_velocity = velocity
	_live_step_side = side
	_live_step_progress = 0.0
	_live_step_origin = right_foot_smooth if side == 0 else left_foot_smooth
	var moving_axis: = Vector3( - _heading_forward.z, 0, _heading_forward.x) if velocity.length_squared() > 0.01 else Vector3.ZERO
	_live_step_target = _keep_out_of_kitchen(_separate_target(target, side, moving_axis))
	_step_rel = _live_step_target - (Vector3(_player.global_position.x, ANKLE_HEIGHT, _player.global_position.z) + velocity * _step_duration)
	if side == 0:
		right_step_origin = _live_step_origin
		right_step_target = _live_step_target
		right_step_t = 0.0
		right_foot_locked = false
	else:
		left_step_origin = _live_step_origin
		left_step_target = _live_step_target
		left_step_t = 0.0
		left_foot_locked = false
	step_foot = 1 - side
	dist_since_last_step = 0.0

func _advance_step(delta: float) -> void :
	if _active_side < 0: return
	if PerfToggles.feet_set_contact and _step_elapsed > 0.0:
		# A step in the air lands before the contact: same place on its path, the rest quicker.
		var eta: float = _contact_in()
		var allow: float = maxf(eta - PLANT_BEFORE, PLANT_HURRY_MIN)
		if eta <= PLANT_WINDOW and _step_duration - _step_elapsed > allow and not _dead_ball_walk():
			var done: float = clampf(_step_elapsed / _step_duration, 0.0, 0.95)
			_step_duration = allow / (1.0 - done)
			_step_elapsed = done * _step_duration
			_plant_tick = Engine.get_physics_frames()
			PerfMonitor.record("leg.plant_hurry", 0)   # count: steps put down early for a contact
	_step_elapsed = minf(_step_elapsed + delta, _step_duration)
	var progress: float = _step_elapsed / _step_duration
	_live_step_progress = progress
	_swing_yaw(_active_side, progress)
	var foot: Vector3 = _live_step_origin.lerp(_live_step_target, smoothstep(0.0, 1.0, progress))
	foot.y = maxf(ANKLE_HEIGHT, foot.y + sin(PI * progress) * _step_lift)
	# Turning recovery steps must clear the other planted shoe as well.
	foot = _clear_running_shoe(foot, _active_side, Vector3( - _heading_forward.z, 0, _heading_forward.x))
	if _active_side == 0:
		right_foot_smooth = foot
		right_step_t = progress
	else:
		left_foot_smooth = foot
		left_step_t = progress
	if progress >= 1.0:
		_plant_yaw(_active_side)
		if _active_side == 0:
			right_foot_smooth = _live_step_target
			right_foot_lock_pos = _live_step_target
			right_foot_locked = _live_step_target.y <= ANKLE_HEIGHT + .00001
		else:
			left_foot_smooth = _live_step_target
			left_foot_lock_pos = _live_step_target
			left_foot_locked = _live_step_target.y <= ANKLE_HEIGHT + .00001
		_active_side = -1

## The between-point walk (fetching, walking back, carrying the ball): the ball is dead, so foot
## timing here is not gameplay.
func _dead_ball_walk() -> bool:
	return _player.has_method("dead_ball_walk") and _player.dead_ball_walk()

## A stroke pose is on show (a swing, or an AI's wind-up held while it sets up): its keys carry
## their own feet (Wind-up stance, then Contact stance). Travelling steps below running speed
## and the stop out of a run land in that stance, so the feet arrive where the pose puts them
## instead of in the plain shuffle stance. Measured before: feet within 8 cm of the Wind-up
## stance in 20 of 111 strokes (tools/windup_feet_probe.gd).
var _stroke_def = null
var _stroke_offsets: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

func _note_stroke_def(def_override) -> void:
	lunge_step_side = 0
	_note_stroke_stance(def_override)
	if _lunge_was and lunge_step_side == 0: side_lunge = 0.0   # the lunge is over: the foot steps back as a plain step
	_lunge_was = lunge_step_side != 0

func _note_stroke_stance(def_override) -> void:
	_stroke_def = null
	if def_override == null or not PerfToggles.stroke_stance_steps or _player.posture.editor_preview_mode: return
	if drive_preparation.active() or _dead_ball_walk(): return
	var charged = _charged_footwork()
	if charged != null and charged.state != "idle" and not PerfToggles.stroke_human_steps: return   # your held shot: the charged footwork moves the body, the feet still plant into the pose's stance
	_stroke_def = def_override
	# The pose on show carries the stroke's own feet: an AI holds its Wind-up key from about
	# 0.45 s before the hit until the forward swing, so that stance is what the feet plant into.
	var shown: Array[Vector3] = _flat_offsets(def_override)
	# The stance eases in over about 0.2 s as the pose settles (it deepens with the wind-up).
	# Feet that step to where it is now land behind it and must step again: aim where it is
	# heading instead, by the time one step takes (capped).
	var tick: int = Engine.get_physics_frames()
	for side: int in 2:
		var lead := Vector3.ZERO
		if PerfToggles.stroke_anchor_steps and tick - _stroke_seen_tick <= 2 and tick > _stroke_seen_tick:
			var per_second: Vector3 = (shown[side] - _stroke_shown[side]) * float(Engine.physics_ticks_per_second) / float(tick - _stroke_seen_tick)
			lead = (per_second * STROKE_DRIFT_LEAD).limit_length(STROKE_DRIFT_MAX)
		_stroke_offsets[side] = shown[side] + lead
	_note_lunge_step()
	if tick != _stroke_seen_tick:
		_stroke_shown = shown
		_stroke_seen_tick = tick

func _note_lunge_step() -> void:
	lunge_step_side = 0
	if not (PerfToggles.lunge_step and _player.is_ai and _stroke_def != null):
		_lunge_hold = 0.0
		return
	var fh := Vector3(-_heading_forward.z, 0.0, _heading_forward.x)
	var brain = _player.get("ai_brain")
	var eta: float = _contact_in()
	var staged: bool = bench_contact_point.is_finite()
	var wanted: bool = false
	if brain != null and eta <= LUNGE_WINDOW and (staged or bool(brain.ai_selected_contact_reachable)) and Vector2(_player.current_velocity.x, _player.current_velocity.z).length() < LUNGE_MAX_SPEED:
		var to_ball: Vector3 = (bench_contact_point if staged else brain.ai_predicted_contact_position) - _player.global_position
		var aside: float = to_ball.dot(fh)
		var out: float = clampf(absf(aside) - LUNGE_SIDE_FROM, 0.0, LUNGE_SIDE_MAX)
		var ahead: float = clampf(to_ball.dot(_heading_forward) - LUNGE_FWD_FROM, 0.0, LUNGE_FWD_MAX)
		if out > 0.06 or ahead > 0.06:
			wanted = true
			if _lunge_hold <= 0.0:   # the step is aimed once; it does not chase small changes of the prediction
				_lunge_foot = 0 if aside >= 0.0 else 1
				_lunge_out = signf(aside) * out
				_lunge_ahead = ahead
			_lunge_hold = LUNGE_HOLD
	# After the hit the foot stays out for LUNGE_HOLD (the weight is on it), then steps back.
	var tick: int = Engine.get_physics_frames()
	if not wanted and _lunge_hold > 0.0 and tick != _lunge_tick: _lunge_hold -= 1.0 / float(Engine.physics_ticks_per_second)
	_lunge_tick = tick
	if wanted or _lunge_hold > 0.0:
		_stroke_offsets[_lunge_foot] += fh * _lunge_out + _heading_forward * _lunge_ahead
		lunge_step_side = 1 if _lunge_foot == 0 else -1
		if absf(_lunge_out) > 0.06:   # drawn as a lunge: the gameplay body stays up, the cards sit low over the wide feet
			side_stride_recent = 1.0
			side_lunge = 1.0
			side_burst = 0.0

const STROKE_DRIFT_LEAD := 0.15      # s the feet aim ahead of a stance that is still easing in
const STROKE_DRIFT_MAX := 0.10       # m
var _stroke_shown: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _stroke_seen_tick := -10

const STROKE_STEP_TIME := 0.13       # s: longest step while planting into a stroke stance
const STROKE_STEP_TIME_MIN := 0.07   # s: shortest (a small correction is a quick one)
const STROKE_STEP_SPEED := 2.4       # m/s a planting foot travels: the step lasts as long as its distance needs
const STROKE_STEP_GAP := 0.07        # m: a foot this far off its stroke stance steps at once
const STROKE_ANCHOR_REACH := 0.16    # m: a planted foot within this of its place is good enough to build the stance around
const STROKE_ANCHOR_SPEED := 3.0     # m/s at which the anchor no longer applies
const STROKE_STRIDE_MAX := 2.6       # m/s: below this, travelling strides land in the stroke stance's shape
const STROKE_STOP_LEAD := 0.6        # share of the run-stop time the body is expected to keep travelling

## Which foot plants next into the stroke stance, and where. Adaptive, cheapest plan first:
##  - both feet in place: nothing ([]).
##  - one foot planted near its place (within STROKE_ANCHOR_REACH): it is the anchor and stays
##    down; the other foot catches up to it, landing where the stance puts it relative to the
##    anchor. One step makes the stance (it may sit a few cm off centre under the body).
##  - stance shape already right around the anchor: nothing, even if the pair is a little off centre.
##  - both feet far: the farther foot goes first, to its exact place; the next call anchors on it.
## Returns [side, target] or [].
func _stroke_pick(ahead: Vector3, velocity: Vector3 = Vector3.ZERO) -> Array:
	var feet: Array[Vector3] = [right_foot_smooth, left_foot_smooth]
	var offsets: Array[Vector3] = [_stroke_offsets[0] + _side_stretch(velocity, 0, _stroke_offsets[0]), _stroke_offsets[1] + _side_stretch(velocity, 1, _stroke_offsets[1])]
	var gap: float = STROKE_STEP_GAP + SIDE_STRETCH_GAP * _side_stretch_amount(velocity)
	var err: Array[float] = [0.0, 0.0]
	for side: int in 2:
		err[side] = Vector2(feet[side].x - ahead.x - offsets[side].x, feet[side].z - ahead.z - offsets[side].z).length()
	var far: int = 0 if err[0] >= err[1] else 1
	var near: int = 1 - far
	if err[far] <= gap: return []
	var target: Vector3 = ahead + offsets[far]
	# The anchor only works near standing: at speed a planted foot is being left behind, and a
	# stance built around it would land behind the body. Its reach shrinks to nothing by 1.5 m/s.
	var travel: float = Vector2(_player.current_velocity.x, _player.current_velocity.z).length()
	var reach: float = STROKE_ANCHOR_REACH * clampf(1.0 - travel / STROKE_ANCHOR_SPEED, 0.0, 1.0)
	if PerfToggles.stroke_anchor_steps and err[near] <= reach:
		var shaped: Vector3 = feet[near] + offsets[far] - offsets[near]
		if Vector2(feet[far].x - shaped.x, feet[far].z - shaped.z).length() <= gap: return []
		target = shaped
	target.y = ANKLE_HEIGHT
	return [far, _separate_target(target, far)]

func _stroke_step_time(side: int, target: Vector3) -> float:
	var from: Vector3 = right_foot_smooth if side == 0 else left_foot_smooth
	return clampf(Vector2(from.x - target.x, from.z - target.z).length() / STROKE_STEP_SPEED, STROKE_STEP_TIME_MIN, STROKE_STEP_TIME)

## Side stretch: travelling sideways, the lead foot lands further out toward where the body is
## going and the trail foot is left further behind (it drags, then pushes off and closes), so the
## feet spread wider the farther the player still has to go sideways (user's call, 2026-11-29): a
## long move stays wide until near its spot, then the feet close into the stance they plant for
## the hit. The distance is to the AI's move target, or to your held shot's footwork spot; a plain
## joystick move has no spot, so there the sideways speed stands for it (a farther spot is run to
## faster). Kitchen side moves at 1-2 m/s: feet 0.57 m apart before (at any speed), 0.73 m with
## the speed rule.
const SIDE_STRETCH_START := 0.45   # m/s sideways: no stretch below (speed rule)
const SIDE_STRETCH_FULL := 1.6     # m/s sideways: full stretch (speed rule)
const SIDE_STRETCH_NEAR := 0.05    # m sideways still to go: no stretch this close to the spot
const SIDE_STRETCH_FAR := 0.5      # m sideways still to go: full stretch
const SIDE_STRETCH_MOVING := 0.35  # m/s sideways: distance rule fully on (none when standing)
const SIDE_STRETCH_LEAD := 0.16    # m further out the lead foot lands, at full stretch
const SIDE_STRETCH_TRAIL := 0.04   # m further behind the trail foot stays
const SIDE_STRETCH_GAP := 0.05     # m added to the stroke-stride step gap: a planted foot drags longer, then takes a bigger step
## Share of the stretch in the fast shuffle cycle (2+ m/s): its planted foot already travels 0.3 m
## under the body, so the full stretch put the trail foot past the leg's reach (it slid).
const SIDE_STRETCH_RUN := 0.65
## Leg reach (0.84 m legs, hips about 0.75 m over the ankles): a foot landing much more than
## about 0.5 m out from the body centre is past what the leg reaches, and the planted foot is
## dragged along the floor. A stretched landing goes no further out than this.
const SIDE_STRETCH_LAND := 0.55    # m: farthest out from the body centre a stretched foot lands

## 0..1: how much side stretch this travel asks for.
func _side_stretch_amount(velocity: Vector3) -> float:
	if not PerfToggles.side_stretch or _dead_ball_walk(): return 0.0
	var fh := Vector3(-_heading_forward.z, 0.0, _heading_forward.x)
	var lateral: float = velocity.dot(fh)
	var spot: Vector3 = _move_spot() if PerfToggles.side_stretch_distance else Vector3.INF
	if not spot.is_finite():
		return smoothstep(SIDE_STRETCH_START, SIDE_STRETCH_FULL, absf(lateral))
	# Sideways distance still to go in the direction of travel (a spot behind: none).
	var left: float = (spot - _player.global_position).dot(fh) * signf(lateral)
	return smoothstep(SIDE_STRETCH_NEAR, SIDE_STRETCH_FAR, left) * smoothstep(0.0, SIDE_STRETCH_MOVING, absf(lateral))

## Where this player is moving to in the rally: the AI's move target, or your held shot's
## footwork spot. INF when there is none (a plain joystick move).
func _move_spot() -> Vector3:
	if _player.is_ai:
		var brain = _player.get("ai_brain")
		return brain.ai_target_position if brain != null else Vector3.INF
	var charged = _charged_footwork()
	if charged != null and charged.active and charged.plan.has("target_root"):
		return charged.plan.target_root
	return Vector3.INF

## Where the side stretch moves this foot's landing (side 0 = right foot, on +side axis).
## `landing` is the unstretched landing offset from the body: the stretch never takes the
## foot further out than SIDE_STRETCH_LAND (or where it already was).
func _side_stretch(velocity: Vector3, side: int, landing: Vector3, weight: float = 1.0) -> Vector3:
	var amount: float = _side_stretch_amount(velocity) * weight
	if amount <= 0.0: return Vector3.ZERO
	var fh := Vector3(-_heading_forward.z, 0.0, _heading_forward.x)
	var toward: float = signf(velocity.dot(fh))
	var lead: bool = (1.0 if side == 0 else -1.0) == toward
	var out: float = landing.dot(fh)
	var stretched: float = out + toward * amount * (SIDE_STRETCH_LEAD if lead else -SIDE_STRETCH_TRAIL)
	var limit: float = maxf(absf(out), SIDE_STRETCH_LAND)
	return fh * (clampf(stretched, -limit, limit) - out)

## Side strides (user's call, 2026-11-29: "long strides first, not micro steps"): a real side step.
## Before, a 0.6-1.0 m kitchen move took about 4 steps of 0.2 m (the first one 0.17 m).
## Now, once the side stretch is on (SIDE_STRIDE_MIN), the feet step like a coached shuffle:
##  1. the lead foot (on the side of travel) reaches out in one long stride, as long as the
##     sideways distance still to go asks for, never past where it stands at the spot;
##  2. the trail leg pushes and straightens while its foot stays planted; past SIDE_DRAG_MAX
##     behind the body the planted foot slides along the floor (drags) instead of stepping;
##  3. once it is SIDE_TRAIL_PUSH behind, it closes in one low, quick step to shoulder width
##     from the lead foot (never together), and the lead strides again.
## The gameplay leg meshes reach only about 0.49 m out from the body centre; the drawn legs
## reach the feet's real places by sitting the drawn body lower (card_motion_layer.gd _shuffle_low).
const SIDE_STRIDE_MIN := 0.15      # side stretch at which side strides take over the stepping
const SIDE_STRIDE_REACH := 0.55    # m the lead foot lands beyond its stance place, at full stretch
const SIDE_STRIDE_CATCH := 0.05    # m: the lead strides again once the body is this close to its stance place under it
const SIDE_TRAIL_PUSH := 0.50      # m behind the body: the trail foot closes
const SIDE_CLOSE_WIDTH := 0.50     # m between the feet after the trail foot closes (shoulder width)
const SIDE_CLOSE_SPREAD := 0.70    # m between the feet: wider than this after a lead stride, the trail closes
                                   # (short dink moves never left it SIDE_TRAIL_PUSH behind the body)
const SIDE_DRAG_MAX := 0.68        # m behind the body: a planted trail foot slides (drags) beyond this...
const SIDE_DRAG_SPEED := 0.6       # m/s ...at most this fast (a drag, not a glide): the leg stretches meanwhile
const SIDE_DRAG_HARD := 0.77       # m behind: past this the foot keeps up with the body
## The drawn legs (0.84 m, body up to 25 cm lower: card_motion_layer.gd REACH_DROP_MAX) reach about
## 0.77 m out from the body centre: SIDE_DRAG_HARD and SIDE_STRIDE_OUT_* keep the feet inside that.
## Burst (user's call, 2026-11-29): the big stride comes when the body has to speed up, e.g. the
## push-off from a standstill; strides while already moving are shorter, strides while braking
## shorter still. The cap on how far out the lead foot lands follows the sideways acceleration.
const SIDE_STRIDE_OUT_CRUISE := 0.60  # m out from the body (when it lands) at steady speed
const SIDE_STRIDE_OUT_BURST := 0.72   # m out on a hard speed-up (the drawn legs reach about 0.77; the body can fall short of its predicted place)
const SIDE_STRIDE_OUT_BRAKE := 0.55   # m out while braking hard
const SIDE_BURST_EXTRA := 0.15        # m added to the stride's reach on a hard speed-up
const SIDE_BURST_ACCEL := Vector2(1.0, 5.0)   # m/s2 sideways speed-up: burst starts / is full
const SIDE_BRAKE_ACCEL := Vector2(1.0, 6.0)   # m/s2 sideways slow-down: brake starts / is full
const SIDE_REVERSE_BRAKE := 0.5      # brake share (SIDE_BRAKE_ACCEL) past which the trail closes without the drag delay
## Widest the feet are apart along the travel in side strides: adaptive (user's call, 2026-11-29,
## after a fixed 1.1 m then 1.25 m looked bad; then "I want wide strides that look natural"): wide
## where the move asks for it, with slower steps the wider they are (the step time follows the spread).
## Steady speed 1.10 m (1 m/s) to 1.35 m (2 m/s and over), push-off from a stop 1.45 m, braking / turning 0.90 m, a short move no wider
## than 0.65 m + the distance still to go, and 1.45 m on the last reach for a ball (AI contact
## within SIDE_REACH_WINDOW, or your held shot's lunge plan). At the limit the trail steps in at once
## (no glide to keep up).
## Even rhythm (user, 2026-11-29: "steps look jerky"): at 2 m/s the lead strode in 0.10 s, the trail
## fell 0.6-0.8 m behind and snapped in over 0.12 s (feet up to 7 m/s, 4x the body). In a shuffle the
## feet's spread swings by the body's travel over one lead + close cycle, so the step time follows the
## widest spread this moment allows and the body's speed: (widest - close width) / (2 x speed), every
## step (lead and close) alike. The trail drag eases in instead of jumping to the body's speed.
const SIDE_STRIDE_TOP := 3.0        # m/s sideways: side strides up to here, the running cycle past it...
const SIDE_STRIDE_TOP_EXIT := 3.3   # ...once striding, until here
var _side_fast := false
const SIDE_STEP_TIME := Vector2(0.12, 0.28)    # s per side step: quickest / slowest
func _side_step_time(velocity: Vector3, widest: float) -> float:
	var swing: float = maxf((widest if is_finite(widest) else SIDE_SPREAD_REACH) - _close_width(), 0.2)
	return clampf(swing / (2.0 * maxf(velocity.length(), 0.3)), SIDE_STEP_TIME.x, SIDE_STEP_TIME.y)
const SIDE_SPREAD_CRUISE := Vector2(1.10, 1.35)   # m at 1 m/s / at SIDE_SPREAD_CRUISE_SPEED and over
const SIDE_SPREAD_CRUISE_SPEED := 2.0
const SIDE_SPREAD_BURST := 1.45
const SIDE_SPREAD_BRAKE := 0.90
const SIDE_SPREAD_SHORT := 0.65
const SIDE_SPREAD_REACH := 1.45
const SIDE_REACH_WINDOW := 0.45   # s before contact: the last reach
const SIDE_REACH_LEFT := 0.30     # m still to go for the last reach to be needed
const SIDE_REVERSE_LAND := 0.40      # m out from the body: a lead stride still in the air on a hard brake lands no further
var _side_lead_dir := Vector3.ZERO   # travel direction of the lead stride in the air (ZERO: the step in the air is not one)
const SIDE_ACCEL_HALFLIFE := 0.02     # s: the measured acceleration is eased a little (read per physics tick; more lags the first stride)
var _side_accel := Vector3.ZERO       # eased body acceleration (m/s2)
var _side_prev_velocity := Vector3.ZERO
var _side_accel_tick := -10

## Eased body acceleration, measured from the velocity tick to tick.
func _note_side_accel(velocity: Vector3) -> void:
	var tick: int = Engine.get_physics_frames()
	if tick == _side_accel_tick: return
	var gap: int = tick - _side_accel_tick
	_side_accel_tick = tick
	if gap > 3:
		_side_accel = Vector3.ZERO
		_side_prev_velocity = velocity
		return
	var step: float = float(gap) / float(Engine.physics_ticks_per_second)
	var raw: Vector3 = (velocity - _side_prev_velocity) / step
	_side_prev_velocity = velocity
	_side_accel = _side_accel.lerp(raw, 1.0 - pow(0.5, step / SIDE_ACCEL_HALFLIFE))
const SIDE_STRIDE_SHARE := 0.85    # share of the travel that is sideways for side strides (diagonals keep the run steps: at 0.65 a 45 deg move strode sideways only and the planted foot was dragged back at 6-8 m/s)
const SIDE_STRIDE_FOOT_RATIO := 2.2  # a striding foot travels at least this many times the body's speed
const SIDE_STRIDE_SPEED := 3.2     # m/s the striding foot travels (sets the step time; faster made more, shorter strides)
const SIDE_STRIDE_LIFT := 0.035    # m: a side stride skims the floor
const SIDE_STRIDE_MIN_LENGTH := 0.15  # m: a lead stride shorter than this is not taken (no little re-steps)
const SIDE_STRIDE_BODY_SPEED := 1.2  # m/s the body is expected to travel during the first stride of a long move
## Trail drag (user's call, 2026-11-29: "trailing foot drag delay, intentionally dragging"): after
## the lead foot lands, the trail foot stays stretched behind for SIDE_DRAG_DELAY, then is dragged
## in along the floor (no lift) to shoulder width, instead of a quick hop step.
const SIDE_DRAG_DELAY := 0.12      # s the trail foot waits behind after the lead lands
const SIDE_CLOSE_LIFT := 0.0       # m: the close is a drag along the floor
## No limp (user, 2026-11-29: "right now it just looks like limping"): every stride was step + drag,
## the trail leg straight and its foot sliding along the floor (a clinical step-to gait). Now the
## lunge, the straight trail leg, the drag delay and the planted-foot slide belong to push-offs and
## last reaches only (side_lunge); cruising strides close with a light lifted step at once, both
## knees bent alike.
const SIDE_CLOSE_MIN := 0.30          # m: a centred close lands at least this far from the lead foot
const SIDE_CLOSE_LIFT_LIGHT := 0.03   # m: a cruising close is a quick lifted step
## 0..1: how much the last lead stride was a lunge (a hard push-off or the last reach for a ball);
## the card layer draws the straight trail leg only for it (card_motion_layer.gd _shuffle_low).
var side_lunge := 1.0
const SIDE_DRAG_CLOSE_SPEED := 2.0 # m/s the dragged foot slides in (at least SIDE_DRAG_CLOSE_RATIO x the body)
const SIDE_DRAG_CLOSE_RATIO := 1.8
var _side_clock := 0.0             # s of side striding (for the drag delay)
var _side_close_after := 0.0       # _side_clock time from which the trail foot may close
var _side_last := ""               # the last side step: "lead", "close" or "" (none yet in this move)
## 0..1: how much of a burst (hard speed-up) the last lead stride was; the card layer bends the
## lead leg more for it (card_motion_layer.gd _shuffle_low, the drawn lunge).
var side_burst := 0.0
## 0..1, 1 at each side stride and fading over 0.4 s: the card layer draws the feet where they
## really are (beyond the mesh legs' reach) while it is on.
var side_stride_recent := 0.0

## Feet stay planted (docs/FOOTWORK_RESEARCH.md; switch feet_stay_planted). A planted foot never
## slides: before it passes the end of the leg's reach, the foot in the air is put down and this
## one steps (a real step, lifted). The long push-off stride and the drawn lunge belong to two
## moments only: a full-speed flick from planted feet (the stick pushed all the way from standing),
## once, and the last reach for a ball. Every other side step is an even lead / close, feet never
## together; past SIDE_STRIDE_TOP_PLANTED the running shuffle takes over (both feet briefly in the
## air, as real side steps are at speed). Before: any speed-up of 5 m/s2 made a lunge stride of
## 0.27 s with the trail foot sliding 35 cm behind it, then a close along the floor (motion bench:
## 15% of planted-foot ticks sliding in side moves, 30-80% in quick zigzags).
const SIDE_FLICK_STILL := 0.7      # m/s: slower than this counts as standing on planted feet
const SIDE_FLICK_REST := 0.12      # s the body must have stood (a quick reversal is not a standing start)
const SIDE_FLICK_WINDOW := 0.20    # s after standing in which the first stride can be the push-off
const SIDE_FLICK_WISH := 0.80      # share of top speed asked for (the stick pushed nearly all the way)
const SIDE_PUSH_TIME := 0.18       # s the push-off stride is in the air
const SIDE_PUSH_ACCEL := 15.0      # m/s2 the body is taken to speed up during it, at least (the stick: 18)
const SIDE_PUSH_HOLD := 0.45       # s at most a push-off lasts (the stride, then the trail foot stepping in)
const SIDE_LEASH := 0.70           # m behind the body: a planted trail foot steps (the drawn legs reach about 0.77)
const SIDE_HURRY_MIN := 0.03       # s: the soonest a foot in the air is put down for the planted one
const SIDE_CLOSE_WIDTH_PLANTED := 0.32   # m between the feet after a close (about hip width: never together)
const SIDE_CLOSE_MIN_PLANTED := 0.26
const SIDE_CLOSE_LIFT_PLANTED := 0.04    # m: every close is a lifted step
const SIDE_SPREAD_CRUISE_PLANTED := Vector2(0.85, 1.05)   # m: widest the feet get at 1 m/s / at 2 m/s and over
const SIDE_STRIDE_TOP_PLANTED := Vector2(2.3, 2.6)   # m/s sideways: lead / close steps up to x (y once stepping), the running shuffle past it
const SIDE_REACH_TOP := Vector2(3.6, 3.9)   # m/s sideways: the same limits on the last reach for a ball
const SIDE_STEP_GATE := Vector2(0.35, 0.7)   # m/s sideways: lead / close stepping fades in over this
const SIDE_TOE_DRAG_FROM := 0.55   # m behind the body: on a last reach the trail toe drags in from here...
const SIDE_TOE_DRAG_SPEED := 1.0   # m/s ...at most this fast...
const SIDE_TOE_DRAG_MAX := 0.25    # m ...and this far in all (a lunge's toe drag, not a glide)
var _still_tick := -10             # last physics tick the body was standing
var _still_seen := -10
var _still_run := 0                # ticks stood in a row
var _still_rest := 0               # ticks stood before the body last moved off
var _side_push := false            # a flick's push-off (the long stride, then the trail foot's step in) is under way
var _side_push_clock := 0.0
var _side_reach := false           # the last lead stride was the last reach for a ball
var _side_toe_drag := 0.0          # m of toe drag left on this reach

func _close_width() -> float:
	return SIDE_CLOSE_WIDTH_PLANTED if PerfToggles.feet_stay_planted else SIDE_CLOSE_WIDTH

func _note_still(velocity: Vector3) -> void:
	var tick: int = Engine.get_physics_frames()
	if tick == _still_seen: return
	_still_seen = tick
	if velocity.length() < SIDE_FLICK_STILL:
		_still_run += 1
		_still_tick = tick
	else:
		if _still_run > 0: _still_rest = _still_run
		_still_run = 0

## A full-speed flick from planted feet: the first stride of this side move, both feet down, the
## body standing a moment ago, and top speed asked for that way (with a known spot: far enough away).
func _side_flick(dir: Vector3) -> bool:
	if _side_last != "" or not (right_foot_locked and left_foot_locked): return false
	var rate := float(Engine.physics_ticks_per_second)
	if float(Engine.get_physics_frames() - _still_tick) / rate > SIDE_FLICK_WINDOW: return false
	if float(_still_run if _still_run > 0 else _still_rest) / rate < SIDE_FLICK_REST: return false
	var wish: Vector3 = _player.move_wish if "move_wish" in _player else Vector3.ZERO
	if wish.dot(dir) < float(_player.move_speed) * SIDE_FLICK_WISH: return false
	var spot: Vector3 = _move_spot()
	return not spot.is_finite() or (spot - _player.global_position).dot(dir) >= SIDE_BURST_MIN_LEFT

## Step time by speed for plain and stroke-stance steps: about 3 steps a second at a walk to 5 at
## a run, instead of a foot re-stepping every 7 cm of travel (measured: 12 steps a second, 10 cm
## long, at 0.8 m/s).
const STEP_RATE := Vector2(2.6, 5.0)   # steps a second: slowest / quickest
const STEP_RATE_PER_SPEED := 0.75      # steps a second added per m/s
const STEP_RATE_FROM := 0.3            # m/s: below this the feet are settling a stance (small quick steps stay)
const STEP_LEAD := 1.4                 # a step lands this many step-times of travel ahead (1.5 = feet centred under the body mid-stance; was 1.1: feet trailing)
## Longest step: forward / backward (backward steps are shorter and quicker: backward running is
## about a quarter slower with shorter steps). A step covers twice the body's travel in its time.
const STEP_LENGTH_MAX := Vector2(0.9, 0.6)
const STEP_PERIOD_MIN := 0.12
func _step_period(velocity: Vector3) -> float:
	var speed: float = velocity.length()
	if not PerfToggles.feet_stay_planted or locomotion_phase == "adjust" or speed <= STEP_RATE_FROM or _dead_ball_walk(): return 0.0
	var period: float = 1.0 / clampf(STEP_RATE.x + STEP_RATE_PER_SPEED * speed, STEP_RATE.x, STEP_RATE.y)
	var longest: float = lerpf(STEP_LENGTH_MAX.x, STEP_LENGTH_MAX.y, clampf(-velocity.dot(_heading_forward) / speed, 0.0, 1.0))
	return maxf(minf(period, longest / (2.0 * speed)), STEP_PERIOD_MIN)

## 0..1: how strongly this move is stepped as side strides. Read off the sideways distance still
## to go alone (no speed ramp, unlike the stretch), so the first stride of a move is already a
## long one; without a known spot, the speed rule.
const SIDE_STRIDE_START_SPEED := 0.12   # m/s sideways: a move has begun
func _side_stride_amount(velocity: Vector3) -> float:
	if not PerfToggles.side_stretch or _dead_ball_walk(): return 0.0
	var fh := Vector3(-_heading_forward.z, 0.0, _heading_forward.x)
	var lateral: float = velocity.dot(fh)
	if absf(lateral) < SIDE_STRIDE_START_SPEED or absf(lateral) < velocity.length() * SIDE_STRIDE_SHARE: return 0.0
	var spot: Vector3 = _move_spot() if PerfToggles.side_stretch_distance else Vector3.INF
	if PerfToggles.crossover_long and locomotion_state == "lateral_crossover": return 0.0   # a long side move crosses over and runs
	if PerfToggles.feet_stay_planted:
		# Every side move steps lead / close (the steps are lifted and paced by the speed); a
		# push-off under way keeps it on from the first tick. Near a known spot it hands over to
		# the steps that settle the stance.
		var stepping: float = 1.0 if (_side_push or _side_flick(fh * signf(lateral))) else smoothstep(SIDE_STEP_GATE.x, SIDE_STEP_GATE.y, absf(lateral))
		if not spot.is_finite(): return stepping
		var to_go: float = (spot - _player.global_position).dot(fh) * signf(lateral)
		if to_go > SIDE_REACH_LEFT and _side_last_reach(): return 1.0
		return stepping * smoothstep(SIDE_STRETCH_NEAR, SIDE_STRETCH_FAR, to_go)
	var gate: float = _side_fast_gate(lateral, fh, spot) if PerfToggles.side_strides_fast_only else 1.0
	if gate <= 0.0: return 0.0
	# No known spot: the speed rule, or a hard sideways speed-up (a push-off from a stop is slow at first).
	if not spot.is_finite(): return gate * maxf(smoothstep(SIDE_STRETCH_START, SIDE_STRETCH_FULL, absf(lateral)), smoothstep(SIDE_BURST_ACCEL.x, SIDE_BURST_ACCEL.y, _side_accel.dot(fh) * signf(lateral)))
	return gate * smoothstep(SIDE_STRETCH_NEAR, SIDE_STRETCH_FAR, (spot - _player.global_position).dot(fh) * signf(lateral))

## Side strides (long lead stride, trail pushed / dragged) only for fast moves and wide reaches
## (user, 2026-11-29: "the trailing foot push / glide should only happen at max speed; slow moves
## walk normally"). 0..1: fast sideways speed; a hard push-off into a long move (a known spot at
## least SIDE_BURST_MIN_LEFT away); or the last reach for a ball. Slower moves keep the normal
## steps. Once striding it holds down to SIDE_FAST_KEEP, so a move does not flick between the two.
const SIDE_FAST_SPEED := Vector2(1.3, 1.9)   # m/s sideways: side strides fade in over this...
const SIDE_FAST_KEEP := Vector2(0.8, 1.3)    # ...and, once striding, out over this
const SIDE_BURST_MIN_LEFT := 1.0             # m still to go for a push-off to count as a fast move
func _side_fast_gate(lateral: float, fh: Vector3, spot: Vector3) -> float:
	var speeds: Vector2 = SIDE_FAST_KEEP if side_stride_recent > 0.5 else SIDE_FAST_SPEED
	var gate: float = smoothstep(speeds.x, speeds.y, absf(lateral))
	# A push-off counts only with a known spot far enough away: the joystick speeds up at 18-24 m/s2
	# even to a slow 1 m/s walk, so for your own moves the speed alone decides.
	var left: float = (spot - _player.global_position).dot(fh) * signf(lateral) if spot.is_finite() else -INF
	if left >= SIDE_BURST_MIN_LEFT:
		gate = maxf(gate, smoothstep(SIDE_BURST_ACCEL.x, SIDE_BURST_ACCEL.y, _side_accel.dot(fh) * signf(lateral)) * smoothstep(0.5, 0.9, absf(lateral)))
	if spot.is_finite() and left > SIDE_REACH_LEFT and _side_last_reach(): gate = 1.0
	return gate

## The next side stride: [side, target, duration, lift], or [] (none now: keep the feet planted).
func _side_stride_pick(base: Vector3, velocity: Vector3) -> Array:
	var amount: float = _side_stride_amount(velocity)
	var fh := Vector3(-_heading_forward.z, 0.0, _heading_forward.x)
	var toward: float = signf(velocity.dot(fh))
	if toward == 0.0: return []
	var dir: Vector3 = fh * toward
	var lead: int = 0 if toward > 0.0 else 1
	var trail: int = 1 - lead
	var feet: Array[Vector3] = [right_foot_smooth, left_foot_smooth]
	# Stance places (offsets from the body): the stroke pose's, or the plain shuffle stance.
	var offsets: Array[Vector3] = [fh * 0.20, -fh * 0.20]
	if _stroke_def != null: offsets = [_stroke_offsets[0], _stroke_offsets[1]]
	var planted: bool = PerfToggles.feet_stay_planted
	var close_w: float = _close_width()
	var close_min: float = SIDE_CLOSE_MIN_PLANTED if planted else SIDE_CLOSE_MIN
	if planted and not _side_push and _side_flick(dir):
		_side_push = true
		_side_push_clock = 0.0
	var trail_behind: float = (base - feet[trail]).dot(dir)
	var stance_out: float = offsets[lead].dot(dir)
	var lead_out: float = (feet[lead] - base).dot(dir)
	# One rhythm: lead stride, then the trail drag-closes, then lead again (in matches the lead had
	# strode 2.5 times per close, chaining short strides while the trail glided behind).
	#  - after a lead stride the trail closes once the drag delay is over, or at once when the body
	#    has caught up with the lead foot or the trail is about to slide;
	#  - after a close (or at the start) the lead strides once the body has caught up with it, or at
	#    once when the trail is still far behind (a close on a lead foot left behind does not count).
	var caught: bool = lead_out <= stance_out + SIDE_STRIDE_CATCH
	var close_now: bool = false
	# Quick side-to-side (user, 2026-11-29: "weird splits when I move sideways alternately"): the
	# feet were caught 1.5 m apart at the turn and held there about 0.3 s. Now a hard brake closes
	# the trail at once, and after a reversal the far foot (the old lead) closes first.
	var braking: bool = PerfToggles.side_reverse and smoothstep(SIDE_BRAKE_ACCEL.x, SIDE_BRAKE_ACCEL.y, -_side_accel.dot(dir)) > SIDE_REVERSE_BRAKE
	var widest: float = _side_spread_max(base, dir, velocity) if PerfToggles.side_spread_cap else INF
	if _side_last == "lead":
		var spread: float = (feet[lead] - feet[trail]).dot(dir)
		var at_limit: bool = spread >= widest - 0.05   # the feet are as wide as this moment allows: step in now
		close_now = (trail_behind > SIDE_TRAIL_PUSH or spread > SIDE_CLOSE_SPREAD) and (_side_clock >= _side_close_after or caught or braking or at_limit or trail_behind > (SIDE_LEASH - 0.02 if planted else SIDE_DRAG_HARD - 0.04))
		if not close_now and not caught: return []
	elif PerfToggles.side_reverse and trail_behind > SIDE_TRAIL_PUSH and lead_out >= 0.0:
		close_now = true   # feet split around the body (a reversal): the far foot closes before the lead strides
	elif not caught and trail_behind <= SIDE_TRAIL_PUSH:
		return []
	if close_now:
		_side_last = "close"
		_side_push = false
		_side_reach = false
		var close: Vector3 = feet[lead] - dir * close_w
		if PerfToggles.side_no_limp:
			# Centred: the trail lands half the close width behind where the body will be (not behind
			# the lead foot the body has already passed), never nearer the lead than SIDE_CLOSE_MIN.
			var close_eta: float = _side_step_time(velocity, widest)
			var body_then: float = maxf(velocity.dot(dir), 0.0) * close_eta
			var behind_lead: float = (feet[lead] - base).dot(dir) - (body_then - close_w * 0.5)
			close = feet[lead] - dir * clampf(behind_lead, close_min, close_w)
		var target: Vector3 = close + (offsets[trail] - dir * offsets[trail].dot(dir))   # the stance's own forward / back place
		target.y = ANKLE_HEIGHT
		var length: float = Vector2(target.x - feet[trail].x, target.z - feet[trail].z).length()
		var close_speed: float = maxf(SIDE_DRAG_CLOSE_SPEED, velocity.length() * SIDE_DRAG_CLOSE_RATIO)
		PerfMonitor.record("leg.side_close", int(length * 1000.0))   # count + drag length (mm)
		var close_time: float = _side_step_time(velocity, widest) if PerfToggles.side_even_rhythm else clampf(length / close_speed, 0.12, 0.26)
		var close_lift: float = lerpf(SIDE_CLOSE_LIFT_LIGHT, SIDE_CLOSE_LIFT, side_lunge) if PerfToggles.side_no_limp else SIDE_CLOSE_LIFT
		if planted: close_lift = SIDE_CLOSE_LIFT_PLANTED   # every close is a lifted step: no foot pulled in along the floor
		return [trail, _separate_target(target, trail), close_time, close_lift, Vector3.ZERO]
	if lead_out > stance_out + SIDE_STRIDE_CATCH: return []
	var accel: float = _side_accel.dot(dir)
	var burst: float = smoothstep(SIDE_BURST_ACCEL.x, SIDE_BURST_ACCEL.y, accel)
	# The push-off stride: only a flick's first stride (not every speed-up while already moving).
	var push: bool = planted and _side_push and _side_last == ""
	if planted:
		burst = 1.0 if push else 0.0
		if not push: _side_push = false
	var brake: float = smoothstep(SIDE_BRAKE_ACCEL.x, SIDE_BRAKE_ACCEL.y, -accel)
	var out_max: float = lerpf(lerpf(SIDE_STRIDE_OUT_CRUISE, SIDE_STRIDE_OUT_BURST, burst), SIDE_STRIDE_OUT_BRAKE, brake)
	var reach: float = stance_out + SIDE_STRIDE_REACH * amount + SIDE_BURST_EXTRA * burst * amount
	var spot: Vector3 = _move_spot() if PerfToggles.side_stretch_distance else Vector3.INF
	# Where the body will be when the foot lands (speed and speed-up over the stride's own time;
	# a move that has only just begun travels at least SIDE_STRIDE_BODY_SPEED; never past the spot).
	# Two passes: the stride's time depends on its length, which depends on where the body will be.
	var foot_speed: float = maxf(SIDE_STRIDE_SPEED, velocity.length() * SIDE_STRIDE_FOOT_RATIO)
	var time_taken: float = SIDE_PUSH_TIME if push else 0.18
	var target: Vector3
	var length: float = 0.0
	var reach_cap: float = reach
	for _pass in 2:
		# A push-off counts on the body speeding up at least SIDE_PUSH_ACCEL: on the first tick of a
		# flick from a dead stop no speed-up has been measured yet, and the stride landed 0.46 m
		# out instead of 0.7 (footwork course).
		var speed_up: float = maxf(accel, SIDE_PUSH_ACCEL) if push else maxf(accel, 0.0)
		var travel: float = maxf(velocity.dot(dir) * time_taken + 0.5 * speed_up * time_taken * time_taken, SIDE_STRIDE_BODY_SPEED * amount * time_taken)
		if spot.is_finite(): travel = clampf(travel, 0.0, maxf((spot - base).dot(dir), 0.0))
		var ahead: Vector3 = base + dir * travel + (velocity - dir * velocity.dot(dir)) * time_taken
		reach = reach_cap
		if PerfToggles.side_no_limp and absf(velocity.dot(dir)) > 0.3:
			# Centred: while one foot steps the other drifts back by the body's travel, so the spread
			# swings from the close width to close width + 2 x travel. The lead lands half of that out
			# (plus a little on a push-off), the trail as far behind: the body between its feet. It had
			# landed 0.46 m out at 2 m/s with the trail 0.78 m behind, dragged and straight: a limp.
			var travel_step: float = maxf(velocity.dot(dir), 0.0) * time_taken
			reach = (close_w + 2.0 * travel_step) * 0.5 + SIDE_BURST_EXTRA * burst * amount
		if push: reach = SIDE_STRIDE_OUT_BURST   # the long stride: as far out as the drawn legs reach
		if spot.is_finite(): reach = minf(reach, (spot - ahead).dot(dir) + stance_out)
		reach = clampf(reach, stance_out, maxf(stance_out, out_max if not PerfToggles.side_no_limp else SIDE_STRIDE_OUT_BURST))
		target = ahead + dir * reach + (offsets[lead] - dir * stance_out)
		target -= dir * maxf((target - feet[trail]).dot(dir) - widest, 0.0)   # the trail stays planted while the lead is in the air
		target.y = ANKLE_HEIGHT
		length = Vector2(target.x - feet[lead].x, target.z - feet[lead].z).length()
		time_taken = _side_step_time(velocity, widest) if PerfToggles.side_even_rhythm else clampf(length / foot_speed, 0.10, 0.22)
		if push: time_taken = SIDE_PUSH_TIME
	if length < SIDE_STRIDE_MIN_LENGTH: return []
	PerfMonitor.record("leg.side_lead_burst" if burst > 0.5 else "leg.side_lead", int(length * 1000.0))   # count + stride length (mm)
	side_lunge = 1.0
	if PerfToggles.side_no_limp:
		var reach_now: bool = spot.is_finite() and (spot - base).dot(dir) > SIDE_REACH_LEFT and _side_last_reach()
		side_lunge = 1.0 if reach_now else burst
		_side_reach = planted and reach_now
		_side_toe_drag = SIDE_TOE_DRAG_MAX if _side_reach else 0.0
	_side_close_after = _side_clock + time_taken + SIDE_DRAG_DELAY * side_lunge
	_side_last = "lead"
	side_burst = burst
	return [lead, _separate_target(target, lead), time_taken, SIDE_STRIDE_LIFT, dir]

## Widest the feet may be apart along `dir` now (see SIDE_SPREAD_*).
func _side_spread_max(base: Vector3, dir: Vector3, velocity: Vector3) -> float:
	var accel: float = _side_accel.dot(dir)
	var spread: Vector2 = SIDE_SPREAD_CRUISE_PLANTED if PerfToggles.feet_stay_planted else SIDE_SPREAD_CRUISE
	var cruise: float = lerpf(spread.x, spread.y, clampf(inverse_lerp(1.0, SIDE_SPREAD_CRUISE_SPEED, absf(velocity.dot(dir))), 0.0, 1.0))
	var burst: float = smoothstep(SIDE_BURST_ACCEL.x, SIDE_BURST_ACCEL.y, accel)
	if PerfToggles.feet_stay_planted: burst = 1.0 if _side_push else 0.0
	var widest: float = lerpf(lerpf(cruise, SIDE_SPREAD_BURST, burst), minf(cruise, SIDE_SPREAD_BRAKE), smoothstep(SIDE_BRAKE_ACCEL.x, SIDE_BRAKE_ACCEL.y, -accel))
	var spot: Vector3 = _move_spot()
	if not spot.is_finite(): return widest
	var left: float = maxf((spot - base).dot(dir), 0.0)
	if left > SIDE_REACH_LEFT and _side_last_reach(): return SIDE_SPREAD_REACH
	return minf(widest, SIDE_SPREAD_SHORT + left)

## The last reach for a ball: the AI's chosen contact is close in time, or your held shot plans a lunge.
func _side_last_reach() -> bool:
	if bench_contact_in >= 0.0: return bench_contact_in <= SIDE_REACH_WINDOW
	if _player.is_ai:
		var brain = _player.get("ai_brain")
		return brain != null and bool(brain.ai_selected_contact_reachable) and float(brain.ai_selected_contact_time) >= 0.0 and float(brain.ai_selected_contact_time) <= SIDE_REACH_WINDOW
	var charged = _charged_footwork()
	return charged != null and charged.active and bool(charged.plan.get("lunge", false))

## A lead stride in the air is re-aimed each tick so it lands no further out than the drawn legs
## reach (SIDE_DRAG_HARD) from where the body will really be by then: the stride's guess counted on
## the speed-up going on, and at the joystick's 24 m/s2 a foot landed 1.1 m out once the body hit
## its top speed (capping at the stride's own out_max instead cut the burst strides in matches).
## A hard brake (a quick reversal) lands it SIDE_REVERSE_LAND out at most, instead of 0.6-0.8 m out
## on the side the body is leaving. Only ever shorter; the foot keeps its place and lift arc (the
## step's start point moves so the path passes where the foot is now).
func _side_cut_stride(base: Vector3, velocity: Vector3) -> void:
	if not PerfToggles.side_reverse: return
	var dir: Vector3 = _side_lead_dir
	var s: float = smoothstep(0.0, 1.0, _step_elapsed / _step_duration)
	if s > 0.85: return             # nearly down
	var accel: float = _side_accel.dot(dir)
	# A push-off's first ticks: the speed-up is not measured yet (a flick from a dead stop), and
	# without it the stride was cut 0.2 m short the moment it began.
	if _side_push and PerfToggles.feet_stay_planted and _step_elapsed < 0.07: accel = maxf(accel, SIDE_PUSH_ACCEL)
	var rest: float = _step_duration - _step_elapsed
	var land: float = maxf(velocity.dot(dir), 0.0) * rest + 0.5 * maxf(accel, 0.0) * rest * rest + SIDE_DRAG_HARD
	if smoothstep(SIDE_BRAKE_ACCEL.x, SIDE_BRAKE_ACCEL.y, -accel) > SIDE_REVERSE_BRAKE: land = minf(land, SIDE_REVERSE_LAND)
	var foot: Vector3 = right_foot_smooth if _active_side == 0 else left_foot_smooth
	foot.y = _live_step_origin.lerp(_live_step_target, s).y
	var over: float = (_live_step_target - base).dot(dir) - maxf((foot - base).dot(dir), land)
	if over <= 0.01: return
	var target: Vector3 = _live_step_target - dir * over
	PerfMonitor.record("leg.side_cut", int(over * 1000.0))   # count + metres taken off the stride (mm)
	_live_step_origin = (foot - target * s) / (1.0 - s)
	_live_step_target = target
	if _active_side == 0:
		right_step_origin = _live_step_origin; right_step_target = target
	else:
		left_step_origin = _live_step_origin; left_step_target = target

func _side_set_trail(trail: int, foot: Vector3) -> void:
	if trail == 0:
		right_foot_smooth = foot; right_foot_lock_pos = foot
	else:
		left_foot_smooth = foot; left_foot_lock_pos = foot

## The planted trail foot slides (drags) along the floor rather than being left past the leg's push.
func _side_drag(base: Vector3, velocity: Vector3, dt: float) -> void:
	var fh := Vector3(-_heading_forward.z, 0.0, _heading_forward.x)
	var toward: float = signf(velocity.dot(fh))
	if toward == 0.0: return
	var dir: Vector3 = fh * toward
	var trail: int = 1 if toward > 0.0 else 0
	if trail == _active_side or not (right_foot_locked if trail == 0 else left_foot_locked): return
	var foot: Vector3 = right_foot_smooth if trail == 0 else left_foot_smooth
	var behind: float = (base - foot).dot(dir)
	if PerfToggles.feet_stay_planted:
		# A lunge's toe drag: on the last reach for a ball the trail toe is pulled in a little,
		# slowly (a bounded drag, as in a real lunge). No other planted foot slides.
		if _side_reach and _side_toe_drag > 0.0 and behind > SIDE_TOE_DRAG_FROM:
			var pull: float = minf(minf(behind - SIDE_TOE_DRAG_FROM, SIDE_TOE_DRAG_SPEED * dt), _side_toe_drag)
			_side_toe_drag -= pull
			behind -= pull
			foot += dir * pull
			_side_set_trail(trail, foot)
		# The planted foot is about to pass the leg's reach while the other is in the air: that
		# one is put down in time (same place on its path, the rest of it quicker), then this one steps.
		if _active_side >= 0:
			var speed: float = maxf(velocity.dot(dir), 0.1)
			var rest: float = _step_duration - _step_elapsed
			var allow: float = maxf((SIDE_DRAG_HARD - behind) / speed, SIDE_HURRY_MIN)
			if rest > allow and _step_elapsed > 0.0:
				var done: float = clampf(_step_elapsed / _step_duration, 0.0, 0.95)
				_step_duration = allow / (1.0 - done)
				_step_elapsed = done * _step_duration
				PerfMonitor.record("leg.side_hurry", int(rest * 1000.0))   # count + ms that were left
		elif behind > SIDE_DRAG_HARD: _side_set_trail(trail, foot + dir * (behind - SIDE_DRAG_HARD))   # safety: never past the drawn legs
		return
	if PerfToggles.side_no_limp and side_lunge < 0.5:
		# A cruising stride: the planted trail foot does not slide (the close comes first); only
		# past the drawn legs' reach does it keep up, as a safety.
		if behind > SIDE_DRAG_HARD: _side_set_trail(trail, foot + dir * (behind - SIDE_DRAG_HARD))
		return
	if behind <= SIDE_DRAG_MAX: return
	var slide: float = minf(behind - SIDE_DRAG_MAX, SIDE_DRAG_SPEED * dt)
	if PerfToggles.side_even_rhythm:
		# Eased in: from the drag speed at SIDE_DRAG_MAX to the body's own speed at SIDE_DRAG_HARD.
		var keep: float = lerpf(SIDE_DRAG_SPEED, maxf(velocity.dot(dir), SIDE_DRAG_SPEED), smoothstep(SIDE_DRAG_MAX, SIDE_DRAG_HARD, behind))
		slide = minf(behind - SIDE_DRAG_MAX, keep * dt)
		slide = maxf(slide, behind - SIDE_DRAG_HARD)   # never past the drawn legs' reach
	else:
		slide = maxf(slide, behind - SIDE_DRAG_HARD)
	foot += dir * slide
	if trail == 0:
		right_foot_smooth = foot; right_foot_lock_pos = foot
	else:
		left_foot_smooth = foot; left_foot_lock_pos = foot

## Backpedal balance (user's call, 2026-11-29): travelling backward, the feet land this much
## further back (the backward part of the velocity times this), so the body's weight sits a
## little ahead of the feet instead of behind them (motion bench: 4 cm behind the feet).
const BACKPEDAL_LEAD_TIME := 0.05   # s
## ...at most this far (user, 2026-11-29: "fast backward looks like gliding with both feet planted"):
## uncapped, 5.8 m/s put each running-cycle landing 0.61 m out, past RALLY_LEASH (0.5), so every foot
## was lifted again the moment it landed and both rode along with the body.
const BACKPEDAL_LEAD_MAX := 0.08    # m
func _back_lead(velocity: Vector3) -> Vector3:
	if not PerfToggles.backpedal_lead: return Vector3.ZERO
	var back: float = -velocity.dot(_heading_forward)
	if back <= 0.0: return Vector3.ZERO
	return -_heading_forward * minf(back * BACKPEDAL_LEAD_TIME, BACKPEDAL_LEAD_MAX)

func _flat_offsets(def) -> Array[Vector3]:
	var targets: Array[Vector3] = _stance_targets(def, Vector3(0.0, ANKLE_HEIGHT, 0.0))
	return [Vector3(targets[0].x, 0.0, targets[0].z), Vector3(targets[1].x, 0.0, targets[1].z)]

func _moving_target(base: Vector3, velocity: Vector3, side: int, duration: float) -> Vector3:
	var fh: = Vector3( - _heading_forward.z, 0, _heading_forward.x)
	var speed: float = velocity.length()
	var lead_steps: float = STEP_LEAD if _step_period(velocity) > 0.0 else 1.1
	if _stroke_def != null and speed < RUN_ENTER_SPEED:
		return _separate_target(base + velocity * duration * lead_steps + _back_lead(velocity) + _stroke_offsets[side], side)
	var ratio: float = clampf(speed / maxf(_player.move_speed, 0.1), 0.0, 1.0)


	var half_width: float = lerpf(0.15, 0.13, ratio) if locomotion_gait == "walk" else lerpf(0.20, 0.17, ratio)
	return _separate_target(base + velocity * duration * lead_steps + _back_lead(velocity) + fh * half_width * (1.0 if side == 0 else -1.0) + _side_stretch(velocity, side, fh * half_width * (1.0 if side == 0 else -1.0)), side, fh)

func _update_moving_feet(delta: float, from: Vector3, to: Vector3, velocity: Vector3) -> void :
	var speed: float = velocity.length()
	# Fast court-facing shuffles/backpedals still need the bounded contact cycle;
	# the old single-step micro-strides could exceed twenty footfalls per second.
	var athletic_cycle: bool = locomotion_phase == "travel" and locomotion_gait != "drop_step" and speed >= RUN_ENTER_SPEED
	# Stance-shaped strides: with a stroke pose on show, a player still travelling (up to
	# STROKE_STRIDE_MAX) leaves the plain run cycle. Each stride then lands where the stance
	# puts that foot under the body's next position, so the feet are already in the stance's
	# shape when the body slows, instead of running on and planting only after the stop.
	var stance_strides: bool = PerfToggles.stroke_stride_steps and _stroke_def != null and speed < STROKE_STRIDE_MAX
	if PerfToggles.crossover_long and locomotion_state == "lateral_crossover" and speed >= RUN_ENTER_SPEED: stance_strides = false
	_serve_hold = 0.0
	# Side moves keep the side strides up to SIDE_STRIDE_TOP (user, 2026-11-29: "steps look jerky"):
	# at 1.65 m/s they were handed to the running cycle, so a quick side move switched stepping
	# systems twice (speeding up, then braking). Past SIDE_STRIDE_TOP a player turns and runs.
	var side_top: Vector2 = SIDE_STRIDE_TOP_PLANTED if PerfToggles.feet_stay_planted else Vector2(SIDE_STRIDE_TOP, SIDE_STRIDE_TOP_EXIT)
	# The last reach for a ball comes out of a faster side run too: the lunge stride needs the
	# lead / close steps (footwork course: at 3 m/s the running shuffle kept the feet and no lunge showed).
	if PerfToggles.feet_stay_planted and _side_last_reach(): side_top = SIDE_REACH_TOP
	# A push-off stride in the air lands before the running cycle takes the feet over.
	var push_in_air: bool = PerfToggles.feet_stay_planted and _side_push and _active_side >= 0 and _side_lead_dir != Vector3.ZERO
	if push_in_air: stance_strides = true
	if PerfToggles.side_strides_fast and PerfToggles.side_strides and not stance_strides and locomotion_phase != "adjust" and absf(velocity.dot(Vector3(-_heading_forward.z, 0.0, _heading_forward.x))) < (side_top.y if _side_fast else side_top.x) and _side_stride_amount(velocity) >= SIDE_STRIDE_MIN:
		stance_strides = true
		_side_fast = true
	else:
		_side_fast = false
	if not stance_strides and (locomotion_gait == "jog" or locomotion_gait == "run" or locomotion_gait == "crossover" or athletic_cycle or _run_active) and speed >= (RUN_EXIT_SPEED if _run_active else RUN_ENTER_SPEED):
		if locomotion_gait == "crossover" and not _run_active:
			var outside: int = 0 if velocity.dot(_player._get_forehand_axis()) >= 0.0 else 1
			if _active_side < 0 and step_foot == outside:
				var opening_time:float=minf(.08,.24/maxf(speed,.1))
				_begin_step(outside,_moving_target(from,velocity,outside,opening_time),opening_time,.035,velocity)
			if _active_side == outside:
				_advance_step(delta)
				return
		_update_running_feet(delta, from, to, velocity)
		return
	if _run_active:
		_settle_running_feet(delta, _stroke_def if _stroke_def != null else _player.get_runtime_posture_def())
		return
	var ratio: float = clampf(speed / maxf(_player.move_speed, 0.1), 0.0, 1.0)


	var stride_budget: float = lerpf(0.20, .54 if (locomotion_gait == "shuffle" or locomotion_gait == "drop_step") else MAX_STEP_DISTANCE, ratio)
	var duration: float = minf(lerpf(STEP_DURATION_WALK, STEP_DURATION_RUN, ratio), stride_budget * 0.5 / maxf(speed, 0.1))
	if locomotion_gait == "walk": duration = clampf(.26 / maxf(speed,.35),.20,.38)
	var lateral: float = absf(velocity.normalized().dot(_player._get_forehand_axis()))
	var lift: float = lerpf(STEP_LIFT_HEIGHT, STEP_RUN_LIFT_HEIGHT, ratio) * lerpf(1.0, 0.35, lateral)
	if locomotion_gait == "walk": lift = .045
	if _stroke_def != null: duration = minf(duration, STROKE_STEP_TIME)
	if locomotion_phase == "adjust":
		stride_budget = minf(stride_budget, STUTTER_STRIDE)
		duration = minf(duration, STUTTER_TIME)
		lift = minf(lift, STUTTER_LIFT)
	# Paced steps: the step time follows the speed (fewer, longer steps), and each lands ahead of
	# the body by its own travel time.
	var period: float = _step_period(velocity)
	var lead_steps: float = 1.1
	if period > 0.0:
		duration = maxf(duration, period)
		lead_steps = STEP_LEAD
	if not _moving:
		_moving = true
		_live_stance_initialized = false
		if _active_side >= 0:
			_begin_step(_active_side, _moving_target(from, velocity, _active_side, duration), duration, lift, velocity)
		else:
			step_foot = 0 if velocity.dot(_player._get_forehand_axis()) >= 0 else 1
	elif _active_side < 0 and _travel_velocity.dot(velocity) < 0.0:


		step_foot = 0 if (right_foot_smooth - from).dot(velocity) < (left_foot_smooth - from).dot(velocity) else 1
	elif _active_side >= 0 and _step_velocity.dot(velocity) < 0.0:

		var remaining: float = clampf(_step_duration - _step_elapsed, 0.025, 0.035)
		_begin_step(_active_side, _moving_target(from, velocity, _active_side, remaining), remaining, lift * 0.5, velocity)
	_travel_velocity = velocity
	# Dead-ball walk: a planted foot that trails past the leash steps next; if the other foot is
	# still in the air, its step is cut short so this one can go.
	if _dead_ball_walk() and speed > 0.2:
		for side: int in 2:
			if side == _active_side: continue
			var trail: Vector3 = (right_foot_smooth if side == 0 else left_foot_smooth) - from
			trail.y = 0.0
			if trail.length() > DEAD_BALL_LEASH and trail.dot(velocity) < 0.0:
				if _active_side < 0: step_foot = side
				else: _step_duration = minf(_step_duration, _step_elapsed + 0.05)
	var elapsed: = 0.0
	while elapsed < delta - 1e-06:
		var dt: float = minf(MAX_SUBSTEP, delta - elapsed)
		var base: Vector3 = from.lerp(to, (elapsed + dt) / delta)
		var distance: float = from.distance_to(to) * dt / delta
		gait_arc_length += distance
		dist_since_last_step += distance
		side_stride_recent = maxf(0.0, side_stride_recent - dt * 2.5)
		_note_side_accel(velocity)
		var striding: bool = PerfToggles.side_strides and locomotion_phase != "adjust" and (push_in_air or _side_stride_amount(velocity) >= SIDE_STRIDE_MIN)
		if _side_push:
			_side_push_clock += dt
			if _side_push_clock > SIDE_PUSH_HOLD or not striding: _side_push = false
		var side_only: bool = striding and PerfToggles.feet_stay_planted   # lead / close steps only: no stance or plain step slipped in between
		if not striding:
			_side_last = ""
			_side_reach = false
			side_burst = maxf(0.0, side_burst - dt * 2.5)
		if striding:
			side_stride_recent = 1.0
			_side_clock += dt
			if _active_side < 0:
				var stride: Array = _side_stride_pick(base, velocity)
				if not stride.is_empty():
					PerfMonitor.record("leg.side_stride", 0)   # count: side strides and closes
					_begin_step(stride[0], stride[1], stride[2], stride[3], velocity)
					if _active_side == stride[0]: _side_lead_dir = stride[4]
			_side_drag(base, velocity, dt)
		if _side_lead_dir != Vector3.ZERO and _active_side >= 0: _side_cut_stride(base, velocity)
		elif _active_side < 0 and _stroke_def != null and not side_only:
			var pick: Array = _stroke_pick(base + velocity * duration * lead_steps + _back_lead(velocity), velocity)
			if not pick.is_empty():
				PerfMonitor.record("leg.stroke_step", 0)   # count: steps planted into a stroke stance
				_begin_step(pick[0], pick[1], maxf(_stroke_step_time(pick[0], pick[1]), period), lift, velocity)
		elif _active_side < 0 and not side_only:
			var target: Vector3 = _moving_target(base, velocity, step_foot, duration)
			var current: Vector3 = right_foot_smooth if step_foot == 0 else left_foot_smooth


			if current.distance_to(target) <= 0.045:
				var alternate: int = 1 - step_foot
				var alternate_target: Vector3 = _moving_target(base, velocity, alternate, duration)
				var alternate_foot: Vector3 = right_foot_smooth if alternate == 0 else left_foot_smooth
				if alternate_foot.distance_to(alternate_target) > 0.045:
					step_foot = alternate
					target = alternate_target
					current = alternate_foot
			if dist_since_last_step > 0.035 and current.distance_to(target) > 0.045:
				_begin_step(step_foot, target, duration, lift, velocity)
		if not striding: _keep_step_in_reach(velocity)
		_advance_step(dt)
		elapsed += dt





func _update_running_feet(delta: float, from: Vector3, to: Vector3, velocity: Vector3) -> void :
	var speed: float = velocity.length()
	var ratio: float = clampf((speed - RUN_ENTER_SPEED) / maxf(_player.move_speed - RUN_ENTER_SPEED, 0.1), 0.0, 1.0)
	var cadence: float = lerpf(3.2, 4.6, ratio)
	# How much of a side shuffle this is: travelling along the body's own side axis.
	var shuffle: float = 0.0
	if (locomotion_state == "lateral_shuffle" or locomotion_state == "retreat_shuffle") and speed > 0.1:
		shuffle = smoothstep(0.5, 0.9, absf((velocity / speed).dot(Vector3(-_heading_forward.z, 0.0, _heading_forward.x))))
	_note_side_accel(velocity)
	braking = 0.0
	if PerfToggles.braking_step and speed > 0.5 and not _dead_ball_walk():
		braking = smoothstep(BRAKE_DECEL.x, BRAKE_DECEL.y, -_side_accel.dot(velocity / speed)) * smoothstep(1.2, 2.0, speed)
	cadence *= lerpf(1.0, SHUFFLE_CADENCE, shuffle)
	if _run_active and _travel_velocity.dot(velocity) < 0.0: _turn_cadence_remaining = .22
	_turn_cadence_remaining = maxf(0.0,_turn_cadence_remaining-delta)
	if _turn_cadence_remaining > 0.0: cadence *= 1.25
	var cycle: float = 2.0 / cadence
	var contact_fraction: float = minf(0.46, lerpf(RUN_CONTACT_TRAVEL, SHUFFLE_CONTACT_TRAVEL, shuffle) / maxf(speed * cycle, 0.1))
	var contact_time: float = cycle * contact_fraction
	var forward: Vector3 = _heading_forward
	_run_forward = forward
	var side_axis: = Vector3( - forward.z, 0.0, forward.x)
	var half_width: float = lerpf(0.16, 0.13, ratio)


	half_width *= lerpf(1.0, 0.86, absf(velocity.normalized().dot(_player._get_forehand_axis())))
	half_width = lerpf(half_width, SHUFFLE_HALF_WIDTH, shuffle)
	var lift: float = lerpf(0.105, 0.16, ratio)
	if locomotion_state == "backpedal" or locomotion_state == "backward_strafe" or locomotion_state == "lateral_shuffle": lift *= 0.70
	if not _run_active or _run_stopping:
		_run_active = true
		_run_stopping = false
		_live_stance_initialized = false
		var support_side: int = 1 - _active_side if _active_side >= 0 else (0 if (right_foot_smooth - from).dot(velocity) >= (left_foot_smooth - from).dot(velocity) else 1)
		_crossover_entry_side = -1
		if locomotion_gait == "crossover":
			support_side = 0 if velocity.dot(_player._get_forehand_axis()) >= 0.0 else 1
			_crossover_entry_side = 1-support_side
			crossover_entry_count += 1
		_run_phase = contact_fraction * 0.65 + (0.0 if support_side == 0 else 0.5)
		for side: int in 2:
			var foot: Vector3 = right_foot_smooth if side == 0 else left_foot_smooth
			_run_origins[side] = foot - from
			_run_swing_starts[side] = fposmod(_run_phase + side * 0.5, 1.0)
			_run_previous_phases[side] = _run_swing_starts[side]
			_run_early_liftoff[side] = false
			if side != support_side:
				_start_yaw_swing(side)
				if side == 0: right_foot_locked = false
				else: left_foot_locked = false
		_active_side = -1
	_moving = true
	_travel_velocity = velocity
	var elapsed: = 0.0
	while elapsed < delta - 1e-06:
		var dt: float = minf(MAX_SUBSTEP, delta - elapsed)
		var base: Vector3 = from.lerp(to, (elapsed + dt) / delta)
		_run_phase = fposmod(_run_phase + dt / cycle, 1.0)
		gait_arc_length += from.distance_to(to) * dt / delta
		for side: int in 2:
			var phase: float = fposmod(_run_phase + side * 0.5, 1.0)
			var foot: Vector3 = right_foot_smooth if side == 0 else left_foot_smooth
			var locked: bool = right_foot_locked if side == 0 else left_foot_locked
			var offset: Vector3 = velocity * contact_time * 0.5 + _back_lead(velocity) + side_axis * half_width * (1.0 if side == 0 else -1.0)
			if shuffle > 0.0: offset += _side_stretch(velocity, side, offset, shuffle * SIDE_STRETCH_RUN)
			if braking > 0.0: offset = _keep_out_of_kitchen(base + offset + velocity / speed * (BRAKE_AHEAD * braking)) - base   # the braking step lands further in front (never over the kitchen line or up to the net)
			if side == _crossover_entry_side: offset += velocity.normalized()*.04
			var progress: = 1.0
			if phase < _run_previous_phases[side]: _run_early_liftoff[side] = false
			_run_previous_phases[side] = phase


			var reach: Vector3 = foot - base
			reach.y = 0.0
			# (Feet stay planted: only a foot left behind is lifted early. A foot planted ahead, such
			# as a push-off stride's 0.6 m out, is where the body is going: it was lifted at once
			# and hung in the air for 0.3 s.)
			if locked and reach.length() > (DEAD_BALL_LEASH if _dead_ball_walk() else RALLY_LEASH) and (not PerfToggles.feet_stay_planted or reach.dot(velocity) < 0.0): _run_early_liftoff[side] = true
			# A foot in the air lands only once its swing has run out (the gait phase wrapped since
			# it lifted). The contact window widens when the player slows down, and a foot that had
			# just lifted found itself "inside the window" again: it was planted at once, up to
			# 0.75 m away in a single tick, then lifted again (the drawn foot / knee pops).
			var swinging: bool = not locked and phase >= _run_swing_starts[side] and RUN_PLANT_AFTER_SWING
			if phase < contact_fraction and not _run_early_liftoff[side] and not swinging:
				if not locked:
					foot = base + offset
					foot.y = maxf(ANKLE_HEIGHT, foot.y)
					foot = _clear_running_shoe(foot, side, side_axis)
					_plant_yaw(side)
					if side == _crossover_entry_side: _crossover_entry_side = -1
					locked = true
					if side == 0: right_foot_lock_pos = foot
					else: left_foot_lock_pos = foot
			else:
				if locked:
					_start_yaw_swing(side)
					_run_origins[side] = foot - base
					_run_swing_starts[side] = phase
					locked = false
				var start: float = _run_swing_starts[side]
				progress = clampf((phase - start) / maxf(1.0 - start, 0.001), 0.0, 1.0)
				_swing_yaw(side, progress)
				var blend: float = smoothstep(0.0, 1.0, progress)
				foot = base + _run_origins[side].lerp(offset, blend)
				# The swing leaves and meets the ground at the ground's own speed (a Hermite curve
				# whose end tangents are the ground moving back under the body). With a plain
				# smoothstep the foot hung still under the body at both ends and then reversed in
				# one tick at lift-off and landing: the drawn foot and knee popped on every step.
				var ground: Vector3 = -velocity * (maxf(1.0 - start, 0.001) * cycle) * RUN_SWING_GROUND_MATCH
				foot += ground * (progress * (2.0 * progress - 1.0) * (progress - 1.0))
				foot.y = ANKLE_HEIGHT + maxf(maxf(0.0, _run_origins[side].y) * (1.0 - blend), sin(PI * progress) * lift)
				foot = _clear_running_shoe(foot, side, side_axis)
			if side == 0:
				right_foot_smooth = foot
				right_foot_locked = locked
				right_step_t = progress
				right_step_origin = base + _run_origins[side]
				right_step_target = base + offset
			else:
				left_foot_smooth = foot
				left_foot_locked = locked
				left_step_t = progress
				left_step_origin = base + _run_origins[side]
				left_step_target = base + offset
		elapsed += dt

func _clear_running_shoe(foot: Vector3, side: int, side_axis: Vector3) -> Vector3:
	var other: Vector3 = left_foot_smooth if side == 0 else right_foot_smooth
	var between: Vector3 = foot - other
	const CLEARANCE: = 0.16
	if between.length() >= CLEARANCE: return foot
	var planar: = Vector3(between.x, 0, between.z)
	if planar.length_squared() < 1e-06:
		planar = side_axis * (1.0 if side == 0 else -1.0)
	var required: float = sqrt(maxf(0.0, CLEARANCE * CLEARANCE - between.y * between.y))
	var clear: Vector3 = planar.normalized() * required
	foot.x = other.x + clear.x
	foot.z = other.z + clear.z
	return foot

func _settle_running_feet(delta: float, def) -> void :
	var base: = Vector3(_player.global_position.x, ANKLE_HEIGHT, _player.global_position.z)
	if not _run_stopping:
		_run_stopping = true
		_run_stop_elapsed = 0.0
		_run_stop_duration = RUN_SETTLE_DURATION
		_run_origins = [right_foot_smooth, left_foot_smooth]
		_run_stop_targets = _stance_targets(def, base)
		var charged = _charged_footwork()
		if (charged == null or charged.state == "idle") and _stroke_def == null:
			# Settle under the current travel frame before sequential court-facing recovery.
			var support_side := Vector3(-_heading_forward.z, 0.0, _heading_forward.x)
			_run_stop_targets = [base + support_side * 0.24, base - support_side * 0.24]


		if _stroke_def != null:   # the body keeps travelling while the feet settle: land the stance where it will be
			var lead: Vector3 = Vector3(_player.current_velocity.x, 0.0, _player.current_velocity.z) * RUN_SETTLE_DURATION * STROKE_STOP_LEAD
			_run_stop_targets = [_run_stop_targets[0] + lead, _run_stop_targets[1] + lead]
		if right_foot_locked: _run_stop_targets[0] = right_foot_smooth
		if left_foot_locked: _run_stop_targets[1] = left_foot_smooth
		for side: int in 2:
			if not (right_foot_locked if side == 0 else left_foot_locked):
				_start_yaw_swing(side)
				if charged == null or charged.state == "idle":
					var turn := maxf(absf(angle_difference(_yaw_from[side], _yaw_target[side])), absf(angle_difference(_knee_yaw_from[side], _knee_yaw_target[side])))
					# Smoothstep peaks at 1.5; bound turn speed in the captured contact frame.
					_run_stop_duration = maxf(_run_stop_duration, 1.5 * turn / deg_to_rad(TURN_RATE))
	_run_stop_elapsed = minf(_run_stop_elapsed + delta, _run_stop_duration)
	var progress: float = _run_stop_elapsed / _run_stop_duration
	var blend: float = smoothstep(0.0, 1.0, progress)
	if not right_foot_locked:
		_swing_yaw(0, progress)
		right_foot_smooth = _clear_running_shoe(_run_origins[0].lerp(_run_stop_targets[0], blend), 0, Vector3(-_heading_forward.z, 0, _heading_forward.x))
		right_step_t = progress
	if not left_foot_locked:
		_swing_yaw(1, progress)
		left_foot_smooth = _clear_running_shoe(_run_origins[1].lerp(_run_stop_targets[1], blend), 1, Vector3(-_heading_forward.z, 0, _heading_forward.x))
		left_step_t = progress
	if progress >= 1.0:
		if not right_foot_locked: _plant_yaw(0)
		if not left_foot_locked: _plant_yaw(1)
		right_foot_locked = true
		left_foot_locked = true
		right_foot_lock_pos = right_foot_smooth
		left_foot_lock_pos = left_foot_smooth
		right_step_t = 1.0
		left_step_t = 1.0
		_run_active = false
		_run_stopping = false
		_moving = false
		_live_stance_initialized = false
		_active_side = -1

func _update_live_stance(delta: float, def) -> void :
	if _run_active:
		_settle_running_feet(delta, def)
		return
	var base: = Vector3(_player.global_position.x, ANKLE_HEIGHT, _player.global_position.z)
	var targets: Array[Vector3] = _stance_targets(def, base)
	if not _live_stance_initialized:
		_live_stance_initialized = true
		_moving = false
		gait_arc_length = 0.0
		double_support_timer = 0.0
		dist_since_last_step = 0.0
		hip_shift = 0.0


		if _active_side >= 0:
			_begin_step(_active_side, targets[_active_side], STANCE_STEP_DURATION, STANCE_STEP_LIFT, Vector3.ZERO)
	braking = 0.0
	# Standing: the last side move is over. (Its lead / close memory used to survive the stop, so
	# the next full flick from standing was not a first stride and got no push-off: footwork course.)
	if PerfToggles.feet_stay_planted and _active_side < 0:
		_side_last = ""
		_side_push = false
		_side_reach = false
		if lunge_step_side == 0: side_lunge = 0.0   # no stale lunge on show while standing
	if _serve_hold > 0.0:   # the serve step-through holds before the feet recover
		_serve_hold -= delta
		_advance_step(delta)
		return
	if _active_side < 0 and _stroke_def != null:
		var pick: Array = _stroke_pick(base)
		if not pick.is_empty():
			PerfMonitor.record("leg.stroke_step", 0)
			_begin_step(pick[0], pick[1], _stroke_step_time(pick[0], pick[1]), STANCE_STEP_LIFT, Vector3.ZERO)
		else:   # in place: a foot whose toes point over 8 degrees off turns where it stands
			for side: int in 2:
				if absf(angle_difference(_right_yaw if side == 0 else _left_yaw, _landing_yaw(side))) > deg_to_rad(8):
					_begin_step(side, right_foot_smooth if side == 0 else left_foot_smooth, STROKE_STEP_TIME, STANCE_STEP_LIFT, Vector3.ZERO)
					break
	elif _active_side < 0:
		var r_gap: float = right_foot_smooth.distance_to(targets[0])
		var l_gap: float = left_foot_smooth.distance_to(targets[1])

		if absf(angle_difference(_right_yaw, _landing_yaw(0))) > deg_to_rad(8): r_gap = maxf(r_gap, STANCE_REPLANT_DISTANCE + 0.001)
		if absf(angle_difference(_left_yaw, _landing_yaw(1))) > deg_to_rad(8): l_gap = maxf(l_gap, STANCE_REPLANT_DISTANCE + 0.001)
		if maxf(r_gap, l_gap) > STANCE_REPLANT_DISTANCE:
			var side: int = 0 if r_gap >= l_gap else 1
			var charged = _charged_footwork()
			if charged != null and charged.wants_plant():



				var load_side: int = clampi(charged.load_side, 0, 1)
				var load_gap: float = r_gap if load_side == 0 else l_gap
				if load_gap > STANCE_REPLANT_DISTANCE: side = load_side
			_begin_step(side, targets[side], STANCE_STEP_DURATION, STANCE_STEP_LIFT, Vector3.ZERO)
	_advance_step(delta)

const SPLIT_BODY_RATE := 0.36   # m/s the split-step body offset may change (12 mm per physics tick)
var _split_body_smooth := 0.0
var _split_body_tick := -1
func _apply_locomotion_body(def) -> void:
	var locomotion_body: bool = BodyPose.locomotion_enabled(_player, def)
	# The split step's load crouch lasts 45 ms: at 30 physics ticks a second that is one tick of
	# -28 mm and back (and a split that is cancelled drops out at once). Drawn, it is a twitch of
	# the torso and knees, not a crouch. The body offset now follows its target at
	# SPLIT_BODY_RATE, so it eases in and out over a few ticks.
	var tick: int = Engine.get_physics_frames()
	if tick != _split_body_tick:
		var step: float = SPLIT_BODY_RATE * float(tick - _split_body_tick) / float(Engine.physics_ticks_per_second) if _split_body_tick >= 0 and tick - _split_body_tick <= 2 else INF
		_split_body_smooth = move_toward(_split_body_smooth, _split_body_offset if _split_pose_active else 0.0, step)
		_split_body_tick = tick
	var split_body: bool = _split_pose_active or absf(_split_body_smooth) > 0.00001
	if locomotion_body or _locomotion_body_applied or split_body or _split_body_applied:


		var paddle = _player.paddle_node if "paddle_node" in _player else null
		var paddle_world: Transform3D = paddle.global_transform if paddle else Transform3D.IDENTITY
		if "right_arm_node" in _player: BodyPose.apply(_player, def)
		if paddle: paddle.global_transform = paddle_world
	_locomotion_body_applied = locomotion_body
	if split_body and _player.body_pivot:
		_player.body_pivot.position.y += _split_body_smooth
		hip_shift_applied += Vector3.UP * _split_body_smooth
	_split_body_applied = split_body
	if _landing_remaining > 0.0 and _player.body_pivot:
		var settle:float=1.0-_landing_remaining/LANDING_DURATION
		var landing:Vector3=Vector3.DOWN*sin(PI*settle)*.055
		_player.body_pivot.position+=landing
		hip_shift_applied+=landing

const KNEE_FOLLOW := 0.35   # share of the gap the knee target closes per physics tick (1 = follow at once, as before)
var _knee_goal: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _knee_goal_tick: Array[int] = [-1, -1]
func _solve_legs(delta: float, def, authored: bool = false) -> void:
	var _pt := Time.get_ticks_usec()
	_perf_solve_legs(delta, def, authored)
	PerfMonitor.record("leg.solve", Time.get_ticks_usec() - _pt)

func _perf_solve_legs(delta: float, def, authored: bool = false) -> void:
	if not authored:
		_apply_locomotion_body(def)
		_fit_body_to_feet(def)
	# One feet pair for the three reach checks (they only read it; the feet do not
	# move between them).
	var feet: Array = [right_foot_smooth, left_foot_smooth]
	WideBackhandReach.apply(_player, def, feet)
	BackhandReach.apply(_player, def, feet)
	if not authored: LiveArmReach.apply(_player, def, feet)
	var fh: Vector3 = _player._get_forehand_axis()
	var fwd: Vector3 = _player._get_forward_axis()
	var tick: int = Engine.get_physics_frames()
	for side: int in 2:
		var right: bool = side == 0
		var leg = _player.right_leg_node if right else _player.left_leg_node
		var foot: Vector3 = right_foot_smooth if right else left_foot_smooth
		var pole: = Vector3(0, 0.5, 1)
		var yaw: = 0.0
		if def != null:
			pole = def.right_knee_pole if right else def.left_knee_pole
			yaw = def.right_foot_yaw_deg if right else def.left_foot_yaw_deg
		if pole.length_squared() < 0.0001: pole = Vector3(0, 0.5, 1)
		var progress: float = right_step_t if right else left_step_t
		var tilt: float = (1.0 - progress * 2.0) * 0.5 if _moving and progress < 1.0 else 0.0
		var pole_offset: Vector3 = _PostureSkeletonApplier.stance_offset(pole, fh, fwd)
		if not authored:
			var shoe_forward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP,_knee_yaw[side])
			var shoe_side := Vector3(-shoe_forward.z,0,shoe_forward.x)
			# One authored pole in one contact frame through travel AND stopping.
			pole_offset = shoe_side*pole.x + Vector3.UP*pole.y + shoe_forward*pole.z
		if not authored and KNEE_FOLLOW < 1.0:
			# The knee target follows its goal over a few ticks instead of jumping with it. The
			# goal jumps whenever a pose with unset knee poles (Ready) blends with one that has
			# them (the pole is scaled from zero, so its direction flips in one tick) and when a
			# foot is planted: the drawn knee snapped up to 20 cm in a tick.
			if _knee_goal_tick[side] < 0 or tick - _knee_goal_tick[side] > 2: _knee_goal[side] = pole_offset
			elif tick != _knee_goal_tick[side]: _knee_goal[side] = _knee_goal[side].lerp(pole_offset, 1.0 - pow(1.0 - KNEE_FOLLOW, float(tick - _knee_goal_tick[side])))
			_knee_goal_tick[side] = tick
			pole_offset = _knee_goal[side]
		leg.solve_ik(foot, foot + pole_offset, tilt)
		var foot_forward: Vector3 = _run_forward if _run_active else fwd
		var target_yaw: float = atan2( - foot_forward.x, - foot_forward.z) - deg_to_rad(yaw)

		var angle: float = _right_yaw if right else _left_yaw
		if authored: angle = target_yaw
		if right: _right_yaw = angle
		else: _left_yaw = angle
		leg.foot_pivot.global_rotation.y = angle
		var pitch_field: StringName = &"right_foot_pitch_deg" if right else &"left_foot_pitch_deg"
		var requested_pitch: float = float(def.get(pitch_field)) if def != null and pitch_field in def else 0.0
		var authored_pitch: float = requested_pitch
		var procedural_pitch: float = _split_ankle_pitch if not authored else 0.0
		requested_pitch += procedural_pitch
		var grounded: bool = (right_foot_locked if right else left_foot_locked) and foot.y <= ANKLE_HEIGHT + 0.002
		applied_foot_pitch_deg[side] = FootPitchGrounding.apply(leg, angle, requested_pitch, grounded)
		# Perf: plain values per tick; foot_pitch_report() builds the dictionary on demand.
		_pitch_requested[side] = authored_pitch
		_pitch_procedural[side] = procedural_pitch
		_pitch_limited[side] = absf(requested_pitch - applied_foot_pitch_deg[side]) > 0.01
		_pitch_grounded[side] = grounded
		_pitch_reported[side] = true

func _update_authored_stance(def) -> void :
	_finish_split_pose()
	drive_preparation.reset()
	_ready_facing_deg = 0.0
	_heading_def = def
	var base: = Vector3(_player.global_position.x, ANKLE_HEIGHT, _player.global_position.z)
	# Position-edited poses and serves show gameplay floor/separation/body-fit
	# constraints. Unedited legacy authored previews retain their original solver.
	var authored_targets: bool = not bool(def.get_meta("mobile_serve_planted_stance", false)) and not BodyPose.has_position_edit(def)
	_reset_feet(_stance_targets(def, base, authored_targets))
	# Explicit authored lifts release only that contact.
	right_foot_locked = right_foot_smooth.y <= ANKLE_HEIGHT + .00001
	left_foot_locked = left_foot_smooth.y <= ANKLE_HEIGHT + .00001
	_solve_legs(0.0, def, authored_targets)
	feet_initialized = false

func _update_airborne_feet(delta: float, def, base: Vector3, elevation: float) -> void :
	if not _airborne:
		_airborne = true
		_start_yaw_swing(0);_start_yaw_swing(1)
		_run_active = false
		_air_time = 0.0
		_air_right_offset = right_foot_smooth - base
		_air_left_offset = left_foot_smooth - base
		_air_right_offset.y = 0.0
		_air_left_offset.y = 0.0
		_active_side = -1
		_moving = false
		_live_stance_initialized = false
	_air_time += delta
	var targets: Array[Vector3] = _stance_targets(def, base)
	var gather: float = smoothstep(0.0, 0.18, _air_time)
	_swing_yaw(0, clampf(_air_time / 0.18, 0, 1));_swing_yaw(1, clampf(_air_time / 0.18, 0, 1))


	var tuck: float = minf(0.045, elevation * 0.2)
	right_foot_smooth = (base + _air_right_offset).lerp(targets[0], gather)
	left_foot_smooth = (base + _air_left_offset).lerp(targets[1], gather)
	right_foot_smooth.y = ANKLE_HEIGHT + elevation + tuck
	left_foot_smooth.y = ANKLE_HEIGHT + elevation + tuck
	if def != null and "air_right_foot_offset" in def:
		# Authored air legs: the pose's own offsets, faded in with height so take-off and
		# landing still meet the floor stance. Scissor pair when the jump began moving back.
		var scissor: bool = "jump_style" in _player and int(_player.jump_style) == 1
		var air: float = smoothstep(0.0, AIR_LEGS_FULL_HEIGHT, elevation)
		var fh: Vector3 = _player._get_forehand_axis()
		var fwd: Vector3 = _player._get_forward_axis()
		var right_air: Vector3 = (def.air_scissor_right_foot_offset if scissor else def.air_right_foot_offset) * air
		var left_air: Vector3 = (def.air_scissor_left_foot_offset if scissor else def.air_left_foot_offset) * air
		right_foot_smooth += fh * right_air.x + fwd * right_air.z + Vector3.UP * right_air.y
		left_foot_smooth += fh * left_air.x + fwd * left_air.z + Vector3.UP * left_air.y
		right_foot_smooth.y = maxf(right_foot_smooth.y, ANKLE_HEIGHT)
		left_foot_smooth.y = maxf(left_foot_smooth.y, ANKLE_HEIGHT)
	right_foot_locked = false
	left_foot_locked = false
	right_step_t = 0.5
	left_step_t = 0.5
	right_foot_was_swing = true
	left_foot_was_swing = true
	right_step_target = targets[0]
	left_step_target = targets[1]
	_last_body_position = base
	_solve_legs(delta, def)

# A held serve preserves its planted stance, but movement must finish first.
# Otherwise stopping during a stride freezes the airborne/baseline-touching shoe
# indefinitely and faults every later serve from an otherwise legal root.
var _serve_stance_recovering := false

func _hold_service_stance(serving: bool, velocity: Vector3, displacement: float) -> bool:
	if not serving:
		_serve_stance_recovering = false
		return false
	if velocity.length() >= 0.1 or displacement >= 0.01:
		_serve_stance_recovering = true
		return false
	if _active_side >= 0 or _run_active or _run_stopping or _airborne or _landing_remaining > 0.0:
		_serve_stance_recovering = true
	if _serve_stance_recovering:
		if not is_support_ready(0) or not is_support_ready(1): return false
		_serve_stance_recovering = false
	return true

func update_leg_ik(delta: float, def_override = null) -> void:
	var _pt := Time.get_ticks_usec()
	# Per-update caches (motion context, heading inputs, split sample) live only
	# inside this call; nothing in it can change what they read.
	_updating = true
	_motion_context_ready = false
	_heading_inputs_ready = false
	_split_sample_ready = false
	_perf_update_leg_ik(delta, def_override)
	_updating = false
	_motion_context_ready = false
	_heading_inputs_ready = false
	_split_sample_ready = false
	PerfMonitor.record("leg.ik", Time.get_ticks_usec() - _pt)

func _perf_update_leg_ik(delta: float, def_override = null) -> void:
	if not _player.right_leg_node or not _player.left_leg_node: return
	if not is_finite(delta) or delta < 0.0: return
	if _split_pose_active and _split_hard_interrupted():
		_finish_split_pose()
		if "pose_controller" in _player and _player.pose_controller != null and "split_step" in _player.pose_controller:
			_cancel_split_step("own action or presentation context took priority")
	if _split_pose_active and delta > 0.0:
		right_foot_smooth = _split_ground_feet[0]; left_foot_smooth = _split_ground_feet[1]
	var base: = Vector3(_player.global_position.x, ANKLE_HEIGHT, _player.global_position.z)
	var def = def_override if def_override != null else _player.get_runtime_posture_def()
	_heading_def = def
	_ready_facing_deg = _ready_facing_for(def)
	_note_stroke_def(def_override)
	if def_override != null and _player.posture.editor_preview_mode:
		_update_authored_stance(def_override)
		_last_body_position = base
		return

	hip_shift_applied = Vector3.ZERO
	var velocity: Vector3 = Vector3(_player.current_velocity.x, 0.0, _player.current_velocity.z)
	var displacement: float = base.distance_to(_last_body_position)
	if delta > 0.0:
		_note_still(velocity)
		_update_drive_preparation(delta, velocity)
		_ready_facing_deg = _ready_facing_for(def)
	var reset: bool = not feet_initialized or displacement > maxf(TELEPORT_DISTANCE, velocity.length() * delta * 2.5 + 0.1)
	if reset:
		_finish_split_pose()
		if feet_initialized:
			drive_preparation.reset()
			_ready_facing_deg = 0.0
		_airborne = false
		_landing_remaining = 0.0
		_reset_feet(_stance_targets(def, base))
		_last_body_position = base
		displacement = 0.0
	# Zero elapsed support refresh can refit, never retarget or change planner state.
	if delta <= 0.0:
		_solve_legs(0.0,def)
		return
	if _apply_split_step(_split_step_sample(), delta, base, velocity, def): return
	var jumping: bool = "is_jumping" in _player and _player.is_jumping
	var elevation: float = maxf(0.0, _player.global_position.y - _player.ground_y) if "ground_y" in _player else 0.0
	if jumping or elevation > 0.005:
		_update_heading(delta,velocity,displacement)
		_update_airborne_feet(delta, def, base, elevation)
		return
	if _airborne:


		_airborne = false
		var landed: Array[Vector3] = [right_foot_smooth, left_foot_smooth]
		landed[0].y = ANKLE_HEIGHT
		landed[1].y = ANKLE_HEIGHT
		_plant_yaw(0);_plant_yaw(1)
		_reset_feet(landed, false)
		_landing_remaining = LANDING_DURATION
	_landing_remaining = maxf(0.0, _landing_remaining - delta)


	var serving: bool = "hitting" in _player and _player.hitting != null and _player.hitting.serving_visual_active
	if PerfToggles.serve_step_through:
		if _was_serving and not serving: _serve_step_pending = 0.25
		if _serve_step_pending > 0.0: _try_serve_step(delta)
	_was_serving = serving
	if _hold_service_stance(serving, velocity, displacement):
		_last_body_position = base
		_solve_legs(delta, def)
		return
	_blocked_time = _blocked_time + delta if displacement < 1e-05 else 0.0
	var elapsed := 0.0
	while elapsed < delta-.000001:
		var dt:float=minf(MAX_SUBSTEP,delta-elapsed)
		var step_from:Vector3=_last_body_position.lerp(base,elapsed/delta)
		var step_to:Vector3=_last_body_position.lerp(base,(elapsed+dt)/delta)
		_update_heading(dt,velocity,step_from.distance_to(step_to))
		if velocity.length() > .1 and _blocked_time < .08:
			_update_moving_feet(dt,step_from,step_to,velocity)
		else:
			_update_live_stance(dt,def)
		elapsed += dt
	if drive_preparation.active() and _active_side < 0 and not _run_active and is_support_ready(0) and is_support_ready(1):
		drive_preparation.mark_settled(_drive_lifecycle not in ["cancel", "finish", "swing"])
	_last_body_position = base
	right_foot_was_swing = right_step_t < 1.0
	left_foot_was_swing = left_step_t < 1.0
	_solve_legs(delta, def)
	_player._draw_step_debug(right_step_target, left_step_target, right_step_origin, left_step_origin, right_foot_was_swing, left_foot_was_swing)


func foot_pitch_report(right: bool) -> Dictionary:
	var side := 0 if right else 1
	if not _pitch_reported[side]: return {"requested": 0.0, "applied": 0.0, "limited": false, "grounded": true, "procedural": 0.0}
	return {"requested": _pitch_requested[side], "procedural": _pitch_procedural[side], "applied": applied_foot_pitch_deg[side], "limited": _pitch_limited[side], "grounded": _pitch_grounded[side]}

func get_feet_gap() -> float:
	return Vector3(right_foot_smooth.x, 0, right_foot_smooth.z).distance_to(Vector3(left_foot_smooth.x, 0, left_foot_smooth.z))

const FIT_DROP_HALFLIFE := 0.06   # s: torso settling down onto a far foot
const FIT_LOWER_MAX := 0.22       # m: the most the body lowers to reach its feet
const FIT_RISE_HALFLIFE := 0.10   # s: torso coming back up
var _fit_lower := 0.0
var _fit_lower_prev := 0.0
var _fit_lower_tick := -10

func _fit_body_to_feet(def = null) -> void :
	if not _player.body_pivot: return
	# Keep the fixed paddle/grip reachable while ordinary live plants catch up.
	# This affects only explicitly translated poses; the locomotion state and
	# original zero-offset fit remain unchanged.
	if def != null and BodyPose.requested_position_offset(_player, def) != Vector3.ZERO:
		var report: Dictionary = BodyPose.position_report(_player, def, [right_foot_smooth, left_foot_smooth])
		var already_applied: Vector3 = _player.body_pivot.get_meta("pose_body_position_applied") if _player.body_pivot.has_meta("pose_body_position_applied") else BodyPose.position_offset(_player, def)
		var correction: Vector3 = report.world_offset - already_applied
		if correction.length_squared() > 1e-12:
			var fixed_paddle: Transform3D = _player.paddle_node.global_transform
			_player.body_pivot.position += correction
			_player.body_pivot.set_meta("pose_body_position_applied", report.world_offset)
			hip_shift_applied += correction
			_player.paddle_node.global_transform = fixed_paddle
	var lower: = 0.0
	for side: int in 2:
		var leg = _player.right_leg_node if side == 0 else _player.left_leg_node
		if not "thigh_pivot" in leg or leg.thigh_pivot == null: continue
		var foot: Vector3 = right_foot_smooth if side == 0 else left_foot_smooth
		var hip: Vector3 = leg.thigh_pivot.global_position
		var length: float = (leg.thigh_length + leg.shin_length) * 0.985
		var horizontal: float = Vector2(hip.x - foot.x, hip.z - foot.z).length()
		var maximum_height: float = sqrt(maxf(0.0, length * length - horizontal * horizontal))
		lower = maxf(lower, hip.y - foot.y - maximum_height)
	# Side strides put the feet past the legs' reach on purpose. The body stays up (user's call:
	# drawn only): lowering it held the paddle in place and stretched the arm at contact (stretched
	# contacts 4.0% -> 7.9% of AI hits). The drawn body sits lower instead (card_motion_layer.gd).
	if PerfToggles.side_strides: lower *= 1.0 - smoothstep(0.0, 1.0, side_stride_recent)
	# ...and never by more than FIT_LOWER_MAX: a foot left far behind is the stepping's fault
	# (above), not a reason to squat to the floor.
	if PerfToggles.feet_stay_planted: lower = minf(lower, FIT_LOWER_MAX)
	# The drop that lets the legs reach the feet is eased, not applied whole each tick: the raw
	# value jumps with every step and wide plant (bench: the torso moved 2-7 cm tick to tick and
	# shook the arms and paddle with it). A foot may sit a little short of its plant for a few
	# ticks while the torso settles; the torso height itself is now continuous.
	var tick: int = Engine.get_physics_frames()
	if tick != _fit_lower_tick:
		_fit_lower_prev = _fit_lower if tick - _fit_lower_tick <= 2 else lower
		_fit_lower_tick = tick
	var ease: float = 1.0 - pow(0.5, (1.0 / float(Engine.physics_ticks_per_second)) / (FIT_DROP_HALFLIFE if lower > _fit_lower_prev else FIT_RISE_HALFLIFE))
	_fit_lower = lerpf(_fit_lower_prev, lower, ease) if not _player.posture.editor_preview_mode else lower
	lower = _fit_lower
	if lower <= 1e-05: return
	var paddle: Node3D = _player.paddle_node if "paddle_node" in _player else null
	var paddle_world: Transform3D = paddle.global_transform if paddle else Transform3D.IDENTITY


	var offset: = Vector3.DOWN * lower
	_player.body_pivot.global_position += offset
	hip_shift_applied += offset
	if paddle: paddle.global_transform = paddle_world
