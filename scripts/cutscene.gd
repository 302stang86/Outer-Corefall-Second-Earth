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
uniform float sec = 0.0;
uniform float tint = 1.0;
uniform float glitch = 0.0;
uniform float dark = 1.0;
uniform float vhs = 0.0;
float vh(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 c = SCREEN_UV - vec2(0.5);
	float r = dot(c, c);
	c *= 1.0 + r * 0.25 * sec;
	vec2 uv = c + vec2(0.5);
	if (glitch > 0.0) {
		float band = floor(uv.y * 38.0 + floor(time_s * 14.0));
		float h = hash(vec2(band, floor(time_s * 14.0)));
		if (h > 1.0 - 0.5 * glitch) {
			uv.x += (hash(vec2(band, 3.0)) - 0.5) * 0.18 * glitch;
		}
	}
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
	if (sec > 0.0 && vhs > 0.5) {
		// Preview look: the VHS tape recipe from Mitchell's Video Styler (jumping scan lines, rolling band, static fuzz) plus a green hue.
		float ln = floor(uv.y * 1080.0 / 3.0);
		float jit = (vh(vec2(ln, floor(time_s * 24.0))) - 0.5) * 2.0 / 1920.0;
		float bnd = smoothstep(0.04, 0.0, abs(uv.y - fract(1.0 - time_s * 0.17)));
		jit += bnd * (vh(vec2(ln, time_s)) - 0.5) * 30.0 / 1920.0;
		vec2 pp = uv + vec2(jit, 0.0);
		float sh = 4.0 / 1920.0;
		vec3 v = vec3(texture(screen_tex, pp + vec2(sh, 0.0)).r, (texture(screen_tex, pp).g + texture(screen_tex, pp + vec2(sh * 0.5, 0.0)).g) * 0.5, texture(screen_tex, pp - vec2(sh, 0.0)).b);
		float lv = dot(v, vec3(0.299, 0.587, 0.114));
		v = mix(vec3(lv), v, 0.8) * 0.9 + 0.06;
		v = mix(v, vec3(lv) * vec3(0.62, 1.0, 0.7) + vec3(0.0, 0.02, 0.0), 0.8 * tint);
		v += (vh(uv * vec2(1920.0, 1080.0) + fract(time_s) * 311.0) - 0.5) * 0.12 + bnd * 0.08;
		v *= 0.93 + 0.07 * step(0.5, fract(uv.y * 1080.0 / 3.0));
		col = mix(col, v, sec);
		col *= mix(1.0, dark, sec);
	} else if (sec > 0.0) {
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 cam_col = vec3(lum * 1.1) * vec3(0.7, 1.0, 0.78) + vec3(0.0, 0.015, 0.0);
		col = mix(col, cam_col, sec * tint);
		col *= 1.0 - 0.16 * sec * (0.5 + 0.5 * sin(uv.y * 540.0 * 6.2831));
		col += sec * 0.035 * smoothstep(0.92, 1.0, sin(uv.y * 3.0 - time_s * 0.6));
		col += (g - 0.5) * 0.05 * sec;
	}
	if (glitch > 0.6) {
		col = mix(col, vec3(g), (glitch - 0.6) * 2.0);
	}
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
"""

# ChatGPT's Batch C look (Test World "play the opening" preview only): exact recipe for the camera grade, glitch bands, overlay,
# subtitle plate and title card. Used when ShuttleInterior.new_look is on.
const GRADE_C := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float time_s = 0.0;
uniform float sec = 0.0;
uniform float t_tint = 0.12;
uniform float d_desat = 0.08;
uniform float scan_a = 0.03;
uniform float noise_a = 0.006;
uniform float glitch = 0.0;
const float GP[6] = float[6](0.0, 0.2, 0.4, 0.6, 0.8, 1.0);
const float GB[6] = float[6](0.0, 1.0, 1.0, 2.0, 2.0, 3.0);
const float GH[6] = float[6](0.0, 3.0, 5.0, 7.0, 10.0, 12.0);
const float GO[6] = float[6](0.0, 1.0, 3.0, 5.0, 8.0, 12.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float interp(float arr[6], float g) {
	for (int i = 0; i < 5; i++) {
		if (g <= GP[i + 1]) {
			float k = clamp((g - GP[i]) / (GP[i + 1] - GP[i]), 0.0, 1.0);
			return mix(arr[i], arr[i + 1], k);
		}
	}
	return arr[5];
}
void fragment() {
	vec2 uv = SCREEN_UV;
	float py = uv.y * 1080.0;
	if (glitch > 0.0) {
		float nb = floor(interp(GB, glitch));
		float bh = interp(GH, glitch);
		float mo = interp(GO, glitch);
		float seed = floor(time_s * 14.0);
		for (int i = 0; i < 3; i++) {
			if (float(i) < nb) {
				float y0 = hash(vec2(float(i), seed)) * 1080.0;
				if (py >= y0 && py < y0 + bh) {
					float sgn = hash(vec2(float(i), seed + 7.0)) > 0.5 ? 1.0 : -1.0;
					uv.x = clamp(uv.x + sgn * mo / 1920.0, 0.0, 1.0);
				}
			}
		}
	}
	vec3 col = texture(screen_tex, uv).rgb;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(l), d_desat * sec);
	col = mix(col, col * vec3(0.655, 0.706, 0.667), t_tint * sec);
	if (mod(floor(py), 4.0) < 1.0) {
		col = mix(col, vec3(0.078, 0.098, 0.114), scan_a * sec);
	}
	float n = (hash(floor(vec2(uv.x * 1920.0, py)) + floor(time_s * 8.0)) - 0.5) * 2.0 * noise_a * sec;
	COLOR = vec4(max(col + vec3(n), vec3(0.0)), 1.0);
}
"""
const FONT_DIR := "res://assets/fonts/opening_batch_c/"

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
var _sec_on := false
var _sec_amt := 0.0
var _tint_want := 1.0
var _tint := 1.0
var _glitch := 0.0
var _c := false                 # Batch C look on
var _ui: Control                # 1920 x 1080 logical layer, scaled to fit the window
var _c_back: Panel
var _c_cam: Label
var _c_dot: Panel
var _c_rec: Label
var _c_stamp: Label
var _c_sub: Panel
var _c_sub_label: Label
var _c_plate: Panel
var _c_plate_label: Label
var _c_title_bg: ColorRect
var _c_title: Control
var _c_title_big: Label
var _c_title_small: Label
var _c_hull := false
var _f_mono: Font
var _f_reg: Font
var _f_bold: Font
var _f_grot: Font
var _cam_label: Label
var _rec_label: Label
var _stamp_label: Label
var _clock_s := 14.0 * 3600.0 + 31.0 * 60.0 + 41.0
var stamp_prefix := "E2  SPRING  DAY 01"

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
	_c = ShuttleInterior.new_look
	sh.code = GRADE_SHADER      # Batch C's own grade (GRADE_C) was far too faint: the original camera look stays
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
	_cam_label = _sec_label(Control.PRESET_TOP_LEFT, 40, 108, "")
	_rec_label = _sec_label(Control.PRESET_TOP_LEFT, 40, 140, "REC")
	_rec_label.add_theme_color_override("font_color", Color(1, 0.25, 0.2))
	_stamp_label = _sec_label(Control.PRESET_TOP_LEFT, 40, 172, "")
	_cam_label.visible = false
	_rec_label.visible = false
	_stamp_label.visible = false
	var hint := Label.new()
	hint.text = "Space: next line     Enter: skip scene"
	hint.modulate = Color(1, 1, 1, 0.5)
	hint.add_theme_font_size_override("font_size", 14)
	UITheme.anchor(hint, Control.PRESET_TOP_RIGHT, -330, 30, -20, 60)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(hint)
	if _c:
		_build_c()

func _load_font(file: String) -> Font:
	var p := FONT_DIR + file
	if ResourceLoader.exists(p):
		var f = load(p)
		if f is Font:
			return f
	return null

func _c_label(parent: Control, rect: Rect2, font: Font, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func _c_box(parent: Control, rect: Rect2, color: Color, radius: int = 0) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	return p

func _build_c() -> void:
	_f_mono = _load_font("DejaVuSansMono.ttf")
	_f_reg = _load_font("DejaVuSans.ttf")
	_f_bold = _load_font("DejaVuSans-Bold.ttf")
	var grot := _load_font("SpaceGrotesk_700Bold.ttf")
	if grot == null:
		grot = _f_bold
	if grot != null:
		var fv := FontVariation.new()
		fv.base_font = grot
		fv.spacing_glyph = 8
		_f_grot = fv
	_ui = Control.new()
	_ui.size = Vector2(1920, 1080)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ui)
	# the camera overlay
	_c_back = _c_box(_ui, Rect2(56, 44, 422, 112), Color("14191D", 0.74), 4)
	_c_cam = _c_label(_ui, Rect2(72, 53, 400, 30), _f_mono, 24, Color("D5CFC0"))
	_c_dot = _c_box(_ui, Rect2(75, 91, 10, 10), Color("E15D60"), 5)
	_c_rec = _c_label(_ui, Rect2(94, 84, 120, 24), _f_mono, 18, Color("D5CFC0"))
	_c_rec.text = "REC"
	_c_stamp = _c_label(_ui, Rect2(72, 117, 400, 24), _f_mono, 18, Color("C0C9C3"))
	for n in [_c_back, _c_cam, _c_dot, _c_rec, _c_stamp]:
		n.visible = false
	# subtitle and speaker plate (live text)
	_c_sub = _c_box(_ui, Rect2(336, 948, 1248, 70), Color("14181C", 0.9), 6)
	var sbs: StyleBoxFlat = _c_sub.get_theme_stylebox("panel")
	sbs.set_border_width_all(1)
	sbs.border_color = Color("C0C9C3", 0.2)
	_c_sub_label = _c_label(_c_sub, Rect2(28, 0, 1192, 70), _f_reg, 34, Color("FFF1D6"))
	_c_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_c_sub_label.add_theme_constant_override("line_spacing", 45 - 40)
	_c_sub.visible = false
	_c_plate = _c_box(_ui, Rect2(336, 902, 160, 38), Color("14181C", 0.94), 0)
	var pbs: StyleBoxFlat = _c_plate.get_theme_stylebox("panel")
	pbs.border_width_left = 3
	pbs.border_color = Color("65B5C9")
	_c_plate_label = _c_label(_c_plate, Rect2(12, 0, 240, 38), _f_bold, 22, Color("D5CFC0"))
	_c_plate.visible = false
	# title card: live text only
	_c_title_bg = ColorRect.new()
	_c_title_bg.color = Color("08090B")
	_c_title_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c_title_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c_title_bg.modulate.a = 0.0
	_root.add_child(_c_title_bg)
	_c_title = Control.new()
	_c_title.size = Vector2(1920, 1080)
	_c_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c_title.modulate.a = 0.0
	_root.add_child(_c_title)
	_c_title_big = _c_label(_c_title, Rect2(140, 374, 1640, 200), _f_grot, 156, Color("D5CFC0"), HORIZONTAL_ALIGNMENT_CENTER)
	_c_title_big.text = "OUTER COREFALL"
	_c_box(_c_title, Rect2(400, 549, 470, 2), Color("C0C9C3", 0.55))
	_c_box(_c_title, Rect2(1050, 549, 470, 2), Color("C0C9C3", 0.55))
	_c_box(_c_title, Rect2(880, 548, 160, 4), Color("65B5C9"))
	var fv2 := FontVariation.new()
	if _f_reg != null:
		fv2.base_font = _f_reg
	fv2.spacing_glyph = 12
	_c_title_small = _c_label(_c_title, Rect2(260, 570, 1400, 80), fv2, 48, Color("C0C9C3"), HORIZONTAL_ALIGNMENT_CENTER)
	_c_title_small.text = "SECOND EARTH"
	if _f_grot != null:
		var w := _f_grot.get_string_size("OUTER COREFALL", HORIZONTAL_ALIGNMENT_LEFT, -1, 156).x
		if w > 1640.0:
			_c_title_big.add_theme_font_size_override("font_size", int(156.0 * 1640.0 / w))

func _c_fit() -> void:
	var vp := _root.get_viewport_rect().size
	var k := minf(vp.x / 1920.0, vp.y / 1080.0)
	_ui.scale = Vector2(k, k)
	_ui.position = (vp - Vector2(1920, 1080) * k) * 0.5
	_c_title.scale = _ui.scale
	_c_title.position = _ui.position

func _count_lines(text: String, font: Font, size: int, width: float) -> int:
	if font == null:
		return 1
	var p := TextParagraph.new()
	p.add_string(text, font, size)
	p.width = width
	return p.get_line_count()

func _c_say(speaker: String, text: String) -> void:
	var size := 34
	var lines := _count_lines(text, _f_reg, size, 1192.0)
	if lines > 2:
		size = 32
		lines = _count_lines(text, _f_reg, size, 1192.0)
	if lines > 2:
		push_warning("Subtitle needs %d lines at 32 px, shorten it: %s" % [lines, text])
	var h := 70.0 if lines <= 1 else (115.0 if lines == 2 else 45.0 * lines + 25.0)
	_c_sub.position = Vector2(336, 1018.0 - h)
	_c_sub.size = Vector2(1248, h)
	_c_sub_label.size = Vector2(1192, h)
	_c_sub_label.add_theme_font_size_override("font_size", size)
	_c_sub_label.text = text
	var nw := 120.0
	if _f_bold != null:
		nw = clampf(_f_bold.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 24.0, 120.0, 270.0)
	_c_plate.size = Vector2(nw, 38)
	_c_plate.position = Vector2(336, 1018.0 - h - 46.0)
	_c_plate_label.size = Vector2(nw - 12.0, 38)
	_c_plate_label.text = speaker
	_c_sub.visible = true
	_c_plate.visible = true

func _sec_label(preset: int, x: float, y: float, txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(0.78, 1.0, 0.82))
	l.add_theme_color_override("font_outline_color", Color(0, 0.1, 0.02))
	l.add_theme_constant_override("outline_size", 4)
	UITheme.anchor(l, preset, x, y, x + 520, y + 30)
	_root.add_child(l)
	return l

# Security-camera look: green-grey picture, scanlines, camera name, REC dot and a running date and time stamp.
func security_cam(on: bool, cam_name: String = "", tint: float = 1.0) -> void:
	if _ended:
		return
	_sec_on = on
	_tint_want = tint
	handheld = not on
	_c_hull = cam_name.contains("HULL")
	if _c and _c_cam != null:
		_c_cam.text = cam_name.replace("  ", " ")
		for n in [_c_back, _c_cam, _c_dot, _c_rec, _c_stamp]:
			n.visible = on
		return
	if _cam_label != null:
		_cam_label.text = cam_name
		_cam_label.visible = on
		_rec_label.visible = on
		_stamp_label.visible = on

func set_glitch(a: float) -> void:
	_glitch = clampf(a, 0.0, 1.0)

func _stamp_text() -> String:
	var t := int(_clock_s) % 86400
	return "%s%s%02d:%02d:%02d" % [stamp_prefix, " " if _c else "   ", t / 3600, (t / 60) % 60, t % 60]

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
	_sec_amt = move_toward(_sec_amt, 1.0 if _sec_on else 0.0, delta * 3.0)
	_clock_s += delta
	_tint = move_toward(_tint, _tint_want, delta * 4.0)
	if _c:
		_c_fit()
		if _c_stamp.visible:
			_c_stamp.text = _stamp_text()
			_c_dot.modulate.a = 1.0 if fmod(_time, 1.0) < 0.6 else 0.0
	if _stamp_label != null and _stamp_label.visible:
		_stamp_label.text = _stamp_text()
		_rec_label.modulate.a = 1.0 if fmod(_time, 1.2) < 0.7 else 0.15
	if _grade != null:
		_grade.set_shader_parameter("time_s", fmod(_time, 100.0))
		_grade.set_shader_parameter("sec", _sec_amt)
		_grade.set_shader_parameter("tint", _tint)
		_grade.set_shader_parameter("glitch", _glitch)
		_grade.set_shader_parameter("dark", 0.72 if _c else 1.0)
		_grade.set_shader_parameter("vhs", 1.0 if _c else 0.0)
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
	if not is_inside_tree():
		_ended = true      # the scene was reloaded or freed under us: stop quietly
		return 0.0
	await get_tree().process_frame
	if not is_inside_tree():
		_ended = true
		return 0.0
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
	text = ParentalControls.clean(text)
	_sub_label.text = text
	speaking.emit(speaker)
	if _c:
		_c_say(speaker, text)
	else:
		var vp_w := _root.get_viewport_rect().size.x
		_sub.custom_minimum_size.x = max(760.0, vp_w - 440.0)
		_plate.reset_size()
		_sub.reset_size()
		_sub.visible = true
		_plate.visible = true
	await get_tree().process_frame      # let the panel lay out before the first line, or it shows empty
	if _ended:
		return
	if not _c:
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
	if _c:
		_c_sub.visible = false
		_c_plate.visible = false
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
		var a: float = clamp(min(k * 4.0, (1.0 - k) * 4.0), 0.0, 1.0)
		if _c:
			_c_title_bg.modulate.a = a
			_c_title.modulate.a = a
		else:
			_title.modulate.a = a
	if not _ended:
		_title.modulate.a = 0.0
		if _c:
			_c_title_bg.modulate.a = 0.0
			_c_title.modulate.a = 0.0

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
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_Y:
			skip()
		elif event.button_index == JOY_BUTTON_A:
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
