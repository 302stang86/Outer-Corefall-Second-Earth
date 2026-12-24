shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Pond fish. UV.x runs head (0) to tail (1). The body wiggles from the middle to the tail, and the
// fish fades out the deeper it swims so it melts into the dark water.
uniform float water_y = 0.0;
uniform float fade_depth = 2.0;
uniform float swim_speed = 5.0;
uniform float amp = 0.07;
uniform float phase = 0.0;
varying float depth;
void vertex() {
	float t = UV.x;
	float w = smoothstep(0.2, 1.0, t);
	VERTEX.z += sin(TIME * swim_speed + phase - t * 5.5) * amp * (0.15 + w * 0.85);
	depth = water_y - (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.3;
	METALLIC = 0.25;
	SPECULAR = 0.6;
	float a = 1.0 - smoothstep(0.12, fade_depth, depth);
	ALPHA = clamp(a, 0.0, 1.0) * 0.96 * step(-0.03, depth);
}
