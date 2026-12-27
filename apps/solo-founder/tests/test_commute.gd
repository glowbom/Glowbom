extends SceneTree
## A complete round trip using a disposable save and the player's controls.
const Game := preload("res://main.tscn")
const Company := preload("res://company.gd")
var failures := 0
var game

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",note)

func _press(id: String) -> void:
	var button := game.ui.find_child(id,true,false) as Button
	_check(button!=null and not button.disabled,"Available choice "+id)
	if button and not button.disabled:
		button.pressed.emit()

func _run() -> void:
	game = Game.instantiate()
	game.store.file_path = "user://commute-%d.json"%randi()
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	var sim: Company = game.sim
	var stage = game.workplace
	game._shortcut(KEY_N)
	game._shortcut(KEY_P)
	_press("start_transport_car")
	_press("start_policy_office")
	game._shortcut(KEY_ENTER)
	game._shortcut(KEY_ESCAPE)
	_check(sim.journey().key=="wake" and game.studio._activity=="depart","Leave from the bedroom")
	var caption := game.ui.get_node("Departure") as Panel
	_check(caption and caption.get_child(1).text.contains(Company.Config.section("office").journey.departure_line),"Founder speaks")
	_check(sim.workforce.transport()=="car" and caption.get_child(0).text.contains("Drive"),"Set car during setup")
	game._shortcut(KEY_P)
	game._shortcut(KEY_3)
	_press("people_do_transport_tram")
	_check(sim.workforce.transport()=="tram","Change today's vehicle before leaving")
	_press("people_do_transport_car")
	game._shortcut(KEY_ESCAPE)
	sim.clock.elapsed = 29.9
	game._process(.1)
	_check(sim.journey().scene=="car" and not stage.view().is_pov() and not game.ui.has_node("Departure"),"Start drive in third person")
	game._shortcut(KEY_C)
	_check(stage.view().is_pov() and sim.workforce.first_person(),"Explicitly choose driver view")
	for id in ["pause","home","continue","slot0"]:
		game._command(id)
	_check(sim.journey().scene=="car" and stage.view().is_pov(),"Resume in the selected camera")
	game._shortcut(KEY_T)
	game._shortcut(KEY_P)
	game._shortcut(KEY_3)
	_press("people_do_transport_tram")
	_check(sim.work_info().transport=="tram" and sim.workforce.transport()=="car","Queue a change for the next office day")
	game._shortcut(KEY_ESCAPE)
	sim.clock.elapsed = 599.99
	sim.clock.fast = true
	game._process(.25)
	_check(sim.journey().scene=="car" and sim.clock.elapsed==600. and stage.view().is_pov(),"Keep the car and camera until the gym")
	game._command("reset")
	_check(not sim.workforce.first_person() and not stage.view().is_pov(),"Reset restores third person")
	game._shortcut(KEY_T)
	game._shortcut(KEY_T)
	_check(sim.journey().key=="homebound" and sim.journey().scene=="car" and not stage.view().is_pov(),"Return with the same car")
	for id in ["pause","home","continue","slot0"]:
		game._command(id)
	_check(sim.work_info().transport=="tram" and sim.workforce.transport()=="car","Restore tomorrow's choice separately")
	game._shortcut(KEY_T)
	_check(game.studio.visible and game.studio._activity=="homecoming","Reenter through the front door")
	for key in [KEY_T,KEY_S,KEY_T,KEY_T]:
		game._shortcut(key)
	_check(sim.week==2 and sim.journey().scene=="transit" and not stage.view().is_pov(),"Ride tomorrow's tram in third person")
	var old := sim.to_dict()
	for key in ["transport","next_transport","travel_pov"]:
		old.workplace.erase(key)
	_check(sim.restore(old) and not sim.workforce.first_person() and sim.workforce.transport()=="tram","Old saves default to third person on public transit")
	for key in ["transport","next_transport","travel_pov"]:
		old.workplace[key] = "unknown"
		_check(not sim.restore(old),"Reject malformed saved "+key)
		old.workplace.erase(key)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.free()
	if not failures:
		print("Passed front-door departure, car, tram, explicit cameras, queued changes and save migration.")
	quit(int(failures>0))
