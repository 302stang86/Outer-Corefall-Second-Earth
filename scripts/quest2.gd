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
var planted: Array = []     # planted slot ids (see _slot_id)
var goat_penned := false
var bench_fixed := false
var jacket := false
var picked: Dictionary = {"plank": false, "vise": false, "bolts": false}

var _sprouts: Array = []    # {node, grow}
var _plant_spot: Interactable          # the one planting prompt; it moves to the nearest free spot in front of the player while in the field
var _spot_on := false
var _planted_set: Dictionary = {}      # slot id -> true
var _pickups: Dictionary = {}
# The herd: GOAT_COUNT goats, built hidden when the world is made (so the painted look covers them) and shown only once Shela has handed over
# the seeds and goat feed, which is when the gather-the-goats task starts. Each is {node, model, state, home, target, pause, idx}.
const GOAT_COUNT := 3
const GOAT_SPOTS := [Vector2(60, 130), Vector2(76, 118), Vector2(48, 144)]      # feet from Shela's house
const PEN_SPOTS := [Vector2(1.2, 0.8), Vector2(-1.6, -0.5), Vector2(0.4, -1.7)]  # metres from the pen centre
var _goats: Array = []
var _goats_in := 0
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
	_build_goats()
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

# The whole field can be planted: planting spots sit on every row crest, one every 2.5 ft along 34 rows (a ridge every 4 ft). Nothing is drawn for
# them. While the player stands in the field one prompt follows to the nearest free spot in front of them. Each seed plants one spot.
const SLOT_DX := 2.5
const SLOT_COLS := 79
const ROW_MIN := -14
const ROW_MAX := 19

func _crest_z() -> float:
	return WorldData.FIELD_FT.y - 10.0

func _slot_x0() -> float:
	return WorldData.FIELD_FT.x - 97.0

func _slot_id(col: int, row: int) -> int:
	return (row + 100) * 1000 + col

func _slot_ft(col: int, row: int) -> Vector2:
	return Vector2(_slot_x0() + float(col) * SLOT_DX, _crest_z() + float(row) * Crater.FIELD_ROW_FT)

func _slot_pos(col: int, row: int) -> Vector3:
	var p := _slot_ft(col, row)
	var m := Vector2(p.x, p.y) * FT
	return Vector3(m.x, crater.terrain.height_at(m.x, m.y) + 0.05 + Crater.FIELD_RIDGE_M * 0.9, m.y)

func _build_plots() -> void:
	_plant_spot = Interactable.new()
	_plant_spot.prompt = "Plant seeds"
	_plant_spot.one_shot = false
	_plant_spot.on_interact = _plant_here
	add_child(_plant_spot)
	_plant_spot.remove_from_group("interactable")

# Nearest free spot to the point just in front of the player, or Vector2i(-1, 0) when none is close enough.
func _spot_near_player() -> Vector2i:
	var f := WorldData.FIELD_FT
	var half := WorldData.FIELD_SIZE_FT * 0.5
	var pf := Vector2(player.global_position.x, player.global_position.z) / FT
	if absf(pf.x - f.x) > half.x + 3.0 or absf(pf.y - f.y) > half.y + 3.0:
		return Vector2i(-1, 0)
	var ahead := Vector2(-sin(player.yaw), -cos(player.yaw)) * 0.8 / FT
	var tp := pf + ahead
	var c0 := roundi((tp.x - _slot_x0()) / SLOT_DX)
	var r0 := roundi((tp.y - _crest_z()) / Crater.FIELD_ROW_FT)
	var best := Vector2i(-1, 0)
	var best_d := 1.9
	for dc in range(-1, 2):
		for dr in range(-1, 2):
			var col := c0 + dc
			var row := r0 + dr
			if col < 0 or col >= SLOT_COLS or row < ROW_MIN or row > ROW_MAX or _planted_set.has(_slot_id(col, row)):
				continue
			var sp := _slot_ft(col, row) * FT
			var d := Vector2(player.global_position.x, player.global_position.z).distance_to(sp)
			var dt := (Vector2(tp.x, tp.y) * FT).distance_to(sp)
			if d < best_d and dt < 1.6:
				best_d = d
				best = Vector2i(col, row)
	return best

func _update_plant_spot() -> void:
	var want := false
	if seeds_given and (state == "active" or state == "ready" or state == "done"):
		var sp := _spot_near_player()
		if sp.x >= 0:
			_plant_spot.global_position = _slot_pos(sp.x, sp.y)
			_plant_spot.set_meta("slot", sp)
			want = true
	if want != _spot_on:
		_spot_on = want
		if want:
			_plant_spot.add_to_group("interactable")
		else:
			_plant_spot.remove_from_group("interactable")

func _build_goats() -> void:
	for i in GOAT_COUNT:
		var n := Node3D.new()
		var home := _g(WorldData.SHELA_HOUSE_FT + (GOAT_SPOTS[i] as Vector2))
		n.position = home
		n.rotation.y = float(i) * 2.1
		n.visible = false                    # nobody sees the goats before the gather task starts
		add_child(n)
		var gm := ModelUtil.spawn("goat", true)
		if gm == null:
			gm = ModelUtil.placeholder(Color(0.78, 0.72, 0.62))
		gm.scale = Vector3.ONE * 0.8
		n.add_child(gm)
		ModelUtil.play(gm, "Idle")
		var tag := Label3D.new()
		tag.text = "Stray goat"
		tag.font_size = 44
		tag.pixel_size = 0.004
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0, 1.6, 0)
		tag.modulate = Color(0.8, 0.95, 1.0)
		n.add_child(tag)
		_goats.append({"node": n, "model": gm, "state": "stray", "home": home, "target": home, "pause": randf_range(0.5, 4.0), "idx": i, "tag": tag})

func _show_goats() -> void:
	for g in _goats:
		(g["node"] as Node3D).visible = true

func _pen_pos(i: int) -> Vector3:
	var o: Vector2 = PEN_SPOTS[i]
	var p := _pen_center + Vector3(o.x, 0, o.y)
	p.y = crater.terrain.height_at(p.x, p.z)
	return p

func _pen_goat(g: Dictionary) -> void:
	g["state"] = "penned"
	(g["node"] as Node3D).position = _pen_pos(int(g["idx"]))
	(g["tag"] as Label3D).visible = false
	ModelUtil.play(g["model"], "Idle")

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
	main.inventory["feed"] = 0 if goat_penned else 1      # one bundle draws every stray goat within reach
	state = "active"
	GameState.set_flag("q2", "active")
	_show_goats()
	main._say("Received: seeds and a bundle of goat feed. The goats are out on the pasture.", 5.0)
	main._refresh_slots()
	changed.emit()

func _plant_here(_p: Player) -> void:
	if not _plant_spot.has_meta("slot"):
		return
	var sp: Vector2i = _plant_spot.get_meta("slot")
	var id := _slot_id(sp.x, sp.y)
	if _planted_set.has(id):
		return
	if main.inventory.get("seed", 0) <= 0:
		main._say("You need seeds. Ask Shela.", 3.5)
		return
	main.inventory["seed"] -= 1
	planted.append(id)
	_planted_set[id] = true
	_make_sprout(id, false)
	_spot_on = false                       # this spot is taken: the next frame picks another one
	_plant_spot.remove_from_group("interactable")
	main._refresh_slots()
	if planted.size() == PLOT_COUNT:
		main._say("The field is planted. Crops grow quickly in rich soil. Come back later to harvest.", 7.0)
	else:
		main._say("Planted (%d)" % planted.size(), 2.5)
	changed.emit()

func _make_sprout(id: int, grown: bool) -> void:
	var s := Node3D.new()
	add_child(s)
	s.position = _slot_pos(id % 1000, int(id / 1000) - 100)
	# Test World only for now: the painted crop plant (grows by scaling, base at the origin). The real game keeps the old shape until approved.
	var plant: Node3D = ModelUtil.spawn("tw_crop_plant_v1")      # painted plant (approved: stylized props go in the real game, Mitchell Dec 29)
	if plant != null:
		s.add_child(plant)
		s.scale = Vector3.ONE if grown else Vector3.ONE * 0.12
		_sprouts.append({"node": s, "grow": 1.0 if grown else 0.0})
		return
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
	_sprouts.append({"node": s, "grow": 1.0 if grown else 0.0})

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
	return "Quest 2: Making Do\n%sPlant the field (%d of %d, more is fine)\n%sGet the goats into the pen (%d of %d)\n%sFind bench parts (%d of 3) and repair the workbench\n%sCraft a patched jacket" % [mark.call(planted.size() >= PLOT_COUNT), mini(planted.size(), PLOT_COUNT), PLOT_COUNT, mark.call(goat_penned), _goats_in, GOAT_COUNT, mark.call(bench_fixed), mats, mark.call(jacket)]

func markers() -> Array:
	var m: Array = []
	if state == "start" or state == "ready":
		m.append(crater.shela.global_position)
		return m
	if state != "active":
		return m
	if planted.size() < PLOT_COUNT:
		m.append(_g(WorldData.FIELD_FT))
	for g in _goats:
		if g["state"] != "penned":
			m.append((g["node"] as Node3D).global_position)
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
	for pl in _sprouts:
		if pl["grow"] < 1.0:
			pl["grow"] = min(pl["grow"] + delta / 45.0, 1.0)
			(pl["node"] as Node3D).scale = Vector3.ONE * lerp(0.12, 1.0, pl["grow"])
	_update_plant_spot()
	_goat_step(delta)

func _goat_step(delta: float) -> void:
	if _goats.is_empty() or not seeds_given:
		return
	var pp := player.global_position
	var fed: bool = main.inventory.get("feed", 0) > 0
	for g in _goats:
		var node: Node3D = g["node"]
		var gp := node.global_position
		var to := pp - gp
		to.y = 0.0
		var d := to.length()
		var move := Vector3.ZERO
		var speed := 0.0
		match String(g["state"]):
			"stray":
				if d < 1.6 and not _sleeve_done:
					_sleeve_done = true
					main._say("A goat steps back, steps forward, and eats part of your sleeve.", 6.0)
				if fed and d < 14.0:
					g["state"] = "follow"
					(g["tag"] as Label3D).text = "Goat"
					main._say("The goats spot the feed and trot after you. Lead them to the pen gate.", 6.0)
				elif d < 5.0 and (gp - (g["home"] as Vector3)).length() < 22.0:
					move = -to.normalized()                      # shy of strangers: backs away while there is room
					speed = 2.6
				else:
					# idle grazing: wander to a point near home, stop, look about, go again
					g["pause"] = float(g["pause"]) - delta
					var tg: Vector3 = g["target"]
					var rest := tg - gp
					rest.y = 0.0
					if rest.length() > 0.6 and float(g["pause"]) <= 0.0:
						move = rest.normalized()
						speed = 1.0
					elif float(g["pause"]) <= 0.0:
						g["pause"] = randf_range(3.0, 9.0)
						var a := randf() * TAU
						var r := randf_range(2.0, 7.0)
						g["target"] = (g["home"] as Vector3) + Vector3(cos(a) * r, 0, sin(a) * r)
			"follow":
				var keep := 2.2 + 1.2 * float(g["idx"])            # trail behind in a loose line instead of piling up
				if d > keep:
					move = to.normalized()
					speed = WALK if d < 25.0 else 5.5
				var gate := _pen_gate - gp
				gate.y = 0.0
				if gate.length() < 3.2:
					_pen_goat(g)
					_goats_in += 1
					if _goats_in >= GOAT_COUNT:
						goat_penned = true
						main.inventory["feed"] = 0
						main._say("The last goat walks into the pen like it was her idea.", 6.0)
						main._refresh_slots()
					else:
						main._say("Goats penned: %d of %d" % [_goats_in, GOAT_COUNT], 4.0)
					changed.emit()
					continue
			"penned":
				continue
		var model: Node3D = g["model"]
		ModelUtil.play(model, ("Run" if speed > 4.0 else "Walk") if speed > 0.0 else "Idle")
		if speed > 0.0:
			node.global_position += move * speed * delta
			node.global_position.y = crater.terrain.height_at(node.global_position.x, node.global_position.z)
			node.rotation.y = lerp_angle(node.rotation.y, atan2(move.x, move.z), 8.0 * delta)

# ------------------------------------------------------------------ save and load
func save_state() -> Dictionary:
	return {"state": state, "seeds_given": seeds_given, "planted": planted, "goat_penned": goat_penned, "goats_in": _goats_in,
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
		var id := int(i)
		if id < 1000:
			# an older save: the six original planting spots, now rows 0 .. 5 of column 40 and up near that spot
			var of := Vector2(WorldData.FIELD_FT.x - 55.0 + float(id) * 22.0, _crest_z())
			id = _slot_id(clampi(roundi((of.x - _slot_x0()) / SLOT_DX), 0, SLOT_COLS - 1), 0)
		if _planted_set.has(id):
			continue
		planted.append(id)
		_planted_set[id] = true
		_make_sprout(id, true)
	if seeds_given:
		_show_goats()
		var inside := GOAT_COUNT if goat_penned else clampi(int(d.get("goats_in", 0)), 0, GOAT_COUNT)
		for i in inside:
			_pen_goat(_goats[i])
		_goats_in = inside
	if jacket:
		player.max_health += 20.0
	for k in picked:
		if picked[k] and _pickups.has(k):
			_pickups[k].visible = false
			_pickups[k].remove_from_group("interactable")
