class_name CraterWall
extends Node3D
# Crater wall theme: tarnished silver-metal skin laid over the whole wall ring of a crater, with rim spikes, boulders
# and pointed debris at the foot, and a few glowing yellow-lime vein formations per section. The heightmap and the
# terrain mesh are not changed. Built in sections around the ring; every section has its own copy of the wall material
# (same textures) so each can have its own lit formations.
# Everything is generic: build(terrain, centre_ft, r_foot_ft, r_rim_ft, seed) can be used for any crater.
# Collision: the wall itself cannot be climbed (player.gd), so the skin only needs collision at the very bottom;
# foot boulders and debris are solid (convex hulls). All of it is in group "no_climb".
# Data are feet (X east, Z south); the engine is meters.

const FT := 0.3048
const SECTORS := 26
const R_FOOT_FT := 1385.0
const R_RIM_FT := 1722.0
const PROTO_CENTRE_FT := Vector2(-1440.0, 300.0)   # the first section is centred here (the approved west-wall prototype)

# The hand-placed formations of the prototype section: [across 0..1, up the wall 0..1, angle, length m, radius m, pocket].
const PROTO_FORMATIONS := [
	[0.22, 0.30, 0.05, 11.0, 1.6, false],
	[0.72, 0.42, 0.55, 9.0, 1.5, false],
	[0.46, 0.57, -0.35, 12.0, 2.4, true],
	[0.16, 0.72, 0.20, 8.0, 1.4, false],
	[0.84, 0.22, -0.15, 7.0, 1.4, false],
]

static var _mat: ShaderMaterial = null
static var _mats: Array = []

static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/crater_wall.gdshader")
		var names := {"wall_a": "crater_wall_a", "wall_n": "crater_wall_n", "wall_orm": "crater_wall_orm", "wall_vein": "crater_wall_vein_mask"}
		for k in names:
			var t := load("res://assets/textures/%s.webp" % names[k]) as Texture2D
			if t == null:
				continue
			var img := t.get_image()
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			_mat.set_shader_parameter(k, ImageTexture.create_from_image(img))
	return _mat

# Called every frame by Main: 0 by day, 1 at night. Only the wall veins react.
static func set_night(k: float) -> void:
	for m in _mats:
		(m as ShaderMaterial).set_shader_parameter("night_k", k)

var terrain: Terrain
var centre_ft := Vector2.ZERO
var r_foot := R_FOOT_FT
var r_rim := R_RIM_FT
var _noise_a := FastNoiseLite.new()
var _noise_b := FastNoiseLite.new()
var _noise_c := FastNoiseLite.new()
var _th0 := 0.0
var _step := TAU / SECTORS

func build(t: Terrain, centre: Vector2 = Vector2.ZERO, foot_ft: float = R_FOOT_FT, rim_ft: float = R_RIM_FT, seed_i: int = 7101) -> void:
	var t0 := Time.get_ticks_msec()
	terrain = t
	centre_ft = centre
	r_foot = foot_ft
	r_rim = rim_ft
	_mats.clear()
	_noise_a.seed = seed_i
	_noise_a.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_a.frequency = 0.011
	_noise_b.seed = seed_i + 1
	_noise_b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_b.frequency = 0.0055
	_noise_c.seed = seed_i + 2
	_noise_c.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_c.frequency = 0.03
	_th0 = atan2(PROTO_CENTRE_FT.y - centre.y, PROTO_CENTRE_FT.x - centre.x)
	for i in SECTORS:
		_build_sector(i, seed_i)
	print("CraterWall: %d sections built in %d ms" % [SECTORS, Time.get_ticks_msec() - t0])

func _h(x_m: float, z_m: float) -> float:
	return terrain.height_at(x_m, z_m)

# Outward-facing surface normal of the terrain at a point (meters).
func _n(x_m: float, z_m: float) -> Vector3:
	var e := 1.5
	var dx := (_h(x_m + e, z_m) - _h(x_m - e, z_m)) / (2.0 * e)
	var dz := (_h(x_m, z_m + e) - _h(x_m, z_m - e)) / (2.0 * e)
	return Vector3(-dx, 1.0, -dz).normalized()

func _pt(th: float, r_ft: float) -> Vector2:
	# world position in meters of a point on the ring
	return (centre_ft + Vector2(cos(th), sin(th)) * r_ft) * FT

# Outward offset in feet: broad plates, bump-outs, stepped ledges and deep vertical clefts. Uses world position (feet), so
# neighbouring sections match exactly and the ring has no seam.
func _offset_ft(x: float, h: float, z: float) -> float:
	var plates := 5.0 + 5.5 * _noise_b.get_noise_3d(x, h * 0.5, z)
	var bump := maxf(0.0, _noise_b.get_noise_3d(x + 900.0, h * 0.3 + 300.0, z + 400.0) - 0.15) * 40.0
	var strata := fposmod(h / 41.0 + _noise_a.get_noise_3d(x, 50.0, z) * 0.4, 1.0)
	var ledge := 4.5 * smoothstep(0.0, 0.12, strata) * (1.0 - smoothstep(0.8, 1.0, strata))
	var fine := 1.4 * _noise_c.get_noise_3d(x, h * 0.45, z)
	var cr := absf(_noise_a.get_noise_3d(x, h * 0.35, z))
	var cleft := (1.0 - smoothstep(0.0, 0.09, cr)) * 9.5
	return maxf(plates + bump + ledge + fine - cleft, 0.0)

func _build_sector(i: int, seed_i: int) -> void:
	var th_c := _th0 + float(i) * _step
	var half := _step * 0.5
	var mid_r := 0.5 * (r_foot + r_rim)
	var origin_m := _pt(th_c, mid_r)
	var node := Node3D.new()
	node.name = "Section%02d" % i
	node.position = Vector3(origin_m.x, 0.0, origin_m.y)
	add_child(node)
	var shift := Vector3(origin_m.x, 0.0, origin_m.y)
	var mat := material().duplicate() as ShaderMaterial
	_mats.append(mat)
	_set_formations(mat, th_c, half, i, seed_i)
	_skin(node, shift, th_c, half, mat)
	_rim(node, shift, th_c, half, i, mat)
	_foot(node, shift, th_c, half, i, mat)

func _skin(node: Node3D, shift: Vector3, th_c: float, half: float, mat: ShaderMaterial) -> void:
	var NA := 72
	var NR := 96
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	verts.resize((NA + 1) * (NR + 1))
	for ir in NR + 1:
		var v := float(ir) / NR
		var r_ft := lerpf(r_foot, r_rim, v)
		var edge_r := smoothstep(0.0, 0.05, v) * (1.0 - smoothstep(0.93, 1.0, v))
		for ia in NA + 1:
			var u := float(ia) / NA
			var th := th_c + lerpf(-half, half, u)
			var p := _pt(th, r_ft)
			var h := _h(p.x, p.y)
			var n := _n(p.x, p.y)
			var off_m := 0.15 + edge_r * _offset_ft(p.x / FT, h / FT, p.y / FT) * FT
			verts[ir * (NA + 1) + ia] = Vector3(p.x, h, p.y) + n * off_m - shift
	for ir in NR:
		for ia in NA:
			var a := ir * (NA + 1) + ia
			var b := a + 1
			var c := a + NA + 1
			var d := c + 1
			idx.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var mi := _commit(node, "Skin", verts, idx, mat, false)
	# collision only for the lowest band of the wall (the player cannot climb above it anyway)
	var faces := PackedVector3Array()
	for ir in 14:
		for ia in NA:
			var a := ir * (NA + 1) + ia
			var b := a + 1
			var c := a + NA + 1
			var d := c + 1
			faces.append_array(PackedVector3Array([verts[a], verts[c], verts[b], verts[b], verts[c], verts[d]]))
	var body := StaticBody3D.new()
	body.add_to_group("no_climb")
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)

# Appends one noise-shaped tapered column (a spike) to a shared vertex/index list. Returns the point slice start.
func _add_column(verts: PackedVector3Array, idx: PackedInt32Array, base: Vector3, height: float, radius: float, lean: Vector3, seed_i: int, sides := 16, rings := 40) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var start := verts.size()
	var twist := rng.randf_range(-0.8, 0.8)
	var facet_phase := rng.randf() * TAU
	for ri in rings + 1:
		var t := float(ri) / rings
		var prof := pow(1.0 - t, 0.85)
		var rr := radius * (0.12 + 0.88 * prof)
		var centre := base + Vector3(0, height * t, 0) + lean * (t * t)
		for si in sides:
			var a := TAU * float(si) / sides + twist * t
			var angular := 1.0 + 0.22 * sin(a * 3.0 + facet_phase) + 0.12 * sin(a * 5.0 + t * 7.0 + seed_i)
			var jag := 1.0 + 0.1 * _noise_c.get_noise_2d(float(si) * 9.0 + seed_i, t * 60.0)
			var rad := rr * angular * jag
			verts.append(centre + Vector3(cos(a) * rad, 0.0, sin(a) * rad))
	var tip := base + Vector3(0, height * 1.02, 0) + lean
	verts.append(tip)
	for ri in rings:
		for si in sides:
			var a := start + ri * sides + si
			var b := start + ri * sides + (si + 1) % sides
			var c := a + sides
			var d := b + sides
			idx.append_array(PackedInt32Array([a, b, c, b, d, c]))
	var tip_i := verts.size() - 1
	for si in sides:
		var a := start + rings * sides + si
		var b := start + rings * sides + (si + 1) % sides
		idx.append_array(PackedInt32Array([a, b, tip_i]))

func _add_rock(verts: PackedVector3Array, idx: PackedInt32Array, centre: Vector3, size: Vector3, seed_i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var NU := 24
	var NV := 14
	var start := verts.size()
	var yaw := rng.randf() * TAU
	var ph := rng.randf() * 100.0
	for iv in NV + 1:
		var pv := PI * float(iv) / NV
		for iu in NU:
			var pu := TAU * float(iu) / NU
			var dir := Vector3(sin(pv) * cos(pu), cos(pv), sin(pv) * sin(pu))
			var rough := 1.0 + 0.30 * _noise_c.get_noise_3d(dir.x * 40.0 + ph, dir.y * 40.0, dir.z * 40.0 + ph)
			var ang := 1.0 - 0.18 * absf(sin(pu * 2.0 + ph)) - 0.12 * absf(sin(pv * 3.0 + ph))
			var p := Vector3(dir.x * size.x, dir.y * size.y, dir.z * size.z) * rough * ang
			if p.y < -size.y * 0.35:
				p.y = -size.y * 0.35
			p = p.rotated(Vector3.UP, yaw)
			verts.append(centre + p)
	for iv in NV:
		for iu in NU:
			var a := start + iv * NU + iu
			var b := start + iv * NU + (iu + 1) % NU
			var c := a + NU
			var d := b + NU
			idx.append_array(PackedInt32Array([a, c, b, b, c, d]))

func _rim(node: Node3D, shift: Vector3, th_c: float, half: float, i: int, mat: ShaderMaterial) -> void:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4402 + i * 131
	# occasional large landmark spikes (a few sections have one or two, some none)
	var n_big := 0
	if i == 0:
		n_big = 4                      # the approved prototype section keeps its four landmarks
	elif rng.randf() < 0.55:
		n_big = 1 + (1 if rng.randf() < 0.25 else 0)
	var big_u := [-0.85, -0.2, 0.5, 0.9]
	var big_h := [92.0, 128.0, 78.0, 105.0]
	var big_r := [17.0, 22.0, 15.0, 19.0]
	for k in n_big:
		var u: float = big_u[k] if i == 0 else rng.randf_range(-0.8, 0.8)
		var hh: float = big_h[k] if i == 0 else rng.randf_range(70.0, 130.0)
		var rr: float = big_r[k] if i == 0 else rng.randf_range(14.0, 22.0)
		var th := th_c + half * u
		var p := _pt(th, 1707.0 + rng.randf_range(-4.0, 5.0))
		var inward := Vector3(-cos(th), 0.0, -sin(th))
		_add_column(verts, idx, Vector3(p.x, _h(p.x, p.y) - 8.0, p.y) - shift, hh * FT, rr * FT, inward * rng.randf_range(2.0, 9.0) * FT, 900 + i * 10 + k)
	# lower jagged ridge, notches and collapsed gaps along the whole section
	for k in 26:
		var u := float(k) / 25.0
		var th := th_c + lerpf(-half, half, u) + rng.randf_range(-0.006, 0.006)
		var p := _pt(th, 1706.0 + rng.randf_range(-6.0, 7.0))
		var hh := rng.randf_range(12.0, 44.0) * (0.35 if rng.randf() < 0.2 else 1.0)
		var inward := Vector3(-cos(th), 0.0, -sin(th))
		_add_column(verts, idx, Vector3(p.x, _h(p.x, p.y) - 5.0, p.y) - shift, hh * FT, rng.randf_range(4.5, 9.0) * FT, inward * rng.randf_range(0.0, 5.0) * FT, 1000 + i * 100 + k, 10, 20)
	var mi := _commit(node, "RimSpikes", verts, idx, mat, true)
	mi.visibility_range_end = 0.0

func _foot(node: Node3D, shift: Vector3, th_c: float, half: float, i: int, mat: ShaderMaterial) -> void:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5503 + i * 977
	var hulls: Array = []
	for k in 16:
		var th := th_c + lerpf(-half, half, rng.randf())
		var p := _pt(th, rng.randf_range(1392.0, 1446.0))
		var s := rng.randf_range(5.0, 21.0) * FT
		var size := Vector3(s * rng.randf_range(0.9, 1.5), s * rng.randf_range(0.5, 0.9), s * rng.randf_range(0.9, 1.4))
		var a := verts.size()
		_add_rock(verts, idx, Vector3(p.x, _h(p.x, p.y) + size.y * 0.15, p.y) - shift, size, 2000 + i * 100 + k)
		hulls.append(verts.slice(a, verts.size()))
	for k in 10:
		var th := th_c + lerpf(-half, half, rng.randf())
		var p := _pt(th, rng.randf_range(1395.0, 1440.0))
		var tilt := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * rng.randf_range(0.5, 3.0) * FT
		var a := verts.size()
		_add_column(verts, idx, Vector3(p.x, _h(p.x, p.y) - 0.5, p.y) - shift, rng.randf_range(6.0, 17.0) * FT, rng.randf_range(1.4, 3.2) * FT, tilt, 3000 + i * 100 + k, 10, 12)
		hulls.append(verts.slice(a, verts.size()))
	var mi := _commit(node, "FootDebris", verts, idx, mat, true)
	mi.visibility_range_end = 400.0      # small pieces are not drawn from across the crater
	var body := StaticBody3D.new()
	body.add_to_group("no_climb")
	for pts in hulls:
		var cs := CollisionShape3D.new()
		var shape := ConvexPolygonShape3D.new()
		shape.points = pts
		cs.shape = shape
		body.add_child(cs)
	mi.add_child(body)

func _commit(node: Node3D, piece_name: String, verts: PackedVector3Array, idx: PackedInt32Array, mat: ShaderMaterial, casts_shadow: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in verts:
		st.add_vertex(v)
	for ix in idx:
		st.add_index(ix)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = piece_name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	return mi

# Chooses and places the lit vein formations of one section (world-space capsules read by the shader).
func _set_formations(mat: ShaderMaterial, th_c: float, half: float, i: int, seed_i: int) -> void:
	var list: Array = []
	if i == 0:
		list = PROTO_FORMATIONS
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_i * 31 + i * 7919
		var us := [0.14, 0.34, 0.58, 0.82]
		var pocket_at := rng.randi_range(0, 3) if i % 4 == 2 else -1     # a widened pocket in about one section in four
		for k in 4:
			list.append([us[k] + rng.randf_range(-0.07, 0.07), rng.randf_range(0.2, 0.78), rng.randf_range(-0.55, 0.55), rng.randf_range(7.0, 12.0), rng.randf_range(1.4, 1.7) + (0.8 if k == pocket_at else 0.0), k == pocket_at])
	var fa := PackedVector4Array()
	var fb := PackedVector4Array()
	var mid_r := 0.5 * (r_foot + r_rim)
	for f in list:
		var th: float = th_c + lerpf(-half, half, float(f[0]))
		var r_ft: float = lerpf(r_foot, r_rim, float(f[1]))
		var p := _pt(th, r_ft)
		var h := _h(p.x, p.y)
		var n := _n(p.x, p.y)
		var centre := Vector3(p.x, h, p.y) + n * (_offset_ft(p.x / FT, h / FT, p.y / FT) * FT * 0.9 + 0.15)
		var tang := Vector3(-sin(th), 0.0, cos(th))
		var up_slope := n.cross(tang).normalized()
		if up_slope.y < 0.0:
			up_slope = -up_slope
		var ang: float = f[2]
		var dir := (tang * cos(ang) + up_slope * sin(ang)).normalized()
		var hl: float = float(f[3]) * 0.5
		var rad: float = f[4]
		fa.append(Vector4(centre.x - dir.x * hl, centre.y - dir.y * hl, centre.z - dir.z * hl, rad))
		fb.append(Vector4(centre.x + dir.x * hl, centre.y + dir.y * hl, centre.z + dir.z * hl, 1.0 if f[5] else 0.0))
	var count := fa.size()
	while fa.size() < 8:
		fa.append(Vector4.ZERO)
		fb.append(Vector4.ZERO)
	mat.set_shader_parameter("form_count", count)
	mat.set_shader_parameter("form_a", fa)
	mat.set_shader_parameter("form_b", fb)
