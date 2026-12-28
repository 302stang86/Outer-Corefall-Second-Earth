class_name GroundLook
extends RefCounted
# Procedural ground textures and grass blades. Adapted from the Stronghold Architect 3D landscape code
# (atmosphere.gd), so no image files are needed. Textures are made once and cached.

static var _cache := {}

static func noise_image(seed_value: int, freq: float, cellular := false, size := 512) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = freq
	if cellular:
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
	return n.get_seamless_image(size, size)

# Returns [color texture, normal texture].
static func surface(seed_value: int, dark: Color, mid: Color, light: Color, pebble: float, streak: bool, bump: float) -> Array:
	var size := 512
	var a := noise_image(seed_value, 0.012).get_data()
	var b := noise_image(seed_value + 1, 0.09).get_data()
	var c := noise_image(seed_value + 2, 0.055, true).get_data()
	var col := PackedByteArray()
	col.resize(size * size * 3)
	var hgt := PackedByteArray()
	hgt.resize(size * size)
	for y in size:
		for x in size:
			var i := y * size + x
			var u := a[i] / 255.0
			var v := b[(y / 5 * size + x) if streak else i] / 255.0
			var t := clampf((u - 0.5) * 1.3 + (v - 0.5) * 1.5 + 0.5, 0.0, 1.0)
			var out := dark.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(light, t * 2.0 - 1.0)
			var h := v * 0.7 + u * 0.3
			var stone := clampf((0.28 - c[i] / 255.0) * 8.0, 0.0, 1.0) * pebble
			if stone > 0.0:
				out = out.lerp(Color(0.46, 0.43, 0.37) * (0.7 + u * 0.6), stone)
				h += stone * 0.5
			col[i * 3] = int(clampf(out.r, 0, 1) * 255)
			col[i * 3 + 1] = int(clampf(out.g, 0, 1) * 255)
			col[i * 3 + 2] = int(clampf(out.b, 0, 1) * 255)
			hgt[i] = int(clampf(h, 0, 1) * 255)
	var ci := Image.create_from_data(size, size, false, Image.FORMAT_RGB8, col)
	ci.generate_mipmaps()
	var hi := Image.create_from_data(size, size, false, Image.FORMAT_L8, hgt)
	hi.convert(Image.FORMAT_RGBA8)
	hi.bump_map_to_normal_map(bump)
	hi.generate_mipmaps()
	return [ImageTexture.create_from_image(ci), ImageTexture.create_from_image(hi)]

const _TexPack = preload("res://scripts/texture_pack.gd")
# Library ground textures (CB-assetslow, Yoge nature textures, CC0) with their normal maps. Falls back to nothing if missing.
static func lib_surface(base: String) -> Array:
	var ap := "res://assets/textures/%s.webp" % base
	var np := "res://assets/textures/%s_n.webp" % base
	if not (ResourceLoader.exists(ap) and ResourceLoader.exists(np)):
		return []
	var out: Array = []
	for path in [ap, np]:
		var t := load(path) as Texture2D
		if t == null:
			return []
		var img := t.get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		out.append(_TexPack.colour(img) if path == ap else ImageTexture.create_from_image(img))
	return out

static func ground_material() -> ShaderMaterial:
	if not _cache.has("ground"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ground.gdshader")
		var soil := surface(3, Color(0.17, 0.12, 0.07), Color(0.32, 0.25, 0.17), Color(0.5, 0.41, 0.28), 0.35, false, 3.0)
		var dirt := surface(23, Color(0.2, 0.14, 0.08), Color(0.36, 0.27, 0.17), Color(0.52, 0.42, 0.28), 0.8, false, 4.0)
		var rock := surface(57, Color(0.18, 0.17, 0.16), Color(0.34, 0.32, 0.3), Color(0.52, 0.5, 0.46), 0.4, false, 7.0)
		var ls := lib_surface("ground_soil")
		var ld := lib_surface("ground_dirt")
		var lr := lib_surface("ground_rock")
		if not ls.is_empty():
			soil = ls
		if not ld.is_empty():
			dirt = ld
		if not lr.is_empty():
			rock = lr
		m.set_shader_parameter("soil_a", soil[0])
		m.set_shader_parameter("soil_n", soil[1])
		m.set_shader_parameter("dirt_a", dirt[0])
		m.set_shader_parameter("dirt_n", dirt[1])
		var lg := lib_surface("ground_gravel")
		var lp := lib_surface("ground_grass_patch")
		# Gravel roads and grass cover fall back to the dirt and soil pictures if their files are missing.
		m.set_shader_parameter("gravel_a", (lg if not lg.is_empty() else dirt)[0])
		m.set_shader_parameter("gravel_n", (lg if not lg.is_empty() else dirt)[1])
		m.set_shader_parameter("grass_a", (lp if not lp.is_empty() else soil)[0])
		m.set_shader_parameter("grass_n", (lp if not lp.is_empty() else soil)[1])
		m.set_shader_parameter("use_grass_tex", 1.0 if not lp.is_empty() else 0.0)
		m.set_shader_parameter("use_gravel_tex", 1.0 if not lg.is_empty() else 0.0)
		m.set_shader_parameter("rock_a", rock[0])
		m.set_shader_parameter("rock_n", rock[1])
		var nz := noise_image(88, 0.02, false, 256)
		nz.generate_mipmaps()
		m.set_shader_parameter("noise_tex", ImageTexture.create_from_image(nz))
		_cache["ground"] = m
	return _cache["ground"]

static func grass_material() -> ShaderMaterial:
	if not _cache.has("grass"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/grass.gdshader")
		_cache["grass"] = m
	return _cache["grass"]

static func clump(blades: int, segments: int, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 31 + blades
	for b in blades:
		var a := r.randf() * TAU
		var origin := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.16)
		var face := r.randf() * TAU
		var side := Vector3(cos(face), 0, sin(face)) * width * r.randf_range(0.7, 1.2)
		var lean := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.08, 0.42)
		var tall := r.randf_range(0.55, 1.0)
		var normal := side.cross(Vector3.UP).normalized()
		var rows := []
		for s in segments + 1:
			var t := float(s) / segments
			var centre := origin + lean * t * t + Vector3.UP * tall * (t - 0.18 * t * t)
			var w := side * (1.0 - t * t * 0.95)
			rows.append([centre - w, centre + w, t])
		for s in segments:
			var p: Array = rows[s]
			var q: Array = rows[s + 1]
			for v in [[p[0], p[2]], [p[1], p[2]], [q[0], q[2]], [p[1], p[2]], [q[1], q[2]], [q[0], q[2]]]:
				st.set_normal(normal)
				st.set_uv(Vector2(float(b) / blades, v[1]))
				st.add_vertex(v[0])
	return st.commit()
