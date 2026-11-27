extends SceneTree
## Stage 5 Game Center boards and the founder period, headless: CloudSave.load_scores on every
## backend (none -> offline; the stand-in's boards.json rows, an empty Friends board, the you row
## updated by submit_score; a fake plugin signed out, scaling 3.47 -> 347 and back, a plugin
## without load_scores -> offline, a plugin cache that is not ready -> offline), ProgressService
## submitting a counted, rated, placed game once (never a Rec game or a placement game 1-4), and
## founder.gd unset / future / past founder / past non-founder.
## Writes only under user://swarm_test/boards_tests/ (PlayerProfile.root and the stand-in),
## removed after.
## Run: godot --headless --path . -s tools/boards_tests.gd   (exits 1 on failure)

const CloudSave := preload("res://scripts/save/cloud_save.gd")
const PlayerProfile := preload("res://scripts/player_profile.gd")
const ProgressService := preload("res://scripts/progress/progress_service.gd")
const SaveStore := preload("res://scripts/save/save_store.gd")
const Founder := preload("res://scripts/progress/founder.gd")
const Pupr := preload("res://scripts/progress/pupr.gd")
const TEST_ROOT := "user://swarm_test/boards_tests/"
const CLOUD := TEST_ROOT + "cloud/"

var _fails := 0
var _checks := 0


## A stand-in for the iOS plugin singleton: answers what the contract names; `methods` limits it.
class FakePlugin extends Object:
	var signed := true
	var cache := ""
	var sent: Array = []
	func is_available() -> bool: return true
	func is_signed_in() -> bool: return signed
	func submit_score(board: String, value: Variant) -> void: sent.append([board, value])
	func load_scores(_board: String, _scope: String, _limit: int) -> String: return cache


class FakeNoBoards extends Object:
	func is_available() -> bool: return true
	func is_signed_in() -> bool: return true


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _init() -> void:
	var real_root := PlayerProfile.root
	_rm_tree(TEST_ROOT)
	DirAccess.make_dir_recursive_absolute(CLOUD)
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	_test_none()
	_test_standin()
	_test_plugin()
	_test_submit()
	_test_founder()
	CloudSave.clear_standin()
	Founder.test_end_date = ""
	_rm_tree(TEST_ROOT)
	PlayerProfile.root = real_root
	PlayerProfile.drop_cache()
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test root removed")
	print("BOARDS  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _rm_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for f in dir.get_files(): dir.remove(f)
	for sub in dir.get_directories(): _rm_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)


func _write_boards(data: Dictionary) -> void:
	var f := FileAccess.open(CLOUD + CloudSave.STANDIN_BOARDS_FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


func _test_none() -> void:
	CloudSave.clear_standin()
	var b: RefCounted = CloudSave.backend()
	_check(b.kind() == "none", "no plugin on this machine: the none backend")
	for scope in CloudSave.SCOPES:
		var got: Dictionary = b.load_scores(CloudSave.BOARD_RATING, scope, 5)
		_check(got.state == "offline" and (got.rows as Array).is_empty(), "none: %s is offline %s" % [scope, got])
	_check(CloudSave.BOARD_RATING == "pp_rating" and int(CloudSave.BOARD_SCALE[CloudSave.BOARD_RATING]) == 100,
		"one board pp_rating, scale 100")


func _test_standin() -> void:
	CloudSave.use_standin(CLOUD)
	var b: RefCounted = CloudSave.backend()
	var missing: Dictionary = b.load_scores(CloudSave.BOARD_RATING, "world", 5)
	_check(missing.state == "empty", "stand-in without boards.json: empty %s" % missing)
	var world: Array = []
	for i in 8: world.append({"rank": i + 1, "name": "P%d" % (i + 1), "value": 6.0 - i * 0.25, "you": false})
	world.append({"rank": 40, "name": "Me", "value": 3.1, "you": true})
	_write_boards({CloudSave.BOARD_RATING: {"friends": [], "world": world}})
	var w: Dictionary = b.load_scores(CloudSave.BOARD_RATING, "world", 5)
	var rows: Array = w.rows
	_check(w.state == "ok" and rows.size() == 6, "stand-in world: top 5 plus your row (%d rows)" % rows.size())
	_check(int(rows[0].rank) == 1 and str(rows[0].name) == "P1" and is_equal_approx(float(rows[0].value), 6.0),
		"stand-in world: first row #1 P1 6.00 %s" % [rows[0]])
	_check(bool(rows[-1].you) and int(rows[-1].rank) == 40 and is_equal_approx(float(rows[-1].value), 3.1),
		"stand-in world: your row last, rank 40, 3.10")
	var f: Dictionary = b.load_scores(CloudSave.BOARD_RATING, "friends", 5)
	_check(f.state == "empty" and (f.rows as Array).is_empty(), "stand-in friends empty: state empty")
	_check(b.load_scores(CloudSave.BOARD_RATING, "nearby", 5).state == "offline", "unknown scope: offline")
	# submit_score keeps the float and moves your row on both scopes.
	b.submit_score(CloudSave.BOARD_RATING, 5.3)
	_check(b.events.size() == 1 and is_equal_approx(float(b.events[0].value), 5.3), "stand-in keeps the float 5.3")
	w = b.load_scores(CloudSave.BOARD_RATING, "world", 5)
	var you_w: Array = (w.rows as Array).filter(func(r: Dictionary) -> bool: return bool(r.you))
	_check(you_w.size() == 1 and int(you_w[0].rank) == 4 and is_equal_approx(float(you_w[0].value), 5.3),
		"submit moved your world row to #4 at 5.30 %s" % [you_w])
	f = b.load_scores(CloudSave.BOARD_RATING, "friends", 5)
	_check(f.state == "ok" and (f.rows as Array).size() == 1 and bool(f.rows[0].you) and int(f.rows[0].rank) == 1,
		"submit added your row to the empty friends board")


func _test_plugin() -> void:
	var fake := FakePlugin.new()
	var b: RefCounted = CloudSave.PluginBackend.new(fake)
	fake.signed = false
	_check(b.load_scores(CloudSave.BOARD_RATING, "friends", 5).state == "signed_out", "plugin signed out: signed_out")
	fake.signed = true
	fake.cache = ""
	_check(b.load_scores(CloudSave.BOARD_RATING, "friends", 5).state == "offline", "plugin with nothing cached: offline")
	fake.cache = "not json"
	_check(b.load_scores(CloudSave.BOARD_RATING, "friends", 5).state == "offline", "plugin bad cache: offline")
	b.submit_score(CloudSave.BOARD_RATING, 3.47)
	_check(fake.sent.size() == 1 and typeof(fake.sent[0][1]) == TYPE_INT and int(fake.sent[0][1]) == 347,
		"plugin scaling: 3.47 is sent as the integer 347 %s" % [fake.sent])
	fake.cache = JSON.stringify({"rows": [{"rank": 1, "name": "Ana", "value": 512, "you": false},
		{"rank": 2, "name": "Me", "value": 347, "you": true}]})
	var got: Dictionary = b.load_scores(CloudSave.BOARD_RATING, "world", 5)
	_check(got.state == "ok" and is_equal_approx(float(got.rows[1].value), 3.47) and is_equal_approx(float(got.rows[0].value), 5.12),
		"plugin rows scaled back: 347 -> 3.47, 512 -> 5.12")
	fake.cache = JSON.stringify([{"rank": 1, "name": "Ana", "value": 512}])
	_check(b.load_scores(CloudSave.BOARD_RATING, "world", 5).rows.size() == 1, "plugin may answer the rows array alone")
	fake.cache = JSON.stringify({"rows": []})
	_check(b.load_scores(CloudSave.BOARD_RATING, "friends", 5).state == "empty", "plugin no rows: empty")
	fake.cache = JSON.stringify({"state": "signed_out"})
	_check(b.load_scores(CloudSave.BOARD_RATING, "friends", 5).state == "signed_out", "plugin may say signed_out itself")
	fake.free()
	var bare := FakeNoBoards.new()
	var b2: RefCounted = CloudSave.PluginBackend.new(bare)
	_check(b2.load_scores(CloudSave.BOARD_RATING, "world", 5).state == "offline", "plugin missing load_scores: offline")
	b2.submit_score(CloudSave.BOARD_RATING, 3.0)
	_check(true, "plugin missing submit_score: no error")
	bare.free()


func _summary(rated: bool, mode := "open_play") -> Dictionary:
	return {"mode": mode, "rated": rated, "won": true, "left_early": false, "score": [7, 4], "target": 7,
		"format": 0, "partner": {"id": "pia", "name": "Pia", "rating": 3.2, "level": 0},
		"opponents": [{"id": "dex", "rating": 3.4}, {"id": "mara", "rating": 3.6}],
		"points_won": 7, "points_lost": 4, "misses": {}, "timing": {}, "longest_rally": 6,
		"minutes": 4.0, "date": "2026-11-27"}


func _scores(b: RefCounted) -> Array:
	return (b.events as Array).filter(func(e: Dictionary) -> bool: return e.kind == "score")


func _test_submit() -> void:
	_rm_tree(CLOUD)
	DirAccess.make_dir_recursive_absolute(CLOUD)
	CloudSave.use_standin(CLOUD)
	var b: RefCounted = CloudSave.backend()
	PlayerProfile.drop_cache()
	ProgressService.clear_last()
	for i in Pupr.PLACEMENT_GAMES - 1:
		var o: Dictionary = ProgressService.record_match(_summary(true))
		_check(int(o.placement_game) == i + 1 and _scores(b).is_empty(), "placement game %d: no score sent" % (i + 1))
	var rec: Dictionary = ProgressService.record_match(_summary(false))
	_check(not bool(rec.rated) and _scores(b).is_empty(), "Rec game: no score sent")
	var placed: Dictionary = ProgressService.record_match(_summary(true))
	var sc := _scores(b)
	_check(not bool(placed.unrated) and sc.size() == 1 and str(sc[0].id) == CloudSave.BOARD_RATING
		and is_equal_approx(float(sc[0].value), float(placed.rating_after)),
		"the game that finishes placement sends rating_after once (%d scores)" % sc.size())
	var next: Dictionary = ProgressService.record_match(_summary(true))
	sc = _scores(b)
	_check(sc.size() == 2 and is_equal_approx(float(sc[1].value), float(next.rating_after)), "each later rated game sends once")
	ProgressService.record_match(_summary(false))
	ProgressService.record_match(_summary(true, "practice"))
	_check(_scores(b).size() == 2, "Rec and practice after placement: nothing sent")
	_check(not ProgressService.submit_to_boards({"counted": true, "rated": true, "unrated": true, "rating_after": 3.0}),
		"submit_to_boards refuses an unrated outcome")
	ProgressService.clear_last()


func _write_founder(first_played: int) -> void:
	var data := {"profile": {}, "founder": {"first_played": first_played, "first_build": 1}, "progress": {}}
	SaveStore.write_envelope(PlayerProfile.profile_json_path(), SaveStore.make_envelope(data, PlayerProfile.FORMAT_VERSION))
	PlayerProfile.drop_cache()


func _test_founder() -> void:
	CloudSave.clear_standin()   # the stand-in's cloud copy (more games) would win over the file
	var t_before := int(Time.get_unix_time_from_datetime_string("2027-01-10T12:00:00"))
	var t_after := int(Time.get_unix_time_from_datetime_string("2027-04-02T12:00:00"))
	Founder.test_end_date = ""
	_check(Founder.END_DATE == "" and not Founder.is_set(), "END_DATE ships unset")
	_check(Founder.announcement("2026-11-27") == "" and Founder.announcement("2030-01-01") == "", "unset: nothing announced")
	_check(not Founder.is_founder(), "unset: nobody is a founder")
	var end := "2027-03-01"
	var before_line: String = Founder.WORDS.before % "March 1, 2027"
	_check(Founder.announcement("2026-11-27", end) == before_line, "future date: '%s'" % Founder.announcement("2026-11-27", end))
	_check(Founder.announcement(end, end) == before_line, "on the date: still the period's line")
	_check(Founder.announcement("2027-03-02", end, t_before) == Founder.WORDS.founder % "March 1, 2027", "past, founder: the founder line")
	_check(Founder.announcement("2027-03-02", end, t_after) == "", "past, not a founder: nothing")
	# The profile's own founder record and the test hook (what You reads).
	_write_founder(t_before)
	Founder.test_end_date = end
	_check(Founder.is_set() and Founder.is_founder(), "profile first played Jan 10: a founder")
	_check(Founder.announcement("2027-05-01") == Founder.WORDS.founder % "March 1, 2027", "profile founder after the date: founder line")
	_write_founder(t_after)
	_check(not Founder.is_founder() and Founder.announcement("2027-05-01") == "", "profile first played Apr 2: not a founder, nothing")
	Founder.test_end_date = ""
	_check(Founder.announcement("2027-05-01") == "", "hook cleared: unset again")
	_check(not Founder.is_set("2027-13-01") and not Founder.is_set("March 1"), "bad dates are not set")
