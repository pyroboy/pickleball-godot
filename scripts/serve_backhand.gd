extends RefCounted
## Backhand serve keys (ServeStyle.Style.BACKHAND). The paddle stays in the paddle hand; the arm
## works across the body: wind-up beside the non-paddle hip, contact in front of that hip with
## the back of the hand leading, finish out and up on the paddle side.
## Frame: x = forehand (paddle) side, y = up, z = toward the net (as the pose paddle fields).
## The stance is the forehand serve's (planted feet, same foot-fault geometry): not mirrored.

const Orientation = preload("res://scripts/stroke_preparation_orientation.gd")
const ServeJoint = preload("res://scripts/serve_joint_motion.gd")
const Size = preload("res://scripts/paddle_dimensions.gd")
const STYLE: = 7
const BALL_RADIUS: = 0.0375
## Body turn toward the non-paddle side (paddle shoulder to the net) is a negative yaw.
const CLOSED: = -1.0
const HOLD_HEAD: = Vector3(-0.2, -0.12, 0.34)
const WINDUP_HEAD: = Vector3(-0.4, -0.2, 0.17)
const HOLD_TURN_DEG: = 25.0
const WINDUP_TURN_DEG: = 78.0
const HOLD_POLE: = Vector3(0.3, -0.12, 0.45)
const WINDUP_POLE: = Vector3(0.2, -0.15, 0.55)
const CONTACT_POLE: = Vector3(0.34, -0.08, 0.42)
const CONTACT_SUPPORT_HAND: = Vector3(-0.27, -0.13, -0.42)
const FINISH_HEAD: = Vector3(0.42, 0.16, 0.38)
const FINISH_TIP: = Vector3(0.7, 0.5, 0.5)
const FINISH_FACE: = Vector3(0.35, 0.1, 0.93)
const FINISH_POLE: = Vector3(0.56, 0.02, 0.2)
const FINISH_SUPPORT_HAND: = Vector3(-0.3, -0.1, -0.4)

## The forehand contact paddle mirrored to the other side of the body, then turned half a turn
## about its handle: the hand grips the same way, so the opposite face (back of the hand) meets
## the ball. A true mirror of the forehand contact orientation.
static func contact_basis() -> Basis:
	var b: Basis = ServeJoint.CONTACT_BASIS
	return Basis(Vector3(-b.x.x, b.x.y, b.x.z), Vector3(-b.y.x, b.y.y, b.y.z), Vector3(b.z.x, -b.z.y, -b.z.z))

## Turns a forehand contact pose into the backhand one at the same ball (ball: x forehand side,
## y up, z toward the net, relative to the player).
static func contact(pose: PostureDefinition, ball: Vector3) -> PostureDefinition:
	var basis: Basis = contact_basis()
	Orientation.set_canonical_basis(pose, basis)
	_place_head_at_ball(pose, basis, ball)
	pose.right_elbow_pole = CONTACT_POLE - Vector3.UP * (ServeJoint.REFERENCE_BALL_Y - ball.y)
	_turn(pose, 16.0, -3.0, 8.0)
	pose.head_yaw_deg = 10.0
	pose.left_hand_offset = CONTACT_SUPPORT_HAND
	return pose

## Wind-up for charge 0..1: from a ready hold in front of the non-paddle hip to the paddle
## drawn back beside that hip with the trunk coiled. Replaces the forehand take-back path.
static func preparation(pose: PostureDefinition, charge: float) -> PostureDefinition:
	var q: float = smoothstep(0.0, 1.0, clampf(charge, 0.0, 1.0))
	Orientation.set_canonical_basis(pose, Basis(Vector3.UP, deg_to_rad(lerpf(HOLD_TURN_DEG, WINDUP_TURN_DEG, q))) * contact_basis())
	_set_head(pose, HOLD_HEAD.lerp(WINDUP_HEAD, q))
	pose.right_elbow_pole = HOLD_POLE.lerp(WINDUP_POLE, q)
	_turn(pose, lerpf(10.0, 26.0, q), lerpf(3.0, 9.0, q), lerpf(6.0, 20.0, q))
	pose.head_yaw_deg = (pose.body_yaw_deg + pose.hip_yaw_deg + pose.torso_yaw_deg) * -0.6
	return pose

## Finish key: paddle out and up on the paddle side, trunk opened to the net.
static func finish(pose: PostureDefinition) -> PostureDefinition:
	var tip: Vector3 = Vector3(FINISH_TIP.x, FINISH_TIP.y, -FINISH_TIP.z).normalized()
	var face: Vector3 = Vector3(FINISH_FACE.x, FINISH_FACE.y, -FINISH_FACE.z)
	face = (face - tip * face.dot(tip)).normalized()
	Orientation.set_canonical_basis(pose, Basis(tip.cross(-face), tip, -face))
	_set_head(pose, FINISH_HEAD)
	pose.right_elbow_pole = FINISH_POLE
	_turn(pose, -12.0, -10.0, -8.0)
	pose.head_yaw_deg = -14.0
	pose.left_hand_offset = FINISH_SUPPORT_HAND
	return pose

static func _turn(pose: PostureDefinition, body: float, hip: float, torso: float) -> void:
	pose.body_yaw_deg = CLOSED * body
	pose.hip_yaw_deg = CLOSED * hip
	pose.torso_yaw_deg = CLOSED * torso

static func _set_head(pose: PostureDefinition, head: Vector3) -> void:
	pose.paddle_forehand_mul = head.x; pose.paddle_y_offset = head.y; pose.paddle_forward_mul = head.z

## The hitting face is the paddle's -z side: seat it on the ball.
static func _place_head_at_ball(pose: PostureDefinition, basis: Basis, ball: Vector3) -> void:
	var offset: Vector3 = -basis.z * (Size.HEAD_HALF_THICKNESS + BALL_RADIUS)
	pose.paddle_forehand_mul = ball.x - offset.x
	pose.paddle_y_offset = ball.y - offset.y
	pose.paddle_forward_mul = ball.z + offset.z
