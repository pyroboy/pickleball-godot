extends Control
## You (docs/GAME_INTERFACE_UPDATE.md, Screens row 7): the rating with its trend and confidence,
## Level, timing share, records, misses by cause, and designed empty states for badges and the
## Friends / World boards (later stages). Opens from the top bar's player card (no tab bar until
## three tabs exist). Nothing here makes a player stronger (rule 10): it only reads progress.
## No class_name: preload by path. Event-driven: no _process.
##
## Owner contract (the title's overlay contract, as court_board.gd):
##   var you := YouScreen.new()
##   you.setup(TopBar.view_now())        # or ProgressBook.view(progress)
##   you.closed.connect(...)
##   overlay_parent.add_child(you)
## Back (docked at the bottom) and `_on_close()` (PauseController back / swipe) both emit
## `closed`, call the optional meta "on_close" Callable, and free the screen.
##
## Stage 4 hub (no tab bar yet): two quiet entries under the rating badge open the Shot book and
## the Locker as You's own child, one at a time; Back there returns to You, and `_on_close()`
## (Back key, Escape through the owner) closes an open sub-screen first. Each entry carries a red
## dot while something is new (rule 9), cleared when seen. The Shot book's detail actions come
## out as `shot_action(kind, key, speed)`. Options (`setup(view, opts)` or `set_options(opts)`):
##   {"locker_entry": true}   false hides the Locker entry (when the Locker tab exists)
##   {"in_match": false}      true: the Shot book hides Watch / Trial / Practise
## Badges (Badges.view of the saved progress) are marked seen once built while visible.
##
## Stage 5 boards (section "Boards", right after the rating): a RATED tag and two cards, Friends
## and World, from CloudSave.backend().load_scores(BOARD_RATING, scope, BOARD_ROWS), read once
## when You first builds (the backend answers from its cache; nothing waits on the network). Your
## row says "You" as well as its colour (rule 4). Designed states: offline (no Game Center),
## signed out, not placed yet, friends empty. The founder announcement (founder.gd), when it is
## not "", is a gold card at the top of You (section "Founder").

signal closed
## kind: "watch" (speed 1.0 or 0.25), "trial" or "practise" (speed 0.0); key: the Shot book key.
signal shot_action(kind: String, key: String, speed: float)

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const RatingBadge := preload("res://scripts/ui/rating_badge.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")
const Pupr := preload("res://scripts/progress/pupr.gd")
const PlayerProfile := preload("res://scripts/player_profile.gd")
const ProgressBook := preload("res://scripts/progress/progress_book.gd")
const ProgressService := preload("res://scripts/progress/progress_service.gd")
const Badges := preload("res://scripts/progress/badges.gd")
const ShotBook := preload("res://scripts/progress/shot_book.gd")
const Locker := preload("res://scripts/progress/locker.gd")
const ShotBookScreen := preload("res://scripts/ui/shot_book_screen.gd")
const LockerScreen := preload("res://scripts/ui/locker_screen.gd")
const RedDot := preload("res://scripts/ui/red_dot.gd")
const CloudSave := preload("res://scripts/save/cloud_save.gd")
const Founder := preload("res://scripts/progress/founder.gd")

const DEFAULT_OPTS := {"locker_entry": true, "in_match": false}
## The badges a fresh profile is pointed at first (the easiest Bronze targets).
const FIRST_TARGETS := ["regular", "winner", "rally_keeper"]

## Every word the screen shows, in one place (the rating's words come from rating_brand.gd).
const WORDS := {
	"title": "YOU",
	"rating": "RATING",
	"confidence": "Confidence: %s",
	"confidence_words": ["none yet", "low", "growing", "good", "high"],
	"confidence_note": "It grows with every rated game.",
	"rated_games": "%d rated games",
	"rated_game": "1 rated game",
	"placement_left": "%d placement games left",
	"placement_left_one": "1 placement game left",
	"placement_note": "Play rated games on a Rated court to place.",
	"trend": "Last %d games: %s to %s",
	"trend_empty": "Your trend shows once placement is done.",
	"level": "LEVEL",
	"level_line": "Level %d",
	"xp_line": "%d XP to Level %d",
	"level_note": "Every finished game moves your Level.",
	"timing": "TIMING",
	"timing_line": "%d %% of your hits on time",
	"timing_empty": "No timing reads yet. Your share of on-time hits shows after your first game.",
	"records": "RECORDS",
	"records_empty": "No games yet. Your records start with your first finished game.",
	"games": "Games",
	"wins": "Wins",
	"best_streak": "Best win streak",
	"longest_rally": "Longest rally",
	"rally_shots": "%d shots",
	"best_rating": "Best %s",
	"not_yet": "Not yet",
	"misses": "MISSES BY CAUSE",
	"misses_empty": "No misses logged yet",
	"misses_note": "Your own misses, most first.",
	"miss_line": "%s: %d",
	"causes": {
		"EARLY": "Swung early",
		"LATE": "Swung late",
		"MOVING": "Hit while moving",
		"TOO LOW TO DRIVE": "Too low to drive",
		"LOW STAMINA": "Low stamina",
		"NET": "Into the net",
		"OUT": "Out",
	},
	"shot_book": "Shot book",
	"locker": "Locker",
	"badges": "BADGES",
	"badges_empty": "No badges yet. Your first targets:",
	"first_target": "%s: %d %s for Bronze",
	"badges_rest": "Still to earn",
	"badge_new": "NEW",
	"badges_looks": "%s.",
	"boards": "FRIENDS AND WORLD",
	"board_titles": {"friends": "FRIENDS", "world": "WORLD"},
	"boards_offline": "Boards open with Game Center.",
	"boards_offline_note": "Your rating still saves on this phone.",
	"boards_signed_out": "Sign in to Game Center in the iPhone Settings app to see Friends and World.",
	"boards_not_placed": "Finish placement to join the boards: %d of %d rated games.",
	"friends_empty": "No friends on this board yet. Game Center friends who play show up here.",
	"world_empty": "No scores on the World board yet.",
	"rank": "#%d",
	"you": "You",
	"back": "Back",
}

## Canvas units at 720 wide (1 pt = 1.92 units on a 375 pt phone): Back 88 units (46 pt),
## body text 28 (14.6 pt), headings in the pixel font.
const BUTTON_HEIGHT := 88.0
const QUIET_FONT_PX := 27.0
const TITLE_PX := 36.0
const HEADING_PX := 27.0
const BODY_PX := 28.0
const BAR_PX := 14.0
const TREND_HEIGHT := 120.0
const MISSES_SHOWN := 5
## Rows per board card (your own row is added under them when it is lower).
const BOARD_ROWS := 5

var view: Dictionary = {}
var opts: Dictionary = DEFAULT_OPTS.duplicate()
## The open Shot book or Locker (one at a time), or null.
var sub: Control = null
var _shot_entry: Button
var _locker_entry: Button
var _badges_unseen := false
var _backdrop: ColorRect
var _column: VBoxContainer
var _title: Label
var _scroll: ScrollContainer
var _body: VBoxContainer
var _dock: HBoxContainer
var _back: Button
var _built_scale := -1.0
var _fit_pending := false
var _closing := false
## {"friends": {state, rows}, "world": {state, rows}}, read once (load_boards).
var boards: Dictionary = {}


func setup(progress_view: Dictionary, options := {}) -> void:
	view = progress_view.duplicate(true)
	set_options(options)


## Hub options (DEFAULT_OPTS); unknown keys are kept and ignored. Rebuilds the body.
func set_options(options: Dictionary) -> void:
	opts = DEFAULT_OPTS.duplicate()
	opts.merge(options, true)
	_built_scale = -1.0
	_queue_fit()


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
	_column.name = "Column"
	add_child(_column)
	_title = Label.new()
	_title.name = "Title"
	_title.text = WORDS.title
	_title.add_theme_color_override("font_color", UiTheme.ACCENT)
	_title.set_meta("pixel_px", TITLE_PX)
	UiTheme.use_pixel(_title, TITLE_PX)
	_column.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_dock = HBoxContainer.new()
	_dock.name = "Dock"
	_column.add_child(_dock)
	_back = Button.new()
	_back.name = "Back"
	_back.text = WORDS.back
	_back.add_theme_font_override("font", UiTheme.pixel_font())
	_back.set_meta("height", BUTTON_HEIGHT)
	_back.set_meta("font_px", QUIET_FONT_PX)
	_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_quiet(_back, UiTheme.BLUE)
	_back.pressed.connect(_on_close)
	_dock.add_child(_back)
	get_viewport().size_changed.connect(_queue_fit)
	visibility_changed.connect(_mark_badges_seen)
	_queue_fit()
	_back.grab_focus()


## Back from the dock or the PauseController (title overlay contract). An open Shot book or
## Locker closes first (the Shot book closes its detail first in turn).
func _on_close() -> void:
	if _closing: return
	if is_instance_valid(sub):
		sub._on_close()
		return
	_closing = true
	closed.emit()
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid(): cb.call()
	queue_free()


# --- Sections ---------------------------------------------------------------------------------

func _build(s: float) -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var founder := Founder.announcement()
	if founder != "": _section("Founder", [_founder_card(founder)])
	_section("Rating", _rating_section(s))
	_section("Boards", _boards_section())
	_section("Level", _level_section())
	_section("Timing", _timing_section())
	_section("Records", _records_section())
	_section("Misses", _misses_section())
	_section("Badges", _badges_section())
	_mark_badges_seen()


# --- Boards and the founder card --------------------------------------------------------------

## Both scopes from the cloud backend, once per You (a later rebuild reuses them).
func load_boards() -> Dictionary:
	if boards.is_empty():
		for scope: String in CloudSave.SCOPES:
			var got: Variant = CloudSave.backend().load_scores(CloudSave.BOARD_RATING, scope, BOARD_ROWS)
			boards[scope] = got if typeof(got) == TYPE_DICTIONARY else {"state": "offline", "rows": []}
	return boards


## The whole-board state: offline or signed_out from either scope, else "ok".
func boards_state() -> String:
	var b := load_boards()
	for st in ["offline", "signed_out"]:
		for scope in CloudSave.SCOPES:
			if str((b.get(scope, {}) as Dictionary).get("state", "offline")) == st: return st
	return "ok"


func _boards_section() -> Array:
	var head := HBoxContainer.new()
	head.name = "BoardsHead"
	var title := CourtBoard.heading(WORDS.boards)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var rated := CourtBoard.chip(Brand.RATED_TAG, UiTheme.ACCENT, UiTheme.ACCENT)
	rated.name = "RatedTag"
	rated.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(rated)
	var parts: Array = [head]
	if bool(view.get("unrated", true)):
		var done := clampi(int(view.get("rated_games", 0)), 0, Pupr.PLACEMENT_GAMES)
		parts.append(_empty_card("BoardsNotPlaced", WORDS.boards_not_placed % [done, Pupr.PLACEMENT_GAMES]))
	match boards_state():
		"offline":
			parts.append(_empty_card("BoardsOffline", WORDS.boards_offline, [_body_label(WORDS.boards_offline_note, UiTheme.MUTED)]))
		"signed_out":
			parts.append(_empty_card("BoardsSignedOut", WORDS.boards_signed_out))
		_:
			for scope: String in CloudSave.SCOPES: parts.append(_board_card(scope))
	return parts


## One scope: its title and the rows (rank, name, value); your row in lime with the word "You".
func _board_card(scope: String) -> PanelContainer:
	var data: Dictionary = boards.get(scope, {})
	var rows: Array = data.get("rows", [])
	var card := PanelContainer.new()
	card.name = "Board_" + scope
	card.set_meta("board", scope)
	var style := UiTheme.panel_style()
	style.bg_color = UiTheme.SURFACE
	style.border_color = UiTheme.BORDER
	style.shadow_size = 0
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	card.add_child(box)
	var title := CourtBoard.heading(WORDS.board_titles[scope])
	title.add_theme_color_override("font_color", UiTheme.BLUE)
	box.add_child(title)
	if rows.is_empty():
		var empty := _body_label(WORDS.friends_empty if scope == "friends" else WORDS.world_empty, UiTheme.MUTED)
		empty.name = "Empty"
		empty.set_meta("empty_state", true)
		box.add_child(empty)
		return card
	for r: Dictionary in rows: box.add_child(_board_row(r))
	return card


func _board_row(r: Dictionary) -> HBoxContainer:
	var mine := bool(r.get("you", false))
	var ink: Color = UiTheme.ACCENT if mine else UiTheme.INK
	var row := HBoxContainer.new()
	row.name = "Row%d" % int(r.get("rank", 0))
	row.set_meta("board_row", true)
	row.set_meta("you", mine)
	var rank := _body_label(WORDS.rank % int(r.get("rank", 0)), UiTheme.MUTED if not mine else ink)
	rank.name = "Rank"
	rank.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(rank)
	var shown := str(r.get("name", "")).strip_edges()
	var name_l := _body_label(shown if shown != "" else WORDS.you if mine else "?", ink)
	name_l.name = "Name"
	name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_l)
	if mine:
		var tag := CourtBoard.chip(WORDS.you, UiTheme.ACCENT, UiTheme.ACCENT)
		tag.name = "YouTag"
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tag)
	var value := _body_label(Brand.value_text(float(r.get("value", 0.0))), ink)
	value.name = "Value"
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	return row


## The founder announcement: a gold-framed card with gold words.
func _founder_card(text: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "FounderCard"
	var style := UiTheme.panel_style()
	style.bg_color = UiTheme.SURFACE
	style.border_color = UiTheme.GOLD
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_width_left = 3
	style.border_width_right = 3
	style.shadow_size = 0
	card.add_theme_stylebox_override("panel", style)
	var line := _body_label(text, UiTheme.GOLD)
	line.name = "FounderText"
	card.add_child(line)
	return card


# --- Hub: Shot book and Locker ----------------------------------------------------------------

## The saved progress (raw, for the Shot book and Badges models), migrated; empty when none.
static func saved_progress() -> Dictionary:
	var p: Dictionary = PlayerProfile.get_progress()
	return ProgressBook.empty() if p.is_empty() else ProgressBook.migrate(p)


func level() -> int:
	return maxi(1, int(view.get("level", 1)))


## The two entries side by side (the Locker one only with opts.locker_entry).
func _entries() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Entries"
	_shot_entry = _entry("ShotBookEntry", WORDS.shot_book, open_shot_book)
	row.add_child(_shot_entry)
	_locker_entry = null
	if bool(opts.get("locker_entry", true)):
		_locker_entry = _entry("LockerEntry", WORDS.locker, open_locker)
		row.add_child(_locker_entry)
	return row


func _entry(node_name: String, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = caption
	b.add_theme_font_override("font", UiTheme.pixel_font())
	b.set_meta("height", BUTTON_HEIGHT)
	b.set_meta("font_px", QUIET_FONT_PX)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_quiet(b, UiTheme.BLUE)
	b.pressed.connect(action)
	return b


## Red dots on the entries: new shots (seen.shots) and new looks (Locker.new_looks).
func refresh_dots() -> void:
	if not is_inside_tree(): return
	if is_instance_valid(_shot_entry):
		_dot(_shot_entry, ProgressService.new_items("shots").size())
	if is_instance_valid(_locker_entry):
		_dot(_locker_entry, Locker.new_looks(level()).size())


## The dot sizes its own text (CourtBoard.apply_sizes skips "own_sizes").
static func _dot(entry: Button, n: int) -> void:
	var dot: Control = RedDot.attach(entry, n)
	if dot != null: dot.set_meta("own_sizes", true)


func open_shot_book() -> void:
	if is_instance_valid(sub) or _closing: return
	var book: Control = ShotBookScreen.new()
	book.name = "ShotBook"
	book.setup(ShotBook.view(saved_progress()), {"in_match": bool(opts.get("in_match", false))})
	book.detail_opened.connect(_on_detail_opened)
	book.watch_requested.connect(func(k: String, speed: float) -> void: shot_action.emit("watch", k, speed))
	book.trial_requested.connect(func(k: String) -> void: shot_action.emit("trial", k, 0.0))
	book.practise_requested.connect(func(k: String) -> void: shot_action.emit("practise", k, 0.0))
	_open_sub(book)


func open_locker() -> void:
	if is_instance_valid(sub) or _closing or not bool(opts.get("locker_entry", true)): return
	var locker: Control = LockerScreen.new()
	locker.name = "Locker"
	locker.setup(level())
	_open_sub(locker)


func _open_sub(screen: Control) -> void:
	screen.set_meta("on_close", _sub_closed)
	sub = screen
	add_child(screen)


## Opening a shot's detail is seeing it: its NEW mark leaves the save and the dot follows.
func _on_detail_opened(key: String) -> void:
	ProgressService.mark_seen("shots", [key])
	refresh_dots()


func _sub_closed() -> void:
	var was: Control = sub
	sub = null
	if _closing or not is_inside_tree(): return
	refresh_dots()
	if was != null and was.name == "Locker" and is_instance_valid(_locker_entry): _locker_entry.grab_focus()
	elif is_instance_valid(_shot_entry): _shot_entry.grab_focus()


# --- Badges -----------------------------------------------------------------------------------

## Earned badges first as chips with the tier word (NEW while unseen), then the rest with their
## next target; a fresh profile gets a designed empty state with its first targets.
func _badges_section() -> Array:
	var progress := saved_progress()
	var rows: Array = Badges.view(progress)
	var parts: Array = [CourtBoard.heading(WORDS.badges)]
	var looks := _body_label(WORDS.badges_looks % Badges.WORDS.looks_only, UiTheme.MUTED)
	looks.name = "BadgesLooks"
	parts.append(looks)
	var earned := rows.filter(func(r: Dictionary) -> bool: return int(r.tier) > 0)
	if earned.is_empty():
		parts.append(_first_targets_card())
	for r in earned: parts.append(_badge_row(r, true))
	_badges_unseen = not ProgressService.new_items("badges").is_empty()
	var rest := rows.filter(func(r: Dictionary) -> bool: return int(r.tier) <= 0)
	if not rest.is_empty():
		var sub_head := _body_label(WORDS.badges_rest, UiTheme.MUTED)
		sub_head.name = "BadgesRest"
		parts.append(sub_head)
	for r in rest: parts.append(_badge_row(r, false))
	return parts


func _first_targets_card() -> PanelContainer:
	var lines: Array = []
	for id in FIRST_TARGETS:
		var b := Badges.find(id)
		if b.is_empty(): continue
		var line := _body_label(WORDS.first_target % [Badges.WORDS.names[id], int(b.targets[0]), Badges.WORDS.units[id]], UiTheme.INK)
		line.set_meta("first_target", id)
		lines.append(line)
	return _empty_card("BadgesEmpty", WORDS.badges_empty, lines)


## One badge: its name, NEW (gold word) while unseen and a tier chip when earned; under it the
## next target ("8 of 10 games to Silver", "Gold: the top tier").
func _badge_row(r: Dictionary, earned: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "Badge_" + str(r.id)
	box.set_meta("badge", str(r.id))
	box.set_meta("earned", earned)
	var line := HBoxContainer.new()
	var name_l := _body_label(str(r.name), UiTheme.INK if earned else UiTheme.MUTED)
	name_l.name = "Name"
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_l)
	if earned:
		var new_l := _body_label(WORDS.badge_new, UiTheme.GOLD)
		new_l.name = "New"
		new_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		new_l.visible = bool(r.get("new", false))
		line.add_child(new_l)
		var chip := CourtBoard.chip(str(r.tier_word), ShotBookScreen.tier_colour(int(r.tier)), UiTheme.INK)
		chip.name = "Tier"
		line.add_child(chip)
	box.add_child(line)
	var next := _body_label(str(r.next_text), UiTheme.MUTED)
	next.name = "Next"
	box.add_child(next)
	return box


## Badges built while You shows are seen (rule 9): their marks leave the save once; the NEW
## words stay on this build so the player sees what was new.
func _mark_badges_seen() -> void:
	if not _badges_unseen or not is_visible_in_tree(): return
	_badges_unseen = false
	ProgressService.mark_seen("badges")


func _section(node_name: String, parts: Array) -> void:
	var box := VBoxContainer.new()
	box.name = node_name
	box.set_meta("section", true)
	for part in parts: box.add_child(part)
	_body.add_child(box)


func _rating_section(s: float) -> Array:
	var parts: Array = [CourtBoard.heading(WORDS.rating), RatingBadge.make(view, s), _entries()]
	var unrated := bool(view.get("unrated", true))
	var rated_games := int(view.get("rated_games", 0))
	if unrated:
		var left := clampi(int(view.get("placement_left", Pupr.PLACEMENT_GAMES)), 0, Pupr.PLACEMENT_GAMES)
		var line := _body_label(WORDS.placement_left_one if left == 1 else WORDS.placement_left % left, UiTheme.INK)
		line.name = "PlacementLeft"
		parts.append(line)
		parts.append(_body_label(WORDS.placement_note, UiTheme.MUTED))
	var conf := clampf(float(view.get("confidence", 0.0)), 0.0, 1.0)
	var conf_line := _body_label(WORDS.confidence % confidence_word(conf), UiTheme.INK)
	conf_line.name = "Confidence"
	parts.append(conf_line)
	parts.append(_bar("ConfidenceBar", conf, 1.0, UiTheme.BLUE))
	var count := WORDS.rated_game if rated_games == 1 else WORDS.rated_games % rated_games
	parts.append(_body_label("%s. %s" % [count, WORDS.confidence_note], UiTheme.MUTED))
	var history: Array = view.get("trend", [])
	if unrated or history.size() < 2:
		var empty := _body_label(WORDS.trend_empty, UiTheme.MUTED)
		empty.name = "TrendEmpty"
		parts.append(empty)
	else:
		var trend := TrendSteps.new()
		trend.name = "Trend"
		trend.values = history.duplicate()
		trend.custom_minimum_size.y = roundf(TREND_HEIGHT * s)
		parts.append(trend)
		var words := _body_label(WORDS.trend % [history.size(), Brand.value_text(float(history[0])),
			Brand.value_text(float(history[-1]))], UiTheme.MUTED)
		words.name = "TrendWords"
		parts.append(words)
	return parts


## Confidence 0..1 as a word (colour never carries it alone).
static func confidence_word(c: float) -> String:
	var w: Array = WORDS.confidence_words
	if c <= 0.0: return w[0]
	if c < 0.35: return w[1]
	if c < 0.7: return w[2]
	if c < 0.9: return w[3]
	return w[4]


func _level_section() -> Array:
	var level := maxi(1, int(view.get("level", 1)))
	var needed := maxi(1, int(view.get("xp_needed", 1)))
	var xp := clampi(int(view.get("xp", 0)), 0, needed)
	var line := _body_label(WORDS.level_line % level, UiTheme.INK)
	line.name = "LevelLine"
	var to_next := _body_label(WORDS.xp_line % [needed - xp, level + 1], UiTheme.MUTED)
	to_next.name = "XpLine"
	return [CourtBoard.heading(WORDS.level), line, _bar("LevelBar", xp, needed, UiTheme.ACCENT), to_next,
		_body_label(WORDS.level_note, UiTheme.MUTED)]


func _timing_section() -> Array:
	var share := float(view.get("timing_share", -1.0))
	if share < 0.0:
		return [CourtBoard.heading(WORDS.timing), _empty_card("TimingEmpty", WORDS.timing_empty)]
	var line := _body_label(WORDS.timing_line % roundi(share * 100.0), UiTheme.INK)
	line.name = "TimingLine"
	return [CourtBoard.heading(WORDS.timing), line, _bar("TimingBar", share, 1.0, UiTheme.ACCENT)]


func _records_section() -> Array:
	var rec: Dictionary = view.get("records", {})
	var games := int(rec.get("games", view.get("games", 0)))
	if games <= 0:
		return [CourtBoard.heading(WORDS.records), _empty_card("RecordsEmpty", WORDS.records_empty)]
	var best := float(rec.get("best_rating", 0.0))
	var rows := [
		[WORDS.games, str(games)],
		[WORDS.wins, str(int(rec.get("wins", 0)))],
		[WORDS.best_streak, str(int(rec.get("best_streak", 0)))],
		[WORDS.longest_rally, WORDS.rally_shots % int(rec.get("longest_rally", 0))],
		[WORDS.best_rating % Brand.NAME, Brand.value_text(best) if best > 0.0 else WORDS.not_yet],
	]
	var grid := GridContainer.new()
	grid.name = "RecordsGrid"
	grid.columns = 2
	for r in rows:
		var key := _body_label(r[0], UiTheme.MUTED)
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(key)
		var value := _body_label(r[1], UiTheme.INK)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.autowrap_mode = TextServer.AUTOWRAP_OFF
		grid.add_child(value)
	return [CourtBoard.heading(WORDS.records), grid]


## The causes with their counts, most first (ties in the takeaway's cause order), words only.
static func miss_rows(misses: Dictionary) -> Array:
	var order: Array = (WORDS.causes as Dictionary).keys()
	var rows: Array = []
	for cause in misses:
		var n := int(misses[cause])
		if n > 0: rows.append([str(cause), n])
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if a[1] != b[1]: return a[1] > b[1]
		var ia := order.find(a[0])
		var ib := order.find(b[0])
		if ia != ib: return (ia if ia >= 0 else 99) < (ib if ib >= 0 else 99)
		return str(a[0]) < str(b[0]))
	return rows


static func cause_words(cause: String) -> String:
	var known: Dictionary = WORDS.causes
	if known.has(cause.to_upper()): return known[cause.to_upper()]
	return cause.capitalize()


func _misses_section() -> Array:
	var rows := miss_rows(view.get("misses", {}))
	if rows.is_empty():
		return [CourtBoard.heading(WORDS.misses), _empty_card("MissesEmpty", WORDS.misses_empty)]
	var parts: Array = [CourtBoard.heading(WORDS.misses), _body_label(WORDS.misses_note, UiTheme.MUTED)]
	for i in mini(MISSES_SHOWN, rows.size()):
		var line := _body_label(WORDS.miss_line % [cause_words(rows[i][0]), int(rows[i][1])], UiTheme.INK)
		line.set_meta("miss", true)
		parts.append(line)
	return parts


# --- Parts ------------------------------------------------------------------------------------

func _body_label(text: String, colour: Color) -> Label:
	return CourtBoard.body_label(text, colour)


## A designed empty state: a quiet framed card with one or two plain sentences (no count, no red),
## and optional extra lines under them (the badges' first targets).
func _empty_card(node_name: String, text: String, lines: Array = []) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = node_name
	card.set_meta("empty_state", true)
	var style := UiTheme.panel_style()
	style.bg_color = UiTheme.SURFACE
	style.border_color = UiTheme.BORDER
	style.shadow_size = 0
	card.add_theme_stylebox_override("panel", style)
	var first := _body_label(text, UiTheme.MUTED)
	if lines.is_empty():
		card.add_child(first)
		return card
	var box := VBoxContainer.new()
	box.add_child(first)
	for l in lines: box.add_child(l)
	card.add_child(box)
	return card


func _bar(node_name: String, value: float, max_value: float, colour: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.name = node_name
	bar.show_percentage = false
	bar.max_value = maxf(0.0001, max_value)
	bar.value = clampf(value, 0.0, bar.max_value)
	bar.set_meta("bar_px", BAR_PX)
	var fill := StyleBoxFlat.new()
	fill.bg_color = colour
	fill.anti_aliasing = false
	fill.border_color = colour.darkened(0.3)
	fill.border_width_bottom = 3
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


static func _size_bars(node: Node, s: float) -> void:
	for child in node.get_children():
		if child is ProgressBar and child.has_meta("bar_px"):
			child.custom_minimum_size.y = maxf(6.0, roundf(float(child.get_meta("bar_px")) * s))
		_size_bars(child, s)


# --- Layout -----------------------------------------------------------------------------------

func _queue_fit() -> void:
	if _fit_pending or not is_inside_tree(): return
	_fit_pending = true
	call_deferred("_fit")


func _fit() -> void:
	_fit_pending = false
	if _column == null or not is_inside_tree(): return
	var s := CourtBoard.scale_of(get_viewport().get_visible_rect().size)
	if not is_equal_approx(s, _built_scale):
		_built_scale = s
		_build(s)
	theme.default_font_size = roundi(BODY_PX * s)
	_column.add_theme_constant_override("separation", roundi(12 * s))
	_body.add_theme_constant_override("separation", roundi(28 * s))
	for section in _body.get_children():
		(section as VBoxContainer).add_theme_constant_override("separation", roundi(10 * s))
	# The rating badge sizes itself at build time (rating_badge.gd): skip it here.
	for child in _column.get_children():
		if child == _scroll: continue
		_apply(child, s)
	for section in _body.get_children():
		for part in section.get_children():
			if part.name == "RatingBadge": continue
			_apply(part, s)
	_size_bars(_body, s)
	CourtBoard.place_column(_column, get_viewport(), s)
	# The dots place themselves against their entry's caption: once now, once the containers
	# have sorted (a caption can move without the entry resizing).
	refresh_dots()
	if not get_tree().process_frame.is_connected(refresh_dots):
		get_tree().process_frame.connect(refresh_dots, CONNECT_ONE_SHOT)


static func _apply(node: Node, s: float) -> void:
	_apply_one(node, s)
	CourtBoard.apply_sizes(node, s)


static func _apply_one(node: Node, s: float) -> void:
	if node is Label:
		if node.has_meta("pixel_px"): node.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(node.get_meta("pixel_px")) * s))
		else: node.add_theme_font_size_override("font_size", maxi(14, roundi(float(node.get_meta("body_px", BODY_PX)) * s)))
	elif node is Button:
		node.custom_minimum_size.y = ceilf(float(node.get_meta("height", BUTTON_HEIGHT)) * s)
		node.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(node.get_meta("font_px", QUIET_FONT_PX)) * s))


## The last ratings as simple pixel steps: one flat tread per game, joined by risers, on a
## faint baseline. Drawn once per build (no _process); the words beside it say the same.
class TrendSteps extends Control:
	var values: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	## Pixel size of one step for a control this tall.
	static func step_px(height: float) -> float:
		return maxf(2.0, floorf(height / 30.0))

	## Top y of each tread, snapped to whole pixel steps: the highest value sits at 2 px,
	## the lowest stays above the baseline (last px row). Shared with the test.
	static func tread_ys(vals: Array, height: float) -> Array:
		var out: Array = []
		if vals.size() < 2: return out
		var lo := INF
		var hi := -INF
		for v in vals:
			lo = minf(lo, float(v))
			hi = maxf(hi, float(v))
		var span := maxf(hi - lo, 0.1)
		var px := step_px(height)
		var top := px * 2.0
		var h := maxf(0.0, height - px * 5.0)
		for v in vals:
			out.append(top + floorf((1.0 - (float(v) - lo) / span) * h / px) * px)
		return out

	func _draw() -> void:
		if values.size() < 2: return
		var px := step_px(size.y)
		var ys := tread_ys(values, size.y)
		var step_w := floorf(size.x / float(values.size()))
		draw_rect(Rect2(0, size.y - px, size.x, px), Color(UiTheme.BORDER, 0.8))
		var prev_y := -1.0
		for i in values.size():
			var y: float = ys[i]
			var x := float(i) * step_w
			if prev_y >= 0.0 and prev_y != y:
				draw_rect(Rect2(x, minf(prev_y, y), px, absf(prev_y - y) + px), UiTheme.GOLD)
			var colour: Color = UiTheme.GOLD if i == values.size() - 1 else Color(UiTheme.GOLD, 0.7)
			draw_rect(Rect2(x, y, step_w, px), colour)
			prev_y = y
