extends RefCounted
## Picks the match music's mood from what is happening on court. Pure logic, no nodes: the
## GameMusic autoload feeds it the match state and every paddle hit, then mixes the five stems
## of the match theme (tools/make_music.py) by the mood's row in MIX.
##
##   SERVE      the wait before a serve: keys only, muffled, a held breath
##   RALLY      the ball is live: bass and drums come in on the beat after the serve
##   DINK       two soft shots in a row near the kitchen: the drums step back and a kalimba
##              answers from side to side, like the ball crossing the net
##   HEAT       a long rally, or a hard hit (drive, speed-up, smash): the steel pan lead and horns
##   POINT      the point is over: the groove drops under the point jingle
##   BREAK      the walk back after it: a relaxed groove, the filter open again
##   MATCH_END  the match is over: keys only, quiet
##
## Only reads the match; never changes it.

enum Mood {OFF, SERVE, RALLY, DINK, HEAT, POINT, BREAK, MATCH_END}

const STEMS: = ["bed", "bass", "drums", "dink", "heat"]
const SILENT: = -80.0
## dB per stem, in STEMS order.
const MIX: = {
	Mood.OFF: [SILENT, SILENT, SILENT, SILENT, SILENT],
	Mood.SERVE: [0.0, -9.0, SILENT, SILENT, SILENT],
	Mood.RALLY: [0.0, 0.0, 0.0, SILENT, SILENT],
	Mood.DINK: [-2.0, -5.0, -16.0, 0.0, SILENT],
	Mood.HEAT: [0.0, 0.0, 0.0, SILENT, 0.0],
	Mood.POINT: [-4.0, -12.0, SILENT, SILENT, SILENT],
	Mood.BREAK: [0.0, -4.0, -11.0, SILENT, SILENT],
	Mood.MATCH_END: [-6.0, SILENT, SILENT, SILENT, SILENT],
}
## Low-pass on the Music bus per mood (Hz); 20 kHz means open.
const OPEN_HZ: = 20000.0
const CUTOFF: = {Mood.SERVE: 1400.0, Mood.POINT: 2600.0, Mood.MATCH_END: 3500.0}

const DINK_MAX_SPEED: = 8.5        # m/s just after contact: AI dinks leave at 5-8, drives at 12-20
const DINK_MAX_NET_DISTANCE: = 3.6 # contact within this of the net (kitchen line 2.13 + a step)
const DINKS_FOR_MOOD: = 2          # one soft shot is a drop; two in a row is a dink exchange
const HARD_HIT_SPEED: = 13.0       # a drive, speed-up or smash
const HARD_HIT_HOLD: = 3.0         # seconds a hard hit keeps the heat on
const HEAT_AFTER_SHOTS: = 8        # rally length that turns the heat on by itself
const POINT_HOLD: = 2.5            # seconds the groove stays down under the jingle and claps

# game.gd GameState
const WAITING: = 0
const SERVING: = 1
const PLAYING: = 2
const POINT_SCORED: = 3

var rally_shots: = 0
var dink_streak: = 0
var match_over: = false
var _last_hard_hit: = -100.0
var _point_at: = -1.0

## A paddle hit: the ball's speed just after contact and how far from the net it was struck.
func on_hit(speed: float, net_distance: float, now: float) -> void:
	rally_shots += 1
	var soft: = speed < DINK_MAX_SPEED and net_distance < DINK_MAX_NET_DISTANCE and rally_shots > 2
	dink_streak = dink_streak + 1 if soft else 0
	if speed >= HARD_HIT_SPEED: _last_hard_hit = now

func reset_rally() -> void:
	rally_shots = 0
	dink_streak = 0
	_last_hard_hit = -100.0

func mood(game_state: int, now: float) -> int:
	if match_over: return Mood.MATCH_END
	if game_state == POINT_SCORED:
		if _point_at < 0.0: _point_at = now
		return Mood.POINT if now - _point_at < POINT_HOLD else Mood.BREAK
	_point_at = -1.0
	if game_state != PLAYING:
		reset_rally()
		return Mood.SERVE
	# a speed-up out of a dink exchange is the big moment: the heat wins over the dink
	if now - _last_hard_hit < HARD_HIT_HOLD: return Mood.HEAT
	if dink_streak >= DINKS_FOR_MOOD: return Mood.DINK
	if rally_shots >= HEAT_AFTER_SHOTS: return Mood.HEAT
	return Mood.RALLY

static func cutoff_hz(m: int) -> float:
	return CUTOFF.get(m, OPEN_HZ)

static func mood_name(m: int) -> String:
	return Mood.keys()[m]
