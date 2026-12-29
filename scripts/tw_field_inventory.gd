class_name TwFieldInventory
extends "res://scripts/test_inventory.gd"
# The Test Inventory screen used inside the Test World. Items are real things here: each one is in a chest, worn, or in an
# inventory slot. Chest 0 is "no chest": the I key opens the screen anywhere with only what the player carries.

const RARITY := preload("res://scripts/item_rarity.gd").TIER
var rarity := {}              # item id -> C, U, R or L. Filled in the Test World only (tw_gear.gd)
var _up := false
var _title: Label
var tutorial := false         # real game, first time at Shela's wardrobe: step hints on the screen
var _hint: PanelContainer
var _hint_text: Label

func _ready() -> void:
	super()
	for b in _who.values():
		b.visible = false
	for c in _page.get_children():
		if c is Button and (c as Button).text in ["Q", "E"]:
			c.visible = false
		elif c is Button and (c as Button).text.begins_with("[ESC]"):
			(c as Button).text = "[ESC] Close"
		elif c is Label and (c as Label).text.contains("Swap Character"):
			(c as Label).text = "[LMB] Equip / Take off      [Shift+LMB] Store      [RMB] Inspect (on a slot: take off)      [F] Sort Inventory      Drag: rotate      Wheel: zoom"
	_title = _label(_page, "", Vector2(1030, 108), 24, CyberDraw.GOLD)
	_hint = PanelContainer.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_text = Label.new()
	_hint_text.custom_minimum_size = Vector2(640, 0)
	_hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_text.add_theme_font_size_override("font_size", 18)
	_hint_text.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
	_hint.add_child(_hint_text)
	_page.add_child(_hint)
	_hint.position = Vector2(916, 790)
	_hint.visible = false
	_up = true
	visible = false
	_sleep(true)

func _build_yard() -> void:
	_yard_ui = Control.new()
	_root.add_child(_yard_ui)
	_chests = [{"name": "What you carry", "list": []}]

func _select(_i: int) -> void:
	pass

func _swap() -> void:
	pass

func _sleep(on: bool) -> void:
	set_process(not on)
	set_process_input(not on)
	_sv.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS

func _show_yard() -> void:
	super()
	if _up:
		visible = false
		_sleep(true)
		closed.emit()

func open_chest(i: int) -> void:
	visible = true
	_sleep(false)
	_title.text = str(_chests[i]["name"]).replace("Wardrobe", "Dresser").to_upper()
	super(i)
	_empty.text = ("This " + str(_chests[i]["name"]).replace("Wardrobe", "Dresser").to_lower() + " is empty.") if i > 0 else "Nothing here."
	_update_hint()

func _refresh() -> void:
	super()
	_update_hint()

# Step hints while the player puts on the borrowed clothes. Gone for good once the tutorial is done.
func _update_hint() -> void:
	if _hint == null:
		return
	var here := _open > 0 and _open < _chests.size() and str(_chests[_open]["name"]) == "Wardrobe"
	_hint.visible = tutorial and here
	if not _hint.visible:
		return
	var need: Array = []
	if not worn.has("full_body"):
		if not worn.has("shirt"):
			need.append("a shirt")
		if not worn.has("pants"):
			need.append("pants")
	if not worn.has("footwear"):
		need.append("shoes")
	if need.is_empty():
		_hint_text.text = "You're dressed. Right click a worn item to look it over, or a slot to take it off. Esc closes this screen. From now on the I key opens your inventory any time."
	else:
		_hint_text.text = "Shela's spare clothes are in the dresser. Left click a piece to put it on. You still need " + ", ".join(need) + "."
	_hint.reset_size()

func find(id: String) -> Dictionary:
	for it in items:
		if it["id"] == id:
			return it
	return {}

func _here() -> Array:
	return (_chests[maxi(_open, 0)]["list"] as Array) + worn.values() + stored

func _passes(it: Dictionary) -> bool:
	return it in _here() and (_filter == "chest" or super(it))

func _in_chest() -> bool:
	return _open > 0

# Where something goes when it leaves the body: the open chest, or else a free inventory slot.
func _put_down(it: Dictionary) -> bool:
	if _in_chest():
		_chests[_open]["list"].append(it)
		return true
	if it["slot"] == "back" or stored.size() >= inventory_slots():
		return false
	stored.append(it)
	return true

func toggle(it: Dictionary) -> void:
	var before := worn.duplicate()
	var carried := stored.duplicate()
	var from: Array = _chests[maxi(_open, 0)]["list"]
	var chest_was := from.duplicate()
	super(it)
	var ok := true
	if it in worn.values():
		from.erase(it)
	for old in before.values():
		if not (old in worn.values()) and not _put_down(old):
			ok = false
	# a smaller bag may not hold what is carried
	if stored.size() > inventory_slots():
		ok = false
	if not ok:
		worn = before
		stored = carried
		from.assign(chest_was)
	_refresh()
	_fill()
	if not ok:
		var chests := _chests.size() > 1            # there are none in the real game
		if it["slot"] == "back":
			_say("Put the backpack in a chest." if chests else "There is nowhere to put the backpack down yet.")
		else:
			_say("No free inventory slot for that." + (" Use a chest." if chests else ""))

func _slot_off(slot: String) -> void:
	if worn.has(slot):
		if slot == "ring_2" and worn.has("ring") and worn["ring"]["id"] == worn["ring_2"]["id"]:
			slot = "ring"
		toggle(worn[slot])

func store(it: Dictionary) -> void:
	super(it)
	if it in stored:
		_chests[maxi(_open, 0)]["list"].erase(it)
		_fill()

func take_out(it: Dictionary) -> void:
	if _in_chest():
		stored.erase(it)
		_chests[_open]["list"].append(it)
		_refresh()
		_fill()
	else:
		toggle(it)

func _take_all_off() -> void:
	if not _in_chest():
		_say("Open a chest first, so your gear has somewhere to go." if _chests.size() > 1 else "Take things off one at a time. Each needs a free inventory slot.")
		return
	for slot in worn.keys():
		if worn.has(slot) and not (slot == "back" and bag_locked()):
			toggle(worn[slot])
	if bag_locked():
		_say_locked()

func _tile(it: Dictionary) -> Button:
	var b := super(it)
	if rarity.has(it["id"]):
		var strip := ColorRect.new()
		strip.color = RARITY[rarity[it["id"]]][1]
		strip.position = Vector2(4, 124)
		strip.size = Vector2(118, 3)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(strip)
	return b

func _show_tip(it: Dictionary, b: Control) -> void:
	super(it, b)
	if rarity.has(it["id"]):
		var dfn: float = preload("res://scripts/tw_levels.gd").piece_defense(it)
		var extra := "\nDefense: +%s%% when worn" % ("%.1f" % (dfn * 100.0)).trim_suffix(".0") if dfn > 0.0 else ""
		_tip_text.text = _tip_text.text.replace("\nWeight:", "\nRarity: %s%s\nWeight:" % [RARITY[rarity[it["id"]]][0], extra])
		_tip.reset_size()

# Frees every loaded model that is not being worn, so trying on a lot of gear does not fill the graphics memory.
func drop_unworn() -> void:
	var keep := ["base_%s.glb.gz" % gender[0]]
	for it in worn.values():
		keep.append(it["files"].get(gender, ""))
	for f in _nodes.keys():
		if not (f in keep):
			_nodes[f].free()
			_nodes.erase(f)
	_lifted = _lifted.filter(func(m): return is_instance_valid(m))
	_lift_cache.clear()

# Gear pictures are compressed as each piece loads. The bare body keeps its full-quality skin.
const _TexPack = preload("res://scripts/texture_pack.gd")
func _load_glb(file: String) -> Node3D:
	var node := super(file)
	if node == null or file.begins_with("base_"):
		return node
	var done := {}
	for m in node.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var mat = m.mesh.surface_get_material(s)
			if mat is BaseMaterial3D and mat.albedo_texture is ImageTexture:
				var t: Texture2D = mat.albedo_texture
				if not done.has(t):
					done[t] = _TexPack.colour(t.get_image())
				mat.albedo_texture = done[t]
	return node
