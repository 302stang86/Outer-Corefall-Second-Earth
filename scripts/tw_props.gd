class_name TwProps
extends RefCounted
# Test World only (New Game > Test World): swaps the plain box stand-ins in the crater for medium-detail painted-style
# models (assets/models/tw_*.glb, made by tools/tw_props), and adds the objects the Vespera map lists that the crater
# did not have yet (hand pump, repair shop yard with old vehicles and a corrugated shed).
# The crater code only TAGS its stand-ins (tag() sets a harmless meta value); nothing changes in the normal game because
# apply() is only called from the Test World. Collision is never changed: the old solid boxes stay and only their
# drawing is hidden. If a model file is missing the stand-in stays visible.

const FT := 0.3048

# Mark a node as a stand-in. model "" = just hide it. off/yaw/sc place the model relative to the node (sc in model axes).
static func tag(n: Node, model: String, off := Vector3.ZERO, yaw := 0.0, sc := Vector3.ONE) -> Node:
	n.set_meta("tw", {"m": model, "off": off, "yaw": yaw, "sc": sc})
	return n

static func hide_only(n: Node) -> Node:
	return tag(n, "")

static func apply(root: Node, crater: Crater) -> void:
	var done := 0
	var missing: Array = []
	_big_pen(root)
	for n in root.find_children("*", "", true, false):
		if n.has_meta("tw"):
			if _swap(n, n.get_meta("tw") as Dictionary, missing):
				done += 1
	var crops := _crops(root)
	_pump(crater)
	_shop_yard(crater)
	_door_fence(crater)
	_extra_houses(crater)
	print("Test World props: %d stand-ins replaced, %d dead crops restyled, missing models: %s" % [done, crops, str(missing)])

static func _swap(n: Node, d: Dictionary, missing: Array) -> bool:
	var model_name: String = d["m"]
	var sc: Vector3 = d["sc"]
	var off: Vector3 = d["off"]
	var yaw: float = d["yaw"]
	var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(sc), off)
	var model: Node3D = null
	if model_name != "":
		model = ModelUtil.spawn(model_name)
		if model == null:
			missing.append(model_name)
			return false
	var holder: Node = n
	if n is MeshInstance3D:
		(n as MeshInstance3D).visible = false
		holder = n.get_parent()
		xf = (n as Node3D).transform * xf
	else:
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visible = false
	if model != null:
		model.transform = xf
		model.name = "TW_" + model_name
		holder.add_child(model)
	return true

# The dead field: 560 plain boxes become dried stalks with leaves, with a little variety in size and lean.
static func _crops(root: Node) -> int:
	var count := 0
	for n in root.find_children("*", "MultiMeshInstance3D", true, false):
		if not n.has_meta("tw_crops"):
			continue
		var proto := ModelUtil.spawn("tw_dead_crop")
		if proto == null:
			return 0
		var mesh: Mesh = null
		for mi in proto.find_children("*", "MeshInstance3D", true, false):
			mesh = (mi as MeshInstance3D).mesh
			break
		proto.free()
		if mesh == null:
			return 0
		var mmi := n as MultiMeshInstance3D
		var mm := mmi.multimesh
		mm.mesh = mesh
		mmi.material_override = null
		var rng := RandomNumberGenerator.new()
		rng.seed = 9917
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			var o := t.origin - Vector3(0.0, 0.3, 0.0)
			var s := rng.randf_range(0.7, 1.3)
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25)) * Basis(Vector3.BACK, rng.randf_range(-0.25, 0.25))
			b = b.scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s))
			mm.set_instance_transform(i, Transform3D(b, o))
			count += 1
	return count

# Hand pump on the farm pond's bank (the map puts it beside the pond; the pond grew, so it stands on the shore now).
static func _pump(c: Crater) -> void:
	var m := ModelUtil.spawn("tw_hand_pump")
	if m == null:
		return
	var pf: Vector2 = PondShape.shore_point(0.75, 7.0)
	var to_pond := (WorldData.POND_FT - pf).normalized()
	var body := StaticBody3D.new()
	body.name = "TWHandPump"
	body.add_to_group("no_climb")
	body.position = c.ground(pf)
	body.rotation.y = atan2(-to_pond.y, to_pond.x)      # the spout (model +x) points at the water
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.55, 1.3, 0.55)
	cs.shape = bs
	cs.position = Vector3(0.0, 0.65, 0.0)
	body.add_child(cs)
	body.add_child(m)
	c.add_child(body)

# The repair shop's fenced yard: fence on three sides plus a gate gap on the road side, two old vehicles and a
# corrugated lean-to against the shop's east wall (the Vespera map correction list says to keep all three).
static func _shop_yard(c: Crater) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6102
	var x0 := -835.0
	var x1 := -690.0
	var zn := -325.0
	var zs := -198.0
	var nw := c.ground(Vector2(x0, zn))
	var ne := c.ground(Vector2(x1, zn))
	var se := c.ground(Vector2(x1, zs))
	var sw := c.ground(Vector2(x0, zs))
	var gl := c.ground(Vector2(-765.0, zs))
	var gr := c.ground(Vector2(-712.0, zs))
	c._fence_run(nw, ne, rng, 0.12, true)
	c._fence_run(ne, se, rng, 0.12, true)
	c._fence_run(nw, sw, rng, 0.12, true)
	c._fence_run(sw, gl, rng, 0.12, true)
	c._fence_run(gr, se, rng, 0.12, true)
	for p in [nw, ne, se, sw, gl, gr]:
		c._fence_piece("fence_pole" if rng.randf() < 0.7 else "fence_pole_broken", p, Vector3.RIGHT, rng, 0.0)
	_vehicle(c, "tw_old_truck", Vector2(-795.0, -215.0), 1.2, Vector3(1.9, 1.5, 5.2), Vector3(0.0, 0.75, 0.2))
	_vehicle(c, "tw_old_car", Vector2(-805.0, -295.0), 2.6, Vector3(1.7, 1.2, 4.4), Vector3(0.0, 0.6, 0.0))
	# lean-to: back wall, two side walls and the two short front stubs are solid; the roller door is rolled up (walk in)
	var shed := ModelUtil.spawn("tw_corrugated_shed")
	if shed != null:
		var body := StaticBody3D.new()
		body.name = "TWCorrugatedShed"
		body.add_to_group("no_climb")
		body.position = c.ground(Vector2(-716.0, -268.0))
		for b in [[Vector3(5.0, 2.8, 0.12), Vector3(0.0, 1.4, -1.8)], [Vector3(0.12, 2.5, 3.6), Vector3(-2.5, 1.25, 0.0)], [Vector3(0.12, 2.5, 3.6), Vector3(2.5, 1.25, 0.0)],
				[Vector3(1.0, 2.2, 0.12), Vector3(-2.0, 1.1, 1.8)], [Vector3(1.0, 2.2, 0.12), Vector3(2.0, 1.1, 1.8)]]:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = b[0]
			cs.shape = bs
			cs.position = b[1]
			body.add_child(cs)
		body.add_child(shed)
		c.add_child(body)

static func _vehicle(c: Crater, model_name: String, p_ft: Vector2, yaw: float, box: Vector3, centre: Vector3) -> void:
	var m := ModelUtil.spawn(model_name)
	if m == null:
		return
	var body := StaticBody3D.new()
	body.name = "TW_" + model_name
	body.add_to_group("no_climb")
	body.position = c.ground(p_ft)
	body.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = box
	cs.shape = bs
	cs.position = centre
	body.add_child(cs)
	body.add_child(m)
	c.add_child(body)


# The goat pen grows to the map's 40 by 30 ft. The old rails are removed and new ones are made here (the models are tagged and swapped later).
static func _big_pen(root: Node) -> void:
	var q: Quest2 = null
	for n in root.get_children():
		if n is Quest2:
			q = n
	if q == null:
		return
	var old: Array = []
	for n in q.crater.find_children("*", "", true, false):
		if n.has_meta("tw") and str((n.get_meta("tw") as Dictionary).get("m", "")).begins_with("tw_pen_rail"):
			old.append(n)
	for n in old:
		n.get_parent().remove_child(n)
		n.queue_free()
	var ft := 0.3048
	var half := Vector2(20.0, 15.0) * ft
	var h := 1.2
	var wood := Color(0.36, 0.26, 0.17)
	var lh := half.x / 4.2
	var lv := half.y / 2.2
	for i in range(-4, 5):
		if i != 0:
			tag(q._box(q._pen_center + Vector3(i * half.x / 4.0, 0, -half.y), Vector3(lh, h, 0.1), wood), "tw_pen_rail_h", Vector3(0, -h * 0.5, 0), 0.0, Vector3(lh / 1.016, 1, 1))
		tag(q._box(q._pen_center + Vector3(i * half.x / 4.0, 0, half.y), Vector3(lh, h, 0.1), wood), "tw_pen_rail_h", Vector3(0, -h * 0.5, 0), 0.0, Vector3(lh / 1.016, 1, 1))
	for j in range(-2, 3):
		tag(q._box(q._pen_center + Vector3(-half.x, 0, j * half.y / 2.0), Vector3(0.1, h, lv), wood), "tw_pen_rail_v", Vector3(0, -h * 0.5, 0), PI * 0.5, Vector3(lv / 1.386, 1, 1))
		tag(q._box(q._pen_center + Vector3(half.x, 0, j * half.y / 2.0), Vector3(0.1, h, lv), wood), "tw_pen_rail_v", Vector3(0, -h * 0.5, 0), PI * 0.5, Vector3(lv / 1.386, 1, 1))
	q._pen_gate = q._pen_center + Vector3(0, 0, -half.y - 1.0)

# The low fence outside Shela's door: a post and rail fence across the doorstep that teaches jumping.
# Collision is a thin box 0.85 m tall (a jump clears 1.0 m). The player cannot crouch under it yet, so only the jump is taught.
static func _door_fence(c: Crater) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7731
	var z_ft := WorldData.SHELA_HOUSE_FT.y + 34.0
	var xa := WorldData.SHELA_HOUSE_FT.x - 18.0
	var xb := WorldData.SHELA_HOUSE_FT.x + 18.0
	var n := 8
	var posts: Array = []
	for i in n + 1:
		posts.append(c.ground(Vector2(lerpf(xa, xb, float(i) / n), z_ft)))
	var wood_dark := StandardMaterial3D.new()
	wood_dark.resource_name = "wood_dark"
	wood_dark.albedo_color = Color(0.30, 0.22, 0.15)
	var wood_gray := StandardMaterial3D.new()
	wood_gray.resource_name = "wood_gray"
	wood_gray.albedo_color = Color(0.45, 0.41, 0.36)
	var root := Node3D.new()
	root.name = "TWDoorFence"
	c.add_child(root)
	for i in posts.size():
		var p: Vector3 = posts[i]
		var ph := 1.1 + rng.randf() * 0.08
		var post := _mesh_box(Vector3(0.12, ph, 0.12), wood_dark)
		post.position = p + Vector3(0, ph * 0.5 - 0.05, 0)
		post.rotation = Vector3(rng.randf_range(-0.04, 0.04), rng.randf() * 3.0, rng.randf_range(-0.04, 0.04))
		root.add_child(post)
		var cap := _mesh_box(Vector3(0.16, 0.04, 0.16), wood_gray)
		cap.position = p + Vector3(0, ph - 0.03, 0)
		root.add_child(cap)
	for i in n:
		var a: Vector3 = posts[i]
		var b: Vector3 = posts[i + 1]
		if i == 5:
			continue                           # one rail is missing: the fence is old
		for ry0 in [0.45, 0.88]:
			var ry: float = ry0
			if ry > 0.5 and i == 2:
				ry = 0.8                       # one sagging top rail
			var pa := a + Vector3(0, ry, 0.0)
			var pb := b + Vector3(0, ry, 0.0)
			var rail := _mesh_box(Vector3(pa.distance_to(pb), 0.07, 0.05), wood_gray)
			rail.position = (pa + pb) * 0.5 + Vector3(0, 0, 0.09)
			rail.rotation = Vector3(0, 0, atan2(pb.y - pa.y, pb.x - pa.x))
			root.add_child(rail)
	var body := StaticBody3D.new()
	body.name = "TWDoorFenceBody"
	body.add_to_group("no_climb")
	var mid := ((posts[0] as Vector3) + (posts[n] as Vector3)) * 0.5
	body.position = mid
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3((posts[n] as Vector3).x - (posts[0] as Vector3).x, 0.85, 0.2)
	cs.shape = bs
	cs.position = Vector3(0, 0.42, 0.05)
	body.add_child(cs)
	root.add_child(body)

static func _mesh_box(size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	return mi

# Survivors' cluster: the map says five houses, the game has three. Two more go in the north row, each with a fenced yard.
static func _extra_houses(c: Crater) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9021
	var sv := WorldData.SURVIVORS_FT
	var specs := [[Vector2(-60, -35), "bld_house_b"], [Vector2(60, -35), "bld_house_a"]]
	for sp in specs:
		var off: Vector2 = sp[0]
		var g := c.ground(sv + off)
		if sp[1] == "bld_house_a":
			c.build_model_building("bld_house_a", g, HouseALayout.BOXES, HouseALayout.LIGHTS)
		else:
			c.build_model_building("bld_house_b", g, HouseBLayout.BOXES, HouseBLayout.LIGHTS)
		var cc: Vector2 = sv + off
		var p00 := c.ground(cc + Vector2(-50, -39))
		var p10 := c.ground(cc + Vector2(50, -39))
		var p11 := c.ground(cc + Vector2(50, 39))
		var p01 := c.ground(cc + Vector2(-50, 39))
		c._fence_run(p00, p10, rng, 0.06, true)
		c._fence_run(p10, p11, rng, 0.06, true)
		c._fence_run(p00, p01, rng, 0.06, true)
		c._fence_run(p01, c.ground(cc + Vector2(-8, 39)), rng, 0.06, true)
		c._fence_run(c.ground(cc + Vector2(8, 39)), p11, rng, 0.06, true)
