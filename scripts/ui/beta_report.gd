extends CanvasLayer
## Send report (beta builds, Stage 1 item 4). Stub: owned in wave 2 by s1-beta-report.
## Follows the SettingsPanel close contract: _on_close() calls the "on_close" meta, then frees.

var _closing := false

func _on_close() -> void:
	if _closing: return
	_closing = true
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid(): cb.call()
	queue_free()

static func build_report() -> Dictionary:
	return {"ok": false, "error": "not built"}
