extends Control
## The top bar (docs/GAME_INTERFACE_UPDATE.md "Screen map"): the player card on the left (You,
## the rating in its compact form, Level n with a thin bar) as ONE button that opens You, and a
## quiet Settings button on the right. A reusable part: the Beta 1 menu and the court board place
## it (s3-home). No class_name: preload by path. Event-driven: no _process.
##
## Owner contract:
##   var bar := TopBar.new()
##   bar.setup(TopBar.view_now(), {"show_settings": true})
##   bar.you_pressed.connect(...); bar.settings_pressed.connect(...)
##   parent.add_child(bar)            # works inside a VBoxContainer: it sets its minimum height
##   bar.refresh()                    # re-reads the saved progress after a game
## Its height is bar_height(scale) (HEIGHT canvas units times the screen scale,
## CourtBoard.scale_of(viewport size)). It never places itself: the owner gives it its width.
## Stage 4 (s4-court-board): a red badge (red_dot.gd) on the player card while new shots or new
## badges wait on You (ProgressService.new_items), plus new Locker looks with option
## {"looks_dot": true} (owners without a Locker tab); the card's frame is your Locker colour.

signal you_pressed
signal settings_pressed

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const PlayerProfile := preload("res://scripts/player_profile.gd")
const ProgressBook := preload("res://scripts/progress/progress_book.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")
const ProgressService := preload("res://scripts/progress/progress_service.gd")
const Locker := preload("res://scripts/progress/locker.gd")
const RedDot := preload("res://scripts/ui/red_dot.gd")
const PlayerName := preload("res://scripts/progress/player_name.gd")

## Every word the bar shows, in one place (the rating's words come from rating_brand.gd).
const WORDS := {
	"you": "You",
	"level": "Level %d",
	"settings": "Settings",
}

## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone): the card is 112 units
## (58 pt) tall, the Settings button 88 (46 pt); body text 28 (14.6 pt).
const HEIGHT := 112.0
const SETTINGS_HEIGHT := 88.0
const SETTINGS_FONT_PX := 27.0
const YOU_PX := 27.0
const NAME_PX := 27.0
const BODY_PX := 28.0
const LEVEL_BAR_PX := 8.0
const LEVEL_BAR_WIDTH := 120.0
const GAP_PX := 16.0

var view: Dictionary = {}
var options: Dictionary = {}
var _row: HBoxContainer
var _card: Button
var _settings: Button
var _you: Label
var _name: Label
var _value: Label
var _provisional: Label
var _level: Label
var _level_bar: ProgressBar
var _scale := 1.0
var _fit_pending := false


## view = ProgressBook.view(progress); options.show_settings (default true), options.looks_dot
## (default false: new Locker looks also light the card's badge).
func setup(progress_view: Dictionary, opts := {}) -> void:
	view = progress_view.duplicate(true)
	options = opts.duplicate(true)
	if _row != null: _apply_view()


## What the bar shows now: the saved progress (an empty progress gives the empty view).
static func view_now() -> Dictionary:
	var progress: Dictionary = PlayerProfile.get_progress()
	return ProgressBook.view(ProgressBook.empty() if progress.is_empty() else progress)


## Re-reads the saved progress (after a game, or when the bar is shown again).
func refresh() -> void:
	view = view_now()
	if _row != null: _apply_view()


func bar_height(scale: float) -> float:
	return ceilf(HEIGHT * maxf(0.4, scale))


func _ready() -> void:
	theme = UiTheme.create()
	UiTheme.crisp(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if view.is_empty(): view = view_now()
	_row = HBoxContainer.new()
	_row.name = "Row"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_row)
	_build_card()
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_child(spacer)
	_settings = Button.new()
	_settings.name = "Settings"
	_settings.text = WORDS.settings
	_settings.add_theme_font_override("font", UiTheme.pixel_font())
	_settings.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.make_quiet(_settings, UiTheme.BLUE)
	_settings.pressed.connect(func() -> void: settings_pressed.emit())
	_row.add_child(_settings)
	get_viewport().size_changed.connect(_queue_fit)
	_apply_view()


## The player card: one button; its labels pass every touch to it.
func _build_card() -> void:
	_card = Button.new()
	_card.name = "PlayerCard"
	_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_card.size_flags_vertical = Control.SIZE_FILL
	_card.pressed.connect(func() -> void: you_pressed.emit())
	_row.add_child(_card)
	# The card's padding: a MarginContainer filling the button, whose minimum width the button
	# takes (a Button does not size itself from its children).
	var pad := MarginContainer.new()
	pad.name = "Pad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.minimum_size_changed.connect(_fit_card)
	_card.add_child(pad)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(box)
	# Line 1: You, Level n and its thin bar. Line 2: the rating's compact look (its name in gold
	# pixel letters, as on rating_badge, then the value or Unrated, then the provisional mark).
	var top := HBoxContainer.new()
	top.name = "Top"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	_you = _label("You", PlayerName.shown(WORDS.you), UiTheme.ACCENT)   # your name once saved (Stage 5)
	_you.set_meta("pixel_px", YOU_PX)
	UiTheme.use_pixel(_you, YOU_PX)
	top.add_child(_you)
	_level = _label("Level", "", UiTheme.INK)
	top.add_child(_level)
	_level_bar = ProgressBar.new()
	_level_bar.name = "LevelBar"
	_level_bar.show_percentage = false
	_level_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_level_bar)
	var bottom := HBoxContainer.new()
	bottom.name = "Bottom"
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bottom)
	_name = _label("RatingName", Brand.NAME, UiTheme.GOLD)
	_name.set_meta("pixel_px", NAME_PX)
	_name.set_meta("brand", true)
	UiTheme.use_pixel(_name, NAME_PX)
	bottom.add_child(_name)
	_value = _label("RatingValue", "", UiTheme.INK)
	bottom.add_child(_value)
	_provisional = _label("Provisional", Brand.PROVISIONAL, UiTheme.BLUE)
	bottom.add_child(_provisional)


func _label(node_name: String, text: String, colour: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color", colour)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _apply_view() -> void:
	_you.text = PlayerName.shown(WORDS.you)
	var unrated := bool(view.get("unrated", true))
	_value.text = Brand.UNRATED if unrated else str(view.get("rating_text", Brand.value_text(float(view.get("rating", 0.0)))))
	_provisional.visible = not unrated and bool(view.get("provisional", false))
	_level.text = WORDS.level % int(view.get("level", 1))
	_level_bar.max_value = maxf(1.0, float(view.get("xp_needed", 1)))
	_level_bar.value = clampf(float(view.get("xp", 0)), 0.0, _level_bar.max_value)
	_settings.visible = bool(options.get("show_settings", true))
	_apply_frame()
	RedDot.attach(_card, dot_count())
	_queue_fit()


## What the card's badge counts: new shots and new badges, and new looks with options.looks_dot.
func dot_count() -> int:
	var n := ProgressService.new_items("shots").size() + ProgressService.new_items("badges").size()
	if bool(options.get("looks_dot", false)): n += Locker.new_looks(int(view.get("level", 1))).size()
	return n


## The card's frame in your Locker colour (the plate and its bevel keep their sizes).
func _apply_frame() -> void:
	var frame := Locker.colour()
	for pair in [["normal", UiTheme.SURFACE, false], ["hover", UiTheme.SURFACE_HOVER, false],
			["pressed", UiTheme.SURFACE_PRESSED, true], ["hover_pressed", UiTheme.SURFACE_PRESSED, true]]:
		var style := UiTheme.button_style(pair[1], pair[2])
		style.border_color = frame
		style.border_width_left = 2
		style.border_width_right = 2
		style.border_width_top = 2
		_card.add_theme_stylebox_override(pair[0], style)


func _queue_fit() -> void:
	if _fit_pending or not is_inside_tree(): return
	_fit_pending = true
	call_deferred("_fit")


func _fit() -> void:
	_fit_pending = false
	if _row == null or not is_inside_tree(): return
	_scale = CourtBoard.scale_of(get_viewport().get_visible_rect().size)
	var s := _scale
	custom_minimum_size.y = bar_height(s)
	_row.add_theme_constant_override("separation", roundi(GAP_PX * s))
	for l: Label in [_value, _provisional, _level]:
		l.add_theme_font_size_override("font_size", maxi(14, roundi(BODY_PX * s)))
	for l: Label in [_you, _name]:
		l.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(l.get_meta("pixel_px")) * s))
	for box: HBoxContainer in [_you.get_parent(), _name.get_parent()]:
		box.add_theme_constant_override("separation", roundi(10.0 * s))
	var pad := _card.get_node("Pad") as MarginContainer
	(pad.get_node("Box") as VBoxContainer).add_theme_constant_override("separation", roundi(4.0 * s))
	for side in ["margin_left", "margin_right"]:
		pad.add_theme_constant_override(side, roundi(18.0 * s))
	_level_bar.custom_minimum_size = Vector2(roundf(LEVEL_BAR_WIDTH * s), maxf(4.0, roundf(LEVEL_BAR_PX * s)))
	_card.custom_minimum_size.y = bar_height(s)
	_settings.custom_minimum_size.y = ceilf(SETTINGS_HEIGHT * s)
	_settings.add_theme_font_size_override("font_size", UiTheme.pixel_size(SETTINGS_FONT_PX * s))
	_fit_card()


func _fit_card() -> void:
	var pad := _card.get_node("Pad") as MarginContainer
	_card.custom_minimum_size.x = ceilf(pad.get_combined_minimum_size().x)
	# The bar's own minimum width is its row's, so a container never squeezes it below that.
	custom_minimum_size.x = ceilf(_row.get_combined_minimum_size().x)
