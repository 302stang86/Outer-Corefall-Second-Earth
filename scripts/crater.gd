class_name Crater
extends Node3D
const _TwHouse = preload("res://scripts/tw_house.gd")
const _TwShed = preload("res://scripts/tw_shed.gd")
const _TwShop = preload("res://scripts/tw_shop.gd")
# Vespera Basin (Act 1). Only the crater the player is in is loaded. Call unload() when jumping away.
# Everything is placed from Map Vespera Basin v3 positions (feet).

const FT := 0.3048

var terrain: Terrain
var grass: GrassField
var shela: Npc
var rook: Npc
var survivors: Array = []
var wreck_items: Dictionary = {}       # key -> Interactable
var spawn_point := Vector3.ZERO
var house_center := Vector3.ZERO
var house_roof: Node3D
var shed_model: Node3D = null
var _shed_kit: Node3D = null
var house_model: Node3D
var _south_right: Node3D
var _house_kit: Node3D
var indoor_zones: Array = []   # [ground point, x0, x1, z0, z1, ceiling height]: camera stays below the ceiling inside
var shed_center := Vector3.ZERO
var bench_pos := Vector3.ZERO           # floor point in front of Hurley's workbench
var door_hinge: Node3D
var door_body: StaticBody3D
var door_note: Interactable
var door_open := false
var door2_hinge: Node3D
var door2_body: StaticBody3D
var door2_note: Interactable
var shed_route: Array = []            # Shela's walk from her house to the workbench
var shed_spots: Array = []            # where she stands or paces once she is in the shed
var wreck_center := Vector3.ZERO
var shuttle_root: Node3D = null       # the wrecked hull (CrashSite); hull_pos() converts its local points to world
var outside_glow := 0.0               # 0 by day, 1 at night: how brightly lit rooms show from outside
var _light_groups: Array = []         # {zone, lights}: room lamps that follow whether the player is inside
var examine_spots: Array = []         # {node: Interactable, text: String} set up by Landmarks; Main wires the text

const _CraterWall = preload("res://scripts/crater_wall.gd")
const _RuinPlan = preload("res://scripts/tw_ruin_plan.gd")
const _CemPlan = preload("res://scripts/tw_cemetery_plan.gd")

func build(heightmap_path: String) -> void:
	terrain = Terrain.new()
	add_child(terrain)
	terrain.build(heightmap_path)
	grass = GrassField.new()
	grass.terrain = terrain
	add_child(grass)
	_build_water()
	_build_house()
	_build_shed()
	_build_survivor_houses()
	_build_ruins()
	_build_fence()
	_build_tilled_field()
	_build_wreck()
	_build_trees()
	_build_people()
	Landmarks.build(self)
	var wall_proto := _CraterWall.new()
	wall_proto.name = "CraterWallRing"
	add_child(wall_proto)
	wall_proto.build(terrain)

func unload() -> void:
	queue_free()

func ground(p_ft: Vector2) -> Vector3:
	var m := p_ft * FT
	return Vector3(m.x, terrain.height_at(m.x, m.y), m.y)

func _mat(c: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

var _no_vis := false   # true while a detailed model covers the shape: build the collision only

func _box(pos: Vector3, size: Vector3, color: Color, solid: bool = true, rot_y: float = 0.0, rot_x: float = 0.0) -> Node3D:
	# pos is the bottom center of the box.
	var holder: Node3D
	if solid:
		holder = StaticBody3D.new()
	else:
		holder = Node3D.new()
	holder.position = pos + Vector3(0, size.y * 0.5, 0)
	holder.rotation = Vector3(rot_x, rot_y, 0)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	mi.visible = not _no_vis
	holder.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		holder.add_child(cs)
	add_child(holder)
	return holder

const WATER_SHADER := "shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform vec3 shallow_col = vec3(0.13, 0.24, 0.2);
uniform vec3 deep_col = vec3(0.015, 0.06, 0.08);
void fragment() {
	float t = TIME;
	vec2 uv = UV;
	vec3 n1 = texture(ripples, uv * 9.0 + vec2(t * 0.012, t * 0.008)).rgb;
	vec3 n2 = texture(ripples, uv * 21.0 - vec2(t * 0.015, t * 0.02)).rgb;
	NORMAL_MAP = normalize(mix(n1, n2, 0.5) * 2.0 - 1.0) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.55;
	float d = texture(depth_tex, SCREEN_UV).x;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
	vec4 wv = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	wv.xyz /= wv.w;
	float diff = max(-wv.z - (-VERTEX.z), 0.0);
	float k = clamp(diff / 1.0, 0.0, 1.0);
	vec3 col = mix(shallow_col, deep_col, k);
	float foam = (1.0 - smoothstep(0.0, 0.07, diff)) * (0.4 + 0.5 * n2.r);
	ALBEDO = col + vec3(0.8) * foam * 0.35;
	ALPHA = clamp(diff * 12.0, 0.0, 1.0) * mix(0.85, 0.97, k);
	ROUGHNESS = 0.1 + foam * 0.5;
	SPECULAR = 0.32;
	METALLIC = 0.0;
}
"
var water_y := 0.0

func _build_water() -> void:
	var c := WorldData.POND_FT
	water_y = terrain.pond_water_y
	var mi := MeshInstance3D.new()
	# A flat fan that follows the kidney-shaped shoreline (so no water spreads over low ground beyond the bank).
	var wv := PackedVector3Array()
	var wn := PackedVector3Array()
	var wuv := PackedVector2Array()
	var wi := PackedInt32Array()
	var half := 124.0 * FT
	wv.append(Vector3.ZERO)
	wn.append(Vector3.UP)
	wuv.append(Vector2(0.5, 0.5))
	var wseg := 128
	for i in wseg:
		var a := TAU * float(i) / float(wseg)
		var q: Vector2 = Vector2.from_angle(a) * (PondShape.shore_r(a) * 1.02 * FT)
		wv.append(Vector3(q.x, 0.0, q.y))
		wn.append(Vector3.UP)
		wuv.append(q / (half * 2.0) + Vector2(0.5, 0.5))
	for i in wseg:
		wi.append_array(PackedInt32Array([0, 1 + i, 1 + (i + 1) % wseg]))
	var warr := []
	warr.resize(Mesh.ARRAY_MAX)
	warr[Mesh.ARRAY_VERTEX] = wv
	warr[Mesh.ARRAY_NORMAL] = wn
	var wt := PackedFloat32Array()
	for i in wv.size():
		wt.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 1.0]))
	warr[Mesh.ARRAY_TANGENT] = wt
	warr[Mesh.ARRAY_TEX_UV] = wuv
	warr[Mesh.ARRAY_INDEX] = wi
	var wmesh := ArrayMesh.new()
	wmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, warr)
	mi.mesh = wmesh
	var sh := Shader.new()
	sh.code = WATER_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	var nt := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.02
	nt.noise = fn
	nt.as_normal_map = true
	nt.bump_strength = 6.0
	nt.seamless = true
	nt.width = 512
	nt.height = 512
	m.set_shader_parameter("ripples", nt)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(c.x * FT, water_y, c.y * FT)
	add_child(mi)
	_build_pond_edges(c)
	_build_wade_wall()

# An invisible wall where the water gets 2 ft deep: people can wade in that far, but no further.
# The fishing dock passes through a gap in it and has low invisible rails along its sides.
func _build_wade_wall() -> void:
	var cm := WorldData.POND_FT * FT
	var seg := 192
	var pts: Array = []
	for i in seg:
		var a := TAU * float(i) / float(seg)
		var dir := Vector2.from_angle(a)
		var rr: float = PondShape.shore_r(a) * 1.05 * FT
		var found := -1.0
		while rr > 0.5:
			var p := cm + dir * rr
			if water_y - terrain.height_at(p.x, p.y) >= PondShape.WADE_DEPTH:
				found = rr
				break
			rr -= 0.25
		if found < 0.0:
			found = PondShape.shore_r(a) * 0.5 * FT
		pts.append(cm + dir * found)
	var faces := PackedVector3Array()
	var lo := water_y - 4.0
	var hi := water_y + 2.4
	for i in seg:
		var a0 := TAU * float(i) / float(seg)
		var a1 := TAU * float((i + 1) % seg) / float(seg)
		var mid := wrapf(a0 + PI / float(seg), -PI, PI)
		if absf(wrapf(mid - PondShape.DOCK_ANGLE, -PI, PI)) < 0.04:
			continue
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % seg]
		var b0 := Vector3(p0.x, lo, p0.y)
		var b1 := Vector3(p1.x, lo, p1.y)
		var t0 := Vector3(p0.x, hi, p0.y)
		var t1 := Vector3(p1.x, hi, p1.y)
		faces.append_array(PackedVector3Array([b0, b1, t0, b1, t1, t0]))
	var wall := StaticBody3D.new()
	wall.add_to_group("no_climb")
	var tri := ConcavePolygonShape3D.new()
	tri.backface_collision = true
	tri.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = tri
	wall.add_child(cs)
	add_child(wall)

# Wet mud ring and floating lily pads around the farm pond.
func _build_pond_edges(c: Vector2) -> void:
	var cm := c * FT
	var rng := RandomNumberGenerator.new()
	rng.seed = 8812
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 1.3
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var seg := 96
	var rings := 8
	for i in seg:
		var a := TAU * float(i) / float(seg)
		var wob := 1.0 + 0.04 * noise.get_noise_1d(float(i) * 3.0)
		var sr: float = PondShape.shore_r(a)
		for j in rings + 1:
			var f := float(j) / float(rings)
			var r := lerpf(sr * 0.98, sr * 1.1, f) * FT * wob
			var p := cm + Vector2(cos(a), sin(a)) * r
			verts.append(Vector3(p.x, terrain.height_at(p.x, p.y) + 0.035, p.y))
			norms.append(Vector3.UP)
			var al := sin(f * PI) * 0.8 * (0.7 + 0.3 * (noise.get_noise_2d(p.x * 2.0, p.y * 2.0) * 0.5 + 0.5))
			var tone := 0.09 + 0.05 * (noise.get_noise_2d(p.x * 4.0, p.y * 4.0) * 0.5 + 0.5)
			cols.append(Color(tone * 1.2, tone, tone * 0.8, al))
	for i in seg:
		var i2 := (i + 1) % seg
		for j in rings:
			var q0 := i * (rings + 1) + j
			var q1 := i2 * (rings + 1) + j
			idx.append_array(PackedInt32Array([q0, q0 + 1, q1, q1, q0 + 1, q1 + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	# Lily pads on the open water, away from the dock side.
	for i in 9:
		var pad := ModelUtil.spawn("prop_lilypads")
		if pad == null:
			break
		var a2 := rng.randf() * TAU
		var r2: float = PondShape.shore_r(a2) * rng.randf_range(0.15, 0.7) * FT
		var s := rng.randf_range(0.8, 1.5)
		pad.scale = Vector3(s, s, s)
		pad.rotation.y = rng.randf() * TAU
		pad.position = Vector3(cm.x + cos(a2) * r2, water_y + 0.03, cm.y + sin(a2) * r2)
		add_child(pad)

const HOUSE_LIGHT_SCALE := 0.5   # Shela's house lamps were too bright indoors (Mitchell, Dec 28); raise toward 1.0 for brighter rooms

func _build_house() -> void:
	# Shela's house: 40 by 30 ft, door on the south wall, worn walls, boarded windows.
	var c := WorldData.SHELA_HOUSE_FT
	var g := ground(c)
	house_center = g
	var w := 50.0 * FT
	var d := 38.0 * FT
	var h := 3.0 + FT
	var t := 0.25
	var wall := Color(0.45, 0.38, 0.3)
	var model := ModelUtil.spawn("bld_shela_house")
	if model != null:
		ModelUtil.soften_metal(model)
		_trim_living_room(model)
		model.position = g
		add_child(model)
		_no_vis = true
	_add_indoor_zone(g, -w * 0.5, w * 0.5, -d * 0.5 - 10.0 * FT, d * 0.5, h - 0.35)
	var roof_model := ModelUtil.spawn("bld_shela_roof")
	if roof_model != null:
		ModelUtil.soften_metal(roof_model)
	if roof_model != null:
		roof_model.position = g
		add_child(roof_model)
		house_roof = roof_model
	house_model = model
	# North wall has a gap for the kitchen back door (world x 3.05 to 4.55 from the house center).
	var kd_a := 4.0
	var kd_b := 5.5
	var e := 10.0 * FT   # kitchen bump-out to the north (east half of the north wall)
	_box(g + Vector3(-w * 0.25, 0, -d * 0.5), Vector3(w * 0.5, h, t), wall)                    # north wall, west half
	_box(g + Vector3(kd_a * 0.5, 0, -d * 0.5 - e), Vector3(kd_a, h, t), wall)                  # bump-out north, left of door
	_box(g + Vector3((kd_b + w * 0.5) * 0.5, 0, -d * 0.5 - e), Vector3(w * 0.5 - kd_b, h, t), wall)   # right of door
	_box(g + Vector3(0, 0, -d * 0.5 - e * 0.5), Vector3(t, h, e), wall)                        # bump-out west
	_box(g + Vector3(-w * 0.5, 0, 0), Vector3(t, h, d), wall)                       # west
	_box(g + Vector3(w * 0.5, 0, -e * 0.5), Vector3(t, h, d + e), wall)             # east (runs the full length with the bump-out)
	var door := 1.5
	var seg := (w - door) * 0.5
	_box(g + Vector3(-(door * 0.5 + seg * 0.5), 0, d * 0.5), Vector3(seg, h, t), wall)   # south left
	_south_right = _box(g + Vector3((door * 0.5 + seg * 0.5), 0, d * 0.5), Vector3(seg, h, t), wall)    # south right
	_box(g + Vector3(0, h - 0.1, 0), Vector3(w + 0.6, 0.3, d + 0.6), Color(0.3, 0.26, 0.22))   # roof and ceiling (underside at 2.9 m, the sheets sit on top)
	_box(g + Vector3(w * 0.25, h - 0.1, -d * 0.5 - e * 0.5), Vector3(w * 0.5 + 0.3, 0.3, e + 0.1), Color(0.3, 0.26, 0.22))   # bump-out roof
	if model != null:
		# Rooms: partition walls and furniture colliders, soft lights per room.
		_no_vis = true
		for bx in HouseLayout.BOXES:
			if _is_living_room_set(bx):
				continue   # the living room table and its four chairs were removed (the kitchen has its own set)
			_box(g + Vector3(bx[0], bx[1] - bx[4] * 0.5, bx[2]), Vector3(bx[3], bx[4], bx[5]), wall, true, bx[6])
		var house_lights: Array = []
		for lt in HouseLayout.LIGHTS:
			var rl := OmniLight3D.new()
			rl.position = g + Vector3(lt[0], lt[1], lt[2])
			rl.omni_range = lt[3]
			rl.light_energy = float(lt[4]) * HOUSE_LIGHT_SCALE
			rl.light_color = Color(1.0, 0.9, 0.75)
			rl.shadow_enabled = false
			rl.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
			rl.set_meta("base_e", float(lt[4]) * HOUSE_LIGHT_SCALE)
			add_child(rl)
			house_lights.append(rl)
		_register_lights(house_lights)
		_no_vis = false
		spawn_point = g + Vector3(-4.1, 0.4, -1.3)
	else:
		_box(g + Vector3(0, 0, 0), Vector3(w - 0.5, 0.05, d - 0.5), Color(0.28, 0.2, 0.14), false)
		_box(g + Vector3(-w * 0.3, 0, -d * 0.3), Vector3(2.0, 0.5, 0.9), Color(0.5, 0.4, 0.35))
		var lamp := OmniLight3D.new()
		lamp.position = g + Vector3(0, 2.4, 0)
		lamp.omni_range = 14.0
		lamp.light_energy = 1.2
		lamp.light_color = Color(1.0, 0.8, 0.5)
		add_child(lamp)
		spawn_point = g + Vector3(-w * 0.3 + 0.0, 0.4, -d * 0.1)
	_no_vis = false
	_build_house_door(g, d, h)

# Test World only: swaps in the redesigned Shela's house shell (lounge bay, kit roof and lantern; Building Handoff v3.1). Called once.
# Test World only: the octagonal tool-pod skin round Hurley's shed (Building Handoff v3.1). Called once.
func apply_test_shed() -> void:
	if _shed_kit != null or shed_model == null:
		return
	_shed_kit = _TwShed.build(self, shed_center, shed_model)

func apply_test_house() -> void:
	if _house_kit != null or house_model == null or house_roof == null:
		return
	var g := house_center
	var door := 1.5
	var t := 0.25
	var h := 3.0 + FT
	var w := 50.0 * FT
	var d := 38.0 * FT
	var wall := Color(0.45, 0.38, 0.3)
	if _south_right != null:
		_south_right.queue_free()
	var was := _no_vis
	_no_vis = true
	_box(g + Vector3((door * 0.5 + _TwHouse.BAY_X0) * 0.5, 0, d * 0.5), Vector3(_TwHouse.BAY_X0 - door * 0.5, h, t), wall)   # south right, up to the lounge bay opening
	_box(g + Vector3((7.0 + w * 0.5) * 0.5, 0, d * 0.5), Vector3(w * 0.5 - 7.0, h, t), wall)          # and the short piece beyond it
	_no_vis = was
	_house_kit = _TwHouse.build(self, g, house_model, house_roof)

# The living room table and chairs sit east of the couch, in the south half of the house.
func _is_living_room_set(bx: Array) -> bool:
	return bx[2] > 1.9 and bx[2] < 4.3 and bx[0] > 4.0 and bx[0] < 5.8

# Hides the living room table and its four chairs in the house model. The chairs share one mesh with the kitchen chairs,
# so the triangles south of z = 0.5 are cut out of it and the kitchen chairs stay.
func _trim_living_room(model: Node3D) -> void:
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nm := String(mi.name)
		if nm.ends_with("_table2_0"):
			mi.visible = false
		elif nm.ends_with("_chair4_0") and mi.mesh is ArrayMesh:
			var src: ArrayMesh = mi.mesh
			var out := ArrayMesh.new()
			for si in src.get_surface_count():
				var arr: Array = src.surface_get_arrays(si)
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				if idx.is_empty():
					continue
				var keep := PackedInt32Array()
				var t := 0
				while t + 2 < idx.size():
					var cz: float = (verts[idx[t]].z + verts[idx[t + 1]].z + verts[idx[t + 2]].z) / 3.0
					if cz < 0.5:
						keep.append(idx[t])
						keep.append(idx[t + 1])
						keep.append(idx[t + 2])
					t += 3
				arr[Mesh.ARRAY_INDEX] = keep
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
			if out.get_surface_count() > 0:
				mi.mesh = out

func _process(delta: float) -> void:
	# Keeps the camera under the ceiling while the player is inside a building.
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var n: Node = cam
	while n != null and not (n is CharacterBody3D):
		n = n.get_parent()
	if n == null:
		return
	var pp: Vector3 = (n as Node3D).global_position
	var limit := INF
	for zn in indoor_zones:
		var c: Vector3 = zn[0]
		if pp.x > c.x + zn[1] and pp.x < c.x + zn[2] and pp.z > c.z + zn[3] and pp.z < c.z + zn[4] and absf(pp.y - c.y) < 6.0:
			limit = c.y + zn[5]
			break
	n.set("ceiling_y", limit)
	_update_room_lights((n as Node3D).global_position, delta)

# Ties a set of lamps to the indoor zone that was added last: they shine and cast shadows while the
# player is in that building, and only glow faintly through the walls at night.
func _register_lights(lights: Array) -> void:
	if indoor_zones.is_empty():
		return
	_light_groups.append({"zone": indoor_zones.back(), "lights": lights})

func _update_room_lights(pp: Vector3, delta: float) -> void:
	for grp in _light_groups:
		var zn: Array = grp["zone"]
		var c: Vector3 = zn[0]
		var inside: bool = pp.x > c.x + float(zn[1]) - 0.3 and pp.x < c.x + float(zn[2]) + 0.3 and pp.z > c.z + float(zn[3]) - 0.3 and pp.z < c.z + float(zn[4]) + 0.3 and absf(pp.y - c.y) < 6.0
		var dists: Array = []
		if inside:
			for l in grp["lights"]:
				if is_instance_valid(l):
					dists.append((l as OmniLight3D).global_position.distance_to(pp))
			dists.sort()
		var shadow_limit: float = float(dists[mini(GameSettings.room_shadows() - 1, dists.size() - 1)]) if not dists.is_empty() else -1.0
		for l in grp["lights"]:
			var rl: OmniLight3D = l
			if not is_instance_valid(rl):
				continue
			var base: float = rl.get_meta("base_e", 1.0)
			var target: float = base * (1.15 if inside else 0.45 * outside_glow)
			rl.light_energy = lerpf(rl.light_energy, target, clampf(delta * 4.0, 0.0, 1.0))
			rl.shadow_enabled = inside and rl.global_position.distance_to(pp) <= shadow_limit   # only the nearest lamps cast shadows (how many depends on graphics quality)

func _add_indoor_zone(g: Vector3, x0: float, x1: float, z0: float, z1: float, ceil_y: float) -> void:
	indoor_zones.append([g, x0, x1, z0, z1, ceil_y])

func build_model_building(model_name: String, g: Vector3, boxes: Array, lights: Array) -> Dictionary:
	# Spawns a detailed building model with its collision boxes and room lights. Returns {"model", "lights"}.
	var wall := Color(0.4, 0.36, 0.3)
	var model := ModelUtil.spawn(model_name)
	if model != null:
		ModelUtil.soften_metal(model)
		model.position = g
		add_child(model)
	var prev := _no_vis
	_no_vis = model != null
	for bx in boxes:
		_box(g + Vector3(bx[0], bx[1] - bx[4] * 0.5, bx[2]), Vector3(bx[3], bx[4], bx[5]), wall, true, bx[6])
	_no_vis = prev
	var bx0 := INF
	var bx1 := -INF
	var bz0 := INF
	var bz1 := -INF
	var top := 0.0
	for bx in boxes:
		if bx[4] > 2.0:
			bx0 = minf(bx0, bx[0] - bx[3] * 0.5)
			bx1 = maxf(bx1, bx[0] + bx[3] * 0.5)
			bz0 = minf(bz0, bx[2] - bx[5] * 0.5)
			bz1 = maxf(bz1, bx[2] + bx[5] * 0.5)
			top = maxf(top, bx[1] + bx[4] * 0.5)
	if top > 0.0:
		_add_indoor_zone(g, bx0, bx1, bz0, bz1, top - 0.35)
	var made: Array = []
	for lt in lights:
		var rl := OmniLight3D.new()
		rl.position = g + Vector3(lt[0], lt[1], lt[2])
		rl.omni_range = lt[3]
		rl.light_energy = lt[4]
		rl.light_color = Color(1.0, 0.88, 0.68)
		rl.shadow_enabled = false
		rl.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		rl.set_meta("base_e", float(lt[4]))
		add_child(rl)
		made.append(rl)
	if top > 0.0:
		_register_lights(made)
	return {"model": model, "lights": made}

func _build_shed() -> void:
	# Hurley's shed: 16 by 18 ft, steel door on the north side (east end) facing the house. Workbench on the west wall.
	var c := WorldData.SHELA_HOUSE_FT + Vector2(70.0, 50.0)
	var g := ground(c)
	shed_center = g
	var sb := build_model_building("bld_shed", g, ShedLayout.BOXES, ShedLayout.LIGHTS)
	shed_model = sb["model"]
	bench_pos = g + Vector3(-1.5, 0.0, -0.2)
	# Shela's route: out of her door, along to the shed door (north wall, x +1.49 m), then to the workbench.
	var hc := house_center
	var dxm := 1.49
	shed_route = [hc + Vector3(0, 0, 4.9), hc + Vector3(0, 0, 7.6), Vector3(g.x + dxm, hc.y, g.z - 4.5), Vector3(g.x + dxm, g.y, g.z - 3.4), Vector3(g.x + dxm, g.y, g.z - 1.6), Vector3(g.x + 0.2, g.y, g.z - 0.4), g + Vector3(-1.1, 0.0, -0.2)]
	shed_spots = [g + Vector3(-1.1, 0.0, -0.2), g + Vector3(-1.0, 0.0, 0.5)]

func _build_house_door(g: Vector3, d: float, h: float) -> void:
	var e := 10.0 * FT   # kitchen bump-out depth
	# Two steel doors, front and kitchen back door. Both stay shut until Shela and the player have talked.
	var front := _make_door(g + Vector3(-0.75, 0, d * 0.5), 0.0, h)
	door_hinge = front[0]
	door_body = front[1]
	door_note = Interactable.new()
	door_note.prompt = "Door (talk to Shela first)"
	door_note.one_shot = false
	door_note.position = g + Vector3(0, 1.0, d * 0.5 - 0.9)
	add_child(door_note)
	var back := _make_door(g + Vector3(4.75 + 0.75, 0, -d * 0.5 - e), PI, h)
	door2_hinge = back[0]
	door2_body = back[1]
	door2_note = Interactable.new()
	door2_note.prompt = "Kitchen door (talk to Shela first)"
	door2_note.one_shot = false
	door2_note.position = g + Vector3(4.75, 1.0, -d * 0.5 - e + 0.9)
	add_child(door2_note)

func _make_door(hinge_pos: Vector3, yaw: float, h: float) -> Array:
	var width := 1.5
	var hinge := Node3D.new()
	hinge.position = hinge_pos
	hinge.rotation.y = yaw
	add_child(hinge)
	var body := StaticBody3D.new()
	body.position = Vector3(width * 0.5, h * 0.5, 0)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, h, 0.12)
	mi.mesh = bm
	mi.material_override = _mat(Color(0.35, 0.24, 0.15))
	var door_model := ModelUtil.spawn("bld_shela_door")
	if door_model != null:
		mi.visible = false
		door_model.position = Vector3(0, -h * 0.5 + 1.075, 0)
		body.add_child(door_model)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, h, 0.3)
	cs.shape = bs
	body.add_child(cs)
	hinge.add_child(body)
	return [hinge, body]

func open_house_door() -> void:
	if door_open or door_hinge == null:
		return
	door_open = true
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(door_hinge, "rotation:y", deg_to_rad(-100.0), 1.2)
	tw.tween_callback(func(): door_body.get_child(1).set_deferred("disabled", true))
	if door_note != null:
		door_note.remove_from_group("interactable")
		door_note.queue_free()
		door_note = null
	if door2_hinge != null:
		var tw2 := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw2.tween_property(door2_hinge, "rotation:y", PI - deg_to_rad(100.0), 1.2)
		tw2.tween_callback(func(): door2_body.get_child(1).set_deferred("disabled", true))
	if door2_note != null:
		door2_note.remove_from_group("interactable")
		door2_note.queue_free()
		door2_note = null

func _build_survivor_houses() -> void:
	# Three lived-in houses west, center and east of the camp. Doors stay shut; detailed outside only.
	var c := WorldData.SURVIVORS_FT
	var g := ground(c + Vector2(-120, 60))
	build_model_building("bld_house_a", g, HouseALayout.BOXES, HouseALayout.LIGHTS)
	g = ground(c + Vector2(0, 110))
	build_model_building("bld_house_b", g, HouseBLayout.BOXES, HouseBLayout.LIGHTS)
	g = ground(c + Vector2(120, 65))
	build_model_building("bld_house_c", g, HouseCLayout.BOXES, HouseCLayout.LIGHTS)

func _build_ruins() -> void:
	# Ruined houses fill the east: broken wall pieces.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1203
	for i in 7:
		var p := Vector2(230.0 + rng.randf() * 320.0, 120.0 + rng.randf() * 200.0)
		var g := ground(p)
		var rot := rng.randf() * PI
		var h1 := 1.0 + rng.randf() * 1.8
		TwProps.tag(_box(g, Vector3(5.0, h1, 0.3), Color(0.38, 0.33, 0.28), true, rot), "tw_ruin_wall_a" if i % 2 == 0 else "tw_ruin_wall_b", Vector3(0, -h1 * 0.5, 0), 0.0, Vector3(1.0, h1 / 2.0, 1.0))
		var h2 := 0.8 + rng.randf() * 1.5
		TwProps.tag(_box(g + Vector3(2.0, 0, 2.0), Vector3(0.3, h2, 4.0), Color(0.38, 0.33, 0.28), true, rot), "tw_ruin_wall_b" if i % 2 == 0 else "tw_ruin_wall_a", Vector3(0, -h2 * 0.5, 0), PI * 0.5, Vector3(0.8, h2 / 2.0, 1.0))

const FENCE_PANELS := ["fence_open", "fence_open_alt", "fence_crossed", "fence_closed", "fence_open", "fence_open_alt"]
const FENCE_STEP := 2.05

# One straight run of library fence panels between two ground points (world meters), following the slope.
func _fence_run(a: Vector3, b: Vector3, rng: RandomNumberGenerator, ruin := 0.08, solid := true) -> void:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var length := flat.length()
	if length < 0.5:
		return
	var d := flat / length
	var count := int(round(length / FENCE_STEP))
	if count < 1:
		count = 1
	var step := length / float(count)
	_fence_piece("fence_pole", a, d, rng, step)
	for k in count:
		var origin := a + d * step * float(k + 1)
		origin.y = terrain.height_at(origin.x, origin.z)
		var left := a + d * step * float(k)
		left.y = terrain.height_at(left.x, left.z)
		var name_: String = FENCE_PANELS[rng.randi() % FENCE_PANELS.size()]
		if rng.randf() < ruin:
			name_ = "fence_broken" if rng.randf() < 0.5 else "fence_broken_alt"
		var m := ModelUtil.spawn(name_)
		if m == null:
			return
		var xa := (origin - left).normalized()
		var ya := Vector3.UP
		var za := xa.cross(ya).normalized()
		ya = za.cross(xa).normalized()
		m.transform = Transform3D(Basis(xa, ya, za).scaled(Vector3(step / FENCE_STEP, 1.0, 1.0)), origin)
		add_child(m)
	if solid:
		var mid := (a + b) * 0.5
		mid.y = terrain.height_at(mid.x, mid.z)
		var prev := _no_vis
		_no_vis = true
		_box(mid + Vector3(0, 0.0, 0), Vector3(length, 0.9, 0.12), Color(0.3, 0.24, 0.17), true, atan2(-d.z, d.x))
		_no_vis = prev

func _fence_piece(name_: String, p: Vector3, d: Vector3, rng: RandomNumberGenerator, _step: float) -> void:
	var m := ModelUtil.spawn(name_)
	if m == null:
		return
	m.position = Vector3(p.x, terrain.height_at(p.x, p.z), p.z)
	m.rotation.y = atan2(-d.z, d.x)
	add_child(m)

func _build_fence() -> void:
	# Old fence line: 900 ft east to west with one gap where the road passes, plus a fenced yard around each survivor house.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410
	var z := WorldData.FENCE_Z_FT
	var gap_x := 60.0
	for seg in [[-450.0, gap_x - 8.0], [gap_x + 8.0, 450.0]]:
		var a: float = seg[0]
		var b: float = seg[1]
		var ga := ground(Vector2(a, z))
		var gb := ground(Vector2(b, z))
		_fence_run(ga, gb, rng, 0.14, true)
		_fence_piece("fence_pole_broken" if rng.randf() < 0.5 else "fence_pole", gb, Vector3.RIGHT, rng, 0.0)
	# Survivor yards: 100 by 78 ft around each house, gate gap in the south side.
	var sv := WorldData.SURVIVORS_FT
	for off in [Vector2(-120, 60), Vector2(0, 110), Vector2(120, 65)]:
		var c: Vector2 = sv + off
		var hx := 50.0
		var hz := 39.0
		var p00 := ground(c + Vector2(-hx, -hz))
		var p10 := ground(c + Vector2(hx, -hz))
		var p11 := ground(c + Vector2(hx, hz))
		var p01 := ground(c + Vector2(-hx, hz))
		_fence_run(p00, p10, rng, 0.06, true)                        # north
		_fence_run(p10, p11, rng, 0.06, true)                        # east
		_fence_run(p00, p01, rng, 0.06, true)                        # west
		var gl := ground(c + Vector2(-8, hz))
		var gr := ground(c + Vector2(8, hz))
		_fence_run(p01, gl, rng, 0.06, true)                         # south, left of the gate
		_fence_run(gr, p11, rng, 0.06, true)                         # south, right of the gate

# The field always looks freshly tilled: long east-west rows, a ridge every 4 ft with a darker furrow between, laid over the field's patch of ground
# as its own fine mesh (the ground itself has a vertex every 8 ft, too coarse for rows). It uses the ground's own material, so the painted
# soil picture covers it. Looks only: the walking surface stays the flat ground, and the ridges are low (about 5 inches).
const FIELD_ROW_FT := 4.0
const FIELD_RIDGE_M := 0.14

func _build_tilled_field() -> void:
	var c := WorldData.FIELD_FT
	var size := WorldData.FIELD_SIZE_FT
	var x0 := c.x - size.x * 0.5
	var z0 := c.y - size.y * 0.5
	var nx := int(round(size.x / 4.0))
	var nz := int(round(size.y / 0.5))
	var crest_z := c.y - 10.0            # the planting spots sit on this row; every other row is a multiple of the row spacing away
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var hs := PackedFloat32Array()
	verts.resize((nx + 1) * (nz + 1))
	cols.resize((nx + 1) * (nz + 1))
	hs.resize((nx + 1) * (nz + 1))
	var ridge_col := Color(0.26, 0.19, 0.13, 0.0)
	var furrow_col := Color(0.19, 0.135, 0.095, 0.0)
	for iz in nz + 1:
		var zf := z0 + float(iz) * size.y / float(nz)
		var phase := (zf - crest_z) / FIELD_ROW_FT
		var row := int(floor(phase + 0.5))
		var u := phase - float(row)                       # -0.5 .. 0.5 across one row, 0 on the crest
		var base := pow(0.5 + 0.5 * cos(TAU * u), 1.5)
		var row_k := 0.88 + 0.2 * fposmod(sin(float(row) * 12.9898) * 43758.5453, 1.0)
		for ix in nx + 1:
			var xf := x0 + float(ix) * size.x / float(nx)
			var edge := minf(minf(xf - x0, x0 + size.x - xf), minf(zf - z0, z0 + size.y - zf))
			var taper := smoothstep(0.0, 3.0, edge)       # rows ease out to the ground level at the field's edge
			var lump := 1.0 + 0.1 * sin(xf * 0.7 + float(row) * 1.9) + 0.06 * sin(xf * 1.9 - float(row) * 0.7)
			var h := FIELD_RIDGE_M * base * row_k * lump * taper
			var i := iz * (nx + 1) + ix
			hs[i] = h
			verts[i] = Vector3(xf * FT, terrain.height_at(xf * FT, zf * FT) + 0.05 + h, zf * FT)
			cols[i] = furrow_col.lerp(ridge_col, smoothstep(0.1, 0.9, h / FIELD_RIDGE_M))
	var norms := PackedVector3Array()
	norms.resize(verts.size())
	for iz in nz + 1:
		for ix in nx + 1:
			var i := iz * (nx + 1) + ix
			var l := verts[iz * (nx + 1) + maxi(ix - 1, 0)]
			var r := verts[iz * (nx + 1) + mini(ix + 1, nx)]
			var u2 := verts[maxi(iz - 1, 0) * (nx + 1) + ix]
			var d2 := verts[mini(iz + 1, nz) * (nx + 1) + ix]
			norms[i] = (r - l).cross(d2 - u2).normalized() * -1.0
			if norms[i].y < 0.0:
				norms[i] = -norms[i]
	var idx := PackedInt32Array()
	for iz in nz:
		for ix in nx:
			var a := iz * (nx + 1) + ix
			var b := a + 1
			var cc := a + nx + 1
			var d := cc + 1
			idx.append_array(PackedInt32Array([a, b, cc, b, d, cc]))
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
	mi.name = "TilledField"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

var covered_bodies: Array = []       # the three covered crew bodies at the wreck (the Test World swaps them for fresh graves)

func _build_wreck() -> void:
	var c := WorldData.WRECK_FT
	var g := ground(c)
	wreck_center = g
	# The wrecked shuttle, torn wing, debris field and the tree strike are built by CrashSite.
	var site := CrashSite.build(self)
	shuttle_root = site["hull"]
	# Fallen team members: brief and respectful, shown as covered shapes.
	for off in [Vector3(-8.0, 0, 7.6), Vector3(-6.6, 0, 8.6), Vector3(7.5, 0, 9.0)]:
		var body := _box(g + off, Vector3(1.8, 0.3, 0.6), Color(0.45, 0.44, 0.42), false, 0.5)
		TwProps.tag(body, "tw_covered_body", Vector3(0, -0.15, 0), 0.0, Vector3(0.9, 1.0, 0.8))
		covered_bodies.append(body)
	# Searchable items (E to search). Each sits outside the hull so it can be seen, with a small colored glow.
	_add_item("kit", "Search wreck: first aid kit", hull_pos(Vector3(-0.7, 0.4, 3.0)), Color(0.85, 0.15, 0.15))
	_add_item("knife", "Search wreck: weapon", _on_ground(hull_pos(Vector3(-3.0, 0.0, 1.9)), 0.4), Color(0.7, 0.7, 0.75))
	_add_item("radio", "Search wreck: radio", g + Vector3(7.74, 0.4, -1.97), Color(0.2, 0.6, 0.3))
	_add_item("device", "Dig out the buried case", g + Vector3(-6.0, 0.4, -2.5), Color(0.3, 0.9, 0.5))
	_add_item("ration", "Search wreck: rations", hull_pos(Vector3(-0.9, 0.45, -5.6)), Color(0.85, 0.7, 0.2))
	# The team. Brief and respectful: covered shapes you can examine.
	_add_spot("hale", "Examine the remains", g + Vector3(-8.0, 0.3, 7.6))
	_add_spot("park", "Examine the remains", g + Vector3(-6.6, 0.3, 8.6))
	# Warning light for the thin-air pocket.
	var lamp := OmniLight3D.new()
	lamp.position = g + Vector3(0, 4.0, 0)
	lamp.omni_range = 30.0
	lamp.light_color = Color(1.0, 0.4, 0.2)
	lamp.light_energy = 0.6
	add_child(lamp)

# World position of a point given in the wrecked shuttle's own frame.
func hull_pos(local: Vector3) -> Vector3:
	return shuttle_root.transform * local if shuttle_root != null else wreck_center + local

func _on_ground(p: Vector3, lift: float) -> Vector3:
	return Vector3(p.x, terrain.height_at(p.x, p.z) + lift, p.z)

func _add_spot(key: String, prompt_text: String, pos: Vector3) -> Interactable:
	var it := Interactable.new()
	it.prompt = prompt_text
	it.position = pos
	add_child(it)
	wreck_items[key] = it
	return it

const ITEM_MODELS := {"kit": ["item_medkit", 0.42], "knife": ["weapon_knife", 0.32], "radio": ["item_radio", 0.4], "device": ["item_case", 0.62], "ration": ["item_box", 0.42]}

func _add_item(key: String, prompt_text: String, pos: Vector3, color: Color) -> void:
	var it := Interactable.new()
	it.prompt = prompt_text
	it.position = pos
	var spec: Array = ITEM_MODELS.get(key, [])
	if spec.is_empty() or not ItemModel.attach(it, spec[0], spec[1], -0.32):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.6, 0.36, 0.42)
		mi.mesh = bm
		var m := _mat(color)
		m.emission_enabled = true
		m.emission = color * 0.4
		mi.material_override = m
		it.add_child(mi)
	if key == "knife" and it.get_child_count() > 0 and it.get_child(-1) is Node3D:      # lying flat on the torn hull panel, which tilts a little here
		var k := it.get_child(-1) as Node3D
		var up := Vector3(-0.118, 0.992, -0.053).normalized()
		var tip := Vector3(0.88, 0.0, -0.48).slide(up).normalized()
		var turn := Basis(up, tip, up.cross(tip))
		var big := k.scale.x
		k.transform = Transform3D(turn.scaled(Vector3.ONE * big), Vector3(0, -0.131, 0) + up * 0.019 * big - tip * 0.10 * big)
	if key == "ration":
		ItemModel.attach(it, "item_tin", 0.16, -0.32, 0.6)
	var glow := OmniLight3D.new()
	glow.position.y = 0.5
	glow.omni_range = 3.0
	glow.light_energy = 0.55
	glow.light_color = color
	it.add_child(glow)
	add_child(it)
	wreck_items[key] = it

func _spawn_npc(n: String, role: String, file: String, color: Color, p_ft: Vector2, face_pt: Vector3 = Vector3.ZERO) -> Npc:
	var npc := Npc.new().setup(n, role, file, color)
	npc.position = ground(p_ft) + Vector3(0, 0.1, 0)
	add_child(npc)
	if face_pt != Vector3.ZERO:
		npc.call_deferred("face", face_pt)
	return npc

func _build_people() -> void:
	shela = _spawn_npc("Shela", "Farmer", "shela-npc", Color(0.85, 0.55, 0.4), WorldData.SHELA_HOUSE_FT + Vector2(3.0, 16.0), spawn_point)   # starts on a clear floor spot, south of the couch
	var hc := house_center
	# Points checked against the furniture colliders (0.5 m clear, straight paths between them).
	shela.wander_points = [hc + Vector3(-2.1, 0, 4.4), hc + Vector3(0.9, 0, 4.9), hc + Vector3(3.4, 0, 4.9)]
	# Rook is by the cockpit, arguing with a loose panel.
	rook = _spawn_npc("Rook", "Scavenger", "rook", Color(0.55, 0.4, 0.25), Vector2(hull_pos(Vector3(-3.6, 0, -7.0)).x, hull_pos(Vector3(-3.6, 0, -7.0)).z) / FT, hull_pos(Vector3(-1.0, 1.0, -9.5)))
	rook.attackable = true
	rook.invulnerable_to_death = true
	rook.health = 40.0
	rook.max_health = 40.0
	var s := WorldData.SURVIVORS_FT
	survivors = [
		_spawn_npc("Hollis", "Older farmer", "hollis", Color(0.6, 0.55, 0.4), s + Vector2(-30, 30)),
		_spawn_npc("Brenna", "Builder", "brenna", Color(0.5, 0.5, 0.55), s + Vector2(0, 40)),
		_spawn_npc("Tobias", "Water keeper", "tobias", Color(0.35, 0.5, 0.6), PondShape.shore_point(0.25, 18.0)),
		_spawn_npc("Wren", "Former medic", "wren", Color(0.8, 0.8, 0.75), s + Vector2(35, 35)),
		_spawn_npc("Cade", "Night lookout", "cade", Color(0.2, 0.28, 0.22), s + Vector2(70, 20))
	]


func _build_trees() -> void:
	# Scattered oak-style trees on the crater floor, a few more around the farm pond.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2204
	var keep_clear: Array = [[WorldData.SHELA_HOUSE_FT, 90.0], [WorldData.SURVIVORS_FT, 190.0], [WorldData.WRECK_FT, 160.0], [WorldData.SHELA_HOUSE_FT + Vector2(80, 0), 60.0], [Vector2(-760.0, -260.0), 70.0]]
	if GameState.test_world_active:
		for lot in _RuinPlan.lots():      # Test World: no trees inside the ruined homes' lots
			keep_clear.append([lot["c"], 52.0])
		keep_clear.append([_CemPlan.centre(), 160.0])      # Test World: no trees in or around the cemetery
	for d in range(0, 100, 10):
		keep_clear.append([WorldData.WRECK_FT + Vector2(-0.2164, 0.9763) * float(d) / FT, 48.0])      # the crash trail and the tree strike
	var spots: Array[Vector2] = []
	var tries := 0
	while spots.size() < 150 and tries < 3000:
		tries += 1
		var p: Vector2
		if spots.size() < 30:
			var pa := rng.randf() * TAU
			p = PondShape.shore_point(pa, PondShape.shore_r(pa) * rng.randf_range(0.5, 1.6))
		else:
			p = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (WorldData.FLOOR_RADIUS_FT - 120.0)
		if not terrain.grass_ok(p.x * FT, p.y * FT):
			continue
		var blocked := false
		for k in keep_clear:
			if p.distance_to(k[0]) < k[1]:
				blocked = true
				break
		for q in spots:
			if p.distance_to(q) < 28.0:
				blocked = true
				break
		if blocked:
			continue
		spots.append(p)
	var xforms: Array[Transform3D] = []
	var body := StaticBody3D.new()
	body.add_to_group("no_climb")      # trees cannot be climbed
	for p in spots:
		var m := p * FT
		var y := terrain.height_at(m.x, m.y)
		var sc := rng.randf_range(0.7, 1.25)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
		xforms.append(Transform3D(b, Vector3(m.x, y, m.y)))
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.4 * sc
		cyl.height = 3.0
		cs.shape = cyl
		cs.position = Vector3(m.x, y + 1.5, m.y)
		body.add_child(cs)
	add_child(body)
	var holder := Node3D.new()
	add_child(holder)
	TreeMaker.plant(holder, xforms)
