extends CanvasLayer
## Reward toasts (docs/GAME_INTERFACE_UPDATE.md, rule 7: small rewards as toasts, claimed
## automatically). One gold-framed plate at the top of the safe area, below the top bar: the
## reward's title in the pixel font, its line in body text. No button and nothing to claim: the
## progress is already saved when the toast shows. One toast at a time, about 2 s each, then the
## layer frees itself. It never takes input (every Control is MOUSE_FILTER_IGNORE), so it never
## blocks the match or the screen under it.
## No class_name: preload by path. No _process: each toast is one tween bound to this node, so it
## stops while the tree is paused (process_mode PAUSABLE) and nothing redraws meanwhile.
##
## Owner contract:
##   var split := RewardToast.split(rewards)        # rewards: Array of reward dicts
##   RewardToast.show_rewards(host, rewards)        # shows split.small only; returns the layer or null
##   RewardPopup.queue(host, split.big)             # the big ones, full screen (reward_popup.gd)
## Reward dict (s4-foundation): {"kind": String, "id": String, "big": bool, "title": String,
## "line": String, "tier": int}.

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const Layout := preload("res://scripts/ui/mobile_layout.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")

## Every word the toast can show on its own, in one place (the reward brings its own title/line).
const WORDS := {
	"fallback_title": "REWARD",
}

## Above the HUD (1), banners (60), the controls lesson (55) and the open play layer (95, the court
## board and result in the match); below the pause menu (100), so pausing covers the toast.
const LAYER := 98
const NODE_NAME := "RewardToasts"
const FADE_IN := 0.2
const HOLD := 1.6
const FADE_OUT := 0.2
## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone).
const TITLE_PX := 27.0
const LINE_PX := 28.0
const TOP_BAR_UNITS := 112.0      # top_bar.gd HEIGHT: the toast sits below the bar
const TOP_GAP := 24.0             # court_board.place_column's top inset
const BAR_GAP := 16.0
const BORDER_PX := 4.0

var rewards: Array = []           # the small rewards, in show order
var index := -1                   # the one showing now (-1 before the first)
var _root: Control
var _plate: PanelContainer
var _title: Label
var _line: Label
var _tween: Tween


## {"big": [...], "small": [...]}; entries that are not dictionaries are dropped.
static func split(list: Array) -> Dictionary:
	var out := {"big": [], "small": []}
	for r in list:
		if not r is Dictionary: continue
		(out.big if bool(r.get("big", false)) else out.small).append(r)
	return out


## Adds one toast layer to `host` showing the small rewards one after another. A layer already
## running on that host takes them at the end of its queue instead (never two toasts at once).
## Returns the layer, or null when there is nothing small to show.
static func show_rewards(host: Node, list: Array) -> Node:
	var small: Array = split(list).small
	if small.is_empty() or not is_instance_valid(host): return null
	var running := host.get_node_or_null(NODE_NAME)
	if running != null and not running.is_queued_for_deletion() and running.has_method("add_rewards"):
		running.add_rewards(small)
		return running
	var layer = load("res://scripts/ui/reward_toast.gd").new()
	layer.name = NODE_NAME
	layer.rewards = small.duplicate(true)
	host.add_child(layer)
	return layer


func add_rewards(more: Array) -> void:
	rewards.append_array(split(more).small)


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiTheme.create()
	UiTheme.crisp(_root)
	add_child(_root)
	_plate = PanelContainer.new()
	_plate.name = "Toast"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_plate)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(box)
	_title = Label.new()
	_title.name = "Title"
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_color_override("font_color", UiTheme.GOLD)
	_title.set_meta("pixel_px", TITLE_PX)
	UiTheme.use_pixel(_title, TITLE_PX)
	box.add_child(_title)
	_line = Label.new()
	_line.name = "Line"
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_color_override("font_color", UiTheme.INK)
	_line.set_meta("body_px", LINE_PX)
	box.add_child(_line)
	_plate.modulate.a = 0.0
	get_viewport().size_changed.connect(_fit)
	_next()


## The toast showing now ({} between toasts).
func current() -> Dictionary:
	return rewards[index] if index >= 0 and index < rewards.size() else {}


## Seconds the current toast has run (stops while paused).
func elapsed() -> float:
	return _tween.get_total_elapsed_time() if _tween != null and _tween.is_valid() else 0.0


func _next() -> void:
	index += 1
	if index >= rewards.size():
		queue_free()
		return
	var r: Dictionary = rewards[index]
	var title := str(r.get("title", ""))
	_title.text = WORDS.fallback_title if title.is_empty() else title
	_line.text = str(r.get("line", ""))
	_line.visible = not _line.text.is_empty()
	_fit()
	_plate.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(_plate, "modulate:a", 1.0, FADE_IN)
	_tween.tween_interval(HOLD)
	_tween.tween_property(_plate, "modulate:a", 0.0, FADE_OUT)
	_tween.finished.connect(_next)


func _fit() -> void:
	if _plate == null or not is_inside_tree(): return
	var viewport := get_viewport()
	var s := CourtBoard.scale_of(viewport.get_visible_rect().size)
	var safe := Layout.safe_rect(viewport)
	var style := UiTheme.panel_style()
	style.bg_color = UiTheme.PANEL
	style.border_color = UiTheme.GOLD
	style.set_border_width_all(maxi(2, roundi(BORDER_PX * s)))
	style.shadow_size = 0
	style.set_content_margin_all(roundf(16.0 * s))
	style.content_margin_left = roundf(24.0 * s)
	style.content_margin_right = roundf(24.0 * s)
	_plate.add_theme_stylebox_override("panel", style)
	(_plate.get_node("Box") as VBoxContainer).add_theme_constant_override("separation", roundi(6.0 * s))
	CourtBoard.apply_sizes(_plate, s)
	var width := minf(safe.size.x - 40.0 * s, 680.0 * s)
	var top := safe.position.y + (TOP_GAP + TOP_BAR_UNITS + BAR_GAP) * s
	_plate.custom_minimum_size.x = width
	_plate.position = Vector2(floorf(safe.position.x + (safe.size.x - width) * 0.5), floorf(top))
	_plate.size = Vector2(width, 0.0)
	# Wrapped text knows its height only after the container sorts at this width: shrink then.
	_shrink.call_deferred()


func _shrink() -> void:
	if _plate != null and is_inside_tree(): _plate.size = Vector2(_plate.custom_minimum_size.x, 0.0)
