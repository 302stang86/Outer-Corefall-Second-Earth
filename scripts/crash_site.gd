class_name CrashSite
extends RefCounted
# The MC shuttle crash site: an enterable wrecked hull (the intro cabin, scorched and broken open on the port side),
# a torn-off wing, a debris field, and a gouge that starts at a tree the shuttle clipped on the way in.
# Models come from assets/models (shuttle_hull, shuttle_door, shuttle_nacelle, shuttle_debris, crash_tree); colliders from ShuttleLayout.

const FT := 0.3048
const YAW := -12.5          # degrees: the slide ran north-north-east
const PITCH := -1.5         # nose a little low
const ROLL := 5.0           # port side low, so the tear is close to the ground
const MID_Z := -2.175       # middle of the cabin in hull-local z (hull center sits on WRECK_FT)
const TRAIL := 76.0         # meters from the hull center back to the tree
const TEX := "res://assets/textures/crash/"

# Returns {"hull": Node3D (hull-local frame), "frame": Node3D (slide frame), "stump": Vector3}.
static func build(c: Crater) -> Dictionary:
	var g: Vector3 = c.wreck_center
	var basis := Basis.from_euler(Vector3(deg_to_rad(PITCH), deg_to_rad(YAW), deg_to_rad(ROLL)))
	var mid_off: Vector3 = basis * Vector3(0, 0, MID_Z)
	var org := Vector3(g.x - mid_off.x, 0.0, g.z - mid_off.z)
	# Set the cabin floor so the hull sits just into the ground on its high side.
	var need := -1e9
	for lz in [-9.0, -6.0, -3.0, 0.0, 3.0, 5.5]:
		for lx in [-1.9, 1.9]:
			var lp: Vector3 = basis * Vector3(lx, 0.0, lz)
			need = maxf(need, c.terrain.height_at(org.x + lp.x, org.z + lp.z) - lp.y)
	org.y = need - 0.3
	var hull := Node3D.new()
	hull.name = "ShuttleHull"
	hull.transform = Transform3D(basis, org)
	c.add_child(hull)
	var model := ModelUtil.spawn("shuttle_hull")
	if model != null:
		hull.add_child(model)
	# Wrecked copy of the intro cabin.
	var cab := Node3D.new()
	cab.name = "Cabin"
	hull.add_child(cab)
	var built := ShuttleInterior.build(cab, true)
	ShuttleInterior._crashed = true
	var wr := ShuttleInterior.wreck(cab, built)
	ShuttleInterior._crashed = false
	wr.visible = true
	for mi in cab.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull_lights(hull)
	_colliders(hull, ShuttleLayout.HULL, Vector3.ZERO, false, c)
	_hull_decals(hull)
	_smoke(hull, Vector3(-2.4, 2.9, -0.2), 1.0)
	_smoke(hull, Vector3(0.0, 2.9, 4.6), 0.7)

	# Slide frame: z runs back along the gouge from the hull center; used by the tree and the debris.
	var frame := Node3D.new()
	frame.name = "SlideFrame"
	frame.position = Vector3(g.x, 0.0, g.z)
	frame.rotation.y = deg_to_rad(YAW)
	c.add_child(frame)
	_place_clusters(c, frame, "shuttle_debris", Vector3.ZERO)
	_colliders(frame, ShuttleLayout.DEBRIS, Vector3.ZERO, true, c)
	var stump := Vector3(0, 0, TRAIL)
	var tree_frame := Node3D.new()
	tree_frame.name = "TreeStrike"
	tree_frame.position = Vector3(g.x, 0.0, g.z) + Basis(Vector3.UP, deg_to_rad(YAW)) * stump
	tree_frame.rotation.y = deg_to_rad(YAW)
	c.add_child(tree_frame)
	_place_clusters(c, tree_frame, "crash_tree", Vector3.ZERO)
	_colliders(tree_frame, ShuttleLayout.TREE, Vector3.ZERO, true, c)
	var sg := c.terrain.height_at(tree_frame.position.x, tree_frame.position.z)
	_smoke(tree_frame, Vector3(0, sg + 2.6, 0), 0.5)
	_decal(tree_frame, "soot_b", Vector3(0, sg, 0), Vector3.UP, Vector3(9, 3, 9), 0.9)
	_decal(tree_frame, "soot_a", Vector3(1.0, sg, -8.0), Vector3.UP, Vector3(7, 3, 12), 0.8)
	_leaves(tree_frame, c)
	_scar(c, frame)

	# The port engine pod, torn off and lying a short way aft of the opening.
	var nl: Vector3 = hull.transform * Vector3(-8.0, 0.0, 5.0)
	var nacelle := Node3D.new()
	nacelle.name = "TornNacelle"
	nacelle.position = Vector3(nl.x, c.terrain.height_at(nl.x, nl.z) + 0.75, nl.z)
	nacelle.rotation_degrees = Vector3(4.0, 62.0, 9.0)
	c.add_child(nacelle)
	var nm := ModelUtil.spawn("shuttle_nacelle")
	if nm != null:
		nacelle.add_child(nm)
	var nb := StaticBody3D.new()
	var ncs := CollisionShape3D.new()
	var nbs := BoxShape3D.new()
	nbs.size = Vector3(2.0, 1.8, 7.0)
	ncs.shape = nbs
	ncs.position = Vector3(0, 0.1, -0.15)
	nb.add_child(ncs)
	nacelle.add_child(nb)
	_decal(nacelle, "soot_b", Vector3(0, 0.6, 0), Vector3.UP, Vector3(7, 3, 9), 0.8)
	# The side door, blown off and lying beside the opening (hull-local: port side, a few steps out).
	var dl: Vector3 = hull.transform * Vector3(-5.6, 0.0, -0.9)
	var door := Node3D.new()
	door.name = "BlownDoor"
	door.position = Vector3(dl.x, c.terrain.height_at(dl.x, dl.z) + 0.16, dl.z)
	door.rotation_degrees = Vector3(-90.0, -35.0, 0.0)
	c.add_child(door)
	var dm := ModelUtil.spawn("shuttle_door")
	if dm != null:
		door.add_child(dm)
	door.rotate(Vector3(0, 0, 1).normalized(), deg_to_rad(5.0))
	var db := StaticBody3D.new()
	var dcs := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = Vector3(1.75, 2.35, 0.3)
	dcs.shape = dbs
	db.add_child(dcs)
	door.add_child(db)
	_decal(door, "soot_b", Vector3(0, 0, 0.4), Vector3.UP, Vector3(5, 2, 5), 0.85)
	# Scorched ground under the hull, the engines and the nose plow.
	_decal(hull, "soot_b", Vector3(0, -0.9, 7.0), Vector3.UP, Vector3(9, 4, 9), 0.95)
	_decal(hull, "soot_a", Vector3(-4.5, -1.2, 0.0), Vector3.UP, Vector3(7, 4, 7), 0.8)
	_decal(hull, "soot_b", Vector3(0, -0.6, -11.5), Vector3.UP, Vector3(8, 4, 6), 0.8)
	return {"hull": hull, "frame": frame, "stump": tree_frame.position}

# ---------------------------------------------------------------- helpers
static func _colliders(parent: Node3D, list: Array, off: Vector3, on_ground: bool, c: Crater) -> void:
	var body := StaticBody3D.new()
	parent.add_child(body)
	for e in list:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(e[3], e[4], e[5])
		cs.shape = bs
		var p := Vector3(e[0], e[1], e[2]) + off
		if on_ground:
			var w: Vector3 = parent.transform * Vector3(e[0], 0.0, e[2])
			p.y = c.terrain.height_at(w.x, w.z) - parent.position.y + e[1]
		cs.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(e[6]), deg_to_rad(e[7]), deg_to_rad(e[8]))), p)
		body.add_child(cs)

# Each mesh node in the debris and tree files is one cluster; sit every cluster on the terrain.
static func _place_clusters(c: Crater, frame: Node3D, model_name: String, off: Vector3) -> void:
	var m := ModelUtil.spawn(model_name)
	if m == null:
		return
	frame.add_child(m)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var n: Node3D = mi
		var lp := n.position
		var w: Vector3 = frame.transform * Vector3(lp.x, 0.0, lp.z)
		n.position.y = c.terrain.height_at(w.x, w.z) - frame.position.y - 0.04

static func _decal(parent: Node3D, tex_name: String, pos: Vector3, normal: Vector3, size: Vector3, alpha: float) -> void:
	var p := TEX + tex_name + ".png"
	if not ResourceLoader.exists(p):
		return
	var d := Decal.new()
	d.size = size
	d.texture_albedo = load(p)
	d.modulate = Color(1, 1, 1, alpha)
	d.cull_mask = 1
	d.upper_fade = 0.3
	d.lower_fade = 0.3
	d.position = pos
	if normal.dot(Vector3.UP) < -0.99:
		d.basis = Basis(Vector3.RIGHT, PI)
	else:
		d.basis = Basis(Quaternion(Vector3.UP, normal.normalized()))
	parent.add_child(d)

static func _hull_decals(hull: Node3D) -> void:
	# Exterior soot around the tear, the engines, the belly and the nose.
	_decal(hull, "soot_a", Vector3(-2.7, 1.2, -0.2), Vector3.LEFT, Vector3(4.0, 2.5, 3.6), 0.95)
	_decal(hull, "soot_b", Vector3(-1.4, 2.7, -0.4), Vector3.UP, Vector3(3.2, 1.2, 5.0), 0.9)
	_decal(hull, "soot_a", Vector3(1.9, 1.4, 3.0), Vector3.RIGHT, Vector3(3.0, 1.2, 3.0), 0.8)
	_decal(hull, "soot_b", Vector3(0.0, 1.4, 4.4), Vector3.BACK, Vector3(3.8, 1.4, 3.2), 0.95)
	_decal(hull, "soot_a", Vector3(0.0, 2.7, -6.5), Vector3.UP, Vector3(3.5, 1.2, 4.5), 0.85)
	_decal(hull, "soot_b", Vector3(1.9, 1.2, -5.2), Vector3.RIGHT, Vector3(4.0, 1.2, 3.4), 0.75)
	# Interior scorch: ceiling over the tear, the wall beside it, the floor under it.
	_decal(hull, "soot_b", Vector3(-0.6, 2.4, -0.2), Vector3.DOWN, Vector3(3.4, 1.0, 3.6), 0.95)
	_decal(hull, "soot_a", Vector3(1.6, 1.2, -0.2), Vector3.LEFT, Vector3(3.4, 1.2, 3.0), 0.9)
	_decal(hull, "soot_b", Vector3(-0.8, 0.0, 0.1), Vector3.UP, Vector3(3.0, 1.0, 3.4), 0.9)
	_decal(hull, "soot_a", Vector3(0.0, 1.2, 4.0), Vector3.FORWARD, Vector3(3.2, 1.2, 2.4), 0.9)

static func _hull_lights(hull: Node3D) -> void:
	# A few dim emergency lights inside. No shadows, short range so nothing leaks outside the hull.
	var spots := [[Vector3(0.0, 2.1, -2.4), Color(1.0, 0.25, 0.15), 0.55], [Vector3(0.0, 2.1, 2.2), Color(1.0, 0.3, 0.18), 0.45],
		[Vector3(0.0, 1.6, -7.0), Color(0.45, 0.6, 1.0), 0.3]]
	for s in spots:
		var l := OmniLight3D.new()
		l.position = s[0]
		l.light_color = s[1]
		l.light_energy = s[2]
		l.omni_range = 5.0
		l.shadow_enabled = false
		hull.add_child(l)
		var tw := hull.create_tween().set_loops()
		var base: float = s[2]
		for i in 6:
			tw.tween_property(l, "light_energy", base * randf_range(0.2, 1.1), randf_range(0.15, 0.9))

static func _smoke(parent: Node3D, pos: Vector3, strength: float) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = int(16.0 * strength) + 4
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.35
	p.direction = Vector3(0, 1, 0)
	p.spread = 14.0
	p.gravity = Vector3(0.25, 0.28, 0.0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.8
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.35))
	curve.add_point(Vector2(1, 2.8))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.42, 0.4, 0.4, 0.0))
	grad.set_color(1, Color(0.3, 0.29, 0.29, 0.0))
	grad.add_point(0.2, Color(0.38, 0.36, 0.36, 0.2 * strength + 0.06))
	grad.add_point(0.65, Color(0.32, 0.31, 0.31, 0.12 * strength + 0.03))
	p.color_ramp = grad
	var soft := GradientTexture2D.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = g2
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 128
	soft.height = 128
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = soft
	m.particles_anim_h_frames = 1
	m.particles_anim_v_frames = 1
	var qm := QuadMesh.new()
	qm.size = Vector2(1.2, 1.2)
	qm.material = m
	p.mesh = qm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)

# Gouge running from just past the tree to the hull: a ribbon of churned, burnt soil that follows the terrain.
static func _scar(c: Crater, frame: Node3D) -> void:
	var p := TEX + "scar_ground.png"
	if not ResourceLoader.exists(p):
		return
	var n := 64
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n + 1:
		var t := float(i) / float(n)
		var z: float = lerpf(TRAIL - 12.0, 4.0, t)
		var x: float = 2.4 * sin(t * 5.5) * (1.0 - t)
		var half: float = lerpf(0.9, 3.4, pow(t, 0.6))
		for side in 2:
			var lx: float = x + (-half if side == 0 else half)
			var w: Vector3 = frame.transform * Vector3(lx, 0.0, z)
			verts.append(Vector3(lx, c.terrain.height_at(w.x, w.z) - frame.position.y + 0.07, z))
			uvs.append(Vector2((TRAIL - z) / 9.0, float(side)))
		if i < n:
			var a := i * 2
			idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var nrm := PackedVector3Array()
	for v in verts:
		nrm.append(Vector3.UP)
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(p)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_repeat = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.add_child(mi)

# Scorched leaves and twig litter around the broken tree (cut-out cards).
static func _leaves(tree_frame: Node3D, c: Crater) -> void:
	var p := TEX + "leaf_burnt_a.png"
	if not ResourceLoader.exists(p):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(p)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var q := QuadMesh.new()
	q.size = Vector2(1.4, 1.4)
	q.material = m
	q.orientation = PlaneMesh.FACE_Y
	for i in 46:
		var z := -rng.randf_range(0.0, 36.0) * rng.randf_range(0.4, 1.0)
		var lp := Vector3(rng.randf_range(-4.5, 4.5), 0.0, z)
		var w: Vector3 = tree_frame.transform * lp
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.position = Vector3(lp.x, c.terrain.height_at(w.x, w.z) - tree_frame.position.y + 0.08 + rng.randf() * 0.15, lp.z)
		mi.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tree_frame.add_child(mi)
