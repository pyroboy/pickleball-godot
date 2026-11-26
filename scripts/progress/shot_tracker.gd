extends RefCounted
## Your own shots in one match (docs/GAME_INTERFACE_UPDATE.md Stage 4, the Shot book's counts):
## for every hit by your seat, its raw ShotNames key, whether your timing read for it was PERFECT,
## and whether it landed. Shared by MatchStats and the Stage 4 trial node. Signal-driven: no
## _process, nothing ticks while paused. No class_name: preload by path.
##
##   track(ball, you_actor_id, you_team, you_node := null)   connect to a ball (again = re-target)
##   note_timing(word)        game.human_timing_read; read for your next hit
##   point_ended(ending)      game.point_finished; settles a shot still in the air
##   reset()                  a new match
##   counts() -> {raw_key: {"used", "perfect", "landed"}}
##   signal shot_done(key, perfect, landed)   once per hit of yours, when it is settled
##
## Key: read synchronously in ball.actor_hit_paddle, when ball.get_meta("shot_profile") was set
## just before (scripts/game.gd's hit paths). profile.withheld_style wins when non-empty (set
## when a locked style was withheld); else ShotNames.classify(profile, velocity, was_volley,
## rally_hit, |your z|, ball height). The meta is never removed here: scripts/fx/match_feel.gd
## consumes it a frame later. Serves do not emit actor_hit_paddle, so they are not counted;
## the serve is rally hit 1, as in match_feel.gd.
## Landed: the ball's next event after your hit is a bounce inside the other team's court or a
## touch by the other team. A bounce out or on your side, a touch by your own team, or your own
## error ending the point is not landed. A ball that bounced in and then ended the point by your
## own error (a fault called on you) is not landed either.

signal shot_done(key: String, perfect: bool, landed: bool)

const ShotNames := preload("res://scripts/shot_names.gd")
const Court := preload("res://scripts/constants.gd")
## Endings that are your error when ending.actor is you.
const ERROR_ENDINGS := ["UNFORCED_ERROR", "FORCED_ERROR", "RULE_FAULT", "BODY_HIT"]
## A ball touching the line is in.
const LINE_MARGIN := Court.LINE_WIDTH

var _ball: Object = null
var _you_actor := -1
var _you_team := -1
var _you_node: Node = null
var _rally_hit := 1
var _last_word := ""
## The shot of yours still in the air: {key, perfect, other_sign: float, bounced_in: bool}.
var _pending: Dictionary = {}
var _counts: Dictionary = {}


func track(ball: Object, you_actor_id: int, you_team: int, you_node: Node = null) -> void:
	untrack()
	_ball = ball
	_you_actor = you_actor_id
	_you_team = you_team
	_you_node = you_node
	if ball == null: return
	if ball.has_signal("actor_hit_paddle"): ball.connect("actor_hit_paddle", _on_hit)
	if ball.has_signal("bounced"): ball.connect("bounced", _on_bounce)


func untrack() -> void:
	if _ball != null and is_instance_valid(_ball):
		if _ball.is_connected("actor_hit_paddle", _on_hit): _ball.disconnect("actor_hit_paddle", _on_hit)
		if _ball.is_connected("bounced", _on_bounce): _ball.disconnect("bounced", _on_bounce)
	_ball = null


func reset() -> void:
	_rally_hit = 1
	_last_word = ""
	_pending = {}
	_counts = {}


func counts() -> Dictionary:
	return _counts.duplicate(true)


func note_timing(word: String) -> void:
	_last_word = word.to_upper().strip_edges()


func point_ended(ending: Dictionary) -> void:
	if not _pending.is_empty():
		var yours := int(ending.get("actor", -1)) == _you_actor and ERROR_ENDINGS.has(str(ending.get("ending", "")))
		var landed := false
		if not yours:
			landed = bool(_pending.bounced_in) or int(ending.get("winner", -1)) == _you_team
		_settle(landed)
	_rally_hit = 1
	_last_word = ""


func _on_hit(actor_id: int, team_id: int, court_side: int) -> void:
	_rally_hit += 1
	if not _pending.is_empty():
		_settle(team_id != _you_team)
	if actor_id != _you_actor or _ball == null: return
	var key := _key_now()
	var perfect := _last_word == "PERFECT"
	_last_word = ""
	var entry: Dictionary = _counts.get(key, {"used": 0, "perfect": 0, "landed": 0})
	entry.used = int(entry.used) + 1
	if perfect: entry.perfect = int(entry.perfect) + 1
	_counts[key] = entry
	var other_sign := 0.0
	match court_side:
		0: other_sign = -1.0
		1: other_sign = 1.0
		_:
			var z: float = _ball.global_position.z if _ball is Node3D else 0.0
			other_sign = -signf(z) if absf(z) > 0.001 else 0.0
	_pending = {"key": key, "perfect": perfect, "other_sign": other_sign, "bounced_in": false}


func _key_now() -> String:
	var profile: Dictionary = {}
	if _ball.has_meta("shot_profile") and _ball.get_meta("shot_profile") is Dictionary:
		profile = _ball.get_meta("shot_profile")
	var withheld := str(profile.get("withheld_style", ""))
	if withheld != "": return withheld
	var at: Vector3 = _ball.global_position if _ball is Node3D else Vector3.ZERO
	var you_z := at.z
	if _you_node != null and is_instance_valid(_you_node) and _you_node is Node3D:
		you_z = (_you_node as Node3D).global_position.z
	var vel: Vector3 = _ball.get("linear_velocity") if _ball.get("linear_velocity") is Vector3 else Vector3.ZERO
	return ShotNames.classify(profile, vel, bool(_ball.get("was_volley")), _rally_hit, absf(you_z), at.y)


func _on_bounce(position: Vector3) -> void:
	if _pending.is_empty(): return
	if bool(_pending.bounced_in):
		_settle(true)   # bounced in, then again: nobody returned it
		return
	if in_other_court(position, float(_pending.other_sign)):
		_pending.bounced_in = true
	else:
		_settle(false)


## Inside the court half on the side `other_sign` (-1 = negative z, +1 = positive z), lines in.
static func in_other_court(position: Vector3, other_sign: float) -> bool:
	if other_sign == 0.0: return false
	if position.z * other_sign <= 0.0: return false
	return absf(position.x) <= Court.COURT_WIDTH * 0.5 + LINE_MARGIN and absf(position.z) <= Court.COURT_LENGTH * 0.5 + LINE_MARGIN


func _settle(landed: bool) -> void:
	var key := str(_pending.key)
	var perfect := bool(_pending.perfect)
	_pending = {}
	if landed:
		var entry: Dictionary = _counts.get(key, {"used": 0, "perfect": 0, "landed": 0})
		entry.landed = int(entry.landed) + 1
		_counts[key] = entry
	shot_done.emit(key, perfect, landed)
