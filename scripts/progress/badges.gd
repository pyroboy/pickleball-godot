extends RefCounted
## Badges (docs/GAME_INTERFACE_UPDATE.md Stage 4, docs/NORTH_STAR.md "Badges"): 15 badges, each
## with Bronze / Silver / Gold tiers, earned from what the progress already records. Looks only:
## a badge gives nothing but its chip. Every new tier is mirrored to a Game Center achievement
## (GAME_CENTER_IDS); the progress service reports it through the Stage 3 cloud interface.
## Pure logic on plain Dictionaries: no file I/O, no clock, no network. No class_name: preload
## by path.
##
## READS (missing sections read as empty):
##   records {games, wins, best_streak, longest_rally, best_rating}, stats.timing {PERFECT: n},
##   level.level, shots {key: {used, perfect, landed, unlocked, by: "trial"|"matches"|"", tier}},
##   daily.done_total, cup {played, gold, silver, bronze, best}, king.best_reign.
## OWNS:
##   badges = {earned: {id: {tier: 1..3, at: "YYYY-MM-DD"}}, counts: {partner_wins: {partner_id: date}}}
## WRITES ALSO: seen.badges, the ids with a tier the player has not looked at yet (the red mark);
##   the screen that shows them clears it.
## CTX: {summary (may be {}), outcome, event (may be {}), date}.

const BRONZE := 1
const SILVER := 2
const GOLD := 3
const TIERS := [BRONZE, SILVER, GOLD]

## Every badge and its three targets, in one place. `unit` names the WORDS unit, `kind` how the
## value is read and shown: "count" (a whole number), "rating" (two decimals), "medal" (1..3).
const BADGES := [
	{"id": "rally_keeper", "targets": [10, 20, 30], "kind": "count"},
	{"id": "on_time", "targets": [25, 100, 300], "kind": "count"},
	{"id": "regular", "targets": [10, 50, 150], "kind": "count"},
	{"id": "winner", "targets": [5, 25, 75], "kind": "count"},
	{"id": "hot_streak", "targets": [3, 5, 8], "kind": "count"},
	{"id": "level_climber", "targets": [5, 10, 20], "kind": "count"},
	{"id": "collector", "targets": [5, 12, 20], "kind": "count"},
	{"id": "trialist", "targets": [1, 5, 10], "kind": "count"},
	{"id": "kitchen", "targets": [50, 200, 500], "kind": "count"},
	{"id": "put_away", "targets": [10, 50, 150], "kind": "count"},
	{"id": "cup", "targets": [BRONZE, SILVER, GOLD], "kind": "medal"},
	{"id": "king", "targets": [2, 4, 6], "kind": "count"},
	{"id": "daily", "targets": [1, 7, 30], "kind": "count"},
	{"id": "milestone", "targets": [3.0, 3.5, 4.0], "kind": "rating"},
	{"id": "good_partner", "targets": [2, 4, 6], "kind": "count"},
]

## Game Center achievement ids, one per badge tier: pp_badge_<id>_<tier word>. The developer
## creates each one in App Store Connect (docs/swarm/packages/s4-badges.md lists them).
const GAME_CENTER_IDS := {
	"rally_keeper": ["pp_badge_rally_keeper_bronze", "pp_badge_rally_keeper_silver", "pp_badge_rally_keeper_gold"],
	"on_time": ["pp_badge_on_time_bronze", "pp_badge_on_time_silver", "pp_badge_on_time_gold"],
	"regular": ["pp_badge_regular_bronze", "pp_badge_regular_silver", "pp_badge_regular_gold"],
	"winner": ["pp_badge_winner_bronze", "pp_badge_winner_silver", "pp_badge_winner_gold"],
	"hot_streak": ["pp_badge_hot_streak_bronze", "pp_badge_hot_streak_silver", "pp_badge_hot_streak_gold"],
	"level_climber": ["pp_badge_level_climber_bronze", "pp_badge_level_climber_silver", "pp_badge_level_climber_gold"],
	"collector": ["pp_badge_collector_bronze", "pp_badge_collector_silver", "pp_badge_collector_gold"],
	"trialist": ["pp_badge_trialist_bronze", "pp_badge_trialist_silver", "pp_badge_trialist_gold"],
	"kitchen": ["pp_badge_kitchen_bronze", "pp_badge_kitchen_silver", "pp_badge_kitchen_gold"],
	"put_away": ["pp_badge_put_away_bronze", "pp_badge_put_away_silver", "pp_badge_put_away_gold"],
	"cup": ["pp_badge_cup_bronze", "pp_badge_cup_silver", "pp_badge_cup_gold"],
	"king": ["pp_badge_king_bronze", "pp_badge_king_silver", "pp_badge_king_gold"],
	"daily": ["pp_badge_daily_bronze", "pp_badge_daily_silver", "pp_badge_daily_gold"],
	"milestone": ["pp_badge_milestone_bronze", "pp_badge_milestone_silver", "pp_badge_milestone_gold"],
	"good_partner": ["pp_badge_good_partner_bronze", "pp_badge_good_partner_silver", "pp_badge_good_partner_gold"],
}

## Book keys that count as dinks for "kitchen": DINK, DINK_VOLLEY and every key ending DINK_SUFFIX.
const DINK_KEYS := ["DINK", "DINK_VOLLEY"]
const DINK_SUFFIX := "_DINK"
const SMASH_KEY := "SMASH"
const UNLOCK_TRIAL := "trial"
const UNLOCK_MATCHES := "matches"
## cup.best as a word or a place (1st = gold).
const MEDAL_WORDS := {"bronze": BRONZE, "silver": SILVER, "gold": GOLD}
const MEDAL_PLACES := {1: GOLD, 2: SILVER, 3: BRONZE}

## Every word the badges show. Tier words carry the tier: colour is never the only sign.
const WORDS := {
	"tiers": ["", "Bronze", "Silver", "Gold"],
	"looks_only": "Badges change how your card looks, never how you play",
	"earned_title": "%s %s",           # "Silver Rally Keeper"
	"next": "%s of %s %s to %s",       # "8 of 10 games to Silver"
	"next_medal": "Win a %s medal in a cup",
	"top": "Gold: the top tier",
	"names": {
		"rally_keeper": "Rally Keeper", "on_time": "On Time", "regular": "Regular",
		"winner": "Winner", "hot_streak": "Hot Streak", "level_climber": "Level Climber",
		"collector": "Collector", "trialist": "Trialist", "kitchen": "Kitchen Master",
		"put_away": "Put Away", "cup": "Cup Medal", "king": "King of the Court",
		"daily": "Daily Player", "milestone": "Milestone", "good_partner": "Good Partner",
	},
	## One line: how the badge is earned (no number; the next line carries the target).
	"how": {
		"rally_keeper": "Play a long rally",
		"on_time": "Hit the ball PERFECT on time",
		"regular": "Finish games",
		"winner": "Win games",
		"hot_streak": "Win games in a row",
		"level_climber": "Climb Levels by playing",
		"collector": "Open new shots in your Shot book",
		"trialist": "Open shots by passing their trial",
		"kitchen": "Land dinks in the kitchen",
		"put_away": "Land smashes",
		"cup": "Take a medal in a cup",
		"king": "Hold the court in King of the Court",
		"daily": "Finish daily challenges",
		"milestone": "Reach a best rating; it stays if the rating drops",
		"good_partner": "Win with different partners",
	},
	## Units for "8 of 10 <unit> to Silver".
	"units": {
		"rally_keeper": "shots in a rally", "on_time": "PERFECT hits", "regular": "games",
		"winner": "wins", "hot_streak": "wins in a row", "level_climber": "Levels",
		"collector": "shots open", "trialist": "trials passed", "kitchen": "dinks landed",
		"put_away": "smashes landed", "king": "wins in a reign", "daily": "challenges",
		"milestone": "best rating", "good_partner": "partners",
	},
	## The reward line for a new tier: "%s" is the tier's target as shown.
	"earned_line": {
		"rally_keeper": "A rally of %s shots", "on_time": "%s PERFECT hits",
		"regular": "%s games played", "winner": "%s games won", "hot_streak": "%s wins in a row",
		"level_climber": "Level %s reached", "collector": "%s shots open",
		"trialist": "%s shots opened by trial", "kitchen": "%s dinks landed",
		"put_away": "%s smashes landed", "cup": "A %s medal in a cup",
		"king": "%s wins in one reign", "daily": "%s daily challenges done",
		"milestone": "A best rating of %s", "good_partner": "Wins with %s different partners",
	},
}


static func new_state() -> Dictionary:
	return {"earned": {}, "counts": {"partner_wins": {}}}


## progress.badges made safe: unknown ids dropped, tiers clamped to 1..3, counts as dictionaries.
static func normalized(state: Variant) -> Dictionary:
	var s := new_state()
	if typeof(state) != TYPE_DICTIONARY:
		return s
	var earned: Variant = state.get("earned", {})
	if typeof(earned) == TYPE_DICTIONARY:
		for id in earned:
			var e: Variant = earned[id]
			if not GAME_CENTER_IDS.has(str(id)) or typeof(e) != TYPE_DICTIONARY:
				continue
			var t := clampi(int(e.get("tier", 0)), 0, GOLD)
			if t > 0:
				s.earned[str(id)] = {"tier": t, "at": str(e.get("at", ""))}
	var counts: Variant = state.get("counts", {})
	if typeof(counts) == TYPE_DICTIONARY:
		for key in counts:
			if typeof(counts[key]) == TYPE_DICTIONARY:
				s.counts[str(key)] = (counts[key] as Dictionary).duplicate(true)
	return s


## Re-evaluates every badge. The progress passed in is not changed. Returns {"progress", "rewards"}:
## one reward per new tier (a jump from none to Gold gives three), tiers only go up.
static func apply(progress: Dictionary, ctx: Dictionary) -> Dictionary:
	var p: Dictionary = progress.duplicate(true)
	var state := normalized(p.get("badges", {}))
	var date := _date(ctx)
	_count_partner(state, ctx, date)
	p["badges"] = state
	var rewards: Array = []
	var seen: Dictionary = _dict(p.get("seen", {}))
	var news: Array = _array(seen.get("badges", []))
	for badge in BADGES:
		var id: String = badge.id
		var have := tier_of(state, id)
		var reach := tier_reached(badge, value_of(p, id))
		if reach <= have:
			continue
		state.earned[id] = {"tier": reach, "at": date}
		for t in range(have + 1, reach + 1):
			rewards.append(_reward(badge, t))
		if not news.has(id):
			news.append(id)
	if not rewards.is_empty():
		seen["badges"] = news
		p["seen"] = seen
	return {"progress": p, "rewards": rewards}


## The value each badge reads from progress (and its own counts).
static func value_of(progress: Dictionary, id: String) -> float:
	var rec := _dict(progress.get("records", {}))
	var stats := _dict(progress.get("stats", {}))
	var shots := _dict(progress.get("shots", {}))
	match id:
		"rally_keeper": return _num(rec.get("longest_rally", 0))
		"on_time": return _num(_dict(stats.get("timing", {})).get("PERFECT", 0))
		"regular": return _num(rec.get("games", 0))
		"winner": return _num(rec.get("wins", 0))
		"hot_streak": return _num(rec.get("best_streak", 0))
		"level_climber": return _num(_dict(progress.get("level", {})).get("level", 0))
		"collector": return float(_unlocked(shots, [UNLOCK_TRIAL, UNLOCK_MATCHES]))
		"trialist": return float(_unlocked(shots, [UNLOCK_TRIAL]))
		"kitchen": return float(_landed_dinks(shots))
		"put_away": return _num(_dict(shots.get(SMASH_KEY, {})).get("landed", 0))
		"cup": return float(_best_medal(_dict(progress.get("cup", {}))))
		"king": return _num(_dict(progress.get("king", {})).get("best_reign", 0))
		"daily": return _num(_dict(progress.get("daily", {})).get("done_total", 0))
		"milestone": return _num(rec.get("best_rating", 0.0))
		"good_partner":
			var st := normalized(progress.get("badges", {}))
			return float(_dict(st.counts.get("partner_wins", {})).size())
	return 0.0


## The highest tier whose target `value` meets (0 = none).
static func tier_reached(badge: Dictionary, value: float) -> int:
	var t := 0
	for i in TIERS.size():
		if value + 0.00001 >= float(badge.targets[i]):
			t = TIERS[i]
	return t


static func tier_of(state: Dictionary, id: String) -> int:
	return int(_dict(_dict(state.get("earned", {})).get(id, {})).get("tier", 0))


static func earned_count(progress: Dictionary) -> int:
	return normalized(progress.get("badges", {})).earned.size()


## Every badge for a screen, earned first (highest tier first), then the rest in BADGES order:
## {id, name, tier, tier_word, how, next_text, new}. `new` = in seen.badges (not looked at yet).
static func view(progress: Dictionary) -> Array:
	var state := normalized(progress.get("badges", {}))
	var news: Array = _array(_dict(progress.get("seen", {})).get("badges", []))
	var earned: Array = []
	var rest: Array = []
	for badge in BADGES:
		var id: String = badge.id
		var t := tier_of(state, id)
		var row := {"id": id, "name": WORDS.names[id], "tier": t, "tier_word": WORDS.tiers[t],
			"how": WORDS.how[id], "next_text": next_text(badge, t, value_of(progress, id)),
			"new": t > 0 and news.has(id)}
		if t > 0: earned.append(row)
		else: rest.append(row)
	earned.sort_custom(func(a, b): return a.tier > b.tier)
	return earned + rest


## "8 of 10 games to Silver"; a cup reads "Win a Silver medal in a cup"; Gold reads WORDS.top.
static func next_text(badge: Dictionary, tier: int, value: float) -> String:
	if tier >= GOLD:
		return WORDS.top
	var goal := tier + 1
	if badge.kind == "medal":
		return WORDS.next_medal % WORDS.tiers[goal]
	var target: float = float(badge.targets[goal - 1])
	return WORDS.next % [_shown(badge, minf(value, target)), _shown(badge, target),
		WORDS.units[badge.id], WORDS.tiers[goal]]


static func find(id: String) -> Dictionary:
	for b in BADGES:
		if b.id == id:
			return b
	return {}


static func achievement_id(id: String, tier: int) -> String:
	var ids: Array = GAME_CENTER_IDS.get(id, [])
	return str(ids[tier - 1]) if tier >= BRONZE and tier <= ids.size() else ""


static func _reward(badge: Dictionary, tier: int) -> Dictionary:
	var id: String = badge.id
	var shown: String = WORDS.tiers[tier] if badge.kind == "medal" else _shown(badge, float(badge.targets[tier - 1]))
	return {"kind": "badge", "id": id, "tier": tier, "big": tier == GOLD,
		"title": WORDS.earned_title % [WORDS.tiers[tier], WORDS.names[id]],
		"line": WORDS.earned_line[id] % shown, "achievement": achievement_id(id, tier)}


## A won game with a partner adds that partner's id (once; the date of the first win with them).
static func _count_partner(state: Dictionary, ctx: Dictionary, date: String) -> void:
	var summary := _dict(ctx.get("summary", {}))
	if summary.is_empty():
		return
	var outcome := _dict(ctx.get("outcome", {}))
	if outcome.has("counted") and not bool(outcome.counted):
		return
	if not bool(summary.get("won", false)) or bool(summary.get("left_early", false)):
		return
	var pid := str(_dict(summary.get("partner", {})).get("id", ""))
	if pid.is_empty():
		return
	var wins := _dict(state.counts.get("partner_wins", {}))
	if not wins.has(pid):
		wins[pid] = date
	state.counts["partner_wins"] = wins


static func _unlocked(shots: Dictionary, ways: Array) -> int:
	var n := 0
	for key in shots:
		var s := _dict(shots[key])
		if bool(s.get("unlocked", false)) and ways.has(str(s.get("by", ""))):
			n += 1
	return n


static func _landed_dinks(shots: Dictionary) -> int:
	var n := 0
	for key in shots:
		var k := str(key)
		if DINK_KEYS.has(k) or k.ends_with(DINK_SUFFIX):
			n += maxi(0, int(_dict(shots[key]).get("landed", 0)))
	return n


static func _best_medal(cup: Dictionary) -> int:
	var best := 0
	var b: Variant = cup.get("best", null)
	if typeof(b) == TYPE_STRING:
		best = int(MEDAL_WORDS.get((b as String).to_lower(), 0))
	elif typeof(b) == TYPE_INT or typeof(b) == TYPE_FLOAT:
		best = int(MEDAL_PLACES.get(int(b), 0))
	if int(cup.get("bronze", 0)) > 0: best = maxi(best, BRONZE)
	if int(cup.get("silver", 0)) > 0: best = maxi(best, SILVER)
	if int(cup.get("gold", 0)) > 0: best = maxi(best, GOLD)
	return best


static func _shown(badge: Dictionary, v: float) -> String:
	if badge.kind == "rating":
		return String.num(v, 2).pad_decimals(2)
	return str(int(v))


static func _date(ctx: Dictionary) -> String:
	var d := str(ctx.get("date", ""))
	if d.is_empty():
		d = str(_dict(ctx.get("summary", {})).get("date", ""))
	return d


static func _num(v: Variant) -> float:
	return maxf(0.0, float(v)) if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT else 0.0


static func _dict(v: Variant) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}


static func _array(v: Variant) -> Array:
	return (v as Array).duplicate() if typeof(v) == TYPE_ARRAY else []
