extends SceneTree
## Exercise both lenses, the driver's steering pose and repeatable motion
## without reading or writing a campaign save.
const Car := preload("res://car_space.gd")
const Locations := preload("res://locations.gd")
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
	for i in Locations.IDS.size():
		Locations.select(Locations.IDS[i])
		var car := Car.new()
		view.add_child(car)
		var leg: String = ["commute","to_gym","homebound"][i%3]
		car.configure(2,"Alex",{"leg":leg,"name":"Weekend","color":"#296b44",
			"objects":[{"model":"models/lantern.json","position":[.34,.43,.21]}]})
		_check(car.get_node("lantern_root").position==Vector3(.34,.43,.21),"Custom car props")
		_check(car._paint==Color("296b44") and car._panorama==Locations.framing(),"Paint and city")
		_check(not car.is_pov() and car._driver.get_meta("name")=="Alex","Default chase shot and founder")
		for size in [Vector2i(1120,720),Vector2i(390,844)]:
			view.size = size
			car.seek(7.52,.35)
			var street := car._road.position
			var tire := car._tires[0].transform
			var lens := car.camera.transform
			var light := car.sun.light_energy
			var hand: Vector3 = car._driver._palms[0].global_position
			_check(absf(hand.distance_to(car.WHEEL)-.19)<.02,"Hand reaches steering wheel")
			for s in [-1.,1.]:
				for z in [-2.16,2.16]:
					for y in [0.,1.37]:
						var at := car.camera.unproject_position(Vector3(s,y,z))
						_check(Rect2(Vector2.ZERO,size).has_point(at),"Exterior frames car on "+str(size))
			car.seek(21.,.41)
			_check(car._road.position!=street and tire!=car._tires[0].transform,"Road and wheels move")
			_check(car.sun.light_energy<light,"Evening light")
			car.next_camera()
			_check(car.is_pov() and not car._driver._head.visible and car.camera.position.x<0.,"Move to driver's seat")
			car.orbit(Vector2(116,-34))
			car.zoom(-.15)
			_check(car.camera.transform.is_finite(),"Cabin orbit")
			car.next_camera()
			_check(not car.is_pov() and car._driver._head.visible,"Return to exterior")
			car.set_pov(true)
			car.reset()
			car.seek(7.52,.35)
			_check(not car.is_pov() and lens.is_equal_approx(car.camera.transform) and car._road.position==street and car._driver._palms[0].global_position.is_equal_approx(hand),"Restore the exact trip frame")
		car.motion = false
		car.seek(17.,.08)
		var camera := car.camera.transform
		var surface := car._road.position
		car.seek(17.5,.92)
		_check(car.camera.transform==camera and car._road.position==surface,"Reduced motion")
		car.free()
	view.free()
	Locations.select("")
	if not failures:
		print("Passed car framing, first-person steering, route motion, cities, custom paint and props.")
	quit(1 if failures else 0)
