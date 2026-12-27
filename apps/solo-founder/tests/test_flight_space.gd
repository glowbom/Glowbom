extends SceneTree
## Sample both wingtips, tail, engines and nose through a bank. The trip is
## controlled externally rather than auto-playing when the scene is mounted.
const Flight := preload("res://flight_space.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _run() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	var scene := Flight.new()
	view.add_child(scene)
	var tint := Color("5599ff")
	scene.build("Lorem Air",tint)
	_check(view.get_camera_3d()==scene.camera,"The chase camera is active")
	var labels := scene.airliner.find_children("*","Label3D",false,false)
	_check(labels.size()==1 and labels[0].text=="Lorem Air","Company lettering")
	var colors: PackedColorArray = scene.airliner.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	_check(colors.has(tint),"Paint supplied by the company")
	var plane := scene.airliner.transform
	var sky: float = scene._clouds.get_shader_parameter("travel")
	scene.pose(.47)
	_check(not scene.airliner.transform.is_equal_approx(plane) and scene.airliner.rotation.x>.21,"Aircraft banks")
	_check(scene._clouds.get_shader_parameter("travel")>sky,"Clouds pass underneath")
	scene.pose(0.)
	_check(scene.airliner.transform.is_equal_approx(plane),"Rewind flight exactly")
	for size in [Vector2i(1180,447),Vector2i(1440,330),Vector2i(400,400),Vector2i(360,530)]:
		view.size = size
		var frame := Rect2(Vector2.ZERO,Vector2(size)).grow(-4)
		for step in 21:
			scene.pose(step*.05)
			for p: Vector3 in [Vector3(-6.19,.31,0),Vector3(6.09,-.2,0),Vector3(-5.612,2.279,0),
				Vector3(-2.53,.83,6.19),Vector3(-2.53,.83,-6.19),Vector3(1.8,-1.42,1.87),
				Vector3(1.8,-1.42,-1.87),Vector3(-2.405,.226,5.925),Vector3(-2.405,.226,-5.925)]:
				var projected := scene.camera.unproject_position(scene.airliner.to_global(p))
				_check(frame.has_point(projected),"Framing %s @ %d, %s"%[size,step,projected])
	view.free()
	if not failures:
		print("Passed flight camera, company livery, banking, seeking and responsive framing.")
	quit(int(failures>0))
