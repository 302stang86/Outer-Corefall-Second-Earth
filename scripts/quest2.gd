class_name Quest2
extends Node3D
# Quest 2: Making Do. Plant the field, pen the goat, repair the workbench, craft a first piece of gear.
# Then Shela becomes a companion. Built from the Act 1 story, Scene 5.

signal changed

const FT := 0.3048
const PLOT_COUNT := 6
const WALK := 3.4

var crater: Crater
var player: Player
var main: Node
var state := "off"          # off, start (get seeds), active, ready (talk to Shela), done
var seeds_given := false
var planted: Array = []     # plot indexes
var goat_penned := false
var bench_fixed := false
var jacket := false
var picked: Dictionary = {"plank": false, "vise": false, "bolts": false}

var _plots: Array = []      # {node, idx, sprout, grow}
var _pickups: Dictionary = {}
var _goat: Node3D
var _goat_model: Node3D
var _goat_state := "stray"
var _goat_home := Vector3.ZERO
var _goat_t := 0.0
var _sleeve_done := false
var _pen_gate := Vector3.ZERO
var _pen_center := Vector3.ZERO
var _bench_spot: Interactable
var _craft_spot: Interactable
var _bench_leg: Node3D

func setup(c: Crater, p: Player, m: Node) -> void:
	crater = c
	player = p
	main = m
	_build_pen()
	_build_plots()
	_build_goat()
	visible = true

# ------------------------------------------------------------------ build
func _g(p_ft: Vector2) -> Vector3:
	return crater.ground(p_ft)

func _box(pos: Vector3, size: Vector3, color: Color, solid := false) -> Node3D:
	return crater._box(pos, size, color, solid)

func _build_pen() -> void:
	var c := WorldData.SHELA_HOUSE_FT + Vector2(-10.0, 105.0)
	_pen_center = _g(c)
	var half := Vector2(14.0, 10.0) * FT
	var wood := Color(0.36, 0.26, 0.17)
	var h := 1.2
	for i in range(-4, 5):                      # north side with a gate gap in the middle
		if abs(i) <= 0:
			continue
		TwProps.tag(_box(_pen_center + Vector3(i * half.x / 4.0, 0, -half.y), Vector3(half.x / 4.2, h, 0.1), wood), "tw_pen_rail_h", Vector3(0, -h * 0.5, 0))
	for i in range(-4, 5):
		TwProps.tag(_box(_pen_center + Vector3(i * half.x / 4.0, 0, half.y), Vector3(half.x / 4.2, h, 0.1), wood), "tw_pen_rail_h", Vector3(0, -h * 0.5, 0))
	for j in range(-2, 3):
		TwProps.tag(_box(_pen_center + Vector3(-half.x, 0, j * half.y / 2.0), Vector3(0.1, h, half.y / 2.2), wood), "tw_pen_rail_v", Vector3(0, -h * 0.5, 0), PI * 0.5)
		TwProps.tag(_box(_pen_center + Vector3(half.x, 0, j * half.y / 2.0), Vector3(0.1, h, half.y / 2.2), wood), "tw_pen_rail_v", Vector3(0, -h * 0.5, 0), PI * 0.5)
	_pen_gate = _pen_center + Vector3(0, 0, -half.y - 1.0)

func _build_plots() -> void:
	var f := WorldData.FIELD_FT
	for i in PLOT_COUNT:
		var p := Vector2(f.x - 55.0 + float(i) * 22.0, f.y - 10.0)
		var it := Interactable.new()
		it.prompt = "Plant seeds"
		it.position = _g(p)
		it.one_shot = false
		_part(it, Vector3(0, 0.03, 0), Vector3(1.4, 0.06, 1.4), Color(0.2, 0.14, 0.09))
		TwProps.tag(it.get_child(it.get_child_count() - 1), "tw_plot", Vector3(0, -0.03, 0))
		it.on_interact = _plant.bind(i)
		add_child(it)
		_plots.append({"node": it, "idx": i, "sprout": null, "grow": 0.0})

func _build_goat() -> void:
	_goat = Node3D.new()
	_goat_home = _g(WorldData.SHELA_HOUSE_FT + Vector2(60.0, 130.0))
	_goat.position = _goat_home
	add_child(_goat)
	var gm := ModelUtil.spawn("goat", true)
	if gm == null:
		gm = ModelUtil.placeholder(Color(0.78, 0.72, 0.62))
	gm.scale = Vector3.ONE * 0.8
	_goat.add_child(gm)
	_goat_model = gm
	ModelUtil.play(gm, "Idle")
	var tag := Label3D.new()
	tag.text = "Stray goat"
	tag.font_size = 44
	tag.pixel_size = 0.004
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0, 1.6, 0)
	tag.modulate = Color(0.8, 0.95, 1.0)
	_goat.add_child(tag)

func _part(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)

func _spawn_pickup(key: String, prompt: String, pos: Vector3, color: Color) -> void:
	if picked.get(key, false) or _pickups.has(key):
		return
	var it := Interactable.new()
	it.prompt = prompt
	it.position = pos
	var pk := {"plank": ["item_plank", 0.9], "bolts": ["item_tin", 0.22], "vise": ["item_vise", 0.4]}
	var spec: Array = pk.get(key, [])
	if spec.is_empty() or not ItemModel.attach(it, spec[0], spec[1], 0.0):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.7, 0.18, 0.2) if key == "plank" else Vector3(0.4, 0.3, 0.3)
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color * 0.35
		mi.material_override = m
		mi.position.y = 0.15
		it.add_child(mi)
	var glow := OmniLight3D.new()
	glow.position.y = 0.6
	glow.omni_range = 3.0
	glow.light_energy = 0.6
	glow.light_color = color
	it.add_child(glow)
	it.on_interact = _take.bind(key)
	add_child(it)
	_pickups[key] = it

func _build_bench_spots() -> void:
	if _bench_spot != null:
		return
	var g := crater.bench_pos
	_bench_spot = Interactable.new()
	_bench_spot.prompt = "Repair the workbench"
	_bench_spot.one_shot = false
	_bench_spot.position = g + Vector3(0.0, 1.0, 0.0)
	_bench_spot.on_interact = _repair_bench
	add_child(_bench_spot)
	_craft_spot = Interactable.new()
	_craft_spot.prompt = "Craft a patched jacket"
	_craft_spot.one_shot = false
	_craft_spot.position = g + Vector3(0.0, 1.0, 0.0)
	_craft_spot.on_interact = _craft
	add_child(_craft_spot)
	_craft_spot.visible = false
	_craft_spot.remove_from_group("interactable")
	if bench_fixed:
		_apply_bench_fixed()

# ------------------------------------------------------------------ flow
func begin() -> void:
	state = "start"
	GameState.set_flag("q2", "start")
	_spawn_pickups()
	_build_bench_spots()
	changed.emit()

func _spawn_pickups() -> void:
	var h := WorldData.SHELA_HOUSE_FT
	_spawn_pickup("plank", "Take a sturdy plank", _g(h + Vector2(80.0, -60.0)), Color(0.6, 0.45, 0.25))
	_spawn_pickup("bolts", "Take a box of bolts", _g(Vector2(250.0, 250.0) + Vector2(14.0, 10.0)), Color(0.7, 0.7, 0.75))
	_spawn_pickup("vise", "Take the bench vise", crater.wreck_center + Vector3(-3.5, 0.2, 9.5), Color(0.5, 0.55, 0.65))

func give_seeds() -> void:
	if seeds_given:
		return
	seeds_given = true
	main.inventory["seed"] = PLOT_COUNT - planted.size()
	main.inventory["feed"] = 0 if goat_penned else 1
	state = "active"
	GameState.set_flag("q2", "active")
	main._say("Received: seeds and a bundle of goat feed", 5.0)
	main._refresh_slots()
	changed.emit()

func _plant(_p: Player, idx: int) -> void:
	if main.inventory.get("seed", 0) <= 0:
		main._say("You need seeds. Ask Shela.", 3.5)
		return
	main.inventory["seed"] -= 1
	planted.append(idx)
	_make_sprout(idx, false)
	main._refresh_slots()
	if planted.size() >= PLOT_COUNT:
		main._say("The field is planted. Crops grow quickly in rich soil. Come back later to harvest.", 7.0)
	else:
		main._say("Planted (%d of %d)" % [planted.size(), PLOT_COUNT], 2.5)
	changed.emit()

func _make_sprout(idx: int, grown: bool) -> void:
	var pl: Dictionary = _plots[idx]
	var it: Interactable = pl["node"]
	it.used = true
	it.remove_from_group("interactable")
	it.visible = true
	var s := Node3D.new()
	var stem := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.04
	cm.height = 0.9
	stem.mesh = cm
	stem.position.y = 0.45
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.7, 0.3)
	stem.material_override = m
	s.add_child(stem)
	for a in 3:
		var leaf := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.03, 0.14)
		leaf.mesh = bm
		leaf.material_override = m
		leaf.position = Vector3(0, 0.55 + a * 0.12, 0)
		leaf.rotation = Vector3(0.3, a * 2.1, 0)
		s.add_child(leaf)
	s.scale = Vector3.ONE if grown else Vector3.ONE * 0.12
	it.add_child(s)
	pl["sprout"] = s
	pl["grow"] = 1.0 if grown else 0.0

func _take(_p: Player, key: String) -> void:
	picked[key] = true
	var names := {"plank": "a sturdy plank (for the bench leg)", "vise": "a bench vise", "bolts": "a box of bolts"}
	main.inventory[key] = true
	main._say("Found: " + names[key], 4.0)
	changed.emit()

func _repair_bench(_p: Player) -> void:
	if bench_fixed:
		return
	var missing: Array = []
	if not main.inventory.get("plank", false): missing.append("a leg (a sturdy plank)")
	if not main.inventory.get("vise", false): missing.append("a vise (from the wreck)")
	if not main.inventory.get("bolts", false): missing.append("bolts (from the ruined houses)")
	if not missing.is_empty():
		main._say("Hurley built this bench out of a door and spite. It still needs: " + ", ".join(missing) + ".", 7.0)
		return
	main.inventory["plank"] = false
	main.inventory["vise"] = false
	main.inventory["bolts"] = false
	bench_fixed = true
	_apply_bench_fixed()
	main._say("The workbench is repaired. Crafting is unlocked.", 5.0)
	changed.emit()

func _apply_bench_fixed() -> void:
	# The new bench model is already whole and carries its own vise; the repair only unlocks crafting.
	_bench_spot.visible = false
	_bench_spot.remove_from_group("interactable")
	if not jacket:
		_craft_spot.visible = true
		_craft_spot.add_to_group("interactable")

func _craft(_p: Player) -> void:
	if jacket or not bench_fixed:
		return
	jacket = true
	main.inventory["jacket"] = true
	player.max_health += 20.0
	player.health += 20.0
	_craft_spot.visible = false
	_craft_spot.remove_from_group("interactable")
	main._say("Crafted: patched jacket (+20 health). Your first gear.", 6.0)
	changed.emit()

func tasks_done() -> bool:
	return seeds_given and planted.size() >= PLOT_COUNT and goat_penned and bench_fixed and jacket

func check_ready() -> void:
	if state == "active" and tasks_done():
		state = "ready"
		GameState.set_flag("q2", "ready")
		changed.emit()

func finish() -> void:
	state = "done"
	GameState.set_flag("q2", "done")
	changed.emit()

func objective_text() -> String:
	if state == "start":
		return "Quest 2: Making Do\nTalk to Shela about the farm. She has seeds."
	if state == "ready":
		return "Quest 2: Making Do\nEverything is done. Talk to Shela."
	var mark := func(ok: bool) -> String: return "[x] " if ok else "[ ] "
	var mats := 0
	for k in ["plank", "vise", "bolts"]:
		if picked[k] or bench_fixed:
			mats += 1
	return "Quest 2: Making Do\n%sPlant the field (%d of %d)\n%sGet the goat into the pen\n%sFind bench parts (%d of 3) and repair the workbench\n%sCraft a patched jacket" % [mark.call(planted.size() >= PLOT_COUNT), planted.size(), PLOT_COUNT, mark.call(goat_penned), mark.call(bench_fixed), mats, mark.call(jacket)]

func markers() -> Array:
	var m: Array = []
	if state == "start" or state == "ready":
		m.append(crater.shela.global_position)
		return m
	if state != "active":
		return m
	if planted.size() < PLOT_COUNT:
		m.append(_g(WorldData.FIELD_FT))
	if not goat_penned:
		m.append(_goat.global_position)
	if not bench_fixed:
		for k in _pickups:
			if not picked[k]:
				m.append(_pickups[k].global_position)
		if picked["plank"] and picked["vise"] and picked["bolts"]:
			m.append(crater.shed_center)
	elif not jacket:
		m.append(crater.shed_center)
	return m

# ------------------------------------------------------------------ frame
func _process(delta: float) -> void:
	if player == null:
		return
	for pl in _plots:
		if pl["sprout"] != null and pl["grow"] < 1.0:
			pl["grow"] = min(pl["grow"] + delta / 45.0, 1.0)
			pl["sprout"].scale = Vector3.ONE * lerp(0.12, 1.0, pl["grow"])
	_goat_step(delta)

func _goat_step(delta: float) -> void:
	if _goat == null:
		return
	var pp := player.global_position
	var gp := _goat.global_position
	var to := pp - gp
	to.y = 0.0
	var d := to.length()
	var move := Vector3.ZERO
	var speed := 0.0
	match _goat_state:
		"stray":
			if state == "off" or state == "start":
				return
			if d < 1.6 and not _sleeve_done:
				_sleeve_done = true
				main._say("The goat steps back, steps forward, and eats part of your sleeve.", 6.0)
			if main.inventory.get("feed", 0) > 0 and d < 14.0:
				_goat_state = "follow"
				main._say("The goat spots the feed and trots after you. Lead her to the pen gate.", 6.0)
			elif d < 5.0 and (gp - _goat_home).length() < 22.0:
				move = -to.normalized()
				speed = 2.6
		"follow":
			if d > 2.2:
				move = to.normalized()
				speed = WALK if d < 25.0 else 5.5
			var gate := _pen_gate - gp
			gate.y = 0.0
			if gate.length() < 3.2:
				_goat_state = "penned"
				goat_penned = true
				main.inventory["feed"] = 0
				_goat.position = _pen_center + Vector3(1.2, 0, 0.8)
				_goat.position.y = crater.terrain.height_at(_goat.position.x, _goat.position.z)
				main._say("The goat walks into the pen like it was her idea.", 6.0)
				main._refresh_slots()
				changed.emit()
				return
		"penned":
			if _goat_model != null:
				ModelUtil.play(_goat_model, "Idle")
			return
	if _goat_model != null:
		ModelUtil.play(_goat_model, ("Run" if speed > 4.0 else "Walk") if speed > 0.0 else "Idle")
	if speed > 0.0:
		_goat.global_position += move * speed * delta
		_goat.global_position.y = crater.terrain.height_at(_goat.global_position.x, _goat.global_position.z)
		_goat.rotation.y = lerp_angle(_goat.rotation.y, atan2(move.x, move.z), 8.0 * delta)

# ------------------------------------------------------------------ save and load
func save_state() -> Dictionary:
	return {"state": state, "seeds_given": seeds_given, "planted": planted, "goat_penned": goat_penned,
		"bench_fixed": bench_fixed, "jacket": jacket, "picked": picked}

func restore(d: Dictionary) -> void:
	state = String(d.get("state", "off"))
	if state == "off":
		return
	seeds_given = bool(d.get("seeds_given", false))
	goat_penned = bool(d.get("goat_penned", false))
	bench_fixed = bool(d.get("bench_fixed", false))
	jacket = bool(d.get("jacket", false))
	var pk: Dictionary = d.get("picked", {})
	for k in picked:
		picked[k] = bool(pk.get(k, false))
	_spawn_pickups()
	_build_bench_spots()
	for i in d.get("planted", []):
		planted.append(int(i))
		_make_sprout(int(i), true)
	if goat_penned:
		_goat_state = "penned"
		_goat.position = _pen_center + Vector3(1.2, 0, 0.8)
		_goat.position.y = crater.terrain.height_at(_goat.position.x, _goat.position.z)
	if jacket:
		player.max_health += 20.0
	for k in picked:
		if picked[k] and _pickups.has(k):
			_pickups[k].visible = false
			_pickups[k].remove_from_group("interactable")
