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
const HomeCourt = preload("res://scripts/ui/home_court_scene.gd")
const Locker = preload("res://scripts/progress/locker.gd")
const BuildInfo = preload("res://scripts/build_info.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")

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
	"goal_first": "Your first game is one tap away.",
	"goal_unlock": "Level %d opens %s.",
	"goal_level": "Next: Level %d · %d / %d XP",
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
const RAIL_BUTTON_H := 120.0  # 62 pt
const RAIL_GAP := 24.0
const PLAY_H := 116.0         # 60 pt
const PLAY_FONT_PX := 45.0
const RAIL_FONT_PX := 27.0    # 14 pt
const BODY_PX := 28.0         # 14.6 pt
const GOAL_H := 64.0
const DOCK_PAD := 24.0
const SCRIM := Color(0.03, 0.05, 0.07, 0.86)   # the dark bands behind the top row and the dock

var top_bar: Control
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
var _goal: Label
var _play: Button
var _status: Label
var _sheet: PanelContainer
var _sheet_buttons: Array[Button] = []

func _ready() -> void:
	theme = UiTheme.create()
	UiTheme.crisp(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	court = HomeCourt.new()
	add_child(court)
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
	top_bar = TopBar.new()
	top_bar.name = "TopBar"
	top_bar.setup(TopBar.view_now(), {"show_settings": false, "looks_dot": true})
	top_bar.you_pressed.connect(func() -> void: profile_pressed.emit())
	add_child(top_bar)
	_settings = _button("Settings", WORDS.settings, func() -> void: settings_pressed.emit())
	UiTheme.make_quiet(_settings, UiTheme.BLUE)
	_court = _label("Court", WORDS.court, UiTheme.MUTED)
	_court.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_version = _label("Version", version_text(), UiTheme.MUTED)
	_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_locker = _button("Locker", WORDS.locker, func() -> void: locker_pressed.emit())
	_practice = _button("Practice", WORDS.practice, _open_practice)
	_board = _button("CourtBoard", WORDS.board, func() -> void: board_pressed.emit())
	_goal = _label("Goal", goal_text(TopBar.view_now()), UiTheme.GOLD)
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_play = _button("Play", WORDS.play, func() -> void: play_pressed.emit())
	UiTheme.make_primary(_play)
	_status = _label("Status", "", UiTheme.MUTED)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.visible = false
	_build_sheet()
	get_viewport().size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()
	_play.grab_focus()

## The tappable buttons (the title disables them while a match loads).
func buttons() -> Array[Button]:
	var out: Array[Button] = [_settings, _locker, _practice, _board, _play]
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
	if _goal != null: _goal.text = goal_text(TopBar.view_now())
	if court != null: court.rebuild_hero()

## The court and the hero run only while Home is on top (no screen over it, nothing loading).
func set_live(on: bool) -> void:
	if court != null: court.set_live(on)

## "v0.3.28 (177)", plus " beta" on beta builds (the old menu's version line).
static func version_text() -> String:
	return WORDS.version % BuildInfo.label() + (WORDS.beta_suffix if RuntimePolicy.beta_build else "")

## The one line above PLAY: first game, else the nearest Locker unlock, else the next Level.
static func goal_text(view: Dictionary) -> String:
	if int(view.get("games", 0)) <= 0: return WORDS.goal_first
	var level := int(view.get("level", 1))
	var best_at := 1 << 30
	var best_name := ""
	for slot: String in Locker.SLOTS:
		for it: Dictionary in Locker.items(slot, level):
			var at := int(it.opens_at)
			if not bool(it.open) and at > level and at < best_at:
				best_at = at
				best_name = str(it.name)
	if not best_name.is_empty(): return WORDS.goal_unlock % [best_at, best_name]
	return WORDS.goal_level % [level + 1, int(view.get("xp", 0)), int(view.get("xp_needed", 0))]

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
	_court.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_court.position = Vector2(right - 320.0 * s, top + SETTINGS_H * s + 4.0 * s)
	_set_label_size(_court, Vector2(320.0 * s, 40.0 * s))
	# Top left: the Profile card, up to the Settings button.
	var bar_h: float = top_bar.bar_height(s)
	top_bar.position = Vector2(left, top)
	top_bar.size = Vector2(maxf(0.0, _settings.position.x - 16.0 * s - left), bar_h)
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
	_goal.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_set_label_size(_goal, Vector2(right - left, GOAL_H * s))
	_goal.position = Vector2(left, _play.position.y - 12.0 * s - _goal.size.y)
	# Hero area between the top row and the goal line; rails at its sides.
	var hero_top := top_end
	var hero_bottom := _goal.position.y - 8.0 * s
	var hero_h := maxf(0.0, hero_bottom - hero_top)
	var rail_w := RAIL_W * s
	var bh := RAIL_BUTTON_H * s
	var rail_y := hero_top + maxf(0.0, (hero_h - (bh * 2.0 + RAIL_GAP * s)) * 0.5)
	for pair in [[_locker, left, 0], [_practice, left, 1], [_board, right - rail_w, 0]]:
		var b: Button = pair[0]
		b.position = Vector2(pair[1], rail_y + int(pair[2]) * (bh + RAIL_GAP * s))
		b.size = Vector2(rail_w, bh)
		b.add_theme_font_size_override("font_size", UiTheme.pixel_size(RAIL_FONT_PX * s))
	var stage_left := left + rail_w + 8.0 * s
	var stage_right := right - rail_w - 8.0 * s
	stage.position = Vector2(stage_left, hero_top)
	stage.size = Vector2(maxf(2.0, stage_right - stage_left), maxf(2.0, hero_h))
	court.frame(Rect2(stage.position, stage.size))
	_top_band = top_end + 24.0 * s
	_dock_band = _goal.position.y - 40.0 * s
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
