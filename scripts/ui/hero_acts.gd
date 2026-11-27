extends RefCounted
## Home hero acts (V2 Home, home_court_scene.gd): short poses the hero plays between stretches of
## the game's own standing idle (card_expressions.gd, kept as it is). Visual only, Home only: it
## runs as the card motion layer's post_hook (card_motion_layer.gd), which nothing in a match sets.
##   look_cam     turns the head to the camera (to you)
##   cross_arms   arms folded across the chest, looking at the camera
##   hand_hip     the free hand on the hip, looking at the camera
##   dribble      the free hand bounces a ball on the court
##   paddle_toss  the paddle goes up, flips once and is caught (twice), eyes on it
## Every act eases in and out (EASE s) from whatever the idle shows, and the idle plays for a few
## seconds between acts. Arms are placed by a two-bone reach from the drawn shoulder, on top of
## the idle's own deltas, so the arms stay on the body as it breathes and stands up.
## Head: with no ball around, the hero's built head is turned ~60 deg to the side and tipped down
## (it read as staring at the paddle). Every frame, idle included, the head is first straightened
## to face where the body faces, level; the idle's glances stay on top. Facing is measured as the
## rig picks the head card: the drawn basis times the player's forward axis.

const ACTS := ["look_cam", "cross_arms", "hand_hip", "dribble", "paddle_toss"]
const LENGTH := {"look_cam": 3.5, "cross_arms": 5.5, "hand_hip": 5.5, "dribble": 6.0, "paddle_toss": 4.4}
const EASE := 0.55
const IDLE_MIN := 4.0          # s of plain idle between acts
const IDLE_MAX := 7.0
const LOOK_MAX_DEG := 70.0     # the head turns at most this far from where the idle had it
const BALL_R := 0.045          # a touch over a real ball (0.0375) so it reads on the card scale
const BOUNCE := 0.72           # s per dribble
const TOSS_AT := [0.9, 2.35]   # s into paddle_toss: each flight starts here
const TOSS_TIME := 0.95        # s in the air
const TOSS_HEIGHT := 0.55      # m above the hand at the top
const FLOOR_Y := 0.075

var act := ""                  # the act playing ("" = idle)
var act_t := 0.0
var weight := 0.0              # 0..1 how much of the act shows this frame
var ball: MeshInstance3D       # dribble only
var _idle_left := 2.5          # the first act comes soon after Home opens
var _last := ""
var _forced := ""
var _rng := RandomNumberGenerator.new()
var _cam: Camera3D

## holder: where the ball lives (the hero's own node); camera: the Home camera (the look target).
func setup(holder: Node3D, camera: Camera3D) -> void:
	_cam = camera
	_rng.randomize()
	ball = MeshInstance3D.new()
	ball.name = "HeroBall"
	var s := SphereMesh.new()
	s.radius = BALL_R
	s.height = BALL_R * 2.0
	s.radial_segments = 16
	s.rings = 8
	ball.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("c2e126")   # the standard neon yellow-green, no glow
	m.roughness = 0.9
	ball.material_override = m
	ball.visible = false
	holder.add_child(ball)

## Tests and tuning: play this act now and keep repeating it ("" = back to the schedule).
func force(name: String) -> void:
	_forced = name
	act = name
	act_t = 0.0

## The motion layer's post_hook: advance the schedule and reshape this frame's deltas.
func apply(ml, delta: float) -> void:
	_advance(delta)
	ball.visible = false
	var p = ml._rig._player
	if p == null: return
	_straighten_head(ml, p)
	if act == "" or weight <= 1e-3: return
	var body := _frame(ml, p)
	if body.is_empty(): return
	match act:
		"look_cam":
			_look(ml, p, weight, 0.0)
		"cross_arms":
			_cross_arms(ml, body)
			_look(ml, p, weight, 0.0)
		"hand_hip":
			_hand_hip(ml, body)
			_look(ml, p, weight * 0.85, 0.0)
		"dribble":
			_dribble(ml, body)
			_look(ml, p, weight * 0.7, 0.0)
		"paddle_toss":
			var lift := _paddle_toss(ml, body)
			_look(ml, p, weight * 0.5, -32.0 * clampf(lift / TOSS_HEIGHT, 0.0, 1.0) * weight)
	ml._reseat_paddle()   # a hanging paddle follows the moved hand
	if act == "paddle_toss": _toss_paddle(ml, body)

func _advance(delta: float) -> void:
	if act == "":
		_idle_left -= delta
		if _idle_left > 0.0:
			weight = 0.0
			return
		act = _forced if _forced != "" else _pick()
		act_t = 0.0
	act_t += delta
	var length: float = LENGTH.get(act, 4.0)
	weight = smoothstep(0.0, EASE, act_t) * smoothstep(0.0, EASE, length - act_t)
	if act_t >= length:
		_last = act
		act = _forced
		act_t = 0.0
		weight = 0.0
		_idle_left = 0.0 if _forced != "" else _rng.randf_range(IDLE_MIN, IDLE_MAX)

func _pick() -> String:
	var choices: Array = ACTS.filter(func(a): return a != _last)
	return str(choices[_rng.randi_range(0, choices.size() - 1)])

# ------------------------------------------------------------------ body frame and arm reach

static func _drawn(ml, n: Node3D) -> Transform3D:
	return ml._deltas.get(n, Transform3D.IDENTITY) * n.global_transform

## Where things are this frame (drawn, idle included): forward, the forehand side, the shoulders,
## the hips, which arm holds the paddle and which is free.
func _frame(ml, p) -> Dictionary:
	var torso: Node3D = p.body_pivot.get_node_or_null("TorsoMesh")
	var hips: Node3D = p.body_pivot.get_node_or_null("HipsMesh")
	if torso == null or hips == null: return {}
	var paddle_arm = ml._rig._paddle_arm if ml._rig._paddle_arm != null else p.right_arm_node
	var free_arm = p.left_arm_node if paddle_arm == p.right_arm_node else p.right_arm_node
	var f: Vector3 = p._get_forward_axis()
	var side: Vector3 = p._get_forehand_axis()
	var sr: Vector3 = _drawn(ml, p.right_arm_node.upper_pivot).origin
	var sl: Vector3 = _drawn(ml, p.left_arm_node.upper_pivot).origin
	var mid := (sr + sl) * 0.5
	return {"f": f, "side": side, "mid": mid, "hips": _drawn(ml, hips).origin,
		"paddle_arm": paddle_arm, "free_arm": free_arm,
		"s_paddle": signf((_drawn(ml, paddle_arm.upper_pivot).origin - mid).dot(side)),
		"s_free": signf((_drawn(ml, free_arm.upper_pivot).origin - mid).dot(side))}

## Put the arm's hand at `target` (blended by w from where it is), elbow toward `pole`.
func _reach(ml, arm, target: Vector3, pole: Vector3, w: float) -> void:
	var du: Transform3D = ml._deltas.get(arm.upper_pivot, Transform3D.IDENTITY)
	var df: Transform3D = ml._deltas.get(arm.forearm_pivot, Transform3D.IDENTITY)
	var dh: Transform3D = ml._deltas.get(arm.hand_pivot, Transform3D.IDENTITY)
	var s: Vector3 = (du * arm.upper_pivot.global_transform).origin
	var e0: Vector3 = (df * arm.forearm_pivot.global_transform).origin
	var h0: Vector3 = (dh * arm.hand_pivot.global_transform).origin
	var l1 := s.distance_to(e0)
	var l2 := e0.distance_to(h0)
	if l1 < 0.01 or l2 < 0.01: return
	var h := h0.lerp(target, w)
	var bend := (e0 - (s + h0) * 0.5)
	var pole_w := (bend.normalized() if bend.length() > 1e-4 else pole.normalized()).lerp(pole.normalized(), w)
	var e := _elbow(s, h, l1, l2, pole_w)
	var r1 := _turn(s, e0 - s, e - s)
	var h1: Vector3 = r1 * h0
	var r2 := _turn(e, h1 - e, h - e)
	ml._deltas[arm.upper_pivot] = r1 * du
	ml._deltas[arm.forearm_pivot] = r2 * r1 * df
	ml._deltas[arm.hand_pivot] = r2 * r1 * dh

static func _elbow(s: Vector3, h: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := clampf(s.distance_to(h), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir := (h - s).normalized() if s.distance_to(h) > 1e-5 else Vector3.DOWN
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var r := sqrt(maxf(0.0, l1 * l1 - a * a))
	var perp := pole - dir * pole.dot(dir)
	if perp.length() < 1e-5: perp = dir.cross(Vector3.UP)
	return s + dir * a + perp.normalized() * r

## The rotation about `pivot` that turns direction a onto direction b.
static func _turn(pivot: Vector3, a: Vector3, b: Vector3) -> Transform3D:
	if a.length() < 1e-6 or b.length() < 1e-6: return Transform3D.IDENTITY
	var an := a.normalized()
	var bn := b.normalized()
	if an.dot(bn) > 0.99999: return Transform3D.IDENTITY
	var basis := Basis(Quaternion(an, bn))
	return Transform3D(basis, pivot - basis * pivot)

# ------------------------------------------------------------------ the acts

## Where the head card faces (as pixel_card_rig.gd _cell_for): drawn basis times the forward axis.
static func head_facing(ml, p) -> Vector3:
	var head: Node3D = p.body_pivot.get_node_or_null("TorsoMesh/HeadMesh")
	if head == null: return Vector3.ZERO
	return (ml._deltas.get(head, Transform3D.IDENTITY) * head.global_transform).basis * p._get_forward_axis()

## Before the idle's own head motion: turn the built head to face where the body faces, level.
func _straighten_head(ml, p) -> void:
	var head: Node3D = p.body_pivot.get_node_or_null("TorsoMesh/HeadMesh")
	if head == null: return
	var plain: Transform3D = head.global_transform
	var plain_fwd: Vector3 = plain.basis * p._get_forward_axis()
	var body_fwd: Vector3 = _drawn(ml, p.body_pivot).basis * p._get_forward_axis()
	body_fwd.y = 0.0
	if plain_fwd.length() < 1e-4 or body_fwd.length() < 1e-4: return
	var fix := _turn(plain.origin, plain_fwd, body_fwd)
	ml._deltas[head] = ml._deltas.get(head, Transform3D.IDENTITY) * fix

## The head turns to face the camera (blended by w, at most LOOK_MAX_DEG from where it was), plus
## `pitch_deg` (negative = chin up).
func _look(ml, p, w: float, pitch_deg: float) -> void:
	if _cam == null or w <= 1e-3: return
	var head: Node3D = p.body_pivot.get_node_or_null("TorsoMesh/HeadMesh")
	if head == null: return
	var dh: Transform3D = ml._deltas.get(head, Transform3D.IDENTITY)
	var at: Vector3 = (dh * head.global_transform).origin
	var facing: Vector3 = head_facing(ml, p)
	var to_cam: Vector3 = _cam.global_position - at
	if facing.length() < 1e-4 or to_cam.length() < 1e-4: return
	var full := facing.normalized().angle_to(to_cam.normalized())
	var share := w * minf(1.0, deg_to_rad(LOOK_MAX_DEG) / maxf(full, 1e-4))
	var aim: Vector3 = facing.normalized().slerp(to_cam.normalized(), share)
	var turn := _turn(at, facing, aim)
	if absf(pitch_deg) > 0.01:
		var axis := aim.cross(Vector3.UP).normalized()
		var b := Basis(axis, deg_to_rad(pitch_deg))
		turn = Transform3D(b, at - b * at) * turn
	ml._deltas[head] = turn * dh

## Both hands to the opposite upper arm, one forearm over the other, elbows out and a little down.
func _cross_arms(ml, body: Dictionary) -> void:
	var f: Vector3 = body.f
	var side: Vector3 = body.side
	var chest: Vector3 = body.mid + Vector3.UP * -0.2 + f * 0.17
	for it in [[body.free_arm, body.s_free, 0.0], [body.paddle_arm, body.s_paddle, 0.045]]:
		var s: float = it[1]
		var target: Vector3 = chest - side * s * 0.15 + f * float(it[2]) + Vector3.UP * float(it[2]) * 0.6
		var pole: Vector3 = side * s + Vector3.DOWN * 0.7 + f * 0.25
		_reach(ml, it[0], target, pole, weight)

## The free hand on its own hip, elbow out to the side and a little back.
func _hand_hip(ml, body: Dictionary) -> void:
	var s: float = body.s_free
	var side: Vector3 = body.side
	var target: Vector3 = body.hips + side * s * 0.2 + Vector3.UP * 0.07 - body.f * 0.02
	var pole: Vector3 = side * s - body.f * 0.35
	_reach(ml, body.free_arm, target, pole, weight)

## The free hand pushes a ball down beside the body; it bounces off the court back to the palm.
func _dribble(ml, body: Dictionary) -> void:
	var s: float = body.s_free
	var side: Vector3 = body.side
	var u := fposmod(act_t, BOUNCE) / BOUNCE
	var high := absf(cos(PI * u))            # 1 at the hand, 0 at the court
	var base: Vector3 = body.hips + side * s * 0.17 + body.f * 0.3 + Vector3.UP * 0.1
	var hand: Vector3 = base + Vector3.UP * (-0.05 * high * high)   # the push as the ball meets the palm
	_reach(ml, body.free_arm, hand, side * s - body.f * 0.4 + Vector3.DOWN * 0.2, weight)
	var palm: Vector3 = (ml._deltas.get(body.free_arm.hand_pivot, Transform3D.IDENTITY) * body.free_arm.hand_pivot.global_transform).origin
	var top := palm.y - 0.09
	ball.position = ball.get_parent().to_local(Vector3(palm.x, lerpf(FLOOR_Y + BALL_R, top, high), palm.z) + body.f * 0.03)
	ball.visible = weight > 0.35

## The paddle hand in front of the chest for the toss; returns the paddle's lift this frame (m).
func _paddle_toss(ml, body: Dictionary) -> float:
	var target: Vector3 = body.mid + body.f * 0.3 + Vector3.UP * -0.28 + body.side * body.s_paddle * 0.12
	var lift := _toss_lift()
	target += Vector3.UP * (0.06 * clampf(lift / TOSS_HEIGHT * 3.0, 0.0, 1.0))   # the hand follows it up a little
	_reach(ml, body.paddle_arm, target, body.side * body.s_paddle + Vector3.DOWN, weight)
	return lift

func _toss_u() -> float:
	for start in TOSS_AT:
		var u: float = (act_t - float(start)) / TOSS_TIME
		if u >= 0.0 and u <= 1.0: return u
	return -1.0

func _toss_lift() -> float:
	var u := _toss_u()
	return 0.0 if u < 0.0 else TOSS_HEIGHT * 4.0 * u * (1.0 - u)

## In the air: the shown paddle rises off the hand and flips once about its own middle.
func _toss_paddle(ml, body: Dictionary) -> void:
	var u := _toss_u()
	if u < 0.0: return
	var p = ml._rig._player
	var paddle: Node3D = p.get("paddle_node")
	if paddle == null: return
	var hand_d: Transform3D = ml._deltas.get(body.paddle_arm.hand_pivot, Transform3D.IDENTITY)
	var shown: Transform3D = ml._paddle_aim * hand_d * paddle.global_transform
	var centre: Vector3 = shown * Vector3(0.0, 0.2, 0.0)
	var flip := Basis(body.side.normalized(), TAU * u)
	var toss := Transform3D(Basis.IDENTITY, Vector3.UP * _toss_lift()) * Transform3D(flip, centre - flip * centre)
	ml._paddle_aim = toss * ml._paddle_aim
