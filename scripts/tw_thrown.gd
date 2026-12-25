class_name TwThrown
extends Node
# Test World only: a person thrown off the quad (a severe crash or a rollover) or knocked down by it.
# The person keeps the speed they had at the moment of release and then just obeys gravity and friction: a short hop, a hard landing that
# loses some speed, then a slide until they stop. Distance is whatever that adds up to (about 30 ft from a full-speed crash into a wall
# when nothing is in the way). Walls and rocks stop or turn them; nothing is teleported. They lie there for a moment, then get back up
# (a push up from face down: hands planted, knees drawn in, a crouch, then standing; sometimes after rolling onto one side first) and the
# person's own controls or walking AI take over again where they ended up.
# The character files are not touched: this only moves the body and plays clips they already have.

const GRAV := 12.0
const LAND_KEEP := 0.6              # share of the horizontal speed kept on the first landing
const SLIDE_DECEL := 5.4            # m/s2 of ground friction while sliding and tumbling
const FALL_CLIP := "defeated"
const HIT_CLIP := "hit"

var body: CharacterBody3D
var holder: Node3D                  # the node that turns the character (yaw and a little lean)
var anim_root: Node
var quad: Node3D
var vel := Vector3.ZERO
var lie_time := 1.0
var on_done := Callable()
var distance_log := false
var _state := 0                     # 0 in the air, 1 sliding, 2 lying, 3 getting up
var _t := 0.0
var _lean := 0.0
var _air := 0.0
var _start := Vector3.ZERO
var _out := Vector3.ZERO             # the way away from the quad (sideways), used to keep people from ending up inside it
var pre_pose := {}                  # set before the get-up starts to blend out of a ragdoll pose
var _gm: GetUpPose = null           # the pose modifier that drives the get-up
var _gv := 0                        # get-up style: 0 straight push up, 1 roll onto a side first
var _roll := 0.0                    # side roll in radians (style 1)
var _g0 := 0.45                     # when the push up starts
var _gtotal := 1.15
var _base_pos := Vector3.ZERO       # where the holder sits normally, so the tumble can turn about the hips and then put it back

const HIP := 0.9                    # height of the hips above the feet: the body tumbles about this point
const TUMBLE := 1.3                 # radians the body pitches forward in the air (nearly flat, like a dive)

func begin(b: CharacterBody3D, h: Node3D, a: Node, q: Node3D, v: Vector3, lift: float, lie: float, done: Callable, out: Vector3 = Vector3.ZERO) -> void:
	body = b
	holder = h
	_base_pos = h.position
	_out = Vector3(out.x, 0.0, out.z).normalized() if Vector2(out.x, out.z).length() > 0.01 else Vector3.ZERO
	anim_root = a
	quad = q
	vel = Vector3(v.x, lift, v.z)
	lie_time = lie
	on_done = done
	_start = b.global_position
	b.velocity = Vector3.ZERO
	if q != null:
		b.add_collision_exception_with(q)      # the person never snags on the quad they just left
	ModelUtil.play(a, "Hit")

func _clip(ap: AnimationPlayer, key: String) -> String:
	for c in ap.get_animation_list():
		if String(c).to_lower().replace("_", "").replace(" ", "") == key:
			return String(c)
	return ""

func _physics_process(delta: float) -> void:
	if body == null or not is_instance_valid(body):
		queue_free()
		return
	match _state:
		0:
			vel.y -= GRAV * delta
			_lean = move_toward(_lean, TUMBLE, 5.0 * delta)
			_set_tumble(_lean)
			_clear_of_quad(delta)
			_move(delta)
		1:
			_clear_of_quad(delta)
			var h := Vector3(vel.x, 0.0, vel.z).move_toward(Vector3.ZERO, SLIDE_DECEL * delta)
			vel = Vector3(h.x, -1.5, h.z)
			_move(delta)
			if h.length() < 0.3:
				vel = Vector3.ZERO
				_state = 2
				_t = 0.0
		2:
			_t += delta
			if _inside_quad():
				body.move_and_collide(_out * 1.5 * delta)       # lying where the quad is: slide clear, never lie under it
			# the fall clip takes 2.2 s; then they lie still for a moment
			if _t >= 2.2 + lie_time:
				_state = 3
				_t = 0.0
				if not _begin_getup():
					var ap := ModelUtil.find_player(anim_root) as AnimationPlayer
					if ap != null:
						var c := _clip(ap, FALL_CLIP)
						if c != "":
							ap.play(c, 0.1, -2.0, true)      # fallback: the fall played backwards
		3:
			_t += delta
			if _gm != null:
				_update_getup()
			if _t >= _gtotal:
				_finish()

# Pitches the body forward about the hips (not the feet), so the person goes over like a dive instead of standing in the air.
func _set_tumble(a: float) -> void:
	holder.rotation.x = a
	holder.position = _base_pos + Vector3(0.0, HIP * (1.0 - cos(a)), -HIP * sin(a))

func _inside_quad() -> bool:
	if quad == null or not is_instance_valid(quad) or _out == Vector3.ZERO:
		return false
	var l := quad.global_transform.affine_inverse() * body.global_position
	return absf(l.x) < 1.0 and absf(l.z) < 1.5 and l.y > -0.8 and l.y < 1.4

# While they are still inside the quad's shape (people ignore the quad so it can't snag them) they are pushed out sideways.
func _clear_of_quad(delta: float) -> void:
	if _inside_quad():
		vel += _out * 9.0 * delta

# ---------------------------------------------------------------- the get-up
# The prone pose of the "Defeated" clip is just the standing pose tipped forward 90 degrees at the hips, so the rise is driven directly:
# the hips pitch from 90 degrees up to a crouch and then to upright, the legs fold from the prone pose into the crouch pose and out to
# the standing pose, and both hands stay planted on the ground (two-bone arm IK) until the body is well up. Only clips the character
# already has are used; the files are untouched.
func _skeleton() -> Skeleton3D:
	var l := anim_root.find_children("*", "Skeleton3D", true, false)
	return l[0] as Skeleton3D if l.size() > 0 else null

func _sample(ap: AnimationPlayer, key: String, at_end: bool, sk: Skeleton3D) -> Dictionary:
	var out := {}
	for i in sk.get_bone_count():
		out[sk.get_bone_name(i)] = [sk.get_bone_rest(i).origin, sk.get_bone_rest(i).basis.get_rotation_quaternion()]
	var clip := _clip(ap, key)
	if clip == "":
		return {}
	var an := ap.get_animation(clip)
	if an == null:
		return {}
	var t := an.length - 0.001 if at_end else 0.0
	for k in an.get_track_count():
		var bone := String(an.track_get_path(k).get_concatenated_subnames())
		if not out.has(bone):
			continue
		match an.track_get_type(k):
			Animation.TYPE_POSITION_3D:
				out[bone][0] = an.position_track_interpolate(k, t)
			Animation.TYPE_ROTATION_3D:
				out[bone][1] = an.rotation_track_interpolate(k, t)
	return out

func _begin_getup() -> bool:
	var ap := ModelUtil.find_player(anim_root) as AnimationPlayer
	var sk := _skeleton()
	if ap == null or sk == null or sk.find_bone("Hips") < 0 or sk.find_bone("Hand_L") < 0 or sk.find_bone("UpperArm_R") < 0:
		return false
	var a := _sample(ap, "defeated", true, sk)
	var b := _sample(ap, "crouch", false, sk)
	var c := _sample(ap, "idle", false, sk)
	if a.is_empty() or b.is_empty() or c.is_empty():
		return false
	_gm = GetUpPose.new()
	_gm.pa = a
	_gm.pb = b
	_gm.pc = c
	_gm.pre = pre_pose
	_gm.pre_w = 1.0 if not pre_pose.is_empty() else 0.0
	sk.add_child(_gm)
	_gv = randi() % 2
	_roll = (1.2 if randf() < 0.5 else -1.2) if _gv == 1 else 0.0
	_g0 = 1.15 if _gv == 1 else 0.45
	_gtotal = _g0 + 1.25 + 0.6 + 0.1
	_update_getup()
	return true

func _update_getup() -> void:
	var t1 := clampf((_t - _g0) / 1.25, 0.0, 1.0)
	var t2 := clampf((_t - _g0 - 1.25) / 0.6, 0.0, 1.0)
	_gm.pre_w = 1.0 - clampf(_t / 0.4, 0.0, 1.0) if not pre_pose.is_empty() else 0.0
	_gm.s1 = t1
	_gm.s2 = t2
	if _gv == 1:
		var up := smoothstep(0.0, 1.0, clampf(_t / 0.7, 0.0, 1.0))
		var down := smoothstep(0.0, 1.0, clampf((_t - _g0) / 0.8, 0.0, 1.0))
		var ang := _roll * (up - down)
		holder.rotation.z = ang
		holder.position = _base_pos + Vector3(0.12 * sin(ang), 0.12 * (1.0 - cos(ang)), 0.0)

# Sits on the skeleton after the animation and sets every bone from the three key poses (prone, crouch, standing).
class GetUpPose extends SkeletonModifier3D:
	var pa := {}
	var pb := {}
	var pc := {}
	var s1 := 0.0               # 0 prone .. 1 crouch
	var s2 := 0.0               # 0 crouch .. 1 standing
	var pre := {}               # optional: the pose they were in when the get-up began (bone name -> [position, rotation]), blended out over the first moments
	var pre_w := 0.0            # 1 = still that pose, 0 = the get-up pose only
	var _pin := {}
	const CROUCH_PITCH := 0.35  # how far the hips are still tipped forward in the crouch (radians)

	func _e(x: float) -> float:
		return x * x * (3.0 - 2.0 * x)

	func _g(sk: Skeleton3D, n: String) -> Transform3D:
		return sk.get_bone_global_pose(sk.find_bone(n))

	func _set_rot(sk: Skeleton3D, n: String, basis: Basis) -> void:
		var i := sk.find_bone(n)
		var p := sk.get_bone_parent(i)
		var local := basis if p < 0 else sk.get_bone_global_pose(p).basis.orthonormalized().inverse() * basis
		sk.set_bone_pose_rotation(i, local.orthonormalized().get_rotation_quaternion())

	func _ik(sk: Skeleton3D, a: String, b: String, c: String, target: Vector3, pole: Vector3) -> void:
		var ta := _g(sk, a)
		var tb := _g(sk, b)
		var tc := _g(sk, c)
		var l1 := ta.origin.distance_to(tb.origin)
		var l2 := tb.origin.distance_to(tc.origin)
		var root := ta.origin
		var to := target - root
		var d := clampf(to.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.005)
		var u := to.normalized()
		var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
		var pd := pole - root
		pd -= u * pd.dot(u)
		pd = pd.normalized() if pd.length() > 0.001 else Vector3.UP
		var mid := root + u * x + pd * h
		var cur := (tb.origin - root).normalized()
		var want := (mid - root).normalized()
		_set_rot(sk, a, Basis(Quaternion(cur, want)) * ta.basis.orthonormalized())
		tb = _g(sk, b)
		tc = _g(sk, c)
		var cur2 := (tc.origin - tb.origin).normalized()
		var want2 := (root + u * d - tb.origin).normalized()
		_set_rot(sk, b, Basis(Quaternion(cur2, want2)) * tb.basis.orthonormalized())

	func _apply(sk: Skeleton3D, e1: float, e2: float, th: float) -> void:
		for i in sk.get_bone_count():
			var n := sk.get_bone_name(i)
			if not pa.has(n) or not pb.has(n) or not pc.has(n):
				continue
			var q: Quaternion
			var p: Vector3
			if n == "Hips":
				q = Quaternion(Vector3.RIGHT, -th) * (pc[n][1] as Quaternion)
				p = (pa[n][0] as Vector3).lerp(pb[n][0], e1).lerp(pc[n][0], e2)
			else:
				q = (pa[n][1] as Quaternion).slerp(pb[n][1], e1).slerp(pc[n][1], e2)
				p = (pa[n][0] as Vector3).lerp(pb[n][0], e1).lerp(pc[n][0], e2)
			sk.set_bone_pose_position(i, p)
			sk.set_bone_pose_rotation(i, q)

	func _process_modification() -> void:
		_core()
		var sk := get_skeleton()
		if sk == null or pre.is_empty() or pre_w <= 0.001:
			return
		var w := _e(clampf(pre_w, 0.0, 1.0))
		for i in sk.get_bone_count():
			var n := sk.get_bone_name(i)
			if not pre.has(n):
				continue
			sk.set_bone_pose_position(i, (pre[n][0] as Vector3).lerp(sk.get_bone_pose_position(i), 1.0 - w))
			sk.set_bone_pose_rotation(i, (pre[n][1] as Quaternion).slerp(sk.get_bone_pose_rotation(i), 1.0 - w))

	func _core() -> void:
		var sk := get_skeleton()
		if sk == null or pa.is_empty():
			return
		if _pin.is_empty():
			_apply(sk, 0.0, 0.0, PI * 0.5)         # the prone pose: where the hands lie is where they stay planted
			_pin["L"] = _g(sk, "Hand_L").origin
			_pin["R"] = _g(sk, "Hand_R").origin
		var e1 := _e(s1)
		var e2 := _e(s2)
		var th := PI * 0.5 + (CROUCH_PITCH - PI * 0.5) * e1
		if s2 > 0.0:
			th = CROUCH_PITCH * (1.0 - e2)
		_apply(sk, e1, e2, th)
		var w := 1.0 - smoothstep(0.45, 0.8, s1)
		if s2 > 0.0 or w <= 0.001:
			return
		for side in [["L", 1.0], ["R", -1.0]]:
			var sd: String = side[0]
			var sg: float = side[1]
			var ua := "UpperArm_" + sd
			var fa := "ForeArm_" + sd
			var q_ua := sk.get_bone_pose_rotation(sk.find_bone(ua))
			var q_fa := sk.get_bone_pose_rotation(sk.find_bone(fa))
			var o := _g(sk, ua).origin
			_ik(sk, ua, fa, "Hand_" + sd, _pin[sd], o + Vector3(sg * 0.5, 0.4, -0.2))
			var i_ua := sk.get_bone_pose_rotation(sk.find_bone(ua))
			var i_fa := sk.get_bone_pose_rotation(sk.find_bone(fa))
			sk.set_bone_pose_rotation(sk.find_bone(ua), q_ua.slerp(i_ua, w))
			sk.set_bone_pose_rotation(sk.find_bone(fa), q_fa.slerp(i_fa, w))

func _move(delta: float) -> void:
	var c := body.move_and_collide(vel * delta)
	if c == null:
		if _state == 1:
			_air += delta
			if _air > 0.18:
				_state = 0              # slid off an edge
				_air = 0.0
		return
	_air = 0.0
	var n := c.get_normal()
	if n.y > 0.6:
		if _state == 0 and vel.y <= 0.0:
			_state = 1
			vel.x *= LAND_KEEP
			vel.z *= LAND_KEEP
			_set_tumble(0.0)
			var ap := ModelUtil.find_player(anim_root) as AnimationPlayer
			if ap != null:
				var cl := _clip(ap, FALL_CLIP)
				if cl != "":
					ap.play(cl, 0.08, 1.4)
		vel.y = 0.0 if _state == 0 else -1.5
	else:
		# a wall, rock or building: the speed into it is lost and a little bounces back, the rest slides along it
		var vn := vel.dot(n)
		if vn < 0.0:
			vel -= n * vn * 1.25
		vel.x *= 0.75
		vel.z *= 0.75

func _finish() -> void:
	if body != null and is_instance_valid(body):
		if quad != null and is_instance_valid(quad):
			body.remove_collision_exception_with(quad)
		if OS.is_debug_build() and distance_log:
			var d := body.global_position - _start
			d.y = 0.0
			print("TwThrown: came to rest %.1f ft from where they were released" % (d.length() / 0.3048))
		if holder != null:
			_set_tumble(0.0)
			holder.rotation.z = 0.0
		if _gm != null and is_instance_valid(_gm):
			_gm.queue_free()
		ModelUtil.play(anim_root, "Idle")
	if on_done.is_valid():
		on_done.call()
	queue_free()
