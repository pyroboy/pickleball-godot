extends SceneTree
## Open play screens (docs/GAME_INTERFACE_UPDATE.md Stage 2: the court board and the matchup),
## driven through the real flow from scenes/title.tscn:
## title -> Open play -> board (Back closes it) -> PLAY -> matchup, "Tap when ready" disabled
## while the court loads -> enabled -> tap -> the match has OpenPlay, open_play_active and the
## lineup's names on the identity cues; the match is ended through the ledger -> the result screen
## (Stage 3: this game's outcome from MatchStats, Rec court) -> Back -> board with the result on
## top -> PLAY -> matchup (ready at once) -> tap -> same game instance, 0-0, the new lineup; ms
## from each tap to the next first serve (CHECK 2 in the real flow). Game 2 ends -> result ->
## Result card -> Back -> result -> ONE MORE -> matchup -> game 3 -> result -> Court board ->
## board; then Leave court -> the title -> board with the results -> PLAY -> ready -> Back
## (back to the board) -> PLAY -> Back while loading -> the title drains the load and quits.
## Layout of board and matchup at 720x1280 and a 375x667 pt phone, on the title and in the
## match: every button inside the viewport and the safe area, >= 44 pt, captions fit; body text
## >= 14 pt; the main action docked at the bottom. One play-log entry per open play game (mode
## "open_play", a format key) in the test folder user://swarm_test/s2-open-play-screens/
## (deleted afterwards), and one "progress" line per game (MatchStats, added by this test after
## the load as game.gd adds none under autoplay). Never writes the real user:// and never calls Settings.set_value: the
## four seats are AI (RuntimePolicy.autoplay while the match loads, so the human seat plays
## itself), gameplay settings pinned (RuntimePolicy.pin_settings). The play log recorder is
## added by this test after the load, as game.gd adds none under autoplay.
## Stage 3 (s3-home): the board carries the top bar, the Rec / Rated switch, ratings beside the
## styles (only through rating_brand.gd) and a TODAY card; game 1 is Rec, then Rated is switched
## on the in-match board, so games 2 and 3 are Rated (RATED tag on board and matchup, the lineup's
## rated, game.rated_match, the result's RATED tag), and Rec is switched back before Leave court.
## Stage 4 (s4-cup-screens): after game 3, the Court 1 Cup through the real match: the board's
## Tournament entry (its tournament_pressed when the board has it) -> the tournament screen, the
## cup saved in cup_active -> PLAY SEMIFINAL -> the matchup with the round -> the semifinal (won)
## -> the result with the cup line -> ONE MORE -> the tournament screen -> PLAY FINAL -> the final
## (lost) -> silver: the medal recorded once, cup_active cleared, the medal reward as a toast after
## the reveal; ONE MORE -> NEW CUP. Then two challenge-court games won in a row record the reign
## (king.best_reign 1, then 2 with the record reward as a toast), and a fake outcome's rewards show
## as toasts and pop-ups after the reveal. Test folder user://swarm_test/s4-cup-screens/.
## Run: godot --headless --path . --fixed-fps 60 -s tools/open_play_screens_test.gd -- --mobile-runtime

const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const OpenPlayCourt = preload("res://scripts/open_play/open_play_court.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const MatchupCard = preload("res://scripts/ui/matchup_card.gd")
const ResultScreen = preload("res://scripts/ui/result_screen.gd")
const ProgressService = preload("res://scripts/progress/progress_service.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")
const TournamentScreen = preload("res://scripts/ui/tournament_screen.gd")
const RewardToast = preload("res://scripts/ui/reward_toast.gd")
const RewardPopup = preload("res://scripts/ui/reward_popup.gd")
const MAIN_CAPTIONS := ["PLAY", "Tap when ready"]
const BACK_CAPTIONS := ["Back", "Leave court", "Menu"]
const TITLE := "res://scenes/title.tscn"
const GAME := "res://scenes/game.tscn"
const TEST_PARENT := "user://swarm_test/"
const TEST_ROOT := "user://swarm_test/s4-cup-screens/open_play/"
const PKG_ROOT := "user://swarm_test/s4-cup-screens/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667)]

var _title: Node
var _game: Node
var _fails := 0
var _checks := 0
var _serves := 0
var _numbers: Dictionary = {}
var _gate_draws := 0
var stand_in: Node
var _games_total := 0


## Headless has no renderer, so RenderingServer never sends frame_pre_draw / frame_post_draw.
## MatchEntryGate (the title's real entry path) waits for drawn frames; while a gate is up this
## node stands in for the draw loop, one pre/post pair per frame. Nothing else is driven.
class DrawStandIn extends Node:
	var test
	func _process(_delta: float) -> void:
		if get_tree().root.get_node_or_null("MatchEntryGate") == null: return
		test._gate_draws += 1
		RenderingServer.frame_pre_draw.emit()
		RenderingServer.frame_post_draw.emit()


func _initialize() -> void:
	_remove_dir(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	RuntimePolicy.autoplay = true
	RuntimePolicy.pin_settings = true
	OpenPlayCourt.reset_session()
	root.size = SIZES[0]
	stand_in = DrawStandIn.new()
	stand_in.test = self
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


func _press(node: Node, caption: String) -> bool:
	for b in _buttons(node, []):
		if b.text == caption:
			if b.disabled:
				_check(false, "button '%s' enabled" % caption)
				return false
			b.pressed.emit()
			return true
	_check(false, "button '%s' found" % caption)
	return false


func _button(node: Node, caption: String) -> Button:
	for b in _buttons(node, []):
		if b.text == caption: return b
	return null


## Layout of one screen at the current window size (window sized in points).
func _layout(tag: String, screen: Control) -> void:
	var view: Rect2 = screen.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(screen.get_viewport())
	var ratio: float = float(root.size.x) / view.size.x
	var pixel := UiTheme.pixel_font()
	var scroll: ScrollContainer = screen._scroll
	var buttons := _buttons(screen, [])
	var is_board: bool = screen.get_script() == CourtBoard
	# board: top bar (card, Settings), Tournament, Split, Challenge, Rec, Rated, Back, PLAY (s4-court-board)
	var want := 9 if is_board else 2
	_check(buttons.size() == want, "%s %d actions (%s)" % [tag, want, buttons.map(func(b): return b.text)])
	for b in buttons:
		var r: Rect2 = b.get_global_rect()
		_check(view.grow(1).encloses(r) and safe.grow(1).encloses(r), "%s '%s' inside viewport and safe area (%s)" % [tag, b.text, r])
		_check(b.size.y * ratio >= 44.0, "%s '%s' touch target %.1f pt" % [tag, b.text, b.size.y * ratio])
		var fsize: int = b.get_theme_font_size("font_size")
		var font: Font = b.get_theme_font("font")
		var text_w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var box: StyleBox = b.get_theme_stylebox("normal")
		var room: float = b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
		_check(font == pixel and text_w <= room + 0.5, "%s '%s' pixel caption fits (%.0f of %.0f)" % [tag, b.text, text_w, room])
	var mains := buttons.filter(func(b): return b.text in MAIN_CAPTIONS)
	var backs := buttons.filter(func(b): return b.text in BACK_CAPTIONS)
	_check(mains.size() == 1 and backs.size() == 1, "%s one main action and one Back" % tag)
	if mains.size() == 1 and backs.size() == 1:
		var main: Button = mains[0]
		_check(main.get_global_rect().end.y >= safe.end.y - 0.15 * safe.size.y, "%s main action '%s' docked at the bottom (ends %.0f of %.0f)" % [tag, main.text, main.get_global_rect().end.y, safe.end.y])
		_check(absf(backs[0].get_global_rect().end.y - main.get_global_rect().end.y) < 1.5, "%s Back beside the main action" % tag)
		_check(scroll.get_global_rect().end.y <= main.get_global_rect().position.y + 0.5, "%s the scroller ends above the dock" % tag)
		if is_board:
			var sw: Rect2 = screen._switch.get_global_rect()
			_check(sw.position.y >= scroll.get_global_rect().end.y - 0.5 and sw.end.y <= main.get_global_rect().position.y + 0.5, "%s Rec / Rated switch between the scroller and PLAY" % tag)
			var bar: Rect2 = screen._top_bar.get_global_rect()
			_check(bar.position.y >= safe.position.y - 0.5 and bar.position.y <= safe.position.y + 40.0 and bar.end.y <= scroll.get_global_rect().position.y, "%s top bar at the top of the safe area (%s)" % [tag, bar])
	var small := 999.0
	for l in _labels(screen, []):
		var pt: float = l.get_theme_font_size("font_size") * ratio
		small = minf(small, pt)
		if not scroll.is_ancestor_of(l):
			_check(view.grow(1).encloses(l.get_global_rect()), "%s label '%s' inside the screen" % [tag, l.text.left(24)])
	_check(small >= 14.0 - 0.01, "%s every text >= 14 pt (smallest %.1f pt)" % [tag, small])
	_rating_words(tag, screen)
	print("  %s ratio=%.3f scroll content %.0f in %.0f" % [tag, ratio, scroll.get_child(0).get_combined_minimum_size().y, scroll.size.y])


## The rating shows only through rating_brand.gd: every label with its name is the top bar's
## brand label, a row's "NAME 3.00" (Brand.value_text), the Rated switch line or the stake line.
func _rating_words(tag: String, screen: Node) -> void:
	var value := RegEx.create_from_string("^" + Brand.NAME + " \\d+\\.\\d{%d}$" % Brand.DECIMALS)
	var allowed := [CourtBoard.WORDS.rated_note % Brand.NAME, MatchupCard.stake_text(CourtBoard.you_view())]
	var bad: Array = []
	for l in _labels(screen, []):
		if not l.text.contains(Brand.NAME): continue
		if l.has_meta("brand") or l.text in allowed: continue
		var tail: String = l.text.get_slice(" · ", l.text.get_slice_count(" · ") - 1)
		if value.search(tail) == null: bad.append(l.text)
	_check(bad.is_empty(), "%s rating only through rating_brand (%s)" % [tag, bad])


func _layout_both(tag: String, screen_of: Callable) -> void:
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


func _player_rows(node: Node, out: Array) -> Array:
	for c in node.get_children():
		if c is HBoxContainer and c.has_meta("player"): out.append(c)
		_player_rows(c, out)
	return out


func _has_portrait(row: Node) -> bool:
	for c in row.get_children():
		if c.has_meta("portrait"):
			for t in c.get_children():
				if t is TextureRect and t.texture is AtlasTexture and (t.texture as AtlasTexture).atlas != null: return true
	return false


func _row_tag(row: Node) -> String:
	var plate: Node = row.get_child(row.get_child_count() - 1)
	return (plate.get_child(0) as Label).text if plate is PanelContainer and plate.get_child_count() > 0 else ""


## Waits for cond: at least max_frames frames, and at least as long in wall-clock time
## (--fixed-fps frames run faster than real time; threaded loads take real time).
func _wait_for(cond: Callable, max_frames: int) -> bool:
	var deadline := Time.get_ticks_msec() + int(max_frames * 1000.0 / 60.0)
	var i := 0
	while i < max_frames or Time.get_ticks_msec() < deadline:
		if cond.call(): return true
		await process_frame
		i += 1
	return bool(cond.call())


## Ends the match through the ledger (as tools/lineup_swap_test.gd): the serving team stands one
## point from the target, then wins the live rally through the real scorer. want_team >= 0: the
## other team loses its serve first (rallies won by want_team) until want_team serves.
func _force_match_over(want_team := -1) -> bool:
	var ds = _game.doubles_state
	for i in 60 * 60:
		await process_frame
		if _game.match_over: return true
		if _game.game_state == _game.GameState.PLAYING and _game.rally_scorer.get("_active") == true:
			var t: int = int(ds.serving_team)
			if want_team >= 0 and t != want_team:
				_game.rally_scorer._emit({"valid": false, "winner": want_team, "reason": "OUT_OF_BOUNDS", "detail": "open play screens test: side out"})
				for k in 30:
					await process_frame
					if _game.rally_scorer.get("_active") != true: break
				continue
			ds.scores[t] = int(ds.target_score) - 1
			ds.scores[1 - t] = 0
			ds.ends_changed = true
			_game.rally_scorer._emit({"valid": false, "winner": t, "reason": "OUT_OF_BOUNDS", "detail": "open play screens test"})
			for k in 30:
				await process_frame
				if _game.match_over: return true
	return _game.match_over


func _names_on_cues(l: Dictionary) -> bool:
	var tags: Array = []
	for row in _game.identity_cues.rows: tags.append(row.names[0])
	for seat in [1, 2, 3]:
		if not tags.has(str(l.actors[seat].name).to_upper()): return false
	return true


func _progress_lines() -> Array:
	return PlayerProfile.read_play_log().filter(func(e): return str(e.get("event", "")) == "progress" and str(e.get("mode", "")) == "open_play")


## The result screen at both sizes: its three actions inside the viewport and the safe area,
## >= 44 pt, ONE MORE docked at the bottom with the options above it, text >= 14 pt.
func _result_layout_both(tag: String, screen_of: Callable) -> void:
	for size in SIZES:
		root.size = size
		await _frames(6)
		var screen: Control = screen_of.call()
		if screen == null:
			_check(false, "%s %s screen present" % [tag, size])
			continue
		var t := "%s %s" % [tag, size]
		var view: Rect2 = screen.get_viewport().get_visible_rect()
		var safe: Rect2 = Layout.safe_rect(screen.get_viewport())
		var ratio: float = float(root.size.x) / view.size.x
		var buttons := _buttons(screen, [])
		_check(buttons.map(func(b): return b.text) == ["Court board", "Result card", "ONE MORE"], "%s actions (%s)" % [t, buttons.map(func(b): return b.text)])
		for b in buttons:
			var r: Rect2 = b.get_global_rect()
			_check(view.grow(1).encloses(r) and safe.grow(1).encloses(r) and b.size.y * ratio >= 44.0, "%s '%s' inside the safe area, %.1f pt" % [t, b.text, b.size.y * ratio])
		if buttons.size() == 3:
			_check(buttons[2].get_global_rect().end.y >= safe.end.y - 0.15 * safe.size.y, "%s ONE MORE docked at the bottom" % t)
		var small := 999.0
		for l in _labels(screen, []): small = minf(small, l.get_theme_font_size("font_size") * ratio)
		_check(small >= 14.0 - 0.01, "%s every text >= 14 pt (smallest %.1f pt)" % [t, small])
	root.size = SIZES[0]
	await _frames(4)


func _open_play_entries() -> Array:
	return PlayerProfile.read_play_log().filter(func(e): return str(e.get("event", "")) == "match" and str(e.get("mode", "")) == "open_play")


func _overlay() -> Node:
	return _title._overlay if is_instance_valid(_title) and is_instance_valid(_title._overlay) else null


func _run() -> void:
	_title = (load(TITLE) as PackedScene).instantiate()
	root.add_child(_title)
	current_scene = _title
	await _frames(20)
	# --- The title row ---------------------------------------------------------------
	var kids: Array = _title._content.get_children()
	var at: int = kids.find(_title._play)
	_check(at >= 0 and kids[at + 1] == _title._play_note and kids[at + 2] == _title._open_play and kids[at + 3] == _title._open_play_note, "Open play row sits under PLAY DOUBLES and its note")
	_check(_title._open_play.text == "Open play" and _title._open_play_note.text == "Six AI regulars · partner drawn · games to 7", "Open play caption and note")
	_check(_title._buttons.has(_title._open_play), "Open play is in _buttons (loading disables it)")
	# --- Board on the title ----------------------------------------------------------
	var t0 := Time.get_ticks_usec()
	_press(_title._content, "Open play")
	_numbers["board_open_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	await _frames(6)
	var board: Node = _overlay()
	_check(board != null and board.get_script() == CourtBoard and board.get_parent() == _title, "Open play opens the court board in the title's _overlay")
	if board == null:
		_finish()
		return
	var text := _texts(board)
	_check(text.contains("Court 1 · AI level Easy"), "court name and AI level")
	_check(text.contains("Winners stay and split · Side-out to 7, win by 2"), "rule and format line")
	var rows := _player_rows(board, [])
	_check(rows.size() == 7, "who is here: you and six regulars (%d)" % rows.size())
	var you_rows := rows.filter(func(r): return str(r.get_meta("player")) == "You")
	var reg_rows := rows.filter(func(r): return str(r.get_meta("player")) != "You")
	_check(you_rows.size() == 1 and _row_tag(you_rows[0]) == "YOU" and _texts(you_rows[0]).contains(Brand.UNRATED), "YOU row first-time: Unrated")
	_check(reg_rows.all(func(r): return _has_portrait(r)), "every regular has a look portrait (card atlas head)")
	_check(reg_rows.all(func(r): return _row_tag(r) == "AI"), "every regular carries the AI tag")
	var court: RefCounted = OpenPlayCourt.current()
	var regs: Array = court.regulars()
	_check(regs.all(func(p): return text.contains(str(p.name)) and text.contains(str(p.style_name))), "names and style names shown")
	_check(regs.all(func(p): return text.contains("%s · %s" % [p.style_name, CourtBoard.regular_rating_text(float(p.rating))])), "each regular's rating beside the style (RatingBrand)")
	_check(not board._rated_tag.visible and board.find_child("SwitchNote", true, false).text == "Rec · nothing counts", "Rec court by default: no RATED tag, the Rec line")
	_check(board.find_child("TodayLine", true, false) != null and board.find_child("TodayLine", true, false).text == "No games yet today", "TODAY: designed empty state")
	_check(text.contains("Your paddle is not in yet"), "rack: your paddle not in yet")
	_check(board.find_child("ResultsEmpty", true, false) != null, "results: designed empty state")
	_check(board.find_child("OnCourt", true, false) != null, "who is on court shown")
	await _layout_both("title board", func(): return _overlay())
	root.get_node("PauseController")._handle_back_request()
	await _frames(3)
	_check(_overlay() == null, "Back closes the board on the title")
	_check(not _title._loading, "no load started")
	_press(_title._content, "Open play")
	await _frames(4)
	# --- PLAY -> matchup while loading -------------------------------------------------
	_press(_overlay(), "PLAY")
	await _frames(2)
	var matchup: Node = _overlay()
	_check(matchup != null and matchup.get_script() == MatchupCard, "PLAY shows the matchup in _overlay")
	if matchup == null:
		_finish()
		return
	_check(court.is_paddle_in() and court.next_game_has_you(), "paddle in, you are on court next")
	_check(_title._loading and _title._open_play_loading, "the court loads under the matchup")
	_check(bool(get_meta("local_doubles", false)) and has_meta("open_play_lineup"), "tree meta local_doubles and open_play_lineup set")
	var lineup_1: Dictionary = (get_meta("open_play_lineup") as Dictionary).duplicate(true)
	_check(int(lineup_1.get("format", -1)) == 1, "lineup format side-out to 7 (setting 0 -> 1)")
	var ready_b: Button = _button(matchup, "Tap when ready")
	_check(ready_b != null and ready_b.disabled, "Tap when ready disabled while loading")
	_check(matchup._status.text.begins_with("Loading the court…"), "status says Loading the court…")
	_check(_player_rows(matchup, []).size() == 4, "matchup shows four players")
	_check(matchup.find_child("PartnerNote", true, false) != null and _texts(matchup).contains("Partner, drawn at random"), "partner labelled drawn at random")
	var mtext := _texts(matchup)
	_check(mtext.contains("YOUR TEAM") and mtext.contains("OPPONENTS") and mtext.contains("Court 1 · Side-out to 7, win by 2 · Winners stay and split"), "teams and the court and rules line")
	for seat in [1, 2, 3]:
		_check(mtext.contains(str(lineup_1.actors[seat].name)), "matchup names %s" % lineup_1.actors[seat].name)
	await _layout_both("title matchup (loading)", func(): return _overlay())
	var t_ready := Time.get_ticks_msec()
	var got_ready: bool = await _wait_for(func(): return is_instance_valid(matchup) and matchup.is_ready(), 60 * 60)
	_check(got_ready, "the matchup turns ready when the court is loaded")
	_numbers["load_after_layout_ms"] = Time.get_ticks_msec() - t_ready
	await _frames(10)
	_check(current_scene == _title and is_instance_valid(_title), "no auto-enter: still on the title")
	_check(ready_b != null and not ready_b.disabled, "Tap when ready enabled")
	# --- Tap -> the match ------------------------------------------------------------------
	var t_tap := Time.get_ticks_usec()
	_press(matchup, "Tap when ready")
	var in_match: bool = await _wait_for(func(): return current_scene != null and current_scene.scene_file_path == GAME and current_scene.get("open_play_node") != null, 60 * 60)
	_check(in_match, "tap enters the match (MatchEntryGate drew %d stand-in frames)" % _gate_draws)
	if not in_match:
		var cs: Node = current_scene
		print("  scene=%s file=%s open_play_node=%s doubles=%s status=%s prewarm=%s" % [cs, cs.scene_file_path if cs else "", cs.get("open_play_node") if cs else null, cs.get("doubles_mode") if cs else null, _title._status.text if is_instance_valid(_title) else "-", _title._aim_prewarm_report if is_instance_valid(_title) else {}])
	if not in_match:
		_finish()
		return
	_game = current_scene
	# From here the play log may write (to the test folder): autoplay off, settings stay pinned.
	RuntimePolicy.autoplay = false
	if _game.get_node_or_null("PlayLog") == null:
		var log_node: Node = preload("res://scripts/play_log_recorder.gd").new()
		log_node.name = "PlayLog"
		_game.add_child(log_node)
		log_node.setup(_game)
	if _game.get_node_or_null("MatchStats") == null:
		var stats: Node = load("res://scripts/progress/match_stats.gd").new()
		stats.name = "MatchStats"
		_game.add_child(stats)
		stats.setup(_game)
	_game.game_serve.serve_launched.connect(func(_t): _serves += 1)
	_check(_game.get_node_or_null("OpenPlay") != null and bool(_game.open_play_active), "the match has OpenPlay and open_play_active")
	_check(_names_on_cues(lineup_1), "the lineup's names on the identity cues")
	var first: bool = await _wait_for(func(): return _serves > 0, 60 * 40)
	_numbers["title_tap_to_first_serve_ms"] = (Time.get_ticks_usec() - t_tap) / 1000.0
	_check(first, "first serve after the tap")
	var instance_id := _game.get_instance_id()
	# --- Game 1 ends -> the result -> Court board -> the board -----------------------------
	_check(await _force_match_over(), "game 1 over through the ledger")
	var op: Node = _game.open_play_node
	var shown: bool = await _wait_for(func(): return is_instance_valid(op._result), 60 * 5)
	_check(shown and op.is_open() and not is_instance_valid(op._board), "the result screen shows after the game, not the board (is_open)")
	if not shown:
		_finish()
		return
	_check(op._layer.layer > 1 and op._layer.layer < 100, "result layer %d: above the HUD, below the pause menu" % op._layer.layer)
	var results: Array = court.board().results
	var last: Dictionary = results.back()
	_check((last.team_a + last.team_b).has("you"), "this game recorded in the court")
	var you_won: bool = int(last.winner) == 0
	var rtext := _texts(op._result)
	_check(rtext.contains("YOU WON" if you_won else "YOU LOST") and rtext.contains("%d-%d" % [int(last.score[0]), int(last.score[1])]), "result word and score match the court (%s)" % rtext.left(60).replace("\n", " | "))
	_check(op._result.info.get("outcome", {}).get("counted", false) == true and ProgressService.last_summary.get("mode") == "open_play", "the result carries this game's outcome (MatchStats -> ProgressService)")
	_check(op._result.find_child("RecLine", true, false) != null and op._result.find_child("RatingStep", true, false) == null, "Rec court: no rating change on the result")
	_check(_progress_lines().size() == 1, "one progress line in the play log after game 1 (%d)" % _progress_lines().size())
	await _result_layout_both("match result", func(): return op._result)
	_check(op.handle_back() and is_instance_valid(op._board) and not is_instance_valid(op._result), "Back on the result opens the board")
	await _frames(3)
	var card: Node = op._board.find_child("YourGame", true, false)
	var card_text := _texts(card) if card != null else ""
	_check(card != null and card_text.contains("YOUR GAME") and (card_text.contains("WON") or card_text.contains("LOST")) and card_text.contains("%d-%d" % [int(last.score[0]), int(last.score[1])]), "board: this game's card on top (%s)" % card_text.replace("\n", " | "))
	_check(_button(op._board, "Leave court") != null, "Leave court on the board")
	await _layout_both("match board", func(): return op._board)
	var entries := _open_play_entries()
	_check(entries.size() == 1 and str(entries[0].get("format", "")) == "sideout7", "one open_play play-log entry with format key (%s)" % [entries])
	_check(not op.handle_back(), "Back on the board: false (the pause menu opens)")
	_check(op._board.find_child("TodayLine", true, false).text == "1 game · %d %s" % [1 if you_won else 0, "win" if you_won else "wins"], "TODAY after game 1 (%s)" % op._board.find_child("TodayLine", true, false).text)
	# --- Rated on the in-match board: the next games count -------------------------------
	_check(not bool(lineup_1.get("rated", true)) and not bool(_game.rated_match), "game 1 was Rec (lineup and game)")
	_press(op._board, "Rated")
	await _frames(2)
	PlayerProfile.drop_cache()
	_check(op._board._rated_tag.visible and court.is_rated() and PlayerProfile.get_value("open_play_rated", false) == true, "Rated: RATED tag on the board, court rated, saved in the profile")
	_check(_texts(op._board).contains("Each regular plays at their own level") and _texts(op._board).contains(CourtBoard.WORDS.rated_note % Brand.NAME), "Rated header and switch lines")
	# You from the player card on the in-match board; Escape closes it without the pause menu.
	op._board._top_bar.get_node("Row/PlayerCard").pressed.emit()
	await _frames(3)
	_check(is_instance_valid(op._board._sub) and op._board._sub.get_script() == preload("res://scripts/ui/you_screen.gd"), "match board: the player card opens You on the board's layer")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await _frames(3)
	var pc: Node = root.get_node("PauseController")
	_check(not is_instance_valid(op._board._sub) and is_instance_valid(op._board) and not is_instance_valid(pc._menu) and not paused, "match board: Escape closes You, no pause menu")
	_press(op._board._top_bar, "Settings")
	await _frames(3)
	_check(is_instance_valid(op._board._sub) and op._board._sub is CanvasLayer, "match board: Settings opens the settings panel")
	if is_instance_valid(op._board._sub): op._board._sub._on_close()
	await _frames(3)
	_check(not is_instance_valid(op._board._sub) and is_instance_valid(op._board) and not paused, "match board: the settings panel closes back to the board")
	# --- PLAY -> matchup ready at once -> tap ---------------------------------------------
	_press(op._board, "PLAY")
	await _frames(3)
	_check(is_instance_valid(op._matchup) and op._matchup.is_ready(), "match: PLAY shows the matchup, ready at once")
	if is_instance_valid(op._matchup):
		var stake: Node = op._matchup.find_child("Stake", true, false)
		_check(op._matchup.find_child("RatedTag", true, false) != null and stake != null and stake.text.begins_with("Rating at stake · ") and stake.text.contains("Placement game 1 of 5"), "Rated matchup: RATED tag and the rating at stake (%s)" % (stake.text if stake else "-"))
	var b2: Button = _button(op._matchup, "Tap when ready") if is_instance_valid(op._matchup) else null
	_check(b2 != null and not b2.disabled, "match: Tap when ready enabled at once")
	await _layout_both("match matchup", func(): return op._matchup)
	_check(op.handle_back() and is_instance_valid(op._board) and not is_instance_valid(op._matchup), "Back on the matchup returns to the board")
	await _frames(3)
	_press(op._board, "PLAY")
	await _frames(3)
	var lineup_2: Dictionary = op._lineup.duplicate(true)
	_check(bool(lineup_2.get("rated", false)), "the Rated lineup carries rated true")
	_serves = 0
	var t2 := Time.get_ticks_usec()
	_press(op._matchup, "Tap when ready")
	var swap_ms := (Time.get_ticks_usec() - t2) / 1000.0
	await _frames(2)
	_check(is_instance_valid(_game) and _game.get_instance_id() == instance_id and current_scene == _game, "same game instance, no scene change")
	_check(_game.score_left == 0 and _game.score_right == 0 and not _game.match_over, "score 0-0")
	_check(not op.is_open(), "board and matchup gone")
	_check(_names_on_cues(lineup_2), "the new lineup's names on the identity cues")
	_check(bool(_game.rated_match), "game 2 plays as a Rated match (game.rated_match)")
	var second: bool = await _wait_for(func(): return _serves > 0, 60 * 40)
	_numbers["check2_tap_to_first_serve_ms"] = (Time.get_ticks_usec() - t2) / 1000.0
	_numbers["check2_tap_handler_ms"] = swap_ms
	_check(second, "next first serve after the tap, no loading")
	# --- Game 2 ends -> result -> Result card -> Back -> result -> ONE MORE -> next game ----------
	_check(await _force_match_over(), "game 2 over")
	shown = await _wait_for(func(): return is_instance_valid(op._result), 60 * 5)
	_check(shown, "the result again after game 2")
	if shown: _check(op._result.find_child("RatedTag", true, false) != null and bool(op._result.info.get("rated", false)), "game 2's result carries the RATED tag")
	entries = _open_play_entries()
	_check(entries.size() == 2 and entries.all(func(e): return str(e.get("format", "")) in ["sideout7", "rally7"]), "two open_play entries, one per game (%d)" % entries.size())
	_check(_progress_lines().size() == 2, "two progress lines, one per game (%d)" % _progress_lines().size())
	if not shown:
		_finish()
		return
	_press(op._result, "Result card")
	await _frames(4)
	_check(is_instance_valid(op._card) and is_instance_valid(op._result) and op._card.get_index() > op._result.get_index(), "Result card shows the card over the result")
	var ctext := _texts(op._card) if is_instance_valid(op._card) else ""
	_check(ctext.contains("Take a screenshot") and not ctext.contains(Brand.NAME), "card: hint, nothing about the rating on a Rec court before placement")
	_check(op.handle_back() and not is_instance_valid(op._card) and is_instance_valid(op._result), "Back on the card returns to the result")
	_press(op._result, "Result card")
	await _frames(3)
	op._card.closed.emit()
	await _frames(2)
	_check(not is_instance_valid(op._card) and is_instance_valid(op._result), "a tap on the card closes it")
	_press(op._result, "ONE MORE")
	await _frames(3)
	_check(is_instance_valid(op._matchup) and op._matchup.is_ready() and not is_instance_valid(op._result), "ONE MORE: paddle in, the matchup of who you play next, ready at once")
	_check(court.is_paddle_in() and court.next_game_has_you(), "ONE MORE put your paddle in")
	_serves = 0
	_press(op._matchup, "Tap when ready")
	await _frames(2)
	_check(not op.is_open() and _game.score_left == 0 and _game.score_right == 0, "ONE MORE -> next game, 0-0")
	_check(await _wait_for(func(): return _serves > 0, 60 * 40), "game 3 serves")
	_check(await _force_match_over(), "game 3 over")
	shown = await _wait_for(func(): return is_instance_valid(op._result), 60 * 5)
	_check(shown, "the result after game 3")
	_press(op._result, "Court board")
	await _frames(3)
	_check(is_instance_valid(op._board) and not is_instance_valid(op._result), "Court board on the result opens the board")
	_check(op._board._rated_tag.visible, "the board is still Rated after game 3")
	_press(op._board, "Rec")
	await _frames(2)
	PlayerProfile.drop_cache()
	_check(not op._board._rated_tag.visible and not court.is_rated() and PlayerProfile.get_value("open_play_rated", true) == false, "Rec again: no RATED tag, court Rec, saved")
	_games_total = 3
	if not await _cup_flow(op, court):
		_finish()
		return
	if not await _king_flow(op, court):
		_finish()
		return
	await _fake_rewards(op)
	_check(op.handle_back() and is_instance_valid(op._board), "back to the board before Leave court")
	await _frames(3)
	# --- Leave court -> the title -------------------------------------------------------
	RuntimePolicy.autoplay = true
	_press(op._board, "Leave court")
	var back_home: bool = await _wait_for(func(): return current_scene != null and current_scene.scene_file_path == TITLE and current_scene.get("_content") != null, 60 * 10)
	_check(back_home and not paused, "Leave court returns to the title, unpaused")
	if not back_home:
		_finish()
		return
	_title = current_scene
	await _frames(10)
	_press(_title._content, "Open play")
	await _frames(4)
	board = _overlay()
	_check(board != null and board.get_script() == CourtBoard, "board again from the title")
	if board != null:
		var rack_text := _texts(board)
		_check(board.find_child("YourGame", true, false) == null, "the title board has no 'your game' card")
		_check(court.board().games_played >= 2, "the court remembers its games this session (%d)" % court.board().games_played)
		_check(not rack_text.contains("Your paddle is not in yet") or not court.is_paddle_in(), "rack shows your paddle once it is in")
		_check(not board._rated_tag.visible and not board.is_rated(), "the title board opens Rec, as saved")
		_check(board.find_child("TodayLine", true, false).text.begins_with("%d games · " % _games_total), "TODAY counts the %d games (%s)" % [_games_total, board.find_child("TodayLine", true, false).text])
	_press(_overlay(), "PLAY")
	await _frames(2)
	matchup = _overlay()
	got_ready = await _wait_for(func(): return is_instance_valid(matchup) and matchup.is_ready(), 60 * 60)
	_check(got_ready, "second load ready")
	_press(matchup, "Back")
	await _frames(3)
	_check(_overlay() != null and _overlay().get_script() == CourtBoard and not _title._loading and not has_meta("open_play_lineup") and not has_meta("local_doubles"), "Back on a ready matchup: back to the board, load dropped, metas cleared")
	_check(_title._buttons.all(func(b): return not b.disabled), "menu buttons enabled again")
	_finish_numbers()
	_cleanup()
	# Back in the same frame as PLAY: the load is still running (the scene is cached by now,
	# so a frame later it may already be loaded).
	_press(_overlay(), "PLAY")
	_check(_title._loading and not _title._finishing and has_meta("open_play_lineup"), "loading again")
	root.get_node("PauseController")._handle_back_request()
	_check(_title._loading_quit_requested, "Back on the matchup while loading: the title's loading back (drain, then quit)")
	stand_in.queue_free()
	court = null   # this coroutine stays suspended until the title quits: drop the court
	op = null
	print("OPEN PLAY SCREENS  %d checks, %d failed" % [_checks, _fails])
	# The title quits by itself once the load is drained; exit 1 first on a failure.
	var give_up := Time.get_ticks_msec() + 60000
	while is_instance_valid(_title):
		if Time.get_ticks_msec() > give_up:
			print("TIMEOUT waiting for the title's loading back to quit")
			quit(1)
			return
		if _fails > 0 and str(_title._loading_close_report.get("phase", "")) == "release_completed_coroutines":
			quit(1)
			return
		await process_frame


func _finish_numbers() -> void:
	var parts := PackedStringArray()
	for k in _numbers: parts.append("%s=%.1f" % [k, float(_numbers[k])])
	print("NUMBERS " + " ".join(parts))


func _cleanup() -> void:
	OpenPlayCourt.reset_session()   # the session court would keep its script alive at exit
	_remove_dir(TEST_ROOT)
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test folder removed")
	DirAccess.remove_absolute(PKG_ROOT)      # only when empty
	DirAccess.remove_absolute(TEST_PARENT)   # only when no other package's folder is left


## Early stop (a step could not continue): report and exit 1.
func _finish() -> void:
	_finish_numbers()
	_cleanup()
	print("OPEN PLAY SCREENS  %d checks, %d failed (stopped early)" % [_checks, _fails])
	quit(1)


# --- Stage 4: the Court 1 Cup, the challenge court, rewards ---------------------------------------

func _you_team() -> int:
	return int(_game.player_left.team_id) if "team_id" in _game.player_left else 0


func _open_tournament(op: Node) -> void:
	if op._board.has_signal("tournament_pressed"): op._board.emit_signal("tournament_pressed")
	else: op.open_tournament()
	await _frames(4)


func _saved_cup() -> Variant:
	PlayerProfile.drop_cache()
	return PlayerProfile.get_value("cup_active", {})


func _cup_progress() -> Dictionary:
	PlayerProfile.drop_cache()
	return PlayerProfile.get_progress().get("cup", {})


## One cup match from the tournament screen: PLAY -> matchup (round line) -> tap -> the game
## (won or lost as asked) -> the result. Returns false when a step failed.
func _play_cup_match(op: Node, caption: String, round_name: String, win: bool) -> bool:
	_check(is_instance_valid(op._tournament) and op._tournament._main.text == caption, "tournament screen: %s (%s)" % [caption, op._tournament._main.text if is_instance_valid(op._tournament) else "-"])
	if not is_instance_valid(op._tournament): return false
	var opp: Array = op.cup.opponents_view()
	var ttext := _texts(op._tournament)
	_check(opp.size() == 2 and opp.all(func(p): return ttext.contains(str(p.name)) and ttext.contains(str(p.style_name))), "tournament screen: the next opponents with their styles")
	op._tournament._main.pressed.emit()
	await _frames(3)
	_check(is_instance_valid(op._matchup) and op._matchup.is_ready(), "%s: the matchup, ready at once" % caption)
	if not is_instance_valid(op._matchup): return false
	var round_line: Node = op._matchup.find_child("Round", true, false)
	_check(round_line != null and round_line.text == "Court 1 Cup · %s" % round_name, "matchup: the round line (%s)" % (round_line.text if round_line else "-"))
	var lineup: Dictionary = op._lineup.duplicate(true)
	_check(str(lineup.get("event", "")) == "tournament" and str(lineup.get("round", "")) == ("semi" if round_name == "Semifinal" else "final"), "the cup lineup carries event and round")
	_serves = 0
	_press(op._matchup, "Tap when ready")
	await _frames(2)
	_check(not op.is_open() and _game.score_left == 0 and _game.score_right == 0, "%s on court, 0-0" % round_name)
	_check(_names_on_cues(lineup), "%s: the cup lineup's names on the identity cues" % round_name)
	_check(await _wait_for(func(): return _serves > 0, 60 * 40), "%s serves" % round_name)
	var want: int = _you_team() if win else 1 - _you_team()
	_check(await _force_match_over(want), "%s over" % round_name)
	_games_total += 1
	var shown: bool = await _wait_for(func(): return is_instance_valid(op._result), 60 * 5)
	_check(shown, "%s: the result" % round_name)
	return shown


func _cup_flow(op: Node, court: RefCounted) -> bool:
	_check(_saved_cup().is_empty(), "no saved cup before the first")
	await _open_tournament(op)
	_check(is_instance_valid(op._tournament) and op._tournament.get_script() == TournamentScreen and op.is_open(), "the board's Tournament entry opens the tournament screen")
	if not is_instance_valid(op._tournament): return false
	_check(op._tournament.find_child("About", true, false) != null, "a new cup: what the cup is")
	var saved: Variant = _saved_cup()
	_check(saved is Dictionary and Tournament.from_dict(saved) != null, "the new cup saved in cup_active")
	var pairs: Array = op.cup.bracket().seeds
	_check(op.handle_back() and is_instance_valid(op._board) and not is_instance_valid(op._tournament), "Back on the tournament screen: the board")
	await _frames(3)
	op.cup = null      # as after a relaunch: the saved cup comes back
	await _open_tournament(op)
	_check(op.cup != null and op.cup.bracket().seeds == pairs, "the saved cup opens again, same pairs")
	_check(op.cup.is_rated() == court.is_rated(), "the cup takes the court's Rated flag")
	# Back from the cup matchup returns to the tournament screen.
	op._tournament._main.pressed.emit()
	await _frames(3)
	_check(op.handle_back() and is_instance_valid(op._tournament), "Back on a cup matchup: the tournament screen")
	await _frames(3)
	# Semifinal, won.
	if not await _play_cup_match(op, "PLAY SEMIFINAL", "Semifinal", true): return false
	var cup_line: Node = op._result.find_child("CupLine", true, false)
	_check(cup_line != null and cup_line.text == "Court 1 Cup · Semifinal won · Final next", "semifinal result: the cup line (%s)" % (cup_line.text if cup_line else "-"))
	_check(op._result.info.get("outcome", {}).get("counted", false) == true, "the cup game's outcome (MatchStats -> ProgressService)")
	saved = _saved_cup()
	var mid: RefCounted = Tournament.from_dict(saved)
	_check(mid != null and str(mid.next_match().get("round_id", "")) == "final", "cup_active saved with the final next")
	_check(int(_cup_progress().get("played", 0)) == 0, "no medal yet")
	var results_before: int = court.board().results.size()
	_press(op._result, "ONE MORE")
	await _frames(3)
	_check(is_instance_valid(op._tournament) and not is_instance_valid(op._matchup), "cup ONE MORE: the tournament screen")
	_check(court.board().results.size() == results_before, "a cup game is not a court game")
	# Final, lost: silver.
	if not await _play_cup_match(op, "PLAY FINAL", "Final", false): return false
	cup_line = op._result.find_child("CupLine", true, false)
	_check(cup_line != null and cup_line.text == "Court 1 Cup · Final lost · Silver medal", "final result: the medal on the cup line (%s)" % (cup_line.text if cup_line else "-"))
	_check(op.cup.is_over() and op.cup.medal() == "silver", "the cup is over: silver")
	var cp := _cup_progress()
	_check(int(cp.get("played", 0)) == 1 and int(cp.get("silver", 0)) == 1, "the medal recorded (%s)" % [cp])
	_check(_saved_cup().is_empty(), "cup_active cleared")
	var rewards: Array = op._result.info.get("rewards", [])
	_check(rewards.any(func(r): return str(r.get("kind", "")) == "medal" and str(r.get("id", "")) == "silver"), "the medal reward joins the result's rewards")
	_check(not op._result.rewards_shown(), "no reward before the reveal")
	op._result.reveal_all()
	await _frames(2)
	var toast: Node = op._result.get_node_or_null(RewardToast.NODE_NAME)
	_check(toast != null and (toast.rewards as Array).any(func(r): return str(r.get("kind", "")) == "medal"), "after the reveal: the medal as a toast")
	_press(op._result, "Result card")
	await _frames(4)
	var medal_line: Node = op._card.find_child("Medal", true, false) if is_instance_valid(op._card) else null
	_check(medal_line != null and medal_line.text == "Court 1 Cup · Silver medal", "result card: the medal line")
	op.handle_back()
	await _frames(2)
	_press(op._result, "ONE MORE")
	await _frames(3)
	_check(is_instance_valid(op._tournament) and op._tournament._main.text == "NEW CUP" and op._tournament.find_child("MedalWord", true, false) != null, "the tournament screen: SILVER MEDAL and NEW CUP")
	await _layout_cup("match tournament (over)", op)
	op._tournament._main.pressed.emit()
	await _frames(3)
	_check(is_instance_valid(op._tournament) and op._tournament._main.text == "PLAY SEMIFINAL" and not op.cup.is_over(), "NEW CUP draws a new cup")
	_check(Tournament.from_dict(_saved_cup()) != null, "the new cup saved")
	_check(int(_cup_progress().get("played", 0)) == 1, "the medal stays recorded once")
	_check(op.handle_back() and is_instance_valid(op._board), "Back to the board")
	await _frames(3)
	return true


## The tournament screen in the match at both sizes: Back and the main action inside the safe area.
func _layout_cup(tag: String, op: Node) -> void:
	for size in SIZES:
		root.size = size
		await _frames(6)
		var screen: Control = op._tournament
		var view: Rect2 = screen.get_viewport().get_visible_rect()
		var safe: Rect2 = Layout.safe_rect(screen.get_viewport())
		var ratio: float = float(root.size.x) / view.size.x
		var buttons := _buttons(screen, [])
		_check(buttons.size() == 2, "%s %s two actions" % [tag, size])
		for b in buttons:
			var r: Rect2 = b.get_global_rect()
			_check(view.grow(1).encloses(r) and safe.grow(1).encloses(r) and b.size.y * ratio >= 44.0, "%s %s '%s' inside the safe area, %.1f pt" % [tag, size, b.text, b.size.y * ratio])
	root.size = SIZES[0]
	await _frames(4)


func _king_progress() -> int:
	PlayerProfile.drop_cache()
	return int(PlayerProfile.get_progress().get("king", {}).get("best_reign", 0))


func _king_flow(op: Node, court: RefCounted) -> bool:
	_check(_king_progress() == 0, "no reign before the challenge court")
	# The board applies its saved rule on open and on PLAY (s4-court-board), so pick Challenge the way a
	# player does: the board's switch (it saves the rule in the test profile).
	_check(_press(op._board, "Challenge") and court.rule() == OpenPlayCourt.RULE_CHALLENGE, "Challenge on the board sets the challenge court")
	for n in [1, 2]:
		if n == 1: _press(op._board, "PLAY")
		else: _press(op._result, "ONE MORE")
		await _frames(3)
		if not is_instance_valid(op._matchup): return false
		_serves = 0
		_press(op._matchup, "Tap when ready")
		await _frames(2)
		_check(await _wait_for(func(): return _serves > 0, 60 * 40), "challenge game %d serves" % n)
		_check(await _force_match_over(_you_team()), "challenge game %d won" % n)
		_games_total += 1
		if not await _wait_for(func(): return is_instance_valid(op._result), 60 * 5): return false
		var reign: Dictionary = court.reign()
		_check((reign.get("team", []) as Array).has("you") and int(reign.get("games", 0)) == n, "the reign: you on top, %d games (%s)" % [n, reign])
		_check(_king_progress() == n, "the reign recorded: best %d (%d)" % [n, _king_progress()])
	var rewards: Array = op._result.info.get("rewards", [])
	_check(rewards.any(func(r): return str(r.get("kind", "")) == "record" and str(r.get("id", "")) == "king_reign"), "a longer reign: the record reward on the result")
	op._result.reveal_all()
	await _frames(2)
	var toast: Node = op._result.get_node_or_null(RewardToast.NODE_NAME)
	_check(toast != null and (toast.rewards as Array).any(func(r): return str(r.get("id", "")) == "king_reign"), "the reign record as a toast after the reveal")
	PlayerProfile.set_value(CourtBoard.RULE_KEY, OpenPlayCourt.RULE_SPLIT)
	court.set_rule(OpenPlayCourt.RULE_SPLIT)
	return true


## A fake outcome with one small and one big reward on the in-match result: nothing before the
## reveal, then a toast and a pop-up over the result; the pop-up closes back to the result.
func _fake_rewards(op: Node) -> void:
	var info: Dictionary = op.result_info().duplicate(true)
	info["rewards"] = [
		{"kind": "badge", "id": "fake_badge", "big": true, "tier": 3, "title": "Gold Fake", "line": "A test badge"},
		{"kind": "record", "id": "fake_record", "big": false, "tier": 0, "title": "Fake record", "line": "A test toast"},
	]
	op._result_info = info
	op._show_result()
	await _frames(2)
	var r: Control = op._result
	_check(is_instance_valid(r) and r.get_node_or_null(RewardToast.NODE_NAME) == null and not r.get_children().any(func(c): return c.get_script() == RewardPopup), "fake rewards: nothing before the reveal")
	var done: bool = await _wait_for(func(): return is_instance_valid(r) and r.rewards_shown(), 60 * 4)
	_check(done and r.all_revealed(), "fake rewards: shown once the reveal ends")
	var pops: Array = r.get_children().filter(func(c): return c.get_script() == RewardPopup) if is_instance_valid(r) else []
	_check(r.get_node_or_null(RewardToast.NODE_NAME) != null and pops.size() == 1 and str(pops[0].reward.id) == "fake_badge", "fake rewards: a toast and the gold badge pop-up")
	if pops.size() == 1:
		_press(pops[0], "Nice")
		await _frames(2)
	_check(is_instance_valid(op._result) and not op._result.get_children().any(func(c): return c.get_script() == RewardPopup), "Nice closes the pop-up back to the result")
