extends SceneTree
## Headless V2 Home lobby check (scripts/ui/hero_home.gd, setting interface.v2_home pinned on for
## the session). Loads scenes/title.tscn with the profile in user://v2_test/hero_home/ (removed
## after) at 375 x 667 pt (720x1280) and 390 x 844 pt (720x1558):
## - the menu column is hidden and the hero lobby shows: Profile card, Settings, court label,
##   Locker, Practice, Court Board, goal line, PLAY;
## - every button inside the safe area, at least 44 x 44 pt; goal and court text at least 14 pt;
##   PLAY spans the width and sits under the goal line; rails do not overlap the hero or the dock;
## - the court scene is behind it with the hero player and its card rig, standing (head 1.4-1.9 m,
##   feet on the court); it runs while Home is
##   on top and stops (live off) while another screen is open, and runs again after Back;
## - one tap each: Profile opens You, Locker opens the Locker, Settings opens Settings, Court
##   Board opens the board; Practice opens its sheet, and Shot Book there opens You; Back
##   (_on_close) returns to Home each time, with the overlay cleared;
## - loading disables every hero button and a failed load enables them again;
## - hero acts (hero_acts.gd, first size): look_cam turns the head to the camera; cross_arms puts
##   both hands across the chest; hand_hip puts the free hand on its hip; arm lengths stay as drawn;
##   dribble bounces the ball from near the court up to the hand; paddle_toss lifts the paddle
##   well above the hand; the schedule picks acts by itself again after force("");
## - Play chooser (play_chooser.gd): a fresh profile's PLAY starts the first game, else the chooser;
##   the chooser's buttons are inside the safe area and at least 44 pt, its text at least 14 pt;
##   Casual says +40 Level XP and that PUPR does not move, AI Rated says placement game 1 of 5;
##   Casual is marked Last played by default; Back returns Home; Court Board and Cup open from it
##   and the board's Back returns to the chooser; AI Rated draws the lineup and shows the matchup
##   while the court loads, and Back on the loaded matchup returns to the chooser (last size);
## - goal_text: a fresh profile says the first game is one tap away; a played one names a next
##   step.
## Run: godot --headless --path . --fixed-fps 60 -s tools/hero_home_test.gd -- --mobile-runtime

const PlayerProfile = preload("res://scripts/player_profile.gd")
## Loaded at run time: a parse-time preload compiles the court scripts before the Settings
## autoload exists and caches them broken (court_branding then fails in this test only).
var HeroHome: GDScript
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const TITLE := "res://scenes/title.tscn"
const TEST_ROOT := "user://v2_test/hero_home/"
const SIZES := [Vector2i(720, 1280), Vector2i(720, 1558)]

var _title: Node
var _fails := 0
var _checks := 0

func _initialize() -> void:
	_remove_dir(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	var settings: Node = root.get_node_or_null("Settings")
	if settings != null:
		settings.set_session_override("interface.v2_home", true)
		settings.set_session_override("interface.court_home", false)
	_run.call_deferred()

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _run() -> void:
	HeroHome = load("res://scripts/ui/hero_home.gd")
	for size in SIZES:
		root.size = size
		_title = (load(TITLE) as PackedScene).instantiate()
		root.add_child(_title)
		current_scene = _title
		await _frames(12)
		_clear_overlay()   # the first-launch question on a fresh profile
		await _frames(4)
		_layout_checks(size)
		if size == SIZES[0]: await _act_checks()
		await _route_checks(size)
		await _chooser_checks(size, size == SIZES[-1])
		_title.queue_free()
		await _frames(2)
	_check(HeroHome.goal_text({"games": 0}) == HeroHome.WORDS.goal_first, "goal: fresh profile -> first game")
	var played: String = HeroHome.goal_text({"games": 3, "level": 1, "xp": 20, "xp_needed": 100})
	_check(not played.is_empty() and played != HeroHome.WORDS.goal_first, "goal: played profile names a next step (%s)" % played)
	var PC = load("res://scripts/ui/home_profile_card.gd")
	_check(PC.rating_text({"rated_games": 0, "placement_left": 5, "unrated": true}) == "Unrated", "card: no rated game -> Unrated")
	_check(PC.rating_text({"rated_games": 2, "placement_left": 3, "unrated": true}) == "Placement 2 of 5", "card: two placements done -> Placement 2 of 5")
	_check(PC.rating_text({"rated_games": 7, "placement_left": 0, "unrated": false, "rating_text": "3.18"}) == "AI PUPR 3.18", "card: placed -> AI PUPR 3.18")
	var gv: Dictionary = HeroHome.goal_view({"games": 3, "level": 1, "xp": 20, "xp_needed": 100})
	_check(absf(float(gv.xp) - 0.2) < 0.001 and not str(gv.sub).is_empty(), "goal: XP share and sub line (%s)" % gv.sub)
	_remove_dir(TEST_ROOT)
	print("HERO HOME  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _clear_overlay() -> void:
	var o = _title.get("_overlay")
	if is_instance_valid(o): _title._close_overlay()

func _hero() -> Control:
	return _title.get_node_or_null("HeroHome") as Control

func _layout_checks(size: Vector2i) -> void:
	var tag := "%dx%d" % [size.x, size.y]
	var hero := _hero()
	_check(hero != null, tag + ": hero lobby present")
	if hero == null: return
	_check(not (_title.get("_panel") as Control).visible, tag + ": menu column hidden")
	var pt := float(size.x) / 375.0      # pixels per point on a 375 pt wide phone
	var safe := Layout.safe_rect(_title.get_viewport())
	for b: Button in hero.buttons():
		if not b.is_visible_in_tree(): continue
		var r := b.get_global_rect()
		_check(safe.grow(1.0).encloses(r), "%s: %s inside the safe area" % [tag, b.name])
		_check(r.size.y / pt >= 44.0 and r.size.x / pt >= 44.0, "%s: %s at least 44 pt (%.0f x %.0f)" % [tag, b.name, r.size.x / pt, r.size.y / pt])
	var ver: Label = hero.get_node("Version")
	_check(ver.visible and ver.text == HeroHome.version_text() and ver.text.contains(str(preload("res://scripts/build_info.gd").BUILD)), tag + ": version and build shown (%s)" % ver.text)
	_check(safe.encloses(ver.get_global_rect()), tag + ": version line inside the safe area")
	for n in ["Goal", "GoalSub", "Court", "Version"]:
		var l: Label = hero.get_node(n)
		_check(float(l.get_theme_font_size("font_size")) / pt >= 14.0, "%s: %s text at least 14 pt" % [tag, n])
	var pcard: Button = hero.get("top_bar")
	_check(pcard.name == "ProfileCard", tag + ": V2 Profile card top left")
	var portrait: Control = pcard.get_node_or_null("Portrait")
	_check(portrait != null and portrait.size.x >= 44.0 * pt and absf(portrait.size.x - portrait.size.y) < 1.0, tag + ": square portrait at least 44 pt")
	var rig_look := ""
	if hero.get("court").rig() != null: rig_look = str(hero.get("court").rig().get_meta("sprite_profile", ""))
	_check(rig_look == "" or pcard.get("look") == rig_look, "%s: portrait is the hero's look (%s / %s)" % [tag, pcard.get("look"), rig_look])
	for n in ["Name", "Level", "Rating"]:
		var l: Label = pcard.get_node(n)
		_check(pcard.get_global_rect().grow(1.0).encloses(l.get_global_rect()) and float(l.get_theme_font_size("font_size")) / pt >= 14.0, "%s: card %s inside the card, at least 14 pt" % [tag, n])
	_check((pcard.get_node("Rating") as Label).text == "Unrated", tag + ": fresh profile reads Unrated")
	for n in ["Locker", "Practice", "CourtBoard", "Settings", "Play"]:
		_check((hero.get_node(n) as Button).icon != null, "%s: %s has its pixel icon" % [tag, n])
	_check((hero.get_node("GoalIcon") as TextureRect).texture != null and (hero.get_node("CourtIcon") as TextureRect).texture != null, tag + ": goal card and court label have icons")
	var card: Control = hero.get_node("GoalCard")
	for n in ["Goal", "GoalSub", "GoalIcon"]:
		_check(card.get_global_rect().grow(1.0).encloses((hero.get_node(n) as Control).get_global_rect()), "%s: %s inside the goal card" % [tag, n])
	var play: Button = hero.play_button()
	var goal: Control = hero.get_node("GoalCard")
	_check(play.size.x >= safe.size.x * 0.8, tag + ": PLAY spans the width")
	_check(goal.get_global_rect().end.y <= play.get_global_rect().position.y + 0.5, tag + ": goal line above PLAY")
	var stage: Control = hero.get("stage")
	for n in ["Locker", "Practice", "CourtBoard"]:
		var r: Rect2 = (hero.get_node(n) as Control).get_global_rect()
		_check(not r.intersects(stage.get_global_rect()), "%s: %s clear of the hero" % [tag, n])
		_check(r.end.y <= goal.get_global_rect().position.y + 0.5, "%s: %s above the dock" % [tag, n])
	var bar: Control = hero.get("top_bar")
	_check(bar.get_global_rect().end.y <= stage.get_global_rect().position.y + 0.5, tag + ": Profile card above the hero")
	var court = hero.get("court")
	_check(court != null and court.get("hero") != null, tag + ": court scene with the hero player")
	_check(court != null and court.rig() != null, tag + ": the hero's card rig attached")
	if court != null and court.rig() != null:
		# Standing on the court, not folded into it (a root at y 0 put the head near 0.5 m).
		var p = court.hero
		var head_y: float = court.rig()._xf(p.body_pivot.get_node("TorsoMesh/HeadMesh")).origin.y
		var foot_y: float = minf(court.rig()._xf(p.left_leg_node.foot_pivot).origin.y, court.rig()._xf(p.right_leg_node.foot_pivot).origin.y)
		_check(head_y > 1.4 and head_y < 1.9, "%s: hero standing, head at %.2f m" % [tag, head_y])
		_check(foot_y > 0.0 and foot_y < 0.25, "%s: hero feet on the court (%.2f m)" % [tag, foot_y])
	_check(court != null and court.is_live(), tag + ": court live while Home is on top")
	_check(_title.get_node_or_null("MenuBallScene") == null, tag + ": no second court (old menu backdrop not built)")

func _act_checks() -> void:
	var court = _hero().get("court")
	var acts = court.get("acts")
	_check(acts != null, "acts: hero acts present")
	if acts == null: return
	await _frames(10)
	acts.set("_idle_left", 99.0)   # hold the idle for the idle check below
	var rig = court.rig()
	_check(rig != null and rig._motion != null and rig._motion.post_hook.is_valid(), "acts: hooked into the hero's motion layer")
	if rig == null or rig._motion == null: return
	var p = court.hero
	var side: Vector3 = p._get_forehand_axis()
	var f: Vector3 = p._get_forward_axis()
	var cam: Vector3 = court._cam.global_position
	var head: Node3D = p.body_pivot.get_node("TorsoMesh/HeadMesh")
	# look_cam: the head turned to the camera (flat angle)
	# idle (no act): the head is straightened to the body, so the face card is the front or next to it
	var idle_cells := {}
	for i in 60:
		await process_frame
		if acts.act == "": idle_cells[int(rig._cells.get("head", -1))] = true
	var idle_ok := true
	for c in idle_cells: idle_ok = idle_ok and int(c) in [14, 15, 0, 1, 2]
	_check(idle_ok, "acts: idle head faces front, not side-on (cells %s)" % str(idle_cells.keys()))
	acts.force("look_cam")
	await _frames(75)
	# measured as the rig picks the head card (drawn basis times the forward axis), and the card drawn
	var hx: Transform3D = rig._xf(head)
	var facing: Vector3 = hx.basis * f
	var to_cam: Vector3 = cam - hx.origin
	var off_deg: float = rad_to_deg(facing.normalized().angle_to(to_cam.normalized()))
	_check(off_deg < 15.0, "acts: look_cam faces the camera (%.0f deg off)" % off_deg)
	var cell: int = int(rig._cells.get("head", -1))
	_check(cell in [15, 0, 1], "acts: look_cam draws the front head card (cell %d of 16)" % cell)
	# cross_arms: each hand across the chest, on the other side of the body
	acts.force("cross_arms")
	await _frames(80)
	var mid: Vector3 = (rig._xf(p.right_arm_node.upper_pivot).origin + rig._xf(p.left_arm_node.upper_pivot).origin) * 0.5
	for arm in [p.right_arm_node, p.left_arm_node]:
		var shoulder: Vector3 = rig._xf(arm.upper_pivot).origin
		var hand: Vector3 = rig._xf(arm.hand_pivot).origin
		var own: float = signf((shoulder - mid).dot(side))
		_check(signf((hand - mid).dot(side)) == -own and hand.y < shoulder.y and hand.y > shoulder.y - 0.4, "acts: cross_arms %s hand across the chest" % arm.name)
		var elbow: Vector3 = rig._xf(arm.forearm_pivot).origin
		var l1: float = arm.upper_pivot.global_position.distance_to(arm.forearm_pivot.global_position)
		_check(absf(shoulder.distance_to(elbow) - l1) < 0.01, "acts: cross_arms %s upper arm keeps its length" % arm.name)
	# hand_hip: the free hand at its hip
	acts.force("hand_hip")
	await _frames(80)
	var hips: Vector3 = rig._xf(p.body_pivot.get_node("HipsMesh")).origin
	var free_arm = p.left_arm_node if rig._paddle_arm == p.right_arm_node or rig._paddle_arm == null else p.right_arm_node
	var fh: Vector3 = rig._xf(free_arm.hand_pivot).origin
	_check(absf(fh.y - hips.y) < 0.15 and absf((fh - hips).dot(side)) > 0.12, "acts: hand_hip free hand at the hip (%.2f m up, %.2f m out)" % [fh.y - hips.y, absf((fh - hips).dot(side))])
	# dribble: the ball goes from near the court up to the hand
	acts.force("dribble")
	await _frames(40)
	var lo := 9.0
	var hi := -9.0
	var shown := false
	for i in 60:
		await process_frame
		if acts.ball.visible:
			shown = true
			lo = minf(lo, acts.ball.global_position.y)
			hi = maxf(hi, acts.ball.global_position.y)
	_check(shown and lo < 0.2 and hi > 0.6, "acts: dribble bounces the ball (%.2f to %.2f m)" % [lo, hi])
	# paddle_toss: the shown paddle rises well above the hand
	acts.force("paddle_toss")
	var top := 0.0
	var paddle: Node3D = p.paddle_node
	for i in 150:
		await process_frame
		var pa = rig._paddle_arm if rig._paddle_arm != null else p.right_arm_node
		var lift: float = (rig.paddle_delta() * paddle.global_transform).origin.y - rig._xf(pa.hand_pivot).origin.y
		top = maxf(top, lift)
	_check(top > 0.3, "acts: paddle_toss lifts the paddle %.2f m over the hand" % top)
	acts.force("")
	await _frames(1)
	_check(acts.get("_forced") == "", "acts: back to the schedule")

func _chooser_checks(size: Vector2i, rated_too: bool) -> void:
	var tag := "%dx%d" % [size.x, size.y]
	_check(_title._home_play_target() == "first_game", tag + ": fresh profile PLAY starts the first game")
	_clear_overlay()   # the route checks leave You open (Back there closed only its Shot book)
	await _frames(2)
	_title._open_play_chooser()
	await _frames(2)
	var ch = _title.get("_overlay")
	_check(is_instance_valid(ch) and ch.name == "PlayChooser", tag + ": Play chooser opens")
	if not is_instance_valid(ch): return
	var pt := float(size.x) / 375.0
	var safe := Layout.safe_rect(_title.get_viewport())
	for b: Button in ch.buttons():
		var r := b.get_global_rect()
		_check(safe.grow(1.0).encloses(r) and r.size.y / pt >= 44.0, "%s: chooser %s inside the safe area, %.0f pt tall" % [tag, b.name, r.size.y / pt])
	var small := 99.0
	for l in ch.find_children("*", "Label", true, false):
		small = minf(small, float((l as Label).get_theme_font_size("font_size")) / pt)
	_check(small >= 14.0, "%s: chooser text at least 14 pt (smallest %.1f)" % [tag, small])
	var casual: Button = ch.get_node("Casual")
	var rated: Button = ch.get_node("Rated")
	_check((casual.get_node("Stakes") as Label).text.contains("+40") and (casual.get_node("Stakes") as Label).text.contains("does not move"), tag + ": Casual stakes line")
	_check((rated.get_node("Stakes") as Label).text.contains("Placement game 1 of 5"), tag + ": AI Rated placement line (%s)" % (rated.get_node("Stakes") as Label).text)
	_check(casual.get_node_or_null("Last") != null and rated.get_node_or_null("Last") == null, tag + ": Casual marked Last played")
	ch.back_requested.emit()
	await _frames(2)
	_check(not is_instance_valid(_title.get("_overlay")), tag + ": chooser Back returns Home")
	# Court Board from the chooser, and its Back returns to the chooser
	_title._open_play_chooser()
	await _frames(2)
	_title.get("_overlay").board_pressed.emit()
	await _frames(2)
	_check(_title.get("_overlay").name == "CourtBoard", tag + ": chooser > Court Board")
	_title._close_open_play()
	await _frames(2)
	var back_to = _title.get("_overlay")
	_check(is_instance_valid(back_to) and back_to.name == "PlayChooser", tag + ": Court Board Back returns to the chooser")
	# Cup from the chooser
	back_to.cup_pressed.emit()
	await _frames(2)
	_check(_title.get("_overlay").name == "Tournament", tag + ": chooser > Cup")
	_title._close_overlay()
	_title.set("_board_from_chooser", false)
	await _frames(2)
	if not rated_too: return
	# AI Rated: draw, matchup while loading, Back once loaded returns to the chooser
	_title._open_play_chooser()
	await _frames(2)
	_title.get("_overlay").rated_pressed.emit()
	await _frames(2)
	var m = _title.get("_overlay")
	_check(is_instance_valid(m) and m.name == "Matchup" and _title.get("_chooser_entry") and get_meta_list() != null and _title.get_tree().has_meta("open_play_lineup"), tag + ": AI Rated draws the lineup and shows the matchup")
	_check(bool(_title.get("_loading")), tag + ": AI Rated starts loading the court")
	var until := Time.get_ticks_msec() + 30000   # real time: headless frames outrun the threaded load
	while Time.get_ticks_msec() < until and not bool(_title.get("_finishing")):
		await process_frame
	_check(bool(_title.get("_finishing")), tag + ": the court loaded under the matchup")
	_title._matchup_back()
	await _frames(2)
	var after = _title.get("_overlay")
	_check(is_instance_valid(after) and after.name == "PlayChooser" and not bool(_title.get("_loading")), tag + ": matchup Back returns to the chooser")
	if is_instance_valid(after): after.back_requested.emit()
	await _frames(2)

func _route_checks(size: Vector2i) -> void:
	var tag := "%dx%d" % [size.x, size.y]
	var hero := _hero()
	if hero == null: return
	for pair in [["ProfileCard", "You"], ["Locker", "Locker"], ["Settings", ""], ["CourtBoard", "CourtBoard"]]:
		(hero.get_node(pair[0]) as Button).pressed.emit()
		await _frames(2)
		var o = _title.get("_overlay")
		var opened: bool = is_instance_valid(o) and (pair[1] == "" or o.name == pair[1])
		_check(not hero.get("court").is_live(), "%s: court stopped under %s" % [tag, pair[0]])
		_check(opened, "%s: %s opens %s in one tap" % [tag, pair[0], pair[1] if pair[1] != "" else "Settings"])
		if is_instance_valid(o) and o.has_method("_on_close"): o._on_close()
		elif is_instance_valid(o): _title._close_overlay()
		await _frames(2)
		_check(not is_instance_valid(_title.get("_overlay")), "%s: Back from %s returns to Home" % [tag, pair[0]])
		_check(hero.get("court").is_live(), "%s: court live again after %s" % [tag, pair[0]])
	(hero.get_node("Practice") as Button).pressed.emit()
	await _frames(1)
	_check(hero.is_practice_open(), tag + ": Practice opens its sheet")
	(hero.get_node("PracticeSheet").find_child("Practice_shots", true, false) as Button).pressed.emit()
	await _frames(2)
	var you = _title.get("_overlay")
	_check(is_instance_valid(you) and you.name == "You" and not hero.is_practice_open(), tag + ": Practice > Shot Book opens You (sheet closed)")
	if is_instance_valid(you): you._on_close()
	await _frames(2)
	_title._hero_disabled(true)
	var all_off := true
	for b: Button in hero.buttons(): all_off = all_off and b.disabled
	_check(all_off, tag + ": loading disables every hero button")
	_title._fail("")
	var all_on := true
	for b: Button in hero.buttons(): all_on = all_on and not b.disabled
	_check(all_on, tag + ": a failed load enables them again")

func _remove_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path): return
	var dir := DirAccess.open(path)
	if dir == null: return
	for f in dir.get_files(): dir.remove(f)
	for d in dir.get_directories(): _remove_dir(path.path_join(d) + "/")
	DirAccess.remove_absolute(path)
