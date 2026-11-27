extends Control
## The court board (docs/GAME_INTERFACE_UPDATE.md, Screens row 3, Stage 2 form): court name,
## AI level, rule and format; who is here (six AI regulars); the paddle rack in order; who is on
## court; the last results of games you sat out; this game's result on top after your game.
## Main action PLAY (paddle in) docked at the bottom in thumb reach, a quiet Back / Leave court
## beside it. Stage 3 (s3-home): the top bar (player card -> You, Settings) at the top of the
## safe area, a RATED tag on the header while the court is Rated, the regulars' rating beside
## their style (and yours, or Unrated, on the YOU row), a TODAY card (games and wins today from
## the play log) and the Rec / Rated switch above PLAY, remembered in the profile
## ("open_play_rated") and applied with court.set_rated() before every draw. The rating's name
## and tags come only from scripts/progress/rating_brand.gd. You and Settings open on the board
## itself (its own child), so they work the same on the title and in the match.
##
## Used in two places: inside the title's `_overlay` (a child of the title Control) and on a
## CanvasLayer in the match (scripts/open_play/open_play_match.gd). Event-driven: no _process.
## Owner contract: `setup(court, options)` then add to the tree; signals `play_pressed` and
## `back_requested` (Back button, or `_on_close()` from the PauseController on the title).
## options: {"level": String, "format": int (MatchFormat id), "latest": result Dictionary or {},
## "leave_caption": String, "top_bar": bool (default true), "tab_bar": bool (default false),
## "in_match": bool (default false, forwarded to You)}.
##
## Stage 4 (s4-court-board): the court rule switch (Split = winners stay and split, today's rule,
## the default; Challenge = challenge court) just above the Rec / Rated switch, remembered in the
## profile (RULE_KEY) and applied with court.set_rule() when the board opens, on every toggle and
## on PLAY; under Challenge a REIGN card (the pair on top and its wins in a row) and your best
## reign; TODAY adds the daily challenge and the first-win bonus (ProgressService.view().daily,
## local date); a quiet gold Tournament entry (signal `tournament_pressed`: the owner opens the
## cup); option "tab_bar" docks the Play · You · Locker tab bar under PLAY (signal
## `tab_pressed(id)` for "you" and "locker"); You opened here re-emits its `shot_action`.

signal play_pressed
signal back_requested
signal tournament_pressed
signal tab_pressed(id: String)
signal shot_action(kind: String, key: String, speed: float)

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const MatchFormat = preload("res://scripts/match_format.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const ProgressBook = preload("res://scripts/progress/progress_book.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const RatingBadge = preload("res://scripts/ui/rating_badge.gd")
const OpenPlayCourt = preload("res://scripts/open_play/open_play_court.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")
const ProgressService = preload("res://scripts/progress/progress_service.gd")
const Locker = preload("res://scripts/progress/locker.gd")
const PlayerName = preload("res://scripts/progress/player_name.gd")
## Loaded at use time: the top bar and You preload this file (a preload here would be a cycle);
## the settings panel names the Settings autoload, which a tool script's preload cannot see.
const SETTINGS_PANEL_PATH := "res://scripts/ui/settings_panel.gd"
const TOP_BAR_PATH := "res://scripts/ui/top_bar.gd"
const YOU_SCREEN_PATH := "res://scripts/ui/you_screen.gd"
const TAB_BAR_PATH := "res://scripts/ui/tab_bar.gd"      # it preloads this file
const CARDS_META := "res://assets/pixel_cards/cards_meta.json"
const YOU := "you"
## The profile key that remembers the Rec / Rated switch.
const RATED_KEY := "open_play_rated"
## The profile key that remembers the court rule switch (0 = split, today's rule; 1 = challenge).
const RULE_KEY := "open_play_rule"
## The profile key where the cup screens keep the active tournament (Tournament.to_dict()).
const CUP_KEY := "cup_active"

## Every word the board shows, in one place.
const WORDS := {
	"title": "OPEN PLAY",
	"court_line": "%s · AI level %s",
	"court_line_rated": "%s · Each regular plays at their own level",
	"rule_line": "%s · %s, win by 2",
	"here": "WHO IS HERE",
	"here_note": "Six regulars, all AI, all at the same level. Their styles differ.",
	"here_note_rated": "Six regulars, all AI, each at their own level. Their styles differ.",
	"you_style": "Your own shots",
	"style_rating": "%s · %s",
	"rating": "%s %s",
	"today": "TODAY",
	"today_empty": "No games yet today",
	"today_line": "%d %s · %d %s",
	"game": "game",
	"games": "games",
	"win": "win",
	"wins": "wins",
	"rec": "Rec",
	"rated": "Rated",
	"rec_note": "Rec · nothing counts",
	"rated_note": "Rated · Real speed, counts for %s",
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
	"split": "Split",
	"challenge": "Challenge",
	"split_note": "Winners stay and split, off after two games",
	"challenge_note": "Challenge court: winners stay together until beaten",
	"reign_line": "REIGN · %s · %d %s in a row",
	"reign_empty": "No reign yet: win to start one",
	"best_reign": "Your best reign: %d %s",
	"best_reign_empty": "Your best reign: none yet. Hold the court to set one.",
	"daily": "Today's challenge: %s · %s",
	"daily_done": "Done",
	"daily_not_yet": "Not yet",
	"first_win_open": "First win today: double Level progress",
	"first_win_claimed": "First win bonus claimed today",
	"tournament": "Tournament",
	"cup_default": "Court 1 Cup · four pairs from this court",
	"cup_next": "%s · %s next: %s vs %s",
	"levels": ["Easy", "Medium", "Hard"],     # gameplay.difficulty 0..2, as the owners name them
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
var _top_bar: Control
var _rated_tag: PanelContainer
var _switch: VBoxContainer
var _rec_button: Button
var _rated_button: Button
var _switch_note: Label
var _rated := false
var _rule_switch: VBoxContainer
var _split_button: Button
var _challenge_button: Button
var _rule_note: Label
var _rule := OpenPlayCourt.RULE_SPLIT
var _tournament: Button
var _tabs: Control
## Tests may point You at another script (one with the Stage 4 You contract); null = YOU_SCREEN_PATH.
var you_script: Script = null
var _sub: Node                       # You or Settings, opened on the board (one at a time)


func setup(open_play_court: RefCounted, opts: Dictionary = {}) -> void:
	court = open_play_court
	options = opts.duplicate(true)
	if is_inside_tree():
		if court != null: court.set_rule(_rule)
		refresh()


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
	_rated = bool(PlayerProfile.get_value(RATED_KEY, false))
	if court != null: court.set_rated(_rated)
	_rule = saved_rule()
	if court != null: court.set_rule(_rule)
	if bool(options.get("top_bar", true)):
		_top_bar = load(TOP_BAR_PATH).new()
		_top_bar.name = "TopBar"
		_top_bar.set_meta("own_sizes", true)
		_top_bar.setup(you_view(), {"show_settings": true, "looks_dot": not bool(options.get("tab_bar", false))})
		_top_bar.you_pressed.connect(open_you)
		_top_bar.settings_pressed.connect(open_settings)
		_column.add_child(_top_bar)
	var header := HBoxContainer.new()
	header.name = "Header"
	_column.add_child(header)
	_title = Label.new()
	_title.text = WORDS.title
	_title.add_theme_color_override("font_color", UiTheme.ACCENT)
	_title.set_meta("pixel_px", TITLE_PX)
	UiTheme.use_pixel(_title, TITLE_PX)
	header.add_child(_title)
	_rated_tag = chip(Brand.RATED_TAG, UiTheme.GOLD, UiTheme.GOLD)
	_rated_tag.name = "RatedTag"
	_rated_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_rated_tag)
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
	_build_rule_switch()
	_build_switch()
	_dock = HBoxContainer.new()
	_column.add_child(_dock)
	_back = _add_button(str(options.get("leave_caption", WORDS.back)), _on_back_pressed, BUTTON_HEIGHT, QUIET_FONT_PX)
	UiTheme.make_quiet(_back, UiTheme.BLUE)
	_play = _add_button(WORDS.play, _on_play_pressed, PLAY_HEIGHT, PLAY_FONT_PX)
	_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_primary(_play)
	_dock.alignment = BoxContainer.ALIGNMENT_END
	if bool(options.get("tab_bar", false)):
		_tabs = load(TAB_BAR_PATH).new()
		_tabs.name = "TabBar"
		_tabs.set_meta("own_sizes", true)
		_tabs.setup("play", tab_dots())
		_tabs.tab_pressed.connect(_on_tab)
		_column.add_child(_tabs)
	get_viewport().size_changed.connect(_queue_fit)
	refresh()
	_play.grab_focus()


func _add_button(caption: String, action: Callable, height: float, font_px: float, parent: Node = null) -> Button:
	var button := Button.new()
	button.text = caption
	button.add_theme_font_override("font", UiTheme.pixel_font())
	button.set_meta("height", height)
	button.set_meta("font_px", font_px)
	button.pressed.connect(action)
	(parent if parent != null else _dock).add_child(button)
	_buttons.append(button)
	return button


## The Rec / Rated switch above PLAY: two segments, the chosen one filled; the line under it says
## in words which court this is (colour never carries it alone).
func _build_switch() -> void:
	_switch = VBoxContainer.new()
	_switch.name = "RatedSwitch"
	_column.add_child(_switch)
	var row := HBoxContainer.new()
	row.name = "Segments"
	_switch.add_child(row)
	_rec_button = _add_button(WORDS.rec, func() -> void: set_rated(false), BUTTON_HEIGHT, QUIET_FONT_PX, row)
	_rec_button.name = "Rec"
	_rated_button = _add_button(WORDS.rated, func() -> void: set_rated(true), BUTTON_HEIGHT, QUIET_FONT_PX, row)
	_rated_button.name = "Rated"
	for b in [_rec_button, _rated_button]: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_switch_note = body_label("", UiTheme.INK)
	_switch_note.name = "SwitchNote"
	_switch.add_child(_switch_note)


## The court rule switch (Split / Challenge), built like the Rec / Rated one; the line under it
## says the rule in words.
func _build_rule_switch() -> void:
	_rule_switch = VBoxContainer.new()
	_rule_switch.name = "RuleSwitch"
	_column.add_child(_rule_switch)
	var row := HBoxContainer.new()
	row.name = "Segments"
	_rule_switch.add_child(row)
	_split_button = _add_button(WORDS.split, func() -> void: set_rule(OpenPlayCourt.RULE_SPLIT), BUTTON_HEIGHT, QUIET_FONT_PX, row)
	_split_button.name = "Split"
	_challenge_button = _add_button(WORDS.challenge, func() -> void: set_rule(OpenPlayCourt.RULE_CHALLENGE), BUTTON_HEIGHT, QUIET_FONT_PX, row)
	_challenge_button.name = "Challenge"
	for b in [_split_button, _challenge_button]: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rule_note = body_label("", UiTheme.INK)
	_rule_note.name = "RuleNote"
	_rule_switch.add_child(_rule_note)


## The saved court rule (anything but RULE_CHALLENGE reads as split, today's rule).
static func saved_rule() -> int:
	var v: Variant = PlayerProfile.get_value(RULE_KEY, OpenPlayCourt.RULE_SPLIT)
	return OpenPlayCourt.RULE_CHALLENGE if typeof(v) in [TYPE_INT, TYPE_FLOAT] and int(v) == OpenPlayCourt.RULE_CHALLENGE else OpenPlayCourt.RULE_SPLIT


## Split (RULE_SPLIT) or Challenge (RULE_CHALLENGE): remembered in the profile, applied to the
## court now (it takes effect when the game on court ends) and shown on the board.
func set_rule(r: int) -> void:
	if _busy: return
	_rule = OpenPlayCourt.RULE_CHALLENGE if r == OpenPlayCourt.RULE_CHALLENGE else OpenPlayCourt.RULE_SPLIT
	if court != null: court.set_rule(_rule)
	if saved_rule() != _rule: PlayerProfile.set_value(RULE_KEY, _rule)
	refresh()


func current_rule() -> int:
	return _rule


func _show_rule() -> void:
	if _rule_switch == null: return
	var challenge := _rule == OpenPlayCourt.RULE_CHALLENGE
	_rule_note.text = WORDS.challenge_note if challenge else WORDS.split_note
	for pair in [[_split_button, not challenge], [_challenge_button, challenge]]:
		var b: Button = pair[0]
		if pair[1]: _fill_segment(b)
		else: UiTheme.make_quiet(b, UiTheme.BLUE)


## Rec (false) or Rated (true): remembered in the profile, applied to the court now (the next
## lineup carries it), and shown on the header, the switch and the header line.
func set_rated(on: bool) -> void:
	if _busy: return
	_rated = on
	if court != null: court.set_rated(on)
	if bool(PlayerProfile.get_value(RATED_KEY, false)) != on: PlayerProfile.set_value(RATED_KEY, on)
	_show_rated()


func is_rated() -> bool:
	return _rated


func _show_rated() -> void:
	if _switch == null: return
	_rated_tag.visible = _rated
	_switch_note.text = WORDS.rated_note % Brand.NAME if _rated else WORDS.rec_note
	_switch_note.add_theme_color_override("font_color", UiTheme.GOLD if _rated else UiTheme.INK)
	for pair in [[_rec_button, not _rated], [_rated_button, _rated]]:
		var b: Button = pair[0]
		if pair[1]: _fill_segment(b)
		else: UiTheme.make_quiet(b, UiTheme.BLUE)
	var data: Dictionary = court.board() if court != null else {}
	var level: String = str(options.get("level", "Easy"))
	_court_line.text = WORDS.court_line_rated % str(data.get("court", "")) if _rated else WORDS.court_line % [str(data.get("court", "")), level]
	var note: Node = _body.find_child("HereNote", false, false)
	if note is Label: (note as Label).text = WORDS.here_note_rated if _rated else WORDS.here_note


## The chosen segment: a blue plate with dark ink (lime stays the main action's).
static func _fill_segment(b: Button) -> void:
	b.add_theme_stylebox_override("normal", UiTheme.button_style(UiTheme.BLUE))
	b.add_theme_stylebox_override("hover", UiTheme.button_style(UiTheme.BLUE.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", UiTheme.button_style(UiTheme.BLUE.darkened(0.08), true))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, UiTheme.PANEL)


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
	var fmt: int = int(options.get("format", MatchFormat.SIDEOUT_7))
	_rule_line.text = WORDS.rule_line % [str(data.get("rule", "")), MatchFormat.display_name(fmt)]
	var names := names_by_id(data)
	var progress: Dictionary = ProgressService.view()
	var latest: Dictionary = options.get("latest", {})
	if not latest.is_empty(): _body.add_child(_your_game_card(latest, names))
	_body.add_child(_today_card(progress))
	_body.add_child(_cup_entry())
	_build_here(data)
	if int(data.get("rule_id", OpenPlayCourt.RULE_SPLIT)) == OpenPlayCourt.RULE_CHALLENGE:
		_body.add_child(_reign_card(data, names, progress))
	_build_rack(data, names)
	_build_on_court(data, names)
	_build_results(data, names)
	if _top_bar != null: _top_bar.refresh()
	if _tabs != null: _tabs.set_dots(tab_dots())
	_show_rule()
	_show_rated()
	_queue_fit()


func _build_here(data: Dictionary) -> void:
	_body.add_child(heading(WORDS.here))
	var note := body_label(WORDS.here_note, UiTheme.MUTED)
	note.name = "HereNote"
	_body.add_child(note)
	_body.add_child(player_row(you_player(), "blue"))
	for p in data.get("regulars", []):
		var row_p: Dictionary = p.duplicate()
		row_p["rating_text"] = regular_rating_text(float(p.get("rating", 0.0)))
		_body.add_child(player_row(row_p, "blue"))


## TODAY: games and wins today (finished matches in the play log, today's local date), or the
## designed empty state.
func _today_card(progress: Dictionary = {}) -> Control:
	var card := PanelContainer.new()
	card.name = "Today"
	var style := UiTheme.panel_style()
	style.border_color = UiTheme.BLUE
	style.border_width_left = 4
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	card.add_child(box)
	box.add_child(heading(WORDS.today))
	var n := today_counts(PlayerProfile.read_play_log(), Time.get_date_string_from_system())
	var line := body_label(today_text(n) if int(n.games) > 0 else WORDS.today_empty, UiTheme.INK if int(n.games) > 0 else UiTheme.MUTED)
	line.name = "TodayLine"
	box.add_child(line)
	var daily: Dictionary = progress.get("daily", {})
	if not str(daily.get("text", "")).is_empty():
		var done := bool(daily.get("done", false))
		var d := body_label(daily_text(daily), UiTheme.ACCENT if done else UiTheme.INK)
		d.name = "DailyLine"
		box.add_child(d)
		var claimed := bool(daily.get("first_win_claimed", false))
		var f := body_label(first_win_text(daily), UiTheme.MUTED if claimed else UiTheme.GOLD)
		f.name = "FirstWinLine"
		box.add_child(f)
	return card


## "Today's challenge: Play a 10-shot rally · Not yet" (done said in words, not colour alone).
static func daily_text(daily: Dictionary) -> String:
	return WORDS.daily % [str(daily.get("text", "")), WORDS.daily_done if bool(daily.get("done", false)) else WORDS.daily_not_yet]


static func first_win_text(daily: Dictionary) -> String:
	return WORDS.first_win_claimed if bool(daily.get("first_win_claimed", false)) else WORDS.first_win_open


## The Tournament entry: a quiet gold button and one line (your active cup's next round, else
## what the cup is). The board only emits `tournament_pressed`; the owner opens the cup.
func _cup_entry() -> Control:
	var box := VBoxContainer.new()
	box.name = "Cup"
	_tournament = Button.new()
	_tournament.name = "Tournament"
	_tournament.text = WORDS.tournament
	_tournament.add_theme_font_override("font", UiTheme.pixel_font())
	_tournament.set_meta("height", BUTTON_HEIGHT)
	_tournament.set_meta("font_px", QUIET_FONT_PX)
	_tournament.disabled = _busy
	UiTheme.make_quiet(_tournament, UiTheme.GOLD)
	_tournament.pressed.connect(_on_tournament_pressed)
	box.add_child(_tournament)
	var line := body_label(cup_line(PlayerProfile.get_value(CUP_KEY, {})), UiTheme.MUTED)
	line.name = "CupLine"
	box.add_child(line)
	return box


## The line under Tournament: "Court 1 Cup · Semifinal next: You & Mara vs Lito & June" for an
## active cup with a match for you, else WORDS.cup_default.
static func cup_line(saved: Variant) -> String:
	var cup: RefCounted = Tournament.from_dict(saved)
	if cup == null or cup.is_over(): return WORDS.cup_default
	var next: Dictionary = cup.next_match()
	if next.is_empty(): return WORDS.cup_default
	var b: Dictionary = cup.bracket()
	var round_name := str(Tournament.WORDS.get(str(next.get("round_id", "")), ""))
	var names := {}
	for id in next.team_a + next.team_b: names[str(id)] = str(cup.player(str(id)).get("name", id))
	return WORDS.cup_next % [str(b.get("name", Tournament.WORDS.cup)), round_name, pair_text(next.team_a, names), pair_text(next.team_b, names)]


## Challenge court: the pair on top and its wins in a row (or the empty state), and your best.
func _reign_card(data: Dictionary, names: Dictionary, progress: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.name = "Reign"
	var style := UiTheme.panel_style()
	style.border_color = UiTheme.GOLD
	style.border_width_left = 4
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	card.add_child(box)
	var line := body_label(reign_text(data.get("reign", {}), names), UiTheme.INK)
	line.name = "ReignLine"
	box.add_child(line)
	var best := maxi(int((progress.get("king", {}) as Dictionary).get("best_reign", 0)), int(data.get("best_reign", 0)))
	var b := body_label(best_reign_text(best), UiTheme.GOLD if best > 0 else UiTheme.MUTED)
	b.name = "BestReign"
	box.add_child(b)
	return card


## "REIGN · Mara & Dex · 3 wins in a row", or the empty state.
static func reign_text(reign: Variant, names: Dictionary) -> String:
	if not reign is Dictionary or (reign as Dictionary).get("team", []).size() < 2 or int(reign.get("games", 0)) <= 0:
		return WORDS.reign_empty
	var n := int(reign.games)
	return WORDS.reign_line % [pair_text(reign.team, names), n, WORDS.win if n == 1 else WORDS.wins]


static func best_reign_text(best: int) -> String:
	if best <= 0: return WORDS.best_reign_empty
	return WORDS.best_reign % [best, WORDS.win if best == 1 else WORDS.wins]


## Tab bar dots: You = new shots + new badges, Locker = new looks (red_dot.gd says the count).
static func tab_dots() -> Dictionary:
	var level := int(you_view().get("level", 1))
	return {"you": ProgressService.new_items("shots").size() + ProgressService.new_items("badges").size(),
		"locker": Locker.new_looks(level).size()}


func _on_tab(id: String) -> void:
	if _busy or is_instance_valid(_sub) or id == "play": return
	tab_pressed.emit(id)


func _on_tournament_pressed() -> void:
	if _busy or is_instance_valid(_sub): return
	tournament_pressed.emit()


## {games, wins} today from play-log lines: event "match", ended "finished", date on `today`
## ("YYYY-MM-DD", the local date; the log's date is local ISO).
static func today_counts(log: Array, today: String) -> Dictionary:
	var games := 0
	var wins := 0
	for e in log:
		if not e is Dictionary: continue
		if str(e.get("event", "")) != "match" or str(e.get("ended", "")) != "finished": continue
		if not str(e.get("date", "")).begins_with(today): continue
		games += 1
		if str(e.get("result", "")) == "win": wins += 1
	return {"games": games, "wins": wins}


static func today_text(n: Dictionary) -> String:
	var g := int(n.get("games", 0))
	var w := int(n.get("wins", 0))
	return WORDS.today_line % [g, WORDS.game if g == 1 else WORDS.games, w, WORDS.win if w == 1 else WORDS.wins]


## "PUPR 3.00" for a regular (the name and the value from rating_brand.gd).
static func regular_rating_text(rating: float) -> String:
	return WORDS.rating % [Brand.NAME, Brand.value_text(rating)]


## Your saved progress as ProgressBook's view (the empty view on a new player).
static func you_view() -> Dictionary:
	var progress: Dictionary = PlayerProfile.get_progress()
	return ProgressBook.view(ProgressBook.empty() if progress.is_empty() else progress)


## Your rating as a row shows it: "PUPR 3.47", or "Unrated" before placement is done.
static func you_rating_text(view: Dictionary) -> String:
	if bool(view.get("unrated", true)): return Brand.UNRATED
	return WORDS.rating % [Brand.NAME, str(view.get("rating_text", Brand.value_text(float(view.get("rating", 0.0)))))]


## The YOU row: no look yet (a YOU plate), your own shots, your rating or Unrated.
static func you_player() -> Dictionary:
	return {"id": YOU, "name": PlayerName.shown(WORDS.you), "look": "", "style_name": WORDS.you_style, "rating_text": you_rating_text(you_view())}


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
## "blue" / "red"), name, style name (and the rating beside it when p has "rating_text"), and an
## AI or YOU tag. p: {name, look, style_name, is_ai, rating_text}.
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
	var rating_text: String = str(p.get("rating_text", ""))
	if not rating_text.is_empty():
		style_text = rating_text if style_text.is_empty() else WORDS.style_rating % [style_text, rating_text]
	if not style_text.is_empty():
		var style_label := body_label(style_text, UiTheme.MUTED)
		style_label.set_meta("body_px", SMALL_PX)
		text.add_child(style_label)
	row.add_child(text)
	var tag := chip(WORDS.you_tag if is_you else WORDS.ai_tag, UiTheme.ACCENT if is_you else UiTheme.BLUE, UiTheme.ACCENT if is_you else UiTheme.BLUE)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tag)
	return row


## Your plate is framed in your Locker colour (the YOU word stays).
static func _blank_face(is_you: bool) -> Control:
	var plate := chip(WORDS.you_tag if is_you else "?", Locker.colour() if is_you else UiTheme.BORDER, UiTheme.ACCENT if is_you else UiTheme.MUTED)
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
		if child.has_meta("own_sizes"): continue      # the top bar sizes itself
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
	for sw: VBoxContainer in [_switch, _rule_switch]:
		sw.add_theme_constant_override("separation", roundi(6 * s))
		(sw.get_node("Segments") as HBoxContainer).add_theme_constant_override("separation", roundi(16 * s))
	(_column.get_node("Header") as HBoxContainer).add_theme_constant_override("separation", roundi(16 * s))
	apply_sizes(_column, s)
	place_column(_column, get_viewport(), s)


func set_busy(busy: bool) -> void:
	_busy = busy
	for button in _buttons: button.disabled = busy
	if is_instance_valid(_tournament): _tournament.disabled = busy


func _on_play_pressed() -> void:
	if _busy or is_instance_valid(_sub): return
	if court != null:
		court.set_rated(_rated)      # the lineup the owner draws next carries it
		court.set_rule(_rule)
	play_pressed.emit()


func _on_back_pressed() -> void:
	if _busy: return
	back_requested.emit()


# --- You and Settings, on the board's own layer ---------------------------------------------

func has_open_screen() -> bool:
	return is_instance_valid(_sub)


## The player card: You over the board (Back returns to the board).
func open_you() -> void:
	if _busy or is_instance_valid(_sub): return
	var you: Control = (you_script if you_script != null else load(YOU_SCREEN_PATH)).new()
	you.name = "You"
	# The Stage 4 You takes options (in_match, locker_entry); the Stage 3 one only the view.
	if you.get_method_argument_count("setup") >= 2:
		you.setup(you_view(), {"in_match": bool(options.get("in_match", false)), "locker_entry": not bool(options.get("tab_bar", false))})
	else:
		you.setup(you_view())
	if you.has_signal("shot_action"):
		you.connect("shot_action", func(kind: String, key: String, speed: float) -> void: shot_action.emit(kind, key, speed))
	you.set_meta("on_close", _sub_closed)
	_sub = you
	add_child(you)


## Settings: the existing SettingsPanel (its own CanvasLayer), opened by the board.
func open_settings() -> void:
	if _busy or is_instance_valid(_sub): return
	var panel: Node = load(SETTINGS_PANEL_PATH).new()
	panel.name = "Settings"
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	panel.set_meta("on_close", _settings_closed)
	_sub = panel
	add_child(panel)


## Settings closed: the AI level and the match format may have changed there, so the header
## lines and the court's format (sat-out scores, the next lineup) follow the settings now.
func _settings_closed() -> void:
	reread_settings()
	_sub_closed()


## Re-reads gameplay.difficulty and gameplay.match_format into the board's options (the same
## mapping as the owners' setup) and applies the format to the court.
func reread_settings() -> void:
	var settings := get_node_or_null("/root/Settings") if is_inside_tree() else null
	if settings == null: return
	var levels: Array = WORDS.levels
	options["level"] = str(levels[clampi(int(settings.get_value("gameplay.difficulty", 0)), 0, levels.size() - 1)])
	if court != null:
		court.set_format(int(settings.get_value("gameplay.match_format", 0)))
		options["format"] = court.current_format()


func _sub_closed() -> void:
	_sub = null
	if not is_inside_tree(): return
	refresh()
	_play.grab_focus()


## Keyboard Escape while You is open closes it (the settings panel handles its own); without
## this the PauseController would open the pause menu over You in the match.
func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_sub) or not _sub.has_method("_on_close"): return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_sub._on_close()
		get_viewport().set_input_as_handled()


## Back from the PauseController (title overlay contract): an open You or Settings closes first.
func _on_close() -> void:
	if is_instance_valid(_sub):
		if _sub.has_method("_on_close"): _sub._on_close()
		return
	back_requested.emit()
