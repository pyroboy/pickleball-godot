extends Control
## The court board (docs/GAME_INTERFACE_UPDATE.md, Screens row 3, Stage 2 form): court name,
## AI level, rule and format; who is here (six AI regulars); the paddle rack in order; who is on
## court; the last results of games you sat out; this game's result on top after your game.
## Main action PLAY (paddle in) docked at the bottom in thumb reach, a quiet Back / Leave court
## beside it. No rating is shown this stage.
##
## Used in two places: inside the title's `_overlay` (a child of the title Control) and on a
## CanvasLayer in the match (scripts/open_play/open_play_match.gd). Event-driven: no _process.
## Owner contract: `setup(court, options)` then add to the tree; signals `play_pressed` and
## `back_requested` (Back button, or `_on_close()` from the PauseController on the title).
## options: {"level": String, "format": int (MatchFormat id), "latest": result Dictionary or {},
## "leave_caption": String}.

signal play_pressed
signal back_requested

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const MatchFormat = preload("res://scripts/match_format.gd")
const CARDS_META := "res://assets/pixel_cards/cards_meta.json"
const YOU := "you"

## Every word the board shows, in one place.
const WORDS := {
	"title": "OPEN PLAY",
	"court_line": "%s · AI level %s",
	"rule_line": "%s · %s, win by 2",
	"here": "WHO IS HERE",
	"here_note": "Six regulars, all AI, all at the same level. Their styles differ.",
	"ai_tag": "AI",
	"you_tag": "YOU",
	"you": "You",
	"rack": "PADDLE RACK",
	"rack_note": "The order of play. The next four go on; partners are drawn at random.",
	"rack_out": "Your paddle is not in yet. PLAY puts it in.",
	"rack_empty": "The rack is empty: everyone is on court.",
	"on_court": "ON COURT",
	"vs": "vs",
	"results": "LAST RESULTS",
	"results_note": "Games you sat out, scores drawn from the players.",
	"results_empty": "No games yet. When the court plays a game without you, its score shows here.",
	"your_game": "YOUR GAME",
	"won": "WON",
	"lost": "LOST",
	"beat": "%s beat %s",
	"score": "%d-%d",
	"pair": "%s & %s",
	"play": "PLAY",
	"back": "Back",
}

## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone): touch targets >= 85,
## body text >= 27.
const PLAY_HEIGHT := 104.0
const BUTTON_HEIGHT := 88.0
const PLAY_FONT_PX := 45.0
const QUIET_FONT_PX := 27.0
const TITLE_PX := 36.0
const HEADING_PX := 27.0
const BODY_PX := 28.0
const SMALL_PX := 27.0
const PORTRAIT_PX := 80.0
const BACK_WIDTH := 200.0

static var _meta_cache: Dictionary = {}

var court: RefCounted
var options: Dictionary = {}
var _backdrop: ColorRect
var _column: VBoxContainer
var _title: Label
var _court_line: Label
var _rule_line: Label
var _scroll: ScrollContainer
var _body: VBoxContainer
var _dock: HBoxContainer
var _back: Button
var _play: Button
var _buttons: Array[Button] = []
var _fit_pending := false
var _busy := false


func setup(open_play_court: RefCounted, opts: Dictionary = {}) -> void:
	court = open_play_court
	options = opts.duplicate(true)
	if is_inside_tree(): refresh()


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
	add_child(_column)
	_title = Label.new()
	_title.text = WORDS.title
	_title.add_theme_color_override("font_color", UiTheme.ACCENT)
	_title.set_meta("pixel_px", TITLE_PX)
	UiTheme.use_pixel(_title, TITLE_PX)
	_column.add_child(_title)
	_court_line = body_label("", UiTheme.INK)
	_column.add_child(_court_line)
	_rule_line = body_label("", UiTheme.BLUE)
	_column.add_child(_rule_line)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_dock = HBoxContainer.new()
	_column.add_child(_dock)
	_back = _add_button(str(options.get("leave_caption", WORDS.back)), _on_back_pressed, BUTTON_HEIGHT, QUIET_FONT_PX)
	UiTheme.make_quiet(_back, UiTheme.BLUE)
	_play = _add_button(WORDS.play, _on_play_pressed, PLAY_HEIGHT, PLAY_FONT_PX)
	_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_primary(_play)
	_dock.alignment = BoxContainer.ALIGNMENT_END
	get_viewport().size_changed.connect(_queue_fit)
	refresh()
	_play.grab_focus()


func _add_button(caption: String, action: Callable, height: float, font_px: float) -> Button:
	var button := Button.new()
	button.text = caption
	button.add_theme_font_override("font", UiTheme.pixel_font())
	button.set_meta("height", height)
	button.set_meta("font_px", font_px)
	button.pressed.connect(action)
	_dock.add_child(button)
	_buttons.append(button)
	return button


## Rebuilds the sections from the court's board(). Called on setup and when shown again.
func refresh() -> void:
	if _body == null: return
	_busy = false
	for button in _buttons: button.disabled = false
	if _back != null: _back.text = str(options.get("leave_caption", WORDS.back))
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var data: Dictionary = court.board() if court != null else {}
	var level: String = str(options.get("level", "Easy"))
	var fmt: int = int(options.get("format", MatchFormat.SIDEOUT_7))
	_court_line.text = WORDS.court_line % [str(data.get("court", "")), level]
	_rule_line.text = WORDS.rule_line % [str(data.get("rule", "")), MatchFormat.display_name(fmt)]
	var names := names_by_id(data)
	var latest: Dictionary = options.get("latest", {})
	if not latest.is_empty(): _body.add_child(_your_game_card(latest, names))
	_build_here(data)
	_build_rack(data, names)
	_build_on_court(data, names)
	_build_results(data, names)
	_queue_fit()


func _build_here(data: Dictionary) -> void:
	_body.add_child(heading(WORDS.here))
	_body.add_child(body_label(WORDS.here_note, UiTheme.MUTED))
	for p in data.get("regulars", []):
		_body.add_child(player_row(p, "blue"))


func _build_rack(data: Dictionary, names: Dictionary) -> void:
	_body.add_child(heading(WORDS.rack))
	_body.add_child(body_label(WORDS.rack_note, UiTheme.MUTED))
	var rack: Array = data.get("rack", [])
	var flow := HFlowContainer.new()
	flow.name = "Rack"
	for i in rack.size():
		var id: String = str(rack[i])
		flow.add_child(chip("%d  %s" % [i + 1, names.get(id, id)], UiTheme.ACCENT if id == YOU else UiTheme.BORDER, UiTheme.ACCENT if id == YOU else UiTheme.INK))
	if rack.is_empty(): _body.add_child(body_label(WORDS.rack_empty, UiTheme.MUTED))
	else: _body.add_child(flow)
	var you_in: bool = rack.has(YOU) or _on_court_ids(data).has(YOU)
	if not you_in: _body.add_child(body_label(WORDS.rack_out, UiTheme.GOLD))


func _build_on_court(data: Dictionary, names: Dictionary) -> void:
	_body.add_child(heading(WORDS.on_court))
	var four: Dictionary = data.get("on_court", {})
	var line := body_label("%s  %s  %s" % [pair_text(four.get("team_a", []), names), WORDS.vs, pair_text(four.get("team_b", []), names)], UiTheme.INK)
	line.name = "OnCourt"
	_body.add_child(line)


func _build_results(data: Dictionary, names: Dictionary) -> void:
	_body.add_child(heading(WORDS.results))
	var shown := 0
	var results: Array = data.get("results", [])
	for i in range(results.size() - 1, -1, -1):
		var r: Dictionary = results[i]
		if (r.get("team_a", []) + r.get("team_b", [])).has(YOU): continue
		if shown == 0: _body.add_child(body_label(WORDS.results_note, UiTheme.MUTED))
		var line := body_label(result_text(r, names), UiTheme.INK)
		line.set_meta("result", true)
		_body.add_child(line)
		shown += 1
	if shown == 0:
		var empty := body_label(WORDS.results_empty, UiTheme.MUTED)
		empty.name = "ResultsEmpty"
		_body.add_child(empty)


## This game's result, on top after your game: WON / LOST in words and colour, who played.
func _your_game_card(r: Dictionary, names: Dictionary) -> Control:
	var you_won := int(r.get("winner", 1)) == 0
	var colour: Color = UiTheme.ACCENT if you_won else UiTheme.RED
	var card := PanelContainer.new()
	card.name = "YourGame"
	var style := UiTheme.panel_style()
	style.border_color = colour
	style.border_width_left = 4
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	card.add_child(box)
	var score: Array = r.get("score", [0, 0])
	var head := Label.new()
	head.text = "%s · %s %s" % [WORDS.your_game, WORDS.won if you_won else WORDS.lost, WORDS.score % [int(score[0]), int(score[1])]]
	head.add_theme_color_override("font_color", colour)
	head.set_meta("pixel_px", HEADING_PX)
	UiTheme.use_pixel(head, HEADING_PX)
	box.add_child(head)
	box.add_child(body_label(result_text(r, names), UiTheme.INK))
	return card


# --- Shared parts (the matchup card uses them too) -------------------------------------------

static func names_by_id(data: Dictionary) -> Dictionary:
	var out := {YOU: WORDS.you}
	for p in data.get("regulars", []): out[str(p.id)] = str(p.name)
	return out


static func pair_text(team: Array, names: Dictionary) -> String:
	if team.size() < 2: return "—"
	return WORDS.pair % [names.get(str(team[0]), str(team[0])), names.get(str(team[1]), str(team[1]))]


## "Mara & Dex beat Lito & June 7-4" (winners first; score winner first).
static func result_text(r: Dictionary, names: Dictionary) -> String:
	var a := pair_text(r.get("team_a", []), names)
	var b := pair_text(r.get("team_b", []), names)
	var score: Array = r.get("score", [0, 0])
	var hi := maxi(int(score[0]), int(score[1]))
	var lo := mini(int(score[0]), int(score[1]))
	var line: String = WORDS.beat % ([a, b] if int(r.get("winner", 0)) == 0 else [b, a])
	return "%s  %s" % [line, WORDS.score % [hi, lo]]


static func _on_court_ids(data: Dictionary) -> Array:
	var four: Dictionary = data.get("on_court", {})
	return four.get("team_a", []) + four.get("team_b", [])


static func body_label(text: String, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", colour)
	label.set_meta("body_px", BODY_PX)
	return label


static func heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", UiTheme.GOLD)
	label.set_meta("pixel_px", HEADING_PX)
	UiTheme.use_pixel(label, HEADING_PX)
	return label


## A small plate with one word or two (rack slots, AI / YOU tags). Text always says it.
static func chip(text: String, edge: Color, ink: Color) -> PanelContainer:
	var plate := PanelContainer.new()
	var style := UiTheme.pill_style()
	style.border_color = edge
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.set_content_margin_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	plate.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", ink)
	label.set_meta("body_px", SMALL_PX)
	plate.add_child(label)
	return plate


## One player: look portrait (the head cell of the look's card atlas, team colour `team`
## "blue" / "red"), name, style name, and an AI or YOU tag. p: {name, look, style_name, is_ai}.
static func player_row(p: Dictionary, team: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.set_meta("player", str(p.get("name", "")))
	var is_you: bool = str(p.get("id", "")) == YOU
	var face := portrait(str(p.get("look", "")), team)
	if face != null: row.add_child(face)
	else: row.add_child(_blank_face(is_you))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	var name_label := body_label(str(p.get("name", "")), UiTheme.INK)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	text.add_child(name_label)
	var style_text: String = str(p.get("style_name", ""))
	if not style_text.is_empty():
		var style_label := body_label(style_text, UiTheme.MUTED)
		style_label.set_meta("body_px", SMALL_PX)
		text.add_child(style_label)
	row.add_child(text)
	var tag := chip(WORDS.you_tag if is_you else WORDS.ai_tag, UiTheme.ACCENT if is_you else UiTheme.BLUE, UiTheme.ACCENT if is_you else UiTheme.BLUE)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tag)
	return row


static func _blank_face(is_you: bool) -> Control:
	var plate := chip(WORDS.you_tag if is_you else "?", UiTheme.ACCENT if is_you else UiTheme.BORDER, UiTheme.ACCENT if is_you else UiTheme.MUTED)
	plate.custom_minimum_size = Vector2(PORTRAIT_PX, PORTRAIT_PX)
	plate.set_meta("portrait", true)
	(plate.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	(plate.get_child(0) as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return plate


## The head cell (front view, column 0) of a look's card atlas, or null when the look is unknown.
static func portrait(look: String, team: String) -> Control:
	if _meta_cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARDS_META))
		_meta_cache = parsed if parsed is Dictionary else {"profiles": {}}
	var profile: Variant = _meta_cache.get("profiles", {}).get(look, null)
	if not profile is Dictionary: return null
	var path: String = str(profile.get("textures", {}).get(team, ""))
	if path.is_empty() or not ResourceLoader.exists(path): return null
	var atlas_source: Texture2D = load(path)
	if atlas_source == null: return null
	var grid: Dictionary = profile.get("grid", _meta_cache)
	var cell: Array = grid.get("cell", [40, 40])
	var row: int = int(grid.get("parts", {}).get("head", {}).get("row", 0))
	var atlas := AtlasTexture.new()
	atlas.atlas = atlas_source
	atlas.region = Rect2(0, row * int(cell[1]), int(cell[0]), int(cell[1]))
	var plate := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = UiTheme.SURFACE
	style.anti_aliasing = false
	UiTheme.cut_corners(style, 6)
	plate.add_theme_stylebox_override("panel", style)
	plate.set_meta("portrait", true)
	plate.custom_minimum_size = Vector2(PORTRAIT_PX, PORTRAIT_PX)
	var face := TextureRect.new()
	face.texture = atlas
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.add_child(face)
	return plate


## Font sizes and sizes for scale s (1.0 at 720 wide), applied to a subtree once per fit.
static func apply_sizes(node: Node, s: float) -> void:
	for child in node.get_children():
		if child is Label:
			if child.has_meta("pixel_px"): child.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(child.get_meta("pixel_px")) * s))
			else: child.add_theme_font_size_override("font_size", maxi(14, roundi(float(child.get_meta("body_px", BODY_PX)) * s)))
		if child is Control and child.has_meta("portrait"):
			child.custom_minimum_size = Vector2.ONE * roundf(PORTRAIT_PX * s)
		if child is Button:
			child.custom_minimum_size.y = ceilf(float(child.get_meta("height", BUTTON_HEIGHT)) * s)
			child.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(child.get_meta("font_px", QUIET_FONT_PX)) * s))
		apply_sizes(child, s)


## Scale for a portrait canvas (1.0 at 720 x 1280); landscape Mac windows keep a 720-unit column.
static func scale_of(view: Vector2) -> float:
	return clampf(minf(view.x / Layout.REFERENCE_WIDTH, view.y / 1280.0), 0.4, 2.0)


## Places `column` inside the safe area: width up to 680, the dock at the bottom.
static func place_column(column: Control, viewport: Viewport, s: float) -> void:
	var safe := Layout.safe_rect(viewport)
	var width := minf(safe.size.x - 40.0 * s, 680.0 * s)
	var top := safe.position.y + 24.0 * s
	var bottom := safe.end.y - 24.0 * s
	column.position = Vector2(floorf(safe.position.x + (safe.size.x - width) * 0.5), floorf(top))
	column.size = Vector2(width, maxf(1.0, bottom - top))


func _queue_fit() -> void:
	if _fit_pending or not is_inside_tree(): return
	_fit_pending = true
	call_deferred("_fit")


func _fit() -> void:
	_fit_pending = false
	if _column == null or not is_inside_tree(): return
	var s := scale_of(get_viewport().get_visible_rect().size)
	theme.default_font_size = roundi(BODY_PX * s)
	_column.add_theme_constant_override("separation", roundi(12 * s))
	_body.add_theme_constant_override("separation", roundi(14 * s))
	_dock.add_theme_constant_override("separation", roundi(16 * s))
	_back.custom_minimum_size.x = roundf(BACK_WIDTH * s)
	apply_sizes(_column, s)
	place_column(_column, get_viewport(), s)


func set_busy(busy: bool) -> void:
	_busy = busy
	for button in _buttons: button.disabled = busy


func _on_play_pressed() -> void:
	if _busy: return
	play_pressed.emit()


func _on_back_pressed() -> void:
	if _busy: return
	back_requested.emit()


## Back from the PauseController (title overlay contract).
func _on_close() -> void:
	back_requested.emit()
