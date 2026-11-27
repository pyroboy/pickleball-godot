extends Control
## The tournament screen (docs/GAME_INTERFACE_UPDATE.md, Screens row 10, Stage 4): the Court 1 Cup
## (scripts/open_play/tournament.gd). Top: COURT 1 CUP, a RATED chip when the cup counts, the
## format line. Scroller: what the cup is (before your first match), your medal (when it is over),
## NEXT OPPONENTS (both players: portrait, name, AI tag, style, level and rating), the bracket (two
## semifinals and the final: pair names, scores, who won in words, your pair marked YOU) and the
## medals (gold / silver / bronze in words). Dock: quiet Back beside the main action, PLAY
## SEMIFINAL / PLAY FINAL, or NEW CUP when the cup is over (START CUP with no cup).
## Event-driven: no _process. No class_name: preload by path.
##
## Owner contract (as court_board.gd): `setup(cup, opts)` then add to the tree; signals
## `play_pressed`, `new_cup_pressed`, `back_requested` (Back, or `_on_close()` from the
## PauseController). cup: a started Tournament or null (the designed state before the first cup).
## opts: {"format": int (MatchFormat id, shown when there is no cup), "rated": bool (no cup)}.

signal play_pressed
signal new_cup_pressed
signal back_requested

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const MatchFormat = preload("res://scripts/match_format.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")

## Every word the screen shows, in one place (the cup's and rounds' names come from tournament.gd).
const WORDS := {
	"title": "COURT 1 CUP",
	"format_line": "Four pairs · Semifinals and final · %s, win by 2",
	"about": "WHAT THE CUP IS",
	"about_lines": [
		"Four pairs from this court play two semifinals, then the final.",
		"Your partner is drawn from the regulars; the other pairs are drawn too.",
		"Win your semifinal to play the final. Gold for the final's winner, silver for the runner-up, bronze for the semifinal losers.",
	],
	"no_cup": "No cup yet. START CUP draws the pairs.",
	"next": "NEXT OPPONENTS",
	"next_round": "%s · %s",
	"your_team": "Your team: %s",
	"level": "AI level %s",
	"rating_line": "%s · %s",
	"levels": ["Easy", "Medium", "Hard"],
	"bracket": "BRACKET",
	"final_tbd": "Winners of the semifinals",
	"not_played": "Not played yet",
	"your_match": "Your match: not played yet",
	"won_by": "%s won %d-%d",
	"pair": "%s & %s",
	"you_tag": "YOU",
	"medals": "MEDALS",
	"medal_row": "%s · %s",
	"your_medal": "YOUR MEDAL",
	"medal_word": {"gold": "GOLD MEDAL", "silver": "SILVER MEDAL", "bronze": "BRONZE MEDAL"},
	"medal_name": {"gold": "Gold", "silver": "Silver", "bronze": "Bronze"},
	"medal_line": {"gold": "You won the final.", "silver": "You lost the final.", "bronze": "You lost your semifinal."},
	"play_semi": "PLAY SEMIFINAL",
	"play_final": "PLAY FINAL",
	"new_cup": "NEW CUP",
	"start_cup": "START CUP",
	"back": "Back",
}

## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone): touch targets >= 85,
## body text >= 27.
const MAIN_HEIGHT := 104.0
const BUTTON_HEIGHT := 88.0
const MAIN_FONT_PX := 36.0
const QUIET_FONT_PX := 27.0
const TITLE_PX := 36.0
const MEDAL_PX := 45.0
const BACK_WIDTH := 200.0

var cup: RefCounted
var options: Dictionary = {}
var _column: VBoxContainer
var _header: HBoxContainer
var _rated_tag: PanelContainer
var _format_line: Label
var _scroll: ScrollContainer
var _body: VBoxContainer
var _dock: HBoxContainer
var _back: Button
var _main: Button
var _buttons: Array[Button] = []
var _fit_pending := false
var _busy := false


func setup(the_cup: RefCounted, opts: Dictionary = {}) -> void:
	cup = the_cup
	options = opts.duplicate(true)
	if is_inside_tree(): refresh()


## "before" (no cup, or none of your matches played yet), "mid", "over".
static func state_of(the_cup: RefCounted) -> String:
	if the_cup == null or not the_cup.is_started(): return "before"
	if the_cup.is_over(): return "over"
	var b: Dictionary = the_cup.bracket()
	for r in b.rounds:
		for m in r.matches:
			if bool(m.has_you) and int(m.winner) >= 0: return "mid"
	return "before"


## The main action's caption for a cup.
static func main_caption(the_cup: RefCounted) -> String:
	if the_cup == null or not the_cup.is_started(): return WORDS.start_cup
	if the_cup.is_over(): return WORDS.new_cup
	return WORDS.play_final if str(the_cup.next_match().get("round_id", "")) == Tournament.ROUND_FINAL else WORDS.play_semi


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
	_header = HBoxContainer.new()
	_header.name = "Header"
	_column.add_child(_header)
	var title := Label.new()
	title.name = "Title"
	title.text = WORDS.title
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	title.set_meta("pixel_px", TITLE_PX)
	UiTheme.use_pixel(title, TITLE_PX)
	_header.add_child(title)
	_rated_tag = CourtBoard.chip(Brand.RATED_TAG, UiTheme.GOLD, UiTheme.GOLD)
	_rated_tag.name = "RatedTag"
	_rated_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_header.add_child(_rated_tag)
	_format_line = CourtBoard.body_label("", UiTheme.BLUE)
	_format_line.name = "FormatLine"
	_column.add_child(_format_line)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_dock = HBoxContainer.new()
	_dock.name = "Dock"
	_column.add_child(_dock)
	_back = _add_button(WORDS.back, _on_back_pressed, BUTTON_HEIGHT, QUIET_FONT_PX)
	UiTheme.make_quiet(_back, UiTheme.BLUE)
	_main = _add_button("", _on_main_pressed, MAIN_HEIGHT, MAIN_FONT_PX)
	_main.name = "Main"
	_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_primary(_main)
	get_viewport().size_changed.connect(_queue_fit)
	refresh()
	_main.grab_focus()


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


## Rebuilds everything from the cup (on setup and after the owner changes the cup).
func refresh() -> void:
	if _body == null: return
	_busy = false
	for b in _buttons: b.disabled = false
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var started: bool = cup != null and cup.is_started()
	var rated: bool = bool(cup.is_rated()) if started else bool(options.get("rated", false))
	_rated_tag.visible = rated
	var fmt: int = int(cup.current_format()) if started else int(options.get("format", MatchFormat.SIDEOUT_7))
	_format_line.text = WORDS.format_line % MatchFormat.display_name(fmt)
	_main.text = main_caption(cup)
	var state := state_of(cup)
	if not started:
		_body.add_child(_about_card())
		_body.add_child(CourtBoard.body_label(WORDS.no_cup, UiTheme.MUTED))
		_queue_fit()
		return
	if state == "over": _body.add_child(_your_medal_card())
	if state == "before": _body.add_child(_about_card())
	if not cup.is_over(): _body.add_child(_next_card())
	_body.add_child(_bracket_section())
	if cup.is_over(): _body.add_child(_medals_section())
	_queue_fit()


func _card(node_name: String, edge: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = node_name
	var style := UiTheme.panel_style()
	style.border_color = edge
	style.border_width_left = 4
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.name = "Box"
	card.add_child(box)
	return card


func _about_card() -> Control:
	var card := _card("About", UiTheme.BLUE)
	var box: VBoxContainer = card.get_node("Box")
	box.add_child(CourtBoard.heading(WORDS.about))
	for line in WORDS.about_lines: box.add_child(CourtBoard.body_label(str(line), UiTheme.INK))
	return card


func _name(id: String) -> String:
	if id == Tournament.YOU: return CourtBoard.WORDS.you
	return str(cup.player(id).get("name", id))


func _pair_text(team: Array) -> String:
	if team.size() < 2: return WORDS.final_tbd
	return WORDS.pair % [_name(str(team[0])), _name(str(team[1]))]


static func level_word(level: int) -> String:
	var levels: Array = WORDS.levels
	return str(levels[clampi(level, 0, levels.size() - 1)])


## The opponent rows: style, AI level and rating ("Power Attacker · AI level Easy · PUPR 3.00").
func _next_card() -> Control:
	var card := _card("NextOpponents", UiTheme.team_text_colour(1))
	var box: VBoxContainer = card.get_node("Box")
	var head := CourtBoard.heading(WORDS.next)
	head.add_theme_color_override("font_color", UiTheme.team_text_colour(1))
	box.add_child(head)
	var nm: Dictionary = cup.next_match()
	var round_name: String = str(Tournament.WORDS.get(str(nm.get("round_id", "")), ""))
	var round_line := CourtBoard.body_label(WORDS.next_round % [Tournament.WORDS.cup, round_name], UiTheme.GOLD)
	round_line.name = "RoundLine"
	box.add_child(round_line)
	for p in cup.opponents_view():
		var row_p: Dictionary = {"id": str(p.id), "name": str(p.name), "look": str(p.look), "is_ai": true,
			"style_name": str(p.style_name),
			"rating_text": WORDS.rating_line % [WORDS.level % level_word(int(p.level)), CourtBoard.regular_rating_text(float(p.rating))]}
		var row := CourtBoard.player_row(row_p, "red")
		row.set_meta("opponent", str(p.id))
		box.add_child(row)
	var team: Label = CourtBoard.body_label(WORDS.your_team % _pair_text(nm.get("team_a", [])), UiTheme.team_text_colour(0))
	team.name = "YourTeam"
	box.add_child(team)
	return card


func _bracket_section() -> Control:
	var box := VBoxContainer.new()
	box.name = "Bracket"
	box.add_child(CourtBoard.heading(WORDS.bracket))
	var b: Dictionary = cup.bracket()
	var rounds: Array = b.rounds
	for r in rounds:
		box.add_child(_round_heading(str(r.name)))
		for m in r.matches: box.add_child(_match_card(m))
	if rounds.size() == 1:
		box.add_child(_round_heading(str(Tournament.WORDS.final)))
		box.add_child(_match_card({"team_a": [], "team_b": [], "score": [], "winner": -1, "has_you": false}))
	return box


func _round_heading(text: String) -> Label:
	var label := CourtBoard.body_label(text, UiTheme.GOLD)
	label.set_meta("round", text)
	return label


## One match: both pairs (YOU tag on yours, the score beside each), then who won in words.
func _match_card(m: Dictionary) -> Control:
	var has_you: bool = bool(m.get("has_you", false))
	var card := _card("Match", UiTheme.ACCENT if has_you else UiTheme.BORDER)
	card.set_meta("match", true)
	var box: VBoxContainer = card.get_node("Box")
	var score: Array = m.get("score", [])
	var w := int(m.get("winner", -1))
	for side in 2:
		var team: Array = m.get("team_a" if side == 0 else "team_b", [])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var ink: Color = UiTheme.INK if w < 0 or w == side else UiTheme.MUTED
		var label := CourtBoard.body_label(_pair_text(team), ink)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		if team.has(Tournament.YOU):
			var tag := CourtBoard.chip(WORDS.you_tag, UiTheme.ACCENT, UiTheme.ACCENT)
			tag.name = "YouTag"
			tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(tag)
		if score.size() == 2:
			var pts := CourtBoard.body_label(str(int(score[side])), ink)
			pts.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(pts)
		box.add_child(row)
	var result: String
	if w >= 0 and score.size() == 2:
		var winner_team: Array = m.team_a if w == 0 else m.team_b
		result = WORDS.won_by % [_pair_text(winner_team), maxi(int(score[0]), int(score[1])), mini(int(score[0]), int(score[1]))]
	elif has_you: result = WORDS.your_match
	else: result = WORDS.not_played
	var line := CourtBoard.body_label(result, UiTheme.BLUE if w >= 0 else UiTheme.MUTED)
	line.name = "Outcome"
	box.add_child(line)
	return card


## Over: the medals by pair, in words (gold colour backs them up).
func _medals_section() -> Control:
	var box := VBoxContainer.new()
	box.name = "Medals"
	box.add_child(CourtBoard.heading(WORDS.medals))
	var b: Dictionary = cup.bracket()
	var rounds: Array = b.rounds
	var rows: Array = []
	if rounds.size() == 2:
		var f: Dictionary = rounds[1].matches[0]
		if int(f.winner) >= 0:
			rows.append([Tournament.MEDAL_GOLD, f.team_a if int(f.winner) == 0 else f.team_b])
			rows.append([Tournament.MEDAL_SILVER, f.team_b if int(f.winner) == 0 else f.team_a])
	for m in rounds[0].matches:
		if int(m.winner) >= 0: rows.append([Tournament.MEDAL_BRONZE, m.team_b if int(m.winner) == 0 else m.team_a])
	for r in rows:
		var line := CourtBoard.body_label(WORDS.medal_row % [WORDS.medal_name[r[0]], _pair_text(r[1])], UiTheme.GOLD)
		line.set_meta("medal", str(r[0]))
		box.add_child(line)
	return box


func _your_medal_card() -> Control:
	var medal: String = cup.medal()
	var card := _card("YourMedal", UiTheme.GOLD)
	var box: VBoxContainer = card.get_node("Box")
	box.add_child(CourtBoard.heading(WORDS.your_medal))
	var word := Label.new()
	word.name = "MedalWord"
	word.text = str(WORDS.medal_word.get(medal, ""))
	word.add_theme_color_override("font_color", UiTheme.GOLD)
	word.set_meta("pixel_px", MEDAL_PX)
	UiTheme.use_pixel(word, MEDAL_PX)
	box.add_child(word)
	box.add_child(CourtBoard.body_label(str(WORDS.medal_line.get(medal, "")), UiTheme.INK))
	return card


# --- Actions -----------------------------------------------------------------------------------

func set_busy(busy: bool) -> void:
	_busy = busy
	for b in _buttons: b.disabled = busy


func _on_main_pressed() -> void:
	if _busy: return
	if cup == null or not cup.is_started() or cup.is_over(): new_cup_pressed.emit()
	else: play_pressed.emit()


func _on_back_pressed() -> void:
	if _busy: return
	back_requested.emit()


## Back from the PauseController (overlay contract).
func _on_close() -> void:
	back_requested.emit()


# --- Layout ------------------------------------------------------------------------------------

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
	_header.add_theme_constant_override("separation", roundi(16 * s))
	_back.custom_minimum_size.x = roundf(BACK_WIDTH * s)
	CourtBoard.apply_sizes(_column, s)
	CourtBoard.place_column(_column, get_viewport(), s)
