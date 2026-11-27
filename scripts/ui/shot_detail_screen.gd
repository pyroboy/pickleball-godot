extends Control
## Shot detail (docs/GAME_INTERFACE_UPDATE.md, Screens row 9): the shot's name, its group, how
## often you used it, timed it PERFECT and landed it in matches, its three badge tiers (looks
## only) and how it opens. Actions: Watch 1x / Watch 1/4x (only where the drill has an exchange
## demo), and one main action docked at the bottom: TRIAL for a locked shot with a trial, else
## PRACTISE where a drill exists, else none. Opened by shot_book_screen.gd as its own child.
## No class_name: preload by path. Event-driven: no _process.
##
##   var d := ShotDetail.new()
##   d.setup(row, {"in_match": false})   # row: one ShotBook.view() row
##   add_child(d)
## Signals: watch_requested(key, 1.0 or 0.25), trial_requested(key), practise_requested(key),
## closed. {"in_match": true} hides Watch / Trial / Practise (a pause-menu visit) and says where
## trials start. Back and `_on_close()` emit `closed`, call the optional meta "on_close"
## Callable, and free the screen.

signal closed
signal watch_requested(key: String, speed: float)
signal trial_requested(key: String)
signal practise_requested(key: String)

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const ShotBook := preload("res://scripts/progress/shot_book.gd")

const SPEED_FULL := 1.0
const SPEED_QUARTER := 0.25

## Every word the screen shows, in one place (the name and tier words come from the book).
const WORDS := {
	"groups": {"basic": "Basic shot · always open", "open": "Shot to open", "hidden": "Hidden shot"},
	"counts": "IN MATCHES",
	"used": "Used",
	"perfect": "PERFECT",
	"landed": "Landed",
	"tiers": "BADGE TIERS",
	"tier_line": "%s · %d landed",
	"tier_reached": "%s · %d landed · earned",
	"tiers_note": "Badge tiers change how the shot's chip looks, never how it plays.",
	"how": "HOW IT OPENS",
	"by_basic": "Always open.",
	"by_trial": "Opened by its trial.",
	"by_matches": "Opened in matches.",
	"watch_1": "Watch 1x",
	"watch_quarter": "Watch 1/4x",
	"watch_trial": "Watch it by playing the trial.",
	"watch_matches": "Watch it in your matches.",
	"trial": "TRIAL",
	"trial_note": "Land %d in the trial to open it.",
	"practise": "PRACTISE",
	"unlocks_in_matches": "This shot unlocks in matches.",
	"plays_in_matches": "Play it in your matches.",
	"in_match": "Trials start from the menu.",
	"back": "Back",
}

## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone).
const BUTTON_HEIGHT := 88.0
const MAIN_HEIGHT := 96.0
const MAIN_FONT_PX := 36.0
const QUIET_FONT_PX := 27.0
const TITLE_PX := 36.0
const BODY_PX := 28.0

var row: Dictionary = {}
var opts: Dictionary = {}
var _backdrop: ColorRect
var _column: VBoxContainer
var _title: Label
var _scroll: ScrollContainer
var _body: VBoxContainer
var _dock: VBoxContainer
var _main: Button = null
var _watch: Array = []
var _back: Button
var _built_scale := -1.0
var _fit_pending := false
var _place_pending := false
var _closing := false


func setup(shot_row: Dictionary, options := {}) -> void:
	row = shot_row.duplicate(true)
	opts = options.duplicate(true)
	_built_scale = -1.0
	_queue_fit()


func key() -> String:
	return str(row.get("key", ""))


func in_match() -> bool:
	return bool(opts.get("in_match", false))


## "trial", "practise" or "" (none): the docked main action.
func main_action() -> String:
	if in_match(): return ""
	var has_drill := str(row.get("trial", "")) != ""
	if not bool(row.get("unlocked", false)):
		return "trial" if has_drill and str(row.get("group", "")) == ShotBook.OPEN else ""
	return "practise" if has_drill else ""


func _ready() -> void:
	theme = UiTheme.create()
	UiTheme.crisp(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop = ColorRect.new()
	_backdrop.color = UiTheme.BACKDROP
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	_column = VBoxContainer.new()
	_column.name = "Column"
	add_child(_column)
	# Wrapped lines settle their height a frame late: place the column again when they do.
	_column.minimum_size_changed.connect(_queue_place)
	_title = Label.new()
	_title.name = "Title"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	_dock = VBoxContainer.new()
	_dock.name = "Dock"
	_column.add_child(_dock)
	_back = _button("Back", WORDS.back, BUTTON_HEIGHT, QUIET_FONT_PX)
	UiTheme.make_quiet(_back, UiTheme.BLUE)
	_back.pressed.connect(_on_close)
	get_viewport().size_changed.connect(_queue_fit)
	_queue_fit()


func _on_close() -> void:
	if _closing: return
	_closing = true
	closed.emit()
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid(): cb.call()
	queue_free()


func _button(node_name: String, caption: String, height: float, font_px: float) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = caption
	b.add_theme_font_override("font", UiTheme.pixel_font())
	b.set_meta("height", height)
	b.set_meta("font_px", font_px)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


# --- Content ----------------------------------------------------------------------------------

func _build() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	for child in _dock.get_children():
		if child != _back:
			_dock.remove_child(child)
			child.queue_free()
	if _back.get_parent() == null: _dock.add_child(_back)
	_main = null
	_watch.clear()
	_title.text = str(row.get("name", ""))
	var group := str(row.get("group", ShotBook.BASIC))
	var groups: Dictionary = WORDS.groups
	var group_l := _label(str(groups.get(group, "")), UiTheme.BLUE)
	group_l.name = "Group"
	_body.add_child(group_l)
	# Counts.
	_body.add_child(_section("Counts", [CourtBoard.heading(WORDS.counts), _counts_grid()]))
	# How it opens.
	var how: Array = [CourtBoard.heading(WORDS.how)]
	var unlock := _label(unlock_text(), UiTheme.INK)
	unlock.name = "Unlock"
	how.append(unlock)
	_body.add_child(_section("How", how))
	# Watch (options sit above the docked main action).
	var watch: Array = []
	if not in_match():
		if bool(row.get("demo", false)):
			var line := HBoxContainer.new()
			line.name = "WatchRow"
			for spec in [["Watch1", WORDS.watch_1, SPEED_FULL], ["WatchQuarter", WORDS.watch_quarter, SPEED_QUARTER]]:
				var b := _button(spec[0], spec[1], BUTTON_HEIGHT, QUIET_FONT_PX)
				UiTheme.make_quiet(b, UiTheme.BLUE)
				b.pressed.connect(func() -> void: watch_requested.emit(key(), float(spec[2])))
				line.add_child(b)
				_watch.append(b)
			watch.append(line)
		else:
			var no_demo := _label(WORDS.watch_trial if str(row.get("trial", "")) != "" else WORDS.watch_matches, UiTheme.MUTED)
			no_demo.name = "WatchNote"
			watch.append(no_demo)
		_body.add_child(_section("Watch", watch))
	# Tiers (looks only).
	var tiers: Array = [CourtBoard.heading(WORDS.tiers)]
	var tier := int(row.get("tier", 0))
	for i in ShotBook.TIER_LANDED.size():
		var word := ShotBook.tier_word(i + 1)
		var need := int(ShotBook.TIER_LANDED[i])
		var earned := bool(row.get("unlocked", false)) and tier >= i + 1
		var t := _label((WORDS.tier_reached if earned else WORDS.tier_line) % [word, need], UiTheme.GOLD if earned else UiTheme.MUTED)
		t.name = "Tier%d" % (i + 1)
		tiers.append(t)
	var note := _label(WORDS.tiers_note, UiTheme.MUTED)
	note.name = "TiersNote"
	tiers.append(note)
	_body.add_child(_section("Tiers", tiers))
	# Dock: one main action (or the line that says why there is none), then Back.
	var action := main_action()
	if action != "":
		_main = _button("Trial" if action == "trial" else "Practise", WORDS[action], MAIN_HEIGHT, MAIN_FONT_PX)
		UiTheme.make_primary(_main)
		_main.pressed.connect(func() -> void:
			if action == "trial": trial_requested.emit(key())
			else: practise_requested.emit(key()))
		_dock.add_child(_main)
		if action == "trial":
			var tn := _label(WORDS.trial_note % ShotBook.TRIAL_LANDED, UiTheme.MUTED)
			tn.name = "TrialNote"
			_dock.add_child(tn)
			_dock.move_child(tn, 0)
	else:
		var why := _label(WORDS.in_match if in_match() else (WORDS.plays_in_matches if bool(row.get("unlocked", false)) else WORDS.unlocks_in_matches), UiTheme.MUTED)
		why.name = "NoAction"
		_dock.add_child(why)
	_dock.move_child(_back, _dock.get_child_count() - 1)
	_back.grab_focus()


func unlock_text() -> String:
	if str(row.get("group", "")) == ShotBook.BASIC: return WORDS.by_basic
	if bool(row.get("unlocked", false)):
		return WORDS.by_trial if str(row.get("by", "")) == "trial" else WORDS.by_matches
	return str(row.get("progress_text", ""))


func _counts_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "CountsGrid"
	grid.columns = 2
	for spec in [["used", "Used"], ["perfect", "Perfect"], ["landed", "Landed"]]:
		var k := _label(WORDS[spec[0]], UiTheme.MUTED)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(k)
		var v := _label(str(int(row.get(spec[0], 0))), UiTheme.INK)
		v.name = "Count" + spec[1]
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.autowrap_mode = TextServer.AUTOWRAP_OFF
		grid.add_child(v)
	return grid


func _section(node_name: String, parts: Array) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = node_name
	for part in parts: box.add_child(part)
	return box


func _label(text: String, colour: Color) -> Label:
	return CourtBoard.body_label(text, colour)


# --- Layout -----------------------------------------------------------------------------------

func _queue_fit() -> void:
	if _fit_pending or not is_inside_tree(): return
	_fit_pending = true
	call_deferred("_fit")


func _queue_place() -> void:
	if _place_pending or not is_inside_tree(): return
	_place_pending = true
	call_deferred("_place")


func _place() -> void:
	_place_pending = false
	if _column == null or not is_inside_tree(): return
	CourtBoard.place_column(_column, get_viewport(), CourtBoard.scale_of(get_viewport().get_visible_rect().size))


func _fit() -> void:
	_fit_pending = false
	if _column == null or not is_inside_tree(): return
	var s := CourtBoard.scale_of(get_viewport().get_visible_rect().size)
	if not is_equal_approx(s, _built_scale):
		_built_scale = s
		_build()
	theme.default_font_size = roundi(BODY_PX * s)
	_column.add_theme_constant_override("separation", roundi(12 * s))
	_body.add_theme_constant_override("separation", roundi(24 * s))
	_dock.add_theme_constant_override("separation", roundi(12 * s))
	for section in _body.get_children():
		if section is VBoxContainer: (section as VBoxContainer).add_theme_constant_override("separation", roundi(10 * s))
	_apply(_title, s)
	_apply(_body, s)
	_apply(_dock, s)
	CourtBoard.place_column(_column, get_viewport(), s)


static func _apply(node: Node, s: float) -> void:
	if node is Label:
		node.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(node.get_meta("pixel_px")) * s) if node.has_meta("pixel_px")
			else maxi(14, roundi(float(node.get_meta("body_px", BODY_PX)) * s)))
	elif node is Button:
		node.custom_minimum_size.y = ceilf(float(node.get_meta("height", BUTTON_HEIGHT)) * s)
		node.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(node.get_meta("font_px", QUIET_FONT_PX)) * s))
	CourtBoard.apply_sizes(node, s)
