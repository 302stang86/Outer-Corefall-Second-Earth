extends RefCounted
# Pose fixes shared by the creature scripts.
#
# The upright motion set (Alegsa, Minsect) was made for slim people. On their wide bodies and shell plates the Idle arms hang
# out to the side and look wrong. relax_idle() swings the upper arms in from the T-pose further than the clip does, for the
# Idle clip only, once per loaded model (the animation resource is shared, so it is marked when done).

const ARMS := ["UpperArm_L", "UpperArm_R"]

static func relax_idle(body: AnimationPlayer, k: float) -> void:
	if body == null or not body.has_animation("Idle") or not body.has_animation("Pose · T-pose"):
		return
	var idle: Animation = body.get_animation("Idle")
	if idle.has_meta("arms_relaxed"):
		return
	idle.set_meta("arms_relaxed", true)
	var tpose: Animation = body.get_animation("Pose · T-pose")
	for arm in ARMS:
		var ti := _track(tpose, arm)
		var ii := _track(idle, arm)
		if ti < 0 or ii < 0 or tpose.track_get_key_count(ti) == 0:
			continue
		var t: Quaternion = tpose.track_get_key_value(ti, 0)
		for key in idle.track_get_key_count(ii):
			var q: Quaternion = idle.track_get_key_value(ii, key)
			var d: Quaternion = t.inverse() * q
			var ang := d.get_angle() * k
			if d.get_angle() < 0.001:
				continue
			idle.track_set_key_value(ii, key, t * Quaternion(d.get_axis(), ang))

static func _track(a: Animation, bone: String) -> int:
	for i in a.get_track_count():
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(i)).ends_with(":" + bone):
			return i
	return -1
