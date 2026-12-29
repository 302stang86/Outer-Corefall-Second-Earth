extends CanvasLayer
# Crater transfer ship: the world map. The player picks a destination crater, then Fly or Cancel.
# Test World only for now. A destination marked "built": false has no crater yet; in the Test World it lands at a stand-in spot
# in the current crater so the whole trip can be tried. Emits done(id) with the chosen crater, or "" when cancelled.

signal done(id: String)

var _dests: Array = []
var _cur := ""
var _sel := ""
var _view: Control
var _name: Label
var _detail: Label
var _fly: Button
var _chk: CheckBox
var _closed := false

class MapView extends Control:
	signal picked(id: String)
	var dests: Array = []
	var cur := ""
	var sel := ""
	var hover := ""
	var _stars: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		var rng := RandomNumberGenerator.new()
		rng.seed = 2231
		for i in 90:
			_stars.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.6, 2.0), rng.randf_range(0.15, 0.55)])

	func _pt(d: Dictionary) -> Vector2:
		var m: Vector2 = d["map"]
		return Vector2(28.0 + m.x * (size.x - 56.0), 28.0 + m.y * (size.y - 56.0))

	func _hit(p: Vector2) -> String:
		for d in dests:
			if _pt(d).distance_to(p) < 34.0:
				return str(d["id"])
		return ""

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			var h := _hit(e.position)
			if h != hover:
				hover = h
				queue_redraw()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var h := _hit(e.position)
			if h != "":
				picked.emit(h)

	func _draw() -> void:
		CyberDraw.frame(self, Rect2(Vector2.ZERO, size), CyberDraw.ACCENT, 16.0, Color(0.01, 0.04, 0.07, 0.96), 1.0, true)
		for s in _stars:
			var sp: Vector2 = s[0]
			draw_circle(Vector2(18.0 + sp.x * (size.x - 36.0), 18.0 + sp.y * (size.y - 36.0)), s[1], Color(0.6, 0.9, 1.0, s[2]))
		# faint grid
		for i in range(1, 8):
			var x := size.x * float(i) / 8.0
			draw_line(Vector2(x, 20), Vector2(x, size.y - 20), Color(CyberDraw.ACCENT, 0.06), 1.0)
		for j in range(1, 5):
			var y := size.y * float(j) / 5.0
			draw_line(Vector2(20, y), Vector2(size.x - 20, y), Color(CyberDraw.ACCENT, 0.06), 1.0)
		# route from the current crater to the chosen one
		var cp := Vector2.ZERO
		var have_cur := false
		for d in dests:
			if str(d["id"]) == cur:
				cp = _pt(d)
				have_cur = true
		if have_cur and sel != "" and sel != cur:
			for d in dests:
				if str(d["id"]) == sel:
					var sp2 := _pt(d)
					var n := 26
					for k in n:
						if k % 2 == 0:
							draw_line(cp.lerp(sp2, float(k) / n), cp.lerp(sp2, float(k + 1) / n), Color(CyberDraw.GOLD, 0.8), 2.0)
		var font := get_theme_default_font()
		for d in dests:
			var p := _pt(d)
			var id := str(d["id"])
			var is_cur := id == cur
			var is_sel := id == sel
			var col := CyberDraw.ACCENT if bool(d.get("built", false)) else CyberDraw.SIDE_BLUE
			if not bool(d.get("built", false)) and not bool(d.get("standin", false)):
				col = CyberDraw.DIM
			if is_sel:
				col = CyberDraw.GOLD
			var r := 20.0 if is_cur else 16.0
			draw_circle(p, r + 10.0, Color(col, 0.10 + (0.12 if id == hover else 0.0)))
			draw_arc(p, r, 0.0, TAU, 48, col, 2.5)
			draw_arc(p, r * 0.55, 0.0, TAU, 32, Color(col, 0.7), 1.5)
			draw_circle(p, 4.0, col)
			if is_cur:
				draw_arc(p, r + 8.0, -0.6, 0.6, 12, CyberDraw.ACCENT, 2.0)
				draw_arc(p, r + 8.0, PI - 0.6, PI + 0.6, 12, CyberDraw.ACCENT, 2.0)
			var label := str(d["name"]).to_upper()
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			draw_string(font, p + Vector2(-w * 0.5, r + 30.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CyberDraw.TEXT if not is_sel else CyberDraw.GOLD)
			var sub := "YOU ARE HERE" if is_cur else str(d.get("act", ""))
			var w2 := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string(font, p + Vector2(-w2 * 0.5, r + 50.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CyberDraw.DIM)

func open(cur: String, dests: Array, test_mode: bool) -> void:
	layer = 8
	_cur = cur
	_dests = dests
	var root := Control.new()
	root.theme = UITheme.make()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.04, 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var title := Label.new()
	title.text = "CRATER TRANSFER  |  SELECT A DESTINATION"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", CyberDraw.ACCENT)
	UITheme.anchor(title, Control.PRESET_TOP_LEFT, 70, 36, 1000, 80)
	root.add_child(title)
	_view = MapView.new()
	_view.dests = dests
	_view.cur = cur
	UITheme.anchor(_view, Control.PRESET_FULL_RECT, 70, 96, -390, -80)
	_view.picked.connect(_pick)
	root.add_child(_view)
	var side := CyberPanel.new(18)
	UITheme.anchor(side, Control.PRESET_RIGHT_WIDE, -360, 96, -70, -80)
	root.add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	side.add_child(col)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 26)
	_name.add_theme_color_override("font_color", CyberDraw.GOLD)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_name)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_theme_color_override("font_color", CyberDraw.DIM)
	col.add_child(_detail)
	if test_mode:
		_chk = CheckBox.new()
		_chk.text = "Test: markings removed\n(shows the modified ship)"
		_chk.button_pressed = bool(GameState.get_flag("patrol_markings_removed"))
		_chk.toggled.connect(func(v: bool) -> void: GameState.set_flag("patrol_markings_removed", v))
		col.add_child(_chk)
	_fly = Button.new()
	_fly.text = "FLY"
	_fly.custom_minimum_size = Vector2(0, 54)
	_fly.pressed.connect(_do_fly)
	col.add_child(_fly)
	var cancel := Button.new()
	cancel.text = "CANCEL"
	cancel.custom_minimum_size = Vector2(0, 46)
	cancel.pressed.connect(_do_cancel)
	col.add_child(cancel)
	var hint := Label.new()
	hint.text = "Click a crater, then FLY.  Enter flies, Esc cancels."
	hint.add_theme_font_size_override("font_size", 15)
	hint.modulate = Color(1, 1, 1, 0.55)
	UITheme.anchor(hint, Control.PRESET_BOTTOM_LEFT, 70, -60, 900, -30)
	root.add_child(hint)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pick("")

func _find(id: String) -> Dictionary:
	for d in _dests:
		if str(d["id"]) == id:
			return d
	return {}

func _pick(id: String) -> void:
	_sel = id
	_view.sel = id
	_view.queue_redraw()
	if id == "":
		_name.text = "No destination"
		_detail.text = "Pick a crater on the map."
		_fly.disabled = true
		return
	var d := _find(id)
	_name.text = str(d["name"])
	var t := str(d.get("act", "")) + "\n\n"
	if id == _cur:
		t += "You are already here."
		_fly.disabled = true
	elif bool(d.get("built", false)):
		t += "Ready. The Patrol can make this flight."
		_fly.disabled = false
	elif bool(d.get("standin", false)):
		t += "This crater is not built yet. In the Test World the flight lands at a stand-in spot in this crater so the trip, the arrival scene and the ship can be tried."
		_fly.disabled = false
	else:
		t += "No map data yet."
		_fly.disabled = true
	_detail.text = t

func _do_fly() -> void:
	if _closed or _sel == "" or _fly.disabled:
		return
	_closed = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	done.emit(_sel)

func _do_cancel() -> void:
	if _closed:
		return
	_closed = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	done.emit("")

func _input(e: InputEvent) -> void:
	if _closed:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_do_cancel()
		elif e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_do_fly()
