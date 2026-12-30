class_name TwGear
extends Node3D
# Real game and Test World: the inventory screen and a six-slot backpack in Hurley's shed. Test World only: five chests of equipment around
# Shela's house for field testing.
# The chest screen is the Test Inventory screen. When it closes, the dressed body is put on the walking player, so every item can be
# checked while walking, running, climbing, fighting and riding. Nothing here has stats. The real game saves what is worn, carried and left in
# each chest (state() and _saved).

const FT := 0.3048
const _Screen = preload("res://scripts/tw_field_inventory.gd")
const _RgScreen = preload("res://scripts/rg_inventory.gd")      # the real game's two-pane screen
const TOOLBOX_AT := Vector3(-1.95, 2.0, -0.55)            # over the workbench in the shed, from the shed centre
const TOOLBOX := [["crowbar", 1], ["parts", 2], ["cloth", 1], ["ration", 1], ["repair_kit", 1]]      # what the toolbox holds in a new game
const START := ["standard_cotton_crewneck_t_shirt", "ripstop_multi_pocket_cargo_pants", "colony_issue_rubber_work_boots"]
# The real game starts in underwear (the bare body's base layer). Shela lends these three from the bedroom wardrobe, and that is where
# the inventory tutorial happens. With the mature filter on (Family mode) the start is a tank top and shorts instead.
const WARDROBE := START
const FAMILY_START := {"male": ["sleeveless_v_neck_club_tank", "khaki_paperbag_shorts"], "female": ["sleeveless_ribbed_tank_top", "khaki_paperbag_shorts"]}
const WARDROBE_AT := Vector3(-7.0, 1.0, -1.3)      # on the low dresser in the first bedroom, metres from the middle of the house
const SHED_PACK := "40l_frame_hiking_backpack"
# name, offset from the middle of the house in meters, which way it faces (degrees), then [item, rarity]. Rarities are Mitchell's workbook picks.
const CHESTS := [
	["Expedition chest", Vector3(-4.6, 0, 13.4), 0.0, [["weather_mantle", "L"], ["colony_survey_monocle", "L"], ["pathfinder_target_helm", "R"], ["orbital_service_coverall", "R"], ["orbital_service_boots", "R"], ["multi_tool_forearm_bracers", "R"], ["quiet_step_boots", "U"]]],
	["Armory chest", Vector3(5.4, 0, 13.6), 0.0, [["low_profile_carbon_weave_recon_respirator", "L"], ["bastion_composite_chestplate", "R"], ["kevlar_pasgt_military_combat_helmet", "R"], ["field_shield_bracer", "R"], ["hard_knuckle_tactical_assault_gloves", "R"], ["exo_skeleton_assisted_thigh_knee_braces", "R"], ["grey_duty_knee_pads", "U"]]],
	["Street chest", Vector3(-11.6, 0, 3.0), -90.0, [["two_tone_patchwork_wide_leg_skater_jeans", "L"], ["neon_skull_mesh_panel_tee", "L"], ["circuit_acrylic_choker", "L"], ["knurled_tactical_steel_ring", "L"], ["reinforced_ultra_wide_cyber_skater_jeans", "R"], ["unbuttoned_black_leather_moto_jacket", "U"], ["slouch_knit_beanie", "U"]]],
	["Uniform chest", Vector3(11.8, 0, 3.4), 90.0, [["full_body_sealed_star_cruiser_fleet_captain_dress_uniform", "L"], ["corefall_commander_tunic", "R"], ["redline_enforcer_chest_plate", "U"], ["redline_raider_hoodie", "U"], ["commonwealth_patrol_helmet", "U"], ["aegis_command_jacket", "U"], ["black_patrol_boots", "U"]]],
	["Deep crater chest", Vector3(-6.4, 0, -10.6), 180.0, [["impact_cell_reactive_suit", "L"], ["cryo_grade_pressurized_tundra_survival_suit", "L"], ["tactical_hydration_molle_assault_pack", "R"], ["utility_manipulators", "R"], ["thermal_regulated_crater_crawler_boots", "R"], ["core_cell_field_power_pack", "U"]]],
]

var main: Node
var crater: Crater
var player: Player
var screen              # TwFieldInventory in the Test World, the two-pane RgInventory in the real game
var _lids: Array = []          # per chest: {lid, open, shut}
var _pack: Node3D
var _pack_spot: Interactable
var _saved := {}               # from a save file
var _pack_taken := false
var _built := false
var _fresh := false            # a new game: nothing was saved yet
var _tutorial_done := true     # the wardrobe tutorial; the I key stays locked in a new real game until it is done
var wardrobe_on := false       # Shela has offered the clothes, so the wardrobe can be opened
var _wardrobe_spot: Interactable

static func spawn(m: Node, c: Crater, p: Player, saved := {}) -> Node3D:
	var n = new()
	n._saved = saved
	n.main = m
	n.crater = c
	n.player = p
	m.add_child(n)
	return n

func _ready() -> void:
	screen = (_Screen if GameState.test_play else _RgScreen).new()
	screen.gender = GameState.gender
	if not GameState.test_play:
		screen.main = main
	if GameState.test_play:
		screen.rarity = preload("res://scripts/item_rarity.gd").ITEMS.duplicate()      # the real game shows no rarity yet
	add_child(screen)
	screen.closed.connect(_closed)
	_fresh = _saved.is_empty()
	_tutorial_done = GameState.test_play or bool(_saved.get("tutorial_done", not _fresh))      # older saves skip it
	wardrobe_on = bool(_saved.get("wardrobe_on", false))
	if _fresh:
		var start: Array = START
		if not GameState.test_play:
			start = FAMILY_START[screen.gender] if ParentalControls.mature_blocked() else []
		for id in start:
			var it := _item(id)
			if not it.is_empty():
				screen.worn[it["slot"]] = it
	else:
		var w: Dictionary = _saved.get("worn", {})
		for slot in w:
			var it := _item(String(w[slot]))
			if not it.is_empty():
				screen.worn[String(slot)] = it
		for id in _saved.get("stored", []):
			var it := _unser(String(id))
			if not it.is_empty():
				screen.stored.append(it)
		_pack_taken = bool(_saved.get("pack_taken", false))
	await get_tree().create_timer(1.6).timeout      # the ground and buildings must be in the physics world first
	if GameState.test_play:
		_build_chests()                              # chests are for testing only (Mitchell, Dec 28)
	elif _fresh or _saved.get("chests", {}).has("Wardrobe"):
		_build_wardrobe()
	if not GameState.test_play:
		_build_toolbox()
	if not _pack_taken:
		_build_pack()
	_built = true
	screen.set_gender(screen.gender)                 # builds the body and what is worn
	dress()

func _item(id: String) -> Dictionary:
	var it: Dictionary = screen.find(id)
	return it if not it.is_empty() and it["files"].has(screen.gender) else {}

# Saved form of one thing: an equipment id, or "s:key:count" for tools and supplies (real game).
func _ser(it: Dictionary) -> String:
	return "s:%s:%d" % [it["supply"], int(it["count"])] if it.has("supply") else str(it["id"])

func _unser(e: String) -> Dictionary:
	if e.begins_with("s:"):
		var bits := e.split(":")
		if bits.size() == 3 and not GameState.test_play and screen.SUPPLY.has(bits[1]):
			return screen.make_supply(bits[1], int(bits[2]))
		return {}
	return _item(e)

# What goes in the save file: item names only.
func state() -> Dictionary:
	if not _built:
		return _saved                                # saved again before the chests were ready: nothing has changed yet
	var ids := func(l: Array) -> Array: return l.map(func(it): return _ser(it))
	var w := {}
	for slot in screen.worn:
		w[slot] = screen.worn[slot]["id"]
	var chests: Dictionary = {} if GameState.test_play else _saved.get("chests", {}).duplicate()      # kept from an older save, so nothing left in one is lost
	for c in screen._chests.slice(1):
		chests[c["name"]] = ids.call(c["list"])
	return {"worn": w, "stored": ids.call(screen.stored.filter(func(it): return not it.has("supply"))), "chests": chests, "pack_taken": _pack_taken, "tutorial_done": _tutorial_done, "wardrobe_on": wardrobe_on}

# ------------------------------------------------------------------ chests
func _build_chests() -> void:
	var proto: Node3D = screen._load_glb("chest.glb.gz")
	if proto == null:
		push_warning("TwGear: the chest model is missing")
		return
	for d in CHESTS:
		var list: Array = []
		var left: Dictionary = _saved.get("chests", {})
		for id in (left[d[0]] if left.has(d[0]) else d[3].map(func(e): return e[0])):
			var it := _item(String(id))
			if not it.is_empty():
				list.append(it)
		screen._chests.append({"name": d[0], "list": list})
		var at := _clear_spot(crater.house_center + d[1])
		var body := StaticBody3D.new()
		body.position = at
		body.rotation.y = deg_to_rad(d[2])
		add_child(body)
		var c := proto.duplicate() as Node3D
		body.add_child(c)
		var lid := c.find_child("Prop_Chest_Lid", true, false) as MeshInstance3D
		var up: Transform3D = lid.transform if lid != null else Transform3D()
		screen._close_lid(c)
		var box := AABB()
		var first := true
		for m in c.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = m.transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var s: float = 1.05 / maxf(box.size.x, maxf(box.size.z, 0.01))
		c.scale = Vector3.ONE * s
		c.position = Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = box.size * s
		cs.shape = bs
		cs.position.y = bs.size.y * 0.5
		body.add_child(cs)
		_lids.append({"lid": lid, "open": up, "shut": lid.transform if lid != null else Transform3D()})
		var spot := Interactable.new()
		spot.prompt = "Open the " + str(d[0]).to_lower()
		spot.one_shot = false
		spot.position = Vector3(0, 0.2, 0.0)
		spot.on_interact = _open.bind(_lids.size())
		body.add_child(spot)
	proto.free()

# ------------------------------------------------------------------ the wardrobe in Shela's bedroom (real game)
# One more entry in the chest list, so it uses the same screen. It holds the three borrowed pieces; they are taken out by wearing them.
func _build_wardrobe() -> void:
	var list: Array = []
	var left: Dictionary = _saved.get("chests", {})
	for id in (left["Wardrobe"] if left.has("Wardrobe") else WARDROBE):
		var it := _unser(String(id))
		if not it.is_empty():
			list.append(it)
	screen._chests.append({"name": "Wardrobe", "list": list, "cap": 6})
	_wardrobe_spot = Interactable.new()
	_wardrobe_spot.prompt = "Open the dresser"
	_wardrobe_spot.one_shot = false
	_wardrobe_spot.on_interact = _open.bind(screen._chests.size() - 1)
	add_child(_wardrobe_spot)
	_wardrobe_spot.global_position = crater.house_center + WARDROBE_AT
	if not wardrobe_on:
		_wardrobe_spot.remove_from_group("interactable")

# ------------------------------------------------------------------ the toolbox in the shed (real game)
# A nine-slot container on the workbench. The crowbar that used to lie on the bench is in it. The model is a stand-in (the ammo box).
func _build_toolbox() -> void:
	var list: Array = []
	var left: Dictionary = _saved.get("chests", {})
	if left.has("Toolbox"):
		for e in left["Toolbox"]:
			var it := _unser(String(e))
			if not it.is_empty():
				list.append(it)
	else:
		for e in TOOLBOX:
			if e[0] == "crowbar" and bool(main.inventory.get("crowbar", false)):
				continue      # a game that already has the crowbar
			list.append(screen.make_supply(e[0], e[1]))
	screen._chests.append({"name": "Toolbox", "list": list, "cap": 9})
	var index: int = screen._chests.size() - 1
	var g := crater.shed_center
	var at := g + TOOLBOX_AT
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 3.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	at.y = hit["position"].y + 0.02 if not hit.is_empty() else g.y + 0.98
	var model := ModelUtil.spawn("tw_ammo_box")
	if model != null:
		add_child(model)
		model.global_position = at
		model.rotation_degrees = Vector3(0.0, 8.0, 0.0)
	var spot := Interactable.new()
	spot.prompt = "Open the toolbox"
	spot.one_shot = false
	spot.on_interact = _open.bind(index)
	add_child(spot)
	spot.global_position = at + Vector3(0, 0.25, 0)

# A searchable container added from outside (the burned house, side quests). ids are equipment ids; the container only holds what exists
# in the catalogue for the current character. model_name may be "" when the furniture is already in a building model. on_open (optional)
# is called each time just before the screen opens, with the Player.
func add_world_chest(cname: String, ids: Array, cap: int, model_name: String, at: Vector3, yaw: float, prompt: String, on_open := Callable()) -> Node3D:
	var list: Array = []
	for id in ids:
		var it := _item(String(id))
		if not it.is_empty():
			list.append(it)
	screen._chests.append({"name": cname, "list": list, "cap": cap})
	var index: int = screen._chests.size() - 1
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = at
	holder.rotation.y = yaw
	if model_name != "":
		var model := ModelUtil.spawn(model_name)
		if model != null:
			holder.add_child(model)
	var spot := Interactable.new()
	spot.prompt = prompt
	spot.one_shot = false
	spot.position = Vector3(0, 0.6, 0)
	spot.on_interact = func(p):
		if on_open.is_valid():
			on_open.call(p)
		_open(p, index)
	holder.add_child(spot)
	return holder

# Shela has offered the clothes: the wardrobe can be opened now.
func enable_wardrobe(on := true) -> void:
	wardrobe_on = on
	if _wardrobe_spot != null:
		if on and not _wardrobe_spot.is_in_group("interactable"):
			_wardrobe_spot.add_to_group("interactable")
		elif not on and _wardrobe_spot.is_in_group("interactable"):
			_wardrobe_spot.remove_from_group("interactable")

func wardrobe_position() -> Vector3:
	return crater.house_center + WARDROBE_AT

func tutorial_done() -> bool:
	return _tutorial_done

# Shirt, pants and shoes on (or a full-body outfit and shoes).
func is_dressed() -> bool:
	var w: Dictionary = screen.worn
	return w.has("footwear") and (w.has("full_body") or (w.has("shirt") and w.has("pants")))

# The nearest place to a point where a chest can stand: on the terrain, nothing in the way, and fairly level.
func _clear_spot(want: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.2, 2.0)
	for ring in 10:
		for k in (1 if ring == 0 else 12):
			var a := TAU * k / 12.0
			var p := want + Vector3(cos(a), 0, sin(a)) * ring * 0.6
			p.y = crater.terrain.height_at(p.x, p.z)
			var hi := p.y
			var lo := p.y
			for o in [Vector2(0.5, 0.5), Vector2(-0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5)]:
				var h: float = crater.terrain.height_at(p.x + o.x, p.z + o.y)
				hi = maxf(hi, h)
				lo = minf(lo, h)
			if hi - lo > 0.2:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = shape
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.9, 0))
			q.collision_mask = 1
			if space.intersect_shape(q, 8).all(func(h): return h["collider"] is Node and (h["collider"] as Node).is_in_group("terrain")):
				p.y = lerpf(lo, hi, 0.5) - 0.02
				return p
	want.y = crater.terrain.height_at(want.x, want.z)
	return want

func _swing(i: int, open: bool) -> void:
	if i < 1 or i > _lids.size() or _lids[i - 1]["lid"] == null:
		return
	var l: Dictionary = _lids[i - 1]
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(l["lid"], "transform", l["open"] if open else l["shut"], 0.45)

# ------------------------------------------------------------------ the backpack in the shed
func _build_pack() -> void:
	var it: Dictionary = screen.find(SHED_PACK)
	if it.is_empty() or not it["files"].has(screen.gender):
		push_warning("TwGear: the shed backpack is missing")
		return
	_pack = Node3D.new()
	var model: Node3D = screen._load_glb(it["files"][screen.gender])
	var box := AABB()
	var first := true
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	model.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	_pack.add_child(model)
	add_child(_pack)
	var g := crater.shed_center
	var at := g + Vector3(0.55, 1.25, 2.18)      # on top of the crate at the back
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 2.5, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	at.y = hit["position"].y if not hit.is_empty() else g.y + 0.08
	_pack.global_position = at
	_pack.rotation = Vector3(deg_to_rad(6.0), deg_to_rad(14.0), 0)      # leaning back, pockets toward the door
	_pack_spot = Interactable.new()
	_pack_spot.prompt = "Take the backpack"
	_pack_spot.one_shot = false
	_pack_spot.on_interact = _take_pack
	add_child(_pack_spot)
	_pack_spot.global_position = at + Vector3(0, 0.3, 0)

func _take_pack(_p: Player) -> void:
	var it: Dictionary = screen.find(SHED_PACK)
	if screen.worn.has("back") and screen._chests.size() < 2:
		main.hud.toast("You already have a backpack on. Leave this one here.", 5.0)
		return
	_pack.queue_free()
	_pack_spot.queue_free()
	_pack_taken = true
	if screen.worn.has("back"):
		# already wearing one from a chest: this one goes to the expedition chest
		screen._chests[1]["list"].append(it)
		main.hud.toast("You already have a backpack on. This one was put in the expedition chest.", 6.0)
		return
	screen.worn["back"] = it
	screen._refresh()
	dress()
	main.hud.toast("40L Frame Hiking Backpack: %d inventory slots. Press Tab or I to open your inventory." % screen.inventory_slots(), 7.0)

# ------------------------------------------------------------------ opening and closing the screen
func _open(_p: Player, i: int) -> void:
	open_screen(i)

func open_screen(i: int) -> void:
	if main.inventory_test != null or player.dead or player.riding != null or player.frozen or main.hud.dialogue_open:
		return
	main.inventory_test = screen
	player.frozen = true
	player.velocity = Vector3.ZERO
	_swing(i, true)
	if i > 0:
		await get_tree().create_timer(0.45).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_viewport().disable_3d = true
	screen.tutorial = not _tutorial_done and not GameState.test_play
	screen.open_chest(i)
	screen.set_meta("chest", i)

func _closed() -> void:
	if screen.has_method("sync_out"):
		screen.sync_out()
	if screen.tutorial and is_dressed():
		_tutorial_done = true            # the I key works from now on
	screen.tutorial = false
	get_viewport().disable_3d = false
	_swing(int(screen.get_meta("chest", 0)), false)
	dress()
	main.apply_level(false)                  # worn gear adds defense
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.frozen = false
	(func(): main.inventory_test = null).call_deferred()
	if main.has_method("_update_objective"):
		main.call_deferred("_update_objective")      # "Get dressed" is done once the clothes are on

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_I or (event.keycode == KEY_TAB and not GameState.test_play)) and not get_tree().paused and main.inventory_test == null and _tutorial_done:
		get_viewport().set_input_as_handled()
		open_screen(0)
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK and GameSettings.pad_mode and not get_tree().paused and main.inventory_test == null and _tutorial_done:
		get_viewport().set_input_as_handled()
		open_screen(0)

# ------------------------------------------------------------------ putting the clothes on the walking player
# The equipment, the bare body and the player model all share one skeleton and the same bind pose, so each piece is copied onto the
# player's own skeleton and follows every animation, the ragdoll and the quad.
func dress() -> void:
	var sks := player.model.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty() or screen._body == null:
		return
	var sk := sks[0] as Skeleton3D
	# The body and the clothes must be the same build: female 53 bones, male 49. A piece with more bones than the body is bound to bones
	# that do not exist, which spams the log and can crash the graphics card ("Couldn't submit to Vulkan queue"). Line them up first.
	var want_bones := 53 if GameState.gender == "female" else 49
	if not GameState.test_play and screen.gender != GameState.gender:
		print("dress: gear was set for %s but the chosen character is %s; realigning the gear" % [screen.gender, GameState.gender])
		screen.set_gender(GameState.gender)
	if not GameState.test_play and sk.get_bone_count() != want_bones:
		print("dress: body has %d bones but %s needs %d; rebuilding the player body" % [sk.get_bone_count(), GameState.gender, want_bones])
		player.set_gender(GameState.gender)
		sks = player.model.find_children("*", "Skeleton3D", true, false)
		if sks.is_empty():
			return
		sk = sks[0] as Skeleton3D
	for c in sk.get_children():
		if c.has_meta("gear"):
			sk.remove_child(c)
			c.queue_free()
		elif c is MeshInstance3D:
			c.visible = false      # the clothes built into the player model
	var used := {}
	for n in screen._nodes.values():
		if not n.visible:
			continue
		for m in n.find_children("*", "MeshInstance3D", true, false):
			if not m.visible or m.mesh == null or m.mesh.get_surface_count() == 0:
				continue
			var msk: Skin = m.skin
			if msk != null:
				var too_big: bool = msk.get_bind_count() > sk.get_bone_count()
				for bi in msk.get_bind_count():
					if msk.get_bind_bone(bi) >= sk.get_bone_count():
						too_big = true
				if too_big:
					print("dress: skipped %s, its skin has %d binds but the body has %d bones" % [m.name, msk.get_bind_count(), sk.get_bone_count()])
					continue
			var c := MeshInstance3D.new()
			c.set_meta("gear", true)
			c.name = m.name
			c.mesh = _lean(m.mesh)
			used[m.mesh] = true
			c.skin = m.skin
			c.transform = m.transform
			c.material_override = m.material_override
			for s in m.mesh.get_surface_count():
				c.set_surface_override_material(s, m.get_surface_override_material(s))
			c.cast_shadow = m.cast_shadow if m.get_aabb().get_longest_axis_size() > 0.25 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sk.add_child(c)
			c.skeleton = NodePath("..")
	for k in _light.keys():
		if not used.has(k):
			_light.erase(k)
	screen.drop_unworn()

# A copy of a worn mesh with lighter versions built in. Godot picks one by size on screen, and uses the lightest for shadows. Equipment is
# loaded while the game runs, so it does not get these from the importer the way every other model does.
var _light := {}              # mesh from the screen -> its copy with lighter versions
func _lean(mesh: Mesh) -> Mesh:
	if _light.has(mesh):
		return _light[mesh]
	var out := mesh
	if mesh is ArrayMesh and mesh.get_blend_shape_count() == 0:
		var im := ImporterMesh.new()
		for s in mesh.get_surface_count():
			var arrays: Array = mesh.surface_get_arrays(s)
			var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if arrays[Mesh.ARRAY_INDEX] == null:
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(count))
			im.add_surface(mesh.surface_get_primitive_type(s), arrays, [], {}, mesh.surface_get_material(s), mesh.surface_get_name(s), mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		im.generate_lods(25.0, 60.0, [])
		out = im.get_mesh()
	_light[mesh] = out
	return out

# One line in the log every few seconds, so a freeze on Mitchell's PC can be traced.
var _log_in := 5.0
func _process(delta: float) -> void:
	_log_in -= delta
	if _log_in > 0.0:
		return
	_log_in = 5.0
	print("load: fps %d  triangles %dk  draws %d  video %d MB  worn %d  riding %s" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1.0e6, screen.worn.size(), player.riding != null])
