extends Node
# Test World only: the optional Act 1 quests and the people who give them. Dialogue lives in data/dialogue/<name>.json; this script adds the
# actions those files call and the world bits they need.
#
#   Rook, keeper of the cemetery: once Rook has left the wreck (any path) he turns up at the cemetery gate and tends it. How he treats you
#       follows flag rook_path (talk, sneak, fight): talk and sneak are easy going, fight is cold and short.
#   Tobias, the photo: asks for a family photo from the burned house (open doorway, east ruins). Flags: photo_quest = asked, found, done.
#   Brenna, the package: hands you a package for Rook at the cemetery. Flags: package_quest = carrying, done. Reward follows rook_path.
#   Hollis, the repair shop: asks for scrap (three piles around the shop) to free the door. Flag: shop_quest = asked, open. When it opens,
#       Hollis runs the shop. The buying and selling screen is NOT built yet (OPEN_VENDOR still says a later phase), and the game has no money yet.

const FT := 0.3048
const _BurnedHouse = preload("res://scripts/tw_burned_house.gd")
const _BurnPaint = preload("res://scripts/tw_burn_paint.gd")
const KEEPER_PATH := [Vector2(-285.0, -162.0), Vector2(-285.0, -205.0), Vector2(-285.0, -255.0), Vector2(-283.0, -300.0), Vector2(-270.0, -322.0)]
const SCRAP_SPOTS := [Vector3(-8.0, 0.0, 6.5), Vector3(8.5, 0.0, 7.5), Vector3(0.5, 0.0, -9.5)]
const SCRAP_NEEDED := 3

var main: Node
var crater: Crater
var player: Player
var house: Node3D
var _keeper_t := 0.0
var _scrap: Array = []
var _mats := 0

static func spawn(m: Node, c: Crater, p: Player, homes: Array, gear: Node) -> Node:
	var n = load("res://scripts/tw_side_quests.gd").new()
	n.main = m
	n.crater = c
	n.player = p
	m.add_child(n)
	n._setup(homes, gear)
	return n

func _setup(homes: Array, gear: Node) -> void:
	var acts: Dictionary = main.hud.dialogue.actions
	acts["PHOTO_DONE"] = func(_a): _photo_done()
	acts["PACKAGE_GIVE"] = func(_a): _package_give()
	acts["PACKAGE_DELIVER"] = func(_a): _package_deliver()
	acts["SHOP_OPENED_TALK"] = func(_a): main._say("Hollis: Shop's open. Selling and buying comes next.", 5.0)
	if not homes.is_empty():
		house = _BurnedHouse.spawn(main, crater, homes, gear)
	_build_scrap()
	_hook_shop_door()

# ------------------------------------------------------------------ Tobias: the photo
func _photo_done() -> void:
	main.inventory["photo"] = false
	GameState.set_flag("photo_quest", "done")
	main.inventory["ration"] += 2
	main._sync_flags()
	main._refresh_slots()
	main._say("Tobias gave you two rations.", 4.0)
	main.add_gp2(15, "Tobias paid you")
	main.add_xp(main.QUEST_XP["photo"])

# ------------------------------------------------------------------ Brenna: the package for Rook
func _package_give() -> void:
	main.inventory["package"] = true
	GameState.set_flag("package_quest", "carrying")
	main._say("Package for Rook, at the cemetery. Added to your key items.", 5.0)

func _package_deliver() -> void:
	main.inventory["package"] = false
	GameState.set_flag("package_quest", "done")
	var path := str(GameState.get_flag("rook_path"))
	if path == "fight":
		main.inventory["ration"] += 1
		main._say("Rook took the package and tossed you a ration. That's all you get.", 5.0)
		main.add_gp2(5, "Rook flicked you")
		main.add_xp(main.QUEST_XP["package_fight"])
	else:
		main.inventory["ration"] += 3
		main.inventory["kit"] += 1
		main._say("Rook thanked you for the package: three rations and a first aid kit.", 5.0)
		main.add_gp2(20, "Rook paid you")
		main.add_xp(main.QUEST_XP["package"])
	main._sync_flags()
	main._refresh_slots()

# ------------------------------------------------------------------ Hollis: the repair shop
func _build_scrap() -> void:
	var fp: FreePlay = main.free_play
	if fp == null:
		return
	for off in SCRAP_SPOTS:
		var holder := Node3D.new()
		add_child(holder)
		holder.global_position = fp.shop_center + off
		var m := ModelUtil.spawn("fence_pile")
		if m != null:
			holder.add_child(m)
			_BurnPaint.paint(m, {"low_wooden_wall": "scrap_rust"}, 1.0)
		var spot := Interactable.new()
		spot.prompt = "Pick through the scrap"
		spot.one_shot = false
		spot.position = Vector3(0, 0.7, 0)
		spot.on_interact = func(_p): _take_scrap(holder, spot)
		holder.add_child(spot)
		spot.remove_from_group("interactable")        # only when Hollis has asked
		holder.set_meta("spot", spot)
		_scrap.append(holder)

func _take_scrap(holder: Node3D, spot: Interactable) -> void:
	_mats += 1
	spot.remove_from_group("interactable")
	holder.visible = false
	holder.set_meta("taken", true)
	main._say("Scrap for the shop door (%d of %d)." % [_mats, SCRAP_NEEDED], 4.0)

func _hook_shop_door() -> void:
	var fp: FreePlay = main.free_play
	if fp == null or not fp._items.has("shop_door"):
		return
	var door: Interactable = fp._items["shop_door"]
	var original: Callable = door.on_interact
	door.on_interact = func(p):
		var q := str(GameState.get_flag("shop_quest"))
		if q == "asked" and _mats >= SCRAP_NEEDED:
			_open_shop()
		elif q == "asked":
			main._say("The chain is rusted and the hinge is seized. Hollis said three piles of scrap around the shop would fix it (%d of %d)." % [_mats, SCRAP_NEEDED], 7.0)
		else:
			original.call(p)

func _open_shop() -> void:
	var fp: FreePlay = main.free_play
	GameState.set_flag("shop_quest", "open")
	fp.unlock_shop()
	main._say("The door is free. Hollis can take it from here.", 5.0)
	main.add_xp(main.QUEST_XP["shop"])
	var hollis: Npc = null
	for s in crater.survivors:
		if (s as Npc).npc_name == "Hollis":
			hollis = s
	if hollis != null:
		hollis.global_position = fp.shop_center + Vector3(0.0, 0.3, 1.5)
		hollis.wander_points = [fp.shop_center + Vector3(-1.5, 0.0, 0.5), fp.shop_center + Vector3(1.5, 0.0, 0.5)]
		GameState.set_flag("hollis_merchant", true)

# ------------------------------------------------------------------ frame work: scrap visibility, Rook as keeper
func _process(delta: float) -> void:
	var asked: bool = str(GameState.get_flag("shop_quest")) == "asked"
	for h in _scrap:
		if h.has_meta("taken"):
			continue
		var spot: Interactable = h.get_meta("spot")
		if is_instance_valid(spot) and asked != spot.is_in_group("interactable"):
			if asked:
				spot.add_to_group("interactable")
			else:
				spot.remove_from_group("interactable")
	_keeper_t -= delta
	if _keeper_t > 0.0:
		return
	_keeper_t = 1.0
	if GameState.get_flag("rook_keeper") == true:
		return
	var rook: Npc = crater.rook
	if rook != null and rook.gone and (GameState.get_flag("rook_resolved") == true):
		_make_keeper(rook)

func _make_keeper(rook: Npc) -> void:
	rook.gone = false
	rook.fleeing = false
	rook.hostile = false
	rook.target = null
	rook.visible = true
	rook.health = rook.max_health
	rook.attackable = false
	rook.in_talk = false
	rook.velocity = Vector3.ZERO
	rook.add_to_group("npc")
	rook.remove_from_group("hostile")
	rook.set_shown_name("")
	var pts: Array = []
	for p in KEEPER_PATH:
		pts.append(crater.ground(p))
	rook.global_position = pts[0]
	rook.wander_points = pts
	rook.route = []
	GameState.set_flag("rook_keeper", true)
