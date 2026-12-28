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
		m.set_shader_parameter("foot_centre", CraterWall.foot_centre_m)
		m.set_shader_parameter("foot_r_m", CraterWall.foot_r_m)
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
		"rock": return ["rock_ground", Color(1.08, 1.0, 0.9) if GameState.test_world_active else W]      # Test World: warmer neutral stone, not blue
		"soil": return ["soil", W]
		"straw": return ["bark", Color(1.0, 0.86, 0.5)]
		"toy_red": return ["trim", Color(1.0, 0.42, 0.32)]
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
				t = ImageTexture.create_from_image(img) if name == "wall_panorama_vein" or name.ends_with("_n") or name.contains("normal") or name.contains("orm") else _TexPack.colour(img)
			else:
				t = src
	else:
		missing.append(path)
	_tex[key] = t
	return t

const _TexPack = preload("res://scripts/texture_pack.gd")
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
			t["glass_cracked"] = "glass_window_cracked@v3"
			t["vinyl_a"] = "wall_panel_cream_rot90@v3"
			t["vinyl_b"] = "wall_panel_cream_rot90@v3"
			t[h[0]] = "door_panel_slate_blue"
			_apply_table(hn, t)
	var shop = _find_by(crater, ["Car_01"], [])
	if shop != null:
		_apply_table(shop, {
			"concrete": "concrete_precast", "metal_gray": "wall_panel_slate_blue@v3", "metal_rust": "wall_panel_slate_blue@v3",
			"steel_dark": "frame_aluminium_dark", "glass_cracked": "glass_window_cracked@v3", "plaster_in": "wall_paint_soft_blue_grey",
			"chrome": "metal_workshop", "plastic_white": "cabinet_painted", "wood_brown": "wood_light",
		})

# Test World ruined homes: the same wall, door and roof materials as the camp houses (kind "a", "b" or "c" = which model).
# No shutters here: these houses are boarded up by TwRuinHomes instead. Call after apply() has walked them.
func apply_ruin_homes(homes: Array) -> void:
	var specs := {"a": ["paint_green", "warm_white", "sand"], "b": ["paint_blue", "soft_sage", "sage"], "c": ["paint_orange", "soft_blue_grey", "slate_blue"]}
	for h in homes:
		var spec: Array = specs[String(h["kind"])]
		var t := _home_table(String(spec[1]), String(spec[2]))
		t["metal_gray"] = "frame_aluminium_dark"
		t["metal_rust"] = "roof_slab"
		t["steel_dark"] = "ceiling_panel"
		t["glass_cracked"] = "glass_window_cracked@v3"
		t["vinyl_a"] = "wall_panel_cream_rot90@v3"
		t["vinyl_b"] = "wall_panel_cream_rot90@v3"
		t[String(spec[0])] = "door_panel_slate_blue"
		_apply_table(h["node"] as Node3D, t)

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


# ---------------------------------------------------------------- window shutters (Test World only)
# The house models have no shutters: Shela's windows carry nailed boards (two flat planks and a diagonal brace each) and the
# other buildings have plain glass. This takes the boards off Shela's windows (on a copy of the mesh, the model file is never
# edited), puts cracked glass in them, and adds upright shutter leaves beside every window. Each window gets one of five
# looks picked from its position: left leaf open, right leaf open, both open, left open + right closed, right open + left closed.
# H switches all of it off and on so the old look can be compared.
var shutters_on := true
var _sh_swaps: Array = []    # [MeshInstance3D, original mesh, trimmed mesh]
var _sh_nodes: Array = []    # added shutter and glass nodes
var _sh_mat: StandardMaterial3D
var _sh_glass: StandardMaterial3D
var shutter_count := 0
var _door_gaps: Array = []   # [{nz, outer, a, b}] wall stretches that must stay clear of shutters

func apply_shutters(crater: Node) -> void:
	_sh_mat = StandardMaterial3D.new()
	var tex := _t("shutter_board_rot90@v3", true)
	if tex != null:
		_sh_mat.albedo_texture = tex
	else:
		_sh_mat.albedo_color = Color(0.78, 0.7, 0.55)
	_sh_mat.roughness = 0.9
	_sh_glass = StandardMaterial3D.new()
	var gt := _t("glass_window_cracked@v3", true)
	if gt != null:
		_sh_glass.albedo_texture = gt
	else:
		_sh_glass.albedo_color = Color(0.55, 0.65, 0.75)
	_sh_glass.albedo_color = Color(1, 1, 1, 0.8)
	_sh_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sh_glass.roughness = 0.3
	var he = _find_building(crater, crater.house_center, "bed3")
	if he != null:
		var wins := _strip_boards(he as Node3D)
		_door_gaps = [{"nz": true, "outer": -9.0, "a": 3.85, "b": 5.65}, {"nz": true, "outer": 6.0, "a": -0.9, "b": 0.9}]
		_add_shutters(he as Node3D, wins, true)
		_door_gaps = []
	var doors := ["paint_green", "paint_blue", "paint_orange"]
	for d in doors:
		var others: Array = []
		for o in doors:
			if o != d:
				others.append(o)
		var hn = _find_by(crater, ["Bin Wheel", d], others)
		if hn != null:
			_add_shutters(hn as Node3D, _glass_windows(hn as Node3D, 0.20, 0.30, 0.18), false)
	var shop = _find_by(crater, ["Car_01"], [])
	if shop != null:
		_add_shutters(shop as Node3D, _glass_windows(shop as Node3D, 0.06, 0.10, 0.10), false)

func set_shutters(on: bool) -> void:
	if on == shutters_on:
		return
	shutters_on = on
	for s in _sh_swaps:
		var mi: MeshInstance3D = s[0]
		if not is_instance_valid(mi):
			continue
		var n := mi.mesh.get_surface_count()
		var ovs: Array = []
		for i in n:
			ovs.append(mi.get_surface_override_material(i))
		mi.mesh = s[2] if on else s[1]
		for i in mini(n, mi.mesh.get_surface_count()):
			mi.set_surface_override_material(i, ovs[i])
	for nd in _sh_nodes:
		if is_instance_valid(nd):
			(nd as Node3D).visible = on

func _uf(par: Array, x: int) -> int:
	var r := x
	while par[r] != r:
		par[r] = par[par[r]]
		r = par[r]
	return r

# Splits one surface into separate pieces (connected triangles) and reports each piece's box in building space.
func _components(P: PackedVector3Array, I: PackedInt32Array, xf: Transform3D) -> Array:
	var key := {}
	var vid: Array = []
	vid.resize(P.size())
	var pts: Array = []
	for i in P.size():
		var p: Vector3 = xf * P[i]
		var k := Vector3i(roundi(p.x * 500.0), roundi(p.y * 500.0), roundi(p.z * 500.0))
		if not key.has(k):
			key[k] = pts.size()
			pts.append(p)
		vid[i] = key[k]
	var par: Array = []
	par.resize(pts.size())
	for i in pts.size():
		par[i] = i
	var tn: int = I.size() / 3
	for t in tn:
		var a := _uf(par, vid[I[t * 3]])
		var b := _uf(par, vid[I[t * 3 + 1]])
		var c := _uf(par, vid[I[t * 3 + 2]])
		par[b] = a
		par[c] = a
	var groups := {}
	for t in tn:
		var r := _uf(par, vid[I[t * 3]])
		if not groups.has(r):
			groups[r] = {"mn": Vector3(1e9, 1e9, 1e9), "mx": Vector3(-1e9, -1e9, -1e9), "tris": []}
		var g: Dictionary = groups[r]
		for j in 3:
			var p2: Vector3 = pts[vid[I[t * 3 + j]]]
			g["mn"] = (g["mn"] as Vector3).min(p2)
			g["mx"] = (g["mx"] as Vector3).max(p2)
		(g["tris"] as Array).append(t)
	return groups.values()

# Shela's house: removes the nailed boards (thin pieces inside the window band) and returns one record per window,
# found from the bottom bar of each window frame.
func _strip_boards(b: Node3D) -> Array:
	var wins: Array = []
	var targets := ["metal_gray", "metal_rust", "wood_gray"]
	for node in b.find_children("*", "MeshInstance3D", true, false):
		var m := node as MeshInstance3D
		if m.mesh == null or not (m.mesh is ArrayMesh):
			continue
		var sc := m.mesh.get_surface_count()
		var any := false
		for s in sc:
			var mt := m.mesh.surface_get_material(s)
			if mt != null and targets.has(String(mt.resource_name)):
				any = true
		if not any:
			continue
		var xf: Transform3D = b.global_transform.affine_inverse() * m.global_transform
		var nm := ArrayMesh.new()
		var removed := 0
		for s in sc:
			var arr := m.mesh.surface_get_arrays(s)
			var mt := m.mesh.surface_get_material(s)
			var mname := String(mt.resource_name) if mt != null else ""
			var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if targets.has(mname) and I.size() > 0:
				var P: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var keep := PackedInt32Array()
				for c in _components(P, I, xf):
					var mn: Vector3 = c["mn"]
					var mx: Vector3 = c["mx"]
					var sz := mx - mn
					var thin := minf(sz.x, sz.z) <= 0.035
					var band := mn.y >= 0.95 and mx.y <= 2.15 and maxf(sz.x, sz.z) <= 1.45
					# bottom bar of a window frame: a flat bar about 0.09 tall, 0.8 m or longer, between 0.9 and 1.5 m up
					if mname == "metal_gray" and absf(sz.y - 0.09) < 0.02 and mn.y > 0.85 and mn.y < 1.5:
						if sz.x >= 0.8 and sz.z <= 0.12:
							wins.append({"nz": true, "c": (mn.x + mx.x) * 0.5, "y0": mn.y, "fw": sz.x, "p0": mn.z, "p1": mx.z})
						elif sz.z >= 0.8 and sz.x <= 0.12:
							wins.append({"nz": false, "c": (mn.z + mx.z) * 0.5, "y0": mn.y, "fw": sz.z, "p0": mn.x, "p1": mx.x})
					if thin and band:
						removed += (c["tris"] as Array).size()
						continue
					for t in (c["tris"] as Array):
						keep.append(I[t * 3])
						keep.append(I[t * 3 + 1])
						keep.append(I[t * 3 + 2])
				if keep.size() == 0:
					keep = PackedInt32Array([0, 0, 0])
				arr[Mesh.ARRAY_INDEX] = keep
			nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			nm.surface_set_material(s, mt)
		if removed > 0:
			var ovs: Array = []
			for s in sc:
				ovs.append(m.get_surface_override_material(s))
			_sh_swaps.append([m, m.mesh, nm])
			m.mesh = nm
			for s in sc:
				m.set_surface_override_material(s, ovs[s])
	# outward side: east of x = 3 m, south of z = -1.5 m (the north kitchen bump-out sits at z < -6)
	for w in wins:
		var mid := ((w["p0"] as float) + (w["p1"] as float)) * 0.5
		if w["nz"]:
			w["s"] = 1.0 if mid > -1.5 else -1.0
		else:
			w["s"] = 1.0 if mid > 3.0 else -1.0
		w["outer"] = w["p1"] if w["s"] > 0.0 else w["p0"]
		w["y1"] = 2.19
		w["glass"] = true
	return wins

# Other buildings: one record per glass pane.
func _glass_windows(b: Node3D, off: float, pad_w: float, pad_h: float) -> Array:
	var panes: Array = []
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	for node in b.find_children("*", "MeshInstance3D", true, false):
		var m := node as MeshInstance3D
		if m.mesh == null:
			continue
		var xf: Transform3D = b.global_transform.affine_inverse() * m.global_transform
		for s in m.mesh.get_surface_count():
			var mt := m.mesh.surface_get_material(s)
			if mt == null or String(mt.resource_name) != "glass_cracked":
				continue
			var arr := m.mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_INDEX] == null:
				continue
			for c in _components(arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_INDEX], xf):
				var mn: Vector3 = c["mn"]
				var mx: Vector3 = c["mx"]
				lo = lo.min(mn)
				hi = hi.max(mx)
				panes.append([mn, mx])
	var ctr := (lo + hi) * 0.5
	var wins: Array = []
	for p in panes:
		var mn: Vector3 = p[0]
		var mx: Vector3 = p[1]
		var sz := mx - mn
		var nz := sz.z <= 0.05
		if not nz and sz.x > 0.05:
			continue
		var plane := ((mn.z + mx.z) * 0.5) if nz else ((mn.x + mx.x) * 0.5)
		var sgn := 1.0 if plane > (ctr.z if nz else ctr.x) else -1.0
		var along := sz.x if nz else sz.z
		wins.append({"nz": nz, "s": sgn, "c": ((mn.x + mx.x) * 0.5) if nz else ((mn.z + mx.z) * 0.5),
			"y0": mn.y - pad_h * 0.5, "y1": mx.y + pad_h * 0.5, "fw": along + pad_w, "outer": plane + sgn * off, "glass": false})
	return wins

func _add_shutters(b: Node3D, wins: Array, add_glass: bool) -> void:
	for w in wins:
		var nz: bool = w["nz"]
		var sgn: float = w["s"]
		var fw: float = w["fw"]
		var y0: float = w["y0"]
		var y1: float = w["y1"]
		var c: float = w["c"]
		var outer: float = w["outer"]
		var fh := y1 - y0
		var yc := (y0 + y1) * 0.5
		var leaf_w := clampf(fw * 0.45, 0.3, 0.62)
		if add_glass and w["glass"]:
			_sh_box(b, nz, c, yc, outer - sgn * 0.05, fw - 0.2, fh - 0.2, 0.012, _sh_glass)
		var seed_h: int = absi(hash(Vector3i(roundi(((c if nz else outer)) * 10.0), roundi(((outer if nz else c)) * 10.0), 7)))
		var look: int = seed_h % 5
		var left_open := look == 0 or look == 2 or look == 3
		var right_open := look == 1 or look == 2 or look == 4
		var left_closed := look == 4
		var right_closed := look == 3
		var along_gap := fw * 0.5 + 0.03 + leaf_w * 0.5
		var closed_w := fw * 0.5 - 0.02
		var open_plane := outer + sgn * 0.025
		var closed_plane := outer + sgn * 0.05
		if left_open and not _side_blocked(wins, w, c - along_gap, leaf_w):
			_sh_box(b, nz, c - along_gap, yc, open_plane, leaf_w, fh, 0.04, _sh_mat)
		if right_open and not _side_blocked(wins, w, c + along_gap, leaf_w):
			_sh_box(b, nz, c + along_gap, yc, open_plane, leaf_w, fh, 0.04, _sh_mat)
		if left_closed:
			_sh_box(b, nz, c - closed_w * 0.5 - 0.01, yc, closed_plane, closed_w, fh - 0.04, 0.04, _sh_mat)
		if right_closed:
			_sh_box(b, nz, c + closed_w * 0.5 + 0.01, yc, closed_plane, closed_w, fh - 0.04, 0.04, _sh_mat)

func _sh_box(b: Node3D, nz: bool, along: float, y: float, plane: float, w: float, h: float, t: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, t) if nz else Vector3(t, h, w)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = Vector3(along, y, plane) if nz else Vector3(plane, y, along)
	b.add_child(mi)
	_sh_nodes.append(mi)
	shutter_count += 1

# True when an open leaf at this spot would land on top of the next window on the same wall.
func _side_blocked(wins: Array, w: Dictionary, at: float, leaf_w: float) -> bool:
	for d in _door_gaps:
		if d["nz"] == w["nz"] and absf((d["outer"] as float) - (w["outer"] as float)) < 0.6:
			if at + leaf_w * 0.5 > (d["a"] as float) - 0.05 and at - leaf_w * 0.5 < (d["b"] as float) + 0.05:
				return true
	for o in wins:
		if o == w:
			continue
		if o["nz"] == w["nz"] and absf((o["outer"] as float) - (w["outer"] as float)) < 0.5:
			if absf((o["c"] as float) - at) < leaf_w * 0.5 + (o["fw"] as float) * 0.5 + 0.03:
				return true
	return false


# ---------------------------------------------------------------- wrecked ship rear flicker (Test World only)
# The hull model holds a burnt end cap whose triangles sit exactly on top of the light-grey and dark hull plates (about 140
# pairs, all at the rear end). Two surfaces in the same place fight over which one is drawn, so the rear flickers between
# white and grey. This drops the plate triangles that lie under the burnt cap, on a copy of the meshes; the model file is
# never edited.
var hull_overlaps_removed := 0

func _tri_info(P: PackedVector3Array, I: PackedInt32Array, t: int, xf: Transform3D) -> Array:
	var a: Vector3 = xf * P[I[t * 3]]
	var b: Vector3 = xf * P[I[t * 3 + 1]]
	var c: Vector3 = xf * P[I[t * 3 + 2]]
	var cen := (a + b + c) / 3.0
	var nrm := (b - a).cross(c - a)
	if nrm.length() < 0.000001:
		return []
	return [cen, nrm.normalized()]

func fix_hull_overlaps(crater: Node) -> void:
	var hull := crater.get_node_or_null("ShuttleHull") as Node3D
	if hull == null:
		return
	var cell := 0.05
	var over := {}
	var insts: Array = []
	for node in hull.find_children("*", "MeshInstance3D", true, false):
		var m := node as MeshInstance3D
		if m.mesh != null and m.mesh is ArrayMesh:
			insts.append(m)
	for m in insts:
		var mi := m as MeshInstance3D
		var xf: Transform3D = hull.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(s)
			if mt == null or String(mt.resource_name) != "ship_burnt":
				continue
			var arr := mi.mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_INDEX] == null:
				continue
			var P: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in I.size() / 3:
				var inf := _tri_info(P, I, t, xf)
				if inf.is_empty():
					continue
				var cen: Vector3 = inf[0]
				var k := Vector3i(floori(cen.x / cell), floori(cen.y / cell), floori(cen.z / cell))
				if not over.has(k):
					over[k] = []
				(over[k] as Array).append(inf)
	if over.is_empty():
		return
	for m in insts:
		var mi := m as MeshInstance3D
		var names: Array = []
		var any := false
		for s in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(s)
			var nmx := String(mt.resource_name) if mt != null else ""
			names.append(nmx)
			if nmx == "ship_light_old" or nmx == "ship_dark":
				any = true
		if not any:
			continue
		var xf: Transform3D = hull.global_transform.affine_inverse() * mi.global_transform
		var nm := ArrayMesh.new()
		var removed := 0
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			if (names[s] == "ship_light_old" or names[s] == "ship_dark") and arr[Mesh.ARRAY_INDEX] != null:
				var P: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var keep := PackedInt32Array()
				for t in I.size() / 3:
					var inf := _tri_info(P, I, t, xf)
					var drop := false
					if not inf.is_empty() and (inf[0] as Vector3).z > 5.0:
						var cen: Vector3 = inf[0]
						var nrm: Vector3 = inf[1]
						var k := Vector3i(floori(cen.x / cell), floori(cen.y / cell), floori(cen.z / cell))
						for dx in range(-1, 2):
							for dy in range(-1, 2):
								for dz in range(-1, 2):
									var key := Vector3i(k.x + dx, k.y + dy, k.z + dz)
									if over.has(key):
										for o in over[key]:
											var oc: Vector3 = o[0]
											if nrm.dot(o[1] as Vector3) > 0.97 and absf((oc - cen).dot(nrm)) < 0.012 and oc.distance_to(cen) < 0.05:
												drop = true
					if drop:
						removed += 1
					else:
						keep.append(I[t * 3])
						keep.append(I[t * 3 + 1])
						keep.append(I[t * 3 + 2])
				if keep.size() == 0:
					keep = PackedInt32Array([0, 0, 0])
				arr[Mesh.ARRAY_INDEX] = keep
			nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			nm.surface_set_material(s, mi.mesh.surface_get_material(s))
		if removed > 0:
			var ovs: Array = []
			for s in mi.mesh.get_surface_count():
				ovs.append(mi.get_surface_override_material(s))
			mi.mesh = nm
			for s in nm.get_surface_count():
				mi.set_surface_override_material(s, ovs[s])
			hull_overlaps_removed += removed
	print("hull overlap fix: removed ", hull_overlaps_removed, " plate triangles under the burnt cap")
