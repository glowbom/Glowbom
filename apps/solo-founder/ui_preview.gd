extends "res://controls.gd"
## Isolated company and disconnected commands let players inspect a candidate,
## including its hit targets, without modifying a save or running a job.
const UI := preload("res://ui.gd")
const Layout := preload("res://ui_layout.gd")
const Company := preload("res://company.gd")
const PAGES := ["studio","title","pause","investors","bedtime","career","new","walk","policy","people","programs"]
var sample: UI
var _result: Label

func open(index: int, phone := false) -> void:
	original_ui = true
	var page: String = PAGES[index]
	var sim := Company.new()
	var profile := UiSkin.Config.section("profile")
	sim.setup(profile.founder,profile.company if profile.company else "First Light",profile.startup)
	var policy: String = UiSkin.Config.section("workplace").default_policy
	sim.setup_work(policy)
	sim.clock.elapsed = 220.
	sample = UI.new()
	sample.size = Vector2(390,844) if phone else size
	sample.portrait = sample.size.aspect()<.98
	var ratio := minf((size.y-60.)/sample.size.y,size.x/sample.size.x)
	sample.scale = Vector2.ONE*ratio
	sample.position.x = (size.x-sample.size.x*ratio)*.5
	if phone:
		var edge := sample.position.x
		block(self,Rect2(0,0,edge,size.y),INK)
		block(self,Rect2(size.x-edge,0,edge,size.y),INK)
	add_child(sample)
	sample.command.connect(_inspect)
	match page:
		"studio": sample.office(sim,true)
		"title": sample.title(true,true)
		"pause": sample.pause_menu(sim,true)
		"investors": sample.investors(sim)
		"programs":
			var programs := preload("res://program_view.gd").new()
			programs.size = sample.size
			sample.add_child(programs)
			programs.command.connect(_inspect)
			programs.open(sim)
		"bedtime":
			sim.clock.elapsed = sim.clock.BEDTIME
			sample.bedtime(sim)
		"career":
			var career := preload("res://career_view.gd").new()
			career.size = sample.size
			sample.add_child(career)
			career.command.connect(_inspect)
			career.open(sim,"company")
		"new":
			var opening := preload("res://opening.gd").new()
			opening.size = sample.size
			sample.add_child(opening)
			opening.command.connect(_inspect)
			opening.choose([sim.founder,sim.name],sim.track,sim.ideas,false,false,false,policy)
		"policy": sample.work_policy(policy)
		"people":
			var people := preload("res://workplace_view.gd").new()
			people.size = sample.size
			sample.add_child(people)
			people.command.connect(_inspect)
			people.open(sim,"space")
		"walk":
			var walk := preload("res://walk_view.gd").new()
			walk.size = sample.size
			sample.add_child(walk)
			walk.command.connect(_inspect)
			walk.open(sim.founder)
	Layout.apply(sample,page,sim)
	var footer := block(self,Rect2(0,size.y-60,size.x,60),INK)
	var x := minf(24.,size.x*.025)
	button(footer,"ui_previous",Rect2(x,7,46,46),"","back")
	button(footer,"ui_next",Rect2(x+51,7,46,46),"","next")
	var span := size.x-2.*x-169.
	if size.x>=750 or phone:
		span -= 93.
		button(footer,"ui_phone",Rect2(size.x-x-150,7,84,46),"Actual" if phone else "Phone","",false,true)
	label(footer,"PREVIEW    %d / %d"%[index+1,PAGES.size()],Rect2(x+110,4,span,23),13,AMBER)
	_result = label(footer,page.capitalize()+("    ·    Tap a control to inspect its action" if span>400 else ""),Rect2(x+110,24,span,30),17)
	button(footer,"back",Rect2(size.x-x-59,7,59,46),"Done","",true,true)

func _inspect(id: String) -> void:
	_result.text = "Action   /   "+id
