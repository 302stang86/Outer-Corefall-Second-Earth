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
	vec3 c = COLOR.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	BACKLIGHT = c * 0.25;
}
