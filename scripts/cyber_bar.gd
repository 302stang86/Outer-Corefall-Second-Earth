class_name CyberBar
extends Control
# A health, stamina or oxygen bar with angled ends.

var value := 100.0:
	set(v):
		value = v
		queue_redraw()
var color := Color(0.3, 0.9, 0.5)

func _init(bar_color: Color = Color(0.3, 0.9, 0.5), width: float = 190.0, height: float = 16.0) -> void:
	color = bar_color
	custom_minimum_size = Vector2(width, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var track := CyberDraw.outline(r, 5.0)
	draw_colored_polygon(track, Color(0.02, 0.06, 0.09, 0.85))
	var inner := r.grow(-2.5)
	var frac: float = clamp(value / 100.0, 0.0, 1.0)
	if frac > 0.0:
		var fr := Rect2(inner.position, Vector2(inner.size.x * frac, inner.size.y))
		if fr.size.x > 8.0:
			draw_colored_polygon(CyberDraw.outline(fr, 3.0), color)
		else:
			draw_rect(fr, color)
	var line := track.duplicate()
	line.append(track[0])
	draw_polyline(line, Color(CyberDraw.ACCENT, 0.9), 1.2, true)
