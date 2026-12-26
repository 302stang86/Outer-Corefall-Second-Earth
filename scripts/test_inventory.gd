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
	["Underwear", ["underwear_top", "underwear_bottom"]],
]
const VIEWS := {"Full": [0.92, 3.3], "Head": [1.62, 1.0], "Torso": [1.25, 1.6], "Hands": [0.95, 1.4], "Legs": [0.62, 1.9], "Feet": [0.16, 1.2]}
const WEIGHT_LIMIT := 100.0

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
var _list: VBoxContainer
var _title: Label
var _info: Label
var _worn_label: Label
var _buttons := {}             # item id -> Button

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
	for n in range(1, 20):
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

# ------------------------------------------------------------------ open chest: character left, contents right
func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _build_open() -> void:
	_open_ui = Control.new()
	_open_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_open_ui)
	var split := HBoxContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 0)
	_open_ui.add_child(split)

	var left := Control.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(left)
	var v := _viewport(left)
	var view: SubViewportContainer = v[0]
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.gui_input.connect(_view_input)
	var sv: SubViewport = v[1]
	_world(sv, Color(0.3, 0.3, 0.31), 12.0)
	_turn = Node3D.new()
	sv.add_child(_turn)
	_cam = Camera3D.new()
	_cam.fov = 35.0
	sv.add_child(_cam)

	var bar := HBoxContainer.new()
	bar.position = Vector2(16, 14)
	left.add_child(bar)
	for name in VIEWS:
		_button(bar, name, func(): _set_view(name))
	var bar2 := HBoxContainer.new()
	left.add_child(bar2)
	UITheme.anchor(bar2, Control.PRESET_BOTTOM_LEFT, 16, -60, 700, -16)
	_button(bar2, "Turn left", func(): _yaw -= PI / 4.0)
	_button(bar2, "Turn right", func(): _yaw += PI / 4.0)
	_button(bar2, "Male / Female", func(): set_gender("male" if gender == "female" else "female"))
	_button(bar2, "Take everything off", func(): worn.clear(); _refresh())

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 0)
	split.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 26)
	col.add_child(_title)
	_info = Label.new()
	_info.add_theme_color_override("font_color", CyberDraw.DIM)
	col.add_child(_info)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_worn_label = Label.new()
	_worn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_worn_label)
	_button(col, "Back to the chests (Esc)", func(): _show_yard())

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

func _show_yard() -> void:
	_open = -1
	_drag = false
	_open_ui.visible = false
	_yard_ui.visible = true
	_select(_sel)

func open_chest(i: int) -> void:
	_open = i
	_sel = i
	_yard_ui.visible = false
	_open_ui.visible = true
	_set_view(_view)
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
	_refresh()
	if _open >= 0:
		_fill()

func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_buttons.clear()
	var chest: Dictionary = _chests[_open]
	var list: Array = chest["list"].filter(func(it): return it["files"].has(gender))
	list.sort_custom(func(a, b): return [a["slot"], a["name"]] < [b["slot"], b["name"]])
	_title.text = chest["name"]
	_info.text = "%d items for the %s body. Click to put on, click again to take off." % [list.size(), gender]
	for it in list:
		var b := _button(_list, "", func(): toggle(it))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_buttons[it["id"]] = b
	_mark()
	if GameSettings.pad_mode and _list.get_child_count() > 0:
		(_list.get_child(0) as Control).grab_focus.call_deferred()

func _mark() -> void:
	if _open < 0:
		return
	for it in _chests[_open]["list"]:
		if _buttons.has(it["id"]):
			var on: bool = worn.get(it["slot"], {}).get("id", "") == it["id"]
			var note := "  (stand-in)" if it["status"] == "close" else ""
			_buttons[it["id"]].text = "%s%s  -  %s lb%s" % ["[ON]  " if on else "", it["name"], str(it["weight_lb"]), note]

# One item per slot. A full outfit replaces the separate top, pants and jacket, and the other way around.
func toggle(it: Dictionary) -> void:
	var slot: String = it["slot"]
	if worn.get(slot, {}).get("id", "") == it["id"]:
		worn.erase(slot)
	else:
		var covered := ["shirt", "pants", "outer_torso", "outer_legs"]
		if slot == "full_body":
			for s in covered:
				worn.erase(s)
		elif slot in covered:
			worn.erase("full_body")
		worn[slot] = it
	_refresh()

func _refresh() -> void:
	if _body == null:
		return
	for n in _nodes.values():
		n.visible = false
	_body.visible = true
	var total := 0.0
	var names: PackedStringArray = []
	for slot in worn:
		var it: Dictionary = worn[slot]
		var m := _model(it["files"][gender])
		if m != null:
			m.visible = true
		total += float(it["weight_lb"])
		names.append(it["name"])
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
			m.visible = not hat_has_hair
	# The base underwear comes off when another piece of underwear takes its place.
	for m in _body.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name).to_lower()
		if n.begins_with("basetop"):
			m.visible = not worn.has("underwear_top")
		elif n.begins_with("basebottom"):
			m.visible = not worn.has("underwear_bottom")
	_worn_label.text = "Wearing: %s\nWeight worn: %s of %d lb" % [", ".join(names) if not names.is_empty() else "underwear only", str(snappedf(total, 0.1)), int(WEIGHT_LIMIT)]
	_mark()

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

func _input(event: InputEvent) -> void:
	var back: bool = event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B)
	if back:
		get_viewport().set_input_as_handled()
		if _open >= 0:
			_show_yard()
		else:
			closed.emit()
		return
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
