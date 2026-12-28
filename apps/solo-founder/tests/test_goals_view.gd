extends SceneTree
## Headless layout checks independent of the studio scene and save files.
const Controls := preload("res://controls.gd")
const Company := preload("res://company.gd")
const Goals := preload("res://founder_goals.gd")
const View := preload("res://goals_view.gd")
var failures := 0
var last := ""

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",note)

func _inspect(sim: Company, viewport: Vector2) -> void:
	var ui := Controls.new()
	ui.size = viewport
	root.add_child(ui)
	ui.command.connect(func(id: String): last = id)
	var before := sim.to_dict().duplicate(true)
	View.menu(ui,sim)
	for i in 5:
		await process_frame
	var data := Goals.info(sim,sim.journal.path)
	var labels := ui.find_children("*","Label",true,false).map(func(label): return label.text)
	for goal in data.goals:
		_check(goal.title in labels and goal.detail in labels,"Title and instructions for "+goal.id)
		_check(labels.any(func(text): return goal.reward in text),"Visible reward for "+goal.id)
	var scroll: ScrollContainer = ui.find_children("*","ScrollContainer",true,false)[0]
	var rect := scroll.get_global_rect()
	var regions := []
	var expected := ["goal_path_free","goal_path_solo","goal_path_agents","goal_path_people"]
	for i in data.goals.size():
		expected.append("goal_step_%d"%i)
	if sim.journal.active(sim):
		expected.append("opportunity")
		_check("Story · "+sim.journal.active(sim).title in labels,"Live story title")
	for id in expected:
		var b: Button = ui.find_child(id,true,false)
		_check(b!=null,"Button for "+id)
		if not b: continue
		var box := b.get_global_rect()
		_check(box.position.x>=rect.position.x and box.end.x<=rect.end.x and box.size.y>=44.,"Fits "+id)
		if id=="goal_step_0":
			_check(rect.encloses(box),"Primary action is above the fold")
		for region in regions:
			_check(not box.intersects(region),"No overlap with "+id)
		regions.append(box)
		if id.begins_with("goal_path_"):
			_check(b.disabled==(id=="goal_path_solo" and sim.offices.headcount()>0),"Available path "+id)
			var active: bool = id=="goal_path_"+(data.path if data.path else "free")
			_check(("Selected. " in b.accessibility_name)==active,"Selected "+id)
			var title: Label = b.find_children("*","Label",true,false)[0]
			var pixels := title.get_theme_font_size("font_size")
			var width := title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
			_check(width<=title.size.x,"Readable "+id)
		if not b.disabled:
			b.pressed.emit()
			_check(last==id,"Dispatch "+id)
	_check(sim.to_dict()==before,"Rendering and command links only")
	ui.free()

func _run() -> void:
	var sim := Company.new()
	sim.setup("Rae","Signal","sketch")
	for size in [Vector2(1440,900),Vector2(390,844),Vector2(375,580),Vector2(320,568),Vector2(800,474)]:
		for path in Goals.PATHS:
			sim.journal.path = path
			await _inspect(sim,size)
	sim.journal.path = "solo"
	_check(sim.work_action("hire_0"),"Hire a teammate")
	await _inspect(sim,Vector2(375,667))
	sim.product = 1
	sim.milestones = 1
	sim.customers = 2
	for i in 2:
		sim.journal.advance(sim)
	_check(not sim.journal.active(sim).is_empty(),"Test a live story")
	await _inspect(sim,Vector2(375,667))
	if not failures:
		print("Founder goals panel layout and links passed")
	quit(1 if failures else 0)
