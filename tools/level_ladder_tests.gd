extends SceneTree
## The honest level ladder on the result screen (docs/FUN_PLAN.md B4.2): one step up after a win
## by 4 or more, one step down after a loss by 5 or more, nothing in rated play or at the ends.
## Run: godot --headless --path . -s tools/level_ladder_tests.gd

var _checks := 0
var _fails := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	await process_frame
	var R = load("res://scripts/ui/result_screen.gd")
	_check(R.level_suggestion([7, 2], 0, false) == {"to": 1, "up": true}, "Easy, won 7-2: try Medium")
	_check(R.level_suggestion([7, 4], 0, false).is_empty(), "Easy, won 7-4: stay")
	_check(R.level_suggestion([2, 7], 1, false) == {"to": 0, "up": false}, "Medium, lost 2-7: back to Easy")
	_check(R.level_suggestion([3, 7], 1, false).is_empty(), "Medium, lost 3-7: stay")
	_check(R.level_suggestion([0, 7], 0, false).is_empty(), "Easy, lost 0-7: nothing lower")
	_check(R.level_suggestion([7, 0], 2, false).is_empty(), "Hard, won 7-0: nothing higher")
	_check(R.level_suggestion([7, 0], 0, true).is_empty(), "rated play: no suggestion")
	var screen = R.new()
	screen.setup({"won": true, "score": [7, 1], "outcome": {}, "rated": false})
	root.add_child(screen)
	await process_frame
	var step: Node = screen.find_child("LadderStep", true, false)
	_check(step != null, "a 7-1 win shows the ladder step")
	var go := screen.find_child("LadderGo", true, false) as Button
	_check(go != null and go.text.find("Medium") >= 0 or go != null and go.text.find("Hard") >= 0, "its button names the next level (%s)" % (go.text if go != null else "none"))
	print("level_ladder_tests: %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
