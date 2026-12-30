class_name TwQuad
extends RigidBody3D
# Test World only: a drivable two-seat quad bike parked beside the shed.
# E near it: the player gets on and drives (W/S throttle and brake, A/D steer). Shela, when within range, runs over and rides behind.
# Hold Shift (run) while driving for full speed; without it the quad cruises at normal speed. Jump: both riders get off. Front of the quad is +Z, the same way the characters face.
#
# This is a real physics vehicle: a rigid body (mass, centre of mass, inertia) carried on four independent spring-and-damper wheels.
# Every wheel looks at the ground with a few short rays, pushes the body up with its own spring, and pushes along the ground with its own
# tyre force (drive, brake, sideways grip), applied where the tyre touches. Nothing about leaning, bouncing, lifting a wheel or rolling
# over is scripted: it all comes from those forces acting on the body at the wheel positions (weight moves to the outside wheels in a hard
# turn, the inside wheels unload and can lift, a bump during a slide can roll the quad). The earlier kinematic version is kept in git
# (tag quad-kinematic-v1, commit 7e2919c).

const _Sfx = preload("res://scripts/tw_sfx.gd")
const _QAudio = preload("res://scripts/tw_quad_audio.gd")      # layered engine, tire and impact sound (Test World only until Mitchell approves it)
const RANGE := 45.0                 # metres: Shela only answers the call from this close (about 150 ft)
const MAX_FWD := 16.2               # full speed (Shift / the run action held): about 35 mph once drag is counted
const CRUISE := 9.4                 # normal driving speed cap: about 20 mph once drag is counted, without Shift
const BOOST_ACCEL := 1.3            # extra push while Shift is held
const MAX_REV := 4.4                # reverse cap, about 38% of forward
const ACCEL := 7.0                  # engine push, m/s2
const ROLLING := 1.0                # m/s2 lost to rolling resistance
const ENGINE_BRAKE := 1.3           # extra m/s2 lost when the throttle is released
const PARK_DECEL := 6.0             # holding force when empty or standing still (keeps it from creeping on a slope)
const BRAKE_DECEL := 7.5            # braking, m/s2 (the tyres can give about 7.8 on level ground)
const WHEELBASE := 1.3
const WHEEL_R := 0.31
const STOP_ENTER := 0.6             # moving faster than this against the key = brake first
const STOP_EXIT := 0.35             # slower than this = stopped, reverse (or forward) may begin
const IMPACT_MINOR := 0.15 * MAX_FWD    # closing speed into a solid object, as a share of full speed: under 15 percent is just a bump
const IMPACT_NORMAL := 0.35 * MAX_FWD   # 35 percent: a clear accident (riders stay seated)
const IMPACT_SEVERE := 0.75 * MAX_FWD   # 75 percent or more, head on: both riders are thrown off
const DUSK_MARGIN := 0.5            # game hours: the lamp comes on this long before sunset and goes off this long after sunrise

# ---- body and suspension (all tuning in one place)
const EMPTY_MASS := 300.0           # kg
const RIDER_MASS := 70.0            # kg each, added at the seat (this raises the centre of mass, so a loaded quad rolls more easily)
const EMPTY_COM_Y := 0.42           # centre of mass height of the bare quad (m above the ground it stands on)
const SUSP_UP := 0.22               # each wheel can rise this far from its resting spot (bump travel)
const SUSP_DOWN := 0.16             # and drop this far below it (droop, when the ground falls away)
const SPRING_K := 26.0              # spring rate per wheel, as m/s2 pushed per metre of compression (mass-independent)
const SPRING_FREE := SUSP_UP + 9.81 / (4.0 * SPRING_K)   # where the spring is relaxed; the quad sags this much under its own weight
const DAMP_COMP := 1.6              # damping while the spring compresses (1/s)
const DAMP_REB := 2.4               # damping while it extends: more than compression, so a bump gives one or two rebounds, not a pogo
const BUMP_FROM := 0.27             # compression where the rubber bump stop starts to push hard
const BUMP_K := 500.0
const MAX_SPRING_ACCEL := 70.0      # one wheel never pushes harder than this (m/s2), a guard against a bad ground reading
const MU := 0.9                     # sideways tyre grip: most force a tyre gives, as a share of the load on it
const SLIDE_DROP := 0.3             # grip lost once a tyre is properly sliding (so a slide eases off instead of tipping the quad)
const MU_LONG := 1.05               # grip along the tyre (driving and braking); using it up takes sideways grip away
const CORNER := 9.0                 # how quickly sideways force builds with sideways slip (rear tyres get a little more, so it understeers)
const ROLL_UP_DOT := 0.3            # body tilted more than about 72 degrees from upright, with riders on: a rollover, they are thrown
const TIPPED_DOT := 0.6             # lying over like this and still: needs setting upright
const E_KEEP := 0.75                # share of the quad's speed a thrown rider keeps (about 30 ft from a full-speed head-on hit)
const LAUNCH_TIME := 0.9            # standing start with Shift held: the rear wheels spin and throw dirt for this long before they bite
const SPEED_GUARD := 30.0           # numeric safety limits
const SPIN_GUARD := 14.0

var crater: Crater
var player: Player
var shela: Npc
var driver: Node3D
var passenger: Npc
var _call_timer := 0.0
var _pillion_goal := Vector3.ZERO
var _has_goal := false
var _model: Node3D
var _prompt: Interactable
var _main: Node
var _steer := 0.0
var _wheels: Array[Node3D] = []
var _bar: Node3D
var _seat_d: Node3D
var _seat_p: Node3D
var _grip: Array[Node3D] = [null, null]
var _board: Array[Node3D] = [null, null]
var _peg: Array[Node3D] = [null, null]
var _phase := 0                     # 0 normal, 1 braking before a change of direction
var _brake_vis := 0.0
var _light_k := 0.0
var _hit_cd := 0.0
var _roll_t := 0.0
var _tipped := false
var _wheels_on := true
var _mass_key := -1
var _mount_after := false
var _struck := {}                   # people the quad has just hit: instance id -> seconds left before they can be hit again
var _hl: SpotLight3D
var _head_mat: StandardMaterial3D
var _tail_mats: Array[StandardMaterial3D] = []
var _exhaust: CPUParticles3D
var _player_layers := [2, 1]
var _shela_layers := [4, 1]
# wheels: index 0 front left, 1 front right, 2 rear left, 3 rear right (left is +X)
var _wl: Array[Vector3] = []        # wheel centre at rest, in the body's own space
var _hp: Array[Vector3] = []        # suspension top (where each wheel's rays start)
var _rest_rel: Array[Basis] = []
var _wg: Array[bool] = [false, false, false, false]
var _wd: Array[float] = [0.22, 0.22, 0.22, 0.22]    # wheel centre distance below the suspension top
var _wdv: Array[float] = [0.22, 0.22, 0.22, 0.22]   # the same, smoothed for drawing
var _wn: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
var _wc: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _wcomp: Array[float] = [-99.0, -99.0, -99.0, -99.0]
var _wspin: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _wrate: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _ray_offs: Array[float] = [0.0, 0.25, -0.25]
var _rq: PhysicsRayQueryParameters3D
var _ex: Array[RID] = []
var _hist: Array[Vector3] = []      # recent velocities, to know how fast we were going just before a hit
var _impact := 0.0
var _impact_what := ""          # what the hardest hit was against (printed with the impact line in the editor)
var _impact_pre := Vector3.ZERO
var _impact_side := 0.0
var _lift_prev := 0
var _launch_t := 0.0
var _launch_ready := true
var _dirt: Array[CPUParticles3D] = []
var _audio: Node3D = null

# Hurley's quad (Act 1 decision): in the real game it stays parked and cannot be ridden until Act 1 is finished (flag "act1_done").
# The Test World start (GameState.test_play) always lets you ride it.
static func is_locked() -> bool:
	# Dec 29: the quad starts broken. The parts come from a quest in crater 2, which sets the flag quad_repaired.
	# (Test World: F9 flips the flag so driving can still be tried.)
	if GameState.test_play:
		return false              # the Test World quad is always rideable: the parts quest does not apply there (Mitchell, Dec 29)
	return not bool(GameState.get_flag("quad_repaired"))

static func spawn(parent: Node, c: Crater, p: Player, s: Npc) -> TwQuad:
	var q := TwQuad.new()
	q._main = parent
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
	contact_monitor = true
	max_contacts_reported = 8
	can_sleep = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.02
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.7
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	mass = EMPTY_MASS
	center_of_mass = Vector3(0.0, EMPTY_COM_Y, 0.0)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	pm.bounce = 0.05
	physics_material_override = pm
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.2, 0.72, 2.2)
	cs.shape = bs
	cs.position = Vector3(0, 0.64, 0)       # underside 0.28 m above the ground, so the wheels carry the quad until it bottoms out
	add_child(cs)
	var wrap := Node3D.new()
	wrap.rotation.y = PI            # the model's front is -Z; the quad drives toward +Z
	add_child(wrap)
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
	var inv := global_transform.affine_inverse()
	var inv_b := global_transform.basis.orthonormalized().inverse()
	for n in ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]:
		var w := _model.find_child(n, true, false) as Node3D
		if w == null:
			push_warning("TwQuad: wheel node %s missing" % n)
			queue_free()
			return
		_wheels.append(w)
		var wc: Vector3 = inv * w.global_position
		_wl.append(wc)
		_hp.append(wc + Vector3(0.0, SUSP_UP, 0.0))
		_rest_rel.append(inv_b * w.global_transform.basis)
	for i in 2:
		var s := "l" if i == 0 else "r"
		_grip[i] = _model.find_child("grip_" + s, true, false) as Node3D
		_board[i] = _model.find_child("footboard_" + s, true, false) as Node3D
		_peg[i] = _model.find_child("passenger_footpeg_" + s, true, false) as Node3D
	for k in 2:
		_dirt.append(_make_dirt(_wl[2 + k]))
	_ex = [get_rid()]
	_rq = PhysicsRayQueryParameters3D.new()
	_rq.collision_mask = 1
	_rq.exclude = _ex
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
		# bolts, levers and lamps are too small for their shadows to be seen, and each one costs a draw in every shadow pass
		if (mi.global_transform.basis.get_scale() * mi.mesh.get_aabb().size).length() < 0.34:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	if is_locked():
		if _main != null and _main.has_method("_say"):
			_main._say("Needs repairs.", 3.0)
		return
	if _tipped:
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
		_stand_upright(player.model_holder)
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
		_stand_upright(n.model)
		ModelUtil.play(n.model, "Idle")
		passenger = null
	if shela != null and is_instance_valid(shela):
		shela.ride_to = null
	_phase = 0
	_prompt.add_to_group("interactable")

# While riding, the person is tilted with the quad. Whenever they leave it (thrown, rolled off, or getting off) they are stood
# back upright first, keeping only the way they were facing; otherwise they would land and walk away lying on their side.
func _stand_upright(n: Node3D) -> void:
	if n == null:
		return
	var sc := n.scale
	var f := n.global_transform.basis.z
	f.y = 0.0
	var yaw := atan2(f.x, f.z) if f.length() > 0.05 else 0.0
	n.global_basis = Basis(Vector3.UP, yaw)
	n.scale = sc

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


# Dirt thrown back by a spinning rear wheel (standing start with Shift held).
func _make_dirt(wheel_local: Vector3) -> CPUParticles3D:
	var ps := CPUParticles3D.new()
	ps.position = Vector3(wheel_local.x, 0.08, wheel_local.z - 0.25)
	ps.amount = 28
	ps.lifetime = 0.8
	ps.local_coords = false
	ps.direction = Vector3(0.0, 0.7, -1.0).normalized()
	ps.spread = 22.0
	ps.initial_velocity_min = 2.5
	ps.initial_velocity_max = 5.5
	ps.gravity = Vector3(0.0, -9.8, 0.0)
	ps.scale_amount_min = 0.04
	ps.scale_amount_max = 0.10
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.36, 0.27, 0.18)
	pm.roughness = 1.0
	sm.material = pm
	ps.mesh = sm
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ps.visibility_range_end = 60.0
	ps.emitting = false
	add_child(ps)
	return ps

# ---------------------------------------------------------------- mass
# Riders add weight at their seats, which also raises the centre of mass.
func _update_mass() -> void:
	var key := (1 if driver != null else 0) + (2 if passenger != null else 0)
	if key == _mass_key:
		return
	_mass_key = key
	var m := EMPTY_MASS
	var moment := Vector3(0.0, EMPTY_COM_Y, 0.0) * EMPTY_MASS
	if driver != null and _seat_d != null:
		m += RIDER_MASS
		moment += (to_local(_seat_d.global_position) + Vector3(0.0, 0.05, 0.0)) * RIDER_MASS
	if passenger != null and _seat_p != null:
		m += RIDER_MASS
		moment += (to_local(_seat_p.global_position) + Vector3(0.0, 0.05, 0.0)) * RIDER_MASS
	mass = m
	center_of_mass = moment / m

# ---------------------------------------------------------------- driving
# Throttle, brake and steering only decide the tyre forces. Where the quad goes after that (how it leans, lifts a wheel, slides or rolls)
# is whatever the forces on the rigid body add up to.
func _physics_process(delta: float) -> void:
	if _wheels.size() < 4 or _dirt.size() < 2:
		return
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
	_update_mass()
	var xf := global_transform
	var bas := xf.basis.orthonormalized()
	var up := bas.y
	var fwd := bas.z
	var lin := linear_velocity
	var ang := angular_velocity
	if lin.length() > SPEED_GUARD or not lin.is_finite():
		lin = lin.normalized() * SPEED_GUARD if lin.is_finite() else Vector3.ZERO
		linear_velocity = lin
	if ang.length() > SPIN_GUARD or not ang.is_finite():
		ang = ang.normalized() * SPIN_GUARD if ang.is_finite() else Vector3.ZERO
		angular_velocity = ang
	_hist.push_back(lin)
	if _hist.size() > 5:
		_hist.pop_front()
	var lng := lin.dot(fwd)
	var gspeed := Vector2(lin.x, lin.z).length()
	_tipped = up.y < TIPPED_DOT
	_wheels_on = up.y > (0.35 if _wheels_on else 0.55)
	if _prompt != null and driver == null:
		if not _prompt.is_in_group("interactable"):
			_prompt.add_to_group("interactable")
	var want_prompt := "Set the quad upright" if (_tipped and driver == null) else "Ride the quad"
	if is_locked():
		want_prompt = "Needs repairs"
	if _prompt != null and _prompt.prompt != want_prompt:
		_prompt.prompt = want_prompt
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
	# Boost (and the wheelspin launch) is Shift on the keyboard, or on the Xbox pad either a click of the left stick or the right trigger
	# (the right trigger does nothing else while riding, and it is far easier to hold while steering with the left stick).
	var boost := driver != null and (Input.is_action_pressed("run") or (GameSettings.pad_mode and Input.is_action_pressed("pad_attack")))
	var cap_f := MAX_FWD if boost else CRUISE
	var a_cmd := 0.0
	if drive > 0.0:
		a_cmd = ACCEL * (BOOST_ACCEL if boost else 1.0) * (1.0 - pow(clampf(lng / cap_f, 0.0, 1.0), 3.0)) * absf(throttle)
		if lng > cap_f:
			a_cmd = -3.0                                  # let off Shift at full speed: settle back to normal speed
	elif drive < 0.0:
		a_cmd = -ACCEL * 0.6 * (1.0 - pow(clampf(-lng / MAX_REV, 0.0, 1.0), 3.0)) * absf(throttle)
	var hold := 0.0
	if drive == 0.0 and brake_amt == 0.0:
		hold = ENGINE_BRAKE if (driver != null and gspeed > 0.3) else PARK_DECEL
	# steering: tighter when slow, much less lock at speed; wheels turn even when standing still
	var sp := clampf(absf(lng) / MAX_FWD, 0.0, 1.0)
	var lock := 0.55 - 0.483 * sp if sp <= 0.6 else 0.26 - 0.0625 * (sp - 0.6)
	var target := steer_in * lock
	var rate := lerpf(4.5, 2.2, sp) * (1.6 if absf(target) < absf(_steer) else 1.0)
	_steer = move_toward(_steer, target, rate * delta)
	# standing start with Shift held: the rear wheels spin and throw dirt, then bite
	if boost and drive > 0.0 and lng < 5.0:
		if _launch_ready and gspeed < 1.5:
			_launch_t = LAUNCH_TIME
			_launch_ready = false
		_launch_t = maxf(_launch_t - delta, 0.0)
	else:
		_launch_t = 0.0
		if gspeed < 0.8:
			_launch_ready = true
	var bite := 1.0 - _launch_t / LAUNCH_TIME           # 0 at the start of the spin, 1 when the tyres grip
	# wheels and tyre forces
	var lifted := 0
	var a_crate := 0.0          # sound only: hardest suspension squeeze and sideways slip this frame
	var a_slip := 0.0
	if _wheels_on:
		_cast_wheels(xf, up, fwd)
		var com_w: Vector3 = xf * center_of_mass
		var m := mass
		var f_drive := m * a_cmd
		var res_per := m * (ROLLING + BRAKE_DECEL * brake_amt + hold) * 0.25
		for i in 4:
			if not _wg[i]:
				_wcomp[i] = -99.0
				lifted += 1
				_wrate[i] *= exp(-1.2 * delta)
				continue
			var n: Vector3 = _wn[i]
			var cp: Vector3 = _wc[i]
			# the spring (and its damper) pushes the body up from the top of this wheel's suspension
			var comp: float = SPRING_FREE - _wd[i]
			var crate := 0.0
			if _wcomp[i] > -50.0:
				crate = clampf((comp - _wcomp[i]) / maxf(delta, 0.0001), -6.0, 6.0)
			_wcomp[i] = comp
			a_crate = maxf(a_crate, crate)
			var acc := SPRING_K * comp
			if comp > BUMP_FROM:
				acc += BUMP_K * (comp - BUMP_FROM)
			acc += (DAMP_COMP if crate > 0.0 else DAMP_REB) * crate      # the damper resists the motion: it adds to the push while squeezing and takes away while extending
			acc = clampf(acc, 0.0, MAX_SPRING_ACCEL)
			var fs := m * acc
			apply_force(up * fs, xf * _hp[i] - xf.origin)
			# the tyre: drive on the rear wheels, braking and rolling drag on all four, sideways grip from the slip
			var wf := fwd
			if i < 2:
				wf = Basis(up, -_steer) * fwd
			var fl := wf - n * wf.dot(n)
			if fl.length() < 0.05:
				continue
			var f := fl.normalized()
			var l := n.cross(f)
			var v := lin + ang.cross(cp - com_w)
			var vf := v.dot(f)
			var vl := v.dot(l)
			_wrate[i] = vf / WHEEL_R
			if i >= 2 and _launch_t > 0.0:
				_wrate[i] = maxf(vf / WHEEL_R, 0.0) + 30.0 * (1.0 - bite)
			var lim_x := MU_LONG * fs
			var fx := 0.0
			if i >= 2:
				fx += f_drive * 0.5
			fx -= res_per * clampf(vf / 0.3, -1.0, 1.0)
			var tr := 1.0
			if i >= 2 and _launch_t > 0.0:
				tr = 0.45 + 0.55 * bite                  # spinning tyres push with less than full grip
			fx = clampf(fx, -lim_x * tr, lim_x * tr)
			var used := fx / maxf(lim_x, 0.001)
			var lat_lim := MU * fs * sqrt(maxf(1.0 - used * used, 0.0))
			if i >= 2 and _launch_t > 0.0:
				lat_lim *= 0.7 + 0.3 * bite
			var stiff := CORNER * (1.25 if i >= 2 else 1.0)
			var slip := vl / maxf(absf(vf), 2.0)
			a_slip = maxf(a_slip, absf(slip))
			var gmag := minf(absf(slip) * stiff, 1.0) * (1.0 - SLIDE_DROP * clampf((absf(slip) - 0.15) / 0.45, 0.0, 1.0))
			var fs_lat := -signf(slip) * gmag * lat_lim
			apply_force(f * fx + l * fs_lat, cp - xf.origin)
	else:
		for i in 4:
			_wg[i] = false
			_wcomp[i] = -99.0
			lifted += 1
	if OS.is_debug_build() and lifted != _lift_prev and (driver != null or lin.length() > 3.0):
		if lifted > 0 or _lift_prev > 0:
			print("TwQuad wheels off the ground: %d (speed %.1f m/s)" % [lifted, lin.length()])
		_lift_prev = lifted
	# drawing: each wheel sits where its spring puts it, steers and spins
	var bq := bas
	for i in 4:
		if _wg[i]:
			_wdv[i] = _wd[i]
		else:
			_wdv[i] = move_toward(_wdv[i], SUSP_UP + SUSP_DOWN, 1.8 * delta)
		_wspin[i] += _wrate[i] * delta
		var psi := -_steer if i < 2 else 0.0
		var wb := bq * Basis(Vector3.UP, psi) * Basis(Vector3.RIGHT, _wspin[i]) * _rest_rel[i]
		_wheels[i].global_transform = Transform3D(wb, xf * _hp[i] - up * _wdv[i])
	if _bar != null:
		_bar.rotation.y = -_steer
	for k in 2:
		_dirt[k].emitting = _launch_t > 0.0 and _wg[2 + k]
	if _audio == null:      # made here, not in _ready (the quad is built before the Test World flag is set); same sounds in the real game
		_audio = _QAudio.new()
		add_child(_audio)
		_audio.setup(self)
	if _audio != null:
		_audio.tick(delta, driver != null, throttle, lng, gspeed, 4 - lifted, a_slip, brake_amt > 0.3, _launch_t > 0.0, a_crate, lin.y, fwd.y)
	# solid hits (read in _integrate_forces)
	if _impact > 1.5 and _hit_cd <= 0.0:
		_hit_cd = 0.35
		if OS.is_debug_build():
			print("TwQuad impact %.1f m/s (%.0f%% of full speed)%s  against %s" % [_impact, _impact / MAX_FWD * 100.0, "  SEVERE" if _impact >= IMPACT_SEVERE else "", _impact_what])
		if _audio != null:
			_audio.impact(_impact, _impact_what)
		elif _impact < IMPACT_SEVERE:
			_Sfx.play(self, "quad_minor_bump", global_position, -6.0 + minf(_impact, 6.0), 1.0, 0.4)
		else:
			_Sfx.play(self, "quad_severe_impact", global_position, 2.0, 1.0, 0.6)
		if _impact >= IMPACT_SEVERE and (driver != null or passenger != null):
			_hit_cd = 0.8
			_eject(false, Vector3(_impact_pre.x, 0.0, _impact_pre.z))
	_impact = 0.0
	_check_rollover(delta)
	_strike_people(delta, lin)
	_update_lights(brake_amt > 0.5, drive > 0.0 and boost, delta)
	_move_riders()

# Each wheel finds the ground with three short rays (under it, and a little ahead and behind), so it rides up kerbs and rocks instead of
# sinking in until its centre arrives. The result is how far the wheel centre sits below the top of its suspension, and the ground there.
func _cast_wheels(xf: Transform3D, up: Vector3, fwd: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var dmax := SUSP_UP + SUSP_DOWN
	var reach := dmax + WHEEL_R + 0.05
	var down := -up
	for i in 4:
		var hp: Vector3 = xf * _hp[i]
		var best := 1.0e9
		var bp := Vector3.ZERO
		var bn := Vector3.UP
		for k in 3:
			var s: float = _ray_offs[k]
			var from: Vector3 = hp + fwd * s
			_rq.from = from
			_rq.to = from + down * reach
			var hit: Dictionary = space.intersect_ray(_rq)
			if hit.is_empty():
				continue
			var hn: Vector3 = hit["normal"]
			if hn.y < 0.3:
				continue                                  # a wall face is not ground
			var pos: Vector3 = hit["position"]
			var h: float = (from - pos).dot(up)
			var d: float = h - sqrt(maxf(WHEEL_R * WHEEL_R - s * s, 0.0))
			if d < best:
				best = d
				bp = pos
				bn = hn
		if best <= dmax:
			_wg[i] = true
			_wd[i] = maxf(best, 0.0)
			_wc[i] = bp
			_wn[i] = bn
		else:
			_wg[i] = false

# ---------------------------------------------------------------- accidents
# Hits: the physics engine stops the body against the wall. Here we only measure how fast we were closing on it just before.
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var cnt := state.get_contact_count()
	if cnt == 0 or _hist.is_empty():
		return
	var pre := Vector3.ZERO
	for v in _hist:
		if Vector2(v.x, v.z).length() > Vector2(pre.x, pre.z).length():
			pre = v
	var origin := state.transform.origin
	for i in cnt:
		var cn: Vector3 = state.get_contact_local_normal(i)
		var cpos: Vector3 = state.get_contact_local_position(i)
		if cn.dot(origin - cpos) < 0.0:
			cn = -cn                                      # make it point out of the wall, toward the quad
		if cn.y > 0.4:
			continue                                      # ground, a bump or a ramp-like slope: only a steep face (steeper than about 66 degrees) counts as a wall
		var closing := -pre.dot(Vector3(cn.x, 0.0, cn.z).normalized()) if Vector2(cn.x, cn.z).length() > 0.01 else 0.0
		if closing > _impact:
			_impact = closing
			_impact_pre = pre
			_impact_side = signf(state.transform.basis.x.dot(cn))
			var co := state.get_contact_collider_object(i)
			_impact_what = "%s (%s) normal %.2f, %.2f, %.2f at %.0f, %.0f ft" % [str(co.name) if co != null else "?", co.get_class() if co != null else "?", cn.x, cn.y, cn.z, cpos.x / 0.3048, cpos.z / 0.3048]

# Rollover: the body is tipped well past on its side with people aboard. They keep the speed their seat had at that instant.
# A wheel that just lifts and comes back down (a tilt well short of that) throws nobody.
func _check_rollover(delta: float) -> void:
	if driver == null and passenger == null:
		_roll_t = 0.0
		return
	if global_transform.basis.y.y < ROLL_UP_DOT:
		_roll_t += delta
		if _roll_t > 0.2:
			_roll_t = 0.0
			if OS.is_debug_build():
				print("TwQuad rollover at %.1f m/s" % linear_velocity.length())
			if _audio != null:
				_audio.impact(8.0, "rollover", true)
				_Sfx.play(self, "quad_roll_contact", global_position, -8.0, 1.0, 0.8)      # the old scrape only, quieter, under the new thump
			else:
				_Sfx.play(self, "quad_roll_contact", global_position, 0.0, 1.0, 0.8)
			_eject(true, linear_velocity)
	else:
		_roll_t = maxf(_roll_t - 2.0 * delta, 0.0)

func _seat_velocity(seat: Node3D) -> Vector3:
	var com_w: Vector3 = global_transform * center_of_mass
	return linear_velocity + angular_velocity.cross(seat.global_position - com_w)

# Throws both occupied seats off, once. Each person keeps the speed their seat had at the instant of release; the hop, the landing and the
# slide are worked out by TwThrown.
func _eject(rolled: bool, pre: Vector3) -> void:
	var left := global_transform.basis.x
	var sp := Vector2(pre.x, pre.z).length()
	# The quad may be nearly stopped (a tree) or on its side, so the push away from it is worked out flat: the driver goes out one
	# side and the passenger the other, with enough hop to clear the seat.
	var side := Vector3(left.x, 0.0, left.z)
	if side.length() < 0.3:
		var fwd := Vector3(global_transform.basis.z.x, 0.0, global_transform.basis.z.z)
		side = fwd.cross(Vector3.UP) if fwd.length() > 0.1 else Vector3.RIGHT
	side = side.normalized()
	var lift := maxf((1.0 + 0.05 * sp) if rolled else (2.2 + 0.04 * sp), 3.2)
	if driver != null:
		var pl := player
		var v := (_seat_velocity(_seat_d) if rolled else pre) * E_KEEP + side * 2.2
		_remove_pose(pl.model)
		_stand_upright(pl.model_holder)
		pl.collision_layer = _player_layers[0]
		pl.collision_mask = _player_layers[1]
		driver = null
		pl.riding = null
		if TwRagdoll.knock(pl, Vector3(v.x, maxf(lift, v.y), v.z), self):
			pass                                   # Test World: the player goes down as a ragdoll
		else:
			pl.riding = self
			var t := TwThrown.new()
			t.distance_log = true
			add_child(t)
			t.begin(pl, pl.model_holder, pl.model, self, v, maxf(lift, v.y), 0.8, func(): pl.riding = null, side)
	if passenger != null:
		var n := passenger
		var v2 := (_seat_velocity(_seat_p) if rolled else pre) * E_KEEP - side * 2.2
		_remove_pose(n.model)
		_stand_upright(n.model)
		n.collision_layer = _shela_layers[0]
		n.collision_mask = _shela_layers[1]
		passenger = null
		n.riding = null
		if TwRagdoll.knock_npc(n, Vector3(v2.x, maxf(lift, v2.y), v2.z), self):
			pass                                   # Test World: she goes down as a ragdoll too
		else:
			n.riding = self
			var t2 := TwThrown.new()
			t2.distance_log = true
			add_child(t2)
			t2.begin(n, n.model, n.model, self, v2, maxf(lift, v2.y), 1.0, func(): n.riding = null, -side)
	if shela != null and is_instance_valid(shela):
		shela.ride_to = null
	_phase = 0
	_prompt.add_to_group("interactable")

# A person standing in the way: walked into slowly they are nudged aside, hit at normal speed they are knocked down, hit hard they are
# thrown. Only the people who are not riding; the speed along the line from the quad to them decides it. No damage, no quest effects.
func _strike_people(delta: float, lin: Vector3) -> void:
	for k in _struck.keys():
		_struck[k] -= delta
		if _struck[k] <= 0.0:
			_struck.erase(k)
	var vh := Vector3(lin.x, 0.0, lin.z)
	if vh.length() < IMPACT_MINOR or _tipped:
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
		var closing := maxf(vh.dot(away), 0.0)
		if closing < IMPACT_MINOR:
			continue
		if OS.is_debug_build():
			print("TwQuad struck %s at %.1f m/s (%.0f%%)" % [n.npc_name, closing, closing / MAX_FWD * 100.0])
		if closing < IMPACT_NORMAL:
			n.shove(away * 0.9)                        # a stumble out of the way
			continue
		var k := 0.6 if closing < IMPACT_SEVERE else 0.9
		if TwRagdoll.knock_npc(n, vh * k + away * 1.5 + Vector3(0, 1.2 + 0.05 * closing, 0), self):
			apply_central_impulse(-vh * mass * (0.15 if closing < IMPACT_SEVERE else 0.25))
			continue                                   # Test World: they go down as a ragdoll
		n.riding = self                                # their own walking is paused while they are down
		n.velocity = Vector3.ZERO
		var t := TwThrown.new()
		add_child(t)
		t.begin(n, n.model, n.model, self, vh * k + away * 1.5, 1.2 + 0.05 * closing, 1.2, func(): n.riding = null)
		apply_central_impulse(-vh * mass * (0.15 if closing < IMPACT_SEVERE else 0.25))

	# Animals hit head on: slow ones are hurt, fast hits kill (rabbits and foxes at any real speed, deer and wolves at high speed).
	for o in get_tree().get_nodes_in_group("wildlife"):
		var a := o as Node3D
		if a == null or not a.has_method("take_hit"):
			continue
		var l2 := inv * a.global_position
		if absf(l2.x) > 1.0 or l2.z < -1.5 or l2.z > 1.5 or l2.y < -0.8 or l2.y > 1.4:
			continue
		var id2 := a.get_instance_id()
		var fresh2 := not _struck.has(id2)
		_struck[id2] = 1.5
		if not fresh2:
			continue
		var away2 := a.global_position - global_position
		away2.y = 0.0
		away2 = away2.normalized() if away2.length() > 0.01 else global_transform.basis.z
		var closing2 := maxf(vh.dot(away2), 0.0)
		if closing2 < IMPACT_MINOR:
			continue
		if player != null:
			player.credit = true      # a kill with the quad gives experience
		a.take_hit(closing2 * 4.0, global_position)
		if player != null:
			player.credit = false
		if a.has_method("shove") and a.get("alive") == true:
			a.shove(away2 * 0.8)
		apply_central_impulse(-vh * mass * 0.05)

# Interacting with a quad lying over sets it upright where it lies (or on the nearest clear spot), then you get on.
func _try_recover() -> void:
	if linear_velocity.length() > 0.8 or angular_velocity.length() > 1.0:
		_flash("Wait for the quad to stop")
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
	var f := global_transform.basis.z
	f.y = 0.0
	var yaw := atan2(f.x, f.z) if f.length() > 0.3 else rotation.y
	var b := Basis(Vector3.UP, yaw)
	var corners: Array[Vector3] = [Vector3(0.6, 0, 1.1), Vector3(-0.6, 0, 1.1), Vector3(0.6, 0, -1.1), Vector3(-0.6, 0, -1.1)]
	for o in offs:
		var p := global_position + o
		p.y = crater.terrain.height_at(p.x, p.z)
		# the ground under the four corners must be about level, and the footprint must be empty
		var level := true
		for c in corners:
			var cp: Vector3 = p + b * c
			if absf(crater.terrain.height_at(cp.x, cp.z) - p.y) > 0.45:
				level = false
		if not level:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.transform = Transform3D(b, p + Vector3(0.0, 0.62, 0.0))
		q.collision_mask = 1
		q.exclude = ex
		if not space.intersect_shape(q, 1).is_empty():
			continue
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		global_transform = Transform3D(b, p + Vector3(0.0, 0.12, 0.0))
		_tipped = false
		_hist.clear()
		_flash("Setting the quad upright")
		board()
		return
	_flash("No room to set the quad upright here")

func _move_riders() -> void:
	var bq := Basis(global_transform.basis.orthonormalized().get_rotation_quaternion())
	if driver != null and _seat_d != null:
		player.global_position = _wp(_seat_d, Vector3(0, 0.1, 0.03)) - bq * Vector3(0, 0.94, 0)
		var h: Node3D = player.model_holder
		var sc := h.scale
		h.global_basis = bq
		h.scale = sc
		player.velocity = Vector3.ZERO
	if passenger != null and _seat_p != null:
		passenger.global_position = _wp(_seat_p, Vector3(0, 0.1, 0.03)) - bq * Vector3(0, 0.94, 0)
		var pm: Node3D = passenger.model
		var sc2 := pm.scale
		pm.global_basis = bq
		pm.scale = sc2
		passenger.velocity = Vector3.ZERO
