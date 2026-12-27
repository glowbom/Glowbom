extends RefCounted
## One workforce ledger per city. Visiting another site only changes
## which team the founder sees. Every ledger settles on the same clock.
const Workforce := preload("res://workforce.gd")
const Locations := preload("res://locations.gd")
const Config := preload("res://custom_config.gd")
var sites := {}
var city: String
var here: Workforce:
	get: return sites[city]

func _init() -> void:
	visit("" if Engine.get_main_loop() else "sf")

func _site(id: String) -> Workforce:
	if sites.has(id):
		return sites[id]
	var office := Workforce.new()
	office.city = id
	return office

func visit(id: String) -> void:
	city = id if id else Config.section("locations").default
	sites[city] = _site(city)

func limit() -> int:
	return int(Config.section("workplace").office_limit)

func open_count() -> int:
	var count := 0
	for office: Workforce in sites.values():
		if office._book.venue!="home":
			count += 1
	return count

func headquarters() -> String:
	for id: String in sites:
		if sites[id]._book.venue=="hq":
			return id
	return ""

func headcount() -> int:
	var n := 0
	for office: Workforce in sites.values():
		n += office.headcount()
	return n

func guests() -> Array:
	# Seat one person from each location before filling the remaining seats.
	var groups := []
	for id in Locations.IDS:
		if sites.has(id):
			groups.append(sites[id].guests())
	var everyone := []
	for i in 4:
		for group in groups:
			if i<group.size():
				everyone.append(group[i])
	return everyone

func sessions() -> int:
	var n := 0
	for office: Workforce in sites.values():
		n += office._book.sessions
	return n

func staffed() -> int:
	var n := 0
	for office: Workforce in sites.values():
		n += int(office.headcount()>0)
	return n

func cost(day: int) -> int:
	var total := 0
	for office: Workforce in sites.values():
		total += office.cost(day)
	return total

func include_others(bill: Dictionary, local: Workforce, day: int) -> void:
	for office: Workforce in sites.values():
		if office!=local:
			var other := office._bill(office._book,day)
			for key in ["rent","payroll","total"]:
				bill[key] += other[key]

func skills(extra_id := -1) -> Dictionary:
	var team := here.skills(extra_id)
	for office: Workforce in sites.values():
		if office!=here:
			var remote := office.skills()
			for key in team:
				team[key] += remote[key]
	return team

func shift(sim, room: int) -> Dictionary:
	var output := [0,0,0,0]
	var bill := {"payroll":0,"rent":0,"total":0}
	for office: Workforce in sites.values():
		var local := office._bill(office._book,sim.week)
		for key in bill:
			bill[key] += local[key]
		office.add_output(output,sim.week,sim.product>0)
		if office._book.venue=="hq" and office.headcount() and office.office_day(sim.week):
			output[0] += int(office.rules.headquarters.points)
	# Round growth once, then apply the company-wide market and points caps.
	return here.summarize(sim,room,bill,output)

func advance() -> void:
	for office: Workforce in sites.values():
		office.advance()

func overview(sim) -> Array:
	var cities := []
	for id in Locations.IDS:
		var office := _site(id)
		var region: Dictionary = office.rules.regions[id]
		var book := office._book
		var bill := office._bill(book,sim.week)
		var quote := office._quote("shared_0",sim)
		var first: Dictionary = office.rules.brands[0]
		var desk := Workforce.rent_for(id,first.desk)
		cities.append({"id":id,"title":Locations.title(id),"short":region.short,
			"lat":region.lat,"lon":region.lon,"here":city==id,"open":book.venue!="home",
			"staff":office.headcount(),"guests":office.guests(),"brand":office.office_name(),
			"policy":book.policy,"payroll":bill.payroll,"rent":bill.rent,"venue":book.venue,
			"skill":region.skill,"bonus":int(region.bonus),"limit":mini(int(office.rules.max_hires),book.capacity-1),
			"cost_pct":int(region.cost_pct),"office_perk":office.office_perk(),"desk":desk,
			"price":desk*(office.headcount()+1),"space":first.name,"blocked":quote.blocked})
	return cities

func open_branch(sim, id: String) -> bool:
	if id not in Locations.IDS:
		return false
	var office := _site(id)
	if office._book.venue!="home" or not office.act("shared_0",sim):
		return false
	sites[id] = office
	sim._record("Opened "+office.office_name()+" in "+Locations.title(id),false)
	return true

func to_dict() -> Dictionary:
	# Keep the local ledger in the original workplace slot for v8 saves.
	var away := {}
	for id in sites:
		if id!=city:
			away[id] = sites[id].to_dict()
	return {"city":city,"away":away}

func restore(data: Dictionary) -> bool:
	var location: String = data.get("location","")
	var original := {"city":location if location else Config.section("locations").default,"away":{}}
	var network: Variant = data.get("network",original)
	if not network is Dictionary or network.size()!=2 or network.get("city") not in Locations.IDS or not network.get("away") is Dictionary:
		return false
	if (location and network.city!=location) or network.away.has(network.city):
		return false
	if not data.has("location"):
		# Pre-location saves have only the original workplace. Never drop
		# other teams if the active city is absent in a damaged newer save.
		for saved in network.away.values():
			if saved!=Workforce.new().to_dict():
				return false
		network = original
	sites.clear()
	visit(network.city)
	if data.has("workplace") and not here.restore(data.workplace):
		return false
	for id in network.away:
		if id not in Locations.IDS:
			return false
		var office := _site(id)
		if not office.restore(network.away[id]) or (office._book.venue=="hq" and headquarters()!=""):
			return false
		sites[id] = office
	return true
