extends SceneTree
## Headless tests for the Bert decision (scripts/bert_plan.gd): an Erne launched from the
## partner's side. Stand-in positions only, no match.
## Run: godot --headless --path . -s tools/bert_tests.gd

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _initialize() -> void:
	var B = load("res://scripts/bert_plan.gd")
	var T = load("res://scripts/gameplay_tuning.gd")
	var Traits = load("res://scripts/player_traits.gd")
	var speed := 5.8
	var reach := 1.55
	var margin := 0.42
	var me := Vector3(-0.4, 0, 2.4)            # left player, just behind the kitchen line
	var ball := Vector3(3.0, 1.1, 0.8)         # volley beside the right (partner's) sideline
	var back := Vector3(1.6, 0, 5.5)           # partner back at the baseline side
	_check(T.BERT_ON, "BERT_ON is on")
	# 1. Planned when the conditions fit.
	var plan: Dictionary = B.geometry(me, ball, back, 1.0, speed, reach, margin)
	_check(not plan.is_empty(), "Bert planned: partner back, ball beside the partner's sideline")
	if not plan.is_empty():
		var takeoff: Vector3 = plan.takeoff
		var landing: Vector3 = plan.landing
		_check(is_equal_approx(float(plan.side), 1.0), "jumps toward the partner's sideline")
		_check(is_equal_approx(landing.x, 3.05 + margin), "lands outside the sideline (%.2f)" % landing.x)
		_check(is_equal_approx(takeoff.z, me.z), "the run stays on the player's depth, behind the kitchen line")
		_check(float(plan.run_length) > 0.5 and float(plan.run_length) <= T.BERT_RUN_MAX, "run-up within the limit (%.2f m)" % float(plan.run_length))
		_check(Vector2(landing.x - takeoff.x, landing.z - takeoff.z).length() <= reach + 1e-4, "jump no longer than the Erne jump")
		_check(is_equal_approx(float(plan.run_time), float(plan.run_length) / speed), "run time = distance / move speed")
		_check(is_equal_approx(Vector3(plan.run_velocity).x, speed), "runs at move speed toward that sideline")
	# Mirror: the other end of the court, other sideline.
	var mirror: Dictionary = B.geometry(Vector3(0.4, 0, -2.4), Vector3(-3.0, 1.1, -0.8), Vector3(-1.6, 0, -5.5), -1.0, speed, reach, margin)
	_check(not mirror.is_empty() and is_equal_approx(float(mirror.side), -1.0), "mirrored court: same plan")
	# 2. Not planned when the partner is near the ball.
	_check(B.geometry(me, ball, Vector3(2.0, 0, 3.5), 1.0, speed, reach, margin).is_empty(), "partner up and closer to the ball: no Bert")
	_check(B.geometry(me, ball, Vector3(1.6, 0, 2.4), 1.0, speed, reach, margin).is_empty(), "partner at the kitchen line in the way: no Bert")
	# Partner back but not on that side: it is not the partner's sideline.
	_check(B.geometry(me, ball, Vector3(-2.0, 0, 5.5), 1.0, speed, reach, margin).is_empty(), "partner on the other side: no Bert")
	# Path clearance helper.
	_check(B._segment_gap(Vector2(1.0, 2.9), Vector2(-0.4, 2.4), Vector2(2.3, 2.4)) < T.BERT_PARTNER_CLEAR, "a partner 0.5 m off the run line is too close")
	_check(B._segment_gap(Vector2(1.0, 3.5), Vector2(-0.4, 2.4), Vector2(2.3, 2.4)) > T.BERT_PARTNER_CLEAR, "a partner 1.1 m off the run line is clear")
	# 3. Only an AI Poacher.
	_check(B.wanted(true, 0, 2), "AI Poacher seat (your partner) wants it")
	_check(not B.wanted(true, 0, 0) and not B.wanted(true, 0, 1) and not B.wanted(true, 0, 3), "non-Poacher seats never plan it")
	_check(not B.wanted(true, 1, 3) and not B.wanted(true, 4, 0), "non-Poacher styles never plan it")
	_check(not B.wanted(false, 0, 2), "a human player never plans it")
	_check(Traits.has(Traits.for_ai(0, 2), Traits.POACHER), "seat 2 holds the Poacher trait")
	# 4. The ordinary Erne is left alone.
	_check(B.geometry(Vector3(2.5, 0, 2.4), ball, back, 1.0, speed, reach, margin).is_empty(), "already beside that sideline: the Erne's job, no Bert")
	_check(B.geometry(Vector3(2.5, 0, 2.4), Vector3(3.0, 1.1, 0.8), Vector3(-1.6, 0, 2.4), 1.0, speed, reach, margin).is_empty(), "own-sideline ball: no Bert")
	# 5. Not feasible.
	_check(B.geometry(Vector3(-2.0, 0, 2.4), ball, back, 1.0, speed, reach, margin).is_empty(), "run longer than BERT_RUN_MAX: no Bert")
	_check(B.geometry(Vector3(-0.4, 0, 2.0), ball, back, 1.0, speed, reach, margin).is_empty(), "standing in the kitchen: no Bert")
	_check(B.geometry(Vector3(-0.4, 0, 3.5), ball, back, 1.0, speed, reach, margin).is_empty(), "too deep for the jump to clear the kitchen: no Bert")
	_check(B.geometry(me, Vector3(2.0, 1.1, 0.8), back, 1.0, speed, reach, margin).is_empty(), "ball not beside the sideline: no Bert")
	_check(B.geometry(me, Vector3(3.0, 1.1, 3.0), back, 1.0, speed, reach, margin).is_empty(), "ball behind the kitchen: no Bert")
	# The Erne script still loads with its own numbers.
	var E = load("res://scripts/match_erne_action.gd")
	_check(E != null, "match_erne_action.gd loads")
	if E != null:
		_check(is_equal_approx(E.PREPARE_TIME, 0.12) and is_equal_approx(E.MAX_APPROACH, 1.55) and is_equal_approx(E.JUMP_HEIGHT, 0.24) and is_equal_approx(E.LANDING_MARGIN, 0.42), "Erne constants unchanged")
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
