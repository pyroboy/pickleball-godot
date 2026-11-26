extends SceneTree
## Stage 2 settings check (docs/GAME_INTERFACE_UPDATE.md): gameplay.aim_speed and
## gameplay.match_format default to 0 and read as 0 for any bad value; a --pin-settings run
## reads its --set= pins and writes no settings file; the Settings > Gameplay tab shows both
## rows inside the viewport at 720x1280 and on a 375x667 pt phone (option buttons >= 44 pt,
## text >= 14 pt). Never saves: bad values go into the in-memory config only and are removed.
## Run: godot --headless --path . -s tools/settings_keys_test.gd -- --mobile-runtime
##   (it starts itself again with --pin-settings --set=... as a child process)

const KEYS := ["gameplay.aim_speed", "gameplay.match_format"]
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667)]
const TEST_ROOT := "user://swarm_test/s2-settings-probe/"
const CHILD_ARG := "--settings-keys-child"

var _fails := 0
var _checks := 0
var _step := 0
var _wait := 0.0
var _size_i := 0
var _panel: Node
var _mtime := 0
var _child := false
var _key_i := 0

func _tag() -> String: return "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]

class Driver extends Node:
	var bench
	func _process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	_child = OS.get_cmdline_user_args().has(CHILD_ARG)
	var profile = load("res://scripts/player_profile.gd")
	if profile != null and "root" in profile: profile.root = TEST_ROOT
	_mtime = _settings_mtime()
	var d := Driver.new()
	d.bench = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print(("PASS  " if cond else "FAIL  ") + ("[child] " if _child else "") + label)

func _settings() -> Node: return root.get_node("Settings")

static func _settings_mtime() -> int:
	var path := ProjectSettings.globalize_path("user://settings.cfg")
	return int(FileAccess.get_modified_time(path)) if FileAccess.file_exists(path) else 0

func _tick(delta: float) -> void:
	if _wait > 0: _wait -= delta; return
	if _child: _child_tick(); return
	match _step:
		0:
			_value_checks()
			_child_run()
			_step = 1
		1:
			root.size = SIZES[_size_i]
			_panel = load("res://scripts/ui/settings_panel.gd").new()
			root.add_child(_panel)
			_step = 2; _wait = 0.3
		2:
			var tabs: TabContainer = _panel._tabs
			tabs.current_tab = tabs.get_node("Gameplay").get_index()
			_key_i = 0
			_step = 3; _wait = 0.2
		3:
			_layout_check(_tag())
			_step = 4
		4:
			# Each new row scrolled into view, then measured.
			if _key_i < KEYS.size():
				var gameplay: ScrollContainer = _panel._tabs.get_node("Gameplay")
				var opt: Control = gameplay.find_child(KEYS[_key_i].replace(".", "_"), true, false)
				if opt != null: gameplay.ensure_control_visible(opt)
				_step = 5; _wait = 0.15
			else:
				_panel.queue_free(); _panel = null
				_size_i += 1
				_step = 1 if _size_i < SIZES.size() else 6
				_wait = 0.1
		5:
			_row_check(_tag(), KEYS[_key_i])
			_key_i += 1
			_step = 4
		6:
			_check(_settings_mtime() == _mtime, "user://settings.cfg not written by this test (mtime %d)" % _mtime)
			_cleanup()
			print("settings_keys_test: %d checks, %d failed" % [_checks, _fails])
			quit(1 if _fails > 0 else 0)
			_step = 7

## Defaults and bad values, through the real read path. The values go into the in-memory
## ConfigFile only (never Settings.set_value, which saves) and are erased again.
func _value_checks() -> void:
	var s := _settings()
	var config: ConfigFile = s.get("_config")
	for key in KEYS:
		_check(s.DEFAULTS.has(key) and s.DEFAULTS[key] == 0, "%s in DEFAULTS as 0" % key)
		var name: String = key.split(".")[1]
		var had: bool = config.has_section_key("gameplay", name)
		var saved: Variant = config.get_value("gameplay", name) if had else null
		if had: config.erase_section_key("gameplay", name)
		var v: Variant = s.get_value(key)
		_check(typeof(v) == TYPE_INT and v == 0, "%s reads 0 by default (got %s)" % [key, str(v)])
		for bad in [7, -1, 3, "x", "", 1.5, true]:
			config.set_value("gameplay", name, bad)
			v = s.get_value(key)
			_check(typeof(v) == TYPE_INT and v == 0, "%s = %s reads 0 (got %s)" % [key, var_to_str(bad), str(v)])
		for good in [0, 1, 2]:
			config.set_value("gameplay", name, good)
			_check(s.get_value(key) == good, "%s = %d reads %d" % [key, good, good])
		if config.has_section_key("gameplay", name): config.erase_section_key("gameplay", name)
		if had: config.set_value("gameplay", name, saved)

## A pinned tool run in a child process: reads the pins, saves nothing.
func _child_run() -> void:
	var out: Array = []
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "tools/settings_keys_test.gd", "--",
		"--mobile-runtime", "--pin-settings", "--set=gameplay.aim_speed=1", "--set=gameplay.match_format=9", "--set=perf.env_bake_cache=false", CHILD_ARG]
	var code: int = OS.execute(OS.get_executable_path(), args, out, true)
	for line in "".join(out).split("\n"):
		if line.contains("[child]"): print("  " + line.strip_edges())
	_check(code == 0, "pinned child run passed (exit %d)" % code)
	_check(_settings_mtime() == _mtime, "pinned child run wrote no user://settings.cfg (mtime unchanged)")

func _child_tick() -> void:
	match _step:
		0:
			var s := _settings()
			var policy = load("res://scripts/runtime_policy.gd")
			_check(policy.pin_settings, "RuntimePolicy.pin_settings is on with --pin-settings")
			_check(s.get_value("gameplay.aim_speed") == 1, "--set=gameplay.aim_speed=1 reads 1 (got %s)" % str(s.get_value("gameplay.aim_speed")))
			_check(s.get_value("gameplay.match_format") == 0, "--set=gameplay.match_format=9 (out of range) reads 0")
			_check(s.get_value("gameplay.aim_focus_seconds") == s.DEFAULTS["gameplay.aim_focus_seconds"], "unpinned gameplay key reads its default, not the saved file")
			_perf_child_checks(s)
			# Only when the pin is confirmed: a set_value here must stay in memory.
			if s._pinned():
				s.set_value("gameplay.aim_speed", 2)
				_check(s.get_value("gameplay.aim_speed") == 1, "pinned value wins over a change made during the run")
			_step = 1; _wait = 0.2
		1:
			_check(_settings_mtime() == _mtime, "no save after set_value under --pin-settings")
			quit(1 if _fails > 0 else 0)
			_step = 2

## Perf switches under --pin-settings: a saved perf key (put into the in-memory config only,
## never saved) is not applied, and a --set=perf.<name>= pin is. Default of both is true.
const PERF_SAVED := "crowd_offscreen_skip"   # saved false: must stay at its default (true)
const PERF_PINNED := "env_bake_cache"        # --set=perf.env_bake_cache=false: must read false
func _perf_child_checks(s: Node) -> void:
	var config: ConfigFile = s.get("_config")
	config.set_value("perf", PERF_SAVED, false)
	s._load_perf_toggles()
	_check(PerfToggles.get_toggle(PERF_SAVED) == true, "saved perf.%s=false not applied under --pin-settings" % PERF_SAVED)
	_check(PerfToggles.get_toggle(PERF_PINNED) == false, "--set=perf.%s=false pin applied under --pin-settings" % PERF_PINNED)
	config.erase_section_key("perf", PERF_SAVED)

func _controls(node: Node, cls: String, out: Array) -> Array:
	for c in node.get_children():
		if c.is_class(cls) and c.is_visible_in_tree(): out.append(c)
		_controls(c, cls, out)
	return out

func _ratio() -> float:
	return float(root.size.x) / _panel._panel.get_viewport().get_visible_rect().size.x   # canvas units -> points (window sized in points)

func _layout_check(tag: String) -> void:
	var p := _panel
	var gameplay: ScrollContainer = p._tabs.get_node("Gameplay")
	var view: Rect2 = p._panel.get_viewport().get_visible_rect()
	var safe: Rect2 = load("res://scripts/ui/mobile_layout.gd").safe_rect(p._panel.get_viewport())
	var ratio := _ratio()
	_check(gameplay.is_visible_in_tree(), "%s Gameplay tab open" % tag)
	_check(view.encloses(p._panel.get_global_rect()) and safe.grow(1).encloses(p._panel.get_global_rect()), "%s panel inside viewport and safe area" % tag)
	var words: Dictionary = p.S2_WORDS
	var note: Label = gameplay.find_child("S2Note", true, false)
	_check(note != null and note.text == words.note, "%s aim / format note present" % tag)
	if note != null: _check(note.get_theme_font_size("font_size") * ratio >= 14.0 - 0.01, "%s note text %.1f pt" % [tag, note.get_theme_font_size("font_size") * ratio])
	# Order: format right after AI Difficulty; aim speed right above the aim window slider.
	var order: Array = []
	for c in gameplay.get_child(0).get_children():
		var named: Node = c.find_child("gameplay_*", true, false)
		if named != null: order.append(str(named.name))
	var di: int = order.find("gameplay_difficulty")
	_check(di >= 0 and order.find("gameplay_match_format") == di + 1, "%s Game format right after AI Difficulty" % tag)
	var ai: int = order.find("gameplay_aim_speed")
	_check(ai >= 0 and order.find("gameplay_aim_focus_seconds") == ai + 1, "%s Aim speed right above the aim window slider" % tag)
	print("  %s ratio %.3f, view %s" % [tag, ratio, view.size])

func _row_check(tag: String, key: String) -> void:
	var p := _panel
	var gameplay: ScrollContainer = p._tabs.get_node("Gameplay")
	var view: Rect2 = p._panel.get_viewport().get_visible_rect()
	var ratio := _ratio()
	var opt: OptionButton = gameplay.find_child(key.replace(".", "_"), true, false)
	_check(opt != null, "%s %s row exists in Settings > Gameplay" % [tag, key])
	if opt == null: return
	var names: Array = p.S2_WORDS.format_options if key == "gameplay.match_format" else p.S2_WORDS.aim_options
	var listed: Array = []
	for i in opt.item_count: listed.append(opt.get_item_text(i))
	_check(listed == names, "%s %s lists %s" % [tag, key, str(listed)])
	_check(opt.selected == 0, "%s %s shows option 0 (%s)" % [tag, key, opt.get_item_text(maxi(opt.selected, 0))])
	var row: Control = opt.get_parent()
	var r: Rect2 = row.get_global_rect()
	_check(view.encloses(r) and gameplay.get_global_rect().grow(1).encloses(opt.get_global_rect()), "%s %s row inside the viewport and scroller (%s)" % [tag, key, r])
	_check(opt.size.y * ratio >= 44.0 - 0.01, "%s %s option button %.0f units = %.1f pt tall" % [tag, key, opt.size.y, opt.size.y * ratio])
	for c in [opt] + _controls(row, "Label", []):
		var px: int = c.get_theme_font_size("font_size")
		_check(px * ratio >= 14.0 - 0.01, "%s %s '%s' text %.1f pt" % [tag, key, str(c.text).left(24), px * ratio])

func _cleanup() -> void:
	var dir := ProjectSettings.globalize_path(TEST_ROOT)
	if DirAccess.dir_exists_absolute(dir): OS.move_to_trash(dir)
