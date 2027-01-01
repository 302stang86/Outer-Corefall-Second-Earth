extends Node3D
# Orrery Pit (crater 2, Act 2), stage 1: Test World only, reached by the Patrol's world map.
# Built from Mitchell's hand sketch (docs/ORRERY_PIT_LAYOUT_V9.md). The pit is a second, separate world placed 20 km east of Vespera so the
# Vespera crater never has to be unloaded; Player.origin_m / wall_r_ft / oxy_r_ft / pocket_on tell the player where the pit's centre is.
# Data are sketch pixels (5.5 ft per pixel, sketch centre (473, 361) = crater centre) turned into feet by _f(); X east, Z south. Engine: metres.
# Every building is 2 stories or less. Buildings, roads, the mine and the orrery rings are first-pass shapes with simple colours; the
# stylize handoff (docs/HANDOFF_STYLIZE_ORRERY_PIT.md) lists what ChatGPT paints next.

const FT := 0.3048
const _Arch = preload("res://scripts/tw_orrery_arch.gd")
const _Sites = preload("res://scripts/tw_orrery_sites.gd")
const _Ground = preload("res://scripts/tw_orrery_ground.gd")
const _Dat = preload("res://scripts/tw_orrery_arch_data.gd")
const _Ext = preload("res://scripts/tw_orrery_arch_data_extra.gd")
const ORIGIN := Vector3(20000.0, 0.0, 0.0)
const S := 5.5
const CX := 473.0
const CY := 361.0
const FLOOR_R := 2100.0
const RIM_R := 2584.0
const OXY_R := 2342.0
const HALF := 2800.0
const GRID := 481
const CITY_C := Vector2(532.0, 355.0)
const CITY_A := 225.0
const CITY_B := 215.0
const STORY := 11.0          # ft per story
# painted material repeat (feet) and roughness, from the ChatGPT handoff (MATERIALS.csv); anything missing uses 6 ft and 0.9
const REP := {
	"crater_floor_soil": [8.0, 0.98], "city_asphalt": [10.0, 0.93], "gravel_path": [6.0, 0.98], "dirt_track": [6.0, 0.98],
	"tilled_crops": [5.0, 0.98], "cemetery_grass_stone": [8.0, 0.98], "wall_cream_stucco": [8.0, 0.87], "wall_slate_siding": [6.0, 0.78],
	"wall_russet_brick": [8.0, 0.88], "wall_precast_blocks": [8.0, 0.91], "wall_verdant_sage": [8.0, 0.82], "wall_rust_corrugated": [6.0, 0.78],
	"roof_charcoal_standing_seam": [6.0, 0.72], "roof_bronze_corrugated": [6.0, 0.75], "city_wall_stone_steel": [10.0, 0.9],
	"timber_planks": [5.0, 0.92], "painted_dark_steel": [5.0, 0.8], "canvas_sand": [5.0, 0.98], "glass_smoke_blue": [4.0, 0.24],
	"gravestone_limestone": [4.0, 0.91], "mine_rock": [8.0, 0.98], "orrery_tarnished_steel": [6.0, 0.72], "landing_pad_concrete": [10.0, 0.93],
	"machinery_orange_metal": [5.0, 0.8],
	# modern prefab set (generated panels, Test World): smooth satin composite, fibre-cement and precast panels with fine reveal joints
	"prefab_sand": [8.0, 0.5], "prefab_white": [8.0, 0.45], "prefab_terracotta": [8.0, 0.55], "prefab_slate": [8.0, 0.5],
	"prefab_concrete": [8.0, 0.7], "prefab_sage": [8.0, 0.5], "prefab_charcoal": [8.0, 0.4, 0.1], "prefab_graphite": [5.0, 0.38, 0.1],
	"prefab_roof_graphite": [8.0, 0.4, 0.15], "prefab_roof_light": [8.0, 0.45, 0.12], "prefab_oak": [8.0, 0.5],
	"prefab_floor_grey": [8.0, 0.32], "prefab_floor_warm": [8.0, 0.32], "prefab_ceiling": [8.0, 0.8],
}
# The older painted wall, roof and trim tiles (brick, stucco, rust corrugated, planks, bronze roofs) read as old world.
# Every building asks for them by name, so they are swapped for the modern prefab panels here, in one place.
const MODERN := {
	"wall_cream_stucco": "prefab_sand", "wall_russet_brick": "prefab_terracotta", "wall_slate_siding": "prefab_slate",
	"wall_precast_blocks": "prefab_concrete", "wall_verdant_sage": "prefab_sage", "wall_rust_corrugated": "prefab_charcoal",
	"roof_charcoal_standing_seam": "prefab_roof_graphite", "roof_bronze_corrugated": "prefab_roof_light",
	"timber_planks": "prefab_oak", "painted_dark_steel": "prefab_graphite", "city_wall_stone_steel": "prefab_concrete",
}

var main: Node
var heights := PackedFloat32Array()
var cell := HALF * 2.0 / float(GRID - 1)    # feet
var _noise := FastNoiseLite.new()
var _mats := {}
var _rng := RandomNumberGenerator.new()
var _house_scenes := {}
var quad_spot: Interactable
var _ground: RefCounted           # painted ground masks (tw_orrery_ground.gd)
var _ground_mi: MeshInstance3D
var _wall_terrain: Node

static func _f(x: float, y: float) -> Vector2:
	return Vector2((x - CX) * S, (y - CY) * S)

static func _fp(pts: Array) -> Array:
	var out: Array = []
	for p in pts:
		var q: Vector2 = p
		out.append(_f(q.x, q.y))
	return out

const ARCH_POS := {
	"01": Vector2(680.0, -500.0),
	"02": Vector2(420.0, -220.0),
	"03": Vector2(920.0, -220.0),
	"04": Vector2(210.0, -25.0),
	"05": Vector2(400.0, 0.0),
	"06": Vector2(905.0, 40.0),
	"07": Vector2(580.0, 330.0),
	"08": Vector2(15.0, -900.0),
	"09": Vector2(500.0, -900.0),
	"10": Vector2(-840.0, -1140.0),
	"11": Vector2(445.0, 735.0),
	"13": Vector2(-650.0, -385.0),
	"14": Vector2(-625.0, 185.0),
	"A1": Vector2(65.0, -440.0),
	"A2": Vector2(190.0, -425.0),
	"A3": Vector2(60.0, 500.0),
	"A4": Vector2(100.0, 580.0),
	"A5": Vector2(1030.0, 375.0),
	"M1": Vector2(490.0, -210.0),
	"M2": Vector2(1035.0, -220.0),
	"D1": Vector2(-90.0, -432.0),
	"D2": Vector2(-90.0, 590.0),
	"D3": Vector2(190.0, 585.0),
	"D4": Vector2(1030.0, 512.0),
	"C1": Vector2(-25.0, -160.0),
	"C2": Vector2(680.0, -220.0),
	"C3": Vector2(1150.0, -220.0),
	"C4": Vector2(500.0, 60.0),
	"I1": Vector2(1040.0, 125.0),
	"I2": Vector2(415.0, 480.0),
	"C5": Vector2(-65.0, 35.0),
	"V1": Vector2(600.0, 733.0),
	"T1": Vector2(625.0, -350.0),
	"T2": Vector2(480.0, -338.0),
	"H1": Vector2(735.0, -343.0),
	"B1": Vector2(830.0, -338.0),
	"B2": Vector2(-380.0, -236.0),
	"R1": Vector2(-300.0, -236.0),
}
# ---- V10 city plan data (feet, X east, Z south; buildings: min corner, width along X, depth along Z)
const NEW_BLDGS := [
	["A1", "Walk-up apartments", 65, -440, 74, 56, 2, "res", "gable", "N"],
	["A2", "Courtyard apartments", 190, -425, 85, 60, 2, "res", "flat parapet", "N"],
	["A3", "Apartments", 60, 500, 75, 55, 2, "res", "hip", "N"],
	["A4", "Worker apartments", 100, 580, 86, 48, 2, "res", "shed", "S"],
	["A5", "Apartment block", 1030, 375, 75, 48, 2, "res", "flat parapet", "S"],
	["M1", "Shop + upstairs flats", 490, -210, 70, 48, 2, "retail", "gable", "N"],
	["M2", "Shop + upstairs flats", 1035, -220, 70, 48, 2, "retail", "flat parapet", "N"],
	["D1", "Duplex", -90, -432, 70, 42, 1, "res", "gable", "N"],
	["D2", "Duplex", -90, 590, 70, 42, 1, "res", "hip", "S"],
	["D3", "Duplex", 190, 585, 70, 42, 1, "res", "gable", "N"],
	["D4", "Duplex", 1030, 512, 76, 42, 1, "res", "shed", "N"],
	["C1", "Community centre", -25, -160, 75, 50, 1, "civic", "hip", "N"],
	["C2", "Cafe", 680, -220, 48, 40, 1, "retail", "shed", "N"],
	["C3", "Clothing shop", 1150, -220, 56, 44, 1, "retail", "gable", "N"],
	["C4", "General store", 500, 60, 70, 45, 1, "retail", "gable", "N"],
	["I1", "Utility workshop", 1040, 125, 65, 45, 1, "industrial", "shed", "W"],
	["I2", "Storage warehouse", 415, 480, 110, 75, 1, "industrial", "shed", "S"],
	["C5", "Laundry", -65, 35, 45, 35, 1, "retail", "flat parapet", "S"],
]
const HOUSES := [
	[-100, -625, 50, 39, "S"],
	[-30, -615, 50, 39, "N"],
	[50, -635, 39, 50, "S"],
	[145, -575, 50, 39, "N"],
	[219, -620, 50, 39, "S"],
	[385, -625, 50, 39, "N"],
	[465, -620, 50, 39, "S"],
	[410, -440, 39, 50, "N"],
	[-95, 260, 50, 39, "S"],
	[-5, 278, 39, 50, "N"],
	[92, 255, 50, 39, "S"],
	[190, 280, 50, 39, "N"],
	[-65, 500, 50, 39, "S"],
	[160, 530, 39, 50, "N"],
	[900, 305, 50, 39, "S"],
	[990, 320, 39, 50, "N"],
	[920, 520, 50, 39, "S"],
	[1055, 570, 50, 39, "N"],
]
const ROADS := [
	[32, [Vector2(-920, -265),Vector2(1375, -265),Vector2(1375, -50),Vector2(1570, -50)], "street"],
	[28, [Vector2(-150, -1015),Vector2(-150, 710),Vector2(340, 710)], "street"],
	[26, [Vector2(-150, -710),Vector2(600, -710),Vector2(600, -265)], "street"],
	[30, [Vector2(340, -50),Vector2(340, 1150)], "street"],
	[26, [Vector2(340, -50),Vector2(1375, -50)], "street"],
	[24, [Vector2(840, -50),Vector2(840, 710),Vector2(340, 710)], "street"],
	[24, [Vector2(840, 710),Vector2(1175, 710),Vector2(1175, 450),Vector2(1150, 450)], "street"],
	[16, [Vector2(-150, -500),Vector2(320, -500),Vector2(320, -710)], "street"],
	[14, [Vector2(320, -500),Vector2(600, -500)], "street"],
	[16, [Vector2(-150, 440),Vector2(340, 440)], "street"],
	[14, [Vector2(840, 450),Vector2(1175, 450)], "street"],
	[16, [Vector2(340, 100),Vector2(-90, 100),Vector2(-150, 100)], "street"],
	[16, [Vector2(600, -395),Vector2(960, -395),Vector2(960, -265)], "street"],
	[14, [Vector2(600, -710),Vector2(950, -710),Vector2(950, -680)], "alley"],
	[14, [Vector2(340, -115),Vector2(1375, -115)], "alley"],
	[12, [Vector2(340, -265),Vector2(340, -50)], "alley"],
	[14, [Vector2(340, 150),Vector2(840, 150)], "alley"],
	[18, [Vector2(340, 600),Vector2(840, 600)], "alley"],
	[14, [Vector2(-600, -265),Vector2(-600, -310)], "alley"],
	[8, [Vector2(-475, -120),Vector2(-475, 415)], "walk"],
	[8, [Vector2(-680, 160),Vector2(-265, 160)], "walk"],
	[8, [Vector2(-475, -120),Vector2(-475, -265)], "walk"],
	[8, [Vector2(1000, -395),Vector2(1000, -355),Vector2(960, -355)], "walk"],
	[8, [Vector2(60, -830),Vector2(60, -710)], "walk"],
	[8, [Vector2(550, -820),Vector2(550, -710)], "walk"],
	[8, [Vector2(340, 875),Vector2(505, 875),Vector2(505, 855)], "walk"],
	[14, [Vector2(340, 845),Vector2(255, 845)], "alley"],
	[12, [Vector2(-150, -790),Vector2(-265, -790)], "alley"],
]
const YARDS := [
	["Community park", 1000, -610, 160, 190, "park"],
	["Market stalls", 815, -505, 120, 95, "market"],
	["Market loading", 675, -645, 140, 100, "yard"],
	["Clinic parking", 140, -900, 75, 60, "yard"],
	["Office courtyard", 650, -900, 115, 75, "yard"],
	["Diner parking", 590, 20, 120, 100, "yard"],
	["Repair apron", 900, 150, 120, 55, "yard"],
	["Refinery tank yard", 405, 295, 110, 145, "yard"],
	["Station pad", 610, 795, 200, 150, "pad"],
	["Quad display", -570, -385, 90, 48, "yard"],
	["Inn garden", 85, -110, 110, 90, "park"],
	["Reserved future use", -230, 760, 480, 175, "reserved"],
]

# ------------------------------------------------------------------ ground
func _h_ft(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	# the wall climbs 600 ft to a flat plateau, the same height and profile as Vespera's (Vespera: 600 ft over 337 ft; here over the wider ring)
	var k := clampf((r - FLOOR_R) / (RIM_R - FLOOR_R), 0.0, 1.0)
	var rise := (0.5 * k + 0.5 * smoothstep(0.0, 1.0, k)) * 600.0
	var amp := 1.4 * smoothstep(1500.0, 2100.0, r)      # flat floor: the city, pad and farm sit on level ground
	return rise + _noise.get_noise_2d(x * 0.9, z * 0.9) * amp

func height_at(x_m: float, z_m: float) -> float:
	var fx: float = clampf(x_m / FT / cell + float(GRID - 1) * 0.5, 0.0, float(GRID) - 1.001)
	var fz: float = clampf(z_m / FT / cell + float(GRID - 1) * 0.5, 0.0, float(GRID) - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - float(ix)
	var tz := fz - float(iz)
	var h00 := heights[iz * GRID + ix]
	var h10 := heights[iz * GRID + ix + 1]
	var h01 := heights[(iz + 1) * GRID + ix]
	var h11 := heights[(iz + 1) * GRID + ix + 1]
	if tx + tz <= 1.0:
		return h00 + (h10 - h00) * tx + (h01 - h00) * tz
	return h11 + (h01 - h11) * (1.0 - tx) + (h10 - h11) * (1.0 - tz)

# World position (metres) of a point given in pit feet.
func ground(p_ft: Vector2) -> Vector3:
	var lx := p_ft.x * FT
	var lz := p_ft.y * FT
	return Vector3(ORIGIN.x + lx, height_at(lx, lz), ORIGIN.z + lz)

func local_ground(p_ft: Vector2) -> Vector3:
	return Vector3(p_ft.x * FT, height_at(p_ft.x * FT, p_ft.y * FT), p_ft.y * FT)

func build(m: Node) -> void:
	main = m
	name = "OrreryPit"
	position = ORIGIN
	_noise.seed = 4412
	_noise.frequency = 0.01
	_rng.seed = 4412
	_build_terrain()
	_ground = _Ground.new(HALF)
	_ground.clip_c = _f(CITY_C.x, CITY_C.y)
	_ground.clip_r = Vector2(CITY_A * S, CITY_B * S)
	_build_roads()
	_build_city_wall()
	_build_city()
	_build_station()
	_build_farm()
	_build_cemetery()
	_Sites.build_all(self)
	_build_mine()
	_build_outside()
	_build_rings()
	_build_wall()
	_finish_ground()

func _build_terrain() -> void:
	heights.resize(GRID * GRID)
	for gz in GRID:
		for gx in GRID:
			var x := (float(gx) - float(GRID - 1) * 0.5) * cell
			var z := (float(gz) - float(GRID - 1) * 0.5) * cell
			heights[gz * GRID + gx] = _h_ft(x, z) * FT
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	verts.resize(GRID * GRID)
	norms.resize(GRID * GRID)
	cols.resize(GRID * GRID)
	var cm := cell * FT
	for gz in GRID:
		for gx in GRID:
			var i := gz * GRID + gx
			var x := (float(gx) - float(GRID - 1) * 0.5) * cm
			var z := (float(gz) - float(GRID - 1) * 0.5) * cm
			verts[i] = Vector3(x, heights[i], z)
			var hl := heights[gz * GRID + maxi(gx - 1, 0)]
			var hr := heights[gz * GRID + mini(gx + 1, GRID - 1)]
			var hu := heights[maxi(gz - 1, 0) * GRID + gx]
			var hd := heights[mini(gz + 1, GRID - 1) * GRID + gx]
			var n := Vector3(hl - hr, 2.0 * cm, hu - hd).normalized()
			norms[i] = n
			var r_ft := Vector2(x, z).length() / FT
			var wall_k := smoothstep(FLOOR_R - 60.0, FLOOR_R + 160.0, r_ft)
			var tint := _noise.get_noise_2d(x * 3.1, z * 3.1) * 0.05
			var soil := Color(0.95 + tint, 0.93 + tint, 0.9 + tint)
			var metal := Color(0.62, 0.64, 0.68).lerp(Color(0.8, 0.82, 0.86), clampf(1.0 - n.y, 0.0, 1.0) * 2.0)
			cols[i] = soil.lerp(metal, wall_k)
	for gz in GRID - 1:
		for gx in GRID - 1:
			var a := gz * GRID + gx
			var b := a + 1
			var c := a + GRID
			var d := c + 1
			idx.append_array(PackedInt32Array([a, b, c, b, d, c]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat: StandardMaterial3D = _tmat("crater_floor_soil").duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = true
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	_ground_mi = mi
	mi.mesh = mesh
	add_child(mi)
	var body := StaticBody3D.new()
	body.add_to_group("terrain")
	var shape := HeightMapShape3D.new()
	shape.map_width = GRID
	shape.map_depth = GRID
	shape.map_data = heights
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3(cm, 1.0, cm)
	body.add_child(cs)
	add_child(body)

# ------------------------------------------------------------------ small helpers
func _mat(col: Color, rough := 0.9, glow := 0.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [col.to_html(), rough, glow]
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m
func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

# Painted material by id (assets/textures/orrery/). World-space triplanar so any mesh gets the pattern without UVs.
func _tmat(req_id: String, two_sided := false) -> StandardMaterial3D:
	var id: String = String(MODERN.get(req_id, req_id))
	var key := "t_" + id + ("_2" if two_sided else "")
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	var tex := _tex("res://assets/textures/orrery/orrery_painted_%s_basecolor_v1.webp" % id)
	if tex != null:
		m.albedo_texture = tex
	else:
		m.albedo_color = Color(0.55, 0.5, 0.45)
	var info: Array = REP.get(id, [6.0, 0.9])
	m.roughness = float(info[1])
	if info.size() > 2:
		m.metallic = float(info[2])
		m.metallic_specular = 0.6
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	var sc := 1.0 / (float(info[0]) * FT)
	m.uv1_scale = Vector3(sc, sc, sc)
	if two_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[key] = m
	return m

# A flat sign plate (1024 x 256 painted lettering) on a quad that faces +z (yaw turns it).
func _sign(parent: Node3D, id: String, pos: Vector3, width_m := 3.2, yaw := 0.0) -> void:
	var tex := _tex("res://assets/textures/orrery/signs/orrery_%s_sign_v1.webp" % id)
	if tex == null:
		return
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(width_m, width_m * 0.25)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.material = m
	mi.mesh = qm
	mi.position = pos
	mi.rotation.y = yaw
	parent.add_child(mi)

func _box(parent: Node3D, pos: Vector3, size: Vector3, col: Variant, yaw := 0.0, rough := 0.9, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	if col is String:
		bm.material = _tmat(String(col))
	else:
		bm.material = _mat(col as Color, rough, glow)
	mi.mesh = bm
	mi.position = pos
	mi.rotation.y = yaw
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, pos: Vector3, r: float, h: float, col: Variant) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	if col is String:
		cm.material = _tmat(String(col))
	else:
		cm.material = _mat(col as Color)
	mi.mesh = cm
	mi.position = pos
	parent.add_child(mi)
	return mi

func _solid(parent: Node3D, pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	parent.add_child(b)

func _label(parent: Node3D, text: String, pos: Vector3, size := 0.9, yaw := 0.0) -> void:
	if not GameState.test_play:
		return                        # floating text stand-ins for missing sign pictures are Test World only
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.01 * size
	l.modulate = Color(0.96, 0.92, 0.8)
	l.outline_size = 10
	l.outline_modulate = Color(0.08, 0.06, 0.04)
	l.position = pos
	l.rotation.y = yaw
	l.double_sided = true
	parent.add_child(l)

# A flat ribbon laid on the ground along a line of sketch points.
func _ribbon(pts: Array, width_ft: float, mat_id: String, lift: float, parent: Node3D = null) -> void:
	var layer := -1
	match mat_id:
		"city_asphalt": layer = _Ground.ASPHALT
		"sidewalk": layer = _Ground.SIDEWALK
		"gravel_path": layer = _Ground.GRAVEL
		"landing_pad_concrete": layer = _Ground.CONCRETE
		"dirt_track": layer = _Ground.DIRT
		"tilled_crops": layer = _Ground.TILLED
		"cemetery_grass_stone": layer = _Ground.LAWN
	if layer >= 0 and _ground != null:
		_ground.capsule(pts, width_ft, layer)      # painted into the ground, not laid on top of it
		return
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var hw := width_ft * 0.5 * FT
	var pos_list: Array = []
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var steps := maxi(int(a.distance_to(b) / 10.0), 1)
		for s in steps:
			pos_list.append(a.lerp(b, float(s) / float(steps)))
	pos_list.append(pts[pts.size() - 1])
	for i in pos_list.size():
		var p: Vector2 = pos_list[i]
		var q: Vector2 = pos_list[mini(i + 1, pos_list.size() - 1)] if i < pos_list.size() - 1 else p
		var q0: Vector2 = pos_list[maxi(i - 1, 0)]
		var dir := (q - q0)
		if dir.length() < 0.001:
			dir = Vector2(1.0, 0.0)
		dir = dir.normalized()
		var side := Vector2(-dir.y, dir.x) * hw / FT
		var l: Vector2 = p + side
		var r: Vector2 = p - side
		verts.append(Vector3(l.x * FT, height_at(l.x * FT, l.y * FT) + lift, l.y * FT))
		verts.append(Vector3(r.x * FT, height_at(r.x * FT, r.y * FT) + lift, r.y * FT))
	for i in pos_list.size() - 1:
		var a := i * 2
		idx.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	if verts.size() < 4:
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	var nrm := PackedVector3Array()
	nrm.resize(verts.size())
	nrm.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = nrm
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _tmat(mat_id, true))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	(parent if parent != null else self).add_child(mi)

# ------------------------------------------------------------------ roads (sketch pixels)
const PAVED := "city_asphalt"
const GRAVEL := "gravel_path"
const DIRT := "dirt_track"

func _build_roads() -> void:
	var roads := Node3D.new()
	roads.name = "Roads"
	add_child(roads)
	# outer ring track (dirt)
	var ring: Array = []
	var rr := 327.0 * S
	for i in 97:
		var t := TAU * float(i) / 96.0
		ring.append(Vector2(rr * cos(t), rr * sin(t)))
	_ribbon(ring, 16.0, DIRT, 0.04, roads)
	# gravel roads outside the walls
	_ribbon(_fp([Vector2(300, 313), Vector2(250, 360), Vector2(240, 450), Vector2(240, 555)]), 22.0, GRAVEL, 0.05, roads)     # mine road
	_ribbon(_fp([Vector2(300, 313), Vector2(230, 330), Vector2(168, 352)]), 22.0, GRAVEL, 0.05, roads)                          # west gate road
	_ribbon(_fp([Vector2(756, 352), Vector2(835, 352), Vector2(870, 350)]), 16.0, DIRT, 0.05, roads)                             # east road
	_ribbon(_fp([Vector2(535, 572), Vector2(528, 640), Vector2(520, 690)]), 22.0, GRAVEL, 0.05, roads)                          # south road
	# city streets from the V10 plan (centrelines in feet): sidewalks first, then the roadway over them
	for rd in ROADS:
		if String(rd[2]) == "street":
			_ground.capsule(rd[1], float(rd[0]) + 12.0, _Ground.SIDEWALK, true)
	for rd in ROADS:
		var wd: float = float(rd[0])
		var line: Array = rd[1]
		var kind: String = rd[2]
		var mid := PAVED if kind == "street" else ("sidewalk" if kind == "walk" else GRAVEL)
		_ribbon(line, wd, mid, 0.07 if kind == "street" else 0.06, roads)
	# central square (painted)
	var sp := _f(583.0, 311.0)
	_ground.disc(sp, 32.0, _Ground.CONCRETE)
	_build_yards(roads)
	# mine road gravel + path to the depot
	_ribbon(_fp([Vector2(240, 555), Vector2(235, 590)]), 22.0, GRAVEL, 0.05, roads)

# ------------------------------------------------------------------ city wall
func _build_city_wall() -> void:
	var holder := Node3D.new()
	holder.name = "CityWall"
	add_child(holder)
	var lines: Array = []
	lines.append([Vector2(310, 306), Vector2(310, 140), Vector2(532, 140)])
	for a in [[270.0, 357.6], [0.8, 87.2], [91.3, 189.4]]:
		var arc: Array = []
		for i in 61:
			var t := deg_to_rad(float(a[0]) + (float(a[1]) - float(a[0])) * float(i) / 60.0)
			arc.append(Vector2(CITY_C.x + CITY_A * cos(t), CITY_C.y + CITY_B * sin(t)))
		lines.append(arc)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var faces := PackedVector3Array()
	var hw := 2.5 * FT
	var hgt := 16.0 * FT
	for line in lines:
		var pts: Array = _fp(line)
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			# split long straight pieces so the wall follows the ground
			var steps := maxi(int(a.distance_to(b) / 20.0), 1)
			for s in steps:
				var p0 := a.lerp(b, float(s) / float(steps))
				var p1 := a.lerp(b, float(s + 1) / float(steps))
				_wall_piece(p0, p1, hw, hgt, verts, norms, faces)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _tmat("city_wall_stone_steel"))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	holder.add_child(mi)
	var body := StaticBody3D.new()
	body.add_to_group("no_climb")
	var cs := CollisionShape3D.new()
	var tri := ConcavePolygonShape3D.new()
	tri.set_faces(faces)
	tri.backface_collision = true
	cs.shape = tri
	body.add_child(cs)
	holder.add_child(body)
	_build_gates(holder)

func _build_gates(holder: Node3D) -> void:
	# opening edges (sketch px), the way the opening runs, and which way is outward (yaw of the sign)
	var gates := [
		["west_gate", Vector2(310, 306), Vector2(310, 320), -PI * 0.5],
		["east_gate", Vector2(757, 346), Vector2(757, 358), PI * 0.5],
		["south_gate", Vector2(527, 569), Vector2(543, 569), 0.0],
	]
	for g in gates:
		var pa := _f((g[1] as Vector2).x, (g[1] as Vector2).y)
		var pb := _f((g[2] as Vector2).x, (g[2] as Vector2).y)
		var yaw: float = g[3]
		var span := pa.distance_to(pb)
		var mid := (pa + pb) * 0.5
		var base := local_ground(mid)
		var along := (pb - pa).normalized()
		var ang := atan2(along.x, along.y)
		for pt in [pa, pb]:
			var q: Vector2 = pt
			var lg := local_ground(q)
			_box(holder, lg + Vector3(0.0, 4.2, 0.0), Vector3(2.6, 8.4, 2.6), "city_wall_stone_steel", ang, 0.9)
			_solid(holder, lg + Vector3(0.0, 4.2, 0.0), Vector3(2.6, 8.4, 2.6), ang)
		# steel lintel high enough for the Patrol's quad and any rider; no collision under it
		var top := base.y + 5.6
		_box(holder, Vector3(base.x, top, base.z), Vector3(0.8, 0.9, span * FT), "painted_dark_steel", PI * 0.5 if absf(sin(yaw)) < 0.5 else 0.0)
		var out := Vector3(sin(yaw), 0.0, cos(yaw))
		_sign(holder, String(g[0]), Vector3(base.x, top, base.z) + out * 0.5, 3.4, yaw)

func _wall_piece(a: Vector2, b: Vector2, hw: float, hgt: float, verts: PackedVector3Array, norms: PackedVector3Array, faces: PackedVector3Array) -> void:
	var d := (b - a)
	if d.length() < 0.01:
		return
	var n2 := Vector2(-d.y, d.x).normalized() * (hw / FT)
	var corners := [a + n2, b + n2, b - n2, a - n2]
	var low := PackedFloat32Array()
	for c in corners:
		var cv: Vector2 = c
		low.append(height_at(cv.x * FT, cv.y * FT) - 0.4)
	var top := (low[0] + low[1] + low[2] + low[3]) * 0.25 + hgt + 0.4
	var bot_pts: Array = []
	var top_pts: Array = []
	for i in 4:
		var cv: Vector2 = corners[i]
		bot_pts.append(Vector3(cv.x * FT, low[i], cv.y * FT))
		top_pts.append(Vector3(cv.x * FT, top, cv.y * FT))
	var quads: Array = [[top_pts[0], top_pts[1], top_pts[2], top_pts[3]]]
	for i in 4:
		var j := (i + 1) % 4
		quads.append([bot_pts[i], bot_pts[j], top_pts[j], top_pts[i]])
	var centre := Vector3(0.0, 0.0, 0.0)
	for p in bot_pts:
		centre += (p as Vector3) / 4.0
	centre.y = (low[0] + top) * 0.5
	for q in quads:
		var p0: Vector3 = q[0]
		var p1: Vector3 = q[1]
		var p2: Vector3 = q[2]
		var p3: Vector3 = q[3]
		var qc := (p0 + p1 + p2 + p3) * 0.25
		var nrm := (p1 - p0).cross(p3 - p0).normalized()
		if nrm.dot(qc - centre) < 0.0:
			var t1 := p1
			p1 = p3
			p3 = t1
			nrm = -nrm
		for tri in [[p0, p1, p2], [p0, p2, p3]]:
			for pt in tri:
				verts.append(pt as Vector3)
				norms.append(nrm)
				faces.append(pt as Vector3)

# ------------------------------------------------------------------ buildings
# facing: which side the door is on: "N" (-z), "S" (+z), "E" (+x), "W" (-x)
func _building(label: String, x0: float, y0: float, x1: float, y1: float, stories: int, wall: String, roof: String, facing: String, sign_id := "", roof_kind := "flat parapet") -> Node3D:
	stories = clampi(stories, 1, 2)
	var a := _f(x0, y0)
	var b := _f(x1, y1)
	var c := (a + b) * 0.5
	var w := absf(b.x - a.x)
	var d := absf(b.y - a.y)
	var holder := Node3D.new()
	holder.name = label.replace("\n", " ")
	holder.position = local_ground(c)
	add_child(holder)
	var hgt := float(stories) * STORY * FT
	var sz := Vector3(w * FT, hgt, d * FT)
	_box(holder, Vector3(0.0, hgt * 0.5 - 0.2, 0.0), sz + Vector3(0.0, 0.4, 0.0), wall)
	_solid(holder, Vector3(0.0, hgt * 0.5, 0.0), sz)
	# roof: peaks sit above the top floor and never count as a story
	if roof_kind == "gable" or roof_kind == "hip":
		var ridge_x := sz.x >= sz.z
		var span: float = sz.z if ridge_x else sz.x
		var run: float = sz.x if ridge_x else sz.z
		var pm := PrismMesh.new()
		pm.size = Vector3(span + 0.7, minf(span * 0.3, 2.6), run + 0.7)
		pm.material = _tmat(roof)
		var pmi := MeshInstance3D.new()
		pmi.mesh = pm
		pmi.position = Vector3(0.0, hgt + pm.size.y * 0.5 - 0.02, 0.0)
		pmi.rotation.y = PI * 0.5 if ridge_x else 0.0
		holder.add_child(pmi)
		_box(holder, Vector3(0.0, hgt + 0.05, 0.0), Vector3(sz.x + 0.5, 0.2, sz.z + 0.5), roof)
	elif roof_kind == "shed":
		var slab := _box(holder, Vector3(0.0, hgt + 0.35, 0.0), Vector3(sz.x + 0.6, 0.22, sz.z + 0.6), roof)
		slab.rotation.x = -0.09
		_box(holder, Vector3(0.0, hgt + 0.1, 0.0), Vector3(sz.x + 0.4, 0.2, sz.z + 0.4), roof)
	else:
		_box(holder, Vector3(0.0, hgt + 0.12, 0.0), Vector3(sz.x + 0.5, 0.25, sz.z + 0.5), roof)
		_box(holder, Vector3(0.0, hgt + 0.45, sz.z * 0.5 + 0.1), Vector3(sz.x + 0.5, 0.45, 0.18), roof)
		_box(holder, Vector3(0.0, hgt + 0.45, -sz.z * 0.5 - 0.1), Vector3(sz.x + 0.5, 0.45, 0.18), roof)
	# footing band
	_box(holder, Vector3(0.0, 0.2, 0.0), sz + Vector3(0.25, 0.4, 0.25), "painted_dark_steel")
	var face_len: float = sz.x if (facing == "N" or facing == "S") else sz.z
	var yaw := 0.0
	var depth: float = sz.z if (facing == "N" or facing == "S") else sz.x
	match facing:
		"S": yaw = 0.0
		"N": yaw = PI
		"E": yaw = PI * 0.5
		"W": yaw = -PI * 0.5
	var front := Node3D.new()
	front.rotation.y = yaw
	holder.add_child(front)
	var fz := depth * 0.5 + 0.03
	_box(front, Vector3(0.0, 1.1, fz), Vector3(1.4, 2.2, 0.12), "timber_planks")
	_box(front, Vector3(0.0, 2.35, fz), Vector3(1.8, 0.2, 0.16), "painted_dark_steel")
	var n_win := maxi(int(face_len / 3.2), 1)
	for st in stories:
		for i in n_win:
			var wx := (float(i) + 0.5) / float(n_win) * face_len - face_len * 0.5
			if st == 0 and absf(wx) < 1.6:
				continue
			var wy := float(st) * STORY * FT + 1.7
			_box(front, Vector3(wx, wy, fz), Vector3(1.1, 1.0, 0.1), "glass_smoke_blue")
			_box(front, Vector3(wx, wy - 0.55, fz + 0.04), Vector3(1.3, 0.1, 0.16), "painted_dark_steel")
	if sign_id != "":
		var sw := clampf(face_len * 0.6, 2.4, 5.0)
		_sign(front, sign_id, Vector3(0.0, 3.0 if stories == 1 else 3.3, fz + 0.14), sw)
	return holder

# Same, from a V10 plan row: minimum corner (x, z), width along X, depth along Z, all in feet.
func _building_ft(label: String, x: float, z: float, w: float, d: float, stories: int, wall: String, roof: String, facing: String, sign_id := "", roof_kind := "flat parapet") -> Node3D:
	return _building(label, x / S + CX, z / S + CY, (x + w) / S + CX, (z + d) / S + CY, stories, wall, roof, facing, sign_id, roof_kind)
func _house(kind: String, p_ft: Vector2, yaw: float) -> void:
	var node := ModelUtil.spawn("bld_house_" + kind)
	if node == null:
		return
	var g := local_ground(p_ft)
	node.position = g
	node.rotation.y = yaw
	add_child(node)
	_solid(self, g + Vector3(0.0, 1.8, 0.0), Vector3(12.0 if kind != "b" else 11.6, 3.6, 8.8), yaw)
func _facing_yaw(f: String) -> float:
	match f:
		"N": return PI
		"E": return PI * 0.5
		"W": return -PI * 0.5
	return 0.0

func _build_city() -> void:
	var cs := "roof_charcoal_standing_seam"
	var bz := "roof_bronze_corrugated"
	# named destinations and the new scenery buildings: V3 building designs (walls with real openings, roofs, details)
	for aid in ARCH_POS:
		if aid in ["11", "13", "14"]:
			continue          # built with the station, farm and cemetery
		var ap: Vector2 = ARCH_POS[aid]
		_Arch.build(self, String(aid), ap.x, ap.y)
	# the 18 existing houses (existing models, original look)
	var kinds := ["a", "b", "c"]
	var i := 0
	for h in HOUSES:
		var hx: float = float(h[0]) + float(h[2]) * 0.5
		var hz: float = float(h[1]) + float(h[3]) * 0.5
		_house(kinds[i % 3], Vector2(hx, hz), _facing_yaw(String(h[4])))
		i += 1

# Parcel yards from the V10 plan: gravel parking and loading areas, grass parks and gardens.
func _build_yards(parent: Node3D) -> void:
	for yd in YARDS:
		var nm: String = yd[0]
		var kind: String = yd[5]
		if kind == "reserved" or kind == "pad" or nm == "Quad display":
			continue
		var x0: float = float(yd[1])
		var z0: float = float(yd[2])
		var w: float = float(yd[3])
		var d: float = float(yd[4])
		# parks stay lawn (the city's base ground); the working yards are painted
		var layer := _Ground.GRAVEL
		if nm in ["Clinic parking", "Diner parking", "Repair apron"]:
			layer = _Ground.ASPHALT
		elif nm == "Office courtyard":
			layer = _Ground.SIDEWALK
		if kind != "park":
			_ground.rect(x0, z0, w, d, layer)
		if nm == "Community park":
			var pc := Vector2(x0 + w * 0.5, z0 + d * 0.5)
			var pg := local_ground(pc)
			_ribbon([Vector2(x0 + 8.0, z0 + 8.0), Vector2(x0 + w - 8.0, z0 + 8.0), Vector2(x0 + w - 8.0, z0 + d - 8.0), Vector2(x0 + 8.0, z0 + d - 8.0), Vector2(x0 + 8.0, z0 + 8.0)], 6.0, "gravel_path", 0.07, parent)
			for q in [Vector2(-24, -20), Vector2(24, -20), Vector2(-24, 20), Vector2(24, 20)]:
				var tp := local_ground(pc + (q as Vector2))
				_cyl(parent, tp + Vector3(0.0, 1.0, 0.0), 0.14, 2.0, "timber_planks")
				var crown := _cyl(parent, tp + Vector3(0.0, 2.9, 0.0), 1.6, 1.8, Color(0.33, 0.45, 0.25))
				crown.scale = Vector3(1.0, 1.0, 1.0)
			# pavilion
			for cx in [-1.8, 1.8]:
				for cz in [-1.8, 1.8]:
					_box(parent, pg + Vector3(cx, 1.4, cz), Vector3(0.14, 2.8, 0.14), "timber_planks")
			_box(parent, pg + Vector3(0.0, 2.9, 0.0), Vector3(4.4, 0.2, 4.4), "roof_bronze_corrugated")
			_box(parent, pg + Vector3(0.0, 0.1, 0.0), Vector3(4.0, 0.2, 4.0), "wall_precast_blocks")

# ------------------------------------------------------------------ ship and shuttle station
func _build_station() -> void:
	var a := _f(543.0, 503.0)
	var b := _f(628.0, 537.0)
	var c := (a + b) * 0.5
	var pad := Node3D.new()
	pad.name = "ShipAndShuttleStation"
	pad.position = local_ground(c)
	add_child(pad)
	var w := absf(b.x - a.x) * FT
	var d := absf(b.y - a.y) * FT
	_ground.rect(a.x, a.y, b.x - a.x, b.y - a.y, _Ground.CONCRETE)      # the pad is painted ground, level with the street
	# landing pad markings: the Patrol parks in the west half, the shuttle stops in the east half
	var decal := _tex("res://assets/textures/orrery/orrery_landing_pad_markings_v1.webp")
	if decal != null:
		var dm := MeshInstance3D.new()
		var qd := QuadMesh.new()
		qd.size = Vector2(minf(w * 0.5, d) * 0.9, minf(w * 0.5, d) * 0.9)
		var dmat := StandardMaterial3D.new()
		dmat.albedo_texture = decal
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		dmat.roughness = 1.0
		qd.material = dmat
		dm.mesh = qd
		dm.rotation.x = -PI * 0.5
		dm.position = Vector3(-w * 0.25, 0.04, 0.0)
		pad.add_child(dm)
	_post_sign(pad, "ship_shuttle_station", "SHIP & SHUTTLE STATION", Vector3(0.0, 0.0, -d * 0.5 + 0.6), 5.2, 0.0)
	# terminal office on the north edge of the pad (2 stories max)
	_Arch.build(self, "11", 445.0, 735.0)
	# shuttle stop shelter
	var sh := Node3D.new()
	sh.position = Vector3(w * 0.38, 0.0, d * 0.22)
	pad.add_child(sh)
	for sx in [-1.6, 1.6]:
		_box(sh, Vector3(sx, 1.4, 0.0), Vector3(0.14, 2.8, 0.14), "painted_dark_steel")
	_box(sh, Vector3(0.0, 2.9, 0.0), Vector3(3.8, 0.14, 1.6), "canvas_sand")
	_box(sh, Vector3(0.0, 0.5, -0.5), Vector3(3.0, 0.1, 0.45), "timber_planks")
	_sign(sh, "shuttle_stop", Vector3(0.0, 3.35, 0.82), 2.6)

func ship_spot_ft() -> Vector2:
	var a := _f(543.0, 503.0)
	var b := _f(628.0, 537.0)
	var c := (a + b) * 0.5
	return Vector2(c.x - absf(b.x - a.x) * 0.25, c.y)

# ------------------------------------------------------------------ farm, quad store, cemetery
func _build_farm() -> void:
	var a := _f(338.0, 205.0)
	var b := _f(424.0, 278.0)
	var farm := Node3D.new()
	farm.name = "Farm"
	add_child(farm)
	_rng.seed = 7
	_ground.rect(a.x + 8.0, a.y + 8.0, b.x - a.x - 16.0, b.y - a.y - 16.0, _Ground.TILLED)
	# fence around the plot (posts and rails from the existing fence pieces would come with the stylize pass)
	var corners := [Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(a.x, b.y), Vector2(a.x, a.y)]
	for i in 4:
		var p: Vector2 = corners[i]
		var q: Vector2 = corners[i + 1]
		var steps := int(p.distance_to(q) / 12.0)
		for s in steps:
			var pt := p.lerp(q, float(s) / float(steps))
			_box(farm, local_ground(pt) + Vector3(0.0, 0.5, 0.0), Vector3(0.1, 1.0, 0.1), "timber_planks")
	_post_sign(farm, "farm", "FARM", local_ground(Vector2((a.x + b.x) * 0.5, b.y + 6.0)), 3.6, 0.0)
	# irrigation pump at the east edge
	var pp := _f(430.0, 246.0)
	_box(farm, local_ground(pp) + Vector3(0.0, 0.7, 0.0), Vector3(1.2, 1.4, 1.2), "painted_dark_steel")
	_sign(farm, "pump", local_ground(pp) + Vector3(0.0, 1.9, 0.0), 1.3, 0.0)
	# farm store: where the quad is parked. The quad is for sale here (buying it comes in the next stage).
	var store: Node3D = _Arch.build(self, "13", -650.0, -385.0)
	var qp := Vector2(-525.0, -361.0)
	_ground.rect(qp.x - 45.0, qp.y - 24.0, 90.0, 48.0, _Ground.CONCRETE)
	var holder := Node3D.new()
	holder.name = "QuadForSale"
	holder.position = local_ground(qp)
	holder.rotation.y = PI * 0.5
	add_child(holder)
	var quad := ModelUtil.spawn("tw_quad_bike")
	if quad != null:
		holder.add_child(quad)
	_post_sign(self, "quad_for_sale", "QUAD FOR SALE", local_ground(qp + Vector2(0.0, 30.0)), 3.0, 0.0)
	if GameState.test_play:           # the buying step is not built: the real game shows the quad and its sign only
		quad_spot = Interactable.new()
		quad_spot.prompt = "Look at the quad"
		quad_spot.one_shot = false
		quad_spot.position = Vector3(0.0, 1.0, 0.0)
		quad_spot.on_interact = Callable(self, "_look_quad")
		holder.add_child(quad_spot)

# A painted sign on two steel posts (so it never floats). Falls back to a Test World text label if the sign picture is missing.
func _post_sign(parent: Node3D, id: String, text: String, base: Vector3, width_m: float, yaw: float) -> void:
	var holder := Node3D.new()
	holder.position = base
	holder.rotation.y = yaw
	parent.add_child(holder)
	var h := 2.2 + width_m * 0.25
	for sx in [-width_m * 0.45, width_m * 0.45]:
		_box(holder, Vector3(sx, h * 0.5, 0.0), Vector3(0.12, h, 0.12), "painted_dark_steel")
	if ResourceLoader.exists("res://assets/textures/orrery/signs/orrery_%s_sign_v1.webp" % id):
		_sign(holder, id, Vector3(0.0, h - width_m * 0.125, 0.09), width_m, 0.0)
	else:
		_label(holder, text, Vector3(0.0, h - 0.3, 0.09), 1.0, 0.0)

func _look_quad(_p: Player) -> void:
	if main != null and main.get("hud") != null:
		main.hud.toast("A quad for sale. Buying it is not built yet.", 4.0)

func _gravestone(parent: Node3D, g: Vector3, style: int, yaw: float) -> void:
	match style:
		0:   # rounded upright
			_box(parent, g + Vector3(0.0, 0.4, 0.0), Vector3(0.55, 0.8, 0.14), "gravestone_limestone", yaw)
			var cap := _cyl(parent, g + Vector3(0.0, 0.8, 0.0), 0.275, 0.14, "gravestone_limestone")
			cap.rotation = Vector3(PI * 0.5, yaw, 0.0)
		1:   # rectangular upright
			_box(parent, g + Vector3(0.0, 0.5, 0.0), Vector3(0.5, 1.0, 0.16), "gravestone_limestone", yaw)
		_:   # low angled plaque
			var pl := _box(parent, g + Vector3(0.0, 0.2, 0.0), Vector3(0.6, 0.12, 0.45), "gravestone_limestone", yaw)
			pl.rotation.x = -0.35
			_box(parent, g + Vector3(0.0, 0.07, 0.0), Vector3(0.7, 0.14, 0.55), "wall_precast_blocks", yaw)

func _build_cemetery() -> void:
	var a := _f(348.0, 340.0)
	var b := _f(424.0, 438.0)
	var cem := Node3D.new()
	cem.name = "Cemetery"
	add_child(cem)
	_ground.rect(a.x, a.y, b.x - a.x, b.y - a.y, _Ground.CEMETERY)
	_ribbon(_fp([Vector2(392, 341), Vector2(392, 437)]), 12.0, GRAVEL, 0.05, cem)
	_ribbon(_fp([Vector2(350, 400), Vector2(422, 400)]), 10.0, GRAVEL, 0.05, cem)
	var gx := 354.0
	while gx < 420.0:
		var gy := 348.0
		while gy < 434.0:
			if absf(gx - 392.0) > 9.0 and absf(gy - 400.0) > 8.0 and not (gx < 373.0 and gy > 389.0 and gy < 423.0):
				var p := _f(gx, gy)
				_gravestone(cem, local_ground(p), int(gx / 12.0 + gy / 14.0) % 3, _rng.randf_range(-0.12, 0.12))
			gy += 14.0
		gx += 12.0
	_Arch.build(self, "14", -625.0, 185.0)
	# low stone border so the plot reads as a cemetery
	var corners := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a]
	for i in 4:
		var p: Vector2 = corners[i]
		var q: Vector2 = corners[i + 1]
		var steps := int(p.distance_to(q) / 6.0)
		for s in steps:
			var pt := p.lerp(q, float(s) / float(steps))
			_box(cem, local_ground(pt) + Vector3(0.0, 0.2, 0.0), Vector3(0.5, 0.4, 0.5), "wall_precast_blocks")
	_sign(cem, "cemetery", local_ground(Vector2((a.x + b.x) * 0.5, a.y)) + Vector3(0.0, 2.2, 0.0), 3.0)

# ------------------------------------------------------------------ abandoned mine
func _build_mine() -> void:
	var c := _f(235.0, 590.0)
	var mine := Node3D.new()
	mine.name = "Mine"
	mine.position = local_ground(c)
	add_child(mine)
	var rr := 38.0 * S * 0.55 * FT
	_ground.disc(c, rr / FT, _Ground.DIRT)
	# rocky mound with a dark mouth
	for i in 14:
		var t := TAU * float(i) / 14.0
		var rp := Vector3(cos(t) * rr * 0.85, 0.0, sin(t) * rr * 0.85)
		var rock := ModelUtil.spawn("prop_rock_%d" % (1 + i % 6))
		if rock != null:
			rock.position = rp
			rock.rotation.y = t * 3.0
			rock.scale = Vector3.ONE * (2.2 + float(i % 3) * 0.6)
			mine.add_child(rock)
	# rock mound behind the mouth, dark opening, timber portal, two rails and a broken cart
	var mound := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rr * 0.8
	sm.height = rr * 1.6
	sm.material = _tmat("mine_rock")
	mound.mesh = sm
	mound.scale = Vector3(1.0, 0.45, 0.8)
	mound.position = Vector3(0.0, 0.2, -rr * 0.55)
	mine.add_child(mound)
	_box(mine, Vector3(0.0, 1.6, -rr * 0.5 + 1.2), Vector3(4.2, 3.2, 0.4), Color(0.04, 0.03, 0.03), 0.0, 1.0)
	for sx in [-2.3, 2.3]:
		_box(mine, Vector3(sx, 1.8, -rr * 0.5 + 1.4), Vector3(0.35, 3.6, 0.45), "timber_planks")
	_box(mine, Vector3(0.0, 3.7, -rr * 0.5 + 1.4), Vector3(5.2, 0.4, 0.5), "timber_planks")
	for rx in [-0.6, 0.6]:
		_box(mine, Vector3(rx, 0.1, -rr * 0.5 + 6.0), Vector3(0.1, 0.1, 10.0), "painted_dark_steel")
	for k in 9:
		_box(mine, Vector3(0.0, 0.06, -rr * 0.5 + 1.8 + float(k) * 1.1), Vector3(1.6, 0.08, 0.18), "timber_planks")
	var cart := _box(mine, Vector3(0.9, 0.55, -rr * 0.5 + 7.5), Vector3(1.3, 0.8, 1.9), "wall_rust_corrugated", 0.35)
	cart.rotation.z = 0.25
	if GameState.test_play:       # the new painted sign (Mine Details v1) replaces the old one at the sealed depot only
		var tm = load("res://scripts/tw_mine.gd")
		var sg = tm.art_tex("mine_details_v1", "sign_abandoned_mine_v2")
		tm.sign_quad(mine, Vector3(0.0, 4.7, -rr * 0.5 + 1.7), 3.6, sg, 0.0, false, 0.0)
		tm.sign_quad(mine, Vector3(0.0, 4.7, -rr * 0.5 + 1.1), 3.6, sg, PI, false, 0.0)
	else:
		_sign(mine, "abandoned_mine", Vector3(0.0, 4.7, -rr * 0.5 + 1.7), 3.6, 0.0)
		_sign(mine, "abandoned_mine", Vector3(0.0, 4.7, -rr * 0.5 + 1.1), 3.6, PI)
	if GameState.test_play:
		_mine_site()

# Test World only: the active mine's elevator headhouse. It has its own site beside the mine road, apart from the old sealed portal and depot
# (Building Handoff v3.1). E takes the player down to the underground vein mine (tw_mine.gd).
var mine = null
func _mine_site() -> void:
	var c := _f(252.0, 440.0)
	var site := Node3D.new()
	site.name = "MineElevatorSite"
	site.position = local_ground(c)
	add_child(site)
	_ground.disc(c, 16.0, _Ground.GRAVEL)
	_box(site, Vector3(0, 1.75, 0), Vector3(4.4, 3.5, 4.4), "wall_slate_siding")
	_box(site, Vector3(0, 3.62, 0), Vector3(4.9, 0.25, 4.9), "painted_dark_steel")
	_box(site, Vector3(-2.23, 1.2, 0), Vector3(0.06, 2.4, 1.9), Color(0.55, 0.58, 0.62), 0.0, 0.4)
	_box(site, Vector3(-2.24, 2.75, 0), Vector3(0.04, 0.16, 1.0), Color(1.0, 0.62, 0.15), 0.0, 0.5, 2.0)
	_solid(site, Vector3(0, 1.75, 0), Vector3(4.4, 3.5, 4.4), 0.0)
	_box(site, Vector3(-4.5, 1.2, 2.6), Vector3(0.15, 2.4, 0.15), "painted_dark_steel")      # sign post
	var tm2 = load("res://scripts/tw_mine.gd")
	tm2.sign_quad(site, Vector3(-4.5, 2.35, 2.6), 2.4, tm2.art_tex("mine_core_v1", "sign_mine_elevator"), -PI * 0.5, true, 0.15)
	var it := Interactable.new()
	it.prompt = "Take the elevator down"
	it.one_shot = false
	it.position = Vector3(-3.0, 1.2, 0.0)
	it.on_interact = func(_p): _mine_go()
	site.add_child(it)

func _mine_go() -> void:
	if mine == null:
		mine = load("res://scripts/tw_mine.gd").new()
		main.add_child(mine)
		mine.setup(main, self)
	mine.descend()

func _build_outside() -> void:
	var groups := {
		"North-east homesteads": [Vector2(665, 98), Vector2(702, 126), Vector2(727, 152)],
		"East homesteads": [Vector2(812, 300), Vector2(822, 402), Vector2(792, 460)],
		"South homesteads": [Vector2(585, 648), Vector2(610, 620), Vector2(440, 640)],
		"Miners row": [Vector2(292, 558), Vector2(302, 598), Vector2(190, 555), Vector2(262, 518)],
		"North-west farms": [Vector2(140, 262), Vector2(150, 302), Vector2(190, 170)],
		"Lone cabins": [Vector2(110, 382), Vector2(420, 60), Vector2(140, 480)],
	}
	var roads_out: Array = []
	var rr := 327.0
	var ring: Array = []
	for i in 97:
		var t := TAU * float(i) / 96.0
		ring.append(Vector2(CX + rr * cos(t), CY + rr * sin(t)))
	roads_out.append(ring)
	roads_out.append([Vector2(300, 313), Vector2(250, 360), Vector2(240, 450), Vector2(240, 555)])
	roads_out.append([Vector2(756, 352), Vector2(870, 350)])
	roads_out.append([Vector2(535, 572), Vector2(520, 690)])
	roads_out.append([Vector2(300, 313), Vector2(168, 352)])
	var kinds := ["a", "b", "c"]
	var n := 0
	for grp in groups:
		var is_miner := String(grp) == "Miners row"
		for p in groups[grp]:
			var pp: Vector2 = p
			var q := _nearest(roads_out, pp)
			var dir := _f(q.x, q.y) - _f(pp.x, pp.y)
			var yaw := atan2(dir.x, dir.y)
			yaw = roundf(yaw / (PI * 0.5)) * PI * 0.5
			_house(kinds[n % 3], _f(pp.x, pp.y), yaw)
			var lane: Array = [_f(pp.x, pp.y) + dir.normalized() * 30.0, _f(q.x, q.y)]
			_ribbon(lane, 8.0, GRAVEL if is_miner else DIRT, 0.04, self)
			n += 1
	# research plot (north-west, outside the wall) and sample fields (south-east)
	var rp := (_f(172.0, 198.0) + _f(218.0, 232.0)) * 0.5
	_ground.rect(rp.x - 23.0 * S, rp.y - 17.0 * S, 46.0 * S, 34.0 * S, _Ground.TILLED)
	_sign(self, "research_plot_a", local_ground(rp) + Vector3(0.0, 2.0, 0.0), 2.6)
	var sf := (_f(585.0, 560.0) + _f(695.0, 625.0)) * 0.5
	_sign(self, "sample_a1", local_ground(sf) + Vector3(0.0, 2.0, 0.0), 2.6)
	# Verdant patrol post by the east gate
	_building("Verdant patrol post", 762.0, 322.0, 778.0, 338.0, 1, "wall_verdant_sage", "roof_charcoal_standing_seam", "W", "verdant_patrol_post")
	_build_props()

func _nearest(roads: Array, p: Vector2) -> Vector2:
	var best := 1e18
	var out := p
	for pl in roads:
		var pts: Array = pl
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var ab := b - a
			var l2 := ab.length_squared()
			var t := 0.0 if l2 == 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
			var q := a + ab * t
			var d := p.distance_squared_to(q)
			if d < best:
				best = d
				out = q
	return out

# ------------------------------------------------------------------ orrery rings (decoration)
func _build_rings() -> void:
	for rc in [Vector2(-1250, -100), Vector2(-300, -1500), Vector2(800, -1300), Vector2(-500, 1500), Vector2(1350, 950)]:
		var ring := Node3D.new()
		ring.name = "OrreryRing"
		ring.position = local_ground(rc)
		add_child(ring)
		var k := 0
		for r_ft in [55.0, 38.0, 21.0]:
			var tm := TorusMesh.new()
			tm.inner_radius = r_ft * FT - 0.35
			tm.outer_radius = r_ft * FT + 0.35
			tm.rings = 48
			tm.ring_segments = 8
			tm.material = _tmat("orrery_tarnished_steel")
			var mi := MeshInstance3D.new()
			mi.mesh = tm
			mi.position = Vector3(0.0, 0.5 + float(k) * 0.15, 0.0)
			mi.scale = Vector3(1.0, 0.55, 1.0)
			ring.add_child(mi)
			k += 1
		_box(ring, Vector3(0.0, 0.6, 0.0), Vector3(1.2, 2.4, 1.2), "painted_dark_steel")

# ------------------------------------------------------------------ street props (lamps, benches, barrels, crates, stalls, trough, fountain)
func _build_props() -> void:
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	_build_streetlights(props)
	# benches around the central square and the station
	for bp in [Vector2(560, -300), Vector2(650, -300), Vector2(560, -232), Vector2(650, -232), Vector2(470, 700), Vector2(560, 730)]:
		var bg := local_ground(bp as Vector2)
		_box(props, bg + Vector3(0.0, 0.45, 0.0), Vector3(1.6, 0.08, 0.45), "timber_planks")
		_box(props, bg + Vector3(0.0, 0.8, -0.2), Vector3(1.6, 0.4, 0.07), "timber_planks")
		for lx in [-0.7, 0.7]:
			_box(props, bg + Vector3(lx, 0.22, 0.0), Vector3(0.08, 0.44, 0.4), "painted_dark_steel")
	# barrels and crates in the market loading yard
	for i in 6:
		var bg2 := local_ground(Vector2(690.0 + float(i) * 8.0, -620.0))
		if i % 2 == 0:
			_cyl(props, bg2 + Vector3(0.0, 0.45, 0.0), 0.32, 0.9, "painted_dark_steel" if i % 4 == 0 else "machinery_orange_metal")
		else:
			_box(props, bg2 + Vector3(0.0, 0.35, 0.0), Vector3(0.8, 0.7, 0.8), "timber_planks", float(i) * 0.4)
	# market stalls in the stall yard
	for sp in [Vector2(835, -480), Vector2(875, -450), Vector2(915, -480)]:
		var sg := local_ground(sp as Vector2)
		for cx in [-1.3, 1.3]:
			for cz in [-0.9, 0.9]:
				_box(props, sg + Vector3(cx, 1.2, cz), Vector3(0.1, 2.4, 0.1), "timber_planks")
		_box(props, sg + Vector3(0.0, 2.45, 0.0), Vector3(3.0, 0.1, 2.2), "canvas_sand")
		_box(props, sg + Vector3(0.0, 0.8, 0.0), Vector3(2.4, 0.12, 1.1), "timber_planks")
	# water trough beside the market
	var tg := local_ground(Vector2(660.0, -430.0))
	_box(props, tg + Vector3(0.0, 0.35, 0.0), Vector3(2.4, 0.7, 0.8), "wall_precast_blocks")
	_box(props, tg + Vector3(0.0, 0.62, 0.0), Vector3(2.1, 0.12, 0.55), "glass_smoke_blue")
	# dry civic monument in the central square
	var fg := local_ground(_f(583.0, 311.0))
	_cyl(props, fg + Vector3(0.0, 0.3, 0.0), 2.6, 0.6, "wall_precast_blocks")
	_cyl(props, fg + Vector3(0.0, 1.6, 0.0), 0.55, 2.6, "city_wall_stone_steel")
	_cyl(props, fg + Vector3(0.0, 3.1, 0.0), 0.85, 0.4, "orrery_tarnished_steel")


# ------------------------------------------------------------------ street lights (city streets only, on the sidewalk, MultiMesh)
func _footprints() -> Array:
	var out: Array = []
	for k in ARCH_POS:
		var ap: Vector2 = ARCH_POS[k]
		var bd: Dictionary = _Dat.BLD[k] if _Dat.BLD.has(k) else _Ext.BLD[k]
		out.append(Rect2(ap, Vector2(float(bd["w"]), float(bd["d"]))))
	for h in HOUSES:
		out.append(Rect2(Vector2(float(h[0]), float(h[1])), Vector2(float(h[2]), float(h[3]))))
	for y in YARDS:
		if String(y[5]) == "pad":
			out.append(Rect2(Vector2(float(y[1]), float(y[2])), Vector2(float(y[3]), float(y[4]))))
	return out

func _build_streetlights(parent: Node3D) -> void:
	var feet := _footprints()
	var cc := _f(CITY_C.x, CITY_C.y)
	var cr := Vector2(CITY_A * S, CITY_B * S)
	var spots: Array = []      # [pos ft, unit direction toward the street]
	for rd in ROADS:
		if String(rd[2]) != "street":
			continue
		var wd: float = float(rd[0])
		var pts: Array = rd[1]
		var side := 1.0
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg := a.distance_to(b)
			var dir := (b - a) / maxf(seg, 0.01)
			var nrm := Vector2(-dir.y, dir.x)
			var t := 24.0
			while t < seg - 20.0:
				var c := a + dir * t
				var lp_ft := c + nrm * side * (wd * 0.5 + 3.0)
				side = -side
				t += 75.0
				if ((lp_ft - cc) / cr).length() > 0.93:
					continue
				var ok := true
				for fr in feet:
					if (fr as Rect2).grow(3.0).has_point(lp_ft):
						ok = false
						break
				if not ok:
					continue
				for sp in spots:
					if (sp[0] as Vector2).distance_to(lp_ft) < 30.0:
						ok = false
						break
				if ok:
					spots.append([lp_ft, -nrm * (side * -1.0)])
	if spots.is_empty():
		return
	var steel := _tmat("painted_dark_steel")
	var glow := _mat(Color(0.945, 0.847, 0.627), 0.4, 1.6)
	var shade := CylinderMesh.new()
	shade.top_radius = 0.07
	shade.bottom_radius = 0.22
	shade.height = 0.16
	shade.material = steel
	var lamp := SphereMesh.new()
	lamp.radius = 0.12
	lamp.height = 0.2
	lamp.material = glow
	var parts := [[_light_pole_mesh(_tmat("painted_dark_steel", true)), Vector3.ZERO], [shade, Vector3(1.0, 3.98, 0.0)], [lamp, Vector3(1.0, 3.86, 0.0)]]
	for pr in parts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pr[0]
		mm.instance_count = spots.size()
		for i in spots.size():
			var v: Vector2 = spots[i][1]
			var g := local_ground(spots[i][0])
			var bs := Basis(Vector3.UP, atan2(-v.y, v.x))
			mm.set_instance_transform(i, Transform3D(bs, g) * Transform3D(Basis(), pr[1]))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		parent.add_child(mmi)

# One street light pole: a tapered tube (about 13 ft) that bends into a curved arm reaching about 3 ft over the road (+x).
func _light_pole_mesh(mat: Material) -> ArrayMesh:
	var path: Array = []
	var radii: Array = []
	for i in 9:
		var y := 3.4 * float(i) / 8.0
		path.append(Vector3(0.0, y, 0.0))
		radii.append(lerpf(0.075, 0.045, float(i) / 8.0))
	for i in range(1, 9):
		var a := PI - (PI * 0.5) * float(i) / 8.0
		path.append(Vector3(0.55 + 0.55 * cos(a), 3.4 + 0.55 * sin(a), 0.0))
		radii.append(0.04)
	for i in range(1, 3):
		path.append(Vector3(0.55 + 0.45 * float(i) / 2.0, 3.95, 0.0))
		radii.append(0.04)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var sides := 8
	for i in path.size():
		var p: Vector3 = path[i]
		var tan_v: Vector3 = ((path[mini(i + 1, path.size() - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var side_v := tan_v.cross(Vector3(0.0, 0.0, 1.0)).normalized()
		var z_v := Vector3(0.0, 0.0, 1.0)
		for k in sides:
			var ang := TAU * float(k) / float(sides)
			var nv := (side_v * cos(ang) + z_v * sin(ang)).normalized()
			verts.append(p + nv * float(radii[i]))
			norms.append(nv)
	for i in path.size() - 1:
		for k in sides:
			var a0 := i * sides + k
			var a1 := i * sides + (k + 1) % sides
			var b0 := (i + 1) * sides + k
			var b1 := (i + 1) * sides + (k + 1) % sides
			idx.append_array(PackedInt32Array([a0, b0, a1, a1, b0, b1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat)
	return mesh

# ------------------------------------------------------------------ crater wall (the same painted wall as Vespera) and the finished ground
func _build_wall() -> void:
	if main == null:
		return
	var tt: Node = load("res://scripts/tw_pit_terrain.gd").new()
	tt.set("pit", self)
	add_child(tt)
	_wall_terrain = tt
	var saved_c: Vector2 = CraterWall.foot_centre_m
	var saved_r: float = CraterWall.foot_r_m
	var saved_mats: Array = CraterWall._mats.duplicate()
	var wall := CraterWall.new()
	wall.name = "PitCraterWall"
	main.add_child(wall)       # world coordinates: the wall shader measures from the crater centre
	wall.build(tt as Terrain, Vector2(ORIGIN.x, ORIGIN.z) / FT, FLOOR_R - 20.0, RIM_R, 9302)
	var fresh: Array = CraterWall._mats.duplicate()
	CraterWall.foot_centre_m = saved_c          # Vespera's wall-foot blend and night glow stay as they were
	CraterWall.foot_r_m = saved_r
	CraterWall._mats = saved_mats + fresh
	var pl = main.get("_painted")
	if pl != null and pl.painted_on:
		for m in fresh:
			pl._paint_wall(m)

func _ground_tex(ids: Array) -> Texture2D:
	for id in ids:
		for ver in ["v2", "v1"]:
			var t := _tex("res://assets/textures/orrery/orrery_painted_%s_basecolor_%s.webp" % [String(id), ver])
			if t != null:
				return t
	return null

func _finish_ground() -> void:
	if _ground_mi == null or _ground == null:
		return
	var tx: Array = _ground.textures()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/orrery_ground.gdshader")
	sm.set_shader_parameter("mask_a", tx[0])
	sm.set_shader_parameter("mask_b", tx[1])
	# ChatGPT's new tiles (sidewalk_paving, lawn_wellkept) are used when they exist; otherwise the closest existing tile stands in
	var map := {
		"t_soil": ["crater_floor_soil"], "t_asph": ["city_asphalt"], "t_walk": ["sidewalk_paving", "landing_pad_concrete"],
		"t_gravel": ["gravel_path"], "t_pad": ["landing_pad_concrete"], "t_dirt": ["dirt_track"], "t_till": ["tilled_crops"],
		"t_cem": ["cemetery_grass_stone"], "t_lawn": ["lawn_wellkept", "cemetery_grass_stone"]}
	sm.set_shader_parameter("tile_a", Vector4(2.4384, 3.048, 1.8288, 1.8288))
	sm.set_shader_parameter("tile_lawn", 2.4384)
	for k in map:
		var t := _ground_tex(map[k])
		if t != null:
			sm.set_shader_parameter(k, t)
	sm.set_shader_parameter("half_m", HALF * FT)
	var cc := _f(CITY_C.x, CITY_C.y) * FT
	sm.set_shader_parameter("city_c_m", cc)
	sm.set_shader_parameter("city_r_m", Vector2(CITY_A * S, CITY_B * S) * FT)
	_ground_mi.mesh.surface_set_material(0, sm)
	_ground = null
