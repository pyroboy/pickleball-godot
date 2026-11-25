extends RefCounted
## Bakes the barangay floor into textures (visual only, 2026-11-25).
##
## shaders/env_floor.gdshader works the whole floor out per pixel every frame: a crack
## network, six layers of noise, old basketball lines. None of it ever changes, so it is
## drawn once at start-up, straight down, into two textures, and the match draws the floor
## with shaders/env_floor_baked.gdshader: one texture read per pixel. The pattern is made by
## the same shader, so the look is the same.
##
## Near: the slab and its surround at the shader's own 5 cm grid (one texel per pattern
## cell, read with nearest filtering). Far: the dirt and grass out to the far houses at
## 10 cm. Beyond that the floor is plain dirt under the distance fog.
## Colours: the bake material has gain 1 and no fog and the viewport has no tonemap. The
## renderer darkens dark tones a little when it writes them out, so the pattern shader
## pre-corrects what it writes (`bake_encode`); `-- --floor-bake-check` prints how close the
## baked floor is to the pattern (bytes, drawn the same way).
## Skipped when nothing is drawn (headless bench) or with `-- --no-floor-bake`.

const NEAR := Rect2(-20.0, -34.0, 40.0, 68.0)             # world x, z, size (m)
const NEAR_TEXEL := 0.05
const FAR := Rect2(-52.525, -76.525, 105.0, 153.0)        # texel centres on pattern cell centres
const FAR_TEXEL := 0.1


## Returns [near texture, far texture], or [] when no bake is possible. Await it.
static func bake(host: Node, floor_material: ShaderMaterial, encode := true) -> Array:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--no-floor-bake"): return []
	var t0 := Time.get_ticks_usec()
	var mat: ShaderMaterial = floor_material.duplicate()
	mat.set_shader_parameter("gain", 1.0)
	mat.set_shader_parameter("fog", Vector3.ZERO)
	mat.set_shader_parameter("flip", 1.0)
	mat.set_shader_parameter("bake_encode", 1.0 if encode else 0.0)
	var views: Array = []
	for spec in [[NEAR, NEAR_TEXEL], [FAR, FAR_TEXEL]]:
		var rect: Rect2 = spec[0]
		var vp := SubViewport.new()
		vp.size = Vector2i(roundi(rect.size.x / float(spec[1])), roundi(rect.size.y / float(spec[1])))
		vp.own_world_3d = true
		var world := World3D.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		world.environment = env
		vp.world_3d = world
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.size = rect.size.y
		cam.near = 0.1
		cam.far = 20.0
		cam.position = Vector3(rect.get_center().x, 10.0, rect.get_center().y)
		cam.rotation.x = -PI * 0.5      # straight down: image right = +x, image down = +z
		vp.add_child(cam)
		var plane := MeshInstance3D.new()
		var mesh := PlaneMesh.new()
		mesh.size = rect.size + Vector2(2.0, 2.0)
		plane.mesh = mesh
		plane.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
		plane.material_override = mat
		vp.add_child(plane)
		host.add_child(vp)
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
		out.append(ImageTexture.create_from_image(img))     # no mipmaps: nearest, one texel per cell
	PerfMonitor.note("floor_bake", {"ms": snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.1)})
	return out
