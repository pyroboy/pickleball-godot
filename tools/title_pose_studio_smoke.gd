extends SceneTree
## Smoke test: main menu > Pose Studio loads the court, opens the phone Pose Studio over it,
## and leaving the studio returns to the main menu.
## Run (needs a window: the match entry gate waits for drawn frames): godot --path . -s tools/title_pose_studio_smoke.gd -- --mobile-runtime

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _initialize() -> void:
	change_scene_to_file("res://scenes/title.tscn")
	for i in 60: await process_frame
	var title = current_scene
	var labels: Array = []
	for b in title._buttons: labels.append(str(b.text).trim_prefix(">").strip_edges())
	_check("Pose Studio" in labels, "the main menu has a Pose Studio entry (%s)" % str(labels))
	title._start_pose_studio()
	var game = null
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:   # the court loads on a thread: wait by the clock
		await process_frame
		game = current_scene
		if game and game.has_method("open_pose_studio_phone"): break
	_check(game != null and game.has_method("open_pose_studio_phone"), "the court loaded")
	if is_instance_valid(title): print("title status: ", title._status.text, " loading=", title._loading, " finishing=", title._finishing, " prewarm=", title._aim_prewarm_report)
	if game == null or not game.has_method("open_pose_studio_phone"):
		print("%d checks, %d failed" % [_checks, _fails]); quit(1); return
	var studio = null
	for i in 3000:
		await process_frame
		studio = game.pose_studio_phone
		if is_instance_valid(studio) and studio.is_ready and studio.phone_ui != null: break
	_check(is_instance_valid(studio) and studio.is_ready, "the phone Pose Studio opened by itself")
	_check(is_instance_valid(studio) and not is_instance_valid(studio._cover) or (is_instance_valid(studio) and studio._cover.is_queued_for_deletion()), "the opening cover is gone")
	_check(is_instance_valid(game.mobile_pose_editor) and not game.mobile_pose_editor._root.visible, "the old editor screen is hidden")
	_check(not has_meta("open_pose_studio"), "the request is used up")
	if is_instance_valid(studio) and studio.phone_ui != null:
		for i in 30: await process_frame
		studio.phone_ui._exit()
		for i in 120:
			await process_frame
			if current_scene != null and current_scene != game and str(current_scene.scene_file_path).ends_with("title.tscn"): break
		_check(current_scene != null and str(current_scene.scene_file_path).ends_with("title.tscn"), "leaving the studio returns to the main menu")
		_check(not paused, "the main menu is not paused")
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
