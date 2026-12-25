shader_type spatial;
render_mode cull_back;

// Painted coat for the fox and wolf (Test World). The models carry their markings as vertex colours; this reads how light or dark each
// vertex is and looks that up on a four-colour ramp (the palette from the painted fur spec), so the existing markings stay where they are
// but the colours become muted and hand-painted. Colours are plain vec3 (linear) so the painted look leaves them alone.
uniform vec3 c0 = vec3(0.0545, 0.0513, 0.0423);
uniform vec3 c1 = vec3(0.1845, 0.0865, 0.0578);
uniform vec3 c2 = vec3(0.3968, 0.1441, 0.0545);
uniform vec3 c3 = vec3(0.6939, 0.6105, 0.4564);
uniform vec4 stops = vec4(0.03, 0.10, 0.24, 0.52);

varying float lum;

void vertex() {
	lum = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	float l = lum;
	vec3 c = mix(c0, c1, smoothstep(stops.x, stops.y, l));
	c = mix(c, c2, smoothstep(stops.y, stops.z, l));
	c = mix(c, c3, smoothstep(stops.z, stops.w, l));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	SPECULAR = 0.15;
}
