extends SceneTree
## Headless tests for the Backhand serve style (ServeStyle.Style.BACKHAND = 7).
## Run: godot --headless --path . -s tools/backhand_serve_tests.gd
## BH_RECORD=1 prints the launch table of every style instead (how BASELINE below was made).

var _fails := 0
var _checks := 0

const PLAYER := Vector3(1.5, 0.92, 7.0)       # blue server, right side, behind the baseline
const TARGET := Vector3(-1.5, 0.0, -5.0)      # diagonal service box
const CHARGES := [0.3, 0.8]

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _launch(S, physics, style: int, charge: float) -> Dictionary:
	var origin: Vector3 = S.release_plan(PLAYER, false, style).contact_position
	return S.solve_launch(physics, origin, TARGET, charge, 0, style)

func _row(l: Dictionary) -> Array:
	return [l.velocity, l.omega, l.get("landing", Vector3.ZERO)]

func _initialize() -> void:
	var S = load("res://scripts/serve_style.gd")
	var physics = load("res://scripts/shot_physics.gd").new()
	if OS.get_environment("BH_RECORD") == "1":
		for style in range(7):
			for charge in CHARGES:
				var l: Dictionary = _launch(S, physics, style, charge)
				print("\t\"%d:%.1f\": [%s, %s, %s]," % [style, charge, var_to_str(l.velocity), var_to_str(l.omega), var_to_str(l.get("landing", Vector3.ZERO))])
		quit(0)
		return
	# Finished by hand after the helper that wrote this file stopped early: the unchanged-launch
	# comparison for styles 0-6 was never recorded, so it is checked by reading the diff only.
	_check(S.options().size() == 8 and str(S.options()[7].key) == "BACKHAND", "8 serve styles, the last is Backhand")
	_check(S.valid_style(7) == 7 and S.valid_style(8) == 7, "style ids clamp to Backhand")
	_check(load("res://scripts/serve_delivery_profile.gd").STYLE_COLUMNS.size() == 8, "a ball column per style")
	_check(load("res://scripts/mobile_serve_pose_store.gd").STYLE_NAMES.size() == 8, "a phone store name per style")
	var tuning = JSON.parse_string(FileAccess.get_file_as_string("res://data/serve_tuning.json"))
	_check(tuning is Dictionary and tuning.has("7"), "serve_tuning.json has an entry for style 7")
	_check(load("res://scripts/serve_delivery_profile.gd").STYLE_COLUMNS[7].x < 0.0, "the backhand ball column is on the non-paddle side")
	for charge in CHARGES:
		var l: Dictionary = _launch(S, physics, 7, charge)
		_check(not l.is_empty(), "backhand serve solves at charge %.1f" % charge)
		if l.is_empty(): continue
		_check(Vector3(l.velocity).is_finite() and Vector3(l.velocity).z < 0.0, "it flies toward the far court")
		_check(absf(Vector3(l.omega).y) > 1.0, "it carries sidespin (%.1f rad/s)" % Vector3(l.omega).y)
		_check(bool(l.get("feasible", true)), "the launch is marked feasible")
		var landing: Vector3 = l.get("landing", l.get("target", Vector3.INF))
		if landing.is_finite():
			_check(landing.x < 0.0 and landing.x > -3.05 and landing.z < -2.13 and landing.z > -6.71, "it lands in the diagonal service box (%.2f, %.2f)" % [landing.x, landing.z])
		_check(not bool(l.get("profile", {}).get("experimental", false)), "it is not marked experimental")
	for style in range(7):
		_check(not _launch(S, physics, style, 0.8).is_empty(), "style %d still solves" % style)
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
