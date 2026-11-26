extends PanelContainer
## The red badge (docs/GAME_INTERFACE_UPDATE.md, rule 9: red badges only for real, actionable
## things, cleared when seen). A small coral plate with white text on the target's top-right
## corner: "NEW" for one thing, the number for more, so the colour is never the only cue. It sits
## inside the target's rect and keeps clear of a Button's caption (or the target's first Label).
## It never takes input (MOUSE_FILTER_IGNORE): a tap goes to the target.
## No class_name: preload by path. No _process: it re-places itself on the target's `resized`.
## Any Control can be the target, Containers too (a PanelContainer card, a BoxContainer row): on a
## Container the badge sits under a Node2D anchor named "RedDotAnchor", which no Container sorts,
## so the container neither stretches the badge nor gives it a layout slot. Read the badge with
## `dot_of(target)`, not get_node.
##
##   RedDot.attach(button, 1)     # "NEW"; attach again to change the count (idempotent)
##   RedDot.clear(button)         # when the thing has been seen
## attach(target, 0) is clear(target). The owner decides what is real and actionable.

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const SCRIPT_PATH := "res://scripts/ui/red_dot.gd"
const NODE_NAME := "RedDot"
const ANCHOR_NAME := "RedDotAnchor"

## Every word the badge shows, in one place.
const WORDS := {
	"new": "NEW",
	"many": "%d",
	"cap": "99+",
}

## Canvas units at 720 wide: text 27 units (14 pt on a 375 pt phone), inset from the corner.
const FONT_PX := 27.0
const INSET := 6.0
const PAD_X := 8.0
const PAD_Y := 2.0
const CAPTION_GAP := 4.0
const FILL := UiTheme.TEAM_RED * Color(0.8, 0.8, 0.8, 1.0)  # the kit red, deepened so white text reads on it
const TEXT := Color.WHITE

var count := 0
var _label: Label
var _target: Control


static func text_for(n: int) -> String:
	if n <= 1: return WORDS.new
	if n > 99: return WORDS.cap
	return WORDS.many % n


## Puts (or updates) the badge on `target`; returns it (null when count <= 0, which clears).
static func attach(target: Control, n: int) -> Control:
	if not is_instance_valid(target): return null
	if n <= 0:
		clear(target)
		return null
	var dot := dot_of(target)
	if dot == null:
		dot = load(SCRIPT_PATH).new()
		dot.name = NODE_NAME
		if target is Container:
			# Containers sort every Control child; a Node2D is never sorted, and the badge under it
			# still inherits the target's transform, visibility and clipping.
			var anchor := Node2D.new()
			anchor.name = ANCHOR_NAME
			target.add_child(anchor)
			anchor.add_child(dot)
		else:
			target.add_child(dot)
	dot.set_count(n)
	return dot


## The badge on `target`, or null.
static func dot_of(target: Node) -> Control:
	if not is_instance_valid(target): return null
	var dot := target.get_node_or_null(NODE_NAME) as Control
	if dot == null:
		dot = target.get_node_or_null(NodePath(ANCHOR_NAME + "/" + NODE_NAME)) as Control
	if dot == null or dot.is_queued_for_deletion(): return null
	return dot


static func clear(target: Node) -> void:
	if not is_instance_valid(target): return
	for path in [NODE_NAME, ANCHOR_NAME]:
		var node := target.get_node_or_null(NodePath(path))
		if node != null:
			target.remove_child(node)
			node.queue_free()


static func has_dot(target: Node) -> bool:
	return dot_of(target) != null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.name = "Text"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", UiTheme.sans_font())
	_label.add_theme_color_override("font_color", TEXT)
	add_child(_label)


func set_count(n: int) -> void:
	count = n
	_label.text = text_for(n)
	_place()


func _enter_tree() -> void:
	var parent := get_parent()
	if parent != null and parent.name == ANCHOR_NAME and parent is Node2D:
		parent = parent.get_parent()
	_target = parent as Control
	if _target != null and not _target.resized.is_connected(_place):
		_target.resized.connect(_place)
	# A Container lays its children out after its own resize: re-place once they (the caption) moved.
	if _target is Container and not (_target as Container).sort_children.is_connected(_place):
		(_target as Container).sort_children.connect(_place)
	_place()


func _exit_tree() -> void:
	if _target != null and is_instance_valid(_target):
		if _target.resized.is_connected(_place): _target.resized.disconnect(_place)
		if _target is Container and (_target as Container).sort_children.is_connected(_place):
			(_target as Container).sort_children.disconnect(_place)
	_target = null


## Where the target's caption is, in the target's own coordinates (empty when it has none): a
## Button target's text, else the text of its first visible Label or Button inside (searched
## through containers, the badge itself skipped).
static func caption_rect(target: Control) -> Rect2:
	if target is Button: return _button_text_rect(target as Button)
	var found := _first_caption(target)
	if found == null: return Rect2()
	var local := _button_text_rect(found as Button) if found is Button else _label_text_rect(found as Label)
	if not local.has_area(): return Rect2()
	return Rect2(local.position + (found.get_global_rect().position - target.get_global_rect().position), local.size)


static func _first_caption(node: Node) -> Control:
	for child in node.get_children():
		if child.name == NODE_NAME or child.name == ANCHOR_NAME: continue
		if not (child is Control) or not (child as Control).visible: continue
		if (child is Label and not (child as Label).text.is_empty()) or (child is Button and not (child as Button).text.is_empty()):
			return child
		var deeper := _first_caption(child)
		if deeper != null: return deeper
	return null


static func _button_text_rect(b: Button) -> Rect2:
	if b.text.is_empty(): return Rect2()
	var font := b.get_theme_font("font")
	var fsize := b.get_theme_font_size("font_size")
	var text_size := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var box := b.get_theme_stylebox("normal")
	var inner := Rect2(Vector2(box.get_margin(SIDE_LEFT), box.get_margin(SIDE_TOP)),
		b.size - Vector2(box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT), box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM)))
	var x := inner.position.x
	match b.alignment:
		HORIZONTAL_ALIGNMENT_CENTER: x += (inner.size.x - text_size.x) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT: x += inner.size.x - text_size.x
	return Rect2(Vector2(x, inner.position.y + (inner.size.y - text_size.y) * 0.5), text_size)


## The text's extent inside a Label (one line); a wrapping or multi-line Label counts as all text.
static func _label_text_rect(l: Label) -> Rect2:
	if l.text.is_empty(): return Rect2()
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF or l.get_line_count() > 1:
		return Rect2(Vector2.ZERO, l.size)
	var font := l.get_theme_font("font")
	var fsize := l.get_theme_font_size("font_size")
	var text_size := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var box := l.get_theme_stylebox("normal")
	var inner := Rect2(Vector2(box.get_margin(SIDE_LEFT), box.get_margin(SIDE_TOP)),
		l.size - Vector2(box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT), box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM)))
	var x := inner.position.x
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER: x += (inner.size.x - text_size.x) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT: x += inner.size.x - text_size.x
	var y := inner.position.y
	match l.vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER: y += (inner.size.y - text_size.y) * 0.5
		VERTICAL_ALIGNMENT_BOTTOM: y += inner.size.y - text_size.y
	return Rect2(Vector2(x, y), text_size).intersection(Rect2(Vector2.ZERO, l.size)) if l.clip_text else Rect2(Vector2(x, y), text_size)


func _place() -> void:
	if not is_inside_tree() or _target == null: return
	var s := CourtBoard.scale_of(get_viewport().get_visible_rect().size)
	var style := StyleBoxFlat.new()
	style.bg_color = FILL
	style.anti_aliasing = false
	style.border_color = FILL.darkened(0.35)
	style.border_width_bottom = maxi(2, roundi(3.0 * s))
	UiTheme.cut_corners(style, maxi(2, roundi(4.0 * s)))
	style.content_margin_left = roundf(PAD_X * s)
	style.content_margin_right = roundf(PAD_X * s)
	style.content_margin_top = roundf(PAD_Y * s)
	style.content_margin_bottom = roundf(PAD_Y * s)
	add_theme_stylebox_override("panel", style)
	var full_px := maxi(14, roundi(FONT_PX * s))
	var box := _size_for(full_px)
	var room := _target.size
	var inset := roundf(INSET * s)
	var gap := CAPTION_GAP * s
	var cap := caption_rect(_target)
	# The corner, then above the caption, then right of it; when none has room at full size the
	# plate shrinks to the larger of the two free spaces (it never covers the caption).
	var pos := Vector2(room.x - box.x - inset, inset)
	var k := minf(1.0, minf(room.x / maxf(1.0, box.x), room.y / maxf(1.0, box.y)))
	if cap.has_area():
		var above_h := cap.position.y - gap          # free height above the caption
		var beside_w := room.x - cap.end.x - gap      # free width right of the caption
		var corner_clear := not Rect2(pos, box).intersects(cap.grow(gap))
		if not corner_clear:
			if above_h >= box.y: pos.y = floorf(minf(inset, above_h - box.y))
			elif beside_w >= box.x: pos.x = ceilf(maxf(cap.end.x + gap, pos.x))
			else: k = minf(k, maxf(above_h / box.y, beside_w / box.x))
	if k < 1.0:
		var px := maxi(8, floori(float(full_px) * k))
		while true:
			box = _size_for(px)
			pos = Vector2(room.x - box.x - minf(inset, maxf(0.0, room.x - box.x)), minf(inset, maxf(0.0, room.y - box.y)))
			var fits := box.x <= room.x and box.y <= room.y
			if fits and cap.has_area() and Rect2(pos, box).intersects(cap.grow(gap)):
				if cap.position.y - gap >= box.y: pos.y = floorf(minf(pos.y, cap.position.y - gap - box.y))
				elif room.x - cap.end.x - gap >= box.x: pos.x = ceilf(maxf(pos.x, cap.end.x + gap))
				else: fits = false
			if fits or px <= 8: break
			px -= 1
	size = box
	position = Vector2(clampf(pos.x, 0.0, maxf(0.0, room.x - box.x)), clampf(pos.y, 0.0, maxf(0.0, room.y - box.y)))


func _size_for(font_px: int) -> Vector2:
	_label.add_theme_font_size_override("font_size", font_px)
	reset_size()
	return get_combined_minimum_size()
