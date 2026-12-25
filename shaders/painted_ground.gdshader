shader_type spatial;
// Ground with soil, packed dirt (roads) and rock (slopes). Adapted from Stronghold Architect 3D terrain.gdshader.
// Vertex color rgb = zone tint (field, pond, wall). Vertex color alpha = how much road or packed dirt.
uniform sampler2D soil_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float use_grass_tex = 0.0;
uniform float use_gravel_tex = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D path_mask : filter_linear_mipmap;
uniform vec2 mask_origin = vec2(0.0);
uniform float mask_size = 1.0;
// Crater wall foot (Test World only): centre and radius (meters) where the wall skin starts. 0 = no wall blend.
uniform vec2 foot_centre = vec2(0.0);
uniform float foot_r_m = 0.0;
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
	// Wall foot weight: 0 on the open meadow, 1 at the wall. The band is 10 to 25 ft wide and its edge is broken up by noise,
	// so grass reaches toward the wall in tongues and islands instead of ending on a clean line.
	float foot = 0.0;
	if (foot_r_m > 0.0) {
		float rr = length(wp.xz - foot_centre);
		float bw = mix(3.0, 7.6, texture(noise_tex, wp.xz * 0.012).r);
		float t = 1.0 - (foot_r_m - rr) / bw + (n2 - 0.5) * 0.7 + (n1 - 0.5) * 0.5;
		foot = smoothstep(0.0, 1.0, t);
	}
	vec2 uv = wp.xz / 2.0;
	float mixw = mix(0.25, 0.75, texture(noise_tex, wp.xz * 0.013).r);
	vec3 soil = mix(texture(soil_a, uv).rgb, texture(soil_a, turn(uv, 0.9, 0.37, vec2(0.4, 0.17))).rgb, mixw) * mix(0.8, 1.25, n1);
	vec3 dirt = mix(texture(dirt_a, uv).rgb, texture(dirt_a, turn(uv, 2.1, 0.41, vec2(0.2, 0.61))).rgb, mixw) * mix(0.85, 1.15, n2);
	vec3 rock = texture(rock_a, wp.xz / 4.0).rgb * 0.5 + texture(rock_a, wp.xy / 4.0).rgb * 0.25 + texture(rock_a, wp.zy / 4.0).rgb * 0.25;
	// The 2048 photo textures have different overall brightness than the old ones; these keep the look balanced.
	soil *= 1.55;
	dirt *= 0.72;
	rock *= 1.2 * mix(0.8, 1.2, n1);
	vec2 pm = texture(path_mask, (wp.xz - mask_origin) / mask_size).rg;
	float gravel = smoothstep(0.35, 0.65, pm.r + (n2 - 0.5) * 0.25);
	float worn = smoothstep(0.35, 0.65, pm.g + (n2 - 0.5) * 0.25) * (1.0 - gravel);
	float dirt_w = max(smoothstep(0.3, 0.7, COLOR.a + (n2 - 0.5) * 0.4), gravel);
	float rock_w = smoothstep(0.28, 0.5, 1.0 - wn.y + (n2 - 0.5) * 0.1);
	gravel *= 1.0 - rock_w;
	worn *= 1.0 - rock_w;
	// Grass cover: olive green over plain soil, patchy, but never on roads, worn paths, rock, the field or the pond.
	float cover = smoothstep(0.29, 0.32, COLOR.r) * (1.0 - dirt_w) * (1.0 - rock_w) * (1.0 - worn);
	cover *= smoothstep(0.15, 0.55, n1 + 0.25 * n2);
	cover *= 1.0 - smoothstep(0.35, 0.8, foot + (n1 - 0.5) * 0.5);
	vec2 guv = wp.xz / 0.9;
	vec3 lawn_tex = mix(texture(grass_a, guv).rgb, texture(grass_a, turn(guv, 1.3, 0.43, vec2(0.7, 0.3))).rgb, mixw) * vec3(0.95, 0.92, 0.66);
	vec3 lawn = mix(vec3(0.16, 0.21, 0.06) * mix(0.75, 1.35, n2), lawn_tex, use_grass_tex);
	soil = mix(soil, lawn, cover * 0.85);
	// Worn path: packed, pale, flattened soil with no grass.
	float lum = dot(soil, vec3(0.3, 0.5, 0.2));
	vec3 trodden = mix(soil, vec3(lum), 0.45) * vec3(1.35, 1.2, 1.0) * 0.9;
	soil = mix(soil, trodden, worn);
	// Gravel roads use the real gravel picture; dirt_w still covers the pond mud bands.
	vec2 gv = wp.xz / 1.6;
	vec3 gtex = texture(gravel_a, gv).rgb * vec3(1.06, 1.0, 0.88) * 0.85 * mix(0.9, 1.1, n2);
	dirt = mix(dirt, gtex, gravel * use_gravel_tex);
	vec3 col = mix(soil, dirt, dirt_w);
	col = mix(col, rock, rock_w);
	float f_gravel = 0.0;
	float f_cool = 0.0;
	// picture reads stay outside the branch so their mip levels are never chosen from a divergent flow
	vec3 gcol = texture(gravel_a, gv).rgb * vec3(0.95, 0.98, 1.0) * 0.85;
	float fine = texture(noise_tex, wp.xz * 0.6).r;
	if (foot > 0.01) {
		// warm dust and exposed earth first, then pale gravel, then cool weathered metal fragments, darker in the crevices at the foot
		col = mix(col, dirt * vec3(1.05, 1.0, 0.92), smoothstep(0.3, 0.7, foot + (n2 - 0.5) * 0.4) * 0.5);
		f_gravel = smoothstep(0.5, 0.82, foot + (n2 - 0.5) * 0.45);
		col = mix(col, gcol, f_gravel);
		f_cool = smoothstep(0.78, 1.0, foot + (n2 - 0.5) * 0.3);
		vec3 ccol = rock * vec3(0.72, 0.82, 0.98) * 0.7;
		col = mix(col, ccol, f_cool);
		float moss = smoothstep(0.55, 0.75, foot) * (1.0 - smoothstep(0.85, 1.0, foot)) * smoothstep(0.55, 0.75, fine);
		col = mix(col, vec3(0.20, 0.25, 0.10) * mix(0.8, 1.2, n2), moss * 0.35);
		col *= 1.0 - 0.45 * smoothstep(0.9, 1.0, foot) * smoothstep(0.35, 0.65, fine);
	}
	vec3 nm = mix(texture(soil_n, uv).rgb, texture(dirt_n, uv).rgb, dirt_w);
	nm = mix(nm, texture(grass_n, guv).rgb, cover * 0.85 * use_grass_tex);
	nm = mix(nm, texture(gravel_n, gv).rgb, gravel * use_gravel_tex);
	nm = mix(nm, texture(rock_n, wp.xz / 4.0).rgb, rock_w);
	nm = mix(nm, texture(gravel_n, gv).rgb, f_gravel * use_gravel_tex);
	nm = mix(nm, texture(rock_n, wp.xz / 4.0).rgb, f_cool);
	nm = mix(nm, vec3(0.5, 0.5, 1.0), worn * 0.6);
	// Zone tint from the vertex color (about 0.33 is neutral soil).
	vec3 tint = COLOR.rgb / vec3(0.33, 0.26, 0.19);
	col *= mix(vec3(1.0), clamp(tint, 0.5, 1.7), 0.75 * (1.0 - rock_w));
	ALBEDO = col;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = 0.95;
}
