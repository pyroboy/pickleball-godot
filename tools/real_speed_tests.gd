extends SceneTree
## Real speed check (gameplay.aim_speed: 0 Casual, 1 Real speed, 2 Short window).
## Pure: SoloAimFocus.window_seconds per mode, unknown modes act as Casual.
## Scene: loads scenes/game.tscn as singles, waits until the human may serve, then for each
## mode sets SoloAimFocus.aim_speed_override, calls aim_focus.begin_hold() and drives
## aim_focus.tick() on a test clock (50 ms per frame, so deadlines are exact):
##   0 -> an "aim_focus" slow-mo request is live, Engine.time_scale < 1, released at 4 s;
##   1 -> holding stays true, no request ever, time_scale stays 1.0, nothing drawn;
##   2 -> request live, released by 0.35 s.
## Never writes the real settings (override only); profile writes go to
## user://swarm_test/s2-real-speed/ (removed after).
## Run: godot --headless --path . --fixed-fps 60 -s tools/real_speed_tests.gd -- --mobile-runtime

const PlayerProfile = preload("res://scripts/player_profile.gd")
## Loaded at run time: the script uses autoloads, which do not exist at compile time here.
var Focus: GDScript
const TEST_ROOT := "user://swarm_test/s2-real-speed/"
const STEP_USEC := 50000

var _game: Node
var _t := 0.0
var _fails := 0
var _checks := 0
var _phase := "wait"
var _mode := 0
var _t0 := 0
var _k := 0
var _ever_request := false
var _ever_drawn := false
var _ever_slow := false
var _released_at := -1

class Driver extends Node:
	var bench
	func _process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	Focus = load("res://scripts/solo_aim_focus.gd")
	PlayerProfile.root = TEST_ROOT
	_wipe()
	set_meta("local_doubles", false)
	_pure_checks()
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new()
	d.bench = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _wipe() -> void:
	_remove_dir(TEST_ROOT.trim_suffix("/"))
	DirAccess.remove_absolute("user://swarm_test")   # only if empty

func _remove_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	for f in d.get_files(): d.remove(f)
	for sub in d.get_directories(): _remove_dir(path.path_join(sub))
	DirAccess.remove_absolute(path)

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _pure_checks() -> void:
	_check(is_equal_approx(Focus.window_seconds(0, 3.0), 3.0), "casual window 3.0 -> 3.0")
	_check(is_equal_approx(Focus.window_seconds(0, 0.2), 1.0), "casual window 0.2 -> 1.0 (clamp)")
	_check(is_equal_approx(Focus.window_seconds(0, 9.0), 5.0), "casual window 9 -> 5.0 (clamp)")
	_check(is_equal_approx(Focus.window_seconds(0, NAN), 3.0), "casual window NaN -> 3.0 fallback")
	for x in [0.2, 3.0, 9.0]:
		_check(is_equal_approx(Focus.window_seconds(2, x), 0.3), "short window (%s) -> 0.3" % x)
		_check(Focus.window_seconds(1, x) == 0.0, "real speed (%s) -> 0.0" % x)
	for bad in [7, -3, 1.5, "1", null]:
		var m: int = Focus.valid_mode(bad)
		_check(m == Focus.AIM_CASUAL, "unknown mode %s acts as Casual" % [bad])
		_check(is_equal_approx(Focus.window_seconds(m, 3.0), 3.0), "unknown mode %s window as Casual" % [bad])
	_check(Focus.valid_mode(1.0) == Focus.AIM_REAL and Focus.valid_mode(2) == Focus.AIM_SHORT, "1.0 and 2 read as Real / Short")

func _focus(): return _game.aim_focus

func _ts() -> Node: return root.get_node("TimeScale")

func _request_live() -> bool: return _ts()._slowmo_sources.has("aim_focus")

func _drawn() -> bool:
	var f = _focus()
	return f._presentation or f._dim.visible or f._lens.visible or f._drawing.visible

func _start_mode(mode: int) -> void:
	_mode = mode
	Focus.aim_speed_override = mode
	_check(_focus().aim_speed() == mode, "mode %d: aim_speed() reads the override" % mode)
	_t0 = Time.get_ticks_usec()
	var ok: bool = _focus().begin_hold(_t0)
	_check(ok, "mode %d: begin_hold accepted while the human may serve" % mode)
	_check(_focus().holding and _focus().started_usec == _t0, "mode %d: holding and started_usec kept" % mode)
	_k = 0
	_ever_request = _request_live()
	_ever_slow = Engine.time_scale < 1.0
	_ever_drawn = false
	_released_at = -1
	_phase = "mode"

## One test frame: advance the test clock and tick the focus as if the button were held.
func _step_mode() -> void:
	var f = _focus()
	_k += 1
	var now: int = _t0 + _k * STEP_USEC
	f.tick(now, true)
	var live: bool = _request_live()
	_ever_request = _ever_request or live
	_ever_slow = _ever_slow or Engine.time_scale < 1.0
	_ever_drawn = _ever_drawn or _drawn()
	if _ever_request and not live and _released_at < 0: _released_at = now - _t0
	var limit: int = 4200000 if _mode == Focus.AIM_CASUAL else (2000000 if _mode == Focus.AIM_REAL else 500000)
	if _k * STEP_USEC < limit: return
	match _mode:
		0:
			_check(_ever_request and _ever_slow, "casual: aim_focus slow-mo was live and time_scale < 1")
			_check(_released_at == 4000000, "casual: released at 4.0 s (got %.2f s)" % (_released_at / 1e6))
			_check(f.exhausted, "casual: exhausted after the 4 s hold")
			_check(_ever_drawn, "casual: focus presentation shown (proves the drawn check sees it)")
		1:
			_check(f.holding, "real speed: still holding after 2 s")
			_check(not _ever_request, "real speed: no aim_focus slow-mo request ever")
			_check(not _ever_slow and Engine.time_scale == 1.0, "real speed: Engine.time_scale stayed 1.0")
			_check(not _ever_drawn and not f.active, "real speed: no dim, lens or arc shown")
		2:
			_check(_ever_request and _ever_slow, "short window: aim_focus slow-mo was live and time_scale < 1")
			_check(_released_at > 0 and _released_at <= 350000, "short window: released by 0.35 s (got %.2f s)" % (_released_at / 1e6))
			_check(is_equal_approx(_ts().slowmo_scale(), 1.0), "short window: no slow-mo left after release")
			_check(_ever_drawn, "short window: focus presentation shown while active")
	f.end_hold()
	_check(not _request_live() and not f.holding, "mode %d: end_hold releases everything" % _mode)
	_phase = "next"

func _rally_window_checks() -> void:
	var slider: float = float(root.get_node("Settings").get_value("gameplay.aim_focus_seconds", 3.0))
	Focus.aim_speed_override = 0
	_check(is_equal_approx(_focus().rally_window_seconds(), clampf(slider, 1.0, 5.0)), "rally window casual = slider clamp (%.2f)" % _focus().rally_window_seconds())
	Focus.aim_speed_override = 1
	_check(_focus().rally_window_seconds() == 0.0, "rally window real speed = 0.0")
	Focus.aim_speed_override = 2
	_check(is_equal_approx(_focus().rally_window_seconds(), 0.3), "rally window short = 0.3")
	Focus.aim_speed_override = 7
	_check(_focus().aim_speed() == 0 and is_equal_approx(_focus().rally_window_seconds(), clampf(slider, 1.0, 5.0)), "rally window unknown mode = casual")
	Focus.aim_speed_override = -1

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and is_instance_valid(_game) and _game.is_inside_tree(): current_scene = _game
	if _t > 90.0:
		_check(false, "timed out in phase %s" % _phase)
		_finish()
		return
	match _phase:
		"wait":
			if _t < 1.0 or not _game.is_node_ready() or _game.aim_focus == null: return
			if not (_game.human_may_serve() and _game.aim_focus._eligible()): return
			_check(not bool(_game.doubles_mode), "match loaded as singles")
			_check(_game.aim_focus.is_solo(), "solo human seat")
			# The test drives tick() itself on a test clock; the node's own _process would
			# end the hold (no button is held headless).
			_game.aim_focus.set_process(false)
			_start_mode(Focus.AIM_CASUAL)
		"mode":
			_step_mode()
		"next":
			if _mode == Focus.AIM_CASUAL: _start_mode(Focus.AIM_REAL)
			elif _mode == Focus.AIM_REAL: _start_mode(Focus.AIM_SHORT)
			else:
				_rally_window_checks()
				_finish()
		_:
			pass

func _finish() -> void:
	Focus.aim_speed_override = -1
	_check(Focus.aim_speed_override == -1, "override reset to -1")
	_phase = "done"
	print("\nreal_speed_tests: %d/%d passed" % [_checks - _fails, _checks])
	if is_instance_valid(_game): _game.queue_free()
	_wipe()
	quit(1 if _fails > 0 else 0)
