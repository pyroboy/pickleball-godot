extends SceneTree
## Headless tests for the badges (Stage 4): scripts/progress/badges.gd. Pure logic: no files,
## no scenes (nothing is written, so no user://swarm_test/ folder is needed).
## Run: godot --headless --path . -s tools/badges_tests.gd   (exits 1 on failure)

const Badges := preload("res://scripts/progress/badges.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")

const DATE := "2026-11-27"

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
	_test_catalogue()
	_test_each_tier()
	_test_jump_and_rewards()
	_test_second_apply()
	_test_only_up()
	_test_missing_sections()
	_test_milestone_kept()
	_test_good_partner()
	_test_view()
	_test_words()
	_test_game_center_ids()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _ctx(summary: Dictionary = {}) -> Dictionary:
	return {"summary": summary, "outcome": {}, "event": {}, "date": DATE}


## A progress where badge `id` reads `value` (and nothing else is earned).
func _progress_for(id: String, value: float) -> Dictionary:
	var v := int(value)
	match id:
		"rally_keeper": return {"records": {"longest_rally": v}}
		"on_time": return {"stats": {"timing": {"PERFECT": v, "GOOD": 999}}}
		"regular": return {"records": {"games": v}}
		"winner": return {"records": {"wins": v}}
		"hot_streak": return {"records": {"best_streak": v}}
		"level_climber": return {"level": {"level": v}}
		"collector":
			var shots := {"FOREHAND": {"unlocked": true, "by": ""}, "BACKHAND": {"unlocked": true, "by": ""}}
			for i in v:
				shots["SHOT_%d" % i] = {"unlocked": true, "by": "matches"}
			shots["LOCKED"] = {"unlocked": false, "by": ""}
			return {"shots": shots}
		"trialist":
			var shots := {"OTHER": {"unlocked": true, "by": "matches"}}
			for i in v:
				shots["T_%d" % i] = {"unlocked": true, "by": "trial"}
			return {"shots": shots}
		"kitchen":
			# Split across DINK, a *_DINK key and DINK_VOLLEY; a non-dink key must not count.
			var a := v / 3
			var b := v / 3
			return {"shots": {"DINK": {"landed": a}, "ROLL_DINK": {"landed": b},
				"DINK_VOLLEY": {"landed": v - a - b}, "DRIVE": {"landed": 999}, "DINKER": {"landed": 999}}}
		"put_away": return {"shots": {"SMASH": {"landed": v}}}
		"cup":
			var words := ["", "bronze", "silver", "gold"]
			return {"cup": {"played": 3, "best": words[v]}}
		"king": return {"king": {"best_reign": v}}
		"daily": return {"daily": {"done_total": v}}
		"milestone": return {"records": {"best_rating": value}}
		"good_partner":
			var wins := {}
			for i in v:
				wins["p%d" % i] = DATE
			return {"badges": {"earned": {}, "counts": {"partner_wins": wins}}}
	return {}


func _test_catalogue() -> void:
	_check(Badges.BADGES.size() == 15, "15 badges")
	var ok := true
	for b in Badges.BADGES:
		if b.targets.size() != 3 or float(b.targets[0]) >= float(b.targets[1]) or float(b.targets[1]) >= float(b.targets[2]):
			ok = false
		for key in ["names", "how", "earned_line"]:
			if not Badges.WORDS[key].has(b.id): ok = false
		if b.kind != "medal" and not Badges.WORDS.units.has(b.id): ok = false
	_check(ok, "every badge has three rising targets, a name, a how, a unit and a reward line")


func _test_each_tier() -> void:
	for b in Badges.BADGES:
		var id: String = b.id
		var below := float(b.targets[0]) - (0.01 if b.kind == "rating" else 1.0)
		var r0: Dictionary = Badges.apply(_progress_for(id, below), _ctx())
		_check(Badges.tier_of(r0.progress.badges, id) == 0 and r0.rewards.is_empty(), "%s: nothing below Bronze" % id)
		for t in 3:
			var r: Dictionary = Badges.apply(_progress_for(id, float(b.targets[t])), _ctx())
			var got := Badges.tier_of(r.progress.badges, id)
			_check(got == t + 1, "%s reaches %s at %s" % [id, Badges.WORDS.tiers[t + 1], str(b.targets[t])])
			# A trial also opens the shot, so trialist brings collector along; nothing else.
			var others := Badges.earned_count(r.progress) - 1
			if id == "trialist" and Badges.tier_of(r.progress.badges, "collector") > 0: others -= 1
			_check(others == 0, "%s: only this badge earned" % id)


func _test_jump_and_rewards() -> void:
	var r: Dictionary = Badges.apply({"records": {"games": 200}}, _ctx())
	_check(r.rewards.size() == 3, "none to Gold gives three rewards")
	var ok := true
	for i in r.rewards.size():
		var w: Dictionary = r.rewards[i]
		if w.kind != "badge" or w.id != "regular" or int(w.tier) != i + 1: ok = false
		if bool(w.big) != (i == 2): ok = false
		if w.achievement != "pp_badge_regular_" + ["bronze", "silver", "gold"][i]: ok = false
		if str(w.title).is_empty() or str(w.line).is_empty(): ok = false
	_check(ok, "rewards: one per tier, big only on Gold, right achievement ids, title and line")
	_check(r.rewards[1].title == "Silver Regular", "reward title carries the tier word")
	_check(r.progress.badges.earned.regular.at == DATE, "earned date from ctx")
	_check(r.progress.seen.badges == ["regular"], "new badge id appended to seen.badges")


func _test_second_apply() -> void:
	var p := {"records": {"games": 60, "wins": 5}, "seen": {"badges": ["regular"]}}
	var r1: Dictionary = Badges.apply(p, _ctx())
	_check(r1.rewards.size() == 3, "first apply: regular Bronze+Silver, winner Bronze")
	_check(r1.progress.seen.badges == ["regular", "winner"], "seen.badges has no duplicates")
	var r2: Dictionary = Badges.apply(r1.progress, _ctx())
	_check(r2.rewards.is_empty(), "second apply adds nothing")
	_check(r2.progress.badges == r1.progress.badges, "second apply leaves the badges as they were")
	_check(not p.has("badges"), "apply does not change the progress passed in")


func _test_only_up() -> void:
	var p := {"records": {"games": 10}, "badges": {"earned": {"regular": {"tier": 3, "at": "2026-01-01"}}}}
	var r: Dictionary = Badges.apply(p, _ctx())
	_check(Badges.tier_of(r.progress.badges, "regular") == 3 and r.rewards.is_empty(), "a Gold stays Gold when the value reads Bronze")
	_check(r.progress.badges.earned.regular.at == "2026-01-01", "the first earned date is kept")
	var p2 := {"records": {"games": 60}, "badges": {"earned": {"regular": {"tier": 1, "at": "2026-01-01"}}}}
	var r2: Dictionary = Badges.apply(p2, _ctx())
	_check(r2.rewards.size() == 1 and int(r2.rewards[0].tier) == 2, "Bronze to Silver gives only the Silver reward")


func _test_missing_sections() -> void:
	var r: Dictionary = Badges.apply({}, {})
	_check(r.rewards.is_empty() and Badges.earned_count(r.progress) == 0, "an empty progress earns nothing")
	var junk := {"records": "x", "stats": {"timing": 4}, "shots": [1], "cup": {"best": null},
		"badges": {"earned": {"nope": {"tier": 2}, "regular": {"tier": 9}}, "counts": 3}, "seen": 5}
	var r2: Dictionary = Badges.apply(junk, _ctx({"won": true}))
	_check(r2.rewards.is_empty(), "broken sections read as empty")
	_check(not r2.progress.badges.earned.has("nope") and int(r2.progress.badges.earned.regular.tier) == 3,
		"unknown ids dropped, tiers clamped")
	_check(Badges.view({}).size() == 15, "view of an empty progress lists all 15")


func _test_milestone_kept() -> void:
	var p := {"records": {"best_rating": 3.62}, "rating": {"rating": 3.62}}
	var r: Dictionary = Badges.apply(p, _ctx())
	_check(Badges.tier_of(r.progress.badges, "milestone") == 2, "best 3.62 is Silver")
	var later: Dictionary = r.progress.duplicate(true)
	later.rating.rating = 2.8
	later.records.best_rating = 2.8  # even if a caller lowered it, the tier stays
	var r2: Dictionary = Badges.apply(later, _ctx())
	_check(Badges.tier_of(r2.progress.badges, "milestone") == 2 and r2.rewards.is_empty(), "milestone kept after a rating drop")
	var at3: Dictionary = Badges.apply({"records": {"best_rating": 3.0}}, _ctx())
	_check(Badges.tier_of(at3.progress.badges, "milestone") == 1, "exactly 3.00 is Bronze")


func _summary(won: bool, partner_id: String, extra: Dictionary = {}) -> Dictionary:
	var s := {"won": won, "left_early": false, "date": DATE,
		"partner": {"id": partner_id, "name": partner_id} if not partner_id.is_empty() else {}}
	s.merge(extra, true)
	return s


func _test_good_partner() -> void:
	var p := {}
	var games := [[true, "pia"], [true, "pia"], [false, "dex"], [true, ""], [true, "mara"]]
	var rewards := 0
	for g in games:
		var r: Dictionary = Badges.apply(p, _ctx(_summary(g[0], g[1])))
		p = r.progress
		rewards += r.rewards.size()
	_check(p.badges.counts.partner_wins.size() == 2, "distinct partners on wins only (pia, mara)")
	_check(Badges.tier_of(p.badges, "good_partner") == 1 and rewards == 1, "two partners: Bronze, one reward")
	var left: Dictionary = Badges.apply(p, _ctx(_summary(true, "kai", {"left_early": true})))
	_check(left.progress.badges.counts.partner_wins.size() == 2, "a game left early does not count")
	var uncounted := {"summary": _summary(true, "kai"), "outcome": {"counted": false}, "date": DATE}
	var un: Dictionary = Badges.apply(p, uncounted)
	_check(un.progress.badges.counts.partner_wins.size() == 2, "a game that did not count does not count")
	var again: Dictionary = Badges.apply(p, _ctx(_summary(true, "pia")))
	_check(again.progress.badges.counts == p.badges.counts, "the same partner again changes nothing")
	for pid in ["kai", "lou", "ana", "bo"]:
		p = Badges.apply(p, _ctx(_summary(true, pid))).progress
	_check(Badges.tier_of(p.badges, "good_partner") == 3, "six partners: Gold")


func _test_view() -> void:
	var p: Dictionary = Badges.apply({"records": {"games": 12, "wins": 30, "longest_rally": 4}}, _ctx()).progress
	p.seen = {"badges": ["winner"]}
	var v := Badges.view(p)
	_check(v.size() == 15, "view lists 15")
	_check(v[0].id == "winner" and v[0].tier == 2 and v[0].tier_word == "Silver", "earned first, highest tier first")
	_check(v[1].id == "regular" and v[1].tier == 1, "then the next earned")
	_check(v[0].new and not v[1].new, "new from seen.badges")
	var regular: Dictionary = v[1]
	_check(regular.next_text == "12 of 50 games to Silver", "next text: '%s'" % regular.next_text)
	var rally: Dictionary = {}
	for row in v:
		if row.id == "rally_keeper": rally = row
	_check(rally.tier == 0 and rally.tier_word == "" and rally.next_text == "4 of 10 shots in a rally to Bronze",
		"unearned next text: '%s'" % rally.next_text)
	var gold := Badges.next_text(Badges.find("regular"), 3, 500)
	_check(gold == Badges.WORDS.top, "Gold reads the top line")
	_check(Badges.next_text(Badges.find("cup"), 1, 1) == "Win a Silver medal in a cup", "cup next text")
	_check(Badges.next_text(Badges.find("milestone"), 0, 2.84) == "2.84 of 3.00 best rating to Bronze", "milestone next text")
	var cup_place: Dictionary = Badges.apply({"cup": {"best": 1}}, _ctx())
	_check(Badges.tier_of(cup_place.progress.badges, "cup") == 3, "cup best as place 1 is Gold")


## Every string in WORDS, walked.
func _strings(v: Variant, out: Array) -> Array:
	match typeof(v):
		TYPE_STRING: out.append(v)
		TYPE_ARRAY:
			for x in v: _strings(x, out)
		TYPE_DICTIONARY:
			for k in v: _strings(v[k], out)
	return out


func _test_words() -> void:
	var all := _strings(Badges.WORDS, [])
	var ok := true
	for s in all:
		if (s as String).to_lower().contains(Brand.NAME.to_lower()): ok = false
	_check(ok and all.size() > 50, "no badge text contains the rating name (%d strings)" % all.size())
	_check(Badges.WORDS.tiers == ["", "Bronze", "Silver", "Gold"], "tier words Bronze / Silver / Gold")
	_check(Badges.WORDS.looks_only == "Badges change how your card looks, never how you play", "looks-only line")
	var r: Dictionary = Badges.apply({"records": {"best_rating": 4.2, "games": 999}}, _ctx())
	var ok2 := true
	for w in r.rewards:
		if (str(w.title) + str(w.line)).to_lower().contains(Brand.NAME.to_lower()): ok2 = false
	_check(ok2, "reward text has no rating name")


func _test_game_center_ids() -> void:
	var seen := {}
	var ok := true
	for b in Badges.BADGES:
		var ids: Array = Badges.GAME_CENTER_IDS.get(b.id, [])
		if ids.size() != 3: ok = false
		for t in 3:
			var want := "pp_badge_%s_%s" % [b.id, Badges.WORDS.tiers[t + 1].to_lower()]
			if ids.size() == 3 and ids[t] != want: ok = false
			if Badges.achievement_id(b.id, t + 1) != want: ok = false
			if seen.has(want): ok = false
			seen[want] = true
	_check(ok and seen.size() == 45, "45 Game Center ids, pp_badge_<id>_<tier>, all unique")
	_check(Badges.GAME_CENTER_IDS.size() == 15, "no Game Center ids for unknown badges")
	_check(Badges.achievement_id("regular", 0) == "" and Badges.achievement_id("nope", 1) == "", "no id for tier 0 or unknown")
