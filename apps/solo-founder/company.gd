extends RefCounted

## Founder tasks settle on the studio clock. Only sleep runs the daily ledger.
const Journal := preload("res://founder_journal.gd")
const Clock := preload("res://day_clock.gd")
const Business := preload("res://business.gd")
const Requests := preload("res://requests.gd")
const ProductMetrics := preload("res://product_metrics.gd")
const Audience := preload("res://audience.gd")
const Funding := preload("res://funding.gd")
const Career := preload("res://career.gd")
const Publicity := preload("res://publicity.gd")
const Appearances := preload("res://appearances.gd")
const Gatherings := preload("res://gatherings.gd")
const Network := preload("res://office_network.gd")
const Workforce := preload("res://workforce.gd")
const Accelerator := preload("res://accelerator.gd")
const Design := preload("res://design.gd")
const Hypothesis := preload("res://hypothesis.gd")
const Startups := preload("res://startups.gd")
const Team := preload("res://team.gd")
const GOAL := 1_000_000_000
const SHOP_VALUE := 5_000
const Activities := preload("res://activities.gd")
const Gameplay := preload("res://gameplay_rules.gd")
static var economy: Dictionary:
	get: return Config.section("gameplay").economy
static var agents: Dictionary:
	get: return Config.section("gameplay").agents
static var SHOP_FEE: int:
	get: return int(economy.subscription)
static var BILLS: int:
	get: return int(economy.bills)
const MAX_SHOPS := 200_000
const GLOBAL_MARKET := 1_000_000
const HISTORY_LIMIT := 50
const THRESHOLDS := [1, 25, 500, 10_000]
const JOBS := ["idle", "sales", "hosting", "contract"]
const JOB_LIMIT := 4
const MAX_POINTS := 10
static var POINT_VALUE: int:
	get: return int(economy.point_value)
const MAX_IDEA_LENGTH := 120
static var PILOT_FEE: int:
	get: return int(economy.pilot_fee)
const LEGACY_TRACKS := ["bakery", "language"]
const StoryPack := preload("res://story_pack.gd")
const Config := preload("res://custom_config.gd")
static var MARKETS: Dictionary:
	get: return Startups.column("market")

# Totals for zero through four teammates on each job, in percent.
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
var logo: Array = []
var track := "bakery"
var ideas: Dictionary = Startups.pitches()
var parked: Dictionary = {}
var points := 0
var meeting: Dictionary = {}
var clock := Clock.new()
var task := {}
var pitched_today := false
var audience := Audience.new()
var requests := Requests.new()
var grant_news := ""
var referrals := 0
var product_metrics := ProductMetrics.new()
var funding := Funding.new()
var career := Career.new()
var publicity := Publicity.new()
var appearances := Appearances.new()
var gatherings := Gatherings.new()
var offices := Network.new()
var workforce: Workforce:
	get: return offices.here
var journal := Journal.new()
var accelerator := Accelerator.new()
var _selection := ""
var location: String:
	get: return _selection
	set(value):
		_selection = value
		offices.visit(value)
# The original save format calls each business turn a week.
var week := 1
var cash := int(economy.starting_cash) if Engine.get_main_loop() else 2000
var customers := 0
# Renewals can put a product below a previously cleared milestone or offer.
var prior_peak := 0
var capacity := int(economy.starting_slots) if Engine.get_main_loop() else 4
var product := 0
var milestones := 0
var history: Array[String] = []

var valuation: int:
	get:
		if career.is_public:
			return customers * (6000 + 20*maxi(0,metrics().retention))
		return customers * SHOP_VALUE

var unit_price: int:
	get: return Business.price(track)
var unit_cost: int:
	get: return Business.cost(track)

var recurring: int:
	get: return product_metrics.revenue(track,customers,unit_price)

var daily_net: int:
	get:
		return recurring - unit_cost * customers - BILLS - offices.cost(week)

var status: String:
	get:
		return _status(cash, customers, career)


func setup(founder_name: String, company_name: String, startup_track: String = "bakery") -> void:
	track = startup_track if startup_track in Startups.ALL_IDS else "bakery"
	founder = founder_name.strip_edges().left(64)
	name = company_name.strip_edges().left(64)
	logo = []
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
	requests = Requests.new()
	grant_news = ""
	product_metrics = ProductMetrics.new()
	funding = Funding.new()
	career = Career.new()
	publicity = Publicity.new()
	appearances = Appearances.new()
	gatherings = Gatherings.new()
	offices = Network.new()
	accelerator = Accelerator.new()
	location = ""
	journal = Journal.new()
	cash = Journal.opening_capital(track)
	capacity = int(economy.starting_slots)
	jobs = START_JOBS.duplicate()
	_activate({})
	history.clear()

func setup_work(policy: String, commute := "") -> bool:
	if week!=1 or clock.elapsed>0 or task or history.size()>1 or cash!=Journal.opening_capital(track) or status!="playing":
		return false
	if policy!="remote" and offices.open_count()>=offices.limit():
		return false
	return workforce.setup(policy,commute)

func skill_impact(id: int) -> String:
	var with_candidate := offices.skills(id)
	var without := with_candidate.duplicate()
	var ratings := workforce.person_skills(id)
	for skill in ratings:
		without[skill] -= ratings[skill]
	return ProductMetrics.impact(without,with_candidate)

func journey() -> Dictionary:
	return preload("res://office_day.gd").current(self)

func work_info() -> Dictionary:
	return workforce.info(self)

# An automatic skyline can change when importing a pack. Reopening
# an existing save must still put the founder with its saved local team.
func selected_place() -> String:
	return location if location or offices.city==Config.section("locations").default else offices.city

func can_visit() -> bool:
	return task.get("id") not in ["meet","call","mentor","gathering"]

func visit(city: String) -> bool:
	if not can_visit() or (city and city not in Network.Locations.IDS):
		return false
	location = city
	return true

func work_action(id: String) -> bool:
	return workforce.act(id,self)

func program_info() -> Dictionary:
	return accelerator.info(self)

func program_action(id: String) -> bool:
	if not accelerator.act(id,self):
		return false
	_record(accelerator.news,false)
	return true

func next_venture(company_name: String, startup_track: String, boom: bool) -> bool:
	if startup_track not in Startups.ALL_IDS or (status!="sold" and not (status=="lost" and career.exits)):
		return false
	var prior := career
	var accounts := publicity
	var calendar := appearances
	var grants := requests
	var alumni := accelerator
	var city := location
	var repeat_founder := prior.proven
	setup(founder,company_name,startup_track)
	accelerator.carry_album(alumni)
	location = city
	career = prior
	publicity = accounts
	publicity.next_venture()
	appearances = calendar
	requests = grants
	appearances.releases.clear()
	appearances.milestones.clear()
	career.next_venture()
	funding.setup(boom,repeat_founder)
	_record(career.news,false)
	return true

func career_info() -> Dictionary:
	return career.info(self)

func career_action(id: String) -> bool:
	var previous := career.news
	if not career.act(id,self):
		return false
	if id in ["sell","ipo"]:
		accelerator.close()
	if id=="sell":
		publicity.clear_trials()
	if career.news!=previous:
		_record(career.news,false)
	return true

func funding_info() -> Dictionary:
	var info := funding.info(metrics())
	if accelerator.busy:
		info.can_pitch = false
		info.title = "Accelerator track"
		info.text = accelerator.news
		info.advice = "Open Accelerators (G) to finish your application or program before pitching investors."
	if career.is_public:
		info.founder = career.stake(funding.founder)
		info.after = info.founder
	return info


func set_idea(track_id: String, idea: String) -> bool:
	if task or status != "playing" or track_id not in Startups.ALL_IDS:
		return false
	ideas[track_id] = idea.strip_edges().left(MAX_IDEA_LENGTH)
	return true


# Only the active project earns revenue and contributes to valuation. Shared
# resources (including prepaid capacity) stay with the company.
func _project() -> Dictionary:
	return {
		"referrals": referrals, "product": product, "customers": customers, "prior_peak":prior_peak, "milestones": milestones, "partner": partner,
		"drafts": drafts.duplicate(true), "published": published.duplicate(true), "rating": rating,
	}


func _activate(project: Dictionary) -> void:
	referrals = project.get("referrals",0)
	product = project.get("product", 0)
	customers = project.get("customers", 0)
	prior_peak = project.get("prior_peak",0)
	milestones = project.get("milestones", 0)
	partner = project.get("partner", false)
	drafts = project.get("drafts", [])
	published = project.get("published", [])
	rating = project.get("rating", 0)


func pivot(id: String) -> bool:
	if task or status != "playing" or _has_story() or id == track or id not in Startups.ALL_IDS:
		return false
	if product > 0 or not drafts.is_empty():
		parked[track] = _project()
	var paused := " · %s %s paused" % [_count(customers), unit(customers)] if customers else ""
	funding.pivot()
	accelerator.pivot()
	career.withdraw()
	publicity.clear_trials()
	track = id
	_activate(parked.get(id, {}))
	parked.erase(id)
	_record("Pivoted to " + Startups.TITLES[id] + paused)
	return true


func unit(count: int = 2) -> String:
	var noun: String = MARKETS[track].unit
	return noun if count == 1 else noun + "s"


func _actions() -> Dictionary:
	if task.has("actions"):
		return task.actions
	var business := Config.section("business")
	if track in Startups.IDS:
		return business.classic[track]
	var rules: Dictionary = business.terms[track].actions
	if task.get("id") in ["pitch","scale"]:
		# A job booked before per-venture pricing keeps the original rates.
		return {"growth":rules.growth,"scale":rules.scale,"capacity":rules.capacity,"scale_note":rules.scale_note}
	return rules


func growth_title() -> String:
	return _actions().growth


func scale_title() -> String:
	return _actions().scale


func capacity_label() -> String:
	return _actions().capacity


func can_grow_directly() -> bool:
	return customers==capacity and capacity<direct_limit()


# Pay-as-you-go places are a short bridge into a new market. A higher
# release number alone cannot let a company leap over unbuilt capacity.
func direct_limit() -> int:
	var rules := _actions()
	if not product or not rules.get("on_demand",0):
		return 0
	var market := _market(product)
	if not rules.has("bridge_pct"):
		return market # Honor a previously booked job from an older save.
	var base := int(_rates().economy.starting_slots)
	if market==GLOBAL_MARKET:
		base = MAX_SHOPS
	elif market==MAX_SHOPS:
		base = _market(2)
	elif product==2:
		base = _market(1)
	if capacity<base or not rules.bridge_pct:
		return 0
	return mini(market-1,base+ceili(base*rules.bridge_pct/100.))


func expansion_target() -> int:
	var rules := _actions()
	var required := ceili(capacity*rules.get("min_fill_pct",100)/100.)
	# A strong benchmark, a timely screening or another live demand signal
	# can justify a batch before the next group arrives.
	if rules.get("bonus_pct",0) and Business.qualifies(self,rules.bonus_if):
		return ceili(required*.5)
	return required


func _operations_target() -> int:
	return maxi(expansion_target(),ceili(capacity*agents.upgrade_at/100.))


func savings() -> int:
	return _launch_cost(0)-_launch_cost(points)


func _status(balance: int, shops: int, path: Career) -> String:
	if balance <= 0:
		return "lost"
	if path.sold:
		return "sold"
	return "won" if not path.continued and shops * SHOP_VALUE >= GOAL else "playing"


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
	return int(agents.first_hire) if hired == 1 else int(agents.hire_step) * (hired - 1)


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
	var reward := int(agents.cross_team_points) if kind == "work" and jobs[first] != jobs[second] else int(agents.meeting_points)
	var gain := mini(reward, MAX_POINTS - points)
	points += gain
	meeting = {"pair": [first, second], "week": week, "gain": gain, "kind": kind, "track": track}
	var verb := "welcomed" if kind == "hire" else "met with"
	var benefit := "Project points full" if points>=MAX_POINTS else "No new project points"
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
	var label: String = job.capitalize()
	if job in ["hosting","sales"]:
		label = scale_title() if job=="hosting" else growth_title()
	_record("%s · %s · %s" % [Team.NAMES[index], label, job_effect(job, index)])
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
			return prefix + "+%d%% %s/day" % [agents.sales[staff], unit()]
		"hosting":
			if capacity >= (GLOBAL_MARKET if career.continued else MAX_SHOPS):
				return "Fully expanded"
			if capacity >= _market(product):
				return "Ship v%d to expand" % (product + 1)
			var benefit := "Auto at %s"%_count(_operations_target()) if staff == 1 else "%d%% off" % _hosting_discount(staff)
			return prefix + benefit + " · $" + _count(_hosting_cost(staff))
		"contract":
			return prefix + "+$%s/day" % _count(_contract_fee(staff))
		_:
			return ""


func _contract_fee(staff: int) -> int:
	return roundi((agents.contract_base + customers * agents.contract_per_customer) * agents.contract[staff] / 100.0)


# At 25 groups or riders, the founder chooses a promotion partner or a
# project-specific alternative. Both choices travel with the saved project.
func _chose_alternative(id: String) -> bool:
	return track == id and milestones >= 2 and not partner


# Only work already booked uses its original prices after a pack change.
# Legacy tasks have no snapshot and use the built-in prices.
func _rates() -> Dictionary:
	if task.get("id") in ["build","work","pitch","scale"]:
		return task.get("rates",Config.defaults("gameplay"))
	return Config.section("gameplay")

func _hosting_discount(staff: int) -> int:
	return mini(100,int(_rates().agents.hosting[staff]) + (int(_rates().economy.driver_discount) if _chose_alternative("rides") else 0))


func _hosting_cost(staff: int) -> int:
	var base: float = _rates().economy.server_base + capacity * _rates().economy.server_per_slot
	var rate: float = _actions().get("cost_pct",100)
	return roundi(base * rate * (100 - _hosting_discount(staff)) / 10000.)


func _market(version: int, expanded: bool = career.continued) -> int:
	if version < 1:
		return 0
	if version == 1:
		return 20
	if expanded and version>=4:
		return GLOBAL_MARKET
	return 500 if version == 2 else MAX_SHOPS


func _next_capacity(version: int) -> int:
	# Legacy saves may have paid for more capacity than this version can fill.
	var batch := int(_actions().get("batch",0))
	if not batch:
		batch = int(_rates().economy.server_multiplier)
	return maxi(capacity, mini(_market(version), capacity * batch))


# Agent jobs use the closing customer base, once per night. This includes
# subscribers signed earlier today, regardless of how many tasks were done.
func night_plan() -> Dictionary:
	var slots := capacity
	var room := maxi(0, mini(_market(product), slots) - customers)
	var shift := offices.shift(self,room)
	if gatherings.remaining:
		shift.retention += gatherings.care
		shift.people += (" · " if shift.people else "")+gatherings.benefit()
	var added: int = shift.added
	var notes := PackedStringArray()
	if not pitched_today and _chose_alternative("ping"):
		var meetups := mini(ceili(customers * economy.meetup_growth / 100.0), room-added)
		if meetups > 0:
			added += meetups
			notes.append("Meetups +%s" % _count(meetups))
	var sales := jobs.count("sales")
	if sales > 0:
		var extra := mini(ceili(customers * agents.sales[sales] / 100.0), room - added)
		if extra > 0:
			added += extra
			notes.append("Growth +%s" % _count(extra))
	# At the end of the trial, a paid conversion needs one available slot.
	# Quote subscriptions and skill effects once for both forecast and sleep.
	var converting := mini(room-added,audience.due(track))
	added += converting
	var trials := audience.signups(customers+added,rating,sales) if product else 0
	if product and (publicity.pending or referrals):
		trials = mini(600000 if career.continued else 120000,trials+publicity.pending+referrals)
	var rates := product_metrics.rates(track,rating,offices.skills(),clock.focus+shift.retention)
	var billing := product_metrics.forecast(track,customers+added,unit_price,rates)
	added -= billing.churned
	var contracts := _contract_fee(jobs.count("contract"))
	if contracts > 0:
		notes.append("Contract +$%s" % _count(contracts))
	var agent_net := contracts
	var serving := unit_cost * (customers + added)
	var net: int = billing.total - serving - BILLS - shift.total + contracts + shift.income
	var hosts := jobs.count("hosting")
	if hosts > 0 and _next_capacity(product) > slots:
		var price := _hosting_cost(hosts)
		if customers+added>=_operations_target() and cash + net - price >= BILLS:
			slots = _next_capacity(product)
			net -= price
			agent_net -= price
			notes.append("%s -$%s" % [scale_title(),_count(price)])
	return {"serving":serving,"trials":trials,"converting":converting,"billing":billing,"rates":rates,
		"added": added, "net": net, "capacity": slots, "agents": " · ".join(notes),
		"payroll":shift.payroll, "rent":shift.rent, "people":shift.people,
		"people_net":shift.income, "agent_net":agent_net,
		"people_points":shift.points, "retention":shift.retention}


func _plan(id: String, title: String, detail: String, effect: String, net: int,
		disabled := "", added := 0) -> Dictionary:
	return {
		"id": id, "title": title, "detail": detail, "effect": effect,
		"net": net if disabled.is_empty() else 0, "disabled": disabled, "added": added,
	}


func _launch_cost(discount_points: int) -> int:
	var r: Dictionary = _rates().economy
	return maxi(0,int((product+1)*r.launch_base + customers*r.launch_per_customer - discount_points*r.point_value))


func _plans(hosts: int) -> Array:
	var market: Dictionary = MARKETS[track]
	var actions := _actions()
	var limit := _market(product)
	var gated := capacity >= limit
	var locked := "Ship v%d" % (product + 1) if product > 0 else "Sketch first"
	var reason := "Sketch and launch your first version to unlock this task."
	if product > 0:
		reason = "Version %d supports %s %s. Draw and ship v%d to reach more." % [product, _count(limit), unit(), product + 1]
	if limit == (GLOBAL_MARKET if career.continued else MAX_SHOPS):
		locked = "At capacity"
		reason = "You can serve all %s %s in this market." % [_count(limit),unit()]

	var r: Dictionary = _rates().economy
	var demand := maxi(1, customers * product)
	var detail: String = market.rollout if customers >= 500 else market.pitch
	if partner:
		demand = ceili(demand * (1.0 + r.partner_bonus/100.0))
	if week % int(r.event_every) == 0:
		demand = ceili(demand * (1.0 + r.event_bonus/100.0))
		detail = market.event + "! %d%% more leads."%r.event_bonus
	if actions.get("bonus_pct",0):
		var active: bool = task.boosted if task.has("boosted") else Business.qualifies(self,actions.bonus_if)
		if active:
			demand = ceili(demand * (1.0 + actions.bonus_pct/100.0))
		detail += " +%d%% demand %s%s."%[actions.bonus_pct,Business.CONDITIONS[actions.bonus_if]," (active)" if active else ""]
	# Exhaust prepaid places before quoting paid overflow. Increased
	# capacity is saved on settlement, so another click cannot reset it.
	var unit_fee := int(actions.get("on_demand",0))
	var bridge := direct_limit()
	var on_demand := customers==capacity and capacity<bridge
	var room := maxi(0, (bridge if on_demand else mini(capacity,limit)) - customers)
	var added := mini(demand,room)
	var fees := added*unit_fee if on_demand else 0
	var result := "+%s %s" % [_count(added), unit(added)]
	var block := ""
	if customers >= limit:
		block = reason
		result = locked
	elif not room:
		block = "%s to make room for more %s." % [scale_title(),unit()]
		if bridge and capacity>=bridge:
			block = "Pay-as-you-go ends at %s %s. "%[_count(bridge),unit(bridge)]+block
		result = "At capacity"
	elif demand > room and not on_demand:
		detail += " Room for %s." % _count(room)
	if fees:
		detail += " $%d each up to %s %s. Then choose %s."%[unit_fee,_count(bridge),unit(bridge),scale_title()]
		result += " · -$"+_count(fees)

	var price := _hosting_cost(hosts)
	var expansion := _next_capacity(product)
	var expansion_detail := "%s $%s covers %s %s in total." % [actions.scale_note,_count(price),_count(expansion),unit()]
	if capacity<bridge:
		expansion_detail += " Or pay $%d each up to %s %s."%[unit_fee,_count(bridge),unit(bridge)]
	if _chose_alternative("rides"):
		expansion_detail += " %d%% off with drivers." % _hosting_discount(hosts)
	elif hosts > 1:
		expansion_detail += " %d%% team discount." % _rates().agents.hosting[hosts]
	# Only gate new bookings. A saved expansion is already committed,
	# even if the eligibility window closes while work is in progress.
	var target := expansion_target()
	if not gated and task.get("id")!="scale":
		var standard := ceili(capacity*actions.get("min_fill_pct",100)/100.)
		if customers<target:
			gated = true
			locked = "Reach %s %s"%[_count(target),unit(target)]
			reason = "%s first (%s now). Choose %s."%[locked,_count(customers),growth_title()]
			if actions.get("bonus_pct",0) and target==standard:
				reason += " Half the target %s."%Business.CONDITIONS[actions.bonus_if]
		elif customers<standard:
			expansion_detail += " Early booking %s."%Business.CONDITIONS[actions.bonus_if]
	var invoice := int(r.freelance + customers * r.freelance_per_customer)
	var gig: String = market.gig if customers < 25 else market.contract
	var sketch := "%s · Ship v%d for $%s." % [Design.brief(product + 1, track).title, product + 1, _count(_launch_cost(points))]
	if points:
		sketch += " Team saves $%d." % savings()
	return [
		_plan("build", "Sketch app", sketch, "Draw version %d" % (product + 1), 0),
		_plan("pitch", growth_title(), detail, result, -fees, block, added),
		_plan("scale", scale_title(), expansion_detail,
			locked if gated else "+%s %s" % [_count(expansion - capacity), capacity_label()], -price, reason if gated else ""),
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
	elif score < economy.minimum_score or score > 100:
		reason = "Reach %d points to ship."%economy.minimum_score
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
	var r: Dictionary = _rates().economy
	return int(r.pilot_fee) if not idea.is_empty() and report.group[Hypothesis.group(idea)] >= r.pilot_score else 0


func _release_plan(score: int, discount: int, pilot: int) -> Dictionary:
	var demand := 1 + floori((score - 50) / 15.0)
	if customers > 0:
		demand = ceili(customers * score / 100.0)
	var room := maxi(0, mini(_market(product + 1), capacity) - customers)
	var grant := requests.preview(career.day,track,product+1,score)
	return {"added": mini(demand, room), "net": pilot + int(grant.get("cash",0)) - _launch_cost(discount),
		"grant":grant,"pilot": pilot, "disabled": ""}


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
func _start_task(id: String, hours := 0) -> void:
	var actions := _actions() if id in ["pitch","scale"] and track in Startups.NEW_IDS else {}
	task = {"id": id, "start": clock.timestamp()}
	if actions:
		task.actions = actions.duplicate()
		if id=="pitch":
			# Lock in the time window, staffing and publicity at booking.
			task.boosted = Business.qualifies(self,actions.bonus_if)
	var duration := hours if hours else clock.hours(id)
	if duration != Clock.HOURS.get(id,0):
		task.hours = duration
	if id in ["build","work","pitch","scale"] and (economy!=Config.defaults("gameplay").economy or agents!=Config.defaults("gameplay").agents):
		task.rates = {"economy":economy.duplicate(true),"agents":agents.duplicate(true)}
	if id == "scale":
		task.hosts = jobs.count("hosting")
	elif id == "build":
		task.points = points
		var challenge := Design.challenge(product+1,track)
		if challenge:
			task.challenge = challenge.duplicate(true)
	clock.paused = false


func task_hours() -> int:
	return int(task.get("hours",Clock.HOURS.get(task.id,0)))

func task_end() -> float:
	return clock.finish_minute(task.id, task.start, task_hours())


func task_title() -> String:
	match task.id:
		"gathering": return task.event.title
		"activity": return task.activity.title
		"mentor": return accelerator.title(task.topic)
		"call","meet": return workforce.title("coffee" if task.get("session",{}).get("coffee",false) else task.id,task.person)
		"work": return "Freelance"
		"pitch": return growth_title()
		"scale": return scale_title()
		_: return "Launching v%d" % (product + 1)


func _pending_release() -> Dictionary:
	var report := Design.evaluate(drafts, product + 1, track, task.get("challenge",{}))
	var plan := _release_plan(report.score, task.points, _pilot(report))
	plan.score = report.score
	return plan


func spendable_cash() -> int:
	match task.get("id", ""):
		"activity": return cash-int(task.activity.get("cost",0))
		"scale": return maxi(0, cash - _hosting_cost(task.hosts))
		"pitch": return maxi(0,cash+_plans(0)[1].net) if can_grow_directly() else cash
		"build": return maxi(0, cash + mini(0, _pending_release().net))
		_: return cash


func _ship(plan: Dictionary) -> String:
	product += 1
	rating = plan.score
	published = drafts.duplicate(true)
	drafts = []
	var message := "Shipped v%d · %d/100 · +%s %s" % [product, rating, _count(plan.added), unit(plan.added)]
	if task.points:
		message += " · Saved $%d" % (_launch_cost(0)-_launch_cost(task.points))
		points -= task.points
	if plan.pilot:
		message += " · Pilot +$%d" % plan.pilot
	# Preview already includes the award in net. Only shipping consumes it.
	grant_news = requests.complete(career.day,track,product,rating).get("message","")
	if grant_news:
		message += " · "+grant_news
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
	elif task.id=="activity":
		plan = Activities.forecast(self,task.activity)
		points += plan.points
		message = task.activity.get("outcome",task.activity.title)
		if plan.effect:
			message += " · "+plan.effect
	elif task.id=="gathering":
		plan = gatherings.finish(self)
		points += plan.points
		message = plan.title
	elif task.id in ["call","meet"]:
		plan = workforce.finish(self)
		points += plan.points
		message = plan.title
	elif task.id=="mentor":
		plan = accelerator.finish(self)
		points += plan.points
		message = accelerator.news
	else:
		for card in _plans(task.get("hosts", 0)):
			if card.id == task.id:
				plan = card
				break
		message = "%s · %s" % [plan.title, plan.effect]
		if task.id == "scale":
			capacity = _next_capacity(product)
			if plan.net:
				message += " · -$"+_count(-plan.net)
		elif task.id == "pitch":
			if can_grow_directly():
				capacity = maxi(capacity,customers+plan.added)
			pitched_today = true
	task = {}
	customers += plan.added
	cash = maxi(0, cash + plan.net)
	career.check_buyers(self)
	_result(message)
	return true


func _record(message: String, show_hint := true) -> void:
	if show_hint and status == "playing" and product > 0 and customers >= _market(product):
		if _market(product)<GLOBAL_MARKET:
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


func prioritize(priority: String) -> bool:
	if status!="playing" or _has_story() or clock.elapsed>Clock.BEDTIME:
		return false
	return product_metrics.prioritize(track,priority)

func metrics() -> Dictionary:
	var data := audience.stats(track, customers)
	var book := product_metrics.state(track)
	data.nrr = roundi(100.*book.last.retained/book.last.opening) if book.last else -1
	data.merge({
		"track": track, "day": week, "rating": rating, "product": product,
		"cash": cash, "customers": customers, "revenue":recurring,
	})
	return data


func live_signups() -> int:
	if not product:
		return 0
	var estimate := audience.signups(customers, rating, jobs.count("sales"))
	return mini(600000 if career.continued else 120000,publicity.pending+referrals+floori(estimate * minf(1.0, clock.elapsed / Clock.BEDTIME)))


func pitch_investors() -> bool:
	if accelerator.busy or status != "playing" or _has_story() or not funding.pitch(metrics()):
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
	if plan.billing.churned:
		prior_peak = maxi(prior_peak,customers)
	customers += plan.added
	capacity = plan.capacity
	cash = maxi(0, cash + plan.net)
	points += plan.people_points
	_daily_meeting()
	if product:
		audience.settle(track,customers,plan.trials,plan.rates,plan.converting,week)
		if referrals:
			message += " · %d referred trials"%referrals
			referrals = 0
		if publicity.pending:
			message += " · %d social trials"%publicity.take_trials()
		product_metrics.commit(track,plan.billing)
		if plan.converting:
			message += " · %d trials paid"%plan.converting
		if plan.billing.renewal:
			message += " · %d%% net revenue retention"%metrics().nrr
	offices.advance()
	gatherings.advance()
	clock.elapsed = 0.0
	pitched_today = false
	week += 1
	var before := funding.state
	var prior_program := accelerator.news
	accelerator.advance(self)
	funding.advance(metrics(),not accelerator.busy)
	var prior_news := career.news
	career.advance(self)
	if prior_news!=career.news:
		_record(career.news,false)
	if funding.state != before and funding.state in ["pending", "offer", "cooldown"]:
		var update := funding.info(metrics())
		_record("Investors · " + update.title + ". " + update.text, false)
	if plan.payroll or plan.rent:
		message += " · Team & space -$%s"%_count(plan.payroll+plan.rent)
	if plan.people:
		message += " · "+plan.people
	if plan.agents:
		message += " · " + plan.agents
	journal.advance(self)
	_result(message)
	if status=="playing" and prior_program!=accelerator.news:
		_record("Accelerators (G) · "+accelerator.news,false)
	return true


func _result(message: String) -> void:
	match status:
		"lost":
			accelerator.close()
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


func _expand(title: String) -> Dictionary:
	var slots := _next_capacity(product)
	if slots == capacity:
		var vacancy := jobs.find("vacant")
		if vacancy != -1:
			return {"title": "Hire " + Team.NAMES[vacancy], "effect": "No hiring fee", "changes": {"hire": vacancy}}
		return _payment("License your case study", 3_000 + customers * 7)
	return {"title": title, "effect": "%s total %s" % [_count(slots),capacity_label()], "changes": {"capacity": slots}}


# Effects stay in code. Packs can rename the choices but cannot move a
# partnership to a different milestone or change its value.
const PARTNERSHIPS := {
	"ping": [1, "meetups"], "rides": [1, "drivers"], "inbox": [1, "partner"],
	"orbit": [2, "partner"], "robots": [1, "partner"], "clips": [2, "partner"],
	"bakery": [2, "partner"], "language": [1, "partner"],
}
static var STORIES: Dictionary:
	get:
		var result := {}
		for id in Startups.ALL_IDS:
			result[id] = []
			for i in THRESHOLDS.size():
				result[id].append(_story_row(id, i))
		return result


static func _story_row(id: String, tier: int) -> Array:
	var events: Dictionary = Startups.card(id).milestones if id in Startups.NEW_IDS else Config.section("story").milestones[id]
	var item: Dictionary = events[str(THRESHOLDS[tier])]
	var row := [item.title, item.text, item.primary, item.other]
	if id in Startups.NEW_IDS:
		if tier==1:
			row.append("partner")
	elif tier == PARTNERSHIPS[id][0]:
		row.append(PARTNERSHIPS[id][1])
	return row


static var PAYMENTS: Array:
	get: return economy.milestone_cash


func _first_deal(story: Array) -> Dictionary:
	var options := []
	for row in Config.section("business").terms[track].offers:
		var delta := int(row.cash)
		var gain := mini(MAX_POINTS-points,int(row.points))
		var trial_count := int(row.trials)
		var effect := PackedStringArray()
		if delta:
			effect.append(("+$" if delta>0 else "-$")+_count(absi(delta)))
		if gain:
			effect.append("+%d project pts"%gain)
		if trial_count:
			effect.append("+%d trials"%trial_count)
		options.append({"title":story[2+options.size()], "locked":cash+delta<=0,
			"effect":"Keep $1 in reserve" if cash+delta<=0 else ("No charge" if not effect else " · ".join(effect)),
			"outcome":row.outcome,"changes":{"cash":cash+delta,"points":points+gain,"referrals":trial_count}})
	return {"title":story[0],"text":story[1],"options":options}


func _story() -> Dictionary:
	if not _has_story():
		return {}
	var story := _story_row(track, milestones)
	story[1] = StoryPack.render(story[1], StoryPack.context(founder, name))
	if milestones==0 and track in Startups.NEW_IDS:
		return _first_deal(story)
	var primary := _payment(story[2], int(PAYMENTS[milestones]))
	var other: Dictionary
	var reward: String = story[4] if story.size() > 4 else "capacity"
	if reward == "capacity":
		other = _expand(story[3])
	else:
		var leads := "+%d%% demand"%economy.partner_bonus
		other = {"title": story[3], "effect": leads, "changes": {"partner": true}}
		if reward in ["meetups", "drivers"]:
			var effect := "+%d%% groups on days without a game"%economy.meetup_growth if reward == "meetups" else "%d%% off driver recruitment"%economy.driver_discount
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
	if choice.get("locked",false):
		return false
	_apply(choice.changes)
	milestones += 1
	_record("%s · %s" % [choice.title, choice.effect])
	if choice.has("outcome"):
		_record(choice.outcome,false)
	return true


func to_dict() -> Dictionary:
	var data := _project()
	data.merge({
		"version": 8, "task": task.duplicate(true), "pitched_today": pitched_today,
		"career":career.to_dict(), "location":location, "workplace":workforce.to_dict(),
		"requests":requests.to_dict(),"publicity":publicity.to_dict(),"appearances":appearances.to_dict(),
		"network":offices.to_dict(), "gatherings":gatherings.to_dict(),
		"accelerator":accelerator.to_dict(), "journal":journal.to_dict(),
		"clock": clock.to_dict(), "funding": funding.to_dict(),
		"audience": audience.cohorts.duplicate(true), "product_metrics":product_metrics.projects.duplicate(true),
		"founder": founder, "name": name, "logo":logo.duplicate(true), "week": week, "cash": cash,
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
	return Startups.ALL_IDS if version >= 8 else (Startups.IDS if version >= 6 else LEGACY_TRACKS)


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
	if not _integer(project.get("product"), 1 if legacy else 0, current_week * 15 + 3):
		return false
	if not _integer(project.get("customers"), 0, slots) or not _integer(project.get("milestones"), 0, THRESHOLDS.size()):
		return false
	if not _integer(project.get("referrals",0),0,1000) or (project.get("referrals",0)>0 and not project.milestones):
		return false
	if not _integer(project.get("prior_peak",0),0,slots):
		return false
	var peak := maxi(int(project.customers),int(project.get("prior_peak",0)))
	if peak>MAX_SHOPS and project.product<4:
		return false
	if project.milestones > 0 and peak < THRESHOLDS[int(project.milestones) - 1]:
		return false
	if legacy:
		return true
	if not _valid_drawing(project.get("drafts")) or not _valid_drawing(project.get("published")):
		return false
	if not _integer(project.get("rating"), 0, 100) or not project.get("partner") is bool:
		return false
	if project.product == 0 and (peak > 0 or project.partner):
		return false
	if project.published.is_empty():
		return project.rating == 0
	return project.rating >= 50 and project.product > 0


func _valid_parked(other: Variant, data: Dictionary) -> bool:
	if not other is Dictionary or not _valid_project(other, int(data.week), int(data.capacity)):
		return false
	# The original ending can be parked only after the founder chose to continue.
	if (other.customers >= MAX_SHOPS and not data.get("career",{}).get("continued",false)) or (other.product == 0 and other.drafts.is_empty()):
		return false
	return other.milestones == THRESHOLDS.size() or other.customers < THRESHOLDS[int(other.milestones)]


func _valid_pivot(data: Dictionary) -> bool:
	var tracks := _tracks(int(data.version))
	if not data.get("ideas") is Dictionary:
		return false
	# Early v8 saves have exactly the eight classic keys. Never accept a partial new catalog.
	if data.version>=8 and data.track in Startups.IDS and data.ideas.size()==Startups.IDS.size():
		tracks = Startups.IDS
	if data.ideas.size() != tracks.size():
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
		"referrals":int(project.get("referrals",0)), "product": int(project.product), "customers": int(project.customers), "prior_peak":int(project.get("prior_peak",0)), "milestones": int(project.milestones),
		"partner": false if legacy else project.partner, "rating": 0 if legacy else int(project.rating),
		"drafts": [] if legacy else _restore_drawing(project.drafts),
		"published": [] if legacy else _restore_drawing(project.published),
	}


func _valid_task(data: Dictionary, time: Clock, expanded: bool, staff: Workforce, cohort: Accelerator) -> bool:
	if not data.get("task") is Dictionary or not data.get("pitched_today") is bool:
		return false
	var pending: Dictionary = data.task.duplicate()
	if pending.is_empty():
		return true
	if data.status != "playing" or (pending.get("id") not in ["activity","gathering"] and pending.get("id") not in Clock.HOURS):
		return false
	if data.milestones < THRESHOLDS.size() and data.customers >= THRESHOLDS[int(data.milestones)]:
		return false
	var start: Variant = pending.get("start")
	if not (start is int or start is float) or not is_finite(start) or start < 0.0 or start > time.elapsed:
		return false
	var duration: Variant = pending.get("hours",Clock.HOURS.get(pending.id,0))
	if not _integer(duration,1,8):
		return false
	pending.erase("hours")
	var direct := false
	if pending.has("actions"):
		if pending.id not in ["pitch","scale"] or data.track not in Startups.NEW_IDS or not Business.valid_actions(pending.actions):
			return false
		if pending.id=="pitch":
			if not pending.get("boosted") is bool:
				return false
			direct = pending.actions.on_demand>0
			pending.erase("boosted")
		pending.erase("actions")
	if pending.has("rates"):
		if pending.id not in ["build","work","pitch","scale"] or not pending.rates is Dictionary or pending.rates.size()!=2:
			return false
		for key in ["economy","agents"]:
			if Gameplay.section(key,pending.rates.get(key)):
				return false
		pending.erase("rates")
	var end := time.finish_minute(pending.id, start, int(duration))
	if end <= time.elapsed or end > Clock.BEDTIME:
		return false
	match pending.id:
		"gathering": return Gatherings.valid_task(pending)
		"activity": return Activities.valid(pending,data,int(duration))
		"mentor":
			return pending.size()==3 and cohort.valid_session(pending.get("topic"),int(data.week)) and duration==cohort.hours(int(pending.topic))
		"call","meet":
			return pending.size()==3+int(pending.has("session")) and staff.valid_session(pending.id,pending.get("person"),start,int(data.week),int(duration),pending.get("session",{}))
		"scale":
			var hired: int = data.jobs.size() - data.jobs.count("vacant")
			return pending.size() == 3 and data.capacity < _market(int(data.product),expanded) and _integer(pending.get("hosts"), 0, mini(JOB_LIMIT, hired))
		"pitch":
			var limit := _market(int(data.product),expanded)
			return pending.size() == 2 and data.customers < (limit if direct else mini(int(data.capacity),limit))
		"build":
			var challenge: Variant = pending.get("challenge",{})
			if pending.has("challenge"):
				if Gameplay.challenge(challenge) or challenge.track!=data.track or challenge.release!=Design.release_slot(int(data.product)+1):
					return false
				pending.erase("challenge")
			if pending.size() != 3 or not _integer(pending.get("points"), 0, int(data.points)) or data.drafts.is_empty():
				return false
			if data.published and Design.same_layout(data.drafts, data.published):
				return false
			return Design.evaluate(data.drafts, int(data.product) + 1, data.track, challenge).score >= data.task.get("rates",Config.defaults("gameplay")).economy.minimum_score
		_: return pending.size() == 2


func restore(data: Dictionary) -> bool:
	if not _integer(data.get("version"), 1, 8):
		return false
	for key in ["founder", "name"]:
		if not data.get(key) is String or data[key].strip_edges().is_empty() or data[key].length() > 64:
			return false
	if not _integer(data.get("week"), 1) or not _integer(data.get("cash"), 0):
		return false
	var new_career := Career.new(int(data.week))
	if data.has("career") and not new_career.restore(data.career):
		return false
	if data.get("location","")!="" and data.location not in Network.Locations.IDS:
		return false
	if not _integer(data.get("capacity"), 4, GLOBAL_MARKET if new_career.continued else MAX_SHOPS):
		return false
	if new_career.continued and data.capacity<MAX_SHOPS:
		return false
	if new_career.sold and (not data.cash or data.career.receipt.name!=data.name):
		return false
	if not _valid_project(data, int(data.week), int(data.capacity), data.version == 1):
		return false
	# A locked quote can be below today's value. Its upper bound includes
	# the highest operating multiple and the largest allowed buyer premium.
	if data.has("career") and data.career.bid and (data.product<2 or data.career.bid.price>8400*maxi(int(data.customers),int(data.get("prior_peak",0)))):
		return false
	if not data.get("status") is String or data.status != _status(int(data.cash), int(data.customers),new_career):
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
	var new_journal := Journal.new()
	if data.has("journal") and not new_journal.restore(data.journal):
		return false
	var new_funding := Funding.new()
	var new_clock := Clock.new()
	var new_audience := Audience.new()
	var new_metrics := ProductMetrics.new()
	if data.version >= 7:
		if not data.get("funding") is Dictionary or not new_funding.restore(data.funding):
			return false
		if new_funding.day != data.week or (new_funding.track and new_funding.track != data.track):
			return false
		if not new_clock.restore(data.get("clock")) or not new_audience.restore(data.get("audience"),data,new_career.continued):
			return false
	else:
		new_funding.setup(false, false, int(data.week))
	if data.version>=8 and not new_metrics.restore(data.get("product_metrics",{}),data):
		return false
	if (new_funding.state=="public")!=new_career.is_public:
		return false
	if not preload("res://hq_logo.gd").valid(data.get("logo",[])):
		return false
	var network := Network.new()
	if data.version>=8 and not network.restore(data):
		return false
	var events := Gatherings.new()
	if data.has("gatherings") and not events.restore(data.gatherings,int(data.week),Startups.ALL_IDS):
		return false
	var accounts := Publicity.new()
	if data.has("publicity") and not accounts.restore(data.publicity,new_career.day):
		return false
	if accounts.pending and (not data.product or new_career.sold):
		return false
	var grants := Requests.new()
	if not grants.restore(data.get("requests",{}),new_career.day):
		return false
	var calendar := Appearances.new()
	if data.has("appearances") and not calendar.restore(data.appearances,new_career.day,Startups.ALL_IDS):
		return false
	for key in calendar.releases:
		var version: int = data.product if key==data.track else data.get("parked",{}).get(key,{}).get("product",0)
		if calendar.releases[key]>version:
			return false
	var new_workforce := network.here
	var new_cohort := Accelerator.new()
	if data.version>=8 and not new_cohort.restore(data.get("accelerator",new_cohort.to_dict()),data):
		return false
	if calendar.milestones:
		var admission := new_cohort.to_dict()
		if admission.get("state","") not in Accelerator.SIGNED or (calendar.milestones.has("demo_day") and admission.state!="graduated"):
			return false
		# Milestones use career days, while the photo uses this venture's day.
		# A retired founder can keep advancing without changing the venture.
		if calendar.milestones.values().min()<admission.album[0].day:
			return false
	if data.version >= 8 and not _valid_task(data,new_clock,new_career.continued,new_workforce,new_cohort):
		return false
	if data.version>=8 and data.task.get("id")=="gathering" and (not network.headcount() or data.week in events.last.values()):
		return false
	# Replace the current campaign only after every field passes validation.
	task = {}
	pitched_today = data.version >= 8 and data.pitched_today
	if data.version >= 8 and not data.task.is_empty():
		task = data.task.duplicate(true)
		task.start = float(data.task.start)
		if task.has("hours"):
			task.hours = int(task.hours)
		if task.id == "build":
			task.points = int(data.task.points)
		elif task.id == "scale":
			task.hosts = int(data.task.hosts)
		elif task.id in ["call","meet"]:
			task.person = int(data.task.person)
		elif task.id=="mentor":
			task.topic = int(data.task.topic)
		elif task.id=="gathering":
			for key in ["cost","points","retention","days"]:
				task.event[key] = int(task.event[key])
	journal = new_journal
	funding = new_funding
	career = new_career
	publicity = accounts
	requests = grants
	grant_news = ""
	appearances = calendar
	gatherings = events
	offices = network
	accelerator = new_cohort
	_selection = data.get("location","")
	clock = new_clock
	audience = new_audience
	product_metrics = new_metrics
	founder = data.founder
	name = data.name
	logo = _restore_drawing(data.get("logo",[]))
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
