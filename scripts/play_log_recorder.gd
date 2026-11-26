extends Node
## Writes one play-log entry per match (scripts/player_profile.gd). Signal-driven only: no
## _process, so it costs nothing per frame or while paused. Added by game.gd as "PlayLog",
## never under --autoplay.
##
## Entry: {"event":"match","match_id":<unix msec of its first serve>,"mode":"doubles|singles|
## practice|lesson|open_play","format":"eleven|sideout7|rally7","result":"win|loss|none",
## "score":[l,r],"minutes":float,"ended":"finished|quit|backgrounded","first_serve_s":float|null,
## "between_s":float|null}. "format" is the match's format (scripts/match_format.gd log key),
## read at its first serve like the mode.
## A match backgrounded on the phone writes an entry once; if it then finishes or is quit, a
## second entry with the same match_id follows. Readers keep the LAST entry per match_id.
## A practice entry closes when practice stops (practice_stopped, ended "finished"), so the match
## that follows opens its own entry at its next serve; a drill opened mid-match does not touch the
## open match entry. A match reset (game.match_reset: pause-menu Reset) quits the open entry.

const PlayerProfile = preload("res://scripts/player_profile.gd")
const MatchFormat = preload("res://scripts/match_format.gd")

var _game: Node
var _open := false                 # a match has had its first serve and has no final entry yet
var _match_id := 0
var _start_msec := 0
var _mode := ""
var _format := ""
var _first_serve_s: Variant = null
var _between_s: Variant = null
var _backgrounded_written := false

func setup(game: Node) -> void:
	_game = game
	if _skipped(): return
	PlayerProfile.start_session()
	if "game_serve" in game and game.game_serve != null and game.game_serve.has_signal("serve_launched"):
		game.game_serve.serve_launched.connect(_on_serve_launched)
	if game.has_signal("match_finished"):
		game.match_finished.connect(_on_match_finished)
	if game.has_signal("match_reset"):
		game.match_reset.connect(_on_match_reset)
	var launcher = game.get("practice_launcher")
	if launcher != null and launcher.has_signal("practice_stopped"):
		launcher.practice_stopped.connect(_on_practice_stopped)

func _skipped() -> bool:
	return _game == null or bool(_game.get("pose_studio_from_title"))

func _on_serve_launched(_team: int = -1) -> void:
	if _skipped(): return
	if _open:
		# Fallback when practice_stopped did not reach us: a real serve after a practice entry.
		if _mode != "practice" or _current_mode() == "practice": return
		_write("finished", -1, _current_score())
		_close()
	var now := Time.get_ticks_msec()
	_open = true
	_backgrounded_written = false
	_match_id = int(Time.get_unix_time_from_system() * 1000.0)
	_start_msec = now
	_mode = _current_mode()
	_format = MatchFormat.log_key(int(_game.get("match_format_id")) if _game.get("match_format_id") != null else MatchFormat.CLASSIC)
	_first_serve_s = null
	if not PlayerProfile.first_serve_logged:
		PlayerProfile.first_serve_logged = true
		_first_serve_s = snappedf(now / 1000.0, 0.01)
	_between_s = snappedf((now - PlayerProfile.last_match_end_msec) / 1000.0, 0.01) if PlayerProfile.last_match_end_msec >= 0 else null

func _current_mode() -> String:
	if bool(_game.get("controls_lesson_active")): return "lesson"
	if _game.has_method("_is_practice") and _game._is_practice(): return "practice"
	if bool(_game.get("open_play_active")): return "open_play"
	return "doubles" if bool(_game.get("doubles_mode")) else "singles"

func _on_match_finished(winner_team: int, score: Array) -> void:
	if not _open or _skipped(): return
	_write("finished", winner_team, score)
	_close()

func _on_match_reset(score_before: Array = []) -> void:
	if not _open or _skipped(): return
	_write("quit", -1, score_before if score_before.size() >= 2 else _current_score())
	_close()

func _on_practice_stopped() -> void:
	if not _open or _mode != "practice" or _skipped(): return
	_write("finished", -1, _current_score())
	_close()

func _write(ended: String, winner_team: int, score: Array) -> void:
	var result := "none"
	if _mode != "practice" and winner_team in [0, 1]:
		var human = _game.get("player_left")
		var team: int = int(human.team_id) if human != null and "team_id" in human else 0
		result = "win" if winner_team == team else "loss"
	PlayerProfile.append_play({"event": "match", "match_id": _match_id, "mode": _mode, "format": _format, "result": result,
		"score": [int(score[0]), int(score[1])] if score.size() >= 2 and _mode != "practice" else [0, 0],
		"minutes": snappedf((Time.get_ticks_msec() - _start_msec) / 60000.0, 0.01), "ended": ended,
		"first_serve_s": _first_serve_s, "between_s": _between_s})

func _close() -> void:
	_open = false
	PlayerProfile.last_match_end_msec = Time.get_ticks_msec()

func _current_score() -> Array:
	return [int(_game.get("score_left")), int(_game.get("score_right"))]

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and _open and not _backgrounded_written and not _skipped():
		_backgrounded_written = true
		_write("backgrounded", -1, _current_score())

func _exit_tree() -> void:
	if not _open or _game == null or not is_instance_valid(_game) or _skipped(): return
	_write("quit", -1, _current_score())
	_close()
