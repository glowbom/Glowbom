extends SceneTree
## Seek lunch poses on both human rigs and check the contact point of the pita.
const Config := preload("res://custom_config.gd")
const Studio := preload("res://studio.gd")
const Company := preload("res://company.gd")
const Rules := preload("res://model_rules.gd")
const FOOD := "models/greek_lunch.json"
var failures := 0

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", reason)

func _initialize() -> void:
	call_deferred("_run")

func _test(founder: String) -> void:
	var scene := Config.defaults("scene").duplicate(true)
	scene.models.founder = founder
	scene.models.meal = FOOD
	var meal_data := Config.model(FOOD)
	var issue := Rules.validate(scene, Config.defaults("team"), {FOOD:meal_data}, {})
	_check(issue.is_empty(), "Valid Greek lunch model " + issue)
	if issue:
		return
	Config.install({"scene":scene}, {})
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(1600,900)
	root.add_child(view)
	var studio := Studio.new()
	view.add_child(studio)
	var sim := Company.new()
	studio.show_agents(false,sim.jobs,0)
	studio.focus("office",sim,false)
	var meal := studio.room._meal
	var actor := studio.person
	# The cut tomato at the open end is 72 mm toward the founder.
	var bite := Vector3(-.072,.004,.004)
	var lip := Vector3(0,-.058,-.1) if not founder else Vector3(0,-.051,-.108)
	_check(meal.has_node("meal_root") and not meal.has_node("Lunch"), "Replace the sandwich")
	for step in [.33,.42,.45,.5,.55,.58,.67]:
		studio.set_day(12.5,"lunch",step)
		studio._process(0.)
		if step==.33 or step==.67:
			_check(meal.position.is_equal_approx(Vector3(2.584,.799,2.417)), "Rest on the cafe plate")
		else:
			for side in 2:
				var palm := meal.to_local(actor._palms[side].global_position)
				_check(absf(palm.z - (side*2.-1.)*.099)<.002, "Grip the wrap from both sides")
		if step==.5:
			var lips := actor._head.to_global(lip)
			_check(lips.distance_to(meal.to_global(bite))<.019, "Bring the open end to the lips")
			_check(meal.position.y>1. and not studio.room._plate_shade.visible, "Lift food off the plate")
	view.free()
	Config.reset()

func _run() -> void:
	for model in ["", "models/woman.json"]:
		_test(model)
	if not failures:
		print("Passed Greek pita validation, pickup, bite and return for both human models.")
	quit(1 if failures else 0)
