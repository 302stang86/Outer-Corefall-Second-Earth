class_name TwEbike
extends CharacterBody3D
# Test World only (not stylized yet): a one-rider electric bike in six designs, black with one accent colour.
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
const HUM_RATE := 24000

static var _hum: AudioStreamWAV = null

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
var _audio: AudioStreamPlayer3D
var _hl: SpotLight3D
var _layers := [2, 1]
var _boarded_at := 0

static func spawn(parent: Node, c: Crater, p: Player, color: String, at: Vector3, yaw: float) -> TwEbike:
	var b := TwEbike.new()
	b.crater = c
	b.player = p
	b.color_name = color
	at.y = c.terrain.height_at(at.x, at.z) + 0.05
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
	_audio = AudioStreamPlayer3D.new()
	_audio.stream = hum_stream()
	_audio.unit_size = 4.0
	_audio.max_distance = 35.0
	_audio.volume_db = -60.0
	_audio.position = Vector3(0.0, 0.4, 0.0)
	add_child(_audio)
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

# Temporary motor hum, made in code until the real recording arrives: one seamless second of a low electric tone.
# Every tone is a whole number of cycles per second, so the loop has no click.
static func hum_stream() -> AudioStreamWAV:
	if _hum != null:
		return _hum
	var data := PackedByteArray()
	data.resize(HUM_RATE * 2)
	for i in HUM_RATE:
		var t := TAU * float(i) / float(HUM_RATE)
		var v := sin(110.0 * t) * 0.50 + sin(220.0 * t) * 0.24 + sin(330.0 * t) * 0.11 + sin(660.0 * t) * 0.05 + sin(1320.0 * t) * 0.025
		v *= 0.93 + 0.07 * sin(9.0 * t)
		data.encode_s16(i * 2, int(clampf(v * 0.8, -1.0, 1.0) * 32767.0))
	_hum = AudioStreamWAV.new()
	_hum.format = AudioStreamWAV.FORMAT_16_BITS
	_hum.mix_rate = HUM_RATE
	_hum.data = data
	_hum.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_hum.loop_begin = 0
	_hum.loop_end = HUM_RATE
	return _hum

func _skeleton(model: Node) -> Skeleton3D:
	if model == null:
		return null
	var l := model.find_children("*", "Skeleton3D", true, false)
	return l[0] as Skeleton3D if not l.is_empty() else null

func board() -> void:
	if driver != null or player == null or player.dead or player.riding != null or _seat == null:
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
	_audio.play()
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
	p.y = maxf(crater.terrain.height_at(p.x, p.z), global_position.y) + 0.1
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
	_audio.stop()
	if _hl != null:
		_hl.visible = false
	if _stand != null:
		_stand.visible = true
	_prompt.add_to_group("interactable")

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
	var was := speed
	if throttle > 0.05:
		speed = move_toward(speed, SPEED * throttle, (ACCEL if speed >= 0.0 else BRAKE) * delta)
	elif throttle < -0.05:
		speed = move_toward(speed, 0.0, BRAKE * delta) if speed > 0.05 else move_toward(speed, -BACK, ACCEL * delta)
	else:
		speed = move_toward(speed, 0.0, (COAST if driver != null else BRAKE) * delta)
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
		move_and_slide()
		if is_on_wall():                                     # ran into something: keep only the part that still goes forward
			var real := get_real_velocity()
			speed = clampf(real.x * fwd.x + real.z * fwd.z, -BACK, SPEED)
	var work := clampf((absf(speed) - absf(was)) / maxf(delta, 0.001) / ACCEL, 0.0, 1.0) if throttle != 0.0 else 0.0
	_pull = lerpf(_pull, work, 1.0 - exp(-8.0 * delta))
	_pose(delta, yaw_rate)
	if driver != null:
		_move_rider()
		_sound(delta)
		if _hl != null:
			_hl.visible = _is_dark()
	if global_position.y < crater.terrain.height_at(global_position.x, global_position.z) - 3.0:
		global_position.y = crater.terrain.height_at(global_position.x, global_position.z) + 0.3
		velocity = Vector3.ZERO

# Pitch to the ground under the two wheels, lean into turns, turn the bars and roll the wheels.
func _pose(delta: float, yaw_rate: float) -> void:
	var want := PARK_LEAN
	if driver != null:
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

# The hum: low and quiet at a standstill, higher and a little louder the faster it goes, with a push while accelerating.
func _sound(delta: float) -> void:
	var fast := clampf(absf(speed) / SPEED, 0.0, 1.0)
	_audio.pitch_scale = lerpf(_audio.pitch_scale, 0.75 + 0.85 * fast + 0.15 * _pull, 1.0 - exp(-9.0 * delta))
	var db := -36.0 + 14.0 * sqrt(fast) + 5.0 * _pull
	_audio.volume_db = lerpf(_audio.volume_db, db, 1.0 - exp(-9.0 * delta))

func _is_dark() -> bool:
	var m := get_tree().current_scene
	if m == null:
		return false
	var hv = m.get("hour")
	if hv == null:
		return false
	return float(hv) < WorldData.SUNRISE_HOUR + 0.5 or float(hv) >= WorldData.SUNSET_HOUR - 0.5
