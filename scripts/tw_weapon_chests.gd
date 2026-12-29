extends Node3D
# Test World weapon chests: seven chests on the ground behind the gun bench, sorted by kind, that hold every weapon being tested.
# E opens a chest and shows its weapons as pictures. Click one to take it, click it again to put it back. Replaced the wall rack on
# Dec 28 (Mitchell could not pick weapons off it). Started by scripts/tw_guns.gd; the real game never starts it.
# The pictures in assets/weapon_icons are made from the game models with tools/gun_paint/weapon_icons.gd.

const CHESTS := [
	["Hand weapons", ["Dagger", "Machete", "Hatchet", "FireAxe", "ShockBaton"]],
	["Handguns", ["handgun", "holdout_pistol", "machine_pistol", "sawed_off"]],
	["Shotguns and submachine guns", ["pump_shotgun", "double_barrel", "drum_shotgun", "compact_smg", "security_smg"]],
	["Rifles", ["carbine_rifle", "salvage_rifle", "lever_rifle", "scoped_rifle", "tactical_carbine", "battle_rifle", "marksman_rifle"]],
	["Heavy weapons and tools", ["light_mg", "heavy_gatling", "rivet_gun", "bolt_launcher"]],
	["Sci-fi weapons", ["pulse_pistol", "scifi_pistol", "scifi_revolver", "scifi_rifle", "scifi_sniper", "arc_carbine"]],
	["Legendary weapons", ["last_verdict", "undertaker", "paradox", "titanbreaker", "desperation", "astral_judgment"]],
]
const _Rarity = preload("res://scripts/item_rarity.gd")
const PAGE := Vector2(1920, 1080)

var guns                              # scripts/tw_guns.gd
var bodies: Array = []
var _lids: Array = []
var _labels: Array = []
var _open := -1
var _picked := ""                     # taken last: it is in the hands when the chest closes
var _ui: CanvasLayer
var _page: Control
var _title: Label
var _note: Label
var _grid: GridContainer
var _cards := {}
var _busy := false

static func spawn(g) -> Node3D:
	var n = new()
	n.guns = g
	g.add_child(n)
	return n

func _ready() -> void:
	_build_screen()
	var proto: Node3D = guns.main._gear.screen._load_glb("chest.glb.gz") if guns.main._gear != null else null
	if proto == null:
		push_warning("TwWeaponChests: the chest model is missing")
		return
	guns.main._gear.screen._close_lid(proto)
	var spots := _find_spots()
	var mid: Vector3 = guns.bench.global_position - guns.bench.global_transform.basis.z * 1.6
	for i in CHESTS.size():
		var at: Vector3 = spots[i]
		var body := StaticBody3D.new()
		body.position = at
		body.rotation.y = atan2(mid.x - at.x, mid.z - at.z)           # opens toward the bench
		add_child(body)
		bodies.append(body)
		var c := proto.duplicate() as Node3D
		body.add_child(c)
		var box := AABB()
		var first := true
		for m in c.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = m.transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var s: float = 1.15 / maxf(box.size.x, maxf(box.size.z, 0.01))
		c.scale = Vector3.ONE * s
		c.position = Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = box.size * s
		cs.shape = bs
		cs.position.y = bs.size.y * 0.5
		body.add_child(cs)
		_lids.append(c.find_child("Prop_Chest_Lid", true, false))
		var spot := Interactable.new()
		spot.prompt = "Open the chest: " + str(CHESTS[i][0]).to_lower()
		spot.one_shot = false
		spot.position = Vector3(0, 0.2, 0)
		spot.on_interact = func(_p: Player) -> void: open(i)
		body.add_child(spot)
		var l := Label3D.new()
		l.text = CHESTS[i][0]
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.shaded = false
		l.font_size = 48
		l.pixel_size = 0.0026
		l.outline_size = 12
		l.outline_modulate = Color(0, 0.05, 0.08, 1)
		l.position = Vector3(0, bs.size.y + 0.32, 0)
		l.visibility_range_end = 16.0
		body.add_child(l)
		_labels.append(l)
	proto.free()

# Seven places in a half circle behind the bench: level, nothing in the way, and at least 7.5 feet apart so E never means the wrong chest.
func _find_spots() -> Array:
	var space := get_world_3d().direct_space_state
	var alive: Array[RID] = []
	for b in get_tree().root.find_children("*", "CharacterBody3D", true, false):
		alive.append(b.get_rid())
	var way: Vector3 = guns.bench.global_transform.basis.z
	var side := Vector3.UP.cross(way)
	var c: Vector3 = guns.bench.global_position - way * 1.0
	var out: Array = []
	for i in CHESTS.size():
		var a := deg_to_rad(-78.0 + 156.0 * i / (CHESTS.size() - 1))
		var want := c + (side * sin(a) - way * cos(a)) * 6.0
		var best := want
		var least := INF
		for ring in 16:
			for k in (1 if ring == 0 else 16):
				var p := want + Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0)) * ring * 0.6
				if (p - guns.bench.global_position).dot(way) > 0.4 or Vector2(p.x - c.x, p.z - c.z).length() < 3.0:
					continue
				if out.any(func(o): return Vector2(o.x - p.x, o.z - p.z).length() < 2.3):
					continue
				var hi := -INF
				var lo := INF
				for o in [Vector2.ZERO, Vector2(0.6, 0.6), Vector2(-0.6, 0.6), Vector2(0.6, -0.6), Vector2(-0.6, -0.6)]:
					var h: float = guns.crater.terrain.height_at(p.x + o.x, p.z + o.y)
					hi = maxf(hi, h)
					lo = minf(lo, h)
				var cost := ring * 0.6 + (hi - lo) * 6.0
				if cost >= least or hi - lo > 0.35:
					continue
				var shape := BoxShape3D.new()
				shape.size = Vector3(2.2, 1.2, 2.2)
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = shape
				q.transform = Transform3D(Basis(), Vector3(p.x, hi + 0.85, p.z))
				q.collision_mask = 1
				q.exclude = alive
				if not space.intersect_shape(q, 8).all(func(h): return h["collider"] is Node and (h["collider"] as Node).is_in_group("terrain")):
					continue
				least = cost
				best = Vector3(p.x, lerpf(lo, hi, 0.4) - 0.02, p.z)
		if least == INF:
			best.y = guns.crater.terrain.height_at(best.x, best.z)
		out.append(best)
	return out

# ------------------------------------------------------------------ opening and closing
func open(i: int) -> void:
	var p: Player = guns.player
	if _busy or guns.main.inventory_test != null or p.dead or p.riding != null or p.frozen or guns.main.hud.dialogue_open:
		return
	_busy = true
	_open = i
	_picked = ""
	guns.main.inventory_test = _ui
	p.frozen = true
	p.velocity = Vector3.ZERO
	_swing(i, true)
	await get_tree().create_timer(0.35).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill(i)
	_ui.visible = true
	_busy = false

func close() -> void:
	if _busy or not _ui.visible:
		return
	_busy = true
	_ui.visible = false
	_swing(_open, false)
	_open = -1
	while Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("attack") or Input.is_action_pressed("pad_attack"):
		await get_tree().process_frame                              # the click on the screen must not fire the gun
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await get_tree().process_frame
	guns.main.inventory_test = null
	guns.player.frozen = false
	_busy = false
	if _picked != "" and taken(_picked):
		if guns.MELEE.has(_picked):
			guns.draw_melee()
		else:
			guns.draw(_picked)

func _swing(i: int, up: bool) -> void:
	var lid: Node3D = _lids[i]
	if lid == null:
		return
	if not lid.has_meta("shut"):
		lid.set_meta("shut", lid.transform)
	var shut: Transform3D = lid.get_meta("shut")
	var box: AABB = shut * (lid as MeshInstance3D).get_aabb()
	var hinge := Vector3(box.get_center().x, box.position.y, box.position.z)       # the back edge
	var from := 0.0 if up else 1.0
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(u: float) -> void:
		var turn := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-105.0) * u), Vector3.ZERO)
		lid.transform = Transform3D(Basis(), hinge) * turn * Transform3D(Basis(), -hinge) * shut, from, 1.0 - from, 0.4)
	guns._sound("gun_ammo_box", (bodies[i] as Node3D).global_position + Vector3.UP * 0.5, -10.0, 0.8 if up else 0.7)

func taken(id: String) -> bool:
	return id == guns.melee or id in guns.carried.values()

func title(id: String) -> String:
	return guns.MELEE[id][0] if guns.MELEE.has(id) else guns.GUNS[id]["name"]

func _detail(id: String) -> String:
	if guns.MELEE.has(id):
		return "Two hands. Key 9" if guns.MELEE[id][2] else "One hand. Key 9"
	var s: Dictionary = guns.eff(id)
	var ammo: String = str(guns.AMMO[s["ammo"]][0]).to_lower().replace("astrinium", "Astrinium")
	return "%d %s. Key %d" % [s["size"], ammo.trim_suffix("s") if int(s["size"]) == 1 else ammo, 7 if s["side"] else 8]

func pick(id: String) -> void:
	if guns.MELEE.has(id):
		guns.take_melee(id)
	else:
		guns._bench_use(id)
	_picked = id if taken(id) else ""
	refresh()

# ------------------------------------------------------------------ the screen
func _build_screen() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 12
	_ui.visible = false
	add_child(_ui)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.05, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(dim)
	_page = Control.new()
	_page.theme = UITheme.make()
	_page.size = PAGE
	_ui.add_child(_page)
	var frame := Control.new()
	frame.position = Vector2(150, 70)
	frame.size = Vector2(1620, 940)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func() -> void: CyberDraw.frame(frame, Rect2(Vector2.ZERO, frame.size), CyberDraw.ACCENT, 18.0, Color(0.02, 0.07, 0.10, 0.95)))
	_page.add_child(frame)
	_title = _text("", Vector2(200, 100), 40, CyberDraw.GOLD)
	_note = _text("Click a weapon to take it. Click it again to put it back. You can carry one (1) handgun, one (1) long gun and one (1) hand weapon.", Vector2(200, 160), 22, CyberDraw.TEXT)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.position = Vector2(200, 215)
	_grid.add_theme_constant_override("h_separation", 20)
	_grid.add_theme_constant_override("v_separation", 20)
	_page.add_child(_grid)
	var fill := _button("Fill all ammunition", Vector2(200, 920), Vector2(420, 62))
	fill.pressed.connect(func() -> void: guns._take_ammo(guns.player); _note.text = "All ammunition is full.")
	var back := _button("Close  [Esc]", Vector2(1300, 920), Vector2(420, 62))
	back.pressed.connect(close)
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	var v := get_viewport().get_visible_rect().size
	var s := minf(v.x / PAGE.x, v.y / PAGE.y)
	_page.scale = Vector2.ONE * s
	_page.position = (v - PAGE * s) * 0.5

func _text(t: String, at: Vector2, size: int, color: Color, to: Node = null) -> Label:
	var l := Label.new()
	l.text = t
	l.position = at
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(to if to != null else _page).add_child(l)
	return l

func _button(t: String, at: Vector2, size: Vector2) -> Button:
	var b := Button.new()
	b.text = t
	b.position = at
	b.size = size
	b.add_theme_font_size_override("font_size", 26)
	_page.add_child(b)
	return b

func _fill(i: int) -> void:
	_title.text = str(CHESTS[i][0]).to_upper()
	_note.text = "Click a weapon to take it. Click it again to put it back. You can carry one (1) handgun, one (1) long gun and one (1) hand weapon."
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_cards.clear()
	for id in CHESTS[i][1]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(365, 320)
		b.pressed.connect(pick.bind(id))
		var path := "res://assets/weapon_icons/%s.png" % id
		if ResourceLoader.exists(path):
			var t := TextureRect.new()
			t.texture = load(path)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.position = Vector2(14, 44)
			t.size = Vector2(337, 170)
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(t)
		var tier: Array = _Rarity.TIER[_Rarity.WEAPONS.get(id, "C")]
		var strip := ColorRect.new()
		strip.color = tier[1]
		strip.position = Vector2(4, 308)
		strip.size = Vector2(357, 8)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(strip)
		var word := _text(tier[0], Vector2(200, 10), 20, tier[1], b)
		word.size.x = 149
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var state := _text("", Vector2(16, 10), 20, CyberDraw.GOLD, b)
		state.name = "State"
		_text(title(id), Vector2(16, 212), 25, CyberDraw.TEXT, b)
		_text(_detail(id), Vector2(16, 248), 20, CyberDraw.DIM, b)
		var extra: Array = guns._Bonus.lines(id)
		if not extra.is_empty():
			var bl := _text(", ".join(extra), Vector2(16, 280), 16, CyberDraw.ACCENT, b)
			bl.size = Vector2(335, 36)
			bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_grid.add_child(b)
		_cards[id] = b
	refresh()
	(_grid.get_child(0) as Button).grab_focus()

func refresh() -> void:
	for id in _cards:
		var b: Button = _cards[id]
		var on := taken(id)
		(b.get_node("State") as Label).text = "CARRYING" if on else ""
		b.add_theme_stylebox_override("normal", UITheme._box(Color(0.07, 0.22, 0.30, 0.96) if on else Color(0.03, 0.10, 0.15, 0.95), CyberDraw.GOLD if on else Color(CyberDraw.ACCENT, 0.45), 3 if on else 1))
		b.add_theme_stylebox_override("hover", UITheme._box(Color(0.08, 0.26, 0.35, 1.0), CyberDraw.GOLD if on else CyberDraw.ACCENT, 3))

func _input(event: InputEvent) -> void:
	if not _ui.visible:
		return
	var shut: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_E]
	shut = shut or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B)
	if shut:
		get_viewport().set_input_as_handled()
		close()

# The name of the chest you stand at is hidden while its key shows, so they do not cover each other.
func _process(_delta: float) -> void:
	for i in _labels.size():
		_labels[i].visible = guns.player.global_position.distance_to(bodies[i].global_position) > 0.9 and _open != i
