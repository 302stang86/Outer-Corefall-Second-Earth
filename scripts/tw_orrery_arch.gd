extends RefCounted
# Orrery Pit building shells from the V3 building design package (scripts/tw_orrery_arch_data.gd).
# Each building: four walls cut around real openings (frames, recessed door and glass panels), a real roof (gable, hip, shed or parapet),
# base plinth, gutter strip, awnings, canopies, balconies, pilasters, chimneys and vents. Scenery doors stay shut; walls and roof are solid.
# Everything is feet in the data (X east, Z south, Y up) and metres in the engine. One mesh per material per building keeps draw calls low.

const _D = preload("res://scripts/tw_orrery_arch_data.gd")
const _X = preload("res://scripts/tw_orrery_arch_data_extra.gd")
const _I = preload("res://scripts/tw_orrery_interior.gd")
const FT := 0.3048
# Extra data added at run time (construction sites): building rows, openings and details in the same formats as the data files.
static var XB := {}
static var XO: Array = []
static var XD: Array = []
const T_WALL := 0.6
const SIGNS := {"01": "market", "02": "weapons_shop", "03": "pawn_shop", "04": "inn", "05": "diner", "06": "jakes_repairs", "07": "refinery",
	"08": "clinic", "09": "verdant_office", "10": "farm_gate_house", "11": "station_terminal", "13": "farm_store",
	"V1": "vehicle_rental", "T1": "town_hall", "T2": "post_office", "H1": "hardware_store", "B1": "bar", "B2": "bakery", "R1": "diner_two"}

class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var i := PackedInt32Array()

static func _buf(bufs: Dictionary, mat: String) -> Buf:
	if not bufs.has(mat):
		bufs[mat] = Buf.new()
	return bufs[mat] as Buf

# Box from centre and size in feet.
static func _bx(bufs: Dictionary, mat: String, c: Vector3, s: Vector3) -> void:
	if s.x <= 0.001 or s.y <= 0.001 or s.z <= 0.001:
		return
	var b := _buf(bufs, mat)
	var cm := c * FT
	var h := s * FT * 0.5
	var axes := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], [Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0)]]
	for ax in axes:
		var nrm: Vector3 = ax[0]
		var u: Vector3 = ax[1]
		var w: Vector3 = ax[2]
		var hn := Vector3(absf(nrm.x) * h.x, absf(nrm.y) * h.y, absf(nrm.z) * h.z)
		var hu := Vector3(absf(u.x) * h.x, absf(u.y) * h.y, absf(u.z) * h.z)
		var hv := Vector3(absf(w.x) * h.x, absf(w.y) * h.y, absf(w.z) * h.z)
		var base := b.v.size()
		var ctr := cm + Vector3(nrm.x * hn.x, nrm.y * hn.y, nrm.z * hn.z)
		for sgn in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			b.v.append(ctr + hu * float(sgn[0]) + hv * float(sgn[1]))
			b.n.append(nrm)
		b.i.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))

# Triangle / quad from feet points (double sided material).
static func _tri(bufs: Dictionary, mat: String, p0: Vector3, p1: Vector3, p2: Vector3) -> void:
	var b := _buf(bufs, mat)
	var a := p0 * FT
	var bb := p1 * FT
	var c := p2 * FT
	var nrm := (bb - a).cross(c - a).normalized()
	var base := b.v.size()
	b.v.append(a)
	b.v.append(bb)
	b.v.append(c)
	for k in 3:
		b.n.append(nrm)
	b.i.append_array(PackedInt32Array([base, base + 1, base + 2]))

static func _quad(bufs: Dictionary, mat: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	_tri(bufs, mat, p0, p1, p2)
	_tri(bufs, mat, p0, p2, p3)

# Wall-space box: side, along-wall range (ua..ub from the viewer's left corner), height range (va..vb), depth range (d0..d1, positive is inward from the outer face).
static func _sb(bufs: Dictionary, mat: String, side: String, hw: float, hd: float, ua: float, ub: float, va: float, vb: float, d0: float, d1: float) -> void:
	var um := (ua + ub) * 0.5
	var us := ub - ua
	var vm := (va + vb) * 0.5
	var vs := vb - va
	var dm := (d0 + d1) * 0.5
	var ds := d1 - d0
	match side:
		"N":
			_bx(bufs, mat, Vector3(hw - um, vm, -hd + dm), Vector3(us, vs, ds))
		"S":
			_bx(bufs, mat, Vector3(-hw + um, vm, hd - dm), Vector3(us, vs, ds))
		"E":
			_bx(bufs, mat, Vector3(hw - dm, vm, hd - um), Vector3(ds, vs, us))
		_:
			_bx(bufs, mat, Vector3(-hw + dm, vm, -hd + um), Vector3(ds, vs, us))

static func _yaw_out(side: String) -> float:
	match side:
		"N": return PI
		"E": return PI * 0.5
		"W": return -PI * 0.5
	return 0.0

static func _roof_h(b: Dictionary, hw: float, hd: float, x: float, z: float) -> float:
	var h: float = float(b["wh"])
	var top: float = float(b["top"])
	var rise := top - h
	match String(b["roof"]):
		"gable":
			if String(b["ridge"]) == "X":
				return h + rise * (1.0 - clampf(absf(z) / hd, 0.0, 1.0))
			return h + rise * (1.0 - clampf(absf(x) / hw, 0.0, 1.0))
		"hip":
			var edge := minf(hd - absf(z), hw - absf(x))
			return h + rise * clampf(edge / minf(hw, hd), 0.0, 1.0)
		"shed":
			var t := 0.0
			match String(b["shed"]):
				"N": t = (z + hd) / (2.0 * hd)
				"S": t = 1.0 - (z + hd) / (2.0 * hd)
				"W": t = (x + hw) / (2.0 * hw)
				_: t = 1.0 - (x + hw) / (2.0 * hw)
			return h + rise * (1.0 - clampf(t, 0.0, 1.0))
	return h + 2.0

static func build(pit, id: String, min_x: float, min_z: float) -> Node3D:
	var b: Dictionary
	if _D.BLD.has(id):
		b = _D.BLD[id]
	elif _X.BLD.has(id):
		b = _X.BLD[id]
	elif XB.has(id):
		b = XB[id]
	else:
		return null
	var W: float = float(b["w"])
	var Dp: float = float(b["d"])
	var hw := W * 0.5
	var hd := Dp * 0.5
	var H: float = float(b["wh"])
	var top: float = float(b["top"])
	var wall: String = String(b["wall"])
	var accent: String = String(b["accent"])
	var rmat: String = String(b["rmat"])
	var frame: String = String(b["frame"])
	var glaze: String = String(b["glaze"])
	var holder := Node3D.new()
	holder.name = "%s_%s" % [id, String(b["name"]).replace(" ", "_")]
	holder.position = pit.call("local_ground", Vector2(min_x + hw, min_z + hd))
	pit.add_child(holder)
	var bufs := {}
	var body := StaticBody3D.new()
	holder.add_child(body)
	var parapet := String(b["roof"]) == "flat parapet"
	var wall_top := H + (2.0 if parapet else 0.0)
	# shops with an interior get a real doorway: the first door on the front wall stays open (no panel, no collider)
	var enter_door: Array = []
	if _I.ENTER.has(id):
		for src in [_D.OPENINGS, _X.OPENINGS, XO]:
			for o in src:
				if enter_door.is_empty() and o[0] == id and o[1] == String(b["front"]) and (o[2] == "door" or o[2] == "double_door"):
					enter_door = o
	# --- walls, cut around the openings
	for side in ["N", "E", "S", "W"]:
		var L: float = W if (side == "N" or side == "S") else Dp
		var ops: Array = []
		for o in _D.OPENINGS:
			if o[0] == id and o[1] == side:
				ops.append(o)
		for o in _X.OPENINGS:
			if o[0] == id and o[1] == side:
				ops.append(o)
		for o in XO:
			if o[0] == id and o[1] == side:
				ops.append(o)
		var cuts: Array = [0.0, L]
		for o in ops:
			cuts.append(clampf(float(o[3]), 0.0, L))
			cuts.append(clampf(float(o[3]) + float(o[5]), 0.0, L))
		cuts.sort()
		for k in cuts.size() - 1:
			var ua: float = cuts[k]
			var ub: float = cuts[k + 1]
			if ub - ua < 0.02:
				continue
			var mid := (ua + ub) * 0.5
			var spans: Array = []
			for o in ops:
				if float(o[3]) <= mid and mid <= float(o[3]) + float(o[5]):
					spans.append([float(o[4]), float(o[4]) + float(o[6])])
			spans.sort_custom(func(p, q): return p[0] < q[0])
			var cur := -1.0
			for sp in spans:
				if float(sp[0]) > cur:
					_sb(bufs, wall, side, hw, hd, ua, ub, cur, float(sp[0]), 0.0, T_WALL)
				cur = maxf(cur, float(sp[1]))
			if cur < wall_top:
				_sb(bufs, wall, side, hw, hd, ua, ub, cur, wall_top, 0.0, T_WALL)
		# plinth and gutter strip (the plinth stops at an open doorway)
		if not enter_door.is_empty() and side == String(b["front"]):
			var dx0: float = float(enter_door[3])
			_sb(bufs, accent, side, hw, hd, 0.0, dx0, -0.5, 0.65, -0.12, T_WALL)
			_sb(bufs, accent, side, hw, hd, dx0 + float(enter_door[5]), L, -0.5, 0.65, -0.12, T_WALL)
		else:
			_sb(bufs, accent, side, hw, hd, 0.0, L, -0.5, 0.65, -0.12, T_WALL)
		if not (String(b["roof"]) == "gable" and ((String(b["ridge"]) == "X" and (side == "E" or side == "W")) or (String(b["ridge"]) == "Z" and (side == "N" or side == "S")))):
			_sb(bufs, frame, side, hw, hd, 0.0, L, wall_top - 0.25, wall_top, -0.25, T_WALL)
		# openings: frame strips plus a recessed door or glass panel
		for o in ops:
			var typ: String = o[2]
			var x0: float = float(o[3])
			var sill: float = float(o[4])
			var ow: float = float(o[5])
			var oh: float = float(o[6])
			var pm := glaze
			if typ == "door" or typ == "double_door" or typ == "balcony_door":
				pm = "timber_planks"
			elif typ == "garage" or typ == "louver":
				pm = frame
			if not (not enter_door.is_empty() and o == enter_door) and typ != "open":
				_sb(bufs, pm, side, hw, hd, x0, x0 + ow, sill, sill + oh, 0.28, 0.4)
			var fw := 0.25
			_sb(bufs, frame, side, hw, hd, x0 - fw, x0, sill - fw, sill + oh + fw, -0.12, 0.3)
			_sb(bufs, frame, side, hw, hd, x0 + ow, x0 + ow + fw, sill - fw, sill + oh + fw, -0.12, 0.3)
			_sb(bufs, frame, side, hw, hd, x0, x0 + ow, sill + oh, sill + oh + fw, -0.12, 0.3)
			if sill > 0.3:
				_sb(bufs, frame, side, hw, hd, x0 - 0.15, x0 + ow + 0.15, sill - fw - 0.1, sill - fw + 0.1, -0.2, 0.3)
		# collision: one solid slab per wall (openings are shut); an open doorway splits the front wall
		if not enter_door.is_empty() and side == String(b["front"]):
			var ex0: float = float(enter_door[3])
			var ex1: float = ex0 + float(enter_door[5])
			var eh: float = float(enter_door[4]) + float(enter_door[6])
			_slab(body, side, hw, hd, 0.0, ex0, -0.5, wall_top)
			_slab(body, side, hw, hd, ex1, L, -0.5, wall_top)
			_slab(body, side, hw, hd, ex0, ex1, eh, wall_top)
		else:
			var sl := _wall_slab(side, hw, hd, wall_top)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = (sl[1] as Vector3) * FT
			cs.shape = bs
			cs.position = (sl[0] as Vector3) * FT
			body.add_child(cs)
	# --- roof
	var pts: Array = []
	var rise := top - H
	match String(b["roof"]):
		"gable":
			if String(b["ridge"]) == "X":
				_quad(bufs, rmat, Vector3(-hw, H, -hd), Vector3(hw, H, -hd), Vector3(hw, top, 0), Vector3(-hw, top, 0))
				_quad(bufs, rmat, Vector3(-hw, H, hd), Vector3(hw, H, hd), Vector3(hw, top, 0), Vector3(-hw, top, 0))
				for sx in [-hw, hw]:
					_tri(bufs, wall, Vector3(sx, H, -hd), Vector3(sx, H, hd), Vector3(sx, top, 0))
				pts = [Vector3(-hw, H, -hd), Vector3(hw, H, -hd), Vector3(-hw, H, hd), Vector3(hw, H, hd), Vector3(-hw, top, 0), Vector3(hw, top, 0)]
			else:
				_quad(bufs, rmat, Vector3(-hw, H, -hd), Vector3(-hw, H, hd), Vector3(0, top, hd), Vector3(0, top, -hd))
				_quad(bufs, rmat, Vector3(hw, H, -hd), Vector3(hw, H, hd), Vector3(0, top, hd), Vector3(0, top, -hd))
				for sz in [-hd, hd]:
					_tri(bufs, wall, Vector3(-hw, H, sz), Vector3(hw, H, sz), Vector3(0, top, sz))
				pts = [Vector3(-hw, H, -hd), Vector3(hw, H, -hd), Vector3(-hw, H, hd), Vector3(hw, H, hd), Vector3(0, top, -hd), Vector3(0, top, hd)]
		"hip":
			if String(b["ridge"]) == "X":
				var rx := maxf(hw - hd, 0.0)
				_quad(bufs, rmat, Vector3(-hw, H, -hd), Vector3(hw, H, -hd), Vector3(rx, top, 0), Vector3(-rx, top, 0))
				_quad(bufs, rmat, Vector3(-hw, H, hd), Vector3(hw, H, hd), Vector3(rx, top, 0), Vector3(-rx, top, 0))
				_tri(bufs, rmat, Vector3(-hw, H, -hd), Vector3(-hw, H, hd), Vector3(-rx, top, 0))
				_tri(bufs, rmat, Vector3(hw, H, -hd), Vector3(hw, H, hd), Vector3(rx, top, 0))
				pts = [Vector3(-hw, H, -hd), Vector3(hw, H, -hd), Vector3(-hw, H, hd), Vector3(hw, H, hd), Vector3(-rx, top, 0), Vector3(rx, top, 0)]
			else:
				var rz := maxf(hd - hw, 0.0)
				_quad(bufs, rmat, Vector3(-hw, H, -hd), Vector3(-hw, H, hd), Vector3(0, top, rz), Vector3(0, top, -rz))
				_quad(bufs, rmat, Vector3(hw, H, -hd), Vector3(hw, H, hd), Vector3(0, top, rz), Vector3(0, top, -rz))
				_tri(bufs, rmat, Vector3(-hw, H, -hd), Vector3(hw, H, -hd), Vector3(0, top, -rz))
				_tri(bufs, rmat, Vector3(-hw, H, hd), Vector3(hw, H, hd), Vector3(0, top, rz))
				pts = [Vector3(-hw, H, -hd), Vector3(hw, H, -hd), Vector3(-hw, H, hd), Vector3(hw, H, hd), Vector3(0, top, -rz), Vector3(0, top, rz)]
		"shed":
			match String(b["shed"]):
				"N":
					_quad(bufs, rmat, Vector3(-hw, top, -hd), Vector3(hw, top, -hd), Vector3(hw, H, hd), Vector3(-hw, H, hd))
					_quad(bufs, wall, Vector3(-hw, H, -hd), Vector3(hw, H, -hd), Vector3(hw, top, -hd), Vector3(-hw, top, -hd))
					for sx in [-hw, hw]:
						_tri(bufs, wall, Vector3(sx, H, -hd), Vector3(sx, H, hd), Vector3(sx, top, -hd))
					pts = [Vector3(-hw, top, -hd), Vector3(hw, top, -hd), Vector3(-hw, H, hd), Vector3(hw, H, hd), Vector3(-hw, H, -hd), Vector3(hw, H, -hd)]
				"S":
					_quad(bufs, rmat, Vector3(-hw, top, hd), Vector3(hw, top, hd), Vector3(hw, H, -hd), Vector3(-hw, H, -hd))
					_quad(bufs, wall, Vector3(-hw, H, hd), Vector3(hw, H, hd), Vector3(hw, top, hd), Vector3(-hw, top, hd))
					for sx in [-hw, hw]:
						_tri(bufs, wall, Vector3(sx, H, -hd), Vector3(sx, H, hd), Vector3(sx, top, hd))
					pts = [Vector3(-hw, top, hd), Vector3(hw, top, hd), Vector3(-hw, H, -hd), Vector3(hw, H, -hd), Vector3(-hw, H, hd), Vector3(hw, H, hd)]
				"W":
					_quad(bufs, rmat, Vector3(-hw, top, -hd), Vector3(-hw, top, hd), Vector3(hw, H, hd), Vector3(hw, H, -hd))
					_quad(bufs, wall, Vector3(-hw, H, -hd), Vector3(-hw, H, hd), Vector3(-hw, top, hd), Vector3(-hw, top, -hd))
					for sz in [-hd, hd]:
						_tri(bufs, wall, Vector3(-hw, H, sz), Vector3(hw, H, sz), Vector3(-hw, top, sz))
					pts = [Vector3(-hw, top, -hd), Vector3(-hw, top, hd), Vector3(hw, H, -hd), Vector3(hw, H, hd), Vector3(-hw, H, -hd), Vector3(-hw, H, hd)]
				_:
					_quad(bufs, rmat, Vector3(hw, top, -hd), Vector3(hw, top, hd), Vector3(-hw, H, hd), Vector3(-hw, H, -hd))
					_quad(bufs, wall, Vector3(hw, H, -hd), Vector3(hw, H, hd), Vector3(hw, top, hd), Vector3(hw, top, -hd))
					for sz in [-hd, hd]:
						_tri(bufs, wall, Vector3(-hw, H, sz), Vector3(hw, H, sz), Vector3(hw, top, sz))
					pts = [Vector3(hw, top, -hd), Vector3(hw, top, hd), Vector3(-hw, H, -hd), Vector3(-hw, H, hd), Vector3(hw, H, -hd), Vector3(hw, H, hd)]
		"none":
			pass                       # open top (construction shell)
		_:
			# flat roof deck inside a 2 ft parapet
			_bx(bufs, rmat, Vector3(0, H + 0.1, 0), Vector3(W - 1.0, 0.3, Dp - 1.0))
			pts = [Vector3(-hw, H, -hd), Vector3(hw, H, -hd), Vector3(-hw, H, hd), Vector3(hw, H, hd), Vector3(-hw, H + 2.0, -hd), Vector3(hw, H + 2.0, hd)]
	if pts.size() > 0:
		var hull := ConvexPolygonShape3D.new()
		var pv := PackedVector3Array()
		for p in pts:
			pv.append((p as Vector3) * FT)
		hull.points = pv
		var hc := CollisionShape3D.new()
		hc.shape = hull
		body.add_child(hc)
	# --- details
	var all_details: Array = _D.DETAILS + _X.DETAILS + XD
	for d in all_details:
		if d[0] != id:
			continue
		var side: String = d[1]
		var typ: String = d[2]
		var x0: float = float(d[3])
		var base: float = float(d[4])
		var w: float = float(d[5])
		var hh: float = float(d[6])
		var pr: float = float(d[7])
		if side == "ROOF":
			var rxx := -hw + x0 + w * 0.5
			var rzz := -hd + float(d[8]) + pr * 0.5
			var rh := _roof_h(b, hw, hd, rxx, rzz)
			_bx(bufs, frame if typ != "chimney" else "wall_precast_blocks", Vector3(rxx, rh - 0.4 + (hh + 0.4) * 0.5, rzz), Vector3(w, hh + 0.4, pr))
			continue
		if side != "N" and side != "E" and side != "S" and side != "W":
			continue
		var L2: float = W if (side == "N" or side == "S") else Dp
		match typ:
			"existing sign plate":
				if SIGNS.has(id):
					var um := x0 + w * 0.5
					var pos := _sb_pos(side, hw, hd, um, base + hh * 0.5, -0.2)
					var sid := String(SIGNS[id])
					if ResourceLoader.exists("res://assets/textures/orrery/signs/orrery_%s_sign_v1.webp" % sid):
						pit.call("_sign", holder, sid, pos * FT, w * FT, _yaw_out(side))
					else:
						# no painted sign yet (ChatGPT handoff): a floating Test World label stands in
						pit.call("_label", holder, String(b["name"]), pos * FT + Vector3(0.0, 0.0, 0.0), 0.5, _yaw_out(side))
			"awning", "steel canopy", "porch canopy", "balcony deck":
				_sb(bufs, frame if typ != "awning" else accent, side, hw, hd, x0, x0 + w, base, base + maxf(hh, 0.3), -pr, 0.0)
				if typ == "steel canopy" or typ == "porch canopy":
					for px in [x0 + 0.3, x0 + w - 0.3]:
						_sb(bufs, "timber_planks", side, hw, hd, px - 0.25, px + 0.25, 0.0, base, -pr + 0.3, -pr + 0.8)
				if typ == "balcony deck":
					_sb(bufs, frame, side, hw, hd, x0, x0 + w, base - 0.6, base, -pr, -pr + 0.25)
			"balcony railing":
				_sb(bufs, frame, side, hw, hd, x0, x0 + w, base + hh - 0.2, base + hh, -pr, -pr + 0.2)
				_sb(bufs, frame, side, hw, hd, x0, x0 + w, base, base + 0.2, -pr, -pr + 0.2)
				var px2 := x0
				while px2 <= x0 + w:
					_sb(bufs, frame, side, hw, hd, px2, px2 + 0.2, base, base + hh, -pr, -pr + 0.2)
					px2 += 3.0
			"front pilaster", "entry trim lintel", "sign bracket":
				_sb(bufs, accent if typ == "front pilaster" else frame, side, hw, hd, x0, x0 + w, base, base + hh, -pr, 0.1)
			"steps":
				# three low steps (visual) over one smooth ramp collider so walking up never snags
				for k in 3:
					var fr := float(3 - k) / 3.0
					_sb(bufs, "wall_precast_blocks", side, hw, hd, x0, x0 + w, 0.0, hh * fr, -pr * fr, 0.0)
				var rp := PackedVector3Array()
				for uu in [x0, x0 + w]:
					rp.append(_sb_pos(side, hw, hd, uu, hh, 0.0) * FT)
					rp.append(_sb_pos(side, hw, hd, uu, 0.0, 0.0) * FT)
					rp.append(_sb_pos(side, hw, hd, uu, 0.0, -pr) * FT)
					rp.append(_sb_pos(side, hw, hd, uu, hh, T_WALL * -1.0 + 0.1) * FT)
				var rsh := ConvexPolygonShape3D.new()
				rsh.points = rp
				var rcs := CollisionShape3D.new()
				rcs.shape = rsh
				body.add_child(rcs)
			"bollards":
				_sb(bufs, frame, side, hw, hd, x0, x0 + w, base, base + hh, -pr, -pr + w)
	# --- commit meshes
	for mat in bufs:
		var bf: Buf = bufs[mat]
		if bf.v.size() == 0:
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = bf.v
		arrays[Mesh.ARRAY_NORMAL] = bf.n
		arrays[Mesh.ARRAY_INDEX] = bf.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, pit.call("_tmat", String(mat), true))
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		holder.add_child(mi)
	if not enter_door.is_empty():
		_I.register(pit, id, holder, b, enter_door)
	return holder

static func _sb_pos(side: String, hw: float, hd: float, um: float, vm: float, dm: float) -> Vector3:
	match side:
		"N": return Vector3(hw - um, vm, -hd + dm)
		"S": return Vector3(-hw + um, vm, hd - dm)
		"E": return Vector3(hw - dm, vm, hd - um)
	return Vector3(-hw + dm, vm, -hd + um)

# One wall piece collider: along-wall range ua..ub, height range va..vb (feet).
static func _slab(body: StaticBody3D, side: String, hw: float, hd: float, ua: float, ub: float, va: float, vb: float) -> void:
	if ub - ua < 0.05:
		return
	var c := _sb_pos(side, hw, hd, (ua + ub) * 0.5, (va + vb) * 0.5, T_WALL * 0.5)
	var sz := Vector3(ub - ua, vb - va, T_WALL) if (side == "N" or side == "S") else Vector3(T_WALL, vb - va, ub - ua)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz * FT
	cs.shape = bs
	cs.position = c * FT
	body.add_child(cs)

static func _wall_slab(side: String, hw: float, hd: float, wall_top: float) -> Array:
	var cy := (wall_top - 0.5) * 0.5
	var sy := wall_top + 0.5
	match side:
		"N": return [Vector3(0, cy, -hd + T_WALL * 0.5), Vector3(hw * 2.0, sy, T_WALL)]
		"S": return [Vector3(0, cy, hd - T_WALL * 0.5), Vector3(hw * 2.0, sy, T_WALL)]
		"E": return [Vector3(hw - T_WALL * 0.5, cy, 0), Vector3(T_WALL, sy, hd * 2.0)]
	return [Vector3(-hw + T_WALL * 0.5, cy, 0), Vector3(T_WALL, sy, hd * 2.0)]
