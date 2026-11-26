extends RefCounted
## The player's own record on this phone: the founder record (first_played, first_build, once)
## and small profile values in profile.cfg, plus the play log (one JSON object per line) in
## play_log.jsonl. Both carry FORMAT_VERSION so later builds can read them.
## Callers: const PlayerProfile = preload("res://scripts/player_profile.gd")
## Under RuntimePolicy.autoplay (the bench) every write is a no-op.

const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const BuildInfo = preload("res://scripts/build_info.gd")

const FORMAT_VERSION := 1
const SECTION := "profile"
const HEARD_FROM := ["friend", "club", "creator", "social", "other"]

## Folder of both files. Tests point it at user://s1_tests/<test>/ and delete it afterwards.
static var root := "user://"
## Session timing kept across scene changes (statics live for the process).
static var last_match_end_msec := -1
static var first_serve_logged := false
static var _session_started := false

static func profile_path() -> String:
	return root + "profile.cfg"

static func play_log_path() -> String:
	return root + "play_log.jsonl"

## No writes under the bench, and none to the real user:// files from a tool script
## (`godot -s tools/x.gd` runs a scripted SceneTree): tests that load the match must not
## touch the developer's own profile and play log. Tests that want writes set `root`.
static func _writes_allowed() -> bool:
	if RuntimePolicy.autoplay: return false
	if root == "user://":
		var loop: MainLoop = Engine.get_main_loop()
		if loop != null and loop.get_script() != null: return false
	return true

static func _ensure_root() -> void:
	if not DirAccess.dir_exists_absolute(root):
		DirAccess.make_dir_recursive_absolute(root)

static func _load_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(profile_path()): cfg.load(profile_path())
	return cfg

static func _save_cfg(cfg: ConfigFile) -> void:
	_ensure_root()
	cfg.set_value("meta", "format", FORMAT_VERSION)
	cfg.save(profile_path())

## Once per process: writes the founder record if missing (never overwritten) and logs a session.
static func start_session() -> void:
	if _session_started or not _writes_allowed(): return
	_session_started = true
	var cfg := _load_cfg()
	if not cfg.has_section_key("founder", "first_played"):
		cfg.set_value("founder", "first_played", int(Time.get_unix_time_from_system()))
		cfg.set_value("founder", "first_build", BuildInfo.BUILD)
		_save_cfg(cfg)
	append_play({"event": "session"})

static func get_value(key: String, fallback: Variant = null) -> Variant:
	return _load_cfg().get_value(SECTION, key, fallback)

static func set_value(key: String, value: Variant) -> void:
	if not _writes_allowed(): return
	var cfg := _load_cfg()
	cfg.set_value(SECTION, key, value)
	_save_cfg(cfg)

static func heard_from_answered() -> bool:
	return str(get_value("heard_from", "")) != ""

## answer: one of HEARD_FROM, or "skipped".
static func record_heard_from(answer: String) -> void:
	if not _writes_allowed(): return
	if answer not in HEARD_FROM and answer != "skipped": answer = "other"
	set_value("heard_from", answer)
	append_play({"event": "heard_from", "answer": answer})

## One JSON line; adds v, date (local ISO), unix and build. One open/close per call.
static func append_play(entry: Dictionary) -> void:
	if not _writes_allowed(): return
	_ensure_root()
	var line: Dictionary = entry.duplicate()
	line["v"] = FORMAT_VERSION
	line["date"] = Time.get_datetime_string_from_system(false, false)
	line["unix"] = int(Time.get_unix_time_from_system())
	line["build"] = BuildInfo.BUILD
	var path := play_log_path()
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null: return
	f.seek_end()
	f.store_line(JSON.stringify(line))
	f.close()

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
