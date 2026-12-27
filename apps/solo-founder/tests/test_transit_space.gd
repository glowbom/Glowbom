extends SceneTree
## The clock supplies trip progress. External geometry, camera sway and
## skyline should return to the same frame when loading in mid-commute.
const Transit := preload("res://transit_space.gd")
const Locations := preload("res://locations.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _check_founder(scene: Transit, size: Vector2i, walking: bool) -> void:
	var actor := scene._founder
	_check(not scene.is_pov() and actor.visible and not actor._seat.visible,"Founder on screen without the desk chair")
	var bounds := Rect2(Vector2.ZERO,Vector2(size))
	for i in 11:
		scene.seek(12. if walking else 8.,.1*i)
		var head := actor._head.global_position
		_check((head.y>1.5)==walking,"Stand outside and sit on board")
		for point in [head+Vector3.UP*.22,actor._limbs[2].global_position-Vector3.UP*.11,
				actor._limbs[7].global_position-Vector3.UP*.11,actor._palms[0].global_position,actor._palms[1].global_position]:
			_check(bounds.has_point(scene.camera.unproject_position(point)),"Keep the founder in frame at "+str(size))
	scene.set_pov(true)
	_check(scene.is_pov() and not actor.visible,"Explicit first person hides the actor")
	scene.next_camera()
	_check(not scene.is_pov() and actor.visible,"Camera button restores third person")
	scene.next_camera()
	_check(scene.is_pov() and not actor.visible,"Camera button opts in to first person")
	scene.reset()
	_check(not scene.is_pov() and actor.visible,"Reset returns to third person")

func _run() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	for city in Locations.IDS:
		Locations.select(city)
		var tram := Transit.new()
		view.add_child(tram)
		tram.configure(2,"Alex",{"name":"Blue","objects":[{"model":"models/lantern.json","position":[1,1,0]}]})
		_check(tram.get_node("lantern_root").position==Vector3(1,1,0),"Set a custom prop")
		_check(tram._panorama==Locations.framing(),"Use the selected city's lens")
		for size in [Vector2i(1120,720),Vector2i(390,844)]:
			view.size = size
			_check_founder(tram,size,false)
			tram.seek(7.75,.46)
			var frame := tram.camera.transform
			var street := tram._bridge.position.x
			var light := tram.sun.light_energy
			tram.seek(7.8,.57)
			_check(tram._bridge.position.x<street,"Moving street on the way to work")
			tram.seek(21.,.46)
			_check(tram.sun.light_energy<light,"Later departures use evening light")
			var evening := tram._bridge.position.x
			tram.seek(21.,.57)
			_check(tram._bridge.position.x>evening,"Opposite direction going home")
			tram.next_camera()
			tram.orbit(Vector2(31,48))
			tram.zoom(.2)
			_check(tram.camera.transform.is_finite() and tram.camera.transform!=frame,"Usable second angle")
			tram.reset()
			tram.seek(7.75,.46)
			_check(tram._bridge.position.x==street and tram.camera.transform.is_equal_approx(frame),"Deterministic travel")
		tram.motion = false
		tram.seek(17.,.2)
		var still := tram.camera.transform
		var bridge := tram._bridge.transform
		tram.seek(17.1,.8)
		_check(still==tram.camera.transform and bridge==tram._bridge.transform,"Reduced motion freezes the tram")
		tram.free()
	for leg in ["to_cafe","from_cafe"]:
		var street := Transit.new()
		view.add_child(street)
		street.configure(1,"Alex",{"leg":leg})
		for size in [Vector2i(1120,720),Vector2i(390,844)]:
			view.size = size
			_check_founder(street,size,true)
		street.seek(12.,0.)
		var start := street.camera.position
		var shoe := street._founder._limbs[2].position
		street.seek(12.1,1.)
		_check(not street._bridge and start.z>street.camera.position.z,"Walk between the café and office")
		_check(shoe!=street._founder._limbs[2].position,"Walking changes the leg pose")
		street.free()
	view.free()
	if not failures:
		print("Passed transit scenery, custom props, founder framing, camera modes, travel direction and reduced motion.")
	quit(1 if failures else 0)
