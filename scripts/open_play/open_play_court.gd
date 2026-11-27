extends RefCounted
## The smallest open play court (docs/GAME_INTERFACE_UPDATE.md, Stage 2): one court, six AI
## regulars, the rule "winners stay and split". Pure logic and data: no nodes, no screens, no
## saving. The court lives for the app session only (`current()`). Stage 3 adds each regular's
## AI level and a Rated / Rec court flag (`set_rated`, default Rec) that the lineup carries; the
## rating maths itself is scripts/progress/pupr.gd.
##
## Model: `on_court()` is the game on court now (or the next one to play). Games you are not in
## are played by `play_unseen_games()` with drawn scores; when the four on court include you,
## `next_game_has_you()` is true, the match is played in game.gd, and `record_result()` applies
## the rule. Others preload this file by path (no class_name).
##
## Stage 4 adds the second court rule, the challenge court (King of the Court): the winning pair
## stays together until beaten, the next two from the rack come on as a pair. `set_rule`; the
## default RULE_SPLIT plays and draws exactly as before.

const Styles := preload("res://scripts/ai_playing_styles.gd")
const SELF_PATH := "res://scripts/open_play/open_play_court.gd"
const REGULARS_PATH := "res://data/open_play/regulars.json"
## Written later by package s2-round-robin: {"version":1,"ratings":{id: float}}.
const RATINGS_PATH := "res://data/open_play/regular_ratings.json"

const YOU := "you"
const DEFAULT_RATING := 3.0
const TARGET_SCORE := 7
const WIN_BY := 2
const RESULTS_KEPT := 5
const MAX_GAMES_IN_A_ROW := 2
## Match formats: 0 = full game to 11 (private game, today's PLAY DOUBLES), 1 = side-out to 7,
## 2 = rally scoring to 7.
const FORMAT_FULL := 0
const FORMAT_SIDE_OUT := 1
const FORMAT_RALLY := 2
const RALLY_CAP := 5000
## AI level per regular (Stage 3, "AI skill per player"): 0 Easy, 1 Medium, 2 Hard. A missing or
## bad value in regulars.json reads as LEVEL_EASY.
const LEVEL_EASY := 0
const LEVEL_MEDIUM := 1
const LEVEL_HARD := 2
## Court rules (Stage 4): split = winners stay and split, two games at most (default, today);
## challenge = King of the Court, the winners stay together until beaten.
const RULE_SPLIT := 0
const RULE_CHALLENGE := 1

const WORDS := {
	"court": "Court 1",
	"rule": "Winners stay and split",
	"rule_challenge": "Challenge court",
	"you_name": "You",
}

static var session: RefCounted = null

var _rng := RandomNumberGenerator.new()
var _regulars: Array = []          # dicts from regulars.json, with rating
var _by_id: Dictionary = {}        # id -> player dict (regulars and you)
var _rack: Array = []              # ids waiting, front plays next
var _court: Dictionary = {"team_a": [], "team_b": []}
var _stayers: Array = []           # winners who stayed on from the last game
var _streak: Dictionary = {}       # id -> games played in a row
var _results: Array = []           # last RESULTS_KEPT results
var _games_played := 0
var _format := FORMAT_SIDE_OUT
var _rated := false                # Rated court (Stage 3); off = Rec court, today's open play
var _rule := RULE_SPLIT
var _reign: Dictionary = {}        # challenge court: {"team": [ids], "games": n}
var _best_reign := 0               # your longest reign this session (games in a row on top)


static func current() -> RefCounted:
	if session == null:
		session = load(SELF_PATH).new()
	return session


static func reset_session() -> void:
	session = null


func _init(rng_seed: int = -1, ratings_path: String = RATINGS_PATH) -> void:
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	var ratings := _load_ratings(ratings_path)
	for entry in _load_regulars():
		var player: Dictionary = entry.duplicate(true)
		player.rating = float(ratings.get(player.id, DEFAULT_RATING))
		player.is_ai = true
		_regulars.append(player)
		_by_id[player.id] = player
	_by_id[YOU] = {"id": YOU, "name": WORDS.you_name, "look": "", "style": 0, "level": LEVEL_EASY,
		"rating": DEFAULT_RATING, "is_ai": false}
	var ids := _shuffled(_regulars.map(func(p): return p.id))
	var first := ids.slice(0, 4)
	_rack = ids.slice(4)
	for id in ids:
		_streak[id] = 0
	if first.size() == 4:
		_court = _pair(first, [])


# --- Data ---------------------------------------------------------------------------------

static func _load_regulars() -> Array:
	var text := FileAccess.get_file_as_string(REGULARS_PATH)
	var data: Variant = JSON.parse_string(text) if not text.is_empty() else null
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("regulars")) != TYPE_ARRAY:
		push_error("open play: cannot read %s" % REGULARS_PATH)
		return []
	var out: Array = []
	for entry in data.regulars:
		if typeof(entry) != TYPE_DICTIONARY or str(entry.get("id", "")).is_empty():
			continue
		out.append({"id": str(entry.id), "name": str(entry.get("name", entry.id)),
			"look": str(entry.get("look", "")), "style": Styles.valid_id(int(entry.get("style", 0))),
			"level": valid_level(entry.get("level", LEVEL_EASY))})
	return out


## A whole number 0..2 (JSON numbers arrive as floats); anything else is LEVEL_EASY.
static func valid_level(value: Variant) -> int:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return LEVEL_EASY
	var f := float(value)
	if f != floorf(f) or f < LEVEL_EASY or f > LEVEL_HARD:
		return LEVEL_EASY
	return int(f)


static func _load_ratings(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("ratings")) != TYPE_DICTIONARY:
		return {}
	var out: Dictionary = {}
	for id in data.ratings:
		var value: Variant = data.ratings[id]
		if typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT:
			out[str(id)] = float(value)
	return out


func regulars() -> Array:
	var out: Array = []
	for p in _regulars:
		out.append({"id": p.id, "name": p.name, "look": p.look, "style": p.style,
			"style_name": Styles.NAMES[Styles.valid_id(p.style)], "level": p.level, "rating": p.rating,
			"is_ai": true})
	return out


# --- The rack and the court --------------------------------------------------------------

func paddle_in() -> void:
	if is_paddle_in():
		return
	_rack.append(YOU)
	_streak[YOU] = 0


func is_paddle_in() -> bool:
	return _rack.has(YOU) or _on_court_ids().has(YOU)


func rack() -> Array:
	return _rack.duplicate()


func on_court() -> Dictionary:
	return {"team_a": _court.team_a.duplicate(), "team_b": _court.team_b.duplicate()}


func next_game_has_you() -> bool:
	return _on_court_ids().has(YOU)


func set_format(setting: int) -> void:
	_format = open_play_format(setting)


func current_format() -> int:
	return _format


## Re-draws the partners of the four on court under the rule (staying winners split, you in
## team_a) and returns them.
func draw_next() -> Dictionary:
	var four := _on_court_ids()
	if _rule == RULE_CHALLENGE:
		return on_court()   # the pairs are set by the rule: no draw
	if four.size() == 4:
		_court = _pair(four, _stayers)
	return on_court()


## Plays games you are not in with drawn scores, applying the rule after each, until the four on
## court include you (or max_games were played).
func play_unseen_games(max_games := 10) -> Array:
	var out: Array = []
	while out.size() < max_games and _on_court_ids().size() == 4 and not next_game_has_you():
		var score := draw_score(_team_rating(_court.team_a), _team_rating(_court.team_b), _format, _rng)
		var result := {"team_a": _court.team_a.duplicate(), "team_b": _court.team_b.duplicate(),
			"score": score, "winner": 0 if score[0] > score[1] else 1}
		_finish_game(result)
		out.append(result.duplicate(true))
	return out


## Your game is over: `score` is [your team, their team].
func record_result(you_won: bool, score: Array) -> void:
	if not next_game_has_you():
		push_warning("open play: record_result without you on court")
		return
	var result := {"team_a": _court.team_a.duplicate(), "team_b": _court.team_b.duplicate(),
		"score": [int(score[0]) if score.size() > 0 else 0, int(score[1]) if score.size() > 1 else 0],
		"winner": 0 if you_won else 1}
	_finish_game(result)


## The lineup game.gd takes: actor 0 is you, actor 2 your partner, actors 1 and 3 the opponents.
func lineup_for(four: Dictionary, format: int) -> Dictionary:
	var a: Array = four.get("team_a", [])
	var b: Array = four.get("team_b", [])
	if a.size() != 2 or b.size() != 2 or not a.has(YOU):
		push_error("open play: lineup_for needs you in team_a")
		return {}
	var partner: String = a[1] if a[0] == YOU else a[0]
	return {"format": format, "rated": is_rated(), "rule": rule(),
		"actors": {1: _actor(b[0]), 2: _actor(partner), 3: _actor(b[1])}}


## Rated court (counts for the rating) or Rec court (default, today's open play). Court state for
## the app session; game.gd reads the lineup's "rated" key (package s3-match-core).
func set_rated(on: bool) -> void:
	_rated = on


func is_rated() -> bool:
	return _rated


## A player's rating (regulars from the ratings file, else DEFAULT_RATING; you DEFAULT_RATING).
func rating_of(id: String) -> float:
	return float(_by_id.get(id, {}).get("rating", DEFAULT_RATING))


## A team's average rating (the doubles rule: a team plays at the mean of its players).
func team_rating(ids: Array) -> float:
	return _team_rating(ids)


## The court rule: RULE_SPLIT (default) or RULE_CHALLENGE. Takes effect when the game on court
## ends; a change starts a new reign. Anything else reads as RULE_SPLIT.
func set_rule(r: int) -> void:
	var next := RULE_CHALLENGE if r == RULE_CHALLENGE else RULE_SPLIT
	if next != _rule:
		_reign = {}
	_rule = next


func rule() -> int:
	return _rule


## Challenge court: the pair on top and how many games in a row it has won; {} under split or
## before the first game under challenge.
func reign() -> Dictionary:
	return _reign.duplicate(true)


## Your longest reign this session (games won in a row on the challenge court).
func best_reign() -> int:
	return _best_reign


func board() -> Dictionary:
	return {"court": WORDS.court, "rule": WORDS.rule_challenge if _rule == RULE_CHALLENGE else WORDS.rule,
		"rule_id": _rule, "reign": reign(), "best_reign": _best_reign,
		"format": _format, "regulars": regulars(),
		"rack": rack(), "on_court": on_court(), "results": _results.duplicate(true),
		"games_played": _games_played}


func streak(id: String) -> int:
	return int(_streak.get(id, 0))


static func open_play_format(setting: int) -> int:
	return setting if setting == FORMAT_SIDE_OUT or setting == FORMAT_RALLY else FORMAT_SIDE_OUT


## A plausible final score to 7, win by 2. Side-out uses simplified doubles service (the first
## serving team has one server, then two each); rally scoring gives every rally a point.
static func draw_score(rating_a: float, rating_b: float, format: int, rng: RandomNumberGenerator) -> Array:
	var p := clampf(0.5 + 0.1 * (rating_a - rating_b), 0.2, 0.8)
	var score := [0, 0]
	var serving := rng.randi() % 2
	var server_num := 2
	for _i in RALLY_CAP:
		var won := 0 if rng.randf() < p else 1
		if format == FORMAT_RALLY:
			score[won] += 1
		elif won == serving:
			score[serving] += 1
		elif server_num == 1:
			server_num = 2
		else:
			serving = 1 - serving
			server_num = 1
		if maxi(score[0], score[1]) >= TARGET_SCORE and absi(score[0] - score[1]) >= WIN_BY:
			return score
	# Unreachable in practice (p is within 0.2..0.8); still return a legal score.
	var lead := 0 if score[0] >= score[1] else 1
	score[lead] = maxi(TARGET_SCORE, score[1 - lead] + WIN_BY)
	return score


# --- The rule ----------------------------------------------------------------------------

func _finish_game(result: Dictionary) -> void:
	_results.append(result)
	while _results.size() > RESULTS_KEPT:
		_results.pop_front()
	_games_played += 1
	_apply_rule(int(result.winner))


## Winners stay and split: losers come off to the rack end; winners stay unless they have now
## played two games in a row (they come off after the losers). Newcomers come from the rack front,
## skipping anyone who has just played two in a row (with six players the rack runs short and a
## loser goes straight back on). A streak counts games in a row: it ends only when a player sits
## out the next game, not when they walk to the rack.
func _apply_rule(winner: int) -> void:
	if _rule == RULE_CHALLENGE:
		_apply_challenge(winner)
		return
	var teams := [_court.team_a, _court.team_b]
	for id in _on_court_ids():
		_streak[id] = int(_streak.get(id, 0)) + 1
	var stay: Array = []
	var tired: Array = []
	for id in teams[winner]:
		if int(_streak[id]) >= MAX_GAMES_IN_A_ROW:
			tired.append(id)
		else:
			stay.append(id)
	for id in teams[1 - winner]:
		_rack.append(id)
	for id in tired:
		_rack.append(id)
	var need := 4 - stay.size()
	var incoming: Array = []
	for id in _rack:
		if incoming.size() < need and int(_streak.get(id, 0)) < MAX_GAMES_IN_A_ROW:
			incoming.append(id)
	for id in _rack:
		# Only when too few are rested (fewer than six players): fill from the rack front.
		if incoming.size() < need and not incoming.has(id):
			incoming.append(id)
	_rack = _rack.filter(func(id): return not incoming.has(id))
	for id in _rack:
		_streak[id] = 0
	_stayers = stay
	_court = _pair(stay + incoming, stay)


## Challenge court (King of the Court): the winning pair stays together with no limit, the losers
## go to the rack end and the next two from the rack front come on together as a pair (no draw).
## The reign counts the staying pair's wins in a row; a new winning pair starts at 1.
func _apply_challenge(winner: int) -> void:
	var teams := [_court.team_a, _court.team_b]
	for id in _on_court_ids():
		_streak[id] = int(_streak.get(id, 0)) + 1
	var stay: Array = (teams[winner] as Array).duplicate()
	var same := not _reign.is_empty() and _same_team(_reign.get("team", []), stay)
	_reign = {"team": stay.duplicate(), "games": int(_reign.get("games", 0)) + 1 if same else 1}
	if stay.has(YOU):
		_best_reign = maxi(_best_reign, int(_reign.games))
	for id in teams[1 - winner]:
		_rack.append(id)
	var incoming: Array = _rack.slice(0, 2)
	_rack = _rack.slice(2)
	for id in _rack:
		_streak[id] = 0
	_stayers = stay
	_court = _pair(stay + incoming, stay, true)


static func _same_team(a: Array, b: Array) -> bool:
	return a.size() == b.size() and a.all(func(id): return b.has(id))


## Pairs four players: each staying winner partners a newcomer drawn at random; newcomers left
## over pair up. You always end in team_a, listed first. `together` (challenge court): the
## stayers are one team and the newcomers the other, in the order given, with no draw.
func _pair(four: Array, stayers: Array, together := false) -> Dictionary:
	if together and stayers.size() == 2 and four.size() == 4:
		var ta: Array = stayers.duplicate()
		var tb: Array = four.filter(func(id): return not stayers.has(id))
		if tb.has(YOU):
			var t3 := ta
			ta = tb
			tb = t3
		if ta[1] == YOU:
			ta = [YOU, ta[0]]
		return {"team_a": ta, "team_b": tb}
	var newcomers := _shuffled(four.filter(func(id): return not stayers.has(id)))
	var a: Array
	var b: Array
	if stayers.size() >= 2:
		a = [stayers[0], newcomers[0]]
		b = [stayers[1], newcomers[1]]
	elif stayers.size() == 1:
		a = [stayers[0], newcomers[0]]
		b = [newcomers[1], newcomers[2]]
	else:
		a = [newcomers[0], newcomers[1]]
		b = [newcomers[2], newcomers[3]]
	if _rng.randi() % 2 == 1:
		var t := a
		a = b
		b = t
	if b.has(YOU):
		var t2 := a
		a = b
		b = t2
	if a[1] == YOU:
		a = [YOU, a[0]]
	return {"team_a": a, "team_b": b}


func _on_court_ids() -> Array:
	return _court.team_a + _court.team_b


func _team_rating(team: Array) -> float:
	var total := 0.0
	for id in team:
		total += float(_by_id.get(id, {}).get("rating", DEFAULT_RATING))
	return total / maxf(1.0, float(team.size()))


func _actor(id: String) -> Dictionary:
	var p: Dictionary = _by_id.get(id, {})
	return {"id": id, "name": str(p.get("name", id)), "look": str(p.get("look", "")),
		"style": int(p.get("style", 0)), "level": int(p.get("level", LEVEL_EASY)),
		"rating": float(p.get("rating", DEFAULT_RATING))}


func _shuffled(items: Array) -> Array:
	var out := items.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out
