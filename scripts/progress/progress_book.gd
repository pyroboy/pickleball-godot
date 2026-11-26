extends RefCounted
## The progress schema and the ONLY place that changes it (docs/GAME_INTERFACE_UPDATE.md
## Stage 3: PUPR, Level, the takeaway, records). Pure logic on plain Dictionaries: no file
## I/O (the profile store saves what this returns), no clock, no game.gd. No class_name:
## preload by path.
##
## PROGRESS (version VERSION):
##   {version: int,
##    rating:  Pupr.new_state()  {games, rating, history, placement_done, provisional, settled_at_games},
##    level:   Level.new_state() {level, xp, total_xp},
##    records: {games, wins, best_streak, streak, longest_rally, best_rating (0.0 until rated)},
##    stats:   {timing: {word: n}, misses: {cause: n}, rated_games, rec_games}}
##
## SUMMARY (one finished match; s3-result's MatchStats produces it):
##   {mode: "open_play" | "doubles" | "singles",
##    rated: bool,                 # counts for the rating (a Rated court game)
##    won: bool,
##    left_early: bool,            # a rated game left after its first serve: a rated loss
##    score: [ours, theirs], target: int, format: int,
##    partner: {id, name, rating, level} or {} (singles),
##    opponents: [{id, name, rating, level}],
##    points_won: int, points_lost: int,
##    misses: {cause: n},          # the player's own misses: EARLY, LATE, MOVING,
##                                 # TOO LOW TO DRIVE, LOW STAMINA, NET, OUT
##    timing: {word: n},           # timing reads: PERFECT, GOOD, EARLY, LATE
##    longest_rally: int, minutes: float, date: "YYYY-MM-DD"}
## Practice and lessons produce no summary (or a mode outside MODES: nothing counts).

const Pupr := preload("res://scripts/progress/pupr.gd")
const Level := preload("res://scripts/progress/level.gd")
const Takeaway := preload("res://scripts/progress/takeaway.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")

const VERSION := 1
const MODES := ["open_play", "doubles", "singles"]
## Record names reported in outcome.records_broken.
const RECORD_STREAK := "best_streak"
const RECORD_RALLY := "longest_rally"
const RECORD_RATING := "best_rating"
const DEFAULT_OPPONENT := 3.0


static func empty() -> Dictionary:
	return {"version": VERSION, "rating": Pupr.new_state(), "level": Level.new_state(),
		"records": _empty_records(), "stats": _empty_stats()}


static func _empty_records() -> Dictionary:
	return {"games": 0, "wins": 0, "best_streak": 0, "streak": 0, "longest_rally": 0, "best_rating": 0.0}


static func _empty_stats() -> Dictionary:
	return {"timing": {}, "misses": {}, "rated_games": 0, "rec_games": 0}


## One match into the book. The progress passed in is not changed. Returns {"progress", "outcome"}.
## Only rated summaries move the rating; every finished game moves Level, records and stats. A
## rated game left early is a rated loss and a lost game in the records, with no Level XP (it was
## not finished).
static func apply_match(progress: Dictionary, summary: Dictionary) -> Dictionary:
	var p := migrate(progress)
	var mode := str(summary.get("mode", ""))
	var left_early := bool(summary.get("left_early", false))
	var rated := bool(summary.get("rated", false))
	var counted := MODES.has(mode) and (rated or not left_early)
	var won := bool(summary.get("won", false)) and not left_early
	var r_state: Dictionary = p.rating
	var outcome := {"counted": counted, "rated": counted and rated,
		"rating_before": float(r_state.rating), "rating_after": float(r_state.rating), "delta": 0.0,
		"placement_game": 0, "unrated": Pupr.is_unrated(r_state), "provisional": bool(r_state.provisional),
		"level_before": int(p.level.level), "level_after": int(p.level.level),
		"xp_before": int(p.level.xp), "xp_after": int(p.level.xp), "xp_needed": Level.needed(int(p.level.level)),
		"levelled_up": false, "takeaway": Takeaway.pick(summary), "records_broken": []}
	if not counted:
		return {"progress": p, "outcome": outcome}
	# Rating.
	if rated:
		var score := _score(summary)
		var target := maxi(1, int(summary.get("target", 0)))
		var partner: Variant = summary.get("partner", {})
		var partner_rating := float(r_state.rating)
		if typeof(partner) == TYPE_DICTIONARY and (partner as Dictionary).has("rating"):
			partner_rating = float(partner.rating)
		var res := Pupr.apply(r_state, partner_rating, _opp_avg(summary.get("opponents", [])), won,
			absi(score[0] - score[1]), target)
		p.rating = res.state
		outcome.rating_after = res.after
		outcome.delta = res.delta
		outcome.placement_game = res.placement_game
		outcome.unrated = res.unrated
		outcome.provisional = res.provisional
	# Level: finished games only.
	if not left_early:
		var lv := Level.add(p.level, Level.xp_for_game(won, int(summary.get("points_won", 0))))
		p.level = lv.state
		outcome.level_after = lv.level_after
		outcome.xp_after = lv.xp_after
		outcome.xp_needed = lv.needed
		outcome.levelled_up = lv.levelled_up
	# Records.
	var rec: Dictionary = p.records
	var broken: Array = []
	rec.games = int(rec.games) + 1
	if won:
		rec.wins = int(rec.wins) + 1
		rec.streak = int(rec.streak) + 1
		if int(rec.streak) > int(rec.best_streak):
			if int(rec.best_streak) > 0: broken.append(RECORD_STREAK)
			rec.best_streak = rec.streak
	else:
		rec.streak = 0
	var rally := maxi(0, int(summary.get("longest_rally", 0)))
	if rally > int(rec.longest_rally):
		if int(rec.longest_rally) > 0: broken.append(RECORD_RALLY)
		rec.longest_rally = rally
	if rated and not Pupr.is_unrated(p.rating) and float(p.rating.rating) > float(rec.best_rating):
		if float(rec.best_rating) > 0.0: broken.append(RECORD_RATING)
		rec.best_rating = float(p.rating.rating)
	outcome.records_broken = broken
	# Stats.
	var st: Dictionary = p.stats
	_add_counts(st.timing, summary.get("timing", {}))
	_add_counts(st.misses, summary.get("misses", {}))
	if rated: st.rated_games = int(st.rated_games) + 1
	else: st.rec_games = int(st.rec_games) + 1
	return {"progress": p, "outcome": outcome}


## What the top bar and You show. Designed empty state: unrated, PLACEMENT_GAMES left,
## timing_share -1 (no reads yet), level 1.
static func view(progress: Dictionary) -> Dictionary:
	var p := migrate(progress)
	var r: Dictionary = p.rating
	var unrated := Pupr.is_unrated(r)
	return {"rating": float(r.rating), "rating_text": Brand.UNRATED if unrated else Brand.value_text(float(r.rating)),
		"unrated": unrated, "placement_left": Pupr.placement_left(r),
		"provisional": bool(r.provisional), "confidence": Pupr.confidence(r),
		"trend": (r.history as Array).duplicate(), "level": int(p.level.level), "xp": int(p.level.xp),
		"xp_needed": Level.needed(int(p.level.level)), "timing_share": timing_share(p.stats.timing),
		"records": (p.records as Dictionary).duplicate(true), "misses": (p.stats.misses as Dictionary).duplicate(true),
		"games": int(p.records.games), "rated_games": int(p.stats.rated_games)}


## Share of timing reads that were PERFECT or GOOD; -1 with no reads.
static func timing_share(timing: Dictionary) -> float:
	var on := 0
	var total := 0
	for word in timing:
		var n := maxi(0, int(timing[word]))
		total += n
		if Takeaway.ON_TIME.has(str(word).to_upper()): on += n
	return -1.0 if total <= 0 else float(on) / float(total)


## Any older (or hand-edited) progress to VERSION, keeping what it has. Version 0 is anything
## without a version: the sections it carries are kept, the rest start empty.
static func migrate(progress: Dictionary) -> Dictionary:
	var src: Dictionary = progress if typeof(progress) == TYPE_DICTIONARY else {}
	var p := empty()
	var rating: Variant = src.get("rating", {})
	# Version 0 kept the rating as a bare number with a game count beside it.
	if typeof(rating) == TYPE_FLOAT or typeof(rating) == TYPE_INT:
		rating = {"rating": float(rating), "games": int(src.get("rated_games", src.get("games", 0)))}
	p.rating = Pupr.normalized(rating if typeof(rating) == TYPE_DICTIONARY else {})
	var level: Variant = src.get("level", {})
	if typeof(level) == TYPE_FLOAT or typeof(level) == TYPE_INT:
		level = {"level": int(level), "xp": int(src.get("xp", 0))}
	p.level = Level.normalized(level if typeof(level) == TYPE_DICTIONARY else {})
	var rec: Variant = src.get("records", {})
	if typeof(rec) == TYPE_DICTIONARY:
		for key in p.records:
			if (rec as Dictionary).has(key):
				p.records[key] = maxf(0.0, float(rec[key])) if key == "best_rating" else maxi(0, int(rec[key]))
	var st: Variant = src.get("stats", {})
	if typeof(st) == TYPE_DICTIONARY:
		_add_counts(p.stats.timing, st.get("timing", {}))
		_add_counts(p.stats.misses, st.get("misses", {}))
		p.stats.rated_games = maxi(0, int(st.get("rated_games", 0)))
		p.stats.rec_games = maxi(0, int(st.get("rec_games", 0)))
	p.version = VERSION
	return p


static func _score(summary: Dictionary) -> Array:
	var s: Variant = summary.get("score", [])
	if typeof(s) != TYPE_ARRAY or (s as Array).size() < 2:
		return [0, 0]
	return [int(s[0]), int(s[1])]


static func _opp_avg(opponents: Variant) -> float:
	if typeof(opponents) != TYPE_ARRAY or (opponents as Array).is_empty():
		return DEFAULT_OPPONENT
	var total := 0.0
	for o in opponents:
		total += float(o.get("rating", DEFAULT_OPPONENT)) if typeof(o) == TYPE_DICTIONARY else DEFAULT_OPPONENT
	return total / float((opponents as Array).size())


static func _add_counts(into: Dictionary, raw: Variant) -> void:
	if typeof(raw) != TYPE_DICTIONARY:
		return
	for key in raw:
		var n := maxi(0, int(raw[key]))
		if n > 0:
			into[str(key)] = int(into.get(str(key), 0)) + n
