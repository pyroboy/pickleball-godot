extends SceneTree
## Headless tests for the progress model (Stage 3): scripts/progress/pupr.gd, level.gd,
## takeaway.gd, progress_book.gd. Pure logic: no files, no scenes.
## Run: godot --headless --path . -s tools/progress_model_tests.gd   (exits 1 on failure)

const Pupr := preload("res://scripts/progress/pupr.gd")
const Level := preload("res://scripts/progress/level.gd")
const Takeaway := preload("res://scripts/progress/takeaway.gd")
const Book := preload("res://scripts/progress/progress_book.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")

var _fails := 0
var _checks := 0


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if cond:
		print("PASS  ", label)
	else:
		_fails += 1
		print("FAIL  ", label)


func _init() -> void:
	_test_placement()
	_test_provisional()
	_test_clamp()
	_test_surprise()
	_test_margin()
	_test_no_time()
	_test_confidence()
	_test_book_rec_and_rated()
	_test_left_early()
	_test_level()
	_test_takeaway()
	_test_empty_view()
	_test_migrate()
	_test_brand_words()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _summary(rated: bool, won: bool, extra: Dictionary = {}) -> Dictionary:
	var s := {"mode": "open_play", "rated": rated, "won": won, "left_early": false,
		"score": [7, 4] if won else [4, 7], "target": 7, "format": 1,
		"partner": {"id": "pia", "name": "Pia", "rating": 3.0, "level": 0},
		"opponents": [{"id": "dex", "name": "Dex", "rating": 3.0, "level": 2}, {"id": "mara", "name": "Mara", "rating": 3.0, "level": 2}],
		"points_won": 7 if won else 4, "points_lost": 4 if won else 7,
		"misses": {"LATE": 2}, "timing": {"PERFECT": 3, "LATE": 2}, "longest_rally": 9, "minutes": 4.5, "date": "2026-11-27"}
	s.merge(extra, true)
	return s


func _test_placement() -> void:
	var st := Pupr.new_state()
	var ok_unrated := true
	var ok_games := true
	for g in 5:
		var r := Pupr.apply(st, 3.0, 3.0, g % 2 == 0, 3, 7)
		st = r.state
		if g < 4:
			ok_unrated = ok_unrated and r.unrated and Pupr.is_unrated(st)
		ok_games = ok_games and int(r.placement_game) == g + 1
	_check(ok_unrated, "games 1-4 are unrated")
	_check(ok_games, "placement_game counts 1..5")
	var view := Book.view({"version": Book.VERSION, "rating": st})
	_check(not view.unrated and view.placement_left == 0 and view.rating_text == Brand.value_text(st.rating),
		"after game 5 the rating is shown (%s)" % view.rating_text)
	var r6 := Pupr.apply(st, 3.0, 3.0, true, 3, 7)
	_check(int(r6.placement_game) == 0 and not r6.unrated, "game 6 is not a placement game")
	var four := Pupr.new_state()
	for g in 4:
		four = Pupr.apply(four, 3.0, 3.0, true, 3, 7).state
	var v4 := Book.view({"version": Book.VERSION, "rating": four})
	_check(v4.unrated and v4.placement_left == 1 and v4.rating_text == Brand.UNRATED and float(four.rating) > Pupr.START,
		"after 4 games: computed (%.2f) but shown Unrated, 1 left" % float(four.rating))


func _test_provisional() -> void:
	var st := Pupr.new_state()
	var ok := true
	var settled_seen := 0
	var settled_value := -1
	for g in Pupr.SETTLE_GAMES + 10:
		var r := Pupr.apply(st, 3.0, 3.0, g % 3 != 0, 2, 7)
		st = r.state
		var games: int = st.games
		ok = ok and (bool(r.provisional) == (games < Pupr.SETTLE_GAMES))
		if int(st.settled_at_games) > 0:
			if settled_value < 0:
				settled_value = int(st.settled_at_games)
				settled_seen = games
			ok = ok and int(st.settled_at_games) == settled_value
	_check(ok, "provisional exactly until SETTLE_GAMES (%d)" % Pupr.SETTLE_GAMES)
	_check(settled_value == Pupr.SETTLE_GAMES and settled_seen == Pupr.SETTLE_GAMES,
		"settled_at_games recorded once, at %d" % settled_value)
	_check(Pupr.SETTLE_GAMES > 12, "settles well over a dozen games")
	_check(Pupr.k_for(0) > Pupr.k_for(5) and Pupr.k_for(5) > Pupr.k_for(Pupr.SETTLE_GAMES)
		and is_equal_approx(Pupr.k_for(Pupr.SETTLE_GAMES), Pupr.k_for(100)), "steps shrink with games, then hold")


func _test_clamp() -> void:
	var hi := Pupr.new_state()
	var lo := Pupr.new_state()
	for g in 200:
		hi = Pupr.apply(hi, 8.0, 8.0, true, 7, 7).state
		lo = Pupr.apply(lo, 2.0, 2.0, false, 7, 7).state
	_check(is_equal_approx(float(hi.rating), Pupr.MAX) or float(hi.rating) <= Pupr.MAX, "never above 8.0 (%.3f)" % float(hi.rating))
	_check(float(lo.rating) >= Pupr.MIN, "never below 2.0 (%.3f)" % float(lo.rating))
	var top := Pupr.normalized({"games": 30, "rating": 7.99})
	var r := Pupr.apply(top, 8.0, 8.0, true, 7, 7)
	_check(float(r.after) <= Pupr.MAX and float(r.after) >= 7.99, "clamped at the top")
	var bottom := Pupr.normalized({"games": 30, "rating": 2.01})
	var r2 := Pupr.apply(bottom, 2.0, 2.0, false, 7, 7)
	_check(float(r2.after) >= Pupr.MIN and float(r2.after) <= 2.01, "clamped at the bottom")
	_check(is_equal_approx(float(Pupr.normalized({"rating": 12.0}).rating), Pupr.MAX)
		and is_equal_approx(float(Pupr.normalized({"rating": -1}).rating), Pupr.MIN), "loaded values are clamped")


func _test_surprise() -> void:
	var st := Pupr.normalized({"games": 8, "rating": 3.5})
	var upset := Pupr.apply(st, 3.5, 4.5, true, 2, 7)
	var easy := Pupr.apply(st, 3.5, 2.5, true, 2, 7)
	_check(float(upset.delta) > float(easy.delta) and float(easy.delta) > 0.0,
		"beating a stronger pair gains more (%.3f vs %.3f)" % [upset.delta, easy.delta])
	var bad_loss := Pupr.apply(st, 3.5, 2.5, false, 2, 7)
	var fair_loss := Pupr.apply(st, 3.5, 4.5, false, 2, 7)
	_check(float(bad_loss.delta) < float(fair_loss.delta) and float(fair_loss.delta) < 0.0,
		"losing to a weaker pair costs more (%.3f vs %.3f)" % [bad_loss.delta, fair_loss.delta])
	var strong_partner := Pupr.apply(st, 5.0, 4.0, true, 2, 7)
	var weak_partner := Pupr.apply(st, 2.5, 4.0, true, 2, 7)
	_check(float(weak_partner.delta) > float(strong_partner.delta), "team average: a win with a weaker partner gains more")
	_check(st.rating == 3.5 and st.games == 8, "apply leaves the state passed in alone")


func _test_margin() -> void:
	var st := Pupr.normalized({"games": 8, "rating": 3.5})
	var prev_win := -INF
	var prev_loss := INF
	var mono := true
	var win_by: Array = []
	for m in range(1, 8):
		var w: float = Pupr.apply(st, 3.5, 3.5, true, m, 7).delta
		var l: float = Pupr.apply(st, 3.5, 3.5, false, m, 7).delta
		mono = mono and w > prev_win and l < prev_loss
		prev_win = w
		prev_loss = l
		win_by.append(w)
	_check(mono, "margin: a bigger win gains more, a bigger loss costs more")
	_check(float(win_by[6]) <= float(win_by[0]) * (1.0 + Pupr.MARGIN_WEIGHT) + 0.0001 and float(win_by[6]) < float(win_by[0]) * 1.3,
		"margin effect is small (by 7: %.3f, by 1: %.3f)" % [win_by[6], win_by[0]])


func _test_no_time() -> void:
	# The API takes no clock; the same inputs give the same result whenever they run, and a
	# summary's date never moves the rating.
	var a := Book.apply_match(Book.empty(), _summary(true, true, {"date": "2026-01-01"}))
	var b := Book.apply_match(Book.empty(), _summary(true, true, {"date": "2031-12-31", "minutes": 90.0}))
	_check(is_equal_approx(float(a.outcome.rating_after), float(b.outcome.rating_after)), "no time dependence (date and minutes ignored)")
	var st := Pupr.normalized({"games": 10, "rating": 4.2})
	_check(is_equal_approx(float(Pupr.normalized(st).rating), 4.2), "no decay: a stored rating reads back unchanged")


func _test_confidence() -> void:
	var st := Pupr.new_state()
	var prev := Pupr.confidence(st)
	var ok := is_equal_approx(prev, 0.0)
	for g in 60:
		st = Pupr.apply(st, 3.0, 3.0, g % 2 == 0, 3, 7).state
		var c := Pupr.confidence(st)
		ok = ok and c >= prev and c <= 1.0
		prev = c
	_check(ok and prev > 0.9, "confidence 0..1, non-decreasing with games (%.3f at 60)" % prev)


func _test_book_rec_and_rated() -> void:
	var p := Book.empty()
	var rec := Book.apply_match(p, _summary(false, true))
	var o: Dictionary = rec.outcome
	var np: Dictionary = rec.progress
	_check(o.counted and not o.rated and is_equal_approx(float(o.delta), 0.0) and int(np.rating.games) == 0,
		"Rec game does not move the rating")
	_check(int(np.records.games) == 1 and int(np.records.wins) == 1 and int(np.level.total_xp) > 0
		and int(np.stats.rec_games) == 1 and int(np.stats.misses.LATE) == 2 and int(np.stats.timing.PERFECT) == 3,
		"Rec game moves Level, records and stats")
	_check(int(p.records.games) == 0 and int(p.level.total_xp) == 0, "apply_match leaves the progress passed in alone")
	var rated := Book.apply_match(np, _summary(true, true))
	_check(rated.outcome.rated and int(rated.progress.rating.games) == 1 and float(rated.outcome.delta) > 0.0
		and int(rated.outcome.placement_game) == 1 and rated.outcome.unrated, "Rated game moves the rating (placement 1)")
	var practice := Book.apply_match(np, _summary(true, true, {"mode": "practice"}))
	_check(not practice.outcome.counted and str(practice.progress) == str(Book.migrate(np)), "practice / lessons count for nothing")
	# Records: streaks and records_broken.
	var q := Book.empty()
	var broken_ok := true
	for i in 3:
		var res := Book.apply_match(q, _summary(false, true, {"longest_rally": 5 + i}))
		q = res.progress
		if i == 0: broken_ok = broken_ok and (res.outcome.records_broken as Array).is_empty()
		else: broken_ok = broken_ok and (res.outcome.records_broken as Array).has(Book.RECORD_STREAK) and (res.outcome.records_broken as Array).has(Book.RECORD_RALLY)
	q = Book.apply_match(q, _summary(false, false)).progress
	_check(broken_ok and int(q.records.best_streak) == 3 and int(q.records.streak) == 0 and int(q.records.longest_rally) == 9,
		"records: streak, best streak, longest rally; records_broken only beats an earlier record")
	# best_rating appears once rated.
	var r := Book.empty()
	for i in 5:
		r = Book.apply_match(r, _summary(true, true)).progress
	_check(float(r.records.best_rating) > Pupr.START and is_equal_approx(float(r.records.best_rating), float(r.rating.rating)),
		"best_rating set when placement ends")


func _test_left_early() -> void:
	var st := Pupr.normalized({"games": 8, "rating": 3.5})
	var p := Book.migrate({"version": Book.VERSION, "rating": st})
	var left := Book.apply_match(p, _summary(true, true, {"left_early": true, "score": [5, 2]}))
	_check(left.outcome.counted and left.outcome.rated and float(left.outcome.delta) < 0.0,
		"left_early on a rated game counts as a rated loss (%.3f)" % float(left.outcome.delta))
	_check(int(left.progress.records.games) == 1 and int(left.progress.records.wins) == 0
		and int(left.progress.level.total_xp) == 0, "left early: a lost game in the records, no Level XP")
	var rec_left := Book.apply_match(p, _summary(false, true, {"left_early": true}))
	_check(not rec_left.outcome.counted, "a Rec game left early counts for nothing")


func _test_level() -> void:
	var st := Level.new_state()
	var ok := true
	var prev_total := 0
	var prev_level: int = st.level
	for g in 40:
		var r := Level.add(st, Level.xp_for_game(g % 2 == 0, g % 8))
		st = r.state
		ok = ok and int(st.level) >= prev_level and int(st.total_xp) >= prev_total
		prev_level = st.level
		prev_total = st.total_xp
	var neg := Level.add(st, -500)
	ok = ok and int(neg.state.level) == int(st.level) and int(neg.state.xp) == int(st.xp)
	_check(ok, "Level and XP never go down (level %d after 40 games)" % prev_level)
	_check(Level.xp_for_game(true, 5) > Level.xp_for_game(false, 5) and Level.xp_for_game(true, 5) - Level.xp_for_game(false, 5) == Level.WIN_BONUS,
		"small win bonus")
	var need := Level.needed(1)
	var under := Level.add(Level.new_state(), need - 1)
	var at := Level.add(Level.new_state(), need)
	_check(not under.levelled_up and int(under.level_after) == 1 and int(under.xp_after) == need - 1, "one XP short stays on level 1")
	_check(at.levelled_up and int(at.level_after) == 2 and int(at.xp_after) == 0 and int(at.needed) == Level.needed(2), "exactly enough reaches level 2 with 0 XP")
	_check(Level.needed(2) > Level.needed(1), "each level needs more")
	var multi := Level.add(Level.new_state(), Level.needed(1) + Level.needed(2) + 5)
	_check(int(multi.level_after) == 3 and int(multi.xp_after) == 5, "a big gain passes two levels")


func _test_takeaway() -> void:
	var texts: Array = Takeaway.WORDS.values()
	var cases := [
		{"misses": {"LATE": 3, "NET": 1}},
		{"misses": {"MOVING": 1, "LOW STAMINA": 4}},
		{"misses": {"TOO LOW TO DRIVE": 2}},
		{"misses": {"JUST LONG": 2, "NET": 1}},
		{"misses": {}, "timing": {"PERFECT": 8, "GOOD": 2}},
		{"misses": {}, "timing": {"EARLY": 6, "GOOD": 1}},
		{"misses": {}, "timing": {"LATE": 6, "GOOD": 1}},
		{"misses": {}, "timing": {"PERFECT": 1}},
		{},
		{"misses": {"FORCED": 9, "PARTNER": 3, "LUCK": 2}},
	]
	var want := ["LATE", "LOW STAMINA", "TOO LOW TO DRIVE", "OUT", Takeaway.TIMING_ON, "EARLY", "LATE", "", "", ""]
	var ok_list := true
	var ok_forced := true
	var ok_cause := true
	for i in cases.size():
		var t := Takeaway.pick(cases[i])
		ok_list = ok_list and texts.has(t.text)
		ok_forced = ok_forced and not str(t.text).to_lower().contains("forced")
		ok_cause = ok_cause and str(t.cause) == str(want[i])
		if str(t.cause) != str(want[i]): print("      case %d: got '%s' want '%s'" % [i, t.cause, want[i]])
	_check(ok_list, "takeaway text only from its word list")
	_check(ok_forced, "takeaway never says 'forced'")
	_check(ok_cause, "takeaway names the top cause (or timing, or neutral)")
	var all_ok := true
	for line in texts:
		var low := str(line).to_lower()
		all_ok = all_ok and not low.contains("forced") and not low.contains("partner") and not low.contains("luck") and not low.contains("unlucky")
	_check(all_ok, "no line blames the partner or luck, none says forced")
	_check(Takeaway.pick({"misses": {"NET": 2, "OUT": 2}}).cause == "NET", "ties go to the first cause in order")


func _test_empty_view() -> void:
	var v := Book.view(Book.empty())
	_check(v.unrated and v.rating_text == Brand.UNRATED and int(v.placement_left) == Pupr.PLACEMENT_GAMES
		and is_equal_approx(float(v.timing_share), -1.0) and int(v.level) == Level.FIRST_LEVEL and int(v.xp) == 0
		and int(v.games) == 0 and (v.trend as Array).is_empty() and is_equal_approx(float(v.confidence), 0.0)
		and v.provisional and (v.misses as Dictionary).is_empty() and int(v.xp_needed) == Level.needed(1),
		"empty progress view: unrated, 5 placement games left, timing_share -1, level 1")
	var keys := ["rating", "rating_text", "unrated", "placement_left", "provisional", "confidence", "trend",
		"level", "xp", "xp_needed", "timing_share", "records", "misses", "games"]
	var has_all := true
	for k in keys:
		has_all = has_all and v.has(k)
	_check(has_all, "view has every key the top bar and You read")
	var after := Book.view(Book.apply_match(Book.empty(), _summary(false, true)).progress)
	_check(is_equal_approx(float(after.timing_share), 0.6), "timing_share = PERFECT+GOOD over all reads (%.2f)" % float(after.timing_share))


func _test_migrate() -> void:
	var old := {"rating": 4.1, "rated_games": 12, "level": 3, "xp": 40, "records": {"games": 30, "wins": 18, "best_rating": 4.3}}
	var m := Book.migrate(old)
	_check(int(m.version) == Book.VERSION and is_equal_approx(float(m.rating.rating), 4.1) and int(m.rating.games) == 12
		and not Pupr.is_unrated(m.rating) and m.rating.provisional and int(m.level.level) == 3 and int(m.level.xp) == 40
		and int(m.records.games) == 30 and int(m.records.wins) == 18 and is_equal_approx(float(m.records.best_rating), 4.3)
		and m.stats.has("timing") and m.records.has("longest_rally"),
		"migrate from version 0 keeps rating, level and records and fills the rest")
	var bad := Book.migrate({"version": 0, "rating": "x", "level": [], "records": {"games": -4}, "stats": 7})
	_check(str(bad) == str(Book.migrate(Book.empty())) or (int(bad.records.games) == 0 and is_equal_approx(float(bad.rating.rating), Pupr.START)),
		"a broken file migrates to a clean empty book")
	var cur: Dictionary = Book.apply_match(Book.empty(), _summary(true, true)).progress
	_check(str(Book.migrate(cur)) == str(cur), "migrate keeps a current book as it is")


func _test_brand_words() -> void:
	_check(Brand.value_text(3.0) == "3.00" and Brand.value_text(4.256) == "4.26", "value_text uses two decimals")
	_check(Brand.NOTHING_COUNTS.contains(Brand.NAME) and Brand.PLACEMENT % [2, 5] == "Placement game 2 of 5", "brand lines read the name from NAME")
