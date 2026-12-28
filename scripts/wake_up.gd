class_name WakeUp
extends Node
# Opening scene: black screen, a slow fade into a hazy view of the ceiling from the bed. The player's own eyes stay the camera while
# they sit up, swing their legs over the edge of the bed and stand (first person, the body is not drawn). Then the camera pulls back
# into the normal third-person view and the body appears. Press E, Space or click to skip.

signal finished

const FADE_START := 0.8
const FADE_END := 5.4
const SHOW_AT := 6.0        # (unused now: the body stays hidden until the pull-back)
const SIT_A := 6.8          # torso rises
const SIT_B := 8.8
const TURN_A := 8.6         # swing around and put the legs over the edge
const TURN_B := 10.2
const STAND_A := 11.0       # push up and stand
const STAND_B := 13.0
const PAN_START := 12.4     # camera blends to the normal third-person view
const PAN_END := 14.0

# Positions are meters from the center of the house (see HouseLayout): the bed's mattress top is 0.70 m high.
const BED_HIPS := Vector3(-5.56, 0.0, -4.5)       # hips while lying
const EDGE_HIPS_X := -4.81                         # hips while sitting on the east edge
const STAND_SPOT := Vector3(-4.4, 0.0, -4.5)      # where the character ends up standing
const MATTRESS := 0.70
const FLOOR := 0.05
const THIGH := 0.41
const SHIN_TOP := 0.53

var player: Player
var haze: Haze
var hud: HUD
var _cam: Camera3D
var _layer: CanvasLayer
var _black: ColorRect
var _t := 0.0
var _lying := Transform3D.IDENTITY
var _side := Transform3D.IDENTITY
var _shown := false
var _haze_cleared := false
var _running := false
var _speed := 1.0
var _house := Vector3.ZERO
var _pose: WakePose
var _hip_rest := Vector3(0, 0.95, 0)
var _hips_now := Vector3.ZERO     # hips, meters from the house centre (set by _apply_body)

func begin(p: Player, h: Haze, hd: HUD, look_dir: Vector3, house: Vector3) -> void:
	player = p
	haze = h
	hud = hd
	_house = house
	_running = true
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.global_position = house + STAND_SPOT + Vector3(0, FLOOR + 0.02, 0)
	player.yaw = atan2(-look_dir.x, -look_dir.z)
	player.pitch = -0.2
	player.model_holder.visible = false
	hud.game_hud.visible = false
	_layer = CanvasLayer.new()
	_layer.layer = 8
	add_child(_layer)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 1)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_black)
	haze.set_strength(1.0, 0.01)
	# The body bends through a modifier on its skeleton.
	var sks := player.model.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		var sk: Skeleton3D = sks[0]
		_pose = WakePose.new()
		_pose.name = "WakePose"
		sk.add_child(_pose)
		var hi := sk.find_bone("Hips")
		if hi >= 0:
			_hip_rest = sk.get_bone_global_rest(hi).origin * player.model.scale
	# First view: on the pillow, looking at the ceiling. Then a side view across the bed.
	var head := house + Vector3(BED_HIPS.x, MATTRESS + 0.28, BED_HIPS.z - 0.6)
	_lying = Transform3D(Basis.looking_at(Vector3(0.1, 1.0, -0.35).normalized(), Vector3(0, 0, -1)), head)
	var side_pos := house + Vector3(-3.7, 1.55, -3.2)
	var look_at := house + Vector3(-5.1, 0.85, -4.5)
	_side = Transform3D(Basis.looking_at((look_at - side_pos).normalized(), Vector3.UP), side_pos)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	add_child(_cam)
	_cam.global_transform = _lying
	_cam.make_current()
	_apply_body()

# Jumps to the end of the scene (used by the test shortcuts).
func skip_now() -> void:
	if _running:
		_t = PAN_END

func _input(event: InputEvent) -> void:
	if not _running:
		return
	var skip := false
	if event is InputEventKey and event.pressed and not event.echo:
		skip = event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
	elif (event is InputEventMouseButton or event is InputEventJoypadButton) and event.pressed:
		skip = true
	if skip:
		_speed = 9.0
		get_viewport().set_input_as_handled()

# Places and bends the body for the current time.
func _apply_body() -> void:
	var sit := smoothstep(SIT_A, SIT_B, _t)
	var turn := smoothstep(TURN_A, TURN_B, _t)
	var k := smoothstep(STAND_A, STAND_B, _t)
	var holder := player.model_holder
	var yaw := (PI * 0.5) * turn
	var rx := -PI * 0.5 * (1.0 - k)
	holder.rotation = Vector3(rx, yaw, 0.0)
	# Hips: lying on the mattress, slide to the edge while turning, then rise as the feet take the weight.
	var hips := Vector3.ZERO
	if k <= 0.0:
		hips = Vector3(lerpf(BED_HIPS.x, EDGE_HIPS_X, turn), FLOOR + 0.77, BED_HIPS.z)
		hips.y = lerpf(MATTRESS + 0.12, MATTRESS + 0.13, turn)
		if turn <= 0.0:
			hips.y = MATTRESS + 0.12 + 0.02 * sin(_t * 1.1)   # breathing
	else:
		var a := k * PI * 0.5
		hips = Vector3(STAND_SPOT.x - THIGH * cos(a), FLOOR + SHIN_TOP + THIGH * sin(a) + 0.01 + 0.24 * (1.0 - k) * (1.0 - k) - 0.0, STAND_SPOT.z)
		hips.y = maxf(hips.y, FLOOR + 0.02)
	_hips_now = hips
	holder.global_position = _house + hips - holder.global_transform.basis * _hip_rest
	if _pose != null:
		var slouch := sit * (1.0 - k)
		_pose.spine = 45.0 * sit * (1.0 - k)
		_pose.chest = 45.0 * sit * (1.0 - k)
		_pose.neck = 12.0 * slouch
		_pose.head = 0.0
		_pose.knee = 90.0 * turn * (1.0 - k)
		_pose.arm = 0.0

func _process(delta: float) -> void:
	if not _running:
		return
	_t += delta * _speed
	_black.color.a = 1.0 - smoothstep(FADE_START, FADE_END, _t)
	if _t >= FADE_END and not _haze_cleared:
		_haze_cleared = true
		haze.set_strength(0.0, 60.0)   # the fog clears slowly over about a minute
	_apply_body()
	# Camera: the player's eyes (first person) the whole way up; then back behind the player.
	var p := smoothstep(PAN_START, PAN_END, _t)
	if p > 0.3 and not _shown:
		_shown = true                     # the body appears once the camera has left the head
		player.model_holder.visible = true
	_cam.global_transform = _eye_view().interpolate_with(player.camera.global_transform, p)
	if _t >= PAN_END:
		_finish()

# The view from the player's eyes: lying looking up, sitting up, looking down at the legs going over the edge, standing.
func _eye_view() -> Transform3D:
	var sit := smoothstep(SIT_A, SIT_B, _t)
	var turn := smoothstep(TURN_A, TURN_B, _t)
	var k := smoothstep(STAND_A, STAND_B, _t)
	var th := (PI * 0.5) * sit * (1.0 - k)           # how far the torso has risen from lying flat
	var phi := (PI * 0.5) * turn                      # which way they face: +z (feet end of the bed) to +x (the east edge)
	var h := Vector3(sin(phi), 0.0, cos(phi))
	var eye := _hips_now + Vector3(0.0, 0.06 + 0.58 * sin(th), 0.0) - h * (0.58 * cos(th)) + h * (0.08 * sin(th) * (1.0 - k))
	eye.y += sin(_t * 0.9) * 0.01 * (1.0 - sit)       # breathing
	var pitch := lerpf(1.40, -0.12, smoothstep(SIT_A + 0.3, SIT_B + 0.2, _t))
	pitch += -0.4 * sin(PI * turn)                    # glance down at the feet
	pitch = lerpf(pitch, -0.2, k)
	var f := Vector3(cos(pitch) * sin(phi), sin(pitch), cos(pitch) * cos(phi))
	var up := Vector3.UP * cos(pitch) - h * sin(pitch)
	var sw := Basis.from_euler(Vector3(sin(_t * 0.7) * 0.02, sin(_t * 0.5) * 0.03, sin(_t * 0.4) * 0.02) * (1.0 - k))
	return Transform3D(Basis.looking_at(f, up) * sw, _house + eye)

func _finish() -> void:
	_running = false
	set_process(false)
	player.camera.make_current()
	_cam.queue_free()
	_layer.queue_free()
	if _pose != null and is_instance_valid(_pose):
		_pose.queue_free()
	player.global_position = _house + STAND_SPOT + Vector3(0, FLOOR + 0.02, 0)
	player.model_holder.position = Vector3.ZERO
	player.model_holder.visible = true
	player.model_holder.rotation = Vector3(0.0, PI * 0.5, 0.0)
	hud.game_hud.visible = true
	player.frozen = false
	if not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	finished.emit()
