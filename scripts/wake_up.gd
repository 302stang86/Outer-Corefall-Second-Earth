class_name WakeUp
extends Node
# Opening scene: black screen, a slow fade into a hazy view of the ceiling, then the camera
# swings back to third person as the player gets up. Press E, Space or click to skip.

signal finished

const FADE_START := 0.8
const FADE_END := 5.4
const STAND_AT := 6.6
const PAN_START := 7.2
const PAN_END := 11.4
const LEAN_END := 10.4

var player: Player
var haze: Haze
var hud: HUD
var _cam: Camera3D
var _layer: CanvasLayer
var _black: ColorRect
var _t := 0.0
var _lying := Transform3D.IDENTITY
var _stood := false
var _haze_cleared := false
var _running := false
var _speed := 1.0

func begin(p: Player, h: Haze, hd: HUD, look_dir: Vector3) -> void:
	player = p
	haze = h
	hud = hd
	_running = true
	player.frozen = true
	player.yaw = atan2(-look_dir.x, -look_dir.z)
	player.pitch = -0.2
	player.model_holder.rotation.y = atan2(look_dir.x, look_dir.z)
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
	var pos := player.global_position + Vector3(0, 0.35, 0)
	_lying = Transform3D(Basis.looking_at(Vector3(0.1, 1.0, -0.35).normalized(), Vector3(0, 0, -1)), pos)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	add_child(_cam)
	_cam.global_transform = _lying
	_cam.make_current()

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

func _process(delta: float) -> void:
	if not _running:
		return
	_t += delta * _speed
	_black.color.a = 1.0 - smoothstep(FADE_START, FADE_END, _t)
	if _t >= FADE_END and not _haze_cleared:
		_haze_cleared = true
		haze.set_strength(0.0, 60.0)   # the fog clears slowly over about a minute
	if _t >= STAND_AT and not _stood:
		_stood = true
		player.model_holder.visible = true
		player.pose("Crouch", LEAN_END - STAND_AT)
	if _stood:
		var k := 1.0 - smoothstep(STAND_AT + 0.6, LEAN_END, _t)
		player.model_holder.rotation.x = 0.9 * k
	# Camera: lying on the cot looking up, breathing a little, then swinging back behind the player.
	var sway := Basis.from_euler(Vector3(sin(_t * 0.7) * 0.02, sin(_t * 0.5) * 0.03, sin(_t * 0.4) * 0.02))
	var base := Transform3D(_lying.basis * sway, _lying.origin + Vector3(0, sin(_t * 0.9) * 0.01, 0))
	var p := smoothstep(PAN_START, PAN_END, _t)
	_cam.global_transform = base.interpolate_with(player.camera.global_transform, p)
	if _t >= PAN_END:
		_finish()

func _finish() -> void:
	_running = false
	set_process(false)
	player.camera.make_current()
	_cam.queue_free()
	_layer.queue_free()
	player.model_holder.visible = true
	player.model_holder.rotation.x = 0.0
	hud.game_hud.visible = true
	player.frozen = false
	if not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	finished.emit()
