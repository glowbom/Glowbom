extends SceneTree
## Exercise the same quotes, day clock and JSON saves as a live company.
const Company := preload("res://company.gd")
const Config := preload("res://custom_config.gd")
const Workforce := preload("res://workforce.gd")
var failures := 0

func _expect(passed: bool, label: String) -> void:
	if not passed:
		failures += 1
		printerr("FAIL ",label)

func _round_trip(sim: Company) -> void:
	var saved := sim.to_dict()
	var view := sim.work_info()
	_expect(sim.restore(JSON.parse_string(JSON.stringify(saved))),"Restore workplace")
	_expect(sim.to_dict()==saved and sim.work_info()==view,"Keep staff, quotes and pending meeting")

func _remote() -> void:
	var sim := Company.new()
	var before := sim.to_dict()
	_expect(sim.work_info().total==0 and sim.work_info().staff.is_empty(),"Start solo at home")
	_expect(not sim.work_action("hire_4") and not sim.choose("call") and not sim.choose("meet") and sim.to_dict()==before,"Cannot bypass the staff menu")
	_expect(sim.work_action("hire_0") and not sim.work_action("hire_0"),"One hiring fee")
	_expect(sim.cash==1680 and sim.work_info().payroll==45 and sim.work_info().staff[0].matching,"Salary and preference")
	_expect(not sim.work_action("call_0"),"Wait until 08:00")
	sim.clock.elapsed = 60.
	_expect(not sim.work_action("meet_0") and not sim.work_action("call_3"),"No physical meeting at home and no calls to candidates")
	_expect(sim.work_action("call_0") and sim.task_end()==120 and sim.points==0,"Start one-hour video call")
	_expect(not sim.work_action("fire_0") and not sim.work_action("policy_office") and not sim.choose("work") and not sim.rest(),"No interruption")
	sim.clock.elapsed = 73.5
	_round_trip(sim)
	var good := sim.to_dict()
	for invalid in [["person",1],["id","meet"],["start",45.]]:
		var bad := good.duplicate(true)
		bad.task[invalid[0]] = invalid[1]
		_expect(not sim.restore(bad) and sim.to_dict()==good,"Reject forged meeting atomically")
	_expect(sim.finish_task() and sim.points==4 and sim.clock.hour==9 and not sim.finish_task(),"Award immediate booking once")
	_expect(sim.work_action("hire_1") and not sim.work_action("call_1"),"One meeting per day even after hiring")
	_expect(sim.assign(0,"contract"),"Agent works at night")
	sim.clock.elapsed = 600.
	_expect(not sim.work_action("hire_2"),"Day shift is over")
	var plan := sim.night_plan()
	_expect(plan.payroll==130 and plan.people_points==6 and plan.agent_net==150 and plan.net==-230,"Combine income and expenses once")
	_expect(sim.points==4 and sim.cash==1200,"Forecast is read-only")
	_expect(sim.rest() and sim.cash==970 and sim.points==10 and sim.week==2,"Single overnight settlement")
	_expect(not sim.work_info().met and not sim.work_action("meet_1"),"New day")
	sim.clock.elapsed = 540.
	_expect(sim.work_action("call_1") and sim.finish_task() and sim.customers==0 and sim.cash==1130,"Sales before launch gets a client fee")
	_round_trip(sim)

func _leases() -> void:
	var sim := Company.new()
	_expect(sim.setup_work("hybrid") and sim.work_info().brand=="Coworking Space","Start in a shared workspace")
	_expect(sim.work_info().rent==18 and sim.work_info().quotes.hire_0.total==81,"Seat for founder and new hire")
	_expect(sim.work_action("hire_0") and sim.work_info().rent==36,"Two desks")
	_expect(sim.work_action("private_1") and sim.work_info().rent==40,"Flat private room rate")
	_expect(sim.work_action("hire_1") and not sim.work_action("hire_2"),"Founder counts toward suite capacity")
	sim.clock.elapsed = 60.
	_expect(sim.work_action("meet_0"),"In-person meeting")
	_round_trip(sim)
	_expect(sim.finish_task() and sim.points==5,"In-person bonus before end of day")
	_expect(sim.rest() and not sim.work_info().at_office and sim.work_info().rent==40,"Keep suite on remote days")
	sim.clock.elapsed = 60.
	_expect(not sim.work_action("meet_0") and sim.work_action("shared_2"),"Coworking seat on hybrid home day")
	_expect(sim.work_info().rent==40,"Changing a lease keeps today's commitment")
	_expect(sim.work_action("policy_office") and sim.work_info().rent==48,"Mandate attendance")
	_expect(sim.work_action("policy_remote") and sim.work_info().venue=="home","Return home")
	_expect(sim.work_action("fire_1") and not sim.work_action("hire_1"),"No free rehiring")
	_expect(sim.work_info().total==178 and sim.work_info().staff.size()==1,"No refund for wages or rent")
	_round_trip(sim)
	_expect(sim.rest() and sim.work_info().total==45,"Drop old obligations next morning")
	_expect(sim.pivot("rides") and sim.work_info().staff.size()==1,"Keep people across product pivots")
	var old := sim.to_dict()
	old.erase("workplace")
	_expect(sim.restore(old) and sim.work_info().total==0,"Legacy save starts at home")
	var hybrid := Company.new()
	_expect(hybrid.setup_work("hybrid") and hybrid.rest() and hybrid.work_info().rent==0,"No shared desks billed on home days")
	_expect(hybrid.rest() and hybrid.work_info().rent==18,"Hybrid team comes back")

func _growth() -> void:
	var sim := Company.new()
	sim.product = 2
	sim.customers = 24
	sim.capacity = 25
	sim.milestones = 1
	sim.cash = 5000
	sim.rating = 75
	sim.published = [[0,0,2,2]]
	_expect(sim.setup_work("office")==false and sim.work_action("private_0"),"Change policy in an existing company")
	for i in 4:
		_expect(sim.work_action("hire_%d"%i),"Staff private office")
	_expect(sim.assign(0,"sales") and sim.night_plan().added==1,"Day and night sales share limited capacity")
	sim.clock.elapsed = 60.
	_expect(sim.work_action("meet_1") and sim.finish_task() and sim.customers==25,"Close a sale at a milestone")
	_expect(not sim.work_action("fire_0") and sim.decide(1),"Resolve the milestone first")
	_expect(sim.night_plan().added==0 and sim.night_plan().retention==4 and sim.night_plan().people_net==145,"Roles respect caps and preference")
	_expect(sim.career_action("sell") and not sim.work_action("call_0"),"No meetings with the sold company")
	_round_trip(sim)
	_expect(sim.next_venture("Second","rides",false) and sim.setup_work("hybrid"),"Choose policy again for new venture")
	_expect(sim.work_info().staff.is_empty() and sim.work_info().rent==18 and sim.cash==2000,"No old salaries or leases")

func _packs() -> void:
	var rules := Config.defaults("workplace").duplicate(true)
	_expect(Workforce.validate(rules)=="","Valid starter workplace")
	var sim := Company.new()
	_expect(sim.work_action("private_1") and sim.work_action("hire_0"),"Lock rates")
	rules.brands[1].suite = 98
	rules.brands[1].capacity = 5
	rules.candidates[0].name = "Ana"
	rules.candidates[0].salary = 80
	rules.candidates[0].agenda = "Review the latest production incident"
	rules.candidates[1].erase("agenda")
	_expect(Workforce.validate(rules)=="","Custom and omitted agendas are valid")
	Config.install({"workplace":rules},{})
	_round_trip(sim)
	var view := sim.work_info()
	_expect(view.total==85 and view.staff[0].name=="Ana" and view.brands[1].capacity==3,"New names preserve locked terms")
	_expect(view.staff[0].agenda==rules.candidates[0].agenda and view.candidates[1].agenda=="Review the sales pipeline","Restore a missing agenda")
	Config.reset()
	for topic in ["", "two\nlines", "a".repeat(49), 7]:
		var bad := rules.duplicate(true)
		bad.candidates[1].agenda = topic
		_expect(not Workforce.validate(bad).is_empty(),"Reject unsafe or oversized agendas")
	for change in [["desk",0],["suite",500],["capacity",1],["name",""]]:
		var bad := rules.duplicate(true)
		bad.brands[0][change[0]] = change[1]
		_expect(not Workforce.validate(bad).is_empty(),"Reject invalid brand")
	var data := sim.to_dict()
	for invalid in [["rate",0],["contracts",[1,2,3,4]],["policy","unknown"],["booked",-10],["contracts",[-1,"salary",0,0]]]:
		var bad := data.duplicate(true)
		bad.workplace[invalid[0]] = invalid[1]
		_expect(not sim.restore(bad) and sim.to_dict()==data,"Reject malformed workplace atomically")

func _initialize() -> void:
	_remote()
	_leases()
	_growth()
	_packs()
	if failures==0:
		print("Passed human teams, meetings, rent, payroll, night shifts, venture changes, packs and saves.")
	quit(1 if failures else 0)
