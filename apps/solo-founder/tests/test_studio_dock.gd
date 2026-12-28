extends SceneTree
## Exercise the desk through its visible controls, not the keyboard shortcuts.
const Company := preload("res://company.gd")
const Dock := preload("res://studio_dock.gd")
var game
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, note: String) -> void:
	if not ok:
		printerr("FAIL ",note)
		failures += 1

func _tap(id: String) -> void:
	var b := game.ui.find_child(id,true,false) as Button
	_check(b!=null and not b.disabled,"Button available "+id+" on "+game.panel)
	if b:
		b.pressed.emit()

func _route(path: String, destination: String) -> void:
	for id in path.split(" "):
		_tap(id)
	_check(game.panel==destination,path+" landed on "+game.panel+" instead of "+destination)

func _recommendations() -> void:
	var sim := Company.new()
	sim.setup("F","Balance","model")
	sim.product = 1
	sim.milestones = 1
	sim.customers = 2
	_check(Dock.recommend(sim,sim.offers()).id=="pitch","Fill open GPU slots")
	sim.customers = sim.capacity
	_check(Dock.recommend(sim,sim.offers()).id=="scale","Reserve more compute")
	sim.cash = 50
	_check(Dock.recommend(sim,sim.offers()).id=="work","Earn enough for compute")
	sim.cash = 10000
	sim.capacity = 20
	sim.customers = 20
	_check(Dock.recommend(sim,sim.offers()).id=="build","New version to reach more customers")
	for track in ["sketch","replay"]:
		sim = Company.new()
		sim.setup("F","Balance",track)
		sim.product = 1
		sim.milestones = 1
		sim.customers = sim.capacity
		var step := Dock.recommend(sim,sim.offers())
		_check(step.id=="pitch" and step.net<0,"Can still grow on demand "+track)

func _geometry() -> void:
	var ui := preload("res://ui.gd").new()
	for view in [Vector2(375,580),Vector2(390,844),Vector2(800,474),Vector2(1440,900)]:
		ui.clear_view()
		ui.size = view
		ui.office(game.sim,true)
		var occupied: Array[Rect2] = []
		var buttons := []
		for b in ui.find_children("*","Button",true,false):
			var rect: Rect2 = b.get_global_rect()
			_check(Rect2(ui.global_position,view).encloses(rect),str(view)+" offscreen "+b.name)
			_check(rect.size.x>=44 and rect.size.y>=44,"Touch target "+b.name)
			for other in occupied:
				_check(not rect.intersects(other),"Overlapping desk controls "+b.name)
			occupied.append(rect)
			if b.get_meta("ui_group","")=="bar":
				buttons.append(str(b.name))
		_check(buttons==["project","build","crew"],"Only three actions at the desk")
	ui.free()

func _run() -> void:
	_recommendations()
	game = preload("res://main.tscn").instantiate()
	game.store.file_path = "user://dock-%d.json"%randi()
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	for id in ["new","start","skip","skip_time"]:
		game._command(id)
	_geometry()
	_route("crew agents back","crew")
	_route("workspace back","crew")
	_route("back company funding_menu investors back","funding_menu")
	_route("back","company")
	_route("back project metrics back","project")
	_route("back pause view_tools zoom_out back","")
	_route("company work back","company")
	_check(not game.sim.task and game.sim.cash==2000,"Backing out of a quote is free")
	_route("work commit","")
	_check(game.ui.has_node("TaskProgress") and not game.ui.has_node("project"),"Progress replaces shortcuts")
	_route("skip_time","")
	_check(not game.sim.task and game.sim.cash>2000 and game.ui.has_node("project"),"Task pays and desk returns")
	DirAccess.remove_absolute(game.store.file_path)
	if not failures:
		print("Passed focused navigation, touch targets, task progress and recommendations.")
	quit(1 if failures else 0)
