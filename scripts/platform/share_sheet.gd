extends RefCounted
## The phone's share sheet behind one small interface (Stage 5 "A share button on the result card
## and on a saved rally"). Same shape as scripts/save/cloud_save.gd.
## Static API (callers hide their Share button when available() is false):
##   available() -> bool
##   share_file(path: String, mime: String, text: String) -> bool
##   share_image(path: String, text: String) -> bool        (mime image/png)
##   last_request() -> Dictionary                            {path, mime, text, ok, kind}; {} before any
##   backend() -> object with kind() -> "none" | "standin" | "ios_plugin"
## Backend choice: an iOS plugin singleton named in PLUGIN_SINGLETONS wins. Otherwise, on desktop
## macOS with a window and PlayerProfile._writes_allowed() true, a Mac stand-in copies the file into
## PlayerProfile.root + "shared/" (so the button is visible and testable on the Mac). Everywhere else
## (an iPhone without the plugin, headless and tool runs on the real user://) it is "none".
## Nothing here opens a network connection, a URL or another program.
## Callers: const ShareSheet = preload("res://scripts/platform/share_sheet.gd")

const PlayerProfile = preload("res://scripts/player_profile.gd")

## Engine singletons the iOS plugin may register, checked in this order. The plugin (a small
## Swift/ObjC iOS plugin presenting UIActivityViewController) is a hand-off: see
## docs/swarm/packages/s5-platform.md.
const PLUGIN_SINGLETONS := ["PixelShare"]
const MIME_PNG := "image/png"
const MAC_FOLDER := "shared/"

## Set by tests (use_standin); null = choose from the platform on every call.
static var _override: RefCounted = null
static var _last: Dictionary = {}

static func backend() -> RefCounted:
	if _override != null: return _override
	for name: String in PLUGIN_SINGLETONS:
		if Engine.has_singleton(name):
			return PluginBackend.new(Engine.get_singleton(name))
	if OS.get_name() == "macOS" and DisplayServer.get_name() != "headless" and PlayerProfile._writes_allowed():
		return StandinBackend.new(PlayerProfile.root + MAC_FOLDER)
	return NoneBackend.new()

## Tests: shared files are copied into <folder>.
static func use_standin(folder: String) -> void:
	_override = StandinBackend.new(folder)

## Tests: a fake plugin object, bound exactly as the iOS singleton would be.
static func use_plugin_for_test(singleton: Object) -> void:
	_override = PluginBackend.new(singleton)

static func clear_standin() -> void:
	_override = null
	_last = {}

static func available() -> bool:
	return bool(backend().available())

static func share_file(path: String, mime: String, text: String) -> bool:
	var b: RefCounted = backend()
	var ok: bool = b.available() and path != "" and FileAccess.file_exists(path) and bool(b.share_file(path, mime, text))
	_last = {"path": path, "mime": mime, "text": text, "ok": ok, "kind": str(b.kind())}
	return ok

static func share_image(path: String, text: String) -> bool:
	return share_file(path, MIME_PNG, text)

static func last_request() -> Dictionary:
	return _last.duplicate(true)

## No share sheet: the Share button stays hidden.
class NoneBackend extends RefCounted:
	func kind() -> String: return "none"
	func available() -> bool: return false
	func share_file(_path: String, _mime: String, _text: String) -> bool: return false

## A folder on this computer standing in for the share sheet: each shared file is copied in under
## its own name; `requests` keeps every call (newest last) for tests.
class StandinBackend extends RefCounted:
	var folder: String
	var requests: Array = []
	func _init(path: String) -> void:
		folder = path if path.ends_with("/") else path + "/"
	func kind() -> String: return "standin"
	func available() -> bool: return true
	func share_file(path: String, mime: String, text: String) -> bool:
		if not DirAccess.dir_exists_absolute(folder):
			if DirAccess.make_dir_recursive_absolute(folder) != OK: return false
		var dest := folder + path.get_file()
		var ok := DirAccess.copy_absolute(path, dest) == OK
		requests.append({"path": path, "dest": dest, "mime": mime, "text": text, "ok": ok})
		return ok

## The iOS plugin. The singleton is expected to answer is_available() -> bool and
## share_file(path: String, mime: String, text: String) -> bool, where path is absolute
## (ProjectSettings.globalize_path) and the call presents the system share sheet and returns at
## once (true = the sheet was shown). A missing method counts as "not there" instead of an error.
class PluginBackend extends RefCounted:
	var plugin: Object
	func _init(singleton: Object) -> void:
		plugin = singleton
	func _has(method: String) -> bool:
		return plugin != null and plugin.has_method(method)
	func kind() -> String: return "ios_plugin"
	func available() -> bool:
		return _has("is_available") and _has("share_file") and bool(plugin.call("is_available"))
	func share_file(path: String, mime: String, text: String) -> bool:
		if not available(): return false
		return bool(plugin.call("share_file", ProjectSettings.globalize_path(path), mime, text))
