extends SceneTree
## Stage 5 Settings screen check (s5-foundation): opens SettingsPanel at 720x1280 and on a
## 375x667 pt phone; finds Gameplay > "Left-handed controls" with its note, Video > "Team colours",
## and the About section at the end of the Gameplay tab (version, play record row, SEE, DELETE;
## support and privacy lines hidden while LaunchInfo leaves them ""). Every action inside the
## viewport, safe area and its scroller, targets >= 44 pt, body text >= 14 pt, button captions fit.
## Drives the record: toggle on, lines counted, SEE opens the plain-words view (newest first, Back
## docked at the bottom, ESC and Back close it and leave Settings open), DELETE twice removes the
## file, toggle off. Also prints the tab bar's room for a fifth "About" tab (the Decision).
## Files only under user://swarm_test/settings_s5/ (PlayerProfile.root), deleted at the end;
## user://settings.cfg is never written (checked).
## Run: godot --headless --path . --fixed-fps 60 -s tools/settings_s5_test.gd -- --mobile-runtime

const PlayerProfile = preload("res://scripts/player_profile.gd")
const Analytics = preload("res://scripts/save/analytics.gd")
const LaunchInfo = preload("res://scripts/launch_info.gd")
const BuildInfo = preload("res://scripts/build_info.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const TEST_ROOT := "user://swarm_test/settings_s5/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667)]

var _fails := 0
var _checks := 0
var _frames := 0
var _mtime := 0
var _panel: Node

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

func _remove_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	for f in d.get_files(): d.remove(f)
	for sub in d.get_directories(): _remove_dir(path.path_join(sub))
	DirAccess.remove_absolute(path)

static func _settings_mtime() -> int:
	var path := ProjectSettings.globalize_path("user://settings.cfg")
	return int(FileAccess.get_modified_time(path)) if FileAccess.file_exists(path) else 0

func _ratio() -> float:
	return float(root.size.x) / _panel._panel.get_viewport().get_visible_rect().size.x   # canvas units -> points

func _run() -> void:
	_remove_dir(TEST_ROOT.trim_suffix("/"))
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	_mtime = _settings_mtime()
	_check(LaunchInfo.SUPPORT_CONTACT == "" and LaunchInfo.PRIVACY_POLICY_URL == "", "LaunchInfo constants unset in this build (hand-off)")
	_check(LaunchInfo.support_line() == "" and LaunchInfo.privacy_line() == "", "support and privacy lines are '' while unset")
	_check(LaunchInfo.line_for(LaunchInfo.WORDS.support, " help@example.com ") == "Help and feedback: help@example.com", "line_for fills a set value")
	for size: Vector2i in SIZES:
		await _case(size)
	_check(_settings_mtime() == _mtime, "user://settings.cfg not written by this test")
	_remove_dir(TEST_ROOT.trim_suffix("/"))
	PlayerProfile.root = "user://"
	PlayerProfile.drop_cache()
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test folder deleted")
	print("settings_s5_test: %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _open_panel() -> void:
	_panel = load("res://scripts/ui/settings_panel.gd").new()
	root.add_child(_panel)
	await _wait(6)

func _tab(name: String) -> ScrollContainer:
	var tabs: TabContainer = _panel._tabs
	tabs.current_tab = tabs.get_node(name).get_index()
	return tabs.get_node(name)

## Scrolls c into view and checks it is inside the viewport, the safe area and the scroller.
func _show_and_place(tag: String, scroll: ScrollContainer, c: Control, what: String) -> void:
	scroll.ensure_control_visible(c)
	await _wait(3)
	var view: Rect2 = _panel._panel.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(_panel._panel.get_viewport())
	var r := c.get_global_rect()
	_check(view.grow(0.5).encloses(r) and safe.grow(0.5).encloses(r) and scroll.get_global_rect().grow(1).encloses(r),
		"%s %s inside viewport, safe area and scroller (%s)" % [tag, what, r])

func _target(tag: String, c: Control, what: String) -> void:
	var ratio := _ratio()
	_check(c.size.y * ratio >= 44.0 - 0.01 and c.size.x * ratio >= 44.0 - 0.01, "%s %s target %.1f x %.1f pt" % [tag, what, c.size.x * ratio, c.size.y * ratio])

func _text(tag: String, c: Control, what: String) -> void:
	var pt: float = c.get_theme_font_size("font_size") * _ratio()
	_check(pt >= 14.0 - 0.01, "%s %s text %.1f pt" % [tag, what, pt])

func _caption_fits(tag: String, b: Button) -> void:
	var font: Font = b.get_theme_font("font")
	var w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
	var box: StyleBox = b.get_theme_stylebox("normal")
	var room: float = b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
	_check(w <= room + 0.5, "%s '%s' caption fits (%.0f of %.0f)" % [tag, b.text, w, room])

func _row_labels(row: Control) -> Array:
	var out: Array = []
	for c in row.get_children(): if c is Label: out.append(c)
	return out

func _case(size: Vector2i) -> void:
	var tag := "%dx%d" % [size.x, size.y]
	root.size = size
	await _wait(2)
	await _open_panel()
	var words: Dictionary = _panel.S5_WORDS
	_tab_room(tag)
	# Gameplay > Left-handed controls.
	var gameplay := _tab("Gameplay")
	await _wait(3)
	var left: CheckButton = gameplay.find_child("gameplay_left_handed", true, false)
	_check(left != null, "%s Gameplay has the Left-handed controls row" % tag)
	if left != null:
		var row: Control = left.get_parent()
		var lbl: Label = row.get_child(0)
		_check(lbl.text == words.left_label and lbl.text == "Left-handed controls", "%s row labelled '%s'" % [tag, lbl.text])
		_check(not left.button_pressed, "%s left-handed shows off (default)" % tag)
		await _show_and_place(tag, gameplay, row, "left-handed row")
		_target(tag, left, "left-handed switch")
		_text(tag, lbl, "left-handed label")
		var note: Label = gameplay.find_child("S5LeftHandedNote", true, false)
		_check(note != null and note.text == words.left_note and note.get_index() == row.get_index() + 1, "%s muted note right under it" % tag)
		if note != null:
			_check(note.get_theme_color("font_color") == UiTheme.MUTED, "%s note is muted" % tag)
			_text(tag, note, "left-handed note")
	# Video > Team colours.
	var video := _tab("Video")
	await _wait(3)
	var team: OptionButton = video.find_child("video_team_colours", true, false)
	_check(team != null, "%s Video has the Team colours row" % tag)
	if team != null:
		var listed: Array = []
		for i in team.item_count: listed.append(team.get_item_text(i))
		_check(listed == ["Classic", "Colour-blind safe"] and team.selected == 0, "%s Team colours lists %s, shows Classic" % [tag, listed])
		await _show_and_place(tag, video, team.get_parent(), "team colours row")
		_target(tag, team, "team colours button")
		_text(tag, team, "team colours button")
		for l in _row_labels(team.get_parent()): _text(tag, l, "team colours label")
	# About, at the end of the Gameplay tab.
	gameplay = _tab("Gameplay")
	await _wait(3)
	var about: Control = gameplay.find_child("About", true, false)
	_check(about != null and about.get_parent().get_child(about.get_parent().get_child_count() - 1) == about, "%s About is the last section of Gameplay" % tag)
	if about == null:
		_panel.queue_free(); await _wait(2); return
	var version: Label = about.find_child("AboutVersion", true, false)
	_check(version != null and version.text.contains(BuildInfo.label()), "%s version line '%s'" % [tag, version.text if version else ""])
	await _show_and_place(tag, gameplay, version, "version line")
	_text(tag, version, "version line")
	for n in ["AboutSupport", "AboutPrivacy"]:
		var l: Label = about.find_child(n, true, false)
		_check(l != null and not l.visible, "%s %s hidden while its LaunchInfo constant is ''" % [tag, n])
	var toggle: CheckButton = _panel._record_toggle
	var see: Button = _panel._record_see
	var del: Button = _panel._record_delete
	var count: Label = _panel._record_count
	var rnote: Label = about.find_child("AboutRecordNote", true, false)
	_check((toggle.get_parent().get_child(0) as Label).text == "Keep a play record", "%s record row labelled 'Keep a play record'" % tag)
	_check(rnote != null and rnote.text == words.record_note and rnote.get_theme_color("font_color") == UiTheme.MUTED, "%s record note (muted)" % tag)
	_check(not toggle.button_pressed and not Analytics.enabled() and not Analytics.asked(), "%s record off and not asked by default" % tag)
	_check(count.text == "0 lines" and del.disabled, "%s '0 lines', DELETE disabled" % tag)
	for pair in [[toggle.get_parent(), "record row"], [rnote, "record note"], [count, "line count"], [see.get_parent(), "SEE / DELETE"]]:
		await _show_and_place(tag, gameplay, pair[0], pair[1])
	_target(tag, toggle, "record switch")
	_target(tag, see, "SEE")
	_target(tag, del, "DELETE")
	for c in [toggle.get_parent().get_child(0), rnote, count, see, del]: _text(tag, c, str(c.name))
	_caption_fits(tag, see)
	# Record on.
	toggle.button_pressed = true
	await _wait(2)
	_check(Analytics.enabled() and Analytics.asked(), "%s toggling on saves consent" % tag)
	PlayerProfile.append_play({"event": "session"})
	PlayerProfile.append_play({"event": "match", "mode": "doubles", "result": "win", "minutes": 5.0, "ended": "finished", "format": "eleven"})
	Analytics.note({"event": "rules_lesson", "steps": 3})
	_panel._refresh_record()
	_check(count.text == "3 lines" and not del.disabled, "%s '3 lines', DELETE enabled" % tag)
	# SEE.
	see.pressed.emit()
	await _wait(4)
	var view_layer = _panel._record_view
	_check(is_instance_valid(view_layer), "%s SEE opens the play record view" % tag)
	if is_instance_valid(view_layer):
		await _view_checks(tag, view_layer)
		var esc := InputEventKey.new()
		esc.keycode = KEY_ESCAPE
		esc.pressed = true
		root.push_input(esc)
		await _wait(3)
		_check(not is_instance_valid(view_layer) and is_instance_valid(_panel) and _panel.is_inside_tree(), "%s ESC closes the view, Settings stays open" % tag)
		see.pressed.emit()
		await _wait(3)
		view_layer = _panel._record_view
		if is_instance_valid(view_layer):
			view_layer._back_button.pressed.emit()
			await _wait(3)
		_check(not is_instance_valid(view_layer) and _panel._record_view == null, "%s Back closes the view" % tag)
	# DELETE twice.
	await _show_and_place(tag, gameplay, see.get_parent(), "SEE / DELETE again")
	del.pressed.emit()
	await _wait(2)
	_check(FileAccess.file_exists(Analytics.path()) and del.text == words.confirm and count.text.contains("CONFIRM"), "%s first DELETE asks to confirm, file kept" % tag)
	_caption_fits(tag, del)
	_text(tag, count, "confirm line")
	del.pressed.emit()
	await _wait(2)
	_check(not FileAccess.file_exists(Analytics.path()) and count.text == "0 lines" and del.text == words.delete and del.disabled, "%s second DELETE removes the file" % tag)
	_check(Analytics.enabled() and toggle.button_pressed, "%s the record stays on after DELETE" % tag)
	# Off.
	Analytics.note({"event": "session"})
	toggle.button_pressed = false
	await _wait(2)
	_check(not Analytics.enabled() and Analytics.asked() and not FileAccess.file_exists(Analytics.path()) and count.text == "0 lines", "%s toggling off deletes the file" % tag)
	_panel._on_close()
	await _wait(3)
	_check(not is_instance_valid(_panel), "%s Settings closes" % tag)
	# Next size starts from a new player.
	_remove_dir(TEST_ROOT.trim_suffix("/"))
	PlayerProfile.drop_cache()

func _view_checks(tag: String, v) -> void:
	var view: Rect2 = v.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(v.get_viewport())
	var pt: float = float(root.size.x) / view.size.x
	var back: Button = v._back_button
	var r := back.get_global_rect()
	_check(view.grow(0.5).encloses(r) and safe.grow(0.5).encloses(r), "%s view Back inside viewport and safe area" % tag)
	_check(r.end.y >= safe.end.y - safe.size.y * 0.15, "%s view Back docked at the bottom" % tag)
	_check(back.size.y * pt >= 44.0 - 0.01 and back.size.x * pt >= 44.0, "%s view Back %.1f pt tall" % [tag, back.size.y * pt])
	_check(view.grow(0.5).encloses(v._panel.get_global_rect()), "%s view panel inside viewport" % tag)
	_check(v.shown_count() == 3, "%s view lists 3 lines (%d)" % [tag, v.shown_count()])
	var labels: Array = v._line_labels
	if labels.size() == 3:
		_check(labels[0].text.contains("Rules lesson") and labels[2].text.contains("Opened the game"), "%s newest first" % tag)
		_check(labels[1].text.contains("Played a game, doubles, won, to 11, 5.0 min"), "%s match line in plain words: %s" % [tag, labels[1].text.replace("\n", " / ")])
	for l: Label in [v._intro] + labels:
		_check(l.get_theme_font_size("font_size") * pt >= 14.0 - 0.01, "%s view text '%s' %.1f pt" % [tag, l.text.left(18).replace("\n", " "), l.get_theme_font_size("font_size") * pt])
	_check(v._scroll.get_global_rect().end.y <= r.position.y + 0.5, "%s list scrolls above Back" % tag)

## Whether a fifth "About" tab caption would fit beside the four tabs (the Decision).
func _tab_room(tag: String) -> void:
	var tabs: TabContainer = _panel._tabs
	var bar: TabBar = tabs.get_tab_bar()
	var used := 0.0
	for i in bar.tab_count: used += bar.get_tab_rect(i).size.x
	var style: StyleBox = tabs.get_theme_stylebox("tab_selected")
	var font: Font = tabs.get_theme_font("font")
	var extra: float = font.get_string_size("About", HORIZONTAL_ALIGNMENT_LEFT, -1, tabs.get_theme_font_size("font_size")).x + style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT)
	print("  %s tab bar: %d tabs use %.0f of %.0f units; an About tab needs %.0f more (%s)" % [tag, bar.tab_count, used, bar.size.x, extra, "fits" if used + extra <= bar.size.x else "does not fit"])
