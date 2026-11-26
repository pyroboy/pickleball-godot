extends RefCounted
## Shot styles (docs/SHOT_STYLES_PLAN.md): the named shots laid over the contact poses.
##
## The 21 contact poses (data/postures 00-20) decide WHERE the paddle meets the ball. A style
## decides HOW the swing looks and what spin it puts on the ball: its own Wind-up and Finish.
## Each style with a `parent` has an editable pose file (data/postures/30+, zone-less, so the
## contact planner never picks it). The game plays the DIFFERENCE between that file and its
## parent pose on whatever contact pose the ball asked for: how much longer or shorter the
## wind-up and finish are, which way they point, how the body is shaped at those keys, and how
## long the finish lasts. An unedited copy of the parent therefore changes nothing.
##
## Picked once per stroke from the situation (pick) and the hitter's trait; never from spin, so
## the spin a style asks for cannot change the pick.

const SPIN_KEEP := -1
const FLAT := 0
const TOPSPIN := 1
const SLICE := 2

## Hitter traits are a bit mask (player_traits.gd): 0 = by situation only.
const Traits := preload("res://scripts/player_traits.gd")
const MIX := 0
const ROLL := 1 << 0
const CUT := 1 << 1
const PLAIN := 1 << 2

## key -> [pose id (-1: name only, plays the contact pose's own keys), parent pose id, shown name, spin for name-only styles, colour].
## A style with a pose file keeps its trigger and its ball effect IN that file (posture_definition.gd
## "Shot Style" group: style_kind, style_height_min ... style_effect_strength), editable in Pose Studio.
const STYLES := {
	"DEEP_RETURN": [30, 0, "DEEP RETURN", SPIN_KEEP, "d7e6f2"],
	"CHIP_RETURN": [31, 0, "CHIP RETURN", SPIN_KEEP, "d7e6f2"],
	"DROP_SHOT": [34, 13, "DROP", SPIN_KEEP, "7dff9a"],
	"DRIP": [35, 13, "DRIP", SPIN_KEEP, "ffd24a"],
	"PASSING": [36, 0, "PASSING SHOT", SPIN_KEEP, "ffd24a"],
	"HALF_VOLLEY": [37, 5, "HALF-VOLLEY", SPIN_KEEP, "c9b8ff"],
	"TOPSPIN_LOB": [38, 5, "TOPSPIN LOB", SPIN_KEEP, "6ec8ff"],
	"DEFENSIVE_LOB": [39, 5, "DEFENSIVE LOB", SPIN_KEEP, "6ec8ff"],
	"PUSH_DINK": [40, 13, "PUSH DINK", SPIN_KEEP, "7dff9a"],
	"LIFT_DINK": [41, 5, "LIFT DINK", SPIN_KEEP, "7dff9a"],
	"ROLL_DINK": [42, 13, "ROLL DINK", SPIN_KEEP, "7dff9a"],
	"SLICE_DINK": [43, 13, "SLICE DINK", SPIN_KEEP, "7dff9a"],
	"DINK_VOLLEY": [44, 1, "DINK VOLLEY", SPIN_KEEP, "7dff9a"],
	"PUNCH": [50, 1, "PUNCH VOLLEY", SPIN_KEEP, "ffb347"],
	"BLOCK": [51, 1, "BLOCK", SPIN_KEEP, "9ad7ff"],
	"RESET": [52, 15, "RESET", SPIN_KEEP, "9ff0d0"],
	"DROP_VOLLEY": [53, 1, "DROP VOLLEY", SPIN_KEEP, "9ff0d0"],
	"ROLL_VOLLEY": [54, 13, "ROLL VOLLEY", SPIN_KEEP, "ffb347"],
	"SWINGING_VOLLEY": [55, 0, "SWINGING VOLLEY", SPIN_KEEP, "ffb347"],
	"SPEED_UP": [56, 1, "SPEED-UP", SPIN_KEEP, "ffb347"],
	"FLICK": [57, 1, "FLICK", SPIN_KEEP, "ffb347"],
	"COUNTER": [58, 1, "COUNTER", SPIN_KEEP, "ff8f5a"],
	"SLICE_OVERHEAD": [64, 4, "SLICE OVERHEAD", SPIN_KEEP, "ff5a4a"],
	"POACH": [66, 0, "POACH", SPIN_KEEP, "ff7ad9"],
	"CHICKEN_WING": [67, 1, "CHICKEN WING", SPIN_KEEP, "ffa0a0"],
	"SCORPION": [68, 1, "SCORPION", SPIN_KEEP, "ff7ad9"],
	"ATP": [69, 10, "AROUND THE POST", SPIN_KEEP, "ff7ad9"],
	# Name only: the contact pose's own keys already are this shot.
	"DRIVE": [-1, -1, "DRIVE", TOPSPIN, "ffd24a"],
	"TWOEY_DRIVE": [-1, -1, "TWOEY DRIVE", TOPSPIN, "ffd24a"],
	"TWOEY_DINK": [-1, -1, "TWOEY DINK", TOPSPIN, "7dff9a"],
	"OVERHEAD_SMASH": [-1, -1, "SMASH", SPIN_KEEP, "ff5a4a"],
	"BACKHAND_OVERHEAD": [-1, -1, "BACKHAND OVERHEAD", SPIN_KEEP, "ff5a4a"],   # contact pose 70 (its own reach zone)
	"TWEENER": [-1, -1, "TWEENER", SPIN_KEEP, "ff7ad9"],                       # contact pose 71 (ball behind the body, between the legs)
	"BEHIND_THE_BACK": [-1, -1, "BEHIND THE BACK", SPIN_KEEP, "ff7ad9"],       # contact pose 72 (ball behind the paddle-side hip)
}
## Shot kinds a trigger can ask for (the pose's style_kind, 0 = any).
enum Kind {ANY, SOFT, HARD, RETURN, LOB, PRESSURE_LOB, SMASH, POACH, BODY}
const BACKHAND_OVERHEAD_POSE := 70
## Ball effect sizes at style_speed / style_arc = 1 and strength = 1.
const SPEED_FULL := 0.25    # of a full hold
const ARC_FULL := 0.5       # of the solver's arc range (-0.5 .. 0.5); 0.2 barely moved the flight (bench shots_v1)
const BODY_BALL_MAX_HEIGHT := 1.9
## Limits on how far a style may bend a contact pose's own Wind-up / Finish (bench shots_v1: a
## reset shrank small wind-ups to a few centimetres, which read as jitter, 25% wobbly wind-ups).
const KEY_MIN_LENGTH := 0.2    # m: a key is never shrunk below this (or its own length, if shorter)
const KEY_MAX_GROWN := 1.1     # m: a key is never grown beyond this (or its own length, if longer)
const KEY_MAX_TURN_DEG := 40.0 # a key's direction never turns more than this from the pose's own
const FAVOURED_BONUS := 10  # priority a favoured player's style gains

static func exists(key: String) -> bool:
	return STYLES.has(key)

static func display(key: String) -> String:
	return str(STYLES[key][2]) if STYLES.has(key) else ""

static func color(key: String) -> Color:
	return Color(str(STYLES[key][4])) if STYLES.has(key) else Color.WHITE

static func _def(key: String) -> PostureDefinition:
	if not STYLES.has(key) or int(STYLES[key][0]) < 0: return null
	return PostureLibrary.instance().get_def(int(STYLES[key][0]))

## The spin mode a style puts on the ball (ShotProfile.Mode), or `fallback` when it has no say
## (no style, "keep the planned spin", or effect strength 0).
static func spin_mode(key: String, fallback: int) -> int:
	if not STYLES.has(key) or not preload("res://scripts/gameplay_tuning.gd").SHOT_STYLE_SPIN: return fallback
	var def: PostureDefinition = _def(key)
	if def != null:
		return fallback if def.style_spin <= 0 or def.style_effect_strength <= 0.0 else def.style_spin - 1
	var spin: int = int(STYLES[key][3])
	return fallback if spin == SPIN_KEEP else spin

## The ball effect of a style for the launch solver (shot_physics.style_effect): how much harder
## or softer (as hold), how much higher or flatter, and how much spin. {} = none.
static func effect(key: String) -> Dictionary:
	if not preload("res://scripts/gameplay_tuning.gd").SHOT_STYLE_SPIN: return {}
	var def: PostureDefinition = _def(key)
	if def == null or def.style_effect_strength <= 0.0: return {}
	var strength: float = clampf(def.style_effect_strength, 0.0, 2.0)
	return {"charge_add": def.style_speed * SPEED_FULL * strength, "arc_add": def.style_arc * ARC_FULL * strength,
		"spin_scale": maxf(0.0, lerpf(1.0, def.style_spin_amount, strength))}


## Every style pose whose trigger fits this situation, best first: [[key, score], ...]. The first
## one plays. kind: Kind; zone: 1 kitchen, 2 mid-court, 3 back; side: 1 paddle, 2 backhand, 3 body.
## Also the Pose Studio situation tester.
static func candidates(kind: int, volley: bool, zone: int, side: int, outside_post: bool, h: float, pace: float, charge: float, wide: float, hitter_trait: int) -> Array:
	var out: Array = []
	for key in _file_keys():
		var def: PostureDefinition = _def(key)
		if def == null or def.style_trigger != 0 or key == "HALF_VOLLEY": continue
		if def.style_kind == Kind.ANY and kind in [Kind.RETURN, Kind.LOB, Kind.PRESSURE_LOB, Kind.SMASH, Kind.BODY]: continue   # "any" = any ordinary soft or hard shot
		if def.style_kind == Kind.HARD and kind == Kind.POACH: pass   # a poach is still a hard shot for the ordinary styles
		elif def.style_kind != Kind.ANY and def.style_kind != kind: continue
		if def.style_air != 0 and (def.style_air == 1) != volley: continue
		if def.style_zone == 5:
			if not outside_post: continue
		elif def.style_zone != 0 and def.style_zone != zone and not (def.style_zone == 4 and zone != 1): continue
		if def.style_side != 0 and def.style_side != side: continue
		var favoured: bool = Traits.has(hitter_trait, def.style_favoured_by)
		if def.style_only_favoured == 1 and not favoured: continue
		if h < def.style_height_min or h > def.style_height_max: continue
		if pace < def.style_pace_min or pace > def.style_pace_max: continue
		if charge < def.style_charge_min or charge > def.style_charge_max: continue
		if wide < def.style_aim_wide_min: continue
		out.append([key, def.style_priority + (FAVOURED_BONUS if favoured else 0)])
	# Highest score first; equal scores keep pose id order (sort_custom is not stable: break ties by id).
	out.sort_custom(func(x, y): return x[1] > y[1] or (x[1] == y[1] and int(STYLES[x[0]][0]) < int(STYLES[y[0]][0])))
	return out

## The style for one stroke, "" for none. `base` is the contact pose, `c` the motion context
## being committed (shot_motion_context.gd: its "profile" is already set), `hitter_trait` one of
## a player_traits.gd mask.
## The situation is read here (who hits, from where, how high the ball is met, how fast it
## arrives, tap or hold); WHICH style answers it is in the style poses' own trigger fields:
## every style whose conditions fit is a candidate and the highest priority plays. Never reads spin.
static func pick(base: PostureDefinition, c: Dictionary, hitter_trait: int) -> String:
	if not preload("res://scripts/gameplay_tuning.gd").SHOT_STYLES_ON or base == null: return ""
	var shot_type: String = str(c.get("shot_type", ""))
	var tactic: String = str(c.get("tactic", ""))
	var intent: String = str(c.get("shot_intent", "AUTO"))
	var profile: String = str(c.get("profile", "LEGACY"))
	if shot_type == "SERVE" or tactic == "SERVE" or base.posture_id in [8, 9, 20]: return ""
	if base.posture_id == BACKHAND_OVERHEAD_POSE: return "BACKHAND_OVERHEAD" if profile == "SMASH" else ""
	if base.posture_id == 71: return "TWEENER"
	if base.posture_id == 72: return "BEHIND_THE_BACK"
	if base.posture_id >= 30: return ""
	var h: float = float(c.get("contact_height", 1.0))
	var pace: float = float(c.get("incoming_speed", 0.0))
	var charge: float = float(c.get("charge", 0.5))
	var volley: bool = bool(c.get("is_volley", false))
	var kitchen: bool = bool(c.get("near_kitchen", false))
	var depth: float = float(c.get("depth", 6.0))
	var wide: float = absf(Vector3(c.get("target", Vector3.ZERO)).x)
	var two_hand: bool = base.family == 1 and base.left_hand_mode == 1
	var soft: bool = intent == "DROP" or tactic in ["DINK", "DROP", "RESET"] or shot_type in ["DINK", "DROP"]
	var kind: int = Kind.SOFT if soft else Kind.HARD
	var local: Vector3 = c.get("contact_local", Vector3(0.4, h, 0.5))
	var side: int = 1 if local.x > 0.12 else (2 if local.x < -0.12 else 3)
	# Body ball: fast, at the body, no room in front (the jammed block's own rule, up to head height).
	# Never above head height and never an overhead put-away: those are smashes (bench shots_v1:
	# "scorpions" were being hit at 2 m).
	var body_ball: bool = profile == "JAMMED" or (volley and profile != "SMASH" and absf(local.x) <= 0.3 and pace >= 6.0 and local.z <= 0.6 and h >= 0.4 and h <= BODY_BALL_MAX_HEIGHT)
	if body_ball:
		kind = Kind.BODY
	elif base.family == 3:
		if profile != "SMASH": return ""
		kind = Kind.SMASH
	elif profile == "OFFENSIVE_LOB":
		kind = Kind.PRESSURE_LOB if bool(c.get("lob_retrieval", false)) or bool(c.get("ball_behind", false)) or pace >= 8.0 or h <= 0.45 else Kind.LOB
	elif profile == "HALF_VOLLEY":
		var half: PostureDefinition = _def("HALF_VOLLEY")
		return "HALF_VOLLEY" if half != null and half.style_trigger == 0 else ""
	elif tactic == "RETURN" or shot_type == "RETURN":
		kind = Kind.RETURN
	# A poach: a hard ball taken on the partner's side of the pair (rally_motion_context "poach").
	if bool(c.get("poach", false)) and kind == Kind.HARD: kind = Kind.POACH
	# Two-handed poses already are their own shot: name only.
	if two_hand and kind == Kind.SOFT and kitchen and not volley: return "TWOEY_DINK"
	if two_hand and kind == Kind.HARD and not volley and not kitchen and (tactic == "DRIVE" or charge >= 0.58): return "TWOEY_DRIVE"
	var zone: int = 1 if kitchen else (2 if depth <= 5.2 else 3)
	var ranked: Array = candidates(kind, volley, zone, side, bool(c.get("outside_post", false)), h, pace, charge, wide, hitter_trait)
	var best: String = str(ranked[0][0]) if ranked.size() > 0 else ""
	if best != "": return best
	if kind == Kind.BODY: return ""   # no body-ball style fits: the jammed block's own look
	if kind == Kind.SMASH: return "OVERHEAD_SMASH"
	return "DRIVE" if kind == Kind.HARD and not volley and (tactic == "DRIVE" or charge >= 0.58) else ""

## One plain sentence for a style pose: when it plays and what it does to the ball (Pose Studio).
static func describe(def: PostureDefinition) -> String:
	if def == null: return ""
	if def.style_trigger != 0: return "Trigger off: this style never plays."
	var kinds := ["Any ordinary shot", "Soft shot (tap)", "Hard shot (hold)", "Return of serve", "Lob", "Lob under pressure", "Smash", "Poach on the partner's side", "Fast ball at the body"]
	var parts: PackedStringArray = [kinds[clampi(def.style_kind, 0, kinds.size() - 1)]]
	if def.style_air != 0: parts.append("in the air" if def.style_air == 1 else "after the bounce")
	if def.style_zone != 0: parts.append(["", "at the kitchen", "from mid-court", "from the back", "off the kitchen line", "from outside the net post"][clampi(def.style_zone, 0, 5)])
	if def.style_side != 0: parts.append(["", "met on the paddle side", "met on the backhand side", "met at the body"][clampi(def.style_side, 0, 3)])
	if def.style_height_min > 0.001 or def.style_height_max < 2.999: parts.append("ball met %s" % _range_text(def.style_height_min, def.style_height_max, 0.0, 3.0, "m"))
	if def.style_pace_min > 0.001 or def.style_pace_max < 29.99: parts.append("arriving at %s" % _range_text(def.style_pace_min, def.style_pace_max, 0.0, 30.0, "m/s"))
	if def.style_charge_min > 0.001 or def.style_charge_max < 0.999: parts.append("hold %s" % _range_text(def.style_charge_min * 100.0, def.style_charge_max * 100.0, 0.0, 100.0, "%"))
	if def.style_aim_wide_min > 0.001: parts.append("aimed %.1f m or more from the centre line" % def.style_aim_wide_min)
	var text: String = ", ".join(parts) + "."
	if def.style_favoured_by > 0 and def.style_favoured_by < Traits.NAMES.size():
		text += (" Only %ss play it." if def.style_only_favoured == 1 else " Favoured by %ss.") % str(Traits.NAMES[def.style_favoured_by]).to_lower()
	text += " Priority %d." % def.style_priority
	var ball: PackedStringArray = []
	if def.style_effect_strength <= 0.0: ball.append("no ball effect")
	else:
		if def.style_spin > 0: ball.append(["", "flat", "topspin", "slice"][clampi(def.style_spin, 0, 3)] + (" x%.1f" % def.style_spin_amount if not is_equal_approx(def.style_spin_amount, 1.0) else ""))
		if absf(def.style_speed) > 0.005: ball.append("harder" if def.style_speed > 0.0 else "softer")
		if absf(def.style_arc) > 0.005: ball.append("higher" if def.style_arc > 0.0 else "flatter")
		if not is_equal_approx(def.style_effect_strength, 1.0): ball.append("strength %.1f" % def.style_effect_strength)
	return text + (" Ball: " + ", ".join(ball) + "." if ball.size() > 0 else " Ball: as planned.")

static func _range_text(low: float, high: float, floor_v: float, ceil_v: float, unit: String) -> String:
	var f: String = "%.0f" if unit == "%" else "%.2f"
	if low <= floor_v + 0.001: return (f + " %s or lower") % [high, unit]
	if high >= ceil_v - 0.001: return (f + " %s or higher") % [low, unit]
	return (f + " to " + f + " %s") % [low, high, unit]

static var _keys: Array = []
## Styles with a pose file, in pose id order (the first of equal scores wins).
static func _file_keys() -> Array:
	if _keys.is_empty():
		for key in STYLES:
			if int(STYLES[key][0]) >= 0: _keys.append(key)
		_keys.sort_custom(func(a, b): return int(STYLES[a][0]) < int(STYLES[b][0]))
	return _keys

# ---------------------------------------------------------------- playing a style on a contact pose

## Body fields of the Wind-up / Finish keys a style carries over (added as a difference).
const BODY_ADD := ["crouch_amount", "weight_shift", "torso_pitch_deg", "body_pitch_deg", "stance_width", "front_foot_forward", "head_pitch_deg"]
## Same, but mirrored when the contact pose is on the other side of the body than the parent.
const BODY_TURN := ["body_yaw_deg", "hip_yaw_deg", "torso_yaw_deg", "torso_roll_deg", "body_roll_deg"]
const MEMO_MAX := 96
static var _memo: Dictionary = {}

## The contact pose with the style in `motion_context` played on it; `base` itself when there
## is none. The result is shared and read-only (one object per contact pose and style).
static func styled_for(base: PostureDefinition, motion_context: Dictionary) -> PostureDefinition:
	if motion_context.is_empty() or base == null: return base
	var key: String = str(motion_context.get("style", ""))
	return styled(base, key) if key != "" else base

## Proof that styles reach the drawn swing (tools/shot_style_play_check.gd): per style key, how
## many swing samples were built from a styled pose, split into wind-up side (progress < 0.5),
## contact (0.5) and finish side, plus the held wind-up. Counting only; nothing reads it in play.
static var played: Dictionary = {}
static func count_played(base: PostureDefinition, progress: float) -> void:
	if base == null or not base.has_meta("shot_style"): return
	var key: String = str(base.get_meta("shot_style"))
	if not played.has(key): played[key] = [0, 0, 0, 0]
	played[key][3 if progress < 0.0 else (0 if progress < 0.499 else (1 if progress <= 0.501 else 2))] += 1

static func styled(base: PostureDefinition, key: String) -> PostureDefinition:
	if not STYLES.has(key) or int(STYLES[key][0]) < 0 or base.has_meta("shot_style"): return base
	var library = PostureLibrary.instance()
	var style: PostureDefinition = library.get_def(int(STYLES[key][0]))
	var parent: PostureDefinition = library.get_def(int(STYLES[key][1]))
	if style == null or parent == null or base.posture_id == style.posture_id: return base
	var memo_key: Array = [base.get_instance_id(), key]
	var signature: float = base.content_signature() + style.content_signature() * 1.37 + parent.content_signature() * 0.61 + _keys_signature(style)
	var entry = _memo.get(memo_key)
	if entry != null and entry[1] == signature: return entry[0]
	var out: PostureDefinition = _build(base, style, parent)
	out.set_meta("shot_style", key)
	if _memo.size() >= MEMO_MAX: _memo.clear()
	_memo[memo_key] = [out, signature]
	return out

## The keyframes are sub-resources: content_signature() does not see edits inside them.
static func _keys_signature(style: PostureDefinition) -> float:
	var sum: float = 0.0
	for body in [style.windup_body, style.follow_through_body]:
		if body == null or not "values" in body: continue
		for field in BODY_ADD + BODY_TURN:
			var value = body.values.get(field)
			if value is float or value is int: sum += float(value) * 0.731
	return sum

static func _side(def: PostureDefinition) -> float:
	return -1.0 if def.family == 1 else 1.0

static func _build(base: PostureDefinition, style: PostureDefinition, parent: PostureDefinition) -> PostureDefinition:
	var out: PostureDefinition = base.duplicate(true)
	var mirror: float = _side(base) * _side(parent)   # -1: the style was made on the other side of the body
	out.charge_paddle_offset = _carry_offset(base.charge_paddle_offset, style.charge_paddle_offset, parent.charge_paddle_offset, mirror)
	out.ft_paddle_offset = _carry_offset(base.ft_paddle_offset, style.ft_paddle_offset, parent.ft_paddle_offset, mirror)
	out.charge_paddle_rotation_deg = base.charge_paddle_rotation_deg + _turned(style.charge_paddle_rotation_deg - parent.charge_paddle_rotation_deg, mirror)
	out.ft_paddle_rotation_deg = base.ft_paddle_rotation_deg + _turned(style.ft_paddle_rotation_deg - parent.ft_paddle_rotation_deg, mirror)
	out.charge_body_rotation_deg = base.charge_body_rotation_deg + (style.charge_body_rotation_deg - parent.charge_body_rotation_deg) * mirror
	out.charge_hip_coil_deg = base.charge_hip_coil_deg + (style.charge_hip_coil_deg - parent.charge_hip_coil_deg) * mirror
	out.ft_hip_uncoil_deg = base.ft_hip_uncoil_deg + (style.ft_hip_uncoil_deg - parent.ft_hip_uncoil_deg) * mirror
	out.charge_back_foot_load = clampf(base.charge_back_foot_load + style.charge_back_foot_load - parent.charge_back_foot_load, 0.0, 1.0)
	out.ft_front_foot_load = clampf(base.ft_front_foot_load + style.ft_front_foot_load - parent.ft_front_foot_load, 0.0, 1.0)
	# Only the part of the stroke after contact changes length: the time to contact stays the
	# contact pose's own (charge_duration, ft_duration_strike), so hitting the ball is unchanged.
	out.ft_duration_sweep = base.ft_duration_sweep * _ratio(style.ft_duration_sweep, parent.ft_duration_sweep)
	out.ft_duration_settle = base.ft_duration_settle * _ratio(style.ft_duration_settle, parent.ft_duration_settle)
	out.ft_duration_hold = base.ft_duration_hold * _ratio(style.ft_duration_hold, parent.ft_duration_hold)
	if style.style_contact_body == 1:
		# The style's own body at contact too (a scorpion squats under the ball). The paddle still
		# goes to the ball: only how low and how bent the body is changes.
		out.crouch_amount = clampf(base.crouch_amount + style.crouch_amount - parent.crouch_amount, 0.0, 0.75)
		out.torso_pitch_deg = base.torso_pitch_deg + style.torso_pitch_deg - parent.torso_pitch_deg
	_carry_body(out.windup_body, style.windup_body, parent.windup_body, mirror)
	_carry_body(out.follow_through_body, style.follow_through_body, parent.follow_through_body, mirror)
	return out

static func _ratio(a: float, b: float) -> float:
	return clampf(a / b, 0.4, 2.5) if b > 0.01 and a > 0.0 else 1.0

## A paddle key offset (m: forehand side, up, forward) carried from the parent to another pose:
## its length changes by the same ratio and its direction by the same turn, so a "shorter,
## higher finish" stays that on a pose whose own finish is half the size.
static func _carry_offset(own: Vector3, styled: Vector3, parent: Vector3, mirror: float) -> Vector3:
	var shift: Vector3 = styled - parent
	if shift.length() < 0.0005: return own
	if own.is_equal_approx(parent): return Vector3(styled.x * (1.0 if mirror > 0.0 else -1.0), styled.y, styled.z) if mirror < 0.0 else styled   # on its own parent: exactly as edited
	if parent.length() < 0.05 or own.length() < 0.05 or styled.length() < 0.01:
		return own + Vector3(shift.x * mirror, shift.y, shift.z)
	var length: float = own.length() * clampf(styled.length() / parent.length(), 0.2, 2.5)
	if length < own.length(): length = maxf(length, minf(own.length(), KEY_MIN_LENGTH))
	else: length = minf(length, maxf(own.length(), KEY_MAX_GROWN))
	var turn: Vector3 = styled.normalized() - parent.normalized()
	var own_dir: Vector3 = own.normalized()
	var direction: Vector3 = own_dir + Vector3(turn.x * mirror, turn.y, turn.z)
	if direction.length() < 0.05: return own_dir * length
	direction = direction.normalized()
	var angle: float = own_dir.angle_to(direction)
	var limit: float = deg_to_rad(KEY_MAX_TURN_DEG)
	if angle > limit: direction = own_dir.slerp(direction, limit / angle).normalized()
	return direction * length

## Paddle rotation difference (pitch, yaw, roll in degrees): yaw and roll flip on the other side.
static func _turned(delta: Vector3, mirror: float) -> Vector3:
	return Vector3(delta.x, delta.y * mirror, delta.z * mirror)

static func _carry_body(own, styled, parent, mirror: float) -> void:
	if own == null or styled == null or parent == null or not "values" in own: return
	for field in BODY_ADD:
		_carry_field(own, styled, parent, field, 1.0)
	for field in BODY_TURN:
		_carry_field(own, styled, parent, field, mirror)

static func _carry_field(own, styled, parent, field: String, sign: float) -> void:
	var a = styled.values.get(field)
	var b = parent.values.get(field)
	var base = own.values.get(field)
	if not (a is float or a is int) or not (b is float or b is int) or not (base is float or base is int): return
	if is_equal_approx(float(a), float(b)): return
	own.values[field] = float(base) + (float(a) - float(b)) * sign
