class_name ModelUtil
extends RefCounted
# Loads your exported GLB files by name from res://assets/models/.
# If a file is missing, the caller gets null and shows a simple placeholder shape instead.
# It tries "<name>_lod1.glb" first (the lighter copy), then "<name>.glb".

const MODEL_DIR := "res://assets/models/"
const LOOPING := ["idle", "walk", "run", "crouch", "crouchwalk", "climb", "talk", "sitidle", "meleeready", "aimidle", "push"]

# Buildings reflect the bright procedural sky like mirrors when their metal is left at full strength
# (the sheet walls look like crumpled foil). This tones the metal and the shine down.
static func soften_metal(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				var sm := mat as StandardMaterial3D
				sm.metallic = minf(sm.metallic, 0.3)
				sm.metallic_specular = 0.3
				sm.roughness = maxf(sm.roughness, 0.9)

static func spawn(model_name: String, prefer_lod: bool = false) -> Node3D:
	# Characters use the full-detail file (the light copy can show holes in clothing).
	# Animals and crowds can pass prefer_lod = true. A missing file falls back to the other kind.
	var alt := model_name.replace("-", "_")
	var full: Array = [MODEL_DIR + model_name + ".glb", MODEL_DIR + alt + ".glb", MODEL_DIR + model_name.capitalize() + ".glb"]
	var light: Array = [MODEL_DIR + alt + "_lod1.glb", MODEL_DIR + model_name + "_lod1.glb"]
	var candidates: Array = (light + full) if prefer_lod else (full + light)
	for path in candidates:
		if ResourceLoader.exists(path):
			var res = load(path)
			if res is PackedScene:
				var node: Node = res.instantiate()
				if node is Node3D:
					_prepare(node)
					return node
				node.queue_free()
	return null

# Bare skin sits on the same surface as the clothes on some exported bodies, so the two flicker
# ("see-through" shirts and trousers). This draws plain skin a few millimeters inside the body.
const SKIN_SHADER := "shader_type spatial;
uniform vec4 albedo : source_color = vec4(0.55, 0.3, 0.2, 1.0);
uniform float push = 0.006;
uniform float neck_y = 1.5;
uniform float neck_fade = 0.07;
varying vec3 vcol;
void vertex() {
	vcol = COLOR.rgb;
	VERTEX -= NORMAL * push * (1.0 - smoothstep(neck_y, neck_y + neck_fade, VERTEX.y));
}
void fragment() { ALBEDO = albedo.rgb * vcol; ROUGHNESS = 0.75; }
"
static var _skin_shader: Shader

static func _is_bare_skin(mat: BaseMaterial3D) -> bool:
	var c := mat.albedo_color
	return mat.albedo_texture == null and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
		and c.r > 0.5 and c.r < 0.95 and c.r > c.g * 1.1 and c.g > c.b * 1.1

static func _prepare(root: Node) -> void:
	if _skin_shader == null:
		_skin_shader = Shader.new()
		_skin_shader.code = SKIN_SHADER
	var skinned := root.find_children("*", "Skeleton3D", true, false).size() > 0      # only bodies get the skin fix, never props
	# Paint colors on hair and clothing use vertex colors.
	for item in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = item.mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var mat = item.get_active_material(s)
			if skinned and mat is BaseMaterial3D and _is_bare_skin(mat):
				var sm := ShaderMaterial.new()
				sm.shader = _skin_shader
				sm.set_shader_parameter("albedo", mat.albedo_color)
				# Only the body is pushed in. The head stays untouched so eyes and lips keep their shape.
				var box: AABB = item.get_aabb()
				sm.set_shader_parameter("push", box.size.y * 0.0033)
				sm.set_shader_parameter("neck_y", box.position.y + box.size.y * 0.80)
				sm.set_shader_parameter("neck_fade", box.size.y * 0.035)
				item.set_surface_override_material(s, sm)
				continue
			if mat is BaseMaterial3D:
				var arrays: Array = mesh.surface_get_arrays(s)
				if arrays[Mesh.ARRAY_COLOR] != null:
					var copy: BaseMaterial3D = mat.duplicate()
					copy.vertex_color_use_as_albedo = true
					item.set_surface_override_material(s, copy)
	# Make looping clips repeat.
	for ap in root.find_children("*", "AnimationPlayer", true, false):
		for clip in ap.get_animation_list():
			var key := String(clip).to_lower().replace("_", "").replace(" ", "")
			for l in LOOPING:
				if key.ends_with(l):
					ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR

static func find_player(root: Node) -> AnimationPlayer:
	var list := root.find_children("*", "AnimationPlayer", true, false)
	if list.size() > 0:
		return list[0]
	return null

# Plays the clip for an action. Exact name match comes first so "Walk" never picks "Crouch walk".
static func play(root: Node, wanted: String, speed: float = 1.0) -> bool:
	if root == null:
		return false
	var ap := find_player(root)
	if ap == null:
		return false
	var w := wanted.to_lower().replace("_", "").replace(" ", "")
	var names: Array = [w]
	if w == "crouch":
		names.append("crouchidle")
	var found := ""
	for clip in ap.get_animation_list():
		var key := String(clip).to_lower().replace("_", "").replace(" ", "")
		if key in names:
			found = String(clip)
			break
	if found == "":
		for clip in ap.get_animation_list():
			var key2 := String(clip).to_lower().replace("_", "").replace(" ", "")
			if key2.ends_with(w) and (w.begins_with("crouch") or not key2.contains("crouch")):
				found = String(clip)
				break
	if found != "" and ap.current_animation != found:
		ap.play(found, 0.15, speed)
	return found != ""

static func placeholder(color: Color, height: float = 1.8) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.35
	cap.height = height
	m.mesh = cap
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	m.position.y = height * 0.5
	return m
