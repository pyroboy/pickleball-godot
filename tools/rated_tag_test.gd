extends SceneTree
## Stage 3: the RATED tag in the match HUD (hud.set_rated_tag, game.rated_match). Hidden in a
## match without a lineup; shown for a rated open play lineup, its word from hud's GUIDE block,
## inside the viewport and the safe area, clear of the score board, the toolbar, the serve
## line and the touch controls, text >= 14 pt, at 720x1280 and on a 375x667 pt phone. Leaving
## the match clears the Rated court's overrides. Writes nothing to user:// (play log under a
## test root, removed).
## Run: godot --headless --path . --fixed-fps 60 -s tools/rated_tag_test.gd -- --mobile-runtime

const CourtMode = preload("res://scripts/open_play/court_mode.gd")
const MobileLayout = preload("res://scripts/ui/mobile_layout.gd")
const TEST_ROOT := "user://swarm_test/s3-match-core-tag/"
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667)]
const RATED := {"format": 1, "rated": true, "actors": {
	1: {"id": "dex", "name": "Dex", "look": "bruiser", "style": 1, "level": 1},
	2: {"id": "mila", "name": "Mila", "look": "ace", "style": 2, "level": 1},
	3: {"id": "rio", "name": "Rio", "look": "speedster", "style": 3, "level": 1}}}

var _fails := 0
var _checks := 0
var _game: Node

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	var profile = load("res://scripts/player_profile.gd")
	if profile != null and "root" in profile: profile.root = TEST_ROOT
	process_frame.connect(_run, CONNECT_ONE_SHOT)

func _wait(n: int) -> void:
	for i in n: await process_frame

func _load(lineup: Variant) -> void:
	set_meta("local_doubles", true)
	if lineup != null: set_meta("open_play_lineup", (lineup as Dictionary).duplicate(true))
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child(_game)
	current_scene = _game
	await _wait(20)

func _free() -> void:
	root.remove_child(_game)
	_game.free()
	_game = null
	for m in ["local_doubles", "open_play_lineup"]:
		if has_meta(m): remove_meta(m)
	await _wait(2)

func _run() -> void:
	root.size = SIZES[0]
	await _load(null)
	var hud = _game.hud
	_check(hud.has_method("set_rated_tag"), "hud.set_rated_tag exists")
	_check(not _game.rated_match and not hud._rated_tag.visible, "no lineup: tag hidden by default")
	await _free()
	await _load(RATED)
	hud = _game.hud
	_check(_game.rated_match and CourtMode.rated_active(), "rated lineup: rated_match on, court pins in effect")
	for size in SIZES:
		root.size = size
		await _wait(6)
		_layout_check(hud, "%dx%d" % [size.x, size.y])
	hud.set_rated_tag(false)
	_check(not hud._rated_tag.visible, "set_rated_tag(false) hides it")
	hud.set_rated_tag(true)
	hud.set_gameplay_elements_visible(false)
	_check(not hud._rated_tag.visible, "hidden with the rest of the HUD (photo mode, tools)")
	hud.set_gameplay_elements_visible(true)
	_check(hud._rated_tag.visible, "back with the HUD")
	await _free()
	_check(not CourtMode.rated_active(), "leaving the match clears the Rated court")
	var dir := ProjectSettings.globalize_path(TEST_ROOT)
	if DirAccess.dir_exists_absolute(dir): OS.move_to_trash(dir)
	print("RATED TAG  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _layout_check(hud, tag: String) -> void:
	var t: Label = hud._rated_tag
	var view: Rect2 = t.get_viewport().get_visible_rect()
	var safe: Rect2 = MobileLayout.safe_rect(t.get_viewport())
	var r: Rect2 = t.get_global_rect()
	var ratio: float = float(root.size.x) / view.size.x   # canvas units -> points (window sized in points)
	_check(t.visible and t.is_visible_in_tree(), "%s tag shown" % tag)
	_check(t.text == hud.GUIDE.rated_tag and t.text == "RATED", "%s word '%s' from hud GUIDE" % [tag, t.text])
	_check(view.encloses(r) and safe.encloses(r), "%s tag inside viewport and safe area %s" % [tag, r])
	var pt: float = t.get_theme_font_size("font_size") * ratio
	_check(pt >= 14.0 - 0.01, "%s text %.1f pt" % [tag, pt])
	_check(r.size.y * ratio >= 14.0, "%s tag %.0f pt tall" % [tag, r.size.y * ratio])
	var clear := true
	var others: Array = [["serve", hud._serve_label], ["board", hud._board], ["shot", hud.shot_type], ["speed", hud.speed], ["toolbar", hud._toolbar]]
	for pair in others:
		var c: Control = pair[1]
		if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().intersects(r):
			clear = false; print("    overlaps ", pair[0], " ", c.get_global_rect())
	var mc = _game.mobile_controls
	if mc != null:
		for key in ["stick_zone", "hit_zone"]:
			var z: Rect2 = mc.get(key)
			if z.size != Vector2.ZERO and z.intersects(r): clear = false; print("    overlaps ", key, " ", z)
	_check(clear, "%s tag clear of the board, serve line, shot / speed pills, toolbar and touch controls" % tag)
	print("  %s ratio %.3f tag %s view %s" % [tag, ratio, r, view.size])
