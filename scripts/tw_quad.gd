class_name TwQuad
extends CharacterBody3D
# Test World only: a drivable two-seat quad bike parked beside the shed.
# E near it: the player gets on and drives (W/S throttle and brake, A/D steer). Shela, when within range, runs over and rides behind.
# Jump: both riders get off. Front of the quad is +Z, the same way the characters face.

const RANGE := 45.0                 # metres: Shela only answers the call from this close (about 150 ft)
const MAX_SPEED := 11.0
const REVERSE_SPEED := 3.0
const ACCEL := 6.0
const BRAKE := 12.0
const DRAG := 3.0
const WHEELBASE := 1.3
const MAX_STEER := 0.5
const WHEEL_R := 0.31

var crater: Crater
var player: Player
var shela: Npc
var driver: Node3D
var passenger: Npc
var _call_timer := 0.0
var _pillion_goal := Vector3.ZERO
var _has_goal := false
var _tilt: Node3D
var _model: Node3D
var _prompt: Interactable
var _speed := 0.0
var _steer := 0.0
var _wheels: Array[Node3D] = []
var _front: Array[Node3D] = []
var _bar: Node3D
var _seat_d: Node3D
var _seat_p: Node3D
var _grip: Array[Node3D] = [null, null]
var _board: Array[Node3D] = [null, null]
var _peg: Array[Node3D] = [null, null]
var _player_layers := [2, 1]
var _shela_layers := [4, 1]

static func spawn(parent: Node, c: Crater, p: Player, s: Npc) -> TwQuad:
	var q := TwQuad.new()
	q.crater = c
	q.player = p
	q.shela = s
	var at := c.shed_center + Vector3(9.0, 0.0, 5.0)
	at.y = c.terrain.height_at(at.x, at.z) + 0.05
	q.position = at
	q.rotation.y = 0.6
	parent.add_child(q)
	return q

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.5
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.2, 0.9, 2.2)
	cs.shape = bs
	cs.position = Vector3(0, 0.5, 0)
	add_child(cs)
	_tilt = Node3D.new()
	add_child(_tilt)
	var wrap := Node3D.new()
	wrap.rotation.y = PI            # the model's front is -Z; the quad drives toward +Z
	_tilt.add_child(wrap)
	_model = ModelUtil.spawn("tw_quad_bike")
	if _model == null:
		push_warning("TwQuad: tw_quad_bike.glb missing")
		queue_free()
		return
	wrap.add_child(_model)
	_matte(_model)
	_seat_d = _model.find_child("Seat_Driver", true, false) as Node3D
	_seat_p = _model.find_child("Seat_Passenger", true, false) as Node3D
	_bar = _model.find_child("handlebar_pivot", true, false) as Node3D
	for n in ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]:
		var w := _model.find_child(n, true, false) as Node3D
		if w != null:
			_wheels.append(w)
			if n.begins_with("wheel_f"):
				_front.append(w)
	for i in 2:
		var s := "l" if i == 0 else "r"
		_grip[i] = _model.find_child("grip_" + s, true, false) as Node3D
		_board[i] = _model.find_child("footboard_" + s, true, false) as Node3D
		_peg[i] = _model.find_child("passenger_footpeg_" + s, true, false) as Node3D
	_prompt = Interactable.new()
	_prompt.prompt = "Ride the quad"
	_prompt.one_shot = false
	_prompt.position = Vector3(0, 0.9, 0)
	_prompt.on_interact = func(_p): board()
	add_child(_prompt)

# The painted look is not applied to the quad; this just takes the showroom shine off so it sits in the world.
func _matte(n: Node) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat is StandardMaterial3D:
				var d := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				d.roughness = clampf(d.roughness + 0.22, 0.0, 1.0)
				d.clearcoat_enabled = false
				mi.set_surface_override_material(i, d)

func _skeleton(model: Node) -> Skeleton3D:
	var l := model.find_children("*", "Skeleton3D", true, false)
	return l[0] as Skeleton3D if not l.is_empty() else null

func _wp(n: Node3D, off: Vector3) -> Vector3:
	return n.global_transform * off

# ---------------------------------------------------------------- boarding
func board() -> void:
	if driver != null or player == null or player.dead or _seat_d == null:
		return
	driver = player
	player.riding = self
	_player_layers = [player.collision_layer, player.collision_mask]
	player.collision_layer = 0
	player.collision_mask = 0
	_prompt.remove_from_group("interactable")
	ModelUtil.play(player.model, "SitIdle")
	var sk := _skeleton(player.model)
	if sk != null:
		var rp := RidePose.new()
		rp.name = "RidePose"
		rp.lean = 0.62
		rp.hips = func(): return _wp(_seat_d, Vector3(0, 0.1, 0.03))
		if _grip[0] != null and _grip[1] != null:
			rp.hand_l = func(): return _wp(_grip[0], Vector3.ZERO)
			rp.hand_r = func(): return _wp(_grip[1], Vector3.ZERO)
		if _board[0] != null and _board[1] != null:
			rp.foot_l = func(): return _wp(_board[0], Vector3(0, 0.11, -0.12))
			rp.foot_r = func(): return _wp(_board[1], Vector3(0, 0.11, -0.12))
		sk.add_child(rp)
	# Shela comes only if she is close enough and free.
	if shela != null and is_instance_valid(shela) and not shela.gone and not shela.in_talk and not shela.hostile \
			and shela.global_position.distance_to(global_position) <= RANGE:
		shela.ride_to = self
		_call_timer = 40.0
	_flash("Jump to get off")

func pillion_approach() -> Vector3:
	if _has_goal:
		return _pillion_goal
	return global_position - global_transform.basis.z * 0.5 - global_transform.basis.x * 1.3

# Walkable route for Shela from where she stands to a free spot beside the back seat (left side first, then right, then behind).
# Called by her once when she starts out and again if she gets jammed. Empty when no way through is found.
func route_from(n: Npc, bad: Array[Vector3]) -> PackedVector3Array:
	var ex: Array[RID] = [get_rid(), n.get_rid()]
	var pf := TwPath.new(get_world_3d().direct_space_state, crater.terrain, ex, 1, bad)
	var b := global_transform.basis
	var cands: Array[Vector3] = [
		global_position - b.z * 0.5 - b.x * 1.3,
		global_position - b.z * 0.5 + b.x * 1.3,
		global_position - b.z * 2.3,
		global_position - b.z * 0.5 - b.x * 2.2,
		global_position - b.z * 0.5 + b.x * 2.2]
	for c in cands:
		var path := pf.find(n.global_position, c)
		if not path.is_empty():
			_pillion_goal = c
			_has_goal = true
			return path
	_has_goal = false
	return PackedVector3Array()

func mount_passenger(n: Npc) -> void:
	if passenger != null or driver == null or _seat_p == null:
		return
	passenger = n
	_has_goal = false
	n.ride_to = null
	n.riding = self
	_shela_layers = [n.collision_layer, n.collision_mask]
	n.collision_layer = 0
	n.collision_mask = 0
	ModelUtil.play(n.model, "SitIdle")
	var sk := _skeleton(n.model)
	var dsk := _skeleton(player.model)
	if sk != null and dsk != null:
		var rp := RidePose.new()
		rp.name = "RidePose"
		rp.lean = 0.5
		rp.hips = func(): return _wp(_seat_p, Vector3(0, 0.1, 0.03))
		if _peg[0] != null and _peg[1] != null:
			rp.foot_l = func(): return _wp(_peg[0], Vector3(0, 0.1, 0.0))
			rp.foot_r = func(): return _wp(_peg[1], Vector3(0, 0.1, 0.0))
		# Hands rest on the sides of the driver's waist, measured on the driver's own Spine bone, so they follow whoever is driving.
		var hi := dsk.find_bone("Spine")
		rp.hand_l = func(): return dsk.global_transform * (dsk.get_bone_global_pose(hi).origin + Vector3(0.2, 0.02, 0.05))
		rp.hand_r = func(): return dsk.global_transform * (dsk.get_bone_global_pose(hi).origin + Vector3(-0.2, 0.02, 0.05))
		sk.add_child(rp)

func dismount() -> void:
	var base := global_position
	var left := global_transform.basis.x
	if driver != null:
		_remove_pose(player.model)
		player.riding = null
		player.collision_layer = _player_layers[0]
		player.collision_mask = _player_layers[1]
		var p := base + left * 1.4
		p.y = crater.terrain.height_at(p.x, p.z) + 0.1
		player.global_position = p
		player.velocity = Vector3.ZERO
		ModelUtil.play(player.model, "Idle")
		driver = null
	if passenger != null:
		var n := passenger
		_remove_pose(n.model)
		n.riding = null
		n.collision_layer = _shela_layers[0]
		n.collision_mask = _shela_layers[1]
		var p2 := base - left * 1.4
		p2.y = crater.terrain.height_at(p2.x, p2.z) + 0.1
		n.global_position = p2
		n.velocity = Vector3.ZERO
		ModelUtil.play(n.model, "Idle")
		passenger = null
	if shela != null and is_instance_valid(shela):
		shela.ride_to = null
	_prompt.add_to_group("interactable")

func _remove_pose(model: Node) -> void:
	var sk := _skeleton(model)
	if sk == null:
		return
	for c in sk.get_children():
		if c is RidePose:
			c.queue_free()

func _flash(t: String) -> void:
	var m := get_tree().current_scene
	if m != null and m.has_method("_say"):
		m.call("_say", t, 3.0)

# ---------------------------------------------------------------- driving
func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var steer_in := 0.0
	if driver != null:
		throttle = Input.get_axis("move_back", "move_forward")
		steer_in = Input.get_axis("move_left", "move_right")
		if Input.is_action_just_pressed("jump"):
			dismount()
			throttle = 0.0
			steer_in = 0.0
	# if Shela never gets there (blocked or too far), stop waiting for her
	if shela != null and shela.ride_to == self:
		_call_timer -= delta
		if _call_timer <= 0.0:
			shela.ride_to = null
	if throttle > 0.0:
		_speed = move_toward(_speed, throttle * MAX_SPEED, (BRAKE if _speed < -0.2 else ACCEL) * delta)
	elif throttle < 0.0:
		_speed = move_toward(_speed, throttle * REVERSE_SPEED, (BRAKE if _speed > 0.2 else ACCEL) * delta)
	else:
		_speed = move_toward(_speed, 0.0, DRAG * delta)
	_steer = move_toward(_steer, steer_in * MAX_STEER, 3.5 * delta)
	rotation.y -= clampf(_speed * tan(_steer) / WHEELBASE, -1.9, 1.9) * delta
	var fwd := global_transform.basis.z
	velocity.x = fwd.x * _speed
	velocity.z = fwd.z * _speed
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = -1.0
	move_and_slide()
	var real := get_real_velocity()
	_speed = Vector3(real.x, 0.0, real.z).dot(fwd)
	# the body leans with the ground
	if is_on_floor():
		var nl := global_transform.basis.inverse() * get_floor_normal()
		_tilt.basis = _tilt.basis.slerp(Basis(Quaternion(Vector3.UP, nl.normalized())), clampf(8.0 * delta, 0.0, 1.0))
	for w in _wheels:
		w.rotation.x -= _speed / WHEEL_R * delta
	for w in _front:
		w.rotation.y = -_steer
	if _bar != null:
		_bar.rotation.y = -_steer
	_move_riders()

func _move_riders() -> void:
	var yaw := global_rotation.y
	if driver != null and _seat_d != null:
		player.global_position = _wp(_seat_d, Vector3(0, 0.1, 0.03)) - Vector3(0, 0.94, 0)
		player.model_holder.global_rotation = Vector3(0, yaw, 0)
		player.velocity = Vector3.ZERO
	if passenger != null and _seat_p != null:
		passenger.global_position = _wp(_seat_p, Vector3(0, 0.1, 0.03)) - Vector3(0, 0.94, 0)
		passenger.model.global_rotation = Vector3(0, yaw, 0)
		passenger.velocity = Vector3.ZERO
