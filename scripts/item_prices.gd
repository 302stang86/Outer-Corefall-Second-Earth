extends RefCounted
# GP2 prices (1 GP2 = 1 US dollar). Everything reads data/item_prices.json: a standard (base) price per supply, weapon and clothing/gear item.
# A merchant pays base x rates.sell (times sell_rate_by_rarity) and charges base x rates.buy. All numbers are placeholders Mitchell can edit.
# Item keys: supplies by key ("ration"), weapons by id ("handgun"), clothing and gear by catalogue id.

const PATH := "res://data/item_prices.json"
static var _d: Dictionary = {}

static func _data() -> Dictionary:
	if _d.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_d = j
		if _d.is_empty():
			_d = {"rates": {"sell": 0.4, "buy": 1.25}, "sell_rate_by_rarity": {}, "supplies": {}, "weapons": {}, "items": {}}
	return _d

static func _entry(key: String) -> Dictionary:
	var d := _data()
	for g in ["supplies", "weapons", "items"]:
		if (d[g] as Dictionary).has(key):
			return d[g][key]
	return {}

static func known(key: String) -> bool:
	return not _entry(key).is_empty()

static func base(key: String) -> float:
	return float(_entry(key).get("base", 0.0))

static func rarity(key: String) -> String:
	return str(_entry(key).get("rarity", "C"))

# What a merchant pays you for one (at least 1 GP2 for anything with a price).
static func sell_price(key: String) -> int:
	var b := base(key)
	if b <= 0.0:
		return 0
	var d := _data()
	var r: float = float(d["rates"].get("sell", 0.4)) * float(d["sell_rate_by_rarity"].get(rarity(key), 1.0))
	return maxi(1, int(round(b * r)))

# What a merchant charges you for one.
static func buy_price(key: String) -> int:
	var b := base(key)
	if b <= 0.0:
		return 0
	return maxi(1, int(round(b * float(_data()["rates"].get("buy", 1.25)))))
