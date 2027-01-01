extends RefCounted
# Shela's house redesign (Test World only), after Building Handoff v3.1: a rounded lounge bay on the south side, a low hip roof with a raised
# glazed lantern, corner ribs, concrete feet and the cream and slate kit from building_kit_v1. The furnished interior is untouched.
# Everything is in house-local metres (x east, z south, origin at the house centre on the ground); the caller passes the house node.

const _Mine = preload("res://scripts/tw_mine.gd")
const KIT := "building_kit_v1"
const SOUTH_Z := 5.79            # centre of the south wall
const BAY_C := Vector2(5.425, 5.8)  # bay centre (x, z)
const BAY_A := 1.575              # half width
const BAY_B := 2.35              # depth of the bay out from the wall
const BAY_X0 := 3.85             # the opening in the south wall
const BAY_X1 := 7.0
const WALL_H := 3.0

static var _mats := {}

static func _kit_mat(base: String, scale_m: float, tint := Color.WHITE, rough_mul := 1.0) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [base, scale_m, tint]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	var ta: Texture2D = _Mine.art_tex(KIT, base + "_a")
	if ta != null:
		m.albedo_texture = ta
	m.albedo_color = tint
	var tn: Texture2D = _Mine.art_tex(KIT, base + "_n")
	if tn != null:
		m.normal_enabled = true
		m.normal_texture = tn
		m.normal_scale = 0.8
	var to: Texture2D = _Mine.art_tex(KIT, base + "_orm")
	if to != null:
		m.roughness_texture = to
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.ao_enabled = true
		m.ao_texture = to
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.metallic_texture = to
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.metallic = 0.55
	m.roughness = clampf(0.85 * rough_mul, 0.0, 1.0)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE / scale_m
	m.texture_repeat = true
	_mats[key] = m
	return m

static func _glass_mat() -> StandardMaterial3D:
	if _mats.has("glass"):
		return _mats["glass"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.72, 0.78, 0.32)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.2
	m.metallic_specular = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["glass"] = m
	return m

# ---------------------------------------------------------------- mesh helpers
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, want: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 1e-8:
		return
	n = n.normalized()
	# Godot front faces are clockwise: the cross product of a clockwise triangle points away from the viewer
	if n.dot(want) > 0.0:
		var t := b
		b = c
		c = t
		n = -n
	for p in [a, b, c]:
		st.set_normal(-n)
		st.add_vertex(p)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, want: Vector3) -> void:
	_tri(st, a, b, c, want)
	_tri(st, a, c, d, want)

static func _mesh_node(parent: Node3D, st: SurfaceTool, mat: Material, collide := false, shadow := true) -> MeshInstance3D:
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := mesh.create_trimesh_shape()
		sh.backface_collision = true
		cs.shape = sh
		body.add_child(cs)
		parent.add_child(body)
	return mi

static func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, yaw := 0.0, solid := false) -> Node3D:
	var holder: Node3D = StaticBody3D.new() if solid else Node3D.new()
	holder.position = pos + Vector3(0, size.y * 0.5, 0)
	holder.rotation.y = yaw
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	holder.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		holder.add_child(cs)
	parent.add_child(holder)
	return holder

# a thin sloped slab: four corners of the top surface (ordered round the edge), thickness straight down
static func _slab(st: SurfaceTool, p: Array, thick: float) -> void:
	var up := Vector3.UP
	var dn := Vector3(0, -thick, 0)
	_quad(st, p[0], p[1], p[2], p[3], up)
	_quad(st, p[3] + dn, p[2] + dn, p[1] + dn, p[0] + dn, Vector3.DOWN)
	for i in 4:
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % 4]
		var out: Vector3 = ((a + b) * 0.5 - (p[0] + p[1] + p[2] + p[3]) * 0.25)
		out.y = 0.0
		_quad(st, a, b, b + dn, a + dn, out)

# ---------------------------------------------------------------- carving the wall opening out of the model
# removes the part of every shell triangle that lies inside the box (clips triangles against the box planes)
static func carve(model: Node3D, box: AABB) -> void:
	# loose window panes that the painted-look pass added (unnamed meshes) go with the wall
	for n in model.get_children():
		if n is MeshInstance3D and String(n.name).begins_with("@") and true and (n as MeshInstance3D).mesh != null:
			var c: Vector3 = (n as Node3D).transform * (n as MeshInstance3D).get_aabb().get_center()
			if box.has_point(c):
				n.queue_free()
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nm := String(mi.name)
		if nm.begins_with("lib_") or nm == "tile" or nm.begins_with("fabric"):
			continue
		if mi.mesh == null or not (mi.mesh is ArrayMesh) or not mi.get_aabb().intersects(box):
			continue
		var src: ArrayMesh = mi.mesh
		var out := ArrayMesh.new()
		for si in src.get_surface_count():
			var arr: Array = src.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				idx = PackedInt32Array()
				for i in verts.size():
					idx.append(i)
			var nrms = arr[Mesh.ARRAY_NORMAL]
			var uvs = arr[Mesh.ARRAY_TEX_UV]
			var cols = arr[Mesh.ARRAY_COLOR]
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var mat := src.surface_get_material(si)
			if mat != null:
				st.set_material(mat)
			var t := 0
			while t + 2 < idx.size():
				var poly: Array = []
				for k in 3:
					var vi: int = idx[t + k]
					poly.append({"p": verts[vi], "n": (nrms[vi] if nrms != null else Vector3.UP), "u": (uvs[vi] if uvs != null else Vector2.ZERO), "c": (cols[vi] if cols != null else Color.WHITE)})
				var pieces := _subtract([poly], box)
				for pc in pieces:
					for f in range(1, pc.size() - 1):
						for q in [pc[0], pc[f], pc[f + 1]]:
							st.set_normal(q["n"])
							st.set_uv(q["u"])
							st.set_color(q["c"])
							st.add_vertex(q["p"])
				t += 3
			if uvs != null:
				st.generate_tangents()
			var sub := st.commit()
			if sub.get_surface_count() > 0:
				var a2: Array = sub.surface_get_arrays(0)
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
				out.surface_set_material(out.get_surface_count() - 1, mat)
		mi.mesh = out

static func _lerp_v(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	return {"p": (a["p"] as Vector3).lerp(b["p"], t), "n": ((a["n"] as Vector3).lerp(b["n"], t)).normalized(), "u": (a["u"] as Vector2).lerp(b["u"], t), "c": (a["c"] as Color).lerp(b["c"], t)}

# splits a convex polygon by the plane (axis, value); returns [below(<=value part), above]
static func _split(poly: Array, axis: int, value: float) -> Array:
	var lo: Array = []
	var hi: Array = []
	var n := poly.size()
	for i in n:
		var a: Dictionary = poly[i]
		var b: Dictionary = poly[(i + 1) % n]
		var da: float = (a["p"] as Vector3)[axis] - value
		var db: float = (b["p"] as Vector3)[axis] - value
		if da <= 0.0:
			lo.append(a)
		if da >= 0.0:
			hi.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			var t := da / (da - db)
			var m := _lerp_v(a, b, t)
			lo.append(m)
			hi.append(m)
	return [lo, hi]

# polygon pieces outside the box
static func _subtract(polys: Array, box: AABB) -> Array:
	var outside: Array = []
	var inside: Array = polys
	for axis in 3:
		var lo_v: float = box.position[axis]
		var hi_v: float = box.position[axis] + box.size[axis]
		var next_inside: Array = []
		for pl in inside:
			var s1 := _split(pl, axis, lo_v)
			if s1[0].size() >= 3:
				outside.append(s1[0])
			if s1[1].size() >= 3:
				var s2 := _split(s1[1], axis, hi_v)
				if s2[1].size() >= 3:
					outside.append(s2[1])
				if s2[0].size() >= 3:
					next_inside.append(s2[0])
		inside = next_inside
	return outside

# the old white siding becomes the cream of the kit (the blue shutters go sand-coloured with it)
static func _tint_siding(model: Node3D) -> void:
	if model == null:
		return
	var walls := _kit_mat("kit_pvc_cream", 2.4)
	var trim := _kit_mat("kit_pvc_slate", 1.6)
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nm := String(mi.name)
		if (nm == "vinyl_a" or nm == "vinyl_b") and mi.mesh != null:
			for si in mi.mesh.get_surface_count():
				mi.set_surface_override_material(si, walls if nm == "vinyl_a" else trim)

# ---------------------------------------------------------------- the build
static func bay_pt(th: float, grow := 0.0) -> Vector3:
	return Vector3(BAY_C.x + (BAY_A + grow) * cos(th), 0.0, SOUTH_Z + (BAY_B + grow) * sin(th))

static func build(crater: Node3D, g: Vector3, model: Node3D, roof_model: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "TwHouseKit"
	root.position = g
	crater.add_child(root)
	# open the south wall for the lounge bay (the model and its colliders)
	if model != null:
		carve(model, AABB(Vector3(BAY_X0, -0.5, SOUTH_Z - 0.5), Vector3(BAY_X1 - BAY_X0, 4.6, 2.4)))
	if roof_model != null:
		# keep only the ceiling panel of the old roof; the new kit roof replaces the rest
		for n in roof_model.find_children("*", "MeshInstance3D", true, false):
			if String((n as MeshInstance3D).name) != "plaster_in":
				(n as MeshInstance3D).visible = false
	_tint_siding(model)
	var cream := _kit_mat("kit_pvc_cream", 2.4)
	var slate := _kit_mat("kit_roof_shell_slate", 2.2, Color(0.98, 0.82, 0.70))
	var dark := _kit_mat("kit_roof_shell_dark_steel", 2.0)
	var rib := _kit_mat("kit_rib_alu", 1.5, Color.WHITE, 0.7)
	var foot := _kit_mat("kit_concrete_foot", 1.8)
	var gasket := _kit_mat("kit_gasket_charcoal", 1.0)
	var glass := _glass_mat()
	_build_bay(root, cream, rib, foot, gasket, glass, slate)
	var roof := _build_roof(root, slate, dark, rib, glass, gasket)
	_build_trim(root, rib, foot)
	# the bay has its own lamp
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(BAY_C.x, 2.5, SOUTH_Z + 0.6)
	lamp.omni_range = 5.0
	lamp.light_energy = 0.9
	lamp.light_color = Color(1.0, 0.9, 0.75)
	root.add_child(lamp)
	return roof

static func _build_bay(root: Node3D, cream: Material, rib: Material, foot: Material, gasket: Material, glass: Material, slate: Material) -> void:
	var n := 14
	var top := WALL_H + 0.05
	var pts: Array = []
	for i in n + 1:
		pts.append(bay_pt(PI * float(i) / float(n)))
	# floor (walkable) from the wall line out to the curve
	var fl := SurfaceTool.new()
	fl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c0 := Vector3(BAY_C.x, 0.12, SOUTH_Z - 0.2)
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		_tri(fl, c0, a + Vector3(0, 0.12, 0), b + Vector3(0, 0.12, 0), Vector3.UP)
	_tri(fl, Vector3(BAY_X0, 0.12, SOUTH_Z - 0.2), Vector3(BAY_X1, 0.12, SOUTH_Z - 0.2), c0, Vector3.UP)
	_mesh_node(root, fl, _kit_mat("kit_pvc_canvas_sand", 1.6, Color(0.82, 0.74, 0.62)), true, false)
	# curved wall: sill panel, glazing band, header panel, with a rib at every joint
	var sill := SurfaceTool.new()
	sill.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hdr := SurfaceTool.new()
	hdr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gl := SurfaceTool.new()
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := SurfaceTool.new()
	inner.begin(Mesh.PRIMITIVE_TRIANGLES)
	var th := 0.16
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var mid := (a + b) * 0.5
		var out := Vector3((mid.x - BAY_C.x) / (BAY_A * BAY_A), 0, (mid.z - SOUTH_Z) / (BAY_B * BAY_B)).normalized()
		var ao := a + out * th
		var bo := b + out * th
		# sill 0.12..0.95, glazing 0.95..2.5, header 2.5..top
		_quad(sill, ao + Vector3(0, 0.0, 0), bo, bo + Vector3(0, 0.95, 0), ao + Vector3(0, 0.95, 0), out)
		_quad(sill, a + Vector3(0, 0.95, 0), b + Vector3(0, 0.95, 0), b, a, -out)
		_quad(hdr, ao + Vector3(0, 2.5, 0), bo + Vector3(0, 2.5, 0), bo + Vector3(0, top, 0), ao + Vector3(0, top, 0), out)
		_quad(hdr, a + Vector3(0, top, 0), b + Vector3(0, top, 0), b + Vector3(0, 2.5, 0), a + Vector3(0, 2.5, 0), -out)
		_quad(gl, a + Vector3(0, 0.95, 0) + out * 0.05, b + Vector3(0, 0.95, 0) + out * 0.05, b + Vector3(0, 2.5, 0) + out * 0.05, a + Vector3(0, 2.5, 0) + out * 0.05, out)
		# collision: a solid box per segment (full height), so the player cannot step through the glazing
		var seglen := a.distance_to(b)
		var yaw := atan2(-(b.z - a.z), (b.x - a.x))
		var body := _box(root, mid + out * (th * 0.5) + Vector3(0, 0.0, 0), Vector3(seglen + 0.02, WALL_H, th), gasket, yaw, true)
		(body.get_child(0) as MeshInstance3D).visible = false
		# rib at the joint
		_box(root, a + out * 0.09, Vector3(0.11, top + 0.05, 0.14), rib, yaw)
	_box(root, (pts[n] as Vector3) + Vector3(0.1, 0, 0.0), Vector3(0.11, top + 0.05, 0.14), rib, 0.0)
	_mesh_node(root, sill, cream)
	_mesh_node(root, hdr, cream)
	_mesh_node(root, gl, glass, false, false)
	# concrete foot ring (a low band round the curve)
	var ft := SurfaceTool.new()
	ft.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var mid := (a + b) * 0.5
		var out := Vector3((mid.x - BAY_C.x) / (BAY_A * BAY_A), 0, (mid.z - SOUTH_Z) / (BAY_B * BAY_B)).normalized()
		var ao := a + out * 0.24
		var bo := b + out * 0.24
		_quad(ft, ao + Vector3(0, -0.15, 0), bo + Vector3(0, -0.15, 0), bo + Vector3(0, 0.5, 0), ao + Vector3(0, 0.5, 0), out)
		_quad(ft, ao + Vector3(0, 0.5, 0), bo + Vector3(0, 0.5, 0), b + out * 0.1 + Vector3(0, 0.5, 0), a + out * 0.1 + Vector3(0, 0.5, 0), Vector3.UP)
	_mesh_node(root, ft, foot)
	# roof of the bay: a shallow dome cap fan in slate, with an aluminum fascia band round the edge
	var rf := SurfaceTool.new()
	rf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apex := Vector3(BAY_C.x, top + 0.42, SOUTH_Z - 0.3)
	var ro := 0.4
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var oa := Vector3(a.x - BAY_C.x, 0, a.z - SOUTH_Z).normalized() * ro
		var ob := Vector3(b.x - BAY_C.x, 0, b.z - SOUTH_Z).normalized() * ro
		var ea := a + oa + Vector3(0, top + 0.02, 0)
		var eb := b + ob + Vector3(0, top + 0.02, 0)
		_tri(rf, apex, ea, eb, Vector3.UP)
		_quad(rf, ea, eb, eb + Vector3(0, -0.2, 0), ea + Vector3(0, -0.2, 0), (oa + ob).normalized())
		_tri(rf, ea + Vector3(0, -0.2, 0), eb + Vector3(0, -0.2, 0), Vector3(BAY_C.x, top - 0.18, SOUTH_Z - 0.3), Vector3.DOWN)
	_tri(rf, apex, Vector3(BAY_X0 - 0.0, top + 0.02, SOUTH_Z - 0.3), Vector3(BAY_X1, top + 0.02, SOUTH_Z - 0.3), Vector3.UP)
	_mesh_node(root, rf, slate)
	# a curved bench along the inside of the glazing (walk-around space stays clear in the middle)
	var bench := _kit_mat("kit_pvc_russet", 1.2, Color(0.8, 0.7, 0.58))
	for i in range(2, n - 2):
		var a: Vector3 = bay_pt(PI * float(i) / float(n), -0.3)
		var b: Vector3 = bay_pt(PI * float(i + 1) / float(n), -0.3)
		var mid := (a + b) * 0.5
		var yaw := atan2(-(b.z - a.z), (b.x - a.x))
		_box(root, mid + Vector3(0, 0.1, 0), Vector3(a.distance_to(b) + 0.02, 0.42, 0.5), bench, yaw, true)
	# jambs and header of the opening (hide the cut edge of the wall)
	_box(root, Vector3(BAY_X0, 0, SOUTH_Z), Vector3(0.14, top, 0.5), rib)
	_box(root, Vector3(BAY_X1, 0, SOUTH_Z), Vector3(0.14, top, 0.5), rib)

static func _hip_pt(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)

static func _build_roof(root: Node3D, slate: Material, dark: Material, rib: Material, glass: Material, gasket: Material) -> Node3D:
	var roof := Node3D.new()
	roof.name = "HouseRoofKit"
	root.add_child(roof)
	var ov := 0.6
	var X := 7.62 + ov
	var Zs := 5.79 + ov
	var Zn := -5.79 - ov
	var y0 := 3.42
	var yr := 4.55          # ridge
	var rx := 3.4           # half length of the ridge
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# four hip faces as slabs (south, north, east, west)
	_slab(st, [Vector3(-X, y0, Zs), Vector3(X, y0, Zs), Vector3(rx, yr, 0.0), Vector3(-rx, yr, 0.0)], 0.2)
	_slab(st, [Vector3(X, y0, Zn), Vector3(-X, y0, Zn), Vector3(-rx, yr, 0.0), Vector3(rx, yr, 0.0)], 0.2)
	_slab(st, [Vector3(X, y0, Zs), Vector3(X, y0, Zn), Vector3(rx, yr, 0.0), Vector3(rx, yr, 0.0) + Vector3(0, 0, 0.001)], 0.2)
	_slab(st, [Vector3(-X, y0, Zn), Vector3(-X, y0, Zs), Vector3(-rx, yr, 0.0) + Vector3(0, 0, 0.001), Vector3(-rx, yr, 0.0)], 0.2)
	_mesh_node(roof, st, slate)
	# kitchen bump-out roof: a low slab sloping to the north
	var kb := SurfaceTool.new()
	kb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kz0 := -5.5
	var kz1 := -8.84 - ov
	_slab(kb, [Vector3(-0.6, 3.66, kz0), Vector3(X, 3.66, kz0), Vector3(X, 3.2, kz1), Vector3(-0.6, 3.2, kz1)], 0.2)
	_mesh_node(roof, kb, slate)
	# fascia: an aluminum band round the eaves
	var fw := 0.2
	_box(roof, Vector3(0, y0 - 0.2, Zs - 0.02), Vector3(2 * X, fw, 0.07), rib)
	_box(roof, Vector3(0, y0 - 0.2, Zn + 0.02), Vector3(2 * X, fw, 0.07), rib)
	_box(roof, Vector3(X - 0.02, y0 - 0.2, 0), Vector3(0.07, fw, 2 * Zs), rib)
	_box(roof, Vector3(-X + 0.02, y0 - 0.2, 0), Vector3(0.07, fw, 2 * Zs), rib)
	_box(roof, Vector3((X - 0.6) * 0.5, 3.0, kz1 + 0.02), Vector3(X + 0.6, fw, 0.07), rib)
	# ridge cap
	_box(roof, Vector3(0, yr - 0.02, 0), Vector3(2 * rx + 0.2, 0.1, 0.22), rib)
	# the raised roof lantern on the ridge
	var lx := 2.5
	var lz := 1.0
	var ly := yr - 0.35
	var lh := 1.05
	var ln := SurfaceTool.new()
	ln.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sgn in [-1.0, 1.0]:
		_quad(ln, Vector3(-lx, ly, sgn * lz), Vector3(lx, ly, sgn * lz), Vector3(lx, ly + lh, sgn * lz), Vector3(-lx, ly + lh, sgn * lz), Vector3(0, 0, sgn))
		_quad(ln, Vector3(sgn * lx, ly, -lz), Vector3(sgn * lx, ly, lz), Vector3(sgn * lx, ly + lh, lz), Vector3(sgn * lx, ly + lh, -lz), Vector3(sgn, 0, 0))
	_mesh_node(roof, ln, glass, false, false)
	# lantern frame: corner posts, mullions, a sill beam and a cap with an overhang
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(roof, Vector3(sx * lx, ly, sz * lz), Vector3(0.12, lh, 0.12), rib)
	for k in range(-1, 2):
		_box(roof, Vector3(k * lx * 0.66, ly, lz), Vector3(0.07, lh, 0.07), rib)
		_box(roof, Vector3(k * lx * 0.66, ly, -lz), Vector3(0.07, lh, 0.07), rib)
	_box(roof, Vector3(0, ly + lh * 0.5, lz), Vector3(2 * lx, 0.06, 0.08), rib)
	_box(roof, Vector3(0, ly + lh * 0.5, -lz), Vector3(2 * lx, 0.06, 0.08), rib)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cy := ly + lh
	_slab(cap, [Vector3(-lx - 0.4, cy + 0.06, lz + 0.4), Vector3(lx + 0.4, cy + 0.06, lz + 0.4), Vector3(lx + 0.4, cy + 0.18, -lz - 0.4), Vector3(-lx - 0.4, cy + 0.18, -lz - 0.4)], 0.14)
	_mesh_node(roof, cap, dark)
	return roof

# corner ribs, concrete feet and a rib under each gable edge so the building reads as bolted aluminum on precast
static func _build_trim(root: Node3D, rib: Material, foot: Material) -> void:
	var xo := 7.93
	var zs := 6.02
	var zn_main := -6.05
	var zn_k := -9.02
	var h := 3.4
	# corner ribs
	for c in [Vector3(-xo, 0, zs), Vector3(xo, 0, zs), Vector3(-xo, 0, zn_main), Vector3(xo, 0, zn_k), Vector3(0.0, 0, zn_k), Vector3(0.0, 0, zn_main)]:
		_box(root, c, Vector3(0.16, h, 0.16), rib)
	# concrete feet along the base, skipping the door and the bay opening
	var fy := -0.15
	var fh := 0.62
	_box(root, Vector3(-4.3, fy, zs), Vector3(7.2, fh, 0.2), foot)      # south, west of the door
	_box(root, Vector3(2.35, fy, zs), Vector3(3.1, fh, 0.2), foot)      # south, between the door and the bay
	_box(root, Vector3(7.5, fy, zs), Vector3(0.95, fh, 0.2), foot)
	_box(root, Vector3(-xo, fy, (zs + zn_main) * 0.5), Vector3(0.2, fh, zs - zn_main), foot)
	_box(root, Vector3(xo, fy, (zs + zn_k) * 0.5), Vector3(0.2, fh, zs - zn_k), foot)
	_box(root, Vector3(-4.0, fy, zn_main), Vector3(7.9, fh, 0.2), foot)
	_box(root, Vector3(4.0, fy, zn_k), Vector3(7.9, fh, 0.2), foot)
	_box(root, Vector3(0.0, fy, (zn_k + zn_main) * 0.5), Vector3(0.2, fh, zn_main - zn_k), foot)
