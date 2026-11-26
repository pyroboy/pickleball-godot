extends RefCounted
## One finished match into the player's saved progress (docs/GAME_INTERFACE_UPDATE.md Stage 3):
## PlayerProfile.get_progress() -> ProgressBook.apply_match -> PlayerProfile.save_progress, and one
## play-log line {"event": "progress", ...} so testers' reports show how many games placement and
## settling take. Static, no class_name: preload by path. Writes follow PlayerProfile's rules (no
## writes under the bench, from tool scripts on the real user:// root, or over a newer file); the
## outcome is computed and kept either way, so the result screen can show it.

const PlayerProfile := preload("res://scripts/player_profile.gd")
const ProgressBook := preload("res://scripts/progress/progress_book.gd")

## The latest record_match result and its summary ({} before the first).
static var last_outcome: Dictionary = {}
static var last_summary: Dictionary = {}
## Engine.get_physics_frames() when last_outcome was made: the result screen takes it only for
## the game that finished on that frame (match_finished runs every listener in the same frame).
static var last_frame := -1
## Whether the last outcome reached profile.json.
static var last_saved := false


## Returns ProgressBook's outcome {counted, rated, rating_before, rating_after, delta,
## placement_game, unrated, provisional, level_before, level_after, xp_before, xp_after,
## xp_needed, levelled_up, takeaway {cause, text}, records_broken}.
static func record_match(summary: Dictionary) -> Dictionary:
	var stored: Dictionary = PlayerProfile.get_progress()
	var progress: Dictionary = ProgressBook.empty() if stored.is_empty() else ProgressBook.migrate(stored)
	var res: Dictionary = ProgressBook.apply_match(progress, summary)
	var outcome: Dictionary = res.outcome
	var after: Dictionary = res.progress
	last_saved = PlayerProfile.save_progress(after)
	PlayerProfile.append_play({"event": "progress", "rated": bool(outcome.rated), "counted": bool(outcome.counted),
		"games": int(after.rating.games), "rating": snappedf(float(outcome.rating_after), 0.001),
		"provisional": bool(outcome.provisional), "placement_game": int(outcome.placement_game),
		"level": int(outcome.level_after), "mode": str(summary.get("mode", "")),
		"left_early": bool(summary.get("left_early", false))})
	last_outcome = outcome.duplicate(true)
	last_summary = summary.duplicate(true)
	last_frame = Engine.get_physics_frames()
	return outcome


## The player's progress as the screens show it (ProgressBook.view).
static func view() -> Dictionary:
	return ProgressBook.view(PlayerProfile.get_progress())


static func clear_last() -> void:
	last_outcome = {}
	last_summary = {}
	last_frame = -1
	last_saved = false
