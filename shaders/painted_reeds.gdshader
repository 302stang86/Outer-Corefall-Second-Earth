// Painted Frontier look (Test World only): copy of reeds.gdshader with painted colours.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Pond reeds, cattails and bulrushes. UV.y is how high up the plant a point is (0 root, 1 tip).
// Low, slow wind sway with a gentle gust travelling across the pond.
uniform float amp = 0.05;
uniform float speed = 0.9;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float h = UV.y;
	float ph = root.x * 0.35 + root.z * 0.27;
	float s = sin(TIME * speed + ph) * 0.6 + sin(TIME * speed * 2.3 + ph * 1.7) * 0.25 + 0.35 * sin(TIME * 0.4 + root.x * 0.05);
	float s2 = sin(TIME * speed * 0.8 + ph * 1.3 + 1.7) * 0.5;
	VERTEX.x += s * amp * h * h;
	VERTEX.z += s2 * amp * h * h;
}
void fragment() {
	// Painted Frontier: stronger, cleaner greens, seed heads kept warm
	float greenish = step(COLOR.r, COLOR.g * 1.05);
	vec3 c = mix(COLOR.rgb, vec3(0.17, 0.30, 0.09), 0.5 * greenish) * 1.15;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = c * 0.25;
}
