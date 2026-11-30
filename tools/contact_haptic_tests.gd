extends SceneTree
## Contact vibration by tier (scripts/fx/contact_haptic.gd, docs/FUN_PLAN.md B3.1): which pulse
## each hit gets, only your own hits pulse, a PERFECT adds a second pulse whether the grade comes
## before or just after contact, and the setting turns it off.
## Run: godot --headless --path . -s tools/contact_haptic_tests.gd


var _checks := 0
var _fails := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	await process_frame   # the autoloads (Settings, PerfMonitor) finish loading first
	var Haptic = load("res://scripts/fx/contact_haptic.gd")
	_check(Haptic.pulse_kind("DINK", 4.0, false) == "soft", "a dink is soft")
	_check(Haptic.pulse_kind("RESET", 7.0, false) == "soft", "a reset is soft")
	_check(Haptic.pulse_kind("DRIVE", 10.0, false) == "normal", "a 10 m/s drive is normal")
	_check(Haptic.pulse_kind("DRIVE", 14.0, false) == "power", "a 14 m/s drive is power")
	_check(Haptic.pulse_kind("SMASH", 9.0, false) == "big", "a smash is big")
	_check(Haptic.pulse_kind("DRIVE", 6.0, false) == "soft", "a slow drive (under 8 m/s) is soft")
	var me := Node.new()
	var other := Node.new()
	var h = Haptic.new()
	h.human_override = me
	var sent: Array = []
	h.dispatch = func(ms: int, amp: float) -> void: sent.append([ms, amp])
	root.add_child(h)
	h._on_shot(other, "DRIVE", 14.0, Vector3.ZERO)
	_check(sent.is_empty(), "someone else's hit sends nothing")
	h._on_shot(me, "DINK", 4.0, Vector3.ZERO)
	_check(sent.size() == 1 and sent[0][0] == 8, "your dink: one 8 ms pulse")
	sent.clear()
	h._process(1.0)   # well past the dink, so this PERFECT belongs to the next hit
	h._on_grade("PERFECT")
	h._process(0.1)
	h._on_shot(me, "DRIVE", 14.0, Vector3.ZERO)
	_check(sent.size() == 1 and sent[0][0] == 18, "PERFECT before a power hit: first pulse 18 ms")
	h._process(0.05)
	_check(sent.size() == 2 and float(sent[1][1]) == 1.0, "... then the PERFECT pulse 40 ms later")
	sent.clear()
	h._process(2.0)
	h._on_shot(me, "DRIVE", 10.0, Vector3.ZERO)
	h._process(0.1)
	h._on_grade("PERFECT")
	h._process(0.05)
	_check(sent.size() == 2, "PERFECT just after contact still adds the second pulse")
	sent.clear()
	h._process(2.0)
	h._on_shot(me, "DRIVE", 10.0, Vector3.ZERO)
	h._process(0.1)
	_check(sent.size() == 1, "no PERFECT: one pulse only")
	print("contact_haptic_tests: %d checks, %d failed" % [_checks, _fails])
	h.queue_free(); me.free(); other.free()
	quit(1 if _fails > 0 else 0)
