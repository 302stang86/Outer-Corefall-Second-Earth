class_name PadBindPanel
extends VBoxContainer
# Controller button settings: pick an action, press the button or trigger you want for it.

const ROWS := [["jump", "Jump"], ["crouch", "Crouch"], ["run", "Run"], ["pad_interact", "Talk, search, open"],
	["pad_attack", "Attack"], ["block", "Block"], ["pad_prev", "Previous item"], ["pad_next", "Next item"]]

var _btns := {}
var _waiting := ""
var _note: Label

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_constant_override("separation", 8)

func build() -> void:
	var t := Label.new()
	t.text = "Controller buttons"
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", CyberDraw.ACCENT)
	add_child(t)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 15)
	_note.add_theme_color_override("font_color", CyberDraw.DIM)
	_note.text = "Select an action, then press the button or trigger you want. Esc cancels. Sticks and Start stay fixed."
	add_child(_note)
	for r in ROWS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var l := Label.new()
		l.text = r[1]
		l.custom_minimum_size = Vector2(230, 0)
		row.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(240, 36)
		b.pressed.connect(_start.bind(r[0]))
		row.add_child(b)
		add_child(row)
		_btns[r[0]] = b
	var reset := Button.new()
	reset.text = "Reset to default buttons"
	reset.pressed.connect(func():
		GameSettings.reset_pad_binds()
		_waiting = ""
		refresh())
	add_child(reset)
	refresh()

func refresh() -> void:
	for a in _btns:
		_btns[a].text = "Press a button..." if a == _waiting else GameSettings.pad_label(a)

func _start(action: String) -> void:
	_waiting = action
	refresh()

func _input(event: InputEvent) -> void:
	if _waiting == "" or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_waiting = ""
		refresh()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index != JOY_BUTTON_START:
			GameSettings.set_pad_bind(_waiting, "b", event.button_index)
			_waiting = ""
			refresh()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion and abs(event.axis_value) > 0.7 \
			and (event.axis == JOY_AXIS_TRIGGER_LEFT or event.axis == JOY_AXIS_TRIGGER_RIGHT):
		GameSettings.set_pad_bind(_waiting, "a", event.axis)
		_waiting = ""
		refresh()
		get_viewport().set_input_as_handled()
