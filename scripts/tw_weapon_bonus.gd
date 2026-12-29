extends RefCounted
# Weapon special bonuses, V1 (Outer_Corefall_Weapon_Special_Stats_v1.md, Mitchell, Dec 28). TEST WORLD ONLY. Magnitudes are proposed and wait for Mitchell's approval.
# Fixed per weapon, no random rolls. Common 0, Uncommon 1, Rare 2, Legendary 3 bonuses (RARITY). Base stats in tw_guns.gd are never edited:
# resolve() builds the effective stats from the untouched base each time it is asked, so equipping, putting back and loading a save cannot stack a bonus.
# Keys are the game's weapon ids (guns in tw_guns.GUNS, hand weapons in tw_guns.MELEE, bat/crowbar/knife from the main game).
# Each entry is [effect, change]. A change is a fraction (0.15 is 15 percent; for crit_chance and crit_damage it is percentage points).
# The sheet's ids map by name: forge_sidearm = handgun, studio_shotgun = pump_shotgun, studio_carbine = carbine_rifle, studio_scoped = scoped_rifle,
# new_pipe_rifle = salvage_rifle, new_auto_shotgun = drum_shotgun, new_rail_rifle = astral_judgment, old_dagger = Dagger, and so on.

# Working now in the Test World: damage, spread, recoil, reload, magazine, range. The rest are stored and counted but not active: the game has no
# critical hits, stun, knockback, armor, durability, ready time, melee attack speed or typed (electric) damage yet, and nothing is invented for them.
const ACTIVE := ["damage", "spread", "recoil", "reload", "magazine", "range"]

const BONUS := {
	"Dagger": [["attack_speed", 0.12]],
	"handgun": [["reload", -0.15]],
	"tactical_carbine": [["spread", -0.15], ["recoil", -0.15]],
	"heavy_gatling": [["magazine", 0.2], ["durability", 0.2]],
	"FireAxe": [["knockback", 0.15]],
	"scifi_pistol": [["spread", -0.15], ["crit_chance", 0.05]],
	"scifi_revolver": [["damage", 0.15], ["armor_ignore", 0.1]],
	"scifi_rifle": [["range", 0.15], ["reload", -0.15]],
	"scifi_sniper": [["spread", -0.2], ["crit_damage", 0.2]],
	"pump_shotgun": [["reload", -0.15]],
	"carbine_rifle": [["recoil", -0.12]],
	"scoped_rifle": [["spread", -0.15]],
	"machine_pistol": [["magazine", 0.15]],
	"compact_smg": [["ready", -0.15]],
	"security_smg": [["spread", -0.15], ["recoil", -0.15]],
	"sawed_off": [["ready", -0.15]],
	"drum_shotgun": [["magazine", 0.2], ["reload", -0.12]],
	"battle_rifle": [["damage", 0.12], ["recoil", -0.15]],
	"marksman_rifle": [["range", 0.15], ["crit_chance", 0.05]],
	"light_mg": [["magazine", 0.2], ["recoil", -0.15]],
	"pulse_pistol": [["electric", 0.1], ["energy", -0.1]],
	"arc_carbine": [["electric", 0.12], ["stun", 0.15]],
	"astral_judgment": [["damage", 0.2], ["armor_ignore", 0.2], ["spread", -0.2]],
	"rivet_gun": [["durability", 0.2]],
	"bolt_launcher": [["knockback", 0.2], ["armor_ignore", 0.15]],
	"ShockBaton": [["stun", 0.15]],
	"last_verdict": [["crit_chance", 0.1], ["crit_damage", 0.25], ["spread", -0.15]],
	"undertaker": [["damage", 0.2], ["knockback", 0.2], ["armor_ignore", 0.15]],
	"paradox": [["reload", -0.2], ["magazine", 0.2], ["ready", -0.2]],
	"titanbreaker": [["armor_ignore", 0.2], ["damage", 0.15], ["stun", 0.15]],
	"desperation": [["electric", 0.15], ["energy", -0.15], ["stun", 0.15]],
}

const RARITY := {"bat": 0, "crowbar": 0, "knife": 0, "Dagger": 1, "handgun": 1, "tactical_carbine": 2, "heavy_gatling": 2, "FireAxe": 1, "scifi_pistol": 2, "scifi_revolver": 2, "scifi_rifle": 2, "scifi_sniper": 2, "Hatchet": 0, "pump_shotgun": 1, "carbine_rifle": 1, "scoped_rifle": 1, "holdout_pistol": 0, "machine_pistol": 1, "compact_smg": 1, "security_smg": 2, "double_barrel": 0, "sawed_off": 1, "drum_shotgun": 2, "lever_rifle": 0, "salvage_rifle": 0, "battle_rifle": 2, "marksman_rifle": 2, "light_mg": 2, "pulse_pistol": 2, "arc_carbine": 2, "astral_judgment": 3, "rivet_gun": 1, "bolt_launcher": 2, "Machete": 0, "ShockBaton": 1, "last_verdict": 3, "undertaker": 3, "paradox": 3, "titanbreaker": 3, "desperation": 3}

const LABEL := {
	"damage": "Damage", "spread": "Accuracy: spread", "recoil": "Recoil", "reload": "Reload time", "magazine": "Magazine", "range": "Effective range",
	"crit_chance": "Critical chance", "crit_damage": "Critical damage", "armor_ignore": "Armor ignored", "stun": "Stun chance", "knockback": "Knockback",
	"durability": "Durability", "attack_speed": "Attack speed", "ready": "Ready time", "electric": "Electric damage", "energy": "Energy use",
}

# The weapon's stats with its active bonuses applied once to the base values. Missing base values stay as they are.
static func resolve(base: Dictionary, id: String) -> Dictionary:
	var s: Dictionary = base.duplicate(true)
	for b in BONUS.get(id, []):
		var k: String = b[0]
		var m := 1.0 + float(b[1])
		match k:
			"damage":
				if base.has("damage"):
					s["damage"] = float(base["damage"]) * m
			"spread":
				if base.has("spread"):
					var sp: Array = base["spread"]
					s["spread"] = [float(sp[0]) * m, float(sp[1]) * m]
			"recoil":
				if base.has("kick"):
					s["kick"] = float(base["kick"]) * m
			"reload":
				if base.has("reload"):
					s["reload"] = maxf(0.05, float(base["reload"]) * m)
			"magazine":
				if base.has("size"):
					s["size"] = maxi(int(base["size"]), roundi(float(base["size"]) * m))
			"range":
				if base.has("range"):
					s["range"] = float(base["range"]) * m
	return s

# Short lines for the weapon cards: active bonuses only, with units.
static func lines(id: String) -> Array:
	var out: Array = []
	for b in BONUS.get(id, []):
		if str(b[0]) in ACTIVE:
			out.append(text(b))
	return out

static func text(b: Array) -> String:
	var k: String = b[0]
	var v := float(b[1])
	var n := roundi(absf(v) * 100.0)
	var sg := "+" if v >= 0.0 else "-"
	match k:
		"crit_chance", "crit_damage":
			return "%s %s%d pp" % [LABEL[k], sg, n]
		"armor_ignore", "stun":
			return "%s %d%%" % [LABEL[k], n]
		"electric":
			return "%s %s%d%% of base" % [LABEL[k], sg, n]
	return "%s %s%d%%" % [LABEL[k], sg, n]

# Design check for the report: the number of bonuses must match the rarity, and every id must exist in the game.
static func audit(guns: Dictionary, melee: Dictionary) -> Array:
	var problems: Array = []
	for id in RARITY:
		if not guns.has(id) and not melee.has(id) and not (id in ["bat", "crowbar", "knife"]):
			problems.append("%s: no such weapon in the game" % id)
		if BONUS.get(id, []).size() != int(RARITY[id]):
			problems.append("%s: has %d bonuses, rarity needs %d" % [id, BONUS.get(id, []).size(), RARITY[id]])
	return problems
