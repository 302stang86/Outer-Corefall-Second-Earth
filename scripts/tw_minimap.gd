extends CanvasLayer
# Mini map (M key) for whichever crater the player is in. Click inside the crater to mark a destination: it shows on the compass as a green diamond.
# One mark per crater; right click or the Clear button removes it. Leaving the crater resets it (tw_ship._enter calls main.clear_dest_mark).
# Esc or M closes. Feet everywhere; the map is centred on the crater centre, north is up.

const FT := 0.3048
const GREEN := Color(0.3, 1.0, 0.45)
const _Pit = preload("res://scripts/tw_orrery_pit.gd")
const _Dat = preload("res://scripts/tw_orrery_arch_data.gd")
const _Ext = preload("res://scripts/tw_orrery_arch_data_extra.gd")

var main: Node
var player: Player
var _view: Control
var _info: Label

class MapView extends Control:
	signal marked(ft: Vector2)
	signal cleared
	var rim := 1722.5
	var floor_r := 1400.0
	var oxy := 1500.0
	var title := ""
	var player_ft := Vector2.ZERO
	var yaw := 0.0
	var mark_on := false
	var mark_ft := Vector2.ZERO
	var rects: Array = []      # [centre ft, size ft, colour]
	var lines: Array = []      # [PackedVector2Array ft, width ft, colour]
	var spots: Array = []      # [label, ft]
	var hover := Vector2.ZERO
	var hover_ok := false

	func _scale() -> float:
		return minf(size.x, size.y) * 0.5 / (rim + 80.0)

	func _to_px(ft: Vector2) -> Vector2:
		return size * 0.5 + ft * _scale()

	func _to_ft(px: Vector2) -> Vector2:
		return (px - size * 0.5) / _scale()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			hover = _to_ft(e.position)
			hover_ok = hover.length() <= rim - 4.0
			queue_redraw()
		elif e is InputEventMouseButton and e.pressed:
			var f := _to_ft(e.position)
			if e.button_index == MOUSE_BUTTON_LEFT and f.length() <= rim - 4.0:
				marked.emit(f)
			elif e.button_index == MOUSE_BUTTON_RIGHT:
				cleared.emit()

	func _draw() -> void:
		var sc := _scale()
		var c := size * 0.5
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.04, 0.07, 0.96))
		draw_circle(c, rim * sc, Color(0.12, 0.10, 0.08))
		draw_circle(c, floor_r * sc, Color(0.20, 0.16, 0.12))
		draw_arc(c, oxy * sc, 0.0, TAU, 96, Color(0.9, 0.6, 0.2, 0.55), 1.5, true)
		draw_arc(c, rim * sc, 0.0, TAU, 96, CyberDraw.ACCENT, 2.5, true)
		for ln in lines:
			var pts: PackedVector2Array = ln[0]
			var px := PackedVector2Array()
			for p in pts:
				px.append(_to_px(p))
			if px.size() >= 2:
				draw_polyline(px, ln[2], maxf(float(ln[1]) * sc, 1.5), true)
		for r in rects:
			var rc: Vector2 = r[0]
			var rs: Vector2 = r[1]
			draw_rect(Rect2(_to_px(rc - rs * 0.5), rs * sc), r[2])
		var font := get_theme_default_font()
		for s in spots:
			var p := _to_px(s[1])
			draw_circle(p, 3.5, CyberDraw.TEXT)
			draw_string(font, p + Vector2(6, -5), str(s[0]), HORIZONTAL_ALIGNMENT_LEFT, 220, 13, CyberDraw.TEXT)
		draw_string(font, Vector2(12, 24), title, HORIZONTAL_ALIGNMENT_LEFT, 400, 20, CyberDraw.ACCENT)
		draw_string(font, Vector2(size.x - 40, 24), "N", HORIZONTAL_ALIGNMENT_CENTER, 30, 20, CyberDraw.TEXT)
		if mark_on:
			var m := _to_px(mark_ft)
			var s := 10.0
			var pts := PackedVector2Array([m + Vector2(0, -s), m + Vector2(s, 0), m + Vector2(0, s), m + Vector2(-s, 0)])
			draw_colored_polygon(pts, Color(GREEN, 0.4))
			var line := pts.duplicate()
			line.append(pts[0])
			draw_polyline(line, GREEN, 2.5, true)
		elif hover_ok:
			var h := _to_px(hover)
			draw_arc(h, 7.0, 0.0, TAU, 20, Color(GREEN, 0.6), 1.5, true)
		# player arrow (yaw 0 faces north, positive turns left)
		var pp := _to_px(player_ft)
		var fwd := Vector2(-sin(yaw), -cos(yaw))
		var side := Vector2(-fwd.y, fwd.x)
		draw_colored_polygon(PackedVector2Array([pp + fwd * 12.0, pp - fwd * 8.0 + side * 7.0, pp - fwd * 4.0, pp - fwd * 8.0 - side * 7.0]), Color(1.0, 0.9, 0.3))

static func open(m: Node, p: Player) -> void:
	var v = load("res://scripts/tw_minimap.gd").new()
	v.main = m
	v.player = p
	m.add_child(v)
	m.minimap = v
	v._build()

func _build() -> void:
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
	var panel := CyberPanel.new(14)
	root.add_child(panel)
	UITheme.anchor(panel, Control.PRESET_CENTER, -380, -340, 380, 340)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	_view = MapView.new()
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(_view)
	_info = Label.new()
	_info.text = "Click the map to mark a destination. Right click clears it."
	v.add_child(_info)
	var row := HBoxContainer.new()
	v.add_child(row)
	var clr := Button.new()
	clr.text = "Clear mark"
	clr.focus_mode = Control.FOCUS_NONE
	clr.pressed.connect(_clear)
	row.add_child(clr)
	var close := Button.new()
	close.text = "Close (M)"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(close_map)
	row.add_child(close)
	_fill()
	_view.marked.connect(_on_marked)
	_view.cleared.connect(_clear)

func _origin_ft() -> Vector2:
	return Vector2(player.origin_m.x, player.origin_m.z) / FT

func _fill() -> void:
	var mv: MapView = _view
	mv.rim = player.wall_r_ft
	mv.floor_r = player.floor_r_ft
	mv.oxy = player.oxy_r_ft
	var orrery := player.origin_m.x > 1000.0
	mv.title = "Orrery Pit" if orrery else "Vespera Basin"
	mv.mark_on = main.dest_on
	mv.mark_ft = main.dest_ft
	if orrery:
		for r in _Pit.ROADS:
			var pts := PackedVector2Array()
			for p in r[1]:
				pts.append(p)
			var kind := String(r[2])
			mv.lines.append([pts, float(r[0]) * 1.4, Color(0.5, 0.5, 0.55) if kind == "street" else Color(0.42, 0.36, 0.28)])
		for k in _Pit.ARCH_POS:
			var ap: Vector2 = _Pit.ARCH_POS[k]
			var b: Dictionary = _Dat.BLD[k] if _Dat.BLD.has(k) else _Ext.BLD[k]
			var sz := Vector2(float(b["w"]), float(b["d"]))
			mv.rects.append([ap + sz * 0.5, sz * 1.5, Color(0.65, 0.5, 0.35)])
		for h in _Pit.HOUSES:
			var hs := Vector2(float(h[2]), float(h[3]))
			mv.rects.append([Vector2(float(h[0]), float(h[1])) + hs * 0.5, hs * 1.5, Color(0.5, 0.4, 0.3)])
		mv.spots = main.map_spots()
		var cp := PackedVector2Array()
		for i in 49:
			var t := TAU * float(i) / 48.0
			cp.append(Vector2(_Pit.CITY_C.x - _Pit.CX, _Pit.CITY_C.y - _Pit.CY) * _Pit.S + Vector2(cos(t) * _Pit.CITY_A, sin(t) * _Pit.CITY_B) * _Pit.S)
		mv.lines.append([cp, 8.0, Color(0.75, 0.75, 0.8)])
	else:
		mv.spots = main.map_spots()
		var road := PackedVector2Array()
		for p in WorldData.MAIN_ROAD_FT:
			road.append(p)
		mv.lines.append([road, 24.0, Color(0.42, 0.36, 0.28)])
		var road2 := PackedVector2Array()
		for p in WorldData.SURVIVOR_ROAD_FT:
			road2.append(p)
		mv.lines.append([road2, 20.0, Color(0.42, 0.36, 0.28)])
	mv.queue_redraw()

func _process(_d: float) -> void:
	if player == null or _view == null:
		return
	var mv: MapView = _view
	mv.player_ft = Vector2(player.global_position.x - player.origin_m.x, player.global_position.z - player.origin_m.z) / FT
	mv.yaw = player.yaw
	mv.queue_redraw()

func _on_marked(ft: Vector2) -> void:
	main.set_dest_mark(ft)
	var mv: MapView = _view
	mv.mark_on = true
	mv.mark_ft = ft
	var d := (ft - mv.player_ft).length()
	_info.text = "Destination marked, %d ft away. Follow the green diamond on the compass." % int(d)

func _clear() -> void:
	main.clear_dest_mark()
	var mv: MapView = _view
	mv.mark_on = false
	_info.text = "Mark cleared."

func close_map() -> void:
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main.minimap = null
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_M):
		close_map()
		get_viewport().set_input_as_handled()
