extends SceneTree
## Headless check of the Shot book and Shot detail screens (docs/GAME_INTERFACE_UPDATE.md Stage 4,
## Screens rows 8 and 9) in three states: fresh progress (empty states), a mid progress (some
## shots open, one hidden shot found, NEW marks), and everything unlocked; each at 720x1280, a
## 375x667 pt phone and a 390x844 pt phone. Checks every action inside the viewport and safe area,
## touch targets >= 44 pt, body text >= 14 pt, the pixel font on headings and buttons only; a row
## tap opens the detail and emits detail_opened; each detail button emits its signal; in_match
## hides them; Back closes the detail, then the book. No game scene needed.
## Writes only under user://swarm_test/s4-shot-book/ (PlayerProfile.root), removed after.
## Run: godot --headless --path . --fixed-fps 60 -s tools/shot_book_screen_test.gd -- --mobile-runtime

const PlayerProfile := preload("res://scripts/player_profile.gd")
const ShotBook := preload("res://scripts/progress/shot_book.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")
const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const Layout := preload("res://scripts/ui/mobile_layout.gd")
const BookScreen := preload("res://scripts/ui/shot_book_screen.gd")
const DetailScreen := preload("res://scripts/ui/shot_detail_screen.gd")
const TEST_ROOT := "user://swarm_test/s4-shot-book/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667), Vector2i(390, 844)]
const PHONE_PT_WIDTH := 375.0
const FILES := ["res://scripts/ui/shot_book_screen.gd", "res://scripts/ui/shot_detail_screen.gd", "res://scripts/progress/shot_book.gd"]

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


# --- Progress states --------------------------------------------------------------------------

func _match(shots: Dictionary) -> Dictionary:
	return {"summary": {"mode": "open_play", "rated": false, "left_early": false, "shots": shots}}


func _progress_for(state: String) -> Dictionary:
	if state == "fresh": return {}
	var p := {}
	if state == "mid":
		p = ShotBook.apply(p, _match({"PUNCH": {"used": 20, "perfect": 6, "landed": 12}, "ROLL": {"used": 9, "perfect": 2, "landed": 4},
			"DINK": {"used": 80, "perfect": 30, "landed": 60}, "ERNE": {"used": 1, "perfect": 1, "landed": 1}})).progress
		p = ShotBook.apply(p, {"event": {"kind": "trial_passed", "shot": "PUSH_DINK"}}).progress
		return p
	var all := {}
	for key in ShotBook.ENTRIES: all[key] = {"used": 200, "perfect": 90, "landed": 150}
	return ShotBook.apply(p, _match(all)).progress


func _save_state(state: String) -> Dictionary:
	_rm_tree(TEST_ROOT)
	DirAccess.make_dir_recursive_absolute(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	if state != "fresh":
		_check(PlayerProfile.save_progress(_progress_for(state)), "%s: progress saved under the test root" % state)
		PlayerProfile.drop_cache()
	return ShotBook.view(PlayerProfile.get_progress())


func _rm_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for f in dir.get_files(): dir.remove(f)
	for sub in dir.get_directories(): _rm_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)


# --- Helpers ----------------------------------------------------------------------------------

func _visible(node: Node, cls: String, out: Array) -> Array:
	for c in node.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible: continue
		if c.is_class(cls): out.append(c)
		_visible(c, cls, out)
	return out


func _pt(units: float, view: Rect2) -> float:
	return units * PHONE_PT_WIDTH / view.size.x


func _text_checks(tag: String, node: Node, view: Rect2) -> void:
	var pixel := UiTheme.pixel_font()
	var smallest := 999.0
	var bad_font: Array = []
	for l: Label in _visible(node, "Label", []):
		var font := l.get_theme_font("font")
		if font == pixel and not l.has_meta("pixel_px"): bad_font.append(l.text)
		if font != pixel: smallest = minf(smallest, _pt(float(l.get_theme_font_size("font_size")), view))
	_check(bad_font.is_empty(), "%s pixel font on headings only %s" % [tag, bad_font])
	_check(smallest >= 14.0, "%s body text >= 14 pt (smallest %.1f pt)" % [tag, smallest])
	var stray: Array = []
	for l: Label in _visible(node, "Label", []):
		if l.text.contains(Brand.NAME): stray.append(l.text)
	_check(stray.is_empty(), "%s the rating's name is not shown %s" % [tag, stray])


## A button fully on screen: inside the viewport and safe area, >= 44 pt, caption fits.
func _action_checks(tag: String, buttons: Array, view: Rect2, safe: Rect2) -> void:
	for b: Button in buttons:
		var r := b.get_global_rect()
		_check(view.grow(0.5).encloses(r) and safe.grow(0.5).encloses(r), "%s '%s' inside viewport and safe area %s" % [tag, b.name, r])
		_target(tag, b, view)
		if b.text != "":
			var font := b.get_theme_font("font")
			_check(font == UiTheme.pixel_font(), "%s '%s' in the pixel font" % [tag, b.name])
			var w := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
			var box := b.get_theme_stylebox("normal")
			_check(w <= r.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) + 0.5, "%s '%s' caption fits" % [tag, b.text])


func _target(tag: String, b: Control, view: Rect2) -> void:
	var r := b.get_global_rect()
	_check(_pt(r.size.y, view) >= 44.0 and _pt(r.size.x, view) >= 44.0 and r.size.y >= 85.0 * view.size.x / 720.0 - 0.5,
		"%s '%s' touch target %.1f x %.1f pt" % [tag, b.get_parent().name if b.name == "Open" else b.name, _pt(r.size.x, view), _pt(r.size.y, view)])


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


func _find(node: Node, node_name: String) -> Node:
	return node.find_child(node_name, true, false)


func _row_key_of(node: Node) -> String:
	var n := node
	while n != null and not n.has_meta("shot_row"): n = n.get_parent()
	return "" if n == null else str(n.get_meta("shot_row"))


func _row_keys(book, section: String) -> Array:
	var out: Array = []
	for c in _find(book._body, section).get_children():
		if c.has_meta("shot_row"): out.append(str(c.get_meta("shot_row")))
	return out


# --- Book -------------------------------------------------------------------------------------

func _book_case(state: String, view_data: Dictionary, size: Vector2i) -> void:
	var tag := "book %s %dx%d" % [state, size.x, size.y]
	var book = BookScreen.new()
	book.setup(view_data)
	root.add_child(book)
	await _wait(5)
	var view := root.get_visible_rect()
	var safe := Layout.safe_rect(root)
	var back: Button = book._back
	_action_checks(tag, [back], view, safe)
	_check(back.get_global_rect().end.y >= safe.end.y - safe.size.y * 0.15, "%s Back docked low" % tag)
	var scroll: ScrollContainer = book._scroll
	var sr := scroll.get_global_rect()
	_check(view.grow(0.5).encloses(sr) and safe.grow(0.5).encloses(sr) and sr.end.y <= back.get_global_rect().position.y + 0.5,
		"%s scroller inside the safe area, above the dock" % tag)
	var sections: Array = []
	for sec in book._body.get_children(): sections.append(str(sec.name))
	_check(sections == ["Basics", "YourShots", "Locked", "Hidden"], "%s sections %s" % [tag, sections])
	# Every row: a full-card button inside the column and safe area horizontally, >= 44 pt.
	var col: Rect2 = book._column.get_global_rect()
	var bad: Array = []
	var rows: Array = []
	for b: Button in _visible(book._body, "Button", []):
		rows.append(b)
		var r := b.get_global_rect()
		if r.position.x < maxf(col.position.x, safe.position.x) - 0.5 or r.end.x > minf(col.end.x, safe.end.x) + 0.5: bad.append(b.get_parent().name)
		if _pt(r.size.y, view) < 44.0 or r.size.y < 85.0 * view.size.x / 720.0 - 0.5: bad.append("%s %.0f" % [b.get_parent().name, r.size.y])
		var card: Control = b.get_parent()
		if not r.is_equal_approx(card.get_global_rect()): bad.append("%s not full card" % card.name)
	var total := 0
	for list in view_data.values(): total += (list as Array).size()
	_check(rows.size() == total and bad.is_empty(), "%s %d rows, each a full-card target >= 44 pt inside the column %s" % [tag, rows.size(), bad.slice(0, 6)])
	var overflow: Array = []
	for c: Control in _visible(book._body, "Control", []):
		var r := c.get_global_rect()
		if r.position.x < col.position.x - 0.5 or r.end.x > col.end.x + 0.5: overflow.append(str(c.name))
	_check(overflow.is_empty(), "%s nothing wider than the column %s" % [tag, overflow.slice(0, 6)])
	_text_checks(tag, book, view)
	# Row contents by section.
	_check(_row_keys(book, "Basics") == ["SERVE", "RETURN", "DINK", "DRIVE", "DROP", "VOLLEY", "LOB", "SMASH"], "%s basics listed" % tag)
	var chips_ok := true
	for key in _row_keys(book, "Basics") + _row_keys(book, "YourShots"):
		var card: Node = _find(book._body, "Row_" + key)
		var chip: Node = _find(card, "Tier")
		var r: Dictionary = book.find_row(key)
		if chip == null or (chip.get_child(0) as Label).text != str(r.tier_word): chips_ok = false
	_check(chips_ok, "%s every open row has a tier chip with its tier word" % tag)
	var locked_ok := true
	for key in _row_keys(book, "Locked") + _row_keys(book, "Hidden"):
		var card: Node = _find(book._body, "Row_" + key)
		if _find(card, "Tier") != null or (_find(card, "Progress") as Label).text != str(book.find_row(key).progress_text): locked_ok = false
	_check(locked_ok, "%s locked and hidden rows show their progress line, no chip" % tag)
	for key in _row_keys(book, "Hidden"):
		_check((_find(_find(book._body, "Row_" + key), "Name") as Label).text == "???", "%s hidden %s shows ???" % [tag, key])
	var empties := {}
	for n in ["YourShotsEmpty", "LockedEmpty", "HiddenEmpty"]: empties[n] = _find(book._body, n) != null
	match state:
		"fresh":
			_check(empties == {"YourShotsEmpty": true, "LockedEmpty": false, "HiddenEmpty": false}, "%s empty state for YOUR SHOTS only %s" % [tag, empties])
			var e: Label = _find(book._body, "YourShotsEmpty").get_child(0)
			_check(e.text != "" and e.get_theme_color("font_color") != UiTheme.RED, "%s empty state has words, no red" % tag)
		"mid":
			_check(not empties.values().has(true), "%s no empty states %s" % [tag, empties])
			_check(_row_keys(book, "YourShots") == ["PUSH_DINK", "PUNCH", "ERNE"], "%s your shots %s" % [tag, _row_keys(book, "YourShots")])
		"all":
			_check(empties == {"YourShotsEmpty": false, "LockedEmpty": true, "HiddenEmpty": true}, "%s locked and hidden empty states %s" % [tag, empties])
	var news: Array = []
	for l: Label in _visible(book._body, "Label", []):
		if l.name == "New":
			news.append(_row_key_of(l))
			_check(l.text == "NEW" and l.get_theme_color("font_color") == UiTheme.GOLD, "%s NEW is a gold word" % tag)
	var want_new: Array = {"fresh": [], "mid": ["PUSH_DINK", "PUNCH", "ERNE"], "all": []}[state]
	if state == "all":
		for list in ["open"]:
			for r in view_data[list]: want_new.append(r.key)
	_check(news == want_new, "%s NEW marks on %s" % [tag, news])
	# Tap a row: the detail opens as the book's child, detail_opened fires.
	var opened: Array = []
	book.detail_opened.connect(func(k: String) -> void: opened.append(k))
	var tap_key: String = {"fresh": "ROLL_VOLLEY", "mid": "PUNCH", "all": "SCORPION"}[state]
	var card: Control = _find(book._body, "Row_" + tap_key)
	scroll.ensure_control_visible(card)
	await _wait(3)
	await _tap(_find(card, "Open"))
	await _wait(3)
	_check(opened == [tap_key] and book.detail != null and book.detail.get_parent() == book, "%s row tap opens the %s detail %s" % [tag, tap_key, opened])
	if state == "mid":
		_check(not (_find(card, "New") as CanvasItem).visible and not bool(book.find_row(tap_key).new), "%s opening clears the row's NEW mark" % tag)
	# The book's _on_close with the detail open closes the detail only.
	var book_closed := [0]
	book.closed.connect(func() -> void: book_closed[0] += 1)
	if book.detail != null: book._on_close()
	await _wait(2)
	_check(book_closed[0] == 0 and is_instance_valid(book) and book.detail == null, "%s back with the detail open closes the detail only" % tag)
	if size.x != 375: await _tap(back)
	else: book._on_close()
	if is_instance_valid(book): book._on_close()
	await _wait(2)
	_check(book_closed[0] == 1 and not is_instance_valid(book), "%s %s closes the book once" % [tag, "Back tap" if size.x != 375 else "_on_close"])


# --- Detail -----------------------------------------------------------------------------------

## expect: [main action, watch buttons shown]
func _detail_case(label: String, row: Dictionary, opts: Dictionary, expect: Array, size: Vector2i) -> void:
	var tag := "detail %s %dx%d" % [label, size.x, size.y]
	var d = DetailScreen.new()
	d.setup(row, opts)
	root.add_child(d)
	await _wait(5)
	var view := root.get_visible_rect()
	var safe := Layout.safe_rect(root)
	_check(d.main_action() == expect[0], "%s main action '%s'" % [tag, d.main_action()])
	_check((d._title as Label).text == str(row.name) and d._title.get_theme_font("font") == UiTheme.pixel_font(), "%s name '%s' in the pixel font" % [tag, d._title.text])
	var dock_buttons: Array = _visible(d._dock, "Button", [])
	_action_checks(tag, dock_buttons, view, safe)
	_check(dock_buttons.size() == (2 if expect[0] != "" else 1), "%s dock: %d buttons" % [tag, dock_buttons.size()])
	_check(dock_buttons[-1] == d._back and d._back.get_global_rect().end.y >= safe.end.y - safe.size.y * 0.15, "%s Back last, docked low" % tag)
	if expect[0] != "":
		_check(dock_buttons[0].text == DetailScreen.WORDS[expect[0]] and dock_buttons[0].get_theme_stylebox("normal").bg_color == UiTheme.ACCENT,
			"%s main action '%s' is the lime button" % [tag, dock_buttons[0].text])
	else:
		var why: Label = _find(d._dock, "NoAction")
		_check(why != null and why.text != "", "%s no main action: '%s'" % [tag, why.text if why else ""])
	if bool(opts.get("in_match", false)):
		_check((_find(d._dock, "NoAction") as Label).text == "Trials start from the menu.", "%s in_match line" % tag)
	var sr: Rect2 = d._scroll.get_global_rect()
	_check(safe.grow(0.5).encloses(sr) and sr.end.y <= d._dock.get_global_rect().position.y + 0.5, "%s scroller inside the safe area, above the dock" % tag)
	var watch: Array = d._watch
	_check(watch.size() == (2 if expect[1] else 0), "%s watch buttons %d" % [tag, watch.size()])
	if watch.size() > 0:
		d._scroll.ensure_control_visible(watch[0])
		await _wait(3)
		_action_checks(tag, watch, view, safe)
		_check(sr.grow(0.5).encloses(watch[0].get_global_rect()), "%s watch row visible in the scroller" % tag)
	elif not bool(opts.get("in_match", false)):
		_check(_find(d._body, "WatchNote") != null, "%s no demo: '%s'" % [tag, (_find(d._body, "WatchNote") as Label).text])
	else:
		_check(_find(d._body, "Watch") == null, "%s in_match: no watch section" % tag)
	_text_checks(tag, d, view)
	# Counts, tiers, unlock line.
	for spec in [["CountUsed", "used"], ["CountPerfect", "perfect"], ["CountLanded", "landed"]]:
		_check((_find(d._body, spec[0]) as Label).text == str(int(row[spec[1]])), "%s %s = %d" % [tag, spec[1], int(row[spec[1]])])
	var tier_ok := true
	for i in 3:
		var t: Label = _find(d._body, "Tier%d" % (i + 1))
		if t == null or not t.text.contains(str(ShotBook.TIER_LANDED[i])) or not t.text.begins_with(ShotBook.tier_word(i + 1)): tier_ok = false
		elif t.text.ends_with("earned") != (bool(row.unlocked) and int(row.tier) > i): tier_ok = false
	_check(tier_ok, "%s three tiers with their landed targets, earned in words" % tag)
	_check((_find(d._body, "TiersNote") as Label).text == "Badge tiers change how the shot's chip looks, never how it plays.", "%s looks-only note" % tag)
	_check((_find(d._body, "Unlock") as Label).text == d.unlock_text() and d.unlock_text() != "", "%s unlock line '%s'" % [tag, d.unlock_text()])
	# Every button emits its signal.
	var got: Array = []
	d.watch_requested.connect(func(k: String, sp: float) -> void: got.append(["watch", k, sp]))
	d.trial_requested.connect(func(k: String) -> void: got.append(["trial", k]))
	d.practise_requested.connect(func(k: String) -> void: got.append(["practise", k]))
	var want: Array = []
	if watch.size() > 0:
		await _tap(watch[0])
		await _tap(watch[1])
		want += [["watch", row.key, 1.0], ["watch", row.key, 0.25]]
	if expect[0] != "":
		await _tap(dock_buttons[0])
		want.append([expect[0], row.key])
	_check(got == want, "%s signals %s" % [tag, got])
	var closed := [0]
	d.closed.connect(func() -> void: closed[0] += 1)
	if size.x != 375: await _tap(d._back)
	else: d._on_close()
	if is_instance_valid(d): d._on_close()
	await _wait(2)
	_check(closed[0] == 1 and not is_instance_valid(d), "%s Back closes once and frees" % tag)


func _row_of(view_data: Dictionary, key: String) -> Dictionary:
	for list in view_data:
		for r in view_data[list]:
			if r.key == key: return r
	return {}


func _run() -> void:
	await _wait(2)
	for path in FILES:
		var text := FileAccess.get_file_as_string(path)
		_check(not text.contains("func _process") and not text.contains("print(") and not text.contains(Brand.NAME)
			and not text.contains("HTTPRequest"), "%s: no _process, no print, no rating name, no network" % path.get_file())
	var real_root := PlayerProfile.root
	for state in ["fresh", "mid", "all"]:
		var v := _save_state(state)
		for size in SIZES:
			root.size = size
			await _wait(3)
			await _book_case(state, v, size)
			match state:
				"fresh":
					await _detail_case("ROLL_VOLLEY locked", _row_of(v, "ROLL_VOLLEY"), {}, ["trial", true], size)
					await _detail_case("RESET locked", _row_of(v, "RESET"), {}, ["", false], size)
					await _detail_case("ERNE hidden", _row_of(v, "ERNE"), {}, ["", false], size)
					await _detail_case("ROLL_VOLLEY in match", _row_of(v, "ROLL_VOLLEY"), {"in_match": true}, ["", false], size)
					await _detail_case("SERVE basic", _row_of(v, "SERVE"), {}, ["practise", false], size)
				"mid":
					await _detail_case("PUNCH open", _row_of(v, "PUNCH"), {}, ["practise", true], size)
					await _detail_case("LOB basic", _row_of(v, "LOB"), {}, ["", false], size)
					await _detail_case("PUNCH in match", _row_of(v, "PUNCH"), {"in_match": true}, ["", false], size)
				"all":
					await _detail_case("DINK gold", _row_of(v, "DINK"), {}, ["practise", true], size)
	_rm_tree(TEST_ROOT)
	PlayerProfile.root = real_root
	PlayerProfile.drop_cache()
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test root removed")
	print("SHOT BOOK SCREENS  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
