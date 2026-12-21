class_name HUD
extends CanvasLayer
# Health, stamina, oxygen, six quick slots, interact prompt, dialogue box, objective, clock.

signal dialogue_finished
signal restart_requested

var health_bar: ProgressBar
var stamina_bar: ProgressBar
var oxygen_bar: ProgressBar
var oxygen_label: Label
var slot_panels: Array = []
var slot_labels: Array = []
var prompt_label: Label
var objective_label: Label
var clock_label: Label
var toast_label: Label
var block_label: Label
var debug_label: Label
var dialogue_panel: PanelContainer
var dialogue_speaker: Label
var dialogue_text: Label
var dialogue_choices: Label
var defeat_overlay: ColorRect
var help_label: Label
var pause_panel: PanelContainer

var _lines: Array = []
var _idx := 0
var _choice_map: Array = []
var _toast_time := 0.0
var dialogue_open := false

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Bars, top left
	var box := VBoxContainer.new()
	box.position = Vector2(20, 16)
	box.custom_minimum_size = Vector2(260, 0)
	root.add_child(box)
	health_bar = _bar(box, Color(0.85, 0.15, 0.15), "Health")
	stamina_bar = _bar(box, Color(0.25, 0.75, 0.3), "Stamina")
	oxygen_bar = _bar(box, Color(0.25, 0.55, 0.95), "Oxygen")
	oxygen_label = oxygen_bar.get_meta("label")
	clock_label = Label.new()
	box.add_child(clock_label)

	# Objective, top right
	objective_label = Label.new()
	_anchor(objective_label, Control.PRESET_TOP_RIGHT, -460, 16, -20, 120)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(objective_label)

	# Quick slots, bottom center
	var slots := HBoxContainer.new()
	_anchor(slots, Control.PRESET_CENTER_BOTTOM, -270, -80, 270, -20)
	slots.add_theme_constant_override("separation", 6)
	root.add_child(slots)
	for i in 6:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(84, 56)
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = "%d" % (i + 1)
		p.add_child(l)
		slots.add_child(p)
		slot_panels.append(p)
		slot_labels.append(l)

	prompt_label = Label.new()
	_anchor(prompt_label, Control.PRESET_CENTER, -300, 140, 300, 180)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 20)
	root.add_child(prompt_label)

	toast_label = Label.new()
	_anchor(toast_label, Control.PRESET_CENTER_TOP, -300, 90, 300, 130)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 22)
	root.add_child(toast_label)
	block_label = Label.new()
	_anchor(block_label, Control.PRESET_CENTER_BOTTOM, -100, -200, 100, -170)
	block_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	block_label.add_theme_font_size_override("font_size", 22)
	block_label.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	block_label.text = ""
	root.add_child(block_label)

	debug_label = Label.new()
	_anchor(debug_label, Control.PRESET_BOTTOM_LEFT, 16, -110, 600, -20)
	debug_label.visible = false
	root.add_child(debug_label)

	help_label = Label.new()
	_anchor(help_label, Control.PRESET_BOTTOM_RIGHT, -430, -110, -16, -16)
	help_label.text = "WASD move   Shift run   Ctrl crouch   Space jump\nE talk/search   Left click attack   Right click or Q block   1-6 slots\nHold W against a wall to climb (uses stamina)\nF3 debug   Esc menu (quit)"
	help_label.modulate = Color(1, 1, 1, 0.7)
	root.add_child(help_label)

	# Dialogue
	dialogue_panel = PanelContainer.new()
	_anchor(dialogue_panel, Control.PRESET_CENTER_BOTTOM, -380, -270, 380, -100)
	dialogue_panel.visible = false
	var dv := VBoxContainer.new()
	dialogue_panel.add_child(dv)
	dialogue_speaker = Label.new()
	dialogue_speaker.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	dv.add_child(dialogue_speaker)
	dialogue_text = Label.new()
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.custom_minimum_size = Vector2(740, 60)
	dialogue_text.add_theme_font_size_override("font_size", 18)
	dv.add_child(dialogue_text)
	dialogue_choices = Label.new()
	dialogue_choices.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	dv.add_child(dialogue_choices)
	root.add_child(dialogue_panel)

	pause_panel = PanelContainer.new()
	_anchor(pause_panel, Control.PRESET_CENTER, -150, -120, 150, 120)
	pause_panel.visible = false
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	pause_panel.add_child(pv)
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	pv.add_child(title)
	var resume := Button.new()
	resume.text = "Resume"
	resume.pressed.connect(_set_paused.bind(false))
	pv.add_child(resume)
	var restart := Button.new()
	restart.text = "Restart the test"
	restart.pressed.connect(func(): get_tree().paused = false; get_tree().reload_current_scene())
	pv.add_child(restart)
	var quit := Button.new()
	quit.text = "Quit game"
	quit.pressed.connect(func(): get_tree().quit())
	pv.add_child(quit)
	root.add_child(pause_panel)

	defeat_overlay = ColorRect.new()
	defeat_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	defeat_overlay.color = Color(0, 0, 0, 0.75)
	defeat_overlay.visible = false
	var dl := Label.new()
	dl.text = "You were knocked out.\nWaking up at Shela's house..."
	_anchor(dl, Control.PRESET_CENTER, -200, -40, 200, 40)
	dl.add_theme_font_size_override("font_size", 28)
	defeat_overlay.add_child(dl)
	root.add_child(defeat_overlay)

func _anchor(c: Control, preset: int, l: float, t: float, r: float, b: float) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b

func _bar(parent: Control, color: Color, label_text: String) -> ProgressBar:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(70, 0)
	row.add_child(l)
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(190, 18)
	b.max_value = 100.0
	b.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	b.add_theme_stylebox_override("fill", fill)
	row.add_child(b)
	parent.add_child(row)
	b.set_meta("label", l)
	b.set_meta("row", row)
	return b

func update_stats(p: Player, hour: float, day: int) -> void:
	health_bar.value = p.health / p.max_health * 100.0
	stamina_bar.value = p.stamina / p.max_stamina * 100.0
	oxygen_bar.value = p.oxygen * 100.0
	oxygen_bar.get_meta("row").visible = p.in_thin_air or p.oxygen < 0.99
	if p.in_thin_air:
		oxygen_label.text = "Thin air!"
	else:
		oxygen_label.text = "Oxygen"
	var hh := int(hour)
	var mm := int((hour - hh) * 60.0)
	clock_label.text = "Day %d   %02d:%02d" % [day, hh, mm]
	if _toast_time > 0.0:
		_toast_time -= get_process_delta_time()
		if _toast_time <= 0.0:
			toast_label.text = ""

func set_slots(items: Array, selected: int) -> void:
	for i in 6:
		var label_text := "%d" % (i + 1)
		if i < items.size() and items[i] != "":
			label_text += "\n" + items[i]
		slot_labels[i].text = label_text
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.1, 0.1, 0.12, 0.85)
		style.border_color = Color(1, 0.85, 0.3) if i == selected else Color(0.4, 0.4, 0.45)
		style.set_border_width_all(3 if i == selected else 1)
		slot_panels[i].add_theme_stylebox_override("panel", style)

func set_prompt(t: String) -> void:
	prompt_label.text = t

func set_objective(t: String) -> void:
	objective_label.text = t

func set_block(on: bool) -> void:
	block_label.text = "BLOCKING" if on else ""

func toast(t: String, seconds: float = 3.5) -> void:
	toast_label.text = t
	_toast_time = seconds

func show_defeat(v: bool) -> void:
	defeat_overlay.visible = v

# lines: [{ "s": speaker, "t": text, "choices": [{"t": text, "goto": index}] }]
# A choice with goto -1 ends the dialogue. Lines may also carry "set": a Callable run when shown.
func start_dialogue(lines: Array) -> void:
	_lines = lines
	_idx = 0
	dialogue_open = true
	dialogue_panel.visible = true
	prompt_label.text = ""
	_show_line()

func _show_line() -> void:
	if _idx < 0 or _idx >= _lines.size():
		_end()
		return
	var line: Dictionary = _lines[_idx]
	dialogue_speaker.text = line.get("s", "")
	dialogue_text.text = line.get("t", "")
	if line.has("run") and line["run"] is Callable:
		line["run"].call()
	_choice_map.clear()
	var txt := ""
	if line.has("choices"):
		var n := 1
		for c in line["choices"]:
			txt += "%d. %s\n" % [n, c["t"]]
			_choice_map.append(c)
			n += 1
	else:
		txt = "[E] continue"
	dialogue_choices.text = txt

func _set_paused(v: bool) -> void:
	get_tree().paused = v
	pause_panel.visible = v
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if v else Input.MOUSE_MODE_CAPTURED

func _advance() -> void:
	if _idx >= 0 and _idx < _lines.size() and _lines[_idx].get("end", false):
		_end()
	else:
		_idx += 1
		_show_line()

func _end() -> void:
	dialogue_open = false
	dialogue_panel.visible = false
	dialogue_finished.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
		return
	if not dialogue_open or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if _choice_map.size() > 0:
			var k: int = event.keycode - KEY_1
			if k >= 0 and k < _choice_map.size():
				var c: Dictionary = _choice_map[k]
				if c.has("run") and c["run"] is Callable:
					c["run"].call()
				_idx = c.get("goto", -1)
				_show_line()
				get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_E or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_advance()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and _choice_map.size() == 0:
		_advance()
		get_viewport().set_input_as_handled()
