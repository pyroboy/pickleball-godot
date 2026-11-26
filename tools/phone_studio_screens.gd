extends SceneTree
## Screenshots of the phone Pose Studio as it is drawn (needs a window: no --headless).
## Run: godot --path . --resolution 720x1560 -s tools/phone_studio_screens.gd -- --mobile-runtime [--out=logs/pose_studio_shots/name]
## Saves <out>_1_contact.png (a contact pose), _2_style.png (a style pose, Notes tab), _3_shot.png
## (Shot tab), _4_shot_scrolled.png, _5_drawer.png (pose list), _6_ring.png (a ring's options).
var _out := "logs/pose_studio_shots/now"

func _shot(name: String) -> void:
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s_%s.png" % [_out, name])

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.substr(6)
	var game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in 40: await process_frame
	game.open_pose_studio_phone()
	var studio = game.pose_studio_phone
	for i in 1500:
		if studio.get("engine") != null and is_instance_valid(studio.engine) and studio.get("is_ready") != false and studio.phone_ui != null: break
		await process_frame
	for i in 60: await process_frame
	var ui = studio.phone_ui
	ui._pick_pose("s13")
	for i in 40: await process_frame
	await _shot("1_contact")
	ui._pick_pose("s43")
	for i in 40: await process_frame
	await _shot("2_style")
	ui._tab = "shot"; ui._refresh_tabs()
	await _shot("3_shot")
	if ui._lower_scroll != null:
		ui._lower_scroll.scroll_vertical = 700
		await _shot("4_shot_scrolled")
		ui._lower_scroll.scroll_vertical = 0
	ui._toggle_drawer()
	await _shot("5_drawer")
	ui._toggle_drawer()
	# AutoPose handles: turn the head with its arrow and the right foot with its toe handle.
	var before_yaw: float = float(studio.engine._edit.head_yaw_deg)
	var pts: Dictionary = studio.autopose_solver().handle_points(studio.engine._preview.player)
	var began: Dictionary = studio.autopose_drag_begin("head_aim")
	if bool(began.get("ok", false)):
		var side: Vector3 = studio.engine._preview.player._get_forehand_axis()
		for step in 6: studio.autopose_drag_move(Vector3(pts["head_aim"]) + side * 0.06 * float(step + 1))
		studio.autopose_drag_end(true, "screens")
	print("head_aim drag: ", began.get("ok"), " head yaw ", before_yaw, " -> ", float(studio.engine._edit.head_yaw_deg))
	var foot_before: float = float(studio.engine._edit.right_foot_yaw_deg)
	pts = studio.autopose_solver().handle_points(studio.engine._preview.player)
	var toe: Dictionary = studio.autopose_drag_begin("right_toe")
	if bool(toe.get("ok", false)):
		var side2: Vector3 = studio.engine._preview.player._get_forehand_axis()
		for step in 8: studio.autopose_drag_move(Vector3(pts["right_toe"]) - side2 * 0.05 * float(step + 1))
		studio.autopose_drag_end(true, "screens")
	print("right_toe drag: ", toe.get("ok"), " foot yaw ", foot_before, " -> ", float(studio.engine._edit.right_foot_yaw_deg))
	var rig = null
	for n in studio.engine._preview.player.get_parent().get_children():
		if str(n.name).begins_with("PixelCards_"): rig = n
	if rig != null: print("shoe view cells: ", rig._shoe_cells, " body cell: ", rig._cells.get("body", -1))
	await _shot("7_head_and_foot_turned")
	if ui.has_method("_open_sheet"):
		ui._open_sheet("right_hand")
		await _shot("6_ring")
	quit(0)
