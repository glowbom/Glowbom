extends SceneTree
## Exercise the scheduled transitions through live controls, not just scene previews.
const Game := preload("res://main.tscn")
const Company := preload("res://company.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _reload(sim: Company) -> void:
	var copy := Company.new()
	var data: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	_check(copy.restore(data) and copy.journey()==sim.journey() and copy.task==sim.task,"Restore leg and pending task")

func _press(game, id: String) -> void:
	var b := game.ui.find_child(id,true,false) as Button
	_check(b!=null and not b.disabled,"Find "+id)
	if b and not b.disabled:
		b.pressed.emit()

func _run() -> void:
	var game := Game.instantiate()
	game.store.file_path = "user://office-day-%d.json"%randi()
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	for id in ["new","policy","start_policy_hybrid","start","skip"]:
		game._command(id)
	var sim: Company = game.sim
	var stage = game.workplace
	_check(sim.journey().key=="wake" and game.studio.visible,"Wake up at home")
	sim.clock.elapsed = 29.
	game._process(.1)
	_check(sim.journey().key=="commute" and stage.destination!=null and not game.studio.visible,"Take morning tram automatically")
	_reload(sim)
	game._shortcut(KEY_R)
	_check(not game.studio.outing,"Stay aboard while commuting")
	game._command("clock")
	game._process(.25)
	_check(sim.clock.elapsed==30.,"Pause on tram")
	game._command("skip_time")
	_check(sim.clock.elapsed==60. and stage.room!=null and not stage.destination,"Office opens")
	for id in ["crew","people","people_tab_hire","people_do_hire_0"]:
		_press(game,id)
	_press(game,"people_do_lunch_terrace")
	sim.clock.elapsed = 295.
	_check(not sim.work_action("meet_0") and not sim.work_action("coffee_0"),"Never double-book an outdoor lunch")
	sim.clock.elapsed = 315.
	_check(not sim.work_action("call_0"),"Stay at lunch until returning to the office")
	sim.clock.elapsed = 60.002
	_press(game,"people_do_coffee_0")
	_check(sim.task_title()=="Coffee · Mara Chen" and sim.journey().key=="to_cafe","Leave for a scheduled coffee")
	var departure := sim.to_dict()
	_reload(sim)
	_check(not sim.points and not sim.work_action("coffee_0"),"No second reservation or early reward")
	game._shortcut(KEY_T)
	_check(sim.journey().key=="coffee" and stage.destination!=null and sim.clock.elapsed==68.002,"Walk to café")
	_reload(sim)
	var question: String = game.ui.day_hud._remaining.text
	for step in 10:
		game._process(.25)
	_check(game.ui.day_hud._remaining.text!=question and game.ui.day_hud._remaining.text.contains("Mara"),"Coworker replies")
	_reload(sim)
	game._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	for id in ["pause","home","continue","slot0"]:
		game._command(id)
	_check(sim.journey().key=="coffee" and game.workplace.destination!=null,"Resume seated with the coworker")
	game._shortcut(KEY_T)
	_check(sim.journey().key=="from_cafe" and not sim.points,"Walk back before collecting rewards")
	game._shortcut(KEY_T)
	_check(is_equal_approx(sim.clock.elapsed,120.002) and not sim.task and sim.points==5 and not sim.work_action("meet_0"),"One meeting and one reward")
	var before := sim.to_dict()
	departure.task.id = "call"
	_check(not sim.restore(departure) and sim.to_dict()==before,"Coffee requires an in-person booking")
	for key in ["to_cafe","terrace","from_cafe"]:
		game._shortcut(KEY_T)
		_check(sim.journey().key==key and stage.destination!=null and not game.studio.visible,"Scheduled outside lunch "+key)
		_check(not sim.work_action("lunch_office"),"Keep chosen lunch after leaving")
		_reload(sim)
	game._shortcut(KEY_T)
	_check(sim.clock.elapsed==380 and stage.room!=null and sim.clock.focus==5,"Back at the office with lunch focus")
	for key in ["to_gym","workout","homebound"]:
		game._shortcut(KEY_T)
		_check(sim.journey().key==key and stage.destination!=null and not game.studio.visible,"Evening "+key)
		_reload(sim)
		for command in ["camera","zoom_in","zoom_out","reset"]:
			game._command(command)
	_check(sim.clock.elapsed==660 and sim.clock.focus==5,"No workout credit until the full break ends")
	game._shortcut(KEY_T)
	_check(sim.clock.elapsed==680 and game.studio.visible and not stage.visible and sim.clock.focus==10,"Back home before bed")
	_check(sim.cash==departure.cash and sim.week==1,"Travel never settles finances")
	game._shortcut(KEY_T)
	_check(game.panel=="bedtime","Day review happens at home")
	game._shortcut(KEY_S)
	game._shortcut(KEY_T)
	_check(sim.week==2 and sim.journey().is_empty(),"Hybrid remote day")
	sim.clock.elapsed = 120.
	_check(not sim.work_action("coffee_0") and not sim.work_action("lunch_office"),"Office outings unavailable on remote days")
	sim.clock.elapsed = 635.
	game.redraw()
	_check(not stage.visible and game.studio._activity=="exercise","Remote workout in loft")
	var old := sim.to_dict()
	old.workplace.erase("lunch")
	_check(sim.restore(old) and sim.workforce.lunch_place()=="office","Migrate saves with no lunch preference")
	old.workplace.lunch = "unknown"
	_check(not sim.restore(old),"Reject invalid saved lunch")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.free()
	_custom()
	if not failures:
		print("Passed office commutes, coffee chats, outside lunch, gym, evening returns, remote days, ZIPs and saves.")
	quit(int(failures>0))

func _zip(route: Dictionary) -> PackedByteArray:
	return Archive.encode({"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),
		"office.json":JSON.stringify({"journey":route}),
		"gameplay.json":JSON.stringify({"schedule":{"work_start":9,"exercise_minutes":12,"lunch_minutes":10}})})

func _custom() -> void:
	for invalid in [{"lunch":"home"},{"to_work":0},{"to_gym":9.5},{"to_home":121},{"cafe":{"name":""}},
			{"departure_line":""},{"departure_line":"one\ntwo"},{"departure_line":"x".repeat(57)},
			{"transport":"plane"},{"car":{"color":"blue"}},{"car":{"name":""}},
			{"car":{"objects":[{"model":"models/missing.json","position":[0,0,0]}]}},
			{"coffee":{"design":["one"]}},{"gym":{"objects":[{"model":"models/missing.json","position":[0,0,0]}]}}]:
		_check(not Pack.parse(_zip(invalid)).error.is_empty(),"Reject malformed journey")
	var pack := Pack.new()
	_check(pack.preview(_zip({"lunch":"terrace","to_work":40,"to_gym":15,"to_home":30,
			"transport":"car","departure_line":"Time to hit the road!",
			"car":{"color":"#A1A1A1","name":"Roadster","objects":[{"model":"models/lantern.json","position":[0,1,0]}]},
			"gym":{"name":"East Gym","objects":[{"model":"models/lantern.json","position":[2,2,-2]}]}}))=="","Apply custom office route")
	pack.accept()
	var data := Pack.parse(pack.editable())
	_check(not data.error and data.sections.office.journey.gym.name=="East Gym" and data.sections.models.has("models/lantern.json"),"Keep custom room props on export")
	var ride: Dictionary = data.sections.office.journey
	_check(ride.car.objects.size()==1 and ride.car.color=="#A1A1A1" and ride.departure_line=="Time to hit the road!","Keep car and dialogue on ZIP export")
	var sim := Company.new()
	sim.setup("Sam","Studio")
	sim.setup_work("office")
	_check(sim.journey().end==80,"Leave at 08:20 to arrive at 09:00")
	sim.clock.elapsed = 81.
	_check(sim.journey().scene=="car" and sim.journey().hint.contains("Roadster"),"Default car chosen by ZIP")
	for check in [[300.,"to_cafe",302.5],[305.,"terrace",307.5],[600.,"to_gym",602.],[602.,"workout",608.],[609.,"homebound",612.]]:
		sim.clock.elapsed = check[0]
		var leg := sim.journey()
		_check(leg.key==check[1] and is_equal_approx(leg.end,check[2]),"Scale short breaks "+check[1])
	Company.Config.reset()
