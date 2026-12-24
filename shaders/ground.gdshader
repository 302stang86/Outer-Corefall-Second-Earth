shader_type spatial;
// Ground with soil, packed dirt (roads) and rock (slopes). Adapted from Stronghold Architect 3D terrain.gdshader.
// Vertex color rgb = zone tint (field, pond, wall). Vertex color alpha = how much road or packed dirt.
uniform sampler2D soil_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = VERTEX;
	wn = NORMAL;
}

// Anti-tiling: a second copy of the picture, turned and scaled by awkward amounts, is blended in by a
// slow noise so the same patch never lines up with itself.
vec2 turn(vec2 uv, float a, float sc, vec2 off) {
	float c = cos(a);
	float sn = sin(a);
	return vec2(uv.x * c - uv.y * sn, uv.x * sn + uv.y * c) * sc + off;
}

void fragment() {
	float n1 = texture(noise_tex, wp.xz * 0.035).r;
	float n2 = texture(noise_tex, wp.xz * 0.21).r;
	vec2 uv = wp.xz / 3.2;
	float mixw = mix(0.25, 0.75, texture(noise_tex, wp.xz * 0.013).r);
	vec3 soil = mix(texture(soil_a, uv).rgb, texture(soil_a, turn(uv, 0.9, 0.37, vec2(0.4, 0.17))).rgb, mixw) * mix(0.8, 1.25, n1);
	vec3 dirt = mix(texture(dirt_a, uv).rgb, texture(dirt_a, turn(uv, 2.1, 0.41, vec2(0.2, 0.61))).rgb, mixw) * mix(0.85, 1.15, n2);
	vec3 rock = texture(rock_a, wp.xz / 4.0).rgb * 0.5 + texture(rock_a, wp.xy / 4.0).rgb * 0.25 + texture(rock_a, wp.zy / 4.0).rgb * 0.25;
	// The 2048 photo textures have different overall brightness than the old ones; these keep the look balanced.
	soil *= 1.55;
	dirt *= 0.72;
	rock *= 1.2 * mix(0.8, 1.2, n1);
	float dirt_w = smoothstep(0.3, 0.7, COLOR.a + (n2 - 0.5) * 0.4);
	float rock_w = smoothstep(0.28, 0.5, 1.0 - wn.y + (n2 - 0.5) * 0.1);
	vec3 col = mix(soil, dirt, dirt_w);
	col = mix(col, rock, rock_w);
	vec3 nm = mix(texture(soil_n, uv).rgb, texture(dirt_n, uv).rgb, dirt_w);
	nm = mix(nm, texture(rock_n, wp.xz / 4.0).rgb, rock_w);
	// Zone tint from the vertex color (about 0.33 is neutral soil).
	vec3 tint = COLOR.rgb / vec3(0.33, 0.26, 0.19);
	col *= mix(vec3(1.0), clamp(tint, 0.5, 1.7), 0.75 * (1.0 - rock_w));
	ALBEDO = col;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = 0.95;
}
