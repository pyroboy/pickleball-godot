extends SceneTree
## Headless controls-lesson check. Loads the match with the tree meta "controls_lesson":
## the ControlsLesson node exists and shows its first prompt; pausing stops its _process;
## at 720x1280 and 375x667 the coach and Skip sit inside the viewport and safe area, clear
## of the stick and HIT pad, Skip >= 44 pt and text >= 14 pt; each of the five steps is
## driven (MOVE by holding the move input, the rest by emitting the game's own signals with
## test payloads) and completes, the prompt changes, the done card shows (with LEARN THE RULES
## as its lime action above KEEP PLAYING / MAIN MENU; tools/rules_lesson_test.gd presses it) and
## logs one "done" line; a second lesson's Skip logs one "skipped" line; a match without the meta
## has no ControlsLesson. Profile writes go to user://s1_tests/lesson/ (removed after).
## Run: godot --headless --path . --fixed-fps 60 -s tools/controls_lesson_test.gd -- --mobile-runtime

const PlayerProfile = preload("res://scripts/player_profile.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const LessonScript = preload("res://scripts/ui/controls_lesson.gd")
const ActorIdentity = preload("res://scripts/contact_actor_identity.gd")
const TEST_ROOT := "user://s1_tests/lesson/"
const PHONE_PT_WIDTH := 375.0

var _game: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _fails := 0
var _checks := 0
var _mark := 0
var _prompt_before := ""
var _move_t := 0.0
var _lesson2: Node

class Driver extends Node:
	var bench
	func _process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	PlayerProfile.root = TEST_ROOT
	_wipe()
	set_meta("controls_lesson", true)
	_load_game()
	var d := Driver.new()
	d.bench = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _load_game() -> void:
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)

func _wipe() -> void:
	_remove_dir(TEST_ROOT.trim_suffix("/"))
	DirAccess.remove_absolute("user://s1_tests")   # only if empty

func _remove_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	for f in d.get_files(): d.remove(f)
	for sub in d.get_directories(): _remove_dir(path.path_join(sub))
	DirAccess.remove_absolute(path)

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _lesson() -> Node: return _game.get_node_or_null("ControlsLesson") if is_instance_valid(_game) else null

func _lesson_lines() -> Array:
	var out: Array = []
	for e in PlayerProfile.read_play_log():
		if str(e.get("event", "")) == "lesson": out.append(e)
	return out

func _human_id() -> int: return ActorIdentity.actor_id(_game.player_left)

func _shot(touch: bool, flick: Vector2, target_x: float) -> void:
	_game.human_shot_chosen.emit({"touch": touch, "name": "DINK" if touch else "DRIVE", "zone": "", "hold_s": 0.1 if touch else 0.6,
		"flick": flick, "target": Vector3(target_x, 0.0, -4.0)})

func _contact() -> void:
	_game.ball.actor_hit_paddle.emit(_human_id(), 0, 0)

func _layout_check(tag: String, lesson: Node) -> void:
	var view: Rect2 = lesson.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(lesson.get_viewport())
	var pt: float = PHONE_PT_WIDTH / view.size.x
	var coach: Rect2 = lesson.coach_rect()
	_check(view.grow(0.5).encloses(coach), "%s coach inside viewport %s (coach %s)" % [tag, view.size, coach])
	_check(safe.grow(0.5).encloses(coach), "%s coach inside safe area %s" % [tag, safe])
	var buttons: Array = []
	if lesson._skip.is_visible_in_tree(): buttons.append(lesson._skip)
	if lesson._done_box.is_visible_in_tree(): buttons.append_array([lesson._rules_button, lesson._keep_button, lesson._menu_button])
	_check(not buttons.is_empty(), "%s has a visible action" % tag)
	for b in buttons:
		var r: Rect2 = b.get_global_rect()
		_check(safe.grow(0.5).encloses(r), "%s '%s' inside safe area (%s)" % [tag, b.text, r])
		_check(r.size.y * pt >= 44.0, "%s '%s' touch target %.1f pt" % [tag, b.text, r.size.y * pt])
		var font: Font = b.get_theme_font("font")
		var fsize: int = b.get_theme_font_size("font_size")
		var box: StyleBox = b.get_theme_stylebox("normal")
		var room: float = r.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
		_check(font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x <= room + 0.5, "%s '%s' caption fits" % [tag, b.text])
		_check(fsize * pt >= 14.0, "%s '%s' text %.1f pt" % [tag, b.text, fsize * pt])
	for label in [lesson._heading, lesson._prompt, lesson._hint, lesson._done_body]:
		if not label.is_visible_in_tree(): continue
		var fsize: int = label.get_theme_font_size("font_size")
		_check(fsize * pt >= 14.0, "%s %s text %.1f pt" % [tag, label.name, fsize * pt])
		_check(coach.grow(0.5).encloses(label.get_global_rect()), "%s %s inside the coach card" % [tag, label.name])
	var controls = _game.mobile_controls
	_check(controls != null and controls.enabled, "%s mobile controls on" % tag)
	if controls != null:
		for key in ["stick_zone", "hit_zone"]:
			var zone: Rect2 = controls.get(key)
			_check(zone.size.x > 0 and not coach.intersects(zone), "%s coach clear of %s %s" % [tag, key, zone])
	# Clear of the score board (top-left) and the toolbar (top-right).
	var hud = _game.hud
	for pair in [["board", hud.get("_board")], ["toolbar", hud.get("_toolbar")]]:
		var c = pair[1]
		if c is Control and c.is_visible_in_tree():
			_check(not coach.intersects(c.get_global_rect().grow(-0.5)), "%s coach clear of the %s" % [tag, pair[0]])
	# The coach (not the short done card) also keeps clear of the serve pill and the shot / speed pills.
	if not lesson._done_box.visible:
		for pair in [["serve pill", hud.get("_serve_label")], ["shot pill", hud.get("shot_type")], ["speed pill", hud.get("speed")]]:
			var c = pair[1]
			if c is Control:
				var r: Rect2 = c.get_global_rect()
				var region: Rect2 = hud._pill_regions.get(c, r)
				_check(not coach.intersects(region.grow(-0.5)), "%s coach clear of the %s region %s" % [tag, pair[0], region])
	print("  %s coach %s" % [tag, coach])

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and is_instance_valid(_game) and _game.is_inside_tree(): current_scene = _game
	if _wait > 0: _wait -= delta; return
	var lesson = _lesson()
	match _step:
		0:
			if _t < 1.5: return
			root.size = Vector2i(720, 1280); _wait = 0.3; _step = 1
		1:
			_check(lesson != null, "ControlsLesson node exists")
			if lesson == null: _end(); return
			_check(bool(_game.controls_lesson_active), "game.controls_lesson_active is set")
			_check(not has_meta("controls_lesson"), "the meta is consumed")
			_check(lesson.visible and lesson._prompt.text != "", "first prompt shows: '%s'" % lesson._prompt.text)
			var key: String = lesson.current_prompt_key()
			_check(lesson._prompt.text == lesson.WORDS[key], "the prompt is the current step '%s'" % key)
			_check(lesson.layer < 100, "layer %d below the pause menu" % lesson.layer)
			_layout_check("portrait 720x1280", lesson)
			_mark = lesson.process_ticks
			paused = true; _wait = 0.3; _step = 2
		2:
			_check(lesson.process_ticks == _mark, "paused: no _process (%d -> %d)" % [_mark, lesson.process_ticks])
			paused = false; _wait = 0.2; _step = 3
		3:
			_check(lesson.process_ticks > _mark, "unpaused: _process runs again")
			root.size = Vector2i(375, 667); _wait = 0.3; _step = 4
		4:
			_layout_check("portrait 375x667", lesson)
			root.size = Vector2i(720, 1280); _wait = 0.2; _step = 5
		5:
			# MOVE: hold the move input (as the stick does) until the human has walked 1.5 m.
			_prompt_before = lesson._prompt.text
			Input.action_press("move_right" if _game.player_left.global_position.x < 0 else "move_left", 1.0)
			_move_t = 0.0; _step = 6
		6:
			_move_t += delta
			if not lesson.done.move and _move_t < 6.0: return
			Input.action_release("move_right"); Input.action_release("move_left")
			_check(lesson.done.move, "MOVE completes by walking (%.1f m in %.1f s)" % [lesson._move_walked, _move_t])
			_check(lesson._prompt.text == lesson.WORDS.tick_move, "MOVE shows its tick")
			_wait = lesson.TICK_SECONDS + 0.2; _step = 7
		7:
			_check(lesson.current_prompt_key() != "move" and lesson._prompt.text == lesson.WORDS[lesson.current_prompt_key()], "after the tick the prompt is the next undone step '%s' (was '%s')" % [lesson._prompt.text, _prompt_before])
			_prompt_before = lesson._prompt.text
			# A shot that never meets the paddle, and a contact by someone else: neither counts.
			_shot(true, Vector2.ZERO, 0.0)
			_game.ball.actor_hit_paddle.emit(_human_id() + 100, 1, 1)
			_check(not lesson.done.tap, "another actor's contact does not count")
			lesson._pending = {}
			_game.human_shot_chosen.emit({"serve": true, "touch": false, "name": "SERVE", "zone": "", "hold_s": 0.5, "flick": Vector2.ZERO, "target": Vector3.ZERO})
			_check(lesson.done.serve, "SERVE completes on a human serve release")
			_check(not lesson.done.tap and not lesson.done.hold and not lesson.done.aim, "a serve completes nothing else")
			_shot(true, Vector2.ZERO, 0.0); _contact()
			_check(lesson.done.tap and not lesson.done.aim and not lesson.done.hold, "TAP completes on touch shot + contact (no aim)")
			_check(lesson._prompt.text == lesson.WORDS.tick_tap, "TAP shows its tick")
			_shot(false, Vector2.ZERO, 0.2); _wait = 1.8; _step = 8
		8:
			_contact()
			_check(not lesson.done.hold, "a contact 1.8 s after the shot does not count")
			_shot(false, Vector2.ZERO, 0.3); _contact()
			_check(lesson.done.hold and not lesson.done.aim, "HOLD completes on power shot + contact (no aim)")
			_wait = lesson.TICK_SECONDS + 0.2; _step = 9
		9:
			_check(lesson.current_prompt_key() == "aim" and lesson._prompt.text == lesson.WORDS.aim, "the last step left prompts AIM")
			_check(lesson._heading.text == lesson.WORDS.heading % [5, 5], "heading counts 5/5")
			_shot(true, Vector2(0.1, 0.0), 0.4); _contact()
			_check(not lesson.done.aim, "a small flick on a centred target is not aimed")
			_shot(true, Vector2(0.6, -0.2), 0.4); _contact()
			_check(lesson.done.aim, "AIM completes on a flicked shot + contact")
			_check(lesson._done_box.visible and not lesson._skip.visible, "done card shows, Skip hides")
			_check(lesson._heading.text == lesson.WORDS.done_heading, "done heading '%s'" % lesson._heading.text)
			_check(lesson._rules_button.visible and lesson._rules_button.text == lesson.WORDS.learn_rules and lesson._rules_button.get_index() < lesson._keep_button.get_parent().get_index(), "LEARN THE RULES above KEEP PLAYING / MAIN MENU")
			var st: StyleBox = lesson._rules_button.get_theme_stylebox("normal")
			_check(st is StyleBoxFlat and (st as StyleBoxFlat).bg_color.is_equal_approx(lesson.UiTheme.ACCENT), "LEARN THE RULES is the lime action (no knows_rules)")
			_check(bool(PlayerProfile.get_value("lesson_done", false)), "done sets lesson_done")
			var lines := _lesson_lines()
			_check(lines.size() == 1 and str(lines[0].get("result")) == "done" and int(lines[0].get("steps", 0)) == 5, "one lesson line, done, 5 steps: %s" % [lines])
			_wait = 0.1; _step = 10
		10:
			_layout_check("done card 720x1280", lesson)
			root.size = Vector2i(375, 667); _wait = 0.3; _step = 11
		11:
			_layout_check("done card 375x667", lesson)
			lesson.complete("move")   # already done: nothing new
			lesson._keep_button.pressed.emit(); _wait = 0.2; _step = 12
		12:
			_check(not lesson.visible and lesson.coach_hidden, "Keep playing hides the coach")
			_check(_lesson_lines().size() == 1, "still one lesson line")
			_check(not paused and _game.is_inside_tree(), "the match goes on")
			# Skip: a fresh lesson on a fresh profile.
			_wipe()
			_lesson2 = LessonScript.new()
			_lesson2.name = "ControlsLesson2"
			_game.add_child(_lesson2)
			_lesson2.setup(_game)
			_wait = 0.2; _step = 13
		13:
			_layout_check("second lesson 375x667", _lesson2)
			_lesson2._skip.pressed.emit()
			_lesson2.skip()   # a second press logs nothing more
			var lines := _lesson_lines()
			_check(bool(PlayerProfile.get_value("lesson_done", false)), "Skip sets lesson_done")
			_check(lines.size() == 1 and str(lines[0].get("result")) == "skipped", "Skip logs one lesson line: %s" % [lines])
			_check(not _lesson2.visible, "Skip hides the coach")
			# A match without the meta: no lesson.
			_game.queue_free(); _game = null; _wait = 0.3; _step = 14
		14:
			root.size = Vector2i(720, 1280)
			_load_game(); _t = 0.0; _step = 15
		15:
			if _t < 1.0: return
			_check(_game.get_node_or_null("ControlsLesson") == null, "no meta: no ControlsLesson node")
			_check(not bool(_game.controls_lesson_active), "no meta: controls_lesson_active false")
			_end()

func _end() -> void:
	_wipe()
	PlayerProfile.root = "user://"
	print("CONTROLS LESSON  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
