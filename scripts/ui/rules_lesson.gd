extends CanvasLayer
## Rules lesson (Stage 5, "first-match rule lessons"): the first match teaches the rules by doing,
## after the controls. controls_lesson.gd's LEARN THE RULES adds this as "RulesLesson" (a sibling
## of the ControlsLesson) and calls setup(game). The match is a normal singles match: this node
## only listens (game.point_finished, ball.actor_hit_paddle) and reads state; it never changes the
## ball, the AI, timing or score, never calls anything with side effects, and never pauses.
##
## Steps (any order; the prompt is the next undone one):
##   TWO_BOUNCE - you hit a ball that had bounced, as the return or the third shot. The serve
##                emits no actor_hit_paddle (game_serve.gd / ball.serve() launch it without
##                _record_paddle_contact), so the return is contact 1 and the third shot contact 2.
##                A TWO_BOUNCE_RULE fault by you shows the rule line.
##   KITCHEN    - you volley (ball.was_volley at your contact) with your feet behind the kitchen
##                line (|z| > PickleballConstants.NON_VOLLEY_ZONE). A KITCHEN_VOLLEY fault by you
##                shows the rule line.
##   SCORE      - after a point the card asks "What's the score?" with three answers built from
##                game.score_left / score_right / serving_team (server's score first). The right
##                tap completes it; a wrong one shows the right call and asks again after the next
##                point.
## Faults are yours when the point went to the other team and ending.actor (the last hitter,
## who made a two-bounce or kitchen fault) is you. "Volley" is ball.was_volley, which the ball
## sets (no bounce since the last hit) before it emits actor_hit_paddle; bounces_since_last_hit
## is already reset to 0 by then for every contact, so it cannot tell a volley.
##
## Done or skipped: profile "rules_done" = {"two_bounce", "kitchen", "score"} (bools; the online
## gate later) and one play-log line {"event": "rules_lesson", "result", "steps", "seconds"}, once.
## Contacts that arrive once the point is over are ignored: a hit that commits a rule fault emits
## hit_by_paddle first, the scorer ends the point (point_finished) synchronously, and only then
## does the ball emit actor_hit_paddle for that same hit, with ball.is_in_play already false.
## Once the coach is hidden (Skip, KEEP PLAYING, MAIN MENU, or the match ended first) the lesson
## stops listening: nothing finishes, saves or logs out of sight, also after a rematch.
## Paused means stopped: default process mode; _process only counts a short message down.

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const ActorIdentity = preload("res://scripts/contact_actor_identity.gd")

## Every word the lesson shows (one place, for a later translation).
const WORDS := {
	"heading": "RULES %d/%d",
	"skip": "SKIP",
	"done_heading": "YOU KNOW THE RULES",
	"done_body": "Two bounces, the kitchen and the score. The match goes on.",
	"keep_playing": "KEEP PLAYING",
	"main_menu": "MAIN MENU",
	"two_bounce": "Let the serve and the return bounce once before you hit",
	"two_bounce_hint": "Wait for the bounce on the return or the third shot",
	"two_bounce_fault": "Fault: the serve and the return must each bounce once",
	"kitchen": "Volley only from behind the kitchen line",
	"kitchen_hint": "Hit it before it bounces, feet behind the line",
	"kitchen_fault": "Fault: no volleys with your feet in the kitchen",
	"score_wait": "After the next point, call the score",
	"score_wait_hint": "The server's score comes first",
	"score_question": "What's the score?",
	"score_question_hint": "Server's score first. In doubles a third number says which partner serves.",
	"score_right": "✓ Right: %s",
	"score_wrong": "It is %s: the server's score comes first. Again after the next point.",
	"tick_two_bounce": "✓ Two-bounce rule",
	"tick_kitchen": "✓ Kitchen rule",
	"score_call": "%d-%d",
}

const STEPS := ["two_bounce", "kitchen", "score"]
const TWO_BOUNCE_FAULT := "TWO_BOUNCE_RULE"    # rally_scorer.gd FAULT_TWO_BOUNCE_RULE
const KITCHEN_FAULT := "KITCHEN_VOLLEY"        # rally_scorer.gd FAULT_KITCHEN_VOLLEY
const TWO_BOUNCE_CONTACTS := [1, 2]   # the return and the third shot (the serve is not a contact)
const TICK_SECONDS := 1.2
const NOTE_SECONDS := 3.5                      # a fault line or a wrong answer stays this long
const LAYER := 55                              # as the controls lesson: above the HUD, below banners and pause

# Sizes in canvas units at the 720-wide reference (scaled by Layout.scale_for).
const BODY_PX := 28.0              # 14.6 pt on a 375 pt phone
const HINT_PX := 27.0              # 14.1 pt
const HEADING_PX := 27.0
const BUTTON_H := 88.0             # 45.8 pt
const ANSWER_MARGIN := 8.0         # side margin inside an answer button (three fit on the card)
const TOP_OFFSET := 158.0          # under the score pill and the serve pill (hud.gd portrait band)
const RIGHT_COLUMN := 232.0        # the shot / speed pills on the right (220 + 12 gap)

var game: Node
var done := {}                     # step -> true
var finished := false
var coach_hidden := false
var process_ticks := 0             # tests: proves pause stops _process
var asking := false                # the score question is up
var answers: Array = []            # three calls ("3-2")
var right_answer := -1             # index into answers

var _human_id := -1
var _human_team := 0
var _rally_contacts := 0           # paddle contacts since the last point (the serve emits none: the return is 1)
var _note := ""                    # a tick, a fault line or the right call, shown for _note_left
var _note_ink := UiTheme.ACCENT
var _note_left := 0.0
var _ask_pending := false          # a point ended while a note showed: ask when it ends
var _started_msec := 0
var _perf: Node

var _card: PanelContainer
var _heading: Label
var _prompt: Label
var _hint: Label
var _skip: Button
var _coach_box: VBoxContainer
var _answer_row: HBoxContainer
var _answer_buttons: Array[Button] = []
var _done_box: VBoxContainer
var _done_body: Label
var _keep_button: Button
var _menu_button: Button

func _init() -> void:
	layer = LAYER

func setup(owner_game: Node) -> void:
	game = owner_game
	_perf = get_node_or_null("/root/PerfMonitor")
	_started_msec = Time.get_ticks_msec()
	for step in STEPS: done[step] = false
	_build()
	if game.has_signal("point_finished"): game.point_finished.connect(_on_point_finished)
	if game.has_signal("match_finished"): game.match_finished.connect(_on_match_finished)
	_connect_ball()
	if not get_viewport().size_changed.is_connected(_layout): get_viewport().size_changed.connect(_layout)
	_layout()
	_refresh()

func _connect_ball() -> void:
	if coach_hidden or game == null or not is_instance_valid(game): return
	var ball = game.get("ball")
	if ball == null:
		call_deferred("_connect_ball")
		return
	if ball.has_signal("actor_hit_paddle") and not ball.actor_hit_paddle.is_connected(_on_paddle_hit):
		ball.actor_hit_paddle.connect(_on_paddle_hit)

func _human() -> Node:
	return game.get("player_left") if game != null else null

func _ensure_human() -> void:
	if _human_id >= 0: return
	var h := _human()
	if h == null: return
	_human_id = ActorIdentity.actor_id(h)
	_human_team = ActorIdentity.team_id(h)

# --- UI -------------------------------------------------------------------------------

func _build() -> void:
	_card = PanelContainer.new()
	_card.name = "Coach"
	_card.mouse_filter = Control.MOUSE_FILTER_STOP   # taps on the card stay on the card
	add_child(_card)
	var outer := VBoxContainer.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(outer)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(top)
	_heading = Label.new()
	_heading.name = "Heading"
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heading.add_theme_color_override("font_color", UiTheme.ACCENT)
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(_heading)
	_skip = _button("Skip", WORDS.skip, skip, top)
	UiTheme.make_quiet(_skip, UiTheme.MUTED)

	_coach_box = VBoxContainer.new()
	_coach_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(_coach_box)
	_prompt = _wrapping_label("Prompt", UiTheme.INK, _coach_box)
	_hint = _wrapping_label("Hint", UiTheme.MUTED, _coach_box)
	_answer_row = HBoxContainer.new()
	_answer_row.name = "Answers"
	_answer_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_answer_row.visible = false
	_coach_box.add_child(_answer_row)
	for i in 3:
		var b := _button("Answer%d" % i, "", answer.bind(i), _answer_row)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.make_quiet(b, UiTheme.INK)
		for state in ["normal", "hover", "pressed"]:
			var st: StyleBoxFlat = b.get_theme_stylebox(state)
			st.content_margin_left = ANSWER_MARGIN
			st.content_margin_right = ANSWER_MARGIN
		_answer_buttons.append(b)

	_done_box = VBoxContainer.new()
	_done_box.name = "Done"
	_done_box.visible = false
	_done_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(_done_box)
	_done_body = _wrapping_label("DoneBody", UiTheme.INK, _done_box)
	_done_body.text = WORDS.done_body
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_done_box.add_child(row)
	_keep_button = _button("KeepPlaying", WORDS.keep_playing, keep_playing, row)
	_keep_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_primary(_keep_button)
	_menu_button = _button("MainMenu", WORDS.main_menu, main_menu, row)
	_menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_quiet(_menu_button, UiTheme.INK)

func _button(node_name: String, caption: String, action: Callable, parent: Node) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _wrapping_label(node_name: String, ink: Color, parent: Node) -> Label:
	var l := Label.new()
	l.name = node_name
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", ink)
	parent.add_child(l)
	return l

## Placed on layout changes only, as the controls lesson: the left column under the score pill,
## clear of the shot / speed pills on the right and far above the stick and HIT pad (mirrored
## or not: the card never reaches the pad band). The done card takes the full width.
func _layout() -> void:
	if _card == null: return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var safe: Rect2 = Layout.safe_rect(get_viewport())
	var s: float = Layout.scale_for(view) if Layout.is_portrait(view) else 1.0
	var x: float = safe.position.x + 16 * s
	var w: float = safe.size.x - 32 * s
	var top: float = safe.position.y + TOP_OFFSET * s
	var card_w: float = w if _done_box.visible else maxf(w * 0.5, w - RIGHT_COLUMN * s)
	var style := UiTheme.panel_style()
	style.bg_color = Color(UiTheme.PANEL, 0.9)
	style.content_margin_left = 16 * s
	style.content_margin_right = 12 * s
	style.content_margin_top = 8 * s
	style.content_margin_bottom = 12 * s
	_card.add_theme_stylebox_override("panel", style)
	UiTheme.use_pixel(_heading, HEADING_PX * s)
	for b in [_skip, _keep_button, _menu_button] + _answer_buttons:
		UiTheme.use_pixel(b, HEADING_PX * s)
		b.custom_minimum_size = Vector2(0, ceilf(BUTTON_H * s))
	_skip.custom_minimum_size.x = ceilf(120 * s)
	_answer_row.add_theme_constant_override("separation", roundi(8 * s))
	_coach_box.add_theme_constant_override("separation", roundi(6 * s))
	_prompt.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_hint.add_theme_font_size_override("font_size", roundi(HINT_PX * s))
	_done_body.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	var inner: float = card_w - (16 + 12) * s
	for label in [_prompt, _hint, _done_body]: label.custom_minimum_size.x = inner
	_heading.custom_minimum_size.x = maxf(0.0, inner - _skip.custom_minimum_size.x - 8 * s) if _skip.visible else inner
	_card.position = Vector2(x, top).round()
	_card.custom_minimum_size = Vector2(card_w, 0)
	_fit()

func _fit() -> void:
	_card.reset_size()
	_card.size.x = _card.custom_minimum_size.x

## Text changes only (a step done, a question, a note ended); never per frame.
func _refresh() -> void:
	if _card == null: return
	var count := 0
	for step in STEPS: if done[step]: count += 1
	_heading.text = WORDS.done_heading if _done_box.visible else WORDS.heading % [mini(count + 1, STEPS.size()), STEPS.size()]
	_answer_row.visible = asking and not _done_box.visible
	var key := current_prompt_key()
	if _note_left > 0.0 and not asking:
		_prompt.text = _note
		_prompt.add_theme_color_override("font_color", _note_ink)
		_hint.visible = false
	elif key != "":
		_prompt.text = WORDS[key]
		_prompt.add_theme_color_override("font_color", UiTheme.INK)
		_hint.text = WORDS[key + "_hint"]
		_hint.visible = true
	if asking:
		for i in _answer_buttons.size(): _answer_buttons[i].text = str(answers[i]) if i < answers.size() else ""
	_fit()

## The prompt shown now: the score question while it is up, else the next undone step.
func current_prompt_key() -> String:
	if finished and _done_box.visible: return ""
	if asking: return "score_question"
	for step in ["two_bounce", "kitchen"]:
		if not done[step]: return step
	return "score_wait" if not done.score else ""

# --- steps ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	process_ticks += 1
	if finished or _note_left <= 0.0: return
	var pt := Time.get_ticks_usec()
	_note_left -= delta
	if _note_left <= 0.0:
		_refresh()
		if _ask_pending: _ask_score()
	if _perf != null: _perf.record("proc.rules_lesson", Time.get_ticks_usec() - pt)

func _show_note(text: String, ink: Color, seconds: float) -> void:
	_note = text
	_note_ink = ink
	_note_left = seconds
	_refresh()

## A contact: counts the rally's shots and reads the ball and your feet (no calls with effects).
func _on_paddle_hit(actor_id: int, _team_id: int, _court_side: int) -> void:
	if finished or coach_hidden or game == null or not is_instance_valid(game): return
	var ball = game.get("ball")
	# A faulting hit reaches here after its own point_finished: the ball is no longer in play.
	if ball == null or not bool(ball.get("is_in_play")): return
	_rally_contacts += 1
	var pt := Time.get_ticks_usec()
	_ensure_human()
	if actor_id == _human_id and _human_id >= 0:
		var volley: bool = bool(ball.get("was_volley"))
		if not volley and _rally_contacts in TWO_BOUNCE_CONTACTS: complete("two_bounce")
		var h := _human()
		if volley and h != null and absf((h as Node3D).global_position.z) > PickleballConstants.NON_VOLLEY_ZONE:
			complete("kitchen")
	if _perf != null: _perf.record("proc.rules_lesson", Time.get_ticks_usec() - pt)

func _on_point_finished(ending: Dictionary) -> void:
	_rally_contacts = 0
	if finished or coach_hidden: return
	_ensure_human()
	if asking:   # the score moves: the question comes back with the new numbers
		asking = false
		_refresh()
	var reason := str(ending.get("reason", ""))
	# Yours: the point went to the other team and the last hitter (the fault's maker) was you
	# (an unknown hitter, -1, counts as you: the point still went away from your side).
	var actor := int(ending.get("actor", -1))
	var ours: bool = int(ending.get("winner", -1)) == 1 - _human_team and (actor < 0 or actor == _human_id)
	if ours and reason == TWO_BOUNCE_FAULT: _show_note(WORDS.two_bounce_fault, UiTheme.RED, NOTE_SECONDS)
	elif ours and reason == KITCHEN_FAULT: _show_note(WORDS.kitchen_fault, UiTheme.RED, NOTE_SECONDS)
	# The score moves right after this signal (game.gd _on_point_scored): ask once it has.
	if not done.score: call_deferred("_ask_score")

## The score call now: server's score first, "3-2".
func score_call() -> String:
	if game == null: return ""
	var left := int(game.get("score_left"))
	var right := int(game.get("score_right"))
	var serving := int(game.get("serving_team"))
	return WORDS.score_call % ([left, right] if serving == 0 else [right, left])

## Three different calls: the right one, the receiver's score first, and one point off; the
## right one's place moves with the score so it is not always in the same spot.
func build_answers() -> Array:
	var left := int(game.get("score_left"))
	var right := int(game.get("score_right"))
	var server: int = left if int(game.get("serving_team")) == 0 else right
	var receiver: int = right if int(game.get("serving_team")) == 0 else left
	var right_call: String = WORDS.score_call % [server, receiver]
	var wrong: Array = []
	for pair in [[receiver, server], [server, receiver + 1], [server + 1, receiver], [maxi(0, server - 1), receiver + 1]]:
		var c: String = WORDS.score_call % pair
		if c != right_call and not wrong.has(c): wrong.append(c)
	var out: Array = wrong.slice(0, 2)
	right_answer = (server + receiver) % 3
	out.insert(right_answer, right_call)
	return out

func _ask_score() -> void:
	if finished or coach_hidden or done.score or game == null or not is_instance_valid(game): return
	if bool(game.get("match_over")): return
	if _note_left > 0.0:
		_ask_pending = true
		return
	_ask_pending = false
	answers = build_answers()
	asking = true
	_refresh()
	_layout()

## An answer tap (index into answers): right completes SCORE; wrong shows the right call.
func answer(i: int) -> void:
	if finished or coach_hidden or not asking or i < 0 or i >= answers.size(): return
	asking = false
	var right_call: String = str(answers[right_answer])
	if i == right_answer:
		complete("score", WORDS.score_right % right_call)
	else:
		_show_note(WORDS.score_wrong % right_call, UiTheme.GOLD, NOTE_SECONDS)
		_layout()

## Marks a step done (once), shows its tick briefly, and opens the done card after the third.
func complete(step: String, tick: String = "") -> void:
	if finished or coach_hidden or not done.has(step) or done[step]: return
	done[step] = true
	if step == "score": asking = false
	_note = tick if tick != "" else str(WORDS.get("tick_" + step, ""))
	_note_ink = UiTheme.ACCENT
	_note_left = TICK_SECONDS
	if _all_done():
		_finish("done")
		_coach_box.visible = false
		_skip.visible = false
		_done_box.visible = true
	_layout()
	_refresh()

func _all_done() -> bool:
	for step in STEPS:
		if not done[step]: return false
	return true

# --- endings --------------------------------------------------------------------------

func skip() -> void:
	_finish("skipped")
	hide_coach()

func keep_playing() -> void:
	hide_coach()

func main_menu() -> void:
	hide_coach()
	var pause = get_node_or_null("/root/PauseController")
	if pause != null and pause.has_method("return_to_title"): pause.return_to_title()

func hide_coach() -> void:
	coach_hidden = true
	asking = false
	visible = false
	set_process(false)
	_disconnect()

## Stops listening to the match (the coach is gone for good in this match and any rematch).
func _disconnect() -> void:
	if game == null or not is_instance_valid(game): return
	if game.has_signal("point_finished") and game.point_finished.is_connected(_on_point_finished):
		game.point_finished.disconnect(_on_point_finished)
	if game.has_signal("match_finished") and game.match_finished.is_connected(_on_match_finished):
		game.match_finished.disconnect(_on_match_finished)
	var ball = game.get("ball")
	if ball != null and ball.has_signal("actor_hit_paddle") and ball.actor_hit_paddle.is_connected(_on_paddle_hit):
		ball.actor_hit_paddle.disconnect(_on_paddle_hit)

## Saves rules_done and logs the lesson line, once.
func _finish(result: String) -> void:
	if finished: return
	finished = true
	var steps := 0
	for step in STEPS: if done[step]: steps += 1
	PlayerProfile.set_value("rules_done", {"two_bounce": bool(done.two_bounce), "kitchen": bool(done.kitchen), "score": bool(done.score)})
	PlayerProfile.append_play({"event": "rules_lesson", "result": result, "steps": steps,
		"seconds": snappedf(float(Time.get_ticks_msec() - _started_msec) / 1000.0, 0.1)})

## A match that ends first hides the coach, stops listening and logs nothing.
func _on_match_finished(_winner: int, _score: Array) -> void:
	if not finished: hide_coach()

## Screen rects for tests and the overlap check.
func coach_rect() -> Rect2: return _card.get_global_rect() if _card != null else Rect2()
func answer_buttons() -> Array: return _answer_buttons
