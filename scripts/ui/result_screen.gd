extends Control
## The result screen (docs/GAME_INTERFACE_UPDATE.md, Screens row 6, Stage 3): YOU WON / YOU LOST
## in words (lime or coral edge; the word carries it), the score, who you played; then in steps
## (STEP_S apart, any tap reveals the rest at once) the rating change, the Level bar filling, one
## takeaway and the longest rally. Dock: quiet Court board and Result card above the lime
## ONE MORE. Signals one_more, show_board, show_card. No _process: the reveal is a tween bound
## to this node, so it stops while the tree is paused. No class_name: preload by path.
##
## setup(info), info from info_for(summary, outcome, rec_court):
##   {won, score [ours, theirs], partner: String ("" in singles), opponents: [String],
##    rated: bool, rec: bool, outcome: {} or ProgressBook's outcome, longest_rally: int, date,
##    rewards: [reward dicts] (the outcome's; owners add the rewards of record_event),
##    cup: {} or {"round": "semi" | "final", "won": bool, "medal": "" | gold | silver | bronze}}
## Stage 4 (s4-cup-screens): once every step shows (the reveal's end, or a tap that shows all)
## the small rewards go to RewardToast and the big ones (level up, gold badge, new shot) to
## RewardPopup over this screen, once. The Level step adds the first-win and daily lines when the
## outcome says so; a cup game adds the cup line under who you played. A new shot's pop-up offers
## "See shot" only when `shot_book_reachable` (never in a match: the pop-up just closes on Nice).
## Stage 5 (s5-replay-view): with info.best_rally_path (the match's longest rally, photo_history.gd)
## the longest-rally line gets quiet WATCH (signal watch_rally(path)) and SAVE (calls
## `rally_saver`, then says Saved / Not saved). Once every step shows and the rewards are out, the
## App Store rating prompt is considered once: RatingPrompt.consider(info.won, {mode: info.mode})
## (its rules: never after a loss, only open play and the cup, not in the first session).
## info also: mode ("open_play" | "tournament"), best_rally_path, best_rally_seconds.

signal one_more
signal show_board
signal show_card
signal see_shot(id: String)
signal watch_rally(path: String)

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const RatingBadge = preload("res://scripts/ui/rating_badge.gd")
const Brand = preload("res://scripts/progress/rating_brand.gd")
const Pupr = preload("res://scripts/progress/pupr.gd")
const Level = preload("res://scripts/progress/level.gd")
const Daily = preload("res://scripts/progress/daily.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")
const RewardToast = preload("res://scripts/ui/reward_toast.gd")
const RewardPopup = preload("res://scripts/ui/reward_popup.gd")
const RatingPrompt = preload("res://scripts/platform/rating_prompt.gd")

## Every word the result screen shows, in one place. The rating's name comes from Brand.NAME.
const WORDS := {
	"won": "YOU WON",
	"lost": "YOU LOST",
	"score": "%d-%d",
	"with": "With %s",
	"against": "Against %s",
	"pair": "%s & %s",
	"rating": "RATING",
	"placement": "Placement game %d of %d",
	"placement_note": "Your %s shows after game %d.",
	"placement_done": "Placement done: this is your %s.",
	"delta_up": "Up %s this game",
	"delta_down": "Down %s this game",
	"delta_none": "No change this game",
	"level": "LEVEL",
	"level_line": "Level %d",
	"xp_line": "%d of %d XP to the next level",
	"level_up": "Level up! You reached Level %d.",
	"takeaway": "ONE THING",
	"rally": "Longest rally: %d shots",
	"rally_one": "Longest rally: 1 shot",
	"one_more": "ONE MORE",
	"level_try": "That was a big win. Try %s next?",
	"level_back": "Tough one. Back to %s next?",
	"level_go": "Play %s next",
	"level_set": "Next match: %s",
	"board": "Court board",
	"card": "Result card",
	"tap_hint": "Tap to see it all",
	"first_win": "First win today: double Level progress",
	"daily_done": "Daily challenge done +%d",
	"cup_line": "%s · %s",
	"cup_won": "%s won",
	"cup_lost": "%s lost",
	"cup_next": "%s next",
	"cup_medal": "%s medal",
	"medals": {"gold": "Gold", "silver": "Silver", "bronze": "Bronze"},
	"see_shot": "See shot",
	"best_rally": "Longest rally: %.1f s",
	"watch": "WATCH",
	"save": "SAVE",
	"saved": "Saved",
	"not_saved": "Not saved",
}

## Seconds between the reveal steps; each step fades in over FADE_S.
const STEP_S := 0.4
const FADE_S := 0.2
const FILL_S := 0.5
## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone).
const WORD_PX := 54.0
const SCORE_PX := 72.0
const MAIN_HEIGHT := 104.0
const MAIN_FONT_PX := 45.0
const QUIET_HEIGHT := 88.0
const QUIET_FONT_PX := 27.0
const BAR_PX := 28.0

var info: Dictionary = {}
var _column: VBoxContainer
var _scroll: ScrollContainer
var _body: VBoxContainer
var _dock: VBoxContainer
var _options: HBoxContainer
var _one_more: Button
var _buttons: Array[Button] = []
var _steps: Array[Control] = []
var _revealed := 0
var _chain: Tween
var _fill: Tween
var _fades: Array[Tween] = []
var _bar: ProgressBar
var _bar_start := 0.0
var _bar_end := 0.0
var _bar_wrap := false      # level up: fill to the end, then from 0 in the new level
var _level_label: Label
var _level_up_label: Label
var _badge_holder: Control
var _fit_pending := false
var _rewards_shown := false
## Why the rating prompt did not ask at this result ("" = asked, "-" = not considered yet).
var rating_reason := "-"
## True only where the Shot book can open from here (not in a match): then a new shot's pop-up
## offers "See shot" (signal see_shot).
var shot_book_reachable := false
## SAVE on the longest-rally line calls this (the owner sets photo_history.save_best_rally);
## true = kept.
var rally_saver: Callable = Callable()
var _rally_actions: HBoxContainer
var _watch: Button
var _save: Button


## The info the screen shows, from MatchStats' summary and ProgressService's outcome ({} when
## the match recorded none: no rating or Level rows then). `rec_court`: an open play Rec game.
## docs/FUN_PLAN.md B4.2, an honest ladder: one level step offered after a clear result, never
## a hidden change during a match. {} when the score says the level fits.
const LEVEL_NAMES := ["Easy", "Medium", "Hard"]
const LEVEL_UP_MARGIN := 4
const LEVEL_DOWN_MARGIN := 5
static func level_suggestion(score: Array, difficulty: int, rated: bool) -> Dictionary:
	if rated or score.size() < 2: return {}
	var margin: int = int(score[0]) - int(score[1])
	if margin >= LEVEL_UP_MARGIN and difficulty < 2: return {"to": difficulty + 1, "up": true}
	if margin <= -LEVEL_DOWN_MARGIN and difficulty > 0: return {"to": difficulty - 1, "up": false}
	return {}

static func info_for(summary: Dictionary, outcome: Dictionary, rec_court: bool) -> Dictionary:
	var score: Array = summary.get("score", [0, 0])
	var partner: Variant = summary.get("partner", {})
	var names: Array = []
	for o in summary.get("opponents", []):
		if o is Dictionary: names.append(str(o.get("name", "")))
	return {"won": bool(summary.get("won", false)), "score": [int(score[0]) if score.size() > 0 else 0, int(score[1]) if score.size() > 1 else 0],
		"partner": str(partner.get("name", "")) if partner is Dictionary else "", "opponents": names,
		"rated": bool(summary.get("rated", false)), "rec": rec_court and not bool(summary.get("rated", false)),
		"outcome": outcome.duplicate(true), "longest_rally": int(summary.get("longest_rally", 0)),
		"date": str(summary.get("date", "")), "rewards": (outcome.get("rewards", []) as Array).duplicate(true), "cup": {}}


## The cup line: "Court 1 Cup · Semifinal won · Final next", or "... · Final won · Gold medal".
static func cup_text(cup: Dictionary) -> String:
	if cup.is_empty(): return ""
	var round_name := str(Tournament.WORDS.get(str(cup.get("round", "")), ""))
	var parts := PackedStringArray([(WORDS.cup_won if bool(cup.get("won", false)) else WORDS.cup_lost) % round_name])
	var medal := str(cup.get("medal", ""))
	if medal != "": parts.append(WORDS.cup_medal % str(WORDS.medals.get(medal, medal)))
	elif bool(cup.get("won", false)) and str(cup.get("round", "")) == Tournament.ROUND_SEMI:
		parts.append(WORDS.cup_next % str(Tournament.WORDS.final))
	return WORDS.cup_line % [str(Tournament.WORDS.cup), " · ".join(parts)]


static func names_text(names: Array) -> String:
	if names.size() >= 2: return WORDS.pair % [names[0], names[1]]
	return str(names[0]) if names.size() == 1 else ""


## The badge's view for an outcome (ProgressBook.view's keys the badge reads).
static func badge_view(outcome: Dictionary) -> Dictionary:
	var unrated := bool(outcome.get("unrated", true))
	var game_n := int(outcome.get("placement_game", 0))
	return {"unrated": unrated, "rating": float(outcome.get("rating_after", Pupr.START)),
		"rating_text": Brand.value_text(float(outcome.get("rating_after", Pupr.START))),
		"provisional": bool(outcome.get("provisional", true)),
		"placement_left": clampi(Pupr.PLACEMENT_GAMES - game_n, 0, Pupr.PLACEMENT_GAMES)}


func setup(result: Dictionary) -> void:
	info = result.duplicate(true)


func _ready() -> void:
	theme = UiTheme.create()
	UiTheme.crisp(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color(UiTheme.BACKDROP, 0.96)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	_column = VBoxContainer.new()
	_column.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_column)
	_column.add_child(_head_card())
	_scroll = ScrollContainer.new()
	_scroll.name = "Steps"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_column.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_body)
	_build_steps()
	_dock = VBoxContainer.new()
	_dock.name = "Dock"
	_column.add_child(_dock)
	_options = HBoxContainer.new()
	_dock.add_child(_options)
	var board := _add_button(_options, WORDS.board, func(): show_board.emit(), QUIET_HEIGHT, QUIET_FONT_PX)
	UiTheme.make_quiet(board, UiTheme.BLUE)
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card := _add_button(_options, WORDS.card, func(): show_card.emit(), QUIET_HEIGHT, QUIET_FONT_PX)
	UiTheme.make_quiet(card, UiTheme.GOLD)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_one_more = _add_button(_dock, WORDS.one_more, func(): one_more.emit(), MAIN_HEIGHT, MAIN_FONT_PX)
	UiTheme.make_primary(_one_more)
	get_viewport().size_changed.connect(_queue_fit)
	_queue_fit()
	_one_more.grab_focus()
	_start_reveal()


func _add_button(parent: Control, caption: String, action: Callable, height: float, font_px: float) -> Button:
	var button := Button.new()
	button.text = caption
	button.add_theme_font_override("font", UiTheme.pixel_font())
	button.set_meta("height", height)
	button.set_meta("font_px", font_px)
	button.pressed.connect(action)
	parent.add_child(button)
	_buttons.append(button)
	return button


func _pixel(text: String, colour: Color, px: float) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", colour)
	label.set_meta("pixel_px", px)
	UiTheme.use_pixel(label, px)
	return label


func _card(node_name: String, edge: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = node_name
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := UiTheme.panel_style()
	style.border_color = edge
	style.border_width_left = 4
	card.add_theme_stylebox_override("panel", style)
	return card


## Win or loss, the score, the tag (RATED / REC) and who played.
func _head_card() -> Control:
	var won := bool(info.get("won", false))
	var colour: Color = UiTheme.ACCENT if won else UiTheme.RED
	var card := _card("Head", colour)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(box)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(top)
	var word := _pixel(WORDS.won if won else WORDS.lost, colour, WORD_PX)
	word.name = "ResultWord"
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(word)
	var tag := _tag()
	if tag != null:
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(tag)
	var score: Array = info.get("score", [0, 0])
	var score_label := _pixel(WORDS.score % [int(score[0]), int(score[1])], UiTheme.INK, SCORE_PX)
	score_label.name = "Score"
	box.add_child(score_label)
	var partner := str(info.get("partner", ""))
	if partner != "":
		var with_line := CourtBoard.body_label(WORDS.with % partner, UiTheme.team_text_colour(0))
		with_line.name = "Partner"
		box.add_child(with_line)
	var against := names_text(info.get("opponents", []))
	if against != "":
		var vs_line := CourtBoard.body_label(WORDS.against % against, UiTheme.team_text_colour(1))
		vs_line.name = "Opponents"
		box.add_child(vs_line)
	var cup_line := cup_text(info.get("cup", {}))
	if cup_line != "":
		var line := CourtBoard.body_label(cup_line, UiTheme.GOLD)
		line.name = "CupLine"
		box.add_child(line)
	return card


## RATED when the game counted for the rating, REC on a Rec court; nothing in a private game.
func _tag() -> Control:
	if bool(info.get("rated", false)):
		var rated := CourtBoard.chip(Brand.RATED_TAG, UiTheme.GOLD, UiTheme.GOLD)
		rated.name = "RatedTag"
		return rated
	if bool(info.get("rec", false)):
		var rec := CourtBoard.chip(Brand.REC_TAG, UiTheme.BLUE, UiTheme.BLUE)
		rec.name = "RecTag"
		return rec
	return null


func _build_steps() -> void:
	var outcome: Dictionary = info.get("outcome", {})
	if not outcome.is_empty():
		if bool(info.get("rated", false)) and bool(outcome.get("rated", false)): _add_step(_rating_step(outcome))
		elif bool(info.get("rec", false)): _add_step(_rec_step())
		if bool(outcome.get("counted", false)) and int(outcome.get("level_after", 0)) > 0: _add_step(_level_step(outcome))
		var take: Variant = outcome.get("takeaway", {})
		if take is Dictionary and str(take.get("text", "")) != "": _add_step(_takeaway_step(str(take.text)))
	var settings: Node = get_node_or_null("/root/Settings")
	var difficulty: int = int(settings.call("get_value", "gameplay.difficulty", 0)) if settings != null else 0
	var suggestion: Dictionary = level_suggestion(info.get("score", []), difficulty, bool(info.get("rated", false)))
	if not suggestion.is_empty(): _add_step(_ladder_step(suggestion))
	var rally := int(info.get("longest_rally", 0))
	var best := str(info.get("best_rally_path", ""))
	if rally <= 0 and best == "": return
	var text: String = WORDS.rally_one if rally == 1 else (WORDS.rally % rally if rally > 0 else WORDS.best_rally % float(info.get("best_rally_seconds", 0.0)))
	var line := CourtBoard.body_label(text, UiTheme.INK)
	if best == "":
		line.name = "Rally"
		_add_step(line)
		return
	var box := VBoxContainer.new()
	box.name = "Rally"
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	line.name = "RallyLine"
	box.add_child(line)
	_rally_actions = HBoxContainer.new()
	_rally_actions.name = "RallyActions"
	_rally_actions.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(_rally_actions)
	_watch = _add_button(_rally_actions, WORDS.watch, func(): watch_rally.emit(best), QUIET_HEIGHT, QUIET_FONT_PX)
	UiTheme.make_quiet(_watch, UiTheme.BLUE)
	_save = _add_button(_rally_actions, WORDS.save, _on_save_rally, QUIET_HEIGHT, QUIET_FONT_PX)
	UiTheme.make_quiet(_save, UiTheme.GOLD)
	for b in [_watch, _save]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE   # until the step shows
	_add_step(box)


func _on_save_rally() -> void:
	if _save == null or _save.disabled: return
	var ok: bool = rally_saver.is_valid() and bool(rally_saver.call())
	_save.text = WORDS.saved if ok else WORDS.not_saved
	_save.disabled = ok


func _actions_live() -> void:
	for b in [_watch, _save]:
		if b != null: b.mouse_filter = Control.MOUSE_FILTER_STOP


func _add_step(step: Control) -> void:
	step.modulate.a = 0.0
	step.set_meta("step", _steps.size())
	_body.add_child(step)
	_steps.append(step)


## Rated: placement "game n of 5", or the badge with the change this game.
func _rating_step(outcome: Dictionary) -> Control:
	var card := _card("RatingStep", UiTheme.GOLD)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(box)
	box.add_child(CourtBoard.heading(WORDS.rating))
	if bool(outcome.get("unrated", true)):
		var n := clampi(int(outcome.get("placement_game", 1)), 1, Pupr.PLACEMENT_GAMES)
		var place := CourtBoard.body_label(WORDS.placement % [n, Pupr.PLACEMENT_GAMES], UiTheme.GOLD)
		place.name = "Placement"
		box.add_child(place)
		box.add_child(CourtBoard.body_label(WORDS.placement_note % [Brand.NAME, Pupr.PLACEMENT_GAMES], UiTheme.MUTED))
		return card
	_badge_holder = VBoxContainer.new()
	_badge_holder.name = "BadgeHolder"
	_badge_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(_badge_holder)
	var line: Label
	if int(outcome.get("placement_game", 0)) == Pupr.PLACEMENT_GAMES:
		line = CourtBoard.body_label(WORDS.placement_done % Brand.NAME, UiTheme.GOLD)
	else:
		var delta := float(outcome.get("delta", 0.0))
		var shown := Brand.value_text(absf(delta))
		if shown == Brand.value_text(0.0): line = CourtBoard.body_label(WORDS.delta_none, UiTheme.MUTED)
		elif delta > 0.0: line = CourtBoard.body_label(WORDS.delta_up % shown, UiTheme.ACCENT)
		else: line = CourtBoard.body_label(WORDS.delta_down % shown, UiTheme.RED)
	line.name = "Delta"
	box.add_child(line)
	return card


func _rec_step() -> Control:
	var line := CourtBoard.body_label(Brand.NOTHING_COUNTS, UiTheme.BLUE)
	line.name = "RecLine"
	return line


func _level_step(outcome: Dictionary) -> Control:
	var card := _card("LevelStep", UiTheme.ACCENT)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(box)
	box.add_child(CourtBoard.heading(WORDS.level))
	var before := int(outcome.get("level_before", 1))
	var after := int(outcome.get("level_after", before))
	var needed := maxi(1, int(outcome.get("xp_needed", 1)))
	_level_label = CourtBoard.body_label(WORDS.level_line % before, UiTheme.INK)
	_level_label.name = "LevelLine"
	box.add_child(_level_label)
	_bar = ProgressBar.new()
	_bar.name = "LevelBar"
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_wrap = after > before
	var xp_before := int(outcome.get("xp_before", 0))
	# The bar starts where the old level stood (its own need), and ends in the level reached.
	_bar_start = clampf(float(xp_before) / float(maxi(1, Level.needed(before))), 0.0, 1.0)
	_bar_end = clampf(float(int(outcome.get("xp_after", 0))) / float(needed), 0.0, 1.0)
	_bar.value = _bar_start
	box.add_child(_bar)
	var xp := CourtBoard.body_label(WORDS.xp_line % [int(outcome.get("xp_after", 0)), needed], UiTheme.MUTED)
	xp.name = "XpLine"
	box.add_child(xp)
	_level_up_label = CourtBoard.body_label(WORDS.level_up % after, UiTheme.GOLD)
	_level_up_label.name = "LevelUp"
	_level_up_label.visible = false
	box.add_child(_level_up_label)
	if bool(outcome.get("first_win_bonus", false)):
		var first := CourtBoard.body_label(WORDS.first_win, UiTheme.GOLD)
		first.name = "FirstWin"
		box.add_child(first)
	if bool(outcome.get("daily_done", false)):
		var daily := CourtBoard.body_label(WORDS.daily_done % Daily.BONUS_XP, UiTheme.GOLD)
		daily.name = "DailyDone"
		box.add_child(daily)
	return card


func _ladder_step(suggestion: Dictionary) -> Control:
	var card := _card("LadderStep", UiTheme.GOLD)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(box)
	var level: String = LEVEL_NAMES[int(suggestion.to)]
	var line := CourtBoard.body_label((WORDS.level_try if bool(suggestion.up) else WORDS.level_back) % level, UiTheme.INK)
	line.name = "LadderLine"
	box.add_child(line)
	var to: int = int(suggestion.to)
	var button := _add_button(box, WORDS.level_go % level, func(): _take_level(card, to), QUIET_HEIGHT, QUIET_FONT_PX)
	button.name = "LadderGo"
	UiTheme.make_quiet(button, UiTheme.GOLD)
	return card

## The player's own tap: the next match is played on that level (saved like the Settings row).
func _take_level(card: Control, to: int) -> void:
	var settings: Node = get_node_or_null("/root/Settings")
	if settings != null: settings.call("set_value", "gameplay.difficulty", to)
	var button := card.find_child("LadderGo", true, false) as Button
	if button != null:
		button.text = WORDS.level_set % LEVEL_NAMES[to]
		button.disabled = true

func _takeaway_step(text: String) -> Control:
	var card := _card("TakeawayStep", UiTheme.BLUE)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(box)
	box.add_child(CourtBoard.heading(WORDS.takeaway))
	var line := CourtBoard.body_label(text, UiTheme.INK)
	line.name = "Takeaway"
	box.add_child(line)
	return card


# --- The reveal --------------------------------------------------------------------------------

func _start_reveal() -> void:
	if _steps.is_empty():
		_show_rewards.call_deferred()
		return
	_chain = create_tween()
	for i in _steps.size():
		_chain.tween_interval(STEP_S)
		_chain.tween_callback(_reveal.bind(i))
	_chain.tween_interval(FADE_S)
	_chain.tween_callback(_show_rewards)


func _reveal(i: int) -> void:
	if i < _revealed or i >= _steps.size(): return
	_revealed = i + 1
	var step := _steps[i]
	var fade := create_tween()
	fade.tween_property(step, "modulate:a", 1.0, FADE_S)
	_fades.append(fade)
	if step.name == "LevelStep": _fill_bar(false)
	if step.name == "Rally": _actions_live()


func _fill_bar(at_once: bool) -> void:
	if _bar == null: return
	var outcome: Dictionary = info.get("outcome", {})
	var after := int(outcome.get("level_after", 1))
	if at_once:
		_bar.value = _bar_end
		_show_level_reached(after)
		return
	_fill = create_tween()
	var fill := _fill
	if _bar_wrap:
		fill.tween_property(_bar, "value", 1.0, FILL_S * 0.6)
		fill.tween_callback(func(): _bar.value = 0.0; _show_level_reached(after))
		fill.tween_property(_bar, "value", _bar_end, FILL_S * 0.6)
	else:
		fill.tween_property(_bar, "value", _bar_end, FILL_S)
		fill.tween_callback(_show_level_reached.bind(after))


func _show_level_reached(after: int) -> void:
	if _level_label != null: _level_label.text = WORDS.level_line % after
	if _level_up_label != null and _bar_wrap: _level_up_label.visible = true


## Every step at once (any tap, or the owner).
func reveal_all() -> void:
	if _chain != null and _chain.is_valid(): _chain.kill()
	if _fill != null and _fill.is_valid(): _fill.kill()
	for fade in _fades:
		if fade.is_valid(): fade.kill()
	_fades.clear()
	_revealed = _steps.size()
	for i in _steps.size():
		_steps[i].modulate.a = 1.0
	_actions_live()
	_fill_bar(true)
	_show_rewards()


## The rewards of this game (info.rewards), once: small ones as toasts, big ones as pop-ups over
## this screen, one after another.
func _show_rewards() -> void:
	if _rewards_shown or not is_inside_tree(): return
	_rewards_shown = true
	_queue_rewards()
	_consider_rating()


func _queue_rewards() -> void:
	var list: Array = info.get("rewards", [])
	if list.is_empty(): return
	var split := RewardToast.split(list)
	RewardToast.show_rewards(self, split.small)
	if split.big.is_empty(): return
	var opts := {}
	if shot_book_reachable:
		opts = {"actions": {"shot": {"action_caption": WORDS.see_shot}}, "on_action": _on_reward_action}
	RewardPopup.queue(self, split.big, opts)


## Stage 5: the App Store rating prompt, once per result, after the reveal and the rewards
## (info.mode when the owner gives it, else from info.cup). RatingPrompt keeps
## its own rules (never after a loss, not in the first session, 120 days apart, 3 a year) and
## does nothing without the PixelReview plugin. This screen is only reached after open play
## and cup games, so the mode is one of those two.
func _consider_rating() -> void:
	var mode := str(info.get("mode", ""))
	if mode == "":
		var cup: Variant = info.get("cup", {})
		mode = "tournament" if cup is Dictionary and not (cup as Dictionary).is_empty() else "open_play"
	var won := bool(info.get("won", false))
	rating_reason = RatingPrompt.would_ask(won, {"mode": mode})
	if rating_reason == "": RatingPrompt.consider(won, {"mode": mode})


func _on_reward_action(kind: String, id: String) -> void:
	if kind == "shot": see_shot.emit(id)


func rewards_shown() -> bool:
	return _rewards_shown


func revealed_count() -> int:
	return _revealed


func step_count() -> int:
	return _steps.size()


func all_revealed() -> bool:
	return _revealed >= _steps.size()


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if tap and not all_revealed():
		reveal_all()
		accept_event()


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
	_column.add_theme_constant_override("separation", roundi(14 * s))
	_body.add_theme_constant_override("separation", roundi(14 * s))
	_dock.add_theme_constant_override("separation", roundi(12 * s))
	_options.add_theme_constant_override("separation", roundi(16 * s))
	if _rally_actions != null: _rally_actions.add_theme_constant_override("separation", roundi(16 * s))
	CourtBoard.apply_sizes(_column, s)
	if _bar != null: _bar.custom_minimum_size.y = roundf(BAR_PX * s)
	_rebuild_badge(s)
	CourtBoard.place_column(_column, get_viewport(), s)


## The badge is made at the screen's scale (its own sizes), after apply_sizes.
func _rebuild_badge(s: float) -> void:
	if _badge_holder == null: return
	for child in _badge_holder.get_children():
		_badge_holder.remove_child(child)
		child.queue_free()
	var badge := RatingBadge.make(badge_view(info.get("outcome", {})), s)
	badge.mouse_filter = Control.MOUSE_FILTER_PASS
	_badge_holder.add_child(badge)


## Back from the PauseController (overlay contract): the owner decides.
func _on_close() -> void:
	show_board.emit()
