extends Node3D
# Crater transfer ship (Test World only for now): the Aurelian Patrol, parked at the repair shop. Press E beside it to open the world
# map, pick a destination, and fly. On arrival a short scene plays: MC and Shela beside the ship, the canopy closes, and the camera
# glides back to third person.
#
# Which ship shows: the government Patrol until the flag "patrol_markings_removed" is set (that step of the story is not built yet; in the
# Test World the map screen has a checkbox for it), then the player-modified civilian Patrol (Dusk Plum, markings removed).
# Vespera Basin and the Orrery Pit are built. The Pit (tw_orrery_pit.gd) is a second world 20 km east of Vespera, made on first arrival (_enter);
# the player's centre and limits switch with it. A destination with "standin": true and no crater lands at a stand-in spot in Vespera.

const FT := 0.3048
const _Map = preload("res://scripts/tw_ship_map.gd")
const _Scene = preload("res://scripts/tw_jump_scene.gd")
const GOV_MODEL := "tw_transfer_sport_patrol_v1"
const CIV_MODEL := "tw_transfer_sport_patrol_civ_v1"
const HINGE := Vector3(0.0, 1.56, 1.65)         # rear edge of the canopy, in ship coordinates (metres)
const ENTRY := Vector3(1.75, 1.0, 0.5)          # where the E prompt sits: starboard side, beside the cockpit
# map: position on the map screen (0..1). land: where the ship parks, in feet, and its yaw (the nose points that way).
const DESTS := [
	{"id": "vespera", "name": "Vespera Basin", "act": "Act 1", "built": true, "map": Vector2(0.28, 0.58), "land_ft": Vector2(-738.0, -228.0), "yaw": -1.77},
	{"id": "orrery", "name": "Orrery Pit", "act": "Act 2", "built": true, "map": Vector2(0.70, 0.36), "land_ft": Vector2(0.0, 0.0), "yaw": 1.57},
]

var main: Node
var crater: Crater
var player: Player
var current := "vespera"
var repaired := true            # Test World: always ready. The real game uses the flag patrol_repaired (the quest "The Way Out").
const NEED_PARTS := 5
const NEED_KIT := 1
const NEED_CLOTH := 1
var busy := false
var _ship: Node3D               # holds the model, collision and the E spot
var _model: Node3D
var _pivot: Node3D
var _spot: Interactable
var _civ := false
var _pit: Node3D                # the Orrery Pit (tw_orrery_pit.gd), built the first time the Patrol lands there
var _rental = null              # the Pit's e-bike rental and first-visit scene (tw_orrery_rental.gd)
var _fade_layer: CanvasLayer
var preview := false            # title-screen cutscene viewer: no map, no fade, no story flags, nothing kept
signal preview_done

static func spawn(m: Node, c: Crater, p: Player) -> Node3D:
	var n = load("res://scripts/tw_ship.gd").new()
	n.main = m
	n.crater = c
	n.player = p
	m.add_child(n)
	return n

func _ready() -> void:
	_ship = Node3D.new()
	_ship.name = "TransferShip"
	add_child(_ship)
	_build_model(false)
	_collision()
	_spot = Interactable.new()
	_spot.prompt = "Fly the Patrol" if (GameState.test_play or GameState.get_flag("patrol_repaired") == true) else "Look over the Patrol"
	_spot.one_shot = false
	_spot.position = ENTRY
	_spot.on_interact = Callable(self, "_board")
	_ship.add_child(_spot)
	_park("vespera")

# ---------------------------------------------------------------- the ship
func _build_model(civ: bool) -> void:
	_civ = civ
	if _model != null:
		_model.queue_free()
		_model = null
		_pivot = null
	_model = ModelUtil.spawn(CIV_MODEL if civ else GOV_MODEL)
	if _model == null:
		# the file is missing: a plain stand-in so the trip can still be tried
		_model = Node3D.new()
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.7, 1.0, 5.6)
		mi.mesh = bm
		mi.position = Vector3(0, 1.2, 0)
		_model.add_child(mi)
	_ship.add_child(_model)
	_ship.move_child(_model, 0)
	var canopy := _model.find_child("Canopy", true, false) as Node3D
	if canopy != null:
		_pivot = Node3D.new()
		_pivot.name = "CanopyPivot"
		var par := canopy.get_parent()
		par.add_child(_pivot)
		_pivot.position = HINGE
		canopy.reparent(_pivot, true)
		# everything that sits on the canopy roof moves with it
		for nm in ["Lightbar", "Beacon", "roof_cap_slab", "decal_lightbar_scar_roof"]:
			var n := _model.find_child(nm, true, false) as Node3D
			if n != null:
				n.reparent(_pivot, true)
	_set_canopy(0.0)

func _set_canopy(a: float) -> void:
	if _pivot != null:
		_pivot.rotation.x = a

func _collision() -> void:
	var body := StaticBody3D.new()
	body.name = "ShipCollision"
	# hull and the two engine pods, a little generous so nobody clips through the sides
	for s in [[Vector3(1.7, 1.0, 5.6), Vector3(0, 1.2, 0.1)], [Vector3(0.8, 0.8, 1.8), Vector3(1.14, 1.32, 2.25)], [Vector3(0.8, 0.8, 1.8), Vector3(-1.14, 1.32, 2.25)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = s[0]
		cs.shape = bs
		cs.position = s[1]
		body.add_child(cs)
	_ship.add_child(body)

func _park(id: String) -> void:
	var d := _dest(id)
	var ft: Vector2 = d["land_ft"]
	if id == "orrery" and _pit != null:
		ft = _pit.ship_spot_ft()
	_ship.global_position = _ground(id, ft)
	_ship.rotation = Vector3(0.0, float(d["yaw"]), 0.0)

# Ground point (metres) for a spot in feet, in whichever crater the id names.
func _ground(id: String, ft: Vector2) -> Vector3:
	if id == "orrery" and _pit != null:
		return _pit.ground(ft)
	return crater.ground(ft)

# After a defeat the player wakes up in Vespera: the Patrol goes back there too.
func home() -> void:
	if _pit != null and _pit.get("mine") != null:
		_pit.mine.leave_silent()
	if current == "vespera":
		return
	_enter("vespera")
	current = "vespera"
	_park("vespera")

# Sets up the crater the Patrol is landing in: the Orrery Pit is built on first use; the player's centre and limits follow it.
func _enter(id: String) -> void:
	main.clear_dest_mark()          # the map mark belongs to the crater it was set in
	if _rental != null:
		_rental.reset()             # a rental ends when the player leaves, and starts over on return
	if id == "orrery":
		if _pit == null:
			_pit = load("res://scripts/tw_orrery_pit.gd").new()
			main.add_child(_pit)
			_pit.build(main)
			_rental = load("res://scripts/tw_orrery_rental.gd").new()
			_rental.name = "Rental"
			_pit.add_child(_rental)
			_rental.setup(main, _pit)
		player.origin_m = _pit.ORIGIN
		player.wall_r_ft = _pit.RIM_R
		player.floor_r_ft = _pit.FLOOR_R
		player.oxy_r_ft = _pit.OXY_R
		player.pocket_on = false
	else:
		player.origin_m = Vector3.ZERO
		player.wall_r_ft = WorldData.WALL_RADIUS_FT
		player.floor_r_ft = WorldData.FLOOR_RADIUS_FT
		player.oxy_r_ft = WorldData.OXYGEN_LINE_FT
		player.pocket_on = true

func _dest(id: String) -> Dictionary:
	for d in DESTS:
		if str(d["id"]) == id:
			return d
	return DESTS[0]

# ---------------------------------------------------------------- boarding
func _board(_p: Player) -> void:
	if busy or player.dead:
		return
	if not GameState.test_play and GameState.get_flag("patrol_repaired") != true:
		_try_repair()
		return
	if not repaired:
		main.hud.toast("The Patrol still needs repairs.", 4.0)
		return
	busy = true
	player.frozen = true
	main.hud.set_prompt("")
	var map = _Map.new()
	main.add_child(map)
	map.open(current, DESTS, GameState.test_play)
	var id: String = await map.done
	map.queue_free()
	if id == "":
		busy = false
		player.frozen = false
		return
	await _fly(id)
	busy = false

# Real game: Quest "The Way Out". The Patrol's drive is damaged. The repair shop door has to be free first (Hollis), then spare parts (5),
# a small repair kit and cloth are spent to fix it.
func _try_repair() -> void:
	if str(GameState.get_flag("shop_quest")) != "open":
		main._say("The Patrol's drive is damaged. The shop it sits beside is chained shut. Hollis might know how to free the door.", 6.0)
		return
	var inv: Dictionary = main.inventory
	var parts := int(inv.get("parts", 0))
	var kit := int(inv.get("repair_kit", 0))
	var cloth := int(inv.get("cloth", 0))
	if parts < NEED_PARTS or kit < NEED_KIT or cloth < NEED_CLOTH:
		main._say("The drive needs spare parts (%d of %d), a small repair kit (%d of %d) and cloth (%d of %d). Hollis sells them, and scrap piles and caches give parts." % [mini(parts, NEED_PARTS), NEED_PARTS, mini(kit, NEED_KIT), NEED_KIT, mini(cloth, NEED_CLOTH), NEED_CLOTH], 8.0)
		return
	inv["parts"] = parts - NEED_PARTS
	inv["repair_kit"] = kit - NEED_KIT
	inv["cloth"] = cloth - NEED_CLOTH
	GameState.set_flag("patrol_repaired", true)
	_spot.prompt = "Fly the Patrol"
	main._sync_flags()
	main._refresh_slots()
	main._say("The drive hums. The Patrol is flying again. Press E to pick a crater.", 6.0)
	main.add_xp(150)

func _fade(a: float, secs: float, text := "") -> void:
	if _fade_layer == null:
		_fade_layer = CanvasLayer.new()
		_fade_layer.layer = 20
		var r := ColorRect.new()
		r.name = "Black"
		r.color = Color(0, 0, 0, 0)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_layer.add_child(r)
		var l := Label.new()
		l.name = "Text"
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 40)
		l.add_theme_color_override("font_color", CyberDraw.ACCENT)
		l.modulate.a = 0.0
		_fade_layer.add_child(l)
		add_child(_fade_layer)
	var rect := _fade_layer.get_node("Black") as ColorRect
	var lab := _fade_layer.get_node("Text") as Label
	if text != "":
		lab.text = text
	var tw := create_tween().set_parallel(true)
	tw.tween_property(rect, "color:a", a, secs)
	tw.tween_property(lab, "modulate:a", 1.0 if (a > 0.5 and text != "") else 0.0, secs)
	await tw.finished

func _fly(id: String) -> void:
	var d := _dest(id)
	main.hud.game_hud.visible = false
	await _fade(1.0, 0.9, "FLYING TO " + str(d["name"]).to_upper())
	await get_tree().create_timer(1.6).timeout
	await _arrive(id)

# Title screen > Test World > cutscene list: plays only the arrival scene. with_shela false = MC alone. civ true = the modified Patrol.
func play_preview(with_shela: bool, civ: bool) -> void:
	preview = true
	await _arrive("vespera", with_shela, civ)
	preview_done.emit()

func _arrive(id: String, with_shela := true, force_civ := -1) -> void:
	var d := _dest(id)
	_enter(id)
	current = id
	var want_civ := bool(GameState.get_flag("patrol_markings_removed")) if force_civ < 0 else bool(force_civ)
	if want_civ != _civ or _model == null:
		_build_model(want_civ)
	_park(id)
	_set_canopy(1.0)       # canopy open while they step out
	# MC and Shela stand on the starboard side, looking at the ship
	var ship_yaw := _ship.rotation.y
	var side := Basis(Vector3.UP, ship_yaw)
	var mc_pos: Vector3 = _ship.global_position + side * Vector3(3.2, 0.0, 0.9)
	var sh_pos: Vector3 = _ship.global_position + side * Vector3(3.2, 0.0, -0.5)
	mc_pos.y = _ground(id, (Vector2(mc_pos.x, mc_pos.z) - Vector2(player.origin_m.x, player.origin_m.z)) / FT).y + 0.3
	sh_pos.y = _ground(id, (Vector2(sh_pos.x, sh_pos.z) - Vector2(player.origin_m.x, player.origin_m.z)) / FT).y + 0.3
	player.global_position = mc_pos
	player.velocity = Vector3.ZERO
	player.yaw = ship_yaw                      # facing the way the nose points: the ship is on the player's left when the scene ends
	player.model_holder.rotation.y = atan2((_ship.global_position - mc_pos).x, (_ship.global_position - mc_pos).z)
	var shela: Npc = crater.shela
	var shela_was_visible := true
	if shela != null and with_shela:
		if not preview:
			GameState.set_flag("shela_companion", true)
			shela.wander_points = []
			shela.route = []
			shela.follow_target = player
		shela.in_talk = true
		shela.global_position = sh_pos
		shela.face(_ship.global_position)
	elif shela != null:
		shela_was_visible = shela.visible       # MC alone: Shela is not in the shot
		shela.visible = false
	var sc = _Scene.new()
	sc.ship = _ship
	sc.pivot = _pivot
	sc.player = player
	main.add_child(sc)
	var play_done: Signal = sc.finished
	sc.play()
	await get_tree().process_frame
	# the scene starts black, so the transfer fade can go away now
	if _fade_layer != null:
		(_fade_layer.get_node("Black") as ColorRect).color.a = 0.0
		(_fade_layer.get_node("Text") as Label).modulate.a = 0.0
	await play_done
	sc.queue_free()
	_set_canopy(0.0)
	if shela != null:
		shela.in_talk = false
		shela.visible = shela_was_visible
	if preview:
		return
	main.hud.game_hud.visible = true
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if id == "orrery" and _rental != null:
		_rental.call_deferred("on_landed")      # first visit only: Shela suggests renting a ride
