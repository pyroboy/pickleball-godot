extends RefCounted
## Test fixture for ProgressService's rule chain: stands in for scripts/progress/badges.gd
## (runs last). Sees what fixture A did, and returns a big reward carrying an achievement id.

const Book := preload("res://scripts/progress/progress_book.gd")


static func apply(progress: Dictionary, ctx: Dictionary) -> Dictionary:
	var p := progress.duplicate(true)
	var runs: Array = p.shots.get("_runs", [])
	runs.append("b")
	p.shots["_runs"] = runs
	p.badges["saw_a"] = runs.has("a")
	p.badges["counted"] = bool(ctx.get("outcome", {}).get("counted", false))
	var r := Book.reward("badge", "fixture_badge", true, "Fixture B", "ran last", 3)
	r["achievement"] = "fixture_achievement"
	return {"progress": p, "rewards": [r]}
