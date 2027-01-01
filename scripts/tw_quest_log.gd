extends CanvasLayer
# The quest log (J key): the main quests and the optional ones, active and finished. Reads the quest stage, quest 2 and the dialogue flags,
# so it needs no saving of its own. Esc, J or Close leaves.

var main: Node
var player: Player

static func open(m: Node, p: Player) -> void:
	var v = load("res://scripts/tw_quest_log.gd").new()
	v.main = m
	v.player = p
	m.add_child(v)
	m.quest_log = v
	v._build()

func _build() -> void:
	layer = 12
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.make()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := CyberPanel.new(18)
	root.add_child(panel)
	UITheme.anchor(panel, Control.PRESET_CENTER, -380, -300, 380, 300)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var head := Label.new()
	head.text = "Quests"
	head.add_theme_font_size_override("font_size", 24)
	head.add_theme_color_override("font_color", CyberDraw.ACCENT)
	v.add_child(head)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	sc.add_child(box)
	var active: Array = []
	var done: Array = []
	_collect(active, done)
	_section(box, "Main quest", CyberDraw.ACCENT, active.filter(func(q): return q[0]))
	_section(box, "Optional quests", Color(0.45, 0.7, 1.0), active.filter(func(q): return not q[0]))
	_section(box, "Finished", CyberDraw.TEXT, done)
	var close := Button.new()
	close.text = "Close (J)"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(close_log)
	v.add_child(close)

# Each entry: [is_main, title, text]
func _collect(active: Array, done: Array) -> void:
	var st: int = int(main.stage)
	var S = main.Stage
	if st <= int(S.RETURN):
		active.append([true, "Black Box", _objective()])
	else:
		done.append([true, "Black Box", ""])
	if st == int(S.MAKING_DO):
		active.append([true, "Making Do", main.quest2.objective_text().replace("Quest 2: Making Do\n", "")])
	elif st >= int(S.Q2_DONE):
		done.append([true, "Making Do", ""])
	if st >= int(S.Q2_DONE) and not GameState.test_play:
		if GameState.get_flag("patrol_repaired") == true:
			done.append([true, "The Way Out", ""])
		else:
			var sq := str(GameState.get_flag("shop_quest"))
			var inv: Dictionary = main.inventory
			var want := "Free the repair shop door (Hollis wants scrap), then repair the Patrol." if sq != "open" else "Repair the Patrol: spare parts (%d of 5), small repair kit (%d of 1), cloth (%d of 1)." % [mini(int(inv.get("parts", 0)), 5), mini(int(inv.get("repair_kit", 0)), 1), mini(int(inv.get("cloth", 0)), 1)]
			active.append([true, "The Way Out", want])
	var f := func(k: String) -> String: return str(GameState.get_flag(k))
	match f.call("photo_quest"):
		"asked":
			var t := "Bring Tobias's family photo back to him." if bool(main.inventory.get("photo", false)) else "Find Tobias's family photo in the burned-out house."
			active.append([false, "Tobias: the photo", t])
		"done":
			done.append([false, "Tobias: the photo", ""])
	match f.call("package_quest"):
		"carrying":
			active.append([false, "Brenna: the package", "Deliver Brenna's package to Rook at the cemetery."])
		"done":
			done.append([false, "Brenna: the package", ""])
	match f.call("shop_quest"):
		"asked":
			active.append([false, "Hollis: the repair shop", "Clear the scrap around the repair shop to free the door."])
		"open":
			done.append([false, "Hollis: the repair shop", ""])

func _objective() -> String:
	var t: String = main.hud.objective_label.text
	return t.replace("Quest 1: Black Box\n", "")

func _section(box: Node, title: String, color: Color, list: Array) -> void:
	if list.is_empty():
		return
	var h := Label.new()
	h.text = title
	h.add_theme_font_size_override("font_size", 18)
	h.add_theme_color_override("font_color", color)
	box.add_child(h)
	for q in list:
		var l := Label.new()
		l.text = q[1] if str(q[2]) == "" else "%s\n%s" % [q[1], q[2]]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 700
		box.add_child(l)

func close_log() -> void:
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main.quest_log = null
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_J):
		close_log()
		get_viewport().set_input_as_handled()
