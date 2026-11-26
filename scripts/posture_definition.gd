class_name PostureDefinition extends Resource
const PaddleRotation = preload("res://scripts/paddle_rotation.gd")
























@export var posture_id: int = -1
@export var display_name: String = ""
@export var family: int = 2
@export var height_tier: int = 2


@export_group("Paddle Position")

@export var paddle_forehand_mul: float = 0.0

@export var paddle_forward_mul: float = 0.0

@export var paddle_y_offset: float = 0.0




@export_group("Paddle Rotation")
@export var paddle_pitch_base_deg: float = 0.0
@export var paddle_pitch_signed_deg: float = 0.0
@export_enum("None", "SwingSign", "FwdSign") var paddle_pitch_sign_source: int = 0

@export var paddle_yaw_base_deg: float = 0.0
@export var paddle_yaw_signed_deg: float = 0.0
@export_enum("None", "SwingSign", "FwdSign") var paddle_yaw_sign_source: int = 0

@export var paddle_roll_base_deg: float = 0.0
@export var paddle_roll_signed_deg: float = 0.0
@export_enum("None", "SwingSign", "FwdSign") var paddle_roll_sign_source: int = 0


@export var paddle_floor_clearance: float = 0.06


@export_group("Commit Zone")
@export var has_zone: bool = false
@export var zone_x_min: float = 0.0
@export var zone_x_max: float = 0.0
@export var zone_y_min: float = 0.0
@export var zone_y_max: float = 0.0
@export var zone_forward_offset: float = 0.5
## Contact BEHIND the body (tweener, behind-the-back): how far behind the player the ball may be
## met, in metres. 0 = never (every ordinary pose). Only players allowed by
## incoming_contact_planner.may_contact_behind use such a pose.
@export_range(0.0, 0.6, 0.01) var zone_behind: float = 0.0


@export_group("Right Arm IK")
@export_enum("Right", "Left") var paddle_hand: int = 0
@export var right_hand_offset: Vector3 = Vector3.ZERO

@export var main_grip_rotation_deg: float = 0.0
## Paddle-local shaft spin, counter-rotated at the hand mount to keep its seat.
@export var paddle_in_hand_rotation_deg: float = 0.0
@export var support_grip_rotation_deg: float = 0.0
@export var support_grip_slide_m: float = 0.0
@export_range(0.0, 1.0) var support_index_closure: float = 1.0

@export_range(0.0, 1.0) var support_grip_style: float = 0.0


@export var right_elbow_path: PackedVector3Array = PackedVector3Array()
@export var left_elbow_path: PackedVector3Array = PackedVector3Array()
## Optional, data-only sampled smoothing overlay. Authoring replaces this whole
## dictionary; runtime samplers only read it. Empty preserves the original pose.
@export var elbow_preset_bake: Dictionary = {}
@export var right_elbow_pole: Vector3 = Vector3.ZERO
@export var right_shoulder_rotation_deg: Vector3 = Vector3.ZERO
## Elbow swivel (scripts/elbow_swivel.gd): the paddle elbow's turn around the arm in degrees,
## used with weight elbow_swivel_weight (0 = the older pole + wrist correction, 1 = this angle).
@export var right_elbow_swivel_deg: float = 0.0
@export var left_elbow_swivel_deg: float = 0.0
@export_range(0.0, 1.0) var elbow_swivel_weight: float = 0.0


@export_group("Left Arm IK")
@export_enum("Auto", "PaddleNeck", "AcrossChest", "OverheadLift", "Free") var left_hand_mode: int = 0
@export var left_hand_offset: Vector3 = Vector3.ZERO
@export var left_elbow_pole: Vector3 = Vector3.ZERO
@export var left_shoulder_rotation_deg: Vector3 = Vector3.ZERO


@export_group("Legs")
@export var stance_width: float = 0.35
@export var front_foot_forward: float = 0.12
@export var back_foot_back: float = -0.08
@export var right_foot_yaw_deg: float = 0.0
@export var left_foot_yaw_deg: float = 0.0
## Authored ankle request: positive toes down, negative toes up. Runtime sole
## contact/floor clearance limits the applied angle without changing this value.
@export var right_foot_pitch_deg: float = 0.0
@export var left_foot_pitch_deg: float = 0.0
@export var right_knee_pole: Vector3 = Vector3.ZERO
@export var left_knee_pole: Vector3 = Vector3.ZERO
@export var right_foot_offset: Vector3 = Vector3.ZERO
@export var left_foot_offset: Vector3 = Vector3.ZERO
## Air legs (jump smash): added to each foot only while the player is off the ground, scaled by
## how high the jump is (x forehand side, y up, z toward the net; metres). The plain pair is the
## two-foot leap; the scissor pair plays when the jump starts while moving back (player.jump_style).
@export var air_right_foot_offset: Vector3 = Vector3.ZERO
@export var air_left_foot_offset: Vector3 = Vector3.ZERO
@export var air_scissor_right_foot_offset: Vector3 = Vector3.ZERO
@export var air_scissor_left_foot_offset: Vector3 = Vector3.ZERO
@export_enum("Right", "Left") var lead_foot: int = 0
@export var crouch_amount: float = 0.0
@export_range(-1.0, 1.0) var weight_shift: float = 0.0


@export_group("Torso")
@export var hip_yaw_deg: float = 0.0
@export var torso_yaw_deg: float = 0.0
@export var torso_pitch_deg: float = 0.0
@export var torso_roll_deg: float = 0.0
@export var spine_curve_deg: float = 0.0

@export_range(0.0, 0.05, 0.001) var shoulder_protraction_m: float = 0.0


@export_group("Body Pivot")
## Stance-space body translation, independent of the authored paddle target.
## X is forehand/sideways, Y is height, Z is forward, in metres.
@export var body_position_offset: Vector3 = Vector3.ZERO
@export var body_yaw_deg: float = 0.0
@export var body_pitch_deg: float = 0.0
@export var body_roll_deg: float = 0.0


@export_group("Head")
@export var head_yaw_deg: float = 0.0
@export var head_pitch_deg: float = 0.0
@export_range(0.0, 1.0) var head_track_ball_weight: float = 1.0


@export_group("Charge")
@export var charge_paddle_offset: Vector3 = Vector3.ZERO
@export var charge_paddle_rotation_deg: Vector3 = Vector3.ZERO
@export var charge_body_rotation_deg: float = 0.0
@export var charge_hip_coil_deg: float = 0.0
@export_range(0.0, 1.0) var charge_back_foot_load: float = 0.7


@export_group("Follow-Through")
@export var ft_paddle_offset: Vector3 = Vector3.ZERO
@export var ft_paddle_rotation_deg: Vector3 = Vector3.ZERO
@export var ft_hip_uncoil_deg: float = 0.0
@export_range(0.0, 1.0) var ft_front_foot_load: float = 0.85
@export var ft_duration_strike: float = 0.09
@export var ft_duration_sweep: float = 0.18
@export var ft_duration_settle: float = 0.15
@export var ft_duration_hold: float = 0.12


@export_range(0.0, 1.0) var compact_finish_lateral_scale: float = 0.82
@export_range(0.0, 1.0) var compact_motion_scale: float = 1.0
@export var compact_finish_elbow_offset: Vector3 = Vector3.ZERO
@export_enum("ExpoOut", "QuadOut", "SineInOut") var ft_ease_curve: int = 0
@export_range(0.0, 1.0) var swing_path_blend: float = 1.0
## Paddle path keys (Pose Studio swing arc): points the paddle passes through between the keys.
## Key i is at stroke progress paddle_path_times[i] (0 = Wind-up, 0.5 = Contact, 1 = Finish;
## never on those three) and pushes the paddle by paddle_path_offsets[i] (forehand, up,
## forward metres) off the normal curve; Wind-up, Contact and Finish themselves never move.
@export var paddle_path_times: PackedFloat32Array = PackedFloat32Array()
@export var paddle_path_offsets: PackedVector3Array = PackedVector3Array()
## Per key tangent (offset slope per unit progress); zero = automatic (Pose Studio handles).
@export var paddle_path_tangents: PackedVector3Array = PackedVector3Array()
## Shape only the bend around Contact. The middle value preserves existing motion.
@export_range(0.0, 1.0) var contact_curve: float = 0.5
## Ready -> Wind-up paddle path shape (ready_windup_curve.gd). Auto 0 and bow 0 = the old straight move.
@export_range(0.0, 1.0) var ready_curve_auto: float = 1.0
@export_range(0.0, 1.0) var ready_curve_bow: float = 0.0
@export_range(0.0, 1.0) var ready_curve_round: float = 0.5
@export_range(-180.0, 180.0) var ready_curve_dir_deg: float = 0.0
@export_range(0.05, 0.95) var ready_curve_peak: float = 0.5
## Ready -> Wind-up path keys (Pose Studio AutoPose arc, grey lead-in): key i at lead-in progress
## ready_path_times[i] (0 = Ready, 1 = Wind-up, never on those two) pushes the paddle by
## ready_path_offsets[i] (forehand, up, forward metres) off the Ready -> Wind-up path.
@export var ready_path_times: PackedFloat32Array = PackedFloat32Array()
@export var ready_path_offsets: PackedVector3Array = PackedVector3Array()
@export var ready_path_tangents: PackedVector3Array = PackedVector3Array()
## Speed ramp per motion part (stroke_speed_ramp.gd): relative speed at the part's start / end,
## 1 = its average speed. -1 (both) = the authored ease. Durations and keys never move.
@export_range(-1.0, 3.0) var speed_lead_start: float = -1.0
@export_range(-1.0, 3.0) var speed_lead_end: float = -1.0
@export_range(-1.0, 3.0) var speed_strike_start: float = -1.0
@export_range(-1.0, 3.0) var speed_strike_end: float = -1.0
@export_range(-1.0, 3.0) var speed_finish_start: float = -1.0
@export_range(-1.0, 3.0) var speed_finish_end: float = -1.0
## Speed points inside each part: (time fraction, speed, 0), up to 4 (stroke_speed_ramp.gd).
@export var speed_lead_points: PackedVector3Array = PackedVector3Array()
@export var speed_strike_points: PackedVector3Array = PackedVector3Array()
@export var speed_finish_points: PackedVector3Array = PackedVector3Array()
@export_enum("Game-built", "My keys") var play_authored_keys: int = 0   # superseded by game_built_keys (kept: saved poses hold it)
## 0 (default) = "my keys play": the game plays the whole authored Wind-up / Finish pose, body and
## paddle rotation included, so the editor's keys are what plays. 1 = the game builds those poses
## itself and takes only the paddle position from the keys.
@export_enum("My keys", "Game-built") var game_built_keys: int = 0
@export var windup_body: Resource
@export var follow_through_body: Resource
## Optional 4th key, Drop, between Wind-up and Contact (an overhead's paddle drop behind the
## shoulder blades). drop_body is a StrokeBodyKeyframe; the paddle offset / rotation are added to
## Contact like charge_* and ft_*. Null = no Drop: the swing goes straight from Wind-up to Contact.
## It is passed through during the strike (at progress drop_time, 0.5 = Contact) and never held.
@export var drop_body: Resource
@export var drop_paddle_offset: Vector3 = Vector3.ZERO
@export var drop_paddle_rotation_deg: Vector3 = Vector3.ZERO
@export_range(0.05, 0.45) var drop_time: float = 0.3
@export var charge_duration: float = 0.3


@export_group("Shot Style")
## Only read on shot style poses (ids 30+, scripts/shot_style.gd, docs/SHOT_STYLES_PLAN.md).
## Trigger: the stroke plays this style when every condition fits; the highest priority wins.
@export_enum("On", "Off") var style_trigger: int = 0
@export_enum("Any", "Soft (tap)", "Hard (hold)", "Return of serve", "Lob", "Lob under pressure", "Smash", "Poach (on the partner's side)", "Body ball (fast at the body)") var style_kind: int = 0
@export_enum("Any", "Volley (in the air)", "After the bounce") var style_air: int = 0
@export_enum("Any", "Kitchen", "Mid-court", "Back", "Off the kitchen line", "Outside the net post") var style_zone: int = 0
@export_enum("Any", "Paddle side", "Backhand side", "At the body") var style_side: int = 0   # where the ball is met, sideways
@export_range(0.0, 3.0, 0.01) var style_height_min: float = 0.0    # m: ball height at contact
@export_range(0.0, 3.0, 0.01) var style_height_max: float = 3.0
@export_range(0.0, 30.0, 0.1) var style_pace_min: float = 0.0      # m/s: speed of the incoming ball
@export_range(0.0, 30.0, 0.1) var style_pace_max: float = 30.0
@export_range(0.0, 1.0, 0.01) var style_charge_min: float = 0.0    # hold: 0 tap .. 1 full
@export_range(0.0, 1.0, 0.01) var style_charge_max: float = 1.0
@export_range(0.0, 3.0, 0.01) var style_aim_wide_min: float = 0.0  # m from the centre line the shot is aimed (0 = any)
## A player with this trait prefers the shot: +10 priority whenever its conditions fit.
@export_enum("Nobody", "Roller", "Slicer", "Plain", "Banger", "Trickster", "Poacher", "Lobber") var style_favoured_by: int = 0   # player_traits.gd
## "Only the favoured trait": players without the trait never play this shot.
@export_enum("Anyone", "Only the favoured trait") var style_only_favoured: int = 0
@export_range(0, 100, 1) var style_priority: int = 10
## Ball effect when this style is used. Strength scales all of it: 0 = the ball flies as it
## would without the style, 1 = as set below, 2 = double.
@export_range(0.0, 2.0, 0.01) var style_effect_strength: float = 1.0
@export_enum("Keep the planned spin", "Flat", "Topspin", "Slice") var style_spin: int = 0
@export_range(0.0, 2.0, 0.01) var style_spin_amount: float = 1.0   # x the usual spin for that shot
@export_range(-1.0, 1.0, 0.01) var style_speed: float = 0.0        # -1 much softer .. +1 much harder (a quarter of a full hold each way)
## "Also at contact": the style's crouch and forward bend at the Contact key carry over too (a
## scorpion squats under the ball). Off: only Wind-up and Finish differ.
@export_enum("Wind-up and Finish only", "Also at contact") var style_contact_body: int = 0
@export_range(-1.0, 1.0, 0.01) var style_arc: float = 0.0          # -1 flatter and quicker .. +1 higher and slower (not on tap shots)

@export_group("Variants")
## Backhand-face version of this pose (docs/POSE_STUDIO_SPEC.md stage 7): field name -> value
## overrides (roll, grip, arm, charge / finish rotations; "windup_body" / "follow_through_body"
## take a StrokeBodyKeyframe). Empty = no variant. Data only: nothing in the game reads it until
## the stage 7 hookup, behind a setting, after the look is approved.
@export var backhand_face_variant: Dictionary = {}

var _variant_cache: Resource = null

@export_group("Metadata")
@export var schema_version: int = 1
@export_multiline var notes: String = ""
@export var last_tuned_by: String = ""
@export var last_tuned_at: String = ""




func resolve_paddle_rotation_deg(swing_sign: float, fwd_sign: float) -> Vector3:
	return Vector3(
		paddle_pitch_base_deg + paddle_pitch_signed_deg * _sign_for(paddle_pitch_sign_source, swing_sign, fwd_sign), 
		paddle_yaw_base_deg + paddle_yaw_signed_deg * _sign_for(paddle_yaw_sign_source, swing_sign, fwd_sign), 
		paddle_roll_base_deg + paddle_roll_signed_deg * _sign_for(paddle_roll_sign_source, swing_sign, fwd_sign), 
	)




func resolve_paddle_offset(forehand_axis: Vector3, forward_axis: Vector3) -> Vector3:
	return forehand_axis * paddle_forehand_mul\
	+ forward_axis * paddle_forward_mul\
	+ Vector3(0.0, paddle_y_offset, 0.0)




static func blend_elbow_pole(a: Vector3, b: Vector3, weight: float, right_arm: bool) -> Vector3:
	var t: float = clampf(weight, 0.0, 1.0)
	if t <= 0.0: return a
	if t >= 1.0: return b
	if a.length_squared() <= 1e-10 and b.length_squared() <= 1e-10: return Vector3.ZERO
	var fallback: = Vector3(0.5 if right_arm else -0.5, -1.0, -0.5)
	var start: Vector3 = fallback if a.length_squared() <= 1e-10 else a
	var finish: Vector3 = fallback if b.length_squared() <= 1e-10 else b
	return start.lerp(finish, t)


## Perf: every authored value of this pose folded into one number, each with its own weight (an
## edit to any field, or a swap between two, changes it). Caches keyed by a pose object check it
## so that a pose changed in place is never served a stale result. Path points count by size and
## body keys by object, not by content. Generated from the field list: add new fields here.
func content_signature() -> float:
	var sum: float = 0.0
	sum += float(posture_id) * 1.118 + float(family) * 1.3541 + float(height_tier) * 0.9721 + paddle_forehand_mul * 0.5902
	sum += paddle_forward_mul * 1.2082 + paddle_y_offset * 0.8262 + paddle_pitch_base_deg * 1.4443 + paddle_pitch_signed_deg * 1.0623
	sum += float(paddle_pitch_sign_source) * 0.6803 + paddle_yaw_base_deg * 1.2984 + paddle_yaw_signed_deg * 0.9164 + float(paddle_yaw_sign_source) * 0.5344
	sum += paddle_roll_base_deg * 1.1525 + paddle_roll_signed_deg * 0.7705 + float(paddle_roll_sign_source) * 1.3885 + paddle_floor_clearance * 1.0066
	sum += (0.6246 if has_zone else 0.0) + zone_x_min * 1.2426 + zone_x_max * 0.8607 + zone_y_min * 1.4787
	sum += zone_y_max * 1.0967 + zone_forward_offset * 0.7148 + float(paddle_hand) * 1.3328 + right_hand_offset.dot(Vector3(0.9508, 1.2455, 1.6259))
	sum += main_grip_rotation_deg * 0.5689 + paddle_in_hand_rotation_deg * 1.1869 + support_grip_rotation_deg * 0.805 + support_grip_slide_m * 1.423
	sum += support_index_closure * 1.041 + support_grip_style * 0.6591 + float(right_elbow_path.size()) * 1.2771 + float(left_elbow_path.size()) * 0.8951
	sum += float(elbow_preset_bake.size()) * 0.5132 + right_elbow_pole.dot(Vector3(1.1312, 1.4819, 1.9344)) + right_shoulder_rotation_deg.dot(Vector3(0.7492, 0.9815, 1.2811)) + right_elbow_swivel_deg * 1.3673
	sum += left_elbow_swivel_deg * 0.9853 + elbow_swivel_weight * 0.6033 + float(left_hand_mode) * 1.2214 + left_hand_offset.dot(Vector3(0.8394, 1.0996, 1.4354))
	sum += left_elbow_pole.dot(Vector3(1.4574, 1.9092, 2.4922)) + left_shoulder_rotation_deg.dot(Vector3(1.0755, 1.4089, 1.8391)) + stance_width * 0.6935 + front_foot_forward * 1.3115
	sum += back_foot_back * 0.9296 + right_foot_yaw_deg * 0.5476 + left_foot_yaw_deg * 1.1656 + right_foot_pitch_deg * 0.7837
	sum += left_foot_pitch_deg * 1.4017 + right_knee_pole.dot(Vector3(1.0197, 1.3358, 1.7437)) + left_knee_pole.dot(Vector3(0.6378, 0.8355, 1.0906)) + right_foot_offset.dot(Vector3(1.2558, 1.6451, 2.1474))
	sum += left_foot_offset.dot(Vector3(0.8738, 1.1447, 1.4942)) + air_right_foot_offset.dot(Vector3(1.4919, 1.9544, 2.5511)) + air_left_foot_offset.dot(Vector3(1.1099, 1.454, 1.8979)) + air_scissor_right_foot_offset.dot(Vector3(0.7279, 0.9535, 1.2447))
	sum += air_scissor_left_foot_offset.dot(Vector3(1.346, 1.7633, 2.3017)) + float(lead_foot) * 0.964 + crouch_amount * 0.582 + weight_shift * 1.2001
	sum += hip_yaw_deg * 0.8181 + torso_yaw_deg * 1.4361 + torso_pitch_deg * 1.0542 + torso_roll_deg * 0.6722
	sum += spine_curve_deg * 1.2902 + shoulder_protraction_m * 0.9083 + body_position_offset.dot(Vector3(0.5263, 0.6895, 0.9)) + body_yaw_deg * 1.1443
	sum += body_pitch_deg * 0.7624 + body_roll_deg * 1.3804 + head_yaw_deg * 0.9984 + head_pitch_deg * 0.6165
	sum += head_track_ball_weight * 1.2345 + charge_paddle_offset.dot(Vector3(0.8525, 1.1168, 1.4578)) + charge_paddle_rotation_deg.dot(Vector3(1.4706, 1.9265, 2.5147)) + charge_body_rotation_deg * 1.0886
	sum += charge_hip_coil_deg * 0.7067 + charge_back_foot_load * 1.3247 + ft_paddle_offset.dot(Vector3(0.9427, 1.2349, 1.612)) + ft_paddle_rotation_deg.dot(Vector3(0.5608, 0.7346, 0.959))
	sum += ft_hip_uncoil_deg * 1.1788 + ft_front_foot_load * 0.7968 + ft_duration_strike * 1.4149 + ft_duration_sweep * 1.0329
	sum += ft_duration_settle * 0.6509 + ft_duration_hold * 1.269 + compact_finish_lateral_scale * 0.887 + compact_motion_scale * 0.505
	sum += compact_finish_elbow_offset.dot(Vector3(1.1231, 1.4713, 1.9205)) + float(ft_ease_curve) * 0.7411 + swing_path_blend * 1.3591 + float(paddle_path_times.size()) * 0.9772
	sum += float(paddle_path_offsets.size()) * 0.5952 + float(paddle_path_tangents.size()) * 1.2132 + contact_curve * 0.8313 + ready_curve_auto * 1.4493
	sum += ready_curve_bow * 1.0673 + ready_curve_round * 0.6854 + ready_curve_dir_deg * 1.3034 + ready_curve_peak * 0.9214
	sum += float(ready_path_times.size()) * 0.5395 + float(ready_path_offsets.size()) * 1.1575 + float(ready_path_tangents.size()) * 0.7755 + speed_lead_start * 1.3936
	sum += speed_lead_end * 1.0116 + speed_strike_start * 0.6296 + speed_strike_end * 1.2477 + speed_finish_start * 0.8657
	sum += speed_finish_end * 1.4837 + float(speed_lead_points.size()) * 1.1018 + float(speed_strike_points.size()) * 0.7198 + float(speed_finish_points.size()) * 1.3378
	sum += float(play_authored_keys) * 0.9559 + float(game_built_keys) * 0.5739 + (float(windup_body.get_instance_id() % 1000003) * 1.1919 if windup_body != null else 0.0) + (float(follow_through_body.get_instance_id() % 1000003) * 0.81 if follow_through_body != null else 0.0)
	sum += (float(drop_body.get_instance_id() % 1000003) * 1.428 if drop_body != null else 0.0) + drop_paddle_offset.dot(Vector3(1.046, 1.3703, 1.7887)) + drop_paddle_rotation_deg.dot(Vector3(0.6641, 0.87, 1.1356)) + drop_time * 1.2821
	sum += charge_duration * 0.9001 + float(backhand_face_variant.size()) * 0.5182 + float(schema_version) * 1.1362
	return sum

## Perf: the typed copy below reads and writes members directly (the untyped one looked every
## field up by name: ~260 lookups per blend, 500+ blends a second in a rally). Same values.
static var _swivel_script: Script
func lerp_with(other, w: float):
	var b: PostureDefinition = other as PostureDefinition
	if b == null: return _lerp_with_untyped(other, w)
	if _swivel_script == null: _swivel_script = load("res://scripts/elbow_swivel.gd")
	var t: float = clampf(w, 0.0, 1.0)
	var o: PostureDefinition = PostureDefinition.new()
	o.posture_id = posture_id
	o.display_name = display_name
	o.family = family
	o.height_tier = height_tier if t < 0.5 else b.height_tier
	o.paddle_forehand_mul = lerpf(paddle_forehand_mul, b.paddle_forehand_mul, t)
	o.paddle_forward_mul = lerpf(paddle_forward_mul, b.paddle_forward_mul, t)
	o.paddle_y_offset = lerpf(paddle_y_offset, b.paddle_y_offset, t)
	o.paddle_pitch_base_deg = lerpf(paddle_pitch_base_deg, b.paddle_pitch_base_deg, t)
	o.paddle_pitch_signed_deg = lerpf(paddle_pitch_signed_deg, b.paddle_pitch_signed_deg, t)
	o.paddle_pitch_sign_source = paddle_pitch_sign_source if t < 0.5 else b.paddle_pitch_sign_source
	o.paddle_yaw_base_deg = lerpf(paddle_yaw_base_deg, b.paddle_yaw_base_deg, t)
	o.paddle_yaw_signed_deg = lerpf(paddle_yaw_signed_deg, b.paddle_yaw_signed_deg, t)
	o.paddle_yaw_sign_source = paddle_yaw_sign_source if t < 0.5 else b.paddle_yaw_sign_source
	o.paddle_roll_base_deg = lerpf(paddle_roll_base_deg, b.paddle_roll_base_deg, t)
	o.paddle_roll_signed_deg = lerpf(paddle_roll_signed_deg, b.paddle_roll_signed_deg, t)
	o.paddle_roll_sign_source = paddle_roll_sign_source if t < 0.5 else b.paddle_roll_sign_source
	o.paddle_floor_clearance = lerpf(paddle_floor_clearance, b.paddle_floor_clearance, t)
	o.has_zone = has_zone if t < 0.5 else b.has_zone
	o.zone_x_min = lerpf(zone_x_min, b.zone_x_min, t)
	o.zone_x_max = lerpf(zone_x_max, b.zone_x_max, t)
	o.zone_y_min = lerpf(zone_y_min, b.zone_y_min, t)
	o.zone_y_max = lerpf(zone_y_max, b.zone_y_max, t)
	o.zone_forward_offset = lerpf(zone_forward_offset, b.zone_forward_offset, t)
	o.zone_behind = zone_behind if t < 0.5 else b.zone_behind
	o.right_hand_offset = right_hand_offset.lerp(b.right_hand_offset, t)
	o.main_grip_rotation_deg = PaddleRotation.angle_lerp(main_grip_rotation_deg, b.main_grip_rotation_deg, t)
	o.paddle_in_hand_rotation_deg = PaddleRotation.angle_lerp(paddle_in_hand_rotation_deg, b.paddle_in_hand_rotation_deg, t)
	o.support_grip_rotation_deg = PaddleRotation.angle_lerp(support_grip_rotation_deg, b.support_grip_rotation_deg, t)
	o.support_grip_slide_m = lerpf(support_grip_slide_m, b.support_grip_slide_m, t)
	o.support_index_closure = lerpf(support_index_closure, b.support_index_closure, t)
	o.support_grip_style = lerpf(support_grip_style, b.support_grip_style, t)
	o.right_elbow_path = right_elbow_path if t < 0.5 else b.right_elbow_path
	o.left_elbow_path = left_elbow_path if t < 0.5 else b.left_elbow_path
	# Like authored path arrays, immutable bake data is shared by transient samples.
	# Persistence and editor copies deep-copy it at their transaction boundaries.
	o.elbow_preset_bake = elbow_preset_bake if t < 0.5 else b.elbow_preset_bake
	o.paddle_hand = paddle_hand if t < 0.5 else b.paddle_hand
	o.right_elbow_pole = blend_elbow_pole(right_elbow_pole, b.right_elbow_pole, t, true)
	o.right_shoulder_rotation_deg = right_shoulder_rotation_deg.lerp(b.right_shoulder_rotation_deg, t)
	var swivel: Array = _swivel_script.blend(self, b, t)
	o.right_elbow_swivel_deg = swivel[0]; o.left_elbow_swivel_deg = swivel[1]; o.elbow_swivel_weight = swivel[2]
	o.left_hand_mode = left_hand_mode if t < 0.5 else b.left_hand_mode
	o.left_hand_offset = left_hand_offset.lerp(b.left_hand_offset, t)
	o.left_elbow_pole = blend_elbow_pole(left_elbow_pole, b.left_elbow_pole, t, false)
	o.left_shoulder_rotation_deg = left_shoulder_rotation_deg.lerp(b.left_shoulder_rotation_deg, t)
	o.stance_width = lerpf(stance_width, b.stance_width, t)
	o.front_foot_forward = lerpf(front_foot_forward, b.front_foot_forward, t)
	o.back_foot_back = lerpf(back_foot_back, b.back_foot_back, t)
	o.right_foot_yaw_deg = lerpf(right_foot_yaw_deg, b.right_foot_yaw_deg, t)
	o.left_foot_yaw_deg = lerpf(left_foot_yaw_deg, b.left_foot_yaw_deg, t)
	o.right_foot_pitch_deg = lerpf(right_foot_pitch_deg, b.right_foot_pitch_deg, t)
	o.left_foot_pitch_deg = lerpf(left_foot_pitch_deg, b.left_foot_pitch_deg, t)
	o.right_knee_pole = right_knee_pole.lerp(b.right_knee_pole, t)
	o.left_knee_pole = left_knee_pole.lerp(b.left_knee_pole, t)
	o.right_foot_offset = right_foot_offset.lerp(b.right_foot_offset, t)
	o.left_foot_offset = left_foot_offset.lerp(b.left_foot_offset, t)
	o.air_right_foot_offset = air_right_foot_offset.lerp(b.air_right_foot_offset, t)
	o.air_left_foot_offset = air_left_foot_offset.lerp(b.air_left_foot_offset, t)
	o.air_scissor_right_foot_offset = air_scissor_right_foot_offset.lerp(b.air_scissor_right_foot_offset, t)
	o.air_scissor_left_foot_offset = air_scissor_left_foot_offset.lerp(b.air_scissor_left_foot_offset, t)
	o.lead_foot = lead_foot if t < 0.5 else b.lead_foot
	if lead_foot != b.lead_foot:
		# Lead is a discrete label, but each named foot needs a continuous path.
		# Compensate only this sampled pose; authored anchors remain untouched.
		var right_forward: float = lerpf(front_foot_forward if lead_foot == 0 else back_foot_back, b.front_foot_forward if b.lead_foot == 0 else b.back_foot_back, t)
		var left_forward: float = lerpf(back_foot_back if lead_foot == 0 else front_foot_forward, b.back_foot_back if b.lead_foot == 0 else b.front_foot_forward, t)
		o.right_foot_offset.z += right_forward - (o.front_foot_forward if o.lead_foot == 0 else o.back_foot_back)
		o.left_foot_offset.z += left_forward - (o.back_foot_back if o.lead_foot == 0 else o.front_foot_forward)
	o.crouch_amount = lerpf(crouch_amount, b.crouch_amount, t)
	o.weight_shift = lerpf(weight_shift, b.weight_shift, t)
	o.hip_yaw_deg = lerpf(hip_yaw_deg, b.hip_yaw_deg, t)
	o.torso_yaw_deg = lerpf(torso_yaw_deg, b.torso_yaw_deg, t)
	o.torso_pitch_deg = lerpf(torso_pitch_deg, b.torso_pitch_deg, t)
	o.torso_roll_deg = lerpf(torso_roll_deg, b.torso_roll_deg, t)
	o.spine_curve_deg = lerpf(spine_curve_deg, b.spine_curve_deg, t)
	o.shoulder_protraction_m = lerpf(shoulder_protraction_m, b.shoulder_protraction_m, t)
	o.body_position_offset = body_position_offset.lerp(b.body_position_offset, t)
	o.body_yaw_deg = lerpf(body_yaw_deg, b.body_yaw_deg, t)
	o.body_pitch_deg = lerpf(body_pitch_deg, b.body_pitch_deg, t)
	o.body_roll_deg = lerpf(body_roll_deg, b.body_roll_deg, t)
	o.head_yaw_deg = lerpf(head_yaw_deg, b.head_yaw_deg, t)
	o.head_pitch_deg = lerpf(head_pitch_deg, b.head_pitch_deg, t)
	o.head_track_ball_weight = lerpf(head_track_ball_weight, b.head_track_ball_weight, t)
	o.charge_paddle_offset = charge_paddle_offset.lerp(b.charge_paddle_offset, t)
	o.charge_paddle_rotation_deg = PaddleRotation.vector_lerp(charge_paddle_rotation_deg, b.charge_paddle_rotation_deg, t)
	o.charge_body_rotation_deg = lerpf(charge_body_rotation_deg, b.charge_body_rotation_deg, t)
	o.charge_hip_coil_deg = lerpf(charge_hip_coil_deg, b.charge_hip_coil_deg, t)
	o.charge_back_foot_load = lerpf(charge_back_foot_load, b.charge_back_foot_load, t)
	o.ft_paddle_offset = ft_paddle_offset.lerp(b.ft_paddle_offset, t)
	o.ft_paddle_rotation_deg = PaddleRotation.vector_lerp(ft_paddle_rotation_deg, b.ft_paddle_rotation_deg, t)
	o.ft_hip_uncoil_deg = lerpf(ft_hip_uncoil_deg, b.ft_hip_uncoil_deg, t)
	o.ft_front_foot_load = lerpf(ft_front_foot_load, b.ft_front_foot_load, t)
	o.ft_duration_strike = lerpf(ft_duration_strike, b.ft_duration_strike, t)
	o.ft_duration_sweep = lerpf(ft_duration_sweep, b.ft_duration_sweep, t)
	o.ft_duration_settle = lerpf(ft_duration_settle, b.ft_duration_settle, t)
	o.ft_duration_hold = lerpf(ft_duration_hold, b.ft_duration_hold, t)
	o.compact_finish_lateral_scale = lerpf(compact_finish_lateral_scale, b.compact_finish_lateral_scale, t)
	o.compact_motion_scale = lerpf(compact_motion_scale, b.compact_motion_scale, t)
	o.compact_finish_elbow_offset = compact_finish_elbow_offset.lerp(b.compact_finish_elbow_offset, t)
	o.ft_ease_curve = ft_ease_curve if t < 0.5 else b.ft_ease_curve
	o.swing_path_blend = lerpf(swing_path_blend, b.swing_path_blend, t)
	o.paddle_path_times = (paddle_path_times if t < 0.5 else b.paddle_path_times).duplicate()
	o.paddle_path_offsets = (paddle_path_offsets if t < 0.5 else b.paddle_path_offsets).duplicate()
	o.paddle_path_tangents = (paddle_path_tangents if t < 0.5 else b.paddle_path_tangents).duplicate()
	o.contact_curve = lerpf(contact_curve, b.contact_curve, t)
	o.ready_curve_auto = lerpf(ready_curve_auto, b.ready_curve_auto, t)
	o.ready_curve_bow = lerpf(ready_curve_bow, b.ready_curve_bow, t)
	o.ready_curve_round = lerpf(ready_curve_round, b.ready_curve_round, t)
	o.ready_curve_dir_deg = rad_to_deg(lerp_angle(deg_to_rad(ready_curve_dir_deg), deg_to_rad(b.ready_curve_dir_deg), t))
	o.ready_curve_peak = lerpf(ready_curve_peak, b.ready_curve_peak, t)
	o.ready_path_times = (ready_path_times if t < 0.5 else b.ready_path_times).duplicate()
	o.ready_path_offsets = (ready_path_offsets if t < 0.5 else b.ready_path_offsets).duplicate()
	o.ready_path_tangents = (ready_path_tangents if t < 0.5 else b.ready_path_tangents).duplicate()
	o.speed_lead_start = speed_lead_start if t < 0.5 else b.speed_lead_start
	o.speed_lead_end = speed_lead_end if t < 0.5 else b.speed_lead_end
	o.speed_strike_start = speed_strike_start if t < 0.5 else b.speed_strike_start
	o.speed_strike_end = speed_strike_end if t < 0.5 else b.speed_strike_end
	o.speed_finish_start = speed_finish_start if t < 0.5 else b.speed_finish_start
	o.speed_finish_end = speed_finish_end if t < 0.5 else b.speed_finish_end
	o.speed_lead_points = (speed_lead_points if t < 0.5 else b.speed_lead_points).duplicate()
	o.speed_strike_points = (speed_strike_points if t < 0.5 else b.speed_strike_points).duplicate()
	o.speed_finish_points = (speed_finish_points if t < 0.5 else b.speed_finish_points).duplicate()
	o.play_authored_keys = play_authored_keys if t < 0.5 else b.play_authored_keys
	o.game_built_keys = game_built_keys if t < 0.5 else b.game_built_keys
	o.windup_body = windup_body
	o.follow_through_body = follow_through_body
	o.drop_body = drop_body
	o.drop_paddle_offset = drop_paddle_offset
	o.drop_paddle_rotation_deg = drop_paddle_rotation_deg
	o.drop_time = drop_time
	o.charge_duration = lerpf(charge_duration, b.charge_duration, t)
	o.schema_version = schema_version
	o.notes = notes
	o.last_tuned_by = last_tuned_by
	o.last_tuned_at = last_tuned_at
	PaddleRotation.blend_into(o, self, b, t)
	return o


## Fallback for a non-PostureDefinition `other` (old fixtures): the original untyped blend.
func _lerp_with_untyped(other, w: float):
	var t: float = clampf(w, 0.0, 1.0)
	var o = load("res://scripts/posture_definition.gd").new()
	o.posture_id = posture_id
	o.display_name = display_name
	o.family = family
	o.height_tier = height_tier if t < 0.5 else other.height_tier
	o.paddle_forehand_mul = lerpf(paddle_forehand_mul, other.paddle_forehand_mul, t)
	o.paddle_forward_mul = lerpf(paddle_forward_mul, other.paddle_forward_mul, t)
	o.paddle_y_offset = lerpf(paddle_y_offset, other.paddle_y_offset, t)
	o.paddle_pitch_base_deg = lerpf(paddle_pitch_base_deg, other.paddle_pitch_base_deg, t)
	o.paddle_pitch_signed_deg = lerpf(paddle_pitch_signed_deg, other.paddle_pitch_signed_deg, t)
	o.paddle_pitch_sign_source = paddle_pitch_sign_source if t < 0.5 else other.paddle_pitch_sign_source
	o.paddle_yaw_base_deg = lerpf(paddle_yaw_base_deg, other.paddle_yaw_base_deg, t)
	o.paddle_yaw_signed_deg = lerpf(paddle_yaw_signed_deg, other.paddle_yaw_signed_deg, t)
	o.paddle_yaw_sign_source = paddle_yaw_sign_source if t < 0.5 else other.paddle_yaw_sign_source
	o.paddle_roll_base_deg = lerpf(paddle_roll_base_deg, other.paddle_roll_base_deg, t)
	o.paddle_roll_signed_deg = lerpf(paddle_roll_signed_deg, other.paddle_roll_signed_deg, t)
	o.paddle_roll_sign_source = paddle_roll_sign_source if t < 0.5 else other.paddle_roll_sign_source
	o.paddle_floor_clearance = lerpf(paddle_floor_clearance, other.paddle_floor_clearance, t)
	o.has_zone = has_zone if t < 0.5 else other.has_zone
	o.zone_x_min = lerpf(zone_x_min, other.zone_x_min, t)
	o.zone_x_max = lerpf(zone_x_max, other.zone_x_max, t)
	o.zone_y_min = lerpf(zone_y_min, other.zone_y_min, t)
	o.zone_y_max = lerpf(zone_y_max, other.zone_y_max, t)
	o.zone_forward_offset = lerpf(zone_forward_offset, other.zone_forward_offset, t)
	o.zone_behind = zone_behind if t < 0.5 else float(other.get("zone_behind")) if other.get("zone_behind") != null else zone_behind
	o.right_hand_offset = right_hand_offset.lerp(other.right_hand_offset, t)
	o.main_grip_rotation_deg = PaddleRotation.angle_lerp(main_grip_rotation_deg, other.main_grip_rotation_deg, t)
	o.paddle_in_hand_rotation_deg = PaddleRotation.angle_lerp(paddle_in_hand_rotation_deg, other.paddle_in_hand_rotation_deg, t)
	o.support_grip_rotation_deg = PaddleRotation.angle_lerp(support_grip_rotation_deg, other.support_grip_rotation_deg, t)
	o.support_grip_slide_m = lerpf(support_grip_slide_m, other.support_grip_slide_m, t)
	o.support_index_closure = lerpf(support_index_closure, other.support_index_closure, t)
	o.support_grip_style = lerpf(support_grip_style, other.support_grip_style, t)
	o.right_elbow_path = right_elbow_path if t < 0.5 else other.right_elbow_path
	o.left_elbow_path = left_elbow_path if t < 0.5 else other.left_elbow_path
	# Like authored path arrays, immutable bake data is shared by transient samples.
	# Persistence and editor copies deep-copy it at their transaction boundaries.
	o.elbow_preset_bake = elbow_preset_bake if t < 0.5 else other.elbow_preset_bake
	o.paddle_hand = paddle_hand if t < 0.5 else other.paddle_hand
	o.right_elbow_pole = blend_elbow_pole(right_elbow_pole, other.right_elbow_pole, t, true)
	o.right_shoulder_rotation_deg = right_shoulder_rotation_deg.lerp(other.right_shoulder_rotation_deg, t)
	var swivel: Array = load("res://scripts/elbow_swivel.gd").blend(self, other, t)
	o.right_elbow_swivel_deg = swivel[0]; o.left_elbow_swivel_deg = swivel[1]; o.elbow_swivel_weight = swivel[2]
	o.left_hand_mode = left_hand_mode if t < 0.5 else other.left_hand_mode
	o.left_hand_offset = left_hand_offset.lerp(other.left_hand_offset, t)
	o.left_elbow_pole = blend_elbow_pole(left_elbow_pole, other.left_elbow_pole, t, false)
	o.left_shoulder_rotation_deg = left_shoulder_rotation_deg.lerp(other.left_shoulder_rotation_deg, t)
	o.stance_width = lerpf(stance_width, other.stance_width, t)
	o.front_foot_forward = lerpf(front_foot_forward, other.front_foot_forward, t)
	o.back_foot_back = lerpf(back_foot_back, other.back_foot_back, t)
	o.right_foot_yaw_deg = lerpf(right_foot_yaw_deg, other.right_foot_yaw_deg, t)
	o.left_foot_yaw_deg = lerpf(left_foot_yaw_deg, other.left_foot_yaw_deg, t)
	o.right_foot_pitch_deg = lerpf(right_foot_pitch_deg, other.right_foot_pitch_deg, t)
	o.left_foot_pitch_deg = lerpf(left_foot_pitch_deg, other.left_foot_pitch_deg, t)
	o.right_knee_pole = right_knee_pole.lerp(other.right_knee_pole, t)
	o.left_knee_pole = left_knee_pole.lerp(other.left_knee_pole, t)
	o.right_foot_offset = right_foot_offset.lerp(other.right_foot_offset, t)
	o.left_foot_offset = left_foot_offset.lerp(other.left_foot_offset, t)
	o.air_right_foot_offset = air_right_foot_offset.lerp(other.air_right_foot_offset, t)
	o.air_left_foot_offset = air_left_foot_offset.lerp(other.air_left_foot_offset, t)
	o.air_scissor_right_foot_offset = air_scissor_right_foot_offset.lerp(other.air_scissor_right_foot_offset, t)
	o.air_scissor_left_foot_offset = air_scissor_left_foot_offset.lerp(other.air_scissor_left_foot_offset, t)
	o.lead_foot = lead_foot if t < 0.5 else other.lead_foot
	if lead_foot != other.lead_foot:
		# Lead is a discrete label, but each named foot needs a continuous path.
		# Compensate only this sampled pose; authored anchors remain untouched.
		var right_forward: float = lerpf(front_foot_forward if lead_foot == 0 else back_foot_back, other.front_foot_forward if other.lead_foot == 0 else other.back_foot_back, t)
		var left_forward: float = lerpf(back_foot_back if lead_foot == 0 else front_foot_forward, other.back_foot_back if other.lead_foot == 0 else other.front_foot_forward, t)
		o.right_foot_offset.z += right_forward - (o.front_foot_forward if o.lead_foot == 0 else o.back_foot_back)
		o.left_foot_offset.z += left_forward - (o.back_foot_back if o.lead_foot == 0 else o.front_foot_forward)
	o.crouch_amount = lerpf(crouch_amount, other.crouch_amount, t)
	o.weight_shift = lerpf(weight_shift, other.weight_shift, t)
	o.hip_yaw_deg = lerpf(hip_yaw_deg, other.hip_yaw_deg, t)
	o.torso_yaw_deg = lerpf(torso_yaw_deg, other.torso_yaw_deg, t)
	o.torso_pitch_deg = lerpf(torso_pitch_deg, other.torso_pitch_deg, t)
	o.torso_roll_deg = lerpf(torso_roll_deg, other.torso_roll_deg, t)
	o.spine_curve_deg = lerpf(spine_curve_deg, other.spine_curve_deg, t)
	o.shoulder_protraction_m = lerpf(shoulder_protraction_m, other.shoulder_protraction_m, t)
	o.body_position_offset = body_position_offset.lerp(other.body_position_offset, t)
	o.body_yaw_deg = lerpf(body_yaw_deg, other.body_yaw_deg, t)
	o.body_pitch_deg = lerpf(body_pitch_deg, other.body_pitch_deg, t)
	o.body_roll_deg = lerpf(body_roll_deg, other.body_roll_deg, t)
	o.head_yaw_deg = lerpf(head_yaw_deg, other.head_yaw_deg, t)
	o.head_pitch_deg = lerpf(head_pitch_deg, other.head_pitch_deg, t)
	o.head_track_ball_weight = lerpf(head_track_ball_weight, other.head_track_ball_weight, t)
	o.charge_paddle_offset = charge_paddle_offset.lerp(other.charge_paddle_offset, t)
	o.charge_paddle_rotation_deg = PaddleRotation.vector_lerp(charge_paddle_rotation_deg, other.charge_paddle_rotation_deg, t)
	o.charge_body_rotation_deg = lerpf(charge_body_rotation_deg, other.charge_body_rotation_deg, t)
	o.charge_hip_coil_deg = lerpf(charge_hip_coil_deg, other.charge_hip_coil_deg, t)
	o.charge_back_foot_load = lerpf(charge_back_foot_load, other.charge_back_foot_load, t)
	o.ft_paddle_offset = ft_paddle_offset.lerp(other.ft_paddle_offset, t)
	o.ft_paddle_rotation_deg = PaddleRotation.vector_lerp(ft_paddle_rotation_deg, other.ft_paddle_rotation_deg, t)
	o.ft_hip_uncoil_deg = lerpf(ft_hip_uncoil_deg, other.ft_hip_uncoil_deg, t)
	o.ft_front_foot_load = lerpf(ft_front_foot_load, other.ft_front_foot_load, t)
	o.ft_duration_strike = lerpf(ft_duration_strike, other.ft_duration_strike, t)
	o.ft_duration_sweep = lerpf(ft_duration_sweep, other.ft_duration_sweep, t)
	o.ft_duration_settle = lerpf(ft_duration_settle, other.ft_duration_settle, t)
	o.ft_duration_hold = lerpf(ft_duration_hold, other.ft_duration_hold, t)
	o.compact_finish_lateral_scale = lerpf(compact_finish_lateral_scale, other.compact_finish_lateral_scale, t)
	o.compact_motion_scale = lerpf(compact_motion_scale, other.compact_motion_scale, t)
	o.compact_finish_elbow_offset = compact_finish_elbow_offset.lerp(other.compact_finish_elbow_offset, t)
	o.ft_ease_curve = ft_ease_curve if t < 0.5 else other.ft_ease_curve
	o.swing_path_blend = lerpf(swing_path_blend, other.swing_path_blend, t)
	o.paddle_path_times = (paddle_path_times if t < 0.5 else other.paddle_path_times).duplicate()
	o.paddle_path_offsets = (paddle_path_offsets if t < 0.5 else other.paddle_path_offsets).duplicate()
	o.paddle_path_tangents = (paddle_path_tangents if t < 0.5 else other.paddle_path_tangents).duplicate()
	o.contact_curve = lerpf(contact_curve, other.contact_curve, t)
	o.ready_curve_auto = lerpf(ready_curve_auto, other.ready_curve_auto, t)
	o.ready_curve_bow = lerpf(ready_curve_bow, other.ready_curve_bow, t)
	o.ready_curve_round = lerpf(ready_curve_round, other.ready_curve_round, t)
	o.ready_curve_dir_deg = rad_to_deg(lerp_angle(deg_to_rad(ready_curve_dir_deg), deg_to_rad(other.ready_curve_dir_deg), t))
	o.ready_curve_peak = lerpf(ready_curve_peak, other.ready_curve_peak, t)
	o.ready_path_times = (ready_path_times if t < 0.5 else other.ready_path_times).duplicate()
	o.ready_path_offsets = (ready_path_offsets if t < 0.5 else other.ready_path_offsets).duplicate()
	o.ready_path_tangents = (ready_path_tangents if t < 0.5 else other.ready_path_tangents).duplicate()
	o.speed_lead_start = speed_lead_start if t < 0.5 else other.speed_lead_start
	o.speed_lead_end = speed_lead_end if t < 0.5 else other.speed_lead_end
	o.speed_strike_start = speed_strike_start if t < 0.5 else other.speed_strike_start
	o.speed_strike_end = speed_strike_end if t < 0.5 else other.speed_strike_end
	o.speed_finish_start = speed_finish_start if t < 0.5 else other.speed_finish_start
	o.speed_finish_end = speed_finish_end if t < 0.5 else other.speed_finish_end
	o.speed_lead_points = (speed_lead_points if t < 0.5 else other.speed_lead_points).duplicate()
	o.speed_strike_points = (speed_strike_points if t < 0.5 else other.speed_strike_points).duplicate()
	o.speed_finish_points = (speed_finish_points if t < 0.5 else other.speed_finish_points).duplicate()
	o.play_authored_keys = play_authored_keys if t < 0.5 else other.play_authored_keys
	o.game_built_keys = game_built_keys if t < 0.5 else other.game_built_keys
	o.windup_body = windup_body
	o.follow_through_body = follow_through_body
	o.drop_body = drop_body
	o.drop_paddle_offset = drop_paddle_offset
	o.drop_paddle_rotation_deg = drop_paddle_rotation_deg
	o.drop_time = drop_time
	o.charge_duration = lerpf(charge_duration, other.charge_duration, t)
	o.schema_version = schema_version
	o.notes = notes
	o.last_tuned_by = last_tuned_by
	o.last_tuned_at = last_tuned_at
	PaddleRotation.blend_into(o, self, other, t)
	return o


func _sign_for(source: int, swing_sign: float, fwd_sign: float) -> float:
	match source:
		1: return swing_sign
		2: return fwd_sign
		_: return 1.0
