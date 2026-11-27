extends SceneTree
## Opt-in local play record (scripts/save/analytics.gd): off and not asked by default; note() writes
## nothing while off; on: only whitelisted fields and events, `day` from the founder record, nothing
## under RuntimePolicy.autoplay; turning it off deletes the file; delete_all; PlayerProfile.append_play
## mirrors into it; no network code in the file. Works only in user://swarm_test/analytics/ (deleted).
## Run: godot --headless --path . -s tools/analytics_tests.gd

const PlayerProfile = preload("res://scripts/player_profile.gd")
const Analytics = preload("res://scripts/save/analytics.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const SaveStore = preload("res://scripts/save/save_store.gd")
const TEST_ROOT := "user://swarm_test/analytics/"

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	_wipe()
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	_run()
	_wipe()
	PlayerProfile.root = "user://"
	PlayerProfile.drop_cache()
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test folder deleted")
	print("analytics_tests: %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _wipe() -> void:
	_remove_dir(TEST_ROOT.trim_suffix("/"))

func _remove_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	for f in d.get_files(): d.remove(f)
	for sub in d.get_directories(): _remove_dir(path.path_join(sub))
	DirAccess.remove_absolute(path)

func _run() -> void:
	_check(Analytics.path() == TEST_ROOT + "analytics.jsonl", "path under PlayerProfile.root")
	_check(not Analytics.asked() and not Analytics.enabled(), "default: not asked, off")
	Analytics.note({"event": "session", "unix": 1})
	PlayerProfile.append_play({"event": "session"})
	_check(not FileAccess.file_exists(Analytics.path()), "off: note() and append_play write no record")
	_check(FileAccess.file_exists(PlayerProfile.play_log_path()), "the play log itself is written as today")
	# Founder record 3 days and a bit ago.
	var now := int(Time.get_unix_time_from_system())
	var data := {"profile": {}, "founder": {"first_played": now - 3 * 86400 - 3600, "first_build": 31}, "progress": {}}
	SaveStore.write(PlayerProfile.profile_json_path(), data, PlayerProfile.FORMAT_VERSION)
	PlayerProfile.drop_cache()
	Analytics.set_opt_in(false)
	_check(Analytics.asked() and not Analytics.enabled(), "answered no: asked, off")
	Analytics.set_opt_in(true)
	var c: Dictionary = PlayerProfile.get_value("analytics", {})
	_check(Analytics.asked() and Analytics.enabled() and int(c.get("version", 0)) == 1 and c.get("on") == true and c.get("asked") == true and absi(int(c.get("since", 0)) - now) < 5,
		"on: consent saved {version 1, asked, on, since} (%s)" % [c])
	PlayerProfile.drop_cache()
	_check(Analytics.enabled(), "consent survives a reload of profile.json")
	Analytics.note({"event": "match", "match_id": 99, "mode": "doubles", "format": "eleven", "result": "win", "score": [11, 3],
		"minutes": 6.5, "ended": "finished", "first_serve_s": 2.0, "between_s": null, "model": "iPhone", "name": "Arjo",
		"rally": {"frames": [1, 2]}, "date": "2026-11-27T10:00:00", "unix": now, "build": 31})
	Analytics.note({"event": "progress", "rated": true})
	Analytics.note({"event": "save_restored", "from": "backup"})
	Analytics.note({"event": "lesson", "result": "done", "steps": 5, "seconds": 41.2})
	Analytics.note({"event": "rules_lesson", "steps": 3})
	Analytics.note({"event": "heard_from", "answer": "club"})
	var got: Array = Analytics.lines()
	_check(got.size() == 4 and Analytics.line_count() == 4, "unknown events dropped: 4 lines kept (%d)" % got.size())
	var allowed: Array = Analytics.FIELDS + ["day"]
	var only := true
	for line: Dictionary in got:
		for k in line.keys(): only = only and k in allowed
	_check(only, "every line holds whitelisted fields only")
	if got.size() == 4:
		var m: Dictionary = got[0]
		_check(m.event == "match" and m.mode == "doubles" and m.result == "win" and m.format == "eleven" and float(m.minutes) == 6.5 and m.ended == "finished",
			"match line keeps mode, result, format, minutes, ended")
		_check(not m.has("score") and not m.has("match_id") and not m.has("model") and not m.has("name") and not m.has("rally") and not m.has("first_serve_s"),
			"match line drops score, match_id, model, name, rally data")
		_check(int(m.get("day", -1)) == 3, "day = whole days since first_played (3, got %s)" % str(m.get("day")))
		_check(got[1].event == "lesson" and int(got[1].steps) == 5 and float(got[1].seconds) == 41.2, "lesson line keeps steps and seconds")
		_check(got[2].event == "rules_lesson" and got[2].has("date") and got[2].has("unix") and got[2].has("build"), "a direct note gets date, unix and build")
		_check(got[3].event == "heard_from" and got[3].answer == "club", "heard_from keeps its answer")
	_check(Analytics.lines(2).size() == 2 and Analytics.lines(2)[1].event == "heard_from", "lines(limit) returns the newest, oldest first")
	# append_play mirrors.
	PlayerProfile.append_play({"event": "session"})
	PlayerProfile.append_play({"event": "progress", "rated": false})
	var after: Array = Analytics.lines()
	_check(after.size() == 5 and after.back().event == "session" and after.back().has("day"), "append_play mirrors a session line (5 lines)")
	var log_lines: Array = PlayerProfile.read_play_log()
	_check(log_lines.back().event == "progress" and log_lines.back().has("v"), "the play log keeps every line as today")
	# Autoplay: nothing.
	var was: bool = RuntimePolicy.autoplay
	RuntimePolicy.autoplay = true
	Analytics.note({"event": "session"})
	PlayerProfile.append_play({"event": "session"})
	_check(not Analytics.delete_all(), "autoplay: delete_all refuses")
	RuntimePolicy.autoplay = was
	_check(Analytics.line_count() == 5, "autoplay writes no record line")
	# Real user:// from a tool script: never.
	PlayerProfile.root = "user://"
	_check(not PlayerProfile._writes_allowed(), "tool scripts never write the real user:// record")
	PlayerProfile.root = TEST_ROOT
	# delete_all, then off deletes.
	_check(Analytics.delete_all() and not FileAccess.file_exists(Analytics.path()) and Analytics.line_count() == 0 and Analytics.lines().is_empty(), "delete_all removes the file")
	_check(Analytics.enabled(), "delete_all keeps the record on")
	Analytics.note({"event": "session"})
	_check(Analytics.line_count() == 1, "a new line after delete_all")
	var since: int = int(PlayerProfile.get_value("analytics", {}).get("since", 0))
	Analytics.set_opt_in(true)
	_check(int(PlayerProfile.get_value("analytics", {}).get("since", 0)) == since, "turning on again keeps since")
	Analytics.set_opt_in(false)
	_check(not Analytics.enabled() and Analytics.asked() and not FileAccess.file_exists(Analytics.path()), "off deletes the file")
	Analytics.note({"event": "session"})
	_check(not FileAccess.file_exists(Analytics.path()), "off again: note writes nothing")
	# Bad consent values read off.
	PlayerProfile.set_value("analytics", "yes")
	_check(not Analytics.enabled() and not Analytics.asked(), "a non-dictionary consent reads off, not asked")
	PlayerProfile.set_value("analytics", {"version": 2, "asked": true, "on": true})
	_check(not Analytics.enabled(), "an unknown consent version reads off")
	# No network code in the record or its screens.
	for p in ["res://scripts/save/analytics.gd", "res://scripts/ui/analytics_view.gd", "res://scripts/launch_info.gd", "res://scripts/progress/player_name.gd"]:
		var text := FileAccess.get_file_as_string(p)
		var bad := false
		for word in ["HTTPRequest", "HTTPClient", "StreamPeerTCP", "PacketPeerUDP", "WebSocket", "shell_open"]:
			bad = bad or text.contains(word)
		_check(not bad, "%s holds no network or browser call" % p.get_file())
