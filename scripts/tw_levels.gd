extends RefCounted
# Levels and experience points (Mitchell, Dec 28: phase 1). A level raises carry weight, health, stamina, attack and defense.
# The numbers below are my suggestions; he adjusts them here. Experience comes from kills only so far (animals and monsters, see XP in
# tw_wildlife.gd and "xp" in tw_monsters.gd). Quests do not give experience yet.

const MAX_LEVEL := 50                  # Mitchell, Dec 29: max player level is 50
const BASE_WEIGHT_LB := 100.0        # the carry allowance at level 1 (matches the inventory screen)
const WEIGHT_PER := 10.0             # pounds more each level
const HEALTH_PER := 5.0              # maximum health more each level
const STAMINA_PER := 5.0             # maximum stamina more each level
const ATTACK_PER := 0.03             # 3 percent more melee damage each level
const DEFENSE_PER := 0.02            # 2 percent less damage taken each level
# Worn gear adds defense by rarity (Mitchell, Dec 29: rarity sets the numbers). All numbers are my placeholders.
const GEAR_DEFENSE := {"C": 0.005, "U": 0.01, "R": 0.02, "L": 0.03}      # fraction of damage ignored, per worn piece
const GEAR_SLOT_MULT := {"torso_armor": 2.0, "arm_armor": 2.0, "leg_armor": 2.0, "full_body": 2.0, "back": 0.0}      # armor counts double; backpacks and capes give none
const GEAR_CAP := 0.40               # worn gear never gives more than this
const TOTAL_DEFENSE_CAP := 0.75      # level and gear together never ignore more than this
const DEFENSE_CAP := 0.5             # never more than half of the damage ignored

# Experience to go from this level to the next.
static func need(level: int) -> int:
	return 100 * level

static func weight_limit(level: int) -> float:
	return BASE_WEIGHT_LB + WEIGHT_PER * float(level - 1)

static func max_health(level: int) -> float:
	return WorldData.BASE_HEALTH + HEALTH_PER * float(level - 1)

static func max_stamina(level: int) -> float:
	return WorldData.BASE_STAMINA + STAMINA_PER * float(level - 1)

static func attack_mult(level: int) -> float:
	return 1.0 + ATTACK_PER * float(level - 1)

static func defense(level: int) -> float:
	return minf(DEFENSE_PER * float(level - 1), DEFENSE_CAP)

# Defense from what is worn: worn is slot -> item dictionary (tw_field_inventory.gd).
static func gear_defense(worn: Dictionary) -> float:
	var rar: Dictionary = preload("res://scripts/item_rarity.gd").ITEMS
	var total := 0.0
	for slot in worn:
		var it: Dictionary = worn[slot]
		var r: String = str(rar.get(str(it.get("id", "")), ""))
		if GEAR_DEFENSE.has(r):
			total += float(GEAR_DEFENSE[r]) * float(GEAR_SLOT_MULT.get(str(it.get("slot", slot)), 1.0))
	return minf(total, GEAR_CAP)

static func piece_defense(it: Dictionary) -> float:
	var r: String = str(preload("res://scripts/item_rarity.gd").ITEMS.get(str(it.get("id", "")), ""))
	return float(GEAR_DEFENSE.get(r, 0.0)) * float(GEAR_SLOT_MULT.get(str(it.get("slot", "")), 1.0))

static func hud_text(level: int, xp: int) -> String:
	if level >= MAX_LEVEL:
		return "Level %d (max)" % level
	return "Level %d   XP %d / %d" % [level, xp, need(level)]

static func level_up_text(level: int) -> String:
	return "Level %d! Carry %d lb, health %d, stamina %d, attack +%d%%, defense %d%%" % [level, int(weight_limit(level)), int(max_health(level)), int(max_stamina(level)), roundi((attack_mult(level) - 1.0) * 100.0), roundi(defense(level) * 100.0)]
