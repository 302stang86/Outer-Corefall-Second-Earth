class_name ShuttleInterior
extends RefCounted
# Detailed cabin and cockpit for the opening scene, modeled on Mitchell's reference pictures.
# Coordinates: x across (walls at +-1.6), y up (0 to 2.4), z along the ship. The passenger cabin runs from the
# cockpit door at z -3.75 to the rear wall at z 4.05; the cockpit lies behind the door (z -3.8 to -8.4).
# build() fills `st` and returns { "lights": [...], "glow": [...] } so the scene can pulse them in the alarm.

const HALF_W := 1.6
const SEAT_Y := 0.46
const Z_MIN := -8.4
const Z_MAX := 4.05
const BULKHEAD_Z := -3.75
const PORT_Z := [-2.6, -1.0, 0.6, 2.2]
const PORT_Y := 1.85
const PORT_R := 0.26
const PILOT_X := 0.6
const PILOT_Z := -6.6
const LEFT_Z := [-1.8, 1.3, 2.4]            # Lena, the MC, Dario
const RIGHT_Z := [-1.8, -0.5, 0.6, 1.7, 2.8]   # Mae, Hale, Park, two empty seats

static var _crashed := false      # true while building the wrecked copy used at the crash site
static var new_look := false      # true only while the Test World "play the opening" preview runs (ChatGPT's Batch A textures)
static var _swaps: Array = []     # [material, crash texture] pairs: the opening swaps them when the cabin is wrecked
static var _noise_n: NoiseTexture2D
static var _noise_r: NoiseTexture2D

static func _tex() -> void:
	if _noise_n != null:
		return
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.035
	_noise_n = NoiseTexture2D.new()
	_noise_n.noise = fn
	_noise_n.width = 256
	_noise_n.height = 256
	_noise_n.seamless = true
	_noise_n.as_normal_map = true
	_noise_n.bump_strength = 3.0
	var fr := FastNoiseLite.new()
	fr.noise_type = FastNoiseLite.TYPE_CELLULAR
	fr.frequency = 0.05
	_noise_r = NoiseTexture2D.new()
	_noise_r.noise = fr
	_noise_r.width = 256
	_noise_r.height = 256
	_noise_r.seamless = true

static func mat(color: Color, rough: float = 0.7, metal: float = 0.0, glow: float = 0.0, bumpy: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if _crashed:
		color = Color(color.r * 0.55, color.g * 0.53, color.b * 0.52, color.a)
		rough = min(rough + 0.15, 1.0)
		glow *= 0.1
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	if bumpy:
		_tex()
		m.normal_enabled = true
		m.normal_texture = _noise_n
		m.normal_scale = 0.6
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(2.0, 2.0, 2.0)
	return m

static func box(parent: Node3D, pos: Vector3, size: Vector3, m: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func cyl(parent: Node3D, pos: Vector3, radius: float, length: float, m: Material, axis: String = "y") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = 14
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	if axis == "x":
		mi.rotation_degrees = Vector3(0, 0, 90)
	elif axis == "z":
		mi.rotation_degrees = Vector3(90, 0, 0)
	parent.add_child(mi)
	return mi

static func crash_tex(name: String) -> Texture2D:
	var p := "res://assets/textures/shuttle/oc_shuttle_%s_crash_v1.png" % name
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

# Swaps every wrecked-state texture in after the crash (preview only; the lists stay empty otherwise).
static func apply_crash_look(out: Dictionary) -> void:
	for s in out.get("swaps", []):
		s[0].albedo_texture = s[1]

static func tex(name: String) -> Texture2D:
	if new_look:
		var np := "res://assets/textures/shuttle/oc_shuttle_%s_v1.png" % name
		if ResourceLoader.exists(np):
			return load(np) as Texture2D
	var p := "res://assets/textures/shuttle/%s.png" % name
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

# Material with a photo texture tiled in world space (works on any box size).
static func tmat(name: String, tint: Color, tile: float, rough: float = 0.7, metal: float = 0.4) -> StandardMaterial3D:
	var m := mat(tint, rough, metal, 0.0, true)
	var t := tex(name)
	if t != null:
		m.albedo_texture = t
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if new_look and crash_tex(name) != null:
			_swaps.append([m, crash_tex(name)])
	m.uv1_scale = Vector3(tile, tile, tile)
	return m

# Material that shows the whole picture on each face of a box (doors, screens).
static func pmat(name: String, tint: Color, glow: float = 0.0, rough: float = 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if _crashed:
		tint = Color(tint.r * 0.5, tint.g * 0.5, tint.b * 0.5, tint.a)
		glow *= 0.08
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = 0.3
	var t := tex(name)
	if t != null:
		m.albedo_texture = t
		if new_look and crash_tex(name) != null:
			_swaps.append([m, crash_tex(name)])
		if glow > 0.0:
			m.emission_enabled = true
			m.emission_texture = t
			m.emission = Color.WHITE
			m.emission_energy_multiplier = glow
	elif glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(0.2, 0.7, 1.0)
		m.emission_energy_multiplier = glow
	return m

static func label(parent: Node3D, text: String, pos: Vector3, color: Color, size: float = 0.06, rot_y: float = 0.0, glow: bool = true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.rotation.y = rot_y
	l.modulate = color
	l.font_size = 64
	l.pixel_size = size / 64.0
	l.double_sided = false
	if glow:
		l.shaded = false
	parent.add_child(l)
	return l

# ------------------------------------------------------------------------------------------------ build
static func build(st: Node3D, crashed: bool = false) -> Dictionary:
	_crashed = crashed
	_swaps = []
	var out := {"lights": [], "glow": [], "swaps": _swaps}
	var wall := tmat("wall", Color(1.0, 0.98, 0.95), 0.8, 0.55, 0.45)
	var wall_d := tmat("wall", Color(0.62, 0.61, 0.6), 0.8, 0.6, 0.5)
	var steel := mat(Color(0.2, 0.22, 0.26), 0.45, 0.8, 0.0, true)
	var dark := mat(Color(0.06, 0.07, 0.09), 0.6, 0.6, 0.0, true)
	var chrome := mat(Color(0.62, 0.64, 0.68), 0.28, 1.0)
	var rubber := mat(Color(0.04, 0.04, 0.05), 0.9)
	var len := Z_MAX - Z_MIN
	var cz := (Z_MAX + Z_MIN) * 0.5

	# ----- shell
	box(st, Vector3(0, -0.05, cz), Vector3(3.2, 0.1, len), tmat("wall", Color(0.5, 0.52, 0.58), 0.9, 0.5, 0.6))
	box(st, Vector3(0, 2.45, cz), Vector3(3.2, 0.1, len), wall_d)
	box(st, Vector3(0, 1.2, Z_MAX + 0.05), Vector3(3.2, 2.4, 0.1), wall)
	box(st, Vector3(0, 1.2, Z_MIN - 0.05), Vector3(3.2, 2.4, 0.1), wall_d)
	_wall_with_portholes(st, -1, wall)
	_wall_with_portholes(st, 1, wall)
	# cockpit door in the bulkhead
	_bulkhead(st, wall, wall_d, steel, dark)

	# ----- floor: aisle grating, orange guide dots by the seats
	var grate := tmat("grate", Color(1.15, 1.2, 1.3), 1.0, 0.45, 0.8)
	for i in range(8):
		var gp := box(st, Vector3(0, 0.004, -3.1 + i * 0.95), Vector3(0.9, 0.008, 0.95), grate)
	for sz in LEFT_Z:
		_floor_strip(st, -1, sz, out)
	for sz in RIGHT_Z:
		_floor_strip(st, 1, sz, out)
	for sx in [-1.0, 1.0]:
		box(st, Vector3(sx * 0.5, 0.006, 0.2), Vector3(0.05, 0.01, 7.4), steel)

	# ----- wall ribs, bolts, panel seams, conduits
	for z in [-3.4, -1.8, -0.2, 1.4, 3.0, 3.9]:   # halfway between the round windows (PORT_Z)
		for sx in [-1.0, 1.0]:
			box(st, Vector3(sx * 1.55, 1.2, z), Vector3(0.12, 2.4, 0.12), steel)
			box(st, Vector3(sx * 1.2, 2.37, z), Vector3(0.9, 0.12, 0.12), steel, Vector3(0, 0, -sx * 18.0))
	for sx in [-1.0, 1.0]:
		cyl(st, Vector3(sx * 1.45, 2.3, cz + 2.0), 0.04, 7.6, mat(Color(0.5, 0.5, 0.52), 0.4, 0.9), "z")
		cyl(st, Vector3(sx * 1.35, 2.34, cz + 2.0), 0.025, 7.6, mat(Color(0.8, 0.2, 0.1), 0.6), "z")
		cyl(st, Vector3(sx * 1.52, 0.35, cz + 2.0), 0.035, 7.6, mat(Color(0.1, 0.1, 0.12), 0.8), "z")
	# lower wall panels with raised edges, so the walls are not flat
	for sx in [-1.0, 1.0]:
		for z in [-3.2, -2.0, -0.8, 0.4, 1.6, 2.8]:
			if _crashed and sx < 0.0 and z + 0.6 > -0.95 and z + 0.6 < 0.65:
				continue      # torn away with the hull
			box(st, Vector3(sx * 1.57, 0.55, z + 0.6), Vector3(0.05, 0.8, 1.0), wall_d)
			box(st, Vector3(sx * 1.55, 0.97, z + 0.6), Vector3(0.09, 0.04, 1.04), steel)
	# ceiling: light strips and vents
	for z in [-2.6, 0.0, 2.6]:
		var lm2 := mat(Color(0.95, 0.97, 1.0), 0.4, 0.0, 2.2)
		box(st, Vector3(0, 2.39, z), Vector3(0.28, 0.02, 1.7), lm2)
		out["glow"].append(lm2)
	for z in [-1.3, 1.3, 3.4, -3.0]:
		for k in range(5):
			box(st, Vector3(0, 2.395, z + k * 0.06), Vector3(0.5, 0.012, 0.025), dark)
	for z in [-3.0, -1.4, 0.2, 1.8, 3.4]:
		box(st, Vector3(0, 2.41, z), Vector3(2.4, 0.06, 0.1), steel)

	# ----- benches
	for sz in LEFT_Z:
		_bench_seat(st, -1, sz, steel, chrome, rubber)
	for sz in RIGHT_Z:
		_bench_seat(st, 1, sz, steel, chrome, rubber)

	# ----- exit door on the right wall near the rear, rear cargo
	var exit_d := box(st, Vector3(1.55, 1.0, 3.62), Vector3(0.06, 1.9, 0.8), pmat("door_exit", Color(1.1, 1.1, 1.15)))
	box(st, Vector3(1.53, 1.0, 3.62), Vector3(0.04, 1.96, 0.9), steel)
	label(st, "EXIT", Vector3(1.495, 2.12, 3.62), Color(1.0, 0.5, 0.1), 0.12, -PI * 0.5)
	_cargo(st, out)

	# ----- cockpit
	_cockpit(st, out, wall, wall_d, steel, dark, chrome, rubber)

	# ----- lights (the crash site adds its own dim emergency lights)
	if _crashed:
		_crashed = false
		return out
	for z in [-2.4, 0.2, 2.8]:
		var sp := SpotLight3D.new()
		sp.position = Vector3(0, 2.3, z)
		sp.rotation_degrees = Vector3(-90, 0, 0)
		sp.spot_range = 4.5
		sp.spot_angle = 75.0
		sp.light_energy = 1.2 if new_look else 2.2      # preview: darker cabin
		sp.shadow_enabled = true
		sp.light_color = Color(1.0, 0.95, 0.88)
		st.add_child(sp)
		out["lights"].append(sp)
	for z in [-1.4, 1.4]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 1.8, z)
		l.omni_range = 5.0
		l.light_energy = 0.28 if new_look else 0.45
		l.light_color = Color(1.0, 0.94, 0.86)
		st.add_child(l)
		out["lights"].append(l)
	_dust(st)
	return out

static func _floor_strip(st: Node3D, side: int, z: float, out: Dictionary) -> void:
	var lm := mat(Color(1.0, 0.55, 0.1), 0.5, 0.0, 3.0)
	box(st, Vector3(side * 0.62, 0.012, z), Vector3(0.04, 0.012, 0.34), lm)
	out["glow"].append(lm)

static func _wall_with_portholes(st: Node3D, side: int, wall_m: Material) -> void:
	var len := Z_MAX - Z_MIN
	var comb := CSGCombiner3D.new()
	comb.use_collision = false
	comb.position = Vector3(side * 1.65, 1.2, (Z_MAX + Z_MIN) * 0.5)
	st.add_child(comb)
	var slab := CSGBox3D.new()
	slab.size = Vector3(0.1, 2.4, len)
	slab.material = wall_m
	comb.add_child(slab)
	for pz in PORT_Z:
		var hole := CSGCylinder3D.new()
		hole.operation = CSGShape3D.OPERATION_SUBTRACTION
		hole.radius = PORT_R
		hole.height = 0.4
		hole.sides = 28
		hole.rotation_degrees = Vector3(0, 0, 90)
		hole.position = Vector3(0, PORT_Y - 1.2, pz - (Z_MAX + Z_MIN) * 0.5)
		comb.add_child(hole)
	if _crashed and side < 0:
		var breach := CSGBox3D.new()
		breach.operation = CSGShape3D.OPERATION_SUBTRACTION
		breach.size = Vector3(0.5, 2.1, 1.7)
		breach.position = Vector3(0, 1.05 - 1.2, -0.15 - (Z_MAX + Z_MIN) * 0.5)
		comb.add_child(breach)
	# heavy ring frames and bolts
	var ring_m := mat(Color(0.3, 0.32, 0.36), 0.35, 0.9, 0.0, true)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.75, 0.95, 0.07)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.3
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for pz in PORT_Z:
		for r in [[PORT_R + 0.03, PORT_R + 0.11, 0.0], [PORT_R + 0.11, PORT_R + 0.17, 0.02]]:
			var t := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = r[0]
			tm.outer_radius = r[1]
			tm.rings = 32
			tm.ring_segments = 10
			t.mesh = tm
			t.material_override = ring_m
			t.rotation_degrees = Vector3(0, 0, 90)
			t.position = Vector3(side * (1.6 - 0.03 - r[2]), PORT_Y, pz)
			st.add_child(t)
		for k in range(12):
			var an := k * TAU / 12.0
			cyl(st, Vector3(side * 1.53, PORT_Y + sin(an) * (PORT_R + 0.14), pz + cos(an) * (PORT_R + 0.14)), 0.014, 0.03, chrome_m(), "x")
		var gl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = PORT_R
		cm.bottom_radius = PORT_R
		cm.height = 0.01
		gl.mesh = cm
		gl.material_override = glass
		gl.rotation_degrees = Vector3(0, 0, 90)
		gl.position = Vector3(side * 1.59, PORT_Y, pz)
		st.add_child(gl)

static func chrome_m() -> StandardMaterial3D:
	return mat(Color(0.62, 0.64, 0.68), 0.28, 1.0)

static func _bulkhead(st: Node3D, wall: Material, wall_d: Material, steel: Material, dark: Material) -> void:
	var z := BULKHEAD_Z
	box(st, Vector3(-1.05, 1.2, z), Vector3(1.1, 2.4, 0.12), wall)
	box(st, Vector3(1.05, 1.2, z), Vector3(1.1, 2.4, 0.12), wall)
	box(st, Vector3(0, 2.2, z), Vector3(1.0, 0.4, 0.12), wall)
	# door frame and door
	box(st, Vector3(-0.53, 1.0, z + 0.07), Vector3(0.1, 2.0, 0.08), steel)
	box(st, Vector3(0.53, 1.0, z + 0.07), Vector3(0.1, 2.0, 0.08), steel)
	box(st, Vector3(0, 2.03, z + 0.07), Vector3(1.16, 0.1, 0.08), steel)
	box(st, Vector3(0, 1.0, z + 0.02), Vector3(0.96, 1.96, 0.06), pmat("door_cockpit", Color(1.1, 1.1, 1.2)))
	label(st, "COCKPIT ACCESS", Vector3(0, 2.2, z + 0.075), Color(0.8, 0.85, 0.95), 0.1, 0.0)
	# small status panel by the door
	var sm := mat(Color(1.0, 0.5, 0.1), 0.5, 0.0, 2.0)
	box(st, Vector3(0.7, 1.2, z + 0.07), Vector3(0.1, 0.18, 0.03), sm)

static func _cargo(st: Node3D, out: Dictionary) -> void:
	var bag_m := mat(Color(0.11, 0.12, 0.08), 0.95, 0.0, 0.0, true)
	if new_look:
		bag_m = pmat("bag", Color(1, 1, 1), 0.0, 0.95)
	var strap := mat(Color(0.12, 0.12, 0.1), 0.9)
	# rear left stack of backpacks and duffels, rear right smaller stack
	var specs := [
		[Vector3(-1.1, 0.27, 3.55), Vector3(0.55, 0.55, 0.7), 12.0],
		[Vector3(-0.55, 0.22, 3.7), Vector3(0.6, 0.44, 0.5), -8.0],
		[Vector3(-1.1, 0.72, 3.55), Vector3(0.5, 0.36, 0.6), 5.0],
		[Vector3(0.75, 0.22, 3.6), Vector3(0.6, 0.44, 0.55), 10.0],
		[Vector3(0.45, 0.2, 3.1), Vector3(0.5, 0.4, 0.4), -14.0],
	]
	for sp in specs:
		var b := box(st, sp[0], sp[1], bag_m, Vector3(0, sp[2], 0))
		box(b, Vector3(0, 0, 0), sp[1] * Vector3(1.02, 0.12, 1.02), strap)
		box(b, Vector3(0, sp[1].y * 0.15, sp[1].z * 0.5 + 0.02), Vector3(sp[1].x * 0.7, sp[1].y * 0.5, 0.06), bag_m)
		box(b, Vector3(sp[1].x * 0.25, 0.0, 0.0), Vector3(0.04, sp[1].y * 1.02, sp[1].z * 1.02), strap)
	# the black tactical case on a low pallet in the middle of the rear
	var c := Node3D.new()
	c.position = Vector3(0.0, 0.0, 3.55)
	st.add_child(c)
	var black := mat(Color(0.025, 0.027, 0.03), 0.5, 0.1, 0.0, true)
	var grey := mat(Color(0.09, 0.095, 0.1), 0.45, 0.2)
	var metal := mat(Color(0.35, 0.36, 0.38), 0.35, 0.9)
	box(c, Vector3(0, 0.03, 0), Vector3(1.3, 0.06, 0.6), mat(Color(0.1, 0.1, 0.11), 0.7, 0.5, 0.0, true))
	box(c, Vector3(0, 0.15, 0), Vector3(1.1, 0.16, 0.4), black)
	box(c, Vector3(0, 0.26, 0), Vector3(1.06, 0.07, 0.38), black)
	box(c, Vector3(0, 0.222, 0), Vector3(1.11, 0.012, 0.41), mat(Color(0, 0, 0), 0.8))
	for i in range(-2, 3):
		box(c, Vector3(i * 0.19, 0.3, 0), Vector3(0.05, 0.014, 0.34), grey)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(c, Vector3(sx * 0.545, 0.16, sz * 0.195), Vector3(0.05, 0.2, 0.05), grey)
	for lx in [-0.34, 0.0, 0.34]:
		for sz in [-1.0, 1.0]:
			box(c, Vector3(lx, 0.22, sz * 0.205), Vector3(0.07, 0.08, 0.018), metal)
			box(c, Vector3(lx, 0.22, sz * 0.216), Vector3(0.05, 0.03, 0.008), grey)
	box(c, Vector3(-0.2, 0.32, 0), Vector3(0.016, 0.03, 0.2), grey)
	box(c, Vector3(0.2, 0.32, 0), Vector3(0.016, 0.03, 0.2), grey)
	box(c, Vector3(0.0, 0.335, 0), Vector3(0.42, 0.018, 0.04), black)
	cyl(c, Vector3(0.43, 0.3, 0.12), 0.02, 0.02, metal)
	box(c, Vector3(0.34, 0.298, -0.1), Vector3(0.2, 0.004, 0.1), mat(Color(0.85, 0.7, 0.08), 0.6))
	box(c, Vector3(0.34, 0.301, -0.1), Vector3(0.17, 0.003, 0.012), mat(Color(0.02, 0.02, 0.02), 0.7))
	for sx in [-0.3, 0.3]:
		box(c, Vector3(sx, 0.225, 0), Vector3(0.05, 0.2, 0.42), mat(Color(0.75, 0.35, 0.08), 0.85))

static func _bench_seat(st: Node3D, side: int, z: float, steel: Material, chrome: Material, rubber: Material) -> void:
	# side = -1 for the left wall (seat faces +x), +1 for the right wall (faces -x). Tall padded seats like the reference.
	var leather := mat(Color(0.07, 0.09, 0.16), 0.55, 0.05, 0.0, true)
	var leather_d := mat(Color(0.05, 0.065, 0.12), 0.6, 0.05, 0.0, true)
	var strap := mat(Color(0.75, 0.35, 0.08), 0.85)
	var back_x := side * 1.52
	var pan_x := side * 1.27
	# chunky frame: two side plates, cross bars, floor feet
	for fz in [-0.27, 0.27]:
		box(st, Vector3(pan_x, 0.24, z + fz), Vector3(0.5, 0.38, 0.05), steel)
		box(st, Vector3(pan_x - side * 0.1, 0.07, z + fz), Vector3(0.62, 0.05, 0.1), steel)
		box(st, Vector3(pan_x, 0.46, z + fz * 1.04), Vector3(0.52, 0.06, 0.06), steel)
	cyl(st, Vector3(pan_x - side * 0.2, 0.32, z), 0.02, 0.58, chrome, "z")
	cyl(st, Vector3(pan_x + side * 0.15, 0.2, z), 0.02, 0.58, chrome, "z")
	# seat pan with a raised front lip
	var pan := box(st, Vector3(pan_x, SEAT_Y - 0.03, z), Vector3(0.5, 0.09, 0.46), leather)
	box(pan, Vector3(0, 0.05, 0), Vector3(0.44, 0.03, 0.4), leather_d)
	box(pan, Vector3(-side * 0.0 + (-side) * -0.23, 0.02, 0), Vector3(0.05, 0.08, 0.46), leather)
	# backrest with side bolsters, stitched panels and a thick headrest
	var back_m: Material = leather
	if new_look:
		back_m = pmat("seat", Color(1, 1, 1), 0.0, 0.7)
	var br := box(st, Vector3(back_x - side * 0.02, 0.9, z), Vector3(0.1, 0.84, 0.48), back_m, Vector3(0, 0, side * -4.0))
	for pz in [-0.13, 0.0, 0.13]:
		box(br, Vector3(side * 0.0 + (-side) * 0.055, 0.02, pz), Vector3(0.012, 0.66, 0.1), leather_d)
	box(br, Vector3(-side * 0.0, 0.0, -0.25), Vector3(0.14, 0.8, 0.05), steel)
	box(br, Vector3(-side * 0.0, 0.0, 0.25), Vector3(0.14, 0.8, 0.05), steel)
	var hr := box(st, Vector3(back_x - side * 0.05, 1.42, z), Vector3(0.14, 0.3, 0.38), leather, Vector3(0, 0, side * -4.0))
	box(hr, Vector3(0, 0, 0), Vector3(0.15, 0.1, 0.4), leather_d)
	# armrests with steel mounts
	for az in [-0.29, 0.29]:
		box(st, Vector3(pan_x, 0.7, z + az), Vector3(0.36, 0.05, 0.07), steel)
		box(st, Vector3(pan_x, 0.71, z + az), Vector3(0.3, 0.03, 0.05), leather)
		box(st, Vector3(pan_x - side * 0.15, 0.58, z + az), Vector3(0.04, 0.24, 0.06), steel)
	# four-point harness: belts over each shoulder, a buckle at the middle, straps hanging at the sides
	var bx := back_x - side * 0.075
	for hz in [-0.12, 0.12]:
		box(st, Vector3(bx, 1.08, z + hz), Vector3(0.012, 0.6, 0.05), strap)
	box(st, Vector3(pan_x - side * 0.05, 0.56, z), Vector3(0.05, 0.05, 0.09), chrome)
	box(st, Vector3(pan_x - side * 0.2, 0.52, z - 0.15), Vector3(0.2, 0.012, 0.045), strap)
	box(st, Vector3(pan_x - side * 0.2, 0.52, z + 0.15), Vector3(0.2, 0.012, 0.045), strap)

static func _cockpit(st: Node3D, out: Dictionary, wall: Material, wall_d: Material, steel: Material, dark: Material, chrome: Material, rubber: Material) -> void:
	var leather := mat(Color(0.07, 0.09, 0.16), 0.55, 0.05, 0.0, true)
	var cz0 := Z_MIN
	# windshield: a starfield and the planet behind a heavy frame (no glass pane, so cameras never hit one)
	var sky: StandardMaterial3D = mat(Color(0.015, 0.02, 0.03), 0.15, 0.4) if _crashed else pmat("star_porthole", Color(0.5, 0.5, 0.5), 0.9, 0.9)
	box(st, Vector3(0, 1.5, cz0 + 0.03), Vector3(3.0, 0.9, 0.01), sky)
	box(st, Vector3(0, 1.95, cz0 + 0.12), Vector3(3.0, 0.14, 0.1), steel)
	box(st, Vector3(0, 1.05, cz0 + 0.12), Vector3(3.0, 0.1, 0.1), steel)
	for sx in [-1.5, -0.75, 0.75, 1.5]:
		box(st, Vector3(sx, 1.5, cz0 + 0.14), Vector3(0.1, 1.0, 0.1), steel)
	# console: three big screens and a bank of switches, with two joysticks
	box(st, Vector3(0, 0.55, cz0 + 0.75), Vector3(2.6, 0.95, 0.7), dark)
	box(st, Vector3(0, 1.06, cz0 + 0.8), Vector3(2.6, 0.06, 0.5), steel, Vector3(-16, 0, 0))
	var screens := [["screen_left", -0.85, 0.7], ["screen_radar", 0.0, 0.9], ["screen_right", 0.85, 0.7]]
	for sc in screens:
		var sm := pmat(sc[0], Color(0.25, 0.25, 0.25), 0.55, 0.3)
		box(st, Vector3(sc[1], 1.19, cz0 + 0.74), Vector3(sc[2], sc[2] * 0.55, 0.03), sm, Vector3(-16, 0, 0))
		out["glow"].append(sm)
	for tp in [["screen_top1", -0.6], ["screen_top2", 0.6]]:
		var tm := pmat(tp[0], Color(0.25, 0.25, 0.25), 0.55, 0.3)
		box(st, Vector3(tp[1], 2.12, cz0 + 0.5), Vector3(0.75, 0.42, 0.03), tm, Vector3(-25, 0, 0))
		out["glow"].append(tm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in range(60):
		var lc := Color(0.2, 0.9, 0.4)
		var r := rng.randf()
		if r < 0.3:
			lc = Color(1.0, 0.55, 0.1)
		elif r < 0.45:
			lc = Color(0.9, 0.2, 0.2)
		elif r < 0.75:
			lc = Color(0.3, 0.7, 1.0)
		box(st, Vector3(-1.15 + (i % 20) * 0.118, 1.02 - floori(i / 20.0) * 0.06, cz0 + 1.0 + floori(i / 20.0) * 0.03), Vector3(0.035, 0.02, 0.035), mat(lc, 0.4, 0.0, 1.6))
	for jx in [-0.5, 0.5]:
		cyl(st, Vector3(jx, 0.95, cz0 + 1.25), 0.025, 0.35, chrome, "y")
		box(st, Vector3(jx, 1.15, cz0 + 1.25), Vector3(0.07, 0.1, 0.09), rubber)
	# overhead panel
	box(st, Vector3(0, 2.3, cz0 + 0.9), Vector3(2.0, 0.14, 0.6), dark, Vector3(12, 0, 0))
	for i in range(22):
		box(st, Vector3(-1.0 + i * 0.094, 2.24, cz0 + 1.13), Vector3(0.03, 0.03, 0.03), mat(Color(0.3, 0.9, 0.9) if i % 3 else Color(1, 0.6, 0.15), 0.4, 0.0, 1.4))
	# round porthole on the left wall showing stars
	var star := pmat("star_porthole", Color(1, 1, 1), 1.0, 0.4)
	var sd := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.42
	cm.height = 0.02
	sd.mesh = cm
	sd.material_override = star
	sd.rotation_degrees = Vector3(0, 0, 90)
	sd.position = Vector3(-1.58, 1.35, cz0 + 2.0)
	st.add_child(sd)
	var rm := MeshInstance3D.new()
	var tmesh := TorusMesh.new()
	tmesh.inner_radius = 0.42
	tmesh.outer_radius = 0.54
	rm.mesh = tmesh
	rm.material_override = steel
	rm.rotation_degrees = Vector3(0, 0, 90)
	rm.position = Vector3(-1.56, 1.35, cz0 + 2.0)
	st.add_child(rm)
	# two flight seats: a thin gunmetal shell at the back, slim padded cushions in front (pilot right, co-pilot left)
	var shell := mat(Color(0.16, 0.17, 0.2), 0.4, 0.85, 0.0, true)
	var pad := mat(Color(0.07, 0.1, 0.2), 0.55, 0.05, 0.0, true)
	var pad2 := mat(Color(0.05, 0.07, 0.15), 0.6, 0.05, 0.0, true)
	for sx in [-PILOT_X, PILOT_X]:
		var sb := PILOT_Z + 0.26
		box(st, Vector3(sx, 0.045, PILOT_Z), Vector3(0.5, 0.05, 0.5), shell)                    # floor plate
		cyl(st, Vector3(sx, 0.22, PILOT_Z + 0.02), 0.035, 0.38, shell, "y")                    # post
		box(st, Vector3(sx, 0.4, PILOT_Z), Vector3(0.46, 0.03, 0.46), shell)                    # seat pan
		box(st, Vector3(sx, 0.435, PILOT_Z - 0.01), Vector3(0.42, 0.06, 0.4), pad)              # seat cushion
		box(st, Vector3(sx, 0.9, sb + 0.02), Vector3(0.46, 1.0, 0.03), shell, Vector3(-6, 0, 0))   # back shell
		for ex in [-0.24, 0.24]:
			box(st, Vector3(sx + ex, 0.9, sb), Vector3(0.03, 1.0, 0.1), shell, Vector3(-6, 0, 0))   # side rails
		box(st, Vector3(sx, 0.78, sb - 0.04), Vector3(0.38, 0.6, 0.06), pad, Vector3(-6, 0, 0))     # back cushion
		box(st, Vector3(sx, 1.2, sb - 0.045), Vector3(0.3, 0.2, 0.06), pad2, Vector3(-6, 0, 0))     # lumbar / upper pad
		box(st, Vector3(sx, 1.46, sb - 0.03), Vector3(0.24, 0.2, 0.07), pad, Vector3(-6, 0, 0))      # headrest pad
		box(st, Vector3(sx, 1.38, sb + 0.02), Vector3(0.12, 0.05, 0.05), shell)                   # headrest bracket
		for ax in [-0.27, 0.27]:
			box(st, Vector3(sx + ax, 0.62, PILOT_Z - 0.04), Vector3(0.05, 0.03, 0.34), shell)      # armrest
			box(st, Vector3(sx + ax, 0.52, PILOT_Z + 0.1), Vector3(0.03, 0.2, 0.03), shell)
	# round floor hatch and orange strips
	cyl(st, Vector3(0, 0.005, cz0 + 2.2), 0.55, 0.01, tmat("grate", Color(1.1, 1.15, 1.25), 0.8, 0.45, 0.8), "y")
	for sx in [-1.2, 1.2]:
		var lm := mat(Color(1.0, 0.55, 0.1), 0.5, 0.0, 3.0)
		box(st, Vector3(sx, 0.012, cz0 + 1.9), Vector3(0.05, 0.012, 1.0), lm)
		out["glow"].append(lm)
	# blue glow from the screens
	var cg := OmniLight3D.new()
	cg.position = Vector3(0, 1.5, cz0 + 1.5)
	cg.omni_range = 4.5
	cg.light_energy = 0.5
	cg.light_color = Color(0.45, 0.7, 1.0)
	st.add_child(cg)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 2.0, cz0 + 3.2)
	fill.omni_range = 5.0
	fill.light_energy = 0.5 if new_look else 0.8
	fill.light_color = Color(1.0, 0.95, 0.88)
	fill.shadow_enabled = true
	st.add_child(fill)

static func _dust(st: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.position = Vector3(0, 1.2, 0.0)
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.4, 1.1, 3.6)
	p.direction = Vector3(0, 0.2, -1)
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.01
	p.initial_velocity_max = 0.05
	var qm := QuadMesh.new()
	qm.size = Vector2(0.006, 0.006)
	if new_look:
		qm.size = Vector2(0.02, 0.02)      # Batch C: dust motes .02 to .06 m
	p.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 1, 0.5)
	if new_look:
		m.albedo_color = Color("A89B82", 0.5)
		# round soft motes instead of hard squares
		var gt := GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		gt.width = 32
		gt.height = 32
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		gt.gradient = gr
		m.albedo_texture = gt
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	p.material_override = m
	st.add_child(p)

# Sparks that rain from the ceiling during the crash. Returns the emitter so the scene can start it.
static func crash_sparks(st: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = Vector3(0, 2.3, -0.5)
	p.amount = 140
	p.lifetime = 1.1
	p.one_shot = false
	p.emitting = false
	p.explosiveness = 0.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.2, 0.05, 2.6)
	p.direction = Vector3(0, -1, 0)
	p.spread = 35.0
	p.gravity = Vector3(0, -6.0, 0)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.02, 0.02)
	p.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.7, 0.25)
	if new_look:
		# Batch C: warm body #C77B3C fading from a #FFF1D6 core
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		var sg := Gradient.new()
		sg.set_color(0, Color("FFF1D6"))
		sg.set_color(1, Color("C77B3C"))
		p.color_ramp = sg
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	p.material_override = m
	st.add_child(p)
	return p

# ------------------------------------------------------------------ fire (preview look only)
# Soft glowing flames with their own dark smoke and a flickering light, started at the crash. Returns a hidden group; the scene
# calls start_fires() on it. Four small fires, soft sprites only, about 220 particles in all.
const FIRE_SPOTS := [Vector3(-1.2, 0.35, -2.4), Vector3(1.15, 0.3, 0.9), Vector3(0.0, 0.1, -3.4), Vector3(-1.15, 0.3, 2.0)]

static func _soft_tex() -> GradientTexture2D:
	var soft := GradientTexture2D.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = g2
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 64
	soft.height = 64
	return soft

static func fires(st: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "Fires"
	root.visible = false
	st.add_child(root)
	var tex := _soft_tex()
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.5))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1.0, 0.15))
	for spot in FIRE_SPOTS:
		var f := CPUParticles3D.new()
		f.name = "Flame"
		f.position = spot
		f.amount = 36
		f.lifetime = 0.9
		f.emitting = false
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		f.emission_sphere_radius = 0.13
		f.direction = Vector3(0, 1, 0)
		f.spread = 14.0
		f.gravity = Vector3(0, 0.7, 0)
		f.initial_velocity_min = 0.35
		f.initial_velocity_max = 0.9
		f.scale_amount_min = 0.7
		f.scale_amount_max = 1.2
		f.scale_amount_curve = shrink
		var fq := QuadMesh.new()
		fq.size = Vector2(0.42, 0.42)
		f.mesh = fq
		var fg := Gradient.new()
		fg.set_color(0, Color(1.0, 0.95, 0.7, 0.0))
		fg.set_color(1, Color(0.2, 0.05, 0.03, 0.0))
		fg.add_point(0.12, Color(1.0, 0.82, 0.4, 0.95))
		fg.add_point(0.45, Color(1.0, 0.45, 0.1, 0.75))
		fg.add_point(0.78, Color(0.45, 0.1, 0.04, 0.35))
		f.color_ramp = fg
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.vertex_color_use_as_albedo = true
		fm.albedo_texture = tex
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		f.material_override = fm
		root.add_child(f)
		var sm := CPUParticles3D.new()
		sm.name = "FireSmoke"
		sm.position = spot + Vector3(0, 0.25, 0)
		sm.amount = 14
		sm.lifetime = 3.6
		sm.emitting = false
		sm.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sm.emission_sphere_radius = 0.12
		sm.direction = Vector3(0, 1, 0)
		sm.spread = 22.0
		sm.gravity = Vector3(0, 0.15, 0)
		sm.initial_velocity_min = 0.25
		sm.initial_velocity_max = 0.6
		sm.scale_amount_min = 1.2
		sm.scale_amount_max = 2.2
		var sq := QuadMesh.new()
		sq.size = Vector2(0.6, 0.6)
		sm.mesh = sq
		var sg := Gradient.new()
		sg.set_color(0, Color(0.08, 0.08, 0.09, 0.0))
		sg.set_color(1, Color(0.18, 0.18, 0.2, 0.0))
		sg.add_point(0.2, Color(0.1, 0.1, 0.11, 0.38))
		sg.add_point(0.7, Color(0.16, 0.16, 0.18, 0.26))
		sm.color_ramp = sg
		var smm := StandardMaterial3D.new()
		smm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smm.vertex_color_use_as_albedo = true
		smm.albedo_texture = tex
		smm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.material_override = smm
		root.add_child(sm)
		var l := OmniLight3D.new()
		l.name = "FireLight"
		l.position = spot + Vector3(0, 0.45, 0)
		l.omni_range = 3.6
		l.light_color = Color(1.0, 0.5, 0.2)
		l.light_energy = 0.0
		l.shadow_enabled = false
		root.add_child(l)
	return root

static func start_fires(root: Node3D) -> void:
	root.visible = true
	for c in root.get_children():
		if c is CPUParticles3D:
			c.emitting = true

# ------------------------------------------------------------------ crash damage (hidden until the crash)
static func wreck(st: Node3D, out: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = "Wreck"
	n.visible = false
	st.add_child(n)
	var panel := tmat("wall", Color(0.7, 0.7, 0.7), 0.8, 0.6, 0.6)
	var dark := mat(Color(0.05, 0.05, 0.06), 0.8, 0.3, 0.0, true)
	var bag := mat(Color(0.11, 0.12, 0.08), 0.95, 0.0, 0.0, true)
	# ceiling panels torn loose and hanging on one edge, with cables
	box(n, Vector3(0.1, 2.05, 0.9), Vector3(1.3, 0.05, 0.95), panel, Vector3(0, 8, 28))
	box(n, Vector3(-0.3, 2.1, -1.6), Vector3(1.0, 0.05, 0.9), panel, Vector3(14, 0, -22))
	box(n, Vector3(0.3, 2.2, 2.0), Vector3(0.9, 0.05, 0.8), panel, Vector3(-18, 5, 15))
	box(n, Vector3(0.0, 2.38, 0.9), Vector3(1.4, 0.03, 0.2), dark)       # the dead light strip hanging down
	for i in range(7):
		var cx := -0.3 + i * 0.12
		cyl(n, Vector3(cx, 2.0, 0.9 + (i % 3) * 0.1), 0.008, 0.7, dark, "y")
	var spark_m := mat(Color(1.0, 0.6, 0.15), 0.4, 0.0, 3.0)
	box(n, Vector3(0.05, 1.62, 0.95), Vector3(0.03, 0.03, 0.03), spark_m)
	out["glow"].append(spark_m)
	# debris and scattered bags on the floor
	box(n, Vector3(-0.2, 0.06, -0.9), Vector3(0.9, 0.05, 0.7), panel, Vector3(0, 35, 8))
	box(n, Vector3(0.3, 0.05, 1.7), Vector3(0.7, 0.04, 0.5), panel, Vector3(6, -20, -6))
	box(n, Vector3(-0.4, 0.14, 0.6), Vector3(0.5, 0.28, 0.4), bag, Vector3(0, 25, 8))
	box(n, Vector3(0.45, 0.12, -1.8), Vector3(0.45, 0.24, 0.35), bag, Vector3(0, -40, 0))
	box(n, Vector3(-0.1, 0.13, 2.5), Vector3(0.5, 0.26, 0.4), bag, Vector3(5, 70, 0))
	# a bent seat harness and a split wall panel
	box(n, Vector3(1.5, 1.1, -0.3), Vector3(0.05, 0.9, 0.6), panel, Vector3(0, 0, 18))
	box(n, Vector3(-1.5, 0.9, 0.9), Vector3(0.05, 0.8, 0.7), panel, Vector3(0, 0, -16))
	return n

# Soft grey smoke. heavy=true is a thick bank that rolls along the ceiling and fills the cabin.
static func smoke(st: Node3D, heavy: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = Vector3(0, 1.9 if heavy else 2.2, 0.0)
	p.amount = 90 if heavy else 28
	p.lifetime = 6.0
	p.preprocess = 3.0 if heavy else 0.0
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.3, 0.3, 3.2 if heavy else 1.0)
	p.direction = Vector3(0, 0.2, 0)
	p.spread = 60.0
	p.gravity = Vector3(0, 0.05, 0)
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.25
	p.scale_amount_min = 1.4
	p.scale_amount_max = 2.4
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	p.mesh = qm
	var grad := Gradient.new()
	grad.set_color(0, Color(0.55, 0.5, 0.5, 0.0))
	grad.set_color(1, Color(0.35, 0.32, 0.32, 0.0))
	grad.add_point(0.25, Color(0.5, 0.45, 0.45, 0.22 if heavy else 0.12))
	grad.add_point(0.7, Color(0.4, 0.37, 0.37, 0.16 if heavy else 0.08))
	if new_look:
		# Batch C colors only (sizes and amounts stay as they were so the smoke does not thin out)
		var c0 := Color("5B5F69") if heavy else Color("A3A7AB")
		var c1 := Color("444851") if heavy else Color("797D84")
		# points sit at offsets 0, 0.25, 0.7 and 1.0 (index order)
		grad.set_color(0, Color(c0, 0.0))
		grad.set_color(1, Color(c0, 0.22 if heavy else 0.12))
		grad.set_color(2, Color(c1, 0.16 if heavy else 0.08))
		grad.set_color(3, Color(c1, 0.0))
	p.color_ramp = grad
	var soft := GradientTexture2D.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = g2
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 128
	soft.height = 128
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = soft
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = false
	p.material_override = m
	st.add_child(p)
	return p
