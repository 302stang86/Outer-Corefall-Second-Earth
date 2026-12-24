class_name GrassField
extends Node3D
# Grass clumps drawn around the player only (keeps the frame rate up). Each clump position comes from a
# hash of its grid cell, so the grass stays in the same place and does not pop when the patch moves.

const RADIUS_M := 30.0
const SPACING_M := 0.42
const REBUILD_DIST_M := 7.0

var terrain: Terrain
var target: Node3D
var _mm_near: MultiMeshInstance3D
var _last := Vector3(1e9, 0.0, 1e9)

func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = GroundLook.clump(6, 2, 0.012)
	mm.instance_count = 0
	_mm_near = MultiMeshInstance3D.new()
	_mm_near.multimesh = mm
	_mm_near.material_override = GroundLook.grass_material()
	_mm_near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mm_near)

func _hash(x: int, z: int, salt: int) -> float:
	var h := (x * 73856093) ^ (z * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFFFF) / 65535.0

func _process(_delta: float) -> void:
	if target == null or terrain == null:
		return
	var p := target.global_position
	GroundLook.grass_material().set_shader_parameter("walker_pos", p)
	if Vector2(p.x - _last.x, p.z - _last.z).length() > REBUILD_DIST_M:
		_last = p
		_rebuild(p)

func _rebuild(center: Vector3) -> void:
	var data := PackedFloat32Array()
	var count := 0
	var x0 := int(floor((center.x - RADIUS_M) / SPACING_M))
	var x1 := int(ceil((center.x + RADIUS_M) / SPACING_M))
	var z0 := int(floor((center.z - RADIUS_M) / SPACING_M))
	var z1 := int(ceil((center.z + RADIUS_M) / SPACING_M))
	for gz in range(z0, z1 + 1):
		for gx in range(x0, x1 + 1):
			var x := (gx + _hash(gx, gz, 1)) * SPACING_M
			var z := (gz + _hash(gx, gz, 2)) * SPACING_M
			var dx := x - center.x
			var dz := z - center.z
			var d2 := dx * dx + dz * dz
			if d2 > RADIUS_M * RADIUS_M:
				continue
			# Thin out with distance so the edge of the patch fades away.
			var keep := 1.0 - smoothstep(0.35, 1.0, sqrt(d2) / RADIUS_M)
			if _hash(gx, gz, 3) > keep:
				continue
			if not terrain.grass_ok(x, z):
				continue
			var y := terrain.height_at(x, z) - 0.03
			var tall := (0.16 + 0.24 * _hash(gx, gz, 4)) * (0.6 + 0.8 * terrain.grass_patch(x, z))
			var yaw := _hash(gx, gz, 5) * TAU
			var b := Basis(Vector3.UP, yaw).scaled(Vector3(0.9, tall, 0.9))
			data.append_array(PackedFloat32Array([
				b.x.x, b.y.x, b.z.x, x, b.x.y, b.y.y, b.z.y, y, b.x.z, b.y.z, b.z.z, z,
				terrain.grass_patch(x, z), _hash(gx, gz, 6), 0.0, 0.0]))
			count += 1
	var mm := _mm_near.multimesh
	mm.instance_count = count
	mm.buffer = data
