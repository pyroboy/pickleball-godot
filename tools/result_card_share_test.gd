extends SceneTree
## The result card's SHARE button (docs/GAME_INTERFACE_UPDATE.md Stage 5, package s5-share-card):
## with no share sheet there is no button (today's card); with the stand-in, Back and SHARE sit
## under the picture, inside the viewport and the safe area at 720x1280 and a 375x667 pt phone,
## >= 44 pt tall, captions fit, text >= 14 pt. A press hides the row and the hint for the shot,
## writes the PNG under the test profile, shows them again, and hands the absolute path and the
## share text to the share sheet once (a double press shares once). An empty picture shares
## nothing and says so. Your saved name shows in your pair only when one is saved.
## Writes only under user://swarm_test/result_card_share_test/ (deleted afterwards).
## Run: godot --headless --path . --fixed-fps 60 -s tools/result_card_share_test.gd -- --mobile-runtime

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const ResultScreen = preload("res://scripts/ui/result_screen.gd")
const ResultCard = preload("res://scripts/ui/result_card.gd")
const ShareSheet = preload("res://scripts/platform/share_sheet.gd")
const PlayerName = preload("res://scripts/progress/player_name.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const TEST_ROOT := "user://swarm_test/result_card_share_test/"
const SHARED := TEST_ROOT + "shared_out/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667)]

var _fails := 0
var _checks := 0
var _captures := 0
var _seen_hidden := false
var _card: Control


func _initialize() -> void:
	_wipe(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _frames(n: int) -> void:
	for i in n: await process_frame


func _info() -> Dictionary:
	var summary := {"mode": "open_play", "rated": false, "won": true, "left_early": false, "score": [7, 4],
		"target": 7, "format": 1, "partner": {"id": "lito", "name": "Lito", "rating": 3.2, "level": 1},
		"opponents": [{"id": "mara", "name": "Mara", "rating": 3.6}, {"id": "dex", "name": "Dex", "rating": 3.8}],
		"points_won": 7, "points_lost": 4, "misses": {}, "timing": {}, "longest_rally": 12, "minutes": 4.0,
		"date": "2026-11-27"}
	return ResultScreen.info_for(summary, {}, true)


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


func _add(info: Dictionary) -> Control:
	var card: Control = ResultCard.new()
	card.setup(info)
	root.add_child(card)
	return card


func _drop(card: Control) -> void:
	if is_instance_valid(card):
		root.remove_child(card)
		card.queue_free()


func _wipe(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	d.include_hidden = true
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if d.current_is_dir(): _wipe(path.path_join(n))
		else: d.remove(n)
		n = d.get_next()
	DirAccess.remove_absolute(path)


func _capture_image() -> Image:
	_captures += 1
	var share: Button = _card.find_child("Share", true, false)
	var back: Button = _card.find_child("Back", true, false)
	var hint: Label = _card.find_child("Hint", true, false)
	_seen_hidden = not share.is_visible_in_tree() and not back.is_visible_in_tree() and hint.self_modulate.a == 0.0
	return Image.create(36, 64, false, Image.FORMAT_RGBA8)


func _layout(tag: String, card: Control) -> void:
	var view: Rect2 = card.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(card.get_viewport())
	var ratio: float = float(root.size.x) / view.size.x
	var buttons := _buttons(card, [])
	_check(buttons.map(func(b): return b.text) == ["Back", "SHARE"], "%s Back and SHARE (%s)" % [tag, buttons.map(func(b): return b.text)])
	var frame: Rect2 = card._frame.get_global_rect()
	_check(safe.grow(1).encloses(frame), "%s picture still inside the safe area" % tag)
	for b: Button in buttons:
		var r := b.get_global_rect()
		_check(view.grow(1).encloses(r) and safe.grow(1).encloses(r), "%s %s inside the viewport and safe area (%s)" % [tag, b.text, r])
		_check(r.size.y * ratio >= 44.0 - 0.01 and r.size.x * ratio >= 44.0 - 0.01, "%s %s >= 44 pt (%.0f x %.0f pt)" % [tag, b.text, r.size.x * ratio, r.size.y * ratio])
		var font := b.get_theme_font("font")
		var fs := b.get_theme_font_size("font_size")
		var w := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_check(w <= r.size.x - 8.0, "%s %s caption fits (%.0f in %.0f)" % [tag, b.text, w, r.size.x])
		_check(fs * ratio >= 14.0 - 0.01, "%s %s caption >= 14 pt (%.1f)" % [tag, b.text, fs * ratio])
		_check(r.position.y >= frame.end.y - 1.0, "%s %s under the picture, not on it" % [tag, b.text])
	var small := 999.0
	for l in _labels(card, []): small = minf(small, l.get_theme_font_size("font_size") * ratio)
	_check(small >= 14.0 - 0.01, "%s every text >= 14 pt (smallest %.1f pt)" % [tag, small])


func _run() -> void:
	root.size = SIZES[0]
	await _frames(2)

	# --- No share sheet: today's card, no buttons -------------------------------------------------
	ShareSheet.clear_standin()
	_check(not ShareSheet.available(), "fixture: headless run has the none backend")
	var card := _add(_info())
	await _frames(4)
	_check(card.find_child("Share", true, false) == null and _buttons(card, []).is_empty(), "none backend: no SHARE, no buttons")
	var text := "\n".join(_labels(card, []).map(func(l): return l.text))
	_check(text.contains("You & Lito"), "no saved name: today's 'You & Lito'")
	_drop(card)

	# --- Stand-in: layout at both sizes ------------------------------------------------------------
	ShareSheet.use_standin(SHARED)
	for size in SIZES:
		root.size = size
		await _frames(3)
		card = _add(_info())
		await _frames(6)
		_layout("standin %s" % size, card)
		_drop(card)
	root.size = SIZES[0]
	await _frames(3)

	# --- Press: capture, save, share once ------------------------------------------------------------
	_card = _add(_info())
	await _frames(4)
	_card.capture_override = _capture_image
	var backend: RefCounted = ShareSheet.backend()
	var closed := [0]
	_card.closed.connect(func(): closed[0] += 1)
	var share_btn: Button = _card.find_child("Share", true, false)
	share_btn.pressed.emit()
	share_btn.pressed.emit()       # a second press while the first runs
	_check(_card.is_capturing(), "capture running after the press")
	_card._on_close()
	_check(closed[0] == 0, "Back waits while the capture runs")
	for i in 30:
		await process_frame
		if not _card.is_capturing(): break
	var png := TEST_ROOT + ResultCard.SHARE_FILE
	_check(_captures == 1, "one capture for two presses (%d)" % _captures)
	_check(_seen_hidden, "SHARE, Back and the hint hidden during the capture")
	_check(share_btn.is_visible_in_tree() and (_card.find_child("Back", true, false) as Button).is_visible_in_tree(), "SHARE and Back shown again after")
	_check(FileAccess.file_exists(png) and Image.load_from_file(png) != null, "PNG written under the test root")
	_check(backend.requests.size() == 1, "shared once (%d)" % backend.requests.size())
	if backend.requests.size() > 0:
		var req: Dictionary = backend.requests[0]
		_check(req.path == ProjectSettings.globalize_path(png) and req.path.is_absolute_path() and not req.path.begins_with("user://"), "globalized path handed over (%s)" % req.path)
		_check(req.text == ResultCard.WORDS.share_text and req.mime == "image/png", "share text and PNG type (%s)" % req.text)
		_check(FileAccess.file_exists(req.dest), "stand-in received the picture")
	var note: Label = _card.find_child("ShareNote", true, false)
	_check(note != null and not note.visible, "no failure line on success")
	_drop(_card)

	# --- Empty picture: nothing shared, the line says so ------------------------------------------
	_card = _add(_info())
	await _frames(4)
	_card.capture_override = func() -> Image: return Image.new()
	var before: int = backend.requests.size()
	DirAccess.remove_absolute(png)
	var ok: bool = await _card.share()
	note = _card.find_child("ShareNote", true, false)
	_check(not ok and backend.requests.size() == before and not FileAccess.file_exists(png), "empty image: nothing written, nothing shared")
	_check(note != null and note.visible and note.text == "Could not make the picture", "empty image: the line says so")
	_drop(_card)

	# --- Share text names the rating through Brand only ---------------------------------------
	_check(str(ResultCard.WORDS.share_text_rated).contains(Brand.NAME), "rated share text uses Brand.NAME")

	# --- Saved name ----------------------------------------------------------------------------------
	_check(PlayerName.save("Arjo") == "Arjo" and PlayerName.has_name(), "fixture: name saved")
	card = _add(_info())
	await _frames(4)
	text = "\n".join(_labels(card, []).map(func(l): return l.text))
	_check(text.contains("Arjo & Lito") and not text.contains("You & Lito"), "saved name shows in your pair")
	_drop(card)

	ShareSheet.clear_standin()
	await _frames(2)
	_wipe(TEST_ROOT)
	DirAccess.remove_absolute("user://swarm_test/")
	print("RESULT CARD SHARE  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
