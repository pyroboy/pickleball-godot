extends SceneTree
## Headless tests for the phone Pose Studio "Shot" tab (scripts/studio/phone_shot_panel.gd) and the
## trigger sentence (shot_style.gd describe). A stand-in studio records what the panel sets.
## Run: godot --headless --path . -s tools/phone_shot_panel_tests.gd

var _fails := 0
var _checks := 0

class FakeEngine:
	var _current

class FakeStudio:
	var key := "s43"
	var engine := FakeEngine.new()
	var sets: Array = []
	var edits := 0
	func set_field(field: String, _axis, value, _force := false, _refresh := true) -> Dictionary:
		engine._current.set(field, value)
		sets.append([field, value])
		return {"ok": true}
	func begin_edit(_label: String = "edit") -> void: edits += 1
	func end_edit() -> void: pass

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _initialize() -> void:
	var Panel = load("res://scripts/studio/phone_shot_panel.gd")
	_check(load("res://scripts/studio/phone_studio_ui.gd") != null, "the phone studio screen script loads")
	var S = load("res://scripts/shot_style.gd")
	var lib = PostureLibrary.instance()
	var studio := FakeStudio.new()
	studio.engine._current = lib.get_def(43).duplicate(true)
	var holder := Control.new(); holder.size = Vector2(720, 1560); root.add_child(holder)
	var panel = Panel.new(); panel.size = Vector2(696, 0); holder.add_child(panel)
	panel.build(studio)
	panel.refresh()
	await process_frame
	await process_frame
	_check(Panel.is_style_key("s43") and not Panel.is_style_key("s13") and not Panel.is_style_key("s70") and not Panel.is_style_key("b04"), "only style poses (30-69) get the Shot tab")
	_check(panel._body.visible and not panel._empty.visible, "the panel shows for a style pose")
	# Every style field has a control, and each shows the pose's value.
	var Fields = load("res://scripts/ui/mobile_pose_fields.gd")
	var missing: Array = []
	for d in Fields.style_fields():
		if not panel._sliders.has(d.field) and not panel._options.has(d.field): missing.append(d.field)
	_check(missing.is_empty(), "every style field has a control (missing: %s)" % str(missing))
	var def = studio.engine._current
	_check(is_equal_approx(panel._sliders["style_effect_strength"][0].value, def.style_effect_strength), "the strength slider shows the pose's value")
	_check(is_equal_approx(panel._sliders["style_height_min"][0].value, 0.45), "contact height from shows 0.45")
	_check(studio.sets.is_empty(), "showing a pose writes nothing")
	# Touch sizes: 80 units = 44 pt on the 720-wide canvas.
	var small: Array = []
	for field in panel._sliders:
		var s: HSlider = panel._sliders[field][0]
		if s.size.y < 79.0: small.append(field)
		for b in s.get_parent().get_children():
			if b is Button and (b.size.y < 79.0 or b.size.x < 79.0): small.append(field + " step")
	_check(small.is_empty(), "sliders and their - / + buttons are full touch size (%s)" % str(small))
	var narrow := 0
	for field in panel._options:
		for b in panel._options[field]:
			if b.size.y < 66.0: narrow += 1
	_check(narrow == 0, "option buttons are at least 68 units tall (%d are not)" % narrow)
	_check(panel.size.x <= 720.0 and panel.get_combined_minimum_size().x <= 720.0, "the panel fits the phone's width (%d)" % int(panel.get_combined_minimum_size().x))
	# Moving controls writes through the studio.
	panel._sliders["style_effect_strength"][0].value = 1.5
	_check(is_equal_approx(def.style_effect_strength, 1.5) and studio.sets[-1][0] == "style_effect_strength", "the strength slider sets the field")
	_check(panel._sliders["style_effect_strength"][1].text == "1.50", "and shows the new number")
	panel._options["style_spin"][2].pressed.emit()
	_check(def.style_spin == 2, "a spin button sets topspin")
	panel._sliders["style_height_min"][0].value = 3.0
	panel._sliders["style_height_max"][0].value = 1.0
	_check(def.style_height_min <= def.style_height_max and is_equal_approx(def.style_height_max, 1.0), "from / to stay in order (%.2f to %.2f)" % [def.style_height_min, def.style_height_max])
	var plus: Button = panel._sliders["style_priority"][0].get_parent().get_child(2)
	var before: int = def.style_priority
	plus.pressed.emit()
	_check(def.style_priority == before + 1, "the + button steps priority by 1")
	# The sentence.
	var slice = lib.get_def(43)
	var text: String = S.describe(slice)
	_check(text.contains("Soft shot") and text.contains("after the bounce") and text.contains("at the kitchen") and text.contains("0.45 m or higher") and text.contains("slicer") and text.contains("slice"), "slice dink reads: " + text)
	var off = slice.duplicate(true); off.style_trigger = 1
	_check(S.describe(off).begins_with("Trigger off"), "a switched-off style says so")
	_check(S.describe(lib.get_def(51)).contains("softer") and S.describe(lib.get_def(69)).contains("outside the net post"), "block and around the post read right")
	# Situation tester (reads the library's poses, saves nothing).
	studio.sets.clear()
	panel._test = {"kind": 1, "air": 0, "zone": 1, "side": 1, "h": 0.5, "pace": 5.0, "charge": 0.3, "trait": 2}
	panel._run_test()
	_check(panel._test_result.text.begins_with("Plays: SLICE DINK"), "tester, slicer dinking at 0.5 m: " + panel._test_result.text)
	_check(panel._test_result.text.contains("This pose: plays."), "it says the open pose plays")
	panel._test.trait = 3
	panel._run_test()
	_check(panel._test_result.text.begins_with("Plays: PUSH DINK") and panel._test_result.text.contains("loses on priority"), "tester, plain hitter: " + panel._test_result.text)
	panel._test_ctl["h"].value = 0.2
	_check(panel._test_result.text.begins_with("Plays: LIFT DINK") and panel._test_result.text.contains("does not fit"), "tester, ankle-high: " + panel._test_result.text)
	_check(studio.sets.is_empty(), "the tester writes nothing to the pose")
	# A contact pose: the panel hides itself.
	studio.key = "s13"; studio.engine._current = lib.get_def(13)
	panel.refresh()
	_check(not panel._body.visible and panel._empty.visible and not panel.available(), "a contact pose shows the hint instead")
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
