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
const DEBUG_TOAST := false            # set true to get a short message each time a shop room is built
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

# ------------------------------------------------------------------ modern prefab look
# Smooth satin panels, light floors, flush ceiling lights, white and graphite fittings with one accent colour per shop.
# Goods, shelves and small fittings are collected per room and drawn as two multimeshes (boxes, cylinders): two draw calls, not hundreds.
const ACC := {
	"food": Color(0.28, 0.56, 0.36), "metal": Color(0.88, 0.47, 0.14), "junk": Color(0.22, 0.52, 0.60),
	"keys": Color(0.22, 0.44, 0.68), "tools": Color(0.90, 0.46, 0.10), "farm": Color(0.50, 0.62, 0.26),
	"docs": Color(0.26, 0.40, 0.62), "mail": Color(0.78, 0.28, 0.24), "hardware": Color(0.90, 0.50, 0.10),
	"bottles": Color(0.55, 0.26, 0.52), "bread": Color(0.86, 0.56, 0.26),
}
const OFFWHITE := Color(0.90, 0.90, 0.88)
const LGREY := Color(0.78, 0.79, 0.81)
const DGREY := Color(0.17, 0.18, 0.20)
const OAK := Color(0.72, 0.56, 0.38)
var _gm: StandardMaterial3D = null
var _glass: StandardMaterial3D = null
var _lightm: StandardMaterial3D = null

func _goods_mat() -> StandardMaterial3D:
	if _gm == null:
		_gm = StandardMaterial3D.new()
		_gm.vertex_color_use_as_albedo = true
		_gm.roughness = 0.55
	return _gm

func _light_mat() -> StandardMaterial3D:
	if _lightm == null:
		_lightm = StandardMaterial3D.new()
		_lightm.vertex_color_use_as_albedo = true
		_lightm.emission_enabled = true
		_lightm.emission = Color(1.0, 0.97, 0.9)
		_lightm.emission_energy_multiplier = 1.7
	return _lightm

func _glass_mat() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.72, 0.86, 0.95, 0.2)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.08
	return _glass

func _tone(col: Color, rng: RandomNumberGenerator) -> Color:
	var k := rng.randf_range(0.88, 1.08)
	var m := col.lerp(Color(0.72, 0.72, 0.72), 0.16)
	return Color(m.r * k, m.g * k, m.b * k)

func _sz(c: Dictionary, wa: float, hy: float, wd: float) -> Vector3:
	var side := String(c["side"])
	return Vector3(wa, hy, wd) if (side == "N" or side == "S") else Vector3(wd, hy, wa)

# A box from its near-left corner (a, d), height y0 .. y0+hy, in front-wall feet. Checked against the room and the doorway lane.
# Plain colours with no collision and no glow are batched; everything else becomes its own mesh.
func _fb(c: Dictionary, a: float, d: float, y0: float, wa: float, wd: float, hy: float, col: Variant, solid := true, rough := 0.5, glow := 0.0) -> void:
	if not _fits(c, a, d, wa, wd):
		return
	var sz := _sz(c, wa, hy, wd)
	var pos := _bpos(c, a + wa * 0.5, d + wd * 0.5, c["floor"] + y0 + hy * 0.5)
	if (not solid) and glow <= 0.0 and col is Color:
		(c["boxes"] as Array).append([pos, sz * FT, col])
		return
	var root: Node3D = c["root"]
	c["pit"].call("_box", root, pos, sz * FT, col, 0.0, rough, glow)
	if solid:
		c["pit"].call("_solid", root, pos, sz * FT)

# Batched box with no room or lane check (goods inside a unit that was already checked).
func _mb(c: Dictionary, a: float, d: float, y0: float, wa: float, wd: float, hy: float, col: Color) -> void:
	var sz := _sz(c, wa, hy, wd)
	var pos := _bpos(c, a + wa * 0.5, d + wd * 0.5, c["floor"] + y0 + hy * 0.5)
	(c["boxes"] as Array).append([pos, sz * FT, col])

# Batched cylinder centred on (a, d).
func _mc(c: Dictionary, a: float, d: float, y0: float, r: float, hy: float, col: Color) -> void:
	var pos := _bpos(c, a, d, c["floor"] + y0 + hy * 0.5)
	(c["cyls"] as Array).append([pos, Vector3(r * 2.0, hy, r * 2.0) * FT, col])

# Invisible collision for a unit.
func _col(c: Dictionary, a: float, d: float, wa: float, wd: float, hy: float) -> void:
	var sz := _sz(c, wa, hy, wd)
	var pos := _bpos(c, a + wa * 0.5, d + wd * 0.5, c["floor"] + hy * 0.5)
	c["pit"].call("_solid", c["root"], pos, sz * FT)

func _glassbox(c: Dictionary, a: float, d: float, y0: float, wa: float, wd: float, hy: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = _sz(c, wa, hy, wd) * FT
	bm.material = _glass_mat()
	mi.mesh = bm
	mi.position = _bpos(c, a + wa * 0.5, d + wd * 0.5, c["floor"] + y0 + hy * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(c["root"] as Node3D).add_child(mi)

func _flush(c: Dictionary) -> void:
	var bm := BoxMesh.new()
	_flush_mm(c["root"], c["boxes"], bm, _goods_mat())
	_flush_mm(c["root"], c["lights"], BoxMesh.new(), _light_mat())
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.5
	cm.height = 1.0
	cm.radial_segments = 10
	cm.rings = 1
	_flush_mm(c["root"], c["cyls"], cm, _goods_mat())

func _flush_mm(root: Node3D, items: Array, mesh: Mesh, mat: Material) -> void:
	if items.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		var it: Array = items[i]
		var pos: Vector3 = it[0]
		var sz: Vector3 = it[1]
		var col: Color = it[2]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(sz), pos))
		mm.set_instance_color(i, col)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

func _inward(c: Dictionary) -> Vector3:
	match String(c["side"]):
		"N": return Vector3(0, 0, 1)
		"S": return Vector3(0, 0, -1)
		"E": return Vector3(-1, 0, 0)
	return Vector3(1, 0, 0)

# A shelving unit: light carcass, boards, an accent cap and goods of mixed size, colour and gaps (no repeating pattern).
# face: "d-" (toward the front wall, back against the back wall), "a+" or "a-".
func _shelf(c: Dictionary, a: float, d: float, wa: float, wd: float, hy: float, face: String, pal: Array) -> void:
	if not _fits(c, a, d, wa, wd):
		return
	_col(c, a, d, wa, wd, hy)
	var rng: RandomNumberGenerator = c["rng"]
	var acc: Color = c["acc"]
	var along_a := (face == "d-")
	var run_len := wa if along_a else wd
	var depth := wd if along_a else wa
	if face == "d-":
		_mb(c, a, d + wd - 0.1, 0.0, wa, 0.1, hy, LGREY)
		_mb(c, a, d, 0.0, 0.1, wd, hy, LGREY)
		_mb(c, a + wa - 0.1, d, 0.0, 0.1, wd, hy, LGREY)
	elif face == "a+":
		_mb(c, a, d, 0.0, 0.1, wd, hy, LGREY)
		_mb(c, a, d, 0.0, wa, 0.1, hy, LGREY)
		_mb(c, a, d + wd - 0.1, 0.0, wa, 0.1, hy, LGREY)
	else:
		_mb(c, a + wa - 0.1, d, 0.0, 0.1, wd, hy, LGREY)
		_mb(c, a, d, 0.0, wa, 0.1, hy, LGREY)
		_mb(c, a, d + wd - 0.1, 0.0, wa, 0.1, hy, LGREY)
	_mb(c, a, d, hy, wa, wd, 0.12, acc)
	var nsh := 4 if hy > 6.0 else 3
	var gap := (hy - 0.5) / float(nsh)
	for k in nsh:
		var y := 0.45 + float(k) * gap
		_mb(c, a, d, y - 0.1, wa, wd, 0.1, OFFWHITE)
		var t := 0.3
		while t < run_len - 0.6:
			var iw := rng.randf_range(0.45, 1.25)
			if t + iw > run_len - 0.3:
				break
			if rng.randf() < 0.14:
				t += iw + 0.1
				continue
			var ih := rng.randf_range(0.45, maxf(0.55, gap - 0.4))
			var dep := rng.randf_range(0.6, 0.95) * (depth - 0.45)
			var col: Color = _tone(pal[rng.randi() % pal.size()], rng)
			if rng.randf() < 0.3:
				var r := minf(iw, dep) * 0.5
				if along_a:
					_mc(c, a + t + r, d + depth * 0.5, y, r, ih, col)
				else:
					_mc(c, a + depth * 0.5, d + t + r, y, r, ih, col)
			elif along_a:
				_mb(c, a + t, d + (depth - dep) * 0.5, y, iw, dep, ih, col)
			else:
				_mb(c, a + (depth - dep) * 0.5, d + t, y, dep, iw, ih, col)
			t += iw + rng.randf_range(0.08, 0.3)

# A lit drinks or food cooler: shelf carcass with cold-white header strip and a glass front.
func _cooler(c: Dictionary, a: float, d: float, wa: float, wd: float, hy: float, face: String) -> void:
	if not _fits(c, a, d, wa, wd):
		return
	var pal := [Color(0.85, 0.9, 0.95), Color(0.3, 0.6, 0.85), Color(0.35, 0.65, 0.4), Color(0.9, 0.7, 0.3), Color(0.8, 0.3, 0.3)]
	_shelf(c, a, d, wa, wd, hy, face, pal)
	_fb(c, a + 0.1, d + 0.1, hy - 0.5, wa - 0.2, wd - 0.2, 0.1, Color(0.8, 0.95, 1.0), false, 0.3, 1.8)
	if face == "a-":
		_glassbox(c, a - 0.02, d, 0.3, 0.06, wd, hy - 0.8)
	elif face == "a+":
		_glassbox(c, a + wa - 0.04, d, 0.3, 0.06, wd, hy - 0.8)
	else:
		_glassbox(c, a, d - 0.02, 0.3, wa, 0.06, hy - 0.8)

# A glass display case on a white base, lit from inside, with a few goods on the tray.
func _case(c: Dictionary, a: float, d: float, wa: float, wd: float, hy: float, pal: Array) -> void:
	if not _fits(c, a, d, wa, wd):
		return
	_fb(c, a, d, 0.0, wa, wd, 2.8, OFFWHITE, true, 0.4)
	_fb(c, a + 0.1, d + 0.1, 2.8, wa - 0.2, wd - 0.2, 0.06, Color(1.0, 0.95, 0.85), false, 0.5, 1.2)
	_glassbox(c, a, d, 2.86, wa, wd, hy - 2.86)
	var rng: RandomNumberGenerator = c["rng"]
	var t := 0.3
	while t < wa - 0.7:
		var iw := rng.randf_range(0.4, 0.9)
		_mb(c, a + t, d + wd * 0.5 - 0.3, 2.88, iw, 0.6, rng.randf_range(0.3, 0.8), _tone(pal[rng.randi() % pal.size()], rng))
		t += iw + rng.randf_range(0.2, 0.5)

# Counter: white body, accent front panel, dark top, LED strip under the edge, till with a lit screen.
func _counter(c: Dictionary, a: float, d: float, len_ft: float, acc: Color) -> void:
	_fb(c, a, d, 0.0, len_ft, 2.2, 3.4, OFFWHITE, true, 0.4)
	_fb(c, a + 0.4, d - 0.1, 0.5, len_ft - 0.8, 0.1, 2.7, acc, false)
	_fb(c, a - 0.15, d - 0.15, 3.4, len_ft + 0.3, 2.5, 0.22, DGREY, false)
	_fb(c, a + 0.3, d - 0.18, 0.2, len_ft - 0.6, 0.06, 0.1, acc, false, 0.5, 2.0)
	var ta := a + len_ft * 0.5 - 1.0
	_fb(c, ta + 0.2, d + 0.9, 3.62, 0.9, 0.7, 0.2, DGREY, false)
	_fb(c, ta + 0.1, d + 1.45, 3.7, 1.1, 0.08, 0.8, Color(0.75, 0.9, 1.0), false, 0.3, 1.4)
	_fb(c, ta + 1.8, d + 0.5, 3.62, 0.5, 0.35, 0.1, DGREY, false)

func _plant(c: Dictionary, a: float, d: float) -> void:
	if not _fits(c, a - 0.7, d - 0.7, 1.4, 1.4):
		return
	_mc(c, a, d, 0.0, 0.6, 1.1, DGREY)
	_mc(c, a, d, 1.1, 0.8, 1.2, Color(0.25, 0.46, 0.27))
	_mc(c, a + 0.35, d - 0.2, 1.1, 0.5, 2.2, Color(0.32, 0.55, 0.30))
	_mc(c, a - 0.3, d + 0.25, 1.1, 0.45, 1.8, Color(0.22, 0.40, 0.25))
	_col(c, a - 0.6, d - 0.6, 1.2, 1.2, 1.2)

# Waiting bench: light oak seat on dark legs.
func _bench(c: Dictionary, a: float, d: float, wa: float, wd: float) -> void:
	if not _fits(c, a, d, wa, wd):
		return
	_mb(c, a, d, 1.3, wa, wd, 0.25, OAK)
	_mb(c, a + 0.15, d + 0.15, 0.0, 0.2, wd - 0.3, 1.3, DGREY)
	_mb(c, a + wa - 0.35, d + 0.15, 0.0, 0.2, wd - 0.3, 1.3, DGREY)
	_col(c, a, d, wa, wd, 1.6)

# A lit wall screen or board (emissive panel with a thin dark frame).
func _screen(c: Dictionary, a: float, d: float, y0: float, wa: float, wd: float, hy: float, col: Color) -> void:
	_fb(c, a - 0.12, d - 0.05, y0 - 0.12, wa + 0.24, wd + 0.05, hy + 0.24, DGREY, false)
	_fb(c, a, d - 0.02, y0, wa, wd, hy, col, false, 0.3, 1.5)

# Round table with a pedestal and two chairs, one on each side.
func _table(c: Dictionary, ta: float, td: float, acc: Color) -> void:
	_mc(c, ta + 2.0, td + 1.5, 0.0, 0.25, 2.5, DGREY)
	_mc(c, ta + 2.0, td + 1.5, 2.5, 1.5, 0.18, OFFWHITE)
	_mc(c, ta + 2.0, td + 1.5, 0.0, 0.9, 0.1, DGREY)
	for sd in [-1.0, 1.0]:
		var sx: float = ta - 0.9 if sd < 0.0 else ta + 3.6
		_mb(c, sx, td + 0.85, 1.5, 1.3, 1.3, 0.15, acc)
		_mb(c, sx + 0.55, td + 1.4, 0.0, 0.2, 0.2, 1.5, DGREY)
		var bx: float = sx - 0.12 if sd < 0.0 else sx + 1.27
		_mb(c, bx, td + 0.85, 1.6, 0.12, 1.3, 1.5, acc)
	_col(c, ta + 0.5, td, 3.0, 3.0, 2.7)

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
	var pal_name := String(spec["pal"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var c := {"pit": pit, "side": side, "hw": W * 0.5, "hd": Dp * 0.5,
		"lf": (W if (side == "N" or side == "S") else Dp), "df": (Dp if (side == "N" or side == "S") else W),
		"door_a": float(door[3]), "door_w": float(door[5]), "floor": 0.15,
		"rng": rng, "boxes": [], "cyls": [], "lights": [], "acc": ACC.get(pal_name, Color(0.3, 0.5, 0.7)), "name": String(b["name"])}
	# front steps lift the floor so the doorway meets them
	for dt in _X.DETAILS:
		if dt[0] == id and dt[1] == side and dt[2] == "steps":
			c["floor"] = float(dt[6])
	var root := Node3D.new()
	root.name = "Room_" + id
	holder.add_child(root)
	c["root"] = root
	var ch: float = minf(float(b["wh"]), 11.0)
	c["ch"] = ch
	var fl: float = c["floor"]
	var kind := String(spec["kind"])
	# floor (full footprint, so it also sits under the open doorway): light resin tiles, warm tone for food and drink
	var warm: bool = kind == "diner" or pal_name in ["food", "bread", "bottles", "farm"]
	var floor_id := "prefab_floor_warm" if warm else "prefab_floor_grey"
	pit.call("_box", root, Vector3(0.0, (fl - 0.15) * 0.5 * FT, 0.0), Vector3((W - 0.3) * FT, (fl + 0.15) * FT, (Dp - 0.3) * FT), floor_id)
	pit.call("_solid", root, Vector3(0.0, (fl - 0.15) * 0.5 * FT, 0.0), Vector3((W - 0.3) * FT, (fl + 0.15) * FT, (Dp - 0.3) * FT))
	# ceiling tiles and flush light panels in a grid, with a few soft lights
	pit.call("_box", root, Vector3(0.0, (ch + fl - 0.2) * FT, 0.0), Vector3((W - 1.2) * FT, 0.4 * FT, (Dp - 1.2) * FT), "prefab_ceiling")
	var cols := clampi(roundi(W / 18.0), 1, 6)
	var rows := clampi(roundi(Dp / 18.0), 1, 4)
	for i in cols:
		for j in rows:
			var fx := (float(i) + 0.5) / float(cols) - 0.5
			var fz := (float(j) + 0.5) / float(rows) - 0.5
			var lp := Vector3(fx * (W - 6.0) * FT, (ch + fl - 0.42) * FT, fz * (Dp - 6.0) * FT)
			(c["lights"] as Array).append([lp, Vector3(4.0 * FT, 0.08 * FT, 2.0 * FT), Color(1.0, 0.97, 0.9)])
	var lc := clampi(roundi(W / 34.0), 1, 3)
	var lr := clampi(roundi(Dp / 34.0), 1, 2)
	for i in lc:
		for j in lr:
			var gx := (float(i) + 0.5) / float(lc) - 0.5
			var gz := (float(j) + 0.5) / float(lr) - 0.5
			var ol := OmniLight3D.new()
			ol.position = Vector3(gx * (W - 6.0) * FT, (ch + fl - 1.0) * FT, gz * (Dp - 6.0) * FT)
			ol.omni_range = maxf(W / float(lc), Dp / float(lr)) * 0.75 * FT + 3.0
			ol.light_energy = 1.0
			ol.light_color = Color(1.0, 0.95, 0.86)
			ol.shadow_enabled = false
			root.add_child(ol)
	var pal: Array = PALS[pal_name]
	match kind:
		"diner":
			_diner(c, spec, pal)
		_:
			_shop(c, spec, pal, kind == "lobby")
	_header(c)
	_flush(c)
	return root

# Accent band across the back wall above the shelving with the building's name in clean white letters.
func _header(c: Dictionary) -> void:
	var lf: float = c["lf"]
	var df: float = c["df"]
	var ch: float = c["ch"]
	var acc: Color = c["acc"]
	_fb(c, 1.2, df - 1.02, ch - 3.2, lf - 2.4, 0.12, 2.4, acc, false)
	var lb := Label3D.new()
	lb.text = String(c["name"]).to_upper()
	lb.font_size = 72
	lb.pixel_size = 0.0075
	lb.modulate = Color(1.0, 1.0, 1.0)
	lb.outline_size = 0
	lb.shaded = false
	lb.position = _bpos(c, lf * 0.5, df - 1.12, c["floor"] + ch - 2.0)
	var f := -_inward(c)
	lb.rotation.y = atan2(f.x, f.z)
	(c["root"] as Node3D).add_child(lb)


func _keeper(c: Dictionary, spec: Dictionary, a: float, d: float, talk_a: float, talk_d: float) -> void:
	var root: Node3D = c["root"]
	var who := String(spec["who"])
	var pos := _bpos(c, a, d, c["floor"])
	var m: Node3D = ModelUtil.spawn(String(spec["file"]))
	if m == null:
		if not GameState.test_play:
			return                               # no stand-in figures in the real game: the keeper appears once the model exists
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

# Shops and lobbies: counter across the back with the keeper behind it, shelving behind and along the sides, then the fittings
# that belong to what the shop sells.
func _shop(c: Dictionary, spec: Dictionary, pal: Array, lobby: bool) -> void:
	var lf: float = c["lf"]
	var df: float = c["df"]
	var acc: Color = c["acc"]
	var pal_name := String(spec["pal"])
	var ca := lf * 0.12
	var cl := lf * 0.76
	_counter(c, ca, df - 9.0, cl, acc)
	if lobby:
		_back_lobby(c, pal_name, acc)
	elif pal_name == "metal":
		_gun_wall(c)
	else:
		var x := 1.2
		while x + 5.0 <= lf - 1.2:
			_shelf(c, x, df - 2.7, 5.0, 1.8, 7.0, "d-", pal)
			x += 5.0
	# side walls: shelving, coolers for food, clear of the doorway lane
	var y := 14.0
	while y + 5.0 <= df - 12.0:
		if lobby:
			pass
		else:
			if pal_name != "tools" and pal_name != "hardware":
				_shelf(c, 1.0, y, 1.8, 5.0, 6.5, "a+", pal)
			if pal_name == "food" or pal_name == "bread":
				_cooler(c, lf - 3.0, y, 2.2, 5.0, 6.6, "a-")
			else:
				_shelf(c, lf - 2.8, y, 1.8, 5.0, 6.5, "a-", pal)
		y += 5.0
	var islands := bool(spec["islands"]) and pal_name != "food" and lf >= 60.0 and df >= 40.0
	if islands:
		for fx in [0.3, 0.62]:
			var ia: float = lf * float(fx)
			var iy := 16.0
			while iy + 5.0 <= df - 16.0:
				_shelf(c, ia, iy, 2.4, 5.0, 4.5, "a+", pal)
				_shelf(c, ia + 2.4 + 0.5, iy, 2.4, 5.0, 4.5, "a-", pal)
				iy += 5.0
	_equip(c, spec, pal_name, lobby)
	_keeper(c, spec, lf * 0.5, df - 5.0, lf * 0.5, df - 11.0)

# What stands on the floor and hangs on the walls, by what the place does.
func _equip(c: Dictionary, spec: Dictionary, pal_name: String, lobby: bool) -> void:
	var lf: float = c["lf"]
	var df: float = c["df"]
	var acc: Color = c["acc"]
	var pal: Array = PALS[pal_name]
	var rng: RandomNumberGenerator = c["rng"]
	if lobby:
		_bench(c, 1.0, 14.0, 1.6, 8.0)
		_bench(c, lf - 2.6, 14.0, 1.6, 8.0)
		_plant(c, 2.0, 12.4)
		_plant(c, lf - 2.0, 12.4)
		return
	match pal_name:
		"food":
			# produce tables with fruit and veg
			for row in [18.0, 27.0]:
				var ta := 6.0
				while ta + 6.0 < lf - 6.0:
					if _fits(c, ta, float(row), 6.0, 2.8):
						_fb(c, ta, float(row), 0.0, 6.0, 2.8, 2.4, OAK, true, 0.5)
						var px := 0.4
						while px < 5.6:
							var col := _tone([Color(0.8, 0.25, 0.2), Color(0.9, 0.7, 0.2), Color(0.4, 0.65, 0.3), Color(0.85, 0.5, 0.2)][rng.randi() % 4], rng)
							_mc(c, ta + px, float(row) + 0.7, 2.4, 0.28, 0.5, col)
							_mc(c, ta + px, float(row) + 2.0, 2.4, 0.28, 0.5, _tone(Color(0.4, 0.65, 0.3), rng))
							px += 0.62
					ta += 9.0
		"metal":
			# a lit glass case beside the counter
			_case(c, lf * 0.12, 16.0, 7.0, 2.6, 4.6, pal)
		"junk":
			_case(c, 4.0, 15.0, 7.0, 2.6, 4.6, pal)
			_case(c, lf - 11.0, 15.0, 7.0, 2.6, 4.6, pal)
			_fb(c, lf - 6.0, df - 4.8, 0.0, 3.0, 2.6, 4.0, DGREY, true, 0.35)       # safe
			_mc(c, lf - 4.5, df - 4.75, 1.8, 0.45, 0.1, Color(0.85, 0.85, 0.85))
		"tools", "hardware":
			# pegboard wall with tools, a workbench with a vise, paint cans and a tool chest
			_fb(c, 0.95, 14.0, 1.0, 0.12, df - 26.0, 7.0, LGREY, false)
			var py := 15.0
			while py < df - 14.0:
				_mb(c, 1.07, py, rng.randf_range(2.0, 7.0), 0.25, rng.randf_range(0.3, 0.9), rng.randf_range(0.5, 1.3), [acc, DGREY, Color(0.75, 0.2, 0.15), OFFWHITE][rng.randi() % 4])
				py += rng.randf_range(0.6, 1.2)
			if _fits(c, lf - 12.0, 16.0, 8.0, 3.0):
				_fb(c, lf - 12.0, 16.0, 0.0, 8.0, 3.0, 3.0, OAK, true, 0.5)
				_fb(c, lf - 11.7, 16.2, 0.0, 0.3, 2.6, 3.0, DGREY, false)
				_fb(c, lf - 4.3, 16.2, 0.0, 0.3, 2.6, 3.0, DGREY, false)
				_mb(c, lf - 10.0, 17.0, 3.0, 1.0, 0.8, 0.7, DGREY)
			if _fits(c, lf - 6.0, 24.0, 3.5, 2.0):
				_fb(c, lf - 6.0, 24.0, 0.0, 3.5, 2.0, 3.6, Color(0.75, 0.18, 0.14), true, 0.4)
			for k in 8:
				_mc(c, 10.0 + float(k % 4) * 1.1, 14.5 + float(k / 4) * 1.1, 0.0, 0.5, 0.9, [acc, OFFWHITE, DGREY][k % 3])
		"farm":
			# sacks, crates and a weighing scale
			for k in 12:
				var sx := 4.0 + float(k % 4) * 2.0
				var sy := 15.0 + float(k / 4) * 1.5
				_mb(c, sx, sy, 0.0, 1.8, 1.3, 0.8, Color(0.78, 0.68, 0.5))
			for k in 6:
				_mb(c, lf - 14.0 + float(k % 3) * 3.0, 16.0 + float(k / 3) * 2.5, 0.0, 2.6, 2.0, 1.6, OAK)
			_fb(c, lf * 0.5 - 4.0, 16.0, 0.0, 3.0, 3.0, 0.6, DGREY, true, 0.4)
		"bread":
			_case(c, lf * 0.12, 15.0, 8.0, 2.6, 4.6, pal)
			_fb(c, lf - 9.0, df - 5.0, 3.6, 1.6, 1.4, 1.5, DGREY, false)        # coffee machine
	_plant(c, lf - 1.8, 12.4)

# Back wall of the lobbies: cubbies, filing or key cabinet, depending on the place.
func _back_lobby(c: Dictionary, pal_name: String, acc: Color) -> void:
	var lf: float = c["lf"]
	var df: float = c["df"]
	var rng: RandomNumberGenerator = c["rng"]
	var x := 1.4
	match pal_name:
		"mail":
			# sorting wall: dark frame with a grid of pigeonholes and letters
			_fb(c, 1.4, df - 1.9, 0.5, lf - 2.8, 0.8, 7.0, DGREY, true, 0.4)
			var cx := 2.0
			while cx + 1.5 < lf - 2.0:
				for r in 5:
					if rng.randf() < 0.55:
						_mb(c, cx + 0.1, df - 2.02, 1.0 + float(r) * 1.3, 1.1, 0.12, 0.9, _tone([OFFWHITE, acc, Color(0.85, 0.8, 0.6)][rng.randi() % 3], rng))
				cx += 1.5
		"docs":
			while x + 3.0 <= lf - 1.4:
				_fb(c, x, df - 2.9, 0.0, 2.8, 2.0, 4.4, LGREY, true, 0.4)
				for r in 3:
					_mb(c, x + 0.2, df - 3.0, 0.4 + float(r) * 1.4, 2.4, 0.1, 1.1, acc.lerp(OFFWHITE, 0.35))
				x += 3.2
		_:
			# key cabinet and rental board
			_fb(c, 1.4, df - 1.9, 0.5, lf - 2.8, 0.8, 6.8, DGREY, true, 0.4)
			var kx := 2.2
			while kx < lf - 3.0:
				for r in 4:
					_mb(c, kx, df - 2.0, 1.2 + float(r) * 1.3, 0.35, 0.1, 0.35, [acc, Color(0.95, 0.8, 0.2), OFFWHITE][rng.randi() % 3])
				kx += 0.9

# Weapons: dark slatted wall with long guns on rails, ammunition shelving at the ends.
func _gun_wall(c: Dictionary) -> void:
	var lf: float = c["lf"]
	var df: float = c["df"]
	var acc: Color = c["acc"]
	var rng: RandomNumberGenerator = c["rng"]
	_fb(c, 1.2, df - 1.9, 0.5, lf - 2.4, 0.8, 7.0, DGREY, true, 0.4)
	for r in 3:
		var gx := 2.0
		while gx + 3.6 < lf - 2.0:
			var gl := rng.randf_range(2.8, 3.8)
			_mb(c, gx, df - 2.02, 2.0 + float(r) * 1.8, gl, 0.12, 0.18, [Color(0.3, 0.3, 0.32), Color(0.22, 0.22, 0.24), Color(0.42, 0.34, 0.24)][rng.randi() % 3])
			_mb(c, gx + gl * 0.7, df - 2.02, 1.5 + float(r) * 1.8, 0.5, 0.12, 0.6, Color(0.18, 0.18, 0.2))
			gx += gl + 0.9
	_mb(c, 1.2, df - 1.96, 0.5, lf - 2.4, 0.06, 0.12, acc)


# Diner, bar or bakery counter room: counter with round stools, the keeper behind, a menu board, pendant lights,
# a lit display cooler and round tables with chairs toward the front.
func _diner(c: Dictionary, spec: Dictionary, pal: Array) -> void:
	var lf: float = c["lf"]
	var df: float = c["df"]
	var acc: Color = c["acc"]
	var pal_name := String(spec["pal"])
	var ca := lf * 0.12
	var cl := lf * 0.76
	_counter(c, ca, df - 10.0, cl, acc)
	# stools along the customer side
	var sa := ca + 1.5
	while sa < ca + cl - 1.0:
		_mc(c, sa + 0.65, df - 12.4, 0.0, 0.12, 2.2, DGREY)
		_mc(c, sa + 0.65, df - 12.4, 2.2, 0.72, 0.3, acc)
		sa += 4.0
	# back wall: lit cooler line with bottles for bars, a pie and drinks case for the rest, menu board above
	if pal_name == "bottles":
		for k in 3:
			var y := 3.0 + float(k) * 1.7
			_fb(c, 2.0, df - 2.6, y, lf - 4.0, 1.6, 0.12, OFFWHITE, false, 0.4)
			_fb(c, 2.0, df - 1.7, y + 0.06, lf - 4.0, 0.06, 0.08, acc, false, 0.4, 1.6)
			var bx := 2.4
			var rng: RandomNumberGenerator = c["rng"]
			while bx < lf - 3.0:
				_mc(c, bx, df - 1.9, y + 0.12, 0.22, rng.randf_range(0.9, 1.4), _tone(pal[rng.randi() % pal.size()], rng))
				bx += 0.8
		_fb(c, 1.2, df - 2.7, 0.0, lf - 2.4, 1.8, 3.0, DGREY, true, 0.4)
	else:
		var x := 1.2
		while x + 5.0 <= lf - 1.2:
			if int(x / 5.0) % 2 == 0:
				_cooler(c, x, df - 2.7, 5.0, 1.8, 7.0, "d-")
			else:
				_shelf(c, x, df - 2.7, 5.0, 1.8, 7.0, "d-", pal)
			x += 5.0
	# pendant lights over the counter
	var pa := ca + 3.0
	while pa < ca + cl - 2.0:
		_fb(c, pa, df - 9.4, 8.0, 1.4, 1.4, 0.15, acc, false, 0.4, 1.6)
		_mb(c, pa + 0.68, df - 8.72, 8.15, 0.04, 0.04, 2.2, DGREY)
		pa += 8.0
	# tables with two chairs, in two rows toward the front, clear of the doorway lane and the stools
	for row in [16.0, 24.0]:
		var ta := 5.0
		while ta + 5.0 < lf - 4.0:
			if _fits(c, ta - 1.0, float(row), 6.2, 3.1):
				_table(c, ta, float(row), acc)
			ta += 12.0
	_plant(c, 1.8, df - 4.0)
	_plant(c, lf - 1.8, df - 4.0)
	_keeper(c, spec, lf * 0.5, df - 5.0, lf * 0.5, df - 15.0)
