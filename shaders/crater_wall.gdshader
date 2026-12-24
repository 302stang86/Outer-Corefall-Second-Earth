shader_type spatial;
// Crater wall skin: tarnished silver metal, triplanar (no UV needed), with sparse yellow-lime glowing veins.
// One shared coordinate frame for all four maps, so the vein mask always lines up with the cracks in the normal map.
uniform sampler2D wall_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_vein : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 4.8768;            // 16 ft per texture repeat
uniform float night_k = 0.0;              // 0 by day, 1 at night (set from the game clock)
uniform float day_glow = 1.6;
uniform float night_glow = 5.0;
uniform vec3 vein_color : source_color = vec3(0.745, 0.92, 0.235);   // yellow-lime green
uniform float normal_strength = 1.0;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec2 uvx = wp.zy / tile_m;
	vec2 uvy = wp.xz / tile_m;
	vec2 uvz = wp.xy / tile_m;

	vec3 col = texture(wall_a, uvx).rgb * w.x + texture(wall_a, uvy).rgb * w.y + texture(wall_a, uvz).rgb * w.z;
	vec3 orm = texture(wall_orm, uvx).rgb * w.x + texture(wall_orm, uvy).rgb * w.y + texture(wall_orm, uvz).rgb * w.z;
	// The veins are thin (a few texels), so from far away they would vanish in the mip levels. Sample a blurrier level
	// the farther away the wall is and brighten to compensate, so the veins stay visible as glowing seams.
	float dist = length(VERTEX);
	float extra = clamp(log2(max(dist, 1.0) / 25.0), 0.0, 5.0);
	float lod = 1.0 + extra;
	float boost = 1.0 + 1.6 * extra;
	float vein_raw = textureLod(wall_vein, uvx, lod).r * w.x + textureLod(wall_vein, uvy, lod).r * w.y + textureLod(wall_vein, uvz, lod).r * w.z;
	float vein_sharp = texture(wall_vein, uvx).r * w.x + texture(wall_vein, uvy).r * w.y + texture(wall_vein, uvz).r * w.z;
	float vein = clamp(max(vein_sharp, vein_raw * boost), 0.0, 1.0);

	// Triplanar normal blend (whiteout), tangent-space normals are OpenGL (+Y up).
	vec3 tx = (texture(wall_n, uvx).xyz * 2.0 - 1.0);
	vec3 ty = (texture(wall_n, uvy).xyz * 2.0 - 1.0);
	vec3 tz = (texture(wall_n, uvz).xyz * 2.0 - 1.0);
	tx.xy *= normal_strength;
	ty.xy *= normal_strength;
	tz.xy *= normal_strength;
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	vec3 world_n = normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);

	ALBEDO = col;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = clamp(orm.g, 0.05, 1.0);
	METALLIC = orm.b;
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	float glow = mix(day_glow, night_glow, night_k);
	EMISSION = vein_color * vein * glow;
}
