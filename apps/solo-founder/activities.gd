extends RefCounted
## Player-created tasks have the same clock, ledger and save path as work.
const Config := preload("res://custom_config.gd")
const Rules := preload("res://gameplay_rules.gd")

static func _blocked(sim, row: Dictionary) -> String:
	if sim.status!="playing" or sim._has_story() or sim.task:
		return "Finish your current task or decision."
	if row.get("tracks",[]) and sim.track not in row.tracks:
		return "Available on a different project."
	var first := int(row.get("first_day",1))
	var interval := int(row.get("every",1))
	if sim.week<first or (sim.week-first)%interval:
		return "Next on day %d"%(first if sim.week<first else sim.week+interval-(sim.week-first)%interval)
	var team: Dictionary = sim.workforce.to_dict()
	if row.get("policy","") and row.policy!=team.policy:
		return "Requires the %s policy."%row.policy
	if sim.workforce._seats(team)-1<row.get("min_staff",0):
		return "Hire at least %d people."%row.min_staff
	if sim.jobs.size()-sim.jobs.count("vacant")<row.get("min_agents",0):
		return "Hire at least %d agents."%row.min_agents
	if sim.product<row.get("min_version",0):
		return "Ship version %d first."%row.min_version
	if sim.customers<row.get("min_customers",0):
		return "Reach %d paying customers first."%row.min_customers
	if sim.cash<=row.get("cost",0):
		return "Keep at least $1 after the cost."
	return sim.clock.schedule_error("activity",int(row.hours))

static func forecast(sim, row: Dictionary) -> Dictionary:
	var cost := int(row.get("cost",0))
	var income := int(row.get("cash",0))
	var points := mini(int(row.get("points",0)),sim.MAX_POINTS-sim.points)
	var leads := int(row.get("customers",0))+ceili(sim.customers*row.get("growth",0)/100.)
	var space := maxi(0,mini(sim.capacity,sim._market(sim.product))-sim.customers)
	var added := mini(space,leads)
	var terms := PackedStringArray()
	if cost: terms.append("−$%s"%sim._count(cost))
	if income: terms.append("+$%s"%sim._count(income))
	if points: terms.append("+%d pts"%points)
	if added: terms.append("+%s %s"%[sim._count(added),sim.unit(added)])
	if leads>added: terms.append("Market or server limit")
	if row.get("points",0)>points: terms.append("Project point limit")
	return {"net":income-cost,"points":points,"added":added,"effect":" · ".join(terms)}

static func offers(sim) -> Array:
	var cards := []
	for row in Config.section("gameplay").activities:
		var card := forecast(sim,row)
		card.merge({"title":row.title,"description":row.description,"hours":int(row.hours),"blocked":_blocked(sim,row)})
		cards.append(card)
	return cards

static func start(sim, index: int) -> bool:
	var options: Array = Config.section("gameplay").activities
	if index<0 or index>=options.size() or _blocked(sim,options[index]):
		return false
	sim._start_task("activity",int(options[index].hours))
	sim.task.activity = options[index].duplicate(true)
	return true

static func valid(pending: Dictionary, data: Dictionary, hours: int) -> bool:
	if pending.size()!=3 or Rules.activity(pending.get("activity")):
		return false
	var row: Dictionary = pending.activity
	return row.hours==hours and data.cash>row.get("cost",0) and data.product>=row.get("min_version",0) \
		and data.customers>=row.get("min_customers",0) and (not row.get("tracks",[]) or data.track in row.tracks)
