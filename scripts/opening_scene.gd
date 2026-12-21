class_name OpeningScene
extends Cutscene
# Act 1, Scene 0: the shuttle descending to E2, the crash, the voice, the title card.
# Hale, Park and the pilot are placeholder figures. Put hale.glb, park.glb and pilot.glb in assets/models/ and they replace the figures.

const ORIGIN := Vector3(0, 4000, 0)         # the cabin is built far above the crater, out of sight of the game world
const MC_EYE := Vector3(-0.9, 1.35, 0.8)
const E1_POS := Vector3(-900, 330, -520)

var stage: Node3D
var ground: Node3D
var cabin_lights: Array = []
var _alarm := false
var _alarm_t := 0.0
var _clock := 0.0
var _hale_head := Vector3(0.9, 1.5, -1.0)
var _park_head := Vector3(0.9, 1.5, 0.8)
var _pilot_head := Vector3(0.0, 1.5, -3.0)

func start() -> void:
	begin_scene()
	_build()
	set_black(1.0)
	await _play()
	if not _ended:
		_end()

func _cleanup() -> void:
	if stage != null and is_instance_valid(stage):
		stage.queue_free()

func w(v: Vector3) -> Vector3:
	return ORIGIN + v

func _process(delta: float) -> void:
	super(delta)
	if _ended or stage == null:
		return
	_clock += delta
	# The crater floor rises toward the window as the shuttle descends.
	ground.position.y = lerp(-260.0, -95.0, clamp(_clock / 75.0, 0.0, 1.0))
	if _alarm:
		_alarm_t += delta
		var k := 0.5 + 0.5 * sin(_alarm_t * 11.0)
		for l in cabin_lights:
			l.light_color = Color(1.0, 0.08, 0.05)
			l.light_energy = 0.15 + 1.7 * k

# ------------------------------------------------------------------ the script
func _play() -> void:
	shot(w(Vector3(0, 1.75, 3.7)), w(Vector3(0, 1.2, -2.5)), 62.0)
	move(w(Vector3(0, 1.6, 1.4)), w(Vector3(0, 1.25, -2.8)), 16.0)
	await fade_to(0.0, 2.5)
	await wait(0.4)
	await say("Pilot (intercom)", "Folks, we are beginning our descent into E2. Local time is whenever you feel like it. Please keep your trays up and your expectations low.")
	# Through the window: the crater rims glow purple against a dark sky, E1 hangs in the distance.
	shot(w(MC_EYE), w(Vector3(-8, 0.4, 0.3)), 58.0)
	move(w(MC_EYE), w(Vector3(-8, 1.6, -0.9)), 5.0)
	await wait(3.5)
	move(w(MC_EYE), w(E1_POS), 3.0)
	await wait(3.0)
	# The long metal case under the MC's seat. No explanation.
	shot(w(Vector3(-0.78, 0.3, -0.2)), w(Vector3(-0.9, 0.14, 0.5)), 55.0)
	move(w(Vector3(-0.8, 0.25, 0.15)), w(Vector3(-0.9, 0.14, 0.7)), 2.0)
	await wait(2.0)
	shot(w(MC_EYE), w(_hale_head), 48.0)
	await say("Hale", "Everyone clear on the plan? We test it, we approve it, we go home. Nobody says the word weapon.")
	shot(w(MC_EYE), w(_park_head), 48.0)
	await say("Park", "I wasn't going to say weapon. I was going to say bad ass gun that happens to be for mining.")
	shot(w(MC_EYE), w(_hale_head), 48.0)
	await say("Hale", "Park!", 0.9)
	shot(w(MC_EYE), w(_park_head), 48.0)
	await say("Park", "Fine… Mining device.", 1.4)
	shot(w(MC_EYE), w(_hale_head), 40.0)
	move(w(MC_EYE + Vector3(0.1, 0, 0)), w(_hale_head), 5.0)
	await say("Hale", "Try not to break it before lunch this time.")
	shot(w(Vector3(0, 1.45, 0.9)), w(_pilot_head), 55.0)
	await say("Pilot", "Oh shit. Everyone hang on!", 1.8)
	# The alarm, the hit, the crash.
	_alarm = true
	shake(0.012)
	await wait(1.3)
	flash(Color(1, 0.4, 0.2), 0.5)
	shake(0.07)
	spin(0.35, 2.2)
	shot(w(MC_EYE), w(Vector3(-4, 1.2, 0.3)), 70.0)
	await wait(1.4)
	shake(0.16)
	spin(-0.5, 1.2)
	await wait(1.0)
	flash(Color.WHITE, 1.4)
	set_black(1.0)
	shake(0.0)
	_alarm = false
	await wait(1.5)
	await say("Unknown voice", "Hey. Hey, stay with me. Are you ok?", 3.0)
	await wait(0.4)
	await title_card("Outer World: Second Earth", 4.0)
	await wait(0.4)

# ------------------------------------------------------------------ the set
func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, glow: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build() -> void:
	stage = Node3D.new()
	stage.position = ORIGIN
	add_child(stage)
	var st := stage
	stage.position = Vector3.ZERO      # children below use cabin coordinates; shift the whole set at the end
	var wall := Color(0.2, 0.22, 0.27)
	_box(st, Vector3(0, -0.05, 0), Vector3(3.2, 0.1, 8.0), Color(0.1, 0.11, 0.13))           # floor
	_box(st, Vector3(0, 2.45, 0), Vector3(3.2, 0.1, 8.0), Color(0.26, 0.28, 0.33))           # ceiling
	_box(st, Vector3(1.65, 1.2, 0), Vector3(0.1, 2.4, 8.0), wall)                              # right wall
	_box(st, Vector3(0, 1.2, 4.05), Vector3(3.2, 2.4, 0.1), wall)                              # rear wall
	_box(st, Vector3(0, 1.2, -4.05), Vector3(3.2, 2.4, 0.1), Color(0.12, 0.14, 0.18))         # front wall
	_box(st, Vector3(0, 1.5, -4.0), Vector3(2.4, 0.8, 0.05), Color(0.1, 0.5, 0.55), 0.6)      # instrument glow
	# Left wall with a window (z -0.6 to 1.0, y 1.0 to 1.9).
	_box(st, Vector3(-1.65, 0.5, 0), Vector3(0.1, 1.0, 8.0), wall)
	_box(st, Vector3(-1.65, 2.15, 0), Vector3(0.1, 0.5, 8.0), wall)
	_box(st, Vector3(-1.65, 1.45, -2.3), Vector3(0.1, 0.9, 3.4), wall)
	_box(st, Vector3(-1.65, 1.45, 2.5), Vector3(0.1, 0.9, 3.0), wall)
	# Seats: two rows, aisle in the middle. Hale front right, Park rear right, the MC rear left.
	for row_z in [-1.0, 0.8]:
		for sx in [-0.9, 0.9]:
			_box(st, Vector3(sx, 0.5, row_z), Vector3(0.55, 0.12, 0.55), Color(0.14, 0.22, 0.36))          # cushion
			_box(st, Vector3(sx - 0.24, 0.24, row_z), Vector3(0.07, 0.48, 0.5), Color(0.1, 0.16, 0.26))   # legs, open underneath
			_box(st, Vector3(sx + 0.24, 0.24, row_z), Vector3(0.07, 0.48, 0.5), Color(0.1, 0.16, 0.26))
			_box(st, Vector3(sx, 0.85, row_z + 0.3), Vector3(0.55, 0.8, 0.1), Color(0.14, 0.22, 0.36))
	_box(st, Vector3(0, 0.28, -3.0), Vector3(0.6, 0.5, 0.6), Color(0.14, 0.22, 0.36))
	_box(st, Vector3(0, 0.85, -2.7), Vector3(0.6, 0.8, 0.1), Color(0.14, 0.22, 0.36))
	_box(st, Vector3(0, 0.6, -3.7), Vector3(1.8, 0.5, 0.5), Color(0.12, 0.13, 0.16))         # console
	# The long metal case strapped under the MC's seat. Do not explain it.
	_box(st, Vector3(-0.9, 0.1, 0.55), Vector3(0.18, 0.14, 1.1), Color(0.45, 0.47, 0.5))
	_box(st, Vector3(-0.9, 0.18, 0.55), Vector3(0.2, 0.02, 0.9), Color(0.15, 0.6, 0.7), 0.5)
	# Placeholder people (replaced by hale.glb, park.glb, pilot.glb when those exist).
	_figure(st, "Hale", Color(0.25, 0.4, 0.7), Vector3(0.9, 0.5, -1.0), Vector3(-0.9, 0, 0.8), "hale")
	_figure(st, "Park", Color(0.8, 0.5, 0.2), Vector3(0.9, 0.5, 0.8), Vector3(-0.9, 0, 0.8), "park")
	_figure(st, "Pilot", Color(0.5, 0.5, 0.55), Vector3(0, 0.5, -3.0), Vector3(0, 0, 4), "pilot")
	for z in [-2.6, 0.0, 2.6]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 2.1, z)
		l.omni_range = 5.5
		l.light_energy = 0.9
		l.light_color = Color(0.92, 0.96, 1.0)
		st.add_child(l)
		cabin_lights.append(l)
	_build_outside(st)
	st.position = ORIGIN

func _figure(parent: Node3D, nm: String, color: Color, seat: Vector3, face_to: Vector3, model_file: String) -> void:
	var f := Node3D.new()
	f.position = seat
	parent.add_child(f)
	var model := ModelUtil.spawn(model_file)
	if model != null:
		model.rotation.y = PI
		f.add_child(model)
		ModelUtil.play(model, "Crouch")
	else:
		var body := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.22
		cm.height = 0.95
		body.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		body.material_override = m
		body.position = Vector3(0, 0.5, 0)
		f.add_child(body)
		var head := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.15
		sm.height = 0.3
		head.mesh = sm
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color(0.85, 0.65, 0.5)
		head.material_override = hm
		head.position = Vector3(0, 1.1, 0)
		f.add_child(head)
		var legs := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.36, 0.18, 0.5)
		legs.mesh = bm
		legs.material_override = m
		legs.position = Vector3(0, 0.12, -0.3)
		f.add_child(legs)
	var lab := Label3D.new()
	lab.text = nm
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.no_depth_test = true
	lab.pixel_size = 0.004
	lab.position = Vector3(0, 1.6, 0)
	f.add_child(lab)
	# Turn to look toward the MC (the pilot looks forward).
	var d := face_to - seat
	d.y = 0.0
	if d.length() > 0.1 and nm != "Pilot":
		f.rotation.y = atan2(-d.x, -d.z)

func _build_outside(st: Node3D) -> void:
	# A dark sky with stars, E1, and the crater floor with its glowing purple rim rising during the descent.
	var sky := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1500.0
	sm.height = 3000.0
	sky.mesh = sm
	var skm := StandardMaterial3D.new()
	skm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skm.albedo_color = Color(0.01, 0.012, 0.03)
	skm.cull_mode = BaseMaterial3D.CULL_FRONT
	sky.material_override = skm
	st.add_child(sky)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var ss := SphereMesh.new()
	ss.radius = 2.0
	ss.height = 4.0
	ss.radial_segments = 6
	ss.rings = 3
	mm.mesh = ss
	mm.instance_count = 320
	for i in 320:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-1, 1)).normalized()
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(0.4, 1.2)), dir * 1300.0))
	var stars := MultiMeshInstance3D.new()
	stars.multimesh = mm
	var stm := StandardMaterial3D.new()
	stm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stm.albedo_color = Color(0.9, 0.93, 1.0)
	stars.material_override = stm
	st.add_child(stars)
	# E1
	var e1 := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 70.0
	es.height = 140.0
	e1.mesh = es
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(0.25, 0.5, 0.95)
	em.emission_enabled = true
	em.emission = Color(0.3, 0.55, 1.0)
	em.emission_energy_multiplier = 1.2
	e1.material_override = em
	e1.position = E1_POS
	st.add_child(e1)
	# Crater floor with rims
	ground = Node3D.new()
	ground.position = Vector3(-900, -260, 0)
	st.add_child(ground)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2500.0
	cm.bottom_radius = 2500.0
	cm.height = 2.0
	disc.mesh = cm
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.06, 0.05, 0.07)
	dm.roughness = 1.0
	disc.material_override = dm
	ground.add_child(disc)
	for ring in [[Vector3(0, 0, 0), 700.0], [Vector3(-700, 0, 1000), 420.0], [Vector3(300, 0, -1100), 300.0]]:
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = ring[1] - 22.0
		tm.outer_radius = ring[1] + 22.0
		rim.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.4, 0.15, 0.7)
		rm.emission_enabled = true
		rm.emission = Color(0.6, 0.25, 1.0)
		rm.emission_energy_multiplier = 2.2
		rim.material_override = rm
		rim.position = ring[0] + Vector3(0, 6, 0)
		ground.add_child(rim)
