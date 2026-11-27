extends RefCounted
## Opt-in play record (Stage 5 "opt-in analytics"), LOCAL only: when the player turns on
## Settings > About > "Keep a play record", a short copy of a few play-log events is kept in
## <PlayerProfile.root>analytics.jsonl. It stays on this phone; it leaves only inside a Send report
## zip the player makes and shares. Nothing here opens a network connection.
## Consent lives in profile.json: PlayerProfile value "analytics" =
##   {"version": 1, "asked": bool, "on": bool, "since": unix (0 while off)}; default not asked, off.
## Each line holds only FIELDS (no device model, no names, no rally data) plus `day`, whole days
## since the founder record's first_played (day 1 / 7 / 30 returns). Only EVENTS are kept.
## PlayerProfile.append_play mirrors every play-log line here (after writing it), so callers log
## once. This file and player_profile.gd do not preload each other (the profile loads this lazily).
## Callers: const Analytics = preload("res://scripts/save/analytics.gd")

const PlayerProfile = preload("res://scripts/player_profile.gd")
const BuildInfo = preload("res://scripts/build_info.gd")

const KEY := "analytics"
const VERSION := 1
const FILE_NAME := "analytics.jsonl"
## Play-log events kept (scripts/player_profile.gd start_session / record_heard_from,
## scripts/play_log_recorder.gd "match", scripts/ui/controls_lesson.gd "lesson"; "rules_lesson"
## is the first-match rule lessons' line).
const EVENTS := ["session", "match", "lesson", "heard_from", "rules_lesson"]
## Fields kept from a line; anything else is dropped. `answer` is the heard_from channel (one of
## five words), the reason that event is kept.
const FIELDS := ["event", "date", "unix", "build", "mode", "result", "ended", "minutes", "format", "steps", "seconds", "answer"]

static func path() -> String:
	return PlayerProfile.root + FILE_NAME

static func _consent() -> Dictionary:
	var v: Variant = PlayerProfile.get_value(KEY, {})
	return v if v is Dictionary else {}

## True once the player answered (on or off).
static func asked() -> bool:
	return _consent().get("asked", false) == true

## True only when the player turned the record on.
static func enabled() -> bool:
	var c := _consent()
	return int(c.get("version", 0)) == VERSION and c.get("on", false) == true

## Saves the answer (marks it asked). Turning it off also deletes the file.
static func set_opt_in(on: bool) -> void:
	var since: int = int(Time.get_unix_time_from_system()) if on else 0
	if on and enabled(): since = int(_consent().get("since", since))
	PlayerProfile.set_value(KEY, {"version": VERSION, "asked": true, "on": on, "since": since})
	if not on: delete_all()

## Keeps one line when the record is on and writes are allowed (never under --autoplay, never
## from a tool script on the real user://). Unknown events are dropped; only FIELDS are kept.
static func note(line: Dictionary) -> void:
	if not PlayerProfile._writes_allowed() or not enabled(): return
	var event := str(line.get("event", ""))
	if event not in EVENTS: return
	var out := {}
	for key: String in FIELDS:
		if line.has(key) and _plain(line[key]): out[key] = line[key]
	if not out.has("date"): out["date"] = Time.get_datetime_string_from_system(false, false)
	if not out.has("unix"): out["unix"] = int(Time.get_unix_time_from_system())
	if not out.has("build"): out["build"] = BuildInfo.BUILD
	var first: Variant = PlayerProfile.get_founder().get("first_played", null)
	if first is int or first is float:
		out["day"] = maxi(0, floori((float(out.unix) - float(first)) / 86400.0))
	if not DirAccess.dir_exists_absolute(PlayerProfile.root): DirAccess.make_dir_recursive_absolute(PlayerProfile.root)
	var p := path()
	var f := FileAccess.open(p, FileAccess.READ_WRITE if FileAccess.file_exists(p) else FileAccess.WRITE)
	if f == null: return
	f.seek_end()
	f.store_line(JSON.stringify(out))
	f.close()

## Only plain values (no nested data) are kept.
static func _plain(v: Variant) -> bool:
	return v is String or v is int or v is float or v is bool

## The last `limit` readable lines, oldest first (bad lines skipped).
static func lines(limit: int = 200) -> Array:
	var out: Array = []
	if not FileAccess.file_exists(path()): return out
	var f := FileAccess.open(path(), FileAccess.READ)
	if f == null: return out
	while not f.eof_reached():
		var text := f.get_line().strip_edges()
		if text.is_empty(): continue
		var json := JSON.new()   # an instance: a bad line fails quietly
		if json.parse(text) == OK and json.data is Dictionary:
			out.append(json.data)
			if out.size() > limit: out.pop_front()
	f.close()
	return out

static func line_count() -> int:
	if not FileAccess.file_exists(path()): return 0
	var f := FileAccess.open(path(), FileAccess.READ)
	if f == null: return 0
	var n := 0
	while not f.eof_reached():
		if not f.get_line().strip_edges().is_empty(): n += 1
	f.close()
	return n

## Deletes the file. True when no file is left. Never deletes under the bench or from a tool
## script on the real user://.
static func delete_all() -> bool:
	if not FileAccess.file_exists(path()): return true
	if not PlayerProfile._writes_allowed(): return false
	DirAccess.remove_absolute(path())
	return not FileAccess.file_exists(path())
