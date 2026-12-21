shader_type spatial;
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
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world += tree_sway(world, MODEL_MATRIX[3].xyz, COLOR, TIME);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = 0.95;
}
