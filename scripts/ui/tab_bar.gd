extends Control
## The tab bar (docs/GAME_INTERFACE_UPDATE.md Stage 4: "The tab bar appears: Play · You · Locker").
## Three equal targets. The selected tab is a filled plate AND its caption is marked (an underline
## bar under the word, the word in INK), the others are quiet (no plate, muted word), so the
## colour never carries the selection alone. Red badges per tab through red_dot.gd.
## A component only: where it shows is the owner's call (s4-court-board, s4-home-wiring).
## No class_name: preload by path. Event-driven: no _process; it lays its tabs out on `resized`.
##
## Owner contract:
##   const GameTabBar := preload("res://scripts/ui/tab_bar.gd")   # not "TabBar": a native class
##   var tabs := GameTabBar.new()
##   tabs.setup("play", {"locker": 1})        # selected tab, dots (tab id -> count)
##   tabs.tab_pressed.connect(func(id): ...)
##   parent.add_child(tabs)                   # in a VBoxContainer it sets its own minimum height
##   tabs.set_dots({"you": 0, "locker": 2})   # 0 clears a dot
## Height: bar_height(scale) (HEIGHT canvas units times CourtBoard.scale_of(viewport size)); the
## owner gives it its width and adds the bottom safe inset below it.

signal tab_pressed(id: String)

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const RedDot := preload("res://scripts/ui/red_dot.gd")

const TABS := ["play", "you", "locker"]

## Every word the bar shows, in one place.
const WORDS := {
	"play": "Play",
	"you": "You",
	"locker": "Locker",
}

## Canvas units at 720 wide (85 units = 44 pt, 27 units = 14 pt on a 375 pt phone).
const HEIGHT := 112.0             # 58 pt, the top bar's height
const CAPTION_PX := 27.0
## Room above the caption for a red badge at full size ("NEW" at 14 pt never covers the word).
const DOT_BAND := 46.0
const MARK_HEIGHT := 6.0
const MARK_GAP := 6.0
const GAP := 8.0
const PLATE_INSET := 4.0

var selected := "play"
var dots: Dictionary = {}
var _buttons: Dictionary = {}     # id -> Button
var _marks: Dictionary = {}       # id -> ColorRect (the underline bar)
var _scale := 1.0


func setup(selected_id: String, dots_in := {}) -> void:
	selected = selected_id if selected_id in TABS else TABS[0]
	dots = dots_in.duplicate()
	if is_inside_tree(): _refresh()


func set_dots(dots_in: Dictionary) -> void:
	dots.merge(dots_in, true)
	_apply_dots()


func set_selected(id: String) -> void:
	if id in TABS:
		selected = id
		_refresh()


func bar_height(scale: float) -> float:
	return ceilf(HEIGHT * maxf(0.4, scale))


func tab_button(id: String) -> Button:
	return _buttons.get(id, null)


func _ready() -> void:
	theme = UiTheme.create()
	UiTheme.crisp(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id in TABS:
		var b := Button.new()
		b.name = id.capitalize()
		b.text = WORDS[id]
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_override("font", UiTheme.pixel_font())
		b.pressed.connect(_on_tab.bind(id))
		add_child(b)
		_buttons[id] = b
		var mark := ColorRect.new()
		mark.name = "Mark"
		mark.color = UiTheme.ACCENT
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(mark)
		_marks[id] = mark
	resized.connect(_layout)
	get_viewport().size_changed.connect(_refresh)
	_refresh()


func _on_tab(id: String) -> void:
	tab_pressed.emit(id)


func _refresh() -> void:
	if not is_inside_tree() or _buttons.is_empty(): return
	_scale = CourtBoard.scale_of(get_viewport().get_visible_rect().size)
	custom_minimum_size.y = bar_height(_scale)
	for id in TABS:
		var b: Button = _buttons[id]
		var on: bool = id == selected
		b.set_meta("selected", on)
		b.add_theme_font_size_override("font_size", UiTheme.pixel_size(CAPTION_PX * _scale))
		if on:
			for state in ["normal", "hover", "focus"]:
				b.add_theme_stylebox_override(state, _plate(UiTheme.SURFACE_HOVER, false))
			b.add_theme_stylebox_override("pressed", _plate(UiTheme.SURFACE_HOVER, true))
			b.add_theme_stylebox_override("hover_pressed", _plate(UiTheme.SURFACE_HOVER, true))
		else:
			b.add_theme_stylebox_override("normal", _plate(Color(UiTheme.SURFACE, 0.0), false))
			b.add_theme_stylebox_override("hover", _plate(Color(UiTheme.SURFACE, 0.35), false))
			b.add_theme_stylebox_override("focus", _plate(Color(UiTheme.SURFACE, 0.0), false))
			b.add_theme_stylebox_override("pressed", _plate(UiTheme.SURFACE_PRESSED, true))
			b.add_theme_stylebox_override("hover_pressed", _plate(UiTheme.SURFACE_PRESSED, true))
		var ink: Color = UiTheme.INK if on else UiTheme.MUTED
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, ink)
		(_marks[id] as ColorRect).visible = on
	_layout()
	_apply_dots()


## The tab's plate: filled (selected) or see-through (quiet), cut corners, no bevel lip.
func _plate(colour: Color, pressed: bool) -> StyleBoxFlat:
	var style := UiTheme.button_style(colour, pressed)
	style.shadow_size = 0
	style.border_width_bottom = 0 if colour.a < 0.5 else maxi(2, roundi(3.0 * _scale))
	style.content_margin_left = roundf(8.0 * _scale)
	style.content_margin_right = roundf(8.0 * _scale)
	style.content_margin_top = roundf(DOT_BAND * _scale)
	style.content_margin_bottom = roundf((6.0 + MARK_HEIGHT + MARK_GAP) * _scale)
	style.expand_margin_top = 0
	return style


func _layout() -> void:
	if _buttons.is_empty(): return
	var gap := roundf(GAP * _scale)
	var inset := roundf(PLATE_INSET * _scale)
	var w := floorf((size.x - gap * float(TABS.size() - 1)) / float(TABS.size()))
	var h := maxf(size.y, bar_height(_scale))
	for i in TABS.size():
		var b: Button = _buttons[TABS[i]]
		b.position = Vector2(float(i) * (w + gap), 0.0)
		b.size = Vector2(w, h)
		var mark: ColorRect = _marks[TABS[i]]
		var cap := RedDot.caption_rect(b)
		var mark_w := maxf(cap.size.x, roundf(48.0 * _scale))
		var mark_h := maxf(3.0, roundf(MARK_HEIGHT * _scale))
		mark.size = Vector2(mark_w, mark_h)
		mark.position = Vector2(floorf((w - mark_w) * 0.5), floorf(minf(cap.end.y + MARK_GAP * _scale, h - mark_h - inset)))


func _apply_dots() -> void:
	for id in TABS:
		if not _buttons.has(id): continue
		var n := int(dots.get(id, 0))
		if n > 0: RedDot.attach(_buttons[id], n)
		else: RedDot.clear(_buttons[id])
