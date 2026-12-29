extends RefCounted
# Monster levels (Mitchell, Dec 29): every monster has a level. The level range depends on the crater, so the same kinds come back in
# later craters at higher levels as they unlock. All numbers are my placeholders; edit them here.
# A kind's sheet stats (health, attack, experience) are its stats at BASE_LEVEL. Each level above or below changes them by the steps below.

const RANGES := {      # crater id -> kind -> [lowest level, highest level]
	"vespera": {"dromak": [4, 6], "minsect": [1, 3], "fox": [1, 3], "wolf": [3, 6]},
	"orrery": {"dromak": [14, 18], "minsect": [10, 13], "fox": [8, 12], "wolf": [12, 16]},
}
const FALLBACK := [1, 3]
const BASE_LEVEL := {"dromak": 4, "minsect": 1, "fox": 1, "wolf": 3}
const ANIMAL_MAX := 20          # Mitchell, Dec 29: wolves and foxes top out at level 20 (deer, rabbits, dogs and cats have no level)
const ANIMALS := ["fox", "wolf"]
const HEALTH_STEP := 0.12        # more health per level above the base level
const DAMAGE_STEP := 0.06        # more attack damage per level above the base level
const XP_STEP := 0.15            # more experience per level above the base level
const LEVEL_FLOOR := 0.5         # a stat never drops below half of the sheet value

static func roll(crater_id: String, kind: String, rng: RandomNumberGenerator) -> int:
	var r: Array = RANGES.get(crater_id, {}).get(kind, FALLBACK)
	var v := rng.randi_range(int(r[0]), int(r[1]))
	return mini(v, ANIMAL_MAX) if ANIMALS.has(kind) else v

static func _f(kind: String, lvl: int, step: float) -> float:
	return maxf(LEVEL_FLOOR, 1.0 + step * float(lvl - int(BASE_LEVEL.get(kind, 1))))

static func health_mult(kind: String, lvl: int) -> float:
	return _f(kind, lvl, HEALTH_STEP)

static func damage_mult(kind: String, lvl: int) -> float:
	return _f(kind, lvl, DAMAGE_STEP)

static func xp_mult(kind: String, lvl: int) -> float:
	return _f(kind, lvl, XP_STEP)

# Chance that a dead monster also carries a piece of gear, and the rarity weights, from its level.
static func gear_chance(lvl: int) -> float:
	return minf(0.10 + 0.02 * float(lvl), 0.6)

static func rarity_pick(lvl: int, rng: RandomNumberGenerator) -> String:
	var u := clampf(float(lvl - 3) * 3.0, 0.0, 35.0)
	var r := clampf(float(lvl - 12) * 2.0, 0.0, 20.0)
	var l := clampf(float(lvl - 30) * 0.5, 0.0, 3.0)
	var roll := rng.randf() * 100.0
	if roll < l:
		return "L"
	if roll < l + r:
		return "R"
	if roll < l + r + u:
		return "U"
	return "C"

# Name tag colour: green when the monster is well below the player, yellow close to the player's level, red when well above.
static func tag_color(lvl: int, player_level: int) -> Color:
	if lvl >= player_level + 5:
		return Color(1.0, 0.3, 0.25)
	if lvl >= player_level - 2:
		return Color(1.0, 0.85, 0.3)
	return Color(0.55, 0.95, 0.5)
