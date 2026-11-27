extends CanvasLayer
## First launch over the main menu (Stage 1 item 3, Stage 5 first match). Steps, each shown only
## while it is due, in this order:
##   question - where the player heard about the game (once)
##   lesson   - the lesson offer: "Start the lesson" (controls, then the rules), "I already play
##              pickleball" (controls only; profile "knows_rules" = true), "I know the controls"
##   name     - Name and look (scripts/ui/name_look.gd)
##   record   - the one-time play-record question (scripts/save/analytics.gd)
## A lesson closes the overlay and starts the match; back at the title the overlay opens again
## and goes straight to the steps still due (the title reopens it while should_show() is true).
## SettingsPanel close contract: the title puts it in `_overlay`; `_on_close()` (Back) calls the
## "on_close" meta, then frees. Back on the question = Skip (logged "skipped") and closes; Back on
## the lesson offer = no lesson, closes (today's meaning); Back on Name and look saves nothing and
## moves on (asked again next launch); Back on the record question = No thanks.
## "on_lesson" meta: called after closing when the player picks a lesson.

const Layout = preload("res://scripts/ui/mobile_layout.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const PlayerName = preload("res://scripts/progress/player_name.gd")
const Analytics = preload("res://scripts/save/analytics.gd")
const NameLook = preload("res://scripts/ui/name_look.gd")

## Every word this overlay shows, in one place. ANSWERS pairs each caption with its log key
## (PlayerProfile.HEARD_FROM). Name and look keeps its own words (name_look.gd WORDS).
const WORDS := {
	"question": "Where did you hear about Pixel Pickleball?",
	"skip": "Skip",
	"lesson_offer": "New here? Learn the controls in a short first match.",
	"lesson_start": "Start the lesson",
	"lesson_knows_rules": "I already play pickleball",
	"lesson_no": "I know the controls",
	"record_heading": "Keep a play record?",
	"record_body": "It stays on this phone and is sent only if you press Send report. See or delete it in Settings.",
	"record_yes": "Keep a record",
	"record_no": "No thanks",
}
const ANSWERS := [
	["A friend", "friend"],
	["A club or group chat", "club"],
	["A creator", "creator"],
	["A social video", "social"],
	["Other", "other"],
]
const KNOWS_RULES_KEY := "knows_rules"
## Portrait canvas units (720 wide; 1 pt = 1.92 units on a 375 pt phone).
const BUTTON_HEIGHT := 88.0
const BODY_PX := 28.0
const HEADING_PX := 27.0
const BUTTON_FONT_PX := 27.0

var _root: Control
var _panel: PanelContainer
var _box: VBoxContainer
var _heading: Label
var _buttons: Array[Button] = []
var _name_look: Control
var _step := ""          # "question", "lesson", "name" or "record"
var _closing := false
var _lesson_chosen := false
var _name_skipped := false
var _place_pending := false

## Something is due: the question, the lesson offer, the name, or the play-record question. Never
## when the profile cannot be saved (bench, or a tool script on the real user:// folder): the
## answer would be lost and asked again.
static func should_show() -> bool:
	if not PlayerProfile._writes_allowed(): return false
	return not PlayerProfile.heard_from_answered() or _lesson_offer_due() or not PlayerName.has_name() or not Analytics.asked()

static func _lesson_offer_due() -> bool:
	return not bool(PlayerProfile.get_value("lesson_done", false)) and not bool(PlayerProfile.get_value("lesson_offer_seen", false))

## The first step still due, or "" when none is.
func next_step() -> String:
	if not PlayerProfile.heard_from_answered(): return "question"
	if _lesson_offer_due(): return "lesson"
	if not PlayerName.has_name() and not _name_skipped: return "name"
	if not Analytics.asked(): return "record"
	return ""

func _ready() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_root = Control.new()
	_root.theme = UiTheme.create()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.crisp(_root)
	add_child(_root)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	_root.add_child(_panel)
	_panel.minimum_size_changed.connect(_queue_place)
	_box = VBoxContainer.new()
	_panel.add_child(_box)
	get_viewport().size_changed.connect(_fit)
	_advance()

## Shows the next due step, or closes when none is left.
func _advance() -> void:
	if _closing: return
	match next_step():
		"question": _show_question()
		"lesson": _show_lesson_offer()
		"name": _show_name_look()
		"record": _show_record()
		_: _close()

func _clear() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_buttons.clear()
	if is_instance_valid(_name_look):
		_name_look.queue_free()
		_name_look = null
	_panel.visible = true

func _show_question() -> void:
	_clear()
	_step = "question"
	_heading = _label(WORDS.question, true)
	for answer in ANSWERS:
		_add_button(answer[0], _answer.bind(answer[1]))
	var skip: = _add_button(WORDS.skip, _answer.bind("skipped"))
	UiTheme.make_quiet(skip, UiTheme.MUTED)
	_fit()
	_buttons[0].grab_focus()

func _show_lesson_offer() -> void:
	_clear()
	_step = "lesson"
	_heading = _label(WORDS.lesson_offer, false)
	var start: = _add_button(WORDS.lesson_start, _choose_lesson.bind(false))
	UiTheme.make_primary(start)
	var knows: = _add_button(WORDS.lesson_knows_rules, _choose_lesson.bind(true))
	UiTheme.make_quiet(knows, UiTheme.BLUE)
	var no: = _add_button(WORDS.lesson_no, _decline_lesson)
	UiTheme.make_quiet(no, UiTheme.BLUE)
	_fit()
	start.grab_focus()

func _show_name_look() -> void:
	_clear()
	_step = "name"
	_panel.visible = false
	_name_look = NameLook.new()
	_name_look.name = "NameLook"
	_name_look.finished.connect(_name_look_done)
	_root.add_child(_name_look)

func _show_record() -> void:
	_clear()
	_step = "record"
	_heading = _label(WORDS.record_heading, true)
	_label(WORDS.record_body, false)
	var yes: = _add_button(WORDS.record_yes, _answer_record.bind(true))
	UiTheme.make_primary(yes)
	var no: = _add_button(WORDS.record_no, _answer_record.bind(false))
	UiTheme.make_quiet(no, UiTheme.BLUE)
	_fit()
	no.grab_focus()   # default off: the quiet answer has the focus

func _label(text: String, pixel: bool) -> Label:
	var label: = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", UiTheme.INK)
	if pixel: label.add_theme_font_override("font", UiTheme.pixel_font())
	label.set_meta("pixel", pixel)
	_box.add_child(label)
	return label

func _add_button(caption: String, action: Callable) -> Button:
	var button: = Button.new()
	button.text = caption
	button.add_theme_font_override("font", UiTheme.pixel_font())
	button.pressed.connect(action)
	_box.add_child(button)
	_buttons.append(button)
	return button

func _answer(key: String) -> void:
	if _closing or _step != "question": return
	PlayerProfile.record_heard_from(key)
	_advance()

## knows_rules: "I already play pickleball" (controls only, the rules lesson stays a quiet choice).
func _choose_lesson(knows_rules: bool) -> void:
	if _closing or _step != "lesson": return
	PlayerProfile.set_value("lesson_offer_seen", true)
	if knows_rules: PlayerProfile.set_value(KNOWS_RULES_KEY, true)
	_lesson_chosen = true
	_close()

func _decline_lesson() -> void:
	if _closing or _step != "lesson": return
	PlayerProfile.set_value("lesson_offer_seen", true)
	_advance()

func _name_look_done(_saved: bool) -> void:
	if _closing or _step != "name": return
	_advance()

func _answer_record(on: bool) -> void:
	if _closing or _step != "record": return
	Analytics.set_opt_in(on)
	_advance()

## Back / close (PauseController): see the header for each step's meaning.
func _on_close() -> void:
	if _closing: return
	match _step:
		"question":
			if not PlayerProfile.heard_from_answered(): PlayerProfile.record_heard_from("skipped")
			_close()
		"lesson":
			if not _lesson_chosen: PlayerProfile.set_value("lesson_offer_seen", true)
			_close()
		"name":
			_name_skipped = true
			_advance()
		"record":
			_answer_record(false)
		_:
			_close()

func _close() -> void:
	if _closing: return
	_closing = true
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid(): cb.call()
	if _lesson_chosen and has_meta("on_lesson"):
		var lesson: Callable = get_meta("on_lesson")
		if lesson.is_valid(): lesson.call()
	queue_free()

func _fit() -> void:
	if _panel == null or not is_inside_tree(): return
	var view: = get_viewport().get_visible_rect().size
	var portrait: = Layout.is_portrait(view)
	var s: = Layout.scale_for(view) if portrait else clampf(view.y / maxf(1.0, get_window().size.y), 0.4, 2.0)
	var k: = 1.0 if portrait else 0.5
	var safe: = Layout.safe_rect(get_viewport())
	var width: = minf(safe.size.x - 48.0 * s, (640.0 if portrait else 1100.0) * s * k)
	_panel.custom_minimum_size.x = width
	var style: StyleBoxFlat = _panel.get_theme_stylebox("panel")
	style.set_content_margin_all(24.0 * s * k)
	_box.add_theme_constant_override("separation", roundi(14 * s * k))
	for child in _box.get_children():
		if child is Label:
			var pixel: bool = bool(child.get_meta("pixel", false))
			var size_px: int = UiTheme.pixel_size(HEADING_PX * s * k) if pixel else roundi(BODY_PX * s * k)
			child.add_theme_font_size_override("font_size", maxi(size_px, 14))
	for button in _buttons:
		button.custom_minimum_size.y = ceili(BUTTON_HEIGHT * s * k)
		button.add_theme_font_size_override("font_size", UiTheme.pixel_size(BUTTON_FONT_PX * s * k))

	_queue_place()

func _queue_place() -> void:
	if _place_pending or not is_inside_tree(): return
	_place_pending = true
	call_deferred("_place")

## Centre the panel in the safe area at its current minimum height (after wrapping settles).
func _place() -> void:
	_place_pending = false
	if _panel == null or not is_inside_tree(): return
	var safe: = Layout.safe_rect(get_viewport())
	_panel.size = Vector2(_panel.custom_minimum_size.x, 0.0)
	_panel.position = (safe.position + (safe.size - _panel.size) * 0.5).floor()
