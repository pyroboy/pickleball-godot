extends Node
## Trial, Practise and Watch for one shot (docs/GAME_INTERFACE_UPDATE.md Stage 4, Screens row 9:
## "Your character playing the shot at 1x or 1/4x ... Trial, or Practise"). game.gd adds this as
## "ShotTrial" when the title set the tree meta "shot_trial" = {"key", "mode", "speed"} and calls
## setup(game, request). It starts the shot's drill (ShotBook entry "trial", a practice_launcher.gd
## start_drill mode) without the practice picker, and owns a small coach card.
##
##   trial     Land ShotBook.TRIAL_LANDED of the shot in its drill, unlimited tries. On the last
##             one: ProgressService.record_event({"kind": "trial_passed", "shot": key}) once, and
##             the big rewards (the new shot) pop up full screen; small ones as toasts.
##   practise  The same drill and counter; nothing is recorded.
##   watch     The drill's exchange demo plays your seat (DINK and HANDS only: ShotBook "demo").
##             speed 0.25 = TimeScale.request_slowmo("shot_demo", 0.25), released on pause, on
##             leaving and when this node leaves the tree; asked for again on resume.
##
## Your stroke plays the shot: forced_style() is read by human_contact_controller.gd lock_options
## (raw "force_style", shot_motion_context.gd), which the demo's own swings also go through
## (practice_launcher.gd request_swing). Your shots are counted with ShotTracker.
## Leave (the card's button, or the pause menu's Main menu): the title, with tree meta
## "return_to_shot" = key so the title reopens the shot's detail.
## Signal-driven: no _process. Nothing ticks or redraws while paused. No class_name.

const ShotBook := preload("res://scripts/progress/shot_book.gd")
const ShotTracker := preload("res://scripts/progress/shot_tracker.gd")
const ShotStyle := preload("res://scripts/shot_style.gd")
const ProgressService := preload("res://scripts/progress/progress_service.gd")
const RewardToast := preload("res://scripts/ui/reward_toast.gd")
const RewardPopup := preload("res://scripts/ui/reward_popup.gd")
const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const Layout := preload("res://scripts/ui/mobile_layout.gd")
const ActorIdentity := preload("res://scripts/contact_actor_identity.gd")

## Every word the trial shows, in one place.
const WORDS := {
	"heading_trial": "TRIAL · %s",
	"heading_practise": "PRACTISE · %s",
	"heading_watch": "WATCH · %s",
	"count_trial": "Land %d %s: %d of %d",
	"count_free": "%s landed: %d",
	"hint_trial": "Unlimited tries. Every one you land counts.",
	"hint_practise": "Practice only: nothing is saved.",
	"hint_watch": "Your player plays the shot.",
	"hint_watch_slow": "Your player plays the shot at 1/4 speed.",
	"passed": "Trial passed: %s is in your Shot book",
	"no_drill": "This shot has no drill yet. It opens in your matches.",
	"leave": "LEAVE",
}

const MODES := ["trial", "practise", "watch"]
const SLOWMO_SOURCE := "shot_demo"
const SLOW_SPEED := 0.25
const LAYER := 55                  # as the controls lesson: above the HUD, below banners and the pause menu
## Sizes in canvas units at the 720-wide reference (scaled by Layout.scale_for).
const HEADING_PX := 27.0
const BODY_PX := 28.0              # 14.6 pt on a 375 pt phone
const HINT_PX := 27.0              # 14.1 pt
const BUTTON_H := 88.0             # 45.8 pt
const TOP_OFFSET := 158.0          # under the score pill and the serve pill (hud.gd portrait band)
const RIGHT_COLUMN := 232.0        # the shot / speed pills on the right

var game: Node
var key := ""
var mode := "practise"
var speed := 1.0
var drill := ""
var started := false
var leaving := false
var passed := false
var used := 0
var landed := 0
var record_count := 0              # trial_passed events recorded (at most 1)
var last_rewards: Array = []
var popups_open := false

var _tracker: RefCounted = ShotTracker.new()
var _you: Node
var _layer: CanvasLayer
var _card: PanelContainer
var _heading: Label
var _count: Label
var _hint: Label
var _leave: Button


func setup(owner_game: Node, request: Dictionary) -> void:
	game = owner_game
	key = ShotBook.entry_key(str(request.get("key", "")))
	var e: Dictionary = ShotBook.entry(key)
	drill = str(e.get("trial", ""))
	mode = str(request.get("mode", "practise")).to_lower()
	if not MODES.has(mode): mode = "practise"
	# A trial only for a shot that opens by trial; Watch only where the drill has a demo.
	if mode == "trial" and str(e.get("group", "")) != ShotBook.OPEN: mode = "practise"
	if mode == "watch" and not bool(e.get("demo", false)): mode = "practise"
	var requested_speed: float = float(request.get("speed", 1.0)) if (request.get("speed", 1.0) is float or request.get("speed", 1.0) is int) else 1.0
	speed = SLOW_SPEED if mode == "watch" and requested_speed < 0.99 else 1.0
	_build()
	_refresh()
	if drill == "": return
	var ball = game.get("ball")
	_you = game.get_human_actor() if game.has_method("get_human_actor") else null
	if _you == null: _you = game.get("player_left")
	if ball != null: _tracker.track(ball, ActorIdentity.actor_id(_you), int(_you.team_id) if _you != null else 0, _you)
	_tracker.shot_done.connect(_on_shot_done)
	if game.has_signal("human_timing_read"): game.human_timing_read.connect(_tracker.note_timing)
	var launcher = game.get("practice_launcher")
	if launcher != null:
		launcher.attempt_finished.connect(_on_attempt_finished)
		launcher.practice_stopped.connect(_on_practice_stopped)
	call_deferred("_begin_when_ready")


## The style your stroke plays while the trial runs: the shot's own key when it is a named style
## (shot_style.gd STYLES), else "" (the situation picks, as in a match).
func forced_style() -> String:
	if not started or leaving or not ShotStyle.exists(key): return ""
	return key


func coach_rect() -> Rect2: return _card.get_global_rect() if _card != null else Rect2()


## The match entry gate (loading pause) hands over first; then the drill starts.
func _begin_when_ready() -> void:
	if not is_inside_tree() or leaving: return
	var pause = get_node_or_null("/root/PauseController")
	var gate: Node = pause.entry_gate() if pause != null and pause.has_method("entry_gate") else null
	if is_instance_valid(gate) and gate.has_signal("completed"):
		# The gate releases from the physics frame's start (before the match ticks): start the drill
		# on the next idle frame, as the direct entry does, or its first feed breaks the contact
		# authority's ordered interval and the match holds (s4-home-wiring found it).
		gate.completed.connect(func(_report) -> void: get_tree().process_frame.connect(_begin, CONNECT_ONE_SHOT), CONNECT_ONE_SHOT)
		return
	_begin()


func _begin() -> void:
	if started or leaving or not is_inside_tree(): return
	var launcher = game.get("practice_launcher")
	if launcher == null: return
	started = true
	launcher.start_drill(drill, mode == "watch")
	_apply_speed()
	_refresh()


func _apply_speed() -> void:
	var ts = get_node_or_null("/root/TimeScale")
	if ts == null: return
	if started and not leaving and speed < 1.0 and not get_tree().paused: ts.request_slowmo(SLOWMO_SOURCE, speed)
	else: ts.release(SLOWMO_SOURCE)


func _release_speed() -> void:
	var ts = get_node_or_null("/root/TimeScale")
	if ts != null: ts.release(SLOWMO_SOURCE)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PAUSED: _release_speed()
		NOTIFICATION_UNPAUSED: _apply_speed()


func _exit_tree() -> void:
	_release_speed()
	_tracker.untrack()
	if key != "" and get_tree() != null: get_tree().set_meta("return_to_shot", key)


func _on_shot_done(raw: String, _perfect: bool, was_landed: bool) -> void:
	if ShotBook.entry_key(raw) != key: return
	used += 1
	if was_landed: landed += 1
	if mode == "trial" and not passed and landed >= ShotBook.TRIAL_LANDED: _pass()
	_refresh()


## A drill attempt ended: your shot still in the air settles. Won by you = landed; lost while your
## shot was pending = not landed, except a volley drill's ball that bounced in the other court
## unreturned (the drill calls any bounce a miss, but that miss was the other side's).
func _on_attempt_finished(winner: int, reason: String) -> void:
	var you_actor := ActorIdentity.actor_id(_you) if _you != null else -1
	var ending := {"winner": winner, "actor": -1, "ending": ""}
	if winner != 0: ending = {"winner": winner, "actor": you_actor, "ending": "UNFORCED_ERROR"}
	var ball = game.get("ball")
	if reason == "MISSED VOLLEY" and ball != null and int(ball.last_hit_by) == 0 \
			and ShotTracker.in_other_court(ball.global_position, -1.0):
		ending = {"winner": 0, "actor": -1, "ending": ""}
	_tracker.point_ended(ending)


func _on_practice_stopped() -> void:
	if not leaving: leave()


func _pass() -> void:
	passed = true
	if record_count > 0: return
	record_count += 1
	var res: Dictionary = ProgressService.record_event({"kind": "trial_passed", "shot": key})
	last_rewards = (res.get("rewards", []) as Array).duplicate(true)
	var split: Dictionary = RewardToast.split(last_rewards)
	if not (split.big as Array).is_empty():
		popups_open = true
		var pause = get_node_or_null("/root/PauseController")
		if pause != null: pause.hold_overlay(self)
		RewardPopup.queue(_layer, split.big, {"on_done": _on_popups_done.bind(split.small)})
	else:
		_show_toasts(split.small)


func _on_popups_done(small: Array) -> void:
	popups_open = false
	var pause = get_node_or_null("/root/PauseController")
	if pause != null and is_inside_tree(): pause.release_overlay(self)
	_show_toasts(small)


func _show_toasts(small: Array) -> void:
	if small.is_empty() or not is_inside_tree(): return
	RewardToast.show_rewards(game, small)


func leave() -> void:
	if leaving: return
	leaving = true
	_release_speed()
	var pause = get_node_or_null("/root/PauseController")
	if pause != null:
		pause.release_overlay(self)
		if pause.has_method("return_to_title"): pause.return_to_title()


static func plural(name: String) -> String:
	for end in ["S", "SH", "CH", "X"]:
		if name.ends_with(end): return name + "ES"
	return name + "S"


# --- the coach card -------------------------------------------------------------------

func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "ShotTrialCard"
	_layer.layer = LAYER
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS   # the reward pop-up on it works over its own pause
	add_child(_layer)
	_card = PanelContainer.new()
	_card.name = "Coach"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.theme = UiTheme.create()
	_layer.add_child(_card)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(box)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	_heading = Label.new()
	_heading.name = "Heading"
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.add_theme_color_override("font_color", UiTheme.ACCENT)
	top.add_child(_heading)
	_leave = Button.new()
	_leave.name = "Leave"
	_leave.text = WORDS.leave
	_leave.focus_mode = Control.FOCUS_NONE
	UiTheme.make_quiet(_leave, UiTheme.INK)
	_leave.pressed.connect(leave)
	top.add_child(_leave)
	_count = Label.new()
	_count.name = "Count"
	_count.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_count.add_theme_color_override("font_color", UiTheme.INK)
	box.add_child(_count)
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_color_override("font_color", UiTheme.MUTED)
	box.add_child(_hint)
	if not get_viewport().size_changed.is_connected(_layout): get_viewport().size_changed.connect(_layout)
	_layout()


## Placed on layout changes only: the left column under the score pill, clear of the shot /
## speed pills on the right and far above the stick and HIT pad.
func _layout() -> void:
	if _card == null: return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var safe: Rect2 = Layout.safe_rect(get_viewport())
	var s: float = Layout.scale_for(view) if Layout.is_portrait(view) else 1.0
	var x: float = safe.position.x + 16 * s
	var w: float = safe.size.x - 32 * s
	var card_w: float = maxf(w * 0.5, w - RIGHT_COLUMN * s)
	var style := UiTheme.panel_style()
	style.bg_color = Color(UiTheme.PANEL, 0.9)
	style.content_margin_left = 16 * s
	style.content_margin_right = 12 * s
	style.content_margin_top = 8 * s
	style.content_margin_bottom = 12 * s
	_card.add_theme_stylebox_override("panel", style)
	UiTheme.use_pixel(_heading, HEADING_PX * s)
	UiTheme.use_pixel(_leave, HEADING_PX * s)
	_leave.custom_minimum_size = Vector2(ceilf(120 * s), ceilf(BUTTON_H * s))
	_count.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_hint.add_theme_font_size_override("font_size", roundi(HINT_PX * s))
	var inner: float = card_w - (16 + 12) * s
	for label in [_count, _hint]: label.custom_minimum_size.x = inner
	_heading.custom_minimum_size.x = maxf(0.0, inner - _leave.custom_minimum_size.x - 8 * s)
	_card.position = Vector2(x, safe.position.y + TOP_OFFSET * s).round()
	_card.custom_minimum_size = Vector2(card_w, 0)
	_card.reset_size()
	_card.size.x = card_w


## Text changes only (a shot settled, the trial passed); never per frame.
func _refresh() -> void:
	if _card == null: return
	var name: String = str(ShotBook.entry(key).get("name", key)) if key != "" else ""
	_heading.text = WORDS["heading_" + mode] % name
	if drill == "":
		_count.text = WORDS.no_drill
		_hint.text = ""
	elif mode == "trial":
		_count.text = WORDS.passed % name if passed else WORDS.count_trial % [ShotBook.TRIAL_LANDED, plural(name), mini(landed, ShotBook.TRIAL_LANDED), ShotBook.TRIAL_LANDED]
		_hint.text = WORDS.hint_trial
	else:
		_count.text = WORDS.count_free % [plural(name), landed]
		_hint.text = (WORDS.hint_watch_slow if speed < 1.0 else WORDS.hint_watch) if mode == "watch" else WORDS.hint_practise
	_hint.visible = _hint.text != ""
	_card.reset_size()
	_card.size.x = _card.custom_minimum_size.x
