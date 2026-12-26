class_name GameState
extends RefCounted
# Simple story flags used by dialogue conditions. Example condition: {"black_box": "return"}.
# A condition value can also be a list: {"black_box": ["to_wreck", "search"]} means any of them.

static var flags: Dictionary = {}
static var gender: String = "male"      # chosen on the title screen
static var skip_menu := false          # set when restarting a test so the title screen is skipped
static var test_world_active := true   # the added world content (ruined homes, cemetery, wildlife, chores, ragdoll, sounds ...). On in the real game and the Test World alike since the 2026-12-25 merge
static var test_play := false          # true only while the New Game > Test World start is in use (debug keys, Restart returns to the title)
static var relief_world := false        # set just before a reload so the next crater is built with the Test World relief (TwRelief)
static var pending_test := ""           # gender chosen for a Test World start that is waiting for that reload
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
		elif not _same(have, want):
			return false
	return true

# Comparing a flag that was never set (false) with a text value like "start" is an error in Godot,
# so values of different kinds simply count as not equal.
static func _same(a: Variant, b: Variant) -> bool:
	var ta := typeof(a)
	var tb := typeof(b)
	if ta == tb:
		return a == b
	var na: bool = ta == TYPE_INT or ta == TYPE_FLOAT
	var nb: bool = tb == TYPE_INT or tb == TYPE_FLOAT
	if na and nb:
		return float(a) == float(b)
	return false
