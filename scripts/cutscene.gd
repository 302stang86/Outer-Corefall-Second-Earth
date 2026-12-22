class_name Cutscene
extends Node
# A small cut-scene toolkit. A scene script calls these in order with "await":
#   shot(pos, look, fov)      jump the camera to a spot, looking at a point
#   move(pos, look, seconds)  glide the camera from where it is to a new spot
#   say(speaker, text)        subtitle with a name plate; waits for reading time or a key press
#   wait(seconds), fade_to(alpha, seconds), flash(color, seconds), shake(amount, seconds), spin(angle, seconds)
#   title_card(text, seconds)
# Space, E or a click moves to the next line. Enter skips the whole scene. Esc still pauses.

signal finished
signal speaking(who: String)

const GRADE_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float time_s = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - vec2(0.5);
	float r = dot(c, c);
	vec2 off = c * r * 0.012;
	vec3 col = vec3(texture(screen_tex, uv + off).r, texture(screen_tex, uv).g, texture(screen_tex, uv - off).b);
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, 0.92);
	col = (col - 0.5) * 1.14 + 0.5;
	col += vec3(-0.012, 0.004, 0.022) * (1.0 - l);
	col += vec3(0.03, 0.012, -0.012) * smoothstep(0.55, 1.0, l);
	col *= 1.0 - smoothstep(0.12, 0.62, r) * 0.6;
	float g = fract(sin(dot(uv * vec2(1920.0, 1080.0) + vec2(time_s * 61.0, time_s * 37.0), vec2(12.9898, 78.233))) * 43758.5453);
	col += (g - 0.5) * 0.055;
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
"""

var running := false
var cam: Camera3D
var _prev_cam: Camera3D
var _layer: CanvasLayer
var _root: Control
var _fade: ColorRect
var _flash: ColorRect
var _title: Label
var _sub: CyberPanel
var _sub_label: Label
var _plate: CyberPanel
var _plate_label: Label
var _ended := false
var _advance := false
var _dt := 0.016
var _grade: ShaderMaterial
var _dof: CameraAttributesPractical
var _time := 0.0
var handheld := true

var _pos := Vector3.ZERO
var _look := Vector3.FORWARD
var _fov := 60.0
var _roll := 0.0
var _shake := 0.0
var _shake_decay := 0.0
var _flash_a := 0.0
var _flash_decay := 1.0
var _mv := false
var _mv_t := 0.0
var _mv_dur := 1.0
var _mv_from_pos := Vector3.ZERO
var _mv_from_look := Vector3.ZERO
var _mv_to_pos := Vector3.ZERO
var _mv_to_look := Vector3.ZERO
var _spin := false
var _spin_t := 0.0
var _spin_dur := 1.0
var _spin_from := 0.0
var _spin_to := 0.0

func begin_scene() -> void:
	running = true
	_prev_cam = get_viewport().get_camera_3d()
	cam = Camera3D.new()
	cam.far = 4000.0
	_dof = CameraAttributesPractical.new()
	_dof.dof_blur_far_enabled = true
	_dof.dof_blur_near_enabled = true
	_dof.dof_blur_amount = 0.06
	cam.attributes = _dof
	add_child(cam)
	cam.make_current()
	_layer = CanvasLayer.new()
	_layer.layer = 9
	add_child(_layer)
	_root = Control.new()
	_root.theme = UITheme.make()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_root)
	var grade := ColorRect.new()
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = GRADE_SHADER
	_grade = ShaderMaterial.new()
	_grade.shader = sh
	grade.material = _grade
	_root.add_child(grade)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.anchor(bar, Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE, 0, 0 if top else -86, 0, 86 if top else 0)
		_root.add_child(bar)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 64)
	_title.add_theme_color_override("font_color", CyberDraw.ACCENT)
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.modulate.a = 0.0
	_root.add_child(_title)
	_sub = CyberPanel.new(14)
	_sub.custom_minimum_size = Vector2(760, 0)
	UITheme.anchor(_sub, Control.PRESET_BOTTOM_WIDE, 220, -200, -220, -100)
	_sub.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sub_label = Label.new()
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub_label.custom_minimum_size = Vector2(0, 60)
	_sub_label.add_theme_font_size_override("font_size", 24)
	_sub.add_child(_sub_label)
	_sub.visible = false
	_root.add_child(_sub)
	_plate = CyberPanel.new(8)
	_plate.chamfer = 8.0
	_plate.traces = false
	UITheme.anchor(_plate, Control.PRESET_BOTTOM_LEFT, 220, -250, 440, -206)
	_plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plate_label = Label.new()
	_plate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plate_label.add_theme_font_size_override("font_size", 22)
	_plate.add_child(_plate_label)
	_plate.visible = false
	_root.add_child(_plate)
	var hint := Label.new()
	hint.text = "Space: next line     Enter: skip scene"
	hint.modulate = Color(1, 1, 1, 0.5)
	hint.add_theme_font_size_override("font_size", 14)
	UITheme.anchor(hint, Control.PRESET_TOP_RIGHT, -330, 30, -20, 60)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(hint)

# ------------------------------------------------------------------ camera
func shot(pos: Vector3, look: Vector3, fov: float = 60.0) -> void:
	_pos = pos
	_look = look
	_fov = fov
	_mv = false

func move(pos: Vector3, look: Vector3, seconds: float) -> void:
	_mv_from_pos = _pos
	_mv_from_look = _look
	_mv_to_pos = pos
	_mv_to_look = look
	_mv_dur = max(seconds, 0.01)
	_mv_t = 0.0
	_mv = true

func shake(amount: float, seconds: float = 0.0) -> void:
	_shake = amount
	_shake_decay = amount / seconds if seconds > 0.0 else 0.0

func spin(angle: float, seconds: float) -> void:
	_spin_from = _roll
	_spin_to = angle
	_spin_dur = max(seconds, 0.01)
	_spin_t = 0.0
	_spin = true

func flash(color: Color, seconds: float) -> void:
	if _ended:
		return
	_flash.color = Color(color.r, color.g, color.b, 1.0)
	_flash_a = 1.0
	_flash_decay = 1.0 / max(seconds, 0.01)

func set_black(a: float) -> void:
	if _ended:
		return
	_fade.color.a = a

func _process(delta: float) -> void:
	_dt = delta
	if not running or _ended:
		return
	if _mv:
		_mv_t += delta
		var k := smoothstep(0.0, 1.0, clamp(_mv_t / _mv_dur, 0.0, 1.0))
		_pos = _mv_from_pos.lerp(_mv_to_pos, k)
		_look = _mv_from_look.lerp(_mv_to_look, k)
		if _mv_t >= _mv_dur:
			_mv = false
	if _spin:
		_spin_t += delta
		var ks := smoothstep(0.0, 1.0, clamp(_spin_t / _spin_dur, 0.0, 1.0))
		_roll = lerp(_spin_from, _spin_to, ks)
		if _spin_t >= _spin_dur:
			_spin = false
	var off := Vector3.ZERO
	if _shake > 0.0005:
		off = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake = max(_shake - _shake_decay * delta, 0.0)
	var dir := _look - _pos
	if dir.length() < 0.001:
		dir = Vector3.FORWARD
	var b := Basis.looking_at(dir.normalized(), Vector3.UP)
	b = b * Basis(Vector3(0, 0, 1), _roll)
	_time += delta
	if handheld:
		# a slow, small camera drift, like an operator holding the camera
		off += Vector3(sin(_time * 1.3) * 0.004, sin(_time * 1.7 + 1.0) * 0.003, sin(_time * 0.9) * 0.002)
		b = b * Basis(Vector3.RIGHT, sin(_time * 1.1) * 0.0035) * Basis(Vector3.UP, sin(_time * 0.8 + 2.0) * 0.0035) * Basis(Vector3(0, 0, 1), sin(_time * 0.7) * 0.003)
	cam.global_transform = Transform3D(b, _pos + off)
	cam.fov = _fov
	if _grade != null:
		_grade.set_shader_parameter("time_s", fmod(_time, 100.0))
	if _dof != null:
		var d := maxf(dir.length(), 0.5)
		_dof.dof_blur_far_distance = d * 1.6
		_dof.dof_blur_far_transition = d * 1.4
		_dof.dof_blur_near_distance = d * 0.55
		_dof.dof_blur_near_transition = d * 0.45
	if _flash_a > 0.0:
		_flash_a = max(_flash_a - _flash_decay * delta, 0.0)
		_flash.color.a = _flash_a

# ------------------------------------------------------------------ timing (all of these pause when the game is paused)
func _step() -> float:
	await get_tree().process_frame
	if _ended or get_tree().paused:
		return 0.0
	return _dt

func wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _ended:
		left -= await _step()

func fade_to(a: float, seconds: float) -> void:
	if _ended:
		return
	var a0 := _fade.color.a
	var t := 0.0
	while t < seconds and not _ended:
		t += await _step()
		if _ended:
			return
		_fade.color.a = lerp(a0, a, clamp(t / seconds, 0.0, 1.0))
	if not _ended:
		_fade.color.a = a

func say(speaker: String, text: String, hold: float = -1.0) -> void:
	if _ended:
		return
	_plate_label.text = speaker
	_sub_label.text = text
	speaking.emit(speaker)
	var vp_w := _root.get_viewport_rect().size.x
	_sub.custom_minimum_size.x = max(760.0, vp_w - 440.0)
	_plate.reset_size()
	_sub.reset_size()
	_sub.visible = true
	_plate.visible = true
	await get_tree().process_frame      # let the panel lay out before the first line, or it shows empty
	if _ended:
		return
	_sub.reset_size()
	_advance = false
	var total := hold if hold > 0.0 else 0.9 + 0.028 * text.length()
	var t := 0.0
	while t < total and not _ended and not (_advance and t > 0.25):
		t += await _step()
	if _ended:
		return
	_sub.visible = false
	_plate.visible = false
	speaking.emit("")
	await wait(0.1)

func title_card(text: String, seconds: float) -> void:
	if _ended:
		return
	_title.text = text
	var t := 0.0
	while t < seconds and not _ended:
		t += await _step()
		if _ended:
			return
		var k := t / seconds
		_title.modulate.a = clamp(min(k * 4.0, (1.0 - k) * 4.0), 0.0, 1.0)
	if not _ended:
		_title.modulate.a = 0.0

# ------------------------------------------------------------------ input and ending
func _input(event: InputEvent) -> void:
	if not running or _ended:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			skip()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_SPACE, KEY_E]:
			_advance = true
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		_advance = true
		get_viewport().set_input_as_handled()

func skip() -> void:
	if not _ended:
		_end()

func _end() -> void:
	_ended = true
	running = false
	_cleanup()
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
	if is_instance_valid(_prev_cam):
		_prev_cam.make_current()
	if cam != null and is_instance_valid(cam):
		cam.queue_free()
	finished.emit()

func _cleanup() -> void:
	pass
