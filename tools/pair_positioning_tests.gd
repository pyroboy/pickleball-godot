extends SceneTree
## Headless tests for the doubles pair movement maths (scripts/pair_positioning.gd) and the
## middle-ball rule in the team coordinator.
## Run: godot --headless --path . -s tools/pair_positioning_tests.gd

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _initialize() -> void:
	var P = load("res://scripts/pair_positioning.gd")
	var T = load("res://scripts/gameplay_tuning.gd")
	# Slide: ball wide right -> right player near the line, left player in the middle.
	var right: float = P.slide_x(1.0, 3.0)
	var left: float = P.slide_x(-1.0, 3.0)
	_check(right > 2.2 and right < 3.05, "near player guards the line (%.2f)" % right)
	_check(absf(left) < 0.5, "far player guards the middle (%.2f)" % left)
	_check(is_equal_approx(right - left, 2.0 * T.PAIR_LANE), "the pair keeps its spacing while sliding")
	_check(is_equal_approx(P.slide_x(1.0, 0.0), T.PAIR_LANE), "ball in the middle: own lane")
	_check(P.is_far(-1.0, 3.0) and not P.is_far(1.0, 3.0), "far partner is the one away from the ball")
	# Threat: a ball flying away to the right is read at the opponents' depth.
	var threat: float = P.threat_x(Vector3(0, 1, 1), Vector3(2, 0, -8), 4.0, 1.0)
	_check(threat > 1.0 and threat < 1.5, "threat follows the ball's line (%.2f)" % threat)
	_check(is_equal_approx(P.threat_x(Vector3(2, 1, -5), Vector3(3, 0, -8), 4.0, 1.0), 2.0), "past the opponents: where the ball is")
	# Link: partner pulled wide right -> the left player closes in; never crowds.
	_check(is_equal_approx(P.link_x(-1.35, -1.0, 2.9), 2.9 - T.PAIR_GAP_MAX), "closes the gap to a wide partner")
	_check(is_equal_approx(P.link_x(0.5, -1.0, 1.0), 1.0 - T.PAIR_GAP_MIN), "does not crowd the partner")
	# Cover while the partner hits wide: toward the middle, not past it by more than PAIR_COVER_CROSS.
	_check(is_equal_approx(P.cover_x(2.9, -1.0), 2.9 - T.PAIR_GAP_COVER), "cover follows a wide hitter")
	_check(is_equal_approx(P.cover_x(1.0, -1.0), -T.PAIR_LANE), "cover never wider than the lane")
	_check(P.cover_x(3.4, -1.0) <= T.PAIR_COVER_CROSS + 1e-6, "cover stops just past the middle")
	# Depth: moving up together, but a player set at the line stays.
	_check(is_equal_approx(P.linked_depth(3.05, 6.0, 7.0), 6.0), "waits a step ahead of a partner who is back")
	_check(is_equal_approx(P.linked_depth(3.05, 3.2, 7.0), 3.05), "holds the line once set")
	_check(is_equal_approx(P.linked_depth(3.05, 4.0, 7.0), 4.0), "never steps back to wait for the partner")
	_check(is_equal_approx(P.hold_line(5.9, 3.3), 3.3), "kitchen player holds the line while the partner returns the serve")
	_check(is_equal_approx(P.hold_line(5.9, 1.5), 3.05), "a player inside the kitchen steps out to the line, no farther")
	_check(is_equal_approx(P.hold_line(5.9, 6.8), 5.9), "a player who is back takes the cover depth")
	# Middle ball: side 0 forehand is +x, so the left player's forehand is in the middle.
	_check(P.forehand_middle(-1.35, 1.35, 0.1, 1.0), "left player (side 0) has the forehand in the middle")
	_check(not P.forehand_middle(1.35, -1.35, 0.1, 1.0), "right player (side 0) has the backhand there")
	_check(P.forehand_middle(1.35, -1.35, 0.1, -1.0), "mirrored on the far side")
	_check(not P.forehand_middle(-1.35, 1.35, 1.0, 1.0), "not a middle ball")
	# Coordinator: two equal offers on a middle ball -> the forehand player takes it.
	var C = load("res://scripts/team_shot_coordinator.gd").new()
	var actors: Array = []
	for a in [[0, 0, 0, -1.35, 3.0], [1, 0, 0, 1.35, 3.0], [2, 1, 1, -1.35, -3.0], [3, 1, 1, 1.35, -3.0]]:
		actors.append({"actor_id": a[0], "team_id": a[1], "court_side": a[2], "home": Vector3(a[3], 0, a[4]), "pair": true, "forehand_x": 1.0 if a[2] == 0 else -1.0})
	_check(C.configure(actors), "coordinator configured")
	var ctx: Dictionary = {"flight_id": 5, "reset_generation": 1, "service_token": 1, "required_receiver": -1, "incoming_team": 1, "in_play": true, "eligible_play": true, "both_bounces_complete": true}
	for frame in [10, 11]:
		C.begin_frame(frame, frame / 30.0, ctx)
		for id in [2, 3]:   # far side: the forehand is -x, so actor 3 (right in world x) has it in the middle
			var x: float = -1.35 if id == 2 else 1.35
			C.publish(id, {"flight_id": 5, "root": Vector3(x, 0, -3), "velocity": Vector3.ZERO, "target": Vector3(x * 0.4, 0, -3), "contact": Vector3(0.0, 0.8, -3), "time": 0.8, "reachable": true, "ready": true, "sample_age": 0.0, "latency": 0.0})
	# (Without the rule the tie goes to the lower id, actor 2.)
	_check(int(C.decision(3).owner) == 3, "middle ball goes to the forehand player (owner %d)" % int(C.decision(3).owner))
	var cover: Vector3 = C.decision(2).target
	_check(cover.x <= -T.PAIR_LANE + 0.01, "the other partner gives way to its lane (%.2f)" % cover.x)
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
