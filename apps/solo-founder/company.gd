extends RefCounted

## Founder tasks settle on the studio clock. Only sleep runs the daily ledger.
const Clock := preload("res://day_clock.gd")
const Audience := preload("res://audience.gd")
const Funding := preload("res://funding.gd")
const Design := preload("res://design.gd")
const Hypothesis := preload("res://hypothesis.gd")
const Startups := preload("res://startups.gd")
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
const MAX_POINTS := 10
const POINT_VALUE := 10
const MAX_IDEA_LENGTH := 120
const PILOT_FEE := 150
const LEGACY_TRACKS := ["bakery", "language"]
const MARKETS := {
	"ping": {
		"unit": "group", "event": "Campus kickoff",
		"pitch": "Get a pickup game going with one ping.", "rollout": "Bring one-tap meetups to campus clubs nationwide.",
		"gig": "Make a poster for an open mic.", "contract": "Plan a citywide scavenger hunt.",
	},
	"rides": {
		"unit": "rider", "event": "Festival weekend",
		"pitch": "Match fans heading home after the encore.", "rollout": "Offer shared rides across a whole tour.",
		"gig": "Draw a venue’s pickup map.", "contract": "Plan shuttle routes for a festival.",
	},
	"inbox": {
		"unit": "shop", "event": "Drop day",
		"pitch": "Draft replies for a sold-out sneaker drop.", "rollout": "Pitch one inbox across a retail network.",
		"gig": "Write a shop’s return policy.", "contract": "Train an online retailer’s support team.",
	},
	"orbit": {
		"unit": "crew", "event": "Forestry expo",
		"pitch": "Show a forest crew last summer’s satellite images.", "rollout": "Demo wildfire alerts to a parks agency.",
		"gig": "Map a park’s hiking trails.", "contract": "Build a satellite image archive.",
	},
	"robots": {
		"unit": "warehouse", "event": "Logistics fair",
		"pitch": "Run a robot dispatch demo on the loading dock.", "rollout": "Pitch a national fulfillment network.",
		"gig": "Label the aisles at a local depot.", "contract": "Design a simulator for warehouse staff.",
	},
	"clips": {
		"unit": "streamer", "event": "Creator convention",
		"pitch": "Turn last night’s stream into a highlight reel.", "rollout": "Pitch instant replays to a creator network.",
		"gig": "Caption a streamer’s funniest moments.", "contract": "Edit a tournament trailer.",
	},
	"bakery": {
		"unit": "shop", "event": "Market day",
		"pitch": "Demo your pickup app to local stores.", "rollout": "Pitch a rollout across an international chain.",
		"gig": "Build a menu site for a restaurant.", "contract": "Teach a paid app workshop.",
	},
	"language": {
		"unit": "school", "event": "Teachers’ conference",
		"pitch": "Try your Spanish flashcards in class.", "rollout": "Pitch a district-wide Spanish program.",
		"gig": "Tutor a beginner Spanish class.", "contract": "Record a Spanish audio course.",
	},
}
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
var track := "bakery"
var ideas: Dictionary = Startups.pitches()
var parked: Dictionary = {}
var points := 0
var meeting: Dictionary = {}
var clock := Clock.new()
var task := {}
var pitched_today := false
var audience := Audience.new()
var funding := Funding.new()
# The original save format calls each business turn a week.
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

var daily_net: int:
	get:
		return customers * SHOP_FEE - BILLS

var status: String:
	get:
		return _status(cash, customers)


func setup(founder_name: String, company_name: String, startup_track: String = "bakery") -> void:
	track = startup_track if startup_track in Startups.IDS else "bakery"
	founder = founder_name.strip_edges().left(64)
	name = company_name.strip_edges().left(64)
	if founder.is_empty():
		founder = "Alex"
	if name.is_empty():
		name = Startups.DEFAULTS[track]
	ideas = Startups.pitches()
	parked = {}
	points = 0
	meeting = {}
	week = 1
	clock = Clock.new()
	task = {}
	pitched_today = false
	audience = Audience.new()
	funding = Funding.new()
	cash = 2_000
	capacity = 4
	jobs = START_JOBS.duplicate()
	_activate({})
	history.clear()


func set_idea(track_id: String, idea: String) -> bool:
	if task or status != "playing" or track_id not in Startups.IDS:
		return false
	ideas[track_id] = idea.strip_edges().left(MAX_IDEA_LENGTH)
	return true


# Only the active project earns revenue and contributes to valuation. Shared
# resources (including prepaid server slots) stay with the company.
func _project() -> Dictionary:
	return {
		"product": product, "customers": customers, "milestones": milestones, "partner": partner,
		"drafts": drafts.duplicate(true), "published": published.duplicate(true), "rating": rating,
	}


func _activate(project: Dictionary) -> void:
	product = project.get("product", 0)
	customers = project.get("customers", 0)
	milestones = project.get("milestones", 0)
	partner = project.get("partner", false)
	drafts = project.get("drafts", [])
	published = project.get("published", [])
	rating = project.get("rating", 0)


func pivot(id: String) -> bool:
	if task or status != "playing" or _has_story() or id == track or id not in Startups.IDS:
		return false
	if product > 0 or not drafts.is_empty():
		parked[track] = _project()
	var paused := " · %s %s paused" % [_count(customers), unit(customers)] if customers else ""
	funding.pivot()
	track = id
	_activate(parked.get(id, {}))
	parked.erase(id)
	_record("Pivoted to " + Startups.TITLES[id] + paused)
	return true


func unit(count: int = 2) -> String:
	var noun: String = MARKETS[track].unit
	return noun if count == 1 else noun + "s"


func savings() -> int:
	return points * POINT_VALUE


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
	if status != "playing" or cost < 0 or spendable_cash() <= cost or jobs[index] != "vacant":
		return false
	cash -= cost
	_join(index)
	_record("Hired %s for $%s. Assign a job to get started." % [Team.NAMES[index], _count(cost)])
	return true


func _join(index: int) -> void:
	jobs[index] = "idle"
	_meet(0, index, "hire")


func _meet(first: int, second: int, kind: String) -> void:
	var reward := 3 if kind == "work" and jobs[first] != jobs[second] else 2
	var gain := mini(reward, MAX_POINTS - points)
	points += gain
	meeting = {"pair": [first, second], "week": week, "gain": gain, "kind": kind, "track": track}
	var verb := "welcomed" if kind == "hire" else "met with"
	var benefit := "Project points full"
	if gain > 0:
		benefit = "+%d project point%s" % [gain, "" if gain == 1 else "s"]
	_record("%s %s %s · %s" % [Team.NAMES[first], verb, Team.NAMES[second], benefit], false)


func _daily_meeting() -> void:
	var active := []
	for i in jobs.size():
		if jobs[i] != "idle" and jobs[i] != "vacant":
			active.append(i)
	var size := active.size()
	if size < 2:
		return
	# Rotate through every pair, starting with the most distant desks.
	# Opposite desks on an even roster meet only once per cycle.
	var pairs := []
	for offset in range(floori(size / 2.0), 0, -1):
		for i in (offset if offset * 2 == size else size):
			pairs.append([active[i], active[(i + offset) % size]])
	var pair: Array = pairs[(week - 1) % pairs.size()]
	_meet(pair[0], pair[1], "work")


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
		return "No daily task"
	var staff := jobs.count(job)
	if index >= 0 and index < jobs.size() and jobs[index] != job:
		if staff >= JOB_LIMIT:
			return "Full · %d assigned" % JOB_LIMIT
		staff += 1
	staff = maxi(1, staff)
	var prefix := "%d/%d · " % [staff, JOB_LIMIT]
	match job:
		"sales":
			return prefix + "+%d%% %s/day" % [SALES_RATE[staff], unit()]
		"hosting":
			if capacity >= MAX_SHOPS:
				return "All servers online"
			if capacity >= _market(product):
				return "Ship v%d to expand" % (product + 1)
			var benefit := "Auto at 80%" if staff == 1 else "%d%% off" % _hosting_discount(staff)
			return prefix + benefit + " · $" + _count(_hosting_cost(staff))
		"contract":
			return prefix + "+$%s/day" % _count(_contract_fee(staff))
		_:
			return ""


func _contract_fee(staff: int) -> int:
	return roundi((150 + customers * 2) * CONTRACT_RATE[staff] / 100.0)


# At 25 groups or riders, the founder chooses a promotion partner or a
# project-specific alternative. Both choices travel with the saved project.
func _chose_alternative(id: String) -> bool:
	return track == id and milestones >= 2 and not partner


func _hosting_discount(staff: int) -> int:
	return HOSTING_DISCOUNT[staff] + (20 if _chose_alternative("rides") else 0)


func _hosting_cost(staff: int) -> int:
	return roundi((200 + capacity * 25) * (100 - _hosting_discount(staff)) / 100.0)


func _market(version: int) -> int:
	if version < 1:
		return 0
	if version == 1:
		return 20
	return 500 if version == 2 else MAX_SHOPS


func _next_capacity(version: int) -> int:
	# Legacy saves may have paid for more capacity than this version can fill.
	return maxi(capacity, mini(_market(version), capacity * 5))


# Agent jobs use the closing customer base, once per night. This includes
# subscribers signed earlier today, regardless of how many tasks were done.
func night_plan() -> Dictionary:
	var slots := capacity
	var room := maxi(0, mini(_market(product), slots) - customers)
	var added := 0
	var notes := PackedStringArray()
	if not pitched_today and _chose_alternative("ping"):
		added = mini(ceili(customers * 0.2), room)
		if added > 0:
			notes.append("Meetups +%s" % _count(added))
	var sales := jobs.count("sales")
	if sales > 0:
		var extra := mini(ceili(customers * SALES_RATE[sales] / 100.0), room - added)
		if extra > 0:
			added += extra
			notes.append("Sales +%s" % _count(extra))
	var contracts := _contract_fee(jobs.count("contract"))
	if contracts > 0:
		notes.append("Contract +$%s" % _count(contracts))
	var net := daily_net + added * SHOP_FEE + contracts
	var hosts := jobs.count("hosting")
	if hosts > 0 and _next_capacity(product) > slots:
		var price := _hosting_cost(hosts)
		if (customers + added) * 5 >= slots * 4 and cash + net - price >= BILLS:
			slots = _next_capacity(product)
			net -= price
			notes.append("Hosting -$%s" % _count(price))
	return {"added": added, "net": net, "capacity": slots, "agents": " · ".join(notes)}


func _plan(id: String, title: String, detail: String, effect: String, net: int,
		disabled := "", added := 0) -> Dictionary:
	return {
		"id": id, "title": title, "detail": detail, "effect": effect,
		"net": net if disabled.is_empty() else 0, "disabled": disabled, "added": added,
	}


func _launch_cost(discount_points: int) -> int:
	return (product + 1) * 100 + customers * 3 - discount_points * POINT_VALUE


func _plans(hosts: int) -> Array:
	var market: Dictionary = MARKETS[track]
	var limit := _market(product)
	var gated := capacity >= limit
	var locked := "Ship v%d" % (product + 1) if product > 0 else "Sketch first"
	var reason := "Draw and ship your first app to unlock sales and servers."
	if product > 0:
		reason = "Version %d supports %s %s. Draw and ship v%d to reach more." % [product, _count(limit), unit(), product + 1]
	if limit == MAX_SHOPS:
		locked = "At capacity"
		reason = "Your servers have room for all 200,000 %s." % unit()

	var demand := maxi(1, customers * product)
	var detail: String = market.rollout if customers >= 500 else market.pitch
	if partner:
		demand = ceili(demand * 1.5)
	if week % 4 == 0:
		demand = ceili(demand * 1.5)
		detail = market.event + "! 50% more leads."
	var added := mini(demand, maxi(0, mini(capacity, limit) - customers))
	var result := "+%s %s" % [_count(added), unit(added)]
	var block := ""
	if customers >= limit:
		block = reason
		result = locked
	elif customers == capacity:
		block = "Servers full. Add servers to sign more %s." % unit()
		result = "Servers full"
	elif demand > mini(capacity, limit) - customers:
		detail += " Only %s leads fit." % _count(mini(capacity, limit) - customers)

	var price := _hosting_cost(hosts)
	var expansion := _next_capacity(product)
	var server_detail := "Spend $%s to host %s %s." % [_count(price), _count(expansion), unit()]
	if _chose_alternative("rides"):
		server_detail += " %d%% off with drivers." % _hosting_discount(hosts)
	elif hosts > 1:
		server_detail += " %d%% team discount." % HOSTING_DISCOUNT[hosts]
	var invoice := 750 + customers * 6
	var gig: String = market.gig if customers < 25 else market.contract
	var sketch := "%s · Ship v%d for $%s." % [Design.brief(product + 1, track).title, product + 1, _count(_launch_cost(points))]
	if points:
		sketch += " Team saves $%d." % savings()
	return [
		_plan("build", "Sketch app", sketch, "Draw version %d" % (product + 1), 0),
		_plan("pitch", "Pitch " + unit(), detail, result, 0, block, added),
		_plan("scale", "Add servers", server_detail,
			locked if gated else "+%s slots" % _count(expansion - capacity), -price, reason if gated else ""),
		_plan("work", "Freelance", gig, "+$%s fee" % _count(invoice), invoice),
	]


func offers() -> Array:
	if status != "playing" or task:
		return []
	var cards := _plans(jobs.count("hosting"))
	for card in cards:
		if card.id != "build" and not card.disabled:
			card.disabled = clock.schedule_error(card.id)
			if card.disabled:
				card.effect = "Tomorrow"
				card.net = 0
	return cards


func launch_plan(score: int) -> Dictionary:
	var reason := ""
	var pilot := 0
	if task:
		reason = "Finish your current task first."
	elif status != "playing" or _has_story():
		reason = "Resolve the current story first."
	elif drafts.is_empty() or not _valid_drawing(drafts):
		reason = "Sketch your app before shipping."
	elif published and Design.same_layout(drafts,published):
		reason = "Change the layout or add a new feature first."
	elif score < 50 or score > 100:
		reason = "Reach 50 points to ship."
	else:
		var report := Design.evaluate(drafts, product + 1, track)
		if report.score != score:
			reason = "Test your current sketch before shipping."
		else:
			reason = clock.schedule_error("build")
			pilot = _pilot(report)
	if reason:
		return {"net": 0, "added": 0, "disabled": reason, "pilot": 0}
	return _release_plan(score, points, pilot)


func _pilot(report: Dictionary) -> int:
	var idea: String = ideas[track]
	return PILOT_FEE if not idea.is_empty() and report.group[Hypothesis.group(idea)] >= 20 else 0


func _release_plan(score: int, discount: int, pilot: int) -> Dictionary:
	var demand := 1 + floori((score - 50) / 15.0)
	if customers > 0:
		demand = ceili(customers * score / 100.0)
	var room := maxi(0, mini(_market(product + 1), capacity) - customers)
	return {"added": mini(demand, room), "net": pilot - _launch_cost(discount), "pilot": pilot, "disabled": ""}


func launch(score: int) -> bool:
	if launch_plan(score).disabled:
		return false
	_start_task("build")
	return true


func choose(id: String) -> bool:
	if task or status != "playing" or _has_story() or id == "build":
		return false
	for card in offers():
		if card.id == id and not card.disabled:
			_start_task(id)
			return true
	return false


# Freeze only the inputs that hiring and reassignment can change. Quotes and
# rewards are derived from game rules, never trusted from a saved balance delta.
func _start_task(id: String) -> void:
	task = {"id": id, "start": clock.timestamp()}
	if id == "scale":
		task.hosts = jobs.count("hosting")
	elif id == "build":
		task.points = points
	clock.paused = false


func task_end() -> float:
	return clock.finish_minute(task.id, task.start)


func task_title() -> String:
	match task.id:
		"work": return "Freelance"
		"pitch": return "Pitching " + unit()
		"scale": return "Adding servers"
		_: return "Launching v%d" % (product + 1)


func _pending_release() -> Dictionary:
	var report := Design.evaluate(drafts, product + 1, track)
	var plan := _release_plan(report.score, task.points, _pilot(report))
	plan.score = report.score
	return plan


func spendable_cash() -> int:
	match task.get("id", ""):
		"scale": return maxi(0, cash - _hosting_cost(task.hosts))
		"build": return maxi(0, cash + mini(0, _pending_release().net))
		_: return cash


func _ship(plan: Dictionary) -> String:
	product += 1
	rating = plan.score
	published = drafts.duplicate(true)
	drafts = []
	var message := "Shipped v%d · %d/100 · +%s %s" % [product, rating, _count(plan.added), unit(plan.added)]
	if task.points:
		message += " · Saved $%d" % (task.points * POINT_VALUE)
		points -= task.points
	if plan.pilot:
		message += " · Pilot +$%d" % plan.pilot
	return message


# Both real-time play and the optional jump use this single completion path.
func finish_task() -> bool:
	if task.is_empty() or status != "playing" or _has_story():
		return false
	clock.elapsed = maxf(clock.elapsed, task_end())
	var plan: Dictionary
	var message: String
	if task.id == "build":
		plan = _pending_release()
		message = _ship(plan)
	else:
		for card in _plans(task.get("hosts", 0)):
			if card.id == task.id:
				plan = card
				break
		message = "%s · %s" % [plan.title, plan.effect]
		if task.id == "scale":
			capacity = _next_capacity(product)
		elif task.id == "pitch":
			pitched_today = true
	task = {}
	customers += plan.added
	cash = maxi(0, cash + plan.net)
	_result(message)
	return true


func _record(message: String, show_hint := true) -> void:
	if show_hint and status == "playing" and product > 0 and customers >= _market(product):
		message += " · Ship v%d to grow" % (product + 1)
	history.push_front(message.left(160))
	if history.size() > HISTORY_LIMIT:
		history.pop_back()


func _apply(changes: Dictionary) -> void:
	for field in changes:
		if field == "hire":
			_join(changes.hire)
		else:
			set(field, changes[field])


func metrics() -> Dictionary:
	var data := audience.stats(track, customers)
	data.merge({
		"track": track, "day": week, "rating": rating, "product": product,
		"cash": cash, "customers": customers, "revenue": customers * SHOP_FEE,
	})
	return data


func live_signups() -> int:
	if not product:
		return 0
	var estimate := audience.signups(customers, rating, jobs.count("sales"))
	return floori(estimate * minf(1.0, clock.elapsed / Clock.BEDTIME))


func pitch_investors() -> bool:
	if status != "playing" or _has_story() or not funding.pitch(metrics()):
		return false
	_record("Sent investors the " + Startups.TITLES[track] + " pitch.", false)
	return true


func respond(accept: bool) -> bool:
	if status != "playing" or _has_story() or funding.state != "offer":
		return false
	if accept:
		var amount := funding.accept()
		if amount <= 0:
			return false
		cash += amount
		_record("Raised $%s. You own %.1f%% of %s." % [_count(amount), funding.founder, name], false)
	elif funding.decline():
		_record("Passed on funding. Your ownership is unchanged.", false)
	else:
		return false
	return true


func rest() -> bool:
	if task or status != "playing" or _has_story():
		return false
	var plan := night_plan()
	var balance := "+$" if plan.net >= 0 else "-$"
	var message := "Day %d · %s%s after bills" % [week, balance, _count(absi(plan.net))]
	customers += plan.added
	capacity = plan.capacity
	cash = maxi(0, cash + plan.net)
	_daily_meeting()
	if product:
		audience.settle(track, customers, rating, jobs.count("sales"), clock.focus)
	clock.elapsed = 0.0
	pitched_today = false
	week += 1
	var before := funding.state
	funding.advance(metrics())
	if funding.state != before and funding.state in ["pending", "offer", "cooldown"]:
		var update := funding.info(metrics())
		_record("Investors · " + update.title + ". " + update.text, false)
	if plan.agents:
		message += " · " + plan.agents
	_result(message)
	return true


func _result(message: String) -> void:
	match status:
		"lost":
			_record("You ran out of cash and shut down the app.")
		"won":
			_record("200,000 %s. One founder. A billion-dollar company!" % unit())
		_:
			_record(message)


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
			return {"title": "Hire " + Team.NAMES[vacancy], "effect": "No hiring fee", "changes": {"hire": vacancy}}
		return _payment("License your case study", 3_000 + customers * 7)
	return {"title": title, "effect": "%s total slots" % _count(slots), "changes": {"capacity": slots}}


# Each row supplies the story and two choices, with an optional reward type.
# The partner option moves between milestones to fit each market's story.
const STORIES := {
	"ping": [
		["Six friends, one tap", "Jay filled the court in minutes. The rec center offers to pay you to host a three-on-three game or introduce a tech sponsor.",
			"Host the game", "Take server credits"],
		["Buzz or a weekly habit?", "Campus clubs want a viral ping challenge. The regulars want a weekly meetup where each group brings new friends. Which do you back?",
			"Run weekly meetups", "Start the challenge", "meetups"],
		["A ping after dark", "Half the city showed up to see a meteor shower. A planetarium offers a fee to host the next watch party or a grant to handle the rush.",
			"Host the watch party", "Fund more servers"],
		["Midnight in every city", "A festival wants a wave of pings at midnight in each time zone. Take its production fee or share its global server network.",
			"Produce the countdown", "Use festival servers"],
	],
	"rides": [
		["Two gates, one car", "Liv and another fan booked the same ride from opposite gates. The venue will pay for a pickup guide or help fund dispatch servers.",
			"Map the meeting spot", "Fund dispatch servers"],
		["Seats or passengers?", "The venue can put your app on every ticket. A driver co-op can share its dispatch servers instead. You can sign one deal.",
			"Team up with drivers", "Get on the tickets", "drivers"],
		["The encore runs late", "Fans missed the last train. A promoter offers a fee to staff the ride desk at future shows or a grant to handle the extra requests.",
			"Staff the ride desk", "Add server capacity"],
		["The stadium tour", "Three stadiums empty at once. A tour manager offers a contract to plan the exits or spare capacity on the ticketing servers.",
			"Plan the exits", "Use ticketing servers"],
	],
	"inbox": [
		["Sold out in a minute", "June has 500 messages about a sold-out sneaker. She offers a fee to write a restock notice or spare server space.",
			"Write the notice", "Use spare servers"],
		["The midnight queue", "A streetwear collective wants a live demo at midnight. Take a speaker fee or get a spot in every member’s seller guide.",
			"Give the demo", "Join the guide", "partner"],
		["Two sizes too small", "A shoe brand mixed up its size chart. It can pay you to draft exchange replies or sponsor your support tools.",
			"Draft exchange replies", "Take server credits"],
		["The global drop", "A retailer is opening its first worldwide sale. It offers a contract for multilingual replies or access to its servers.",
			"Write a reply guide", "Share their servers"],
	],
	"orbit": [
		["The glowing ridge", "Eli spots a greenhouse glowing in the satellite image. The crew offers a fee to map similar buildings or a research grant.",
			"Map the greenhouses", "Fund image servers"],
		["A sky full of clouds", "A university has years of cloud-free forest images. The lab can pay you to catalog them or share its computing budget.",
			"Catalog the archive", "Use lab servers"],
		["The lookout reunion", "A retired lookout collected a century of fire maps. Take a fee to digitize them or tour forest stations with the exhibit.",
			"Digitize the maps", "Tour the stations", "partner"],
		["A second satellite", "A new satellite brings twice as many images. Its operator offers a contract to stitch panoramas or space in its data center.",
			"Stitch panoramas", "Take server space"],
	],
	"robots": [
		["Aisle 4, twice", "Mina found two aisles with the same number. Her warehouse can pay for a digital floor plan or share its spare servers.",
			"Draw the floor plan", "Use spare servers"],
		["The robot relay", "A trade show wants a robot relay. The organizers offer a fee for building the course or a chance to meet every exhibitor.",
			"Build the course", "Meet exhibitors", "partner"],
		["The night crew", "A depot wants a training game for the night shift. Take a design fee or ask its technology fund to sponsor dispatch servers.",
			"Design the game", "Fund dispatch servers"],
		["A million parcels", "A carrier breaks its holiday shipping record. It can pay you to replay the busiest hour or give you its seasonal server fleet.",
			"Recreate rush hour", "Take the servers"],
	],
	"clips": [
		["Blink and you miss it", "Rin landed the trick just before the stream ended. Take a fee to cut a slow-motion replay or a sponsor’s server credits.",
			"Cut the replay", "Take server credits"],
		["A day on air", "A charity stream runs for 24 hours. Its producer offers a fee for a recap or spare rendering servers after the show.",
			"Edit the recap", "Use render servers"],
		["Clip of the year", "A creator awards show wants a highlight montage. Take an editing fee or put your app in every nominee’s welcome kit.",
			"Edit the montage", "Join the welcome kit", "partner"],
		["A decade of streams", "A streaming network turns ten. It offers a contract to cut a retrospective or a share of its video servers.",
			"Cut the retrospective", "Share video servers"],
	],
	"bakery": [
		["Two orders for Sam", "Your first bakery mixed up two orders for Sam. The baker can pay you to label bags or introduce you to a sponsor for your infrastructure.",
			"Label orders by hand", "Take the server credits"],
		["The first 25 shops", "Subscriptions cover your bills. A hosting company wants to sponsor your story. Do you take their technology or a speaking fee?",
			"Give a paid talk", "Take the server credits"],
		["The overnight shift", "An airport chain needs pickup after midnight. They offer a consulting fee or a booth at every airport they serve.",
			"Consult on night shifts", "Open demo booths", "partner"],
		["A rival shuts down", "A competitor is closing its doors. The owner offers you a choice of their infrastructure or a contract to move their data.",
			"Move the data", "Take over the servers"],
	],
	"language": [
		["¿Cómo se dice?", "Your first class is off to a street market. Their teacher can pay for a set of Spanish food cards or introduce you to a tech sponsor.",
			"Make the food cards", "Take the server credits"],
		["Pen pals in Puebla", "Your first 25 schools cover the bills. A teacher in Puebla invites you to join a school exchange or teach a paid lesson on writing letters.",
			"Teach the lesson", "Join the exchange", "partner"],
		["No signal on the bus", "Students lose their connection on the ride home. A district offers a contract for printed study packs or a grant for your app.",
			"Print study packs", "Fund more servers"],
		["The Spanish spelling bee", "The national finals are next week. The organizers will share their streaming servers or pay to license your Spanish word lists.",
			"License the lists", "Share their servers"],
	],
}
const PAYMENTS := [600, 4_500, 20_000, 550_000]


func _story() -> Dictionary:
	if not _has_story():
		return {}
	var story: Array = STORIES[track][milestones]
	var primary := _payment(story[2], PAYMENTS[milestones])
	var other: Dictionary
	var reward: String = story[4] if story.size() > 4 else "servers"
	if reward == "servers":
		other = _servers(story[3])
	else:
		other = {"title": story[3], "effect": "+50% pitch leads", "changes": {"partner": true}}
		if reward in ["meetups", "drivers"]:
			var effect := "+20% groups on non-pitch days" if reward == "meetups" else "20% off server upgrades"
			primary = {"title": story[2], "effect": effect, "changes": {"partner": false}}
	var options := [primary, other] if milestones % 2 == 0 else [other, primary]
	return {"title": story[0], "text": story[1], "options": options}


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
	var data := _project()
	data.merge({
		"version": 8, "task": task.duplicate(), "pitched_today": pitched_today,
		"clock": clock.to_dict(), "funding": funding.to_dict(),
		"audience": audience.cohorts.duplicate(true),
		"founder": founder, "name": name, "week": week, "cash": cash,
		"track": track, "points": points, "meeting": meeting.duplicate(true),
		"ideas": ideas.duplicate(), "parked": parked.duplicate(true),
		"capacity": capacity, "status": status, "history": history.duplicate(), "jobs": jobs.duplicate(),
	})
	return data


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


func _tracks(version: int) -> Array:
	return Startups.IDS if version >= 6 else LEGACY_TRACKS


func _valid_meeting(event: Variant, team: Array, current_week: int, version: int) -> bool:
	if not event is Dictionary:
		return false
	if event.is_empty():
		return true
	if version >= 5 and event.get("track") not in _tracks(version):
		return false
	if event.get("kind") not in ["hire", "work"] or not event.get("pair") is Array or event.pair.size() != 2:
		return false
	var onboarding: bool = event.kind == "hire"
	if not _integer(event.get("week"), 1, current_week if onboarding else current_week - 1):
		return false
	if not _integer(event.get("gain"), 0, 2 if onboarding else 3):
		return false
	for index in event.pair:
		if not _integer(index, 0, team.size() - 1) or team[int(index)] == "vacant":
			return false
	return event.pair[0] != event.pair[1] and (not onboarding or event.pair[0] == 0)


func _valid_project(project: Dictionary, current_week: int, slots: int, legacy := false) -> bool:
	if not _integer(project.get("product"), 1 if legacy else 0, current_week * 5 + 3):
		return false
	if not _integer(project.get("customers"), 0, slots) or not _integer(project.get("milestones"), 0, THRESHOLDS.size()):
		return false
	if project.milestones > 0 and project.customers < THRESHOLDS[int(project.milestones) - 1]:
		return false
	if legacy:
		return true
	if not _valid_drawing(project.get("drafts")) or not _valid_drawing(project.get("published")):
		return false
	if not _integer(project.get("rating"), 0, 100) or not project.get("partner") is bool:
		return false
	if project.product == 0 and (project.customers > 0 or project.partner):
		return false
	if project.published.is_empty():
		return project.rating == 0
	return project.rating >= 50 and project.product > 0


func _valid_parked(other: Variant, data: Dictionary) -> bool:
	if not other is Dictionary or not _valid_project(other, int(data.week), int(data.capacity)):
		return false
	# Neither a pending decision nor a completed campaign can be parked.
	if other.customers >= MAX_SHOPS or (other.product == 0 and other.drafts.is_empty()):
		return false
	return other.milestones == THRESHOLDS.size() or other.customers < THRESHOLDS[int(other.milestones)]


func _valid_pivot(data: Dictionary) -> bool:
	var tracks := _tracks(int(data.version))
	if not data.get("ideas") is Dictionary or data.ideas.size() != tracks.size():
		return false
	for key in tracks:
		if not data.ideas.get(key) is String or data.ideas[key].length() > MAX_IDEA_LENGTH:
			return false
	if not data.get("parked") is Dictionary:
		return false
	if data.version == 5:
		return data.parked.is_empty() or _valid_parked(data.parked, data)
	for id in data.parked:
		if id not in tracks or id == data.track or not _valid_parked(data.parked[id], data):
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


func _restore_project(project: Dictionary, legacy := false) -> Dictionary:
	return {
		"product": int(project.product), "customers": int(project.customers), "milestones": int(project.milestones),
		"partner": false if legacy else project.partner, "rating": 0 if legacy else int(project.rating),
		"drafts": [] if legacy else _restore_drawing(project.drafts),
		"published": [] if legacy else _restore_drawing(project.published),
	}


func _valid_task(data: Dictionary, time: Clock) -> bool:
	if not data.get("task") is Dictionary or not data.get("pitched_today") is bool:
		return false
	var pending: Dictionary = data.task
	if pending.is_empty():
		return true
	if data.status != "playing" or pending.get("id") not in Clock.HOURS:
		return false
	if data.milestones < THRESHOLDS.size() and data.customers >= THRESHOLDS[int(data.milestones)]:
		return false
	var start: Variant = pending.get("start")
	if not (start is int or start is float) or not is_finite(start) or start < 0.0 or start > time.elapsed:
		return false
	var end := time.finish_minute(pending.id, start)
	if end <= time.elapsed or end > Clock.BEDTIME:
		return false
	match pending.id:
		"scale":
			var hired: int = data.jobs.size() - data.jobs.count("vacant")
			return pending.size() == 3 and data.capacity < _market(int(data.product)) and _integer(pending.get("hosts"), 0, mini(JOB_LIMIT, hired))
		"pitch":
			return pending.size() == 2 and data.customers < mini(int(data.capacity), _market(int(data.product)))
		"build":
			if pending.size() != 3 or not _integer(pending.get("points"), 0, int(data.points)) or data.drafts.is_empty():
				return false
			if data.published and Design.same_layout(data.drafts, data.published):
				return false
			return Design.evaluate(data.drafts, int(data.product) + 1, data.track).score >= 50
		_: return pending.size() == 2


func restore(data: Dictionary) -> bool:
	if not _integer(data.get("version"), 1, 8):
		return false
	for key in ["founder", "name"]:
		if not data.get(key) is String or data[key].strip_edges().is_empty() or data[key].length() > 64:
			return false
	if not _integer(data.get("week"), 1) or not _integer(data.get("cash"), 0):
		return false
	if not _integer(data.get("capacity"), 4, MAX_SHOPS):
		return false
	if not _valid_project(data, int(data.week), int(data.capacity), data.version == 1):
		return false
	if not data.get("status") is String or data.status != _status(int(data.cash), int(data.customers)):
		return false
	if not data.get("history") is Array or data.history.size() > HISTORY_LIMIT:
		return false
	for line in data.history:
		if not line is String or line.length() > 160:
			return false
	if data.version >= 2 and not _valid_jobs(data.get("jobs"), int(data.version)):
		return false
	if data.version >= 4:
		if data.get("track") not in _tracks(int(data.version)) or not _integer(data.get("points"), 0, MAX_POINTS):
			return false
		if not _valid_meeting(data.get("meeting"), data.jobs, int(data.week), int(data.version)):
			return false
	if data.version >= 5 and not _valid_pivot(data):
		return false
	var new_funding := Funding.new()
	var new_clock := Clock.new()
	var new_audience := Audience.new()
	if data.version >= 7:
		if not data.get("funding") is Dictionary or not new_funding.restore(data.funding):
			return false
		if new_funding.day != data.week or (new_funding.track and new_funding.track != data.track):
			return false
		if not new_clock.restore(data.get("clock")) or not new_audience.restore(data.get("audience"), data):
			return false
	else:
		new_funding.setup(false, false, int(data.week))
	if data.version >= 8 and not _valid_task(data, new_clock):
		return false
	# Replace the current campaign only after every field passes validation.
	task = {}
	pitched_today = data.version >= 8 and data.pitched_today
	if data.version >= 8 and not data.task.is_empty():
		task = {"id": data.task.id, "start": float(data.task.start)}
		if task.id == "build":
			task.points = int(data.task.points)
		elif task.id == "scale":
			task.hosts = int(data.task.hosts)
	funding = new_funding
	clock = new_clock
	audience = new_audience
	founder = data.founder
	name = data.name
	track = data.track if data.version >= 4 else "bakery"
	ideas = Startups.pitches()
	parked = {}
	if data.version >= 5:
		ideas.merge(data.ideas, true)
		if data.version == 5:
			# The old single snapshot always belonged to the other original market.
			if not data.parked.is_empty():
				var other := "bakery" if track == "language" else "language"
				parked[other] = _restore_project(data.parked)
		else:
			for id in data.parked:
				parked[id] = _restore_project(data.parked[id])
	points = int(data.points) if data.version >= 4 else 0
	meeting = {}
	if data.version >= 4 and not data.meeting.is_empty():
		var event: Dictionary = data.meeting
		meeting = {
			"pair": [int(event.pair[0]), int(event.pair[1])],
			"week": int(event.week), "gain": int(event.gain), "kind": event.kind,
			"track": event.track if data.version >= 5 else track,
		}
	week = int(data.week)
	cash = int(data.cash)
	capacity = int(data.capacity)
	_activate(_restore_project(data, data.version == 1))
	history.assign(data.history)
	jobs = START_JOBS.duplicate()
	if data.version >= 2:
		# Version 2's three desks map to Pulse, Bruna and Athina in order.
		for i in data.jobs.size():
			jobs[i] = data.jobs[i]
	return true
