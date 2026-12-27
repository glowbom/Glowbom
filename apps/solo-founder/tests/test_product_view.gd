extends SceneTree
## Exercise the live Metrics panel and its return routes without advancing the day.
var game
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, note: String) -> void:
	if not ok:
		printerr("FAIL ",note)
		failures += 1

func _tap(id: String) -> void:
	var button := game.ui.find_child(id,true,false) as Button
	_check(button!=null and not button.disabled,"Button available "+id)
	if button and not button.disabled:
		button.pressed.emit()

func _run() -> void:
	game = preload("res://main.tscn").instantiate()
	game.store.file_path = "user://product-view-%d.json"%randi()
	game.sound = false
	game.motion = false
	root.add_child(game)
	game.set_process(false)
	for id in ["new","start","skip"]:
		game._command(id)
	var sim = game.sim
	var elapsed: float = sim.clock.elapsed
	game._shortcut(KEY_Y)
	_check(game.panel=="metrics" and game._metric==0,"Y opens Activation at the desk")
	game._shortcut(KEY_4)
	_check(game._metric==3,"4 selects revenue retention")
	_tap("priority_onboarding")
	_check(sim.product_metrics.state(sim.track).priority==1 and game._metric==3,"Set onboarding without losing the selected metric")
	_tap("metric_retention")
	_check(game._metric==2,"Select day 7 return by clicking its tile")
	game._shortcut(KEY_ESCAPE)
	_check(not game.panel,"Escape returns to desk")
	game._command("people")
	game._shortcut(KEY_2)
	_tap("metrics")
	_check(game.panel=="metrics","Open metrics from Hiring")
	_tap("back")
	_check(game.panel=="people" and game.ui.find_child("people_do_hire_0",true,false)!=null,"Return to Hiring")
	game._shortcut(KEY_ESCAPE)
	game._shortcut(KEY_F)
	_tap("metrics")
	_check(game.panel=="metrics","Open metrics from Investors")
	game._shortcut(KEY_Y)
	_check(game.panel=="investors","Y returns to Investors")
	_check(sim.week==1 and sim.clock.elapsed==elapsed and not sim.task,"Reviewing metrics and setting priorities costs no time")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.free()
	if not failures:
		print("Passed product metrics shortcuts, priority controls and return navigation.")
	quit(1 if failures else 0)
