extends RefCounted
# Orrery Pit (Test World only): five fenced construction sites that show the city growing (ChatGPT concept HANDOFF_ORRERY_CONSTRUCTION_V1).
# CS-01 foundation, CS-02 framing, CS-03 apartment shell, CS-04 shop enclosure, CS-05 nearly finished office.
# Static scenery only: gates closed, no interiors, no workers, no timers. Each site is one fenced parcel painted as dirt, with a short gravel
# apron at the gate. Framing and props are merged into one mesh per material per site. Feet in the data, metres in the engine.
# Site frames are world aligned (X east, Z south) and centred on the parcel; the three buildings with real walls come from tw_orrery_arch.gd.

const _Arch = preload("res://scripts/tw_orrery_arch.gd")
const FT := 0.3048
const DIRT := 4
const GRAVEL := 2

# id: [parcel min x, min z, width, depth, gate side, label, stage percent]
const SITES := {
	"CS1": [-110.0, -570.0, 58.0, 48.0, "S", "Residential house", 10],
	"CS2": [-250.0, 530.0, 66.0, 54.0, "E", "Single-family house", 30],
	"CS3": [80.0, 340.0, 98.0, 72.0, "S", "Apartment building", 50],
	"CS4": [580.0, -190.0, 84.0, 62.0, "S", "Commercial store", 75],
	"CS5": [310.0, -470.0, 80.0, 64.0, "N", "Professional office", 90],
}

const LUMBER := "#d9c08c"
const PLY := "#c9a56a"
const CONC := "#a9a9a3"
const STEEL := "#3b3d40"
const ORANGE := "#ef6a1c"
const YELLOW := "#f0c030"
const BLOCK := "wall_precast_blocks"

# ------------------------------------------------------------------ entry point
static func build_all(pit: Node3D) -> void:
	_register_buildings()
	for id in SITES:
		var s: Array = SITES[id]
		var px: float = s[0]
		var pz: float = s[1]
		var w: float = s[2]
		var d: float = s[3]
		var gate := String(s[4])
		# painted ground: dirt inside the parcel, gravel apron from the gate to the street
		var g = pit.get("_ground")
		if g != null:
			g.rect(px, pz, w, d, DIRT)
			match gate:
				"S": g.rect(px + w * 0.5 - 6.0, pz + d - 1.0, 12.0, 14.0, GRAVEL)
				"N": g.rect(px + w * 0.5 - 6.0, pz - 13.0, 12.0, 14.0, GRAVEL)
				"E": g.rect(px + w - 1.0, pz + d * 0.5 - 6.0, 14.0, 12.0, GRAVEL)
				_: g.rect(px - 13.0, pz + d * 0.5 - 6.0, 14.0, 12.0, GRAVEL)
		var holder := Node3D.new()
		holder.name = "Site_" + String(id)
		holder.position = pit.call("local_ground", Vector2(px + w * 0.5, pz + d * 0.5))
		pit.add_child(holder)
		var body := StaticBody3D.new()
		holder.add_child(body)
		var bufs := {}
		_fence(bufs, body, w, d, gate)
		_notice(pit, holder, w, d, gate, String(s[5]), int(s[6]))
		match id:
			"CS1": _cs1(bufs, pit, holder)
			"CS2": _cs2(bufs)
			"CS3": _cs3(bufs, pit, px, pz, w, d)
			"CS4": _cs4(bufs, pit, px, pz, w, d)
			"CS5": _cs5(bufs, pit, px, pz, w, d)
		_commit(pit, holder, bufs)

# The three sites with real walls are arch buildings with a few extra rows of data.
static func _register_buildings() -> void:
	var common := {"shed": "none", "ridge": "X", "frame": "painted_dark_steel", "glaze": "glass_smoke_blue"}
	var b3 := {"name": "Apartment building (under construction)", "w": 76.0, "d": 48.0, "st": 2, "front": "S", "wh": 22.0, "roof": "none", "top": 22.0,
		"wall": "wall_precast_blocks", "accent": "painted_dark_steel", "rmat": "roof_charcoal_standing_seam"}
	b3.merge(common)
	var b4 := {"name": "Commercial store (under construction)", "w": 64.0, "d": 42.0, "st": 1, "front": "S", "wh": 13.0, "roof": "gable", "top": 19.0,
		"wall": "wall_slate_siding", "accent": "painted_dark_steel", "rmat": "roof_charcoal_standing_seam"}
	b4.merge(common)
	var b5 := {"name": "Professional office (nearly finished)", "w": 60.0, "d": 44.0, "st": 2, "front": "N", "wh": 22.0, "roof": "hip", "top": 28.0,
		"wall": "wall_cream_stucco", "accent": "wall_precast_blocks", "rmat": "roof_charcoal_standing_seam"}
	b5.merge(common)
	_Arch.XB["CS3"] = b3
	_Arch.XB["CS4"] = b4
	_Arch.XB["CS5"] = b5
	var xo: Array = _Arch.XO
	xo.clear()
	# CS3: vacant openings (no glass yet): entry 6x8, two rows of 5x5 at sills 3 and 14, sides and a partly filled rear
	xo.append(["CS3", "S", "open", 35.0, 0.0, 6.0, 8.0])
	for sill in [3.0, 14.0]:
		for x0 in [6.0, 18.0, 50.0, 62.0]:
			xo.append(["CS3", "S", "open", x0, sill, 5.0, 5.0])
		for sd in ["E", "W"]:
			for x0 in [6.0, 19.0, 32.0]:
				xo.append(["CS3", sd, "open", x0, sill, 5.0, 5.0])
	for x0 in [6.0, 18.0, 50.0, 62.0]:                     # rear: only the upper row is open, the lower row is block infill
		xo.append(["CS3", "N", "open", x0, 14.0, 5.0, 5.0])
	# CS4: entry 4x7.5 centred, two 18x6 display openings at a 2 ft sill (left glazed, right still open), small side windows
	xo.append(["CS4", "S", "door", 30.0, 0.0, 4.0, 7.5])
	xo.append(["CS4", "S", "window", 5.0, 2.0, 18.0, 6.0])
	xo.append(["CS4", "S", "open", 41.0, 2.0, 18.0, 6.0])
	xo.append(["CS4", "W", "window", 8.0, 4.0, 4.0, 4.0])
	xo.append(["CS4", "W", "window", 28.0, 4.0, 4.0, 4.0])
	# CS5: double door 6x8, four windows per floor 5x4.5 at sills 3 and 14, windows on both sides
	xo.append(["CS5", "N", "double_door", 27.0, 0.0, 6.0, 8.0])
	for sill in [3.0, 14.0]:
		for x0 in [6.0, 17.0, 38.0, 49.0]:
			xo.append(["CS5", "N", "window", x0, sill, 5.0, 4.5])
		for sd in ["E", "W"]:
			for x0 in [10.0, 26.0]:
				xo.append(["CS5", sd, "window", x0, sill, 5.0, 4.5])
		for x0 in [8.0, 28.0, 45.0]:
			xo.append(["CS5", "S", "window", x0, sill, 5.0, 4.5])
	var xd: Array = _Arch.XD
	xd.clear()
	xd.append(["CS4", "S", "steel canopy", 27.0, 9.0, 10.0, 0.4, 3.0, 0.0])     # partial canopy frame over the entry, fascia not finished
	xd.append(["CS5", "N", "porch canopy", 24.0, 9.5, 12.0, 0.4, 5.0, 0.0])

# ------------------------------------------------------------------ fence, notice, cones
static func _fence(bufs: Dictionary, body: StaticBody3D, w: float, d: float, gate: String) -> void:
	var hx := w * 0.5 - 3.0
	var hz := d * 0.5 - 3.0
	var gw := 10.0
	# four sides: (start, end) corner points; the gate is a closed double panel centred on its side
	var sides := {"N": [Vector2(-hx, -hz), Vector2(hx, -hz)], "S": [Vector2(-hx, hz), Vector2(hx, hz)],
		"W": [Vector2(-hx, -hz), Vector2(-hx, hz)], "E": [Vector2(hx, -hz), Vector2(hx, hz)]}
	for sd in sides:
		var a: Vector2 = sides[sd][0]
		var b: Vector2 = sides[sd][1]
		var seg := a.distance_to(b)
		var dir := (b - a) / seg
		var n := maxi(2, int(ceil(seg / 8.0)))
		for k in n + 1:
			var p := a + dir * (seg * float(k) / float(n))
			_Arch._bx(bufs, "timber_planks", Vector3(p.x, 2.6, p.y), Vector3(0.45, 5.2, 0.45))
		var mid := (a + b) * 0.5
		var along_x: bool = absf(dir.x) > 0.5
		var sz := Vector3(seg, 3.6, 0.1) if along_x else Vector3(0.1, 3.6, seg)
		_Arch._bx(bufs, "#7f8b86", Vector3(mid.x, 2.6, mid.y), sz)
		for ry in [0.9, 4.7]:
			var rs := Vector3(seg, 0.25, 0.3) if along_x else Vector3(0.3, 0.25, seg)
			_Arch._bx(bufs, "painted_dark_steel", Vector3(mid.x, ry, mid.y), rs)
		# collision: one thin wall per side (the gate is closed)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = (Vector3(seg, 5.0, 0.6) if along_x else Vector3(0.6, 5.0, seg)) * FT
		cs.shape = bs
		cs.position = Vector3(mid.x, 2.5, mid.y) * FT
		body.add_child(cs)
		if sd == gate:
			# closed gate: two leaves with an orange and white striped top bar, drawn just proud of the fence
			var off := Vector3(0.0, 0.0, 0.0)
			match gate:
				"S": off = Vector3(0, 0, 0.35)
				"N": off = Vector3(0, 0, -0.35)
				"E": off = Vector3(0.35, 0, 0)
				_: off = Vector3(-0.35, 0, 0)
			var gsz := Vector3(gw, 4.0, 0.15) if along_x else Vector3(0.15, 4.0, gw)
			_Arch._bx(bufs, "#a7b0ad", Vector3(mid.x, 2.8, mid.y) + off, gsz)
			var bsz := Vector3(gw, 0.5, 0.2) if along_x else Vector3(0.2, 0.5, gw)
			_Arch._bx(bufs, ORANGE, Vector3(mid.x, 4.3, mid.y) + off * 1.2, bsz)
			for sgn in [-1.0, 1.0]:
				var gp := Vector3(mid.x, 2.6, mid.y) + (Vector3(sgn * gw * 0.5, 0, 0) if along_x else Vector3(0, 0, sgn * gw * 0.5))
				_Arch._bx(bufs, "painted_dark_steel", gp, Vector3(0.6, 5.4, 0.6))
			# cones either side of the gate, outside the fence
			for sgn in [-1.0, 1.0]:
				var cp := Vector3(mid.x, 0.0, mid.y) + (Vector3(sgn * (gw * 0.5 + 2.5), 0, 0) if along_x else Vector3(0, 0, sgn * (gw * 0.5 + 2.5))) + off * 6.0
				_cone(bufs, cp)

static func _cone(bufs: Dictionary, p: Vector3) -> void:
	_Arch._bx(bufs, ORANGE, p + Vector3(0, 0.07, 0), Vector3(1.1, 0.14, 1.1))
	_Arch._bx(bufs, ORANGE, p + Vector3(0, 0.9, 0), Vector3(0.55, 1.6, 0.55))
	_Arch._bx(bufs, "#f2f2ee", p + Vector3(0, 1.1, 0), Vector3(0.6, 0.3, 0.6))

# A yellow notice board on two posts beside the gate (Test World text; the real sign art can replace it later).
static func _notice(pit: Node3D, holder: Node3D, w: float, d: float, gate: String, label: String, pct: int) -> void:
	var hx := w * 0.5 - 3.0
	var hz := d * 0.5 - 3.0
	var pos := Vector3.ZERO
	var yaw := 0.0
	match gate:
		"S":
			pos = Vector3(-hx + 4.0, 4.4, hz + 0.6)
		"N":
			pos = Vector3(hx - 4.0, 4.4, -hz - 0.6)
			yaw = PI
		"E":
			pos = Vector3(hx + 0.6, 4.4, -hz + 4.0)
			yaw = PI * 0.5
		_:
			pos = Vector3(-hx - 0.6, 4.4, hz - 4.0)
			yaw = -PI * 0.5
	var bd := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.0, 2.4, 0.15) * FT
	bm.material = pit.call("_mat", Color(YELLOW), 0.8)
	bd.mesh = bm
	bd.position = pos * FT
	bd.rotation.y = yaw
	holder.add_child(bd)
	var lb := Label3D.new()
	lb.text = "CONSTRUCTION SITE\nAuthorized personnel only\n%s  (%d%% complete)" % [label, pct]
	lb.font_size = 48
	lb.pixel_size = 0.0035
	lb.modulate = Color(0.1, 0.09, 0.07)
	lb.outline_size = 0
	lb.double_sided = true
	lb.position = Vector3(0, 0, 0.1)
	lb.rotation.y = 0.0
	bd.add_child(lb)

# ------------------------------------------------------------------ shared props
static func _pallet(bufs: Dictionary, p: Vector3, mat: String, layers: int, lw := 3.8, ld := 3.4, lh := 0.7) -> void:
	_Arch._bx(bufs, "timber_planks", p + Vector3(0, 0.3, 0), Vector3(lw + 0.3, 0.5, ld + 0.2))
	for k in layers:
		_Arch._bx(bufs, mat, p + Vector3(0, 0.55 + lh * (float(k) + 0.5), 0), Vector3(lw, lh - 0.05, ld))

static func _wheelbarrow(bufs: Dictionary, p: Vector3) -> void:
	_Arch._bx(bufs, "#2f5f7f", p + Vector3(0, 1.3, 0), Vector3(2.6, 0.9, 2.0))
	_Arch._bx(bufs, STEEL, p + Vector3(1.6, 0.6, 0), Vector3(0.3, 1.2, 0.9))
	_Arch._bx(bufs, "timber_planks", p + Vector3(-1.9, 1.0, -0.8), Vector3(1.6, 0.18, 0.18))
	_Arch._bx(bufs, "timber_planks", p + Vector3(-1.9, 1.0, 0.8), Vector3(1.6, 0.18, 0.18))
	_Arch._bx(bufs, STEEL, p + Vector3(-2.5, 0.5, 0), Vector3(0.2, 1.0, 1.8))

static func _sawhorse(bufs: Dictionary, p: Vector3) -> void:
	_Arch._bx(bufs, LUMBER, p + Vector3(0, 2.4, 0), Vector3(4.0, 0.3, 0.4))
	for sx in [-1.5, 1.5]:
		for sz in [-0.5, 0.5]:
			_Arch._bx(bufs, LUMBER, p + Vector3(float(sx), 1.2, float(sz)), Vector3(0.25, 2.4, 0.25))

# A leaning ladder: two rails and rungs between a foot point and a top point.
static func _ladder(bufs: Dictionary, foot: Vector3, top: Vector3) -> void:
	for off in [-0.9, 0.9]:
		_beam(bufs, "painted_dark_steel", foot + Vector3(float(off), 0, 0), top + Vector3(float(off), 0, 0), 0.25)
	for k in 7:
		var t := (float(k) + 0.5) / 7.0
		var pp := foot.lerp(top, t)
		_Arch._bx(bufs, "painted_dark_steel", pp, Vector3(1.9, 0.18, 0.18))

static func _drop_cloth(bufs: Dictionary, p: Vector3, sx: float, sz: float) -> void:
	_Arch._bx(bufs, "#d9d6cb", p + Vector3(0, 0.05, 0), Vector3(sx, 0.1, sz))
	for k in 3:
		_Arch._bx(bufs, "#c8a64c", p + Vector3(-sx * 0.3 + float(k) * 1.0, 0.4, sz * 0.2), Vector3(0.55, 0.65, 0.55))

# A square-section beam between two points (feet).
static func _beam(bufs: Dictionary, mat: String, p0: Vector3, p1: Vector3, t: float) -> void:
	var dv := p1 - p0
	if dv.length() < 0.01:
		return
	var f := dv.normalized()
	var ref := Vector3.UP if absf(f.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var u := f.cross(ref).normalized() * (t * 0.5)
	var v := f.cross(u).normalized() * (t * 0.5)
	var c := [p0 - u - v, p0 + u - v, p0 + u + v, p0 - u + v, p1 - u - v, p1 + u - v, p1 + u + v, p1 - u + v]
	_Arch._quad(bufs, mat, c[0], c[1], c[2], c[3])
	_Arch._quad(bufs, mat, c[4], c[7], c[6], c[5])
	_Arch._quad(bufs, mat, c[0], c[4], c[5], c[1])
	_Arch._quad(bufs, mat, c[1], c[5], c[6], c[2])
	_Arch._quad(bufs, mat, c[2], c[6], c[7], c[3])
	_Arch._quad(bufs, mat, c[3], c[7], c[4], c[0])

# Scaffold bay line along X or Z: posts every 8 ft, work platforms and rails per level, diagonal braces.
static func _scaffold(bufs: Dictionary, x0: float, z0: float, run: float, depth: float, levels: int, along_x: bool) -> void:
	var bays := maxi(1, int(round(run / 8.0)))
	var step := run / float(bays)
	for i in bays + 1:
		var o := step * float(i)
		for dd in [0.0, depth]:
			var p := Vector3(x0 + o, 0.0, z0 + float(dd)) if along_x else Vector3(x0 + float(dd), 0.0, z0 + o)
			_Arch._bx(bufs, "painted_dark_steel", p + Vector3(0, float(levels) * 8.0 * 0.5 + 0.5, 0), Vector3(0.3, float(levels) * 8.0 + 1.0, 0.3))
	for lv in levels:
		var y := 7.0 + float(lv) * 8.0
		var cx := x0 + (run * 0.5 if along_x else depth * 0.5)
		var cz := z0 + (depth * 0.5 if along_x else run * 0.5)
		_Arch._bx(bufs, "timber_planks", Vector3(cx, y, cz), Vector3(run, 0.25, depth) if along_x else Vector3(depth, 0.25, run))
		for dd in [0.0, depth]:
			var rp := Vector3(x0 + run * 0.5, y + 3.0, z0 + float(dd)) if along_x else Vector3(x0 + float(dd), y + 3.0, z0 + run * 0.5)
			_Arch._bx(bufs, "painted_dark_steel", rp, Vector3(run, 0.2, 0.2) if along_x else Vector3(0.2, 0.2, run))
		for i in bays:
			var a := step * float(i)
			var p0 := Vector3(x0 + a, y - 7.0, z0) if along_x else Vector3(x0, y - 7.0, z0 + a)
			var p1 := Vector3(x0 + a + step, y, z0) if along_x else Vector3(x0, y, z0 + a + step)
			_beam(bufs, "painted_dark_steel", p0, p1, 0.2)

# ------------------------------------------------------------------ the five sites
# CS-01 foundation: fresh slab, partial stem wall, rebar stubs, forms, two pallets, wheelbarrow.
static func _cs1(bufs: Dictionary, _pit: Node3D, _holder: Node3D) -> void:
	var cx := 0.0
	var cz := -4.0
	_Arch._bx(bufs, CONC, Vector3(cx, 0.25, cz), Vector3(38.0, 0.5, 30.0))
	_Arch._bx(bufs, CONC, Vector3(cx, 0.6, cz - 14.6), Vector3(38.0, 1.2, 0.8))                      # back stem wall
	_Arch._bx(bufs, CONC, Vector3(cx - 18.6, 0.6, cz - 4.0), Vector3(0.8, 1.2, 20.0))               # west stem wall, partly poured
	for k in 10:
		var px := cx - 17.0 + float(k) * 3.8
		_Arch._bx(bufs, STEEL, Vector3(px, 1.25, cz + 14.6), Vector3(0.12, 1.5, 0.12))               # rebar stubs along the front edge
	for k in 7:
		var pz := cz - 12.0 + float(k) * 3.8
		_Arch._bx(bufs, STEEL, Vector3(cx + 18.6, 1.25, pz), Vector3(0.12, 1.5, 0.12))
	_pallet(bufs, Vector3(-23.0, 0.0, -6.0), LUMBER, 4)                                                 # form boards
	_pallet(bufs, Vector3(23.0, 0.0, -10.0), STEEL, 2, 3.8, 1.2, 0.5)                                   # bundled rebar
	_pallet(bufs, Vector3(23.0, 0.0, -4.0), STEEL, 2, 3.8, 1.2, 0.5)
	_wheelbarrow(bufs, Vector3(21.0, 0.0, 9.0))
	_cone(bufs, Vector3(-22.0, 0.0, 12.0))

# CS-02 framing: pale studs and plates, centred door, paired windows, trusses over about 60 percent, partial sheathing on one slope.
static func _cs2(bufs: Dictionary) -> void:
	var cx := -4.0
	var cz := -2.0
	var fw := 46.0
	var fd := 34.0
	var hx := fw * 0.5
	var hz := fd * 0.5
	_Arch._bx(bufs, CONC, Vector3(cx, 0.2, cz), Vector3(fw + 0.8, 0.4, fd + 0.8))
	var wall_h := 11.0
	# plates (bottom and double top) on all four walls
	for zz in [-hz, hz]:
		_Arch._bx(bufs, LUMBER, Vector3(cx, 0.55, cz + zz), Vector3(fw, 0.3, 0.3))
		_Arch._bx(bufs, LUMBER, Vector3(cx, wall_h - 0.15, cz + zz), Vector3(fw, 0.3, 0.3))
		_Arch._bx(bufs, LUMBER, Vector3(cx, wall_h + 0.15, cz + zz), Vector3(fw, 0.3, 0.3))
	for xx in [-hx, hx]:
		_Arch._bx(bufs, LUMBER, Vector3(cx + xx, 0.55, cz), Vector3(0.3, 0.3, fd))
		_Arch._bx(bufs, LUMBER, Vector3(cx + xx, wall_h - 0.15, cz), Vector3(0.3, 0.3, fd))
		_Arch._bx(bufs, LUMBER, Vector3(cx + xx, wall_h + 0.15, cz), Vector3(0.3, 0.3, fd))
	# studs every 2 ft; the front (south) wall leaves a 3 ft door and two 5 ft windows (sill 3 ft, head 7 ft) open
	var n := int(fw / 2.0)
	for k in n + 1:
		var x := -hx + float(k) * 2.0
		var skip_front := (absf(x) < 1.8) or (absf(absf(x) - 9.0) < 3.2)
		var xs := cx + x
		_Arch._bx(bufs, LUMBER, Vector3(xs, wall_h * 0.5, cz - hz), Vector3(0.29, wall_h, 0.29))        # back wall
		if not skip_front:
			_Arch._bx(bufs, LUMBER, Vector3(xs, wall_h * 0.5, cz + hz), Vector3(0.29, wall_h, 0.29))
		elif absf(absf(x) - 9.0) < 3.2:
			_Arch._bx(bufs, LUMBER, Vector3(xs, 1.5, cz + hz), Vector3(0.29, 3.0, 0.29))               # cripples under the sill
			_Arch._bx(bufs, LUMBER, Vector3(xs, 9.0, cz + hz), Vector3(0.29, 4.0, 0.29))               # and over the head
	for x in [-1.8, 1.8]:                                                                               # door king studs and header
		_Arch._bx(bufs, LUMBER, Vector3(cx + x, wall_h * 0.5, cz + hz), Vector3(0.29, wall_h, 0.29))
	_Arch._bx(bufs, LUMBER, Vector3(cx, 7.2, cz + hz), Vector3(4.0, 0.5, 0.29))
	for wx in [-9.0, 9.0]:                                                                              # window rough sills and headers
		_Arch._bx(bufs, LUMBER, Vector3(cx + wx, 3.0, cz + hz), Vector3(5.4, 0.29, 0.29))
		_Arch._bx(bufs, LUMBER, Vector3(cx + wx, 7.0, cz + hz), Vector3(5.4, 0.4, 0.29))
	for k in int(fd / 2.0) + 1:
		var z := -hz + float(k) * 2.0
		for xx in [-hx, hx]:
			_Arch._bx(bufs, LUMBER, Vector3(cx + xx, wall_h * 0.5, cz + z), Vector3(0.29, wall_h, 0.29))
	# plywood patches at the corners
	for cxn in [-hx, hx]:
		for czn in [-hz, hz]:
			_Arch._bx(bufs, PLY, Vector3(cx + cxn + (0.2 if cxn < 0.0 else -0.2), 4.5, cz + czn + (0.2 if czn < 0.0 else -0.2)), Vector3(4.0, 8.0, 0.1))
	# gable roof, ridge along X (parallel to the wider facade): 12 ft rise, trusses over about 60 percent of the length from the west end
	var rise := 5.5
	var tcount := int(fw * 0.6 / 4.0) + 1
	for k in tcount:
		var tx := cx - hx + 1.0 + float(k) * 4.0
		var eave_n := Vector3(tx, wall_h + 0.4, cz - hz - 0.8)
		var eave_s := Vector3(tx, wall_h + 0.4, cz + hz + 0.8)
		var peak := Vector3(tx, wall_h + rise, cz)
		_beam(bufs, LUMBER, eave_n, peak, 0.35)
		_beam(bufs, LUMBER, eave_s, peak, 0.35)
		_beam(bufs, LUMBER, Vector3(tx, wall_h + 0.4, cz - hz), Vector3(tx, wall_h + 0.4, cz + hz), 0.3)   # bottom chord
	_Arch._bx(bufs, LUMBER, Vector3(cx - hx + (float(tcount - 1) * 4.0 + 2.0) * 0.5, wall_h + rise, cz), Vector3(float(tcount - 1) * 4.0 + 2.0, 0.35, 0.35))   # ridge board
	# sheathing on the south slope only, over the first 40 percent from the west end
	var sh_len := fw * 0.4
	_Arch._quad(bufs, PLY, Vector3(cx - hx + 0.2, wall_h + 0.45, cz + hz + 0.8), Vector3(cx - hx + sh_len, wall_h + 0.45, cz + hz + 0.8),
		Vector3(cx - hx + sh_len, wall_h + rise + 0.05, cz), Vector3(cx - hx + 0.2, wall_h + rise + 0.05, cz))
	# props: stud and plywood bundles, wrapped roofing pack, ladder, sawhorse
	_pallet(bufs, Vector3(25.0, 0.0, -15.0), LUMBER, 4)
	_pallet(bufs, Vector3(25.0, 0.0, 13.0), PLY, 3, 4.0, 8.0 * 0.45, 0.45)
	_pallet(bufs, Vector3(-14.0, 0.0, 20.5), "#2c2e31", 2, 3.0, 2.0, 0.8)
	_sawhorse(bufs, Vector3(6.0, 0.0, 20.5))
	_ladder(bufs, Vector3(-27.5, 0.0, -2.0), Vector3(-26.2, 11.5, -2.0))
	_cone(bufs, Vector3(24.0, 0.0, 8.5))
	_cone(bufs, Vector3(24.0, 0.0, -8.5))

# CS-03 apartment shell: arch walls with vacant openings, floor plate, columns, partial roof beams and deck, scaffold on the west side.
static func _cs3(bufs: Dictionary, pit: Node3D, px: float, pz: float, w: float, d: float) -> void:
	var minx := px + (w - 76.0) * 0.5
	var minz := pz + 6.0
	_Arch.build(pit, "CS3", minx, minz)
	var cx := minx + 38.0 - (px + w * 0.5)                   # building centre in site coordinates
	var cz := minz + 24.0 - (pz + d * 0.5)
	# floor plate at the first floor level and structural columns (seen through the vacant openings)
	_Arch._bx(bufs, "#8c8c88", Vector3(cx, 11.0, cz), Vector3(75.0, 0.8, 47.0))
	for gx in [-30.0, -10.0, 10.0, 30.0]:
		for gz in [-14.0, 0.0, 14.0]:
			_Arch._bx(bufs, "painted_dark_steel", Vector3(cx + gx, 11.0, cz + gz), Vector3(0.9, 22.0, 0.9))
	# roof level: steel beams every 8 ft, deck over the rear half only
	for k in 10:
		_Arch._bx(bufs, "painted_dark_steel", Vector3(cx - 36.0 + float(k) * 8.0, 22.3, cz), Vector3(0.5, 0.8, 47.0))
	_Arch._bx(bufs, "#8f8f8b", Vector3(cx, 22.1, cz - 12.0), Vector3(75.0, 0.3, 23.0))
	# scaffold on the west elevation, two levels
	_scaffold(bufs, cx - 44.0, cz - 22.0, 40.0, 5.0, 2, false)
	# material yard in front: block stacks, pipe bundles, pallets
	var fy := cz + 28.0
	_pallet(bufs, Vector3(cx - 28.0, 0.0, fy), BLOCK, 4, 4.0, 3.5, 0.8)
	_pallet(bufs, Vector3(cx - 22.0, 0.0, fy), BLOCK, 3, 4.0, 3.5, 0.8)
	_pallet(bufs, Vector3(cx + 18.0, 0.0, fy), STEEL, 2, 3.6, 3.0, 0.6)
	_pallet(bufs, Vector3(cx + 25.0, 0.0, fy), LUMBER, 3)
	for k in 3:
		_Arch._bx(bufs, "#b9b9b3", Vector3(cx + 32.0, 0.35 + float(k) * 0.55, fy - 1.0), Vector3(0.6, 0.5, 9.0))   # pipe bundle
	_cone(bufs, Vector3(cx - 8.0, 0.0, fy + 3.0))
	_cone(bufs, Vector3(cx + 8.0, 0.0, fy + 3.0))

# CS-04 enclosure: arch walls and charcoal roof, sheathing patches on about a third of the walls, cladding stacks.
static func _cs4(bufs: Dictionary, pit: Node3D, px: float, pz: float, w: float, d: float) -> void:
	var minx := px + (w - 64.0) * 0.5
	var minz := pz + 6.0
	_Arch.build(pit, "CS4", minx, minz)
	var cx := minx + 32.0 - (px + w * 0.5)
	var cz := minz + 21.0 - (pz + d * 0.5)
	# unfinished cladding: sheathing over the whole east wall, the east end of the rear wall and a strip at the east end of the front
	_Arch._bx(bufs, PLY, Vector3(cx + 32.3, 6.8, cz), Vector3(0.2, 12.0, 41.0))
	_Arch._bx(bufs, PLY, Vector3(cx + 12.0, 6.8, cz - 21.3), Vector3(40.0, 12.0, 0.2))
	_Arch._bx(bufs, PLY, Vector3(cx + 29.0, 6.8, cz + 21.3), Vector3(5.8, 12.0, 0.2))
	_Arch._bx(bufs, PLY, Vector3(cx + 32.3, 14.5, cz), Vector3(0.2, 2.5, 41.0))
	# bare fascia: only the west half of the front fascia is finished
	_Arch._bx(bufs, "painted_dark_steel", Vector3(cx - 16.0, 13.4, cz + 21.2), Vector3(32.0, 0.6, 0.3))
	# protective barrier across the entry
	for sx in [-5.0, 5.0]:
		_Arch._bx(bufs, ORANGE, Vector3(cx + float(sx), 1.6, cz + 26.0), Vector3(0.4, 3.2, 0.4))
	_Arch._bx(bufs, ORANGE, Vector3(cx, 2.8, cz + 26.0), Vector3(10.0, 0.3, 0.2))
	_Arch._bx(bufs, "#f2f2ee", Vector3(cx, 2.3, cz + 26.0), Vector3(10.0, 0.3, 0.2))
	# cladding sheets on pallets, wrapped goods, cones
	_pallet(bufs, Vector3(cx + 36.0 - 3.0, 0.0, cz - 8.0), "#6d7378", 4, 3.4, 8.0, 0.4)
	_pallet(bufs, Vector3(cx - 22.0, 0.0, cz + 28.0), "#6d7378", 3, 3.4, 6.0, 0.4)
	_pallet(bufs, Vector3(cx - 15.0, 0.0, cz + 28.0), "#e8ecef", 2, 3.2, 3.0, 0.9)
	_pallet(bufs, Vector3(cx + 20.0, 0.0, cz + 29.0), LUMBER, 3)
	_cone(bufs, Vector3(cx - 8.0, 0.0, cz + 30.0))
	_cone(bufs, Vector3(cx + 8.0, 0.0, cz + 30.0))

# CS-05 finishing: nearly complete office, primer-coloured east section with scaffold, drop cloths and paint cans, flat bed for planting.
static func _cs5(bufs: Dictionary, pit: Node3D, px: float, pz: float, w: float, d: float) -> void:
	var minx := px + (w - 60.0) * 0.5
	var minz := pz + d * 0.5 - 18.0
	_Arch.build(pit, "CS5", minx, minz)
	var cx := minx + 30.0 - (px + w * 0.5)
	var cz := minz + 22.0 - (pz + d * 0.5)
	# primer patch: the southern half of the east elevation, both floors, with the windows left clear
	_Arch._bx(bufs, "#d3cdbb", Vector3(cx + 30.2, 11.0, cz + 11.0), Vector3(0.2, 21.0, 21.0))
	_scaffold(bufs, cx + 31.0, cz + 2.0, 20.0, 5.0, 2, false)
	_drop_cloth(bufs, Vector3(cx + 34.0, 0.0, cz + 24.0), 8.0, 4.0)
	_Arch._bx(bufs, "#c8a64c", Vector3(cx + 33.0, 0.4, cz + 22.5), Vector3(0.6, 0.7, 0.6))
	# front approach: unfinished gravel strip and a flat planting bed (painted look, no plants yet)
	_Arch._bx(bufs, "#5a4632", Vector3(cx - 20.0, 0.1, cz - 26.0), Vector3(14.0, 0.2, 5.0))
	_Arch._bx(bufs, "#5a4632", Vector3(cx + 20.0, 0.1, cz - 26.0), Vector3(14.0, 0.2, 5.0))
	_pallet(bufs, Vector3(cx - 28.0, 0.0, cz - 24.0), "#4f7f3a", 1, 3.6, 3.2, 1.0)                     # delivered plants, crated
	_cone(bufs, Vector3(cx - 6.0, 0.0, cz - 30.0))
	_cone(bufs, Vector3(cx + 6.0, 0.0, cz - 30.0))

# ------------------------------------------------------------------ commit
static func _commit(pit: Node3D, holder: Node3D, bufs: Dictionary) -> void:
	for mat in bufs:
		var bf = bufs[mat]
		if bf.v.size() == 0:
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = bf.v
		arrays[Mesh.ARRAY_NORMAL] = bf.n
		arrays[Mesh.ARRAY_INDEX] = bf.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var key := String(mat)
		if key.begins_with("#"):
			var m: StandardMaterial3D = pit.call("_mat", Color(key), 0.85)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh.surface_set_material(0, m)
		else:
			mesh.surface_set_material(0, pit.call("_tmat", key, true))
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		holder.add_child(mi)
