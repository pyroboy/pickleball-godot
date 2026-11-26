extends SceneTree
## Headless tests of the AutoPose additions in the real phone Pose Studio: guide arrows, the head
## direction handle, and shoes that follow their own foot. Saves nothing.
## Run: godot --headless --path . --fixed-fps 60 -s tools/autopose_handles_tests.gd -- --mobile-runtime
var _fails := 0
var _checks := 0
func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _initialize() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game); current_scene = game
	for i in 30: await process_frame
	game.open_pose_studio_phone()
	var studio = game.pose_studio_phone
	for i in 1500:
		if studio.get("engine") != null and is_instance_valid(studio.engine) and studio.get("is_ready") != false and studio.phone_ui != null: break
		await process_frame
	for i in 40: await process_frame
	studio.phone_ui._pick_pose("s13")
	for i in 30: await process_frame
	var player = studio.engine._preview.player
	var solver = studio.autopose_solver()
	# Guide arrows.
	var ids: Array = []
	var bad := 0
	for g in solver.guide_arrows(player):
		ids.append(str(g.id))
		var length: float = Vector3(g.from).distance_to(Vector3(g.to))
		if absf(length - solver.GUIDE_M) > 0.001 or not Vector3(g.to).is_finite(): bad += 1
	for want in ["right_elbow", "left_elbow", "right_knee", "left_knee", "right_shoulder", "left_shoulder", "right_hip", "left_hip"]:
		_check(want in ids, "guide arrow for the " + want.replace("_", " "))
	_check("right_wrist" in ids or "left_wrist" in ids, "guide arrow for the paddle hand's wrist")
	_check(bad == 0, "every arrow is %.0f cm long" % (solver.GUIDE_M * 100.0))
	var pts: Dictionary = solver.handle_points(player)
	var forward: Vector3 = player._get_forward_axis()
	for g in solver.guide_arrows(player):
		if str(g.id) == "right_shoulder": _check((Vector3(g.to) - Vector3(g.from)).dot(forward) > 0.0, "the chest arrow points the way the player faces")
		if str(g.id) == "right_knee": _check((Vector3(g.to) - Vector3(g.from)).dot(forward) > 0.0, "the knee arrow points forward (knees bend forward)")
	# Joint checks: every arrow has a level and a sentence; a locked-straight arm turns red.
	var checks: Dictionary = studio.autopose_joint_checks()
	var missing: Array = []
	for g in solver.guide_arrows(player):
		if not checks.has(str(g.id)): missing.append(str(g.id))
	_check(missing.is_empty(), "every guide arrow has a check (missing %s)" % str(missing))
	_check(int(checks.right_knee[0]) in [0, 1, 2] and str(checks.right_knee[1]).begins_with("knee bent"), "the knee check reads: " + str(checks.right_knee[1]))
	_check(str(checks.right_wrist[1]).contains("wrist bent"), "the wrist check reads: " + str(checks.right_wrist[1]))
	var fake: Dictionary = solver.joint_checks(player, "s13", 0, true)
	_check(fake.has("right_shoulder") and str(fake.right_shoulder[1]).contains("from the hips"), "at the wind-up the shoulders are judged on coil: " + str(fake.right_shoulder[1]))
	var stance: Dictionary = solver.joint_checks(player, "b04", 1, false)
	_check(int(stance.right_elbow[0]) == 0, "a body stance is not judged on swing rules")
	# Paddle face: an arrow from the paddle head toward the net and a forehand / backhand reading.
	var face: Dictionary = solver.paddle_face(player)
	_check(not face.is_empty() and is_equal_approx(Vector3(face.from).distance_to(Vector3(face.to)), solver.FACE_ARROW_M), "the paddle has a face arrow")
	_check((Vector3(face.to) - Vector3(face.from)).dot(forward) >= 0.0, "it points along the face that is toward the net")
	_check(face.has("forehand_to") and face.has("backhand_to") and (Vector3(face.forehand_to) - Vector3(face.from)).dot(Vector3(face.backhand_to) - Vector3(face.from)) < 0.0, "one arrow out of each face, pointing opposite ways")
	_check((Vector3(face.forehand_to) - Vector3(face.from)).dot(Vector3(face.palm)) > 0.0, "the forehand arrow is on the palm's side")
	_check(str(face.label) in ["FOREHAND", "BACKHAND"], "the face is read as " + str(face.label) + " (palm dot %.2f)" % float(face.palm_dot))
	_check(checks.has("paddle") and str(checks.paddle[1]).contains("face to the net"), "the paddle check reads: " + str(checks.get("paddle", ["", ""])[1]))
	var as_backhand: Dictionary = solver.joint_checks(player, "s13", 1, true, 1 if str(face.label) == "FOREHAND" else 0)
	_check(int(as_backhand.paddle[0]) == 1 and str(as_backhand.paddle[1]).contains("stroke"), "the wrong face for the stroke turns it amber: " + str(as_backhand.paddle[1]))
	var rig_head = null
	for n in player.get_parent().get_children():
		if str(n.name).begins_with("PixelCards_"): rig_head = n
	# Head direction handle.
	_check(pts.has("head_aim") and is_equal_approx(Vector3(pts.head_aim).distance_to(Vector3(pts.head)), solver.HEAD_AIM_M), "the head handle sits %.0f cm in front of the head" % (solver.HEAD_AIM_M * 100.0))
	studio.set_autopose_look(true)
	var yaw0: float = float(studio.engine._edit.head_yaw_deg)
	var torso0: float = float(studio.engine._edit.torso_yaw_deg)
	var began: Dictionary = studio.autopose_drag_begin("head_aim")
	_check(bool(began.get("ok", false)), "the head handle can be dragged")
	_check(not studio.autopose_look, "dragging it turns Look off")
	var side: Vector3 = player._get_forehand_axis()
	for step in 6: studio.autopose_drag_move(Vector3(pts.head_aim) + side * 0.05 * float(step + 1))
	studio.autopose_drag_end(true, "test")
	for i in 5: await process_frame
	_check(absf(float(studio.engine._edit.head_yaw_deg) - yaw0) > 15.0, "the head turned (%.0f -> %.0f deg)" % [yaw0, float(studio.engine._edit.head_yaw_deg)])
	_check(is_equal_approx(float(studio.engine._edit.torso_yaw_deg), torso0), "the chest did not move")
	var after: Dictionary = solver.handle_points(player)
	_check((Vector3(after.head_aim) - Vector3(after.head)).dot(side) > 0.1, "the face now points toward the drag")
	for i in 10: await process_frame
	_check(rig_head != null and int(rig_head._cells.get("head", -1)) != int(rig_head._cells.get("torso", -2)), "the head's drawing turned away from the chest's (view cell %s, chest %s)" % [str(rig_head._cells.get("head")), str(rig_head._cells.get("torso"))])
	_check(studio.undo(), "one undo step takes it back")
	for i in 5: await process_frame
	_check(absf(float(studio.engine._edit.head_yaw_deg) - yaw0) < 0.01, "head yaw restored")
	# Shoes follow their own foot.
	var rig = null
	for n in player.get_parent().get_children():
		if str(n.name).begins_with("PixelCards_"): rig = n
	_check(rig != null and rig._shoe_nodes.size() == 2, "the card rig knows both shoes")
	if rig != null:
		for i in 10: await process_frame
		var cell0: int = int(rig._shoe_cells[0])
		var foot0: float = float(studio.engine._edit.right_foot_yaw_deg)
		pts = solver.handle_points(player)
		var toe: Dictionary = studio.autopose_drag_begin("right_toe")
		_check(bool(toe.get("ok", false)), "the toe handle can be dragged")
		for step in 8: studio.autopose_drag_move(Vector3(pts.right_toe) - side * 0.05 * float(step + 1))
		studio.autopose_drag_end(true, "test")
		for i in 10: await process_frame
		var turned: float = absf(wrapf(float(studio.engine._edit.right_foot_yaw_deg) - foot0, -180.0, 180.0))
		_check(turned > 30.0, "the foot turned %.0f deg" % turned)
		_check(int(rig._shoe_cells[0]) != cell0, "the right shoe's drawing turned with it (view cell %d -> %d)" % [cell0, int(rig._shoe_cells[0])])
		var steps: int = absi(wrapi(int(rig._shoe_cells[0]) - cell0, -8, 8))
		_check(absf(float(steps) * 22.5 - turned) <= 34.0, "by about the same angle (%d cells of 22.5 deg for %.0f deg)" % [steps, turned])
		_check(int(rig._shoe_cells[1]) == int(rig._shoe_cells[1]) and studio.undo(), "undo")
	# Pointing the paddle: with the hand pinned, the tip can be dragged into line with the forearm
	# on a backhand pose (it used to stall 30 cm short on Mid-Low Backhand).
	studio.phone_ui._pick_pose("s14")
	for i in 25: await process_frame
	studio.set_stage(0)
	for i in 15: await process_frame
	player = studio.engine._preview.player
	studio.set_autopose_pin("right_hand", true)
	pts = solver.handle_points(player)
	var hand: Vector3 = pts.right_hand
	var fore: Vector3 = (hand - Vector3(pts.right_elbow)).normalized()
	var tip0: Vector3 = pts.paddle_tip
	var goal: Vector3 = hand + fore * (tip0 - hand).length()
	var angle0: float = rad_to_deg(fore.angle_to((tip0 - hand).normalized()))
	_check(bool(studio.autopose_drag_begin("paddle_tip").get("ok", false)), "the paddle tip can be dragged at the wind-up")
	for step in 40: studio.autopose_drag_move(tip0.lerp(goal, float(step + 1) / 40.0))
	studio.autopose_drag_end(true, "test")
	for i in 10: await process_frame
	var end_pts: Dictionary = solver.handle_points(player)
	var fore1: Vector3 = (Vector3(end_pts.right_hand) - Vector3(end_pts.right_elbow)).normalized()
	var angle1: float = rad_to_deg(fore1.angle_to((Vector3(end_pts.paddle_tip) - Vector3(end_pts.right_hand)).normalized()))
	_check(angle1 < 20.0 and angle0 > 45.0, "the paddle lines up with the forearm (%.0f deg -> %.0f deg)" % [angle0, angle1])
	_check(Vector3(end_pts.right_hand).distance_to(hand) < 0.01, "the pinned hand stayed put (moved %.1f cm)" % (Vector3(end_pts.right_hand).distance_to(hand) * 100.0))
	studio.undo()
	# At Contact: pinning the paddle hand must not pin the paddle tip (once the Contact paddle is unlocked).
	studio.set_stage(1)
	for i in 15: await process_frame
	studio.set_gameplay_edit(false)
	studio.reset_autopose_pins()
	_check(studio.autopose_pinned("right_hand") and studio.autopose_pinned("paddle_tip"), "Gameplay edit off: the whole Contact paddle is locked")
	_check(not bool(studio.set_autopose_pin("right_hand", false).get("ok", true)), "and cannot be unpinned without Gameplay edit")
	studio.set_gameplay_edit(true)
	_check(not studio.autopose_pinned("right_hand") and not studio.autopose_pinned("paddle_tip"), "unlocked: hand and tip are both free")
	_check(bool(studio.set_autopose_pin("right_hand", true).get("ok", false)) and studio.autopose_pinned("right_hand"), "the hand can be pinned on its own")
	_check(not studio.autopose_pinned("paddle_tip") and not studio.autopose_pinned("paddle_edge_a"), "pinning the hand leaves the paddle tip and edges free")
	_check(studio.autopose_lock_reason("paddle_tip") == "", "the tip is not locked")
	pts = solver.handle_points(player)
	var c_hand: Vector3 = pts.right_hand
	var c_tip: Vector3 = pts.paddle_tip
	var c_fore: Vector3 = (c_hand - Vector3(pts.right_elbow)).normalized()
	var c_goal: Vector3 = c_hand + (c_tip - c_hand).normalized().slerp(c_fore, 0.6) * (c_tip - c_hand).length()
	_check(bool(studio.autopose_drag_begin("paddle_tip").get("ok", false)), "the tip can be dragged at Contact with the hand pinned")
	for step in 30: studio.autopose_drag_move(c_tip.lerp(c_goal, float(step + 1) / 30.0))
	studio.autopose_drag_end(true, "test")
	for i in 10: await process_frame
	var c_end: Dictionary = solver.handle_points(player)
	_check(Vector3(c_end.paddle_tip).distance_to(c_tip) > 0.08, "the tip moved %.0f cm" % (Vector3(c_end.paddle_tip).distance_to(c_tip) * 100.0))
	_check(Vector3(c_end.right_hand).distance_to(c_hand) < 0.012, "the pinned hand held (moved %.1f cm)" % (Vector3(c_end.right_hand).distance_to(c_hand) * 100.0))
	studio.undo()
	_check(bool(studio.set_autopose_pin("paddle_tip", true).get("ok", false)) and studio.autopose_pinned("paddle_tip") and studio.autopose_pinned("right_hand"), "the tip can be pinned too, separately")
	studio.set_autopose_pin("paddle_tip", false)
	_check(not studio.autopose_pinned("paddle_tip") and studio.autopose_pinned("right_hand"), "and freed again without freeing the hand")
	studio.set_gameplay_edit(false)
	_check(studio.autopose_pinned("paddle_tip") and studio.autopose_pinned("right_hand"), "Gameplay edit off locks the whole Contact paddle again")
	studio.reset_autopose_pins()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
