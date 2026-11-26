extends SceneTree
## Body-shape defects in saved rally recordings (the phone's Documents/rallies/*.rally, pulled with
## `xcrun devicectl device copy from ... --source Documents/rallies`). A recording holds every
## joint of the four players per physics tick, from the serve to one second after the point: what
## really happened on the phone. This reads them with the game's own loader and lists the moments
## where a foot is far from its hip, the hips are low, or the trunk tilts far.
## Run: godot --headless --path . -s tools/rally_shape_report.gd -- --mobile-runtime --doubles --dir=logs/phone/rallies [--worst=8]
func _initialize() -> void:
	var dir := "logs/phone/rallies"
	var worst_n := 8
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="): dir = a.substr(6)
		if a.begins_with("--worst="): worst_n = int(a.substr(8))
	var game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game); current_scene = game
	for i in 90: await process_frame
	var hist = game.get("photo_history")
	if hist == null: print("RALLY no photo_history on the game"); quit(1); return
	hist._refresh_players()
	var names: Array = []
	for list in hist._joints:
		var row: Array = []
		for j in list:
			# Name each joint with its limb (LeftLeg / RightLeg ...), so a thigh is paired with its own foot.
			var limb := ""
			var up: Node = j
			while up != null and limb == "":
				if str(up.name) in ["LeftLeg", "RightLeg", "LeftArm", "RightArm"]: limb = str(up.name)
				up = up.get_parent()
			row.append(str(j.name) + "@" + limb)
		names.append(row)
	print("RALLY joints per player: ", names.map(func(r): return r.size()), "  player 0: ", names[0])
	var files: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".rally"): files.append(f)
	files.sort()
	var all_rows: Array = []
	for f in files:
		var data: Array = hist._load_rally(ProjectSettings.globalize_path("res://" + dir + "/" + f))
		if data.is_empty():
			print("RALLY %s: could not be read with this build's joint list" % f); continue
		var ticks: int = data.size()
		var worst_reach := 0.0; var low_hips := 9.0
		for t in ticks:
			var poses: Array = data[t][0]
			for p in poses.size():
				var idx := func(want: String, nth: int) -> int:
					var limb: String = ["LeftLeg", "RightLeg"][nth] if want in ["ThighPivot", "FootPivot", "ShinPivot"] else ""
					for k in names[p].size():
						if str(names[p][k]) == want + "@" + limb: return k
					return -1
				var hips_i: int = idx.call("HipsMesh", 0)
				var body_i: int = idx.call("BodyPivot", 0)
				var head_i: int = idx.call("HeadMesh", 0)
				var base: Vector3 = (poses[p][hips_i] as Transform3D).origin if hips_i >= 0 else (poses[p][body_i] as Transform3D).origin
				var reach := 0.0; var leg_angle := 0.0
				for leg in 2:
					var th: int = idx.call("ThighPivot", leg); var ft: int = idx.call("FootPivot", leg)
					if th < 0 or ft < 0: continue
					var v: Vector3 = (poses[p][ft] as Transform3D).origin - (poses[p][th] as Transform3D).origin
					var flat: float = Vector2(v.x, v.z).length()
					if flat > reach: reach = flat; leg_angle = rad_to_deg(v.angle_to(Vector3.DOWN))
				var tilt: float = rad_to_deg(((poses[p][head_i] as Transform3D).origin - base).angle_to(Vector3.UP)) if head_i >= 0 else 0.0
				var hip_y: float = (poses[p][idx.call("ThighPivot", 0)] as Transform3D).origin.y if idx.call("ThighPivot", 0) >= 0 else base.y
				worst_reach = maxf(worst_reach, reach); low_hips = minf(low_hips, hip_y)
				all_rows.append([f, t, ticks, p, reach, leg_angle, hip_y, tilt])
		print("RALLY %s: %.1f s, farthest foot from its hip %.2f m, lowest hip joint %.2f m" % [f, ticks / 30.0, worst_reach, low_hips])
	if all_rows.is_empty(): quit(); return
	var reaches: Array = all_rows.map(func(r): return float(r[4])); reaches.sort()
	print("RALLY all recordings: %d player-ticks | foot from hip median %.2f m, p99 %.2f, worst %.2f | over 0.65 m: %d ticks" % [all_rows.size(), reaches[reaches.size() / 2], reaches[int(reaches.size() * 0.99)], reaches[-1], reaches.filter(func(v): return v > 0.65).size()])
	all_rows.sort_custom(func(a, b): return float(a[4]) > float(b[4]))
	var shown: Dictionary = {}
	var n := 0
	for r in all_rows:
		var key: String = "%s/%d/%d" % [r[0], r[3], int(r[1]) / 20]
		if shown.has(key): continue
		shown[key] = true; n += 1
		if n > worst_n: break
		var from_end: float = (int(r[2]) - int(r[1])) / 30.0
		print("RALLY   worst: %s  player %d  at %.1f s (%.1f s before the recording ends%s)  foot %.2f m from hip, leg %.0f deg from straight down, hip joint at %.2f m, trunk %.0f deg" % [
			r[0], r[3], int(r[1]) / 30.0, from_end, ": after the point" if from_end <= 1.0 else "", r[4], r[5], r[6], r[7]])
	quit()
