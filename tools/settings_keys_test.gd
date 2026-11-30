extends SceneTree
## Stage 2 settings check (docs/GAME_INTERFACE_UPDATE.md): gameplay.aim_speed and
## gameplay.match_format default to 2 (Short window, Rally to 7: docs/FUN_PLAN.md B4.1) and
## read as 0 for any bad value; a --pin-settings run
## reads its --set= pins and writes no settings file; the Settings > Gameplay tab shows both
## rows inside the viewport at 720x1280 and on a 375x667 pt phone (option buttons >= 44 pt,
## text >= 14 pt). Never saves: bad values go into the in-memory config only and are removed.
## Run: godot --headless --path . -s tools/settings_keys_test.gd -- --mobile-runtime
##   (it starts itself again with --pin-settings --set=... as a child process)

const KEYS := ["gameplay.aim_speed", "gameplay.match_format"]
## The new-player defaults (docs/FUN_PLAN.md B4.1); pinned runs keep 0.
const DEFAULT_OF := {"gameplay.aim_speed": 2, "gameplay.match_format": 2}
## Stage 3 (s3-match-core): new keys, session overrides and the disabled-row note.
const S3_ROW_KEYS := ["gameplay.aim_speed", "gameplay.match_format", "gameplay.assist_level"]
const S3_BOOL_KEYS := ["gameplay.ai_skill_per_player", "gameplay.touch_stamp_fix", "interface.court_home"]
const S3_OVERRIDE_KEY := "gameplay.aim_speed"
## Stage 4 (s4-foundation): the shot locks switch, default off.
const S4_BOOL_KEY := "gameplay.shot_locks"
## Stage 5 (s5-foundation): left-handed controls (bool, gameplay so benches pin it) and team colours (2 choices).
const S5_BOOL_KEY := "gameplay.left_handed"
const S5_INT_KEY := "video.team_colours"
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
			_s3_value_checks()
			_s5_value_checks()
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
			if _key_i < S3_ROW_KEYS.size():
				var gameplay: ScrollContainer = _panel._tabs.get_node("Gameplay")
				var opt: Control = gameplay.find_child(S3_ROW_KEYS[_key_i].replace(".", "_"), true, false)
				if opt != null: gameplay.ensure_control_visible(opt)
				_step = 5; _wait = 0.15
			else:
				_step = 10
		5:
			_row_check(_tag(), S3_ROW_KEYS[_key_i])
			_key_i += 1
			_step = 4
		10:
			# The Beta debug tab's three test switches.
			_panel._tabs.current_tab = _panel._tabs.get_node("Beta debug").get_index()
			_step = 11; _wait = 0.2
		11:
			_beta_check(_tag())
			# A session override (the Rated court) set while the panel is open.
			_panel._tabs.current_tab = _panel._tabs.get_node("Gameplay").get_index()
			_settings().set_session_override(S3_OVERRIDE_KEY, 2)
			_step = 16; _wait = 0.2
		16:
			_scroll_to_note()
			_step = 12; _wait = 0.2
		12:
			_override_row_check(_tag(), true, 2)
			_settings().clear_session_override(S3_OVERRIDE_KEY)
			_step = 13; _wait = 0.1
		13:
			_override_row_check(_tag(), false, int(DEFAULT_OF[S3_OVERRIDE_KEY]))
			_panel.queue_free(); _panel = null
			# A panel built while the override is already in effect.
			_settings().set_session_override(S3_OVERRIDE_KEY, 1)
			_panel = load("res://scripts/ui/settings_panel.gd").new()
			root.add_child(_panel)
			_step = 14; _wait = 0.3
		14:
			_panel._tabs.current_tab = _panel._tabs.get_node("Gameplay").get_index()
			_step = 17; _wait = 0.2
		17:
			_scroll_to_note()
			_step = 15; _wait = 0.2
		15:
			_override_row_check(_tag() + " (built with override)", true, 1)
			_settings().clear_session_overrides()
			_panel.queue_free(); _panel = null
			_size_i += 1
			_step = 1 if _size_i < SIZES.size() else 6
			_wait = 0.1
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
		_check(s.DEFAULTS.has(key) and s.DEFAULTS[key] == DEFAULT_OF[key], "%s in DEFAULTS as %d" % [key, DEFAULT_OF[key]])
		var name: String = key.split(".")[1]
		var had: bool = config.has_section_key("gameplay", name)
		var saved: Variant = config.get_value("gameplay", name) if had else null
		if had: config.erase_section_key("gameplay", name)
		var v: Variant = s.get_value(key)
		_check(typeof(v) == TYPE_INT and v == DEFAULT_OF[key], "%s reads %d by default (got %s)" % [key, DEFAULT_OF[key], str(v)])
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
		"--mobile-runtime", "--pin-settings", "--set=gameplay.aim_speed=1", "--set=gameplay.match_format=9", "--set=perf.env_bake_cache=false", "--set=gameplay.shot_locks=true", "--set=gameplay.left_handed=true", CHILD_ARG]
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
			_check(s.get_value(S4_BOOL_KEY) == true, "--set=%s=true pins it on (got %s)" % [S4_BOOL_KEY, str(s.get_value(S4_BOOL_KEY))])
			_check(s.get_value(S5_BOOL_KEY) == true, "--set=%s=true pins it on (got %s)" % [S5_BOOL_KEY, str(s.get_value(S5_BOOL_KEY))])
			_perf_child_checks(s)
			# Only when the pin is confirmed: a set_value here must stay in memory.
			if s._pinned():
				s.set_value("gameplay.aim_speed", 2)
				_check(s.get_value("gameplay.aim_speed") == 1, "pinned value wins over a change made during the run")
				s.set_session_override("gameplay.aim_speed", 2)
				_check(s.get_value("gameplay.aim_speed") == 2, "a session override wins over a --set pin")
				s.clear_session_override("gameplay.aim_speed")
				_check(s.get_value("gameplay.aim_speed") == 1, "clearing it returns to the pin")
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
	var names: Array = p.S2_WORDS.format_options if key == "gameplay.match_format" else (p.S3_WORDS.assist_options if key == "gameplay.assist_level" else p.S2_WORDS.aim_options)
	var listed: Array = []
	for i in opt.item_count: listed.append(opt.get_item_text(i))
	_check(listed == names, "%s %s lists %s" % [tag, key, str(listed)])
	var want: int = int(DEFAULT_OF.get(key, 0))
	_check(opt.selected == want, "%s %s shows option %d (%s)" % [tag, key, want, opt.get_item_text(maxi(opt.selected, 0))])
	var row: Control = opt.get_parent()
	var r: Rect2 = row.get_global_rect()
	_check(view.encloses(r) and gameplay.get_global_rect().grow(1).encloses(opt.get_global_rect()), "%s %s row inside the viewport and scroller (%s)" % [tag, key, r])
	_check(opt.size.y * ratio >= 44.0 - 0.01, "%s %s option button %.0f units = %.1f pt tall" % [tag, key, opt.size.y, opt.size.y * ratio])
	for c in [opt] + _controls(row, "Label", []):
		var px: int = c.get_theme_font_size("font_size")
		_check(px * ratio >= 14.0 - 0.01, "%s %s '%s' text %.1f pt" % [tag, key, str(c.text).left(24), px * ratio])

## Stage 3 keys: defaults, assist_level's four choices, bench-only level pins kept out of DEFAULTS,
## and session overrides (in memory only; INT_CHOICES sanitised; a change emits the value in effect).
func _s3_value_checks() -> void:
	var s := _settings()
	var config: ConfigFile = s.get("_config")
	for key in S3_BOOL_KEYS:
		_check(s.DEFAULTS.has(key) and s.DEFAULTS[key] == false, "%s in DEFAULTS as false" % key)
	_check(s.DEFAULTS.has(S4_BOOL_KEY) and typeof(s.DEFAULTS[S4_BOOL_KEY]) == TYPE_BOOL and s.DEFAULTS[S4_BOOL_KEY] == false, "%s in DEFAULTS as false" % S4_BOOL_KEY)
	var had4: bool = config.has_section_key("gameplay", "shot_locks")
	var saved4: Variant = config.get_value("gameplay", "shot_locks") if had4 else null
	for bad in [1, "yes", 0.5]:
		config.set_value("gameplay", "shot_locks", bad)
		_check(s.get_value(S4_BOOL_KEY) == false, "%s = %s (not a bool) reads false" % [S4_BOOL_KEY, var_to_str(bad)])
	config.set_value("gameplay", "shot_locks", true)
	var pinned_run: bool = s._pinned()
	_check(s.get_value(S4_BOOL_KEY) == (false if pinned_run else true), "%s saved true reads %s (pinned run: %s)" % [S4_BOOL_KEY, str(not pinned_run), str(pinned_run)])
	config.erase_section_key("gameplay", "shot_locks")
	if had4: config.set_value("gameplay", "shot_locks", saved4)
	_check(s.DEFAULTS.has("gameplay.assist_level") and s.DEFAULTS["gameplay.assist_level"] == 0 and int(s.INT_CHOICES.get("gameplay.assist_level", 0)) == 4, "gameplay.assist_level in DEFAULTS as 0, 4 choices")
	for n in 4:
		_check(not s.DEFAULTS.has("gameplay.ai_level_%d" % n), "gameplay.ai_level_%d is not in DEFAULTS (bench pin only)" % n)
	var had: bool = config.has_section_key("gameplay", "assist_level")
	var saved: Variant = config.get_value("gameplay", "assist_level") if had else null
	for bad in [4, -1, "x", 1.5, true]:
		config.set_value("gameplay", "assist_level", bad)
		_check(s.get_value("gameplay.assist_level") == 0, "gameplay.assist_level = %s reads 0" % var_to_str(bad))
	for good in [0, 1, 2, 3]:
		config.set_value("gameplay", "assist_level", good)
		_check(s.get_value("gameplay.assist_level") == good, "gameplay.assist_level = %d reads %d" % [good, good])
	config.erase_section_key("gameplay", "assist_level")
	if had: config.set_value("gameplay", "assist_level", saved)
	var seen: Array = []
	var cb := func(k: String, v: Variant) -> void: seen.append([k, v])
	s.settings_changed.connect(cb)
	var before: Variant = s.get_value("gameplay.match_format")
	s.set_session_override("gameplay.match_format", 2)
	_check(s.get_value("gameplay.match_format") == 2 and s.has_session_override("gameplay.match_format") and s.session_override("gameplay.match_format") == 2, "override wins in get_value")
	_check(seen.size() == 1 and seen[0] == ["gameplay.match_format", 2], "set_session_override emits settings_changed(key, 2)")
	s.set_session_override("gameplay.match_format", 7)
	_check(s.get_value("gameplay.match_format") == 0, "an out-of-range override is sanitised (reads 0)")
	_check(not config.has_section_key("gameplay", "match_format") or config.get_value("gameplay", "match_format") != 7, "an override never enters the ConfigFile")
	s.clear_session_override("gameplay.match_format")
	_check(s.get_value("gameplay.match_format") == before and not s.has_session_override("gameplay.match_format") and s.session_override("gameplay.match_format") == null, "clear_session_override restores the value")
	_check(seen.size() == 3 and seen[2][1] == before, "clearing emits the restored value")
	s.clear_session_override("gameplay.match_format")
	_check(seen.size() == 3, "clearing a key with no override emits nothing")
	s.settings_changed.disconnect(cb)

## Stage 5 keys: defaults, INT_CHOICES, bad values (in the in-memory config only, then erased).
func _s5_value_checks() -> void:
	var s := _settings()
	var config: ConfigFile = s.get("_config")
	_check(s.DEFAULTS.has(S5_BOOL_KEY) and typeof(s.DEFAULTS[S5_BOOL_KEY]) == TYPE_BOOL and s.DEFAULTS[S5_BOOL_KEY] == false, "%s in DEFAULTS as false" % S5_BOOL_KEY)
	_check(s.DEFAULTS.has(S5_INT_KEY) and typeof(s.DEFAULTS[S5_INT_KEY]) == TYPE_INT and s.DEFAULTS[S5_INT_KEY] == 0, "%s in DEFAULTS as 0" % S5_INT_KEY)
	_check(int(s.INT_CHOICES.get(S5_INT_KEY, 0)) == 2, "%s in INT_CHOICES with 2 choices" % S5_INT_KEY)
	_check(not s.INT_CHOICES.has(S5_BOOL_KEY), "%s is not an INT_CHOICES key" % S5_BOOL_KEY)
	var pinned_run: bool = s._pinned()
	var had: bool = config.has_section_key("gameplay", "left_handed")
	var saved: Variant = config.get_value("gameplay", "left_handed") if had else null
	if had: config.erase_section_key("gameplay", "left_handed")
	_check(s.get_value(S5_BOOL_KEY) == false, "%s reads false by default" % S5_BOOL_KEY)
	for bad in [1, "yes", 0.5]:
		config.set_value("gameplay", "left_handed", bad)
		_check(s.get_value(S5_BOOL_KEY) == false, "%s = %s (not a bool) reads false" % [S5_BOOL_KEY, var_to_str(bad)])
	config.set_value("gameplay", "left_handed", true)
	_check(s.get_value(S5_BOOL_KEY) == (false if pinned_run else true), "%s saved true reads %s (pinned run: %s)" % [S5_BOOL_KEY, str(not pinned_run), str(pinned_run)])
	config.erase_section_key("gameplay", "left_handed")
	if had: config.set_value("gameplay", "left_handed", saved)
	had = config.has_section_key("video", "team_colours")
	saved = config.get_value("video", "team_colours") if had else null
	if had: config.erase_section_key("video", "team_colours")
	var v: Variant = s.get_value(S5_INT_KEY)
	_check(typeof(v) == TYPE_INT and v == 0, "%s reads 0 by default (got %s)" % [S5_INT_KEY, str(v)])
	for bad in [2, -1, "x", 1.5, true]:
		config.set_value("video", "team_colours", bad)
		_check(s.get_value(S5_INT_KEY) == 0, "%s = %s reads 0" % [S5_INT_KEY, var_to_str(bad)])
	for good in [0, 1]:
		config.set_value("video", "team_colours", good)
		_check(s.get_value(S5_INT_KEY) == good, "%s = %d reads %d" % [S5_INT_KEY, good, good])
	config.erase_section_key("video", "team_colours")
	if had: config.set_value("video", "team_colours", saved)

func _beta_check(tag: String) -> void:
	var beta: ScrollContainer = _panel._tabs.get_node("Beta debug")
	var ratio := _ratio()
	var labels: Array = [_panel.S3_WORDS.split_label, _panel.S3_WORDS.touch_label, _panel.S3_WORDS.court_home_label]
	for i in S3_BOOL_KEYS.size():
		var key: String = S3_BOOL_KEYS[i]
		var cb: CheckButton = beta.find_child(key.replace(".", "_"), true, false)
		_check(cb != null, "%s Beta debug has %s" % [tag, key])
		if cb == null: continue
		var row: Control = cb.get_parent()
		var lbl: Label = row.get_child(0)
		_check(lbl.text == labels[i], "%s %s labelled '%s'" % [tag, key, lbl.text])
		_check(not cb.button_pressed, "%s %s shows off" % [tag, key])
		_check(lbl.get_theme_font_size("font_size") * ratio >= 14.0 - 0.01, "%s %s label %.1f pt" % [tag, key, lbl.get_theme_font_size("font_size") * ratio])
	var note: Label = beta.find_child("S3SwitchNote", true, false)
	_check(note != null and note.text == _panel.S3_WORDS.switch_note and note.get_theme_font_size("font_size") * ratio >= 14.0 - 0.01, "%s switch note present, >= 14 pt" % tag)
	var lock: CheckButton = beta.find_child(S4_BOOL_KEY.replace(".", "_"), true, false)
	_check(lock != null, "%s Beta debug has %s" % [tag, S4_BOOL_KEY])
	if lock != null:
		var lrow: Control = lock.get_parent()
		var llbl: Label = lrow.get_child(0)
		var court: CheckButton = beta.find_child("interface_court_home", true, false)
		_check(llbl.text == _panel.S4_WORDS.shot_locks_label and llbl.text == "Lock shots until unlocked (test)", "%s %s labelled '%s'" % [tag, S4_BOOL_KEY, llbl.text])
		_check(not lock.button_pressed, "%s %s shows off" % [tag, S4_BOOL_KEY])
		_check(court != null and lrow.get_index() == court.get_parent().get_index() + 1, "%s %s row right after the court home row" % [tag, S4_BOOL_KEY])
		_check(llbl.get_theme_font_size("font_size") * ratio >= 14.0 - 0.01 and lock.size.y * ratio >= 44.0 - 0.01, "%s %s label %.1f pt, switch %.1f pt tall" % [tag, S4_BOOL_KEY, llbl.get_theme_font_size("font_size") * ratio, lock.size.y * ratio])
	var note4: Label = beta.find_child("S4SwitchNote", true, false)
	_check(note4 != null and note4.text == _panel.S4_WORDS.switch_note and note4.get_theme_font_size("font_size") * ratio >= 14.0 - 0.01, "%s shot locks note present, >= 14 pt" % tag)
	var gameplay: ScrollContainer = _panel._tabs.get_node("Gameplay")
	var an: Label = gameplay.find_child("S3AssistNote", true, false)
	_check(an != null and an.text == _panel.S3_WORDS.assist_note and an.get_theme_font_size("font_size") * ratio >= 14.0 - 0.01, "%s timing help note present, >= 14 pt" % tag)

func _scroll_to_note() -> void:
	var gameplay: ScrollContainer = _panel._tabs.get_node("Gameplay")
	var note: Control = gameplay.find_child("OverrideNote_" + S3_OVERRIDE_KEY.replace(".", "_"), true, false)
	gameplay.ensure_control_visible(note if note != null else gameplay.find_child(S3_OVERRIDE_KEY.replace(".", "_"), true, false))

func _override_row_check(tag: String, on: bool, value: int) -> void:
	var gameplay: ScrollContainer = _panel._tabs.get_node("Gameplay")
	var opt: OptionButton = gameplay.find_child(S3_OVERRIDE_KEY.replace(".", "_"), true, false)
	var note: Label = gameplay.find_child("OverrideNote_" + S3_OVERRIDE_KEY.replace(".", "_"), true, false)
	var ratio := _ratio()
	_check(opt != null and opt.selected == value, "%s override %s: row shows %d (got %d)" % [tag, "on" if on else "off", value, opt.selected if opt != null else -1])
	_check(opt != null and opt.disabled == on, "%s override %s: row %s" % [tag, "on" if on else "off", "disabled" if on else "enabled"])
	if on:
		_check(note != null and note.is_visible_in_tree() and note.text == _panel.S3_WORDS.override_note and note.text == "Set by the Rated court", "%s note 'Set by the Rated court' shown" % tag)
		if note != null:
			_check(note.get_theme_font_size("font_size") * ratio >= 14.0 - 0.01, "%s note %.1f pt" % [tag, note.get_theme_font_size("font_size") * ratio])
			var view: Rect2 = _panel._panel.get_viewport().get_visible_rect()
			_check(view.encloses(note.get_global_rect()) and gameplay.get_global_rect().grow(1).encloses(note.get_global_rect()), "%s note inside the viewport and scroller (note %s, scroller %s)" % [tag, note.get_global_rect(), gameplay.get_global_rect()])
	else:
		_check(note == null or not note.visible, "%s note hidden once the override is cleared" % tag)

func _cleanup() -> void:
	var dir := ProjectSettings.globalize_path(TEST_ROOT)
	if DirAccess.dir_exists_absolute(dir): OS.move_to_trash(dir)
