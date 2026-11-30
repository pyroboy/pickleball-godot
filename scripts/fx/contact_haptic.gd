extends Node
## Contact vibration by shot tier (docs/FUN_PLAN.md B3.1): you feel every one of your own hits,
## soft for a dink, a firm tap for a drive, a full knock for a smash, and a double pulse on a
## PERFECT. Presentation only: it listens to MatchFeel.shot_struck (the rendered frame of each
## named hit, the same frame the hit light uses) and never touches gameplay.
## Setting gameplay.contact_vibration (default on). While it is on, the RELEASE buzz before the
## swing is softer (hit_timing_feedback.gd) so the two pulses don't blur into one.

const HitFx := preload("res://scripts/fx/hit_fx.gd")
const POWER_SPEED := 12.5          # m/s: a Crisp hit this fast is a power hit
const PERFECT_GAP_MS := 40         # between the two pulses of a PERFECT
## [duration ms, amplitude 0..1] per tier.
const PULSES := {
	"soft": [8, 0.35],
	"normal": [12, 0.5],
	"power": [18, 0.7],
	"big": [20, 1.0],
	"perfect": [12, 1.0],
}

var _game
var _clock := 0.0
var _perfect_at := -INF
var _last_hit_at := -INF
var _last_kind := ""
var _second_due := -1.0
## Who receives the pulses (tests swap it); [duration_ms, amplitude] per call.
var dispatch: Callable = Callable()
var fired: Array = []              # kinds sent this match (tests read it)
var human_override: Object = null  # tests: stands in for your player

static func pulse_kind(name_key: String, speed: float, perfect: bool) -> String:
	var tier: int = HitFx.tier_for(name_key, false, speed)
	if tier == HitFx.Tier.BIG: return "big"
	if tier == HitFx.Tier.QUIET or tier == HitFx.Tier.QUIET_PLUS: return "soft"
	return "power" if speed >= POWER_SPEED else "normal"

func setup(game, match_feel) -> void:
	_game = game
	name = "ContactHaptic"
	if match_feel != null and match_feel.has_signal("shot_struck"): match_feel.shot_struck.connect(_on_shot)
	var human = _human()
	if human != null and human.get("posture") != null and human.posture.has_signal("grade_flashed"):
		human.posture.grade_flashed.connect(_on_grade)

func _human():
	if human_override != null: return human_override
	return _game.get_human_actor() if _game != null and _game.has_method("get_human_actor") else null

func _process(delta: float) -> void:
	_clock += delta
	if _second_due >= 0.0 and _clock >= _second_due:
		_second_due = -1.0
		_send("perfect")

func _on_shot(hitter, name_key: String, speed: float, _at: Vector3) -> void:
	if hitter == null or hitter != _human(): return
	_last_hit_at = _clock
	_last_kind = pulse_kind(name_key, speed, false)
	_send(_last_kind)
	if _clock - _perfect_at <= HitFx.PERFECT_BEFORE:
		_perfect_at = -INF
		_second_due = _clock + PERFECT_GAP_MS / 1000.0

func _on_grade(grade: String) -> void:
	if grade != "PERFECT": return
	# The grade can land just after contact: add the second pulse then.
	if _clock - _last_hit_at <= HitFx.PERFECT_AFTER and _second_due < 0.0:
		_second_due = _clock + PERFECT_GAP_MS / 1000.0
		return
	_perfect_at = _clock

func _send(kind: String) -> void:
	if not enabled(): return
	fired.append(kind)
	var pulse: Array = PULSES[kind]
	if dispatch.is_valid():
		dispatch.call(int(pulse[0]), float(pulse[1]))
	elif OS.has_feature("mobile"):
		Input.vibrate_handheld(int(pulse[0]), float(pulse[1]))

static func enabled() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var settings: Node = tree.root.get_node_or_null("Settings") if tree != null else null
	return settings == null or bool(settings.call("get_value", "gameplay.contact_vibration", true))
