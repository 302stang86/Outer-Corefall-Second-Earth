class_name GameState
extends RefCounted
# Simple story flags used by dialogue conditions. Example condition: {"black_box": "return"}.
# A condition value can also be a list: {"black_box": ["to_wreck", "search"]} means any of them.

static var flags: Dictionary = {}
static var gender: String = "male"      # chosen on the title screen
static var skip_menu := false          # set when restarting a test so the title screen is skipped
static var player_name: String = ""   # chosen in the first conversation with Shela

static func reset() -> void:
	flags.clear()

static func set_flag(key: String, value: Variant) -> void:
	flags[key] = value

static func get_flag(key: String) -> Variant:
	return flags.get(key, false)

static func check(conditions: Dictionary) -> bool:
	for key in conditions:
		var want: Variant = conditions[key]
		var have: Variant = get_flag(key)
		if want is Array:
			if not (have in want):
				return false
		elif have != want:
			return false
	return true
