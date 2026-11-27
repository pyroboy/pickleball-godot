extends Control
## The result card (docs/GAME_INTERFACE_UPDATE.md Stage 3): one full-screen picture made for a
## screenshot. The logo, the result word and the score, your team against theirs by name, the
## date, the RATED tag when the game counted, and the rating badge only once placement is done
## (before that, nothing about the rating). No buttons on the picture: a tap anywhere closes it
## (signal `closed`), and a one-line hint fades after HINT_S (a tween bound to this node, so it
## waits while the tree is paused). The picture is a 9:16 frame inside the safe area. No plugin,
## no _process. setup(info) takes the result screen's info (result_screen.gd info_for).
## Stage 4 (s4-cup-screens): the frame is drawn in your Locker colour (Locker.colour()); the result
## word keeps lime / coral. A finished cup adds its medal line ("Court 1 Cup · Gold medal").

signal closed

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const RatingBadge = preload("res://scripts/ui/rating_badge.gd")
const ResultScreen = preload("res://scripts/ui/result_screen.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const Locker = preload("res://scripts/progress/locker.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")
const LOGO := "res://assets/branding/title-logo.png"

## Every word the card shows, in one place.
const WORDS := {
	"won": "WON",
	"lost": "LOST",
	"score": "%d-%d",
	"you": "You",
	"pair": "%s & %s",
	"vs": "vs",
	"hint": "Take a screenshot · tap to close",
	"medal_line": "%s · %s medal",
	"medals": {"gold": "Gold", "silver": "Silver", "bronze": "Bronze"},
}

const HINT_S := 2.0
const HINT_FADE_S := 0.5
## Canvas units at 720 wide.
const LOGO_PX := 220.0
const WORD_PX := 63.0
const SCORE_PX := 108.0
const TEAM_PX := 36.0
const BODY_PX := 30.0
const FRAME_RATIO := 9.0 / 16.0

var info: Dictionary = {}
var _frame: PanelContainer
var _box: VBoxContainer
var _logo: TextureRect
var _badge_holder: VBoxContainer
var _hint: Label
var _fit_pending := false
var _settled := false


func setup(result: Dictionary) -> void:
	info = result.duplicate(true)


## The badge shows only once placement is done (an outcome that is not unrated).
static func shows_rating(result: Dictionary) -> bool:
	var outcome: Dictionary = result.get("outcome", {})
	return not outcome.is_empty() and not bool(outcome.get("unrated", true))


## "Court 1 Cup · Gold medal" for a finished cup; "" otherwise.
static func medal_text(cup: Variant) -> String:
	if not cup is Dictionary or str(cup.get("medal", "")) == "": return ""
	var m := str(cup.medal)
	return WORDS.medal_line % [str(Tournament.WORDS.cup), str(WORDS.medals.get(m, m))]


func _ready() -> void:
	theme = UiTheme.create()
	UiTheme.crisp(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = UiTheme.BACKDROP
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var won := bool(info.get("won", false))
	var colour: Color = UiTheme.ACCENT if won else UiTheme.RED
	_frame = PanelContainer.new()
	_frame.name = "Picture"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UiTheme.panel_style()
	style.border_color = Locker.colour()
	style.set_border_width_all(6)
	_frame.add_theme_stylebox_override("panel", style)
	add_child(_frame)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_box)
	_logo = TextureRect.new()
	_logo.name = "Logo"
	_logo.texture = load(LOGO) if ResourceLoader.exists(LOGO) else null
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_logo)
	var word := _pixel("ResultWord", WORDS.won if won else WORDS.lost, colour, WORD_PX)
	_box.add_child(word)
	var score: Array = info.get("score", [0, 0])
	_box.add_child(_pixel("Score", WORDS.score % [int(score[0]), int(score[1])], UiTheme.INK, SCORE_PX))
	if bool(info.get("rated", false)):
		var tag := CourtBoard.chip(Brand.RATED_TAG, UiTheme.GOLD, UiTheme.GOLD)
		tag.name = "RatedTag"
		tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(tag)
	var partner := str(info.get("partner", ""))
	var ours: String = WORDS.pair % [WORDS.you, partner] if partner != "" else WORDS.you
	_box.add_child(_pixel("YourTeam", ours, UiTheme.team_text_colour(0), TEAM_PX))
	_box.add_child(_body("Vs", WORDS.vs, UiTheme.MUTED))
	var theirs := ResultScreen.names_text(info.get("opponents", []))
	if theirs != "": _box.add_child(_pixel("TheirTeam", theirs, UiTheme.team_text_colour(1), TEAM_PX))
	var medal := medal_text(info.get("cup", {}))
	if medal != "": _box.add_child(_body("Medal", medal, UiTheme.GOLD))
	if shows_rating(info):
		_badge_holder = VBoxContainer.new()
		_badge_holder.name = "BadgeHolder"
		_badge_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(_badge_holder)
	var date := str(info.get("date", ""))
	if date != "": _box.add_child(_body("Date", date, UiTheme.MUTED))
	_hint = _body("Hint", WORDS.hint, UiTheme.INK)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_hint)
	var fade := create_tween()
	fade.tween_interval(HINT_S)
	fade.tween_property(_hint, "modulate:a", 0.0, HINT_FADE_S)
	get_viewport().size_changed.connect(_queue_fit)
	_queue_fit()


func _pixel(node_name: String, text: String, colour: Color, px: float) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", colour)
	label.set_meta("pixel_px", px)
	UiTheme.use_pixel(label, px)
	return label


func _body(node_name: String, text: String, colour: Color) -> Label:
	var label := CourtBoard.body_label(text, colour)
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_meta("body_px", BODY_PX)
	return label


func hint_alpha() -> float:
	return _hint.modulate.a if _hint != null else 0.0


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if tap:
		accept_event()
		closed.emit()


## Back from the PauseController (overlay contract).
func _on_close() -> void:
	closed.emit()


func _queue_fit() -> void:
	if _fit_pending or not is_inside_tree(): return
	_fit_pending = true
	call_deferred("_fit")


## The 9:16 picture as large as the safe area allows, centred; the hint is its last line.
func _fit() -> void:
	_fit_pending = false
	_settled = false
	if _frame == null or not is_inside_tree(): return
	var s := CourtBoard.scale_of(get_viewport().get_visible_rect().size)
	theme.default_font_size = roundi(BODY_PX * s)
	var safe := Layout.safe_rect(get_viewport())
	var room := safe.grow(-16.0 * s)
	var h := minf(room.size.y, room.size.x / FRAME_RATIO)
	var w := h * FRAME_RATIO
	_box.add_theme_constant_override("separation", roundi(12 * s))
	CourtBoard.apply_sizes(_box, s)
	_logo.custom_minimum_size = Vector2(w * 0.8, LOGO_PX * s)
	if _badge_holder != null:
		for child in _badge_holder.get_children():
			_badge_holder.remove_child(child)
			child.queue_free()
		var badge := RatingBadge.make(ResultScreen.badge_view(info.get("outcome", {})), s)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_badge_holder.add_child(badge)
	_frame.position = Vector2(floorf(room.position.x + (room.size.x - w) * 0.5), floorf(room.position.y + (room.size.y - h) * 0.5))
	_frame.size = Vector2(w, h)
	# Wrapped lines measure their height from the width they get: place the frame again once
	# they have it (a frame narrower than the first pass never grows back by itself).
	if not _settled:
		_settled = true
		await get_tree().process_frame
		if is_instance_valid(_frame):
			_frame.size = Vector2(w, h)
			_frame.size = Vector2(w, maxf(h, _frame.get_combined_minimum_size().y))
