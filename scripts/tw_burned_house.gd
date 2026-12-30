extends Node3D
# Test World only: the burned-out house you can walk into (Tobias's photo quest).
# It takes the place of one of the east ruins' boarded homes. The shell is the same model as Shela's house (walls, roof, rooms and furniture
# come from the building pipeline), darkened and charred, with no lamps lit, an open front doorway and a boarded kitchen door.
# Three things can be searched:
#   the bedroom dresser (the photo, plus the Common ring), a footlocker where the living room table used to be (Common gloves),
#   and a medical case in the back room. Container models come from the asset builder (CB-assetslow library/storage).
# Painted look: ChatGPT's burnt set (handoff/act1_painted_props, textures in assets/textures/test_world/act1_burned) via tw_burn_paint.gd. Not run in Godot yet.

const FT := 0.3048
const _RuinHomes = preload("res://scripts/tw_ruin_homes.gd")
const DRESSER_AT := Vector3(-7.0, 0.0, -1.3)          # the low dresser in the first bedroom, metres from the house centre (same spot as Shela's wardrobe)
const FOOTLOCKER_TRY := [Vector3(4.9, 0.0, 3.0), Vector3(5.2, 0.0, 2.2), Vector3(4.4, 0.0, 3.6)]
const MEDCASE_TRY := [Vector3(-7.4, 0.0, 3.6), Vector3(-6.4, 0.0, 3.8), Vector3(-5.2, 0.0, 4.2), Vector3(3.0, 0.0, -3.4)]
const RING := "knotted_minimalist_rose_gold_ring"      # Common
const GLOVES := "canvas_utility_work_gloves"           # Common
const CHAR := Color(0.2, 0.18, 0.17)
const _Paint = preload("res://scripts/tw_burn_paint.gd")
# ChatGPT's painted burnt set (handoff/act1_painted_props). House material names come from the GLB; roles were matched by how each picture looks.
const HOUSE_MAP := {"concrete": "burned_floor", "tile": "burned_floor", "brick": "burned_brick", "vinyl_a": "burned_plaster", "vinyl_b": "burned_plaster",
	"plaster_in": "burned_plaster", "metal_gray": "burned_roof_metal", "metal_rust": "burned_rust_metal", "wood_gray": "burned_wood",
	"fabric_a": "burned_fabric", "fabric_b": "burned_fabric",
	"sideboard": "burned_wood", "sideboard2": "burned_wood", "cabinetHigh": "burned_wood", "cabinetLow": "burned_wood", "cabinetSink": "burned_wood",
	"bookshelf": "burned_wood", "table3": "burned_wood", "table2": "burned_wood", "tableSmall2": "burned_wood", "tableSmall3": "burned_wood",
	"chair4": "burned_wood", "bed3": "burned_fabric", "couchBig": "burned_fabric", "couchSmall": "burned_fabric"}
const ROOF_MAP := {"metal_gray": "burned_roof_metal", "plaster_in": "burned_ceiling", "metal_rust": "burned_rust_metal"}
const FOOT_MAP := {"w_brown": "burned_rust_metal", "w_dark": "burned_fabric", "darksteel": "burned_darksteel", "steel": "burned_roof_metal"}
const CASE_MAP := {"slate": "burned_medical_slate", "trimorange": "burned_medical_trim", "ivory": "burned_medical_ivory", "darksteel": "burned_darksteel",
	"steel": "burned_roof_metal", "gunmetal": "burned_darksteel", "black": "burned_darksteel"}

var main: Node
var crater: Crater
var gear: Node
var center := Vector3.ZERO
var lot_ft := Vector2.ZERO
var photo_taken := false

static func spawn(m: Node, c: Crater, homes: Array, g: Node) -> Node3D:
	var n = load("res://scripts/tw_burned_house.gd").new()
	n.main = m
	n.crater = c
	n.gear = g
	m.add_child(n)
	n.build(homes)
	return n

func build(homes: Array) -> void:
	var home := _pick(homes)
	if home.is_empty():
		push_warning("Burned house: no ruin home faces south; nothing built")
		return
	lot_ft = home["c"]
	center = crater.ground(lot_ft)
	_remove_old(home)
	_shell()
	_decals.call_deferred()
	print("Burned house built at %.0f, %.0f ft" % [lot_ft.x, lot_ft.y])
	_contents.call_deferred()

# A ruin home whose front faces south (yaw 0), the scorched ones first.
func _pick(homes: Array) -> Dictionary:
	for want_scorched in [true, false]:
		for h in homes:
			if absf(float(h["yaw"])) < 0.01 and bool(h["scorched"]) == want_scorched:
				return h
	return {}

func _remove_old(home: Dictionary) -> void:
	var holder = home["holder"]
	var model = home["node"]
	if is_instance_valid(model) and model != holder:
		model.get_parent().remove_child(model)
		model.queue_free()
	if is_instance_valid(holder):
		holder.get_parent().remove_child(holder)
		holder.queue_free()
	# the old solid collision boxes for that house (placed by TwRuinHomes.build), matched by their exact positions
	var g := center
	for bx in _RuinHomes._boxes(String(home["kind"])):
		var want := g + Vector3(bx[0], float(bx[1]) - float(bx[4]) * 0.5, bx[2])
		for ch in crater.get_children():
			if ch is StaticBody3D and (ch as Node3D).global_position.distance_to(want) < 0.03:
				ch.get_parent().remove_child(ch)
				ch.queue_free()

# ------------------------------------------------------------------ shell: model, walls, roof, rooms (no lamps)
func _shell() -> void:
	var g := center
	var w := 50.0 * FT
	var d := 38.0 * FT
	var h := 3.0 + FT
	var t := 0.25
	var wall := Color(0.2, 0.18, 0.16)
	var model := ModelUtil.spawn("bld_shela_house")
	var prev: bool = crater._no_vis
	if model != null:
		ModelUtil.soften_metal(model)
		crater._trim_living_room(model)
		model.position = g
		crater.add_child(model)
		_char(model)
		crater._no_vis = true
	crater._add_indoor_zone(g, -w * 0.5, w * 0.5, -d * 0.5 - 10.0 * FT, d * 0.5, h - 0.35)
	var roof := ModelUtil.spawn("bld_shela_roof")
	if roof != null:
		ModelUtil.soften_metal(roof)
		roof.position = g
		crater.add_child(roof)
		_char(roof, true)
	var kd_a := 4.0
	var kd_b := 5.5
	var e := 10.0 * FT
	crater._box(g + Vector3(-w * 0.25, 0, -d * 0.5), Vector3(w * 0.5, h, t), wall)
	crater._box(g + Vector3(kd_a * 0.5, 0, -d * 0.5 - e), Vector3(kd_a, h, t), wall)
	crater._box(g + Vector3((kd_b + w * 0.5) * 0.5, 0, -d * 0.5 - e), Vector3(w * 0.5 - kd_b, h, t), wall)
	crater._box(g + Vector3(0, 0, -d * 0.5 - e * 0.5), Vector3(t, h, e), wall)
	crater._box(g + Vector3(-w * 0.5, 0, 0), Vector3(t, h, d), wall)
	crater._box(g + Vector3(w * 0.5, 0, -e * 0.5), Vector3(t, h, d + e), wall)
	# the kitchen back door is boarded up for good (solid): the front doorway is the way in
	crater._box(g + Vector3((kd_a + kd_b) * 0.5, 0, -d * 0.5 - e), Vector3(kd_b - kd_a, h, t), wall)
	var door := 1.5
	var seg := (w - door) * 0.5
	crater._box(g + Vector3(-(door * 0.5 + seg * 0.5), 0, d * 0.5), Vector3(seg, h, t), wall)
	crater._box(g + Vector3((door * 0.5 + seg * 0.5), 0, d * 0.5), Vector3(seg, h, t), wall)
	crater._box(g + Vector3(0, h - 0.1, 0), Vector3(w + 0.6, 0.3, d + 0.6), Color(0.15, 0.13, 0.11))
	crater._box(g + Vector3(w * 0.25, h - 0.1, -d * 0.5 - e * 0.5), Vector3(w * 0.5 + 0.3, 0.3, e + 0.1), Color(0.15, 0.13, 0.11))
	if model != null:
		for bx in HouseLayout.BOXES:
			if crater._is_living_room_set(bx):
				continue
			crater._box(g + Vector3(bx[0], bx[1] - bx[4] * 0.5, bx[2]), Vector3(bx[3], bx[4], bx[5]), wall, true, bx[6])
	crater._no_vis = prev
	# no lights on purpose: the house is dark inside (the indoor zone keeps the daylight dimmed under the roof)

# Burn look: ChatGPT's painted burnt maps by material name; anything not in the map (appliances, TV, lamp) keeps its own look, charred.
func _char(root: Node, is_roof := false) -> void:
	_Paint.paint(root, ROOF_MAP if is_roof else HOUSE_MAP, 0.0, true)

# Ash, scorch halos, soot plumes and the charred door frame (projected decals, no new geometry). Positions are in metres from the house centre.
func _decals() -> void:
	var g := center
	var w := 50.0 * FT
	var d := 38.0 * FT
	var ash := [Vector3(-3.0, 1.5, 0.0), Vector3(2.5, -1.0, 1.0), Vector3(-1.0, -3.0, 2.0), Vector3(5.5, 2.5, 3.0), Vector3(-5.5, 3.0, 4.0)]
	for i in ash.size():
		var a: Vector3 = ash[i]
		_Paint.decal(self, "floor_ash", g + Vector3(a.x, 0.5, a.y), "down", Vector3(1.5 + 0.2 * (i % 3), 1.0, 1.5 + 0.2 * (i % 3)), float(a.z))
	_Paint.decal(self, "scorch_halo", g + Vector3(0.5, 0.5, 2.5), "down", Vector3(1.2, 1.0, 1.2), 0.6)
	_Paint.decal(self, "scorch_halo", g + DRESSER_AT + Vector3(0.6, -0.5, 0.0), "down", Vector3(1.1, 1.0, 1.1), 2.0)
	var y := 1.5
	var in_n := -d * 0.5 + 0.35
	var in_s := d * 0.5 - 0.35
	for x in [-4.0, 3.2]:
		_Paint.decal(self, "wall_soot", g + Vector3(x, y, in_n), "n", Vector3(1.0, 0.7, 2.4))
	for x in [-4.5, 4.0]:
		_Paint.decal(self, "wall_soot", g + Vector3(x, y, in_s), "s", Vector3(1.0, 0.7, 2.4))
	_Paint.decal(self, "wall_soot", g + Vector3(-w * 0.5 + 0.35, y, 1.5), "w", Vector3(1.0, 0.7, 2.4))
	# charred frame around the open front doorway, outside and inside
	_Paint.decal(self, "charred_doorframe", g + Vector3(0.0, 1.2, d * 0.5 + 0.3), "n", Vector3(2.0, 0.8, 2.5))
	_Paint.decal(self, "charred_doorframe", g + Vector3(0.0, 1.2, d * 0.5 - 0.3), "s", Vector3(2.0, 0.8, 2.5))

# ------------------------------------------------------------------ the three searchable containers
func _contents() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if gear == null or not gear.has_method("add_world_chest"):
		return
	# 1. the bedroom dresser (furniture already in the house model): the photo and the ring
	gear.add_world_chest("Burned dresser", [RING], 6, "", center + DRESSER_AT + Vector3(0, 1.0, 0), 0.0, "Search the dresser", _dresser_opened)
	# 2. a footlocker where the living room table used to stand: the gloves
	var a := _free_spot(FOOTLOCKER_TRY)
	var fl: Node3D = gear.add_world_chest("Burned footlocker", [GLOVES], 6, "tw_storage_footlocker", a, 0.4, "Search the footlocker", _foot_opened)
	_Paint.paint(fl, FOOT_MAP, 2.5)
	# 3. a medical case in the back room: supplies
	var b := _free_spot(MEDCASE_TRY)
	var mc: Node3D = gear.add_world_chest("Burned medical case", [], 6, "tw_storage_medical_case", b, -0.3, "Search the medical case", _case_opened)
	_Paint.paint(mc, CASE_MAP, 3.0)
	# faded red cross on the front face (+Z of the model), small and clear of the handles
	_Paint.decal(mc, "medical_cross", mc.global_position + mc.global_transform.basis * Vector3(0.0, 0.2, 0.55), "n", Vector3(0.22, 0.3, 0.22))

func _dresser_opened(_p) -> void:
	if photo_taken:
		return
	photo_taken = true
	main.inventory["photo"] = true
	GameState.set_flag("photo_found", true)
	if GameState.get_flag("photo_quest") == "asked":
		GameState.set_flag("photo_quest", "found")
	main._say("Behind the burnt drawers: a photo of a family, scorched at the edges. Added to your key items.", 6.0)
	main.add_gp2(12, "Tucked in the drawer")

var _foot_given := false
func _foot_opened(_p) -> void:
	if _foot_given:
		return
	_foot_given = true
	main.add_gp2(9, "Under the gloves")

var _case_given := false
func _case_opened(_p) -> void:
	if _case_given:
		return
	_case_given = true
	main.inventory["kit"] += 1
	main.inventory["cloth"] += 2
	main._say("The medical case is mostly ash, but a first aid kit and some cloth survived.", 5.0)
	main.add_gp2(6, "Under the kit")
	main._refresh_slots()

# The first spot in the list with floor under it and nothing solid in the way; falls back to the first one.
func _free_spot(list: Array) -> Vector3:
	var space := get_world_3d().direct_space_state
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 0.7, 0.8)
	for off in list:
		var p: Vector3 = center + off
		p.y = center.y + 0.02
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.45, 0))
		q.collision_mask = 1
		if space.intersect_shape(q, 1).is_empty():
			return p
	return center + (list[0] as Vector3) + Vector3(0, 0.02, 0)
