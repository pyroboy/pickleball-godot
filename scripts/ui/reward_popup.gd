extends Control
## The full-screen reward pop-up (docs/GAME_INTERFACE_UPDATE.md, rule 7: full screen only for big
## rewards: level up, gold badge, new shot). A backdrop, what kind of reward it is (eyebrow), the
## big title in the pixel font, the tier word for badges ("Gold"), the reward's line, and one main
## action docked at the bottom ("Nice", lime) with an optional quiet second action above it
## ("See shot"). The words say what was won, so the gold never carries the meaning alone.
## No class_name: preload by path. Event-driven: no _process, no tween (nothing to stall while the
## tree is paused).
##
## Owner contract (the title's overlay contract, as you_screen.gd):
##   var pop := RewardPopup.new()
##   pop.setup(reward, {"action_caption": "See shot", "action_id": "roll_dink"})   # opts optional
##   pop.action_pressed.connect(func(kind, id): ...)
##   pop.closed.connect(...)
##   overlay_parent.add_child(pop)
## Nice and `_on_close()` (PauseController back / swipe) emit `closed` once, call the optional
## meta "on_close" Callable and free the pop-up. The second action emits
## `action_pressed(kind, id)` and then closes the same way.
## `RewardPopup.queue(host, bigs, opts)` shows the big rewards one after another on `host`.
## It inherits the host's process_mode: an owner showing it over a paused tree sets ALWAYS.

signal closed
signal action_pressed(kind: String, id: String)

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const SCRIPT_PATH := "res://scripts/ui/reward_popup.gd"

## Every word the pop-up shows on its own, in one place (the reward brings its title and line).
const WORDS := {
	"kinds": {
		"level": "LEVEL UP",
		"level_up": "LEVEL UP",
		"badge": "NEW BADGE",
		"shot_tier": "SHOT BADGE",
		"shot": "NEW SHOT",
		"look": "NEW LOOK",
	},
	"kind_fallback": "REWARD",
	"title_fallback": "Well played",
	"tiers": ["", "Bronze", "Silver", "Gold"],
	"tier_line": "%s tier",
	"nice": "Nice",
}

## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone): buttons 88 units (46 pt),
## body text 28 (14.6 pt), the pixel font on the eyebrow, the title and the tier.
const BUTTON_HEIGHT := 88.0
const BUTTON_FONT_PX := 27.0
const EYEBROW_PX := 27.0
const TITLE_PX := 54.0
const TIER_PX := 36.0
const BODY_PX := 28.0

var reward: Dictionary = {}
var opts: Dictionary = {}
var _backdrop: ColorRect
var _column: VBoxContainer
var _eyebrow: Label
var _title: Label
var _tier: Label
var _line: Label
var _dock: VBoxContainer
var _action: Button
var _nice: Button
var _fit_pending := false
var _closing := false


## reward: the reward dict; opts: {"action_caption": String, "action_id": String (default the
## reward's id)}. No caption, no second action.
func setup(reward_in: Dictionary, opts_in := {}) -> void:
	reward = reward_in.duplicate(true)
	opts = opts_in.duplicate()
	if is_inside_tree(): _fill()


## The badge tier as a word ("" for none): 1 Bronze, 2 Silver, 3 Gold.
static func tier_word(tier: int) -> String:
	var tiers: Array = WORDS.tiers
	return tiers[tier] if tier > 0 and tier < tiers.size() else ""


static func kind_word(kind: String) -> String:
	return (WORDS.kinds as Dictionary).get(kind, WORDS.kind_fallback)


## Shows `bigs` one after another on `host` (the next opens when the last closes). opts:
## {"actions": {kind: {"action_caption": ...}}, "on_action": Callable(kind, id),
##  "on_done": Callable()}. Returns nothing (contract); the first pop-up is host's last child.
static func queue(host: Node, bigs: Array, queue_opts := {}) -> void:
	var list: Array = []
	for r in bigs:
		if r is Dictionary: list.append(r)
	_show_at(host, list, 0, queue_opts)


static func _show_at(host: Node, list: Array, i: int, queue_opts: Dictionary) -> void:
	if not is_instance_valid(host) or host.is_queued_for_deletion(): return
	if i >= list.size():
		var done: Callable = queue_opts.get("on_done", Callable())
		if done.is_valid(): done.call()
		return
	var r: Dictionary = list[i]
	var pop: Control = load(SCRIPT_PATH).new()
	pop.name = "RewardPopup"
	pop.setup(r, (queue_opts.get("actions", {}) as Dictionary).get(str(r.get("kind", "")), {}))
	var on_action: Callable = queue_opts.get("on_action", Callable())
	if on_action.is_valid(): pop.action_pressed.connect(on_action)
	pop.closed.connect(func() -> void: _show_at(host, list, i + 1, queue_opts))
	host.add_child(pop)


func _ready() -> void:
	theme = UiTheme.create()
	UiTheme.crisp(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = Color(UiTheme.BACKDROP, 0.96)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	_column = VBoxContainer.new()
	_column.name = "Column"
	add_child(_column)
	var top_space := Control.new()
	top_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_space.size_flags_stretch_ratio = 0.6
	_column.add_child(top_space)
	_eyebrow = _pixel_label("Eyebrow", EYEBROW_PX, UiTheme.GOLD)
	_title = _pixel_label("Title", TITLE_PX, UiTheme.GOLD)
	_tier = _pixel_label("Tier", TIER_PX, UiTheme.INK)
	_line = CourtBoard.body_label("", UiTheme.INK)
	_line.name = "Line"
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.set_meta("body_px", BODY_PX)
	_column.add_child(_line)
	var bottom_space := Control.new()
	bottom_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(bottom_space)
	_dock = VBoxContainer.new()
	_dock.name = "Dock"
	_column.add_child(_dock)
	_action = _button("Action", "", _on_action)
	UiTheme.make_quiet(_action, UiTheme.BLUE)
	_nice = _button("Nice", WORDS.nice, _on_close)
	UiTheme.make_primary(_nice)
	_fill()
	get_viewport().size_changed.connect(_queue_fit)
	_nice.grab_focus()


func _pixel_label(node_name: String, px: float, colour: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", colour)
	label.set_meta("pixel_px", px)
	UiTheme.use_pixel(label, px)
	_column.add_child(label)
	return label


func _button(node_name: String, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = caption
	b.add_theme_font_override("font", UiTheme.pixel_font())
	b.set_meta("height", BUTTON_HEIGHT)
	b.set_meta("font_px", BUTTON_FONT_PX)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	_dock.add_child(b)
	return b


func _fill() -> void:
	if _title == null: return
	_eyebrow.text = kind_word(str(reward.get("kind", "")))
	var title := str(reward.get("title", ""))
	_title.text = WORDS.title_fallback if title.is_empty() else title
	var tier := tier_word(int(reward.get("tier", 0)))
	_tier.text = WORDS.tier_line % tier if not tier.is_empty() else ""
	_tier.visible = not tier.is_empty()
	_line.text = str(reward.get("line", ""))
	_line.visible = not _line.text.is_empty()
	var caption := str(opts.get("action_caption", ""))
	_action.text = caption
	_action.visible = not caption.is_empty()
	_queue_fit()


func _on_action() -> void:
	if _closing: return
	action_pressed.emit(str(reward.get("kind", "")), str(opts.get("action_id", reward.get("id", ""))))
	_on_close()


## Nice, the second action, or the PauseController back (title overlay contract).
func _on_close() -> void:
	if _closing: return
	_closing = true
	closed.emit()
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid(): cb.call()
	queue_free()


func _queue_fit() -> void:
	if _fit_pending or not is_inside_tree(): return
	_fit_pending = true
	call_deferred("_fit")


func _fit() -> void:
	_fit_pending = false
	if _column == null or not is_inside_tree(): return
	var s := CourtBoard.scale_of(get_viewport().get_visible_rect().size)
	theme.default_font_size = roundi(BODY_PX * s)
	_column.add_theme_constant_override("separation", roundi(18 * s))
	_dock.add_theme_constant_override("separation", roundi(16 * s))
	CourtBoard.apply_sizes(_column, s)
	CourtBoard.place_column(_column, get_viewport(), s)
