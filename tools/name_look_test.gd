extends SceneTree
## Headless check of the Stage 5 first-launch steps (scripts/ui/first_launch.gd) and the Name and
## look step (scripts/ui/name_look.gd):
## - step order: a fresh profile (question -> lesson offer; "I already play pickleball" sets
##   knows_rules and closes for the lesson), the same profile after the lesson (only Name and
##   look, then the play-record question), an old tester profile (question answered, lesson done:
##   Name and look first; Back saves nothing and goes on; Back on the record question = No thanks;
##   the name is asked again next launch), "Start the lesson" (no knows_rules) and "I know the
##   controls" (goes straight on to Name and look);
## - Name and look: six look tiles in two columns in Locker.OPENS_AT.character order, the first
##   picked; the field holds at most PlayerName.MAX_LENGTH; CONTINUE disabled until the sanitised
##   name is not empty; Continue saves the sanitised name and the starter look (equipped, open at
##   Level 1); "Keep a record" turns Analytics on;
## - at 720x1280 and 375x667 pt: the panel inside the safe area, every button >= 44 pt, every
##   label and the field >= 14 pt, CONTINUE lime (UiTheme.make_primary); with a faked keyboard
##   height (keyboard_override_px) the panel's bottom sits above the keyboard and its top stays in
##   the safe area (the tiles fold away when they cannot fit), and come back when it goes down.
## Profile under user://swarm_test/s5-first-match/name_look/ (removed after); Settings pinned.
## Run: godot --headless --path . --fixed-fps 60 -s tools/name_look_test.gd -- --mobile-runtime --pin-settings

const PlayerProfile = preload("res://scripts/player_profile.gd")
const PlayerName = preload("res://scripts/progress/player_name.gd")
const Analytics = preload("res://scripts/save/analytics.gd")
const Locker = preload("res://scripts/progress/locker.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const FirstLaunch = preload("res://scripts/ui/first_launch.gd")
const NameLook = preload("res://scripts/ui/name_look.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const TEST_ROOT := "user://swarm_test/s5-first-match/name_look/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667)]

var _fails := 0
var _checks := 0
var _closed := 0
var _lessons := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _wait(n: int) -> void:
	for i in n: await process_frame


func _rm_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for f in dir.get_files(): dir.remove(f)
	for sub in dir.get_directories(): _rm_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)


func _fresh_profile() -> void:
	_rm_tree(TEST_ROOT.trim_suffix("/"))
	DirAccess.make_dir_recursive_absolute(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()


func _open() -> Node:
	var fl = FirstLaunch.new()
	fl.set_meta("on_close", func() -> void: _closed += 1)
	fl.set_meta("on_lesson", func() -> void: _lessons += 1)
	root.add_child(fl)
	await _wait(3)
	return fl


func _press(fl, caption: String) -> bool:
	for b in fl._buttons:
		if b.text == caption and b.is_visible_in_tree():
			b.pressed.emit()
			return true
	_check(false, "button '%s' found" % caption)
	return false


func _captions(fl) -> Array:
	return fl._buttons.map(func(b): return b.text)


func _pt(node: Node) -> float:
	return float(root.size.x) / node.get_viewport().get_visible_rect().size.x


func _is_primary(b: Button) -> bool:
	var st: StyleBox = b.get_theme_stylebox("normal")
	return st is StyleBoxFlat and (st as StyleBoxFlat).bg_color.is_equal_approx(UiTheme.ACCENT)


func _all(node: Node, cls: String, out: Array) -> Array:
	for c in node.get_children():
		if c.is_class(cls) and (c as CanvasItem).is_visible_in_tree(): out.append(c)
		_all(c, cls, out)
	return out


func _layout(tag: String, nl) -> void:
	var view: Rect2 = nl.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(nl.get_viewport())
	var ratio := _pt(nl)
	var panel: Rect2 = nl.panel_rect()
	_check(safe.grow(1).encloses(panel) and view.encloses(panel), "%s panel inside the safe area (%s in %s)" % [tag, panel, safe])
	for b in _all(nl, "Button", []):
		var r: Rect2 = b.get_global_rect()
		_check(r.size.y * ratio >= 44.0 and r.size.x * ratio >= 44.0, "%s '%s' target %.1f x %.1f pt" % [tag, b.name, r.size.x * ratio, r.size.y * ratio])
		_check(panel.grow(1).encloses(r), "%s '%s' inside the panel" % [tag, b.name])
	for l in _all(nl, "Label", []):
		var px: int = l.get_theme_font_size("font_size")
		_check(px * ratio >= 14.0 - 0.01, "%s label '%s' %.1f pt" % [tag, str(l.text).left(20), px * ratio])
		_check(panel.grow(1).encloses(l.get_global_rect()), "%s label '%s' inside the panel" % [tag, str(l.text).left(20)])
	var field: LineEdit = nl._field
	_check(field.get_theme_font_size("font_size") * ratio >= 14.0 and field.size.y * ratio >= 44.0, "%s name field %.1f pt text, %.1f pt tall" % [tag, field.get_theme_font_size("font_size") * ratio, field.size.y * ratio])
	var cont: Button = nl._continue
	var font: Font = cont.get_theme_font("font")
	var room: float = cont.size.x - cont.get_theme_stylebox("normal").get_margin(SIDE_LEFT) - cont.get_theme_stylebox("normal").get_margin(SIDE_RIGHT)
	_check(font.get_string_size(cont.text, HORIZONTAL_ALIGNMENT_LEFT, -1, cont.get_theme_font_size("font_size")).x <= room + 0.5, "%s CONTINUE caption fits" % tag)
	_check(_is_primary(cont), "%s CONTINUE is the lime action" % tag)
	# CONTINUE docked: the last control of the panel.
	var box: VBoxContainer = nl._box
	_check(box.get_child(box.get_child_count() - 1) == cont, "%s CONTINUE docked at the bottom" % tag)


func _keyboard(tag: String, nl) -> void:
	var view: Rect2 = nl.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(nl.get_viewport())
	var win_h: float = float(nl.get_window().size.y)
	nl.keyboard_override_px = int(win_h * 0.42)
	nl.refresh_keyboard()
	await _wait(3)
	var kb: float = nl.keyboard_units()
	var panel: Rect2 = nl.panel_rect()
	_check(kb > 0.0 and absf(kb - view.size.y * 0.42) < view.size.y * 0.01, "%s keyboard %.0f units" % [tag, kb])
	_check(panel.end.y <= view.size.y - kb + 0.5, "%s keyboard up: panel bottom %.0f above the keyboard top %.0f" % [tag, panel.end.y, view.size.y - kb])
	_check(panel.position.y >= safe.position.y - 0.5, "%s keyboard up: panel top inside the safe area" % tag)
	_check(nl._field.is_visible_in_tree() and nl._continue.is_visible_in_tree(), "%s keyboard up: field and CONTINUE still shown (folded %s)" % [tag, nl.folded()])
	print("  %s keyboard %.0f, panel %s, folded %s" % [tag, kb, panel, nl.folded()])
	nl.keyboard_override_px = 0
	nl.refresh_keyboard()
	await _wait(3)
	_check(not nl.folded() and nl._grid.is_visible_in_tree(), "%s keyboard down: the tiles come back" % tag)
	_check(absf(nl.panel_rect().get_center().y - safe.get_center().y) < 2.0, "%s keyboard down: panel centred again" % tag)
	nl.keyboard_override_px = -1


func _run() -> void:
	await _wait(2)
	_check(RuntimePolicy.pin_settings, "run with --pin-settings (Settings never saves)")
	var settings: Node = root.get_node("Settings")
	var keep_look: Variant = settings.get_value("video.player_profile", "")
	var real_root := PlayerProfile.root

	# --- Fresh profile: question -> lesson offer -> "I already play pickleball" ------------------
	_fresh_profile()
	_check(FirstLaunch.should_show(), "fresh profile: first launch due")
	var fl = await _open()
	_check(fl._step == "question", "fresh: the question first")
	_press(fl, "A friend")
	await _wait(2)
	_check(fl._step == "lesson" and _captions(fl) == ["Start the lesson", "I already play pickleball", "I know the controls"], "then the lesson offer, three choices %s" % [_captions(fl)])
	_check(_is_primary(fl._buttons[0]) and not _is_primary(fl._buttons[1]) and not _is_primary(fl._buttons[2]), "Start the lesson is the lime choice")
	_closed = 0; _lessons = 0
	_press(fl, "I already play pickleball")
	await _wait(2)
	_check(not is_instance_valid(fl) and _closed == 1 and _lessons == 1, "I already play pickleball closes and starts the lesson")
	_check(PlayerProfile.get_value("knows_rules", false) == true and PlayerProfile.get_value("lesson_offer_seen", false) == true, "knows_rules and lesson_offer_seen saved")
	_check(FirstLaunch.should_show(), "after the lesson: still due (name and record)")

	# --- The same profile after the lesson: Name and look, then the record question ------------
	fl = await _open()
	_check(fl._step == "name" and is_instance_valid(fl._name_look) and not fl._panel.visible, "after the lesson: straight to Name and look")
	var nl = fl._name_look
	_check(nl.get_script() == NameLook, "the step is name_look.gd")
	var ids: Array = nl._tiles.keys()
	_check(ids == (Locker.OPENS_AT.character as Dictionary).keys() and ids.size() == 7, "seven looks in Locker order %s" % [ids])
	_check(nl._grid.columns == 2, "two columns")
	_check(nl.picked == ids[0] and nl._tiles[ids[0]].find_child("Status", true, false).visible, "the first look picked (%s)" % nl.picked)
	for id in ids:
		var name_label: Label = nl._tiles[id].find_child("Name", true, false)
		_check(name_label.text == Locker.item_name("character", id), "tile %s named '%s'" % [id, name_label.text])
		_check(nl._tiles[id].find_child("Portrait", true, false) != null, "tile %s has a portrait" % id)
	_check(nl._field.max_length == PlayerName.MAX_LENGTH and nl._field.virtual_keyboard_enabled, "field: max %d, phone keyboard" % nl._field.max_length)
	_check(nl._continue.disabled, "CONTINUE disabled with no name")
	nl.set_name_text("   ")
	_check(nl._continue.disabled, "CONTINUE disabled for spaces only")
	nl.set_name_text("!!**")
	_check(nl._continue.disabled, "CONTINUE disabled when nothing survives sanitising")
	nl._continue.pressed.emit()
	_check(not PlayerName.has_name() and fl._step == "name", "a disabled CONTINUE saves nothing")
	for size in SIZES:
		root.size = size
		await _wait(4)
		_layout("name and look %dx%d" % [size.x, size.y], nl)
		await _keyboard("name and look %dx%d" % [size.x, size.y], nl)
	root.size = SIZES[0]
	await _wait(3)
	nl.set_name_text("Abcdefghijklmnopqrst")
	_check(nl.name_text() == "Abcdefghijkl", "the field stops at %d characters ('%s')" % [PlayerName.MAX_LENGTH, nl.name_text()])
	_check(PlayerName.sanitize(" Ann!!\t  Lee ") == "Ann Lee", "sanitize drops symbols and control characters, collapses spaces")
	nl.set_name_text(" Ann!!  Lee")
	_check(not nl._continue.disabled, "CONTINUE enabled once a name survives")
	nl.pick("veteran")
	_check(nl.picked == "veteran" and nl._tiles["veteran"].find_child("Status", true, false).visible and not nl._tiles[ids[0]].find_child("Status", true, false).visible, "a tap picks one look at a time")
	nl._continue.pressed.emit()
	await _wait(2)
	_check(PlayerName.saved() == "Ann Lee", "the sanitised name saved ('%s')" % PlayerName.saved())
	_check(Locker.starter() == "veteran" and Locker.equipped_id("character") == "veteran" and Locker.is_open("character", "veteran", 1), "starter Veteran saved, equipped, open at Level 1")
	_check(str(settings.get_value("video.player_profile", "")) == "veteran", "the look mirrored to Settings")
	_check(fl._step == "record" and fl._panel.visible and not is_instance_valid(fl._name_look), "then the play-record question")
	_check(fl._heading.text == "Keep a play record?" and _captions(fl) == ["Keep a record", "No thanks"], "record wording and buttons %s" % [_captions(fl)])
	_check(not Analytics.asked() and not Analytics.enabled(), "default off until answered")
	_closed = 0; _lessons = 0
	_press(fl, "Keep a record")
	await _wait(2)
	_check(Analytics.asked() and Analytics.enabled(), "Keep a record turns the record on")
	_check(not is_instance_valid(fl) and _closed == 1 and _lessons == 0, "closes, no lesson")
	_check(not FirstLaunch.should_show(), "nothing due any more")

	# --- An old tester profile: question answered, lesson done, no name, never asked ------------
	_fresh_profile()
	PlayerProfile.record_heard_from("club")
	PlayerProfile.set_value("lesson_done", true)
	_check(FirstLaunch.should_show(), "old tester: due (name and record)")
	fl = await _open()
	_check(fl._step == "name", "old tester: Name and look first")
	fl._on_close()   # Back
	await _wait(2)
	_check(not PlayerName.has_name() and fl._step == "record", "Back on Name and look saves nothing, goes on to the record question")
	for size in SIZES:
		root.size = size
		await _wait(4)
		var ratio := _pt(fl)
		var safe: Rect2 = Layout.safe_rect(fl.get_viewport())
		_check(safe.grow(1).encloses(fl._panel.get_global_rect()), "record %dx%d inside the safe area" % [size.x, size.y])
		for b in fl._buttons: _check(b.size.y * ratio >= 44.0, "record %dx%d '%s' %.1f pt" % [size.x, size.y, b.text, b.size.y * ratio])
		for l in _all(fl._panel, "Label", []): _check(l.get_theme_font_size("font_size") * ratio >= 14.0 - 0.01, "record %dx%d label %.1f pt" % [size.x, size.y, l.get_theme_font_size("font_size") * ratio])
	root.size = SIZES[0]
	await _wait(2)
	_closed = 0
	fl._on_close()   # Back = No thanks
	await _wait(2)
	_check(Analytics.asked() and not Analytics.enabled(), "Back on the record question = No thanks")
	_check(not is_instance_valid(fl) and _closed == 1, "then closes")
	_check(FirstLaunch.should_show(), "the name is asked again next launch")
	fl = await _open()
	_check(fl._step == "name", "next launch: Name and look again")
	fl._name_look.set_name_text("Bo")
	fl._name_look._continue.pressed.emit()
	await _wait(2)
	_check(PlayerName.saved() == "Bo" and Locker.starter() == ids[0], "name and the first look saved (%s)" % Locker.starter())
	_check(not is_instance_valid(fl) and not FirstLaunch.should_show(), "closes, nothing due (record already answered)")

	# --- "Start the lesson" and "I know the controls" ---------------------------------------------
	_fresh_profile()
	PlayerProfile.record_heard_from("other")
	fl = await _open()
	_lessons = 0
	_press(fl, "Start the lesson")
	await _wait(2)
	_check(_lessons == 1 and PlayerProfile.get_value("knows_rules", null) == null, "Start the lesson: lesson, no knows_rules")
	_fresh_profile()
	PlayerProfile.record_heard_from("other")
	fl = await _open()
	_lessons = 0
	_press(fl, "I know the controls")
	await _wait(2)
	_check(is_instance_valid(fl) and fl._step == "name" and _lessons == 0, "I know the controls: no lesson, straight to Name and look")
	_check(PlayerProfile.get_value("lesson_offer_seen", false) == true and PlayerProfile.get_value("knows_rules", null) == null, "offer seen, no knows_rules")
	fl.queue_free()
	await _wait(2)

	settings.set_value("video.player_profile", keep_look)
	_rm_tree(TEST_ROOT.trim_suffix("/"))
	DirAccess.remove_absolute("user://swarm_test/s5-first-match")   # only if empty
	DirAccess.remove_absolute("user://swarm_test")                  # only if empty
	PlayerProfile.root = real_root
	PlayerProfile.drop_cache()
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test profile removed")
	print("NAME AND LOOK  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
