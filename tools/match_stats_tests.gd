extends SceneTree
## MatchStats + ProgressService (docs/GAME_INTERFACE_UPDATE.md Stage 3), on a fake game node that
## emits game.gd's signals: summary fields (mode, rated, score, partner / opponents with ratings in
## open play, names only in private games), points won / lost, your own misses by cause, timing
## counts, longest rally, left_early (scene left or reset mid-game, rated only, after a serve),
## practice and the controls lesson skipped; ProgressService saves the progress and logs one
## {"event": "progress"} line, all under user://swarm_test/s4-foundation/ (removed afterwards).
## Stage 4 (s4-foundation): summary.shots from fake hits and bounces through ShotTracker (used,
## PERFECT, landed; withheld_style wins; partner and opponent hits not yours), court_rule, event,
## and mode "tournament".
## Run: godot --headless --path . -s tools/match_stats_tests.gd

const PlayerProfile = preload("res://scripts/player_profile.gd")
const MatchStats = preload("res://scripts/progress/match_stats.gd")
const ProgressService = preload("res://scripts/progress/progress_service.gd")
const MatchFormat = preload("res://scripts/match_format.gd")
const ShotNames = preload("res://scripts/shot_names.gd")
const ShotTracker = preload("res://scripts/progress/shot_tracker.gd")
const TEST_PARENT := "user://swarm_test/"
const TEST_ROOT := "user://swarm_test/s4-foundation/"

var _fails := 0
var _checks := 0


class FakeActor extends Node:
	var team_id := 0
	var is_ai := true
	var actor_id := 0
	func get_actor_id() -> int: return actor_id


class FakeHud extends Node:
	var doubles := true
	func team_name(team: int) -> String:
		if doubles: return "Your team" if team == 0 else "Opponents"
		return "You" if team == 0 else "AI"


class FakeBall extends Node3D:
	signal actor_hit_paddle(actor_id: int, team_id: int, court_side: int)
	signal bounced(position: Vector3)
	var linear_velocity := Vector3.ZERO
	var was_volley := false


class FakeGame extends Node:
	signal point_finished(ending: Dictionary)
	signal human_timing_read(word: String)
	signal match_finished(winner_team: int, score: Array)
	signal match_reset(score_before: Array)
	var controls_lesson_active := false
	var open_play_active := false
	var doubles_mode := true
	var rated_match := false
	var lineup: Dictionary = {}
	var match_format_id := MatchFormat.SIDEOUT_7
	var _serves_this_match := 0
	var score_left := 0
	var score_right := 0
	var practice := false
	var player_left: Node
	var hud: Node
	var _players: Array = []
	var ball: Node3D = null
	func make(doubles: bool) -> void:
		doubles_mode = doubles
		hud = FakeHud.new()
		hud.doubles = doubles
		add_child(hud)
		var seats := [[0, 0, false], [1, 1, true]] + ([[2, 0, true], [3, 1, true]] if doubles else [])
		for seat in seats:
			var a := FakeActor.new()
			a.actor_id = seat[0]
			a.team_id = seat[1]
			a.is_ai = seat[2]
			add_child(a)
			_players.append(a)
		player_left = _players[0]
	func get_players() -> Array: return _players
	func get_human_actor() -> Node:
		for a in _players:
			if not a.is_ai: return a
		return null
	func _is_practice() -> bool: return practice
	func actor_label(actor) -> String:
		if not actor.is_ai: return "You"
		if actor.team_id == 0: return "Partner"
		return "Opponent %d" % (1 if actor.actor_id == 1 else 2)


func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _remove_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path): return
	var dir := DirAccess.open(path)
	for f in dir.get_files(): dir.remove(f)
	for sub in dir.get_directories(): _remove_dir(path.path_join(sub) + "/")
	DirAccess.remove_absolute(path)


func _game(doubles := true, open_play := false, rated := false, with_ball := false) -> FakeGame:
	var g := FakeGame.new()
	g.make(doubles)
	if with_ball:
		g.ball = FakeBall.new()
		g.add_child(g.ball)
	g.open_play_active = open_play
	g.rated_match = rated
	if open_play:
		g.lineup = {"format": MatchFormat.SIDEOUT_7, "rated": rated, "actors": {
			1: {"id": "mara", "name": "Mara", "look": "x", "style": 0, "level": 2, "rating": 3.6},
			2: {"id": "lito", "name": "Lito", "look": "x", "style": 0, "level": 1, "rating": 3.2},
			3: {"id": "dex", "name": "Dex", "look": "x", "style": 0, "level": 2, "rating": 3.8}}}
	root.add_child(g)
	var stats := MatchStats.new()
	stats.name = "MatchStats"
	g.add_child(stats)
	stats.setup(g)
	return g


func _stats(g: Node) -> Node:
	return g.get_node("MatchStats")


func _point(g: FakeGame, winner: int, shots: int, actor := 1, ending := "WINNER", why := "", cause := "") -> void:
	g.point_finished.emit({"winner": winner, "shots": shots, "actor": actor, "ending": ending, "why": why, "cause": cause})
	if winner == 0: g.score_left += 1
	else: g.score_right += 1


func _progress_lines() -> Array:
	return PlayerProfile.read_play_log().filter(func(e): return str(e.get("event", "")) == "progress")


func _run() -> void:
	_remove_dir(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	ProgressService.clear_last()

	# --- Open play, rated: summary fields, misses, timing, rally ----------------------------
	var g := _game(true, true, true)
	g._serves_this_match = 1
	_point(g, 0, 3)
	_point(g, 1, 9, 0, "UNFORCED_ERROR", "EARLY", "net")      # your miss, stamp word wins
	_point(g, 1, 5, 0, "FORCED_ERROR", "", "out")             # your miss, where it went
	_point(g, 1, 4, 2, "UNFORCED_ERROR", "LATE", "net")       # partner's miss: not yours
	_point(g, 1, 2, 0, "RULE_FAULT", "", "")                  # a fault is not a miss
	_point(g, 0, 6, 0, "UNFORCED_ERROR", "SPIN", "out")       # unknown stamp word -> OUT
	_point(g, 0, 1)
	for w in ["PERFECT", "PERFECT", "good", "LATE", "bogus"]: g.human_timing_read.emit(w)
	g.match_finished.emit(0, [7, 4])
	var s: Dictionary = _stats(g).last_summary
	_check(s.get("mode") == "open_play" and s.get("rated") == true and s.get("won") == true and s.get("left_early") == false, "open play rated won summary (%s)" % [[s.get("mode"), s.get("rated"), s.get("won")]])
	_check(s.get("score") == [7, 4] and int(s.get("target")) == 7 and int(s.get("format")) == MatchFormat.SIDEOUT_7, "score ours first, target 7, format")
	_check(s.get("partner", {}).get("name") == "Lito" and is_equal_approx(float(s.partner.get("rating", 0)), 3.2) and int(s.partner.get("level", -1)) == 1, "partner from the lineup with rating and level")
	var opp_names: Array = s.get("opponents", []).map(func(o): return o.name)
	_check(opp_names == ["Mara", "Dex"] and s.opponents.all(func(o): return o.has("rating") and o.has("level")), "opponents from the lineup with ratings (%s)" % [opp_names])
	_check(int(s.get("points_won")) == 3 and int(s.get("points_lost")) == 4, "points won 3 / lost 4 (%d / %d)" % [int(s.get("points_won")), int(s.get("points_lost"))])
	_check(s.get("misses") == {"EARLY": 1, "OUT": 2}, "your misses by cause: EARLY 1, OUT 2 (%s)" % [s.get("misses")])
	_check(s.get("timing") == {"PERFECT": 2, "GOOD": 1, "LATE": 1}, "timing counts, unknown word ignored (%s)" % [s.get("timing")])
	_check(int(s.get("longest_rally")) == 9, "longest rally 9 shots")
	_check(str(s.get("date", "")).length() == 10 and float(s.get("minutes", -1)) >= 0.0, "date YYYY-MM-DD and minutes")
	var o: Dictionary = ProgressService.last_outcome
	_check(bool(o.get("counted")) and bool(o.get("rated")) and int(o.get("placement_game")) == 1 and bool(o.get("unrated")), "outcome: counted, rated, placement game 1, unrated")
	_check(str(o.get("takeaway", {}).get("cause", "")) == "OUT", "takeaway names your most frequent miss (OUT)")
	_check(ProgressService.last_saved, "progress saved")
	PlayerProfile.drop_cache()
	var p: Dictionary = PlayerProfile.get_progress()
	_check(int(p.get("rating", {}).get("games", 0)) == 1 and int(p.get("records", {}).get("games", 0)) == 1 and int(p.get("records", {}).get("wins", 0)) == 1, "profile.json holds 1 rated game and 1 win")
	var lines := _progress_lines()
	_check(lines.size() == 1, "one progress line in the play log (%d)" % lines.size())
	if lines.size() == 1:
		var l: Dictionary = lines[0]
		var keys_ok := ["rated", "counted", "games", "rating", "provisional", "placement_game", "level"].all(func(k): return l.has(k))
		_check(keys_ok and l.rated == true and l.counted == true and int(l.games) == 1 and int(l.placement_game) == 1, "progress line fields (%s)" % [l])
	_check(FileAccess.file_exists(TEST_ROOT + "profile.json") and not FileAccess.file_exists("user://swarm_test/s3-result/../profile.json"), "written under the test folder")
	# A second finish signal does nothing; leaving after the finish records nothing.
	g.match_finished.emit(0, [7, 4])
	g.queue_free()
	await process_frame
	_check(_progress_lines().size() == 1, "no second record after the finish (finish twice, then leave)")

	# --- Private doubles: names the match shows, no ratings ------------------------------------
	g = _game(true, false, false)
	g._serves_this_match = 1
	_point(g, 1, 4)
	g.match_finished.emit(1, [3, 11])
	s = _stats(g).last_summary
	_check(s.get("mode") == "doubles" and s.get("rated") == false and s.get("won") == false, "private doubles: mode doubles, not rated, lost")
	_check(s.get("partner", {}).get("name") == "Partner" and not s.partner.has("rating"), "private partner named as the match shows, no rating")
	_check(s.get("opponents", []).map(func(x): return x.name) == ["Opponent 1", "Opponent 2"] and s.opponents.all(func(x): return not x.has("rating")), "private opponents, no ratings")
	o = ProgressService.last_outcome
	_check(bool(o.get("counted")) and not bool(o.get("rated")) and is_equal_approx(float(o.get("delta")), 0.0), "private game counts for Level and records, not the rating")
	# Rematch in the same scene: a fresh match.
	g.match_reset.emit([3, 11])
	_check(int(_stats(g)._points_won) == 0 and int(_stats(g)._points_lost) == 0 and _stats(g)._misses.is_empty(), "match_reset starts a fresh match")
	g.queue_free()
	await process_frame

	# --- Singles ---------------------------------------------------------------------------------
	g = _game(false, false, false)
	_point(g, 0, 2)
	g.match_finished.emit(0, [11, 9])
	s = _stats(g).last_summary
	_check(s.get("mode") == "singles" and s.get("partner") == {} and s.get("opponents", []).size() == 1 and s.opponents[0].name == "Opponent 1", "singles: no partner, one opponent")
	g.queue_free()
	await process_frame

	# --- Left early -------------------------------------------------------------------------------
	var before := _progress_lines().size()
	g = _game(true, true, true)
	g._serves_this_match = 2
	_point(g, 1, 3)
	g.queue_free()
	await process_frame
	var last: Dictionary = ProgressService.last_summary
	_check(_progress_lines().size() == before + 1 and bool(last.get("left_early")) and bool(last.get("rated")) and not bool(last.get("won")), "rated game left after a serve: left_early, a rated loss")
	_check(bool(ProgressService.last_outcome.get("rated")) and int(ProgressService.last_outcome.get("placement_game")) == 2, "left early counts as a rated game (placement game 2)")
	_check(int(ProgressService.last_outcome.get("level_after")) == int(ProgressService.last_outcome.get("level_before")) and int(ProgressService.last_outcome.get("xp_after")) == int(ProgressService.last_outcome.get("xp_before")), "left early earns no Level XP")
	before = _progress_lines().size()
	g = _game(true, true, true)
	g._serves_this_match = 0
	g.queue_free()
	await process_frame
	_check(_progress_lines().size() == before, "rated game left before the first serve records nothing")
	g = _game(true, true, false)
	g._serves_this_match = 3
	_point(g, 0, 3)
	g.queue_free()
	await process_frame
	_check(_progress_lines().size() == before, "Rec game left early records nothing")
	g = _game(true, true, true)
	g._serves_this_match = 1
	_point(g, 0, 3)
	g.match_reset.emit([1, 0])
	g._serves_this_match = 0   # game.gd's _reset_match zeroes it right after the signal
	_check(_progress_lines().size() == before + 1 and bool(ProgressService.last_summary.get("left_early")), "a reset mid rated game is leaving early")
	g.queue_free()
	await process_frame
	_check(_progress_lines().size() == before + 1, "the reset game is not recorded twice on leaving")

	# --- Practice and the lesson ------------------------------------------------------------------
	before = _progress_lines().size()
	g = _game(true, false, false)
	g.practice = true
	_point(g, 0, 3)
	g.match_finished.emit(0, [11, 0])
	_check(_stats(g).last_summary.is_empty() and _progress_lines().size() == before, "practice records nothing")
	g.queue_free()
	g = _game(true, false, false)
	g.controls_lesson_active = true
	g.match_finished.emit(0, [11, 0])
	_check(_stats(g).last_summary.is_empty() and _progress_lines().size() == before, "controls lesson records nothing")
	g.queue_free()
	g = _game(true, true, true)
	g.controls_lesson_active = true
	g._serves_this_match = 2
	g.queue_free()
	await process_frame
	_check(_progress_lines().size() == before, "lesson left early records nothing")

	await _shots_checks()

	# --- miss_cause ---------------------------------------------------------------------------------
	_check(MatchStats.miss_cause({"why": "too low to drive", "cause": "net"}) == "TOO LOW TO DRIVE" and MatchStats.miss_cause({"why": "", "cause": ""}) == "", "miss_cause: stamp word, else NET/OUT, else nothing")

	PlayerProfile.root = "user://"
	PlayerProfile.drop_cache()
	_remove_dir(TEST_ROOT)
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test folder removed")
	DirAccess.remove_absolute(TEST_PARENT)
	print("MATCH STATS  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)



## One hit: the meta and velocity are set before the signal, as in game.gd's hit paths.
func _hit(g: FakeGame, actor: int, z: float, vel: Vector3, profile: Dictionary = {}, height := 0.5, volley := false) -> void:
	var b: FakeBall = g.ball
	var team: int = 0 if actor in [0, 2] else 1
	b.global_position = Vector3(0.3, height, z)
	b.linear_velocity = vel
	b.was_volley = volley
	b.set_meta("shot_profile", profile)
	b.actor_hit_paddle.emit(actor, team, team)


func _bounce(g: FakeGame, x: float, z: float) -> void:
	g.ball.bounced.emit(Vector3(x, 0.08, z))


func _shots_checks() -> void:
	var g := _game(true, true, false, true)
	g.lineup["court_rule"] = 1
	g.lineup["rule"] = "3 wins and split"  # display text (open play): never read as the number
	g.lineup["event"] = "tournament"
	var done: Array = []
	_stats(g)._tracker.shot_done.connect(func(k, pf, ld): done.append([k, pf, ld]))
	var soft := Vector3(0, 2.0, -4.0)
	var hard := Vector3(0, 1.0, -16.0)
	var drive_key: String = ShotNames.classify({}, hard, false, 3, 1.5, 0.5)
	# Point 1: return (opp), your third shot lands in and is returned; your PERFECT dink bounces on your side.
	_hit(g, 1, -5.0, Vector3(0, 3, 8))
	g.human_timing_read.emit("GOOD")
	_hit(g, 0, 1.5, soft, {"tactic": "DROP"})
	_bounce(g, 0.5, -2.0)
	_hit(g, 3, -2.0, Vector3(0, 1, 5))
	g.human_timing_read.emit("PERFECT")
	_hit(g, 0, 1.5, soft, {"tactic": "DINK"})
	_bounce(g, 0.2, 1.0)
	_point(g, 1, 5, 0, "UNFORCED_ERROR", "", "net")
	# Point 2: a withheld style keeps its own key; it bounces wide (out).
	_hit(g, 1, -5.0, Vector3(0, 3, 8))
	g.human_timing_read.emit("PERFECT")
	_hit(g, 0, 1.5, soft, {"tactic": "DINK", "style": "ROLL_DINK", "withheld_style": "ROLL_DINK"})
	_bounce(g, 4.0, -2.0)
	_point(g, 1, 2, 0, "UNFORCED_ERROR", "", "out")
	# Point 3: partner and opponents hit; your PERFECT dink lands and is not returned.
	_hit(g, 1, -5.0, Vector3(0, 3, 8))
	_hit(g, 2, 1.0, soft)
	_hit(g, 3, -1.5, Vector3(0, 1, 4))
	g.human_timing_read.emit("PERFECT")
	_hit(g, 0, 1.5, soft, {"tactic": "DINK"})
	_bounce(g, -0.5, -1.2)
	_bounce(g, -0.5, -2.8)
	_point(g, 0, 4, 0, "WINNER")
	# Point 4: your third-shot drive goes into the net: not landed. The partner's errors are not yours.
	_hit(g, 1, -5.0, Vector3(0, 3, 8))
	_hit(g, 0, 1.5, hard, {})
	_point(g, 1, 2, 0, "UNFORCED_ERROR", "", "net")
	# Point 5: a ball in the air when the opponents fault (your team wins the point): landed.
	_hit(g, 1, -5.0, Vector3(0, 3, 8))
	_hit(g, 2, 1.0, soft)
	_hit(g, 3, -1.5, Vector3(0, 1, 4))
	_hit(g, 0, 1.5, soft, {"tactic": "DINK"})
	_point(g, 0, 4, 1, "RULE_FAULT")
	g.match_finished.emit(1, [2, 7])
	var s: Dictionary = _stats(g).last_summary
	var shots: Dictionary = s.get("shots", {})
	print("      shots %s" % [shots])
	_check(shots.get("THIRD_DROP", {}) == {"used": 1, "perfect": 0, "landed": 1}, "third drop: used 1, landed (returned by the opponents)")
	_check(shots.get("DINK", {}) == {"used": 3, "perfect": 2, "landed": 2}, "dink: used 3, PERFECT 2, landed 2 (own side bounce not landed)")
	_check(shots.get("ROLL_DINK", {}) == {"used": 1, "perfect": 1, "landed": 0}, "withheld_style key wins; a wide bounce is not landed")
	_check(shots.get(drive_key, {}) == {"used": 1, "perfect": 0, "landed": 0}, "%s into the net: not landed" % drive_key)
	_check(shots.keys().size() == 4, "only your hits are counted (%s)" % [shots.keys()])
	_check(done.size() == 6 and done.filter(func(d): return d[2]).size() == 3, "shot_done once per hit of yours (%d, %d landed)" % [done.size(), done.filter(func(d): return d[2]).size()])
	_check(g.ball.has_meta("shot_profile"), "the shot_profile meta is left for match_feel")
	_check(int(s.get("court_rule", -1)) == 1 and str(s.get("event", "x")) == "tournament" and s.get("mode") == "tournament", "court_rule 1, event and mode tournament")
	_check(bool(ProgressService.last_outcome.get("counted")) and int(PlayerProfile.get_progress().get("cup", {}).get("played", -1)) == 0, "a tournament game counts (the cup is set by events, not games)")
	g.match_reset.emit([2, 7])
	_check(_stats(g)._tracker.counts().is_empty(), "match_reset clears the shot counts")
	g.queue_free()
	await process_frame
	# A plain game: no lineup keys.
	g = _game(true, false, false, true)
	g.lineup["rule"] = "1 game, winners stay"  # open play's display text alone: court_rule stays 0
	g.match_finished.emit(0, [11, 3])
	s = _stats(g).last_summary
	_check(int(s.get("court_rule", -1)) == 0 and str(s.get("event", "x")) == "" and s.get("shots") == {} and s.get("mode") == "doubles", "private game: court_rule 0, event '', shots {}")
	g.queue_free()
	await process_frame
	# The tracker alone (the trial node's use): lines in, a net-side bounce not.
	_check(ShotTracker.in_other_court(Vector3(3.05, 0.08, -6.70), -1.0) and not ShotTracker.in_other_court(Vector3(0, 0.08, 1.0), -1.0)
		and not ShotTracker.in_other_court(Vector3(3.2, 0.08, -3.0), -1.0) and ShotTracker.in_other_court(Vector3(0, 0.08, 2.0), 1.0), "in_other_court: lines in, own side and wide out")
