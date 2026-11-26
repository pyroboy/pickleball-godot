extends SceneTree
## Do the shot styles reach the drawn swing? Plays an all-AI match and prints, per style, how
## many swing samples were built from the styled pose (held wind-up / wind-up side / contact /
## finish side) and how far the played Wind-up and Finish keys are from the contact pose's own.
## Run: godot --headless --path . --fixed-fps 60 -s tools/shot_style_play_check.gd -- --mobile-runtime --autoplay --doubles --seed=1
func _initialize() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var S = load("res://scripts/shot_style.gd")
	var seen: Dictionary = {}   # style key -> [contact pose id, wind-up key moved m, finish key moved m]
	for i in 7200:   # 120 s at 60 fps
		await process_frame
		if i % 2 == 0:
			for p in game.get_players():
				if p.ai_brain == null: continue
				var key: String = str(p.ai_brain.motion_context.get("style", ""))
				if key == "" or seen.has(key) or not S.STYLES.has(key) or int(S.STYLES[key][0]) < 0: continue
				var base = PostureLibrary.instance().get_def(int(p.ai_desired_posture))
				if base == null: continue
				var st = S.styled(base, key)
				seen[key] = [base.posture_id, st.charge_paddle_offset.distance_to(base.charge_paddle_offset), st.ft_paddle_offset.distance_to(base.ft_paddle_offset)]
	var total := 0
	print("style: samples built from the styled pose [held wind-up, wind-up side, contact, finish side]; keys moved vs the pose's own")
	for key in S.played:
		var c: Array = S.played[key]
		total += int(c[0]) + int(c[1]) + int(c[2]) + int(c[3])
		var moved: String = ("on pose %d: wind-up key %.0f cm, finish key %.0f cm" % [int(seen[key][0]), float(seen[key][1]) * 100.0, float(seen[key][2]) * 100.0]) if seen.has(key) else ""
		print("  %-16s held %4d  wind-up %4d  contact %4d  finish %4d   %s" % [key, int(c[3]), int(c[0]), int(c[1]), int(c[2]), moved])
	print("total styled swing samples: ", total)
	quit(0)
