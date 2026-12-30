shader_type spatial;
// Orrery Pit ground: one surface. Two mask images (scripts/tw_orrery_ground.gd) choose between painted tiles; no geometry is laid on top.
// Mask A: asphalt, sidewalk, gravel, pad concrete. Mask B: dirt track, tilled soil, cemetery grass, lawn.
// Where nothing is painted the ground is soil, and well kept lawn inside the city ellipse.
uniform sampler2D mask_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D mask_b : filter_linear_mipmap, repeat_disable;
uniform sampler2D t_soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_asph : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_walk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_pad : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_till : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_cem : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_lawn : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tile_a = vec4(2.4, 3.0, 1.8, 3.0);   // metres per repeat: soil, asphalt, sidewalk, gravel
uniform vec4 tile_b = vec4(3.0, 1.8, 1.5, 2.4);   // pad, dirt, tilled, cemetery
uniform float tile_lawn = 2.0;
uniform float half_m = 853.4;
uniform vec2 city_c_m = vec2(98.9, -10.0);
uniform vec2 city_r_m = vec2(377.2, 360.4);
uniform vec3 curb_col : source_color = vec3(0.72, 0.70, 0.66);

varying vec3 lp;
varying vec4 vcol;

void vertex() {
	lp = VERTEX;
	vcol = COLOR;
}

float sh(float v) {
	return smoothstep(0.32, 0.68, v);
}

void fragment() {
	vec2 uv = (lp.xz + vec2(half_m)) / (2.0 * half_m);
	vec4 ra = texture(mask_a, uv);
	vec4 rb = texture(mask_b, uv);
	vec4 ma = vec4(sh(ra.r), sh(ra.g), sh(ra.b), sh(ra.a));
	vec4 mb = vec4(sh(rb.r), sh(rb.g), sh(rb.b), sh(rb.a));
	float painted = ma.r + ma.g + ma.b + ma.a + mb.r + mb.g + mb.b + mb.a;
	float norm = max(painted, 1.0);
	float base_w = clamp(1.0 - painted, 0.0, 1.0);
	vec2 q = lp.xz;
	// two scales of soil hide the repeat
	vec3 soil = texture(t_soil, q / tile_a.x).rgb * (0.85 + 0.3 * texture(t_soil, q / 37.0 + 0.31).g);
	vec3 lawn = texture(t_lawn, q / tile_lawn).rgb * (0.88 + 0.24 * texture(t_lawn, q / 41.0).g);
	float cin = 1.0 - smoothstep(0.93, 1.0, length((q - city_c_m) / city_r_m));
	vec3 base = mix(soil, lawn, cin);
	vec3 col = base * base_w;
	col += texture(t_asph, q / tile_a.y).rgb * ma.r;
	col += texture(t_walk, q / tile_a.z).rgb * ma.g;
	col += texture(t_gravel, q / tile_a.w).rgb * ma.b;
	col += texture(t_pad, q / tile_b.x).rgb * ma.a;
	col += texture(t_dirt, q / tile_b.y).rgb * mb.r;
	col += texture(t_till, q / tile_b.z).rgb * mb.g;
	col += texture(t_cem, q / tile_b.w).rgb * mb.b;
	col += lawn * mb.a;
	col /= norm;
	// a thin pale kerb line where asphalt meets sidewalk
	float edge = 1.0 - smoothstep(0.0, 0.1, abs(ra.r - 0.5));
	col = mix(col, curb_col, edge * step(0.25, ra.g) * 0.8);
	ALBEDO = col * vcol.rgb;
	ROUGHNESS = 0.96;
}
