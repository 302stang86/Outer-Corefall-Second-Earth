extends Node3D
# Outer World: Second Earth. First test, Act 1, Vespera Basin only.
# Only the crater the player is in is loaded. Jumping to another crater will unload this one first.

enum Stage { INTRO, TO_WRECK, SEARCH, RETURN, DONE }

const HEIGHTMAP := "res://assets/terrain/vespera_heightmap.r16"

var crater: Crater
var player: Player
var hud: HUD
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var haze: Haze
var wake: WakeUp

var hour := WorldData.START_HOUR
var day := WorldData.START_DAY
var stage := Stage.INTRO
var found: Dictionary = {}
var inventory := {"bat": false, "knife": false, "kit": 0, "device": false, "radio": false}
var selected_slot := 0
var rook_resolved := false
var _death_timer := 0.0
var _slots := ["Fists", "", "", "", "", ""]

func _ready() -> void:
	GameState.reset()
	GameState.set_flag("black_box", "intro")
	_setup_input()
	_setup_environment()
	load_crater("vespera")
	_setup_player()
	hud = HUD.new()
	add_child(hud)
	hud.dialogue_finished.connect(_on_dialogue_finished)
	player.block_changed.connect(hud.set_block)
	hud.compass.player = player
	haze = Haze.new()
	add_child(haze)
	hud.dialogue.haze_requested.connect(haze.pulse)
	hud.dialogue.actions = {
		"GIVE_BAT": func(_a): _give_bat(),
		"FINISH_QUEST": func(_a): _finish_quest(),
		"ROOK_LEAVES": func(_a): _rook_leaves(),
		"ROOK_FIGHTS": func(_a): _rook_fights(),
		"SET_FLAG": func(a): _set_flag_action(a),
		"OPEN_VENDOR": func(_a): _say("Shops open in a later phase."),
	}
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_refresh_slots()
	_start_intro()

func load_crater(id: String) -> void:
	# Only one crater is ever loaded. A ship jump calls this after unloading the old one.
	if crater != null:
		crater.unload()
	crater = Crater.new()
	add_child(crater)
	crater.build(HEIGHTMAP)

func _setup_player() -> void:
	player = Player.new()
	player.terrain = crater.terrain
	add_child(player)
	player.position = crater.spawn_point
	player.yaw = 0.0
	player.died.connect(_on_player_died)
	crater.grass.target = player
	crater.rook.target = player
	crater.rook.fled.connect(_on_rook_fled)

func _setup_environment() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 250.0
	add_child(sun)
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _setup_input() -> void:
	var map := {
		"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
		"run": KEY_SHIFT, "crouch": KEY_CTRL, "jump": KEY_SPACE, "interact": KEY_E}
	for a in map:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		var e := InputEventKey.new()
		e.physical_keycode = map[a]
		InputMap.action_add_event(a, e)
	var c := InputEventKey.new()
	c.physical_keycode = KEY_C
	InputMap.action_add_event("crouch", c)
	if not InputMap.has_action("block"):
		InputMap.add_action("block")
		var rb := InputEventMouseButton.new()
		rb.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("block", rb)
		var qk := InputEventKey.new()
		qk.physical_keycode = KEY_Q
		InputMap.action_add_event("block", qk)
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", m)

# ---------------------------------------------------------------- time and sky
func _update_time(delta: float) -> void:
	hour += delta / WorldData.REAL_SECONDS_PER_GAME_HOUR
	if hour >= WorldData.HOURS_PER_DAY:
		hour -= WorldData.HOURS_PER_DAY
		day += 1
	var is_day := hour >= WorldData.SUNRISE_HOUR and hour < WorldData.SUNSET_HOUR
	var day_color_top := Color(0.25, 0.45, 0.8)
	var night_color := Color(0.01, 0.015, 0.05)
	var elev := 0.0
	if is_day:
		var f := (hour - WorldData.SUNRISE_HOUR) / (WorldData.SUNSET_HOUR - WorldData.SUNRISE_HOUR)
		elev = sin(PI * f)
		sun.rotation_degrees = Vector3(-(8.0 + 72.0 * elev), -50.0 + 100.0 * f, 0.0)
		sun.light_color = Color(1.0, 0.75, 0.55).lerp(Color(1.0, 0.97, 0.92), clamp(elev * 2.0, 0.0, 1.0))
		sun.light_energy = 0.15 + 1.15 * elev
	else:
		sun.rotation_degrees = Vector3(-55.0, 130.0, 0.0)
		sun.light_color = Color(0.45, 0.55, 1.0)
		sun.light_energy = 0.18
	var k: float = clamp(elev * 2.5, 0.0, 1.0)
	sky_mat.sky_top_color = night_color.lerp(day_color_top, k)
	sky_mat.sky_horizon_color = Color(0.03, 0.04, 0.09).lerp(Color(0.7, 0.75, 0.82), k)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = Color(0.02, 0.02, 0.03).lerp(Color(0.2, 0.17, 0.14), k)
	env.ambient_light_energy = 0.15 + 0.65 * k

# ---------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F3:
			hud.debug_label.visible = not hud.debug_label.visible
		elif event.keycode >= KEY_1 and event.keycode <= KEY_6 and not hud.dialogue_open:
			_use_slot(event.keycode - KEY_1)
		elif event.is_action_pressed("interact") and not hud.dialogue_open and not player.dead:
			_interact()
	if event is InputEventMouseButton and event.pressed:
		if hud.dialogue_open or get_tree().paused:
			pass
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_LEFT and not hud.dialogue_open:
			_attack()

func _attack() -> void:
	var targets: Array = []
	for n in get_tree().get_nodes_in_group("npc"):
		if n is Npc and n.attackable and not n.gone:
			targets.append(n)
	player.try_attack(targets)

func _use_slot(i: int) -> void:
	match i:
		0:
			if inventory["bat"]:
				selected_slot = 0
				player.set_weapon("Bat", 18.0)
			else:
				selected_slot = 0
				player.set_weapon("Fists", 8.0)
		1:
			if inventory["knife"]:
				selected_slot = 1
				player.set_weapon("Knife", 12.0)
		3:
			if inventory["kit"] > 0:
				inventory["kit"] -= 1
				player.heal(40.0)
				_say("Used a first aid kit.")
		5:
			if inventory["device"]:
				_say("The device is damaged. It needs repairs before it will work.")
	_refresh_slots()

func _refresh_slots() -> void:
	_slots = ["Bat" if inventory["bat"] else "Fists", "Knife" if inventory["knife"] else "", "", ("First aid x%d" % inventory["kit"]) if inventory["kit"] > 0 else "", "", "Device (damaged)" if inventory["device"] else ""]
	hud.set_slots(_slots, selected_slot)

func _say(t: String, seconds: float = 3.5) -> void:
	if hud != null:
		hud.toast(t, seconds)

# ---------------------------------------------------------------- interaction
func _nearest_target() -> Node3D:
	var best: Node3D = null
	var best_d := 2.8
	for n in get_tree().get_nodes_in_group("interactable"):
		var d: float = n.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = n
	for n in get_tree().get_nodes_in_group("npc"):
		if n is Npc and not n.gone and not n.hostile and not n.fleeing:
			var d2: float = n.global_position.distance_to(player.global_position)
			if d2 < best_d:
				best_d = d2
				best = n
	return best

func _interact() -> void:
	var t := _nearest_target()
	if t == null:
		return
	if t is Npc:
		_talk_to(t)
	elif t is Interactable:
		t.interact(player)

func _talk_to(n: Npc) -> void:
	_freeze(true)
	if n == crater.shela and stage == Stage.INTRO:
		hud.dialogue_finished.connect(_intro_done, CONNECT_ONE_SHOT)
		hud.start_conversation(player, n, "shela", "intro")
		return
	hud.start_conversation(player, n, n.npc_name.to_lower())

func _freeze(v: bool) -> void:
	player.frozen = v

func _on_dialogue_finished() -> void:
	_freeze(false)

# ---------------------------------------------------------------- quest
func _start_intro() -> void:
	# Black screen, slow fade into haze looking at the ceiling, then the camera swings to third person.
	wake = WakeUp.new()
	add_child(wake)
	wake.finished.connect(_update_objective)
	wake.begin(player, haze, hud, Vector3(1, 0, 0))
	_update_objective()

func _give_bat() -> void:
	inventory["bat"] = true
	player.set_weapon("Bat", 18.0)
	_refresh_slots()
	_say("Received: Bat (slot 1)")

func _intro_done() -> void:
	stage = Stage.TO_WRECK
	_wire_wreck_items()
	_update_objective()

func _wire_wreck_items() -> void:
	for key in crater.wreck_items:
		var it: Interactable = crater.wreck_items[key]
		it.on_interact = _on_item.bind(key)

func _on_item(_p: Player, key: String) -> void:
	# Searching near Rook before dealing with him alerts him.
	if not rook_resolved and not crater.rook.hostile and not crater.rook.gone:
		if crater.rook.global_position.distance_to(player.global_position) < 22.0:
			crater.rook.make_hostile(player)
			hud.bark("Rook", "Hey! That's mine. Get away from there!", 5.0)
	match key:
		"kit":
			inventory["kit"] += 1
			_say("Found: first aid kit")
		"knife":
			inventory["knife"] = true
			_say("Found: knife (slot 2)")
		"radio":
			inventory["radio"] = true
			_say("Found: the radio")
		"device":
			inventory["device"] = true
			_say("Found: mining device (damaged)")
	found[key] = true
	_refresh_slots()
	_update_objective()

func _set_flag_action(arg: String) -> void:
	var bits := arg.split("=", true, 1)
	GameState.set_flag(bits[0], (bits[1] if bits.size() > 1 else "true") == "true")

func _rook_leaves() -> void:
	rook_resolved = true
	GameState.set_flag("rook_resolved", true)
	crater.rook.target = player
	crater.rook.fleeing = true
	crater.rook._flee_timer = 6.0

func _rook_fights() -> void:
	crater.rook.make_hostile(player)

func _on_rook_fled(_n: Npc) -> void:
	rook_resolved = true
	GameState.set_flag("rook_resolved", true)
	_say("The scavenger ran off.")

func _update_objective() -> void:
	var t := ""
	match stage:
		Stage.INTRO:
			t = "Talk to Shela."
		Stage.TO_WRECK, Stage.SEARCH:
			var need := ["kit", "radio", "device"]
			var n := 0
			for k in need:
				if found.has(k):
					n += 1
			if n >= 3:
				stage = Stage.RETURN
				_update_objective()
				return
			stage = Stage.SEARCH if n > 0 else Stage.TO_WRECK
			t = "Quest 1: Black Box\nWalk north to the wreck and search it (%d of 3 found: first aid kit, radio, device)." % n
		Stage.RETURN:
			t = "Quest 1: Black Box\nReturn to Shela's house."
		Stage.DONE:
			t = "Quest 1 complete. (End of the first test.)"
	hud.set_objective(t)
	var names := {Stage.INTRO: "intro", Stage.TO_WRECK: "to_wreck", Stage.SEARCH: "search", Stage.RETURN: "return", Stage.DONE: "done"}
	GameState.set_flag("black_box", names[stage])
	var marks: Array = []
	if stage == Stage.INTRO:
		marks.append({"pos": crater.house_center, "kind": "main"})
	elif stage == Stage.TO_WRECK or stage == Stage.SEARCH:
		marks.append({"pos": crater.ground(WorldData.WRECK_FT), "kind": "main"})
	elif stage == Stage.RETURN:
		marks.append({"pos": crater.shela.global_position, "kind": "main"})
	hud.compass.markers = marks

func _finish_quest() -> void:
	stage = Stage.DONE
	_update_objective()
	_say("Quest complete: Black Box", 6.0)

# ---------------------------------------------------------------- death
func _on_player_died() -> void:
	_death_timer = 3.0
	hud.show_defeat(true)
	_freeze(true)

# ---------------------------------------------------------------- frame
func _process(delta: float) -> void:
	if player == null or hud == null:
		return
	_update_time(delta)
	hud.update_stats(player, hour, day)
	if player.dead:
		_death_timer -= delta
		if _death_timer <= 0.0:
			player.respawn(crater.spawn_point)
			hud.show_defeat(false)
			_freeze(false)
	if not hud.dialogue_open:
		var t := _nearest_target()
		if t == null:
			hud.set_prompt("")
		elif t is Npc:
			hud.set_prompt("[E] " + t.get_prompt())
		else:
			hud.set_prompt("[E] " + t.get_prompt())
	_update_barks(delta)
	if player.in_thin_air and player.oxygen < 0.7:
		hud.set_prompt("Thin air! Oxygen is dropping. Move away from the wreck.")
	if hud.debug_label.visible:
		var ft := Vector2(player.global_position.x, player.global_position.z) / WorldData.FT
		hud.debug_label.text = "FPS %d   pos %d, %d ft   height %d ft\nterrain: %s\nradius %d ft   oxygen line %d ft" % [Engine.get_frames_per_second(), ft.x, ft.y, int(player.global_position.y / WorldData.FT), crater.terrain.source_note, ft.length(), WorldData.OXYGEN_LINE_FT]


# ---------------------------------------------------------------- barks
var _bark_cooldown := {}

func _update_barks(delta: float) -> void:
	for k in _bark_cooldown.keys():
		_bark_cooldown[k] -= delta
		if _bark_cooldown[k] <= 0.0:
			_bark_cooldown.erase(k)
	if hud.dialogue_open or player.dead:
		return
	for n in get_tree().get_nodes_in_group("npc"):
		if not (n is Npc) or n.gone or n.hostile or n.fleeing:
			continue
		var key: String = n.npc_name
		if _bark_cooldown.has(key):
			continue
		if n.global_position.distance_to(player.global_position) > 9.0:
			continue
		var lines: Array = _bark_lines(key.to_lower())
		if lines.is_empty():
			_bark_cooldown[key] = 600.0
			continue
		hud.bark(key, lines[randi() % lines.size()])
		_bark_cooldown[key] = 60.0

var _bark_data := {}

func _bark_lines(npc_id: String) -> Array:
	if not _bark_data.has(npc_id):
		var path := "res://data/dialogue/%s.json" % npc_id
		var arr: Array = []
		if FileAccess.file_exists(path):
			var d = JSON.parse_string(FileAccess.get_file_as_string(path))
			if d is Dictionary:
				arr = d.get("barks", [])
		_bark_data[npc_id] = arr
	return _bark_data[npc_id]
