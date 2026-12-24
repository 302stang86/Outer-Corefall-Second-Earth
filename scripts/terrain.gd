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
	_carve_rut()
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

var pond_water_y := 0.0      # meters: the level the farm pond fills to
var _patches: Array = []     # [gx0, gz0, gx1, gz1]: steep areas whose collision is built from the exact visible triangles

func _carve_ponds() -> void:
	_dip(WorldData.DRY_POND_FT, 70.0, 1.5)
	_dig_pond()

# Farm pond: a kidney-shaped basin dug into the floor, with the water at one fixed level.
# From the shore the bed eases down to about 2.4 ft over the first 14 ft or so (wadable), then drops away to 10 ft at the middle.
# Outside the shoreline the bank is cut or built up to meet the old ground, always a little above the water.
func _pond_depth(nn: float) -> float:
	var u: float = clampf(1.0 - nn, 0.0, 1.0)
	var shallow: float = 0.75 * u / 0.09            # metres: 0.75 m (about 2.4 ft) at the foot of the ramp
	if u < 0.09:
		return shallow
	var s: float = clampf((u - 0.09) / 0.26, 0.0, 1.0)
	return lerpf(0.75, 3.05, s * s * (3.0 - 2.0 * s))

func _dig_pond() -> void:
	var sum := 0.0
	for i in 48:
		var a := TAU * float(i) / 48.0
		sum += height_at_ft(WorldData.POND_FT + Vector2.from_angle(a) * PondShape.shore_r(a) * 1.15)
	var w := sum / 48.0
	pond_water_y = w
	var top := w + 0.05
	var reach := 260.0 * FT
	var cm := WorldData.POND_FT * FT
	var g0 := int(floor((cm.x - reach) / cell + (GRID - 1) * 0.5))
	var g1 := int(ceil((cm.x + reach) / cell + (GRID - 1) * 0.5))
	var z0 := int(floor((cm.y - reach) / cell + (GRID - 1) * 0.5))
	var z1 := int(ceil((cm.y + reach) / cell + (GRID - 1) * 0.5))
	for gz in range(max(z0, 0), min(z1, GRID - 1) + 1):
		for gx in range(max(g0, 0), min(g1, GRID - 1) + 1):
			var pf := Vector2((gx - (GRID - 1) * 0.5) * cell, (gz - (GRID - 1) * 0.5) * cell) / FT
			var nn: float = PondShape.n(pf)
			var i := gz * GRID + gx
			if nn < 1.0:
				heights[i] = top - 0.05 - _pond_depth(nn)
			elif nn < 1.5:
				var t: float = clampf((nn - 1.0) / 0.5, 0.0, 1.0)
				var base: float = lerpf(top, heights[i], t * t * (3.0 - 2.0 * t))
				heights[i] = maxf(base, top + 0.12 * smoothstep(1.0, 1.12, nn) * (1.0 - t))
	# collision for the pond and its banks comes from the exact visible triangles
	var pr := 150.0 * FT
	_add_patch(cm - Vector2(pr, pr), cm + Vector2(pr, pr))

# Remember a rectangle (world metres) whose collision must match the visible mesh exactly.
func _add_patch(lo: Vector2, hi: Vector2) -> void:
	var gx0 := maxi(int(floor(lo.x / cell + (GRID - 1) * 0.5)), 1)
	var gx1 := mini(int(ceil(hi.x / cell + (GRID - 1) * 0.5)), GRID - 2)
	var gz0 := maxi(int(floor(lo.y / cell + (GRID - 1) * 0.5)), 1)
	var gz1 := mini(int(ceil(hi.y / cell + (GRID - 1) * 0.5)), GRID - 2)
	_patches.append([gx0, gz0, gx1, gz1])

# The crash slide: a gouge from the broken tree to the wrecked hull, deepening toward the hull, with a lip of thrown soil on each side.
# Returns Vector2(height change in meters, rut strength 0..1) at a world point (meters).
func rut_at(wx: float, wz: float) -> Vector2:
	var g := WorldData.WRECK_FT * FT
	var yaw: float = deg_to_rad(CrashSite.YAW)
	var dx := wx - g.x
	var dz := wz - g.y
	var lx := dx * cos(yaw) - dz * sin(yaw)
	var lz := dx * sin(yaw) + dz * cos(yaw)
	var zs: float = CrashSite.TRAIL - 12.0
	var ze := 4.0
	if lz > zs + 6.0 or lz < ze + 1.0 or absf(lx) > 14.0:
		return Vector2.ZERO
	var t: float = clamp((zs - lz) / (zs - ze), 0.0, 1.0)
	var cx := 2.4 * sin(t * 5.5) * (1.0 - t)
	var hw := lerpf(2.6, 4.4, pow(t, 0.6))
	var d := lerpf(0.12, 0.37, smoothstep(0.0, 1.0, t))      # up to about 1.2 ft deep
	var along := smoothstep(0.0, 0.12, (zs - lz) / (zs - ze)) * smoothstep(6.0, 16.0, lz)
	var s := absf(lx - cx) / hw
	var trench := -d * (1.0 - smoothstep(0.35, 1.0, s))
	var lip := 0.14 * exp(-pow((s - 1.35) / 0.32, 2.0))
	return Vector2((trench + lip) * along, (1.0 - smoothstep(0.6, 1.4, s)) * along)

func _carve_rut() -> void:
	var g := WorldData.WRECK_FT * FT
	var yaw: float = deg_to_rad(CrashSite.YAW)
	var far: Vector2 = g + Vector2(sin(yaw), cos(yaw)) * (CrashSite.TRAIL + 6.0)
	var lo := Vector2(minf(g.x, far.x), minf(g.y, far.y)) - Vector2(18.0, 18.0)
	var hi := Vector2(maxf(g.x, far.x), maxf(g.y, far.y)) + Vector2(18.0, 18.0)
	var gx0 := int(floor(lo.x / cell + (GRID - 1) * 0.5))
	var gx1 := int(ceil(hi.x / cell + (GRID - 1) * 0.5))
	var gz0 := int(floor(lo.y / cell + (GRID - 1) * 0.5))
	var gz1 := int(ceil(hi.y / cell + (GRID - 1) * 0.5))
	for gz in range(max(gz0, 0), min(gz1, GRID - 1) + 1):
		for gx in range(max(gx0, 0), min(gx1, GRID - 1) + 1):
			var r: Vector2 = rut_at((gx - (GRID - 1) * 0.5) * cell, (gz - (GRID - 1) * 0.5) * cell)
			heights[gz * GRID + gx] += r.x
	_add_patch(lo, hi)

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
	# The same two triangles per square that the ground mesh and its collision use (diagonal from the
	# east-north corner to the west-south one), so things placed on the ground sit exactly on what you see.
	if tx + tz <= 1.0:
		return h00 + (h10 - h00) * tx + (h01 - h00) * tz
	return h11 + (h01 - h11) * (1.0 - tx) + (h10 - h11) * (1.0 - tz)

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

var _edge_noise: FastNoiseLite

func _wobble(p: Vector2) -> float:
	if _edge_noise == null:
		_edge_noise = FastNoiseLite.new()
		_edge_noise.seed = 311
		_edge_noise.frequency = 0.09
	return _edge_noise.get_noise_2d(p.x, p.y) * 2.2

func _min_dist_lines(p: Vector2, lines: Array) -> float:
	var best := 1e9
	for ln in lines:
		best = min(best, _dist_to_polyline_ft(p, ln))
	return best

# How much gravel road (x) and how much worn dirt path (y) there is at a point, 0 to 1.
func path_weights(p: Vector2) -> Vector2:
	var w := _wobble(p)
	var gd := _min_dist_lines(p, WorldData.GRAVEL_ROADS_FT) + w
	var gravel: float = 1.0 - smoothstep(5.0, 7.6, gd)
	var wd: float = min(_min_dist_lines(p, WorldData.WORN_PATHS_FT), min(_dist_to_polyline_ft(p, WorldData.MAIN_ROAD_FT), _dist_to_polyline_ft(p, WorldData.RUINS_ROAD_FT))) + w * 0.7
	var worn: float = 1.0 - smoothstep(2.6, 5.4, wd)
	return Vector2(gravel, worn * (1.0 - gravel))

const MASK_PX := 2048
const MASK_HALF_FT := 1800.0

# Paints a picture of where the gravel roads (red) and worn paths (green) are, so the ground shader can
# draw them sharply at any width instead of being limited to the coarse terrain grid.
func _bake_path_mask() -> void:
	var img := Image.create(MASK_PX, MASK_PX, false, Image.FORMAT_RG8)
	var ft_per_px := MASK_HALF_FT * 2.0 / MASK_PX
	var lines: Array = []
	for ln in WorldData.GRAVEL_ROADS_FT:
		lines.append(ln)
	for ln in WorldData.WORN_PATHS_FT:
		lines.append(ln)
	lines.append(WorldData.MAIN_ROAD_FT)
	lines.append(WorldData.RUINS_ROAD_FT)
	var seen := {}
	for ln in lines:
		for i in (ln as Array).size() - 1:
			var a: Vector2 = ln[i]
			var b: Vector2 = ln[i + 1]
			var lo := Vector2(min(a.x, b.x), min(a.y, b.y)) - Vector2(11.0, 11.0)
			var hi := Vector2(max(a.x, b.x), max(a.y, b.y)) + Vector2(11.0, 11.0)
			var x0 := int(floor((lo.x + MASK_HALF_FT) / ft_per_px))
			var x1 := int(ceil((hi.x + MASK_HALF_FT) / ft_per_px))
			var y0 := int(floor((lo.y + MASK_HALF_FT) / ft_per_px))
			var y1 := int(ceil((hi.y + MASK_HALF_FT) / ft_per_px))
			for py in range(max(y0, 0), min(y1, MASK_PX - 1) + 1):
				for px in range(max(x0, 0), min(x1, MASK_PX - 1) + 1):
					var key := py * MASK_PX + px
					if seen.has(key):
						continue
					seen[key] = true
					var pw := path_weights(Vector2((px + 0.5) * ft_per_px - MASK_HALF_FT, (py + 0.5) * ft_per_px - MASK_HALF_FT))
					if pw.x > 0.0 or pw.y > 0.0:
						img.set_pixel(px, py, Color(pw.x, pw.y, 0.0))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var m := GroundLook.ground_material()
	m.set_shader_parameter("path_mask", tex)
	m.set_shader_parameter("mask_origin", Vector2(-MASK_HALF_FT, -MASK_HALF_FT) * FT)
	m.set_shader_parameter("mask_size", MASK_HALF_FT * 2.0 * FT)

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
	var road_w := 0.0
	var fd := (p - WorldData.FIELD_FT).abs()
	if fd.x < WorldData.FIELD_SIZE_FT.x * 0.5 and fd.y < WorldData.FIELD_SIZE_FT.y * 0.5:
		col = Color(0.27, 0.20, 0.14)
	var pn: float = PondShape.n(p)
	if pn < 1.0:
		col = Color(0.07, 0.065, 0.055)         # dark wet bed under the water
		road_w = 0.0
	elif pn < 1.08:
		col = Color(0.16, 0.14, 0.11)           # a thin band of wet mud right at the water line
		road_w = 0.4
	elif p.distance_to(WorldData.DRY_POND_FT) < 70.0:
		col = Color(0.25, 0.22, 0.18)
		road_w = max(road_w, 0.6)
	var rk: float = rut_at(p.x * FT, p.y * FT).y
	if rk > 0.0:
		col = col.lerp(Color(0.14, 0.11, 0.09), rk * 0.8)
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
	_bake_path_mask()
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
	# Inside each steep patch the height-map is sunk out of the way; a triangle mesh built from
	# the very same triangles as the ground you see is used there, so feet never sink into the ground.
	var cdata: PackedFloat32Array = heights.duplicate()
	var faces := PackedVector3Array()
	for pt in _patches:
		var x0: int = pt[0]
		var z0: int = pt[1]
		var x1: int = pt[2]
		var z1: int = pt[3]
		for gz in range(z0 + 1, z1):
			for gx in range(x0 + 1, x1):
				cdata[gz * GRID + gx] -= 8.0
		for gz in range(z0, z1):
			for gx in range(x0, x1):
				var a := Vector3((gx - (GRID - 1) * 0.5) * cell, heights[gz * GRID + gx], (gz - (GRID - 1) * 0.5) * cell)
				var b := Vector3((gx + 1 - (GRID - 1) * 0.5) * cell, heights[gz * GRID + gx + 1], a.z)
				var c := Vector3(a.x, heights[(gz + 1) * GRID + gx], (gz + 1 - (GRID - 1) * 0.5) * cell)
				var d := Vector3(b.x, heights[(gz + 1) * GRID + gx + 1], c.z)
				faces.append_array(PackedVector3Array([a, b, c, b, d, c]))
	shape.map_data = cdata
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3(cell, 1.0, cell)
	body.add_child(cs)
	if faces.size() > 0:
		var tri := ConcavePolygonShape3D.new()
		tri.backface_collision = true
		tri.set_faces(faces)
		var ts := CollisionShape3D.new()
		ts.shape = tri
		body.add_child(ts)
	add_child(body)


# ---- grass helpers (used by GrassField). x and z are in meters.
func grass_ok(x: float, z: float) -> bool:
	var p := Vector2(x, z) / FT
	if p.length() > WorldData.FLOOR_RADIUS_FT - 60.0:
		return false
	if PondShape.n(p) < 1.35 or p.distance_to(WorldData.DRY_POND_FT) < 75.0:
		return false
	# No grass inside or right around Shela's house and the shed.
	var hd := (p - WorldData.SHELA_HOUSE_FT).abs()
	if hd.x < 30.0 and hd.y < 34.0:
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
	var pw := path_weights(p)
	if pw.x > 0.0 or pw.y > 0.0 or _min_dist_lines(p, WorldData.GRAVEL_ROADS_FT) < 9.0 or _dist_to_polyline_ft(p, WorldData.MAIN_ROAD_FT) < 6.0:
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
