class_name TestInventory
extends CanvasLayer
# Title screen > Test Inventory. Chests on the ground, one per kind of equipment. Opening a chest shows the
# character on the left and the chest contents on the right, so every item can be put on and checked.
# Items are Equipment Studio exports in assets/equipment (loaded at run time, so Godot does not import them).

signal closed

const DIR := "res://assets/equipment/"
const CHESTS := [
	["Head", ["head"]],
	["Face and neck", ["eyewear", "face", "neck"]],
	["Upper body", ["shirt"]],
	["Jackets and coats", ["outer_torso"]],
	["Armor and vests", ["torso_armor", "arm_armor", "leg_armor"]],
	["Hands and wrists", ["gloves", "ring", "wrist"]],
	["Lower body", ["pants", "outer_legs"]],
	["Feet", ["footwear", "socks"]],
	["Bags and belts", ["back", "belt", "holster_left", "holster_right", "pouch_1", "pouch_2"]],
	["Full outfits", ["full_body"]],
]
const VIEWS := {"Full": [0.88, 3.45], "Head": [1.62, 1.0], "Torso": [1.25, 1.6], "Hands": [0.95, 1.4], "Legs": [0.62, 1.9], "Feet": [0.16, 1.2]}
const WEIGHT_LIMIT := 100.0
# Inventory slots come from the backpack (items.json "bag_slots"). Worn items never take up a slot.
const NO_BAG_SLOTS := 3
# Characters who can only take certain bags. Shela has no equip screen yet, so this is used when she gets one.
const NPC_BAGS := {"shela": ["canvas_school_backpack"]}
const NPC_MAX_SLOTS := {"shela": 6}      # Shela never carries more than this, whatever the bag holds for the player

var gender := "female"
var items: Array = []
var worn := {}                 # slot -> item dictionary
var _nodes := {}               # file name -> loaded model
var _body: Node3D
var _turn: Node3D
var _cam: Camera3D
var _view := "Full"
var _yaw := 0.0
var _drag := false
var _open := -1                # which chest is open, -1 = the yard
var _sel := 0                  # chest picked with keys or controller

var _root: Control
var _yard: SubViewportContainer
var _yard_cam: Camera3D
var _chests: Array = []        # {node, label, list, index}
var _yard_ui: Control
var _open_ui: Control
var _buttons := {}             # item id -> grid tile
var _filter := "All"
var _sort := 0                 # 0 slot, 1 name, 2 weight
var _page: Control             # the 1600x900 character inventory page
var _sv: SubViewport
var _view_box: SubViewportContainer
var _lines: Control
var _grid: GridContainer
var _tabs: HBoxContainer
var _slot_tiles := {}          # slot -> tile
var _weight: Label
var _bag_label: Label
var _bag_grid: GridContainer
var stored: Array = []          # items carried in the inventory slots
var _empty: Label
var _who := {}                 # gender -> button
var _tip: PanelContainer
var _tip_text: Label
var _hover: Dictionary = {}
var _icons := {}

func _ready() -> void:
	layer = 31
	_unpack()
	var text := FileAccess.get_file_as_string(DIR + "items.json")
	var data = JSON.parse_string(text) if text != "" else null
	if data is Dictionary:
		items = data["items"]
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = UITheme.make()
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	_build_yard()
	_build_open()
	_show_yard()

# ------------------------------------------------------------------ loading
# An install delivers the equipment as a few zip packages (assets/equipment_pack_N.zip). Unpack them once.
func _unpack() -> void:
	for n in range(1, 100):
		var pack := "res://assets/equipment_pack_%d.zip" % n
		if not FileAccess.file_exists(pack):
			continue
		var zip := ZIPReader.new()
		if zip.open(pack) != OK:
			push_warning("Could not open " + pack)
			continue
		var ok := true
		for name in zip.get_files():
			var path := DIR + name
			DirAccess.make_dir_recursive_absolute(path.get_base_dir())
			var f := FileAccess.open(path, FileAccess.WRITE)
			if f == null:
				ok = false
				continue
			f.store_buffer(zip.read_file(name))
			f.close()
		zip.close()
		if ok:
			DirAccess.remove_absolute(pack)

func _load_glb(file: String) -> Node3D:
	var packed := FileAccess.get_file_as_bytes(DIR + file)
	if packed.is_empty():
		push_warning("Missing equipment file " + file)
		return null
	var bytes := packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(bytes, ProjectSettings.globalize_path(DIR), state) != OK:
		push_warning("Could not read " + file)
		return null
	var node := doc.generate_scene(state) as Node3D
	for m in node.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var mat = m.get_active_material(s)
			if mat is BaseMaterial3D and m.mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR] != null:
				mat.vertex_color_use_as_albedo = true
			# clear visors and lenses must not shade the face behind them
			if mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

# Arms down from the T-pose. Every model has the same skeleton, so the same turn keeps clothes on the body.
func _pose(node: Node) -> void:
	for sk in node.find_children("*", "Skeleton3D", true, false):
		for side in ["L", "R"]:
			var i: int = sk.find_bone("UpperArm_" + side)
			if i < 0:
				continue
			var rest: Basis = sk.get_bone_global_rest(i).basis.orthonormalized()
			var along: float = signf(sk.get_bone_global_rest(i).origin.x)
			var parent: Basis = sk.get_bone_global_rest(sk.get_bone_parent(i)).basis.orthonormalized()
			var want := Basis(Vector3.BACK, -along * deg_to_rad(72.0)) * rest
			sk.set_bone_pose_rotation(i, (parent.inverse() * want).get_rotation_quaternion())

func _model(file: String) -> Node3D:
	if not _nodes.has(file):
		var n := _load_glb(file)
		if n == null:
			return null
		_nodes[file] = n
		_turn.add_child(n)
		_pose(n)      # after it is in the tree, so the skeleton updates
	return _nodes[file]

# ------------------------------------------------------------------ the yard of chests
func _world(sv: SubViewport, ground_color: Color, ground_size: float) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.19, 0.24)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.66, 0.74)
	e.ambient_light_energy = 0.65
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky                                            # only for reflections, so metal does not read black
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.environment = e
	sv.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sv.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, 140, 0)
	fill.light_energy = 0.35
	sv.add_child(fill)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(ground_size, ground_size)
	g.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = ground_color
	m.roughness = 0.95
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.72, 0.72, 0.72))
	ramp.set_color(1, Color(1.1, 1.1, 1.1))
	tex.color_ramp = ramp
	m.albedo_texture = tex
	m.uv1_scale = Vector3(ground_size / 3.0, ground_size / 3.0, 1)
	g.material_override = m
	sv.add_child(g)

func _viewport(parent: Control) -> Array:
	var c := SubViewportContainer.new()
	c.stretch = true
	parent.add_child(c)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	c.add_child(sv)
	return [c, sv]

func _build_yard() -> void:
	_yard_ui = Control.new()
	_yard_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_yard_ui)
	var v := _viewport(_yard_ui)
	_yard = v[0]
	_yard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sv: SubViewport = v[1]
	_world(sv, Color(0.34, 0.31, 0.26), 40.0)
	_yard_cam = Camera3D.new()
	_yard_cam.fov = 45.0
	sv.add_child(_yard_cam)
	_yard_cam.look_at_from_position(Vector3(0, 5.9, 6.6), Vector3(0, 0.1, 0.0))

	var used: Array = []
	for i in CHESTS.size():
		var list := items.filter(func(it): return it["slot"] in CHESTS[i][1])
		if not list.is_empty():
			used.append({"name": CHESTS[i][0], "list": list})
	var proto := _load_glb("chest.glb.gz")
	_close_lid(proto)
	var box := AABB()
	if proto != null:
		var first := true
		for m in proto.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = m.transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
	var cols := 4
	for k in used.size():
		var row := k / cols
		var in_row: int = mini(cols, used.size() - row * cols)
		var pos := Vector3((k % cols - (in_row - 1) / 2.0) * 2.1, 0, (row - 1) * 2.2)
		var holder := Node3D.new()
		holder.position = pos
		sv.add_child(holder)
		if proto != null:
			var c := proto.duplicate() as Node3D
			var s: float = 1.15 / maxf(box.size.x, maxf(box.size.z, 0.01))
			c.scale = Vector3.ONE * s
			c.position = Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)
			holder.add_child(c)
		var label := Label3D.new()
		label.text = "%s (%d)" % [used[k]["name"], used[k]["list"].size()]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 48
		label.pixel_size = 0.0042
		label.outline_size = 14
		label.position = Vector3(0, 1.05, 0)
		holder.add_child(label)
		_chests.append({"node": holder, "label": label, "list": used[k]["list"], "name": used[k]["name"]})
	if proto != null:
		proto.free()
	_yard.gui_input.connect(_yard_input)

	var head := Label.new()
	head.text = "Test Inventory: click a chest to open it"
	head.add_theme_font_size_override("font_size", 28)
	head.position = Vector2(30, 22)
	_yard_ui.add_child(head)
	var back := _button(_yard_ui, "Back to title", func(): closed.emit())
	UITheme.anchor(back, Control.PRESET_BOTTOM_LEFT, 30, -70, 250, -26)

# The chest model ships with its lid standing behind it. Lay it flat on top, so the chest is shut.
func _close_lid(chest: Node3D) -> void:
	if chest == null:
		return
	var body := chest.find_child("Prop_Chest", true, false) as MeshInstance3D
	var lid := chest.find_child("Prop_Chest_Lid", true, false) as MeshInstance3D
	if body == null or lid == null:
		return
	var base: AABB = body.get_aabb()
	var top: AABB = lid.get_aabb()
	var turn := Basis(Vector3.RIGHT, deg_to_rad(90.0))
	var size: Vector3 = (Transform3D(turn, Vector3.ZERO) * AABB(-top.size / 2.0, top.size)).size
	var seat := Vector3(base.get_center().x, base.end.y + size.y / 2.0 - 0.2, base.get_center().z)
	lid.transform = body.transform * Transform3D(turn, seat - turn * top.get_center())

func _chest_at(mouse: Vector2) -> int:
	var scale_by := Vector2((_yard.get_child(0) as SubViewport).size) / _yard.size
	var best := -1
	var near := 110.0
	for i in _chests.size():
		var p: Vector2 = _yard_cam.unproject_position(_chests[i]["node"].global_position + Vector3(0, 0.45, 0))
		var d := (mouse * scale_by).distance_to(p)
		if d < near:
			near = d
			best = i
	return best

func _yard_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var i := _chest_at(event.position)
		if i >= 0:
			_select(i)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _chest_at(event.position)
		if i >= 0:
			open_chest(i)

func _select(i: int) -> void:
	_sel = posmod(i, max(_chests.size(), 1))
	for k in _chests.size():
		_chests[k]["label"].modulate = CyberDraw.GOLD if k == _sel else Color.WHITE

# ------------------------------------------------------------------ character inventory
const PAGE := Vector2(1600, 900)
const SORTS := ["slot", "name", "weight"]
const FILTERS := ["All", "Armor", "Clothing", "Cosplay / Themed", "Accessories"]
# slot, label, left, top, width, side of the body it points from, point on the body
const SLOT_TILES := [
	["head", "Helmet / Hat", 30, 196, 214, 1, Vector3(-0.05, 1.70, 0)],
	["eyewear", "Eyewear", 30, 298, 214, 1, Vector3(-0.04, 1.62, 0.08)],
	["shirt", "Chest / Shirt", 30, 401, 214, 1, Vector3(-0.10, 1.34, 0.10)],
	["torso_armor", "Chest Armor", 30, 503, 214, 1, Vector3(-0.08, 1.20, 0.10)],
	["back", "Backpack", 30, 606, 214, 1, Vector3(-0.15, 1.08, 0)],
	["face", "Face Mask", 648, 196, 214, -1, Vector3(0.05, 1.56, 0.09)],
	["arm_armor", "Arms", 648, 278, 214, -1, Vector3(0.24, 1.28, 0)],
	["gloves", "Gloves", 648, 360, 214, -1, Vector3(0.36, 0.86, 0.02)],
	["pants", "Lower Body", 648, 442, 214, -1, Vector3(0.10, 0.88, 0.08)],
	["leg_armor", "Legs", 648, 524, 214, -1, Vector3(0.11, 0.52, 0.06)],
	["footwear", "Footwear", 648, 606, 214, -1, Vector3(0.12, 0.08, 0.08)],
]
# the smaller slots under the character
const SMALL_TILES := [
	["outer_torso", "Jacket"], ["belt", "Belt"], ["outer_legs", "Over legs"], ["neck", "Neckwear"],
	["wrist", "Watch"], ["ring", "Ring 1"], ["ring_2", "Ring 2"], ["shoulder_lamp", "Lamp"],
]

func _icon(name: String) -> Texture2D:
	if not _icons.has(name):
		var tex: Texture2D = null
		var bytes := FileAccess.get_file_as_bytes(DIR + "icons/%s.png" % name)
		if not bytes.is_empty():
			var img := Image.new()
			if img.load_png_from_buffer(bytes) == OK:
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
		_icons[name] = tex
	return _icons[name]

func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _label(parent: Node, text: String, at: Vector2, size: int, color: Color = CyberDraw.TEXT, width: float = 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if width > 0.0:
		l.size.x = width
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(l)
	return l

func _panel(parent: Node, r: Rect2) -> Control:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): CyberDraw.frame(c, Rect2(Vector2.ZERO, c.size), CyberDraw.ACCENT, 16.0))
	parent.add_child(c)
	return c

func _small(b: Button, size: int = 15) -> Button:
	b.add_theme_font_size_override("font_size", size)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box: StyleBoxFlat = UITheme._box(Color(0.03, 0.09, 0.13, 0.92), Color(CyberDraw.ACCENT, 0.45), 1)
		if st == "hover" or st == "focus":
			box = UITheme._box(Color(0.06, 0.19, 0.26, 0.96), CyberDraw.ACCENT, 2)
		elif st == "pressed":
			box = UITheme._box(Color(0.08, 0.24, 0.32, 1.0), CyberDraw.GOLD, 2)
		elif st == "disabled":
			box = UITheme._box(Color(0.02, 0.05, 0.08, 0.8), Color(CyberDraw.ACCENT, 0.18), 1)
		box.content_margin_left = 6
		box.content_margin_right = 6
		box.content_margin_top = 3
		box.content_margin_bottom = 3
		b.add_theme_stylebox_override(st, box)
	return b

func _build_open() -> void:
	_open_ui = Control.new()
	_open_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_open_ui)
	var back := TextureRect.new()
	back.texture = load("res://assets/ui/menu_background.jpg")
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.modulate = Color(0.45, 0.5, 0.62)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_open_ui.add_child(back)
	_page = Control.new()
	_page.size = PAGE
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_open_ui.add_child(_page)
	_open_ui.resized.connect(_fit_page)
	_fit_page.call_deferred()
	_build_top()
	_build_loadout()
	_build_collection()
	_build_bottom()

# The page is laid out at 1600x900 and scaled to whatever the window is.
func _fit_page() -> void:
	var s: float = minf(_open_ui.size.x / PAGE.x, _open_ui.size.y / PAGE.y)
	_page.scale = Vector2.ONE * s
	_page.position = (_open_ui.size - PAGE * s) / 2.0

func _build_top() -> void:
	_panel(_page, Rect2(10, 8, 1580, 78))
	var planet := Control.new()
	planet.position = Vector2(52, 47)
	planet.draw.connect(func():
		planet.draw_circle(Vector2.ZERO, 19.0, Color(0.1, 0.3, 0.45))
		planet.draw_circle(Vector2(-5, -5), 9.0, Color(0.2, 0.55, 0.65))
		planet.draw_arc(Vector2.ZERO, 19.0, 0, TAU, 48, CyberDraw.ACCENT, 2.0, true)
		planet.draw_set_transform(Vector2.ZERO, -0.35, Vector2(1.0, 0.32))
		planet.draw_arc(Vector2.ZERO, 30.0, 0, TAU, 64, CyberDraw.ACCENT, 2.5, true))
	_page.add_child(planet)
	_label(_page, "OUTER COREFALL", Vector2(90, 20), 26, Color.WHITE)
	_label(_page, "SECOND EARTH", Vector2(92, 53), 16, CyberDraw.ACCENT)
	var x := 326
	for t in [["CHARACTER", 130], ["EQUIPMENT", 122], ["INVENTORY", 120], ["COSMETICS / COSPLAY", 196], ["CRAFTING", 108], ["EASTER EGGS", 128]]:
		var b := _small(_button(_page, t[0], func(): pass), 15)
		b.position = Vector2(x, 24)
		b.size = Vector2(t[1], 46)
		if t[0] == "CHARACTER":
			b.add_theme_stylebox_override("normal", UITheme._box(Color(0.07, 0.26, 0.36, 0.98), CyberDraw.ACCENT, 2))
		else:
			b.disabled = true
			b.focus_mode = Control.FOCUS_NONE
			b.tooltip_text = "Not built yet"
		x += int(t[1]) + 6
	_label(_page, "CREDITS", Vector2(1180, 22), 13, CyberDraw.DIM)
	_label(_page, "—", Vector2(1180, 42), 22)
	_label(_page, "CORE ENERGY", Vector2(1275, 22), 13, CyberDraw.DIM)
	_label(_page, "—", Vector2(1275, 42), 22)
	_label(_page, "WEIGHT", Vector2(1410, 22), 13, CyberDraw.DIM)
	_weight = _label(_page, "", Vector2(1410, 42), 22)

	var q := _small(_button(_page, "Q", func(): _swap()), 16)
	q.position = Vector2(1022, 100)
	q.size = Vector2(34, 46)
	var e := _small(_button(_page, "E", func(): _swap()), 16)
	e.position = Vector2(1550, 100)
	e.size = Vector2(34, 46)
	var i := 0
	for g in [["male", "EXPLORER 01 (Male)"], ["female", "EXPLORER 02 (Female)"]]:
		var b := _small(_button(_page, g[1], func(): set_gender(g[0])), 16)
		b.icon = _icon("_explorer_%s" % g[0][0])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 40)
		b.position = Vector2(1062 + i * 244, 98)
		b.size = Vector2(238, 50)
		_who[g[0]] = b
		i += 1

func _build_loadout() -> void:
	_panel(_page, Rect2(10, 100, 876, 752))
	_label(_page, "CHARACTER EQUIP & LOADOUT", Vector2(34, 112), 22, Color.WHITE)
	var bar := HBoxContainer.new()
	bar.position = Vector2(34, 150)
	bar.add_theme_constant_override("separation", 6)
	_page.add_child(bar)
	for name in VIEWS:
		_small(_button(bar, name, func(): _set_view(name)), 14).custom_minimum_size = Vector2(70, 30)
	var off := _small(_button(_page, "Take everything off", func(): _take_all_off()), 14)
	off.position = Vector2(680, 150)
	off.size = Vector2(182, 30)

	var v := _viewport(_page)
	_view_box = v[0]
	_view_box.position = Vector2(244, 188)
	_view_box.size = Vector2(404, 540)
	_view_box.gui_input.connect(_view_input)
	_sv = v[1]
	_sv.transparent_bg = true
	_build_stage(_sv)
	_turn = Node3D.new()
	_sv.add_child(_turn)
	_cam = Camera3D.new()
	_cam.fov = 35.0
	_sv.add_child(_cam)

	_lines = Control.new()
	_lines.size = PAGE
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	_page.add_child(_lines)

	for d in SLOT_TILES:
		_slot_tiles[d[0]] = _slot_tile(d[0], d[1], Rect2(d[2], d[3], d[4], 76), true)
	var i := 0
	for d in SMALL_TILES:
		_slot_tiles[d[0]] = _slot_tile(d[0], d[1], Rect2(32 + i * 105, 734, 99, 66), false)
		i += 1
	_label(_page, "ARMOR  —      •      CORE RESIST  —      •      SPEED  —      •      RAD SHIELD  —", Vector2(200, 815), 17, CyberDraw.DIM)

func _slot_tile(slot: String, title: String, r: Rect2, big: bool) -> Dictionary:
	var b := _small(_button(_page, "", func(): _set_filter("slot:" + slot)))
	b.position = r.position
	b.size = r.size
	b.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and worn.has(slot):
			_slot_off(slot))
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.position = Vector2(6, 8) if big else Vector2(36, 18)
	pic.size = Vector2(60, 60) if big else Vector2(40, 44)
	b.add_child(pic)
	var name: Label = null
	if big:
		_label(b, title.to_upper(), Vector2(72, 10), 12, CyberDraw.ACCENT, r.size.x - 78)
		name = _label(b, "", Vector2(72, 32), 14, CyberDraw.TEXT, r.size.x - 78)
		name.size = Vector2(r.size.x - 76, 40)
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name.add_theme_constant_override("line_spacing", -3)
		name.max_lines_visible = 2
	else:
		_label(b, title.to_upper(), Vector2(8, 2), 11, CyberDraw.ACCENT, r.size.x - 12)
	return {"button": b, "pic": pic, "name": name}

func _slot_off(slot: String) -> void:
	if slot == "back" and bag_locked():
		_say_locked()
		return
	worn.erase(slot)
	_refresh()

# The glowing round platform and the lights around the character.
func _build_stage(sv: SubViewport) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.72, 0.92)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	sv.add_child(we)
	for d in [[Vector3(-40, 30, 0), 1.0, Color(1.0, 0.93, 0.85), true], [Vector3(-15, -130, 0), 0.6, Color(0.35, 0.85, 1.0), false]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = d[0]
		l.light_energy = d[1]
		l.light_color = d[2]
		l.shadow_enabled = d[3]
		sv.add_child(l)
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.43
	cyl.bottom_radius = 0.48
	cyl.height = 0.07
	cyl.radial_segments = 72
	base.mesh = cyl
	base.position.y = -0.04
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.08, 0.13, 0.18)
	metal.metallic = 0.7
	metal.roughness = 0.35
	base.material_override = metal
	sv.add_child(base)
	for ring in [[0.415, 0.432, 0.0], [0.30, 0.307, 0.0], [0.492, 0.502, -0.07]]:
		var m := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = ring[0]
		tor.outer_radius = ring[1]
		tor.rings = 96
		m.mesh = tor
		m.position.y = ring[2]
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = CyberDraw.ACCENT
		m.material_override = glow
		sv.add_child(m)

# Leader lines from each slot tile to its place on the body, in the full view.
func _draw_lines() -> void:
	if _cam == null or _view != "Full":
		return
	var scale_by: Vector2 = _view_box.size / Vector2(_sv.size)
	var turn := Basis(Vector3.UP, _turn.rotation.y)
	for d in SLOT_TILES:
		var to: Vector2 = _view_box.position + _cam.unproject_position(turn * (d[6] as Vector3)) * scale_by
		var from := Vector2(d[2] + d[4] if d[5] == 1 else d[2], d[3] + 38)
		var bend := Vector2(from.x + 26 * d[5], from.y)
		var col := Color(CyberDraw.ACCENT, 0.75 if worn.has(d[0]) else 0.32)
		_lines.draw_polyline(PackedVector2Array([from, bend, to]), col, 1.4, true)
		_lines.draw_circle(to, 3.0, col)

func _build_collection() -> void:
	_panel(_page, Rect2(896, 156, 694, 696))
	_label(_page, "INVENTORY & COLLECTION", Vector2(920, 168), 22, Color.WHITE)
	_tabs = HBoxContainer.new()
	_tabs.position = Vector2(916, 206)
	_tabs.add_theme_constant_override("separation", 6)
	_page.add_child(_tabs)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(912, 248)
	scroll.size = Vector2(668, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_page.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_grid)
	_empty = _label(_page, "Nothing here yet for this body.", Vector2(930, 270), 17, CyberDraw.DIM)
	_bag_label = _label(_page, "", Vector2(920, 680), 17, Color.WHITE)
	_bag_grid = GridContainer.new()
	_bag_grid.columns = 9
	_bag_grid.position = Vector2(916, 710)
	_bag_grid.add_theme_constant_override("h_separation", 6)
	_bag_grid.add_theme_constant_override("v_separation", 6)
	_page.add_child(_bag_grid)

	_tip = PanelContainer.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_theme_stylebox_override("panel", UITheme._box(Color(0.02, 0.06, 0.09, 0.97), CyberDraw.ACCENT, 1))
	_tip_text = Label.new()
	_tip_text.add_theme_font_size_override("font_size", 15)
	_tip.add_child(_tip_text)
	_tip.visible = false
	_page.add_child(_tip)

func _build_bottom() -> void:
	_panel(_page, Rect2(10, 858, 1580, 36))
	var back := _small(_button(_page, "[ESC] Back to the chests", func(): _show_yard()), 14)
	back.position = Vector2(20, 862)
	back.size = Vector2(230, 28)
	_label(_page, "[LMB] Equip / Select      [Shift+LMB] Store      [RMB] Inspect (on a slot: take off)      [Q / E] Swap Character      [F] Sort Inventory      Drag: rotate      Wheel: zoom", Vector2(280, 866), 14, CyberDraw.DIM)

func _view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_drag = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam.position.z = max(_cam.position.z - 0.15, 0.6)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam.position.z = min(_cam.position.z + 0.15, 4.5)
	elif event is InputEventMouseMotion and _drag:
		_yaw += event.relative.x * 0.01

func _set_view(name: String) -> void:
	_view = name
	_cam.position = Vector3(0, VIEWS[name][0] + 0.05, VIEWS[name][1])
	_cam.rotation = Vector3(-atan2(0.05, VIEWS[name][1]), 0, 0)

# Which view shows a slot best (right click on an item).
func _view_for(slot: String) -> String:
	if slot in ["head", "eyewear", "face", "neck"]: return "Head"
	if slot in ["shirt", "outer_torso", "torso_armor", "back", "belt", "arm_armor"]: return "Torso"
	if slot in ["gloves", "ring", "wrist"]: return "Hands"
	if slot in ["pants", "outer_legs", "leg_armor", "underwear_bottom"]: return "Legs"
	if slot in ["footwear", "socks"]: return "Feet"
	return "Full"

func _show_yard() -> void:
	_open = -1
	_drag = false
	_hover = {}
	_tip.visible = false
	_open_ui.visible = false
	_yard_ui.visible = true
	_select(_sel)

func open_chest(i: int) -> void:
	_open = i
	_sel = i
	_filter = "chest"
	_yard_ui.visible = false
	_open_ui.visible = true
	_set_view("Full")
	if _body == null:
		set_gender(gender)
	else:
		_fill()

func set_gender(g: String) -> void:
	gender = g
	for slot in worn.keys():
		if not worn[slot]["files"].has(gender):
			worn.erase(slot)
	_body = _model("base_%s.glb.gz" % gender[0])
	if _body != null:
		ModelUtil._prepare(_body)      # skin sits just under the clothes, same as the game bodies
	for k in _who:
		_who[k].add_theme_stylebox_override("normal", UITheme._box(Color(0.07, 0.26, 0.36, 0.98) if k == gender else Color(0.03, 0.09, 0.13, 0.92), CyberDraw.GOLD if k == gender else Color(CyberDraw.ACCENT, 0.45), 2 if k == gender else 1))
	_refresh()
	if _open >= 0:
		_fill()

func _swap() -> void:
	set_gender("male" if gender == "female" else "female")

func _group(it: Dictionary) -> String:
	var slot: String = it["slot"]
	var title: String = str(it["name"]).to_lower()
	if slot in ["torso_armor", "arm_armor", "leg_armor"] or (slot == "head" and (title.contains("helmet") or title.contains("hard hat"))):
		return "Armor"
	if slot in ["shirt", "pants", "outer_torso", "outer_legs", "full_body", "footwear", "socks", "gloves", "underwear_top", "underwear_bottom"]:
		return "Clothing"
	return "Accessories"

func _themed(it: Dictionary) -> bool:
	var cat: String = str(it.get("category", ""))
	return cat.begins_with("Alluring") or cat.begins_with("Beach") or str(it["name"]).contains("Cat Ear")

func _passes(it: Dictionary) -> bool:
	if _filter == "All":
		return true
	if _filter == "chest":
		return it in _chests[_open]["list"]
	if _filter.begins_with("slot:"):
		var slot := _filter.substr(5).replace("ring_2", "ring")
		return it["slot"] == slot or (slot == "shirt" and it["slot"] == "full_body")
	if _filter == "Cosplay / Themed":
		return _themed(it)
	return _group(it) == _filter

func _set_filter(f: String) -> void:
	_filter = f
	_fill()

func _fill_tabs() -> void:
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	var names: Array = []
	if _filter.begins_with("slot:"):
		for d in SLOT_TILES + SMALL_TILES:
			if d[0] == _filter.substr(5):
				names.append([_filter, "Slot: " + str(d[1])])
	else:
		names.append(["chest", str(_chests[_open]["name"])])
	for f in FILTERS:
		names.append([f, f])
	for n in names:
		var b := _small(_button(_tabs, str(n[1]).to_upper(), func(): _set_filter(n[0])), 13)
		if n[0] == _filter:
			b.add_theme_stylebox_override("normal", UITheme._box(Color(0.07, 0.26, 0.36, 0.98), CyberDraw.ACCENT, 2))

func _fill() -> void:
	if _open < 0:
		return
	_fill_tabs()
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_buttons.clear()
	_hover = {}
	_tip.visible = false
	var list: Array = items.filter(func(it): return it["files"].has(gender) and _passes(it))
	match SORTS[_sort]:
		"name": list.sort_custom(func(a, b): return str(a["name"]) < str(b["name"]))
		"weight": list.sort_custom(func(a, b): return [float(a["weight_lb"]), a["name"]] < [float(b["weight_lb"]), b["name"]])
		_: list.sort_custom(func(a, b): return [a["slot"], a["name"]] < [b["slot"], b["name"]])
	_empty.visible = list.is_empty()
	for it in list:
		_buttons[it["id"]] = _tile(it)
	_mark()
	if GameSettings.pad_mode and _grid.get_child_count() > 0:
		(_grid.get_child(0) as Control).grab_focus.call_deferred()

func _tile(it: Dictionary) -> Button:
	var b := _small(_button(_grid, "", func():
		if Input.is_key_pressed(KEY_SHIFT):
			store(it)
		else:
			toggle(it)))
	b.custom_minimum_size = Vector2(126, 130)
	var pic := TextureRect.new()
	pic.texture = _icon(it["id"])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.position = Vector2(19, 4)
	pic.size = Vector2(88, 80)
	b.add_child(pic)
	var name := _label(b, it["name"], Vector2(5, 87), 12, CyberDraw.TEXT, 116)
	name.size = Vector2(116, 40)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.add_theme_constant_override("line_spacing", -3)
	name.max_lines_visible = 2
	_label(b, "", Vector2(6, 3), 12, CyberDraw.GOLD).name = "On"
	b.mouse_entered.connect(func(): _show_tip(it, b))
	b.focus_entered.connect(func(): _show_tip(it, b))
	b.mouse_exited.connect(func(): _hide_tip(it))
	b.focus_exited.connect(func(): _hide_tip(it))
	b.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			_set_view(_view_for(it["slot"]))
		elif ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_X:
			store(it))
	return b

func _show_tip(it: Dictionary, b: Control) -> void:
	_hover = it
	var on := _slot_of(it) != ""
	var who := "Explorer 01" if gender == "male" else "Explorer 02"
	var text := "%s\n%s\nWeight: %s lb%s\n\n[LMB] %s %s\n[Shift+LMB] Store in inventory\n[RMB] Inspect" % [it["name"], it.get("category", ""), str(it["weight_lb"]), "\nStand-in model, not final" if it["status"] == "close" else "", "Take off from" if on else "Equip to", who]
	_tip_text.text = text
	_tip.visible = true
	_tip.reset_size()
	var at: Vector2 = (b.global_position - _page.global_position) / _page.scale
	var size: Vector2 = _tip.get_combined_minimum_size()
	var x: float = at.x + 132.0
	if x + size.x > PAGE.x - 10.0:
		x = at.x - size.x - 6.0
	_tip.position = Vector2(x, clampf(at.y, 250.0, PAGE.y - size.y - 50.0))

func _hide_tip(it: Dictionary) -> void:
	if _hover.get("id", "") == it["id"]:
		_hover = {}
		_tip.visible = false

func _mark() -> void:
	for it in items:
		if _buttons.has(it["id"]):
			var on := _slot_of(it) != ""
			var b: Button = _buttons[it["id"]]
			(b.get_node("On") as Label).text = "EQUIPPED" if on else ("STORED" if it in stored else "")
			b.add_theme_stylebox_override("normal", UITheme._box(Color(0.07, 0.22, 0.30, 0.96) if on else Color(0.03, 0.09, 0.13, 0.92), CyberDraw.GOLD if on else Color(CyberDraw.ACCENT, 0.45), 2 if on else 1))
	for slot in _slot_tiles:
		var tile: Dictionary = _slot_tiles[slot]
		var it: Dictionary = worn.get(slot, {})
		if it.is_empty() and slot == "shirt":
			it = worn.get("full_body", {})      # a full outfit sits in the chest slot
		tile["pic"].texture = _icon(it["id"]) if not it.is_empty() else null
		if tile["name"] != null:
			tile["name"].text = str(it["name"]) if not it.is_empty() else "Empty"
			tile["name"].add_theme_color_override("font_color", CyberDraw.TEXT if not it.is_empty() else CyberDraw.DIM)

# Rings, everything in the Neckwear slot, and watches go in their slots and count toward weight, but are not drawn on the body.
func _shows(it: Dictionary) -> bool:
	# Larger wrist gear, such as the field terminal, is drawn even though it uses the watch slot.
	if it.get("show", false):
		return true
	if it.get("no_show", false):
		return false
	if it["slot"] == "shirt" and _jacket_on():
		return false
	return it["slot"] not in ["ring", "wrist", "neck"]

# A jacket hides the shirt under it (Mitchell, 2026-12-28). The shirt stays equipped and still counts. Every jacket brings its own
# undershirt, so nothing is left bare. Cloaks, mantles and ponchos have no body of their own, so the shirt still shows under them.
func _jacket_on() -> bool:
	if not worn.has("outer_torso"):
		return false
	var coat := _model(worn["outer_torso"]["files"][gender])
	return coat != null and coat.find_children("*", "MeshInstance3D", true, false).any(func(m): return String(m.name).begins_with("Top"))

# The slot an item is in right now ("" if it is not worn). Rings have two places.
func _slot_of(it: Dictionary) -> String:
	for slot in ([it["slot"], "ring_2"] if it["slot"] == "ring" else [it["slot"]]):
		if worn.get(slot, {}).get("id", "") == it["id"]:
			return slot
	return ""

# One item per slot, two rings. A full outfit replaces the separate top, pants and jacket, and the other way around.
func toggle(it: Dictionary) -> void:
	var slot: String = it["slot"]
	var now := _slot_of(it)
	# A backpack with anything in it stays on. That also rules out changing to another backpack.
	if it["slot"] == "back" and bag_locked():
		_say_locked()
		return
	if now != "":
		worn.erase(now)
	else:
		stored.erase(it)      # equipping something from the inventory takes it out of its slot
		if slot == "ring" and worn.has("ring") and not worn.has("ring_2"):
			slot = "ring_2"
		var covered := ["shirt", "pants", "outer_torso", "outer_legs"]
		if slot == "full_body":
			for s in covered:
				worn.erase(s)
		elif slot in covered:
			worn.erase("full_body")
		# A closed helmet covers the face, so it cannot be worn with a mask or eyewear.
		if slot == "head" and it.get("closed", false):
			worn.erase("eyewear")
			worn.erase("face")
			if worn.has("neck") and worn["neck"].get("collar", false):
				worn.erase("neck")
		elif (slot in ["eyewear", "face"] or it.get("collar", false)) and worn.has("head") and worn["head"].get("closed", false):
			worn.erase("head")
		worn[slot] = it
	_refresh()
	if now == "" and marks_you(it):
		_faction_note(it["faction"])
	if not _hover.is_empty() and _buttons.has(_hover["id"]):
		_show_tip(_hover, _buttons[_hover["id"]])

# Only gear people can recognize, by its emblem, stripes or rank marks, changes how other factions see you.
# Plain faction gear ("unmarked" in items.json) and shared duty gear never do.
static func marks_you(it: Dictionary) -> bool:
	return it.has("faction") and not it.get("unmarked", false)

# A small notice when a piece of faction gear goes on.
var _note: PanelContainer
func _faction_note(faction: String) -> void:
	if is_instance_valid(_note):
		_note.queue_free()
	_note = PanelContainer.new()
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text := Label.new()
	text.text = "%s gear equipped. Other factions may treat you as one of them." % faction
	text.add_theme_font_size_override("font_size", 18)
	text.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
	_note.add_child(text)
	_page.add_child(_note)
	_note.position = Vector2(916, 786)
	var fade := _note.create_tween()
	fade.tween_interval(4.0)
	fade.tween_property(_note, "modulate:a", 0.0, 0.6)
	fade.tween_callback(_note.queue_free)

func _refresh() -> void:
	if _body == null:
		return
	for n in _nodes.values():
		n.visible = false
	_body.visible = true
	var total := 0.0
	for slot in worn:
		var it: Dictionary = worn[slot]
		if _shows(it):
			var m := _model(it["files"][gender])
			if m != null:
				m.visible = true
		total += float(it["weight_lb"])
	for it in stored:
		total += float(it["weight_lb"])
	# Leg armor is hidden under wide designer jeans. It stays equipped and still counts.
	if worn.has("leg_armor") and worn.has("pants") and worn["pants"].get("designer", false):
		var guard := _model(worn["leg_armor"]["files"][gender])
		if guard != null:
			guard.visible = false
	# A hat on the male body brings its own hair, fitted under it, so the loose base hair is hidden.
	var hat_has_hair := false
	if worn.has("head"):
		var hat := _model(worn["head"]["files"].get(gender, ""))
		if hat != null:
			for m in hat.find_children("*", "MeshInstance3D", true, false):
				if String(m.name).to_lower().begins_with("hair"):
					hat_has_hair = true
	for m in _body.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).to_lower().begins_with("hair"):
			m.visible = not hat_has_hair and not (worn.has("head") and worn["head"].get("hides_hair", false)) \
				and not (worn.has("full_body") and not worn.has("head") and worn["full_body"].get("hides_hair", false))
	# A costume brings its own hood, mask, shoes and gloves. Each steps aside when something else is worn there.
	for slot in ["full_body", "torso_armor", "outer_torso"]:
		if not worn.has(slot):
			continue
		var costume := _model(worn[slot]["files"].get(gender, ""))
		if costume == null:
			continue
		var closed: bool = worn.has("head") and worn["head"].get("closed", false)
		for m in costume.find_children("*", "MeshInstance3D", true, false):
			var part := String(m.name)
			if part.begins_with("SetHead"):
				m.visible = not worn.has("head")
			elif part.begins_with("SetFace") or part.begins_with("EvclPlague"):
				m.visible = not (worn.has("face") or worn.has("eyewear") or closed)
			elif slot == "full_body" and (part.begins_with("Shoe") or part.begins_with("SetFeet") or part.begins_with("Paint")):
				m.visible = not worn.has("footwear")
			elif slot == "full_body" and (part.begins_with("Glove") or part.begins_with("SetHands")):
				m.visible = not worn.has("gloves")
	# Underwear is hidden where clothing covers it, so it cannot poke through. A shirt or full outfit hides the bra,
	# and pants hide the briefs. Swimwear and long johns are ordinary clothes.
	var shirt_on := worn.has("shirt") or worn.has("full_body")
	# Most jackets and vests bring their own undershirt, which counts as a shirt. Plate carriers do not.
	for slot in ["outer_torso", "torso_armor"]:
		if worn.has(slot):
			var layer_model := _model(worn[slot]["files"][gender])
			if layer_model != null and layer_model.find_children("*", "MeshInstance3D", true, false).any(func(m): return String(m.name).begins_with("Top")):
				shirt_on = true
	# Pants, coveralls and full outfits hide the briefs. Skirts do not, so there is always something under them.
	var legs_on := worn.has("full_body") or worn.has("outer_legs") or (worn.has("pants") and not str(worn["pants"]["name"]).to_lower().contains("skirt"))
	# A bikini top is hidden under a jacket or vest that brings its own undershirt.
	if worn.has("shirt") and str(worn["shirt"]["name"]).contains("Bikini"):
		for slot in ["outer_torso", "torso_armor"]:
			if worn.has(slot):
				var over := _model(worn[slot]["files"][gender])
				if over != null and over.find_children("*", "MeshInstance3D", true, false).any(func(m): return String(m.name).begins_with("Top")):
					_model(worn["shirt"]["files"][gender]).visible = false
	for m in _body.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name).to_lower()
		if n.begins_with("basetop"):
			m.visible = not shirt_on
		elif n.begins_with("basebottom"):
			m.visible = not legs_on
		elif n.begins_with("graphic"):
			m.visible = false      # a chest print left on the starting body; it showed through shirts as two dots
	_arms()
	_unlayer()
	_tuck()
	_layer()
	_weight.text = "%s / %d lb" % [str(snappedf(total, 0.1)), int(WEIGHT_LIMIT)]
	_weight.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if total > WEIGHT_LIMIT else CyberDraw.TEXT)
	_fill_bag()
	_mark()

func inventory_slots() -> int:
	return int(worn["back"].get("bag_slots", NO_BAG_SLOTS)) if worn.has("back") else NO_BAG_SLOTS

func bag_locked() -> bool:
	return worn.has("back") and not stored.is_empty()

func _say_locked() -> void:
	_say("Empty the backpack before taking it off.")

func _say(text: String) -> void:
	_bag_label.text = text
	_bag_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))

# Put an item in the next free inventory slot. Worn items and backpacks cannot be stored.
func store(it: Dictionary) -> void:
	if it["slot"] == "back":
		_say("A backpack cannot be stored in an inventory slot.")
	elif _slot_of(it) != "":
		_say("Take it off before storing it.")
	elif it in stored:
		_say("That item is already stored.")
	elif stored.size() >= inventory_slots():
		_say("No free inventory slots.")
	else:
		stored.append(it)
		_refresh()

func take_out(it: Dictionary) -> void:
	stored.erase(it)
	_refresh()

func _take_all_off() -> void:
	var bag: Dictionary = worn.get("back", {})
	var keep := bag_locked()
	worn.clear()
	if keep:
		worn["back"] = bag
	_refresh()
	if keep:
		_say_locked()

# One box per slot the character can carry right now. Click a filled box to take the item out.
func _fill_bag() -> void:
	var count := inventory_slots()
	var bag: String = str(worn["back"]["name"]) if worn.has("back") else "no backpack"
	_bag_label.text = "INVENTORY SLOTS: %d  (%s)" % [count, bag]
	_bag_label.add_theme_color_override("font_color", Color.WHITE)
	for c in _bag_grid.get_children():
		_bag_grid.remove_child(c)
		c.queue_free()
	for i in count:
		var box := Button.new()
		box.custom_minimum_size = Vector2(68, 62)
		var look: StyleBox = UITheme._box(Color(0.03, 0.10, 0.15, 0.95), CyberDraw.ACCENT, 1)
		for state in ["normal", "hover", "pressed", "disabled"]:
			box.add_theme_stylebox_override(state, look)
		if i < stored.size():
			var it: Dictionary = stored[i]
			box.icon = _icon(it["id"])
			box.expand_icon = true
			box.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.tooltip_text = "%s\nClick to take out" % it["name"]
			box.pressed.connect(func(): take_out(it))
		else:
			box.disabled = true
			box.focus_mode = Control.FOCUS_NONE
		_bag_grid.add_child(box)

# Forearm armor goes where the combat wraps, the impact glove cuffs and the field terminal sit, so those are
# put away while it is worn. The hands of the gloves stay. Parts of one colour are merged into one mesh, so
# the glove add-ons are cut by where they are along the arm (the model is built with the arms out to the sides).
const HAND_LENGTH := 0.175      # meters from the fingertips back to just past the wrist
func _arms() -> void:
	var armored: bool = worn.has("arm_armor") and not worn["arm_armor"].get("shoulders_only", false)
	if worn.has("gloves"):
		var gloves := _model(worn["gloves"]["files"][gender])
		if gloves != null:
			var meshes := gloves.find_children("*", "MeshInstance3D", true, false)
			var tip := 0.0
			for m in meshes:
				var whole: Mesh = m.get_meta("glove_whole") if m.has_meta("glove_whole") else m.mesh
				var box: AABB = whole.get_aabb()      # a single glove has everything on one side of the body
				tip = maxf(tip, maxf(absf(box.position.x), absf(box.end.x)))
			for m in meshes:
				if String(m.name).begins_with("Evcl"):
					_cut_arm(m, tip - HAND_LENGTH if armored else 0.0)
	if armored and worn.has("wrist") and _shows(worn["wrist"]):
		var watch := _model(worn["wrist"]["files"][gender])
		if watch != null:
			watch.visible = false

# Show only the triangles farther out from the middle of the body than the given distance.
func _cut_arm(mi: MeshInstance3D, from: float) -> void:
	if not mi.has_meta("glove_whole"):
		if from <= 0.0:
			return
		mi.set_meta("glove_whole", mi.mesh)
	var whole: ArrayMesh = mi.get_meta("glove_whole")
	mi.visible = true
	if from <= 0.0:
		mi.mesh = whole
		return
	var out := ArrayMesh.new()
	for s in whole.get_surface_count():
		var arrays := whole.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var kept := PackedInt32Array()
		for i in range(0, index.size(), 3):
			if absf(v[index[i]].x + v[index[i + 1]].x + v[index[i + 2]].x) / 3.0 >= from:
				kept.append_array([index[i], index[i + 1], index[i + 2]])
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, whole.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(out.get_surface_count() - 1, whole.surface_get_material(s))
	if out.get_surface_count() == 0:
		mi.visible = false
	else:
		mi.mesh = out

# Slim or form-fitting long pants tuck into any footwear taller than the ankle. Every other long pant leg
# covers the tall part of the shoe. Low shoes, shorts and skirts are left as they are.
const ANKLE := 0.125        # meters: footwear is cut here when pants cover it
func _tuck() -> void:
	for it in worn.values():
		if it["slot"] in ["pants", "outer_legs", "full_body", "footwear"]:
			var model := _model(it["files"][gender])
			if model != null:
				for m in model.find_children("*", "MeshInstance3D", true, false):
					_cut(m, -INF, INF)
	if not worn.has("footwear") or float(worn["footwear"].get("top", 0.0)) <= 0.0:
		return
	var long_pants: Array = []
	for slot in ["pants", "outer_legs", "full_body"]:
		if worn.has(slot) and worn[slot].get("long", false):
			long_pants.append(worn[slot])
	if long_pants.is_empty():
		return
	if long_pants.all(func(p): return p.get("slim", false)):
		var line: float = float(worn["footwear"]["top"]) - 0.03
		for p in long_pants:
			for m in _model(p["files"][gender]).find_children("*", "MeshInstance3D", true, false):
				_cut(m, line, INF)
	else:
		for m in _model(worn["footwear"]["files"][gender]).find_children("*", "MeshInstance3D", true, false):
			_cut(m, -INF, ANKLE)

# Show only the triangles whose middle is between two heights (as the model was built, standing).
func _cut(mi: MeshInstance3D, low: float, high: float) -> void:
	if not mi.has_meta("whole"):
		if low == -INF and high == INF:
			return
		mi.set_meta("whole", mi.mesh)
	var whole: ArrayMesh = mi.get_meta("whole")
	if low == -INF and high == INF:
		mi.mesh = whole
		return
	var out := ArrayMesh.new()
	var mats: Array = []
	for s in whole.get_surface_count():
		var arrays := whole.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var kept := PackedInt32Array()
		for i in range(0, index.size(), 3):
			var mid := (v[index[i]].y + v[index[i + 1]].y + v[index[i + 2]].y) / 3.0
			if mid >= low and mid <= high:
				kept.append_array([index[i], index[i + 1], index[i + 2]])
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, whole.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		mats.append(whole.surface_get_material(s))
	for s in mats.size():
		out.surface_set_material(s, mats[s])
	mi.mesh = out

# Outer pieces are built to sit on the bare body. When something is worn under them they are lifted by its
# thickness, so straps, capes, vests and over-trousers lie on top of the clothes instead of sinking into them.
const LAYERS := ["pants", "shirt", "full_body", "outer_legs", "torso_armor", "outer_torso", "belt", "arm_armor", "wrist", "shoulder_lamp", "back"]
const LIFTED := ["outer_legs", "torso_armor", "outer_torso", "belt", "arm_armor", "wrist", "shoulder_lamp", "back"]
const CELL := 0.03
var _lifted: Array = []      # meshes swapped for a lifted copy
var _lift_cache := {}        # mesh + what is under it -> lifted copy

func _unlayer() -> void:
	for mi in _lifted:
		if is_instance_valid(mi):
			mi.mesh = mi.get_meta("flat")
	_lifted.clear()

func _key(p: Vector3) -> Vector3i:
	return Vector3i((p / CELL).floor())

func _nearest(p: Vector3, grid: Dictionary, pts: PackedVector3Array, reach: int) -> int:
	var c := _key(p)
	var best := -1
	var far := 1e9
	for r in range(1, reach + 1):
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				for z in range(-r, r + 1):
					if r > 1 and maxi(absi(x), maxi(absi(y), absi(z))) < r:
						continue
					for i in grid.get(c + Vector3i(x, y, z), []):
						var d := p.distance_squared_to(pts[i])
						if d < far:
							far = d
							best = i
		if best >= 0:
			break
	return best

# Chest armor normally goes under a jacket. Armor marked "over_jacket" (the faction plates) is strapped on top of it.
func _order() -> Array:
	var order: Array = LAYERS.duplicate()
	if worn.has("torso_armor") and worn["torso_armor"].get("over_jacket", false):
		order.erase("torso_armor")
		order.insert(order.find("outer_torso") + 1, "torso_armor")
	return order

# Stiff pieces: every part named EvclSolid<letter> moves the same way, straight out from the body, until the whole piece
# clears the clothes below it. F front, B back, L and R shoulders, T right thigh.
const SOLID_WAY := {"F": Vector3(0, 0, 1), "B": Vector3(0, 0, -1), "L": Vector3(0.5, 0.86, 0), "R": Vector3(-0.5, 0.86, 0)}
const SOLID_CELL := 0.02
var _solid := {}             # letter -> how far this piece has to move out
func _solid_shift(coat: bool, meshes: Array, under: PackedVector3Array, pts: PackedVector3Array, nrm: PackedVector3Array, grid: Dictionary, thick: PackedFloat32Array) -> void:
	_solid.clear()
	for letter in SOLID_WAY:
		var parts := meshes.filter(func(m): return String(m.name).begins_with("EvclSolid" + letter))
		if parts.is_empty():
			continue
		if letter in ["L", "R"]:
			# shoulder plates are shaped for the arm hanging down, so they follow the thickness of the cloth on the shoulder
			var box: AABB = parts[0].get_aabb()
			for m in parts:
				box = box.merge(m.get_aabb())
			_solid[letter] = _even_move(box.get_center(), grid, pts, nrm, thick)
			continue
		var way: Vector3 = (SOLID_WAY[letter] as Vector3).normalized()
		var a := way.cross(Vector3(0, 0, 1) if absf(way.z) < 0.5 else Vector3(0, 1, 0)).normalized()
		var b := way.cross(a)
		var inner := {}        # cell -> how far out the inside of the piece is there
		for m in parts:
			for s in m.mesh.get_surface_count():
				for v in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var q := Vector2i((Vector2(v.dot(a), v.dot(b)) / SOLID_CELL).floor())
					inner[q] = minf(inner.get(q, INF), v.dot(way))
		var need := 0.0
		for v in under:
			var q := Vector2i((Vector2(v.dot(a), v.dot(b)) / SOLID_CELL).floor())
			if inner.has(q):
				var gap: float = v.dot(way) - inner[q]
				if gap < 0.07:           # farther than this is the far side of the sleeve or collar, not cloth under the plate
					need = maxf(need, gap + 0.002)
		_solid[letter] = way * need
	# Small stiff pieces (EvclSolidP0 to P9: badges, pockets) each follow the cloth right where they sit.
	for n in 10:
		var bits := meshes.filter(func(m): return String(m.name).begins_with("EvclSolidP%d" % n))
		if not bits.is_empty():
			var spot: AABB = bits[0].get_aabb()
			for m in bits:
				spot = spot.merge(m.get_aabb())
			_solid["P%d" % n] = _even_move(spot.get_center(), grid, pts, nrm, thick)
			if coat and not _clear.is_empty() and _clear_weight(spot.get_center()) > 0.5:
				var most := 0.0
				for q in 9:      # the farthest out that the cloth moves under any part of it
					var at := Vector3(lerpf(spot.position.x, spot.end.x, (q % 3) * 0.5), lerpf(spot.position.y, spot.end.y, (q / 3) * 0.5), spot.get_center().z)
					most = maxf(most, absf(_clear_move(at).z))
				_solid["P%d" % n] = Vector3(0, 0, most * signf(spot.get_center().z - _clear["mid"]))

# How far the front and back of a jacket have to move to clear the clothes under it, measured from the clothes themselves on a
# half-inch grid and then smoothed, so the cloth stays flat across the hollow of the chest and a thick hood or hoodie stays inside.
const CLEAR_CELL := 0.0125
var _clear := {}             # "front" and "back": cell -> move, "mid": depth of the middle of the body, "top": height of the shoulders

func _sheet(verts: PackedVector3Array, idx: PackedInt32Array, mid: float, front: Dictionary, back: Dictionary, outside: bool) -> void:
	for t in range(0, idx.size(), 3):
		var a := verts[idx[t]]
		var b := verts[idx[t + 1]]
		var c := verts[idx[t + 2]]
		if minf(absf(a.x), minf(absf(b.x), absf(c.x))) > 0.22:
			continue
		var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / (CLEAR_CELL * 0.8)), 1, 8)
		for i in n + 1:
			for j in n + 1 - i:
				var p := (a * i + b * j + c * (n - i - j)) / n
				var q := Vector2i((Vector2(p.x, p.y) / CLEAR_CELL).floor())
				var map := front if p.z > mid else back
				var far := absf(p.z - mid)
				if outside:
					map[q] = maxf(map.get(q, 0.0), far)
				else:
					map[q] = minf(map.get(q, INF), far)

func _clear_field(meshes: Array, under: Array, pts: PackedVector3Array) -> void:
	_clear.clear()
	var top := 0.0
	var mid := 0.0
	var many := 0
	for p in pts:
		if absf(p.x) > 0.10 and absf(p.x) < 0.14:
			top = maxf(top, p.y)
	for p in pts:
		if absf(p.x) < 0.14 and p.y < top - 0.08 and p.y > top - 0.40:
			mid += p.z
			many += 1
	if many == 0:
		return
	mid /= many
	var low := [{}, {}]
	var own := [{}, {}]
	for u in under:
		_sheet(u[0], u[1], mid, low[0], low[1], true)
	for m in meshes:
		if String(m.name).begins_with("Top") and not String(m.name).begins_with("TopUnder") and not String(m.name).begins_with("TopCollar"):
			for s in m.mesh.get_surface_count():
				var a: Array = m.mesh.surface_get_arrays(s)
				_sheet(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], mid, own[0], own[1], false)
	var out := {"mid": mid, "top": top}
	for side in 2:
		var need := {}
		for q in own[side]:
			var h: float = low[side].get(q, 0.0)
			need[q] = clampf(h + 0.004 - own[side][q], 0.0, 0.07) if h > 0.0 else 0.0
		for step in 5:        # two rounds take the largest neighbor, three take the average
			var next := {}
			for q in need:
				var best := 0.0
				var sum := 0.0
				var n := 0
				for x in range(-1, 2):
					for y in range(-1, 2):
						var o = need.get(q + Vector2i(x, y))
						if o != null:
							best = maxf(best, o)
							sum += o
							n += 1
				next[q] = best if step < 2 else sum / n
			need = next
		out["front" if side == 0 else "back"] = need
	_clear = out

func _clear_weight(p: Vector3) -> float:
	return smoothstep(0.19, 0.14, absf(p.x)) * smoothstep(_clear["top"] - 0.02, _clear["top"] - 0.08, p.y)

func _clear_move(p: Vector3) -> Vector3:
	var side := signf(p.z - _clear["mid"])
	var map: Dictionary = _clear["front"] if side > 0.0 else _clear["back"]
	var f := Vector2(p.x, p.y) / CLEAR_CELL - Vector2(0.5, 0.5)
	var c := Vector2i(f.floor())
	var e := f - Vector2(c)
	var sum := 0.0
	var all := 0.0
	for x in 2:
		for y in 2:
			var o = map.get(c + Vector2i(x, y))
			if o != null:
				var w := (e.x if x == 1 else 1.0 - e.x) * (e.y if y == 1 else 1.0 - e.y) + 0.001
				sum += o * w
				all += w
	return Vector3(0, 0, side * sum / all) if all > 0.0 else Vector3.ZERO

func _layer() -> void:
	var order := _order()
	var over := LIFTED.filter(func(slot): return worn.has(slot) and order.any(func(u): return worn.has(u) and order.find(u) < order.find(slot)))
	var below := PackedVector3Array()      # everything already worn under the current piece
	var sheets := []                       # the same as triangles: [points, order]
	if over.is_empty():
		return
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	for m in _body.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with("Skin"):
			for s in m.mesh.get_surface_count():
				var a: Array = m.mesh.surface_get_arrays(s)
				pts.append_array(a[Mesh.ARRAY_VERTEX])
				nrm.append_array(a[Mesh.ARRAY_NORMAL])
	var grid := {}
	for i in pts.size():
		var k := _key(pts[i])
		if not grid.has(k):
			grid[k] = []
		grid[k].append(i)
	var thick := PackedFloat32Array()     # how far the clothes stand off each skin point
	thick.resize(pts.size())
	for slot in order:
		if not worn.has(slot) or not _shows(worn[slot]):
			continue
		var model := _model(worn[slot]["files"][gender])
		if model == null:
			continue
		var meshes := model.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.visible)
		if slot in over:
			_clear.clear()
			if slot == "outer_torso":
				_clear_field(meshes, sheets, pts)
			_solid_shift(slot == "outer_torso", meshes, below, pts, nrm, grid, thick)
			for mi in meshes:
				_lift(mi, slot, pts, nrm, grid, thick)
		# this piece now counts as thickness for whatever goes over it (a pack bag does not)
		if slot == "back":
			continue
		var done := {}
		for mi in meshes:
			for s in mi.mesh.get_surface_count():
				var vs: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				if slot in ["shirt", "full_body", "outer_torso", "torso_armor"]:
					below.append_array(vs)
				if slot in ["pants", "shirt", "full_body", "torso_armor"]:
					sheets.append([vs, mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]])
				for v in vs:
					var q := Vector3i((v / 0.008).round())
					if done.has(q):
						continue
					done[q] = true
					var b := _nearest(v, grid, pts, 1)
					if b < 0:
						continue
					var h := (v - pts[b]).dot(nrm[b])
					if h <= thick[b] or h > 0.05:
						continue
					var c := _key(pts[b])
					for x in range(-1, 2):
						for y in range(-1, 2):
							for z in range(-1, 2):
								for i in grid.get(c + Vector3i(x, y, z), []):
									if thick[i] < h and pts[i].distance_squared_to(pts[b]) < 0.0007 and nrm[i].dot(nrm[b]) > 0.5:
										thick[i] = h

# Direction and distance are averaged over the skin within reach, weighted toward the closest.
const EVEN_REACH := 0.06
func _even_move(p: Vector3, grid: Dictionary, pts: PackedVector3Array, nrm: PackedVector3Array, thick: PackedFloat32Array, cap := 0.03) -> Vector3:
	var c := _key(p)
	var dir := Vector3.ZERO
	var sum := 0.0
	var high := 0.0
	for x in range(-2, 3):
		for y in range(-2, 3):
			for z in range(-2, 3):
				for i in grid.get(c + Vector3i(x, y, z), []):
					var w := 1.0 - p.distance_to(pts[i]) / EVEN_REACH
					if w <= 0.0:
						continue
					w *= w
					dir += nrm[i] * w
					if thick[i] > 0.0:
						high += thick[i] * w
						sum += w
	if sum <= 0.0 or dir == Vector3.ZERO:
		return Vector3.ZERO
	return dir.normalized() * (minf(high / sum, cap) + 0.004)

func _lift(mi: MeshInstance3D, slot: String, pts: PackedVector3Array, nrm: PackedVector3Array, grid: Dictionary, thick: PackedFloat32Array) -> void:
	var flat: ArrayMesh = mi.mesh
	var name := String(mi.name)
	# the bag of a pack, with its zips and buckles, moves back as one solid piece; its harness bends over the clothes
	var bag := name.begins_with("Pack") and not (name.begins_with("PackHarness") or name.begins_with("PackAdjuster") or name.begins_with("PackDRing"))
	var under: Array = []
	for u in _order():
		if worn.has(u) and u != "back":
			under.append(worn[u]["id"])
	var key := "%d %d %s" % [mi.get_instance_id(), flat.get_instance_id(), ",".join(under)]
	if _lift_cache.has(key):
		mi.set_meta("flat", flat)
		mi.mesh = _lift_cache[key]
		_lifted.append(mi)
		return
	# Sashes, belts, chest rigs and shoulder guards move out by the average of what is under them, so their
	# edges stay straight and their layers do not cross.
	var even := ["EvclLamp", "EvclBelt", "EvclPlate", "EvclVest", "EvclHarness", "EvclGuard", "EvclMantle", "EvclWrist", "PackHarnessEvcl", "EvclCoat", "EvclSuitLapel", "EvclSuitButtons", "EvclSuitCollar", "EvclSuitFlap"].any(func(p): return name.begins_with(p))
	var coat := slot == "outer_torso" and not _clear.is_empty()
	var jacket: bool = slot == "outer_torso" and name.begins_with("Top")
	var moves := {}
	var shift := 0.0
	if bag:
		for i in pts.size():
			if nrm[i].z < -0.7 and absf(pts[i].x) < 0.13 and pts[i].y > 1.1 and pts[i].y < 1.45:
				shift = maxf(shift, thick[i])
	var stiff: Vector3 = _solid.get(name.substr(9, 2 if name.substr(9, 1) == "P" else 1), Vector3.ZERO) if name.begins_with("EvclSolid") else Vector3.ZERO
	var out := ArrayMesh.new()
	var changed := false
	for s in flat.get_surface_count():
		var arrays := flat.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var rest := v.duplicate() if coat else v
		for i in v.size():
			if name.begins_with("EvclSolid"):
				v[i] += stiff
				changed = true
			elif even:
				# the lamp and the shoulder plates are rigid: all of each moves the same way
				var rigid := name.begins_with("EvclLampHead") or name.begins_with("EvclGuardRigid")
				var at: Vector3 = flat.get_aabb().get_center() if rigid else v[i]
				var q := Vector3i((at / 0.006).round())
				if not moves.has(q):
					moves[q] = _even_move(at, grid, pts, nrm, thick)
				if moves[q] != Vector3.ZERO:
					v[i] += moves[q]
					changed = true
			elif bag and v[i].z < -0.07:
				if shift > 0.0:
					v[i].z -= shift + 0.002
					changed = true
			else:
				var b := _nearest(v[i], grid, pts, 3)
				if b >= 0 and thick[b] > 0.0:
					# parts hugging the body get the full lift; parts already standing clear get less or none
					var h := (v[i] - pts[b]).dot(nrm[b])
					var up := (thick[b] + 0.002) * clampf(1.0 - (h - 0.008) / (thick[b] + 0.01), 0.0, 1.0)
					var move := nrm[b] * maxf(up, 0.0)
					# Skin points on the two sides of the chest face each other, and following each one on its own creased the cloth
					# between them, so the body of a jacket moves by the average of what is under it, like the straps on it.
					var calm := smoothstep(0.24, 0.20, absf(v[i].x)) if jacket else 0.0
					if calm > 0.0:
						var q := Vector3i((v[i] / 0.006).round())
						if not moves.has(q):
							moves[q] = _even_move(v[i], grid, pts, nrm, thick, 0.05)
						move = move.lerp(moves[q], calm)
					if move != Vector3.ZERO:
						v[i] += move
						changed = true
		if coat and not name.begins_with("EvclSolid"):
			for i in v.size():
				var w := _clear_weight(rest[i])
				if w > 0.0:
					v[i] = v[i].lerp(rest[i] + _clear_move(rest[i]), w)
					changed = true
		arrays[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flat.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s, flat.surface_get_material(s))
	if not changed:
		return
	_lift_cache[key] = out
	mi.set_meta("flat", flat)
	mi.mesh = out
	_lifted.append(mi)

func _process(delta: float) -> void:
	if _open < 0:
		return
	var stick := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(stick) > 0.25:
		_yaw += stick * 2.5 * delta
	var zoom := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(zoom) > 0.25:
		_cam.position.z = clamp(_cam.position.z + zoom * 1.5 * delta, 0.6, 4.5)
	_turn.rotation.y = lerp_angle(_turn.rotation.y, _yaw, min(10.0 * delta, 1.0))
	_lines.queue_redraw()

func _input(event: InputEvent) -> void:
	var back: bool = event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B)
	if back:
		get_viewport().set_input_as_handled()
		if _open >= 0:
			_show_yard()
		else:
			closed.emit()
		return
	if _open >= 0:
		var swap: bool = (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_Q, KEY_E]) or (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER])
		var sort: bool = (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F) or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y)
		if swap:
			get_viewport().set_input_as_handled()
			_swap()
		elif sort:
			get_viewport().set_input_as_handled()
			_sort = (_sort + 1) % SORTS.size()
			_fill()
	if _open < 0:
		var step := 0
		if event.is_action_pressed("ui_left"):
			step = -1
		elif event.is_action_pressed("ui_right"):
			step = 1
		elif event.is_action_pressed("ui_up"):
			step = -4
		elif event.is_action_pressed("ui_down"):
			step = 4
		if step != 0:
			_select(clampi(_sel + step, 0, _chests.size() - 1))
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			open_chest(_sel)
