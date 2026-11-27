extends Control
## The Locker (docs/GAME_INTERFACE_UPDATE.md, Screens row 11): a preview of your look, three
## slots (character, paddle, colour) as two-column grids, what the next Levels open, and EQUIP
## docked at the bottom. Looks only (rule 10): the model, scripts/progress/locker.gd, never
## touches play, the team colour or the ball. No class_name: preload by path. Event-driven: no
## _process; nothing redraws unless tapped.
##
## Owner contract (the title's overlay contract, as you_screen.gd):
##   var locker := LockerScreen.new()
##   locker.setup(level)                  # optional: the player's Level (default: the saved one)
##   locker.closed.connect(...)
##   locker.equipped.connect(...)         # optional: after EQUIP saved a change (refresh a top bar)
##   overlay_parent.add_child(locker)
## Back (docked at the bottom) and `_on_close()` (PauseController back / swipe) both emit
## `closed`, call the optional meta "on_close" Callable, and free the screen.
## Shown = its new looks are seen (Locker.mark_seen at _ready).

signal closed
signal equipped

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const TopBar := preload("res://scripts/ui/top_bar.gd")
const Locker := preload("res://scripts/progress/locker.gd")

## Every word the screen shows, in one place (item names come from the game's data through
## locker.gd: cards_meta.json, data/paddles.json, Locker.COLOURS).
const WORDS := {
	"title": "LOCKER",
	"looks_only": "Looks only: nothing here changes how you play. Your team colour always shows.",
	"preview_look_none": "Random look",
	"preview_paddle_none": "Your look's own paddle",
	"preview_colour": "Your colour: %s",
	"slots": {"character": "CHARACTER", "paddle": "PADDLE", "colour": "COLOUR"},
	"slot_words": {"character": "character", "paddle": "paddle", "colour": "colour"},
	"on": "ON",
	"picked": "PICKED",
	"new": "NEW",
	"open": "Open",
	"locked": "Level %d",
	"openings": "WHAT EACH LEVEL OPENS",
	"your_level": "You are Level %d.",
	"opening_line": "Level %d: %s (%s)",
	"all_open": "Everything is open. More looks come in later updates.",
	"reason_none": "Tap an open look above to pick it, then equip it.",
	"reason_ready": "Ready to equip: %s",
	"reason_done": "Equipped. It shows from your next game.",
	"equip": "EQUIP",
	"back": "Back",
}

## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone): EQUIP 104 units (54 pt),
## Back 88 (46 pt), an item 112 (58 pt), body text 28 (14.6 pt), headings in the pixel font.
const EQUIP_HEIGHT := 104.0
const EQUIP_FONT_PX := 36.0
const BUTTON_HEIGHT := 88.0
const QUIET_FONT_PX := 27.0
const BACK_WIDTH := 200.0
const TILE_HEIGHT := 112.0
const TITLE_PX := 36.0
const BODY_PX := 28.0
const SMALL_PX := 27.0
const SWATCH_PX := 36.0
const TILE_PORTRAIT_PX := 72.0
const OPENINGS_SHOWN := 3

var level := -1
var _picked: Dictionary = {}        # slot -> id picked but not equipped yet
var _new: Dictionary = {}           # "slot:id" -> true, opened since the Locker was last seen
var _reason_key := "reason_none"
var _backdrop: ColorRect
var _column: VBoxContainer
var _title: Label
var _scroll: ScrollContainer
var _body: VBoxContainer
var _reason: Label
var _dock: HBoxContainer
var _back: Button
var _equip: Button
var _built_scale := -1.0
var _fit_pending := false
var _closing := false


func setup(player_level: int = -1) -> void:
	level = player_level
	_built_scale = -1.0
	_queue_fit()


func _ready() -> void:
	if level < 1: level = maxi(1, int(TopBar.view_now().get("level", 1)))
	for it in Locker.new_looks(level): _new["%s:%s" % [it.slot, it.id]] = true
	Locker.mark_seen(level)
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
	_reason = CourtBoard.body_label("", UiTheme.MUTED)
	_reason.name = "Reason"
	_column.add_child(_reason)
	_dock = HBoxContainer.new()
	_dock.name = "Dock"
	_column.add_child(_dock)
	_back = Button.new()
	_back.name = "Back"
	_back.text = WORDS.back
	_back.add_theme_font_override("font", UiTheme.pixel_font())
	_back.set_meta("height", EQUIP_HEIGHT)
	_back.set_meta("font_px", QUIET_FONT_PX)
	UiTheme.make_quiet(_back, UiTheme.BLUE)
	_back.pressed.connect(_on_close)
	_dock.add_child(_back)
	_equip = Button.new()
	_equip.name = "Equip"
	_equip.text = WORDS.equip
	_equip.add_theme_font_override("font", UiTheme.pixel_font())
	_equip.set_meta("height", EQUIP_HEIGHT)
	_equip.set_meta("font_px", EQUIP_FONT_PX)
	_equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_primary(_equip)
	_equip.pressed.connect(_on_equip)
	_dock.add_child(_equip)
	get_viewport().size_changed.connect(_queue_fit)
	_queue_fit()
	_back.grab_focus()


## Back from the dock or the PauseController (title overlay contract).
func _on_close() -> void:
	if _closing: return
	_closing = true
	closed.emit()
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid(): cb.call()
	queue_free()


# --- Picking and equipping --------------------------------------------------------------------

## A tap on an open item: picks it (or un-picks it when it is the one already on).
func pick(slot: String, id: String) -> void:
	if not Locker.is_open(slot, id, level): return
	if id == Locker.equipped_id(slot): _picked.erase(slot)
	else: _picked[slot] = id
	_reason_key = "reason_ready" if not _picked.is_empty() else "reason_none"
	_rebuild()


## The picks that differ from what is on, in slot order: [[slot, id], ...].
func pending() -> Array:
	var out: Array = []
	for slot in Locker.SLOTS:
		if _picked.has(slot) and _picked[slot] != Locker.equipped_id(slot): out.append([slot, _picked[slot]])
	return out


func _on_equip() -> void:
	var todo := pending()
	if todo.is_empty(): return
	var changed := false
	for p in todo: changed = Locker.equip(p[0], p[1], level) or changed
	_picked.clear()
	_reason_key = "reason_done" if changed else "reason_none"
	_rebuild()
	if changed: equipped.emit()


func _rebuild() -> void:
	if _body == null: return
	var at := _scroll.scroll_vertical
	_built_scale = -1.0
	_fit()
	_scroll.set_deferred("scroll_vertical", at)


func _update_dock() -> void:
	var todo := pending()
	_equip.disabled = todo.is_empty()
	match _reason_key:
		"reason_ready":
			var names: Array = []
			for p in todo: names.append(Locker.item_name(p[0], p[1]))
			_reason.text = WORDS.reason_ready % ", ".join(names) if not names.is_empty() else WORDS.reason_none
		"reason_done":
			_reason.text = WORDS.reason_done
		_:
			_reason.text = WORDS.reason_none
	_reason.add_theme_color_override("font_color", UiTheme.INK if not todo.is_empty() else UiTheme.MUTED)


## What the preview shows for a slot: the pick, else what is on.
func shown_id(slot: String) -> String:
	return str(_picked.get(slot, Locker.equipped_id(slot)))


# --- Sections ---------------------------------------------------------------------------------

func _build(_s: float) -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_section("Preview", [_preview_card(), _note(WORDS.looks_only)])
	for slot in Locker.SLOTS:
		_section(slot.capitalize(), [CourtBoard.heading(WORDS.slots[slot]), _grid(slot)])
	_section("Openings", _openings())


func _section(node_name: String, parts: Array) -> void:
	var box := VBoxContainer.new()
	box.name = node_name
	for part in parts: box.add_child(part)
	_body.add_child(box)


func _note(text: String) -> Label:
	var l := CourtBoard.body_label(text, UiTheme.MUTED)
	l.name = "LooksOnly"
	return l


## Your portrait (blue team, as on the court board), the paddle's name with two swatches and
## your colour; the card's frame is your colour.
func _preview_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "PreviewCard"
	var style := UiTheme.panel_style()
	style.border_color = Locker.colour_of(shown_id("colour"))
	style.border_width_top = 4
	style.border_width_bottom = 4
	style.border_width_left = 4
	style.border_width_right = 4
	card.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.set_meta("sep", 20.0)
	card.add_child(row)
	var look := shown_id("character")
	var face: Control = CourtBoard.portrait(look, "blue") if not look.is_empty() else null
	if face == null:
		face = CourtBoard.chip("?", UiTheme.BORDER, UiTheme.MUTED)
		face.set_meta("portrait", true)
		(face.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.name = "Portrait"
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(face)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(lines)
	var look_name := CourtBoard.body_label(Locker.item_name("character", look) if not look.is_empty() else WORDS.preview_look_none, UiTheme.INK)
	look_name.name = "LookName"
	lines.add_child(look_name)
	var paddle := shown_id("paddle")
	var paddle_row := HBoxContainer.new()
	paddle_row.set_meta("sep", 10.0)
	if not paddle.is_empty():
		for c in Locker.paddle_colours(paddle): paddle_row.add_child(_swatch(c))
	var paddle_name := CourtBoard.body_label(Locker.item_name("paddle", paddle) if not paddle.is_empty() else WORDS.preview_paddle_none, UiTheme.INK)
	paddle_name.name = "PaddleName"
	paddle_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paddle_row.add_child(paddle_name)
	lines.add_child(paddle_row)
	var colour_id := shown_id("colour")
	var colour_row := HBoxContainer.new()
	colour_row.set_meta("sep", 10.0)
	colour_row.add_child(_swatch(Locker.colour_of(colour_id)))
	var colour_name := CourtBoard.body_label(WORDS.preview_colour % Locker.item_name("colour", colour_id), UiTheme.INK)
	colour_name.name = "ColourName"
	colour_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colour_row.add_child(colour_name)
	lines.add_child(colour_row)
	return card


func _swatch(c: Color) -> ColorRect:
	var sw := ColorRect.new()
	sw.color = c
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw.set_meta("swatch_px", SWATCH_PX)
	return sw


func _grid(slot: String) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "%sGrid" % slot.capitalize()
	grid.columns = 2
	for it in Locker.items(slot, level): grid.add_child(_tile(slot, it))
	return grid


## One item: open ones are buttons (ON when equipped, PICKED when picked, each with a frame, so
## colour never says it alone); locked ones are quiet, disabled, with "Level n".
func _tile(slot: String, it: Dictionary) -> Button:
	var b := Button.new()
	b.name = "%s_%s" % [slot, it.id]
	b.set_meta("item", [slot, it.id])
	b.set_meta("height", TILE_HEIGHT)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	var picked: bool = _picked.get(slot, "") == it.id
	var on: bool = it.equipped and not _picked.has(slot)
	var status: String = WORDS.open
	var status_ink := UiTheme.MUTED
	var edge := Color(0, 0, 0, 0)
	if not it.open:
		status = WORDS.locked % it.opens_at
		b.disabled = true
	elif picked:
		status = WORDS.picked
		status_ink = UiTheme.INK
		edge = UiTheme.INK
	elif on:
		status = WORDS.on
		status_ink = UiTheme.ACCENT
		edge = UiTheme.ACCENT
	elif _new.has("%s:%s" % [slot, it.id]):
		status = WORDS.new
		status_ink = UiTheme.GOLD
	elif it.equipped:
		status = WORDS.on       # on, while another item of this slot is picked
		status_ink = UiTheme.MUTED
	b.set_meta("status", status)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var base := UiTheme.SURFACE
		if state in ["hover", "hover_pressed"]: base = UiTheme.SURFACE_HOVER
		if state == "pressed": base = UiTheme.SURFACE_PRESSED
		if state == "disabled": base = UiTheme.PANEL
		var st := UiTheme.button_style(base, state == "pressed")
		if state == "focus":
			st = StyleBoxFlat.new()
			st.draw_center = false
			st.border_color = Color(UiTheme.INK, 0.5)
			st.set_border_width_all(2)
		elif edge.a > 0.0:
			st.border_color = edge
			st.border_width_top = 4
			st.border_width_left = 4
			st.border_width_right = 4
			st.border_width_bottom = 4
		b.add_theme_stylebox_override(state, st)
	if it.open: b.pressed.connect(pick.bind(slot, it.id))
	var pad := MarginContainer.new()
	pad.name = "Pad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.set_meta("pad", 14.0)
	b.add_child(pad)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_meta("sep", 10.0)
	pad.add_child(row)
	match slot:
		"character":
			var face := CourtBoard.portrait(it.id, "blue")
			if face != null:
				face.remove_meta("portrait")
				face.set_meta("tile_portrait", TILE_PORTRAIT_PX)
				face.mouse_filter = Control.MOUSE_FILTER_IGNORE
				face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				if not it.open: face.modulate = Color(1, 1, 1, 0.45)
				row.add_child(face)
		"paddle":
			for c in Locker.paddle_colours(it.id):
				var sw := _swatch(c)
				if not it.open: sw.modulate = Color(1, 1, 1, 0.45)
				row.add_child(sw)
		"colour":
			var sw := _swatch(Locker.colour_of(it.id))
			if not it.open: sw.modulate = Color(1, 1, 1, 0.45)
			row.add_child(sw)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	var name_label := CourtBoard.body_label(it.name, UiTheme.INK if it.open else UiTheme.MUTED)
	name_label.name = "Name"
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(name_label)
	var status_label := CourtBoard.body_label(status, status_ink)
	status_label.name = "Status"
	status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	status_label.set_meta("body_px", SMALL_PX)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(status_label)
	return b


func _openings() -> Array:
	var parts: Array = [CourtBoard.heading(WORDS.openings)]
	var lvl := CourtBoard.body_label(WORDS.your_level % level, UiTheme.INK)
	lvl.name = "YourLevel"
	parts.append(lvl)
	var next := Locker.next_openings(level, OPENINGS_SHOWN)
	if next.is_empty():
		var all := CourtBoard.body_label(WORDS.all_open, UiTheme.MUTED)
		all.name = "AllOpen"
		parts.append(all)
	for n in next:
		var line := CourtBoard.body_label(WORDS.opening_line % [n.opens_at, n.name, WORDS.slot_words[n.slot]], UiTheme.MUTED)
		line.set_meta("opening", true)
		parts.append(line)
	return parts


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
		_build(s)
	_update_dock()
	theme.default_font_size = roundi(BODY_PX * s)
	_column.add_theme_constant_override("separation", roundi(12 * s))
	_body.add_theme_constant_override("separation", roundi(28 * s))
	_dock.add_theme_constant_override("separation", roundi(16 * s))
	_back.custom_minimum_size.x = roundf(BACK_WIDTH * s)
	for section in _body.get_children():
		(section as VBoxContainer).add_theme_constant_override("separation", roundi(12 * s))
	_apply_extra(_column, s)
	CourtBoard.apply_sizes(_column, s)
	_apply_one(_title, s)
	CourtBoard.place_column(_column, get_viewport(), s)


## The sizes CourtBoard.apply_sizes does not know: grid gaps, swatches, tile padding and portraits.
static func _apply_extra(node: Node, s: float) -> void:
	for child in node.get_children():
		if child is GridContainer:
			child.add_theme_constant_override("h_separation", roundi(14 * s))
			child.add_theme_constant_override("v_separation", roundi(14 * s))
		if child is BoxContainer and child.has_meta("sep"):
			child.add_theme_constant_override("separation", roundi(float(child.get_meta("sep")) * s))
		if child is Control and child.has_meta("swatch_px"):
			child.custom_minimum_size = Vector2.ONE * roundf(float(child.get_meta("swatch_px")) * s)
		if child is Control and child.has_meta("tile_portrait"):
			child.custom_minimum_size = Vector2.ONE * roundf(float(child.get_meta("tile_portrait")) * s)
		if child is MarginContainer and child.has_meta("pad"):
			var p := roundi(float(child.get_meta("pad")) * s)
			for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
				child.add_theme_constant_override(side, p)
		_apply_extra(child, s)


static func _apply_one(node: Node, s: float) -> void:
	if node is Label and node.has_meta("pixel_px"):
		node.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(node.get_meta("pixel_px")) * s))
