extends SceneTree
## A camera change, a meal or a walk can never complete a task or charge rent.
const Stage := preload("res://workplace_stage.gd")
const Company := preload("res://company.gd")
const Locations := preload("res://locations.gd")
const View := preload("res://walk_view.gd")
const Game := preload("res://main.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failures += 1

func _run() -> void:
	var sim := Company.new()
	sim.setup("Alex","Studio")
	sim.setup_work("hybrid")
	sim.cash = 12000
	sim.clock.elapsed = 60.
	var stage := Stage.new()
	root.add_child(stage)
	for n in 5:
		if n:
			_check(sim.work_action("hire_%d"%(n-1)),"Hire colleague")
		stage.present(sim,"",Rect2(),false,false)
		var outing := stage.start_walk(1)
		for id in ["lunch","team","desk"]:
			_check(outing.map.can_stand(outing.stops[id]),"Walkable "+id+" with %d humans"%n)
		outing.go("lunch")
		for i in 95:
			outing.step(.1,Vector3.ZERO)
			if outing.action=="lunch":
				break
		_check(outing.action=="lunch","Reach table from occupied station")
		outing.go("desk")
		for i in 140:
			outing.step(.1,Vector3.ZERO)
			if outing.finished:
				break
		_check(outing.finished,"Return to desk after lunch")
	_check(sim.work_action("private_0"),"Switch to a suite")
	Locations.select("drama")
	sim.clock.elapsed = 320.
	var money := sim.cash
	stage.present(sim,"",Rect2(),false,false)
	_check(stage.visible and stage.room._mode=="lunch" and stage.room._room.venue=="private","Lunch stays at work")
	_check(stage.room._room._fork!=null and stage.room._room.drinks.size()==4,"Regional meal and staff drinks")
	for person in stage.room._team:
		_check(person.meeting_head().z>3.,"All staff seated in the lunch area")
	var visit := stage.start_walk(1)
	stage.present(sim,"",Rect2(),false,false,visit)
	_check(visit.action=="lunch" and stage.room._mode=="walk","Start walking at the table")
	visit.go("team")
	for i in 130:
		visit.step(.1,Vector3.ZERO)
		stage.room.set_hour(sim.clock.hour)
		if visit.finished:
			break
	_check(visit.finished and visit.after=="people","Visit the team")
	sim.clock.elapsed=380.
	stage.present(sim,"",Rect2(),false,false)
	_check(stage.room._mode=="work","Staff return to work at 13:20")
	visit = stage.start_walk(1)
	stage.present(sim,"",Rect2(),false,false,visit)
	for i in 10:
		visit.step(.1,Vector3.ZERO)
	stage.room.set_hour(sim.clock.hour)
	var target := Vector3(-1.75,0,2.62)
	stage.tap(stage.room.camera.unproject_position(target))
	_check(not visit.path.is_empty(),"Point at the office floor")
	visit.toggle_wander()
	for i in 100:
		visit.step(.1,Vector3.ZERO)
	_check(visit.wandering,"Office wander continues between stops")
	visit.step(.1,stage.direction(Vector2.RIGHT))
	_check(not visit.wandering and sim.cash==money and sim.week==1,"Manual control preserves finances")
	sim.clock.elapsed = 600.
	stage.present(sim,"",Rect2(),false,false)
	_check(stage.destination!=null and sim.journey().key=="to_gym","Leave the office for the gym")
	sim.week = 2
	sim.clock.elapsed = 300.
	stage.present(sim,"",Rect2(),false,false)
	_check(not stage.visible,"Lunch stays home on a remote day")
	var menu := View.new()
	root.add_child(menu)
	menu.size = Vector2(390,844)
	menu.open("Alex",true)
	_check(menu.find_child("go_lunch",true,false)!=null and menu.find_child("go_team",true,false)!=null
		and not menu.find_child("go_bed",true,false),"Office destinations on phone")
	menu.free()
	stage.free()
	Locations.select("")
	_journey()
	_mentors()
	if not failures:
		print("Passed office lunch, 0–4 hires, walking, schedule transitions and three mentor calls.")
	quit(int(failures>0))

func _journey() -> void:
	var game := Game.instantiate()
	var file := "user://office-journey-%d.json"%randi()
	game.store.file_path = file
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	for id in ["new","policy","start_policy_office","start","skip","walk"]:
		game._command(id)
	var sim: Company = game.sim
	var stage: Stage = game.workplace
	_check(not stage.visible and game.studio.outing!=null,"Begin walking at home")
	sim.clock.elapsed = 59.
	game._process(.1)
	_check(stage.visible and not game.studio.outing,"Walk ends at the office at 08:00")
	sim.clock.elapsed = 319.
	game.redraw()
	game._shortcut(KEY_R)
	_check(stage.visible and stage.room._mode=="walk" and game.studio.outing.action=="lunch",
		"Enter Walk in place during scheduled office lunch")
	game._command("go_team")
	for i in 120:
		game._process(.05)
		if not game.studio.outing:
			break
	_check(game.panel=="people" and stage.visible,"Walking to Team opens the office people panel")
	game._command("back")
	sim.clock.elapsed = 420.
	game.redraw()
	for id in ["work","commit","walk"]:
		game._command(id)
	_check(game.studio.outing!=null and sim.task_end()==600.,"Start a walk on a task due at 17:00")
	var before := sim.cash
	sim.clock.elapsed = 599.
	game._process(.1)
	_check(stage.destination!=null and not game.studio.outing and not sim.task and sim.cash>before,
		"Paid task and walk finish together at 17:00 without leaving the founder at the office")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

func _mentors() -> void:
	var sim := Company.new()
	sim.setup("Alex","Studio")
	sim.setup_work("office")
	_check(sim.assign(0,"contract") and sim.program_action("apply_3") and sim.rest()
			and sim.program_action("accept"),"Join a mentor program")
	var stage := Stage.new()
	root.add_child(stage)
	for i in 3:
		sim.clock.elapsed = [0.,180.,840.][i]
		_check(sim.program_action("mentor_%d"%i),"Select office hours")
		stage.present(sim,"",Rect2(),false,false)
		var room := stage.room
		_check(stage.visible and room._mode=="call" and room._team.size()==1
			and room._team[0].name=="Mentor%d"%i,"Show only the visiting mentor")
		_check(room._room.venue==("shared" if i==1 else "home"),"Use the current office during business hours")
		if i==0:
			sim.clock.elapsed = 33.
			stage.present(sim,"",Rect2(),false,false)
			_check(stage.destination and sim.journey().key=="commute" and sim.task.id=="mentor","Continue the call on the tram")
		_check(sim.work_info().staff.is_empty() and sim.finish_task(),"Mentors never occupy staff seats")
		if i<2:
			_check(sim.rest(),"Progress to the next office hours day")
	stage.free()
