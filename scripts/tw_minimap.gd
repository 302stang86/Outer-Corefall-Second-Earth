extends CanvasLayer
# Mini map (M key) for whichever crater the player is in. Click inside the crater to mark a destination: it shows on the compass as a green diamond.
# One mark per crater; right click or the Clear button removes it. Leaving the crater resets it (tw_ship._enter calls main.clear_dest_mark).
# Esc or M closes. Feet everywhere; the map is centred on the crater centre, north is up.

const FT := 0.3048
const GREEN := Color(0.3, 1.0, 0.45)
const _Pit = preload("res://scripts/tw_orrery_pit.gd")
const _Dat = preload("res://scripts/tw_orrery_arch_data.gd")
const _Ext = preload("res://scripts/tw_orrery_arch_data_extra.gd")
const _Interior = preload("res://scripts/tw_orrery_interior.gd")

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
	var fog: Node = null            # fog of war (scripts/map_fog.gd)
	var fog_tex: Texture2D = null
	var zoom := 1.0                 # 1 = the whole crater; the mouse wheel zooms about the cursor (up to 8x)
	var view_c := Vector2.ZERO      # crater point (ft) at the middle of the view
	var _mouse_px := Vector2(-999, -999)
	var _panning := false

	func _scale() -> float:
		return minf(size.x, size.y) * 0.5 / (rim + 80.0) * zoom

	func _to_px(ft: Vector2) -> Vector2:
		return size * 0.5 + (ft - view_c) * _scale()

	func _to_ft(px: Vector2) -> Vector2:
		return (px - size * 0.5) / _scale() + view_c

	func reset_view() -> void:
		zoom = 1.0
		view_c = Vector2.ZERO
		queue_redraw()

	func _zoom_at(px: Vector2, f: float) -> void:
		var before := _to_ft(px)
		zoom = clampf(zoom * f, 1.0, 8.0)
		view_c += before - _to_ft(px)
		if zoom <= 1.001:
			view_c = Vector2.ZERO
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			_mouse_px = e.position
			if _panning:
				view_c -= e.relative / _scale()
			hover = _to_ft(e.position)
			hover_ok = hover.length() <= rim - 4.0
			queue_redraw()
		elif e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_MIDDLE:
				_panning = e.pressed
			elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
				_zoom_at(e.position, 1.25)
			elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_at(e.position, 0.8)
			elif e.pressed:
				var f := _to_ft(e.position)
				if e.button_index == MOUSE_BUTTON_LEFT and f.length() <= rim - 4.0:
					marked.emit(f)
				elif e.button_index == MOUSE_BUTTON_RIGHT:
					cleared.emit()

	func _draw() -> void:
		var sc := _scale()
		var c := size * 0.5
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.04, 0.07, 0.96))
		var cc := _to_px(Vector2.ZERO)
		draw_circle(cc, rim * sc, Color(0.12, 0.10, 0.08))
		draw_circle(cc, floor_r * sc, Color(0.20, 0.16, 0.12))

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
		if fog_tex != null:                                   # fog: unseen ground (and anything on it) stays dark
			var ext := rim + 80.0
			draw_texture_rect(fog_tex, Rect2(_to_px(Vector2(-ext, -ext)), Vector2(2.0 * ext, 2.0 * ext) * sc), false)
		draw_arc(cc, oxy * sc, 0.0, TAU, 128, Color(0.9, 0.6, 0.2, 0.55), 1.5, true)      # the oxygen line and crater wall are always visible
		draw_arc(cc, rim * sc, 0.0, TAU, 128, CyberDraw.ACCENT, 2.5, true)
		var font := get_theme_default_font()
		var near_i := -1
		var near_d := 14.0
		for i in spots.size():
			if fog != null and not bool(fog.call("spot_known", str(spots[i][0]), spots[i][1])):
				continue
			var p := _to_px(spots[i][1])
			draw_circle(p, 4.0, CyberDraw.TEXT)
			var dd := p.distance_to(_mouse_px)
			if dd < near_d:
				near_d = dd
				near_i = i
		if near_i >= 0:                                    # a name shows only while the mouse is over its marker
			var hp := _to_px(spots[near_i][1])
			var nm := str(spots[near_i][0])
			var tw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var bx := Rect2(hp + Vector2(10, -26), Vector2(tw + 12, 22))
			draw_rect(bx, Color(0.02, 0.06, 0.1, 0.95))
			draw_rect(bx, CyberDraw.ACCENT, false, 1.0)
			draw_string(font, bx.position + Vector2(6, 16), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CyberDraw.TEXT)
			draw_arc(hp, 8.0, 0.0, TAU, 20, CyberDraw.ACCENT, 1.5, true)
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
	if bool(m.get("underground")) and m.get("_ship") != null and m._ship.get("_pit") != null and m._ship._pit.get("mine") != null:
		load("res://scripts/tw_mine_map.gd").open(m, p, m._ship._pit.mine)
		return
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
	_info.text = "Click to mark a destination, right click clears. Wheel zooms, middle button drags. Hover a dot for its name."
	v.add_child(_info)
	var row := HBoxContainer.new()
	v.add_child(row)
	var clr := Button.new()
	clr.text = "Clear mark"
	clr.focus_mode = Control.FOCUS_NONE
	clr.pressed.connect(_clear)
	row.add_child(clr)
	var rst := Button.new()
	rst.text = "Reset view"
	rst.focus_mode = Control.FOCUS_NONE
	rst.pressed.connect(func(): (_view as MapView).reset_view())
	row.add_child(rst)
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
	mv.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mv.fog = main.map_fog
	mv.fog_tex = main.map_fog.fog_texture()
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
			if kind == "walk":
				continue                                            # streets and alleys only
			mv.lines.append([pts, float(r[0]) * 1.4, Color(0.5, 0.5, 0.55) if kind == "street" else Color(0.4, 0.4, 0.45)])
		var staffed: Array = _Interior.ENTER.keys() + ["07", "08", "09"]      # shops and offices, plus the refinery, clinic and Verdant office
		for k in staffed:
			var ap: Vector2 = _Pit.ARCH_POS[k]
			var b: Dictionary = _Dat.BLD[k] if _Dat.BLD.has(k) else _Ext.BLD[k]
			var sz := Vector2(float(b["w"]), float(b["d"]))
			mv.rects.append([ap + sz * 0.5, sz * 1.5, Color(0.85, 0.63, 0.35)])
		mv.spots = main.map_spots()
		var cp := PackedVector2Array()
		for i in 49:
			var t := TAU * float(i) / 48.0
			cp.append(Vector2(_Pit.CITY_C.x - _Pit.CX, _Pit.CITY_C.y - _Pit.CY) * _Pit.S + Vector2(cos(t) * _Pit.CITY_A, sin(t) * _Pit.CITY_B) * _Pit.S)
		mv.lines.append([cp, 8.0, Color(0.75, 0.75, 0.8)])
	else:
		mv.spots = main.map_spots()
		for sp in mv.spots:                                         # buildings with a person inside: Shela's house and Hollis's shop
			var nm := String(sp[0])
			if nm == "Shela's house" or nm == "Hollis's repair shop":
				mv.rects.append([sp[1], Vector2(60.0, 48.0), Color(0.85, 0.63, 0.35)])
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
	mv.fog_tex = main.map_fog.fog_texture()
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
