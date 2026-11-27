extends SceneTree
## Match formats (scripts/match_format.gd): ledger and singles rules for To 11, Side-out to 7
## and Rally scoring to 7, then real matches: scenes/game.tscn in singles and doubles with
## MatchFormat.override = 1 and 2 (and -1 for doubles: still to 11), rally ends driven through
## the real rally scorer (rally_scorer._emit -> rally_ended -> game._on_rally_ended) until the
## match is over. Runs under RuntimePolicy.autoplay (all four seats AI, no play log, settings
## from defaults), never writes user://.
## Run: godot --headless --path . --fixed-fps 60 -s tools/match_format_tests.gd -- --mobile-runtime

const MatchFormat = preload("res://scripts/match_format.gd")
const State = preload("res://scripts/doubles_match_state.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	_format_unit_tests()
	_ledger_tests()
	_singles_tests()
	process_frame.connect(_scene_tests, CONNECT_ONE_SHOT)

# ------------------------------------------------------------------ pure rules

func _format_unit_tests() -> void:
	_check(MatchFormat.valid(7) == MatchFormat.CLASSIC and MatchFormat.valid(-1) == MatchFormat.CLASSIC and MatchFormat.valid("2") == MatchFormat.CLASSIC, "invalid id -> CLASSIC")
	MatchFormat.override = 9
	_check(MatchFormat.current() == MatchFormat.CLASSIC, "invalid override -> CLASSIC")
	MatchFormat.override = 2
	_check(MatchFormat.current() == MatchFormat.RALLY_7, "override wins over the setting")
	MatchFormat.override = -1
	_check(MatchFormat.target(0) == 11 and MatchFormat.target(1) == 7 and MatchFormat.target(2) == 7, "targets 11 / 7 / 7")
	_check(MatchFormat.end_change_at(0) == 6 and MatchFormat.end_change_at(1) == 4 and MatchFormat.end_change_at(2) == 4, "ends change at 6 / 4 / 4")
	_check(not MatchFormat.rally_scoring(0) and not MatchFormat.rally_scoring(1) and MatchFormat.rally_scoring(2), "only RALLY_7 is rally scoring")
	_check(MatchFormat.display_name(0) == "To 11" and MatchFormat.display_name(1) == "Side-out to 7" and MatchFormat.display_name(2) == "Rally scoring to 7", "display names")
	_check(MatchFormat.log_key(0) == "eleven" and MatchFormat.log_key(1) == "sideout7" and MatchFormat.log_key(2) == "rally7" and MatchFormat.log_key(5) == "eleven", "log keys")
	_check(MatchFormat.is_over(7, 5, 1) and not MatchFormat.is_over(7, 6, 1) and MatchFormat.is_over(8, 6, 1), "to 7: 7-5 wins, 7-6 does not, 8-6 wins")
	_check(not MatchFormat.is_over(7, 5, 0) and MatchFormat.is_over(11, 9, 0) and not MatchFormat.is_over(11, 10, 0), "to 11 unchanged")

func _ledger(target: int, rally: bool) -> State:
	var s := State.new()
	assert(s.configure([[0, 2], [1, 3]], [0, 1], 0, target, [1, -1], rally))
	return s

func _rally(s: State, winner: int) -> Dictionary:
	var r: Dictionary = s.begin_rally(s.server_actor, {"correct_server_in_position": true, "correct_receiver_in_position": true})
	if r.is_empty(): return {"accepted": false}
	var out: Dictionary = s.complete_rally(winner, int(r.token))
	if s.end_change_pending: s.confirm_end_change()
	return out

func _ledger_tests() -> void:
	# CLASSIC: unchanged (rule_tests.gd covers the full set).
	var s := _ledger(11, false)
	_check(s.score_call() == "0–0–2" and s.server_number == 2 and not s.rally_scoring, "CLASSIC opens 0-0-2")
	_rally(s, 1)
	_check(s.serving_team == 1 and s.server_number == 1, "CLASSIC: one server before the first side-out")
	_rally(s, 0)
	_check(s.serving_team == 1 and s.server_number == 2, "CLASSIC: second server")
	s = _ledger(11, false)
	for i in 5: _rally(s, 0)
	_check(not s.ends_changed, "CLASSIC: no end change at 5")
	_rally(s, 0)
	_check(s.ends_changed, "CLASSIC: ends change at 6")
	s = _ledger(11, false)
	for i in 10: _rally(s, 0)
	_check(not s.match_over, "CLASSIC: 10-0 not over")
	_rally(s, 0)
	_check(s.match_over and s.winner_team == 0 and s.scores == [11, 0], "CLASSIC: 11-0 over")
	_check(not State.new().configure([[0, 2], [1, 3]], [0, 1], 0, 9, [1, -1]), "target 9 refused")

	# SIDEOUT_7: same rules to 7.
	s = _ledger(7, false)
	for i in 3: _rally(s, 0)
	_check(not s.ends_changed and s.score_call() == "3–0–2", "SIDEOUT_7: 3-0-2, no end change yet")
	_rally(s, 0)
	_check(s.ends_changed, "SIDEOUT_7: ends change at 4")
	s = _ledger(7, false)
	s.scores = [6, 5]; s.serving_team = 0; s.server_actor = 0; s.server_number = 1; s.ends_changed = true
	_rally(s, 0)
	_check(s.match_over and s.scores == [7, 5], "SIDEOUT_7: 7-5 wins")
	s = _ledger(7, false)
	s.scores = [6, 6]; s.serving_team = 0; s.server_actor = 0; s.server_number = 1; s.ends_changed = true
	_rally(s, 0)
	_check(not s.match_over and s.scores == [7, 6], "SIDEOUT_7: 7-6 does not win")
	_rally(s, 0)
	_check(s.match_over and s.scores == [8, 6], "SIDEOUT_7: 8-6 wins")

	# RALLY_7 doubles.
	s = _ledger(7, true)
	_check(s.score_call() == "0–0" and s.server_number == 0 and s.server_actor == 0, "RALLY_7 opens 0-0, starter serves, no server number")
	var out := _rally(s, 1)
	_check(out.point_scored and out.side_out and s.scores == [0, 1] and s.serving_team == 1, "RALLY_7: receiver scores on a win and takes the serve")
	_check(s.server_number == 0, "RALLY_7: no second server")
	# Team 1 at 1 (odd): its server stands in the left court; nobody on team 1 swapped.
	_check(s.logical_court(1) == State.RIGHT and s.logical_court(3) == State.LEFT, "RALLY_7: the receiving pair does not swap when it wins")
	_check(s.server_actor == 3 and s.logical_court(s.server_actor) == State.LEFT, "RALLY_7: new server is in the court of the score's parity (odd = left)")
	_check(s.score_call() == "1–0", "RALLY_7: two-number call, server's score first")
	var srv := s.server_actor
	var court := s.logical_court(srv)
	out = _rally(s, 1)
	_check(out.point_scored and not out.side_out and s.server_actor == srv and s.scores == [0, 2], "RALLY_7: serving side wins: scores and keeps the serve, same server")
	_check(s.logical_court(srv) != court and s.logical_court(s.partner_of(srv)) == court, "RALLY_7: serving pair swaps courts on a point")
	_check(s.logical_court(srv) == (State.RIGHT if int(s.scores[1]) % 2 == 0 else State.LEFT), "RALLY_7: server court matches the score parity")
	out = _rally(s, 1)   # 0-3
	_rally(s, 0)         # 1-3: team 0 takes serve
	_check(s.serving_team == 0 and s.server_number == 0 and s.logical_court(s.server_actor) == State.LEFT, "RALLY_7: side-out to team 0 at 1 (odd): server from the left")
	_check(s.correct_receiver() >= 0 and s.logical_court(s.correct_receiver()) == s.logical_court(s.server_actor), "RALLY_7: receiver is diagonal (same logical court)")
	_rally(s, 1)         # 1-4
	_check(s.ends_changed and s.scores == [1, 4], "RALLY_7: ends change at 4")
	s = _ledger(7, true)
	s.scores = [6, 6]; s.ends_changed = true
	_rally(s, 1)
	_check(not s.match_over and s.scores == [6, 7], "RALLY_7: 6-7 not over (win by 2)")
	_rally(s, 1)
	_check(s.match_over and s.winner_team == 1 and s.scores == [6, 8], "RALLY_7: receiving side can win the match (6-8)")
	s = _ledger(7, true)
	s.scores = [5, 6]; s.ends_changed = true
	_rally(s, 1)
	_check(s.match_over and s.winner_team == 1 and s.scores == [5, 7], "RALLY_7: 7-5 wins")
	# Snapshot carries the rally flag; CLASSIC snapshot has it false.
	_check(bool(s.snapshot().rally_scoring) and not bool(_ledger(11, false).snapshot().rally_scoring), "snapshot carries rally_scoring")

func _singles_tests() -> void:
	var st := {"scores": [0, 0], "serving_team": 0}
	var a := MatchFormat.apply_singles_point(st, 1, MatchFormat.CLASSIC)
	_check(a.scores == [0, 0] and a.serving_team == 1 and a.side_out and not a.point_scored, "singles CLASSIC: receiver win is a side-out, no point")
	a = MatchFormat.apply_singles_point(a, 1, MatchFormat.CLASSIC)
	_check(a.scores == [0, 1] and a.serving_team == 1 and a.point_scored and not a.side_out, "singles CLASSIC: server scores")
	_check((st.scores as Array) == [0, 0], "singles helper is pure (input untouched)")
	var r := MatchFormat.apply_singles_point(st, 1, MatchFormat.RALLY_7)
	_check(r.scores == [0, 1] and r.serving_team == 1 and r.side_out and r.point_scored, "singles RALLY_7: receiver scores and takes the serve")
	r = MatchFormat.apply_singles_point(r, 1, MatchFormat.RALLY_7)
	_check(r.scores == [0, 2] and r.serving_team == 1 and not r.side_out, "singles RALLY_7: server scores and keeps serving")
	r = MatchFormat.apply_singles_point({"scores": [6, 5], "serving_team": 1}, 0, MatchFormat.RALLY_7)
	_check(r.match_over and r.winner_team == 0 and r.scores == [7, 5], "singles RALLY_7: 7-5 on a receiving win ends it")
	r = MatchFormat.apply_singles_point({"scores": [6, 6], "serving_team": 0}, 0, MatchFormat.SIDEOUT_7)
	_check(not r.match_over and r.scores == [7, 6], "singles SIDEOUT_7: 7-6 not over")
	r = MatchFormat.apply_singles_point({"scores": [10, 9], "serving_team": 0}, 0, MatchFormat.CLASSIC)
	_check(r.match_over and r.winner_team == 0 and r.scores == [11, 9], "singles CLASSIC: 11-9 on the server's point ends it")
	r = MatchFormat.apply_singles_point({"scores": [10, 9], "serving_team": 1}, 0, MatchFormat.CLASSIC)
	_check(not r.match_over and r.scores == [10, 9] and r.side_out, "singles CLASSIC: a receiving win at 10-9 is only a side-out")

# ------------------------------------------------------------------ real matches

var _game: Node
var _finished: Array = []
var _winners: Array = []

## Winner of rally i: mostly team 0, every third rally team 1 (exercises side-outs).
static func _pattern(i: int, all_zero: bool) -> int:
	return 0 if all_zero or i % 3 != 2 else 1

func _scene_tests() -> void:
	var was_autoplay: bool = RuntimePolicy.autoplay
	RuntimePolicy.autoplay = true
	for cfg in [[false, 1, false], [false, 2, false], [true, 1, false], [true, 2, false], [true, -1, true]]:
		await _play_match(cfg[0], cfg[1], cfg[2])
	MatchFormat.override = -1
	RuntimePolicy.autoplay = was_autoplay
	print("%d/%d checks passed" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)

func _play_match(doubles: bool, fmt: int, all_zero: bool) -> void:
	var tag := "%s fmt %d" % ["doubles" if doubles else "singles", fmt]
	MatchFormat.override = fmt
	set_meta("local_doubles", doubles)
	_finished.clear()
	_winners.clear()
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child(_game)
	current_scene = _game
	_game.match_finished.connect(func(w, sc): _finished.append([w, sc]))
	_game.rally_scorer.rally_ended.connect(func(w, _r, _d): _winners.append(w))
	var expect_fmt: int = MatchFormat.valid(fmt) if fmt >= 0 else MatchFormat.CLASSIC
	_check(int(_game.match_format_id) == expect_fmt, "%s: format read at load" % tag)
	if doubles: _check(int(_game.doubles_state.target_score) == MatchFormat.target(expect_fmt) and bool(_game.doubles_state.rally_scoring) == MatchFormat.rally_scoring(expect_fmt), "%s: ledger target and rally flag" % tag)
	var forced := 0
	var seen_seven_open := false
	var frames := 0
	var limit := 60 * 60 * 12   # 12 game minutes
	while frames < limit and _finished.is_empty():
		await process_frame
		frames += 1
		if _game.between_point_controller != null and _game.between_point_controller.is_active(): _game.between_point_controller.skip()
		if _game.game_state == _game.GameState.PLAYING and not _game.match_over and _game.rally_scorer.get("_active") == true:
			_game.rally_scorer._emit({"valid": false, "winner": _pattern(forced, all_zero), "reason": "OUT_OF_BOUNDS", "detail": "match format test"})
			forced += 1
		if all_zero and maxi(_game.score_left, _game.score_right) == 7 and not _game.match_over: seen_seven_open = true
	# Expected from the rules, replayed on the actual rally winners.
	var expect_scores := [0, 0]
	if doubles:
		var s := _ledger(MatchFormat.target(expect_fmt), MatchFormat.rally_scoring(expect_fmt))
		for w in _winners:
			if s.match_over: break
			_rally(s, int(w))
		expect_scores = s.scores
	else:
		var st := {"scores": [0, 0], "serving_team": 0}
		for w in _winners:
			if st.get("match_over", false): break
			st = MatchFormat.apply_singles_point(st, int(w), expect_fmt)
		expect_scores = st.scores
	var target := MatchFormat.target(expect_fmt)
	print("  %s: %d rallies (%d forced), score %d-%d, %d frames" % [tag, _winners.size(), forced, _game.score_left, _game.score_right, frames])
	_check(_game.match_over and _finished.size() == 1, "%s: match_finished emitted once" % tag)
	_check(_finished.size() == 1 and (_finished[0][1] as Array) == [_game.score_left, _game.score_right] and (_finished[0][1] as Array) == expect_scores, "%s: final score %s matches the rules %s" % [tag, str(_finished[0][1]) if not _finished.is_empty() else "-", str(expect_scores)])
	_check(maxi(_game.score_left, _game.score_right) >= target and maxi(_game.score_left, _game.score_right) <= target + 6 and absi(_game.score_left - _game.score_right) >= 2, "%s: ended at the format's target %d, win by 2" % [tag, target])
	if all_zero: _check(seen_seven_open, "%s: 7-0 did not end a To 11 doubles match" % tag)
	if doubles and MatchFormat.rally_scoring(expect_fmt):
		var call: String = _game.doubles_state.score_call()
		_check(call.count("–") == 1 and _game.hud._pill_text.count("-") == 1, "%s: two-number call (%s / pill %s)" % [tag, call, _game.hud._pill_text])
	# The panel says the format's name.
	await process_frame
	await process_frame
	var panel_text := ""
	for l in _game.practice_panel.find_children("*", "Label", true, false): panel_text += (l as Label).text + "|"
	_check(panel_text.contains(MatchFormat.display_name(expect_fmt)), "%s: result panel names the format (%s)" % [tag, MatchFormat.display_name(expect_fmt)])
	# A rematch re-reads the format; still 0-0.
	_game.request_rematch()
	_check(not _game.match_over and _game.score_left == 0 and _game.score_right == 0, "%s: rematch resets to 0-0" % tag)
	_game.queue_free()
	await process_frame
	await process_frame
	remove_meta("local_doubles")
