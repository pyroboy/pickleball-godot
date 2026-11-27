extends SceneTree
## The daily challenge (scripts/progress/daily.gd, Stage 4): a deterministic id per date from its
## own hash (not String.hash), every challenge checkable from a match summary (met and not met),
## done once per date, the view, no streak field, no clock or network in the file.
## Pure: no files, no scenes. Run: godot --headless --path . -s tools/daily_tests.gd

const Daily := preload("res://scripts/progress/daily.gd")

var _fails := 0
var _checks := 0


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _summary(extra: Dictionary = {}) -> Dictionary:
	var s := {"mode": "open_play", "rated": false, "won": false, "left_early": false, "score": [3, 7], "target": 7,
		"points_won": 3, "points_lost": 7, "misses": {}, "timing": {}, "longest_rally": 4, "date": "2026-11-27",
		"shots": {}, "court_rule": 0, "event": ""}
	s.merge(extra, true)
	return s


## Per challenge: a summary that meets it (and only the plain base, which meets none, otherwise).
const MEETS := {
	"win": {"won": true, "score": [7, 3], "points_won": 7},
	"rally_10": {"longest_rally": 10},
	"perfect_5": {"timing": {"PERFECT": 5, "LATE": 2}},
	"dinks_8": {"shots": {"DINK": {"used": 6, "perfect": 1, "landed": 5}, "ROLL_DINK": {"used": 3, "perfect": 0, "landed": 3}, "DRIVE": {"used": 9, "perfect": 0, "landed": 9}}},
	"points_5": {"points_won": 5},
	"rated": {"rated": true},
	"king": {"won": true, "court_rule": 1, "points_won": 4, "score": [7, 5]},
	"good_10": {"timing": {"PERFECT": 4, "GOOD": 6}},
}
## Per challenge: a near miss that does not meet it.
const NEAR := {
	"win": {"won": false},
	"rally_10": {"longest_rally": 9},
	"perfect_5": {"timing": {"PERFECT": 4, "GOOD": 9}},
	"dinks_8": {"shots": {"DINK": {"used": 9, "perfect": 0, "landed": 4}, "SLICE_DINK": {"used": 3, "perfect": 0, "landed": 3}, "DINKY": {"used": 5, "landed": 5}}},
	"points_5": {"points_won": 4},
	"rated": {"rated": false},
	"king": {"won": true, "court_rule": 0, "points_won": 4},
	"good_10": {"timing": {"PERFECT": 4, "GOOD": 5, "EARLY": 8}},
}


func _init() -> void:
	# Ids and words.
	var ids: Array = Daily.CHALLENGES.map(func(c): return str(c.id))
	var unique := {}
	for id in ids: unique[id] = true
	_check(ids.size() >= 6 and ids.size() <= 10 and unique.size() == ids.size(), "about 8 challenges, unique ids (%d)" % ids.size())
	_check(Daily.CHALLENGES.all(func(c): return Daily.WORDS.values().has(c.text) and str(c.text) != ""), "every challenge's text is in WORDS")
	_check(MEETS.keys().size() == ids.size() and ids.all(func(i): return MEETS.has(i) and NEAR.has(i)), "this test covers every challenge")
	# Every challenge checkable from a summary.
	var base := _summary()
	_check(ids.all(func(i): return not Daily.met(i, base)), "a plain lost game meets none")
	for id in ids:
		_check(Daily.met(id, _summary(MEETS[id])), "%s met from the summary" % id)
		_check(not Daily.met(id, _summary(NEAR[id])), "%s not met by a near miss" % id)
		_check(not Daily.met(id, _summary(MEETS[id]).merged({"left_early": true}, true)), "%s never met by a game left early" % id)
	_check(not Daily.met("nope", _summary(MEETS.win)), "an unknown id is never met")
	_check(Daily.dinks_landed(_summary(MEETS.dinks_8)) == 8 and Daily.dinks_landed(_summary({"shots": 4})) == 0, "dinks: DINK and *_DINK landed counts only")
	# Deterministic ids.
	_check(Daily._hash("2026-11-27") == 4279824600, "own FNV-1a hash (2026-11-27 -> 4279824600)")
	_check(Daily.today_id("2026-11-27") == str(Daily.CHALLENGES[4279824600 % Daily.CHALLENGES.size()].id), "today_id from the hash")
	var stable := true
	var seen := {}
	var t := int(Time.get_unix_time_from_datetime_string("2026-01-01T12:00:00"))
	for d in 365:
		var date := Time.get_date_string_from_unix_time(t + d * 86400)
		var a := Daily.today_id(date)
		stable = stable and a == Daily.today_id(date) and a == Daily.today_id(" %s " % date) and ids.has(a)
		seen[a] = int(seen.get(a, 0)) + 1
	_check(stable, "the same date always gives the same id")
	_check(seen.size() == ids.size(), "a year of dates uses every challenge (%s)" % [seen])
	# State, apply and view.
	var st := Daily.new_state()
	_check(st == {"date": "", "id": "", "done": false, "done_total": 0, "first_win_date": ""}, "new_state fields")
	var no_streak := true
	for k in st.keys() + Daily.normalized({"streak": 9, "best_streak": 3}).keys() + Daily.view(st, "2026-11-27").keys():
		no_streak = no_streak and not str(k).to_lower().contains("streak")
	_check(no_streak, "no streak field anywhere (state, normalized, view)")
	var date := "2026-11-27"
	var id := Daily.today_id(date)
	var v0 := Daily.view(st, date)
	_check(v0.id == id and v0.text == Daily.challenge(id).text and not v0.done and not v0.first_win_claimed and v0.keys().size() == 4,
		"view: {id, text, done, first_win_claimed} (%s)" % [v0])
	var miss := Daily.apply(st, _summary({"date": date}))
	_check(not miss.done_now and miss.state.date == date and miss.state.id == id and not miss.state.done, "a game that does not meet it: seen, not done")
	var hit := Daily.apply(miss.state, _summary(MEETS[id]).merged({"date": date}, true))
	_check(hit.done_now and hit.state.done and int(hit.state.done_total) == 1 and Daily.view(hit.state, date).done, "met: done now, done_total 1")
	var again := Daily.apply(hit.state, _summary(MEETS[id]).merged({"date": date}, true))
	_check(not again.done_now and int(again.state.done_total) == 1, "once per date")
	_check(not Daily.view(hit.state, "2026-11-28").done, "another day is not done")
	_check(not st.done and int(st.done_total) == 0, "apply leaves the state passed in alone")
	var undated := Daily.apply(st, _summary(MEETS.win).merged({"date": ""}, true))
	_check(not undated.done_now, "a summary without a date changes nothing")
	var claimed := st.duplicate()
	claimed.first_win_date = date
	_check(Daily.view(claimed, date).first_win_claimed and not Daily.view(claimed, "2026-11-28").first_win_claimed, "first_win_claimed is today's only")
	_check(Daily.normalized({"done_total": -3, "done": "yes", "date": 5}) == Daily.new_state(), "bad stored values reset")
	_check(Daily.BONUS_XP == 100, "BONUS_XP 100")
	# No clock, no network, nothing bought.
	var src := FileAccess.get_file_as_string("res://scripts/progress/daily.gd")
	var code := ""
	for line in src.split("\n"):
		if not line.strip_edges().begins_with("#"): code += line + "\n"
	_check(not code.contains("Time.") and not code.contains("HTTP") and not code.contains("StreamPeer") and not code.contains("OS."),
		"daily.gd reads no clock and opens no connection")
	print("DAILY  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
