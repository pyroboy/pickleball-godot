extends RefCounted
## Match formats (docs/GAME_INTERFACE_UPDATE.md Stage 2, "The short game"). Setting
## "gameplay.match_format": 0 CLASSIC = to 11, win by 2, side-out scoring (today);
## 1 SIDEOUT_7 = the same rules to 7; 2 RALLY_7 = rally scoring to 7, win by 2.
## Pure rules: no node, no per-frame work. A format applies from the next game, never
## mid-game (game.gd reads it when a match starts). Preload by path (no class_name).

const CLASSIC := 0
const SIDEOUT_7 := 1
const RALLY_7 := 2
const SETTING_KEY := "gameplay.match_format"

## Every word a format shows or logs, in one place.
const WORDS := {
	CLASSIC: {"name": "To 11", "log": "eleven"},
	SIDEOUT_7: {"name": "Side-out to 7", "log": "sideout7"},
	RALLY_7: {"name": "Rally scoring to 7", "log": "rally7"},
	"win_by_two": "win by 2",
	"singles_point_serve": "Point! %d - %d · %s serves",
}

## Tests only: >= 0 replaces the saved setting.
static var override := -1

static func valid(id: Variant) -> int:
	return int(id) if (id is int or id is float) and int(id) in [CLASSIC, SIDEOUT_7, RALLY_7] else CLASSIC

## The saved format (Settings at /root/Settings), CLASSIC when missing or invalid.
static func current() -> int:
	if override >= 0: return valid(override)
	var tree := Engine.get_main_loop() as SceneTree
	var s: Node = tree.root.get_node_or_null("Settings") if tree != null else null
	if s == null or not s.has_method("get_value"): return CLASSIC
	return valid(s.call("get_value", SETTING_KEY, CLASSIC))

static func target(id: int) -> int:
	return 11 if valid(id) == CLASSIC else 7

static func rally_scoring(id: int) -> bool:
	return valid(id) == RALLY_7

## Doubles: ends change when a team first reaches this. RuntimePolicy.end_change_at
## (bench --end-change-at) still wins; doubles_match_state.gd applies it.
static func end_change_at(id: int) -> int:
	return end_change_for_target(target(id))

static func end_change_for_target(t: int) -> int:
	match t:
		7: return 4
		11: return 6
		15: return 8
	return 11

static func is_over(a: int, b: int, id: int) -> bool:
	return maxi(a, b) >= target(id) and absi(a - b) >= 2

static func display_name(id: int) -> String:
	return str(WORDS[valid(id)].name)

static func log_key(id: int) -> String:
	return str(WORDS[valid(id)].log)

## Singles scoring, pure. state: {"scores": [left, right], "serving_team": 0|1}.
## Side-out (CLASSIC, SIDEOUT_7): only the server scores; a receiving win changes the serve.
## Rally (RALLY_7): every rally scores for its winner; a receiving win also takes the serve.
## Returns a new state with point_scored, side_out, match_over and winner_team.
static func apply_singles_point(state: Dictionary, winning_team: int, id: int) -> Dictionary:
	var scores: Array = (state.get("scores", [0, 0]) as Array).duplicate()
	var serving: int = int(state.get("serving_team", 0))
	var out := {"scores": scores, "serving_team": serving, "point_scored": false, "side_out": false,
		"match_over": false, "winner_team": -1}
	if not winning_team in [0, 1]: return out
	if winning_team == serving or rally_scoring(id):
		scores[winning_team] = int(scores[winning_team]) + 1
		out.point_scored = true
	if winning_team != serving:
		out.serving_team = winning_team
		out.side_out = true
	if is_over(int(scores[0]), int(scores[1]), id):
		out.match_over = true
		out.winner_team = 0 if int(scores[0]) > int(scores[1]) else 1
	return out
