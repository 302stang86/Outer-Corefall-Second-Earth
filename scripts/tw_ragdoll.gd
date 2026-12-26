class_name TwRagdoll
extends Node3D
# Test World only, first prototype: press G and the Main Character goes limp as a ragdoll (physical bones built at run time on the
# character's own skeleton, nothing in the model or rig is changed). The body carries the speed it had, tumbles over the ground and
# buildings, comes to rest, then gets up with the same get-up as the quad crashes. Press G again while down to get up early.
# Not for the real game: the key only works while the Test World is active. One of these sits on the player and one on each person the
# quad throws (Shela, the survivors); a person is held still (riding is set) while down and then gets up the same way.

const _Sfx = preload("res://scripts/tw_sfx.gd")
const MASK_WORLD := 1
const LAYER_BONES := 16

# bone, child bone used for the length (or ""), radius, mass, swing span (degrees), twist span (degrees)
const BONES := [
	["Hips", "", 0.16, 12.0, 30.0, 20.0],
	["Spine", "Chest", 0.14, 8.0, 25.0, 15.0],
	["Chest", "Neck", 0.16, 14.0, 25.0, 15.0],
	["Neck", "Head", 0.06, 1.5, 35.0, 25.0],
	["Head", "", 0.11, 5.0, 40.0, 30.0],
	["UpperArm_L", "ForeArm_L", 0.05, 2.5, 80.0, 40.0],
	["ForeArm_L", "Hand_L", 0.045, 1.5, 70.0, 30.0],
	["UpperArm_R", "ForeArm_R", 0.05, 2.5, 80.0, 40.0],
	["ForeArm_R", "Hand_R", 0.045, 1.5, 70.0, 30.0],
	["Thigh_L", "Shin_L", 0.08, 8.0, 70.0, 30.0],
	["Shin_L", "Foot_L", 0.06, 4.0, 60.0, 20.0],
	["Foot_L", "", 0.07, 1.2, 35.0, 15.0],
	["Thigh_R", "Shin_R", 0.08, 8.0, 70.0, 30.0],
	["Shin_R", "Foot_R", 0.06, 4.0, 60.0, 20.0],
	["Foot_R", "", 0.07, 1.2, 35.0, 15.0],
]

# Knees and elbows (Test World, ChatGPT ragdoll refinement): child bone, parent bone, lowest and highest hinge angle in radians.
# The hinge angle is turned about the axis that is across the bend (worked out from the bones themselves); positive is toward the front of
# the body. Knees bend only backward, elbows only forward; sideways bend and twist are held to a few degrees.
const HINGES := [
	["Shin_L", "Thigh_L", -2.6, 0.05],
	["Shin_R", "Thigh_R", -2.6, 0.05],
	["ForeArm_L", "UpperArm_L", -0.05, 2.6],
	["ForeArm_R", "UpperArm_R", -0.05, 2.6],
]
var _hinge: Array = []         # built from HINGES: [child body, parent body, hinge axis, sideways axis, bone axis, low, high]

var player: Player            # set for the player's ragdoll
var npc: Npc                  # set for a person's ragdoll
var main: Node
var _orig_layers := [0, 0]
var _sk: Skeleton3D
var _sim: PhysicalBoneSimulator3D
var _bodies: Array = []
var _hips: PhysicalBone3D
var _active := false
var _t := 0.0
var _calm := 0.0
var _built := false
var _rolls := 0
var _next_knock := 0.0
var _quad: Node3D = null

func _actor() -> CharacterBody3D:
	return player if player != null else npc

func _model() -> Node3D:
	return player.model if player != null else npc.model

func _holder() -> Node3D:
	return player.model_holder if player != null else npc.model

func _is_down_for_good() -> bool:
	return player != null and player.dead

# A ragdoll for one person the quad has thrown (made the first time they are thrown).
static func for_npc(n: Npc) -> TwRagdoll:
	if n.has_meta("tw_ragdoll"):
		var r0 = n.get_meta("tw_ragdoll")
		if r0 != null and is_instance_valid(r0):
			return r0
	var r := TwRagdoll.new()
	r.npc = n
	n.add_child(r)
	n.set_meta("tw_ragdoll", r)
	return r

static func knock_npc(n: Npc, push: Vector3, quad: Node3D = null) -> bool:
	if n == null or n.gone or n.in_talk:
		return false
	var r := TwRagdoll.for_npc(n)
	if r._active or float(Time.get_ticks_msec()) < r._next_knock:
		return false
	r._start(push, quad)
	return true

static func spawn(m: Node, p: Player) -> TwRagdoll:
	var r := TwRagdoll.new()
	r.main = m
	r.player = p
	m.add_child(r)
	p.set_meta("tw_ragdoll", r)
	return r

# Called by the quad (a severe crash) and by wolves (a bite): knocks the player down as a ragdoll with the given push. Returns false when
# it is not the moment (already down, riding, dead, or knocked down a moment ago).
static func knock(p: Player, push: Vector3, quad: Node3D = null) -> bool:
	if p == null or not p.has_meta("tw_ragdoll"):
		return false
	var r = p.get_meta("tw_ragdoll")
	if r == null or not is_instance_valid(r) or r._active or p.dead or p.riding != null:
		return false
	if float(Time.get_ticks_msec()) < r._next_knock:
		return false
	r._start(push, quad)
	return true

# Same, from a point: pushed away from it.
static func knock_from(p: Player, from: Vector3, speed: float, lift: float) -> bool:
	var d := p.global_position - from
	d.y = 0.0
	d = d.normalized() if d.length() > 0.01 else Vector3.BACK
	return knock(p, d * speed + Vector3(0, lift, 0))

func toggle() -> void:
	if _active:
		if _t > 0.6:
			_recover()
		return
	if player == null or player.dead or player.riding != null:
		main.hud.toast("Ragdoll: get off the quad and stand up first", 3.0)
		return
	_start()

func nm0_fuller(n: String) -> bool:
	return n.begins_with("Thigh") or n.begins_with("Shin") or n.begins_with("Foot") or n.begins_with("UpperArm") or n.begins_with("ForeArm")

func _find_skeleton() -> Skeleton3D:
	var list := _model().find_children("*", "Skeleton3D", true, false)
	return list[0] if not list.is_empty() else null

func _build() -> bool:
	_sk = _find_skeleton()
	if _sk == null or _sk.find_bone("Hips") < 0:
		return false
	_sim = PhysicalBoneSimulator3D.new()
	_sk.add_child(_sim)
	for d in BONES:
		var idx := _sk.find_bone(String(d[0]))
		if idx < 0:
			continue
		var pb := PhysicalBone3D.new()
		pb.bone_name = String(d[0])
		pb.name = "RD_" + String(d[0])
		_sim.add_child(pb)
		var cs := CollisionShape3D.new()
		var r := float(d[2])
		if GameState.test_world_active and nm0_fuller(String(d[0])):
			r *= 1.15      # Test World: the physical legs and arms follow the skin a little more closely so they do not sink into the ground
		var dir := Vector3.ZERO
		var cidx := _sk.find_bone(String(d[1])) if String(d[1]) != "" else -1
		if cidx >= 0:
			dir = _sk.get_bone_global_rest(idx).affine_inverse() * _sk.get_bone_global_rest(cidx).origin
		var nm := String(d[0])
		if dir.length() < 0.06 or (nm in ["Spine", "Chest", "Neck"] and dir.y < 0.5 * dir.length()):
			dir = Vector3(0, 0.2, 0) if nm in ["Spine", "Chest", "Neck"] else Vector3.ZERO
			if nm == "Chest":
				dir = Vector3(0, 0.28, 0)
		if dir.length() > 0.06:
			var cap := CapsuleShape3D.new()
			cap.radius = r
			cap.height = maxf(dir.length(), r * 2.0 + 0.02)
			cs.shape = cap
			var up := dir.normalized()
			var ax := Vector3.UP.cross(up)
			var basis := Basis()
			if ax.length() > 0.001:
				basis = Basis(ax.normalized(), Vector3.UP.angle_to(up))
			cs.transform = Transform3D(basis, dir * 0.5)
		else:
			var sp := SphereShape3D.new()
			sp.radius = r
			cs.shape = sp
			cs.position = Vector3(0, 0.08, 0) if nm == "Head" else (Vector3(0, -0.04, 0.06) if nm.begins_with("Foot") else Vector3.ZERO)
		pb.add_child(cs)
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
		pb.set("joint_constraints/swing_span", float(d[4]))
		pb.set("joint_constraints/twist_span", float(d[5]))
		pb.mass = float(d[3])
		pb.friction = 1.0
		pb.bounce = 0.0
		pb.linear_damp = 0.15
		pb.angular_damp = 2.5
		pb.collision_layer = LAYER_BONES
		pb.collision_mask = MASK_WORLD
		_bodies.append(pb)
		if nm == "Hips":
			_hips = pb
	_hinge.clear()
	for h in HINGES:
		var cb: PhysicalBone3D = null
		var pbn: PhysicalBone3D = null
		for body in _bodies:
			if (body as PhysicalBone3D).bone_name == String(h[0]):
				cb = body
			elif (body as PhysicalBone3D).bone_name == String(h[1]):
				pbn = body
		var ci := _sk.find_bone(String(h[0]))
		var pi := _sk.find_bone(String(h[1]))
		if cb == null or pbn == null or ci < 0 or pi < 0:
			continue
		var dd := _sk.get_bone_global_rest(pi).affine_inverse() * _sk.get_bone_global_rest(ci).origin
		if dd.length() < 0.05:
			continue
		dd = dd.normalized()
		var ha := dd.cross(Vector3(0, 0, 1))
		ha = ha.normalized() if ha.length() > 0.2 else Vector3.RIGHT
		_hinge.append([cb, pbn, ha, dd.cross(ha).normalized(), dd, float(h[2]), float(h[3])])
	return _hips != null

func _start(push := Vector3.INF, quad: Node3D = null) -> void:
	if not _built:
		_built = true
		if not _build():
			main.hud.toast("Ragdoll: could not build the physical bones on this character", 4.0)
			_built = false
			return
	_active = true
	_t = 0.0
	_calm = 0.0
	_rolls = 0
	var a := _actor()
	var v: Vector3 = a.velocity if push == Vector3.INF else push
	_orig_layers = [a.collision_layer, a.collision_mask]
	if player != null:
		player.frozen = true
		player.set_physics_process(false)
	else:
		npc.riding = self                       # their own walking is paused while they are down
		npc.velocity = Vector3.ZERO
	a.collision_layer = 0
	a.collision_mask = 0
	var ap := ModelUtil.find_player(_model()) as AnimationPlayer
	if ap != null:
		ap.active = false
	if v.length() > 12.0:
		v = v.normalized() * 12.0
	_quad = quad
	if _quad != null and is_instance_valid(_quad) and _quad is PhysicsBody3D:
		for b in _bodies:
			(b as PhysicalBone3D).add_collision_exception_with(_quad)      # people thrown off the quad start inside its shape: never push against it
	_sim.physical_bones_start_simulation()
	# the speed they had, plus a little spin so they do not fall as a statue
	await get_tree().physics_frame
	for b in _bodies:
		var pb := b as PhysicalBone3D
		pb.linear_velocity = Vector3(v.x, maxf(v.y, 0.0) + (1.0 if push == Vector3.INF else 0.0), v.z)
		pb.angular_velocity = Vector3(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0), randf_range(-1.5, 1.5)) if pb == _hips else Vector3.ZERO
	if player != null and main != null:
		main.hud.toast("Ragdoll test: G again to get up", 3.0)

func _physics_process(delta: float) -> void:
	if not _active:
		return
	_t += delta
	if GameState.test_world_active:
		_limit_joints()
	_fall_sound(delta)
	# the body's owner (and the player's camera) follow the hips
	_actor().global_position = _hips.global_position - Vector3(0, 0.9, 0)
	if player != null:
		_camera()
	var fast := 0.0
	for b in _bodies:
		fast = maxf(fast, (b as PhysicalBone3D).linear_velocity.length())
	# safety net: if the body ever blows apart (a bone far from the hips, or an enormous speed), stop the simulation and get up where the hips are
	var spread := 0.0
	for b in _bodies:
		spread = maxf(spread, (b as PhysicalBone3D).global_position.distance_to(_hips.global_position))
	if (spread > 2.6 or fast > 45.0) and _t > 0.15:
		for b in _bodies:
			(b as PhysicalBone3D).linear_velocity = Vector3.ZERO
		_recover()
		return
	_calm = _calm + delta if fast < 0.6 else 0.0
	if _is_down_for_good():
		return                                   # a player who has died stays where they fell
	if _calm > 0.8 and _t > 1.0 and _rolls < 2 and not _face_down():
		_roll_over()
	elif (_calm > 0.8 and _t > 1.0) or _t > 5.0:
		_recover()

# One soft thud when the body hits something hard enough (a sudden drop in the hips' speed), a little cloth scuff for smaller tumbles.
var _prev_v := Vector3.ZERO
var _snd_cd := 0.0
func _fall_sound(delta: float) -> void:
	_snd_cd -= delta
	var v := _hips.linear_velocity
	var drop := (_prev_v - v).length()
	_prev_v = v
	if _snd_cd > 0.0 or _t < 0.2:
		return
	if drop > 4.0:
		_snd_cd = 0.5
		var q := PhysicsRayQueryParameters3D.create(_hips.global_position + Vector3(0, 0.3, 0), _hips.global_position + Vector3(0, -1.2, 0), MASK_WORLD)
		var hit := _actor().get_world_3d().direct_space_state.intersect_ray(q)
		var key := "body_grass_thud"
		if not hit.is_empty():
			var col = hit["collider"]
			if col is StaticBody3D and not (col as Node).is_in_group("terrain"):
				key = "body_hard_thud"
		_Sfx.play(self, key, _hips.global_position, minf(0.0, -8.0 + drop), 1.0, 0.3)
	elif drop > 1.6:
		_snd_cd = 0.4
		_Sfx.play(self, "body_roll_rustle", _hips.global_position, -6.0, 1.0, 0.4)

# Keeps knees and elbows bending only the natural way: the angle of each child bone against its parent is read about three axes and any
# part outside its range is pushed back by changing the two bodies' spin (their momentum is kept, nothing is moved).
func _limit_joints() -> void:
	for h in _hinge:
		var c: PhysicalBone3D = h[0]
		var p: PhysicalBone3D = h[1]
		var pbas := p.global_transform.basis.orthonormalized()
		var q := (pbas.inverse() * c.global_transform.basis.orthonormalized()).get_rotation_quaternion()
		if q.w < 0.0:
			q = Quaternion(-q.x, -q.y, -q.z, -q.w)
		var ax := Vector3(q.x, q.y, q.z)
		if ax.length() < 0.00001:
			continue
		var rv := ax.normalized() * (2.0 * acos(clampf(q.w, -1.0, 1.0)))
		var lims := [[h[2], float(h[5]), float(h[6])], [h[3], -0.17, 0.17], [h[4], -0.3, 0.3]]
		for k in lims:
			var axis: Vector3 = k[0]
			var val := rv.dot(axis)
			var err := val - clampf(val, float(k[1]), float(k[2]))
			if absf(err) < 0.005:
				continue
			var aw := pbas * axis
			var rel := (c.angular_velocity - p.angular_velocity).dot(aw)
			var dw := err * 12.0 + (rel if rel * err > 0.0 else 0.0)
			c.angular_velocity -= aw * dw * 0.7
			p.angular_velocity += aw * dw * 0.3

# The camera stays behind the body: the player's own camera code is switched off while down, so the look controls and the pull-in
# near walls and furniture are done here (never closer than 2 m, so it cannot end up inside the head).
func _unhandled_input(event: InputEvent) -> void:
	if player != null and _active and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.yaw -= event.relative.x * player.mouse_sensitivity
		player.pitch = clampf(player.pitch - event.relative.y * player.mouse_sensitivity * (-1.0 if GameSettings.invert_y else 1.0), -1.2, 0.6)

func _camera() -> void:
	if GameSettings.pad_mode:
		var lv := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		lv *= lv.length()
		player.yaw -= lv.x * GameSettings.pad_look * get_physics_process_delta_time()
		player.pitch = clampf(player.pitch - lv.y * GameSettings.pad_look * 0.7 * get_physics_process_delta_time() * (-1.0 if GameSettings.invert_y else 1.0), -1.2, 0.6)
	player.cam_pivot.rotation = Vector3(player.pitch, player.yaw, 0.0)
	player.arm.collision_mask = 0
	var from := player.cam_pivot.global_position
	var back := player.cam_pivot.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + back * 3.4, MASK_WORLD)
	var h := player.get_world_3d().direct_space_state.intersect_ray(q)
	player.arm.spring_length = 3.4 if h.is_empty() else clampf(from.distance_to(h["position"]) - 0.3, 2.0, 3.4)

func _chest() -> PhysicalBone3D:
	for b in _bodies:
		if (b as PhysicalBone3D).bone_name == "Chest":
			return b
	return _hips

# true when the front of the chest points at the ground
func _face_down() -> bool:
	return _chest().global_transform.basis.z.y < -0.35

# Lying on the back or a side: spin the whole body over about its long axis (head to hips) so it lies face down, ready to push up.
func _roll_over() -> void:
	_rolls += 1
	_calm = 0.0
	var head := _hips.global_position
	for b in _bodies:
		if (b as PhysicalBone3D).bone_name == "Head":
			head = (b as PhysicalBone3D).global_position
	var axis := head - _hips.global_position
	if axis.length() < 0.05:
		axis = Vector3.RIGHT
	axis = axis.normalized()
	var w := axis * (6.5 if _chest().global_transform.basis.z.y > 0.0 else -6.5)
	for b in _bodies:
		var pb := b as PhysicalBone3D
		pb.angular_velocity = w
		pb.linear_velocity = w.cross(pb.global_position - _hips.global_position) + Vector3(0, 1.6, 0)

func _recover() -> void:
	if not _active:
		return
	_active = false
	var hp := _hips.global_position
	var head := hp
	for b in _bodies:
		if (b as PhysicalBone3D).bone_name == "Head":
			head = (b as PhysicalBone3D).global_position
	# the pose they are lying in, kept for the get-up to blend out of; the hips are turned back by the same amount the character is about to be turned
	# so that the picture does not jump
	var fwd0 := head - hp
	fwd0.y = 0.0
	var dyaw := 0.0
	if fwd0.length() > 0.05:
		dyaw = atan2(fwd0.x, fwd0.z) - _actor().rotation.y - _holder().rotation.y
	var unturn := Quaternion(Vector3.UP, -dyaw)
	var pre := {}
	for i in _sk.get_bone_count():
		var n := _sk.get_bone_name(i)
		var pp := _sk.get_bone_pose_position(i)
		var qq := _sk.get_bone_pose_rotation(i)
		if n == "Hips":
			pp = unturn * pp
			qq = unturn * qq
		pre[n] = [pp, qq]
	_sim.physical_bones_stop_simulation()
	# stand them where the hips came to rest, on the ground, facing the way the head points
	var space := _actor().get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(hp + Vector3(0, 1.0, 0), hp + Vector3(0, -3.0, 0), MASK_WORLD)
	var hit := space.intersect_ray(q)
	var gp := hp
	if not hit.is_empty():
		gp = hit["position"]
	else:
		gp = hp - Vector3(0, 0.3, 0)
	_actor().global_position = gp + Vector3(0, 0.1, 0)
	_actor().velocity = Vector3.ZERO
	var fwd := head - hp
	fwd.y = 0.0
	if fwd.length() > 0.05:
		_holder().rotation.y = atan2(fwd.x, fwd.z) - _actor().rotation.y
	var ap := ModelUtil.find_player(_model()) as AnimationPlayer
	if ap != null:
		ap.active = true
	var t := TwThrown.new()
	_actor().add_child(t)
	t.begin(_actor(), _holder(), _model(), null, Vector3.ZERO, 0.0, 0.0, Callable(self, "_up"))
	t.pre_pose = pre
	t._state = 2
	t._t = 2.2                       # straight into the get-up
	t.lie_time = 0.0

func _up() -> void:
	if _quad != null and is_instance_valid(_quad) and _quad is PhysicsBody3D:
		for b in _bodies:
			(b as PhysicalBone3D).remove_collision_exception_with(_quad)
	_quad = null
	_next_knock = float(Time.get_ticks_msec()) + 6000.0
	var a := _actor()
	a.collision_layer = int(_orig_layers[0])
	a.collision_mask = int(_orig_layers[1])
	if player != null:
		player.arm.collision_mask = 1
		player.set_physics_process(true)
		player.frozen = false
	else:
		npc.riding = null
