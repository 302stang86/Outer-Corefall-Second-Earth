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
		var model: Node3D = _band(it["id"]) if it["slot"] == "ring" and not it.get("icon_model", false) else _chain(it["id"]) if str(it["id"]).contains("chain") and it["slot"] == "neck" and not it.get("icon_front", false) else t._load_glb(str(files.get("female", files.get("male", ""))))
		if model == null:
			print("MISSING ", it["id"])
			continue
		sv.add_child(model)
		# modelled rings lie along the finger: turn the opening to the front, ornament on top, tipped to show it
		if it.get("icon_model", false):
			model.transform = Transform3D(Basis(Vector3.RIGHT, 0.85) * Basis(Vector3.UP, -PI / 2.0 + 0.18), Vector3.ZERO)
		var one_side: bool = it["slot"] in ["gloves", "wrist", "arm_armor"] and not it.get("shoulders_only", false)
		# which arm it is on: some pieces are only on the right one
		var side := 1.0
		if one_side:
			side = -1.0
			for m in model.find_children("*", "MeshInstance3D", true, false):
				for s in m.mesh.get_surface_count():
					for v in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
						if v.x > 0.0: side = 1.0
		var yaw := 0.55 * side
		if it.get("rear_icon", false): yaw += PI  # packs whose detail is on the back face
		var pitch := 0.22
		if it.get("icon_front", false):  # necklaces: face on and tipped down, so the whole loop reads
			yaw = 0.0
			pitch = 0.34
		var turn := Basis(Vector3.UP, -yaw)
		if it.get("icon_front", false): turn = Basis(Vector3.RIGHT, pitch) * turn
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
					if one_side and v.x * side < 0.0: continue
					var p: Vector3 = turn * (model.transform * v if it.get("icon_model", false) else (mi.transform * v if str(it["id"]).contains("chain") else v))   # chain links are placed by their own transforms
					lo = lo.min(p)
					hi = hi.max(p)
		var mid: Vector3 = (lo + hi) * 0.5
		var ext: Vector3 = hi - lo
		var centre: Vector3 = turn.inverse() * mid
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

# Necklaces are not drawn on the character, so their pictures are made here: interlocked links in a hanging loop.
func _chain(id: String) -> Node3D:
	var thick := id.contains("curb")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.65, 0.70) if thick else Color(0.86, 0.88, 0.92)
	mat.metallic = 0.75
	mat.roughness = 0.3
	var root_node := Node3D.new()
	var count := 46 if thick else 96
	var size := 0.0052 if thick else 0.0024
	for i in count:
		var a := TAU * i / count
		var at := Vector3(sin(a) * 0.07, -cos(a) * 0.085, 0)
		var along := Vector3(cos(a) * 0.07, sin(a) * 0.085, 0).normalized()
		var link := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = size * (0.55 if thick else 0.72)
		ring.outer_radius = size * 1.05
		link.mesh = ring
		link.material_override = mat
		var side := along.cross(Vector3.BACK).normalized()
		var normal := Vector3.BACK if i % 2 == 0 else (side * 0.9 + Vector3.BACK * 0.45).normalized()
		var x := (along - normal * along.dot(normal)).normalized()
		link.transform = Transform3D(Basis(x * 1.35, normal, x.cross(normal)), at)
		root_node.add_child(link)
	if not thick:
		var bead := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.0075
		ball.height = 0.015
		bead.mesh = ball
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.25, 0.55, 0.60)
		stone.roughness = 0.2
		bead.material_override = stone
		bead.position = Vector3(0, -0.092, 0)
		root_node.add_child(bead)
	return root_node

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
