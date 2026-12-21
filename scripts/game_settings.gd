class_name GameSettings
extends RefCounted
# Player settings, saved to user://settings.cfg. The main menu edits them; the game reads them.

const PATH := "user://settings.cfg"

static var volume := 0.8             # 0..1
static var mouse_sensitivity := 0.003
static var invert_y := false
static var fullscreen := false
static var fov := 70.0

static func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		volume = cf.get_value("game", "volume", volume)
		mouse_sensitivity = cf.get_value("game", "mouse_sensitivity", mouse_sensitivity)
		invert_y = cf.get_value("game", "invert_y", invert_y)
		fullscreen = cf.get_value("game", "fullscreen", fullscreen)
		fov = cf.get_value("game", "fov", fov)
	apply()

static func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("game", "volume", volume)
	cf.set_value("game", "mouse_sensitivity", mouse_sensitivity)
	cf.set_value("game", "invert_y", invert_y)
	cf.set_value("game", "fullscreen", fullscreen)
	cf.set_value("game", "fov", fov)
	cf.save(PATH)

static func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(max(volume, 0.0001)))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
