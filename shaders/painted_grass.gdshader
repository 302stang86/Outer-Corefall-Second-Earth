shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Painted Frontier look (Test World only): same wind and trampling as grass.gdshader, painted sage / leaf-green colours.
uniform vec2 wind_dir = vec2(0.86, 0.5);
uniform float wind_strength = 0.08;
uniform vec3 walker_pos = vec3(0.0);
varying float h;
varying float tone;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	h = UV.y;
	tone = INSTANCE_CUSTOM.r;
	float phase = INSTANCE_CUSTOM.g * 6.283 + UV.x * 5.0;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tall = max(world.y - root.y, 0.0);
	float gust = 0.5 + 0.5 * sin(dot(root.xz, wind_dir) * 0.15 - TIME * (1.2 + 2.0 * wind_strength));
	float push = wind_strength * (0.2 + 1.1 * gust);
	float flutter = sin(TIME * (3.0 + 2.0 * tone) + phase + dot(root.xz, wind_dir) * 0.9) * 0.16 * (0.25 + wind_strength);
	float bend = pow(h, 1.7) * (push + flutter) * min(tall / max(h, 0.05), 0.9) * 0.8;
	vec3 offset = vec3(wind_dir.x, 0.0, wind_dir.y) * bend;
	offset.y -= bend * bend * 0.45;
	vec2 away = root.xz - walker_pos.xz;
	float d = length(away);
	float press = (1.0 - smoothstep(0.25, 1.1, d)) * step(abs(walker_pos.y - root.y), 2.5);
	offset.xz += away / max(d, 0.05) * press * h * 0.5;
	offset.y -= press * h * tall * 0.6;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world + offset, 1.0)).xyz;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.75));
}

void fragment() {
	// moss green at the root, leaf green in the middle, sunlit leaf and golden tips at the top
	vec3 base = mix(vec3(0.067, 0.125, 0.060), vec3(0.165, 0.296, 0.078), tone);
	vec3 tip = mix(vec3(0.397, 0.497, 0.127), vec3(0.630, 0.420, 0.190), smoothstep(0.55, 1.0, tone) * 0.55);
	ALBEDO = mix(base, tip, smoothstep(0.05, 1.0, h));
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = vec3(0.20, 0.30, 0.06) * h;
}
