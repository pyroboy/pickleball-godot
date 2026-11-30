extends SceneTree
## Phone pose saves survive schema changes: a save from an older build (fields added or removed
## since), a shot-style pose (ids 30-89) and a damaged file must never block the next save.
## Works only under user://pose_store_tests/ and removes it at the end.
## Run: godot --headless --path . -s tools/pose_store_upgrade_tests.gd   (exit 1 on any failure)
## Optional real phone files: PHONE_POSES=<mobile_pose_overrides_v1.json> PHONE_SERVES=<mobile_serve_pose_overrides_v1.json>

const Store = preload("res://scripts/mobile_pose_store.gd")
var ServeStore   # loaded at run time: its dependencies need the PerfMonitor autoload
const DIR := "user://pose_store_tests/"
const PATH := "user://pose_store_tests/upgrade.json"
const SERVE_PATH := "user://pose_store_tests/upgrade_serves.json"

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	_clean()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Store.set_test_path(PATH)
	ServeStore = load("res://scripts/mobile_serve_pose_store.gd")
	_old_schema()
	_style_pose_round_trip()
	_damaged_file()
	_phone_file(OS.get_environment("PHONE_POSES"))
	_phone_serves(OS.get_environment("PHONE_SERVES"))
	Store.set_test_path("")
	ServeStore.set_test_path("")
	_clean()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _pose(id: int) -> Resource:
	return Store._export_packaged_default(id, false)

func _write(text: String) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE); f.store_string(text); f.close()

func _backups() -> int:
	var n := 0
	for f in DirAccess.get_files_at(DIR):
		if ".old-" in f: n += 1
	return n

# A save written before the style / zone_behind fields existed, with a field since removed.
func _old_schema() -> void:
	var fields: Dictionary = Store._encode_fields(_pose(1))
	_check(not fields.is_empty(), "packaged Forward encodes")
	for f in fields.keys():
		if String(f).begins_with("style_") or f == "zone_behind": fields.erase(f)
	fields["finger_curl_deg"] = 12.0
	fields["stance_width"] = 0.61
	_write(JSON.stringify({"version": 1, "postures": {"1": fields}, "base_poses": {}}))
	var loaded := Store._read_document()
	_check(loaded.error == OK, "old-schema save reads (was: whole file rejected)")
	if loaded.error != OK: return
	var saved: Dictionary = loaded.document.postures.get("1", {})
	_check(is_equal_approx(float(saved.get("stance_width", 0.0)), 0.61), "the user's own value is kept")
	_check(not saved.has("finger_curl_deg"), "a removed field is dropped")
	_check(saved.has("style_kind"), "a new field is filled from the packaged pose")
	_check(_backups() == 1, "the old file is kept as a backup")
	var again := Store._read_document()
	_check(again.error == OK and _backups() == 1, "the upgraded file reads cleanly (no second backup)")
	var def: Resource = _pose(1)
	Store._apply_fields(def, saved)
	def.crouch_amount = 0.33
	_check(Store.save(def) == OK, "saving after the upgrade works")

# Saving a shot-style pose (id 68) must leave a file the next start can read.
func _style_pose_round_trip() -> void:
	var def: Resource = _pose(68)
	_check(def != null, "packaged style pose 68 loads")
	if def == null: return
	_check(Store.save(def) == OK, "style pose 68 saves")
	var loaded := Store._read_document()
	_check(loaded.error == OK and loaded.document.postures.has("68"), "the file with pose 68 reads back")

# A file cut off mid-write (or any unreadable JSON) is backed up; saving starts fresh.
func _damaged_file() -> void:
	var before := _backups()
	_write("{\"version\": 1, \"postures\": {\"0\": ")
	_check(Store.save(_pose(0)) == OK, "saving over a damaged file works")
	_check(_backups() == before + 1, "the damaged file is kept as a backup")
	var loaded := Store._read_document()
	_check(loaded.error == OK and loaded.document.postures.has("0"), "the new save is there")

func _phone_file(source: String) -> void:
	if source == "": return
	_check(DirAccess.copy_absolute(source, ProjectSettings.globalize_path(PATH)) == OK, "phone pose file copied")
	var raw = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var loaded := Store._read_document()
	_check(loaded.error == OK, "the phone's own pose file reads")
	if loaded.error != OK: return
	_check(loaded.document.postures.size() == raw.postures.size(), "every phone pose kept (%d of %d)" % [loaded.document.postures.size(), raw.postures.size()])
	_check(loaded.document.get("approved_imports", {}).size() == raw.get("approved_imports", {}).size(), "every release-import receipt kept")
	var changed := 0
	for id in raw.postures:
		for f in raw.postures[id]:
			if f in Store._fields(false) and JSON.stringify(raw.postures[id][f]) != JSON.stringify(loaded.document.postures[id].get(f)): changed += 1
	_check(changed == 0, "no saved phone value changed (%d differ)" % changed)
	var def: Resource = _pose(3)
	Store._apply_fields(def, loaded.document.postures.get("3", {}))
	_check(Store.save(def) == OK, "the phone can save again")

func _phone_serves(source: String) -> void:
	if source == "": return
	ServeStore.set_test_path(SERVE_PATH)
	_check(DirAccess.copy_absolute(source, ProjectSettings.globalize_path(SERVE_PATH)) == OK, "phone serve file copied")
	var raw = JSON.parse_string(FileAccess.get_file_as_string(SERVE_PATH))
	var loaded: Dictionary = ServeStore._read_document()
	_check(loaded.error == OK, "the phone's own serve file reads")
	if loaded.error == OK:
		_check(loaded.document.serves.size() == raw.serves.size(), "every phone serve kept")

func _clean() -> void:
	var d := ProjectSettings.globalize_path(DIR)
	if not DirAccess.dir_exists_absolute(d): return
	for f in DirAccess.get_files_at(d): DirAccess.remove_absolute(d.path_join(f))
	DirAccess.remove_absolute(d)
