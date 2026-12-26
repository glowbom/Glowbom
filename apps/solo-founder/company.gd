extends RefCounted

## One weekly action settles all shop subscriptions and operating costs.
const Design := preload("res://design.gd")
const Team := preload("res://team.gd")
const GOAL := 1_000_000_000
const SHOP_VALUE := 5_000
const SHOP_FEE := 10
const BILLS := 250
const MAX_SHOPS := 200_000
const HISTORY_LIMIT := 50
const THRESHOLDS := [1, 25, 500, 10_000]
const JOBS := ["idle", "sales", "hosting", "contract"]
const JOB_LIMIT := 4
# Totals for zero through four teammates on each job, in percent.
const SALES_RATE := [0, 25, 40, 50, 60]
const CONTRACT_RATE := [0, 100, 175, 225, 250]
const HOSTING_DISCOUNT := [0, 0, 10, 20, 30]
const START_JOBS := [
	"idle", "vacant", "vacant", "vacant", "vacant", "vacant",
	"vacant", "vacant", "vacant", "vacant", "vacant", "vacant",
]

var jobs: Array = START_JOBS.duplicate()
var drafts: Array = []
var published: Array = []
var rating := 0
var partner := false
var founder := "Alex"
var name := "PickUp"
var week := 1
var cash := 2_000
var customers := 0
var capacity := 4
var product := 0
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
	product = 0
	jobs = START_JOBS.duplicate()
	drafts = []
	published = []
	rating = 0
	partner = false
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


func hire_cost(index: int) -> int:
	if index < 0 or index >= jobs.size():
		return -1
	if jobs[index] != "vacant":
		return 0
	var hired := jobs.size() - jobs.count("vacant")
	return 1_200 if hired == 1 else 12_000 * (hired - 1)


func hire(index: int) -> bool:
	var cost := hire_cost(index)
	if status != "playing" or cost < 0 or cash <= cost or jobs[index] != "vacant":
		return false
	cash -= cost
	jobs[index] = "idle"
	_record("Hired %s for $%s. Assign a job to get started." % [Team.NAMES[index], _count(cost)])
	return true


func assign(index: int, job: String) -> bool:
	if status != "playing" or index < 0 or index >= jobs.size() or jobs[index] == "vacant":
		return false
	if not JOBS.has(job) or jobs[index] == job or (job != "idle" and jobs.count(job) >= JOB_LIMIT):
		return false
	jobs[index] = job
	_record("%s · %s · %s" % [Team.NAMES[index], job.capitalize(), job_effect(job, index)])
	return true


# Show the whole team's output after assigning the selected teammate.
func job_effect(job: String, index: int = -1) -> String:
	if job == "idle":
		return "No weekly task"
	var staff := jobs.count(job)
	if index >= 0 and index < jobs.size() and jobs[index] != job:
		if staff >= JOB_LIMIT:
			return "Full · %d assigned" % JOB_LIMIT
		staff += 1
	staff = maxi(1, staff)
	var prefix := "%d/%d · " % [staff, JOB_LIMIT]
	match job:
		"sales":
			return prefix + "+%d%% shops/week" % SALES_RATE[staff]
		"hosting":
			if capacity >= MAX_SHOPS:
				return "All servers online"
			if capacity >= _market(product):
				return "Ship v%d to expand" % (product + 1)
			var benefit := "Auto at 80%" if staff == 1 else "%d%% off" % HOSTING_DISCOUNT[staff]
			return prefix + benefit + " · $" + _count(_hosting_cost(staff))
		"contract":
			return prefix + "+$%s/week" % _count(_contract_fee(staff))
		_:
			return ""


func _contract_fee(staff: int) -> int:
	return roundi((150 + customers * 2) * CONTRACT_RATE[staff] / 100.0)


func _hosting_cost(staff: int) -> int:
	return roundi((200 + capacity * 25) * (100 - HOSTING_DISCOUNT[staff]) / 100.0)


func _market(version: int) -> int:
	if version < 1:
		return 0
	if version == 1:
		return 20
	return 500 if version == 2 else MAX_SHOPS


func _next_capacity(version: int) -> int:
	# Legacy saves may have paid for more capacity than this version can fill.
	return maxi(capacity, mini(_market(version), capacity * 5))


# All actions, including drawing releases, use the same agent and billing order.
# A hosting purchase happens after sales and reserves one week's operating costs.
func _settlement(version: int, demand: int, fee: int, expand := false) -> Dictionary:
	var slots := _next_capacity(version) if expand else capacity
	var room := maxi(0, mini(_market(version), slots) - customers)
	var added := mini(demand, room)
	var notes := PackedStringArray()
	var sales := jobs.count("sales")
	if sales > 0 and customers > 0:
		var extra := mini(ceili(customers * SALES_RATE[sales] / 100.0), room - added)
		if extra > 0:
			notes.append("%s via Sales" % _count(extra) if demand > 0 else "Sales +%s" % _count(extra))
			added += extra
	var contracts := _contract_fee(jobs.count("contract"))
	if contracts > 0:
		fee += contracts
		notes.append("Contract +$%s" % _count(contracts))
	var net := weekly_net + added * SHOP_FEE + fee
	var hosts := jobs.count("hosting")
	if hosts > 0 and not expand and _next_capacity(version) > slots:
		var price := _hosting_cost(hosts)
		if (customers + added) * 5 >= slots * 4 and cash + net - price >= BILLS:
			slots = _next_capacity(version)
			net -= price
			notes.append("Hosting -$%s" % _count(price))
	return {
		"added": added, "net": net, "capacity": slots, "disabled": "",
		"agents": " · ".join(notes),
	}


func _plan(id: String, title: String, detail: String, effect: String, totals: Dictionary,
		disabled := "") -> Dictionary:
	if disabled.is_empty() and totals.agents:
		detail += " " + totals.agents
	return {
		"id": id, "title": title, "detail": detail, "effect": effect,
		"net": totals.net if disabled.is_empty() else 0, "disabled": disabled, "totals": totals,
	}


func _launch_cost() -> int:
	return (product + 1) * 100 + customers * 3


func _plans() -> Array:
	var limit := _market(product)
	var gated := capacity >= limit
	var locked := "Ship v%d" % (product + 1) if product > 0 else "Sketch first"
	var reason := "Draw and ship your first app to unlock sales and servers."
	if product > 0:
		reason = "Version %d supports %s shops. Draw and ship v%d to reach more." % [product, _count(limit), product + 1]
	if limit == MAX_SHOPS:
		locked = "At capacity"
		reason = "Your servers have room for all 200,000 shops."

	var demand := maxi(1, customers * product)
	if partner:
		demand = ceili(demand * 1.5)
	if week % 4 == 0:
		demand = ceili(demand * 1.5)
	var pitch := _settlement(product, demand, 0)
	var detail := "Market week! 50% more leads." if week % 4 == 0 else "Demo your pickup app to local stores."
	if customers >= 500 and week % 4 != 0:
		detail = "Pitch a rollout across an international chain."
	var result := "+%s %s" % [_count(pitch.added), "shop" if pitch.added == 1 else "shops"]
	var block := ""
	if customers >= limit:
		block = reason
		result = locked
	elif customers == capacity:
		block = "Servers full. Add servers to sign more shops."
		result = "Servers full"
	elif demand > mini(capacity, limit) - customers:
		detail += " Only %s leads fit." % _count(mini(capacity, limit) - customers)

	var hosts := jobs.count("hosting")
	var price := _hosting_cost(hosts)
	var expansion := _settlement(product, 0, -price, true)
	var server_detail := "Spend $%s to host %s shops." % [_count(price), _count(expansion.capacity)]
	if hosts > 1:
		server_detail += " %d%% team discount." % HOSTING_DISCOUNT[hosts]
	var invoice := 750 + customers * 6
	return [
		_plan("build", "Sketch app", "Draw and ship v%d for $%s." % [product + 1, _count(_launch_cost())],
			"Draw version %d" % (product + 1), {"net": 0, "agents": ""}),
		_plan("pitch", "Pitch shops", detail, result, pitch, block),
		_plan("scale", "Add servers", server_detail,
			locked if gated else "+%s slots" % _count(expansion.capacity - capacity), expansion, reason if gated else ""),
		_plan("work", "Freelance", "Build a menu site for a restaurant." if customers < 25
			else "Teach a paid app workshop.", "+$%s fee" % _count(invoice), _settlement(product, 0, invoice)),
	]


func offers() -> Array:
	if status != "playing":
		return []
	var cards := _plans()
	for card in cards:
		card.erase("totals")
	return cards


func launch_plan(score: int) -> Dictionary:
	var reason := ""
	if status != "playing" or _has_story():
		reason = "Resolve the current story first."
	elif drafts.is_empty() or not _valid_drawing(drafts):
		reason = "Sketch your app before shipping."
	elif published and Design.same_layout(drafts,published):
		reason = "Change the layout or add a new feature first."
	elif score < 50 or score > 100:
		reason = "Reach 50 points to ship."
	elif Design.evaluate(drafts, product + 1).score != score:
		reason = "Test your current sketch before shipping."
	if reason:
		return {"net": 0, "added": 0, "disabled": reason, "agents": "", "capacity": capacity}
	var demand := 1 + floori((score - 50) / 15.0)
	if customers > 0:
		demand = ceili(customers * score / 100.0)
	return _settlement(product + 1, demand, -_launch_cost())


func launch(score: int) -> bool:
	var plan := launch_plan(score)
	if plan.disabled:
		return false
	product += 1
	rating = score
	published = drafts.duplicate(true)
	drafts = []
	var unit := "shop" if plan.added == 1 else "shops"
	_commit(plan, "Shipped v%d · %d/100 · +%s %s" % [product, rating, _count(plan.added), unit])
	return true


func _record(message: String) -> void:
	if status == "playing" and product > 0 and customers >= _market(product):
		message += " · Ship v%d to grow" % (product + 1)
	history.push_front(message)
	if history.size() > HISTORY_LIMIT:
		history.pop_back()


func _apply(changes: Dictionary) -> void:
	for field in changes:
		set(field, changes[field])


func _commit(plan: Dictionary, message: String) -> void:
	customers += plan.added
	capacity = plan.capacity
	cash = maxi(0, cash + plan.net)
	week += 1
	match status:
		"lost":
			_record("You ran out of cash and shut down the app.")
		"won":
			_record("200,000 shops. One founder. A billion-dollar company!")
		_:
			if plan.agents:
				message += " · " + plan.agents
			_record(message)


func choose(id: String) -> bool:
	if status != "playing" or _has_story() or id == "build":
		return false
	for card in _plans():
		if card.id == id and card.disabled.is_empty():
			_commit(card.totals, "%s · %s" % [card.title, card.effect])
			return true
	return false


# The milestone count is enough to reconstruct an unresolved story on resume.
func _has_story() -> bool:
	return status == "playing" and milestones < THRESHOLDS.size() and customers >= THRESHOLDS[milestones]


func _payment(title: String, amount: int) -> Dictionary:
	return {"title": title, "effect": "+$%s cash" % _count(amount), "changes": {"cash": cash + amount}}


func _servers(title: String) -> Dictionary:
	var slots := _next_capacity(product)
	if slots == capacity:
		var vacancy := jobs.find("vacant")
		if vacancy != -1:
			var team := jobs.duplicate()
			team[vacancy] = "idle"
			return {"title": "Hire " + Team.NAMES[vacancy], "effect": "No hiring fee", "changes": {"jobs": team}}
		return _payment("License your case study", 3_000 + customers * 7)
	return {"title": title, "effect": "%s total slots" % _count(slots), "changes": {"capacity": slots}}


func _story() -> Dictionary:
	if not _has_story():
		return {}
	match milestones:
		0:
			return {
				"title": "Two orders for Sam",
				"text": "Your first bakery mixed up two orders for Sam. The baker can pay you to label bags or introduce you to a sponsor for your infrastructure.",
				"options": [_payment("Label orders by hand", 600), _servers("Take the server credits")],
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
				"text": "An airport chain needs pickup after midnight. They offer a consulting fee or a booth at every airport they serve.",
				"options": [_payment("Consult on night shifts", 20_000),
					{"title": "Open demo booths", "effect": "+50% pitch leads", "changes": {"partner": true}}],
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
		"version": 3, "founder": founder, "name": name, "week": week, "cash": cash,
		"customers": customers, "capacity": capacity, "product": product, "milestones": milestones,
		"status": status, "history": history.duplicate(),
		"jobs": jobs.duplicate(), "drafts": drafts.duplicate(true), "published": published.duplicate(true),
		"rating": rating, "partner": partner,
	}


# JSON numbers become floats on import. Accept only whole, JS-safe values.
func _integer(value: Variant, minimum: int, maximum := 9_007_199_254_740_991) -> bool:
	return (value is int or value is float) and value >= minimum and value <= maximum and value == int(value)


func _valid_drawing(strokes: Variant) -> bool:
	if not strokes is Array or strokes.size() > 32:
		return false
	for stroke in strokes:
		if not stroke is Array or stroke.size() < 4 or stroke.size() > 512 or stroke.size() % 2 != 0:
			return false
		for i in stroke.size():
			var point: Variant = stroke[i]
			if not (point is float or point is int) or not is_finite(point):
				return false
			if point < 0 or point > (320 if i % 2 == 0 else 480):
				return false
	return true


func _valid_jobs(team: Variant, version: int) -> bool:
	var size := 3 if version == 2 else Team.NAMES.size()
	var limit := 1 if version == 2 else JOB_LIMIT
	if not team is Array or team.size() != size or not team[0] is String or team[0] == "vacant":
		return false
	for job in team:
		if not job is String or (job != "vacant" and not JOBS.has(job)):
			return false
		if job != "vacant" and job != "idle" and team.count(job) > limit:
			return false
	return true


func _restore_drawing(strokes: Array) -> Array:
	# Godot compares nested arrays by numeric type. Restore whole-pixel points
	# as integers so reloading cannot turn the last drawing into a new design.
	var copy := strokes.duplicate(true)
	for stroke in copy:
		for i in stroke.size():
			if int(stroke[i]) == stroke[i]:
				stroke[i] = int(stroke[i])
	return copy


func restore(data: Dictionary) -> bool:
	if not _integer(data.get("version"), 1, 3):
		return false
	for key in ["founder", "name"]:
		if not data.get(key) is String or data[key].strip_edges().is_empty() or data[key].length() > 64:
			return false
	if not _integer(data.get("week"), 1) or not _integer(data.get("cash"), 0):
		return false
	if not _integer(data.get("product"), 1 if data.version == 1 else 0, int(data.week) + 3):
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
	if data.version >= 2:
		if not _valid_drawing(data.get("drafts")) or not _valid_drawing(data.get("published")):
			return false
		if not _valid_jobs(data.get("jobs"), int(data.version)) or not _integer(data.get("rating"), 0, 100):
			return false
		if not data.get("partner") is bool or (data.product == 0 and data.customers > 0):
			return false
		if data.published.is_empty():
			if data.rating != 0:
				return false
		elif data.rating < 50 or data.product == 0:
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
	jobs = START_JOBS.duplicate()
	if data.version == 1:
		drafts = []
		published = []
		rating = 0
		partner = false
	else:
		drafts = _restore_drawing(data.drafts)
		published = _restore_drawing(data.published)
		# Version 2's three desks map to Pulse, Bruna and Athina in order.
		for i in data.jobs.size():
			jobs[i] = data.jobs[i]
		rating = int(data.rating)
		partner = data.partner
	return true
