extends SceneTree
## Headless Shot trial check (s4-trials-locks). Loads the match with the tree meta "shot_trial"
## {"key": "ROLL_DINK", "mode": "trial"} (a DINK-drill shot): the ShotTrial node starts the drill
## without the practice picker, the coach card sits inside the viewport and safe area at 720x1280
## and 375x667 (Leave >= 44 pt, text >= 14 pt), the forced style reaches your stroke's motion
## context, the landed count rises with your landed ROLL DINKS (ball signals), the fifth records
## trial_passed once and shows the NEW SHOT pop-up, Leave returns to the title with
## "return_to_shot". Then Watch at 1/4 speed: the demo swings your seat with the forced style,
## the slow motion is released on pause, asked again on resume and released on exit. Then a
## private game's MATCH COMPLETE shows a fake small reward as a toast (only for this game's
## outcome frame). Profile writes go to user://swarm_test/s4-trials-locks/ (removed after).
## Run: godot --headless --path . --fixed-fps 60 -s tools/shot_trial_test.gd -- --mobile-runtime

const PlayerProfile = preload("res://scripts/player_profile.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const ActorIdentity = preload("res://scripts/contact_actor_identity.gd")
const ProgressService = preload("res://scripts/progress/progress_service.gd")
const ShotBook = preload("res://scripts/progress/shot_book.gd")
const TEST_ROOT := "user://swarm_test/s4-trials-locks/"
const PHONE_PT_WIDTH := 375.0
const KEY := "ROLL_DINK"

var _game: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _fails := 0
var _checks := 0
var _frames := 0
var _human_styles: Array = []

class Driver extends Node:
	var bench
	func _process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	PlayerProfile.root = TEST_ROOT
	_wipe()
	ProgressService.clear_last()
	set_meta("shot_trial", {"key": KEY, "mode": "trial", "speed": 1.0})
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new()
	d.bench = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _wipe() -> void:
	_remove_dir(TEST_ROOT.trim_suffix("/"))
	DirAccess.remove_absolute("user://swarm_test")   # only if empty

func _remove_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	for f in d.get_files(): d.remove(f)
	for sub in d.get_directories(): _remove_dir(path.path_join(sub))
	DirAccess.remove_absolute(path)

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _pc() -> Node: return root.get_node("PauseController")
var _reward_children: = 0
func _reward_nodes(panel: Node) -> int:
	var n: = 0
	for child in panel.get_children():
		if str(child.name).begins_with("RewardToasts") or child.get_script() == preload("res://scripts/ui/reward_popup.gd"): n += 1
	return n
func _menu_has(menu: Node, text: String) -> bool:
	for b in menu.find_children("*", "Button", true, false):
		if (b as Button).text == text: return true
	return false
func _ts() -> Node: return root.get_node("TimeScale")
func _trial() -> Node: return _game.get_node_or_null("ShotTrial") if is_instance_valid(_game) else null
func _human_id() -> int: return ActorIdentity.actor_id(_game.player_left)

func _layout_check(tag: String, trial: Node) -> void:
	var view: Rect2 = trial.get_viewport().get_visible_rect()
	var safe: Rect2 = Layout.safe_rect(trial.get_viewport())
	var pt: float = PHONE_PT_WIDTH / view.size.x
	var coach: Rect2 = trial.coach_rect()
	_check(coach.size.x > 0 and view.grow(0.5).encloses(coach), "%s coach inside viewport %s (coach %s)" % [tag, view.size, coach])
	_check(safe.grow(0.5).encloses(coach), "%s coach inside safe area %s" % [tag, safe])
	var b: Button = trial._leave
	var r: Rect2 = b.get_global_rect()
	_check(b.is_visible_in_tree() and safe.grow(0.5).encloses(r), "%s Leave inside safe area (%s)" % [tag, r])
	_check(r.size.y * pt >= 44.0 and r.size.x * pt >= 44.0, "%s Leave touch target %.1f x %.1f pt" % [tag, r.size.x * pt, r.size.y * pt])
	var font: Font = b.get_theme_font("font")
	var fsize: int = b.get_theme_font_size("font_size")
	var box: StyleBox = b.get_theme_stylebox("normal")
	_check(font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x <= r.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) + 0.5, "%s Leave caption fits" % tag)
	_check(fsize * pt >= 14.0, "%s Leave text %.1f pt" % [tag, fsize * pt])
	for label in [trial._heading, trial._count, trial._hint]:
		if not label.is_visible_in_tree(): continue
		var ls: int = label.get_theme_font_size("font_size")
		_check(ls * pt >= 14.0, "%s %s text %.1f pt" % [tag, label.name, ls * pt])
		_check(coach.grow(0.5).encloses(label.get_global_rect()), "%s %s inside the coach card" % [tag, label.name])
	var controls = _game.mobile_controls
	if controls != null and controls.enabled:
		for key in ["stick_zone", "hit_zone"]:
			var zone: Rect2 = controls.get(key)
			_check(zone.size.x > 0 and not coach.intersects(zone), "%s coach clear of %s" % [tag, key])
	var hud = _game.hud
	for pair in [["board", hud.get("_board")], ["toolbar", hud.get("_toolbar")]]:
		var c = pair[1]
		if c is Control and c.is_visible_in_tree():
			_check(not coach.intersects(c.get_global_rect().grow(-0.5)), "%s coach clear of the %s" % [tag, pair[0]])
	print("  %s coach %s" % [tag, coach])

## One of your ROLL DINKS: your paddle hit (with the shot profile the game sets), then landed
## (the other team touches it) or not (it bounces on your own side).
func _fake_shot(land: bool) -> void:
	var ball = _game.ball
	ball.set_meta("shot_profile", {"style": KEY, "tactic": "DINK", "shot_type": "DINK"})
	ball.actor_hit_paddle.emit(_human_id(), 0, 0)
	if land: ball.actor_hit_paddle.emit(ActorIdentity.actor_id(_game.player_right), 1, 1)
	else: ball.bounced.emit(Vector3(0.5, 0.0, 1.0))

func _on_paddle(actor: int, _team: int, _side: int) -> void:
	if not is_instance_valid(_game) or actor != _human_id(): return
	var p = _game.ball.get_meta("shot_profile", {})
	_human_styles.append(str(p.get("style", "")) if p is Dictionary else "")

func _tick(delta: float) -> void:
	_t += delta
	_frames += 1
	if current_scene != null and current_scene != _game and current_scene.scene_file_path == "res://scenes/game.tscn": _game = current_scene
	if current_scene != _game and is_instance_valid(_game) and _game.is_inside_tree() and current_scene == null: current_scene = _game
	if _wait > 0: _wait -= delta; return
	var trial = _trial()
	match _step:
		0:
			if _t < 1.5: return
			root.size = Vector2i(720, 1280); _wait = 0.3; _step = 1
		1:
			_check(trial != null, "ShotTrial node exists")
			if trial == null: _end(); return
			_check(not has_meta("shot_trial"), "the shot_trial meta is consumed")
			_check(trial.mode == "trial" and trial.key == KEY and trial.started, "trial mode for %s started" % KEY)
			var pl = _game.practice_launcher
			_check(pl.is_active and pl.drill_mode == "DINK" and not pl.demo_enabled, "the DINK drill runs (%s, demo %s)" % [pl.drill_mode, pl.demo_enabled])
			_check(not _game.practice_panel._picker_open and not _game.practice_panel.visible, "no practice picker")
			_game.practice_panel.open_practice()
			_check(not _game.practice_panel._picker_open, "the picker does not open during a trial")
			_check(not bool(_game.doubles_mode), "a trial is singles")
			_check(trial.forced_style() == KEY, "forced_style is %s" % KEY)
			var hc = _game.player_left.posture.human_contact
			_check(hc.lock_options(_game) == {"force_style": KEY}, "your stroke options carry force_style")
			var def = PostureLibrary.instance().get_def(13)
			var ctx: Dictionary = hc._capture_motion_context({"def": def, "point": _game.player_left.global_position + Vector3(0.4, 0.4, -0.6), "time": 0.3}, _game.ball)
			_check(str(ctx.get("style", "")) == KEY, "your stroke's motion context plays %s ('%s')" % [KEY, ctx.get("style", "")])
			_check(trial._count.text == trial.WORDS.count_trial % [5, "ROLL DINKS", 0, 5], "counter reads '%s'" % trial._count.text)
			_layout_check("portrait 720x1280", trial)
			root.size = Vector2i(375, 667); _wait = 0.3; _step = 2
		2:
			_layout_check("portrait 375x667", trial)
			root.size = Vector2i(720, 1280); _wait = 0.2; _step = 3
		3:
			_fake_shot(false)
			_check(trial.landed == 0 and trial.used == 1, "a ROLL DINK on your own side is used, not landed")
			_fake_shot(true)
			_check(trial.landed == 1, "a landed ROLL DINK counts (landed %d)" % trial.landed)
			_check(trial._count.text.ends_with("1 of 5"), "counter: '%s'" % trial._count.text)
			for i in 3: _fake_shot(true)
			_check(trial.landed == 4 and trial.record_count == 0 and not trial.passed, "four landed: not passed yet")
			_fake_shot(true)
			_check(trial.passed and trial.record_count == 1, "the fifth passes the trial and records once")
			var shots: Dictionary = PlayerProfile.get_progress().get("shots", {})
			var st: Dictionary = shots.get(KEY, {})
			_check(bool(st.get("unlocked", false)) and str(st.get("by", "")) == "trial", "the book has %s unlocked by trial: %s" % [KEY, st])
			var big := false
			for r in trial.last_rewards: if str(r.get("kind", "")) == "shot" and str(r.get("id", "")) == KEY and bool(r.get("big", false)): big = true
			_check(big, "the new shot reward is big: %s" % [trial.last_rewards])
			_wait = 0.2; _step = 4
		4:
			var pop = trial._layer.get_node_or_null("RewardPopup")
			_check(pop != null and pop.is_visible_in_tree(), "the NEW SHOT pop-up shows")
			_check(paused and trial.popups_open, "the drill holds while the pop-up shows")
			_fake_shot(true)
			_check(trial.record_count == 1, "more landed shots record nothing more")
			if pop != null: pop._on_close()
			_wait = 0.3; _step = 5
		5:
			_check(not paused and not trial.popups_open, "closing the pop-up resumes the drill")
			_check(trial._count.text == trial.WORDS.passed % "ROLL DINK", "card says passed: '%s'" % trial._count.text)
			trial._leave.pressed.emit(); _wait = 0.6; _step = 6
		6:
			_check(current_scene != null and current_scene.scene_file_path == "res://scenes/title.tscn", "Leave returns to the title")
			_check(str(get_meta("return_to_shot", "")) == KEY, "Leave sets return_to_shot = %s" % KEY)
			_check(not paused, "the title is not paused")
			if has_meta("return_to_shot"): remove_meta("return_to_shot")
			_human_styles.clear()
			set_meta("shot_trial", {"key": KEY, "mode": "watch", "speed": 0.25})
			change_scene_to_file("res://scenes/game.tscn")
			_t = 0.0; _step = 7
		7:
			if _t < 0.4 or trial == null or not trial.started: return
			_check(trial.mode == "watch" and is_equal_approx(trial.speed, 0.25), "watch at 1/4 speed")
			_check(_game.practice_launcher.demo_enabled and _game.practice_launcher.drill_mode == "DINK", "the DINK exchange demo plays your seat")
			_check(_ts()._slowmo_sources.has("shot_demo") and is_equal_approx(Engine.time_scale, 0.25), "slow motion 0.25 on (%.2f)" % Engine.time_scale)
			_game.ball.actor_hit_paddle.connect(_on_paddle)
			_frames = 0; _step = 8
		8:
			if _human_styles.is_empty() and _frames < 6000: return
			_check(not _human_styles.is_empty(), "the demo swung your seat (%d frames)" % _frames)
			_check(not _human_styles.is_empty() and _human_styles[0] == KEY, "the demo's stroke plays %s: %s" % [KEY, _human_styles])
			_check(_game.contact_authority.unresolved_continuation.is_empty(), "the drill's feed is accepted by the contact referee (no stalled replay)")
			_pc().open(); _wait = 0.2; _step = 9
		9:
			_check(paused and not _ts()._slowmo_sources.has("shot_demo"), "pause releases the slow motion")
			_check(is_equal_approx(Engine.time_scale, 1.0), "paused at normal time scale (%.2f)" % Engine.time_scale)
			_check(_pc()._menu != null and not _menu_has(_pc()._menu, "Practice drills"), "the pause menu has no Practice drills button during a trial")
			_pc().close(); _wait = 0.05; _step = 10
		10:
			_check(not paused and _ts()._slowmo_sources.has("shot_demo") and is_equal_approx(Engine.time_scale, 0.25), "resume asks for 0.25 again (%.2f)" % Engine.time_scale)
			_pc().return_to_title(); _wait = 0.5; _step = 11
		11:
			_check(current_scene != null and current_scene.scene_file_path == "res://scenes/title.tscn", "Main menu returns to the title")
			_check(not _ts()._slowmo_sources.has("shot_demo") and is_equal_approx(Engine.time_scale, 1.0), "leaving releases the slow motion (%.2f)" % Engine.time_scale)
			_check(str(get_meta("return_to_shot", "")) == KEY, "the pause menu's Main menu also sets return_to_shot")
			if has_meta("return_to_shot"): remove_meta("return_to_shot")
			change_scene_to_file("res://scenes/game.tscn")
			_t = 0.0; _step = 12
		12:
			if _t < 1.5: return
			_check(trial == null, "a match without the meta has no ShotTrial")
			var panel = _game.practice_panel
			# A result whose outcome is not this game's: no rewards.
			ProgressService.last_frame = -7
			ProgressService.last_outcome = {"rewards": [{"kind": "first_win", "id": "first_win", "big": false, "title": "First win", "line": "+50 XP", "tier": 0}]}
			_game.match_winner = 0
			panel._on_match_finished(0, [11, 3])
			_game.match_over = true
			_wait = 0.2; _step = 13
		13:
			var panel = _game.practice_panel
			_check(panel._shown_result and panel.visible, "MATCH COMPLETE shows")
			_check(panel.shown_rewards.is_empty() and panel.get_node_or_null("RewardToasts") == null, "another game's outcome shows no reward")
			_game.match_over = false; _wait = 0.1; _step = 14
		14:
			var panel = _game.practice_panel
			panel._on_match_finished(0, [11, 3])
			ProgressService.last_frame = panel._finish_frame
			_game.match_over = true
			_wait = 0.2; _step = 15
		15:
			var panel = _game.practice_panel
			var toast = panel.get_node_or_null("RewardToasts")
			_check(panel._shown_result and panel.shown_rewards.size() == 1, "this game's small reward is taken (%d)" % panel.shown_rewards.size())
			_check(toast != null and toast.layer > panel.layer, "it shows as a toast above MATCH COMPLETE (layer %s)" % (toast.layer if toast != null else -1))
			_check(toast != null and str(toast.current().get("title", "")) == "First win", "the toast shows 'First win'")
			_check(panel._first_button != null and panel._first_button.text == "Rematch", "private games keep the Rematch panel")
			_check(panel.reward_shows == 1, "rewards queued once (%d)" % panel.reward_shows)
			_reward_children = _reward_nodes(panel)
			_pc().open(); _wait = 0.2; _step = 16
		16:
			var panel = _game.practice_panel
			_check(paused and not panel.visible, "pausing at MATCH COMPLETE hides it")
			_check(_pc()._menu != null and _menu_has(_pc()._menu, "Practice drills"), "outside a trial the pause menu keeps Practice drills")
			_pc().close(); _wait = 0.2; _step = 17
		17:
			var panel = _game.practice_panel
			_check(panel._shown_result and panel.visible, "MATCH COMPLETE shows again after resume")
			_check(panel.reward_shows == 1, "resume does not show the rewards again (%d)" % panel.reward_shows)
			_check(_reward_nodes(panel) == _reward_children, "no extra toast or pop-up nodes (%d -> %d)" % [_reward_children, _reward_nodes(panel)])
			panel.open_practice(); _wait = 0.1; _step = 18
		18:
			var panel = _game.practice_panel
			panel.close_picker(); _pc().close(); _wait = 0.2; _step = 19
		19:
			var panel = _game.practice_panel
			_check(panel._shown_result and panel.visible, "MATCH COMPLETE shows again after the drills picker")
			_check(panel.reward_shows == 1, "the picker round trip does not show the rewards again (%d)" % panel.reward_shows)
			_end()

func _end() -> void:
	ProgressService.clear_last()
	_wipe()
	PlayerProfile.root = "user://"
	print("SHOT TRIAL  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
