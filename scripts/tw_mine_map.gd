extends CanvasLayer
# Mine mini map (M key while underground). The whole mine at once, with wheel zoom (middle button drags): streets (tunnels), the crater-style
# wall, rails, the prep room, the shack, the water cavern, and buildings, veins and items once their ground has been seen (fog of war).
# Names show only while the mouse is over a dot. Esc or M closes.

const GREEN := Color(0.3, 1.0, 0.45)

var main: Node
var player: Player
var mine: Node3D
var _view: Control
var _base: ImageTexture

class View extends Control:
	var mine: Node3D
	var player: Player
	var base: Texture2D
	var fog_tex: Texture2D
	var zoom := 1.0
	var view_c := Vector2(738.5, 409.0)          # map pixel at the middle of the view
	var _mouse := Vector2(-999, -999)
	var _pan := false

	func _sc() -> float:
		return minf(size.x / 1477.0, size.y / 818.0) * zoom

	func _to_px(mp: Vector2) -> Vector2:
		return size * 0.5 + (mp - view_c) * _sc()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			_mouse = e.position
			if _pan:
				view_c -= e.relative / _sc()
			queue_redraw()
		elif e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_MIDDLE:
				_pan = e.pressed
			elif e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN):
				var before: Vector2 = view_c + (e.position - size * 0.5) / _sc()
				zoom = clampf(zoom * (1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 1.0, 6.0)
				view_c = before - (e.position - size * 0.5) / _sc()
				if zoom <= 1.001:
					view_c = Vector2(738.5, 409.0)
				queue_redraw()

	func _draw() -> void:
		var sc := _sc()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.04, 0.07, 0.96))
		var tl := _to_px(Vector2.ZERO)
		var sz := Vector2(1477.0, 818.0) * sc
		draw_texture_rect(base, Rect2(tl, sz), false)
		# rails
		for path in mine._D.RAILS:
			var pts := PackedVector2Array()
			for i in range(0, path.size() - 1, 2):
				pts.append(_to_px(Vector2(path[i], path[i + 1])))
			if pts.size() >= 2:
				draw_polyline(pts, Color(0.35, 0.55, 0.4, 0.8), 2.0, true)
		# rooms
		var er: Rect2 = mine._D.ELEVATOR_RECT
		draw_rect(Rect2(_to_px(er.position), er.size * sc), Color(0.85, 0.63, 0.35, 0.35))
		var sr: Rect2 = mine._D.SHACK_RECT
		draw_rect(Rect2(_to_px(sr.position), sr.size * sc), Color(0.85, 0.63, 0.35, 0.35))
		draw_texture_rect(fog_tex, Rect2(tl, sz), false)               # unseen ground stays dark
		var font := get_theme_default_font()
		var near := -1
		var near_d := 14.0
		var spots: Array = mine.map_spots()
		for i in spots.size():
			var mp: Vector2 = spots[i][1]
			if not mine.seen(mp):
				continue
			var p := _to_px(mp)
			var vein := String(spots[i][0]).begins_with("E2-Bio")
			draw_circle(p, 4.5, Color(0.8, 0.92, 0.18) if vein else (Color(1.0, 0.7, 0.25) if String(spots[i][0]) == "Parts crate" else CyberDraw.TEXT))
			var dd := p.distance_to(_mouse)
			if dd < near_d:
				near_d = dd
				near = i
		if near >= 0:
			var hp := _to_px(spots[near][1])
			var nm := String(spots[near][0])
			var tw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var bx := Rect2(hp + Vector2(10, -26), Vector2(tw + 12, 22))
			draw_rect(bx, Color(0.02, 0.06, 0.1, 0.95))
			draw_rect(bx, CyberDraw.ACCENT, false, 1.0)
			draw_string(font, bx.position + Vector2(6, 16), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CyberDraw.TEXT)
		draw_string(font, Vector2(12, 24), "Orrery Pit Vein Mine", HORIZONTAL_ALIGNMENT_LEFT, 400, 20, CyberDraw.ACCENT)
		# player arrow (yaw 0 faces north)
		var pp := _to_px(mine.player_px())
		var fwd := Vector2(-sin(player.yaw), -cos(player.yaw))
		var side := Vector2(-fwd.y, fwd.x)
		draw_colored_polygon(PackedVector2Array([pp + fwd * 12.0, pp - fwd * 8.0 + side * 7.0, pp - fwd * 4.0, pp - fwd * 8.0 - side * 7.0]), Color(1.0, 0.9, 0.3))

static func open(m: Node, p: Player, mn: Node3D) -> void:
	var v = load("res://scripts/tw_mine_map.gd").new()
	v.main = m
	v.player = p
	v.mine = mn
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
	UITheme.anchor(panel, Control.PRESET_CENTER, -520, -330, 520, 330)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	# base picture: tunnels light grey, water blue, rock dark
	var mask := Image.new()
	mask.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/mine/mine_mask.png"))
	var img := Image.create(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8)
	for y in mask.get_height():
		for x in mask.get_width():
			var c := mask.get_pixel(x, y)
			img.set_pixel(x, y, Color(0.18, 0.3, 0.52) if c.g > 0.5 else (Color(0.42, 0.43, 0.46) if c.r > 0.5 else Color(0.09, 0.08, 0.07)))
	_base = ImageTexture.create_from_image(img)
	var mv := View.new()
	mv.mine = mine
	mv.player = player
	mv.base = _base
	mv.fog_tex = ImageTexture.create_from_image(mine.fog_img)
	mv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.mouse_filter = Control.MOUSE_FILTER_STOP
	_view = mv
	v.add_child(mv)
	var info := Label.new()
	info.text = "Wheel zooms, middle button drags. Hover a dot for its name. Unexplored ground stays dark."
	v.add_child(info)
	var close := Button.new()
	close.text = "Close (M)"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(close_map)
	v.add_child(close)

func _process(_d: float) -> void:
	if _view == null:
		return
	var mv: View = _view
	mv.fog_tex = ImageTexture.create_from_image(mine.fog_img)
	mv.queue_redraw()

func close_map() -> void:
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main.minimap = null
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_M):
		close_map()
		get_viewport().set_input_as_handled()
