extends SceneTree
## Locks file sharing to beta builds (Stage 3 "Saving first"). Reads export_presets.cfg as text:
## - the "iPhone" preset (App Store) shares no files (Files app and iTunes sharing both false);
## - the "iPhone Beta" preset has the beta custom feature;
## - every preset uses the same bundle id.
## Prints (does not check) each preset's entitlements/game_center value: turning it on is part of
## the Game Center hand-off.
## Run: godot --headless --path . -s tools/export_presets_test.gd   (exit 1 on failure)

const PATH := "res://export_presets.cfg"

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

## {preset name: {key: value}} with the [preset.N] and [preset.N.options] keys merged; values
## keep their text with the quotes taken off.
func _presets(text: String) -> Dictionary:
	var by_index := {}
	var current := ""
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("[") and line.ends_with("]"):
			var section := line.trim_prefix("[").trim_suffix("]")
			current = section.get_slice(".", 1) if section.begins_with("preset.") else ""
			if current != "" and not by_index.has(current): by_index[current] = {}
			continue
		if current == "" or not line.contains("="): continue
		var key := line.get_slice("=", 0).strip_edges()
		var value := line.substr(line.find("=") + 1).strip_edges().trim_prefix("\"").trim_suffix("\"")
		by_index[current][key] = value
	var out := {}
	for i in by_index:
		out[str(by_index[i].get("name", "preset %s" % i))] = by_index[i]
	return out

func _initialize() -> void:
	var text := FileAccess.get_file_as_string(PATH)
	_check(not text.is_empty(), "export_presets.cfg readable")
	var presets := _presets(text)
	_check(presets.has("iPhone") and presets.has("iPhone Beta"), "presets iPhone and iPhone Beta exist (%s)" % [presets.keys()])
	if presets.has("iPhone"):
		var store: Dictionary = presets["iPhone"]
		_check(store.get("user_data/accessible_from_files_app", "") == "false", "iPhone: not in the Files app (%s)" % store.get("user_data/accessible_from_files_app", "missing"))
		_check(store.get("user_data/accessible_from_itunes_sharing", "") == "false", "iPhone: no iTunes file sharing (%s)" % store.get("user_data/accessible_from_itunes_sharing", "missing"))
		_check(not str(store.get("custom_features", "")).split(",").has("beta"), "iPhone: no beta feature")
	if presets.has("iPhone Beta"):
		var beta: Dictionary = presets["iPhone Beta"]
		var features: PackedStringArray = str(beta.get("custom_features", "")).split(",")
		var trimmed: Array = []
		for f in features: trimmed.append(f.strip_edges())
		_check(trimmed.has("beta"), "iPhone Beta: custom feature beta (%s)" % beta.get("custom_features", ""))
		print("INFO  iPhone Beta shares files: files_app=%s itunes=%s" % [beta.get("user_data/accessible_from_files_app", "?"), beta.get("user_data/accessible_from_itunes_sharing", "?")])
	var ids := {}
	for name in presets:
		var id := str(presets[name].get("application/bundle_identifier", ""))
		if id != "": ids[id] = true
		print("INFO  %s: entitlements/game_center=%s" % [name, presets[name].get("entitlements/game_center", "unset")])
	_check(ids.size() == 1, "one bundle id across presets (%s)" % [ids.keys()])
	print("%d/%d checks passed" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)
