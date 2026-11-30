extends SceneTree
## Headless human-seat probe: plays the match as the human (holds HIT while a ball comes in,
## releases near it; pulses HIT to serve). Timings go to logs/perf.jsonl (or --perf-out=).
## tools/human_seat_bench.sh runs it and sums the human seat's tick cost.
## Run: godot --headless --path . --fixed-fps 60 -s tools/_human_perf_probe.gd -- --mobile-runtime --doubles --seed=1 [--hp-seconds=60]
##   --perf-toggles=human_plan_once=0,touch_on_change=1   set PerfToggles before the match loads
##   --blend-probe   also report who calls stroke_swing_path.blend_pose most in one tick
##   --hp-aim        before each human contact and serve, drag the HIT pad toward a deep corner
##                   (alternating left / right) the way a thumb aims (mobile_controls.gd), so the
##                   aim plants and the rally aim focus (solo_aim_focus.gd) can engage
##   --pin-settings --set=gameplay.k=v   settings from pins / defaults, never the saved file
##   --hp-late-tap   the phone pattern (docs/FUN_PLAN.md B1a): a soft incoming ball is not held
##                   early; HIT is tapped (0.1 s) at its first bounce on the human's side
## At the end: "PROBE outcome:" lines and a "probe_outcome" perf note (serves, hits, misses,
## faults, points, rally length, aim focus engagements and time in aim slow motion).
var Path   # loaded at run time: the script needs the autoloads
var _game: Node
var _t := 0.0
var _seconds := 60.0
var _held := false
var _worst := 0
var _worst_callers: Dictionary = {}
var _total: Dictionary = {}
var _ticks := 0
var _busy_ticks := 0
var _blend := false
var _presses := 0
var _hits := 0
var _flight := -1
var _aim := false
var _late_tap := false
var _tap_shot := -1               # point_ending.shots of the soft ball already tapped
var _tap_until := -1.0
var _aim_side := 1.0             # +1 deep right, -1 deep left (flips every press)
var _serves := 0
var _human_hits := 0
var _misses := 0                 # lost by a double bounce on an opponent shot the human seat owned
var _errors := 0                 # lost on the human's own shot into the net / out
var _faults := 0                 # lost on a rule fault of the human seat
var _won := 0
var _lost := 0
var _rally_shots: Array = []
var _endings: Dictionary = {}
var _last_ending = null
var _owned_shot := -1            # contact number (point_ending.shots) of the last opponent shot team 0's coordinator gave to the human seat
var _last_shots := 0
var _focus_was := false
var _focus_engagements := 0
var _focus_frames := 0           # rendered frames in aim slow motion (60 fps: frames / 60 = real seconds on a phone)
var _focus_usec := 0             # this Mac's wall time in aim slow motion
var _focus_last_usec := 0
var _frames := 0
var _scorer_hooked := false

class Driver extends Node:
	var bench
	func _physics_process(delta: float) -> void: bench._tick(delta)
	func _process(_delta: float) -> void: bench._frame()

func _initialize() -> void:
	var toggles = load("res://scripts/debug/perf_toggles.gd")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hp-seconds="): _seconds = float(a.trim_prefix("--hp-seconds="))
		if a == "--blend-probe": _blend = true
		if a == "--hp-aim": _aim = true
		if a == "--hp-late-tap": _late_tap = true
		if a.begins_with("--perf-toggles="):
			for kv in a.trim_prefix("--perf-toggles=").split(",", false):
				var parts: PackedStringArray = kv.split("=")
				if parts.size() == 2: toggles.set_toggle(parts[0], parts[1] not in ["0", "false", "off"])
	var state: PackedStringArray = []
	for n in toggles.NAMES: state.append("%s=%d" % [n, int(toggles.get_toggle(n))])
	print("PROBE toggles: " + ", ".join(state))
	print("PROBE settings: pinned=%s aim=%s" % [str(load("res://scripts/runtime_policy.gd").pin_settings), str(_aim)])
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new()
	d.bench = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and _game.is_inside_tree(): current_scene = _game
	if _blend: _blend_tick()
	if _t < 2.0: return
	var ball = _game.ball
	var player = _game.player_left
	if not _scorer_hooked and _game.get("rally_scorer") != null:
		_scorer_hooked = true
		_game.rally_scorer.rally_ended.connect(_on_rally_ended)   # after the game's own handler
	if ball.flight_id != _flight:
		_flight = ball.flight_id
		if ball.is_in_play and ball.last_hit_by == player.player_num: _hits += 1   # every flight, bounces included (kept as before)
	# One contact = one step of point_ending.shots (flight ids also change on each bounce).
	var shots: int = int(_game.point_ending.shots)
	if shots != _last_shots:
		_last_shots = shots
		if shots > 0 and int(ball.last_hit_actor_id) == player.get_actor_id():
			if shots == 1: _serves += 1
			else: _human_hits += 1
	if ball.is_in_play and int(ball.last_hit_team_id) == 1 and shots > 0 and _owner_is_human(): _owned_shot = shots
	var want := false
	if ball.is_in_play:
		var to_player: Vector3 = player.global_position - ball.global_position
		var incoming: bool = ball.linear_velocity.z > 0.5 and ball.last_hit_by != player.player_num
		want = incoming and Vector2(to_player.x, to_player.z).length() >= 1.4
		if _late_tap and ball.last_hit_by != player.player_num and Vector3(ball.linear_velocity).length() < 9.0:
			# A soft ball: no early hold; one short tap at its first bounce on this side.
			want = _t < _tap_until
			var on_side: bool = ball.global_position.z * player.global_position.z > 0.0
			if _tap_shot != shots and ball.bounces_since_last_hit == 1 and on_side:
				_tap_shot = shots
				_tap_until = _t + 0.1
				want = true
	else:
		want = fmod(_t, 1.2) < 0.6
	if want and not _held:
		_set_hit(true); _held = true; _presses += 1
		if _aim: _aim_drag()
	elif not want and _held: _set_hit(false); _held = false
	if _t > _seconds: _report()

## HIT goes through the touch pad like a thumb (mobile_controls.gd), so the touch path is timed
## too; without the portrait touch controls it falls back to the ui_accept action.
func _set_hit(down: bool) -> void:
	var mobile = _game.get("mobile_controls")
	if mobile == null or not mobile.enabled:
		if down: Input.action_press("ui_accept")
		else: Input.action_release("ui_accept")
		return
	var ev := InputEventScreenTouch.new()
	ev.index = 3
	ev.pressed = down
	ev.position = mobile._charge_center
	mobile._input(ev)

## A thumb aims by dragging on the HIT pad while it holds (mobile_controls._update_shot_drag ->
## aim_direction -> aim_controller.nudge); the held, reachable aim then plants by itself.
## Up the screen is deep when the far court is at -z (aim_controller._end_sign).
func _aim_drag() -> void:
	var mobile = _game.get("mobile_controls")
	if mobile == null or not mobile.enabled: return
	_aim_side = -_aim_side
	var end_sign: float = float(_game.aim_controller._end_sign) if _game.aim_controller != null else 1.0
	var ev := InputEventScreenDrag.new()
	ev.index = 3
	ev.position = mobile._charge_center + Vector2(_aim_side, -1.0).normalized() * end_sign * mobile._charge_radius * 0.95
	mobile._input(ev)

## Team 0's coordinator: is the incoming ball the human seat's to play (the AI partner's view).
func _owner_is_human() -> bool:
	var coord = _game.get("team_coordination")
	if coord == null: return false
	var me: int = _game.player_left.get_actor_id()
	for p in _game.get_players():
		if p == _game.player_left or p.team_id != 0: continue
		var d: Dictionary = coord.last_decision_by_actor.get(p.get_actor_id(), {})
		if not d.is_empty(): return int(d.get("owner", -1)) == me
	return false

func _frame() -> void:
	_frames += 1
	if _game == null or not _game.is_inside_tree() or _game.get("aim_focus") == null: return
	var on: bool = bool(_game.aim_focus.active)
	var now: int = Time.get_ticks_usec()
	if on:
		_focus_frames += 1
		if _focus_was: _focus_usec += now - _focus_last_usec
		else: _focus_engagements += 1
	_focus_last_usec = now
	_focus_was = on

## Each point as the game classified it (game.last_point_ending, scripts/point_ending.gd).
func _on_rally_ended(winner: int, reason: String, _detail: String) -> void:
	var e = _game.get("last_point_ending")
	if not (e is Dictionary) or is_same(e, _last_ending): return
	_last_ending = e
	if winner == 0: _won += 1
	elif winner == 1: _lost += 1
	_rally_shots.append(int(e.get("shots", 0)))
	_endings[str(e.get("ending", ""))] = int(_endings.get(str(e.get("ending", "")), 0)) + 1
	var owned: int = _owned_shot
	_owned_shot = -1
	if winner != 1: return
	var me: int = _game.player_left.get_actor_id()
	var actor: int = int(e.get("actor", -1))
	match str(e.get("ending", "")):
		"RULE_FAULT": if actor == me: _faults += 1
		"FORCED_ERROR", "UNFORCED_ERROR": if actor == me: _errors += 1
		"WINNER", "UNCOVERED": if reason == "DOUBLE_BOUNCE" and owned == int(e.get("shots", -2)): _misses += 1

func _blend_tick() -> void:
	if Path == null: Path = load("res://scripts/around_body.gd")
	# Callers of the tick that just ran.
	var n := 0
	for k in Path._probe: n += int(Path._probe[k])
	_ticks += 1
	if n > 20: _busy_ticks += 1
	for k in Path._probe: _total[k] = int(_total.get(k, 0)) + int(Path._probe[k])
	if n > _worst and _game.ball.is_in_play:
		_worst = n; _worst_callers = Path._probe.duplicate()
	Path._probe.clear()

func _report() -> void:
	if _held: _set_hit(false); _held = false
	print("PROBE done: %.0f s, HIT presses %d, human-side hits %d" % [_t, _presses, _hits])
	var mean: float = 0.0
	for n in _rally_shots: mean += float(n)
	mean = mean / float(maxi(_rally_shots.size(), 1))
	var outcome := {"game_seconds": snappedf(_t, 0.1), "aim": _aim, "human_serves": _serves, "human_hits": _human_hits,
		"human_misses": _misses, "human_errors": _errors, "human_faults": _faults, "points_won": _won, "points_lost": _lost,
		"points": _rally_shots.size(), "mean_shots": snappedf(mean, 0.01), "endings": _endings,
		"aim_focus_engagements": _focus_engagements, "aim_focus_real_s": snappedf(float(_focus_frames) / 60.0, 0.01),
		"aim_focus_mac_wall_s": snappedf(float(_focus_usec) / 1000000.0, 0.01), "frames": _frames}
	print("PROBE outcome: %.0f game s, human serves %d, human hits %d, misses %d, errors %d, faults %d" % [_t, _serves, _human_hits, _misses, _errors, _faults])
	print("PROBE outcome: team 0 won %d lost %d of %d points, mean %.2f shots per rally, endings %s" % [_won, _lost, _rally_shots.size(), mean, str(_endings)])
	print("PROBE outcome: aim focus engaged %d times, %.2f s real time in aim slow motion (%d frames at 60 fps; Mac wall %.2f s)" % [_focus_engagements, float(_focus_frames) / 60.0, _focus_frames, float(_focus_usec) / 1000000.0])
	root.get_node("PerfMonitor").note("probe_outcome", outcome)   # autoloads are not identifiers in a -s script
	if _blend:
		print("PROBE ticks=%d  ticks with over 20 blends=%d  worst tick=%d blends" % [_ticks, _busy_ticks, _worst])
		var keys: Array = _worst_callers.keys()
		keys.sort_custom(func(a, b): return int(_worst_callers[a]) > int(_worst_callers[b]))
		for k in keys.slice(0, 8): print("  worst tick %4d  %s" % [_worst_callers[k], k])
		keys = _total.keys()
		keys.sort_custom(func(a, b): return int(_total[a]) > int(_total[b]))
		for k in keys.slice(0, 10): print("  total %7d  %s" % [_total[k], k])
	quit()
