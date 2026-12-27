extends SceneTree
## Exercise office choices without changing the city displayed in the game.
const Pack := preload("res://custom_pack.gd")
const Company := preload("res://company.gd")
var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _round_trip(sim: Company) -> void:
	var snapshot := sim.to_dict()
	var view := sim.offices.overview(sim)
	var plan := sim.night_plan()
	_check(sim.restore(JSON.parse_string(JSON.stringify(snapshot))),"Reload a network from JSON")
	_check(sim.to_dict()==snapshot and sim.offices.overview(sim)==view and sim.night_plan()==plan,
		"Reloading preserves the active team, per-site bills and combined forecast")

func _branches() -> void:
	var sim := Company.new()
	sim.setup("Casey","Three Lights","ping")
	_check(sim.setup_work("office") and sim.work_action("hire_0"),"Hire the first engineer in San Francisco")
	var first := sim.work_info()
	_check(first.city=="sf" and first.staff[0].name=="Mara Chen","Original hiring pool")
	_check(sim.offices.open_branch(sim,"drama"),"Open in Greece")
	var before := sim.to_dict()
	var map := sim.offices.overview(sim)
	_check(map.size()==9 and map[0].here and map[0].staff==1 and map[0].rent==36 and map[0].payroll==45,
		"Opening leaves the founder and staff in place")
	_check(map[1].open and not map[1].here and map[1].rent==18 and map[1].staff==0 and not map[2].open,
		"Map distinguishes rented seats, staffed offices and available sites")
	_check(not sim.offices.open_branch(sim,"drama") and not sim.offices.open_branch(sim,"unknown")
		and sim.to_dict()==before,"Map previews and invalid bookings never mutate a lease")
	_check(sim.visit("drama") and sim.work_info().staff.is_empty(),"Visit an empty office")
	var candidate := sim.workforce.person_skills(0)
	_check(candidate.design==first.staff[0].skills.design+8 and sim.work_info().quotes.hire_0.total==162,
		"Preview the regional bonus and the total company bill")
	_check(sim.work_action("hire_0"),"Hire from the local pool independently")
	var local := sim.work_info()
	_check(local.staff.size()==1 and local.staff[0].name=="Eleni Markou" and local.staff[0].city=="drama",
		"Only local staff occupy the current floor")
	_check(local.headcount==2 and local.payroll==90 and local.rent==72 and local.total==162,
		"Both offices contribute to expenses")
	var skills := sim.offices.skills()
	for key in skills:
		_check(skills[key]==first.staff[0].skills[key]+candidate[key],"Combined skills for "+key)
	_check(sim.night_plan().rates==sim.product_metrics.rates(sim.track,sim.rating,skills,sim.clock.focus),
		"Product rates include both engineering teams")
	_round_trip(sim)
	_check(sim.offices.open_branch(sim,"brazil") and sim.visit("brazil") and sim.work_action("hire_0"),
		"Open and hire in Brazil")
	_check(sim.visit("sf") and sim.work_action("hire_1"),"Return and add another local teammate")
	var guests := sim.offices.guests()
	_check(guests.size()==4 and guests[0].name=="Mara Chen" and guests[1].name=="Eleni Markou"
		and guests[2].name=="Camila Rocha" and guests[3].name=="Theo Cruz","Represent each city before filling remaining seats")
	_check(sim.offices.staffed()==3 and sim.offices.headcount()==4 and sim.work_info().staff.size()==2,
		"Keep distinct local and company counts")
	_check(sim.pivot("rides") and sim.offices.guests()==guests,"Pivots keep the office network")
	_check(sim.assign(0,"contract"),"Cover the first day's operating costs with an overnight contract")
	var plan := sim.night_plan()
	_check(plan.people_points==sim.MAX_POINTS and plan.payroll==220 and plan.rent==126,
		"Apply project caps once and bill each office once")
	var cash := sim.cash
	_check(sim.rest() and sim.cash==cash+plan.net and sim.points==plan.people_points,"Settle company totals once")
	_round_trip(sim)

func _remote_and_departure() -> void:
	var sim := Company.new()
	sim.setup("Casey","Relay")
	_check(sim.work_action("hire_0") and sim.offices.open_branch(sim,"drama") and sim.visit("drama")
		and sim.work_action("hire_0"),"Start with a remote team and a leased branch")
	_check(sim.work_action("policy_remote"),"Release one office")
	var map := sim.offices.overview(sim)
	_check(not map[1].open and map[1].staff==1 and map[1].rent==36,"Remote policy retains people and the committed daily rent")
	_check(sim.work_action("fire_0") and sim.visit("sf"),"End one local contract and return")
	_check(sim.offices.headcount()==1 and sim.offices.guests()[0].name=="Mara Chen"
		and sim.offices.skills()==sim.workforce.skills(),"Dismissal removes only the local contribution")
	_check(sim.to_dict().network.away.drama.contracts[0]==-45 and sim.work_info().total==126,
		"Carry a final salary in the inactive city")
	_round_trip(sim)
	_check(sim.rest() and sim.work_info().payroll==45 and sim.work_info().rent==0,
		"Release final pay and rent on the next day in every city")
	_check(sim.visit("drama") and sim.work_action("hire_0"),"Rehire in the remote branch tomorrow")
	sim.clock.elapsed = 60.
	_check(sim.work_action("call_0") and not sim.visit("sf"),"Keep the local team during a pending call")
	_round_trip(sim)
	_check(sim.finish_task() and sim.visit("sf") and not sim.visit("unknown"),"Choose a valid city after the call")

func _limits() -> void:
	var sim := Company.new()
	sim.setup("Casey","Runway")
	_check(sim.setup_work("office") and sim.work_action("hire_0"),"First office costs $81 per day")
	sim.cash = 99
	var snapshot := sim.to_dict()
	_check(not sim.offices.overview(sim)[1].blocked.is_empty() and not sim.offices.open_branch(sim,"drama")
		and sim.to_dict()==snapshot,"Reserve existing rent and salaries before opening another office")
	sim.cash = 482
	_check(sim.offices.open_branch(sim,"drama") and sim.visit("drama"),"Open a branch with adequate funds")
	snapshot = sim.to_dict()
	_check(not sim.work_action("hire_0") and sim.to_dict()==snapshot,"Guard company-wide hiring costs")
	sim.cash += 1
	_check(sim.work_action("hire_0"),"Allow hiring with a positive balance after obligations")

func _saves() -> void:
	var sim := Company.new()
	sim.setup("Casey","Legacy")
	sim.location = "brazil"
	_check(sim.setup_work("office") and sim.work_action("hire_0"),"Prepare single-city save")
	var old := sim.to_dict()
	old.erase("network")
	_check(sim.restore(old) and sim.offices.city=="brazil" and sim.offices.headcount()==1
		and sim.work_info().staff[0].name=="Camila Rocha","Migrate the old local team in the saved city")
	_check(sim.offices.open_branch(sim,"sf") and sim.visit("sf"),"Add a second office to a migrated save")
	var good := sim.to_dict()
	for error in ["unknown","duplicate","mismatch","bad_wage","bad_policy"]:
		var bad := good.duplicate(true)
		match error:
			"unknown": bad.network.away.atlantis = bad.workplace
			"duplicate": bad.network.away.sf = bad.workplace
			"mismatch": bad.location = "drama"
			"bad_wage": bad.network.away.brazil.contracts[0] = -501
			"bad_policy": bad.network.away.brazil.policy = "invalid"
		_check(not sim.restore(bad) and sim.to_dict()==good,"Reject a damaged office atomically · "+error)

func _footprint() -> void:
	var sim := Company.new()
	sim.setup("Casey","Three leases","model")
	sim.cash = 30000
	_check(sim.offices.limit()==3 and sim.offices.open_count()==0,"Home has no lease")
	_check(sim.work_action("policy_hybrid") and sim.offices.open_branch(sim,"nyc")
		and sim.offices.open_branch(sim,"stockholm"),"Hybrid and two shared sites occupy three slots")
	_check(sim.offices.open_count()==3 and sim.offices.sites.nyc._book.rate==26
		and sim.offices.sites.stockholm._book.rate==21,"Book at each regional rate")
	_check(sim.visit("london") and sim.work_action("hire_0") and sim.work_action("hire_1"),
		"At capacity, visit London and hire remotely")
	sim.product = 2
	sim.customers = 25
	sim.capacity = 500
	sim.milestones = 2
	var before := sim.to_dict()
	for id in ["shared_0","private_0","policy_office","policy_hybrid","hq"]:
		_check(sim.work_info().blocked[id].begins_with("Office limit") and not sim.work_action(id)
			and sim.to_dict()==before,"Enforce the same limit for "+id)
	_check(not sim.offices.open_branch(sim,"tokyo") and sim.to_dict()==before,
		"Blocked map opening does not create a ledger")
	_check(sim.visit("nyc") and sim.work_action("private_0") and sim.offices.open_count()==3
		and sim.workforce._book.rate==122,"Change the lease in an existing city at the limit")
	_check(sim.work_action("hire_0") and sim.work_action("policy_remote") and sim.offices.open_count()==2
		and sim.workforce.headcount()==1 and sim.workforce._book.booked==122,"Release a slot and retain staff and committed rent")
	_check(sim.visit("london") and sim.work_action("hq") and sim.offices.open_count()==3
		and sim.workforce._book.rate==85,"Spend the free slot on headquarters")
	_round_trip(sim)
	_check(sim.pivot("rides") and sim.offices.open_count()==3 and sim.pivot("model"),"A pivot keeps company offices")
	sim.career.check_buyers(sim)
	_check(sim.career_action("sell") and sim.career_action("advance") and sim.next_venture("New company","sketch",false),
		"Sell and start again")
	_check(sim.offices.open_count()==0 and sim.offices.headcount()==0 and sim.offices.city=="london"
		and sim.setup_work("office") and sim.workforce._book.rate==23,"New venture starts fresh in the founder's city")

func _effects() -> void:
	var sim := Company.new()
	sim.setup("Casey","Hybrid")
	sim.cash = 20000
	_check(sim.visit("nyc") and sim.work_action("policy_hybrid") and sim.work_action("hire_0"),"New York engineering team")
	sim.customers = 100
	sim.milestones = 2
	_check(sim.offices.shift(sim,1000).added==0,"No office effect before launch")
	sim.product = 1
	_check(sim.offices.shift(sim,1000).added==12 and sim.offices.shift(sim,3).added==3,"Apply local growth once, up to capacity")
	sim.week = 2
	_check(sim.offices.shift(sim,1000).added==0,"Skip remote hybrid days")
	sim.week = 3
	_check(sim.work_action("policy_remote") and sim.offices.shift(sim,1000).added==0,"No office benefit for a remote team")
	for city in ["london","stockholm","tokyo"]:
		_check(sim.offices.open_branch(sim,city) and sim.visit(city) and sim.work_action("hire_0"),"Staff "+city)
	var day := sim.offices.shift(sim,1000)
	_check(day.retention==7 and day.income==88 and day.points==sim.MAX_POINTS,"Combine local offices under the project cap")
	var output := [0,0,0,0]
	sim.workforce.add_output(output,sim.week,true)
	_check(output[0]==sim.workforce._output(0)+3,"Tokyo stacks with the engineer")

func _packs() -> void:
	var sim := Company.new()
	sim.setup("Casey","World")
	_check(sim.setup_work("office") and sim.offices.open_branch(sim,"nyc"),"Two existing leases")
	var pack := Pack.new()
	var files := {"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json")}
	for broken in [{"office_limit":0},{"office_limit":10},{"office_limit":2.5},
			{"regions":{"nyc":{"cost_pct":101.5}}},{"regions":{"nyc":{"cost_pct":201}}},
			{"regions":{"tokyo":{"office_effect":11}}},{"regions":{"stockholm":{"office_effect":26}}}]:
		files["workplace.json"] = JSON.stringify(broken)
		_check(pack.preview(Pack.Archive.encode(files))!="","Reject invalid ZIP rules "+str(broken))
	files["workplace.json"] = JSON.stringify({"office_limit":1,"regions":{"nyc":{"cost_pct":50,"office_effect":22}}})
	var issue := pack.preview(Pack.Archive.encode(files))
	_check(issue=="",issue)
	if issue:
		return
	_round_trip(sim)
	_check(sim.offices.limit()==1 and sim.offices.open_count()==2 and not sim.offices.open_branch(sim,"london"),
		"A smaller pack keeps current leases and blocks further expansion")
	_check(sim.visit("nyc") and sim.workforce._book.rate==26 and sim.work_action("policy_remote")
		and not sim.work_action("policy_office"),"Lowered cap and original contract survive reload")
	_check(sim.visit("sf") and sim.work_action("policy_remote") and sim.visit("nyc") and sim.work_action("policy_office")
		and sim.workforce._book.rate==9 and sim.workforce.office_perk()=="+22% customers","Use new rules for next contract")
	pack.discard()
	_check(sim.offices.limit()==3 and sim.workforce._book.rate==9,"Discard preserves existing rates")
	var demo := FileAccess.get_file_as_bytes("res://dist/Two Offices.zip")
	_check(not pack.preview(Pack.starter()),"Load the starter world")
	pack.accept()
	_check(not pack.preview(demo) and pack.can_combine() and not pack.combine(),"Layer the two-office example over the starter")
	_check(sim.offices.limit()==2 and sim.workforce.office_perk()=="+14% customers"
		and sim.offices.overview(sim)[3].desk==22,"Example changes rent, office output and slots")
	pack.discard()

func _full_network() -> void:
	var pack := Pack.new()
	var files := {"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),
		"workplace.json":JSON.stringify({"office_limit":9})}
	_check(not pack.preview(Pack.Archive.encode(files)),"A custom pack can unlock every city")
	var sim := Company.new()
	sim.setup("Casey","All nine")
	sim.cash = 100000
	for id in Company.Network.Locations.IDS:
		_check(sim.offices.open_branch(sim,id) and sim.visit(id),"Lease and visit "+id)
		for i in 4:
			_check(sim.work_action("hire_"+str(i)),"Fill desk "+str(i)+" in "+id)
	_check(sim.offices.open_count()==9 and sim.offices.headcount()==36,"Fill all nine offices")
	sim.clock.elapsed = 60.
	_check(sim.gatherings.start(sim,"allhands","launch"),"Bring all nine offices into a call")
	_round_trip(sim)
	_check(sim.finish_task(),"Finish the call after reloading")
	pack.discard()
	_check(sim.offices.open_count()==9 and sim.offices.limit()==3,"Going back to default keeps the full team")
	_round_trip(sim)

func _initialize() -> void:
	_footprint()
	_effects()
	_packs()
	_branches()
	_remote_and_departure()
	_limits()
	_saves()
	_full_network()
	if not failures:
		print("Passed branch openings, visits, local hiring, combined skills, settlement, remote work, pivots and network saves.")
	quit(int(failures>0))
