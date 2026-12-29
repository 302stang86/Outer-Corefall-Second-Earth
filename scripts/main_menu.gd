class_name MainMenu
extends CanvasLayer
# Title screen: New Game (pick a character), Continue (greyed until saving exists), Settings, Quit.
# Same cyan panels and fonts as the in-game interface.

signal start_game(gender: String)
signal load_game(slot: int)
signal start_test_world(gender: String, full: bool)
signal start_inventory(gender: String)
signal play_opening(gender: String)
signal play_scene(scene_id: String, gender: String)

# Test World cutscene list (title screen). To add a scene: add a row here and handle its id in Main._on_play_scene.
const TEST_SCENES := [
	["opening", "Opening: shuttle crash"],
	["jump_solo_gov", "Crater jump: MC alone, government Patrol"],
	["jump_solo_civ", "Crater jump: MC alone, civilian Patrol (markings removed)"],
	["jump_duo_gov", "Crater jump: MC and Shela, government Patrol"],
	["jump_duo_civ", "Crater jump: MC and Shela, civilian Patrol (markings removed)"],
]
var _scene_pick: OptionButton

var gender := ""
var _root: Control
var _page_main: Control
var _page_char: Control
var _page_set: Control
var _page_load: Control
var _page_pad: Control
var _bind_panel: PadBindPanel
var _start_btn: Button
var _mode_btn: Button
var _mode_btn2: Button
var _keys_label: Label
var _name_edit: LineEdit
var _male_btn: Button
var _female_btn: Button
var _models: Dictionary = {}
var _spin: Array = []
var _pc_note: Label

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UITheme.make()
	add_child(_root)

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = load("res://assets/ui/menu_background.jpg")
	_root.add_child(bg)
	var shade := ColorRect.new()          # darkens the left side so the text reads
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0.02, 0.04, 0.82))
	grad.set_color(1, Color(0, 0.02, 0.04, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0.5)
	gt.fill_to = Vector2(0.65, 0.5)
	var shade_tex := TextureRect.new()
	shade_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade_tex.texture = gt
	_root.add_child(shade_tex)

	var title := VBoxContainer.new()
	title.position = Vector2(70, 60)
	_root.add_child(title)
	var t1 := Label.new()
	t1.text = "OUTER COREFALL"
	t1.add_theme_font_size_override("font_size", 56)
	t1.add_theme_color_override("font_color", CyberDraw.ACCENT)
	title.add_child(t1)
	var t2 := Label.new()
	t2.text = "S E C O N D   E A R T H"
	t2.add_theme_font_size_override("font_size", 26)
	t2.add_theme_color_override("font_color", CyberDraw.TEXT)
	title.add_child(t2)

	_build_main()
	_build_character()
	_build_settings()
	_build_pad_page()
	_build_load()
	_show("main")
	ParentalControls.ensure_loaded()
	_pc_note = _label("", 15, CyberDraw.DIM)
	_pc_note.position = Vector2(70, 850)
	_root.add_child(_pc_note)
	_refresh_pc_note()
	if not ParentalControls.asked:
		_open_parental("first_run")

func _open_parental(mode: String) -> void:
	var u := ParentalUI.open(self, mode)
	u.closed.connect(_refresh_pc_note)

func _refresh_pc_note() -> void:
	_pc_note.text = "Parental controls are on" if ParentalControls.enabled else ""

func _panel(w: float, h: float, parent: Node = null) -> CyberPanel:
	var p := CyberPanel.new(22)
	p.position = Vector2(70, 240)
	p.custom_minimum_size = Vector2(w, h)
	(parent if parent != null else _root).add_child(p)
	return p

func _label(text: String, size: int = 18, color: Color = CyberDraw.TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _show(page: String) -> void:
	_page_main.visible = page == "main"
	_page_char.visible = page == "char"
	_page_set.visible = page == "set"
	_page_pad.visible = page == "pad"
	if _page_load != null:
		_page_load.visible = page == "load"
	_pad_prepare()

func _pad_prepare() -> void:
	var pages: Array = [_page_main, _page_char, _page_set, _page_pad, _page_load]
	for pg in pages:
		if pg != null and pg.visible:
			PadUI.prepare(pg)

# Switches between keyboard and mouse and the Xbox controller, and updates every label that depends on it.
func _set_pad_mode(on: bool) -> void:
	GameSettings.pad_mode = on
	GameSettings.apply_input()
	GameSettings.save_settings()
	if _mode_btn != null:
		_mode_btn.text = _mode_text()
	if _mode_btn2 != null:
		_mode_btn2.text = _mode_text()
	if _keys_label != null:
		_keys_label.text = GameSettings.controls_text()
	if not on:
		for pg in [_page_main, _page_char, _page_set, _page_pad, _page_load]:
			if pg != null:
				for c in pg.find_children("*", "Control", true, false):
					if c is BaseButton or c is HSlider:
						c.focus_mode = Control.FOCUS_NONE
	else:
		_pad_prepare()

func _mode_text() -> String:
	return "Controls: Xbox controller" if GameSettings.pad_mode else "Controls: Keyboard and mouse"

# A controller button on the title screen switches to controller play, so a pad owner never needs the mouse.
func _input(event: InputEvent) -> void:
	if not GameSettings.pad_mode and event is InputEventJoypadButton and event.pressed:
		_set_pad_mode(true)
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ main page
func _build_main() -> void:
	var p := _panel(340, 0)
	_page_main = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	_button(v, "New Game", func(): _show("char"))
	var cont := _button(v, "Continue / Load", func(): _build_load(); _show("load"))
	cont.disabled = not SaveGame.any_exists()
	_button(v, "Settings", func(): _show("set"))
	_mode_btn = _button(v, _mode_text(), func(): _set_pad_mode(not GameSettings.pad_mode))
	_button(v, "Quit", func(): get_tree().quit())

# ------------------------------------------------------------------ character page
func _build_character() -> void:
	_page_char = Control.new()
	_page_char.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page_char.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_page_char)

	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.position = Vector2(450, 120)
	svc.size = Vector2(1000, 640)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_char.add_child(svc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.size = Vector2i(1000, 640)
	svc.add_child(sv)
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.position = Vector3(0, 1.05, 5.4)
	sv.add_child(cam)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, 25, 0)
	key.light_color = Color(0.85, 0.95, 1.0)
	key.light_energy = 1.4
	sv.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 200, 0)
	rim.light_color = Color(0.3, 0.9, 1.0)
	rim.light_energy = 1.0
	sv.add_child(rim)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.6, 0.7)
	e.ambient_light_energy = 0.5
	env.environment = e
	sv.add_child(env)
	for g in ["male", "female"]:
		var holder := Node3D.new()
		holder.position = Vector3(-1.15 if g == "male" else 1.15, 0, 0)
		sv.add_child(holder)
		var m: Node3D = ModelUtil.spawn("main-" + g)
		if m == null:
			m = ModelUtil.placeholder(Color(0.25, 0.55, 0.85) if g == "male" else Color(0.85, 0.4, 0.6))
		holder.add_child(m)
		ModelUtil.play(m, "Idle")
		_models[g] = holder
		_spin.append(holder)

	var p := _panel(340, 0, _page_char)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(_label("Choose your character", 22, CyberDraw.ACCENT))
	v.add_child(_label("Your name", 16, CyberDraw.DIM))
	_name_edit = LineEdit.new()
	_name_edit.max_length = 16
	_name_edit.placeholder_text = "Type a name"
	_name_edit.custom_minimum_size = Vector2(300, 34)
	_name_edit.add_theme_font_size_override("font_size", 20)
	_name_edit.text_changed.connect(func(_t): _refresh_start())
	v.add_child(_name_edit)
	_male_btn = _button(v, "Male", func(): _pick("male"))
	_female_btn = _button(v, "Female", func(): _pick("female"))
	_start_btn = _button(v, "Start Game", func(): _begin())
	_start_btn.disabled = true
	_button(v, "Test World (copy of the real crater)", func(): _begin_test(true))
	v.add_child(_label("Test cutscenes (nothing is saved)", 14, CyberDraw.DIM))
	_scene_pick = OptionButton.new()
	_scene_pick.focus_mode = Control.FOCUS_NONE
	for sc in TEST_SCENES:
		_scene_pick.add_item(str(sc[1]))
	v.add_child(_scene_pick)
	_button(v, "Play the selected cutscene", func(): _begin_scene())
	_button(v, "Test Inventory", func(): start_inventory.emit(gender if gender != "" else "female"))
	_button(v, "Back", func(): _show("main"))
	v.add_child(_label("Pick a name and a character to start.", 14, CyberDraw.DIM))

func _pick(g: String) -> void:
	gender = g
	_refresh_start()
	_male_btn.text = ("> Male" if g == "male" else "Male")
	_female_btn.text = ("> Female" if g == "female" else "Female")
	_male_btn.add_theme_color_override("font_color", CyberDraw.GOLD if g == "male" else CyberDraw.TEXT)
	_female_btn.add_theme_color_override("font_color", CyberDraw.GOLD if g == "female" else CyberDraw.TEXT)

func _refresh_start() -> void:
	_start_btn.disabled = gender == "" or _name_edit.text.strip_edges() == ""

func _begin() -> void:
	GameState.player_name = _name_edit.text.strip_edges()
	start_game.emit(gender)

func _begin_scene() -> void:
	var nm := _name_edit.text.strip_edges()
	GameState.player_name = nm if nm != "" else "Tester"
	var id := str(TEST_SCENES[_scene_pick.selected][0])
	if id == "opening":
		_begin_opening_test()
	else:
		play_scene.emit(id, gender if gender != "" else "female")

# Plays only the shuttle crash cutscene, then comes back to this title screen. No game starts, nothing is saved.
func _begin_opening_test() -> void:
	var nm := _name_edit.text.strip_edges()
	GameState.player_name = nm if nm != "" else "Tester"
	play_opening.emit(gender if gender != "" else "female")

# The test world needs no name or choice: it uses what is picked, otherwise a default.
func _begin_test(full: bool) -> void:
	var nm := _name_edit.text.strip_edges()
	GameState.player_name = nm if nm != "" else "Tester"
	start_test_world.emit(gender if gender != "" else "female", full)

func _process(delta: float) -> void:
	if not _page_char.visible:
		return
	for g in _models:
		var h: Node3D = _models[g]
		var active: bool = (gender == g)
		h.rotation.y += delta * (0.8 if active else 0.3)
		var s: float = lerp(h.scale.x, 1.08 if active else (0.94 if gender != "" else 1.0), 8.0 * delta)
		h.scale = Vector3(s, s, s)

# ------------------------------------------------------------------ settings page
func _build_settings() -> void:
	var p := _panel(620, 0)
	_page_set = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(_label("Settings", 24, CyberDraw.ACCENT))
	_slider(v, "Volume", 0.0, 1.0, 0.01, GameSettings.volume, func(x): GameSettings.volume = x; GameSettings.apply())
	_slider(v, "Mouse sensitivity", 0.0015, 0.008, 0.0001, GameSettings.mouse_sensitivity, func(x): GameSettings.mouse_sensitivity = x)
	_slider(v, "Field of view", 60.0, 100.0, 1.0, GameSettings.fov, func(x): GameSettings.fov = x)
	var inv := CheckButton.new()
	inv.text = "Invert mouse up/down"
	inv.focus_mode = Control.FOCUS_NONE
	inv.button_pressed = GameSettings.invert_y
	inv.toggled.connect(func(on): GameSettings.invert_y = on)
	v.add_child(inv)
	var fs := CheckButton.new()
	fs.text = "Fullscreen"
	fs.focus_mode = Control.FOCUS_NONE
	fs.button_pressed = GameSettings.fullscreen
	fs.toggled.connect(func(on): GameSettings.fullscreen = on; GameSettings.apply())
	v.add_child(fs)
	var q_btn: Button = _button(v, "Graphics quality: " + GameSettings.quality_name(), func(): pass)
	q_btn.pressed.connect(func():
		GameSettings.cycle_quality()
		q_btn.text = "Graphics quality: " + GameSettings.quality_name())
	v.add_child(_label("Controls", 20, CyberDraw.ACCENT))
	_mode_btn2 = _button(v, _mode_text(), func(): _set_pad_mode(not GameSettings.pad_mode))
	_slider(v, "Controller look speed", 1.5, 6.0, 0.1, GameSettings.pad_look, func(x): GameSettings.pad_look = x)
	_keys_label = _label(GameSettings.controls_text(), 16, CyberDraw.DIM)
	v.add_child(_keys_label)
	_button(v, "Controller buttons...", func(): _bind_panel.refresh(); _show("pad"))
	_button(v, "Parental controls...", func(): _open_parental("settings"))
	_button(v, "Back", func(): GameSettings.save_settings(); _show("main"))

func _slider(parent: Node, text: String, lo: float, hi: float, step: float, val: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var l := _label(text)
	l.custom_minimum_size = Vector2(190, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = val
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size = Vector2(340, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(cb)
	row.add_child(s)
	parent.add_child(row)

func _build_pad_page() -> void:
	var p := _panel(620, 0)
	_page_pad = p
	_bind_panel = PadBindPanel.new()
	p.add_child(_bind_panel)
	_bind_panel.build()
	_button(_bind_panel, "Back", func(): GameSettings.save_settings(); _keys_label.text = GameSettings.controls_text(); _show("set"))

# ------------------------------------------------------------------ load page
func _build_load() -> void:
	if _page_load != null:
		_page_load.queue_free()
	var p := _panel(620, 0)
	_page_load = p
	p.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(_label("Load game", 26, CyberDraw.ACCENT))
	for slot in [0, 1, 2, 3]:
		var b := _button(v, SaveGame.label(slot), func(): load_game.emit(slot))
		b.disabled = not SaveGame.exists(slot)
	_button(v, "Back", func(): _show("main"))
