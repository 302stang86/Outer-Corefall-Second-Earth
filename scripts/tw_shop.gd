extends RefCounted
# Hollis's repair shop redesign (Test World only), after Building Handoff v3.1: rust and aluminum cladding, a raised hexagonal truss bay
# (glazed, with X-bracing and a louvered cap) over the workshop floor, a glazed office on the west side (away from the Patrol), aluminum ribs
# and fascia. The old walls, the locked door, the shutters and the interior stay. Shop-local metres (x east, z south, centre on the ground).

const _TwHouse = preload("res://scripts/tw_house.gd")
const _TwShed = preload("res://scripts/tw_shed.gd")
const XO := 7.61
const ZN := -5.13
const ZS := 5.13
const EAVE_Y := 4.32

static func _hex(r: float) -> Array:
	var s := 0.8660254
	return [Vector2(r, 0), Vector2(r * 0.5, r * s), Vector2(-r * 0.5, r * s), Vector2(-r, 0), Vector2(-r * 0.5, -r * s), Vector2(r * 0.5, -r * s)]

# a thin bar between two points
static func _bar(parent: Node3D, a: Vector3, b: Vector3, t: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(t, t, a.distance_to(b))
	mi.mesh = bm
	mi.material_override = mat
	parent.add_child(mi)
	var dir := (b - a).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	mi.transform = Transform3D(Basis.looking_at(dir, up), (a + b) * 0.5)

static func _ang(v: Vector2) -> float:
	var a := atan2(v.y, v.x)
	return a + TAU if a < 0.0 else a

static func _sort_ring(r: Array) -> Array:
	var out := r.duplicate()
	out.sort_custom(func(p, q): return _ang(p) < _ang(q))
	return out

# double-sided band between two rings round the same centre (ring A at yA, ring B at yB), merged by angle
static func _band(st: SurfaceTool, ra_in: Array, ya: float, rb_in: Array, yb: float) -> void:
	var ra := _sort_ring(ra_in)
	var rb := _sort_ring(rb_in)
	var na := ra.size()
	var nb := rb.size()
	var ia := 0
	var ib := 0
	while ia < na or ib < nb:
		var ca: Vector2 = ra[ia % na]
		var cb: Vector2 = rb[ib % nb]
		var nxa: Vector2 = ra[(ia + 1) % na]
		var nxb: Vector2 = rb[(ib + 1) % nb]
		var ang_a: float = _ang(nxa) + (TAU if ia + 1 >= na else 0.0)
		var ang_b: float = _ang(nxb) + (TAU if ib + 1 >= nb else 0.0)
		var adv_a: bool = ia < na and (ib >= nb or ang_a <= ang_b)
		var pa := Vector3(ca.x, ya, ca.y)
		var pb := Vector3(cb.x, yb, cb.y)
		if adv_a:
			var pa2 := Vector3(nxa.x, ya, nxa.y)
			_TwHouse._tri(st, pa, pa2, pb, Vector3.UP)
			_TwHouse._tri(st, pa, pb, pa2, Vector3.DOWN)
			ia += 1
		else:
			var pb2 := Vector3(nxb.x, yb, nxb.y)
			_TwHouse._tri(st, pa, pb2, pb, Vector3.UP)
			_TwHouse._tri(st, pa, pb, pb2, Vector3.DOWN)
			ib += 1

static func build(crater: Node3D, g: Vector3, model: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "TwShopKit"
	root.position = g
	crater.add_child(root)
	var rust := _TwHouse._kit_mat("kit_pvc_rust", 2.4)
	var dark := _TwHouse._kit_mat("kit_roof_shell_dark_steel", 2.0)
	var rib := _TwHouse._kit_mat("kit_rib_alu", 1.5, Color.WHITE, 0.7)
	var foot := _TwHouse._kit_mat("kit_concrete_foot", 1.8)
	var gasket := _TwHouse._kit_mat("kit_gasket_charcoal", 1.0)
	var glass := _TwHouse._glass_mat()
	if model != null:
		# the old flat roof and its solar sheets go; the new roof replaces them
		_TwHouse.carve(model, AABB(Vector3(-12, 4.24, -9), Vector3(24, 4, 18)))
		for n in model.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var nm := String(mi.name)
			if (nm == "metal_gray" or nm == "metal_rust") and mi.mesh != null:
				for si in mi.mesh.get_surface_count():
					mi.set_surface_override_material(si, rust)
	_build_roof(root, dark, rib, gasket, glass)
	_build_trim(root, rib, foot)
	_build_office(root, model, rust, dark, rib, foot, gasket, glass)
	return root

static func _build_roof(root: Node3D, dark: Material, rib: Material, gasket: Material, glass: Material) -> void:
	var roof := Node3D.new()
	roof.name = "ShopRoofKit"
	root.add_child(roof)
	var ov := 0.6
	var X := XO + ov
	var Zn := ZN - ov
	var Zs := ZS + ov
	var outer: Array = [Vector2(X, Zn), Vector2(X, Zs), Vector2(-X, Zs), Vector2(-X, Zn)]
	# rings need the same centre for the angle merge: the centre of the rectangle is (0, (Zn+Zs)/2) ~ (0, 0)
	var hexr := 3.6
	var yb := 5.35
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_band(st, outer, EAVE_Y, _hex(hexr), yb)
	_TwHouse._mesh_node(roof, st, dark, true)
	# fascia round the eaves
	var fw := 0.22
	_TwHouse._box(roof, Vector3(0, EAVE_Y - 0.2, Zs - 0.02), Vector3(2 * X, fw, 0.07), rib)
	_TwHouse._box(roof, Vector3(0, EAVE_Y - 0.2, Zn + 0.02), Vector3(2 * X, fw, 0.07), rib)
	_TwHouse._box(roof, Vector3(X - 0.02, EAVE_Y - 0.2, (Zn + Zs) * 0.5), Vector3(0.07, fw, Zs - Zn), rib)
	_TwHouse._box(roof, Vector3(-X + 0.02, EAVE_Y - 0.2, (Zn + Zs) * 0.5), Vector3(0.07, fw, Zs - Zn), rib)
	# the hexagonal truss bay
	var drum := Node3D.new()
	drum.position = Vector3(0, yb, 0)
	roof.add_child(drum)
	var hv := _hex(hexr)
	var dh := 1.7
	for i in 6:
		var p: Vector2 = hv[i]
		var q: Vector2 = hv[(i + 1) % 6]
		var L := p.distance_to(q)
		_TwShed._facet(drum, p, q, dark, glass, [[0.05, L - 0.05, 0.55, 1.5, true]], dh, 0.12, false)
		# X bracing across the glass
		var a0 := Vector3(p.x, 0.55, p.y)
		var a1 := Vector3(q.x, 1.5, q.y)
		var b0 := Vector3(p.x, 1.5, p.y)
		var b1 := Vector3(q.x, 0.55, q.y)
		var mid := Vector3((p.x + q.x) * 0.5, 0, (p.y + q.y) * 0.5).normalized() * 0.07
		_bar(drum, a0 + mid, a1 + mid, 0.07, rib)
		_bar(drum, b0 + mid, b1 + mid, 0.07, rib)
		# post at the vertex and a mid post
		_TwHouse._box(drum, Vector3(p.x, 0, p.y), Vector3(0.14, dh + 0.1, 0.14), rib, 0.0, false)
		_bar(drum, Vector3((p.x + q.x) * 0.5, 0.55, (p.y + q.y) * 0.5) + mid, Vector3((p.x + q.x) * 0.5, 1.5, (p.y + q.y) * 0.5) + mid, 0.06, rib)
	# collision for the drum walls so nothing is left to clip through
	# cap: a six-sided pyramid with an overhang and a louvered vent on top
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var co := _hex(hexr * 1.14)
	var ci := _hex(0.8)
	for i in 6:
		var a: Vector2 = co[i]
		var b: Vector2 = co[(i + 1) % 6]
		var c: Vector2 = ci[(i + 1) % 6]
		var d: Vector2 = ci[i]
		_TwHouse._slab(cap, [Vector3(a.x, dh, a.y), Vector3(b.x, dh, b.y), Vector3(c.x, dh + 0.85, c.y), Vector3(d.x, dh + 0.85, d.y)], 0.14)
	_TwHouse._mesh_node(drum, cap, dark)
	var vt := _hex(0.55)
	for i in 6:
		var p2: Vector2 = vt[i]
		var q2: Vector2 = vt[(i + 1) % 6]
		var L2 := p2.distance_to(q2)
		var d2 := (q2 - p2) / L2
		var m2 := (p2 + q2) * 0.5
		for k in 4:
			_TwHouse._box(drum, Vector3(m2.x, dh + 0.8 + k * 0.13, m2.y), Vector3(L2, 0.06, 0.05), gasket, atan2(-d2.y, d2.x), false)
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tv := _hex(0.75)
	_TwShed._fan(top, tv, dh + 1.38, true)
	_TwShed._fan(top, tv, dh + 1.32, false)
	for i in 6:
		var a3: Vector2 = tv[i]
		var b3: Vector2 = tv[(i + 1) % 6]
		var o3 := ((a3 + b3) * 0.5).normalized()
		_TwHouse._quad(top, Vector3(a3.x, dh + 1.32, a3.y), Vector3(b3.x, dh + 1.32, b3.y), Vector3(b3.x, dh + 1.38, b3.y), Vector3(a3.x, dh + 1.38, a3.y), Vector3(o3.x, 0, o3.y))
	_TwHouse._mesh_node(drum, top, dark)
	# light from the glazed bay down onto the floor
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.6, 0)
	lamp.omni_range = 9.0
	lamp.light_energy = 0.5
	lamp.light_color = Color(0.9, 0.95, 1.0)
	lamp.name = "ShopBayLamp"
	root.add_child(lamp)

static func _build_trim(root: Node3D, rib: Material, foot: Material) -> void:
	for cx in [-XO, XO]:
		for cz in [ZN, ZS]:
			_TwHouse._box(root, Vector3(cx, 0, cz), Vector3(0.18, EAVE_Y + 0.05, 0.18), rib, 0.0, false)
	# aluminum jambs on the front door (x 4.359, 1.1 wide) and a header
	_TwHouse._box(root, Vector3(4.359 - 0.62, 0, ZS + 0.02), Vector3(0.1, 2.3, 0.08), rib, 0.0, false)
	_TwHouse._box(root, Vector3(4.359 + 0.62, 0, ZS + 0.02), Vector3(0.1, 2.3, 0.08), rib, 0.0, false)
	_TwHouse._box(root, Vector3(4.359, 2.22, ZS + 0.02), Vector3(1.34, 0.1, 0.08), rib, 0.0, false)

# the glazed office on the west side: floor, spandrel and glass walls, door on the south end, shallow dark roof, desk and chair from the shop
static func _build_office(root: Node3D, model: Node3D, rust: Material, dark: Material, rib: Material, foot: Material, gasket: Material, glass: Material) -> void:
	var off := Node3D.new()
	off.name = "ShopOffice"
	root.add_child(off)
	var x0 := -XO
	var x1 := -XO - 3.2
	var z0 := -2.7
	var z1 := 3.3
	var wh := 2.9
	var sp := 0.9
	# floor (walkable) and concrete edge
	_TwHouse._box(off, Vector3((x0 + x1) * 0.5, -0.05, (z0 + z1) * 0.5), Vector3(x0 - x1 + 0.1, 0.17, z1 - z0 + 0.1), foot, 0.0, true)
	# west wall: spandrel then glass, with mullions
	_TwHouse._box(off, Vector3(x1 - 0.05, 0.12, (z0 + z1) * 0.5), Vector3(0.1, sp, z1 - z0), rust, 0.0, true)
	_TwHouse._box(off, Vector3(x1 - 0.05, 0.12 + sp, (z0 + z1) * 0.5), Vector3(0.04, wh - sp, z1 - z0), glass, 0.0, true)
	# north wall
	_TwHouse._box(off, Vector3((x0 + x1) * 0.5, 0.12, z0 - 0.05), Vector3(x0 - x1, sp, 0.1), rust, 0.0, true)
	_TwHouse._box(off, Vector3((x0 + x1) * 0.5, 0.12 + sp, z0 - 0.05), Vector3(x0 - x1, wh - sp, 0.04), glass, 0.0, true)
	# south wall: door opening 1.1 wide at x = -9.2, glass and spandrel either side
	var dx := -9.2
	var dw := 1.1
	var segs: Array = [[x0, dx + dw * 0.5], [dx - dw * 0.5, x1]]
	for sg in segs:
		var sx0: float = minf(sg[0], sg[1])
		var sx1: float = maxf(sg[0], sg[1])
		_TwHouse._box(off, Vector3((sx0 + sx1) * 0.5, 0.12, z1 + 0.05), Vector3(sx1 - sx0, sp, 0.1), rust, 0.0, true)
		_TwHouse._box(off, Vector3((sx0 + sx1) * 0.5, 0.12 + sp, z1 + 0.05), Vector3(sx1 - sx0, wh - sp, 0.04), glass, 0.0, true)
	# door frame and a header
	_TwHouse._box(off, Vector3(dx - dw * 0.5 - 0.04, 0.12, z1 + 0.06), Vector3(0.08, 2.3, 0.1), rib, 0.0, false)
	_TwHouse._box(off, Vector3(dx + dw * 0.5 + 0.04, 0.12, z1 + 0.06), Vector3(0.08, 2.3, 0.1), rib, 0.0, false)
	_TwHouse._box(off, Vector3(dx, 2.22, z1 + 0.06), Vector3(dw + 0.16, 0.1, 0.1), rib, 0.0, false)
	# mullions and corner posts
	var zz := z0
	while zz <= z1 + 0.01:
		_TwHouse._box(off, Vector3(x1 - 0.06, 0.12, zz), Vector3(0.09, wh, 0.09), rib, 0.0, false)
		zz += 1.0
	var xx := x0
	while xx >= x1 - 0.01:
		_TwHouse._box(off, Vector3(xx, 0.12, z0 - 0.06), Vector3(0.09, wh, 0.09), rib, 0.0, false)
		if absf(xx - dx) > 0.7:
			_TwHouse._box(off, Vector3(xx, 0.12, z1 + 0.06), Vector3(0.09, wh, 0.09), rib, 0.0, false)
		xx -= 1.0
	# roof: a shallow slab sloping away from the shop wall, with an aluminum fascia
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_TwHouse._slab(st, [Vector3(x0 + 0.05, 3.2, z0 - 0.4), Vector3(x1 - 0.45, 2.95, z0 - 0.4), Vector3(x1 - 0.45, 2.95, z1 + 0.4), Vector3(x0 + 0.05, 3.2, z1 + 0.4)], 0.14)
	_TwHouse._mesh_node(off, st, dark, true)
	_TwHouse._box(off, Vector3(x1 - 0.45, 2.78, (z0 + z1) * 0.5), Vector3(0.07, 0.2, z1 - z0 + 0.8), rib, 0.0, false)
	# light
	var lamp := OmniLight3D.new()
	lamp.position = Vector3((x0 + x1) * 0.5, 2.5, (z0 + z1) * 0.5)
	lamp.omni_range = 6.0
	lamp.light_energy = 0.9
	lamp.light_color = Color(1.0, 0.92, 0.78)
	off.add_child(lamp)
	# furniture: copies of the shop's own desk and chair meshes, set in the office (the desk gets a collision box)
	if model != null:
		for c in model.get_children():
			var nm := String(c.name)
			var is_desk := nm.begins_with("lib_scifi_essentials_prop_desk_medium")
			if is_desk or nm == "lib_scifi_essentials_prop_chair_0":
				var cp: Node3D = c.duplicate()
				off.add_child(cp)
				cp.position = c.position + (Vector3(-7.5, 0.0, 2.2) if is_desk else Vector3(-14.5, 0.0, 2.16))
	var db := StaticBody3D.new()
	var dcs := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = Vector3(1.85, 0.8, 0.7)
	dcs.shape = dbs
	db.add_child(dcs)
	db.position = Vector3(-9.2, 0.5, -2.13)
	off.add_child(db)
