# Makes assets/weapon_icons/*.png from the weapon models. Run in Godot with -s; a display is needed.
extends SceneTree
const G = preload("res://scripts/tw_guns.gd")
func _init(): _run()
func _run():
	await process_frame
	var sv := SubViewport.new(); sv.size = Vector2i(960, 480); sv.transparent_bg = true; sv.own_world_3d = true; sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(sv)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0,0,0,0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.75,.8,.9); e.ambient_light_energy = .75; we.environment = e; sv.add_child(we)
	for a in [[Vector3(-35, -60, 0), 1.25], [Vector3(-10, -140, 0), .5]]:
		var l := DirectionalLight3D.new(); l.rotation_degrees = a[0]; l.light_energy = a[1]; sv.add_child(l)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; sv.add_child(c); c.current = true
	for id in G.GUNS.keys() + G.MELEE.keys():
		var hand: bool = G.MELEE.has(id)
		var m: Node3D = load("res://assets/models/%s.glb" % (("weapon_" + id.to_lower()) if hand else G.GUNS[id]["model"])).instantiate(); sv.add_child(m)
		for n in ["Shell", "Loader"]:
			var q = m.find_child(n, true, false)
			if q: q.visible = false
		if hand: m.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
		var b := AABB(); var first := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree(): continue
			var x: AABB = mi.global_transform * mi.get_aabb(); b = x if first else b.merge(x); first = false
		var k := b.get_center(); c.size = maxf(b.size.y, b.size.z / 2.0) * 1.08
		c.global_position = k + Vector3(-3, 0, 0); c.look_at(k)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(480, 240, Image.INTERPOLATE_LANCZOS); im.save_png("res://assets/weapon_icons/%s.png" % id)
		m.free()
	print("CHECK done"); quit()
