extends RefCounted
## The one daily challenge (docs/GAME_INTERFACE_UPDATE.md Stage 4; docs/NORTH_STAR.md "Daily:
## one challenge, and the first win of the day gives double Level progress. No streak").
## Pure: no clock, no file, no network. Callers pass the local date
## ("YYYY-MM-DD", Time.get_date_string_from_system()). No class_name: preload by path.
##
## STATE (progress.daily, saved by progress_book.gd):
##   {date: "", id: "", done: false, done_total: 0, first_win_date: ""}
##   date / id / done: today's challenge as last seen; done_total: challenges finished, ever;
##   first_win_date: the date of the last first-win bonus (progress_book.gd sets it).
## There is no streak field on purpose: missing a day costs nothing.
##
## Every check reads only the match SUMMARY (progress_book.gd header). Practice and lessons
## never produce a summary, so they never reach apply().

## Level XP added once, the first time today's challenge is finished.
const BONUS_XP := 100

## Challenge words, one place.
const WORDS := {
	"win": "Win a game",
	"rally_10": "Play a 10-shot rally",
	"perfect_5": "Hit 5 PERFECT shots in one game",
	"dinks_8": "Land 8 dinks in one game",
	"points_5": "Win 5 points in one game",
	"rated": "Play a Rated game",
	"king": "Win a game on the challenge court",
	"good_10": "Time 10 shots PERFECT or GOOD in one game",
}

## {id, text, check}. check names a rule in _met(); every rule reads the summary only.
const CHALLENGES := [
	{"id": "win", "text": WORDS.win, "check": "won"},
	{"id": "rally_10", "text": WORDS.rally_10, "check": "longest_rally>=10"},
	{"id": "perfect_5", "text": WORDS.perfect_5, "check": "timing.PERFECT>=5"},
	{"id": "dinks_8", "text": WORDS.dinks_8, "check": "dinks_landed>=8"},
	{"id": "points_5", "text": WORDS.points_5, "check": "points_won>=5"},
	{"id": "rated", "text": WORDS.rated, "check": "rated"},
	{"id": "king", "text": WORDS.king, "check": "won_on_rule_1"},
	{"id": "good_10", "text": WORDS.good_10, "check": "timing_on>=10"},
]


static func new_state() -> Dictionary:
	return {"date": "", "id": "", "done": false, "done_total": 0, "first_win_date": ""}


## Any stored daily state to the current shape (bad fields reset).
static func normalized(state: Variant) -> Dictionary:
	var out := new_state()
	if typeof(state) != TYPE_DICTIONARY:
		return out
	var s: Dictionary = state
	out.date = str(s.get("date", "")) if typeof(s.get("date", "")) == TYPE_STRING else ""
	out.id = str(s.get("id", "")) if typeof(s.get("id", "")) == TYPE_STRING else ""
	out.done = bool(s.get("done", false)) if typeof(s.get("done", false)) == TYPE_BOOL else false
	var total: Variant = s.get("done_total", 0)
	out.done_total = maxi(0, int(total)) if typeof(total) in [TYPE_INT, TYPE_FLOAT] else 0
	out.first_win_date = str(s.get("first_win_date", "")) if typeof(s.get("first_win_date", "")) == TYPE_STRING else ""
	return out


## A small deterministic string hash (FNV-1a, 32 bit) over the date's UTF-8 bytes. Not
## String.hash(): that one is not promised to stay the same across engine versions.
static func _hash(text: String) -> int:
	var h := 2166136261
	for b in text.to_utf8_buffer():
		h = ((h ^ int(b)) * 16777619) & 0xFFFFFFFF
	return h


## Today's challenge id; the same date always gives the same id. Neighbouring days are spread
## by the hash (the same challenge can come twice in a row; that is fine).
static func today_id(date: String) -> String:
	return str(CHALLENGES[_hash(date.strip_edges()) % CHALLENGES.size()].id)


static func challenge(id: String) -> Dictionary:
	for c in CHALLENGES:
		if str(c.id) == id: return c
	return {}


## What the court board shows: {id, text, done (today), first_win_claimed (today)}.
static func view(state: Variant, date: String) -> Dictionary:
	var s := normalized(state)
	var id := today_id(date)
	return {"id": id, "text": str(challenge(id).get("text", "")),
		"done": str(s.date) == date and str(s.id) == id and bool(s.done),
		"first_win_claimed": date != "" and str(s.first_win_date) == date}


## One counted match. Returns {state, done_now}: done_now is true only the first time today's
## challenge is met today. The state passed in is not changed.
static func apply(state: Variant, summary: Dictionary) -> Dictionary:
	var s := normalized(state)
	var date := str(summary.get("date", "")).strip_edges()
	if date == "":
		return {"state": s, "done_now": false}
	var id := today_id(date)
	if str(s.date) != date or str(s.id) != id:
		s.date = date
		s.id = id
		s.done = false
	var done_now := false
	if not bool(s.done) and met(id, summary):
		s.done = true
		s.done_total = int(s.done_total) + 1
		done_now = true
	return {"state": s, "done_now": done_now}


## Whether the summary meets challenge `id`.
static func met(id: String, summary: Dictionary) -> bool:
	if bool(summary.get("left_early", false)):
		return false
	var c := challenge(id)
	if c.is_empty():
		return false
	var timing: Dictionary = summary.get("timing", {}) if summary.get("timing", {}) is Dictionary else {}
	match str(c.check):
		"won": return bool(summary.get("won", false))
		"longest_rally>=10": return int(summary.get("longest_rally", 0)) >= 10
		"timing.PERFECT>=5": return int(timing.get("PERFECT", 0)) >= 5
		"dinks_landed>=8": return dinks_landed(summary) >= 8
		"points_won>=5": return int(summary.get("points_won", 0)) >= 5
		"rated": return bool(summary.get("rated", false))
		"won_on_rule_1": return bool(summary.get("won", false)) and int(summary.get("court_rule", 0)) == 1
		"timing_on>=10": return int(timing.get("PERFECT", 0)) + int(timing.get("GOOD", 0)) >= 10
	return false


## Landed dinks in summary.shots: the raw key DINK and every key ending in _DINK.
static func dinks_landed(summary: Dictionary) -> int:
	var shots: Variant = summary.get("shots", {})
	if typeof(shots) != TYPE_DICTIONARY:
		return 0
	var n := 0
	for key in shots:
		var k := str(key)
		if k == "DINK" or k.ends_with("_DINK"):
			var entry: Variant = shots[key]
			if entry is Dictionary: n += maxi(0, int((entry as Dictionary).get("landed", 0)))
	return n
