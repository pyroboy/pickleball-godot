extends SceneTree
## Save store, profile migration and cloud stand-in checks (Stage 3 "Saving first").
## Works only under user://swarm_test/s3-saving/ (never the real profile) and removes it at the end.
## Run: godot --headless --path . -s tools/save_store_tests.gd   (exit 1 on any failure)

const SaveStore = preload("res://scripts/save/save_store.gd")
const CloudSave = preload("res://scripts/save/cloud_save.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const BuildInfo = preload("res://scripts/build_info.gd")
const TEST_PARENT := "user://swarm_test/"
const TEST_ROOT := "user://swarm_test/s3-saving/"

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	_remove_tree(TEST_ROOT.trim_suffix("/"))
	CloudSave.clear_standin()
	_store_round_trip()
	_store_damage()
	_store_tmp_leftover()
	_profile_damage()
	_profile_both_bad()
	_profile_migrate_cfg()
	_profile_migrate_v1_envelope()
	_profile_newer_version()
	_profile_types()
	_profile_writes_blocked()
	_cloud_interface()
	_reinstall()
	_conflict_rule()
	CloudSave.clear_standin()
	PlayerProfile.root = "user://"
	PlayerProfile.drop_cache()
	_remove_tree(TEST_ROOT.trim_suffix("/"))
	DirAccess.remove_absolute(TEST_PARENT.trim_suffix("/"))   # only if empty
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test folder removed")
	print("%d/%d checks passed" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)

# --- helpers --------------------------------------------------------------------------------

func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path): return
	for d in DirAccess.get_directories_at(path): _remove_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)

func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

## A fresh profile folder for one case; the cache is dropped so the next read loads it.
func _use_root(name: String) -> String:
	var r := TEST_ROOT + name + "/"
	_remove_tree(r.trim_suffix("/"))
	DirAccess.make_dir_recursive_absolute(r)
	PlayerProfile.root = r
	PlayerProfile.drop_cache()
	PlayerProfile._session_started = false
	return r

func _restored_lines() -> Array:
	return PlayerProfile.read_play_log().filter(func(e): return str(e.get("event", "")) == "save_restored")

func _sample() -> Dictionary:
	return {"profile": {"heard_from": "club", "lesson_done": true}, "founder": {"first_played": 1764000000, "first_build": 31},
		"progress": {"records": {"games": 4, "wins": 3}, "ratio": 0.5, "whole_float": 2.0, "list": [1, 2.5, "x"], "spot": Vector2(1, 2)}}

# --- SaveStore ------------------------------------------------------------------------------

func _store_round_trip() -> void:
	var path := TEST_ROOT + "store/rt.json"
	var data := _sample()
	_check(SaveStore.write(path, data, 2), "write returns true")
	var r := SaveStore.read(path, 2)
	_check(r.ok and r.source == "main" and r.problem == "" and int(r.version) == 2, "round trip reads main, no problem, version 2")
	_check(r.data == data, "round trip data equal")
	var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(env.format == "pixel-pickleball-save" and int(env.build) == BuildInfo.BUILD and int(env.saved_unix) > 0 and str(env.checksum).length() == 64, "envelope has format, build, saved_unix and a SHA-256 checksum")
	var p: Dictionary = r.data.progress
	_check(p.records.games is int and r.data.founder.first_played is int and p.list[0] is int, "ints stay ints (%s %s %s)" % [type_string(typeof(p.records.games)), type_string(typeof(r.data.founder.first_played)), type_string(typeof(p.list[0]))])
	_check(p.ratio is float and p.whole_float is float and p.spot is Vector2, "floats stay floats, Vector2 stays Vector2")
	_check(not FileAccess.file_exists(path + ".bak"), "first write makes no backup")
	data.progress.records.games = 5
	SaveStore.write(path, data, 2)
	_check(int(SaveStore.read(path + ".bak", 2).data.progress.records.games) == 4, "second write keeps the first as .bak")
	_check(int(SaveStore.read(path, 2).data.progress.records.games) == 5, "second write is the main")
	_check(not FileAccess.file_exists(path + ".tmp"), "no .tmp left after a write")
	var missing := SaveStore.read(TEST_ROOT + "store/none.json", 2)
	_check(not missing.ok and missing.source == "none" and missing.problem == "missing", "missing file: ok false, source none, problem missing")

func _store_damage() -> void:
	var path := TEST_ROOT + "store/dmg.json"
	var data := _sample()
	SaveStore.write(path, data, 2)
	data.progress.records.games = 9
	SaveStore.write(path, data, 2)
	# Truncated main: backup used, problem parse, the bad file kept as .bad.
	var text := FileAccess.get_file_as_string(path)
	_write_text(path, text.left(text.length() / 2))
	var r := SaveStore.read(path, 2)
	_check(r.ok and r.source == "backup" and r.problem == "parse" and int(r.data.progress.records.games) == 4, "truncated main: backup used, problem parse")
	_check(FileAccess.get_file_as_string(path + ".bad") == text.left(text.length() / 2), "truncated main kept as .bad")
	# Hand-edited value: the checksum no longer matches.
	SaveStore.write(path, data, 2)   # main did not verify: no new backup, the old one stays
	_check(int(SaveStore.read(path + ".bak", 2).data.progress.records.games) == 4, "a write over a bad main keeps the good backup")
	text = FileAccess.get_file_as_string(path)
	_check(text.contains("\"i:9\""), "games stored as i:9")
	_write_text(path, text.replace("\"i:9\"", "\"i:99\""))
	r = SaveStore.read(path, 2)
	_check(r.ok and r.source == "backup" and r.problem == "checksum" and int(r.data.progress.records.games) == 4, "hand-edited main: backup used, problem checksum")
	_check(FileAccess.get_file_as_string(path + ".bad").contains("\"i:99\""), ".bad holds the latest bad main only")
	# Both bad.
	_write_text(path + ".bak", "{\"format\":\"pixel-pickleball-save\"")
	r = SaveStore.read(path, 2)
	_check(not r.ok and r.source == "none" and r.problem == "checksum" and r.data.is_empty(), "both bad: ok false, source none")
	_check(SaveStore.verify_envelope({"format": "other", "version": 1, "data": {}, "checksum": ""}) == "parse", "a foreign file reads as parse")

func _store_tmp_leftover() -> void:
	var path := TEST_ROOT + "store/tmp.json"
	SaveStore.write(path, {"a": 1}, 2)
	_write_text(path + ".tmp", "{half a save")
	var r := SaveStore.read(path, 2)
	_check(r.ok and r.source == "main" and r.problem == "" and int(r.data.a) == 1, "leftover .tmp ignored by read")
	_check(SaveStore.write(path, {"a": 2}, 2) and int(SaveStore.read(path, 2).data.a) == 2 and not FileAccess.file_exists(path + ".tmp"), "leftover .tmp replaced by the next write")

# --- PlayerProfile on profile.json -----------------------------------------------------------

func _profile_damage() -> void:
	var r := _use_root("damage")
	_check(PlayerProfile.save_progress({"records": {"games": 1}}), "save_progress writes")
	_check(PlayerProfile.save_progress({"records": {"games": 2}}), "second save_progress writes (backup now holds games 1)")
	_write_text(r + "profile.json", "{\"format\": \"pixel-pick")
	PlayerProfile.drop_cache()
	_check(int(PlayerProfile.get_progress().records.games) == 1 and PlayerProfile.save_problem() == "parse", "profile: truncated main -> backup progress, problem parse")
	var lines := _restored_lines()
	_check(lines.size() == 1 and lines[0].from == "backup" and lines[0].problem == "parse", "one save_restored line from backup")
	_check(FileAccess.file_exists(r + "profile.json.bad"), "profile.json.bad kept")
	_check(SaveStore.read(r + "profile.json", PlayerProfile.FORMAT_VERSION).source == "main", "main repaired from the backup")
	PlayerProfile.get_progress()
	_check(_restored_lines().size() == 1, "cached: no second restore line")
	# Hand-edit (checksum) through the profile.
	PlayerProfile.save_progress({"records": {"games": 3}})
	var text := FileAccess.get_file_as_string(r + "profile.json")
	_write_text(r + "profile.json", text.replace("\"i:3\"", "\"i:30\""))
	PlayerProfile.drop_cache()
	_check(int(PlayerProfile.get_progress().records.games) == 1 and PlayerProfile.save_problem() == "checksum", "profile: hand-edited main -> backup, problem checksum")

func _profile_both_bad() -> void:
	var r := _use_root("both_bad")
	PlayerProfile.save_progress({"records": {"games": 1}})
	PlayerProfile.save_progress({"records": {"games": 2}})
	_write_text(r + "profile.json", "garbage")
	_write_text(r + "profile.json.bak", "")
	PlayerProfile.drop_cache()
	_check(PlayerProfile.get_progress().is_empty() and PlayerProfile.get_value("heard_from", "none") == "none", "both bad: fresh data")
	_check(PlayerProfile.save_problem() == "parse", "both bad: problem parse")
	_check(not SaveStore.read(r + "profile.json", 2).ok, "both bad: store read ok false")
	_check(PlayerProfile.save_progress({"records": {"games": 7}}), "both bad: the next save works")
	PlayerProfile.drop_cache()
	_check(int(PlayerProfile.get_progress().records.games) == 7 and PlayerProfile.save_problem() == "", "both bad: the new save reads back clean")

func _profile_migrate_cfg() -> void:
	var r := _use_root("migrate_cfg")
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "format", 1)
	cfg.set_value("founder", "first_played", 1763000000)
	cfg.set_value("founder", "first_build", 30)
	cfg.set_value("profile", "heard_from", "club")
	cfg.set_value("profile", "lesson_done", true)
	cfg.save(r + "profile.cfg")
	var before := FileAccess.get_file_as_bytes(r + "profile.cfg")
	var before_time := FileAccess.get_modified_time(r + "profile.cfg")
	_check(PlayerProfile.get_value("heard_from") == "club" and PlayerProfile.get_value("lesson_done") is bool and PlayerProfile.get_value("lesson_done") == true, "format 1: values migrated with types")
	var founder := PlayerProfile.get_founder()
	_check(founder.get("first_played") is int and int(founder.first_played) == 1763000000 and int(founder.first_build) == 30, "format 1: founder record migrated (ints)")
	var saved := SaveStore.read(r + "profile.json", PlayerProfile.FORMAT_VERSION)
	_check(saved.ok and int(saved.version) == 2 and saved.data.profile.heard_from == "club" and not saved.data.has("meta") and saved.data.progress.is_empty(), "format 1: profile.json v2 written")
	_check(FileAccess.get_file_as_bytes(r + "profile.cfg") == before and FileAccess.get_modified_time(r + "profile.cfg") == before_time, "format 1: profile.cfg untouched")
	_check(PlayerProfile.save_problem() == "", "format 1: no problem")
	PlayerProfile._session_started = false
	PlayerProfile.start_session()
	_check(int(PlayerProfile.get_founder().first_played) == 1763000000, "format 1: founder record not overwritten by start_session")
	# profile.json now wins: a later edit of profile.cfg is not read again.
	cfg.set_value("profile", "heard_from", "friend")
	cfg.save(r + "profile.cfg")
	PlayerProfile.drop_cache()
	_check(PlayerProfile.get_value("heard_from") == "club", "format 1 read once: profile.json wins afterwards")
	_profile_migrated_damage()

## Review fix: a migrated Stage 1 tester who never saves again (founder set, heard_from answered)
## must not lose the founder record to a hand-edit or damage of profile.json.
func _profile_migrated_damage() -> void:
	var r := _use_root("migrate_damage")
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "format", 1)
	cfg.set_value("founder", "first_played", 1763000000)
	cfg.set_value("founder", "first_build", 30)
	cfg.set_value("profile", "heard_from", "club")
	cfg.save(r + "profile.cfg")
	PlayerProfile.start_session()
	_check(int(PlayerProfile.get_founder().first_played) == 1763000000, "migrated tester: founder kept by start_session")
	var bak := SaveStore.read(r + "profile.json.bak", PlayerProfile.FORMAT_VERSION)
	_check(bak.ok and int(bak.data.founder.first_played) == 1763000000, "migration also writes profile.json.bak")
	# One hand-edit (Files app): the backup holds the founder record.
	var text := FileAccess.get_file_as_string(r + "profile.json")
	_check(text.contains("\"i:30\""), "migrated main stores first_build as i:30")
	_write_text(r + "profile.json", text.replace("\"i:30\"", "\"i:31\""))
	PlayerProfile.drop_cache()
	var f := PlayerProfile.get_founder()
	_check(PlayerProfile.save_problem() == "checksum" and f.get("first_played") is int and int(f.first_played) == 1763000000 and int(f.first_build) == 30 and PlayerProfile.get_value("heard_from") == "club", "migrated tester, hand-edited main: backup keeps founder and heard_from")
	# Both local copies damaged, no cloud copy: profile.cfg is migrated again.
	_write_text(r + "profile.json", "garbage")
	_write_text(r + "profile.json.bak", "")
	PlayerProfile.drop_cache()
	f = PlayerProfile.get_founder()
	_check(f.get("first_played") is int and int(f.first_played) == 1763000000 and int(f.first_build) == 30 and PlayerProfile.get_value("heard_from") == "club", "both copies bad on a Stage 1 phone: profile.cfg migrated again, founder kept")
	var lines := _restored_lines()
	_check(lines.size() >= 1 and lines[-1].from == "profile_cfg" and lines[-1].problem == "parse", "save_restored line from profile_cfg")
	_check(SaveStore.read(r + "profile.json", PlayerProfile.FORMAT_VERSION).source == "main" and SaveStore.read(r + "profile.json.bak", PlayerProfile.FORMAT_VERSION).ok, "re-migration repaired profile.json and its backup")
	PlayerProfile._session_started = false
	PlayerProfile.start_session()
	_check(int(PlayerProfile.get_founder().first_played) == 1763000000, "next start_session keeps the founder record")

func _profile_migrate_v1_envelope() -> void:
	var m := PlayerProfile.migrate({"profile": {"a": 1}, "meta": {"format": 1}}, 1)
	_check(m.has("progress") and m.has("founder") and not m.has("meta") and m.profile.a is int, "migrate(v1): adds progress and founder, drops meta")
	var r := _use_root("migrate_v1")
	SaveStore.write(r + "profile.json", {"profile": {"heard_from": "friend"}, "founder": {"first_played": 5}, "meta": {"format": 1}}, 1)
	_check(PlayerProfile.get_value("heard_from") == "friend" and int(PlayerProfile.get_founder().first_played) == 5 and PlayerProfile.get_progress().is_empty(), "v1 envelope: values read through migrate")
	var saved := SaveStore.read(r + "profile.json", PlayerProfile.FORMAT_VERSION)
	_check(int(saved.version) == 2 and saved.data.has("progress") and not saved.data.has("meta"), "v1 envelope: rewritten as v2")
	_check(int(SaveStore.read(r + "profile.json.bak", 9).version) == 1, "v1 envelope: the v1 copy kept as backup")

func _profile_newer_version() -> void:
	var r := _use_root("newer")
	SaveStore.write(r + "profile.json", {"profile": {"heard_from": "creator"}, "founder": {}, "progress": {"records": {"games": 12}}, "future": {"x": 1}}, 3)
	var before := FileAccess.get_file_as_bytes(r + "profile.json")
	_check(int(PlayerProfile.get_progress().records.games) == 12 and PlayerProfile.get_value("heard_from") == "creator", "newer version: data readable")
	_check(PlayerProfile.save_problem() == "newer_version", "newer version: problem newer_version")
	_check(not PlayerProfile.save_progress({"records": {"games": 0}}), "newer version: save_progress refused")
	PlayerProfile.set_value("heard_from", "friend")
	PlayerProfile._session_started = false
	PlayerProfile.start_session()
	_check(FileAccess.get_file_as_bytes(r + "profile.json") == before and not FileAccess.file_exists(r + "profile.json.bak"), "newer version: file unchanged")
	_check(PlayerProfile.get_value("heard_from") == "creator", "newer version: set_value refused too")

func _profile_types() -> void:
	_use_root("types")
	PlayerProfile.set_value("count", 3)
	PlayerProfile.set_value("speed", 1.0)
	PlayerProfile.save_progress({"records": {"games": 4}, "best": [11, 9]})
	PlayerProfile.drop_cache()
	var p := PlayerProfile.get_progress()
	_check(PlayerProfile.get_value("count") is int and PlayerProfile.get_value("speed") is float, "profile values keep int and float after a reload")
	_check(p.records.games is int and p.best[0] is int, "progress ints stay ints after a reload")
	p.records.games = 100
	_check(int(PlayerProfile.get_progress().records.games) == 4, "get_progress is a deep copy")

func _profile_writes_blocked() -> void:
	var r := _use_root("blocked")
	PlayerProfile.save_progress({"records": {"games": 1}})
	var before := FileAccess.get_file_as_bytes(r + "profile.json")
	var was: bool = RuntimePolicy.autoplay
	RuntimePolicy.autoplay = true
	var refused := not PlayerProfile.save_progress({"records": {"games": 2}})
	PlayerProfile.set_value("x", 1)
	PlayerProfile.append_play({"event": "x"})
	RuntimePolicy.autoplay = was
	_check(refused and FileAccess.get_file_as_bytes(r + "profile.json") == before and PlayerProfile.read_play_log().is_empty(), "autoplay: no save, no play log")
	# The real user:// root from a tool script: no writes (checked without reading the real files).
	PlayerProfile.root = "user://"
	_check(not PlayerProfile._writes_allowed(), "tool script on the real user:// root: writes blocked")
	PlayerProfile.root = r
	_check(PlayerProfile._initial_root() == "user://" or PlayerProfile._initial_root().begins_with("user://"), "initial root is a user:// path")

# --- cloud ----------------------------------------------------------------------------------

func _cloud_interface() -> void:
	CloudSave.clear_standin()
	var b: RefCounted = CloudSave.backend()
	_check(b.kind() == "none" and not b.available() and not b.signed_in() and not b.push({"a": 1}) and b.pull().is_empty(), "default backend: none, all no-ops")
	b.submit_score("board", 1.0)
	b.report_achievement("ach", 100.0)
	for name: String in CloudSave.PLUGIN_SINGLETONS:
		_check(not Engine.has_singleton(name), "no %s singleton on this Mac" % name)
	CloudSave.use_standin(TEST_ROOT + "cloud_if")
	b = CloudSave.backend()
	_check(b.kind() == "standin" and b.available() and b.signed_in(), "stand-in: kind, available, signed in")
	_check(b.pull().is_empty(), "stand-in: nothing to pull at first")
	var env := SaveStore.make_envelope({"a": 1}, 2)
	_check(b.push(env) and SaveStore.verify_envelope(b.pull()) == "" and int(SaveStore.decode(b.pull()).a) == 1, "stand-in: push then pull round trip")
	b.submit_score("wins", 3.0)
	b.report_achievement("first_win", 100.0)
	_check(b.events.size() == 2 and b.events[0].kind == "score" and b.events[1].id == "first_win", "stand-in: scores and achievements recorded")
	CloudSave.clear_standin()

func _reinstall() -> void:
	CloudSave.use_standin(TEST_ROOT + "cloud")
	var r := _use_root("phone")
	PlayerProfile.set_value("heard_from", "social")
	_check(PlayerProfile.save_progress({"records": {"games": 5}}), "stand-in on: save_progress writes")
	_check(FileAccess.file_exists(TEST_ROOT + "cloud/" + CloudSave.STANDIN_FILE), "stand-in on: the envelope is pushed")
	# Reinstall: the phone's folder is gone.
	_remove_tree(r.trim_suffix("/"))
	PlayerProfile.drop_cache()
	var p := PlayerProfile.get_progress()
	_check(p.get("records", {}).get("games") is int and int(p.records.games) == 5 and PlayerProfile.get_value("heard_from") == "social", "reinstall: progress restored from the stand-in")
	var lines := _restored_lines()
	_check(lines.size() == 1 and lines[0].from == "cloud" and lines[0].problem == "missing", "reinstall: one save_restored line from cloud")
	_check(SaveStore.read(r + "profile.json", 2).ok, "reinstall: profile.json written again")
	# A damaged cloud copy is never used.
	var path := TEST_ROOT + "cloud/" + CloudSave.STANDIN_FILE
	_write_text(path, FileAccess.get_file_as_string(path).replace("\"i:5\"", "\"i:50\""))
	_remove_tree(r.trim_suffix("/"))
	PlayerProfile.drop_cache()
	_check(PlayerProfile.get_progress().is_empty() and _restored_lines().is_empty(), "reinstall with a hand-edited cloud copy: fresh data, nothing restored")
	CloudSave.clear_standin()
	_remove_tree((TEST_ROOT + "cloud"))

func _env_games(games: int, unix: int) -> Dictionary:
	var env := SaveStore.make_envelope({"progress": {"records": {"games": games}}}, 2)
	env.saved_unix = unix
	return env

func _conflict_rule() -> void:
	var a := _env_games(10, 100)
	var b := _env_games(3, 900)
	_check(SaveStore.pick_copy(a, b) == a and SaveStore.pick_copy(b, a) == a, "conflict: more games wins in either order")
	var c := _env_games(10, 200)
	_check(SaveStore.pick_copy(a, c) == c and SaveStore.pick_copy(c, a) == c, "conflict: a tie goes to the newer saved_unix")
	var none := SaveStore.make_envelope({}, 2)
	none.saved_unix = 50
	_check(SaveStore.games_played(none) == 0 and SaveStore.pick_copy(none, _env_games(0, 40)) == none, "conflict: no records counts 0 games")
	var bad := a.duplicate(true)
	bad.checksum = "0"
	_check(SaveStore.pick_copy(bad, b) == b and SaveStore.pick_copy(b, bad) == b and SaveStore.pick_copy(bad, bad).is_empty(), "conflict: a copy that does not verify loses")
	# At load: the local copy has 2 games, the cloud 7 -> the cloud copy wins and is logged.
	CloudSave.use_standin(TEST_ROOT + "cloud_conflict")
	CloudSave.backend().push(SaveStore.make_envelope({"profile": {}, "founder": {}, "progress": {"records": {"games": 7}}}, 2))
	CloudSave.clear_standin()
	var r := _use_root("conflict")
	SaveStore.write(r + "profile.json", {"profile": {}, "founder": {}, "progress": {"records": {"games": 2}}}, 2)
	CloudSave.use_standin(TEST_ROOT + "cloud_conflict")
	PlayerProfile.drop_cache()
	_check(int(PlayerProfile.get_progress().records.games) == 7 and _restored_lines().size() == 1 and _restored_lines()[0].from == "cloud", "conflict at load: the cloud copy with more games wins")
	# Local has more games: the local copy stays and nothing is logged.
	_use_root("conflict_local")
	SaveStore.write(PlayerProfile.profile_json_path(), {"profile": {}, "founder": {}, "progress": {"records": {"games": 20}}}, 2)
	PlayerProfile.drop_cache()
	_check(int(PlayerProfile.get_progress().records.games) == 20 and _restored_lines().is_empty(), "conflict at load: the local copy with more games stays")
	CloudSave.clear_standin()
