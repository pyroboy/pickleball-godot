extends RefCounted
## Level: effort, not skill (docs/NORTH_STAR.md, PUPR vs Level). XP from every finished game
## that is not practice or a lesson, Rec or Rated, open play or private; a small win bonus;
## never goes down. Level opens looks, never strength. Pure maths: no clock, no file I/O.
## No class_name: preload by path.

## Every number in one place.
const FIRST_LEVEL := 1
const XP_PER_GAME := 40
const XP_PER_POINT := 4
const WIN_BONUS := 20
## XP to go from level n to n + 1: NEED_BASE + NEED_STEP * (n - 1). Level 2 after about three games.
const NEED_BASE := 200
const NEED_STEP := 50
const MAX_POINTS_COUNTED := 30


static func new_state() -> Dictionary:
	return {"level": FIRST_LEVEL, "xp": 0, "total_xp": 0}


static func xp_for_game(won: bool, points_won: int) -> int:
	return XP_PER_GAME + XP_PER_POINT * clampi(points_won, 0, MAX_POINTS_COUNTED) + (WIN_BONUS if won else 0)


## XP needed to leave `level` (the bar's full length on that level).
static func needed(level: int) -> int:
	return NEED_BASE + NEED_STEP * (maxi(FIRST_LEVEL, level) - FIRST_LEVEL)


## Adds XP (negative counts as 0). `xp` in the state is progress inside the current level.
## Returns {state, level_before, level_after, xp_before, xp_after, needed, levelled_up}; `needed`
## is the bar length on level_after. The state passed in is not changed.
static func add(state: Dictionary, xp: int) -> Dictionary:
	var s := normalized(state)
	var level_before: int = s.level
	var xp_before: int = s.xp
	var gain := maxi(0, xp)
	s.total_xp = int(s.total_xp) + gain
	var into: int = s.xp + gain
	var level: int = s.level
	while into >= needed(level):
		into -= needed(level)
		level += 1
	s.level = level
	s.xp = into
	return {"state": s, "level_before": level_before, "level_after": level, "xp_before": xp_before,
		"xp_after": into, "needed": needed(level), "levelled_up": level > level_before}


static func normalized(state: Dictionary) -> Dictionary:
	var s := new_state()
	s.level = maxi(FIRST_LEVEL, int(state.get("level", FIRST_LEVEL)))
	s.xp = clampi(int(state.get("xp", 0)), 0, needed(s.level) - 1)
	s.total_xp = maxi(int(state.get("total_xp", 0)), s.xp)
	return s
