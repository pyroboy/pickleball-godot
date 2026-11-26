extends SceneTree
## Smoke test: the real phone Pose Studio opens, a shot style pose shows the Shot tab, a slider
## change marks the pose unsaved and undo takes it back. Saves nothing.
## Run: godot --headless --path . -s tools/phone_studio_shot_smoke.gd -- --mobile-runtime

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _initialize() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in 30: await process_frame
	game.open_pose_studio_phone()
	var studio = game.pose_studio_phone
	for i in 1200:
		if studio.get("engine") != null and is_instance_valid(studio.engine) and studio.get("is_ready") != false and studio.phone_ui != null: break
		await process_frame
	for i in 30: await process_frame
	var ui = studio.phone_ui
	_check(ui != null and studio.engine != null, "phone Pose Studio opened")
	if ui == null or studio.engine == null:
		print("%d checks, %d failed" % [_checks, _fails]); quit(1); return
	# Drawer groups.
	var names: Array = []
	for g in ui._groups(): names.append("%s:%d" % [g[0], g[1].size()])
	print("groups: ", names)
	_check("Contact poses:24" in names and "Styles · dinks:5" in names and "Styles · volleys:9" in names, "the pose list is grouped (contact poses 24, dinks 5, volleys 9)")
	ui._pick_pose("s13")
	for i in 20: await process_frame
	_check(not ui._tab_shot.visible, "a contact pose has no Shot tab")
	ui._pick_pose("s43")
	for i in 20: await process_frame
	_check(str(studio.key) == "s43" and ui._tab_shot.visible, "Slice Dink shows the Shot tab")
	ui._tab = "shot"; ui._refresh_tabs()
	for i in 10: await process_frame
	var panel = ui._shot_box
	_check(panel.visible and panel._body.visible and panel._summary.text.contains("Soft shot"), "the Shot panel shows the trigger sentence")
	_check(panel.size.x > 300.0 and panel.size.x <= 720.0, "the panel fits the screen width (%d)" % int(panel.size.x))
	var slider: HSlider = panel._sliders["style_effect_strength"][0]
	_check(slider.size.x >= 300.0 and slider.size.y >= 79.0, "the strength slider is %d x %d" % [int(slider.size.x), int(slider.size.y)])
	var before: float = float(studio.engine._current.style_effect_strength)
	slider.value = 1.6
	for i in 5: await process_frame
	_check(is_equal_approx(float(studio.engine._current.style_effect_strength), 1.6), "moving it sets the pose's effect strength")
	_check("s43" in studio.unsaved_keys(), "the pose is marked unsaved")
	_check(panel._summary.text.contains("strength 1.6"), "the sentence follows the change")
	_check(studio.undo(), "undo works")
	for i in 5: await process_frame
	_check(is_equal_approx(float(studio.engine._current.style_effect_strength), before), "undo restores the value (%.2f)" % float(studio.engine._current.style_effect_strength))
	ui._refresh_tabs()
	_check(is_equal_approx(slider.value, before), "and the slider follows")
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
