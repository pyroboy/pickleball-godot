extends SceneTree
## Player profile, play log and play-log recorder checks. Works only in user://s1_tests/profile/
## (never the real user://profile.json, profile.cfg or play_log.jsonl) and deletes that folder at the end.
## Run: godot --headless --path . -s tools/player_profile_tests.gd

const PlayerProfile = preload("res://scripts/player_profile.gd")
const BuildInfo = preload("res://scripts/build_info.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const Recorder = preload("res://scripts/play_log_recorder.gd")
const SaveStore = preload("res://scripts/save/save_store.gd")
const TEST_ROOT := "user://s1_tests/profile/"

var _fails := 0
var _checks := 0

class FakeServe extends Node:
	signal serve_launched(team: int)

class FakePlayer extends Node:
	var team_id := 0

class FakeLauncher extends Node:
	signal practice_stopped

class FakeGame extends Node:
	signal match_finished(winner_team: int, score: Array)
	signal match_reset(score_before: Array)
	var game_serve: FakeServe
	var practice_launcher: FakeLauncher
	var practice := false
	var player_left: FakePlayer
	var pose_studio_from_title := false
	var controls_lesson_active := false
	var doubles_mode := false
	var open_play_active := false
	var match_format_id := 0
	var score_left := 0
	var score_right := 0
	func _is_practice() -> bool: return practice

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	_wipe()
	PlayerProfile.root = TEST_ROOT
	_founder_tests()
	_heard_from_tests()
	_play_log_tests()
	_build_info_tests()
	await _recorder_tests()
	_analytics_hook_tests()
	_wipe()
	print("%d/%d checks passed" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)

func _wipe() -> void:
	_remove_dir("user://s1_tests/profile")
	DirAccess.remove_absolute("user://s1_tests")   # only if empty

func _remove_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	for f in d.get_files(): d.remove(f)
	for sub in d.get_directories(): _remove_dir(path.path_join(sub))
	DirAccess.remove_absolute(path)

func _reset_session() -> void:
	PlayerProfile._session_started = false
	PlayerProfile.first_serve_logged = false
	PlayerProfile.last_match_end_msec = -1

func _clear_log() -> void:
	if FileAccess.file_exists(PlayerProfile.play_log_path()): DirAccess.remove_absolute(PlayerProfile.play_log_path())

func _saved() -> Dictionary:
	return SaveStore.read(PlayerProfile.profile_json_path(), PlayerProfile.FORMAT_VERSION)

func _founder_tests() -> void:
	_check(PlayerProfile.profile_json_path() == TEST_ROOT + "profile.json" and PlayerProfile.play_log_path() == TEST_ROOT + "play_log.jsonl", "paths sit under the test root")
	_reset_session()
	PlayerProfile.start_session()
	var r := _saved()
	_check(r.ok and r.source == "main" and r.problem == "", "profile.json written by start_session")
	var first: Variant = r.data.founder.get("first_played", -1)
	_check(first is int and first > 0 and r.data.founder.get("first_build", -1) is int and int(r.data.founder.first_build) == BuildInfo.BUILD, "founder record: first_played and first_build (ints)")
	_check(int(r.version) == PlayerProfile.FORMAT_VERSION and int(r.envelope.build) == BuildInfo.BUILD, "format number and build in profile.json")
	_check(not FileAccess.file_exists(PlayerProfile.profile_path()), "no profile.cfg written")
	PlayerProfile.start_session()   # same process: no second session line
	_check(PlayerProfile.read_play_log().size() == 1, "start_session is idempotent per process")
	# A later process (flag reset, cache gone) with a different stored value: never overwritten.
	var data: Dictionary = r.data
	data.founder.first_played = 12345
	SaveStore.write(PlayerProfile.profile_json_path(), data, PlayerProfile.FORMAT_VERSION)
	PlayerProfile.drop_cache()
	_reset_session()
	PlayerProfile.start_session()
	_check(int(_saved().data.founder.get("first_played", -1)) == 12345 and int(PlayerProfile.get_founder().get("first_played", -1)) == 12345, "founder record kept on a second start_session")
	var log: Array = PlayerProfile.read_play_log()
	_check(log.size() == 2 and str(log[1].get("event")) == "session", "a new session appends one session line")

func _heard_from_tests() -> void:
	_check(not PlayerProfile.heard_from_answered(), "heard_from unanswered at first")
	PlayerProfile.record_heard_from("club")
	_check(PlayerProfile.heard_from_answered() and PlayerProfile.get_value("heard_from") == "club", "heard_from round trip")
	var last: Dictionary = PlayerProfile.read_play_log().back()
	_check(last.get("event") == "heard_from" and last.get("answer") == "club", "heard_from logged")
	PlayerProfile.set_value("lesson_done", true)
	_check(PlayerProfile.get_value("lesson_done", false) == true and PlayerProfile.get_value("missing", 7) == 7, "get_value / set_value with fallback")
	PlayerProfile.drop_cache()
	_check(PlayerProfile.get_value("lesson_done", false) == true and PlayerProfile.get_value("heard_from") == "club", "values survive a reload from profile.json")
	var r := _saved()
	_check(int(r.version) == PlayerProfile.FORMAT_VERSION and int(r.data.founder.get("first_played", -1)) == 12345, "set_value keeps format and founder record")
	_check(FileAccess.file_exists(PlayerProfile.profile_json_path() + ".bak"), "a save keeps the previous copy as profile.json.bak")

func _play_log_tests() -> void:
	_clear_log()
	PlayerProfile.append_play({"event": "test", "n": 1})
	var f := FileAccess.open(PlayerProfile.play_log_path(), FileAccess.READ_WRITE)
	f.seek_end(); f.store_line("{not json"); f.store_line("[1, 2]"); f.close()
	PlayerProfile.append_play({"event": "test", "n": 2})
	var log: Array = PlayerProfile.read_play_log()
	_check(log.size() == 2 and int(log[0].n) == 1 and int(log[1].n) == 2, "append/read play log skips bad lines")
	var all_ok := true
	for e in log:
		all_ok = all_ok and int(e.get("v", -1)) == PlayerProfile.PLAY_LOG_VERSION and int(e.get("build", -1)) == BuildInfo.BUILD and int(e.get("unix", 0)) > 0 and str(e.get("date", "")).contains("T")
	_check(all_ok, "every log line has v, build, unix and date")

func _build_info_tests() -> void:
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	var seen := 0
	var ok := true
	for line in text.split("\n"):
		if line.begins_with("application/short_version="):
			seen += 1; ok = ok and line.get_slice("=", 1).strip_edges().trim_prefix("\"").trim_suffix("\"") == BuildInfo.VERSION
		elif line.begins_with("application/version="):
			seen += 1; ok = ok and int(line.get_slice("=", 1).strip_edges().trim_prefix("\"").trim_suffix("\"")) == BuildInfo.BUILD
	_check(seen >= 2 and ok, "BuildInfo matches every preset in export_presets.cfg (%d values)" % seen)
	_check(BuildInfo.label() == "%s (%d)" % [BuildInfo.VERSION, BuildInfo.BUILD], "BuildInfo.label()")

## Stage 5: append_play offers each line to the opt-in play record (scripts/save/analytics.gd),
## which keeps a copy only while it is on; the play log is the same either way.
func _analytics_hook_tests() -> void:
	var Analytics = load("res://scripts/save/analytics.gd")
	_clear_log()
	PlayerProfile.append_play({"event": "session"})
	_check(not FileAccess.file_exists(Analytics.path()), "record off: append_play writes no analytics.jsonl")
	Analytics.set_opt_in(true)
	PlayerProfile.append_play({"event": "match", "mode": "doubles", "result": "win", "score": [11, 2], "match_id": 5})
	var kept: Array = Analytics.lines()
	_check(kept.size() == 1 and kept[0].event == "match" and not kept[0].has("score") and not kept[0].has("match_id"), "record on: append_play mirrors the line, whitelisted fields only")
	var log: Array = PlayerProfile.read_play_log()
	_check(log.size() == 2 and log[1].has("score") and log[1].has("match_id") and int(log[1].v) == PlayerProfile.PLAY_LOG_VERSION, "the play log line is unchanged (score, match_id, v)")
	Analytics.set_opt_in(false)
	_check(not FileAccess.file_exists(Analytics.path()), "record off again: file deleted")

func _make_game() -> FakeGame:
	var g := FakeGame.new()
	g.game_serve = FakeServe.new(); g.add_child(g.game_serve)
	g.player_left = FakePlayer.new(); g.add_child(g.player_left)
	g.practice_launcher = FakeLauncher.new(); g.add_child(g.practice_launcher)
	root.add_child(g)
	return g

func _match_entries() -> Array:
	return PlayerProfile.read_play_log().filter(func(e): return e.get("event") == "match")

## Review fixes: practice closes its own entry; a mid-match reset quits the open match.
func _practice_and_reset_tests() -> void:
	# Practice opened from the title, then Return to match: the match gets its own entry.
	_clear_log()
	var g := _make_game()
	var rec := Recorder.new(); g.add_child(rec); rec.setup(g)
	g.practice = true
	g.game_serve.serve_launched.emit(0)            # drill serve: a practice entry opens
	await create_timer(0.05).timeout
	g.practice = false
	g.practice_launcher.practice_stopped.emit()    # Return to match
	var m: Array = _match_entries()
	_check(m.size() == 1 and m[0].mode == "practice" and m[0].ended == "finished" and m[0].result == "none", "practice entry closes when practice stops")
	g.game_serve.serve_launched.emit(0)            # the real match's first serve
	g.score_left = 11; g.score_right = 3
	g.match_finished.emit(0, [11, 3])
	m = _match_entries()
	_check(m.size() == 2 and m[1].mode == "singles" and m[1].result == "win" and m[1].ended == "finished" and int(m[1].match_id) != int(m[0].match_id) and m[1].first_serve_s == null and m[1].between_s != null, "match after practice: own entry, singles win, new match_id")
	# Fallback: a practice entry and no practice_stopped; the next real serve closes it.
	_clear_log()
	g.practice = true
	g.game_serve.serve_launched.emit(0)
	g.practice = false
	g.game_serve.serve_launched.emit(0)
	g.match_finished.emit(1, [5, 11])
	m = _match_entries()
	_check(m.size() == 2 and m[0].mode == "practice" and m[1].mode == "singles" and m[1].result == "loss", "real serve after practice opens a new entry without practice_stopped")
	# A drill opened mid-match leaves the match entry alone.
	_clear_log()
	g.game_serve.serve_launched.emit(0)            # match serve
	g.practice = true
	g.game_serve.serve_launched.emit(0)            # drill serve: ignored
	g.practice = false
	g.practice_launcher.practice_stopped.emit()
	_check(_match_entries().is_empty(), "drill mid-match writes nothing and keeps the match open")
	# Pause-menu Reset mid-match: the old match quits, the new one starts at its next serve.
	g.score_left = 0; g.score_right = 0             # the real game emits before zeroing; the score comes with the signal
	g.match_reset.emit([4, 2])
	m = _match_entries()
	_check(m.size() == 1 and m[0].ended == "quit" and m[0].mode == "singles" and int(m[0].score[0]) == 4, "match reset writes a quit entry for the abandoned match")
	await create_timer(0.02).timeout
	g.game_serve.serve_launched.emit(0)
	g.score_left = 11; g.score_right = 9
	g.match_finished.emit(0, [11, 9])
	m = _match_entries()
	_check(m.size() == 2 and m[1].ended == "finished" and int(m[1].match_id) != int(m[0].match_id) and m[1].between_s != null, "match after a reset has its own entry")
	g.match_reset.emit([11, 9])                    # rematch after a finished match: nothing more
	_check(_match_entries().size() == 2, "rematch after a finished match writes nothing")
	g.free()

func _recorder_tests() -> void:
	_clear_log()
	_reset_session()
	PlayerProfile.last_match_end_msec = Time.get_ticks_msec()   # a match ended just now
	await create_timer(0.5).timeout
	var g := _make_game()
	var rec := Recorder.new(); g.add_child(rec); rec.setup(g)
	g.game_serve.serve_launched.emit(0)
	g.game_serve.serve_launched.emit(1)   # later serves of the same match change nothing
	g.score_left = 11; g.score_right = 6
	g.match_finished.emit(0, [11, 6])
	var m: Array = _match_entries()
	_check(m.size() == 1, "finished match writes one entry")
	if m.size() == 1:
		var e: Dictionary = m[0]
		_check(e.ended == "finished" and e.result == "win" and e.mode == "singles" and int(e.score[0]) == 11 and int(e.score[1]) == 6, "finished entry: ended, result, mode, score")
		_check(e.get("format", "") == "eleven", "finished entry: format eleven by default")
		_check(e.minutes is float and float(e.minutes) >= 0.0 and int(e.match_id) > 0, "finished entry: minutes and match_id")
		_check(e.first_serve_s != null and float(e.first_serve_s) > 0.0, "first match of the process has first_serve_s")
		_check(e.between_s != null and absf(float(e.between_s) - 0.5) < 0.3, "between_s measured from the last match end")
	# Rematch: a new match at the next serve; quitting writes a quit entry.
	g.doubles_mode = true
	g.match_format_id = 1
	g.game_serve.serve_launched.emit(0)
	g.match_format_id = 2   # read at the first serve: a later change does not move the entry
	g.score_left = 3; g.score_right = 4
	g.queue_free()
	await process_frame
	await process_frame
	m = _match_entries()
	_check(m.size() == 2, "quit on free writes one more entry")
	if m.size() == 2:
		var q: Dictionary = m[1]
		_check(q.ended == "quit" and q.result == "none" and q.mode == "doubles" and int(q.score[1]) == 4, "quit entry: ended, result none, mode, score")
		_check(q.get("format", "") == "sideout7", "quit entry: format read at its first serve")
		_check(q.first_serve_s == null and q.between_s != null, "second match: no first_serve_s, has between_s")
	# Backgrounded, then finished: two entries with the same match_id.
	_clear_log()
	g = _make_game()
	rec = Recorder.new(); g.add_child(rec); rec.setup(g)
	g.game_serve.serve_launched.emit(0)
	rec.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	rec.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	g.match_finished.emit(1, [9, 11])
	m = _match_entries()
	_check(m.size() == 2 and m[0].ended == "backgrounded" and m[1].ended == "finished" and int(m[0].match_id) == int(m[1].match_id) and m[1].result == "loss", "backgrounded once, then finished with the same match_id")
	g.free()
	# Open play: its own mode and the lineup's format.
	_clear_log()
	g = _make_game(); g.doubles_mode = true; g.open_play_active = true; g.match_format_id = 2
	rec = Recorder.new(); g.add_child(rec); rec.setup(g)
	g.game_serve.serve_launched.emit(0); g.match_finished.emit(0, [7, 5])
	m = _match_entries()
	_check(m.size() == 1 and m[0].mode == "open_play" and m[0].format == "rally7" and int(m[0].score[0]) == 7, "open play entry: mode open_play, format rally7")
	g.free()
	await _practice_and_reset_tests()
	# Pose Studio from the title: nothing.
	_clear_log()
	g = _make_game(); g.pose_studio_from_title = true
	rec = Recorder.new(); g.add_child(rec); rec.setup(g)
	g.game_serve.serve_launched.emit(0); g.match_finished.emit(0, [11, 0]); g.free()
	_check(_match_entries().is_empty(), "nothing written for Pose Studio from the title")
	# Autoplay (bench): no write at all.
	_clear_log()
	_reset_session()
	var was: bool = RuntimePolicy.autoplay
	RuntimePolicy.autoplay = true
	g = _make_game()
	rec = Recorder.new(); g.add_child(rec); rec.setup(g)
	g.game_serve.serve_launched.emit(0); g.match_finished.emit(0, [11, 0])
	PlayerProfile.append_play({"event": "x"}); PlayerProfile.set_value("lesson_done", false); PlayerProfile.record_heard_from("friend")
	g.free()
	RuntimePolicy.autoplay = was
	_check(not FileAccess.file_exists(PlayerProfile.play_log_path()), "autoplay writes no play log")
	_check(PlayerProfile.get_value("lesson_done") == true and PlayerProfile.get_value("heard_from") == "club", "autoplay leaves profile.json alone")
	# A tool script never writes the real user:// files (checked without touching them).
	PlayerProfile.root = "user://"
	_check(not PlayerProfile._writes_allowed(), "tool scripts never write the real user:// profile or log")
	PlayerProfile.root = TEST_ROOT
