extends Control
# Test World only: the aiming mark, hit mark, scope and ammunition count for scripts/tw_guns.gd.

var guns
var _hit_t := 0.0
var _font: Font

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	theme = UITheme.make()
	if theme != null and theme.default_font != null:
		_font = theme.default_font

func hit() -> void:
	_hit_t = 0.18

func _process(delta: float) -> void:
	_hit_t = maxf(_hit_t - delta, 0.0)
	visible = guns.main.hud.game_hud.visible and guns.main.inventory_test == null and not guns.main.hud.dialogue_open and guns.cur != ""
	if visible:
		queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	if guns.out:
		if guns.scoped:
			_scope(c)
		else:
			_cross(c)
		if _hit_t > 0.0:
			var a := _hit_t / 0.18
			for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				draw_line(c + d * 7.0, c + d * 14.0, Color(0, 0, 0, 0.5 * a), 4.0, true)
				draw_line(c + d * 7.0, c + d * 14.0, Color(1, 1, 1, a), 2.0, true)
	_count()

func _cross(c: Vector2) -> void:
	var fov := deg_to_rad(guns.player.camera.fov)
	var gap: float = clampf(tan(deg_to_rad(guns.spread())) / tan(fov * 0.5) * c.y, 5.0, 90.0)
	if guns.friendly:
		for r in [[4.0, Color(0, 0, 0, 0.5)], [2.0, Color(1.0, 0.36, 0.30)]]:
			draw_arc(c, 11.0, 0, TAU, 32, r[1], r[0], true)
			draw_line(c + Vector2(-7.6, 7.6), c + Vector2(7.6, -7.6), r[1], r[0], true)
		return
	var col := Color(0.90, 0.98, 1.0, 0.95 if guns.aiming else 0.6)
	if guns.reload_part() >= 0.0:
		col.a = 0.2
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + d * (gap - 1.0), c + d * (gap + 10.0), Color(0, 0, 0, 0.45 * col.a), 4.0, true)
		draw_line(c + d * gap, c + d * (gap + 9.0), col, 2.0, true)
	draw_circle(c, 2.6, Color(0, 0, 0, 0.45 * col.a), true, -1.0, true)
	draw_circle(c, 1.6, col, true, -1.0, true)

func _scope(c: Vector2) -> void:
	var r := size.y * 0.44
	var far := size.length()
	draw_arc(c, r + far * 0.5, 0, TAU, 128, Color(0.01, 0.012, 0.015), far, true)            # everything outside the glass
	for i in 24:                                                                            # soft dark edge
		draw_arc(c, r - i * 2.0, 0, TAU, 96, Color(0, 0, 0, 0.55 * pow(1.0 - i / 24.0, 2.0)), 2.2)
	draw_arc(c, r, 0, TAU, 128, Color(0.16, 0.18, 0.20), 3.0, true)
	var ink := Color(0.02, 0.02, 0.02, 0.92) if not guns.friendly else Color(0.85, 0.15, 0.10)
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + d * 5.0, c + d * r, ink, 1.3, true)
		draw_line(c + d * r * 0.42, c + d * r, ink, 4.0, true)
	for i in range(1, 5):
		var y := c.y + r * 0.42 * i / 5.0
		draw_line(Vector2(c.x - 5.0, y), Vector2(c.x + 5.0, y), ink, 1.3, true)
	draw_circle(c, 1.7, Color(0.95, 0.25, 0.15), true, -1.0, true)

func _count() -> void:
	var s: Dictionary = guns.spec()
	if s.is_empty():
		return
	var r := Rect2(size.x - 262.0, size.y - 206.0, 242.0, 78.0)
	var n: int = guns.loaded[guns.cur]
	var low := n <= int(ceil(float(s["size"]) * 0.25))
	CyberDraw.frame(self, r, CyberDraw.ACCENT, 9.0, CyberDraw.FILL, 0.8, false)
	draw_string(_font, r.position + Vector2(14, 24), s["name"], HORIZONTAL_ALIGNMENT_LEFT, 214, 16, CyberDraw.TEXT)
	var big := str(n)
	draw_string(_font, r.position + Vector2(14, 60), big, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, CyberDraw.GOLD if low else CyberDraw.TEXT)
	var x := _font.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 22.0
	draw_string(_font, r.position + Vector2(x, 60), "/ %d" % guns.reserve[s["ammo"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, CyberDraw.DIM)
	var part: float = guns.reload_part()
	var note: String = "Reloading" if part >= 0.0 else guns.AMMO[s["ammo"]][0]
	draw_string(_font, r.position + Vector2(98, 60), note, HORIZONTAL_ALIGNMENT_RIGHT, 130, 14, CyberDraw.ACCENT if part >= 0.0 else CyberDraw.DIM)
	if part >= 0.0:
		draw_rect(Rect2(r.position + Vector2(14, 68), Vector2(214, 3)), Color(CyberDraw.ACCENT, 0.2))
		draw_rect(Rect2(r.position + Vector2(14, 68), Vector2(214 * part, 3)), CyberDraw.ACCENT)
