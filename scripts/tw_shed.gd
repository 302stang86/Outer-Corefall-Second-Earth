extends RefCounted
# Hurley's shed redesign (Test World only), after Building Handoff v3.1: an octagonal tool pod (22 by 22 ft) with a raised roof vent, a glazed
# workbench bay on the west side and a ribbed metal hatch, in slate and dark steel from building_kit_v1. The furnished room inside is kept:
# the old walls stay as an inner shell (colliders untouched), the new skin stands a short way outside them.
# Everything is in shed-local metres (x east, z south, origin at the shed centre on the ground).

const _TwHouse = preload("res://scripts/tw_house.gd")
const H := 3.35          # half width, flat to flat (22 ft)
const C := 1.0           # corner chamfer
const WALL_H := 3.0
const T := 0.2

static func _verts(scale := 1.0) -> Array:
	var a := (H - C) * scale
	var b := H * scale
	return [Vector2(-a, -b), Vector2(a, -b), Vector2(b, -a), Vector2(b, a), Vector2(a, b), Vector2(-a, b), Vector2(-b, a), Vector2(-b, -a)]

# one wall facet from p0 to p1 (outer surface on the line), built from boxes round the openings [s0, s1, y0, y1]
static func _facet(root: Node3D, p0: Vector2, p1: Vector2, mat: Material, glass: Material, openings: Array, h := WALL_H, thick := T, solid := true) -> void:
	var d := (p1 - p0)
	var L := d.length()
	d = d / L
	var mid := (p0 + p1) * 0.5
	var out := Vector2(d.y, -d.x)
	if out.dot(mid) < 0.0:
		out = -out
	var yaw := atan2(-d.y, d.x)
	var cuts := [0.0, L]
	for o in openings:
		cuts.append(o[0])
		cuts.append(o[1])
	cuts.sort()
	for i in range(cuts.size() - 1):
		var s0: float = cuts[i]
		var s1: float = cuts[i + 1]
		if s1 - s0 < 0.001:
			continue
		var sm := (s0 + s1) * 0.5
		var op = null
		for o in openings:
			if sm > o[0] and sm < o[1]:
				op = o
		var c2 := p0 + d * sm - out * (thick * 0.5)
		if op == null:
			_TwHouse._box(root, Vector3(c2.x, 0, c2.y), Vector3(s1 - s0, h, thick), mat, yaw, solid)
		else:
			if op[2] > 0.001:
				_TwHouse._box(root, Vector3(c2.x, 0, c2.y), Vector3(s1 - s0, op[2], thick), mat, yaw, solid)
			if h - op[3] > 0.001:
				_TwHouse._box(root, Vector3(c2.x, op[3], c2.y), Vector3(s1 - s0, h - op[3], thick), mat, yaw, solid)
			if glass != null and op.size() > 4 and op[4]:
				var g2 := p0 + d * sm - out * (thick * 0.5)
				_TwHouse._box(root, Vector3(g2.x, op[2], g2.y), Vector3(s1 - s0, op[3] - op[2], 0.03), glass, yaw, false)

static func _fan(st: SurfaceTool, pts: Array, y: float, up: bool) -> void:
	var c := Vector3.ZERO
	c.y = y
	for i in pts.size():
		var a := Vector3(pts[i].x, y, pts[i].y)
		var b := Vector3(pts[(i + 1) % pts.size()].x, y, pts[(i + 1) % pts.size()].y)
		_TwHouse._tri(st, c, a, b, Vector3.UP if up else Vector3.DOWN)

static func build(crater: Node3D, g: Vector3, model: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "TwShedKit"
	root.position = g
	crater.add_child(root)
	# the old flat roof, its overhang and the solar sheets go; the new roof replaces them (the ceiling panel at 2.99 stays)
	if model != null:
		_TwHouse.carve(model, AABB(Vector3(-8, 3.08, -8), Vector3(16, 4, 16)))
	var wall := _TwHouse._kit_mat("kit_pvc_slate", 2.4)
	var dark := _TwHouse._kit_mat("kit_roof_shell_dark_steel", 2.0)
	var rib := _TwHouse._kit_mat("kit_rib_alu", 1.5, Color.WHITE, 0.7)
	var foot := _TwHouse._kit_mat("kit_concrete_foot", 1.8)
	var gasket := _TwHouse._kit_mat("kit_gasket_charcoal", 1.0)
	var glass := _TwHouse._glass_mat()
	var v := _verts()
	# openings: [s0, s1, y0, y1, glazed]; s runs along the facet from its first vertex
	var ops := {
		0: [[3.24, 4.44, 0.0, 2.15, false]],     # north: the hatch, over the old door (x 0.89 to 2.09)
		2: [[1.4, 2.5, 1.7, 2.35, true]],         # east window
		4: [[3.0, 4.1, 1.7, 2.35, true]],         # south window
		6: [[1.95, 3.35, 0.9, 2.5, false]],       # west: into the workbench bay
	}
	for i in 8:
		_facet(root, v[i], v[(i + 1) % 8], wall, glass, ops.get(i, []))
		# concrete foot
		var d: Vector2 = v[(i + 1) % 8] - v[i]
		var L := d.length()
		d = d / L
		var mid: Vector2 = (v[i] + v[(i + 1) % 8]) * 0.5
		var out := Vector2(d.y, -d.x)
		if out.dot(mid) < 0.0:
			out = -out
		var fc := mid + out * 0.05
		_TwHouse._box(root, Vector3(fc.x, -0.35, fc.y), Vector3(L + 0.2, 0.5, 0.36), foot, atan2(-d.y, d.x), false)
		# aluminum rib at the vertex
		_TwHouse._box(root, Vector3(v[i].x, 0, v[i].y), Vector3(0.14, WALL_H + 0.12, 0.14), rib, 0.0, false)
	# top band under the roof
	for i in 8:
		var d2: Vector2 = v[(i + 1) % 8] - v[i]
		var L2 := d2.length()
		d2 = d2 / L2
		var mid2: Vector2 = (v[i] + v[(i + 1) % 8]) * 0.5
		var out2 := Vector2(d2.y, -d2.x)
		if out2.dot(mid2) < 0.0:
			out2 = -out2
		var bc := mid2 + out2 * 0.02
		_TwHouse._box(root, Vector3(bc.x, WALL_H - 0.12, bc.y), Vector3(L2, 0.16, 0.05), rib, atan2(-d2.y, d2.x), false)
	_build_hatch(root, rib, dark, gasket)
	_build_bay(root, wall, dark, rib, glass, gasket)
	_build_roof(root, dark, rib, gasket)
	# door jambs: the short passage between the new skin and the old door
	var jam := 0.1
	for jx in [0.84, 2.14]:
		_TwHouse._box(root, Vector3(jx, 0, -3.05), Vector3(jam, 2.3, 0.62), wall, 0.0, true)
	_TwHouse._box(root, Vector3(1.49, 2.15, -3.05), Vector3(1.32, 0.3, 0.62), wall, 0.0, false)
	# lamp over the hatch
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(1.49, 2.7, -3.9)
	lamp.omni_range = 4.5
	lamp.light_energy = 0.7
	lamp.light_color = Color(1.0, 0.9, 0.75)
	root.add_child(lamp)
	return root

# the ribbed metal hatch: a frame round the opening and the leaf slid aside on a rail (no shutters)
static func _build_hatch(root: Node3D, rib: Material, dark: Material, gasket: Material) -> void:
	var z := -H - 0.04
	# frame
	_TwHouse._box(root, Vector3(0.83, 0, z), Vector3(0.12, 2.25, 0.1), rib, 0.0, false)
	_TwHouse._box(root, Vector3(2.15, 0, z), Vector3(0.12, 2.25, 0.1), rib, 0.0, false)
	_TwHouse._box(root, Vector3(1.49, 2.15, z), Vector3(1.44, 0.12, 0.1), rib, 0.0, false)
	# rail above, running west over the wall
	_TwHouse._box(root, Vector3(0.1, 2.36, z - 0.1), Vector3(3.0, 0.07, 0.1), rib, 0.0, false)
	# the leaf, slid west: a panel with horizontal ribs
	var lx := -0.45
	_TwHouse._box(root, Vector3(lx, 0.05, z - 0.13), Vector3(1.3, 2.2, 0.05), dark, 0.0, false)
	for k in 9:
		_TwHouse._box(root, Vector3(lx, 0.22 + k * 0.24, z - 0.17), Vector3(1.22, 0.07, 0.04), gasket, 0.0, false)
	_TwHouse._box(root, Vector3(lx + 0.5, 0.9, z - 0.19), Vector3(0.05, 0.3, 0.05), rib, 0.0, false)  # handle

# the glazed workbench bay on the west facet (it lights the workbench through the old window)
static func _build_bay(root: Node3D, wall: Material, dark: Material, rib: Material, glass: Material, gasket: Material) -> void:
	var x0 := -H
	var x1 := -H - 1.05
	var z0 := -1.0
	var z1 := 0.4
	var yb := 0.9
	var yt := 2.5
	# side walls and the lower wall
	_TwHouse._box(root, Vector3((x0 + x1) * 0.5, 0, z0 - 0.05), Vector3(x0 - x1, yt + 0.15, 0.1), wall, 0.0, true)
	_TwHouse._box(root, Vector3((x0 + x1) * 0.5, 0, z1 + 0.05), Vector3(x0 - x1, yt + 0.15, 0.1), wall, 0.0, true)
	_TwHouse._box(root, Vector3(x1 - 0.05, 0, (z0 + z1) * 0.5), Vector3(0.1, yb, z1 - z0 + 0.2), wall, 0.0, true)
	_TwHouse._box(root, Vector3(x1 - 0.05, yt, (z0 + z1) * 0.5), Vector3(0.1, 0.15, z1 - z0 + 0.2), wall, 0.0, false)
	# big glass on the west face
	_TwHouse._box(root, Vector3(x1 - 0.04, yb, (z0 + z1) * 0.5), Vector3(0.03, yt - yb, z1 - z0), glass, 0.0, false)
	for zz in [z0, (z0 + z1) * 0.5, z1]:
		_TwHouse._box(root, Vector3(x1 - 0.07, yb, zz), Vector3(0.06, yt - yb, 0.07), rib, 0.0, false)
	# a sill shelf and a bright strip so the bench reads as lit
	_TwHouse._box(root, Vector3(x1 - 0.2, yb - 0.04, (z0 + z1) * 0.5), Vector3(0.3, 0.05, z1 - z0 + 0.3), rib, 0.0, false)
	# flat slate roof, sloping a little outward
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_TwHouse._slab(st, [Vector3(x0 + 0.05, yt + 0.32, z0 - 0.15), Vector3(x1 - 0.3, yt + 0.12, z0 - 0.15), Vector3(x1 - 0.3, yt + 0.12, z1 + 0.15), Vector3(x0 + 0.05, yt + 0.32, z1 + 0.15)], 0.12)
	_TwHouse._mesh_node(root, st, dark)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-2.6, 2.3, -0.3)
	lamp.omni_range = 3.5
	lamp.light_energy = 0.5
	lamp.light_color = Color(0.85, 0.92, 1.0)
	root.add_child(lamp)

# an eight-sided roof rising to a louvered vent
static func _build_roof(root: Node3D, dark: Material, rib: Material, gasket: Material) -> void:
	var roof := Node3D.new()
	roof.name = "ShedRoofKit"
	root.add_child(roof)
	var y0 := WALL_H + 0.08
	var yk := 4.2
	var outer := _verts(1.13)
	var inner := _verts(0.2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a: Vector2 = outer[i]
		var b: Vector2 = outer[(i + 1) % 8]
		var c: Vector2 = inner[(i + 1) % 8]
		var d: Vector2 = inner[i]
		_TwHouse._slab(st, [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(c.x, yk, c.y), Vector3(d.x, yk, d.y)], 0.16)
	_TwHouse._mesh_node(roof, st, dark, true)
	# eave band
	for i in 8:
		var p: Vector2 = outer[i]
		var q: Vector2 = outer[(i + 1) % 8]
		var dd := q - p
		var L := dd.length()
		dd = dd / L
		var m := (p + q) * 0.5
		_TwHouse._box(roof, Vector3(m.x, y0 - 0.16, m.y), Vector3(L, 0.16, 0.06), rib, atan2(-dd.y, dd.x), false)
	# vent: a louvered drum on the apex
	var vt := _verts(0.17)
	for i in 8:
		var p2: Vector2 = vt[i]
		var q2: Vector2 = vt[(i + 1) % 8]
		var d3 := q2 - p2
		var L3 := d3.length()
		d3 = d3 / L3
		var m2 := (p2 + q2) * 0.5
		var yw := atan2(-d3.y, d3.x)
		for k in 5:
			_TwHouse._box(roof, Vector3(m2.x, yk - 0.05 + k * 0.17, m2.y), Vector3(L3, 0.07, 0.05), gasket, yw, false)
		_TwHouse._box(roof, Vector3(p2.x, yk - 0.05, p2.y), Vector3(0.07, 0.9, 0.07), rib, 0.0, false)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cv := _verts(0.25)
	_fan(cap, cv, yk + 0.9, true)
	_fan(cap, cv, yk + 0.84, false)
	for i in 8:
		var a2: Vector2 = cv[i]
		var b2: Vector2 = cv[(i + 1) % 8]
		var o := ((a2 + b2) * 0.5).normalized()
		_TwHouse._quad(cap, Vector3(a2.x, yk + 0.84, a2.y), Vector3(b2.x, yk + 0.84, b2.y), Vector3(b2.x, yk + 0.9, b2.y), Vector3(a2.x, yk + 0.9, a2.y), Vector3(o.x, 0, o.y))
	_TwHouse._mesh_node(roof, cap, dark)
	# an octagonal ceiling so the underside of the roof does not show from inside
	var cl := SurfaceTool.new()
	cl.begin(Mesh.PRIMITIVE_TRIANGLES)
	_fan(cl, _verts(1.0), 3.03, false)
	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.82, 0.83, 0.84)
	ceil_mat.roughness = 0.9
	_TwHouse._mesh_node(root, cl, ceil_mat, false, false)
