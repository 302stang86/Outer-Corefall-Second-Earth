class_name Compass
extends Control
# Compass bar across the top. Gold diamond = main quest, blue diamond = tracked side quest.
# markers: [{"pos": Vector3, "kind": "main" or "side"}]. North is toward -Z (up on the map).

var player: Player
var markers: Array = []
var dest_on := false                 # map mark (green diamond), set from the mini map
var dest := Vector3.ZERO
const SPAN_DEG := 180.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(620, 40)

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	CyberDraw.frame(self, r, CyberDraw.ACCENT, 10.0, Color(0.02, 0.07, 0.10, 0.7), 0.8, false)
	if player == null:
		return
	var font := get_theme_default_font()
	var heading := fposmod(-rad_to_deg(player.yaw), 360.0)
	var px := (size.x - 80.0) / SPAN_DEG
	var cx := size.x * 0.5
	var cy := size.y * 0.5
	# Ticks every 5 degrees, longer every 15, letters every 45.
	var start := int(floor((heading - SPAN_DEG * 0.5) / 5.0)) * 5
	for d in range(start, start + int(SPAN_DEG) + 10, 5):
		var rel := float(d) - heading
		if abs(rel) > SPAN_DEG * 0.5:
			continue
		var x := cx + rel * px
		var dd := int(fposmod(float(d), 360.0))
		var fade: float = clamp(1.0 - abs(rel) / (SPAN_DEG * 0.5), 0.0, 1.0) * 0.8 + 0.2
		if dd % 45 == 0:
			var names := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
			var big: bool = dd % 90 == 0
			draw_string(font, Vector2(x - 20, cy + 6), names[dd], HORIZONTAL_ALIGNMENT_CENTER, 40, 20 if big else 14, Color(CyberDraw.TEXT, fade))
		elif dd % 15 == 0:
			draw_line(Vector2(x, cy - 6), Vector2(x, cy + 6), Color(CyberDraw.ACCENT, fade * 0.9), 1.4)
		else:
			draw_line(Vector2(x, cy - 3), Vector2(x, cy + 3), Color(CyberDraw.ACCENT, fade * 0.55), 1.0)
	# Center caret
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 6, 2), Vector2(cx + 6, 2), Vector2(cx, 11)]), CyberDraw.ACCENT)
	# Quest markers
	for m in markers:
		var dir: Vector3 = m["pos"] - player.global_position
		if Vector2(dir.x, dir.z).length() < 2.0:
			continue
		var bearing := rad_to_deg(atan2(dir.x, -dir.z))
		var rel := wrapf(bearing - heading, -180.0, 180.0)
		var clamped: float = clamp(rel, -SPAN_DEG * 0.5, SPAN_DEG * 0.5)
		var col: Color = CyberDraw.GOLD if m.get("kind", "main") == "main" else CyberDraw.SIDE_BLUE
		if clamped != rel:
			col.a = 0.45
		var x := cx + clamped * px
		var s := 8.0
		var pts := PackedVector2Array([Vector2(x, cy - s), Vector2(x + s, cy), Vector2(x, cy + s), Vector2(x - s, cy)])
		draw_colored_polygon(pts, Color(col, 0.35))
		var line := pts.duplicate()
		line.append(pts[0])
		draw_polyline(line, col, 2.0, true)
	if dest_on:
		var dd := dest - player.global_position
		if Vector2(dd.x, dd.z).length() >= 2.0:
			var b2 := rad_to_deg(atan2(dd.x, -dd.z))
			var rel2 := wrapf(b2 - heading, -180.0, 180.0)
			var cl2: float = clamp(rel2, -SPAN_DEG * 0.5, SPAN_DEG * 0.5)
			var gc := Color(0.3, 1.0, 0.45)
			if cl2 != rel2:
				gc.a = 0.45
			var gx := cx + cl2 * px
			var gs := 8.0
			var gp := PackedVector2Array([Vector2(gx, cy - gs), Vector2(gx + gs, cy), Vector2(gx, cy + gs), Vector2(gx - gs, cy)])
			draw_colored_polygon(gp, Color(gc, 0.35))
			var gl := gp.duplicate()
			gl.append(gp[0])
			draw_polyline(gl, gc, 2.0, true)
