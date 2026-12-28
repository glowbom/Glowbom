extends SceneTree
## Use the same built ZIP and controls that players get.
const Game := preload("res://main.tscn")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Company := preload("res://company.gd")
const Config := preload("res://custom_config.gd")
const Fixtures := preload("res://tests/test_company.gd")
const Design := preload("res://design.gd")
const Actions := preload("res://activities.gd")
const MANIFEST := '{"format":"solo-founder","version":1,"name":"Workshop"}'
var failed := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failed += 1

func _initialize() -> void:
	call_deferred("_run")

func _pack(rules: Dictionary) -> PackedByteArray:
	return Archive.encode({"manifest.json":MANIFEST,"gameplay.json":JSON.stringify(rules)})

func _reload(sim: Company) -> void:
	var save := sim.to_dict()
	var fresh := Company.new()
	_check(fresh.restore(JSON.parse_string(JSON.stringify(save))),"Save loads across packs")
	_check(fresh.to_dict()==save,"JSON round trip keeps all terms")
	_check(sim.restore(fresh.to_dict()),"Load restored state")

func _invalid() -> void:
	var bad_task := {"title":"Gift","description":"Win","hours":1,"script":"x"}
	for item in [
		{"hours":{"pitch":0}},{"hours":{"work":2.5}},{"schedule":{"lunch_start":8}},
		{"schedule":{"exercise_minutes":240,"work_end":21}},{"schedule":{"pace":0}},
		{"agents":{"sales":[1,2,3,4,5]}},{"agents":{"contract":[0,4]}},{"agents":{"hosting":[0,0,1,2,101]}},
		{"economy":{"minimum_score":0}},{"economy":{"bills":-1}},{"economy":{"starting_slots":3}},
		{"audience":{"min_retention":90}},{"fundraising":{"names":["A"]}},
		{"activities":[bad_task]},{"activities":[{"title":"Bad","description":"Test","hours":1,"tracks":["oops"]}]},
		{"challenges":[{"title":"Test","request":"Bad","track":"ping","release":1,"needs":["card"],"hand":0}]},
	]:
		_check(not Pack.parse(_pack(item)).error.is_empty(),"Reject "+str(item))
	var malformed := Config.defaults("workplace").duplicate(true)
	malformed.candidates[0].meeting = {"points":12}
	_check(Company.Workforce.validate(malformed)!="","Bound meeting rewards")
	malformed = Config.defaults("workplace").duplicate(true)
	malformed.hybrid_days = [1,1]
	_check(Company.Workforce.validate(malformed)!="","Duplicate hybrid day")

func _terms(sample: PackedByteArray) -> void:
	var manager := Pack.new()
	_check(manager.preview(sample)=="","Preview Athens")
	manager.accept()
	var edited := Pack.parse(manager.editable())
	_check(not edited.error and edited.sections.gameplay==Config.section("gameplay"),"Export editable rules")
	_check(not manager.preview(_pack({"economy":{"subscription":29}})) and manager.can_combine(),"Offer to patch a saved world")
	_check(not manager.combine() and Config.section("gameplay").economy.subscription==29 and Config.section("gameplay").activities.size()==3 and Config.section("profile").company=="Agora","Combine only supplied rules")
	manager.discard()
	_check(Config.section("gameplay").economy.subscription==13,"Discard restores original prices")
	var sim := Company.new()
	sim.setup("A","B","ping")
	_check(sim.cash==4200 and sim.capacity==8 and sim.daily_net==-185,"Starting budget")
	_check(sim.setup_work("hybrid") and not sim.work_info().at_office,"Remote on day one")
	_check(sim.work_action("hire_0") and sim.work_action("hire_4"),"Extended roster")
	_check(sim.night_plan().people_net==380,"Both consulting contributors")
	_check(not sim.work_action("call_0"),"Too early")
	sim.clock.elapsed = 120.
	_check(sim.work_action("call_0") and sim.finish_task() and sim.points==1,"Custom call reward")
	_check(sim.work_action("call_4"),"Second daily meeting")
	Config.reset()
	_reload(sim)
	_check(sim.work_info().staff.size()==2 and sim.finish_task(),"Removed catalog retains the extra contract")
	_check(sim.work_action("fire_4"),"End the old contract")
	manager.discard()
	sim.setup("A","B","ping")
	_check(sim.choose("work") and sim.task_end()==120,"Configured task length")
	var forged := sim.to_dict()
	forged.task.rates.economy.freelance = -10
	_check(not sim.restore(forged),"Reject corrupt prices")
	Config.reset()
	_reload(sim)
	_check(sim.finish_task() and sim.cash==4720 and sim.clock.hour==9.,"Initial invoice after resetting pack")
	manager.discard()
	sim.setup("A","B","ping")
	sim.product = 1
	sim.drafts = [Fixtures.CARD,Fixtures.STAR,Fixtures.BUTTON]
	var report := Design.evaluate(sim.drafts,2,sim.track)
	_check(Design.brief(2,sim.track).needs.has("save") and sim.launch(report.score),"Alternate drawing challenge")
	Config.reset()
	_reload(sim)
	_check(sim.finish_task() and sim.rating==report.score and sim.product==2,"Keep the original sketch test")
	manager.discard()
	sim.setup("A","B","ping")
	sim.product = 2
	sim.customers = 100
	sim.capacity = 150
	sim.rating = 80
	sim.published = [Fixtures.CARD,Fixtures.STAR,Fixtures.BUTTON]
	sim.milestones = 2
	sim.partner = true
	_check(sim.metrics().revenue==1300 and sim.funding_info().round=="First check","Custom fundraising and pricing")
	_check(sim.program_action("apply_0") and sim.rest() and sim.rest(),"Apply with 100 customers")
	var before := sim.cash
	_check(sim.program_action("accept") and sim.cash==before+50000 and sim.funding.founder==95.,"Athens investment")
	_check(sim.program_action("mentor_0") and sim.task_hours()==2,"Mentor duration")
	_reload(sim)
	_check(sim.finish_task() and sim.points==4,"Mentor rewards")
	_check(sim.program_action("mentor_1") and sim.finish_task() and sim.customers==112,"Independent second lesson")
	Config.reset()

func _funding() -> void:
	var manager := Pack.new()
	var patch := {"fundraising":{"min_check":[6200,50000,500000],"check_step":[100,1000,10000],"base_multiple":[8,9,10]}}
	_check(not manager.preview(_pack(patch)),"Load round prices")
	var sim := Company.new()
	sim.funding.setup(true,true)
	_check(sim.pitch_investors() and sim.rest(),"Repeat founder review")
	var offer := sim.funding_info()
	_check(offer.amount==6200 and is_equal_approx(offer.equity,10.),"Custom offer and dilution")
	Config.reset()
	_reload(sim)
	_check(sim.respond(true) and sim.funding.raised==6200,"Accept original offer after switching pack")
	_reload(sim)
	_check(sim.funding.raised==6200 and is_equal_approx(sim.funding.founder,90.),"Signed check stays locked")
	var bad := sim.to_dict()
	bad.funding.deals[0].pricing.step = 0
	_check(not sim.restore(bad),"Reject invalid locked prices")

func _bookings() -> void:
	var manager := Pack.new()
	var row := {"title":"Host a demo","description":"Bring a friend","hours":2,"cash":70,"cost":30,"points":3,"every":2}
	var patch := {"schedule":{"pace":20,"fast":3,"lunch_minutes":60,"focus":7},"activities":[row],
		"audience":{"base_trials":100,"rating_percent":0,"customer_percent":0,"min_retention":70},
		"agents":{"meeting_points":1,"contract_base":400,"first_hire":220}}
	_check(manager.preview(_pack(patch))=="","Load custom activities")
	var sim := Company.new()
	sim.clock.fast = true
	sim.clock.tick(6.)
	_check(sim.clock.elapsed==360 and sim.clock.focus==7,"Pace and focus")
	_check(sim.hire(1) and sim.cash==1780 and sim.points==1,"Agent terms")
	_check(sim.assign(1,"contract") and sim.night_plan().agent_net==400,"Agent job")
	_check(sim.audience.signups(50,55,0)==100,"Organic signup factors")
	_check(Actions.start(sim,0) and sim.spendable_cash()==1750,"Activity reservation")
	_check(not Actions.start(sim,0) and not sim.rest(),"Cannot overlap")
	var bad := sim.to_dict()
	bad.task.activity.hours = 7
	_check(not sim.restore(bad),"Reject inconsistent hour snapshot")
	bad = sim.to_dict()
	bad.task.activity.code = "run"
	_check(not sim.restore(bad),"Reject unknown activity keys in a save")
	Config.reset()
	_reload(sim)
	_check(sim.finish_task() and sim.cash==1820 and sim.points==4 and not sim.finish_task(),"Complete once after reset")
	manager.preview(_pack(patch))
	_check(sim.rest() and not Actions.start(sim,0),"Calendar gate")
	sim.rest()
	sim.clock.elapsed = 850
	_check(not Actions.start(sim,0),"Too late to start")
	Config.reset()

func _run() -> void:
	_invalid()
	var sample := FileAccess.get_file_as_bytes("res://dist/Athens Founders.zip")
	_terms(sample)
	_funding()
	_bookings()
	var game := Game.instantiate()
	game.store.file_path = "user://gameplay-test-%d.json"%randi()
	game.sound = false
	game.motion = false
	root.add_child(game)
	game.set_process(false)
	game._shortcut(KEY_K)
	game._import_pack(sample,"")
	_check(game.ui.find_child("pack_gameplay",true,false)!=null,"Preview action")
	game._command("pack_gameplay")
	game._command("ui_next")
	game._command("ui_phone")
	_check(game.ui.find_child("activity_start_0",true,false)!=null and not game.current,"Isolated activity preview")
	game._command("back")
	game._command("pack_apply")
	for id in ["back","new","start","skip","pause","activities"]:
		game._command(id)
	_check(game.panel=="activities","Open from the menu")
	game._shortcut(KEY_ESCAPE)
	game._shortcut(KEY_ESCAPE)
	game._shortcut(KEY_J)
	_check(game.panel=="activities" and not game.ui.find_child("activity_start_1",true,false),"Keyboard and locked task")
	game._shortcut(KEY_ESCAPE)
	game._command("tasks")
	game.ui.find_child("activities",true,false).pressed.emit()
	_check(game.panel=="activities","Pack tasks available from the chooser")
	game._shortcut(KEY_ESCAPE)
	_check(game.panel=="tasks","Back from a custom activity")
	game._command("activities")
	game._command("activity_start_0")
	_check(game.sim.task.get("id")=="activity" and game.sim.cash==4200,"Real activity from UI")
	game._shortcut(KEY_T)
	_check(game.sim.points==2 and game.sim.cash==4165 and game.sim.clock.hour==8.,"Time jump pays the cost exactly once")
	game._shortcut(KEY_K)
	game._command("pack_reset")
	game._command("pack_apply")
	var temp: String = game.store.file_path
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	Config.reset()
	if failed==0:
		print("Passed gameplay validation, economics, sketch grading, custom activities, variable teams, Athens and save recovery.")
	quit(int(failed>0))
