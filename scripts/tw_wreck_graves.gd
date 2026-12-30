extends RefCounted
# Test World only: the crew who died in the crash are buried beside the wreck. Three fresh dirt mounds, side by side, with no headstones.
# The three covered bodies the wreck used to show are removed. Mound models come from the asset builder (CB-assetslow library/cemetery).
# Spots are in feet, relative to the wreck centre (WorldData.WRECK_FT); the wreck is hull-local +z toward the south.

const FT := 0.3048
const SPOTS := [Vector2(-34.0, 30.0), Vector2(-27.5, 31.5), Vector2(-21.0, 33.0)]
const YAWS := [0.12, -0.05, 0.08]
const _Paint = preload("res://scripts/tw_burn_paint.gd")
const OFFSETS := [Vector3(0.0, 0.0, 0.0), Vector3(0.37, 0.61, 0.0), Vector3(0.72, 0.19, 0.0)]      # slides the soil picture so the three mounds do not look cloned

static func build(crater: Crater) -> void:
	for b in crater.covered_bodies:
		if is_instance_valid(b):
			(b as Node).queue_free()
	crater.covered_bodies.clear()
	var root := Node3D.new()
	root.name = "WreckGraves"
	crater.add_child(root)
	var i := 0
	for off in SPOTS:
		var m := ModelUtil.spawn("tw_grave_mound_%s_v1" % ["a", "b", "c"][i % 3])
		var p: Vector2 = WorldData.WRECK_FT + off
		if m != null:
			m.position = crater.ground(p)
			m.rotation.y = float(YAWS[i])
			root.add_child(m)
			_Paint.paint(m, {"grave_earth": "fresh_grave_soil"}, 1.0, false, Color(0.95, 0.93, 0.9), OFFSETS[i % 3])
		i += 1
