class_name CraterBackdrop
extends RefCounted
# The view outside the shuttle: real crater walls lit by a low sun (silver rims, dark shadowed floors),
# a purple glow hugging each rim, and curtains of aurora in the sky.

const TERRAIN := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D cliff_tex : repeat_enable, filter_linear_mipmap, source_color;
uniform sampler2D grass_tex : repeat_enable, filter_linear_mipmap, source_color;
uniform vec4 craters[3];
uniform vec3 sun_dir = vec3(0.2, 0.2, -0.95);
varying vec3 nrm;
varying vec3 wpos;
varying vec3 lpos;
varying float hh;

float hfun(vec2 p) {
	float h = 0.0;
	float rm = 0.0;
	for (int i = 0; i < 3; i++) {
		vec4 c = craters[i];
		float r = length(p - c.xy);
		float d = (r - c.z) / (c.z * 0.09);
		float rim = c.w * exp(-d * d);
		float wall = c.w * 0.6 * smoothstep(c.z * 0.5, c.z, r) * (1.0 - smoothstep(c.z, c.z * 1.05, r));
		float skirt = c.w * 0.45 * exp(-max(r - c.z, 0.0) / (c.z * 0.35)) * step(c.z, r);
		h = max(h, rim + wall + skirt);
		rm = max(rm, exp(-d * d * 0.5));
	}
	float n = textureLod(noise_tex, p * 0.0005, 0.0).r - 0.5;
	float n2 = textureLod(noise_tex, p * 0.004, 0.0).r - 0.5;
	float k = clamp(h / 50.0, 0.0, 1.0);
	float sp = textureLod(noise_tex, p * 0.0042, 0.0).r;
	float ridged = pow(1.0 - abs(sp * 2.0 - 1.0), 3.0);
	float cluster = smoothstep(0.64, 0.82, textureLod(noise_tex, p * 0.0011 + vec2(0.37, 0.11), 0.0).r);
	return h * (1.0 + 1.0 * n) + (14.0 * n2 + 10.0 * n) * (0.05 + k) + ridged * 42.0 * cluster * rm * rm;
}

void vertex() {
	vec2 p = VERTEX.xz;
	float h = hfun(p);
	float e = 7.0;
	nrm = normalize(vec3(hfun(p - vec2(e, 0.0)) - hfun(p + vec2(e, 0.0)), 2.0 * e, hfun(p - vec2(0.0, e)) - hfun(p + vec2(0.0, e))));
	VERTEX.y = h;
	hh = h;
	lpos = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 N = normalize(nrm);
	vec3 L = normalize(sun_dir);
	float diff = max(dot(N, L), 0.0);
	vec3 V = normalize(CAMERA_POSITION_WORLD - wpos);
	float fres = pow(1.0 - max(dot(N, V), 0.0), 3.0);
	// cliff rock: the painted strata and glowing green veins, projected from two sides
	vec3 aw = pow(abs(N), vec3(4.0));
	vec2 cuy = vec2(0.0032, 0.0085);
	float cw = mix(0.3, 0.7, textureLod(noise_tex, lpos.xz * 0.004, 0.0).r);
	vec3 cx = mix(texture(cliff_tex, lpos.zy * cuy).rgb, texture(cliff_tex, (lpos.zy * cuy).yx * vec2(0.9, 0.9) + 0.37).rgb, cw);
	vec3 cz = mix(texture(cliff_tex, lpos.xy * cuy).rgb, texture(cliff_tex, (lpos.xy * cuy).yx * vec2(0.9, 0.9) + 0.61).rgb, cw);
	vec3 cliff = (cx * aw.x + cz * aw.z) / (aw.x + aw.z + 0.0001);
	float rock = textureLod(noise_tex, lpos.xz * 0.012, 0.0).r;
	vec3 base = mix(vec3(0.045, 0.045, 0.065), vec3(0.2, 0.21, 0.26), rock);
	vec3 rockcol = mix(base, cliff * 1.0, 0.8) * (0.16 + diff * 0.62);
	float high = smoothstep(6.0, 55.0, hh);
	vec3 silver = vec3(0.80, 0.85, 0.97);
	rockcol += silver * high * diff * 0.2;
	rockcol += silver * pow(diff, 8.0) * high * 0.22;
	float vein = max(cliff.g - max(cliff.r, cliff.b) * 1.05, 0.0) * 5.0 * smoothstep(0.1, 0.5, 1.0 - N.y);
	rockcol += vec3(0.45, 1.0, 0.1) * vein;
	// the basin floor is green
	vec2 guv = lpos.xz * vec2(0.013, 0.035);
	vec3 grass = mix(texture(grass_tex, guv).rgb, texture(grass_tex, guv.yx * 0.8 + 0.3).rgb, 0.45);
	vec3 grasscol = grass * (0.4 + diff * 0.3);
	float flatness = smoothstep(0.78, 0.95, N.y);
	float floorm = (1.0 - smoothstep(4.0, 30.0, hh)) * flatness;
	vec3 col = mix(rockcol, grasscol, floorm);
	col += vec3(0.5, 0.22, 1.0) * (fres * 0.07 + high * 0.03);
	float dist = length(CAMERA_POSITION_WORLD - wpos);
	float haze = 1.0 - exp(-dist * 0.00055);
	col = mix(col, vec3(0.07, 0.055, 0.1), haze * 0.5);
	col *= 0.85;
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

# The outside pictures. In the Test World "play the opening" preview (ShuttleInterior.new_look) ChatGPT's Batch B versions are used.
static func _otex(name: String, ext: String = "png") -> Texture2D:
	if ShuttleInterior.new_look:
		var np := "res://assets/textures/outer/oc_outer_%s_v1.png" % name
		if ResourceLoader.exists(np):
			return load(np) as Texture2D
	return load("res://assets/textures/outer/%s.%s" % [name, ext]) as Texture2D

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
static func build(st: Node3D, ground: Node3D, procedural: bool = false) -> void:
	var nt := _noise()
	var craters: Array = [Vector4(0, 0, 700, 75), Vector4(-700, 1000, 420, 55), Vector4(300, -1100, 300, 45)]
	if procedural:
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
		tm.set_shader_parameter("cliff_tex", _otex("cliff"))
		tm.set_shader_parameter("grass_tex", _otex("grass"))
		tm.set_shader_parameter("craters", craters)
		terrain.material_override = tm
		terrain.extra_cull_margin = 4000.0
		ground.add_child(terrain)
		var ash := Shader.new()
		ash.code = AURA
		var am := ShaderMaterial.new()
		am.shader = ash
		am.set_shader_parameter("noise_tex", nt)
		for c: Vector4 in craters:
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
	if procedural:
		_basin_life(ground, craters)

# Trees across each crater floor, and the little settlement by the first crater's center, with a column of smoke.
static func _basin_life(ground: Node3D, craters: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var tree := CylinderMesh.new()
	tree.top_radius = 0.0
	tree.bottom_radius = 2.2
	tree.height = 9.0
	tree.radial_segments = 6
	tree.rings = 1
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.vertex_color_use_as_albedo = true
	var spots: Array = []
	for c: Vector4 in craters:
		var n: int = int(c.z * c.z / 700.0 / 700.0 * 1500.0)
		for i in n:
			var a: float = rng.randf() * TAU
			var r: float = sqrt(rng.randf()) * c.z * 0.52
			var pos: Vector3 = Vector3(c.x + cos(a) * r, 0.0, c.y + sin(a) * r)
			if c.x == 0.0 and Vector2(pos.x - 90.0, pos.z + 60.0).length() < 85.0:
				continue
			spots.append(pos)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tree
	mm.instance_count = spots.size()
	for i in spots.size():
		var sc: float = rng.randf_range(0.7, 1.8)
		var p: Vector3 = spots[i]
		p.y = 4.2 * sc
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), p))
		var g: float = rng.randf_range(0.0, 1.0)
		mm.set_instance_color(i, Color(0.08 + g * 0.1, 0.22 + g * 0.2, 0.06 + g * 0.05))
	var trees := MultiMeshInstance3D.new()
	trees.multimesh = mm
	trees.material_override = tmat
	trees.extra_cull_margin = 3000.0
	ground.add_child(trees)
	# settlement: dirt clearing, huts, greenhouses, and the smoking wreck
	var site := Node3D.new()
	site.position = Vector3(90.0, 0.0, -60.0)
	ground.add_child(site)
	var dirt := MeshInstance3D.new()
	var dc := CylinderMesh.new()
	dc.top_radius = 80.0
	dc.bottom_radius = 80.0
	dc.height = 0.6
	dirt.mesh = dc
	dirt.material_override = _flat(Color(0.33, 0.25, 0.15))
	dirt.position.y = 0.4
	site.add_child(dirt)
	var roofs := [Color(0.35, 0.18, 0.12), Color(0.3, 0.3, 0.32), Color(0.4, 0.25, 0.14)]
	var spec := [[-30, 20, 14, 7, 10], [-5, 30, 16, 8, 11], [25, 15, 12, 7, 9], [-35, -15, 11, 6, 9], [10, -5, 10, 6, 8]]
	for i in spec.size():
		var b: Array = spec[i]
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(b[2], b[3], b[4])
		m.mesh = bm
		m.material_override = _flat(roofs[i % 3])
		m.position = Vector3(b[0], b[3] * 0.5 + 0.6, b[1])
		m.rotation.y = i * 0.5
		site.add_child(m)
	for gx in [-12.0, 8.0]:
		var gh := MeshInstance3D.new()
		var gc := CylinderMesh.new()
		gc.top_radius = 4.5
		gc.bottom_radius = 4.5
		gc.height = 26.0
		gh.mesh = gc
		gh.material_override = _flat(Color(0.62, 0.68, 0.7))
		gh.rotation_degrees = Vector3(0, 0, 90)
		gh.position = Vector3(gx, 5.2, -32.0)
		site.add_child(gh)
	var wreck := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(34.0, 7.0, 12.0)
	wreck.mesh = wb
	wreck.material_override = _flat(Color(0.12, 0.12, 0.14))
	wreck.position = Vector3(95.0, 3.5, 10.0)
	wreck.rotation_degrees = Vector3(4, 25, 8)
	site.add_child(wreck)
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(95.0, 8.0, 10.0)
	smoke.amount = 60
	smoke.lifetime = 14.0
	smoke.preprocess = 12.0
	smoke.direction = Vector3(0.25, 1.0, 0.1)
	smoke.spread = 8.0
	smoke.gravity = Vector3(0, 0.3, 0)
	smoke.initial_velocity_min = 7.0
	smoke.initial_velocity_max = 11.0
	smoke.scale_amount_min = 12.0
	smoke.scale_amount_max = 26.0
	var sq := QuadMesh.new()
	smoke.mesh = sq
	var sg := Gradient.new()
	sg.set_color(0, Color(0.05, 0.05, 0.05, 0.0))
	sg.set_color(1, Color(0.18, 0.18, 0.2, 0.0))
	sg.add_point(0.2, Color(0.08, 0.08, 0.08, 0.55))
	smoke.color_ramp = sg
	var soft := GradientTexture2D.new()
	var sg2 := Gradient.new()
	sg2.set_color(0, Color(1, 1, 1, 1))
	sg2.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = sg2
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = soft
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smoke.material_override = sm
	smoke.emitting = true
	site.add_child(smoke)

static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m

# Earth and the little moon beside it, as painted discs that always face the camera.
static func sky_bodies(st: Node3D, earth_pos: Vector3) -> void:
	for cfg in [["earth", earth_pos, 380.0], ["moon", Vector3(-980, 560, -150), 80.0]]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(cfg[2], cfg[2])
		q.mesh = qm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = _otex(cfg[0])
		m.albedo_color = Color(1, 1, 1, 1)
		q.material_override = m
		q.position = cfg[1]
		st.add_child(q)

const PAINT := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D img : source_color, filter_linear_mipmap;
float L(vec2 uv) {
	return dot(texture(img, uv).rgb, vec3(0.299, 0.587, 0.114));
}
void fragment() {
	vec3 c = texture(img, UV).rgb;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	// crater relief: the painting's brightness read as height, lit from the upper left
	float e = 0.0035;
	vec2 g = vec2(L(UV + vec2(e, 0.0)) - L(UV - vec2(e, 0.0)), L(UV + vec2(0.0, e)) - L(UV - vec2(0.0, e)));
	float relief = clamp(1.0 + 7.0 * (g.x + g.y), 0.35, 1.7);
	vec3 lit = c * relief;
	lit = pow(max(lit, vec3(0.0)), vec3(1.25));
	// terminator: the planet is lit from the upper left and falls into shadow toward the right and the lower right, like a moon's crescent
	float t = UV.x * 0.82 + UV.y * 0.34;
	float shadow = smoothstep(0.42, 0.95, t);
	lit *= mix(1.0, 0.1, shadow);
	lit += vec3(0.01, 0.015, 0.03) * shadow;
	// green aurora haze drifting along the crater rims on the shadowed side
	float rim = clamp(length(g) * 16.0, 0.0, 1.0);
	float e2 = 0.011;
	vec2 g2 = vec2(L(UV + vec2(e2, 0.0)) - L(UV - vec2(e2, 0.0)), L(UV + vec2(0.0, e2)) - L(UV - vec2(0.0, e2)));
	float rim2 = clamp(length(g2) * 7.0, 0.0, 1.0);
	// thin ribbons that drift along the rims, not a wash
	float ph = UV.x * 46.0 + UV.y * 21.0 + sin(UV.y * 38.0 - TIME * 0.45) * 2.4 - TIME * 0.55;
	float ribbon = pow(0.5 + 0.5 * sin(ph), 4.0);
	float ribbon2 = pow(0.5 + 0.5 * sin(UV.x * 83.0 - UV.y * 37.0 + sin(UV.x * 19.0 + TIME * 0.3) * 2.0 + TIME * 0.4), 5.0);
	float haze = shadow * (rim * 0.75 + rim2 * 0.35) * (0.15 + 0.85 * ribbon) * (0.35 + 0.65 * ribbon2);
	vec3 aur = vec3(0.2, 1.0, 0.55) * haze * 0.55;
	float sky = 1.0 - smoothstep(0.06, 0.26, UV.y);
	ALPHA = mix(1.0, smoothstep(0.015, 0.09, lum), sky);
	ALBEDO = lit * 0.82 + aur;
}
"""

# The planet seen from orbit, as one big painted panel in front of the hull camera (see the painted_planet note in the scene).
static func painted(st: Node3D, cam_pos: Vector3, look_pt: Vector3) -> Node3D:
	var dir := (look_pt - cam_pos).normalized()
	var center := cam_pos + dir * 700.0
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2300.0, 2300.0 * 756.0 / 1344.0)
	q.mesh = qm
	var sh := Shader.new()
	sh.code = PAINT
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("img", _otex("planet", "jpg"))
	q.material_override = m
	var holder := Node3D.new()
	st.add_child(holder)
	holder.add_child(q)
	holder.look_at_from_position(center, center + (center - cam_pos), Vector3.UP)
	return holder
