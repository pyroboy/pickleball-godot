extends SceneTree
## Native crowd twin check: PickleCrowd.write (native/src/pickle_crowd.cpp) against the script's
## People.solve + CardBatch.write (scripts/environment/env_people.gd) on random people: every
## arm preset (and raw arm pairs), every posture seated and standing, walking phases, hidden
## people, camera all round. Compares card corners, UVs, the view cells kept for hysteresis and
## the joints the props read.
## Run: godot --headless --path . -s tools/crowd_native_test.gd

func _initialize() -> void:
	var People = load("res://scripts/environment/env_people.gd")
	if not ClassDB.class_exists(&"PickleCrowd"):
		print("CROWD NATIVE: no PickleCrowd in the library (build with tools/build_native.sh)")
		quit(1)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var holder := Node3D.new()
	var n_people := 40
	var batch = People.CardBatch.new(holder, n_people)
	var native = People.native_batch(batch, n_people)
	var arm_keys: Array = People.ARMS.keys()
	var postures: Array = People.POSTURES.keys()
	var worst_v := 0.0
	var worst_uv := 0.0
	var worst_j := 0.0
	var cell_miss := 0
	var checks := 0
	var people: Array = []
	for i in n_people:
		var seated := rng.randf() < 0.5
		var p: Dictionary = People.new_person(Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-30, -10)), rng.randf() * TAU, seated, rng.randi() % 20, rng.randf_range(0.85, 1.1))
		people.append(p)
	for round in 150:
		var cam := Vector3(rng.randf_range(-15, 15), rng.randf_range(1, 14), rng.randf_range(-5, 25))
		for i in n_people:
			var p: Dictionary = people[i]
			p.yaw = float(p.yaw) + rng.randf_range(-0.6, 0.6)
			p.lean = rng.randf_range(-0.3, 0.3)
			p.head_yaw = rng.randf_range(-0.8, 0.8)
			p.head_pitch = rng.randf_range(-0.4, 0.4)
			p.bounce = rng.randf_range(0.0, 0.08)
			p.sway = rng.randf_range(-0.05, 0.05)
			p.posture = postures[rng.randi() % postures.size()]   # mismatched ones fall back
			p.walk = -1.0 if bool(p.seated) or rng.randf() < 0.5 else rng.randf() * TAU
			p.visible = rng.randf() > 0.05
			for key in ["arm_l", "arm_r"]:
				if rng.randf() < 0.15:
					p[key] = [Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)), Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))]
				else: p[key] = arm_keys[rng.randi() % arm_keys.size()]
			var cells_before: Dictionary = (p.cells as Dictionary).duplicate()
			var j: Dictionary = People.solve(p, batch.extents(int(p.profile)))
			batch.write(i, p, j, cam)
			var cells_script: Dictionary = (p.cells as Dictionary).duplicate()
			p.cells = cells_before
			var jn: PackedVector3Array = native.write(i, p, cam)
			if p.cells != cells_script: cell_miss += 1
			p.cells = cells_script
			for k in 8:
				var want: Vector3 = [j.wr_r, j.el_r, j.wr_l, j.up, j.hip_l, j.fwd, j.sh_l, j.sh_r][k]
				worst_j = maxf(worst_j, want.distance_to(jn[k]))
			checks += 1
		var nv: PackedVector3Array = native.vertices()
		var nu: PackedVector2Array = native.uv_block()
		for v in batch.verts.size():
			worst_v = maxf(worst_v, batch.verts[v].distance_to(nv[v]))
			worst_uv = maxf(worst_uv, batch.uvs[v].distance_to(nu[v]))
	# timing, same inputs
	var cam := Vector3(0, 8, 16)
	var t0 := Time.get_ticks_usec()
	for r in 20:
		for i in n_people:
			var p: Dictionary = people[i]
			batch.write(i, p, People.solve(p, batch.extents(int(p.profile))), cam)
	var t_script := Time.get_ticks_usec() - t0
	t0 = Time.get_ticks_usec()
	for r in 20:
		for i in n_people: native.write(i, people[i], cam)
	var t_native := Time.get_ticks_usec() - t0
	var ok := worst_v < 0.0005 and worst_uv < 0.00001 and worst_j < 0.0005 and cell_miss == 0
	print("CROWD NATIVE %s: %d people solved, worst corner %.6f m, worst uv %.7f, worst joint %.6f m, view cells differ %d" % ["PASS" if ok else "FAIL", checks, worst_v, worst_uv, worst_j, cell_miss])
	print("CROWD NATIVE timing: script %.1f us / person, native %.1f us / person" % [float(t_script) / (20 * n_people), float(t_native) / (20 * n_people)])
	holder.free()
	quit(0 if ok else 1)
