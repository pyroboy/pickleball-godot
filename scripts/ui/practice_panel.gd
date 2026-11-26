extends CanvasLayer

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const MatchFormat = preload("res://scripts/match_format.gd")
const ProgressService = preload("res://scripts/progress/progress_service.gd")
const RewardToast = preload("res://scripts/ui/reward_toast.gd")
const RewardPopup = preload("res://scripts/ui/reward_popup.gd")
## The toast layer sits above this panel (110) so a private game's small rewards show over MATCH COMPLETE.
const REWARD_TOAST_LAYER := 111
var _game: Node
var _panel: PanelContainer
var _margin: MarginContainer
var _content: VBoxContainer
var _scroll: ScrollContainer
var _picker_open: = false
var _picker_generation: = 0
var _shown_result: = false
var _first_button: Button
## Engine.get_physics_frames() of the last match_finished (-1 before): MATCH COMPLETE shows
## ProgressService's rewards only for the outcome made on that frame (a private game's own).
var _finish_frame: = -1
## The rewards the last MATCH COMPLETE showed ([] when none were this game's).
var shown_rewards: Array = []
## The finish frame whose rewards were already shown: MATCH COMPLETE shows again after a
## pause, a focus loss or the drills picker, and must not queue the same rewards twice.
var _rewards_shown_for: = -1
## How many times rewards were actually queued (tests read it).
var reward_shows: = 0

func setup(game: Node) -> void :
	_game = game
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim: = ColorRect.new()
	dim.color = Color(0.015, 0.035, 0.05, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.theme = UiTheme.create()
	UiTheme.crisp(_panel)
	var style: = UiTheme.panel_style()
	for side in ["left", "top", "right", "bottom"]: style.set("content_margin_" + side, 0.0)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var margin: = MarginContainer.new()
	_margin = margin
	for side in ["left", "top", "right", "bottom"]: margin.add_theme_constant_override("margin_" + side, 20)
	_panel.add_child(margin)
	var scroll: = ScrollContainer.new()
	_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_content)
	get_viewport().size_changed.connect(_fit)
	if game.has_signal("match_finished"): game.match_finished.connect(_on_match_finished)
	hide()

func _on_match_finished(_winner: int, _score: Array) -> void:
	_finish_frame = Engine.get_physics_frames()

## Stage 4 rule 7 after a private game: big rewards full screen (on this panel, one after
## another), then the small ones as toasts. Only when ProgressService's last outcome is this
## game's (made on the finish frame); a practice or skipped game recorded nothing.
func _show_match_rewards() -> void:
	if _finish_frame >= 0 and _rewards_shown_for == _finish_frame: return   # once per finish
	shown_rewards = []
	if _finish_frame < 0 or ProgressService.last_frame != _finish_frame: return
	_rewards_shown_for = _finish_frame
	reward_shows += 1
	shown_rewards = (ProgressService.last_outcome.get("rewards", []) as Array).duplicate(true)
	var split: Dictionary = RewardToast.split(shown_rewards)
	if (split.big as Array).is_empty(): _show_reward_toasts(split.small)
	else: RewardPopup.queue(self, split.big, {"on_done": _show_reward_toasts.bind(split.small)})

func _show_reward_toasts(small: Array) -> void:
	if not is_inside_tree() or small.is_empty(): return
	var toast = RewardToast.show_rewards(self, small)
	if toast != null:
		toast.layer = REWARD_TOAST_LAYER
		toast.process_mode = Node.PROCESS_MODE_PAUSABLE   # this panel runs ALWAYS; the toast stops while paused

func _shot_trial_active() -> bool:
	return _game != null and _game.get_node_or_null("ShotTrial") != null

func _clear() -> void :
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_first_button = null

func _label(text: String, size: int, color: Color = UiTheme.INK, pixel: bool = false) -> void :
	var label: = Label.new()
	label.text = text
	label.set_meta("font_size", size)
	label.set_meta("pixel", pixel)
	if pixel: label.add_theme_font_override("font", UiTheme.pixel_font())
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	_content.add_child(label)

func _button(text: String, action: Callable) -> Button:
	var button: = Button.new()
	button.text = text
	button.clip_text = true
	button.custom_minimum_size.y = 48
	button.pressed.connect(action)
	_content.add_child(button)
	if _first_button == null: _first_button = button
	return button

func open_practice() -> void :
	if _picker_open or _game._tool_state_active() or _shot_trial_active(): return
	_game.mobile_controls.cancel_all()
	_game.input_handler.cancel_charge_input()
	var pause = get_node("/root/PauseController")
	pause.open()
	_picker_open = true
	_picker_generation += 1
	_shown_result = false
	_clear()
	_label("PRACTICE · NO SCORE", 15, UiTheme.ACCENT, true)
	_label("Find your rhythm", 27, UiTheme.INK, true)
	_label("Unscored practice. Exchange drills begin after the opening bounces. Your match score is kept. Pause to repeat, switch or return.", 16, UiTheme.MUTED)
	if _game.practice_launcher.is_wall():
		_button("Reset wall ball", _repeat)
		_button("Return to match", _return_to_match)
	_button("Wall Practice · solo rebound court", _start.bind("WALL"))
	for mode in ["SERVE", "DRIVE", "RETURN", "DINK", "HANDS"]:
		var caption: String = {"SERVE": "Serve placement", "DRIVE": "Baseline drive", "RETURN": "Serve return", "DINK": "Live crosscourt dinking", "HANDS": "Kitchen-line fast hands"}[mode]
		_button(caption, _start.bind(mode))
	_button("Watch crosscourt dink demo", _start_demo.bind("DINK"))
	_button("Watch fast-hands demo", _start_demo.bind("HANDS"))
	_button("Watch wide-dink recovery demo", _start_wide_demo)
	_button("Watch pop-up attack and reset demo", _start_attack_demo)
	if _game.practice_launcher.is_active:
		if _game.practice_launcher.drill_mode == "DINK":
			_button("Allow pop-up attacks: " + ("ON" if _game.practice_launcher.allow_attacks else "OFF"), _toggle_attacks)
			_button("Reverse diagonal and repeat", _reverse_diagonal)
		if not _game.practice_launcher.is_wall():
			_button("Repeat current drill", _repeat)
			_button("Return to match", _return_to_match)
	_button("Back", close_picker)
	show()
	_fit()
	_first_button.grab_focus()

func close_picker() -> void :
	if not _picker_open: return
	_picker_open = false
	_picker_generation += 1
	hide()
	var pause = get_node("/root/PauseController")
	if is_instance_valid(pause._menu): pause._menu._resume_button.grab_focus()

func _start(mode: String) -> void :
	if not _picker_open: return
	close_picker()
	_game.practice_launcher.start_drill(mode)
	get_node("/root/PauseController").close()

func _repeat() -> void :
	if not _picker_open: return
	close_picker()
	_game.practice_launcher.repeat_drill()
	get_node("/root/PauseController").close()

func _return_to_match() -> void :
	if not _picker_open: return
	close_picker()
	_game.practice_launcher.stop_practice()
	get_node("/root/PauseController").close()

func _rematch() -> void :
	if not _game.match_over: return
	_game.request_rematch()
	_shown_result = false
	hide()

func _process(_delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_perf_process(_delta)
	PerfMonitor.record("proc.practice_panel", Time.get_ticks_usec() - _pt)

func _perf_process(_delta: float) -> void:
	if _game == null or _picker_open: return
	# Open play: the OpenPlay node shows the court board instead of MATCH COMPLETE.
	var show_result: bool = _game.match_over and not get_tree().paused and not _game._tool_state_active() and _game.get("open_play_active") != true
	if show_result and not _shown_result:
		_clear()
		_label("MATCH COMPLETE", 15, UiTheme.ACCENT, true)
		var doubles: bool = _game.get("doubles_mode") == true
		_label(("Your team wins!" if doubles else "You win!") if _game.match_winner == 0 else ("The other team wins this one" if doubles else "AI wins this one"), 30, UiTheme.INK, true)
		_label("%d – %d" % [_game.score_left, _game.score_right], 40, UiTheme.GOLD, true)
		var fmt: int = int(_game.get("match_format_id")) if _game.get("match_format_id") != null else MatchFormat.CLASSIC
		_label("%s · %s, %s" % ["Doubles" if doubles else "Singles", MatchFormat.display_name(fmt), MatchFormat.WORDS.win_by_two], 16, UiTheme.MUTED)
		_button("Rematch", _rematch)
		_button("Practice drills", open_practice)
		_shown_result = true
		show()
		_fit()
		_first_button.grab_focus()
		_show_match_rewards()
	elif not show_result:
		_shown_result = false
		hide()

func _fit() -> void :
	if _panel == null: return
	var size: Vector2 = get_viewport().get_visible_rect().size
	var safe: Rect2 = Layout.safe_rect(get_viewport())
	var portrait: bool = Layout.is_portrait(size)
	# Landscape must size against window pixels, not the stretched portrait canvas.
	var scale: float = Layout.scale_for(size) if portrait else size.y / maxf(1.0, get_window().size.y)
	_scroll.follow_focus = not portrait
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS if portrait else Control.MOUSE_FILTER_STOP
	var desired_height: float = (1020.0 if _game.practice_launcher.is_active else 800.0) if _picker_open else 640.0
	if not portrait: desired_height = (640.0 if _game.practice_launcher.is_active else 500.0) if _picker_open else 360.0
	_panel.size = Vector2(minf((660.0 if portrait else 460.0) * scale, safe.size.x - 24.0 * scale), minf(desired_height * scale, safe.size.y - 32.0 * scale))
	_panel.position = safe.position + (safe.size - _panel.size) * 0.5
	for side in ["left", "top", "right", "bottom"]: _margin.add_theme_constant_override("margin_" + side, int(24 * scale))
	_content.add_theme_constant_override("separation", int(16 * scale))
	for widget in _content.get_children():
		if widget is Button:
			# Landscape drags bubble to the scroll viewport, which consumes them.
			widget.mouse_filter = Control.MOUSE_FILTER_STOP if portrait else Control.MOUSE_FILTER_PASS
			widget.custom_minimum_size.y = (96.0 if portrait else 48.0) * scale
			widget.add_theme_font_size_override("font_size", UiTheme.pixel_size(27 * scale) if portrait else UiTheme.pixel_size(18 * scale))
		elif widget is Label:
			var font_size: float = widget.get_meta("font_size", 16)
			var px: float = font_size * 1.35 * scale if portrait else maxf(16.0, font_size) * scale
			widget.add_theme_font_size_override("font_size", UiTheme.pixel_size(px) if widget.get_meta("pixel", false) else int(px))

func _input(event: InputEvent) -> void :
	if _picker_open and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_picker()
		get_viewport().set_input_as_handled()

func _start_demo(mode: String) -> void :
	if not _picker_open: return
	close_picker()
	_game.practice_launcher.start_drill(mode, true, 1, "WIDE" if mode == "DINK" else "STANDARD")
	get_node("/root/PauseController").close()

func _start_wide_demo() -> void :
	if not _picker_open: return
	close_picker()
	_game.practice_launcher.start_drill("DINK", true, 1, "WIDE")
	get_node("/root/PauseController").close()

func _toggle_attacks() -> void :
	if not _picker_open: return
	_game.practice_launcher.set_allow_attacks( not _game.practice_launcher.allow_attacks)
	# The pressed control must stay alive until its input dispatch completes.
	_refresh_attack_picker.call_deferred(_picker_generation)

func _refresh_attack_picker(generation: int) -> void:
	# A newer open/close session owns its own controls and focus. Rapid toggles
	# update the value immediately; only the first valid refresh rebuilds the UI.
	if not is_inside_tree() or is_queued_for_deletion() or not _picker_open or generation != _picker_generation: return
	close_picker()
	open_practice()

func _reverse_diagonal() -> void :
	if not _picker_open: return
	close_picker()
	_game.practice_launcher.diagonal *= -1
	_game.practice_launcher.repeat_drill()
	get_node("/root/PauseController").close()

func _start_attack_demo() -> void :
	if not _picker_open: return
	close_picker()
	_game.practice_launcher.start_drill("DINK", true, 1, "ATTACK")
	get_node("/root/PauseController").close()
