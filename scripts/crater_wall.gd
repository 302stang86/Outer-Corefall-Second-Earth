class_name CraterWall
extends Node3D
# Prototype crater wall: a skin of tarnished silver metal laid over a section of the west wall of the starting crater,
# plus rim spikes and boulders at the foot. The heightmap and the terrain mesh are not changed. The skin and
# every piece have their own collision in the "no_climb" group, so none of it can be climbed.
# Position data are feet (X east, Z south). Meters in the engine.

const FT := 0.3048
const CENTER_FT := Vector2(-1440.0, 300.0)   # middle of the prototype section (west wall)
const HALF_ARC := 0.12                       # radians each side of the centre bearing (about 350 ft at the foot)
const R_FOOT_FT := 1385.0
const R_RIM_FT := 1722.0

static var _mat: ShaderMaterial = null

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
	if _mat != null:
		_mat.set_shader_parameter("night_k", k)

var terrain: Terrain
var _noise_a := FastNoiseLite.new()
var _noise_b := FastNoiseLite.new()
var _noise_c := FastNoiseLite.new()

func build(t: Terrain) -> void:
	terrain = t
	_noise_a.seed = 7101
	_noise_a.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_a.frequency = 0.011
	_noise_b.seed = 7102
	_noise_b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_b.frequency = 0.0055
	_noise_c.seed = 7103
	_noise_c.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_c.frequency = 0.03
	_build_skin()
	_build_rim()
	_build_foot()
	_place_formations()

func _centre_angle() -> float:
	return atan2(CENTER_FT.y, CENTER_FT.x)

func _h(x_m: float, z_m: float) -> float:
	return terrain.height_at(x_m, z_m)

# Outward-facing surface normal of the terrain at a point (meters).
func _n(x_m: float, z_m: float) -> Vector3:
	var e := 1.5
	var dx := (_h(x_m + e, z_m) - _h(x_m - e, z_m)) / (2.0 * e)
	var dz := (_h(x_m, z_m + e) - _h(x_m, z_m - e)) / (2.0 * e)
	return Vector3(-dx, 1.0, -dz).normalized()

# Outward offset in feet at a surface point: broad plates, bump-outs, stepped ledges and deep vertical clefts.
func _offset_ft(arc_ft: float, h_ft: float) -> float:
	var q := Vector2(arc_ft, h_ft * 0.45)
	var plates := 5.0 + 5.5 * _noise_b.get_noise_2d(arc_ft, h_ft * 0.5)
	var bump := maxf(0.0, _noise_b.get_noise_2d(arc_ft + 900.0, h_ft * 0.3 + 300.0) - 0.15) * 40.0
	var strata := fposmod(h_ft / 41.0 + _noise_a.get_noise_2d(arc_ft, 50.0) * 0.4, 1.0)
	var ledge := 4.5 * smoothstep(0.0, 0.12, strata) * (1.0 - smoothstep(0.8, 1.0, strata))
	var fine := 1.4 * _noise_c.get_noise_2d(q.x, q.y)
	var cr := absf(_noise_a.get_noise_2d(arc_ft * 1.0, h_ft * 0.35))
	var cleft := (1.0 - smoothstep(0.0, 0.09, cr)) * 9.5
	return maxf(plates + bump + ledge + fine - cleft, 0.0)

func _build_skin() -> void:
	var th0 := _centre_angle()
	var NA := 100
	var NR := 130
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	verts.resize((NA + 1) * (NR + 1))
	var mid_r := 0.5 * (R_FOOT_FT + R_RIM_FT)
	for ir in NR + 1:
		var v := float(ir) / NR
		var r_ft := lerpf(R_FOOT_FT, R_RIM_FT, v)
		var edge_r := smoothstep(0.0, 0.05, v) * (1.0 - smoothstep(0.93, 1.0, v))
		for ia in NA + 1:
			var u := float(ia) / NA
			var th := th0 + lerpf(-HALF_ARC, HALF_ARC, u)
			var edge := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.90, 1.0, u)) * edge_r
			var x := cos(th) * r_ft * FT
			var z := sin(th) * r_ft * FT
			var h := _h(x, z)
			var n := _n(x, z)
			var arc_ft := (th - th0) * mid_r
			var off_m := 0.15 + edge * _offset_ft(arc_ft, h / FT) * FT
			verts[ir * (NA + 1) + ia] = Vector3(x, h, z) + n * off_m
	for ir in NR:
		for ia in NA:
			var a := ir * (NA + 1) + ia
			var b := a + 1
			var c := a + NA + 1
			var d := c + 1
			# facing outward toward the crater floor
			idx.append_array(PackedInt32Array([a, c, b, b, c, d]))
	_commit("Skin", verts, idx, false)

# Appends one noise-shaped piece (a tapered column or a rounded rock) to a shared vertex/index list.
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
	# tip cap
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
	var NU := 28
	var NV := 18
	var start := verts.size()
	var yaw := rng.randf() * TAU
	var ph := rng.randf() * 100.0
	for iv in NV + 1:
		var pv := PI * float(iv) / NV
		for iu in NU:
			var pu := TAU * float(iu) / NU
			var dir := Vector3(sin(pv) * cos(pu), cos(pv), sin(pv) * sin(pu))
			var rough := 1.0 + 0.30 * _noise_c.get_noise_3d(dir.x * 40.0 + ph, dir.y * 40.0, dir.z * 40.0 + ph)
			# angular slabs: flatten toward planes
			var ang := 1.0 - 0.18 * absf(sin(pu * 2.0 + ph)) - 0.12 * absf(sin(pv * 3.0 + ph))
			var p := Vector3(dir.x * size.x, dir.y * size.y, dir.z * size.z) * rough * ang
			if p.y < -size.y * 0.35:
				p.y = -size.y * 0.35        # flat underside, so it sits on the slope
			p = p.rotated(Vector3.UP, yaw)
			verts.append(centre + p)
	for iv in NV:
		for iu in NU:
			var a := start + iv * NU + iu
			var b := start + iv * NU + (iu + 1) % NU
			var c := a + NU
			var d := b + NU
			idx.append_array(PackedInt32Array([a, c, b, b, c, d]))

func _build_rim() -> void:
	var th0 := _centre_angle()
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4402
	# a few tall landmark spikes
	var spikes := [[-0.85, 92.0, 17.0], [-0.2, 128.0, 22.0], [0.5, 78.0, 15.0], [0.9, 105.0, 19.0]]
	var si := 0
	for sp in spikes:
		var th: float = th0 + HALF_ARC * float(sp[0])
		var r_ft := 1707.0 + rng.randf_range(-4.0, 5.0)
		var x := cos(th) * r_ft * FT
		var z := sin(th) * r_ft * FT
		var base := Vector3(x, _h(x, z) - 8.0, z)
		var inward := Vector3(-cos(th), 0.0, -sin(th))
		_add_column(verts, idx, base, float(sp[1]) * FT, float(sp[2]) * FT, inward * rng.randf_range(2.0, 9.0) * FT, 900 + si)
		si += 1
	# lower jagged ridge, notches and broken sections along the whole rim section
	for i in 30:
		var u := float(i) / 29.0
		var th := th0 + lerpf(-HALF_ARC * 1.05, HALF_ARC * 1.05, u) + rng.randf_range(-0.006, 0.006)
		var r_ft := 1706.0 + rng.randf_range(-6.0, 7.0)
		var x := cos(th) * r_ft * FT
		var z := sin(th) * r_ft * FT
		var hh := rng.randf_range(12.0, 44.0) * (0.35 if rng.randf() < 0.2 else 1.0)   # now and then a collapsed gap
		var inward := Vector3(-cos(th), 0.0, -sin(th))
		_add_column(verts, idx, Vector3(x, _h(x, z) - 5.0, z), hh * FT, rng.randf_range(4.5, 9.0) * FT, inward * rng.randf_range(0.0, 5.0) * FT, 1000 + i, 12, 24)
	_commit("RimSpikes", verts, idx, true)

func _build_foot() -> void:
	var th0 := _centre_angle()
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5503
	# boulders and slabs on the curved foot
	for i in 26:
		var u := rng.randf()
		var th := th0 + lerpf(-HALF_ARC * 0.95, HALF_ARC * 0.95, u)
		var r_ft := rng.randf_range(1392.0, 1446.0)
		var x := cos(th) * r_ft * FT
		var z := sin(th) * r_ft * FT
		var s := rng.randf_range(5.0, 21.0) * FT
		var size := Vector3(s * rng.randf_range(0.9, 1.5), s * rng.randf_range(0.5, 0.9), s * rng.randf_range(0.9, 1.4))
		_add_rock(verts, idx, Vector3(x, _h(x, z) + size.y * 0.15, z), size, 2000 + i)
	# pointed debris
	for i in 18:
		var th := th0 + lerpf(-HALF_ARC * 0.95, HALF_ARC * 0.95, rng.randf())
		var r_ft := rng.randf_range(1395.0, 1440.0)
		var x := cos(th) * r_ft * FT
		var z := sin(th) * r_ft * FT
		var tilt := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * rng.randf_range(0.5, 3.0) * FT
		_add_column(verts, idx, Vector3(x, _h(x, z) - 0.5, z), rng.randf_range(6.0, 17.0) * FT, rng.randf_range(1.4, 3.2) * FT, tilt, 3000 + i, 10, 14)
	_commit("FootDebris", verts, idx, true)

func _commit(piece_name: String, verts: PackedVector3Array, idx: PackedInt32Array, casts_shadow: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in verts:
		st.add_vertex(v)
	for i in idx:
		st.add_index(i)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, material())
	var mi := MeshInstance3D.new()
	mi.name = piece_name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body := StaticBody3D.new()
	body.add_to_group("no_climb")
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	mi.add_child(body)

# The few lit vein formations: [u across the section 0..1, v up the wall 0..1, angle (0 = level, + = up to the right), length m, radius m, pocket].
# Fixed positions, spread out at different heights; everything else on the wall stays dark.
const FORMATIONS := [
	[0.22, 0.30, 0.05, 11.0, 1.6, false],
	[0.72, 0.42, 0.55, 9.0, 1.5, false],
	[0.46, 0.57, -0.35, 12.0, 2.4, true],
	[0.16, 0.72, 0.20, 8.0, 1.4, false],
	[0.84, 0.22, -0.15, 7.0, 1.4, false],
]

func _place_formations() -> void:
	var th0 := _centre_angle()
	var fa := PackedVector4Array()
	var fb := PackedVector4Array()
	for f in FORMATIONS:
		var th: float = th0 + lerpf(-HALF_ARC, HALF_ARC, float(f[0]))
		var r_ft: float = lerpf(R_FOOT_FT, R_RIM_FT, float(f[1]))
		var x := cos(th) * r_ft * FT
		var z := sin(th) * r_ft * FT
		var h := _h(x, z)
		var n := _n(x, z)
		var mid_r := 0.5 * (R_FOOT_FT + R_RIM_FT)
		var arc_ft := (th - th0) * mid_r
		var centre := Vector3(x, h, z) + n * (_offset_ft(arc_ft, h / FT) * FT * 0.9 + 0.15)
		var tang := Vector3(-sin(th), 0.0, cos(th))
		var up_slope := n.cross(tang).normalized()
		if up_slope.y < 0.0:
			up_slope = -up_slope
		var ang: float = f[2]
		var dir := (tang * cos(ang) + up_slope * sin(ang)).normalized()
		var half: float = float(f[3]) * 0.5
		var rad: float = f[4]
		fa.append(Vector4(centre.x - dir.x * half, centre.y - dir.y * half, centre.z - dir.z * half, rad))
		fb.append(Vector4(centre.x + dir.x * half, centre.y + dir.y * half, centre.z + dir.z * half, 1.0 if f[5] else 0.0))
	var count := fa.size()
	while fa.size() < 8:
		fa.append(Vector4.ZERO)
		fb.append(Vector4.ZERO)
	var m := material()
	m.set_shader_parameter("form_count", count)
	m.set_shader_parameter("form_a", fa)
	m.set_shader_parameter("form_b", fb)
