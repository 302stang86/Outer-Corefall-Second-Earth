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
	_axis("block", JOY_AXIS_TRIGGER_LEFT, 1.0, 0.4)
	_axis("pad_attack", JOY_AXIS_TRIGGER_RIGHT, 1.0, 0.4)
	_btn("jump", JOY_BUTTON_A)
	_btn("crouch", JOY_BUTTON_B)
	_btn("run", JOY_BUTTON_LEFT_STICK)
	_btn("pad_interact", JOY_BUTTON_X)
	_btn("pad_prev", JOY_BUTTON_LEFT_SHOULDER)
	_btn("pad_next", JOY_BUTTON_RIGHT_SHOULDER)
	_btn("pad_pause", JOY_BUTTON_START)

# Button names for on-screen prompts.
static func interact_key() -> String:
	return "X" if pad_mode else "E"

static func interact_prompt() -> String:
	return "[X]" if pad_mode else "[E or click]"

static func controls_text() -> String:
	if pad_mode:
		return "Left stick  walk      Right stick  look      Left stick click  run      B  crouch      A  jump\nX  talk, search, open      Right trigger  attack      Left trigger  block\nLeft and right bumper  change item      Start  pause menu      D-pad and A in menus"
	return "W A S D  walk      Shift  run      Ctrl or C  crouch      Space  jump\nE (or click when a prompt shows)  talk, search, open\nLeft click  attack      Right click or Q  block\n1 to 6  quick slots      Esc  pause menu"
