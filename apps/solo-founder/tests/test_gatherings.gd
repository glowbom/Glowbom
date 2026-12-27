extends SceneTree
## Event costs settle once, agenda outcomes apply on completion, only sleep
## consumes a day of retention, and a new ZIP cannot rewrite a reservation.
const Company := preload("res://company.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Fixture := preload("res://tests/test_company.gd")
var failures := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _reload(sim: Company) -> void:
	var data := sim.to_dict()
	_check(sim.restore(JSON.parse_string(JSON.stringify(data))) and data==sim.to_dict(),"Round-trip event state")

func _crew() -> Company:
	var sim := Company.new()
	sim.setup("Alba","Night Owl","ping")
	sim.setup_work("office")
	sim.cash = 25000
	sim.clock.elapsed = 60.
	return sim

func _events() -> void:
	var sim := _crew()
	_check(not sim.gatherings.start(sim,"allhands","launch") and sim.work_action("hire_0"),"Hire first")
	_check(sim.work_action("hire_1") and not sim.gatherings.start(sim,"allhands","launch"),"One city cannot host a global call")
	_check(not sim.gatherings.start(sim,"bar","launch"),"Need a launch or milestone")
	_check(sim.offices.open_branch(sim,"drama") and sim.visit("drama") and sim.work_action("hire_1"),"Hire a second sales lead")
	_check(not sim.gatherings.start(sim,"hawaii","launch"),"Need four people")
	_check(sim.gatherings.start(sim,"allhands","launch") and sim.task_end()==120.,"Start an hour of video")
	_check(not sim.visit("sf") and not sim.rest() and not sim.work_action("fire_1"),"Booking owns the clock and guests")
	sim.clock.elapsed = 90.
	_reload(sim)
	var bad := sim.to_dict()
	bad.task.event.lines[0] = []
	_check(not sim.restore(bad) and sim.task.id=="gathering","Reject malformed dialogue atomically")
	_check(sim.finish_task() and not sim.finish_task() and sim.points==2,"One meeting reward")
	_check(not sim.gatherings.start(sim,"allhands","launch"),"One gathering per day")
	sim.drafts = Fixture.DESIGNS[0].duplicate(true)
	_check(sim.launch(sim.Design.evaluate(sim.drafts,1,sim.track).score) and sim.finish_task() and sim.decide(1),"Ship first product")
	_check(sim.rest() and sim.work_action("hire_2"),"Fourth hire")
	sim.clock.elapsed = 675.
	var cash := sim.cash
	_check(sim.gatherings.start(sim,"bar","care") and sim.cash==cash-140 and sim.task_end()==795.,"Pay for everyone at reservation")
	_reload(sim)
	var forecast := sim.night_plan()
	_check(sim.finish_task() and sim.cash==cash-140 and sim.gatherings.remaining==2,"Two closing days of customer care")
	_check(sim.night_plan().retention==forecast.retention+5,"Event bonus enters the real product forecast")
	_check(sim.rest() and sim.gatherings.remaining==1 and not sim.gatherings.start(sim,"bar","care"),"No repeat for the same milestone")
	_reload(sim)
	var funds := sim.cash
	sim.cash = 900
	_check(not sim.gatherings.start(sim,"hawaii","care") and sim.cash==900,"Reserve company payroll and rent")
	sim.cash = funds
	_check(sim.gatherings.start(sim,"hawaii","care") and sim.cash==funds-900,"Scale retreat price with guest count")
	_reload(sim)
	_check(sim.finish_task() and sim.gatherings.care==10 and sim.gatherings.remaining==5,"Replace the smaller bonus")
	_check(sim.rest() and not sim.gatherings.start(sim,"hawaii","care"),"Seven-day retreat cooldown")
	for i in 4:
		if sim.dilemma(): sim.decide(1)
		_check(sim.rest(),"Another day")
	_check(sim.gatherings.remaining==0 and sim.gatherings.care==0,"Bonus expires")
	_reload(sim)
	var data := sim.to_dict()
	data.gatherings.remaining = 18
	_check(not sim.restore(data),"Reject invalid event state")
	data.erase("gatherings")
	_check(sim.restore(data) and sim.gatherings.last.is_empty(),"Read a save without events")

func _zip(settings: Dictionary, teams := {}) -> PackedByteArray:
	return Archive.encode({"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),
		"office.json":JSON.stringify({"gatherings":settings}),"workplace.json":JSON.stringify(teams)})

func _packs() -> void:
	for rule in [{"hours":0},{"days":20},{"min_people":37},{"min_cities":10},{"cooldown":0},{"base":-1},{"points":11},{"objects":[{}]}]:
		_check(not Pack.parse(_zip({"bar":rule})).error.is_empty(),"Validate event "+str(rule))
	for region in [{"names":[""]},{"names":["A","A"]},{"lat":95},{"skill":"drawing"},{"portraits":["images/missing.jpg"]}]:
		_check(not Pack.parse(_zip({},{"regions":{"drama":region}})).error.is_empty(),"Validate region "+str(region))
	var pack := Pack.new()
	var settings := {"allhands":{"hours":2,"points":7,"lines":{"launch":["One","Two","Three"]}},
		"bar":{"objects":[{"model":"models/lantern.json","position":[0,2,0]}]}}
	_check(not pack.preview(_zip(settings,{"regions":{"drama":{"names":["Eva Varga"]}}})),"Preview regional and event changes")
	pack.accept()
	var export_data := Pack.parse(pack.editable())
	_check(not export_data.error and export_data.sections.models.has("models/lantern.json") and export_data.sections.office.gatherings==Company.Config.section("office").gatherings,"Keep props and rules on export")
	var sim := _crew()
	sim.work_action("hire_1")
	sim.visit("drama")
	sim.work_action("hire_0")
	_check(sim.work_info().staff[0].name=="Eva Varga" and sim.gatherings.start(sim,"allhands","launch"),"Use regional name and custom event")
	Company.Config.reset()
	_reload(sim)
	_check(sim.task_hours()==2 and sim.task.event.lines[1]=="Two" and sim.finish_task() and sim.points==7,"Honor terms across ZIP changes")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_events()
	_packs()
	if not failures:
		print("Passed global calls, toasts, retreats, booking, delivery, cooldown, saves and ZIPs.")
	quit(int(failures>0))
