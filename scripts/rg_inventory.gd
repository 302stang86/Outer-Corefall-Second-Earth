extends "res://scripts/tw_field_inventory.gd"
# Real game inventory screen (Mitchell, Dec 28): a two-pane model with strict ownership.
# Every item is in exactly one place: worn (worn), in the backpack (stored), or in the open container (_chests[_open]["list"]).
#   Inventory mode: character on the left, backpack only on the right.
#   Loot mode (dresser, toolbox): the container replaces the character on the left, backpack on the right.
#   "Show Character" (or Tab) flips the left pane between the container and the character while a container is open.
# Tools and supplies (bat, crowbar, knife, medkits, rations ...) are backpack items here. main.inventory keeps the counts the quests and
# hotkeys read: sync_in() fills the backpack from it when the screen opens, sync_out() writes it back when the screen closes.
# Weapon A and Weapon B (under the character) are quick slots 1 and 2. A weapon in one is carried by the character, in neither place twice.
# Quest and story items (badge, radio, plank ...) are Key Items: listed, no slot, never dropped.
# The Test World keeps the older screen (tw_field_inventory.gd).

# key: [name, weight in lb each, stack size, colour]. Weights are estimates.
const _Levels = preload("res://scripts/tw_levels.gd")

# The carry allowance rises with the player's level (tw_levels.gd).
func _limit() -> float:
	return _Levels.weight_limit(int(main.get("level"))) if main != null and main.get("level") != null else WEIGHT_LIMIT

const SUPPLY := {
	"bat": ["Bat", 2.5, 1, Color("b8864b")],
	"crowbar": ["Crowbar", 4.0, 1, Color("8a97a6")],
	"knife": ["Knife", 0.6, 1, Color("a9b4be")],
	"kit": ["First aid kit", 1.5, 5, Color("d9534f")],
	"ration": ["Ration", 0.5, 10, Color("c9a24b")],
	"cloth": ["Cloth", 0.3, 10, Color("7d8fa9")],
	"rounds": ["Rounds", 0.05, 30, Color("b09040")],
	"parts": ["Spare parts", 0.25, 10, Color("7b8a73")],
	"meat": ["Raw meat", 1.0, 5, Color("b04a4a")],
	"repair_kit": ["Small repair kit", 2.0, 1, Color("4f9db3")],
	"claw": ["Claw (sell)", 0.3, 10, Color("c9c2a6")],
	"tooth": ["Tooth (sell)", 0.2, 10, Color("e6e0cf")],
	"stinger": ["Stinger (sell)", 0.1, 10, Color("8bb36a")],
	"wing_plate": ["Wing plate (sell)", 0.2, 10, Color("6aa6c7")],
}
const BOOL_KEYS := ["bat", "crowbar", "knife"]
const WEAPON_KEYS := ["bat", "crowbar", "knife"]
const HOTKEYABLE := ["ration", "kit"]      # hotkeys 3 and 4; hotkeys 1 and 2 are Weapon A and Weapon B
const KEY_ITEMS := [["badge", "Badge"], ["device", "Device (damaged)"], ["radio", "Radio"], ["plank", "Plank"], ["vise", "Vise"], ["bolts", "Bolts"], ["jacket", "Jacket"], ["photo", "Family photo"], ["package", "Package for Rook"]]

var main: Node = null
var _left_cont := false              # true: the left pane shows the open container; false: it shows the character
var _char_nodes: Array = []          # everything the base class put on the left, hidden while the container shows
var _cpane: Control
var _c_title: Label
var _c_sub: Label
var _c_grid: GridContainer
var _c_take: Button
var _bag_scroll: ScrollContainer
var _hk_row: HBoxContainer
var _keys_text: Label
var _keys_title: Label
var _bar_label: Label
var _msg := ""
var weapons := {"a": {}, "b": {}}    # weapon slot -> supply stack of one (empty dict = nothing equipped)
var _wslots := {}                    # "a"/"b" -> {button, name}
var _over := {}                      # supply key -> pieces carried that do not fit in the backpack

func _ready() -> void:
	super()
	_title.visible = false
	_hint.position = Vector2(916, 772)

# ------------------------------------------------------------------ building the screen
func _build_loadout() -> void:
	var start := _page.get_child_count()
	super()
	for i in range(start, _page.get_child_count()):
		_char_nodes.append(_page.get_child(i))
	for slot in _slot_tiles:
		var b: Button = _slot_tiles[slot]["button"]
		b.set_drag_forwarding(_drag_worn.bind(slot), _drag_can.bind("worn", slot), _drag_put.bind("worn", slot))
	_view_box.size = Vector2(404, 456)      # room under the character for the two weapon slots
	var x := 252
	for w in [["a", "WEAPON A  [1]"], ["b", "WEAPON B  [2]"]]:
		var wb := _small(_button(_page, "", func(): _weapon_click(w[0])))
		wb.position = Vector2(x, 650)
		wb.size = Vector2(192, 76)
		var tag := _label(wb, w[1], Vector2(10, 8), 12, CyberDraw.ACCENT, 172)
		tag.name = "Tag"
		var nm := _label(wb, "", Vector2(10, 34), 16, CyberDraw.TEXT, 172)
		wb.set_drag_forwarding(_drag_wslot.bind(w[0], wb), _drag_can.bind("wslot", w[0]), _drag_put.bind("wslot", w[0]))
		_wslots[w[0]] = {"button": wb, "name": nm}
		_char_nodes.append(wb)
		x += 200

func _build_collection() -> void:
	# right pane: the backpack only
	_panel(_page, Rect2(896, 100, 694, 752))
	_label(_page, "PLAYER BACKPACK", Vector2(920, 112), 22, Color.WHITE)
	_bag_label = _label(_page, "", Vector2(920, 148), 16, Color.WHITE, 650)
	_bag_scroll = ScrollContainer.new()
	_bag_scroll.position = Vector2(910, 182)
	_bag_scroll.size = Vector2(672, 500)
	_bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(_bag_scroll)
	_bag_grid = GridContainer.new()
	_bag_grid.columns = 5
	_bag_grid.add_theme_constant_override("h_separation", 6)
	_bag_grid.add_theme_constant_override("v_separation", 6)
	_bag_scroll.add_child(_bag_grid)
	_label(_page, "HOTKEYS: 1 and 2 are Weapon A and B. Drag rations or first aid onto 3 or 4. Right click clears.", Vector2(920, 688), 13, CyberDraw.DIM, 650)
	_hk_row = HBoxContainer.new()
	_hk_row.position = Vector2(916, 708)
	_hk_row.add_theme_constant_override("separation", 6)
	_page.add_child(_hk_row)
	_keys_title = _label(_page, "KEY ITEMS (no slot, cannot be dropped)", Vector2(920, 772), 13, CyberDraw.DIM)
	_keys_text = _label(_page, "", Vector2(920, 792), 15, CyberDraw.TEXT, 650)
	_keys_text.size = Vector2(650, 52)
	_keys_text.clip_text = false
	_keys_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# placeholders the base class expects
	_grid = GridContainer.new()
	_tabs = HBoxContainer.new()
	_empty = Label.new()

	# left pane when a container is open: replaces the character
	_cpane = Control.new()
	_cpane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cpane.size = PAGE
	_cpane.visible = false
	_page.add_child(_cpane)
	_panel(_cpane, Rect2(10, 100, 876, 752))
	var show := _small(_button(_cpane, "Show Character [Tab]", func(): _set_left(false)), 14)
	show.position = Vector2(30, 112)
	show.size = Vector2(210, 32)
	_c_title = _label(_cpane, "", Vector2(262, 112), 22, Color.WHITE)
	_c_sub = _label(_cpane, "", Vector2(34, 156), 16, CyberDraw.ACCENT)
	_c_take = _small(_button(_cpane, "TAKE ALL [R]", func(): _take_all()), 15)
	_c_take.position = Vector2(700, 150)
	_c_take.size = Vector2(170, 34)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(26, 196)
	scroll.size = Vector2(844, 640)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cpane.add_child(scroll)
	_c_grid = GridContainer.new()
	_c_grid.columns = 5
	_c_grid.add_theme_constant_override("h_separation", 6)
	_c_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_c_grid)

	_tip = PanelContainer.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_theme_stylebox_override("panel", UITheme._box(Color(0.02, 0.06, 0.09, 0.97), CyberDraw.ACCENT, 1))
	_tip_text = Label.new()
	_tip_text.add_theme_font_size_override("font_size", 15)
	_tip.add_child(_tip_text)
	_tip.visible = false
	_page.add_child(_tip)

func _build_bottom() -> void:
	_panel(_page, Rect2(10, 858, 1580, 36))
	var back := _small(_button(_page, "[ESC] Close", func(): _show_yard()), 14)
	back.position = Vector2(20, 862)
	back.size = Vector2(150, 28)
	_bar_label = _label(_page, "", Vector2(190, 866), 14, CyberDraw.DIM)

# The keybind bar always matches the screen that is showing.
func _bar() -> void:
	if _bar_label == null:
		return
	if _left_cont:
		_bar_label.text = "[LMB] Take / Move      [Shift+LMB] Quick Transfer      [R] Take All      [RMB] Inspect      Drag: move or swap      [Tab] Show Character      [ESC] Close"
	elif _open > 0:
		_bar_label.text = "[LMB] Equip / Take off      [Shift+LMB] Quick Transfer      [RMB] Inspect (on a slot: take off)      Drag: move, swap or set a hotkey      [Tab] Show Container      [ESC] Close"
	else:
		_bar_label.text = "[LMB] Equip / Take off      [RMB] Inspect (on a slot: take off)      Drag: move, swap or set a hotkey      Wheel: zoom      [Tab / I] Close      [ESC] Close"

# ------------------------------------------------------------------ opening, closing and flipping panes
func open_chest(i: int) -> void:
	_msg = ""
	sync_in()
	super(i)
	_set_left(i > 0)

func _set_left(cont: bool) -> void:
	_left_cont = cont and _open > 0
	for n in _char_nodes:
		if is_instance_valid(n):
			n.visible = not _left_cont
	_cpane.visible = _left_cont
	_sv.render_target_update_mode = SubViewport.UPDATE_DISABLED if _left_cont else SubViewport.UPDATE_ALWAYS
	_msg = ""
	_fill()

func _input(event: InputEvent) -> void:
	if _open >= 0 and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or event.keycode == KEY_I:
			get_viewport().set_input_as_handled()
			if _open > 0:
				_set_left(not _left_cont)
			else:
				_show_yard()
			return
		if event.keycode == KEY_R and _left_cont:
			get_viewport().set_input_as_handled()
			_take_all()
			return
	super(event)

# ------------------------------------------------------------------ supplies: main.inventory <-> backpack
func make_supply(key: String, n: int) -> Dictionary:
	return {"id": "s:" + key, "name": SUPPLY[key][0], "slot": "supply", "supply": key, "count": n, "weight_lb": SUPPLY[key][1], "category": "Tools and supplies", "status": "ready", "files": {}}

func _count_in(list: Array, key: String) -> int:
	var n := 0
	for s in list:
		if str(s.get("supply", "")) == key:
			n += int(s["count"])
	return n

func _carried(key: String) -> int:
	var n := _count_in(stored, key) + int(_over.get(key, 0))
	for l in weapons:
		if str(weapons[l].get("supply", "")) == key:
			n += 1
	return n

# Adds n pieces to a list with room for cap stacks. Returns how many did not fit.
func _stack_into(list: Array, cap: int, key: String, n: int) -> int:
	var mx := int(SUPPLY[key][2])
	for s in list:
		if n <= 0:
			break
		if str(s.get("supply", "")) == key and int(s["count"]) < mx:
			var add := mini(n, mx - int(s["count"]))
			s["count"] = int(s["count"]) + add
			n -= add
	while n > 0 and list.size() < cap:
		var add2 := mini(n, mx)
		list.append(make_supply(key, add2))
		n -= add2
	return n

func _take_supply(key: String, n: int) -> void:
	var have_over := int(_over.get(key, 0))
	var from_over := mini(n, have_over)
	_over[key] = have_over - from_over
	n -= from_over
	var i := stored.size() - 1
	while n > 0 and i >= 0:
		var s: Dictionary = stored[i]
		if str(s.get("supply", "")) == key:
			var cut := mini(n, int(s["count"]))
			s["count"] = int(s["count"]) - cut
			n -= cut
			if int(s["count"]) <= 0:
				stored.remove_at(i)
		i -= 1
	for l in ["b", "a"]:
		if n > 0 and str(weapons[l].get("supply", "")) == key:
			weapons[l] = {}
			n -= 1

# The game's counts decide what is carried when the screen opens: pickups and used items change them while it is closed.
func sync_in() -> void:
	if main == null:
		return
	if main.has_method("auto_weapons"):
		main.auto_weapons()
	for key in SUPPLY:
		var want := int(main.inventory.get(key, 0))
		var have := _carried(key)
		if want > have and key in WEAPON_KEYS:
			var pref: Array = main.weapon_slots
			var li := 0
			for l in ["a", "b"]:
				if want > have and str(pref[li]) == key and weapons[l].is_empty():
					weapons[l] = make_supply(key, 1)
					have += 1
				li += 1
		if want > have:
			var left := _stack_into(stored, inventory_slots(), key, want - have)
			if left > 0:
				_over[key] = int(_over.get(key, 0)) + left
		elif want < have:
			_take_supply(key, have - want)

func sync_out() -> void:
	if main == null:
		return
	for key in SUPPLY:
		var n := _carried(key)
		if key in BOOL_KEYS:
			main.inventory[key] = n > 0
		else:
			main.inventory[key] = n
	main.weapon_slots = [str(weapons["a"].get("supply", "")), str(weapons["b"].get("supply", ""))]
	if main.has_method("after_inventory"):
		main.after_inventory()

# Carried things that did not fit move into the backpack as soon as there is room.
func _absorb_overflow() -> void:
	for key in _over.keys():
		var n := int(_over[key])
		if n > 0:
			_over[key] = _stack_into(stored, inventory_slots(), key, n)

# ------------------------------------------------------------------ what is where
func _cont() -> Array:
	return _chests[maxi(_open, 0)]["list"]

func _cont_cap() -> int:
	return int(_chests[maxi(_open, 0)].get("cap", 9))

func _lst(name: String) -> Array:
	return stored if name == "bag" else _cont()

func _cap(name: String) -> int:
	return inventory_slots() if name == "bag" else _cont_cap()

func _in_chest() -> bool:
	return _left_cont

func _say(text: String) -> void:
	if text.begins_with("Put the backpack in a chest"):
		text = "Your backpack stays on. Empty it and wear another to change."
	_msg = text
	if _bag_label != null:
		_bag_label.text = text
		_bag_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))

func _item_weight(it: Dictionary) -> float:
	return float(it["weight_lb"]) * float(it.get("count", 1))

func _refresh() -> void:
	super()
	var total := 0.0
	for slot in worn:
		total += float(worn[slot]["weight_lb"])
	for it in stored:
		total += _item_weight(it)
	for l in weapons:
		if not weapons[l].is_empty():
			total += float(weapons[l]["weight_lb"])
	if _weight != null:
		_weight.text = "%s / %d lb" % [str(snappedf(total, 0.1)), int(_limit())]
		_weight.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if total > _limit() else CyberDraw.TEXT)

func _fill_bag() -> void:
	_build_bag()

func _fill() -> void:
	if _open < 0 or _cpane == null:
		return
	_hover = {}
	_tip.visible = false
	_absorb_overflow()
	_build_bag()
	_build_cont()
	_build_hotkeys()
	_build_weapons()
	_keys_text.text = _key_items_text()
	_key_icons()
	_update_hint()
	_bar()

func _build_bag() -> void:
	var count := inventory_slots()
	var bag: String = str(worn["back"]["name"]) if worn.has("back") else "Pockets (no backpack)"
	if _msg != "":
		_bag_label.text = _msg
		_bag_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	else:
		_bag_label.text = "%s  -  %d / %d SLOTS USED" % [bag, stored.size(), count]
		_bag_label.add_theme_color_override("font_color", Color.WHITE)
	for c in _bag_grid.get_children():
		_bag_grid.remove_child(c)
		c.queue_free()
	for i in count:
		_slot_box(_bag_grid, stored[i] if i < stored.size() else {}, Vector2(128, 118), "bag", i)
	var extra := 0
	for k in _over:
		extra += int(_over[k])
	if extra > 0:
		_bag_label.text += "   (too much to carry: " + str(extra) + " more, make room)"

func _build_cont() -> void:
	if _open <= 0 or _c_grid == null:
		return
	var c: Dictionary = _chests[_open]
	var list: Array = c["list"]
	var cap := int(c.get("cap", 9))
	_c_title.text = "CONTAINER: " + str(c["name"]).replace("Wardrobe", "Dresser").to_upper()
	_c_sub.text = "CAPACITY  %d / %d SLOTS USED" % [list.size(), cap]
	for ch in _c_grid.get_children():
		_c_grid.remove_child(ch)
		ch.queue_free()
	for j in cap:
		_slot_box(_c_grid, list[j] if j < list.size() else {}, Vector2(160, 150), "cont", j)
	_c_take.disabled = list.is_empty()

func _build_weapons() -> void:
	for l in _wslots:
		var w: Dictionary = weapons[l]
		var nm: Label = _wslots[l]["name"]
		nm.text = str(w["name"]) if not w.is_empty() else "Empty"
		nm.add_theme_color_override("font_color", CyberDraw.TEXT if not w.is_empty() else CyberDraw.DIM)

func _free_weapon_slot() -> String:
	for l in ["a", "b"]:
		if weapons[l].is_empty():
			return l
	return ""

# Equip the weapon at index i of a list into slot l. A weapon already there takes its place in the list.
func _equip_weapon(listname: String, i: int, l: String) -> void:
	var list := _lst(listname)
	var it: Dictionary = list[i]
	if weapons[l].is_empty():
		list.remove_at(i)
	else:
		list[i] = weapons[l]
	weapons[l] = it
	_refresh()

# Weapon back into a list (backpack by default). Needs a free slot there.
func _unequip_weapon(l: String, listname := "bag") -> bool:
	var list := _lst(listname)
	if weapons[l].is_empty():
		return false
	if list.size() >= _cap(listname):
		_say("No room.")
		return false
	list.append(weapons[l])
	weapons[l] = {}
	_refresh()
	return true

func _weapon_click(l: String) -> void:
	_msg = ""
	_unequip_weapon(l, "cont" if _left_cont else "bag")
	_fill()

# ChatGPT's painted icons for the two quest key items, in a small row beside the key items line.
const _KEY_ICON := {"photo": ["act1_painted_family_photo_icon_v1.webp", "Family photo"], "package": ["act1_painted_rook_package_icon_v1.webp", "Package for Rook"]}
var _icon_row: HBoxContainer

func _key_icons() -> void:
	if main == null:
		return
	if _icon_row == null:
		_icon_row = HBoxContainer.new()
		_icon_row.position = Vector2(1530, 770)
		_icon_row.add_theme_constant_override("separation", 4)
		_page.add_child(_icon_row)
		_keys_text.size = Vector2(590, 52)
	for c in _icon_row.get_children():
		_icon_row.remove_child(c)
		c.queue_free()
	for k in _KEY_ICON:
		if not bool(main.inventory.get(k, false)):
			continue
		var p := "res://assets/textures/test_world/act1_burned/" + String(_KEY_ICON[k][0])
		if not ResourceLoader.exists(p):
			continue
		var tr := TextureRect.new()
		tr.texture = load(p) as Texture2D
		tr.custom_minimum_size = Vector2(32, 32)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.tooltip_text = String(_KEY_ICON[k][1])
		_icon_row.add_child(tr)

func _key_items_text() -> String:
	if main == null:
		return ""
	var bits: Array = []
	for k in KEY_ITEMS:
		if bool(main.inventory.get(k[0], false)):
			bits.append(k[1])
	if int(main.inventory.get("gp2", 0)) > 0:
		bits.append("GP2 x%d" % int(main.inventory["gp2"]))
	if int(main.inventory.get("seed", 0)) > 0:
		bits.append("Seeds x%d" % int(main.inventory["seed"]))
	if int(main.inventory.get("feed", 0)) > 0:
		bits.append("Goat feed")
	return ", ".join(bits) if not bits.is_empty() else "None yet."

# ------------------------------------------------------------------ one slot box
func _slot_box(parent: Node, it: Dictionary, size: Vector2, src: String, idx: int) -> Button:
	var b := _small(Button.new(), 13)
	b.custom_minimum_size = size
	parent.add_child(b)
	var filled := not it.is_empty()
	b.focus_mode = Control.FOCUS_ALL if filled else Control.FOCUS_NONE
	if not filled:
		var look: StyleBox = UITheme._box(Color(0.02, 0.06, 0.09, 0.85), Color(CyberDraw.ACCENT, 0.22), 1)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, look)
	else:
		var h := size.y - 44.0
		if it.has("supply"):
			var sw := ColorRect.new()
			sw.color = Color(SUPPLY[it["supply"]][3], 0.85)
			sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sw.position = Vector2(size.x * 0.5 - 28.0, 8)
			sw.size = Vector2(56, h - 10.0)
			b.add_child(sw)
			var g := _label(b, str(it["name"]).substr(0, 1), Vector2(size.x * 0.5 - 28.0, 8), 30, Color(0.03, 0.06, 0.09))
			g.size = Vector2(56, h - 10.0)
			g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		else:
			var pic := TextureRect.new()
			pic.texture = _icon(it["id"])
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pic.position = Vector2(size.x * 0.5 - 40.0, 4)
			pic.size = Vector2(80, h)
			b.add_child(pic)
		var nm := _label(b, str(it["name"]), Vector2(5, size.y - 42.0), 12, CyberDraw.TEXT, size.x - 10.0)
		nm.size = Vector2(size.x - 10.0, 40)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_constant_override("line_spacing", -3)
		nm.max_lines_visible = 2
		if int(it.get("count", 1)) > 1:
			var cn := _label(b, "x%d" % int(it["count"]), Vector2(size.x - 52.0, 4), 15, CyberDraw.GOLD)
			cn.size = Vector2(46, 20)
			cn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.mouse_entered.connect(func(): _show_tip(it, b))
		b.focus_entered.connect(func(): _show_tip(it, b))
		b.mouse_exited.connect(func(): _hide_tip(it))
		b.focus_exited.connect(func(): _hide_tip(it))
		b.pressed.connect(func(): _click(src, idx))
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and not it.has("supply") and not _left_cont:
				_set_view(_view_for(it["slot"])))
	b.set_drag_forwarding(_drag_get.bind(src, idx, b), _drag_can.bind(src, idx), _drag_put.bind(src, idx))
	return b

func _show_tip(it: Dictionary, b: Control) -> void:
	_hover = it
	var n := int(it.get("count", 1))
	var text := "%s\n%s\nWeight: %s lb%s" % [it["name"], it.get("category", ""), str(snappedf(_item_weight(it), 0.01)), (" (%d x %s)" % [n, str(it["weight_lb"])]) if n > 1 else ""]
	if str(it.get("status", "ready")) == "close":
		text += "\nStand-in model, not final"
	if it.has("supply"):
		var sk := str(it["supply"])
		text += "\n\n" + ("Click to equip it as a weapon (quick slot 1 or 2)." if sk in WEAPON_KEYS else ("Drag onto hotkey 3 or 4 to use it." if sk in HOTKEYABLE else "Kept for crafting and quests."))
	_tip_text.text = text
	_tip.visible = true
	_tip.reset_size()
	var at: Vector2 = (b.global_position - _page.global_position) / _page.scale
	var size: Vector2 = _tip.get_combined_minimum_size()
	var x: float = at.x + b.size.x + 6.0
	if x + size.x > PAGE.x - 10.0:
		x = at.x - size.x - 6.0
	_tip.position = Vector2(maxf(x, 4.0), clampf(at.y, 100.0, PAGE.y - size.y - 50.0))

# ------------------------------------------------------------------ clicks
func _click(src: String, idx: int) -> void:
	_msg = ""
	var shift := Input.is_key_pressed(KEY_SHIFT)
	if src == "cont":
		_cont_click(idx)
	elif _left_cont and not (Input.is_key_pressed(KEY_CTRL)):
		_transfer(stored, idx, _cont(), _cont_cap(), false)
	elif shift:
		_say("Open a container to quick transfer.")
	else:
		var it: Dictionary = stored[idx]
		if it.has("supply") and str(it["supply"]) in WEAPON_KEYS:
			var l := _free_weapon_slot()
			_equip_weapon("bag", idx, l if l != "" else "a")
		elif it.has("supply"):
			_say("Drag it onto hotkey 3 or 4 to use it." if str(it["supply"]) in HOTKEYABLE else "That is kept for crafting and quests.")
		else:
			toggle(it)
	_fill()

func _cont_click(j: int) -> void:
	var list := _cont()
	if j >= list.size():
		return
	var it: Dictionary = list[j]
	if it["slot"] == "back":
		if worn.has("back"):
			_say("You are already wearing a backpack.")
		else:
			list.remove_at(j)
			worn["back"] = it
			_refresh()
		return
	_transfer(list, j, stored, inventory_slots(), true)

# Moves the item at index i of src into dst. Returns how many pieces moved. Stacks fill stacks that have room first.
func _transfer(src: Array, i: int, dst: Array, dcap: int, to_bag: bool, quiet := false) -> int:
	var it: Dictionary = src[i]
	if to_bag and it["slot"] == "back":
		if not quiet:
			_say("A backpack is worn, not carried.")
		return 0
	if it.has("supply"):
		var n := int(it["count"])
		var left := _stack_into(dst, dcap, str(it["supply"]), n)
		if left == 0:
			src.remove_at(i)
		else:
			it["count"] = left
		if not quiet:
			if left == n:
				_say("No room.")
			elif left > 0:
				_say("Only some of it fit.")
		return n - left
	if dst.size() >= dcap:
		if not quiet:
			_say("No room.")
		return 0
	src.remove_at(i)
	dst.append(it)
	return 1

func _take_all() -> void:
	_msg = ""
	if not _left_cont:
		return
	var list := _cont()
	var i := 0
	while i < list.size():
		if list[i]["slot"] == "back":
			i += 1
			continue
		var before := list.size()
		var moved := _transfer(list, i, stored, inventory_slots(), true, true)
		if moved == 0 or list.size() == before:
			i += 1
	var left := 0
	for it in list:
		left += 1
	if left > 0:
		_say("Not everything fit. %d slot%s left in the %s." % [left, "" if left == 1 else "s", str(_chests[_open]["name"]).to_lower()])
	_fill()

func _take_all_off() -> void:
	_msg = ""
	var missed := false
	for slot in worn.keys():
		if worn.has(slot) and slot != "back":
			var count := worn.size()
			toggle(worn[slot])
			if worn.size() == count:
				missed = true
	if missed:
		_say("No room in the backpack for everything.")
	_fill()

func _slot_off(slot: String) -> void:
	_msg = ""
	super(slot)
	_fill()

# ------------------------------------------------------------------ dragging
func _drag_none(_at: Vector2) -> Variant:
	return null

func _drag_get(_at: Vector2, src: String, idx: int, b: Control) -> Variant:
	var list := _lst(src)
	if idx >= list.size():
		return null
	var it: Dictionary = list[idx]
	_drag_preview(b, str(it["name"]))
	return {"src": src, "i": idx, "it": it}

func _drag_worn(_at: Vector2, slot: String) -> Variant:
	if not worn.has(slot):
		return null
	var it: Dictionary = worn[slot]
	var b: Control = _slot_tiles[slot]["button"]
	_drag_preview(b, str(it["name"]))
	return {"src": "worn", "slot": slot, "it": it}

func _drag_wslot(_at: Vector2, l: String, b: Control) -> Variant:
	if weapons[l].is_empty():
		return null
	_drag_preview(b, str(weapons[l]["name"]))
	return {"src": "wslot", "slot": l, "it": weapons[l]}

func _drag_preview(b: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", CyberDraw.GOLD)
	b.set_drag_preview(l)

func _drag_can(_at: Vector2, data: Variant, tgt: String, idx: Variant) -> bool:
	if not (data is Dictionary) or not data.has("src"):
		return false
	var it: Dictionary = data["it"]
	match tgt:
		"hot":
			if str(data["src"]) != "bag" or not it.has("supply"):
				return false
			return str(it["supply"]) in (WEAPON_KEYS if int(idx) < 2 else HOTKEYABLE)
		"wslot":
			return str(data["src"]) in ["bag", "cont", "wslot"] and it.has("supply") and str(it["supply"]) in WEAPON_KEYS
		"worn":
			return str(data["src"]) == "bag" and not it.has("supply") and (it["slot"] == str(idx) or (str(idx) == "shirt" and it["slot"] == "full_body"))
		"bag":
			return not (_left_cont and str(data["src"]) == "worn")
		"cont":
			return _left_cont and str(data["src"]) != "worn"
	return false

func _drag_put(_at: Vector2, data: Variant, tgt: String, idx: Variant) -> void:
	_msg = ""
	var src := str(data["src"])
	var it: Dictionary = data["it"]
	match tgt:
		"hot":
			if int(idx) < 2:
				_equip_weapon(src, int(data["i"]), "a" if int(idx) == 0 else "b")
			else:
				_assign_hotkey(int(idx), str(it["supply"]))
		"wslot":
			if src == "wslot":
				var other := "b" if str(data["slot"]) == "a" else "a"
				if str(idx) == other:
					var t: Dictionary = weapons["a"]
					weapons["a"] = weapons["b"]
					weapons["b"] = t
			else:
				_equip_weapon(src, int(data["i"]), str(idx))
		"worn":
			toggle(it)
		"bag", "cont":
			if src == "wslot":
				_unequip_weapon(str(data["slot"]), tgt)
			elif src == "worn":
				toggle(worn[str(data["slot"])])
			else:
				_move_between(src, int(data["i"]), tgt, int(idx))
	_fill()

# Drop on a slot: an empty slot takes the item, a full one swaps (or merges the same kind of stack).
func _move_between(sname: String, i: int, tname: String, j: int) -> void:
	var a := _lst(sname)
	var b := _lst(tname)
	if i >= a.size():
		return
	if sname == tname:
		if j == i:
			return
		if j >= a.size():
			var x: Dictionary = a[i]
			a.remove_at(i)
			a.append(x)
		else:
			_swap_or_merge(a, i, j)
		return
	var s: Dictionary = a[i]
	if tname == "bag" and s["slot"] == "back":
		_say("A backpack is worn, not carried.")
		return
	if j < b.size():
		var t: Dictionary = b[j]
		if s.has("supply") and str(t.get("supply", "")) == str(s["supply"]):
			_transfer(a, i, b, _cap(tname), tname == "bag")
			return
		if sname == "bag" and t["slot"] == "back":
			_say("A backpack is worn, not carried.")
			return
		b[j] = s
		a[i] = t
	else:
		_transfer(a, i, b, _cap(tname), tname == "bag")

func _swap_or_merge(a: Array, i: int, j: int) -> void:
	var s: Dictionary = a[i]
	var t: Dictionary = a[j]
	if s.has("supply") and str(t.get("supply", "")) == str(s["supply"]):
		var room := int(SUPPLY[s["supply"]][2]) - int(t["count"])
		if room > 0:
			var mv := mini(room, int(s["count"]))
			t["count"] = int(t["count"]) + mv
			s["count"] = int(s["count"]) - mv
			if int(s["count"]) <= 0:
				a.remove_at(i)
			return
	a[i] = t
	a[j] = s

# ------------------------------------------------------------------ hotkeys
func _build_hotkeys() -> void:
	for c in _hk_row.get_children():
		_hk_row.remove_child(c)
		c.queue_free()
	for i in 6:
		var b := _small(Button.new(), 13)
		b.custom_minimum_size = Vector2(104, 56)
		b.focus_mode = Control.FOCUS_NONE
		b.text = "%d\n%s" % [i + 1, _hk_text(i)]
		_hk_row.add_child(b)
		if i < 4:
			b.gui_input.connect(func(ev):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
					if i < 2:
						_unequip_weapon("a" if i == 0 else "b", "bag")
					else:
						_assign_hotkey(i, "")
					_fill())
			b.set_drag_forwarding(_drag_none, _drag_can.bind("hot", i), _drag_put.bind("hot", i))
		else:
			b.disabled = true

func _hk_text(i: int) -> String:
	if main == null:
		return ""
	if i == 4:
		return "Supplies"
	if i == 5:
		return "Device" if bool(main.inventory.get("device", false)) else ""
	if i < 2:
		var w: Dictionary = weapons["a" if i == 0 else "b"]
		return str(w["name"]) if not w.is_empty() else ("Fists" if i == 0 else "-")
	var key := String(main.hotkeys[i])
	if key == "":
		return "-"
	return str(SUPPLY[key][0]) + ("" if _carried(key) > 0 else " (none)")

func _assign_hotkey(i: int, key: String) -> void:
	if main == null or i < 2 or i > 3:
		return
	if key != "":
		for k in 4:
			if String(main.hotkeys[k]) == key:
				main.hotkeys[k] = ""
	main.hotkeys[i] = key
	if main.has_method("_refresh_slots"):
		main._refresh_slots()

# ------------------------------------------------------------------ the first-time wardrobe steps
func _update_hint() -> void:
	if _hint == null:
		return
	var here := _open > 0 and _open < _chests.size() and str(_chests[_open]["name"]) == "Wardrobe"
	_hint.visible = tutorial and here
	_keys_title.visible = not _hint.visible
	_keys_text.visible = not _hint.visible
	if _icon_row != null:
		_icon_row.visible = _keys_text.visible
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
		_hint_text.text = "You're dressed. Esc closes this screen. From now on the I key opens your inventory any time."
	elif _left_cont:
		if _cont().is_empty():
			_hint_text.text = "Now press Tab to show your character, then click each piece in your backpack to put it on. You still need " + ", ".join(need) + "."
		else:
			_hint_text.text = "Shela's spare clothes are in the dresser. Click a piece to take it into your backpack. You still need " + ", ".join(need) + "."
	else:
		_hint_text.text = "Click each piece in your backpack to put it on. You still need " + ", ".join(need) + ". Tab goes back to the dresser."
	_hint.reset_size()
