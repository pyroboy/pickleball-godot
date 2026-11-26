extends RefCounted
## The rating's own look (docs/GAME_INTERFACE_UPDATE.md Stage 3): a gold-framed card with the
## name in the pixel font, the value (or "Unrated · Placement game n of 5"), a PROVISIONAL mark,
## the tagline in small text and a mascot slot. Colour never carries the state alone: the words
## do. Every word comes from scripts/progress/rating_brand.gd. No class_name: preload by path.
##
##   var badge := RatingBadge.make(ProgressBook.view(progress), Layout.scale_for(size))
##
## Sizes are reference pixels on the 720-wide canvas, times `scale`. At scale 1 the smallest text
## is 28 px, which is 14.6 pt on a 375 pt wide phone.

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")
const Pupr := preload("res://scripts/progress/pupr.gd")

const SEP := " · "
const NAME_PX := 54.0
const VALUE_PX := 56.0
const STATE_PX := 30.0
const SMALL_PX := 28.0
const MASCOT_PX := 96.0
const FRAME_PX := 4.0
const GAP_PX := 16.0
## The mascot is open question 1 (docs/GAME_INTERFACE_UPDATE.md): a plain designed space until then.
const MASCOT_NODE := "MascotSlot"


static func value_line(view: Dictionary) -> String:
	if bool(view.get("unrated", true)):
		var left := clampi(int(view.get("placement_left", Pupr.PLACEMENT_GAMES)), 0, Pupr.PLACEMENT_GAMES)
		var next := clampi(Pupr.PLACEMENT_GAMES - left + 1, 1, Pupr.PLACEMENT_GAMES)
		return Brand.UNRATED + SEP + Brand.PLACEMENT % [next, Pupr.PLACEMENT_GAMES]
	return str(view.get("rating_text", Brand.value_text(float(view.get("rating", Pupr.START)))))


static func make(view: Dictionary, scale: float = 1.0) -> Control:
	var s := maxf(0.4, scale)
	var card := PanelContainer.new()
	card.name = "RatingBadge"
	var frame := UiTheme.panel_style()
	frame.border_color = UiTheme.GOLD
	var fw := maxi(2, roundi(FRAME_PX * s))
	frame.border_width_top = fw
	frame.border_width_bottom = fw
	frame.border_width_left = fw
	frame.border_width_right = fw
	frame.content_margin_left = roundi(20.0 * s)
	frame.content_margin_right = roundi(20.0 * s)
	frame.content_margin_top = roundi(16.0 * s)
	frame.content_margin_bottom = roundi(16.0 * s)
	card.add_theme_stylebox_override("panel", frame)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(GAP_PX * s))
	card.add_child(row)

	var mascot := Panel.new()
	mascot.name = MASCOT_NODE
	mascot.custom_minimum_size = Vector2.ONE * roundf(MASCOT_PX * s)
	mascot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var slot := StyleBoxFlat.new()
	slot.bg_color = UiTheme.SURFACE
	slot.border_color = Color(UiTheme.GOLD, 0.45)
	slot.set_border_width_all(maxi(1, roundi(2.0 * s)))
	slot.anti_aliasing = false
	UiTheme.cut_corners(slot, roundi(6.0 * s))
	mascot.add_theme_stylebox_override("panel", slot)
	row.add_child(mascot)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", roundi(4.0 * s))
	row.add_child(col)

	var name_label := _label("Name", Brand.NAME, UiTheme.GOLD)
	UiTheme.use_pixel(name_label, NAME_PX * s)
	col.add_child(name_label)

	var unrated := bool(view.get("unrated", true))
	var value := _label("Value", value_line(view), UiTheme.INK)
	value.add_theme_font_size_override("font_size", roundi((STATE_PX if unrated else VALUE_PX) * s))
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(value)

	if not unrated and bool(view.get("provisional", false)):
		var mark := _label("Provisional", Brand.PROVISIONAL, UiTheme.BLUE)
		mark.add_theme_font_size_override("font_size", roundi(SMALL_PX * s))
		col.add_child(mark)

	var tag := _label("Tagline", Brand.TAGLINE, UiTheme.MUTED)
	tag.add_theme_font_size_override("font_size", roundi(SMALL_PX * s))
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(tag)
	return card


static func _label(node_name: String, text: String, color: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.add_theme_font_override("font", UiTheme.sans_font())
	l.add_theme_color_override("font_color", color)
	return l
