class_name PondLife
extends Node3D
# Plants and fish for the farm pond.
#   Reeds, cattails and bulrushes grow around the shore in random clumps and sway gently in the wind.
#   Fish swim inside the shoreline, fade out into deeper water, scatter when you come close,
#   and a caught fish is replaced after a short while.

const FT := 0.3048
const REED_SHADER := preload("res://shaders/reeds.gdshader")
const FISH_SHADER := preload("res://shaders/fish.gdshader")

# species: length (m), count, back colour, belly colour, speed (m/s), depth range (m), bars, school
const SPECIES := {
	"minnow": {"len": 0.10, "count": 14, "back": Color(0.30, 0.34, 0.26), "belly": Color(0.82, 0.84, 0.78), "speed": 0.45, "d0": 0.10, "d1": 0.70, "bars": 0.0, "school": true},
	"bluegill": {"len": 0.20, "count": 7, "back": Color(0.22, 0.30, 0.20), "belly": Color(0.86, 0.55, 0.22), "speed": 0.35, "d0": 0.20, "d1": 1.10, "bars": 0.35, "school": false},
	"perch": {"len": 0.30, "count": 5, "back": Color(0.28, 0.33, 0.14), "belly": Color(0.90, 0.78, 0.38), "speed": 0.40, "d0": 0.30, "d1": 1.60, "bars": 0.8, "school": false},
	"bass": {"len": 0.52, "count": 2, "back": Color(0.14, 0.20, 0.12), "belly": Color(0.78, 0.80, 0.66), "speed": 0.50, "d0": 0.50, "d1": 2.30, "bars": 0.0, "school": false},
}

var terrain: Terrain
var water_y := 0.0
var player: Player
var pond: Vector2 = Vector2.ZERO         # world metres
var _fish: Array = []
var _school_target := Vector2.ZERO
var _school_t := 0.0
var _active := false

# ------------------------------------------------------------------ mesh builder
class MB:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var i := PackedInt32Array()

	func vert(p: Vector3, nn: Vector3, col: Color, u: float, h: float) -> int:
		v.append(p)
		n.append(nn)
		c.append(col)
		uv.append(Vector2(u, h))
		return v.size() - 1

	func tri(a: int, b: int, d: int) -> void:
		i.append(a)
		i.append(b)
		i.append(d)

	func quad(a: int, b: int, d: int, e: int) -> void:
		tri(a, b, d)
		tri(d, b, e)

	func build() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

# A curved leaf blade. height and width in metres, bend 0..1 leans it over along heading.
static func _blade(mb: MB, base: Vector3, heading: float, height: float, width: float, bend: float, c0: Color, c1: Color, h0: float, h1: float) -> void:
	var dir := Vector3(cos(heading), 0.0, sin(heading))
	var side := Vector3(-dir.z, 0.0, dir.x)
	var segs := 6
	var prev_l := -1
	var prev_r := -1
	for k in segs + 1:
		var t := float(k) / float(segs)
		var pos := base + dir * (bend * height * t * t) + Vector3(0, height * t * (1.0 - 0.25 * bend * t), 0)
		var tang := (dir * (2.0 * bend * height * t) + Vector3(0, height * (1.0 - 0.5 * bend * t), 0)).normalized()
		var nrm := side.cross(tang).normalized()
		var w := width * 0.5 * (1.0 - pow(t, 1.6)) + 0.002
		var col := c0.lerp(c1, t)
		var hh := lerpf(h0, h1, t)
		var l := mb.vert(pos - side * w, nrm, col, 0.0, hh)
		var r := mb.vert(pos + side * w, nrm, col, 1.0, hh)
		if prev_l >= 0:
			mb.quad(prev_l, prev_r, l, r)
		prev_l = l
		prev_r = r

# A tapered tube along a direction. radii run from the start to the end.
static func _tube(mb: MB, base: Vector3, dir: Vector3, length: float, radii: Array, col0: Color, col1: Color, h0: float, h1: float, sides: int) -> void:
	var d := dir.normalized()
	var a := d.cross(Vector3.UP)
	if a.length() < 0.01:
		a = d.cross(Vector3.RIGHT)
	a = a.normalized()
	var b := d.cross(a).normalized()
	var rings := radii.size()
	var first := mb.v.size()
	for k in rings:
		var t := float(k) / float(rings - 1)
		var centre := base + d * (length * t)
		var col := col0.lerp(col1, t)
		for s in sides:
			var ang := TAU * float(s) / float(sides)
			var out := a * cos(ang) + b * sin(ang)
			mb.vert(centre + out * float(radii[k]), out, col, float(s) / float(sides), lerpf(h0, h1, t))
	for k in rings - 1:
		for s in sides:
			var s2 := (s + 1) % sides
			var q0 := first + k * sides + s
			var q1 := first + k * sides + s2
			mb.quad(q0, q1, q0 + sides, q1 + sides)

static func _reed_clump(rng: RandomNumberGenerator) -> ArrayMesh:
	var mb := MB.new()
	for k in 13:
		var ang := rng.randf() * TAU
		var off := Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.0, 0.16)
		var ht := rng.randf_range(1.7, 2.7)
		var tone := rng.randf_range(0.0, 1.0)
		var c0 := Color(0.16 + 0.05 * tone, 0.24 + 0.04 * tone, 0.09)
		var c1 := Color(0.46 + 0.14 * tone, 0.50 + 0.05 * tone, 0.20)
		_blade(mb, off, rng.randf() * TAU, ht, rng.randf_range(0.035, 0.055), rng.randf_range(0.10, 0.45), c0, c1, 0.0, 1.0)
	# a few stalks carrying a soft grey-tan plume
	for k in 3:
		var ang2 := rng.randf() * TAU
		var off2 := Vector3(cos(ang2), 0, sin(ang2)) * rng.randf_range(0.0, 0.1)
		var lean := Vector3(rng.randf_range(-0.12, 0.12), 1.0, rng.randf_range(-0.12, 0.12)).normalized()
		var sh := rng.randf_range(2.2, 2.9)
		_tube(mb, off2, lean, sh, [0.007, 0.005, 0.004], Color(0.28, 0.33, 0.14), Color(0.5, 0.5, 0.26), 0.0, 0.85, 4)
		var top := off2 + lean * sh
		_tube(mb, top, lean, 0.34, [0.004, 0.028, 0.03, 0.02, 0.006], Color(0.52, 0.44, 0.34), Color(0.66, 0.6, 0.5), 0.85, 1.0, 6)
	return mb.build()

static func _cattail_clump(rng: RandomNumberGenerator) -> ArrayMesh:
	var mb := MB.new()
	for k in 9:
		var ang := rng.randf() * TAU
		var off := Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.0, 0.12)
		_blade(mb, off, rng.randf() * TAU, rng.randf_range(1.1, 1.6), rng.randf_range(0.03, 0.045), rng.randf_range(0.2, 0.55), Color(0.14, 0.22, 0.08), Color(0.36, 0.45, 0.16), 0.0, 0.7)
	for k in 3:
		var ang2 := rng.randf() * TAU
		var off2 := Vector3(cos(ang2), 0, sin(ang2)) * rng.randf_range(0.0, 0.1)
		var lean := Vector3(rng.randf_range(-0.1, 0.1), 1.0, rng.randf_range(-0.1, 0.1)).normalized()
		var sh := rng.randf_range(1.35, 1.9)
		_tube(mb, off2, lean, sh, [0.007, 0.006, 0.005], Color(0.22, 0.30, 0.12), Color(0.38, 0.42, 0.18), 0.0, 0.8, 5)
		var top := off2 + lean * sh
		_tube(mb, top, lean, 0.19, [0.002, 0.016, 0.021, 0.021, 0.017, 0.004], Color(0.28, 0.16, 0.08), Color(0.2, 0.11, 0.06), 0.8, 0.96, 8)
		_tube(mb, top + lean * 0.19, lean, 0.09, [0.004, 0.003, 0.0015], Color(0.42, 0.4, 0.18), Color(0.5, 0.46, 0.22), 0.96, 1.0, 4)
	return mb.build()

static func _bulrush_clump(rng: RandomNumberGenerator) -> ArrayMesh:
	var mb := MB.new()
	for k in 9:
		var ang := rng.randf() * TAU
		var off := Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.0, 0.14)
		var tilt := rng.randf_range(0.0, 0.2)
		var hd := rng.randf() * TAU
		var lean := Vector3(cos(hd) * tilt, 1.0, sin(hd) * tilt).normalized()
		var sh := rng.randf_range(1.4, 2.1)
		_tube(mb, off, lean, sh, [0.011, 0.009, 0.007, 0.0045], Color(0.12, 0.2, 0.09), Color(0.3, 0.38, 0.14), 0.0, 0.92, 5)
		if rng.randf() < 0.55:
			var top := off + lean * sh
			var out := Vector3(cos(hd), 0.0, sin(hd))
			for j in 3:
				var sd := (out * 0.8 + Vector3(0, -0.4 + 0.25 * j, 0) + Vector3(-out.z, 0, out.x) * (0.35 * (j - 1))).normalized()
				_tube(mb, top - lean * 0.05, sd, 0.1, [0.002, 0.011, 0.012, 0.007, 0.002], Color(0.34, 0.2, 0.1), Color(0.26, 0.15, 0.08), 0.95, 1.0, 6)
	return mb.build()

# ------------------------------------------------------------------ setup
func setup(c: Crater, p: Player) -> void:
	terrain = c.terrain
	water_y = c.water_y
	player = p
	pond = WorldData.POND_FT * FT
	var rng := RandomNumberGenerator.new()
	rng.seed = 4471
	_plant(_reed_clump(rng), 150, rng, 0.0)
	_plant(_cattail_clump(rng), 130, rng, 1.7)
	_plant(_bulrush_clump(rng), 110, rng, 3.4)
	_build_fish(rng)

func _plant(mesh: ArrayMesh, count: int, rng: RandomNumberGenerator, noise_off: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = REED_SHADER
	var noise := FastNoiseLite.new()
	noise.seed = 31 + int(noise_off * 10.0)
	noise.frequency = 1.1
	var xf: Array[Transform3D] = []
	var guard := 0
	while xf.size() < count and guard < count * 30:
		guard += 1
		var a := rng.randf() * TAU
		# clumps gather in patches: skip where the patch noise is low
		if noise.get_noise_1d(a * 2.2 + noise_off) < -0.1:
			continue
		# keep the dock and Tobias's spot clear
		if absf(wrapf(a - PondShape.DOCK_ANGLE, -PI, PI)) < 0.3 or absf(wrapf(a - 0.25, -PI, PI)) < 0.14:
			continue
		var nn := rng.randf_range(0.9, 1.14)
		var pf: Vector2 = WorldData.POND_FT + Vector2.from_angle(a) * (PondShape.shore_r(a) * nn)
		var x := pf.x * FT
		var z := pf.y * FT
		var s := rng.randf_range(0.75, 1.25)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s))
		xf.append(Transform3D(b, Vector3(x, terrain.height_at(x, z) - 0.06, z)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for k in xf.size():
		mm.set_instance_transform(k, xf[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = GameSettings.plant_range()
	add_child(mi)

# ------------------------------------------------------------------ fish
static func _fish_mesh(back: Color, belly: Color, bars: float) -> ArrayMesh:
	var mb := MB.new()
	var rings := 18
	var sides := 10
	for k in rings + 1:
		var t := float(k) / float(rings)
		var r: float
		if t < 0.38:
			r = sqrt(maxf(0.0, 1.0 - pow((t - 0.38) / 0.38, 2.0)))
			r = maxf(r, 0.14) if t > 0.0 else 0.05
		else:
			r = pow(1.0 - (t - 0.38) / 0.62, 0.9) * 0.9 + 0.1
			r = maxf(r, 0.1)
		var ry := 0.115 * r
		var rz := 0.062 * r
		var bar := 1.0
		if bars > 0.0:
			var band := sin(t * 38.0)
			bar = 1.0 - bars * 0.35 * smoothstep(0.55, 0.9, band) * smoothstep(0.2, 0.3, t) * (1.0 - smoothstep(0.78, 0.9, t))
		for s in sides:
			var ang := TAU * float(s) / float(sides)
			var cy := cos(ang)
			var sz := sin(ang)
			var mixv := smoothstep(-0.55, 0.55, cy)
			var col := belly.lerp(back * bar, mixv)
			if t > 0.08 and t < 0.15 and absf(sz) > 0.85 and cy > -0.2 and cy < 0.7:
				col = Color(0.03, 0.03, 0.03)
			mb.vert(Vector3(t - 0.45, cy * ry, sz * rz), Vector3(0, cy, sz).normalized(), col, t, 0.0)
	for k in rings:
		for s in sides:
			var s2 := (s + 1) % sides
			var q0 := k * sides + s
			var q1 := k * sides + s2
			mb.quad(q0, q1, q0 + sides, q1 + sides)
	# tail fin, dorsal fin, belly fin
	var fc := back.lerp(belly, 0.25) * 0.85
	var t0 := mb.vert(Vector3(0.93 - 0.45, 0.0, 0.0), Vector3(0, 0, 1), fc, 0.93, 0.0)
	var t1 := mb.vert(Vector3(1.14 - 0.45, 0.17, 0.0), Vector3(0, 0, 1), fc * 1.1, 1.0, 0.0)
	var t2 := mb.vert(Vector3(1.14 - 0.45, -0.17, 0.0), Vector3(0, 0, 1), fc * 1.1, 1.0, 0.0)
	var t3 := mb.vert(Vector3(1.06 - 0.45, 0.0, 0.0), Vector3(0, 0, 1), fc, 0.97, 0.0)
	mb.tri(t0, t1, t3)
	mb.tri(t0, t3, t2)
	var d0 := mb.vert(Vector3(0.34 - 0.45, 0.105, 0.0), Vector3(0, 0, 1), fc, 0.34, 0.0)
	var d1 := mb.vert(Vector3(0.50 - 0.45, 0.2, 0.0), Vector3(0, 0, 1), fc * 1.15, 0.5, 0.0)
	var d2 := mb.vert(Vector3(0.66 - 0.45, 0.085, 0.0), Vector3(0, 0, 1), fc, 0.66, 0.0)
	mb.tri(d0, d1, d2)
	var p0 := mb.vert(Vector3(0.42 - 0.45, -0.1, 0.0), Vector3(0, 0, 1), belly * 0.9, 0.42, 0.0)
	var p1 := mb.vert(Vector3(0.52 - 0.45, -0.17, 0.0), Vector3(0, 0, 1), belly, 0.52, 0.0)
	var p2 := mb.vert(Vector3(0.62 - 0.45, -0.085, 0.0), Vector3(0, 0, 1), belly * 0.9, 0.62, 0.0)
	mb.tri(p0, p1, p2)
	return mb.build()

func _build_fish(rng: RandomNumberGenerator) -> void:
	for sp in SPECIES.keys():
		var d: Dictionary = SPECIES[sp]
		var mesh := _fish_mesh(d["back"], d["belly"], d["bars"])
		var mat := ShaderMaterial.new()
		mat.shader = FISH_SHADER
		mat.render_priority = -1
		mat.set_shader_parameter("water_y", water_y)
		mat.set_shader_parameter("swim_speed", 7.0 - 5.0 * float(d["len"]))
		for k in int(d["count"]):
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var L: float = d["len"] * rng.randf_range(0.85, 1.15)
			mi.scale = Vector3(L, L, L)
			mi.visible = false
			add_child(mi)
			var f := {
				"node": mi, "sp": sp, "len": L, "pos": _random_spot(rng), "heading": rng.randf() * TAU,
				"target": Vector2.ZERO, "depth": rng.randf_range(d["d0"], d["d1"]), "speed": d["speed"],
				"flee": 0.0, "wait": rng.randf() * 2.0, "gone": 0.0, "off": Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6)), "phase": rng.randf() * TAU,
			}
			f["target"] = f["pos"]
			_fish.append(f)

func _random_spot(rng: RandomNumberGenerator) -> Vector2:
	var a := rng.randf() * TAU
	var r: float = PondShape.shore_r(a) * rng.randf_range(0.05, 0.82) * FT
	return pond + Vector2.from_angle(a) * r

func _inside(p: Vector2, limit: float) -> bool:
	return PondShape.n(p / FT) < limit

# Called by the fishing spot when a fish is caught: one fish goes, and a new one turns up soon.
func catch_one() -> void:
	var cands: Array = []
	for f in _fish:
		if f["gone"] <= 0.0 and f["sp"] != "minnow":
			cands.append(f)
	if cands.is_empty():
		return
	var f: Dictionary = cands[randi() % cands.size()]
	f["gone"] = randf_range(35.0, 60.0)
	(f["node"] as MeshInstance3D).visible = false

func _process(delta: float) -> void:
	if player == null:
		return
	var pp := Vector2(player.global_position.x, player.global_position.z)
	var near := pp.distance_to(pond) < 160.0
	if near != _active:
		_active = near
		for f in _fish:
			(f["node"] as MeshInstance3D).visible = near and f["gone"] <= 0.0
	if not _active:
		return
	_school_t -= delta
	if _school_t <= 0.0:
		_school_t = randf_range(4.0, 9.0)
		_school_target = _random_spot(_rng())
	for f in _fish:
		_step(f, delta, pp)

var _rng_i := RandomNumberGenerator.new()
func _rng() -> RandomNumberGenerator:
	return _rng_i

func _step(f: Dictionary, delta: float, pp: Vector2) -> void:
	var node: MeshInstance3D = f["node"]
	if f["gone"] > 0.0:
		f["gone"] = float(f["gone"]) - delta
		if f["gone"] <= 0.0:
			f["gone"] = 0.0
			f["pos"] = _random_spot(_rng())
			f["target"] = f["pos"]
			node.visible = true
		return
	var d: Dictionary = SPECIES[f["sp"]]
	var pos: Vector2 = f["pos"]
	var heading: float = f["heading"]
	# scatter when the player comes close
	var away: Vector2 = pos - pp
	if away.length() < 4.5 and float(f["flee"]) <= 0.0:
		f["flee"] = 1.6
		var tgt: Vector2 = pos + away.normalized() * 6.0
		if not _inside(tgt, 0.85):
			tgt = pond + (tgt - pond) * 0.5
		f["target"] = tgt
	f["flee"] = maxf(0.0, float(f["flee"]) - delta)
	var target: Vector2 = f["target"]
	if d["school"] and float(f["flee"]) <= 0.0:
		target = _school_target + (f["off"] as Vector2)
		if not _inside(target, 0.85):
			target = pond
	elif pos.distance_to(target) < 0.5 or float(f["wait"]) > 0.0:
		f["wait"] = float(f["wait"]) - delta
		if float(f["wait"]) <= 0.0 and pos.distance_to(target) < 0.5:
			target = _random_spot(_rng())
			f["target"] = target
			f["wait"] = _rng().randf_range(0.0, 3.0) if f["sp"] != "bass" else _rng().randf_range(1.0, 5.0)
			f["depth"] = _rng().randf_range(d["d0"], d["d1"])
	var want := atan2(target.y - pos.y, target.x - pos.x)
	var diff := wrapf(want - heading, -PI, PI)
	var turn := (3.2 if float(f["flee"]) > 0.0 else 1.6) / (0.6 + 2.0 * float(f["len"]))
	heading += clampf(diff, -turn * delta, turn * delta)
	var spd: float = float(d["speed"]) * (3.0 if float(f["flee"]) > 0.0 else 1.0)
	if pos.distance_to(target) < 0.6:
		spd *= 0.25
	var step := Vector2(cos(heading), sin(heading)) * spd * delta
	var np := pos + step
	if not _inside(np, 0.88):
		heading = atan2(pond.y - pos.y, pond.x - pos.x)
		np = pos
		f["target"] = _random_spot(_rng())
	f["pos"] = np
	f["heading"] = heading
	var bed: float = terrain.height_at(np.x, np.y)
	var y := clampf(water_y - float(f["depth"]), bed + 0.06, water_y - 0.04)
	node.position = Vector3(np.x, y, np.y)
	node.rotation = Vector3(0.0, atan2(sin(heading), -cos(heading)), 0.0)
