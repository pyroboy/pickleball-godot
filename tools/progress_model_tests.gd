extends SceneTree
## Headless tests for the progress model (Stage 3): scripts/progress/pupr.gd, level.gd,
## takeaway.gd, progress_book.gd. Pure logic: no scenes.
## Stage 4 (s4-foundation): progress format 2 and its migration, the first-win bonus, the daily
## challenge's XP, the reward list, apply_event (medal, king_reign), add_new; then ProgressService
## (files only under user://swarm_test/s4-foundation/, removed afterwards): the rule chain with
## RULE_PATHS on tools/fixtures/ (a missing path and a file without apply skipped), record_event,
## new_items / mark_seen, the achievement mirror, and a version-1 profile.json saved by Stage 3.
## Stage 5 (s5-boards): the board submit (a counted, rated, placed game sends rating_after to
## CloudSave.BOARD_RATING once; Rec games and placement games 1-4 never do), under
## user://swarm_test/s5-boards-model/.
## Run: godot --headless --path . -s tools/progress_model_tests.gd   (exits 1 on failure)

const Pupr := preload("res://scripts/progress/pupr.gd")
const Level := preload("res://scripts/progress/level.gd")
const Takeaway := preload("res://scripts/progress/takeaway.gd")
const Book := preload("res://scripts/progress/progress_book.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")
const Daily := preload("res://scripts/progress/daily.gd")
const Service := preload("res://scripts/progress/progress_service.gd")
const PlayerProfile := preload("res://scripts/player_profile.gd")
const CloudSave := preload("res://scripts/save/cloud_save.gd")
const TEST_PARENT := "user://swarm_test/"
const TEST_ROOT := "user://swarm_test/s4-foundation/"
const FIXTURE_A := "res://tools/fixtures/rule_fixture_a.gd"
const FIXTURE_B := "res://tools/fixtures/rule_fixture_b.gd"
const FIXTURE_NO_APPLY := "res://tools/fixtures/rule_no_apply.gd"
const FIXTURE_V1 := "res://tools/fixtures/stage3_profile_v1.json"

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
	_test_v2_sections()
	_test_migrate_v1()
	_test_first_win()
	_test_daily_xp()
	_test_rewards()
	_test_apply_event()
	_test_add_new()
	_test_service()
	_test_board_submit()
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


# --- Stage 4 (s4-foundation) -------------------------------------------------------------------

## A date whose daily challenge is `id` (searched from 2026-01-01).
func _date_for(id: String, skip := 0) -> String:
	var t := int(Time.get_unix_time_from_datetime_string("2026-01-01T12:00:00"))
	for d in 800:
		var date := Time.get_date_string_from_unix_time(t + d * 86400)
		if Daily.today_id(date) == id:
			if skip <= 0: return date
			skip -= 1
	return ""


func _stage3_v1() -> Dictionary:
	# The exact shape Stage 3's book saved (version 1): no Stage 4 sections.
	return {"version": 1, "rating": Pupr.normalized({"games": 7, "rating": 3.8, "history": [3.5, 3.8]}),
		"level": Level.normalized({"level": 3, "xp": 120, "total_xp": 570}),
		"records": {"games": 12, "wins": 8, "best_streak": 4, "streak": 2, "longest_rally": 17, "best_rating": 3.9},
		"stats": {"timing": {"PERFECT": 20, "GOOD": 9, "LATE": 4}, "misses": {"NET": 3, "LATE": 2}, "rated_games": 7, "rec_games": 5}}


func _test_v2_sections() -> void:
	var e := Book.empty()
	_check(Book.VERSION == 2 and int(e.version) == 2, "progress format is version 2")
	_check(e.shots == {} and e.badges == {} and e.daily == Daily.new_state() and e.cup == {"played": 0, "gold": 0, "silver": 0, "bronze": 0, "best": ""}
		and e.king == {"best_reign": 0} and e.seen == {"shots": [], "badges": []},
		"empty book: shots, badges, daily, cup, king, seen default")
	_check(e.daily == {"date": "", "id": "", "done": false, "done_total": 0, "first_win_date": ""}, "daily state fields")
	_check(Book.MODES.has("tournament"), "MODES has tournament")
	var t := Book.apply_match(Book.empty(), _summary(false, true, {"mode": "tournament"}))
	_check(t.outcome.counted and not t.outcome.rated and int(t.progress.records.games) == 1 and int(t.progress.stats.rec_games) == 1,
		"a tournament game counts like open play (unrated summary: Rec)")
	var tr := Book.apply_match(Book.empty(), _summary(true, true, {"mode": "tournament"}))
	_check(tr.outcome.rated and int(tr.progress.rating.games) == 1, "a tournament game is rated when its summary says so")
	var v := Book.view(Book.empty(), "2026-11-27")
	_check(v.has("daily") and v.daily.has("id") and v.daily.has("text") and not v.daily.done and not v.daily.first_win_claimed
		and v.cup == e.cup and v.king == e.king and v.new == {"shots": 0, "badges": 0}, "view: daily, cup, king, new (empty state)")
	_check(str(v.daily.id) == Daily.today_id("2026-11-27") and str(v.daily.text) != "", "view's daily is today's challenge")


func _test_migrate_v1() -> void:
	var old := _stage3_v1()
	var m := Book.migrate(old)
	_check(int(m.version) == 2 and m.rating == old.rating and m.level == old.level and m.records == old.records
		and m.stats.timing == old.stats.timing and m.stats.misses == old.stats.misses
		and int(m.stats.rated_games) == 7 and int(m.stats.rec_games) == 5, "v1 -> v2 keeps rating, level, records and stats exactly")
	_check(m.shots == {} and m.badges == {} and m.daily == Daily.new_state() and int(m.cup.played) == 0 and int(m.king.best_reign) == 0
		and (m.seen.shots as Array).is_empty(), "v1 -> v2: new sections start at their defaults")
	var with4 := Book.empty()
	with4.shots = {"DINK": {"open": true, "used": 4, "nested": {"x": [1, 2]}}}
	with4.badges = {"first_win": {"tier": 1}}
	with4.daily = {"date": "2026-11-26", "id": "win", "done": true, "done_total": 3, "first_win_date": "2026-11-26"}
	with4.cup = {"played": 2, "gold": 1, "silver": 0, "bronze": 1, "best": "gold"}
	with4.king = {"best_reign": 4}
	with4.seen = {"shots": ["DINK", "DINK", 5], "badges": ["first_win"]}
	var m4 := Book.migrate(with4)
	with4.shots.DINK.nested.x.append(3)
	_check(m4.shots.DINK.nested.x == [1, 2] and m4.badges == {"first_win": {"tier": 1}}, "shots and badges carried as deep copies")
	_check(m4.daily == {"date": "2026-11-26", "id": "win", "done": true, "done_total": 3, "first_win_date": "2026-11-26"}
		and m4.cup.best == "gold" and int(m4.cup.played) == 2 and int(m4.king.best_reign) == 4, "daily, cup and king kept")
	_check(m4.seen.shots == ["DINK"] and m4.seen.badges == ["first_win"], "seen ids kept, deduped, non-strings dropped")
	var bad := Book.migrate({"version": 2, "shots": [1], "badges": "x", "daily": 4, "cup": {"best": "platinum", "gold": -2}, "king": {"best_reign": "lots"}, "seen": {"shots": "DINK"}})
	_check(bad.shots == {} and bad.badges == {} and bad.daily == Daily.new_state() and bad.cup.best == "" and int(bad.cup.gold) == 0
		and int(bad.king.best_reign) == 0 and (bad.seen.shots as Array).is_empty(), "broken Stage 4 sections reset to defaults")
	var cur: Dictionary = Book.apply_match(Book.migrate(with4), _summary(false, true)).progress
	_check(str(Book.migrate(cur)) == str(cur), "migrate keeps a current v2 book as it is")


func _test_first_win() -> void:
	var date := "2026-03-05"
	# Pick a date whose daily challenge this summary cannot meet, so only the first win counts.
	var quiet := _summary(false, true, {"date": date, "longest_rally": 3, "timing": {}, "points_won": 4, "court_rule": 0})
	if Daily.met(Daily.today_id(date), quiet): date = _date_for("king")
	quiet.date = date
	var a := Book.apply_match(Book.empty(), quiet)
	_check(a.outcome.first_win_bonus and int(a.outcome.xp_gained) == 2 * Level.xp_for_game(true, 4) and str(a.progress.daily.first_win_date) == date,
		"first win of the day doubles the game's Level XP (%d)" % int(a.outcome.xp_gained))
	var b := Book.apply_match(a.progress, quiet)
	_check(not b.outcome.first_win_bonus and int(b.outcome.xp_gained) == Level.xp_for_game(true, 4), "second win the same day: no bonus")
	var c := Book.apply_match(b.progress, _summary(false, true, {"date": "2026-03-06"}))
	_check(c.outcome.first_win_bonus, "a new day's first win doubles again")
	var lost := Book.apply_match(Book.empty(), _summary(false, false, {"date": date}))
	_check(not lost.outcome.first_win_bonus and str(lost.progress.daily.first_win_date) == "", "a loss does not use the bonus")
	var left := Book.apply_match(Book.empty(), _summary(true, true, {"date": date, "left_early": true}))
	_check(not left.outcome.first_win_bonus and int(left.outcome.xp_gained) == 0 and str(left.progress.daily.first_win_date) == "", "a game left early never claims it")
	var practice := Book.apply_match(Book.empty(), _summary(false, true, {"date": date, "mode": "practice"}))
	_check(not practice.outcome.first_win_bonus and str(practice.progress.daily.first_win_date) == "", "practice never claims it")
	_check(Book.view(a.progress, date).daily.first_win_claimed and not Book.view(a.progress, "2026-03-06").daily.first_win_claimed,
		"view shows the bonus claimed today only")
	_check((a.outcome.rewards as Array).any(func(r): return r.kind == Book.REWARD_FIRST_WIN and not r.big), "first win reward (small)")


func _test_daily_xp() -> void:
	var date := _date_for("win")
	_check(date != "", "a date with the 'win' challenge exists (%s)" % date)
	var first := Book.apply_match(Book.empty(), _summary(false, false, {"date": date}))
	_check(not first.outcome.daily_done and not bool(first.progress.daily.done), "a loss does not finish 'win a game'")
	var won := Book.apply_match(first.progress, _summary(false, true, {"date": date}))
	var game_xp := Level.xp_for_game(true, 7)
	_check(won.outcome.daily_done and int(won.progress.daily.done_total) == 1 and bool(won.progress.daily.done)
		and int(won.outcome.xp_gained) == 2 * game_xp + Daily.BONUS_XP,
		"daily done: +%d XP in the same Level add as the doubled first win (%d)" % [Daily.BONUS_XP, int(won.outcome.xp_gained)])
	var again := Book.apply_match(won.progress, _summary(false, true, {"date": date}))
	_check(not again.outcome.daily_done and int(again.progress.daily.done_total) == 1 and int(again.outcome.xp_gained) == game_xp,
		"daily done once per date")
	var next := _date_for("win", 1)
	var later := Book.apply_match(again.progress, _summary(false, true, {"date": next}))
	_check(later.outcome.daily_done and int(later.progress.daily.done_total) == 2, "the next 'win' day counts again (done_total 2)")
	var view := Book.view(won.progress, date)
	_check(view.daily.done and not Book.view(won.progress, next).daily.done, "view: done today, not on another day")
	var r: Array = (won.outcome.rewards as Array).filter(func(x): return x.kind == Book.REWARD_DAILY)
	_check(r.size() == 1 and not r[0].big and str(r[0].line).contains(str(Daily.challenge("win").text)) and str(r[0].line).contains("+%d" % Daily.BONUS_XP),
		"daily reward names the challenge and +100 (%s)" % (r[0].line if r.size() > 0 else ""))


func _test_rewards() -> void:
	var p := Book.empty()
	p.level = Level.normalized({"level": 1, "xp": Level.needed(1) - 10})
	p.records.longest_rally = 5
	p.records.best_streak = 1
	p.records.streak = 1
	var res := Book.apply_match(p, _summary(false, true, {"longest_rally": 12, "date": "2026-05-01"}))
	var rw: Array = res.outcome.rewards
	var shape_ok := rw.all(func(x): return x is Dictionary and x.has("kind") and x.has("id") and x.has("big") and x.has("title") and x.has("line") and x.has("tier") and typeof(x.tier) == TYPE_INT)
	_check(shape_ok and rw.size() >= 3, "every reward has kind, id, big, title, line, tier (%d rewards)" % rw.size())
	_check(rw[0].kind == Book.REWARD_LEVEL_UP and rw[0].big and rw[0].id == "level_2" and rw[0].title == "Level 2", "level up: big, id level_2, title 'Level 2'")
	var recs: Array = rw.filter(func(x): return x.kind == Book.REWARD_RECORD).map(func(x): return x.id)
	_check(recs.has(Book.RECORD_RALLY) and recs.has(Book.RECORD_STREAK) and recs.size() == (res.outcome.records_broken as Array).size(),
		"one record reward per records_broken (%s)" % [recs])
	var keys := ["counted", "rated", "rating_before", "rating_after", "delta", "placement_game", "unrated", "provisional",
		"level_before", "level_after", "xp_before", "xp_after", "xp_needed", "levelled_up", "takeaway", "records_broken"]
	_check(keys.all(func(k): return res.outcome.has(k)), "every Stage 3 outcome key kept")
	var none := Book.apply_match(Book.empty(), _summary(false, true, {"mode": "practice"}))
	_check((none.outcome.rewards as Array).is_empty(), "nothing counted, no rewards")


func _test_apply_event() -> void:
	var p := Book.empty()
	var r1 := Book.apply_event(p, {"kind": "medal", "medal": "bronze"})
	var r2 := Book.apply_event(r1.progress, {"kind": "medal", "medal": "gold"})
	var r3 := Book.apply_event(r2.progress, {"kind": "medal", "medal": "silver"})
	var cup: Dictionary = r3.progress.cup
	_check(int(cup.played) == 3 and int(cup.gold) == 1 and int(cup.silver) == 1 and int(cup.bronze) == 1 and cup.best == "gold",
		"medals: played 3, one each, best gold (%s)" % [cup])
	_check(str(r1.progress.cup.best) == "bronze" and int(p.cup.played) == 0, "best moves up from bronze; the progress passed in is untouched")
	var mr: Array = r2.outcome.rewards
	_check(mr.size() == 1 and mr[0].kind == Book.REWARD_MEDAL and mr[0].id == "gold" and not mr[0].big and int(mr[0].tier) == 3, "medal reward (small, tier 3 for gold)")
	_check(str(Book.apply_event(p, {"kind": "medal", "medal": "tin"}).progress) == str(Book.migrate(p)), "an unknown medal changes nothing")
	var k1 := Book.apply_event(p, {"kind": "king_reign", "games": 3})
	_check(int(k1.progress.king.best_reign) == 3 and (k1.outcome.rewards as Array).is_empty(), "first King reign sets the best, no record reward")
	var k2 := Book.apply_event(k1.progress, {"kind": "king_reign", "games": 2})
	_check(int(k2.progress.king.best_reign) == 3 and (k2.outcome.rewards as Array).is_empty(), "a shorter reign changes nothing")
	var k3 := Book.apply_event(k2.progress, {"kind": "king_reign", "games": 5})
	_check(int(k3.progress.king.best_reign) == 5 and (k3.outcome.rewards as Array).size() == 1 and k3.outcome.rewards[0].kind == Book.REWARD_RECORD
		and k3.outcome.rewards[0].id == Book.RECORD_KING, "beating an earlier reign: record reward")
	for ev in [{"kind": "trial_passed", "shot": "DINK"}, {"kind": "mystery"}, {}]:
		var e := Book.apply_event(k3.progress, ev)
		_check(str(e.progress) == str(Book.migrate(k3.progress)) and (e.outcome.rewards as Array).is_empty(), "event %s: no change here" % [ev])


func _test_add_new() -> void:
	var p := Book.empty()
	Book.add_new(p, "shots", "DINK")
	Book.add_new(p, "shots", "DINK")
	Book.add_new(p, "badges", "first_win")
	Book.add_new(p, "nowhere", "x")
	Book.add_new(p, "shots", "")
	_check(p.seen.shots == ["DINK"] and p.seen.badges == ["first_win"] and not p.seen.has("nowhere"), "add_new dedupes and keeps to its areas")
	_check(Book.view(p).new == {"shots": 1, "badges": 1}, "view counts NEW marks")
	Book.add_new(p, "shots", "LOB")
	Book.clear_new(p, "shots", ["DINK"])
	_check(p.seen.shots == ["LOB"], "clear_new with ids clears only those")
	Book.clear_new(p, "shots")
	_check((p.seen.shots as Array).is_empty() and p.seen.badges == ["first_win"], "clear_new with no ids clears the area")


func _remove_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path): return
	var dir := DirAccess.open(path)
	for f in dir.get_files(): dir.remove(f)
	for sub in dir.get_directories(): _remove_dir(path.path_join(sub) + "/")
	DirAccess.remove_absolute(path)


func _test_service() -> void:
	_remove_dir(TEST_ROOT)
	DirAccess.make_dir_recursive_absolute(TEST_ROOT)
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	CloudSave.use_standin(TEST_ROOT + "cloud/")
	Service.clear_last()
	var saved_paths: Array = Service.RULE_PATHS.duplicate()
	_check(saved_paths == ["res://scripts/progress/shot_book.gd", "res://scripts/progress/badges.gd"], "RULE_PATHS: shot_book then badges")
	Service.RULE_PATHS = [FIXTURE_A, "res://tools/fixtures/missing_rule.gd", FIXTURE_NO_APPLY, FIXTURE_B]
	var sum := _summary(false, true, {"date": "2026-07-01", "shots": {"DINK": {"used": 2, "perfect": 1, "landed": 2}}})
	var out := Service.record_match(sum)
	var p := PlayerProfile.get_progress()
	_check(Service.last_saved and int(p.get("version", 0)) == Book.VERSION, "record_match saved a version 2 book")
	_check(p.shots.get("_runs", []) == ["a", "b"] and p.badges.get("saw_a", false) == true and p.badges.get("counted", false) == true,
		"rules ran in order (a then b), b saw a's work, ctx carried the outcome (%s)" % [p.shots.get("_runs", [])])
	var rw: Array = out.rewards
	var kinds: Array = rw.map(func(x): return x.kind)
	_check(kinds.has("fixture_a") and kinds.has("badge") and not kinds.has("wrong"), "rule rewards appended; missing path and file without apply skipped (%s)" % [kinds])
	var big_first := true
	var seen_small := false
	for r in rw:
		if not r.big: seen_small = true
		elif seen_small: big_first = false
	_check(big_first and rw[0].big, "rewards sorted big first")
	_check(Service.last_outcome.get("rewards", []).size() == rw.size(), "last_outcome keeps the rewards")
	var ev: Array = CloudSave.backend().events
	_check(ev.any(func(e): return e.kind == "achievement" and e.id == "fixture_achievement" and is_equal_approx(float(e.value), 100.0)),
		"reward with an achievement id mirrored to Game Center (stand-in)")
	_check(not ev.any(func(e): return e.kind == "score"), "a Rec game sends no board score")
	_check(p.shots.has("_runs") and rw.filter(func(x): return x.kind == "fixture_a")[0].id == "a_1", "ctx.summary reached the rule")
	# record_event: a passed trial reaches the rules, which mark a NEW shot.
	var res := Service.record_event({"kind": "trial_passed", "shot": "ROLL_DINK"})
	_check(res.saved and Service.new_items("shots") == ["ROLL_DINK"] and (res.rewards as Array).size() == 2 and res.rewards[0].big,
		"record_event runs the rules, saves, rewards big first (%s)" % [Service.new_items("shots")])
	_check(Service.last_event_rewards.size() == 2, "last_event_rewards set")
	Service.RULE_PATHS = []
	var med := Service.record_event({"kind": "medal", "medal": "silver"})
	_check(med.saved and PlayerProfile.get_progress().cup.best == "silver" and med.rewards.size() == 1 and med.rewards[0].kind == "medal", "record_event medal saved")
	Service.RULE_PATHS = ["res://tools/fixtures/missing_rule.gd"]
	var plain := Service.record_match(_summary(false, true, {"date": "2026-07-02"}))
	_check(Service.last_saved and not (plain.rewards as Array).any(func(x): return x.kind == "fixture_a"), "only missing rule files: skipped, still saved")
	Book.add_new(p, "badges", "b1")
	_check(Service.mark_seen("shots", ["ROLL_DINK"]) and Service.new_items("shots").is_empty(), "mark_seen with ids clears them and saves")
	var pp := PlayerProfile.get_progress()
	Book.add_new(pp, "badges", "b1")
	Book.add_new(pp, "badges", "b2")
	PlayerProfile.save_progress(pp)
	_check(Service.new_items("badges") == ["b1", "b2"] and Service.mark_seen("badges") and Service.new_items("badges").is_empty(), "mark_seen with no ids clears the area")
	var sv := Service.view("2026-07-01")
	_check(sv.has("daily") and sv.cup.best == "silver" and sv.new == {"shots": 0, "badges": 0}, "ProgressService.view carries the Stage 4 keys")
	Service.RULE_PATHS = saved_paths
	# A version-1 profile.json saved by Stage 3's code (tools/fixtures/stage3_profile_v1.json).
	var src := FileAccess.get_file_as_string(FIXTURE_V1)
	_check(src.length() > 0 and src.contains("\"i:1\""), "Stage 3 fixture present (version 1 progress)")
	var f := FileAccess.open(PlayerProfile.profile_json_path(), FileAccess.WRITE)
	f.store_string(src)
	f.close()
	for extra in ["profile.json.bak", "profile.json.tmp"]:
		if FileAccess.file_exists(TEST_ROOT + extra): DirAccess.remove_absolute(TEST_ROOT + extra)
	CloudSave.clear_standin()
	PlayerProfile.drop_cache()
	var v1: Dictionary = PlayerProfile.get_progress()
	_check(PlayerProfile.save_problem() == "" and int(v1.get("version", 0)) == 1 and int(v1.rating.games) == 4 and int(v1.records.games) == 6,
		"Stage 3 file loads clean (problem '%s', %d rated games, %d games)" % [PlayerProfile.save_problem(), int(v1.get("rating", {}).get("games", -1)), int(v1.get("records", {}).get("games", -1))])
	var vv := Service.view("2026-11-27")
	_check(int(vv.rated_games) == 4 and int(vv.games) == 6 and vv.cup.played == 0 and vv.new == {"shots": 0, "badges": 0}, "Stage 3 file reads through view with Stage 4 defaults")
	Service.record_match(_summary(true, true, {"date": "2026-11-27"}))
	PlayerProfile.drop_cache()
	var after := PlayerProfile.get_progress()
	_check(Service.last_saved and int(after.version) == 2 and int(after.rating.games) == 5 and int(after.records.games) == 7
		and after.records.longest_rally == v1.records.longest_rally and after.has("daily") and after.has("cup") and PlayerProfile.save_problem() == "",
		"Stage 3 file + one game saves as version 2 through the save store, keeping everything")
	PlayerProfile.root = "user://"
	PlayerProfile.drop_cache()
	CloudSave.clear_standin()
	Service.clear_last()
	_remove_dir(TEST_ROOT)
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test folder removed")
	DirAccess.remove_absolute(TEST_PARENT)


func _test_board_submit() -> void:
	var root := "user://swarm_test/s5-boards-model/"
	_remove_dir(root + "cloud/")
	_remove_dir(root)
	DirAccess.make_dir_recursive_absolute(root)
	PlayerProfile.root = root
	PlayerProfile.drop_cache()
	CloudSave.use_standin(root + "cloud/")
	Service.clear_last()
	var saved_paths: Array = Service.RULE_PATHS.duplicate()
	Service.RULE_PATHS = []
	var scores := func() -> Array: return (CloudSave.backend().events as Array).filter(func(e): return e.kind == "score")
	var sent_during_placement := 0
	var last: Dictionary = {}
	for i in Pupr.PLACEMENT_GAMES:
		if i == 2: Service.record_match(_summary(false, true, {"date": "2026-11-27"}))   # a Rec game in between
		last = Service.record_match(_summary(true, i % 2 == 0, {"date": "2026-11-27"}))
		if i < Pupr.PLACEMENT_GAMES - 1: sent_during_placement += (scores.call() as Array).size()
	_check(sent_during_placement == 0, "placement games 1-4 and a Rec game send no board score")
	var sc: Array = scores.call()
	_check(sc.size() == 1 and sc[0].id == CloudSave.BOARD_RATING and is_equal_approx(float(sc[0].value), float(last.rating_after))
		and not bool(last.unrated), "the game that places the rating sends rating_after once (%d)" % sc.size())
	Service.record_match(_summary(false, true, {"date": "2026-11-28"}))
	Service.record_match(_summary(true, true, {"date": "2026-11-28", "left_early": true}))
	_check((scores.call() as Array).size() == 2, "after placement: Rec sends nothing, a rated game (even left early, a counted loss) sends once")
	Service.RULE_PATHS = saved_paths
	PlayerProfile.root = "user://"
	PlayerProfile.drop_cache()
	CloudSave.clear_standin()
	Service.clear_last()
	_remove_dir(root + "cloud/")
	_remove_dir(root)
	_check(not DirAccess.dir_exists_absolute(root), "board submit test folder removed")
	DirAccess.remove_absolute(TEST_PARENT)
