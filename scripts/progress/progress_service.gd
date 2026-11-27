extends RefCounted
## One finished match into the player's saved progress (docs/GAME_INTERFACE_UPDATE.md Stage 3):
## PlayerProfile.get_progress() -> ProgressBook.apply_match -> the Stage 4 rule files -> one
## PlayerProfile.save_progress, and one play-log line {"event": "progress", ...} so testers'
## reports show how many games placement and settling take. Static, no class_name: preload by
## path. Writes follow PlayerProfile's rules (no writes under the bench, from tool scripts on the
## real user:// root, or over a newer file); the outcome is computed and kept either way, so the
## result screen can show it.
##
## Stage 4 rule files (RULE_PATHS, run in that order, badges last so it sees what the Shot book
## did): each is a script with `static func apply(progress: Dictionary, ctx: Dictionary) ->
## Dictionary` returning {"progress", "rewards"}; ctx = {summary, outcome, event, date}. A
## missing file or method is skipped. Rewards carrying "achievement" are mirrored to Game Center
## through CloudSave (the "none" backend is a no-op; nothing here opens a network connection).
## Stage 5 boards: a counted rated game whose rating is placed (placement finished, so not
## unrated) sends rating_after to CloudSave.BOARD_RATING once (submit_to_boards). Rec games,
## practice, lessons and trials never reach it.

const PlayerProfile := preload("res://scripts/player_profile.gd")
const ProgressBook := preload("res://scripts/progress/progress_book.gd")
const CloudSave := preload("res://scripts/save/cloud_save.gd")

## Rule files run after ProgressBook, in this order (badges last). Tests may point it elsewhere.
static var RULE_PATHS := ["res://scripts/progress/shot_book.gd", "res://scripts/progress/badges.gd"]
const RULE_METHOD := "apply"
const ACHIEVEMENT_PERCENT := 100.0

## The latest record_match result and its summary ({} before the first).
static var last_outcome: Dictionary = {}
static var last_summary: Dictionary = {}
## Engine.get_physics_frames() when last_outcome was made: the result screen takes it only for
## the game that finished on that frame (match_finished runs every listener in the same frame).
static var last_frame := -1
## Whether the last outcome (or event) reached profile.json.
static var last_saved := false
## The rewards of the latest record_event ([] before the first).
static var last_event_rewards: Array = []


## Returns ProgressBook's outcome {counted, rated, rating_before, rating_after, delta,
## placement_game, unrated, provisional, level_before, level_after, xp_before, xp_after,
## xp_needed, levelled_up, takeaway {cause, text}, records_broken, xp_gained, first_win_bonus,
## daily_done, daily, rewards (big first)}.
static func record_match(summary: Dictionary) -> Dictionary:
	var progress := _load()
	var res: Dictionary = ProgressBook.apply_match(progress, summary)
	var outcome: Dictionary = res.outcome
	var after: Dictionary = res.progress
	var rewards: Array = (outcome.get("rewards", []) as Array).duplicate(true)
	# Rules always run; ctx.outcome.counted says whether the game counted (a rule skips it if not).
	var ran := _run_rules(after, {"summary": summary, "outcome": outcome, "event": {}, "date": str(summary.get("date", ""))})
	after = ran.progress
	rewards.append_array(ran.rewards)
	outcome.rewards = sort_rewards(rewards)
	last_saved = PlayerProfile.save_progress(after)
	_mirror(outcome.rewards)
	submit_to_boards(outcome)
	PlayerProfile.append_play({"event": "progress", "rated": bool(outcome.rated), "counted": bool(outcome.counted),
		"games": int(after.rating.games), "rating": snappedf(float(outcome.rating_after), 0.001),
		"provisional": bool(outcome.provisional), "placement_game": int(outcome.placement_game),
		"level": int(outcome.level_after), "mode": str(summary.get("mode", "")),
		"left_early": bool(summary.get("left_early", false))})
	last_outcome = outcome.duplicate(true)
	last_summary = summary.duplicate(true)
	last_frame = Engine.get_physics_frames()
	return outcome


## Something outside a match (a medal, a King reign, a passed trial): ProgressBook.apply_event,
## then the same rules with ctx.event set and ctx.summary {}; saved once. Returns
## {"rewards": Array (big first), "saved": bool}.
static func record_event(event: Dictionary) -> Dictionary:
	var res: Dictionary = ProgressBook.apply_event(_load(), event)
	var after: Dictionary = res.progress
	var rewards: Array = (res.outcome.get("rewards", []) as Array).duplicate(true)
	var date := str(event.get("date", Time.get_date_string_from_system()))
	var ran := _run_rules(after, {"summary": {}, "outcome": res.outcome, "event": event.duplicate(true), "date": date})
	after = ran.progress
	rewards.append_array(ran.rewards)
	rewards = sort_rewards(rewards)
	last_saved = PlayerProfile.save_progress(after)
	_mirror(rewards)
	last_event_rewards = rewards.duplicate(true)
	return {"rewards": rewards, "saved": last_saved}


## The player's progress as the screens show it (ProgressBook.view), with today's local date
## for the daily challenge unless one is given.
static func view(today := "") -> Dictionary:
	return ProgressBook.view(PlayerProfile.get_progress(), today if today != "" else Time.get_date_string_from_system())


## The NEW ids in `area` ("shots" or "badges") not yet seen.
static func new_items(area: String) -> Array:
	var seen: Variant = _load().get("seen", {})
	if typeof(seen) != TYPE_DICTIONARY or typeof(seen.get(area, null)) != TYPE_ARRAY: return []
	return (seen[area] as Array).duplicate()


## Clear NEW marks in `area`: the ids given, or all when ids is empty. Saves when something
## changed; returns whether the progress reached profile.json (true when nothing needed saving).
static func mark_seen(area: String, ids: Array = []) -> bool:
	var p := _load()
	var before := str(p.get("seen", {}))
	ProgressBook.clear_new(p, area, ids)
	if str(p.get("seen", {})) == before: return true
	return PlayerProfile.save_progress(p)


## Rewards in show order: big ones first, the rest as they came.
static func sort_rewards(rewards: Array) -> Array:
	var big: Array = []
	var small: Array = []
	for r in rewards:
		if typeof(r) != TYPE_DICTIONARY: continue
		if bool(r.get("big", false)): big.append(r)
		else: small.append(r)
	return big + small


static func clear_last() -> void:
	last_outcome = {}
	last_summary = {}
	last_frame = -1
	last_saved = false
	last_event_rewards = []


static func _load() -> Dictionary:
	var stored: Dictionary = PlayerProfile.get_progress()
	return ProgressBook.empty() if stored.is_empty() else ProgressBook.migrate(stored)


## Each rule file in RULE_PATHS that exists and has apply(progress, ctx). Returns {progress, rewards}.
static func _run_rules(progress: Dictionary, ctx: Dictionary) -> Dictionary:
	var p := progress
	var rewards: Array = []
	for path in RULE_PATHS:
		if not ResourceLoader.exists(str(path)): continue
		var script: Variant = load(str(path))
		if not script is GDScript: continue
		var rule := script as GDScript
		var has_apply := false
		for m in rule.get_script_method_list():
			if str(m.get("name", "")) == RULE_METHOD:
				has_apply = true
				break
		if not has_apply: continue
		var out: Variant = rule.call(RULE_METHOD, p, ctx)
		if typeof(out) != TYPE_DICTIONARY: continue
		if typeof(out.get("progress", null)) == TYPE_DICTIONARY: p = out.progress
		var add: Variant = out.get("rewards", [])
		if typeof(add) == TYPE_ARRAY:
			for r in add:
				if typeof(r) == TYPE_DICTIONARY: rewards.append(r)
	return {"progress": p, "rewards": rewards}


## The rating board's rule: rated, counted and placed. Returns whether a score was sent.
static func submit_to_boards(outcome: Dictionary) -> bool:
	if not bool(outcome.get("counted", false)) or not bool(outcome.get("rated", false)): return false
	if bool(outcome.get("unrated", true)): return false
	CloudSave.backend().submit_score(CloudSave.BOARD_RATING, float(outcome.get("rating_after", 0.0)))
	return true


## Rewards with an "achievement" id go to Game Center (a no-op without the iOS plugin).
static func _mirror(rewards: Array) -> void:
	for r in rewards:
		if typeof(r) == TYPE_DICTIONARY and str(r.get("achievement", "")) != "":
			CloudSave.backend().report_achievement(str(r.achievement), ACHIEVEMENT_PERCENT)
