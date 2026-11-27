extends SceneTree
## The result screen and the result card (docs/GAME_INTERFACE_UPDATE.md Stage 3), built from real
## ProgressBook outcomes: layout at 720x1280 and a 375x667 pt phone (every action inside the
## viewport and the safe area, touch targets >= 44 pt, text >= 14 pt, the pixel font only for
## headings and buttons), the steps reveal in order and a tap reveals them all, a paused tree
## freezes the reveal and the card's hint fade, a Rec game shows no rating change, placement shows
## "game n of 5", the card shows the rating only after placement, the RATED tag, the dock signals.
## Stage 4 (s4-cup-screens): rewards wait for the reveal (or a tap that shows all), then small ones
## show as toasts and big ones as pop-ups, once, and not while paused; "See shot" only where the
## Shot book is reachable; the Level step's first-win and daily lines; the cup line and the card's
## medal line; the card's frame in the Locker colour.
## Stage 5 (s5-replay-view): WATCH / SAVE on the longest-rally line only with info.best_rally_path,
## inside the viewport and the safe area, targets >= 44 pt, live only once the line shows; WATCH
## emits the path, SAVE calls rally_saver and says Saved / Not saved; the rating prompt is asked
## once on a win (stand-in, a profile whose first session is past, in its own test root that is
## removed afterwards) and never on a loss.
## Writes nothing (the profile root points at user://swarm_test/s4-cup-screens/result/, never
## written, removed afterwards).
## Run: godot --headless --path . --fixed-fps 60 -s tools/result_screen_test.gd -- --mobile-runtime

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const ResultScreen = preload("res://scripts/ui/result_screen.gd")
const ResultCard = preload("res://scripts/ui/result_card.gd")
const ProgressBook = preload("res://scripts/progress/progress_book.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const Locker = preload("res://scripts/progress/locker.gd")
const TEST_ROOT := "user://swarm_test/s4-cup-screens/result/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667)]

var _fails := 0
var _checks := 0


func _initialize() -> void:
	PlayerProfile.root = TEST_ROOT
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _frames(n: int) -> void:
	for i in n: await process_frame


func _summary(rated: bool, won := true, mode := "open_play") -> Dictionary:
	return {"mode": mode, "rated": rated, "won": won, "left_early": false, "score": [7, 4] if won else [3, 7],
		"target": 7, "format": 1, "partner": {"id": "lito", "name": "Lito", "rating": 3.2, "level": 1},
		"opponents": [{"id": "mara", "name": "Mara", "rating": 3.6}, {"id": "dex", "name": "Dex", "rating": 3.8}],
		"points_won": 7, "points_lost": 4, "misses": {"NET": 2, "EARLY": 1}, "timing": {"PERFECT": 3},
		"longest_rally": 12, "minutes": 4.0, "date": "2026-11-27"}


## n rated games from an empty book; returns the last outcome.
func _outcome_after(n: int, rated := true) -> Dictionary:
	var p := ProgressBook.empty()
	var out: Dictionary = {}
	for i in n:
		var res := ProgressBook.apply_match(p, _summary(rated, i % 2 == 0))
		p = res.progress
		out = res.outcome
	return out


func _info(outcome: Dictionary, rated: bool, rec := false) -> Dictionary:
	return ResultScreen.info_for(_summary(rated), outcome, rec)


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


func _add(screen: Control, info: Dictionary) -> Control:
	screen.setup(info)
	root.add_child(screen)
	return screen


func _drop(screen: Control) -> void:
	if is_instance_valid(screen):
		root.remove_child(screen)
		screen.queue_free()


func _text_checks(tag: String, screen: Control, ratio: float) -> void:
	var pixel := UiTheme.pixel_font()
	var small := 999.0
	var stray := PackedStringArray()
	for l in _labels(screen, []):
		small = minf(small, l.get_theme_font_size("font_size") * ratio)
		var is_pixel: bool = l.get_theme_font("font") == pixel
		var heading: bool = l.has_meta("pixel_px") or (l.name == "Name" and l.get_parent() != null and screen.find_child("RatingBadge", true, false) != null and screen.find_child("RatingBadge", true, false).is_ancestor_of(l))
		if is_pixel != heading: stray.append(l.text.left(20))
	_check(small >= 14.0 - 0.01, "%s every text >= 14 pt (smallest %.1f pt)" % [tag, small])
	_check(stray.is_empty(), "%s pixel font on headings only (%s)" % [tag, stray])


func _result_layout(tag: String, screen: Control) -> void:
	var view: Rect2 = screen.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(screen.get_viewport())
	var ratio: float = float(root.size.x) / view.size.x
	var buttons := _buttons(screen, [])
	_check(buttons.map(func(b): return b.text) == ["Court board", "Result card", "ONE MORE"], "%s actions Court board, Result card, ONE MORE (%s)" % [tag, buttons.map(func(b): return b.text)])
	var pixel := UiTheme.pixel_font()
	for b in buttons:
		var r: Rect2 = b.get_global_rect()
		_check(view.grow(1).encloses(r) and safe.grow(1).encloses(r), "%s '%s' inside viewport and safe area (%s)" % [tag, b.text, r])
		_check(b.size.y * ratio >= 44.0, "%s '%s' touch target %.1f pt" % [tag, b.text, b.size.y * ratio])
		var fsize: int = b.get_theme_font_size("font_size")
		var text_w: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var box: StyleBox = b.get_theme_stylebox("normal")
		_check(b.get_theme_font("font") == pixel and text_w <= b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) + 0.5, "%s '%s' pixel caption fits" % [tag, b.text])
	if buttons.size() == 3:
		var main: Button = buttons[2]
		_check(main.get_global_rect().end.y >= safe.end.y - 0.15 * safe.size.y, "%s ONE MORE docked at the bottom (ends %.0f of %.0f)" % [tag, main.get_global_rect().end.y, safe.end.y])
		_check(buttons[0].get_global_rect().end.y <= main.get_global_rect().position.y + 0.5 and buttons[1].get_global_rect().end.y <= main.get_global_rect().position.y + 0.5, "%s options sit above ONE MORE" % tag)
		_check(screen._scroll.get_global_rect().end.y <= buttons[0].get_global_rect().position.y + 0.5, "%s steps end above the dock" % tag)
	var head: Control = screen.find_child("Head", true, false)
	_check(head != null and view.grow(1).encloses(head.get_global_rect()), "%s head card inside the screen" % tag)
	_text_checks(tag, screen, ratio)
	var content: float = screen._body.get_combined_minimum_size().y
	print("  %s ratio=%.3f steps %.0f in %.0f" % [tag, ratio, content, screen._scroll.size.y])


func _card_layout(tag: String, card: Control) -> void:
	var view: Rect2 = card.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(card.get_viewport())
	var ratio: float = float(root.size.x) / view.size.x
	var frame: Rect2 = card._frame.get_global_rect()
	_check(safe.grow(1).encloses(frame) and view.grow(1).encloses(frame), "%s picture inside the safe area (%s)" % [tag, frame])
	_check(absf(frame.size.x / frame.size.y - 9.0 / 16.0) < 0.02, "%s picture is 9:16 (%.3f)" % [tag, frame.size.x / frame.size.y])
	_check(_buttons(card, []).is_empty(), "%s no buttons on the picture" % tag)
	var outside := PackedStringArray()
	for l in _labels(card, []):
		if not frame.grow(1).encloses(l.get_global_rect()): outside.append(l.text.left(20))
	var logo: Control = card.find_child("Logo", true, false)
	_check(logo != null and (logo as TextureRect).texture != null and frame.grow(1).encloses(logo.get_global_rect()), "%s logo on the picture" % tag)
	_check(outside.is_empty(), "%s every line inside the picture (%s)" % [tag, outside])
	_text_checks(tag, card, ratio)
	print("  %s picture %s content %.0f" % [tag, frame.size, card._box.get_combined_minimum_size().y])


func _tap(at: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = at
	down.global_position = at
	root.push_input(down)
	var up := down.duplicate()
	up.pressed = false
	root.push_input(up)


## Point on screen space (root.push_input takes window coordinates).
func _to_window(control: Control, local: Vector2) -> Vector2:
	return control.get_viewport().get_final_transform() * (control.get_global_transform_with_canvas() * local)


func _run() -> void:
	root.size = SIZES[0]
	await _frames(2)
	var placement := _outcome_after(2)
	var placed := _outcome_after(7)
	var rec := _outcome_after(1, false)
	_check(bool(placement.unrated) and int(placement.placement_game) == 2, "fixture: placement game 2")
	_check(not bool(placed.unrated) and int(placed.placement_game) == 0, "fixture: placement done after 7 games")

	# --- Layout at both sizes, result and card ---------------------------------------------
	for size in SIZES:
		root.size = size
		await _frames(3)
		var screen: Control = _add(ResultScreen.new(), _info(placed, true))
		await _frames(6)
		_result_layout("result %s" % size, screen)
		var card: Control = _add(ResultCard.new(), _info(placed, true))
		await _frames(6)
		_card_layout("card placed %s" % size, card)
		_drop(card)
		card = _add(ResultCard.new(), _info(placement, true))
		await _frames(6)
		_card_layout("card placement %s" % size, card)
		_drop(card)
		_drop(screen)
	root.size = SIZES[0]
	await _frames(3)

	# --- Reveal in order ----------------------------------------------------------------------
	var s: Control = _add(ResultScreen.new(), _info(placed, true))
	await _frames(1)
	var n: int = s.step_count()
	_check(n == 4, "rated result has 4 steps: rating, level, takeaway, rally (%d)" % n)
	var names: Array = s._steps.map(func(x): return str(x.name))
	_check(names == ["RatingStep", "LevelStep", "TakeawayStep", "Rally"], "step order %s" % [names])
	_check(s.revealed_count() == 0 and s._steps.all(func(x): return x.modulate.a == 0.0), "nothing revealed at first")
	var seen: Array = []
	var in_order := true
	for f in 60 * 3:
		await process_frame
		var c: int = s.revealed_count()
		if seen.is_empty() or seen.back() != c: seen.append(c)
		for i in n:
			if i >= c and s._steps[i].modulate.a > 0.0: in_order = false
	_check(seen == [0, 1, 2, 3, 4] or seen == [1, 2, 3, 4], "steps revealed one by one in order (%s)" % [seen])
	_check(in_order, "no step shows before its turn")
	_check(s.all_revealed() and s._steps.all(func(x): return x.modulate.a > 0.99), "all steps shown after %.1f s" % (ResultScreen.STEP_S * n + 0.4))
	var text := _texts(s)
	_check(text.contains("YOU WON") and text.contains("7-4") and text.contains("With Lito") and text.contains("Against Mara & Dex"), "word, score, who you played")
	_check(s.find_child("RatedTag", true, false) != null and text.contains(Brand.RATED_TAG), "RATED tag on a rated result")
	_check(s.find_child("RatingBadge", true, false) != null and s.find_child("Delta", true, false) != null, "after placement: the badge and the change this game")
	_check(text.contains("Longest rally: 12 shots"), "longest rally line")
	_check(s._bar != null and is_equal_approx(s._bar.value, s._bar_end), "Level bar filled to its end (%.2f)" % (s._bar.value if s._bar else -1.0))
	# Dock signals.
	var got: Array = []
	s.one_more.connect(func(): got.append("one_more"))
	s.show_board.connect(func(): got.append("board"))
	s.show_card.connect(func(): got.append("card"))
	for b in _buttons(s._dock, []): b.pressed.emit()
	_check(got == ["board", "card", "one_more"], "dock signals (%s)" % [got])
	_drop(s)

	# --- A tap reveals all ----------------------------------------------------------------------
	s = _add(ResultScreen.new(), _info(placed, true))
	await _frames(8)
	var head: Control = s.find_child("Head", true, false)
	_tap(_to_window(head, head.size * 0.5))
	await _frames(1)
	_check(s.all_revealed() and s._steps.all(func(x): return x.modulate.a > 0.99), "a tap on the screen reveals every step at once")
	_check(is_equal_approx(s._bar.value, s._bar_end), "the tap also fills the Level bar")
	_drop(s)

	# --- Paused tree freezes the reveal ---------------------------------------------------------
	s = _add(ResultScreen.new(), _info(placed, true))
	await _frames(1)
	paused = true
	await _frames(90)
	_check(s.revealed_count() == 0, "paused: nothing revealed in 1.5 s (%d)" % s.revealed_count())
	paused = false
	await _frames(60)
	_check(s.revealed_count() >= 1, "unpaused: the reveal goes on (%d)" % s.revealed_count())
	_drop(s)

	# --- Rec game: no rating change ---------------------------------------------------------------
	s = _add(ResultScreen.new(), ResultScreen.info_for(_summary(false), rec, true))
	await _frames(2)
	s.reveal_all()
	text = _texts(s)
	_check(s.find_child("RecLine", true, false) != null and text.contains(Brand.NOTHING_COUNTS), "Rec: the line '%s'" % Brand.NOTHING_COUNTS)
	_check(s.find_child("RatingStep", true, false) == null and s.find_child("Delta", true, false) == null and s.find_child("RatingBadge", true, false) == null, "Rec: no rating change")
	_check(s.find_child("RecTag", true, false) != null and s.find_child("RatedTag", true, false) == null, "Rec: REC tag, no RATED tag")
	_check(s.find_child("LevelStep", true, false) != null, "Rec: the Level still moves")
	_drop(s)

	# --- Placement ---------------------------------------------------------------------------------
	s = _add(ResultScreen.new(), _info(placement, true))
	await _frames(2)
	s.reveal_all()
	text = _texts(s)
	_check(text.contains("Placement game 2 of 5"), "placement shows 'game 2 of 5'")
	_check(s.find_child("RatingBadge", true, false) == null and s.find_child("Delta", true, false) == null, "placement: no rating value yet")
	_drop(s)
	var fifth := _outcome_after(5)
	s = _add(ResultScreen.new(), _info(fifth, true))
	await _frames(2)
	s.reveal_all()
	_check(s.find_child("RatingBadge", true, false) != null and _texts(s).contains("Placement done"), "game 5: placement done, the badge shows")
	_drop(s)

	# --- No outcome: no rating and Level rows -----------------------------------------------------
	s = _add(ResultScreen.new(), ResultScreen.info_for(_summary(false), {}, true))
	await _frames(2)
	_check(s.step_count() == 1 and str(s._steps[0].name) == "Rally", "no outcome: only the rally line (%d steps)" % s.step_count())
	_drop(s)

	# --- Level up ------------------------------------------------------------------------------------
	var up := {"counted": true, "rated": false, "level_before": 2, "level_after": 3, "xp_before": 230, "xp_after": 40,
		"xp_needed": 300, "levelled_up": true, "takeaway": {"cause": "", "text": "x"}, "unrated": true}
	s = _add(ResultScreen.new(), ResultScreen.info_for(_summary(false), up, false))
	await _frames(60 * 2)
	var lvl: Label = s.find_child("LevelUp", true, false)
	_check(lvl != null and lvl.visible and lvl.text.contains("Level 3") and (s.find_child("LevelLine", true, false) as Label).text == "Level 3", "level up called out after the fill")
	_drop(s)

	# --- The card ----------------------------------------------------------------------------------
	var card: Control = _add(ResultCard.new(), _info(placed, true))
	await _frames(3)
	text = _texts(card)
	_check(card.find_child("RatingBadge", true, false) != null and text.contains(Brand.NAME), "card after placement shows the rating")
	_check(card.find_child("RatedTag", true, false) != null, "card: RATED tag when it counted")
	_check(text.contains("WON") and text.contains("7-4") and text.contains("You & Lito") and text.contains("Mara & Dex") and text.contains("2026-11-27"), "card: result, score, teams by name, date")
	_check(card.hint_alpha() > 0.99 and text.contains("Take a screenshot"), "hint shown at first")
	paused = true
	await _frames(60 * 3)
	_check(card.hint_alpha() > 0.99, "paused: the hint waits")
	paused = false
	await _frames(60 * 3)
	_check(card.hint_alpha() < 0.01, "the hint fades after 2 s (alpha %.2f)" % card.hint_alpha())
	var closed := [0]
	card.closed.connect(func(): closed[0] += 1)
	_tap(_to_window(card, card.size * 0.5))
	await _frames(1)
	_check(closed[0] == 1, "a tap anywhere closes the card")
	_drop(card)
	card = _add(ResultCard.new(), _info(placement, true))
	await _frames(3)
	_check(card.find_child("RatingBadge", true, false) == null and not _texts(card).contains(Brand.NAME) and not _texts(card).contains("Placement"), "card during placement: nothing about the rating")
	_drop(card)
	card = _add(ResultCard.new(), ResultScreen.info_for(_summary(false), rec, true))
	await _frames(3)
	_check(card.find_child("RatedTag", true, false) == null, "card: no RATED tag on a Rec game")
	_drop(card)

	await _rewards_checks()
	await _cup_checks()
	await _rating_prompt_checks()
	await _watch_save_checks()
	await _rating_asks_once_checks()
	await _frames(2)
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "nothing written to the test profile")
	DirAccess.remove_absolute(TEST_ROOT)
	DirAccess.remove_absolute("user://swarm_test/s4-cup-screens/")
	DirAccess.remove_absolute("user://swarm_test/")
	print("RESULT SCREEN  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


# --- Stage 5: the App Store rating prompt (once per result, after the reveal) ---------------------

func _rating_prompt_checks() -> void:
	const RatingPrompt = preload("res://scripts/platform/rating_prompt.gd")
	RatingPrompt.use_none()
	var s: Control = _add(ResultScreen.new(), _info(_outcome_after(1, false), false, true))
	await _frames(2)
	_check(s.rating_reason == "-", "rating prompt not considered before the reveal ends")
	s.reveal_all()
	_check(s.rating_reason == "no_backend" or s.rating_reason == "first_session", "won court game, no plugin: no ask (%s)" % s.rating_reason)
	_drop(s)
	var standin: RefCounted = RatingPrompt.use_standin()
	var lost := ResultScreen.info_for(_summary(false, false), _outcome_after(1, false), true)
	s = _add(ResultScreen.new(), lost)
	await _frames(2)
	s.reveal_all()
	_check(s.rating_reason == "loss" and standin.requests == 0, "a loss never asks (%s)" % s.rating_reason)
	_drop(s)
	var cup := _info(_outcome_after(1, false), false, true)
	cup["cup"] = {"round": "final", "won": true, "medal": "gold"}
	s = _add(ResultScreen.new(), cup)
	await _frames(2)
	s.reveal_all()
	s.reveal_all()
	# The test profile has no founder record, so this process is the first session: no ask.
	_check(s.rating_reason == "first_session" and standin.requests == 0, "cup win passes the mode rule, first session holds it (%s)" % s.rating_reason)
	_drop(s)
	RatingPrompt.clear_standin()


# --- Stage 5: WATCH / SAVE on the longest rally, the rating prompt asked once -------------------

const BEST_PATH := "user://swarm_test/s5-replay-view/none/match_best.rally"

func _watch_save_checks() -> void:
	for size in SIZES:
		root.size = size
		await _frames(3)
		var tag := "best rally %s" % size
		# Without a best rally: no WATCH / SAVE (the three dock actions only, checked above too).
		var plain: Control = _add(ResultScreen.new(), _info(_outcome_after(1, false), false, true))
		await _frames(4)
		plain.reveal_all()
		var plain_texts: Array = _buttons(plain, []).map(func(b): return b.text)
		_check(not plain_texts.has(ResultScreen.WORDS.watch) and not plain_texts.has(ResultScreen.WORDS.save), "%s: no WATCH / SAVE without a best rally (%s)" % [tag, plain_texts])
		_drop(plain)
		var info := _info(_outcome_after(1, false), false, true)
		info["best_rally_path"] = BEST_PATH
		info["best_rally_seconds"] = 6.4
		var s: Control = _add(ResultScreen.new(), info)
		var saves := [0]
		s.rally_saver = func() -> bool:
			saves[0] += 1
			return true
		var watched: Array = []
		s.watch_rally.connect(func(path: String) -> void: watched.append(path))
		await _frames(4)
		var watch: Button = s.get("_watch")
		var save: Button = s.get("_save")
		_check(watch != null and save != null and watch.get_parent() == s.find_child("RallyActions", true, false), "%s: WATCH and SAVE on the longest-rally line" % tag)
		_check(watch.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s: WATCH not live before its line shows" % tag)
		s.reveal_all()
		await _frames(4)
		_check(watch.mouse_filter == Control.MOUSE_FILTER_STOP and save.mouse_filter == Control.MOUSE_FILTER_STOP, "%s: live once revealed" % tag)
		var view: Rect2 = s.get_viewport().get_visible_rect()
		var safe: Rect2 = Layout.safe_rect(s.get_viewport())
		var ratio: float = float(root.size.x) / view.size.x
		# The steps scroll: bring the line into view first.
		(s._scroll as ScrollContainer).ensure_control_visible(watch)
		await _frames(3)
		for b: Button in [watch, save]:
			var r: Rect2 = b.get_global_rect()
			_check(view.grow(1).encloses(r) and safe.grow(1).encloses(r), "%s '%s' inside viewport and safe area (%s)" % [tag, b.text, r])
			_check(b.size.y * ratio >= 44.0, "%s '%s' touch target %.1f pt" % [tag, b.text, b.size.y * ratio])
			_check(b.get_theme_font_size("font_size") * ratio >= 14.0 - 0.01, "%s '%s' caption >= 14 pt" % [tag, b.text])
			var fsize: int = b.get_theme_font_size("font_size")
			var w: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
			_check(w <= b.size.x + 0.5, "%s '%s' caption fits" % [tag, b.text])
		_text_checks(tag, s, ratio)
		watch.pressed.emit()
		_check(watched == [BEST_PATH], "%s: WATCH emits watch_rally(path) (%s)" % [tag, watched])
		save.pressed.emit()
		save.pressed.emit()
		_check(saves[0] == 1 and save.text == ResultScreen.WORDS.saved and save.disabled, "%s: SAVE calls the saver once and says Saved (%d, %s)" % [tag, saves[0], save.text])
		_drop(s)
	root.size = SIZES[0]
	await _frames(3)
	# A saver that fails (or none): Not saved, and SAVE stays.
	var info2 := _info(_outcome_after(1, false), false, true)
	info2["best_rally_path"] = BEST_PATH
	var s2: Control = _add(ResultScreen.new(), info2)
	await _frames(3)
	s2.reveal_all()
	(s2.get("_save") as Button).pressed.emit()
	_check((s2.get("_save") as Button).text == ResultScreen.WORDS.not_saved and not (s2.get("_save") as Button).disabled, "no saver: SAVE says Not saved")
	_drop(s2)
	_check(not FileAccess.file_exists(BEST_PATH), "WATCH / SAVE checks wrote no rally")


## A profile whose first session is in the past, in its own test root (removed afterwards).
func _rating_asks_once_checks() -> void:
	const RatingPrompt = preload("res://scripts/platform/rating_prompt.gd")
	const ASK_ROOT := "user://swarm_test/s5-replay-view/rating/"
	var keep_root: String = PlayerProfile.root
	PlayerProfile.root = ASK_ROOT
	PlayerProfile.drop_cache()
	var data: Dictionary = PlayerProfile._data()
	data["founder"] = {"first_played": int(Time.get_unix_time_from_system()) - 10 * 86400}
	var standin: RefCounted = RatingPrompt.use_standin()
	var info := _info(_outcome_after(1, false), false, true)
	info["mode"] = "open_play"
	var s: Control = _add(ResultScreen.new(), info)
	await _frames(2)
	_check(standin.requests == 0, "rating: not asked before the reveal ends")
	s.reveal_all()
	s.reveal_all()
	s._show_rewards()
	await _frames(2)
	_check(s.rating_reason == "" and standin.requests == 1, "rating: a win asks once (%s, %d)" % [s.rating_reason, standin.requests])
	_drop(s)
	# Clear the ask that was just saved, then a loss with the same profile: never asks.
	PlayerProfile.set_value(RatingPrompt.SAVE_KEY, {"version": RatingPrompt.SAVE_VERSION, "asked": []})
	var lost := ResultScreen.info_for(_summary(false, false), _outcome_after(1, false), true)
	lost["mode"] = "open_play"
	s = _add(ResultScreen.new(), lost)
	await _frames(2)
	s.reveal_all()
	await _frames(2)
	_check(s.rating_reason == "loss" and standin.requests == 1, "rating: a loss never asks (%s, %d)" % [s.rating_reason, standin.requests])
	_drop(s)
	RatingPrompt.clear_standin()
	for f in DirAccess.get_files_at(ASK_ROOT): DirAccess.remove_absolute(ASK_ROOT + f)
	DirAccess.remove_absolute(ASK_ROOT)
	DirAccess.remove_absolute("user://swarm_test/s5-replay-view/none/")
	DirAccess.remove_absolute("user://swarm_test/s5-replay-view/")
	PlayerProfile.root = keep_root
	PlayerProfile.drop_cache()


# --- Stage 4: rewards, the Level step's lines, the cup -------------------------------------------

func _popups(node: Node) -> Array:
	return node.get_children().filter(func(c): return c.get_script() == ResultScreen.RewardPopup)


func _toast(node: Node) -> Node:
	return node.get_node_or_null(ResultScreen.RewardToast.NODE_NAME)


## A fake outcome: a counted Rec game with the first win of the day and the daily challenge done,
## two small rewards and two big ones (level up, a new shot).
func _reward_outcome() -> Dictionary:
	return {"counted": true, "rated": false, "level_before": 2, "level_after": 3, "xp_before": 230, "xp_after": 40,
		"xp_needed": 300, "levelled_up": true, "takeaway": {"cause": "", "text": "Keep the dink low"}, "unrated": true,
		"first_win_bonus": true, "daily_done": true,
		"rewards": [
			ProgressBook.reward("level_up", "level_3", true, "Level 3", "New looks may be open"),
			{"kind": "shot", "id": "roll_dink", "big": true, "title": "Roll Dink", "line": "Opened in a match", "tier": 1},
			ProgressBook.reward("first_win", "first_win_x", false, "First win of the day", "Double Level progress: +40 XP"),
			ProgressBook.reward("daily", "daily_x", false, "Daily challenge done", "Win a game: +100 XP"),
		]}


func _rewards_checks() -> void:
	var info := ResultScreen.info_for(_summary(false), _reward_outcome(), true)
	_check((info.rewards as Array).size() == 4, "info_for carries the outcome's rewards (%d)" % (info.rewards as Array).size())
	var s: Control = _add(ResultScreen.new(), info)
	await _frames(2)
	var text := _texts(s)
	var first: Label = s.find_child("FirstWin", true, false)
	var daily: Label = s.find_child("DailyDone", true, false)
	_check(first != null and first.text == "First win today: double Level progress", "Level step: the first-win line")
	_check(daily != null and daily.text == "Daily challenge done +100", "Level step: the daily challenge line")
	_check(first != null and s.find_child("LevelStep", true, false).is_ancestor_of(first), "the lines sit in the Level step")
	_check(_toast(s) == null and _popups(s).is_empty() and not s.rewards_shown(), "no reward before the reveal")
	# Paused: the reveal and the rewards wait.
	paused = true
	await _frames(60 * 3)
	_check(_toast(s) == null and _popups(s).is_empty(), "paused: no reward shows")
	paused = false
	var n: int = s.step_count()
	var shown_at := -1
	for f in 60 * 4:
		await process_frame
		if shown_at < 0 and s.rewards_shown(): shown_at = f
		if shown_at < 0 and not s.all_revealed() and (_toast(s) != null or not _popups(s).is_empty()):
			_check(false, "a reward showed before the reveal ended")
			break
	_check(shown_at >= 0 and s.all_revealed(), "rewards after the reveal (frame %d of a %d-step reveal)" % [shown_at, n])
	_check(shown_at >= int(n * ResultScreen.STEP_S * 60) - 2, "not before the last step (frame %d)" % shown_at)
	var toast := _toast(s)
	_check(toast != null and (toast.rewards as Array).size() == 2 and (toast.rewards as Array).all(func(r): return not r.big), "the two small rewards as toasts")
	var pops := _popups(s)
	_check(pops.size() == 1 and str(pops[0].reward.kind) == "level_up", "one pop-up at a time, the level up first")
	_check(pops.size() == 1 and _buttons(pops[0], []).map(func(b): return b.text) == ["Nice"], "in a match: no See shot, only Nice (%s)" % [_buttons(pops[0], []).map(func(b): return b.text) if pops.size() == 1 else []])
	if pops.size() == 1:
		pops[0]._on_close()
		await _frames(2)
	pops = _popups(s)
	_check(pops.size() == 1 and str(pops[0].reward.kind) == "shot" and _buttons(pops[0], []).map(func(b): return b.text) == ["Nice"], "then the new shot, Nice only")
	if pops.size() == 1:
		pops[0]._on_close()
		await _frames(2)
	_check(_popups(s).is_empty(), "every pop-up closed")
	s.reveal_all()
	await _frames(2)
	_check(_popups(s).is_empty(), "the rewards show once")
	_drop(s)
	# A tap that shows everything shows the rewards at once.
	s = _add(ResultScreen.new(), info)
	await _frames(6)
	var head: Control = s.find_child("Head", true, false)
	_tap(_to_window(head, head.size * 0.5))
	await _frames(2)
	_check(s.all_revealed() and s.rewards_shown() and _toast(s) != null and _popups(s).size() == 1, "a tap shows every step and the rewards at once")
	_drop(s)
	# Where the Shot book is reachable, the new shot offers See shot.
	s = ResultScreen.new()
	s.shot_book_reachable = true
	_add(s, ResultScreen.info_for(_summary(false), {"counted": false, "rewards": [{"kind": "shot", "id": "roll_dink", "big": true, "title": "Roll Dink", "line": "", "tier": 1}]}, true))
	var seen: Array = []
	s.see_shot.connect(func(id): seen.append(id))
	s.reveal_all()
	await _frames(2)
	pops = _popups(s)
	var see: Button = null
	if pops.size() == 1:
		for b in _buttons(pops[0], []):
			if b.text == "See shot": see = b
	_check(see != null, "Shot book reachable: the new shot offers See shot")
	if see != null: see.pressed.emit()
	await _frames(2)
	_check(seen == ["roll_dink"] and _popups(s).is_empty(), "See shot emits see_shot(id) and closes (%s)" % [seen])
	_drop(s)
	# No steps and no rewards: nothing shows.
	s = _add(ResultScreen.new(), {"won": true, "score": [7, 2], "partner": "", "opponents": [], "outcome": {}, "rewards": []})
	await _frames(3)
	_check(s.rewards_shown() and _toast(s) == null and _popups(s).is_empty(), "no rewards: no toast, no pop-up")
	_drop(s)


func _cup_checks() -> void:
	var info := _info(_outcome_after(1, false), false, true)
	info["cup"] = {"round": "semi", "won": true, "medal": ""}
	var s: Control = _add(ResultScreen.new(), info)
	await _frames(3)
	var line: Label = s.find_child("CupLine", true, false)
	_check(line != null and line.text == "Court 1 Cup · Semifinal won · Final next", "cup line after a semifinal win (%s)" % (line.text if line else "-"))
	_drop(s)
	info["cup"] = {"round": "final", "won": true, "medal": "gold"}
	s = _add(ResultScreen.new(), info)
	await _frames(3)
	line = s.find_child("CupLine", true, false)
	_check(line != null and line.text == "Court 1 Cup · Final won · Gold medal", "cup line with the medal (%s)" % (line.text if line else "-"))
	_drop(s)
	info["cup"] = {"round": "semi", "won": false, "medal": "bronze"}
	s = _add(ResultScreen.new(), info)
	await _frames(3)
	line = s.find_child("CupLine", true, false)
	_check(line != null and line.text == "Court 1 Cup · Semifinal lost · Bronze medal", "cup line after a semifinal loss (%s)" % (line.text if line else "-"))
	_drop(s)
	s = _add(ResultScreen.new(), _info(_outcome_after(1, false), false, true))
	await _frames(3)
	_check(s.find_child("CupLine", true, false) == null, "no cup line for a court game")
	_drop(s)
	# The card: frame in the Locker colour, a medal line for a finished cup.
	info["cup"] = {"round": "final", "won": false, "medal": "silver"}
	var card: Control = _add(ResultCard.new(), info)
	await _frames(3)
	var medal: Label = card.find_child("Medal", true, false)
	_check(medal != null and medal.text == "Court 1 Cup · Silver medal", "card: the medal line (%s)" % (medal.text if medal else "-"))
	var frame_style: StyleBoxFlat = card._frame.get_theme_stylebox("panel")
	_check(frame_style != null and frame_style.border_color == Locker.colour(), "card: frame in the Locker colour")
	_drop(card)
	info["cup"] = {"round": "semi", "won": true, "medal": ""}
	card = _add(ResultCard.new(), info)
	await _frames(3)
	_check(card.find_child("Medal", true, false) == null, "card: no medal line before the cup is over")
	_drop(card)
