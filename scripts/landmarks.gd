class_name Landmarks
extends RefCounted
# Things to see along the walk: roadside wrecks and signs, rock clusters, the crash debris trail that
# leads to the wreck, and three small ruined-house scenes. Placed in feet like the rest of Vespera Basin.

const FT := 0.3048

static func build(c: Crater) -> void:
	_roadside(c)
	_rocks(c)
	_debris_trail(c)
	_ruin_scenes(c)

# ------------------------------------------------------------------ helpers
static func _mat(col: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

static func _grp(c: Crater, p_ft: Vector2, yaw := 0.0) -> Node3D:
	var g := Node3D.new()
	g.position = c.ground(p_ft)
	g.rotation.y = yaw
	c.add_child(g)
	return g

static func _b(parent: Node3D, pos: Vector3, size: Vector3, col: Color, solid := false, rot := Vector3.ZERO) -> Node3D:
	var h: Node3D = StaticBody3D.new() if solid else Node3D.new()
	h.position = pos
	h.rotation = rot
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col)
	h.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		h.add_child(cs)
	parent.add_child(h)
	return h

static func _cyl(parent: Node3D, pos: Vector3, r: float, height: float, col: Color, solid := false, rot := Vector3.ZERO) -> Node3D:
	var h: Node3D = StaticBody3D.new() if solid else Node3D.new()
	h.position = pos
	h.rotation = rot
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = height
	mi.mesh = cm
	mi.material_override = _mat(col)
	h.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = height
		cs.shape = sh
		h.add_child(cs)
	parent.add_child(h)
	return h

static func _note(c: Crater, parent: Node3D, pos: Vector3, prompt: String, text: String) -> void:
	var it := Interactable.new()
	it.prompt = prompt
	it.one_shot = false
	it.position = pos
	parent.add_child(it)
	c.examine_spots.append({"node": it, "text": text})

static func _sign(c: Crater, p_ft: Vector2, yaw: float, text: String) -> void:
	var g := _grp(c, p_ft, yaw)
	TwProps.tag(g, "tw_sign")
	var wood := Color(0.32, 0.25, 0.17)
	_b(g, Vector3(0, 0.9, 0), Vector3(0.12, 1.8, 0.12), wood, true)
	_b(g, Vector3(0, 1.55, 0.07), Vector3(1.5, 0.8, 0.06), Color(0.42, 0.34, 0.24), false, Vector3(0, 0, 0.05))
	var l := Label3D.new()
	l.text = text
	l.font_size = 32
	l.pixel_size = 0.0045
	l.modulate = Color(0.1, 0.08, 0.05)
	l.position = Vector3(0, 1.55, 0.11)
	g.add_child(l)

# ------------------------------------------------------------------ the road
static func _roadside(c: Crater) -> void:
	var burnt := Color(0.1, 0.09, 0.08)
	var rust := Color(0.38, 0.22, 0.14)
	# Welcome sign near the house
	_sign(c, Vector2(-150.0, 880.0), 0.3, "VESPERA BASIN\nWATER AT THE POND\nASK BEFORE YOU DRAW")
	# Burned tractor
	var t := _grp(c, Vector2(-68.0, 560.0), 0.7)
	TwProps.tag(t, "tw_tractor")
	_b(t, Vector3(0, 0.7, 0), Vector3(1.5, 0.9, 2.6), burnt, true)
	_b(t, Vector3(0, 1.45, -0.5), Vector3(1.3, 0.8, 1.2), burnt, true)
	_b(t, Vector3(0, 2.0, -0.5), Vector3(1.5, 0.06, 1.4), burnt, false)
	for s in [-1.0, 1.0]:
		_cyl(t, Vector3(s * 0.85, 0.7, -0.8), 0.7, 0.35, Color(0.06, 0.06, 0.06), true, Vector3(0, 0, PI * 0.5))
		_cyl(t, Vector3(s * 0.8, 0.45, 0.9), 0.45, 0.28, Color(0.06, 0.06, 0.06), true, Vector3(0, 0, PI * 0.5))
	_note(c, t, Vector3(0, 1.0, 1.7), "Examine", "A tractor, burned down to the frame. The tires melted into the ground long before your ship came down.")
	# Handcart
	var h := _grp(c, Vector2(-104.0, 470.0), -0.4)
	TwProps.tag(h, "tw_handcart")
	_b(h, Vector3(0, 0.55, 0), Vector3(0.9, 0.35, 1.3), Color(0.4, 0.3, 0.2), true)
	_b(h, Vector3(0, 0.7, 1.0), Vector3(0.1, 0.1, 0.9), Color(0.33, 0.25, 0.17), false, Vector3(0.35, 0, 0))
	_cyl(h, Vector3(0.5, 0.35, 0), 0.34, 0.06, Color(0.2, 0.17, 0.13), false, Vector3(0, 0, PI * 0.5))
	_cyl(h, Vector3(-0.5, 0.3, 0.1), 0.34, 0.06, Color(0.2, 0.17, 0.13), false, Vector3(0.2, 0, PI * 0.5))
	_note(c, h, Vector3(0, 0.9, 0.2), "Examine", "A child's handcart with a bent wheel, left where the road bends. Someone was in a hurry.")
	# Toppled water tower
	var w := _grp(c, Vector2(-62.0, 120.0), 0.25)
	TwProps.tag(w, "tw_water_tower")
	_cyl(w, Vector3(0, 1.3, 0), 1.3, 3.6, rust, true, Vector3(0, 0, PI * 0.5))
	for i in 3:
		_b(w, Vector3(-2.4 - i * 0.9, 1.0 + i * 0.3, (i - 1) * 1.1), Vector3(0.14, 2.6, 0.14), rust, false, Vector3(0.3 * (i - 1), 0.0, 1.2 + i * 0.2))
	_note(c, w, Vector3(0, 1.4, 2.0), "Examine", "The water tower lies where it fell. The tank is dry, and the seams are rusted open.")
	# Dead tree
	var tr := _grp(c, Vector2(52.0, -330.0), 0.0)
	TwProps.tag(tr, "tw_dead_tree")
	var bark := Color(0.2, 0.16, 0.12)
	_cyl(tr, Vector3(0, 2.0, 0), 0.22, 4.0, bark, true)
	for i in 5:
		var a := float(i) * 1.25
		_cyl(tr, Vector3(cos(a) * 0.7, 3.2 + float(i) * 0.15, sin(a) * 0.7), 0.06, 1.8, bark, false, Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9))
	# Fence gap sign
	_sign(c, Vector2(72.0, -500.0), 3.4, "PRIVATE LAND\nSHUT THE GATE")

static func _rocks(c: Crater) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	var clusters := [Vector2(130, 640), Vector2(-190, 300), Vector2(110, -430), Vector2(-100, -380), Vector2(150, -800), Vector2(-80, -900), Vector2(170, -1100), Vector2(-60, -1200), Vector2(220, 500)]
	for cl in clusters:
		var g := _grp(c, cl)
		for i in 4 + rng.randi() % 4:
			var s := 0.5 + rng.randf() * 1.6
			var pos := Vector3(rng.randf_range(-3, 3), 0.0, rng.randf_range(-3, 3))
			var yaw := rng.randf() * TAU
			var k := 1 + rng.randi() % 6
			if not _rock_prop(g, pos, k, s, yaw):
				var col := Color(0.34, 0.32, 0.3).lerp(Color(0.44, 0.4, 0.36), rng.randf())
				_b(g, Vector3(pos.x, s * 0.3, pos.z), Vector3(s * 1.3, s * 0.7, s), col, true, Vector3(0.0, yaw, 0.0))

# Detailed boulders (prop_rock_1..6). Sizes are the unscaled model bounds (x, y, z).
const ROCK_SIZES := [Vector3(2.61, 1.35, 2.24), Vector3(2.35, 0.98, 2.83), Vector3(3.14, 1.46, 2.44), Vector3(1.91, 1.56, 1.61), Vector3(3.59, 0.97, 2.84), Vector3(2.33, 1.27, 2.12)]

static func _rock_prop(parent: Node3D, pos: Vector3, k: int, s: float, yaw: float) -> bool:
	var m := ModelUtil.spawn("prop_rock_%d" % k)
	if m == null:
		return false
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	m.scale = Vector3(s, s, s)
	body.add_child(m)
	var sz: Vector3 = ROCK_SIZES[k - 1] * s
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(sz.x * 0.82, sz.y * 0.85, sz.z * 0.82)
	cs.shape = bs
	cs.position.y = sz.y * 0.42 - 0.1 * s
	body.add_child(cs)
	parent.add_child(body)
	return true

# One soft-edged scorch strip draped over the terrain along the crash line (replaces stacked flat discs).
static func _scorch_ribbon(c: Crater, root: Node3D, a: Vector2, b: Vector2, rng: RandomNumberGenerator) -> void:
	var along := 70
	var across := 11
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var dir := (b - a).normalized()
	var perp := Vector2(-dir.y, dir.x)
	var noise := FastNoiseLite.new()
	noise.seed = 5311
	noise.frequency = 0.9
	for i in along + 1:
		var f := float(i) / float(along)
		var center := a.lerp(b, f) + perp * noise.get_noise_1d(f * 40.0) * 9.0
		var hw := (6.0 + f * 12.0) * (0.75 + 0.5 * (noise.get_noise_1d(f * 90.0 + 300.0) * 0.5 + 0.5))   # half width, feet
		for j in across + 1:
			var u := float(j) / float(across) * 2.0 - 1.0
			var p := center + perp * u * hw
			var w := c.ground(p)
			w.y += 0.05
			verts.append(w)
			norms.append(Vector3.UP)
			uvs.append(Vector2(w.x, w.z) * 0.35)
			var edge := 1.0 - absf(u)
			var blot := noise.get_noise_2d(p.x * 1.7, p.y * 1.7) * 0.5 + 0.5
			var alpha := clampf(edge * 2.4 - (1.0 - blot) * 0.7, 0.0, 1.0) * (0.55 + f * 0.4)
			var tone := 0.05 + blot * 0.07
			cols.append(Color(tone, tone * 0.92, tone * 0.85, alpha))
	for i in along:
		for j in across:
			var q := i * (across + 1) + j
			idx.append_array(PackedInt32Array([q, q + 1, q + across + 1, q + 1, q + across + 2, q + across + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.render_priority = -20           # drawn before every other see-through thing, so it never paints over a person's legs
	mat.no_depth_test = false
	var tex := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.frequency = 0.08
	tex.noise = fn
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	mat.albedo_texture = tex
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

# ------------------------------------------------------------------ crash debris trail
# A scorched strip and scattered wreckage that start well before the wreck and thicken toward it.
static func _debris_trail(c: Crater) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5310
	var a := Vector2(-10.0, -820.0)
	var b := WorldData.WRECK_FT + Vector2(-0.2164, 0.9763) * 14.0      # runs right up to the hull's tail
	var root := Node3D.new()
	c.add_child(root)
	_scorch_ribbon(c, root, a, b, rng)
	var metal := [Color(0.3, 0.32, 0.35), Color(0.2, 0.2, 0.22), Color(0.14, 0.12, 0.11)]
	for i in 38:
		var f2 := pow(rng.randf(), 0.7)
		var p2 := a.lerp(b, f2) + Vector2(rng.randf_range(-24, 24), rng.randf_range(-14, 14))
		var g2 := _grp(c, p2, rng.randf() * TAU)
		var pm := ModelUtil.spawn("trail_panel_%d" % (1 + rng.randi() % 6))
		if pm != null:
			var ps := rng.randf_range(0.6, 1.5)
			pm.scale = Vector3(ps, ps, ps)
			pm.rotation = Vector3(rng.randf_range(-0.12, 0.12), 0.0, rng.randf_range(-0.12, 0.12))
			g2.add_child(pm)
		else:
			var sz := Vector3(rng.randf_range(0.4, 1.8), rng.randf_range(0.04, 0.3), rng.randf_range(0.3, 1.2))
			_b(g2, Vector3(0, sz.y * 0.5, 0), sz, metal[rng.randi() % 3], true, Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)))
	# Two pieces worth a look
	var plate := _grp(c, a.lerp(b, 0.55) + Vector2(8, 4), 0.9)
	var plate_m := ModelUtil.spawn("trail_panel_4")
	if plate_m != null:
		plate_m.scale = Vector3(1.4, 1.4, 1.4)
		plate.add_child(plate_m)
	else:
		_b(plate, Vector3(0, 0.4, 0), Vector3(2.6, 0.12, 1.6), Color(0.33, 0.35, 0.38), true, Vector3(0.0, 0, 0.35))
	_note(c, plate, Vector3(0, 0.8, 0), "Examine", "Hull plating from your ship. The scorch marks run in a straight line toward the wreck.")
	var seat := _grp(c, a.lerp(b, 0.82) + Vector2(-9, 3), 2.2)
	TwProps.tag(_b(seat, Vector3(0, 0.3, 0), Vector3(0.6, 0.5, 0.55), Color(0.12, 0.14, 0.2), true), "tw_pax_seat", Vector3(0, -0.3, 0))
	TwProps.hide_only(_b(seat, Vector3(0, 0.75, -0.25), Vector3(0.6, 0.6, 0.1), Color(0.12, 0.14, 0.2), false, Vector3(-0.3, 0, 0)))
	_note(c, seat, Vector3(0, 0.8, 0), "Examine", "A passenger seat, torn free of its frame. You don't look at it for long.")

# ------------------------------------------------------------------ ruined house scenes
# Where the three furnished ruin scenes stand (feet). Pure function of fixed seeds, so the Test World's ruined homes can find the same spots.
static func ruin_picks() -> Array:
	# Keep clear of the random ruin walls (same seed and call order as Crater._build_ruins)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1203
	var walls: Array = []
	for i in 7:
		var p := Vector2(230.0 + rng.randf() * 320.0, 120.0 + rng.randf() * 200.0)
		rng.randf()
		rng.randf()
		rng.randf()
		walls.append(p)
	var picks: Array = []
	for cand in [Vector2(300, 150), Vector2(360, 280), Vector2(430, 200), Vector2(500, 300), Vector2(270, 300), Vector2(540, 150), Vector2(330, 220), Vector2(470, 250)]:
		var ok := true
		for w in walls:
			if cand.distance_to(w) < 22.0:
				ok = false
		for q in picks:
			if cand.distance_to(q) < 40.0:
				ok = false
		if ok and picks.size() < 3:
			picks.append(cand)
	return picks

static func _ruin_scenes(c: Crater) -> void:
	var picks: Array = ruin_picks()
	var kinds := ["bed", "table", "door"]
	for i in picks.size():
		var g := _grp(c, picks[i], float(i) * 1.1)
		var wall := Color(0.38, 0.33, 0.28)
		var wood := Color(0.4, 0.3, 0.2)
		# three low wall stubs make a corner room
		TwProps.tag(_b(g, Vector3(0, 0.6, -2.0), Vector3(4.5, 1.2, 0.25), wall, true), "tw_ruin_wall_a" if i != 1 else "tw_ruin_wall_b", Vector3(0, -0.6, 0), 0.0, Vector3(0.9, 0.6, 0.83))
		TwProps.tag(_b(g, Vector3(-2.2, 0.5, 0), Vector3(0.25, 1.0, 4.0), wall, true), "tw_ruin_wall_b" if i != 1 else "tw_ruin_wall_a", Vector3(0, -0.5, 0), PI * 0.5, Vector3(0.8, 0.5, 0.83))
		match kinds[i]:
			"bed":
				TwProps.tag(_b(g, Vector3(-1.2, 0.3, -0.9), Vector3(1.9, 0.35, 0.9), wood, true), "tw_bed", Vector3(0, -0.3, 0), PI * 0.5)
				TwProps.hide_only(_b(g, Vector3(-1.2, 0.52, -0.9), Vector3(1.8, 0.1, 0.8), Color(0.55, 0.5, 0.45), false))
				TwProps.hide_only(_b(g, Vector3(-0.6, 0.65, -0.9), Vector3(0.2, 0.15, 0.2), Color(0.7, 0.25, 0.2), false))
				_note(c, g, Vector3(-1.0, 0.9, -0.3), "Examine", "A small bed, still made. A toy rests on the pillow, as if it is waiting.")
			"table":
				TwProps.tag(_b(g, Vector3(0, 0.75, 0), Vector3(1.8, 0.08, 1.0), wood, true), "tw_dinner_table", Vector3(0, -0.75, 0))
				for lx in [-0.8, 0.8]:
					for lz in [-0.4, 0.4]:
						TwProps.hide_only(_b(g, Vector3(lx, 0.37, lz), Vector3(0.08, 0.74, 0.08), wood, false))
				for pz in [-0.3, 0.3]:
					TwProps.hide_only(_cyl(g, Vector3(-0.4, 0.8, pz), 0.14, 0.02, Color(0.75, 0.72, 0.65)))
					TwProps.hide_only(_cyl(g, Vector3(0.4, 0.8, pz), 0.14, 0.02, Color(0.75, 0.72, 0.65)))
				TwProps.hide_only(_b(g, Vector3(1.4, 0.2, 0.6), Vector3(0.45, 0.45, 0.45), wood, false, Vector3(0.0, 0.4, 1.4)))
				_note(c, g, Vector3(0, 1.0, 0), "Examine", "A table set for dinner. The food is long gone, but nobody cleared the plates.")
			"door":
				TwProps.tag(_b(g, Vector3(0.5, 0.06, 1.4), Vector3(1.0, 0.08, 2.1), Color(0.35, 0.24, 0.15), false, Vector3(0.0, 0.3, 0.05)), "tw_fallen_door", Vector3(0, -0.06, 0))
				TwProps.tag(_b(g, Vector3(-0.6, 1.0, 1.0), Vector3(0.14, 2.0, 0.14), wood, false, Vector3(0, 0, 0.1)), "tw_door_jamb", Vector3(0, -1.0, 0))
				_note(c, g, Vector3(0.5, 0.6, 1.4), "Examine", "The front door lies in the yard, kicked off its hinges.")
