class_name FreePlay
extends Node3D
# Optional extras for roaming the first crater (Act 1 free play): pond fishing, hidden caches,
# spare parts in Hurley's shed, the locked repair shop teaser, and a ship that passes at night.

const FT := 0.3048

var crater: Crater
var player: Player
var main: Node

var taken: Array = []                  # ids of caches and salvage already collected
var _items: Dictionary = {}            # id -> Interactable

# fishing
var _fish_spot: Interactable
var _fish_state := "idle"              # idle, waiting, bite, rest
var _fish_t := 0.0
var _fish_talked := false
var _shop_talked := false

# night ship
var _ship: Node3D
var _ship_t := -1.0
const SHIP_FROM := Vector3(-1100, 300, -260)
const SHIP_TO := Vector3(1100, 340, -420)
const SHIP_TIME := 24.0

func setup(c: Crater, p: Player, m: Node) -> void:
	crater = c
	player = p
	main = m
	_build_fishing()
	_build_caches()
	_build_salvage()
	_build_repair_shop()

func _g(p_ft: Vector2) -> Vector3:
	return crater.ground(p_ft)

func _mat(col: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

func _blk(parent: Node3D, pos: Vector3, size: Vector3, col: Color, solid := false) -> Node3D:
	var h: Node3D = StaticBody3D.new() if solid else Node3D.new()
	h.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col)
	h.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		h.add_child(cs)
	parent.add_child(h)
	return h

func _spot(id: String, prompt: String, pos: Vector3, on: Callable) -> Interactable:
	var it := Interactable.new()
	it.prompt = prompt
	it.position = pos
	it.on_interact = on
	add_child(it)
	_items[id] = it
	return it

# ------------------------------------------------------------------ fishing
func _build_fishing() -> void:
	var c := WorldData.POND_FT + Vector2(46.0, -22.0)
	var g := _g(c)
	var wood := Color(0.36, 0.27, 0.18)
	_blk(self, g + Vector3(0, 0.1, 0), Vector3(1.6, 0.12, 2.6), wood, false)
	_blk(self, g + Vector3(-0.7, 0.0, 1.2), Vector3(0.1, 0.5, 0.1), wood, false)
	_blk(self, g + Vector3(0.7, 0.0, 1.2), Vector3(0.1, 0.5, 0.1), wood, false)
	_blk(self, g + Vector3(0.9, 0.0, -1.0), Vector3(0.05, 1.5, 0.05), Color(0.3, 0.24, 0.16), false)   # a leaning rod
	_fish_spot = Interactable.new()
	_fish_spot.prompt = "Fish in the pond"
	_fish_spot.one_shot = false
	_fish_spot.position = g + Vector3(0, 0.6, 0.4)
	_fish_spot.on_interact = _fish
	add_child(_fish_spot)

func _fish(_p: Player) -> void:
	match _fish_state:
		"idle":
			_fish_state = "waiting"
			_fish_t = randf_range(3.0, 7.0)
			_fish_spot.prompt = "Wait for a bite... (E to pull early)"
			main._say("You cast the line. Wait for a pull, then press " + GameSettings.interact_key() + " to reel in.", 5.0)
			if not _fish_talked and GameState.get_flag("shela_companion") == true:
				_fish_talked = true
				main.hud.bark("Shela", "I tried fishing once. The pond won.", 5.0)
		"waiting":
			_fish_state = "idle"
			_fish_spot.prompt = "Fish in the pond"
			main._say("Too soon. You pulled the line in empty.", 3.0)
		"bite":
			_fish_state = "rest"
			_fish_t = 20.0
			_fish_spot.prompt = "Fish in the pond (the line is tangled)"
			if randf() < 0.7:
				main.inventory["ration"] += 1
				main._say("Caught a pond fish. Added to your rations.", 4.0)
				main._sync_flags()
				main._refresh_slots()
			else:
				main._say("It slipped off the hook.", 3.0)
		"rest":
			main._say("The line is tangled. Give it a moment.", 2.5)

func _fish_step(delta: float) -> void:
	if _fish_state == "idle":
		return
	_fish_t -= delta
	if _fish_t > 0.0:
		return
	match _fish_state:
		"waiting":
			_fish_state = "bite"
			_fish_t = 2.2
			_fish_spot.prompt = "Reel in!"
			main._say("Something is pulling! Press " + GameSettings.interact_key() + "!", 2.2)
		"bite":
			_fish_state = "idle"
			_fish_spot.prompt = "Fish in the pond"
			main._say("It got away.", 3.0)
		"rest":
			_fish_state = "idle"
			_fish_spot.prompt = "Fish in the pond"

# ------------------------------------------------------------------ hidden caches
func _build_caches() -> void:
	var list := [
		["c_ruins", Vector2(562, 338), "seeds", "Search behind the wall"],
		["c_rocks", Vector2(-184, 307), "food", "Search between the rocks"],
		["c_house", Vector2(504, 996), "cloth", "Search behind the house"],
		["c_north", Vector2(176, -1104), "rounds", "Search between the rocks"],
		["c_fence", Vector2(-380, -510), "cloth", "Search the fence corner"]]
	for e in list:
		var id: String = e[0]
		var g := _g(e[1])
		var holder := Node3D.new()
		holder.position = g
		add_child(holder)
		_blk(holder, Vector3(0, 0.12, 0), Vector3(0.55, 0.24, 0.4), Color(0.3, 0.25, 0.17), false)
		var it := Interactable.new()
		it.prompt = e[3]
		it.position = Vector3(0, 0.4, 0)
		it.on_interact = _cache.bind(id, String(e[2]), holder)
		holder.add_child(it)
		_items[id] = holder

func _cache(_p: Player, id: String, kind: String, holder: Node3D) -> void:
	taken.append(id)
	holder.visible = false
	match kind:
		"seeds":
			main.inventory["seed"] += 2
			main._say("Hidden cache: two (2) seed pouches.", 4.0)
		"food":
			main.inventory["ration"] += 1
			main._say("Hidden cache: a ration.", 4.0)
			main._sync_flags()
		"cloth":
			main.inventory["cloth"] += 2
			main._say("Hidden cache: scraps of cloth.", 4.0)
		"rounds":
			main.inventory["rounds"] += 6
			main._say("Hidden cache: six (6) rounds of ammunition.", 4.0)
	main._refresh_slots()

# ------------------------------------------------------------------ spare parts in Hurley's shed
func _build_salvage() -> void:
	var g := crater.shed_center
	var spots := [g + Vector3(-1.4, 1.35, 0.2), g + Vector3(-1.4, 0.85, -0.9), g + Vector3(-0.2, 1.05, 1.6)]
	for i in spots.size():
		var id := "p_%d" % i
		var it := _spot(id, "Strip spare parts", spots[i], _salvage.bind(id))
		it.set_meta("home", spots[i])

func _salvage(_p: Player, id: String) -> void:
	taken.append(id)
	main.inventory["parts"] += 2
	main._say("Stripped two (2) spare parts from Hurley's machines. Extra parts will feed repairs and crafting.", 6.0)
	main._refresh_slots()

# ------------------------------------------------------------------ repair shop teaser
func _build_repair_shop() -> void:
	var c := Vector2(-760.0, -260.0)
	var g := _g(c)
	var w := 14.0
	var d := 10.0
	var h := 3.6
	var t := 0.25
	var wall := Color(0.34, 0.3, 0.26)
	_blk(self, g + Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, t), wall, true)       # back
	_blk(self, g + Vector3(-w * 0.5, h * 0.5, 0), Vector3(t, h, d), wall, true)       # west
	_blk(self, g + Vector3(w * 0.5, h * 0.5, 0), Vector3(t, h, d), wall, true)        # east
	_blk(self, g + Vector3(0, h + 0.1, 0), Vector3(w + 0.8, 0.2, d + 0.8), Color(0.26, 0.23, 0.2), false)   # roof
	# Front: shutter below and above a thin gap you can look through
	_blk(self, g + Vector3(0, 0.65, d * 0.5), Vector3(w, 1.3, t), Color(0.3, 0.32, 0.34), true)
	_blk(self, g + Vector3(0, 2.6, d * 0.5), Vector3(w, 1.9, t), Color(0.3, 0.32, 0.34), true)
	# Chain across the shutter
	_blk(self, g + Vector3(0, 1.0, d * 0.5 + 0.18), Vector3(w * 0.5, 0.06, 0.06), Color(0.15, 0.15, 0.16), false)
	# Under the tarp: a big shape with wheel humps
	var tarp := Color(0.28, 0.32, 0.27)
	_blk(self, g + Vector3(0, 0.55, 0.5), Vector3(3.6, 1.0, 1.9), tarp, false)
	_blk(self, g + Vector3(-1.4, 0.3, 1.4), Vector3(0.8, 0.6, 0.5), tarp, false)
	_blk(self, g + Vector3(1.4, 0.3, 1.4), Vector3(0.8, 0.6, 0.5), tarp, false)
	var lamp := OmniLight3D.new()
	lamp.position = g + Vector3(0, 2.2, 1.0)
	lamp.omni_range = 7.0
	lamp.light_energy = 0.35
	lamp.light_color = Color(0.9, 0.85, 0.7)
	add_child(lamp)
	# The old sign
	var sg := Node3D.new()
	sg.position = g + Vector3(2.5, 1.4, d * 0.5 + 0.25)
	add_child(sg)
	_blk(sg, Vector3.ZERO, Vector3(1.0, 0.55, 0.04), Color(0.55, 0.5, 0.38), false)
	var l := Label3D.new()
	l.text = "BACK IN\nAN HOUR"
	l.font_size = 30
	l.pixel_size = 0.0045
	l.modulate = Color(0.15, 0.1, 0.06)
	l.position = Vector3(0, 0, 0.04)
	sg.add_child(l)
	_spot("shop_door", "Try the door", g + Vector3(-1.5, 1.0, d * 0.5 + 0.9), _shop_door)
	(_items["shop_door"] as Interactable).one_shot = false
	_spot("shop_gap", "Look through the shutters", g + Vector3(0, 1.45, d * 0.5 + 0.9), _shop_gap)
	(_items["shop_gap"] as Interactable).one_shot = false

func _shop_door(_p: Player) -> void:
	main._say("The door is chained shut. The sign reads: Back in an hour. The sign is very old.", 7.0)
	_shop_comment()

func _shop_gap(_p: Player) -> void:
	main._say("Through a gap in the shutters you can make out a large shape under a tarp.", 6.0)
	_shop_comment()

func _shop_comment() -> void:
	if _shop_talked or GameState.get_flag("shela_companion") != true:
		return
	_shop_talked = true
	main.hud.bark("Shela", "It's the old repair shop. Locked up since the raid. We'll deal with it when we have a reason.", 7.0)

# ------------------------------------------------------------------ the ship that passes at night
func _start_ship() -> void:
	GameState.set_flag("ship_seen", true)
	_ship = Node3D.new()
	add_child(_ship)
	var hull := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(34, 5, 12)
	hull.mesh = bm
	hull.material_override = _mat(Color(0.05, 0.055, 0.06), 0.6)
	_ship.add_child(hull)
	for e in [[Vector3(0, 0, -6.5), Color(1.0, 0.1, 0.1)], [Vector3(0, 0, 6.5), Color(0.1, 1.0, 0.2)], [Vector3(-18, 1.5, 0), Color(1, 1, 1)], [Vector3(18, 1.5, 0), Color(0.7, 0.85, 1.0)]]:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.9
		sm.height = 1.8
		s.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = e[1]
		m.emission_enabled = true
		m.emission = e[1]
		m.emission_energy_multiplier = 6.0
		s.material_override = m
		s.position = e[0]
		_ship.add_child(s)
	_ship.position = SHIP_FROM
	_ship.look_at_from_position(SHIP_FROM, SHIP_TO, Vector3.UP)
	_ship_t = 0.0

func _ship_step(delta: float) -> void:
	if _ship_t < 0.0:
		return
	_ship_t += delta
	var f := _ship_t / SHIP_TIME
	if f >= 1.0:
		_ship.queue_free()
		_ship = null
		_ship_t = -1.0
		return
	_ship.position = SHIP_FROM.lerp(SHIP_TO, f)
	# lights go dark for a few seconds in the middle of the pass
	var dark := f > 0.45 and f < 0.58
	for c in _ship.get_children():
		if c is MeshInstance3D and c.mesh is SphereMesh:
			c.visible = not dark

func _process(delta: float) -> void:
	if player == null or main == null or main.hud == null:
		return
	_fish_step(delta)
	_ship_step(delta)
	if _ship_t < 0.0 and GameState.get_flag("ship_seen") != true and main._game_started and int(main.stage) >= 5:
		var hr: float = main.hour
		if hr >= 15.2 and hr <= 17.0 and not main.hud.dialogue_open and not player.dead:
			_start_ship()

# ------------------------------------------------------------------ save and load
func save_state() -> Dictionary:
	return {"taken": taken}

func restore(d: Dictionary) -> void:
	for id in d.get("taken", []):
		taken.append(String(id))
		if _items.has(id):
			var n: Node3D = _items[id]
			n.visible = false
			for ch in n.get_children():
				if ch is Interactable:
					ch.remove_from_group("interactable")
			if n is Interactable:
				n.remove_from_group("interactable")
