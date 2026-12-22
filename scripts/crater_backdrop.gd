class_name CraterBackdrop
extends RefCounted
# The view outside the shuttle: real crater walls lit by a low sun (silver rims, dark shadowed floors),
# a purple glow hugging each rim, and curtains of aurora in the sky.

const TERRAIN := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 craters[3];
uniform vec3 sun_dir = vec3(0.2, 0.2, -0.95);
varying vec3 nrm;
varying vec3 wpos;
varying float hh;

float hfun(vec2 p) {
	float h = 0.0;
	for (int i = 0; i < 3; i++) {
		vec4 c = craters[i];
		float r = length(p - c.xy);
		float d = (r - c.z) / (c.z * 0.09);
		float rim = c.w * exp(-d * d);
		float wall = c.w * 0.6 * smoothstep(c.z * 0.5, c.z, r) * (1.0 - smoothstep(c.z, c.z * 1.05, r));
		float skirt = c.w * 0.45 * exp(-max(r - c.z, 0.0) / (c.z * 0.35)) * step(c.z, r);
		h = max(h, rim + wall + skirt);
	}
	float n = textureLod(noise_tex, p * 0.0005, 0.0).r - 0.5;
	float n2 = textureLod(noise_tex, p * 0.004, 0.0).r - 0.5;
	return h * (1.0 + 1.0 * n) + 14.0 * n2 * (0.3 + h / 80.0) + 10.0 * n;
}

void vertex() {
	vec2 p = VERTEX.xz;
	float h = hfun(p);
	float e = 9.0;
	nrm = normalize(vec3(hfun(p - vec2(e, 0.0)) - hfun(p + vec2(e, 0.0)), 2.0 * e, hfun(p - vec2(0.0, e)) - hfun(p + vec2(0.0, e))));
	VERTEX.y = h;
	hh = h;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 N = normalize(nrm);
	vec3 L = normalize(sun_dir);
	float diff = max(dot(N, L), 0.0);
	vec3 V = normalize(CAMERA_POSITION_WORLD - wpos);
	float fres = pow(1.0 - max(dot(N, V), 0.0), 3.0);
	float rock = textureLod(noise_tex, wpos.xz * 0.012, 0.0).r;
	float rock2 = textureLod(noise_tex, wpos.xz * 0.05, 0.0).r;
	vec3 base = mix(vec3(0.045, 0.045, 0.065), vec3(0.22, 0.23, 0.28), rock * 0.7 + rock2 * 0.3);
	float high = smoothstep(6.0, 50.0, hh);
	vec3 silver = vec3(0.80, 0.85, 0.97);
	vec3 col = base * (0.22 + diff * 1.5);
	col += silver * high * diff * 1.0;
	col += silver * pow(diff, 8.0) * high * 0.9;
	col += vec3(0.5, 0.22, 1.0) * (fres * 0.25 + high * 0.14);
	ALBEDO = col;
}
"""

const AURA := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 6.0 + TIME * 0.02, UV.y * 0.5)).r;
	float a = pow(1.0 - UV.y, 2.2) * (0.25 + n * 0.6);
	ALBEDO = mix(vec3(0.55, 0.25, 1.0), vec3(0.8, 0.6, 1.0), 1.0 - UV.y);
	ALPHA = a * 0.55;
}
"""

const AURORA := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
void vertex() {
	VERTEX.z += sin(VERTEX.x * 0.006 + TIME * 0.15) * 90.0 + sin(VERTEX.x * 0.017 - TIME * 0.1) * 30.0;
}
void fragment() {
	float s = sin(UV.x * 55.0 + sin(UV.x * 9.0 + TIME * 0.3) * 2.5) * 0.5 + 0.5;
	float s2 = sin(UV.x * 23.0 - TIME * 0.2) * 0.5 + 0.5;
	float v = smoothstep(0.0, 0.25, 1.0 - UV.y) * smoothstep(1.0, 0.35, 1.0 - UV.y);
	vec3 g = mix(vec3(0.1, 1.0, 0.55), vec3(0.6, 0.25, 1.0), smoothstep(0.2, 0.9, 1.0 - UV.y));
	ALBEDO = g * 1.3;
	ALPHA = clamp(s * s2 * v * 0.8, 0.0, 1.0);
}
"""

static func _noise() -> NoiseTexture2D:
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.fractal_type = FastNoiseLite.FRACTAL_FBM
	fn.fractal_octaves = 4
	fn.frequency = 0.012
	fn.seed = 7
	var t := NoiseTexture2D.new()
	t.noise = fn
	t.width = 512
	t.height = 512
	t.seamless = true
	return t

# ground: the node that rises toward the shuttle. st: the whole set (for the aurora).
static func build(st: Node3D, ground: Node3D) -> void:
	var nt := _noise()
	var pm := PlaneMesh.new()
	pm.size = Vector2(5200, 5200)
	pm.subdivide_width = 420
	pm.subdivide_depth = 420
	var terrain := MeshInstance3D.new()
	terrain.mesh = pm
	var tsh := Shader.new()
	tsh.code = TERRAIN
	var tm := ShaderMaterial.new()
	tm.shader = tsh
	tm.set_shader_parameter("noise_tex", nt)
	var craters := [Vector4(0, 0, 700, 75), Vector4(-700, 1000, 420, 55), Vector4(300, -1100, 300, 45)]
	tm.set_shader_parameter("craters", craters)
	terrain.material_override = tm
	terrain.extra_cull_margin = 4000.0
	ground.add_child(terrain)
	var ash := Shader.new()
	ash.code = AURA
	var am := ShaderMaterial.new()
	am.shader = ash
	am.set_shader_parameter("noise_tex", nt)
	for c in craters:
		var cy := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = c.z * 1.02
		cm.bottom_radius = c.z * 1.02
		cm.height = 110.0
		cm.radial_segments = 96
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		cy.mesh = cm
		cy.material_override = am
		cy.position = Vector3(c.x, c.w * 0.6 + 40.0, c.y)
		cy.extra_cull_margin = 2000.0
		ground.add_child(cy)
	var asd := Shader.new()
	asd.code = AURORA
	var aum := ShaderMaterial.new()
	aum.shader = asd
	for cfg in [[Vector3(-1500, 520, -250), 2600.0, 90.0], [Vector3(-1100, 640, 650), 1800.0, 70.0]]:
		var q := MeshInstance3D.new()
		var pl := PlaneMesh.new()
		pl.size = Vector2(cfg[1], 520.0)
		pl.orientation = PlaneMesh.FACE_Z
		pl.subdivide_width = 120
		q.mesh = pl
		q.material_override = aum
		q.position = cfg[0]
		q.rotation_degrees = Vector3(0, cfg[2], 0)
		q.extra_cull_margin = 3000.0
		st.add_child(q)
