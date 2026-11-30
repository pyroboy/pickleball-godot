extends SceneTree
## Headless tests for the hit effects (docs/EFFECTS_PLAN.md): scripts/fx/hit_light.gd,
## scripts/fx/hit_fx.gd and the effects added by later bricks.
## Run: godot --headless --path . -s tools/fx_tests.gd

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _initialize() -> void:
	await process_frame   # the autoloads (Settings) finish loading first
	_test_tiers()
	_test_light()
	_test_shaders()
	_test_sparks()
	_test_sprites()
	_test_hits()
	_test_presets()
	_test_footwork()
	_test_ball_events()
	_test_lengths()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _test_tiers() -> void:
	var Fx = load("res://scripts/fx/hit_fx.gd")
	var Names = load("res://scripts/shot_names.gd")
	for key in Fx.QUIET_SHOTS + Fx.BIG_SHOTS:
		_check(Names.NAMES.has(key) or load("res://scripts/shot_style.gd").exists(key), "tier list names a real shot: %s" % key)
	_check(Fx.tier_for("DINK", false) == Fx.Tier.QUIET, "a dink is quiet")
	_check(Fx.tier_for("SERVE", false) == Fx.Tier.QUIET, "the serve is quiet")
	_check(Fx.tier_for("DINK", true) == Fx.Tier.QUIET_PLUS, "a PERFECT dink is only a small accent")
	_check(Fx.tier_for("DRIVE", false) == Fx.Tier.CRISP, "a drive is crisp")
	_check(Fx.tier_for("DRIVE", true) == Fx.Tier.BIG, "a PERFECT drive is big")
	_check(Fx.tier_for("SMASH", false) == Fx.Tier.BIG and Fx.tier_for("SLICE_OVERHEAD", false, 17.0) == Fx.Tier.BIG, "smashes are big")
	_check(Fx.tier_for("VOLLEY", false, 5.0) == Fx.Tier.QUIET, "a soft volley stays quiet")
	_check(Fx.tier_for("SLICE_DINK", false, 4.0) == Fx.Tier.QUIET, "a shot style dink is quiet")
	_check(Fx.light_for(Fx.Tier.QUIET, false).is_empty(), "quiet shots get no light")
	_check(Fx.light_for(Fx.Tier.BIG, true)[0] == Fx.LIGHT_PERFECT and Fx.light_for(Fx.Tier.BIG, false)[0] == Fx.LIGHT_POWER, "PERFECT light is white, power light orange")
	_check(float(Fx.light_for(Fx.Tier.QUIET_PLUS, true)[1]) < float(Fx.light_for(Fx.Tier.CRISP, false)[1]), "Quiet+ is fainter than Crisp")

func _test_light() -> void:
	var L = load("res://scripts/fx/hit_light.gd")
	var l = L.new()
	var got: float = l.fire(Vector3(0, 1, 0), Color.WHITE, 1.0, 2.0, 0.1, 0.0)
	_check(is_equal_approx(got, 1.0) and l.strength > 0.99, "a light starts at its peak")
	l.step(0.05)
	_check(l.strength < 1.0 and l.strength > 0.0, "it fades (%.2f)" % l.strength)
	l.step(0.0)
	var held: float = l.strength
	l.step(0.0)
	_check(is_equal_approx(l.strength, held), "no time (paused) holds it")
	l.step(0.06)
	_check(l.strength == 0.0, "it is gone after its seconds")
	# Flash limit: 3 strong flashes a second, the 4th is cut; a quick follow-up is halved.
	var f = L.new()
	var peaks: Array[float] = []
	for t in [0.0, 0.34, 0.68, 0.95]: peaks.append(f.fire(Vector3.ZERO, Color.WHITE, 1.0, 2.0, 0.1, t))
	_check(peaks[0] == 1.0 and peaks[1] == 1.0 and peaks[2] == 1.0, "three strong flashes in a second play (%s)" % str(peaks))
	_check(peaks[3] <= L.WEAK, "the fourth within the second is cut to weak (%.2f)" % peaks[3])
	_check(f.fire(Vector3.ZERO, Color.WHITE, 1.0, 2.0, 0.1, 5.0) == 1.0, "a second later strong flashes play again")
	_check(is_equal_approx(f.fire(Vector3.ZERO, Color.WHITE, 0.4, 2.0, 0.1, 5.1), 0.2), "a light 0.1 s after the last is halved")
	# grow lifts the playing light, never shrinks it, and never passes the limit.
	var g = L.new()
	g.fire(Vector3.ZERO, Color.WHITE, 0.3, 1.0, 0.1, 0.0)
	g.grow(0.2, Color.RED, 1.0, 0.1)
	_check(is_equal_approx(g.strength, 0.3), "grow never shrinks")
	g.grow(0.9, Color.RED, 2.0, 0.2)
	_check(g.strength > 0.85 and g.radius == 2.0, "grow lifts the light it plays")
	g.clear()
	g.grow(1.0, Color.RED, 2.0, 0.2)
	_check(g.strength == 0.0, "grow does not start a light that is over")

func _test_shaders() -> void:
	# The globals the shaders read are declared, and the floor and cards include the light.
	for key in ["hit_light_pos", "hit_light_col", "hit_light_hole"]:
		_check(ProjectSettings.has_setting("shader_globals/" + key), "global uniform declared: %s" % key)
	_check(float((ProjectSettings.get_setting("shader_globals/hit_light_col") as Dictionary).value.w) == 0.0, "the light starts off")
	for path in ["res://shaders/pixel_card_body.gdshaderinc", "res://shaders/club_floor.gdshader"]:
		_check(FileAccess.get_file_as_string(path).contains("hit_light.gdshaderinc"), "%s includes the hit light" % path.get_file())
	for path in ["res://shaders/ball_body.gdshader", "res://shaders/ball_soft.gdshader", "res://shaders/ball_readability.gdshader"]:
		_check(not FileAccess.get_file_as_string(path).contains("hit_light"), "the ball is never lit: %s" % path.get_file())

func _test_sparks() -> void:
	var Sparks = load("res://scripts/fx/fx_sparks.gd")
	var sp = Sparks.new()
	sp.floor_y = 0.075
	seed(4242)
	var before: int = randi()
	seed(4242)
	sp.burst(Vector3(0, 1.2, 0), Vector3(0, -1, -2), 16, 60.0, 2.5, 6.5)
	_check(randi() == before, "a spark burst never draws from the global RNG (the seeded AI's)")
	sp.step(0.0, null)
	_check(sp.alive == 16, "16 sparks live (%d)" % sp.alive)
	var p0: Vector3 = sp._pos[0]
	sp.step(0.0, null)
	_check(sp._pos[0] == p0, "no time (paused) holds them")
	var lowest := INF
	var bounced := 0
	var t := 0.0
	while t < 1.5:
		sp.step(1.0 / 60.0, null)
		t += 1.0 / 60.0
		for i in 16:
			if sp._age[i] < sp._life[i]: lowest = minf(lowest, sp._pos[i].y)
	for i in 16: bounced += int(sp._bounced[i])
	_check(lowest >= 0.075 - 1e-4, "no spark goes under the court (%.3f)" % lowest)
	_check(bounced >= 4, "sparks that reach the court bounce once (%d of 16; the rest fade in the air)" % bounced)
	_check(sp.alive == 0, "all are gone within 1.5 s (%d left)" % sp.alive)
	sp.burst(Vector3(0, 1, 0), Vector3.UP, 100, 30.0, 1.0, 2.0)
	sp.step(0.0, null)
	_check(sp.alive == Sparks.POOL, "the pool caps the lines (%d)" % sp.alive)
	var end: Color = Sparks.spark_color(0.95)
	_check(end.r > 0.9 and end.g > 0.4, "sparks cool to orange, never a dull red (%s)" % str(end))
	_check(Sparks.spark_color(0.0).b > 0.9 and Sparks.spark_color(1.0).a == 0.0, "born white, gone at the end")
	sp.free()

func _test_sprites() -> void:
	var Sprites = load("res://scripts/fx/fx_sprites.gd")
	var Fx = load("res://scripts/fx/hit_fx.gd")
	# The sheet layout matches the drawing tool's, and the sheet is the size it says.
	var py: String = FileAccess.get_file_as_string("res://tools/make_fx_sheet.py")
	for key in Sprites.SHEET:
		var e: Array = Sprites.SHEET[key]
		_check(py.contains('"%s": (%d, %d, %d, %d, %d)' % [key, e[0], e[1], e[2], e[3], e[4]]), "sheet layout matches the drawing tool: %s" % key)
		_check(e[0] + e[2] * e[4] <= int(Sprites.SHEET_SIZE.x) and e[1] + e[3] <= int(Sprites.SHEET_SIZE.y), "%s fits the sheet" % key)
	var tex: Texture2D = load("res://assets/fx/fx_sheet.png")
	_check(tex != null and tex.get_size() == Sprites.SHEET_SIZE, "the sheet loads at %s" % str(Sprites.SHEET_SIZE))
	for tier in Fx.CONTACTS:
		_check(Sprites.SHEET.has(Fx.CONTACTS[tier][0]), "tier %d plays a sprite on the sheet" % tier)
	var sp = Sprites.new(4, false)
	sp.play("star", Vector3(0, 1, 0), Color.YELLOW, 24.0)
	sp.step(0.0, null)
	_check(sp.alive == 1, "a sprite shows on its first frame")
	sp.step(0.0, null)
	_check(sp._age[0] == 0.0, "no time (paused) holds it")
	sp.step(Sprites.duration("star", 24.0, 0.0, 0.0) + 0.01, null)
	_check(sp.alive == 0, "it is gone after its frames (%.2f s)" % Sprites.duration("star", 24.0, 0.0, 0.0))
	for i in 9: sp.play("puff", Vector3.ZERO, Color.WHITE)
	sp.step(0.0, null)
	_check(sp.alive == 4, "the pool caps the sprites (%d)" % sp.alive)
	sp.free()
	# Contact sprites sit behind the ball for the camera.
	var cam := Vector3(0, 6, 9)
	for v in [Vector3(0, 2, -12), Vector3(0, -3, 10), Vector3(8, 0, 0), Vector3.ZERO]:
		var at := Vector3(0.5, 1.0, 4.0)
		var place: Vector3 = Fx.contact_place(at, v, cam)
		_check(place.distance_to(cam) > at.distance_to(cam) + 0.05, "the contact sprite is behind the ball for the camera (ball flying %s)" % str(v))

func _test_hits() -> void:
	var Fx = load("res://scripts/fx/hit_fx.gd")
	var Names = load("res://scripts/shot_names.gd")
	var Style = load("res://scripts/shot_style.gd")
	for key in Fx.SHOCK_SHOTS:
		_check((Names.NAMES.has(key) or Style.exists(key)) and Fx.tier_for(key, false) == Fx.Tier.BIG, "shockwave shot is a real Big shot: %s" % key)
	var fx = Fx.new()
	root.add_child(fx)
	fx.setup(null, null)
	# Big smash: burst now, sparks a frame later, shockwave the frame after.
	fx._on_shot(null, "SMASH", 16.0, Vector3(0, 2.2, 3))
	fx.sparks.step(0.0, null)
	_check(fx.sprites.count_playing("burst") == 1 and fx.sparks.alive == 0 and fx.decals.count_playing("shock") == 0, "a smash shows its burst first")
	_check(fx.light.strength > 0.9, "and its light on the same frame")
	fx._process(Fx.STAGGER)
	fx.sparks.step(0.0, null)
	_check(fx.sparks.alive == 16 and fx.decals.count_playing("shock") == 0, "sparks a frame later (%d)" % fx.sparks.alive)
	fx._process(Fx.STAGGER)
	_check(fx.decals.count_playing("shock") == 1, "the shockwave the frame after")
	# Crisp: star and a few sparks at once; Quiet: a puff, no sparks, no light.
	fx.sparks.clear()
	fx.sprites.clear()
	fx._on_shot(null, "DRIVE", 14.0, Vector3(0, 0.8, 5))
	fx.sparks.step(0.0, null)
	_check(fx.sprites.count_playing("star") == 1 and fx.sparks.alive == 5, "a drive: star and 5 sparks (%d)" % fx.sparks.alive)
	fx.sparks.clear()
	fx.light.clear()
	fx._on_shot(null, "ROLL_DINK", 6.0, Vector3(0, 0.4, 2))
	fx.sparks.step(0.0, null)
	_check(fx.sprites.count_playing("puff") == 1 and fx.sparks.alive == 0 and fx.light.strength == 0.0, "a dink: a puff, no sparks, no light")
	# Paused: nothing moves on.
	var shock_age: float = fx.decals._age[0]
	fx._process(0.0)
	_check(fx.decals._age[0] == shock_age, "paused holds the shockwave")
	# A smash stirs the sun-shaft dust; the gust holds while paused and ends by itself.
	_check(fx.gust_age >= 0.0 and fx.gust_power == 1.0, "the smash stirred the dust (age %.2f)" % fx.gust_age)
	var age: float = fx.gust_age
	fx._process(0.0)
	_check(fx.gust_age == age, "paused holds the gust")
	fx.stir_dust(Vector3.ZERO, 0.3)
	_check(fx.gust_power == 1.0, "a weak gust does not cut a young strong one")
	for i in 400: fx._process(1.0 / 60.0)
	_check(fx.gust_age < 0.0 and fx.gust_power == 0.0, "the gust is over after %.0f s" % Fx.GUST_SECONDS)
	fx.stir_dust(Vector3.ZERO, 0.3)
	_check(fx.gust_power == 0.3, "a slide can stir the dust once the air is still")
	fx._on_bounce(Vector3(1.0, 0.075, 4.0))
	_check(fx.decals.count_playing("tick") == 1, "a bounce leaves a pixel tick on the court")
	_check(not FileAccess.get_file_as_string("res://scripts/fx/hit_feedback.gd").contains("\"spawn_burst\""), "hits and bounces no longer emit CPU particles (global RNG)")
	_check(ProjectSettings.has_setting("shader_globals/dust_gust") and ProjectSettings.has_setting("shader_globals/dust_gust_power"), "dust gust globals declared")
	_check(FileAccess.get_file_as_string("res://shaders/club_dust.gdshader").contains("dust_gust"), "the Club Court dust reads the gust")
	fx.queue_free()

func _test_presets() -> void:
	var Fx = load("res://scripts/fx/hit_fx.gd")
	var full: Dictionary = Fx.resolve(0, {})
	_check(full.light and full.sparks and full.sprites and full.shock and full.gust and full.footwork and full.ball_events and full.light_scale == 1.0, "Full plays everything")
	var calm: Dictionary = Fx.resolve(1, {})
	_check(calm.light and calm.light_scale == 0.5 and not calm.sparks and not calm.shock and calm.sprites and calm.sprites_big_only, "Calm: half light, no sparks or shockwave, flashes only on big hits")
	var off: Dictionary = Fx.resolve(2, {})
	_check(not (off.light or off.sparks or off.sprites or off.shock or off.gust or off.footwork or off.ball_events), "Off plays nothing")
	_check(not Fx.resolve(0, {"video.fx_sparks": false}).sparks and Fx.resolve(0, {"video.fx_sparks": false}).light, "one switch turns off only its effect")
	var S = load("res://scripts/ui/settings.gd")
	for key in Fx.FX_KEYS + ["video.fx_preset"]:
		_check(S.DEFAULTS.has(key), "setting has a default: %s" % key)
		_check(FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd").contains('"%s"' % key), "Settings > Video shows %s" % key)
	# Calm on a live HitFx: a drive plays no star and a half light; a smash still bursts.
	var fx = Fx.new()
	root.add_child(fx)
	fx.setup(null, null)
	fx.apply_settings(calm)
	fx._on_shot(null, "DRIVE", 14.0, Vector3(0, 0.8, 5))
	fx.sparks.step(0.0, null)
	_check(fx.sprites.count_playing("star") == 0 and fx.sparks.alive == 0 and is_equal_approx(fx.light.strength, 0.275), "Calm drive: no star, no sparks, half light (%.2f)" % fx.light.strength)
	fx._on_shot(null, "SMASH", 16.0, Vector3(0, 2, 3))
	for i in 3: fx._process(Fx.STAGGER)
	_check(fx.sprites.count_playing("burst") == 1 and fx.decals.count_playing("shock") == 0, "Calm smash: the burst, no shockwave")
	fx.queue_free()

func _fake(source: String) -> Object:
	var script := GDScript.new()
	script.source_code = source
	script.reload()
	return script.new()

func _test_footwork() -> void:
	var Foot = load("res://scripts/fx/footwork_fx.gd")
	var leg = _fake("extends RefCounted\nvar right_contact_serial := 0\nvar left_contact_serial := 0\nvar right_foot_lock_pos := Vector3(0.15, 0.08, 3.0)\nvar left_foot_lock_pos := Vector3(-0.15, 0.08, 3.0)\n")
	var player = _fake("extends Node3D\nvar leg_ik\nvar current_velocity := Vector3.ZERO\nvar is_jumping := false\n")
	player.leg_ik = leg
	root.add_child(player)
	var fw = Foot.new()
	root.add_child(fw)
	fw.setup(null, null)
	fw.track(player)
	var dt := 1.0 / 60.0
	# Ordinary running steps leave nothing.
	player.current_velocity = Vector3(2.0, 0, 0)
	for i in 30:
		if i % 10 == 0: leg.right_contact_serial += 1
		fw._process(dt)
	_check(fw.played.scuff == 0, "ordinary steps leave no mark")
	# A hard stop from a sprint: a scuff and a skid where the foot planted.
	player.current_velocity = Vector3(5.0, 0, 0)
	for i in 10: fw._process(dt)
	player.current_velocity = Vector3(0.6, 0, 0)
	leg.left_contact_serial += 1
	fw._process(dt)
	fw.marks.step(0.0, null)
	_check(fw.marks.count_playing("scuff") == 1 and fw.marks.count_playing("skid") == 0, "a hard stop from a sprint scuffs, no skid streak")
	_check(absf(fw.marks._at[0].x - (-0.15)) < 0.01 and absf(fw.marks._at[0].y - 0.086) < 0.01, "the scuff is under the planted foot, on the court")
	# Paused: nothing moves on.
	var age: float = fw.marks._age[0]
	fw._process(0.0)
	fw.marks.step(0.0, null)
	_check(fw.marks._age[0] == age, "paused holds the marks")
	# Split-step landing: a faint pair. Jump landing: a scuff under each foot.
	player.current_velocity = Vector3.ZERO
	for i in 60: fw._process(dt)
	leg.right_contact_serial += 1
	leg.left_contact_serial += 1
	fw._process(dt)
	_check(fw.played.split == 1, "a split-step landing marks both feet")
	player.is_jumping = true
	fw._process(dt)
	player.is_jumping = false
	fw._process(dt)
	_check(fw.played.jump == 1, "a jump landing marks both feet")
	# Marks fade away by themselves.
	fw.marks.step(Foot.MARK_HOLD + Foot.MARK_FADE + 0.2, null)
	_check(fw.marks.alive == 0, "the marks fade away")
	# Switched off: no marks.
	var hf = _fake("extends RefCounted\nvar footwork_on := false\nfunc stir_dust(_a, _b): pass\n")
	fw._fx = hf
	var before: int = fw.played.scuff
	player.current_velocity = Vector3(5.0, 0, 0)
	for i in 10: fw._process(dt)
	player.current_velocity = Vector3.ZERO
	leg.left_contact_serial += 1
	fw._process(dt)
	_check(fw.played.scuff == before, "switched off: no marks")
	_check(is_equal_approx(Foot.yaw_of(Vector3(1, 0, 0)), 0.0) and is_equal_approx(Foot.yaw_of(Vector3(0, 0, -1)), PI / 2.0), "skid streaks lie along the travel")
	fw.queue_free()
	player.queue_free()

func _test_ball_events() -> void:
	var Fx = load("res://scripts/fx/hit_fx.gd")
	_check(not Fx.is_out(Vector3(3.05, 0, 6.7)) and Fx.is_out(Vector3(3.3, 0, 0)) and Fx.is_out(Vector3(0, 0, 7.0)), "a ball on the line is in, past it out")
	var game = _fake("extends Node3D\nenum GameState {WAITING, SERVING, PLAYING, POINT_SCORED}\nvar game_state := 2\nvar ball\n")
	var ball = _fake("extends Node3D\nvar linear_velocity := Vector3(0, -3, -8)\n")
	var net = _fake("extends Node3D\nvar impact_count := 0\n")
	net.name = "Net"
	game.ball = ball
	game.add_child(ball)
	game.add_child(net)
	root.add_child(game)
	var fx = Fx.new()
	game.add_child(fx)
	fx.setup(game, null)
	fx._on_bounce(Vector3(0.5, 0.075, -7.4))
	fx.decals.step(0.0, null)
	_check(fx.decals.count_playing("skid") == 0 and fx.decals.count_playing("tick") == 1, "a ball landing out ticks too, no skid mark")
	fx.post_ping(Vector3(3.35, 0.5, 0))
	fx.sparks.step(0.0, null)
	_check(fx.sparks.alive == 5 and fx.sprites.count_playing("star_small") == 1, "a post hit throws a few sparks")
	ball.global_position = Vector3(0.0, 0.88, 0.0)
	net.impact_count = 1
	fx._process(1.0 / 60.0)
	_check(fx.sprites.count_playing("puff") == 1, "a ball on the net tape puffs")
	ball.global_position = Vector3(0.0, 0.4, 0.0)
	net.impact_count = 2
	fx._process(1.0 / 60.0)
	_check(fx.sprites.count_playing("puff") == 1, "a ball into the mesh only ripples the net")
	game.game_state = 1
	fx._on_paddle_any(0)
	_check(fx.sprites.count_playing("puff") == 2, "the serve gets its quiet puff")
	game.queue_free()

func _test_lengths() -> void:
	# Slow enough to enjoy (user, build 248): every hit effect lasts long enough to watch.
	var Fx = load("res://scripts/fx/hit_fx.gd")
	var Sprites = load("res://scripts/fx/fx_sprites.gd")
	var star: Array = Fx.CONTACTS[Fx.Tier.CRISP]
	var burst: Array = Fx.CONTACTS[Fx.Tier.BIG]
	var star_s: float = Sprites.duration(star[0], star[1], star[2], star[3])
	var burst_s: float = Sprites.duration(burst[0], burst[1], burst[2], burst[3])
	_check(star_s >= 0.7 and burst_s >= 0.9, "a drive's star shows %.2f s, a smash burst %.2f s" % [star_s, burst_s])
	_check(float(Fx.LIGHTS[Fx.Tier.BIG][3]) >= 0.5 and float(Fx.LIGHTS[Fx.Tier.CRISP][3]) >= 0.3, "lights glow down over a third to over half a second")
	var L = load("res://scripts/fx/hit_light.gd")
	var l = L.new()
	l.fire(Vector3.ZERO, Color.WHITE, 1.0, 2.0, 0.6, 0.0)
	l.step(0.12)
	_check(l.strength > 0.95, "the light holds near its peak first (%.2f after 0.12 s)" % l.strength)
	l.step(0.3)
	_check(l.strength > 0.05 and l.strength < 0.6, "then eases down (%.2f at 0.42 s)" % l.strength)
