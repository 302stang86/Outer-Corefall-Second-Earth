// Painted Frontier look (Test World only): copy of leaves.gdshader using the painted leaf picture.
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform vec2 wind_dir = vec2(0.86, 0.5);
uniform float wind_strength = 0.18;
float gust_at(vec2 xz, float time) {
	return 0.5 + 0.5 * sin(dot(xz, wind_dir) * 0.08 - time * (0.6 + 1.2 * wind_strength));
}
vec3 tree_sway(vec3 world, vec3 root, vec4 weight, float time) {
	float g = gust_at(root.xz, time);
	float push = wind_strength * (0.3 + 1.1 * smoothstep(0.35, 0.85, g)) + pow(wind_strength, 3.0) * 0.9;
	float trunk = weight.r * weight.r * (push * 0.22 + sin(time * 1.1 + root.x * 0.3) * 0.05 * (0.3 + wind_strength));
	float limb = weight.g * (0.04 + wind_strength * 0.20 + pow(wind_strength, 3.0) * 0.14) * (0.5 + g);
	float phase = weight.b * 6.283;
	vec3 offset = vec3(wind_dir.x, 0.0, wind_dir.y) * (trunk + limb * (0.6 + sin(time * 2.1 + phase)));
	offset.y += limb * 0.55 * sin(time * 2.7 + phase * 1.7);
	offset.xz += vec2(-wind_dir.y, wind_dir.x) * limb * 0.45 * sin(time * 1.7 + phase * 2.3);
	return offset;
}
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
varying float shade;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 offset = tree_sway(world, root, COLOR, TIME);
	float tip = length(UV - vec2(0.5));
	float quick = sin(TIME * (6.0 + 5.0 * wind_strength) + dot(VERTEX, vec3(7.1, 5.3, 6.7)));
	offset += (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz * quick * tip * (0.012 + 0.07 * wind_strength * (0.4 + gust_at(world.xz, TIME)));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world + offset, 1.0)).xyz;
	shade = UV2.x;
}

void fragment() {
	vec4 t = texture(leaf_tex, UV);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	// Painted Frontier: the painted leaf picture is used as it is, lit slightly warmer on top and cooler underneath.
	vec3 c = t.rgb * mix(0.78, 1.18, shade);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = vec3(0.25, 0.34, 0.08);
}
