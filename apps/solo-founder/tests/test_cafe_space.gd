extends SceneTree
## Exercise both terrace visits without opening a game or touching a save.
const Cafe := preload("res://cafe_space.gd")
const Locations := preload("res://locations.gd")
const Settings := preload("res://custom_config.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",reason)

func _run() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	var cafe := Cafe.new()
	view.add_child(cafe)
	var decor: Dictionary = Settings.section("office").journey.cafe.duplicate(true)
	decor.objects = [{"model":"models/drink_guarana.json","position":[-2,1.03,-1.75]}]
	var guest := {"id":2,"name":"Nia","look":2}
	Locations.select("sf")
	cafe.configure(1,"Alex",guest,true,decor)
	_check(cafe._guest.name=="Human2" and not cafe._room.meal and cafe._room.drinks.size()==2,"One guest and two coffees")
	_check(cafe._room.find_child("drink_guarana_root",false,false)!=null,"Additional pack prop at the kiosk")
	var first := cafe._room.drinks[0].transform
	cafe.seek(10.,.44)
	_check(cafe._room.drinks[0].position.y>first.origin.y,"Founder lifts the drink")
	cafe.seek(10.,0.)
	_check(cafe._room.drinks[0].transform.is_equal_approx(first),"Seeking restores the cup")
	for size in [Vector2i(1120,720),Vector2i(390,844)]:
		view.size = size
		var lens := cafe.camera
		var rect := Rect2(Vector2.ZERO,Vector2(size))
		for head in [cafe._founder._head.global_position,cafe._guest._head.global_position]:
			_check(rect.has_point(lens.unproject_position(head)),"Keep both people visible")
		var initial := lens.transform
		cafe.orbit(Vector2(80,40))
		cafe.zoom(-.15)
		_check(not lens.transform.is_equal_approx(initial),"Orbit the terrace")
		cafe.reset()
		_check(lens.transform.is_equal_approx(initial),"Reset framing")
	Locations.select("drama")
	cafe.motion = false
	cafe.configure(1,"Alex",guest,false,decor)
	_check(cafe._room.meal.name=="food_horiatiki_root" and cafe._room._fork,"Plate and utensil for the Greek salad")
	_check(cafe._room.drinks[0].name=="drink_freddo_espresso_root","Serve the local drink")
	cafe.seek(12.4,.24)
	Locations.select("sf")
	cafe.configure(1,"Alex",{},false,decor)
	_check(not cafe._guest and cafe._room.drinks.size()==1,"Solo lunch replaces the meeting")
	cafe.seek(12.4,.24)
	_check(cafe._room.meal.position.y>.8 and not cafe._room._fork,"Handheld lunch follows the grip")
	Locations.select("")
	view.free()
	if not failures:
		print("Passed terrace seating, drinks, lunch, camera and clock seeking.")
	quit(int(failures>0))
