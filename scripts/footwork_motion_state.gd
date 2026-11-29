extends RefCounted
## Intent state machine. Feet own the actual turn; this class chooses when a
## court-facing shuffle/backpedal is preferable to longer crossover steps.
## Ordinary travel respects the court frame. Live lob retrieval can turn the
## visual pelvis through support-safe steps; targeting axes remain court-fixed.
const IDLE_SPEED := 0.10
const BACKWARD_ENTER := 0.34
const BACKWARD_EXIT := 0.22
const LATERAL_ENTER := 0.65
const LATERAL_EXIT := 0.53
const TURN_ROUTE_TIME := 0.18
## Sideways travel stays a side shuffle (feet wide, never crossing) up to this distance; only a
## longer sprint crosses over and runs. Was 0.75: any fast sideways move became a crossover run
## and no shuffle was ever seen at speed (user's call, 2026-11-24).
const LATERAL_TURN_DISTANCE := 4.0
const WALL_TURN_DISTANCE := 1.25
const LOB_DROP_STEP_TIME := 0.20
const LOB_FACE_TIME := 0.95
const LOB_ENTER_SPEED := 1.15
# Dead-ball walks: the body turns to where the player is going, and back to the net over the
# last steps. How far round it turns grows with the length of the walk: a short move is a few
# steps facing the net, a middling one goes part-way round (side-on), a long one all the way.
const PICKUP_TURN_SHORT_WALK := 0.6     # m: a walk this short keeps facing the net
const PICKUP_TURN_LONG_WALK := 2.6      # m: a walk this long turns all the way to where it goes
const PICKUP_ARRIVE_DISTANCE := 0.9     # m from the spot: the body starts back to the net
const PICKUP_FACE_NET_DISTANCE := 0.25  # m from the spot: facing the net again

var state := "ready"
var previous_state := "ready"
var state_elapsed := 0.0
var transition_serial := 0
var reason := "stationary"
var desired_heading := 0.0
var gait := "stance"
var phase := "ready"
var route_distance := 0.0
var lateral_distance := 0.0   # m travelled sideways without a break, in one direction
var _lateral_side := 0.0
var route_time := 0.0
var route_direction := Vector3.ZERO
var lob_active := false
var lob_elapsed := 0.0
var lob_heading := 0.0
var lob_replant := false
var _lob_flight := -1
## Metres left to where this player is walking between points (between_point_controller.gd
## writes it every tick it moves the player); INF: not known.
var walk_remaining := INF
## Set by the legs before update(): where this player is moving to, from the body (INF: not
## known, a plain stick move), and the time to their own contact (INF: none coming).
var spot_offset := Vector3.INF
var contact_in := INF
## Retreat (PerfToggles.retreat_drop_step; docs/FOOTWORK_RESEARCH.md: "never backpedal to an
## overhead", drop step then shuffle side-on): a retreat with RETREAT_FAR or more to go, or one
## that has already gone RETREAT_AFTER, opens the hips RETREAT_TURN_DEG to the side it leans to
## (a drop step for RETREAT_STEP_TIME, then a side-on shuffle), and faces the net again
## RETREAT_FACE_TIME before the player's own contact or near the spot.
const RETREAT_FAR := 1.2
const RETREAT_AFTER := 0.6
const RETREAT_SPEED := 1.2
const RETREAT_TURN_DEG := 60.0
const RETREAT_STEP_TIME := 0.22
const RETREAT_FACE_TIME := 0.45
const RETREAT_NEAR := 0.35
var back_distance := 0.0
var retreat_side := 0.0
var retreat_elapsed := 0.0
## Long side moves (PerfToggles.crossover_long): with CROSS_START or more still to go sideways
## the player crosses over and runs, and shuffles again inside CROSS_KEEP of the spot (crossover
## into plant). Without a known spot: a side run held at CROSS_SPEED or more.
const CROSS_START := 2.0
const CROSS_KEEP := 0.9
const CROSS_SPEED := 4.0
const CROSS_SPEED_KEEP := 3.2
const CROSS_STEP_TIME := 0.35
## 0..1 while a dead-ball walk asks for a turn to its travel direction (1 mid-walk, 0 arriving
## or no turn). The controller keeps the first steps slow by it, so the player pivots, then walks.
var walk_turning := 0.0
var _walk_turn_side := 0.0
var _walk_total := 0.0
var _walk_last := INF

## A side run held at speed without a known spot (your own stick): a long move.
var _side_fast_time := 0.0
func sustained_side(speed: float) -> bool:
	return speed >= (CROSS_SPEED_KEEP if state == "lateral_crossover" else CROSS_SPEED) and _side_fast_time >= 0.25

func reset() -> void:
	back_distance = 0.0; retreat_side = 0.0; retreat_elapsed = 0.0; spot_offset = Vector3.INF; contact_in = INF; _side_fast_time = 0.0
	state = "ready"
	previous_state = state
	state_elapsed = 0.0
	transition_serial = 0
	reason = "stationary"
	desired_heading = 0.0
	gait = "stance"
	phase = "ready"
	route_distance = 0.0
	route_time = 0.0
	route_direction = Vector3.ZERO
	lob_active = false; lob_elapsed = 0.0; lob_heading = 0.0; lob_replant = false; _lob_flight = -1
	walk_remaining = INF; walk_turning = 0.0; _walk_turn_side = 0.0; _walk_total = 0.0; _walk_last = INF

func update(delta: float, velocity: Vector3, traveled: float, court: Vector3,
		context: String, charged_phase: String, ball_behind: bool, unsettled: bool, shot_context: Dictionary = {}) -> void:
	if not is_finite(delta) or delta < 0.0 or not velocity.is_finite(): return
	var speed := velocity.length()
	var next := "ready"
	desired_heading = 0.0
	gait = "stance"
	phase = "ready"
	reason = "stationary"
	walk_turning = 0.0
	_side_fast_time = _side_fast_time + delta if speed >= CROSS_SPEED_KEEP else 0.0
	if speed <= IDLE_SPEED:
		back_distance = 0.0; retreat_side = 0.0
		_walk_turn_side = 0.0; _walk_total = 0.0; _walk_last = INF
		lateral_distance = 0.0
		route_distance = 0.0
		route_time = 0.0
		route_direction = Vector3.ZERO
		if charged_phase in ["plant", "load", "swing"]:
			next = "planted_contact"; phase = "plant_load"; reason = "contact support"
		elif charged_phase == "split":
			next = "split"; phase = "split"; reason = "receive split step"
		elif unsettled or charged_phase == "recover":
			next = "recover"; phase = "recover"; reason = "finish steps and face play"
	else:
		var travel := velocity / speed
		if route_direction.length_squared() < 0.5 or route_direction.dot(travel) < 0.45:
			route_distance = 0.0
			route_time = 0.0
		route_direction = travel
		route_distance += traveled
		route_time += delta
		var backward := -travel.dot(court)
		var lateral := absf(travel.dot(Vector3(-court.z, 0, court.x)))
		# Distance covered sideways in one go (a curved route that only ends sideways does not count
		# its earlier part: route_distance carried over from a backpedal made the shuffle a crossover at once).
		var lateral_side := signf(travel.dot(Vector3(-court.z, 0, court.x)))
		lateral_distance = lateral_distance + traveled if lateral > LATERAL_EXIT and lateral_side == _lateral_side else 0.0
		_lateral_side = lateral_side
		var backward_limit := BACKWARD_EXIT if state in ["backpedal", "backward_strafe"] else BACKWARD_ENTER
		var lateral_limit := LATERAL_EXIT if state in ["lateral_shuffle", "backward_strafe"] else LATERAL_ENTER
		var forced_shuffle := charged_phase in ["shuffle", "adjust", "plant", "load", "swing"]
		var retreating_now := false
		var to_go_along: float = maxf(spot_offset.dot(travel), 0.0) if spot_offset.is_finite() else -1.0
		var long_side: bool = PerfToggles.crossover_long and context == "rally" and lateral > lateral_limit and backward <= backward_limit and not forced_shuffle and (
			(to_go_along >= (CROSS_KEEP if state == "lateral_crossover" else CROSS_START) and speed > 1.2)
			or (to_go_along < 0.0 and sustained_side(speed)))
		phase = "adjust" if charged_phase == "adjust" else "travel"
		var turn_distance := WALL_TURN_DISTANCE if context == "wall" else LATERAL_TURN_DISTANCE
		var sustained := route_time >= TURN_ROUTE_TIME
		if context == "pickup":
			# With no known destination: the old rule (retreats face the net, the rest face travel).
			var angle := court.signed_angle_to(travel, Vector3.UP)
			var limit := 0.0 if backward > backward_limit else PI
			var arrive := 1.0
			if is_finite(walk_remaining):
				# A new walk: standing start, or the spot moved away (a rolling ball, a new target).
				if _walk_total <= 0.0 or not is_finite(_walk_last) or walk_remaining > _walk_last + 0.4: _walk_total = walk_remaining
				limit = PI * smoothstep(PICKUP_TURN_SHORT_WALK, PICKUP_TURN_LONG_WALK, _walk_total)
				arrive = smoothstep(PICKUP_FACE_NET_DISTANCE, PICKUP_ARRIVE_DISTANCE, walk_remaining)
			_walk_last = walk_remaining
			# Walking almost straight back: keep turning the way already chosen, so a small
			# sideways drift does not swing the body round the other shoulder.
			if absf(angle) > deg_to_rad(150.0) and _walk_turn_side != 0.0: angle = absf(angle) * _walk_turn_side
			desired_heading = clampf(angle, -limit, limit) * arrive
			if absf(desired_heading) > deg_to_rad(10.0): _walk_turn_side = signf(desired_heading)
			if minf(absf(angle), limit) > deg_to_rad(20.0): walk_turning = arrive
			# Feet: named by the travel direction in the body's own frame.
			var body_travel := travel.rotated(Vector3.UP, -desired_heading)
			if -body_travel.dot(court) > backward_limit:
				next = "backward_strafe" if absf(body_travel.dot(Vector3(-court.z, 0, court.x))) > 0.35 else "backpedal"
				reason = "dead-ball steps back, body not turned round"
				gait = "shuffle" if speed < 1.65 else "run"
			else:
				next = "pickup_travel"; reason = "dead-ball walk, body turned to where it is going"
				gait = "walk" if speed < 1.65 else "run"
		elif backward > backward_limit:
			next = "backward_strafe" if lateral > 0.35 else "backpedal"
			reason = "retreat while facing play"
			gait = "shuffle"
			if PerfToggles.retreat_drop_step and context == "rally":
				retreating_now = true
				back_distance += traveled * backward
				var back_to_go: float = -spot_offset.dot(court) if spot_offset.is_finite() else -1.0
				if retreat_side == 0.0 and (back_to_go >= RETREAT_FAR or back_distance >= RETREAT_AFTER) and speed >= RETREAT_SPEED and contact_in > RETREAT_FACE_TIME + 0.2 and not forced_shuffle:
					var way := court.signed_angle_to(travel, Vector3.UP)
					retreat_side = signf(way) if way != 0.0 else 1.0
					retreat_elapsed = 0.0
				if retreat_side != 0.0:
					if contact_in <= RETREAT_FACE_TIME or (back_to_go >= 0.0 and back_to_go < RETREAT_NEAR) or forced_shuffle:
						retreat_side = 0.0   # face the net again: the feet replant through steps
						back_distance = 0.0
					else:
						retreat_elapsed += delta
						desired_heading = retreat_side * deg_to_rad(RETREAT_TURN_DEG)
						next = "drop_step" if retreat_elapsed < RETREAT_STEP_TIME else "retreat_shuffle"
						gait = "drop_step" if retreat_elapsed < RETREAT_STEP_TIME else "shuffle"
						reason = "drop step, then a side-on shuffle back"
		elif long_side:
			next = "lateral_crossover"; reason = "long side move: cross over and run, shuffle into the plant"
			gait = "crossover" if state != "lateral_crossover" or state_elapsed < CROSS_STEP_TIME else "run"
		elif charged_phase == "crossover" or lateral > lateral_limit and speed > 1.65 and (lateral_distance if context != "wall" else route_distance) > turn_distance and sustained and not forced_shuffle:
			next = "lateral_crossover"; reason = "sustained lateral coverage, Ready-facing"
			# Travel direction does not redefine Ready/paddle presentation heading.
			gait = "crossover" if charged_phase == "crossover" or (lateral_distance if context != "wall" else route_distance) < turn_distance + 0.72 else "run"
		elif lateral > lateral_limit or forced_shuffle:
			next = "lateral_shuffle"; reason = "short adjustment or contact approach"
			gait = "shuffle"
		else:
			next = "advance"; reason = "forward travel, Ready-facing"
			gait = "walk" if speed < 1.65 else ("jog" if speed < 3.2 else "run")
		if charged_phase == "recover": phase = "recover"
		if not retreating_now:
			back_distance = 0.0
			retreat_side = 0.0
	# A latched live retrieval has one opening step, a bounded turn/run, then a
	# court-facing replant. Losing a ball prediction cannot restart its pivot.
	var flight: int = int(shot_context.get("flight_id", -1))
	var remaining: float = float(shot_context.get("time_to_contact", INF))
	var contact_phase := charged_phase in ["lob_replant", "plant", "load", "swing"]
	var retreating := speed > IDLE_SPEED and -velocity.normalized().dot(court) > BACKWARD_EXIT
	var valid_lob := context == "rally" and bool(shot_context.get("lob_retrieval", ball_behind)) and not bool(shot_context.get("interrupted", false))
	if context != "rally" or bool(shot_context.get("interrupted", false)) or (_lob_flight >= 0 and flight >= 0 and flight != _lob_flight):
		lob_active = false; lob_replant = false; lob_elapsed = 0.0
	if not lob_active and valid_lob and (ball_behind or charged_phase == "lob_drop_step") and retreating and speed >= LOB_ENTER_SPEED and remaining > LOB_FACE_TIME and not contact_phase:
		lob_active = true; lob_replant = false; lob_elapsed = 0.0; _lob_flight = flight
		lob_heading = court.signed_angle_to(velocity.normalized(), Vector3.UP)
		if absf(lob_heading) < deg_to_rad(70.0): lob_heading = signf(lob_heading) * deg_to_rad(70.0)
	if lob_active:
		lob_elapsed += delta
		if contact_phase or remaining <= LOB_FACE_TIME or not retreating or charged_phase == "recover": lob_replant = true
		if lob_replant:
			desired_heading = 0.0
			if contact_phase and charged_phase in ["plant", "load", "swing"] and not unsettled:
				next = "planted_contact"; phase = "plant_load"; gait = "stance"
			elif unsettled or speed > IDLE_SPEED:
				next = "lob_replant"; phase = "recover"; gait = "shuffle" if speed > IDLE_SPEED else "stance"
			else:
				next = "lob_face_play"; phase = "ready"; gait = "stance"; lob_active = false
			reason = "recover court-facing support before contact"
		elif lob_elapsed < LOB_DROP_STEP_TIME:
			next = "lob_drop_step"; phase = "travel"; gait = "drop_step"
			desired_heading = clampf(lob_heading, -deg_to_rad(60.0), deg_to_rad(60.0))
			reason = "open outside foot for live ball behind"
		else:
			next = "lob_pivot_run"; phase = "travel"; gait = "run"
			desired_heading = lob_heading; reason = "turn and run to live lob"
	elif next == "recover":
		var profile: String = str(shot_context.get("profile", "LEGACY"))
		if profile == "JAMMED": next = "jam_recover"
		elif profile == "HALF_VOLLEY": next = "short_hop_recover"
		elif str(shot_context.get("recovery_kind", "")) in ["emergency", "extended_reach", "reach"]: next = "emergency_recover"
	if next != state:
		previous_state = state
		state = next
		state_elapsed = 0.0
		transition_serial += 1
	else:
		state_elapsed += delta
