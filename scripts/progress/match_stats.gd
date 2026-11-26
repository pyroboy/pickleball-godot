extends Node
## Per-match statistics (docs/GAME_INTERFACE_UPDATE.md Stage 3): collects one match's SUMMARY in
## scripts/progress/progress_book.gd's schema and, when the match ends, hands it to
## ProgressService.record_match (PUPR, Level, records, the You screen's stats).
## game.gd adds this node as "MatchStats" (never under autoplay, not when Pose Studio opened from
## the title) and calls setup(game). Signal-driven: no _process, nothing ticks while paused.
##
## Read from the game: point_finished(ending) (points, longest rally, your own misses),
## human_timing_read(word), match_finished(winner_team, score), match_reset (a new game in the
## same scene: open play's next game, Rematch, the pause menu's Restart). Practice and the controls
## lesson record nothing. A rated game left after its first serve and before its end (scene left,
## or reset mid-game) records left_early = true: a rated loss.
## Stage 4: your own shots through ShotTracker (game.ball's actor_hit_paddle and bounced) into
## summary.shots, plus summary.court_rule and summary.event from the lineup; mode "tournament"
## when lineup.event is "tournament".

const ProgressService := preload("res://scripts/progress/progress_service.gd")
const MatchFormat := preload("res://scripts/match_format.gd")
const PointEnding := preload("res://scripts/point_ending.gd")
const ShotTracker := preload("res://scripts/progress/shot_tracker.gd")

## Miss words the player can see on the stamp (shot_execution_error.gd mishit causes).
const VISIBLE_MISS_WORDS := ["EARLY", "LATE", "MOVING", "TOO LOW TO DRIVE", "LOW STAMINA"]
const MISS_ENDINGS := [PointEnding.UNFORCED_ERROR, PointEnding.FORCED_ERROR]
const TIMING_WORDS := ["PERFECT", "GOOD", "EARLY", "LATE"]

var game: Node
var _points_won := 0
var _points_lost := 0
var _misses: Dictionary = {}
var _timing: Dictionary = {}
var _longest := 0
var _started_msec := 0
var _finished := false
var _recorded := false
var _tracker: RefCounted = ShotTracker.new()
## The latest summary and outcome this node recorded ({} before).
var last_summary: Dictionary = {}
var last_outcome: Dictionary = {}


func setup(owner_game: Node) -> void:
	game = owner_game
	_begin()
	var ball: Variant = game.get("ball")
	if ball is Object and ball != null:
		_tracker.track(ball, _your_actor(), _your_team(), _you())
	for pair in [["point_finished", _on_point_finished], ["human_timing_read", _on_timing_read],
			["match_finished", _on_match_finished], ["match_reset", _on_match_reset]]:
		if game.has_signal(pair[0]) and not game.is_connected(pair[0], pair[1]):
			game.connect(pair[0], pair[1])


func _begin() -> void:
	_points_won = 0
	_points_lost = 0
	_misses = {}
	_timing = {}
	_longest = 0
	_started_msec = Time.get_ticks_msec()
	_finished = false
	_recorded = false
	_tracker.reset()


## Practice, the open practice wall and the controls lesson never count.
func skipped() -> bool:
	if game == null: return true
	if bool(game.get("controls_lesson_active")): return true
	if game.has_method("_is_practice") and bool(game._is_practice()): return true
	if game.is_inside_tree() and bool(game.get_tree().get_meta("open_practice", false)): return true
	return false


func mode() -> String:
	if str(_lineup().get("event", "")) == "tournament": return "tournament"
	if bool(game.get("open_play_active")): return "open_play"
	return "doubles" if bool(game.get("doubles_mode")) else "singles"


## Your seat: the human actor, else (all four seats AI, as in the headless tests) player_left.
func _you() -> Node:
	var you: Node = game.get_human_actor() if game.has_method("get_human_actor") else null
	return you if you != null else game.get("player_left")


func _your_team() -> int:
	var you := _you()
	return int(you.team_id) if you != null else 0


func _your_actor() -> int:
	var you := _you()
	return int(you.get_actor_id()) if you != null and you.has_method("get_actor_id") else 0


func _lineup() -> Dictionary:
	var lineup: Variant = game.get("lineup") if game != null else null
	return lineup if lineup is Dictionary else {}


func _on_point_finished(ending: Dictionary) -> void:
	if _finished or skipped(): return
	_tracker.point_ended(ending)
	if int(ending.get("winner", -1)) == _your_team(): _points_won += 1
	else: _points_lost += 1
	_longest = maxi(_longest, int(ending.get("shots", 0)))
	if int(ending.get("actor", -1)) != _your_actor() or not MISS_ENDINGS.has(str(ending.get("ending", ""))): return
	var cause := miss_cause(ending)
	if cause != "": _misses[cause] = int(_misses.get(cause, 0)) + 1


## The visible cause of one of your misses: the stamp's own word when it is one of
## VISIBLE_MISS_WORDS, else where the ball went (NET / OUT); "" when neither is known.
static func miss_cause(ending: Dictionary) -> String:
	var why := str(ending.get("why", "")).to_upper().strip_edges()
	if VISIBLE_MISS_WORDS.has(why): return why
	match str(ending.get("cause", "")).to_lower():
		"net": return "NET"
		"out": return "OUT"
	return ""


func _on_timing_read(word: String) -> void:
	if _finished or skipped(): return
	var w := word.to_upper().strip_edges()
	_tracker.note_timing(w)
	if TIMING_WORDS.has(w): _timing[w] = int(_timing.get(w, 0)) + 1


func _on_match_finished(winner_team: int, score: Array) -> void:
	if _finished: return
	_finished = true
	if skipped(): return
	_record(build_summary(winner_team == _your_team(), score, false))


## A new game in this scene: an unfinished rated game that had served is left early first.
func _on_match_reset(_score_before: Array) -> void:
	_leave_if_rated()
	_begin()


func _exit_tree() -> void:
	_leave_if_rated()
	_tracker.untrack()


func _leave_if_rated() -> void:
	if game == null or _finished or _recorded or skipped(): return
	if not bool(game.get("rated_match")): return
	if int(game.get("_serves_this_match") if game.get("_serves_this_match") != null else 0) <= 0: return
	_finished = true
	_record(build_summary(false, [int(game.get("score_left")), int(game.get("score_right"))], true))


func _record(summary: Dictionary) -> void:
	_recorded = true
	last_summary = summary
	last_outcome = ProgressService.record_match(summary)


## The SUMMARY (progress_book.gd header). `score` is the game's [left, right] (team 0 first).
func build_summary(won: bool, score: Array, left_early: bool) -> Dictionary:
	var team := _your_team()
	var a := int(score[0]) if score.size() > 0 else 0
	var b := int(score[1]) if score.size() > 1 else 0
	var fmt := int(game.get("match_format_id")) if game.get("match_format_id") != null else MatchFormat.CLASSIC
	var people := _people()
	return {"mode": mode(), "rated": bool(game.get("rated_match")), "won": won and not left_early,
		"left_early": left_early, "score": [a, b] if team == 0 else [b, a],
		"target": MatchFormat.target(fmt), "format": fmt,
		"partner": people.partner, "opponents": people.opponents,
		"points_won": _points_won, "points_lost": _points_lost,
		"misses": _misses.duplicate(), "timing": _timing.duplicate(), "longest_rally": _longest,
		"minutes": snappedf(float(Time.get_ticks_msec() - _started_msec) / 60000.0, 0.01),
		"date": Time.get_date_string_from_system(),
		"shots": _tracker.counts(), "court_rule": _court_rule(),
		"event": str(_lineup().get("event", ""))}


## The court's rule number from lineup.court_rule (0 plain, 1 challenge court). lineup.rule is
## display text in open play ("Winners stay and split") and is never read here: int() of a
## string quietly gives 0, or a wrong number when the text starts with a digit.
func _court_rule() -> int:
	var v: Variant = _lineup().get("court_rule", 0)
	return int(v) if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT else 0


## Partner and opponents. Open play: from the lineup, with ratings and levels. Private games:
## the names the match shows (actor_label, else the HUD team name), no ratings.
func _people() -> Dictionary:
	var team := _your_team()
	var you := _you()
	var partner: Dictionary = {}
	var opponents: Array = []
	var open_play := bool(game.get("open_play_active"))
	var lineup: Dictionary = game.get("lineup") if game.get("lineup") is Dictionary else {}
	var actors: Array = game.get_players() if game.has_method("get_players") else []
	for actor in actors:
		if actor == you: continue
		var entry := _person(actor, open_play, lineup)
		if int(actor.team_id) == team: partner = entry
		else: opponents.append(entry)
	if opponents.is_empty():
		var hud: Variant = game.get("hud")
		var label: String = hud.team_name(1 - team) if hud != null and hud.has_method("team_name") else "Opponents"
		opponents.append({"id": "team_%d" % (1 - team), "name": label})
	return {"partner": partner, "opponents": opponents}


func _person(actor: Node, open_play: bool, lineup: Dictionary) -> Dictionary:
	var aid := int(actor.get_actor_id()) if actor.has_method("get_actor_id") else -1
	if open_play:
		var actors: Variant = lineup.get("actors", {})
		var entry: Variant = null
		if actors is Dictionary:
			entry = actors.get(aid, actors.get(str(aid), null))
		if entry is Dictionary:
			var out := {"id": str(entry.get("id", "actor_%d" % aid)), "name": str(entry.get("name", ""))}
			if entry.has("rating"): out["rating"] = float(entry.rating)
			if entry.has("level"): out["level"] = int(entry.level)
			return out
	var shown: String = game.actor_label(actor) if game.has_method("actor_label") else "Player"
	return {"id": "actor_%d" % aid, "name": shown}
