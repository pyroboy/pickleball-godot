extends SceneTree
## The Locker model (scripts/progress/locker.gd; docs/GAME_INTERFACE_UPDATE.md Screens row 11,
## rule 10): items open by Level, equip refuses locked ids, equip saves through the profile and
## mirrors character and paddle to Settings, apply_to_settings writes only when needed,
## new_looks / mark_seen, the first-launch starter look (set_starter: open from Level 1, equipped,
## never a new look, VERSION still 1), and the colours are never a team colour nor the ball's neon.
## Writes only under user://swarm_test/s4-locker/ (PlayerProfile.root), removed after; Settings
## is pinned, so user://settings.cfg is never written.
## Run: godot --headless --path . -s tools/locker_tests.gd -- --pin-settings

const PlayerProfile := preload("res://scripts/player_profile.gd")
const Locker := preload("res://scripts/progress/locker.gd")
const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const RuntimePolicy := preload("res://scripts/runtime_policy.gd")
const TEST_ROOT := "user://swarm_test/s4-locker/"
const BALL_NEON := Color("d2ee2c")
const MIN_GAP := 0.15        # RGB distance a colour keeps from a team colour or the ball

var _fails := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _settings() -> Node: return root.get_node_or_null("Settings")


func _rm_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for f in dir.get_files(): dir.remove(f)
	for sub in dir.get_directories(): _rm_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)


func _gap(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func _ids(arr: Array) -> Array:
	return arr.map(func(it: Dictionary) -> String: return it.id)


func _run() -> void:
	var cfg := ProjectSettings.globalize_path("user://settings.cfg")
	var cfg_time := FileAccess.get_modified_time(cfg) if FileAccess.file_exists(cfg) else -1
	_check(RuntimePolicy.pin_settings, "run with --pin-settings (Settings never saves)")
	var settings := _settings()
	_check(settings != null, "Settings autoload present")
	var real_root := PlayerProfile.root
	_rm_tree(TEST_ROOT)
	DirAccess.make_dir_recursive_absolute(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	# Start from today's behaviour in Settings (in memory only: pinned).
	var keep_look: Variant = settings.get_value("video.player_profile", "")
	var keep_paddle: Variant = settings.get_value("video.paddle", "")
	settings.set_value("video.player_profile", "")
	settings.set_value("video.paddle", "")

	# Fresh state.
	_check(Locker.state().hash() == Locker.fresh().hash(), "nothing saved: the fresh state %s" % Locker.state())
	_check(Locker.colour() == UiTheme.BLUE, "nothing equipped: colour() is UiTheme.BLUE")
	_check(Locker.SLOTS == ["character", "paddle", "colour"], "three slots")

	# Every item the game has is in the Locker, and Level-1 choices.
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Locker.CARDS_META))
	var looks: Array = (meta.profiles as Dictionary).keys()
	looks.sort()
	var locker_looks: Array = (Locker.OPENS_AT.character as Dictionary).keys()
	locker_looks.sort()
	_check(looks == locker_looks and looks.size() == 7, "the seven looks of cards_meta.json %s" % [locker_looks])
	var designs: Array = Locker.paddle_designs().keys()
	designs.sort()
	var locker_paddles: Array = (Locker.OPENS_AT.paddle as Dictionary).keys()
	locker_paddles.sort()
	_check(designs == locker_paddles, "the six paddles of data/paddles.json %s" % [locker_paddles])
	_check(Locker.COLOURS.size() == 6 and (Locker.OPENS_AT.colour as Dictionary).size() == 6, "six colours")
	for slot in Locker.SLOTS:
		var all := Locker.items(slot, 99)
		var at1 := Locker.items(slot, 1).filter(func(it: Dictionary) -> bool: return it.open)
		_check(all.size() == (7 if slot == "character" else 6), "%s: %d items" % [slot, all.size()])
		_check(at1.size() == 2, "%s: two open at Level 1 %s" % [slot, _ids(at1)])
		var top := 0
		for it in all: top = maxi(top, it.opens_at)
		_check(top >= 10 and top <= 12, "%s: the last opens at Level %d (about 12)" % [slot, top])
		var at5 := Locker.items(slot, 5)
		var ok := true
		for it in at5: ok = ok and it.open == (it.opens_at <= 5) and not str(it.name).is_empty()
		_check(ok, "%s: open exactly when Level >= opens_at, each with a name" % slot)
	_check(Locker.item_name("character", "ace") == "Ace" and Locker.item_name("paddle", "walnut") == "Walnut",
		"names from the game's data (Ace, Walnut)")

	# Equip refuses locked and unknown ids, writes nothing.
	_check(not Locker.equip("character", "bruiser", 1), "equip refuses a locked look (Bruiser at Level 1)")
	_check(not Locker.equip("paddle", "ember_edge", 10), "equip refuses a locked paddle (Ember edge at Level 10)")
	_check(not Locker.equip("character", "nobody", 99) and not Locker.equip("hat", "ace", 99) and not Locker.equip("colour", "", 99),
		"equip refuses an unknown id, an unknown slot and an empty id")
	_check(PlayerProfile.get_value(Locker.KEY, null) == null, "refused equips saved nothing")
	_check(str(settings.get_value("video.player_profile", "")) == "" and str(settings.get_value("video.paddle", "")) == "",
		"refused equips mirrored nothing to Settings")

	# Equip saves through the profile (profile.json) and mirrors to Settings.
	_check(Locker.equip("character", "rookie", 1), "equip Rookie at Level 1")
	_check(Locker.equip("paddle", "walnut", 2), "equip Walnut at Level 2")
	_check(Locker.equip("colour", "violet", 1), "equip Violet at Level 1")
	_check(FileAccess.file_exists(PlayerProfile.profile_json_path()), "profile.json written under the test root")
	PlayerProfile.drop_cache()
	var saved: Variant = PlayerProfile.get_value(Locker.KEY, {})
	_check(saved is Dictionary and saved.character == "rookie" and saved.paddle == "walnut" and saved.colour == "violet"
		and int(saved.version) == 1 and int(saved.seen_level) == 1, "saved state after a reload: %s" % [saved])
	var env: Variant = JSON.parse_string(FileAccess.get_file_as_string(PlayerProfile.profile_json_path()))
	_check(env is Dictionary and env.has("checksum"), "saved in the save store envelope (checksum)")
	_check(str(settings.get_value("video.player_profile", "")) == "rookie", "character mirrored to video.player_profile")
	_check(str(settings.get_value("video.paddle", "")) == "walnut", "paddle mirrored to video.paddle")
	_check(Locker.colour() == Color("b48cff"), "colour() is the equipped Violet")
	var rookie_items := Locker.items("character", 1)
	_check(rookie_items.filter(func(it: Dictionary) -> bool: return it.equipped).map(func(it: Dictionary) -> String: return it.id) == ["rookie"],
		"items() marks only Rookie equipped")

	# Mirror writes only when the value differs; apply_to_settings only when needed.
	var writes := [0]
	var count := func(_k: String, _v: Variant) -> void: writes[0] += 1
	settings.settings_changed.connect(count)
	Locker.equip("character", "rookie", 1)
	_check(writes[0] == 0, "equipping what is on writes no setting (%d writes)" % writes[0])
	Locker.apply_to_settings()
	_check(writes[0] == 0, "apply_to_settings with matching values writes nothing (%d writes)" % writes[0])
	settings.set_value("video.player_profile", "")      # a settings reset
	writes[0] = 0
	Locker.apply_to_settings()
	_check(writes[0] == 1 and str(settings.get_value("video.player_profile", "")) == "rookie",
		"apply_to_settings re-mirrors only the changed one (%d writes)" % writes[0])
	# Nothing equipped: apply writes nothing.
	PlayerProfile.set_value(Locker.KEY, Locker.fresh())
	settings.set_value("video.player_profile", "")
	settings.set_value("video.paddle", "")
	writes[0] = 0
	Locker.apply_to_settings()
	_check(writes[0] == 0 and str(settings.get_value("video.player_profile", "")) == "", "nothing equipped: apply_to_settings writes nothing")
	settings.settings_changed.disconnect(count)

	# A bad saved id falls back to nothing equipped.
	PlayerProfile.set_value(Locker.KEY, {"version": 1, "character": "ghost", "paddle": 3, "colour": "neon", "seen_level": 0})
	var st := Locker.state()
	_check(st.character == "" and st.paddle == "" and st.colour == "" and st.seen_level == 1, "bad saved values read as nothing equipped %s" % st)

	# New looks and mark_seen.
	PlayerProfile.set_value(Locker.KEY, Locker.fresh())
	_check(Locker.new_looks(1).is_empty(), "Level 1: nothing new (the Level-1 items are the start)")
	var new3 := Locker.new_looks(3)
	_check(_ids(new3) == ["speedster", "walnut"], "Level 3: Speedster and Walnut are new %s" % [_ids(new3)])
	Locker.mark_seen(3)
	_check(Locker.new_looks(3).is_empty() and int(Locker.state().seen_level) == 3, "mark_seen(3) clears them")
	_check(_ids(Locker.new_looks(5)) == ["sunset_fade", "rose"], "Level 5 after seeing 3: Sunset fade and Rose %s" % [_ids(Locker.new_looks(5))])
	var stamp := FileAccess.get_modified_time(PlayerProfile.profile_json_path())
	var before := FileAccess.get_file_as_string(PlayerProfile.profile_json_path())
	Locker.mark_seen(2)
	_check(int(Locker.state().seen_level) == 3 and FileAccess.get_file_as_string(PlayerProfile.profile_json_path()) == before,
		"mark_seen lower never goes back and writes nothing (stamp %d)" % stamp)
	var next := Locker.next_openings(1)
	_check(next.size() == 3 and next[0].opens_at == 2 and next[1].opens_at == 3, "next three openings from Level 1 in Level order %s" % [next.map(func(n): return "%s@%d" % [n.id, n.opens_at])])
	_check(Locker.next_openings(12).is_empty(), "Level 12: everything open")

	# Colours: never a team colour nor the ball's neon, and distinct from each other.
	# Loaded at run time: pixel_card_rig.gd names the Settings autoload (no preload in a tool script).
	var team: Array = (load("res://scripts/graphics/pixel_card_rig.gd") as GDScript).ACCENT_DISPLAY.duplicate()
	team.append_array([UiTheme.TEAM_BLUE, UiTheme.TEAM_RED])
	var ids: Array = []
	for c in Locker.COLOURS:
		ids.append(c.id)
		var col: Color = c.color
		var near := 9.0
		for t: Color in team: near = minf(near, _gap(col, t))
		_check(near >= MIN_GAP, "colour %s keeps %.2f from every team colour" % [c.id, near])
		_check(_gap(col, BALL_NEON) >= MIN_GAP, "colour %s keeps %.2f from the ball's neon" % [c.id, _gap(col, BALL_NEON)])
		for d in Locker.COLOURS:
			if d.id != c.id: _check(_gap(col, d.color) >= 0.12, "colours %s and %s differ (%.2f)" % [c.id, d.id, _gap(col, d.color)])
	_check(ids == (Locker.OPENS_AT.colour as Dictionary).keys(), "every colour has a Level")
	_check(Locker.colour_of(Locker.DEFAULT_COLOUR) == UiTheme.BLUE, "the start colour is UiTheme.BLUE")

	# Starter (Stage 5 Name and look): open from Level 1, equipped and mirrored; the others still
	# open by Level; it is never a "new look"; an older save without the key reads "".
	PlayerProfile.set_value(Locker.KEY, Locker.fresh())
	_check(Locker.starter() == "" and str(Locker.state().starter) == "", "no starter saved yet")
	_check(not Locker.set_starter("nobody") and not Locker.set_starter("") and Locker.starter() == "", "set_starter refuses an unknown or empty look")
	_check(not Locker.is_open("character", "bruiser", 1), "Bruiser locked at Level 1 before")
	_check(Locker.set_starter("bruiser"), "set_starter Bruiser")
	PlayerProfile.drop_cache()
	var sst := Locker.state()
	_check(sst.starter == "bruiser" and sst.character == "bruiser" and int(sst.version) == Locker.VERSION and Locker.VERSION == 1, "starter saved and equipped, VERSION still 1: %s" % [sst])
	_check(Locker.is_open("character", "bruiser", 1), "the starter is open at Level 1")
	var at1_open := Locker.items("character", 1).filter(func(it: Dictionary) -> bool: return it.open).map(func(it: Dictionary) -> String: return it.id)
	_check(at1_open.has("bruiser") and at1_open.size() == 3, "Level 1: the two free looks plus the starter %s" % [at1_open])
	_check(Locker.items("character", 1).filter(func(it: Dictionary) -> bool: return it.equipped).map(func(it: Dictionary) -> String: return it.id) == ["bruiser"], "items() marks the starter equipped")
	_check(str(settings.get_value("video.player_profile", "")) == "bruiser", "starter mirrored to video.player_profile")
	_check(not Locker.is_open("character", "veteran", 1) and not Locker.is_open("paddle", "ember_edge", 1), "the other looks still open by Level")
	_check(not _ids(Locker.new_looks(12)).has("bruiser"), "the starter is never a new look")
	_check(not _ids(Locker.next_openings(1, 20)).has("bruiser"), "the starter is not in what the next Levels open")
	_check(Locker.equip("character", "rookie", 1) and Locker.equip("character", "bruiser", 1), "the starter can be equipped again at Level 1")
	var old_save := Locker.fresh()
	old_save.erase("starter")
	PlayerProfile.set_value(Locker.KEY, old_save)
	_check(Locker.starter() == "" and not Locker.is_open("character", "bruiser", 1), "an older save without 'starter' reads none")
	PlayerProfile.set_value(Locker.KEY, {"version": 1, "character": "", "paddle": "", "colour": "", "seen_level": 1, "starter": "nobody"})
	_check(Locker.starter() == "", "an unknown starter reads none")

	# Looks only: the model names nothing that changes play.
	var src := FileAccess.get_file_as_string("res://scripts/progress/locker.gd")
	var stray: Array = []
	for word in ["gameplay.", "strength", "power_scale", "reach", "speed_scale", "func _process", "print("]:
		if src.contains(word): stray.append(word)
	_check(stray.is_empty(), "locker.gd reads no gameplay keys, no _process, no print %s" % [stray])

	settings.set_value("video.player_profile", keep_look)
	settings.set_value("video.paddle", keep_paddle)
	_rm_tree(TEST_ROOT)
	PlayerProfile.root = real_root
	PlayerProfile.drop_cache()
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test root removed")
	var cfg_after := FileAccess.get_modified_time(cfg) if FileAccess.file_exists(cfg) else -1
	_check(cfg_after == cfg_time, "user://settings.cfg untouched (%d)" % cfg_after)
	print("LOCKER  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
