extends SceneTree
## City identity follows a candidate from hiring through their first group call.
const Company := preload("res://company.gd")
const Config := preload("res://custom_config.gd")
const Rules := preload("res://office_rules.gd")
const Portraits := preload("res://candidate_portraits.gd")
const Locations := preload("res://locations.gd")
const Workforce := preload("res://workforce.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func _run() -> void:
	var rules := Config.defaults("workplace")
	var office := Config.defaults("office")
	_check(not Workforce.validate(rules),"Valid regional hiring data")
	_check(not Rules.validate(office),"Valid regional staff models")
	var names := []
	var portraits := []
	var looks := []
	for city in Locations.IDS:
		var sim := Company.new()
		sim.setup("Alex","Branching Out")
		_check(sim.visit(city),"Visit "+city)
		var region: Dictionary = rules.regions[city]
		var applicants: Array = sim.work_info().candidates
		_check(applicants.size()==4,"Four local candidates in "+city)
		for person in applicants:
			_check(person.city==city and person.name not in names,"Distinct local hire "+person.name)
			names.append(person.name)
			var portrait := Portraits.texture(person)
			_check(portrait not in portraits and portrait.get_width()==portrait.get_height(),"Unique square portrait for "+person.name)
			portraits.append(portrait)
			var look := Rules.appearance(person.look,false,city)
			_check(look not in looks,"Unique 3D appearance for "+person.name)
			looks.append(look)
			var base: int = rules.candidates[person.id].skills[region.skill]
			_check(person.skills[region.skill]==mini(100,base+int(region.bonus)),"Local skill applied once to "+person.name)
		_check(sim.work_action("hire_0"),"Hire in "+city)
		_check(sim.restore(JSON.parse_string(JSON.stringify(sim.to_dict()))),"Resume in "+city)
		var guest: Dictionary = sim.offices.guests()[0]
		_check(guest.name==applicants[0].name and guest.city==city and Portraits.texture(guest)==Portraits.texture(applicants[0]),"Preserve roster identity in "+city)
	_test_overrides()
	if not failures:
		print("Passed regional names, skills, candidate portraits, staff models, hiring and reload in %d cities."%Locations.IDS.size())
	quit(1 if failures else 0)

func _test_overrides() -> void:
	var custom := Config.defaults("office").duplicate(true)
	var path := "models/woman_bob.json"
	custom.regional_staff.stockholm[0].model = path
	_check(path in Rules.models(custom),"A model bound only in Stockholm still goes in editable packs")
	custom.staff[0].model = "models/cat.json"
	var replacement := Portraits.SHEET
	Config.install({"office":custom},{"images/override.png":replacement})
	_check(Rules.appearance(0,false,"stockholm").model==path,"Local appearance overrides company default")
	_check(Rules.appearance(0,false,"london").model=="models/cat.json","Shared custom model covers every other region")
	_check(Portraits.texture({"city":"tokyo","portrait":"images/override.png"})==replacement,"Custom portrait overrides local photo")
	Config.reset()
