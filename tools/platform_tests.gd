extends SceneTree
## Stage 5 platform interfaces: share sheet, App Store rating prompt, purchases (off).
## Works only under user://swarm_test/platform_tests/ (never the real profile) and removes it at the end.
## Run: godot --headless --path . -s tools/platform_tests.gd   (exit 1 on any failure)

const ShareSheet = preload("res://scripts/platform/share_sheet.gd")
const RatingPrompt = preload("res://scripts/platform/rating_prompt.gd")
const Store = preload("res://scripts/platform/store.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const SaveStore = preload("res://scripts/save/save_store.gd")
const TEST_PARENT := "user://swarm_test/"
const TEST_ROOT := "user://swarm_test/platform_tests/"
const DAY := 86400
const STORE_PATH := "res://scripts/platform/store.gd"

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	_remove_tree(TEST_ROOT.trim_suffix("/"))
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	_share_tests()
	_rating_tests()
	_store_tests()
	_scan_tests()
	ShareSheet.clear_standin()
	RatingPrompt.clear_standin()
	Store.clear_test_backend()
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

## A fresh profile.json; first_played < 0 leaves the founder record out.
func _fresh_profile(first_played: int) -> void:
	var founder := {} if first_played < 0 else {"first_played": first_played, "first_build": 1}
	DirAccess.make_dir_recursive_absolute(TEST_ROOT)
	SaveStore.write(PlayerProfile.profile_json_path(), {"profile": {}, "founder": founder, "progress": {}}, PlayerProfile.FORMAT_VERSION)
	PlayerProfile.drop_cache()

class FakeSharePartial extends RefCounted:
	func is_available() -> bool: return true      # no share_file

class FakeShareFull extends RefCounted:
	var calls: Array = []
	func is_available() -> bool: return true
	func share_file(path: String, mime: String, text: String) -> bool:
		calls.append([path, mime, text])
		return true

class FakeReviewEmpty extends RefCounted:
	pass

class FakeReview extends RefCounted:
	var calls := 0
	func request_review() -> void: calls += 1

class FakeStore extends RefCounted:
	var buys := 0
	var restores := 0
	func products() -> String: return JSON.stringify([{"id": "court_pass", "title": "Court pass", "display_price": "1"}])
	func buy(_id: String) -> bool:
		buys += 1
		return true
	func restore() -> bool:
		restores += 1
		return true

# --- share sheet ----------------------------------------------------------------------------

func _share_tests() -> void:
	var src := TEST_ROOT + "result_card.png"
	_write_text(src, "not really a png")

	ShareSheet.clear_standin()
	_check(ShareSheet.backend().kind() == "none", "share: headless tool run on any root -> none backend")
	_check(not ShareSheet.available(), "share: none -> available() false")
	_check(not ShareSheet.share_image(src, "My PUPR"), "share: none -> share_image false")
	_check(not ShareSheet.share_file(src, "image/png", "x"), "share: none -> share_file false")
	_check(ShareSheet.last_request().get("ok", true) == false and ShareSheet.last_request().get("kind", "") == "none", "share: none -> request recorded as not ok")

	var out := TEST_ROOT + "shared_out/"
	ShareSheet.use_standin(out)
	var b: RefCounted = ShareSheet.backend()
	_check(b.kind() == "standin" and ShareSheet.available(), "share: stand-in -> available")
	_check(ShareSheet.share_image(src, "My PUPR"), "share: stand-in share_image -> true")
	_check(FileAccess.file_exists(out + "result_card.png") and FileAccess.get_file_as_string(out + "result_card.png") == "not really a png", "share: stand-in copied the file")
	var last := ShareSheet.last_request()
	_check(last.path == src and last.mime == "image/png" and last.text == "My PUPR" and last.ok == true and last.kind == "standin", "share: last_request records path, mime, text, ok, kind")
	_check(b.requests.size() == 1 and b.requests[0].dest == out + "result_card.png", "share: stand-in kept the request")
	_check(not ShareSheet.share_file(TEST_ROOT + "missing.png", "image/png", ""), "share: a missing file -> false")
	_check(b.requests.size() == 1, "share: a missing file never reaches the backend")

	ShareSheet.use_plugin_for_test(FakeSharePartial.new())
	_check(ShareSheet.backend().kind() == "ios_plugin", "share: fake plugin -> kind ios_plugin")
	_check(not ShareSheet.available(), "share: plugin missing share_file -> not available")
	_check(not ShareSheet.share_image(src, ""), "share: plugin missing share_file -> share false")
	ShareSheet.use_plugin_for_test(RefCounted.new())
	_check(not ShareSheet.available(), "share: plugin with no methods -> not available")

	var full := FakeShareFull.new()
	ShareSheet.use_plugin_for_test(full)
	_check(ShareSheet.available() and ShareSheet.share_file(src, "application/json", "rally"), "share: full fake plugin -> shares")
	var sent_path := str(full.calls[0][0]) if full.calls.size() == 1 else ""
	_check(sent_path.is_absolute_path() and not sent_path.begins_with("user://") and sent_path == ProjectSettings.globalize_path(src), "share: plugin gets the absolute (globalized) path")
	_check(full.calls.size() == 1 and full.calls[0][1] == "application/json" and full.calls[0][2] == "rally", "share: plugin gets mime and text")
	ShareSheet.clear_standin()
	_check(ShareSheet.last_request().is_empty(), "share: clear_standin forgets the last request")

# --- rating prompt --------------------------------------------------------------------------

func _rating_tests() -> void:
	var now := int(Time.get_unix_time_from_system())
	var old := now - 10 * DAY
	var open := {"mode": "open_play", "now_unix": now}
	var sb: RefCounted = RatingPrompt.use_standin()

	_fresh_profile(old)
	_check(RatingPrompt.would_ask(false, open) == "loss", "rating: a loss -> loss")
	_check(RatingPrompt.would_ask(false, {"mode": "open_play", "now_unix": now, "badge": true, "level_up": true}) == "loss", "rating: a loss with a badge and a level-up -> still loss")
	_check(not RatingPrompt.consider(false, open) and sb.requests == 0, "rating: consider after a loss does not ask")
	_check(PlayerProfile.get_value(RatingPrompt.SAVE_KEY) == null, "rating: nothing saved after a refused ask")
	for m: String in ["lesson", "trial", "practice", "match", ""]:
		_check(RatingPrompt.would_ask(true, {"mode": m, "now_unix": now}) == "mode", "rating: mode '%s' -> mode" % m)
	_check(RatingPrompt.would_ask(true, {"now_unix": now}) == "mode", "rating: no mode -> mode")
	_check(RatingPrompt.would_ask(true, {"mode": "tournament", "now_unix": now}) == "", "rating: a tournament win -> asks")

	_fresh_profile(now)
	_check(RatingPrompt.would_ask(true, open) == "first_session", "rating: founder from this process -> first_session")
	_fresh_profile(-1)
	_check(RatingPrompt.would_ask(true, open) == "first_session", "rating: no founder record -> first_session")
	_check(not RatingPrompt.consider(true, open) and sb.requests == 0, "rating: first session does not ask")

	_fresh_profile(old)
	_check(RatingPrompt.consider(true, open) and sb.requests == 1, "rating: an open play win, old founder -> asks once")
	var saved: Variant = PlayerProfile.get_value(RatingPrompt.SAVE_KEY)
	_check(saved is Dictionary and int(saved.get("version", 0)) == 1 and saved.get("asked") == [now], "rating: ask saved as {version 1, asked [now]}")
	PlayerProfile.drop_cache()
	_check(RatingPrompt.asked_times() == [now], "rating: the ask survives a reload of profile.json")
	_check(RatingPrompt.would_ask(true, {"mode": "open_play", "now_unix": now + 119 * DAY}) == "cooldown", "rating: 119 days later -> cooldown")
	_check(not RatingPrompt.consider(true, {"mode": "open_play", "now_unix": now + 119 * DAY}) and sb.requests == 1, "rating: cooldown does not ask")
	_check(RatingPrompt.would_ask(true, {"mode": "open_play", "now_unix": now + 121 * DAY}) == "", "rating: 121 days later -> asks")

	# Three asks 121 days apart, then the fourth inside the same 365 days is refused.
	_check(RatingPrompt.consider(true, {"mode": "open_play", "now_unix": now + 121 * DAY}), "rating: second ask at +121 d")
	_check(RatingPrompt.consider(true, {"mode": "open_play", "now_unix": now + 242 * DAY}), "rating: third ask at +242 d")
	_check(RatingPrompt.asked_times().size() == 3 and sb.requests == 3, "rating: three asks saved")
	_check(RatingPrompt.would_ask(true, {"mode": "open_play", "now_unix": now + 363 * DAY}) == "cooldown", "rating: a fourth within 365 days (last 121 d ago) -> cooldown")
	_check(RatingPrompt.would_ask(true, {"mode": "open_play", "now_unix": now + 366 * DAY}) == "", "rating: once the first ask is a year old -> asks")

	# No backend: every rule passes but nothing asks and nothing is saved.
	_fresh_profile(old)
	RatingPrompt.use_none()
	_check(RatingPrompt.would_ask(true, open) == "no_backend", "rating: none backend -> no_backend")
	_check(not RatingPrompt.consider(true, open), "rating: none backend -> consider false")
	_check(PlayerProfile.get_value(RatingPrompt.SAVE_KEY) == null, "rating: no ask saved without a backend")
	RatingPrompt.use_plugin_for_test(FakeReviewEmpty.new())
	_check(RatingPrompt.would_ask(true, open) == "no_backend" and not RatingPrompt.consider(true, open), "rating: plugin missing request_review -> no_backend")
	_check(PlayerProfile.get_value(RatingPrompt.SAVE_KEY) == null, "rating: no ask saved for a plugin that cannot ask")
	var fr := FakeReview.new()
	RatingPrompt.use_plugin_for_test(fr)
	_check(RatingPrompt.consider(true, open) and fr.calls == 1, "rating: fake plugin -> request_review called once")
	_check(RatingPrompt.asked_times() == [now], "rating: plugin ask saved")
	RatingPrompt.clear_standin()
	_check(RatingPrompt.backend().kind() == "none", "rating: no PixelReview singleton here -> none")

# --- store ----------------------------------------------------------------------------------

func _store_tests() -> void:
	Store.clear_test_backend()
	_check(not Store.PURCHASES_ON, "store: PURCHASES_ON is false")
	_check(Store.PRODUCT_IDS.is_empty(), "store: no product ids")
	_check(Store.backend().kind() == "none", "store: no PixelStore singleton here -> none")
	_check(not Store.is_open() and Store.status() == "store_closed", "store: closed by default")
	_check(Store.products().is_empty(), "store: products empty")
	_check(Store.buy("court_pass") == {"ok": false, "reason": "store_closed"}, "store: buy refuses with store_closed (none)")
	_check(Store.restore() == {"ok": false, "reason": "store_closed"}, "store: restore refuses with store_closed (none)")
	_check(not Store.owns("court_pass"), "store: owns nothing")
	var fake := FakeStore.new()
	Store.use_backend_for_test(fake)
	_check(Store.backend().kind() == "ios_plugin" and Store.backend().available(), "store: fake plugin installed and would sell")
	_check(not Store.is_open() and Store.status() == "store_closed", "store: still closed with a selling plugin")
	_check(Store.products().is_empty(), "store: products empty with a selling plugin")
	_check(Store.buy("court_pass") == {"ok": false, "reason": "store_closed"}, "store: buy refuses with store_closed (fake plugin)")
	_check(Store.buy("") == {"ok": false, "reason": "store_closed"}, "store: buy of an unknown id refuses")
	_check(Store.restore() == {"ok": false, "reason": "store_closed"}, "store: restore refuses (fake plugin)")
	_check(fake.buys == 0 and fake.restores == 0, "store: the plugin's buy and restore counters stay 0")
	Store.clear_test_backend()

# --- source scans ---------------------------------------------------------------------------

func _files_under(dir: String, exts: Array, out: Array) -> void:
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with("."): continue
		_files_under(dir.path_join(d), exts, out)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in exts: out.append(dir.path_join(f))

func _scan_tests() -> void:
	var code: Array = []
	_files_under("res://scripts", ["gd"], code)
	_files_under("res://data", ["gd", "json", "tres", "cfg", "txt", "csv"], code)
	var buy_calls: Array = []
	var store_users: Array = []
	for path: String in code:
		if path == STORE_PATH: continue
		var text := FileAccess.get_file_as_string(path)
		if text.contains(".buy(") or text.contains("Store.buy"): buy_calls.append(path)
		if text.contains("platform/store.gd"): store_users.append(path)
	_check(code.size() > 50, "scan: read %d files under scripts/ and data/" % code.size())
	_check(buy_calls.is_empty(), "scan: no call to Store.buy / .buy( outside store.gd %s" % [buy_calls])
	_check(store_users.is_empty(), "scan: nothing in the game loads store.gd %s" % [store_users])

	var marks := RegEx.create_from_string("\\$[0-9]|₱|€|£|\\bUSD\\b|\\bPHP\\b|(?i)\\bprice")
	var literal := RegEx.create_from_string("\"(?:[^\"\\\\\\n]|\\\\.)*\"|'(?:[^'\\\\\\n]|\\\\.)*'")
	var hits: Array = []
	var ui: Array = []
	_files_under("res://scripts/ui", ["gd"], ui)
	for path: String in ui:
		for m in literal.search_all(FileAccess.get_file_as_string(path)):
			if marks.search(m.get_string()) != null: hits.append("%s: %s" % [path, m.get_string()])
	var data: Array = []
	_files_under("res://data", ["json", "tres", "cfg", "txt", "csv"], data)
	for path: String in data:
		var found := marks.search(FileAccess.get_file_as_string(path))
		if found != null: hits.append("%s: %s" % [path, found.get_string()])
	_check(ui.size() > 5 and not data.is_empty(), "scan: read %d ui scripts and %d data files" % [ui.size(), data.size()])
	_check(hits.is_empty(), "scan: no currency marks or 'price' in ui strings or data %s" % [hits.slice(0, 5)])
	# The scanner itself catches each mark.
	var caught := 0
	for s: String in ["\"$4.99\"", "\"₱99\"", "\"€1\"", "\"£2\"", "\"10 USD\"", "\"50 PHP\"", "\"Price\"", "\"the price\""]:
		if marks.search(s) != null: caught += 1
	_check(caught == 8 and marks.search("\"$name\"") == null and marks.search("\"prices_are\"") != null, "scan: the pattern catches every mark and spares '$name'")
