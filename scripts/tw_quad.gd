class_name TwQuad
extends CharacterBody3D
# Test World only: a drivable two-seat quad bike parked beside the shed.
# E near it: the player gets on and drives (W/S throttle and brake, A/D steer). Shela, when within range, runs over and rides behind.
# Hold Shift (run) while driving for full speed; without it the quad cruises at normal speed. Jump: both riders get off. Front of the quad is +Z, the same way the characters face.

const RANGE := 45.0                 # metres: Shela only answers the call from this close (about 150 ft)
const MAX_FWD := 11.6               # full speed (Shift / the run action held); about 11 m/s once rolling resistance is counted
const CRUISE := 7.5                 # normal driving speed cap (about 7 m/s, roughly 16 mph) without Shift
const BOOST_ACCEL := 1.3            # extra push while Shift is held
const MAX_REV := 4.4                # reverse cap, about 38% of forward
const ACCEL := 7.0
const ROLLING := 1.0                # m/s2 lost to rolling resistance
const ENGINE_BRAKE := 1.3           # extra m/s2 lost when the throttle is released
const PARK_DECEL := 6.0             # an empty quad rolls to a stop
const BRAKE_DECEL := 10.0
const WHEELBASE := 1.3
const WHEEL_R := 0.31
const GRIP_ACCEL := 10.5            # most sideways m/s2 the tyres can give
const GRIP_RATE := 7.0              # how fast sideways speed is pulled back in line when grip is not exceeded
const STOP_ENTER := 0.6             # moving faster than this against the key = brake first
const STOP_EXIT := 0.35             # slower than this = stopped, reverse (or forward) may begin
const IMPACT_MINOR := 0.15 * MAX_FWD    # closing speed into a solid object, as a share of full speed: under 15 percent is just a bump
const IMPACT_NORMAL := 0.35 * MAX_FWD   # 35 percent: a clear accident (riders stay seated)
const IMPACT_SEVERE := 0.75 * MAX_FWD   # 75 percent or more, head on: both riders are thrown off
const TIP_ANGLE := 0.62                 # sideways lean of the ground (radians, about 35 degrees) that tips the quad over
const DUSK_MARGIN := 0.5            # game hours: the lamp comes on this long before sunset and goes off this long after sunrise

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
var _steer := 0.0
var _wheels: Array[Node3D] = []
var _front: Array[Node3D] = []
var _bar: Node3D
var _seat_d: Node3D
var _seat_p: Node3D
var _grip: Array[Node3D] = [null, null]
var _board: Array[Node3D] = [null, null]
var _peg: Array[Node3D] = [null, null]
var _vel := Vector3.ZERO            # ground-plane velocity of the quad (the body is moved by this, so it keeps its momentum)
var _phase := 0                     # 0 normal, 1 braking before a change of direction
var _brake_vis := 0.0
var _light_k := 0.0
var _floor_basis := Basis.IDENTITY
var _pitch := 0.0
var _roll := 0.0
var _jp := 0.0                      # impact jolt springs
var _jv := 0.0
var _prev_lng := 0.0
var _a_long := 0.0
var _yawdot := 0.0
var _hit_cd := 0.0
var _air_t := 0.0
var _fall_v := 0.0
var _flip := 0.0                    # extra roll of the body when it tips over (radians)
var _flip_dir := 0.0
var _flip_target := 0.0
var _flip_state := 0                # 0 upright, 1 tipping over, 2 lying down, 3 being set upright
var _tip_t := 0.0
var _mount_after := false
var _struck := {}                   # people the quad has just hit: instance id -> seconds left before they can be hit again
var _hl: SpotLight3D
var _head_mat: StandardMaterial3D
var _tail_mats: Array[StandardMaterial3D] = []
var _exhaust: CPUParticles3D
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
	_build_lights_and_exhaust()
	_prompt = Interactable.new()
	_prompt.prompt = "Ride the quad"
	_prompt.one_shot = false
	_prompt.position = Vector3(0, 0.9, 0)
	_prompt.on_interact = func(_p): board()
	add_child(_prompt)

# One headlight (night only, driver aboard), two tail lenses that brighten under braking, and a faint exhaust wisp.
func _glow(n: Node, color: Color, energy: float) -> StandardMaterial3D:
	var mi := n as MeshInstance3D
	if mi == null:
		return null
	var m := mi.get_active_material(0) as StandardMaterial3D
	if m == null:
		return null
	var d := m.duplicate() as StandardMaterial3D
	d.emission_enabled = true
	d.emission = color
	d.emission_energy_multiplier = energy
	mi.set_surface_override_material(0, d)
	return d

func _build_lights_and_exhaust() -> void:
	_head_mat = _glow(_model.find_child("headlight_lens", true, false), Color(1.0, 0.95, 0.75), 0.3)
	for n in ["tail_lens_l", "tail_lens_r"]:
		var tm := _glow(_model.find_child(n, true, false), Color(1.0, 0.1, 0.08), 0.5)
		if tm != null:
			_tail_mats.append(tm)
	var hm := _model.find_child("Headlight", true, false) as Node3D
	if hm != null:
		_hl = SpotLight3D.new()
		_hl.spot_range = 40.0
		_hl.spot_angle = 30.0
		_hl.spot_attenuation = 1.2
		_hl.light_energy = 0.0
		_hl.light_color = Color(1.0, 0.95, 0.8)
		_hl.shadow_enabled = false
		_hl.rotation_degrees.x = -5.0
		_hl.visible = false
		hm.add_child(_hl)
	var em := _model.find_child("Exhaust_Tip", true, false) as Node3D
	if em != null:
		var ps := CPUParticles3D.new()
		ps.amount = 10
		ps.lifetime = 0.9
		ps.local_coords = false
		ps.direction = Vector3(0.1, 0.25, 1.0).normalized()
		ps.spread = 12.0
		ps.initial_velocity_min = 0.5
		ps.initial_velocity_max = 0.9
		ps.gravity = Vector3(0.0, 0.3, 0.0)
		ps.scale_amount_min = 0.05
		ps.scale_amount_max = 0.08
		var grow := Curve.new()
		grow.add_point(Vector2(0.0, 0.5))
		grow.add_point(Vector2(1.0, 1.8))
		ps.scale_amount_curve = grow
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 8
		sm.rings = 4
		var pm := StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.vertex_color_use_as_albedo = true
		pm.albedo_color = Color(0.85, 0.86, 0.88)
		sm.material = pm
		ps.mesh = sm
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.0)])
		ps.color_ramp = g
		ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ps.visibility_range_end = 60.0
		ps.emitting = false
		em.add_child(ps)
		_exhaust = ps

func _is_dark() -> bool:
	var m := get_tree().current_scene
	if m == null:
		return false
	var hv = m.get("hour")
	if hv == null:
		return false
	var h := float(hv)
	return h < WorldData.SUNRISE_HOUR + DUSK_MARGIN or h >= WorldData.SUNSET_HOUR - DUSK_MARGIN

func _update_lights(braking: bool, throttling: bool, delta: float) -> void:
	_brake_vis = move_toward(_brake_vis, 1.0 if braking else 0.0, 12.0 * delta)
	for tm in _tail_mats:
		tm.emission_energy_multiplier = lerpf(0.5 if driver != null else 0.25, 3.5, _brake_vis)
	_light_k = move_toward(_light_k, 1.0 if (driver != null and _is_dark()) else 0.0, 6.0 * delta)
	if _hl != null:
		_hl.visible = _light_k > 0.01
		_hl.light_energy = 3.5 * _light_k
	if _head_mat != null:
		_head_mat.emission_energy_multiplier = 0.3 + 2.4 * _light_k
	if _exhaust != null:
		_exhaust.emitting = driver != null
		_exhaust.speed_scale = 1.6 if throttling else 1.0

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
	if _flip_state != 0:
		_try_recover()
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
	_phase = 0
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
# The quad keeps its own velocity. Engine force, braking, rolling resistance and tyre grip change that velocity a little each
# frame; the heading turns with the steering (bicycle model), and sideways grip pulls the velocity back in line with the heading.
# When a turn asks for more sideways force than the tyres give, the rear steps out and the quad drifts, then recovers on its own.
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
	_hit_cd = maxf(_hit_cd - delta, 0.0)
	_update_flip(delta)
	var fwd := global_transform.basis.z
	var left := global_transform.basis.x
	var grounded := is_on_floor()
	var lng := _vel.dot(fwd)
	var lat := _vel.dot(left)
	var gspeed := _vel.length()
	var want := signf(throttle) if absf(throttle) > 0.05 else 0.0
	# Opposite key while moving: brake first, and only start the other direction once nearly stopped and the key is still held.
	if _phase == 0:
		if (want > 0.0 and lng < -STOP_ENTER) or (want < 0.0 and lng > STOP_ENTER):
			_phase = 1
	else:
		var opposing := (want > 0.0 and lng < 0.0) or (want < 0.0 and lng > 0.0)
		if want == 0.0 or not opposing or (gspeed < STOP_EXIT * 1.3 and absf(lng) < STOP_EXIT):
			_phase = 0
	var brake_amt := 0.0
	var drive := 0.0
	if driver != null:
		if _phase == 1:
			brake_amt = 1.0
		else:
			drive = want
	if not grounded:
		brake_amt = 0.0
		drive = 0.0
	var boost := driver != null and Input.is_action_pressed("run")
	var cap_f := MAX_FWD if boost else CRUISE
	if drive > 0.0:
		_vel += fwd * ACCEL * (BOOST_ACCEL if boost else 1.0) * (1.0 - pow(clampf(lng / cap_f, 0.0, 1.0), 3.0)) * absf(throttle) * delta
		if lng > cap_f:
			_vel = _vel.move_toward(Vector3.ZERO, 3.0 * delta)      # let off Shift at full speed: settle back to normal speed
	elif drive < 0.0:
		_vel -= fwd * ACCEL * 0.6 * (1.0 - pow(clampf(-lng / MAX_REV, 0.0, 1.0), 3.0)) * absf(throttle) * delta
	if grounded:
		var dec := ROLLING + BRAKE_DECEL * brake_amt
		if drive == 0.0 and brake_amt == 0.0:
			dec += ENGINE_BRAKE if driver != null else PARK_DECEL
		_vel = _vel.move_toward(Vector3.ZERO, dec * delta)
		# slopes help and hinder; a quad standing still on a gentle slope stays put
		var n := get_floor_normal()
		var g := Vector3(0.0, -9.8, 0.0)
		var along := g - n * g.dot(n)
		along.y = 0.0
		if not (n.y > 0.92 and gspeed < 0.6 and drive == 0.0):
			_vel += along * 0.7 * delta
		# tyre grip: pulls sideways speed back in line, up to a limit that shrinks a little under hard braking
		var cap := GRIP_ACCEL * (1.0 - 0.4 * brake_amt * clampf(gspeed / 6.0, 0.0, 1.0))
		var dv := -_vel.dot(left) * (1.0 - exp(-GRIP_RATE * delta))
		var lim := cap * delta * (0.0 if _flip_state == 1 or _flip_state == 2 else 1.0)
		if _flip_state == 1 or _flip_state == 2:
			_vel = _vel.move_toward(Vector3.ZERO, 1.5 * delta)       # a quad on its side or roof drags harder
		_vel += left * clampf(dv, -lim, lim)
		if drive == 0.0 and brake_amt == 0.0 and _vel.length() < 0.15:
			_vel = Vector3.ZERO
	lng = _vel.dot(fwd)
	lat = _vel.dot(left)
	# steering: tighter when slow, much less lock at speed; wheels turn even when standing still
	var sp := clampf(absf(lng) / MAX_FWD, 0.0, 1.0)
	var lock := 0.55 - 0.483 * sp if sp <= 0.6 else 0.26 - 0.3375 * (sp - 0.6)
	var target := steer_in * lock
	var rate := lerpf(4.5, 2.2, sp) * (1.6 if absf(target) < absf(_steer) else 1.0)
	_steer = move_toward(_steer, target, rate * delta)
	_yawdot = 0.0
	if grounded:
		var slip := absf(atan2(lat, absf(lng) + 0.5))
		var damp := clampf(1.0 - (slip - 0.25) / 0.6, 0.3, 1.0)
		var yaw := clampf(lng * tan(_steer) / WHEELBASE * damp, -2.2, 2.2)
		rotation.y -= yaw * delta
		_yawdot = -yaw
	# move the body
	var vy := velocity.y
	if grounded:
		# follow the slope of the ground, so a rise or a bank at speed launches the quad instead of gluing it down
		var fn := get_floor_normal()
		vy = clampf(-(fn.x * _vel.x + fn.z * _vel.z) / maxf(fn.y, 0.3), -8.0, 8.0) - 0.4
	else:
		vy -= 18.0 * delta
		_air_t += delta
		_fall_v = minf(_fall_v, vy)
	velocity = Vector3(_vel.x, vy, _vel.z)
	move_and_slide()
	if is_on_floor():
		if _air_t > 0.12 and _fall_v < -3.0:
			_jv += clampf(-_fall_v * 0.05, 0.0, 0.6)          # a thump on landing
		# coming down hard while sliding sideways rolls the quad
		var lat_land := _vel.dot(left)
		if _flip_state == 0 and _air_t > 0.35 and absf(lat_land) > 3.2 and _vel.length() > 6.0 and (driver != null or passenger != null):
			_roll_over(-signf(lat_land))
		_air_t = 0.0
		_fall_v = 0.0
	_check_tip(delta, grounded, lat)
	_strike_people(delta)
	# solid hits: the wall takes the closing speed out of the velocity, the harder the hit the more is lost and the more the body jolts
	var impact := 0.0
	var touching := false
	var pre_vel := _vel
	var hit_side := 0.0
	for i in get_slide_collision_count():
		var cn := get_slide_collision(i).get_normal()
		if cn.y > 0.7:
			continue
		var nh := Vector3(cn.x, 0.0, cn.z)
		if nh.length() < 0.01:
			continue
		touching = true
		nh = nh.normalized()
		var vn := _vel.dot(nh)
		if vn < 0.0:
			if -vn > impact:
				impact = -vn
				hit_side = signf(left.dot(nh))
			_vel -= nh * vn * 1.08
	if touching:
		_vel *= maxf(1.0 - 1.2 * delta, 0.0)
	if impact > 1.5 and _hit_cd <= 0.0:
		_hit_cd = 0.35
		_vel *= clampf(1.0 - impact * 0.035, 0.45, 1.0)
		_jv += clampf(impact * 0.05, 0.0, 0.7)
		if impact >= IMPACT_NORMAL:
			rotation.y += clampf(impact * 0.012, 0.0, 0.1) * hit_side      # the nose kicks away from where it hit
		if OS.is_debug_build():
			print("TwQuad impact %.1f m/s (%.0f%% of full speed)%s" % [impact, impact / MAX_FWD * 100.0, "  SEVERE" if impact >= IMPACT_SEVERE else ""])
		if impact >= IMPACT_SEVERE and _flip_state == 0 and (driver != null or passenger != null):
			_hit_cd = 0.8
			_eject(pre_vel, false, 0.0)
	# body motion: follows the ground, dips under braking, squats under power, rolls outward in turns, rocks on a hit
	if grounded:
		var nl := global_transform.basis.inverse() * get_floor_normal()
		_floor_basis = _floor_basis.slerp(Basis(Quaternion(Vector3.UP, nl.normalized())), clampf(8.0 * delta, 0.0, 1.0))
	var a := (lng - _prev_lng) / maxf(delta, 0.0001)
	_prev_lng = lng
	_a_long = lerpf(_a_long, clampf(a, -14.0, 14.0), 1.0 - exp(-8.0 * delta))
	var k := 1.0 - exp(-7.0 * delta)
	_pitch = lerpf(_pitch, clampf(-_a_long * 0.009, -0.06, 0.08), k)
	_roll = lerpf(_roll, clampf(lng * _yawdot * 0.006, -0.08, 0.08), k)
	_jv += (-80.0 * _jp - 8.0 * _jv) * delta
	_jp += _jv * delta
	_tilt.basis = _floor_basis * Basis(Vector3.RIGHT, _pitch + _jp) * Basis(Vector3(0.0, 0.0, 1.0), _roll + _flip)
	if absf(_flip) > 0.001:
		# a tipped quad turns about its middle and is lifted so its side or roof rests on the ground instead of sinking into it
		var piv := Vector3(0.0, 0.45, 0.0)
		var lift := 0.6 * absf(sin(_flip)) + 0.45 * absf(cos(_flip)) - 0.45
		_tilt.position = piv - _tilt.basis * piv + Vector3(0.0, lift, 0.0)
	else:
		_tilt.position = Vector3.ZERO
	for w in _wheels:
		w.rotation.x -= lng / WHEEL_R * delta
	for w in _front:
		w.rotation.y = -_steer
	if _bar != null:
		_bar.rotation.y = -_steer
	_update_lights(brake_amt > 0.5, drive > 0.0 and boost, delta)
	_move_riders()

# ---------------------------------------------------------------- accidents
# Rollover: a sustained sideways lean of the ground, or a very hard sideways slide, tips the quad over. It keeps rolling a moment
# (all the way to its roof when it was going fast), the riders are thrown, and it comes to rest where it stops.
func _check_tip(delta: float, grounded: bool, lat: float) -> void:
	if _flip_state != 0 or not grounded or (driver == null and passenger == null):
		_tip_t = maxf(_tip_t - 2.0 * delta, 0.0)
		return
	var nl := global_transform.basis.inverse() * get_floor_normal()
	var tilt := asin(clampf(nl.x, -1.0, 1.0))
	var sliding := absf(lat) > 5.5 and _vel.length() > 7.0
	if absf(tilt) > TIP_ANGLE or sliding:
		_tip_t += delta
		if _tip_t > 0.25:
			_roll_over(-signf(tilt) if absf(tilt) > TIP_ANGLE else -signf(lat))
	else:
		_tip_t = maxf(_tip_t - 2.0 * delta, 0.0)

func _roll_over(dir: float) -> void:
	if _flip_state != 0 or dir == 0.0:
		return
	var sp := _vel.length()
	_flip_dir = dir
	_flip_target = dir * (PI if sp > 8.5 else PI * 0.5)
	_flip_state = 1
	_tip_t = 0.0
	if OS.is_debug_build():
		print("TwQuad rollover at %.1f m/s" % sp)
	_eject(_vel, true, dir)
	_prompt.prompt = "Set the quad upright"

func _update_flip(delta: float) -> void:
	match _flip_state:
		1:
			var sp := _vel.length()
			_flip = move_toward(_flip, _flip_target, (2.0 + sp * 0.4) * delta)
			if is_equal_approx(_flip, _flip_target):
				_flip_state = 2
		3:
			_flip = move_toward(_flip, 0.0, 3.0 * delta)
			if absf(_flip) < 0.001:
				_flip = 0.0
				_flip_state = 0
				_prompt.prompt = "Ride the quad"
				if _mount_after:
					_mount_after = false
					board()

# Throws both occupied seats off. Each person keeps the speed their seat had at the instant of release (the quad's own velocity, plus
# the sideways swing of the seat in a rollover); the hop, the landing and the slide are worked out by TwThrown.
func _eject(pre: Vector3, rolled: bool, spin: float) -> void:
	var left := global_transform.basis.x
	var sp := Vector2(pre.x, pre.z).length()
	var lift := (1.0 + 0.05 * sp) if rolled else (2.2 + 0.04 * sp)
	var swing := -left * spin * 1.6 if rolled else Vector3.ZERO
	if driver != null:
		var pl := player
		_remove_pose(pl.model)
		pl.collision_layer = _player_layers[0]
		pl.collision_mask = _player_layers[1]
		driver = null
		var t := TwThrown.new()
		t.distance_log = true
		add_child(t)
		t.begin(pl, pl.model_holder, pl.model, self, pre + swing + left * 0.4, lift, 0.8, func(): pl.riding = null)
	if passenger != null:
		var n := passenger
		_remove_pose(n.model)
		n.collision_layer = _shela_layers[0]
		n.collision_mask = _shela_layers[1]
		passenger = null
		var t2 := TwThrown.new()
		t2.distance_log = true
		add_child(t2)
		t2.begin(n, n.model, n.model, self, pre + swing - left * 0.4, lift, 1.0, func(): n.riding = null)
	if shela != null and is_instance_valid(shela):
		shela.ride_to = null
	_phase = 0
	_prompt.add_to_group("interactable")

# A person standing in the way: walked into slowly they are nudged aside, hit at normal speed they are knocked down, hit hard they are
# thrown. Only the people who are not riding; the speed along the line from the quad to them decides it. No damage, no quest effects.
func _strike_people(delta: float) -> void:
	for k in _struck.keys():
		_struck[k] -= delta
		if _struck[k] <= 0.0:
			_struck.erase(k)
	var sp := _vel.length()
	if sp < IMPACT_MINOR or _flip_state == 3:
		return
	var inv := global_transform.affine_inverse()
	for o in get_tree().get_nodes_in_group("npc"):
		var n := o as Npc
		if n == null or n.gone or n.riding != null or n.ride_to == self or n == passenger or n.in_talk:
			continue
		var l := inv * n.global_position
		if absf(l.x) > 0.95 or l.z < -1.45 or l.z > 1.45 or l.y < -0.6 or l.y > 1.3:
			continue
		var id := n.get_instance_id()
		var fresh := not _struck.has(id)
		_struck[id] = 1.5          # one reaction per bump; the clock restarts while they are still touching
		if not fresh:
			continue
		var away := n.global_position - global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.01 else global_transform.basis.z
		var closing := maxf(_vel.dot(away), 0.0)
		if closing < IMPACT_MINOR:
			continue
		if OS.is_debug_build():
			print("TwQuad struck %s at %.1f m/s (%.0f%%)" % [n.npc_name, closing, closing / MAX_FWD * 100.0])
		if closing < IMPACT_NORMAL:
			n.shove(away * 0.9)                        # a stumble out of the way
			continue
		var k := 0.6 if closing < IMPACT_SEVERE else 0.9
		n.riding = self                                # their own walking is paused while they are down
		n.velocity = Vector3.ZERO
		var t := TwThrown.new()
		add_child(t)
		t.begin(n, n.model, n.model, self, _vel * k + away * 1.5, 1.2 + 0.05 * closing, 1.2, func(): n.riding = null)
		_vel *= 0.85 if closing < IMPACT_SEVERE else 0.75

# Interacting with a tipped quad sets it upright where it lies (or on the nearest clear spot), then you get on.
func _try_recover() -> void:
	if _flip_state == 1 or _vel.length() > 0.5:
		_flash("Wait for the quad to stop")
		return
	if _flip_state == 3:
		return
	var space := get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(1.3, 0.9, 2.3)
	var offs: Array[Vector3] = [Vector3.ZERO]
	for r in [0.9, 1.8, 2.7]:
		for a in 8:
			var ang := TAU * float(a) / 8.0
			offs.append(Vector3(cos(ang) * r, 0.0, sin(ang) * r))
	var ex: Array[RID] = [get_rid()]
	var corners: Array[Vector3] = [Vector3(0.6, 0, 1.1), Vector3(-0.6, 0, 1.1), Vector3(0.6, 0, -1.1), Vector3(-0.6, 0, -1.1)]
	for o in offs:
		var p := global_position + o
		p.y = crater.terrain.height_at(p.x, p.z)
		# the ground under the four corners must be about level, and the footprint must be empty
		var b := global_transform.basis
		var level := true
		for c in corners:
			var cp: Vector3 = p + b * c
			if absf(crater.terrain.height_at(cp.x, cp.z) - p.y) > 0.45:
				level = false
		if not level:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.transform = Transform3D(Basis(Vector3.UP, rotation.y), p + Vector3(0.0, 0.62, 0.0))
		q.collision_mask = 1
		q.exclude = ex
		if not space.intersect_shape(q, 1).is_empty():
			continue
		global_position = p + Vector3(0.0, 0.05, 0.0)
		_vel = Vector3.ZERO
		velocity = Vector3.ZERO
		_flip_state = 3
		_mount_after = true
		_flash("Setting the quad upright")
		return
	_flash("No room to set the quad upright here")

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
