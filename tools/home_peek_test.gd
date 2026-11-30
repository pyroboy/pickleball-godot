extends SceneTree
## Peek on the V2 Home: real taps through the viewport's input, counted from the node states.
var _n := 0
var _fail := 0
var _step := 0
func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok: _fail += 1
	print(("PASS  " if ok else "FAIL  ") + what)
func _tap(at: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		root.push_input(e, true)
func _initialize() -> void:
	root.get_node("Settings").set_session_override("interface.v2_home", true)
	root.add_child.call_deferred(load("res://scenes/title.tscn").instantiate())
func _visible_controls(home: Node) -> int:
	var n := 0
	for c in home.get_children():
		if c is CanvasItem and c.visible and str(c.name) != "HomeCourtScene" and str(c.name) != "PeekCatcher": n += 1
	return n
func _process(_d: float) -> bool:
	_step += 1
	var home: Node = root.find_child("HeroHome", true, false)
	if _step < 60 or home == null: return _step > 600
	var size: Vector2 = root.get_visible_rect().size
	var court_spot := Vector2(size.x * 0.25, size.y * 0.45)      # on the court, off every button
	match _step:
		60:
			_check(not home.is_peeking() and _visible_controls(home) > 5, "controls showing at the start (%d)" % _visible_controls(home))
			_tap(court_spot)
		64:
			_check(home.is_peeking() and _visible_controls(home) == 0, "a tap on the court hides every control (%d left)" % _visible_controls(home))
			_check(home.court.visible and home.court.is_live(), "the court and the hero stay on")
			_tap(home.play_button().get_global_rect().get_center())
		68:
			_check(not home.is_peeking() and _visible_controls(home) > 5, "the next tap, even where PLAY is, only brings them back (%d)" % _visible_controls(home))
			_check(root.find_child("HeroHome", true, false) == home and home.is_visible_in_tree(), "that tap did not start a match")
			_tap(court_spot)
		72:
			_check(home.is_peeking(), "peek again")
			_check(home.handle_back() and not home.is_peeking(), "Back ends the peek")
			home._open_practice()
			_tap(court_spot)
		76:
			_check(not home.is_peeking(), "no peek while the Practice sheet is open")
			print("%d/%d checks passed" % [_n - _fail, _n])
			return true
	return false
