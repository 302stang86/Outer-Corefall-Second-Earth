class_name RidePose
extends SkeletonModifier3D
# Seats a character on the quad (Test World). It sits on top of the "SitIdle" clip: the pelvis goes on the seat, both feet on the
# footrests, and both hands on the handlebar grips (driver) or on the driver's hips (passenger). Arms and legs use two-bone IK
# toward world targets that the quad supplies every frame, so the pose follows steering and bumps. Nothing here edits the character files.

var hips: Callable        # world position for the pelvis
var hand_l: Callable
var hand_r: Callable
var foot_l: Callable
var foot_r: Callable
var lean := 0.3           # forward lean of the spine, radians
var knee_out := 0.45      # how far the knees point outward
var elbow_out := 0.5
const NECK_SHORT := 0.45
const SHOULDER_FWD := 0.22        # radians: each collar bone swings forward so the shoulders sit over the chest, not back behind it
var _bones := {}

func _bone(n: String) -> int:
	if not _bones.has(n):
		_bones[n] = get_skeleton().find_bone(n)
	return _bones[n]

func _set_neck_scale(k: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var ni := _bone("Neck")
	var hi := _bone("Head")
	if ni < 0 or hi < 0:
		return
	sk.set_bone_pose_scale(ni, Vector3(1.0, k, 1.0))
	sk.set_bone_pose_scale(hi, Vector3(1.0, 1.0 / k, 1.0))

func _exit_tree() -> void:
	var sk := get_skeleton()
	if sk != null and is_instance_valid(sk) and _bone("Neck") >= 0:
		_set_neck_scale(1.0)

func _g(n: String) -> Transform3D:
	return get_skeleton().get_bone_global_pose(_bone(n))

# Only the pelvis is ever moved. Every other bone is only turned and keeps its own length and offset, so nothing can stretch.
func _set_hips(pos: Vector3) -> void:
	var sk := get_skeleton()
	var i := _bone("Hips")
	var p := sk.get_bone_parent(i)
	var local := Transform3D(Basis.IDENTITY, pos)
	if p >= 0:
		local = sk.get_bone_global_pose(p).affine_inverse() * local
	sk.set_bone_pose_position(i, local.origin)
	sk.set_bone_pose_rotation(i, local.basis.orthonormalized().get_rotation_quaternion())

func _set_rot(n: String, basis: Basis) -> void:
	var sk := get_skeleton()
	var i := _bone(n)
	var p := sk.get_bone_parent(i)
	var local := basis if p < 0 else sk.get_bone_global_pose(p).basis.orthonormalized().inverse() * basis
	sk.set_bone_pose_rotation(i, local.orthonormalized().get_rotation_quaternion())

func _rotate_bone(n: String, b: Basis) -> void:
	_set_rot(n, b * _g(n).basis.orthonormalized())

func _ik(a: String, b: String, c: String, target: Vector3, pole: Vector3) -> void:
	var ta := _g(a)
	var tb := _g(b)
	var tc := _g(c)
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
	_set_rot(a, Basis(Quaternion(cur, want)) * ta.basis.orthonormalized())
	tb = _g(b)
	tc = _g(c)
	var cur2 := (tc.origin - tb.origin).normalized()
	var want2 := (root + u * d - tb.origin).normalized()
	_set_rot(b, Basis(Quaternion(cur2, want2)) * tb.basis.orthonormalized())

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or not hips.is_valid() or _bone("Hips") < 0:
		return
	var inv := sk.global_transform.affine_inverse()
	_set_hips(inv * (hips.call() as Vector3))
	# Lean from the pelvis first, so the back stays long and the shoulders stay over the hips, then add only a little bend in the
	# spine. The neck tips back up over the shoulders so the head sits above them instead of out in front (side-view renders at lean 0.62 showed the earlier forward neck looked stretched). (Checked in a side view
	# of the character: the old waist-hinge with a straightened neck left a long exposed neck and a head thrust out in front.)
	_rotate_bone("Hips", Basis(Vector3.RIGHT, lean * 0.48))
	_rotate_bone("Spine", Basis(Vector3.RIGHT, lean * 0.10))
	_rotate_bone("Chest", Basis(Vector3.RIGHT, lean * 0.06))
	if _bone("Neck") >= 0:
		_rotate_bone("Neck", Basis(Vector3.RIGHT, -lean * 0.95))
		# The model's neck is long, so seated forward it still looks stretched: shorten it while riding (the head is scaled back up by the
		# same amount so it keeps its size). Reset when the pose is removed.
		_set_neck_scale(NECK_SHORT)
	for side in [["L", 1.0, foot_l, hand_l], ["R", -1.0, foot_r, hand_r]]:
		var s: String = side[0]
		var sg: float = side[1]
		if _bone("Clavicle_" + s) >= 0:
			_rotate_bone("Clavicle_" + s, Basis(Vector3.UP, -sg * SHOULDER_FWD))
		var th := _g("Thigh_" + s)
		if (side[2] as Callable).is_valid():
			_ik("Thigh_" + s, "Shin_" + s, "Foot_" + s, inv * ((side[2] as Callable).call() as Vector3), th.origin + Vector3(sg * knee_out, 0.15, 1.0))
			_set_rot("Foot_" + s, Basis.IDENTITY)
		var ua := _g("UpperArm_" + s)
		if (side[3] as Callable).is_valid():
			_ik("UpperArm_" + s, "ForeArm_" + s, "Hand_" + s, inv * ((side[3] as Callable).call() as Vector3), ua.origin + Vector3(sg * elbow_out, -0.35, -0.3))
