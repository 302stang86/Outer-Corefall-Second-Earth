shader_type spatial;
// Crater wall skin: tarnished silver metal. Far and mid distance use one painted panorama of the whole wall (pano_a) that
// wraps around the crater (u = angle, 0 east then south, west, north; v = up the wall, foot to rim). Close up it blends
// into the tiled triplanar textures for fine detail. The glowing veins come ONLY from the panorama's vein mask.
uniform sampler2D wall_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pano_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pano_vein : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 crater_centre = vec2(0.0);   // meters (x, z)
uniform float r_foot_m = 422.1;           // wall foot radius, meters
uniform float r_rim_m = 524.9;            // rim radius, meters
uniform float tile_m = 4.8768;            // 16 ft per tiled texture repeat
uniform float close_start = 30.0;         // meters: tiled detail is fully used inside this distance
uniform float close_end = 110.0;          // meters: only the panorama is used beyond this distance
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

	// Panorama coordinates: angle around the crater and height fraction up the wall.
	vec2 dd = wp.xz - crater_centre;
	float ang = atan(dd.y, dd.x) / TAU;                 // -0.5 .. 0.5, 0 = east, positive toward south
	float v = 1.0 - clamp((length(dd) - r_foot_m) / (r_rim_m - r_foot_m), 0.0, 1.0);
	v = clamp(v, 0.002, 0.998);
	float ua = fract(ang);                              // jumps at east (the image seam, which wraps)
	float ub = ang;                                     // jumps at west
	vec2 pa = vec2(ua, v);
	vec2 pb = vec2(ub, v);
	vec2 gax = dFdx(pa);
	vec2 gay = dFdy(pa);
	vec2 gbx = dFdx(pb);
	vec2 gby = dFdy(pb);
	bool use_b = (abs(gax.x) + abs(gay.x)) > (abs(gbx.x) + abs(gby.x));   // pick the gradient that does not straddle a jump
	vec2 gx = use_b ? gbx : gax;
	vec2 gy = use_b ? gby : gay;

	vec3 pano = textureGrad(pano_a, pa, gx, gy).rgb;
	vec3 tiled = texture(wall_a, uvx).rgb * w.x + texture(wall_a, uvy).rgb * w.y + texture(wall_a, uvz).rgb * w.z;
	vec3 orm = texture(wall_orm, uvx).rgb * w.x + texture(wall_orm, uvy).rgb * w.y + texture(wall_orm, uvz).rgb * w.z;
	float dist = length(VERTEX);
	float close = 1.0 - smoothstep(close_start, close_end, dist);
	vec3 col = mix(pano, tiled, close);

	// Veins: thin lines in the mask, so from far away read a blurrier level and brighten to compensate.
	float extra = clamp(log2(max(dist, 1.0) / 150.0), 0.0, 3.0);
	float v_sharp = textureGrad(pano_vein, pa, gx, gy).r;
	float v_soft = textureLod(pano_vein, pa, extra + 0.5).r * (1.0 + 1.5 * extra);
	float vein = clamp(max(v_sharp, v_soft), 0.0, 1.6);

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
