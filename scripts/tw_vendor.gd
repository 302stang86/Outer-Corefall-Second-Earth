extends CanvasLayer
# Test World only: the merchant screen (Hollis in the restored repair shop). Prices are GP2 from data/item_prices.json (scripts/item_prices.gd).
# Buy side: the shop sells Common supplies only. Sell side: it buys anything that has a price and is counted in main.inventory
# (supplies, creature drops, ammunition). Selling or buying clothing, gear and weapons in the bag is not wired yet.
# Esc or Close leaves.

const _P = preload("res://scripts/item_prices.gd")
const STOCK := ["ration", "cloth", "parts", "meat", "rounds"]      # Common supplies Hollis keeps in stock (no limit on how many)
const SELLABLE := ["ration", "cloth", "parts", "meat", "rounds", "kit", "repair_kit", "claw", "tooth", "stinger", "wing_plate"]
const NAMES := {"ration": "Ration", "cloth": "Cloth", "parts": "Spare parts", "meat": "Raw meat", "rounds": "Rounds", "kit": "First aid kit",
	"repair_kit": "Small repair kit", "claw": "Claw", "tooth": "Tooth", "stinger": "Stinger", "wing_plate": "Wing plate"}

signal closed

var main: Node
var player: Player
var _gp_label: Label
var _buy_box: VBoxContainer
var _sell_box: VBoxContainer
var _msg: Label

static func open(m: Node, p: Player, who: String) -> void:
	var v = load("res://scripts/tw_vendor.gd").new()
	v.main = m
	v.player = p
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
	_buy_box = _column(cols, "BUY (Common goods)")
	_sell_box = _column(cols, "SELL (Hollis buys anything with a price)")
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
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 6)
	parent.add_child(c)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", CyberDraw.TEXT)
	c.add_child(t)
	return c

func _refresh() -> void:
	_gp_label.text = "You have %d GP2" % int(main.inventory.get("gp2", 0))
	for box in [_buy_box, _sell_box]:
		for ch in box.get_children().slice(1):
			ch.queue_free()
	for k in STOCK:
		var price: int = _P.buy_price(k)
		var b := Button.new()
		b.text = "%s   %d GP2" % [NAMES.get(k, k), price]
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = int(main.inventory.get("gp2", 0)) < price
		b.pressed.connect(_buy.bind(k))
		_buy_box.add_child(b)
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
