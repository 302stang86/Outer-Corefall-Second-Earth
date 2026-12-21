class_name CyberPanel
extends MarginContainer
# A container drawn with the cyan sci-fi frame. Put labels and other controls inside it.

var accent := CyberDraw.ACCENT
var chamfer := 12.0
var fill := CyberDraw.FILL
var glow := 1.0
var traces := true

func _init(margin: int = 14) -> void:
	add_theme_constant_override("margin_left", margin + 4)
	add_theme_constant_override("margin_right", margin + 4)
	add_theme_constant_override("margin_top", margin)
	add_theme_constant_override("margin_bottom", margin)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_accent(c: Color) -> void:
	accent = c
	queue_redraw()

func _draw() -> void:
	CyberDraw.frame(self, Rect2(Vector2.ZERO, size), accent, chamfer, fill, glow, traces)
