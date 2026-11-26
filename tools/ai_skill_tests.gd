extends SceneTree
## Stage 3 match core (docs/GAME_INTERFACE_UPDATE.md): AI skill per player, split from your own
## timing help (gameplay.ai_skill_per_player), the Rec / Rated court rules
## (scripts/open_play/court_mode.gd, Settings session overrides) and the touch stamp fix.
## Parent run, switch off (the defaults): ai_level_for and assist_level equal ai_difficulty for
## every actor at difficulty 0 / 1 / 2, stamina penalty as today, lineup levels ignored; the
## overrides and CourtMode on Settings alone; the touch fix off. It then starts itself again
## with the switch pinned on (and two bench level pins) for the split checks.
## Loads scenes/game.tscn (doubles) with the human seat human; never writes user:// files
## (play log under a test root, removed; settings.cfg checked unchanged).
## Run: godot --headless --path . --fixed-fps 60 -s tools/ai_skill_tests.gd -- --mobile-runtime --pin-settings

const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const CourtMode = preload("res://scripts/open_play/court_mode.gd")
const Tuning = preload("res://scripts/gameplay_tuning.gd")
const TEST_ROOT := "user://swarm_test/s3-match-core/"
const CHILD_ARG := "--ai-skill-child"

const LINEUP := {"format": 1, "actors": {
	1: {"id": "dex", "name": "Dex", "look": "bruiser", "style": 1, "level": 2},
	2: {"id": "mila", "name": "Mila", "look": "ace", "style": 2, "level": 0},
	3: {"id": "rio", "name": "Rio", "look": "speedster", "style": 3, "level": 1}}}

var _fails := 0
var _checks := 0
var _child := false
var _game: Node
var _cfg_md5 := ""
var _cfg_mtime := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print(("PASS  " if cond else "FAIL  ") + ("[child] " if _child else "") + label)

func _initialize() -> void:
	_child = OS.get_cmdline_user_args().has(CHILD_ARG)
	var profile = load("res://scripts/player_profile.gd")
	if profile != null and "root" in profile: profile.root = TEST_ROOT
	process_frame.connect(_run, CONNECT_ONE_SHOT)

func _settings() -> Node: return root.get_node("Settings")

static func _cfg_path() -> String: return ProjectSettings.globalize_path("user://settings.cfg")
func _cfg_state() -> Array:
	var p := _cfg_path()
	if not FileAccess.file_exists(p): return [0, ""]
	return [int(FileAccess.get_modified_time(p)), FileAccess.get_md5(p)]

func _wait(n: int) -> void:
	for i in n: await process_frame

func _load_game(lineup: Variant) -> void:
	set_meta("local_doubles", true)
	if lineup != null: set_meta("open_play_lineup", (lineup as Dictionary).duplicate(true))
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child(_game)
	current_scene = _game
	await _wait(3)

func _free_game() -> void:
	if is_instance_valid(_game):
		root.remove_child(_game)
		_game.free()
	_game = null
	if has_meta("local_doubles"): remove_meta("local_doubles")
	if has_meta("open_play_lineup"): remove_meta("open_play_lineup")
	await _wait(2)

func _run() -> void:
	var st := _cfg_state()
	_cfg_mtime = st[0]; _cfg_md5 = st[1]
	_check(RuntimePolicy.pin_settings, "run with --pin-settings")
	if _child: await _child_run()
	else: await _parent_run()
	var after := _cfg_state()
	_check(after[0] == _cfg_mtime and after[1] == _cfg_md5, "user://settings.cfg unchanged (mtime and md5)")
	_cleanup()
	print("ai_skill_tests%s: %d checks, %d failed" % [" [child]" if _child else "", _checks, _fails])
	quit(1 if _fails > 0 else 0)

# ------------------------------------------------------------------ switch off (parent)
func _parent_run() -> void:
	_override_checks()
	await _load_game(null)
	var g = _game
	_check(not g.ai_skill_split(), "split off by default")
	var s := _settings()
	for d in [0, 1, 2]:
		s.set_session_override("gameplay.difficulty", d)
		var ok_level := true
		var ok_brain := true
		var ok_stamina := true
		for actor in g.get_players():
			if g.ai_level_for(actor) != d: ok_level = false
			if actor.is_ai and actor.ai_brain.ai_difficulty != d: ok_brain = false
			if not is_equal_approx(actor.stamina.penalty_scale, float(Tuning.STAMINA_PENALTY_SCALE[d])): ok_stamina = false
		_check(g.ai_difficulty == d, "difficulty %d: ai_difficulty %d" % [d, g.ai_difficulty])
		_check(ok_level, "difficulty %d: ai_level_for == ai_difficulty for every actor" % d)
		_check(g.assist_level() == d, "difficulty %d: assist_level == ai_difficulty (%d)" % [d, g.assist_level()])
		_check(ok_brain, "difficulty %d: every AI brain at ai_difficulty" % d)
		_check(ok_stamina, "difficulty %d: every penalty_scale = STAMINA_PENALTY_SCALE[%d] (human included)" % [d, d])
		# gameplay.assist_level is not read with the switch off.
		s.set_session_override("gameplay.assist_level", 3)
		_check(g.assist_level() == d, "difficulty %d: assist_level ignores gameplay.assist_level=3 with the switch off" % d)
		s.clear_session_override("gameplay.assist_level")
	s.clear_session_override("gameplay.difficulty")
	_check(not g.get_players()[0].is_ai, "human seat is human (stamina checks cover it)")
	_check((g.get_node_or_null("MatchStats") != null) == ResourceLoader.exists("res://scripts/progress/match_stats.gd"), "no MatchStats node without scripts/progress/match_stats.gd" if not ResourceLoader.exists("res://scripts/progress/match_stats.gd") else "MatchStats node present")
	_check(not g.rated_match and g.hud._rated_tag.visible == false, "no lineup: not rated, tag hidden")
	_touch_checks(g, false)
	await _free_game()
	# A lineup with levels and the split off: levels are carried but every AI plays ai_difficulty.
	await _load_game(LINEUP)
	g = _game
	_check(g.open_play_active and g.lineup.actors[1].level == 2, "lineup with levels accepted (split off)")
	var same := true
	for actor_id in [1, 2, 3]:
		var a = g.get_player_by_actor_id(actor_id)
		if a.ai_brain.ai_difficulty != g.ai_difficulty or g.ai_level_for(a) != g.ai_difficulty: same = false
	_check(same, "split off: lineup levels ignored, every AI at ai_difficulty %d" % g.ai_difficulty)
	_invalid_lineup_checks(g)
	# Rated lineup: the court applies its pins (the split among them); leaving the match clears them.
	var rated: Dictionary = LINEUP.duplicate(true)
	rated["rated"] = true
	_check(g.apply_lineup(rated), "rated lineup applied")
	_check(g.rated_match and CourtMode.rated_active(), "rated_match on, every Rated pin in effect")
	_check(g.ai_skill_split(), "the Rated court turns the split on (session override)")
	_check(g.hud._rated_tag.visible, "RATED tag shown for a rated lineup")
	_check(g.get_player_by_actor_id(1).ai_brain.ai_difficulty == 2 and g.get_player_by_actor_id(2).ai_brain.ai_difficulty == 0 and g.get_player_by_actor_id(3).ai_brain.ai_difficulty == 1, "rated: lineup levels land in the brains (2 / 0 / 1)")
	_check(g.assist_level() == 1, "rated: assist_level is the court's Normal (1), got %d" % g.assist_level())
	_check(g.get_player_by_actor_id(0).stamina.penalty_scale == float(Tuning.STAMINA_PENALTY_SCALE[1]), "rated: your stamina penalty follows assist_level")
	var rec: Dictionary = LINEUP.duplicate(true)
	rec["rated"] = false
	_check(g.apply_lineup(rec) and not g.rated_match and not CourtMode.rated_active() and not g.ai_skill_split(), "a Rec lineup clears the court's pins")
	_check(not g.hud._rated_tag.visible, "RATED tag hidden again for Rec")
	g.apply_lineup(rated)
	await _free_game()
	var any := false
	for key in CourtMode.RATED_PINS:
		if s.has_session_override(key): any = true
	_check(not any, "game exit clears every Rated pin")
	_check(not CourtMode.rated_active(), "rated_active() false after exit")
	_child_run_process()

## Settings session overrides and CourtMode on Settings alone.
func _override_checks() -> void:
	var s := _settings()
	var before: Dictionary = {}
	for key in CourtMode.RATED_PINS: before[key] = s.get_value(key)
	var changed: Array = []
	var cb := func(k: String, v: Variant) -> void: changed.append([k, v])
	s.settings_changed.connect(cb)
	_check(not CourtMode.rated_active(), "no court pins at start")
	CourtMode.apply(true)
	var all := true
	for key in CourtMode.RATED_PINS:
		var v: Variant = s.get_value(key)
		var want: Variant = CourtMode.RATED_PINS[key]
		if typeof(v) != typeof(want) or v != want or not s.has_session_override(key) or s.session_override(key) != want: all = false; print("    ", key, " = ", v)
	_check(all, "CourtMode.apply(true): get_value returns every pin (%d keys)" % CourtMode.RATED_PINS.size())
	_check(CourtMode.rated_active(), "rated_active() true")
	var emitted := 0
	for c in changed:
		if CourtMode.RATED_PINS.has(c[0]) and c[1] == CourtMode.RATED_PINS[c[0]]: emitted += 1
	_check(emitted == CourtMode.RATED_PINS.size(), "settings_changed emitted once per pin with the value in effect (%d)" % emitted)
	changed.clear()
	CourtMode.apply(true)
	_check(changed.is_empty(), "applying the same pins again emits nothing")
	var in_cfg := false
	for key in CourtMode.RATED_PINS:
		var parts: PackedStringArray = key.split(".", true, 1)
		if s._config.has_section_key(parts[0], parts[1]) and s._config.get_value(parts[0], parts[1]) == CourtMode.RATED_PINS[key] and before[key] != CourtMode.RATED_PINS[key]: in_cfg = true
	_check(not in_cfg, "no pin written into the in-memory config (never reaches settings.cfg)")
	CourtMode.clear()
	var restored := true
	for key in CourtMode.RATED_PINS:
		if s.has_session_override(key) or typeof(s.get_value(key)) != typeof(before[key]) or s.get_value(key) != before[key]: restored = false
	_check(restored, "CourtMode.clear(): every key back to its value before")
	_check(not CourtMode.rated_active(), "rated_active() false after clear")
	# INT_CHOICES are sanitised in an override too; clear_session_overrides clears everything.
	s.set_session_override("gameplay.assist_level", 9)
	_check(s.get_value("gameplay.assist_level") == 0, "override gameplay.assist_level=9 reads 0")
	s.set_session_override("gameplay.assist_level", 3)
	_check(s.get_value("gameplay.assist_level") == 3, "override gameplay.assist_level=3 reads 3")
	s.set_session_override("gameplay.aim_speed", 2)
	s.clear_session_overrides()
	_check(not s.has_session_override("gameplay.assist_level") and not s.has_session_override("gameplay.aim_speed") and s.session_override("gameplay.aim_speed") == null, "clear_session_overrides() removes them all")
	_check(s.get_value("gameplay.assist_level") == 0, "gameplay.assist_level defaults to 0")
	s.settings_changed.disconnect(cb)

func _invalid_lineup_checks(g) -> void:
	var bads: Array = []
	for bad_level in [3, -1, "1", 1.5, true]:
		var l: Dictionary = LINEUP.duplicate(true)
		l.actors[2]["level"] = bad_level
		bads.append([l, "level %s" % var_to_str(bad_level)])
	for bad_rated in ["yes", 1, 0.0]:
		var l2: Dictionary = LINEUP.duplicate(true)
		l2["rated"] = bad_rated
		bads.append([l2, "rated %s" % var_to_str(bad_rated)])
	for pair in bads:
		_check(not g._valid_lineup(pair[0]) and not g.apply_lineup(pair[0]), "lineup with %s refused" % pair[1])
	_check(not g.rated_match and not CourtMode.rated_active(), "a refused lineup leaves the court as it was")

## Touch fix on point_ending: off = last contact unchanged; on = the toucher (TOUCH).
func _touch_checks(g, expect_on: bool) -> void:
	var ca = g.contact_authority
	_check(ca._touch_stamp_fix == expect_on, "touch_stamp_fix read at setup: %s" % str(expect_on))
	var pe = g.point_ending
	var hitter = g.get_player_by_actor_id(1)
	var toucher = g.get_player_by_actor_id(2)
	var was: bool = ca._touch_stamp_fix
	pe.record_contact(1, hitter.team_id, 0.4, "DRIVE", 12.0, false)
	var shots: int = pe.shots
	ca._touch_stamp_fix = false
	ca.record_touch(toucher)
	_check(int(pe._last.actor) == 1 and pe.shots == shots, "switch off: a touch leaves the last contact (actor 1, %d shots)" % shots)
	ca._touch_stamp_fix = true
	ca.record_touch(toucher)
	_check(int(pe._last.actor) == 2 and str(pe._last.tactic) == "TOUCH" and int(pe._last.team) == toucher.team_id, "switch on: the toucher (actor 2) is the last contact")
	ca._touch_stamp_fix = was
	pe.reset()

func _child_run_process() -> void:
	var out: Array = []
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60", "-s", "tools/ai_skill_tests.gd", "--",
		"--mobile-runtime", "--pin-settings", "--set=gameplay.ai_skill_per_player=true", "--set=gameplay.touch_stamp_fix=true",
		"--set=gameplay.ai_level_1=2", "--set=gameplay.ai_level_3=1", CHILD_ARG]
	var code: int = OS.execute(OS.get_executable_path(), args, out, true)
	for line in "".join(out).split("\n"):
		if line.contains("[child]") or line.contains("SCRIPT ERROR"): print("  " + line.strip_edges())
	_check(code == 0, "split-on child run passed (exit %d)" % code)

# ------------------------------------------------------------------ switch on (child)
func _child_run() -> void:
	var s := _settings()
	await _load_game(null)
	var g = _game
	_check(g.ai_skill_split(), "split on from the pin")
	_touch_checks(g, true)
	var p = func(id): return g.get_player_by_actor_id(id)
	_check(p.call(1).ai_brain.ai_difficulty == 2 and p.call(3).ai_brain.ai_difficulty == 1 and p.call(2).ai_brain.ai_difficulty == g.ai_difficulty, "bench pins: actor 1 at 2, actor 3 at 1, actor 2 at ai_difficulty")
	_check(g.ai_level_for(p.call(1)) == 2 and g.ai_level_for(p.call(3)) == 1, "ai_level_for reads the brain's own level")
	_check(is_equal_approx(p.call(1).stamina.penalty_scale, float(Tuning.STAMINA_PENALTY_SCALE[2])) and is_equal_approx(p.call(3).stamina.penalty_scale, float(Tuning.STAMINA_PENALTY_SCALE[1])), "AI stamina penalty follows its own level")
	_check(g.assist_level() == g.ai_difficulty, "assist_level 0 follows ai_difficulty")
	for a in [1, 2, 3]:
		s.set_session_override("gameplay.assist_level", a)
		_check(g.assist_level() == a - 1, "gameplay.assist_level=%d -> assist_level %d" % [a, a - 1])
		_check(is_equal_approx(p.call(0).stamina.penalty_scale, float(Tuning.STAMINA_PENALTY_SCALE[a - 1])), "your stamina penalty follows assist_level %d" % (a - 1))
	s.set_session_override("gameplay.difficulty", 2)
	_check(g.assist_level() == 2, "assist_level 3 stays Tight (2) when difficulty changes")
	_check(p.call(2).ai_brain.ai_difficulty == 2 and p.call(1).ai_brain.ai_difficulty == 2 and p.call(3).ai_brain.ai_difficulty == 1, "difficulty 2: unpinned AI follows, pinned keep 2 / 1")
	s.set_session_override("gameplay.assist_level", 0)
	_check(g.assist_level() == 2, "assist_level 0 follows the new difficulty (2)")
	s.clear_session_overrides()
	await _free_game()
	# Open play: the lineup's levels, kept when the difficulty changes.
	await _load_game(LINEUP)
	g = _game
	p = func(id): return g.get_player_by_actor_id(id)
	_check(p.call(1).ai_brain.ai_difficulty == 2 and p.call(2).ai_brain.ai_difficulty == 0 and p.call(3).ai_brain.ai_difficulty == 1, "open play: lineup levels land in the brains (2 / 0 / 1), bench pins ignored")
	s.set_session_override("gameplay.difficulty", 1)
	_check(g.ai_difficulty == 1 and p.call(1).ai_brain.ai_difficulty == 2 and p.call(2).ai_brain.ai_difficulty == 0 and p.call(3).ai_brain.ai_difficulty == 1, "a difficulty change does not overwrite the regulars' levels")
	var no_level: Dictionary = LINEUP.duplicate(true)
	no_level.actors[3].erase("level")
	no_level.actors[1]["level"] = 0
	_check(g.apply_lineup(no_level), "lineup with a missing level accepted")
	_check(p.call(1).ai_brain.ai_difficulty == 0 and p.call(3).ai_brain.ai_difficulty == g.ai_difficulty, "new lineup's levels land; a missing level = ai_difficulty")
	s.clear_session_overrides()
	await _free_game()

func _cleanup() -> void:
	var dir := ProjectSettings.globalize_path(TEST_ROOT)
	if DirAccess.dir_exists_absolute(dir): OS.move_to_trash(dir)
