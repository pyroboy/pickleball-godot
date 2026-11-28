extends SceneTree
## The skirt's cloth alone on a recorded body motion (tools/skirt_bench.sh writes it: each frame's
## hips frame and thighs as the cards showed them), one step a frame, no rendering: a few seconds
## per variant of scripts/graphics/skirt_cloth.gd. Prints pops (a point's second difference in the
## hips' frame), depth in a thigh, points above the waistband, stretch.
## Run: godot --headless --path . -s tools/skirt_replay.gd -- --in=logs/skirt_bench/<name>_match.json [--from=F --to=F --dump --cloth=<variant.gd>]

func _initialize() -> void:
	var path := "logs/skirt_bench/base_match.json"
	var from_f := 0
	var to_f := 1 << 30
	var dump := false
	var cloth_path := "res://scripts/graphics/skirt_cloth.gd"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--in="): path = a.substr(5)
		if a.begins_with("--from="): from_f = int(a.substr(7))
		if a.begins_with("--to="): to_f = int(a.substr(5))
		if a == "--dump": dump = true
		if a.begins_with("--cloth="): cloth_path = a.substr(8)   # a variant of skirt_cloth.gd to try
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(path)).rows
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pixel_cards/cards_meta.json"))
	var S: GDScript = load(cloth_path)
	var cloth = S.new()
	cloth.build(meta.profiles.sunny.skirt)
	var started := false
	var prev: Array = []
	var pops := PackedFloat32Array()
	var deep := PackedFloat32Array()
	var above_max := 0
	var lifts := PackedFloat32Array()   # per frame: the hem's average rise over its rest height, cm (flying up)
	var stretch := 0.0
	for r in rows:
		if not r.has("body"): continue
		var v: Array = r.body
		var hips := Transform3D(Basis(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3(v[6], v[7], v[8])), Vector3(v[9], v[10], v[11]))
		var thighs: Array = []
		for k in range(12, v.size(), 6): thighs.append([Vector3(v[k], v[k + 1], v[k + 2]), Vector3(v[k + 3], v[k + 4], v[k + 5])])
		if not started:
			cloth.reset(hips)
			started = true
		else:
			cloth.sim_step(hips, thighs)
		var inv := hips.affine_inverse()
		var local := PackedVector3Array()
		for p in cloth.points(): local.append(inv * p)
		var pop := 0.0
		var worst_n := -1
		if prev.size() == 2:
			for n in range(S.COLS, local.size()):
				var d: float = (local[n] - 2.0 * prev[1][n] + prev[0][n]).length()
				if d > pop:
					pop = d
					worst_n = n
		prev.append(local)
		if prev.size() > 2: prev.pop_front()
		var f: int = int(r.f)
		if f < from_f or f > to_f: continue
		pops.append(pop * 1000.0)
		deep.append(cloth.deepest_in_body(hips, thighs) * 1000.0)
		var above := 0
		for n in range(S.COLS, local.size()):
			if local[n].y > local[0].y: above += 1
		above_max = maxi(above_max, above)
		var hem0: int = (S.ROWS - 1) * S.COLS
		var lift := 0.0
		for k in S.COLS: lift += (local[hem0 + k].y - cloth._rest[hem0 + k].y) / float(S.COLS)   # the whole hem's average: flying, not one column over a thigh
		lifts.append(lift * 100.0)
		stretch = maxf(stretch, cloth.worst_stretch())
		if dump and worst_n >= 0: print("f %d pop %.0f mm row %d col %d touched %d local %s" % [f, pop * 1000.0, worst_n / S.COLS, worst_n % S.COLS, cloth.touched()[worst_n], local[worst_n]])
	var sorted_p := pops.duplicate()
	sorted_p.sort()
	var sorted_d := deep.duplicate()
	sorted_d.sort()
	var over1 := 0
	var over5 := 0
	for x in pops:
		if x > 10.0: over1 += 1
		if x > 50.0: over5 += 1
	var n: int = pops.size()
	var sorted_l := lifts.duplicate()
	sorted_l.sort()
	var lifted := 0
	for x in lifts:
		if x > 5.0: lifted += 1
	print("REPLAY %d frames: pop median %.1f p95 %.1f max %.1f mm, >1 cm %d, >5 cm %d | deep p95 %.1f mm | above max %d | stretch %.3f | hem lift p95 %.1f max %.1f cm, frames over 5 cm %d" % [n, sorted_p[n / 2], sorted_p[int(0.95 * (n - 1))], sorted_p[-1], over1, over5, sorted_d[int(0.95 * (n - 1))], above_max, stretch, sorted_l[int(0.95 * (n - 1))], sorted_l[-1], lifted])
	cloth.free()
	quit()
