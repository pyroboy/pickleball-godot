extends RefCounted
class_name CardMotionLayer
## Visual-only body motion for the pixel cards (docs/POSE_STUDIO_SPEC.md stages 8 and 9).
##
## The card rig draws every joint through PixelCardRig._xf(). This layer holds a world-space
## delta per joint node, rebuilt each rendered frame, and the rig applies it after the
## interpolated read. Nothing here writes a pivot, so gameplay (IK, contact, reach, the meshes
## under BodyPivot) never sees this motion. The paddle skin applies the paddle hand's delta so
## the shown paddle stays in the shown hand.
##
## Motion so far (Stage 9): while running or walking, the free arm swings against the legs and
## the shoulders counter-turn against the hips, both driven by the real feet so they stay in
## step. Only when travelling along the facing (not in a side shuffle). Off during strokes,
## pose editors and between-point carries. While the ball is in play the paddle arm never moves
## (the shown paddle is where gameplay has it); only the free arm swings and the chest turns.
## Stand straight between points (_stand_straight): the gameplay legs keep the athletic crouch;
## the cards lift the body and straighten the knees, feet where they are, and sink back into the
## athletic stance when the next rally is coming.
## Standing leg stances (card_stance.gd): ten of them, each player in their own order; the drawn
## feet step to the stance when the player stops and the hips shift over the weight foot.
## Standing expressions (card_expressions.gd): idle / ready waiting / ready, coloured by mood.
## Partner paddle tap (card_partner_tap.gd) when partners pass within reach after a point.
## Reactions (stage 10, card_reactions.gd): fist pump, bounce, paddle twirl, head drop, played
## at rally end on the paddle arm, torso, head and a small body bob.
## PICKLEBALL_CARD_MOTION=0 turns the layer off (A/B checks).

const SWING_DEG: = 20.0       # free-arm swing at a full stride and full speed
const TWIST_DEG: = 7.0        # shoulder counter-turn at a full stride and full speed
const SPEED_START: = 0.35     # m/s: below this, no gait motion
const SPEED_FULL: = 3.0       # m/s: full amplitude
const STRIDE_REF: = 0.32      # metres of front-back foot split read as a full stride
const WEIGHT_RATE: = 5.0      # 1/s fade in and out
const SPEED_HALF_LIFE: = 0.08
const TAP_TURN_DEG: = 70.0    # chest turn toward the partner for a paddle tap (face each other)
const TAP_HIP_SHARE: = 0.35   # part of that turn the hips take, so the waist doesn't over-twist
# First-person look (pixel_card_rig.gd look_dir): the head turns this far on its own; past it
# the chest, both arms and the paddle turn with the look, and the hips by a share, so the head
# is never twisted far round from the body you see.
const LOOK_FREE_DEG: = 35.0
const LOOK_TORSO_MAX_DEG: = 75.0
const LOOK_HIP_SHARE: = 0.5
const TAP_LEAN_DEG: = 5.0     # lean toward a partner who is farther away (up to 1.7 m)
const TAP_PUSH: = 0.008       # m: the tap's push along the reach (a visible knock)
const HOLD_EASE: = 0.1        # s to switch an arm between free and on the paddle
const HOLD_DIST: = 0.14       # m: a hand this close to the paddle shaft / throat holds it
const STAND_EASE: = 0.35      # s to rise / sink
const STAND_BEND: = 0.997     # hip-to-ankle as a share of leg length when standing (about 9 deg of knee)
const STAND_MAX_RAISE: = 0.20 # m
const STAND_MAX_SHIFT: = 0.15 # m the hips may shift to centre over the feet
const STAND_UPRIGHT_DEG: = 18.0      # the torso comes back this far over the hips (the rally stance leans about 22 deg)
const STAND_RISE_HALF_LIFE: = 0.05   # s: the lift follows the stride this smoothly while walking
const REACT_ARM_STILL: = 0.35 # m/s: up to here a reaction moves the arm fully
const REACT_ARM_WALK: = 0.9   # m/s: from here the arm stays down
# Footwork flow (docs/FOOTWORK_PLAN.md), drawn only: the gameplay split step is under one card pixel.
const FLOW_HOP: = 0.04        # m the feet leave the ground in the split step (gameplay: 0.025 at most)
const FLOW_WIDE: = 0.045      # m each foot lands farther out
const FLOW_STEP: = 0.11       # m the inside foot steps toward the ball on the read (the gravity step)
## Split step by the research (PerfToggles.split_real, docs/FOOTWORK_RESEARCH.md): the feet land
## about SPLIT_WIDTH apart (wide and low), spreading already in the air; on the read the near foot
## pulls in under the body (the gravity step: the body falls toward the ball; stepping the near
## foot out is the jab step, the slowest start: Bragg & Andriacchi 2001); a player already moving
## dips instead of hopping (players split at 0.6-1.9 m/s without stopping: Filipcic et al. 2017).
## Sizes (user, 2026-11-29: "split step and mini split are too subtle"): at 4 cm the hop was
## 1.4 card pixels, the mini split half a pixel. Now the feet leave the floor 10 cm (mini: 5.5),
## the body rises with them, lands into a 7 cm knee bend, and the feet land wider. Larger than
## a real split (2.5-5 cm), so it reads at the size the players are drawn.
const SPLIT_HOP: = 0.10        # m the feet leave the floor
const SPLIT_BODY: = 0.75       # share of the hop the body rises
const SPLIT_LAND_DIP: = 0.07   # m the body sinks into the landing (knees bend), then comes back up
const SPLIT_LAND_TIME: = 0.26  # s
const SPLIT_WIDTH: = 0.88      # m between the feet at the split landing
const SPLIT_WIDE_MAX: = 0.15   # m each foot moves out at most
const FLOW_PULL: = 0.07        # m the near foot pulls in under the body on the read
const SPLIT_FLIGHT: = 0.18     # s in the air: take-off at the opponent's contact, landing 150-200 ms after it (Mecheri et al. 2019; Aviles et al. 2002)
const SPLIT_DIP: = 0.05        # m the body dips on a split taken while moving
const SPLIT_MINI: = 0.55       # share of the hop and the landing left at the kitchen line (5.5 cm)
const SPLIT_DIP_TIME: = 0.22   # s
const FLOW_STEP_LIFT: = 0.035
const GRAVITY_TIME: = 0.30    # s the drop-and-lean into a move lasts
const GRAVITY_DROP: = 0.04    # m the body drops as the inside foot unweights
const GRAVITY_LEAN_DEG: = 7.0 # the body falls toward where it is going
const DIAG_TURN_DEG: = 30.0   # chest turn toward a forward-diagonal run (the V-cut); the hips take DIAG_HIP_SHARE
const DIAG_HIP_SHARE: = 0.6
const WATCH_TURN_DEG: = 14.0  # most the chest turns toward the ball while the other team has it
const WATCH_SHARE: = 0.45     # share of the angle to the ball the chest takes (the head does the rest)
const SHUFFLE_DROP: = 0.055   # m the body sits lower in a fast side shuffle (the feet are wide apart)
const SHUFFLE_EASE: = 0.18    # s to sink / come back up
## Side strides (player_leg_ik.gd SIDE_STRIDE_*) put the feet wider than the gameplay leg meshes
## reach (they stop about 0.49 m out from the body centre). The drawn feet go to their real
## places and the drawn body sits as low as the legs need to reach them, nearly straight: wide,
## stretched legs. Visual only: gameplay bodies, hands and paddle do not move.
const REACH_SHARE: = 0.985      # of the leg's length the drawn leg may reach (1 = locked straight)
const REACH_DROP_MAX: = 0.25    # m the drawn body sits lower at most
const REACH_SINK: = 1.8         # m/s it sinks (2.5 jumped 8 cm a physics tick once strides followed the speed-up)
const REACH_RISE: = 0.7         # m/s it comes back up
const STANCE_LEAN: = 0.8      # share of the way to a foot the hips shift at full weight on it (card_stance.gd)
const SWING_OMEGA: = 28.0     # rad/s: critically damped spring on the swing (no frame pops)

const CardReactionsScript = preload("res://scripts/graphics/card_reactions.gd")
const CardExpressionsScript = preload("res://scripts/graphics/card_expressions.gd")
const CardPartnerTapScript = preload("res://scripts/graphics/card_partner_tap.gd")
const CardStanceScript = preload("res://scripts/graphics/card_stance.gd")
const PaddleSize = preload("res://scripts/paddle_dimensions.gd")

static var _env_off: int = -1

var _rig   # PixelCardRig
var _deltas: Dictionary = {}  # Node3D -> Transform3D, world space, applied on top of the read
var _weight: = 0.0
var _speed: = 0.0
var _stride: = 0.0
var _amt: = 0.0               # sprung swing amount, -1..1
var _amt_v: = 0.0
var _reactions = null         # CardReactions: between-point reactions (stage 10)
var _spin: = 0.0
var _tap_noted: = false
var _tap = null               # CardPartnerTap: partner paddle tap between points
var _tapping: = false
var _expressions = null       # CardExpressions: idle / ready moods while standing
var _expr_amount: = 0.0
var _react_arm: = 1.0          # 0..1 how much of a reaction's arm motion shows (0 while walking)
var _flow_wide: = 0.0          # 0..1 feet landed wide after the split
var _dip_t: = 99.0             # s since a split taken on the move (the body dips for SPLIT_DIP_TIME)
var _dip_serial: = -1          # split landings seen
var _hop_t: = 99.0             # s since the drawn split hop took off
var _pull_foot: = -1           # the foot pulled in by the gravity step (-1: none)
var _pull_w: = 0.0             # 0..1 how far it is pulled in
var _pull_dir: = Vector3.ZERO
var _lunge_step_w: = 0.0       # 0..1 a lunge step from standing is on show
var _wide_feet: Array[float] = [0.0, 0.0]   # 0..1 each foot's own share of the wide split landing
var _wide_out: Array[float] = [0.0, 0.0]    # m each foot lands further out
var _flow_t: = 99.0            # s since the read (the gravity step plays from 0 to GRAVITY_TIME)
var _flow_dir: = Vector3.ZERO  # where the move goes (unit, flat)
var _flow_was_push: = false
var _flow_was_still: = true
var _diag: = 0.0               # deg the chest is turned toward a diagonal run (eased, signed)
var flow: = Vector3.ZERO       # bench: (hop m, gravity drop m, diagonal turn deg)
var _low: = 0.0                # 0..1 how far the body is lowered for a side shuffle
var shuffle_drop: = 0.0        # m lowered this frame (bench)
var _reach_drop: = 0.0          # m the body is lowered so the drawn legs reach wide feet
## Drawn lunge on side strides (user's call, 2026-11-29: "one leg straight and one leg bent"): the
## drawn hips shift toward the lead foot and sit just low enough that the trail leg is straight
## (LUNGE_STRAIGHT of its length) and the lead leg bent (LUNGE_BEND, more on a burst). Two circles
## in the vertical plane along the travel: hip shift s and height solve both leg lengths at once.
const LUNGE_STRAIGHT: = 0.99       # trail leg: hip to ankle over its length (straight)
const LUNGE_BEND: = 0.88           # lead leg on a plain side stride (knee about 57 deg bent)
const LUNGE_BEND_BURST: = 0.80     # lead leg on a burst stride (about 74 deg)
## Weight over the bent leg (user's call): the hips sit at least this share of the way from the
## trail foot to the lead foot (was about 60%); the lead leg bends to fit.
const LUNGE_WEIGHT: = 0.72
const LUNGE_WEIGHT_BURST: = 0.78
const LUNGE_SHIFT_MAX: = 0.30      # m the drawn hips shift toward the lead foot at most
const LUNGE_DROP_LEAD: = 0.04      # m: the weight shift may count on the body sinking this much further
const LUNGE_SPREAD: = Vector2(0.55, 0.85)   # m between the feet: the lunge fades in over this
## A lunge step from standing (player_leg_ik.gd lunge_step_side): less weight shift and knee bend
## than a stride at speed, and the lead knee bends over its toes (forward and a little out), not
## straight out to the side. Before, the hips slid 30 cm over a foot that was 28 cm out and the
## knee folded out past the foot: a sideways squat ("lunge step looks weird").
const LUNGE_WEIGHT_STEP: = 0.60
const LUNGE_BEND_STEP: = 0.93
const LUNGE_KNEE_FORWARD: = 0.75   # share of the lead knee's bend direction taken from the toes
const LUNGE_SHIFT_SPEED: = 0.9     # m/s the drawn hips shift
var _lunge_shift: = 0.0
var _lunge_side: = 0.0             # +1: travelling toward the right hip's side, -1: the left's
var lunge_shift: = 0.0             # m shifted this frame (bench)
var reach_drop: = 0.0           # m lowered this frame for that (bench)
var _stance = null            # CardStance: this player's standing leg stances between points
var _stand_w: = 0.0           # 0 athletic crouch .. 1 standing straight (between points), eased
var _stand_p: = 0.0           # linear progress behind _stand_w
var stand_raise: = 0.0        # m the body is lifted this frame (bench)
var _stand_rise_prev: = 0.0
var _tap_w: = 0.0             # 0..1 how far into a paddle tap this card is (turn or reach)
var _free: Dictionary = {}    # arm -> 1 free .. 0 on the paddle (eased)
var last_channels: Dictionary = {}   # reaction / expression channels applied this frame (bench)
var _paddle_aim: = Transform3D.IDENTITY   # tap: paddle turned about the shown hand toward the partner
var _hang_on: = false          # the paddle hangs from a relaxed hand this frame
var _hang_turn: = Basis.IDENTITY
var _hang_origin: = Vector3.ZERO   # the paddle's grip as gameplay has it
var _hang_hand: Node3D = null
var grip_slip: = 0.0           # m the hanging paddle would have sat off the hand without _reseat_paddle (bench)
var _prev_pos: = Vector3.INF
## Home only (scripts/ui/hero_acts.gd): called as post_hook.call(self, delta) after every other
## motion, so the Home hero's acts can reshape the deltas and the paddle aim. Empty in matches:
## nothing there calls it, so match motion is unchanged.
var post_hook: Callable = Callable()
var _dir: = Vector3.ZERO      # smoothed horizontal travel direction (unit or zero)

func _init(rig) -> void:
	_rig = rig

static func enabled() -> bool:
	if _env_off < 0: _env_off = 1 if OS.get_environment("PICKLEBALL_CARD_MOTION") == "0" else 0
	return _env_off == 0

func clear() -> void:
	_deltas.clear()

func has_motion() -> bool:
	return not _deltas.is_empty()

func apply(n: Node3D, xf: Transform3D) -> Transform3D:
	var d = _deltas.get(n)
	return xf if d == null else d * xf

## The shown paddle's delta: the paddle hand's, plus the tap's turn of the paddle toward the partner.
func paddle_delta(paddle_arm) -> Transform3D:
	if paddle_arm == null: return Transform3D.IDENTITY
	return _paddle_aim * _deltas.get(paddle_arm.hand_pivot, Transform3D.IDENTITY)

## How free each arm is this frame (1 = free, 0 = on the paddle), eased so a hand near the
## paddle does not flicker between the two.
func _update_hold(delta: float, paddle_arm) -> void:
	for name in ["right_arm_node", "left_arm_node"]:
		var arm = _rig._player.get(name)
		if arm == null: continue
		var goal: float = 0.0 if (arm == paddle_arm or _holds_paddle(arm)) else 1.0
		var cur: float = float(_free.get(arm, goal))
		_free[arm] = move_toward(cur, goal, delta / HOLD_EASE) if delta > 0.0 else goal

func _free_w(arm) -> float:
	return float(_free.get(arm, 1.0))

## A hand on the paddle (the grip, or the support hand on the throat in two-handed holds).
func _holds_paddle(arm) -> bool:
	var paddle: Node3D = _rig._player.get("paddle_node")
	if paddle == null or arm == null or arm.get("hand_pivot") == null: return false
	var pxf: Transform3D = paddle.global_transform if (_rig._raw or _rig._tick_read) else paddle.get_global_transform_interpolated()
	var a: Vector3 = pxf.origin
	var b: Vector3 = pxf * Vector3(0.0, 0.42, 0.0)
	var h: Vector3 = _plain(arm.hand_pivot)
	var ab: Vector3 = b - a
	var u: float = clampf((h - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return h.distance_to(a + ab * u) < HOLD_DIST

static func _turn_about(pivot: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var b: = Basis(axis, angle)
	return Transform3D(b, pivot - b * pivot)

## Rebuild the deltas. Call with the deltas cleared, so the rig's reads are the plain ones.
func update(delta: float, swinging: bool, paddle_arm) -> void:
	_deltas.clear()
	_paddle_aim = Transform3D.IDENTITY
	_hang_on = false
	_update_hold(delta, paddle_arm)
	_gait(delta, swinging, paddle_arm)
	_relax_arms(delta, swinging, paddle_arm)
	_react(delta, paddle_arm, swinging)
	_partner_tap(delta, paddle_arm)
	_look_turn()
	_stand_straight(delta, swinging)
	_shuffle_low(delta, swinging)
	_footwork_flow(delta, swinging, paddle_arm)
	_feet_and_knees(delta, swinging)
	_reseat_paddle()
	if post_hook.is_valid(): post_hook.call(self, delta)

## The hanging paddle turns about its grip. The grip was taken when the arm was relaxed, but the
## hand moves again after that (reactions, standing up straight, the hip shift of a stance), so
## the turn is put back on the grip where the hand is finally drawn. Without this the paddle sat
## beside the hand by up to the size of that later move.
func _reseat_paddle() -> void:
	grip_slip = 0.0
	if not _hang_on or _tapping or _hang_hand == null: return
	var hand_delta: Transform3D = _deltas.get(_hang_hand, Transform3D.IDENTITY)
	var grip: Vector3 = hand_delta * _hang_origin
	grip_slip = ((_paddle_aim * hand_delta) * _hang_origin).distance_to(grip)
	_paddle_aim = Transform3D(_hang_turn, grip - _hang_turn * grip)

func _gait(delta: float, swinging: bool, paddle_arm) -> void:
	var player = _rig._player
	var body: Node3D = player.body_pivot
	var bxf: Transform3D = _rig._xf(body)
	if delta > 0.0 and not _rig._raw:
		var pos: = bxf.origin
		if _prev_pos != Vector3.INF:
			var step: = pos - _prev_pos
			step.y = 0.0
			var inst: float = minf(step.length() / delta, 8.0)
			_speed = lerpf(inst, _speed, pow(0.5, delta / SPEED_HALF_LIFE))
			if step.length() > 1e-5:
				_dir = _dir.lerp(step.normalized(), 1.0 - pow(0.5, delta / SPEED_HALF_LIFE))
		_prev_pos = pos
	var between: bool = player.has_method("_between_point_owner") and player._between_point_owner() != null
	var fwd: Vector3 = bxf.basis * player._get_forward_axis()
	fwd.y = 0.0
	if fwd.length_squared() < 1e-6: return
	fwd = fwd.normalized()
	# Arms swing when travelling along the body's facing (run, backpedal), not in a side shuffle.
	var along: float = smoothstep(0.35, 0.8, absf(_dir.dot(fwd)))
	var want: = 0.0
	if enabled() and not _rig._raw and not swinging:
		want = smoothstep(SPEED_START, SPEED_FULL, _speed) * along
	_weight = move_toward(_weight, want, delta * WEIGHT_RATE)
	if _weight < 0.001:
		_amt = 0.0
		_amt_v = 0.0
		return
	var side: = fwd.cross(Vector3.UP).normalized()
	var rleg: Node3D = player.get("right_leg_node")
	var lleg: Node3D = player.get("left_leg_node")
	if rleg == null or lleg == null or rleg.get("foot_pivot") == null or lleg.get("foot_pivot") == null: return
	# +1: left foot forward (right arm forward, right shoulder forward), -1: right foot forward.
	var split: float = (_rig._xf(lleg.foot_pivot).origin - _rig._xf(rleg.foot_pivot).origin).dot(fwd)
	_stride = lerpf(clampf(split / STRIDE_REF, -1.0, 1.0), _stride, pow(0.5, delta / 0.03))
	# Implicit critically damped spring: the foot split can jump when a foot re-plants.
	var w: = SWING_OMEGA
	_amt_v = (_amt_v + w * w * (_stride * _weight - _amt) * delta) / (1.0 + 2.0 * w * delta + w * w * delta * delta)
	_amt += _amt_v * delta
	var amt: float = clampf(_amt, -1.0, 1.0)
	var hips: Node3D = body.get_node_or_null("HipsMesh")
	var torso: Node3D = body.get_node_or_null("TorsoMesh")
	if torso == null: return
	var pivot: Vector3 = _rig._xf(hips if hips else body).origin
	var rarm: Node3D = player.get("right_arm_node")
	var larm: Node3D = player.get("left_arm_node")
	# Twist sign: a positive turn about UP must carry the right shoulder forward.
	var twist: = Transform3D.IDENTITY
	if rarm != null and rarm.get("upper_pivot") != null:
		var r: Vector3 = _rig._xf(rarm.upper_pivot).origin - pivot
		var sgn: float = signf(Vector3.UP.cross(r).dot(fwd))
		if sgn != 0.0: twist = _turn_about(pivot, Vector3.UP, deg_to_rad(TWIST_DEG) * amt * sgn)
	_deltas[torso] = twist
	var head: Node3D = torso.get_node_or_null("HeadMesh")
	# The head stays on the ball: it rides the shoulders' position, not their turn.
	if head != null:
		var hp: Vector3 = _rig._xf(head).origin
		_deltas[head] = Transform3D(Basis.IDENTITY, twist * hp - hp)
	for pair in [[rarm, 1.0], [larm, -1.0]]:
		var arm: Node3D = pair[0]
		if arm == null or arm.get("upper_pivot") == null: continue
		var swing: = Transform3D.IDENTITY
		var free: float = _free_w(arm)
		if free > 0.0 and not between:
			var shoulder: Vector3 = _rig._xf(arm.upper_pivot).origin
			var hand: Vector3 = _rig._xf(arm.hand_pivot).origin
			var sgn: float = signf(side.cross(hand - shoulder).dot(fwd))
			if sgn != 0.0:
				swing = _turn_about(shoulder, side, deg_to_rad(SWING_DEG) * amt * float(pair[1]) * sgn * free)
		var d: = twist * swing
		# Ball in play: the shown paddle and the hands on it stay where gameplay has them.
		if _expressions != null and _expressions.live(): d = Transform3D.IDENTITY.interpolate_with(d, free)
		for n in [arm.upper_pivot, arm.forearm_pivot, arm.hand_pivot]:
			if n != null: _deltas[n] = d

# ------------------------------------------------------------------ reactions (stage 10)

func _plain(n: Node3D) -> Vector3:
	return (n.global_transform if (_rig._raw or _rig._tick_read) else n.get_global_transform_interpolated()).origin

## The reaction playing now ("" when none).
func reaction() -> String:
	return _reactions.current() if _reactions != null and enabled() else ""

## Paddle spin about its shaft this frame, radians (the paddle skin applies it).
func paddle_spin() -> float:
	return _spin

func _react(delta: float, paddle_arm, swinging: bool) -> void:
	_spin = 0.0
	var player = _rig._player
	if _reactions == null: _reactions = CardReactionsScript.new(player)
	if _expressions == null: _expressions = CardExpressionsScript.new(player)
	if _tap == null: _tap = CardPartnerTapScript.new(player)
	if not enabled() or _rig._raw: return
	var ch: Dictionary = _reactions.update(delta)
	# A reaction's arm (fist pump, paddle up) is for a player standing: walking off with the hand
	# in the air and dropping it mid-stride reads wrong (user's call, 2026-11-24). Walking, the
	# arm stays down and only the head and body react.
	if not ch.is_empty():
		var still: float = 1.0 - smoothstep(REACT_ARM_STILL, REACT_ARM_WALK, _speed)
		_react_arm = move_toward(_react_arm, still, delta / 0.25) if delta > 0.0 else still
		for k in ["arm", "elbow", "spin"]:
			if ch.has(k): ch[k] = float(ch[k]) * _react_arm
	else:
		_react_arm = 1.0 - smoothstep(REACT_ARM_STILL, REACT_ARM_WALK, _speed)
	# Standing expressions: fade with travel speed, and give way to reactions, taps, strokes
	# and hands busy with the ball.
	var want: float = 1.0 - smoothstep(0.3, 1.2, _speed)
	if not ch.is_empty() or _tapping or swinging or _tap._hands_busy(player): want = 0.0
	_expr_amount = move_toward(_expr_amount, want, delta / 0.2)
	var ex: Dictionary = _expressions.update(delta, _expr_amount)
	if ch.is_empty(): ch = ex
	elif not ex.is_empty():   # the expression fades out under the reaction (no snap)
		for k in ex: ch[k] = float(ch.get(k, 0.0)) + float(ex[k])
	last_channels = ch
	if ch.is_empty(): return
	# Ball in play: the shown paddle stays exactly where gameplay has it.
	_apply_channels(ch, paddle_arm, _expressions.live() and _reactions.current() == "")

## The standing expression showing now ("" when none).
func expression() -> String:
	return _expressions.current() if _expressions != null and enabled() and _expr_amount > 0.05 else ""

## Channels (card_reactions.gd / card_expressions.gd) -> card deltas, on top of the gait ones.
func _apply_channels(ch: Dictionary, paddle_arm, keep_paddle_arm: bool = false) -> void:
	var player = _rig._player
	var body: Node3D = player.body_pivot
	var torso: Node3D = body.get_node_or_null("TorsoMesh")
	if torso == null: return
	var fwd: Vector3 = body.get_global_transform_interpolated().basis * player._get_forward_axis()
	fwd.y = 0.0
	if fwd.length_squared() < 1e-6: return
	fwd = fwd.normalized()
	var side: = fwd.cross(Vector3.UP).normalized()
	var hips: Node3D = body.get_node_or_null("HipsMesh")
	var hip_p: Vector3 = _plain(hips if hips else body)
	var bob: = Transform3D(Basis.IDENTITY, Vector3.UP * float(ch.bob))
	# Stance turn: the whole player (feet included) stands turned away from square to the net.
	if absf(float(ch.get("turn", 0.0))) > 1e-3: bob = bob * _turn_about(hip_p, Vector3.UP, deg_to_rad(float(ch.turn)))
	# Each turn's sign is found from the joints, so + always means the same thing on screen.
	var lean: = Transform3D.IDENTITY
	if absf(float(ch.torso)) > 1e-3:
		var sgn: float = signf(side.cross(_plain(torso) - hip_p).dot(fwd))
		if sgn != 0.0: lean = _turn_about(hip_p, side, deg_to_rad(float(ch.torso)) * sgn)
	# Sideways lean of the upper body over the hips (weight shifting from foot to foot).
	if absf(float(ch.get("sway", 0.0))) > 1e-3: lean = _turn_about(hip_p, fwd, deg_to_rad(float(ch.sway))) * lean
	var upper: = bob * lean
	var lifted: = upper * Transform3D(Basis.IDENTITY, Vector3.UP * float(ch.get("shrug", 0.0)))
	var add: = func(n: Node3D, d: Transform3D) -> void:
		if n == null: return
		_deltas[n] = d * _deltas.get(n, Transform3D.IDENTITY)
	add.call(body, bob)
	if hips != null: add.call(hips, bob)
	for leg_name in ["right_leg_node", "left_leg_node"]:
		var leg: Node3D = player.get(leg_name)
		if leg != null and leg.get("thigh_pivot") != null:
			for n in [leg.thigh_pivot, leg.shin_pivot, leg.foot_pivot]: add.call(n, bob)
	add.call(torso, upper)
	var head: Node3D = torso.get_node_or_null("HeadMesh")
	if head != null:
		var nod: = Transform3D.IDENTITY
		if absf(float(ch.head)) > 1e-3:
			var sgn: float = signf(side.cross(Vector3.UP).dot(fwd))
			nod = _turn_about(_plain(head), side, deg_to_rad(float(ch.head)) * sgn)
		if absf(float(ch.get("look", 0.0))) > 1e-3:
			var sgn: float = signf(Vector3.UP.cross(fwd).dot(player._get_forehand_axis()))
			if sgn != 0.0: nod = _turn_about(_plain(head), Vector3.UP, deg_to_rad(float(ch.look)) * sgn) * nod
		add.call(head, lifted * nod)
	for arm_name in ["right_arm_node", "left_arm_node"]:
		var arm: Node3D = player.get(arm_name)
		if arm == null or arm.get("upper_pivot") == null: continue
		var keep: float = (1.0 - _free_w(arm)) if keep_paddle_arm else 0.0
		if keep >= 0.999: continue
		var lift: = Transform3D.IDENTITY
		var bend: = Transform3D.IDENTITY
		if arm == paddle_arm:   # the other hand carries the ball between points
			var shoulder: Vector3 = _plain(arm.upper_pivot)
			var elbow: Vector3 = _plain(arm.forearm_pivot)
			var hand: Vector3 = _plain(arm.hand_pivot)
			if absf(float(ch.arm)) > 1e-3:
				var sgn: float = signf(side.cross(hand - shoulder).dot(Vector3.UP))
				if sgn != 0.0: lift = _turn_about(shoulder, side, deg_to_rad(float(ch.arm)) * sgn)
			if absf(float(ch.elbow)) > 1e-3:
				var sgn: float = signf(side.cross(hand - elbow).dot(Vector3.UP))
				if sgn != 0.0: bend = _turn_about(elbow, side, deg_to_rad(float(ch.elbow)) * sgn)
			_spin = deg_to_rad(float(ch.spin))
		var du: Transform3D = (lifted * lift).interpolate_with(Transform3D.IDENTITY, keep)
		var dl: Transform3D = (lifted * lift * bend).interpolate_with(Transform3D.IDENTITY, keep)
		add.call(arm.upper_pivot, du)
		add.call(arm.forearm_pivot, dl)
		add.call(arm.hand_pivot, dl)

# ------------------------------------------------------------------ partner paddle tap

## True while this card taps paddles with its partner.
func tapping() -> bool:
	return _tapping

func _stop_reaction(p) -> void:
	var m = self
	if p != _rig._player:
		var host: Node = p.get_parent()
		var rig: Node = host.get_node_or_null("PixelCards_%d" % p.get_instance_id()) if host != null else null
		m = rig.get("_motion") if rig != null else null
	if m != null and m._reactions != null: m._reactions.stop()

## A big first-person look turns the body: chest, head and arms about the hips, hips by a share.
func _look_turn() -> void:
	var look: Vector3 = _rig.look_dir
	# `look` is as long as the look is level (1 = level, 0 = straight down): a steep look
	# down turns the body less, and not at all near vertical.
	var level: float = smoothstep(0.35, 0.75, look.length())
	if not enabled() or _rig._raw or _tapping or level <= 0.0: return
	var player = _rig._player
	var body: Node3D = player.body_pivot
	var torso: Node3D = body.get_node_or_null("TorsoMesh")
	if torso == null: return
	var fwd: Vector3 = body.get_global_transform_interpolated().basis * player._get_forward_axis()
	fwd.y = 0.0
	if fwd.length_squared() < 1e-6: return
	var need: float = fwd.normalized().signed_angle_to(look.normalized(), Vector3.UP)
	var over: float = absf(need) - deg_to_rad(LOOK_FREE_DEG)
	if over <= 0.0: return
	var yaw: float = signf(need) * minf(over, deg_to_rad(LOOK_TORSO_MAX_DEG)) * level
	var hips: Node3D = body.get_node_or_null("HipsMesh")
	var hip_p: Vector3 = _plain(hips if hips else body)
	var turn: = _turn_about(hip_p, Vector3.UP, yaw)
	var add: = func(n: Node3D, d: Transform3D) -> void:
		if n == null: return
		_deltas[n] = d * _deltas.get(n, Transform3D.IDENTITY)
	add.call(torso, turn)
	if hips != null: add.call(hips, _turn_about(hip_p, Vector3.UP, yaw * LOOK_HIP_SHARE))
	var head: Node3D = torso.get_node_or_null("HeadMesh")
	if head != null:
		# The head goes all the way to the look: the chest's turn, then the rest about the neck.
		var head_fwd: Vector3 = head.get_global_transform_interpolated().basis * player._get_forward_axis()
		head_fwd.y = 0.0
		var own: float = fwd.normalized().signed_angle_to(head_fwd.normalized(), Vector3.UP) if head_fwd.length_squared() > 1e-6 else 0.0
		add.call(head, _turn_about(turn * _plain(head), Vector3.UP, need - own - yaw) * turn)
	for arm_name in ["right_arm_node", "left_arm_node"]:
		var arm: Node3D = player.get(arm_name)
		if arm == null or arm.get("upper_pivot") == null: continue
		for n in [arm.upper_pivot, arm.forearm_pivot, arm.hand_pivot]: add.call(n, turn)

func _partner_tap(delta: float, paddle_arm) -> void:
	_tapping = false
	_tap_w = 0.0
	var player = _rig._player
	if not enabled() or _rig._raw or paddle_arm == null: return
	var tap: Dictionary = _tap.update(delta, _stop_reaction)
	if tap.is_empty():
		_tap_noted = false
		return
	_tapping = true
	var w: float = float(tap.w)
	var tw: float = float(tap.get("turn", w))
	_tap_w = clampf(maxf(w, tw), 0.0, 1.0)
	if tw <= 1e-4 and w <= 1e-4: return
	var body: Node3D = player.body_pivot
	var torso: Node3D = body.get_node_or_null("TorsoMesh")
	if torso == null: return
	var fwd: Vector3 = body.get_global_transform_interpolated().basis * player._get_forward_axis()
	fwd.y = 0.0
	var to_p: Vector3 = tap.partner.global_position - player.global_position
	to_p.y = 0.0
	if fwd.length_squared() < 1e-6 or to_p.length_squared() < 1e-6: return
	# First the chest (and partly the hips) turn to face the partner, then the paddle hand reaches.
	var need: float = fwd.normalized().signed_angle_to(to_p.normalized(), Vector3.UP)
	var limit: float = deg_to_rad(float(tap.turn_deg) if float(tap.get("turn_deg", -1.0)) > 0.0 else TAP_TURN_DEG)
	var yaw: float = clampf(need, -limit, limit) * tw
	var hips: Node3D = body.get_node_or_null("HipsMesh")
	var hip_p: Vector3 = _plain(hips if hips else body)
	var turn: = _turn_about(hip_p, Vector3.UP, yaw)
	# Farther apart: lean toward the partner so the paddles still meet.
	var to_dir: Vector3 = to_p.normalized()
	var lean_deg: float = TAP_LEAN_DEG * clampf((to_p.length() - 0.9) / 0.8, 0.0, 1.0) * tw
	if lean_deg > 0.01:
		var axis: Vector3 = to_dir.cross(Vector3.UP).normalized()
		var sgn: float = signf(axis.cross(_plain(torso) - hip_p).dot(to_dir))
		if sgn != 0.0: turn = _turn_about(hip_p, axis, deg_to_rad(lean_deg) * sgn) * turn
	var add: = func(n: Node3D, d: Transform3D) -> void:
		if n == null: return
		_deltas[n] = d * _deltas.get(n, Transform3D.IDENTITY)
	add.call(torso, turn)
	var hip_share: float = float(tap.hip_share) if float(tap.get("hip_share", -1.0)) > 0.0 else TAP_HIP_SHARE
	if hips != null: add.call(hips, _turn_about(hip_p, Vector3.UP, yaw * hip_share))
	var head: Node3D = torso.get_node_or_null("HeadMesh")
	if head != null: add.call(head, turn)
	# Everything from here starts from the arm and paddle as they are drawn now (hanging at the
	# side between points), so the reach grows out of that and comes back to it.
	var paddle: Node3D = player.get("paddle_node")
	if paddle == null: return
	var pxf: Transform3D = paddle.get_global_transform_interpolated()
	var base: Transform3D = _deltas.get(paddle_arm.hand_pivot, Transform3D.IDENTITY)
	var hang: Transform3D = _paddle_aim
	var meet: Vector3 = Vector3(tap.target)
	var shoulder: Vector3 = turn * _plain(paddle_arm.upper_pivot)
	var grip0: Vector3 = turn * base * pxf.origin
	var from: Vector3 = grip0 - shoulder
	var to_meet: Vector3 = meet - shoulder
	var span: float = to_meet.length()
	var arm_len: float = from.length()
	var reach: float = PaddleSize.LENGTH   # grip to tip
	if arm_len < 1e-3 or span < 1e-3: return
	# A casual reach: the arm keeps its length and stays below the line to the meeting point, far
	# enough that the paddle, angled up from the grip, ends exactly there: shoulder, grip and tip
	# make a triangle, so the two tips really touch. Too close or too far for the triangle: the
	# grip goes on the line and the tips come as near as they can.
	var along: Vector3 = to_meet / span
	var grip_goal: Vector3 = shoulder + along * arm_len
	var down: Vector3 = along.cross(along.cross(Vector3.UP))
	if span > absf(arm_len - reach) + 0.01 and span < arm_len + reach - 0.01 and down.length_squared() > 1e-6:
		down = down.normalized() * (1.0 if down.y < 0.0 else -1.0)
		var cos_drop: float = clampf((arm_len * arm_len + span * span - reach * reach) / (2.0 * arm_len * span), -1.0, 1.0)
		grip_goal = shoulder + (along * cos_drop + down * sqrt(1.0 - cos_drop * cos_drop)) * arm_len
	var to: Vector3 = grip_goal - shoulder
	var qa: = Basis(Quaternion.IDENTITY.slerp(Quaternion(from.normalized(), to.normalized()), w))
	var aim: = Transform3D(qa, shoulder - qa * shoulder)
	for arm_name in ["right_arm_node", "left_arm_node"]:
		var arm: Node3D = player.get(arm_name)
		if arm == null or arm.get("upper_pivot") == null: continue
		var d: Transform3D = (aim * turn) if arm == paddle_arm else turn
		for n in [arm.upper_pivot, arm.forearm_pivot, arm.hand_pivot]: add.call(n, d)
	# The paddle turns about the grip until its tip is on the meeting point; at the touch it
	# pushes a few millimetres on, into the partner's paddle.
	var carry: Transform3D = aim * turn
	var grip: Vector3 = aim * grip0
	var shaft: Vector3 = (carry * hang * base).basis * pxf.basis.y
	var want: Vector3 = meet - grip
	if shaft.length_squared() < 1e-8 or want.length_squared() < 1e-8: return
	var qp: = Basis(Quaternion.IDENTITY.slerp(Quaternion(shaft.normalized(), want.normalized()), w))
	var push: = Transform3D(Basis.IDENTITY, want.normalized() * TAP_PUSH * float(tap.nudge))
	_paddle_aim = push * Transform3D(qp, grip - qp * grip) * carry * hang * carry.affine_inverse()
	# Once per tap, at the touch: where the drawn paddle tip is (the partner's note gives the other).
	if _tap._t >= CardPartnerTap.TAP_AT and not _tap_noted:
		_tap_noted = true
		var tip: Vector3 = paddle_delta(paddle_arm) * (pxf * Vector3(0, reach, 0))
		PerfMonitor.note("partner_tap", {"step": "reach", "tip": tip, "tip_gap": tip.distance_to(meet), "tip_height": tip.y - PickleballConstants.FLOOR_Y,
			"hand_height": (carry * base * _plain(paddle_arm.hand_pivot)).y - PickleballConstants.FLOOR_Y, "need_deg": rad_to_deg(need), "turn_deg": rad_to_deg(yaw), "busy": bool(tap.get("busy", false))})

# ------------------------------------------------------------------ arms down between points

const RELAX_EASE: = 0.3        # s for an arm to drop / come back up
const RELAX_SWING_DEG: = 16.0  # walking: the hanging arms swing against the legs
const RELAX_SWAY_DEG: = 2.5    # standing: a slow idle sway
var _relax: Dictionary = {}    # arm -> 0 as posed .. 1 hanging at the side (eased)
var _relax_t: = 0.0

## Bench: (paddle arm hang 0..1, free arm hang 0..1, code). Code: 0 hanging allowed, 1 no
## between-point, 2 IDLE / SET_SERVE, 3 ball action, 4 swinging / off.
func arm_state(paddle_arm) -> Vector3:
	var player = _rig._player
	var pr: = 0.0
	var fr: = 0.0
	for name in ["right_arm_node", "left_arm_node"]:
		var arm = player.get(name)
		if arm == null: continue
		if arm == paddle_arm: pr = float(_relax.get(arm, 0.0))
		else: fr = float(_relax.get(arm, 0.0))
	var code: = 0.0
	var bpc = player._between_point_owner() if player.has_method("_between_point_owner") else null
	if bpc == null: code = 1.0
	elif str(bpc.get("phase")) in ["IDLE", "SET_SERVE"]: code = 2.0
	elif _ball_action_playing(bpc): code = 3.0
	return Vector3(pr, fr, code)

## 1 when this arm has nothing to do: the point is over and it is not handling the ball,
## celebrating or getting set for the serve.
func _relax_goal(arm, paddle_arm, swinging: bool) -> float:
	var player = _rig._player
	if not enabled() or _rig._raw or swinging or not player.has_method("_between_point_owner"): return 0.0
	var bpc = player._between_point_owner()
	if bpc == null: return 0.0
	var ph: String = str(bpc.get("phase"))
	if ph in ["IDLE", "SET_SERVE"]: return 0.0
	# A ball action (pickup / throw / catch / carry) is an authored Pose Studio pose for both
	# arms: it plays as authored, never hung at the sides.
	if _ball_action_playing(bpc):
		# A helper walking to their spot before the ball comes has nothing in their hands yet:
		# arms down while they walk, the authored pose once they stand (user's call, 2026-11-24:
		# hands up while walking reads as robot arms). The carrier keeps the carry pose.
		# The same for the carrier's paddle arm: the other hand has the ball, the paddle swings low.
		var carrier: bool = bpc.index_for_actor(player) == int(bpc.get("_carry_team"))
		if ph in ["HELPER_WAIT", "CARRY"] and (not carrier or arm == paddle_arm):
			return smoothstep(REACT_ARM_STILL, REACT_ARM_WALK, _speed)
		# Stepping under a pass or into a throw: the free hand does the work, the paddle stays low.
		if arm == paddle_arm: return smoothstep(REACT_ARM_STILL, REACT_ARM_WALK, _speed)
		return 0.0
	# A reaction owns the paddle arm only while it shows on it (standing). Walking, the reaction's
	# arm is off (_react_arm), so the arm hangs and swings like the other one instead of staying
	# frozen in the ready guard with a bent elbow.
	if arm == paddle_arm: return (1.0 - _react_arm) if _reactions != null and _reactions.current() != "" else 1.0
	return 1.0

## True while this player plays a ball action between points (handles the ball, or holds it).
func _ball_action_playing(bpc = null) -> bool:
	var player = _rig._player
	if bpc == null:
		if not player.has_method("_between_point_owner"): return false
		bpc = player._between_point_owner()
	if bpc == null: return false
	var ph: String = str(bpc.get("phase"))
	if ph in ["IDLE", "SET_SERVE"]: return false
	var idx: int = bpc.index_for_actor(player)
	if idx < 0: return false
	if idx == int(bpc.get("_carry_team")): return true
	var handlers: Array = [int(bpc.get("retriever")), int(bpc.get("server")), int(bpc.get("catcher"))]
	return idx in handlers and (ph in CardPartnerTap.BUSY_PHASES or ph == "HELPER_WAIT")

## Between points the gameplay pose keeps the ready guard (paddle up, free hand out in front).
## The cards let both arms hang at the sides instead: the upper arm drops from the shoulder,
## the forearm follows with a slight bend, the paddle points down along the leg. Walking, the
## arms swing against the legs; standing, they sway a little.
func _relax_arms(delta: float, swinging: bool, paddle_arm) -> void:
	var player = _rig._player
	_relax_t += delta
	var body: Node3D = player.body_pivot
	var fwd: Vector3 = body.get_global_transform_interpolated().basis * player._get_forward_axis()
	fwd.y = 0.0
	if fwd.length_squared() < 1e-6: return
	fwd = fwd.normalized()
	var side: = fwd.cross(Vector3.UP).normalized()
	var hips: Node3D = body.get_node_or_null("HipsMesh")
	var centre: Vector3 = _plain(hips if hips else body)
	var seed_phase: float = float(player.get_instance_id() % 97)
	for pair in [[player.get("right_arm_node"), 1.0], [player.get("left_arm_node"), -1.0]]:
		var arm: Node3D = pair[0]
		if arm == null or arm.get("upper_pivot") == null: continue
		var cur: float = float(_relax.get(arm, 0.0))
		cur = move_toward(cur, _relax_goal(arm, paddle_arm, swinging), delta / RELAX_EASE) if delta > 0.0 else cur
		_relax[arm] = cur
		if cur <= 0.001: continue
		var r: float = smoothstep(0.0, 1.0, cur)
		var shoulder: Vector3 = _plain(arm.upper_pivot)
		var elbow: Vector3 = _plain(arm.forearm_pivot)
		var hand: Vector3 = _plain(arm.hand_pivot)
		var out: Vector3 = side * signf((shoulder - centre).dot(side))
		# Swing with the stride (the gait's own measure), plus the idle sway.
		var swing: float = deg_to_rad(RELAX_SWING_DEG * clampf(_amt, -1.0, 1.0) * float(pair[1])
			+ RELAX_SWAY_DEG * sin(_relax_t * 1.5 + seed_phase + float(pair[1])))
		var rock: = Basis(side, swing)
		var upper_to: Vector3 = rock * (Vector3.DOWN + out * 0.10 + fwd * 0.04).normalized()
		var fore_to: Vector3 = rock * (Vector3.DOWN + out * 0.04 + fwd * 0.22).normalized()
		var t1: = Transform3D.IDENTITY
		if (elbow - shoulder).length_squared() > 1e-6:
			var b1: = Basis(Quaternion.IDENTITY.slerp(Quaternion((elbow - shoulder).normalized(), upper_to), r))
			t1 = Transform3D(b1, shoulder - b1 * shoulder)
		var elbow1: Vector3 = t1 * elbow
		var hand1: Vector3 = t1 * hand
		var t2: = t1
		if (hand1 - elbow1).length_squared() > 1e-6:
			var b2: = Basis(Quaternion.IDENTITY.slerp(Quaternion((hand1 - elbow1).normalized(), fore_to), r))
			t2 = Transform3D(b2, elbow1 - b2 * elbow1) * t1
		# Under whatever the gait already put on the arm (the shoulders' counter-turn).
		_deltas[arm.upper_pivot] = _deltas.get(arm.upper_pivot, Transform3D.IDENTITY) * t1
		_deltas[arm.forearm_pivot] = _deltas.get(arm.forearm_pivot, Transform3D.IDENTITY) * t2
		_deltas[arm.hand_pivot] = _deltas.get(arm.hand_pivot, Transform3D.IDENTITY) * t2
		if arm == paddle_arm:   # the paddle hangs from the hand, tip down and a little forward
			var paddle: Node3D = player.get("paddle_node")
			if paddle != null:
				var pxf: Transform3D = paddle.get_global_transform_interpolated()
				var hd: Transform3D = _deltas[arm.hand_pivot]
				var grip: Vector3 = hd * pxf.origin
				var shaft: Vector3 = hd.basis * pxf.basis.y
				if shaft.length_squared() > 1e-8:
					var bp: = Basis(Quaternion.IDENTITY.slerp(Quaternion(shaft.normalized(), rock * (Vector3.DOWN + fwd * 0.30 + out * 0.05).normalized()), r))
					_paddle_aim = Transform3D(bp, grip - bp * grip)
					_hang_on = true
					_hang_turn = bp
					_hang_origin = pxf.origin
					_hang_hand = arm.hand_pivot

# ------------------------------------------------------------------ stand straight between points

## True when this frame's legs are drawn straightened (0..1 weight above 0).
func standing() -> float:
	return _stand_w

func _drawn(n: Node3D) -> Vector3:
	var p: Vector3 = _plain(n)
	var d = _deltas.get(n)
	return p if d == null else d * p

## The torso and head come back over the hips (the rally stance leans forward, which reads as a
## slouch on a player standing or walking about). The arms ride the shoulders and keep hanging
## as they were. Not during a paddle tap: the reach is measured from the leaning shoulder.
func _stand_upright(weight: float) -> void:
	if weight <= 1e-3: return
	var player = _rig._player
	var body: Node3D = player.body_pivot
	var torso: Node3D = body.get_node_or_null("TorsoMesh")
	if torso == null: return
	var fwd: Vector3 = body.get_global_transform_interpolated().basis * player._get_forward_axis()
	fwd.y = 0.0
	if fwd.length_squared() < 1e-6: return
	fwd = fwd.normalized()
	var side: = fwd.cross(Vector3.UP).normalized()
	var hips: Node3D = body.get_node_or_null("HipsMesh")
	var hip_p: Vector3 = _drawn(hips if hips else body)
	var sgn: float = signf(side.cross(_drawn(torso) - hip_p).dot(fwd))
	if sgn == 0.0: return
	var back: = _turn_about(hip_p, side, -deg_to_rad(STAND_UPRIGHT_DEG) * weight * sgn)
	var arm_moves: Array = []
	for name in ["right_arm_node", "left_arm_node"]:
		var arm = player.get(name)
		if arm == null or arm.get("upper_pivot") == null: continue
		var shoulder: Vector3 = _drawn(arm.upper_pivot)
		arm_moves.append([arm, Transform3D(Basis.IDENTITY, back * shoulder - shoulder)])
	_deltas[torso] = back * _deltas.get(torso, Transform3D.IDENTITY)
	var head: Node3D = torso.get_node_or_null("HeadMesh")
	if head != null: _deltas[head] = back * _deltas.get(head, Transform3D.IDENTITY)
	for it in arm_moves:
		for n in [it[0].upper_pivot, it[0].forearm_pivot, it[0].hand_pivot]:
			if n != null: _deltas[n] = it[1] * _deltas.get(n, Transform3D.IDENTITY)

## Footwork flow while the ball is in play (docs/FOOTWORK_PLAN.md). Drawn only.
##   split step    the hop shows (feet and body up), and the feet land a little wider
##   gravity step  when the direction is read (split push_off), or on any start from standing,
##                 the inside foot lifts and lands toward the ball while the body drops and
##                 leans that way: falling into the move instead of pushing straight sideways
##   diagonal run  hips and chest turn toward a forward-diagonal run (the V-cut at the net)
## The hands and the paddle stay where gameplay has them.
func _footwork_flow(delta: float, swinging: bool, paddle_arm) -> void:
	flow = Vector3.ZERO
	var player = _rig._player
	var on: bool = enabled() and not _rig._raw and _stand_w <= 0.01 and not _tapping \
		and not (player.has_method("_between_point_owner") and player._between_point_owner() != null)
	var split: Dictionary = {}
	var pc = player.get("pose_controller")
	if on and pc != null and pc.get("split_step") != null: split = pc.split_step.sample()
	var phase: String = str(split.get("phase", "ready"))
	var body: Node3D = player.body_pivot
	var fwd: Vector3 = body.get_global_transform_interpolated().basis * player._get_forward_axis()
	fwd.y = 0.0
	if fwd.length_squared() < 1e-6: return
	fwd = fwd.normalized()
	# --- triggers
	var push: bool = phase == "push_off"
	var read_dir: Vector3 = split.get("direction", Vector3.ZERO)
	if on and push and not _flow_was_push and read_dir.length_squared() > 1e-4:
		_flow_t = 0.0
		_flow_dir = Vector3(read_dir.x, 0.0, read_dir.z).normalized()
	elif on and not swinging and _flow_was_still and _speed > 0.5 and _dir.length_squared() > 0.5 and _flow_t > GRAVITY_TIME:
		_flow_t = 0.0   # a start from standing, without a split
		_flow_dir = _dir.normalized()
	_flow_was_push = push
	if _speed < 0.15: _flow_was_still = true
	# The start is used up only once it could have fired. The travel direction is eased in, and
	# on many starts it was not yet set on the frame the speed passed 0.5: the start was thrown
	# away and no gravity step played (footwork course: it showed on a flick right but not left,
	# on a slow side step but not a walk forward). Now the start waits for the direction.
	elif _speed > 0.5 and (_dir.length_squared() > 0.5 or not PerfToggles.split_real): _flow_was_still = false
	if delta > 0.0: _flow_t += delta
	var real: bool = PerfToggles.split_real
	var wide_phases: Array = ["split_unweight", "split_land", "push_off"] if real else ["split_land", "push_off"]
	_flow_wide = move_toward(_flow_wide, 1.0 if on and phase in wide_phases else 0.0, delta / (0.10 if real else 0.07)) if delta > 0.0 else 0.0
	# A split taken on the move: no hop (the feet are stepping), the body dips and comes back.
	# The gameplay split (split_step_timing.gd) is over 25 ms after the contact and only when the
	# swing was seen coming; its landing count ticks at about the contact either way. The drawn
	# hop starts there: up at the contact, down SPLIT_FLIGHT later. (Timing the gameplay feet
	# that way held them 150 ms longer: stretched contacts 4.3% -> 7.1%, bench split1.)
	var landings: int = int(split.get("landing_serial", _dip_serial))
	if real and on and landings != _dip_serial and _dip_serial >= 0:
		if _speed > 0.3: _dip_t = 0.0
		else: _hop_t = 0.0
	_dip_serial = landings
	if delta > 0.0:
		_dip_t += delta
		_hop_t += delta
	var in_air: bool = real and on and _hop_t < SPLIT_FLIGHT
	if real and on and _hop_t < SPLIT_FLIGHT + 0.25: _flow_wide = move_toward(_flow_wide, 1.0, delta / 0.10) if delta > 0.0 else _flow_wide
	var dip: float = SPLIT_DIP * sin(PI * clampf(_dip_t / SPLIT_DIP_TIME, 0.0, 1.0)) if real and on and _dip_t < SPLIT_DIP_TIME else 0.0
	var hop: float = FLOW_HOP * clampf(float(split.get("foot_lift", 0.0)) / 0.025, 0.0, 1.0) if on else 0.0
	if real:
		# The gameplay feet's own small lift before the contact is drawn as staying down (the
		# sink before take-off); the hop shown is the one after the contact.
		# Mini split (PerfToggles.split_mini): near the kitchen line the heels barely leave the ground.
		var size: float = 1.0
		if PerfToggles.split_mini:
			var from_net: float = absf(player.global_position.z) - PickleballConstants.NON_VOLLEY_ZONE
			size = lerpf(SPLIT_MINI, 1.0, smoothstep(0.6, 3.0, from_net))
		hop = (SPLIT_HOP * size * sin(PI * clampf(_hop_t / SPLIT_FLIGHT, 0.0, 1.0)) if in_air else 0.0) - (clampf(float(split.get("foot_lift", 0.0)), 0.0, 0.025) if on else 0.0)
		# Landing: the body sinks into bent knees and comes back up.
		if on and _hop_t >= SPLIT_FLIGHT and _hop_t < SPLIT_FLIGHT + SPLIT_LAND_TIME:
			dip += SPLIT_LAND_DIP * size * sin(PI * (_hop_t - SPLIT_FLIGHT) / SPLIT_LAND_TIME)
	var g: float = sin(PI * clampf(_flow_t / GRAVITY_TIME, 0.0, 1.0)) if on and not swinging and _flow_t < GRAVITY_TIME else 0.0
	# --- diagonal turn
	var want_turn: = 0.0
	if on and not swinging and _dir.length_squared() > 0.5:
		var ang: float = fwd.signed_angle_to(_dir.normalized(), Vector3.UP)
		if cos(ang) > 0.2:   # forward diagonals only: retreats keep facing the play
			want_turn = clampf(rad_to_deg(ang), -DIAG_TURN_DEG, DIAG_TURN_DEG) * absf(sin(2.0 * ang)) * smoothstep(1.2, 2.6, _speed)
	# Watching the ball: while the other team has it, hips and chest turn a little toward it
	# (the head already follows it, player_head_gaze.gd), so a pair reads as tracking the hitter.
	if on and not swinging:
		var ball = player._get_ball_ref() if player.has_method("_get_ball_ref") else null
		if ball != null and ball.is_in_play and ball.last_hit_by == player.player_num:
			var to_ball: Vector3 = ball.get_global_transform_interpolated().origin - body.get_global_transform_interpolated().origin
			to_ball.y = 0.0
			if to_ball.length_squared() > 1.0 and to_ball.dot(fwd) > 0.0:
				want_turn += clampf(rad_to_deg(fwd.signed_angle_to(to_ball.normalized(), Vector3.UP)) * WATCH_SHARE, -WATCH_TURN_DEG, WATCH_TURN_DEG)
	_diag = lerpf(want_turn, _diag, pow(0.5, delta / 0.09)) if delta > 0.0 else want_turn
	flow = Vector3(hop, GRAVITY_DROP * g + dip, _diag)
	if absf(hop) <= 1e-4 and g <= 1e-3 and _flow_wide <= 1e-3 and absf(_diag) < 0.3 and dip <= 1e-4 and maxf(_wide_feet[0], _wide_feet[1]) <= 1e-3 and _pull_foot < 0: return
	var legs: Array = []
	for name in ["right_leg_node", "left_leg_node"]:
		var leg = player.get(name)
		if leg == null or leg.get("thigh_pivot") == null or leg.get("shin_pivot") == null or leg.get("foot_pivot") == null: return
		legs.append([leg, _drawn(leg.thigh_pivot), _drawn(leg.shin_pivot), _drawn(leg.foot_pivot)])
	var add: = func(n: Node3D, d: Transform3D) -> void:
		if n == null: return
		_deltas[n] = d * _deltas.get(n, Transform3D.IDENTITY)
	var hips: Node3D = body.get_node_or_null("HipsMesh")
	var torso: Node3D = body.get_node_or_null("TorsoMesh")
	var hip_p: Vector3 = _drawn(hips if hips else body)
	# --- body: up with the hop, down and leaning with the gravity step, turned for a diagonal
	var lift: = Transform3D(Basis.IDENTITY, Vector3.UP * ((hop * (SPLIT_BODY if real else 0.6) if hop > 0.0 else hop) - GRAVITY_DROP * g - dip))
	var lean: = Transform3D.IDENTITY
	if g > 1e-3 and _flow_dir.length_squared() > 0.5:
		lean = _turn_about(hip_p, Vector3.UP.cross(_flow_dir).normalized(), deg_to_rad(GRAVITY_LEAN_DEG) * g)
	var turn: = _turn_about(hip_p, Vector3.UP, deg_to_rad(_diag))
	var hip_turn: = _turn_about(hip_p, Vector3.UP, deg_to_rad(_diag * DIAG_HIP_SHARE))
	var upper: = lift * lean * turn
	add.call(body, lift)
	add.call(hips, lift * hip_turn)
	if torso != null:
		var head: Node3D = torso.get_node_or_null("HeadMesh")
		# The head stays on the ball: it rides the shoulders' position, not their turn.
		if head != null:
			var hp: Vector3 = _drawn(head)
			add.call(head, Transform3D(Basis.IDENTITY, upper * hp - hp))
		add.call(torso, upper)
	for name in ["right_arm_node", "left_arm_node"]:
		var arm = player.get(name)
		if arm == null or arm.get("upper_pivot") == null: continue
		var free: float = _free_w(arm) if arm != paddle_arm else 0.0
		add.call(arm.upper_pivot, upper)                                              # the shoulder goes with the chest
		add.call(arm.forearm_pivot, Transform3D.IDENTITY.interpolate_with(upper, lerpf(0.5, 1.0, free)))
		if free > 0.0: add.call(arm.hand_pivot, Transform3D.IDENTITY.interpolate_with(upper, free))
	# --- feet: up with the hop, landed wider, the inside foot stepping toward the ball
	var mid: Vector3 = (legs[0][3] + legs[1][3]) * 0.5
	var side_axis: Vector3 = legs[0][1] - legs[1][1]
	side_axis.y = 0.0
	side_axis = side_axis.normalized() if side_axis.length_squared() > 1e-6 else fwd.cross(Vector3.UP)
	var inside: int = -1
	if g > 1e-3: inside = 0 if (legs[0][3] - mid).dot(_flow_dir) >= (legs[1][3] - mid).dot(_flow_dir) else 1
	var u: float = clampf(_flow_t / (GRAVITY_TIME * 0.5), 0.0, 1.0)
	var back: float = 1.0 - smoothstep(0.55, 1.0, _flow_t / GRAVITY_TIME)   # the gameplay feet take over
	var wide_each: float = FLOW_WIDE
	if real: wide_each = clampf((SPLIT_WIDTH - absf((legs[0][3] - legs[1][3]).dot(side_axis))) * 0.5, 0.0, SPLIT_WIDE_MAX)
	var leg_ik = player.get("leg_ik")
	for i in 2:
		# Each foot moves out, and back in, only while it is in the air (the drawn hop, or its own
		# next step): a planted foot holds its wide place. Before, the feet slid back in along the
		# floor 0.3 s after landing (footwork course: 8% of planted ticks sliding, standing).
		var wide_now: float = _flow_wide
		if real and delta > 0.0:
			var foot_free: bool = hop > 0.004 or (leg_ik != null and not bool(leg_ik.right_foot_locked if i == 0 else leg_ik.left_foot_locked))
			if foot_free or not on: _wide_feet[i] = move_toward(_wide_feet[i], _flow_wide if on else 0.0, delta / 0.08)
			if wide_each > 0.001: _wide_out[i] = lerpf(_wide_out[i], wide_each, 1.0 if _wide_feet[i] < 0.02 else 0.0)   # how far out is fixed at take-off
			wide_now = _wide_feet[i]
		var move: Vector3 = Vector3.UP * hop + side_axis * ((_wide_out[i] if real else wide_each) * wide_now * (1.0 if i == 0 else -1.0))
		if real:
			# The near foot pulls in under the body (gravity step): a lifted drawn step for the first
			# half of GRAVITY_TIME. It then holds its place while planted and gives the offset back
			# only once the foot is in the air again. (Fading it on a clock slid the planted foot
			# 2-3 cm a tick: footwork course, 4-8% of planted ticks on every start.)
			if _pull_foot < 0 and inside >= 0 and _flow_t < GRAVITY_TIME * 0.5:
				_pull_foot = inside
				_pull_dir = _flow_dir
			if i == _pull_foot:
				var planted_now: bool = leg_ik != null and bool(leg_ik.right_foot_locked if i == 0 else leg_ik.left_foot_locked)
				if _flow_t < GRAVITY_TIME * 0.5: _pull_w = maxf(_pull_w, smoothstep(0.0, 1.0, u))   # never back out while planted (a new start on a foot still held)
				elif delta > 0.0 and (not planted_now or not on): _pull_w = move_toward(_pull_w, 0.0, delta / 0.06)
				move += -_pull_dir * FLOW_PULL * _pull_w + Vector3.UP * (FLOW_STEP_LIFT * sin(PI * u) if _flow_t < GRAVITY_TIME * 0.5 else 0.0)
				if _pull_w <= 0.001 and _flow_t >= GRAVITY_TIME * 0.5: _pull_foot = -1
		elif i == inside:
			move += (_flow_dir * FLOW_STEP * smoothstep(0.0, 1.0, u) + Vector3.UP * FLOW_STEP_LIFT * sin(PI * u)) * back   # the old way: the near foot steps out
		var leg = legs[i][0]
		if move.length_squared() > 1e-10: add.call(leg.foot_pivot, Transform3D(Basis.IDENTITY, move))
		# Knee: two-bone placement from the moved hip to the moved ankle, bending the way it did.
		var hip_d: Transform3D = lift * hip_turn
		add.call(leg.thigh_pivot, hip_d)
		var hip: Vector3 = hip_d * legs[i][1]
		var ankle: Vector3 = legs[i][3] + move
		var l1: float = _plain(leg.thigh_pivot).distance_to(_plain(leg.shin_pivot))
		var l2: float = _plain(leg.shin_pivot).distance_to(_plain(leg.foot_pivot))
		var axis: Vector3 = ankle - hip
		var d: float = clampf(axis.length(), 1e-4, l1 + l2 - 1e-4)
		var dir: Vector3 = axis.normalized()
		var pole: Vector3 = legs[i][2] - legs[i][1]
		pole -= dir * pole.dot(dir)
		if pole.length_squared() < 1e-8: continue
		pole = pole.normalized()
		var a: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var knee: Vector3 = hip + dir * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
		_deltas[leg.shin_pivot] = Transform3D(Basis.IDENTITY, knee - legs[i][2]) * _deltas.get(leg.shin_pivot, Transform3D.IDENTITY)

## Side shuffle: the gameplay feet are wide apart, so the drawn body sits a little lower over
## them (hips, torso, head and shoulders down; knees re-bent to the planted feet). The hands
## and the paddle stay exactly where gameplay has them: the ball is in play.
func _shuffle_low(delta: float, swinging: bool) -> void:
	shuffle_drop = 0.0
	reach_drop = 0.0
	var player = _rig._player
	var feet = player.get("leg_ik")
	var want: = 0.0
	if enabled() and not _rig._raw and not swinging and feet != null and str(feet.get("locomotion_state")) in ["lateral_shuffle", "retreat_shuffle"] and _stand_w <= 0.01:
		want = smoothstep(1.0, 1.8, _speed)
	_low = move_toward(_low, want, delta / SHUFFLE_EASE) if delta > 0.0 else want
	var legs: Array = []
	for name in ["right_leg_node", "left_leg_node"]:
		var leg = player.get(name)
		if leg == null or leg.get("thigh_pivot") == null or leg.get("shin_pivot") == null or leg.get("foot_pivot") == null: return
		legs.append([leg, _drawn(leg.thigh_pivot), _drawn(leg.shin_pivot), _drawn(leg.foot_pivot)])
	# Side strides: each drawn foot goes to where the feet really are, and the body sits as low
	# as the farther leg needs to reach it.
	var stride: float = 0.0
	if enabled() and not _rig._raw and feet != null: stride = clampf(float(feet.get("side_stride_recent")), 0.0, 1.0)
	var step_lunge: bool = enabled() and not _rig._raw and feet != null and int(feet.get("lunge_step_side")) != 0
	_lunge_step_w = move_toward(_lunge_step_w, 1.0 if step_lunge else 0.0, delta / 0.15) if delta > 0.0 else (1.0 if step_lunge else 0.0)
	# Feet stay planted (docs/FOOTWORK_RESEARCH.md): in every move, not only side strides, the drawn
	# foot is where the foot really stands. The hidden mesh leg pulls a foot it cannot reach along
	# with the body: runs and backpedals drew 10-20% of planted frames sliding. Not while standing
	# straight between points (the standing stances place the drawn feet themselves).
	var real_w: float = stride
	if PerfToggles.feet_stay_planted and enabled() and not _rig._raw and feet != null and bool(feet.get("feet_initialized")):
		real_w = maxf(real_w, 1.0 - smoothstep(0.0, 0.3, _stand_w))
	var need: = 0.0
	for i in 2:
		var it: Array = legs[i]
		var off: = Vector3.ZERO
		if real_w > 0.0:
			var real: Vector3 = feet.right_foot_smooth if i == 0 else feet.left_foot_smooth
			off = real - _plain(it[0].foot_pivot)   # same clock as the drawn joints: a planted foot is drawn exactly where it stands
			# Height too: a mesh leg that cannot reach its foot holds it up off the floor (the drawn
			# trail foot hovered up to 11 cm while planted). Off: the old flat offset.
			if not PerfToggles.feet_stay_planted: off.y = 0.0
			off *= smoothstep(0.0, 1.0, real_w)
		it.append(off)
		if off.length_squared() < 1e-6: continue
		var reach: float = (_plain(it[0].thigh_pivot).distance_to(_plain(it[0].shin_pivot)) + _plain(it[0].shin_pivot).distance_to(_plain(it[0].foot_pivot))) * REACH_SHARE
		var ankle: Vector3 = it[3] + off
		var flat: float = Vector2(ankle.x - it[1].x, ankle.z - it[1].z).length()
		var height: float = sqrt(maxf(reach * reach - flat * flat, 0.0))
		need = maxf(need, (it[1].y - ankle.y) - height)
	# The lunge: what shift and drop make the trail leg straight and the lead leg bent.
	var shift_goal: = 0.0
	var across: Vector3 = legs[0][1] - legs[1][1]   # right hip minus left hip
	across.y = 0.0
	if stride > 0.0 and PerfToggles.side_lunge and across.length() > 0.01:
		across = across.normalized()
		var lat: float = player.current_velocity.dot(across)
		if absf(lat) > 0.15: _lunge_side = signf(lat)
		elif int(feet.get("lunge_step_side")) != 0: _lunge_side = float(int(feet.get("lunge_step_side")))   # a lunge step from standing: toward the foot that is out
		if _lunge_side != 0.0:
			var dir: Vector3 = across * _lunge_side
			var lead: int = 0 if _lunge_side > 0.0 else 1
			var trail: int = 1 - lead
			var ankle_l: Vector3 = legs[lead][3] + legs[lead][4]
			var ankle_t: Vector3 = legs[trail][3] + legs[trail][4]
			var weight: float = smoothstep(LUNGE_SPREAD.x, LUNGE_SPREAD.y, (ankle_l - ankle_t).dot(dir)) * smoothstep(0.0, 1.0, stride)
			# Only push-offs and last reaches are drawn as a lunge (cruising strides read as a limp).
			if PerfToggles.side_no_limp: weight *= clampf(float(feet.get("side_lunge")), 0.0, 1.0)
			if weight > 0.0:
				var length_l: float = _plain(legs[lead][0].thigh_pivot).distance_to(_plain(legs[lead][0].shin_pivot)) + _plain(legs[lead][0].shin_pivot).distance_to(_plain(legs[lead][0].foot_pivot))
				var length_t: float = _plain(legs[trail][0].thigh_pivot).distance_to(_plain(legs[trail][0].shin_pivot)) + _plain(legs[trail][0].shin_pivot).distance_to(_plain(legs[trail][0].foot_pivot))
				var r_t: float = length_t * LUNGE_STRAIGHT
				var r_l: float = length_l * lerpf(lerpf(LUNGE_BEND, LUNGE_BEND_BURST, clampf(float(feet.get("side_burst")), 0.0, 1.0)), LUNGE_BEND_STEP, _lunge_step_w)
				var to_t: Vector3 = ankle_t - legs[trail][1]
				var to_l: Vector3 = ankle_l - legs[lead][1]
				var p: float = to_t.dot(dir)
				var q: float = to_l.dot(dir)
				var side_t: float = Vector2(to_t.x, to_t.z).length_squared() - p * p   # off the travel line, squared
				var side_l: float = Vector2(to_l.x, to_l.z).length_squared() - q * q
				if absf(p - q) > 0.05:
					var shift: float = (p * p - q * q - (r_t * r_t - r_l * r_l - side_t + side_l)) / (2.0 * (p - q))
					# At least far enough toward the lead foot to put the weight over the bent leg.
					var hips_mid: Vector3 = (legs[lead][1] + legs[trail][1]) * 0.5
					var span: float = (ankle_l - ankle_t).dot(dir)
					var share: float = lerpf(lerpf(LUNGE_WEIGHT, LUNGE_WEIGHT_BURST, clampf(float(feet.get("side_burst")), 0.0, 1.0)), LUNGE_WEIGHT_STEP, _lunge_step_w)
					shift = maxf(shift, (ankle_t + dir * span * share - hips_mid).dot(dir))
					# ...but never so far that the straight trail leg cannot reach its foot with the
					# body at its lowest (a 72% share stretched the leg cards up to 29% past length).
					var low_height: float = -to_t.y - minf(REACH_DROP_MAX, _reach_drop + LUNGE_DROP_LEAD)   # as low as the body is now, plus what it sinks in a moment
					var reachable: float = r_t * r_t - side_t - low_height * low_height
					if reachable > 0.0: shift = minf(shift, sqrt(reachable) + p)   # p < 0: the trail foot is behind
					shift_goal = clampf(shift, 0.0, LUNGE_SHIFT_MAX) * weight
					# The drop from the shift as it is now (it eases in): the trail leg straight, and
					# never lower than the lead leg needs to reach (a drop solved for the full shift
					# left the lead leg short while the shift caught up: the leg cards stretched).
					if delta > 0.0: _lunge_shift = move_toward(_lunge_shift, shift_goal, delta * LUNGE_SHIFT_SPEED)
					else: _lunge_shift = shift_goal
					var now: float = _lunge_shift
					var up_t: float = r_t * r_t - (p - now) * (p - now) - side_t
					var reach_l: float = length_l * REACH_SHARE
					var up_l: float = reach_l * reach_l - (q - now) * (q - now) - side_l
					if up_t > 0.0:
						var lunge_drop: float = -to_t.y - sqrt(up_t)
						if up_l > 0.0: lunge_drop = maxf(lunge_drop, -to_l.y - sqrt(up_l))
						need = lerpf(need, clampf(lunge_drop, 0.0, REACH_DROP_MAX), weight)
					shift_goal = -1.0   # handled
	if shift_goal >= 0.0:
		if delta > 0.0: _lunge_shift = move_toward(_lunge_shift, shift_goal, delta * LUNGE_SHIFT_SPEED)
		else: _lunge_shift = shift_goal
	need = minf(need, REACH_DROP_MAX)
	# The gameplay body may already sit lower to reach its feet: together no lower than REACH_DROP_MAX.
	if PerfToggles.feet_stay_planted and feet != null: need = minf(need, maxf(REACH_DROP_MAX - float(feet.get("_fit_lower")), 0.0))
	if delta > 0.0: _reach_drop = move_toward(_reach_drop, need, delta * (REACH_SINK if need > _reach_drop else REACH_RISE))
	else: _reach_drop = need
	var drop: float = maxf(SHUFFLE_DROP * smoothstep(0.0, 1.0, _low), _reach_drop)
	if drop <= 0.0005 and real_w <= 0.0 and absf(_lunge_shift) <= 0.0005: return
	shuffle_drop = drop
	reach_drop = _reach_drop
	lunge_shift = _lunge_shift
	var sideways: Vector3 = across * _lunge_side * _lunge_shift if across.length_squared() > 0.5 else Vector3.ZERO
	var move: Vector3 = Vector3.DOWN * drop + sideways
	var down: = Transform3D(Basis.IDENTITY, move)
	var add: = func(n: Node3D, d: Transform3D) -> void:
		if n == null: return
		_deltas[n] = d * _deltas.get(n, Transform3D.IDENTITY)
	var body: Node3D = player.body_pivot
	add.call(body, down)
	add.call(body.get_node_or_null("HipsMesh"), down)
	var torso: Node3D = body.get_node_or_null("TorsoMesh")
	if torso != null:
		add.call(torso, down)
		add.call(torso.get_node_or_null("HeadMesh"), down)
	for name in ["right_arm_node", "left_arm_node"]:
		var arm = player.get(name)
		if arm == null or arm.get("upper_pivot") == null: continue
		add.call(arm.upper_pivot, down)                                                    # shoulder: all the way
		add.call(arm.forearm_pivot, Transform3D(Basis.IDENTITY, move * 0.5))   # elbow: half; the hand stays
	var lead_leg: int = -1
	if _lunge_step_w > 0.01 and _lunge_side != 0.0 and across.length_squared() > 0.5: lead_leg = 0 if _lunge_side > 0.0 else 1
	var leg_index: int = -1
	for it in legs:
		leg_index += 1
		var leg = it[0]
		add.call(leg.thigh_pivot, down)
		var hip: Vector3 = it[1] + move
		var ankle: Vector3 = it[3] + it[4]
		if it[4].length_squared() > 1e-8: add.call(leg.foot_pivot, Transform3D(Basis.IDENTITY, it[4]))
		var l1: float = _plain(leg.thigh_pivot).distance_to(_plain(leg.shin_pivot))
		var l2: float = _plain(leg.shin_pivot).distance_to(_plain(leg.foot_pivot))
		var axis: Vector3 = ankle - hip
		var d: float = clampf(axis.length(), 1e-4, l1 + l2 - 1e-4)
		var dir: Vector3 = axis.normalized()
		var pole: Vector3 = it[2] - it[1]
		if leg_index == lead_leg:
			# The lunge leg's knee bends over its toes: forward, a little toward the ball.
			var toes: Vector3 = (body.get_global_transform_interpolated().basis * player._get_forward_axis()).normalized() * 0.9 + across * _lunge_side * 0.45
			toes.y = 0.0
			if pole.length_squared() > 1e-8 and toes.length_squared() > 1e-8:
				pole = pole.normalized().lerp(toes.normalized(), LUNGE_KNEE_FORWARD * _lunge_step_w) * pole.length()
		pole -= dir * pole.dot(dir)
		if pole.length_squared() < 1e-8: continue
		pole = pole.normalized()
		var a: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var knee: Vector3 = hip + dir * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
		_deltas[leg.shin_pivot] = Transform3D(Basis.IDENTITY, knee - it[2]) * _deltas.get(leg.shin_pivot, Transform3D.IDENTITY)

## Feet and knees in every direction (user's call, 2026-11-29). Measured before: the drawn toes
## always pointed within 5 deg of the body's facing, and on side moves and diagonals the knees
## pushed out 40-50 deg off their toes. Moving, the lead foot turns out toward the side it steps
## to (forward diagonals turn the trail foot toward the travel too), then each knee is re-aimed to
## push out the way its toes point. Standing stances keep their authored feet and knees.
const TOE_TURN_DEG: = 20.0        # lead foot turned out toward the side of travel, at most
const TOE_TURN_DIAG_DEG: = 6.0    # trail foot toward a forward-diagonal travel (12 read as pigeon-toed)
const TOE_TURN_SPEED: = Vector2(0.3, 1.0)   # m/s: the turn fades in over this
const TOE_TURN_RATE: = 240.0      # deg/s the drawn toe turns
const KNEE_TOE_SPEED: = Vector2(0.25, 0.7)  # m/s: knees over toes fades in over this
var _toe_turn: Array[float] = [0.0, 0.0]   # deg, + = counter-clockwise seen from above
var toe_turn_deg: Array[float] = [0.0, 0.0]   # bench

func _feet_and_knees(delta: float, swinging: bool) -> void:
	toe_turn_deg = [0.0, 0.0]
	var player = _rig._player
	var legs: Array = []
	for name in ["right_leg_node", "left_leg_node"]:
		var leg = player.get(name)
		if leg == null or leg.get("thigh_pivot") == null or leg.get("shin_pivot") == null or leg.get("foot_pivot") == null: return
		legs.append(leg)
	var on: bool = enabled() and not _rig._raw and PerfToggles.feet_and_knees
	var vel: Vector3 = player.current_velocity
	vel.y = 0.0
	var speed: float = vel.length()
	var across: Vector3 = _drawn(legs[0].thigh_pivot) - _drawn(legs[1].thigh_pivot)   # toward the right hip
	across.y = 0.0
	var goal: Array[float] = [0.0, 0.0]
	if on and speed > 0.05 and across.length() > 0.01:
		across = across.normalized()
		var forward: Vector3 = Vector3.UP.cross(across).normalized()   # the body's facing
		if forward.dot(Vector3(player._get_forward_axis().x, 0.0, player._get_forward_axis().z)) < 0.0: forward = -forward
		var travel: Vector3 = vel / speed
		var lateral: float = travel.dot(across)
		var fade: float = smoothstep(TOE_TURN_SPEED.x, TOE_TURN_SPEED.y, speed) * (0.0 if swinging else 1.0)
		var lead: int = 0 if lateral > 0.0 else 1
		var side_dir: Vector3 = across * signf(lateral)
		for i in 2:
			var toe: Vector3 = _xf_drawn(legs[i].foot_pivot).basis * Vector3(0, 0, -1)
			toe.y = 0.0
			if toe.length() < 0.01: continue
			toe = toe.normalized()
			var want: float = 0.0
			if i == lead:
				want = clampf(rad_to_deg(toe.signed_angle_to(side_dir, Vector3.UP)), -TOE_TURN_DEG, TOE_TURN_DEG) * absf(lateral)
			elif travel.dot(forward) > 0.2:
				want = clampf(rad_to_deg(toe.signed_angle_to(travel, Vector3.UP)), -TOE_TURN_DIAG_DEG, TOE_TURN_DIAG_DEG) * absf(lateral)
			goal[i] = want * fade
	for i in 2:
		_toe_turn[i] = move_toward(_toe_turn[i], goal[i], TOE_TURN_RATE * delta) if delta > 0.0 else goal[i]
	var add: = func(n: Node3D, d: Transform3D) -> void:
		_deltas[n] = d * _deltas.get(n, Transform3D.IDENTITY)
	for i in 2:
		if absf(_toe_turn[i]) < 0.05: continue
		toe_turn_deg[i] = _toe_turn[i]
		add.call(legs[i].foot_pivot, _turn_about(_drawn(legs[i].foot_pivot), Vector3.UP, deg_to_rad(_toe_turn[i])))
	# Knees over toes.
	var knee_w: float = smoothstep(KNEE_TOE_SPEED.x, KNEE_TOE_SPEED.y, speed) if on else 0.0
	if knee_w <= 0.0: return
	for leg in legs:
		var hip: Vector3 = _drawn(leg.thigh_pivot)
		var knee: Vector3 = _drawn(leg.shin_pivot)
		var ankle: Vector3 = _drawn(leg.foot_pivot)
		var toe: Vector3 = _xf_drawn(leg.foot_pivot).basis * Vector3(0, 0, -1)
		toe.y = 0.0
		if toe.length() < 0.01: continue
		var l1: float = _plain(leg.thigh_pivot).distance_to(_plain(leg.shin_pivot))
		var l2: float = _plain(leg.shin_pivot).distance_to(_plain(leg.foot_pivot))
		var axis: Vector3 = ankle - hip
		var d: float = clampf(axis.length(), 1e-4, l1 + l2 - 1e-4)
		var dir: Vector3 = axis.normalized()
		var pole: Vector3 = toe.normalized()
		pole -= dir * pole.dot(dir)
		if pole.length_squared() < 1e-6: continue
		pole = pole.normalized()
		var a: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var aligned: Vector3 = hip + dir * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
		var target: Vector3 = knee.lerp(aligned, knee_w)
		if target.distance_squared_to(knee) > 1e-10: add.call(leg.shin_pivot, Transform3D(Basis.IDENTITY, target - knee))

## A node's drawn transform with this layer's deltas so far.
func _xf_drawn(n: Node3D) -> Transform3D:
	var xf: Transform3D = n.global_transform if (_rig._raw or _rig._tick_read) else n.get_global_transform_interpolated()
	var d = _deltas.get(n)
	return xf if d == null else d * xf

## The standing stance showing now ("" when none).
func stance() -> String:
	return _stance.current() if _stance != null else ""

## Moves the drawn feet to this player's standing stance (stood still between points; walking,
## the feet are the gameplay feet). Returns how far the hips shift toward the weight foot.
func _apply_stance(delta: float, legs: Array) -> Vector3:
	var player = _rig._player
	if _stance == null: _stance = CardStanceScript.new(int(player.get_actor_id()) if player.has_method("get_actor_id") else 0)
	var fwd: Vector3 = player.body_pivot.get_global_transform_interpolated().basis * player._get_forward_axis()
	fwd.y = 0.0
	if fwd.length_squared() < 1e-6: return Vector3.ZERO
	# The frame is the hip line as drawn (left hip to right hip), so the right foot always goes
	# under the right hip: the legs can never be placed crossed, whichever way the body or the
	# feet are turned (the body's forward axis and the hips disagree after a walk).
	var side: Vector3 = _drawn(legs[0].thigh_pivot) - _drawn(legs[1].thigh_pivot)
	side.y = 0.0
	if side.length_squared() < 1e-6: return Vector3.ZERO
	side = side.normalized()
	fwd = side.cross(Vector3.UP) * (1.0 if side.cross(Vector3.UP).dot(fwd) >= 0.0 else -1.0)
	var feet: Array = [_drawn(legs[0].foot_pivot), _drawn(legs[1].foot_pivot)]
	var centre: Vector3 = (feet[0] + feet[1]) * 0.5
	var base: Array = []
	for f in feet: base.append(Vector2((f - centre).dot(side), (f - centre).dot(fwd)))
	var active: bool = _stand_p > 0.6 and _speed < 0.25 and not _tapping and (_reactions == null or _reactions.current() == "")
	var st: Dictionary = _stance.update(delta, active, base)
	for i in 2:
		var d: Vector3 = st.d[i]
		if d.length_squared() < 1e-10: continue
		var foot: Node3D = legs[i].foot_pivot
		_deltas[foot] = Transform3D(Basis.IDENTITY, side * d.x + Vector3.UP * d.y + fwd * d.z) * _deltas.get(foot, Transform3D.IDENTITY)
	var lean: Vector3 = (_drawn(legs[0].foot_pivot) - _drawn(legs[1].foot_pivot)) * 0.5 * float(st.weight) * STANCE_LEAN
	lean.y = 0.0
	return lean

func _stand_straight(delta: float, swinging: bool) -> void:
	stand_raise = 0.0
	var player = _rig._player
	var want: = 0.0
	var strolling: bool = player.has_method("dead_ball_walk") and player.dead_ball_walk()   # the game's walk, or your own stick after the point
	# Still walking back when the next serve is already called: stay upright until the player
	# arrives (before, the body sank into the ready crouch mid-walk and walked on in a squat).
	var late_walk: bool = strolling and _speed > 0.5
	if enabled() and not _rig._raw and not swinging and _expressions != null and (_expressions.shown_context() == "idle" or late_walk) \
			and not (_tap != null and _tap._hands_busy(player)) and not _ball_action_playing():
		# Between points the walk stays upright too (the athletic crouch is for the rally); any
		# other time the stance comes back as soon as the player moves.
		want = 1.0 if strolling else 1.0 - smoothstep(0.3, 1.0, _speed)
	# This player's own speed (CardProfile), eased in and out rather than linear.
	var ease: float = STAND_EASE
	if _expressions != null:
		ease = _expressions.profile.rise_ease if want > _stand_p else _expressions.profile.sink_ease
		if _expressions._context() == "live": ease = minf(ease, 0.15)   # the rally started: no lag
	_stand_p = move_toward(_stand_p, want, delta / ease) if delta > 0.0 else want
	_stand_w = smoothstep(0.0, 1.0, _stand_p)
	# Idle body actions bend the knees by lowering the stand (card_expressions.gd "squat").
	_stand_w *= 1.0 - clampf(float(last_channels.get("squat", 0.0)), 0.0, 1.0)
	if _stand_w <= 1e-3:
		_stand_rise_prev = 0.0
		if _stance != null: _stance.update(1.0, false, [Vector2.ZERO, Vector2.ZERO])   # back on the gameplay feet
		return
	_stand_upright(_stand_w * (1.0 - _tap_w))
	var legs: Array = []
	for name in ["right_leg_node", "left_leg_node"]:
		var leg = player.get(name)
		if leg == null or leg.get("thigh_pivot") == null or leg.get("shin_pivot") == null or leg.get("foot_pivot") == null: return
		legs.append(leg)
	# Stand centred: the hips shift over the middle of the feet (weight shift), so both legs can
	# straighten; then they rise until the more stretched leg is straight (soft knee).
	# This player's own stance (card_stance.gd) moves the drawn feet and puts the weight on one.
	var lean: Vector3 = _apply_stance(delta, legs)
	var mid: Vector3 = (_drawn(legs[0].foot_pivot) + _drawn(legs[1].foot_pivot)) * 0.5 + lean
	var pelvis: Vector3 = (_drawn(legs[0].thigh_pivot) + _drawn(legs[1].thigh_pivot)) * 0.5
	var shift: Vector3 = mid - pelvis
	shift.y = 0.0
	shift = shift.limit_length(STAND_MAX_SHIFT) * _stand_w
	var rise: = INF
	var info: Array = []
	for leg in legs:
		var hip: Vector3 = _drawn(leg.thigh_pivot) + shift
		var knee: Vector3 = _drawn(leg.shin_pivot)
		var ankle: Vector3 = _drawn(leg.foot_pivot)
		var l1: float = _plain(leg.thigh_pivot).distance_to(_plain(leg.shin_pivot))
		var l2: float = _plain(leg.shin_pivot).distance_to(_plain(leg.foot_pivot))
		var reach: float = (l1 + l2) * STAND_BEND
		var off: Vector3 = hip - ankle
		var flat: float = Vector2(off.x, off.z).length()
		if flat >= reach: rise = 0.0
		else: rise = minf(rise, maxf(0.0, sqrt(reach * reach - flat * flat) - off.y))
		info.append([leg, hip, knee, ankle, l1, l2])
	if rise == INF: return
	rise = minf(rise, STAND_MAX_RAISE) * _stand_w
	# Walking, the room to rise changes with every stride: follow it smoothly (no step pops).
	if delta > 0.0 and _speed > 0.3: rise = lerpf(rise, _stand_rise_prev, pow(0.5, delta / STAND_RISE_HALF_LIFE))
	_stand_rise_prev = rise
	if rise <= 1e-4: return
	stand_raise = rise
	var up: = Transform3D(Basis.IDENTITY, Vector3.UP * rise + shift)
	var add: = func(n: Node3D, d: Transform3D) -> void:
		if n == null: return
		_deltas[n] = d * _deltas.get(n, Transform3D.IDENTITY)
	var body: Node3D = player.body_pivot
	add.call(body, up)
	var hips: Node3D = body.get_node_or_null("HipsMesh")
	if hips != null: add.call(hips, up)
	var torso: Node3D = body.get_node_or_null("TorsoMesh")
	if torso != null:
		add.call(torso, up)
		var head: Node3D = torso.get_node_or_null("HeadMesh")
		if head != null: add.call(head, up)
	for name in ["right_arm_node", "left_arm_node"]:
		var arm = player.get(name)
		if arm == null or arm.get("upper_pivot") == null: continue
		for n in [arm.upper_pivot, arm.forearm_pivot, arm.hand_pivot]: add.call(n, up)
	# Knees: two-bone placement from the raised hip to the planted ankle, bending the way they did.
	for it in info:
		var leg = it[0]
		var hip: Vector3 = it[1] + Vector3.UP * rise
		var knee0: Vector3 = it[2]
		var ankle: Vector3 = it[3]
		var l1: float = it[4]
		var l2: float = it[5]
		add.call(leg.thigh_pivot, up)
		var axis: Vector3 = ankle - hip
		var d: float = clampf(axis.length(), 1e-4, l1 + l2 - 1e-4)
		var dir: Vector3 = axis.normalized()
		var pole: Vector3 = knee0 - (it[1] - shift)
		pole -= dir * pole.dot(dir)
		if pole.length_squared() < 1e-8: pole = Vector3.UP.cross(dir).cross(dir)
		pole = pole.normalized()
		var a: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var h: float = sqrt(maxf(l1 * l1 - a * a, 0.0))
		var knee: Vector3 = hip + dir * a + pole * h
		_deltas[leg.shin_pivot] = Transform3D(Basis.IDENTITY, knee - knee0) * _deltas.get(leg.shin_pivot, Transform3D.IDENTITY)

