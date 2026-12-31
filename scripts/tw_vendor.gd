extends CanvasLayer
# Test World only: the merchant screen (Hollis in the restored repair shop). Prices are GP2 from data/item_prices.json (scripts/item_prices.gd).
# Buy side: the shop sells Common supplies only. Sell side: it buys anything that has a price and is counted in main.inventory
# (supplies, creature drops, ammunition), clothing and gear in the bag (worn pieces must come off first), and carried guns.
# Clothing, gear and guns for sale depend on the day and the player level (Uncommon from level 4, Rare from 8, never Legendary). Creatures never drop GP2.
# Screen layout: a banner (shop name and your wallet), the shop's wares on the left (Buy / Sell tabs, category chips, a detail card with a quantity picker),
# your bag on the right as tiles, and a key strip along the bottom. Click selects, Shift+click trades one at once. Esc leaves.

const _P = preload("res://scripts/item_prices.gd")
const _Rarity = preload("res://scripts/item_rarity.gd")
const STOCK := ["ration", "cloth", "parts", "meat", "rounds"]      # Common supplies Hollis keeps in stock (no limit on how many)
const SELLABLE := ["ration", "cloth", "parts", "meat", "rounds", "kit", "repair_kit", "claw", "tooth", "stinger", "wing_plate"]
const NAMES := {"ration": "Ration", "cloth": "Cloth", "parts": "Spare parts", "meat": "Raw meat", "rounds": "Rounds", "kit": "First aid kit",
	"repair_kit": "Small repair kit", "claw": "Claw", "tooth": "Tooth", "stinger": "Stinger", "wing_plate": "Wing plate"}

const DESC := {"ration": "A packed meal. Restores 15 health and refills stamina.", "kit": "Restores 40 health.", "repair_kit": "A small kit for repairing worn things.",
	"parts": "Mechanical parts for repairs and fixes.", "cloth": "Clean cloth for bandages and mending.", "meat": "Raw meat from a creature.", "rounds": "Ammunition.",
	"claw": "A creature's claw. Merchants buy it.", "tooth": "A creature's tooth. Merchants buy it.", "stinger": "A creature's stinger. Merchants buy it.", "wing_plate": "A hard plate from a creature's wing. Merchants buy it."}
const CAT := {"ration": "Supplies", "meat": "Supplies", "kit": "Supplies", "repair_kit": "Supplies", "rounds": "Supplies",
	"parts": "Materials", "cloth": "Materials", "claw": "Materials", "tooth": "Materials", "stinger": "Materials", "wing_plate": "Materials"}
const CATS := ["All", "Gear", "Supplies", "Materials"]
const ICON_DIR := "res://assets/ui/shop_icons/"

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
var _title: Label
var _msg: Label
var _tab := "buy"                                        # left side: "buy" (the wares) or "sell" (your things, as a list)
var _cat := "All"
var _sel_l := ""
var _sel_r := ""
var _qty_l := 1
var _qty_r := 1
var _left_entries: Array = []
var _right_entries: Array = []
var _left_scroll: ScrollContainer
var _right_scroll: ScrollContainer
var _left_list: VBoxContainer
var _left_detail: VBoxContainer
var _left_head: Label
var _right_grid: GridContainer
var _right_empty: GridContainer
var _right_slots: Label
var _right_detail: VBoxContainer
var _tab_btns := {}
var _chip_btns := {}
var _tex_cache := {}

# A small hexagon drawn when an item has no picture yet.
class _Crest extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.32
		var pts := PackedVector2Array()
		for i in 7:
			var a := TAU * float(i) / 6.0 + PI / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_polyline(pts, Color(0.25, 0.85, 1.0, 0.55), 2.0)
		draw_circle(c, r * 0.22, Color(0.25, 0.85, 1.0, 0.45))

static func open(m: Node, p: Player, who: String, prof: String = "") -> void:
	var v = load("res://scripts/tw_vendor.gd").new()
	v.main = m
	v.player = p
	v.profile = prof
	v.who_name = who
	m.add_child(v)
	v._build(who)

# ------------------------------------------------------------------ the screen
func _place(c: Control, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0

func _sb(bg: Color, border: Color, bw: int, pad: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(4)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s

func _lbl(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build(who: String) -> void:
	layer = 12
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.make()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	# banner: shop name and wallet
	var banner := CyberPanel.new(8)
	root.add_child(banner)
	_place(banner, 0.34, 0.05, 0.66, 0.145)
	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	bv.add_theme_constant_override("separation", 2)
	banner.add_child(bv)
	_title = _lbl("%s'S SHOP \u2014 TRADING" % who.to_upper(), 28, Color(1, 1, 1))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_title)
	_gp_label = _lbl("", 18, CyberDraw.ACCENT)
	_gp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_gp_label)
	# left panel: the shop's wares
	var lp := CyberPanel.new(16)
	root.add_child(lp)
	_place(lp, 0.195, 0.165, 0.495, 0.895)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	lp.add_child(lv)
	lv.add_child(_lbl("NPC SHOP (BUY)", 20, Color(1, 1, 1)))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	lv.add_child(tabs)
	for t in [["buy", "[ BUY ]"], ["sell", "[ SELL TO %s ]" % who.to_upper()]]:
		var tb := Button.new()
		tb.text = str(t[1])
		tb.focus_mode = Control.FOCUS_NONE
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_theme_font_size_override("font_size", 16)
		tb.pressed.connect(_set_tab.bind(str(t[0])))
		tabs.add_child(tb)
		_tab_btns[str(t[0])] = tb
	_left_head = _lbl("", 15, CyberDraw.DIM)
	lv.add_child(_left_head)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	lv.add_child(chips)
	for c in CATS:
		var cb := Button.new()
		cb.text = str(c)
		cb.focus_mode = Control.FOCUS_NONE
		cb.add_theme_font_size_override("font_size", 15)
		cb.pressed.connect(_set_cat.bind(str(c)))
		chips.add_child(cb)
		_chip_btns[str(c)] = cb
	_left_scroll = ScrollContainer.new()
	_left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(_left_scroll)
	_left_list = VBoxContainer.new()
	_left_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_list.add_theme_constant_override("separation", 6)
	_left_scroll.add_child(_left_list)
	_left_detail = VBoxContainer.new()
	_left_detail.custom_minimum_size = Vector2(0, 150)
	_left_detail.add_theme_constant_override("separation", 6)
	lv.add_child(_left_detail)
	# right panel: your bag
	var rp := CyberPanel.new(16)
	rp.set_accent(CyberDraw.ACCENT)
	root.add_child(rp)
	_place(rp, 0.505, 0.165, 0.805, 0.895)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rp.add_child(rv)
	rv.add_child(_lbl("PLAYER INVENTORY (SELL)", 20, Color(1, 1, 1)))
	rv.add_child(_lbl("YOUR BACKPACK (SELL)", 17, Color(1, 1, 1)))
	rv.add_child(_lbl("%s buys what this shop deals in" % who.capitalize(), 15, CyberDraw.DIM))
	_right_slots = _lbl("", 15, CyberDraw.DIM)
	rv.add_child(_right_slots)
	_right_scroll = ScrollContainer.new()
	_right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(_right_scroll)
	var rbox := VBoxContainer.new()
	rbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rbox.add_theme_constant_override("separation", 8)
	_right_scroll.add_child(rbox)
	_right_grid = GridContainer.new()
	_right_grid.columns = 2
	_right_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_grid.add_theme_constant_override("h_separation", 8)
	_right_grid.add_theme_constant_override("v_separation", 8)
	rbox.add_child(_right_grid)
	_right_empty = GridContainer.new()
	_right_empty.columns = 4
	_right_empty.add_theme_constant_override("h_separation", 8)
	_right_empty.add_theme_constant_override("v_separation", 8)
	rbox.add_child(_right_empty)
	_right_detail = VBoxContainer.new()
	_right_detail.custom_minimum_size = Vector2(0, 150)
	_right_detail.add_theme_constant_override("separation", 6)
	rv.add_child(_right_detail)
	# message line and key strip
	_msg = _lbl("", 16, CyberDraw.GOLD)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_msg)
	_place(_msg, 0.2, 0.9, 0.8, 0.93)
	var keys := PanelContainer.new()
	keys.add_theme_stylebox_override("panel", _sb(Color(0.02, 0.07, 0.10, 0.92), Color(CyberDraw.ACCENT, 0.5), 1, 6))
	root.add_child(keys)
	_place(keys, 0.27, 0.935, 0.73, 0.985)
	var kl := _lbl("[ESC] Exit Shop  |  [LMB] Select  |  [Shift+LMB] Quick Trade  |  [BUY / SELL button] Trade the amount shown", 15, CyberDraw.TEXT)
	kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	keys.add_child(kl)
	_refresh()

func _set_tab(t: String) -> void:
	_tab = t
	_sel_l = ""
	_qty_l = 1
	_refresh()

func _set_cat(c: String) -> void:
	_cat = c
	_sel_l = ""
	_qty_l = 1
	_refresh()

func _select(side: String, uid: String) -> void:
	if side == "L":
		_sel_l = uid
		_qty_l = 1
	else:
		_sel_r = uid
		_qty_r = 1
	_refresh()

func _tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path) as Texture2D
	if t == null:
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			var img := Image.new()
			if img.load_png_from_buffer(bytes) == OK:
				img.generate_mipmaps()
				t = ImageTexture.create_from_image(img)
	_tex_cache[path] = t
	return t

func _icon_tile(e: Dictionary, px: float) -> Control:
	var tier := str(e.get("tier", "C"))
	var col: Color = _Rarity.TIER[tier][1] if _Rarity.TIER.has(tier) else Color("a6a6a6")
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(px, px)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", _sb(Color(0.02, 0.06, 0.09, 0.95), col, 2, 3))
	var t: Texture2D = _tex(str(e.get("icon", "")))
	if t != null:
		var tr := TextureRect.new()
		tr.texture = t
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(tr)
	else:
		var cr := _Crest.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(cr)
	return pc

func _row_style(btn: Button, selected: bool) -> void:
	var bg := Color(0.05, 0.16, 0.22, 0.96) if selected else Color(0.03, 0.09, 0.13, 0.92)
	var bd := CyberDraw.ACCENT if selected else Color(CyberDraw.ACCENT, 0.28)
	var bw := 2 if selected else 1
	btn.add_theme_stylebox_override("normal", _sb(bg, bd, bw, 4))
	btn.add_theme_stylebox_override("hover", _sb(Color(0.06, 0.2, 0.28, 0.98), CyberDraw.ACCENT, 2, 4))
	btn.add_theme_stylebox_override("pressed", _sb(Color(0.08, 0.22, 0.30, 1.0), CyberDraw.GOLD, 2, 4))
	btn.add_theme_stylebox_override("focus", _sb(bg, bd, bw, 4))

func _row_input(ev: InputEvent, e: Dictionary, side: String, mode: String) -> void:
	if not (ev is InputEventMouseButton) or not ev.pressed:
		return
	var mb := ev as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_LEFT and mb.shift_pressed:
		_act(e, mode, 1)
	elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
		_select(side, str(e["uid"]))

# One wide row (the shop's list): picture, name, small line, price at the right.
func _list_row(e: Dictionary, selected: bool, mode: String, price_text: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 62)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row_style(b, selected)
	b.gui_input.connect(_row_input.bind(e, "L", mode))
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 8
	hb.offset_right = -10
	hb.offset_top = 4
	hb.offset_bottom = -4
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	hb.add_child(_icon_tile(e, 50))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 0)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(tv)
	var nm := _lbl(str(e["name"]), 18, Color(1, 1, 1))
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tv.add_child(nm)
	tv.add_child(_lbl(str(e.get("sub", "")), 14, CyberDraw.DIM))
	var pr := _lbl(price_text, 18, Color(1, 1, 1))
	pr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(pr)
	return b

# One tile of the bag grid: picture, name and what the shop pays.
func _bag_tile(e: Dictionary, selected: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 62)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row_style(b, selected)
	b.gui_input.connect(_row_input.bind(e, "R", "sell"))
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 6
	hb.offset_right = -6
	hb.offset_top = 4
	hb.offset_bottom = -4
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	hb.add_child(_icon_tile(e, 46))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 0)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(tv)
	var nm := _lbl(str(e["name"]) + ((" x%d" % int(e["count"])) if int(e.get("count", 1)) > 1 or str(e["kind"]) == "supply" else ""), 16, Color(1, 1, 1))
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tv.add_child(nm)
	tv.add_child(_lbl("Sell Price: %d GP2" % int(e["price"]), 14, CyberDraw.DIM))
	return b

func _clear(n: Node) -> void:
	for ch in n.get_children():
		n.remove_child(ch)
		ch.queue_free()

func _find(list: Array, uid: String) -> Dictionary:
	for e in list:
		if str(e["uid"]) == uid:
			return e
	return {}

func _max_qty(e: Dictionary, mode: String) -> int:
	if bool(e.get("single", false)):
		return 1
	if mode == "sell":
		return maxi(1, int(e.get("count", 1)))
	return clampi(floori(float(int(main.inventory.get("gp2", 0))) / float(maxi(int(e["price"]), 1))), 1, 99)

func _qty_adj(side: String, delta: int) -> void:
	if side == "L":
		var el: Dictionary = _find(_left_entries, _sel_l)
		if not el.is_empty():
			_qty_l = clampi(_qty_l + delta, 1, _max_qty(el, _tab))
	else:
		var er: Dictionary = _find(_right_entries, _sel_r)
		if not er.is_empty():
			_qty_r = clampi(_qty_r + delta, 1, _max_qty(er, "sell"))
	_refresh()

# The card under each list: the picked item, a quantity picker and the trade button.
func _fill_detail(box: VBoxContainer, e: Dictionary, mode: String, qty: int, side: String) -> void:
	_clear(box)
	var line := HSeparator.new()
	box.add_child(line)
	if e.is_empty():
		var hint := _lbl("Pick an item to see it here.", 16, CyberDraw.DIM)
		box.add_child(hint)
		return
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	box.add_child(top)
	top.add_child(_icon_tile(e, 64))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 2)
	top.add_child(tv)
	tv.add_child(_lbl(str(e["name"]), 20, Color(1, 1, 1)))
	var d := _lbl(str(e.get("desc", "")), 15, CyberDraw.DIM)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(120, 0)
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(d)
	var mx := _max_qty(e, mode)
	var qb := HBoxContainer.new()
	qb.add_theme_constant_override("separation", 6)
	top.add_child(qb)
	qb.alignment = BoxContainer.ALIGNMENT_END
	qb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var minus := Button.new()
	minus.text = "-"
	minus.focus_mode = Control.FOCUS_NONE
	minus.disabled = qty <= 1
	minus.pressed.connect(_qty_adj.bind(side, -1))
	qb.add_child(minus)
	var ql := _lbl(str(qty), 20, Color(1, 1, 1))
	ql.custom_minimum_size = Vector2(26, 0)
	ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qb.add_child(ql)
	var plus := Button.new()
	plus.text = "+"
	plus.focus_mode = Control.FOCUS_NONE
	plus.disabled = qty >= mx
	plus.pressed.connect(_qty_adj.bind(side, 1))
	qb.add_child(plus)
	var total: int = int(e["price"]) * qty
	var act := Button.new()
	act.focus_mode = Control.FOCUS_NONE
	act.add_theme_font_size_override("font_size", 18)
	var verb := "BUY" if mode == "buy" else "SELL"
	act.text = "[LMB] %s ITEM (%d GP2)" % [verb, total] if qty == 1 else "[LMB] %s %d ITEMS (%d GP2)" % [verb, qty, total]
	if mode == "buy" and int(main.inventory.get("gp2", 0)) < total:
		act.disabled = true
		act.text = "NOT ENOUGH GP2 (%d)" % total
	act.pressed.connect(_act.bind(e, mode, qty))
	box.add_child(act)

# ------------------------------------------------------------------ what is for sale, what you can sell
func _prof() -> Dictionary:
	return PROFILES.get(profile, PROFILES["default"])

func _ensure_gear_stock() -> void:
	var sc: Object = _screen()
	if sc != null and bool(_prof()["gear"]):
		if _stock_day != main.day or _stock_level != main.level:
			_stock_day = main.day
			_stock_level = main.level
			_gear_stock = _pick_gear(sc)

func _supply_entry(k: String) -> Dictionary:
	var ip := ICON_DIR + "%s.png" % k
	return {"kind": "supply", "key": k, "name": str(NAMES.get(k, k)), "cat": str(CAT.get(k, "Materials")), "tier": _P.rarity(k),
		"icon": ip if (ResourceLoader.exists(ip) or FileAccess.file_exists(ip)) else "", "desc": str(DESC.get(k, ""))}

func _buy_entries() -> Array:
	var out: Array = []
	for k in (_prof()["stock"] as Array):
		var e := _supply_entry(str(k))
		e["uid"] = "s:" + str(k)
		e["price"] = _P.buy_price(str(k))
		e["sub"] = "Always in stock"
		out.append(e)
	var sc: Object = _screen()
	_ensure_gear_stock()
	if sc != null and bool(_prof()["gear"]):
		for it in _gear_stock:
			var key := str(it["id"])
			var tn := str(_Rarity.TIER.get(_P.rarity(key), ["Common"])[0])
			out.append({"uid": "g:" + key, "kind": "gear", "key": key, "it": it, "name": str(it["name"]), "cat": "Gear", "tier": _P.rarity(key),
				"icon": "res://assets/equipment/icons/%s.png" % key, "single": true, "price": _P.buy_price(key),
				"sub": "%s \u00b7 %s" % [tn, str(it.get("slot", "")).capitalize()], "desc": str(it.get("category", ""))})
	var gu: Object = main._guns
	if gu != null and bool(_prof()["guns"]):
		var guns: Array = []
		for g in gu.GUNS:
			if _tier_ok(_P.rarity(str(g))) and _P.known(str(g)):
				guns.append(str(g))
		guns.sort()
		for i in mini(4, guns.size()):                       # four guns each day from the tiers the player's level allows
			var g: String = guns[(main.day * 4 + i) % guns.size()]
			out.append(_gun_entry(gu, g, "", _P.buy_price(g)))
	return out

func _gun_entry(gu: Object, g: String, slot: String, price: int) -> Dictionary:
	var tn := str(_Rarity.TIER.get(_P.rarity(g), ["Common"])[0])
	var side: bool = bool(gu.GUNS[g]["side"])
	return {"uid": "w:" + g, "kind": "gun", "key": g, "slot": slot, "name": str(gu.GUNS[g]["name"]), "cat": "Gear", "tier": _P.rarity(g),
		"icon": "res://assets/weapon_icons/%s.png" % g, "single": true, "price": price,
		"sub": "%s \u00b7 %s" % [tn, "Side arm" if side else "Long gun"], "desc": "%s. You can carry one side arm and one long gun." % ("A side arm" if side else "A long gun")}

func _sell_entries() -> Array:
	var out: Array = []
	for k in SELLABLE:
		var have := int(main.inventory.get(k, 0))
		if have <= 0:
			continue
		var e := _supply_entry(str(k))
		e["uid"] = "s:" + str(k)
		e["price"] = _P.sell_price(str(k))
		e["count"] = have
		e["sub"] = "You have %d" % have
		out.append(e)
	var sc: Object = _screen()
	if sc != null and str(_prof()["buys"]) == "all":
		var idx := 0
		for it in (sc.stored as Array):
			var key := str(it.get("id", ""))
			idx += 1
			if not _P.known(key):
				continue
			var tn := str(_Rarity.TIER.get(_P.rarity(key), ["Common"])[0])
			out.append({"uid": "g:%s:%d" % [key, idx], "kind": "gear", "key": key, "it": it, "name": str(it["name"]), "cat": "Gear", "tier": _P.rarity(key),
				"icon": "res://assets/equipment/icons/%s.png" % key, "single": true, "price": _P.sell_price(key), "count": 1,
				"sub": "%s \u00b7 %s" % [tn, str(it.get("slot", "")).capitalize()], "desc": str(it.get("category", ""))})
	var gu: Object = main._guns
	if gu != null and str(_prof()["buys"]) in ["all", "guns"]:
		for slot in ["side", "long"]:
			var g := str(gu.carried[slot])
			if g != "" and _P.known(g):
				var e2 := _gun_entry(gu, g, str(slot), _P.sell_price(g))
				e2["uid"] = "w:%s:%s" % [g, str(slot)]
				e2["count"] = 1
				out.append(e2)
	return out

func _refresh() -> void:
	_gp_label.text = "YOUR WALLET: %d GP2" % int(main.inventory.get("gp2", 0))
	var ls := _left_scroll.scroll_vertical
	var rs := _right_scroll.scroll_vertical
	_clear(_left_list)
	_clear(_right_grid)
	_clear(_right_empty)
	var buy_all := _buy_entries()
	var sell_all := _sell_entries()
	_right_entries = sell_all
	var base: Array = buy_all if _tab == "buy" else sell_all
	_left_entries = []
	for e in base:
		if _cat == "All" or str(e["cat"]) == _cat:
			_left_entries.append(e)
	_left_head.text = ("%s'S WARES" % who_name.to_upper()) if _tab == "buy" else ("WHAT %s WILL BUY FROM YOU" % who_name.to_upper())
	for e in _left_entries:
		var pt := "%d GP2" % int(e["price"])
		_left_list.add_child(_list_row(e, str(e["uid"]) == _sel_l, _tab, pt))
	if _left_entries.is_empty():
		_left_list.add_child(_lbl("Nothing here." if _tab == "buy" else "Nothing to sell here.", 16, CyberDraw.DIM))
	for e in sell_all:
		_right_grid.add_child(_bag_tile(e, str(e["uid"]) == _sel_r))
	if sell_all.is_empty():
		_right_grid.add_child(_lbl("Nothing to sell.", 16, CyberDraw.DIM))
	var sc: Object = _screen()
	if sc != null:
		var cap: int = int(sc.inventory_slots())
		var used: int = int((sc.stored as Array).size())
		_right_slots.text = "BAG INVENTORY \u2014 %d / %d GEAR SLOTS USED" % [used, cap]
		for i in maxi(0, cap - used):
			var cell := Panel.new()
			cell.custom_minimum_size = Vector2(56, 56)
			cell.add_theme_stylebox_override("panel", _sb(Color(0.03, 0.09, 0.13, 0.7), Color(CyberDraw.ACCENT, 0.2), 1))
			_right_empty.add_child(cell)
	else:
		_right_slots.text = "BAG INVENTORY"
	if _find(_left_entries, _sel_l).is_empty() and not _left_entries.is_empty():
		_sel_l = str(_left_entries[0]["uid"])
	if _find(sell_all, _sel_r).is_empty() and not sell_all.is_empty():
		_sel_r = str(sell_all[0]["uid"])
	var el: Dictionary = _find(_left_entries, _sel_l)
	var er: Dictionary = _find(sell_all, _sel_r)
	if el.is_empty():
		_sel_l = ""
	if er.is_empty():
		_sel_r = ""
	_qty_l = clampi(_qty_l, 1, _max_qty(el, _tab)) if not el.is_empty() else 1
	_qty_r = clampi(_qty_r, 1, _max_qty(er, "sell")) if not er.is_empty() else 1
	_fill_detail(_left_detail, el, _tab, _qty_l, "L")
	_fill_detail(_right_detail, er, "sell", _qty_r, "R")
	for t in _tab_btns:
		var on: bool = str(t) == _tab
		var tb: Button = _tab_btns[t]
		var st := _sb(Color(0.05, 0.16, 0.22, 0.96) if on else Color(0.03, 0.09, 0.13, 0.9), CyberDraw.ACCENT if on else Color(CyberDraw.ACCENT, 0.3), 2 if on else 1, 6)
		tb.add_theme_stylebox_override("normal", st)
		tb.add_theme_stylebox_override("hover", _sb(Color(0.06, 0.2, 0.28, 0.98), CyberDraw.ACCENT, 2, 6))
		tb.add_theme_stylebox_override("pressed", st)
		tb.add_theme_stylebox_override("focus", st)
		tb.add_theme_color_override("font_color", CyberDraw.ACCENT if on else CyberDraw.TEXT)
	for c in _chip_btns:
		var on2: bool = str(c) == _cat
		var cb: Button = _chip_btns[c]
		var st2 := _sb(Color(0.08, 0.22, 0.30, 0.98) if on2 else Color(0.03, 0.09, 0.13, 0.9), CyberDraw.ACCENT if on2 else Color(CyberDraw.ACCENT, 0.3), 2 if on2 else 1, 4)
		cb.add_theme_stylebox_override("normal", st2)
		cb.add_theme_stylebox_override("hover", _sb(Color(0.06, 0.2, 0.28, 0.98), CyberDraw.ACCENT, 2, 4))
		cb.add_theme_stylebox_override("pressed", st2)
		cb.add_theme_stylebox_override("focus", st2)
	_left_scroll.set_deferred("scroll_vertical", ls)
	_right_scroll.set_deferred("scroll_vertical", rs)

# ------------------------------------------------------------------ trading
func _act(e: Dictionary, mode: String, n: int) -> void:
	var done := 0
	var gp0 := int(main.inventory.get("gp2", 0))
	for i in n:
		if not _one(e, mode):
			break
		done += 1
	if done > 1 and str(e["kind"]) == "supply":
		var gp1 := int(main.inventory.get("gp2", 0))
		_msg.text = "%s %d x %s for %d GP2." % ["Bought" if mode == "buy" else "Sold", done, str(e["name"]).to_lower(), absi(gp1 - gp0)]
	_refresh()

func _one(e: Dictionary, mode: String) -> bool:
	match str(e["kind"]):
		"supply":
			return _buy(str(e["key"])) if mode == "buy" else _sell(str(e["key"]))
		"gear":
			return _buy_gear(e["it"]) if mode == "buy" else _sell_gear(e["it"])
		"gun":
			return _buy_gun(str(e["key"])) if mode == "buy" else _sell_gun(str(e["slot"]))
	return false

func _buy(k: String) -> bool:
	var price: int = _P.buy_price(k)
	if int(main.inventory.get("gp2", 0)) < price:
		_msg.text = "Not enough GP2."
		return false
	main.inventory["gp2"] -= price
	main.inventory[k] = int(main.inventory.get(k, 0)) + 1
	_msg.text = "Bought one %s for %d GP2." % [NAMES.get(k, k).to_lower(), price]
	main._sync_flags()
	main._refresh_slots()
	return true

func _sell(k: String) -> bool:
	if int(main.inventory.get(k, 0)) <= 0:
		return false
	var price: int = _P.sell_price(k)
	main.inventory[k] -= 1
	main.inventory["gp2"] = int(main.inventory.get("gp2", 0)) + price
	_msg.text = "Sold one %s for %d GP2." % [NAMES.get(k, k).to_lower(), price]
	main._sync_flags()
	main._refresh_slots()
	return true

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

func _buy_gear(it: Dictionary) -> bool:
	var sc: Object = _screen()
	var key := str(it["id"])
	var price: int = _P.buy_price(key)
	if int(main.inventory.get("gp2", 0)) < price:
		_msg.text = "Not enough GP2."
		return false
	if sc.stored.size() >= sc.inventory_slots():
		_msg.text = "No free inventory slots."
		return false
	main.inventory["gp2"] -= price
	var mine: Dictionary = it.duplicate(true)
	sc.store(mine)
	_msg.text = "Bought %s for %d GP2. It is in your bag." % [it["name"], price]
	return true

func _sell_gear(it: Dictionary) -> bool:
	var sc: Object = _screen()
	var price: int = _P.sell_price(str(it["id"]))
	sc.take_out(it)
	main.inventory["gp2"] = int(main.inventory.get("gp2", 0)) + price
	_msg.text = "Sold %s for %d GP2." % [it["name"], price]
	return true

func _buy_gun(g: String) -> bool:
	var gu: Object = main._guns
	var slot := "side" if gu.GUNS[g]["side"] else "long"
	var price: int = _P.buy_price(g)
	if int(main.inventory.get("gp2", 0)) < price:
		_msg.text = "Not enough GP2."
		return false
	if str(gu.carried[slot]) != "":
		_msg.text = "You already carry a %s gun. Sell it first." % ("side" if slot == "side" else "long")
		return false
	main.inventory["gp2"] -= price
	gu.take(g)
	_msg.text = "Bought the %s for %d GP2." % [gu.GUNS[g]["name"], price]
	return true

func _sell_gun(slot: String) -> bool:
	var gu: Object = main._guns
	var g := str(gu.carried[slot])
	if g == "":
		return false
	var price: int = _P.sell_price(g)
	if gu.cur == g:
		gu.put_away()
	gu.carried[slot] = ""
	main.inventory["gp2"] = int(main.inventory.get("gp2", 0)) + price
	_msg.text = "Sold the %s for %d GP2." % [gu.GUNS[g]["name"], price]
	return true
