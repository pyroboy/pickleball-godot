extends SceneTree
## Plays an all-AI match with every serve hit as the Backhand serve (style 7) and reports how the
## serves ended. Run: godot --headless --path . --fixed-fps 60 -s tools/backhand_serve_play_smoke.gd -- --mobile-runtime --autoplay --doubles --seed=1 --perf-out=<file>
func _initialize() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var style: int = 7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--serve-style="): style = int(a.substr(14))
	for i in 5400:   # 90 s at 60 fps
		if game.get("game_serve") != null and game.game_serve.selected_serve_style != style:
			game.game_serve.selected_serve_style = style
		await process_frame
	print("serve style held at ", game.game_serve.selected_serve_style)
	quit(0)
