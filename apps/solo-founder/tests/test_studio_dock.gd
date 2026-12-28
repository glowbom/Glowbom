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
		_check(ui.has_node("followers"),"Follower count on the desk")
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
		_check(buttons==["project","tasks","crew"],"Only three actions at the desk")
	ui.free()

func _followers() -> void:
	var sim: Company = game.sim
	var n: int = sim.publicity.info(sim.career.day).total_followers
	var header := game.ui.get_node("followers") as Button
	_check(header.get_child(2).text==game.ui.number(n),"Correct visible follower total")
	_route("followers","career")
	_check(game._career_tab=="public","Opens Audience")
	var post := game.ui.find_child("compose_post",true,false) as Button
	_check(post.disabled==(not sim.appearances.reason(sim,"post").is_empty() and not sim.appearances.reason(sim,"post","company").is_empty()),"Posting respects daily limits and tasks")
	_route("back","")

func _choices() -> void:
	var sim: Company = game.sim
	_followers()
	var before := sim.to_dict()
	_route("tasks","tasks")
	for id in ["scale","pitch"]:
		var b := game.ui.find_child(id,true,false) as Button
		_check(b.disabled and "launch" in b.tooltip_text,"Explain the launch requirement")
	_route("work back","tasks")
	_route("audience back","tasks")
	_route("compose_post","tasks")
	game._shortcut(KEY_ESCAPE)
	_check(not game._campaign and sim.to_dict()==before,"Browsing and canceling a post leave the day untouched")
	_route("build","build")
	game._command("back")
	_check(game.panel=="tasks","Sketch cancels to task list")
	_route("compose_post","tasks")
	game._campaign.choose("channel_work")
	game._campaign.choose("angle_proof")
	game._campaign.choose("submit")
	game._campaign.choose("submit")
	_check(not game.ui.find_child("compose_post",true,false).disabled and sim.publicity.info(sim.career.day).followers>0,"Company can still post today")
	_route("compose_post","tasks")
	_check(game._campaign.account=="company","Default to the account with a daily post left")
	game._campaign.choose("submit")
	game._shortcut(KEY_ESCAPE)
	_check(game.ui.find_child("compose_post",true,false).disabled and sim.publicity.info(sim.career.day).company_followers>0,"One post per account today")
	_route("back","")
	_followers()
	game._shortcut(KEY_D)
	game._shortcut(KEY_4)
	_check(game.action=="work" and not sim.task and sim.cash==2000,"Freelance quote uses the real command")
	_route("back back","")

func _released() -> void:
	var sim: Company = game.sim
	sim.drafts = preload("res://tests/test_company.gd").DESIGNS[0].duplicate(true)
	var score := Company.Design.evaluate(sim.drafts,1,sim.track)
	_check(sim.launch(score.score) and sim.finish_task() and sim.decide(0),"Launch to unlock growth")
	game.redraw()
	_route("tasks","tasks")
	_check(game.ui.find_child("pitch",true,false).disabled,"Explain full capacity")
	_route("compose_launch","tasks")
	_check(game._campaign.kind=="launch","Pick launch channels directly")
	game._shortcut(KEY_ESCAPE)
	_route("scale commit","")
	_check(sim.task.id=="scale" and game.ui.has_node("followers"),"Expansion starts after confirmation")
	_followers()
	game._shortcut(KEY_D)
	_check(game.panel=="","Cannot start overlapping work")
	_route("skip_time tasks pitch back","tasks")
	_route("back","")
	sim.clock.elapsed = sim.clock.BEDTIME-10.
	game.redraw()
	_route("tasks","tasks")
	_check(game.ui.find_child("work",true,false).disabled and not game.ui.find_child("build",true,false).disabled,"Can sketch after last paid job")
	_route("skip_time","bedtime")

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
	_choices()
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
	_released()
	DirAccess.remove_absolute(game.store.file_path)
	if not failures:
		print("Passed task choice, desk followers, network shortcuts, project gates, progress and navigation.")
	quit(1 if failures else 0)
