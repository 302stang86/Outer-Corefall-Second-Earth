class_name SeatActor
extends SkeletonModifier3D
# Brings a seated character to life on top of the "SitIdle" clip: the head, neck and spine turn toward
# whoever is talking, the hips shift in the seat when attention changes, and small breathing, arm and
# knee movements keep the body from freezing. Add it as a child of the model's Skeleton3D.

var look_target := Vector3.ZERO      # world point to look at
var has_target := false
var speaking := false
var phase := 0.0                     # makes every character move a little differently
var max_yaw := 0.95
var jolt := 0.0                      # crash shaking: a random shove through the spine, chest and head
var _t := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _hips := 0.0
var _lean := 0.0
var _bones := {}
var _glance_t := 0.0
var _glance := Vector2.ZERO

const NAMES := ["Hips", "Spine", "Chest", "Neck", "Head", "UpperArm_L", "UpperArm_R", "ForeArm_L", "ForeArm_R", "Thigh_L", "Thigh_R", "Clavicle_L", "Clavicle_R"]

func _ready() -> void:
	phase = randf() * 6.28

func look_at_point(p: Vector3, delay: float = 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	look_target = p
	has_target = true

func _bone(n: String) -> int:
	if not _bones.has(n):
		_bones[n] = get_skeleton().find_bone(n)
	return _bones[n]

func _add(n: String, q: Quaternion) -> void:
	var i := _bone(n)
	if i < 0:
		return
	var sk := get_skeleton()
	sk.set_bone_pose_rotation(i, q * sk.get_bone_pose_rotation(i))

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var dt := get_process_delta_time()
	_t += dt
	var hi := _bone("Head")
	if hi < 0:
		return
	# where the target is, relative to the head, in the character's own space (front is +Z)
	var want_yaw := 0.0
	var want_pitch := 0.0
	if has_target:
		var head_pos: Vector3 = sk.get_bone_global_pose(hi).origin
		var local: Vector3 = sk.global_transform.affine_inverse() * look_target - head_pos
		want_yaw = clampf(atan2(local.x, local.z), -max_yaw, max_yaw)
		want_pitch = clampf(-atan2(local.y, Vector2(local.x, local.z).length()), -0.45, 0.45)
	# a small natural wander of the eyes and head
	_glance_t -= dt
	if _glance_t <= 0.0:
		_glance_t = randf_range(1.2, 3.2)
		_glance = Vector2(randf_range(-0.12, 0.12), randf_range(-0.05, 0.05))
	want_yaw += _glance.x
	want_pitch += _glance.y
	var k := 1.0 - exp(-dt * 4.5)
	_yaw = lerpf(_yaw, want_yaw, k)
	_pitch = lerpf(_pitch, want_pitch, k)
	_hips = lerpf(_hips, clampf(want_yaw * 0.3, -0.38, 0.38), 1.0 - exp(-dt * 1.2))
	_lean = lerpf(_lean, 0.07 if (has_target and absf(want_yaw) > 0.25) else 0.0, 1.0 - exp(-dt * 1.5))
	var up := Vector3.UP
	var right := Vector3.RIGHT
	var fwd := Vector3.BACK
	var tt := _t + phase
	# body: hips shift, torso turns and leans toward the speaker, breathing
	_add("Hips", Quaternion(up, _hips))
	_add("Spine", Quaternion(up, _yaw * 0.2) * Quaternion(right, -_lean + 0.012 * sin(tt * 1.7)) * Quaternion(fwd, 0.015 * sin(tt * 0.4)))
	_add("Chest", Quaternion(up, _yaw * 0.3) * Quaternion(right, 0.014 * sin(tt * 1.7 + 0.5)))
	_add("Neck", Quaternion(up, _yaw * 0.12) * Quaternion(right, _pitch * 0.2))
	var nod := 0.0
	if speaking:
		nod = 0.05 * sin(tt * 5.2) * (0.6 + 0.4 * sin(tt * 1.3))
	_add("Head", Quaternion(up, _yaw * 0.3) * Quaternion(right, _pitch * 0.65 + nod) * Quaternion(fwd, 0.02 * sin(tt * 0.6)))
	# arms and knees: slow, small, different on each side
	_add("UpperArm_L", Quaternion(fwd, 0.03 * sin(tt * 0.5)) * Quaternion(right, 0.02 * sin(tt * 0.8)))
	_add("UpperArm_R", Quaternion(fwd, -0.03 * sin(tt * 0.45 + 1.0)) * Quaternion(right, 0.02 * sin(tt * 0.7 + 2.0)))
	_add("ForeArm_L", Quaternion(right, 0.05 * sin(tt * 0.6)))
	_add("ForeArm_R", Quaternion(right, 0.05 * sin(tt * 0.55 + 1.5)))
	_add("Thigh_L", Quaternion(fwd, 0.025 * sin(tt * 0.33)))
	_add("Thigh_R", Quaternion(fwd, -0.025 * sin(tt * 0.29 + 2.0)))
	if jolt > 0.0:
		for bn in ["Spine", "Chest", "Neck", "Head"]:
			_add(bn, Quaternion(Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized(), jolt * randf_range(0.03, 0.14)))
		_add("UpperArm_L", Quaternion(Vector3(1, 0, 0), jolt * randf_range(-0.5, 0.5)))
		_add("UpperArm_R", Quaternion(Vector3(1, 0, 0), jolt * randf_range(-0.5, 0.5)))
	if speaking:
		_add("UpperArm_R", Quaternion(right, -0.12 * absf(sin(tt * 1.9))))
		_add("ForeArm_R", Quaternion(right, -0.3 * absf(sin(tt * 1.9 + 0.4))))
