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
uniform float close_start = 20.0;         // meters: tiled detail is fully used inside this distance
uniform float close_end = 85.0;           // meters (about 280 ft): beyond this only the panorama is read (cheap)
uniform float rock_mode = 0.0;            // 1 for loose rock at the wall foot (Test World): muted grey stone instead of wall plate
uniform float night_k = 0.0;              // 0 by day, 1 at night (set from the game clock)
uniform float day_glow = 1.6;
uniform float night_glow = 5.0;
uniform vec3 vein_color : source_color = vec3(0.745, 0.92, 0.235);   // yellow-lime green
uniform float normal_strength = 1.0;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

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
	float dist = length(VERTEX);
	// Gradients for the tiled maps are taken here (uniform flow) so the near/far branch below cannot disturb the mip levels.
	vec2 dxx = dFdx(uvx);
	vec2 dxy = dFdy(uvx);
	vec2 dyx = dFdx(uvy);
	vec2 dyy = dFdy(uvy);
	vec2 dzx = dFdx(uvz);
	vec2 dzy = dFdy(uvz);

	// Distant wall (painted look): smooth silver-grey with shadow and a hint of green, no blotchy detail.
	vec3 soft = textureGrad(pano_a, pa, gx * 24.0, gy * 24.0).rgb;
	float lum = dot(soft, vec3(0.30, 0.59, 0.11));
	float greenish = max(soft.g - 0.5 * (soft.r + soft.b), 0.0);
	vec3 silver = vec3(lum * 1.05) * vec3(0.97, 0.99, 1.0) + vec3(-0.35, 0.6, -0.35) * greenish * 1.5;
	float farw = smoothstep(68.0, 220.0, dist);
	vec3 pano_m = mix(pano, silver, farw);
	vec3 col = pano_m;
	vec3 orm = vec3(0.95, 0.90, 0.0);       // average of the tiled ORM map, used far away
	vec3 world_n = n;
	if (dist < close_end) {
		// Close up: tiled detail (colour, roughness/metal, bump), blended into the panorama toward the far edge.
		vec3 tiled = textureGrad(wall_a, uvx, dxx, dxy).rgb * w.x + textureGrad(wall_a, uvy, dyx, dyy).rgb * w.y + textureGrad(wall_a, uvz, dzx, dzy).rgb * w.z;
		float close = 1.0 - smoothstep(close_start, close_end, dist);
		col = mix(pano_m, tiled, close);
		vec3 orm_t = textureGrad(wall_orm, uvx, dxx, dxy).rgb * w.x + textureGrad(wall_orm, uvy, dyx, dyy).rgb * w.y + textureGrad(wall_orm, uvz, dzx, dzy).rgb * w.z;
		orm = mix(orm, orm_t, close);
		// Triplanar normal blend (whiteout), tangent-space normals are OpenGL (+Y up).
		vec3 tx = (textureGrad(wall_n, uvx, dxx, dxy).xyz * 2.0 - 1.0);
		vec3 ty = (textureGrad(wall_n, uvy, dyx, dyy).xyz * 2.0 - 1.0);
		vec3 tz = (textureGrad(wall_n, uvz, dzx, dzy).xyz * 2.0 - 1.0);
		tx.xy *= normal_strength * close;
		ty.xy *= normal_strength * close;
		tz.xy *= normal_strength * close;
		tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
		ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
		tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
		world_n = normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
	}

	// Veins (panorama only): thin lines in the mask, so from far away read a blurrier level and brighten to compensate.
	float extra = clamp(log2(max(dist, 1.0) / 150.0), 0.0, 3.0);
	float v_sharp = textureGrad(pano_vein, pa, gx, gy).r;
	float v_soft = textureLod(pano_vein, pa, extra + 0.5).r * (1.0 + 1.5 * extra);
	float vein = clamp(max(v_sharp, v_soft), 0.0, 1.6) * mix(1.0, 0.55, farw);

	// Wall foot (Test World): the lowest few meters take the colour of the gravel and cool debris the floor blends into, darker in the
	// crevices with a little muted moss, so the skin does not end on a clean line against the meadow.
	float rd = length(dd) - r_foot_m;
	float fnz = vnoise(wp.xz * 0.45 + wp.y * 0.15);
	float fnz2 = vnoise(wp.xz * 1.7);
	float contact = 1.0 - smoothstep(0.0, 4.5, rd + (fnz - 0.5) * 3.6);
	vec3 debris = mix(vec3(0.20, 0.23, 0.28), vec3(0.34, 0.36, 0.38), fnz2);
	col = mix(col, debris, contact * 0.8);
	col = mix(col, vec3(0.16, 0.21, 0.09), contact * smoothstep(0.62, 0.8, fnz2) * 0.4);
	vein *= 1.0 - contact;
	if (rock_mode > 0.5) {
		// Weathered mineral stone: warm slate grey with broad cooler patches, dark only in crevices, sparse pale chips, a little dust.
		vec3 st_main = vec3(0.227, 0.250, 0.235);
		vec3 st_cool = vec3(0.156, 0.188, 0.216);
		vec3 st_dark = vec3(0.072, 0.084, 0.091);
		vec3 st_chip = vec3(0.392, 0.402, 0.352);
		vec3 st_dust = vec3(0.323, 0.283, 0.195);
		float r1 = vnoise(wp.xz * 0.9 + wp.y * 0.7);
		float r2 = vnoise(wp.xz * 3.1 + wp.y * 2.3);
		float r3 = vnoise(wp.xz * 6.5 + wp.y * 5.1);
		vec3 stone = mix(st_main, st_cool, smoothstep(0.35, 0.72, r1));
		stone = mix(stone, st_dust, smoothstep(0.55, 0.9, fnz) * 0.35);
		stone = mix(stone, st_dark, smoothstep(0.72, 0.92, r2) * 0.55);
		stone = mix(stone, st_chip, smoothstep(0.8, 0.95, r3) * 0.4);
		col = stone;
		vein = 0.0;
	}
	ALBEDO = col;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = clamp(orm.g, 0.05, 1.0);
	METALLIC = orm.b;
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	float glow = mix(day_glow, night_glow, night_k);
	EMISSION = vein_color * vein * glow;
}
