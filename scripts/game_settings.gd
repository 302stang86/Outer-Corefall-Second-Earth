class_name GameSettings
extends RefCounted
# Player settings, saved to user://settings.cfg. The main menu edits them; the game reads them.

const PATH := "user://settings.cfg"

static var volume := 0.8             # 0..1
static var mouse_sensitivity := 0.003
static var invert_y := false
static var fullscreen := false
static var fov := 70.0
static var pad_mode := false          # false = keyboard and mouse, true = Xbox controller
static var pad_look := 3.2            # right stick turn speed, radians per second
static var pad_binds := {}            # action -> {"t": "b" button or "a" trigger axis, "i": index}; missing = default

static func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		volume = cf.get_value("game", "volume", volume)
		mouse_sensitivity = cf.get_value("game", "mouse_sensitivity", mouse_sensitivity)
		invert_y = cf.get_value("game", "invert_y", invert_y)
		fullscreen = cf.get_value("game", "fullscreen", fullscreen)
		fov = cf.get_value("game", "fov", fov)
		pad_mode = cf.get_value("game", "pad_mode", pad_mode)
		pad_look = cf.get_value("game", "pad_look", pad_look)
		var pb = cf.get_value("pad", "binds", {})
		if pb is Dictionary:
			for a in PAD_DEFAULT:
				var v = pb.get(a, null)
				if v is Dictionary and v.has("t") and v.has("i"):
					pad_binds[a] = {"t": String(v["t"]), "i": int(v["i"])}
	apply()

static func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("game", "volume", volume)
	cf.set_value("game", "mouse_sensitivity", mouse_sensitivity)
	cf.set_value("game", "invert_y", invert_y)
	cf.set_value("game", "fullscreen", fullscreen)
	cf.set_value("game", "fov", fov)
	cf.set_value("game", "pad_mode", pad_mode)
	cf.set_value("game", "pad_look", pad_look)
	cf.set_value("pad", "binds", pad_binds)
	cf.save(PATH)

static func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(max(volume, 0.0001)))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

# ---------------------------------------------------------------- controller bindings
const PAD_ACTIONS := ["move_left", "move_right", "move_forward", "move_back", "jump", "crouch", "run", "block",
	"look_left", "look_right", "look_up", "look_down", "pad_attack", "pad_interact", "pad_prev", "pad_next", "pad_pause"]

static func _axis(action: String, axis: int, value: float, dz: float = 0.2) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	InputMap.action_add_event(action, e)
	InputMap.action_set_deadzone(action, dz)

static func _btn(action: String, button: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)

# Adds or removes the Xbox controller bindings, depending on the chosen play mode.
static func apply_input() -> void:
	for a in PAD_ACTIONS:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		for e in InputMap.action_get_events(a):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(a, e)
	if not pad_mode:
		return
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0, 0.15)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0, 0.15)
	_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0, 0.15)
	_axis("move_back", JOY_AXIS_LEFT_Y, 1.0, 0.15)
	_axis("look_left", JOY_AXIS_RIGHT_X, -1.0, 0.15)
	_axis("look_right", JOY_AXIS_RIGHT_X, 1.0, 0.15)
	_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0, 0.15)
	_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0, 0.15)
	_btn("pad_pause", JOY_BUTTON_START)
	for a in PAD_DEFAULT:
		var b: Dictionary = pad_bind(a)
		if b["t"] == "b":
			_btn(a, int(b["i"]))
		else:
			_axis(a, int(b["i"]), 1.0, 0.4)

const PAD_DEFAULT := {
	"jump": {"t": "b", "i": JOY_BUTTON_A}, "crouch": {"t": "b", "i": JOY_BUTTON_B},
	"run": {"t": "b", "i": JOY_BUTTON_LEFT_STICK}, "pad_interact": {"t": "b", "i": JOY_BUTTON_X},
	"pad_attack": {"t": "a", "i": JOY_AXIS_TRIGGER_RIGHT}, "block": {"t": "a", "i": JOY_AXIS_TRIGGER_LEFT},
	"pad_prev": {"t": "b", "i": JOY_BUTTON_LEFT_SHOULDER}, "pad_next": {"t": "b", "i": JOY_BUTTON_RIGHT_SHOULDER}}

const BTN_FULL := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 7: "Left stick click", 8: "Right stick click",
	9: "Left bumper", 10: "Right bumper", 11: "D-pad up", 12: "D-pad down", 13: "D-pad left", 14: "D-pad right"}
const BTN_SHORT := {7: "L3", 8: "R3", 9: "LB", 10: "RB", 11: "D-pad up", 12: "D-pad down", 13: "D-pad left", 14: "D-pad right"}

static func pad_bind(action: String) -> Dictionary:
	return pad_binds.get(action, PAD_DEFAULT[action])

static func pad_label(action: String, short: bool = false) -> String:
	var b: Dictionary = pad_bind(action)
	var i := int(b["i"])
	if b["t"] == "a":
		if i == JOY_AXIS_TRIGGER_LEFT:
			return "LT" if short else "Left trigger"
		if i == JOY_AXIS_TRIGGER_RIGHT:
			return "RT" if short else "Right trigger"
		return "Axis %d" % i
	if short and BTN_SHORT.has(i):
		return BTN_SHORT[i]
	return BTN_FULL.get(i, "Button %d" % i)

# Gives a button or trigger to an action. If another action already used it, the two swap.
static func set_pad_bind(action: String, kind: String, index: int) -> void:
	var old: Dictionary = pad_bind(action).duplicate()
	for other in PAD_DEFAULT:
		if other == action:
			continue
		var ob: Dictionary = pad_bind(other)
		if ob["t"] == kind and int(ob["i"]) == index:
			pad_binds[other] = old
	pad_binds[action] = {"t": kind, "i": index}
	apply_input()
	save_settings()

static func reset_pad_binds() -> void:
	pad_binds.clear()
	apply_input()
	save_settings()

# Button names for on-screen prompts.
static func interact_key() -> String:
	return pad_label("pad_interact", true) if pad_mode else "E"

static func interact_prompt() -> String:
	return "[" + pad_label("pad_interact", true) + "]" if pad_mode else "[E or click]"

static func interact_key() -> String:
	return pad_label("pad_interact", true) if pad_mode else "E"

static func controls_text() -> String:
	if pad_mode:
		return "Left stick  walk      Right stick  look      %s  run      %s  crouch      %s  jump\n%s  talk, search, open      %s  attack      %s  block\n%s and %s  change item      Start  pause menu      D-pad and A in menus" % [
			pad_label("run"), pad_label("crouch"), pad_label("jump"), pad_label("pad_interact"), pad_label("pad_attack"),
			pad_label("block"), pad_label("pad_prev"), pad_label("pad_next")]
	return "W A S D  walk      Shift  run      Ctrl or C  crouch      Space  jump\nE (or click when a prompt shows)  talk, search, open\nLeft click  attack      Right click or Q  block\n1 to 6  quick slots      Esc  pause menu"
