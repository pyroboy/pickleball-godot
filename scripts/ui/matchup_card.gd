extends Control
## The matchup (docs/GAME_INTERFACE_UPDATE.md, Screens row 4, Stage 2 form): your team (You and
## the partner drawn at random) against the opponents, each with name, look, style and an AI
## tag; the court and rules line; main action "Tap when ready", disabled with "Loading the
## court…" until `set_ready()`. Shown while the court loads on the title, and ready at once
## between games in the match. Event-driven: no _process. Same owner contract as the board:
## signals `ready_pressed` and `back_requested` (Back button, or `_on_close()`).
## setup(info): {"court": String, "rule": String, "format": int, "team_a": [player, player],
## "team_b": [player, player], "ready": bool, "rated": bool, "stake": String};
## player = {id, name, look, style_name, rating_text}.
## Stage 3 (s3-home): each player's rating beside the style (yours, or Unrated); on a Rated court
## a RATED tag on the title and "Rating at stake" with your rating (or the placement game).
## The rating's words come only from scripts/progress/rating_brand.gd.
## Stage 4 (s4-cup-screens): `info_for_cup` for a Court 1 Cup match; info's optional "round"
## ("Court 1 Cup · Semifinal") shows as a gold line above the rules.

signal ready_pressed
signal back_requested

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const MatchFormat = preload("res://scripts/match_format.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const Pupr = preload("res://scripts/progress/pupr.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")

## Every word the matchup shows, in one place.
const WORDS := {
	"title": "MATCHUP",
	"your_team": "YOUR TEAM",
	"opponents": "OPPONENTS",
	"partner_note": "Partner, drawn at random",
	"vs": "VS",
	"rules": "%s · %s, win by 2 · %s",
	"ready": "Tap when ready",
	"loading": "Loading the court…",
	"loading_pct": "Loading the court… %d%%",
	"is_ready": "The court is ready.",
	"starting": "Going on court…",
	"back": "Back",
	"you_style": "Your own shots",
	"stake": "Rating at stake · %s",
	"stake_rating": "your %s %s",
	"round": "%s · %s",
	"cup_court": "Court 1",
	"cup_rule": "Knockout",
}


## The matchup for the four on court (`four` from OpenPlayCourt.draw_next(), you in team_a).
static func info_for(court: RefCounted, four: Dictionary, format: int, ready: bool) -> Dictionary:
	var data: Dictionary = court.board()
	var view := CourtBoard.you_view()
	var by_id := {CourtBoard.YOU: {"id": CourtBoard.YOU, "name": CourtBoard.WORDS.you, "look": "", "style_name": WORDS.you_style,
		"rating_text": CourtBoard.you_rating_text(view)}}
	for p in data.get("regulars", []):
		var row_p: Dictionary = p.duplicate()
		row_p["rating_text"] = CourtBoard.regular_rating_text(float(p.get("rating", 0.0)))
		by_id[str(p.id)] = row_p
	var team := func(ids: Array) -> Array: return ids.map(func(id): return by_id.get(str(id), {"id": str(id), "name": str(id)}))
	var rated: bool = court.has_method("is_rated") and bool(court.is_rated())
	return {"court": str(data.get("court", "")), "rule": str(data.get("rule", "")), "format": format,
		"team_a": team.call(four.get("team_a", [])), "team_b": team.call(four.get("team_b", [])), "ready": ready,
		"rated": rated, "stake": stake_text(view) if rated else ""}


## The matchup for your next cup match (`four` = cup.next_match(): {round_id, team_a (you first),
## team_b}): the same shape as info_for plus "round" ("Court 1 Cup · Semifinal"), shown above the
## rules line. The court and rule words are the cup's.
static func info_for_cup(cup: RefCounted, four: Dictionary, format: int, ready: bool) -> Dictionary:
	var view := CourtBoard.you_view()
	var you := {"id": CourtBoard.YOU, "name": CourtBoard.WORDS.you, "look": "", "style_name": WORDS.you_style,
		"rating_text": CourtBoard.you_rating_text(view)}
	var player_of := func(id: Variant) -> Dictionary:
		if str(id) == CourtBoard.YOU: return you
		var p: Dictionary = cup.player(str(id))
		if p.is_empty(): return {"id": str(id), "name": str(id)}
		return {"id": str(id), "name": str(p.get("name", id)), "look": str(p.get("look", "")),
			"style_name": str(p.get("style_name", "")), "rating_text": CourtBoard.regular_rating_text(float(p.get("rating", 0.0)))}
	var rated: bool = cup.has_method("is_rated") and bool(cup.is_rated())
	var round_id := str(four.get("round_id", ""))
	return {"court": WORDS.cup_court, "rule": WORDS.cup_rule, "format": format,
		"round": WORDS.round % [str(Tournament.WORDS.cup), str(Tournament.WORDS.get(round_id, round_id))],
		"team_a": (four.get("team_a", []) as Array).map(player_of), "team_b": (four.get("team_b", []) as Array).map(player_of),
		"ready": ready, "rated": rated, "stake": stake_text(view) if rated else ""}


## "Rating at stake · your PUPR 3.47", or "Rating at stake · Placement game 2 of 5" while unrated.
static func stake_text(view: Dictionary) -> String:
	if bool(view.get("unrated", true)):
		var left := clampi(int(view.get("placement_left", Pupr.PLACEMENT_GAMES)), 0, Pupr.PLACEMENT_GAMES)
		var next := clampi(Pupr.PLACEMENT_GAMES - left + 1, 1, Pupr.PLACEMENT_GAMES)
		return WORDS.stake % (Brand.PLACEMENT % [next, Pupr.PLACEMENT_GAMES])
	return WORDS.stake % (WORDS.stake_rating % [Brand.NAME, str(view.get("rating_text", Brand.value_text(float(view.get("rating", 0.0)))))])

const READY_HEIGHT := 104.0
const BUTTON_HEIGHT := 88.0
const READY_FONT_PX := 36.0
const QUIET_FONT_PX := 27.0
const TITLE_PX := 36.0
const BACK_WIDTH := 200.0

var info: Dictionary = {}
var _column: VBoxContainer
var _scroll: ScrollContainer
var _body: VBoxContainer
var _status: Label
var _dock: HBoxContainer
var _back: Button
var _ready_button: Button
var _buttons: Array[Button] = []
var _is_ready := false
var _starting := false
var _fit_pending := false


func setup(matchup: Dictionary) -> void:
	info = matchup.duplicate(true)
	_is_ready = bool(info.get("ready", false))


func is_ready() -> bool:
	return _is_ready


func _ready() -> void:
	theme = UiTheme.create()
	UiTheme.crisp(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color(UiTheme.BACKDROP, 0.96)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	_column = VBoxContainer.new()
	add_child(_column)
	var header := HBoxContainer.new()
	header.name = "Header"
	_column.add_child(header)
	var title := Label.new()
	title.text = WORDS.title
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	title.set_meta("pixel_px", TITLE_PX)
	UiTheme.use_pixel(title, TITLE_PX)
	header.add_child(title)
	if bool(info.get("rated", false)):
		var tag := CourtBoard.chip(Brand.RATED_TAG, UiTheme.GOLD, UiTheme.GOLD)
		tag.name = "RatedTag"
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(tag)
		var stake := CourtBoard.body_label(str(info.get("stake", "")), UiTheme.GOLD)
		stake.name = "Stake"
		_column.add_child(stake)
	if str(info.get("round", "")) != "":
		var round_line := CourtBoard.body_label(str(info.round), UiTheme.GOLD)
		round_line.name = "Round"
		_column.add_child(round_line)
	var rules := CourtBoard.body_label(WORDS.rules % [str(info.get("court", "")), MatchFormat.display_name(int(info.get("format", MatchFormat.SIDEOUT_7))), str(info.get("rule", ""))], UiTheme.BLUE)
	rules.name = "Rules"
	_column.add_child(rules)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_body.add_child(_team_card(WORDS.your_team, info.get("team_a", []), "blue", UiTheme.team_colour(0), true))
	var vs := CourtBoard.heading(WORDS.vs)
	vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs.add_theme_color_override("font_color", UiTheme.INK)
	_body.add_child(vs)
	_body.add_child(_team_card(WORDS.opponents, info.get("team_b", []), "red", UiTheme.team_colour(1), false))
	_status = CourtBoard.body_label("", UiTheme.MUTED)
	_status.name = "Status"
	_column.add_child(_status)
	_dock = HBoxContainer.new()
	_column.add_child(_dock)
	_back = _add_button(WORDS.back, _on_back_pressed, BUTTON_HEIGHT, QUIET_FONT_PX)
	UiTheme.make_quiet(_back, UiTheme.BLUE)
	_ready_button = _add_button(WORDS.ready, _on_ready_pressed, READY_HEIGHT, READY_FONT_PX)
	_ready_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_primary(_ready_button)
	get_viewport().size_changed.connect(_queue_fit)
	_show_state()
	_queue_fit()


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


## A team's card: heading in words (colour backs it up), two player rows; on your team the
## partner row carries the "drawn at random" note.
func _team_card(title: String, players: Array, atlas: String, edge: Color, yours: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "YourTeam" if yours else "Opponents"
	var style := UiTheme.panel_style()
	style.border_color = edge
	style.border_width_left = 4
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	var head := CourtBoard.heading(title)
	head.add_theme_color_override("font_color", UiTheme.team_text_colour(0 if yours else 1))
	box.add_child(head)
	for p in players:
		box.add_child(CourtBoard.player_row(p, atlas))
		if yours and str(p.get("id", "")) != CourtBoard.YOU:
			var note := CourtBoard.body_label(WORDS.partner_note, UiTheme.GOLD)
			note.name = "PartnerNote"
			box.add_child(note)
	return card


## Loading progress 0..1 while the court loads (title only).
func set_progress(value: float) -> void:
	if _is_ready or _status == null: return
	_status.text = WORDS.loading_pct % roundi(clampf(value, 0.0, 1.0) * 100.0)


func set_ready() -> void:
	_is_ready = true
	_show_state()


func _show_state() -> void:
	if _ready_button == null: return
	_ready_button.disabled = not _is_ready or _starting
	_back.disabled = (not _is_ready) or _starting
	if _starting: _status.text = WORDS.starting
	elif _is_ready: _status.text = WORDS.is_ready
	else: _status.text = WORDS.loading
	_status.add_theme_color_override("font_color", UiTheme.ACCENT if _is_ready else UiTheme.MUTED)
	if _is_ready and not _starting: _ready_button.grab_focus()


func _on_ready_pressed() -> void:
	if not _is_ready or _starting: return
	_starting = true
	_show_state()
	ready_pressed.emit()


## The owner calls this when going on court failed and the matchup stays (match side).
func clear_starting() -> void:
	_starting = false
	_show_state()


func _on_back_pressed() -> void:
	if _starting: return
	back_requested.emit()


## Back from the PauseController (title overlay contract). Also while going on court: the
## owner decides (the title keeps its existing loading back for the entry).
func _on_close() -> void:
	back_requested.emit()


func _queue_fit() -> void:
	if _fit_pending or not is_inside_tree(): return
	_fit_pending = true
	call_deferred("_fit")


func _fit() -> void:
	_fit_pending = false
	if _column == null or not is_inside_tree(): return
	var s := CourtBoard.scale_of(get_viewport().get_visible_rect().size)
	theme.default_font_size = roundi(CourtBoard.BODY_PX * s)
	_column.add_theme_constant_override("separation", roundi(12 * s))
	_body.add_theme_constant_override("separation", roundi(14 * s))
	_dock.add_theme_constant_override("separation", roundi(16 * s))
	(_column.get_node("Header") as HBoxContainer).add_theme_constant_override("separation", roundi(16 * s))
	_back.custom_minimum_size.x = roundf(BACK_WIDTH * s)
	CourtBoard.apply_sizes(_column, s)
	CourtBoard.place_column(_column, get_viewport(), s)
