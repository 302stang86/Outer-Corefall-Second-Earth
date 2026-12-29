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

static func hud_text(level: int, xp: int) -> String:
	if level >= MAX_LEVEL:
		return "Level %d (max)" % level
	return "Level %d   XP %d / %d" % [level, xp, need(level)]

static func level_up_text(level: int) -> String:
	return "Level %d! Carry %d lb, health %d, stamina %d, attack +%d%%, defense %d%%" % [level, int(weight_limit(level)), int(max_health(level)), int(max_stamina(level)), roundi((attack_mult(level) - 1.0) * 100.0), roundi(defense(level) * 100.0)]
