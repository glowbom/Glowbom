extends SceneTree
## Guidance is optional. Quotes must never grant money, advance time, accept
## an offer, or silently hire for the player, even after a path switch.
const Goals := preload("res://founder_goals.gd")
const Company := preload("res://company.gd")
const Config := preload("res://custom_config.gd")
const Fixtures := preload("res://tests/test_company.gd")
var failures := 0

func _check(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",note)

func _route(sim: Company, path: String, id: String, action: String) -> Dictionary:
	var info := Goals.info(sim,path)
	var active: Dictionary = info.next
	_check(not active.is_empty() and active==info.goals[0],"A leading goal")
	_check(active.get("id")==id and active.get("action")==action,"Expected "+id+" · "+action+" got "+str(active))
	for item in info.goals:
		_check(not item.title.is_empty() and not item.reward.is_empty() and item.target>0 and item.progress>=0,"Actionable "+item.id)
	return active

func _product() -> void:
	var sim := Company.new()
	sim.setup("Rae","Signal","sketch")
	var before := sim.to_dict().duplicate(true)
	for path in Goals.PATHS:
		var result := Goals.info(sim,path)
		_check(result.path==path and result.paths.size()==4 and result.goals.size()<=3,"Select "+path)
	_check(sim.to_dict()==before,"Inspecting all paths is free")
	_check(Goals.info(sim,"unknown").path=="","Unrecognized path falls back to free")
	_route(sim,"","launch","build")
	_check(Goals.info(sim).goals.any(func(g): return g.id=="grant" and "$300" in g.reward),"A real matching request")
	sim.requests.complete(sim.career.day,sim.track,1,100)
	_check(not Goals.info(sim).goals.any(func(g): return g.id=="grant"),"A paid offer is never advertised twice")
	sim.cash = 1
	_route(sim,"","cash","work")
	sim.cash = 2000
	sim.clock.elapsed = 860.
	_route(sim,"","tomorrow","skip_time")
	sim.clock.elapsed = 0.
	for track in Company.Startups.ALL_IDS:
		sim.setup("Rae","Signal",track)
		sim.product = 1
		sim.customers = 2
		sim.milestones = 1
		var g := _route(sim,"","customers","pitch")
		_check(g.button==sim.growth_title() and g.target==(sim.expansion_target() if sim.expansion_target()>sim.customers else 20),"Market fitting growth in "+track)
		sim.customers = sim.capacity
		var next: Dictionary = Goals.info(sim).next
		_check(next.action=="scale" or (sim.can_grow_directly() and next.action=="pitch"),"Capacity tradeoff in "+track)
		sim.capacity = 20
		sim.customers = 20
		_route(sim,"","launch","build")
		sim.customers = 25
		_check(Goals.info(sim).next.is_empty(),"Do not talk over a decision")
	sim.cash = 0
	_check(Goals.info(sim).next.is_empty(),"No objectives after bankruptcy")

func _team() -> void:
	var sim := Company.new()
	_route(sim,"agents","assign","agents")
	_check(sim.assign(0,"contract"),"Assign first agent")
	_route(sim,"agents","agent","agents")
	sim.cash = 1000
	_route(sim,"agents","cash","work")
	sim.cash = 2000
	_check(sim.hire(1),"Hire agent")
	_route(sim,"agents","assign","agents")
	_check(sim.assign(1,"contract"),"Assign second job")
	_route(sim,"agents","launch","build")
	sim.product = 1
	sim.customers = 1
	sim.milestones = 1
	_route(sim,"agents","pair","agents")
	_check(sim.assign(1,"sales"),"Separate duties")
	_route(sim,"agents","customers","pitch")
	_route(sim,"people","hire","people")
	_check(sim.work_action("hire_0"),"Hire an employee")
	var info := Goals.info(sim,"solo")
	_check(info.path=="" and info.suggested=="people" and not info.paths[1].eligible,"New employee removes solo advice")
	sim.clock.elapsed = 60.
	_route(sim,"people","meeting","people")
	_check(sim.work_action("call_0"),"Call an employee")
	_route(sim,"people","task","skip_time")
	_check(sim.finish_task(),"Finish a meeting")
	_route(sim,"people","customers","pitch")
	_check(sim.visit("london") and not Goals.info(sim,"solo").paths[1].eligible,"Nonlocal staff still count")

func _solo() -> void:
	var sim := Company.new()
	_route(sim,"solo","assign","agents")
	_check(sim.assign(0,"contract"),"Qualify")
	var apply := _route(sim,"solo","apply","programs")
	_check(apply.program==3 and "2,500" in apply.reward and sim.program_action("apply_3"),"Application matches actual rules")
	_check(Goals.info(sim,"solo").goals.any(func(g): return g.id=="review"),"Live application")
	_check(sim.assign(0,"idle"),"Lose eligibility before review")
	_route(sim,"solo","assign","agents")
	_check(sim.assign(0,"contract"),"Regain eligibility in time")
	_check(sim.rest(),"Finish review")
	_route(sim,"solo","offer","programs")
	_check(sim.program_action("accept"),"Sign offer")
	_route(sim,"solo","mentor","programs")
	_check(sim.program_action("mentor_0") and sim.finish_task(),"Use one session")
	_route(sim,"solo","launch","build")
	_check(sim.rest(),"Unlock another lesson")
	sim.drafts = Fixtures.DESIGNS[0].duplicate(true)
	_check(sim.launch(100) and sim.finish_task() and sim.decide(1),"Real launch")
	_check(sim.program_action("mentor_1") and sim.finish_task(),"Complete lessons")
	_route(sim,"solo","demo","programs")
	_check(sim.program_action("demo") and sim.rest(),"Demo triggers fundraising")
	_route(sim,"solo","term_sheet","investors")
	_check(sim.respond(true),"Take funding")
	_check(not Goals.info(sim,"solo").goals.any(func(g): return g.id=="apply"),"No second application")
	sim.setup("Rae","No payroll")
	_check(sim.assign(0,"contract") and sim.program_action("apply_3") and sim.rest() and sim.work_action("hire_0"),"Hire before accepting")
	var offer := _route(sim,"solo","offer","programs")
	_check("ineligible" in offer.title.to_lower() or "eligibility" in offer.title.to_lower(),"Warn instead of promising cash")
	sim.setup("Rae","Funded first")
	_check(sim.pitch_investors(),"Begin raising before applying")
	_check(not Goals.info(sim,"solo").goals.any(func(g): return g.id=="apply"),"Do not offer blocked application")
	var rules := Config.defaults("programs").duplicate(true)
	var custom: Dictionary = rules.programs.pop_back()
	custom.name = "Custom Solo"
	custom.requirements = [{"version":2}]
	rules.programs.push_front(custom)
	Config.install({"programs":rules},{})
	sim.setup("Rae","Custom")
	_check("Custom Solo" in Goals.info(sim,"solo").paths[1].detail,"Find renamed and reordered accelerator")
	_check(Goals.info(sim,"solo").goals.any(func(g): return g.id=="qualify" and "v2" in g.detail),"Show custom requirements")
	sim.product = 2
	var row := _route(sim,"solo","apply","programs")
	_check(row.program==0,"Custom program index")
	Config.reset()

func _initialize() -> void:
	_product()
	_team()
	_solo()
	if not failures:
		print("Passed live goals, all venture stages, hiring, program eligibility, mentorship and no duplicate rewards.")
	quit(int(failures>0))
