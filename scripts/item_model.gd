class_name ItemModel
extends RefCounted
# Puts a library model on a pickup: scaled so its longest side is `target` meters, centered, bottom at `base_y`.

static func _aabb(n: Node, xf: Transform3D, acc: Array) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var box := xf * mi.transform * mi.get_aabb()
		acc.append(box)
	for c in n.get_children():
		if c is Node3D:
			_aabb(c, xf * (n as Node3D).transform if n is Node3D else xf, acc)

static func attach(parent: Node3D, model_name: String, target: float, base_y := -0.3, yaw := 0.0) -> bool:
	var m := ModelUtil.spawn(model_name)
	if m == null:
		return false
	var boxes: Array = []
	for c in m.get_children():
		if c is Node3D:
			_aabb(c, m.transform, boxes)
	if m is MeshInstance3D:
		boxes.append((m as MeshInstance3D).get_aabb())
	if boxes.is_empty():
		parent.add_child(m)
		return true
	var all: AABB = boxes[0]
	for b in boxes:
		all = all.merge(b)
	var mx := maxf(all.size.x, maxf(all.size.y, all.size.z))
	if mx <= 0.0001:
		return false
	var s := target / mx
	m.scale = Vector3(s, s, s)
	var ctr := all.get_center()
	m.position = Vector3(-ctr.x * s, base_y - all.position.y * s, -ctr.z * s)
	m.rotation.y = yaw
	parent.add_child(m)
	return true
