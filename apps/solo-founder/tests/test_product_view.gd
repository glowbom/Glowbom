extends SceneTree
## Exercise the live Metrics panel and its return routes without advancing the day.
const Product := preload("res://product_view.gd")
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

func _panel(company: Product.Company, extent: Vector2, index: int) -> Product:
	var view := Product.new()
	view.size = extent
	root.add_child(view)
	view.open(company,index)
	return view

func _has_text(view: Control, phrase: String) -> bool:
	for line: Label in view.find_children("*","Label",true,false):
		if line.is_visible_in_tree() and line.text.contains(phrase):
			return true
	return false

func _overview() -> void:
	var company := Product.Company.new()
	company.setup("River","Nightshift","inbox")
	var view := _panel(company,Vector2(375,650),0)
	await process_frame
	await process_frame
	_check(view.find_child("metric_activation",true,false).accessibility_name.contains("Pending"),"No made-up pre-launch rate")
	_check(_has_text(view,Product.Company.Startups.card(company.track).first_action),"Explain the current product’s first action")
	_check(not view._details.visible and not _has_text(view,"TRIAL GROUPS"),"Keep the group table out of the default view")
	var toggle := view.find_child("product_details",true,false) as Button
	var previous := company.to_dict()
	toggle.pressed.emit()
	_check(view._details.visible and not view._body.visible and _has_text(view,"TRIAL GROUPS"),"Open optional report inside the panel")
	toggle.pressed.emit()
	_check(not view._details.visible and view._body.visible and company.to_dict()==previous,"Return to overview without changing company state")
	view.free()
	company.product = 2
	company.customers = 10
	company.milestones = 1
	company.capacity = 120
	company.cash = 50000
	company.rating = 80
	for i in 8:
		_check(company.rest(),"Complete a reporting day")
		if company.dilemma():
			company.decide(0)
		if i==0:
			view = _panel(company,Vector2(375,650),1)
			_check(view.find_child("metric_conversion",true,false).accessibility_name.contains("In 3 days"),"Count down to a closed trial")
			_check(view.find_child("metric_retention",true,false).accessibility_name.contains("In 7 days"),"Wait for seven-day return")
			_check(view.find_child("metric_nrr",true,false).accessibility_name.contains("In 7 days"),"Wait for the first renewal")
			view.free()
	for extent in [Vector2(375,580),Vector2(800,474),Vector2(1349,867)]:
		view = _panel(company,extent,2)
		await process_frame
		await process_frame
		var card := view._scroll.get_parent() as Control
		var footer := view.find_child("product_details",true,false) as Button
		_check(not footer.get_rect().intersects(view._scroll.get_rect()) and Rect2(Vector2.ZERO,card.size).encloses(footer.get_rect()),"Always reachable report at "+str(extent))
		for metric in Product.KEYS:
			var tile := view.find_child("metric_"+metric,true,false) as Button
			_check(tile.accessibility_name.contains("%d%%"%company.metrics()[metric]),"Show actual "+metric)
			_check(view._scroll.get_global_rect().encloses(tile.get_global_rect()),"Four visible metrics at "+str(extent))
		for priority in Product.Metrics.PRIORITIES:
			var button := view.find_child("priority_"+priority,true,false) as Button
			_check(button.size.y>=44 and view._scroll.get_global_rect().encloses(button.get_global_rect()),"Reachable "+priority+" choice")
		_check(_has_text(view,"Forecast") and _has_text(view,"returned after seven days"),"Distinguish the recorded outcome from today's forecast")
		footer.pressed.emit()
		_check(_has_text(view,"TODAY’S FORECAST") and _has_text(view,"TRIAL GROUPS"),"Detailed rates and history available after launch")
		view.free()

func _run() -> void:
	await _overview()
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
