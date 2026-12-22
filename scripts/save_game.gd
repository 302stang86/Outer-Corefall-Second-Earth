class_name SaveGame
extends RefCounted
# Save files live in user://saves/. Slot 0 is the autosave; slots 1 to 3 are manual saves.

const DIR := "user://saves/"
const MANUAL_SLOTS := 3
const VERSION := 1

static var load_slot := -1        # set to a slot number to load it when the game scene starts

static func _path(slot: int) -> String:
	return DIR + "slot_%d.json" % slot

static func exists(slot: int) -> bool:
	return FileAccess.file_exists(_path(slot))

static func any_exists() -> bool:
	for s in range(0, MANUAL_SLOTS + 1):
		if exists(s):
			return true
	return false

static func write(slot: int, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(_path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true

static func read(slot: int) -> Dictionary:
	if not exists(slot):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(_path(slot)))
	return d if d is Dictionary else {}

# One line for the slot list, e.g. "Autosave   Day 1  14:30   Quest 1: Black Box".
static func label(slot: int) -> String:
	var name := "Autosave" if slot == 0 else "Slot %d" % slot
	var d := read(slot)
	if d.is_empty():
		return "%s   (empty)" % name
	return "%s   Day %d  %s   %s" % [name, int(d.get("day", 1)), clock(float(d.get("hour", 0.0))), String(d.get("summary", ""))]

static func clock(hour: float) -> String:
	var h := int(hour)
	var m := int((hour - h) * 60.0)
	return "%02d:%02d" % [h, m]
