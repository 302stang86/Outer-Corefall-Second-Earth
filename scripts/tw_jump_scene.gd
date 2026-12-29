extends Cutscene
# Arrival scene after a crater transfer (Test World only): MC and Shela stand beside the parked Patrol, the canopy closes,
# and the camera glides back to the normal third-person view behind the player. No dialogue (add lines here later with say()).
# Everything is placed from the ship's own frame: +X is its right (starboard) side, -Z is its nose.

var ship: Node3D
var pivot: Node3D            # the canopy hinge (rotation.x 0 = closed, positive = front edge lifted)
var player: Player
var open_angle := 1.0
var _tw: Tween

func _w(x: float, y: float, z: float) -> Vector3:
	return ship.global_transform * Vector3(x, y, z)

func play() -> void:
	begin_scene()
	set_black(1.0)
	# 1. wide shot from the front right, ship and both of them in frame, canopy open
	shot(_w(6.6, 2.3, -6.4), _w(1.6, 1.1, -0.2), 52.0)
	await fade_to(0.0, 1.4)
	await wait(0.9)
	# 2. slow glide in along the starboard side toward the cockpit
	move(_w(5.0, 1.7, 0.6), _w(1.0, 1.5, -0.2), 3.6)
	await wait(2.4)
	# 3. the canopy closes
	_tw = create_tween()
	_tw.tween_property(pivot, "rotation:x", 0.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move(_w(3.6, 2.4, 2.4), _w(0.0, 2.0, -0.4), 2.8)
	await wait(2.8)
	await wait(0.5)
	# 4. back into the normal third-person view
	var cp := player.camera.global_position
	var cl := cp + (-player.camera.global_transform.basis.z) * 8.0
	move(cp, cl, 2.6)
	await wait(2.8)
	_end()

func _cleanup() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	if is_instance_valid(pivot):
		pivot.rotation.x = 0.0
