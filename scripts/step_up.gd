class_name StepUp
extends RefCounted
# Automatic stair-stepping for anyone who walks (CharacterBody3D). A ledge up to 24 inches high is
# stepped onto without jumping; anything taller has to be jumped or climbed.

const MAX_HEIGHT := 0.61            # metres (24 in)

static func try_step(body: CharacterBody3D, vel: Vector3, delta: float, max_h: float = MAX_HEIGHT) -> void:
	var h := Vector3(vel.x, 0.0, vel.z)
	if h.length() < 0.05 or not body.is_on_floor():
		return
	var fwd: Vector3 = h.normalized() * maxf(h.length() * delta, 0.08)
	var start: Transform3D = body.global_transform
	if not body.test_move(start, fwd):
		return                                           # nothing in the way
	var up := Vector3(0.0, max_h, 0.0)
	if body.test_move(start, up):
		return                                           # no head room to step up
	var raised: Transform3D = start.translated(up)
	if body.test_move(raised, fwd):
		return                                           # still blocked up there: a wall, not a step
	var over: Transform3D = raised.translated(fwd)
	var hit := KinematicCollision3D.new()
	if not body.test_move(over, Vector3(0.0, -(max_h + 0.05), 0.0), hit):
		return                                           # no floor beyond
	if hit.get_normal().y < 0.7:
		return                                           # too steep to stand on
	var rise: float = max_h - hit.get_travel().length()
	if rise > 0.02:
		body.global_position.y += rise + 0.02
