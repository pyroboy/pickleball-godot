extends SceneTree
## Headless in-game guide check (hud.gd _toggle_guide): the guide describes the live tap / hold
## controls (no Topspin / Slice / Drop buttons while human_shot_choice ENABLED), the doubles
## guide keeps its scoring section plus the same controls, and on a portrait phone
## (720x1280 and 375x667) the panel sits inside the viewport and safe area, Back is a
## >= 44 pt touch target and the text is >= 14 pt. Landscape shows the desktop guide.
## Run: godot --headless --path . --fixed-fps 60 -s tools/hud_guide_test.gd [-- --mobile-runtime]

const HumanShotChoice = preload("res://scripts/human_shot_choice.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const PHONE_PT_WIDTH := 375.0   # a portrait phone is 375 pt wide (brief: 720 canvas units)

var _game: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _fails := 0
var _checks := 0
var _phone_controls := ""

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

func _hud() -> Node: return _game.hud

func _text() -> String: return _hud()._guide_instructions.text

func _controls(text: String) -> String:
	var i := text.find("\n\n")
	return text.substr(i) if i >= 0 else ""

func _open() -> void:
	if _hud()._guide.visible: _hud()._toggle_guide()
	_hud()._toggle_guide()

func _content_check(tag: String, phone: bool) -> void:
	var text := _text()
	_check(_hud()._guide.visible, tag + " guide opens")
	if HumanShotChoice.ENABLED:
		var key := "HIT" if phone else "Space"
		_check(text.contains("Tap " + key) and text.contains("Hold " + key), "%s has TAP and HOLD wording" % tag)
		for stale in ["Topspin", "Slice", "Drop outside", "SPIN & DROP", "DROP SHOTS", "Cycle spin"]:
			_check(not text.contains(stale), "%s has no '%s'" % [tag, stale])
		if phone:
			for word in ["left stick", "Drag while you hold HIT", "Swipe", "TAP DINK", "HOLD DRIVE", "wheel", "CANCEL", "RELEASE"]:
				_check(text.contains(word), "%s mentions '%s'" % [tag, word])
	_check(text.begins_with("SINGLES SCORING") or text.begins_with("DOUBLES SCORING"), tag + " starts with the scoring section")

func _layout_check(tag: String) -> void:
	var hud = _hud()
	var view: Rect2 = hud.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(hud.get_viewport())
	var panel: Rect2 = hud._guide.get_global_rect()
	_check(view.grow(0.5).encloses(panel), "%s panel inside viewport %s (panel %s)" % [tag, view.size, panel])
	_check(safe.grow(0.5).encloses(panel), "%s panel inside safe area %s" % [tag, safe])
	var pt: float = PHONE_PT_WIDTH / view.size.x
	var content: VBoxContainer = hud._guide_scroll.get_child(0)
	var back: Button = content.get_child(content.get_child_count() - 1)
	_check(back.text == hud.GUIDE.back, "%s last child is the Back button" % tag)
	_check(back.size.y * pt >= 44.0, "%s Back touch target %.1f pt (%.0f units)" % [tag, back.size.y * pt, back.size.y])
	var font_size: int = hud._guide_instructions.get_theme_font_size("font_size")
	_check(font_size * pt >= 14.0, "%s instruction font %.1f pt (%d units)" % [tag, font_size * pt, font_size])
	var needs_scroll: bool = content.get_combined_minimum_size().y > hud._guide_scroll.size.y + 0.5
	_check(needs_scroll, "%s long guide scrolls (content %.0f, view %.0f)" % [tag, content.get_combined_minimum_size().y, hud._guide_scroll.size.y])
	hud._guide_scroll.scroll_vertical = 100000
	print("  %s scroll max reached %d" % [tag, hud._guide_scroll.scroll_vertical])

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and is_instance_valid(_game) and _game.is_inside_tree(): current_scene = _game
	if _wait > 0: _wait -= delta; return
	match _step:
		0:
			if _t < 1.5: return
			root.size = Vector2i(720, 1280); _wait = 0.3
		1:
			_open(); _wait = 0.3
		2:
			_content_check("portrait 720x1280", true)
			_phone_controls = _controls(_text())
			_check(_text().begins_with("SINGLES SCORING"), "singles guide starts with singles scoring")
			_layout_check("portrait 720x1280")
			_hud()._toggle_guide(); _wait = 0.1
		3:
			_check(not _hud()._guide.visible, "toggling again hides the guide")
			root.size = Vector2i(375, 667); _wait = 0.3
		4:
			_open(); _wait = 0.3
		5:
			_content_check("portrait 375x667", true)
			_layout_check("portrait 375x667")
			var content: VBoxContainer = _hud()._guide_scroll.get_child(0)
			var back: Button = content.get_child(content.get_child_count() - 1)
			back.pressed.emit(); _wait = 0.1
		6:
			_check(not _hud()._guide.visible, "Back closes the guide")
			# Doubles text, read in the same frame: a singles match flipped to doubles for
			# longer has no doubles_state for the rest of the HUD.
			_game.doubles_mode = true
			_open()
			_game.doubles_mode = false
			_check(_text().begins_with("DOUBLES SCORING"), "doubles guide starts with doubles scoring")
			_check(not _text().contains("SINGLES SCORING"), "doubles guide drops singles scoring")
			_check(_controls(_text()) == _phone_controls, "doubles guide keeps the same controls text")
			_content_check("doubles portrait", true)
			_hud()._toggle_guide()
			root.size = Vector2i(1280, 720); _wait = 0.3
		7:
			_open(); _wait = 0.3
		8:
			_content_check("landscape desktop", false)
			_check(_text().contains("WASD"), "landscape shows the desktop (keyboard) guide")
			var view: Rect2 = _hud().get_viewport().get_visible_rect()
			_check(view.grow(0.5).encloses(_hud()._guide.get_global_rect()), "landscape panel inside viewport")
			_hud()._toggle_guide()
			_check(not _hud()._guide.visible, "landscape guide closes")
			print("HUD GUIDE  %d checks, %d failed" % [_checks, _fails])
			quit(1 if _fails > 0 else 0)
			return
	_step += 1
