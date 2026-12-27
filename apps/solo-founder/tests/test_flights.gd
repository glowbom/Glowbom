extends SceneTree
## Drive both travel controls and both legs of the retreat. Skipping only
## dismisses the animation. All simulation changes commit before takeoff.
const Fixture := preload("res://tests/test_company.gd")
const Company := preload("res://company.gd")
var game
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",why)

func _press(actions: String) -> void:
	for id in actions.split(" "):
		game._command(id)

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game.store.file_path = "user://flight-test-%d.json"%randi()
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	_press("new policy start_policy_office start skip skip_time skip_time")
	var sim: Company = game.sim
	sim.cash = 18000
	sim.drafts = Fixture.DESIGNS[0].duplicate(true)
	_check(sim.launch(sim.Design.evaluate(sim.drafts,1,sim.track).score) and sim.finish_task() and sim.decide(1),"Launch")
	sim.clock.elapsed = 100.
	_press("people people_tab_hire people_do_hire_0 people_tab_hire people_do_hire_2 people_tab_space people_logo")
	var mark := [[0,20,12,46,23],[2,33,44]]
	game._logo_editor.accepted.emit(mark)
	_press("people_do_hq")
	_check(game.saved and game.workplace.room._room.logo!=null and game.workplace.room._room.brand==sim.name,"Your logo on your floor")
	_press("people_logo")
	game._shortcut(KEY_ESCAPE)
	_check(sim.logo==mark and not game._logo_editor and game.ui.visible,"Cancel preserves drawing")
	_press("people_do_policy_remote")
	_check(game._people_tab=="leave_policy_remote" and sim.offices.headquarters()=="sf","Confirm before releasing HQ")
	_press("back people_tab_world people_city_drama people_do_open_drama")
	_check(not game._flight and sim.offices.city=="sf","No flight on signing a lease")
	_press("people_recruit_drama")
	var saved := sim.to_dict()
	var trip = game._flight
	_check(trip and trip.route.origin.short=="San Francisco" and trip.route.arrival.short=="Drama","Visit and hire flies to city")
	game._background = false
	game._process(1.)
	_press("people_do_hire_0")
	_check(trip.route.progress>0 and sim.to_dict()==saved and not game.ui.visible,"Keep inputs and clock still")
	_check(game.store.read_saves()[0].company==saved,"Save the destination and artwork before the flight ends")
	trip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for extent in [Vector2(375,580),Vector2(390,844),Vector2(800,474),Vector2(1440,900)]:
		trip.size = extent
		trip.seek(.45)
		var area := Rect2(Vector2.ZERO,extent)
		_check(area.encloses(trip._skip.get_rect()) and area.encloses(trip.route.get_rect()),"Fit map and skip button")
	trip._skip.pressed.emit()
	_check(not game._flight and game.ui.visible and game._people_tab=="hire" and sim.to_dict()==saved,"Land in Hire")
	_press("people_do_hire_1 people_tab_hire people_do_hire_2 people_tab_events people_event_hawaii people_do_event_hawaii_care")
	_check(game._flight and game._flight.route.arrival.short=="Hawaii" and sim.offices.city=="drama","Fly out without relocating")
	var balance := sim.cash
	var minute := sim.clock.elapsed
	game._process(2.)
	game._shortcut(KEY_SPACE)
	_check(not game._flight and game.workplace.destination and sim.clock.elapsed==minute,"Full retreat still available")
	game._shortcut(KEY_T)
	_check(game._flight and game._flight.route.origin.short=="Hawaii" and game._flight.route.arrival.short=="Drama","Fly back to same city")
	_check(sim.cash==balance and sim.gatherings.care==10 and not sim.task,"Settle once on departure")
	game._process(5.)
	_check(not game._flight and game.ui.visible and sim.clock.elapsed==minute+240.,"Automatic arrival preserves time")
	_press("locations place_drama move")
	_check(not game._flight,"Same city needs no flight")
	_press("locations place_brazil move")
	_check(game._flight and game._flight.route.arrival.short=="Balneário","Location picker uses same flight")
	game._shortcut(KEY_ESCAPE)
	game.motion = false
	_press("locations place_sf move")
	_check(not game._flight and sim.offices.city=="sf" and game.workplace.room._room.venue=="hq","Reduced motion travels instantly")
	_press("pause home continue slot0")
	_check(sim.logo==mark and sim.offices.headquarters()=="sf" and sim.cash==balance,"Reload with one charge and the HQ intact")
	_press("people people_tab_space people_do_policy_remote people_do_policy_remote")
	_check(not sim.offices.headquarters() and sim.logo==mark,"Keep logo on leaving HQ")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.queue_free()
	await process_frame
	if not failures:
		print("Passed sign and lease controls, saved visits, responsive flight path, retreat round trip, skip and reduced motion.")
	quit(int(failures>0))
