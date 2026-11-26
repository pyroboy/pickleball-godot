extends SceneTree
## A/B captures of the opponents' shoes on one frozen frame: drawn from each foot's own direction
## (now) and from the body's facing (before build 156). Needs a window.
## Run: godot --path . --resolution 720x1280 -s tools/shoe_view_shots.gd -- --mobile-runtime --autoplay --doubles --seed=1 [--who=1] [--at=7.0]
var _game; var _t := 0.0; var _done := false; var _who := 1; var _at := 7.0
class D extends Node:
	var b
	func _process(d): b._tick(d)
func _initialize():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): _who = int(a.substr(6))
		if a.begins_with("--at="): _at = float(a.substr(5))
	_game = load("res://scenes/game.tscn").instantiate(); root.add_child.call_deferred(_game)
	var d := D.new(); d.b = self; d.process_mode = Node.PROCESS_MODE_ALWAYS; root.add_child.call_deferred(d)
func _tick(delta):
	if _done: return
	_t += delta
	if current_scene != _game and _game.is_inside_tree(): current_scene = _game
	if _t < _at: return
	_done = true
	_shots()
func _shots():
	var Rig = load("res://scripts/graphics/pixel_card_rig.gd")
	var p = _game.get_player_by_actor_id(_who)
	paused = true
	var cam := Camera3D.new(); root.add_child(cam)
	var toward_net: Vector3 = Vector3(0, 0, -signf(p.global_position.z))
	cam.global_position = p.global_position + toward_net * 3.2 + Vector3(1.4, 0.9, 0.0)
	cam.look_at(p.global_position + Vector3(0, -0.45, 0)); cam.fov = 34.0; cam.current = true
	for mode in [["toes_on_floor", 1.0], ["before", 0.0]]:
		for q in _game.get_players():
			var r2 = q.get_parent().get_node_or_null("PixelCards_%d" % q.get_instance_id())
			if r2 != null: r2._card_param("floor_lift", float(mode[1]))
		paused = false
		for i in 3: await process_frame
		paused = true
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("logs/pose_studio_shots/shoes_p%d_%s.png" % [_who, mode[0]])
		var rig = p.get_parent().get_node_or_null("PixelCards_%d" % p.get_instance_id())
		print("SHOTS player %d (%s): shoe view cells %s, body cell %s, foot joints at y %.3f / %.3f" % [_who, mode[0], str(rig._shoe_cells), str(rig._cells.get("body")), p.right_leg_node.foot_pivot.global_position.y, p.left_leg_node.foot_pivot.global_position.y])
	quit()
