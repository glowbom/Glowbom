extends SceneTree
## Check regional servings and the custom pita's contact with both human rigs.
const Config := preload("res://custom_config.gd")
const Studio := preload("res://studio.gd")
const Company := preload("res://company.gd")
const Rules := preload("res://model_rules.gd")
const Apartment := preload("res://apartment.gd")
const Locations := preload("res://locations.gd")
const Lunch := preload("res://lunch.gd")
const Routine := preload("res://routine.gd")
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
	studio.room.set_meal(4)
	_check(meal.has_node("meal_root") and meal.get_child_count()==1, "Retain the custom pita on later days")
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

func _rotation() -> void:
	var templates := {}
	for id in Lunch.DISHES:
		templates[Lunch.dish(id)] = Config.model(Lunch.dish(id))
	for id in Lunch.DRINKS:
		templates[Lunch.drink(id)] = Config.model(Lunch.drink(id))
	var issue := Rules.validate(Config.defaults("scene"),Config.defaults("team"),templates,{})
	_check(issue.is_empty(),"All regional templates validate "+issue)
	var room := Apartment.new()
	root.add_child(room)
	var routine := Routine.new()
	var seen := {}
	for id in Locations.IDS:
		Locations.select(id)
		var menu: Array = Config.defaults("locations")[id].menu
		for day in range(1,menu.size()+2):
			var entry: Dictionary = menu[(day-1)%menu.size()]
			room.set_meal(day)
			_check(room.meal_name==entry.name, "Current regional dish on day %d"%day)
			_check(room._meal.get_child_count()==1 and room._meal.has_node("food_"+entry.dish+"_root"), "One serving of "+entry.dish)
			_check(room._drink.name=="drink_"+entry.drink+"_root", "Pair with "+entry.drink)
			var dish := room._meal.get_child(0)
			_check(dish.get_child_count()>0 and room._drink.get_child_count()>0, "Both models render")
			seen[entry.dish] = true
			seen[entry.drink] = true
			var drink := room._drink.global_position
			routine.sample("lunch",.5)
			room.set_day(0.,routine)
			room.set_meal(day)
			_check(room._meal.get_child(0)==dish, "Keep the same model during lunch")
			if entry.dish in ["horiatiki","soutzoukakia","feijoada","churrasco","fish_chips","swedish_meatballs","chicken_rice"]:
				_check(room.uses_fork() and room._fork.position.y>1., "Lift the fork")
				_check(room._meal.position==Routine.CAFE+Routine.PLATE and room._plate_shade.visible, "Leave the dish on the table")
				_check(not room._bite.visible, "Finish the bite")
			else:
				_check(not room.uses_fork() and room._meal.position.y>1., "Pick up handheld lunch")
			_check(room._drink.global_position==drink, "Drink stays on the table")
			room.set_day(0.,null)
	for id in Lunch.DISHES+Lunch.DRINKS:
		_check(seen.has(id),"Use the "+id+" template")
	room.free()
	Locations.select("")

func _fork_pose(founder: String) -> void:
	var scene := Config.defaults("scene").duplicate(true)
	scene.models.founder = founder
	Config.install({"scene":scene}, {})
	Locations.select("brazil")
	var studio := Studio.new()
	root.add_child(studio)
	var sim := Company.new()
	studio.show_agents(false,sim.jobs,0)
	studio.focus("office",sim,false)
	var actor := studio.person
	var room := studio.room
	var mouth := Vector3(0,-.058,-.1) if not founder else Vector3(0,-.051,-.108)
	for step in [.43,.49,.5,.57,.49]:
		studio.set_day(12.5,"lunch",step)
		studio._process(0.)
		var grip := room._fork.to_global(Vector3(0,0,.119))
		var hand := actor._palms[1].to_global(Vector3(-.024,-.018,-.088))
		_check(grip.distance_to(hand)<.001, "Right hand grips the fork")
		_check(actor._palms[0].global_position.y<.8, "Other hand stays by the plate")
		_check(room._bite.visible==(step<.5), "Seeking restores the bite")
		if step==.49:
			_check(actor._head.to_global(mouth).distance_to(room._fork.global_position)<.02, "Fork meets the lips")
	studio.free()
	Locations.select("")
	Config.reset()

func _overrides() -> void:
	var scene := Config.defaults("scene").duplicate(true)
	var part := {"shape":"box","position":[0.,0.,0.],"size":[.12,.06,.12],"color":"#FFBB55"}
	var test := {"parts":[part]}
	var dish := Lunch.dish("burger")
	var drink := Lunch.drink("iced_tea")
	# Menu references need the same checks as models placed through scene.json.
	for id in [dish,drink]:
		part.joint = "body"
		_check(not Rules.validate(scene,Config.defaults("team"),{id:test},{}).is_empty(),"Reject joints in "+id)
		part.erase("joint")
	scene.models.cafe = "models/desk.json"
	Config.install({"scene":scene,"models":{dish:test,drink:test}}, {})
	var room := Apartment.new()
	root.add_child(room)
	_check(room._meal.get_child(0).get_child_count()==1, "Use custom food geometry")
	_check(room._drink.get_child_count()==1, "Serve a custom drink with custom furniture")
	room.free()
	Locations.select("drama")
	Config.install({"models":{Lunch.dish("horiatiki"):test}}, {})
	room = Apartment.new()
	root.add_child(room)
	_check(not room.uses_fork(), "Custom meal shapes keep the handheld animation")
	room.free()
	Config.install({"animations":{"bindings":{"founder.lunch":"custom"},"clips":{"custom":{"keys":[]}}}}, {})
	room = Apartment.new()
	root.add_child(room)
	_check(not room.uses_fork(), "Custom animation takes priority over the fork")
	room.free()
	Locations.select("")
	Config.reset()

func _run() -> void:
	_rotation()
	_overrides()
	for model in ["", "models/woman.json"]:
		_test(model)
		_fork_pose(model)
	if not failures:
		print("Passed regional lunch rotation, ZIP model overrides and pita pickup on both rigs.")
	quit(1 if failures else 0)
