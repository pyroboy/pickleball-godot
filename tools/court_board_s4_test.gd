extends SceneTree
## Court board, Stage 4 parts (package s4-court-board), on the board alone (no match, no title):
## - the court rule switch: Split by default (today's board: the split rule line, no reign card,
##   nothing saved), Challenge sets court.rule() and the profile ("open_play_rule"), PLAY applies
##   it before the owner draws, a new board opens on the saved rule;
## - the challenge court's REIGN card: the empty state, then the pair on top after games; your
##   best reign from ProgressService.view().king (designed empty state at 0);
## - TODAY: the daily challenge line and the first-win line before and after a win today
##   (ProgressService.record_match, local date);
## - Tournament: emits tournament_pressed; its line names an active cup's next round;
## - option tab_bar: Play · You · Locker under the docked PLAY, inside the safe area, >= 44 pt,
##   tab_pressed ids, red badges with text; in_match and locker_entry forwarded to You (a stand-in
##   with the Stage 4 You contract), its shot_action re-emitted by the board; the real You opens;
## - the top bar: a red badge on the player card for new shots / badges (and looks with
##   looks_dot), cleared after mark_seen; the card frame and your YOU plate in the Locker colour;
## - layout at 720x1280, 375x667 and 390x844 pt.
## Profile under user://swarm_test/s4-court-board/board/ (removed after). Exit 1 on any failure.
## Run: godot --headless --path . --fixed-fps 60 -s tools/court_board_s4_test.gd -- --mobile-runtime

const PlayerProfile = preload("res://scripts/player_profile.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const OpenPlayCourt = preload("res://scripts/open_play/open_play_court.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const YouScreen = preload("res://scripts/ui/you_screen.gd")
const ProgressService = preload("res://scripts/progress/progress_service.gd")
const ProgressBook = preload("res://scripts/progress/progress_book.gd")
const Daily = preload("res://scripts/progress/daily.gd")
const Locker = preload("res://scripts/progress/locker.gd")
const RedDot = preload("res://scripts/ui/red_dot.gd")
const MatchFormat = preload("res://scripts/match_format.gd")
const TEST_PARENT := "user://swarm_test/"
const PACKAGE_ROOT := "user://swarm_test/s4-court-board/"
const TEST_ROOT := "user://swarm_test/s4-court-board/board/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667), Vector2i(390, 844)]

## A You with the Stage 4 contract (setup(view, opts), signal shot_action), built in memory.
const STUB_YOU := """extends Control
signal closed
signal shot_action(kind: String, key: String, speed: float)
var got_opts := {}
func setup(_view: Dictionary, opts := {}) -> void:
	got_opts = opts.duplicate()
func _on_close() -> void:
	closed.emit()
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid(): cb.call()
	queue_free()
"""

var _fails := 0
var _checks := 0
var _events: Array = []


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


func _text_of(board: Node, node_name: String) -> String:
	var n: Node = board.find_child(node_name, true, false)
	return (n as Label).text if n is Label and is_instance_valid(n) else ""


func _new_board(court: RefCounted, opts := {}) -> Node:
	var board: Node = CourtBoard.new()
	board.setup(court, opts)
	board.play_pressed.connect(func() -> void: _events.append(["play", court.rule()]))
	board.tournament_pressed.connect(func() -> void: _events.append(["tournament"]))
	board.tab_pressed.connect(func(id: String) -> void: _events.append(["tab", id]))
	board.shot_action.connect(func(kind: String, key: String, speed: float) -> void: _events.append(["shot", kind, key, speed]))
	root.add_child(board)
	await _frames(4)
	return board


func _free(board: Node) -> void:
	if is_instance_valid(board):
		root.remove_child(board)
		board.queue_free()
	await _frames(2)


func _save_progress(edit: Callable) -> void:
	var p: Dictionary = PlayerProfile.get_progress()
	p = ProgressBook.empty() if p.is_empty() else ProgressBook.migrate(p)
	edit.call(p)
	_check(PlayerProfile.save_progress(p), "test progress saved")


## Every visible action inside the viewport and the safe area and >= 44 pt, captions fit; every
## label >= 14 pt; labels outside the scroller inside the screen.
func _layout(tag: String, screen: Control) -> void:
	var view: Rect2 = screen.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(screen.get_viewport())
	var ratio: float = float(root.size.x) / view.size.x
	var buttons := _buttons(screen, [])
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
		small = minf(small, l.get_theme_font_size("font_size") * ratio)
		if scroll == null or not scroll.is_ancestor_of(l):
			_check(view.grow(1).encloses(l.get_global_rect()), "%s label '%s' inside the screen" % [tag, l.text.left(24)])
	_check(small >= 14.0 - 0.01, "%s every text >= 14 pt (smallest %.1f pt)" % [tag, small])


## The Stage 3 guarantees with both switches: top bar at the top of the safe area, both switches
## between the scroller and PLAY, PLAY docked (above the tab bar when there is one).
func _docked(tag: String, board: Node) -> void:
	var safe: Rect2 = Layout.safe_rect(board.get_viewport())
	var bar: Rect2 = board._top_bar.get_global_rect()
	var play: Rect2 = _button(board, "PLAY").get_global_rect()
	var scroll_end: float = board._scroll.get_global_rect().end.y
	var rule_sw: Rect2 = board._rule_switch.get_global_rect()
	var rated_sw: Rect2 = board._switch.get_global_rect()
	_check(bar.position.y >= safe.position.y - 0.5 and bar.position.y <= safe.position.y + 40.0, "%s top bar at the top of the safe area" % tag)
	_check(rule_sw.position.y >= scroll_end - 0.5 and rule_sw.end.y <= rated_sw.position.y + 0.5 and rated_sw.end.y <= play.position.y + 0.5, "%s Split / Challenge then Rec / Rated, just above PLAY" % tag)
	if board._tabs != null:
		var tabs: Rect2 = board._tabs.get_global_rect()
		_check(tabs.position.y >= play.end.y - 0.5 and tabs.end.y <= safe.end.y + 0.5, "%s tab bar under PLAY, inside the safe area (%s)" % [tag, tabs])
		_check(play.end.y >= safe.end.y - 0.25 * safe.size.y, "%s PLAY still docked above the tabs" % tag)
	else:
		_check(play.end.y >= safe.end.y - 0.15 * safe.size.y, "%s PLAY docked at the bottom" % tag)
	var cup: Button = board._tournament
	_check(is_instance_valid(cup) and board._scroll.get_global_rect().grow(1).encloses(cup.get_global_rect()), "%s Tournament visible at scroll 0" % tag)


func _all_sizes(tag: String, board: Node) -> void:
	for size in SIZES:
		root.size = size
		await _frames(6)
		_layout("%s %s" % [tag, size], board)
		_docked("%s %s" % [tag, size], board)
	root.size = SIZES[0]
	await _frames(4)


func _run() -> void:
	var today := Time.get_date_string_from_system()
	# --- Split by default: today's board ---------------------------------------------------------
	var court: RefCounted = OpenPlayCourt.new(7)
	var board: Node = await _new_board(court)
	var fmt_name := MatchFormat.display_name(int(board.options.get("format", MatchFormat.SIDEOUT_7)))
	_check(board.current_rule() == OpenPlayCourt.RULE_SPLIT and court.rule() == OpenPlayCourt.RULE_SPLIT, "default rule: Split, court split")
	_check(board._rule_line.text == "Winners stay and split · %s, win by 2" % fmt_name, "split header rule line, as today (%s)" % board._rule_line.text)
	_check(_text_of(board, "RuleNote") == "Winners stay and split, off after two games", "split switch line in words")
	_check(board.find_child("Reign", true, false) == null, "split: no reign card")
	_check(PlayerProfile.get_value(CourtBoard.RULE_KEY, null) == null, "split by default writes nothing to the profile")
	_check(_button(board, "Split") != null and _button(board, "Challenge") != null and _button(board, "Rec") != null, "both switches present")
	await _all_sizes("board split", board)
	# --- Challenge ---------------------------------------------------------------------------------
	_press(board, "Challenge")
	await _frames(2)
	PlayerProfile.drop_cache()
	_check(court.rule() == OpenPlayCourt.RULE_CHALLENGE and int(PlayerProfile.get_value(CourtBoard.RULE_KEY, 0)) == OpenPlayCourt.RULE_CHALLENGE, "Challenge: court rule and profile")
	_check(board._rule_line.text.begins_with("Challenge court · "), "challenge header rule line (%s)" % board._rule_line.text)
	_check(_text_of(board, "RuleNote") == "Challenge court: winners stay together until beaten", "challenge switch line in words")
	_check(_text_of(board, "ReignLine") == "No reign yet: win to start one", "reign empty state (%s)" % _text_of(board, "ReignLine"))
	_check(_text_of(board, "BestReign") == "Your best reign: none yet. Hold the court to set one.", "best reign designed empty state")
	# Games without you: a pair holds the court
	var played: Array = court.play_unseen_games(3)
	board.refresh()
	await _frames(2)
	var reign: Dictionary = court.reign()
	var names: Dictionary = CourtBoard.names_by_id(court.board())
	var want := "REIGN · %s · %d %s in a row" % [CourtBoard.pair_text(reign.get("team", []), names), int(reign.get("games", 0)), "win" if int(reign.get("games", 0)) == 1 else "wins"]
	_check(played.size() == 3 and not reign.is_empty() and _text_of(board, "ReignLine") == want, "reign card after games: %s" % _text_of(board, "ReignLine"))
	_check(CourtBoard.reign_text({"team": ["a", "b"], "games": 3}, {"a": "Mara", "b": "Dex"}) == "REIGN · Mara & Dex · 3 wins in a row" and CourtBoard.reign_text({"team": ["a", "b"], "games": 1}, {"a": "Mara", "b": "Dex"}) == "REIGN · Mara & Dex · 1 win in a row", "reign wording, singular and plural")
	# Your best from progress
	_save_progress(func(p: Dictionary) -> void: p.king.best_reign = 3)
	board.refresh()
	await _frames(2)
	_check(int(ProgressService.view().king.best_reign) == 3 and _text_of(board, "BestReign") == "Your best reign: 3 wins", "your best reign from progress (%s)" % _text_of(board, "BestReign"))
	_check(CourtBoard.best_reign_text(1) == "Your best reign: 1 win", "best reign singular")
	await _all_sizes("board challenge", board)
	# PLAY applies the rule before the owner draws
	court.set_rule(OpenPlayCourt.RULE_SPLIT)
	_events.clear()
	_press(board, "PLAY")
	_check(_events.size() == 1 and _events[0] == ["play", OpenPlayCourt.RULE_CHALLENGE], "PLAY applies Challenge before play_pressed (%s)" % [_events])
	await _free(board)
	# A new board opens on the saved rule
	var court2: RefCounted = OpenPlayCourt.new(8)
	board = await _new_board(court2)
	_check(board.current_rule() == OpenPlayCourt.RULE_CHALLENGE and court2.rule() == OpenPlayCourt.RULE_CHALLENGE and board.find_child("Reign", true, false) != null, "a new board opens on the saved Challenge rule")
	_press(board, "Split")
	await _frames(2)
	PlayerProfile.drop_cache()
	_check(court2.rule() == OpenPlayCourt.RULE_SPLIT and int(PlayerProfile.get_value(CourtBoard.RULE_KEY, 1)) == OpenPlayCourt.RULE_SPLIT and board.find_child("Reign", true, false) == null, "Split again: court, profile, no reign card")
	# --- TODAY: daily challenge and first-win bonus ---------------------------------------------
	var challenge_text: String = str(Daily.challenge(Daily.today_id(today)).text)
	_check(_text_of(board, "DailyLine") == "Today's challenge: %s · Not yet" % challenge_text, "daily line before a game (%s)" % _text_of(board, "DailyLine"))
	_check(_text_of(board, "FirstWinLine") == "First win today: double Level progress", "first-win line before a win")
	var summary := {"mode": "open_play", "rated": false, "won": true, "left_early": false, "score": [7, 3], "target": 7,
		"format": 1, "partner": {}, "opponents": [], "points_won": 7, "points_lost": 3, "misses": {},
		"timing": {"PERFECT": 12, "GOOD": 4}, "longest_rally": 14, "minutes": 6.0, "date": today,
		"shots": {"DINK": {"used": 10, "perfect": 3, "landed": 10}}, "court_rule": 1, "event": ""}
	if Daily.today_id(today) == "rated": summary.rated = true
	var outcome: Dictionary = ProgressService.record_match(summary)
	_check(bool(outcome.get("first_win_bonus", false)) and bool(outcome.get("daily_done", false)), "the fake win today claims the first-win bonus and the challenge")
	board.refresh()
	await _frames(2)
	_check(_text_of(board, "DailyLine") == "Today's challenge: %s · Done" % challenge_text, "daily line after: Done (%s)" % _text_of(board, "DailyLine"))
	_check(_text_of(board, "FirstWinLine") == "First win bonus claimed today", "first-win line after a win today")
	var tomorrow := ProgressBook.view(PlayerProfile.get_progress(), "2099-01-01")
	_check(not bool(tomorrow.daily.first_win_claimed) and CourtBoard.first_win_text(tomorrow.daily) == "First win today: double Level progress", "another date: the bonus is open again (local date only)")
	# --- Tournament entry ------------------------------------------------------------------------
	_check(_text_of(board, "CupLine") == "Court 1 Cup · four pairs from this court", "cup line with no active cup")
	_events.clear()
	_press(board, "Tournament")
	_check(_events == [["tournament"]], "Tournament emits tournament_pressed")
	var cup: RefCounted = Tournament.new(5)
	_check(cup.start(), "a cup starts")
	PlayerProfile.set_value(CourtBoard.CUP_KEY, cup.to_dict())
	board.refresh()
	await _frames(2)
	var next: Dictionary = cup.next_match()
	var cup_names := {}
	for id in next.team_a + next.team_b: cup_names[str(id)] = str(cup.player(str(id)).name)
	var cup_want := "Court 1 Cup · Semifinal next: %s vs %s" % [CourtBoard.pair_text(next.team_a, cup_names), CourtBoard.pair_text(next.team_b, cup_names)]
	_check(_text_of(board, "CupLine") == cup_want and cup_want.contains("You & "), "active cup line: %s" % _text_of(board, "CupLine"))
	_check(CourtBoard.cup_line({"version": 99}) == "Court 1 Cup · four pairs from this court", "a bad saved cup falls back to the default line")
	# --- The real You still opens (Stage 3 setup) with in_match ---------------------------------
	board.options["in_match"] = true
	board.open_you()
	await _frames(3)
	_check(is_instance_valid(board._sub) and board._sub.get_script() == YouScreen, "the real You opens with options set")
	if is_instance_valid(board._sub): board._sub._on_close()
	await _frames(3)
	await _free(board)
	# --- Top bar dot and frame -------------------------------------------------------------------
	ProgressService.mark_seen("shots")
	ProgressService.mark_seen("badges")
	Locker.mark_seen(int(ProgressService.view().level))   # the win above may have opened looks
	var court3: RefCounted = OpenPlayCourt.new(9)
	board = await _new_board(court3)
	var card: Button = board._top_bar.get_node("Row/PlayerCard")
	_check(not RedDot.has_dot(card), "top bar: no badge with nothing new")
	_save_progress(func(p: Dictionary) -> void:
		p.seen.shots = ["PUNCH"]
		p.seen.badges = ["rally_10"])
	board.refresh()
	await _frames(3)
	var dot: Control = RedDot.dot_of(card)
	_check(dot != null and (dot.get_node("Text") as Label).text == "2", "top bar badge says 2 for a new shot and a new badge")
	var bar_h: float = board._top_bar.size.y
	_check(absf(bar_h - board._top_bar.bar_height(CourtBoard.scale_of(board.get_viewport().get_visible_rect().size))) < 1.0, "top bar keeps its height with the badge (%.0f)" % bar_h)
	_check(dot != null and Rect2(Vector2.ZERO, card.size).grow(1).encloses(Rect2(dot.position, dot.size)), "the badge sits inside the player card")
	ProgressService.mark_seen("shots")
	board.refresh()
	await _frames(3)
	dot = RedDot.dot_of(card)
	_check(dot != null and (dot.get_node("Text") as Label).text == "NEW", "after the shots are seen: NEW for the badge")
	ProgressService.mark_seen("badges")
	board.refresh()
	await _frames(3)
	_check(not RedDot.has_dot(card), "after mark_seen: the badge clears")
	# looks_dot: the board without a tab bar counts new looks on the card
	_save_progress(func(p: Dictionary) -> void: p.level = {"level": 12, "xp": 0})
	var looks: int = Locker.new_looks(12).size()
	board.refresh()
	await _frames(3)
	dot = RedDot.dot_of(card)
	_check(looks > 0 and dot != null and (dot.get_node("Text") as Label).text == RedDot.text_for(looks), "no tab bar: new looks on the card (%d)" % looks)
	# Locker colour: card frame and the YOU plate
	_check(Locker.equip("colour", "violet", 12), "violet equipped")
	board.refresh()
	await _frames(3)
	var violet := Locker.colour_of("violet")
	var frame := card.get_theme_stylebox("normal") as StyleBoxFlat
	_check(frame != null and frame.border_color == violet, "the card frame is the Locker colour")
	var you_plate: Node = null
	for row in board.find_children("*", "HBoxContainer", true, false):
		if row.has_meta("player") and str(row.get_meta("player")) == "You": you_plate = row.get_child(0)
	var plate_style := (you_plate as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat if you_plate is PanelContainer else null
	_check(plate_style != null and plate_style.border_color == violet and _texts(you_plate) == "YOU", "YOU row plate framed in the Locker colour, YOU kept")
	await _free(board)
	# --- tab_bar option -------------------------------------------------------------------------
	var court4: RefCounted = OpenPlayCourt.new(10)
	_save_progress(func(p: Dictionary) -> void: p.seen.shots = ["PUNCH", "ROLL_VOLLEY"])
	board = await _new_board(court4, {"tab_bar": true, "in_match": true})
	var tabs: Control = board._tabs
	_check(tabs != null and ["play", "you", "locker"].all(func(id): return tabs.tab_button(id) != null), "tab_bar: three tabs")
	_check(tabs != null and tabs.selected == "play", "the Play tab is selected")
	card = board._top_bar.get_node("Row/PlayerCard")
	dot = RedDot.dot_of(card)
	_check(dot != null and (dot.get_node("Text") as Label).text == "2", "with a Locker tab the card counts shots only (no looks)")
	var you_dot: Control = RedDot.dot_of(tabs.tab_button("you"))
	var locker_dot: Control = RedDot.dot_of(tabs.tab_button("locker"))
	_check(you_dot != null and (you_dot.get_node("Text") as Label).text == "2", "You tab badge: 2 new shots")
	_check(locker_dot != null and (locker_dot.get_node("Text") as Label).text == RedDot.text_for(looks), "Locker tab badge: new looks")
	_check(not RedDot.has_dot(tabs.tab_button("play")), "Play tab: no badge")
	await _all_sizes("board with tabs", board)
	_events.clear()
	tabs.tab_button("you").pressed.emit()
	tabs.tab_button("locker").pressed.emit()
	tabs.tab_button("play").pressed.emit()
	_check(_events == [["tab", "you"], ["tab", "locker"]], "tab_pressed ids for you and locker only (%s)" % [_events])
	# in_match and locker_entry forwarded to You; shot_action re-emitted
	var stub := GDScript.new()
	stub.source_code = STUB_YOU
	_check(stub.reload() == OK, "stand-in You compiles")
	board.you_script = stub
	board.open_you()
	await _frames(3)
	var you: Node = board._sub
	_check(is_instance_valid(you) and bool(you.got_opts.get("in_match", false)) and you.got_opts.get("locker_entry", true) == false, "You gets in_match true and locker_entry false (%s)" % (you.got_opts if is_instance_valid(you) else {}))
	_events.clear()
	if is_instance_valid(you): you.shot_action.emit("trial", "PUNCH", 1.0)
	_check(_events == [["shot", "trial", "PUNCH", 1.0]], "the board re-emits You's shot_action (%s)" % [_events])
	board.open_you()
	_check(board._sub == you, "only one You at a time")
	tabs.tab_button("you").pressed.emit()
	_check(_events.size() == 1, "tabs do nothing while You is open")
	if is_instance_valid(you): you._on_close()
	await _frames(3)
	_check(not is_instance_valid(board._sub), "the stand-in You closes back to the board")
	await _free(board)
	board = await _new_board(OpenPlayCourt.new(11))
	board.you_script = stub
	board.open_you()
	await _frames(2)
	_check(is_instance_valid(board._sub) and board._sub.got_opts.get("locker_entry", false) == true and board._sub.got_opts.get("in_match", true) == false, "no tab bar, not in a match: locker_entry true, in_match false")
	if is_instance_valid(board._sub): board._sub._on_close()
	await _frames(2)
	await _free(board)
	_finish()


func _finish() -> void:
	OpenPlayCourt.reset_session()
	_remove_dir(TEST_ROOT)
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test profile removed")
	DirAccess.remove_absolute(PACKAGE_ROOT)   # only when empty
	DirAccess.remove_absolute(TEST_PARENT)    # only when no other package's folder is left
	print("COURT BOARD S4  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
