extends SceneTree
## Renders one inventory picture per equipment item into assets/equipment/icons/.
## Run: godot --path . -s tools/render_icons.gd --rendering-driver opengl3 --fixed-fps 60
const SIZE := 192
func _init():
	_run()
func _run():
	RenderingServer.render_loop_enabled = false
	var T = load("res://scripts/test_inventory.gd")
	var t = T.new()
	root.add_child(t)
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://assets/equipment/icons")
	var sv := SubViewport.new()
	sv.size = Vector2i(SIZE, SIZE)
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.95)
	env.ambient_light_energy = 0.75
	we.environment = env
	sv.add_child(we)
	for d in [[Vector3(-35, 35, 0), 1.0, Color(1.0, 0.95, 0.88)], [Vector3(-10, -120, 0), 0.7, Color(0.55, 0.85, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = d[0]
		l.light_energy = d[1]
		l.light_color = d[2]
		sv.add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sv.add_child(cam)
	var redo := OS.get_cmdline_user_args().has("all")
	for it in t.items:
		if not redo and FileAccess.file_exists("res://assets/equipment/icons/%s.png" % it["id"]):
			continue
		var files: Dictionary = it["files"]
		# rings are never drawn on the character, so their pictures are drawn here as plain bands
		var model: Node3D = _band(it["id"]) if it["slot"] == "ring" else t._load_glb(str(files.get("female", files.get("male", ""))))
		if model == null:
			print("MISSING ", it["id"])
			continue
		sv.add_child(model)
		var one_side: bool = it["slot"] in ["gloves", "wrist", "arm_armor"]
		var yaw := 0.55
		var turn := Basis(Vector3.UP, -yaw) 
		var lo := Vector3(1e9, 1e9, 1e9)
		var hi := -lo
		for m in model.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if String(mi.name).to_lower().begins_with("hair"):
				mi.visible = false
				continue
			for s in mi.mesh.get_surface_count():
				var vs: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				for v in vs:
					if one_side and v.x < 0.0: continue
					var p: Vector3 = turn * v
					lo = lo.min(p)
					hi = hi.max(p)
		var mid: Vector3 = (lo + hi) * 0.5
		var ext: Vector3 = hi - lo
		var centre: Vector3 = turn.inverse() * mid
		var pitch := 0.22
		var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		cam.size = maxf(maxf(ext.x, ext.y), 0.02) * 1.16
		cam.near = 0.01
		cam.position = centre + dir * 3.0
		cam.look_at(centre, Vector3.UP)
		# only one hand or arm: cut the other one out of the picture
		if one_side:
			for m in model.find_children("*", "MeshInstance3D", true, false):
				cam.near = 3.0 - 0.6
		RenderingServer.render_loop_enabled = true
		for k in 3: await process_frame
		await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png("res://assets/equipment/icons/%s.png" % it["id"])
		RenderingServer.render_loop_enabled = false
		model.free()
	# head pictures for the Explorer 01 / 02 switch
	for g in ["m", "f"]:
		var body: Node3D = t._load_glb("base_%s.glb.gz" % g)
		sv.add_child(body)
		var top := 0.0
		for m in body.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, m.mesh.get_aabb().end.y)
		var centre := Vector3(0, top - 0.15, 0)
		cam.size = 0.36
		cam.near = 0.01
		cam.position = centre + Vector3(0.35, 0.05, 0.94).normalized() * 3.0
		cam.look_at(centre, Vector3.UP)
		RenderingServer.render_loop_enabled = true
		for k in 3: await process_frame
		await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png("res://assets/equipment/icons/_explorer_%s.png" % g)
		RenderingServer.render_loop_enabled = false
		body.free()
	print("icons done ", t.items.size())
	quit()

func _band(id: String) -> Node3D:
	var col := Color(0.82, 0.84, 0.88)
	var rough := 0.22
	var metal := 0.75
	var radii := [[0.0090, 0.0108, 0.0]]
	if id.contains("stackable"):
		radii = [[0.0092, 0.0102, -0.0026], [0.0092, 0.0102, 0.0], [0.0092, 0.0102, 0.0026]]
	elif id.contains("copper"):
		col = Color(0.92, 0.55, 0.36)
	elif id.contains("silicone"):
		col = Color(0.20, 0.45, 0.55)
		rough = 0.85
		metal = 0.0
	elif id.contains("tungsten"):
		col = Color(0.40, 0.43, 0.47)
		radii = [[0.0088, 0.0118, 0.0]]
	elif id.contains("titanium"):
		col = Color(0.66, 0.66, 0.70)
		rough = 0.45
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metal
	mat.roughness = rough
	mat.rim_enabled = true
	mat.rim = 0.4
	var root_node := Node3D.new()
	for r in radii:
		var torus := TorusMesh.new()
		torus.inner_radius = r[0]
		torus.outer_radius = r[1]
		torus.rings = 96
		torus.ring_segments = 32
		var arrays := torus.surface_get_arrays(0) if torus.get_surface_count() > 0 else torus.get_mesh_arrays()
		var turned := Basis(Vector3.RIGHT, deg_to_rad(68.0))
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in verts.size():
			verts[i] = turned * (verts[i] + Vector3(0, r[2], 0))
			norms[i] = turned * norms[i]
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_TANGENT] = null
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		root_node.add_child(mi)
	return root_node
