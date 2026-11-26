extends RefCounted
## One save file with a version, a backup copy and a checksum (Stage 3 "Saving first").
## The file is a JSON envelope:
##   {"format": "pixel-pickleball-save", "version": V, "saved_unix": int, "build": BuildInfo.BUILD,
##    "checksum": hex, "data": <JSON.from_native(data)>}
## `data` is stored through JSON.from_native, so ints stay ints and Vector2 stays Vector2 after a
## read (plain JSON turns every number into a float). The checksum is SHA-256 of SALT plus the
## sorted-key text of the stored data, so a hand-edited or damaged file is noticed.
## write(): <path>.tmp first, the current main copied to <path>.bak when it verifies, then the tmp
## renamed over the main file. read(): main first; a bad main is copied to <path>.bad (latest only)
## and the backup is tried.
## Callers: const SaveStore = preload("res://scripts/save/save_store.gd")

const BuildInfo = preload("res://scripts/build_info.gd")

const FORMAT := "pixel-pickleball-save"
const SALT := "pixel-pickleball/save-store/1"

## The envelope for `data` at `version`, ready to write or to hand to the cloud backend.
static func make_envelope(data: Dictionary, version: int) -> Dictionary:
	var stored: Variant = JSON.from_native(data)
	return {
		"format": FORMAT,
		"version": version,
		"saved_unix": int(Time.get_unix_time_from_system()),
		"build": BuildInfo.BUILD,
		"checksum": checksum(stored),
		"data": stored,
	}

## SHA-256 of SALT + the stored data as sorted-key JSON. The text is normalised through one
## parse first, so the sum is the same before writing and after reading the file back.
static func checksum(stored: Variant) -> String:
	var text := JSON.stringify(stored, "", true)
	var parsed: Variant = JSON.parse_string(text)
	text = JSON.stringify(parsed, "", true)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update((SALT + text).to_utf8_buffer())
	return ctx.finish().hex_encode()

## "" when the envelope is whole and its checksum matches, else "parse" or "checksum".
static func verify_envelope(env: Variant) -> String:
	if not (env is Dictionary): return "parse"
	var e: Dictionary = env
	if str(e.get("format", "")) != FORMAT: return "parse"
	if not e.has("data") or not e.has("checksum") or not e.has("version"): return "parse"
	if not (e.version is float or e.version is int): return "parse"
	if str(e.checksum) != checksum(e.data): return "checksum"
	return ""

## The native data of a verified envelope ({} when the stored data is not a Dictionary).
static func decode(env: Dictionary) -> Dictionary:
	var native: Variant = JSON.to_native(env.get("data"))
	return native if native is Dictionary else {}

## Writes a fresh envelope of `data`. False on any failure (the main file is then unchanged).
static func write(path: String, data: Dictionary, version: int) -> bool:
	return write_envelope(path, make_envelope(data, version))

static func write_envelope(path: String, env: Dictionary) -> bool:
	var dir := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		if DirAccess.make_dir_recursive_absolute(dir) != OK: return false
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(env, "\t", true, true))
	f.flush()
	var write_error := f.get_error()
	f.close()
	if write_error != OK:
		DirAccess.remove_absolute(tmp)
		return false
	# Read back what was written: a full disk can leave a short file without an error.
	if _read_envelope(tmp).problem != "":
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(path) and _read_envelope(path).problem == "":
		if DirAccess.copy_absolute(path, path + ".bak") != OK:
			DirAccess.remove_absolute(tmp)
			return false
	if DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	return true

## {ok, data, version, source: "main"|"backup"|"none", problem: ""|"parse"|"checksum"|"newer_version"|"missing",
##  envelope: the verified envelope that was used ({} when none)}.
## A version newer than `version` still returns its data (ok true) but marks newer_version, so the
## caller refuses to save over it. An older version returns its own version for the caller to migrate.
## A leftover <path>.tmp is never read.
static func read(path: String, version: int) -> Dictionary:
	var out := {"ok": false, "data": {}, "version": 0, "source": "none", "problem": "missing", "envelope": {}}
	var main := _read_envelope(path)
	var first_problem: String = main.problem
	var used := main
	var source := "main"
	if main.problem != "":
		if main.problem != "missing":
			DirAccess.copy_absolute(path, path + ".bad")
		used = _read_envelope(path + ".bak")
		source = "backup"
	if used.problem != "":
		out.problem = first_problem
		return out
	var env: Dictionary = used.env
	out.ok = true
	out.envelope = env
	out.data = decode(env)
	out.version = int(env.version)
	out.source = source
	out.problem = first_problem
	if out.version > version: out.problem = "newer_version"
	return out

## {problem, env}: problem "" | "missing" | "parse" | "checksum". A JSON instance keeps a broken
## file from printing a parser error.
static func _read_envelope(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {"problem": "missing", "env": {}}
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if text.is_empty() or json.parse(text) != OK: return {"problem": "parse", "env": {}}
	var problem := verify_envelope(json.data)
	return {"problem": problem, "env": json.data if problem == "" else {}}

## Games played in an envelope's progress (progress.records.games), 0 when absent or unreadable.
static func games_played(env: Dictionary) -> int:
	if verify_envelope(env) != "": return 0
	var progress: Variant = decode(env).get("progress", {})
	if not (progress is Dictionary): return 0
	var records: Variant = progress.get("records", {})
	if not (records is Dictionary): return 0
	return int(records.get("games", 0))

## Conflict rule between two copies of one save (local and cloud): the copy with more games
## played wins; a tie goes to the newer saved_unix; a full tie keeps `a`. Copies that do not
## verify lose to ones that do. Returns the winning envelope ({} when neither verifies).
static func pick_copy(a: Dictionary, b: Dictionary) -> Dictionary:
	var a_ok := verify_envelope(a) == ""
	var b_ok := verify_envelope(b) == ""
	if not a_ok and not b_ok: return {}
	if not b_ok: return a
	if not a_ok: return b
	var ga := games_played(a)
	var gb := games_played(b)
	if ga != gb: return a if ga > gb else b
	return b if int(b.get("saved_unix", 0)) > int(a.get("saved_unix", 0)) else a
