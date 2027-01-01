class_name HUD
extends CanvasLayer
# Cyan sci-fi interface: compass, bars, quick slots, prompts, barks, conversations, pause menu.

signal dialogue_finished
signal restart_requested
signal save_requested(slot: int)
signal settings_changed
signal load_requested(slot: int)
signal test_jump(where: String)

var game_hud: Control                  # hidden during conversations
var compass: Compass
var dialogue: DialogueUI
var health_bar: CyberBar
var stamina_bar: CyberBar
var oxygen_bar: CyberBar
var oxygen_row: Control
var oxygen_label: Label
var bind_panel: CyberPanel
var slot_panels: Array = []
var slot_labels: Array = []
var prompt_panel: CyberPanel
var prompt_label: Label
var key_ring: Panel
var key_label: Label
var objective_panel: CyberPanel
var objective_label: Label
var clock_label: Label
var level_label: Label
var level_text := ""                  # set by main (level and experience)
var toast_panel: CyberPanel
var toast_label: Label
var bark_panel: CyberPanel
var bark_label: Label
var debug_label: Label
var help_label: Label
var pause_dim: ColorRect
var pause_panel: CyberPanel
var slot_panel: CyberPanel
var set_panel: CyberPanel
var slot_box: VBoxContainer
var confirm_dim: ColorRect
var confirm_panel: CyberPanel
var confirm_label: Label
var defeat_overlay: ColorRect

var _toast_time := 0.0
var _bark_time := 0.0
var _confirm_yes := Callable()
var dialogue_open := false

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.theme = UITheme.make()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	game_hud = Control.new()
	game_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(game_hud)

	# Bars, top left
	var bars := CyberPanel.new(10)
	bars.position = Vector2(20, 60)
	game_hud.add_child(bars)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	bars.add_child(box)
	health_bar = _bar(box, Color(0.9, 0.22, 0.25), "Health")
	stamina_bar = _bar(box, Color(0.3, 0.85, 0.45), "Stamina")
	oxygen_bar = _bar(box, Color(0.3, 0.6, 1.0), "Oxygen")
	oxygen_label = oxygen_bar.get_meta("label")
	oxygen_row = oxygen_bar.get_meta("row")
	clock_label = Label.new()
	clock_label.add_theme_color_override("font_color", CyberDraw.DIM)
	box.add_child(clock_label)
	level_label = Label.new()
	level_label.add_theme_color_override("font_color", CyberDraw.DIM)
	box.add_child(level_label)

	# Objective, top right
	objective_panel = CyberPanel.new(10)
	UITheme.anchor(objective_panel, Control.PRESET_TOP_RIGHT, -440, 60, -20, 110)
	objective_panel.visible = false
	objective_label = Label.new()
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size = Vector2(380, 0)
	objective_panel.add_child(objective_label)
	game_hud.add_child(objective_panel)

	# Quick slots, bottom center
	var slots := HBoxContainer.new()
	UITheme.anchor(slots, Control.PRESET_CENTER_BOTTOM, -290, -84, 290, -20)
	slots.add_theme_constant_override("separation", 6)
	game_hud.add_child(slots)
	for i in 6:
		var p := CyberPanel.new(6)
		p.chamfer = 8.0
		p.traces = false
		p.custom_minimum_size = Vector2(90, 58)
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 15)
		l.text = "%d" % (i + 1)
		p.add_child(l)
		slots.add_child(p)
		slot_panels.append(p)
		slot_labels.append(l)

	# Interact prompt
	prompt_panel = CyberPanel.new(8)
	prompt_panel.chamfer = 8.0
	prompt_panel.traces = false
	UITheme.anchor(prompt_panel, Control.PRESET_CENTER, -170, 130, 170, 180)
	prompt_panel.visible = false
	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 20)
	prompt_panel.add_child(prompt_label)
	game_hud.add_child(prompt_panel)

	# Small round key prompt: just the letter in a circle, shown next to a person or a thing you can use
	key_ring = Panel.new()
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0.02, 0.07, 0.1, 0.78)
	ring_style.border_color = CyberDraw.ACCENT
	ring_style.set_border_width_all(2)
	ring_style.set_corner_radius_all(24)
	key_ring.add_theme_stylebox_override("panel", ring_style)
	UITheme.anchor(key_ring, Control.PRESET_CENTER, -24, 120, 24, 168)
	key_ring.visible = false
	key_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_label = Label.new()
	key_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_label.add_theme_font_size_override("font_size", 22)
	key_ring.add_child(key_label)
	game_hud.add_child(key_ring)

	# Toast (pickups, quest messages)
	toast_panel = CyberPanel.new(8)
	toast_panel.chamfer = 8.0
	toast_panel.traces = false
	UITheme.anchor(toast_panel, Control.PRESET_CENTER_TOP, -260, 100, 260, 140)
	toast_panel.visible = false
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 20)
	toast_panel.add_child(toast_label)
	game_hud.add_child(toast_panel)

	# Barks (short lines people call out as you pass)
	bark_panel = CyberPanel.new(10)
	bark_panel.chamfer = 8.0
	bark_panel.traces = false
	UITheme.anchor(bark_panel, Control.PRESET_CENTER_BOTTOM, -300, -170, 300, -120)
	bark_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bark_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bark_panel.visible = false
	bark_label = Label.new()
	bark_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bark_label.custom_minimum_size = Vector2(560, 0)
	bark_label.add_theme_font_size_override("font_size", 20)
	bark_panel.add_child(bark_label)
	game_hud.add_child(bark_panel)

	debug_label = Label.new()
	UITheme.anchor(debug_label, Control.PRESET_BOTTOM_LEFT, 16, -150, 640, -20)
	debug_label.visible = false
	game_hud.add_child(debug_label)

	help_label = Label.new()
	UITheme.anchor(help_label, Control.PRESET_BOTTOM_RIGHT, -470, -110, -16, -16)
	help_label.text = GameSettings.controls_text() + "\nHold against a wall to climb (uses stamina)   F3 debug   F4 speed test" if GameSettings.pad_mode else "WASD move   Shift run   Ctrl crouch   Space jump\nE (or click when a prompt shows) talk/search   Left click attack   Right click or Q block   1-6 slots   Tab or I inventory\nHold W against a wall to climb (uses stamina)\nF3 debug   Esc menu"
	help_label.add_theme_font_size_override("font_size", 14)
	help_label.modulate = Color(1, 1, 1, 0.65)
	game_hud.add_child(help_label)

	# Compass stays visible in conversations
	compass = Compass.new()
	UITheme.anchor(compass, Control.PRESET_CENTER_TOP, -310, 12, 310, 52)
	root.add_child(compass)

	dialogue = DialogueUI.new()
	dialogue.finished.connect(_on_conversation_finished)
	root.add_child(dialogue)

	# Pause menu
	pause_dim = ColorRect.new()
	pause_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_dim.color = Color(0, 0.02, 0.04, 0.6)
	pause_dim.visible = false
	root.add_child(pause_dim)
	pause_panel = CyberPanel.new(20)
	UITheme.anchor(pause_panel, Control.PRESET_CENTER, -200, -290, 200, 290)
	pause_panel.visible = false
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	pause_panel.add_child(pv)
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", CyberDraw.ACCENT)
	pv.add_child(title)
	_menu_button(pv, "Resume", func(): _set_paused(false))
	_menu_button(pv, "Save game", func(): _open_slots(true))
	_menu_button(pv, "Load game", func(): _open_slots(false))
	_menu_button(pv, "Settings", func(): _open_settings())
	if GameState.test_play:
		_menu_button(pv, "Test: skip to the wreck (F6)", func(): _set_paused(false); test_jump.emit("wreck"))
		_menu_button(pv, "Test: skip to the shed (F7)", func(): _set_paused(false); test_jump.emit("shed"))
	_menu_button(pv, "Restart the test", func(): _ask("Restart the test from the beginning?", func(): get_tree().paused = false; GameState.skip_menu = not GameState.test_play; GameState.test_play = false; get_tree().reload_current_scene()))
	_menu_button(pv, "Quit game", func(): _ask("Do you want to quit the game?", func(): get_tree().quit()))
	root.add_child(pause_panel)

	# Save / load slot list
	slot_panel = CyberPanel.new(20)
	UITheme.anchor(slot_panel, Control.PRESET_CENTER, -330, -190, 330, 190)
	slot_panel.visible = false
	slot_box = VBoxContainer.new()
	slot_box.add_theme_constant_override("separation", 10)
	slot_panel.add_child(slot_box)
	root.add_child(slot_panel)

	# Settings page (same options as the title screen)
	set_panel = CyberPanel.new(20)
	UITheme.anchor(set_panel, Control.PRESET_CENTER, -330, -230, 330, 230)
	set_panel.visible = false
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	set_panel.add_child(sv)
	var st := Label.new()
	st.text = "Settings"
	st.add_theme_font_size_override("font_size", 26)
	st.add_theme_color_override("font_color", CyberDraw.ACCENT)
	sv.add_child(st)
	_set_slider(sv, "Volume", 0.0, 1.0, 0.01, GameSettings.volume, func(x): GameSettings.volume = x; GameSettings.apply())
	_set_slider(sv, "Mouse sensitivity", 0.0015, 0.008, 0.0001, GameSettings.mouse_sensitivity, func(x): GameSettings.mouse_sensitivity = x; settings_changed.emit())
	_set_slider(sv, "Field of view", 60.0, 100.0, 1.0, GameSettings.fov, func(x): GameSettings.fov = x; settings_changed.emit())
	var inv := CheckButton.new()
	inv.text = "Invert mouse up/down"
	inv.focus_mode = Control.FOCUS_NONE
	inv.button_pressed = GameSettings.invert_y
	inv.toggled.connect(func(on): GameSettings.invert_y = on)
	sv.add_child(inv)
	var fs := CheckButton.new()
	fs.text = "Fullscreen"
	fs.focus_mode = Control.FOCUS_NONE
	fs.button_pressed = GameSettings.fullscreen
	fs.toggled.connect(func(on): GameSettings.fullscreen = on; GameSettings.apply())
	sv.add_child(fs)
	var q_btn: Button = _menu_button(sv, "Graphics quality: " + GameSettings.quality_name(), func(): pass)
	q_btn.pressed.connect(func():
		GameSettings.cycle_quality()
		q_btn.text = "Graphics quality: " + GameSettings.quality_name()
		settings_changed.emit())
	_menu_button(sv, "Controller buttons...", func(): set_panel.visible = false; bind_panel.visible = true)
	_menu_button(sv, "Parental controls...", func(): ParentalUI.open(self, "settings"))
	_menu_button(sv, "Back", func(): GameSettings.save_settings(); set_panel.visible = false; pause_panel.visible = true)
	root.add_child(set_panel)

	# Controller button settings
	bind_panel = CyberPanel.new(20)
	UITheme.anchor(bind_panel, Control.PRESET_CENTER, -330, -270, 330, 270)
	bind_panel.visible = false
	var bp := PadBindPanel.new()
	bind_panel.add_child(bp)
	bp.build()
	_menu_button(bp, "Back", func(): bind_panel.visible = false; set_panel.visible = true)
	root.add_child(bind_panel)

	# Yes / No confirmation box
	confirm_dim = ColorRect.new()
	confirm_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	confirm_dim.color = Color(0, 0, 0, 0.35)
	confirm_dim.visible = false
	root.add_child(confirm_dim)
	confirm_panel = CyberPanel.new(20)
	UITheme.anchor(confirm_panel, Control.PRESET_CENTER, -230, -70, 230, 70)
	confirm_panel.visible = false
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 16)
	confirm_panel.add_child(cv)
	confirm_label = Label.new()
	confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm_label.add_theme_font_size_override("font_size", 22)
	cv.add_child(confirm_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	cv.add_child(row)
	_menu_button(row, "Yes", func(): _confirm(true))
	_menu_button(row, "No", func(): _confirm(false))
	root.add_child(confirm_panel)

	defeat_overlay = ColorRect.new()
	defeat_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	defeat_overlay.color = Color(0, 0.02, 0.04, 0.8)
	defeat_overlay.visible = false
	var dl := Label.new()
	dl.text = "You were knocked out.\nWaking up at Shela's house..."
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.anchor(dl, Control.PRESET_CENTER, -300, -40, 300, 40)
	dl.add_theme_font_size_override("font_size", 28)
	defeat_overlay.add_child(dl)
	root.add_child(defeat_overlay)

func _menu_button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 40)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _bar(parent: Control, color: Color, label_text: String) -> CyberBar:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = label_text
	l.add_theme_font_size_override("font_size", 15)
	l.custom_minimum_size = Vector2(72, 0)
	row.add_child(l)
	var b := CyberBar.new(color, 190.0, 16.0)
	row.add_child(b)
	parent.add_child(row)
	b.set_meta("label", l)
	b.set_meta("row", row)
	return b

# ------------------------------------------------------------------ per-frame
func update_stats(p: Player, hour: float, day: int) -> void:
	health_bar.value = p.health / p.max_health * 100.0
	stamina_bar.value = p.stamina / p.max_stamina * 100.0
	oxygen_bar.value = p.oxygen * 100.0
	oxygen_row.visible = p.in_thin_air or p.oxygen < 0.99
	oxygen_label.text = "Thin air!" if p.in_thin_air else "Oxygen"
	var hh := int(hour)
	var mm := int((hour - hh) * 60.0)
	clock_label.text = "Day %d   %02d:%02d" % [day, hh, mm]
	level_label.text = level_text
	var dt := get_process_delta_time()
	if _toast_time > 0.0:
		_toast_time -= dt
		if _toast_time <= 0.0:
			toast_label.text = ""
			toast_panel.visible = false
	if _bark_time > 0.0:
		_bark_time -= dt
		if _bark_time <= 0.0:
			bark_panel.visible = false

func set_slots(items: Array, selected: int) -> void:
	for i in 6:
		var label_text := "%d" % (i + 1)
		if i < items.size() and items[i] != "":
			label_text += "\n" + items[i]
		slot_labels[i].text = label_text
		var panel: CyberPanel = slot_panels[i]
		panel.set_accent(CyberDraw.GOLD if i == selected else CyberDraw.ACCENT)

func set_prompt(t: String) -> void:
	prompt_label.text = t
	prompt_panel.visible = t != ""

func set_key_prompt(key: String) -> void:
	key_label.text = key
	key_ring.visible = key != ""

func set_objective(t: String) -> void:
	objective_label.text = t
	objective_panel.visible = t != ""
	objective_panel.reset_size()

func set_block(_on: bool) -> void:
	pass

func toast(t: String, seconds: float = 3.5) -> void:
	toast_label.text = ParentalControls.clean(t)
	toast_panel.visible = true
	toast_panel.reset_size()
	_toast_time = seconds

func bark(speaker: String, text: String, seconds: float = 4.5) -> void:
	if dialogue_open:
		return
	bark_label.text = ParentalControls.clean("%s: %s" % [speaker, text])
	bark_panel.visible = true
	bark_panel.reset_size()
	_bark_time = seconds

func show_defeat(v: bool) -> void:
	defeat_overlay.visible = v

# ------------------------------------------------------------------ conversations
func start_conversation(p: Player, n: Npc, npc_id: String, scene_name: String = "") -> void:
	if dialogue_open:
		return
	dialogue_open = true
	game_hud.visible = false
	bark_panel.visible = false
	dialogue.start(p, n, npc_id, scene_name)

func _on_conversation_finished() -> void:
	dialogue_open = false
	game_hud.visible = true
	dialogue_finished.emit()

# ------------------------------------------------------------------ pause and confirm
func objective_title() -> String:
	return objective_label.text.split("\n")[0] if objective_label != null else ""

func _set_slider(parent: Control, text: String, lo: float, hi: float, step: float, val: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.custom_minimum_size = Vector2(190, 0)
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = val
	sl.focus_mode = Control.FOCUS_NONE
	sl.custom_minimum_size = Vector2(340, 24)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.value_changed.connect(cb)
	row.add_child(sl)
	parent.add_child(row)

func _open_settings() -> void:
	pause_panel.visible = false
	set_panel.visible = true

func _open_slots(saving: bool) -> void:
	for c in slot_box.get_children():
		c.queue_free()
	var t := Label.new()
	t.text = "Save game" if saving else "Load game"
	t.add_theme_font_size_override("font_size", 26)
	t.add_theme_color_override("font_color", CyberDraw.ACCENT)
	slot_box.add_child(t)
	for slot in ([1, 2, 3] if saving else [0, 1, 2, 3]):
		var b := _menu_button(slot_box, SaveGame.label(slot), func(): _pick_slot(slot, saving))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if not saving and not SaveGame.exists(slot):
			b.disabled = true
	_menu_button(slot_box, "Back", func(): slot_panel.visible = false; pause_panel.visible = true)
	pause_panel.visible = false
	slot_panel.visible = true

func _pick_slot(slot: int, saving: bool) -> void:
	if saving:
		var go := func():
			save_requested.emit(slot)
			slot_panel.visible = false
			_set_paused(false)
		if SaveGame.exists(slot):
			_ask("Overwrite slot %d?" % slot, go)
		else:
			go.call()
	else:
		_ask("Load this save? Unsaved progress is lost.", func(): slot_panel.visible = false; load_requested.emit(slot))

func _set_paused(v: bool) -> void:
	get_tree().paused = v
	pause_panel.visible = v
	pause_dim.visible = v
	if not v:
		slot_panel.visible = false
		set_panel.visible = false
		bind_panel.visible = false
		GameSettings.save_settings()
		confirm_panel.visible = false
		confirm_dim.visible = false
	if v:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif dialogue_open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _ask(text: String, on_yes: Callable) -> void:
	confirm_label.text = text
	_confirm_yes = on_yes
	confirm_panel.visible = true
	confirm_dim.visible = true

func _confirm(yes: bool) -> void:
	confirm_panel.visible = false
	confirm_dim.visible = false
	if yes and _confirm_yes.is_valid():
		_confirm_yes.call()

var _pad_page: Control = null

func _active_page() -> Control:
	if confirm_panel.visible:
		return confirm_panel
	if slot_panel.visible:
		return slot_panel
	if set_panel.visible:
		return set_panel
	if bind_panel.visible:
		return bind_panel
	return pause_panel

func _process(_delta: float) -> void:
	if not GameSettings.pad_mode or not get_tree().paused:
		_pad_page = null
		return
	var page := _active_page()
	if page != _pad_page or PadUI.lost_focus(page):
		_pad_page = page
		PadUI.prepare(page)

var _stick_dir := 0

# While the pause menu is open, the controller drives it directly: d-pad or left stick moves, A or the action button selects.
func _input(event: InputEvent) -> void:
	if not GameSettings.pad_mode or not get_tree().paused:
		return
	var page := _active_page()
	if event is InputEventJoypadButton and event.pressed:
		var b: int = event.button_index
		if b == JOY_BUTTON_DPAD_UP:
			PadUI.move(page, -1)
		elif b == JOY_BUTTON_DPAD_DOWN:
			PadUI.move(page, 1)
		elif b == JOY_BUTTON_DPAD_LEFT:
			PadUI.adjust(page, -1)
		elif b == JOY_BUTTON_DPAD_RIGHT:
			PadUI.adjust(page, 1)
		elif b == JOY_BUTTON_A or (GameSettings.pad_bind("pad_interact")["t"] == "b" and b == int(GameSettings.pad_bind("pad_interact")["i"])):
			PadUI.activate(page)
		else:
			return
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y:
		var d := 0
		if event.axis_value < -0.6:
			d = -1
		elif event.axis_value > 0.6:
			d = 1
		if d != 0 and d != _stick_dir:
			PadUI.move(page, d)
		if abs(event.axis_value) < 0.3:
			_stick_dir = 0
		elif d != 0:
			_stick_dir = d
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if GameSettings.pad_mode and event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START:
			if confirm_panel.visible:
				_confirm(false)
			else:
				_set_paused(not get_tree().paused)
			get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_B and get_tree().paused:
			if confirm_panel.visible:
				_confirm(false)
			elif bind_panel.visible:
				bind_panel.visible = false
				set_panel.visible = true
			elif slot_panel.visible or set_panel.visible:
				slot_panel.visible = false
				set_panel.visible = false
				pause_panel.visible = true
			else:
				_set_paused(false)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if confirm_panel.visible:
			_confirm(false)
		else:
			_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
