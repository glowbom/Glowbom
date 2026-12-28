extends RefCounted
## A quoted daily price may change for new accounts. Old cohorts keep their book value.
const Config := preload("res://custom_config.gd")
const Startups := preload("res://startups.gd")
const CONDITIONS := {
	"quality":"with a live design score of 80+",
	"morning":"before noon",
	"social":"with social trials waiting",
	"first":"on the first growth task today",
	"evening":"from 17:00",
	"revision":"from version 2",
	"crew":"with an agent on operations",
	"survey":"on even days",
}

static func qualifies(company, condition: String) -> bool:
	match condition:
		"quality": return company.rating>=80
		"morning": return company.clock.hour<12
		"social": return company.publicity.pending>0
		"first": return not company.pitched_today
		"evening": return company.clock.hour>=17
		"revision": return company.product>=2
		"crew": return company.jobs.has("hosting")
		"survey": return company.week%2==0
		_: return false

# A v8 save can contain an already-paid growth quote from before the
# overflow cap. Keep its original nine fields and settle that job once.
static func valid_actions(actions: Variant, classic := false) -> bool:
	if not actions is Dictionary:
		return false
	for key in ["growth","scale","capacity","scale_note"]:
		if not preload("res://story_pack.gd")._text(actions.get(key),100 if key=="scale_note" else 18):
			return false
	if classic:
		return actions.size()==5 and _whole(actions.get("min_fill_pct"),1,100)
	if actions.size()!=9 and (actions.size()!=11 or not _whole(actions.get("min_fill_pct"),1,100)
			or not _whole(actions.get("bridge_pct"),0,200)):
		return false
	return actions.get("bonus_if") in CONDITIONS and _whole(actions.get("bonus_pct"),0,200) \
		and _whole(actions.get("cost_pct"),25,200) and _whole(actions.get("on_demand"),0,1000) \
		and (_whole(actions.get("batch"),0,0) or _whole(actions.get("batch"),2,20))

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
	if not data.get("classic") is Dictionary or data.classic.size()!=Startups.IDS.size():
		return "Keep all eight classic startup IDs in business.classic."
	for id in Startups.IDS:
		if not valid_actions(data.classic.get(id),true):
			return "Check the labels, scale_note and min_fill_pct (1–100) in business.classic."+id+"."
	if not data.get("order") is Array or data.order.size()!=Startups.NEW_IDS.size() or not data.get("terms") is Dictionary:
		return "Use all eight ventures in business.order and business.terms."
	for id in Startups.NEW_IDS:
		var entry: Variant = data.terms.get(id)
		if id not in data.order or not entry is Dictionary:
			return "Include "+id+" once in business.order and supply its terms."
		var path: String = "business.terms."+id
		if not valid_actions(entry.get("actions")) or entry.actions.size()!=11:
			return path+" needs valid action labels, a growth bonus and expansion terms. See VENTURES.txt."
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
