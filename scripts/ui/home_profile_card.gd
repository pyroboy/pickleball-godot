extends Button
## V2 Home Profile card (docs/SCREEN_PLAN.md "Home lobby", Top left; mockup .lobby-profile): one
## button with a square portrait of the look your hero wears, your name, Level with a thin XP bar,
## and the AI PUPR line: "Unrated" before any rated game, "Placement N of 5" during placements
## (games completed out of five), then "AI PUPR 3.18". The stat lines stay whole when a long name
## trims. Tap = Profile (the title opens You). A red dot counts new shots, badges and looks.
## Event-driven: no _process. The old menu keeps top_bar.gd.

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const PlayerName = preload("res://scripts/progress/player_name.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const Pupr = preload("res://scripts/progress/pupr.gd")
const Locker = preload("res://scripts/progress/locker.gd")
const ProgressService = preload("res://scripts/progress/progress_service.gd")
const RedDot = preload("res://scripts/ui/red_dot.gd")
const TopBar = preload("res://scripts/ui/top_bar.gd")

## Every word the card shows, in one place.
const WORDS := {
	"name_fallback": "Profile",
	"level": "Level %d",
	"unrated": "Unrated",
	"placement": "Placement %d of %d",
	"rated": "AI %s %s",
}

## Canvas units at 720 wide (1 pt = 1.92 units).
const HEIGHT := 132.0        # 69 pt
const PORTRAIT := 100.0      # 52 pt square
const PAD := 14.0
const NAME_PX := 27.0        # pixel font, 14 pt
const BODY_PX := 28.0        # 14.6 pt
const BAR_H := 8.0
const CARD := Color("0d2331")
const EDGE := Color("507388")

var view: Dictionary = {}
var look := ""
var _portrait: Control
var _name: Label
var _level: Label
var _bar: ProgressBar
var _rating: Label
var _s := 1.0

func _ready() -> void:
	name = "ProfileCard"
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_name = _line("Name", UiTheme.INK, true)
	_level = _line("Level", UiTheme.INK, false)
	_rating = _line("Rating", UiTheme.GOLD, false)
	_bar = ProgressBar.new()
	_bar.name = "LevelBar"
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("10212d")
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiTheme.GOLD
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fill)
	add_child(_bar)
	refresh()

## Re-reads the saved progress, name and new-item count.
func refresh() -> void:
	view = TopBar.view_now()
	if look.is_empty(): look = _saved_look()
	_apply()

## The look the hero actually wears (its card rig's profile), so the portrait matches the hero.
func set_look(id: String) -> void:
	if id.is_empty() or id == look: return
	look = id
	_apply()

func bar_height(scale: float) -> float:
	return ceilf(HEIGHT * maxf(0.4, scale))

## "Unrated" / "Placement N of 5" / "AI PUPR 3.18".
static func rating_text(v: Dictionary) -> String:
	var rated_games := int(v.get("rated_games", 0))
	var left := int(v.get("placement_left", Pupr.PLACEMENT_GAMES))
	if rated_games <= 0 and left >= Pupr.PLACEMENT_GAMES: return WORDS.unrated
	if bool(v.get("unrated", true)) or left > 0:
		return WORDS.placement % [Pupr.PLACEMENT_GAMES - left, Pupr.PLACEMENT_GAMES]
	return WORDS.rated % [Brand.NAME, str(v.get("rating_text", ""))]

static func _saved_look() -> String:
	var s: Node = Engine.get_main_loop().root.get_node_or_null("Settings") if Engine.get_main_loop() is SceneTree else null
	var id := str(s.get_value("video.player_profile", "")) if s != null else ""
	return id if not id.is_empty() else Locker.starter()

func _line(node_name: String, colour: Color, pixel: bool) -> Label:
	var l := Label.new()
	l.name = node_name
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", colour)
	if pixel: l.add_theme_font_override("font", UiTheme.pixel_font())
	add_child(l)
	return l

func _apply() -> void:
	if _name == null: return
	_name.text = PlayerName.shown(WORDS.name_fallback)
	_level.text = WORDS.level % int(view.get("level", 1))
	_bar.max_value = maxf(1.0, float(view.get("xp_needed", 1)))
	_bar.value = clampf(float(view.get("xp", 0)), 0.0, _bar.max_value)
	_rating.text = rating_text(view)
	_rating.add_theme_color_override("font_color", UiTheme.MUTED if _rating.text == WORDS.unrated else UiTheme.GOLD)
	if is_instance_valid(_portrait):
		remove_child(_portrait)
		_portrait.queue_free()
	_portrait = CourtBoard.portrait(look, "blue") if not look.is_empty() else null
	if _portrait == null:
		_portrait = Panel.new()
	_portrait.name = "Portrait"
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_mouse_ignore(_portrait)
	add_child(_portrait)
	var accent := Locker.colour()
	for pair in [["normal", CARD, false], ["hover", CARD.lightened(0.06), false], ["pressed", CARD.darkened(0.2), true], ["hover_pressed", CARD.darkened(0.2), true]]:
		var st := StyleBoxFlat.new()
		st.bg_color = pair[1]
		st.anti_aliasing = false
		st.border_color = EDGE
		st.set_border_width_all(2)
		UiTheme.cut_corners(st, 6)
		st.shadow_color = Color("355a6d")
		st.shadow_size = 1
		st.shadow_offset = Vector2(0, 2 if pair[2] else 5)
		add_theme_stylebox_override(pair[0], st)
	var plate := StyleBoxFlat.new()   # the portrait in your Locker accent
	plate.bg_color = Color("264b64")
	plate.border_color = accent
	plate.set_border_width_all(3)
	plate.anti_aliasing = false
	if _portrait is PanelContainer or _portrait is Panel: _portrait.add_theme_stylebox_override("panel", plate)
	var n := ProgressService.new_items("shots").size() + ProgressService.new_items("badges").size() + Locker.new_looks(int(view.get("level", 1))).size()
	RedDot.attach(self, n)
	_layout()

func _set_mouse_ignore(node: Node) -> void:
	if node is Control: (node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children(): _set_mouse_ignore(c)

## Called by the owner after it sets this card's size (scale s).
func fit(s: float) -> void:
	_s = s
	_layout()

func _layout() -> void:
	if _name == null: return
	var s := _s
	var pad := PAD * s
	var side := minf(PORTRAIT * s, size.y - pad * 2.0)
	if is_instance_valid(_portrait):
		_portrait.custom_minimum_size = Vector2.ZERO
		_portrait.position = Vector2(pad, (size.y - side) * 0.5)
		_portrait.size = Vector2(side, side)
	var x := pad + side + 14.0 * s
	var w := maxf(0.0, size.x - x - pad)
	var line := (size.y - pad * 2.0) / 3.0
	_name.add_theme_font_size_override("font_size", UiTheme.pixel_size(NAME_PX * s))
	for l in [_level, _rating]: l.add_theme_font_size_override("font_size", roundi(BODY_PX * s))
	_name.position = Vector2(x, pad)
	_name.size = Vector2(w, line)
	_level.position = Vector2(x, pad + line)
	var level_w: float = _level.get_theme_font("font").get_string_size(_level.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _level.get_theme_font_size("font_size")).x + 6.0 * s
	_level.size = Vector2(minf(level_w, w), line)
	_bar.position = Vector2(x + _level.size.x + 10.0 * s, pad + line + (line - BAR_H * s) * 0.5)
	_bar.size = Vector2(maxf(0.0, w - _level.size.x - 10.0 * s), BAR_H * s)
	_bar.visible = _bar.size.x >= 24.0 * s
	_rating.position = Vector2(x, pad + line * 2.0)
	_rating.size = Vector2(w, line)
