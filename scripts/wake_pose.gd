class_name WakePose
extends SkeletonModifier3D
# Bends the character for the wake-up scene (lying on the bed, sitting up, legs over the edge, standing). It sits on top of the
# Idle clip and only turns bones; WakeUp moves and turns the whole body. Angles are in degrees and turn bones about the body's
# side-to-side axis: a positive angle leans a bone forward (the spine) or swings a shin backward (the knee).

var spine := 0.0
var chest := 0.0
var neck := 0.0
var head := 0.0
var knee := 0.0
var arm := 0.0
var _bones := {}

func _bone(n: String) -> int:
	if not _bones.has(n):
		_bones[n] = get_skeleton().find_bone(n)
	return _bones[n]

func _turn(n: String, deg: float) -> void:
	var sk := get_skeleton()
	var i := _bone(n)
	if i < 0 or absf(deg) < 0.001:
		return
	var g := sk.get_bone_global_pose(i)
	var b := Basis(Vector3.RIGHT, deg_to_rad(deg)) * g.basis.orthonormalized()
	var p := sk.get_bone_parent(i)
	var local := b if p < 0 else sk.get_bone_global_pose(p).basis.orthonormalized().inverse() * b
	sk.set_bone_pose_rotation(i, local.orthonormalized().get_rotation_quaternion())

func _process_modification() -> void:
	if get_skeleton() == null:
		return
	_turn("Spine", spine)
	_turn("Chest", chest)
	_turn("Neck", neck)
	_turn("Head", head)
	_turn("Shin_L", knee)
	_turn("Shin_R", knee)
	_turn("UpperArm_L", arm)
	_turn("UpperArm_R", arm)
