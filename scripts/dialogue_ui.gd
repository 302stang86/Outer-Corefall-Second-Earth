class_name DialogueUI
extends Control
# Conversation screen: the camera moves to the NPC's face, their words appear as a subtitle at the bottom,
# and your topics are listed on the right. Pick with the mouse, W and S, the arrow keys, or number keys (E confirms).
# Conversations live in res://data/dialogue/<npc>.json (see docs/DIALOGUE_FORMAT.md).

signal finished
signal haze_requested(strength: float, seconds: float)

const DATA_DIR := "res://data/dialogue/"

var active := false
var player: Player
var npc: Npc
var data: Dictionary = {}
var actions: Dictionary = {}          # action name -> Callable(arg: String)

var _mode := ""                       # "scene" or "topics"
var _scene: Array = []
var _scene_idx := 0
var _scene_then_topics := false
var _options: Array = []              # [{"label": String, "payload": Dictionary}]
var _sel := 0
var _allowed_next: Array = []
var _used := {}
var _busy := false
var _entering_name := false
var _cam: Camera3D
var _orig_cam: Camera3D
var _cache := {}

var subtitle: CyberPanel
var subtitle_label: Label
var plate: CyberPanel
var plate_label: Label
var chevrons: Label
var list_panel: CyberPanel
var list_box: VBoxContainer

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	subtitle = CyberPanel.new(16)
	subtitle.custom_minimum_size = Vector2(760, 0)
	UITheme.anchor(subtitle, Control.PRESET_BOTTOM_WIDE, 160, -190, -160, -34)
	subtitle_label = Label.new()
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle_label.custom_minimum_size = Vector2(0, 84)
	subtitle_label.add_theme_font_size_override("font_size", 24)
	subtitle.add_child(subtitle_label)
	add_child(subtitle)

	list_panel = CyberPanel.new(12)
	UITheme.anchor(list_panel, Control.PRESET_BOTTOM_RIGHT, -500, -250, -50, -206)
	list_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	list_box = VBoxContainer.new()
	list_box.add_theme_constant_override("separation", 4)
	list_panel.add_child(list_box)
	add_child(list_panel)

	plate = CyberPanel.new(10)
	UITheme.anchor(plate, Control.PRESET_BOTTOM_RIGHT, -770, -250, -560, -206)
	plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	plate.chamfer = 8.0
	plate.traces = false
	plate_label = Label.new()
	plate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate_label.add_theme_font_size_override("font_size", 22)
	plate.add_child(plate_label)
	add_child(plate)

	chevrons = Label.new()
	chevrons.text = "\u00bb\u00bb"
	chevrons.add_theme_font_size_override("font_size", 34)
	chevrons.add_theme_color_override("font_color", CyberDraw.ACCENT)
	UITheme.anchor(chevrons, Control.PRESET_BOTTOM_RIGHT, -552, -258, -506, -206)
	chevrons.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(chevrons)
	get_viewport().size_changed.connect(_layout)

# ------------------------------------------------------------------ data
func _load(npc_id: String) -> Dictionary:
	if _cache.has(npc_id):
		return _cache[npc_id]
	var path := DATA_DIR + npc_id + ".json"
	var d: Dictionary = {}
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			d = parsed
	if d.is_empty():
		d = {"npc_id": npc_id, "name": npc_id.capitalize(), "greetings": [{"text": "...", "conditions": {}}],
			"topics": [{"id": "bye", "prompt": "Goodbye.", "conditions": {}, "response": "...", "ends_dialogue": true}]}
	_cache[npc_id] = d
	return d

func start(p: Player, n: Npc, npc_id: String, scene_name: String = "") -> void:
	if active:
		return
	player = p
	npc = n
	data = _load(npc_id)
	active = true
	_busy = false
	_allowed_next = []
	npc.in_talk = true
	visible = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_begin_camera()
	if scene_name != "" and data.get("scenes", {}).has(scene_name):
		_scene_then_topics = false
		_play_scene(scene_name)
	else:
		_set_line(data.get("name", "..."), _pick_greeting())
		_show_topics()

func _pick_greeting() -> String:
	for g in data.get("greetings", []):
		if GameState.check(g.get("conditions", {})):
			return g["text"]
	return "..."

func _set_line(speaker: String, text: String) -> void:
	plate_label.text = speaker
	if npc != null and is_instance_valid(npc):
		npc.say_line(text, speaker != "You" and speaker != GameState.player_name)
	subtitle_label.text = ParentalControls.clean(text).replace("[player name]", GameState.player_name if GameState.player_name != "" else "stranger")

# ------------------------------------------------------------------ scenes
func _play_scene(scene_name: String) -> void:
	_mode = "scene"
	_scene = data["scenes"][scene_name]
	_scene_idx = 0
	_show_scene_line()

func _show_scene_line() -> void:
	if _scene_idx < 0 or _scene_idx >= _scene.size():
		_after_scene()
		return
	var line: Dictionary = _scene[_scene_idx]
	_set_line(line.get("s", ""), line.get("t", ""))
	if line.has("haze"):
		haze_requested.emit(float(line["haze"]), 2.5)
	if line.has("action"):
		_run_actions(line["action"])
	if line.get("ask_name", false) and GameState.player_name == "":
		_ask_name()
		return
	var opts: Array = []
	if line.has("choices"):
		for c in line["choices"]:
			opts.append({"label": c["t"], "payload": {"goto": int(c.get("goto", -1))}})
	elif line.has("goto"):
		opts.append({"label": "Continue", "payload": {"goto": int(line["goto"])}})
	else:
		opts.append({"label": "Continue", "payload": {"next": true}})
	_set_options(opts)

# Shows a text box in place of the options so the player can type their name.
func _ask_name() -> void:
	_entering_name = true
	_set_options([])
	list_panel.visible = true
	chevrons.visible = true
	var hint := Label.new()
	hint.text = "Type your name, then press Enter"
	hint.add_theme_color_override("font_color", CyberDraw.DIM)
	list_box.add_child(hint)
	var le := LineEdit.new()
	le.max_length = 16
	le.placeholder_text = "Your name"
	le.custom_minimum_size = Vector2(390, 34)
	le.add_theme_font_size_override("font_size", 22)
	list_box.add_child(le)
	le.text_submitted.connect(_name_entered.bind(le))
	var ok := Button.new()
	ok.text = "OK"
	ok.focus_mode = Control.FOCUS_NONE
	ok.set_meta("keep", true)
	ok.pressed.connect(func(): _name_entered(le.text, le))
	list_box.add_child(ok)
	_layout()
	le.grab_focus.call_deferred()

func _name_entered(txt: String, le: LineEdit) -> void:
	var n := txt.strip_edges()
	if n == "":
		return
	GameState.player_name = n
	_entering_name = false
	le.release_focus()
	_scene[_scene_idx]["t"] = _scene[_scene_idx]["t"].replace("...", n + ".")
	_show_scene_line.call_deferred()

func _after_scene() -> void:
	if _scene_then_topics:
		_set_line(data.get("name", "..."), _pick_greeting())
		_show_topics()
	else:
		_end()

# ------------------------------------------------------------------ topics
func _show_topics() -> void:
	_mode = "topics"
	var opts: Array = _topic_options(_allowed_next)
	if opts.is_empty() and not _allowed_next.is_empty():
		opts = _topic_options([])
	if opts.is_empty():
		_end()
		return
	_set_options(opts)

func _topic_options(only: Array) -> Array:
	var opts: Array = []
	for t in data.get("topics", []):
		if not only.is_empty() and not (t.get("id", "") in only):
			continue
		if not GameState.check(t.get("conditions", {})):
			continue
		if t.get("once", false) and _used.has(data.get("npc_id", "") + ":" + t.get("id", "")):
			continue
		opts.append({"label": t["prompt"], "payload": t})
	return opts

func _choose(i: int) -> void:
	if _busy or i < 0 or i >= _options.size():
		return
	var payload: Dictionary = _options[i]["payload"]
	if _mode == "scene":
		if payload.has("goto"):
			_scene_idx = payload["goto"]
		else:
			if _scene[_scene_idx].get("end", false):
				_scene_idx = -1
			else:
				_scene_idx += 1
		_show_scene_line()
		return
	# topics
	if payload.get("once", false):
		_used[data.get("npc_id", "") + ":" + payload.get("id", "")] = true
	_allowed_next = payload.get("next_topics", [])
	if payload.has("response"):
		_set_line(data.get("name", "..."), payload["response"])
	if payload.has("action"):
		_run_actions(payload["action"])
	if payload.has("scene") and data.get("scenes", {}).has(payload["scene"]):
		_scene_then_topics = not payload.get("ends_dialogue", false)
		_play_scene(payload["scene"])
		return
	if payload.get("ends_dialogue", false):
		_busy = true
		_set_options([])
		await get_tree().create_timer(1.6).timeout
		_end()
		return
	_show_topics()

func _run_actions(spec: String) -> void:
	for part in spec.split("|"):
		var bits := part.split(":", true, 1)
		var act := bits[0].strip_edges()
		var arg := bits[1] if bits.size() > 1 else ""
		if actions.has(act):
			actions[act].call(arg)

# ------------------------------------------------------------------ options list
func _set_options(opts: Array) -> void:
	_options = opts
	_sel = 0
	for c in list_box.get_children():
		c.queue_free()
	list_panel.visible = not opts.is_empty()
	chevrons.visible = list_panel.visible
	for i in opts.size():
		var b := Button.new()
		b.text = ParentalControls.clean(String(opts[i]["label"]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(390, 0)
		b.mouse_entered.connect(_hover.bind(i))
		b.pressed.connect(_choose.bind(i))
		list_box.add_child(b)
	_style_rows()
	_layout()
	await get_tree().process_frame
	_layout()

# Keeps the topic list, the name plate and the arrows sitting just above the subtitle box.
func _layout() -> void:
	if not is_inside_tree() or list_panel == null:
		return
	var vp := get_viewport_rect().size
	list_panel.reset_size()
	plate.reset_size()
	var ls := list_panel.size
	var top := vp.y - 190.0 - 14.0 - ls.y
	list_panel.position = Vector2(vp.x - 50.0 - ls.x, top)
	plate.position = Vector2(list_panel.position.x - 70.0 - plate.size.x, top)
	chevrons.position = Vector2(list_panel.position.x - 58.0, top + 2.0)

func _hover(i: int) -> void:
	_sel = i
	_style_rows()

func _style_rows() -> void:
	for i in list_box.get_child_count():
		var b := list_box.get_child(i) as Button
		if b == null or b.has_meta("keep"):
			continue
		var on := i == _sel
		var s := StyleBoxFlat.new()
		s.bg_color = Color(CyberDraw.ACCENT, 0.16) if on else Color(0, 0, 0, 0)
		s.border_color = CyberDraw.ACCENT if on else Color(0, 0, 0, 0)
		s.set_border_width_all(1)
		s.set_corner_radius_all(2)
		s.content_margin_left = 12
		s.content_margin_right = 10
		s.content_margin_top = 7
		s.content_margin_bottom = 7
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, s)
		var col: Color = CyberDraw.TEXT if on else CyberDraw.DIM
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, col)

var _last_skip_ms := 0

func _unhandled_input(event: InputEvent) -> void:
	if not active or _busy or _entering_name or get_tree().paused:
		return
	# Holding Space skips through plain "Continue" lines, about six lines a second. Choices always wait for the player.
	if event is InputEventKey and event.pressed and event.echo and event.keycode == KEY_SPACE:
		if _mode == "scene" and _options.size() == 1 and String(_options[0]["label"]) == "Continue":
			var now := Time.get_ticks_msec()
			if now - _last_skip_ms >= 160:
				_last_skip_ms = now
				_choose(0)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_DPAD_UP:
			_sel = posmod(_sel - 1, max(_options.size(), 1))
			_style_rows()
		elif event.button_index == JOY_BUTTON_DPAD_DOWN:
			_sel = posmod(_sel + 1, max(_options.size(), 1))
			_style_rows()
		elif event.button_index == JOY_BUTTON_A:
			_choose(_sel)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var handled := true
		match event.keycode:
			KEY_W, KEY_UP:
				_sel = posmod(_sel - 1, max(_options.size(), 1))
				_style_rows()
			KEY_S, KEY_DOWN:
				_sel = posmod(_sel + 1, max(_options.size(), 1))
				_style_rows()
			KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_choose(_sel)
			_:
				var k: int = event.keycode - KEY_1
				if k >= 0 and k < min(_options.size(), 9):
					_choose(k)
				else:
					handled = false
		if handled:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_sel = posmod(_sel - 1, max(_options.size(), 1))
			_style_rows()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_sel = posmod(_sel + 1, max(_options.size(), 1))
			_style_rows()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ camera and end
func _begin_camera() -> void:
	_orig_cam = get_viewport().get_camera_3d()
	if _orig_cam == null or npc == null:
		return
	npc.face(player.global_position)
	_cam = Camera3D.new()
	_cam.fov = _orig_cam.fov
	_orig_cam.get_tree().current_scene.add_child(_cam)
	_cam.global_transform = _orig_cam.global_transform
	_cam.make_current()
	var head := npc.global_position + Vector3(0, 1.55, 0)
	var flat := player.global_position - npc.global_position
	flat.y = 0.0
	var dir := flat.normalized() if flat.length() > 0.1 else Vector3.BACK
	var pos := head + dir * 1.7 + Vector3(0, -0.05, 0)
	var f := (head - pos).normalized()
	var look := head + f.cross(Vector3.UP).normalized() * 0.28
	var target := Transform3D(Basis.looking_at(look - pos, Vector3.UP), pos)
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cam, "global_transform", target, 0.45)

func _end() -> void:
	if not active:
		return
	active = false
	visible = false
	_busy = false
	if npc != null and is_instance_valid(npc):
		npc.in_talk = false
	if _cam != null and _orig_cam != null and is_instance_valid(_cam) and is_instance_valid(_orig_cam):
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_cam, "global_transform", _orig_cam.global_transform, 0.35)
		var c := _cam
		var o := _orig_cam
		tw.finished.connect(func():
			if is_instance_valid(o):
				o.make_current()
			if is_instance_valid(c):
				c.queue_free())
	_cam = null
	if not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	finished.emit()
