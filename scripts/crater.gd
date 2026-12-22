class_name Crater
extends Node3D
# Vespera Basin (Act 1). Only the crater the player is in is loaded. Call unload() when jumping away.
# Everything is placed from Map Vespera Basin v3 positions (feet).

const FT := 0.3048

var terrain: Terrain
var grass: GrassField
var shela: Npc
var rook: Npc
var survivors: Array = []
var wreck_items: Dictionary = {}       # key -> Interactable
var spawn_point := Vector3.ZERO
var house_center := Vector3.ZERO
var shed_center := Vector3.ZERO
var door_hinge: Node3D
var door_body: StaticBody3D
var door_note: Interactable
var door_open := false
var door2_hinge: Node3D
var door2_body: StaticBody3D
var door2_note: Interactable
var shed_route: Array = []            # Shela's walk from her house to the workbench
var shed_spots: Array = []            # where she stands or paces once she is in the shed
var wreck_center := Vector3.ZERO
var examine_spots: Array = []         # {node: Interactable, text: String} set up by Landmarks; Main wires the text

func build(heightmap_path: String) -> void:
	terrain = Terrain.new()
	add_child(terrain)
	terrain.build(heightmap_path)
	grass = GrassField.new()
	grass.terrain = terrain
	add_child(grass)
	_build_water()
	_build_house()
	_build_shed()
	_build_survivor_houses()
	_build_ruins()
	_build_fence()
	_build_crops()
	_build_wreck()
	_build_trees()
	_build_people()
	Landmarks.build(self)

func unload() -> void:
	queue_free()

func ground(p_ft: Vector2) -> Vector3:
	var m := p_ft * FT
	return Vector3(m.x, terrain.height_at(m.x, m.y), m.y)

func _mat(c: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

var _no_vis := false   # true while a detailed model covers the shape: build the collision only

func _box(pos: Vector3, size: Vector3, color: Color, solid: bool = true, rot_y: float = 0.0, rot_x: float = 0.0) -> Node3D:
	# pos is the bottom center of the box.
	var holder: Node3D
	if solid:
		holder = StaticBody3D.new()
	else:
		holder = Node3D.new()
	holder.position = pos + Vector3(0, size.y * 0.5, 0)
	holder.rotation = Vector3(rot_x, rot_y, 0)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	mi.visible = not _no_vis
	holder.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		holder.add_child(cs)
	add_child(holder)
	return holder

func _build_water() -> void:
	var c := WorldData.POND_FT
	var base := terrain.height_at((c.x + 80.0) * FT, c.y * FT)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 50.0 * FT
	cm.bottom_radius = 50.0 * FT
	cm.height = 0.05
	mi.mesh = cm
	var m := _mat(Color(0.12, 0.3, 0.45, 0.85), 0.1)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.position = Vector3(c.x * FT, base - 0.25, c.y * FT)
	add_child(mi)

func _build_house() -> void:
	# Shela's house: 40 by 30 ft, door on the south wall, worn walls, boarded windows.
	var c := WorldData.SHELA_HOUSE_FT
	var g := ground(c)
	house_center = g
	var w := 40.0 * FT
	var d := 30.0 * FT
	var h := 3.0
	var t := 0.25
	var wall := Color(0.45, 0.38, 0.3)
	var model := ModelUtil.spawn("bld_shela_house")
	if model != null:
		model.position = g
		add_child(model)
		_no_vis = true
	# North wall has a gap for the kitchen back door (world x 3.05 to 4.55 from the house center).
	var kd_a := 3.05
	var kd_b := 4.55
	_box(g + Vector3((-w * 0.5 + kd_a) * 0.5, 0, -d * 0.5), Vector3(w * 0.5 + kd_a, h, t), wall)
	_box(g + Vector3((kd_b + w * 0.5) * 0.5, 0, -d * 0.5), Vector3(w * 0.5 - kd_b, h, t), wall)
	_box(g + Vector3(-w * 0.5, 0, 0), Vector3(t, h, d), wall)                       # west
	_box(g + Vector3(w * 0.5, 0, 0), Vector3(t, h, d), wall)                        # east
	var door := 1.5
	var seg := (w - door) * 0.5
	_box(g + Vector3(-(door * 0.5 + seg * 0.5), 0, d * 0.5), Vector3(seg, h, t), wall)   # south left
	_box(g + Vector3((door * 0.5 + seg * 0.5), 0, d * 0.5), Vector3(seg, h, t), wall)    # south right
	_box(g + Vector3(0, h - 0.1, 0), Vector3(w + 0.6, 0.3, d + 0.6), Color(0.3, 0.26, 0.22))   # roof and ceiling (underside at 2.9 m, the sheets sit on top)
	if model != null:
		# Rooms: partition walls and furniture colliders, soft lights per room.
		_no_vis = true
		for bx in HouseLayout.BOXES:
			_box(g + Vector3(bx[0], bx[1] - bx[4] * 0.5, bx[2]), Vector3(bx[3], bx[4], bx[5]), wall, true, bx[6])
		for lt in HouseLayout.LIGHTS:
			var rl := OmniLight3D.new()
			rl.position = g + Vector3(lt[0], lt[1], lt[2])
			rl.omni_range = lt[3]
			rl.light_energy = lt[4]
			rl.light_color = Color(1.0, 0.9, 0.75)
			rl.shadow_enabled = false
			add_child(rl)
		_no_vis = false
		spawn_point = g + Vector3(-3.3, 0.4, -1.0)
	else:
		_box(g + Vector3(0, 0, 0), Vector3(w - 0.5, 0.05, d - 0.5), Color(0.28, 0.2, 0.14), false)
		_box(g + Vector3(-w * 0.3, 0, -d * 0.3), Vector3(2.0, 0.5, 0.9), Color(0.5, 0.4, 0.35))
		var lamp := OmniLight3D.new()
		lamp.position = g + Vector3(0, 2.4, 0)
		lamp.omni_range = 14.0
		lamp.light_energy = 1.2
		lamp.light_color = Color(1.0, 0.8, 0.5)
		add_child(lamp)
		spawn_point = g + Vector3(-w * 0.3 + 0.0, 0.4, -d * 0.1)
	_no_vis = false
	_build_house_door(g, d, h)

func _build_shed() -> void:
	# Hurley's shed: 14 by 12 ft, door on the north side facing the house. Cracked workbench, half-built machines.
	var c := WorldData.SHELA_HOUSE_FT + Vector2(70.0, 50.0)
	var g := ground(c)
	shed_center = g
	var w := 14.0 * FT
	var d := 12.0 * FT
	var h := 2.6
	var t := 0.2
	var wall := Color(0.4, 0.34, 0.27)
	_box(g + Vector3(0, 0, d * 0.5), Vector3(w, h, t), wall)                    # south
	_box(g + Vector3(-w * 0.5, 0, 0), Vector3(t, h, d), wall)                   # west
	_box(g + Vector3(w * 0.5, 0, 0), Vector3(t, h, d), wall)                    # east
	var door := 1.2
	var seg := (w - door) * 0.5
	_box(g + Vector3(-(door * 0.5 + seg * 0.5), 0, -d * 0.5), Vector3(seg, h, t), wall)
	_box(g + Vector3((door * 0.5 + seg * 0.5), 0, -d * 0.5), Vector3(seg, h, t), wall)
	_box(g + Vector3(0, h, 0), Vector3(w + 0.5, 0.15, d + 0.5), Color(0.28, 0.24, 0.2))
	_box(g, Vector3(w - 0.3, 0.05, d - 0.3), Color(0.25, 0.19, 0.13), false)
	# Workbench: a door on legs, one leg missing so it leans.
	_box(g + Vector3(0.7, 0.0, 0.9), Vector3(1.6, 0.85, 0.7), Color(0.45, 0.33, 0.22), true, 0.0, 0.0)
	_box(g + Vector3(1.2, 0.0, 0.9), Vector3(0.1, 0.1, 0.6), Color(0.12, 0.1, 0.08), false)   # the gap where the leg was
	# Half-built machines along the west wall.
	_box(g + Vector3(-1.4, 0.0, 0.2), Vector3(0.9, 1.3, 0.9), Color(0.22, 0.24, 0.26))
	_box(g + Vector3(-1.4, 0.0, -0.9), Vector3(0.7, 0.8, 1.1), Color(0.26, 0.22, 0.18))
	_box(g + Vector3(-0.2, 0.0, 1.6), Vector3(1.0, 1.0, 0.6), Color(0.2, 0.22, 0.24))
	var lamp := OmniLight3D.new()
	lamp.position = g + Vector3(0, 2.0, 0)
	lamp.omni_range = 7.0
	lamp.light_energy = 0.9
	lamp.light_color = Color(1.0, 0.8, 0.5)
	add_child(lamp)
	# Shela's route: out of her door, along to the shed door, then to the bench.
	var hc := house_center
	shed_route = [hc + Vector3(0, 0, 3.2), hc + Vector3(0, 0, 6.2), Vector3(g.x, hc.y, g.z - 4.5), Vector3(g.x, g.y, g.z - 0.8), g + Vector3(0.7, 0.0, -0.1)]
	shed_spots = [g + Vector3(0.7, 0.0, -0.1), g + Vector3(-0.2, 0.0, -0.5)]

func _build_house_door(g: Vector3, d: float, h: float) -> void:
	# Two steel doors, front and kitchen back door. Both stay shut until Shela and the player have talked.
	var front := _make_door(g + Vector3(-0.75, 0, d * 0.5), 0.0, h)
	door_hinge = front[0]
	door_body = front[1]
	door_note = Interactable.new()
	door_note.prompt = "Door (talk to Shela first)"
	door_note.one_shot = false
	door_note.position = g + Vector3(0, 1.0, d * 0.5 - 0.9)
	add_child(door_note)
	var back := _make_door(g + Vector3(3.8 + 0.75, 0, -d * 0.5), PI, h)
	door2_hinge = back[0]
	door2_body = back[1]
	door2_note = Interactable.new()
	door2_note.prompt = "Kitchen door (talk to Shela first)"
	door2_note.one_shot = false
	door2_note.position = g + Vector3(3.8, 1.0, -d * 0.5 + 0.9)
	add_child(door2_note)

func _make_door(hinge_pos: Vector3, yaw: float, h: float) -> Array:
	var width := 1.5
	var hinge := Node3D.new()
	hinge.position = hinge_pos
	hinge.rotation.y = yaw
	add_child(hinge)
	var body := StaticBody3D.new()
	body.position = Vector3(width * 0.5, h * 0.5, 0)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, h, 0.12)
	mi.mesh = bm
	mi.material_override = _mat(Color(0.35, 0.24, 0.15))
	var door_model := ModelUtil.spawn("bld_shela_door")
	if door_model != null:
		mi.visible = false
		door_model.position = Vector3(0, -h * 0.5 + 1.075, 0)
		body.add_child(door_model)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, h, 0.3)
	cs.shape = bs
	body.add_child(cs)
	hinge.add_child(body)
	return [hinge, body]

func open_house_door() -> void:
	if door_open or door_hinge == null:
		return
	door_open = true
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(door_hinge, "rotation:y", deg_to_rad(-100.0), 1.2)
	tw.tween_callback(func(): door_body.get_child(1).set_deferred("disabled", true))
	if door_note != null:
		door_note.remove_from_group("interactable")
		door_note.queue_free()
		door_note = null
	if door2_hinge != null:
		var tw2 := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw2.tween_property(door2_hinge, "rotation:y", PI - deg_to_rad(100.0), 1.2)
		tw2.tween_callback(func(): door2_body.get_child(1).set_deferred("disabled", true))
	if door2_note != null:
		door2_note.remove_from_group("interactable")
		door2_note.queue_free()
		door2_note = null

func _build_survivor_houses() -> void:
	var c := WorldData.SURVIVORS_FT
	for off in [Vector2(-60, 70), Vector2(0, 80), Vector2(60, 70)]:
		var g := ground(c + off)
		_box(g, Vector3(6.0, 2.8, 5.0), Color(0.42, 0.36, 0.3))
		_box(g + Vector3(0, 2.8, 0), Vector3(6.6, 0.15, 5.6), Color(0.3, 0.26, 0.22))

func _build_ruins() -> void:
	# Ruined houses fill the east: broken wall pieces.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1203
	for i in 7:
		var p := Vector2(230.0 + rng.randf() * 320.0, 120.0 + rng.randf() * 200.0)
		var g := ground(p)
		var rot := rng.randf() * PI
		_box(g, Vector3(5.0, 1.0 + rng.randf() * 1.8, 0.3), Color(0.38, 0.33, 0.28), true, rot)
		_box(g + Vector3(2.0, 0, 2.0), Vector3(0.3, 0.8 + rng.randf() * 1.5, 4.0), Color(0.38, 0.33, 0.28), true, rot)

func _build_fence() -> void:
	# Old fence line: 900 ft east to west with one gap where the road passes. Low enough to jump.
	var z := WorldData.FENCE_Z_FT
	var gap_x := 60.0
	for seg in [[-450.0, gap_x - 8.0], [gap_x + 8.0, 450.0]]:
		var a: float = seg[0]
		var b: float = seg[1]
		var mid := (a + b) * 0.5
		var len_m := (b - a) * FT
		var n := int((b - a) / 10.0)
		var g := ground(Vector2(mid, z))
		_box(g + Vector3(0, 0.6, 0), Vector3(len_m, 0.12, 0.08), Color(0.35, 0.28, 0.2), true)
		for i in n + 1:
			var px := a + (b - a) * float(i) / float(max(n, 1))
			_box(ground(Vector2(px, z)), Vector3(0.12, 0.95, 0.12), Color(0.3, 0.24, 0.17), false)

func _build_crops() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.08, 0.6, 0.08)
	mm.mesh = bm
	var rows := 14
	var per := 40
	mm.instance_count = rows * per
	var i := 0
	var c := WorldData.FIELD_FT
	var size := WorldData.FIELD_SIZE_FT
	for r in rows:
		for k in per:
			var p := Vector2(c.x - size.x * 0.5 + 4.0 + float(k) * (size.x - 8.0) / per, c.y - size.y * 0.5 + 4.0 + float(r) * (size.y - 8.0) / rows)
			var g := ground(p)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(i) * 0.7), g + Vector3(0, 0.3, 0)))
			i += 1
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(Color(0.3, 0.24, 0.14))
	add_child(mi)

func _build_wreck() -> void:
	var c := WorldData.WRECK_FT
	var g := ground(c)
	wreck_center = g
	var metal := Color(0.32, 0.34, 0.37)
	var burnt := Color(0.12, 0.11, 0.1)
	_box(g + Vector3(0, 0.3, 0), Vector3(14.0, 3.2, 5.0), metal, true, 0.4, 0.06)         # fuselage
	_box(g + Vector3(-9.0, 0, 3.0), Vector3(6.0, 0.5, 3.0), burnt, true, 0.9)               # torn wing
	_box(g + Vector3(8.0, 0, -4.0), Vector3(3.0, 2.0, 2.0), burnt, true, 0.2)
	for i in 9:
		var a := float(i) * 0.7
		_box(g + Vector3(cos(a) * (6.0 + float(i % 3) * 3.0), 0, sin(a) * (5.0 + float(i % 4) * 3.0)), Vector3(1.0 + float(i % 3), 0.4 + float(i % 2) * 0.5, 1.2), metal if i % 2 == 0 else burnt, true, a)
	# Fallen team members: brief and respectful, shown as covered shapes.
	for off in [Vector3(-4.0, 0, 6.5), Vector3(-2.5, 0, 7.4), Vector3(5.0, 0, 6.0)]:
		_box(g + off, Vector3(1.8, 0.3, 0.6), Color(0.45, 0.44, 0.42), false, 0.5)
	# The clean hole punched through the wing from outside: black disc with a melted, glowing rim.
	var hole := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.45
	hm.bottom_radius = 0.45
	hm.height = 0.02
	hole.mesh = hm
	hole.material_override = _mat(Color(0.02, 0.02, 0.02))
	hole.position = g + Vector3(-9.0, 0.51, 3.0)
	add_child(hole)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.45
	tm.outer_radius = 0.62
	rim.mesh = tm
	var rm := _mat(Color(0.5, 0.2, 0.05))
	rm.emission_enabled = true
	rm.emission = Color(0.9, 0.35, 0.05)
	rm.emission_energy_multiplier = 0.6
	rim.material_override = rm
	rim.scale = Vector3(1, 0.12, 1)
	rim.position = g + Vector3(-9.0, 0.52, 3.0)
	add_child(rim)
	# Searchable items (E to search). Each sits outside the hull so it can be seen, with a small colored glow.
	_add_item("kit", "Search wreck: first aid kit", g + Vector3(-1.7, 0.4, 4.96), Color(0.85, 0.15, 0.15))
	_add_item("knife", "Search wreck: weapon", g + Vector3(3.0, 0.4, 4.0), Color(0.7, 0.7, 0.75))
	_add_item("radio", "Search wreck: radio", g + Vector3(7.74, 0.4, -1.97), Color(0.2, 0.6, 0.3))
	_add_item("device", "Dig out the buried case", g + Vector3(-6.0, 0.4, -2.5), Color(0.3, 0.9, 0.5))
	_add_item("ration", "Search wreck: rations", g + Vector3(0.5, 0.4, 4.4), Color(0.85, 0.7, 0.2))
	# The team. Brief and respectful: covered shapes you can examine.
	_add_spot("hale", "Examine the remains", g + Vector3(-4.0, 0.3, 6.5))
	_add_spot("park", "Examine the remains", g + Vector3(-2.5, 0.3, 7.4))
	# Warning light for the thin-air pocket.
	var lamp := OmniLight3D.new()
	lamp.position = g + Vector3(0, 4.0, 0)
	lamp.omni_range = 30.0
	lamp.light_color = Color(1.0, 0.4, 0.2)
	lamp.light_energy = 0.6
	add_child(lamp)

func _add_spot(key: String, prompt_text: String, pos: Vector3) -> Interactable:
	var it := Interactable.new()
	it.prompt = prompt_text
	it.position = pos
	add_child(it)
	wreck_items[key] = it
	return it

func _add_item(key: String, prompt_text: String, pos: Vector3, color: Color) -> void:
	var it := Interactable.new()
	it.prompt = prompt_text
	it.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.6, 0.36, 0.42)
	mi.mesh = bm
	var m := _mat(color)
	m.emission_enabled = true
	m.emission = color * 0.4
	mi.material_override = m
	it.add_child(mi)
	var glow := OmniLight3D.new()
	glow.position.y = 0.5
	glow.omni_range = 4.0
	glow.light_energy = 0.9
	glow.light_color = color
	it.add_child(glow)
	add_child(it)
	wreck_items[key] = it

func _spawn_npc(n: String, role: String, file: String, color: Color, p_ft: Vector2, face_pt: Vector3 = Vector3.ZERO) -> Npc:
	var npc := Npc.new().setup(n, role, file, color)
	npc.position = ground(p_ft) + Vector3(0, 0.1, 0)
	add_child(npc)
	if face_pt != Vector3.ZERO:
		npc.call_deferred("face", face_pt)
	return npc

func _build_people() -> void:
	shela = _spawn_npc("Shela", "Farmer", "shela-npc", Color(0.85, 0.55, 0.4), WorldData.SHELA_HOUSE_FT + Vector2(10, 8), spawn_point)
	var hc := house_center
	shela.wander_points = [hc + Vector3(2.0, 0, 1.5), hc + Vector3(4.0, 0, -2.5), hc + Vector3(0.5, 0, -3.0),
		hc + Vector3(-0.5, 0, 2.5), hc + Vector3(3.5, 0, 3.0), hc + Vector3(-3.5, 0, 3.0)]
	# Rook is by the cockpit, arguing with a loose panel.
	rook = _spawn_npc("Rook", "Scavenger", "rook", Color(0.55, 0.4, 0.25), WorldData.WRECK_FT + Vector2(17.2, 7.4), wreck_center + Vector3(3.5, 0, 0.2))
	rook.attackable = true
	rook.invulnerable_to_death = true
	rook.health = 40.0
	rook.max_health = 40.0
	var s := WorldData.SURVIVORS_FT
	survivors = [
		_spawn_npc("Hollis", "Older farmer", "hollis", Color(0.6, 0.55, 0.4), s + Vector2(-30, 30)),
		_spawn_npc("Brenna", "Builder", "brenna", Color(0.5, 0.5, 0.55), s + Vector2(0, 40)),
		_spawn_npc("Tobias", "Water keeper", "tobias", Color(0.35, 0.5, 0.6), WorldData.POND_FT + Vector2(65, 5)),
		_spawn_npc("Wren", "Former medic", "wren", Color(0.8, 0.8, 0.75), s + Vector2(35, 35)),
		_spawn_npc("Cade", "Night lookout", "cade", Color(0.2, 0.28, 0.22), s + Vector2(70, 20))
	]


func _build_trees() -> void:
	# Scattered oak-style trees on the crater floor, a few more around the farm pond.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2204
	var keep_clear: Array = [[WorldData.SHELA_HOUSE_FT, 90.0], [WorldData.SURVIVORS_FT, 110.0], [WorldData.WRECK_FT, 160.0], [WorldData.SHELA_HOUSE_FT + Vector2(80, 0), 60.0]]
	var spots: Array[Vector2] = []
	var tries := 0
	while spots.size() < 150 and tries < 3000:
		tries += 1
		var p: Vector2
		if spots.size() < 30:
			p = WorldData.POND_FT + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(70.0, 220.0)
		else:
			p = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (WorldData.FLOOR_RADIUS_FT - 120.0)
		if not terrain.grass_ok(p.x * FT, p.y * FT):
			continue
		var blocked := false
		for k in keep_clear:
			if p.distance_to(k[0]) < k[1]:
				blocked = true
				break
		for q in spots:
			if p.distance_to(q) < 28.0:
				blocked = true
				break
		if blocked:
			continue
		spots.append(p)
	var xforms: Array[Transform3D] = []
	var body := StaticBody3D.new()
	body.add_to_group("no_climb")      # trees cannot be climbed
	for p in spots:
		var m := p * FT
		var y := terrain.height_at(m.x, m.y)
		var sc := rng.randf_range(0.7, 1.25)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
		xforms.append(Transform3D(b, Vector3(m.x, y, m.y)))
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.4 * sc
		cyl.height = 3.0
		cs.shape = cyl
		cs.position = Vector3(m.x, y + 1.5, m.y)
		body.add_child(cs)
	add_child(body)
	var holder := Node3D.new()
	add_child(holder)
	TreeMaker.plant(holder, xforms)
