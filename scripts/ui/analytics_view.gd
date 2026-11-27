extends CanvasLayer
## The play record in plain words (Settings > About > SEE): every line of analytics.jsonl, newest
## first, in a scroller, with Back docked at the bottom. Nothing ticks: it is built once and
## redrawn only on a resize.
## Close contract (as SettingsPanel's overlays): _on_close() calls the "on_close" meta once, then
## frees; ESC closes. Opened by scripts/ui/settings_panel.gd as its child.

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const Analytics = preload("res://scripts/save/analytics.gd")

## Every word this screen shows.
const WORDS := {
	"heading": "Play record",
	"intro": "Kept on this phone only. Newest first.",
	"empty": "Nothing kept yet.",
	"back": "Back",
	"day": "day %d",
	"events": {
		"session": "Opened the game",
		"match": "Played a game",
		"lesson": "Controls lesson",
		"rules_lesson": "Rules lesson",
		"heard_from": "Said where you heard of the game",
	},
	"modes": {"singles": "singles", "doubles": "doubles", "open_play": "open play", "practice": "practice", "tournament": "tournament"},
	"results": {"win": "won", "loss": "lost"},
	"ended": {"finished": "finished", "quit": "left early", "backgrounded": "app closed"},
	"minutes": "%.1f min",
	"steps": "%d steps",
	"seconds": "%d s",
	"answer": "answer: %s",
	"formats": {"eleven": "to 11", "sideout7": "side-out to 7", "rally7": "rally scoring to 7"},
}
const MAX_LINES := 200

var _closing := false
var _panel: Panel
var _content: VBoxContainer
var _heading: Label
var _intro: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _back_button: Button
var _line_labels: Array = []

func _ready() -> void:
	layer = 102
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	get_viewport().size_changed.connect(_fit)
	_fit()

## One line of the record in plain words.
static func describe(line: Dictionary) -> String:
	var parts: Array = []
	var event := str(line.get("event", ""))
	parts.append(str(WORDS.events.get(event, event)))
	if line.has("mode"): parts.append(str(WORDS.modes.get(str(line.mode), str(line.mode))))
	if line.has("result") and WORDS.results.has(str(line.result)): parts.append(WORDS.results[str(line.result)])
	if line.has("ended") and str(line.ended) != "finished": parts.append(str(WORDS.ended.get(str(line.ended), str(line.ended))))
	if line.has("format") and str(line.format) != "": parts.append(str(WORDS.formats.get(str(line.format), str(line.format))))
	if line.has("minutes"): parts.append(WORDS.minutes % float(line.minutes))
	if line.has("steps"): parts.append(WORDS.steps % int(line.steps))
	if line.has("seconds"): parts.append(WORDS.seconds % roundi(float(line.seconds)))
	if line.has("answer"): parts.append(WORDS.answer % str(line.answer))
	var when := str(line.get("date", "")).replace("T", " ").left(16)
	if line.has("day"): when += " · " + WORDS.day % int(line.day)
	return "%s\n%s" % [when, ", ".join(parts)]

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(UiTheme.BACKDROP, 0.96)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_panel = Panel.new()
	_panel.theme = UiTheme.create()
	_panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	UiTheme.crisp(_panel)
	add_child(_panel)
	_content = VBoxContainer.new()
	_panel.add_child(_content)
	_heading = Label.new()
	_heading.text = WORDS.heading
	_heading.add_theme_color_override("font_color", UiTheme.INK)
	_content.add_child(_heading)
	_intro = _label(UiTheme.MUTED)
	_intro.text = WORDS.intro
	_content.add_child(_intro)
	_scroll = ScrollContainer.new()
	_scroll.name = "RecordScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	var all: Array = Analytics.lines(MAX_LINES)
	all.reverse()
	for line: Dictionary in all:
		var l := _label(UiTheme.INK)
		l.text = describe(line)
		_list.add_child(l)
		_line_labels.append(l)
	if all.is_empty():
		var l := _label(UiTheme.MUTED)
		l.name = "EmptyNote"
		l.text = WORDS.empty
		_list.add_child(l)
		_line_labels.append(l)
	_back_button = Button.new()
	_back_button.name = "RecordBack"
	_back_button.text = WORDS.back
	UiTheme.make_quiet(_back_button, UiTheme.MUTED)
	_back_button.pressed.connect(_on_close)
	_content.add_child(_back_button)
	_back_button.grab_focus.call_deferred()

func _label(color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	return label

## Number of lines shown (tests).
func shown_count() -> int:
	return 0 if _list.has_node("EmptyNote") else _line_labels.size()

## Sizes in points of the narrowest iPhone (375 pt): one point is view width / 375 units.
func _fit() -> void:
	if _panel == null: return
	var view := get_viewport().get_visible_rect()
	var safe := Layout.safe_rect(get_viewport())
	var pt: float = view.size.x / 375.0 if Layout.is_portrait(view.size) else view.size.y / 375.0
	var margin: float = 12.0 * pt
	var width: float = minf(safe.size.x - 2.0 * margin, 420.0 * pt)
	_panel.position = Vector2(safe.get_center().x - width * 0.5, safe.position.y + margin)
	_panel.size = Vector2(width, safe.size.y - 2.0 * margin)
	var pad: float = 16.0 * pt
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.offset_left = pad
	_content.offset_top = pad
	_content.offset_right = -pad
	_content.offset_bottom = -pad
	_content.add_theme_constant_override("separation", roundi(12.0 * pt))
	_list.add_theme_constant_override("separation", roundi(10.0 * pt))
	UiTheme.use_pixel(_heading, 26.0 * pt)
	for label: Label in [_intro] + _line_labels:
		label.add_theme_font_size_override("font_size", roundi(16.0 * pt))
	UiTheme.use_pixel(_back_button, 15.0 * pt)
	_back_button.custom_minimum_size = Vector2(0, 52.0 * pt)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_close()
		get_viewport().set_input_as_handled()

func _on_close() -> void:
	if _closing: return
	_closing = true
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid(): cb.call()
	queue_free()
