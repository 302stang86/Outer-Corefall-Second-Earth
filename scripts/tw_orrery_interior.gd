extends Node
# Orrery Pit (Test World only): shop interiors. One controller node under the pit builds a room when the player comes near
# (about 230 ft) and frees it again when the player is far away, so only the buildings close by cost frame time.
# The arch builder (tw_orrery_arch.gd) leaves the first door on the front wall open and calls register() with the building.
# Layouts use front-wall coordinates in feet: a = distance along the front wall from the viewer's left corner, d = depth inward from the front wall.
# The doorway lane (door width plus 3.5 ft each side, 12 ft deep) is never furnished, so nothing can block the way in.

const _Vendor = preload("res://scripts/tw_vendor.gd")
const _X = preload("res://scripts/tw_orrery_arch_data_extra.gd")
const FT := 0.3048
const T_WALL := 0.6
const BUILD_M := 70.0
const DEBUG_TOAST := true             # field test: a short message each time a shop room is built (set false when it works)
const FREE_M := 135.0

# who (display name), file (character model), kind, profile (shop stock, "" for talk only), line (what they say when there is nothing to sell), goods palette
const ENTER := {
	"01": {"who": "Gideon Pell", "file": "wren", "kind": "shop", "profile": "market", "pal": "food", "islands": true, "line": ""},
	"02": {"who": "Dag Holloway", "file": "cade", "kind": "shop", "profile": "weapons", "pal": "metal", "islands": false, "line": ""},
	"03": {"who": "Tamsin Vale", "file": "tobias", "kind": "shop", "profile": "pawn", "pal": "junk", "islands": false, "line": ""},
	"04": {"who": "Lenora Hask", "file": "brenna", "kind": "lobby", "profile": "", "pal": "keys", "islands": false,
		"line": "Welcome to the Inn. The rooms upstairs are not ready for guests yet. Come back soon."},
	"05": {"who": "Cal Dunmore", "file": "hollis", "kind": "diner", "profile": "diner", "pal": "food", "islands": false, "line": ""},
	"06": {"who": "Owen", "file": "tobias", "kind": "shop", "profile": "jake", "pal": "tools", "islands": true, "line": ""},
	"13": {"who": "Nell Harker", "file": "wren", "kind": "shop", "profile": "farm", "pal": "farm", "islands": false, "line": ""},
	"V1": {"who": "Rhett Okafor", "file": "cade", "kind": "lobby", "profile": "", "pal": "keys", "islands": false, "rental": true,
		"line": "Vehicle rental. Ask me about an e-bike."},
	"T1": {"who": "Winnie Park", "file": "brenna", "kind": "lobby", "profile": "", "pal": "docs", "islands": false,
		"line": "Town hall. Records, permits and notices. Nothing needs filing today."},
	"T2": {"who": "Eli Voss", "file": "hollis", "kind": "lobby", "profile": "", "pal": "mail", "islands": false,
		"line": "Post office. No mail has come through the shuttle yet, but I will hold anything with your name on it."},
	"H1": {"who": "Ilya Brandt", "file": "tobias", "kind": "shop", "profile": "hardware", "pal": "hardware", "islands": true, "line": ""},
	"B1": {"who": "Iris Calder", "file": "wren", "kind": "diner", "profile": "", "pal": "bottles", "islands": false,
		"line": "The bar is not open for business yet. Pull up a stool anyway."},
	"B2": {"who": "Tess Larkin", "file": "brenna", "kind": "shop", "profile": "bakery", "pal": "bread", "islands": false, "line": ""},
	"R1": {"who": "Ben Ortiz", "file": "hollis", "kind": "diner", "profile": "diner", "pal": "food", "islands": false, "line": ""},
}

const PALS := {
	"food": [Color(0.75, 0.25, 0.2), Color(0.85, 0.7, 0.25), Color(0.35, 0.55, 0.25), Color(0.8, 0.55, 0.3)],
	"metal": [Color(0.22, 0.23, 0.25), Color(0.35, 0.37, 0.4), Color(0.18, 0.2, 0.17), Color(0.5, 0.42, 0.3)],
	"junk": [Color(0.5, 0.35, 0.2), Color(0.3, 0.4, 0.5), Color(0.6, 0.55, 0.45), Color(0.4, 0.25, 0.3)],
	"keys": [Color(0.55, 0.5, 0.4), Color(0.25, 0.3, 0.4), Color(0.7, 0.65, 0.5)],
	"tools": [Color(0.85, 0.45, 0.12), Color(0.3, 0.32, 0.35), Color(0.6, 0.15, 0.12), Color(0.7, 0.7, 0.72)],
	"farm": [Color(0.55, 0.4, 0.22), Color(0.45, 0.55, 0.28), Color(0.7, 0.6, 0.4), Color(0.4, 0.3, 0.2)],
	"docs": [Color(0.8, 0.78, 0.7), Color(0.35, 0.4, 0.5), Color(0.6, 0.5, 0.35)],
	"mail": [Color(0.8, 0.78, 0.7), Color(0.55, 0.3, 0.25), Color(0.3, 0.38, 0.5), Color(0.6, 0.55, 0.4)],
	"hardware": [Color(0.8, 0.45, 0.12), Color(0.35, 0.37, 0.4), Color(0.2, 0.4, 0.6), Color(0.65, 0.6, 0.5)],
	"bottles": [Color(0.2, 0.35, 0.2), Color(0.5, 0.3, 0.12), Color(0.6, 0.2, 0.15), Color(0.2, 0.25, 0.4)],
	"bread": [Color(0.78, 0.6, 0.32), Color(0.65, 0.45, 0.22), Color(0.88, 0.75, 0.5)],
}

var pit: Node3D
var specs: Array = []
var _t := 0.0

# Called by the arch builder for each enterable building.
static func register(p: Node3D, id: String, holder: Node3D, b: Dictionary, door: Array) -> void:
	var cn: Node = p.get_node_or_null("Interiors")
	if cn == null:
		cn = load("res://scripts/tw_orrery_interior.gd").new()
		cn.name = "Interiors"
		cn.set("pit", p)
		p.add_child(cn)
	(cn.get("specs") as Array).append({"id": id, "holder": holder, "b": b, "door": door, "room": null})

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	var main = pit.get("main")
	if main == null or main.get("player") == null:
		return
	var pp: Vector3 = (main.get("player") as Node3D).global_position
	for s in specs:
		var h: Node3D = s["holder"]
		var dist := Vector2(h.global_position.x - pp.x, h.global_position.z - pp.z).length()
		if s["room"] == null and dist < BUILD_M:
			s["room"] = _build_room(s)
			if DEBUG_TOAST:
				main.hud.toast("Interior built: %s" % String(ENTER[String(s["id"])]["who"]), 2.5)
		elif s["room"] != null and dist > FREE_M:
			(s["room"] as Node).queue_free()
			s["room"] = null

# ------------------------------------------------------------------ helpers
# A spot inside or outside a registered building, in world metres. a_off: feet along the front wall from the middle of the wall
# (positive = toward the viewer's right); d: feet inward from the front wall (negative = outside). Zero vector when the id is unknown.
func spot_world(id: String, a_off: float, d: float) -> Vector3:
	for s in specs:
		if String(s["id"]) != id:
			continue
		var b: Dictionary = s["b"]
		var holder: Node3D = s["holder"]
		var side := String(b["front"])
		var w := float(b["w"])
		var dp := float(b["d"])
		var c := {"side": side, "hw": w * 0.5, "hd": dp * 0.5}
		var lf := w if (side == "N" or side == "S") else dp
		return holder.to_global(_bpos(c, lf * 0.5 + a_off, d, 0.0))
	return Vector3.ZERO

# The middle of the doorway, d feet in from the front wall (negative = outside). Zero vector when the id is unknown.
func door_world(id: String, d: float) -> Vector3:
	for s in specs:
		if String(s["id"]) != id:
			continue
		var b: Dictionary = s["b"]
		var holder: Node3D = s["holder"]
		var door: Array = s["door"]
		var c := {"side": String(b["front"]), "hw": float(b["w"]) * 0.5, "hd": float(b["d"]) * 0.5}
		return holder.to_global(_bpos(c, float(door[3]) + float(door[5]) * 0.5, d, 0.0))
	return Vector3.ZERO

# Depth of a registered building's room in feet, front wall to back wall (0 when unknown).
func depth_ft(id: String) -> float:
	for s in specs:
		if String(s["id"]) == id:
			var b: Dictionary = s["b"]
			var side := String(b["front"])
			return float(b["d"]) if (side == "N" or side == "S") else float(b["w"])
	return 0.0

func _bpos(c: Dictionary, a: float, d: float, y: float) -> Vector3:
	var hw: float = c["hw"]
	var hd: float = c["hd"]
	match String(c["side"]):
		"N": return Vector3(hw - a, y, -hd + d) * FT
		"S": return Vector3(-hw + a, y, hd - d) * FT
		"E": return Vector3(hw - d, y, hd - a) * FT
	return Vector3(-hw + d, y, -hd + a) * FT

func _in_lane(c: Dictionary, a: float, d: float, wa: float, wd: float) -> bool:
	var la: float = float(c["door_a"]) - 3.5
	var lb: float = float(c["door_a"]) + float(c["door_w"]) + 3.5
	return a < lb and a + wa > la and d < 12.0 and d + wd > 0.0

func _fits(c: Dictionary, a: float, d: float, wa: float, wd: float) -> bool:
	if a < 0.9 or d < 0.9 or a + wa > float(c["lf"]) - 0.9 + 0.001 or d + wd > float(c["df"]) - 0.9 + 0.001:
		return false
	return not _in_lane(c, a, d, wa, wd)

# A box from its near-left corner (a, d), height y0 .. y0+hy, in front-wall feet. Solid ones get a collider.
func _fb(c: Dictionary, a: float, d: float, y0: float, wa: float, wd: float, hy: float, col: Variant, solid := true) -> void:
	if not _fits(c, a, d, wa, wd):
		return
	var side := String(c["side"])
	var sz := Vector3(wa, hy, wd) if (side == "N" or side == "S") else Vector3(wd, hy, wa)
	var pos := _bpos(c, a + wa * 0.5, d + wd * 0.5, c["floor"] + y0 + hy * 0.5)
	var root: Node3D = c["root"]
	c["pit"].call("_box", root, pos, sz * FT, col)
	if solid:
		c["pit"].call("_solid", root, pos, sz * FT)

func _inward(c: Dictionary) -> Vector3:
	match String(c["side"]):
		"N": return Vector3(0, 0, 1)
		"S": return Vector3(0, 0, -1)
		"E": return Vector3(-1, 0, 0)
	return Vector3(1, 0, 0)

# A shelf unit: carcass plus rows of coloured goods on its open face. face: "d-" (toward the front wall), "a+" or "a-".
func _shelf(c: Dictionary, a: float, d: float, wa: float, wd: float, hy: float, face: String, pal: Array) -> void:
	if not _fits(c, a, d, wa, wd):
		return
	_fb(c, a, d, 0.0, wa, wd, hy, Color(0.3, 0.22, 0.15))
	var rows := 3
	var segs := maxi(2, int(maxf(wa, wd) / 1.7))
	for r in rows:
		var y := 0.9 + float(r) * (hy - 1.2) / float(rows)
		for k in segs:
			var col: Color = pal[(r * 3 + k) % pal.size()]
			var gl := (wa if face == "d-" else wd) / float(segs)
			if face == "d-":
				_fb(c, a + float(k) * gl + 0.15, d - 0.45, y, gl - 0.3, 0.45, 1.1, col, false)
			elif face == "a+":
				_fb(c, a + wa, d + float(k) * gl + 0.15, y, 0.45, gl - 0.3, 1.1, col, false)
			else:
				_fb(c, a - 0.45, d + float(k) * gl + 0.15, y, 0.45, gl - 0.3, 1.1, col, false)

# ------------------------------------------------------------------ the room
func _build_room(s: Dictionary) -> Node3D:
	var id: String = s["id"]
	var spec: Dictionary = ENTER[id]
	var b: Dictionary = s["b"]
	var door: Array = s["door"]
	var holder: Node3D = s["holder"]
	var W: float = float(b["w"])
	var Dp: float = float(b["d"])
	var side := String(b["front"])
	var c := {"pit": pit, "side": side, "hw": W * 0.5, "hd": Dp * 0.5,
		"lf": (W if (side == "N" or side == "S") else Dp), "df": (Dp if (side == "N" or side == "S") else W),
		"door_a": float(door[3]), "door_w": float(door[5]), "floor": 0.15}
	# front steps lift the floor so the doorway meets them
	for dt in _X.DETAILS:
		if dt[0] == id and dt[1] == side and dt[2] == "steps":
			c["floor"] = float(dt[6])
	var root := Node3D.new()
	root.name = "Room_" + id
	holder.add_child(root)
	c["root"] = root
	var ch: float = minf(float(b["wh"]), 11.0)
	var fl: float = c["floor"]
	var kind := String(spec["kind"])
	# floor (full footprint, so it also sits under the open doorway), ceiling and ceiling lights
	var floor_col: Variant = Color(0.36, 0.27, 0.19) if kind != "shop" or String(spec["pal"]) in ["food", "farm", "bread"] else Color(0.45, 0.45, 0.46)
	if String(spec["pal"]) in ["tools", "hardware", "metal"]:
		floor_col = Color(0.4, 0.4, 0.42)
	pit.call("_box", root, Vector3(0.0, (fl - 0.15) * 0.5 * FT, 0.0), Vector3((W - 0.3) * FT, (fl + 0.15) * FT, (Dp - 0.3) * FT), floor_col)
	pit.call("_solid", root, Vector3(0.0, (fl - 0.15) * 0.5 * FT, 0.0), Vector3((W - 0.3) * FT, (fl + 0.15) * FT, (Dp - 0.3) * FT))
	pit.call("_box", root, Vector3(0.0, (ch + fl - 0.2) * FT, 0.0), Vector3((W - 1.2) * FT, 0.4 * FT, (Dp - 1.2) * FT), Color(0.86, 0.84, 0.78))
	var nl := 1 if W * Dp < 2500.0 else (2 if W * Dp < 5000.0 else 4)
	for i in nl:
		var fx := (float(i) + 0.5) / float(nl) - 0.5
		var lp := Vector3(fx * (W - 8.0) * FT, (ch + fl - 0.5) * FT, 0.0)
		pit.call("_box", root, lp, Vector3(5.0 * FT, 0.12 * FT, 1.2 * FT), Color(1.0, 0.95, 0.8), 0.0, 0.9, 1.6)
		var ol := OmniLight3D.new()
		ol.position = lp - Vector3(0.0, 0.4, 0.0)
		ol.omni_range = maxf(W, Dp) * 0.55 * FT + 2.0
		ol.light_energy = 1.1
		ol.light_color = Color(1.0, 0.92, 0.78)
		ol.shadow_enabled = false
		root.add_child(ol)
	var pal: Array = PALS[String(spec["pal"])]
	match kind:
		"diner":
			_diner(c, spec, pal)
		_:
			_shop(c, spec, pal, kind == "lobby")
	return root

func _keeper(c: Dictionary, spec: Dictionary, a: float, d: float, talk_a: float, talk_d: float) -> void:
	var root: Node3D = c["root"]
	var who := String(spec["who"])
	var pos := _bpos(c, a, d, c["floor"])
	var m: Node3D = ModelUtil.spawn(String(spec["file"]))
	if m == null:
		m = ModelUtil.placeholder(Color(0.55, 0.5, 0.45))
	var f := -_inward(c)                         # toward the front wall, so the keeper faces the customer
	m.position = pos
	m.rotation.y = atan2(f.x, f.z)
	root.add_child(m)
	ModelUtil.play(m, "Idle")
	var lb := Label3D.new()
	lb.text = who
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = pos + Vector3(0.0, 2.2, 0.0)
	lb.pixel_size = 0.006
	lb.no_depth_test = true
	lb.outline_size = 8
	root.add_child(lb)
	var it := Interactable.new()
	it.prompt = "Talk to %s" % who
	it.one_shot = false
	it.position = _bpos(c, talk_a, talk_d, c["floor"] + 3.5)
	var main = pit.get("main")
	var prof := String(spec["profile"])
	var line := String(spec["line"])
	if bool(spec.get("rental", false)):
		var rn = pit.get_node_or_null("Rental")
		it.on_interact = func(_p):
			if rn != null:
				rn.call("talk", who)
	elif prof != "":
		it.on_interact = func(_p): _Vendor.open(main, main.get("player"), who, prof)
	else:
		it.on_interact = func(_p): main.call("_say", "%s: %s" % [who, line], 6.0)
	root.add_child(it)

# Counter across the back of the shop with the keeper behind it, shelves behind and along the sides.
func _shop(c: Dictionary, spec: Dictionary, pal: Array, lobby: bool) -> void:
	var lf: float = c["lf"]
	var df: float = c["df"]
	var wood := "timber_planks"
	var ca := lf * 0.12
	var cl := lf * 0.76
	_fb(c, ca, df - 9.0, 0.0, cl, 2.2, 3.4, wood)
	_fb(c, ca - 0.2, df - 9.1, 3.4, cl + 0.4, 2.6, 0.25, Color(0.55, 0.45, 0.33))
	_fb(c, lf * 0.5 - 1.0, df - 8.4, 3.65, 1.4, 1.2, 1.0, Color(0.25, 0.27, 0.3), false)      # till
	# back wall shelving
	var x := 1.2
	while x + 5.0 <= lf - 1.2:
		_shelf(c, x, df - 2.7, 5.0, 1.8, 7.0, "d-", pal)
		x += 5.0
	# side wall shelving, open toward the room, clear of the doorway lane
	var y := 14.0
	while y + 5.0 <= df - 12.0:
		_shelf(c, 1.0, y, 1.8, 5.0, 6.5, "a+", pal)
		_shelf(c, lf - 2.8, y, 1.8, 5.0, 6.5, "a-", pal)
		y += 5.0
	if bool(spec["islands"]) and lf >= 60.0 and df >= 40.0:
		for fx in [0.3, 0.62]:
			var ia: float = lf * float(fx)
			var iy := 16.0
			while iy + 5.0 <= df - 16.0:
				_shelf(c, ia, iy, 2.4, 5.0, 4.5, "a+", pal)
				_shelf(c, ia + 2.4 + 0.5, iy, 2.4, 5.0, 4.5, "a-", pal)
				iy += 5.0
	if lobby:
		# waiting benches along the side walls, near the front but beside the lane
		for sa in [1.0, lf - 2.4]:
			_fb(c, float(sa), 14.0, 0.0, 1.4, 8.0, 1.5, Color(0.4, 0.28, 0.18))
	_keeper(c, spec, lf * 0.5, df - 5.0, lf * 0.5, df - 11.0)

# Diner or bar: counter with stools, the keeper behind it, tables with seats toward the front.
func _diner(c: Dictionary, spec: Dictionary, pal: Array) -> void:
	var lf: float = c["lf"]
	var df: float = c["df"]
	var ca := lf * 0.12
	var cl := lf * 0.76
	_fb(c, ca, df - 10.0, 0.0, cl, 2.4, 3.5, "timber_planks")
	_fb(c, ca - 0.2, df - 10.1, 3.5, cl + 0.4, 2.8, 0.25, Color(0.55, 0.45, 0.33))
	var sa := ca + 1.5
	while sa < ca + cl - 1.0:
		_fb(c, sa, df - 13.0, 0.0, 1.3, 1.3, 2.4, Color(0.65, 0.2, 0.18), false)
		sa += 4.0
	var x := 1.2
	while x + 5.0 <= lf - 1.2:
		_shelf(c, x, df - 2.7, 5.0, 1.8, 7.0, "d-", pal)
		x += 5.0
	# tables with two seats each, in two rows, clear of the doorway lane and the stools
	for row in [16.0, 24.0]:
		var ta := 4.0
		while ta + 3.5 < lf - 4.0:
			_fb(c, ta, float(row), 0.0, 3.5, 3.5, 2.5, "timber_planks")
			_fb(c, ta - 2.0, float(row) + 1.0, 0.0, 1.4, 1.4, 1.6, Color(0.4, 0.28, 0.18), false)
			_fb(c, ta + 4.6, float(row) + 1.0, 0.0, 1.4, 1.4, 1.6, Color(0.4, 0.28, 0.18), false)
			ta += 16.0
	_keeper(c, spec, lf * 0.5, df - 5.0, lf * 0.5, df - 15.0)
