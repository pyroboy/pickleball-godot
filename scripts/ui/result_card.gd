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
## Stage 5 (s5-share-card): when ShareSheet.available() (the iOS plugin, or the Mac stand-in), a
## row under the picture holds Back and a quiet SHARE. SHARE hides the row, the hint and the note,
## waits for the frame to be drawn, saves the viewport as PlayerProfile.root + SHARE_FILE and hands
## its absolute path to the share sheet. Without a backend there are no buttons (today's card).
## With a saved PlayerName your side reads "<your name> & <partner>" instead of "You & <partner>".

signal closed

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const RatingBadge = preload("res://scripts/ui/rating_badge.gd")
const ResultScreen = preload("res://scripts/ui/result_screen.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const Locker = preload("res://scripts/progress/locker.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")
const ShareSheet = preload("res://scripts/platform/share_sheet.gd")
const PlayerName = preload("res://scripts/progress/player_name.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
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
	"share": "SHARE",
	"back": "Back",
	"share_text": "My Pixel Pickleball game",
	"share_text_rated": "My Pixel Pickleball game · What's your " + Brand.NAME + "?",
	"no_picture": "Could not make the picture",
	"no_share": "Could not share the picture",
}

## Where the shared picture is saved, under PlayerProfile.root.
const SHARE_FILE := "share/result_card.png"
## Canvas units at 720 wide: the row under the picture.
const BUTTON_H := 88.0
const BUTTON_FONT_PX := 27.0
const ROW_GAP := 16.0

## Tests: returns the Image to share instead of reading the viewport.
var capture_override: Callable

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
var _row: HBoxContainer
var _share: Button
var _back: Button
var _note: Label
var _capturing := false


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
	var me := PlayerName.shown(WORDS.you)
	var ours: String = WORDS.pair % [me, partner] if partner != "" else me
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
	_note = _body("ShareNote", "", UiTheme.RED)
	_note.visible = false
	_box.add_child(_note)
	if ShareSheet.available(): _build_row()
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


## Back and SHARE under the picture, only when a share sheet exists.
func _build_row() -> void:
	_row = HBoxContainer.new()
	_row.name = "ShareRow"
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_row)
	_back = _button("Back", WORDS.back, UiTheme.BLUE)
	_back.pressed.connect(_on_close)
	_share = _button("Share", WORDS.share, UiTheme.ACCENT)
	_share.pressed.connect(share)


func _button(node_name: String, caption: String, colour: Color) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UiTheme.pixel_font())
	b.set_meta("height", BUTTON_H)
	b.set_meta("font_px", BUTTON_FONT_PX)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_quiet(b, colour)
	_row.add_child(b)
	return b


func is_capturing() -> bool:
	return _capturing


## SHARE: picture without the buttons, saved, then handed to the share sheet. Returns true when the
## share sheet took it. A second press while one runs does nothing.
func share() -> bool:
	if _capturing or not ShareSheet.available(): return false
	_capturing = true
	_note.visible = false
	_hint.self_modulate.a = 0.0   # the fade tween owns modulate; this hides it for the shot only
	_row.visible = false
	# The dummy renderer (headless runs) never emits frame_post_draw: wait one frame there instead.
	if DisplayServer.get_name() == "headless": await get_tree().process_frame
	else: await RenderingServer.frame_post_draw
	var image: Image = capture_override.call() if capture_override.is_valid() else get_viewport().get_texture().get_image()
	_row.visible = true
	_hint.self_modulate.a = 1.0
	var path := _save(image)
	var ok := false
	if path == "":
		_show_note(WORDS.no_picture)
	else:
		var text: String = WORDS.share_text_rated if shows_rating(info) else WORDS.share_text
		ok = ShareSheet.share_image(ProjectSettings.globalize_path(path), text)
		if not ok: _show_note(WORDS.no_share)
	_capturing = false
	return ok


## The saved PNG's path, or "" when there is no picture or nothing may be written.
static func _save(image: Image) -> String:
	if image == null or image.is_empty() or not PlayerProfile._writes_allowed(): return ""
	var path: String = PlayerProfile.root + SHARE_FILE
	var dir := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK: return ""
	return path if image.save_png(path) == OK else ""


func _show_note(text: String) -> void:
	_note.text = text
	_note.visible = true
	_queue_fit()


func hint_alpha() -> float:
	return _hint.modulate.a if _hint != null else 0.0


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if tap:
		accept_event()
		if not _capturing: closed.emit()


## Back from the PauseController (overlay contract), and the Back button. Waits out a capture.
func _on_close() -> void:
	if not _capturing: closed.emit()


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
	if _row != null:
		var row_h := ceilf(BUTTON_H * s)
		_row.add_theme_constant_override("separation", roundi(ROW_GAP * s))
		CourtBoard.apply_sizes(_row, s)
		var row_w := minf(room.size.x, 560.0 * s)
		_row.position = Vector2(floorf(room.position.x + (room.size.x - row_w) * 0.5), floorf(room.end.y - row_h))
		_row.size = Vector2(row_w, row_h)
		room.size.y -= row_h + ROW_GAP * s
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
