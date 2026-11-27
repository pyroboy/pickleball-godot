extends Control
## Name and look (docs/GAME_INTERFACE_UPDATE.md Screens row 12): a first-launch step
## (scripts/ui/first_launch.gd puts it on its own layer). A name field, six look tiles in two
## columns (Locker.OPENS_AT.character order, the first picked), CONTINUE docked at the bottom of the
## panel, enabled once the sanitised name is not empty. Continue saves the name
## (PlayerName.save) and the look (Locker.set_starter: open from Level 1, equipped; looks only).
## Emits `finished(true)` after a save; the owner frees it. Back is the owner's (saves nothing).
## While the phone keyboard is up the panel sits above it; when the whole panel cannot fit there
## the look tiles fold away until the keyboard goes down. No class_name: preload by path.
## Event-driven: _process only reads the keyboard height while the name field has focus.

signal finished(saved: bool)

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const Layout := preload("res://scripts/ui/mobile_layout.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const Locker := preload("res://scripts/progress/locker.gd")
const PlayerName := preload("res://scripts/progress/player_name.gd")

## Every word this step shows, in one place (look names come from cards_meta.json via Locker).
const WORDS := {
	"heading": "NAME AND LOOK",
	"body": "Your name shows on your player card and the court board. It stays on this phone.",
	"placeholder": "Your name",
	"looks": "PICK A LOOK",
	"looks_note": "Looks only. The others open as your Level goes up.",
	"picked": "PICKED",
	"continue": "CONTINUE",
}

## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone).
const HEADING_PX := 27.0
const BODY_PX := 28.0          # 14.6 pt
const FIELD_PX := 32.0         # 16.7 pt
const FIELD_HEIGHT := 92.0     # 47.9 pt
const TILE_HEIGHT := 112.0     # 58 pt
const TILE_PORTRAIT_PX := 72.0
const CONTINUE_HEIGHT := 104.0 # 54 pt
const CONTINUE_FONT_PX := 36.0
const KEYBOARD_GAP := 16.0

var picked := ""
## Tests: a fake keyboard height in window pixels (-1 = ask DisplayServer).
var keyboard_override_px := -1

var _panel: PanelContainer
var _box: VBoxContainer
var _heading: Label
var _body: Label
var _field: LineEdit
var _looks_heading: Label
var _looks_note: Label
var _grid: GridContainer
var _tiles: Dictionary = {}     # id -> Button
var _continue: Button
var _keyboard_units := 0.0      # the keyboard's height in canvas units (0 = down)
var _folded := false
var _place_pending := false
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiTheme.create()
	UiTheme.crisp(self)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	add_child(_panel)
	_panel.minimum_size_changed.connect(_queue_place)
	_box = VBoxContainer.new()
	_panel.add_child(_box)
	_heading = Label.new()
	_heading.name = "Heading"
	_heading.text = WORDS.heading
	_heading.add_theme_color_override("font_color", UiTheme.ACCENT)
	_box.add_child(_heading)
	_body = _label("Body", WORDS.body, UiTheme.MUTED)
	_field = LineEdit.new()
	_field.name = "NameField"
	_field.placeholder_text = WORDS.placeholder
	_field.max_length = PlayerName.MAX_LENGTH
	_field.virtual_keyboard_enabled = true
	_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_field.context_menu_enabled = false
	_field.text_changed.connect(_on_text_changed)
	_field.text_submitted.connect(func(_t: String) -> void: _field.release_focus())
	_field.focus_entered.connect(func() -> void: set_process(true))
	_box.add_child(_field)
	_looks_heading = Label.new()
	_looks_heading.name = "LooksHeading"
	_looks_heading.text = WORDS.looks
	_looks_heading.add_theme_color_override("font_color", UiTheme.GOLD)
	_box.add_child(_looks_heading)
	_grid = GridContainer.new()
	_grid.name = "Looks"
	_grid.columns = 2
	_box.add_child(_grid)
	for id: String in Locker.OPENS_AT.character:
		var tile := _tile(id)
		if tile != null: _grid.add_child(tile)
	_looks_note = _label("LooksNote", WORDS.looks_note, UiTheme.MUTED)
	_continue = Button.new()
	_continue.name = "Continue"
	_continue.text = WORDS.continue
	_continue.add_theme_font_override("font", UiTheme.pixel_font())
	UiTheme.make_primary(_continue)
	_continue.pressed.connect(_on_continue)
	_box.add_child(_continue)
	if not _tiles.is_empty(): pick(str(Locker.OPENS_AT.character.keys()[0]))
	_update_continue()
	set_process(false)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _label(node_name: String, text: String, ink: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", ink)
	_box.add_child(l)
	return l


## One look: its portrait (blue team, as the court board draws it) and name; a frame and PICKED
## when picked, so colour never says it alone.
func _tile(id: String) -> Button:
	var face := CourtBoard.portrait(id, "blue")
	if face == null: return null
	var b := Button.new()
	b.name = "look_%s" % id
	b.set_meta("look", id)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(pick.bind(id))
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(pad)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	face.remove_meta("portrait")
	face.name = "Portrait"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(face)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	var name_label := Label.new()
	name_label.name = "Name"
	name_label.text = Locker.item_name("character", id)
	name_label.add_theme_color_override("font_color", UiTheme.INK)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(name_label)
	var status := Label.new()
	status.name = "Status"
	status.text = WORDS.picked
	status.add_theme_color_override("font_color", UiTheme.ACCENT)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(status)
	_tiles[id] = b
	return b


## Picks a look (one at a time); the tile shows a lime frame and PICKED.
func pick(id: String) -> void:
	if not _tiles.has(id): return
	picked = id
	for k: String in _tiles:
		var b: Button = _tiles[k]
		var on := k == id
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var base := UiTheme.SURFACE
			if state in ["hover", "hover_pressed"]: base = UiTheme.SURFACE_HOVER
			if state == "pressed": base = UiTheme.SURFACE_PRESSED
			var st := UiTheme.button_style(base, state == "pressed")
			if state == "focus":
				st = StyleBoxFlat.new()
				st.draw_center = false
				st.border_color = Color(UiTheme.INK, 0.5)
				st.set_border_width_all(2)
			elif on:
				st.border_color = UiTheme.ACCENT
				st.set_border_width_all(4)
			b.add_theme_stylebox_override(state, st)
		(b.find_child("Status", true, false) as Label).visible = on


func name_text() -> String: return _field.text
func set_name_text(text: String) -> void:
	_field.text = text.left(PlayerName.MAX_LENGTH)
	_on_text_changed(_field.text)


func _on_text_changed(_t: String) -> void:
	_update_continue()


func _update_continue() -> void:
	_continue.disabled = PlayerName.sanitize(_field.text).is_empty()


func _on_continue() -> void:
	if _done or _continue.disabled: return
	if PlayerName.save(_field.text).is_empty(): return   # nothing could be saved: stay
	if picked != "": Locker.set_starter(picked)
	_done = true
	_field.release_focus()
	finished.emit(true)


# --- Layout and the keyboard ------------------------------------------------------------------

## Reads the keyboard height only while the field has focus (or the keyboard is still up).
func _process(_delta: float) -> void:
	var units := keyboard_units()
	if not is_equal_approx(units, _keyboard_units):
		_keyboard_units = units
		_fit()
	if not _field.has_focus() and units <= 0.0: set_process(false)


## The keyboard height in canvas units (0 when it is down).
func keyboard_units() -> float:
	var px: int = keyboard_override_px if keyboard_override_px >= 0 else DisplayServer.virtual_keyboard_get_height()
	if px <= 0: return 0.0
	var win_h: float = maxf(1.0, float(get_window().size.y))
	return float(px) * get_viewport().get_visible_rect().size.y / win_h


## Tests: re-read the keyboard now (no wait for a frame).
func refresh_keyboard() -> void:
	_keyboard_units = keyboard_units()
	_fit()


func _fit() -> void:
	if _panel == null or not is_inside_tree(): return
	var view := get_viewport().get_visible_rect().size
	var portrait := Layout.is_portrait(view)
	var s := CourtBoard.scale_of(view) if portrait else clampf(view.y / maxf(1.0, get_window().size.y), 0.4, 2.0)
	var safe := Layout.safe_rect(get_viewport())
	var width := minf(safe.size.x - 48.0 * s, 640.0 * s)
	_panel.custom_minimum_size.x = width
	var style: StyleBoxFlat = _panel.get_theme_stylebox("panel")
	style.set_content_margin_all(24.0 * s)
	_box.add_theme_constant_override("separation", roundi(14 * s))
	UiTheme.use_pixel(_heading, HEADING_PX * s)
	UiTheme.use_pixel(_looks_heading, HEADING_PX * s)
	var inner := width - 48.0 * s
	for l in [_body, _looks_note]:
		l.add_theme_font_size_override("font_size", maxi(14, roundi(BODY_PX * s)))
		l.custom_minimum_size.x = inner
	_field.custom_minimum_size.y = ceilf(FIELD_HEIGHT * s)
	_field.add_theme_font_size_override("font_size", roundi(FIELD_PX * s))
	_grid.add_theme_constant_override("h_separation", roundi(14 * s))
	_grid.add_theme_constant_override("v_separation", roundi(14 * s))
	for b: Button in _tiles.values():
		b.custom_minimum_size.y = ceilf(TILE_HEIGHT * s)
		var pad: MarginContainer = b.get_child(0)
		for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
			pad.add_theme_constant_override(side, roundi(14 * s))
		(pad.get_child(0) as HBoxContainer).add_theme_constant_override("separation", roundi(10 * s))
		b.find_child("Portrait", true, false).custom_minimum_size = Vector2.ONE * roundf(TILE_PORTRAIT_PX * s)
		for n in ["Name", "Status"]:
			var l: Label = b.find_child(n, true, false)
			l.add_theme_font_size_override("font_size", maxi(14, roundi(BODY_PX * s)))
	_continue.custom_minimum_size.y = ceilf(CONTINUE_HEIGHT * s)
	_continue.add_theme_font_size_override("font_size", UiTheme.pixel_size(CONTINUE_FONT_PX * s))
	_set_folded(false)
	_queue_place()


## The tiles fold away while the keyboard is up and the full panel cannot fit above it.
func _set_folded(on: bool) -> void:
	_folded = on
	for n in [_body, _looks_heading, _grid, _looks_note]: n.visible = not on


func _queue_place() -> void:
	if _place_pending or not is_inside_tree(): return
	_place_pending = true
	call_deferred("_place")


## Centred in the safe area; with the keyboard up, its bottom sits KEYBOARD_GAP above the keyboard.
func _place() -> void:
	_place_pending = false
	if _panel == null or not is_inside_tree(): return
	var view := get_viewport().get_visible_rect().size
	var safe := Layout.safe_rect(get_viewport())
	var s := CourtBoard.scale_of(view)
	_panel.size = Vector2(_panel.custom_minimum_size.x, 0.0)
	var x := floorf(safe.position.x + (safe.size.x - _panel.size.x) * 0.5)
	if _keyboard_units <= 0.0:
		if _folded:
			_set_folded(false)
			_panel.size = Vector2(_panel.custom_minimum_size.x, 0.0)
		_panel.position = Vector2(x, floorf(safe.position.y + (safe.size.y - _panel.size.y) * 0.5))
		return
	var bottom := minf(safe.end.y, view.y - _keyboard_units) - KEYBOARD_GAP * s
	if not _folded and bottom - _panel.size.y < safe.position.y:
		_set_folded(true)
		_panel.size = Vector2(_panel.custom_minimum_size.x, 0.0)
	_panel.position = Vector2(x, floorf(maxf(safe.position.y, bottom - _panel.size.y)))


## Screen rects for tests.
func panel_rect() -> Rect2: return _panel.get_global_rect()
func folded() -> bool: return _folded
