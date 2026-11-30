extends Control
## V2 Home lobby (docs/GAME_INTERFACE_PLAN_V2.md "Main menu and first session", docs/SCREEN_PLAN.md
## "Home lobby"): Profile card top left, Court and Settings top right, Locker and Practice on the
## left rail, Court Board on the right rail, your equipped player in the middle and one goal line
## above a full-width PLAY in the bottom dock. Fits 375 x 667 pt without scrolling.
## Behind it all, home_court_scene.gd: the real court with the hero standing on it, framed in the
## space between the rails (`stage`, an empty marker rect), idling. Dark bands behind the top row
## and the dock keep the words readable over the court.
## The title screen owns every route: this screen only emits what was tapped. Event-driven: no
## _process here; the title calls set_live() so the court stops while another screen is on top.
## Not yet (later V2 bricks): the Play chooser (PLAY starts Casual doubles today), Today (no screen
## yet, so no rail button), the guided first game, a court picker (one venue: a plain label).

signal play_pressed
signal profile_pressed
signal settings_pressed
signal locker_pressed
signal board_pressed
signal practice_choice(kind: String)   # "rally", "lesson", "shots"

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const TopBar = preload("res://scripts/ui/top_bar.gd")
const ProfileCard = preload("res://scripts/ui/home_profile_card.gd")
const HomeCourt = preload("res://scripts/ui/home_court_scene.gd")
const Locker = preload("res://scripts/progress/locker.gd")
const BuildInfo = preload("res://scripts/build_info.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const PixelIcons = preload("res://scripts/ui/pixel_icons.gd")
const Courts = preload("res://scripts/environment/courts.gd")

## Every word the screen shows, in one place.
const WORDS := {
	"play": "PLAY",
	"settings": "Settings",
	"court": "Barangay Court",
	"version": "v%s",            # BuildInfo.label(): version (build)
	"beta_suffix": " beta",
	"locker": "Locker",
	"practice": "Practice",
	"board": "Court\nBoard",
	"goal_first": "Your first game",
	"goal_first_sub": "Tap PLAY: Casual doubles, AI partner",
	"goal_unlock": "Next: %s",
	"goal_unlock_sub": "Opens at Level %d · %d / %d XP",
	"goal_level": "Next: Level %d",
	"goal_level_sub": "%d / %d XP",
	"practice_title": "PRACTICE",
	"practice_rally": "Practice rally",
	"practice_lesson": "Controls lesson",
	"practice_shots": "Shot Book",
	"close": "Close",
}

## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone).
const GUTTER := 32.0          # 16 pt
const TOP_PAD := 16.0
const SETTINGS_W := 200.0
const SETTINGS_H := 88.0      # 46 pt
const RAIL_W := 168.0
const RAIL_BUTTON_H := 148.0  # 77 pt: icon above a label of up to two lines
const RAIL_GAP := 24.0
const PLAY_H := 116.0         # 60 pt
const PLAY_FONT_PX := 45.0
const RAIL_FONT_PX := 27.0    # 14 pt
const BODY_PX := 28.0         # 14.6 pt
const GOAL_H := 128.0         # the next-goal card above PLAY
const ICON_PX := 48.0         # the 24 x 24 pixel icons at 2x (25 pt)
const TILE := Color(0.055, 0.149, 0.208, 0.94)   # #0e2635: rail tiles and the goal card
const TILE_EDGE := Color("507388")
const TILE_BEVEL := Color("355a6d")
const DOCK_PAD := 24.0
const SCRIM := Color(0.03, 0.05, 0.07, 0.86)   # the dark bands behind the top row and the dock

var top_bar: Control              # the Profile card (home_profile_card.gd)
var court: SubViewportContainer   # the court and the hero (home_court_scene.gd)
var stage: Control                # where the hero stands (an empty marker the camera frames)
var _scrim: Control              # the dark bands, drawn over the court and under the controls
var _top_band := 0.0
var _dock_band := 0.0
var _s := 1.0
var _settings: Button
var _court: Label
var _version: Label
var _locker: Button
var _practice: Button
var _board: Button
var _goal: Label                 # the goal card's title
var _goal_sub: Label
var _goal_icon: TextureRect
var _goal_card: Panel
var _xp_bar: ProgressBar
var _court_icon: TextureRect
var _play: Button
var _status: Label
var _sheet: PanelContainer
var _sheet_buttons: Array[Button] = []
## Peek (user, 2026-11-28: "hide the buttons to see better"): a tap on the court, off every
## button, hides all the controls and the dark bands so only the court and the hero show; the
## next tap anywhere brings them back.
var _peek_catcher: Control
var _peek_hidden: Array = []      # the controls peek hid (those that were showing)

func _ready() -> void:
	theme = UiTheme.create()
	UiTheme.crisp(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	court = HomeCourt.new()
	add_child(court)
	_peek_catcher = Control.new()   # under every control: a tap that reaches it missed them all
	_peek_catcher.name = "PeekCatcher"
	_peek_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_peek_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_peek_catcher.gui_input.connect(_on_peek_input)
	add_child(_peek_catcher)
	_scrim = Control.new()
	_scrim.name = "Scrim"
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.draw.connect(_draw_scrim)
	add_child(_scrim)
	stage = Control.new()
	stage.name = "HeroStage"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	top_bar = ProfileCard.new()
	top_bar.pressed.connect(func() -> void: profile_pressed.emit())
	add_child(top_bar)
	court.hero_look.connect(top_bar.set_look)   # the portrait shows the look the hero wears
	_settings = _button("Settings", WORDS.settings, func() -> void: settings_pressed.emit())
	_make_tile(_settings, "settings", false)
	_court_icon = _icon_rect("CourtIcon", "court", UiTheme.MUTED)
	_court = _label("Court", Courts.current_name(), UiTheme.MUTED)
	_court.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Tap the court name for the next venue (until the Courts picker ships); the backdrop follows.
	_court.mouse_filter = Control.MOUSE_FILTER_STOP
	_court.gui_input.connect(_on_court_input)
	Settings.settings_changed.connect(_on_setting_changed)
	_version = _label("Version", version_text(), UiTheme.MUTED)
	_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_locker = _button("Locker", WORDS.locker, func() -> void: locker_pressed.emit())
	_make_tile(_locker, "locker", true)
	_practice = _button("Practice", WORDS.practice, _open_practice)
	_make_tile(_practice, "practice", true)
	_board = _button("CourtBoard", WORDS.board, func() -> void: board_pressed.emit())
	_make_tile(_board, "board", true)
	_goal_card = Panel.new()
	_goal_card.name = "GoalCard"
	_goal_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_card.add_theme_stylebox_override("panel", _tile_style(false))
	add_child(_goal_card)
	_goal_icon = _icon_rect("GoalIcon", "play", UiTheme.GOLD)
	_goal = _label("Goal", "", UiTheme.GOLD)
	_goal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_goal_sub = _label("GoalSub", "", UiTheme.MUTED)
	_goal_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_xp_bar = ProgressBar.new()
	_xp_bar.name = "XpBar"
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("10212d")
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = UiTheme.GOLD
	_xp_bar.add_theme_stylebox_override("background", bar_bg)
	_xp_bar.add_theme_stylebox_override("fill", bar_fill)
	add_child(_xp_bar)
	_apply_goal(TopBar.view_now())
	_play = _button("Play", WORDS.play, func() -> void: play_pressed.emit())
	UiTheme.make_primary(_play)
	_play.icon = PixelIcons.texture("play")
	_play.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		_play.add_theme_color_override(state, UiTheme.PANEL)
	_status = _label("Status", "", UiTheme.MUTED)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.visible = false
	_build_sheet()
	get_viewport().size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()
	_play.grab_focus()

func is_peeking() -> bool:
	return not _peek_hidden.is_empty()

func set_peek(on: bool) -> void:
	if on == is_peeking(): return
	if on:
		if is_practice_open() or (_play != null and _play.disabled): return   # a sheet is up, or a match is loading
		for child in get_children():
			if child == court or child == _peek_catcher or not (child is CanvasItem) or not child.visible: continue
			child.visible = false
			_peek_hidden.append(child)
	else:
		for child in _peek_hidden:
			if is_instance_valid(child): child.visible = true
		_peek_hidden.clear()
		_fit()
		if _play != null: _play.grab_focus()

func _on_peek_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		set_peek(not is_peeking())
		_peek_catcher.accept_event()

## The tappable buttons (the title disables them while a match loads).
func buttons() -> Array[Button]:
	var out: Array[Button] = [top_bar, _settings, _locker, _practice, _board, _play]
	out.append_array(_sheet_buttons)
	return out

func play_button() -> Button:
	return _play

func settings_button() -> Button:
	return _settings

func board_button() -> Button:
	return _board

## Loading text under PLAY ("" hides it).
func set_status(text: String) -> void:
	if _status == null or _status.text == text: return
	_status.text = text
	_status.visible = not text.is_empty()
	_fit()

## After a game or an equip: the card, the goal line and the hero look again.
func refresh() -> void:
	if top_bar != null: top_bar.refresh()
	if _goal != null: _apply_goal(TopBar.view_now())
	if court != null: court.rebuild_hero()

## The court and the hero run only while Home is on top (no screen over it, nothing loading).
func set_live(on: bool) -> void:
	if court != null: court.set_live(on)

## "v0.3.28 (177)", plus " beta" on beta builds (the old menu's version line).
static func version_text() -> String:
	return WORDS.version % BuildInfo.label() + (WORDS.beta_suffix if RuntimePolicy.beta_build else "")

## The next-goal card: first game, else the nearest Locker unlock, else the next Level.
## {icon, title, sub, xp (0..1, -1 = no bar)}.
static func goal_view(view: Dictionary) -> Dictionary:
	if int(view.get("games", 0)) <= 0:
		return {"icon": "play", "title": WORDS.goal_first, "sub": WORDS.goal_first_sub, "xp": -1.0}
	var level := int(view.get("level", 1))
	var xp := int(view.get("xp", 0))
	var need := maxi(1, int(view.get("xp_needed", 1)))
	var ratio := clampf(float(xp) / float(need), 0.0, 1.0)
	var best_at := 1 << 30
	var best_name := ""
	var best_slot := ""
	for slot: String in Locker.SLOTS:
		for it: Dictionary in Locker.items(slot, level):
			var at := int(it.opens_at)
			if not bool(it.open) and at > level and at < best_at:
				best_at = at
				best_name = str(it.name)
				best_slot = slot
	if not best_name.is_empty():
		return {"icon": "paddle" if best_slot == "paddle" else "locker", "title": WORDS.goal_unlock % best_name,
			"sub": WORDS.goal_unlock_sub % [best_at, xp, need], "xp": ratio}
	return {"icon": "level", "title": WORDS.goal_level % (level + 1), "sub": WORDS.goal_level_sub % [xp, need], "xp": ratio}

## The card's title line (kept for callers that want one line).
static func goal_text(view: Dictionary) -> String:
	return str(goal_view(view).title)

func _apply_goal(view: Dictionary) -> void:
	var g := goal_view(view)
	_goal.text = str(g.title)
	_goal_sub.text = str(g.sub)
	_goal_icon.texture = PixelIcons.texture(str(g.icon))
	_xp_bar.visible = float(g.xp) >= 0.0
	_xp_bar.max_value = 1.0
	_xp_bar.step = 0.0
	_xp_bar.value = maxf(0.0, float(g.xp))

## Rail tile / utility button: dark beveled plate, a sky pixel icon (above the label on the rails,
## beside it on Settings), ink label.
func _make_tile(b: Button, icon: String, stacked: bool) -> void:
	b.icon = PixelIcons.texture(icon)
	b.expand_icon = false
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if stacked else HORIZONTAL_ALIGNMENT_LEFT
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP if stacked else VERTICAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_stylebox_override("normal", _tile_style(false))
	b.add_theme_stylebox_override("hover", _tile_style(false, true))
	b.add_theme_stylebox_override("pressed", _tile_style(true))
	b.add_theme_stylebox_override("hover_pressed", _tile_style(true))
	b.add_theme_stylebox_override("disabled", _tile_style(false))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, UiTheme.INK)
	b.add_theme_color_override("font_disabled_color", UiTheme.MUTED)
	for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(state, UiTheme.BLUE)
	b.add_theme_color_override("icon_disabled_color", UiTheme.MUTED)

func _tile_style(pressed: bool, hover: bool = false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = TILE.darkened(0.25) if pressed else (TILE.lightened(0.08) if hover else TILE)
	st.anti_aliasing = false
	st.border_color = TILE_EDGE
	st.border_width_left = 2
	st.border_width_right = 2
	st.border_width_top = 2
	st.border_width_bottom = 2
	UiTheme.cut_corners(st, 6)
	# the bevel: a darker, deeper lower edge that the face sinks into when pressed
	st.shadow_color = TILE_BEVEL
	st.shadow_size = 1
	st.shadow_offset = Vector2(0, 2 if pressed else 6)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 14 + (4 if pressed else 0)
	st.content_margin_bottom = 10
	return st

func _on_court_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:   # touches arrive as mouse
		_court.accept_event()
		Courts.cycle()   # settings_changed rebuilds the backdrop

func _on_setting_changed(key: String, _value: Variant) -> void:
	if key != Courts.SETTING: return
	_court.text = Courts.current_name()
	if court != null: court.rebuild_court()

func _icon_rect(node_name: String, icon: String, colour: Color) -> TextureRect:
	var r := TextureRect.new()
	r.name = node_name
	r.texture = PixelIcons.texture(icon)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.modulate = colour
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r

func _button(node_name: String, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = caption
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_override("font", UiTheme.pixel_font())
	b.pressed.connect(action)
	add_child(b)
	return b

func _label(node_name: String, text: String, colour: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	# One line each (goal, status, court): a wrapping Label keeps a stale minimum height from an
	# earlier narrow layout in the same frame, which pushed the dock up. Long text trims with "…".
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

## Practice: a small sheet over the dock (the full Practice screen is a later V2 brick).
func _build_sheet() -> void:
	_sheet = PanelContainer.new()
	_sheet.name = "PracticeSheet"
	_sheet.add_theme_stylebox_override("panel", UiTheme.panel_style())
	_sheet.visible = false
	add_child(_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_sheet.add_child(box)
	var title := Label.new()
	title.text = WORDS.practice_title
	title.add_theme_color_override("font_color", UiTheme.INK)
	UiTheme.use_pixel(title, RAIL_FONT_PX)
	box.add_child(title)
	for pair in [["rally", WORDS.practice_rally], ["lesson", WORDS.practice_lesson], ["shots", WORDS.practice_shots]]:
		var kind: String = pair[0]
		var b := Button.new()
		b.name = "Practice_" + kind
		b.text = pair[1]
		b.add_theme_font_override("font", UiTheme.pixel_font())
		b.pressed.connect(func() -> void:
			_close_practice()
			practice_choice.emit(kind))
		box.add_child(b)
		_sheet_buttons.append(b)
	var close := Button.new()
	close.name = "PracticeClose"
	close.text = WORDS.close
	close.add_theme_font_override("font", UiTheme.pixel_font())
	UiTheme.make_quiet(close, UiTheme.MUTED)
	close.pressed.connect(_close_practice)
	box.add_child(close)
	_sheet_buttons.append(close)

func _open_practice() -> void:
	_sheet.visible = true
	_fit()
	_sheet_buttons[0].grab_focus()

func _close_practice() -> void:
	_sheet.visible = false
	if is_instance_valid(_practice): _practice.grab_focus()

func is_practice_open() -> bool:
	return _sheet != null and _sheet.visible

## Back / swipe while the sheet is open closes the sheet (true = handled).
func handle_back() -> bool:
	if is_peeking():
		set_peek(false)
		return true
	if not is_practice_open(): return false
	_close_practice()
	return true

func _fit() -> void:
	if not is_inside_tree() or _play == null: return
	var vp := get_viewport().get_visible_rect().size
	var s := Layout.scale_for(vp) if Layout.is_portrait(vp) else vp.y / 1280.0
	var safe := Layout.safe_rect(get_viewport())
	var g := GUTTER * s
	var left := safe.position.x + g
	var right := safe.end.x - g
	var top := safe.position.y + TOP_PAD * s
	# Top right: Settings, the court label under it.
	_settings.position = Vector2(right - SETTINGS_W * s, top)
	_settings.size = Vector2(SETTINGS_W * s, SETTINGS_H * s)
	_settings.add_theme_font_size_override("font_size", UiTheme.pixel_size(RAIL_FONT_PX * s))
	_settings.add_theme_constant_override("icon_max_width", roundi(36.0 * s))
	_settings.add_theme_constant_override("h_separation", roundi(10.0 * s))
	_court.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_court.position = Vector2(right - 320.0 * s, top + SETTINGS_H * s + 10.0 * s)
	_set_label_size(_court, Vector2(320.0 * s, 40.0 * s))
	var court_w: float = _court.get_theme_font("font").get_string_size(_court.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _court.get_theme_font_size("font_size")).x
	_court_icon.size = Vector2(32.0 * s, 32.0 * s)
	_court_icon.position = Vector2(right - minf(court_w, 320.0 * s) - 40.0 * s, _court.position.y + 4.0 * s)
	# Top left: the Profile card, up to the Settings button.
	var bar_h: float = top_bar.bar_height(s)
	top_bar.position = Vector2(left, top)
	top_bar.size = Vector2(maxf(0.0, _settings.position.x - 16.0 * s - left), bar_h)
	top_bar.fit(s)
	_version.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_version.position = Vector2(right - 320.0 * s, _court.position.y + _court.size.y)
	_set_label_size(_version, Vector2(320.0 * s, 40.0 * s))
	var top_end := maxf(top + bar_h, _version.position.y + _version.size.y) + 16.0 * s
	# Bottom dock: status, PLAY, the goal line above it.
	var play_h := PLAY_H * s
	var dock_bottom := safe.end.y - DOCK_PAD * s
	_status.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_set_label_size(_status, Vector2(right - left, 40.0 * s))
	if _status.visible: dock_bottom -= _status.size.y + 8.0 * s
	_status.position = Vector2(left, dock_bottom + 8.0 * s)
	_play.position = Vector2(left, dock_bottom - play_h)
	_play.size = Vector2(right - left, play_h)
	_play.add_theme_font_size_override("font_size", UiTheme.pixel_size(PLAY_FONT_PX * s))
	_play.add_theme_constant_override("icon_max_width", roundi(ICON_PX * s))
	# The next-goal card: icon, title, sub line, XP bar.
	var card := Rect2(left, _play.position.y - 16.0 * s - GOAL_H * s, right - left, GOAL_H * s)
	_goal_card.position = card.position
	_goal_card.size = card.size
	var pad := 18.0 * s
	_goal_icon.size = Vector2(ICON_PX * s, ICON_PX * s)
	_goal_icon.position = Vector2(card.position.x + pad, card.position.y + (card.size.y - _goal_icon.size.y) * 0.5 - 4.0 * s)
	var text_x := _goal_icon.position.x + _goal_icon.size.x + pad
	var text_w := card.end.x - pad - text_x
	_goal.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_goal_sub.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_goal.position = Vector2(text_x, card.position.y + 12.0 * s)
	_set_label_size(_goal, Vector2(text_w, 40.0 * s))
	_goal_sub.position = Vector2(text_x, _goal.position.y + 40.0 * s)
	_set_label_size(_goal_sub, Vector2(text_w, 40.0 * s))
	_xp_bar.position = Vector2(text_x, card.end.y - 24.0 * s)
	_xp_bar.size = Vector2(text_w, 10.0 * s)
	# Hero area between the top row and the goal card; rails at its sides.
	var hero_top := top_end
	var hero_bottom := card.position.y - 8.0 * s
	var hero_h := maxf(0.0, hero_bottom - hero_top)
	var rail_w := RAIL_W * s
	var bh := RAIL_BUTTON_H * s
	var rail_y := hero_top + maxf(0.0, (hero_h - (bh * 2.0 + RAIL_GAP * s)) * 0.5)
	for pair in [[_locker, left, 0], [_practice, left, 1], [_board, right - rail_w, 0]]:
		var b: Button = pair[0]
		b.position = Vector2(pair[1], rail_y + int(pair[2]) * (bh + RAIL_GAP * s))
		b.size = Vector2(rail_w, bh)
		b.add_theme_font_size_override("font_size", UiTheme.pixel_size(RAIL_FONT_PX * s))
		b.add_theme_constant_override("icon_max_width", roundi(ICON_PX * s))
		b.add_theme_constant_override("h_separation", roundi(8.0 * s))
	var stage_left := left + rail_w + 8.0 * s
	var stage_right := right - rail_w - 8.0 * s
	stage.position = Vector2(stage_left, hero_top)
	stage.size = Vector2(maxf(2.0, stage_right - stage_left), maxf(2.0, hero_h))
	court.frame(Rect2(stage.position, stage.size))
	_top_band = top_end + 24.0 * s
	_dock_band = card.position.y - 40.0 * s
	_s = s
	_scrim.queue_redraw()
	# Practice sheet: above the dock, full width.
	if _sheet.visible:
		for b in _sheet_buttons:
			b.custom_minimum_size.y = 88.0 * s
			b.add_theme_font_size_override("font_size", UiTheme.pixel_size(RAIL_FONT_PX * s))
		_sheet.size = Vector2(right - left, 0.0)
		_sheet.reset_size()
		_sheet.size.x = right - left
		_sheet.position = Vector2(left, _play.position.y - 16.0 * s - _sheet.get_combined_minimum_size().y)

func _set_label_size(l: Label, want: Vector2) -> void:
	l.size = want

## Dark bands: solid behind the top row and the dock, fading to clear toward the hero.
func _draw_scrim() -> void:
	if _top_band <= 0.0: return
	var clear := Color(SCRIM, 0.0)
	var w := _scrim.size.x
	var top_solid := _top_band * 0.6
	_scrim.draw_rect(Rect2(0, 0, w, top_solid), SCRIM)
	_scrim.draw_polygon(PackedVector2Array([Vector2(0, top_solid), Vector2(w, top_solid), Vector2(w, _top_band), Vector2(0, _top_band)]),
		PackedColorArray([SCRIM, SCRIM, clear, clear]))
	var fade_end := _dock_band + 56.0 * _s
	_scrim.draw_polygon(PackedVector2Array([Vector2(0, _dock_band), Vector2(w, _dock_band), Vector2(w, fade_end), Vector2(0, fade_end)]),
		PackedColorArray([clear, clear, SCRIM, SCRIM]))
	_scrim.draw_rect(Rect2(0, fade_end, w, _scrim.size.y - fade_end), SCRIM)
