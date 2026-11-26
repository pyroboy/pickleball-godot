extends SceneTree
## Photo mode as a clean view for screen recording (docs/GAME_INTERFACE_UPDATE.md, Stage 1
## item 6). Loads a match, records one real rally in memory, opens pause > Photo mode and
## presses HIDE; then lists everything still drawn in screen space (every CanvasItem in every
## CanvasLayer and on the root canvas: visible, in the tree, non-zero size, inside the
## viewport) and checks that only the logo watermark and the pixel post effect remain, and
## nothing at all with LOGO off. A tap brings the panel back, DONE brings the HUD back. The
## recorded rally is written to a test folder (never user://rallies), loaded with the panel's
## own rally path, played with PLAY and hidden with HIDE: it must advance with nothing on screen.
## Checked at 720x1280 and at a phone 375x667.
## Run: godot --headless --path . --fixed-fps 60 -s tools/photo_clean_view_test.gd -- --mobile-runtime

const TEST_DIR := "user://photo_clean_view_test"
const RALLY_WAIT_SECONDS := 90.0

var _game: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _fails := 0
var _checks := 0
var _rally_path := ""
var _rally_seconds := 0.0
var _rally_wait_from := 0.0
var _last_serve_at := -10.0
var _prompt_restore = null    # [had key, old value] for the in-memory rally_prompt setting
var _sizes := [Vector2i(720, 1280), Vector2i(375, 667)]
var _size_index := 0
var _play_from := 0.0
var _play_samples: Array = []

class Driver extends Node:
	var bench
	func _process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new()
	d.bench = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _pc() -> Node: return root.get_node("PauseController")

func _menu() -> Node:
	var m = _pc()._menu
	return m if is_instance_valid(m) else null

func _photo() -> Node:
	var m = _menu()
	if m == null: return null
	var p = m.get("_photo_mode")
	return p if is_instance_valid(p) else null

func _history() -> Node: return _game.get("photo_history")

func _button(node: Node, text: String) -> Button:
	for c in node.find_children("*", "Button", true, false):
		if (c as Button).text == text: return c
	return null

func _press(text: String) -> void:
	var b := _button(_photo(), text)
	_check(b != null and b.is_visible_in_tree(), "photo panel has a visible %s button" % text)
	if b != null: b.pressed.emit()

# ---- what is on screen ----

## The CanvasLayer an item draws in (null = the root canvas), and whether every layer and
## item on the way up is visible. Items inside a SubViewport are not drawn on screen.
func _screen_state(item: CanvasItem) -> Dictionary:
	var node: Node = item
	var layer: CanvasLayer = null
	while node != null and node != root:
		if node is SubViewport: return {"on_screen": false}
		if node is CanvasItem and not (node as CanvasItem).visible: return {"on_screen": false}
		if node is CanvasItem and (node as CanvasItem).modulate.a <= 0.01: return {"on_screen": false}
		if node is CanvasLayer:
			if not (node as CanvasLayer).visible: return {"on_screen": false}
			if layer == null: layer = node
		node = node.get_parent()
	return {"on_screen": true, "layer": layer}

## Whether this item paints anything itself (containers and bare Controls only lay out).
func _paints(item: CanvasItem) -> bool:
	if item.self_modulate.a <= 0.01: return false
	var script: Script = item.get_script()
	if script != null and item.has_method("_draw"): return true
	if item is Label: return (item as Label).text.strip_edges() != ""
	if item is RichTextLabel: return (item as RichTextLabel).text.strip_edges() != ""
	if item is Button: return true
	if item is TextureRect: return (item as TextureRect).texture != null
	if item is ColorRect: return (item as ColorRect).color.a > 0.01 or (item as ColorRect).material != null
	if item is NinePatchRect: return (item as NinePatchRect).texture != null
	if item is Range or item is LineEdit or item is TextEdit: return true
	if item is PanelContainer or item is Panel:
		var box: StyleBox = (item as Control).get_theme_stylebox("panel")
		return box != null and not (box is StyleBoxEmpty)
	if item is Node2D: return true
	if item is Control: return (item as Control).material != null
	return true

## Everything still painted on screen: [{path, kind, layer, rect}].
func _visible_items() -> Array:
	var out: Array = []
	var view: Rect2 = root.get_visible_rect()
	for node in root.find_children("*", "CanvasItem", true, false):
		var item := node as CanvasItem
		if not item.is_inside_tree() or not item.is_visible_in_tree(): continue
		var state := _screen_state(item)
		if not state.on_screen or not _paints(item): continue
		var rect := Rect2()
		if item is Control:
			rect = (item as Control).get_global_rect()
			if rect.size.x < 0.5 or rect.size.y < 0.5: continue
			if not view.intersects(rect): continue
		var layer: CanvasLayer = state.layer
		out.append({"node": item, "path": str(root.get_path_to(item)), "kind": item.get_class(), "layer": layer.name if layer != null else "<root canvas>", "rect": rect})
	return out

## Allowed after HIDE: the pixel post effect (part of the look), photo mode's own focus blur
## (part of the picture) and, when LOGO is on, the logo watermark.
func _allowed(entry: Dictionary, logo_on: bool) -> bool:
	if entry.layer in ["PixelPost", "PhotoFocusBlur"]: return true
	var photo := _photo()
	return logo_on and photo != null and entry.node == photo.get("_logo")

func _clean_check(tag: String, logo_on: bool) -> void:
	var items := _visible_items()
	var extra: Array = []
	var kept: Array = []
	for entry in items:
		if _allowed(entry, logo_on): kept.append("%s [%s]" % [entry.path, entry.layer])
		else: extra.append("%s (%s, layer %s, rect %s)" % [entry.path, entry.kind, entry.layer, entry.rect])
	print("  %s on screen: %s" % [tag, kept])
	for line in extra: print("    still shown: ", line)
	_check(extra.is_empty(), "%s: nothing but the allowed layers is drawn (%d extra)" % [tag, extra.size()])
	var photo := _photo()
	var logo_shown := false
	for entry in items:
		if photo != null and entry.node == photo.get("_logo"): logo_shown = true
	_check(logo_shown == logo_on, "%s: logo watermark %s" % [tag, "shown" if logo_on else "gone"])
	if logo_on and photo != null:
		var logo: Control = photo.get("_logo")
		_check(root.get_visible_rect().encloses(logo.get_global_rect()), "%s: logo inside the viewport %s" % [tag, logo.get_global_rect()])

## The panel as laid out now: inside the viewport, and each button's size in points.
func _panel_layout(tag: String) -> void:
	var photo := _photo()
	var view: Rect2 = root.get_visible_rect()
	var panel: Rect2 = (photo.get("_panel") as Control).get_global_rect()
	_check(view.encloses(panel), "%s photo panel inside viewport %s (panel %s)" % [tag, view.size, panel])
	var pt_per_unit: float = float(root.size.x) / view.size.x   # window pixels = points in this test
	var small: Array = []
	for b in (photo.get("_panel") as Node).find_children("*", "Button", true, false):
		if not (b as Button).is_visible_in_tree(): continue
		if (b as Button).size.y * pt_per_unit < 44.0: small.append("%s %.0f pt" % [(b as Button).text, (b as Button).size.y * pt_per_unit])
	# Not a new screen (not this package's to resize): reported, not failed.
	print("  NOTE %s photo panel buttons under 44 pt tall: %s" % [tag, small])

# ---- the recorded rally ----

func _on_rally_ready(seconds: float) -> void:
	if _rally_path != "": return
	var history := _history()
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	var path := "%s/test.rally" % TEST_DIR
	var native = history.get("_native")
	var ok := false
	if native != null:
		ok = bool(native.save_finished(path, Engine.physics_ticks_per_second))
	else:
		ok = _write_script_rally(history, path)
	if ok:
		_rally_path = path
		_rally_seconds = seconds
	print("  rally recorded: %.1f s, %s, native=%s" % [seconds, "written to " + path if ok else "NOT written", native != null])

## The script recorder's file format (photo_history.gd save_last_rally), to a test path.
func _write_script_rally(history: Node, path: String) -> bool:
	var rally: Array = history.get("_last_rally")
	if rally.is_empty(): return false
	var file := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null: return false
	var rows: Array = rally[0][0]
	file.store_32(history.RALLY_VERSION)
	file.store_32(Engine.physics_ticks_per_second)
	file.store_32(rally.size())
	file.store_32(rows.size())
	for row in rows: file.store_32((row as Array).size())
	for record in rally:
		var numbers := PackedFloat32Array()
		for row in record[0]:
			for xf: Transform3D in row:
				numbers.append_array(PackedFloat32Array([xf.basis.x.x, xf.basis.x.y, xf.basis.x.z, xf.basis.y.x, xf.basis.y.y, xf.basis.y.z, xf.basis.z.x, xf.basis.z.y, xf.basis.z.z, xf.origin.x, xf.origin.y, xf.origin.z]))
		var at: Vector3 = record[1]
		var motion: Vector3 = record[2] if record[2] is Vector3 else Vector3.ZERO
		var turn: Basis = record[3] if record[3] is Basis else Basis.IDENTITY
		numbers.append_array(PackedFloat32Array([at.x, at.y, at.z, motion.x, motion.y, motion.z, turn.x.x, turn.x.y, turn.x.z, turn.y.x, turn.y.y, turn.y.z, turn.z.x, turn.z.y, turn.z.z]))
		file.store_buffer(numbers.to_byte_array())
	file.close()
	return true

func _cleanup() -> void:
	var dir := DirAccess.open(TEST_DIR)
	if dir != null:
		for name in dir.get_files(): DirAccess.remove_absolute("%s/%s" % [TEST_DIR, name])
		DirAccess.remove_absolute(TEST_DIR)
	_restore_prompt()

## The recorder only runs while a rally could be saved (REC on or the save question on).
## The question is switched on in memory for the test (never saved) and put back after.
func _force_prompt() -> void:
	var settings: Node = root.get_node_or_null("Settings")
	if settings == null: return
	var config: ConfigFile = settings.get("_config")
	if config == null: return
	if bool(settings.call("get_value", "video.rally_record", false)) or bool(settings.call("get_value", "video.rally_prompt", true)): return   # already on: nothing to change
	_prompt_restore = [config.has_section_key("video", "rally_prompt"), config.get_value("video", "rally_prompt", true)]
	config.set_value("video", "rally_prompt", true)

func _restore_prompt() -> void:
	if _prompt_restore == null: return
	var config: ConfigFile = root.get_node("Settings").get("_config")
	if _prompt_restore[0]: config.set_value("video", "rally_prompt", _prompt_restore[1])
	elif config.has_section_key("video", "rally_prompt"): config.erase_section_key("video", "rally_prompt")
	_prompt_restore = null

func _finish() -> void:
	_cleanup()
	print("PHOTO CLEAN VIEW  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _tap_center() -> void:
	var at: Vector2 = root.get_visible_rect().size * 0.5
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.position = at
	down.pressed = true
	_photo()._input(down)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = at
	up.pressed = false
	_photo()._input(up)

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and is_instance_valid(_game) and _game.is_inside_tree(): current_scene = _game
	if _wait > 0: _wait -= delta; return
	match _step:
		0:
			if _t < 1.5: return
			root.size = _sizes[0]
			var history := _history()
			_check(history != null, "match has a photo_history recorder")
			# The HUD's save question / REC must never write to user://rallies from this test.
			var hud = _game.get("hud")
			if hud != null and history.rally_ready.is_connected(hud.on_rally_ready): history.rally_ready.disconnect(hud.on_rally_ready)
			history.rally_ready.connect(_on_rally_ready)
			_force_prompt()
			_rally_wait_from = _t
		1:
			# Play until one rally has been recorded (or give up and test the paused moment only).
			# The human seat has no input here: when it is your serve, serve for it.
			if _rally_path == "" and _t - _rally_wait_from < RALLY_WAIT_SECONDS:
				if int(_game.game_state) == 0 and _game.human_may_serve() and _t - _last_serve_at > 2.0:
					_last_serve_at = _t
					_game._perform_serve(0.6)
				return
			_restore_prompt()
			# A rally can be recorded headless, so not getting one is a failure, not a skip:
			# Stage 5's replay view depends on the replay half of this test.
			_check(_rally_path != "" and FileAccess.file_exists(_rally_path), "a rally was recorded and written within %.0f s (%s)" % [RALLY_WAIT_SECONDS, _rally_path])
			_pc().open(); _wait = 0.3
		2:
			_check(paused and _menu() != null, "pause opens")
			_menu()._on_photo_mode(); _wait = 0.4
		3:
			var photo := _photo()
			_check(photo != null, "photo mode opens from the pause menu")
			if photo == null: _finish(); return
			_check((photo.get("_panel") as Control).visible, "photo panel shown on entry")
			_step = 10; return
		# ---- per screen size: layout, HIDE, LOGO off, tap back ----
		10:
			var tag := "%dx%d" % [_sizes[_size_index].x, _sizes[_size_index].y]
			root.size = _sizes[_size_index]; _wait = 0.3
			print("--- size ", tag)
		11:
			_panel_layout("%dx%d" % [_sizes[_size_index].x, _sizes[_size_index].y])
			_press("HIDE"); _wait = 0.2
		12:
			var tag := "%dx%d HIDE, LOGO on" % [_sizes[_size_index].x, _sizes[_size_index].y]
			_check(not (_photo().get("_panel") as Control).visible and not (_photo().get("_hint") as Control).visible, tag + ": panel and hint hidden")
			_clean_check(tag, true)
			_tap_center(); _wait = 0.2
		13:
			_check((_photo().get("_panel") as Control).visible, "%dx%d: a tap brings the panel back" % [_sizes[_size_index].x, _sizes[_size_index].y])
			_press("LOGO"); _press("HIDE"); _wait = 0.2
		14:
			_clean_check("%dx%d HIDE, LOGO off" % [_sizes[_size_index].x, _sizes[_size_index].y], false)
			_tap_center(); _wait = 0.2
		15:
			_check((_photo().get("_panel") as Control).visible, "%dx%d: a tap brings the panel back (LOGO off)" % [_sizes[_size_index].x, _sizes[_size_index].y])
			_press("LOGO"); _wait = 0.1
			_size_index += 1
			if _size_index < _sizes.size(): _step = 10; return
			_size_index = 0
			root.size = _sizes[0]
			_step = 20; return
		# ---- a saved rally playing with the panel hidden ----
		20:
			if _rally_path == "": _step = 30; return
			var photo := _photo()
			photo._pick_rally(_rally_path); _wait = 0.2
		21:
			var photo := _photo()
			var loaded: bool = _history().viewing_saved
			_check(loaded, "the recorded rally loads in photo mode (%.1f s)" % _rally_seconds)
			if not loaded: _step = 30; return
			_check((photo.get("_rewind_row") as Control).visible and (photo.get("_play_button") as Control).visible, "rally scrub row and PLAY shown with the panel up")
			_press("PLAY"); _press("HIDE")
			_play_from = float((photo.get("_rewind_slider") as HSlider).value)
			_play_samples = []
			_wait = 0.1
		22:
			var photo := _photo()
			var slider: HSlider = photo.get("_rewind_slider")
			var ball_at = _game.ball.get_meta("photo_origin") if _game.ball.has_meta("photo_origin") else null
			_play_samples.append([float(slider.value), ball_at])
			if _play_samples.size() == 3: _clean_check("replay playing, HIDE, LOGO on", true)
			if _play_samples.size() < 12: _wait = 0.1; return
			var first: Array = _play_samples[0]
			var last: Array = _play_samples[_play_samples.size() - 1]
			_check(float(last[0]) < float(first[0]) - 10.0, "rally advances with the panel hidden (scrub %.0f -> %.0f of %.0f ticks)" % [first[0], last[0], slider.max_value])
			var moved: bool = first[1] is Vector3 and last[1] is Vector3 and (first[1] as Vector3).distance_to(last[1]) > 0.05
			_check(moved, "the drawn ball moves during playback (%s -> %s)" % [first[1], last[1]])
			_check(bool(photo.get("_playing")) or float(slider.value) <= 0.0, "playback still on (or reached the end)")
			_check(not (photo.get("_panel") as Control).visible, "panel stays hidden during playback")
			_press_hidden_logo_off()
			_wait = 0.2
		23:
			_clean_check("replay playing, HIDE, LOGO off", false)
			_photo()._toggle_logo()
			_tap_center(); _wait = 0.2
		24:
			_check((_photo().get("_panel") as Control).visible, "tap during playback brings the panel back")
			_photo()._pick_rally(""); _wait = 0.2
			_step = 30; return
		# ---- DONE ----
		30:
			_press("DONE"); _wait = 0.3
		31:
			_check(_photo() == null, "DONE closes photo mode")
			_check(_menu() != null and _menu().visible, "DONE returns to the pause menu")
			_menu()._resume_button.pressed.emit(); _wait = 0.3
		32:
			_check(not paused, "resume unpauses")
			var hud = _game.get("hud")
			_check(hud != null and hud.visible, "HUD layer visible again after DONE + resume")
			var shown := 0
			for entry in _visible_items():
				if entry.layer == (hud.name if hud != null else ""): shown += 1
			_check(shown > 0, "HUD draws again (%d items)" % shown)
			_finish(); return
	_step += 1

## LOGO off while hidden, as a person would (show, LOGO, HIDE) but without a tap pause.
func _press_hidden_logo_off() -> void:
	_photo()._toggle_logo()
