extends RefCounted
## The Bert decision (gameplay_tuning BERT_*): pure geometry, no nodes, so it can be tested
## headless (tools/bert_tests.gd). A Bert is an Erne from the partner's side: run along the
## kitchen line in front of the partner, then jump outside the partner's sideline.
const Tuning = preload("res://scripts/gameplay_tuning.gd")
const Traits = preload("res://scripts/player_traits.gd")
const HALF_WIDTH := 3.05          # court half width (PickleballConstants.COURT_WIDTH * 0.5)
const KITCHEN := 2.134            # PickleballConstants.NON_VOLLEY_ZONE
const ERNE_BAND := 0.85           # closer than this to a sideline it is an ordinary Erne
const CONTACT_BAND := 0.12        # the contact must be this close to the sideline, or outside it

## Only AI players with the Poacher trait try a Bert.
static func wanted(is_ai: bool, style_id: int, actor_id: int) -> bool:
	return Tuning.BERT_ON and is_ai and Traits.has(Traits.for_ai(style_id, actor_id), Traits.POACHER)

static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

static func _segment_gap(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0) if ab.length_squared() > 1e-8 else 0.0
	return p.distance_to(a + ab * t)

## The run and jump for one contact point, or {} when a Bert does not fit.
## origin: the jumper's feet; point: where the ball would be met; partner: the partner's feet;
## own: +1 / -1, the sign of the jumper's side of the net (z); run_speed: ground speed (m/s);
## jump_reach: farthest the jump may travel (m); landing_margin: how far outside the sideline to land.
## Returns side, takeoff, landing, run_length, run_time, run_velocity (all on the ground).
static func geometry(origin: Vector3, point: Vector3, partner: Vector3, own: float, run_speed: float, jump_reach: float, landing_margin: float) -> Dictionary:
	if not Tuning.BERT_ON or run_speed <= 0.0 or jump_reach <= 0.0: return {}
	var side: float = signf(point.x)
	if side == 0.0: return {}
	# A volley beside the sideline, inside kitchen depth.
	if point.x * side < HALF_WIDTH - CONTACT_BAND or point.z * own <= 0.0 or point.z * own > KITCHEN: return {}
	# Near that sideline already: that is the ordinary Erne, not a Bert.
	if origin.x * side >= HALF_WIDTH - ERNE_BAND: return {}
	# It must be the partner's sideline: the partner stands on that side of the jumper.
	if (partner.x - origin.x) * side <= 0.0: return {}
	# The partner is out of the play: back, or farther from the ball than the jumper.
	var partner_gap: float = _flat(partner).distance_to(_flat(point))
	var own_gap: float = _flat(origin).distance_to(_flat(point))
	if absf(partner.z) <= Tuning.BERT_PARTNER_BACK and partner_gap - own_gap < Tuning.BERT_PARTNER_MARGIN: return {}
	# The run stays behind the kitchen line; only the jump goes over the kitchen corner.
	var depth: float = origin.z * own
	if depth <= KITCHEN + 0.05: return {}
	var land_depth: float = clampf(absf(point.z) + 0.48, 0.95, maxf(0.95, depth))
	var landing := Vector3(side * (HALF_WIDTH + landing_margin), origin.y, own * land_depth)
	var back: float = depth - land_depth
	if back > jump_reach: return {}
	var takeoff := Vector3(landing.x - side * sqrt(jump_reach * jump_reach - back * back), origin.y, origin.z)
	if (takeoff.x - origin.x) * side < 0.0: takeoff = origin
	var run_length: float = absf(takeoff.x - origin.x)
	if run_length > Tuning.BERT_RUN_MAX: return {}
	var clear: float = minf(_segment_gap(_flat(partner), _flat(origin), _flat(takeoff)), _segment_gap(_flat(partner), _flat(takeoff), _flat(landing)))
	if clear < Tuning.BERT_PARTNER_CLEAR: return {}
	return {"side": side, "takeoff": takeoff, "landing": landing, "run_length": run_length, "run_time": run_length / run_speed,
		"run_velocity": Vector3(side * run_speed, 0.0, 0.0) if run_length > 0.0 else Vector3.ZERO}
