extends CanvasLayer
# Test World only: the merchant screen (Hollis in the restored repair shop). Prices are GP2 from data/item_prices.json (scripts/item_prices.gd).
# Buy side: the shop sells Common supplies only. Sell side: it buys anything that has a price and is counted in main.inventory
# (supplies, creature drops, ammunition), clothing and gear in the bag (worn pieces must come off first), and carried guns.
# Clothing, gear and guns for sale depend on the day and the player level (Uncommon from level 4, Rare from 8, never Legendary). Creatures never drop GP2.
# Esc or Close leaves.

const _P = preload("res://scripts/item_prices.gd")
const STOCK := ["ration", "cloth", "parts", "meat", "rounds"]      # Common supplies Hollis keeps in stock (no limit on how many)
const SELLABLE := ["ration", "cloth", "parts", "meat", "rounds", "kit", "repair_kit", "claw", "tooth", "stinger", "wing_plate"]
const NAMES := {"ration": "Ration", "cloth": "Cloth", "parts": "Spare parts", "meat": "Raw meat", "rounds": "Rounds", "kit": "First aid kit",
	"repair_kit": "Small repair kit", "claw": "Claw", "tooth": "Tooth", "stinger": "Stinger", "wing_plate": "Wing plate"}

const GEAR_SLOTS := ["pants", "shirt", "footwear", "gloves", "head", "belt", "eyewear", "wrist"]     # Hollis stocks two pieces of each
const TIER_LEVEL := {"C": 1, "U": 4, "R": 8}           # player level that unlocks each rarity in the shop (placeholders); Legendary is never sold
var _gear_stock: Array = []
var _stock_level := -1
var _stock_day := -1                                     # the game day the stock was picked for; it changes every day
# Shop profiles (Orrery Pit shops): what each one sells and what it will buy. "buys": all | supplies | guns (supplies and guns).
const PROFILES := {
	"default": {"stock": STOCK, "gear": true, "guns": true, "buys": "all"},
	"market": {"stock": ["ration", "meat", "cloth", "kit"], "gear": false, "guns": false, "buys": "supplies"},
	"weapons": {"stock": ["rounds"], "gear": false, "guns": true, "buys": "guns"},
	"pawn": {"stock": [], "gear": true, "guns": true, "buys": "all"},
	"farm": {"stock": ["ration", "meat", "cloth"], "gear": false, "guns": false, "buys": "supplies"},
	"hardware": {"stock": ["parts", "repair_kit", "rounds", "cloth"], "gear": false, "guns": false, "buys": "supplies"},
	"jake": {"stock": ["parts", "repair_kit"], "gear": false, "guns": false, "buys": "supplies"},
	"diner": {"stock": ["ration", "meat"], "gear": false, "guns": false, "buys": "supplies"},
	"bakery": {"stock": ["ration"], "gear": false, "guns": false, "buys": "supplies"},
}
var profile := ""
var who_name := ""

signal closed

var main: Node
var player: Player
var _gp_label: Label
var _buy_box: VBoxContainer
var _sell_box: VBoxContainer
var _msg: Label

static func open(m: Node, p: Player, who: String, prof: String = "") -> void:
	var v = load("res://scripts/tw_vendor.gd").new()
	v.main = m
	v.player = p
	v.profile = prof
	v.who_name = who
	m.add_child(v)
	v._build(who)

func _build(who: String) -> void:
	layer = 12
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.make()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := CyberPanel.new(18)
	root.add_child(panel)
	UITheme.anchor(panel, Control.PRESET_CENTER, -430, -300, 430, 300)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var head := Label.new()
	head.text = "%s's shop" % who.capitalize()
	head.add_theme_font_size_override("font_size", 24)
	head.add_theme_color_override("font_color", CyberDraw.ACCENT)
	v.add_child(head)
	_gp_label = Label.new()
	_gp_label.add_theme_font_size_override("font_size", 18)
	_gp_label.add_theme_color_override("font_color", CyberDraw.GOLD)
	v.add_child(_gp_label)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 20)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	_buy_box = _column(cols, "BUY")
	_sell_box = _column(cols, "SELL (%s buys what this shop deals in)" % who_name.capitalize())
	_msg = Label.new()
	_msg.add_theme_font_size_override("font_size", 14)
	_msg.add_theme_color_override("font_color", CyberDraw.DIM)
	v.add_child(_msg)
	var close := Button.new()
	close.text = "Close"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(_close)
	v.add_child(close)
	_refresh()

func _column(parent: Node, title: String) -> VBoxContainer:
	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(outer)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", CyberDraw.TEXT)
	outer.add_child(t)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(sc)
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 6)
	sc.add_child(c)
	return c

func _prof() -> Dictionary:
	return PROFILES.get(profile, PROFILES["default"])

func _refresh() -> void:
	_gp_label.text = "You have %d GP2" % int(main.inventory.get("gp2", 0))
	for box in [_buy_box, _sell_box]:
		for ch in box.get_children():
			ch.queue_free()
	for k in (_prof()["stock"] as Array):
		var price: int = _P.buy_price(str(k))
		var b := Button.new()
		b.text = "%s   %d GP2" % [NAMES.get(k, k), price]
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = int(main.inventory.get("gp2", 0)) < price
		b.pressed.connect(_buy.bind(str(k)))
		_buy_box.add_child(b)
	_gear_and_guns()
	var any := false
	for k in SELLABLE:
		var have := int(main.inventory.get(k, 0))
		if have <= 0:
			continue
		any = true
		var b := Button.new()
		b.text = "%s x%d   sell one for %d GP2" % [NAMES.get(k, k), have, _P.sell_price(k)]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_sell.bind(k))
		_sell_box.add_child(b)
	var sc: Object = _screen()
	if sc != null and str(_prof()["buys"]) == "all":
		for it in (sc.stored as Array):
			var key := str(it.get("id", ""))
			if not _P.known(key):
				continue
			any = true
			_row(_sell_box, "%s   sell for %d GP2" % [it["name"], _P.sell_price(key)], _sell_gear.bind(it))
	var gu: Object = main._guns
	if gu != null and str(_prof()["buys"]) in ["all", "guns"]:
		for slot in ["side", "long"]:
			var g := str(gu.carried[slot])
			if g != "" and _P.known(g):
				any = true
				_row(_sell_box, "%s (gun)   sell for %d GP2" % [gu.GUNS[g]["name"], _P.sell_price(g)], _sell_gun.bind(slot))
	if not any:
		var l := Label.new()
		l.text = "Nothing to sell."
		_sell_box.add_child(l)

func _buy(k: String) -> void:
	var price: int = _P.buy_price(k)
	if int(main.inventory.get("gp2", 0)) < price:
		return
	main.inventory["gp2"] -= price
	main.inventory[k] = int(main.inventory.get(k, 0)) + 1
	_msg.text = "Bought one %s for %d GP2." % [NAMES.get(k, k).to_lower(), price]
	main._sync_flags()
	main._refresh_slots()
	_refresh()

func _sell(k: String) -> void:
	if int(main.inventory.get(k, 0)) <= 0:
		return
	var price: int = _P.sell_price(k)
	main.inventory[k] -= 1
	main.inventory["gp2"] = int(main.inventory.get("gp2", 0)) + price
	_msg.text = "Sold one %s for %d GP2." % [NAMES.get(k, k).to_lower(), price]
	main._sync_flags()
	main._refresh_slots()
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()
	queue_free()

# ------------------------------------------------------------------ clothing, gear and guns
func _screen() -> Object:
	return main._gear.screen if main._gear != null else null

func _row(box: Node, text: String, cb: Callable, off := false) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = off
	b.pressed.connect(cb)
	box.add_child(b)

func _gear_and_guns() -> void:
	var sc: Object = _screen()
	var gp := int(main.inventory.get("gp2", 0))
	if sc != null and bool(_prof()["gear"]):
		if _stock_day != main.day or _stock_level != main.level:
			_stock_day = main.day
			_stock_level = main.level
			_gear_stock = _pick_gear(sc)
		for it in _gear_stock:
			var key := str(it["id"])
			var price: int = _P.buy_price(key)
			_row(_buy_box, "%s   %d GP2" % [it["name"], price], _buy_gear.bind(it), gp < price)
	var gu: Object = main._guns
	if gu != null and bool(_prof()["guns"]):
		var guns: Array = []
		for g in gu.GUNS:
			if _tier_ok(_P.rarity(str(g))) and _P.known(str(g)):
				guns.append(str(g))
		guns.sort()
		for i in mini(4, guns.size()):                       # four guns each day from the tiers the player's level allows
			var g: String = guns[(main.day * 4 + i) % guns.size()]
			var price: int = _P.buy_price(g)
			_row(_buy_box, "%s (gun)   %d GP2" % [gu.GUNS[g]["name"], price], _buy_gun.bind(g), gp < price)

func _tier_ok(r: String) -> bool:
	return TIER_LEVEL.has(r) and main.level >= int(TIER_LEVEL[r])

# Two pieces of each slot that exist for the current character, from the rarities the player's level allows (the day picks which).
func _pick_gear(sc: Object) -> Array:
	var d := _P._data()
	var out: Array = []
	var pool := {}                                       # slot -> Common ids, in a fixed order so the day decides the pick
	for id in (d["items"] as Dictionary):
		var e: Dictionary = d["items"][id]
		if not _tier_ok(str(e.get("rarity", ""))) or not GEAR_SLOTS.has(e.get("slot", "")):
			continue
		if main._gear._item(str(id)).is_empty():
			continue
		if not pool.has(e["slot"]):
			pool[e["slot"]] = []
		pool[e["slot"]].append(str(id))
	for slot in pool:
		var ids: Array = pool[slot]
		ids.sort()
		for i in mini(2, ids.size()):
			var pick: String = ids[(main.day * 2 + i + str(slot).hash() % 7) % ids.size()]
			out.append(main._gear._item(pick).duplicate(true))
	return out

func _buy_gear(it: Dictionary) -> void:
	var sc: Object = _screen()
	var key := str(it["id"])
	var price: int = _P.buy_price(key)
	if int(main.inventory.get("gp2", 0)) < price:
		return
	if sc.stored.size() >= sc.inventory_slots():
		_msg.text = "No free inventory slots."
		return
	main.inventory["gp2"] -= price
	var mine: Dictionary = it.duplicate(true)
	sc.store(mine)
	_msg.text = "Bought %s for %d GP2. It is in your bag." % [it["name"], price]
	_refresh()

func _sell_gear(it: Dictionary) -> void:
	var sc: Object = _screen()
	var price: int = _P.sell_price(str(it["id"]))
	sc.take_out(it)
	main.inventory["gp2"] = int(main.inventory.get("gp2", 0)) + price
	_msg.text = "Sold %s for %d GP2." % [it["name"], price]
	_refresh()

func _buy_gun(g: String) -> void:
	var gu: Object = main._guns
	var slot := "side" if gu.GUNS[g]["side"] else "long"
	var price: int = _P.buy_price(g)
	if int(main.inventory.get("gp2", 0)) < price:
		return
	if str(gu.carried[slot]) != "":
		_msg.text = "You already carry a %s gun. Sell it first." % ("side" if slot == "side" else "long")
		return
	main.inventory["gp2"] -= price
	gu.take(g)
	_msg.text = "Bought the %s for %d GP2." % [gu.GUNS[g]["name"], price]
	_refresh()

func _sell_gun(slot: String) -> void:
	var gu: Object = main._guns
	var g := str(gu.carried[slot])
	if g == "":
		return
	var price: int = _P.sell_price(g)
	if gu.cur == g:
		gu.put_away()
	gu.carried[slot] = ""
	main.inventory["gp2"] = int(main.inventory.get("gp2", 0)) + price
	_msg.text = "Sold the %s for %d GP2." % [gu.GUNS[g]["name"], price]
	_refresh()
