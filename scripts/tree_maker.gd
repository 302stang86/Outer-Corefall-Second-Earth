class_name TreeMaker
extends RefCounted
# Procedural oak-style trees (trunk, branches, leaf cards). Adapted from Stronghold Architect 3D (atmosphere.gd).
# Three variants are built once and drawn with MultiMesh, so many trees cost little.

static var _assets := {}
var rng := RandomNumberGenerator.new()
var wood_st: SurfaceTool
var leaf_st: SurfaceTool
var low_st: SurfaceTool
var far_wood_st: SurfaceTool
var cards := 0

func limb(from: Vector3, dir: Vector3, length: float, radius: float, level: int, flex: float, phase: float, total: float) -> void:
	var segments:= 4 if level < 2 else 3
	var sides: int = [12, 8, 5, 4][level]
	var p:= from
	var d:= dir.normalized()
	var rings: Array = []
	var points: Array = []
	for s in segments + 1:
		var t:= float(s) / segments
		var r:= radius * lerpf(1.0, 0.55 if level < 3 else 0.2, t)
		if level == 0:
			r *= 1.0 + pow(1.0 - t, 6.0) * 0.75
		var side:= d.cross(Vector3(0.31, 0.12, 0.94)).normalized()
		var up:= d.cross(side).normalized()
		var f: float = flex + t * [0.0, 0.3, 0.45, 0.35][level]
		var ring: Array = []
		for k in sides + 1:
			var a:= TAU * k / sides
			var n:= side * cos(a) + up * sin(a)
			ring.append([p + n * r, n, Vector2(float(k) / sides * maxf(1.0, round(radius * 9.0)), t * length * 0.8), Color(clampf(p.y / total, 0, 1), f, phase)])
		rings.append(ring)
		points.append([p, d, r, f])
		if s < segments:
			p += d * length / segments
			d = (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.9), rng.randf_range(-1, 1)) * (0.05 if level == 0 else 0.22)).normalized()
	for s in segments:
		for k in sides:
			for v in [rings[s][k], rings[s + 1][k], rings[s][k + 1], rings[s][k + 1], rings[s + 1][k], rings[s + 1][k + 1]]:
				wood_st.set_normal(v[1])
				wood_st.set_uv(v[2])
				wood_st.set_color(v[3])
				wood_st.add_vertex(v[0])
				if level <= 1 and far_wood_st != null:   # distant version: trunk and main branches only
					far_wood_st.set_normal(v[1])
					far_wood_st.set_uv(v[2])
					far_wood_st.set_color(v[3])
					far_wood_st.add_vertex(v[0])
	if level < 3:
		var count: int = [7, 5, 5][level]
		for i in count:
			var t:= lerpf(0.45 if level == 0 else 0.25, 1.0, float(i + 1) / count)
			var at:= mini(int(t * segments), segments - 1)
			var w:= t * segments - at
			var start: Vector3 = points[at][0].lerp(points[at + 1][0], w)
			var around:= i * 2.4 + rng.randf()
			var parent: Vector3 = points[at + 1][1]
			var side:= parent.cross(Vector3(0.31, 0.12, 0.94)).normalized().rotated(parent, around)
			var next:= (parent * (0.5 if i < count - 1 else 1.5) + side + Vector3.UP * 0.22).normalized()
			var reach:= length * rng.randf_range(0.55, 0.75) * (1.25 if level == 0 else 1.0)
			var branch_phase:= rng.randf() if level == 0 else phase + rng.randf() * 0.15
			limb(start, next, reach, points[at][2] * 0.66, level + 1, points[at][3], branch_phase, total)
	if level >= 2:
		for i in (9 if level == 3 else 5):
			var t:= rng.randf_range(0.3, 1.05)
			var at:= mini(int(t * segments), segments - 1)
			var c: Vector3 = points[at][0].lerp(points[at + 1][0], t * segments - at)
			c += Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.8), rng.randf_range(-1, 1)) * 0.24
			leaf_card(c, rng.randf_range(0.24, 0.4), Color(clampf(c.y / total, 0, 1), points[at + 1][3], phase))

func leaf_card(c: Vector3, size: float, weight: Color) -> void:
	var n:= Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1.2), rng.randf_range(-1, 1)).normalized()
	var u:= n.cross(Vector3(0.2, 0.9, 0.4)).normalized().rotated(n, rng.randf() * TAU)
	var v:= n.cross(u)
	var shade:= rng.randf()
	var soft:= (n + (c - Vector3(0, 4.6, 0)).normalized() * 1.6).normalized()
	for q in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		leaf_st.set_normal(soft)
		leaf_st.set_uv(q)
		leaf_st.set_uv2(Vector2(shade, 0))
		leaf_st.set_color(weight)
		leaf_st.add_vertex(c + u * (q.x - 0.5) * size * 2.0 + v * (q.y - 0.5) * size * 2.0)
	cards += 1
	if cards % 3 == 0:
		for q in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			low_st.set_normal(soft)
			low_st.set_uv(q)
			low_st.set_uv2(Vector2(shade, 0))
			low_st.set_color(weight)
			low_st.add_vertex(c + u * (q.x - 0.5) * size * 3.3 + v * (q.y - 0.5) * size * 3.3)

func leaf_texture() -> ImageTexture:
	var size:= 256
	var img:= Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.14, 0.22, 0.05, 0))
	var r:= RandomNumberGenerator.new()
	r.seed = 12
	for i in 34:
		var centre:= Vector2(128, 128) + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * 92.0
		var axis:= Vector2.from_angle(r.randf() * TAU)
		var long:= r.randf_range(22, 34)
		var wide:= long * 0.55
		var col:= Color(0.11, 0.21, 0.045).lerp(Color(0.33, 0.45, 0.11), r.randf())
		for y in range(maxi(0, int(centre.y - long)), mini(size, int(centre.y + long) + 1)):
			for x in range(maxi(0, int(centre.x - long)), mini(size, int(centre.x + long) + 1)):
				var d:= Vector2(x, y) - centre
				var a:= d.dot(axis) / long
				var b:= d.dot(axis.orthogonal()) / wide

				if a * a + b * b < 1.0 - 0.28 * absf(sin(a * 9.0)) * absf(b) * 1.6:
					var vein:= 1.35 if absf(b) < 0.07 else 1.0
					img.set_pixel(x, y, Color(col.r * vein, col.g * vein, col.b * vein, 1))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func assets() -> Dictionary:
	if _assets.has("oak"):
		return _assets["oak"]
	var maker := TreeMaker.new()
	maker.rng.seed = 141
	var bark_tex: Array = GroundLook.surface(141, Color(0.09, 0.065, 0.045), Color(0.22, 0.17, 0.12), Color(0.38, 0.32, 0.25), 0.0, true, 9.0)
	var bark := ShaderMaterial.new()
	bark.shader = load("res://shaders/bark.gdshader")
	bark.set_shader_parameter("albedo_tex", bark_tex[0])
	bark.set_shader_parameter("normal_tex", bark_tex[1])
	var leaves := ShaderMaterial.new()
	leaves.shader = load("res://shaders/leaves.gdshader")
	leaves.set_shader_parameter("leaf_tex", maker.leaf_texture())
	var variants: Array = []
	for i in 3:
		maker.wood_st = SurfaceTool.new()
		maker.wood_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		maker.leaf_st = SurfaceTool.new()
		maker.leaf_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		maker.low_st = SurfaceTool.new()
		maker.low_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		maker.far_wood_st = SurfaceTool.new()
		maker.far_wood_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		maker.cards = 0
		maker.limb(Vector3(0, -0.2, 0), Vector3(0.04, 1, 0.02), 3.3, 0.34, 0, 0.0, 0.0, 8.0)
		maker.wood_st.generate_tangents()
		maker.far_wood_st.generate_tangents()
		# [near trunk+branches, near leaves, far trunk+main branches, far leaves (a third of the cards, drawn bigger)]
		variants.append([maker.wood_st.commit(), maker.leaf_st.commit(), maker.far_wood_st.commit(), maker.low_st.commit()])
	_assets["oak"] = {"bark": bark, "leaves": leaves, "variants": variants}
	return _assets["oak"]

# Adds trunks and canopies for every transform to parent.
static func plant(parent: Node3D, trees: Array[Transform3D]) -> void:
	var a := assets()
	for v in 3:
		var group: Array[Transform3D] = []
		for i in range(v, trees.size(), 3):
			group.append(trees[i])
		if group.is_empty():
			continue
		for part in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = a.variants[v][part]
			mm.instance_count = group.size()
			for i in group.size():
				mm.set_instance_transform(i, group[i])
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.material_override = a.bark if part == 0 else a.leaves
			node.extra_cull_margin = 4.0
			node.visibility_range_end = 900.0
			parent.add_child(node)

# Test World only: trees farther than FAR_M metres swap to the cheap version (same shape, far fewer triangles).
const FAR_M := 61.0   # 200 ft
static func add_far_lod(holder: Node3D) -> int:
	var a := assets()
	var near: Array = []
	for c in holder.get_children():
		if c is MultiMeshInstance3D:
			near.append(c)
	var made := 0
	for idx in near.size():
		var n: MultiMeshInstance3D = near[idx]
		var v := int(idx * 0.5)
		var part := idx % 2
		if v >= a.variants.size():
			continue
		var far_mesh: Mesh = a.variants[v][2 if part == 0 else 3]
		var src := n.multimesh
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = far_mesh
		mm.instance_count = src.instance_count
		for i in src.instance_count:
			mm.set_instance_transform(i, src.get_instance_transform(i))
		var far := MultiMeshInstance3D.new()
		far.multimesh = mm
		far.material_override = n.material_override
		far.extra_cull_margin = n.extra_cull_margin
		far.visibility_range_begin = FAR_M
		far.visibility_range_begin_margin = 10.0
		far.visibility_range_end = 900.0
		holder.add_child(far)
		n.visibility_range_end = FAR_M
		n.visibility_range_end_margin = 10.0
		made += 1
	return made
