extends SceneTree
## Headless rules-lesson check (scripts/ui/rules_lesson.gd). Loads the match with the tree meta
## "controls_lesson" (as tools/controls_lesson_test.gd), completes the five controls steps, and
## presses LEARN THE RULES on the done card: the coach hides and a "RulesLesson" sibling starts.
## Then: pausing stops its _process; at 720x1280 and 375x667, also with gameplay.left_handed on
## (Settings.set_session_override), the card, Skip and the score answers sit inside the viewport
## and safe area, clear of the stick / HIT zones, the score board, the toolbar and the pill
## regions, targets >= 44 pt, text >= 14 pt, and no tap on the card can start a pad touch;
## each step is fed the game's own signals (ball.actor_hit_paddle) and state (ball.was_volley,
## the human's z, restored at once) with test payloads, and point endings through the lesson's
## connected point_finished handler. The contact count comes from those emissions only (never set
## by hand), as a real match makes them: the serve emits no actor_hit_paddle (checked in
## game_serve.gd / ball.gd), so the return is contact 1 and the third shot contact 2. TWO-BOUNCE
## only on a bounced return or third shot of yours (not the 4th shot), KITCHEN only on a volley
## from behind the line, a hit that arrives after its own fault ended the point (ball no longer in
## play) counts for nothing, the fault lines for your own faults only, a lesson hidden by the
## match ending stops listening (nothing saved or logged after a rematch), and
## SCORE: a wrong answer shows the right call and asks again after the next point, the right one
## completes it; the done card, "rules_done" and one "rules_lesson" line; Skip logs once; with
## "knows_rules" the LEARN THE RULES button is quiet and KEEP PLAYING is the lime one.
## Profile writes go to user://swarm_test/s5-first-match/rules/ (removed after).
## Run: godot --headless --path . --fixed-fps 60 -s tools/rules_lesson_test.gd -- --mobile-runtime

const PlayerProfile = preload("res://scripts/player_profile.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const ControlsScript = preload("res://scripts/ui/controls_lesson.gd")
const RulesScript = preload("res://scripts/ui/rules_lesson.gd")
const ActorIdentity = preload("res://scripts/contact_actor_identity.gd")
const TEST_ROOT := "user://swarm_test/s5-first-match/rules/"
const PHONE_PT_WIDTH := 375.0

var _game: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _fails := 0
var _checks := 0
var _mark := 0
var _rules: Node
var _rules2: Node
var _rules3: Node

class Driver extends Node:
	var bench
	func _process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	PlayerProfile.root = TEST_ROOT
	_wipe()
	set_meta("controls_lesson", true)
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new()
	d.bench = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _wipe() -> void:
	_remove_dir(TEST_ROOT.trim_suffix("/"))
	DirAccess.remove_absolute("user://swarm_test/s5-first-match")   # only if empty
	DirAccess.remove_absolute("user://swarm_test")                  # only if empty
	PlayerProfile.drop_cache()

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

func _settings() -> Node: return root.get_node_or_null("Settings")
func _human_id() -> int: return ActorIdentity.actor_id(_game.player_left)

func _rules_lines() -> Array:
	var out: Array = []
	for e in PlayerProfile.read_play_log():
		if str(e.get("event", "")) == "rules_lesson": out.append(e)
	return out

## A paddle contact by `actor` with the ball's volley flag and (for the human) its z set for the
## moment of the signal only; both are put back at once (no physics runs in between).
## `in_play` false is a hit whose fault already ended the point (ball.gd emits actor_hit_paddle
## after hit_by_paddle, and the scorer ends the point in between).
func _contact(actor: int, volley: bool, z: float = INF, in_play: bool = true) -> void:
	var ball = _game.ball
	var keep_volley: bool = ball.was_volley
	var keep_play: bool = ball.is_in_play
	var human: Node3D = _game.player_left
	var keep_pos: Vector3 = human.global_position
	ball.was_volley = volley
	ball.is_in_play = in_play
	if z != INF: human.global_position = Vector3(keep_pos.x, keep_pos.y, z)
	ball.actor_hit_paddle.emit(actor, 0, 0)
	ball.was_volley = keep_volley
	ball.is_in_play = keep_play
	if z != INF: human.global_position = keep_pos

## The lesson's contact window rests on this: the serve path never records a paddle contact.
func _serve_records_no_contact() -> bool:
	var serve_src := FileAccess.get_file_as_string("res://scripts/game_serve.gd")
	var ball_src := FileAccess.get_file_as_string("res://scripts/ball.gd")
	var serve_fn := ball_src.substr(ball_src.find("\nfunc serve("))
	serve_fn = serve_fn.substr(0, serve_fn.find("\nfunc ", 1))
	return serve_src != "" and serve_fn.begins_with("\nfunc serve(") \
		and not serve_src.contains("hit_by_actor") and not serve_src.contains("hit_by_player") \
		and not serve_src.contains("_record_paddle_contact") and not serve_fn.contains("_record_paddle_contact") \
		and not serve_fn.contains("actor_hit_paddle")

func _ending(reason: String, winner: int, actor: int) -> Dictionary:
	return {"reason": reason, "winner": winner, "actor": actor, "ending": "RULE_FAULT", "shots": 2}

func _is_primary(b: Button) -> bool:
	var st: StyleBox = b.get_theme_stylebox("normal")
	return st is StyleBoxFlat and (st as StyleBoxFlat).bg_color.is_equal_approx(UiTheme.ACCENT)

func _layout_check(tag: String, lesson: Node) -> void:
	var view: Rect2 = lesson.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(lesson.get_viewport())
	var pt: float = PHONE_PT_WIDTH / view.size.x
	var coach: Rect2 = lesson.coach_rect()
	_check(view.grow(0.5).encloses(coach), "%s card inside viewport %s (card %s)" % [tag, view.size, coach])
	_check(safe.grow(0.5).encloses(coach), "%s card inside safe area %s" % [tag, safe])
	var buttons: Array = []
	if lesson._skip.is_visible_in_tree(): buttons.append(lesson._skip)
	for b in lesson.answer_buttons(): if b.is_visible_in_tree(): buttons.append(b)
	if lesson._done_box.is_visible_in_tree(): buttons.append_array([lesson._keep_button, lesson._menu_button])
	_check(not buttons.is_empty(), "%s has a visible action" % tag)
	var controls = _game.mobile_controls
	for b in buttons:
		var r: Rect2 = b.get_global_rect()
		_check(safe.grow(0.5).encloses(r) and coach.grow(0.5).encloses(r), "%s '%s' inside the card and safe area (%s)" % [tag, b.text, r])
		_check(r.size.y * pt >= 44.0 and r.size.x * pt >= 44.0, "%s '%s' touch target %.1f x %.1f pt" % [tag, b.text, r.size.x * pt, r.size.y * pt])
		var font: Font = b.get_theme_font("font")
		var fsize: int = b.get_theme_font_size("font_size")
		var box: StyleBox = b.get_theme_stylebox("normal")
		var room: float = r.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
		_check(font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x <= room + 0.5, "%s '%s' caption fits" % [tag, b.text])
		_check(fsize * pt >= 14.0, "%s '%s' text %.1f pt" % [tag, b.text, fsize * pt])
		_check(b.mouse_filter == Control.MOUSE_FILTER_STOP, "%s '%s' stops the tap" % [tag, b.text])
		if controls != null:
			# mobile_controls.gd _press: a touch starts the stick, HIT or the serve wheel only inside these.
			var c: Vector2 = r.get_center()
			var pad_free: bool = c.distance_to(controls._stick_center) > controls._stick_radius * 1.35 + r.size.length() * 0.5 \
				and c.distance_to(controls._charge_center) > controls._charge_radius * 1.22 + r.size.length() * 0.5 \
				and c.distance_to(controls._serve_selector_center) > controls._serve_selector_radius * 1.25 + r.size.length() * 0.5 \
				and controls._shot_button_at(c) < 0
			_check(pad_free, "%s a tap on '%s' cannot start a pad touch" % [tag, b.text])
	for label in [lesson._heading, lesson._prompt, lesson._hint, lesson._done_body]:
		if not label.is_visible_in_tree(): continue
		var fsize: int = label.get_theme_font_size("font_size")
		_check(fsize * pt >= 14.0, "%s %s text %.1f pt" % [tag, label.name, fsize * pt])
		_check(coach.grow(0.5).encloses(label.get_global_rect()), "%s %s inside the card" % [tag, label.name])
	_check(controls != null and controls.enabled, "%s mobile controls on" % tag)
	if controls != null:
		for key in ["stick_zone", "hit_zone"]:
			var zone: Rect2 = controls.get(key)
			_check(zone.size.x > 0 and not coach.intersects(zone), "%s card clear of %s %s" % [tag, key, zone])
	var hud = _game.hud
	for pair in [["score board", hud.get("_board")], ["toolbar", hud.get("_toolbar")]]:
		var c = pair[1]
		if c is Control and c.is_visible_in_tree():
			_check(not coach.intersects(c.get_global_rect().grow(-0.5)), "%s card clear of the %s" % [tag, pair[0]])
	if not lesson._done_box.visible:
		for pair in [["serve pill", hud.get("_serve_label")], ["shot pill", hud.get("shot_type")], ["speed pill", hud.get("speed")]]:
			var c = pair[1]
			if c is Control:
				var region: Rect2 = hud._pill_regions.get(c, c.get_global_rect())
				_check(not coach.intersects(region.grow(-0.5)), "%s card clear of the %s region %s" % [tag, pair[0], region])
	print("  %s card %s" % [tag, coach])

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and is_instance_valid(_game) and _game.is_inside_tree(): current_scene = _game
	if _wait > 0: _wait -= delta; return
	var controls_lesson = _game.get_node_or_null("ControlsLesson") if is_instance_valid(_game) else null
	match _step:
		0:
			if _t < 1.5: return
			root.size = Vector2i(720, 1280); _wait = 0.3; _step = 1
		1:
			_check(controls_lesson != null, "ControlsLesson node exists")
			if controls_lesson == null: _end(); return
			for s in controls_lesson.STEPS: controls_lesson.complete(s)
			_check(controls_lesson._done_box.visible, "controls done card shows")
			var learn: Button = controls_lesson._rules_button
			_check(learn != null and learn.is_visible_in_tree() and learn.text == "LEARN THE RULES", "LEARN THE RULES on the done card")
			_check(_is_primary(learn) and not _is_primary(controls_lesson._keep_button), "LEARN THE RULES is the lime action (KEEP PLAYING quiet)")
			_check(learn.get_index() < controls_lesson._keep_button.get_parent().get_index(), "LEARN THE RULES above KEEP PLAYING / MAIN MENU")
			_wait = 0.1; _step = 2
		2:
			var learn: Button = controls_lesson._rules_button
			var pt: float = PHONE_PT_WIDTH / controls_lesson.get_viewport().get_visible_rect().size.x
			var r: Rect2 = learn.get_global_rect()
			_check(r.size.y * pt >= 44.0 and controls_lesson.coach_rect().encloses(r), "LEARN THE RULES %.1f pt, inside the done card" % (r.size.y * pt))
			for key in ["stick_zone", "hit_zone"]:
				_check(not controls_lesson.coach_rect().intersects(_game.mobile_controls.get(key)), "controls done card clear of %s" % key)
			learn.pressed.emit()
			_rules = _game.get_node_or_null("RulesLesson")
			_check(_rules != null and _rules.get_script() == RulesScript and _rules.get_parent() == controls_lesson.get_parent(), "RulesLesson added as a sibling")
			_check(controls_lesson.coach_hidden and not controls_lesson.visible, "the controls coach hides")
			if _rules == null: _end(); return
			_check(_rules.layer < 100 and _rules.process_mode == Node.PROCESS_MODE_INHERIT, "layer %d below pause, default process mode" % _rules.layer)
			_check(_game.point_finished.is_connected(_rules._on_point_finished) and _game.ball.actor_hit_paddle.is_connected(_rules._on_paddle_hit), "listens to point_finished and actor_hit_paddle")
			_check(_rules._prompt.text == _rules.WORDS.two_bounce and _rules._heading.text == _rules.WORDS.heading % [1, 3], "first prompt TWO-BOUNCE, RULES 1/3")
			_check(_rules._card.mouse_filter == Control.MOUSE_FILTER_STOP, "the card keeps taps")
			controls_lesson._rules_button.pressed.emit()
			_check(_game.find_children("RulesLesson*", "", false, false).size() == 1, "a second press adds no second lesson")
			_wait = 0.2; _step = 3
		3:
			_layout_check("rules 720x1280", _rules)
			_mark = _rules.process_ticks
			paused = true; _wait = 0.3; _step = 4
		4:
			_check(_rules.process_ticks == _mark, "paused: no _process (%d -> %d)" % [_mark, _rules.process_ticks])
			paused = false; _wait = 0.2; _step = 5
		5:
			_check(_rules.process_ticks > _mark, "unpaused: _process runs again")
			root.size = Vector2i(375, 667); _wait = 0.3; _step = 6
		6:
			_layout_check("rules 375x667", _rules)
			_settings().set_session_override("gameplay.left_handed", true); _wait = 0.3; _step = 7
		7:
			_check(bool(_game.mobile_controls.left_handed), "left-handed pads on")
			_layout_check("rules left-handed 375x667", _rules)
			root.size = Vector2i(720, 1280); _wait = 0.3; _step = 8
		8:
			_layout_check("rules left-handed 720x1280", _rules)
			_settings().clear_session_override("gameplay.left_handed"); _wait = 0.3; _step = 9
		9:
			# TWO-BOUNCE. The count is driven by emissions only; the serve emits none.
			var me := _human_id()
			var nvz0: float = PickleballConstants.NON_VOLLEY_ZONE
			_check(_serve_records_no_contact(), "the serve path records no paddle contact (return = contact 1)")
			_check(_rules._rally_contacts == 0, "a fresh lesson has counted no contacts")
			# Rally 1 (you serve, no emission): the AI returns, you volley the third shot inside
			# the kitchen line, the AI hits, your bounced 4th shot: none of yours count.
			_contact(me + 100, false)
			_check(_rules._rally_contacts == 1, "the return is contact 1 (%d)" % _rules._rally_contacts)
			_contact(me, true, 1.0)
			_check(not _rules.done.two_bounce and not _rules.done.kitchen, "a volleyed third shot inside the kitchen counts for neither")
			_contact(me + 100, false)
			_contact(me, false)
			_check(_rules._rally_contacts == 4 and not _rules.done.two_bounce, "a bounced 4th shot does not count (contacts %d)" % _rules._rally_contacts)
			_rules._on_point_finished(_ending("TWO_BOUNCE_RULE", 0, me + 100))
			_check(_rules._prompt.text != _rules.WORDS.two_bounce_fault, "the other side's fault: no rule line")
			_check(_rules._rally_contacts == 0, "a point resets the contact count")
			# Your volleyed return from behind the line: the TWO_BOUNCE_RULE fault ends the point
			# before the ball emits actor_hit_paddle for that hit. It counts for nothing.
			_rules._on_point_finished(_ending("TWO_BOUNCE_RULE", 1, me))
			_check(_rules._prompt.text == _rules.WORDS.two_bounce_fault, "your two-bounce fault shows the rule line")
			_contact(me, true, nvz0 + 1.0, false)
			_check(not _rules.done.kitchen and not _rules.done.two_bounce, "the faulted volley after its point ended completes nothing")
			_check(_rules._rally_contacts == 0, "the faulted hit leaves the count at 0 for the next rally (%d)" % _rules._rally_contacts)
			# Next rally (you serve): the AI's bounced return, your bounced third shot completes it.
			_contact(me + 100, false)
			_contact(me, false)
			_check(_rules.done.two_bounce, "a bounced third shot (contact 2) completes TWO-BOUNCE")
			_check(_rules._prompt.text == _rules.WORDS.tick_two_bounce, "TWO-BOUNCE shows its tick")
			_check(not _rules.asking, "no question while a note shows")
			_check(not _rules.done.kitchen, "a bounced shot does not complete KITCHEN")
			_wait = _rules.TICK_SECONDS + 0.3; _step = 10
		10:
			# The two points above put the score question up once the tick ended.
			_check(_rules.asking and _rules._answer_row.is_visible_in_tree(), "after a point the score question shows")
			_check(_rules._prompt.text == _rules.WORDS.score_question and _rules._hint.text == _rules.WORDS.score_question_hint, "question '%s' with the doubles line" % _rules._prompt.text)
			_answers_check("first ask")
			_layout_check("question 720x1280", _rules)
			root.size = Vector2i(375, 667); _wait = 0.3; _step = 11
		11:
			_layout_check("question 375x667", _rules)
			# A wrong answer: the right call, asked again after the next point.
			var wrong: int = (_rules.right_answer + 1) % 3
			var right_call: String = _rules.answers[_rules.right_answer]
			_rules.answer_buttons()[wrong].pressed.emit()
			_check(not _rules.done.score and not _rules.asking and not _rules._answer_row.visible, "a wrong answer does not complete SCORE")
			_check(_rules._prompt.text == _rules.WORDS.score_wrong % right_call, "a wrong answer shows the right call: '%s'" % _rules._prompt.text)
			_rules.answer(wrong)   # no question up: nothing happens
			_check(not _rules.done.score, "a tap with no question up does nothing")
			# KITCHEN while waiting: a volley inside the kitchen, a bounce from behind: neither.
			var me := _human_id()
			var nvz: float = PickleballConstants.NON_VOLLEY_ZONE
			_contact(me, true, nvz - 0.5)
			_check(not _rules.done.kitchen, "a volley inside the kitchen does not count")
			_contact(me, true, -(nvz - 0.3))
			_check(not _rules.done.kitchen, "a volley inside the far kitchen does not count")
			_contact(me + 100, true, nvz + 2.0)
			_check(not _rules.done.kitchen, "another player's volley does not count")
			_rules._on_point_finished(_ending("KITCHEN_VOLLEY", 0, me + 100))
			_check(_rules._prompt.text != _rules.WORDS.kitchen_fault, "the other side's kitchen fault: no rule line")
			_rules._on_point_finished(_ending("KITCHEN_VOLLEY", 1, me))
			_check(_rules._prompt.text == _rules.WORDS.kitchen_fault, "your kitchen fault shows the rule line")
			_contact(me, true, nvz + 1.0)
			_check(_rules.done.kitchen, "a volley from behind the kitchen line completes KITCHEN")
			_check(_rules._prompt.text == _rules.WORDS.tick_kitchen, "KITCHEN shows its tick")
			_wait = _rules.TICK_SECONDS + 0.3; _step = 12
		12:
			_check(_rules.asking, "the next point asks again")
			_answers_check("second ask")
			_check(_rules._heading.text == _rules.WORDS.heading % [3, 3], "heading RULES 3/3")
			_rules.answer_buttons()[_rules.right_answer].pressed.emit()
			_check(_rules.done.score, "the right answer completes SCORE")
			_check(_rules._done_box.visible and not _rules._skip.visible and _rules._heading.text == _rules.WORDS.done_heading, "done card '%s'" % _rules._heading.text)
			var rd: Variant = PlayerProfile.get_value("rules_done", {})
			_check(rd is Dictionary and rd.get("two_bounce") == true and rd.get("kitchen") == true and rd.get("score") == true, "rules_done all true %s" % [rd])
			var lines := _rules_lines()
			_check(lines.size() == 1 and str(lines[0].get("result")) == "done" and int(lines[0].get("steps", 0)) == 3 and lines[0].has("seconds"), "one rules_lesson line, done, 3 steps: %s" % [lines])
			_rules._on_point_finished(_ending("OUT", 1, -1))
			_wait = 0.1; _step = 13
		13:
			_check(not _rules.asking, "done: no more questions")
			_layout_check("done card 375x667", _rules)
			root.size = Vector2i(720, 1280); _wait = 0.3; _step = 14
		14:
			_layout_check("done card 720x1280", _rules)
			_rules._keep_button.pressed.emit()
			_check(not _rules.visible and _rules.coach_hidden, "KEEP PLAYING hides the card")
			_check(_rules_lines().size() == 1, "still one rules_lesson line")
			_check(not paused and _game.is_inside_tree(), "the match goes on")
			# Skip: a fresh lesson on a fresh profile.
			_wipe()
			_rules2 = RulesScript.new()
			_rules2.name = "RulesLesson2"
			_game.add_child(_rules2)
			_rules2.setup(_game)
			_wait = 0.2; _step = 15
		15:
			var me := _human_id()
			var nvz: float = PickleballConstants.NON_VOLLEY_ZONE
			_check(not _game.ball.actor_hit_paddle.is_connected(_rules._on_paddle_hit) and not _game.point_finished.is_connected(_rules._on_point_finished), "a hidden lesson stops listening")
			# The AI serves (no emission): your bounced return is contact 1 and completes it.
			_contact(me, false)
			_check(_rules2.done.two_bounce, "a bounced return (contact 1, AI served) completes TWO-BOUNCE")
			# The match ends first: hidden, and a rematch's play finishes, saves and logs nothing.
			_rules2._on_match_finished(1, [])
			_check(_rules2.coach_hidden and not _rules2.visible, "the match ending hides the lesson")
			_check(not _game.ball.actor_hit_paddle.is_connected(_rules2._on_paddle_hit) and not _game.point_finished.is_connected(_rules2._on_point_finished), "a lesson hidden by the match end stops listening")
			_rules2._on_point_finished(_ending("OUT", 0, -1))
			_contact(me, true, nvz + 1.0)
			_rules2.complete("kitchen")
			_rules2.complete("score")
			_check(not _rules2.finished and not _rules2.done.kitchen and not _rules2.done.score and not _rules2.asking, "after the match end nothing completes or asks")
			_check(_rules_lines().is_empty() and PlayerProfile.get_value("rules_done", null) == null, "after the match end nothing is saved or logged")
			_rules3 = RulesScript.new()
			_rules3.name = "RulesLesson3"
			_game.add_child(_rules3)
			_rules3.setup(_game)
			_wait = 0.2; _step = 16
		16:
			_layout_check("third rules lesson 375x667" if root.size.x == 375 else "third rules lesson 720x1280", _rules3)
			_rules3._skip.pressed.emit()
			_rules3.skip()
			var lines := _rules_lines()
			_check(lines.size() == 1 and str(lines[0].get("result")) == "skipped" and int(lines[0].get("steps", -1)) == 0, "Skip logs one line: %s" % [lines])
			var rd: Variant = PlayerProfile.get_value("rules_done", {})
			_check(rd is Dictionary and rd.get("two_bounce") == false and rd.get("kitchen") == false and rd.get("score") == false, "Skip saves rules_done all false %s" % [rd])
			_check(not _rules3.visible, "Skip hides the card")
			# "I already play pickleball": LEARN THE RULES is quiet, KEEP PLAYING lime.
			PlayerProfile.set_value("knows_rules", true)
			var c2 = ControlsScript.new()
			c2.name = "ControlsLesson2"
			_game.add_child(c2)
			c2.setup(_game)
			_check(not _is_primary(c2._rules_button) and _is_primary(c2._keep_button), "knows_rules: LEARN THE RULES quiet, KEEP PLAYING lime")
			c2.queue_free()
			_end()

func _answers_check(tag: String) -> void:
	var a: Array = _rules.answers
	var unique := {}
	for x in a: unique[x] = true
	_check(a.size() == 3 and unique.size() == 3, "%s: three different answers %s" % [tag, a])
	_check(_rules.right_answer in [0, 1, 2] and a[_rules.right_answer] == _rules.score_call(), "%s: the right one is the score call %s (left %d right %d serving %d)" % [tag, _rules.score_call(), _game.score_left, _game.score_right, _game.serving_team])
	var server: int = _game.score_left if _game.serving_team == 0 else _game.score_right
	_check(_rules.score_call().begins_with("%d-" % server), "%s: server's score first" % tag)
	var shown: Array = []
	for b in _rules.answer_buttons(): shown.append(b.text)
	_check(shown == a, "%s: the buttons show the answers %s" % [tag, shown])

func _end() -> void:
	var s := _settings()
	if s != null: s.clear_session_override("gameplay.left_handed")
	_wipe()
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test profile removed")
	PlayerProfile.root = "user://"
	print("RULES LESSON  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
