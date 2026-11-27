extends CanvasLayer
## Send report (beta builds, Stage 1 item 4): one tap packs the tester's perf log, the log's
## errors, the 3 newest rallies, device.txt, the play log and the profile (profile.cfg, profile.json
## and its .bak / .bad copies when present), and the play record (analytics.jsonl) when the player
## keeps one (Settings > About), into one zip in
## <root>reports/, then says how to share it from the Files app.
## Follows the SettingsPanel close contract: _on_close() calls the "on_close" meta, then frees.
## The title opens it: _overlay = load(path).new(); process_mode = ALWAYS; set_meta("on_close", cb).

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const BuildInfo = preload("res://scripts/build_info.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const Analytics = preload("res://scripts/save/analytics.gd")

## Every word this screen shows.
const WORDS := {
	"heading": "Send report",
	"consent": "This report holds your device model and your last rallies.",
	"consent_record": "It also holds your play record, because you keep one.",
	"make": "MAKE REPORT",
	"back": "Back",
	"saved": "Saved %s (%s).",
	"share": "Open the Files app › On My iPhone › Pixel Pickleball › reports, press and hold the file, then Share.",
	"failed": "Could not make the report: %s",
	"no_log": "no log file",
}

## Folder the report reads from and writes to. Tests point it at user://s1_tests/<test>/.
static var root := "user://"

const KEEP_REPORTS := 5
const RALLIES_IN_REPORT := 3
const CHUNK := 65536
const PERF_ROTATIONS := 5          # PerfMonitor KEEP_LOGS: perf.1.jsonl ... perf.5.jsonl
const RALLY_SUBDIR := "rallies"    # scripts/fx/photo_history.gd RALLY_DIR under user://

var _closing := false
var _panel: Panel
var _content: VBoxContainer
var _heading: Label
var _consent: Label
var _result: Label
var _make_button: Button
var _back_button: Button
var last_result: Dictionary = {}

func _ready() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	get_viewport().size_changed.connect(_fit)
	_fit()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(UiTheme.BACKDROP, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_panel = Panel.new()
	_panel.theme = UiTheme.create()
	_panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	UiTheme.crisp(_panel)
	add_child(_panel)
	_content = VBoxContainer.new()
	_panel.add_child(_content)
	_heading = Label.new()
	_heading.text = WORDS.heading
	_heading.add_theme_color_override("font_color", UiTheme.INK)
	_content.add_child(_heading)
	_consent = _body_label(UiTheme.INK)
	_consent.text = consent_text()
	_content.add_child(_consent)
	_result = _body_label(UiTheme.MUTED)
	_result.visible = false
	_content.add_child(_result)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(spacer)
	_make_button = Button.new()
	_make_button.text = WORDS.make
	UiTheme.make_primary(_make_button)
	_make_button.pressed.connect(_on_make)
	_content.add_child(_make_button)
	_back_button = Button.new()
	_back_button.text = WORDS.back
	UiTheme.make_quiet(_back_button, UiTheme.MUTED)
	_back_button.pressed.connect(_on_close)
	_content.add_child(_back_button)
	_make_button.grab_focus.call_deferred()

## The consent line; one more sentence while the player keeps a play record.
static func consent_text() -> String:
	return WORDS.consent + (" " + WORDS.consent_record if Analytics.enabled() else "")

func _body_label(color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	return label

## Sizes in points of the narrowest iPhone (375 pt wide), so 44 pt targets and 14 pt text hold
## on every phone: one point is viewport width / 375 canvas units.
func _fit() -> void:
	if _panel == null: return
	var view := get_viewport().get_visible_rect()
	var safe := Layout.safe_rect(get_viewport())
	var pt: float = view.size.x / 375.0 if Layout.is_portrait(view.size) else view.size.y / 375.0
	var margin: float = 12.0 * pt
	var width: float = minf(safe.size.x - 2.0 * margin, 420.0 * pt)
	_panel.position = Vector2(safe.get_center().x - width * 0.5, safe.position.y + margin)
	_panel.size = Vector2(width, safe.size.y - 2.0 * margin)
	var pad: float = 16.0 * pt
	# Anchored to the panel, so wrapped text growing the box never pushes it past the panel.
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.offset_left = pad
	_content.offset_top = pad
	_content.offset_right = -pad
	_content.offset_bottom = -pad
	_content.add_theme_constant_override("separation", roundi(12.0 * pt))
	UiTheme.use_pixel(_heading, 26.0 * pt)
	for label: Label in [_consent, _result]:
		label.add_theme_font_size_override("font_size", roundi(16.0 * pt))
	for button: Button in [_make_button, _back_button]:
		UiTheme.use_pixel(button, 15.0 * pt)
		button.custom_minimum_size = Vector2(0, 52.0 * pt)

func _on_make() -> void:
	var started := Time.get_ticks_usec()
	last_result = build_report()
	# One sample per button press (the screen has no per-frame work).
	# Looked up by path: tool scripts compile this before the autoloads exist.
	var perf := get_node_or_null("/root/PerfMonitor")
	if perf != null: perf.record("proc.beta_report", Time.get_ticks_usec() - started)
	_result.visible = true
	if last_result.ok:
		_result.text = WORDS.saved % [String(last_result.path).get_file(), _size_words(int(last_result.bytes))] + "\n\n" + WORDS.share
		_result.add_theme_color_override("font_color", UiTheme.INK)
	else:
		_result.text = WORDS.failed % last_result.error
		_result.add_theme_color_override("font_color", UiTheme.RED)

static func _size_words(bytes: int) -> String:
	if bytes >= 1048576: return "%.1f MB" % (bytes / 1048576.0)
	return "%d KB" % maxi(1, ceili(bytes / 1024.0))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_close()
		get_viewport().set_input_as_handled()

func _on_close() -> void:
	if _closing: return
	_closing = true
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid(): cb.call()
	queue_free()

# --- the report ---------------------------------------------------------------------------

## Builds one zip in <root>reports/ and keeps the newest KEEP_REPORTS of the reports it made.
## Returns {ok, path, bytes, files, error}.
static func build_report() -> Dictionary:
	var out := {"ok": false, "path": "", "bytes": 0, "files": [], "error": ""}
	var dir_path := root + "reports"
	if not DirAccess.dir_exists_absolute(dir_path):
		var made := DirAccess.make_dir_recursive_absolute(dir_path)
		if made != OK:
			out.error = "cannot make the reports folder (%s)" % error_string(made)
			return out
	var path := _new_report_path(dir_path)
	var zip := ZIPPacker.new()
	var opened := zip.open(path)
	if opened != OK:
		out.error = "cannot write %s (%s)" % [path.get_file(), error_string(opened)]
		return out
	var files: Array = []
	var failed := ""
	# perf.jsonl and the copies PerfMonitor rotates at each launch.
	var perf: Array = [root + "perf.jsonl"]
	for i in range(1, PERF_ROTATIONS + 1): perf.append(root + "perf.%d.jsonl" % i)
	for p: String in perf:
		if FileAccess.file_exists(p): failed = _add_file(zip, p.get_file(), p, files, failed)
	failed = _add_text(zip, "errors.txt", _errors_text(), files, failed)
	for p: String in _newest_rallies():
		failed = _add_file(zip, "rallies/" + p.get_file(), p, files, failed)
	failed = _add_text(zip, "device.txt", device_text(), files, failed)
	var save := PlayerProfile.profile_json_path()
	for p: String in [PlayerProfile.play_log_path(), PlayerProfile.profile_path(), save, save + ".bak", save + ".bad"]:
		if FileAccess.file_exists(p): failed = _add_file(zip, p.get_file(), p, files, failed)
	# The opt-in play record, only while the player keeps one.
	if Analytics.enabled() and FileAccess.file_exists(Analytics.path()):
		failed = _add_file(zip, Analytics.FILE_NAME, Analytics.path(), files, failed)
	zip.close()
	if failed != "":
		DirAccess.remove_absolute(path)
		out.error = failed
		return out
	_prune_reports(dir_path)
	var f := FileAccess.open(path, FileAccess.READ)
	out.bytes = f.get_length() if f != null else 0
	out.ok = true
	out.path = path
	out.files = files
	return out

static func _new_report_path(dir_path: String) -> String:
	var d := Time.get_datetime_dict_from_system()
	var stem := "report-%04d%02d%02d-%02d%02d%02d" % [d.year, d.month, d.day, d.hour, d.minute, d.second]
	var path := "%s/%s.zip" % [dir_path, stem]
	var n := 2
	# Two reports in one second: report-..._2.zip sorts after report-....zip. The number goes past
	# every one already used this second, so a pruned lower number is never reused (it would sort
	# before the survivors and be pruned at once).
	var used_names: PackedStringArray = DirAccess.get_files_at(dir_path) if DirAccess.dir_exists_absolute(dir_path) else PackedStringArray()
	for name in used_names:
		if name.begins_with(stem + "_") and name.ends_with(".zip"):
			var used := name.trim_prefix(stem + "_").trim_suffix(".zip")
			if used.is_valid_int(): n = maxi(n, int(used) + 1)
	if n > 2: path = "%s/%s_%d.zip" % [dir_path, stem, n]
	while FileAccess.file_exists(path):
		path = "%s/%s_%d.zip" % [dir_path, stem, n]
		n += 1
	return path

static func _prune_reports(dir_path: String) -> void:
	var names: Array = []
	for name in DirAccess.get_files_at(dir_path):
		if name.begins_with("report-") and name.ends_with(".zip"): names.append(name)
	# Natural order: report-..._10.zip sorts after report-..._2.zip (plain sort put it first and
	# pruned the newest report when more than ten were made in one second).
	names.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	for i in range(0, names.size() - KEEP_REPORTS):
		DirAccess.remove_absolute("%s/%s" % [dir_path, names[i]])

## Streams a file into the zip in CHUNK pieces (rallies and perf logs can be megabytes).
static func _add_file(zip: ZIPPacker, entry: String, src: String, files: Array, failed: String) -> String:
	if failed != "": return failed
	var f := FileAccess.open(src, FileAccess.READ)
	if f == null: return "cannot read %s (%s)" % [src.get_file(), error_string(FileAccess.get_open_error())]
	if zip.start_file(entry) != OK: return "cannot add %s" % entry
	var left := f.get_length()
	while left > 0:
		var buf := f.get_buffer(mini(CHUNK, left))
		if buf.is_empty(): break
		if zip.write_file(buf) != OK:
			zip.close_file()
			return "cannot write %s (is the phone full?)" % entry
		left -= buf.size()
	zip.close_file()
	files.append(entry)
	return ""

static func _add_text(zip: ZIPPacker, entry: String, text: String, files: Array, failed: String) -> String:
	if failed != "": return failed
	if zip.start_file(entry) != OK: return "cannot add %s" % entry
	var err := zip.write_file(text.to_utf8_buffer())
	zip.close_file()
	if err != OK: return "cannot write %s (is the phone full?)" % entry
	files.append(entry)
	return ""

## The newest RALLIES_IN_REPORT rally files by modified time.
static func _newest_rallies() -> Array:
	var dir_path := root + RALLY_SUBDIR
	var found: Array = []
	if not DirAccess.dir_exists_absolute(dir_path): return found
	for name in DirAccess.get_files_at(dir_path):
		if not name.ends_with(".rally"): continue
		var p := "%s/%s" % [dir_path, name]
		found.append([FileAccess.get_modified_time(p), name, p])
	found.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
	var out: Array = []
	for i in mini(RALLIES_IN_REPORT, found.size()): out.append(found[i][2])
	return out

## godot.log and its rotated copies (godot<date>.log), newest first.
static func _log_files() -> Array:
	var dir_path := root + "logs"
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir_path): return out
	var rotated: Array = []
	for name in DirAccess.get_files_at(dir_path):
		if not (name.begins_with("godot") and name.ends_with(".log")): continue
		if name == "godot.log": continue
		rotated.append(name)
	rotated.sort()
	rotated.reverse()
	if FileAccess.file_exists(dir_path + "/godot.log"): out.append(dir_path + "/godot.log")
	for name in rotated: out.append("%s/%s" % [dir_path, name])
	return out

## ERROR / SCRIPT ERROR lines, deduplicated with counts (most frequent first), with the
## "at:" line Godot prints under each one. Read line by line.
static func _errors_text() -> String:
	var logs := _log_files()
	if logs.is_empty(): return WORDS.no_log + "\n"
	var counts := {}
	var where := {}
	var order: Array = []
	for p: String in logs:
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null: continue
		var last := ""
		while not f.eof_reached():
			var line := f.get_line().strip_edges()
			if line.begins_with("at:") and last != "":
				if not where.has(last): where[last] = line
				last = ""
				continue
			last = ""
			if _is_error_line(line):
				if not counts.has(line):
					counts[line] = 0
					order.append(line)
				counts[line] += 1
				last = line
	var names: Array = []
	for p: String in logs: names.append(p.get_file())
	var text := "%d log file(s): %s\n" % [logs.size(), ", ".join(names)]
	if order.is_empty(): return text + "no errors\n"
	order.sort_custom(func(a, b): return counts[a] > counts[b])
	text += "%d distinct error(s)\n\n" % order.size()
	for line in order:
		text += "%dx  %s\n" % [counts[line], line]
		if where.has(line): text += "      %s\n" % where[line]
	return text

static func _is_error_line(line: String) -> bool:
	for tag in ["ERROR:", "SCRIPT ERROR:", "USER ERROR:", "USER SCRIPT ERROR:"]:
		if line.begins_with(tag): return true
	return false

static func device_text() -> String:
	var lines: PackedStringArray = []
	lines.append("model: %s" % OS.get_model_name())
	lines.append("os: %s %s" % [OS.get_name(), OS.get_version()])
	lines.append("processor: %s x%d" % [OS.get_processor_name(), OS.get_processor_count()])
	lines.append("video: %s" % RenderingServer.get_video_adapter_name())
	var screen := DisplayServer.screen_get_size()
	lines.append("screen: %dx%d scale %.2f" % [screen.x, screen.y, DisplayServer.screen_get_scale()])
	lines.append("locale: %s" % OS.get_locale())
	lines.append("build: %s" % BuildInfo.label())
	lines.append("beta: %s" % str(RuntimePolicy.beta_build))
	lines.append("date: %s" % Time.get_datetime_string_from_system(false, true))
	return "\n".join(lines) + "\n"
