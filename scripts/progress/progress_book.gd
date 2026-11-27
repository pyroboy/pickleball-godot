extends RefCounted
## The progress schema and the ONLY place that changes it (docs/GAME_INTERFACE_UPDATE.md
## Stage 3: PUPR, Level, the takeaway, records). Pure logic on plain Dictionaries: no file
## I/O (the profile store saves what this returns), no clock, no game.gd. No class_name:
## preload by path.
##
## PROGRESS (version VERSION = 2):
##   {version: int,
##    rating:  Pupr.new_state()  {games, rating, history, placement_done, provisional, settled_at_games},
##    level:   Level.new_state() {level, xp, total_xp},
##    records: {games, wins, best_streak, streak, longest_rally, best_rating (0.0 until rated)},
##    stats:   {timing: {word: n}, misses: {cause: n}, rated_games, rec_games},
##    # Stage 4 (version 2). Version 1 and version 0 files keep everything they had.
##    shots:   {key: entry}        OWNED by scripts/progress/shot_book.gd (this file only carries it),
##    badges:  {id: entry}         OWNED by scripts/progress/badges.gd (this file only carries it),
##    daily:   Daily.new_state() {date, id, done, done_total, first_win_date} (scripts/progress/daily.gd),
##    cup:     {played, gold, silver, bronze, best: "" | "bronze" | "silver" | "gold"},
##    king:    {best_reign: int}   games in a row held on the challenge court,
##    seen:    {shots: [id], badges: [id]}   ids that are NEW and not yet seen: rules append
##                                 (add_new), screens clear (ProgressService.mark_seen).}
##
## SUMMARY (one finished match; MatchStats produces it):
##   {mode: "open_play" | "doubles" | "singles" | "tournament",
##    rated: bool,                 # counts for the rating (a Rated court game; a tournament
##                                 # game is rated when its summary says so)
##    won: bool,
##    left_early: bool,            # a rated game left after its first serve: a rated loss
##    score: [ours, theirs], target: int, format: int,
##    partner: {id, name, rating, level} or {} (singles),
##    opponents: [{id, name, rating, level}],
##    points_won: int, points_lost: int,
##    misses: {cause: n},          # the player's own misses: EARLY, LATE, MOVING,
##                                 # TOO LOW TO DRIVE, LOW STAMINA, NET, OUT
##    timing: {word: n},           # timing reads: PERFECT, GOOD, EARLY, LATE
##    longest_rally: int, minutes: float, date: "YYYY-MM-DD",
##    # Stage 4:
##    shots: {raw_key: {used, perfect, landed}},  # your own hits by ShotNames.classify key
##                                 # (scripts/progress/shot_tracker.gd); mapping to book
##                                 # entries is shot_book.gd's job
##    court_rule: int,             # lineup "court_rule" (an int; lineup "rule" is display
##                                 # text): 0 plain court, 1 challenge court (King)
##    event: String}               # lineup "event": "" or "tournament"
## Practice and lessons produce no summary (or a mode outside MODES: nothing counts).
##
## OUTCOME (apply_match) keeps every Stage 3 key and adds: xp_gained (the Level add, bonuses
## included), first_win_bonus: bool, daily_done: bool, daily: Daily.view of the summary's date,
## rewards: [REWARD]. A REWARD is {kind, id, big: bool, title, line, tier: int}; kinds made here:
## level_up (big), first_win, daily, record, medal (apply_event). Rule files add their own.

const Pupr := preload("res://scripts/progress/pupr.gd")
const Level := preload("res://scripts/progress/level.gd")
const Takeaway := preload("res://scripts/progress/takeaway.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")
const Daily := preload("res://scripts/progress/daily.gd")

const VERSION := 2
const MODES := ["open_play", "doubles", "singles", "tournament"]
## Medals from worst to best (cup.best is "" or one of these).
const MEDALS := ["bronze", "silver", "gold"]
## Areas with NEW marks (progress.seen).
const SEEN_AREAS := ["shots", "badges"]
## Reward kinds made in this file.
const REWARD_LEVEL_UP := "level_up"
const REWARD_FIRST_WIN := "first_win"
const REWARD_DAILY := "daily"
const REWARD_RECORD := "record"
const REWARD_MEDAL := "medal"
## Reward words, one place.
const REWARD_WORDS := {
	"level_title": "Level %d",
	"level_line": "New level reached",
	"first_win_title": "First win of the day",
	"first_win_line": "Double Level progress: +%d XP",
	"daily_title": "Daily challenge done",
	"daily_line": "%s: +%d XP",
	"record_best_streak": "New best win streak",
	"record_best_streak_line": "%d wins in a row",
	"record_longest_rally": "New longest rally",
	"record_longest_rally_line": "%d shots",
	"record_best_rating": "New best rating",
	"record_best_rating_line": "%s",
	"record_king_reign": "New longest reign",
	"record_king_reign_line": "%d games on the challenge court",
	"medal_gold": "Gold medal",
	"medal_silver": "Silver medal",
	"medal_bronze": "Bronze medal",
	"medal_line": "Tournament",
}
const RECORD_KING := "king_reign"
## Record names reported in outcome.records_broken.
const RECORD_STREAK := "best_streak"
const RECORD_RALLY := "longest_rally"
const RECORD_RATING := "best_rating"
const DEFAULT_OPPONENT := 3.0


static func empty() -> Dictionary:
	return {"version": VERSION, "rating": Pupr.new_state(), "level": Level.new_state(),
		"records": _empty_records(), "stats": _empty_stats(),
		"shots": {}, "badges": {}, "daily": Daily.new_state(), "cup": _empty_cup(),
		"king": {"best_reign": 0}, "seen": _empty_seen()}


static func _empty_cup() -> Dictionary:
	return {"played": 0, "gold": 0, "silver": 0, "bronze": 0, "best": ""}


static func _empty_seen() -> Dictionary:
	return {"shots": [], "badges": []}


static func _empty_records() -> Dictionary:
	return {"games": 0, "wins": 0, "best_streak": 0, "streak": 0, "longest_rally": 0, "best_rating": 0.0}


static func _empty_stats() -> Dictionary:
	return {"timing": {}, "misses": {}, "rated_games": 0, "rec_games": 0}


## One match into the book. The progress passed in is not changed. Returns {"progress", "outcome"}.
## Only rated summaries move the rating; every finished game moves Level, records and stats. A
## rated game left early is a rated loss and a lost game in the records, with no Level XP (it was
## not finished). Stage 4: the first win of each date doubles that game's Level XP; finishing the
## day's challenge adds Daily.BONUS_XP to the same Level add; outcome.rewards lists what was won.
static func apply_match(progress: Dictionary, summary: Dictionary) -> Dictionary:
	var p := migrate(progress)
	var mode := str(summary.get("mode", ""))
	var left_early := bool(summary.get("left_early", false))
	var rated := bool(summary.get("rated", false))
	var counted := MODES.has(mode) and (rated or not left_early)
	var won := bool(summary.get("won", false)) and not left_early
	var date := str(summary.get("date", "")).strip_edges()
	var r_state: Dictionary = p.rating
	var outcome := {"counted": counted, "rated": counted and rated,
		"rating_before": float(r_state.rating), "rating_after": float(r_state.rating), "delta": 0.0,
		"placement_game": 0, "unrated": Pupr.is_unrated(r_state), "provisional": bool(r_state.provisional),
		"level_before": int(p.level.level), "level_after": int(p.level.level),
		"xp_before": int(p.level.xp), "xp_after": int(p.level.xp), "xp_needed": Level.needed(int(p.level.level)),
		"levelled_up": false, "takeaway": Takeaway.pick(summary), "records_broken": [],
		"xp_gained": 0, "first_win_bonus": false, "daily_done": false,
		"daily": Daily.view(p.daily, date), "rewards": []}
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
	# The daily challenge, once per date (a game left early never meets it).
	var daily_res := Daily.apply(p.daily, summary)
	p.daily = daily_res.state
	outcome.daily_done = bool(daily_res.done_now)
	# Level: finished games only. The first win of the date doubles the game's XP.
	if not left_early:
		var game_xp := Level.xp_for_game(won, int(summary.get("points_won", 0)))
		var first_win := won and date != "" and str(p.daily.first_win_date) != date
		if first_win:
			p.daily.first_win_date = date
			outcome.first_win_bonus = true
		outcome.xp_gained = game_xp * (2 if first_win else 1) + (Daily.BONUS_XP if outcome.daily_done else 0)
		var lv := Level.add(p.level, int(outcome.xp_gained))
		p.level = lv.state
		outcome.level_after = lv.level_after
		outcome.xp_after = lv.xp_after
		outcome.xp_needed = lv.needed
		outcome.levelled_up = lv.levelled_up
	outcome.daily = Daily.view(p.daily, date)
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
	outcome.rewards = _match_rewards(p, outcome)
	return {"progress": p, "outcome": outcome}


## The rewards this file makes for one counted match, big first.
static func _match_rewards(p: Dictionary, outcome: Dictionary) -> Array:
	var out: Array = []
	if bool(outcome.levelled_up):
		var lvl := int(outcome.level_after)
		out.append(reward(REWARD_LEVEL_UP, "level_%d" % lvl, true, REWARD_WORDS.level_title % lvl, REWARD_WORDS.level_line))
	if bool(outcome.first_win_bonus):
		var game_xp := int(outcome.xp_gained) - (Daily.BONUS_XP if bool(outcome.daily_done) else 0)
		out.append(reward(REWARD_FIRST_WIN, "first_win_%s" % str(p.daily.first_win_date), false,
			REWARD_WORDS.first_win_title, REWARD_WORDS.first_win_line % int(game_xp / 2.0)))
	if bool(outcome.daily_done):
		out.append(reward(REWARD_DAILY, "daily_%s" % str(p.daily.id), false, REWARD_WORDS.daily_title,
			REWARD_WORDS.daily_line % [str(outcome.daily.text), Daily.BONUS_XP]))
	for name in outcome.records_broken:
		out.append(_record_reward(str(name), p))
	return out


static func _record_reward(name: String, p: Dictionary) -> Dictionary:
	var line := ""
	match name:
		RECORD_STREAK: line = REWARD_WORDS.record_best_streak_line % int(p.records.best_streak)
		RECORD_RALLY: line = REWARD_WORDS.record_longest_rally_line % int(p.records.longest_rally)
		RECORD_RATING: line = REWARD_WORDS.record_best_rating_line % Brand.value_text(float(p.records.best_rating))
		RECORD_KING: line = REWARD_WORDS.record_king_reign_line % int(p.king.best_reign)
	return reward(REWARD_RECORD, name, false, str(REWARD_WORDS.get("record_" + name, name)), line)


## One REWARD dict (the shape every screen reads).
static func reward(kind: String, id: String, big: bool, title: String, line: String, tier := 0) -> Dictionary:
	return {"kind": kind, "id": id, "big": big, "title": title, "line": line, "tier": tier}


## Something outside a match. Returns {"progress", "outcome": {"rewards": []}}; the progress
## passed in is not changed. Kinds:
##   {"kind": "medal", "medal": "gold" | "silver" | "bronze"}: cup.played + 1, that medal + 1,
##     cup.best = the better of best and this medal; a medal reward (small, tier 1-3).
##   {"kind": "king_reign", "games": n}: king.best_reign = max; a record reward when an earlier
##     non-zero best is beaten.
##   {"kind": "trial_passed", "shot": key} and any other kind: no change here (rules handle them).
static func apply_event(progress: Dictionary, event: Dictionary) -> Dictionary:
	var p := migrate(progress)
	var rewards: Array = []
	match str(event.get("kind", "")):
		"medal":
			var medal := str(event.get("medal", "")).to_lower()
			if MEDALS.has(medal):
				var cup: Dictionary = p.cup
				cup.played = int(cup.played) + 1
				cup[medal] = int(cup[medal]) + 1
				if MEDALS.find(medal) > MEDALS.find(str(cup.best)): cup.best = medal
				rewards.append(reward(REWARD_MEDAL, medal, false, str(REWARD_WORDS["medal_" + medal]),
					REWARD_WORDS.medal_line, MEDALS.find(medal) + 1))
		"king_reign":
			var games := maxi(0, int(event.get("games", 0)))
			var before := int(p.king.best_reign)
			if games > before:
				p.king.best_reign = games
				if before > 0: rewards.append(_record_reward(RECORD_KING, p))
	return {"progress": p, "outcome": {"rewards": rewards}}


## Mark `id` NEW in `area` ("shots" or "badges"); a second add of the same id does nothing.
## Changes the progress passed in (rules call it on the copy they return).
static func add_new(progress: Dictionary, area: String, id: String) -> void:
	if not SEEN_AREAS.has(area) or id == "": return
	if typeof(progress.get("seen", null)) != TYPE_DICTIONARY: progress["seen"] = _empty_seen()
	var seen: Dictionary = progress.seen
	if typeof(seen.get(area, null)) != TYPE_ARRAY: seen[area] = []
	if not (seen[area] as Array).has(id): (seen[area] as Array).append(id)


## Clear NEW marks in `area`: the ids given, or all when ids is empty. Changes the progress passed in.
static func clear_new(progress: Dictionary, area: String, ids: Array = []) -> void:
	if typeof(progress.get("seen", null)) != TYPE_DICTIONARY or typeof(progress.seen.get(area, null)) != TYPE_ARRAY: return
	if ids.is_empty():
		progress.seen[area] = []
		return
	var keep: Array = []
	for id in progress.seen[area]:
		if not ids.has(id): keep.append(id)
	progress.seen[area] = keep


## What the top bar, You and the court board show. Designed empty state: unrated,
## PLACEMENT_GAMES left, timing_share -1 (no reads yet), level 1, no medals, nothing new.
## `today` ("YYYY-MM-DD") picks the daily challenge; this file reads no clock, so callers pass
## it (ProgressService.view does); "" shows the challenge for no date, not done.
static func view(progress: Dictionary, today := "") -> Dictionary:
	var p := migrate(progress)
	var r: Dictionary = p.rating
	var unrated := Pupr.is_unrated(r)
	return {"rating": float(r.rating), "rating_text": Brand.UNRATED if unrated else Brand.value_text(float(r.rating)),
		"unrated": unrated, "placement_left": Pupr.placement_left(r),
		"provisional": bool(r.provisional), "confidence": Pupr.confidence(r),
		"trend": (r.history as Array).duplicate(), "level": int(p.level.level), "xp": int(p.level.xp),
		"xp_needed": Level.needed(int(p.level.level)), "timing_share": timing_share(p.stats.timing),
		"records": (p.records as Dictionary).duplicate(true), "misses": (p.stats.misses as Dictionary).duplicate(true),
		"games": int(p.records.games), "rated_games": int(p.stats.rated_games),
		"daily": Daily.view(p.daily, today), "cup": (p.cup as Dictionary).duplicate(true),
		"king": (p.king as Dictionary).duplicate(true),
		"new": {"shots": (p.seen.shots as Array).size(), "badges": (p.seen.badges as Array).size()}}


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
## without a version: the sections it carries are kept, the rest start empty. Version 1 (Stage 3)
## gains the Stage 4 sections empty.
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
	# Stage 4. shots and badges belong to their rule files: carried as they are.
	for owned in ["shots", "badges"]:
		var v: Variant = src.get(owned, {})
		p[owned] = (v as Dictionary).duplicate(true) if typeof(v) == TYPE_DICTIONARY else {}
	p.daily = Daily.normalized(src.get("daily", {}))
	var cup: Variant = src.get("cup", {})
	if typeof(cup) == TYPE_DICTIONARY:
		for key in ["played", "gold", "silver", "bronze"]:
			p.cup[key] = maxi(0, int(cup.get(key, 0))) if typeof(cup.get(key, 0)) in [TYPE_INT, TYPE_FLOAT] else 0
		p.cup.best = str(cup.get("best", "")) if MEDALS.has(str(cup.get("best", ""))) else ""
	var king: Variant = src.get("king", {})
	if typeof(king) == TYPE_DICTIONARY and typeof(king.get("best_reign", 0)) in [TYPE_INT, TYPE_FLOAT]:
		p.king.best_reign = maxi(0, int(king.get("best_reign", 0)))
	var seen: Variant = src.get("seen", {})
	if typeof(seen) == TYPE_DICTIONARY:
		for area in SEEN_AREAS:
			var ids: Variant = seen.get(area, [])
			if typeof(ids) == TYPE_ARRAY:
				for id in ids:
					if typeof(id) == TYPE_STRING: add_new(p, area, id)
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
