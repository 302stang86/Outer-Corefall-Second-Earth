class_name Haze
extends CanvasLayer
# Groggy, confused vision: the 3D world blurs, ghosts, sways and darkens at the edges. The interface stays sharp.

const CODE := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	// 0 in the middle of the screen, 1 toward the edges: the middle stays readable.
	float edge = smoothstep(0.12, 0.8, length(uv - 0.5) * 1.5);
	vec2 wob = vec2(sin(t * 0.9 + uv.y * 6.0), cos(t * 0.7 + uv.x * 5.0)) * 0.004 * strength * (0.3 + edge);
	float lod = strength * (0.35 + 3.2 * edge);
	vec3 col = textureLod(screen_tex, uv + wob, lod).rgb;
	vec2 off = vec2(0.006, 0.003) * strength * edge * (0.5 + 0.5 * sin(t * 0.6));
	vec3 ghost = textureLod(screen_tex, uv + wob * 3.0 + off, lod + 0.5).rgb;
	col = mix(col, ghost, 0.3 * strength * edge);
	col = mix(col, vec3(0.04, 0.05, 0.07), edge * strength * 0.75);
	float blink = pow(0.5 + 0.5 * sin(t * 0.5), 8.0);
	col *= 1.0 - blink * 0.4 * strength;
	float g = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(g), 0.25 * strength) + vec3(0.03) * strength;
	COLOR = vec4(col, 1.0);
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial
var _strength := 0.0
var _tween: Tween

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sh := Shader.new()
	sh.code = CODE
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)

func set_strength(target: float, seconds: float = 1.0) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_rect.visible = true
	_tween = create_tween()
	_tween.tween_method(_apply, _strength, target, max(seconds, 0.01))
	if target <= 0.001:
		_tween.tween_callback(func(): _rect.visible = false)

func _apply(v: float) -> void:
	_strength = v
	_mat.set_shader_parameter("strength", v)
