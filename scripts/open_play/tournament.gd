extends RefCounted
## The tournament (docs/GAME_INTERFACE_UPDATE.md, Stage 4): the Court 1 Cup, a bracket of four
## pairs from the open play cast. Pure logic and data: no nodes, no screens, no file writes. The
## screens save `to_dict()` in the profile key "cup_active" and read it back with `from_dict()`.
##
## Why four pairs: any two pairs that can meet must not share a player, so quarters need 8 pairs
## (16 people) and semis 4 pairs (8 people). The cast is you, the six regulars
## (data/open_play/regulars.json) and one tournament guest (data/open_play/cup.json). `start()`
## draws your partner from the six, pairs the other six at random and seeds the four pairs by
## team rating: seed 1 meets seed 4 and seed 2 meets seed 3 in the semifinals. Matches you are not
## in get a score drawn from the ratings (OpenPlayCourt.draw_score). Medals: gold (win the final),
## silver (lose it), bronze (lose a semifinal). Others preload this file by path (no class_name).

const Court := preload("res://scripts/open_play/open_play_court.gd")
const Styles := preload("res://scripts/ai_playing_styles.gd")
const SELF_PATH := "res://scripts/open_play/tournament.gd"
const CUP_PATH := "res://data/open_play/cup.json"
const VERSION := 1

const YOU := Court.YOU
const ROUND_SEMI := "semi"
const ROUND_FINAL := "final"
const MEDAL_GOLD := "gold"
const MEDAL_SILVER := "silver"
const MEDAL_BRONZE := "bronze"
const PAIRS := 4

const WORDS := {
	"cup": "Court 1 Cup",
	"semi": "Semifinal",
	"final": "Final",
	"gold": "Gold",
	"silver": "Silver",
	"bronze": "Bronze",
	"you_name": "You",
}

var _rng := RandomNumberGenerator.new()
var _rated := false
var _format := Court.FORMAT_SIDE_OUT
var _by_id: Dictionary = {}     # id -> player (cast and you)
var _pairs: Array = []          # four pairs [id, id] in seed order (seed 1 first)
var _rounds: Array = []         # [{"id", "matches": [{"team_a", "team_b", "score", "winner"}]}]
var _medal := ""


func _init(rng_seed := -1, rated := false, format := Court.FORMAT_SIDE_OUT) -> void:
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_rated = rated
	_format = Court.open_play_format(format)
	for p in cast():
		_by_id[p.id] = p
	_by_id[YOU] = {"id": YOU, "name": WORDS.you_name, "look": "", "style": 0, "style_name": Styles.NAMES[0],
		"level": Court.LEVEL_EASY, "rating": Court.DEFAULT_RATING, "is_ai": false}


# --- The cast -----------------------------------------------------------------------------

## The six regulars as OpenPlayCourt loads them (ratings from regular_ratings.json) and the cup's
## guest, in that order. You are not in it.
static func cast() -> Array:
	var ratings: Dictionary = Court._load_ratings(Court.RATINGS_PATH)
	var out: Array = []
	for entry in Court._load_regulars():
		var p: Dictionary = entry.duplicate(true)
		p.rating = float(ratings.get(p.id, Court.DEFAULT_RATING))
		p.style_name = Styles.NAMES[Styles.valid_id(p.style)]
		p.is_ai = true
		out.append(p)
	var guest := _load_guest()
	if not guest.is_empty() and not out.any(func(p): return p.id == guest.id):
		out.append(guest)
	return out


static func _load_guest() -> Dictionary:
	var text := FileAccess.get_file_as_string(CUP_PATH)
	var data: Variant = JSON.parse_string(text) if not text.is_empty() else null
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("guest")) != TYPE_DICTIONARY:
		push_error("tournament: cannot read %s" % CUP_PATH)
		return {}
	var g: Dictionary = data.guest
	var id := str(g.get("id", ""))
	if id.is_empty() or id == YOU:
		return {}
	var rating: Variant = g.get("rating", Court.DEFAULT_RATING)
	var style := Styles.valid_id(int(g.get("style", 0)) if typeof(g.get("style")) in [TYPE_INT, TYPE_FLOAT] else 0)
	return {"id": id, "name": str(g.get("name", id)), "look": str(g.get("look", "")), "style": style,
		"style_name": Styles.NAMES[style], "level": Court.valid_level(g.get("level", Court.LEVEL_EASY)),
		"rating": float(rating) if typeof(rating) in [TYPE_INT, TYPE_FLOAT] else Court.DEFAULT_RATING,
		"is_ai": true, "placeholder": bool(g.get("placeholder", false)), "guest": true}


# --- Start --------------------------------------------------------------------------------

## Draws your partner from the six regulars, pairs the other six at random and seeds the pairs.
## False (and nothing changes) when the cast is not seven.
func start() -> bool:
	var regulars: Array = []
	var others: Array = []
	for id in _by_id:
		if id == YOU:
			continue
		if _by_id[id].get("guest", false):
			others.append(id)
		else:
			regulars.append(id)
	if regulars.size() != 6 or others.size() != 1:
		push_error("tournament: needs six regulars and one guest")
		return false
	var partner: String = regulars[_rng.randi_range(0, regulars.size() - 1)]
	others += regulars.filter(func(id): return id != partner)
	others = _shuffled(others)
	var pairs: Array = [[YOU, partner]]
	for i in range(0, 6, 2):
		pairs.append([others[i], others[i + 1]])
	# Seed by team rating, highest first; ties keep the draw order (your pair, then as drawn).
	var order: Array = range(PAIRS)
	for i in range(1, PAIRS):
		var j: int = i
		while j > 0 and _team_rating(pairs[order[j]]) > _team_rating(pairs[order[j - 1]]):
			var t: int = order[j]
			order[j] = order[j - 1]
			order[j - 1] = t
			j -= 1
	_pairs = order.map(func(k): return pairs[k])
	_rounds = [{"id": ROUND_SEMI, "matches": [_match(_pairs[0], _pairs[3]), _match(_pairs[1], _pairs[2])]}]
	_medal = ""
	return true


func is_started() -> bool:
	return not _rounds.is_empty()


# --- The bracket --------------------------------------------------------------------------

func bracket() -> Dictionary:
	var rounds: Array = []
	for r in _rounds:
		var matches: Array = []
		for m in r.matches:
			matches.append({"team_a": m.team_a.duplicate(), "team_b": m.team_b.duplicate(),
				"score": m.score.duplicate(), "winner": int(m.winner),
				"has_you": m.team_a.has(YOU) or m.team_b.has(YOU)})
		rounds.append({"id": r.id, "name": WORDS[r.id], "matches": matches})
	return {"name": WORDS.cup, "rated": _rated, "format": _format, "rounds": rounds,
		"seeds": _pairs.map(func(p): return p.duplicate()), "medal": _medal, "over": is_over()}


## Your next match: {"round_id", "team_a" (your pair, you first), "team_b"}; {} when you are out,
## the cup is over or not started.
func next_match() -> Dictionary:
	var m := _your_open_match()
	if m.is_empty():
		return {}
	var mine: Array = m.team_a if m.team_a.has(YOU) else m.team_b
	var theirs: Array = m.team_b if m.team_a.has(YOU) else m.team_a
	if mine[0] != YOU:
		mine = [YOU, mine[0]]
	return {"round_id": _rounds.back().id, "team_a": mine.duplicate(), "team_b": theirs.duplicate()}


## Draws a score for every unplayed match of the current round that you are not in. Returns them.
func play_unseen() -> Array:
	var out: Array = []
	if _rounds.is_empty():
		return out
	for m in _rounds.back().matches:
		if int(m.winner) >= 0 or m.team_a.has(YOU) or m.team_b.has(YOU):
			continue
		var score := Court.draw_score(_team_rating(m.team_a), _team_rating(m.team_b), _format, _rng)
		m.score = score
		m.winner = 0 if score[0] > score[1] else 1
		out.append({"team_a": m.team_a.duplicate(), "team_b": m.team_b.duplicate(), "score": score.duplicate(),
			"winner": m.winner})
	_advance()
	return out


## Your match is over: `score` is [your pair, theirs]. The rest of the round gets drawn scores and
## the bracket moves on; losing ends your cup (and the rest is drawn so the bracket is complete).
func record_result(you_won: bool, score: Array) -> void:
	var m := _your_open_match()
	if m.is_empty():
		push_warning("tournament: record_result without a match for you")
		return
	var ours := int(score[0]) if score.size() > 0 else 0
	var theirs := int(score[1]) if score.size() > 1 else 0
	var you_a: bool = m.team_a.has(YOU)
	m.score = [ours, theirs] if you_a else [theirs, ours]
	m.winner = (0 if you_won else 1) if you_a else (1 if you_won else 0)
	var round_id: String = _rounds.back().id
	if round_id == ROUND_FINAL:
		_medal = MEDAL_GOLD if you_won else MEDAL_SILVER
	elif not you_won:
		_medal = MEDAL_BRONZE
	play_unseen()
	if not _medal.is_empty():
		play_unseen()   # you are out: draw the final too, so the bracket shows its winner


func medal() -> String:
	return _medal


func is_over() -> bool:
	return not _medal.is_empty()


func is_rated() -> bool:
	return _rated


func current_format() -> int:
	return _format


## The next opponents: [{id, name, look, style, style_name, rating, level}], [] when none.
func opponents_view() -> Array:
	var nm := next_match()
	var out: Array = []
	for id in nm.get("team_b", []):
		var p: Dictionary = _by_id.get(id, {})
		var style := Styles.valid_id(p.get("style", 0))
		out.append({"id": id, "name": str(p.get("name", id)), "look": str(p.get("look", "")), "style": style,
			"style_name": Styles.NAMES[style], "rating": float(p.get("rating", Court.DEFAULT_RATING)),
			"level": int(p.get("level", Court.LEVEL_EASY))})
	return out


## A player as the cast has them ({} for an unknown id).
func player(id: String) -> Dictionary:
	return (_by_id.get(id, {}) as Dictionary).duplicate(true)


## The lineup game.gd takes for your next match (the shape of OpenPlayCourt.lineup_for), plus
## "event": "tournament" and "round". {} when you have no match.
func lineup_for() -> Dictionary:
	var nm := next_match()
	if nm.is_empty():
		return {}
	var a: Array = nm.team_a
	var b: Array = nm.team_b
	return {"format": _format, "rated": _rated, "event": "tournament", "round": nm.round_id,
		"rule": Court.RULE_SPLIT,
		"actors": {1: _actor(b[0]), 2: _actor(a[1]), 3: _actor(b[1])}}


# --- Saving -------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var rounds: Array = []
	for r in _rounds:
		var matches: Array = []
		for m in r.matches:
			matches.append({"team_a": m.team_a.duplicate(), "team_b": m.team_b.duplicate(),
				"score": m.score.duplicate(), "winner": int(m.winner)})
		rounds.append({"id": r.id, "matches": matches})
	# The RNG state is a 64-bit number: kept as text so a JSON round trip cannot round it.
	return {"version": VERSION, "rated": _rated, "format": _format, "rng_state": str(_rng.state),
		"pairs": _pairs.map(func(p): return p.duplicate()), "rounds": rounds, "medal": _medal}


## A tournament from `to_dict()` output (also after a JSON round trip); null for anything that is
## not a valid cup with today's cast.
static func from_dict(d: Variant) -> RefCounted:
	if typeof(d) != TYPE_DICTIONARY:
		return null
	if not _whole(d.get("version")) or int(d.version) != VERSION:
		return null
	if typeof(d.get("rated")) != TYPE_BOOL or not _whole(d.get("format")):
		return null
	var state_text: Variant = d.get("rng_state")
	if typeof(state_text) != TYPE_STRING or not (state_text as String).is_valid_int():
		return null
	var t: RefCounted = load(SELF_PATH).new(0, bool(d.rated), int(d.format))
	if int(d.format) != t._format:
		return null
	var pairs := _read_pairs(d.get("pairs"), t._by_id)
	if pairs.is_empty():
		return null
	var rounds := _read_rounds(d.get("rounds"), pairs)
	if rounds.is_empty():
		return null
	var medal_v: Variant = d.get("medal")
	if typeof(medal_v) != TYPE_STRING or not medal_v in ["", MEDAL_GOLD, MEDAL_SILVER, MEDAL_BRONZE]:
		return null
	t._pairs = pairs
	t._rounds = rounds
	t._medal = medal_v
	if t._medal != t._medal_from_rounds():
		return null
	t._rng.state = int(state_text)
	return t


static func _whole(v: Variant) -> bool:
	return (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) and float(v) == floorf(float(v))


static func _read_pairs(v: Variant, known: Dictionary) -> Array:
	if typeof(v) != TYPE_ARRAY or (v as Array).size() != PAIRS:
		return []
	var seen := {}
	var out: Array = []
	for p in v:
		if typeof(p) != TYPE_ARRAY or (p as Array).size() != 2:
			return []
		var pair: Array = []
		for id in p:
			if typeof(id) != TYPE_STRING or not known.has(id) or seen.has(id):
				return []
			seen[id] = true
			pair.append(id)
		out.append(pair)
	return out if seen.has(YOU) and out.any(func(pp): return pp[0] == YOU) else []


static func _read_rounds(v: Variant, pairs: Array) -> Array:
	if typeof(v) != TYPE_ARRAY or (v as Array).is_empty() or (v as Array).size() > 2:
		return []
	var out: Array = []
	var expect: Array = [[pairs[0], pairs[3]], [pairs[1], pairs[2]]]
	for ri in (v as Array).size():
		var r: Variant = v[ri]
		if typeof(r) != TYPE_DICTIONARY or str(r.get("id", "")) != [ROUND_SEMI, ROUND_FINAL][ri]:
			return []
		if typeof(r.get("matches")) != TYPE_ARRAY or (r.matches as Array).size() != expect.size():
			return []
		var matches: Array = []
		for mi in expect.size():
			var m: Variant = r.matches[mi]
			if typeof(m) != TYPE_DICTIONARY or m.get("team_a") != expect[mi][0] or m.get("team_b") != expect[mi][1]:
				return []
			if not _whole(m.get("winner")) or int(m.winner) < -1 or int(m.winner) > 1:
				return []
			var w := int(m.winner)
			var sc: Variant = m.get("score")
			if typeof(sc) != TYPE_ARRAY:
				return []
			var score: Array = []
			for x in sc:
				if not _whole(x) or int(x) < 0:
					return []
				score.append(int(x))
			if (w == -1) != score.is_empty() or (w >= 0 and (score.size() != 2 or score[w] <= score[1 - w])):
				return []
			matches.append({"team_a": (expect[mi][0] as Array).duplicate(), "team_b": (expect[mi][1] as Array).duplicate(),
				"score": score, "winner": w})
		out.append({"id": r.id, "matches": matches})
		if ri == 0:
			if matches.any(func(mm): return mm.winner < 0):
				if (v as Array).size() > 1:
					return []
			else:
				expect = [[_winner_of(matches[0]), _winner_of(matches[1])]]
	if (v as Array).size() == 1 and not out[0].matches.any(func(mm): return mm.winner < 0):
		return []   # both semis played: the final must be there
	return out


static func _winner_of(m: Dictionary) -> Array:
	return (m.team_a if int(m.winner) == 0 else m.team_b).duplicate()


# --- Inside -------------------------------------------------------------------------------

func _match(a: Array, b: Array) -> Dictionary:
	return {"team_a": a.duplicate(), "team_b": b.duplicate(), "score": [], "winner": -1}


## Builds the final once both semifinals are played.
func _advance() -> void:
	if _rounds.size() != 1:
		return
	var semis: Array = _rounds[0].matches
	if semis.any(func(m): return int(m.winner) < 0):
		return
	_rounds.append({"id": ROUND_FINAL, "matches": [_match(_winner_of(semis[0]), _winner_of(semis[1]))]})


func _your_open_match() -> Dictionary:
	if _rounds.is_empty() or is_over():
		return {}
	for m in _rounds.back().matches:
		if int(m.winner) < 0 and (m.team_a.has(YOU) or m.team_b.has(YOU)):
			return m
	return {}


## The medal the played matches give (used to check a loaded cup).
func _medal_from_rounds() -> String:
	for r in _rounds:
		for m in r.matches:
			var you_side := 0 if m.team_a.has(YOU) else (1 if m.team_b.has(YOU) else -1)
			if you_side < 0 or int(m.winner) < 0:
				continue
			if r.id == ROUND_FINAL:
				return MEDAL_GOLD if int(m.winner) == you_side else MEDAL_SILVER
			if int(m.winner) != you_side:
				return MEDAL_BRONZE
	return ""


func _team_rating(team: Array) -> float:
	var total := 0.0
	for id in team:
		total += float(_by_id.get(id, {}).get("rating", Court.DEFAULT_RATING))
	return total / maxf(1.0, float(team.size()))


func _actor(id: String) -> Dictionary:
	var p: Dictionary = _by_id.get(id, {})
	return {"id": id, "name": str(p.get("name", id)), "look": str(p.get("look", "")),
		"style": int(p.get("style", 0)), "level": int(p.get("level", Court.LEVEL_EASY)),
		"rating": float(p.get("rating", Court.DEFAULT_RATING))}


func _shuffled(items: Array) -> Array:
	var out := items.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out
