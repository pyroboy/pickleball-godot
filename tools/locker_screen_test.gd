extends SceneTree
## Headless check of the Locker screen (scripts/ui/locker_screen.gd; docs/GAME_INTERFACE_UPDATE.md
## Screens row 11) for a Level 1 and a Level 12 profile at 720x1280, a 375x667 pt phone and a
## 390x844 pt phone: every action inside the viewport and safe area, touch targets >= 44 pt,
## body text >= 14 pt, the pixel font on headings and buttons only, three slots in two columns,
## locked items disabled with "Level n", the picked / equipped item marked with a word and a
## frame, select + EQUIP changes the saved state, EQUIP disabled with a reason when nothing new
## is picked, new looks marked seen when shown, Back and `_on_close` close; a first-launch
## starter look (Locker.set_starter) shows open and ON at Level 1.
## Writes only under user://swarm_test/s4-locker/ (PlayerProfile.root), removed after; Settings
## is pinned, so user://settings.cfg is never written (checked).
## Run: godot --headless --path . --fixed-fps 60 -s tools/locker_screen_test.gd -- --mobile-runtime --pin-settings

const PlayerProfile := preload("res://scripts/player_profile.gd")
const ProgressBook := preload("res://scripts/progress/progress_book.gd")
const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const Layout := preload("res://scripts/ui/mobile_layout.gd")
const Locker := preload("res://scripts/progress/locker.gd")
const LockerScreen := preload("res://scripts/ui/locker_screen.gd")
const RuntimePolicy := preload("res://scripts/runtime_policy.gd")
const TEST_ROOT := "user://swarm_test/s4-locker/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667), Vector2i(390, 844)]
const PHONE_PT_WIDTH := 375.0

var _fails := 0
var _checks := 0
var _frames := 0


class Driver extends Node:
	var test
	func _process(_d: float) -> void: test._frames += 1


func _initialize() -> void:
	var d := Driver.new()
	d.test = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _wait(n: int) -> void:
	var target := _frames + n
	while _frames < target:
		await process_frame


func _rm_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for f in dir.get_files(): dir.remove(f)
	for sub in dir.get_directories(): _rm_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)


func _profile(level: int) -> void:
	_rm_tree(TEST_ROOT)
	DirAccess.make_dir_recursive_absolute(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	if level > 1:
		var p := ProgressBook.empty()
		p.level.level = level
		_check(PlayerProfile.save_progress(p), "Level %d progress saved under the test root" % level)
	var s: Node = root.get_node("Settings")
	s.set_value("video.player_profile", "")
	s.set_value("video.paddle", "")


func _visible(node: Node, cls: String, out: Array) -> Array:
	for c in node.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible: continue
		if c.is_class(cls): out.append(c)
		_visible(c, cls, out)
	return out


func _pt(units: float, view: Rect2) -> float:
	return units * PHONE_PT_WIDTH / view.size.x


func _tap(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	var screen := root.get_final_transform() * at
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = screen
		e.global_position = screen
		root.push_input(e)
		await _wait(1)


## Scrolls the screen's scroller so `c` is in view, then waits a frame or two.
func _show(screen, c: Control) -> void:
	(screen._scroll as ScrollContainer).ensure_control_visible(c)
	await _wait(3)


func _tile(screen, slot: String, id: String) -> Button:
	return screen.find_child("%s_%s" % [slot, id], true, false) as Button


func _status(b: Button) -> String:
	return (b.find_child("Status", true, false) as Label).text


func _case(level: int, size: Vector2i) -> void:
	var tag := "Locker L%d %dx%d" % [level, size.x, size.y]
	_profile(level)
	var seen_before := int(Locker.state().seen_level)
	var new_before := Locker.new_looks(level)
	var screen = LockerScreen.new()
	root.add_child(screen)
	await _wait(5)
	var view := root.get_visible_rect()
	var safe := Layout.safe_rect(root)
	_check(screen.level == level, "%s reads Level %d from the save (got %d)" % [tag, level, screen.level])
	_check(int(Locker.state().seen_level) == maxi(seen_before, level) and Locker.new_looks(level).is_empty(),
		"%s shown: new looks marked seen (seen_level %d)" % [tag, int(Locker.state().seen_level)])
	if level == 12:
		_check(new_before.size() == 12, "%s had 12 new looks before showing (%d)" % [tag, new_before.size()])
		_check(_status(_tile(screen, "character", "bruiser")) == LockerScreen.WORDS.new, "%s Bruiser marked NEW (word, not colour)" % tag)
	var title: Label = screen._title
	_check(title.text == "LOCKER", "%s title LOCKER" % tag)
	var col_rect: Rect2 = screen._column.get_global_rect()
	_check(view.grow(0.5).encloses(col_rect) and safe.grow(0.5).encloses(col_rect), "%s column inside viewport and safe area" % tag)
	# Dock: EQUIP (lime) at the bottom, Back beside it.
	var equip: Button = screen._equip
	var back: Button = screen._back
	var scroll: ScrollContainer = screen._scroll
	var reason: Label = screen._reason
	for b: Button in [equip, back]:
		var r := b.get_global_rect()
		_check(view.grow(0.5).encloses(r) and safe.grow(0.5).encloses(r), "%s '%s' inside viewport and safe area %s" % [tag, b.name, r])
		_check(_pt(r.size.y, view) >= 44.0 and _pt(r.size.x, view) >= 44.0, "%s '%s' touch target %.1f x %.1f pt" % [tag, b.name, _pt(r.size.x, view), _pt(r.size.y, view)])
		var w := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		var box := b.get_theme_stylebox("normal")
		_check(w <= r.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) + 0.5, "%s '%s' caption fits" % [tag, b.text])
	_check(equip.get_global_rect().end.y >= safe.end.y - safe.size.y * 0.12, "%s EQUIP docked low" % tag)
	_check(absf(equip.get_global_rect().position.y - back.get_global_rect().position.y) < 1.0 and back.get_global_rect().end.x <= equip.get_global_rect().position.x,
		"%s Back beside EQUIP" % tag)
	_check(equip.get_theme_stylebox("normal").bg_color == UiTheme.ACCENT, "%s EQUIP is lime" % tag)
	_check(scroll.get_global_rect().end.y <= reason.get_global_rect().position.y + 0.5 and reason.get_global_rect().end.y <= equip.get_global_rect().position.y + 0.5,
		"%s scroller, reason line, dock in that order" % tag)
	_check(equip.disabled and reason.text == LockerScreen.WORDS.reason_none and reason.visible, "%s nothing picked: EQUIP disabled, reason '%s'" % [tag, reason.text])
	# Sections and grids.
	var sections: Array = []
	for sec in screen._body.get_children(): sections.append(str(sec.name))
	_check(sections == ["Preview", "Character", "Paddle", "Colour", "Openings"], "%s sections %s" % [tag, sections])
	var looks_only: Label = screen.find_child("LooksOnly", true, false)
	_check(looks_only != null and looks_only.text == LockerScreen.WORDS.looks_only, "%s looks-only line" % tag)
	_check(screen.find_child("Portrait", true, false) != null, "%s preview shows a portrait (or the blank face)" % tag)
	for slot in Locker.SLOTS:
		var grid: GridContainer = screen.find_child("%sGrid" % slot.capitalize(), true, false)
		_check(grid != null and grid.columns == 2 and grid.get_child_count() == 6, "%s %s: two-column grid of six" % [tag, slot])
		var open_n := 0
		for b: Button in grid.get_children():
			var it: Array = b.get_meta("item")
			var at := Locker.opens_at(it[0], it[1])
			if level >= at: open_n += 1
			_check(b.disabled == (level < at), "%s %s disabled only when locked" % [tag, b.name])
			if level < at:
				_check(_status(b) == LockerScreen.WORDS.locked % at, "%s %s says '%s'" % [tag, b.name, _status(b)])
		_check(open_n == (2 if level == 1 else 6), "%s %s: %d open" % [tag, slot, open_n])
	var colour_on := _tile(screen, "colour", "sky")
	_check(_status(colour_on) == LockerScreen.WORDS.on and colour_on.get_theme_stylebox("normal").border_width_left >= 3,
		"%s the start colour Sky is ON with a frame" % tag)
	var opens: Array = _visible(screen, "Label", []).filter(func(l: Label) -> bool: return l.has_meta("opening"))
	if level == 1:
		_check(opens.size() == 3 and (opens[0] as Label).text == LockerScreen.WORDS.opening_line % [2, "Walnut", "paddle"],
			"%s next three openings %s" % [tag, opens.map(func(l): return l.text)])
	else:
		_check(opens.is_empty() and screen.find_child("AllOpen", true, false) != null, "%s Level 12: everything open" % tag)
	# Every tile: inside the column, a touch target, its text inside it, after scrolling to it.
	var tiles: Array = []
	for slot in Locker.SLOTS: tiles.append_array(screen.find_child("%sGrid" % slot.capitalize(), true, false).get_children())
	var bad: Array = []
	for b: Button in tiles:
		await _show(screen, b)
		var r := b.get_global_rect()
		if not (scroll.get_global_rect().grow(1.0).encloses(r) and col_rect.grow(0.5).encloses(r)): bad.append("%s outside %s" % [b.name, r])
		if _pt(r.size.y, view) < 44.0 or _pt(r.size.x, view) < 44.0: bad.append("%s %.0fx%.0f pt" % [b.name, _pt(r.size.x, view), _pt(r.size.y, view)])
		for l: Label in _visible(b, "Label", []):
			if not r.grow(0.5).encloses(l.get_global_rect()) or l.get_minimum_size().x > l.size.x + 0.5: bad.append("%s text '%s' spills" % [b.name, l.text])
	_check(bad.is_empty(), "%s every item inside the column, >= 44 pt, text inside %s" % [tag, bad.slice(0, 6)])
	# Text sizes and fonts.
	var pixel := UiTheme.pixel_font()
	var smallest := 999.0
	var bad_font: Array = []
	for l: Label in _visible(screen, "Label", []):
		var pt := _pt(float(l.get_theme_font_size("font_size")), view)
		if l.get_theme_font("font") == pixel:
			if not l.has_meta("pixel_px"): bad_font.append(l.text)
		else: smallest = minf(smallest, pt)
	_check(bad_font.is_empty(), "%s pixel font on headings only %s" % [tag, bad_font])
	_check(smallest >= 14.0, "%s body text >= 14 pt (smallest %.1f pt)" % [tag, smallest])
	# The last section is reachable with the dock in place.
	var dock_rect := equip.get_global_rect()
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await _wait(3)
	var last: Control = screen._body.get_child(screen._body.get_child_count() - 1)
	_check(scroll.get_global_rect().grow(1.0).encloses(last.get_global_rect()), "%s scroller reaches the openings" % tag)
	_check(equip.get_global_rect().is_equal_approx(dock_rect), "%s dock stays put while scrolled" % tag)
	# Pick + EQUIP: the second Level-1 character (or a Level-12 one), a paddle and a colour.
	var look_id := "ace" if level == 1 else "bruiser"
	var paddle_id := "raw_carbon" if level == 1 else "ember_edge"
	var colour_id := "violet" if level == 1 else "indigo"
	var changes := [0]
	screen.equipped.connect(func() -> void: changes[0] += 1)
	for p in [["character", look_id], ["paddle", paddle_id], ["colour", colour_id]]:
		var b := _tile(screen, p[0], p[1])
		await _show(screen, b)
		await _tap(b)
		await _wait(2)
		b = _tile(screen, p[0], p[1])
		_check(_status(b) == LockerScreen.WORDS.picked and b.get_theme_stylebox("normal").border_width_left >= 3,
			"%s tap %s: PICKED with a frame" % [tag, p[1]])
	_check(not equip.disabled and reason.text == LockerScreen.WORDS.reason_ready % ", ".join([Locker.item_name("character", look_id),
		Locker.item_name("paddle", paddle_id), Locker.item_name("colour", colour_id)]), "%s picks: EQUIP on, reason '%s'" % [tag, reason.text])
	_check((screen.find_child("LookName", true, false) as Label).text == Locker.item_name("character", look_id), "%s preview shows the picked look" % tag)
	_check(Locker.state().character == "", "%s nothing saved before EQUIP" % tag)
	if level == 1:
		# A locked tile does nothing when tapped.
		var locked := _tile(screen, "character", "bruiser")
		await _show(screen, locked)
		await _tap(locked)
		await _wait(2)
		_check(not screen._picked.values().has("bruiser"), "%s a locked tile cannot be picked" % tag)
	await _tap(equip)
	await _wait(3)
	var st := Locker.state()
	_check(st.character == look_id and st.paddle == paddle_id and st.colour == colour_id, "%s EQUIP saved %s" % [tag, st])
	_check(changes[0] == 1, "%s equipped signal once" % tag)
	var s: Node = root.get_node("Settings")
	_check(str(s.get_value("video.player_profile", "")) == look_id and str(s.get_value("video.paddle", "")) == paddle_id, "%s mirrored to Settings" % tag)
	_check(Locker.colour() == Locker.colour_of(colour_id), "%s colour() is the new colour" % tag)
	_check(equip.disabled and reason.text == LockerScreen.WORDS.reason_done, "%s after EQUIP: disabled, '%s'" % [tag, reason.text])
	_check(_status(_tile(screen, "character", look_id)) == LockerScreen.WORDS.on, "%s %s now ON" % [tag, look_id])
	var frame: StyleBoxFlat = screen.find_child("PreviewCard", true, false).get_theme_stylebox("panel")
	_check(frame.border_color == Locker.colour_of(colour_id), "%s preview frame in your colour" % tag)
	# Tapping what is on again picks nothing.
	var on_tile := _tile(screen, "colour", colour_id)
	await _show(screen, on_tile)
	await _tap(on_tile)
	await _wait(2)
	_check(equip.disabled, "%s tapping the item that is on leaves EQUIP disabled" % tag)
	# Close: Back tap at most sizes, _on_close at 375.
	var closed := [0]
	screen.closed.connect(func() -> void: closed[0] += 1)
	if size.x != 375: await _tap(back)
	else: screen._on_close()
	if is_instance_valid(screen): screen._on_close()
	await _wait(2)
	_check(closed[0] == 1 and not is_instance_valid(screen), "%s %s closes once and frees" % [tag, "Back tap" if size.x != 375 else "_on_close"])


## Stage 5 Name and look: a starter look picked on first launch shows open and ON at Level 1;
## the other looks of its Level stay locked.
func _starter_case() -> void:
	root.size = SIZES[1]
	await _wait(3)
	_profile(1)
	_check(Locker.set_starter("bruiser"), "starter Bruiser saved")
	var screen = LockerScreen.new()
	root.add_child(screen)
	await _wait(5)
	var b := _tile(screen, "character", "bruiser")
	_check(b != null and not b.disabled and _status(b) == screen.WORDS.on, "starter: Bruiser open and ON at Level 1 (%s)" % [_status(b) if b != null else "none"])
	var v := _tile(screen, "character", "veteran")
	_check(v != null and v.disabled, "starter: Veteran still locked at Level 1")
	var lines: Array = screen.find_children("*", "Label", true, false).filter(func(l): return l.has_meta("opening")).map(func(l): return l.text)
	_check(lines.all(func(t): return not str(t).contains(Locker.item_name("character", "bruiser"))), "starter: not in the next openings %s" % [lines])
	screen.queue_free()
	await _wait(2)


func _run() -> void:
	await _wait(2)
	var cfg := ProjectSettings.globalize_path("user://settings.cfg")
	var cfg_time := FileAccess.get_modified_time(cfg) if FileAccess.file_exists(cfg) else -1
	_check(RuntimePolicy.pin_settings, "run with --pin-settings")
	var settings: Node = root.get_node("Settings")
	var keep_look: Variant = settings.get_value("video.player_profile", "")
	var keep_paddle: Variant = settings.get_value("video.paddle", "")
	var real_root := PlayerProfile.root
	_check(not FileAccess.get_file_as_string("res://scripts/ui/locker_screen.gd").contains("func _process")
		and not FileAccess.get_file_as_string("res://scripts/ui/locker_screen.gd").contains("print("), "no _process, no print in the screen")
	for level in [1, 12]:
		for size in SIZES:
			root.size = size
			await _wait(3)
			await _case(level, size)
	await _starter_case()
	settings.set_value("video.player_profile", keep_look)
	settings.set_value("video.paddle", keep_paddle)
	_rm_tree(TEST_ROOT)
	PlayerProfile.root = real_root
	PlayerProfile.drop_cache()
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test root removed")
	var cfg_after := FileAccess.get_modified_time(cfg) if FileAccess.file_exists(cfg) else -1
	_check(cfg_after == cfg_time, "user://settings.cfg untouched (%d)" % cfg_after)
	print("LOCKER SCREEN  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
