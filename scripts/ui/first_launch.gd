extends CanvasLayer
## First launch over the main menu (Stage 1 item 3, screen side): asks once where the player
## heard about the game, then offers the controls lesson once. SettingsPanel close contract:
## the title puts it in `_overlay`; `_on_close()` (Back) calls the "on_close" meta, then frees.
## Back on the question = Skip (logged "skipped"); Back on the lesson offer = "I know the controls".
## "on_lesson" meta: called after closing when the player picks Start the lesson.

const Layout = preload("res://scripts/ui/mobile_layout.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")

## Every word this overlay shows, in one place. ANSWERS pairs each caption with its log key
## (PlayerProfile.HEARD_FROM).
const WORDS := {
 "question": "Where did you hear about Pixel Pickleball?",
 "skip": "Skip",
 "lesson_offer": "New here? Learn the controls in a short first match.",
 "lesson_start": "Start the lesson",
 "lesson_no": "I know the controls",
}
const ANSWERS := [
 ["A friend", "friend"],
 ["A club or group chat", "club"],
 ["A creator", "creator"],
 ["A social video", "social"],
 ["Other", "other"],
]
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
var _step := ""          # "question" or "lesson"
var _closing := false
var _lesson_chosen := false
var _place_pending := false

## The question is due, or the lesson offer is. Never when the profile cannot be saved
## (bench, or a tool script on the real user:// folder): the answer would be lost and asked again.
static func should_show() -> bool:
 if not PlayerProfile._writes_allowed(): return false
 return not PlayerProfile.heard_from_answered() or _lesson_offer_due()

static func _lesson_offer_due() -> bool:
 return not bool(PlayerProfile.get_value("lesson_done", false)) and not bool(PlayerProfile.get_value("lesson_offer_seen", false))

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
 UiTheme.crisp(_root)
 add_child(_root)
 _panel = PanelContainer.new()
 _panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
 _root.add_child(_panel)
 _panel.minimum_size_changed.connect(_queue_place)
 _box = VBoxContainer.new()
 _panel.add_child(_box)
 get_viewport().size_changed.connect(_fit)
 if not PlayerProfile.heard_from_answered(): _show_question()
 else: _show_lesson_offer()

func _clear() -> void:
 for child in _box.get_children():
  _box.remove_child(child)
  child.queue_free()
 _buttons.clear()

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
 var start: = _add_button(WORDS.lesson_start, _choose_lesson)
 UiTheme.make_primary(start)
 var no: = _add_button(WORDS.lesson_no, _decline_lesson)
 UiTheme.make_quiet(no, UiTheme.BLUE)
 _fit()
 start.grab_focus()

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
 if _lesson_offer_due(): _show_lesson_offer()
 else: _on_close()

func _choose_lesson() -> void:
 if _closing: return
 PlayerProfile.set_value("lesson_offer_seen", true)
 _lesson_chosen = true
 _on_close()

func _decline_lesson() -> void:
 if _closing: return
 PlayerProfile.set_value("lesson_offer_seen", true)
 _on_close()

## Back / close: the question counts as Skip, the lesson offer as "I know the controls".
func _on_close() -> void:
 if _closing: return
 if _step == "question" and not PlayerProfile.heard_from_answered():
  PlayerProfile.record_heard_from("skipped")
 elif _step == "lesson" and not _lesson_chosen:
  PlayerProfile.set_value("lesson_offer_seen", true)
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
