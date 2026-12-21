class_name ShuttleInterior
extends RefCounted
# Detailed cabin for the opening scene. Cabin coordinates: x across (walls at +-1.6), y up (0 to 2.4),
# z along the ship (front / cockpit at -z, rear at +z). Benches along both walls face the aisle.
# build() fills `st` and returns { "lights": [...], "glow": [...] } so the scene can pulse them in the alarm.

const HALF_W := 1.6
const SEAT_Y := 0.46
const LEFT_Z := [-1.8, 1.3, 2.4]            # Lena, the MC, Dario
const RIGHT_Z := [-1.8, -0.5, 0.6, 1.7, 2.8]   # Mae, Hale, Park, two empty seats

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

# ------------------------------------------------------------------------------------------------ build
static func build(st: Node3D) -> Dictionary:
	var out := {"lights": [], "glow": []}
	var steel := mat(Color(0.2, 0.22, 0.26), 0.45, 0.8, 0.0, true)
	var dark := mat(Color(0.08, 0.09, 0.11), 0.6, 0.6, 0.0, true)
	var panel := mat(Color(0.3, 0.33, 0.38), 0.55, 0.5, 0.0, true)
	var panel2 := mat(Color(0.24, 0.27, 0.32), 0.5, 0.55, 0.0, true)
	var fabric := mat(Color(0.11, 0.17, 0.29), 0.95)
	var fabric_d := mat(Color(0.07, 0.11, 0.2), 0.95)
	var strap := mat(Color(0.75, 0.35, 0.08), 0.85)
	var chrome := mat(Color(0.7, 0.72, 0.75), 0.25, 1.0)
	var rubber := mat(Color(0.04, 0.04, 0.05), 0.9)

	# ----- shell
	var floor_m := mat(Color(0.1, 0.11, 0.13), 0.55, 0.6, 0.0, true)
	box(st, Vector3(0, -0.05, 0), Vector3(3.2, 0.1, 8.0), floor_m)
	box(st, Vector3(0, 2.45, 0), Vector3(3.2, 0.1, 8.0), panel2)
	box(st, Vector3(1.65, 1.2, 0), Vector3(0.1, 2.4, 8.0), panel)
	box(st, Vector3(0, 1.2, 4.05), Vector3(3.2, 2.4, 0.1), panel)
	box(st, Vector3(0, 1.2, -4.05), Vector3(3.2, 2.4, 0.1), dark)
	# left wall around the window (z -0.6 to 1.0, y 1.0 to 1.9)
	box(st, Vector3(-1.65, 0.5, 0), Vector3(0.1, 1.0, 8.0), panel)
	box(st, Vector3(-1.65, 2.15, 0), Vector3(0.1, 0.5, 8.0), panel)
	box(st, Vector3(-1.65, 1.45, -2.3), Vector3(0.1, 0.9, 3.4), panel)
	box(st, Vector3(-1.65, 1.45, 2.5), Vector3(0.1, 0.9, 3.0), panel)

	# floor: grating strips, guide lights down the aisle, hazard edges
	for i in range(-7, 8):
		box(st, Vector3(0, 0.003, i * 0.5), Vector3(2.6, 0.006, 0.04), dark)
	for z in range(-6, 7):
		var lm := mat(Color(1.0, 0.65, 0.15), 0.5, 0.0, 1.6)
		box(st, Vector3(0, 0.01, z * 0.6), Vector3(0.06, 0.012, 0.3), lm)
		out["glow"].append(lm)
	for sx in [-1.0, 1.0]:
		box(st, Vector3(sx * 0.62, 0.008, 0.0), Vector3(0.05, 0.01, 7.6), mat(Color(0.9, 0.75, 0.1), 0.6, 0.0, 0.25))

	# wall ribs, panel seams and bolts
	for z in [-3.5, -2.5, -1.5, -0.5, 0.5, 1.5, 2.5, 3.5]:
		for sx in [-1.0, 1.0]:
			if not (sx < 0.0 and z > -0.7 and z < 1.1):         # keep the big left window clear
				box(st, Vector3(sx * 1.56, 1.2, z), Vector3(0.1, 2.4, 0.09), steel)
			box(st, Vector3(sx * 1.2, 2.38, z), Vector3(0.9, 0.09, 0.09), steel, Vector3(0, 0, -sx * 18.0))
			for by in [0.25, 0.9, 1.55, 2.2]:
				cyl(st, Vector3(sx * 1.5, by, z), 0.012, 0.03, chrome, "x")
	# conduits and cable bundles along the ceiling corners
	for sx in [-1.0, 1.0]:
		cyl(st, Vector3(sx * 1.45, 2.3, 0.0), 0.04, 7.8, mat(Color(0.5, 0.5, 0.52), 0.4, 0.9), "z")
		cyl(st, Vector3(sx * 1.35, 2.34, 0.0), 0.025, 7.8, mat(Color(0.8, 0.2, 0.1), 0.6), "z")
		cyl(st, Vector3(sx * 1.52, 2.18, 0.0), 0.03, 7.8, mat(Color(0.1, 0.1, 0.12), 0.8), "z")
	# overhead racks with lips and straps
	for sx in [-1.0, 1.0]:
		for z in [-1.6, 0.0, 1.6, 3.0]:
			box(st, Vector3(sx * 1.22, 2.0, z), Vector3(0.62, 0.04, 1.3), panel2)
			box(st, Vector3(sx * 0.93, 2.07, z), Vector3(0.04, 0.12, 1.3), steel)
			box(st, Vector3(sx * 1.22, 2.12, z + 0.64), Vector3(0.62, 0.2, 0.03), steel)
			box(st, Vector3(sx * 1.22, 2.12, z - 0.64), Vector3(0.62, 0.2, 0.03), steel)
			box(st, Vector3(sx * 1.3, 2.18, z), Vector3(0.45, 0.03, 0.8), mat(Color(0.14, 0.2, 0.14), 0.9))  # stowed duffel
			box(st, Vector3(sx * 1.22, 2.075, z + 0.2), Vector3(0.58, 0.012, 0.05), strap)
			box(st, Vector3(sx * 1.22, 2.075, z - 0.3), Vector3(0.58, 0.012, 0.05), strap)
	# ceiling light strips and vents
	for z in [-2.6, 0.0, 2.6]:
		var lm2 := mat(Color(0.95, 0.97, 1.0), 0.4, 0.0, 2.2)
		box(st, Vector3(0, 2.39, z), Vector3(0.28, 0.02, 1.7), lm2)
		out["glow"].append(lm2)
		for k in range(6):
			box(st, Vector3(0, 2.395, z + 1.05 + k * 0.05 - 0.15), Vector3(0.28, 0.012, 0.015), dark)
	for z in [-1.3, 1.3, 3.4]:
		for k in range(5):
			box(st, Vector3(0, 2.395, z + k * 0.06), Vector3(0.5, 0.012, 0.025), dark)

	# ----- windows
	_window(st, -1, 0.2, 1.45, 1.6, 0.9, steel, true)
	_window(st, 1, -1.9, 1.45, 0.7, 0.55, steel, false)
	_window(st, 1, 0.2, 1.45, 0.7, 0.55, steel, false)
	_window(st, 1, 2.3, 1.45, 0.7, 0.55, steel, false)
	for z in [-1.9, 0.2, 2.3]:
		box(st, Vector3(1.6, 1.45, z), Vector3(0.05, 0.55, 0.7), mat(Color(0.01, 0.01, 0.03), 0.1))

	# ----- benches: facing the aisle, backs against the walls
	for sz in LEFT_Z:
		_bench_seat(st, -1, sz, fabric, fabric_d, steel, strap, chrome, rubber)
	for sz in RIGHT_Z:
		_bench_seat(st, 1, sz, fabric, fabric_d, steel, strap, chrome, rubber)

	# ----- cockpit (open to the cabin): windshield, console, pilot seat
	_cockpit(st, out, steel, dark, chrome, rubber, fabric, fabric_d, strap)

	# ----- lights
	for z in [-2.6, 0.0, 2.6]:
		var sp := SpotLight3D.new()
		sp.position = Vector3(0, 2.3, z)
		sp.rotation_degrees = Vector3(-90, 0, 0)
		sp.spot_range = 4.5
		sp.spot_angle = 75.0
		sp.light_energy = 2.2
		sp.shadow_enabled = true
		sp.light_color = Color(0.95, 0.97, 1.0)
		st.add_child(sp)
		out["lights"].append(sp)
	for z in [-1.4, 1.4]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 1.8, z)
		l.omni_range = 5.0
		l.light_energy = 0.5
		l.light_color = Color(0.9, 0.95, 1.0)
		st.add_child(l)
		out["lights"].append(l)
	# the cockpit's blue glow
	var cg := OmniLight3D.new()
	cg.position = Vector3(0, 1.3, -3.4)
	cg.omni_range = 3.5
	cg.light_energy = 1.2
	cg.light_color = Color(0.2, 0.7, 0.9)
	st.add_child(cg)

	_dust(st)
	return out

static func _window(st: Node3D, side: int, z: float, y: float, wz: float, wy: float, frame: Material, big: bool) -> void:
	var x := side * 1.6
	var t := 0.07
	box(st, Vector3(x, y + wy * 0.5, z), Vector3(0.14, t, wz + 0.14), frame)
	box(st, Vector3(x, y - wy * 0.5, z), Vector3(0.14, t, wz + 0.14), frame)
	box(st, Vector3(x, y, z + wz * 0.5), Vector3(0.14, wy, t), frame)
	box(st, Vector3(x, y, z - wz * 0.5), Vector3(0.14, wy, t), frame)
	if big:
		box(st, Vector3(x, y, z), Vector3(0.12, wy, 0.04), frame)        # center mullion
		for sy in [1.0, -1.0]:
			for sz in [-1.0, 1.0]:
				cyl(st, Vector3(x - side * 0.05, y + sy * wy * 0.5, z + sz * wz * 0.5), 0.02, 0.03, mat(Color(0.7, 0.72, 0.75), 0.3, 1.0), "x")
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.75, 0.95, 0.07)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.3
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	box(st, Vector3(x - side * 0.02, y, z), Vector3(0.01, wy, wz), glass)

static func _bench_seat(st: Node3D, side: int, z: float, fabric: Material, fabric_d: Material, steel: Material, strap: Material, chrome: Material, rubber: Material) -> void:
	# side = -1 for the left wall (seat faces +x), +1 for the right wall (faces -x)
	var back_x := side * 1.52
	var pan_x := side * 1.27
	# frame
	box(st, Vector3(pan_x, 0.22, z - 0.27), Vector3(0.5, 0.4, 0.04), steel)
	box(st, Vector3(pan_x, 0.22, z + 0.27), Vector3(0.5, 0.4, 0.04), steel)
	box(st, Vector3(pan_x, 0.1, z), Vector3(0.46, 0.03, 0.5), steel)
	cyl(st, Vector3(pan_x - side * 0.2, 0.2, z), 0.018, 0.55, chrome, "z")
	# seat pan (cushion with a dished top)
	var pan := box(st, Vector3(pan_x, SEAT_Y - 0.04, z), Vector3(0.5, 0.08, 0.5), fabric)
	box(pan, Vector3(0, 0.045, 0), Vector3(0.46, 0.03, 0.46), fabric_d)
	# backrest, leaning a little back toward the wall
	var br := box(st, Vector3(back_x - side * 0.02, 0.92, z), Vector3(0.1, 0.9, 0.5), fabric, Vector3(side * 0.0, 0, side * -4.0))
	box(br, Vector3(-side * 0.055, 0.0, 0), Vector3(0.015, 0.8, 0.4), fabric_d)
	box(br, Vector3(side * 0.0, 0.52, 0), Vector3(0.12, 0.2, 0.34), fabric_d)       # headrest
	# armrests on both sides
	for az in [-0.29, 0.29]:
		box(st, Vector3(pan_x, 0.7, z + az), Vector3(0.36, 0.03, 0.05), steel)
		box(st, Vector3(pan_x - side * 0.15, 0.58, z + az), Vector3(0.03, 0.24, 0.05), steel)
	# four-point harness: belts over each shoulder, a buckle at the middle, straps hanging at the sides
	var bx := back_x - side * 0.075
	for hz in [-0.12, 0.12]:
		box(st, Vector3(bx, 1.08, z + hz), Vector3(0.012, 0.6, 0.05), strap, Vector3(0, 0, side * 0))
	box(st, Vector3(pan_x - side * 0.05, 0.56, z), Vector3(0.05, 0.05, 0.09), chrome)
	box(st, Vector3(pan_x - side * 0.2, 0.52, z - 0.15), Vector3(0.2, 0.012, 0.045), strap, Vector3(0, 0, 0))
	box(st, Vector3(pan_x - side * 0.2, 0.52, z + 0.15), Vector3(0.2, 0.012, 0.045), strap, Vector3(0, 0, 0))
	# a seat number plate
	box(st, Vector3(back_x - side * 0.07, 1.42, z), Vector3(0.01, 0.07, 0.14), mat(Color(0.9, 0.9, 0.9), 0.6, 0.0, 0.2))

static func _cockpit(st: Node3D, out: Dictionary, steel: Material, dark: Material, chrome: Material, rubber: Material, fabric: Material, fabric_d: Material, strap: Material) -> void:
	# windshield across the front, above the console, with struts
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.5, 0.7, 0.9, 0.06)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.04
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	box(st, Vector3(0, 1.4, -3.96), Vector3(2.6, 0.9, 0.02), glass)
	for sx in [-1.3, -0.65, 0.0, 0.65, 1.3]:
		box(st, Vector3(sx, 1.4, -3.97), Vector3(0.06, 1.0, 0.07), steel)
	box(st, Vector3(0, 1.9, -3.97), Vector3(2.7, 0.07, 0.08), steel)
	box(st, Vector3(0, 0.95, -3.97), Vector3(2.7, 0.07, 0.08), steel)
	# console with screens, switch banks and a yoke
	box(st, Vector3(0, 0.55, -3.7), Vector3(2.0, 0.9, 0.5), dark)
	box(st, Vector3(0, 1.06, -3.78), Vector3(2.0, 0.06, 0.34), steel, Vector3(-18, 0, 0))
	var screen_colors := [Color(0.1, 0.8, 0.9), Color(0.2, 0.9, 0.4), Color(0.95, 0.65, 0.2), Color(0.1, 0.8, 0.9), Color(0.9, 0.25, 0.2)]
	for i in range(5):
		var sm := mat(screen_colors[i], 0.2, 0.0, 1.1)
		var scr := box(st, Vector3(-0.8 + i * 0.4, 1.17, -3.8), Vector3(0.32, 0.2, 0.02), sm, Vector3(-18, 0, 0))
		out["glow"].append(sm)
		# a bezel
		box(scr, Vector3.ZERO, Vector3(0.36, 0.24, 0.015), dark).position.z = -0.004
		for k in range(4):
			box(scr, Vector3(0, 0.06 - k * 0.04, 0.012), Vector3(0.24 - k * 0.03, 0.008, 0.004), mat(Color(0.02, 0.05, 0.06), 0.5))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in range(34):
		var lc := Color(0.2, 0.9, 0.4)
		var r := rng.randf()
		if r < 0.3:
			lc = Color(1.0, 0.55, 0.1)
		elif r < 0.45:
			lc = Color(0.9, 0.2, 0.2)
		elif r < 0.7:
			lc = Color(0.3, 0.7, 1.0)
		box(st, Vector3(-0.95 + (i % 17) * 0.118, 1.04 - floori(i / 17.0) * 0.06, -3.62 - floori(i / 17.0) * 0.03), Vector3(0.035, 0.02, 0.035), mat(lc, 0.4, 0.0, 1.6))
	# overhead panel
	box(st, Vector3(0, 2.3, -3.6), Vector3(1.8, 0.14, 0.5), dark, Vector3(12, 0, 0))
	for i in range(18):
		box(st, Vector3(-0.8 + i * 0.094, 2.25, -3.45), Vector3(0.03, 0.03, 0.03), mat(Color(0.3, 0.9, 0.9) if i % 3 else Color(1, 0.6, 0.15), 0.4, 0.0, 1.4))
	# yoke
	cyl(st, Vector3(0, 0.88, -3.35), 0.025, 0.4, chrome, "z")
	box(st, Vector3(0, 1.02, -3.52), Vector3(0.34, 0.04, 0.04), rubber)
	box(st, Vector3(-0.17, 0.94, -3.52), Vector3(0.04, 0.2, 0.04), rubber)
	box(st, Vector3(0.17, 0.94, -3.52), Vector3(0.04, 0.2, 0.04), rubber)
	# pilot seat (faces -z), with a headrest and harness
	box(st, Vector3(0, SEAT_Y - 0.04, -3.0), Vector3(0.56, 0.1, 0.54), fabric)
	box(st, Vector3(0, 0.22, -3.0), Vector3(0.1, 0.4, 0.1), steel)
	box(st, Vector3(0, 0.05, -3.0), Vector3(0.5, 0.05, 0.5), steel)
	box(st, Vector3(0, 0.95, -2.72), Vector3(0.56, 0.95, 0.1), fabric, Vector3(-4, 0, 0))
	box(st, Vector3(0, 1.5, -2.69), Vector3(0.28, 0.22, 0.1), fabric_d)
	for hx in [-0.13, 0.13]:
		box(st, Vector3(hx, 1.1, -2.77), Vector3(0.05, 0.62, 0.012), strap)
	for ax in [-0.33, 0.33]:
		box(st, Vector3(ax, 0.68, -3.05), Vector3(0.05, 0.03, 0.4), steel)
	# co-pilot seat, empty
	box(st, Vector3(-0.95, SEAT_Y - 0.04, -3.0), Vector3(0.5, 0.1, 0.5), fabric)
	box(st, Vector3(-0.95, 0.9, -2.74), Vector3(0.5, 0.9, 0.1), fabric)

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
	p.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 1, 0.5)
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
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	p.material_override = m
	st.add_child(p)
	return p
