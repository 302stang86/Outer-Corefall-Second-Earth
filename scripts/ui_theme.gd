class_name UITheme
extends RefCounted
# One theme for every menu: clean sans-serif font, cyan text, angled flat buttons.

static var _theme: Theme

static func make() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial", "Helvetica", "DejaVu Sans"])
	t.default_font = font
	t.default_font_size = 18
	t.set_color("font_color", "Label", CyberDraw.TEXT)
	t.set_color("font_color", "Button", CyberDraw.TEXT)
	t.set_color("font_hover_color", "Button", Color(1, 1, 1))
	t.set_color("font_pressed_color", "Button", CyberDraw.GOLD)
	t.set_font_size("font_size", "Button", 20)
	t.set_stylebox("normal", "Button", _box(Color(0.03, 0.09, 0.13, 0.9), Color(CyberDraw.ACCENT, 0.45), 1))
	t.set_stylebox("hover", "Button", _box(Color(0.05, 0.16, 0.22, 0.95), CyberDraw.ACCENT, 2))
	t.set_stylebox("pressed", "Button", _box(Color(0.08, 0.22, 0.30, 1.0), CyberDraw.GOLD, 2))
	t.set_stylebox("focus", "Button", _box(Color(0.05, 0.16, 0.22, 0.95), CyberDraw.ACCENT, 2))
	return t

static func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(3)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

static func anchor(c: Control, preset: int, l: float, t: float, r: float, b: float) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b
