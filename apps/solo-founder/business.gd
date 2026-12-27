extends RefCounted
## A quoted daily price may change for new accounts. Old cohorts keep their book value.
const Config := preload("res://custom_config.gd")
const Startups := preload("res://startups.gd")

static func price(track: String) -> int:
	if track in Startups.NEW_IDS:
		return int(Config.section("business").terms[track].price)
	return int(Config.section("gameplay").economy.subscription)

static func cost(track: String) -> int:
	return int(Config.section("business").terms[track].cost) if track in Startups.NEW_IDS else 0

static func label(track: String) -> String:
	return Config.section("business").terms[track].label if track in Startups.NEW_IDS else ""

static func _whole(n: Variant, low: int, high: int) -> bool:
	return (n is float or n is int) and n>=low and n<=high and n==int(n)

static func validate(data: Dictionary) -> String:
	if not data.get("order") is Array or data.order.size()!=Startups.NEW_IDS.size() or not data.get("terms") is Dictionary:
		return "Use all eight ventures in business.order and business.terms."
	for id in Startups.NEW_IDS:
		var entry: Variant = data.terms.get(id)
		if id not in data.order or not entry is Dictionary:
			return "Include "+id+" once in business.order and supply its terms."
		var path: String = "business.terms."+id
		if not _whole(entry.get("price"),1,1000) or not _whole(entry.get("cost"),0,int(entry.price)-1):
			return path+" needs a price of 1–1000 and a lower, nonnegative cost."
		if not preload("res://story_pack.gd")._text(entry.get("label"),24):
			return path+" needs a short cost label."
		if not entry.get("offers") is Array or entry.offers.size()!=2:
			return path+" needs two first customer offers."
		var affordable := false
		for row in entry.offers:
			if not row is Dictionary or row.size()!=4 or not _whole(row.get("cash"),-100000,100000) or not _whole(row.get("points"),0,10) or not _whole(row.get("trials"),0,1000):
				return path+" needs whole dollar amounts within ±100000, 0–10 points and 0–1000 trials."
			if not preload("res://story_pack.gd")._text(row.get("outcome"),100):
				return path+" needs an outcome of 1–100 characters per offer."
			affordable = affordable or row.cash>=0
		if not affordable:
			return path+" needs at least one offer with no upfront expense."
	return ""
