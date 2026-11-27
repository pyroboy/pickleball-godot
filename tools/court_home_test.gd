extends SceneTree
## Court home (docs/GAME_INTERFACE_UPDATE.md Stage 3, package s3-home), from scenes/title.tscn:
## - home off (the switch `interface.court_home` pinned with Settings.set_session_override, never
##   set_value): the Beta 1 menu is the entry, no board;
## - home on: the board opens first (after the first-launch overlay when one is due), its Back
##   reads "Menu" and shows the menu; Open play brings it back; a new title (Leave court) opens it;
## - the top bar on the board: player card -> You on the board -> Back returns to the board;
##   Settings opens the SettingsPanel and closes; PauseController back closes You first;
## - the Rec / Rated switch: Rec by default, Rated saved in the profile ("open_play_rated"),
##   the court rated, the next lineup rated true; the RATED tag on the board and on the matchup
##   (with "Rating at stake") only while Rated; the header line per court;
## - WHO IS HERE: your row (Unrated) and each regular's rating beside the style, only through
##   rating_brand.gd; TODAY: the empty state, then games and wins today from the play log;
## - at 720x1280 and 375x667 pt: every action inside the viewport and the safe area, >= 44 pt,
##   body text >= 14 pt (board, matchup, You).
## - Stage 4 (s4-court-board) on the title's board: the Split / Challenge switch (Split by default,
##   today's rule line) sits above Rec / Rated, both just above PLAY; the Tournament entry shows.
## - Stage 5 (s5-first-match): the returning player has a name and answered the record question
##   (first launch not due); your WHO IS HERE row shows your saved name.
## Profile under user://swarm_test/s4-court-board/home/ (removed after). Exit 1 on any failure.
## Run: godot --headless --path . --fixed-fps 60 -s tools/court_home_test.gd -- --mobile-runtime

const PlayerProfile = preload("res://scripts/player_profile.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const OpenPlayCourt = preload("res://scripts/open_play/open_play_court.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const MatchupCard = preload("res://scripts/ui/matchup_card.gd")
const YouScreen = preload("res://scripts/ui/you_screen.gd")
const FirstLaunch = preload("res://scripts/ui/first_launch.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const MatchFormat = preload("res://scripts/match_format.gd")
const PlayerName = preload("res://scripts/progress/player_name.gd")
const Analytics = preload("res://scripts/save/analytics.gd")
const TITLE := "res://scenes/title.tscn"
const GAME := "res://scenes/game.tscn"
const TEST_PARENT := "user://swarm_test/"
const PACKAGE_ROOT := "user://swarm_test/s4-court-board/"
const TEST_ROOT := "user://swarm_test/s4-court-board/home/"
const HOME_KEY := "interface.court_home"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667)]

var _title: Node
var _fails := 0
var _checks := 0


func _initialize() -> void:
	_remove_dir(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	OpenPlayCourt.reset_session()
	root.size = SIZES[0]
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _remove_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path): return
	var dir := DirAccess.open(path)
	for f in dir.get_files(): dir.remove(f)
	for sub in dir.get_directories(): _remove_dir(path.path_join(sub) + "/")
	DirAccess.remove_absolute(path)


func _frames(n: int) -> void:
	for i in n: await process_frame


func _settings() -> Node:
	return root.get_node("Settings")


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


func _texts(node: Node) -> String:
	var out := PackedStringArray()
	for l in _labels(node, []): out.append(l.text)
	return "\n".join(out)


func _button(node: Node, caption: String) -> Button:
	for b in _buttons(node, []):
		if b.text == caption: return b
	return null


func _press(node: Node, caption: String) -> bool:
	var b := _button(node, caption)
	_check(b != null and not b.disabled, "button '%s' found and enabled" % caption)
	if b == null or b.disabled: return false
	b.pressed.emit()
	return true


func _overlay() -> Node:
	return _title._overlay if is_instance_valid(_title) and is_instance_valid(_title._overlay) else null


func _wait_for(cond: Callable, max_frames: int) -> bool:
	var deadline := Time.get_ticks_msec() + int(max_frames * 1000.0 / 60.0)
	var i := 0
	while i < max_frames or Time.get_ticks_msec() < deadline:
		if cond.call(): return true
		await process_frame
		i += 1
	return bool(cond.call())


func _open_title() -> void:
	if is_instance_valid(_title):
		root.remove_child(_title)
		_title.queue_free()
	_title = (load(TITLE) as PackedScene).instantiate()
	root.add_child(_title)
	current_scene = _title
	await _frames(12)


## Every visible action inside the viewport and the safe area and >= 44 pt; every label >= 14 pt
## (labels outside a scroller inside the screen). `skip` = a subtree checked on its own.
func _layout(tag: String, screen: Control, skip: Node = null) -> void:
	var view: Rect2 = screen.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(screen.get_viewport())
	var ratio: float = float(root.size.x) / view.size.x
	var buttons := _buttons(screen, []).filter(func(b): return skip == null or not skip.is_ancestor_of(b))
	_check(not buttons.is_empty(), "%s has actions" % tag)
	for b in buttons:
		var r: Rect2 = b.get_global_rect()
		_check(view.grow(1).encloses(r) and safe.grow(1).encloses(r), "%s '%s' inside viewport and safe area (%s)" % [tag, b.text if b.text != "" else b.name, r])
		_check(b.size.y * ratio >= 44.0 - 0.01, "%s '%s' touch target %.1f pt" % [tag, b.text if b.text != "" else b.name, b.size.y * ratio])
		if b.text != "":
			var font: Font = b.get_theme_font("font")
			var text_w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
			var box: StyleBox = b.get_theme_stylebox("normal")
			_check(text_w <= b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) + 0.5, "%s '%s' caption fits" % [tag, b.text])
	var small := 999.0
	var scroll: Node = screen.get("_scroll")
	for l in _labels(screen, []):
		if skip != null and skip.is_ancestor_of(l): continue
		small = minf(small, l.get_theme_font_size("font_size") * ratio)
		if scroll == null or not scroll.is_ancestor_of(l):
			_check(view.grow(1).encloses(l.get_global_rect()), "%s label '%s' inside the screen" % [tag, l.text.left(24)])
	_check(small >= 14.0 - 0.01, "%s every text >= 14 pt (smallest %.1f pt)" % [tag, small])


func _layout_both(tag: String, screen_of: Callable, skip_of := Callable()) -> void:
	for size in SIZES:
		root.size = size
		await _frames(6)
		var screen: Control = screen_of.call()
		if screen == null:
			_check(false, "%s %s screen present" % [tag, size])
			continue
		_layout("%s %s" % [tag, size], screen, skip_of.call() if skip_of.is_valid() else null)
	root.size = SIZES[0]
	await _frames(4)


func _board_specific(tag: String, board: Node) -> void:
	for size in SIZES:
		root.size = size
		await _frames(6)
		var safe: Rect2 = Layout.safe_rect(board.get_viewport())
		var bar: Rect2 = board._top_bar.get_global_rect()
		var play: Rect2 = _button(board, "PLAY").get_global_rect()
		var sw: Rect2 = board._switch.get_global_rect()
		var rule_sw: Rect2 = board._rule_switch.get_global_rect()
		_check(rule_sw.position.y >= board._scroll.get_global_rect().end.y - 0.5 and rule_sw.end.y <= sw.position.y + 0.5, "%s %s Split / Challenge above Rec / Rated" % [tag, size])
		_check(bar.position.y >= safe.position.y - 0.5 and bar.position.y <= safe.position.y + 40.0, "%s %s top bar at the top of the safe area" % [tag, size])
		_check(sw.end.y <= play.position.y + 0.5 and sw.position.y >= board._scroll.get_global_rect().end.y - 0.5, "%s %s Rec / Rated just above PLAY" % [tag, size])
		_check(play.end.y >= safe.end.y - 0.15 * safe.size.y, "%s %s PLAY docked at the bottom" % [tag, size])
	root.size = SIZES[0]
	await _frames(4)


func _row_text(board: Node, player: String) -> String:
	for row in board.find_children("*", "HBoxContainer", true, false):
		if row.has_meta("player") and str(row.get_meta("player")) == player: return _texts(row)
	return ""


func _run() -> void:
	# A returning player: the first-launch overlay is not due.
	PlayerProfile.set_value("heard_from", "friend")
	PlayerProfile.set_value("lesson_offer_seen", true)
	PlayerName.save("Tester")
	Analytics.set_opt_in(false)
	_check(not FirstLaunch.should_show(), "returning player (name and record answered): first launch not due")
	# --- Home off: the Beta 1 menu is the entry --------------------------------------------
	_settings().set_session_override(HOME_KEY, false)
	await _open_title()
	_check(_overlay() == null, "home off: no overlay, the menu is the entry")
	_check(_button(_title._content, "PLAY DOUBLES") != null and _button(_title._content, "Open play") != null, "home off: the Beta 1 rows")
	_press(_title._content, "Open play")
	await _frames(3)
	_check(_overlay() != null and _overlay().get_script() == CourtBoard and _overlay()._back.text == "Back", "home off: Open play opens the board, Back caption 'Back'")
	_overlay()._on_close()
	await _frames(2)
	# --- Home on: the board first -----------------------------------------------------------
	_settings().set_session_override(HOME_KEY, true)
	await _open_title()
	var board: Node = _overlay()
	_check(board != null and board.get_script() == CourtBoard and board.get_parent() == _title, "home on: the court board opens first, in the title's _overlay")
	if board == null:
		_finish()
		return
	_check(board._back.text == "Menu" and _button(board, "Menu") != null, "home on: the board's Back reads Menu")
	_check(board._top_bar != null and board._top_bar.is_visible_in_tree(), "the top bar is on the board")
	# Rec by default
	var court: RefCounted = OpenPlayCourt.current()
	_check(not board.is_rated() and not court.is_rated() and not board._rated_tag.visible, "Rec by default: no RATED tag, court Rec")
	_check(board._court_line.text.contains("AI level Easy") and board.find_child("SwitchNote", true, false).text == "Rec · nothing counts", "Rec header line and switch line")
	_check(board.current_rule() == OpenPlayCourt.RULE_SPLIT and court.rule() == OpenPlayCourt.RULE_SPLIT and board._rule_line.text.begins_with("Winners stay and split · "), "Split by default: today's rule line")
	_check(_button(board, "Tournament") != null and board.find_child("Reign", true, false) == null, "Tournament entry shown, no reign card under Split")
	# WHO IS HERE ratings, only through rating_brand
	_check(_row_text(board, "Tester").contains(Brand.UNRATED), "YOU row shows your name, Unrated (%s)" % _row_text(board, "Tester").replace("\n", " | "))
	var regs: Array = court.regulars()
	_check(regs.all(func(p): return _row_text(board, str(p.name)).contains("%s · %s %s" % [p.style_name, Brand.NAME, Brand.value_text(float(p.rating))])), "each regular: style · rating (RatingBrand)")
	# TODAY empty, then the play log
	_check(board.find_child("TodayLine", true, false).text == "No games yet today", "TODAY: designed empty state")
	var today := Time.get_date_string_from_system()
	var made := [{"event": "match", "ended": "finished", "result": "win", "date": today + "T10:00:00"},
		{"event": "match", "ended": "finished", "result": "loss", "date": today + "T11:00:00"},
		{"event": "match", "ended": "quit", "result": "none", "date": today + "T12:00:00"},
		{"event": "match", "ended": "finished", "result": "win", "date": "2001-01-01T10:00:00"},
		{"event": "session", "date": today + "T09:00:00"}]
	var n: Dictionary = CourtBoard.today_counts(made, today)
	_check(int(n.games) == 2 and int(n.wins) == 1, "today_counts: finished matches today only (%s)" % [n])
	_check(CourtBoard.today_text({"games": 1, "wins": 1}) == "1 game · 1 win" and CourtBoard.today_text({"games": 3, "wins": 0}) == "3 games · 0 wins", "TODAY wording, singular and plural")
	PlayerProfile.append_play({"event": "match", "mode": "open_play", "ended": "finished", "result": "win"})
	PlayerProfile.append_play({"event": "match", "mode": "doubles", "ended": "finished", "result": "loss"})
	PlayerProfile.append_play({"event": "match", "mode": "doubles", "ended": "quit", "result": "none"})
	board.refresh()
	await _frames(2)
	_check(board.find_child("TodayLine", true, false).text == "2 games · 1 win", "TODAY from the play log (%s)" % board.find_child("TodayLine", true, false).text)
	# Layout at both sizes (top bar included)
	await _layout_both("home board (Rec)", func(): return _overlay())
	await _board_specific("home board", board)
	# --- Player card -> You -> Back ---------------------------------------------------------
	board._top_bar.get_node("Row/PlayerCard").pressed.emit()
	await _frames(4)
	var you: Node = board._sub
	_check(is_instance_valid(you) and you.get_script() == YouScreen and you.get_parent() == board, "player card opens You on the board")
	_check(_overlay() == board, "the board stays the title's overlay under You")
	await _layout_both("You on the board", func(): return board._sub if is_instance_valid(board._sub) else null)
	_press(board._sub, "Back")
	await _frames(3)
	_check(not is_instance_valid(board._sub) and _overlay() == board, "Back on You returns to the board")
	# PauseController back closes You first, not the board
	board.open_you()
	await _frames(3)
	root.get_node("PauseController")._handle_back_request()
	await _frames(3)
	_check(not is_instance_valid(board._sub) and _overlay() == board, "back request closes You, the board stays")
	# Escape closes You (the board handles it before the PauseController)
	board.open_you()
	await _frames(3)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await _frames(3)
	_check(not is_instance_valid(board._sub) and _overlay() == board, "Escape closes You, the board stays")
	# --- Settings opens and closes -----------------------------------------------------------
	_press(board._top_bar, "Settings")
	await _frames(4)
	var panel: Node = board._sub
	_check(is_instance_valid(panel) and panel.get_script() == load("res://scripts/ui/settings_panel.gd"), "Settings opens the settings panel from the board")
	if is_instance_valid(panel): panel._on_close()
	await _frames(3)
	_check(not is_instance_valid(board._sub) and _overlay() == board, "the settings panel closes back to the board")
	# Difficulty and format changed while the board's Settings is open (session overrides stand in
	# for the rows: a row would save this Mac's settings.cfg) -> the header and the court follow.
	_press(board._top_bar, "Settings")
	await _frames(4)
	panel = board._sub
	_settings().set_session_override("gameplay.difficulty", 1)
	_settings().set_session_override("gameplay.match_format", OpenPlayCourt.FORMAT_RALLY)
	if is_instance_valid(panel): panel._on_close()
	await _frames(3)
	_check(board._court_line.text.ends_with("AI level Medium"), "Settings -> Medium: the header says so (%s)" % board._court_line.text)
	_check(court.current_format() == OpenPlayCourt.FORMAT_RALLY, "Settings -> rally scoring: the court draws in it")
	_check(board._rule_line.text.contains(MatchFormat.display_name(OpenPlayCourt.FORMAT_RALLY)), "Settings -> rally scoring: the rule line says so (%s)" % board._rule_line.text)
	_settings().clear_session_override("gameplay.difficulty")
	_settings().clear_session_override("gameplay.match_format")
	_press(board._top_bar, "Settings")
	await _frames(4)
	if is_instance_valid(board._sub): board._sub._on_close()
	await _frames(3)
	_check(board._court_line.text.ends_with("AI level Easy") and court.current_format() == OpenPlayCourt.FORMAT_SIDE_OUT, "overrides cleared: back to Easy, side-out")
	# --- Rated --------------------------------------------------------------------------------
	_press(board, "Rated")
	await _frames(2)
	PlayerProfile.drop_cache()
	_check(board.is_rated() and court.is_rated() and PlayerProfile.get_value("open_play_rated", false) == true, "Rated: board, court and the profile")
	_check(board._rated_tag.visible and board._rated_tag.get_child(0).text == Brand.RATED_TAG, "RATED tag on the board header")
	_check(board._court_line.text.ends_with("Each regular plays at their own level"), "Rated header line (%s)" % board._court_line.text)
	_check(board.find_child("SwitchNote", true, false).text == "Rated · Real speed, counts for " + Brand.NAME, "Rated switch line")
	await _layout_both("home board (Rated)", func(): return _overlay())
	# --- Menu -> the Beta 1 menu; Open play -> the board, still Rated -----------------------
	_press(board, "Menu")
	await _frames(3)
	_check(_overlay() == null and _button(_title._content, "PLAY DOUBLES") != null, "Menu shows the Beta 1 menu")
	_press(_title._content, "Open play")
	await _frames(3)
	board = _overlay()
	_check(board != null and board.get_script() == CourtBoard and board.is_rated() and board._rated_tag.visible, "Open play: the board again, Rated as saved")
	# --- PLAY (Rated) -> matchup with RATED and the stake; the lineup is rated -------------------
	_press(board, "PLAY")
	await _frames(3)
	var matchup: Node = _overlay()
	_check(matchup != null and matchup.get_script() == MatchupCard, "PLAY shows the matchup")
	if matchup == null:
		_finish()
		return
	_check(has_meta("open_play_lineup") and bool((get_meta("open_play_lineup") as Dictionary).get("rated", false)), "the next lineup has rated true")
	var stake: Node = matchup.find_child("Stake", true, false)
	_check(matchup.find_child("RatedTag", true, false) != null and stake != null and stake.text == "Rating at stake · Placement game 1 of 5", "matchup: RATED tag and the rating at stake (%s)" % (stake.text if stake else "-"))
	_check(_texts(matchup).contains(Brand.UNRATED), "matchup: your row Unrated")
	await _layout_both("matchup (Rated, loading)", func(): return _overlay())
	var ready: bool = await _wait_for(func(): return is_instance_valid(matchup) and matchup.is_ready(), 60 * 60)
	_check(ready, "the court loads under the matchup")
	_press(matchup, "Back")
	await _frames(3)
	board = _overlay()
	_check(board != null and board.get_script() == CourtBoard and not _title._loading, "Back on the ready matchup: the board, load dropped")
	# --- Rec -> PLAY -> no RATED anywhere, lineup rated false ---------------------------------
	_press(board, "Rec")
	await _frames(2)
	PlayerProfile.drop_cache()
	_check(not board.is_rated() and not court.is_rated() and not board._rated_tag.visible and PlayerProfile.get_value("open_play_rated", true) == false, "Rec again: saved, no RATED tag")
	_press(board, "PLAY")
	await _frames(3)
	matchup = _overlay()
	_check(matchup != null and matchup.find_child("RatedTag", true, false) == null and matchup.find_child("Stake", true, false) == null, "Rec matchup: no RATED tag, no stake")
	_check(has_meta("open_play_lineup") and not bool((get_meta("open_play_lineup") as Dictionary).get("rated", true)), "the Rec lineup has rated false")
	ready = await _wait_for(func(): return is_instance_valid(matchup) and matchup.is_ready(), 60 * 60)
	_check(ready, "loaded again")
	_press(matchup, "Back")
	await _frames(3)
	# --- A new title (as after Leave court): the board again ----------------------------------
	await _open_title()
	_check(_overlay() != null and _overlay().get_script() == CourtBoard and _overlay()._back.text == "Menu", "a new title opens the board (Leave court returns to it)")
	# --- First launch due: the question first, then the board ---------------------------------
	_remove_dir(TEST_ROOT)
	PlayerProfile.drop_cache()
	await _open_title()
	_check(_overlay() != null and _overlay().get_script() == FirstLaunch, "fresh profile: the first-launch question comes first")
	root.get_node("PauseController")._handle_back_request()   # Skip
	await _frames(4)
	_check(_overlay() != null and _overlay().get_script() == CourtBoard, "after the first-launch overlay closes: the board")
	_finish()


func _finish() -> void:
	_settings().clear_session_override(HOME_KEY)
	if is_instance_valid(_title):
		root.remove_child(_title)
		_title.queue_free()
	_title = null
	OpenPlayCourt.reset_session()
	_remove_dir(TEST_ROOT)
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test profile removed")
	DirAccess.remove_absolute(PACKAGE_ROOT)   # only when empty
	DirAccess.remove_absolute(TEST_PARENT)   # only when no other package's folder is left
	print("COURT HOME  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
