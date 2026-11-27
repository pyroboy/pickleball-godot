extends SceneTree
## Headless main-menu check (Beta 1 rows and first launch). Loads scenes/title.tscn with the
## profile in user://s1_tests/title/ (deleted afterwards) and RuntimePolicy.beta_build set
## directly, at 720x1280 and a 375x667 pt phone:
## - every visible button inside the viewport (or reachable in the scroller), >= 44 pt, caption
##   fits in the pixel font; body labels >= 14 pt; paired rows have equal widths;
## - BETA tag, founder note and Send report only in beta; Pose Studio only when not beta;
##   the version line is BuildInfo.label() (+ " beta");
## - first launch: the question shows on a fresh profile, one tap records it in profile.json and
##   play_log.jsonl, then the lesson offer (three choices); "I know the controls" goes on to Name
##   and look; Back there saves nothing and goes on to the play-record question (both sizes),
##   whose "No thanks" closes it (asked, off); the next launch asks the name again, and Continue
##   with a name closes it; nothing shows again; Back on the question = skipped; after "Start the
##   lesson" the name and record steps are still due (the title reopens it after the match);
## - Send report opens an overlay that _on_close() removes; Open play (under PLAY DOUBLES, with
##   its note) opens the court board overlay, which _on_close() removes;
## - Stage 3 top bar row (s3-home): the player card as the first visible row above the title art,
##   >= 44 pt, no Settings in the bar (the menu has its own), PLAY DOUBLES fully visible without
##   scrolling; the card opens You in _overlay, which _on_close() removes. The court home switch
##   is pinned off for the session (Settings.set_session_override), so this is today's menu;
## - start_match("lesson") sets the controls_lesson meta and disables every button, then
##   request_loading_back drains the threaded load and quits (exit 0 only when all passed).
## - Stage 4 (s4-home-wiring), court home off: the menu has exactly today's rows (no tab bar, no
##   new rows), the Open play board has no tab bar, and _fail clears the shot_trial meta.
## Profile under user://swarm_test/s4-home-wiring/title/ (removed after).
## Run: godot --headless --path . --fixed-fps 60 -s tools/title_screen_test.gd -- --mobile-runtime

const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const BuildInfo = preload("res://scripts/build_info.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const FirstLaunch = preload("res://scripts/ui/first_launch.gd")
const YouScreen = preload("res://scripts/ui/you_screen.gd")
const PlayerName = preload("res://scripts/progress/player_name.gd")
const Analytics = preload("res://scripts/save/analytics.gd")
const TITLE := "res://scenes/title.tscn"
const TEST_ROOT := "user://swarm_test/s4-home-wiring/title/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667)]

var _title: Node
var _step := 0
var _wait := 0.0
var _fails := 0
var _checks := 0
var _size_i := 0
var _home_pinned := false

class Driver extends Node:
	var bench
	func _process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	_remove_dir(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	RuntimePolicy.beta_build = true
	var settings: Node = root.get_node_or_null("Settings")
	if settings != null: settings.set_session_override("interface.court_home", false)
	_home_pinned = settings != null
	root.size = SIZES[0]
	var d := Driver.new()
	d.bench = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)
	_open_title()

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _open_title() -> void:
	if is_instance_valid(_title):
		_title.queue_free()
	_title = (load(TITLE) as PackedScene).instantiate()
	root.add_child.call_deferred(_title)
	(func(): current_scene = _title).call_deferred()

func _remove_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path): return
	var dir := DirAccess.open(path)
	for f in dir.get_files(): dir.remove(f)
	for sub in dir.get_directories(): _remove_dir(path.path_join(sub) + "/")
	DirAccess.remove_absolute(path)

func _buttons(node: Node, out: Array) -> Array:
	for c in node.get_children():
		if c is Button and c.is_visible_in_tree(): out.append(c)
		_buttons(c, out)
	return out

func _labels(node: Node, out: Array) -> Array:
	for c in node.get_children():
		if c is Label and c.is_visible_in_tree() and c.text != "": out.append(c)
		_labels(c, out)
	return out

func _captions(node: Node) -> Array:
	var out: Array = []
	for b in _buttons(node, []): out.append(b.text)
	return out

## Canvas units -> points: the window is sized in points in this test.
func _pt_ratio(node: Node) -> float:
	return float(root.size.x) / node.get_viewport().get_visible_rect().size.x

func _fit_checks(tag: String, node: Node, area: Rect2, needs_scroll: bool, ratio: float) -> void:
	var pixel := UiTheme.pixel_font()
	for b in _buttons(node, []):
		var r: Rect2 = b.get_global_rect()
		if not needs_scroll:
			_check(area.grow(1).encloses(r), "%s '%s' inside the screen (%s)" % [tag, b.text, r])
		_check(b.size.y * ratio >= 44.0, "%s '%s' touch target %.1f pt" % [tag, b.text, b.size.y * ratio])
		var font: Font = b.get_theme_font("font")
		var fsize: int = b.get_theme_font_size("font_size")
		var text_w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var box: StyleBox = b.get_theme_stylebox("normal")
		var room: float = b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
		_check(font == pixel, "%s '%s' uses the pixel font" % [tag, b.text])
		_check(text_w <= room + 0.5, "%s '%s' caption fits (%.0f of %.0f)" % [tag, b.text, text_w, room])
	for l in _labels(node, []):
		var px: int = l.get_theme_font_size("font_size")
		_check(px * ratio >= 14.0 - 0.01, "%s label '%s' %.1f pt" % [tag, l.text.left(24), px * ratio])
		if not needs_scroll:
			_check(area.grow(1).encloses(l.get_global_rect()), "%s label '%s' inside the screen" % [tag, l.text.left(24)])

func _title_layout(tag: String) -> void:
	var t = _title
	var view: Rect2 = t.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(t.get_viewport())
	var ratio := _pt_ratio(t)
	_check(view.encloses(t._panel.get_global_rect()) and safe.grow(1).encloses(t._panel.get_global_rect()), "%s panel inside viewport and safe area" % tag)
	var needs_scroll: bool = t._content.get_combined_minimum_size().y > t._scroll.size.y + 0.5
	_fit_checks(tag, t._content, t._scroll.get_global_rect(), needs_scroll, ratio)
	for row in [t._mode_row, t._tool_row]:
		var kids: Array = _buttons(row, [])
		_check(kids.size() == 2 and absf(kids[0].size.x - kids[1].size.x) < 1.0 and absf(kids[0].global_position.y - kids[1].global_position.y) < 0.5,
			"%s %s side by side, equal widths" % [tag, _captions(row)])
	print("  %s buttons: %s  scroll=%s  ratio=%.3f" % [tag, _captions(t._content), needs_scroll, ratio])
	_top_bar_row(tag)

## The top bar row: first visible row of the menu, above the title art; the player card only.
func _top_bar_row(tag: String) -> void:
	var t = _title
	var bar: Control = t._top_bar
	_check(bar != null and bar.is_visible_in_tree(), "%s top bar shown" % tag)
	if bar == null: return
	var visible_kids: Array = t._content.get_children().filter(func(c): return c is Control and c.visible)
	_check(visible_kids.size() > 1 and visible_kids[0] == bar and visible_kids[1] == t._logo_panel, "%s top bar is the row above the title art" % tag)
	var card: Button = bar.get_node("Row/PlayerCard")
	var settings_b: Button = bar.get_node("Row/Settings")
	_check(card.is_visible_in_tree() and card.size.y * _pt_ratio(t) >= 44.0, "%s player card %.1f pt" % [tag, card.size.y * _pt_ratio(t)])
	_check(not settings_b.is_visible_in_tree(), "%s no Settings in the menu's bar (the menu row has it)" % tag)
	_check(card.size.x <= t._content.size.x + 0.5, "%s player card inside the column" % tag)
	var view: Rect2 = t._scroll.get_global_rect()
	_check(t._scroll.scroll_vertical == 0 and view.grow(1).encloses(card.get_global_rect()) and view.grow(1).encloses(t._play.get_global_rect()), "%s player card and PLAY DOUBLES visible without scrolling" % tag)

func _overlay_layout(tag: String) -> void:
	var o = _title._overlay
	var view: Rect2 = _title.get_viewport().get_visible_rect()
	var panel: Rect2 = o._panel.get_global_rect()
	_check(view.encloses(panel), "%s overlay panel inside viewport (%s)" % [tag, panel])
	_fit_checks(tag, o._panel, view, false, _pt_ratio(_title))

func _beta_rows(tag: String, beta: bool) -> void:
	var t = _title
	var caps: Array = _captions(t._content)
	_check(("Send report" in caps) == beta, "%s Send report %s" % [tag, "shown" if beta else "hidden"])
	_check(("Pose Studio" in caps) == (not beta), "%s Pose Studio %s" % [tag, "hidden" if beta else "shown"])
	var tag_ok: bool = t._beta_tag != null and t._beta_tag.is_visible_in_tree() and t._beta_label.text == "BETA"
	_check(tag_ok == beta, "%s BETA tag %s" % [tag, "shown" if beta else "absent"])
	var founder_ok: bool = t._founder != null and t._founder.is_visible_in_tree() and "Send report" in t._founder.text
	_check(founder_ok == beta, "%s founder note %s" % [tag, "shown" if beta else "absent"])
	var want: String = BuildInfo.label() + (" beta" if beta else "")
	_check(t._version.is_visible_in_tree() and t._version.text == want, "%s version line '%s'" % [tag, t._version.text])
	for want_cap in ["PLAY DOUBLES", "Open play", "Singles", "Practice", "Controls lesson", "Settings"]:
		_check(want_cap in caps, "%s has %s" % [tag, want_cap])
	# Stage 4 with court home off: exactly today's rows (the player card's empty caption first).
	var today: Array = ["", "PLAY DOUBLES", "Open play", "Singles", "Practice", "Controls lesson", "Settings", "Send report" if beta else "Pose Studio"]
	_check(caps == today, "%s exactly today's rows %s" % [tag, caps])
	_check(t.find_child("TabBar", true, false) == null, "%s no tab bar on the menu" % tag)
	_check(t._play_note.text.contains("You + AI partner vs 2 AI") and t._play_note.text.contains("slow-motion aiming"), "%s PLAY DOUBLES lines" % tag)
	# Open play (Stage 2): one full-width row under PLAY DOUBLES and its note, with its own note.
	var kids: Array = t._content.get_children()
	var at: int = kids.find(t._play)
	_check(at >= 0 and at + 3 < kids.size() and kids[at + 1] == t._play_note and kids[at + 2] == t._open_play and kids[at + 3] == t._open_play_note, "%s Open play row under PLAY DOUBLES" % tag)
	_check(t._open_play_note.is_visible_in_tree() and t._open_play_note.text == "Six AI regulars · partner drawn · games to 7", "%s Open play note" % tag)
	_check(absf(t._open_play.size.x - t._play.size.x) < 1.0, "%s Open play full width (%.0f vs %.0f)" % [tag, t._open_play.size.x, t._play.size.x])
	_check(t._buttons.has(t._open_play), "%s Open play in _buttons" % tag)

func _press(node: Node, caption: String) -> bool:
	for b in _buttons(node, []):
		if b.text == caption:
			b.pressed.emit()
			return true
	_check(false, "button '%s' found" % caption)
	return false

## Read back from profile.json on disk (drop_cache forgets the cached copy).
func _cfg_value(key: String) -> Variant:
	PlayerProfile.drop_cache()
	return PlayerProfile.get_value(key, null)

func _heard_lines() -> Array:
	var out: Array = []
	for e in PlayerProfile.read_play_log():
		if str(e.get("event", "")) == "heard_from": out.append(e)
	return out

func _overlay_is(script: Script) -> bool:
	var o = _title._overlay
	return is_instance_valid(o) and o.get_script() == script

func _tick(delta: float) -> void:
	if Time.get_ticks_msec() > 150000:   # wall clock: --fixed-fps frames run faster than real time
		print("TIMEOUT at step %d %s" % [_step, _title._loading_close_report if is_instance_valid(_title) else {}])
		quit(1)
		return
	if _wait > 0: _wait -= delta; return
	match _step:
		0:
			_wait = 0.4
		1:
			# Beta, fresh profile: the question is up.
			_check(_overlay_is(FirstLaunch) and _title._overlay._step == "question", "fresh profile: first-launch question shows")
			var caps: Array = _captions(_title._overlay._panel)
			_check(caps == ["A friend", "A club or group chat", "A creator", "A social video", "Other", "Skip"], "question answers %s" % [caps])
			_check(_title._overlay._heading.text == "Where did you hear about Pixel Pickleball?", "question wording")
			_title.start_match("singles")
			_check(not _title._loading, "the menu does not start a match behind the question")
			_size_i = 0
		2:
			root.size = SIZES[_size_i]; _wait = 0.3
		3:
			_overlay_layout("question %s" % [SIZES[_size_i]])
			_size_i += 1
			if _size_i < SIZES.size(): _step = 2; return
			root.size = SIZES[0]; _wait = 0.2
		4:
			_press(_title._overlay._panel, "A club or group chat"); _wait = 0.2
		5:
			_check(str(_cfg_value("heard_from")) == "club", "answer saved in profile.json (%s)" % [_cfg_value("heard_from")])
			var lines := _heard_lines()
			_check(lines.size() == 1 and str(lines[0].get("answer")) == "club", "one heard_from line in play_log.jsonl (%s)" % [lines])
			_check(_overlay_is(FirstLaunch) and _title._overlay._step == "lesson", "lesson offer follows the answer")
			if _overlay_is(FirstLaunch):
				_check(_title._overlay._heading.text == "New here? Learn the controls in a short first match.", "lesson offer wording")
				_check(_captions(_title._overlay._panel) == ["Start the lesson", "I already play pickleball", "I know the controls"], "lesson offer buttons %s" % [_captions(_title._overlay._panel)])
			_size_i = 0
		6:
			root.size = SIZES[_size_i]; _wait = 0.3
		7:
			_overlay_layout("lesson offer %s" % [SIZES[_size_i]])
			_size_i += 1
			if _size_i < SIZES.size(): _step = 6; return
			root.size = SIZES[0]; _wait = 0.2
		8:
			_press(_title._overlay._panel, "I know the controls"); _wait = 0.2
		9:
			_check(_overlay_is(FirstLaunch) and _title._overlay._step == "name", "I know the controls goes on to Name and look")
			_check(_cfg_value("lesson_offer_seen") == true, "lesson_offer_seen saved")
			_check(_cfg_value("knows_rules") == null, "I know the controls does not set knows_rules")
			_check(not _title._loading, "no match started")
			if _overlay_is(FirstLaunch):
				var nl = _title._overlay._name_look
				_check(is_instance_valid(nl) and nl.is_visible_in_tree() and not _title._overlay._panel.visible, "Name and look shows (the step panel hides)")
			root.get_node("PauseController")._handle_back_request()
			_wait = 0.2; _step = 30
			return
		30:
			_check(not PlayerName.has_name(), "Back on Name and look saves no name")
			_check(_overlay_is(FirstLaunch) and _title._overlay._step == "record", "Back on Name and look goes on to the record question")
			if _overlay_is(FirstLaunch):
				_check(_title._overlay._heading.text == "Keep a play record?", "record question wording")
				_check(_captions(_title._overlay._panel) == ["Keep a record", "No thanks"], "record buttons %s" % [_captions(_title._overlay._panel)])
				var body: Array = _labels(_title._overlay._panel, []).map(func(l): return l.text)
				_check(body.has("It stays on this phone and is sent only if you press Send report. See or delete it in Settings."), "record body wording")
			_size_i = 0; _step = 31
			return
		31:
			root.size = SIZES[_size_i]; _wait = 0.3; _step = 32
			return
		32:
			_overlay_layout("record question %s" % [SIZES[_size_i]])
			_size_i += 1
			if _size_i < SIZES.size(): _step = 31; return
			root.size = SIZES[0]; _wait = 0.2; _step = 33
			return
		33:
			_press(_title._overlay._panel, "No thanks"); _wait = 0.2; _step = 34
			return
		34:
			_check(_title._overlay == null, "No thanks closes the overlay")
			PlayerProfile.drop_cache()
			_check(Analytics.asked() and not Analytics.enabled(), "No thanks: asked, record off")
			_check(FirstLaunch.should_show(), "the name is still due (asked again next launch)")
			_size_i = 0; _step = 10
			return
		10:
			root.size = SIZES[_size_i]; _wait = 0.3
		11:
			var tag := "beta %s" % [SIZES[_size_i]]
			_title_layout(tag)
			_beta_rows(tag, true)
			_size_i += 1
			if _size_i < SIZES.size(): _step = 10; return
			root.size = SIZES[0]; _wait = 0.2
		12:
			_press(_title._content, "Send report"); _wait = 0.2
		13:
			_check(_overlay_is(load("res://scripts/ui/beta_report.gd")), "Send report opens the report overlay")
			_check(_title._overlay != null and _title._overlay.get_parent() == _title, "report overlay sits on the title")
			if _title._overlay != null: _title._overlay._on_close()
			_wait = 0.2
		14:
			_check(_title._overlay == null and _title.get_children().filter(func(c): return c.get_script() == load("res://scripts/ui/beta_report.gd")).is_empty(), "_on_close() removes the report overlay")
			# Open play opens the court board in _overlay; _on_close() (Back) removes it.
			_press(_title._content, "Open play")
			_check(_title._overlay != null and _title._overlay.get_script() == load("res://scripts/ui/court_board.gd"), "Open play opens the court board overlay")
			if _title._overlay != null:
				_check(_title._overlay.find_child("TabBar", true, false) == null and not bool(_title._overlay.options.get("tab_bar", true)), "court home off: the Open play board has no tab bar")
			if _title._overlay != null: _title._overlay._on_close()
			_check(_title._overlay == null and not _title._loading, "_on_close() closes the court board, no load")
			# The player card opens You in _overlay; _on_close() (Back) removes it.
			_check(_home_pinned, "court home pinned off for the session")
			_title._top_bar.get_node("Row/PlayerCard").pressed.emit()
			_check(_overlay_is(YouScreen) and _title._overlay.get_parent() == _title, "player card opens You in the title's _overlay")
			if _title._overlay != null: _title._overlay._on_close()
			_check(_title._overlay == null, "_on_close() closes You")
			# _fail clears the lesson meta and re-enables the menu.
			set_meta("controls_lesson", true)
			_title._fail("test")
			_check(not has_meta("controls_lesson"), "_fail clears the controls_lesson meta")
			set_meta("shot_trial", {"key": "ROLL_DINK", "mode": "trial", "speed": 1.0})
			_title._fail("test")
			_check(not has_meta("shot_trial"), "_fail clears the shot_trial meta")
			_check(_title._buttons.all(func(b): return not b.disabled), "_fail re-enables every button")
			# Second session, same profile: nothing shows again.
			_open_title(); _wait = 0.4
		15:
			# The name skipped last time: only Name and look shows; Continue with a name closes it.
			_check(_overlay_is(FirstLaunch) and _title._overlay._step == "name", "next launch: only Name and look (skipped before)")
			if _overlay_is(FirstLaunch) and is_instance_valid(_title._overlay._name_look):
				var nl = _title._overlay._name_look
				nl.set_name_text("Tester")
				nl._continue.pressed.emit()
			_wait = 0.3; _step = 40
			return
		40:
			_check(_title._overlay == null, "Continue with a name closes first launch (nothing else due)")
			_check(PlayerName.saved() == "Tester", "name saved (%s)" % PlayerName.saved())
			_check(not FirstLaunch.should_show(), "first launch done for this profile")
			_open_title(); _wait = 0.4; _step = 41
			return
		41:
			_check(_title._overlay == null, "answered profile: no question, no lesson offer, no name, no record")
			_check(_heard_lines().size() == 1, "still one heard_from line")
			# Not beta (developer phone build): Pose Studio, no beta rows.
			RuntimePolicy.beta_build = false
			_open_title(); _wait = 0.4; _size_i = 0
			_step = 16
			return
		16:
			root.size = SIZES[_size_i]; _wait = 0.3
		17:
			var tag := "not beta %s" % [SIZES[_size_i]]
			_title_layout(tag)
			_beta_rows(tag, false)
			_size_i += 1
			if _size_i < SIZES.size(): _step = 16; return
			root.size = SIZES[0]; _wait = 0.2
		18:
			# Fresh profile again: Back on the question logs "skipped" and closes.
			RuntimePolicy.beta_build = true
			_remove_dir(TEST_ROOT)
			_open_title(); _wait = 0.4
		19:
			_check(_overlay_is(FirstLaunch) and _title._overlay._step == "question", "fresh profile again: question shows")
			root.get_node("PauseController")._handle_back_request(); _wait = 0.2
		20:
			_check(_title._overlay == null, "Back closes the question")
			_check(str(_cfg_value("heard_from")) == "skipped", "Back logs skipped (%s)" % [_cfg_value("heard_from")])
			var lines := _heard_lines()
			_check(lines.size() == 1 and str(lines[0].get("answer")) == "skipped", "skipped line in play_log.jsonl")
			_open_title(); _wait = 0.4
		21:
			_check(_overlay_is(FirstLaunch) and _title._overlay._step == "lesson", "next launch: only the lesson offer")
			_press(_title._overlay._panel, "Start the lesson"); _wait = 0.1
		22:
			_check(_title._overlay == null, "Start the lesson closes the overlay")
			_check(_cfg_value("lesson_offer_seen") == true, "the offer counts as seen")
			_check(bool(get_meta("controls_lesson", false)), "lesson sets the controls_lesson meta")
			_check(get_meta("local_doubles", true) == false, "lesson loads like singles")
			_check(_title._loading and _title._buttons.all(func(b): return b.disabled), "loading disables every button")
			_check(FirstLaunch.should_show() and not PlayerName.has_name() and not Analytics.asked(), "after the lesson: name and record still due (the title reopens first launch)")
			_remove_dir(TEST_ROOT)
			_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test profile removed")
			DirAccess.remove_absolute("user://swarm_test/s4-home-wiring/")   # only when no other test folder is left
			DirAccess.remove_absolute("user://swarm_test/")
			# Stop the threaded load cleanly: the title drains it, then quits (exit 0).
			_check(_title.request_loading_back(), "request_loading_back accepted")
			print("TITLE SCREEN  %d checks, %d failed" % [_checks, _fails])
			_step = 99
			return
		99:
			# On a failure, exit 1 once the load is drained (before the title's own quit).
			if _fails > 0 and str(_title._loading_close_report.get("phase", "")) == "release_completed_coroutines":
				quit(1)
			return
	_step += 1
