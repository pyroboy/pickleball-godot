extends RefCounted
## Test fixture: a rule file without apply(); ProgressService must skip it.

static func not_apply(_progress: Dictionary, _ctx: Dictionary) -> Dictionary:
	return {"progress": {}, "rewards": [{"kind": "wrong"}]}
