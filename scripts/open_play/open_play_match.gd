extends Node
## Open play inside the match (docs/GAME_INTERFACE_UPDATE.md Stages 2 and 3). game.gd adds this
## node as "OpenPlay" when the tree meta "open_play_lineup" started an open play game, and calls
## setup(game). When the game ends the result goes to the court (OpenPlayCourt.current()) and,
## after BOARD_DELAY_S, the result screen shows on its own CanvasLayer (below the pause menu,
## above the HUD) with ProgressService's outcome for this game (none recorded: a result without
## rating and Level rows). ONE MORE = the board's PLAY: the next four (games you sit out are
## drawn), the matchup (ready at once: the court is loaded) -> "Tap when ready" ->
## game.start_next_game(lineup), no loading. "Court board" -> the board with this game on top;
## "Result card" -> the card over the result. Leave court (board) -> the title, by the pause
## menu's Main menu path.
## game.gd asks is_open() (pauses aim and tools while true) and handle_back() (Back): card ->
## result, result -> board, matchup -> board, board -> false (the pause menu opens).
## Event-driven: no _process; the layer holds nothing until a game ends.

const OpenPlayCourt = preload("res://scripts/open_play/open_play_court.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const MatchupCard = preload("res://scripts/ui/matchup_card.gd")
const MatchFormat = preload("res://scripts/match_format.gd")
const ResultScreen = preload("res://scripts/ui/result_screen.gd")
const ResultCard = preload("res://scripts/ui/result_card.gd")
const ProgressService = preload("res://scripts/progress/progress_service.gd")

## Every word this node adds (the screens hold their own).
const WORDS := {
	"leave": "Leave court",
	"levels": ["Easy", "Medium", "Hard"],
}
const LAYER := 95            # HUD is 1, banners 60; pause menu 100, practice panel 110
const BOARD_DELAY_S := 1.2   # let the last point land before the result covers the court
const TITLE_SCENE := "res://scenes/title.tscn"

var game: Node
var court: RefCounted
var _layer: CanvasLayer
var _board: Control
var _matchup: Control
var _result: Control
var _card: Control
var _lineup: Dictionary = {}
var _latest: Dictionary = {}
var _result_info: Dictionary = {}
var _finish_frame := -1
var _pending_board := false


func setup(owner_game: Node) -> void:
	game = owner_game
	court = OpenPlayCourt.current()
	if game.has_signal("match_finished") and not game.match_finished.is_connected(_on_match_finished):
		game.match_finished.connect(_on_match_finished)


func is_open() -> bool:
	return _pending_board or is_instance_valid(_board) or is_instance_valid(_matchup) \
		or is_instance_valid(_result) or is_instance_valid(_card)


## Back: card -> result, result -> board, matchup -> board (true); on the board the pause menu
## opens (false).
func handle_back() -> bool:
	if is_instance_valid(_card):
		_close_card()
		return true
	if is_instance_valid(_result) or is_instance_valid(_matchup):
		_show_board()
		return true
	return false


func _setting(key: String, fallback: Variant) -> Variant:
	var settings := get_node_or_null("/root/Settings")
	return settings.get_value(key, fallback) if settings != null else fallback


func _format() -> int:
	return OpenPlayCourt.open_play_format(int(_setting("gameplay.match_format", 0)))


func _level() -> String:
	var levels: Array = WORDS.levels
	return str(levels[clampi(int(_setting("gameplay.difficulty", 0)), 0, levels.size() - 1)])


func _on_match_finished(winner_team: int, score: Array) -> void:
	if court == null or not court.next_game_has_you(): return
	var you_team: int = int(game.player_left.team_id) if game.get("player_left") != null and "team_id" in game.player_left else 0
	var left := int(score[0]) if score.size() > 0 else 0
	var right := int(score[1]) if score.size() > 1 else 0
	var ours := [left, right] if you_team == 0 else [right, left]
	court.record_result(winner_team == you_team, ours)
	var results: Array = court.board().get("results", [])
	_latest = results.back() if not results.is_empty() else {}
	_finish_frame = Engine.get_physics_frames()
	_result_info = {}
	_pending_board = true
	get_tree().create_timer(BOARD_DELAY_S, false).timeout.connect(_show_result)


func _ensure_layer() -> void:
	if is_instance_valid(_layer): return
	_layer = CanvasLayer.new()
	_layer.name = "OpenPlayLayer"
	_layer.layer = LAYER
	add_child(_layer)


func _clear_screens() -> void:
	for node in [_board, _matchup, _result, _card]:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.queue_free()
	_board = null
	_matchup = null
	_result = null
	_card = null


## This game's result: MatchStats' summary and outcome when they were recorded for this game
## (the same physics frame as match_finished), else the court's result without rating or Level.
func result_info() -> Dictionary:
	if not _result_info.is_empty(): return _result_info
	var rec_court: bool = not court.is_rated()
	if ProgressService.last_frame == _finish_frame and str(ProgressService.last_summary.get("mode", "")) == "open_play":
		_result_info = ResultScreen.info_for(ProgressService.last_summary, ProgressService.last_outcome, rec_court)
		return _result_info
	var names: Dictionary = CourtBoard.names_by_id(court.board())
	var ours: Array = _latest.get("team_a", [])
	var theirs: Array = _latest.get("team_b", [])
	var partner := ""
	for id in ours:
		if str(id) != CourtBoard.YOU: partner = str(names.get(str(id), id))
	_result_info = {"won": int(_latest.get("winner", 1)) == 0, "score": _latest.get("score", [0, 0]),
		"partner": partner, "opponents": theirs.map(func(id): return str(names.get(str(id), id))),
		"rated": false, "rec": rec_court, "outcome": {}, "longest_rally": 0,
		"date": Time.get_date_string_from_system()}
	return _result_info


func _show_result() -> void:
	_pending_board = false
	if not is_inside_tree(): return
	_ensure_layer()
	_clear_screens()
	_result = ResultScreen.new()
	_result.name = "Result"
	_result.setup(result_info())
	_result.one_more.connect(_on_play)
	_result.show_board.connect(_show_board)
	_result.show_card.connect(_show_card)
	_layer.add_child(_result)


func _show_card() -> void:
	if not is_instance_valid(_result) or is_instance_valid(_card): return
	_card = ResultCard.new()
	_card.name = "ResultCard"
	_card.setup(result_info())
	_card.closed.connect(_close_card)
	_layer.add_child(_card)


func _close_card() -> void:
	if not is_instance_valid(_card): return
	_card.get_parent().remove_child(_card)
	_card.queue_free()
	_card = null


func _show_board() -> void:
	_pending_board = false
	if not is_inside_tree(): return
	_ensure_layer()
	_clear_screens()
	court.set_format(int(_setting("gameplay.match_format", 0)))
	_board = CourtBoard.new()
	_board.name = "CourtBoard"
	_board.setup(court, {"level": _level(), "format": _format(), "latest": _latest, "leave_caption": WORDS.leave})
	_board.play_pressed.connect(_on_play)
	_board.back_requested.connect(_on_leave)
	_layer.add_child(_board)


func _on_play() -> void:
	court.paddle_in()
	court.play_unseen_games()
	var four: Dictionary = court.draw_next()
	if not court.next_game_has_you():
		push_warning("open play: you are not on court after the unseen games")
		return
	var fmt := _format()
	_lineup = court.lineup_for(four, fmt)
	_clear_screens()
	_matchup = MatchupCard.new()
	_matchup.name = "Matchup"
	_matchup.setup(MatchupCard.info_for(court, four, fmt, true))
	_matchup.ready_pressed.connect(_on_ready)
	_matchup.back_requested.connect(_show_board)
	_layer.add_child(_matchup)


func _on_ready() -> void:
	if not game.start_next_game(_lineup):
		push_warning("open play: start_next_game refused the lineup")
		if is_instance_valid(_matchup): _matchup.clear_starting()
		return
	_latest = {}
	_result_info = {}
	_clear_screens()


## Leave court: the pause menu's Main menu path (PauseController.return_to_title).
func _on_leave() -> void:
	var tree := get_tree()
	if tree.has_meta("open_play_lineup"): tree.remove_meta("open_play_lineup")
	var controller := get_node_or_null("/root/PauseController")
	if controller != null and controller.has_method("return_to_title"):
		controller.return_to_title()
	else:
		tree.paused = false
		tree.change_scene_to_file(TITLE_SCENE)
