extends RefCounted
## The player's own record on this phone: the founder record (first_played, first_build, once),
## small profile values and the player's progress in profile.json (a SaveStore envelope: version,
## backup copy, checksum), plus the play log (one JSON object per line) in play_log.jsonl.
## Saved data: {"profile": {key: value}, "founder": {...}, "progress": {...}} at FORMAT_VERSION 2.
## Format 1 was profile.cfg (sections profile and founder): read once into profile.json, left in place.
## The loaded data is cached (per `root` and file time), so screens do not reread the file.
## A damaged main file falls back to profile.json.bak, then to the cloud copy (CloudSave); either
## restore adds one "save_restored" line to the play log. With both local copies damaged and no
## cloud copy, a Stage 1 phone migrates profile.cfg again (from "profile_cfg"), so the founder
## record survives. A file from a newer build is read but never saved over.
## Callers: const PlayerProfile = preload("res://scripts/player_profile.gd")
## Under RuntimePolicy.autoplay (the bench) every write is a no-op.
## Each play-log line is also offered to the opt-in local play record (scripts/save/analytics.gd),
## which keeps a short copy only when the player turned it on; the play log is unchanged.

const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const BuildInfo = preload("res://scripts/build_info.gd")
const SaveStore = preload("res://scripts/save/save_store.gd")
const CloudSave = preload("res://scripts/save/cloud_save.gd")

## Version of profile.json's data. 1 = the Stage 1 profile.cfg sections.
const FORMAT_VERSION := 2
## Version written into each play log line (its format did not change).
const PLAY_LOG_VERSION := 1
const SECTION := "profile"
const HEARD_FROM := ["friend", "club", "creator", "social", "other"]
const ROOT_ARG := "--profile-root="
const ROOT_ENV := "PIXEL_PROFILE_ROOT"

## Folder of every file. Tests point it at user://<tests>/<test>/ and delete it afterwards;
## windowed runs pass --profile-root=user://... or PIXEL_PROFILE_ROOT=user://... so they never
## touch this Mac's real profile.
static var root := _initial_root()
## Session timing kept across scene changes (statics live for the process).
static var last_match_end_msec := -1
static var first_serve_logged := false
static var _session_started := false

## The loaded save data, valid while _cache_root == root and profile.json's modified time is
## _cache_stamp (a test or the Files app that deletes or replaces the file is noticed).
static var _cache: Dictionary = {}
static var _cache_root := ""
static var _cache_stamp := -2
static var _problem := ""

static func _initial_root() -> String:
	var picked := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(ROOT_ARG) and arg.trim_prefix(ROOT_ARG).begins_with("user://"):
			picked = arg.trim_prefix(ROOT_ARG)
	if picked == "" and OS.get_environment(ROOT_ENV).begins_with("user://"):
		picked = OS.get_environment(ROOT_ENV)
	if picked == "": return "user://"
	return picked if picked.ends_with("/") else picked + "/"

## The Stage 1 file (format 1). Read once for migration, never written.
static func profile_path() -> String:
	return root + "profile.cfg"

static func profile_json_path() -> String:
	return root + "profile.json"

static func play_log_path() -> String:
	return root + "play_log.jsonl"

## No writes under the bench, and none to the real user:// files from a tool script
## (`godot -s tools/x.gd` runs a scripted SceneTree): tests that load the match must not
## touch the developer's own profile and play log. Tests that want writes set `root`.
## A headless run (the smoke check) never writes the real files either: a phone is never headless.
static func _writes_allowed() -> bool:
	if RuntimePolicy.autoplay: return false
	if root == "user://":
		if DisplayServer.get_name() == "headless": return false
		var loop: MainLoop = Engine.get_main_loop()
		if loop != null and loop.get_script() != null: return false
	return true

static func _ensure_root() -> void:
	if not DirAccess.dir_exists_absolute(root):
		DirAccess.make_dir_recursive_absolute(root)

# --- the save file --------------------------------------------------------------------------

static func _fresh() -> Dictionary:
	return {"profile": {}, "founder": {}, "progress": {}}

## Brings data saved at `from_version` up to FORMAT_VERSION. Version 1 is the profile.cfg
## sections as dictionaries ({"profile": ..., "founder": ..., "meta": ...}).
static func migrate(data: Dictionary, from_version: int) -> Dictionary:
	var d: Dictionary = data.duplicate(true)
	if from_version <= 1:
		d.erase("meta")
	for key: String in ["profile", "founder", "progress"]:
		if not (d.get(key) is Dictionary): d[key] = {}
	return d

## profile.cfg as version-1 data; ConfigFile keeps the value types.
static func _read_cfg_v1() -> Dictionary:
	var cfg := ConfigFile.new()
	var d := {}
	if cfg.load(profile_path()) != OK: return d
	for section: String in cfg.get_sections():
		var values := {}
		for key: String in cfg.get_section_keys(section): values[key] = cfg.get_value(section, key)
		d[section] = values
	return d

static func _data() -> Dictionary:
	if _cache_root != root or _stamp() != _cache_stamp: _load()
	return _cache

## profile.json's modified time, -1 when there is none. One stat, no read.
static func _stamp() -> int:
	var path := profile_json_path()
	return int(FileAccess.get_modified_time(path)) if FileAccess.file_exists(path) else -1

## Forgets the cached data: the next read loads the files again (tests that edit files directly).
static func drop_cache() -> void:
	_cache_root = ""
	_cache_stamp = -2
	_cache = {}
	_problem = ""

static func _load() -> void:
	_cache_root = root
	_cache_stamp = _stamp()
	_cache = _fresh()
	_problem = ""
	var r: Dictionary = SaveStore.read(profile_json_path(), FORMAT_VERSION)
	var cloud: RefCounted = CloudSave.backend()
	var cloud_env: Dictionary = cloud.pull() if cloud.available() else {}
	var cloud_ok := SaveStore.verify_envelope(cloud_env) == ""
	if r.ok:
		_cache = migrate(r.data, int(r.version))
		_problem = r.problem
		# Two copies (another phone played on): the conflict rule picks one.
		if cloud_ok and _is_other_copy(SaveStore.pick_copy(r.envelope, cloud_env), r.envelope):
			_use_cloud(cloud_env, r.problem)
		elif r.source == "backup":
			_restored("backup", r.problem)
		elif int(r.version) < FORMAT_VERSION:
			_save()
		return
	if r.problem == "missing" and FileAccess.file_exists(profile_path()):
		_from_cfg()
		return
	# Nothing usable on this phone (a reinstall, or both copies damaged).
	_problem = "" if r.problem == "missing" else r.problem
	if cloud_ok:
		_use_cloud(cloud_env, r.problem)
	elif FileAccess.file_exists(profile_path()):
		# Both copies damaged on a Stage 1 phone: profile.cfg still holds the founder record.
		_from_cfg()
		append_play({"event": "save_restored", "from": "profile_cfg", "problem": r.problem})

## Migrates profile.cfg (format 1) into profile.json. Saved twice, so the migrated copy is
## also profile.json.bak at once: a tester who never saves again still has a backup.
static func _from_cfg() -> void:
	_cache = migrate(_read_cfg_v1(), 1)
	if _save(): _save()

static func _is_other_copy(winner: Dictionary, local: Dictionary) -> bool:
	return str(winner.get("checksum", "")) != str(local.get("checksum", "")) \
		or int(winner.get("saved_unix", 0)) != int(local.get("saved_unix", 0))

static func _use_cloud(env: Dictionary, problem: String) -> void:
	var version := int(env.version)
	_cache = migrate(SaveStore.decode(env), version)
	_problem = "newer_version" if version > FORMAT_VERSION else problem
	_restored("cloud", problem)

## A copy other than profile.json was used: log it once and repair the main file.
static func _restored(from: String, problem: String) -> void:
	append_play({"event": "save_restored", "from": from, "problem": problem})
	_save()

static func _can_save() -> bool:
	_data()
	return _writes_allowed() and _problem != "newer_version"

## Writes the cached data to profile.json (and the cloud copy when a backend is there).
static func _save() -> bool:
	if not _can_save(): return false
	var env: Dictionary = SaveStore.make_envelope(_cache, FORMAT_VERSION)
	if not SaveStore.write_envelope(profile_json_path(), env): return false
	_cache_stamp = _stamp()
	var cloud: RefCounted = CloudSave.backend()
	if cloud.available(): cloud.push(env)
	return true

# --- the profile ----------------------------------------------------------------------------

## Once per process: writes the founder record if missing (never overwritten) and logs a session.
static func start_session() -> void:
	if _session_started or not _writes_allowed(): return
	_session_started = true
	var founder: Dictionary = _data().founder
	if not founder.has("first_played") and _can_save():
		founder["first_played"] = int(Time.get_unix_time_from_system())
		founder["first_build"] = BuildInfo.BUILD
		_save()
	append_play({"event": "session"})

static func get_value(key: String, fallback: Variant = null) -> Variant:
	var value: Variant = _data().profile.get(key, fallback)
	if value is Dictionary or value is Array: return value.duplicate(true)
	return value

static func set_value(key: String, value: Variant) -> void:
	if not _can_save(): return
	_cache.profile[key] = value.duplicate(true) if (value is Dictionary or value is Array) else value
	_save()

## The founder record ({} before the first session).
static func get_founder() -> Dictionary:
	return _data().founder.duplicate(true)

## The player's progress (deep copy; {} on a new player).
static func get_progress() -> Dictionary:
	return _data().progress.duplicate(true)

## False when writes are not allowed, the file comes from a newer build, or the write failed.
static func save_progress(progress: Dictionary) -> bool:
	if not _can_save(): return false
	_cache.progress = progress.duplicate(true)
	return _save()

## The last read problem: "" when clean, else "parse", "checksum", "missing" (restored after a
## reinstall) or "newer_version".
static func save_problem() -> String:
	_data()
	return _problem

static func heard_from_answered() -> bool:
	return str(get_value("heard_from", "")) != ""

## answer: one of HEARD_FROM, or "skipped".
static func record_heard_from(answer: String) -> void:
	if not _writes_allowed(): return
	if answer not in HEARD_FROM and answer != "skipped": answer = "other"
	set_value("heard_from", answer)
	append_play({"event": "heard_from", "answer": answer})

# --- the play log ---------------------------------------------------------------------------

## One JSON line; adds v, date (local ISO), unix and build. One open/close per call.
static func append_play(entry: Dictionary) -> void:
	if not _writes_allowed(): return
	_ensure_root()
	var line: Dictionary = entry.duplicate()
	line["v"] = PLAY_LOG_VERSION
	line["date"] = Time.get_datetime_string_from_system(false, false)
	line["unix"] = int(Time.get_unix_time_from_system())
	line["build"] = BuildInfo.BUILD
	var path := play_log_path()
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null: return
	f.seek_end()
	f.store_line(JSON.stringify(line))
	f.close()
	_analytics().note(line)   # the opt-in local play record; writes only when the player turned it on

## scripts/save/analytics.gd, loaded on first use (it preloads this file, so no preload here).
static var _analytics_script: GDScript = null
static func _analytics() -> GDScript:
	if _analytics_script == null: _analytics_script = load("res://scripts/save/analytics.gd")
	return _analytics_script

## Every readable line as a Dictionary; bad lines are skipped.
static func read_play_log() -> Array:
	var out: Array = []
	if not FileAccess.file_exists(play_log_path()): return out
	var f := FileAccess.open(play_log_path(), FileAccess.READ)
	if f == null: return out
	while not f.eof_reached():
		var text := f.get_line().strip_edges()
		if text.is_empty(): continue
		var json := JSON.new()   # an instance: a bad line fails quietly instead of printing an error
		if json.parse(text) == OK and json.data is Dictionary: out.append(json.data)
	f.close()
	return out
