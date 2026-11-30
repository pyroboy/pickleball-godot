extends Node3D
## Hit effects by shot tier (visual only; docs/EFFECTS_PLAN.md, pack 1). Listens to
## MatchFeel.shot_struck (the rendered frame of each named paddle hit in play) and the human's
## PERFECT grade, picks a tier and plays the hit light (fx/hit_light.gd) for it.
##
## Lives under Game, never under a player's BodyPivot. Runs on game time in _process: paused
## holds everything, slow motion slows it. Own state only, no random numbers.

const HitLight := preload("res://scripts/fx/hit_light.gd")
const FxSparks := preload("res://scripts/fx/fx_sparks.gd")
const FxSprites := preload("res://scripts/fx/fx_sprites.gd")
const FootworkFx := preload("res://scripts/fx/footwork_fx.gd")
const ShotNames := preload("res://scripts/shot_names.gd")

enum Tier { QUIET, QUIET_PLUS, CRISP, BIG }

# Shot names (scripts/shot_names.gd) and shot styles (scripts/shot_style.gd) by tier; the rest are Crisp.
const QUIET_SHOTS := ["SERVE", "DINK", "RESET", "DROP", "THIRD_DROP", "BLOCK", "LOB", "MISHIT", "JAMMED",
	"DROP_SHOT", "DRIP", "TOPSPIN_LOB", "DEFENSIVE_LOB", "PUSH_DINK", "LIFT_DINK", "ROLL_DINK", "SLICE_DINK",
	"DINK_VOLLEY", "DROP_VOLLEY", "TWOEY_DINK"]
const BIG_SHOTS := ["SMASH", "ERNE", "BERT", "SLICE_OVERHEAD", "OVERHEAD_SMASH", "BACKHAND_OVERHEAD", "ATP",
	"TWEENER", "BEHIND_THE_BACK", "SCORPION"]
const CRISP_MIN_SPEED := 8.0    # m/s: a Crisp-named shot slower than this (a soft volley) stays Quiet
const PERFECT_BEFORE := 0.8     # s: a PERFECT grade this long before the human's hit counts for it
const PERFECT_AFTER := 0.25     # s: ... or this long after it (the grade can land after contact)
const CARD_FLASH_OVERLAP := 0.2 # s: a card flash this close to the hit caps the light (no stacking)

# Light per tier: colour, peak, radius (m), seconds.
const LIGHT_WARM := Color(1.0, 0.92, 0.78)
const LIGHT_POWER := Color(1.0, 0.62, 0.3)
const LIGHT_PERFECT := Color(1.0, 1.0, 0.95)
const LIGHTS := {
	Tier.QUIET_PLUS: [LIGHT_PERFECT, 0.3, 1.0, 0.07],
	Tier.CRISP: [LIGHT_WARM, 0.55, 1.6, 0.08],
	Tier.BIG: [LIGHT_POWER, 1.0, 2.6, 0.14],
}

# Sparks per tier: count, cone (deg), speed min, max (m/s), life min, max (s).
const SPARKS := {
	Tier.CRISP: [5, 45.0, 1.5, 3.5, 0.18, 0.32],
	Tier.BIG: [16, 60.0, 2.5, 6.5, 0.35, 0.6],
}
# Overheads hit down into the court: a shockwave on the floor under the contact.
const SHOCK_SHOTS := ["SMASH", "SLICE_OVERHEAD", "OVERHEAD_SMASH", "BACKHAND_OVERHEAD"]
const OUT_SKID := Color(0.78, 0.82, 0.62)   # pale ball fuzz on the run-off
const OUT_SKID_TEXEL := 0.018   # 32 texels: about 0.58 m
const TAPE_FROM := 0.82         # m: a net contact this high is the tape (as the net sound decides)
const TICK_TEXEL := 0.03        # m per texel for the bounce tick (16 texels: about 0.5 m)
const SHOCK_TEXEL := 0.06       # m of court per sheet texel (32 texels: about 1.9 m across)
const GUST_SECONDS := 5.0       # a dust gust is over (motes home) after this
const STAGGER := 1.0 / 60.0     # s between the pieces of a Big hit: burst, then sparks, then shockwave

# Contact sprite per tier: sheet sprite, frames a second.
const CONTACTS := {
	Tier.QUIET: ["puff", 20.0],
	Tier.QUIET_PLUS: ["star_small", 20.0],
	Tier.CRISP: ["star", 24.0],
	Tier.BIG: ["burst", 24.0],
}
const PUFF_TINT := Color(0.86, 0.9, 0.92)
const SPRITE_BACK := 0.12       # m back along the ball's flight: the sprite sits on the paddle side
const SPRITE_DEPTH := 0.15      # m further from the camera than the ball: the ball draws over it

var light := HitLight.new()
var sparks: FxSparks
var sprites: FxSprites
var decals: FxSprites           # flat on the court
var footwork: FootworkFx        # shoe scuffs and skids (pack 2)
var _net: Node                  # the court net (net_runtime.gd): its impact count tells a net hit
var _net_impacts := 0
var clock := 0.0
var _game
var _perfect_at := -INF         # game clock of the last PERFECT grade not yet used
var _last_human_hit := -INF
var _last_human_tier := Tier.QUIET
var _light_on := true
var _sparks_on := true
var _sprites_on := true
var _shock_on := true
var _gust_on := true
var _light_scale := 1.0
var _sprites_big_only := false
var footwork_on := true         # read by the footwork and ball-event effects (packs 2 and 3)
var ball_events_on := true
var gust_age := -1.0            # s since the last dust gust (game time); < 0 = none
var gust_power := 0.0
var _gust_at := Vector3.ZERO
var _pending: Array = []        # [due (game clock), callable]: the staggered pieces of a Big hit
var _was_lit := false

## The tier of a hit: soft play quiet, a PERFECT on it a small accent, power and PERFECT on
## anything harder big.
static func tier_for(name_key: String, perfect: bool, speed: float = INF) -> int:
	if name_key in BIG_SHOTS: return Tier.BIG
	if name_key in QUIET_SHOTS or speed < CRISP_MIN_SPEED: return Tier.QUIET_PLUS if perfect else Tier.QUIET
	return Tier.BIG if perfect else Tier.CRISP

static func light_for(tier: int, perfect: bool) -> Array:
	if not LIGHTS.has(tier): return []
	var entry: Array = (LIGHTS[tier] as Array).duplicate()
	if tier == Tier.BIG and perfect: entry[0] = LIGHT_PERFECT
	return entry

func setup(game, match_feel) -> void:
	_game = game
	name = "HitFx"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if match_feel != null and match_feel.has_signal("shot_struck"):
		match_feel.shot_struck.connect(_on_shot)
	var human = _human()
	if human != null and human.get("posture") != null and human.posture.has_signal("grade_flashed"):
		human.posture.grade_flashed.connect(_on_grade)
	var settings: Node = _settings()
	if settings != null and settings.has_signal("settings_changed"):
		settings.settings_changed.connect(_on_setting)
	sparks = FxSparks.new()
	sparks.floor_y = PickleballConstants.FLOOR_Y
	add_child(sparks)
	sprites = FxSprites.new(24, false)
	add_child(sprites)
	decals = FxSprites.new(16, true)
	add_child(decals)
	footwork = FootworkFx.new()
	add_child(footwork)
	footwork.setup(_game, self)
	if _game != null and _game.ball != null and _game.ball.has_signal("bounced"):
		_game.ball.bounced.connect(_on_bounce)
	if _game != null and _game.ball != null and _game.ball.has_signal("hit_by_paddle"):
		_game.ball.hit_by_paddle.connect(_on_paddle_any)
	if _game != null and _game.get("rally_scorer") != null:
		_game.rally_scorer.rally_ended.connect(_on_rally_ended)
	_net = _game.get_node_or_null("Net") if _game != null else null
	if _net != null and "impact_count" in _net: _net_impacts = int(_net.impact_count)
	_read_settings()

func _exit_tree() -> void:
	# The uniforms are global: leave the title, studio and menu cards unlit.
	HitLight.publish_off()
	_end_gust()

static func _settings() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Settings") if tree != null else null

func _human():
	return _game.get_human_actor() if _game != null and _game.has_method("get_human_actor") else null

func _on_setting(key: String, _value: Variant) -> void:
	if key.begins_with("video.fx_"): _read_settings()

## What plays, from the preset (video.fx_preset: 0 Full, 1 Calm, 2 Off) and the per-effect
## switches (`boxes`, key -> bool; a missing key is on). Calm: half light, no sparks or
## shockwave, contact flashes only on Big hits.
static func resolve(preset: int, boxes: Dictionary) -> Dictionary:
	var full: bool = preset == 0
	var off: bool = preset == 2
	var box := func(key: String) -> bool: return bool(boxes.get(key, true))
	return {
		"light": box.call("video.fx_hit_light") and not off,
		"light_scale": 0.5 if preset == 1 else 1.0,
		"sparks": box.call("video.fx_sparks") and full,
		"sprites": box.call("video.fx_sprites") and not off,
		"sprites_big_only": preset == 1,
		"shock": box.call("video.fx_shockwave") and full,
		"gust": box.call("video.fx_dust_gust") and not off,
		"footwork": box.call("video.fx_footwork") and not off,
		"ball_events": box.call("video.fx_ball_events") and not off,
	}

const FX_KEYS := ["video.fx_hit_light", "video.fx_sparks", "video.fx_sprites", "video.fx_shockwave",
	"video.fx_dust_gust", "video.fx_footwork", "video.fx_ball_events"]

func _read_settings() -> void:
	var settings: Node = _settings()
	var ready: bool = settings != null and settings.has_method("get_value") and settings.get("_config") != null
	var boxes := {}
	if ready:
		for key in FX_KEYS: boxes[key] = bool(settings.call("get_value", key, true))
	apply_settings(resolve(int(settings.call("get_value", "video.fx_preset", 0)) if ready else 0, boxes))

func apply_settings(on: Dictionary) -> void:
	_light_on = on.light
	_light_scale = on.light_scale
	if not _light_on: light.clear()
	_sparks_on = on.sparks
	if not _sparks_on and sparks != null: sparks.clear()
	_sprites_on = on.sprites
	_sprites_big_only = on.sprites_big_only
	if not _sprites_on and sprites != null: sprites.clear()
	_shock_on = on.shock
	if not _shock_on and decals != null: decals.clear()
	_gust_on = on.gust
	if not _gust_on: _end_gust()
	footwork_on = on.footwork
	ball_events_on = on.ball_events

func _on_grade(grade: String) -> void:
	if grade != "PERFECT": return
	_perfect_at = clock
	# The grade can land just after contact: lift the hit that already played.
	if clock - _last_human_hit <= PERFECT_AFTER:
		_perfect_at = -INF
		var tier: int = Tier.QUIET_PLUS if _last_human_tier == Tier.QUIET else Tier.BIG
		_play_light(tier, true, light.at, false, true)
		if tier == Tier.BIG and _last_human_tier != Tier.BIG: _play_sparks(tier, light.at, _ball_velocity())

func _on_shot(hitter, name_key: String, speed: float, at: Vector3) -> void:
	var human = _human()
	var perfect := false
	var card_flash := false
	if hitter != null and hitter == human:
		if clock - _perfect_at <= PERFECT_BEFORE:
			perfect = true
			card_flash = clock - _perfect_at <= CARD_FLASH_OVERLAP
			_perfect_at = -INF
		_last_human_hit = clock
	var tier: int = tier_for(name_key, perfect, speed)
	if hitter != null and hitter == human: _last_human_tier = tier_for(name_key, false, speed)
	_play_light(tier, perfect, at, card_flash, false)
	_play_contact(tier, perfect, name_key, at)
	if tier == Tier.BIG:
		# Staggered, not all on one frame (the panel's "everything fires at once").
		var out: Vector3 = _ball_velocity()
		_pending.append([clock + STAGGER, _play_sparks.bind(tier, at, out)])
		if name_key in SHOCK_SHOTS: _pending.append([clock + 2.0 * STAGGER, _play_shock.bind(at)])
	else:
		_play_sparks(tier, at, _ball_velocity())

func _ball_velocity() -> Vector3:
	var ball = _game.ball if _game != null else null
	return ball.linear_velocity if ball != null else Vector3.UP

## Stirs the Club Court's sun-shaft dust (shaders/club_dust.gdshader) at `at`. A weaker gust
## never cuts off a stronger one that is still young.
func stir_dust(at: Vector3, power: float) -> void:
	if not _gust_on: return
	if gust_age >= 0.0 and gust_age < 1.5 and gust_power * (1.0 - gust_age / 1.5) > power: return
	gust_age = 0.0
	gust_power = power
	_gust_at = at
	RenderingServer.global_shader_parameter_set("dust_gust", Vector4(at.x, at.y, at.z, 0.0))
	RenderingServer.global_shader_parameter_set("dust_gust_power", power)

func _end_gust() -> void:
	gust_age = -1.0
	gust_power = 0.0
	RenderingServer.global_shader_parameter_set("dust_gust", Vector4(0.0, 0.0, 0.0, -1.0))
	RenderingServer.global_shader_parameter_set("dust_gust_power", 0.0)

## A bounce on the court: a small pixel tick lying on the court in a muted zone colour (it took
## over from the CPU-particle dust puff; the bounce ring is hit_feedback.gd's decal). A ball
## landing out leaves a pale skid mark on the run-off along its flight instead.
func _on_bounce(at: Vector3) -> void:
	if not ball_events_on or decals == null: return
	var floor_at := Vector3(at.x, PickleballConstants.FLOOR_Y + 0.012, at.z)
	var v: Vector3 = _ball_velocity()
	var playing: bool = _game == null or _game.game_state == _game.GameState.PLAYING
	if playing and is_out(at) and Vector2(v.x, v.z).length() > 1.0:
		var dir := Vector3(v.x, 0.0, v.z).normalized()
		decals.play("skid", floor_at + dir * 0.25, OUT_SKID, 20.0, OUT_SKID_TEXEL, 1.5, 1.0, FootworkFx.yaw_of(dir))
		return
	decals.play("tick", floor_at, bounce_tint(at), 20.0, TICK_TEXEL)

## Out of the court lines (a ball touching a line is in).
static func is_out(at: Vector3) -> bool:
	return absf(at.x) > PickleballConstants.COURT_WIDTH * 0.5 + 0.03 or absf(at.z) > PickleballConstants.COURT_LENGTH * 0.5 + 0.03

## Any paddle hit: the serve is not named by MatchFeel (it is struck before play), so its quiet
## contact puff is played here.
func _on_paddle_any(_team: int) -> void:
	if _game == null or _game.game_state != _game.GameState.SERVING: return
	if not _sprites_on or _sprites_big_only or sprites == null or _game.ball == null: return
	var at: Vector3 = _game.ball.global_position
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	sprites.play("puff", contact_place(at, _ball_velocity(), cam.global_position if cam != null else at + Vector3(0, 5, 8)), PUFF_TINT, 20.0)

## A ball on the net post: a few short sparks off the post (the point ends there).
func _on_rally_ended(_winner: int, reason: String, _detail: String) -> void:
	if reason != RallyScorer.FAULT_NET_POST or not ball_events_on or _game == null or _game.ball == null: return
	post_ping(_game.ball.global_position)

func post_ping(at: Vector3) -> void:
	if _sparks_on and sparks != null: sparks.burst(at, -_ball_velocity(), 5, 70.0, 1.5, 3.5, 0.18, 0.32)
	if _sprites_on and sprites != null: sprites.play("star_small", at, LIGHT_WARM, 20.0)

## A ball into the net: the net already ripples (net_runtime.gd impacts); a ball on the tape also
## shows a small white puff where it clipped the cord.
func _check_net() -> void:
	if _net == null or not is_instance_valid(_net) or not ("impact_count" in _net): return
	var n: int = int(_net.impact_count)
	if n == _net_impacts: return
	_net_impacts = n
	if not ball_events_on or not _sprites_on or sprites == null or _game == null or _game.ball == null: return
	var at: Vector3 = _game.ball.global_position
	if at.y >= TAPE_FROM: sprites.play("puff", at, Color(1.0, 1.0, 0.96), 20.0)

static func bounce_tint(at: Vector3) -> Color:
	var z: float = absf(at.z)
	var zone := Color(0.4, 0.9, 1.0) if z < 1.8 else (Color(1.0, 0.6, 0.2) if z > 5.2 else Color(1.0, 1.0, 1.0))
	return zone.lerp(Color(0.62, 0.66, 0.72), 0.45)

func _play_shock(at: Vector3) -> void:
	stir_dust(Vector3(at.x, maxf(at.y * 0.6, 0.6), at.z), 1.0)
	if not _shock_on or decals == null: return
	decals.play("shock", Vector3(at.x, PickleballConstants.FLOOR_Y + 0.012, at.z), LIGHT_POWER, 20.0, SHOCK_TEXEL, 0.0, 0.08)

static func contact_tint(tier: int, perfect: bool, name_key: String) -> Color:
	match tier:
		Tier.QUIET: return PUFF_TINT
		Tier.QUIET_PLUS: return LIGHT_PERFECT
		Tier.CRISP: return ShotNames.color(name_key)
	return Color(1.0, 0.95, 0.7) if perfect else LIGHT_POWER

func _play_contact(tier: int, perfect: bool, name_key: String, at: Vector3) -> void:
	if not _sprites_on or sprites == null or not CONTACTS.has(tier): return
	if _sprites_big_only and tier != Tier.BIG: return
	var entry: Array = CONTACTS[tier]
	var ball = _game.ball if _game != null else null
	var out: Vector3 = ball.linear_velocity if ball != null else Vector3.ZERO
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var where: Vector3 = contact_place(at, out, cam.global_position if cam != null else at + Vector3(0, 5, 8))
	sprites.play(str(entry[0]), where, contact_tint(tier, perfect, name_key), float(entry[1]))

## Where a contact sprite goes: back along the ball's flight (the paddle side) and a little
## further from the camera than the ball, so the ball always draws over it.
static func contact_place(at: Vector3, ball_velocity: Vector3, camera: Vector3) -> Vector3:
	var where: Vector3 = at - (ball_velocity.normalized() * SPRITE_BACK if ball_velocity.length() > 0.1 else Vector3.ZERO)
	return where + (where - camera).normalized() * SPRITE_DEPTH

func _play_sparks(tier: int, at: Vector3, out: Vector3) -> void:
	if not _sparks_on or sparks == null or not SPARKS.has(tier): return
	var e: Array = SPARKS[tier]
	sparks.burst(at, out, int(e[0]), float(e[1]), float(e[2]), float(e[3]), float(e[4]), float(e[5]))

func _play_light(tier: int, perfect: bool, at: Vector3, card_flash: bool, grow_only: bool) -> void:
	if not _light_on: return
	var entry: Array = light_for(tier, perfect)
	if entry.is_empty(): return
	var peak: float = float(entry[1]) * _light_scale
	# The hitter's cards already flash white for PERFECT (rally_moments.gd): no second strong flash.
	if card_flash: peak = minf(peak, HitLight.STRONG - 0.05)
	if grow_only:
		light.grow(peak, entry[0], entry[2], entry[3])
		return
	# The flash limit counts real seconds (slow motion stretches game time, not the eye's).
	var got: float = light.fire(at, entry[0], peak, entry[2], entry[3], Time.get_ticks_usec() / 1000000.0)
	PerfMonitor.note("hit_fx", {"tier": tier, "perfect": perfect, "light": snappedf(got, 0.01)})

func _process(delta: float) -> void:
	clock += delta
	_check_net()
	while not _pending.is_empty() and float(_pending[0][0]) <= clock:
		(_pending.pop_front()[1] as Callable).call()
	if gust_age >= 0.0 and delta > 0.0:
		gust_age += delta
		if gust_age >= GUST_SECONDS: _end_gust()
		else:
			RenderingServer.global_shader_parameter_set("dust_gust", Vector4(_gust_at.x, _gust_at.y, _gust_at.z, gust_age))
	light.step(delta)
	var lit: bool = light.strength > 0.0
	if lit or _was_lit:
		var foot := Vector2(0.0, 1000.0)
		var ball = _game.ball if _game != null else null
		if ball != null:
			var p: Vector3 = ball.get_global_transform_interpolated().origin
			foot = Vector2(p.x, p.z)
		var t0 := Time.get_ticks_usec()
		light.publish(foot)
		PerfMonitor.record("fx_hit_light", Time.get_ticks_usec() - t0)
	_was_lit = lit
