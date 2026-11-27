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
## Stage 4 (s4-cup-screens): the board gets {"in_match": true}; its `tournament_pressed` (when the
## board has it) opens the Court 1 Cup: the saved one (profile key CUP_KEY, Tournament.from_dict)
## or a new cup with the court's Rated flag and format, saved at once. The tournament screen's
## PLAY -> play_unseen, lineup_for, the matchup with the round -> "Tap when ready" ->
## game.start_next_game(lineup). A cup game's end (game.lineup.event == "tournament") is handled
## before the court's: cup.record_result, play_unseen, the cup saved; when it is over the medal is
## recorded once (ProgressService.record_event kind "medal") and the saved cup cleared. Its ONE MORE
## opens the tournament screen. A court game on the challenge court that leaves you on top records
## the reign (record_event kind "king_reign"). The events' rewards join the result's rewards.
## Back: tournament -> board; a cup matchup -> the tournament screen.
## Stage 5 (s5-replay-view): the result's info carries mode ("open_play" | "tournament") and the
## match's longest rally (game.photo_history best_rally_path / best_rally_seconds). The result's
## WATCH pauses the match (PauseController.hold_overlay, the low-power loop on) and opens photo
## mode over it with that rally in a clean take; DONE (or Back) closes it and the result shows
## again, unpaused. SAVE keeps the rally through photo_history.save_best_rally.

const OpenPlayCourt = preload("res://scripts/open_play/open_play_court.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const MatchupCard = preload("res://scripts/ui/matchup_card.gd")
const MatchFormat = preload("res://scripts/match_format.gd")
const ResultScreen = preload("res://scripts/ui/result_screen.gd")
const ResultCard = preload("res://scripts/ui/result_card.gd")
const ProgressService = preload("res://scripts/progress/progress_service.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")
const TournamentScreen = preload("res://scripts/ui/tournament_screen.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const PhotoMode = preload("res://scripts/ui/photo_mode.gd")
const CUP_KEY := "cup_active"
const CUP_EVENT := "tournament"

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
var cup: RefCounted                  # the Court 1 Cup in play (or just finished), null before
var _tournament: Control
var _cup_game := false               # the lineup on court is a cup match
var _event_rewards: Array = []       # rewards of this game's record_event calls
var _cup_line: Dictionary = {}       # this cup game for the result: {round, won, medal}
var _photo: Node                     # photo mode opened by the result's WATCH


func setup(owner_game: Node) -> void:
	game = owner_game
	court = OpenPlayCourt.current()
	if game.has_signal("match_finished") and not game.match_finished.is_connected(_on_match_finished):
		game.match_finished.connect(_on_match_finished)


func is_open() -> bool:
	return _pending_board or is_instance_valid(_board) or is_instance_valid(_matchup) \
		or is_instance_valid(_result) or is_instance_valid(_card) or is_instance_valid(_tournament)


## Back: card -> result, result -> board, matchup -> board (true); on the board the pause menu
## opens (false).
func handle_back() -> bool:
	if is_instance_valid(_photo):
		_photo.finish()
		return true
	if is_instance_valid(_card):
		_close_card()
		return true
	if is_instance_valid(_matchup) and _cup_game:
		_show_tournament()
		return true
	if is_instance_valid(_result) or is_instance_valid(_matchup) or is_instance_valid(_tournament):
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
	var you_team: int = int(game.player_left.team_id) if game.get("player_left") != null and "team_id" in game.player_left else 0
	var left := int(score[0]) if score.size() > 0 else 0
	var right := int(score[1]) if score.size() > 1 else 0
	var ours := [left, right] if you_team == 0 else [right, left]
	var won := winner_team == you_team
	_event_rewards = []
	_cup_line = {}
	var lineup: Variant = game.get("lineup")
	_cup_game = lineup is Dictionary and str((lineup as Dictionary).get("event", "")) == CUP_EVENT
	if _cup_game:
		if not _record_cup_game(won, ours): return
	else:
		if court == null or not court.next_game_has_you(): return
		court.record_result(won, ours)
		var results: Array = court.board().get("results", [])
		_latest = results.back() if not results.is_empty() else {}
		_record_reign()
	_finish_frame = Engine.get_physics_frames()
	_result_info = {}
	_pending_board = true
	get_tree().create_timer(BOARD_DELAY_S, false).timeout.connect(_show_result)


## Your cup match is over: into the bracket, the rest of the round drawn, the cup saved; at the
## end the medal is recorded once and the saved cup cleared. False when there is no cup match.
func _record_cup_game(won: bool, ours: Array) -> bool:
	if cup == null: cup = Tournament.from_dict(PlayerProfile.get_value(CUP_KEY, {}))
	if cup == null or cup.next_match().is_empty():
		push_warning("open play: a cup game ended without a cup match")
		return false
	var nm: Dictionary = cup.next_match()
	var was_over: bool = cup.is_over()
	cup.record_result(won, ours)
	cup.play_unseen()
	# The bracket line for the fallback result (names come from the cup, the guest included).
	_latest = {"team_a": nm.team_a, "team_b": nm.team_b, "score": ours, "winner": 0 if won else 1}
	_cup_line = {"round": str(nm.round_id), "won": won, "medal": cup.medal()}
	if cup.is_over() and not was_over:
		var res: Dictionary = ProgressService.record_event({"kind": "medal", "medal": cup.medal()})
		_event_rewards.append_array(res.get("rewards", []))
		PlayerProfile.set_value(CUP_KEY, {})
	elif not cup.is_over():
		PlayerProfile.set_value(CUP_KEY, cup.to_dict())
	return true


## The challenge court: you are on top after this game -> the reign so far (the profile keeps
## the longest; a record reward when an earlier best is beaten).
func _record_reign() -> void:
	if not court.has_method("rule") or court.rule() != OpenPlayCourt.RULE_CHALLENGE: return
	var reign: Dictionary = court.reign()
	if not (reign.get("team", []) as Array).has(CourtBoard.YOU): return
	var res: Dictionary = ProgressService.record_event({"kind": "king_reign", "games": int(reign.get("games", 0))})
	_event_rewards.append_array(res.get("rewards", []))


func _ensure_layer() -> void:
	if is_instance_valid(_layer): return
	_layer = CanvasLayer.new()
	_layer.name = "OpenPlayLayer"
	_layer.layer = LAYER
	add_child(_layer)


func _clear_screens() -> void:
	for node in [_board, _matchup, _result, _card, _tournament]:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.queue_free()
	_board = null
	_matchup = null
	_result = null
	_card = null
	_tournament = null


## This game's result: MatchStats' summary and outcome when they were recorded for this game
## (the same physics frame as match_finished), else the court's result without rating or Level.
func result_info() -> Dictionary:
	if not _result_info.is_empty(): return _result_info
	_result_info = _base_result_info()
	var rewards: Array = _result_info.get("rewards", [])
	rewards.append_array(_event_rewards)
	_result_info["rewards"] = ProgressService.sort_rewards(rewards)
	_result_info["cup"] = _cup_line.duplicate()
	_result_info["mode"] = CUP_EVENT if _cup_game else "open_play"
	var history: Node = _history()
	_result_info["best_rally_path"] = str(history.best_rally_path()) if history != null else ""
	_result_info["best_rally_seconds"] = float(history.best_rally_seconds()) if history != null else 0.0
	return _result_info


func _history() -> Node:
	var history: Variant = game.get("photo_history") if game != null else null
	return history if history is Node and is_instance_valid(history) and (history as Node).has_method("best_rally_path") else null


func _base_result_info() -> Dictionary:
	var rated_game: bool = bool(cup.is_rated()) if _cup_game and cup != null else bool(court.is_rated())
	var rec_court: bool = not rated_game
	# MatchStats names a cup game's mode "tournament" (from the lineup's event), a court game's "open_play".
	if ProgressService.last_frame == _finish_frame and str(ProgressService.last_summary.get("mode", "")) in ["open_play", CUP_EVENT]:
		return ResultScreen.info_for(ProgressService.last_summary, ProgressService.last_outcome, rec_court)
	var names: Dictionary = CourtBoard.names_by_id(court.board())
	if _cup_game and cup != null:
		for id in _latest.get("team_a", []) + _latest.get("team_b", []):
			names[str(id)] = str(cup.player(str(id)).get("name", names.get(str(id), id))) if str(id) != CourtBoard.YOU else CourtBoard.WORDS.you
	var ours: Array = _latest.get("team_a", [])
	var theirs: Array = _latest.get("team_b", [])
	var partner := ""
	for id in ours:
		if str(id) != CourtBoard.YOU: partner = str(names.get(str(id), id))
	return {"won": int(_latest.get("winner", 1)) == 0, "score": _latest.get("score", [0, 0]),
		"partner": partner, "opponents": theirs.map(func(id): return str(names.get(str(id), id))),
		"rated": false, "rec": rec_court, "outcome": {}, "longest_rally": 0,
		"date": Time.get_date_string_from_system(), "rewards": [], "cup": {}}


func _show_result() -> void:
	_pending_board = false
	if not is_inside_tree(): return
	_ensure_layer()
	_clear_screens()
	_result = ResultScreen.new()
	_result.name = "Result"
	_result.setup(result_info())
	_result.one_more.connect(_show_tournament if _cup_game else _on_play)
	_result.show_board.connect(_show_board)
	_result.show_card.connect(_show_card)
	_result.watch_rally.connect(watch_rally)
	var history: Node = _history()
	if history != null: _result.rally_saver = Callable(history, "save_best_rally")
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
	_board.setup(court, {"level": _level(), "format": _format(), "latest": {} if _cup_game else _latest,
		"leave_caption": WORDS.leave, "in_match": true})
	_board.play_pressed.connect(_on_play)
	if _board.has_signal("tournament_pressed"): _board.connect("tournament_pressed", open_tournament)
	_board.back_requested.connect(_on_leave)
	_layer.add_child(_board)


# --- WATCH: the best rally in photo mode -------------------------------------------------------

## Photo mode over the paused match with `path` in a clean take. False when it cannot open.
func watch_rally(path: String) -> bool:
	if is_instance_valid(_photo) or path == "" or not is_instance_valid(_result): return false
	var controller := get_node_or_null("/root/PauseController")
	if controller != null and controller.has_method("hold_overlay"): controller.hold_overlay(self)
	else: get_tree().paused = true
	# Nothing ticks and the screen redraws only when the view changes (as from the pause menu).
	var settings := get_node_or_null("/root/Settings")
	if settings != null and settings.has_method("set_pause_idle"): settings.set_pause_idle(true)
	var photo: Node = PhotoMode.new()
	game.add_child(photo)
	if not photo.begin(_layer):
		photo.queue_free()
		_release_pause()
		return false
	_photo = photo
	photo.closed.connect(_on_photo_closed)
	if not photo.open_rally(path, true): push_warning("open play: the best rally does not load: %s" % path)
	return true


func _on_photo_closed() -> void:
	_photo = null
	_release_pause()


func _release_pause() -> void:
	var controller := get_node_or_null("/root/PauseController")
	if controller != null and controller.has_method("release_overlay"): controller.release_overlay(self)
	else: get_tree().paused = false
	# The low-power loop ends with the pause (another overlay may still hold it).
	var settings := get_node_or_null("/root/Settings")
	if settings != null and settings.has_method("set_pause_idle") and not get_tree().paused: settings.set_pause_idle(false)


# --- The Court 1 Cup ----------------------------------------------------------------------------

## The board's Tournament entry: the cup in play, the saved one, or a new one (saved at once).
func open_tournament() -> void:
	if cup == null or (cup.is_over() and not _cup_game):
		cup = Tournament.from_dict(PlayerProfile.get_value(CUP_KEY, {}))
	if cup == null: _new_cup()
	_show_tournament()


func _new_cup() -> void:
	var fresh: RefCounted = Tournament.new(-1, court.is_rated() if court != null else false, _format())
	if not fresh.start():
		push_warning("open play: the cup could not start")
		return
	cup = fresh
	PlayerProfile.set_value(CUP_KEY, cup.to_dict())


func _show_tournament() -> void:
	_pending_board = false
	if not is_inside_tree(): return
	_ensure_layer()
	_clear_screens()
	_tournament = TournamentScreen.new()
	_tournament.name = "Tournament"
	_tournament.setup(cup, {"format": _format(), "rated": court.is_rated() if court != null else false})
	_tournament.play_pressed.connect(_on_cup_play)
	_tournament.new_cup_pressed.connect(_on_new_cup)
	_tournament.back_requested.connect(_show_board)
	_layer.add_child(_tournament)


func _on_new_cup() -> void:
	_new_cup()
	_cup_game = false
	if is_instance_valid(_tournament): _tournament.setup(cup, {"format": _format()})


func _on_cup_play() -> void:
	if cup == null or cup.next_match().is_empty(): return
	cup.play_unseen()
	_lineup = cup.lineup_for()
	if _lineup.is_empty(): return
	PlayerProfile.set_value(CUP_KEY, cup.to_dict())
	_cup_game = true
	_clear_screens()
	_matchup = MatchupCard.new()
	_matchup.name = "Matchup"
	_matchup.setup(MatchupCard.info_for_cup(cup, cup.next_match(), int(cup.current_format()), true))
	_matchup.ready_pressed.connect(_on_ready)
	_matchup.back_requested.connect(_show_tournament)
	_layer.add_child(_matchup)


func _on_play() -> void:
	_cup_game = false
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
