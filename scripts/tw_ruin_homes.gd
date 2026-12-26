extends RefCounted
# Test World only (New Game > Test World). Replaces the east ruins' broken wall corners with five whole, shut-up homes: the same house
# models as the camp (A, B, C), boarded doors and windows, cold soot and burnt ground, a fenced yard each. The three furnished ruin
# scenes (bed, dinner table, kicked door) stay exactly where they are, and the planner puts each one in a front yard where it can.
#
# Order in Main._apply_world_upgrades:  build()  (houses, fences, grass clearing)  ->  painted look walks them  ->  dress()  (boards, soot, ash).
# Boards and soot are added after the painted look so it never recolours them. Nothing here is built unless the Test World is active.
#
# Layout rules (feet, X east, Z south). A lot is 70 ft wide, 22 ft behind the house centre and 46 ft in front of it. It must sit inside the
# flat ruins area, clear of the ruins road, the hidden cache, trees and the other lots, and on ground that is level under the house.

const FT := 0.3048
const HW := 35.0                 # lot half width
const BACK := 22.0               # lot depth behind the house centre
const FRONT := 46.0              # lot depth in front of the house centre (the yard side)
const ZONE := Rect2(228.0, 118.0, 344.0, 224.0)      # x, z, width, depth: inside the flat rectangle the relief keeps level
const CACHE := Vector2(562, 338)
const ROAD := [Vector2(-50, 300), Vector2(250, 250), Vector2(450, 150)]
const KIND_ORDER := ["c", "a", "b", "a", "c"]
const SCORCHED := [1, 3]         # these two homes are visibly scorched, the rest show mainly forced-entry damage

# door x and window centres are metres from the house centre; wx / wz are the outer wall faces (metres)
const KINDS := {
	"a": {"model": "bld_house_a", "wx": 6.89, "wz": 4.75, "door": 4.40,
		"win": [["N", -3.8], ["N", 0.6], ["N", 5.0], ["W", -2.1], ["W", 2.1], ["E", -1.2], ["S", -5.3], ["S", -1.0]]},
	"b": {"model": "bld_house_b", "wx": 6.28, "wz": 5.36, "door": 0.60,
		"win": [["N", -3.7], ["N", 3.7], ["W", 1.7], ["E", 2.6], ["S", -3.7], ["S", 4.5]]},
	"c": {"model": "bld_house_c", "wx": 7.19, "wz": 5.06, "door": -1.90,
		"win": [["N", -0.7], ["N", 4.3], ["E", -2.0], ["E", 2.3], ["W", -1.5], ["S", -5.2], ["S", 2.9], ["S", 5.3]]},
}

const TEX_DIR := "res://assets/textures/test_world/painted_frontier/"

static var _tex_soot_round: ImageTexture = null
static var _tex_soot_tall: ImageTexture = null
static var _tex_ash: ImageTexture = null
static var _tex_path: ImageTexture = null

# ============================================================================ build: houses, fences, collision
static func build(crater: Crater) -> Array:
	var scenes: Array = Landmarks.ruin_picks()
	_remove_old_walls(crater)
	var obstacles: Array = _obstacles(crater)
	var lots: Array = _plan(crater, scenes, obstacles)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9122
	var homes: Array = []
	var clear: Array = []
	var in_yard := 0
	for i in lots.size():
		var lot: Dictionary = lots[i]
		var kind: String = KIND_ORDER[i % KIND_ORDER.size()]
		var d: Dictionary = KINDS[kind]
		var c: Vector2 = lot["c"]
		var yaw: float = lot["yaw"]
		var g: Vector3 = crater.ground(c)
		var holder := Node3D.new()
		holder.name = "RuinHome%d" % i
		holder.position = g
		holder.rotation.y = yaw
		crater.add_child(holder)
		var model := ModelUtil.spawn(String(d["model"]))
		if model != null:
			ModelUtil.soften_metal(model)
			model.position = g
			model.rotation.y = yaw
			crater.add_child(model)
		var boxes: Array = _boxes(kind)
		var prev: bool = crater._no_vis
		crater._no_vis = model != null
		var rot := Basis(Vector3.UP, yaw)
		for bx in boxes:
			var off: Vector3 = rot * Vector3(bx[0], float(bx[1]) - float(bx[4]) * 0.5, bx[2])
			crater._box(g + off, Vector3(bx[3], bx[4], bx[5]), Color(0.4, 0.36, 0.3), true, float(bx[6]) + yaw)
		crater._no_vis = prev
		_fence(crater, c, yaw, float(d["door"]) / FT, rng)
		# no grass under the house or along the footpath
		clear.append(_rect(c, yaw, Vector2(0, 0), Vector2(float(d["wx"]) / FT + 3.0, float(d["wz"]) / FT + 3.0)))
		clear.append(_rect(c, yaw, Vector2(float(d["door"]) / FT, (float(d["wz"]) / FT + FRONT) * 0.5 + 4.0), Vector2(3.5, (FRONT - float(d["wz"]) / FT) * 0.5 + 6.0)))
		for s in scenes:
			if _inside(c, yaw, s, -6.0):
				in_yard += 1
		homes.append({"node": model if model != null else holder, "holder": holder, "kind": kind, "c": c, "yaw": yaw, "idx": i, "scorched": SCORCHED.has(i)})
	crater.terrain.clear_rects.append_array(clear)
	print("Ruin homes: %d homes planned (%d of %d story scenes sit in a yard), %d obstacles checked" % [homes.size(), in_yard, scenes.size(), obstacles.size()])
	return homes

# The seven random wall pairs from Crater._build_ruins go. The furnished scenes' own low corner walls are left alone.
static func _remove_old_walls(crater: Crater) -> void:
	var n := 0
	for ch in crater.get_children():
		if ch.has_meta("tw"):
			var tw: Dictionary = ch.get_meta("tw")
			if String(tw.get("m", "")).begins_with("tw_ruin_wall"):
				ch.queue_free()
				n += 1
	print("Ruin homes: %d old wall pieces removed" % n)

static func _boxes(kind: String) -> Array:
	match kind:
		"a":
			return HouseALayout.BOXES
		"b":
			return HouseBLayout.BOXES
	return HouseCLayout.BOXES

# Trees and other planted things near the ruins (feet), read from the crater's multimesh groups.
static func _obstacles(crater: Crater) -> Array:
	var out: Array = []
	for c in crater.get_children():
		if c == crater.grass or not (c is Node3D):
			continue
		for cc in c.get_children():
			if cc is MultiMeshInstance3D:
				var mm: MultiMesh = (cc as MultiMeshInstance3D).multimesh
				if mm == null or mm.instance_count > 400:
					continue
				for i in mm.instance_count:
					var o: Vector3 = (c as Node3D).position + mm.get_instance_transform(i).origin
					var p := Vector2(o.x, o.z) / FT
					if p.x > ZONE.position.x - 40.0 and p.x < ZONE.end.x + 40.0 and p.y > ZONE.position.y - 40.0 and p.y < ZONE.end.y + 40.0:
						out.append(p)
	return out

# ============================================================================ planner
static func _to_local(c: Vector2, yaw: float, p: Vector2) -> Vector2:
	var d := p - c
	return Vector2(d.x * cos(yaw) - d.y * sin(yaw), d.x * sin(yaw) + d.y * cos(yaw))

static func _to_world(c: Vector2, yaw: float, l: Vector2) -> Vector2:
	return Vector2(c.x + l.x * cos(yaw) + l.y * sin(yaw), c.y - l.x * sin(yaw) + l.y * cos(yaw))

static func _inside(c: Vector2, yaw: float, p: Vector2, m: float) -> bool:
	var l := _to_local(c, yaw, p)
	return l.x >= -HW - m and l.x <= HW + m and l.y >= -BACK - m and l.y <= FRONT + m

static func _outline(c: Vector2, yaw: float, step: float) -> Array:
	var pts: Array = []
	var nx := int(2.0 * HW / step)
	for i in nx + 1:
		var x := -HW + float(i) * step
		pts.append(_to_world(c, yaw, Vector2(x, -BACK)))
		pts.append(_to_world(c, yaw, Vector2(x, FRONT)))
	var nz := int((FRONT + BACK) / step)
	for j in nz + 1:
		var z := -BACK + float(j) * step
		pts.append(_to_world(c, yaw, Vector2(-HW, z)))
		pts.append(_to_world(c, yaw, Vector2(HW, z)))
	return pts

static func _road_points() -> Array:
	var pts: Array = []
	for i in ROAD.size() - 1:
		var a: Vector2 = ROAD[i]
		var b: Vector2 = ROAD[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 4.0))
		for k in n + 1:
			pts.append(a.lerp(b, float(k) / float(n)))
	return pts

static func _facing(c: Vector2, yaw: float, road: Array) -> float:
	var f := Vector2(sin(yaw), cos(yaw))
	var best: Vector2 = road[0]
	var bd := INF
	for r in road:
		var dd := c.distance_squared_to(r)
		if dd < bd:
			bd = dd
			best = r
	return f.dot(best - c)

static func _valid(crater: Crater, c: Vector2, yaw: float, lots: Array, road: Array, obstacles: Array) -> bool:
	for p in _outline(c, yaw, 12.0):
		if not ZONE.has_point(p):
			return false
	for r in road:
		if _inside(c, yaw, r, 8.0):
			return false
	if _inside(c, yaw, CACHE, 16.0):
		return false
	for o in obstacles:
		if _inside(c, yaw, o, 10.0):
			return false
	for lot in lots:
		var c2: Vector2 = lot["c"]
		var y2: float = lot["yaw"]
		for p in _outline(c2, y2, 6.0):
			if _inside(c, yaw, p, 6.0):
				return false
		for p in _outline(c, yaw, 6.0):
			if _inside(c2, y2, p, 6.0):
				return false
		if _inside(c2, y2, c, 0.0) or _inside(c, yaw, c2, 0.0):
			return false
	return _level(crater, c, yaw)

# Ground under the house (and a little around it) must be level: no slope, hump or hollow inside the footprint.
static func _level(crater: Crater, c: Vector2, yaw: float) -> bool:
	var lo := INF
	var hi := -INF
	for lx in [-26.0, 0.0, 26.0]:
		for lz in [-20.0, 0.0, 20.0, 28.0]:
			var w := _to_world(c, yaw, Vector2(lx, lz)) * FT
			var h: float = crater.terrain.height_at(w.x, w.y)
			lo = minf(lo, h)
			hi = maxf(hi, h)
	return hi - lo < 0.5

static func _plan(crater: Crater, scenes: Array, obstacles: Array) -> Array:
	var road: Array = _road_points()
	var lots: Array = []
	for s in scenes:
		var sv: Vector2 = s
		var already := false
		for lot in lots:
			if _inside(lot["c"], lot["yaw"], sv, -6.0):
				already = true
		if already:
			continue
		var opts: Array = []
		for yaw in [0.0, PI, PI * 0.5, -PI * 0.5]:
			for lx in [0.0, -22.0, 22.0, -30.0, 30.0]:
				for lz in [34.0, 28.0, 38.0]:
					var off := _to_world(Vector2.ZERO, float(yaw), Vector2(-float(lx), -float(lz)))
					var c := sv + off
					var key: float = absf(float(lx)) * 0.01 + absf(float(lz) - 34.0) * 0.01
					if _facing(c, float(yaw), road) <= 0.0:
						key += 100.0
					opts.append({"k": key, "c": c, "yaw": float(yaw)})
		opts.sort_custom(func(a, b): return float(a["k"]) < float(b["k"]))
		for o in opts:
			if _valid(crater, o["c"], o["yaw"], lots, road, obstacles):
				lots.append({"c": o["c"], "yaw": o["yaw"]})
				break
	var cand: Array = []
	var x := 250.0
	while x <= 545.0:
		var z := 130.0
		while z <= 330.0:
			for yaw in [0.0, PI]:
				var c2 := Vector2(x, z)
				var dist := INF
				for r in road:
					dist = minf(dist, c2.distance_to(r))
				var k2: float = dist - (8.0 if _facing(c2, float(yaw), road) > 0.0 else 0.0)
				cand.append({"k": k2, "c": c2, "yaw": float(yaw)})
			z += 10.0
		x += 10.0
	cand.sort_custom(func(a, b): return float(a["k"]) < float(b["k"]))
	while lots.size() < 5:
		var placed := false
		for k in cand:
			if _valid(crater, k["c"], k["yaw"], lots, road, obstacles):
				lots.append({"c": k["c"], "yaw": k["yaw"]})
				placed = true
				break
		if not placed:
			break
	return lots

# Axis-aligned grass-clearing rectangle for a rectangle given in a lot's own frame (yaw is always a multiple of 90 degrees).
static func _rect(c: Vector2, yaw: float, local_c: Vector2, half: Vector2) -> Array:
	var wc := _to_world(c, yaw, local_c)
	var swap: bool = absf(sin(yaw)) > 0.5
	return [wc, half.y if swap else half.x, half.x if swap else half.y]

# ============================================================================ fence
static func _fence(crater: Crater, c: Vector2, yaw: float, door_ft: float, rng: RandomNumberGenerator) -> void:
	var gx: float = clampf(door_ft, -HW + 12.0, HW - 12.0)
	var p00: Vector3 = crater.ground(_to_world(c, yaw, Vector2(-HW, -BACK)))
	var p10: Vector3 = crater.ground(_to_world(c, yaw, Vector2(HW, -BACK)))
	var p11: Vector3 = crater.ground(_to_world(c, yaw, Vector2(HW, FRONT)))
	var p01: Vector3 = crater.ground(_to_world(c, yaw, Vector2(-HW, FRONT)))
	var ga: Vector3 = crater.ground(_to_world(c, yaw, Vector2(gx - 7.0, FRONT)))
	var gb: Vector3 = crater.ground(_to_world(c, yaw, Vector2(gx + 7.0, FRONT)))
	crater._fence_run(p00, p10, rng, 0.10, true)
	crater._fence_run(p10, p11, rng, 0.12, true)
	crater._fence_run(p00, p01, rng, 0.12, true)
	crater._fence_run(p01, ga, rng, 0.10, true)
	crater._fence_run(gb, p11, rng, 0.10, true)

# ============================================================================ dress: boards, soot, ash, footpath
static func dress(crater: Crater, homes: Array) -> void:
	_make_textures()
	var board_mat := _board_material()
	var boards := 0
	var decals := 0
	for h in homes:
		var holder: Node3D = h["holder"]
		var d: Dictionary = KINDS[String(h["kind"])]
		var idx: int = h["idx"]
		var heavy: bool = h["scorched"]
		var rng := RandomNumberGenerator.new()
		rng.seed = 4417 + idx * 31
		var wins: Array = d["win"]
		var partial := rng.randi() % wins.size()
		# doors and windows: clean boards
		boards += _board_door(holder, d, board_mat, rng)
		for i in wins.size():
			boards += _board_window(holder, d, String(wins[i][0]), float(wins[i][1]), board_mat, rng, i == partial, i % 2 == 0)
		# soot above and beside the openings, ash and burnt earth at the wall foot
		decals += _soot(holder, d, "S", float(d["door"]), 1.1, 2.4, 1.5, heavy)
		decals += _ash(holder, d, "S", float(d["door"]), 2.8, 1.7, heavy)
		for i in wins.size():
			var w: String = String(wins[i][0])
			var a: float = float(wins[i][1])
			if heavy and i % 2 == 0:
				decals += _soot(holder, d, w, a, 1.0, 2.6, 2.3, true)
				decals += _ash(holder, d, w, a, 2.6, 1.5, true)
			elif not heavy and i == (idx + 1) % wins.size():
				decals += _soot(holder, d, w, a, 0.9, 1.7, 1.9, false)
				decals += _ash(holder, d, w, a, 2.0, 1.2, false)
		decals += _footpath(holder, d)
	print("Ruin homes dressed: %d boards, %d decals" % [boards, decals])

static func _wall_normal(w: String) -> Vector3:
	match w:
		"N":
			return Vector3(0, 0, -1)
		"S":
			return Vector3(0, 0, 1)
		"E":
			return Vector3(1, 0, 0)
	return Vector3(-1, 0, 0)

# Point on the outside wall face, at ground level (house-local metres). along = metres along that wall.
static func _wall_point(d: Dictionary, w: String, along: float) -> Vector3:
	var wx: float = d["wx"]
	var wz: float = d["wz"]
	match w:
		"N":
			return Vector3(along, 0, -wz)
		"S":
			return Vector3(along, 0, wz)
		"E":
			return Vector3(wx, 0, along)
	return Vector3(-wx, 0, along)

static func _board_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "ruin_board"
	var path := TEX_DIR + "act1_painted_wood_light_v2.webp"
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path) as Texture2D
		m.albedo_color = Color(1.0, 0.96, 0.86)
	else:
		m.albedo_color = Color("C7AD7F")
	m.roughness = 0.9
	m.uv1_scale = Vector3(0.6, 0.6, 1.0)
	return m

static func _plank(parent: Node3D, mat: Material, w: String, along: float, y: float, length: float, height: float, rot: float, standoff: float, d: Dictionary) -> void:
	var n := _wall_normal(w)
	var base := _wall_point(d, w, along) + n * standoff
	base.y = y
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var along_x: bool = (w == "N" or w == "S")
	bm.size = Vector3(length, height, 0.04) if along_x else Vector3(0.04, height, length)
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = base
	if along_x:
		mi.rotation.z = rot
	else:
		mi.rotation.x = rot
	parent.add_child(mi)

static func _board_window(parent: Node3D, d: Dictionary, w: String, along: float, mat: Material, rng: RandomNumberGenerator, partial: bool, brace: bool) -> int:
	var made := 0
	var rows: Array = [1.2, 1.55, 1.9] if not partial else [1.2, 1.55]
	for y in rows:
		_plank(parent, mat, w, along + rng.randf_range(-0.05, 0.05), float(y), 1.55 + rng.randf_range(-0.08, 0.1), 0.2, rng.randf_range(-0.02, 0.02), 0.06, d)
		made += 1
	if brace and not partial:
		_plank(parent, mat, w, along, 1.55, 1.95, 0.13, 0.62 * (1.0 if rng.randf() < 0.5 else -1.0), 0.1, d)
		made += 1
	return made

static func _board_door(parent: Node3D, d: Dictionary, mat: Material, rng: RandomNumberGenerator) -> int:
	var made := 0
	var door: float = d["door"]
	for k in 5:
		_plank(parent, mat, "S", door + rng.randf_range(-0.05, 0.05), 0.35 + float(k) * 0.45, 1.65 + rng.randf_range(-0.08, 0.1), 0.2, rng.randf_range(-0.02, 0.02), 0.06, d)
		made += 1
	_plank(parent, mat, "S", door, 1.2, 2.4, 0.14, 0.95 * (1.0 if rng.randf() < 0.5 else -1.0), 0.1, d)
	return made + 1

# ---- decals
static func _make_textures() -> void:
	if _tex_soot_round != null:
		return
	_tex_soot_round = _blob(128, 128, 1.0, 1.0, 11, 0.55, false)
	_tex_soot_tall = _blob(128, 192, 0.8, 1.0, 23, 0.7, true)
	_tex_ash = _blob(128, 96, 1.0, 0.9, 37, 0.5, false)
	_tex_path = _strip(64, 128)

static func _blob(w: int, h: int, sx: float, sy: float, seed_v: int, hard: float, plume: bool) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = 0.045
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u: float = (float(x) / float(w - 1) - 0.5) * 2.0 / sx
			var v: float = (float(y) / float(h - 1) - 0.5) * 2.0 / sy
			var r: float = sqrt(u * u + v * v)
			var n: float = noise.get_noise_2d(float(x), float(y))
			var edge: float = 0.74 + 0.26 * n
			var a: float = clampf((edge - r) / (edge * hard), 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			if plume:
				a *= 0.45 + 0.55 * float(y) / float(h - 1)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

static func _strip(w: int, h: int) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 51
	noise.frequency = 0.08
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u: float = absf(float(x) / float(w - 1) - 0.5) * 2.0
			var v: float = absf(float(y) / float(h - 1) - 0.5) * 2.0
			var n: float = noise.get_noise_2d(float(x), float(y))
			var a: float = clampf((0.92 - u + n * 0.18) / 0.45, 0.0, 1.0) * clampf((1.0 - v) / 0.25, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1, 1, 1, a * 0.85))
	return ImageTexture.create_from_image(img)

# A decal projecting along -Y of its own box. size = (width, projection depth, height).
static func _decal(parent: Node3D, tex: Texture2D, pos: Vector3, bas: Basis, size: Vector3, tint: Color) -> Decal:
	var dc := Decal.new()
	dc.texture_albedo = tex
	dc.size = size
	dc.modulate = tint
	dc.albedo_mix = 1.0
	dc.normal_fade = 0.0
	dc.distance_fade_enabled = true
	dc.distance_fade_begin = 90.0
	dc.distance_fade_length = 40.0
	dc.transform = Transform3D(bas, pos)
	parent.add_child(dc)
	return dc

# Soot on the wall above / around an opening (cy = height of its centre, metres): a charcoal fade, stronger on the scorched homes.
static func _soot(parent: Node3D, d: Dictionary, w: String, along: float, half_w: float, height: float, cy: float, heavy: bool) -> int:
	var n := _wall_normal(w)
	var x := Vector3.UP.cross(n).normalized()
	var z := x.cross(n)
	var face := _wall_point(d, w, along) - n * 0.02
	face.y = cy
	var tint := Color(0.26, 0.255, 0.245, 0.9 if heavy else 0.62)
	var tex: Texture2D = _tex_soot_tall if heavy else _tex_soot_round
	_decal(parent, tex, face, Basis(x, n, z), Vector3(half_w * 2.0 + (1.0 if heavy else 0.4), 0.10, height), tint)
	return 1

# Ash and burnt earth in front of the wall foot, fading outward.
static func _ash(parent: Node3D, d: Dictionary, w: String, along: float, length: float, out: float, heavy: bool) -> int:
	var n := _wall_normal(w)
	var base := _wall_point(d, w, along) + n * (out * 0.35)
	base.y = 0.25
	var rot: float = 0.0 if (w == "N" or w == "S") else PI * 0.5
	var tint := Color(0.40, 0.33, 0.30, 0.92 if heavy else 0.66)
	_decal(parent, _tex_ash, base, Basis(Vector3.UP, rot), Vector3(length * (1.25 if heavy else 1.0), 1.4, out * 2.0 * (1.3 if heavy else 1.0)), tint)
	return 1

# A short worn-dirt footpath from the porch to the gate.
static func _footpath(parent: Node3D, d: Dictionary) -> int:
	var wz: float = d["wz"]
	var z0: float = wz + 1.9
	var z1: float = FRONT * FT + 1.5
	var mid := Vector3(float(d["door"]), 0.25, (z0 + z1) * 0.5)
	_decal(parent, _tex_path, mid, Basis.IDENTITY, Vector3(1.3, 1.4, z1 - z0), Color(0.43, 0.34, 0.24, 0.9))
	return 1
