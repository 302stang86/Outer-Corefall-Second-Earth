extends Node3D
# Orrery Pit underground vein mine (Test World only). Blockout from Mitchell's mine map: tunnels, prep room, mining shack, rails and stationary carts,
# the water cavern with its protective wall, fixed industrial lights (about 12 percent flicker slowly), and the elevator loading transitions.
# The mine is its own zone, far from the Pit (like a crater): entered by fade from the surface headhouse (tw_orrery_pit.gd), left by the elevator.
#
# Map pixels -> metres: S (one constant; it sets the walking time). Data (outline rings, rails, rooms) is in tw_mine_data.gd, the walkable
# mask is assets/mine/mine_mask.png (R walkable, G water).

var _D = load("res://scripts/tw_mine_data.gd")
const FT := 0.3048
const S := 0.343                 # metres per map pixel (route from elevator to overlook is about 680 m: about 3 min 15 s at a walk of 3.5 m/s)
const H := 3.5                   # normal clear height (m)
const ROOM_H := 3.9              # prep room ceiling
const CELL := 1.5                # floor and ceiling grid (m)
const POOL_Y := -4.0             # floor of the water cavern
const WATER_Y := -2.7            # water surface
const ORIGIN := Vector3(40000.0, 0.0, 0.0)    # where the mine sits in the world (far from both craters)
const CENTER_PX := Vector2(738.5, 409.0)
const LIGHT_POOL := 8
const SEAM_COLOR := Color(0.78, 0.92, 0.18)

var main: Node
var pit: Node3D
var player: Player
var built := false
var inside := false
var busy := false
var surface_pos := Vector3.ZERO           # where the player steps out on the surface (world)
var surface_yaw := 0.0
var _mask: Image
var _w := 0
var _h := 0
var _nx := 0
var _nz := 0
var _open: PackedByteArray                # per grid vertex: 1 open
var _wat: PackedByteArray
var _drock: PackedFloat32Array            # distance (m) to rock at each grid vertex
var _dwat: PackedFloat32Array             # distance (m) to water
var _ceil: PackedFloat32Array
var _rock_mat: ShaderMaterial
var _floor_mat: ShaderMaterial
var _water_mat: ShaderMaterial
var _fixtures: Array = []                 # {pos: Vector3, flick: bool, phase: float, mat: StandardMaterial3D, key: bool}
var _pool: Array[OmniLight3D] = []
var _light_t := 0.0
var _saved_env := {}
var _fade_layer: CanvasLayer
var deposits: Array = []                  # {id, pos (mine local), state}
var _rng := RandomNumberGenerator.new()
var elevator_spot: Vector3                # mine local: in front of the elevator doors
var shela_in := false
var miners: Array = []
var fog_img: Image                        # mine map fog of war (1 cell = FOG_DIV map pixels); alpha 1 = unseen
const FOG_DIV := 4
var crate_px := Vector2.ZERO
var _fog_t := 0.0

func _pv(flat) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out

# ------------------------------------------------------------------ painted art (assets/art_v1, from ChatGPT)
static var _art_cache := {}
static func art_tex(set_name: String, file: String) -> Texture2D:
	var path := "res://assets/art_v1/%s/%s.webp" % [set_name, file]
	if _art_cache.has(path):
		return _art_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null and FileAccess.file_exists(path):           # not imported yet: read the raw file
		var img := Image.new()
		if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	_art_cache[path] = tex
	return tex

# a painted sign as a flat quad (aspect from the picture); 'both' gives it a back face too
static func sign_quad(parent: Node3D, pos: Vector3, width: float, tex: Texture2D, yaw := 0.0, both := false, glow := 0.3) -> void:
	if tex == null:
		return
	var h := width * float(tex.get_height()) / float(tex.get_width())
	for k in (2 if both else 1):
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(width, h)
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.roughness = 0.8
		m.emission_enabled = glow > 0.0
		m.emission_texture = tex
		m.emission = Color.WHITE
		m.emission_energy_multiplier = glow
		m.cull_mode = BaseMaterial3D.CULL_BACK   # one face per quad, so two-sided signs never fight over the same pixels
		qm.material = m
		mi.mesh = qm
		var fy := yaw + (PI if k == 1 else 0.0)
		mi.position = pos + Vector3(sin(fy), 0.0, cos(fy)) * 0.012
		mi.rotation.y = fy
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

func _tri_mat(tex_a: String, set_name: String, scale_m: float, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var t := art_tex(set_name, tex_a)
	if t != null:
		m.albedo_texture = t
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = Vector3.ONE / scale_m
	m.texture_repeat = true
	return m

# ------------------------------------------------------------------ coordinates
func px_to_local(p: Vector2) -> Vector3:
	return Vector3((p.x - CENTER_PX.x) * S, 0.0, (p.y - CENTER_PX.y) * S)

func local_to_px(v: Vector3) -> Vector2:
	return Vector2(v.x / S + CENTER_PX.x, v.z / S + CENTER_PX.y)

func _px_open(p: Vector2) -> bool:
	var x := int(p.x)
	var y := int(p.y)
	if x < 0 or y < 0 or x >= _w or y >= _h:
		return false
	var c := _mask.get_pixel(x, y)
	return c.r > 0.5 or c.g > 0.5

func _px_water(p: Vector2) -> bool:
	var x := int(p.x)
	var y := int(p.y)
	if x < 0 or y < 0 or x >= _w or y >= _h:
		return false
	return _mask.get_pixel(x, y).g > 0.5

func _px_walk(p: Vector2) -> bool:
	var x := int(p.x)
	var y := int(p.y)
	if x < 0 or y < 0 or x >= _w or y >= _h:
		return false
	return _mask.get_pixel(x, y).r > 0.5

func _in_rect(p: Vector2, r: Rect2, pad := 0.0) -> bool:
	return r.grow(pad).has_point(p)

# ------------------------------------------------------------------ build
func setup(m: Node, p: Node3D) -> void:
	main = m
	pit = p
	player = m.get("player")

func build() -> void:
	if built:
		return
	name = "UndergroundMine"
	position = ORIGIN
	_rng.seed = 20261231
	_load_mask()
	_grid()
	_materials()
	_build_walls()
	_build_floor_and_ceiling()
	_build_water()
	_build_rooms()
	_build_rails()
	_build_lights()
	_place_deposits()
	_build_miners()
	_build_crate()
	_init_fog()
	built = true
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED

func _load_mask() -> void:
	var bytes := FileAccess.get_file_as_bytes("res://assets/mine/mine_mask.png")
	_mask = Image.new()
	_mask.load_png_from_buffer(bytes)
	_w = _mask.get_width()
	_h = _mask.get_height()

func _grid() -> void:
	_nx = int(ceil(_w * S / CELL)) + 1
	_nz = int(ceil(_h * S / CELL)) + 1
	_open = PackedByteArray()
	_open.resize(_nx * _nz)
	_wat = PackedByteArray()
	_wat.resize(_nx * _nz)
	for j in _nz:
		for i in _nx:
			var px := Vector2(i * CELL / S, j * CELL / S)
			var k := j * _nx + i
			_open[k] = 1 if _px_open(px) else 0
			_wat[k] = 1 if _px_water(px) else 0
	_drock = _chamfer(_open, true)
	_dwat = _chamfer(_wat, false)
	_ceil = PackedFloat32Array()
	_ceil.resize(_nx * _nz)
	for j in _nz:
		for i in _nx:
			var k := j * _nx + i
			var px := Vector2(i * CELL / S, j * CELL / S)
			var h := H + clampf((_drock[k] - 2.5) * 0.5, 0.0, 4.0) + 6.0 * clampf(1.0 - _dwat[k] / 12.0, 0.0, 1.0)
			if _in_rect(px, _D.ELEVATOR_RECT, 3.0):
				h = ROOM_H
			_ceil[k] = h

# distance in metres from each vertex to the nearest vertex whose flag is 0 (for_open true: distance to rock) or 1 (for_open false: distance to water)
func _chamfer(flag: PackedByteArray, to_zero: bool) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(_nx * _nz)
	var big := 9999.0
	for k in d.size():
		var hit := (flag[k] == 0) if to_zero else (flag[k] == 1)
		d[k] = 0.0 if hit else big
	var dg := 1.4142
	for j in _nz:
		for i in _nx:
			var k := j * _nx + i
			var v: float = d[k]
			if i > 0:
				v = minf(v, d[k - 1] + 1.0)
			if j > 0:
				v = minf(v, d[k - _nx] + 1.0)
				if i > 0:
					v = minf(v, d[k - _nx - 1] + dg)
				if i < _nx - 1:
					v = minf(v, d[k - _nx + 1] + dg)
			d[k] = v
	for j in range(_nz - 1, -1, -1):
		for i in range(_nx - 1, -1, -1):
			var k := j * _nx + i
			var v: float = d[k]
			if i < _nx - 1:
				v = minf(v, d[k + 1] + 1.0)
			if j < _nz - 1:
				v = minf(v, d[k + _nx] + 1.0)
				if i < _nx - 1:
					v = minf(v, d[k + _nx + 1] + dg)
				if i > 0:
					v = minf(v, d[k + _nx - 1] + dg)
			d[k] = v
	for k in d.size():
		d[k] = minf(d[k], 60.0) * CELL
	return d

func ceil_at(x: float, z: float) -> float:
	var gx := clampf(x / CELL, 0.0, float(_nx - 1) - 0.001)
	var gz := clampf(z / CELL, 0.0, float(_nz - 1) - 0.001)
	var i := int(gx)
	var j := int(gz)
	var fx := gx - i
	var fz := gz - j
	var a: float = _ceil[j * _nx + i]
	var b: float = _ceil[j * _nx + i + 1]
	var c: float = _ceil[(j + 1) * _nx + i]
	var e: float = _ceil[(j + 1) * _nx + i + 1]
	return lerpf(lerpf(a, b, fx), lerpf(c, e, fx), fz)

# grid vertex (i, j) -> local metres. The grid starts at the map corner; everything is shifted so the map centre is the local origin.
func _gv(i: int, j: int) -> Vector3:
	return Vector3(i * CELL - CENTER_PX.x * S, 0.0, j * CELL - CENTER_PX.y * S)

func _materials() -> void:
	_rock_mat = ShaderMaterial.new()
	_rock_mat.shader = _rock_shader()
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = _floor_shader()
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = _water_shader()
	var dep := PackedVector4Array()
	dep.resize(5)
	_rock_mat.set_shader_parameter("deposits", dep)
	var core := "mine_core_v1"
	var det := "mine_details_v1"
	for pair in [["rock_a", "mine_rock_a"], ["rock_n", "mine_rock_n"], ["rock_orm", "mine_rock_orm"], ["seam", "mine_rock_seam_mask"], ["vein_a", "mine_vein_face_a"], ["vein_b", "mine_vein_face_b_a"], ["vein_c", "mine_vein_face_c_a"], ["panel_a", "mine_panel_alu_a"], ["panel_n", "mine_panel_alu_n"], ["panel_orm", "mine_panel_alu_orm"]]:
		_rock_mat.set_shader_parameter(pair[0], art_tex(core, pair[1]))
	_rock_mat.set_shader_parameter("ceil_a", art_tex(det, "mine_ceiling_tile_a"))
	_rock_mat.set_shader_parameter("ceil_n", art_tex(det, "mine_ceiling_tile_n"))
	for pair in [["dirt_a", "mine_floor_dirt_a"], ["dirt_n", "mine_floor_dirt_n"], ["dirt_orm", "mine_floor_dirt_orm"], ["dirt_em", "mine_floor_dirt_emission_mask"]]:
		_floor_mat.set_shader_parameter(pair[0], art_tex(core, pair[1]))
	for pair in [["plate_a", "mine_floor_plate_a"], ["plate_n", "mine_floor_plate_n"], ["conc_a", "mine_concrete_a"], ["conc_n", "mine_concrete_n"]]:
		_floor_mat.set_shader_parameter(pair[0], art_tex(det, pair[1]))
	_water_mat.set_shader_parameter("wn", art_tex(det, "mine_water_n"))

func _hash(a: int) -> float:
	a = (a ^ 61) ^ (a >> 16)
	a = a + (a << 3)
	a = a ^ (a >> 4)
	a = a * 0x27d4eb2d
	a = a ^ (a >> 15)
	return float(a & 0xffff) / 65535.0

# ------------------------------------------------------------------ walls: every outline ring is pushed up into faceted rock
func _build_walls() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri_count := 0
	for ring_i in _D.RINGS.size():
		var ring: PackedVector2Array = _pv(_D.RINGS[ring_i])
		var n := ring.size()
		# subdivide long edges so the top follows the dome of the ceiling
		var pts: Array = []
		for k in n:
			var a: Vector2 = ring[k]
			var b: Vector2 = ring[(k + 1) % n]
			var segs := maxi(1, int(ceil(a.distance_to(b) * S / 4.0)))
			for s in segs:
				pts.append(a.lerp(b, float(s) / float(segs)))
		var m := pts.size()
		# outward (into the rock) direction at each point
		var outs: Array = []
		for k in m:
			var p0: Vector2 = pts[(k - 1 + m) % m]
			var p1: Vector2 = pts[(k + 1) % m]
			var t := (p1 - p0).normalized()
			var nrm := Vector2(-t.y, t.x)
			var probe: Vector2 = (pts[k] as Vector2) + nrm * 3.0
			if _px_open(probe):
				nrm = -nrm
			outs.append(nrm)
		var rows := [-4.2, 0.0, 1.3, 2.5, 0.0]      # the last entry is replaced with the ceiling height per point
		var prev_row: Array = []
		for r in 5:
			var row: Array = []
			for k in m:
				var pp: Vector2 = pts[k]
				var o: Vector2 = outs[k]
				var loc := px_to_local(pp)
				var manmade: bool = _in_rect(pp, _D.ELEVATOR_RECT, 4.0)
				var off := 0.0
				if r >= 2 and not manmade:
					off = _hash(ring_i * 100003 + k * 131 + r * 17) * 0.7 * (0.5 if r == 2 else 1.0)
				var y: float = rows[r]
				if r == 4:
					y = ceil_at(loc.x + CENTER_PX.x * S, loc.z + CENTER_PX.y * S)
					if _px_water(pp) or _near_water(pp):
						y = maxf(y, ceil_at(loc.x + CENTER_PX.x * S, loc.z + CENTER_PX.y * S))
				elif r == 3:
					y = lerpf(2.5, ceil_at(loc.x + CENTER_PX.x * S, loc.z + CENTER_PX.y * S), 0.55)
				elif r == 2:
					y = 1.3 + _hash(ring_i * 7919 + k * 31) * 0.4
				var q: Vector3 = Vector3(loc.x + o.x * off, y, loc.z + o.y * off)
				row.append([q, manmade])
			if r > 0:
				for k in m:
					var k2 := (k + 1) % m
					var a0: Array = prev_row[k]
					var a1: Array = prev_row[k2]
					var b0: Array = row[k]
					var b1: Array = row[k2]
					var man: float = 1.0 if (bool(a0[1]) and bool(a1[1])) else 0.0
					var open_dir := Vector3(-(outs[k] as Vector2).x, 0.0, -(outs[k] as Vector2).y)
					tri_count += _tri(st, a0[0], b0[0], a1[0], open_dir, man, 0.2 + 0.8 * float(r) / 4.0)
					tri_count += _tri(st, a1[0], b0[0], b1[0], open_dir, man, 0.2 + 0.8 * float(r) / 4.0)
			prev_row = row
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "RockWalls"
	mi.mesh = mesh
	mi.material_override = _rock_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_collide(mesh, "RockWallsBody")

func _near_water(p: Vector2) -> bool:
	return p.distance_to(Vector2(_D.WATER.x, _D.WATER.y)) < _D.WATER.z + 30.0

# Godot front faces are clockwise, so (b-a)x(c-a) must point away from the side that is seen
func _emit(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_normal(n)
		st.set_color(col)
		st.add_vertex(v)

# flat-shaded triangle whose normal faces 'open_dir'
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, open_dir: Vector3, man: float, shade: float) -> int:
	var n := (b - a).cross(c - a)
	if n.length() < 0.0001:
		return 0
	n = n.normalized()
	if n.dot(open_dir) < 0.0:
		n = -n
	_emit(st, a, b, c, n, Color(man, shade, 0.0, 1.0))
	return 1

func _collide(mesh: Mesh, nm: String) -> void:
	var body := StaticBody3D.new()
	body.name = nm
	var cs := CollisionShape3D.new()
	var shp := mesh.create_trimesh_shape()
	shp.backface_collision = true
	cs.shape = shp
	body.add_child(cs)
	add_child(body)

# ------------------------------------------------------------------ floor and ceiling
func _build_floor_and_ceiling() -> void:
	var fl := SurfaceTool.new()
	fl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cl := SurfaceTool.new()
	cl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parapet: Array = []
	for j in _nz - 1:
		for i in _nx - 1:
			var k := j * _nx + i
			var any_open := _open[k] + _open[k + 1] + _open[k + _nx] + _open[k + _nx + 1]
			var cpx := Vector2((i + 0.5) * CELL / S, (j + 0.5) * CELL / S)
			var cell_open := _px_open(cpx)
			if any_open == 0 and not cell_open:
				continue
			var wat := _px_water(cpx)
			var y := POOL_Y if wat else 0.0
			var p00 := _gv(i, j)
			var p10 := _gv(i + 1, j)
			var p01 := _gv(i, j + 1)
			var p11 := _gv(i + 1, j + 1)
			for p in [p00, p10, p01, p11]:
				pass
			_quad(fl, p00 + Vector3(0, y, 0), p10 + Vector3(0, y, 0), p01 + Vector3(0, y, 0), p11 + Vector3(0, y, 0), Vector3.UP, Color(1.0 if _in_rect(cpx, _D.ELEVATOR_RECT, 0.0) else 0.0, 0.0, 0.0, 1.0))
			# ceiling over the same cell: shared heights, so it never tears
			var c00 := Vector3(p00.x, ceil_at(p00.x + CENTER_PX.x * S, p00.z + CENTER_PX.y * S), p00.z)
			var c10 := Vector3(p10.x, ceil_at(p10.x + CENTER_PX.x * S, p10.z + CENTER_PX.y * S), p10.z)
			var c01 := Vector3(p01.x, ceil_at(p01.x + CENTER_PX.x * S, p01.z + CENTER_PX.y * S), p01.z)
			var c11 := Vector3(p11.x, ceil_at(p11.x + CENTER_PX.x * S, p11.z + CENTER_PX.y * S), p11.z)
			var cman: float = 1.0 if _in_rect(cpx, _D.ELEVATOR_RECT, 3.0) else 0.0
			_quad(cl, c00, c10, c01, c11, Vector3.DOWN, Color(cman, 0.3, 0.0, 1.0))
			# cliff and parapet where a walkable cell meets a water cell
			if not wat and cell_open:
				for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var npx := Vector2((i + 0.5 + dv.x) * CELL / S, (j + 0.5 + dv.y) * CELL / S)
					if _px_water(npx):
						parapet.append([Vector2i(i, j), dv])
						_cliff(fl, i, j, dv)
	var fm := fl.commit()
	var fi := MeshInstance3D.new()
	fi.name = "Floor"
	fi.mesh = fm
	fi.material_override = _floor_mat
	fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fi)
	_collide(fm, "FloorBody")
	var cm := cl.commit()
	var ci := MeshInstance3D.new()
	ci.name = "Ceiling"
	ci.mesh = cm
	ci.material_override = _rock_mat
	ci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ci)
	_collide(cm, "CeilingBody")
	_build_parapet(parapet)
	_build_overlook_sign()

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3, col: Color) -> void:
	# a b / c d laid out on the grid (a top-left, b top-right, c bottom-left, d bottom-right)
	_emit(st, a, b, c, nrm, col)
	_emit(st, b, d, c, nrm, col)

func _cliff(st: SurfaceTool, i: int, j: int, dv: Vector2i) -> void:
	var p00 := _gv(i, j)
	var p10 := _gv(i + 1, j)
	var p01 := _gv(i, j + 1)
	var p11 := _gv(i + 1, j + 1)
	var a: Vector3
	var b: Vector3
	var n: Vector3
	if dv == Vector2i(1, 0):
		a = p10
		b = p11
		n = Vector3(1, 0, 0)
	elif dv == Vector2i(-1, 0):
		a = p00
		b = p01
		n = Vector3(-1, 0, 0)
	elif dv == Vector2i(0, 1):
		a = p01
		b = p11
		n = Vector3(0, 0, 1)
	else:
		a = p00
		b = p10
		n = Vector3(0, 0, -1)
	var col := Color(0, 0.5, 0, 1)
	var a_lo := a + Vector3(0, POOL_Y, 0)
	var b_lo := b + Vector3(0, POOL_Y, 0)
	_emit(st, a, b, a_lo, n, col)
	_emit(st, b, b_lo, a_lo, n, col)
	_emit(st, a, b, a_lo, -n, col)
	_emit(st, b, b_lo, a_lo, -n, col)

# the precast parapet (about 3.3 ft) with a metal cap and collision, along every edge where the path meets the drop
func _build_overlook_sign() -> void:
	var lp := px_to_local(Vector2(1196.0, 598.0))
	_b(self, lp + Vector3(0, 0.9, 0), Vector3(0.12, 1.8, 0.12), _mat(Color(0.14, 0.15, 0.17), 0.6, 0.6))
	sign_quad(self, lp + Vector3(0, 1.55, 0), 1.6, art_tex("mine_details_v1", "sign_overlook"), 0.0, true)

func _build_parapet(edges: Array) -> void:
	var concrete := _tri_mat("mine_concrete_a", "mine_details_v1", 2.0, 0.95)
	var cap := _tri_mat("mine_parapet_cap_a", "mine_details_v1", 1.5, 0.5, 0.5)
	var body := StaticBody3D.new()
	body.name = "ParapetBody"
	add_child(body)
	for e in edges:
		var cell: Vector2i = e[0]
		var dv: Vector2i = e[1]
		var c := _gv(cell.x, cell.y) + Vector3(CELL * 0.5, 0.0, CELL * 0.5) + Vector3(dv.x, 0.0, dv.y) * (CELL * 0.5 - 0.2)
		var size := Vector3(0.4, 1.0, CELL) if dv.x != 0 else Vector3(CELL, 1.0, 0.4)
		var bm := BoxMesh.new()
		bm.size = size
		bm.material = concrete
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.position = c + Vector3(0, 0.5, 0)
		add_child(mi)
		var bm2 := BoxMesh.new()
		bm2.size = size + Vector3(0.1, 0.0, 0.1)
		bm2.size.y = 0.08
		bm2.material = cap
		var mi2 := MeshInstance3D.new()
		mi2.mesh = bm2
		mi2.position = c + Vector3(0, 1.04, 0)
		add_child(mi2)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(size.x + 0.2, 2.4, size.z + 0.2)
		cs.shape = bs
		cs.position = c + Vector3(0, 1.2, 0)
		body.add_child(cs)

# ------------------------------------------------------------------ water
func _build_water() -> void:
	var w: Vector3 = _D.WATER
	var c := px_to_local(Vector2(w.x, w.y))
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	var pm := PlaneMesh.new()
	pm.size = Vector2(w.z * S * 2.4, w.z * S * 2.4)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	mi.mesh = pm
	mi.material_override = _water_mat
	mi.position = Vector3(c.x, WATER_Y, c.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ------------------------------------------------------------------ rooms
func _mat(col: Color, rough := 0.7, metal := 0.0, emis := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emis
	return m

func _b(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, solid := false, yaw := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _build_rooms() -> void:
	var alu := _mat(Color(0.62, 0.65, 0.68), 0.45, 0.5)
	var alu_dark := _mat(Color(0.32, 0.34, 0.37), 0.5, 0.4)
	var concrete := _mat(Color(0.42, 0.42, 0.43), 0.95)
	var steel := _mat(Color(0.12, 0.13, 0.15), 0.55, 0.6)
	var amber := _mat(Color(1.0, 0.62, 0.15), 0.4, 0.0, 2.2)
	var led := _mat(Color(0.85, 0.95, 1.0), 0.4, 0.0, 2.6)
	var wood := _mat(Color(0.36, 0.26, 0.16), 0.85)
	var yellow := _mat(Color(0.85, 0.66, 0.10), 0.7)
	var red := _mat(Color(0.55, 0.12, 0.10), 0.7)
	var r: Rect2 = _D.ELEVATOR_RECT
	var tl := px_to_local(r.position)
	var br := px_to_local(r.end)
	var rc := (tl + br) * 0.5
	# ---- prep room: elevator doors on the west wall, lockers on the north wall, tools and bench south
	var west_x := tl.x + 0.3
	var doorz := rc.z
	_b(self, Vector3(west_x + 0.1, 1.5, doorz), Vector3(0.25, 3.0, 5.2), alu_dark, true)          # elevator frame
	_b(self, Vector3(west_x + 0.28, 1.4, doorz - 1.1), Vector3(0.1, 2.7, 1.9), alu)               # left door
	_b(self, Vector3(west_x + 0.28, 1.4, doorz + 1.1), Vector3(0.1, 2.7, 1.9), alu)               # right door
	_b(self, Vector3(west_x + 0.3, 3.15, doorz), Vector3(0.12, 0.3, 1.2), amber)                  # level indicator
	_b(self, Vector3(west_x + 0.35, 1.3, doorz + 3.1), Vector3(0.12, 0.5, 0.35), steel)           # call panel
	_b(self, Vector3(west_x + 0.42, 1.38, doorz + 3.1), Vector3(0.06, 0.08, 0.08), amber)
	elevator_spot = Vector3(west_x + 2.2, 0.0, doorz)
	var det := "mine_details_v1"
	sign_quad(self, Vector3(west_x + 0.42, 2.55, doorz - 3.2), 1.3, art_tex(det, "sign_level_1"), PI * 0.5)
	sign_quad(self, Vector3(tl.x + 8.0, 2.85, tl.z + 0.34), 2.4, art_tex(det, "sign_prep_room"), 0.0)
	var up := Interactable.new()
	up.prompt = "Ride the elevator up"
	up.one_shot = false
	up.position = Vector3(west_x + 0.8, 1.3, doorz)
	up.on_interact = func(_p): ascend()
	add_child(up)
	# lockers and racks along the north wall
	var nz := tl.z + 0.9
	for i in 6:
		var lx := tl.x + 5.0 + i * 0.95
		_b(self, Vector3(lx, 1.1, nz), Vector3(0.85, 2.2, 0.6), alu_dark if i % 2 == 0 else alu, true)
		_b(self, Vector3(lx + 0.33, 1.2, nz + 0.31), Vector3(0.05, 0.4, 0.04), steel)
	for i in 5:       # hanging helmets and lamps
		var hx := tl.x + 11.5 + i * 0.6
		_b(self, Vector3(hx, 1.7, nz - 0.05), Vector3(0.34, 0.2, 0.34), yellow)
		_b(self, Vector3(hx, 1.95, nz + 0.12), Vector3(0.08, 0.08, 0.08), led)
	_b(self, Vector3(tl.x + 13.6, 1.1, nz + 0.1), Vector3(0.9, 2.2, 0.5), red, true)               # first-aid cabinet
	# tool rack with pickaxes, bars and shovels on the east half of the north wall
	_b(self, Vector3(tl.x + 16.3, 1.6, nz - 0.1), Vector3(3.2, 0.12, 0.08), steel)
	for i in 7:
		var tx := tl.x + 14.9 + i * 0.45
		_b(self, Vector3(tx, 1.05, nz - 0.05), Vector3(0.05, 1.5, 0.05), wood)
		_b(self, Vector3(tx, 1.85, nz - 0.05), Vector3(0.3, 0.06, 0.06), steel)
	# workbench, charging station, crates on the south side
	var sz := br.z - 1.0
	_b(self, Vector3(rc.x - 2.0, 0.5, sz), Vector3(3.2, 1.0, 0.9), wood, true)
	_b(self, Vector3(rc.x - 2.0, 1.02, sz), Vector3(3.3, 0.06, 1.0), steel)
	_b(self, Vector3(rc.x + 2.5, 0.9, sz + 0.1), Vector3(1.2, 1.8, 0.55), alu_dark, true)          # charging station
	for i in 4:
		_b(self, Vector3(rc.x + 2.4 + i * 0.3, 1.2 + (i % 2) * 0.2, sz - 0.18), Vector3(0.18, 0.1, 0.05), led)
	for i in 3:
		_b(self, Vector3(rc.x + 5.5 + i * 1.1, 0.45, sz - 0.2), Vector3(0.9, 0.9, 0.9), wood, true)
	_b(self, Vector3(rc.x, 1.1, rc.z), Vector3(2.6, 0.8, 1.1), alu_dark, true)                  # central table
	# room overhead LED strips sit in the fixtures list
	# ---- mining shack
	var sr: Rect2 = _D.SHACK_RECT
	var sc := px_to_local(sr.get_center())
	var sw := 5.5
	var sd := 7.3
	var yaw_door := 0.0
	var hh := 2.8
	var floor_mat := _mat(Color(0.22, 0.23, 0.25), 0.8)
	_b(self, Vector3(sc.x, 0.04, sc.z), Vector3(sw, 0.08, sd), floor_mat)
	# walls (door in the east wall)
	_b(self, Vector3(sc.x, hh * 0.5, sc.z - sd * 0.5), Vector3(sw, hh, 0.15), alu, true)
	_b(self, Vector3(sc.x, hh * 0.5, sc.z + sd * 0.5), Vector3(sw, hh, 0.15), alu, true)
	_b(self, Vector3(sc.x - sw * 0.5, hh * 0.5, sc.z), Vector3(0.15, hh, sd), alu, true)
	_b(self, Vector3(sc.x + sw * 0.5, hh * 0.5, sc.z - sd * 0.5 + 1.6), Vector3(0.15, hh, 3.2), alu, true)
	_b(self, Vector3(sc.x + sw * 0.5, hh * 0.5, sc.z + sd * 0.5 - 1.6), Vector3(0.15, hh, 3.2), alu, true)
	_b(self, Vector3(sc.x + sw * 0.5, hh - 0.35, sc.z), Vector3(0.15, 0.7, 1.4), alu, true)
	_b(self, Vector3(sc.x, hh + 0.08, sc.z), Vector3(sw + 0.3, 0.16, sd + 0.3), alu_dark, true)      # roof
	for k in 4:
		_b(self, Vector3(sc.x + sw * 0.5 + 0.02, 0.9, sc.z - sd * 0.5 + 0.0 + k * 2.4), Vector3(0.05, 1.9, 0.1), steel)
	_b(self, Vector3(sc.x + sw * 0.5 + 0.12, hh - 0.5, sc.z), Vector3(0.05, 0.14, 0.14), amber)
	# inside: shift desk, repair bench, storage, control panel, samples
	_b(self, Vector3(sc.x - 1.6, 0.45, sc.z - 2.2), Vector3(1.5, 0.9, 0.8), wood, true)
	_b(self, Vector3(sc.x - 1.6, 0.93, sc.z - 2.2), Vector3(1.6, 0.06, 0.9), steel)
	_b(self, Vector3(sc.x - 2.4, 0.5, sc.z + 1.2), Vector3(0.6, 1.0, 2.6), alu_dark, true)        # repair bench along the west wall
	_b(self, Vector3(sc.x - 2.2, 1.55, sc.z + 2.8), Vector3(0.4, 1.2, 1.2), alu_dark, true)       # parts storage
	_b(self, Vector3(sc.x, 1.0, sc.z + 3.5), Vector3(2.4, 2.0, 0.4), steel, true)                  # mine control panel
	for k in 6:
		_b(self, Vector3(sc.x - 0.9 + k * 0.35, 1.5 + (k % 2) * 0.25, sc.z + 3.28), Vector3(0.24, 0.12, 0.04), led if k % 3 else amber)
	for k in 3:       # ore samples on the desk
		_b(self, Vector3(sc.x - 1.2 + k * 0.3, 1.05, sc.z - 2.2), Vector3(0.14, 0.12, 0.14), _mat(SEAM_COLOR, 0.5, 0.0, 1.4))
	_fixture(Vector3(sc.x, hh - 0.2, sc.z), false, true)
	sign_quad(self, Vector3(sc.x + sw * 0.5 + 0.1, hh - 0.35, sc.z), 1.3, art_tex("mine_details_v1", "sign_shack"), PI * 0.5)
	# shack seat at the door for the miner
	_miner_spots = [Vector3(sc.x - 0.6, 0.0, sc.z - 0.6), Vector3(tl.x + 6.5, 0.0, rc.z + 3.5)]

var _miner_spots: Array = []

func _build_miners() -> void:
	var names := ["Brann Teller", "Odette Marsh"]
	var files := ["tobias", "hollis"]
	var lines := [
		"Brann: Rails are live up the main run. Mind the carts, they don't stop for anyone.",
		"Odette: Gear's on the racks. Sign out a lamp if you're heading past the second bend.",
	]
	for i in 2:
		var m: Node3D = ModelUtil.spawn(String(files[i]))
		if m == null:
			continue
		m.position = _miner_spots[i]
		m.rotation.y = PI * 0.5 if i == 0 else 0.0
		add_child(m)
		ModelUtil.play(m, "Idle")
		var it := Interactable.new()
		it.prompt = "Talk to %s" % String(names[i])
		it.one_shot = false
		it.position = _miner_spots[i] + Vector3(0, 1.3, 0)
		var line: String = lines[i]
		it.on_interact = func(_p): main.call("_say", line, 6.0)
		add_child(it)
		miners.append(m)

# ------------------------------------------------------------------ rails and carts
func _build_rails() -> void:
	var rail_mat := _mat(Color(0.14, 0.15, 0.17), 0.5, 0.7)
	var sleeper_mat := _tri_mat("mine_rail_a", "mine_details_v1", 1.6, 0.9)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := BoxMesh.new()
	sm.size = Vector3(1.7, 0.1, 0.22)
	mm.mesh = sm
	var xf: Array = []
	for path in _D.RAILS:
		var pts: PackedVector2Array = _pv(path)
		# rails are traced from the end away from the junction; densify and lay sleepers every 0.8 m
		var acc := 0.0
		for k in pts.size() - 1:
			var a := px_to_local(pts[k])
			var b := px_to_local(pts[k + 1])
			var seg := b - a
			var len := seg.length()
			if len < 0.01:
				continue
			var dir := seg / len
			var side := Vector3(-dir.z, 0.0, dir.x)
			var yaw := atan2(dir.x, dir.z)
			for g in [-0.45, 0.45]:
				var rm := BoxMesh.new()
				rm.size = Vector3(0.09, 0.12, len)
				var mi := MeshInstance3D.new()
				mi.mesh = rm
				mi.material_override = rail_mat
				mi.position = (a + b) * 0.5 + side * g + Vector3(0, 0.1, 0)
				mi.rotation.y = yaw
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mi)
			var t := acc
			while t < len:
				var pos := a + dir * t + Vector3(0, 0.05, 0)
				xf.append(Transform3D(Basis(Vector3.UP, yaw), pos))
				t += 0.8
			acc = t - len
		# bump stop at the free end
		var endp := px_to_local(pts[0])
		_b(self, endp + Vector3(0, 0.3, 0), Vector3(1.2, 0.5, 0.2), _mat(Color(0.6, 0.5, 0.1), 0.7))
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = sleeper_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# stationary carts: one at each route end and one on the west spur
	var cart_pts: Array = []
	for path in _D.RAILS:
		var pts2: PackedVector2Array = _pv(path)
		cart_pts.append([pts2[0], pts2[1]])
	var placed := 0
	for cp in cart_pts:
		var a2 := px_to_local(cp[0])
		var b2 := px_to_local(cp[1])
		var dir2 := (b2 - a2).normalized()
		if placed >= 4:
			break
		_cart(a2 + dir2 * 3.5, atan2(dir2.x, dir2.z))
		placed += 1

func _cart(pos: Vector3, yaw: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	add_child(holder)
	var frame := _mat(Color(0.2, 0.22, 0.25), 0.6, 0.6)
	var bin := _mat(Color(0.45, 0.32, 0.22), 0.85, 0.3)
	var ore := _mat(SEAM_COLOR * 0.6, 0.6, 0.0, 0.5)
	_b(holder, Vector3(0, 0.45, 0), Vector3(1.4, 0.12, 2.2), frame)
	_b(holder, Vector3(0, 0.95, 0), Vector3(1.5, 0.9, 2.0), bin)
	_b(holder, Vector3(0, 1.42, 0), Vector3(1.6, 0.08, 2.1), frame)
	_b(holder, Vector3(0, 1.35, 0), Vector3(1.2, 0.08, 1.7), ore)
	for sx in [-0.45, 0.45]:
		for sz in [-0.7, 0.7]:
			var cm := CylinderMesh.new()
			cm.top_radius = 0.22
			cm.bottom_radius = 0.22
			cm.height = 0.12
			var mi := MeshInstance3D.new()
			mi.mesh = cm
			mi.material_override = frame
			mi.position = Vector3(sx, 0.24, sz)
			mi.rotation.z = PI * 0.5
			holder.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.5, 1.4, 2.1)
	cs.shape = bs
	sb.position = Vector3(0, 0.7, 0)
	sb.add_child(cs)
	holder.add_child(sb)

# ------------------------------------------------------------------ lights
func _fixture(pos: Vector3, flick: bool, key: bool, big := false) -> void:
	var mat := _mat(Color(0.85, 0.93, 1.0), 0.4, 0.0, 2.4)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.6, 0.12, 0.6) if big else Vector3(1.4, 0.08, 0.22)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var housing := _mat(Color(0.16, 0.17, 0.19), 0.6, 0.5)
	var hb := _b(self, pos + Vector3(0, 0.07, 0), Vector3(2.8, 0.14, 0.8) if big else Vector3(1.5, 0.08, 0.3), housing)
	_fixtures.append({"pos": pos, "flick": flick, "phase": _rng.randf() * 100.0, "mat": mat, "key": key, "on": false, "big": big})

func _build_lights() -> void:
	# fixtures on a loose grid over open ground: prep room, shack (added above), then the tunnels about every 15 m
	var pts: Array = []
	var taken: Array = []
	var step := 15.0
	var gz := 0.0
	while gz < _h * S:
		var gx := 0.0
		while gx < _w * S:
			var jitter := Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-3.0, 3.0))
			var px := Vector2((gx + jitter.x) / S, (gz + jitter.y) / S)
			if _px_walk(px):
				var k := int(clampf(px.y * S / CELL, 0.0, _nz - 1.0)) * _nx + int(clampf(px.x * S / CELL, 0.0, _nx - 1.0))
				if _drock[k] > 1.6:
					var lp := px_to_local(px)
					var ok := true
					for q in taken:
						if (q as Vector3).distance_to(lp) < 11.0:
							ok = false
							break
					if ok:
						taken.append(lp)
						pts.append([lp, px])
			gx += step
		gz += step
	for e in pts:
		var lp: Vector3 = e[0]
		var px: Vector2 = e[1]
		var y := ceil_at(lp.x + CENTER_PX.x * S, lp.z + CENTER_PX.y * S) - 0.4
		var in_room: bool = _in_rect(px, _D.ELEVATOR_RECT, 2.0)
		var near_water: bool = px.distance_to(Vector2(_D.WATER.x, _D.WATER.y)) < _D.WATER.z + 45.0
		_fixture(Vector3(lp.x, y, lp.z), false, in_room or near_water)
	# prep room gets its own row of strips
	var r: Rect2 = _D.ELEVATOR_RECT
	var rc := px_to_local(r.get_center())
	for dx in [-5.0, 0.0, 5.0]:
		_fixture(Vector3(rc.x + dx, ROOM_H - 0.2, rc.z), false, true)
	# the water cavern: large floodlights high in the dome so the whole lake and its far walls can be seen
	var wc := Vector2(_D.WATER.x, _D.WATER.y)
	for off in [Vector2(0, 0), Vector2(-42, -6), Vector2(42, 10), Vector2(0, -46), Vector2(0, 50), Vector2(-28, 34), Vector2(30, -34)]:
		var wp := wc + (off as Vector2)
		var wl := px_to_local(wp)
		_fixture(Vector3(wl.x, ceil_at(wl.x + CENTER_PX.x * S, wl.z + CENTER_PX.y * S) - 0.5, wl.z), false, true, true)
	# about 12 percent of the tunnel fixtures flicker slowly (never the room, the overlook or the elevator)
	var candidates: Array = []
	for i in _fixtures.size():
		if not bool(_fixtures[i]["key"]):
			candidates.append(i)
	candidates.shuffle()
	var nflick := int(round(_fixtures.size() * 0.12))
	for i in mini(nflick, candidates.size()):
		_fixtures[candidates[i]]["flick"] = true
	for i in LIGHT_POOL:
		var l := OmniLight3D.new()
		l.omni_range = 18.0
		l.light_color = Color(0.86, 0.93, 1.0)
		l.light_energy = 0.0
		l.shadow_enabled = i == 0
		l.visible = false
		add_child(l)
		_pool.append(l)

func _flicker(f: Dictionary, t: float) -> float:
	if not bool(f["flick"]):
		return 1.0
	var p: float = f["phase"]
	return clampf(0.62 + 0.3 * sin(t * 0.8 + p) * sin(t * 1.9 + p * 1.7) + 0.12 * sin(t * 0.37 + p * 0.5), 0.25, 1.0)

func _process(delta: float) -> void:
	if not inside or player == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	for f in _fixtures:
		(f["mat"] as StandardMaterial3D).emission_energy_multiplier = 2.4 * _flicker(f, t)
	_fog_t -= delta
	if _fog_t <= 0.0:
		_fog_t = 0.3
		reveal_disc(player_px(), 40.0)
	_light_t -= delta
	if _light_t <= 0.0:
		_light_t = 0.25
		var pp := player.global_position - global_position
		var near: Array = []
		for i in _fixtures.size():
			var d := ((_fixtures[i]["pos"] as Vector3) - pp).length()
			var big: bool = bool(_fixtures[i].get("big", false))
			if d < (70.0 if big else 26.0):
				near.append([d - (30.0 if big else 0.0), i])
		near.sort_custom(func(a, b): return a[0] < b[0])
		for k in LIGHT_POOL:
			var l := _pool[k]
			if k < near.size():
				l.visible = true
				l.position = (_fixtures[near[k][1]]["pos"] as Vector3) - Vector3(0, 0.3, 0)
				l.omni_range = 42.0 if bool(_fixtures[near[k][1]].get("big", false)) else 18.0
				l.set_meta("fx", near[k][1])
			else:
				l.visible = false
				l.set_meta("fx", -1)
	for l in _pool:
		var fx := int(l.get_meta("fx", -1))
		if l.visible and fx >= 0:
			l.light_energy = (6.0 if bool(_fixtures[fx].get("big", false)) else 3.2) * _flicker(_fixtures[fx], t)
	# the camera stays under the rock above the player
	var lp := player.global_position - global_position
	player.ceiling_y = global_position.y + ceil_at(lp.x + CENTER_PX.x * S, lp.z + CENTER_PX.y * S) - 0.25

# ------------------------------------------------------------------ quad parts crate and map fog
func _build_crate() -> void:
	# a supply crate of quad parts in the east production chamber: nearest open floor with clearance to the chosen spot
	var want := Vector2(860.0, 395.0)
	var best := want
	var bd := 1e9
	for dy in range(-60, 61, 6):
		for dx in range(-60, 61, 6):
			var q := want + Vector2(dx, dy)
			if not _px_walk(q):
				continue
			var k := int(clampf(q.y * S / CELL, 0.0, _nz - 1.0)) * _nx + int(clampf(q.x * S / CELL, 0.0, _nx - 1.0))
			if _drock[k] < 3.0:
				continue
			var d := q.distance_to(want)
			if d < bd:
				bd = d
				best = q
	crate_px = best
	var lp := px_to_local(best)
	var wood := _mat(Color(0.36, 0.27, 0.17), 0.85)
	var steel := _mat(Color(0.14, 0.15, 0.17), 0.55, 0.6)
	var yellow := _mat(Color(0.85, 0.66, 0.10), 0.7)
	_b(self, lp + Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 0.9), wood, true)
	_b(self, lp + Vector3(0, 0.93, 0), Vector3(1.4, 0.06, 1.0), steel)
	_b(self, lp + Vector3(0, 0.45, 0.46), Vector3(1.3, 0.16, 0.02), yellow)
	var it := Interactable.new()
	it.prompt = "Search the parts crate"
	it.one_shot = true
	it.position = lp + Vector3(0, 0.9, 0)
	it.on_interact = func(_p):
		GameState.set_flag("quad_parts_found", true)
		main.call("_say", "Quad parts: a drive coupling, a fuel pump and a set of hoses, stenciled for the farm quad. Hurley's quad can be fixed with these.", 7.0)
	add_child(it)

func _init_fog() -> void:
	fog_img = Image.create(int(ceil(_w / float(FOG_DIV))), int(ceil(_h / float(FOG_DIV))), false, Image.FORMAT_RGBA8)
	fog_img.fill(Color(0, 0, 0, 1))
	var r: Rect2 = _D.ELEVATOR_RECT
	reveal_rect(r.grow(10.0))

func reveal_rect(r: Rect2) -> void:
	for y in range(int(r.position.y / FOG_DIV), int(r.end.y / FOG_DIV) + 1):
		for x in range(int(r.position.x / FOG_DIV), int(r.end.x / FOG_DIV) + 1):
			if x >= 0 and y >= 0 and x < fog_img.get_width() and y < fog_img.get_height():
				fog_img.set_pixel(x, y, Color(0, 0, 0, 0))

func reveal_disc(c: Vector2, rad: float) -> void:
	var cx := int(c.x / FOG_DIV)
	var cy := int(c.y / FOG_DIV)
	var rc := int(ceil(rad / FOG_DIV))
	for y in range(cy - rc, cy + rc + 1):
		for x in range(cx - rc, cx + rc + 1):
			if x < 0 or y < 0 or x >= fog_img.get_width() or y >= fog_img.get_height():
				continue
			if Vector2(x - cx, y - cy).length() <= rc:
				fog_img.set_pixel(x, y, Color(0, 0, 0, 0))

func seen(px: Vector2) -> bool:
	var x := int(px.x / FOG_DIV)
	var y := int(px.y / FOG_DIV)
	if x < 0 or y < 0 or x >= fog_img.get_width() or y >= fog_img.get_height():
		return false
	return fog_img.get_pixel(x, y).a < 0.5

func player_px() -> Vector2:
	return local_to_px(player.global_position - global_position)

# named places for the mine map: [name, map px]. The map only shows one once its ground has been seen.
func map_spots() -> Array:
	var out: Array = [["Elevator", px_to_px_center(_D.ELEVATOR_RECT)], ["Mining shack", px_to_px_center(_D.SHACK_RECT)], ["Water overlook", Vector2(1212.0, 592.0)], ["Parts crate", crate_px]]
	for i in deposits.size():
		var pl: Vector3 = deposits[i]["pos"]
		out.append(["E2-Bio-1203 vein %d" % (i + 1), local_to_px(pl)])
	return out

func px_to_px_center(r: Rect2) -> Vector2:
	return r.get_center()

# ------------------------------------------------------------------ deposits (3 to 5 large solid E2-Bio-1203 veins, visual only for now)
func _place_deposits() -> void:
	var spots := [
		["dep1", Vector2(108.0, 250.0)],       # west branch, north of the shack
		["dep2", Vector2(905.0, 330.0)],       # east production chamber
		["dep3", Vector2(345.0, 470.0)],       # central chamber
		["dep4", Vector2(560.0, 660.0)],       # southern workings
		["dep5", Vector2(1080.0, 500.0)],      # winding passage to the water
	]
	var arr := PackedVector4Array()
	arr.resize(5)
	for i in spots.size():
		var pos := px_to_local(spots[i][1])
		var cpx: Vector2 = spots[i][1]
		# pull the centre onto the nearest wall: sample around until rock is found
		var best := pos
		var bd := 999.0
		for a in 24:
			var ang := TAU * a / 24.0
			for rr in [3.0, 6.0, 9.0, 12.0]:
				var q: Vector2 = cpx + Vector2(cos(ang), sin(ang)) * rr / S
				if _px_open(cpx) and not _px_open(q) and rr < bd:
					bd = rr
					best = px_to_local(q)
		best.y = 1.7
		deposits.append({"id": spots[i][0], "pos": best, "state": "full"})
		arr[i] = Vector4(best.x, best.y, best.z, 7.0)
	_rock_mat.set_shader_parameter("deposits", arr)

# ------------------------------------------------------------------ entering and leaving
func _fade(a: float, secs: float, text := "") -> void:
	if _fade_layer == null:
		_fade_layer = CanvasLayer.new()
		_fade_layer.layer = 21
		var r := ColorRect.new()
		r.name = "Black"
		r.color = Color(0, 0, 0, 0)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_layer.add_child(r)
		var l := Label.new()
		l.name = "Text"
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 36)
		l.add_theme_color_override("font_color", CyberDraw.ACCENT)
		l.modulate.a = 0.0
		_fade_layer.add_child(l)
		main.add_child(_fade_layer)
	var rect := _fade_layer.get_node("Black") as ColorRect
	var lab := _fade_layer.get_node("Text") as Label
	if text != "":
		lab.text = text
	var tw := create_tween().set_parallel(true)
	tw.tween_property(rect, "color:a", a, secs)
	tw.tween_property(lab, "modulate:a", 1.0 if (a > 0.5 and text != "") else 0.0, secs)
	await tw.finished

func _shela() -> Npc:
	var c = main.get("crater")
	return c.shela if c != null else null

func descend() -> void:
	if busy or inside:
		return
	if player.riding != null:
		main.call("_say", "Leave the bike up here. It will not fit in the elevator.", 4.0)
		return
	busy = true
	player.frozen = true
	main.hud.set_prompt("")
	var rental = pit.get_node_or_null("Rental")
	if rental != null and str(rental.get("_rs")) == "riding":
		var sb = rental.get("_sb")
		if sb != null and is_instance_valid(sb) and sb.npc != null:
			sb.dismount_npc()
		rental.set("_rs", "foot")
	await _fade(1.0, 0.7, "DESCENDING")
	await get_tree().create_timer(0.3).timeout
	if not built:
		build()                    # first visit: the mine is made while the screen is black
	await get_tree().create_timer(0.5).timeout
	surface_pos = player.global_position
	surface_yaw = player.yaw
	_set_underground(true)
	var at := elevator_spot
	player.global_position = global_position + at + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	player.yaw = -PI * 0.5                       # facing east, into the room
	var sh := _shela()
	if sh != null and GameState.get_flag("shela_companion") == true:
		sh.in_talk = false
		sh.global_position = global_position + at + Vector3(0.0, 0.3, 1.8)
		sh.follow_target = player
		shela_in = true
	await _fade(0.0, 0.8)
	player.frozen = false
	busy = false

func ascend() -> void:
	if busy or not inside:
		return
	busy = true
	player.frozen = true
	main.hud.set_prompt("")
	await _fade(1.0, 0.7, "GOING UP")
	await get_tree().create_timer(0.8).timeout
	_leave_now()
	await _fade(0.0, 0.8)
	player.frozen = false
	busy = false

# also used after a defeat (the Patrol sends the player home) and when the game reloads
func _leave_now() -> void:
	_set_underground(false)
	player.global_position = surface_pos + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	player.yaw = surface_yaw
	var sh := _shela()
	if sh != null and shela_in:
		sh.global_position = surface_pos + Vector3(-2.0, 0.3, 1.5)
		sh.follow_target = player if GameState.get_flag("shela_companion") == true else null
	shela_in = false

func leave_silent() -> void:
	if inside:
		_set_underground(false)
		shela_in = false

func _set_underground(on: bool) -> void:
	inside = on
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	var env: Environment = main.get("env")
	var sun: DirectionalLight3D = main.get("sun")
	if on:
		_saved_env = {"bg": env.background_mode, "amb": env.ambient_light_source, "col": env.ambient_light_color, "fog": env.fog_enabled}
		main.set("underground", true)
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0, 0, 0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.32, 0.35, 0.42)
		env.ambient_light_energy = 0.6
		env.fog_enabled = true
		env.fog_light_color = Color(0.05, 0.06, 0.07)
		env.fog_density = 0.012
		sun.visible = false
		player.origin_m = global_position
		player.wall_r_ft = 1250.0
		player.floor_r_ft = 1250.0
		player.oxy_r_ft = 99999.0
		player.pocket_on = false
	else:
		main.set("underground", false)
		env.background_mode = _saved_env.get("bg", Environment.BG_SKY)
		env.ambient_light_source = _saved_env.get("amb", Environment.AMBIENT_SOURCE_SKY)
		env.ambient_light_color = _saved_env.get("col", Color.WHITE)
		env.fog_enabled = _saved_env.get("fog", false)
		sun.visible = true
		player.ceiling_y = INF
		player.origin_m = pit.ORIGIN
		player.wall_r_ft = pit.RIM_R
		player.floor_r_ft = pit.FLOOR_R
		player.oxy_r_ft = pit.OXY_R
		player.pocket_on = false
		for l in _pool:
			l.visible = false

# ------------------------------------------------------------------ shaders
func _noise_lib() -> String:
	return """
float h31(vec3 p){ p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3)); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn(vec3 x){
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p){ float a = 0.5; float s = 0.0; for (int i = 0; i < 4; i++){ s += a * vn(p); p *= 2.03; a *= 0.5; } return s; }
"""

func _tri_lib() -> String:
	return """
vec3 tri_w(vec3 n){ vec3 w = pow(abs(n), vec3(4.0)); return w / (w.x + w.y + w.z + 0.0001); }
vec4 tri(sampler2D t, vec3 p, vec3 w, float sc){
	p /= sc;
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}
vec4 tril(sampler2D t, vec3 p, vec3 w, float sc){
	p /= sc;
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}
vec4 tril_lod(sampler2D t, vec3 p, vec3 w, float sc, float lod){
	p /= sc;
	return textureLod(t, p.zy, lod) * w.x + textureLod(t, p.xz, lod) * w.y + textureLod(t, p.xy, lod) * w.z;
}
vec3 tri_n(sampler2D t, vec3 p, vec3 nrm, vec3 w, float sc){
	p /= sc;
	vec3 tx = texture(t, p.zy).xyz * 2.0 - 1.0;
	vec3 ty = texture(t, p.xz).xyz * 2.0 - 1.0;
	vec3 tz = texture(t, p.xy).xyz * 2.0 - 1.0;
	tx = vec3(tx.xy + nrm.zy, abs(tx.z) * nrm.x);
	ty = vec3(ty.xy + nrm.xz, abs(ty.z) * nrm.y);
	tz = vec3(tz.xy + nrm.xy, abs(tz.z) * nrm.z);
	return normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
}
"""

func _rock_shader() -> Shader:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode cull_disabled;\n" + """
uniform sampler2D rock_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D seam : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vein_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vein_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vein_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D panel_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D panel_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D panel_orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ceil_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ceil_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 deposits[5];
varying vec3 lp;
varying vec3 ln;
""" + _noise_lib() + _tri_lib() + """
void vertex(){ lp = VERTEX; ln = NORMAL; }
void fragment(){
	vec3 p = lp;
	vec3 nrm = normalize(ln);
	vec3 w = tri_w(nrm);
	float man = COLOR.r;
	float shade = COLOR.g;
	vec3 nm;
	vec3 col;
	vec3 em = vec3(0.0);
	float rough = 0.85;
	float metal = 0.0;
	float ao = 1.0;
	if (man > 0.5){
		if (nrm.y < -0.6){
			col = tri(ceil_a, p, w, 1.22).rgb;
			nm = tri_n(ceil_n, p, nrm, w, 1.22);
			rough = 0.8;
		} else {
			col = tri(panel_a, p, w, 1.22).rgb;
			nm = tri_n(panel_n, p, nrm, w, 1.22);
			vec4 o = tril(panel_orm, p, w, 1.22);
			ao = o.r; rough = o.g; metal = o.b;
		}
	} else {
		// Astrinium: smooth silver host rock. Big tiles (about 46 ft), two scales blended with a turn
		// and offset, detail softened toward the average tone, flattened normals, slow macro variation.
		vec3 p2 = vec3(p.z * 0.8 + p.x * 0.6, p.y + 13.7, p.x * 0.8 - p.z * 0.6) + vec3(31.0, 5.0, 77.0);
		vec3 d1 = tri(rock_a, p, w, 14.0).rgb;
		vec3 d2 = tri(rock_a, p2, w, 5.3).rgb;
		vec3 avg = tril_lod(rock_a, p, w, 14.0, 7.0).rgb;
		float macro = fbm(p * 0.045 + vec3(3.0, 1.0, 9.0));
		vec3 detail = mix(d1, d2, 0.3);
		col = mix(avg, detail, 0.22) * (0.5 + 0.45 * macro) * (0.75 + 0.45 * shade);
		vec3 n1 = tri_n(rock_n, p, nrm, w, 14.0);
		nm = normalize(mix(nrm, n1, 0.18));
		vec4 o = tril(rock_orm, p, w, 14.0);
		ao = mix(1.0, o.r, 0.5); rough = mix(0.55, o.g, 0.4) + (macro - 0.5) * 0.25; metal = o.b * 0.4;
		// long veins of E2-Bio-1203: contour lines of warped low-frequency noise run for many feet
		vec3 q = p * 0.05 + (vec3(fbm(p * 0.03 + 5.0), fbm(p * 0.03 + 11.0), fbm(p * 0.03 + 17.0)) - 0.5) * 1.6;
		float r1 = abs(fbm(q) - 0.5);
		float r2 = abs(fbm(q * 0.6 + 40.0) - 0.5);
		float band = max(1.0 - smoothstep(0.003, 0.012, r1), 0.7 * (1.0 - smoothstep(0.0015, 0.006, r2)));
		// large deposits: broad glowing patches with ragged edges
		float blob = smoothstep(0.72, 0.78, fbm(p * 0.07 + vec3(21.0, 3.0, 8.0)) + 0.12 * fbm(p * 0.4));
		float sm = clamp(max(band, blob), 0.0, 1.0);
		vec3 vt = mix(tri(vein_a, p, w, 6.0).rgb, tri(vein_b, p, w, 6.0).rgb, smoothstep(0.35, 0.65, fbm(p * 0.1 + 2.0)));
		col = mix(col, vt * 0.9, sm * 0.85);
		em = vt * sm * (0.55 + 0.6 * blob);
		rough = mix(rough, 0.45, sm);
		// five solid veins: faces A, B, C, A, B
		for (int i = 0; i < 5; i++){
			vec4 d = deposits[i];
			if (d.w > 0.0){
				float dd = distance(p, d.xyz) + (fbm(p * 1.3 + float(i)) - 0.5) * 3.5;
				float m = smoothstep(d.w, d.w - 1.4, dd);
				if (m > 0.0){
					vec3 v = (i == 1 || i == 4) ? tri(vein_b, p, w, 1.83).rgb : ((i == 2) ? tri(vein_c, p, w, 1.83).rgb : tri(vein_a, p, w, 1.83).rgb);
					col = mix(col, v, m);
					em += v * m * 0.85;
					rough = mix(rough, 0.45, m);
				}
			}
		}
	}
	ALBEDO = col;
	AO = ao; AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
	EMISSION = em;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nm, 0.0)).xyz);
}
"""
	return sh

func _floor_shader() -> Shader:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode cull_disabled;\n" + """
uniform sampler2D dirt_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_em : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plate_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plate_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D conc_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D conc_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 lp;
varying vec3 ln;
""" + _tri_lib() + """
void vertex(){ lp = VERTEX; ln = NORMAL; }
void fragment(){
	vec3 p = lp;
	vec3 nrm = normalize(ln);
	vec3 w = tri_w(nrm);
	float man = COLOR.r;
	float cliff = COLOR.g;
	vec3 col;
	vec3 nm;
	vec3 em = vec3(0.0);
	float rough = 0.9;
	if (cliff > 0.25){
		col = tri(conc_a, p, w, 2.44).rgb;
		nm = tri_n(conc_n, p, nrm, w, 2.44);
	} else if (man > 0.5){
		col = tri(plate_a, p, w, 1.22).rgb;
		nm = tri_n(plate_n, p, nrm, w, 1.22);
		rough = 0.6;
	} else {
		col = tri(dirt_a, p, w, 2.44).rgb;
		nm = tri_n(dirt_n, p, nrm, w, 2.44);
		rough = tril(dirt_orm, p, w, 2.44).g;
		em = vec3(0.78, 0.92, 0.18) * tril(dirt_em, p, w, 2.44).r * 1.1;
	}
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	EMISSION = em;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nm, 0.0)).xyz);
}
"""
	return sh

func _water_shader() -> Shader:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode cull_disabled, specular_schlick_ggx;\n" + """
uniform sampler2D wn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 lp;
void vertex(){ lp = VERTEX; }
void fragment(){
	float t = TIME * 0.02;
	vec2 uv = lp.xz / 6.0;
	vec3 a = texture(wn, uv + vec2(t, t * 0.6)).xyz * 2.0 - 1.0;
	vec3 b = texture(wn, uv * 1.7 - vec2(t * 0.8, t)).xyz * 2.0 - 1.0;
	vec2 xy = (a.xy + b.xy) * 0.18;
	vec3 n = normalize(vec3(xy.x, 1.0, xy.y));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0), 3.0);
	ALBEDO = vec3(0.01, 0.03, 0.02);
	ROUGHNESS = 0.05;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	EMISSION = vec3(0.35, 0.45, 0.08) * fres * 0.10 * (0.4 + (a.x * 0.5 + 0.5));
}
"""
	return sh
