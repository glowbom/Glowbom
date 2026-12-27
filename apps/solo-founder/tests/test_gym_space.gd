extends SceneTree
## The gym must replay the same workout from the company clock, including
## custom equipment. All data lives in this throwaway viewport and pack.
const Gym := preload("res://gym_space.gd")
const Pack := preload("res://custom_pack.gd")
const Config := preload("res://custom_config.gd")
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
	var gym := Gym.new()
	view.add_child(gym)
	var settings: Dictionary = Config.section("office").journey.gym.duplicate(true)
	settings.name = "City gym"
	settings.objects = [{"position":[3,2,-2],"model":"models/lantern.json"}]
	gym.configure(1,"Alex",settings)
	_check(gym._room.brand==settings.name and gym._room.get_node("lantern_root").position==Vector3(3,2,-2),"Use gym pack name and position")
	_check(not gym._founder._seat.visible,"Leave the desk chair at work")
	for progress in [0.,.5,1.]:
		gym.seek(17.6,progress)
		_check(gym._founder._rig.global_position.length()<.01,"Stay on the training mat")
		_check((gym._routine.spread>.9)==(progress==.5),"Perform jumping jacks")
	var starting := gym.camera.transform
	gym.orbit(Vector2(96,120))
	gym.zoom(-.2)
	_check(not starting.is_equal_approx(gym.camera.transform),"Orbit and zoom")
	gym.reset()
	_check(starting.is_equal_approx(gym.camera.transform),"Restore original view")
	gym.next_camera()
	_check(not starting.is_equal_approx(gym.camera.transform),"Alternate shot")

	var manager := Pack.new()
	var error := manager.preview(FileAccess.get_file_as_bytes("res://dist/Motion Studio.zip"))
	_check(error.is_empty(),"Load Motion Studio "+error)
	if not error:
		gym.motion = false
		for day in range(1,7):
			gym.configure(day,"Alex",settings)
			_check(gym._routine.custom_exercise and gym._routine.workout==day-1,"Follow workout rotation")
			for size in [Vector2i(1120,720),Vector2i(390,844)]:
				view.size = size
				for i in 21:
					gym.seek(17.4,i*.05)
					var head := gym.camera.unproject_position(gym._founder._head.global_position)
					_check(Rect2(Vector2.ZERO,size).has_point(head),"Keep head in view on day %d"%day)
			if day==1:
				gym.seek(17.5,.5)
				var wrist := gym._founder._palms[1].global_position
				var bar: Node3D = gym._room.get_node("gym_root")
				_check(wrist.distance_to(bar.to_global(Vector3(.32,1.99,-.162)))<.001,"Reach imported bar")
				gym.seek(17.7,.8)
				gym.seek(17.5,.5)
				_check(wrist.is_equal_approx(gym._founder._palms[1].global_position),"Seek deterministically")
		manager.discard()
	view.free()
	if not failures:
		print("Passed gym props, camera controls, private workout, motion packs and equipment grip.")
	quit(1 if failures else 0)
