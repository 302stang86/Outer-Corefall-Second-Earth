class_name TwEbike
extends CharacterBody3D
# A one-rider electric bike in six designs, black with one accent colour. Painted textures and sounds: ChatGPT ebike_assets_v1.
# E near it: ride. W goes, S brakes (and walks it slowly backwards once stopped), A/D steer, Jump gets off.
# One speed: there is no boost. Faster than running (5 m/s), slower than the quad's normal speed. The front of the bike is +Z.
# It is deliberately simple (not a rigid body like the quad): it follows the ground and only leans for show, so it cannot tip over.

const COLORS := {
	"orange": Color8(240, 108, 24), "red": Color8(204, 34, 38), "blue": Color8(30, 112, 226),
	"yellow": Color8(244, 190, 20), "white": Color8(232, 232, 236), "purple": Color8(126, 62, 204)}
const SPEED := 7.0              # m/s, about 16 mph
const ACCEL := 3.8              # reaches top speed in just under 2 seconds
const COAST := 1.8              # slowing with no key held
const BRAKE := 8.0
const BACK := 1.0               # walking it backwards out of a corner
const WHEELBASE := 1.38
const WHEEL_R := 0.33
const MAX_STEER := 0.6          # radians at walking pace; less at speed
const PARK_LEAN := -0.09        # rests on the kickstand (left side)
const FORK_AXIS := Vector3(0.0, 0.944, -0.33)
const SND := "res://assets/audio/ebike/ebike_%s.wav"
const MOTOR_DB := -4.0          # the recordings are quiet (about -29 dB): these keep the hum slight
const TIRE_DB := -6.0
const WIND_DB := -12.0
const SHOT_DB := -4.0
const STILL := 0.15             # below this the motor is silent: no idle sound

static var _cache := {}

var color_name := "orange"
var crater: Crater
var player: Player
var driver: Node3D
var speed := 0.0                # signed, along the bike's front
var _steer := 0.0
var _lean := PARK_LEAN
var _pull := 0.0                # 0..1, how hard the motor is working
var _tilt: Node3D               # pitch with the ground, then lean; the model hangs under it
var _model: Node3D
var _prompt: Interactable
var _bar: Node3D
var _wheels: Array[Node3D] = []
var _stand: Node3D
var _seat: Node3D
var _grip: Array[Node3D] = [null, null]
var _peg: Array[Node3D] = [null, null]
var _motor: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _tires := {}                # surface name -> looping player
var _surf := {"grass": 0.0, "gravel": 0.0, "dirt": 1.0}
var _ground := "dirt"
var _ground_t := 0.0
var _shots: Array[AudioStreamPlayer3D] = []
var _shot_i := 0
var _brake_cd := 0.0
var _hit_cd := 0.0
var _braking := false
var _fall := 0.0                # downward speed while airborne, for the landing sound
var _head_mat: StandardMaterial3D
var _tail_mat: StandardMaterial3D
var _hl: SpotLight3D
var _layers := [2, 1]
var _boarded_at := 0
var ground_fn := Callable()     # (x, z in world metres) -> ground height; empty in Vespera (the crater's own terrain)
var surface_fn := Callable()    # (x, z) -> "gravel" | "grass" | "dirt" for the tyre sound; empty in Vespera
var npc: Npc                    # Shela riding this bike; it steers itself after the player (see _ai)
var top := SPEED                # top speed (Shela's bike is a little faster than the player's)
var ai_trail := {}              # shared with the rental: {"pts": Array of Vector3, "first": int}, where the player has been
var ai_stuck := false           # set when the AI rider has not moved for a while; the rental then puts her back behind the player
var lead_v := 0.0               # how fast the player is moving (estimate)
var _ai_id := -1
var _ai_stuck_t := 0.0
var _lead_p := Vector3.ZERO
var _npc_layers := [2, 1]
var gate_fn := Callable()       # returns true when this bike may be ridden (Orrery rental); empty = always

static func spawn(parent: Node, c: Crater, p: Player, color: String, at: Vector3, yaw: float, ground := Callable(), surface := Callable(), gate := Callable()) -> TwEbike:
	var b := TwEbike.new()
	b.crater = c
	b.player = p
	b.color_name = color
	b.ground_fn = ground
	b.surface_fn = surface
	b.gate_fn = gate
	at.y = b._h(at.x, at.z) + 0.05
	b.position = at
	b.rotation.y = yaw
	parent.add_child(b)
	return b

# The six designs in a row beside the parked quad, facing the same way.
static func spawn_row(parent: Node, c: Crater, p: Player) -> Array[TwEbike]:
	var out: Array[TwEbike] = []
	var i := 0
	for n in COLORS:
		out.append(spawn(parent, c, p, n, c.shed_center + Vector3(7.0 + 1.3 * i, 0.0, 9.5), 0.0))
		i += 1
	return out

func _h(x: float, z: float) -> float:
	if ground_fn.is_valid():
		return float(ground_fn.call(x, z))
	return crater.terrain.height_at(x, z)

func _surface(x: float, z: float) -> String:
	if surface_fn.is_valid():
		return String(surface_fn.call(x, z))
	if crater.terrain.on_path(Vector2(x, z) / WorldData.FT):
		return "gravel"
	return "grass" if crater.terrain.grass_ok(x, z) else "dirt"

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50.0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.9
	cs.shape = cap
	cs.rotation.x = PI * 0.5            # lying along the bike
	cs.position = Vector3(0.0, 0.3, 0.0)
	add_child(cs)
	_tilt = Node3D.new()
	add_child(_tilt)
	_model = ModelUtil.spawn("tw_ebike")
	if _model == null:
		push_warning("TwEbike: tw_ebike.glb missing")
		queue_free()
		return
	_tilt.add_child(_model)
	_paint(_model, COLORS.get(color_name, COLORS["orange"]))
	_bar = _model.find_child("steer_pivot", true, false) as Node3D
	_stand = _model.find_child("kickstand", true, false) as Node3D
	_seat = _model.find_child("Seat_Driver", true, false) as Node3D
	for n in ["wheel_front", "wheel_rear"]:
		var w := _model.find_child(n, true, false) as Node3D
		if w != null:
			_wheels.append(w)
	for i in 2:
		var s := "l" if i == 0 else "r"
		_grip[i] = _model.find_child("grip_" + s, true, false) as Node3D
		_peg[i] = _model.find_child("peg_" + s, true, false) as Node3D
	var hm := _model.find_child("Headlight", true, false) as Node3D
	if hm != null:
		_hl = SpotLight3D.new()
		_hl.spot_range = 28.0
		_hl.spot_angle = 30.0
		_hl.light_energy = 2.8
		_hl.light_color = Color(1.0, 0.95, 0.8)
		_hl.shadow_enabled = false
		_hl.rotation_degrees = Vector3(-5.0, 180.0, 0.0)    # a spot light shines down -Z; the bike faces +Z
		_hl.visible = false
		hm.add_child(_hl)
	_head_mat = _lamp(_model.find_child("headlight_lens", true, false), Color(1.0, 0.95, 0.75))
	_tail_mat = _lamp(_model.find_child("tail_lens", true, false), Color(1.0, 0.1, 0.08))
	_motor = _speaker("motor_loop", Vector3(0.0, 0.4, 0.0))
	_wind = _speaker("wind_loop", Vector3(0.0, 1.5, 0.0))
	for n in _surf:
		_tires[n] = _speaker("tire_loop" if n == "dirt" else "tire_%s_loop" % n, Vector3(0.0, 0.1, 0.0))
	for k in 4:
		_shots.append(_speaker("", Vector3(0.0, 0.5, 0.0)))
	_prompt = Interactable.new()
	_prompt.prompt = "Ride the e-bike (%s)" % color_name
	_prompt.one_shot = false
	_prompt.position = Vector3(0, 0.8, 0)
	_prompt.on_interact = func(_p): board()
	add_child(_prompt)

# Only the material named "Accent" changes colour; everything else stays black, steel or rubber.
func _paint(n: Node, col: Color) -> void:
	var done := {}
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		if (mi.global_transform.basis.get_scale() * mi.mesh.get_aabb().size).length() < 0.3:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null or mat.resource_name != "Accent":
				continue
			if not done.has(mat):
				var d := mat.duplicate() as StandardMaterial3D
				d.albedo_color = col
				done[mat] = d
			mi.set_surface_override_material(i, done[mat])

func _lamp(n: Node, color: Color) -> StandardMaterial3D:
	var mi := n as MeshInstance3D
	if mi == null or not (mi.get_active_material(0) is StandardMaterial3D):
		return null
	var d := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	d.emission_enabled = true
	d.emission = color
	d.emission_energy_multiplier = 0.15
	mi.set_surface_override_material(0, d)
	return d

static func _sound_file(n: String) -> AudioStream:
	if not _cache.has(n):
		var st: AudioStreamWAV = null
		if ResourceLoader.exists(SND % n):
			st = load(SND % n) as AudioStreamWAV
		if st != null and n.ends_with("_loop"):
			var rate := st.mix_rate
			var frames := int(st.get_length() * float(rate))
			st = st.duplicate() as AudioStreamWAV
			st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			st.loop_begin = 0
			st.loop_end = frames
		_cache[n] = st
	return _cache[n]

func _speaker(n: String, at: Vector3) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	if n != "":
		p.stream = _sound_file(n)
	p.unit_size = 4.0
	p.max_distance = 35.0
	p.volume_db = -80.0
	p.position = at
	add_child(p)
	return p

func _shot(n: String, db := 0.0) -> void:
	var st := _sound_file(n)
	if st == null:
		return
	var p := _shots[_shot_i]
	_shot_i = (_shot_i + 1) % _shots.size()
	p.stream = st
	p.volume_db = SHOT_DB + db
	p.pitch_scale = randf_range(0.96, 1.04)
	p.play()

func _skeleton(model: Node) -> Skeleton3D:
	if model == null:
		return null
	var l := model.find_children("*", "Skeleton3D", true, false)
	return l[0] as Skeleton3D if not l.is_empty() else null

func board() -> void:
	if driver != null or player == null or player.dead or player.riding != null or _seat == null:
		return
	if gate_fn.is_valid() and not bool(gate_fn.call()):
		var sc0 := get_tree().current_scene
		if sc0 != null and sc0.has_method("_say"):
			sc0._say("These e-bikes are for rent. Ask Rhett at the vehicle rental.", 4.0)
		return
	driver = player
	player.riding = self
	_boarded_at = Engine.get_physics_frames()
	_layers = [player.collision_layer, player.collision_mask]
	player.collision_layer = 0
	player.collision_mask = 0
	_prompt.remove_from_group("interactable")
	if _stand != null:
		_stand.visible = false
	if player.model != null:
		ModelUtil.play(player.model, "SitIdle")
	var sk := _skeleton(player.model)
	if sk != null:
		var rp := RidePose.new()
		rp.name = "RidePose"
		rp.lean = 0.5
		rp.knee_out = 0.2
		rp.hips = func(): return _seat.global_transform * Vector3(0.0, 0.1, 0.02)
		rp.hand_l = func(): return _grip[0].global_position
		rp.hand_r = func(): return _grip[1].global_position
		rp.foot_l = func(): return _peg[0].global_transform * Vector3(0.0, 0.08, -0.06)
		rp.foot_r = func(): return _peg[1].global_transform * Vector3(0.0, 0.08, -0.06)
		sk.add_child(rp)
	_start_audio()
	_move_rider()
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("_say"):
		scene._say("Jump to get off", 3.0)

func dismount() -> void:
	if driver == null:
		return
	if player.model != null:
		var sk := _skeleton(player.model)
		if sk != null:
			var rp := sk.get_node_or_null("RidePose")
			if rp != null:
				sk.remove_child(rp)
				rp.queue_free()
	player.riding = null
	player.collision_layer = _layers[0]
	player.collision_mask = _layers[1]
	# step off to the left; if something is in the way, to the right
	var side := global_transform.basis.x
	var p := global_position + side * 1.0
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.8, p + Vector3.UP * 0.8, 1, [get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		p = global_position - side * 1.0
	p.y = maxf(_h(p.x, p.z), global_position.y) + 0.1
	player.global_position = p
	player.velocity = Vector3.ZERO
	var h: Node3D = player.model_holder
	if h != null:
		var sc := h.scale
		var f := h.global_transform.basis.z
		h.global_basis = Basis(Vector3.UP, atan2(f.x, f.z))
		h.scale = sc
	if player.model != null:
		ModelUtil.play(player.model, "Idle")
	driver = null
	speed = 0.0
	_pull = 0.0
	_stop_audio()
	_prompt.add_to_group("interactable")

func _start_audio() -> void:
	_shot("power_on")
	_shot("mount", -4.0)
	_motor.play()
	_wind.play()
	for k in _tires:
		(_tires[k] as AudioStreamPlayer3D).play()

func _stop_audio() -> void:
	for l in [_motor, _wind] + _tires.values():
		l.stop()
		l.volume_db = -80.0
	_shot("dismount", -4.0)
	_shot("power_off")
	_lamps(false, false)
	if _hl != null:
		_hl.visible = false
	if _stand != null:
		_stand.visible = true

# ---------------------------------------------------------------- Shela riding (steered by _ai, placed by _move_npc)
func board_npc(n: Npc) -> void:
	if driver != null or npc != null or _seat == null or n == null:
		return
	npc = n
	top = SPEED * 1.1                # her bike is a little faster, so she can always catch up
	n.riding = self
	_npc_layers = [n.collision_layer, n.collision_mask]
	n.collision_layer = 0
	n.collision_mask = 0
	_prompt.remove_from_group("interactable")
	if _stand != null:
		_stand.visible = false
	ModelUtil.play(n.model, "SitIdle")
	var sk := _skeleton(n.model)
	if sk != null and _grip[0] != null and _grip[1] != null and _peg[0] != null and _peg[1] != null:
		var rp := RidePose.new()
		rp.name = "RidePose"
		rp.lean = 0.5
		rp.knee_out = 0.2
		rp.hips = func(): return _seat.global_transform * Vector3(0.0, 0.1, 0.02)
		rp.hand_l = func(): return _grip[0].global_position
		rp.hand_r = func(): return _grip[1].global_position
		rp.foot_l = func(): return _peg[0].global_transform * Vector3(0.0, 0.08, -0.06)
		rp.foot_r = func(): return _peg[1].global_transform * Vector3(0.0, 0.08, -0.06)
		sk.add_child(rp)
	_start_audio()
	ai_reset()
	_move_npc()

func dismount_npc() -> void:
	if npc == null:
		return
	var n := npc
	var sk := _skeleton(n.model)
	if sk != null:
		for c in sk.get_children():
			if c is RidePose:
				c.queue_free()
	n.riding = null
	n.collision_layer = _npc_layers[0]
	n.collision_mask = _npc_layers[1]
	var side := global_transform.basis.x
	var p := global_position + side * 1.1
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.8, p + Vector3.UP * 0.8, 1, [get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		p = global_position - side * 1.1
	p.y = maxf(_h(p.x, p.z), global_position.y) + 0.1
	n.global_position = p
	n.velocity = Vector3.ZERO
	var m: Node3D = n.model
	if m != null:
		var sc := m.scale
		var f := m.global_transform.basis.z
		f.y = 0.0
		m.global_basis = Basis(Vector3.UP, atan2(f.x, f.z) if f.length() > 0.05 else 0.0)
		m.scale = sc
		ModelUtil.play(m, "Idle")
	npc = null
	top = SPEED
	speed = 0.0
	_pull = 0.0
	_stop_audio()
	_prompt.add_to_group("interactable")

func ai_reset() -> void:
	_ai_id = -1
	_ai_stuck_t = 0.0
	ai_stuck = false

func _move_npc() -> void:
	if _seat == null or npc == null:
		return
	var bq := _tilt.global_transform.basis.orthonormalized()
	npc.global_position = _seat.global_transform * Vector3(0.0, 0.1, 0.02) - bq * Vector3(0.0, 0.94, 0.0)
	var m: Node3D = npc.model
	if m != null:
		var sc := m.scale
		m.global_basis = bq
		m.scale = sc
	npc.velocity = Vector3.ZERO

# The AI rider: follows the player's trail (where the player already got through, so walls and rocks are cleared), keeps pace with the
# player's speed and gains on a gap, slows for sharp turns, and stops short of the player. Returns (throttle, turn).
func _ai(delta: float) -> Vector2:
	var tp := player.global_position
	lead_v = lerpf(lead_v, Vector2(tp.x - _lead_p.x, tp.z - _lead_p.z).length() / maxf(delta, 0.001), 1.0 - exp(-4.0 * delta))
	_lead_p = tp
	var gap := Vector2(tp.x - global_position.x, tp.z - global_position.z).length()
	var aim := tp
	var pts: Array = ai_trail.get("pts", [])
	if gap > 8.0 and not pts.is_empty():
		var first := int(ai_trail.get("first", 0))
		if _ai_id < first or _ai_id >= first + pts.size():
			var bi := 0
			var bd := INF
			for i in pts.size():
				var c: Vector3 = pts[i]
				var dd := Vector2(c.x - global_position.x, c.z - global_position.z).length_squared()
				if dd < bd:
					bd = dd
					bi = i
			_ai_id = first + bi
		var guard := 0
		while guard < 12 and _ai_id - first < pts.size() - 1:
			var cc: Vector3 = pts[_ai_id - first]
			if Vector2(cc.x - global_position.x, cc.z - global_position.z).length() >= 3.0:
				break
			_ai_id += 1
			guard += 1
		aim = pts[_ai_id - first]
	var dv := aim - global_position
	dv.y = 0.0
	var dyaw := wrapf(atan2(dv.x, dv.z) - rotation.y, -PI, PI) if dv.length() > 0.3 else 0.0
	var want := 0.0
	if gap > 4.5:
		want = clampf(lead_v + (gap - 6.0) * 0.9, 1.6, top)
		want *= clampf(1.0 - absf(dyaw) / 1.6, 0.3, 1.0)
	var throttle := want / top
	if gap <= 4.5 and speed > 1.0:
		throttle = -0.6
	if throttle > 0.3 and absf(speed) < 0.4:
		_ai_stuck_t += delta
	else:
		_ai_stuck_t = maxf(_ai_stuck_t - delta, 0.0)
	ai_stuck = _ai_stuck_t > 2.5
	return Vector2(throttle, clampf(-dyaw * 1.8, -1.0, 1.0))

func _physics_process(delta: float) -> void:
	if _model == null:
		return
	if driver != null and (player.dead or player.riding != self):
		dismount()
	var throttle := 0.0
	var turn := 0.0
	if driver != null and not player.frozen:
		if Input.is_action_just_pressed("jump") and Engine.get_physics_frames() > _boarded_at + 2:
			dismount()
		else:
			throttle = Input.get_axis("move_back", "move_forward")
			turn = Input.get_axis("move_left", "move_right")
	elif npc != null and driver == null:
		var ai := _ai(delta)
		throttle = ai.x
		turn = ai.y
	var was := speed
	_brake_cd = maxf(_brake_cd - delta, 0.0)
	_hit_cd = maxf(_hit_cd - delta, 0.0)
	var braking := (driver != null or npc != null) and throttle < -0.05 and speed > 0.5
	if braking and not _braking and speed > 2.0 and is_on_floor() and _brake_cd <= 0.0:
		_shot("brake")
		_brake_cd = 1.0
	_braking = braking
	if throttle > 0.05:
		speed = move_toward(speed, top * throttle, (ACCEL if speed >= 0.0 else BRAKE) * delta)
	elif throttle < -0.05:
		speed = move_toward(speed, 0.0, BRAKE * delta) if speed > 0.05 else move_toward(speed, -BACK, ACCEL * delta)
	else:
		speed = move_toward(speed, 0.0, (COAST if (driver != null or npc != null) else BRAKE) * delta)
	var fast := clampf(absf(speed) / SPEED, 0.0, 1.0)
	_steer = move_toward(_steer, turn * lerpf(MAX_STEER, 0.26, fast), 3.0 * delta)
	var yaw_rate := speed * tan(_steer) / WHEELBASE         # positive = turning right
	rotation.y = wrapf(rotation.y - yaw_rate * delta, -PI, PI)
	var fwd := global_transform.basis.z
	velocity = Vector3(fwd.x * speed, velocity.y, fwd.z * speed)
	if is_on_floor() and velocity.y <= 0.0:
		velocity.y = -0.5
	else:
		velocity.y -= 9.81 * delta
	if driver != null or not is_on_floor() or absf(speed) > 0.01:
		var grounded := is_on_floor()
		if not grounded:
			_fall = maxf(_fall, -velocity.y)
		move_and_slide()
		if is_on_floor() and not grounded:
			if driver != null and _fall > 2.5:
				_shot("landing_heavy" if _fall > 5.0 else "landing_light")
			_fall = 0.0
		if is_on_wall():                                     # ran into something: keep only the part that still goes forward
			var real := get_real_velocity()
			var before := speed
			speed = clampf(real.x * fwd.x + real.z * fwd.z, -BACK, top)
			var lost := absf(before) - absf(speed)
			if driver != null and lost > 1.5 and _hit_cd <= 0.0:
				_shot("impact_medium" if lost > 4.0 else "impact_minor")
				_hit_cd = 0.6
	var work := clampf((absf(speed) - absf(was)) / maxf(delta, 0.001) / ACCEL, 0.0, 1.0) if throttle != 0.0 else 0.0
	_pull = lerpf(_pull, work, 1.0 - exp(-8.0 * delta))
	_pose(delta, yaw_rate)
	if driver != null:
		_move_rider()
	elif npc != null:
		_move_npc()
	if driver != null or npc != null:
		_sound(delta)
		_lamps(true, _braking)
		if _hl != null:
			_hl.visible = _is_dark()
	if global_position.y < _h(global_position.x, global_position.z) - 3.0:
		global_position.y = _h(global_position.x, global_position.z) + 0.3
		velocity = Vector3.ZERO

# Pitch to the ground under the two wheels, lean into turns, turn the bars and roll the wheels.
func _pose(delta: float, yaw_rate: float) -> void:
	var want := PARK_LEAN
	if driver != null or npc != null:
		want = clampf(atan(speed * yaw_rate / 9.81), -0.42, 0.42) if absf(speed) > 0.6 else 0.0
	_lean = lerpf(_lean, want, 1.0 - exp(-7.0 * delta))
	var pitch := 0.0
	if is_on_floor():
		var f := global_transform.basis.z
		var n := get_floor_normal()
		pitch = atan2(f.x * n.x + f.z * n.z, n.y)            # floor normal leaning forward = going downhill
	_tilt.rotation.x = lerp_angle(_tilt.rotation.x, pitch, 1.0 - exp(-10.0 * delta))
	_tilt.rotation.z = _lean
	if _bar != null:
		_bar.basis = Basis(FORK_AXIS.normalized(), -_steer)
	for w in _wheels:
		w.rotate_object_local(Vector3.RIGHT, speed / WHEEL_R * delta)

func _move_rider() -> void:
	if _seat == null:
		return
	var bq := _tilt.global_transform.basis.orthonormalized()
	player.global_position = _seat.global_transform * Vector3(0.0, 0.1, 0.02) - bq * Vector3(0.0, 0.94, 0.0)
	var h: Node3D = player.model_holder
	if h != null:
		var sc := h.scale
		h.global_basis = bq
		h.scale = sc
	player.velocity = Vector3.ZERO

# Headlamp and red rear lamp are on while someone is riding; the rear one brightens under braking.
func _lamps(on: bool, braking: bool) -> void:
	if _head_mat != null:
		_head_mat.emission_energy_multiplier = 2.0 if on else 0.15
	if _tail_mat != null:
		_tail_mat.emission_energy_multiplier = (3.5 if braking else 1.0) if on else 0.15

# The motor hum rises in pitch and a little in volume with speed (silent at a standstill); tyres change with the ground; wind builds.
func _sound(delta: float) -> void:
	var v := absf(speed)
	var fast := clampf(v / SPEED, 0.0, 1.0)
	var ease := 1.0 - exp(-7.0 * delta)
	_motor.pitch_scale = lerpf(_motor.pitch_scale, 0.75 + 0.85 * fast + 0.15 * _pull, ease)
	_level(_motor, MOTOR_DB + 5.0 * sqrt(fast) + 3.0 * _pull, clampf((v - STILL) / 0.8, 0.0, 1.0), ease)
	_ground_t -= delta
	if _ground_t <= 0.0:
		_ground_t = 0.25
		var x := global_position.x
		var z := global_position.z
		_ground = _surface(x, z)
	var roll := clampf((v - STILL) / 4.0, 0.0, 1.0) if is_on_floor() else 0.0
	for n in _tires:
		_surf[n] = move_toward(float(_surf[n]), 1.0 if n == _ground else 0.0, delta * 4.0)
		var p: AudioStreamPlayer3D = _tires[n]
		p.pitch_scale = 0.85 + 0.3 * fast
		_level(p, TIRE_DB, roll * float(_surf[n]), ease)
	_level(_wind, WIND_DB, fast * fast, ease)

# Fades a loop toward `db` scaled by `amount` (0 to 1).
func _level(p: AudioStreamPlayer3D, db: float, amount: float, ease: float) -> void:
	var cur := db_to_linear(p.volume_db)
	var want := db_to_linear(db) * amount
	p.volume_db = linear_to_db(maxf(lerpf(cur, want, ease), 0.0001))

func _is_dark() -> bool:
	var m := get_tree().current_scene
	if m == null:
		return false
	var hv = m.get("hour")
	if hv == null:
		return false
	return float(hv) < WorldData.SUNRISE_HOUR + 0.5 or float(hv) >= WorldData.SUNSET_HOUR - 0.5
