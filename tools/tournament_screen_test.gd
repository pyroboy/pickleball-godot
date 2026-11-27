extends SceneTree
## The tournament screen (docs/GAME_INTERFACE_UPDATE.md Screens row 10, Stage 4) on its own:
## before (no cup; a drawn cup before your first match), mid (semifinal won, the final next) and
## over (gold; bronze) at 720x1280, a 375x667 pt phone and a 390x844 pt phone: both actions inside
## the viewport and the safe area, >= 44 pt, captions fit, text >= 14 pt, the main action docked at
## the bottom with Back beside it; the RATED chip only on a rated cup; the next opponents with
## portrait, AI tag, style, level and rating; the bracket with your pair marked YOU; medals in
## words; the buttons emit their signals; a paused tree draws nothing new (no _process).
## Writes nothing outside user://swarm_test/s4-cup-screens/ (removed afterwards).
## Run: godot --headless --path . --fixed-fps 60 -s tools/tournament_screen_test.gd -- --mobile-runtime

const PlayerProfile = preload("res://scripts/player_profile.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")
const TournamentScreen = preload("res://scripts/ui/tournament_screen.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const TEST_PARENT := "user://swarm_test/"
const TEST_ROOT := "user://swarm_test/s4-cup-screens/tournament/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667), Vector2i(390, 844)]

var _fails := 0
var _checks := 0


func _initialize() -> void:
	_remove_dir(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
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


func _layout(tag: String, screen: Control, main_caption: String) -> void:
	var view: Rect2 = screen.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(screen.get_viewport())
	var ratio: float = float(root.size.x) / view.size.x
	var pixel := UiTheme.pixel_font()
	var buttons := _buttons(screen, [])
	_check(buttons.map(func(b): return b.text) == ["Back", main_caption], "%s actions Back, %s (%s)" % [tag, main_caption, buttons.map(func(b): return b.text)])
	for b in buttons:
		var r: Rect2 = b.get_global_rect()
		_check(view.grow(1).encloses(r) and safe.grow(1).encloses(r), "%s '%s' inside viewport and safe area (%s)" % [tag, b.text, r])
		_check(b.size.y * ratio >= 44.0, "%s '%s' touch target %.1f pt" % [tag, b.text, b.size.y * ratio])
		var fsize: int = b.get_theme_font_size("font_size")
		var text_w: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var box: StyleBox = b.get_theme_stylebox("normal")
		var room: float = b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
		_check(b.get_theme_font("font") == pixel and text_w <= room + 0.5, "%s '%s' pixel caption fits (%.0f of %.0f)" % [tag, b.text, text_w, room])
	if buttons.size() == 2:
		var main: Button = buttons[1]
		_check(main.get_global_rect().end.y >= safe.end.y - 0.15 * safe.size.y, "%s main action docked at the bottom" % tag)
		_check(absf(buttons[0].get_global_rect().end.y - main.get_global_rect().end.y) < 1.5, "%s Back beside the main action" % tag)
		_check(screen._scroll.get_global_rect().end.y <= main.get_global_rect().position.y + 0.5, "%s the scroller ends above the dock" % tag)
	var small := 999.0
	var stray := PackedStringArray()
	for l in _labels(screen, []):
		small = minf(small, l.get_theme_font_size("font_size") * ratio)
		if (l.get_theme_font("font") == pixel) != l.has_meta("pixel_px"): stray.append(l.text.left(20))
		if not screen._scroll.is_ancestor_of(l):
			_check(view.grow(1).encloses(l.get_global_rect()), "%s label '%s' inside the screen" % [tag, l.text.left(24)])
	_check(small >= 14.0 - 0.01, "%s every text >= 14 pt (smallest %.1f pt)" % [tag, small])
	_check(stray.is_empty(), "%s pixel font on headings only (%s)" % [tag, stray])
	var title: Label = screen.find_child("Title", true, false)
	_check(title != null and title.text == "COURT 1 CUP" and view.grow(1).encloses(title.get_global_rect()), "%s title COURT 1 CUP on screen" % tag)
	print("  %s ratio=%.3f content %.0f in %.0f" % [tag, ratio, screen._body.get_combined_minimum_size().y, screen._scroll.size.y])


func _screen(cup: RefCounted, opts := {}) -> Control:
	var s: Control = TournamentScreen.new()
	s.setup(cup, opts)
	root.add_child(s)
	return s


func _drop(s: Control) -> void:
	if is_instance_valid(s):
		root.remove_child(s)
		s.queue_free()


func _all_sizes(tag: String, cup: RefCounted, opts: Dictionary, main_caption: String) -> void:
	for size in SIZES:
		root.size = size
		await _frames(2)
		var s := _screen(cup, opts)
		await _frames(6)
		_layout("%s %s" % [tag, size], s, main_caption)
		_drop(s)
	root.size = SIZES[0]
	await _frames(2)


func _portraits(node: Node) -> int:
	var n := 0
	for c in node.get_children():
		if c.has_meta("portrait"):
			for t in c.get_children():
				if t is TextureRect and t.texture is AtlasTexture: n += 1
		n += _portraits(c)
	return n


func _rows(node: Node, meta: String, out: Array) -> Array:
	for c in node.get_children():
		if c.has_meta(meta): out.append(c)
		_rows(c, meta, out)
	return out


func _run() -> void:
	root.size = SIZES[0]
	await _frames(2)
	# --- Before: no cup ----------------------------------------------------------------------------
	await _all_sizes("no cup", null, {"format": 1}, "START CUP")
	var s := _screen(null, {"format": 1, "rated": false})
	await _frames(4)
	var text := _texts(s)
	_check(s.find_child("About", true, false) != null and text.contains("Four pairs from this court play two semifinals, then the final."), "no cup: the designed state says what the cup is")
	_check(text.contains("Your partner is drawn"), "no cup: partners drawn")
	_check(not s._rated_tag.visible, "no cup, Rec: no RATED chip")
	var got: Array = []
	s.new_cup_pressed.connect(func(): got.append("new"))
	s.play_pressed.connect(func(): got.append("play"))
	s.back_requested.connect(func(): got.append("back"))
	for b in _buttons(s, []): b.pressed.emit()
	s._on_close()
	_check(got == ["back", "new", "back"], "no cup: Back, START CUP -> new_cup_pressed, _on_close -> back (%s)" % [got])
	_drop(s)
	# --- Before: a drawn cup ------------------------------------------------------------------------
	var cup: RefCounted = Tournament.new(7, true, 1)
	_check(cup.start(), "fixture: cup started")
	await _all_sizes("before", cup, {}, "PLAY SEMIFINAL")
	s = _screen(cup)
	await _frames(4)
	text = _texts(s)
	_check(TournamentScreen.state_of(cup) == "before" and s.find_child("About", true, false) != null, "drawn cup before your first match: what the cup is")
	_check(s._rated_tag.visible and text.contains(Brand.RATED_TAG), "rated cup: RATED chip")
	_check(text.contains("Side-out to 7"), "format line")
	var opp: Array = cup.opponents_view()
	_check(opp.size() == 2 and opp.all(func(p): return text.contains(str(p.name)) and text.contains(str(p.style_name))), "next opponents: names and styles (%s)" % [opp.map(func(p): return p.style_name)])
	_check(opp.all(func(p): return text.contains("AI level %s · %s" % [TournamentScreen.level_word(int(p.level)), CourtBoard.regular_rating_text(float(p.rating))])), "next opponents: level and rating")
	var next: Node = s.find_child("NextOpponents", true, false)
	_check(next != null and _portraits(next) == 2, "next opponents: both portraits")
	_check(next != null and _rows(next, "opponent", []).size() == 2 and _texts(next).contains("AI"), "next opponents: two rows with the AI tag")
	_check(next != null and _texts(next).contains("Court 1 Cup · Semifinal"), "next opponents: the round")
	_check(s.find_child("YouTag", true, false) != null, "bracket: your pair marked YOU")
	var matches := _rows(s, "match", [])
	_check(matches.size() == 3, "bracket: two semifinals and the final (%d)" % matches.size())
	_check(text.contains("Winners of the semifinals"), "bracket: the final waits for the semifinal winners")
	got.clear()
	s.play_pressed.connect(func(): got.append("play"))
	s.new_cup_pressed.connect(func(): got.append("new"))
	(s._main as Button).pressed.emit()
	_check(got == ["play"], "PLAY SEMIFINAL emits play_pressed (%s)" % [got])
	_drop(s)
	# --- Mid: semifinal won ------------------------------------------------------------------------
	cup.play_unseen()
	cup.record_result(true, [7, 3])
	_check(cup.next_match().get("round_id", "") == "final" and not cup.is_over(), "fixture: final next")
	await _all_sizes("mid", cup, {}, "PLAY FINAL")
	s = _screen(cup)
	await _frames(4)
	text = _texts(s)
	_check(TournamentScreen.state_of(cup) == "mid" and s.find_child("About", true, false) == null, "mid: no explainer")
	_check(text.contains("You & ") and text.contains(" won 7-3"), "mid: your semifinal score in words")
	_check(_rows(s, "match", []).size() == 3 and not text.contains("Winners of the semifinals"), "mid: the final's pairs are known")
	_check(s.find_child("NextOpponents", true, false) != null and _texts(s.find_child("NextOpponents", true, false)).contains("Final"), "mid: next opponents for the final")
	_check(cup.opponents_view().all(func(p): return text.contains(str(p.style_name))), "mid: the final opponents' styles")
	_drop(s)
	# --- Over: gold --------------------------------------------------------------------------------
	cup.record_result(true, [7, 5])
	_check(cup.is_over() and cup.medal() == "gold", "fixture: gold")
	await _all_sizes("over gold", cup, {}, "NEW CUP")
	s = _screen(cup)
	await _frames(4)
	text = _texts(s)
	var word: Label = s.find_child("MedalWord", true, false)
	_check(word != null and word.text == "GOLD MEDAL" and word.get_theme_color("font_color") == UiTheme.GOLD, "over: GOLD MEDAL in words, gold colour")
	_check(s.find_child("NextOpponents", true, false) == null, "over: no next opponents")
	var medal_rows := _rows(s, "medal", [])
	_check(medal_rows.map(func(l): return str(l.get_meta("medal"))) == ["gold", "silver", "bronze", "bronze"], "over: medals gold, silver, two bronze (%s)" % [medal_rows.map(func(l): return l.get_meta("medal"))])
	_check(medal_rows.size() > 0 and (medal_rows[0] as Label).text.begins_with("Gold · You & "), "over: the gold row names your pair")
	got.clear()
	s.new_cup_pressed.connect(func(): got.append("new"))
	s.play_pressed.connect(func(): got.append("play"))
	(s._main as Button).pressed.emit()
	_check(got == ["new"], "NEW CUP emits new_cup_pressed (%s)" % [got])
	_drop(s)
	# --- Over: bronze, Rec -------------------------------------------------------------------------
	var lost: RefCounted = Tournament.new(11, false, 1)
	lost.start()
	lost.record_result(false, [4, 7])
	_check(lost.is_over() and lost.medal() == "bronze", "fixture: bronze")
	s = _screen(lost)
	await _frames(4)
	text = _texts(s)
	_check(not s._rated_tag.visible, "Rec cup: no RATED chip")
	_check(text.contains("BRONZE MEDAL") and text.contains("You lost your semifinal."), "bronze: medal word and line")
	_check(s._main.text == "NEW CUP", "bronze: NEW CUP")
	# Paused: the screen has no _process and nothing ticks.
	_check(not s.is_processing() and not s.is_physics_processing(), "no _process / _physics_process")
	_drop(s)
	cup = null
	lost = null
	s = null
	await _frames(2)
	_remove_dir(TEST_ROOT)
	DirAccess.remove_absolute("user://swarm_test/s4-cup-screens/")   # only when empty
	DirAccess.remove_absolute(TEST_PARENT)
	print("TOURNAMENT SCREEN  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
