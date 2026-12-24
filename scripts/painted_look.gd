extends RefCounted
# Quick "muted hand-painted" look PREVIEW, used only in the Test World (New Game > Test World). It does not change any game
# file: at run time it swaps the materials of everything in the crater (except skinned characters and animals) for painted
# versions, and the L key swaps back and forth so the two looks can be compared on the same spot.
# Painted version of a material = colours softened (small texture, no micro detail) and pulled toward the 18-colour palette,
# no normal / roughness / metal / AO maps, one constant matte response. Characters and animals are left alone for now.

const PALETTE: Array[Color] = [
	Color("292E32"), Color("46525A"), Color("69777C"), Color("9AA6A4"), Color("C3C9C0"), Color("B4ABA0"),
	Color("956859"), Color("77634D"), Color("B39A70"), Color("46543B"), Color("75835B"), Color("9BA779"),
	Color("526D87"), Color("42484B"), Color("B98B70"), Color("65878E"),
]
const TEX_SIZE := 128
const SKIP_WORDS := ["norm", "_n", "orm", "mask", "vein", "pano", "height", "rough", "metal", "noise", "flow"]

var _tex_cache := {}      # source texture -> painted texture
var _mat_cache := {}      # source material -> painted material
var _swaps: Array = []    # [MeshInstance3D, surface, original override, painted]
var _mm_swaps: Array = [] # [MultiMesh, original mesh, painted mesh copy]  (cached meshes are never edited)
var painted_on := false

func apply(root: Node) -> void:
	_walk(root)
	painted_on = true

func set_on(on: bool) -> void:
	if on == painted_on:
		return
	painted_on = on
	for s in _swaps:
		var mi: MeshInstance3D = s[0]
		if is_instance_valid(mi):
			mi.set_surface_override_material(s[1], s[3] if on else s[2])
	for s in _mm_swaps:
		var mm: MultiMesh = s[0]
		if mm != null:
			mm.mesh = s[2] if on else s[1]

func _walk(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null and mi.skin == null:
			for i in mi.mesh.get_surface_count():
				var src := mi.get_active_material(i)
				if src == null:
					continue
				var pm := _paint_material(src)
				if pm != null:
					_swaps.append([mi, i, mi.get_surface_override_material(i), pm])
					mi.set_surface_override_material(i, pm)
	elif n is MultiMeshInstance3D:
		var mmi := n as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.mesh != null:
			var orig: Mesh = mmi.multimesh.mesh
			var copy: Mesh = orig.duplicate()   # shared/cached meshes must never be edited
			var changed := false
			for i in copy.get_surface_count():
				var src := orig.surface_get_material(i)
				if src != null:
					var pm := _paint_material(src)
					if pm != null:
						copy.surface_set_material(i, pm)
						changed = true
			if changed:
				_mm_swaps.append([mmi.multimesh, orig, copy])
				mmi.multimesh.mesh = copy
	for c in n.get_children():
		_walk(c)

func _paint_material(src: Material) -> Material:
	if _mat_cache.has(src):
		return _mat_cache[src]
	var out: Material = null
	if src is StandardMaterial3D:
		var m := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
		if m.albedo_texture != null:
			m.albedo_texture = _paint_tex(m.albedo_texture)
		m.albedo_color = _pull(m.albedo_color, 0.35)
		m.normal_enabled = false
		m.normal_texture = null
		m.roughness_texture = null
		m.metallic_texture = null
		m.ao_enabled = false
		m.ao_texture = null
		m.rim_enabled = false
		m.clearcoat_enabled = false
		m.anisotropy_enabled = false
		m.metallic = 0.0
		m.metallic_specular = 0.2
		m.roughness = 0.95
		out = m
	elif src is ShaderMaterial:
		var sm := src as ShaderMaterial
		if sm.shader == null or sm.shader.resource_path.find("crater_wall") >= 0:
			out = null   # the wall is already a painted panorama
		else:
			var m := sm.duplicate() as ShaderMaterial
			for u in sm.shader.get_shader_uniform_list():
				var nm := String(u["name"]).to_lower()
				var skip := false
				for w in SKIP_WORDS:
					if nm.find(w) >= 0:
						skip = true
				var v = sm.get_shader_parameter(u["name"])
				if v is Texture2D and not skip:
					m.set_shader_parameter(u["name"], _paint_tex(v))
				elif v is Color and nm.find("emi") < 0 and nm.find("glow") < 0:
					m.set_shader_parameter(u["name"], _pull(v, 0.35))
			out = m
	_mat_cache[src] = out
	return out

func _pull(c: Color, k: float) -> Color:
	var best := PALETTE[0]
	var bd := 1e9
	for p in PALETTE:
		var d := (p.r - c.r) * (p.r - c.r) + (p.g - c.g) * (p.g - c.g) + (p.b - c.b) * (p.b - c.b)
		if d < bd:
			bd = d
			best = p
	var grey := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	var soft := Color(c.r, c.g, c.b, c.a).lerp(Color(grey, grey, grey, c.a), 0.22)
	var r := soft.lerp(best, k)
	r.a = c.a
	return r

func _paint_tex(t: Texture2D) -> Texture2D:
	if _tex_cache.has(t):
		return _tex_cache[t]
	var out: Texture2D = t
	var img := t.get_image()
	if img != null and not img.is_empty() and img.get_width() > 16:
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		if img.get_width() > TEX_SIZE:
			img.resize(TEX_SIZE, maxi(8, TEX_SIZE * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
		var data := img.get_data()
		var n := data.size() / 4
		for i in n:
			var c := Color(data[i * 4] / 255.0, data[i * 4 + 1] / 255.0, data[i * 4 + 2] / 255.0)
			var p := _pull(c, 0.45)
			data[i * 4] = int(clampf(p.r, 0, 1) * 255.0)
			data[i * 4 + 1] = int(clampf(p.g, 0, 1) * 255.0)
			data[i * 4 + 2] = int(clampf(p.b, 0, 1) * 255.0)
		var pi := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)
		pi.generate_mipmaps()
		out = ImageTexture.create_from_image(pi)
	_tex_cache[t] = out
	return out
