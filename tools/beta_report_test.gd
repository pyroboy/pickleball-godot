extends SceneTree
## Send report check: builds reports from fixture files (perf logs, a godot.log with repeated
## errors, 5 rallies with different modified times, play log, profile.cfg, profile.json with its
## .bak and .bad copies, and a leftover .tmp that stays out) and reads them back with
## ZIPReader; then lays the screen out at 720x1280 and 375x667 and drives MAKE REPORT and Back.
## Run: godot --headless --path . --fixed-fps 60 -s tools/beta_report_test.gd -- --mobile-runtime
## Live (windowed, writes to the real user dir, for the Mac check):
##      godot --path . -s tools/beta_report_test.gd -- --beta --live

const BetaReport = preload("res://scripts/ui/beta_report.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const BuildInfo = preload("res://scripts/build_info.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const FIXTURE := "user://s1_tests/report/"

var _fails := 0
var _checks := 0
var _step := 0
var _wait := 0
var _host: Control
var _overlay: CanvasLayer
var _closed := 0
var _live := false

class Driver extends Node:
	var test
	func _process(_delta: float) -> void: test._tick()

func _initialize() -> void:
	_live = OS.get_cmdline_user_args().has("--live")
	if _live:
		var title: Node = (load("res://scenes/title.tscn") as PackedScene).instantiate()
		root.add_child.call_deferred(title)
	else:
		_report_checks()
	var d := Driver.new()
	d.test = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _touch(path: String, stamp: String) -> void:
	OS.execute("touch", ["-t", stamp, ProjectSettings.globalize_path(path)])

func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path): return
	for d in DirAccess.get_directories_at(path): _remove_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)

func _zip_entries(path: String) -> Array:
	var z := ZIPReader.new()
	if z.open(path) != OK: return []
	var names: Array = Array(z.get_files())
	z.close()
	names.sort()
	return names

func _zip_text(path: String, entry: String) -> String:
	var z := ZIPReader.new()
	if z.open(path) != OK: return ""
	var text := z.read_file(entry).get_string_from_utf8()
	z.close()
	return text

func _report_checks() -> void:
	_remove_tree(FIXTURE.trim_suffix("/"))
	BetaReport.root = FIXTURE
	PlayerProfile.root = FIXTURE
	# Nothing present: still a zip with device.txt.
	var empty := BetaReport.build_report()
	_check(empty.ok, "empty folder builds a report (%s)" % empty.error)
	var empty_entries := _zip_entries(empty.path)
	_check(empty_entries == ["device.txt", "errors.txt"], "empty report holds device.txt + errors.txt %s" % [empty_entries])
	_check(_zip_text(empty.path, "errors.txt").contains("no log file"), "errors.txt says 'no log file'")
	_remove_tree(FIXTURE + "reports")

	_write(FIXTURE + "perf.jsonl", "{\"kind\":\"sec\",\"t\":1}\n")
	_write(FIXTURE + "perf.1.jsonl", "{\"kind\":\"sec\",\"t\":0}\n")
	var log := "Godot Engine v4.6.3\nERROR: Thing failed\n   at: foo (bar.cpp:1)\nhello\n"
	log += "ERROR: Thing failed\n   at: foo (bar.cpp:1)\nSCRIPT ERROR: Invalid call\n   at: x (res://y.gd:2)\nERROR: Thing failed\n   at: foo (bar.cpp:1)\n"
	_write(FIXTURE + "logs/godot.log", log)
	_write(FIXTURE + "logs/godot2026-11-26T10.00.00.log", "SCRIPT ERROR: Invalid call\n   at: x (res://y.gd:2)\n")
	# Names in the opposite order to their times: the report must pick by modified time.
	var stamps := ["202611270905", "202611270904", "202611270903", "202611270902", "202611270901"]
	var names := ["1.rally", "2.rally", "3.rally", "4.rally", "5.rally"]
	for i in names.size():
		_write(FIXTURE + "rallies/" + names[i], "rally %d" % i)
		_touch(FIXTURE + "rallies/" + names[i], stamps[i])
	_write(FIXTURE + "play_log.jsonl", "{\"v\":1,\"mode\":\"doubles\"}\n")
	_write(FIXTURE + "profile.cfg", "[founder]\nfirst_build=31\n")
	_write(FIXTURE + "profile.json", "{\"format\":\"pixel-pickleball-save\"}")
	_write(FIXTURE + "profile.json.bak", "{\"format\":\"pixel-pickleball-save\"}")
	_write(FIXTURE + "profile.json.bad", "{trunc")
	_write(FIXTURE + "profile.json.tmp", "left over")

	var r := BetaReport.build_report()
	_check(r.ok, "fixture report builds (%s)" % r.error)
	_check(String(r.path).begins_with(FIXTURE + "reports/report-") and String(r.path).ends_with(".zip"), "report path %s" % r.path)
	_check(int(r.bytes) > 0 and int(r.bytes) == FileAccess.get_file_as_bytes(r.path).size(), "bytes match the file (%d)" % r.bytes)
	var expected := ["device.txt", "errors.txt", "perf.1.jsonl", "perf.jsonl", "play_log.jsonl", "profile.cfg",
		"profile.json", "profile.json.bad", "profile.json.bak",
		"rallies/1.rally", "rallies/2.rally", "rallies/3.rally"]
	var entries := _zip_entries(r.path)
	_check(entries == expected, "exactly the expected entries %s" % [entries])
	var files: Array = r.files.duplicate()
	files.sort()
	_check(files == expected, "files lists the entries")
	_check(_zip_text(r.path, "rallies/1.rally") == "rally 0", "rally content streams intact")
	var errors := _zip_text(r.path, "errors.txt")
	_check(errors.contains("3x  ERROR: Thing failed"), "repeated ERROR counted 3x")
	_check(errors.contains("2x  SCRIPT ERROR: Invalid call"), "SCRIPT ERROR counted across rotated logs 2x")
	_check(errors.count("Thing failed") == 1, "each error listed once")
	_check(errors.contains("at: foo (bar.cpp:1)"), "keeps the 'at:' line")
	_check(errors.contains("2 log file(s)"), "reads godot.log and its rotated copy")
	var device := _zip_text(r.path, "device.txt")
	_check(device.contains("build: " + BuildInfo.label()), "device.txt has the build label")
	_check(device.contains("model: ") and device.contains("beta: "), "device.txt has model and beta flag")

	for i in 6: BetaReport.build_report()
	var kept: Array = []
	for n in DirAccess.get_files_at(FIXTURE + "reports"): kept.append(n)
	_check(kept.size() == 5, "keeps the 5 newest reports (%d)" % kept.size())
	_write(FIXTURE + "reports/notes.txt", "mine")
	BetaReport.build_report()
	_check(FileAccess.file_exists(FIXTURE + "reports/notes.txt"), "leaves files it did not make")
	_record_checks()

## Stage 5: the opt-in play record joins the zip only while the player keeps one, and the
## consent line says so.
func _record_checks() -> void:
	var Analytics = load("res://scripts/save/analytics.gd")
	# By now more than ten reports were made within a second or two: the newest must survive
	# pruning (report-..._10.zip sorts after _2 in natural order).
	_write(Analytics.path(), "{\"event\":\"session\"}\n")   # left over, record not on
	_check(BetaReport.consent_text() == BetaReport.WORDS.consent, "record off: consent line as before")
	var off := BetaReport.build_report()
	_check(off.ok and not ("analytics.jsonl" in _zip_entries(off.path)), "record off: analytics.jsonl stays out of the zip")
	Analytics.set_opt_in(true)
	_write(Analytics.path(), "")
	Analytics.note({"event": "session"})
	_check(BetaReport.consent_text() == BetaReport.WORDS.consent + " " + BetaReport.WORDS.consent_record, "record on: consent line adds '%s'" % BetaReport.WORDS.consent_record)
	var on := BetaReport.build_report()
	_check(on.ok and "analytics.jsonl" in _zip_entries(on.path) and "analytics.jsonl" in on.files, "record on: analytics.jsonl in the zip")
	_check(_zip_text(on.path, "analytics.jsonl").contains("\"event\":\"session\""), "record content intact in the zip")
	Analytics.set_opt_in(false)
	var gone := BetaReport.build_report()
	_check(gone.ok and not ("analytics.jsonl" in _zip_entries(gone.path)), "record turned off: deleted and out of the zip")
	# Back to the screen checks' state: no consent saved.
	DirAccess.remove_absolute(PlayerProfile.profile_json_path())
	DirAccess.remove_absolute(PlayerProfile.profile_json_path() + ".bak")
	PlayerProfile.drop_cache()

func _buttons(node: Node, out: Array) -> Array:
	for c in node.get_children():
		if c is Button and c.is_visible_in_tree(): out.append(c)
		_buttons(c, out)
	return out

func _labels(node: Node, out: Array) -> Array:
	for c in node.get_children():
		if c is Label and c.is_visible_in_tree(): out.append(c)
		_labels(c, out)
	return out

func _layout_check(tag: String) -> void:
	var view: Rect2 = _overlay.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(_overlay.get_viewport())
	var pt: float = view.size.x / float(root.size.x)   # canvas units per point (headless scale 1)
	var buttons := _buttons(_overlay, [])
	_check(buttons.size() == 2, "%s two buttons" % tag)
	for b: Button in buttons:
		var rect := b.get_global_rect()
		_check(view.grow(0.5).encloses(rect) and safe.grow(0.5).encloses(rect), "%s '%s' inside viewport and safe area %s" % [tag, b.text, rect])
		_check(b.size.y >= 44.0 * pt - 0.5 and b.size.x >= 44.0 * pt, "%s '%s' target %.0f >= %.0f" % [tag, b.text, b.size.y, 44.0 * pt])
		_check(b.get_theme_font_size("font_size") >= 14.0 * pt - 0.5, "%s '%s' text %d >= %.1f" % [tag, b.text, b.get_theme_font_size("font_size"), 14.0 * pt])
		var font: Font = b.get_theme_font("font")
		var w := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		_check(w <= b.size.x, "%s '%s' caption fits" % [tag, b.text])
	for l: Label in _labels(_overlay, []):
		_check(l.get_theme_font_size("font_size") >= 14.0 * pt - 0.5, "%s label '%s' text %d >= %.1f" % [tag, l.text.left(20), l.get_theme_font_size("font_size"), 14.0 * pt])
		_check(view.grow(0.5).encloses(l.get_global_rect()), "%s label '%s' inside viewport" % [tag, l.text.left(20)])
	# The main action sits in the bottom third.
	var make: Button = _overlay._make_button
	_check(make.get_global_rect().position.y > view.size.y * 0.6, "%s MAKE REPORT docked near the bottom" % tag)

func _open() -> void:
	_overlay = BetaReport.new()
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay.set_meta("on_close", func(): _closed += 1)
	_host.add_child(_overlay)

func _tick() -> void:
	if _wait > 0:
		_wait -= 1
		return
	if _live:
		_live_tick()
		return
	if _step in [1, 2, 3, 4, 6] and not is_instance_valid(_overlay):
		_check(false, "overlay exists at step %d (script failed to load?)" % _step)
		quit(1)
		return
	match _step:
		0:
			_host = Control.new()
			root.add_child(_host)
			root.size = Vector2i(720, 1280)
			_open()
			_wait = 3
		1:
			_layout_check("720x1280")
			root.size = Vector2i(375, 667)
			_wait = 3
		2:
			_layout_check("375x667")
			_overlay._make_button.pressed.emit()
			_wait = 2
		3:
			var res: Label = _overlay._result
			_check(_overlay.last_result.get("ok", false), "MAKE REPORT builds a report")
			_check(res.visible and res.text.contains(BetaReport.WORDS.share) and res.text.contains(".zip"), "shows the file name and share instructions")
			_layout_check("375x667 after report")
			# A file where the reports folder should be: the folder cannot be made.
			_write(FIXTURE + "blocked/reports", "not a folder")
			BetaReport.root = FIXTURE + "blocked/"
			_overlay._make_button.pressed.emit()
			_wait = 1
		4:
			var res: Label = _overlay._result
			_check(not _overlay.last_result.get("ok", true) and res.text.begins_with("Could not make the report:"), "failure shows words: %s" % res.text.left(60))
			_check(res.get_theme_color("font_color") == load("res://scripts/ui/game_ui_theme.gd").RED, "failure text is coral")
			BetaReport.root = FIXTURE
			_overlay._on_close()
			_overlay._on_close()
			_wait = 2
		5:
			_check(_closed == 1, "_on_close calls on_close once (%d)" % _closed)
			_check(not is_instance_valid(_overlay), "_on_close frees the overlay")
			_open()
			_wait = 2
		6:
			var esc := InputEventKey.new()
			esc.keycode = KEY_ESCAPE
			esc.pressed = true
			_overlay._unhandled_input(esc)
			_wait = 2
		7:
			_check(_closed == 2 and not is_instance_valid(_overlay), "ESC closes it")
			_remove_tree(FIXTURE.trim_suffix("/"))
			_check(not DirAccess.dir_exists_absolute(FIXTURE), "fixture folder deleted")
			BetaReport.root = "user://"
			PlayerProfile.root = "user://"
			_host.free()
			print("BETA REPORT  %d checks, %d failed" % [_checks, _fails])
			quit(1 if _fails > 0 else 0)
			return
	_step += 1

## Windowed Mac check: the title, then Send report over it as the title opens it, one report
## into the real user dir, held on screen a few seconds.
func _live_tick() -> void:
	match _step:
		0:
			_wait = 120
		1:
			var title := root.get_child(root.get_child_count() - 2)
			_overlay = BetaReport.new()
			_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
			_overlay.set_meta("on_close", func(): _closed += 1)
			title.add_child(_overlay)
			_wait = 60
		2:
			_overlay._make_button.pressed.emit()
			var r: Dictionary = _overlay.last_result
			print("LIVE REPORT ok=%s path=%s abs=%s bytes=%d files=%s error=%s" % [r.ok, r.path, ProjectSettings.globalize_path(r.path), r.bytes, r.files, r.error])
			_wait = 240
		3:
			_overlay._on_close()
			quit(0 if _closed == 1 else 1)
			return
	_step += 1
