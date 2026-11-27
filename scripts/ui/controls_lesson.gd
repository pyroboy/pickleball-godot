extends CanvasLayer
## Controls lesson (Stage 1, item 5): the first match teaches the five controls by doing.
## game.gd adds this as "ControlsLesson" when the tree meta "controls_lesson" is true and
## calls setup(game). The match itself is a normal match: the lesson only listens to signals
## and the human's interpolated position; it never changes the ball, the AI, timing or score.
##
## Steps (any order; the prompt is the next undone step that fits the moment):
##   MOVE  - the human walks 1.5 m with the move input held (left stick or keys)
##   SERVE - the human releases a serve (human_shot_chosen with serve: true)
##   TAP   - a touch shot (touch = true) that then meets the paddle within CONTACT_WINDOW_S
##   HOLD  - a power shot (touch = false) that then meets the paddle
##   AIM   - a shot that met the paddle after a flick past FLICK_DEADZONE or a target > 1 m off centre
##
## The done card offers LEARN THE RULES (Stage 5): it hides this coach and adds
## scripts/ui/rules_lesson.gd as a sibling ("RulesLesson"). It is the lime action unless the
## player said "I already play pickleball" (profile "knows_rules"), then KEEP PLAYING is.
##
## Paused means stopped: default process mode; per frame only one position read.

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const HumanShotChoice = preload("res://scripts/human_shot_choice.gd")
const ActorIdentity = preload("res://scripts/contact_actor_identity.gd")

## Every word the lesson shows (one place, for a later translation).
const WORDS := {
	"heading": "CONTROLS %d/%d",
	"skip": "SKIP",
	"done_heading": "YOU HAVE THE CONTROLS",
	"done_body": "Move, serve, tap, hold and aim. The match goes on.",
	"keep_playing": "KEEP PLAYING",
	"main_menu": "MAIN MENU",
	"learn_rules": "LEARN THE RULES",
	"move": "Drag the left stick to move",
	"move_hint": "Left thumb, any direction",
	# gameplay.left_handed: the stick sits on the right (scripts/ui/mobile_controls.gd).
	"move_left_handed": "Drag the right stick to move",
	"move_hint_left_handed": "Right thumb, any direction",
	"serve": "Your serve: hold HIT, drag to aim, let go",
	"serve_hint": "The small wheel picks the serve",
	"serve_wait": "Serve when it is your turn",
	"serve_wait_hint": "Hold HIT, drag to aim, let go",
	"tap": "Tap HIT for a soft touch shot",
	"tap_hint": "A quick tap as the ball comes",
	"hold": "Hold HIT for a power shot",
	"hold_hint": "Let go when the ring turns green",
	"aim": "Swipe HIT to aim your shot",
	"aim_hint": "Flick toward the side you want",
	"tick_move": "✓ Moved",
	"tick_serve": "✓ Served",
	"tick_tap": "✓ Touch shot",
	"tick_hold": "✓ Power shot",
	"tick_aim": "✓ Aimed",
}

const STEPS := ["move", "serve", "tap", "hold", "aim"]
const MOVE_DISTANCE_M := 1.5
const MOVE_INPUT_MIN := 0.1        # move input strength that counts as "moving"
const MOVE_MAX_STEP_M := 0.75      # a bigger jump in one frame is a reset, not a walk
const CONTACT_WINDOW_S := 1.5      # a chosen shot must meet the paddle within this (game time)
const AIM_TARGET_X_M := 1.0
const TICK_SECONDS := 1.2
const LAYER := 55                  # above the HUD, below banners (60) and the pause menu (100)
const RULES_LESSON_PATH := "res://scripts/ui/rules_lesson.gd"   # loaded at press time

# Sizes in canvas units at the 720-wide reference (scaled by Layout.scale_for).
const BODY_PX := 28.0              # 14.6 pt on a 375 pt phone
const HINT_PX := 27.0              # 14.1 pt
const HEADING_PX := 27.0
const BUTTON_H := 88.0             # 45.8 pt
const TOP_OFFSET := 158.0          # under the score pill and the serve pill (hud.gd portrait band)
const RIGHT_COLUMN := 232.0        # the shot / speed pills on the right (220 + 12 gap)

var game: Node
var done := {}                     # step -> true
var finished := false              # all five done or skipped (logged)
var coach_hidden := false
var process_ticks := 0             # tests: proves pause stops _process

var _human: Node
var _human_id := -1
var _move_from := Vector3.ZERO
var _move_has_from := false
var _move_walked := 0.0
var _clock := 0.0                  # lesson game time (stops while paused)
var _pending := {}                 # last human rally shot: touch, aimed, at
var _tick_left := 0.0
var _tick_text := ""
var _started_msec := 0
var _shown_key := ""
var _perf: Node                    # the PerfMonitor autoload (looked up: tests preload this script)

var _card: PanelContainer
var _heading: Label
var _prompt: Label
var _hint: Label
var _skip: Button
var _done_box: VBoxContainer
var _done_body: Label
var _coach_box: VBoxContainer
var _keep_button: Button
var _menu_button: Button
var _rules_button: Button
var rules_lesson: Node             # the RulesLesson this card started (null before)

func _init() -> void:
	layer = LAYER

func setup(owner_game: Node) -> void:
	game = owner_game
	_perf = get_node_or_null("/root/PerfMonitor")
	_started_msec = Time.get_ticks_msec()
	for step in STEPS: done[step] = false
	_build()
	if game.has_signal("human_shot_chosen"): game.human_shot_chosen.connect(_on_shot_chosen)
	if game.has_signal("match_finished"): game.match_finished.connect(_on_match_finished)
	_connect_ball()
	if not get_viewport().size_changed.is_connected(_layout): get_viewport().size_changed.connect(_layout)
	_layout()
	var settings: Node = get_node_or_null("/root/Settings")
	if settings != null and settings.has_signal("settings_changed"):
		settings.settings_changed.connect(func(key: String, _value: Variant) -> void:
			if key == "gameplay.left_handed": _refresh())
	_refresh()

func _connect_ball() -> void:
	if game == null or not is_instance_valid(game): return
	var ball = game.get("ball")
	if ball == null:
		call_deferred("_connect_ball")
		return
	if ball.has_signal("actor_hit_paddle") and not ball.actor_hit_paddle.is_connected(_on_paddle_hit):
		ball.actor_hit_paddle.connect(_on_paddle_hit)

# --- UI -------------------------------------------------------------------------------

func _build() -> void:
	_card = PanelContainer.new()
	_card.name = "Coach"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	_skip = Button.new()
	_skip.name = "Skip"
	_skip.text = WORDS.skip
	_skip.focus_mode = Control.FOCUS_NONE
	UiTheme.make_quiet(_skip, UiTheme.MUTED)
	_skip.pressed.connect(skip)
	top.add_child(_skip)

	_coach_box = VBoxContainer.new()
	_coach_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(_coach_box)
	_prompt = Label.new()
	_prompt.name = "Prompt"
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.add_theme_color_override("font_color", UiTheme.INK)
	_coach_box.add_child(_prompt)
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_color_override("font_color", UiTheme.MUTED)
	_coach_box.add_child(_hint)

	_done_box = VBoxContainer.new()
	_done_box.name = "Done"
	_done_box.visible = false
	_done_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(_done_box)
	_done_body = Label.new()
	_done_body.name = "DoneBody"
	_done_body.text = WORDS.done_body
	_done_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_done_body.add_theme_color_override("font_color", UiTheme.INK)
	_done_box.add_child(_done_body)
	var knows_rules: bool = bool(PlayerProfile.get_value("knows_rules", false))
	_rules_button = Button.new()
	_rules_button.name = "LearnRules"
	_rules_button.text = WORDS.learn_rules
	_rules_button.focus_mode = Control.FOCUS_NONE
	if knows_rules: UiTheme.make_quiet(_rules_button, UiTheme.BLUE)
	else: UiTheme.make_primary(_rules_button)
	_rules_button.pressed.connect(learn_rules)
	_done_box.add_child(_rules_button)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_done_box.add_child(row)
	_keep_button = Button.new()
	_keep_button.name = "KeepPlaying"
	_keep_button.text = WORDS.keep_playing
	_keep_button.focus_mode = Control.FOCUS_NONE
	_keep_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if knows_rules: UiTheme.make_primary(_keep_button)
	else: UiTheme.make_quiet(_keep_button, UiTheme.BLUE)
	_keep_button.pressed.connect(keep_playing)
	row.add_child(_keep_button)
	_menu_button = Button.new()
	_menu_button.name = "MainMenu"
	_menu_button.text = WORDS.main_menu
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_quiet(_menu_button, UiTheme.INK)
	_menu_button.pressed.connect(main_menu)
	row.add_child(_menu_button)

## Placed on layout changes only: the left column under the score pill, clear of the
## shot / speed pills on the right and far above the stick and HIT pad. The done card
## takes the full width for its two buttons.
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
	for b in [_skip, _keep_button, _menu_button, _rules_button]:
		UiTheme.use_pixel(b, HEADING_PX * s)
		b.custom_minimum_size = Vector2(0, ceilf(BUTTON_H * s))
	_skip.custom_minimum_size.x = ceilf(120 * s)
	_prompt.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_hint.add_theme_font_size_override("font_size", roundi(HINT_PX * s))
	_done_body.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	# Wrapping labels need their width up front, or their minimum height is one word per line.
	var inner: float = card_w - (16 + 12) * s
	for label in [_prompt, _hint, _done_body]: label.custom_minimum_size.x = inner
	_heading.custom_minimum_size.x = maxf(0.0, inner - _skip.custom_minimum_size.x - 8 * s) if _skip.visible else inner
	_card.position = Vector2(x, top).round()
	_card.custom_minimum_size = Vector2(card_w, 0)
	_fit()

func _fit() -> void:
	_card.reset_size()
	_card.size.x = _card.custom_minimum_size.x

## Text changes only (a step done, the moment changed, a tick ended); never per frame.
func _refresh() -> void:
	if _card == null: return
	var count := 0
	for step in STEPS: if done[step]: count += 1
	_heading.text = WORDS.done_heading if _done_box.visible else WORDS.heading % [mini(count + 1, STEPS.size()), STEPS.size()]
	var key := current_prompt_key()
	if _tick_left > 0.0:
		_prompt.text = _tick_text
		_prompt.add_theme_color_override("font_color", UiTheme.ACCENT)
		_hint.visible = false
	elif key != "":
		var words := prompt_words(key)
		_prompt.text = words[0]
		_prompt.add_theme_color_override("font_color", UiTheme.INK)
		_hint.text = words[1]
		_hint.visible = true
	_shown_key = key
	_fit()

## The prompt shown now: the next undone step that fits the moment ("" when all are done).
## Our serve coming up shows SERVE first; otherwise MOVE, TAP, HOLD, AIM, then SERVE.
## [prompt, hint] for a step: the move step names the stick's side (gameplay.left_handed).
func prompt_words(key: String) -> Array:
	var suffix := "_left_handed" if key == "move" and _left_handed() else ""
	return [WORDS[key + suffix], WORDS[key + "_hint" + suffix]]

## gameplay.left_handed (default off = today's words); read on refresh only, not per frame.
func _left_handed() -> bool:
	var settings: Node = get_node_or_null("/root/Settings")
	return settings != null and settings.has_method("get_value") and bool(settings.get_value("gameplay.left_handed", false))

func current_prompt_key() -> String:
	if _all_done(): return ""
	var waiting: bool = game != null and int(game.get("game_state")) == 0
	var my_serve: bool = game != null and game.has_method("human_may_serve") and game.human_may_serve()
	if waiting and my_serve and not done.serve: return "serve"
	for step in ["move", "tap", "hold", "aim"]:
		if not done[step]: return step
	return "serve" if waiting and my_serve else "serve_wait"

func _all_done() -> bool:
	for step in STEPS:
		if not done[step]: return false
	return true

# --- steps ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	process_ticks += 1
	if finished or game == null: return
	var pt := Time.get_ticks_usec()
	_clock += delta
	if _tick_left > 0.0:
		_tick_left -= delta
		if _tick_left <= 0.0: _refresh()
	if not done.move: _poll_move()
	if _tick_left <= 0.0 and _shown_key != current_prompt_key(): _refresh()   # the moment changed
	if _perf != null: _perf.record("proc.controls_lesson", Time.get_ticks_usec() - pt)

func _poll_move() -> void:
	if _human == null or not is_instance_valid(_human):
		_human = game.get("player_left")
		if _human == null: return
		_human_id = ActorIdentity.actor_id(_human)
	var p: Vector3 = _human.get_global_transform_interpolated().origin
	p.y = 0.0
	if not _move_has_from:
		_move_from = p
		_move_has_from = true
		return
	var stepped: float = p.distance_to(_move_from)
	var moving: bool = Input.get_vector("move_left", "move_right", "move_up", "move_down").length() >= MOVE_INPUT_MIN
	if moving and stepped <= MOVE_MAX_STEP_M: _move_walked += stepped
	_move_from = p
	if _move_walked >= MOVE_DISTANCE_M: complete("move")

func _on_shot_chosen(info: Dictionary) -> void:
	if finished: return
	if bool(info.get("serve", false)):
		complete("serve")
		return
	var flick: Vector2 = info.get("flick", Vector2.ZERO)
	var target: Vector3 = info.get("target", Vector3.ZERO)
	_pending = {"touch": bool(info.get("touch", false)), "at": _clock,
		"aimed": flick.length() >= HumanShotChoice.FLICK_DEADZONE or absf(target.x) >= AIM_TARGET_X_M}

func _on_paddle_hit(actor_id: int, _team_id: int, _court_side: int) -> void:
	if finished or _pending.is_empty(): return
	if _human_id < 0:
		_human = game.get("player_left")
		_human_id = ActorIdentity.actor_id(_human)
	if actor_id != _human_id: return
	var shot: Dictionary = _pending
	_pending = {}
	if _clock - float(shot.at) > CONTACT_WINDOW_S: return
	if bool(shot.aimed): complete("aim")
	complete("tap" if bool(shot.touch) else "hold")

## Marks a step done (once), shows its tick briefly, and opens the done card after the fifth.
func complete(step: String) -> void:
	if finished or not done.has(step) or done[step]: return
	done[step] = true
	_tick_text = WORDS["tick_" + step]
	_tick_left = TICK_SECONDS
	if _all_done():
		_finish("done")
		_coach_box.visible = false
		_skip.visible = false
		_done_box.visible = true
		_layout()
	_refresh()

# --- endings --------------------------------------------------------------------------

func skip() -> void:
	_finish("skipped")
	hide_coach()

func keep_playing() -> void:
	hide_coach()

## LEARN THE RULES: the coach goes, the rules lesson starts in this match (once).
func learn_rules() -> void:
	hide_coach()
	if is_instance_valid(rules_lesson) or game == null or not is_instance_valid(game): return
	rules_lesson = (load(RULES_LESSON_PATH) as GDScript).new()
	rules_lesson.name = "RulesLesson"
	game.add_child(rules_lesson)
	rules_lesson.setup(game)

func main_menu() -> void:
	hide_coach()
	var pause = get_node_or_null("/root/PauseController")
	if pause != null and pause.has_method("return_to_title"): pause.return_to_title()

func hide_coach() -> void:
	coach_hidden = true
	visible = false
	set_process(false)

## Sets lesson_done and logs the lesson event, once.
func _finish(result: String) -> void:
	if finished: return
	finished = true
	var steps := 0
	for step in STEPS: if done[step]: steps += 1
	PlayerProfile.set_value("lesson_done", true)
	PlayerProfile.append_play({"event": "lesson", "result": result, "steps": steps,
		"seconds": snappedf(float(Time.get_ticks_msec() - _started_msec) / 1000.0, 0.1)})

## A match that ends before the five steps hides the coach and logs nothing: the lesson
## is not done, so the menu can offer it again.
func _on_match_finished(_winner: int, _score: Array) -> void:
	if not finished: hide_coach()

## Screen rects for tests and the overlap check.
func coach_rect() -> Rect2: return _card.get_global_rect() if _card != null else Rect2()
func skip_rect() -> Rect2: return _skip.get_global_rect() if _skip != null else Rect2()
