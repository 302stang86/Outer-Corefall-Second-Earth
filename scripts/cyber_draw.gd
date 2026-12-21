class_name CyberDraw
extends RefCounted
# Drawing helpers for the cyan sci-fi interface (angled corners, glowing edges, circuit lines).

const ACCENT := Color(0.25, 0.85, 1.0)
const FILL := Color(0.02, 0.07, 0.10, 0.84)
const GOLD := Color(1.0, 0.82, 0.3)
const SIDE_BLUE := Color(0.35, 0.6, 1.0)
const TEXT := Color(0.86, 0.96, 1.0)
const DIM := Color(0.55, 0.68, 0.74)

static func outline(r: Rect2, c: float) -> PackedVector2Array:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	c = min(c, min(w, h) * 0.5)
	return PackedVector2Array([
		Vector2(x + c, y), Vector2(x + w - c, y), Vector2(x + w, y + c), Vector2(x + w, y + h - c),
		Vector2(x + w - c, y + h), Vector2(x + c, y + h), Vector2(x, y + h - c), Vector2(x, y + c)])

static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var c := pts.duplicate()
	c.append(pts[0])
	return c

static func frame(ci: CanvasItem, r: Rect2, accent: Color = ACCENT, chamfer: float = 12.0, fill: Color = FILL, glow: float = 1.0, traces: bool = true) -> void:
	if r.size.x < 8.0 or r.size.y < 8.0:
		return
	var pts := outline(r, chamfer)
	ci.draw_colored_polygon(pts, fill)
	var line := _closed(pts)
	ci.draw_polyline(line, Color(accent, 0.12 * glow), 8.0)
	ci.draw_polyline(line, Color(accent, 0.30 * glow), 4.0)
	ci.draw_polyline(line, accent, 1.6, true)
	if r.size.x > 40.0 and r.size.y > 24.0:
		ci.draw_polyline(_closed(outline(r.grow(-5.0), max(chamfer - 4.0, 2.0))), Color(accent, 0.28), 1.0)
	if traces and r.size.x > 120.0 and r.size.y > 30.0:
		var x := r.position.x
		var y := r.position.y
		var w := r.size.x
		var h := r.size.y
		# Circuit lines near two corners.
		var a := Color(accent, 0.75)
		ci.draw_polyline(PackedVector2Array([Vector2(x + chamfer + 10, y + 9), Vector2(x + chamfer + 54, y + 9), Vector2(x + chamfer + 64, y + 17)]), a, 1.2)
		ci.draw_circle(Vector2(x + chamfer + 10, y + 9), 2.2, accent)
		ci.draw_polyline(PackedVector2Array([Vector2(x + w - chamfer - 10, y + h - 9), Vector2(x + w - chamfer - 54, y + h - 9), Vector2(x + w - chamfer - 64, y + h - 17)]), a, 1.2)
		ci.draw_circle(Vector2(x + w - chamfer - 10, y + h - 9), 2.2, accent)
