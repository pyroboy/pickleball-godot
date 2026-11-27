extends RefCounted
## Game Center and iCloud behind one small interface (Stage 3 "Saving first").
## CloudSave.backend() returns an object with:
##   kind() -> "none" | "standin" | "ios_plugin"
##   available() -> bool, signed_in() -> bool
##   push(envelope: Dictionary) -> bool       the SaveStore envelope of the profile
##   pull() -> Dictionary                     the last pushed envelope, {} if nothing
##   submit_score(board_id: String, value: float), report_achievement(id: String, percent: float)
##   load_scores(board_id: String, scope: String, limit: int) -> Dictionary   (Stage 5 boards)
##       scope "friends" or "world"; returns {"state": "ok" | "empty" | "offline" | "signed_out",
##       "rows": [{"rank": int, "name": String, "value": float, "you": bool}]} (rows [] unless ok).
##       Never waits on the network: the plugin answers from its own cache.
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
## The stand-in's boards: {board_id: {"friends": [rows], "world": [rows]}} (tests write it).
const STANDIN_BOARDS_FILE := "boards.json"

## Stage 5: one Game Center leaderboard for the rating; Friends and World are its two scopes.
## The id spells no rating name (the name lives only in scripts/progress/rating_brand.gd).
const BOARD_RATING := "pp_rating"
const SCOPES := ["friends", "world"]
## Game Center scores are integers: a board's value times its scale is what is sent (3.47 -> 347;
## App Store Connect formats it back with 2 decimals). PluginBackend scales; the stand-in keeps
## the float.
const BOARD_SCALE := {"pp_rating": 100}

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


static func scale_of(board_id: String) -> int:
	return Boards.scale_of(board_id)


static func board_result(raw_rows: Variant, limit: int, divide: float = 1.0) -> Dictionary:
	return Boards.result(raw_rows, limit, divide)


## Board helpers shared by the backends (inner classes reach each other, not the outer statics).
class Boards extends RefCounted:
	static func scale_of(board_id: String) -> int:
		return maxi(1, int(BOARD_SCALE.get(board_id, 1)))


	## {"state", "rows"} with clean rows: at most `limit` from the top, plus your own row when it
	## falls below them (Game Center hands it back separately). `divide` undoes BOARD_SCALE.
	static func result(raw_rows: Variant, limit: int, divide: float = 1.0) -> Dictionary:
		var rows: Array = []
		if typeof(raw_rows) == TYPE_ARRAY:
			for r in raw_rows:
				if typeof(r) != TYPE_DICTIONARY: continue
				var v: Variant = r.get("value", null)
				if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT: continue
				rows.append({"rank": maxi(1, int(r.get("rank", rows.size() + 1))), "name": str(r.get("name", "")),
					"value": float(v) / maxf(1.0, divide), "you": bool(r.get("you", false))})
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.rank) < int(b.rank))
		var top: Array = rows.slice(0, maxi(0, limit))
		var has_you := top.any(func(r: Dictionary) -> bool: return bool(r.you))
		if not has_you:
			for r in rows:
				if bool(r.you):
					top.append(r)
					break
		return {"state": "ok" if not top.is_empty() else "empty", "rows": top}


## No cloud: everything is a no-op.
class NoneBackend extends RefCounted:
	func kind() -> String: return "none"
	func available() -> bool: return false
	func signed_in() -> bool: return false
	func push(_envelope: Dictionary) -> bool: return false
	func pull() -> Dictionary: return {}
	func submit_score(_board_id: String, _value: float) -> void: pass
	func report_achievement(_id: String, _percent: float) -> void: pass
	func load_scores(_board_id: String, _scope: String, _limit: int) -> Dictionary:
		return {"state": "offline", "rows": []}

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
		_update_you_row(board_id, value)
	func report_achievement(id: String, percent: float) -> void:
		events.append({"kind": "achievement", "id": id, "value": percent})
	func boards() -> Dictionary:
		var path := folder + STANDIN_BOARDS_FILE
		if not FileAccess.file_exists(path): return {}
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary): return {}
		return json.data
	func load_scores(board_id: String, scope: String, limit: int) -> Dictionary:
		if not SCOPES.has(scope): return {"state": "offline", "rows": []}
		var board: Variant = boards().get(board_id, {})
		if typeof(board) != TYPE_DICTIONARY: return {"state": "empty", "rows": []}
		return Boards.result((board as Dictionary).get(scope, []), limit)
	## Your row on every scope of the board takes the new value; the ranks follow the values.
	func _update_you_row(board_id: String, value: float) -> void:
		var all := boards()
		var board: Dictionary = all.get(board_id, {}) if typeof(all.get(board_id, {})) == TYPE_DICTIONARY else {}
		for scope: String in SCOPES:
			var rows: Array = board.get(scope, []) if typeof(board.get(scope, [])) == TYPE_ARRAY else []
			rows = rows.filter(func(r: Variant) -> bool: return typeof(r) == TYPE_DICTIONARY)
			var mine: Dictionary = {}
			for r: Dictionary in rows:
				if bool(r.get("you", false)): mine = r
			if mine.is_empty():
				mine = {"name": "", "you": true}
				rows.append(mine)
			mine["value"] = value
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("value", 0.0)) > float(b.get("value", 0.0)))
			for i in rows.size(): rows[i]["rank"] = i + 1
			board[scope] = rows
		all[board_id] = board
		if not DirAccess.dir_exists_absolute(folder) and DirAccess.make_dir_recursive_absolute(folder) != OK: return
		var f := FileAccess.open(folder + STANDIN_BOARDS_FILE, FileAccess.WRITE)
		if f == null: return
		f.store_string(JSON.stringify(all, "", true, true))
		f.close()

## The iOS plugin. It binds here: the singleton is expected to answer is_available(),
## is_signed_in(), push_save(text: String) -> bool, pull_save() -> String (the last envelope
## text it holds, "" if none; it must answer from its own cache, not wait on the network),
## submit_score(board: String, value: int) (the value times BOARD_SCALE, as Game Center keeps
## integers), report_achievement(id: String, percent: float) and, for the Stage 5 boards,
## load_scores(board: String, scope: String, limit: int) -> String: JSON from the plugin's own
## cache (it must not wait on the network; it refreshes the cache itself in the background),
## either {"rows": [{"rank": int, "name": String (the Game Center alias), "value": int (the raw
## Game Center score), "you": bool}]} or the rows array alone; "" when it has nothing cached yet.
## The top `limit` rows of that scope, plus the local player's own row when it is below them.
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
		if signed_in() and _has("submit_score"):
			plugin.call("submit_score", board_id, roundi(value * float(Boards.scale_of(board_id))))
	func report_achievement(id: String, percent: float) -> void:
		if signed_in() and _has("report_achievement"): plugin.call("report_achievement", id, percent)
	func load_scores(board_id: String, scope: String, limit: int) -> Dictionary:
		if not available() or not _has("load_scores") or not SCOPES.has(scope): return {"state": "offline", "rows": []}
		if not signed_in(): return {"state": "signed_out", "rows": []}
		var text := str(plugin.call("load_scores", board_id, scope, limit))
		var json := JSON.new()
		if text.strip_edges() == "" or json.parse(text) != OK: return {"state": "offline", "rows": []}
		var raw: Variant = json.data
		if typeof(raw) == TYPE_DICTIONARY:
			var said := str(raw.get("state", ""))
			if said == "offline" or said == "signed_out": return {"state": said, "rows": []}
			raw = raw.get("rows", [])
		if typeof(raw) != TYPE_ARRAY: return {"state": "offline", "rows": []}
		return Boards.result(raw, limit, float(Boards.scale_of(board_id)))
