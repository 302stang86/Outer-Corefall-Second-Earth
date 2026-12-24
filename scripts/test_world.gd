class_name TestWorld
extends Node3D
# A small flat field-test area, reached from New Game > Test World. It hangs high above the crater (the crater is hidden
# and switched off while you are here) so nothing in the real game is touched. It holds a few of the real buildings on
# flat ground so we can compare frame rate, looks and (later) the new painted versions side by side.
# Nothing here is saved.

const HALF := 120.0                    # the pad is 240 m square
const HEIGHT := 700.0                  # metres above the crater floor
var spawn_point := Vector3.ZERO

# [model, boxes, lights, x, z, yaw]
func _buildings() -> Array:
	return [
		["bld_house_a", HouseALayout.BOXES, HouseALayout.LIGHTS, -60.0, -40.0, 0.0],
		["bld_house_b", HouseBLayout.BOXES, HouseBLayout.LIGHTS, -20.0, -40.0, 0.0],
		["bld_house_c", HouseCLayout.BOXES, HouseCLayout.LIGHTS, 20.0, -40.0, 0.0],
		["bld_shed", ShedLayout.BOXES, ShedLayout.LIGHTS, 55.0, -40.0, 0.0],
		["bld_shop", ShopLayout.BOXES, ShopLayout.LIGHTS, 0.0, -80.0, 0.0],
	]

func build() -> void:
	position = Vector3(0.0, HEIGHT, 0.0)
	# ground: one flat slab with the dirt picture, drawn with triplanar texturing so it needs no UVs
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(HALF * 2.0, 2.0, HALF * 2.0)
	cs.shape = box
	cs.position = Vector3(0, -1.0, 0)
	body.add_child(cs)
	add_child(body)
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(HALF * 2.0, HALF * 2.0)
	var mat := StandardMaterial3D.new()
	var tex := load("res://assets/textures/ground_dirt.webp") as Texture2D
	if tex != null:
		mat.albedo_texture = tex
	else:
		mat.albedo_color = Color(0.35, 0.27, 0.18)
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.15, 0.15, 0.15)
	mat.roughness = 1.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# invisible fence around the pad so nobody walks off the edge
	for s in [[0.0, HALF, HALF * 2.0, 0.5], [0.0, -HALF, HALF * 2.0, 0.5], [HALF, 0.0, 0.5, HALF * 2.0], [-HALF, 0.0, 0.5, HALF * 2.0]]:
		var wb := StaticBody3D.new()
		var wc := CollisionShape3D.new()
		var ws := BoxShape3D.new()
		ws.size = Vector3(s[2], 10.0, s[3])
		wc.shape = ws
		wc.position = Vector3(s[0], 5.0, s[1])
		wb.add_child(wc)
		add_child(wb)
	for b in _buildings():
		_building(b[0], b[1], b[2], Vector3(b[3], 0.0, b[4]), b[5])
	spawn_point = global_position + Vector3(0.0, 0.8, 30.0)

func _building(model_name: String, boxes: Array, lights: Array, at: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	add_child(root)
	var model := ModelUtil.spawn(model_name)
	if model != null:
		ModelUtil.soften_metal(model)
		root.add_child(model)
	# collision only (the boxes come from the building pipeline), same as in the crater
	var body := StaticBody3D.new()
	for bx in boxes:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(bx[3], bx[4], bx[5])
		c.shape = s
		c.position = Vector3(bx[0], bx[1], bx[2])
		c.rotation.y = bx[6]
		body.add_child(c)
	root.add_child(body)
	for lt in lights:
		var rl := OmniLight3D.new()
		rl.position = Vector3(lt[0], lt[1], lt[2])
		rl.omni_range = lt[3]
		rl.light_energy = lt[4]
		rl.light_color = Color(1.0, 0.88, 0.68)
		rl.shadow_enabled = false
		root.add_child(rl)
