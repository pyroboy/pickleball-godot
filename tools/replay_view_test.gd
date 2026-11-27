extends SceneTree
## Stage 5 replay view (docs/GAME_INTERFACE_UPDATE.md, Screens row 6; package s5-replay-view).
## Loads a match and records two real rallies into a test folder (photo_history.gd rally_dir and
## best_dir point under user://swarm_test/replay_view_test/, never user://rallies):
## - the best file is the longer rally; save_last_rally still keeps the rally whose block went to
##   the best file; save_best_rally adds one saved rally; a new match clears the best;
## - pause > Photo mode: CLEAN PLAY on the best rally: the first frame already has only PixelPost
##   and the logo drawn, playback advances, it ends on the last tick still hidden, a tap brings
##   the panel back; the new controls are >= 44 pt and inside the viewport;
## - 9:16: the picture is 9:16, centred in the safe area, black bars cover the rest (720x1280,
##   375x667, 390x844 and a notched-phone safe area through frame_rect); the bars go on DONE;
## - SHARE hidden with the none backend, shown with ShareSheet.use_standin and handed the
##   globalized path;
## - open play's WATCH (open_play_match.gd watch_rally): photo mode over the paused match in a
##   clean take, the result layer hidden; DONE unpauses and shows the result again;
## - nothing written to user://rallies or user://rallies_best.
## Run: godot --headless --path . --fixed-fps 60 -s tools/replay_view_test.gd -- --mobile-runtime
## The script recorder (photo_history.gd without the C++ PickleReplay): add --script-recorder
## after --mobile-runtime (PerfToggles.native_math off for this run).

# Loaded at run time, not preloaded: these scripts name autoloads (Settings, PerfMonitor) that
# a -s script cannot see when it compiles.
var PhotoHistory: GDScript
var PhotoMode: GDScript
var ShareSheet: GDScript
var ResultScreen: GDScript
var OpenPlayMatch: GDScript
var Layout: GDScript
const TEST_PARENT := "user://swarm_test/"
const TEST_ROOT := "user://swarm_test/replay_view_test/"
const RALLY_WAIT_SECONDS := 150.0
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667), Vector2i(390, 844)]

var _game: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _fails := 0
var _checks := 0
var _rallies: Array = []          # ticks of each rally that ended
var _best_after: Array = []       # best file's ticks after each rally
var _rally_wait_from := 0.0
var _last_serve_at := -10.0
var _prompt_restore = null
var _real_before: Array = []
var _best_path := ""
var _samples: Array = []
var _size_index := 0
var _op: Node
var _saved_after_first := -1

class Driver extends Node:
	var bench
	func _process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	PhotoHistory = load("res://scripts/fx/photo_history.gd")
	PhotoMode = load("res://scripts/ui/photo_mode.gd")
	ShareSheet = load("res://scripts/platform/share_sheet.gd")
	ResultScreen = load("res://scripts/ui/result_screen.gd")
	OpenPlayMatch = load("res://scripts/open_play/open_play_match.gd")
	Layout = load("res://scripts/ui/mobile_layout.gd")
	if "--script-recorder" in OS.get_cmdline_user_args():
		var toggles: GDScript = load("res://scripts/debug/perf_toggles.gd")
		toggles.set("native_math", false)
		print("  script recorder: PerfToggles.native_math off")
	_remove_tree(TEST_ROOT.trim_suffix("/"))
	PhotoHistory.rally_dir = TEST_ROOT + "rallies"
	PhotoHistory.best_dir = TEST_ROOT + "best/"
	ShareSheet.clear_standin()
	_real_before = _listing()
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

func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path): return
	for d in DirAccess.get_directories_at(path): _remove_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)

## The real folders' files with their modified times (must not change).
func _listing() -> Array:
	var out: Array = []
	for dir in [PhotoHistory.RALLY_DIR, PhotoHistory.BEST_DIR.trim_suffix("/")]:
		if not DirAccess.dir_exists_absolute(dir):
			out.append("%s: none" % dir)
			continue
		for f in DirAccess.get_files_at(dir): out.append("%s/%s %d" % [dir, f, FileAccess.get_modified_time(dir.path_join(f))])
	return out

func _files(dir: String) -> Array:
	return Array(DirAccess.get_files_at(dir)) if DirAccess.dir_exists_absolute(dir) else []

## Ticks in a rally file's header (-1 = no file).
func _file_ticks(path: String) -> int:
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null: return -1
	f.get_32(); f.get_32()
	var ticks := int(f.get_32())
	f.close()
	return ticks

func _pc() -> Node: return root.get_node("PauseController")

func _menu() -> Node:
	var m = _pc()._menu
	return m if is_instance_valid(m) else null

func _photo() -> Node:
	if _op != null and is_instance_valid(_op) and is_instance_valid(_op.get("_photo")): return _op.get("_photo")
	var m = _menu()
	if m == null: return null
	var p = m.get("_photo_mode")
	return p if is_instance_valid(p) else null

func _history() -> Node: return _game.get("photo_history")

# ---- what is on screen (same walk as tools/photo_clean_view_test.gd) ----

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

## Allowed in a clean take: the pixel post effect, photo mode's focus blur, the logo and (9:16
## on) photo mode's black bars.
func _clean_check(tag: String) -> void:
	var photo := _photo()
	var bars: Array = photo.get("_bars") if photo != null else []
	var extra: Array = []
	var logo_shown := false
	for entry in _visible_items():
		if entry.layer in ["PixelPost", "PhotoFocusBlur"]: continue
		if photo != null and entry.node == photo.get("_logo"):
			logo_shown = true
			continue
		if bars.has(entry.node): continue
		extra.append("%s (%s, layer %s, rect %s)" % [entry.path, entry.kind, entry.layer, entry.rect])
	for line in extra: print("    still shown: ", line)
	_check(extra.is_empty(), "%s: only PixelPost and the logo drawn (%d extra)" % [tag, extra.size()])
	_check(logo_shown, "%s: logo watermark shown" % tag)

func _tap_center() -> void:
	var at: Vector2 = root.get_visible_rect().size * 0.5
	for pressed in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = at
		e.pressed = pressed
		_photo()._input(e)

# ---- the recorded rallies ----

func _on_rally_ready(_seconds: float) -> void:
	var history := _history()
	var native = history.get("_native")
	var ticks: int = int(native.finished_ticks()) if native != null and int(native.finished_ticks()) > 0 else int(roundf(_seconds * Engine.physics_ticks_per_second))
	_rallies.append(ticks)
	var best: String = history.best_rally_path()
	_best_after.append(_file_ticks(best) if best != "" else -1)
	print("  rally %d: %d ticks (native=%s), best file %d ticks" % [_rallies.size(), ticks, native != null, _best_after.back()])
	if _rallies.size() == 1:
		# The rally that just went to the best file can still be saved as the last rally.
		_check(history.has_unsaved_rally(), "the rally that became the best is still unsaved")
		_check(history.save_last_rally(), "save_last_rally keeps it")
		_saved_after_first = 0

func _force_prompt() -> void:
	var settings: Node = root.get_node_or_null("Settings")
	if settings == null: return
	var config: ConfigFile = settings.get("_config")
	if config == null: return
	if bool(settings.call("get_value", "video.rally_record", false)) or bool(settings.call("get_value", "video.rally_prompt", true)): return
	_prompt_restore = [config.has_section_key("video", "rally_prompt"), config.get_value("video", "rally_prompt", true)]
	config.set_value("video", "rally_prompt", true)

func _restore_prompt() -> void:
	if _prompt_restore == null: return
	var config: ConfigFile = root.get_node("Settings").get("_config")
	if _prompt_restore[0]: config.set_value("video", "rally_prompt", _prompt_restore[1])
	elif config.has_section_key("video", "rally_prompt"): config.erase_section_key("video", "rally_prompt")
	_prompt_restore = null

func _finish() -> void:
	_restore_prompt()
	ShareSheet.clear_standin()
	if is_instance_valid(_history()): _history()._settle_best_task()
	_check(_listing() == _real_before, "nothing written to user://rallies or user://rallies_best")
	_remove_tree(TEST_ROOT.trim_suffix("/"))
	DirAccess.remove_absolute(TEST_PARENT.trim_suffix("/"))   # only if empty
	PhotoHistory.rally_dir = PhotoHistory.RALLY_DIR
	PhotoHistory.best_dir = PhotoHistory.BEST_DIR
	print("REPLAY VIEW  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

# ---- layout ----

func _take_layout(tag: String) -> void:
	var photo := _photo()
	var view: Rect2 = root.get_visible_rect()
	var pt: float = float(root.size.x) / view.size.x
	for name in ["_clean_button", "_frame_button", "_share_button"]:
		var b: Button = photo.get(name)
		if not b.is_visible_in_tree(): continue
		var r: Rect2 = b.get_global_rect()
		_check(view.grow(1).encloses(r) and Layout.safe_rect(root).grow(1).encloses(r), "%s %s inside the viewport and safe area" % [tag, b.text])
		_check(b.size.y * pt >= 44.0, "%s %s touch target %.1f pt" % [tag, b.text, b.size.y * pt])
		var font: Font = b.get_theme_font("font")
		var w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		_check(w <= b.size.x + 0.5, "%s %s caption fits (%.0f in %.0f)" % [tag, b.text, w, b.size.x])
	var small: Array = []
	for b in (photo.get("_panel") as Node).find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).size.y * pt < 44.0: small.append((b as Button).text)
	print("  NOTE %s older panel buttons under 44 pt (unchanged): %s" % [tag, small])

func _frame_checks(tag: String) -> void:
	var photo := _photo()
	var view: Rect2 = root.get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(root)
	var pic: Rect2 = photo.picture_rect()
	_check(absf(pic.size.x / pic.size.y - 9.0 / 16.0) < 0.003, "%s picture is 9:16 (%s, %.4f)" % [tag, pic.size, pic.size.x / pic.size.y])
	_check(safe.grow(0.5).encloses(pic), "%s picture inside the safe area" % tag)
	_check(absf(pic.get_center().x - safe.get_center().x) <= 1.0 and absf(pic.get_center().y - safe.get_center().y) <= 1.0, "%s picture centred in the safe area" % tag)
	_check(pic.size.x >= safe.size.x - 1.5 or pic.size.y >= safe.size.y - 1.5, "%s picture as large as fits" % tag)
	var covered := 0.0
	var all_inside := true
	for bar: ColorRect in photo.get("_bars"):
		if not bar.visible: continue
		var r := bar.get_global_rect()
		covered += r.get_area()
		if r.intersects(pic.grow(-0.5)): all_inside = false
		if bar.color != Color.BLACK: all_inside = false
	_check(absf(covered - (view.get_area() - pic.get_area())) < 2.0 and all_inside, "%s black bars cover exactly the rest (%.0f of %.0f)" % [tag, covered, view.get_area() - pic.get_area()])
	var logo: Control = photo.get("_logo")
	_check(pic.grow(1).encloses(logo.get_global_rect()), "%s logo inside the 9:16 picture" % tag)
	print("  %s view %s picture %s" % [tag, view.size, pic])

func _frame_rect_math() -> void:
	# A 393 x 852 pt notched phone: 720 units wide = 1.832 units per pt; status bar 59 pt, home indicator 34 pt.
	var u := 720.0 / 393.0
	var safe := Rect2(0, 59.0 * u, 720.0, (852.0 - 59.0 - 34.0) * u)
	var pic: Rect2 = PhotoMode.frame_rect(safe)
	_check(absf(pic.size.x / pic.size.y - 9.0 / 16.0) < 0.003 and safe.encloses(pic) and absf(pic.get_center().y - safe.get_center().y) <= 1.0, "notched phone: 9:16 picture %s centred in the safe area %s" % [pic, safe])
	# Its recording (1179 x 2556 px) cropped to the picture scales to 1080 x 1920.
	var px := 1179.0 / 720.0
	_check(absf(pic.size.x * px / (pic.size.y * px) - 1080.0 / 1920.0) < 0.003, "notched phone: the recording crops to 1080x1920 (%.0f x %.0f px)" % [pic.size.x * px, pic.size.y * px])

# ---- the run ----

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and is_instance_valid(_game) and _game.is_inside_tree(): current_scene = _game
	if _wait > 0: _wait -= delta; return
	match _step:
		0:
			if _t < 1.5: return
			root.size = SIZES[0]
			var history := _history()
			_check(history != null and history.has_method("best_rally_path"), "match has a photo_history with the best rally")
			_check(_game.match_reset.is_connected(history._on_match_reset), "a new match clears the best (match_reset connected)")
			_check(history.best_rally_path() == "" and history.best_rally_seconds() == 0.0, "no best rally before any rally")
			var hud = _game.get("hud")
			if hud != null and history.rally_ready.is_connected(hud.on_rally_ready): history.rally_ready.disconnect(hud.on_rally_ready)
			history.rally_ready.connect(_on_rally_ready)
			_force_prompt()
			_rally_wait_from = _t
		1:
			if _rallies.size() < 2 and _t - _rally_wait_from < RALLY_WAIT_SECONDS:
				if int(_game.game_state) == 0 and _game.human_may_serve() and _t - _last_serve_at > 2.0:
					_last_serve_at = _t
					_game._perform_serve(0.6)
				return
			_restore_prompt()
			_check(_rallies.size() >= 2, "two rallies recorded within %.0f s (%s ticks)" % [RALLY_WAIT_SECONDS, _rallies])
			if _rallies.size() < 2: _finish(); return
			var history := _history()
			history._settle_best_task()
			_check(_best_after[0] == _rallies[0], "after rally 1 the best file is rally 1 (%d ticks)" % _best_after[0])
			_check(_best_after[1] == maxi(_rallies[0], _rallies[1]), "after rally 2 the best file is the longer (%d of %s)" % [_best_after[1], _rallies])
			_best_path = history.best_rally_path()
			_check(_best_path == PhotoHistory.best_dir.path_join(PhotoHistory.BEST_NAME), "best file in best_dir (%s)" % _best_path)
			_check(absf(history.best_rally_seconds() - float(maxi(_rallies[0], _rallies[1])) / Engine.physics_ticks_per_second) < 0.01, "best_rally_seconds %.2f" % history.best_rally_seconds())
			var saved: Array = _files(PhotoHistory.rally_dir)
			_check(saved.size() == 1 and _file_ticks(PhotoHistory.rally_dir.path_join(saved[0])) == _rallies[0], "the first rally was saved from the best file (%s)" % [saved])
			_check(history.save_best_rally(), "save_best_rally")
			var after: Array = _files(PhotoHistory.rally_dir)
			_check(after.size() == saved.size() + 1, "save_best_rally adds one file to rally_dir (%d -> %d)" % [saved.size(), after.size()])
			_check(history.saved_rallies().size() == after.size(), "the saved list shows it")
			_pc().open(); _wait = 0.3
		2:
			_check(paused and _menu() != null, "pause opens")
			_menu()._on_photo_mode(); _wait = 0.4
		3:
			var photo := _photo()
			_check(photo != null, "photo mode opens from the pause menu")
			if photo == null: _finish(); return
			_check(not (photo.get("_clean_button") as Control).visible and not (photo.get("_share_button") as Control).visible, "CLEAN PLAY and SHARE hidden with no rally loaded")
			_check((photo.get("_frame_button") as Control).visible, "9:16 switch shown")
			# SHARE: none backend (headless) -> hidden.
			photo._pick_rally(_best_path); _wait = 0.2
		4:
			var photo := _photo()
			_check(bool(_history().viewing_saved), "best rally loads in photo mode")
			_check((photo.get("_clean_button") as Control).visible, "CLEAN PLAY shown with a rally loaded")
			_check(ShareSheet.backend().kind() == "none" and not (photo.get("_share_button") as Control).visible, "SHARE hidden with the none backend")
			ShareSheet.use_standin(TEST_ROOT + "shared/")
			photo._pick_rally(_best_path); _wait = 0.2
		5:
			var photo := _photo()
			var share: Button = photo.get("_share_button")
			_check(share.is_visible_in_tree(), "SHARE shown with the stand-in")
			share.pressed.emit()
			var req: Dictionary = ShareSheet.last_request()
			_check(bool(req.get("ok", false)) and str(req.get("path", "")) == ProjectSettings.globalize_path(_best_path) and str(req.get("mime", "")) == "application/octet-stream" and str(req.get("text", "")) == PhotoMode.WORDS.share_rally, "SHARE hands the globalized path to the share sheet (%s)" % req)
			_check(FileAccess.file_exists(TEST_ROOT + "shared/" + _best_path.get_file()), "the stand-in got the file")
			_check(share.text == PhotoMode.WORDS.shared, "SHARE says SHARED")
			_size_index = 0
			_step = 10; return
		# ---- layout per size ----
		10:
			root.size = SIZES[_size_index]; _wait = 0.3
		11:
			var tag := "%dx%d" % [SIZES[_size_index].x, SIZES[_size_index].y]
			_take_layout(tag)
			_photo().get("_frame_button").pressed.emit(); _wait = 0.2
		12:
			var tag := "%dx%d 9:16" % [SIZES[_size_index].x, SIZES[_size_index].y]
			_check(_photo().get("_frame_button").text == PhotoMode.WORDS.frame_on, tag + " switch reads ON")
			_take_layout(tag)
			_photo()._hide_panel(); _wait = 0.2
		13:
			var tag := "%dx%d 9:16 hidden" % [SIZES[_size_index].x, SIZES[_size_index].y]
			_frame_checks(tag)
			_clean_check(tag)
			_tap_center(); _wait = 0.2
		14:
			_photo().get("_frame_button").pressed.emit(); _wait = 0.1
		15:
			var any := false
			for bar: ColorRect in _photo().get("_bars"): any = any or bar.visible
			_check(not any and _photo().picture_rect() == root.get_visible_rect(), "%dx%d 9:16 off: no bars" % [SIZES[_size_index].x, SIZES[_size_index].y])
			_size_index += 1
			if _size_index < SIZES.size(): _step = 10; return
			root.size = SIZES[0]
			_frame_rect_math()
			_wait = 0.3
			_step = 20; return
		# ---- CLEAN PLAY ----
		20:
			var photo := _photo()
			(photo.get("_panel") as Control).visible = true
			photo._show_panel()
			photo.get("_clean_button").pressed.emit()
			# Same tick, before any frame: the panel is already gone and playback starts at tick 1.
			var slider: HSlider = photo.get("_rewind_slider")
			_check(not (photo.get("_panel") as Control).visible and not (photo.get("_hint") as Control).visible, "CLEAN PLAY hides the panel at once")
			_check(bool(photo.get("_playing")) and is_equal_approx(slider.value, slider.max_value), "CLEAN PLAY starts from the first tick (%.0f of %.0f)" % [slider.value, slider.max_value])
			_samples = []
			_step = 21; return
		21:
			var photo := _photo()
			var slider: HSlider = photo.get("_rewind_slider")
			_samples.append(float(slider.value))
			if _samples.size() == 1: _clean_check("CLEAN PLAY first frame")
			if bool(photo.get("_playing")) and _samples.size() < 60 * 70: return
			_check(_samples.size() > 30 and _samples[0] - _samples[30] > 10.0, "playback advances (%.0f -> %.0f in 0.5 s)" % [_samples[0], _samples[mini(30, _samples.size() - 1)]])
			_check(not bool(photo.get("_playing")) and slider.value <= 0.0, "playback ends on the last tick (%.0f)" % slider.value)
			_check(not (photo.get("_panel") as Control).visible, "panel still hidden at the end")
			_wait = 0.5
		22:
			_check(not (_photo().get("_panel") as Control).visible and float((_photo().get("_rewind_slider") as HSlider).value) <= 0.0, "holds on the last tick, hidden, 0.5 s later")
			_clean_check("CLEAN PLAY last tick")
			_tap_center(); _wait = 0.2
		23:
			_check((_photo().get("_panel") as Control).visible, "a tap brings the panel back")
			# open_rally (the result's WATCH) does the same from a path.
			_check(_photo().open_rally(_best_path, true) and not (_photo().get("_panel") as Control).visible and bool(_photo().get("_playing")), "open_rally(path) starts a clean take")
			_check(not _photo().open_rally(TEST_ROOT + "missing.rally", true), "open_rally refuses a missing file")
			_photo().get("_frame_button").pressed.emit()
			var photo := _photo()
			var bars: Array = photo.get("_bars")
			photo.finish(); _wait = 0.3
			_samples = bars
		24:
			_check(_photo() == null and _samples.all(func(b): return not is_instance_valid(b) or not (b as Node).is_inside_tree()), "DONE closes photo mode and takes the bars with it")
			_check(_menu() != null and _menu().visible, "DONE returns to the pause menu")
			_menu()._resume_button.pressed.emit(); _wait = 0.3
		25:
			_check(not paused, "resume unpauses")
			_open_play_watch(); _wait = 0.3
		26:
			var photo := _photo()
			_check(photo != null and paused, "WATCH: photo mode over the paused match")
			_check(photo != null and not (photo.get("_panel") as Control).visible and bool(photo.get("_playing")), "WATCH: the best rally in a clean take")
			var layer: CanvasLayer = _op.get("_layer")
			_check(layer != null and not layer.visible, "WATCH: the result layer is hidden")
			_check(_op.handle_back() and _photo() == null, "Back closes photo mode first"); _wait = 0.3
		27:
			var layer: CanvasLayer = _op.get("_layer")
			_check(not paused, "DONE: the match is unpaused again")
			_check(layer != null and layer.visible and is_instance_valid(_op.get("_result")), "DONE: the result shows again")
			_check(_op.watch_rally(_best_path) and _photo() != null, "WATCH again"); _wait = 0.2
		28:
			_photo().finish(); _wait = 0.2
		29:
			_check(not paused and _photo() == null, "DONE again: unpaused")
			# A new match: the best is cleared.
			_history()._on_match_reset([0, 0])
			_check(_history().best_rally_path() == "" and not FileAccess.file_exists(_best_path), "a new match clears the best rally")
			_finish(); return
	_step += 1

## open_play_match.gd's WATCH on a result screen, in this match (no open play court needed).
func _open_play_watch() -> void:
	_op = OpenPlayMatch.new()
	_op.name = "OpenPlayTest"
	_op.game = _game
	_game.add_child(_op)
	_op._ensure_layer()
	var screen: Control = ResultScreen.new()
	screen.setup({"won": true, "score": [7, 3], "partner": "", "opponents": [], "longest_rally": 5, "best_rally_path": _best_path, "best_rally_seconds": 3.0, "mode": "open_play"})
	screen.watch_rally.connect(_op.watch_rally)
	_op.set("_result", screen)
	(_op.get("_layer") as CanvasLayer).add_child(screen)
	screen.reveal_all()
	(screen.get("_watch") as Button).pressed.emit()
