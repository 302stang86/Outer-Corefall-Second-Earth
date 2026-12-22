class_name OpeningScene
extends Cutscene
# Act 1, Scene 0: the shuttle descending to E2, the crash, the voice, the title card.
# Seated crew: hale.glb, park.glb, pilot.glb, lena.glb, dario.glb, mae.glb in assets/models/ (a plain stand-in shows if one is missing).

const ORIGIN := Vector3(0, 4000, 0)         # the cabin is built far above the crater, out of sight of the game world
const MC_EYE := Vector3(-1.05, 1.28, 1.3)
const WIN_EYE := Vector3(-0.55, 1.4, 0.2)   # standing in the aisle by the big window
const E1_POS := Vector3(-900, 330, -520)

var stage: Node3D
var ground: Node3D
var cabin_lights: Array = []
var _alarm := false
var _alarm_t := 0.0
var _clock := 0.0
var _hale_head := Vector3(1.2, 1.22, -0.5)
var _park_head := Vector3(1.2, 1.22, 0.6)
var _pilot_head := Vector3(0.0, 1.22, -3.05)
var _glow_mats: Array = []
var _actors := {}        # lower-case name -> SeatActor
var _heads := {}         # lower-case name -> world head position
var _sparks: CPUParticles3D
var _env: Environment
var _env_saved := {}

func start() -> void:
	begin_scene()
	speaking.connect(_on_speaking)
	_build()
	set_black(1.0)
	await _play()
	if not _ended:
		_end()

func _cleanup() -> void:
	_restore_environment()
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
		for gm in _glow_mats:
			gm.emission = Color(1.0, 0.1, 0.05)
			gm.emission_energy_multiplier = 0.4 + 1.6 * k

# ------------------------------------------------------------------ the script
func _play() -> void:
	shot(w(Vector3(0, 1.75, 3.7)), w(Vector3(0, 1.2, -2.5)), 62.0)
	move(w(Vector3(0, 1.6, 1.4)), w(Vector3(0, 1.25, -2.8)), 16.0)
	await fade_to(0.0, 2.5)
	await wait(0.4)
	await say("Pilot (intercom)", "Folks, we are beginning our descent into E2. Local time is whenever you feel like it. Please keep your trays up and your expectations low.")
	# Through the window: the crater rims glow purple against a dark sky, E1 hangs in the distance.
	shot(w(WIN_EYE), w(Vector3(-8, 0.4, 0.3)), 58.0)
	move(w(WIN_EYE), w(Vector3(-8, 1.6, -0.9)), 5.0)
	await wait(3.5)
	move(w(WIN_EYE), w(E1_POS), 3.0)
	await wait(3.0)
	# The long metal case under the MC's seat. No explanation.
	shot(w(Vector3(-0.1, 0.45, 0.6)), w(Vector3(-0.95, 0.14, 1.3)), 55.0)
	move(w(Vector3(-0.2, 0.32, 0.95)), w(Vector3(-0.95, 0.15, 1.3)), 2.0)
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
	shot(w(Vector3(0, 1.3, 0.9)), w(_pilot_head), 55.0)
	await say("Pilot", "Oh shit. Everyone hang on!", 1.8)
	# The alarm, the hit, the crash.
	_alarm = true
	shake(0.012)
	await wait(1.3)
	flash(Color(1, 0.4, 0.2), 0.5)
	if _sparks != null:
		_sparks.emitting = true
	shake(0.07)
	spin(0.35, 2.2)
	shot(w(WIN_EYE), w(Vector3(-4, 1.2, 0.3)), 70.0)
	await wait(1.4)
	shake(0.16)
	spin(-0.5, 1.2)
	await wait(1.0)
	flash(Color.WHITE, 1.4)
	set_black(1.0)
	shake(0.0)
	_alarm = false
	if _sparks != null:
		_sparks.emitting = false
	await wait(1.5)
	await say("Unknown voice", "Hey. Hey, stay with me. Are you ok?", 3.0)
	await wait(0.4)
	await title_card("Outer Corefall: Second Earth", 4.0)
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
	var built := ShuttleInterior.build(st)
	cabin_lights = built["lights"]
	_glow_mats = built["glow"]
	_sparks = ShuttleInterior.crash_sparks(st)
	_tactical_case(st, Vector3(-1.0, 0.0, 1.3))
	# The people. Left bench: Lena, the MC (no model), Dario. Right bench: Mae, Hale, Park. The pilot flies.
	_sit(st, "Lena", -1, -1.8, "lena")
	_sit(st, "Dario", -1, 2.4, "dario")
	_sit(st, "Mae", 1, -1.8, "mae")
	_sit(st, "Hale", 1, -0.5, "hale")
	_sit(st, "Park", 1, 0.6, "park")
	_sit(st, "Pilot", 0, -3.0, "pilot")
	_build_outside(st)
	st.position = ORIGIN
	_set_up_environment()

# The long black tactical case strapped under the MC's seat. Do not explain it.
func _tactical_case(st: Node3D, base: Vector3) -> void:
	var c := Node3D.new()
	c.position = base
	st.add_child(c)
	var black := ShuttleInterior.mat(Color(0.025, 0.027, 0.03), 0.5, 0.1, 0.0, true)
	var grey := ShuttleInterior.mat(Color(0.09, 0.095, 0.1), 0.45, 0.2)
	var metal := ShuttleInterior.mat(Color(0.35, 0.36, 0.38), 0.35, 0.9)
	ShuttleInterior.box(c, Vector3(0, 0.075, 0), Vector3(1.1, 0.13, 0.36), black)                 # lower shell
	ShuttleInterior.box(c, Vector3(0, 0.168, 0), Vector3(1.06, 0.06, 0.34), black)                # lid
	ShuttleInterior.box(c, Vector3(0, 0.138, 0), Vector3(1.11, 0.012, 0.37), ShuttleInterior.mat(Color(0.0, 0.0, 0.0), 0.8))   # seam
	for i in range(-2, 3):
		ShuttleInterior.box(c, Vector3(i * 0.19, 0.2, 0), Vector3(0.05, 0.014, 0.3), grey)          # lid ribs
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			ShuttleInterior.box(c, Vector3(sx * 0.545, 0.08, sz * 0.175), Vector3(0.05, 0.16, 0.05), grey)   # corner guards
	for lx in [-0.34, 0.0, 0.34]:
		for sz in [-1.0, 1.0]:
			ShuttleInterior.box(c, Vector3(lx, 0.135, sz * 0.186), Vector3(0.07, 0.07, 0.018), metal)       # latches
			ShuttleInterior.box(c, Vector3(lx, 0.135, sz * 0.197), Vector3(0.05, 0.03, 0.008), grey)
	ShuttleInterior.box(c, Vector3(-0.2, 0.215, 0), Vector3(0.016, 0.03, 0.2), grey)                       # carry handle
	ShuttleInterior.box(c, Vector3(0.2, 0.215, 0), Vector3(0.016, 0.03, 0.2), grey)
	ShuttleInterior.box(c, Vector3(0.0, 0.232, 0), Vector3(0.42, 0.018, 0.04), black)
	ShuttleInterior.cyl(c, Vector3(0.43, 0.205, 0.1), 0.02, 0.02, metal)                                    # pressure valve
	ShuttleInterior.box(c, Vector3(0.34, 0.2, -0.08), Vector3(0.2, 0.004, 0.1), ShuttleInterior.mat(Color(0.85, 0.7, 0.08), 0.6))   # hazard label
	ShuttleInterior.box(c, Vector3(0.34, 0.203, -0.08), Vector3(0.17, 0.003, 0.012), ShuttleInterior.mat(Color(0.02, 0.02, 0.02), 0.7))
	ShuttleInterior.box(c, Vector3(-0.5, 0.126, 0.0), Vector3(0.02, 0.07, 0.3), grey)                      # end cap
	# two orange tie-down straps to the seat frame
	for sx in [-0.3, 0.3]:
		ShuttleInterior.box(c, Vector3(sx, 0.136, 0), Vector3(0.05, 0.1, 0.38), ShuttleInterior.mat(Color(0.75, 0.35, 0.08), 0.85))

# Richer light for the cabin: bloom on the screens and light strips, soft contact shadows. Undone in _cleanup.
func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skeleton(c)
		if r != null:
			return r
	return null

# Everyone looks at whoever is talking; the speaker looks at the player.
func _on_speaking(who: String) -> void:
	var key := who.to_lower().replace(" (intercom)", "").strip_edges()
	var mc_head := w(MC_EYE)
	for k in _actors.keys():
		var a: SeatActor = _actors[k]
		a.speaking = (k == key)
		if key == "":
			a.look_at_point(w(Vector3(randf_range(-0.8, 0.8), 1.3, randf_range(-1.5, 2.0))), randf_range(0.2, 1.2))
		elif k == key:
			a.look_at_point(mc_head, randf_range(0.2, 0.5))
		elif _heads.has(key):
			a.look_at_point(_heads[key], randf_range(0.15, 0.7))
		else:
			a.look_at_point(w(Vector3(0, 1.3, 0.5)), randf_range(0.1, 0.6))

func _set_up_environment() -> void:
	var envs := get_tree().root.find_children("*", "WorldEnvironment", true, false)
	if envs.size() > 0 and (envs[0] as WorldEnvironment).environment != null:
		_env = (envs[0] as WorldEnvironment).environment
	else:
		var w3 := get_viewport().world_3d
		if w3 != null:
			_env = w3.environment
	if _env == null:
		return
	_env_saved = {"glow": _env.glow_enabled, "ssao": _env.ssao_enabled, "ssil": _env.ssil_enabled, "fog": _env.fog_enabled}
	_env_saved["tonemap"] = _env.tonemap_mode
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.glow_enabled = true
	_env.glow_intensity = 0.8
	_env.glow_bloom = 0.12
	_env.ssao_enabled = true
	_env.ssao_radius = 0.8
	_env.ssao_intensity = 2.0

func _restore_environment() -> void:
	if _env == null:
		return
	_env.glow_enabled = _env_saved.get("glow", false)
	_env.ssao_enabled = _env_saved.get("ssao", false)
	_env.tonemap_mode = _env_saved.get("tonemap", Environment.TONE_MAPPER_LINEAR)
	_env = null

# side: -1 left bench (faces +x), +1 right bench (faces -x), 0 = forward-facing pilot seat
func _sit(parent: Node3D, nm: String, side: int, z: float, model_file: String) -> void:
	var f := Node3D.new()
	f.name = nm
	if side == 0:
		f.position = Vector3(0, 0, z - 0.07)
	else:
		f.position = Vector3(side * 1.27 - side * 0.07, 0, z)
		f.rotation.y = -PI * 0.5 if side < 0 else PI * 0.5
	parent.add_child(f)
	var model := ModelUtil.spawn(model_file)
	if model != null:
		model.rotation.y = PI
		f.add_child(model)
		if not ModelUtil.play(model, "SitIdle"):
			ModelUtil.play(model, "Idle")
		var skel := _find_skeleton(model)
		if skel != null:
			var actor := SeatActor.new()
			actor.name = "SeatActor"
			skel.add_child(actor)
			_actors[nm.to_lower()] = actor
			actor.look_at_point(w(Vector3(0, 1.3, 0.5)))
		_heads[nm.to_lower()] = w(Vector3(f.position.x, 1.22, f.position.z))
		return
	# No model file yet: a simple stand-in so the scene still works.
	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.22
	cm.height = 0.95
	body.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.4, 0.7)
	body.material_override = m
	body.position = Vector3(0, 0.95, 0)
	f.add_child(body)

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
