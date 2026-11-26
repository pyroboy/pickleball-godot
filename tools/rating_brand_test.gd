extends SceneTree
## The rating's name lives in ONE place (docs/NORTH_STAR.md "Decisions kept"): the literal name
## may appear in code strings only in scripts/progress/rating_brand.gd (comments are allowed
## anywhere), never in data/ or scenes/, and never in the app's title, export preset names or
## icon path. Also checks the badge (scripts/ui/rating_badge.gd) shows the brand's words.
## Run: godot --headless --path . -s tools/rating_brand_test.gd   (exits 1 on failure)

const Brand := preload("res://scripts/progress/rating_brand.gd")
const Badge := preload("res://scripts/ui/rating_badge.gd")
const Book := preload("res://scripts/progress/progress_book.gd")
const Pupr := preload("res://scripts/progress/pupr.gd")
const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const BRAND_FILE := "res://scripts/progress/rating_brand.gd"
const CODE_DIRS := ["res://scripts"]
const DATA_DIRS := ["res://data", "res://scenes"]
## The 375 pt phone on the 720-wide canvas: 1 px = 375 / 720 pt.
const PHONE_RATIO := 375.0 / 720.0

var _fails := 0
var _checks := 0


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if cond:
		print("PASS  ", label)
	else:
		_fails += 1
		print("FAIL  ", label)


func _init() -> void:
	_test_code_strings()
	_test_data()
	_test_app_names()
	_test_badge()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _files(dir: String, exts: Array, out: Array) -> Array:
	var d := DirAccess.open(dir)
	if d == null:
		return out
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		var path := dir.path_join(name)
		if d.current_is_dir():
			if not name.begins_with("."):
				_files(path, exts, out)
		elif exts.has(name.get_extension()):
			out.append(path)
		name = d.get_next()
	return out


## The string literals of a GDScript line (comments, after a '#' outside a string, are skipped).
static func _strings(line: String) -> Array:
	var out: Array = []
	var quote := ""
	var start := 0
	var i := 0
	while i < line.length():
		var ch := line[i]
		if quote.is_empty():
			if ch == "#":
				break
			if ch == "\"" or ch == "'":
				quote = ch
				start = i + 1
		elif ch == "\\":
			i += 1
		elif ch == quote:
			out.append(line.substr(start, i - start))
			quote = ""
		i += 1
	return out


## The shown name, case as written (a lowercase file path such as pupr.gd is not the name).
static func _names_it(line: String) -> bool:
	for s in _strings(line):
		if str(s).contains(Brand.NAME):
			return true
	return false


func _test_code_strings() -> void:
	var hits: Array = []
	var scanned := 0
	for dir in CODE_DIRS:
		for path in _files(dir, ["gd"], []):
			scanned += 1
			if path == BRAND_FILE:
				continue
			var lines := FileAccess.get_file_as_string(path).split("\n")
			for n in lines.size():
				if _names_it(lines[n]):
					hits.append("%s:%d" % [path, n + 1])
	for h in hits:
		print("      name in code: ", h)
	_check(scanned > 50 and hits.is_empty(), "no code string outside rating_brand.gd names the rating (%d scripts)" % scanned)
	var brand_lines := FileAccess.get_file_as_string(BRAND_FILE).split("\n")
	var in_brand := 0
	for line in brand_lines:
		if _strings(line).has(Brand.NAME): in_brand += 1
	_check(in_brand == 1, "rating_brand.gd holds the name as one string literal")


func _test_data() -> void:
	var needle := Brand.NAME.to_lower()
	var hits: Array = []
	for dir in DATA_DIRS:
		for path in _files(dir, ["json", "tres", "tscn", "cfg", "txt", "csv"], []):
			if FileAccess.get_file_as_string(path).to_lower().contains(needle):
				hits.append(path)
	for h in hits:
		print("      name in data: ", h)
	_check(hits.is_empty(), "no data or scene file names the rating")


func _test_app_names() -> void:
	var needle := Brand.NAME.to_lower()
	var proj := ConfigFile.new()
	var ok_proj := proj.load("res://project.godot") == OK
	var name := str(proj.get_value("application", "config/name", "")) if ok_proj else ""
	var name_ios := str(proj.get_value("application", "config/name.ios", "")) if ok_proj else ""
	var icon := str(proj.get_value("application", "config/icon", "")) if ok_proj else ""
	_check(ok_proj and not name.is_empty() and not name.to_lower().contains(needle), "config/name '%s' does not carry the rating's name" % name)
	_check(not name_ios.is_empty() and not name_ios.to_lower().contains(needle), "config/name.ios '%s' does not carry it" % name_ios)
	_check(not icon.to_lower().contains(needle), "app icon path '%s' does not carry it" % icon)
	var presets := ConfigFile.new()
	var ok_presets := presets.load("res://export_presets.cfg") == OK
	var names: Array = []
	var clean := ok_presets
	for section in presets.get_sections():
		if section.begins_with("preset.") and not section.ends_with(".options"):
			var preset_name := str(presets.get_value(section, "name", ""))
			names.append(preset_name)
			clean = clean and not preset_name.to_lower().contains(needle)
		elif section.ends_with(".options"):
			for key in presets.get_section_keys(section):
				if str(key).begins_with("icons/") or key == "application/name" or key == "application/display_name":
					clean = clean and not str(presets.get_value(section, key, "")).to_lower().contains(needle)
	_check(clean and names.size() >= 2, "export preset names %s, display names and icon paths do not carry it" % [names])


func _labels(node: Node, out: Array) -> Array:
	if node is Label:
		out.append(node)
	for c in node.get_children():
		_labels(c, out)
	return out


func _texts(node: Control) -> String:
	var parts: PackedStringArray = []
	for l in _labels(node, []):
		parts.append((l as Label).text)
	return " | ".join(parts)


func _test_badge() -> void:
	var empty := Badge.make(Book.view(Book.empty()), 1.0)
	var t := _texts(empty)
	_check(t.contains(Brand.NAME) and t.contains(Brand.TAGLINE) and t.contains(Brand.UNRATED)
		and t.contains(Brand.PLACEMENT % [1, Pupr.PLACEMENT_GAMES]) and not t.contains(Brand.PROVISIONAL),
		"new player badge: name, 'Unrated · Placement game 1 of 5', tagline (%s)" % t)
	var p := Book.empty()
	var summary := {"mode": "open_play", "rated": true, "won": true, "score": [7, 3], "target": 7,
		"partner": {"rating": 3.0}, "opponents": [{"rating": 3.0}, {"rating": 3.0}], "points_won": 7}
	for i in 3:
		p = Book.apply_match(p, summary).progress
	var mid := Badge.make(Book.view(p), 1.0)
	_check(_texts(mid).contains(Brand.PLACEMENT % [4, Pupr.PLACEMENT_GAMES]), "after 3 placement games: 'Placement game 4 of 5'")
	mid.free()
	for i in 2:
		p = Book.apply_match(p, summary).progress
	var v := Book.view(p)
	var rated := Badge.make(v, 1.0)
	var rt := _texts(rated)
	_check(rt.contains(Brand.value_text(float(v.rating))) and rt.contains(Brand.PROVISIONAL) and not rt.contains(Brand.UNRATED),
		"placed badge: value and the PROVISIONAL mark in words (%s)" % rt)
	var settled := Badge.make({"unrated": false, "provisional": false, "rating": 4.5, "rating_text": "4.50"}, 1.0)
	_check(not _texts(settled).contains(Brand.PROVISIONAL) and _texts(settled).contains("4.50"), "settled badge drops the mark")
	var pixel := UiTheme.pixel_font()
	var only_name := true
	var small := 999.0
	for l in _labels(rated, []):
		var is_pixel: bool = (l as Label).get_theme_font("font") == pixel
		only_name = only_name and (is_pixel == (l.name == "Name"))
		if l.name != "Name":
			small = minf(small, float(l.get_theme_font_size("font_size")) * PHONE_RATIO)
	_check(only_name, "pixel font for the name only")
	_check(small >= 14.0, "body text >= 14 pt on a 375 pt phone (smallest %.1f pt)" % small)
	_check(rated.find_child(Badge.MASCOT_NODE, true, false) != null, "mascot slot is a designed space")
	var frame: StyleBox = (rated as PanelContainer).get_theme_stylebox("panel")
	_check(frame is StyleBoxFlat and (frame as StyleBoxFlat).border_color == UiTheme.GOLD, "gold frame from game_ui_theme.gd")
	# Width: the badge fits a 720-wide canvas with 16 px gutters at scale 1.
	var host := Control.new()
	host.size = Vector2(720, 1280)
	root.add_child(host)
	host.add_child(rated)
	rated.position = Vector2(16, 16)
	rated.size = Vector2(720 - 32, 0)
	var min_w := rated.get_combined_minimum_size().x
	_check(min_w <= 720 - 32, "badge fits the canvas width with gutters (min %.0f px)" % min_w)
	host.free()
	for c in [empty, settled]:
		c.free()
