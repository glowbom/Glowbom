extends SceneTree
## Seek the real 3D set without a timer, including loading halfway through a break.
const Studio := preload("res://studio.gd")
const Company := preload("res://company.gd")
var scene := Studio.new()
var sim := Company.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _seek(hour: float, activity: String, progress: float) -> void:
	scene.set_day(hour,activity,progress)
	scene._process(0.)

func _run() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	view.add_child(scene)
	scene.show_agents(false,sim.jobs,0)
	scene.focus("office",sim,false)
	var actor := scene.person
	for size in [Vector2i(1440,900),Vector2i(390,844)]:
		view.size = size
		_seek(7.,"arrive",0.)
		var sleeping := actor._head.global_transform
		_seek(7.6,"arrive",.61)
		_check(actor._head.global_position.y>1.48,"Walk upright from the bed")
		_check(actor._seat.position.length()<.6,"Leave chair at workstation")
		_seek(8.,"arrive",1.)
		_check(not actor._moving and actor._seat.position==Vector3.ZERO,"Sit down")
		_seek(12.5,"lunch",.5)
		var camera := scene.camera.transform
		var palm := actor._palms[0].global_transform
		_check(palm.origin.distance_to(scene.room._meal.position)<.16,"Hold lunch")
		_check(actor._head.global_position.distance_to(scene.room._meal.position)<.22,"Take a bite")
		var daylight := scene.sun.light_energy
		_seek(17.5,"exercise",.5)
		_check(actor._palms[0].global_position.y>actor._head.global_position.y,"Raise arms")
		_seek(12.5,"lunch",.5)
		_check(camera.is_equal_approx(scene.camera.transform) and palm.is_equal_approx(actor._palms[0].global_transform),"Seek to same frame")
		_seek(7.,"depart",0.)
		var wide := scene.camera.transform
		_check(sleeping.is_equal_approx(actor._head.global_transform),"Office days start on the same pillow")
		for action in ["arrive","lunch","exercise","sleep","depart","homecoming"]:
			for i in 101:
				_seek(18.,action,i*.01)
				var point := scene.camera.unproject_position(actor._head.global_position)
				_check(Rect2(Vector2.ZERO,Vector2(size)).has_point(point),"%s framing at %s%% in %s"%[action,i,size])
				if action=="depart":
					_check(scene._routine.origin.z>1.65,"Skip the desk on the way out")
					if size.x>size.y:
						_check(wide.is_equal_approx(scene.camera.transform),"Keep bed and door in one shot")
				for limb in actor._limbs:
					_check(limb.transform.is_finite() and limb.basis.determinant()>.3,"Valid limb pose")
			if action=="depart":
				_check(scene._routine.origin.is_equal_approx(scene.room.front_door.THRESHOLD) and scene.room.front_door._open>.95,"Cross open doorway")
				scene.orbit(Vector2(55,10))
				_seek(7.4,"depart",1.)
				_check(not wide.is_equal_approx(scene.camera.transform),"Allow a manual camera change")
				scene.reset()
			elif action!="sleep":
				_check(not actor._moving,action+" ends at desk")
		_check(scene.room.front_door._open==0.,"Close door behind founder")
		_seek(7.,"sleep",1.)
		_check(sleeping.is_equal_approx(actor._head.global_transform),"Wake up on the same pillow")
		_seek(22.,"desk",0.)
		_check(scene.sun.light_energy<daylight and scene._night>.99,"Lights follow the hour")
	scene.focus("title",sim,false)
	_seek(23.,"sleep",.81)
	_check(not actor._moving and scene._night<.01,"Title keeps its seated sunset shot")
	view.free()
	if not failures:
		print("Passed day lighting, walking, seated meals, exercise, sleep, seeking and portrait framing.")
	quit(1 if failures else 0)
