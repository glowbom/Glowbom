extends SceneTree
## Drive the map with the actual controls. Only this temporary save is used.
const Game := preload("res://main.tscn")
const Company := preload("res://company.gd")
const World := preload("res://world_view.gd")
const Fixture := preload("res://tests/test_company.gd")
var failures := 0
var game

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _click(id: String) -> void:
	var button := game.ui.find_child(id,true,false) as Button
	_check(button!=null and not button.disabled,"Enabled control "+id)
	if button and not button.disabled:
		button.pressed.emit()

func _reload() -> void:
	for id in ["pause","home","continue","slot0"]:
		game._command(id)

func _check_grid(view: World, sim: Company, extent: Vector2) -> void:
	var map := view.find_child("OfficeMap",true,false)
	var bounds := view.card.get_global_rect()
	var seen := []
	var cities := sim.offices.overview(sim)
	_check(cities.size()==9,"Nine regions in the default pack")
	for city in cities:
		var control := view.find_child("people_city_"+city.id,true,false) as Button
		_check(control!=null and not control.disabled,"Always able to inspect "+city.id)
		if not control:
			continue
		var tile := control.get_global_rect()
		_check(bounds.encloses(tile) and not tile.intersects(map.get_global_rect()),"Grid below chart for "+city.id)
		for prior in seen:
			_check(not prior.intersects(tile),"Distinct city touch targets")
		seen.append(tile)
		for line: Label in control.find_children("*","Label",true,false):
			var width := line.get_theme_font("font").get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,line.get_theme_font_size("font_size")).x
			_check(width<=line.size.x,"Readable "+line.text+" on "+str(extent))
		_check(map._hit(map._pins[city.id])==city.id,"Exact pin selects "+city.id)
		map.configure(cities,city.id)
		_check(map._tags.has(city.id),"Focused city has a label")
		var tags := []
		for id in map._tags:
			var rect: Rect2 = map._tags[id].bounds
			_check(map._hit(rect.get_center())==id,"Chart label targets "+id)
			for other in tags:
				_check(not rect.intersects(other),"City labels never overlap")
			tags.append(rect)
	if extent.x>=1120:
		_check(map._tags.size()==cities.size(),"Desktop atlas labels all cities")

func _run() -> void:
	game = Game.instantiate()
	game.store.file_path = "user://world-%d.json"%randi()
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	for id in ["new","policy","start_policy_office","start","skip","skip_time","skip_time"]:
		game._command(id)
	var sim: Company = game.sim
	sim.cash = 18000
	for id in ["crew","people","people_tab_hire","people_do_hire_0","people_tab_world","people_city_drama","people_do_open_drama"]:
		_click(id)
	_check(sim.offices.city=="sf" and not game.workplace.visible,"Opening leaves founder at home base")
	_click("people_recruit_drama")
	_check(game.Locations.current()=="drama" and game.workplace.visible and not sim.work_info().staff,"Visit Greece to hire")
	_click("people_do_hire_1")
	game._shortcut(KEY_4)
	_click("people_city_brazil")
	_click("people_do_open_brazil")
	_click("people_recruit_brazil")
	_click("people_do_hire_0")
	_click("people_tab_hire")
	_click("people_do_hire_2")
	_click("people_tab_world")
	var map = game.ui.find_child("OfficeMap",true,false)
	map.selected.emit("sf")
	_click("people_visit_sf")
	_check(game.Locations.current()=="sf" and game.panel=="" and game.workplace.room._team.size()==1,"Return to original floor")
	_click("crew")
	_click("people")
	_click("people_tab_world")
	_click("people_city_london")
	_check(game.ui.find_child("people_do_open_london",true,false)==null,"No fourth lease in a full network")
	_check(game.ui.find_child("people_visit_london",true,false)!=null,"Keep travel possible when full")
	_click("people_tab_events")
	_click("people_event_allhands")
	_click("people_do_event_allhands_launch")
	_check(game.ui.call_view and game.ui.call_view._speakers.size()==3 and game.workplace.visible,"One speaker per city with office in background")
	game._shortcut(KEY_L)
	_check(game.panel=="" and sim.task.id=="gathering","Prevent location switch during call")
	game._shortcut(KEY_H)
	_check(game.ui.call_view and not game.ui.day_hud,"Hide controls without hiding video")
	game._shortcut(KEY_H)
	sim.clock.elapsed=88.
	_reload()
	_check(sim.clock.elapsed==88. and game.ui.call_view._turn==1,"Resume with the second speaker")
	game._shortcut(KEY_T)
	_check(sim.points==2 and not game.ui.call_view,"Return from call")
	sim.drafts = Fixture.DESIGNS[0].duplicate(true)
	_check(sim.launch(sim.Design.evaluate(sim.drafts,1,sim.track).score) and sim.finish_task() and sim.decide(1),"Ship and respond")
	for kind in ["bar","hawaii"]:
		_check(sim.rest(),"Settle before next celebration")
		sim.clock.elapsed = 200.
		game.redraw()
		_click("crew")
		_click("people")
		_click("people_tab_events")
		_click("people_event_"+kind)
		var before := sim.cash
		_click("people_do_event_"+kind+"_care")
		var paid := sim.cash
		_check(paid<before and game.workplace.destination and game.workplace.destination._team.size()==4,"See mixed-office team at "+kind)
		_reload()
		_check(sim.cash==paid and sim.task.event.kind==kind and game.workplace.destination!=null,"Resume at the right venue")
		game._shortcut(KEY_T)
		_check(not sim.task and sim.cash==paid and sim.gatherings.remaining>0,"Only one payment and an active benefit")
	for extent in [Vector2(375,580),Vector2(390,844),Vector2(800,474),Vector2(1120,720),Vector2(1440,900)]:
		for tab in ["world","events","event_bar"]:
			var view := World.new()
			root.add_child(view)
			view.size = extent
			view.open(sim,"brazil",tab)
			await process_frame
			await process_frame
			_check(Rect2(Vector2.ZERO,extent).encloses(view.card.get_rect()),"Keep entire card visible")
			for b: Button in view.find_children("*","Button",true,false):
				var r := b.get_global_rect()
				_check(r.position.x>=0 and r.end.x<=extent.x and r.size.y>=44,"Fit "+str(extent)+" "+b.name)
			if tab=="world":
				_check_grid(view,sim,extent)
			view.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.free()
	if not failures:
		print("Passed map controls, local visits, event bookings, call and venue reloads, responsive layouts.")
	quit(int(failures>0))
