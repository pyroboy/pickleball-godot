extends Node
## Footwork marks (visual only; docs/EFFECTS_PLAN.md pack 2). Driven by real foot plants: each
## foot's contact serial in the leg IK (player_leg_ik.gd right/left_contact_serial) ticks on a
## touchdown, and the mark goes where that foot was locked. Indoors on acrylic and maple there is
## no dust: a hard plant (a stop or a cut from speed) leaves a dark rubber scuff that fades in a
## few seconds, a plant from a sprint also a short skid streak along the travel, and a slide
## kicks a few motes in the sun shafts (HitFx.stir_dust, small). Split-step landings leave a
## faint scuff pair, jump landings a scuff under each foot. Ordinary steps leave nothing.
##
## Reads players and their leg IK, writes nothing back; lives under HitFx, never under a
## player's BodyPivot. Its own flat decal pool, so marks never cut a shockwave short. Game time:
## a pause holds every mark.

const FxSprites := preload("res://scripts/fx/fx_sprites.gd")

const HARD_FROM := 3.2          # m/s: a plant this soon after this speed can scuff
const HARD_SLOW := 0.7          # ... when the body is now under this share of that speed
const SKID_FROM := 4.2          # m/s: and from this speed it skids
const RUBBER := Color(0.17, 0.15, 0.14)
const SKID_TINT := Color(0.24, 0.21, 0.19)
const SCUFF_TEXEL := 0.02       # m per sheet texel (scuff: 16 texels = 0.32 m, a shoe)
const SKID_TEXEL := 0.024       # skid: 32 texels = 0.77 m
const MARK_HOLD := 2.2          # s a scuff stays before it fades
const MARK_FADE := 1.2
const PEAK_DECAY := 6.0         # m/s per s: how fast the remembered top speed falls
const POOL := 24

var marks: FxSprites
var played := {"scuff": 0, "skid": 0, "split": 0, "jump": 0}   # counts (tests, footwork_course)
var _fx                         # HitFx: settings (footwork_on) and stir_dust
var _game
var _players: Array = []
var _serials: Array = []        # per player [right, left]
var _peak: Array[float] = []
var _was_jumping: Array[bool] = []

func setup(game, hit_fx) -> void:
	_game = game
	_fx = hit_fx
	name = "FootworkFx"
	marks = FxSprites.new(POOL, true)
	marks.name = "FootMarks"
	add_child(marks)
	if _game != null and _game.has_method("get_players"):
		for player in _game.get_players(): track(player)

## Starts watching a player (setup does this for the match's players).
func track(player) -> void:
	_players.append(player)
	var leg = player.get("leg_ik") if player != null else null
	_serials.append([int(leg.right_contact_serial), int(leg.left_contact_serial)] if leg != null else [0, 0])
	_peak.append(0.0)
	_was_jumping.append(false)

func _process(delta: float) -> void:
	if delta <= 0.0: return
	var t0 := Time.get_ticks_usec()
	var on: bool = _fx == null or bool(_fx.footwork_on)
	for i in _players.size():
		var player = _players[i]
		if not is_instance_valid(player): continue
		var leg = player.get("leg_ik")
		if leg == null: continue
		var v: Vector3 = player.current_velocity
		var speed: float = Vector2(v.x, v.z).length()
		var peak: float = maxf(speed, _peak[i] - PEAK_DECAY * delta)
		var serial: Array = _serials[i]
		var r: int = int(leg.right_contact_serial)
		var l: int = int(leg.left_contact_serial)
		var right_down: bool = r != int(serial[0])
		var left_down: bool = l != int(serial[1])
		_serials[i] = [r, l]
		var jumping: bool = bool(player.get("is_jumping"))
		var landed_jump: bool = _was_jumping[i] and not jumping
		_was_jumping[i] = jumping
		if on:
			var feet: Array[Vector3] = [leg.right_foot_lock_pos, leg.left_foot_lock_pos]
			if landed_jump:
				for f in feet: _scuff(f, v, 1.1)
				played.jump += 1
				_note("jump", player, feet[0])
				if _fx != null: _fx.stir_dust(_mid(feet) + Vector3.UP * 0.4, 0.25)
			elif right_down and left_down and speed < 1.0:
				for f in feet: _scuff(f, v, 0.7, 0.5, 0.5)   # split-step landing: faint and short
				played.split += 1
				_note("split", player, feet[0])
			else:
				for side in 2:
					if not (right_down if side == 0 else left_down): continue
					if peak >= HARD_FROM and speed <= peak * HARD_SLOW:
						plant(feet[side], v, peak)
						_note("skid" if peak >= SKID_FROM else "scuff", player, feet[side])
						peak = speed   # one hard plant per stop
		_peak[i] = peak
	if on: PerfMonitor.record("fx_footwork", Time.get_ticks_usec() - t0)

## One perf note per mark (a few a rally): which kind, and how far from the body it landed.
func _note(kind: String, player, foot: Vector3) -> void:
	var body: Vector3 = player.global_position
	PerfMonitor.note("foot_mark", {"kind": kind, "off": snappedf(Vector2(foot.x - body.x, foot.z - body.z).length(), 0.01)})

## A hard plant at `foot`: a scuff, and from a sprint a skid streak behind it along the travel.
func plant(foot: Vector3, velocity: Vector3, from_speed: float) -> void:
	var way := Vector3(velocity.x, 0.0, velocity.z)
	_scuff(foot, way, 1.0)
	if from_speed >= SKID_FROM and way.length() > 0.05:
		var dir := way.normalized()
		marks.play("skid", _on_floor(foot - dir * 0.3), SKID_TINT, 20.0, SKID_TEXEL, MARK_HOLD, MARK_FADE, yaw_of(dir))
		played.skid += 1
		if _fx != null: _fx.stir_dust(foot + Vector3.UP * 0.3, 0.3)

func _scuff(foot: Vector3, velocity: Vector3, size: float, hold := MARK_HOLD, fade := MARK_FADE) -> void:
	var way := Vector3(velocity.x, 0.0, velocity.z)
	var yaw: float = yaw_of(way.normalized()) if way.length() > 0.05 else 0.0
	marks.play("scuff", _on_floor(foot), RUBBER, 20.0, SCUFF_TEXEL * size, hold, fade, yaw)
	played.scuff += 1

## The flat decal's turn about UP that lays its sheet x axis along `dir` (x/z).
static func yaw_of(dir: Vector3) -> float:
	return atan2(-dir.z, dir.x)

static func _on_floor(p: Vector3) -> Vector3:
	return Vector3(p.x, PickleballConstants.FLOOR_Y + 0.011, p.z)

static func _mid(feet: Array[Vector3]) -> Vector3:
	return (feet[0] + feet[1]) * 0.5
