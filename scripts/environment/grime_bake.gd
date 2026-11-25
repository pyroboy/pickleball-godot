extends RefCounted
## Bakes the buildings' weathering into textures (visual only, 2026-11-25).
##
## shaders/env_toon.gdshader used to work the weathering out per pixel on every wall and
## roof, every frame (about ten layers of noise). It never changes and it only ever does
## "colour x M + A" to the lit wall colour, so M and A are drawn once at start-up into an
## atlas and the match reads them back: two texture reads per wall pixel. Sun bands, fog
## and the change of ends still work, because they act on the colour before and after.
##
## The building mesh carries each face's rectangle in the atlas in its second UV
## (env_mesh_kit.gd begin_atlas). The mesh is drawn flattened into that layout by
## shaders/env_grime_bake.gdshader, once for M and once for A.
## Skipped when nothing is drawn (headless bench) or with `-- --no-grime-bake`.

const BakeShader := preload("res://shaders/env_grime_bake.gdshader")
const Kit := preload("res://scripts/environment/env_mesh_kit.gd")
const MAX_HEIGHT := 4096


## Returns [M texture, A texture, atlas size], or [] when no bake is possible. Await it.
static func bake(host: Node, building: MeshInstance3D, height: int, grimy: ShaderMaterial) -> Array:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--no-grime-bake"): return []
	if height > MAX_HEIGHT: return []
	var t0 := Time.get_ticks_usec()
	var size := Vector2i(Kit.ATLAS_WIDTH, height)
	var views: Array = []
	for what in 2:
		var vp := SubViewport.new()
		vp.size = size
		vp.own_world_3d = true
		var world := World3D.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.5, 0.5, 0.5) if what == 0 else Color.BLACK   # M = 1, A = 0: no weathering
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		world.environment = env
		vp.world_3d = world
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var cam := Camera3D.new()
		cam.position = Vector3(0, 0, 10)
		vp.add_child(cam)
		var mat := ShaderMaterial.new()
		mat.shader = BakeShader
		mat.set_shader_parameter("atlas", Vector2(size))
		mat.set_shader_parameter("what", what)
		for key in ["grime_dirt", "grime_bare", "grime_rust"]: mat.set_shader_parameter(key, grimy.get_shader_parameter(key))
		var copy := MeshInstance3D.new()
		copy.mesh = building.mesh
		copy.material_override = mat
		copy.extra_cull_margin = 16384.0          # drawn in atlas space: never cull it
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vp.add_child(copy)
		host.add_child(vp)
		copy.global_transform = building.global_transform    # the pattern lives in world space
		cam.current = true
		views.append(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var out: Array = []
	for vp: SubViewport in views:
		if not is_instance_valid(vp): return []
		var img := vp.get_texture().get_image()
		vp.queue_free()
		if img == null or img.is_empty(): return []
		img.convert(Image.FORMAT_RGB8)
		for arg in OS.get_cmdline_user_args():      # debug: `-- --grime-bake-dump=<dir>` saves the atlases
			if arg.begins_with("--grime-bake-dump="): img.save_png("%s/%s_%s.png" % [arg.trim_prefix("--grime-bake-dump="), building.name, ["m", "a"][out.size()]])
		out.append(ImageTexture.create_from_image(img))
	out.append(Vector2(size))
	PerfMonitor.note("grime_bake", {"mesh": str(building.name), "ms": snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.1), "atlas": [size.x, size.y]})
	return out
