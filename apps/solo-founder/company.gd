extends RefCounted

## One weekly action settles all shop subscriptions and operating costs.
const GOAL := 1_000_000_000
const SHOP_VALUE := 5_000
const SHOP_FEE := 10
const BILLS := 250
const MAX_SHOPS := 200_000
const HISTORY_LIMIT := 50
const THRESHOLDS := [1, 25, 500, 10_000]
const FEATURES := [
	"Let customers pick a time slot.",
	"Send a text when an order is ready.",
	"Support multiple pickup counters.",
	"Add a map of nearby stores.",
	"Translate pickup instructions.",
	"Let regulars reorder in one tap.",
]

var founder := "Alex"
var name := "PickUp"
var week := 1
var cash := 2_000
var customers := 0
var capacity := 4
var product := 1
var milestones := 0
var history: Array[String] = []

var valuation: int:
	get:
		return customers * SHOP_VALUE

var weekly_net: int:
	get:
		return customers * SHOP_FEE - BILLS

var status: String:
	get:
		return _status(cash, customers)


func setup(founder_name: String, company_name: String) -> void:
	founder = founder_name.strip_edges().left(64)
	name = company_name.strip_edges().left(64)
	if founder.is_empty():
		founder = "Alex"
	if name.is_empty():
		name = "PickUp"
	week = 1
	cash = 2_000
	customers = 0
	capacity = 4
	product = 1
	milestones = 0
	history.clear()


func _status(balance: int, shops: int) -> String:
	if balance <= 0:
		return "lost"
	return "won" if shops * SHOP_VALUE >= GOAL else "playing"


func _count(n: int) -> String:
	var digits := str(n)
	for i in range(digits.length() - 3, 0, -3):
		digits = digits.insert(i, ",")
	return digits


func _pitch_detail(demand: int) -> String:
	if customers == 0:
		return "A bakery needs a pickup app. Show the owner your prototype."
	if customers == capacity:
		return "Your servers are full. Expand before signing more shops."
	var event: String
	if week % 4 == 0:
		event = "Market week! 50% more leads."
	elif customers < 25:
		event = "The baker invites you to the farmers’ market."
	elif customers < 500:
		event = "A café chain wants to speed up the morning rush."
	elif customers < 10_000:
		event = "An airport operator wants a demo at every terminal."
	else:
		event = "An international retailer wants to try your app."
	if demand > capacity - customers:
		event += " Only %s of %s leads will fit." % [_count(capacity - customers), _count(demand)]
	return event


func _next_capacity() -> int:
	return mini(MAX_SHOPS, capacity * 5)


# The preview and the committed week both use these plans.
func _plans() -> Array:
	var demand := 1
	if customers > 0:
		demand = customers * product
		if week % 4 == 0:
			demand = ceili(demand * 1.5)
	var added := mini(demand, capacity - customers)
	var unit := "shop" if added == 1 else "shops"
	var slots := _next_capacity()
	var invoice := 750 + customers * 6
	var cost := product * 100 + customers * 3
	var hosting := 200 + capacity * 25
	var feature: String = FEATURES[product - 1] if product <= FEATURES.size() else "Speed up checkout for large chains."
	return [
		{
			"id": "build", "title": "Build product",
			"detail": "%s Spend $%s to attract more shops per pitch." % [feature, _count(cost)],
			"effect": "+1 product level", "net": weekly_net - cost, "disabled": "",
			"changes": {"product": product + 1},
			"result": "Shipped version %d. Each shop now brings %d leads per pitch." % [product + 1, product + 1],
		},
		{
			"id": "pitch", "title": "Pitch shops", "detail": _pitch_detail(demand),
			"effect": "+%s %s" % [_count(added), unit],
			"net": weekly_net + added * SHOP_FEE if added > 0 else 0,
			"disabled": "" if added > 0 else "Servers full. Add servers to sign more shops.",
			"changes": {"customers": customers + added},
			"result": "The bakery signed up! Your first paying customer." if customers == 0
				else "%s new %s signed up for pickup." % [_count(added), unit],
		},
		{
			"id": "scale", "title": "Add servers",
			"detail": "Spend $%s to host up to %s shops." % [_count(hosting), _count(slots)]
				if slots > capacity else "Your servers can handle every shop in the market.",
			"effect": "+%s slots" % _count(slots - capacity),
			"net": weekly_net - hosting if slots > capacity else 0,
			"disabled": "" if slots > capacity else "You have space for all 200,000 shops.",
			"changes": {"capacity": slots},
			"result": "Servers online. You can now host %s shops." % _count(slots),
		},
		{
			"id": "work", "title": "Freelance",
			"detail": "Build a menu site for a neighborhood restaurant." if customers < 25
				else "Teach a paid workshop on building a pickup app.",
			"effect": "+$%s fee" % _count(invoice),
			"net": weekly_net + invoice, "disabled": "",
			"changes": {},
			"result": "Freelance invoice paid. You earned $%s before bills." % _count(invoice),
		},
	]


func offers() -> Array:
	if status != "playing":
		return []
	var cards := _plans()
	for card in cards:
		card.erase("changes")
		card.erase("result")
	return cards


func _record(message: String) -> void:
	history.push_front(message)
	if history.size() > HISTORY_LIMIT:
		history.pop_back()


func _apply(changes: Dictionary) -> void:
	for field in changes:
		set(field, changes[field])


func choose(id: String) -> bool:
	if status != "playing" or _has_story():
		return false
	for plan in _plans():
		if plan.id != id or not plan.disabled.is_empty():
			continue
		_apply(plan.changes)
		cash = maxi(0, cash + plan.net)
		week += 1
		match status:
			"lost":
				_record("You ran out of cash and shut down the app.")
			"won":
				_record("200,000 shops. One founder. A billion-dollar company!")
			_:
				_record(plan.result)
		return true
	return false


# The milestone count is enough to reconstruct an unresolved story on resume.
func _has_story() -> bool:
	return status == "playing" and milestones < THRESHOLDS.size() and customers >= THRESHOLDS[milestones]


func _payment(title: String, amount: int) -> Dictionary:
	return {"title": title, "effect": "+$%s cash" % _count(amount), "changes": {"cash": cash + amount}}


func _upgrade(title: String, levels: int) -> Dictionary:
	var effect := "+%d product %s" % [levels, "level" if levels == 1 else "levels"]
	return {"title": title, "effect": effect, "changes": {"product": product + levels}}


func _servers(title: String) -> Dictionary:
	if capacity == MAX_SHOPS:
		return _upgrade("Get the engineering tools", 2)
	var slots := _next_capacity()
	return {"title": title, "effect": "%s total slots" % _count(slots), "changes": {"capacity": slots}}


func _story() -> Dictionary:
	if not _has_story():
		return {}
	match milestones:
		0:
			return {
				"title": "Two orders for Sam",
				"text": "Two Sams walked out with each other’s cakes. The baker offers to pay for a day of hand labeling. Or you could put a unique code on every receipt.",
				"options": [_payment("Label orders by hand", 600), _upgrade("Build pickup codes", 1)],
			}
		1:
			return {
				"title": "The first 25 shops",
				"text": "Subscriptions cover your bills. A hosting company wants to sponsor your story. Do you take their technology or a speaking fee?",
				"options": [_servers("Take the server credits"), _payment("Give a paid talk", 4_500)],
			}
		2:
			return {
				"title": "The overnight shift",
				"text": "An airport chain needs pickup after midnight. They’ll pay for a private version or share their routing software if you make it work for everyone.",
				"options": [_payment("Build the private version", 20_000), _upgrade("Share the software", 2)],
			}
		_:
			return {
				"title": "A rival shuts down",
				"text": "A competitor is closing its doors. The owner offers you a choice of their infrastructure or a contract to move their data.",
				"options": [_servers("Take over the servers"), _payment("Move the data", 550_000)],
			}


func dilemma() -> Dictionary:
	var event := _story()
	for option in event.get("options", []):
		option.erase("changes")
	return event


func decide(index: int) -> bool:
	var options: Array = _story().get("options", [])
	if index < 0 or index >= options.size():
		return false
	var choice: Dictionary = options[index]
	_apply(choice.changes)
	milestones += 1
	_record("%s · %s" % [choice.title, choice.effect])
	return true


func to_dict() -> Dictionary:
	return {
		"version": 1, "founder": founder, "name": name, "week": week, "cash": cash,
		"customers": customers, "capacity": capacity, "product": product, "milestones": milestones,
		"status": status, "history": history.duplicate(),
	}


# JSON numbers become floats on import. Accept only whole, JS-safe values.
func _integer(value: Variant, minimum: int, maximum := 9_007_199_254_740_991) -> bool:
	return (value is int or value is float) and value >= minimum and value <= maximum and value == int(value)


func restore(data: Dictionary) -> bool:
	if not _integer(data.get("version"), 1, 1):
		return false
	for key in ["founder", "name"]:
		if not data.get(key) is String or data[key].strip_edges().is_empty() or data[key].length() > 64:
			return false
	if not _integer(data.get("week"), 1) or not _integer(data.get("cash"), 0):
		return false
	if not _integer(data.get("product"), 1, int(data.week) + 3):
		return false
	if not _integer(data.get("capacity"), 4, MAX_SHOPS) or not _integer(data.get("customers"), 0, int(data.capacity)):
		return false
	if not _integer(data.get("milestones"), 0, THRESHOLDS.size()):
		return false
	if data.milestones > 0 and data.customers < THRESHOLDS[int(data.milestones) - 1]:
		return false
	if not data.get("status") is String or data.status != _status(int(data.cash), int(data.customers)):
		return false
	if not data.get("history") is Array or data.history.size() > HISTORY_LIMIT:
		return false
	for line in data.history:
		if not line is String or line.length() > 160:
			return false
	# Replace the current campaign only after every field passes validation.
	founder = data.founder
	name = data.name
	week = int(data.week)
	cash = int(data.cash)
	customers = int(data.customers)
	capacity = int(data.capacity)
	product = int(data.product)
	milestones = int(data.milestones)
	history.assign(data.history)
	return true
