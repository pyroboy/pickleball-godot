extends RefCounted
## Doubles pair movement: pure maths, no nodes. Values in gameplay_tuning.gd (PAIR_*).
## World x is shared by both teams: a ball at x = +2 on the far side threatens x = +2 here.
const T = preload("res://scripts/gameplay_tuning.gd")

## Which side of the pair this player is on: -1 or +1. `fallback_x` decides when they overlap.
static func lane(my_x: float, partner_x: float, fallback_x: float) -> float:
	if absf(my_x - partner_x) > 0.3: return signf(my_x - partner_x)
	return 1.0 if fallback_x >= 0.0 else -1.0

## Where our own shot will be met, sideways: the ball's line carried to the opponents' depth.
static func threat_x(ball_pos: Vector3, ball_vel: Vector3, opponent_depth: float, own_sign: float) -> float:
	var x: float = ball_pos.x
	var to_go: float = opponent_depth - (-own_sign * ball_pos.z)   # m still to fly to that depth
	var speed: float = -own_sign * ball_vel.z                       # m/s away from us
	if to_go > 0.0 and speed > 0.5: x += ball_vel.x * minf(to_go / speed, 1.5)
	return clampf(x, -3.05, 3.05)

## Sideways spot while the other team has the ball. `near` = this player is on the ball's side.
static func slide_x(side: float, threat: float) -> float:
	return side * T.PAIR_LANE + clampf(threat * T.PAIR_SLIDE_GAIN, -T.PAIR_SLIDE_MAX, T.PAIR_SLIDE_MAX)

static func is_far(side: float, threat: float) -> bool:
	return absf(threat) > 0.3 and signf(threat) != side

## Keep the pair linked: not farther than PAIR_GAP_MAX from the partner, not closer than PAIR_GAP_MIN.
static func link_x(x: float, side: float, partner_x: float) -> float:
	var gap: float = (x - partner_x) * side
	if gap > T.PAIR_GAP_MAX: return partner_x + side * T.PAIR_GAP_MAX
	if gap < T.PAIR_GAP_MIN: return partner_x + side * T.PAIR_GAP_MIN
	return x

## Partner is hitting at `owner_x`: slide toward the opening it leaves, never past the middle by
## more than PAIR_COVER_CROSS and never wider than the usual lane.
static func cover_x(owner_x: float, side: float) -> float:
	var x: float = owner_x + side * T.PAIR_GAP_COVER
	return clampf(x, minf(side * T.PAIR_LANE, -side * T.PAIR_COVER_CROSS), maxf(side * T.PAIR_LANE, -side * T.PAIR_COVER_CROSS))

## Moving up together: `want` and the depths are metres from the net. A player not yet set at
## the line stays within PAIR_DEPTH_LEAD of a partner who is still back. This only ever slows
## the move up: it never sends a player back from where they stand (user, 2026-11-26).
static func linked_depth(want: float, my_depth: float, partner_depth: float) -> float:
	if my_depth <= T.PAIR_DEPTH_SET: return want
	return clampf(partner_depth - T.PAIR_DEPTH_LEAD, want, maxf(want, my_depth))

## A player already at the kitchen line holds it: a cover spot deeper than where they stand
## (partner returning the serve, partner hitting from deep) is pulled up to their own depth.
static func hold_line(want: float, my_depth: float) -> float:
	return minf(want, maxf(my_depth, 3.05)) if my_depth <= T.PAIR_DEPTH_SET else want   # 3.05: the usual line spot, clear of the kitchen

## Middle ball: true when `contact_x` is in the strip between the partners and the partner
## stands on this player's forehand side (so the forehand reaches into the middle).
static func forehand_middle(my_x: float, partner_x: float, contact_x: float, forehand_x: float) -> bool:
	if absf(my_x - partner_x) < 0.6: return false
	if absf(contact_x - (my_x + partner_x) * 0.5) > T.PAIR_MIDDLE_STRIP: return false
	return (partner_x - my_x) * forehand_x > 0.0
