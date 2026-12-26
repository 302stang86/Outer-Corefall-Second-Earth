extends RefCounted
# Test World only (New Game > Test World): the community cemetery between the repair shop and the dry pond.
# Thirty-two older graves and eight fresh raid graves mixed together (some grouped as couples and families), a fenced site with a gravel
# path from the south gate to a small mausoleum you can walk into, two benches, and a large unused lawn in the south half.
# Layout numbers live in tw_cemetery_plan.gd. Models come from the asset builder (assets/models/tw_grave_*.glb, CB-assetslow library/cemetery).
#
# Main._apply_world_upgrades calls build() after the painted look, so the painted look never recolours it (build() calls reserve() first: the
# grass is planted around the player as they walk, so the cleared patches can be added at any time). Nothing here runs outside the Test World.
# The mausoleum's collectible spot is the model's "collectible_anchor" marker. Nothing is placed there yet (the egg cards are not in the game).

const _Plan = preload("res://scripts/tw_cemetery_plan.gd")
const FT := 0.3048
const TEX_STONE := "res://assets/textures/painted/act1_painted_foundation_v1.webp"
const TEX_CONC := "res://assets/textures/test_world/painted_frontier/act1_painted_concrete_precast_v2.webp"
const MESSAGES := ["Always\nremembered", "At peace", "In our hearts", "Never\nforgotten", "Together\nin memory", "Gone but\nremembered"]
const PANEL_FT := 20.0
const POST_HALF_M := 0.31
# solid footprint per headstone model (width, height, depth, x offset, z offset), metres
const STONE_BOX := {
	"old_slab": [0.74, 0.95, 0.30, 0.0, 0.0], "old_arch": [0.74, 0.94, 0.30, 0.0, 0.0], "old_cross": [0.74, 1.1, 0.30, 0.0, 0.0],
	"old_low": [0.78, 0.36, 0.40, 0.0, 0.0], "old_cracked": [0.74, 0.88, 0.30, 0.0, 0.0], "old_fallen": [1.0, 0.2, 1.0, -0.1, 0.0],
	"fresh_arch": [0.74, 0.9, 0.30, 0.0, 0.0], "fresh_slab": [0.74, 0.84, 0.30, 0.0, 0.0],
}

const TEX_DIR := "res://assets/textures/test_world/cemetery/"
# ChatGPT's cemetery set (Painted_Frontier_Cemetery_Textures_v1): material name -> [file, tiles per metre]. A tile is about 4 ft on stones and moss,
# 9 ft on concrete and roof, 5 ft on earth. A missing file falls back to the earlier foundation / concrete look.
const MAT_TEX := {
	"grave_stone_old": ["tw_grave_stone_old_v1.webp", 0.8],
	"grave_stone_fresh": ["tw_grave_stone_fresh_v1.webp", 0.8],
	"grave_stone_plinth": ["tw_grave_stone_plinth_v1.webp", 0.9],
	"grave_inscription_plate": ["tw_grave_inscription_plate_v1.webp", 1.6],
	"grave_moss": ["tw_grave_moss_v1.webp", 0.9],
	"mausoleum_stone": ["tw_mausoleum_stone_v1.webp", 0.35],
	"cemetery_pillar_stone": ["tw_mausoleum_stone_v1.webp", 0.5],
	"mausoleum_floor": ["tw_mausoleum_stone_v1.webp", 0.5],
	"bench_stone": ["tw_mausoleum_stone_v1.webp", 0.6],
	"mausoleum_trim": ["tw_mausoleum_trim_v1.webp", 0.5],
	"mausoleum_roof": ["tw_mausoleum_roof_v1.webp", 0.35],
	"mausoleum_metal": ["tw_cemetery_fence_metal_v1.webp", 1.0],
	"cemetery_fence_metal": ["tw_cemetery_fence_metal_v1.webp", 1.0],
	"grave_earth": ["tw_grave_earth_v1.webp", 0.65],
}
static var _set_tex: Dictionary = {}
static var _stone_tex: Texture2D = null
static var _conc_tex: Texture2D = null

# ============================================================================ reserve: keep grass off the mounds, the mausoleum and the benches
static func reserve(crater: Crater) -> void:
	var rects: Array = []
	for g in _Plan.graves():
		if g["fresh"]:
			var p: Vector2 = g["p"]
			rects.append([Vector2(p.x, p.y + 4.3), 1.9, 4.3])
	rects.append([Vector2(_Plan.MAUS.x, _Plan.MAUS.y + 3.0), 10.5, 14.0])
	for b in _Plan.BENCHES:
		rects.append([b, 3.2, 2.2])
	crater.terrain.clear_rects.append_array(rects)

# ============================================================================ build
static func build(crater: Crater) -> void:
	if ModelUtil.spawn("tw_grave_mausoleum_a_v1") == null:
		print("Cemetery: models are missing (assets/models/tw_grave_*.glb), nothing built")
		return
	reserve(crater)
	_load_textures()
	var root := Node3D.new()
	root.name = "Cemetery"
	crater.add_child(root)
	var prev: bool = crater._no_vis
	crater._no_vis = true
	_fence(crater, root)
	_mausoleum(crater, root)
	for b in _Plan.BENCHES:
		var m := _place(crater, root, "tw_grave_bench_a_v1", b, 0.0)
		_style(m, 1.0)
		crater._box(crater.ground(b) + Vector3(0, 0, 0), Vector3(1.5, 0.5, 0.45), Color(0.5, 0.5, 0.5), true, 0.0)
	var n_old := 0
	var n_fresh := 0
	var mound_i := 0
	var fresh_i := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7312
	for g in _Plan.graves():
		var p: Vector2 = g["p"]
		var kind: String = g["kind"]
		var fresh: bool = g["fresh"]
		var m := _place(crater, root, "tw_grave_%s_a_v1" % kind, p, float(g["yaw"]))
		if m == null:
			continue
		_style(m, 1.0 if fresh else rng.randf_range(0.9, 1.08))
		var b: Array = STONE_BOX[kind]
		var off := Basis(Vector3.UP, float(g["yaw"])) * Vector3(float(b[3]), 0.0, float(b[4]))
		crater._box(crater.ground(p) + off, Vector3(float(b[0]), float(b[1]), float(b[2])), Color(0.5, 0.5, 0.5), true, float(g["yaw"]))
		var msg: String = MESSAGES[(n_old + n_fresh * 3 + int(absf(p.x) * 7.0)) % MESSAGES.size()]
		_inscribe(m, kind, msg, fresh)
		if fresh:
			var mp := Vector2(p.x, p.y + 4.3)
			var mound := _place(crater, root, "tw_grave_mound_%s_v1" % ["a", "b", "c"][mound_i % 3], mp, 0.0)
			mound_i += 1
			if mound != null:
				_style(mound, 1.0)
			_tribute(crater, root, fresh_i, p, mp, rng)
			fresh_i += 1
			n_fresh += 1
		else:
			n_old += 1
	crater._no_vis = prev
	print("Cemetery: %d older and %d fresh graves, fence, gate, mausoleum and benches built" % [n_old, n_fresh])

static func _place(crater: Crater, root: Node3D, model_name: String, p_ft: Vector2, yaw: float) -> Node3D:
	var m := ModelUtil.spawn(model_name)
	if m == null:
		return null
	m.position = crater.ground(p_ft)
	m.rotation.y = yaw
	root.add_child(m)
	return m

# ============================================================================ look: painted stone and concrete, vertex-coloured earth
static func _load_textures() -> void:
	if _stone_tex == null and ResourceLoader.exists(TEX_STONE):
		_stone_tex = load(TEX_STONE) as Texture2D
	if _conc_tex == null and ResourceLoader.exists(TEX_CONC):
		_conc_tex = load(TEX_CONC) as Texture2D
	if _set_tex.is_empty():
		for k in MAT_TEX:
			var f: String = TEX_DIR + String(MAT_TEX[k][0])
			if ResourceLoader.exists(f):
				_set_tex[k] = load(f) as Texture2D
		print("Cemetery textures: %d of %d new painted textures found" % [_set_tex.size(), MAT_TEX.size()])

static func _style(root: Node, tone: float) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var inst := mi as MeshInstance3D
		if inst.mesh == null:
			continue
		for i in inst.mesh.get_surface_count():
			var src := inst.mesh.surface_get_material(i) as StandardMaterial3D
			if src == null:
				continue
			var m := src.duplicate() as StandardMaterial3D
			var nm := String(src.resource_name)
			m.metallic = 0.0
			m.metallic_specular = 0.2
			m.roughness = maxf(m.roughness, 0.9)
			if _set_tex.has(nm):
				# the new painted texture carries the colour: no flat tint on top (only the small per-stone tone), no vertex colour on the earth
				var tx: Texture2D = _set_tex[nm]
				var sc: float = float(MAT_TEX[nm][1])
				if nm.begins_with("grave_stone"):
					m.albedo_color = Color(tone, tone, tone)
				else:
					m.albedo_color = Color.WHITE
				m.vertex_color_use_as_albedo = false
				m.roughness = 1.0 if nm == "grave_earth" else maxf(m.roughness, 0.9)
				_triplanar(m, tx, sc)
			elif nm.begins_with("grave_stone"):
				m.albedo_color = Color(m.albedo_color.r * tone, m.albedo_color.g * tone, m.albedo_color.b * tone)
				_triplanar(m, _stone_tex, 1.4)
			elif nm == "mausoleum_stone" or nm == "cemetery_pillar_stone" or nm == "mausoleum_floor" or nm == "bench_stone":
				_triplanar(m, _conc_tex, 0.9)
			elif nm == "grave_earth":
				m.vertex_color_use_as_albedo = true
				m.albedo_color = Color.WHITE
				m.roughness = 1.0
			elif nm.ends_with("metal") or nm == "mausoleum_handle":
				m.roughness = 0.8
			inst.set_surface_override_material(i, m)

static func _triplanar(m: StandardMaterial3D, tex: Texture2D, scale: float) -> void:
	if tex == null:
		return
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)

# ============================================================================ inscriptions: short, nameless, readable close up
static func _inscribe(model: Node, kind: String, msg: String, fresh: bool) -> void:
	if kind == "old_cross":
		return
	var an := model.find_child("inscription_anchor", true, false) as Node3D
	if an == null:
		return
	var l := Label3D.new()
	l.text = msg
	l.font_size = 24
	l.pixel_size = 0.0027
	l.line_spacing = -2.0
	l.shaded = false
	l.double_sided = false
	l.outline_size = 0
	l.modulate = Color(0.2, 0.23, 0.26, 0.95) if fresh else Color(0.3, 0.33, 0.35, 0.5)
	l.position = Vector3(0, 0, 0.002)
	an.add_child(l)

# ============================================================================ tributes on some of the fresh graves
static func _tribute(crater: Crater, root: Node3D, idx: int, stone: Vector2, mound: Vector2, rng: RandomNumberGenerator) -> void:
	var g := crater.ground(mound)
	var want_flowers := idx == 0 or idx == 3 or idx == 7
	var want_pot := idx == 2 or idx == 7
	var want_lantern := idx == 5
	if want_flowers:
		var f := ModelUtil.spawn("tw_grave_tribute_flowers_a_v1")
		if f != null:
			f.position = g + Vector3(rng.randf_range(-0.06, 0.06), 0.2, -0.55)
			f.rotation.y = rng.randf_range(-0.5, 0.5)
			root.add_child(f)
			_tribute_style(f)
	if want_pot:
		var p := ModelUtil.spawn("tw_grave_tribute_pot_a_v1")
		if p != null:
			p.position = crater.ground(stone) + Vector3(0.58, 0.0, 0.42)
			root.add_child(p)
			_tribute_style(p)
	if want_lantern:
		var l := ModelUtil.spawn("tw_grave_tribute_lantern_a_v1")
		if l != null:
			l.position = crater.ground(stone) + Vector3(-0.58, 0.0, 0.42)
			root.add_child(l)
			_tribute_style(l)

static func _tribute_style(m: Node) -> void:
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var inst := mi as MeshInstance3D
		if inst.mesh == null:
			continue
		for i in inst.mesh.get_surface_count():
			var src := inst.mesh.surface_get_material(i) as StandardMaterial3D
			if src != null:
				var d := src.duplicate() as StandardMaterial3D
				d.metallic = 0.0
				d.roughness = maxf(d.roughness, 0.9)
				inst.set_surface_override_material(i, d)

# ============================================================================ fence, pillars, gate
static func _fence(crater: Crater, root: Node3D) -> void:
	var gate_half_ft := (5.0 * FT + POST_HALF_M) / FT       # posts stand just outside the 10 ft clear opening
	var cx := _Plan.CX
	var runs: Array = [
		[Vector2(_Plan.X0, _Plan.Z0), Vector2(_Plan.X1, _Plan.Z0)],
		[Vector2(_Plan.X1, _Plan.Z0), Vector2(_Plan.X1, _Plan.Z1)],
		[Vector2(_Plan.X0, _Plan.Z1), Vector2(cx - gate_half_ft, _Plan.Z1)],
		[Vector2(cx + gate_half_ft, _Plan.Z1), Vector2(_Plan.X1, _Plan.Z1)],
		[Vector2(_Plan.X0, _Plan.Z0), Vector2(_Plan.X0, _Plan.Z1)],
	]
	var posts := {}
	for r in runs:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var len_ft := a.distance_to(b)
		var n := maxi(1, int(round(len_ft / PANEL_FT)))
		var d := (b - a) / len_ft
		var yaw := atan2(-d.y, d.x)
		var seg := len_ft / float(n)
		for i in n:
			var mid := a + d * (seg * (float(i) + 0.5))
			var m := ModelUtil.spawn("tw_grave_fence_panel_a_v1")
			if m != null:
				m.position = crater.ground(mid)
				m.rotation.y = yaw
				m.scale = Vector3(seg / PANEL_FT, 1.0, 1.0)
				root.add_child(m)
				_style(m, 1.0)
			if i % 2 == 0:
				posts[_key(a + d * (seg * float(i)))] = a + d * (seg * float(i))
		posts[_key(b)] = b
		var cm := (a + b) * 0.5
		crater._box(crater.ground(cm), Vector3(len_ft * FT, 1.5, 0.12), Color(0.27, 0.28, 0.32), true, yaw)
	for k in posts.keys():
		var pp: Vector2 = posts[k]
		var m := ModelUtil.spawn("tw_grave_fence_pillar_a_v1")
		if m != null:
			m.position = crater.ground(pp)
			root.add_child(m)
			_style(m, 1.0)
	# fixed-open gate: both leaves swung back inside, hinged at the posts
	for sx in [-1.0, 1.0]:
		var leaf := ModelUtil.spawn("tw_grave_gate_leaf_a_v1")
		if leaf != null:
			var hx: float = cx + float(sx) * (gate_half_ft - POST_HALF_M / FT)
			leaf.position = crater.ground(Vector2(hx, _Plan.Z1 - 0.8))
			leaf.rotation.y = PI * 0.5 + (0.0 if sx < 0.0 else 0.0)
			root.add_child(leaf)
			_style(leaf, 1.0)

static func _key(p: Vector2) -> String:
	return "%d,%d" % [int(round(p.x * 2.0)), int(round(p.y * 2.0))]

# ============================================================================ mausoleum
static func _mausoleum(crater: Crater, root: Node3D) -> void:
	var m := _place(crater, root, "tw_grave_mausoleum_a_v1", _Plan.MAUS, 0.0)
	if m == null:
		return
	_style(m, 1.0)
	var rp := m.find_child("inscription_anchor", true, false) as Node3D
	if rp != null:
		var l := Label3D.new()
		l.text = "Together\nin memory"
		l.font_size = 40
		l.pixel_size = 0.0035
		l.shaded = false
		l.outline_size = 0
		l.modulate = Color(0.25, 0.29, 0.32, 0.9)
		l.position = Vector3(0, 0, 0.004)
		rp.add_child(l)
	var W := 14.0 * FT
	var D := 16.0 * FT
	var t := 0.25
	var hw := 9.0 * FT
	var dw := 3.5 * FT
	var dh := 7.0 * FT
	var c := crater.ground(_Plan.MAUS)
	var col := Color(0.6, 0.62, 0.62)
	crater._box(c + Vector3(0, 0, -D * 0.5 + t * 0.5), Vector3(W, hw, t), col, true, 0.0)
	crater._box(c + Vector3(-W * 0.5 + t * 0.5, 0, 0), Vector3(t, hw, D - 2.0 * t), col, true, 0.0)
	crater._box(c + Vector3(W * 0.5 - t * 0.5, 0, 0), Vector3(t, hw, D - 2.0 * t), col, true, 0.0)
	var fw := (W - dw) * 0.5
	crater._box(c + Vector3(-(dw * 0.5 + fw * 0.5), 0, D * 0.5 - t * 0.5), Vector3(fw, hw, t), col, true, 0.0)
	crater._box(c + Vector3(dw * 0.5 + fw * 0.5, 0, D * 0.5 - t * 0.5), Vector3(fw, hw, t), col, true, 0.0)
	crater._box(c + Vector3(0, dh, D * 0.5 - t * 0.5), Vector3(dw, hw - dh, t), col, true, 0.0)
	crater._box(c + Vector3(0, hw, 0), Vector3(W + 0.5, 1.2, D + 0.5), col, true, 0.0)     # roof, well above head height
