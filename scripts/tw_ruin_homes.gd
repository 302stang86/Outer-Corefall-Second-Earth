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

const _Plan = preload("res://scripts/tw_ruin_plan.gd")
const FT := 0.3048
const HW := _Plan.HW
const BACK := _Plan.BACK
const FRONT := _Plan.FRONT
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

# ============================================================================ build: houses, fences, collision
static func build(crater: Crater) -> Array:
	var scenes: Array = _Plan.picks()
	_remove_old_walls(crater)
	var lots: Array = _Plan.lots()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9122
	var homes: Array = []
	var clear: Array = []
	var in_yard := 0
	for i in lots.size():
		var lot: Dictionary = lots[i]
		var kind: String = lot["kind"]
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
		_fence(crater, c, yaw, kind, rng)
		# no grass under the house or in the yard approach (the gravel lane already keeps its own strip clear)
		clear.append(_rect(c, yaw, Vector2(0, 0), Vector2(float(d["wx"]) / FT + 3.0, float(d["wz"]) / FT + 3.0)))
		for s in scenes:
			if _Plan.inside(c, yaw, s, -6.0):
				in_yard += 1
		# how level is the ground under the house? (printed so a field test can tell)
		var lo := INF
		var hi := -INF
		for lx in [-24.0, 0.0, 24.0]:
			for lz in [-16.0, 0.0, 16.0]:
				var wp: Vector2 = _Plan.to_world(c, yaw, Vector2(float(lx), float(lz))) * FT
				var hh: float = crater.terrain.height_at(wp.x, wp.y)
				lo = minf(lo, hh)
				hi = maxf(hi, hh)
		print("Ruin home %d (%s) at %.0f, %.0f ft: ground varies %.2f ft under the house" % [i, kind, c.x, c.y, (hi - lo) / FT])
		homes.append({"node": model if model != null else holder, "holder": holder, "kind": kind, "c": c, "yaw": yaw, "idx": i, "scorched": SCORCHED.has(i)})
	crater.terrain.clear_rects.append_array(clear)
	print("Ruin homes: %d homes built (%d of %d story scenes sit in a yard)" % [homes.size(), in_yard, scenes.size()])
	return homes

# Every old broken-wall piece goes: the seven random wall pairs from Crater._build_ruins and the low corner walls of the three
# furnished scenes (these sit inside group nodes, so the search goes through the whole crater). The scenes' beds, tables and doors stay.
static func _remove_old_walls(crater: Crater) -> void:
	var n := 0
	for ch in crater.find_children("*", "", true, false):
		if is_instance_valid(ch) and ch.has_meta("tw"):
			var tw: Dictionary = ch.get_meta("tw")
			if String(tw.get("m", "")).begins_with("tw_ruin_wall"):
				ch.get_parent().remove_child(ch)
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

# Axis-aligned grass-clearing rectangle for a rectangle given in a lot's own frame (yaw is always a multiple of 90 degrees).
static func _rect(c: Vector2, yaw: float, local_c: Vector2, half: Vector2) -> Array:
	var wc: Vector2 = _Plan.to_world(c, yaw, local_c)
	var swap: bool = absf(sin(yaw)) > 0.5
	return [wc, half.y if swap else half.x, half.x if swap else half.y]

# ============================================================================ fence
static func _fence(crater: Crater, c: Vector2, yaw: float, kind: String, rng: RandomNumberGenerator) -> void:
	var gx: float = _Plan.gate_x(kind)
	var p00: Vector3 = crater.ground(_Plan.to_world(c, yaw, Vector2(-HW, -BACK)))
	var p10: Vector3 = crater.ground(_Plan.to_world(c, yaw, Vector2(HW, -BACK)))
	var p11: Vector3 = crater.ground(_Plan.to_world(c, yaw, Vector2(HW, FRONT)))
	var p01: Vector3 = crater.ground(_Plan.to_world(c, yaw, Vector2(-HW, FRONT)))
	var ga: Vector3 = crater.ground(_Plan.to_world(c, yaw, Vector2(gx - 7.0, FRONT)))
	var gb: Vector3 = crater.ground(_Plan.to_world(c, yaw, Vector2(gx + 7.0, FRONT)))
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
		# the home whose yard holds the kicked-off door has no door left in its doorway (only boards)
		var scenes: Array = _Plan.picks()
		if scenes.size() > 2 and _Plan.inside(h["c"], float(h["yaw"]), scenes[2], -6.0):
			_remove_doorway_door(h["node"] as Node3D, d)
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
	print("Ruin homes dressed: %d boards, %d decals" % [boards, decals])

# Deletes the model's own door slab (a thin, door-sized mesh sitting in the front wall at the door position). House-local metres.
static func _remove_doorway_door(model: Node3D, d: Dictionary) -> void:
	if model == null or not model.is_inside_tree():
		return
	var inv := model.global_transform.affine_inverse()
	var door_x: float = d["door"]
	var wz: float = d["wz"]
	var gone := 0
	for ch in model.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi.mesh == null:
			continue
		var bb: AABB = (inv * mi.global_transform) * mi.mesh.get_aabb()
		var ctr := bb.get_center()
		if absf(ctr.x - door_x) < 0.35 and absf(ctr.z - (wz - 0.17)) < 0.3 and bb.size.z < 0.25 and bb.size.x > 0.8 and bb.size.x < 1.3 and bb.size.y > 1.8 and bb.size.y < 2.5:
			mi.get_parent().remove_child(mi)
			mi.queue_free()
			gone += 1
	print("Ruin homes: %d doorway door(s) removed (door lies in the yard)" % gone)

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
