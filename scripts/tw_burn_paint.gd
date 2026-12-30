extends RefCounted
# Test World only: ChatGPT's painted Act 1 prop textures (assets/textures/test_world/act1_burned/, handoff/act1_painted_props/).
# paint(root, map, triplanar_scale): swaps the picture on each material of a model by the material's name. Materials not in the map keep their
# own look, darkened if "char_rest" is true. A missing texture file leaves the material as it was. Nothing here touches the original resources:
# each material is duplicated onto the mesh instance as an override.

const DIR := "res://assets/textures/test_world/act1_burned/"
const CHAR := Color(0.2, 0.18, 0.17)
static var _cache := {}

static func tex(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var p := DIR + "act1_painted_%s_v1.webp" % name
	var t: Texture2D = null
	if ResourceLoader.exists(p):
		t = load(p) as Texture2D
	_cache[name] = t
	return t

# map: material name -> texture short name (for example "brick": "burned_brick").
# triplanar > 0: the picture is projected from three sides (models with no usable UVs); the number is repeats per metre.
static func paint(root: Node, map: Dictionary, triplanar := 0.0, char_rest := false, tint := Color(0.92, 0.9, 0.88), offset := Vector3.ZERO) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null:
				continue
			var key := String(src.resource_name)
			var m := src.duplicate() as StandardMaterial3D
			var t: Texture2D = null
			if map.has(key):
				t = tex(String(map[key]))
			if t != null:
				m.albedo_texture = t
				m.albedo_color = tint
				m.normal_enabled = false
				m.roughness_texture = null
				m.metallic_texture = null
				m.metallic = 0.0
				m.roughness = 0.92
				m.texture_repeat = true
				if triplanar > 0.0:
					m.uv1_triplanar = true
					m.uv1_scale = Vector3(triplanar, triplanar, triplanar)
				m.uv1_offset = offset
			elif char_rest and key != "hole":
				m.albedo_color = Color(m.albedo_color.r * CHAR.r * 1.8, m.albedo_color.g * CHAR.g * 1.8, m.albedo_color.b * CHAR.b * 1.8, m.albedo_color.a)
				m.roughness = 1.0
				m.metallic = 0.0
			else:
				continue
			m.emission_enabled = false
			mi.set_surface_override_material(i, m)

# One projected decal. axis: "down" (floor), "n", "s", "e", "w" = the direction it projects. size = width, depth, height in metres.
static func decal(parent: Node3D, tex_name: String, at: Vector3, axis: String, size: Vector3, yaw := 0.0) -> Decal:
	var t := tex(tex_name)
	if t == null:
		return null
	var d := Decal.new()
	d.texture_albedo = t
	d.size = size
	parent.add_child(d)
	d.global_position = at
	match axis:
		"down":
			d.rotation.y = yaw
		"n":      # projects toward -Z (placed south of the wall)
			d.rotation_degrees = Vector3(90, 0, 0)
		"s":
			d.rotation_degrees = Vector3(-90, 0, 0)
		"w":      # toward -X
			d.rotation_degrees = Vector3(0, 0, -90)
		"e":
			d.rotation_degrees = Vector3(0, 0, 90)
	return d
