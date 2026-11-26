extends SceneTree
## Headless tests for the tournament model (scripts/open_play/tournament.gd): the Court 1 Cup.
## Run: godot --headless --path . -s tools/tournament_tests.gd   (exits 1 on failure)
## Runs in _initialize (autoloads are up) so it can load scripts/game.gd for its lineup check.
## Writes only under user://swarm_test/s4-cup-model/ (removed again).

const Cup := preload("res://scripts/open_play/tournament.gd")
const Court := preload("res://scripts/open_play/open_play_court.gd")
const Styles := preload("res://scripts/ai_playing_styles.gd")
const YOU := "you"

var _fails := 0
var _checks := 0


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if cond:
		print("PASS  ", label)
	else:
		_fails += 1
		print("FAIL  ", label)


func _cup(s: int, rated := false, format := 1) -> RefCounted:
	var t: RefCounted = Cup.new(s, rated, format)
	t.start()
	return t


func _initialize() -> void:
	_test_data_and_cast()
	_test_pairs()
	_test_seeding()
	_test_medal_paths()
	_test_unseen()
	_test_lineup()
	_test_opponents()
	_test_save()
	_test_bad_dicts()
	_test_seeded()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _test_data_and_cast() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/open_play/cup.json"))
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pixel_cards/cards_meta.json"))
	var looks: Dictionary = meta.get("profiles", {})
	_check(typeof(raw) == TYPE_DICTIONARY and int(raw.version) == 1 and raw.name == Cup.WORDS.cup and raw.name == "Court 1 Cup",
		"cup.json is version 1, named Court 1 Cup (same as WORDS.cup)")
	var g: Dictionary = raw.guest
	_check(g.placeholder == true and looks.has(g.look) and int(g.level) == 1 and is_equal_approx(float(g.rating), 3.0)
		and Styles.valid_id(int(g.style)) == int(g.style), "guest: placeholder, a cards_meta look, level 1, rating 3.0, valid style")
	var cast: Array = Cup.cast()
	var court: RefCounted = Court.new(1)
	var regs: Array = court.regulars()
	var ok := cast.size() == 7
	for i in 6:
		ok = ok and cast[i].id == regs[i].id and is_equal_approx(cast[i].rating, regs[i].rating) \
			and cast[i].look == regs[i].look and cast[i].style == regs[i].style and cast[i].level == regs[i].level
	_check(ok, "cast: the six regulars as the court loads them, with their ratings")
	_check(cast[6].id == g.id and cast[6].get("guest", false) and cast[6].placeholder and not regs.any(func(r): return r.id == g.id),
		"cast: the guest is seventh and not a regular")
	_check(regs.size() == 6, "the open play court still reads only regulars.json (six regulars)")


func _test_pairs() -> void:
	var ok := true
	var partners := {}
	var guest_with_you := false
	for s in 200:
		var t := _cup(s)
		var b: Dictionary = t.bracket()
		var seen := {}
		for p in b.seeds:
			for id in p:
				seen[id] = true
		ok = ok and b.seeds.size() == 4 and seen.size() == 8 and seen.has(YOU) and seen.has("nico")
		var yours: Array = b.seeds.filter(func(p): return p.has(YOU))
		ok = ok and yours.size() == 1 and yours[0][0] == YOU
		var partner: String = yours[0][1]
		partners[partner] = int(partners.get(partner, 0)) + 1
		guest_with_you = guest_with_you or partner == "nico"
		ok = ok and b.rounds.size() == 1 and b.rounds[0].id == "semi" and b.rounds[0].name == "Semifinal" \
			and b.rounds[0].matches.size() == 2 and b.medal == "" and b.over == false and b.name == "Court 1 Cup"
	_check(ok, "four pairs of eight different people, you first in yours, two semifinals (200 seeds)")
	print("      partner counts over 200 seeds: ", partners)
	_check(partners.size() == 6 and not guest_with_you, "your partner is drawn from all six regulars, never the guest")
	var raw: RefCounted = Cup.new(3)
	_check(not raw.is_started() and raw.next_match().is_empty() and raw.lineup_for().is_empty(), "before start(): no match")


func _test_seeding() -> void:
	var ok := true
	for s in 200:
		var t := _cup(s)
		var b: Dictionary = t.bracket()
		var r: Array = b.seeds.map(func(p): return _rating(t, p))
		ok = ok and r[0] >= r[1] and r[1] >= r[2] and r[2] >= r[3]
		var m: Array = b.rounds[0].matches
		ok = ok and m[0].team_a == b.seeds[0] and m[0].team_b == b.seeds[3]
		ok = ok and m[1].team_a == b.seeds[1] and m[1].team_b == b.seeds[2]
	_check(ok, "pairs seeded by team rating (mean); seeds 1 v 4 and 2 v 3 in the semis")


func _rating(t: RefCounted, pair: Array) -> float:
	return (float(t.player(pair[0]).rating) + float(t.player(pair[1]).rating)) / 2.0


func _test_medal_paths() -> void:
	# Lose the semi: bronze, over, and the rest of the bracket is drawn.
	var t := _cup(10)
	t.play_unseen()
	t.record_result(false, [4, 7])
	var b: Dictionary = t.bracket()
	_check(t.medal() == "bronze" and t.is_over() and b.over and b.medal == "bronze" and t.next_match().is_empty(),
		"lose the semifinal: bronze, over, no next match")
	_check(b.rounds.size() == 2 and b.rounds[1].name == "Final" and b.rounds[1].matches[0].winner >= 0
		and not b.rounds[1].matches[0].has_you and b.rounds[0].matches.all(func(m): return m.winner >= 0),
		"after a semifinal loss the other semi and the final get drawn scores")
	var yours: Dictionary = b.rounds[0].matches.filter(func(m): return m.has_you)[0]
	var you_side := 0 if yours.team_a.has(YOU) else 1
	_check(yours.winner == 1 - you_side and yours.score[you_side] == 4 and yours.score[1 - you_side] == 7,
		"your score is stored on your side of the match")
	# Win the semi, lose the final: silver. Win both: gold. Also without calling play_unseen first.
	for want in ["silver", "gold"]:
		var ok := true
		for s in 20:
			var c := _cup(20 + s)
			if s % 2 == 0: c.play_unseen()
			var nm: Dictionary = c.next_match()
			ok = ok and nm.round_id == "semi" and nm.team_a[0] == YOU
			c.record_result(true, [7, 5])
			nm = c.next_match()
			ok = ok and not c.is_over() and nm.round_id == "final" and nm.team_a[0] == YOU
			var fb: Dictionary = c.bracket()
			ok = ok and fb.rounds.size() == 2 and fb.rounds[1].matches[0].has_you
			c.record_result(want == "gold", [7, 3] if want == "gold" else [5, 7])
			ok = ok and c.medal() == want and c.is_over() and c.next_match().is_empty()
			var f: Dictionary = c.bracket().rounds[1].matches[0]
			ok = ok and f.score.size() == 2 and f.winner >= 0
		_check(ok, "win the semifinal, %s the final: %s (20 seeds)" % ["win" if want == "gold" else "lose", want])
	var done := _cup(10)
	done.record_result(false, [1, 7])
	var before: String = str(done.bracket())
	done.record_result(true, [7, 0])
	done.play_unseen()
	_check(str(done.bracket()) == before, "record_result and play_unseen after the end change nothing")


func _test_unseen() -> void:
	var ok := true
	for s in 50:
		var t := _cup(100 + s)
		var drawn: Array = t.play_unseen()
		var b: Dictionary = t.bracket()
		var mine: Dictionary = b.rounds[0].matches.filter(func(m): return m.has_you)[0]
		var other: Dictionary = b.rounds[0].matches.filter(func(m): return not m.has_you)[0]
		ok = ok and drawn.size() == 1 and mine.winner == -1 and mine.score.is_empty()
		ok = ok and other.winner >= 0 and _legal(other.score) and other.score[other.winner] > other.score[1 - other.winner]
		ok = ok and t.play_unseen().is_empty() and b.rounds.size() == 1
		ok = ok and str(t.next_match().team_b) == str(mine.team_b if mine.team_a.has(YOU) else mine.team_a)
	_check(ok, "play_unseen draws only the other semifinal, a legal score; yours waits (50 seeds)")


func _legal(score: Array) -> bool:
	var hi := maxi(score[0], score[1])
	var lo := mini(score[0], score[1])
	return score.size() == 2 and hi >= 7 and hi - lo >= 2 and (hi == 7 or hi - lo == 2)


func _test_lineup() -> void:
	var Game: GDScript = load("res://scripts/game.gd")
	var ok := Game != null
	for s in 30:
		for rated in [false, true]:
			var t := _cup(200 + s, rated, 2 if s % 2 == 0 else 1)
			for step in 2:
				var nm: Dictionary = t.next_match()
				var l: Dictionary = t.lineup_for()
				# The lineup travels as a tree meta (title_screen.gd), not as JSON: JSON would turn the
				# style ints into floats, which _valid_lineup rightly refuses.
				ok = ok and Game._valid_lineup(l) and Game._valid_lineup(l.duplicate(true))
				ok = ok and l.event == "tournament" and l.round == nm.round_id and l.rule == 0 and l.rated == rated
				ok = ok and l.format == (2 if s % 2 == 0 else 1)
				ok = ok and l.actors.size() == 3 and l.actors[2].id == nm.team_a[1]
				ok = ok and l.actors[1].id == nm.team_b[0] and l.actors[3].id == nm.team_b[1]
				for k in l.actors:
					var a: Dictionary = l.actors[k]
					ok = ok and a.id != YOU and a.has("name") and a.has("look") and a.has("style") and a.has("level") and a.has("rating")
				t.record_result(true, [7, 4])
	_check(ok, "lineup_for passes game.gd _valid_lineup, semi and final, Rec and Rated")
	_check(not Game._valid_lineup({"format": 1, "actors": {}}), "_valid_lineup still rejects an empty lineup (the check is live)")
	var t2: RefCounted = Cup.new(1, false, 9)
	_check(t2.current_format() == 1 and Cup.new(1, false, 0).current_format() == 1, "the cup plays open play's short game (format 0 or unknown -> side-out to 7)")


func _test_opponents() -> void:
	var t := _cup(5)
	var view: Array = t.opponents_view()
	var nm: Dictionary = t.next_match()
	var ok := view.size() == 2
	for i in view.size():
		var o: Dictionary = view[i]
		ok = ok and o.id == nm.team_b[i] and not str(o.name).is_empty() and o.style_name == Styles.NAMES[o.style] \
			and typeof(o.rating) == TYPE_FLOAT and o.level >= 0 and o.level <= 2 and not str(o.look).is_empty()
	_check(ok, "opponents_view: the next two opponents with name, look, style name, rating, level")
	t.record_result(false, [0, 7])
	_check(t.opponents_view().is_empty(), "opponents_view is empty when the cup is over")


func _test_save() -> void:
	var ok := true
	for s in 40:
		var t := _cup(300 + s, s % 3 == 0)
		for step in s % 4:
			if step == 1: t.play_unseen()
			elif t.next_match().size() > 0: t.record_result(step != 2, [7, 5] if step != 2 else [5, 7])
		var d: Dictionary = t.to_dict()
		var back: RefCounted = Cup.from_dict(d)
		var json_back: RefCounted = Cup.from_dict(JSON.parse_string(JSON.stringify(d)))
		ok = ok and back != null and json_back != null
		if back == null or json_back == null:
			print("      seed %d: %s" % [s, JSON.stringify(d)])
			continue
		ok = ok and str(back.bracket()) == str(t.bracket()) and str(json_back.bracket()) == str(t.bracket())
		ok = ok and str(json_back.to_dict()) == str(d) and json_back.medal() == t.medal() and json_back.is_over() == t.is_over()
		# The same future: the restored cup draws the same scores.
		if not t.is_over():
			t.record_result(true, [7, 2])
			json_back.record_result(true, [7, 2])
			ok = ok and str(json_back.bracket()) == str(t.bracket())
	_check(ok, "to_dict / from_dict round trip (also through JSON) keeps the bracket and the draws to come")
	var tmp := "user://swarm_test/s4-cup-model"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(tmp))
	var path := tmp + "/cup_active.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	var t3 := _cup(9)
	t3.record_result(true, [7, 1])
	f.store_string(JSON.stringify(t3.to_dict()))
	f.close()
	var loaded: RefCounted = Cup.from_dict(JSON.parse_string(FileAccess.get_file_as_string(path)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(loaded != null and loaded.next_match().round_id == "final", "a saved cup read from a file is in its final")


func _test_bad_dicts() -> void:
	var t := _cup(50)
	t.record_result(true, [7, 3])
	var good: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	_check(Cup.from_dict(good) != null, "the good dict loads (control)")
	var bad: Array = [null, 5, "cup", [], {}]
	var edits := [
		func(d): d.version = 2,
		func(d): d.erase("version"),
		func(d): d.rated = "yes",
		func(d): d.rng_state = 12,
		func(d): d.rng_state = "x",
		func(d): d.format = 1.5,
		func(d): d.pairs = d.pairs.slice(0, 3),
		func(d): d.pairs[1][0] = "stranger",
		func(d): d.pairs[1][0] = d.pairs[2][0],
		func(d): d.pairs[0] = [d.pairs[0][1], d.pairs[0][0]],
		func(d): d.rounds = [],
		func(d): d.rounds[0].id = "quarter",
		func(d): d.rounds[0].matches[0].team_b = d.rounds[0].matches[1].team_b,
		func(d): d.rounds[0].matches[0].winner = 3,
		func(d): d.rounds[0].matches[0].score = [7],
		func(d): d.rounds[0].matches[0].score = [-1, 7],
		func(d): d.rounds[0].matches[0].score = [d.rounds[0].matches[0].score[1], d.rounds[0].matches[0].score[0]],
		func(d): d.rounds[1].matches[0].team_a = d.rounds[0].matches[0].team_b if d.rounds[0].matches[0].winner == 0 else d.rounds[0].matches[0].team_a,
		func(d): d.rounds = d.rounds.slice(0, 1),
		func(d): d.medal = "gold",
		func(d): d.medal = "platinum",
	]
	for e in edits:
		var d: Dictionary = good.duplicate(true)
		e.call(d)
		bad.append(d)
	var ok := true
	var i := 0
	for d in bad:
		var got: RefCounted = Cup.from_dict(d)
		if got != null:
			print("      accepted bad dict %d: %s" % [i, JSON.stringify(d)])
			ok = false
		i += 1
	_check(ok, "from_dict returns null for %d bad dicts" % bad.size())


func _test_seeded() -> void:
	var a := _cup(77)
	var b := _cup(77)
	for x in [a, b]:
		x.play_unseen()
		x.record_result(true, [7, 5])
		x.record_result(false, [6, 8])
	_check(str(a.bracket()) == str(b.bracket()) and str(a.to_dict()) == str(b.to_dict()), "same seed gives the same cup")
	var differ := false
	for s in 10:
		differ = differ or str(_cup(400 + s).bracket()) != str(_cup(77).bracket())
	_check(differ, "different seeds give different cups")
	var global_before := randi()
	seed(99)
	var expect := randi()
	seed(99)
	var c := _cup(1)
	c.record_result(true, [7, 1])
	c.record_result(true, [7, 1])
	_check(randi() == expect and global_before != null, "the cup never touches the global RNG")
