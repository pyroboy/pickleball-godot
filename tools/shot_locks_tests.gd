extends SceneTree
## Headless tests for the shot locks (s4-trials-locks): scripts/shot_motion_context.gd commit()
## with the raw keys "force_style" / "withheld_styles", ShotBook.withheld_styles (basics never
## withheld), and human_contact_controller.gd lock_options (switch off adds nothing; on adds the
## book's locked styles outside practice; a ShotTrial adds force_style).
## Run: godot --headless --path . -s tools/shot_locks_tests.gd -- --pin-settings

const Context := preload("res://scripts/shot_motion_context.gd")
const ShotStyle := preload("res://scripts/shot_style.gd")
const ShotBook := preload("res://scripts/progress/shot_book.gd")
const ProgressBook := preload("res://scripts/progress/progress_book.gd")


var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

class FakeGame extends Node:
	var practice := false
	func _is_practice() -> bool: return practice

class FakeTrial extends Node:
	var style := ""
	func forced_style() -> String: return style

## A raw as rally_motion_context.capture builds it (no Stage 4 keys).
func _raw(over: Dictionary) -> Dictionary:
	var r := {"incoming_velocity": Vector3(0, -1.0, 4.0), "contact_local": Vector3(0.35, 0.35, 0.55), "contact_height": 0.35,
		"bounces": 1, "time_since_bounce": 0.4, "time_to_contact": 0.3, "charge": 0.3, "spin_mode": 0,
		"shot_intent": "DROP", "shot_type": "DINK", "tactic": "DINK", "target": Vector3(0.8, 0, -1.5), "arc": 0.0,
		"near_kitchen": true, "flight_id": 7, "depth": 1.9, "trait": 0, "velocity_source": "observed",
		"bounce_age_source": "observed", "required_bounces": 1, "outside_post": false, "poach": false,
		"ball_behind": false, "lob_retrieval": false}
	for k in over: r[k] = over[k]
	return r

func _initialize() -> void:
	var lib = PostureLibrary.instance()
	var locked: Array = ShotBook.withheld_styles(ProgressBook.empty())
	# --- the book: basics never withheld, only pose-file styles.
	for k in ShotBook.ENTRIES:
		if str(ShotBook.ENTRIES[k][0]) == ShotBook.BASIC: _check(not locked.has(k), "basic %s is never withheld" % k)
	for k in locked: _check(ShotStyle.STYLES.has(k) and int(ShotStyle.STYLES[k][0]) >= 0, "withheld %s is a pose-file style" % k)
	_check(locked.has("ROLL_DINK") and locked.has("PUNCH"), "a fresh book withholds ROLL_DINK and PUNCH (%d styles)" % locked.size())
	_check(ShotBook.withheld_now() == locked, "withheld_now under --pin-settings is the fresh book")
	var all_open := ProgressBook.empty()
	all_open["shots"] = {}
	for k in locked: all_open.shots[k] = {"unlocked": true, "by": "trial"}
	_check(ShotBook.withheld_styles(all_open).is_empty(), "every style unlocked: nothing withheld")

	# --- commit: find contact poses and raws whose picked style the fresh book has locked.
	var found := []
	var variants := [{}, {"shot_intent": "AUTO", "tactic": "", "shot_type": "GROUNDSTROKE", "charge": 0.7, "incoming_velocity": Vector3(0, 0, 9.0), "contact_height": 1.0, "contact_local": Vector3(0.4, 1.0, 0.7), "bounces": 0, "depth": 2.2},
		{"charge": 0.6, "spin_mode": 1}, {"contact_height": 0.9, "contact_local": Vector3(0.4, 0.9, 0.6), "bounces": 0, "incoming_velocity": Vector3(0, 0, 5.0)}]
	var picked_styles := {}
	var plain_contexts := 0
	for def in lib.all_definitions():
		if not def.has_zone: continue
		for v in variants:
			var raw := _raw(v)
			var plain: Dictionary = Context.commit(def, raw)
			plain_contexts += 1
			if plain.has("withheld_style"): _check(false, "pose %d: no keys -> no withheld_style" % def.posture_id)
			# No keys: the same context as an empty withheld list (the switch off adds no key at all).
			var empty_list: Dictionary = Context.commit(def, _raw(v).merged({"withheld_styles": []}))
			if str(empty_list) != str(plain): _check(false, "pose %d: an empty withheld list changes nothing" % def.posture_id)
			var style := str(plain.style)
			if style != "": picked_styles[style] = true
			if style != "" and locked.has(style) and found.size() < 6: found.append([def, v, style])
	_check(plain_contexts > 20, "%d plain contexts committed without the Stage 4 keys" % plain_contexts)
	_check(not found.is_empty(), "some picked styles are locked in a fresh book: %s" % [picked_styles.keys()])
	for f in found:
		var def = f[0]
		var style: String = f[2]
		var plain: Dictionary = Context.commit(def, _raw(f[1]))
		var raw_w := _raw(f[1]); raw_w["withheld_styles"] = locked.duplicate()
		var w: Dictionary = Context.commit(def, raw_w)
		_check(str(w.style) == "" and str(w.withheld_style) == style, "pose %d: withheld %s plays plain (style '%s', withheld '%s')" % [def.posture_id, style, w.style, w.get("withheld_style", "")])
		var same := true
		for k in plain:
			if k == "style": continue
			if str(plain[k]) != str(w.get(k)): same = false
		_check(same and w.size() == plain.size() + 1, "pose %d: withholding changes only style (+ withheld_style)" % def.posture_id)
		var raw_other := _raw(f[1]); raw_other["withheld_styles"] = ["SOME_OTHER"]
		var o: Dictionary = Context.commit(def, raw_other)
		_check(str(o.style) == style and not o.has("withheld_style"), "pose %d: a list without %s keeps it" % [def.posture_id, style])
		var raw_f := _raw(f[1]); raw_f["withheld_styles"] = locked.duplicate(); raw_f["force_style"] = "FLICK"
		var forced: Dictionary = Context.commit(def, raw_f)
		_check(str(forced.style) == "FLICK" and not forced.has("withheld_style"), "pose %d: force_style wins over withheld" % def.posture_id)
	var def0 = lib.get_def(13) if lib.get_def(13) != null else lib.all_definitions()[0]
	var raw_bad := _raw({}); raw_bad["force_style"] = "NOT_A_STYLE"
	_check(str(Context.commit(def0, raw_bad).style) == str(Context.commit(def0, _raw({})).style), "an unknown force_style is ignored")
	var raw_name := _raw({}); raw_name["force_style"] = "ROLL_DINK"
	_check(str(Context.commit(def0, raw_name).style) == "ROLL_DINK", "force_style ROLL_DINK reaches the context")
	_check(Context.commit(def0, {}).style == "", "an empty raw still has no style")

	# --- the controller's options.
	var game := FakeGame.new()
	root.add_child(game)
	var hc = load("res://scripts/human_contact_controller.gd").new(null, null)
	var settings = root.get_node("Settings")
	settings.set_session_override("gameplay.shot_locks", false)
	_check(hc.lock_options(game).is_empty(), "switch off, no trial: lock_options adds nothing")
	_check(hc.lock_options(null).is_empty(), "no game: nothing")
	settings.set_session_override("gameplay.shot_locks", true)
	var on: Dictionary = hc.lock_options(game)
	_check(on.has("withheld_styles") and on.withheld_styles == locked and not on.has("force_style"), "switch on: the book's locked styles (%d)" % (on.get("withheld_styles", []) as Array).size())
	game.practice = true
	_check(not hc.lock_options(game).has("withheld_styles"), "switch on in practice: nothing withheld")
	game.practice = false
	settings.set_session_override("gameplay.shot_locks", false)
	var trial := FakeTrial.new()
	trial.name = "ShotTrial"
	game.add_child(trial)
	_check(hc.lock_options(game).is_empty(), "a ShotTrial forcing nothing adds nothing")
	trial.style = "ROLL_DINK"
	_check(hc.lock_options(game) == {"force_style": "ROLL_DINK"}, "a ShotTrial adds force_style")
	# clear_session_override emits settings_changed with get_value, which needs the loaded
	# config (the autoload's _ready has not run in _initialize): drop the override directly.
	settings._session_overrides.erase("gameplay.shot_locks")
	game.queue_free()
	print("SHOT LOCKS  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
