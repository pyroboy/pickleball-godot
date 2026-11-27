extends Control
## V2 Play chooser (docs/GAME_INTERFACE_PLAN_V2.md "Main menu and first session", docs/SCREEN_PLAN.md
## "Play chooser", mockup #play-chooser): two mode cards lead, Casual and AI Rated, each saying who
## you play, what it earns and whether PUPR moves; "More ways to play" below (Court Board, Cup);
## the current court at the foot. The last mode played is marked and focused.
## Routes are the title's (title_screen.gd): this screen only emits what was tapped.
## Not here yet (later V2 bricks): Custom Match and Today have no screens, so no rows (no dead
## ends); Casual's drawn matchup is milestone 2 (Casual starts the game today).
## Overlay contract (as the other title overlays): Back and `_on_close()` emit back_requested.

signal casual_pressed
signal rated_pressed
signal board_pressed
signal cup_pressed
signal back_requested

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const PixelIcons = preload("res://scripts/ui/pixel_icons.gd")
const Level = preload("res://scripts/progress/level.gd")
const Pupr = preload("res://scripts/progress/pupr.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")

## Every word the screen shows, in one place.
const WORDS := {
	"title": "PLAY",
	"back": "Back",
	"casual": "Casual",
	"casual_who": "vs AI · assists available",
	"casual_stakes": "Finish +%d Level XP · %s does not move",
	"rated": "AI Rated",
	"rated_chip": "COUNTS FOR PUPR",
	"rated_who": "vs AI · Real Speed · teams drawn",
	"rated_placement": "Placement game %d of %d · then your %s shows",
	"rated_placed": "Your %s %s · moves with wins and losses",
	"last": "Last played",
	"more": "More ways to play",
	"board": "Court Board",
	"board_sub": "The regulars and the rack",
	"cup": "Cup",
	"cup_sub": "Bracket against the regulars",
	"court": "Court",
	"court_name": "Barangay Court",
}

## Canvas units at 720 wide (1 pt = 1.92 units).
const GUTTER := 32.0
const HEADER_H := 96.0
const CARD_H := 216.0      # 112 pt (mockup)
const TILE_H := 104.0
const GAP := 20.0
const TITLE_PX := 36.0
const CARD_TITLE_PX := 36.0
const BODY_PX := 28.0
const ICON_PX := 48.0

var last_mode := ""        # "casual" / "rated": marked "Last played" and focused
var view: Dictionary = {}  # TopBar.view_now(): rating, placement, level
var _back: Button
var _title: Label
var _casual: Button
var _rated: Button
var _more: Label
var _board: Button
var _cup: Button
var _court: Label
var _court_icon: TextureRect
var _bg: ColorRect
var _labels: Array = []    # [Label, px] to resize

func setup(progress_view: Dictionary, last: String) -> void:
	view = progress_view.duplicate(true)
	last_mode = last

func _ready() -> void:
	name = "PlayChooser"
	theme = UiTheme.create()
	UiTheme.crisp(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = ColorRect.new()
	_bg.color = UiTheme.BACKDROP
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_back = _plain_button("Back", WORDS.back, func() -> void: back_requested.emit())
	_back.icon = _back_arrow()
	_title = _label("Title", WORDS.title, UiTheme.INK, TITLE_PX, true)
	_casual = _mode_card("Casual", WORDS.casual, "", WORDS.casual_who, casual_stakes(), func() -> void: casual_pressed.emit())
	_rated = _mode_card("Rated", WORDS.rated, WORDS.rated_chip, WORDS.rated_who, rated_stakes(view), func() -> void: rated_pressed.emit())
	_more = _label("More", WORDS.more, UiTheme.MUTED, BODY_PX, false)
	_board = _row_tile("CourtBoard", "board", WORDS.board, WORDS.board_sub, func() -> void: board_pressed.emit())
	_cup = _row_tile("Cup", "level", WORDS.cup, WORDS.cup_sub, func() -> void: cup_pressed.emit())
	_court_icon = TextureRect.new()
	_court_icon.name = "CourtIcon"
	_court_icon.texture = PixelIcons.texture("court")
	_court_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_court_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_court_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_court_icon.modulate = UiTheme.MUTED
	add_child(_court_icon)
	_court = _label("Court", "%s · %s" % [WORDS.court, WORDS.court_name], UiTheme.MUTED, BODY_PX, false)
	get_viewport().size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()
	(_rated if last_mode == "rated" else _casual).grab_focus()

## PauseController back / swipe.
func _on_close() -> void:
	back_requested.emit()

func mode_cards() -> Array[Button]:
	return [_casual, _rated]

func buttons() -> Array[Button]:
	return [_back, _casual, _rated, _board, _cup]

static func casual_stakes() -> String:
	return WORDS.casual_stakes % [Level.XP_PER_GAME, Brand.NAME]

## Placement game N of 5 while unrated, else the current AI PUPR.
static func rated_stakes(v: Dictionary) -> String:
	var left := int(v.get("placement_left", Pupr.PLACEMENT_GAMES))
	if bool(v.get("unrated", true)) or left > 0:
		return WORDS.rated_placement % [Pupr.PLACEMENT_GAMES - left + 1, Pupr.PLACEMENT_GAMES, Brand.NAME]
	return WORDS.rated_placed % [Brand.NAME, str(v.get("rating_text", ""))]

# ------------------------------------------------------------------ building blocks

func _style(colour: Color, edge: Color, pressed: bool) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = colour.darkened(0.2) if pressed else colour
	st.anti_aliasing = false
	st.border_color = edge
	st.set_border_width_all(2)
	UiTheme.cut_corners(st, 6)
	st.shadow_color = edge.darkened(0.35)
	st.shadow_size = 1
	st.shadow_offset = Vector2(0, 2 if pressed else 6)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 16
	st.content_margin_bottom = 16
	return st

func _skin(b: Button, colour: Color, edge: Color) -> void:
	b.add_theme_stylebox_override("normal", _style(colour, edge, false))
	b.add_theme_stylebox_override("hover", _style(colour.lightened(0.06), edge, false))
	b.add_theme_stylebox_override("pressed", _style(colour, edge, true))
	b.add_theme_stylebox_override("hover_pressed", _style(colour, edge, true))
	var focus := _style(Color(0, 0, 0, 0), UiTheme.BLUE, false)
	focus.shadow_size = 0
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_stylebox_override("disabled", _style(colour.darkened(0.3), edge, false))
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _plain_button(node_name: String, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = caption
	b.add_theme_font_override("font", UiTheme.pixel_font())
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_skin(b, UiTheme.SURFACE, UiTheme.BORDER)
	for st in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(st, UiTheme.BLUE)
	b.pressed.connect(action)
	add_child(b)
	return b

func _label(node_name: String, text: String, colour: Color, px: float, pixel: bool, parent: Node = null) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color", colour)
	if pixel: l.add_theme_font_override("font", UiTheme.pixel_font())
	(parent if parent != null else self).add_child(l)
	_labels.append([l, px, pixel])
	return l

## A mode card: name (pixel), an optional gold chip, who you play, what it earns.
func _mode_card(node_name: String, title: String, chip: String, who: String, stakes: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	_skin(b, UiTheme.SURFACE_HOVER if node_name == "Rated" else UiTheme.SURFACE, UiTheme.GOLD.darkened(0.3) if node_name == "Rated" else UiTheme.BORDER)
	b.pressed.connect(action)
	add_child(b)
	var t := _label("Name", title, UiTheme.INK, CARD_TITLE_PX, true, b)
	var w := _label("Who", who, UiTheme.INK, BODY_PX, false, b)
	var st := _label("Stakes", stakes, UiTheme.GOLD if node_name == "Rated" else UiTheme.MUTED, BODY_PX, false, b)
	if not chip.is_empty():
		var c := _label("Chip", chip, UiTheme.PANEL, 27.0, true, b)   # 14 pt
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var plate := StyleBoxFlat.new()
		plate.bg_color = UiTheme.GOLD
		UiTheme.cut_corners(plate, 4)
		c.add_theme_stylebox_override("normal", plate)
	var mode := "rated" if node_name == "Rated" else "casual"
	if mode == last_mode:
		var lp := _label("Last", WORDS.last, UiTheme.BLUE, BODY_PX, false, b)
		lp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l in [t, w, st]: l.set_meta("card_row", true)
	return b

## A "more ways to play" row: icon, name, a short line, right-aligned.
func _row_tile(node_name: String, icon: String, title: String, sub: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	_skin(b, UiTheme.PANEL, UiTheme.BORDER)
	b.icon = PixelIcons.texture(icon)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.expand_icon = false
	for st in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(st, UiTheme.BLUE)
	b.pressed.connect(action)
	add_child(b)
	_label("Name", title, UiTheme.INK, BODY_PX, true, b)
	var s := _label("Sub", sub, UiTheme.MUTED, BODY_PX, false, b)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return b

func _back_arrow() -> Texture2D:
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	for i in 7:   # a pixel chevron pointing left
		for t in 2:
			img.set_pixel(8 + i + t, 12 - i, Color.WHITE)
			img.set_pixel(8 + i + t, 12 + i, Color.WHITE)
	return ImageTexture.create_from_image(img)

# ------------------------------------------------------------------ layout

func _fit() -> void:
	if not is_inside_tree() or _casual == null: return
	var vp := get_viewport().get_visible_rect().size
	var s := Layout.scale_for(vp) if Layout.is_portrait(vp) else vp.y / 1280.0
	var safe := Layout.safe_rect(get_viewport())
	var left := safe.position.x + GUTTER * s
	var right := safe.end.x - GUTTER * s
	var w := right - left
	for it in _labels:
		var l: Label = it[0]
		var px := float(it[1]) * s
		l.add_theme_font_size_override("font_size", UiTheme.pixel_size(px) if bool(it[2]) else roundi(px))
	var y := safe.position.y + 16.0 * s
	_back.position = Vector2(left, y)
	_back.size = Vector2(200.0 * s, 88.0 * s)
	_back.add_theme_font_size_override("font_size", UiTheme.pixel_size(27.0 * s))
	_back.add_theme_constant_override("icon_max_width", roundi(36.0 * s))
	_title.position = Vector2(left + 220.0 * s, y)
	_title.size = Vector2(w - 220.0 * s, 88.0 * s)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	y += HEADER_H * s + 16.0 * s
	for b in [_casual, _rated]:
		b.position = Vector2(left, y)
		b.size = Vector2(w, CARD_H * s)
		_fit_card(b, s)
		y += CARD_H * s + GAP * s
	_more.position = Vector2(left, y + 8.0 * s)
	_more.size = Vector2(w, 44.0 * s)
	y += 60.0 * s
	for b in [_board, _cup]:
		b.position = Vector2(left, y)
		b.size = Vector2(w, TILE_H * s)
		b.add_theme_constant_override("icon_max_width", roundi(ICON_PX * s))
		var pad := 24.0 * s
		var name_l: Label = b.get_node("Name")
		var sub_l: Label = b.get_node("Sub")
		name_l.position = Vector2(pad + ICON_PX * s + 20.0 * s, 0)
		name_l.size = Vector2(w * 0.42, TILE_H * s)
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sub_l.position = Vector2(w * 0.45, 0)
		sub_l.size = Vector2(w * 0.55 - pad, TILE_H * s)
		sub_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		y += TILE_H * s + 12.0 * s
	_court_icon.size = Vector2(32.0 * s, 32.0 * s)
	_court_icon.position = Vector2(left, y + 24.0 * s)
	_court.position = Vector2(left + 44.0 * s, y + 16.0 * s)
	_court.size = Vector2(w - 44.0 * s, 48.0 * s)

func _fit_card(b: Button, s: float) -> void:
	var pad := 24.0 * s
	var inner := b.size.x - pad * 2.0
	var name_l: Label = b.get_node("Name")
	name_l.position = Vector2(pad, 18.0 * s)
	name_l.size = Vector2(inner * 0.6, 52.0 * s)
	var who: Label = b.get_node("Who")
	who.position = Vector2(pad, 86.0 * s)
	who.size = Vector2(inner, 44.0 * s)
	var stakes: Label = b.get_node("Stakes")
	stakes.position = Vector2(pad, 140.0 * s)
	stakes.size = Vector2(inner, 44.0 * s)
	var chip: Label = b.get_node_or_null("Chip")
	if chip != null:
		var cw := 360.0 * s
		chip.position = Vector2(b.size.x - pad - cw, 20.0 * s)
		chip.size = Vector2(cw, 48.0 * s)
	var last: Label = b.get_node_or_null("Last")
	if last != null:   # right end of the "who" line: the stakes line keeps the full width
		last.position = Vector2(b.size.x - pad - 180.0 * s, 86.0 * s)
		last.size = Vector2(180.0 * s, 44.0 * s)
		who.size.x = inner - 190.0 * s
