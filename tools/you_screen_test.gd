extends SceneTree
## Headless check of the top bar and the You screen (docs/GAME_INTERFACE_UPDATE.md Stages 3 and 4),
## in five states: (a) empty progress, (b) placement game 3, (c) a settled rating with history,
## misses and records, a provisional rating, and (d) "news": a new shot unlock, new badges and new
## looks; each at 720x1280, a 375x667 pt phone and a 390x844 pt phone. Stage 4 hub: the Shot book
## and Locker entries (red dots with text, cleared when seen), Back from each returns to You,
## `_on_close` closes the open sub-screen (and the shot detail) first, `shot_action` re-emits the
## detail's requests, {"in_match": true} hides Trial / Watch, {"locker_entry": false} hides the
## Locker entry; badges (earned chips with the tier word and NEW, the rest with next targets, the
## fresh-profile empty state) and their marks cleared once shown. Checks every action inside the
## viewport and safe area, touch targets >= 44 pt, body text >= 14 pt, the pixel font on headings
## only, taps fire the signals, `_on_close` closes, the scroller reaches the last section with
## Back docked, and the rating's name only from rating_brand.gd / rating_badge.gd.
## Stage 5 boards (s5-boards): the Boards section right after the rating with the RATED tag, in
## every state (offline with the none backend, signed out from a fake plugin, rows from the
## stand-in with your row saying "You", Friends empty, not placed) and the founder card at the
## top, each at the three sizes: inside the viewport and safe area once scrolled to, body text
## >= 14 pt, nothing wider than the column.
## Writes only under user://swarm_test/s4-you-hub/ (PlayerProfile.root), removed after.
## Run: godot --headless --path . --fixed-fps 60 -s tools/you_screen_test.gd -- --mobile-runtime

const PlayerProfile := preload("res://scripts/player_profile.gd")
const ProgressBook := preload("res://scripts/progress/progress_book.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")
const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const Layout := preload("res://scripts/ui/mobile_layout.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const TopBar := preload("res://scripts/ui/top_bar.gd")
const YouScreen := preload("res://scripts/ui/you_screen.gd")
const ProgressService := preload("res://scripts/progress/progress_service.gd")
const Badges := preload("res://scripts/progress/badges.gd")
const ShotBook := preload("res://scripts/progress/shot_book.gd")
const Locker := preload("res://scripts/progress/locker.gd")
const RedDot := preload("res://scripts/ui/red_dot.gd")
const CloudSave := preload("res://scripts/save/cloud_save.gd")
const Founder := preload("res://scripts/progress/founder.gd")
const Pupr := preload("res://scripts/progress/pupr.gd")
const TEST_ROOT := "user://swarm_test/s4-you-hub/"
const TODAY := "2026-11-27"
## The two sizes the plan names, plus a taller phone (390x844 pt) for a longer canvas.
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667), Vector2i(390, 844)]
const PHONE_PT_WIDTH := 375.0

var _fails := 0
var _checks := 0
var _frames := 0
var _done := false


## The iOS plugin, signed out of Game Center.
class SignedOutPlugin extends Object:
	func is_available() -> bool: return true
	func is_signed_in() -> bool: return false
	func load_scores(_b: String, _s: String, _l: int) -> String: return ""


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


# --- Progress states --------------------------------------------------------------------------

func _summary(won: bool, rated: bool, extra := {}) -> Dictionary:
	var s := {"mode": "open_play", "rated": rated, "won": won, "left_early": false,
		"score": [7, 4] if won else [4, 7], "target": 7, "format": 0,
		"partner": {"id": "pia", "name": "Pia", "rating": 3.2, "level": 0},
		"opponents": [{"id": "dex", "rating": 3.4}, {"id": "mara", "rating": 3.6}],
		"points_won": 7 if won else 4, "points_lost": 4 if won else 7,
		"misses": {}, "timing": {}, "longest_rally": 6, "minutes": 4.0, "date": "2026-11-27"}
	s.merge(extra, true)
	return s


func _progress_for(state: String) -> Dictionary:
	var p := ProgressBook.empty()
	if state == "empty": return {}
	if state == "news": return _news_progress()
	var games: int = {"placement3": 2, "provisional": 8}.get(state, 26)
	for i in games:
		var won := i % 3 != 2
		var extra := {}
		if state == "settled":
			extra = {"misses": {"LATE": 1 + i % 2, "NET": i % 3, "OUT": 1, "MOVING": 1 if i % 5 == 0 else 0},
				"timing": {"PERFECT": 3, "GOOD": 4, "EARLY": 1, "LATE": 2}, "longest_rally": 5 + i}
		p = ProgressBook.apply_match(p, _summary(won, true, extra)).progress
	return p


## A settled profile with badges earned by Badges.apply (their ids in seen.badges) and one
## non-basic shot opened in matches and not looked at yet (seen.shots).
func _news_progress() -> Dictionary:
	var p := _progress_for("settled")
	p = Badges.apply(p, {"summary": {}, "outcome": {}, "event": {}, "date": TODAY}).progress
	var key := news_shot()
	var shots: Dictionary = p.get("shots", {})
	shots[key] = {"used": 12, "perfect": 3, "landed": 10, "unlocked": true, "by": "matches", "tier": 1}
	p["shots"] = shots
	ProgressBook.add_new(p, "shots", key)
	return p


## The first shot the book keeps locked on a fresh profile (opened by the news profile).
func news_shot() -> String:
	return str((ShotBook.view(ProgressBook.empty()).locked as Array)[0].key)


## A shot still locked in the news profile that has a trial (its detail shows TRIAL).
func trial_shot() -> String:
	for row in ShotBook.view(_news_progress()).locked:
		if str(row.get("trial", "")) != "": return str(row.key)
	return ""


func _save_state(state: String) -> void:
	_rm_tree(TEST_ROOT)
	DirAccess.make_dir_recursive_absolute(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	if state != "empty":
		_check(PlayerProfile.save_progress(_progress_for(state)), "%s: progress saved under the test root" % state)


func _rm_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for f in dir.get_files(): dir.remove(f)
	for sub in dir.get_directories(): _rm_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)


# --- Helpers ----------------------------------------------------------------------------------

func _visible(node: Node, cls: String, out: Array) -> Array:
	for c in node.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible: continue
		if c.is_class(cls): out.append(c)
		_visible(c, cls, out)
	return out


func _pt(units: float, view: Rect2) -> float:
	return units * PHONE_PT_WIDTH / view.size.x


func _in_badge(node: Node) -> bool:
	var n := node
	while n != null:
		if n.name == "RatingBadge": return true
		n = n.get_parent()
	return false


func _is_heading(l: Label) -> bool:
	return l.has_meta("pixel_px")


## Fonts and sizes of every visible label under `node`; pixel font only on headings (the badge's
## own name, from rating_badge.gd, counts as its heading); body text >= 14 pt.
func _text_checks(tag: String, node: Node, view: Rect2) -> void:
	var pixel := UiTheme.pixel_font()
	var smallest := 999.0
	var bad_font: Array = []
	for l: Label in _visible(node, "Label", []):
		var font := l.get_theme_font("font")
		var pt := _pt(float(l.get_theme_font_size("font_size")), view)
		if font == pixel and not _is_heading(l) and not (_in_badge(l) and l.name == "Name"): bad_font.append(l.text)
		if font != pixel: smallest = minf(smallest, pt)
	_check(bad_font.is_empty(), "%s pixel font on headings only %s" % [tag, bad_font])
	_check(smallest >= 14.0, "%s body text >= 14 pt (smallest %.1f pt)" % [tag, smallest])


func _name_checks(tag: String, node: Node) -> void:
	var stray: Array = []
	for l: Label in _visible(node, "Label", []):
		if not l.text.contains(Brand.NAME): continue
		var ok := _in_badge(l) or l.has_meta("brand") \
			or l.text == YouScreen.WORDS.best_rating % Brand.NAME
		if not ok: stray.append(l.text)
	_check(stray.is_empty(), "%s rating name only from rating_brand / rating_badge %s" % [tag, stray])


func _action_checks(tag: String, buttons: Array, view: Rect2, safe: Rect2) -> void:
	for b: Button in buttons:
		var r := b.get_global_rect()
		_check(view.grow(0.5).encloses(r) and safe.grow(0.5).encloses(r),
			"%s '%s' inside viewport and safe area %s" % [tag, b.name, r])
		_check(_pt(r.size.y, view) >= 44.0 and _pt(r.size.x, view) >= 44.0,
			"%s '%s' touch target %.1f x %.1f pt" % [tag, b.name, _pt(r.size.x, view), _pt(r.size.y, view)])
		if b.text != "":
			var font := b.get_theme_font("font")
			var w := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
			var box := b.get_theme_stylebox("normal")
			_check(w <= r.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) + 0.5,
				"%s '%s' caption fits" % [tag, b.text])


func _tap(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	var screen := root.get_final_transform() * at
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = screen
		e.global_position = screen
		root.push_input(e)
		await _wait(1)


func _find(node: Node, node_name: String) -> Node:
	return node.find_child(node_name, true, false)


# --- Top bar ----------------------------------------------------------------------------------

func _top_bar_case(state: String, size: Vector2i) -> void:
	var tag := "top bar %s %dx%d" % [state, size.x, size.y]
	var host := VBoxContainer.new()
	root.add_child(host)
	var bar = TopBar.new()
	bar.setup(TopBar.view_now())
	host.add_child(bar)
	await _wait(4)
	var view := root.get_visible_rect()
	var s := CourtBoard.scale_of(view.size)
	CourtBoard.place_column(host, root, s)
	await _wait(3)
	var safe := Layout.safe_rect(root)
	var card: Button = bar._card
	var settings: Button = bar._settings
	_check(absf(bar.size.y - bar.bar_height(s)) <= 1.0, "%s height %.0f = bar_height(%.2f)" % [tag, bar.size.y, s])
	_action_checks(tag, [card, settings], view, safe)
	_check(card.get_global_rect().end.x <= settings.get_global_rect().position.x,
		"%s card and Settings side by side" % tag)
	_check(bar.get_combined_minimum_size().x <= host.size.x + 0.5,
		"%s fits its %.0f-unit column (needs %.0f)" % [tag, host.size.x, bar.get_combined_minimum_size().x])
	var outside: Array = []
	for c: Control in _visible(card, "Control", []):
		if not card.get_global_rect().grow(0.5).encloses(c.get_global_rect()): outside.append("%s %s" % [c.name, c.get_global_rect()])
	_check(outside.is_empty(), "%s card contents inside the card %s %s" % [tag, card.get_global_rect(), outside])
	_text_checks(tag, bar, view)
	_name_checks(tag, bar)
	var v: Dictionary = bar.view
	var value: String = bar._value.text
	match state:
		"empty", "placement3":
			_check(value == Brand.UNRATED and not bar._provisional.visible, "%s shows '%s'" % [tag, value])
		"provisional":
			_check(value == Brand.value_text(float(v.rating)) and bar._provisional.visible, "%s shows '%s %s'" % [tag, value, bar._provisional.text])
		"settled":
			_check(value == Brand.value_text(float(v.rating)) and not bool(v.unrated), "%s shows the value %s" % [tag, value])
	_check(bar._level.text == TopBar.WORDS.level % int(v.level), "%s '%s'" % [tag, bar._level.text])
	var you_n := [0]
	var set_n := [0]
	bar.you_pressed.connect(func() -> void: you_n[0] += 1)
	bar.settings_pressed.connect(func() -> void: set_n[0] += 1)
	await _tap(card)
	await _tap(settings)
	_check(you_n[0] == 1 and set_n[0] == 0 + 1, "%s tap: you_pressed %d, settings_pressed %d" % [tag, you_n[0], set_n[0]])
	# show_settings false hides the button; refresh() re-reads the save.
	bar.setup(bar.view, {"show_settings": false})
	await _wait(2)
	_check(not settings.visible, "%s show_settings=false hides Settings" % tag)
	bar.refresh()
	_check(bar.view.hash() == TopBar.view_now().hash(), "%s refresh() reads the saved progress" % tag)
	host.queue_free()
	await _wait(2)


# --- You --------------------------------------------------------------------------------------

func _you_case(state: String, size: Vector2i) -> void:
	var tag := "You %s %dx%d" % [state, size.x, size.y]
	var you = YouScreen.new()
	you.setup(TopBar.view_now())
	root.add_child(you)
	await _wait(5)
	var view := root.get_visible_rect()
	var safe := Layout.safe_rect(root)
	var back: Button = you._back
	var shot_e: Button = _find(you, "ShotBookEntry")
	var locker_e: Button = _find(you, "LockerEntry")
	_check(shot_e != null and locker_e != null, "%s Shot book and Locker entries present" % tag)
	if shot_e == null or locker_e == null: return
	_action_checks(tag, [back, shot_e, locker_e], view, safe)
	var all_buttons := _visible(you, "Button", [])
	_check(all_buttons.size() == 3, "%s three actions (Back, Shot book, Locker), found %d" % [tag, all_buttons.size()])
	var se := shot_e.get_global_rect()
	var le := locker_e.get_global_rect()
	_check(absf(se.position.y - le.position.y) < 0.5 and se.end.x <= le.position.x + 0.5, "%s entries side by side %s %s" % [tag, se, le])
	var badge_r: Control = _find(you, "RatingBadge")
	_check(badge_r != null and badge_r.get_global_rect().end.y <= se.position.y + 0.5 and se.end.y <= view.end.y,
		"%s entries under the rating badge" % tag)
	_dot_checks(tag, shot_e, ProgressService.new_items("shots").size(), view)
	_dot_checks(tag, locker_e, Locker.new_looks(int(you.view.level)).size(), view)
	var back_rect := back.get_global_rect()
	_check(back_rect.end.y >= safe.end.y - safe.size.y * 0.15, "%s Back docked low (ends at %.0f of %.0f)" % [tag, back_rect.end.y, safe.end.y])
	var scroll: ScrollContainer = you._scroll
	_check(scroll.get_global_rect().end.y <= back_rect.position.y + 0.5, "%s scroller above the dock" % tag)
	var col_rect: Rect2 = you._column.get_global_rect()
	var overflow: Array = []
	for c: Control in _visible(you._body, "Control", []):
		var r := c.get_global_rect()
		if r.position.x < col_rect.position.x - 0.5 or r.end.x > col_rect.end.x + 0.5: overflow.append(str(c.name))
	_check(overflow.is_empty(), "%s nothing wider than the column %s" % [tag, overflow.slice(0, 6)])
	_text_checks(tag, you, view)
	_name_checks(tag, you)
	var sections: Array = []
	for sec in you._body.get_children(): sections.append(str(sec.name))
	_check(sections == ["Rating", "Boards", "Level", "Timing", "Records", "Misses", "Badges"], "%s sections %s" % [tag, sections])
	_badge_checks(tag, you, state)
	_check(_find(you, "RatingBadge") != null, "%s rating badge shown" % tag)
	var tagline: Label = _find(you, "Tagline")
	_check(tagline != null and tagline.text == Brand.TAGLINE, "%s tagline '%s'" % [tag, tagline.text if tagline else ""])
	_check(_find(you, "Confidence") != null and _find(you, "ConfidenceBar") != null, "%s confidence words and bar" % tag)
	_check(_find(you, "LevelBar") != null and _find(you, "XpLine") != null, "%s Level bar and XP to next" % tag)
	_check(_find(you, "BoardsOffline") != null and _find(you, "RatedTag") != null, "%s boards offline state with the RATED tag" % tag)
	_check((_find(you, "BoardsNotPlaced") != null) == bool(you.view.unrated), "%s not-placed card exactly while unrated" % tag)
	var reds: Array = []
	for l: Label in _visible(you, "Label", []):
		if l.get_theme_color("font_color") == UiTheme.RED: reds.append(l.text)
	_check(reds.is_empty(), "%s no red marks %s" % [tag, reds])
	var v: Dictionary = you.view
	match state:
		"empty":
			_check((_find(you, "PlacementLeft") as Label).text == YouScreen.WORDS.placement_left % 5, "%s '5 placement games left'" % tag)
			for n in ["TrendEmpty", "TimingEmpty", "RecordsEmpty", "MissesEmpty"]:
				_check(_find(you, n) != null, "%s empty state %s" % [tag, n])
			var me: Label = _find(you, "MissesEmpty").get_child(0)
			_check(me.text == "No misses logged yet", "%s misses empty reads '%s'" % [tag, me.text])
			_check((_find(you, "Confidence") as Label).text == YouScreen.WORDS.confidence % "none yet", "%s confidence none yet" % tag)
		"placement3":
			_check((_find(you, "PlacementLeft") as Label).text == YouScreen.WORDS.placement_left % 3, "%s '3 placement games left'" % tag)
			var value: Label = _find(_find(you, "RatingBadge"), "Value")
			_check(value.text.contains(Brand.PLACEMENT % [3, 5]), "%s badge '%s'" % [tag, value.text])
			_check(_find(you, "TrendEmpty") != null and _find(you, "Trend") == null, "%s no trend while unrated" % tag)
		"provisional":
			var mark: Label = _find(_find(you, "RatingBadge"), "Provisional")
			_check(mark != null and mark.text == Brand.PROVISIONAL and _find(you, "PlacementLeft") == null, "%s badge carries the provisional mark" % tag)
			_check(_find(you, "Trend") != null and _find(you, "MissesEmpty") != null and _find(you, "TimingEmpty") != null,
				"%s trend shown; misses and timing empty states" % tag)
			_check((_find(you, "Confidence") as Label).text == YouScreen.WORDS.confidence % "growing", "%s confidence '%s'" % [tag, (_find(you, "Confidence") as Label).text])
		"settled":
			_check(_find(you, "PlacementLeft") == null and not bool(v.unrated) and not bool(v.provisional), "%s settled, not provisional" % tag)
			var trend: Control = _find(you, "Trend")
			_check(trend != null and trend.size.x > 100 and trend.size.y > 30 and (trend.values as Array).size() == (v.trend as Array).size(),
				"%s trend drawn (%d steps)" % [tag, (v.trend as Array).size()])
			if trend != null:
				_check(_treads_inside(trend.values, trend.size.y), "%s treads inside the box, above the baseline (h %.0f)" % [tag, trend.size.y])
				var words_l: Control = _find(you, "TrendWords")
				if words_l != null:
					_check(trend.get_global_rect().end.y <= words_l.get_global_rect().position.y + 0.5, "%s trend box ends above its words" % tag)
			_check(_find(you, "TrendWords") != null, "%s trend in words too" % tag)
			var tl: Label = _find(you, "TimingLine")
			_check(tl != null and tl.text == YouScreen.WORDS.timing_line % roundi(float(v.timing_share) * 100.0), "%s '%s'" % [tag, tl.text if tl else ""])
			_check(_find(you, "RecordsGrid") != null, "%s records grid" % tag)
			var misses := _visible(you, "Label", []).filter(func(l: Label) -> bool: return l.has_meta("miss"))
			_check(misses.size() == 4 and (misses[0] as Label).text.begins_with(YouScreen.WORDS.causes.LATE), "%s misses most first: %s" % [tag, misses.map(func(l): return l.text)])
			_check((_find(you, "Confidence") as Label).text == YouScreen.WORDS.confidence % "high", "%s confidence high" % tag)
	# Scroll to the end: the last section shows, Back stays docked.
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await _wait(3)
	var last: Control = you._body.get_child(you._body.get_child_count() - 1)
	var needs: bool = you._body.get_combined_minimum_size().y > scroll.size.y + 0.5
	# The last section (Badges, taller than the scroller) ends inside it: its bottom shows.
	var sr: Rect2 = scroll.get_global_rect().grow(1.0)
	var lr := last.get_global_rect()
	_check(lr.end.y <= sr.end.y and lr.end.y >= sr.position.y and (lr.size.y > sr.size.y or sr.encloses(lr)),
		"%s scroller reaches the last section (scroll needed %s, body %.0f in %.0f)" % [tag, needs, you._body.size.y, scroll.size.y])
	_check(back.get_global_rect().is_equal_approx(back_rect), "%s Back stays docked while scrolled" % tag)
	# Close: Back tap at one size, _on_close at the other.
	var closed := [0]
	you.closed.connect(func() -> void: closed[0] += 1)
	if size.x != 375: await _tap(back)
	else: you._on_close()
	if is_instance_valid(you): you._on_close()   # a second close is a no-op
	await _wait(2)
	_check(closed[0] == 1 and not is_instance_valid(you), "%s %s closes once and frees" % [tag, "Back tap" if size.x != 375 else "_on_close"])


func _open_you(opts := {}) -> Node:
	var you = YouScreen.new()
	you.setup(TopBar.view_now(), opts)
	root.add_child(you)
	await _wait(5)
	return you


## The hub's behaviour on the news profile (saved fresh for each size).
func _hub_case(size: Vector2i) -> void:
	var tag := "hub %dx%d" % [size.x, size.y]
	_save_state("news")
	var key := news_shot()
	_check(ProgressService.new_items("shots") == [key] and not ProgressService.new_items("badges").is_empty(),
		"%s news profile: shot %s and %d badges new" % [tag, key, ProgressService.new_items("badges").size()])
	var you = await _open_you()
	var view := root.get_visible_rect()
	var shot_e: Button = _find(you, "ShotBookEntry")
	var locker_e: Button = _find(you, "LockerEntry")
	var looks := Locker.new_looks(int(you.view.level)).size()
	_check(looks > 0, "%s news profile has %d new looks at Level %d" % [tag, looks, int(you.view.level)])
	_dot_checks(tag + " news", shot_e, 1, view)
	_dot_checks(tag + " news", locker_e, looks, view)
	var new_words := _visible(you._body, "Label", []).filter(func(l: Label) -> bool: return l.name == "New")
	_check(new_words.size() > 0 and new_words.all(func(l: Label) -> bool: return l.text == YouScreen.WORDS.badge_new),
		"%s new badges show the NEW word (%d)" % [tag, new_words.size()])
	_check(ProgressService.new_items("badges").is_empty(), "%s showing the badges cleared their marks" % tag)
	# You -> Shot book (tap), Back returns to You.
	await _tap(shot_e)
	await _wait(4)
	var book: Control = you.sub
	_check(book != null and book.name == "ShotBook" and book.get_parent() == you, "%s Shot book entry opens the Shot book as You's child" % tag)
	if book == null: return
	_check(book.get_global_rect().encloses(you._column.get_global_rect()), "%s Shot book covers You" % tag)
	await _tap(book._back)
	await _wait(3)
	_check(not is_instance_valid(book) and you.sub == null and is_instance_valid(you) and not you._closing, "%s Shot book Back returns to You" % tag)
	_check(RedDot.has_dot(shot_e), "%s shot dot stays until the shot is seen" % tag)
	# Shot book -> detail: the shot is seen; the dot clears; actions re-emit as shot_action.
	you.open_shot_book()
	await _wait(4)
	book = you.sub
	var got: Array = []
	you.shot_action.connect(func(kind: String, k: String, speed: float) -> void: got.append([kind, k, speed]))
	book.open_detail(key)
	await _wait(4)
	_check(ProgressService.new_items("shots").is_empty(), "%s opening the detail clears the saved NEW mark" % tag)
	_check(not RedDot.has_dot(shot_e), "%s opening the detail clears the shot dot" % tag)
	var detail: Control = book.detail
	_check(detail != null, "%s shot detail open" % tag)
	if detail == null: return
	detail.watch_requested.emit(key, 0.25)
	detail.trial_requested.emit(key)
	detail.practise_requested.emit(key)
	_check(got == [["watch", key, 0.25], ["trial", key, 0.0], ["practise", key, 0.0]], "%s shot_action re-emits kind, key and speed %s" % [tag, got])
	# _on_close (Back key / Escape through the owner): detail, then book, then You.
	you._on_close()
	await _wait(3)
	_check(not is_instance_valid(detail) and is_instance_valid(book) and you.sub == book, "%s first close: the detail only" % tag)
	you._on_close()
	await _wait(3)
	_check(not is_instance_valid(book) and you.sub == null and is_instance_valid(you), "%s second close: the Shot book only" % tag)
	# You -> Locker (tap), Back returns to You; the Locker saw its new looks, the dot goes.
	await _tap(locker_e)
	await _wait(4)
	var locker: Control = you.sub
	_check(locker != null and locker.name == "Locker" and locker.get_parent() == you, "%s Locker entry opens the Locker as You's child" % tag)
	if locker == null: return
	you.open_shot_book()
	await _wait(2)
	_check(you.sub == locker and _find(you, "ShotBook") == null, "%s one sub-screen at a time" % tag)
	await _tap(locker._back)
	await _wait(3)
	_check(not is_instance_valid(locker) and you.sub == null and is_instance_valid(you), "%s Locker Back returns to You" % tag)
	_check(Locker.new_looks(int(you.view.level)).is_empty() and not RedDot.has_dot(locker_e), "%s Locker seen: its dot is cleared" % tag)
	var closed := [0]
	you.closed.connect(func() -> void: closed[0] += 1)
	you._on_close()
	await _wait(2)
	_check(closed[0] == 1 and not is_instance_valid(you), "%s third close: You" % tag)
	# Reopened: nothing new any more.
	you = await _open_you()
	_dot_checks(tag + " reopened", _find(you, "ShotBookEntry"), 0, view)
	_dot_checks(tag + " reopened", _find(you, "LockerEntry"), 0, view)
	_check(_visible(you._body, "Label", []).filter(func(l: Label) -> bool: return l.name == "New").is_empty(), "%s reopened: no NEW badge words" % tag)
	you._on_close()
	await _wait(2)
	# in_match: the detail hides Trial / Watch / Practise; default shows TRIAL on a locked shot.
	var tkey := trial_shot()
	_check(tkey != "", "%s a locked shot with a trial: %s" % [tag, tkey])
	for in_match in [false, true]:
		you = await _open_you({"in_match": in_match})
		you.open_shot_book()
		await _wait(4)
		you.sub.open_detail(tkey)
		await _wait(4)
		var d: Control = you.sub.detail
		var buttons: Array = _visible(d, "Button", []).map(func(b: Button) -> String: return str(b.name))
		if in_match:
			_check(buttons == ["Back"], "%s in_match: the detail has Back only %s" % [tag, buttons])
		else:
			_check(buttons.has("Trial"), "%s default: the detail offers TRIAL %s" % [tag, buttons])
		for i in 3:
			if is_instance_valid(you): you._on_close()
			await _wait(2)
		_check(not is_instance_valid(you), "%s in_match %s: three closes free You" % [tag, in_match])
	# locker_entry false: no Locker entry; the Shot book entry takes the row.
	you = await _open_you({"locker_entry": false})
	_check(_find(you, "LockerEntry") == null and _find(you, "ShotBookEntry") != null, "%s locker_entry false hides the Locker entry" % tag)
	you.open_locker()
	await _wait(2)
	_check(you.sub == null, "%s locker_entry false: open_locker does nothing" % tag)
	_action_checks(tag + " no locker", [_find(you, "ShotBookEntry")], view, Layout.safe_rect(root))
	you.set_options({})
	await _wait(3)
	_check(_find(you, "LockerEntry") != null, "%s set_options({}) brings the Locker entry back" % tag)
	you._on_close()
	await _wait(2)


# --- Boards -----------------------------------------------------------------------------------

func _board_rows() -> Dictionary:
	var world: Array = []
	for i in 6:
		world.append({"rank": i + 1, "name": "Player number %d with a very long Game Center alias" % (i + 1) if i == 1 else "P%d" % (i + 1),
			"value": 6.8 - i * 0.3, "you": false})
	world.append({"rank": 128, "name": "Arjo", "value": 3.47, "you": true})
	var friends: Array = [{"rank": 1, "name": "Pia", "value": 4.12, "you": false}, {"rank": 2, "name": "Arjo", "value": 3.47, "you": true}]
	return {"friends": friends, "world": world}


## Sets the backend for one board state: "ok", "friends_empty", "signed_out" (fake plugin),
## "offline" (the none backend). Returns the plugin object to free, or null.
func _board_backend(state: String) -> Object:
	CloudSave.clear_standin()
	match state:
		"ok", "friends_empty":
			var folder := TEST_ROOT + "cloud/"
			DirAccess.make_dir_recursive_absolute(folder)
			var rows := _board_rows()
			if state == "friends_empty": rows.friends = []
			var f := FileAccess.open(folder + CloudSave.STANDIN_BOARDS_FILE, FileAccess.WRITE)
			f.store_string(JSON.stringify({CloudSave.BOARD_RATING: rows}))
			f.close()
			CloudSave.use_standin(folder)
		"signed_out":
			var fake := SignedOutPlugin.new()
			CloudSave._backend = CloudSave.PluginBackend.new(fake)
			return fake
	return null


## One board state (or the founder card) on the saved profile at the current size.
func _boards_case(state: String, size: Vector2i) -> void:
	var tag := "boards %s %dx%d" % [state, size.x, size.y]
	var fake: Object = _board_backend("offline" if state in ["founder", "not_placed"] else state)
	if state == "founder": Founder.test_end_date = "2099-01-01"
	var you = await _open_you()
	var view := root.get_visible_rect()
	var safe := Layout.safe_rect(root)
	var sections: Array = []
	for sec in you._body.get_children(): sections.append(str(sec.name))
	var want_first := "Founder" if state == "founder" else "Rating"
	_check(sections.size() >= 2 and sections[0] == want_first and sections[sections.find("Rating") + 1] == "Boards",
		"%s sections start %s" % [tag, sections.slice(0, 3)])
	var boards: Control = _find(you, "Boards")
	var rated: Control = _find(boards, "RatedTag")
	_check(rated != null and rated.visible and (rated.get_child(0) as Label).text == Brand.RATED_TAG, "%s RATED tag shown" % tag)
	var want: Dictionary = {"ok": "Board_world", "friends_empty": "Board_world", "signed_out": "BoardsSignedOut",
		"offline": "BoardsOffline", "founder": "BoardsOffline", "not_placed": "BoardsNotPlaced"}
	_check(_find(boards, want[state]) != null, "%s shows %s" % [tag, want[state]])
	match state:
		"ok", "friends_empty":
			var rows := _visible(boards, "HBoxContainer", []).filter(func(r: Node) -> bool: return r.has_meta("board_row"))
			var mine := rows.filter(func(r: Node) -> bool: return bool(r.get_meta("you")))
			_check(mine.size() == (1 if state == "friends_empty" else 2), "%s your row on each board shown (%d)" % [tag, mine.size()])
			for r in mine:
				var you_tag: Control = r.find_child("YouTag", true, false)
				_check(you_tag != null and (you_tag.get_child(0) as Label).text == YouScreen.WORDS.you, "%s your row says '%s'" % [tag, YouScreen.WORDS.you])
				var value: Label = r.find_child("Value", true, false)
				_check(value.text == Brand.value_text(3.47) and value.get_theme_color("font_color") == UiTheme.ACCENT, "%s your row value %s in lime" % [tag, value.text])
			var world_rows: Array = rows.filter(func(r: Node) -> bool: return r.get_parent().get_parent().name == "Board_world")
			_check(world_rows.size() == YouScreen.BOARD_ROWS + 1 and bool(world_rows[-1].get_meta("you")), "%s world: top %d plus your row" % [tag, YouScreen.BOARD_ROWS])
			var fe: Control = _find(_find(boards, "Board_friends"), "Empty")
			_check((fe != null) == (state == "friends_empty"), "%s friends empty state %s" % [tag, "shown" if fe else "absent"])
			if fe != null: _check((fe as Label).text == YouScreen.WORDS.friends_empty, "%s friends empty reads its words" % tag)
		"signed_out":
			var l: Label = _find(boards, "BoardsSignedOut").get_child(0)
			_check(l.text == YouScreen.WORDS.boards_signed_out, "%s '%s'" % [tag, l.text])
		"offline", "founder":
			var texts := _visible(_find(boards, "BoardsOffline"), "Label", []).map(func(x: Label) -> String: return x.text)
			_check(texts == [YouScreen.WORDS.boards_offline, YouScreen.WORDS.boards_offline_note], "%s offline words %s" % [tag, texts])
		"not_placed":
			var l: Label = _find(boards, "BoardsNotPlaced").get_child(0)
			_check(l.text == YouScreen.WORDS.boards_not_placed % [2, Pupr.PLACEMENT_GAMES], "%s '%s'" % [tag, l.text])
	if state == "founder":
		var card: Control = _find(you, "FounderCard")
		var ft: Label = _find(you, "FounderText")
		_check(card != null and ft.text == Founder.announcement() and ft.get_theme_color("font_color") == UiTheme.GOLD, "%s gold founder card '%s'" % [tag, ft.text if ft else ""])
		if card != null:
			var r := card.get_global_rect()
			_check(view.grow(0.5).encloses(r) and safe.grow(0.5).encloses(r), "%s founder card inside viewport and safe area at the top %s" % [tag, r])
	else:
		_check(_find(you, "FounderCard") == null, "%s no founder card while the date is unset" % tag)
	# Scrolled to: the boards section sits inside the viewport and the safe area.
	var scroll: ScrollContainer = you._scroll
	scroll.ensure_control_visible(boards)
	await _wait(3)
	var br := boards.get_global_rect()
	var sr := scroll.get_global_rect()
	var fits := br.size.y <= sr.size.y + 0.5
	_check((not fits or sr.grow(1.0).encloses(br)) and view.grow(0.5).encloses(Rect2(br.position.x, sr.position.y, br.size.x, sr.size.y))
		and safe.grow(0.5).encloses(Rect2(br.position.x, sr.position.y, br.size.x, sr.size.y)),
		"%s boards section inside viewport and safe area when scrolled to %s" % [tag, br])
	var col_rect: Rect2 = you._column.get_global_rect()
	var overflow: Array = []
	for c: Control in _visible(boards, "Control", []):
		var r := c.get_global_rect()
		if r.position.x < col_rect.position.x - 0.5 or r.end.x > col_rect.end.x + 0.5: overflow.append(str(c.name))
	_check(overflow.is_empty(), "%s boards no wider than the column %s" % [tag, overflow.slice(0, 6)])
	_action_checks(tag, _visible(you, "Button", []), view, safe)
	_text_checks(tag, you, view)
	_name_checks(tag, you)
	you._on_close()
	await _wait(2)
	Founder.test_end_date = ""
	CloudSave.clear_standin()
	if fake != null: fake.free()


## A red dot on `entry` exactly when `n` > 0, saying it in words (NEW or the count), inside the
## entry, clear of its caption, white sans text >= 14 pt.
func _dot_checks(tag: String, entry: Button, n: int, view: Rect2) -> void:
	var dot: Control = RedDot.dot_of(entry)
	if n <= 0:
		_check(dot == null, "%s %s: no red dot (nothing new)" % [tag, entry.name])
		return
	_check(dot != null, "%s %s: red dot for %d new" % [tag, entry.name, n])
	if dot == null: return
	var label: Label = dot.get_node("Text")
	_check(label.text == RedDot.text_for(n), "%s %s dot says '%s'" % [tag, entry.name, label.text])
	var r := dot.get_global_rect()
	_check(entry.get_global_rect().grow(0.5).encloses(r), "%s %s dot inside the entry %s in %s" % [tag, entry.name, r, entry.get_global_rect()])
	var cap := RedDot.caption_rect(entry)
	cap.position += entry.get_global_rect().position
	_check(not r.intersects(cap), "%s %s dot clear of the caption" % [tag, entry.name])
	_check(_pt(float(label.get_theme_font_size("font_size")), view) >= 14.0, "%s %s dot text >= 14 pt" % [tag, entry.name])


func _badge_checks(tag: String, you: Node, state: String) -> void:
	var rows := _visible(you._body, "VBoxContainer", []).filter(func(c: Node) -> bool: return c.has_meta("badge"))
	_check(rows.size() == Badges.BADGES.size(), "%s all %d badges listed (%d)" % [tag, Badges.BADGES.size(), rows.size()])
	var looks: Label = _find(you, "BadgesLooks")
	_check(looks != null and looks.text.contains(Badges.WORDS.looks_only), "%s badges looks-only line" % tag)
	var earned := rows.filter(func(c: Node) -> bool: return bool(c.get_meta("earned")))
	var first_rest := rows.size()
	for i in rows.size():
		if not bool(rows[i].get_meta("earned")):
			first_rest = i
			break
	_check(first_rest == earned.size(), "%s earned badges first (%d earned)" % [tag, earned.size()])
	for row in rows:
		var next: Label = row.find_child("Next", true, false)
		if next == null or next.text == "":
			_check(false, "%s badge %s has a next-target line" % [tag, row.get_meta("badge")])
			return
	if state != "news":
		var empty: Control = _find(you, "BadgesEmpty")
		_check(earned.is_empty() and empty != null, "%s no badges: designed empty state" % tag)
		if empty != null:
			var targets := _visible(empty, "Label", []).filter(func(l: Label) -> bool: return l.has_meta("first_target"))
			_check(targets.size() == YouScreen.FIRST_TARGETS.size() and (targets[0] as Label).text.ends_with("for Bronze"),
				"%s empty state names the first targets %s" % [tag, targets.map(func(l): return l.text)])
		var rest: Label = _find(rows[0], "Next")
		_check(rest.text.ends_with("to Bronze") and rest.text.contains(" of "), "%s next target reads '%s'" % [tag, rest.text])
		return
	_check(_find(you, "BadgesEmpty") == null and earned.size() > 0, "%s badges earned, no empty state (%d)" % [tag, earned.size()])
	var words: Array = []
	for row in earned:
		var chip: Control = row.find_child("Tier", true, false)
		var w: String = (chip.get_child(0) as Label).text if chip != null else ""
		words.append(w)
	_check(words.all(func(w): return w in ["Bronze", "Silver", "Gold"]), "%s earned chips carry the tier word %s" % [tag, words])
	var tiers: Array = earned.map(func(r): return Badges.WORDS.tiers.find(r.find_child("Tier", true, false).get_child(0).text))
	var sorted := tiers.duplicate()
	sorted.sort()
	sorted.reverse()
	_check(tiers == sorted, "%s earned highest tier first %s" % [tag, tiers])
	_check(ProgressService.new_items("badges").is_empty(), "%s badges shown: their marks are cleared in the save" % tag)


## Every tread (same maths as TrendSteps._draw) starts at y >= 0 and ends above the baseline row.
func _treads_inside(vals: Array, height: float) -> bool:
	var px: float = YouScreen.TrendSteps.step_px(height)
	var ys: Array = YouScreen.TrendSteps.tread_ys(vals, height)
	if ys.size() != vals.size(): return false
	for y in ys:
		if float(y) < 0.0 or float(y) + px > height - px: return false
	return true


func _run() -> void:
	await _wait(2)
	# The trend's treads stay in their box at any height, for a trend that spans its full range.
	var spread := [1.2, 3.8, 2.0, 5.5, 4.1, 1.0, 6.0]
	for hgt in [36.0, 60.0, 90.0, 120.0, 121.0, 150.0, 240.0]:
		_check(_treads_inside(spread, hgt), "treads inside a %.0f-unit trend box: %s" % [hgt, YouScreen.TrendSteps.tread_ys(spread, hgt)])
	var ys120: Array = YouScreen.TrendSteps.tread_ys(spread, 120.0)
	_check(is_equal_approx(float(ys120.min()), 8.0) and float(ys120.max()) <= 112.0, "highest tread at 8, lowest above the baseline at 120: %s" % [ys120])
	var real_root := PlayerProfile.root
	_check(not FileAccess.get_file_as_string("res://scripts/ui/top_bar.gd").contains(Brand.NAME)
		and not FileAccess.get_file_as_string("res://scripts/ui/you_screen.gd").contains(Brand.NAME),
		"the rating's name is not written in top_bar.gd or you_screen.gd")
	_check(not FileAccess.get_file_as_string("res://scripts/ui/top_bar.gd").contains("func _process")
		and not FileAccess.get_file_as_string("res://scripts/ui/you_screen.gd").contains("func _process"),
		"no _process in either part")
	# (a), (b), (c) of the brief, plus a provisional rating: the widest top bar line.
	for state in ["empty", "placement3", "settled", "provisional", "news"]:
		_save_state(state)
		var v := TopBar.view_now()
		if state == "empty":
			_check(v.hash() == ProgressBook.view(ProgressBook.empty()).hash(), "empty progress gives the empty view")
		for size in SIZES:
			root.size = size
			await _wait(3)
			await _top_bar_case(state, size)
			await _you_case(state, size)
	for size in [Vector2i(720, 1280), Vector2i(375, 667)]:
		root.size = size
		await _wait(3)
		await _hub_case(size)
	_check(not FileAccess.get_file_as_string("res://scripts/ui/you_screen.gd").contains("func _process"), "boards: still no _process")
	for state in ["not_placed", "offline", "signed_out", "ok", "friends_empty", "founder"]:
		_save_state("placement3" if state == "not_placed" else "settled")
		for size in SIZES:
			root.size = size
			await _wait(3)
			await _boards_case(state, size)
	_rm_tree(TEST_ROOT)
	PlayerProfile.root = real_root
	PlayerProfile.drop_cache()
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test root removed")
	print("YOU SCREEN  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
