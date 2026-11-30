extends RefCounted
## Hit light state (visual only; docs/EFFECTS_PLAN.md shared core 1). One light at a time: the
## latest paddle contact wins. Its place, colour and strength go to three global shader uniforms
## (shaders/hit_light.gdshaderinc) read by the player cards and the Club Court floor. Never the
## ball. Pure state + `step`, so tools/fx_tests.gd can drive it without a renderer.
##
## Flash limit (photosensitive players, plan "Rules"): at most STRONG_PER_SECOND strong flashes
## in any second; a light that would be the next one is cut to WEAK. A light under QUICK_GAP s
## after the previous one fires at half strength.

const STRONG := 0.5             # a light at or above this strength counts as a strong flash
const STRONG_PER_SECOND := 3
const WEAK := 0.3
const QUICK_GAP := 0.33         # s
const HOLE_RADIUS := 0.32       # m round the ball's foot point kept unlit on the floor

var strength := 0.0             # shown now
var radius := 1.0
var color := Color.WHITE
var at := Vector3.ZERO
var _peak := 0.0
var _life := 0.0
var _age := 0.0
var _last_fire := -INF
var _strong_times: Array[float] = []

## Start a light. `peak` 0..1, `seconds` (game time) until it is gone, `now` in real seconds
## (the flash limit). Returns the strength it really got after the flash limit.
func fire(where: Vector3, light_color: Color, peak: float, light_radius: float, seconds: float, now: float) -> float:
	if peak <= 0.0: return 0.0
	if now - _last_fire < QUICK_GAP: peak *= 0.5
	while not _strong_times.is_empty() and now - _strong_times[0] >= 1.0:
		_strong_times.pop_front()
	if peak >= STRONG:
		if _strong_times.size() >= STRONG_PER_SECOND: peak = WEAK
		else: _strong_times.append(now)
	_last_fire = now
	at = where
	color = light_color
	radius = light_radius
	_peak = peak
	_life = maxf(seconds, 0.01)
	_age = 0.0
	strength = peak
	return peak

## Grow the light that is playing (a tier known a little later). Never shrinks it, never
## passes the flash limit's cut.
func grow(peak: float, light_color: Color, light_radius: float, seconds: float) -> void:
	if strength <= 0.0 or peak <= _peak: return
	if _peak < STRONG and peak >= STRONG and _strong_times.size() >= STRONG_PER_SECOND: return
	_peak = peak
	color = light_color
	radius = maxf(radius, light_radius)
	_life = maxf(_life, seconds)
	strength = _peak * _fade()

func step(delta: float) -> void:
	if strength <= 0.0: return
	_age += delta
	strength = _peak * _fade()
	if _age >= _life: strength = 0.0

## Holds near the peak for the first HOLD_SHARE of the light's life, then eases out (a long,
## soft glow-down rather than a blink).
const HOLD_SHARE := 0.25
func _fade() -> float:
	var t: float = clampf((_age / _life - HOLD_SHARE) / (1.0 - HOLD_SHARE), 0.0, 1.0)
	var left: float = 1.0 - t
	return left * left * (3.0 - 2.0 * left) if t > 0.0 else 1.0

func clear() -> void:
	strength = 0.0
	_peak = 0.0

## Writes the uniforms. `ball_foot` = the ball's x/z (the floor hole).
func publish(ball_foot: Vector2) -> void:
	RenderingServer.global_shader_parameter_set("hit_light_pos", Vector4(at.x, at.y, at.z, radius))
	RenderingServer.global_shader_parameter_set("hit_light_col", Vector4(color.r, color.g, color.b, strength))
	RenderingServer.global_shader_parameter_set("hit_light_hole", Vector4(ball_foot.x, ball_foot.y, HOLE_RADIUS, 0.0))

static func publish_off() -> void:
	RenderingServer.global_shader_parameter_set("hit_light_col", Vector4(0.0, 0.0, 0.0, 0.0))
