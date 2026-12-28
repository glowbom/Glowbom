extends SceneTree
## Exercise admissions, office hours, priced rounds and successive ventures.
const Company := preload("res://company.gd")
const Accelerator := preload("res://accelerator.gd")
const Config := preload("res://custom_config.gd")
const Fixtures := preload("res://tests/test_company.gd")
var failures := 0

func _check(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",note)

func _round_trip(sim: Company) -> void:
	var saved := sim.to_dict()
	var view := sim.program_info()
	_check(sim.restore(JSON.parse_string(JSON.stringify(saved))),"Restore "+view.state)
	_check(sim.to_dict()==saved and sim.program_info()==view,"Keep fixed terms, decisions, cap table and lesson progress")

func _review() -> void:
	var sim := Company.new()
	var legacy := sim.to_dict()
	legacy.erase("accelerator")
	_check(sim.restore(legacy) and sim.program_info().state=="ready","Legacy saves can apply")
	_check(not sim.program_action("apply_1") and not sim.program_action("apply_9"),"Reject wrong sector and unknown program")
	_check(sim.program_action("apply_3") and not sim.program_action("apply_2"),"One application at a time")
	_check(not sim.pitch_investors() and not sim.funding_info().can_pitch,"Prevent overlapping funding")
	_round_trip(sim)
	_check(sim.rest() and sim.program_info().state=="rejected" and sim.program_info().news.contains("assign"),"A rejection explains how to improve")
	_check(sim.history[0].contains("Accelerators (G)"),"Morning status points to the program menu")
	_check(sim.program_action("apply_3") and sim.assign(0,"contract") and sim.rest(),"Use the latest evidence")
	_check(sim.program_info().can_accept and sim.program_info().days==2,"Two-day offer")
	var old := sim.to_dict()
	old.accelerator.erase("notices")
	_check(sim.restore(old) and sim.accelerator.notice(sim)=="offer","Offers from old saves still appear")
	_check(sim.accelerator.acknowledge(sim) and not sim.accelerator.acknowledge(sim),"Offer alert appears once")
	_round_trip(sim)
	_check(not sim.accelerator.notice(sim) and not sim.accelerator.sleep_warning(sim),"No duplicate alert or premature expiry")
	_check(sim.program_action("decline") and not sim.program_action("accept") and not sim.funding.raised,"Decline without dilution")
	_check(sim.program_action("apply_3") and sim.rest() and sim.accelerator.notice(sim)=="offer","New application earns a new alert")
	_check(sim.rest() and not sim.accelerator.sleep_warning(sim).is_empty() and sim.rest(),"Warn before the offer lapses")
	_check(sim.program_info().state=="expired" and not sim.program_action("accept"),"No late acceptance")
	_check(sim.program_action("apply_3") and sim.pivot("ping") and not sim.program_action("accept"),"Pivot cancels application")
	_check(sim.pitch_investors() and not sim.program_action("apply_0"),"VC pitch blocks applications")

func _solo() -> Company:
	var sim := Company.new()
	sim.setup("Rae","Warm Start")
	_check(sim.assign(0,"contract") and sim.program_action("apply_3") and sim.rest(),"Solo founder qualifies with an agent")
	var cash := sim.cash
	_check(sim.program_action("accept") and sim.cash==cash+2500 and not sim.program_action("accept"),"Accept the check once")
	_check(sim.funding.founder==96 and sim.funding.raised==2500 and sim.funding.rounds==0,"A real stake before the first angel round")
	_check(sim.program_info().photo.staff.is_empty() and sim.program_info().photo.company==sim.name,"Admission photo")
	_round_trip(sim)
	return sim

func _demo() -> void:
	var sim := _solo()
	_check(not sim.program_action("demo") and not sim.choose("mentor"),"Demo and session gates")
	_check(sim.program_action("mentor_0") and sim.task.id=="mentor" and sim.task_end()==60,"One hour for a mentor")
	sim.clock.elapsed = 14.5
	_round_trip(sim)
	_check(not sim.rest() and not sim.program_action("mentor_1") and not sim.pivot("clips"),"No overlapping tasks")
	_check(sim.finish_task() and sim.points==5 and sim.program_info().mentor_today,"Office hours reward arrives at completion")
	_check(not sim.program_action("mentor_1") and sim.rest() and not sim.program_action("mentor_0"),"One topic per day, no replay")
	sim.drafts = Fixtures.DESIGNS[0].duplicate(true)
	_check(sim.launch(100) and sim.finish_task() and sim.decide(1),"Ship a real release")
	_check(sim.program_action("mentor_1") and sim.finish_task() and sim.customers==6,"Use spare capacity for new customers")
	_check(sim.accelerator.notice(sim)=="ready" and sim.accelerator.acknowledge(sim),"A completed checklist invites a presentation")
	_round_trip(sim)
	_check(not sim.accelerator.notice(sim),"No repeat preview after restoring")
	_check(sim.program_info().can_demo and sim.program_action("demo"),"Introduce the founder to angels")
	_check(not sim.program_action("demo") and sim.funding_info().inbound and sim.funding_info().days==1,"One warm intro")
	_round_trip(sim)
	_check(sim.rest() and sim.funding.state=="offer","Real traction is reviewed")
	var offer := sim.funding_info()
	_check(sim.respond(true) and sim.funding.raised==2500+offer.amount and is_equal_approx(sim.funding.founder,offer.after),"Compound dilution and capital")
	_check(not sim.program_action("apply_3"),"One investment per venture")
	_round_trip(sim)

func _deadlines() -> void:
	var sim := _solo()
	_check(not sim.accelerator.notice(sim) and not sim.program_info().due_today,"Time to prepare")
	_check(sim.rest() and sim.rest() and sim.accelerator.notice(sim)=="mentor_due","Last day to begin mentoring")
	_check(sim.program_info().due_today==1 and sim.accelerator.sleep_warning(sim).contains("mentor"),"Daily cap changes the deadline")
	_check(sim.accelerator.acknowledge(sim) and sim.program_action("mentor_0") and sim.finish_task(),"Complete urgent session")
	_check(not sim.accelerator.sleep_warning(sim) and not sim.accelerator.notice(sim),"Successful session clears at-risk warning")
	_check(sim.rest() and sim.accelerator.notice(sim)=="last_day" and sim.accelerator.acknowledge(sim),"Final morning alert")
	_check(not sim.accelerator.notice(sim) and sim.accelerator.sleep_warning(sim).contains("tonight"),"Final sleep warning persists")
	_check(sim.rest() and sim.accelerator.notice(sim)=="missed" and sim.accelerator.acknowledge(sim),"Missed Demo Day result")
	_round_trip(sim)
	_check(not sim.accelerator.notice(sim) and not sim.accelerator.sleep_warning(sim),"Result acknowledged once")

func _admissions() -> void:
	var sim := Company.new()
	_check(sim.work_action("hire_0") and not sim.program_action("apply_3"),"Human staff preclude solo admission")
	_check(sim.program_action("apply_2") and sim.rest() and sim.rest() and sim.program_action("accept"),"Technical path")
	var photo: Dictionary = sim.program_info().photo
	_check(sim.work_action("fire_0") and sim.program_info().photo==photo and photo.staff[0].id==0,"The photo freezes human colleagues")
	_check(sim.pivot("clips") and sim.program_info().days==5 and sim.funding.founder==95,"A pivot keeps the financing and schedule")
	for i in 5:
		_check(sim.rest(),"Run the program clock")
	_check(sim.program_info().state=="closed" and sim.funding.founder==95 and sim.funding_info().can_pitch,"No demo after the deadline")
	_round_trip(sim)
	sim.setup("Nix","Fan","clips")
	sim.product = 1
	sim.customers = 3
	sim.milestones = 1
	sim.rating = 85
	sim.published = Fixtures.DESIGNS[0]
	_check(sim.program_action("apply_1") and sim.rest() and sim.rest() and sim.program_action("accept"),"Admit an entertainment startup")
	_round_trip(sim)
	sim.setup("Nix","Top","ping")
	sim.product = 2
	sim.customers = 25
	sim.milestones = 2
	sim.capacity = 500
	sim.rating = 85
	sim.published = Fixtures.DESIGNS[1]
	_check(sim.program_action("apply_0") and sim.rest() and sim.rest() and sim.rest(),"Academy review")
	_check(sim.program_action("accept") and sim.program_info().photo.program=="The Academy","Selective program")
	_check(sim.career_action("sell") and sim.career_info().receipt.raised==10000,"Include the accelerator in exit proceeds")
	_round_trip(sim)
	_check(sim.next_venture("Newco","ping",false) and sim.funding.founder==100 and not sim.funding.raised,"Fresh cap table")
	_check(sim.program_info().photo.is_empty() and sim.program_info().album.size()==1,"Retain the souvenir only")
	_check(sim.program_action("apply_2") and sim.rest() and sim.rest() and sim.program_action("accept"),"A repeat founder qualifies")
	_check(sim.program_info().album.size()==2 and sim.program_info().album[0].venture==2,"Newest first")
	_round_trip(sim)

func _validation() -> void:
	var rules := Config.section("programs").duplicate(true)
	_check(not Accelerator.validate(rules),"Validate the program catalog")
	for pair in [["cash",1],["review",0],["duration",2],["equity",300],["color","#abcd"],["name",""]]:
		var broken := rules.duplicate(true)
		broken.programs[0][pair[0]] = pair[1]
		_check(not Accelerator.validate(broken).is_empty(),"Invalid program "+pair[0])
	var sim := _solo()
	rules.programs[3].name = "Different name"
	rules.topics[0].title = "New lesson"
	Config.install({"programs":rules},{})
	_check(sim.program_info().current.name=="One Desk Fellowship" and sim.program_info().topics[0].title!="New lesson","Freeze terms and curriculum")
	_round_trip(sim)
	Config.reset()
	_check(sim.program_action("mentor_2"),"Pending lesson")
	var good := sim.to_dict()
	for i in 10:
		var bad := good.duplicate(true)
		match i:
			0: bad.task.topic = 8
			1: bad.accelerator.attended[0] = sim.week
			2: bad.accelerator.album[0].company = "Other"
			3: bad.accelerator.current.cash += 100
			4: bad.funding.program.equity += 1
			5: bad.erase("accelerator")
			6: bad.accelerator.state = "graduated"
			7: bad.accelerator.album[0].staff = [{"id":100}]
			8: bad.accelerator.notices = ["unknown"]
			9: bad.accelerator.notices = ["offer","offer"]
		_check(not sim.restore(bad) and sim.to_dict()==good,"Invalid save rejected atomically %d"%i)
	var balance := sim.cash
	_round_trip(sim)
	_check(sim.finish_task() and sim.cash==balance+400 and not sim.finish_task(),"Apply the rebate once at task completion")
	_check(sim.rest() and sim.program_action("mentor_1") and sim.finish_task() and not sim.customers,"No phantom customers before a release")
	_check(not sim.program_action("demo"),"Demo requires a paying customer")
	sim.clock.elapsed = 900.
	_check(not sim.program_action("mentor_0"),"No office hours after bedtime")

func _listing() -> void:
	var sim := _solo()
	sim.product = 3
	sim.rating = 95
	sim.customers = 200_000
	sim.capacity = 200_000
	sim.milestones = 4
	sim.published = Fixtures.DESIGNS[2]
	_check(sim.career_action("continue"),"Continue through a unicorn valuation")
	for i in 8:
		_check(sim.rest(),"Measure retention before listing")
	var details := sim.career_info()
	_check(sim.career_action("ipo") and sim.funding_info().founder==details.ipo_after,"Listing dilutes existing accelerator ownership")
	_check(not sim.program_action("apply_0"),"No post-listing admissions")
	_round_trip(sim)

func _custom_cohort() -> void:
	var config := Config.defaults("programs").duplicate(true)
	var topics := []
	for i in 11:
		topics.append({"title":"Session %d"%i,"lesson":"Ask about the last customer purchase.","hours":2,
			"mentor":{"id":3,"name":"Jo","role":"Partner"},"reward":{"cash":200,"points":2}})
	var custom := {
		"name":"A longer program","color":"#aabbcc","description":"Pilot funding for early project teams.",
		"cash":50000,"equity":8,"review":1,"duration":42,"badge":14,"offer_days":7,
		"tracks":["bakery"],"requirements":[{"agent":"pulse","assigned":1,"policy":"remote"},{"version":2}],
		"sessions_per_day":2,"topics":topics,
		"demo":{"sessions":2,"version":1,"customers":4,"score":50,"cash":700,"points":1,"earliest_day":2,"bonus":15},
	}
	for i in range(4,11):
		var row: Dictionary = custom.duplicate(true)
		row.name = "Program %d"%i
		config.programs.append(row)
	_check(not Accelerator.validate(config),"Validate an expanded catalog")
	for pair in [["requirements",[{"custom_code":1}]],["offer_days",0],["badge",16],["tracks",["wrong"]],
			["requirements",[{"agent":"unknown"}]],["demo",{"sessions":12}],["topics",[{"title":"Invalid","lesson":"Valid","hours":0}]]]:
		var bad := config.duplicate(true)
		bad.programs[10][pair[0]] = pair[1]
		_check(not Accelerator.validate(bad).is_empty(),"Reject invalid "+pair[0])
	Config.install({"programs":config},{})
	var sim := Company.new()
	_check(not sim.program_info().programs[10].qualified and not sim.program_action("apply_11"),"Catalog size and dynamic criteria")
	_check(sim.assign(0,"contract") and sim.program_info().programs[10].qualified and sim.program_action("apply_10"),"Apply to an additional program")
	Config.reset()
	_round_trip(sim)
	_check(sim.rest() and sim.program_info().days==7 and sim.program_action("accept"),"Preserve custom terms when pack is removed")
	_check(sim.funding.raised==50000 and sim.cash==51900 and sim.program_info().days==42 and sim.program_info().photo.badge==14,"Six weeks and custom badge")
	_check(sim.accelerator.mentor(10).look==3 and sim.accelerator.mentor(10).name=="Jo","Keep mentor identity")
	_check(sim.program_action("mentor_10") and sim.task_end()==120,"Two-hour lesson")
	sim.clock.elapsed = 73.
	_round_trip(sim)
	_check(sim.finish_task() and sim.cash==52100 and sim.points==2,"Combined lesson rewards")
	_check(not sim.program_action("mentor_10") and sim.program_action("mentor_9") and sim.finish_task(),"Multiple unique sessions per day")
	_check(not sim.program_action("mentor_8") and not sim.program_action("demo"),"Daily cap and demo opening date")
	_round_trip(sim)
	_check(sim.rest(),"Open Demo Day")
	sim.customers = 4
	sim.product = 1
	sim.published = Fixtures.DESIGNS[0]
	sim.milestones = 1
	sim.rating = 53
	var cash := sim.cash
	var gameplay := Config.defaults("gameplay").duplicate(true)
	gameplay.fundraising.names[0] = "Pre-seed"
	Config.install({"gameplay":gameplay},{})
	_check(sim.program_info().current.demo_reward.contains("Pre-seed"),"Use the first funding stage from the active pack")
	_check(sim.program_action("demo") and sim.cash==cash+700 and sim.points==5 and not sim.program_action("demo"),"Demo Day rewards only once")
	_check(sim.program_info().news.contains("Pre-seed"),"Name the current stage after graduation")
	Config.reset()
	_round_trip(sim)
	_check(sim.rest() and sim.funding.state=="offer" and sim.rating==53,"Temporary quality bonus earns a real review")
	_check(not sim.to_dict().funding.has("intro_bonus"),"Clear bonus once evaluated")
	_round_trip(sim)

func _prelaunch() -> void:
	var rules := Config.defaults("programs").duplicate(true)
	var row: Dictionary = rules.programs[0]
	row.demo = {"sessions":0,"version":0,"customers":0,"introduction":false,"cash":500}
	row.requirements = []
	row.review = 1
	rules.programs = [row]
	rules.topics = [{"title":"Optional","lesson":"Talk to real customers."}]
	_check(not Accelerator.validate(rules),"A one-program, one-topic catalog")
	Config.install({"programs":rules},{})
	var sim := Company.new()
	_check(sim.program_action("apply_0") and sim.rest() and sim.program_action("accept"),"Accept a custom prelaunch offer")
	var cash := sim.cash
	_check(sim.program_action("demo") and sim.cash==cash+500 and sim.funding_info().can_pitch,"Present without a live phone or automatic intro")
	_round_trip(sim)
	Config.reset()

func _legacy() -> void:
	var sim := _solo()
	var old := sim.to_dict()
	for key in ["badge","tracks","solo","requirements","demo","offer_days","sessions_per_day"]:
		old.accelerator.current.erase(key)
	for topic in old.accelerator.topics:
		for key in ["mentor","reward","hours"]:
			topic.erase(key)
	old.accelerator.album[0].erase("badge")
	_check(sim.restore(old) and sim.program_info().photo.badge==3 and sim.program_action("mentor_0"),"Import old frozen terms and photo")
	_check(sim.finish_task() and sim.points==5,"Legacy lesson keeps reward")
	_round_trip(sim)

func _initialize() -> void:
	_review()
	_demo()
	_deadlines()
	_admissions()
	_validation()
	_listing()
	_custom_cohort()
	_prelaunch()
	_legacy()
	if not failures:
		print("Passed admissions, mentorship, dilution, graduation, program packs, saved photos and repeat ventures.")
	quit(1 if failures else 0)
