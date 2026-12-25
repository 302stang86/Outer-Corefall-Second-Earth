extends RefCounted
# "Painted Frontier" look, used only in the Test World (New Game > Test World). It does not change any game file:
# at run time it swaps the materials of everything in the crater (except skinned characters and animals) for painted
# versions made from the ChatGPT texture set in res://assets/textures/painted/, matched by material role (brick, siding,
# grass, bark ...). The L key swaps painted <-> realistic. Anything with no painted match falls back to a softened,
# palette-pulled copy of its own colour. Shared or cached resources are never edited: materials are duplicated, and the
# crater-wall material (built per crater) has its textures swapped back on L.

const DIR := "res://assets/textures/painted/"
const DIR2 := "res://assets/textures/test_world/painted_frontier/"   # modular building set (v2)
const PALETTE: Array[Color] = [
	Color("30333D"), Color("49546C"), Color("64798A"), Color("899DA4"), Color("C0C9C3"), Color("496345"),
	Color("71944F"), Color("A9BB64"), Color("6F563F"), Color("A47D54"), Color("D0AE79"), Color("B16F59"),
	Color("C3B5A0"), Color("466B91"), Color("444851"), Color("55959A"),
]
const SKIP_WORDS := ["norm", "_n", "orm", "mask", "vein", "pano", "height", "rough", "metal", "noise", "flow"]

var _tex := {}            # painted picture name -> Texture2D (or null if the file is missing)
var _flat_n: Texture2D = null
var _tex_cache := {}      # source texture -> softened texture (fallback only)
var _mat_cache := {}      # source material -> painted material
var _swaps: Array = []    # [MeshInstance3D, surface, original override, painted]
var _ov_swaps: Array = [] # [GeometryInstance3D, original material_override, painted]
var _mm_swaps: Array = [] # [MultiMesh, original mesh, painted mesh copy]
var _param_swaps: Array = [] # [ShaderMaterial, parameter, original, painted]
var _shader_swaps: Array = [] # [ShaderMaterial, original shader, painted shader]
var _flat_orm: Texture2D
var _grass_mats: Array = []
var painted_on := false
var missing: Array = []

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
	for s in _ov_swaps:
		var gi: GeometryInstance3D = s[0]
		if is_instance_valid(gi):
			gi.material_override = s[2] if on else s[1]
	for s in _mm_swaps:
		var mm: MultiMesh = s[0]
		if mm != null:
			mm.mesh = s[2] if on else s[1]
	for s in _param_swaps:
		var sm: ShaderMaterial = s[0]
		if sm != null:
			sm.set_shader_parameter(s[1], s[3] if on else s[2])
	for s in _shader_swaps:
		var sw: ShaderMaterial = s[0]
		if sw != null:
			sw.shader = s[2] if on else s[1]

# Called every frame from main while painted: the painted grass needs the walker position to bend under your feet.
func tick(p: Vector3) -> void:
	for m in _grass_mats:
		(m as ShaderMaterial).set_shader_parameter("walker_pos", p)

# ---------------------------------------------------------------- walking the scene
func _walk(n: Node) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).skin != null:
		return   # characters and animals are left alone
	if n is GeometryInstance3D:
		var gi := n as GeometryInstance3D
		if gi.material_override != null:
			var pm := _paint_material(gi.material_override)
			if pm != null:
				_ov_swaps.append([gi, gi.material_override, pm])
				gi.material_override = pm
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var src := mi.get_active_material(i)
				if src == null:
					continue
				var pm2 := _paint_material(src)
				if pm2 != null:
					_swaps.append([mi, i, mi.get_surface_override_material(i), pm2])
					mi.set_surface_override_material(i, pm2)
	elif n is MultiMeshInstance3D:
		var mmi := n as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.mesh != null:
			var orig: Mesh = mmi.multimesh.mesh
			var copy: Mesh = orig.duplicate()   # shared or cached meshes must never be edited
			var changed := false
			for i in copy.get_surface_count():
				var src2 := orig.surface_get_material(i)
				if src2 != null:
					var pm3 := _paint_material(src2)
					if pm3 != null:
						copy.surface_set_material(i, pm3)
						changed = true
			if changed:
				_mm_swaps.append([mmi.multimesh, orig, copy])
				mmi.multimesh.mesh = copy
	for c in n.get_children():
		_walk(c)

# ---------------------------------------------------------------- materials
func _paint_material(src: Material) -> Material:
	if _mat_cache.has(src):
		return _mat_cache[src]
	var out: Material = null
	if src is StandardMaterial3D:
		out = _paint_standard(src as StandardMaterial3D)
	elif src is ShaderMaterial:
		out = _paint_shader(src as ShaderMaterial)
	_mat_cache[src] = out
	return out

func _paint_standard(src: StandardMaterial3D) -> StandardMaterial3D:
	var m := src.duplicate() as StandardMaterial3D
	var role := _role(String(src.resource_name))
	var tex: Texture2D = null
	if not role.is_empty():
		tex = _t(role[0])
	if tex != null:
		m.albedo_texture = tex
		m.albedo_color = role[1]
	else:
		if m.albedo_texture != null:
			m.albedo_texture = _soften(m.albedo_texture)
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
	return m

func _paint_shader(sm: ShaderMaterial) -> Material:
	if sm.shader == null:
		return null
	var path := sm.shader.resource_path
	if path.ends_with("crater_wall.gdshader"):
		_paint_wall(sm)   # in place: this material is built per crater and also gets the night glow updates
		return null
	var m := sm.duplicate() as ShaderMaterial
	if path.ends_with("/ground.gdshader"):
		m.shader = load("res://shaders/painted_ground.gdshader")   # same as the real one but with smaller picture tiles
		_set_pair(m, "soil", "soil")
		_set_pair(m, "dirt", "dirt")
		_set_pair(m, "rock", "rock_ground")
		_set_pair(m, "gravel", "gravel")
		_set_pair(m, "grass", "grass")
		return m
	if path.ends_with("/bark.gdshader"):
		var b := _t("bark")
		if b != null:
			m.set_shader_parameter("albedo_tex", b)
			m.set_shader_parameter("normal_tex", _flat())
			return m
	elif path.ends_with("/leaves.gdshader"):
		var lf := _t("leaves")
		if lf != null:
			m.shader = load("res://shaders/painted_leaves.gdshader")
			m.set_shader_parameter("leaf_tex", lf)
			return m
	elif path.ends_with("/grass.gdshader"):
		m.shader = load("res://shaders/painted_grass.gdshader")
		_grass_mats.append(m)
		return m
	elif path.ends_with("/reeds.gdshader"):
		m.shader = load("res://shaders/painted_reeds.gdshader")
		return m
	elif sm.shader.code.find("shallow_col") >= 0:
		m.set_shader_parameter("shallow_col", _lin("55959A", 0.95))
		m.set_shader_parameter("deep_col", _lin("2F6F78", 0.55))
		return m
	# anything else: soften its picture uniforms and colours
	for u in sm.shader.get_shader_uniform_list():
		var nm := String(u["name"]).to_lower()
		var skip := false
		for w in SKIP_WORDS:
			if nm.find(w) >= 0:
				skip = true
		var v = sm.get_shader_parameter(u["name"])
		if v is Texture2D and not skip:
			m.set_shader_parameter(u["name"], _soften(v))
		elif v is Color and nm.find("emi") < 0 and nm.find("glow") < 0:
			m.set_shader_parameter(u["name"], _pull(v, 0.35))
	return m

func _set_pair(m: ShaderMaterial, key: String, tile: String) -> void:
	var t := _t(tile)
	if t != null:
		m.set_shader_parameter(key + "_a", t)
		m.set_shader_parameter(key + "_n", _flat())

func _paint_wall(sm: ShaderMaterial) -> void:
	for done in _shader_swaps:
		if done[0] == sm:
			return
	# Matte, non-metal wall (the old shine map made it a mirror of the sky) and a quieter daytime vein glow.
	var pairs := {"pano_a": _t("wall_panorama"), "pano_vein": _t("wall_panorama_vein"), "wall_a": _t("wall_plates"), "wall_n": _flat(), "wall_orm": _orm_flat(), "day_glow": 0.6}
	for k in pairs:
		var val = pairs[k]
		if val == null:
			continue
		_param_swaps.append([sm, k, sm.get_shader_parameter(k), val])
		sm.set_shader_parameter(k, val)
	var ps = load("res://shaders/painted_crater_wall.gdshader")
	if ps != null:
		_shader_swaps.append([sm, sm.shader, ps])
		sm.shader = ps

func _orm_flat() -> Texture2D:
	if _flat_orm == null:
		var img := Image.create(4, 4, true, Image.FORMAT_RGB8)
		img.fill(Color(0.95, 0.9, 0.0))
		img.generate_mipmaps()
		_flat_orm = ImageTexture.create_from_image(img)
	return _flat_orm

# What each existing material name (from the model files) becomes. [painted picture, colour tint]
func _role(n: String) -> Array:
	var W := Color(1, 1, 1)
	match n:
		"concrete", "concrete_oil": return ["foundation", Color(1.0, 0.94, 0.86)]
		"brick": return ["brick", W]
		"vinyl_a": return ["siding_warm", W]
		"vinyl_b": return ["siding_cool", Color(1.0, 0.94, 0.86)]
		"metal_gray": return ["metal_panel", Color(1.0, 0.91, 0.8)]
		"metal_rust": return ["roof", Color(1.0, 0.9, 0.82)]
		"steel_dark", "plastic_black", "rubber", "M_Black": return ["hardware", W]
		"chrome": return ["appliance_metal", W]
		"glass_cracked", "glass_dark": return ["glass", W]
		"plaster_in": return ["wall_plaster", Color(1.0, 0.95, 0.88)]
		"plastic_white", "ceramic", "ceramic_burnt": return ["trim", W]
		"wood_brown", "wood_gray", "wood_dark", "wood_inner", "pallet", "low_wooden_wall", "WoodMetal": return ["wood", W]
		"fabric_a", "fabric_b": return ["fabric", W]
		"tile": return ["floor", Color(1.0, 0.92, 0.82)]
		"paint_blue": return ["door", W]
		"paint_red": return ["brick", W]
		"paint_yellow": return ["trim", Color(1.0, 0.82, 0.42)]
		"paint_orange": return ["trim", Color(1.0, 0.62, 0.32)]
		"paint_green": return ["trim", Color(0.55, 0.78, 0.5)]
		"cardboard", "CardboardPaper", "MI_Props_Crates", "MI_Props_Batch1", "MI_Props_Batch2", "MiscTrash1": return ["crate_barrel", W]
		"tarp": return ["cloth_bag", W]
		"MinesTrim", "MI_Trim_01", "MI_Trim_02", "MI_Trim_03", "MI_Trim_03_Dark": return ["trim", W]
		"rock": return ["rock_ground", W]
		"bark_char": return ["bark", W]
		"hull_sooty", "hull_burnt", "ship_dark_soot", "ship_dark", "ship_burnt", "ship_light_soot": return ["hull_dark", W]
		"hull_clean", "ship_light_old", "ship_light": return ["hull_plates", W]
		"ship_trim": return ["hardware", W]
		# furniture and appliances are named after the object
		"bed3", "couchBig", "couchSmall": return ["fabric", W]
		"tableSmall3", "tableSmall2", "table3", "table2", "chair4", "sideboard", "sideboard2", "bookshelf", "cabinetHigh", "cabinetLow", "cabinetSink": return ["wood", W]
		"bathtub", "toilet", "bathroomSink", "bathroomSink2", "tableLamp", "lamp": return ["trim", W]
		"fridge", "oven": return ["appliance_metal", W]
		"tv", "radio": return ["hardware", W]
	return []

# ---------------------------------------------------------------- pictures
func _t(name: String, v2: bool = false) -> Texture2D:
	var key := name + ("#v2" if v2 else "")
	if _tex.has(key):
		return _tex[key]
	var ext := "png" if name == "wall_panorama_vein" else "webp"
	var base := name
	var ver := "v2"
	if name.find("@") >= 0:   # "wall_panel_cream_rot90@v3" picks the v3 file
		base = name.get_slice("@", 0)
		ver = name.get_slice("@", 1)
	var path := ("%sact1_painted_%s_%s.%s" % [DIR2, base, ver, ext]) if v2 else ("%sact1_painted_%s_v1.%s" % [DIR, name, ext])
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		var src := load(path) as Texture2D
		if src != null:
			var img := src.get_image()
			if img != null and not img.is_empty():
				if img.is_compressed():
					img.decompress()
				if name == "wall_panorama_vein":
					img.convert(Image.FORMAT_R8)
				if not img.has_mipmaps():
					img.generate_mipmaps()
				t = ImageTexture.create_from_image(img)
			else:
				t = src
	else:
		missing.append(path)
	_tex[key] = t
	return t

func _flat() -> Texture2D:
	if _flat_n == null:
		var img := Image.create(4, 4, true, Image.FORMAT_RGB8)
		img.fill(Color(0.5, 0.5, 1.0))
		img.generate_mipmaps()
		_flat_n = ImageTexture.create_from_image(img)
	return _flat_n

func _lin(hex: String, k: float) -> Vector3:
	var c := Color(hex).srgb_to_linear() * k
	return Vector3(c.r, c.g, c.b)

# ---------------------------------------------------------------- fallback for anything with no painted match
func _pull(c: Color, k: float) -> Color:
	var best := PALETTE[0]
	var bd := 1e9
	for p in PALETTE:
		var d := (p.r - c.r) * (p.r - c.r) + (p.g - c.g) * (p.g - c.g) + (p.b - c.b) * (p.b - c.b)
		if d < bd:
			bd = d
			best = p
	var grey := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	var soft := Color(c.r, c.g, c.b, c.a).lerp(Color(grey, grey, grey, c.a), 0.15)
	var r := soft.lerp(best, k)
	r.a = c.a
	return r

func _soften(t: Texture2D) -> Texture2D:
	if _tex_cache.has(t):
		return _tex_cache[t]
	var out: Texture2D = t
	var img := t.get_image()
	if img != null and not img.is_empty() and img.get_width() > 16:
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		if img.get_width() > 128:
			img.resize(128, maxi(8, 128 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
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

# ---------------------------------------------------------------- modern modular buildings (Test World only)
# A second layer on top of the painted look: chosen buildings get the v2 modular set (cream/slate/rust panels, aluminium
# frames, precast concrete, modern floors and paint). It only replaces the painted material of a surface with a copy that
# has the v2 picture, so L (painted <-> realistic) still works and nothing shared is edited.
var themed := 0
var _theme_cache := {}

func apply_modern(crater: Node) -> void:
	var sh = _find_building(crater, crater.shed_center, "MI_Props_Crates")
	if sh != null:
		_apply_table(sh, _shed_table())
	var he = _find_building(crater, crater.house_center, "bed3")
	if he != null:
		_apply_table(he, _home_table("warm_white", "sand"))
	if crater.house_roof != null:
		_apply_table(crater.house_roof, {"metal_gray": "roof_slab", "metal_rust": "roof_slab", "plaster_in": "ceiling_panel"})
	# Houses A, B, C (found by their door colour) and the repair shop (found by its cars).
	var houses := [["paint_green", ["paint_blue", "paint_orange"], "warm_white", "sand"],
		["paint_blue", ["paint_green", "paint_orange"], "soft_sage", "sage"],
		["paint_orange", ["paint_green", "paint_blue"], "soft_blue_grey", "slate_blue"]]
	for h in houses:
		var hn = _find_by(crater, ["Bin Wheel", h[0]], h[1])
		if hn != null:
			var t := _home_table(h[2], h[3])
			t["metal_gray"] = "frame_aluminium_dark"
			t["metal_rust"] = "roof_slab"
			t["steel_dark"] = "ceiling_panel"
			t["glass_cracked"] = "glass_window@v3"
			t["vinyl_a"] = "wall_panel_cream_rot90@v3"
			t["vinyl_b"] = "wall_panel_cream_rot90@v3"
			t[h[0]] = "door_panel_slate_blue"
			_apply_table(hn, t)
	var shop = _find_by(crater, ["Car_01"], [])
	if shop != null:
		_apply_table(shop, {
			"concrete": "concrete_precast", "metal_gray": "wall_panel_slate_blue@v3", "metal_rust": "wall_panel_slate_blue@v3",
			"steel_dark": "frame_aluminium_dark", "glass_cracked": "glass_window@v3", "plaster_in": "wall_paint_soft_blue_grey",
			"chrome": "metal_workshop", "plastic_white": "cabinet_painted", "wood_brown": "wood_light",
		})

func _find_building(crater: Node, center: Vector3, marker: String) -> Node3D:
	for c in crater.get_children():
		if c is Node3D and (c as Node3D).position.distance_to(center) < 0.01 and _has_mat(c, marker):
			return c as Node3D
	return null

func _find_by(crater: Node, has: Array, lacks: Array) -> Node3D:
	for c in crater.get_children():
		if not (c is Node3D):
			continue
		var ok := true
		for m in has:
			if not _has_mat(c, m):
				ok = false
		for m in lacks:
			if _has_mat(c, m):
				ok = false
		if ok:
			return c as Node3D
	return null

func _has_mat(n: Node, mat_name: String) -> bool:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var sm := m.mesh.surface_get_material(i)
			if sm != null and String(sm.resource_name) == mat_name:
				return true
	return false

func _apply_table(node: Node, table: Dictionary) -> void:
	for s in _swaps:
		var mi: MeshInstance3D = s[0]
		if not is_instance_valid(mi) or not node.is_ancestor_of(mi) or mi.mesh == null:
			continue
		var src := mi.mesh.surface_get_material(s[1])
		if src == null:
			continue
		var nm := String(src.resource_name)
		if not table.has(nm) or not (s[3] is StandardMaterial3D):
			continue
		var tex := _t(table[nm], true)
		if tex == null:
			continue
		var ck := [s[3], table[nm]]
		var tm: StandardMaterial3D = _theme_cache.get(ck)
		if tm == null:
			tm = (s[3] as StandardMaterial3D).duplicate() as StandardMaterial3D
			tm.albedo_texture = tex
			tm.albedo_color = Color(1, 1, 1)
			_theme_cache[ck] = tm
		s[3] = tm
		themed += 1
		if painted_on:
			mi.set_surface_override_material(s[1], tm)

func _shed_table() -> Dictionary:
	return {
		"concrete": "concrete_precast", "metal_gray": "wall_panel_rust@v3", "metal_rust": "wall_panel_rust@v3",
		"steel_dark": "frame_aluminium_sand", "glass_cracked": "glass_window_cracked@v3", "plaster_in": "ceiling_panel",
		"chrome": "metal_workshop", "plastic_white": "cabinet_painted", "wood_brown": "wood_light",
	}

func _home_table(wall_paint: String, fab: String) -> Dictionary:
	var f := "fabric_modern_" + fab
	var t := {
		"vinyl_a": "wall_panel_cream_rot90@v3", "vinyl_b": "wall_panel_cream_rot90@v3", "brick": "concrete_precast", "concrete": "concrete_precast",
		"metal_gray": "frame_aluminium_light", "metal_rust": "frame_aluminium_dark", "steel_dark": "frame_aluminium_dark",
		"chrome": "frame_aluminium_light", "glass_cracked": "glass_window", "plaster_in": "wall_paint_" + wall_paint,
		"tile": "floor_modern_light", "fabric_a": f, "fabric_b": f, "bed3": f, "couchBig": f, "couchSmall": f,
		"wood_brown": "wood_light", "wood_gray": "shutter_board_rot90@v3", "wood_dark": "wood_light", "plastic_white": "cabinet_painted",
		"tableSmall3": "wood_light", "tableSmall2": "wood_light", "table3": "wood_light", "table2": "wood_light", "chair4": "wood_light",
		"bookshelf": "wood_light", "sideboard": "cabinet_painted", "sideboard2": "cabinet_painted", "cabinetHigh": "cabinet_painted",
		"cabinetLow": "cabinet_painted", "cabinetSink": "cabinet_painted", "fridge": "cabinet_painted", "oven": "cabinet_painted",
	}
	return t
