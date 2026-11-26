extends Control
## Shot book (docs/GAME_INTERFACE_UPDATE.md, Screens row 8): the basics (always open), your open
## shots with their badge tier, locked shots with their trial-or-matches progress, and hidden
## shots as "???" with a hint. Tapping a row opens the Shot detail (row 9) as this screen's own
## child. Nothing here makes a player stronger (rule 10): it only reads the book's view.
## No class_name: preload by path. Event-driven: no _process.
##
## Owner contract (the title's overlay contract, as you_screen.gd):
##   var book := ShotBookScreen.new()
##   book.setup(ShotBook.view(progress), {"in_match": false})
##   book.detail_opened.connect(func(key): ...)    # the host removes key from progress.seen.shots
##   book.trial_requested.connect(...)             # forwarded from the detail, as are
##   book.practise_requested.connect(...)          # watch_requested(key, speed)
##   book.closed.connect(...)
##   overlay_parent.add_child(book)
## Back (docked at the bottom) and `_on_close()` (PauseController back / swipe): with the detail
## open they close the detail only; otherwise they emit `closed`, call the optional meta
## "on_close" Callable, and free the screen.

signal closed
signal detail_opened(key: String)
signal watch_requested(key: String, speed: float)
signal trial_requested(key: String)
signal practise_requested(key: String)

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const ShotDetail := preload("res://scripts/ui/shot_detail_screen.gd")

## Every word the screen shows, in one place (shot names and progress lines come from the view).
const WORDS := {
	"title": "SHOT BOOK",
	"basics": "BASICS",
	"basics_note": "Always open. Land them in matches to earn badge tiers.",
	"open": "YOUR SHOTS",
	"open_empty": "No shots opened yet. Pass a shot's trial, or land it 10 times in matches, and it opens here.",
	"locked": "LOCKED",
	"locked_note": "Each opens by its trial or by landing it in matches.",
	"locked_empty": "Every shot is open. Nothing left to unlock.",
	"hidden": "???",
	"hidden_note": "Hidden shots. Land one in a match to find it.",
	"hidden_empty": "You found every hidden shot.",
	"new": "NEW",
	"back": "Back",
}

## Section node name -> [view list, heading, note, empty-state text].
const SECTIONS := {
	"Basics": ["basics", "basics", "basics_note", ""],
	"YourShots": ["open", "open", "", "open_empty"],
	"Locked": ["locked", "locked", "locked_note", "locked_empty"],
	"Hidden": ["hidden", "hidden", "hidden_note", "hidden_empty"],
}

## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone): rows and Back 88 units (46 pt),
## body text 28 (14.6 pt), chips 27 (14 pt), headings in the pixel font.
const BUTTON_HEIGHT := 88.0
const QUIET_FONT_PX := 27.0
const TITLE_PX := 36.0
const BODY_PX := 28.0

var view: Dictionary = {}
var opts: Dictionary = {}
var detail: Control = null
var _backdrop: ColorRect
var _column: VBoxContainer
var _title: Label
var _scroll: ScrollContainer
var _body: VBoxContainer
var _dock: HBoxContainer
var _back: Button
var _rows: Dictionary = {}     # key -> row Button
var _built_scale := -1.0
var _fit_pending := false
var _closing := false


func setup(book_view: Dictionary, options := {}) -> void:
	view = book_view.duplicate(true)
	opts = options.duplicate(true)
	_built_scale = -1.0
	_queue_fit()


func _ready() -> void:
	theme = UiTheme.create()
	UiTheme.crisp(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop = ColorRect.new()
	_backdrop.color = Color(UiTheme.BACKDROP, 0.96)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	_column = VBoxContainer.new()
	_column.name = "Column"
	add_child(_column)
	_title = Label.new()
	_title.name = "Title"
	_title.text = WORDS.title
	_title.add_theme_color_override("font_color", UiTheme.ACCENT)
	_title.set_meta("pixel_px", TITLE_PX)
	UiTheme.use_pixel(_title, TITLE_PX)
	_column.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_dock = HBoxContainer.new()
	_dock.name = "Dock"
	_column.add_child(_dock)
	_back = Button.new()
	_back.name = "Back"
	_back.text = WORDS.back
	_back.add_theme_font_override("font", UiTheme.pixel_font())
	_back.set_meta("height", BUTTON_HEIGHT)
	_back.set_meta("font_px", QUIET_FONT_PX)
	_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_quiet(_back, UiTheme.BLUE)
	_back.pressed.connect(_on_close)
	_dock.add_child(_back)
	get_viewport().size_changed.connect(_queue_fit)
	_queue_fit()
	_back.grab_focus()


## Back from the dock or the PauseController (title overlay contract). Closes the detail first.
func _on_close() -> void:
	if _closing: return
	if detail != null and is_instance_valid(detail):
		detail._on_close()
		return
	_closing = true
	closed.emit()
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid(): cb.call()
	queue_free()


## Opens the Shot detail for `key` (a row tap) and emits detail_opened(key). The row's NEW mark
## goes: opening the detail is what seeing it means.
func open_detail(key: String) -> void:
	var row := find_row(key)
	if row.is_empty() or (detail != null and is_instance_valid(detail)): return
	if bool(row.get("new", false)):
		row["new"] = false
		if _rows.has(key):
			var mark: Node = (_rows[key] as Node).get_parent().find_child("New", true, false)
			if mark != null: (mark as CanvasItem).visible = false
	detail = ShotDetail.new()
	detail.name = "ShotDetail"
	detail.setup(row, opts)
	detail.watch_requested.connect(func(k: String, speed: float) -> void: watch_requested.emit(k, speed))
	detail.trial_requested.connect(func(k: String) -> void: trial_requested.emit(k))
	detail.practise_requested.connect(func(k: String) -> void: practise_requested.emit(k))
	detail.closed.connect(_on_detail_closed)
	add_child(detail)
	detail_opened.emit(key)


func _on_detail_closed() -> void:
	detail = null
	if _rows.size() > 0 and is_inside_tree(): _back.grab_focus()


## The view's row for `key` ({} when it is not in the book).
func find_row(key: String) -> Dictionary:
	for list in ["basics", "open", "locked", "hidden"]:
		for row in view.get(list, []):
			if str(row.get("key", "")) == key: return row
	return {}


# --- Sections ---------------------------------------------------------------------------------

func _build() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_rows.clear()
	for node_name in SECTIONS:
		var spec: Array = SECTIONS[node_name]
		var box := VBoxContainer.new()
		box.name = node_name
		box.set_meta("section", true)
		box.add_child(CourtBoard.heading(WORDS[spec[1]]))
		if str(spec[2]) != "": box.add_child(CourtBoard.body_label(WORDS[spec[2]], UiTheme.MUTED))
		var rows: Array = view.get(spec[0], [])
		if rows.is_empty() and str(spec[3]) != "":
			box.add_child(_empty_card(node_name + "Empty", WORDS[spec[3]]))
		for row in rows: box.add_child(_row(row))
		_body.add_child(box)


## One shot: a card with its name, the NEW word, a tier chip (the tier word, never colour alone)
## and its progress line, under a flat full-card button.
func _row(row: Dictionary) -> Control:
	var key := str(row.get("key", ""))
	var card := PanelContainer.new()
	card.name = "Row_" + key
	card.set_meta("shot_row", key)
	var style := UiTheme.panel_style()
	style.bg_color = UiTheme.SURFACE
	style.border_color = UiTheme.GOLD if bool(row.get("new", false)) else UiTheme.BORDER
	style.shadow_size = 0
	var pad := Vector4(style.content_margin_left, style.content_margin_top, style.content_margin_right, style.content_margin_bottom)
	style.set_content_margin_all(0)     # the tap button covers the whole card; the padding sits inside
	card.add_theme_stylebox_override("panel", style)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", int(pad.x))
	margin.add_theme_constant_override("margin_top", int(pad.y))
	margin.add_theme_constant_override("margin_right", int(pad.z))
	margin.add_theme_constant_override("margin_bottom", int(pad.w))
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l := CourtBoard.body_label(str(row.get("name", "")), UiTheme.INK)
	name_l.name = "Name"
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_l)
	var new_l := CourtBoard.body_label(WORDS.new, UiTheme.GOLD)
	new_l.name = "New"
	new_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	new_l.visible = bool(row.get("new", false))
	line.add_child(new_l)
	if bool(row.get("unlocked", false)):
		var chip := CourtBoard.chip(str(row.get("tier_word", "")), tier_colour(int(row.get("tier", 0))), UiTheme.INK)
		chip.name = "Tier"
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(chip)
	content.add_child(line)
	var progress := CourtBoard.body_label(str(row.get("progress_text", "")), UiTheme.MUTED)
	progress.name = "Progress"
	content.add_child(progress)
	_ignore_mouse(content)
	margin.add_child(content)
	card.add_child(margin)
	var tap := Button.new()
	tap.name = "Open"
	tap.flat = true
	tap.set_meta("height", BUTTON_HEIGHT)
	tap.set_meta("font_px", QUIET_FONT_PX)
	tap.focus_mode = Control.FOCUS_ALL
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(UiTheme.INK, 0.06)
	hover.anti_aliasing = false
	var pressed := hover.duplicate()
	pressed.bg_color = Color(UiTheme.INK, 0.12)
	tap.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	tap.add_theme_stylebox_override("hover", hover)
	tap.add_theme_stylebox_override("pressed", pressed)
	tap.add_theme_stylebox_override("hover_pressed", pressed)
	tap.pressed.connect(open_detail.bind(key))
	card.add_child(tap)
	_rows[key] = tap
	return card


static func _ignore_mouse(node: Node) -> void:
	for child in node.get_children():
		if child is Control: (child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(child)


## Chip edge for a tier (the chip's word says the tier; the colour only follows it).
static func tier_colour(tier: int) -> Color:
	match tier:
		1: return UiTheme.KIT_GOLD.darkened(0.35)
		2: return UiTheme.MUTED
		3: return UiTheme.GOLD
	return UiTheme.BORDER


## A designed empty state: a quiet framed card with one or two plain sentences (no count, no red).
func _empty_card(node_name: String, text: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = node_name
	card.set_meta("empty_state", true)
	var style := UiTheme.panel_style()
	style.bg_color = UiTheme.SURFACE
	style.border_color = UiTheme.BORDER
	style.shadow_size = 0
	card.add_theme_stylebox_override("panel", style)
	card.add_child(CourtBoard.body_label(text, UiTheme.MUTED))
	return card


# --- Layout -----------------------------------------------------------------------------------

func _queue_fit() -> void:
	if _fit_pending or not is_inside_tree(): return
	_fit_pending = true
	call_deferred("_fit")


func _fit() -> void:
	_fit_pending = false
	if _column == null or not is_inside_tree(): return
	var s := CourtBoard.scale_of(get_viewport().get_visible_rect().size)
	if not is_equal_approx(s, _built_scale):
		_built_scale = s
		_build()
	theme.default_font_size = roundi(BODY_PX * s)
	_column.add_theme_constant_override("separation", roundi(12 * s))
	_body.add_theme_constant_override("separation", roundi(28 * s))
	for section in _body.get_children():
		(section as VBoxContainer).add_theme_constant_override("separation", roundi(10 * s))
	for child in _column.get_children():
		if child == _scroll: continue
		_apply(child, s)
	_apply(_body, s)
	CourtBoard.place_column(_column, get_viewport(), s)


static func _apply(node: Node, s: float) -> void:
	if node is Label:
		node.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(node.get_meta("pixel_px")) * s) if node.has_meta("pixel_px")
			else maxi(14, roundi(float(node.get_meta("body_px", BODY_PX)) * s)))
	elif node is Button:
		node.custom_minimum_size.y = ceilf(float(node.get_meta("height", BUTTON_HEIGHT)) * s)
		node.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(node.get_meta("font_px", QUIET_FONT_PX)) * s))
	CourtBoard.apply_sizes(node, s)
