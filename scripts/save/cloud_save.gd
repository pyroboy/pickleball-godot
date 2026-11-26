extends RefCounted
## Game Center and iCloud behind one small interface (Stage 3 "Saving first").
## CloudSave.backend() returns an object with:
##   kind() -> "none" | "standin" | "ios_plugin"
##   available() -> bool, signed_in() -> bool
##   push(envelope: Dictionary) -> bool       the SaveStore envelope of the profile
##   pull() -> Dictionary                     the last pushed envelope, {} if nothing
##   submit_score(board_id: String, value: float), report_achievement(id: String, percent: float)
## Default: "none" (every call a no-op) unless an iOS plugin singleton named in PLUGIN_SINGLETONS
## is present. The local stand-in (use_standin) keeps the envelope as a file in a folder, so tests
## can play a reinstall. Nothing here opens a network connection; only the Apple plugin, through
## the system's own Game Center and iCloud services, would move data off the phone.
## Callers: const CloudSave = preload("res://scripts/save/cloud_save.gd")

## Engine singletons the iOS plugin may register, checked in this order. The plugin itself (a
## Swift/ObjC GDExtension or iOS plugin exposing the methods PluginBackend calls) is a hand-off
## for a person with the Apple Developer account: see docs/swarm/packages/s3-saving.md.
const PLUGIN_SINGLETONS := ["PixelCloud"]
const STANDIN_FILE := "cloud_save.json"

static var _backend: RefCounted = null

static func backend() -> RefCounted:
	if _backend == null:
		_backend = NoneBackend.new()
		for name: String in PLUGIN_SINGLETONS:
			if Engine.has_singleton(name):
				_backend = PluginBackend.new(Engine.get_singleton(name))
				break
	return _backend

## Tests: a local stand-in that keeps the cloud copy in <folder>/cloud_save.json.
static func use_standin(folder: String) -> void:
	_backend = StandinBackend.new(folder)

static func clear_standin() -> void:
	_backend = null

## No cloud: everything is a no-op.
class NoneBackend extends RefCounted:
	func kind() -> String: return "none"
	func available() -> bool: return false
	func signed_in() -> bool: return false
	func push(_envelope: Dictionary) -> bool: return false
	func pull() -> Dictionary: return {}
	func submit_score(_board_id: String, _value: float) -> void: pass
	func report_achievement(_id: String, _percent: float) -> void: pass

## A folder on this device standing in for iCloud and Game Center. Scores and achievements are
## kept in `events` (newest last) so tests can read them.
class StandinBackend extends RefCounted:
	var folder: String
	var events: Array = []
	func _init(path: String) -> void:
		folder = path if path.ends_with("/") else path + "/"
	func kind() -> String: return "standin"
	func available() -> bool: return true
	func signed_in() -> bool: return true
	func push(envelope: Dictionary) -> bool:
		if not DirAccess.dir_exists_absolute(folder):
			if DirAccess.make_dir_recursive_absolute(folder) != OK: return false
		var f := FileAccess.open(folder + STANDIN_FILE, FileAccess.WRITE)
		if f == null: return false
		f.store_string(JSON.stringify(envelope, "", true, true))
		f.close()
		return true
	func pull() -> Dictionary:
		var path := folder + STANDIN_FILE
		if not FileAccess.file_exists(path): return {}
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary): return {}
		return json.data
	func submit_score(board_id: String, value: float) -> void:
		events.append({"kind": "score", "id": board_id, "value": value})
	func report_achievement(id: String, percent: float) -> void:
		events.append({"kind": "achievement", "id": id, "value": percent})

## The iOS plugin. It binds here: the singleton is expected to answer is_available(),
## is_signed_in(), push_save(text: String) -> bool, pull_save() -> String (the last envelope
## text it holds, "" if none; it must answer from its own cache, not wait on the network),
## submit_score(board: String, value: float) and report_achievement(id: String, percent: float).
## A missing method counts as "not there" instead of an error.
class PluginBackend extends RefCounted:
	var plugin: Object
	func _init(singleton: Object) -> void:
		plugin = singleton
	func _has(method: String) -> bool:
		return plugin != null and plugin.has_method(method)
	func kind() -> String: return "ios_plugin"
	func available() -> bool:
		return _has("is_available") and bool(plugin.call("is_available"))
	func signed_in() -> bool:
		return available() and _has("is_signed_in") and bool(plugin.call("is_signed_in"))
	func push(envelope: Dictionary) -> bool:
		if not signed_in() or not _has("push_save"): return false
		return bool(plugin.call("push_save", JSON.stringify(envelope, "", true, true)))
	func pull() -> Dictionary:
		if not signed_in() or not _has("pull_save"): return {}
		var json := JSON.new()
		if json.parse(str(plugin.call("pull_save"))) != OK or not (json.data is Dictionary): return {}
		return json.data
	func submit_score(board_id: String, value: float) -> void:
		if signed_in() and _has("submit_score"): plugin.call("submit_score", board_id, value)
	func report_achievement(id: String, percent: float) -> void:
		if signed_in() and _has("report_achievement"): plugin.call("report_achievement", id, percent)
