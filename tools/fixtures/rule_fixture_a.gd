extends RefCounted
## Test fixture for ProgressService's rule chain (tools/progress_model_tests.gd): stands in for
## scripts/progress/shot_book.gd. Records that it ran, marks a NEW shot on a passed trial, and
## returns one small reward.

const Book := preload("res://scripts/progress/progress_book.gd")


static func apply(progress: Dictionary, ctx: Dictionary) -> Dictionary:
	var p := progress.duplicate(true)
	var runs: Array = p.shots.get("_runs", [])
	runs.append("a")
	p.shots["_runs"] = runs
	var event: Dictionary = ctx.get("event", {})
	if str(event.get("kind", "")) == "trial_passed":
		Book.add_new(p, "shots", str(event.get("shot", "")))
	var shots: Dictionary = ctx.get("summary", {}).get("shots", {})
	return {"progress": p, "rewards": [Book.reward("fixture_a", "a_%d" % shots.size(), false, "Fixture A", "ran")]}
