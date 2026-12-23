class_name Terrain
extends Node3D
# Builds the crater ground from a heightmap file (16-bit RAW, little-endian, square).
# Export "RAW 16-bit" from TerreSculptor and put it at res://assets/terrain/vespera_heightmap.r16.
# If the file is missing, the same bowl shape is generated in code.

const FT := 0.3048
const SIZE_FT := 4096.0
const MAX_FT := 1300.0
const GRID := 513                      # vertices per side. 513 gives about 8 ft squares.

var cell: float = SIZE_FT * FT / (GRID - 1)
var heights := PackedFloat32Array()     # meters, GRID * GRID
var source_note := ""

func build(path: String) -> void:
	_load_heights(path)
	_carve_ponds()
	_add_mesh()
	_add_collision()

func _load_heights(path: String) -> void:
	heights.resize(GRID * GRID)
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		var length := f.get_length()
		var n := int(sqrt(float(length) / 2.0))
		var buf := f.get_buffer(length)
		f.close()
		for gz in GRID:
			var sy := int(round(float(gz) / (GRID - 1) * (n - 1)))
			for gx in GRID:
				var sx := int(round(float(gx) / (GRID - 1) * (n - 1)))
				heights[gz * GRID + gx] = float(buf.decode_u16(2 * (sy * n + sx))) / 65535.0 * MAX_FT * FT
		source_note = "heightmap file %dx%d" % [n, n]
	else:
		for gz in GRID:
			for gx in GRID:
				var x := (gx - (GRID - 1) * 0.5) * cell / FT
				var z := (gz - (GRID - 1) * 0.5) * cell / FT
				var r := sqrt(x * x + z * z)
				var t: float = clamp((r - 1400.0) / 322.5, 0.0, 1.0)
				var prof := t * t * (3.0 - 2.0 * t) * 0.35 + t * 0.65
				var h := prof * 1200.0 + 3.0
				if r > 1722.5:
					h = 1203.0
				heights[gz * GRID + gx] = h * FT
		source_note = "generated bowl (no heightmap file found)"

func _carve_ponds() -> void:
	# Farm pond (water) and the dry pond bed are shallow dips in the floor.
	_dip(WorldData.POND_FT, 55.0, 2.0)
	_dip(WorldData.DRY_POND_FT, 70.0, 1.5)

func _dip(center_ft: Vector2, radius_ft: float, depth_ft: float) -> void:
	var cm := center_ft * FT
	var rm := radius_ft * FT
	var g0 := int(floor((cm.x - rm) / cell + (GRID - 1) * 0.5))
	var g1 := int(ceil((cm.x + rm) / cell + (GRID - 1) * 0.5))
	var z0 := int(floor((cm.y - rm) / cell + (GRID - 1) * 0.5))
	var z1 := int(ceil((cm.y + rm) / cell + (GRID - 1) * 0.5))
	for gz in range(max(z0, 0), min(z1, GRID - 1) + 1):
		for gx in range(max(g0, 0), min(g1, GRID - 1) + 1):
			var p := Vector2((gx - (GRID - 1) * 0.5) * cell, (gz - (GRID - 1) * 0.5) * cell)
			var d := p.distance_to(cm)
			if d < rm:
				var k := 1.0 - d / rm
				heights[gz * GRID + gx] -= depth_ft * FT * smoothstep(0.0, 0.6, k)

func height_at(x: float, z: float) -> float:
	var fx: float = clamp(x / cell + (GRID - 1) * 0.5, 0.0, GRID - 1.001)
	var fz: float = clamp(z / cell + (GRID - 1) * 0.5, 0.0, GRID - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var h00 := heights[iz * GRID + ix]
	var h10 := heights[iz * GRID + ix + 1]
	var h01 := heights[(iz + 1) * GRID + ix]
	var h11 := heights[(iz + 1) * GRID + ix + 1]
	return lerp(lerp(h00, h10, tx), lerp(h01, h11, tx), tz)

func height_at_ft(p: Vector2) -> float:
	return height_at(p.x * FT, p.y * FT)

func _dist_to_polyline_ft(p: Vector2, pts: Array) -> float:
	var best := 1e9
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var t: float = clamp((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = min(best, p.distance_to(a + ab * t))
	return best

func _color_at(gx: int, gz: int, slope: float) -> Color:
	var x_ft := (gx - (GRID - 1) * 0.5) * cell / FT
	var z_ft := (gz - (GRID - 1) * 0.5) * cell / FT
	var p := Vector2(x_ft, z_ft)
	var r := p.length()
	var soil := Color(0.33, 0.26, 0.19)
	var rock := Color(0.36, 0.34, 0.35)
	var col := soil
	if r > WorldData.FLOOR_RADIUS_FT - 40.0:
		var k: float = clamp((r - (WorldData.FLOOR_RADIUS_FT - 40.0)) / 120.0, 0.0, 1.0)
		col = soil.lerp(rock, k)
	if r > WorldData.WALL_RADIUS_FT:
		col = Color(0.42, 0.38, 0.34)
	col = col.lerp(rock, clamp((slope - 0.5) * 1.5, 0.0, 1.0))
	# Roads, field, pond
	var road: float = min(_dist_to_polyline_ft(p, WorldData.MAIN_ROAD_FT), min(_dist_to_polyline_ft(p, WorldData.SURVIVOR_ROAD_FT), _dist_to_polyline_ft(p, WorldData.RUINS_ROAD_FT)))
	var road_w := 0.0
	if road < 7.0:
		col = col.lerp(Color(0.50, 0.40, 0.28), 1.0 - road / 7.0)
		road_w = 1.0 - road / 7.0
	var fd := (p - WorldData.FIELD_FT).abs()
	if fd.x < WorldData.FIELD_SIZE_FT.x * 0.5 and fd.y < WorldData.FIELD_SIZE_FT.y * 0.5:
		col = Color(0.27, 0.20, 0.14)
	if p.distance_to(WorldData.POND_FT) < 55.0 or p.distance_to(WorldData.DRY_POND_FT) < 70.0:
		col = Color(0.25, 0.22, 0.18)
		road_w = max(road_w, 0.6)
	col.a = road_w
	return col

func _add_mesh() -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	verts.resize(GRID * GRID)
	norms.resize(GRID * GRID)
	cols.resize(GRID * GRID)
	for gz in GRID:
		for gx in GRID:
			var i := gz * GRID + gx
			var x := (gx - (GRID - 1) * 0.5) * cell
			var z := (gz - (GRID - 1) * 0.5) * cell
			verts[i] = Vector3(x, heights[i], z)
			var hl := heights[gz * GRID + max(gx - 1, 0)]
			var hr := heights[gz * GRID + min(gx + 1, GRID - 1)]
			var hu := heights[max(gz - 1, 0) * GRID + gx]
			var hd := heights[min(gz + 1, GRID - 1) * GRID + gx]
			var n := Vector3(hl - hr, 2.0 * cell, hu - hd).normalized()
			norms[i] = n
			cols[i] = _color_at(gx, gz, 1.0 - n.y)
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
	mesh.surface_set_material(0, GroundLook.ground_material())
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)

func _add_collision() -> void:
	var body := StaticBody3D.new()
	body.add_to_group("terrain")
	var shape := HeightMapShape3D.new()
	shape.map_width = GRID
	shape.map_depth = GRID
	shape.map_data = heights
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3(cell, 1.0, cell)
	body.add_child(cs)
	add_child(body)


# ---- grass helpers (used by GrassField). x and z are in meters.
func grass_ok(x: float, z: float) -> bool:
	var p := Vector2(x, z) / FT
	if p.length() > WorldData.FLOOR_RADIUS_FT - 60.0:
		return false
	if p.distance_to(WorldData.POND_FT) < 60.0 or p.distance_to(WorldData.DRY_POND_FT) < 75.0:
		return false
	# No grass inside or right around Shela's house and the shed.
	var hd := (p - WorldData.SHELA_HOUSE_FT).abs()
	if hd.x < 30.0 and hd.y < 24.0:
		return false
	var sd := (p - (WorldData.SHELA_HOUSE_FT + Vector2(70.0, 50.0))).abs()
	if sd.x < 13.0 and sd.y < 12.0:
		return false
	for hb in [[Vector2(-120, 60), 26.0, 19.0], [Vector2(0, 110), 24.0, 21.0], [Vector2(120, 65), 27.0, 20.0]]:
		var hc: Vector2 = WorldData.SURVIVORS_FT + (hb[0] as Vector2)
		var bd: Vector2 = (p - hc).abs()
		if bd.x < float(hb[1]) and bd.y < float(hb[2]):
			return false
	var shd: Vector2 = (p - Vector2(-760.0, -260.0)).abs()
	if shd.x < 30.0 and shd.y < 26.0:
		return false
	var fd := (p - WorldData.FIELD_FT).abs()
	if fd.x < WorldData.FIELD_SIZE_FT.x * 0.5 + 6.0 and fd.y < WorldData.FIELD_SIZE_FT.y * 0.5 + 6.0:
		return false
	var road: float = min(_dist_to_polyline_ft(p, WorldData.MAIN_ROAD_FT), min(_dist_to_polyline_ft(p, WorldData.SURVIVOR_ROAD_FT), _dist_to_polyline_ft(p, WorldData.RUINS_ROAD_FT)))
	if road < 9.0:
		return false
	var hx := (x / cell) + (GRID - 1) * 0.5
	var hz := (z / cell) + (GRID - 1) * 0.5
	var gx: int = clamp(int(hx), 1, GRID - 2)
	var gz: int = clamp(int(hz), 1, GRID - 2)
	var steep: float = abs(heights[gz * GRID + gx + 1] - heights[gz * GRID + gx - 1]) / (2.0 * cell)
	return steep < 0.45

var _patch_noise: FastNoiseLite

func grass_patch(x: float, z: float) -> float:
	if _patch_noise == null:
		_patch_noise = FastNoiseLite.new()
		_patch_noise.seed = 77
		_patch_noise.frequency = 0.02
	return clamp(_patch_noise.get_noise_2d(x, z) * 1.6 + 0.5, 0.0, 1.0)
