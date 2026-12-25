class_name TwSfx
extends RefCounted
# Test World only: short sound effects for animal bites and knockdowns, body falls and quad impacts (ChatGPT sound design spec).
# Files are CC0 and come from the CB-assetslow library (assets/audio/sfx, see CREDITS.txt). One sound per event, a gap between repeats of the
# same cue, played at the place it happened with the normal 3D fall-off.

const DIR := "res://assets/audio/sfx/"
const SETS := {
	"wolf_bite": ["animal_melee_sound_48kHz_16bit_0_63s_01_s47", "bite_small_48kHz_16bit_0_38s_01_s35"],
	"wolf_knockdown": ["heavy_thud_48kHz_16bit_0_51s_01_s12", "roar_03_48kHz_16bit_0_46s_01_s57"],
	"fox_hit_yelp": ["creature_hurt_48kHz_16bit_0_47s_04_s57", "creature_hurt_48kHz_16bit_0_49s_03_s57"],
	"body_grass_thud": ["impact_soft_heavy_48kHz_16bit_0_57s_01_s12", "impact_soft_medium_003_48kHz_16bit_0_14s_01_s12"],
	"body_dirt_thud": ["heavy_thud_48kHz_16bit_0_57s_02_s12", "heavy_thud_48kHz_16bit_0_51s_01_s12"],
	"body_hard_thud": ["impact_plank_medium_48kHz_16bit_0_5s_01_s12", "impact_generic_light_48kHz_16bit_0_14s_01_s12"],
	"body_roll_rustle": ["cloth_heavy_48kHz_16bit_0_37s_01_s35", "cloth_48kHz_16bit_0_41s_01_s35"],
	"quad_minor_bump": ["impact_metal_light_48kHz_16bit_0_35s_01_s12", "impact_metal_light_48kHz_16bit_0_25s_02_s12"],
	"quad_severe_impact": ["impact_plate_heavy_48kHz_16bit_0_49s_01_s12", "impact_plate_heavy_48kHz_16bit_0_35s_02_s12", "metal_heavy_48kHz_16bit_0_36s_02_s12"],
	"quad_roll_contact": ["impact_plate_medium_004_48kHz_16bit_0_53s_01_s12", "metal_fork_scrape_48kHz_16bit_0_87s_02_s32"],
}
static var _cache := {}
static var _last := {}

static func play(from: Node, key: String, at: Vector3, gain_db := 0.0, pitch := 1.0, gap := 0.3) -> void:
	if from == null or not GameState.test_world_active or not SETS.has(key):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(key, -100000)) < int(gap * 1000.0):
		return
	_last[key] = now
	var names: Array = SETS[key]
	var nm := String(names[randi() % names.size()])
	var st = _cache.get(nm)
	if st == null:
		st = load(DIR + nm + ".ogg")
		if st == null:
			return
		_cache[nm] = st
	var p := AudioStreamPlayer3D.new()
	p.stream = st
	p.volume_db = gain_db
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.unit_size = 8.0
	p.max_distance = 110.0
	var root := from.get_tree().current_scene
	if root == null:
		return
	root.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
