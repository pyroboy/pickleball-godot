extends SceneTree
## Stage 4 on the title (docs/GAME_INTERFACE_UPDATE.md Stage 4, package s4-home-wiring), from
## scenes/title.tscn, the switch `interface.court_home` pinned with Settings.set_session_override:
## - home on: the board carries the tab bar Play · You · Locker; every tab >= 44 pt inside the
##   viewport and safe area at 720x1280, 375x667 and 390x844, PLAY still docked above it; You and
##   the Locker open over the board (the title's _overlay) and Back returns to the board; Play does
##   nothing; the menu's player card has no looks dot (the Locker tab carries it);
## - the board's Tournament entry: the cup screen over the board, START CUP starts a cup with the
##   board's Rec / Rated choice (saved), PLAY SEMIFINAL shows the cup matchup with its round while
##   the court loads (lineup event "tournament"), Back on the ready matchup returns to the cup;
## - You -> Shot book -> detail -> TRIAL: tree meta "shot_trial" {key, mode, speed}, the load
##   starts (mode "trial": singles, no practice, no lesson), the match opens with the ShotTrial
##   node; the pause menu's Main menu returns to the title, which reopens that shot's detail
##   ("return_to_shot", over the board when home is on, on the menu when off);
## - home off: no tab bar anywhere, the menu's rows are today's; the player card -> You (with its
##   Locker entry) -> Shot book -> detail -> TRIAL the same way; the Open play board's Tournament
##   reaches the cup matchup;
## - taps from the home screen (the one with PLAY) to every Stage 4 screen, printed as TAPS lines.
## Profile under user://swarm_test/s4-home-wiring/home/ (removed after). Exit 1 on any failure.
## Run: godot --headless --path . --fixed-fps 60 -s tools/stage4_home_test.gd -- --mobile-runtime

const PlayerProfile = preload("res://scripts/player_profile.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const OpenPlayCourt = preload("res://scripts/open_play/open_play_court.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const MatchupCard = preload("res://scripts/ui/matchup_card.gd")
const YouScreen = preload("res://scripts/ui/you_screen.gd")
const LockerScreen = preload("res://scripts/ui/locker_screen.gd")
const TournamentScreen = preload("res://scripts/ui/tournament_screen.gd")
const ShotBookScreen = preload("res://scripts/ui/shot_book_screen.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")
const TITLE := "res://scenes/title.tscn"
const GAME := "res://scenes/game.tscn"
const TEST_PARENT := "user://swarm_test/"
const PACKAGE_ROOT := "user://swarm_test/s4-home-wiring/"
const TEST_ROOT := "user://swarm_test/s4-home-wiring/home/"
const HOME_KEY := "interface.court_home"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667), Vector2i(390, 844)]
const KEY := "ROLL_DINK"

var _title: Node
var _fails := 0
var _checks := 0
var _taps := 0
var _tap_log: Array = []


## Headless has no renderer, so RenderingServer never sends frame_pre_draw / frame_post_draw;
## MatchEntryGate (the title's real entry path) waits for drawn frames. While a gate is up this
## node stands in for the draw loop (as tools/open_play_screens_test.gd does). Nothing else.
class DrawStandIn extends Node:
	func _process(_delta: float) -> void:
		if get_tree().root.get_node_or_null("MatchEntryGate") == null: return
		RenderingServer.frame_pre_draw.emit()
		RenderingServer.frame_post_draw.emit()


func _initialize() -> void:
	_remove_dir(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	OpenPlayCourt.reset_session()
	root.size = SIZES[0]
	var stand_in := DrawStandIn.new()
	stand_in.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(stand_in)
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


func _button(node: Node, caption: String) -> Button:
	for b in _buttons(node, []):
		if b.text == caption: return b
	return null


## A tap: the button must be visible and enabled; counted for the TAPS lines.
func _tap(b: Button, what: String) -> bool:
	_check(b != null and b.is_visible_in_tree() and not b.disabled, "tap '%s' found and enabled" % what)
	if b == null or b.disabled: return false
	_taps += 1
	b.pressed.emit()
	return true


func _press(node: Node, caption: String) -> bool:
	return _tap(_button(node, caption) if node != null else null, caption)


func _taps_to(screen: String, home: String, limit: int) -> void:
	_tap_log.append("%s: %s = %d" % [home, screen, _taps])
	print("TAPS  %s: %s = %d" % [home, screen, _taps])
	if limit > 0: _check(_taps <= limit, "%s: %s in %d taps (rule 8: <= %d)" % [home, screen, _taps, limit])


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
		if _title.get_parent() == root: root.remove_child(_title)
		_title.queue_free()
	_title = (load(TITLE) as PackedScene).instantiate()
	root.add_child(_title)
	current_scene = _title
	await _frames(12)


## Every visible action inside the viewport and safe area and >= 44 pt; every text >= 14 pt.
func _layout(tag: String, screen: Control) -> void:
	var view: Rect2 = screen.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(screen.get_viewport())
	var ratio: float = float(root.size.x) / view.size.x
	var scroll: Node = screen.get("_scroll")
	var buttons := _buttons(screen, [])
	_check(not buttons.is_empty(), "%s has actions" % tag)
	for b in buttons:
		if scroll != null and scroll.is_ancestor_of(b): continue      # reached by scrolling
		var r: Rect2 = b.get_global_rect()
		var name: String = b.text if b.text != "" else str(b.name)
		_check(view.grow(1).encloses(r) and safe.grow(1).encloses(r), "%s '%s' inside viewport and safe area (%s)" % [tag, name, r])
		_check(b.size.y * ratio >= 44.0 - 0.01, "%s '%s' touch target %.1f pt" % [tag, name, b.size.y * ratio])
	var small := 999.0
	for l in _labels(screen, []): small = minf(small, l.get_theme_font_size("font_size") * ratio)
	_check(small >= 14.0 - 0.01, "%s every text >= 14 pt (smallest %.1f pt)" % [tag, small])


func _layout_all(tag: String, screen_of: Callable) -> void:
	for size in SIZES:
		root.size = size
		await _frames(6)
		var screen: Control = screen_of.call()
		if screen == null:
			_check(false, "%s %s screen present" % [tag, size])
			continue
		_layout("%s %s" % [tag, size], screen)
	root.size = SIZES[0]
	await _frames(4)


## The tab bar on the home board at every size: each tab inside the viewport and safe area,
## >= 44 pt; PLAY docked above the bar; the bar at the bottom of the safe area.
func _tab_bar_layout(board: Node) -> void:
	for size in SIZES:
		root.size = size
		await _frames(6)
		var tag := "tab bar %s" % [size]
		var view: Rect2 = board.get_viewport().get_visible_rect()
		var safe: Rect2 = Layout.safe_rect(board.get_viewport())
		var ratio: float = float(root.size.x) / view.size.x
		var bar: Control = board.find_child("TabBar", true, false)
		_check(bar != null and bar.is_visible_in_tree(), "%s shown" % tag)
		if bar == null: continue
		for id in ["play", "you", "locker"]:
			var b: Button = bar.tab_button(id)
			var r: Rect2 = b.get_global_rect() if b != null else Rect2()
			_check(b != null and b.is_visible_in_tree() and view.grow(1).encloses(r) and safe.grow(1).encloses(r), "%s '%s' inside viewport and safe area (%s)" % [tag, id, r])
			_check(b != null and b.size.y * ratio >= 44.0 - 0.01 and b.size.x * ratio >= 44.0 - 0.01, "%s '%s' target %.1f x %.1f pt" % [tag, id, b.size.x * ratio if b else 0.0, b.size.y * ratio if b else 0.0])
		var play: Rect2 = _button(board, "PLAY").get_global_rect()
		var br: Rect2 = bar.get_global_rect()
		_check(play.end.y <= br.position.y + 0.5, "%s PLAY docked above the tab bar" % tag)
		_check(br.end.y >= safe.end.y - 0.06 * safe.size.y and play.end.y >= safe.end.y - 0.25 * safe.size.y, "%s PLAY and the bar at the bottom (thumb reach)" % tag)
		_layout("home board with tabs %s" % [size], board)
	root.size = SIZES[0]
	await _frames(4)


## You -> Shot book -> detail -> TRIAL from the open You; returns true when the load started.
func _trial_from_you(home: String, you: Node) -> bool:
	_check(is_instance_valid(you) and you.get_script() == YouScreen, "%s: You is open" % home)
	if not is_instance_valid(you): return false
	_tap(you.find_child("ShotBookEntry", true, false), "Shot book")
	await _frames(4)
	var book: Node = you.sub
	_check(is_instance_valid(book) and book.get_script() == ShotBookScreen, "%s: Shot book opens from You" % home)
	if not is_instance_valid(book): return false
	_taps_to("Shot book", home, 3)
	# The row for KEY: the card "Row_<key>" and its full-card button "Open".
	var card: Node = book.find_child("Row_" + KEY, true, false)
	_tap(card.find_child("Open", true, false) if card != null else null, "row " + KEY)
	await _frames(4)
	var detail: Node = book.detail
	_check(is_instance_valid(detail), "%s: the detail of %s opens" % [home, KEY])
	if not is_instance_valid(detail): return false
	_taps_to("Shot detail", home, 3)
	_press(detail, "TRIAL")
	await _frames(2)
	_taps_to("Trial running (the action on the detail)", home, 0)
	var meta: Dictionary = get_meta("shot_trial", {})
	_check(str(meta.get("key", "")) == KEY and str(meta.get("mode", "")) == "trial" and meta.has("speed"), "%s: TRIAL sets the shot_trial meta (%s)" % [home, meta])
	_check(is_instance_valid(_title) and _title._loading, "%s: the load starts" % home)
	_check(get_meta("local_doubles", true) == false and not has_meta("open_practice") and not has_meta("controls_lesson") and not has_meta("open_play_lineup"), "%s: mode trial clears the other entry metas" % home)
	_check(_overlay() == null, "%s: the screens close for the load" % home)
	return true


## The load enters the match with the ShotTrial node; the pause menu's Main menu returns to a
## title, which reopens the detail. Returns the new title (or null).
func _enter_and_return(home: String) -> Node:
	var in_game: bool = await _wait_for(func(): return current_scene != null and current_scene.scene_file_path == GAME, 60 * 90)
	_check(in_game, "%s: the match opens" % home)
	if not in_game:
		var t: Node = _title
		print("  not in game: scene=%s status='%s' loading=%s finishing=%s paused=%s load=%s" % [current_scene.scene_file_path if current_scene else "-",
			t._status.text if is_instance_valid(t) else "-", t._loading if is_instance_valid(t) else "-", t._finishing if is_instance_valid(t) else "-", paused,
			ResourceLoader.load_threaded_get_status(GAME)])
		var pc: Node = root.get_node("PauseController")
		var holders: Array = []
		for id in pc._overlay_pauses:
			var o: Object = pc._overlay_pauses[id].get_ref()
			holders.append(str(o.get_script().resource_path if o and o.get_script() else o))
		print("  pause: manual=%s focus=%s holders=%s" % [pc._manual_paused, pc._focus_paused, holders])
		return null
	var has_trial: bool = await _wait_for(func(): return current_scene.get_node_or_null("ShotTrial") != null, 60 * 10)
	_check(has_trial, "%s: the match has the ShotTrial node" % home)
	if has_trial:
		var t: Node = current_scene.get_node("ShotTrial")
		_check(str(t.get("key")) == KEY and str(t.get("mode")) == "trial", "%s: ShotTrial plays %s as a trial" % [home, KEY])
	var started: bool = has_trial and await _wait_for(func(): return is_instance_valid(current_scene) and current_scene.get_node_or_null("ShotTrial") != null and bool(current_scene.get_node("ShotTrial").get("started")), 60 * 10)
	_check(started, "%s: the trial's drill starts after the entry gate" % home)
	await _frames(90)
	var pc: Node = root.get_node("PauseController")
	_check(not paused and not pc.contact_reset_required(), "%s: 90 frames into the drill the match runs (no held contact continuation, not paused)" % home)
	_title = null
	root.get_node("PauseController").return_to_title()
	var back: bool = await _wait_for(func(): return current_scene != null and current_scene.scene_file_path == TITLE and current_scene.is_node_ready(), 60 * 20)
	_check(back, "%s: Main menu returns to the title" % home)
	if not back: return null
	_title = current_scene
	await _frames(12)
	_check(not has_meta("return_to_shot"), "%s: the title takes return_to_shot" % home)
	return _title


func _detail_reopened(home: String, over_board: bool) -> void:
	var you: Node = _overlay()
	_check(you != null and you.get_script() == YouScreen, "%s: back from the trial: You is open" % home)
	if over_board:
		_check(is_instance_valid(_title._home_board) and _title._home_board.get_script() == CourtBoard, "%s: You sits over the home board" % home)
	else:
		_check(not is_instance_valid(_title._home_board), "%s: You on the menu (no board)" % home)
	var book: Node = you.sub if you != null else null
	var detail: Node = book.detail if is_instance_valid(book) else null
	_check(is_instance_valid(book) and is_instance_valid(detail) and str(detail.get("row").get("key", "")) == KEY, "%s: Shot book -> the detail of %s reopened" % [home, KEY])
	# Back three times: detail, book, You -> home.
	for i in 3:
		root.get_node("PauseController")._handle_back_request()
		await _frames(3)
	if over_board:
		_check(_overlay() != null and _overlay().get_script() == CourtBoard, "%s: three backs return to the board" % home)
	else:
		_check(_overlay() == null, "%s: three backs return to the menu" % home)


func _cup_flow(home: String, board: Node, menu_taps: int) -> void:
	_taps = menu_taps
	_press(board, "Tournament")
	await _frames(4)
	var cup_screen: Node = _overlay()
	_check(cup_screen != null and cup_screen.get_script() == TournamentScreen and _title._home_board == board, "%s: Tournament opens the cup over the board" % home)
	if cup_screen == null: return
	_taps_to("Tournament", home, 3)
	# A first cup costs one more tap (START CUP, counted): rule 8 is met by the saved cup's path,
	# where the cup screen opens on PLAY SEMIFINAL. Both paths are counted and logged.
	var first_cup := false
	if PlayerProfile.get_value("cup_active", {}) is Dictionary and (PlayerProfile.get_value("cup_active", {}) as Dictionary).is_empty():
		first_cup = true
		_press(cup_screen, TournamentScreen.WORDS.start_cup)
		await _frames(3)
		var saved: RefCounted = Tournament.from_dict(PlayerProfile.get_value("cup_active", {}))
		_check(saved != null and saved.is_started() and saved.is_rated() == board.is_rated(), "%s: START CUP saves a cup with the board's Rec / Rated choice" % home)
	await _layout_all("%s cup screen" % home, func(): return _overlay())
	_press(_overlay(), TournamentScreen.WORDS.play_semi)
	await _frames(4)
	var matchup: Node = _overlay()
	_check(matchup != null and matchup.get_script() == MatchupCard, "%s: PLAY SEMIFINAL shows the matchup" % home)
	if matchup == null: return
	if first_cup:
		_taps_to("Cup matchup (first cup, START CUP counted)", home, menu_taps + 3)
	else:
		_taps_to("Cup matchup (saved cup)", home, 3)
	var round_line: Node = matchup.find_child("Round", true, false)
	_check(round_line != null and str(round_line.text).contains("Semifinal"), "%s: the matchup shows the cup round (%s)" % [home, round_line.text if round_line else "-"])
	var lineup: Dictionary = get_meta("open_play_lineup", {})
	_check(str(lineup.get("event", "")) == "tournament" and _title._loading, "%s: the cup lineup is set and the court loads" % home)
	var ready: bool = await _wait_for(func(): return is_instance_valid(matchup) and matchup.is_ready(), 60 * 60)
	_check(ready, "%s: the court loads under the cup matchup" % home)
	_press(matchup, "Back")
	await _frames(4)
	_check(_overlay() != null and _overlay().get_script() == TournamentScreen and not _title._loading and not has_meta("open_play_lineup"), "%s: Back on the ready cup matchup returns to the cup, load dropped" % home)
	_title._overlay._on_close()
	await _frames(3)
	_check(_overlay() != null and _overlay().get_script() == CourtBoard, "%s: Back on the cup returns to the board" % home)


func _run() -> void:
	PlayerProfile.set_value("heard_from", "friend")
	PlayerProfile.set_value("lesson_offer_seen", true)
	# Stage 5 first launch also asks the name and the play-record question once: answered here.
	(load("res://scripts/progress/player_name.gd") as GDScript).save("Tester")
	(load("res://scripts/save/analytics.gd") as GDScript).set_opt_in(false)
	# ================= Home on ===============================================================
	_settings().set_session_override(HOME_KEY, true)
	await _open_title()
	var board: Node = _overlay()
	_check(board != null and board.get_script() == CourtBoard, "home on: the board is home")
	if board == null:
		_finish()
		return
	_check(bool(board.options.get("tab_bar", false)) and board.find_child("TabBar", true, false) != null, "home on: the board has the tab bar")
	_check(not bool(_title._top_bar.options.get("looks_dot", true)), "home on: the menu's player card has no looks dot")
	_check(not bool(board._top_bar.options.get("looks_dot", true)), "home on: the board's player card has no looks dot (the Locker tab has it)")
	await _tab_bar_layout(board)
	var bar: Node = board.find_child("TabBar", true, false)
	# Play does nothing (it is this screen)
	_taps = 0
	_tap(bar.tab_button("play"), "Play tab")
	await _frames(3)
	_check(_overlay() == board, "Play tab: the board stays")
	# You
	_taps = 0
	_tap(bar.tab_button("you"), "You tab")
	await _frames(4)
	var you: Node = _overlay()
	_check(you != null and you.get_script() == YouScreen and you.get_parent() == _title and _title._home_board == board, "You tab: You over the board in the title's _overlay")
	_taps_to("You (badges)", "home on", 3)
	_check(you != null and you.find_child("LockerEntry", true, false) == null, "You from the tab: no Locker entry (the Locker is a tab)")
	await _layout_all("You from the tab", func(): return _overlay())
	_press(_overlay(), "Back")
	await _frames(4)
	_check(_overlay() == board and _title._home_board == null and board.find_child("TabBar", true, false) != null, "Back on You returns to the board with the tab bar")
	# Locker
	_taps = 0
	_tap(bar.tab_button("locker"), "Locker tab")
	await _frames(4)
	var locker: Node = _overlay()
	_check(locker != null and locker.get_script() == LockerScreen and _title._home_board == board, "Locker tab: the Locker over the board")
	_taps_to("Locker", "home on", 3)
	await _layout_all("Locker from the tab", func(): return _overlay())
	_press(_overlay(), "Back")
	await _frames(4)
	_check(_overlay() == board and _title._home_board == null, "Back on the Locker returns to the board")
	# The PauseController's back closes the screen over the board, not the board
	_tap(bar.tab_button("locker"), "Locker tab")
	await _frames(3)
	root.get_node("PauseController")._handle_back_request()
	await _frames(4)
	_check(_overlay() == board, "back request on the Locker returns to the board")
	# Tabs ignored while the board's own You is open
	board.open_you()
	await _frames(3)
	bar.tab_button("locker").pressed.emit()
	await _frames(3)
	_check(_overlay() == board and is_instance_valid(board._sub) and board._sub.get_script() == YouScreen, "a tab under the board's own You does nothing")
	board._on_close()
	await _frames(3)
	# Settings from the board's top bar (one tap)
	_taps = 0
	_press(board._top_bar, "Settings")
	await _frames(3)
	_check(is_instance_valid(board._sub), "Settings opens from the board")
	_taps_to("Settings", "home on", 3)
	if is_instance_valid(board._sub): board._sub._on_close()
	await _frames(3)
	# Tournament
	PlayerProfile.set_value("cup_active", {})
	await _cup_flow("home on", board, 0)          # first cup: START CUP
	board = _overlay()          # Back on a ready matchup builds a fresh board
	if board == null or board.get_script() != CourtBoard:
		_finish()
		return
	await _cup_flow("home on", board, 0)          # saved cup
	board = _overlay()
	if board == null or board.get_script() != CourtBoard:
		_finish()
		return
	bar = board.find_child("TabBar", true, false)
	# Trial from the tab's You, through the match and back
	_taps = 0
	_tap(bar.tab_button("you"), "You tab")
	await _frames(4)
	if await _trial_from_you("home on", _overlay()):
		if await _enter_and_return("home on") == null:
			_finish()
			return
		await _detail_reopened("home on", true)
		board = _overlay()
		_check(board != null and board.find_child("TabBar", true, false) != null, "home on: the board after the trial still has the tab bar")
	# ================= Home off ==============================================================
	_settings().set_session_override(HOME_KEY, false)
	await _open_title()
	_check(_overlay() == null and _title.find_child("TabBar", true, false) == null, "home off: the menu, no tab bar")
	_check(bool(_title._top_bar.options.get("looks_dot", false)), "home off: the menu's player card carries the looks dot")
	# return_to_shot with home off: the detail on the menu's You
	set_meta("return_to_shot", KEY)
	await _open_title()
	_check(not has_meta("return_to_shot"), "home off: a new title takes return_to_shot")
	await _detail_reopened("home off (meta)", false)
	# Locker from You (two taps)
	_taps = 0
	_tap(_title._top_bar.get_node("Row/PlayerCard"), "player card")
	await _frames(4)
	you = _overlay()
	_check(you != null and you.get_script() == YouScreen and you.find_child("LockerEntry", true, false) != null, "home off: the player card opens You with its Locker entry")
	_taps_to("You (badges)", "home off", 3)
	_tap(you.find_child("LockerEntry", true, false) if you else null, "Locker entry")
	await _frames(4)
	_check(you != null and is_instance_valid(you.sub) and you.sub.get_script() == LockerScreen, "home off: You -> Locker")
	_taps_to("Locker", "home off", 3)
	root.get_node("PauseController")._handle_back_request()
	await _frames(3)
	root.get_node("PauseController")._handle_back_request()
	await _frames(3)
	_check(_overlay() == null, "home off: back, back returns to the menu")
	# Tournament from the Open play board (no tab bar on it)
	_taps = 0
	_press(_title._content, "Open play")
	await _frames(4)
	board = _overlay()
	_check(board != null and board.get_script() == CourtBoard and board.find_child("TabBar", true, false) == null, "home off: the Open play board has no tab bar")
	_taps_to("Court board", "home off", 3)
	if board != null:
		PlayerProfile.set_value("cup_active", {})
		await _cup_flow("home off", board, 1)     # first cup: START CUP
		board = _overlay()
		if board != null and board.get_script() == CourtBoard:
			await _cup_flow("home off", board, 1) # saved cup
			board = _overlay()
		if board != null: board._on_close()
		await _frames(3)
	# Trial from the player card's You
	_taps = 0
	_tap(_title._top_bar.get_node("Row/PlayerCard"), "player card")
	await _frames(4)
	if await _trial_from_you("home off", _overlay()):
		if await _enter_and_return("home off") != null:
			await _detail_reopened("home off", false)
	_finish()


func _finish() -> void:
	_settings().clear_session_override(HOME_KEY)
	for k in ["shot_trial", "return_to_shot", "open_play_lineup"]:
		if has_meta(k): remove_meta(k)
	if is_instance_valid(_title):
		if _title.get_parent() == root: root.remove_child(_title)
		_title.queue_free()
	_title = null
	await _frames(4)
	OpenPlayCourt.reset_session()
	_remove_dir(TEST_ROOT)
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test profile removed")
	DirAccess.remove_absolute(PACKAGE_ROOT)   # only when empty
	DirAccess.remove_absolute(TEST_PARENT)   # only when no other package's folder is left
	for line in _tap_log: print("TAPS  " + line)
	print("STAGE 4 HOME  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
