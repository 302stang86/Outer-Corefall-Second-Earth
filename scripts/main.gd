extends Node3D
# Outer Corefall: Second Earth. First test, Act 1, Vespera Basin only.
# Only the crater the player is in is loaded. Jumping to another crater will unload this one first.

enum Stage { INTRO, TO_WRECK, SEARCH, RETURN, DONE, MAKING_DO, Q2_DONE }

const HEIGHTMAP := "res://assets/terrain/vespera_heightmap.r16"

var crater: Crater
var player: Player
var hud: HUD
var sun: DirectionalLight3D
var env: Environment
var _inside_k := 0.0
var _key3d: Node3D                  # the small round key prompt that floats over whoever (or whatever) you can use
var _key3d_label: Label3D
var sky_mat: ProceduralSkyMaterial
var menu: MainMenu
var haze: Haze
var wake: WakeUp
var opening: OpeningScene
var quest2: Quest2
var free_play: FreePlay
var _last_q2 := ""

const _CraterWallScript = preload("res://scripts/crater_wall.gd")
var hour := WorldData.START_HOUR
var crater_id := "vespera"         # which crater is loaded (monster levels depend on it)
var minimap = null                  # the open mini map (M), or null
var map_fog: Node = null            # mini map fog of war (scripts/map_fog.gd)
var dest_on := false                # the player's map mark for the current crater (green diamond on the compass)
var dest_ft := Vector2.ZERO         # crater-relative feet
var quest_log = null                # the open quest log (J), or null
var level := 1                     # experience level (tw_levels.gd)
var xp := 0                        # experience toward the next level
var day := WorldData.START_DAY
var stage := Stage.INTRO
var found: Dictionary = {}
var inventory := {"bat": false, "crowbar": false, "knife": false, "kit": 0, "ration": 0, "badge": false, "device": false, "radio": false, "seed": 0, "feed": 0, "plank": false, "vise": false, "bolts": false, "jacket": false, "gp2": 0, "photo": false, "package": false, "cloth": 0, "rounds": 0, "parts": 0, "meat": 0, "repair_kit": 0, "claw": 0, "tooth": 0, "stinger": 0, "wing_plate": 0}
var selected_slot := 0
# Real game quick slots (Mitchell, Dec 28): 1 and 2 are Weapon A and Weapon B (set on the inventory screen), 3 and 4 are consumables
# dragged there on the inventory screen. The Test World keeps the older fixed slots.
var weapon_slots: Array = ["", ""]
var _weapon_seen: Array = []              # weapons already given a slot once; one put in the bag on purpose stays there
var hotkeys: Array = ["", "", "ration", "kit"]
var rook_resolved := false
var rook_path := ""                  # talk, sneak or fight
var _o2_warned := false
var _hint_device := false
var _been_at_wreck := false
var _shela_at_shed := false
var _death_timer := 0.0
var _game_started := false          # true once the opening is over; saving is only allowed then
var _last_stage := -1
var _slots := ["Fists", "", "", "", "", ""]

func _ready() -> void:
	GameSettings.load_settings()
	ParentalControls.load_cfg()
	GameState.reset()
	GameState.set_flag("black_box", "intro")
	_setup_input()
	_setup_environment()
	GameSettings.apply_quality(get_viewport(), sun, env)
	TwRelief.enabled = true                         # the real game and the Test World both use the relief ground (hills, banked roads, mud)
	GameState.relief_world = false
	# The Test World's own additions (ruined homes and their lanes, painted rocks, fox and wolf coats, extra chores) are decided while the world
	# is built, so the flag has to be right before the crater is built: true only on the one reload that a Test World start makes.
	GameState.test_world_active = true      # the real game has the same additions as the Test World now (rollback: branch before-test-world-merge)
	load_crater("vespera")
	_setup_player()
	quest2 = Quest2.new()
	add_child(quest2)
	quest2.setup(crater, player, self)
	quest2.changed.connect(_on_q2_changed)
	free_play = FreePlay.new()
	add_child(free_play)
	free_play.setup(crater, player, self)
	hud = HUD.new()
	add_child(hud)
	hud.dialogue_finished.connect(_on_dialogue_finished)
	hud.test_jump.connect(_on_test_jump)
	player.block_changed.connect(hud.set_block)
	hud.compass.player = player
	haze = Haze.new()
	add_child(haze)
	hud.dialogue.haze_requested.connect(haze.pulse)
	hud.dialogue.actions = {
		"GIVE_BAT": func(_a): _give_bat(),
		"REVEAL_NAME": func(_a): crater.shela.set_shown_name(""),
		"FINISH_QUEST": func(_a): _finish_quest(),
		"ROOK_LEAVES": func(_a): _rook_leaves(),
		"TRADE_RATION": func(_a): _trade_ration(),
		"ROOK_FIGHTS": func(_a): _rook_fights(),
		"SET_FLAG": func(a): _set_flag_action(a),
		"GIVE_SEEDS": func(_a): quest2.give_seeds(),
		"SHELA_FOLLOWS": func(_a): _shela_follow(),
		"FINISH_Q2": func(_a): _finish_q2(),
		"OPEN_VENDOR": func(a): _open_vendor(a),
	}
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_refresh_slots()
	crater.shela.set_shown_name("Unknown")
	for e in crater.examine_spots:
		var note: String = e["text"]
		e["node"].on_interact = func(_p): _say(note, 7.0)
	crater.door_note.on_interact = func(_p): _say("The door is stuck. Shela wants to talk before you go outside.", 4.0)
	if crater.door2_note != null:
		crater.door2_note.on_interact = func(_p): _say("The kitchen door is stuck. Shela wants to talk before you go outside.", 4.0)
	hud.save_requested.connect(save_to_slot)
	map_fog = load("res://scripts/map_fog.gd").new()
	map_fog.main = self
	map_fog.player = player
	add_child(map_fog)
	hud.settings_changed.connect(func(): player.mouse_sensitivity = GameSettings.mouse_sensitivity; player.camera.fov = GameSettings.fov; GameSettings.apply_quality(get_viewport(), sun, env))
	_apply_world_upgrades()
	hud.load_requested.connect(_on_load_requested)
	if SaveGame.load_slot >= 0:
		var slot := SaveGame.load_slot
		SaveGame.load_slot = -1
		GameState.skip_menu = false
		_apply_save(SaveGame.read(slot))
	elif GameState.pending_test != "":
		var pg := GameState.pending_test
		GameState.pending_test = ""
		_on_start_test_world(pg, true)
	elif GameState.skip_menu:
		GameState.skip_menu = false
		player.set_gender(GameState.gender)        # restarting keeps the chosen character
		_start_opening()
	else:
		_show_menu()

# Title screen. The 3D world stays hidden and switched off until Start Game.
func _show_menu() -> void:
	player.frozen = true
	hud.set_process_unhandled_input(false)
	get_viewport().disable_3d = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu = MainMenu.new()
	add_child(menu)
	menu.start_game.connect(_on_start_game)
	menu.load_game.connect(_on_menu_load)
	menu.start_test_world.connect(_on_start_test_world)
	menu.start_inventory.connect(_on_start_inventory)
	menu.play_opening.connect(_on_play_opening)
	menu.play_scene.connect(_on_play_scene)
	if _preview_scene != "":
		var again := _preview_scene
		_preview_scene = ""
		_on_play_scene.call_deferred(again, GameState.gender)
	elif _preview_again:
		_preview_again = false
		_on_play_opening.call_deferred(GameState.gender)

# Title screen > Test Inventory: its own screen with chests of equipment. The crater stays hidden and switched off.
const _TestInventory = preload("res://scripts/test_inventory.gd")
var inventory_test: CanvasLayer = null

func _on_start_inventory(g: String) -> void:
	menu.queue_free()
	menu = null
	crater.visible = false
	crater.process_mode = Node.PROCESS_MODE_DISABLED
	inventory_test = _TestInventory.new()
	inventory_test.gender = g
	add_child(inventory_test)
	inventory_test.closed.connect(func(): get_tree().reload_current_scene())

# Title screen > Test World page > "play the opening": just the shuttle cutscene, for looking at changes to it. When it ends (or
# is skipped with Enter) the title screen comes back. No game, no story, no saving.
func _on_play_opening(g: String) -> void:
	GameState.gender = g
	player.set_gender(g)
	menu.queue_free()
	menu = null
	get_viewport().disable_3d = false
	hud.set_process_unhandled_input(true)
	hud.game_hud.visible = false
	hud.compass.visible = false
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ShuttleInterior.new_look = true      # ChatGPT's Batch A shuttle textures, preview only
	opening = OpeningScene.new()
	add_child(opening)
	opening.finished.connect(_opening_preview_done, CONNECT_ONE_SHOT)
	opening.start()

static var _preview_again := false
static var _preview_scene := ""          # id of the title-screen cutscene to play again after the reload

# Title screen > Test World > cutscene list: the crater-jump arrival scenes. The ship is placed at the repair shop pad, the scene plays,
# and the same small menu as the opening preview comes up. Nothing is saved and no story flag is touched.
func _on_play_scene(id: String, g: String) -> void:
	GameState.gender = g
	player.set_gender(g)
	if menu != null:
		menu.queue_free()
		menu = null
	get_viewport().disable_3d = false
	hud.set_process_unhandled_input(true)
	hud.game_hud.visible = false
	hud.compass.visible = false
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_preview_scene = id
	var sh = _Ship.spawn(self, crater, player)
	await get_tree().process_frame
	sh.play_preview(id.begins_with("jump_duo"), id.ends_with("_civ"))
	await sh.preview_done
	sh.queue_free()
	_opening_preview_done()

# When the preview opening ends (or is skipped): a small menu instead of jumping straight back to the title screen.
func _opening_preview_done() -> void:
	ShuttleInterior.new_look = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.035, 0.04, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(360, 0)
	box.position = Vector2(-180, -110)
	box.add_theme_constant_override("separation", 14)
	layer.add_child(box)
	var head := Label.new()
	head.text = "Opening preview finished"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 26)
	box.add_child(head)
	var items := [["Play again", _preview_replay], ["Back to title screen", _preview_to_title], ["Close game", _preview_quit]]
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.custom_minimum_size = Vector2(360, 54)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(it[1])
		box.add_child(b)

func _preview_replay() -> void:
	_preview_again = (_preview_scene == "")
	get_tree().reload_current_scene()

func _preview_to_title() -> void:
	_preview_scene = ""
	get_tree().reload_current_scene()

func _preview_quit() -> void:
	_preview_scene = ""
	get_tree().quit()

func _on_start_game(g: String) -> void:
	GameState.gender = g
	player.set_gender(g)
	player.mouse_sensitivity = GameSettings.mouse_sensitivity
	player.camera.fov = GameSettings.fov
	menu.queue_free()
	menu = null
	get_viewport().disable_3d = false
	hud.set_process_unhandled_input(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_start_opening()

# New Game > Test World: a small flat field-test pad high above the crater. The crater is hidden and switched off,
# there is no story, no opening and no saving. Esc > Restart the test goes back to the title screen.
const _TestWorldScript = preload("res://scripts/test_world.gd")
var test_world: Node3D = null
const _PaintedLookScript = preload("res://scripts/painted_look.gd")
const _RuinHomes = preload("res://scripts/tw_ruin_homes.gd")
const _Cemetery = preload("res://scripts/tw_cemetery.gd")
# By file path, not by name: a new script's name is unknown until the Godot editor has scanned it.
const _Natives = preload("res://scripts/tw_natives.gd")
const _Monsters = preload("res://scripts/tw_monsters.gd")
const _Levels = preload("res://scripts/tw_levels.gd")
const _QuestLog = preload("res://scripts/tw_quest_log.gd")
const _MiniMap = preload("res://scripts/tw_minimap.gd")
const _ArchData = preload("res://scripts/tw_orrery_arch_data.gd")
const _ArchExtra = preload("res://scripts/tw_orrery_arch_data_extra.gd")
const QUEST_XP := {"black_box": 150, "making_do": 250, "photo": 60, "package": 60, "package_fight": 30, "shop": 120}      # experience for finishing a quest (placeholders)
const _Gear = preload("res://scripts/tw_gear.gd")
const _Guns = preload("res://scripts/tw_guns.gd")
var _painted = null   # painted-look preview (Test World only); L swaps it on and off

# The same gear, guns and creatures in the real game (rollback: branch field-test-24-before-real-game-gear). saved = the save file, or empty for
# a new game or a save made before this existed.
var _gear = null
var _guns = null
const _Ship = preload("res://scripts/tw_ship.gd")
const _WreckGraves = preload("res://scripts/tw_wreck_graves.gd")
const _Side = preload("res://scripts/tw_side_quests.gd")
const _Vendor = preload("res://scripts/tw_vendor.gd")
var _side = null
var _ship = null                 # Test World only: the crater transfer ship (Aurelian Patrol) at the repair shop
func _add_gear(saved := {}) -> void:
	if _gear != null:
		return
	var g: Dictionary = saved.get("gear", {})
	if g.is_empty() and not saved.is_empty():
		# a loaded save made before gear was saved: the borrowed clothes on, no wardrobe tutorial
		g = {"worn": {"shirt": _Gear.START[0], "pants": _Gear.START[1], "footwear": _Gear.START[2]}, "tutorial_done": true}
	_gear = _Gear.spawn(self, crater, player, g)
	_add_act1_extras()
	# the crowbar is in the toolbox in the shed now (tw_gear.gd)
	# Guns, the practice bench and the firing range are Test World only (Mitchell, Dec 28): not built in the real game.
	# A save made while they existed still loads; its "guns" entry is simply not used.
	# Act 1 monsters (Dromak, Minsect) with attacks and drops. Vaelith and the Alegsa are Act 2 and are not in the real game for now.
	_Monsters.spawn(self, crater, player)

# Stylized Act 1 content now in the real game too (Mitchell, Dec 29: stylized props go in the real game; rollback branch before-act1-promote):
# fresh crew graves at the wreck, the burned house, Tobias's photo, Brenna's package, Hollis's shop and Rook as keeper.
func _add_act1_extras() -> void:
	if _side != null or GameState.test_play:
		return
	_WreckGraves.build(crater)
	_side = _Side.spawn(self, crater, player, _ruin_homes, _gear)

func _on_start_test_world(g: String, full: bool = false) -> void:
	GameState.gender = g
	GameState.test_world_active = true
	GameState.test_play = true
	player.set_gender(g)
	player.mouse_sensitivity = GameSettings.mouse_sensitivity
	player.camera.fov = GameSettings.fov
	if menu != null:
		menu.queue_free()
		menu = null
	if not full:
		crater.visible = false
		crater.process_mode = Node.PROCESS_MODE_DISABLED
		test_world = _TestWorldScript.new()
		add_child(test_world)
		test_world.build()
	get_viewport().disable_3d = false
	hud.set_process_unhandled_input(true)
	hud.game_hud.visible = true
	hud.compass.visible = full
	hud.debug_label.visible = true
	haze.set_strength(0.0, 0.1)
	player.frozen = false
	if full:
		# The very same crater as the real game (same code, nothing copied), no opening, no saving. Starts at the shed
		# with the story items already found (same as the F7 shortcut).
		_on_test_jump("shed")
		_apply_world_upgrades()
		_Natives.spawn(self, crater, player)      # one Dromak and one Vaelith to look at, Test World start only
		_Monsters.spawn(self, crater, player, true)   # a small Minsect horde to walk up to, Test World start only
		_gear = _Gear.spawn(self, crater, player)         # test chests near Shela's house and the backpack in the shed
		_guns = _Guns.spawn(self, crater, player)         # aiming, firing, ammunition and reloading, with a bench and practice targets
		_WreckGraves.build(crater)                         # Test World only: fresh crew graves at the wreck (no headstones) instead of covered bodies
		_side = _Side.spawn(self, crater, player, _ruin_homes, _gear)   # Test World only: Rook as keeper, the burned house, Tobias, Brenna and Hollis quests
		_ship = _Ship.spawn(self, crater, player)         # the Patrol at the repair shop: E opens the world map, then the arrival scene
	else:
		player.global_position = test_world.spawn_point
		player.velocity = Vector3.ZERO
	_game_started = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if full:
		if _painted != null and not _painted.missing.is_empty():
			hud.toast("Painted pictures not found (%d). Close and reopen the Godot project so it imports them. L swaps looks." % _painted.missing.size(), 12.0)
		else:
			hud.toast("Test world: the real crater in the Painted Frontier look. L swaps painted / realistic, T changes the time of day, K tries shadow looks, F3 numbers, F4 speed test, F8 goes to the Patrol (E to fly), Esc menu.", 9.0)
		return
	hud.toast("Test pad: houses A, B, C, a shed and the repair shop on flat ground. F3 numbers, F4 speed test, Esc menu.", 8.0)

var _upgraded := false
var _ragdoll: TwRagdoll = null
var _ruin_homes: Array = []      # Test World only: the five boarded homes in the east ruins

# Experience from kills (animals and monsters). A level raises carry weight, health, stamina, attack and defense (tw_levels.gd).
func add_xp(n: int) -> void:
	if n <= 0 or level >= _Levels.MAX_LEVEL:
		return
	xp += n
	var leveled := false
	while level < _Levels.MAX_LEVEL and xp >= _Levels.need(level):
		xp -= _Levels.need(level)
		level += 1
		leveled = true
	if leveled:
		apply_level(true)
		hud.toast(_Levels.level_up_text(level), 6.0)
	else:
		apply_level(false)
		hud.toast("+%d XP" % n, 2.0)

func apply_level(heal: bool) -> void:
	if player == null:
		return
	player.max_health = _Levels.max_health(level)
	player.max_stamina = _Levels.max_stamina(level)
	player.attack_mult = _Levels.attack_mult(level)
	var gd := _Levels.gear_defense(_gear.screen.worn) if _gear != null and _gear.screen != null else 0.0
	player.defense = minf(_Levels.defense(level) + gd, _Levels.TOTAL_DEFENSE_CAP)
	if heal:
		player.health = player.max_health
		player.stamina = player.max_stamina
	if hud != null:
		hud.level_text = _Levels.hud_text(level, xp)

# Everything the field tests proved out, now part of the real game too: painted look, painted-style props, the quad, wildlife,
# survivor routines, soft shadows. Built once, right after the crater and its quests exist.
func _apply_world_upgrades() -> void:
	apply_level(false)
	if _upgraded:
		return
	_upgraded = true
	# Speed trial (Test World only): trees farther than about 200 ft draw as a cheaper copy of the same tree.
	var lod_groups := 0
	for c in crater.get_children():
		if c.get_class() == "Node3D":
			var has_mm := false
			for cc in c.get_children():
				if cc is MultiMeshInstance3D:
					has_mm = true
			if has_mm:
				lod_groups += TreeMaker.add_far_lod(c as Node3D)
	_shed_floor_patch()
	TwProps.apply(self, crater)         # stand-in boxes become painted-style models (Test World only), before the painted look is applied
	if GameState.test_world_active:
		_ruin_homes = _RuinHomes.build(crater)      # Test World only: whole boarded homes replace the broken wall corners in the east ruins
	_painted = _PaintedLookScript.new()
	_painted.apply(crater)
	_painted.apply(free_play)           # caches, dock and the shop door live under these two, not under the crater
	_painted.apply(quest2)
	_painted.apply_modern(crater)
	_painted.apply_shutters(crater)
	if not _ruin_homes.is_empty():
		_painted.apply_ruin_homes(_ruin_homes)
		_RuinHomes.dress(crater, _ruin_homes)      # boards, soot and burnt ground go on after the painted look so it never recolours them
	if GameState.test_world_active:
		_Cemetery.build(crater)                    # Test World only: the community cemetery, after the painted look so it keeps its own stone colours
	_painted.fix_hull_overlaps(crater)
	_ship_engine_colliders()
	TwQuad.spawn(self, crater, player, crater.shela)   # Test World only: the drivable quad beside the shed
	TwWildlife.spawn(self, crater, player)             # Test World only: rabbits, deer, stray dogs and cats
	TwNpcLife.spawn(self, crater, player)              # the survivors have chores, meet to talk, go home at night
	if _ragdoll == null:
		_ragdoll = TwRagdoll.spawn(self, player)         # the Main Character, Shela and survivors can go down as ragdolls (quad crashes, wolves)
	_painted_env(true)
	_shadow_i = 5   # the Test World starts on shadow look 6 (painted soft fade); K still tries the others
	_shadow_step(true)

func load_crater(id: String) -> void:
	crater_id = id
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
	GameSettings.apply_input()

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
		sun.rotation_degrees = _sun_rot(Vector3(-(8.0 + 72.0 * elev), -50.0 + 100.0 * f, 0.0))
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
	# Inside a building the sky's ambient light is mostly shut out, so rooms get their depth from their own lamps.
	var inside_target := 1.0 if (player != null and player.ceiling_y < INF) else 0.0
	_inside_k = lerpf(_inside_k, inside_target, clampf(delta * 3.0, 0.0, 1.0))
	env.ambient_light_energy *= 1.0 - 0.55 * _inside_k
	if crater != null:
		crater.outside_glow = 1.0 - k
		_CraterWallScript.set_night(1.0 - k)
	if opening != null and is_instance_valid(opening) and opening.running:
		env.ambient_light_energy = 0.1      # the shuttle cabin is lit by its own lights
		sun.light_energy = 0.0

# Test World only: the ground pokes up through the shed floor along one wall. This lays a solid floor (look and collision)
# over the shed's inside, at the height of the highest ground under it.
func _shed_floor_patch() -> void:
	var g: Vector3 = crater.shed_center
	var top := g.y + 0.05
	for xi in range(-4, 5):
		for zi in range(-5, 6):
			top = maxf(top, crater.terrain.height_at(g.x + xi * 0.55, g.z + zi * 0.55))
	top += 0.01
	print("shed floor patch: raised ", snappedf(top - (g.y + 0.05), 0.001), " m over the old slab top")
	if top - (g.y + 0.05) > 0.4:
		return   # too much of a step; leave the shed as it was
	var size := Vector3(4.66, 0.5, 5.26)
	var body := StaticBody3D.new()
	body.position = Vector3(g.x, top - size.y * 0.5, g.z)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	var floor_m: Node3D = ModelUtil.spawn("tw_shed_floor_v1")
	if floor_m != null:
		# Painted concrete slab, origin at the top centre; the body centre is half the thickness below the top.
		floor_m.position = Vector3(0.0, size.y * 0.5, 0.0)
		body.add_child(floor_m)
		crater.add_child(body)
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.56, 0.53, 0.5)
	mat.roughness = 0.95
	mi.material_override = mat
	body.add_child(mi)
	crater.add_child(body)

# ---------------------------------------------------------------- speed test (F4)
# Each press switches off one more feature, so the F3 FPS shows what each one costs. After the last step it resets.
var _perf_i := 0
var _clock_i := -1
var _perf_hidden: Array = []
var _perf_pos := Vector3.ZERO

var _perf_stopped: Array = []   # [node, was processing, was physics processing]

# Step 7 helper: switches off the per-frame scripts under a node (collision stays), remembering exactly what it stopped.
func _perf_stop_scripts(n: Node) -> void:
	var pr := n.is_processing()
	var ph := n.is_physics_processing()
	if pr or ph:
		_perf_stopped.append([n, pr, ph])
		n.set_process(false)
		n.set_physics_process(false)
	for c in n.get_children():
		_perf_stop_scripts(c)

func _perf_restart_scripts() -> void:
	for e in _perf_stopped:
		if is_instance_valid(e[0]):
			(e[0] as Node).set_process(e[1])
			(e[0] as Node).set_physics_process(e[2])
	_perf_stopped.clear()

func _perf_hide(nodes: Array) -> void:
	for n in nodes:
		if n is Node3D and (n as Node3D).visible:
			(n as Node3D).visible = false
			_perf_hidden.append(n)

func _perf_step() -> void:
	var vp := get_viewport()
	_perf_i = (_perf_i + 1) % 13
	if _perf_i == 1:
		_perf_pos = player.global_position
	elif player.global_position.y < _perf_pos.y - 8.0:
		player.respawn(_perf_pos + Vector3(0, 0.5, 0))   # a step must never leave you under the world
	# start from everything on
	crater.visible = true
	_perf_restart_scripts()
	for hn in _perf_hidden:
		if is_instance_valid(hn):
			(hn as Node3D).visible = true
	_perf_hidden.clear()
	var cum := _perf_i if _perf_i <= 5 else 0
	crater.grass.visible = true
	var ring := crater.get_node_or_null("CraterWallRing") as Node3D
	if ring != null:
		ring.visible = true
	sun.shadow_enabled = true
	env.ssao_enabled = GameSettings.quality >= 1
	vp.scaling_3d_scale = 0.85 if GameSettings.quality == 0 else 1.0
	var label := "0: everything on"
	if cum >= 1:
		crater.grass.visible = false
		label = "1: grass off"
	if cum >= 2:
		sun.shadow_enabled = false
		label = "2: grass + sun shadows off"
	if cum >= 3:
		env.ssao_enabled = false
		label = "3: + ambient occlusion off"
	if cum >= 4 and ring != null:
		ring.visible = false
		label = "4: + crater wall off"
	if cum >= 5:
		vp.scaling_3d_scale = 0.5
		label = "5: + half resolution"
	if _perf_i == 6:
		crater.visible = false
		label = "6: ALL crater drawing hidden, its scripts still run (the world disappears: that is expected)"
	elif _perf_i == 7:
		_perf_stop_scripts(crater)
		label = "7: crater scripts stopped, drawing still on (things freeze: expected)"
	elif _perf_i >= 8:
		var trees: Array = []
		var other: Array = []
		for c in crater.get_children():
			if not (c is Node3D) or c == crater.terrain or c == crater.grass:
				continue
			var is_tree := c.get_class() == "Node3D"
			if is_tree:
				var has_mm := false
				for cc in c.get_children():
					if cc is MultiMeshInstance3D:
						has_mm = true
				is_tree = has_mm
			(trees if is_tree else other).append(c)
		if _perf_i >= 11:
			var npcs: Array = []
			for c in crater.get_children():
				if c is Npc:
					npcs.append(c)
			if _perf_i == 11:
				_perf_hide(npcs)
				label = "11: only the %d people hidden" % npcs.size()
			else:
				for n in npcs:
					_perf_stop_scripts(n)
				label = "12: only the %d people frozen (scripts and animation stopped), still drawn" % npcs.size()
		elif _perf_i == 8:
			_perf_hide(trees)
			label = "8: only the trees hidden (%d groups)" % trees.size()
		elif _perf_i == 9:
			_perf_hide([crater.terrain])
			label = "9: only the ground (terrain) hidden"
		else:
			_perf_hide(other)
			label = "10: everything except ground, trees and grass hidden (%d things)" % other.size()
	hud.toast("Speed test " + label, 6.0)

# ---------------------------------------------------------------- shadow test (K, Test World only)
# Each press tries a softer / sharper shadow setting so the shed shadow edge can be compared. Everything is applied at run
# time only and put back by step 0 and when this scene is closed; nothing is saved.
# Wrecked ship (Test World only): the three rear engine casings run out to z 7.6 but the shipped collision boxes stop at
# z 5.55, so the player walked into them. Round casings get round collision (cylinders along the ship's length).
func _ship_engine_colliders() -> void:
	var hull := crater.get_node_or_null("ShuttleHull") as Node3D
	if hull == null:
		return
	var body := StaticBody3D.new()
	body.name = "EngineCasings"
	body.add_to_group("no_climb")   # round casings have no flat top to climb onto, so the climb grab only trapped the player
	hull.add_child(body)
	# Boxes, the same kind of shape every other part of the wreck uses (round shapes caught the walking capsule).
	# [x, y, z centre, width, height, length] in hull space: centre casing, then port and starboard casings
	for e in [[0.0, 1.03, 6.5, 2.6, 2.6, 2.0], [-2.25, 0.53, 6.4, 1.5, 1.5, 1.8], [2.25, 0.53, 6.4, 1.5, 1.5, 1.8]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(e[3], e[4], e[5])
		cs.shape = bx
		cs.position = Vector3(e[0], e[1], e[2])
		body.add_child(cs)

var _shadow_i := 0
var _steady_sun := false   # Test World shadow test only: the sun turns in small steps instead of every frame

func _sun_rot(v: Vector3) -> Vector3:
	if not _steady_sun:
		return v
	return Vector3(snappedf(v.x, 0.25), snappedf(v.y, 0.25), 0.0)

func _shadow_reset() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)   # Godot's default
	GameSettings.apply_quality(get_viewport(), sun, env)
	sun.shadow_blur = 1.0
	sun.shadow_opacity = 1.0
	sun.shadow_bias = 0.1            # Godot's defaults
	sun.shadow_normal_bias = 2.0
	sun.directional_shadow_blend_splits = false
	_steady_sun = false

func _shadow_step(silent := false) -> void:
	_shadow_i = (_shadow_i + 1) % 9
	_shadow_reset()
	var vp := get_viewport()
	var label := "0: as the game ships (Medium)"
	if _shadow_i >= 1 and _shadow_i <= 5:
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if _shadow_i == 1 else RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		label = "1: softer shadow edge (filter medium)" if _shadow_i == 1 else "2: softer shadow edge (filter high)"
	if _shadow_i >= 3 and _shadow_i <= 8:
		RenderingServer.directional_shadow_atlas_set_size(4096, true)
		label = "3: filter high + bigger shadow picture (4096)"
	if _shadow_i >= 4 and _shadow_i <= 8:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		label = "4: + four shadow layers (near shadows sharper)"
	if _shadow_i == 5:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 1.0
		label = "5: + full resolution (no upscaling)"
	if _shadow_i == 6:
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		sun.shadow_blur = 2.0
		sun.shadow_opacity = 0.85
		# stripes up close on walls and the wrecked ship = shadow acne: push the shadow off the surface a little more
		# and blend the shadow layers so their seams do not show
		sun.shadow_bias = 0.3
		sun.shadow_normal_bias = 3.5
		sun.directional_shadow_blend_splits = true
		label = "6: painted soft fade (filter high, 4096, four layers, blur 2, shadow 85%, stripe fix)"
	if _shadow_i >= 7:
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		sun.shadow_blur = 2.0
		sun.shadow_opacity = 0.85
		sun.shadow_bias = 0.3
		sun.shadow_normal_bias = 3.5
		sun.directional_shadow_blend_splits = true
		_steady_sun = true
		label = "7: painted soft fade + steady sun (turns in small steps)"
	if _shadow_i == 8:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 1.0
		label = "8: painted soft fade + steady sun + full resolution"
	if not silent:
		hud.toast("Shadow test " + label + "  (K = next)", 6.0)

func _exit_tree() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)

# Painted Frontier: slightly richer colour on the whole picture (Test World only).
func _painted_env(on: bool) -> void:
	env.adjustment_enabled = on
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.03
	env.adjustment_brightness = 1.05

# ---------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if menu != null or inventory_test != null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_J and quest_log == null and (_game_started or GameState.test_play) and player != null and not player.dead and not player.frozen:
			_QuestLog.open(self, player)
			return
		if event.keycode == KEY_M and minimap == null and quest_log == null and (_game_started or GameState.test_play) and player != null and not player.dead and not player.frozen:
			_MiniMap.open(self, player)
			return
		if event.keycode == KEY_L and _painted != null:
			_painted.set_on(not _painted.painted_on)
			_painted_env(_painted.painted_on)
			hud.toast("Look: " + ("painted preview" if _painted.painted_on else "realistic"), 3.0)
		elif event.keycode == KEY_T and GameState.test_play:
			var hrs := [12.0, 17.5, 22.0, 5.0]
			_clock_i = (_clock_i + 1) % hrs.size()
			hour = hrs[_clock_i]
			hud.toast("Test clock: %02d:00 (T cycles midday, evening, night, dawn)" % int(hour), 4.0)
		elif event.keycode == KEY_G and GameState.test_play and _painted != null and hud.dialogue_open == false:
			if _ragdoll == null:
				_ragdoll = TwRagdoll.spawn(self, player)      # Test World only: ragdoll prototype on the Main Character
			_ragdoll.toggle()
		elif event.keycode == KEY_K and GameState.test_play:
			_shadow_step()
		elif event.keycode == KEY_H and GameState.test_play and _painted != null:
			_painted.set_shutters(not _painted.shutters_on)
			hud.toast("Window shutters: " + ("on" if _painted.shutters_on else "off (old boards)") + "  (H switches)", 3.0)
		elif event.keycode == KEY_F9 and GameState.test_play:
			var qr: bool = not bool(GameState.get_flag("quad_repaired"))
			GameState.set_flag("quad_repaired", qr)
			hud.toast("Test: quad " + ("repaired" if qr else "broken again"), 3.0)
		elif event.keycode == KEY_F8 and GameState.test_play and _ship != null and not hud.dialogue_open and not _ship.busy:
			_f8_to_patrol()
		elif event.keycode == KEY_F6:
			_on_test_jump("wreck")
		elif event.keycode == KEY_F7:
			_on_test_jump("shed")
		elif event.keycode == KEY_F3:
			hud.debug_label.visible = not hud.debug_label.visible
		elif event.keycode == KEY_F4:
			_perf_step()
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
			# Clicking next to anything with an [E] prompt (a peaceful person, a search spot, a door) does the same as E. Otherwise it attacks.
			if _nearest_target() != null and not player.dead and not (player.gun != null and player.gun.aiming):
				_interact()
			else:
				_attack()

func _poll_pad() -> void:
	if not GameSettings.pad_mode or menu != null or inventory_test != null or get_tree().paused or hud.dialogue_open or player.dead:
		return
	if Input.is_action_just_pressed("pad_interact"):
		_interact()
	elif Input.is_action_just_pressed("pad_attack"):
		_attack()
	if Input.is_action_just_pressed("pad_next"):
		_cycle_slot(1)
	elif Input.is_action_just_pressed("pad_prev"):
		_cycle_slot(-1)

func _cycle_slot(d: int) -> void:
	if player.gun != null:
		player.gun.cycle(d)
		return
	for i in range(1, 7):
		var idx := posmod(selected_slot + d * i, 6)
		_use_slot(idx)
		if selected_slot == idx:
			return

func _attack() -> void:
	if player.riding != null or (player.gun != null and player.gun.cur != ""):
		return                               # a gun in hand fires instead (scripts/tw_guns.gd)
	var targets: Array = []
	for n in get_tree().get_nodes_in_group("npc"):
		if n is Npc and n.attackable and not n.gone:
			targets.append(n)
	for a in get_tree().get_nodes_in_group("wildlife"):
		targets.append(a)                    # Test World animals (the group is empty in the normal game)
	player.try_attack(targets)

func _use_slot(i: int) -> void:
	if GameState.test_play:
		_use_slot_legacy(i)
		return
	match i:
		0, 1:
			var key := String(weapon_slots[i])
			if key != "" and bool(inventory.get(key, false)):
				selected_slot = i
				match key:
					"bat": player.set_weapon("Bat", 18.0)
					"crowbar": player.set_weapon("Crowbar", 22.0)
					"knife": player.set_weapon("Knife", 12.0)
			elif i == 0:
				selected_slot = 0
				player.set_weapon("Fists", 8.0)
		2, 3:
			match String(hotkeys[i]):
				"ration":
					if inventory["ration"] > 0:
						inventory["ration"] -= 1
						player.heal(15.0)
						player.stamina = player.max_stamina
						_say("Ate a ration.")
						_sync_flags()
				"kit":
					if inventory["kit"] > 0:
						inventory["kit"] -= 1
						player.heal(40.0)
						_say("Used a first aid kit.")
		5:
			if inventory["device"]:
				_say("The device is damaged. It needs repairs before it will work.")
	_refresh_slots()

func _use_slot_legacy(i: int) -> void:
	match i:
		0:
			if inventory["bat"] and inventory["crowbar"] and selected_slot == 0:
				_melee = "Crowbar" if _melee == "Bat" else "Bat"      # slot 1 pressed again: swap between the two
			selected_slot = 0
			if inventory["crowbar"] and (_melee == "Crowbar" or not inventory["bat"]):
				_melee = "Crowbar"
				player.set_weapon("Crowbar", 22.0)
			elif inventory["bat"]:
				_melee = "Bat"
				player.set_weapon("Bat", 18.0)
			else:
				player.set_weapon("Fists", 8.0)
		1:
			if inventory["knife"]:
				selected_slot = 1
				player.set_weapon("Knife", 12.0)
		2:
			if inventory["ration"] > 0:
				inventory["ration"] -= 1
				player.heal(15.0)
				player.stamina = player.max_stamina
				_say("Ate a ration.")
				_sync_flags()
		3:
			if inventory["kit"] > 0:
				inventory["kit"] -= 1
				player.heal(40.0)
				_say("Used a first aid kit.")
		5:
			if inventory["device"]:
				_say("The device is damaged. It needs repairs before it will work.")
	_refresh_slots()

func _slot4_text() -> String:
	var bits: Array = []
	if int(inventory.get("seed", 0)) > 0:
		bits.append("Seeds x%d" % int(inventory["seed"]))
	if int(inventory.get("feed", 0)) > 0:
		bits.append("Goat feed")
	for k in [["parts", "Parts"], ["cloth", "Cloth"], ["rounds", "Rounds"], ["meat", "Raw meat"], ["claw", "Claws"], ["tooth", "Teeth"], ["stinger", "Stingers"], ["wing_plate", "Wing plates"]]:
		if int(inventory.get(k[0], 0)) > 0:
			bits.append("%s x%d" % [k[1], int(inventory[k[0]])])
	return ", ".join(bits)

var _melee := "Bat"                  # what slot 1 holds when both the bat and the crowbar are owned

func _melee_label() -> String:
	if inventory["bat"] and inventory["crowbar"]:
		return _melee + " (press 1 to swap)"
	if inventory["crowbar"]:
		return "Crowbar"
	return "Bat" if inventory["bat"] else "Fists"

# The crowbar lies on the workbench in the shed: optional, a little heavier than the bat (Shela mentions it). Real game only.
var _crowbar_spot: Interactable = null
var _crowbar_model: Node3D = null
func _build_crowbar() -> void:
	if inventory["crowbar"] or _crowbar_spot != null:
		return
	await get_tree().create_timer(1.6).timeout      # the shed must be in the physics world first
	if inventory["crowbar"] or crater == null:
		return
	var g: Vector3 = crater.shed_center
	var at := g + Vector3(-1.95, 2.0, -0.55)           # over the workbench on the west wall
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 3.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	at.y = hit["position"].y + 0.03 if not hit.is_empty() else g.y + 0.98
	_crowbar_model = ModelUtil.spawn("weapon_crowbar")
	if _crowbar_model != null:
		add_child(_crowbar_model)
		_crowbar_model.global_position = at
		_crowbar_model.rotation_degrees = Vector3(90.0, 8.0, 0.0)      # lying flat along the bench
	_crowbar_spot = Interactable.new()
	_crowbar_spot.prompt = "Take the crowbar"
	_crowbar_spot.one_shot = true
	_crowbar_spot.on_interact = _take_crowbar
	add_child(_crowbar_spot)
	_crowbar_spot.global_position = at + Vector3(0, 0.2, 0)

func _take_crowbar(_p: Player) -> void:
	inventory["crowbar"] = true
	if _crowbar_model != null and is_instance_valid(_crowbar_model):
		_crowbar_model.queue_free()
	if _crowbar_spot != null and is_instance_valid(_crowbar_spot):
		_crowbar_spot.remove_from_group("interactable")
		_crowbar_spot.queue_free()
	_crowbar_spot = null
	_melee = "Crowbar"
	player.set_weapon("Crowbar", 22.0)
	selected_slot = 0
	_refresh_slots()
	_say("Received: Crowbar (slot 1). Press 1 again to swap between the crowbar and the bat.", 6.0)

# New weapons take the first free weapon slot once. Lost ones leave their slot.
func auto_weapons() -> void:
	for k in ["bat", "crowbar", "knife"]:
		if bool(inventory.get(k, false)):
			if not (k in _weapon_seen):
				_weapon_seen.append(k)
				if not (k in weapon_slots):
					for s in 2:
						if String(weapon_slots[s]) == "":
							weapon_slots[s] = k
							break
		else:
			_weapon_seen.erase(k)
			for s in 2:
				if String(weapon_slots[s]) == k:
					weapon_slots[s] = ""

# The inventory screen closed: counts, weapon slots and what is carried may have changed.
func after_inventory() -> void:
	_sync_flags()
	auto_weapons()
	# What is in the hand stays there (Mitchell, Dec 28). It only goes when that weapon is no longer in a weapon slot.
	var held := String(player.weapon_name).to_lower()
	if held in ["bat", "crowbar", "knife"]:
		var at := weapon_slots.find(held)
		if at >= 0:
			selected_slot = at
		else:
			selected_slot = 0
			player.set_weapon("Fists", 8.0)
	_refresh_slots()
	if has_method("_update_objective"):
		_update_objective()

func _slot_name(key: String) -> String:
	return {"bat": "Bat", "crowbar": "Crowbar", "knife": "Knife"}.get(key, "")

func _refresh_slots() -> void:
	if not GameState.test_play:
		auto_weapons()
		var w0 := _slot_name(String(weapon_slots[0]))
		_slots = [w0 if w0 != "" else "Fists", _slot_name(String(weapon_slots[1])), ("Rations x%d" % inventory["ration"]) if String(hotkeys[2]) == "ration" and inventory["ration"] > 0 else (("First aid x%d" % inventory["kit"]) if String(hotkeys[2]) == "kit" and inventory["kit"] > 0 else ""), ("First aid x%d" % inventory["kit"]) if String(hotkeys[3]) == "kit" and inventory["kit"] > 0 else (("Rations x%d" % inventory["ration"]) if String(hotkeys[3]) == "ration" and inventory["ration"] > 0 else ""), _slot4_text(), "Device (damaged)" if inventory["device"] else ""]
		hud.set_slots(_slots, selected_slot)
		return
	_slots = [_melee_label(), "Knife" if inventory["knife"] else "", ("Rations x%d" % inventory["ration"]) if inventory["ration"] > 0 else "", ("First aid x%d" % inventory["kit"]) if inventory["kit"] > 0 else "", _slot4_text(), "Device (damaged)" if inventory["device"] else ""]
	hud.set_slots(_slots, selected_slot)

func _say(t: String, seconds: float = 3.5) -> void:
	if hud != null:
		hud.toast(t, seconds)

# ---------------------------------------------------------------- interaction
func _nearest_target() -> Node3D:
	var best: Node3D = null
	# People: about 5 ft. Things (doors, search spots): about 6.5 ft. The closest one wins.
	var best_d := 2.0
	for n in get_tree().get_nodes_in_group("interactable"):
		var d: float = n.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = n
	for n in get_tree().get_nodes_in_group("npc"):
		if n is Npc and not n.gone and not n.hostile and not n.fleeing:
			var d2: float = n.global_position.distance_to(player.global_position)
			if d2 < minf(best_d, 1.6):
				best_d = d2
				best = n
	return best

func _make_key3d() -> void:
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var d := Vector2(x - 47.5, y - 47.5).length()
			var a := clampf(47.0 - d, 0.0, 1.0)
			var ring := clampf(1.0 - absf(d - 43.0) / 3.0, 0.0, 1.0)
			var col := Color(0.02, 0.07, 0.1, 0.8).lerp(Color(0.25, 0.85, 1.0, 1.0), ring)
			col.a *= a
			img.set_pixel(x, y, col)
	var spr := Sprite3D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.pixel_size = 0.0026
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.no_depth_test = true
	spr.shaded = false
	spr.render_priority = 10
	_key3d_label = Label3D.new()
	_key3d_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_key3d_label.no_depth_test = true
	_key3d_label.shaded = false
	_key3d_label.render_priority = 11
	_key3d_label.font_size = 64
	_key3d_label.pixel_size = 0.0021
	_key3d_label.outline_size = 6
	_key3d_label.outline_modulate = Color(0, 0.05, 0.08, 1)
	_key3d = Node3D.new()
	_key3d.visible = false
	_key3d.add_child(spr)
	_key3d.add_child(_key3d_label)
	add_child(_key3d)

# Floats the key prompt over the target: above a person's head, or just above a thing you can use.
func _show_key3d(t: Node3D) -> void:
	if _key3d == null:
		_make_key3d()
	if t == null:
		_key3d.visible = false
		return
	_key3d_label.text = GameSettings.interact_key()
	var lift := 2.65 if t is Npc else 1.3
	_key3d.global_position = t.global_position + Vector3(0, lift, 0)
	_key3d.visible = true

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
		# Real game: the player wakes in underwear. Shela offers the wardrobe clothes first, the bat and the open door come once they are on.
		if _gear == null or GameState.test_play or (_gear.tutorial_done() and not _gear.wardrobe_on):
			# Test World, or an older save that is already past the tutorial: the whole old intro in one go.
			hud.dialogue_finished.connect(_intro_done, CONNECT_ONE_SHOT)
			hud.start_conversation(player, n, "shela", "intro_full")
		elif not _gear.wardrobe_on:
			hud.dialogue_finished.connect(_clothes_offered, CONNECT_ONE_SHOT)
			hud.start_conversation(player, n, "shela", "intro")
		elif not _gear.is_dressed():
			_freeze(false)
			hud.bark("Shela", _repeat_line(), 5.0)
		else:
			hud.dialogue_finished.connect(_intro_done, CONNECT_ONE_SHOT)
			hud.start_conversation(player, n, "shela", "intro_dressed")
		return
	hud.start_conversation(player, n, n.npc_name.to_lower())

# Shela while the player is not dressed yet: one of the lines in shela.json "repeat_undressed", picked by weight (w).
func _repeat_line() -> String:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue/shela.json"))
	var list: Array = d.get("repeat_undressed", []) if d is Dictionary else []
	if list.is_empty():
		return "Go get changed. We can talk afterward."
	var total := 0.0
	for e in list:
		total += float(e.get("w", 1))
	var r := randf() * total
	for e in list:
		r -= float(e.get("w", 1))
		if r <= 0.0:
			return str(e["t"])
	return str(list[0]["t"])

func _freeze(v: bool) -> void:
	player.frozen = v

func _on_dialogue_finished() -> void:
	_freeze(false)

# ---------------------------------------------------------------- quest
func _start_opening() -> void:
	# Act 1, Scene 0: the shuttle descent and crash, then the wake-up.
	_add_gear()
	hud.game_hud.visible = false
	hud.compass.visible = false
	player.frozen = true
	ShuttleInterior.new_look = true      # the updated opening (Stage 2 shuttle textures, grade, sound, fire, crew clothes) is the real opening now
	opening = OpeningScene.new()
	add_child(opening)
	opening.finished.connect(_opening_done, CONNECT_ONE_SHOT)
	opening.start()

func _opening_done() -> void:
	ShuttleInterior.new_look = false
	_game_started = true
	hud.compass.visible = true
	_start_intro()

func _start_intro() -> void:
	# Black screen, slow fade into haze looking at the ceiling, then the camera swings to third person.
	wake = WakeUp.new()
	add_child(wake)
	wake.finished.connect(_update_objective)
	wake.begin(player, haze, hud, Vector3(1, 0, 0), crater.house_center)
	_update_objective()

func _give_bat() -> void:
	inventory["bat"] = true
	if GameState.test_play:
		player.set_weapon("Bat", 18.0)
	_refresh_slots()
	var at := weapon_slots.find("bat")
	_say("Received: Bat (slot 1)" if GameState.test_play else ("Received: Bat. It is in weapon slot %d. Press %d to hold it." % [at + 1, at + 1] if at >= 0 else "Received: Bat. It is in your backpack. Press Tab to set a weapon slot."))

func _clothes_offered() -> void:
	_gear.enable_wardrobe(true)
	_say("Shela is lending you clothes. The dresser is in the spare room.", 5.0)
	_update_objective()

func _intro_done() -> void:
	crater.open_house_door()
	_say("The door swings open.", 3.0)
	stage = Stage.TO_WRECK
	_wire_wreck_items()
	_update_objective()

func _wire_wreck_items() -> void:
	for key in crater.wreck_items:
		var it: Interactable = crater.wreck_items[key]
		it.on_interact = _on_item.bind(key)

func _on_item(_p: Player, key: String) -> void:
	match key:
		"hale":
			_say("Hale. Burned beyond recognition. His badge is scorched but readable.", 6.0)
			var badge: Interactable = crater._add_spot("badge", "Take Hale's badge", crater.wreck_items["hale"].position + Vector3(0.5, 0.0, 0.5))
			badge.on_interact = _on_item.bind("badge")
			return
		"park":
			_say("Park. Burned beyond recognition. Nobody speaks.", 5.0)
			return
		"badge":
			inventory["badge"] = true
			_say("Took Hale's badge.")
			return
		"radio":
			# Taking the radio while Rook is watching starts the fight. Crouch and stay far from him to slip past.
			if not rook_resolved and rook_path == "" and not crater.rook.gone and not crater.rook.hostile:
				var d := crater.rook.global_position.distance_to(player.global_position)
				var notice := 5.5 if player.crouching else 12.0
				if d < notice:
					_rook_fights()
					hud.bark("Rook", "Hey! That's mine. Get away from there!", 5.0)
				else:
					rook_path = "sneak"
					GameState.set_flag("rook_path", "sneak")
					_say("You slipped the radio out while Rook argued with a panel.", 5.0)
			inventory["radio"] = true
			_say("Found: the radio")
		"kit":
			inventory["kit"] += 1
			_say("Found: first aid kit")
		"knife":
			inventory["knife"] = true
			_refresh_slots()
			var kat := weapon_slots.find("knife")
			_say("Found: knife (slot 2)" if GameState.test_play else ("Found: knife. It is in weapon slot %d." % (kat + 1) if kat >= 0 else "Found: knife. It is in your backpack."))
		"ration":
			inventory["ration"] += 2
			_say("Found: two rations (slot 3)")
		"device":
			inventory["device"] = true
			_say("Aether Bore. One vial is full and one is leaking and needs repair. It hangs on its strap.", 8.0)
	found[key] = true
	_sync_flags()
	_refresh_slots()
	_update_objective()

func _sync_flags() -> void:
	GameState.set_flag("has_ration", inventory["ration"] > 0)

func _set_flag_action(arg: String) -> void:
	var bits := arg.split("=", true, 1)
	var v: String = bits[1] if bits.size() > 1 else "true"
	GameState.set_flag(bits[0], true if v == "true" else (false if v == "false" else v))      # SET_FLAG:name=text also works (text flags like photo_quest=asked)

# GP2 is the currency (1 GP2 = 1 US dollar). Prices are in data/item_prices.json.
func add_gp2(n: int, why: String = "") -> void:
	inventory["gp2"] = int(inventory.get("gp2", 0)) + n
	_say(("%s: %d GP2." % [why, n]) if why != "" else ("Found %d GP2." % n), 4.0)

func _open_vendor(who: String) -> void:
	if _side != null and GameState.get_flag("shop_quest") == "open":
		await get_tree().create_timer(0.35).timeout          # let the conversation close first
		_Vendor.open(self, player, who)
	else:
		_say("Shops open in a later phase.")

func _rook_leaves() -> void:
	rook_resolved = true
	if rook_path == "":
		rook_path = "talk"
	GameState.set_flag("rook_resolved", true)
	GameState.set_flag("rook_path", rook_path)
	crater.rook.target = player
	crater.rook.leave(14.0)

func _trade_ration() -> void:
	# Talk path: a ration for the radio, and Rook wanders off with his cushions.
	rook_path = "talk"
	inventory["ration"] = max(inventory["ration"] - 1, 0)
	var radio: Interactable = crater.wreck_items["radio"]
	radio.visible = false
	radio.remove_from_group("interactable")
	inventory["radio"] = true
	found["radio"] = true
	_say("Traded a ration for the radio.")
	_sync_flags()
	_refresh_slots()
	_update_objective()
	_rook_leaves()

func _rook_fights() -> void:
	if rook_path == "":
		rook_path = "fight"
		GameState.set_flag("rook_path", "fight")
	crater.rook.make_hostile(player)

func _on_rook_fled(_n: Npc) -> void:
	rook_resolved = true
	GameState.set_flag("rook_resolved", true)
	if rook_path == "fight":
		_say("The scavenger ran off.")

func _update_objective() -> void:
	var t := ""
	match stage:
		Stage.INTRO:
			if _gear != null and not GameState.test_play and not _gear.tutorial_done() and _gear.wardrobe_on and not _gear.is_dressed():
				t = "Get dressed.\nShela is lending you clothes. Open the dresser in the spare room (E), click a shirt, pants and shoes to take them, then press Tab and click each piece to put it on."
			else:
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
			t = "Quest 1: Black Box\nBring what you found to Shela. She is waiting in the shed."
			_send_shela_to_shed()
		Stage.DONE:
			t = "Quest 1 complete."
		Stage.MAKING_DO:
			t = quest2.objective_text()
		Stage.Q2_DONE:
			t = "Quest 2 complete. Quest 3, Static, is built in the next step."
	hud.set_objective(t)
	if _game_started and int(stage) != _last_stage and wake_done():
		_last_stage = int(stage)
		call_deferred("save_to_slot", 0)
	var names := {Stage.INTRO: "intro", Stage.TO_WRECK: "to_wreck", Stage.SEARCH: "search", Stage.RETURN: "return", Stage.DONE: "done", Stage.MAKING_DO: "making_do", Stage.Q2_DONE: "q2_done"}
	GameState.set_flag("black_box", names[stage])
	var marks: Array = []
	if stage == Stage.INTRO:
		if _gear != null and not GameState.test_play and not _gear.tutorial_done() and _gear.wardrobe_on and not _gear.is_dressed():
			marks.append({"pos": _gear.wardrobe_position(), "kind": "main"})
		else:
			marks.append({"pos": crater.house_center, "kind": "main"})
	elif stage == Stage.TO_WRECK or stage == Stage.SEARCH:
		marks.append({"pos": crater.ground(WorldData.WRECK_FT), "kind": "main"})
	elif stage == Stage.RETURN:
		marks.append({"pos": crater.shed_center, "kind": "main"})
	elif stage == Stage.MAKING_DO:
		for mp in quest2.markers():
			marks.append({"pos": mp, "kind": "main"})
	hud.compass.markers = marks

# ---- map mark: one destination per crater, shown on the compass as a green diamond; leaving the crater clears it
func set_dest_mark(ft: Vector2) -> void:
	dest_on = true
	dest_ft = ft
	hud.compass.dest_on = true
	hud.compass.dest = Vector3(player.origin_m.x + ft.x * WorldData.FT, 0.0, player.origin_m.z + ft.y * WorldData.FT)
	hud.toast("Destination marked. Follow the green diamond on the compass.", 3.5)

func clear_dest_mark() -> void:
	dest_on = false
	hud.compass.dest_on = false

# Labelled places for the mini map, in crater-relative feet.
func map_spots() -> Array:
	var out: Array = []
	if player.origin_m.x > 1000.0:
		if _ship != null and _ship._pit != null:
			out.append(["Landing pad", _ship._pit.ship_spot_ft()])
			out.append(["Quad for sale", Vector2(-525.0, -361.0)])
			for k in ["01", "02", "03", "04", "05", "06", "07", "08", "09", "13", "V1", "T1", "T2", "H1", "B1", "B2", "R1"]:
				var ap: Vector2 = _ship._pit.ARCH_POS[k]
				var b: Dictionary = _ArchData.BLD[k] if _ArchData.BLD.has(k) else _ArchExtra.BLD[k]
				out.append([String(b["name"]), ap + Vector2(float(b["w"]), float(b["d"])) * 0.5])
	else:
		out.append(["Shela's house", WorldData.SHELA_HOUSE_FT])
		if free_play != null and free_play.shop_center != Vector3.ZERO:
			out.append(["Hollis's repair shop", Vector2(free_play.shop_center.x, free_play.shop_center.z) / WorldData.FT])
		out.append(["Survivors' camp", WorldData.SURVIVORS_FT])
		out.append(["Wreck", WorldData.WRECK_FT])
		out.append(["Pond", WorldData.POND_FT])
		if crater != null:
			out.append(["Shed", Vector2(crater.shed_center.x, crater.shed_center.z) / WorldData.FT])
	return out

func _send_shela_to_shed() -> void:
	if _shela_at_shed:
		return
	_shela_at_shed = true
	crater.shela.walk_route(crater.shed_route, crater.shed_spots)

func _finish_quest() -> void:
	stage = Stage.DONE
	_say("Quest complete: Black Box", 6.0)
	add_xp(QUEST_XP["black_box"])
	stage = Stage.MAKING_DO
	quest2.begin()
	_update_objective()

func _on_q2_changed() -> void:
	quest2.check_ready()
	_update_objective()
	_refresh_slots()
	if _game_started and quest2.state != _last_q2:
		_last_q2 = quest2.state
		call_deferred("save_to_slot", 0)

func _shela_follow() -> void:
	GameState.set_flag("shela_companion", true)
	crater.shela.in_talk = false
	crater.shela.wander_points = []
	crater.shela.route = []
	crater.shela.follow_target = player
	_say("Shela is now a companion. She holds six (6) items and fifteen (15) lbs. The survivors keep tending the farm and the goats while you are away.", 9.0)

func _finish_q2() -> void:
	quest2.finish()
	stage = Stage.Q2_DONE
	_say("Quest complete: Making Do", 6.0)
	add_xp(QUEST_XP["making_do"])
	_update_objective()

# ---------------------------------------------------------------- test shortcuts
# F6 or the pause menu: skip to the wreck. F7: skip to the shed with every item found. Remove before sharing the game.
func _on_test_jump(where: String) -> void:
	if player == null or player.dead:
		return
	if opening != null and is_instance_valid(opening) and opening.running:
		opening.skip()
	if hud.dialogue_open:
		hud.dialogue._end()
	if wake != null and is_instance_valid(wake):
		wake.skip_now()
	haze.set_strength(0.0, 0.5)
	crater.shela.set_shown_name("")
	crater.open_house_door()
	if stage == Stage.INTRO:
		stage = Stage.TO_WRECK
		GameState.set_flag("black_box", "to_wreck")
		_give_bat()
		_wire_wreck_items()
	match where:
		"wreck":
			_teleport(crater.ground(WorldData.WRECK_FT + Vector2(10, 70)))
			_update_objective()
		"shed":
			if stage == Stage.TO_WRECK or stage == Stage.SEARCH:
				for key in ["kit", "radio", "device", "ration"]:
					var it: Interactable = crater.wreck_items[key]
					it.visible = false
					it.remove_from_group("interactable")
					found[key] = true
				inventory["kit"] = max(inventory["kit"], 1)
				inventory["ration"] = max(inventory["ration"], 1)
				inventory["knife"] = true
				inventory["radio"] = true
				inventory["device"] = true
				rook_resolved = true
				crater.rook.gone = true
				crater.rook.visible = false
				crater.rook.remove_from_group("npc")
				_sync_flags()
				_refresh_slots()
				_update_objective()
			_teleport(crater.shed_center + Vector3(0, 0, -6.5))

# F8 (Test World): stand beside the Patrol. Each step is written straight to user://f8_debug.txt (opened and closed every time), so if the
# game ever closes here the file shows the last step that ran.
func _f8_dbg(t: String) -> void:
	var path := "user://f8_debug.txt"
	var f := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(t)
	f.close()

func _f8_to_patrol() -> void:
	var sp: Node3D = _ship._ship
	var base: Vector3 = sp.global_position
	var yaw: float = sp.rotation.y
	_f8_dbg("F8: ship at %s yaw %.2f, player at %s, ship is in %s" % [str(base), yaw, str(player.global_position), str(_ship.current)])
	var target: Vector3 = base + Basis(Vector3.UP, yaw) * Vector3(3.4, 0.0, 0.6)
	_f8_dbg("F8: target %s" % str(target))
	if not (is_finite(target.x) and is_finite(target.y) and is_finite(target.z)):
		hud.toast("The Patrol has no position yet.", 3.0)
		return
	# Load screen: fade to black, stop drawing the 3D world, move in short hops, let the area settle, then draw it again and fade back.
	var layer := CanvasLayer.new()
	layer.layer = 120
	var veil := ColorRect.new()
	veil.color = Color(0.02, 0.03, 0.05, 1.0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.modulate.a = 0.0
	layer.add_child(veil)
	var lab := Label.new()
	lab.text = "Traveling to the Patrol..."
	lab.set_anchors_preset(Control.PRESET_CENTER)
	lab.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lab.grow_vertical = Control.GROW_DIRECTION_BOTH
	lab.add_theme_font_size_override("font_size", 28)
	veil.add_child(lab)
	add_child(layer)
	var tw := create_tween()
	tw.tween_property(veil, "modulate:a", 1.0, 0.3)
	await tw.finished
	_f8_dbg("F8: screen is black")
	get_viewport().disable_3d = true
	await get_tree().create_timer(0.3).timeout
	var start: Vector3 = player.global_position
	var hops := 8
	for i in range(1, hops + 1):
		var step: Vector3 = start.lerp(target, float(i) / float(hops))
		if i < hops:
			step.y = maxf(start.y, target.y) + 6.0   # let gravity set it down on the real ground
		_f8_dbg("F8: hop %d of %d to %s" % [i, hops, str(step)])
		_teleport(step)
		await get_tree().create_timer(0.35).timeout
	_f8_dbg("F8: arrived at %s, settling" % str(player.global_position))
	await get_tree().create_timer(1.0).timeout
	_f8_dbg("F8: drawing the 3D world again")
	get_viewport().disable_3d = false
	await get_tree().create_timer(1.2).timeout
	_f8_dbg("F8: first pictures drawn, fading back | draw calls %d, triangles %d, video mem %d MB" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	var tw2 := create_tween()
	tw2.tween_property(veil, "modulate:a", 0.0, 0.5)
	await tw2.finished
	layer.queue_free()
	hud.toast("At the Patrol. Press E beside the cockpit.", 4.0)

func _teleport(p: Vector3) -> void:
	player.global_position = p + Vector3(0, 0.6, 0)
	player.velocity = Vector3.ZERO

# ---------------------------------------------------------------- death
func _on_player_died() -> void:
	_death_timer = 3.0
	hud.show_defeat(true)
	_freeze(true)

# ---------------------------------------------------------------- frame
func _process(delta: float) -> void:
	if _painted != null and _painted.painted_on and player != null:
		_painted.tick(player.global_position)
	if player == null or hud == null:
		return
	_update_time(delta)
	_poll_pad()
	hud.update_stats(player, hour, day)
	if player.dead:
		_death_timer -= delta
		if _death_timer <= 0.0:
			if _ship != null:
				_ship.home()          # back to Vespera (also when the Patrol had flown to another crater)
			player.respawn(crater.spawn_point)
			hud.show_defeat(false)
			_freeze(false)
	if not hud.dialogue_open:
		var t := _nearest_target()
		hud.set_prompt("")
		hud.set_key_prompt("")
		_show_key3d(null if player.gun != null and player.gun.raised() else t)      # no key prompt in the way while aiming
	_update_barks(delta)
	_wreck_hints()
	if player.in_thin_air and player.oxygen < 0.7:
		hud.set_prompt("Thin air! Oxygen is dropping. Move away from the wreck.")
	if hud.dialogue_open:
		_show_key3d(null)
	if hud.debug_label.visible:
		var ft := Vector2(player.global_position.x, player.global_position.z) / WorldData.FT
		hud.debug_label.text = "BUILD 10b   FPS %d   pos %d, %d ft   height %d ft\nterrain: %s\nradius %d ft   oxygen line %d ft" % [Engine.get_frames_per_second(), ft.x, ft.y, int(player.global_position.y / WorldData.FT), crater.terrain.source_note, ft.length(), WorldData.OXYGEN_LINE_FT]
		var rid := get_viewport().get_viewport_rid()
		hud.debug_label.text += "\ndraw calls %d   objects %d   triangles %dk   video mem %d MB\nscript %.1f ms   physics %.1f ms   nodes %d   physics bodies %d" % [
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
			int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))]


func _wreck_hints() -> void:
	if crater.rook.hostile and rook_path == "":
		rook_path = "fight"
		GameState.set_flag("rook_path", "fight")
	if player.in_pocket and not _o2_warned:
		_o2_warned = true
		_say("The air is thin here. Your oxygen meter is falling. Step out of the pocket to recover. Nothing here is urgent.", 9.0)
	var flat := Vector2(player.global_position.x, player.global_position.z) / WorldData.FT
	var d := flat.distance_to(WorldData.WRECK_FT)
	if d < 80.0:
		_been_at_wreck = true
	elif d > 140.0 and _been_at_wreck and not _hint_device and not found.has("device") and found.size() > 0 and (stage == Stage.TO_WRECK or stage == Stage.SEARCH):
		_hint_device = true
		_say("Something heavy is still buried in the rear hold.", 6.0)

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

# ---------------------------------------------------------------- save and load
func wake_done() -> bool:
	return wake == null or not is_instance_valid(wake) or not wake._running

func _on_menu_load(slot: int) -> void:
	var data := SaveGame.read(slot)
	if data.is_empty():
		return
	menu.queue_free()
	menu = null
	get_viewport().disable_3d = false
	hud.set_process_unhandled_input(true)
	_apply_save(data)

# Loading from the pause menu restarts the scene and loads on the way in.
func _on_load_requested(slot: int) -> void:
	SaveGame.load_slot = slot
	get_tree().paused = false
	get_tree().reload_current_scene()

func _can_save() -> bool:
	if not _game_started or player == null or player.dead:
		return false
	if opening != null and is_instance_valid(opening) and opening.running:
		return false
	return wake_done()

func _snapshot() -> Dictionary:
	var rook: Npc = crater.rook
	var shela: Npc = crater.shela
	return {
		"v": SaveGame.VERSION,
		"summary": hud.objective_title(),
		"gender": GameState.gender, "player_name": GameState.player_name,
		"flags": GameState.flags,
		"stage": int(stage), "found": found, "inventory": inventory,
		"rook_resolved": rook_resolved, "rook_path": rook_path,
		"hour": hour, "day": day, "level": level, "xp": xp, "selected_slot": maxi(selected_slot, 0),
		"weapon_slots": weapon_slots, "weapon_seen": _weapon_seen, "hotkeys": hotkeys,
		"q2": quest2.save_state(),
		"fp": free_play.save_state(),
		"fog": map_fog.save(),
		"shela_at_shed": _shela_at_shed, "been_at_wreck": _been_at_wreck, "hint_device": _hint_device,
		"player": {"pos": [player.global_position.x, player.global_position.y, player.global_position.z],
			"yaw": player.yaw, "pitch": player.pitch, "health": player.health, "stamina": player.stamina,
			"oxygen": player.oxygen, "weapon": player.weapon_name, "dmg": player.weapon_damage},
		"rook": {"gone": rook.gone, "hostile": rook.hostile, "health": rook.health,
			"pos": [rook.global_position.x, rook.global_position.y, rook.global_position.z]},
		"shela": {"pos": [shela.global_position.x, shela.global_position.y, shela.global_position.z]},
		"gear": _gear.state() if _gear != null else {}, "guns": _guns.state() if _guns != null else {},
	}

func save_to_slot(slot: int) -> void:
	if not _can_save():
		if slot > 0:
			_say("You can't save right now.", 3.0)
		return
	if SaveGame.write(slot, _snapshot()):
		_say("Game saved." if slot > 0 else "Autosaved.", 2.5)
	elif slot > 0:
		_say("Could not write the save file.", 4.0)

func _vec(a: Variant) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

func _apply_save(d: Dictionary) -> void:
	if d.is_empty():
		_show_menu()
		return
	GameState.gender = String(d.get("gender", "male"))
	GameState.player_name = String(d.get("player_name", ""))
	GameState.flags = d.get("flags", {})
	player.set_gender(GameState.gender)
	player.mouse_sensitivity = GameSettings.mouse_sensitivity
	player.camera.fov = GameSettings.fov
	stage = int(d.get("stage", 0)) as Stage
	found = d.get("found", {})
	var inv: Dictionary = d.get("inventory", {})
	for k in inventory.keys():
		if inv.has(k):
			inventory[k] = int(inv[k]) if (k in ["kit", "ration", "seed", "feed", "cloth", "rounds", "parts", "meat", "repair_kit", "claw", "tooth", "stinger", "wing_plate"]) else bool(inv[k])
	level = clampi(int(d.get("level", 1)), 1, _Levels.MAX_LEVEL)
	xp = maxi(int(d.get("xp", 0)), 0)
	apply_level(false)
	rook_resolved = bool(d.get("rook_resolved", false))
	rook_path = String(d.get("rook_path", ""))
	hour = float(d.get("hour", hour))
	day = int(d.get("day", day))
	selected_slot = int(d.get("selected_slot", 0))
	var ws: Array = d.get("weapon_slots", ["", ""])
	weapon_slots = [String(ws[0]) if ws.size() > 0 else "", String(ws[1]) if ws.size() > 1 else ""]
	_weapon_seen = Array(d.get("weapon_seen", []))
	var hk: Array = d.get("hotkeys", ["", "", "ration", "kit"])
	hotkeys = ["", "", String(hk[2]) if hk.size() > 2 else "ration", String(hk[3]) if hk.size() > 3 else "kit"]
	for hi in [2, 3]:
		if not (hotkeys[hi] in ["ration", "kit", ""]):
			hotkeys[hi] = ""
	_been_at_wreck = bool(d.get("been_at_wreck", false))
	_hint_device = bool(d.get("hint_device", false))
	if d.has("fp"):
		free_play.restore(d["fp"])
		if d.has("fog"):
			map_fog.restore(d["fog"])
	if d.has("q2"):
		quest2.restore(d["q2"])
		_last_q2 = quest2.state
	var pd: Dictionary = d.get("player", {})
	player.global_position = _vec(pd.get("pos", [0, 0, 0]))
	player.velocity = Vector3.ZERO
	player.yaw = float(pd.get("yaw", 0.0))
	player.pitch = float(pd.get("pitch", -0.25))
	player.health = float(pd.get("health", player.max_health))
	player.stamina = float(pd.get("stamina", player.max_stamina))
	player.oxygen = float(pd.get("oxygen", 1.0))
	player.set_weapon(String(pd.get("weapon", "Fists")), float(pd.get("dmg", 8.0)))
	if player.weapon_name == "Crowbar":
		_melee = "Crowbar"
	# The world after the intro conversation
	if stage != Stage.INTRO:
		crater.shela.set_shown_name("")
		crater.open_house_door()
		_wire_wreck_items()
		for key in found:
			if crater.wreck_items.has(key):
				var it: Interactable = crater.wreck_items[key]
				it.visible = false
				it.remove_from_group("interactable")
	var rd: Dictionary = d.get("rook", {})
	if rook_resolved or bool(rd.get("gone", false)):
		crater.rook.gone = true
		crater.rook.visible = false
		crater.rook.remove_from_group("npc")
		crater.rook.remove_from_group("hostile")
	elif rd.has("pos"):
		crater.rook.global_position = _vec(rd["pos"])
		crater.rook.health = float(rd.get("health", crater.rook.health))
		if bool(rd.get("hostile", false)):
			crater.rook.make_hostile(player)
	var sd: Dictionary = d.get("shela", {})
	_shela_at_shed = false
	if bool(d.get("shela_at_shed", false)):
		if stage != Stage.RETURN:
			crater.shela.global_position = crater.shed_spots[0]
			crater.shela.wander_points = crater.shed_spots.duplicate()
			_shela_at_shed = true
	elif sd.has("pos"):
		crater.shela.global_position = _vec(sd["pos"])
	if GameState.get_flag("shela_companion") == true:
		crater.shela.global_position = player.global_position + Vector3(-2.0, 0.2, 0.0)
		crater.shela.wander_points = []
		crater.shela.route = []
		crater.shela.follow_target = player
	_add_gear(d)
	haze.set_strength(0.0, 0.1)
	hud.game_hud.visible = true
	hud.compass.visible = true
	_game_started = true
	_sync_flags()
	_refresh_slots()
	_last_stage = int(stage)
	_update_objective()
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_say("Game loaded.", 2.5)
