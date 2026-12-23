class_name ParentalUI
extends CanvasLayer
# Screens for parental controls: the first-launch question, PIN setup, PIN entry, the switches page and the forgotten-PIN question.
# Works from the title screen and the pause menu. The PIN pad is made of buttons, so it also works with a controller.

signal closed

var _root: Control
var _box: VBoxContainer
var _pin := ""
var _dots: Label
var _msg: Label
var _on_pin: Callable
var _pin_active := false
var _new_pin := ""
var _timer := 0.0
var _lock_label: Label
var _q_pick: OptionButton
var _a_edit: LineEdit

# mode: "first_run" asks the first-launch question; "settings" opens the parental page (asks for the PIN first when it is on).
static func open(host: Node, mode: String) -> ParentalUI:
	var u := ParentalUI.new()
	u.name = "ParentalUI"
	host.add_child(u)
	u.start(mode)
	return u

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	ParentalControls.ensure_loaded()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UITheme.make()
	add_child(_root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0.01, 0.03, 0.88)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

func start(mode: String) -> void:
	if mode == "first_run":
		_page_ask()
	elif ParentalControls.enabled:
		_page_enter()
	else:
		_page_off()

func _fresh(width: float = 600.0) -> void:
	_pin_active = false
	_lock_label = null
	_dots = null
	_msg = null
	for c in _root.get_children():
		if c.name == "PPanel":
			c.queue_free()
	var cc := CenterContainer.new()
	cc.name = "PPanel"
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(cc)
	var p := CyberPanel.new(24)
	p.custom_minimum_size = Vector2(width, 0)
	cc.add_child(p)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	p.add_child(_box)

func _label(text: String, size: int = 18, color: Color = CyberDraw.TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(540, 0)
	_box.add_child(l)
	return l

func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	_box.add_child(b)
	return b

func _ready_pad() -> void:
	await get_tree().process_frame
	PadUI.prepare(_root)

func _close() -> void:
	closed.emit()
	queue_free()

# ------------------------------------------------------------------ first launch
func _page_ask() -> void:
	_fresh()
	_label("Parental controls", 28, CyberDraw.ACCENT)
	_label("Would you like to add parental controls?")
	_label("An adult sets a four-digit PIN. While controls are on, swearing, mature scenes and gore can be turned down for younger players. The adult can change or turn them off at any time with the PIN.", 16, CyberDraw.DIM)
	_button("Yes, add parental controls", func(): _page_new_pin(false))
	_button("No, skip", func():
		ParentalControls.decline()
		_close())
	_ready_pad()

func _page_off() -> void:
	_fresh()
	_label("Parental controls", 28, CyberDraw.ACCENT)
	_label("Parental controls are off. Swearing, mature scenes and gore are shown as written.")
	_button("Turn on parental controls", func(): _page_new_pin(false))
	_button("Back", _close)
	_ready_pad()

# ------------------------------------------------------------------ PIN pad
func _pin_page(title: String, sub: String, cb: Callable) -> void:
	_fresh(520)
	_label(title, 26, CyberDraw.ACCENT)
	if sub != "":
		_label(sub, 16, CyberDraw.DIM)
	_pin = ""
	_on_pin = cb
	_dots = _label("", 40, CyberDraw.ACCENT)
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg = _label("", 16, Color(1.0, 0.55, 0.45))
	_lock_label = null
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_box.add_child(grid)
	for d in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Clear", "0", "Del"]:
		var b := Button.new()
		b.text = d
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(150, 44)
		b.pressed.connect(_key.bind(d))
		grid.add_child(b)
	_pin_active = true
	_update_dots()
	_ready_pad()

func _update_dots() -> void:
	if _dots == null:
		return
	var s := ""
	for i in 4:
		s += ("●" if i < _pin.length() else "○") + ("  " if i < 3 else "")
	_dots.text = s

func _key(d: String) -> void:
	if not _pin_active:
		return
	if ParentalControls.seconds_locked() > 0:
		return
	if d == "Clear":
		_pin = ""
	elif d == "Del":
		_pin = _pin.substr(0, maxi(_pin.length() - 1, 0))
	elif _pin.length() < 4:
		_pin += d
	_update_dots()
	if _pin.length() == 4:
		var p := _pin
		_pin = ""
		_update_dots()
		_on_pin.call(p)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and _pin_active:
		var k := (event as InputEventKey).keycode
		if k >= KEY_0 and k <= KEY_9:
			_key(str(k - KEY_0))
			get_viewport().set_input_as_handled()
		elif k >= KEY_KP_0 and k <= KEY_KP_9:
			_key(str(k - KEY_KP_0))
			get_viewport().set_input_as_handled()
		elif k == KEY_BACKSPACE:
			_key("Del")
			get_viewport().set_input_as_handled()
	elif GameSettings.pad_mode and event is InputEventJoypadButton and event.pressed:
		var b: int = (event as InputEventJoypadButton).button_index
		if b == JOY_BUTTON_DPAD_DOWN or b == JOY_BUTTON_DPAD_RIGHT:
			PadUI.move(_root, 1)
		elif b == JOY_BUTTON_DPAD_UP or b == JOY_BUTTON_DPAD_LEFT:
			PadUI.move(_root, -1)
		elif b == JOY_BUTTON_A:
			PadUI.activate(_root)
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ set up
func _page_new_pin(changing: bool) -> void:
	_pin_page("Choose a PIN", "Pick four digits. Keep it somewhere the player can't see.", func(p: String):
		_new_pin = p
		_page_confirm_pin(changing))

func _page_confirm_pin(changing: bool) -> void:
	_pin_page("Enter the PIN again", "", func(p: String):
		if p == _new_pin:
			if changing:
				ParentalControls.set_pin(_new_pin)
				ParentalControls.save_cfg()
				_page_controls("PIN changed.")
			else:
				_page_question()
		else:
			_page_new_pin(changing)
			_msg.text = "Those didn't match. Try again.")

func _page_question() -> void:
	_fresh(620)
	_label("Security question", 26, CyberDraw.ACCENT)
	_label("If the PIN is forgotten, answering this question lets you choose a new one. Answers are not case sensitive.", 16, CyberDraw.DIM)
	_q_pick = OptionButton.new()
	_q_pick.focus_mode = Control.FOCUS_NONE
	for q in ParentalControls.QUESTIONS:
		_q_pick.add_item(q)
	_box.add_child(_q_pick)
	_a_edit = LineEdit.new()
	_a_edit.placeholder_text = "Your answer"
	_a_edit.custom_minimum_size = Vector2(540, 40)
	_box.add_child(_a_edit)
	_msg = _label("", 16, Color(1.0, 0.55, 0.45))
	_button("Finish", func():
		if _a_edit.text.strip_edges().length() < 2:
			_msg.text = "Type an answer you will remember."
			return
		ParentalControls.turn_on(_new_pin, _q_pick.selected, _a_edit.text)
		_page_controls("Parental controls are on."))
	_button("Cancel", _close)
	_ready_pad()

# ------------------------------------------------------------------ unlock
func _page_enter() -> void:
	_pin_page("Enter the PIN", "Parental controls are on.", func(p: String):
		if ParentalControls.check_pin(p):
			_page_controls("")
		else:
			_after_wrong())
	_button("Forgot the PIN?", _page_forgot)
	_button("Back", _close)
	_refresh_lock()
	_ready_pad()

func _after_wrong() -> void:
	if ParentalControls.seconds_locked() > 0:
		_refresh_lock()
	elif _msg != null:
		_msg.text = "Wrong PIN. %d tries left before a short lockout." % ParentalControls.tries_left()

func _refresh_lock() -> void:
	var left := ParentalControls.seconds_locked()
	if _msg == null:
		return
	if left > 0:
		_msg.text = "Too many wrong tries. Locked for %d:%02d." % [left / 60, left % 60]
		_timer = 0.5
	elif _msg.text.begins_with("Too many"):
		_msg.text = ""

func _process(delta: float) -> void:
	if _msg != null and _msg.text.begins_with("Too many"):
		_timer -= delta
		if _timer <= 0.0:
			_refresh_lock()

func _page_forgot() -> void:
	_fresh(620)
	_label("Forgot the PIN", 26, CyberDraw.ACCENT)
	_label(ParentalControls.QUESTIONS[clampi(ParentalControls.question, 0, ParentalControls.QUESTIONS.size() - 1)], 20)
	_a_edit = LineEdit.new()
	_a_edit.placeholder_text = "Your answer"
	_a_edit.custom_minimum_size = Vector2(540, 40)
	_box.add_child(_a_edit)
	_msg = _label("", 16, Color(1.0, 0.55, 0.45))
	_refresh_lock()
	_button("Submit", func():
		if ParentalControls.seconds_locked() > 0:
			_refresh_lock()
			return
		if ParentalControls.check_answer(_a_edit.text):
			_page_new_pin(true)
		elif ParentalControls.seconds_locked() > 0:
			_refresh_lock()
		else:
			_msg.text = "That isn't the answer on file. %d tries left." % ParentalControls.tries_left())
	_button("Back", _page_enter)
	_ready_pad()

# ------------------------------------------------------------------ the parental page
func _page_controls(note: String) -> void:
	_fresh(620)
	_label("Parental controls", 28, CyberDraw.ACCENT)
	if note != "":
		_label(note, 16, CyberDraw.DIM)
	_label("Turn down for younger players:", 18)
	_toggle("Swearing (replaced with clean words)", ParentalControls.filter_swearing, func(on): ParentalControls.filter_swearing = on; ParentalControls.save_cfg())
	_toggle("Mature scenes (skipped or softened)", ParentalControls.filter_mature, func(on): ParentalControls.filter_mature = on; ParentalControls.save_cfg())
	_toggle("Gore (toned down)", ParentalControls.filter_gore, func(on): ParentalControls.filter_gore = on; ParentalControls.save_cfg())
	_button("Change PIN", func(): _page_new_pin(true))
	_button("Change security question", func(): _new_pin = ""; _page_question_only())
	_button("Turn off parental controls", _page_confirm_off)
	_button("Done", _close)
	_ready_pad()

func _toggle(text: String, val: bool, cb: Callable) -> void:
	var c := CheckButton.new()
	c.text = text
	c.focus_mode = Control.FOCUS_NONE
	c.button_pressed = val
	c.toggled.connect(cb)
	_box.add_child(c)

func _page_question_only() -> void:
	_fresh(620)
	_label("Security question", 26, CyberDraw.ACCENT)
	_q_pick = OptionButton.new()
	_q_pick.focus_mode = Control.FOCUS_NONE
	for q in ParentalControls.QUESTIONS:
		_q_pick.add_item(q)
	_q_pick.selected = clampi(ParentalControls.question, 0, ParentalControls.QUESTIONS.size() - 1)
	_box.add_child(_q_pick)
	_a_edit = LineEdit.new()
	_a_edit.placeholder_text = "Your answer"
	_a_edit.custom_minimum_size = Vector2(540, 40)
	_box.add_child(_a_edit)
	_msg = _label("", 16, Color(1.0, 0.55, 0.45))
	_button("Save", func():
		if _a_edit.text.strip_edges().length() < 2:
			_msg.text = "Type an answer you will remember."
			return
		ParentalControls.set_question(_q_pick.selected, _a_edit.text)
		ParentalControls.save_cfg()
		_page_controls("Security question changed."))
	_button("Back", func(): _page_controls(""))
	_ready_pad()

func _page_confirm_off() -> void:
	_fresh()
	_label("Turn off parental controls?", 26, CyberDraw.ACCENT)
	_label("Swearing, mature scenes and gore will be shown as written, and the PIN is removed.")
	_button("Yes, turn them off", func():
		ParentalControls.turn_off()
		_close())
	_button("No, keep them on", func(): _page_controls(""))
	_ready_pad()
