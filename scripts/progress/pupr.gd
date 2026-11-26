extends RefCounted
## The skill rating (docs/NORTH_STAR.md "Rules (Recommended)", PUPR vs Level). Pure maths on a
## plain Dictionary state: no clock, no file I/O, no RNG. The name shown to players lives in
## scripts/progress/rating_brand.gd. No class_name: preload by path.
##
## - Moves only by surprise: the expected score comes from the rating gap between the two teams
##   (beating a stronger pair gains more than beating a weaker one), the score margin a little.
## - Doubles from team averages: your team = mean of you and your partner; theirs = mean of the
##   two opponents. Every player on a team takes the team's change.
## - Range MIN..MAX. Bigger steps during placement, shrinking with games until SETTLE_GAMES.
## - Unrated during the PLACEMENT_GAMES placement games (computed, shown after the last one),
##   provisional until SETTLE_GAMES, then settled. Never decays: nothing here reads time.

const MIN := 2.0
const MAX := 8.0
const START := 3.0
const PLACEMENT_GAMES := 5
## "Well over a dozen" games for a doubles player with a drawn partner (docs/NORTH_STAR.md).
const SETTLE_GAMES := 20
const HISTORY_KEPT := 20

## Rating points for a 10x expected-score ratio (Elo-style logistic). With 2.0 a team 1.0 better
## expects about 0.76 of the result.
const SCALE := 2.0
## Step size: K_START on the first game, shrinking in a straight line to K_SETTLED at SETTLE_GAMES.
const K_START := 0.60
const K_SETTLED := 0.12
## The margin's share: a win (or loss) by the whole target moves the rating this much more.
const MARGIN_WEIGHT := 0.25


static func new_state() -> Dictionary:
	return {"games": 0, "rating": START, "history": [], "placement_done": false,
		"provisional": true, "settled_at_games": 0}


## Expected result (0..1) for a team rated `ours` against `theirs`.
static func expected(ours: float, theirs: float) -> float:
	return 1.0 / (1.0 + pow(10.0, (theirs - ours) / SCALE))


## The step size for a game played with `games_before` games already counted.
static func k_for(games_before: int) -> float:
	var t := clampf(float(games_before) / float(SETTLE_GAMES), 0.0, 1.0)
	return lerpf(K_START, K_SETTLED, t)


## One rated game. `team_avg_partner`: your partner's rating (your team's average is the mean of
## you and them; in singles pass your own rating). `opp_avg`: the opponents' average. `margin`:
## the points between the two final scores; `target`: the game's target score (7 or 11).
## Returns {state, before, after, delta, placement_game (1..5, or 0 after placement), unrated,
## provisional}. The state passed in is not changed.
static func apply(state: Dictionary, team_avg_partner: float, opp_avg: float, won: bool, margin: int, target: int) -> Dictionary:
	var s := normalized(state)
	var before: float = s.rating
	var games_before: int = s.games
	var ours := (before + clampf(team_avg_partner, MIN, MAX)) * 0.5
	var theirs := clampf(opp_avg, MIN, MAX)
	var surprise := (1.0 if won else 0.0) - expected(ours, theirs)
	var margin_share := clampf(float(absi(margin)) / float(maxi(1, target)), 0.0, 1.0)
	var delta := k_for(games_before) * surprise * (1.0 + MARGIN_WEIGHT * margin_share)
	var after := clampf(before + delta, MIN, MAX)
	s.games = games_before + 1
	s.rating = after
	var history: Array = s.history
	history.append(after)
	while history.size() > HISTORY_KEPT:
		history.pop_front()
	s.history = history
	s.placement_done = s.games >= PLACEMENT_GAMES
	s.provisional = s.games < SETTLE_GAMES
	if not s.provisional and int(s.settled_at_games) <= 0:
		s.settled_at_games = s.games
	return {"state": s, "before": before, "after": after, "delta": after - before,
		"placement_game": s.games if s.games <= PLACEMENT_GAMES else 0,
		"unrated": not s.placement_done, "provisional": s.provisional}


## 0..1, grows with games and never falls (time plays no part).
static func confidence(state: Dictionary) -> float:
	var games := maxi(0, int(state.get("games", 0)))
	return clampf(1.0 - exp(-3.0 * float(games) / float(SETTLE_GAMES)), 0.0, 1.0)


static func is_unrated(state: Dictionary) -> bool:
	return int(state.get("games", 0)) < PLACEMENT_GAMES


static func placement_left(state: Dictionary) -> int:
	return maxi(0, PLACEMENT_GAMES - int(state.get("games", 0)))


## A clean copy with every key present and in range (for loaded or hand-edited states).
static func normalized(state: Dictionary) -> Dictionary:
	var s := new_state()
	s.games = maxi(0, int(state.get("games", 0)))
	var r: Variant = state.get("rating", START)
	s.rating = clampf(float(r) if (typeof(r) == TYPE_FLOAT or typeof(r) == TYPE_INT) else START, MIN, MAX)
	var h: Array = []
	var raw_h: Variant = state.get("history", [])
	if typeof(raw_h) == TYPE_ARRAY:
		for v in raw_h:
			if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
				h.append(clampf(float(v), MIN, MAX))
	s.history = h.slice(maxi(0, h.size() - HISTORY_KEPT))
	s.placement_done = s.games >= PLACEMENT_GAMES
	s.provisional = s.games < SETTLE_GAMES
	s.settled_at_games = maxi(0, int(state.get("settled_at_games", 0)))
	if not s.provisional and s.settled_at_games <= 0:
		s.settled_at_games = s.games
	return s
