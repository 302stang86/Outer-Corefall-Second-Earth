class_name OpeningScene
extends Cutscene
# Act 1, Scene 0: the shuttle descending to E2, the crash, the voice, the title card.
# Seated crew: hale.glb, park.glb, pilot.glb, lena.glb, dario.glb, mae.glb in assets/models/ (a plain stand-in shows if one is missing).

const ORIGIN := Vector3(0, 4000, 0)         # the cabin is built far above the crater, out of sight of the game world
const MC_EYE := Vector3(-1.05, 1.28, 1.3)
const WIN_EYE := Vector3(-0.75, 1.85, 0.6)   # right at a left-wall porthole
const E1_POS := Vector3(-900, 330, -520)

var stage: Node3D
var ground: Node3D
var cabin_lights: Array = []
var _alarm := false
var _alarm_t := 0.0
var _clock := 0.0
var _hale_head := Vector3(1.2, 1.22, -0.5)
var _park_head := Vector3(1.2, 1.22, 0.6)
var _pilot_head := Vector3(0.6, 1.22, -6.6)
const COCKPIT_CAM := Vector3(-0.2, 1.5, -5.6)   # over the console, looking back at the pilot
const INTERCOM_POINT := Vector3(0.0, 2.2, -1.0)    # where listeners look when the pilot talks
var _glow_mats: Array = []
var _actors := {}        # lower-case name -> SeatActor
var _heads := {}         # lower-case name -> world head position
var _sparks: CPUParticles3D
var _wreck: Node3D
var _built: Dictionary = {}
var _smoke_l: CPUParticles3D
var _smoke_h: CPUParticles3D
var _fires: Node3D        # preview look only
var _fire_t := -1.0       # seconds since the fires started, -1 = not started
var _roots := {}         # lower-case name -> the character's root node
var _models := {}        # lower-case name -> the model node
var _wrecked := false
var _planet_panel: Node3D
var _env: Environment
var _env_saved := {}
const _AudioScript = preload("res://scripts/opening_audio.gd")
var _aud                          # Batch D sound, preview only
const _FaceScript = preload("res://scripts/face_rig.gd")
var _faces := {}                  # lower-case name -> FaceRig (only for characters exported with expressions)
const VOICES_ON := false          # spoken clips are switched off for now; subtitles and timing stay. Set true to hear them again.
var _speaker := ""               # lower-case name of whoever is talking
var _cam_seen := {}
var _shakes := 0
var _flashes := 0
var _crash_started := false
var _black_done := false

func start() -> void:
	begin_scene()
	if ShuttleInterior.new_look:
		_aud = _AudioScript.new()
		add_child(_aud)
		speaking.connect(_aud.on_speaking)
	speaking.connect(_on_speaking)
	_build()
	set_black(1.0)
	await _play()
	if not _ended:
		_end()

# ------------------------------------------------------------------ sound hooks (Batch D; only when the preview look is on)
func _au(m: String) -> void:
	if _aud != null and is_instance_valid(_aud) and not _ended:
		_aud.call(m)

# Batch E: with the preview look on and parental controls filtering swearing, the family-safe wording plays with its voice clip
# (the subtitle waits for the whole clip, never less than before). Otherwise the old line and timing play unchanged.
func _vsay(key: String, clip: float, fam_who: String, fam_text: String, who: String, text: String, hold: float = -1.0) -> void:
	if ShuttleInterior.new_look and _aud != null:      # in the preview the family-safe voices always play, so they can be heard
		var base := hold if hold > 0.0 else 0.9 + 0.028 * fam_text.length()
		if VOICES_ON:
			_au_voice(key)
		await say(fam_who, fam_text, maxf(base, clip + 0.12))
	else:
		await say(who, text, hold)

# Faces (only characters exported from Character Studio with expressions; others are skipped).
func _face_look(key: String, look, speed: float = 9.0) -> void:
	if _faces.has(key):
		_faces[key].set_look(look, speed)

func _face_look_all(look, speed: float = 9.0) -> void:
	for k in _faces.keys():
		_faces[k].set_look(look, speed)

func _au_voice(key: String) -> void:
	if _aud != null and is_instance_valid(_aud) and not _ended:
		_aud.voice(key)

func security_cam(on: bool, cam_name: String = "", tint: float = 1.0) -> void:
	super(on, cam_name, tint)
	if not on or _aud == null:
		return
	var n: int = _cam_seen.get(cam_name, 0) + 1
	_cam_seen[cam_name] = n
	if cam_name.begins_with("CAM 01"):
		if n == 1:
			_au("cut_cabin_first")
		elif n == 2:
			_au("cut_cabin_talk")
	elif cam_name.begins_with("CAM 03"):
		_au("cut_cockpit_first" if n == 1 else "cut_cockpit_warning")
	elif cam_name.begins_with("CAM 05"):
		_au("cut_hull")
	elif cam_name.begins_with("CAM 04"):
		_au("cut_cargo")

func set_glitch(a: float) -> void:
	super(a)
	if _aud != null and not _ended:
		_aud.on_glitch(a)

func shake(amount: float, seconds: float = 0.0) -> void:
	super(amount, seconds)
	if amount > 0.0:
		_shakes += 1
		if _shakes == 1:
			_au("first_shake")
		elif _shakes == 3:
			_au("later_shake")

func flash(color: Color, seconds: float) -> void:
	super(color, seconds)
	_flashes += 1
	if _flashes == 1:
		_au("crash_flash")

func set_black(a: float) -> void:
	super(a)
	if a >= 1.0 and _crash_started and not _black_done:
		_black_done = true
		_au("black_cut")

func title_card(text: String, seconds: float) -> void:
	_au("title_start")
	await super(text, seconds)

func _cleanup() -> void:
	if _aud != null and is_instance_valid(_aud):
		_aud.stop_all()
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
	if not _faces.is_empty():
		var lvl: float = _aud.voice_level() if _aud != null and is_instance_valid(_aud) and not _ended else 0.0
		if not VOICES_ON:      # no clip to follow: flap the jaw while the subtitle is up
			lvl = (0.35 + 0.35 * sin(_clock * 17.0) * sin(_clock * 6.3 + 1.0) + 0.3 * sin(_clock * 9.0)) if _speaker != "" else 0.0
			lvl = clampf(lvl, 0.0, 1.0)
		for k in _faces.keys():
			_faces[k].speak(lvl if k == _speaker else 0.0)
	if _fire_t >= 0.0 and _ok(_fires):
		_fire_t += delta
		var grow := clampf(_fire_t / 2.5, 0.0, 1.0)
		for l in _fires.find_children("FireLight", "OmniLight3D", false, false):
			l.light_energy = grow * (1.1 + 0.5 * sin(_fire_t * 17.0 + l.position.x * 5.0) + 0.3 * sin(_fire_t * 29.0 + l.position.z * 3.0))
	# The crater floor rises toward the window as the shuttle descends.
	ground.position.y = lerp(-260.0, -95.0, clamp(_clock / 75.0, 0.0, 1.0))
	if _planet_panel != null:
		# the planet slowly swells as the shuttle descends
		_planet_panel.scale = Vector3.ONE * lerp(1.0, 1.3, clamp(_clock / 40.0, 0.0, 1.0))
	if _alarm:
		_alarm_t += delta
		var k := 0.5 + 0.5 * sin(_alarm_t * 11.0)
		for l in cabin_lights:
			l.light_color = Color("BD3039") if ShuttleInterior.new_look else Color(1.0, 0.08, 0.05)
			l.light_energy = (0.15 + 1.7 * k) * (0.45 if _wrecked else 1.0) * (1.0 if not _wrecked or randf() > 0.12 else 0.0)
		for gm in _glow_mats:
			gm.emission = Color("BD3039") if ShuttleInterior.new_look else Color(1.0, 0.1, 0.05)
			gm.emission_energy_multiplier = 0.4 + 1.6 * k

# ------------------------------------------------------------------ the script
func _play() -> void:
	# The whole flight is seen through the shuttle's own security cameras: fixed mounts, slow sweeps, a running time stamp.
	security_cam(true, "CAM 01  CABIN")
	shot(w(Vector3(-1.3, 2.28, 3.9)), w(Vector3(0.5, 1.1, -3.7)), 62.0)
	move(w(Vector3(-1.3, 2.28, 3.9)), w(Vector3(-0.4, 1.1, -3.7)), 16.0)
	await fade_to(0.0, 2.5)
	await wait(0.4)
	security_cam(true, "CAM 03  COCKPIT")
	shot(w(Vector3(-1.3, 2.2, -7.9)), w(_pilot_head + Vector3(-0.3, 0.1, 0)), 50.0)
	move(w(Vector3(-1.3, 2.2, -7.9)), w(_pilot_head + Vector3(0.0, 0.1, 0)), 9.0)
	await _vsay("pilot_descent", 7.99, "Pilot (intercom)", "Folks, starting our descent into E2. Local time is whenever. Keep your trays up and your expectations low.", "Pilot (intercom)", "Folks, we are beginning our descent into E2. Local time is whenever you feel like it. Please keep your trays up and your expectations low.")
	# A camera on the outside of the hull: the crater rim glows purple below, E1 hangs in the dark sky.
	security_cam(true, "CAM 05  HULL PORT", 0.12)   # keeps the overlay and scanlines but almost none of the green, so the crater colors show
	shot(w(Vector3(-1.9, 1.3, 0.6)), w(Vector3(-260, -150, -40)), 62.0)
	move(w(Vector3(-1.9, 1.3, 0.6)), w(E1_POS), 7.0)
	await wait(7.0)
	# The black tactical case lashed down at the rear with the bags. No explanation.
	security_cam(true, "CAM 04  CARGO")
	shot(w(Vector3(-0.35, 2.3, -2.2)), w(Vector3(0, 0.3, 3.55)), 38.0)
	move(w(Vector3(0.35, 2.3, -2.2)), w(Vector3(0, 0.3, 3.55)), 5.0)
	await wait(4.0)
	# One slow sweep along the right bench while Hale and Park talk.
	security_cam(true, "CAM 01  CABIN")
	shot(w(Vector3(-1.3, 2.28, 3.9)), w(Vector3(1.2, 1.1, 0.9)), 52.0)
	move(w(Vector3(-1.3, 2.28, 3.9)), w(Vector3(1.2, 1.1, -1.3)), 26.0)
	await _vsay("hale_plan", 6.83, "Hale", "Everyone clear on the plan? We test it, approve it, go home. Nobody says the word weapon.", "Hale", "Everyone clear on the plan? We test it, we approve it, we go home. Nobody says the word weapon.")
	await _vsay("park_joke", 6.29, "Park", "I wasn't gonna say weapon. I was gonna say awesome gun that happens to mine.", "Park", "I wasn't going to say weapon. I was going to say bad ass gun that happens to be for mining.")
	for k in ["lena", "mae", "dario"]:
		_face_look(k, "Laughing", 6.0)
	_face_look("hale", {"MouthFrown": 0.3, "BrowAngry": 0.6, "BrowDown": 0.2})
	await _vsay("hale_park", 1.25, "Hale", "Park!", "Hale", "Park!", 0.9)
	await _vsay("park_mining", 2.35, "Park", "Fine… Mining device.", "Park", "Fine… Mining device.", 1.4)
	for k in ["lena", "mae", "dario", "park"]:
		_face_look(k, "Neutral", 4.0)
	_face_look("hale", {"MouthSmile": 0.3, "BrowUp": 0.1}, 4.0)
	await _vsay("hale_lunch", 3.60, "Hale", "Try not to break it before lunch this time.", "Hale", "Try not to break it before lunch this time.")
	security_cam(true, "CAM 03  COCKPIT")
	shot(w(Vector3(-1.3, 2.2, -7.9)), w(_pilot_head + Vector3(0.0, 0.1, 0)), 50.0)
	move(w(Vector3(-1.3, 2.2, -7.9)), w(_pilot_head + Vector3(-0.25, 0.1, 0)), 4.0)
	if _ok(_smoke_l):
		_smoke_l.emitting = true
	_au("smoke_at_pilot")
	_face_look("hale", "Neutral", 4.0)
	_face_look("pilot", "Worried", 5.0)
	await _vsay("pilot_warning", 2.10, "Pilot", "Oh no! Hang on!", "Pilot", "Oh shit. Everyone hang on!", 1.8)
	# The alarm, the hit, the crash: the feed shakes, tears and dies.
	security_cam(true, "CAM 01  CABIN")
	shot(w(Vector3(-1.3, 2.28, 3.9)), w(Vector3(0.3, 1.1, -3.0)), 62.0)
	_alarm = true
	_crash_started = true
	_face_look_all("Panic", 12.0)
	_au("alarm_on")
	shake(0.012)
	_jolt_crew(0.5)
	await wait(1.3)
	flash(Color("FFF1D6") if ShuttleInterior.new_look else Color(1, 0.4, 0.2), 0.35)
	if _ok(_sparks):
		_sparks.emitting = true
	if _ok(_smoke_h):
		_smoke_h.emitting = true
	if _ok(_fires):
		ShuttleInterior.start_fires(_fires)
		_fire_t = 0.0
	shake(0.06)
	_jolt_crew(1.5)
	spin(0.25, 2.0)
	for i in range(8):
		set_glitch(i / 12.0)
		await wait(0.18)
	shake(0.12)
	spin(-0.35, 1.0)
	_jolt_crew(2.5)
	for i in range(8):
		set_glitch(0.6 + i / 20.0)
		await wait(0.12)
	flash(Color("FFF1D6") if ShuttleInterior.new_look else Color.WHITE, 1.2)
	set_glitch(1.0)
	set_black(1.0)
	shake(0.0)
	_jolt_crew(0.0)
	_wreck_cabin()
	_face_look_all("Asleep", 20.0)
	await wait(0.8)
	# After the crash: no more camera feed. The MC lies in the aisle looking down the cabin: bodies on the floor, smoke, sparks, red light.
	set_glitch(0.0)
	security_cam(false)
	_au("wreck_start")
	shot(w(Vector3(0.15, 0.3, 3.05)), w(Vector3(0, 0.55, -3.0)), 62.0)
	spin(0.0, 0.01)
	spin(0.4, 0.3)
	await wait(0.4)
	move(w(Vector3(0.1, 0.34, 3.0)), w(Vector3(0.05, 0.9, -3.0)), 7.0)
	await fade_to(0.35, 2.0)
	await _vsay("unknown_voice", 3.01, "Unknown voice", "Hey. Stay with me. You okay?", "Unknown voice", "Hey. Hey, stay with me. Are you ok?", 3.5)
	await fade_to(1.0, 1.4)
	if _ok(_sparks):
		_sparks.emitting = false
	_au("before_title")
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
	_built = built
	cabin_lights = built["lights"]
	_glow_mats = built["glow"]
	_sparks = ShuttleInterior.crash_sparks(st)
	_wreck = ShuttleInterior.wreck(st, built)
	_smoke_l = ShuttleInterior.smoke(st, false)
	_smoke_h = ShuttleInterior.smoke(st, true)
	if ShuttleInterior.new_look:
		_fires = ShuttleInterior.fires(st)
	# The people. Left bench: Lena, the MC (no model), Dario. Right bench: Mae, Hale, Park. The pilot flies.
	_sit(st, "Lena", -1, -1.8, "lena")
	_sit(st, "Dario", -1, 2.4, "dario")
	_sit(st, "Mae", 1, -1.8, "mae")
	_sit(st, "Hale", 1, -0.5, "hale")
	_sit(st, "Park", 1, 0.6, "park")
	_sit(st, "Pilot", 0, ShuttleInterior.PILOT_Z, "pilot")
	_heads["pilot"] = Vector3(0.0, 2.2, -1.0)
	_build_outside(st)
	st.position = ORIGIN
	_set_up_environment()

# The crash has happened: everyone is thrown out of their seats onto the floor, the cabin is torn up and full of smoke.
func _wreck_cabin() -> void:
	if _ended:
		return
	_wrecked = true
	ShuttleInterior.apply_crash_look(_built)
	if _ok(_wreck):
		_wreck.visible = true
	if _ok(_smoke_h):
		_smoke_h.emitting = true
	if _ok(_smoke_l):
		_smoke_l.emitting = true
	if _ok(_env):
		_env.fog_enabled = true
		_env.fog_light_color = Color(0.22, 0.17, 0.17)
		_env.fog_density = 0.085
		_env.fog_sky_affect = 0.0
	# name -> [x, z, yaw]
	var spots := {
		"lena": [-0.25, -1.5, 0.15], "mae": [0.25, -2.9, PI - 0.2], "hale": [0.2, -0.1, -0.2],
		"park": [-0.2, 1.2, PI + 0.25], "dario": [0.1, 2.1, 0.1],
	}
	for nm in spots.keys():
		if not _roots.has(nm):
			continue
		var f: Node3D = _roots[nm]
		var a: Array = spots[nm]
		f.position = Vector3(a[0], 0.02, a[1])
		f.rotation = Vector3(0, a[2], 0)
		if _actors.has(nm):
			(_actors[nm] as SeatActor).active = false
		var m: Node = _models[nm]
		ModelUtil.play(m, "Defeated")
		var ap := ModelUtil.find_player(m)
		if ap != null and ap.current_animation != "":
			ap.get_animation(ap.current_animation).loop_mode = Animation.LOOP_NONE
			ap.seek(ap.current_animation_length, true)
	if _actors.has("pilot"):
		(_actors["pilot"] as SeatActor).jolt = 0.0

func _ok(n) -> bool:
	return n != null and is_instance_valid(n) and not _ended

func _jolt_crew(amount: float) -> void:
	if _ended:
		return
	for k in _actors.keys():
		(_actors[k] as SeatActor).jolt = amount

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
	_speaker = key
	var mc_head := w(MC_EYE)
	for k in _actors.keys():
		var a: SeatActor = _actors[k]
		a.speaking = (k == key)
		if key == "":
			a.look_at_point(w(Vector3(randf_range(-0.8, 0.8), 1.3, randf_range(-1.5, 2.0))), randf_range(0.2, 1.2))
		elif k == key and key == "pilot":
			a.look_at_point(w(Vector3(0.6, 1.3, -9.0)), 0.3)
		elif k == key:
			a.look_at_point(mc_head, randf_range(0.2, 0.5))
		elif key == "pilot" and _heads.has(key):
			a.look_at_point(_heads[key], randf_range(0.15, 0.7))
		elif _heads.has(key):
			# look toward the speaker but not all the way round: keeps the neck turn gentle
			var mid := w(Vector3(0, 1.3, 0.5))
			a.look_at_point(mid.lerp(_heads[key], 0.65), randf_range(0.15, 0.7))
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
	_env_saved = {"glow": _env.glow_enabled, "ssao": _env.ssao_enabled, "ssil": _env.ssil_enabled, "fog": _env.fog_enabled, "fog_density": _env.fog_density, "fog_color": _env.fog_light_color, "fog_sky": _env.fog_sky_affect}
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
	_env.fog_enabled = _env_saved.get("fog", false)
	_env.fog_density = _env_saved.get("fog_density", 0.01)
	_env.fog_light_color = _env_saved.get("fog_color", Color(0.518, 0.553, 0.608))
	_env.fog_sky_affect = _env_saved.get("fog_sky", 1.0)
	_env = null

# side: -1 left bench (faces +x), +1 right bench (faces -x), 0 = forward-facing pilot seat
func _sit(parent: Node3D, nm: String, side: int, z: float, model_file: String) -> void:
	var f := Node3D.new()
	f.name = nm
	if side == 0:
		f.position = Vector3(ShuttleInterior.PILOT_X, 0, z - 0.07)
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
		_roots[nm.to_lower()] = f
		_models[nm.to_lower()] = model
		if ShuttleInterior.new_look:
			_dress_crew(model, model_file)
			var rig: Node = _FaceScript.new()
			rig.name = "FaceRig"
			model.add_child(rig)
			if rig.setup(model):
				_faces[nm.to_lower()] = rig
			else:
				rig.queue_free()
		var skel := _find_skeleton(model)
		if skel != null:
			var actor := SeatActor.new()
			actor.name = "SeatActor"
			skel.add_child(actor)
			_actors[nm.to_lower()] = actor
			actor.look_at_point(w(Vector3(0, 1.3, 0.5)))
		_heads[nm.to_lower()] = w(Vector3(f.position.x, 1.22, f.position.z))
		_pilot_head = Vector3(f.position.x, 1.22, f.position.z) if side == 0 else _pilot_head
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

# ------------------------------------------------------------------ crew wardrobe (preview look only)
# The crew models have their old clothes built in. In the preview they get the same equipment pieces the player and the NPCs wear now:
# their skin, eyes, hair and brows stay, the built-in clothes are hidden, and each piece is copied onto the crew member's own skeleton
# (every body and every piece shares one 49 bone skeleton and bind pose).
const CREW_LOOK := {
	"hale": ["male", ["corefall_commander_tunic", "ripstop_multi_pocket_cargo_pants", "black_patrol_boots", "black_duty_belt"]],
	"park": ["male", ["hazard_stripe_mechanic_polo", "colony_mechanic_coverall_bottoms", "steel_toe_industrial_mining_boots"]],
	"pilot": ["male", ["horizon_flight_coverall", "orbital_service_boots"]],
	"dario": ["male", ["colony_raglan_baseball_shirt", "faded_straight_leg_denim_jeans", "brown_field_boots", "brown_field_belt"]],
	"lena": ["female", ["fitted_teal_v_neck_adventure_tee", "slim_fit_cargo_recon_pants", "all_terrain_trail_running_shoes"]],
	"mae": ["female", ["flannel_button_up_work_shirt", "colorblock_cargo_pants", "brown_field_boots", "faded_olive_drab_field_jacket"]],
}
const KEEP_MESH := ["Skin", "Eyes", "Hair", "Brows"]
static var _gear_files := {}      # item id -> {"male": file, "female": file}

static func _gear_index() -> void:
	if not _gear_files.is_empty():
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/equipment/items.json"))
	if d is Dictionary:
		for it in d.get("items", []):
			_gear_files[String(it["id"])] = it["files"]

func _gear_node(file: String) -> Node3D:
	var packed := FileAccess.get_file_as_bytes("res://assets/equipment/" + file)
	if packed.is_empty():
		push_warning("Opening crew: missing equipment file " + file)
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP), ProjectSettings.globalize_path("res://assets/equipment/"), state) != OK:
		push_warning("Opening crew: could not read " + file)
		return null
	var node := doc.generate_scene(state) as Node3D
	for m in node.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat = m.get_active_material(i)
			if mat is BaseMaterial3D and m.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR] != null:
				mat.vertex_color_use_as_albedo = true
			if mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func _dress_crew(model: Node3D, key: String) -> void:
	if not CREW_LOOK.has(key):
		return
	var skel := _find_skeleton(model)
	if skel == null:
		return
	_gear_index()
	var gender: String = CREW_LOOK[key][0]
	for c in skel.get_children():
		if c is MeshInstance3D:
			var keep := false
			for k in KEEP_MESH:
				if String(c.name).begins_with(k):
					keep = true
			if not keep:
				c.visible = false      # the old built-in clothes
	var worn := 0
	for id in CREW_LOOK[key][1]:
		var files: Dictionary = _gear_files.get(id, {})
		if not files.has(gender):
			push_warning("Opening crew: %s has no %s file" % [id, gender])
			continue
		var node := _gear_node(String(files[gender]))
		if node == null:
			continue
		for m in node.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or m.mesh.get_surface_count() == 0:
				continue
			var c := MeshInstance3D.new()
			c.name = m.name
			c.mesh = m.mesh
			c.skin = m.skin
			c.transform = m.transform
			c.material_override = m.material_override
			for i in m.mesh.get_surface_count():
				c.set_surface_override_material(i, m.get_surface_override_material(i))
			c.cast_shadow = m.cast_shadow
			skel.add_child(c)
			c.skeleton = NodePath("..")
		node.free()
		worn += 1
	print("Opening crew: %s dressed in %d of %d pieces" % [key, worn, CREW_LOOK[key][1].size()])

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
	# E1 (it is Earth): painted disc and its small moon
	CraterBackdrop.sky_bodies(st, E1_POS)
	# Crater floor with rims
	ground = Node3D.new()
	ground.position = Vector3(-900, -260, 0)
	st.add_child(ground)
	CraterBackdrop.build(st, ground)
	_planet_panel = CraterBackdrop.painted(st, Vector3(-1.9, 1.3, 0.6), Vector3(-260, -150, -40))
