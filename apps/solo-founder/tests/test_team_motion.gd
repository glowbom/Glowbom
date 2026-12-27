extends SceneTree
## Sparse clips on both built-in and replacement teammates.
const Config := preload("res://custom_config.gd")
const Worker := preload("res://teammate.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ", reason)

func _run() -> void:
	for model in ["","models/cat.json"]:
		var team := Config.defaults("team").duplicate(true)
		team.members.pulse.model = model
		Config.install({"team":team}, {})
		var worker := Worker.new()
		root.add_child(worker)
		worker.setup(0)
		_exercise(worker)
		worker.free()
	Config.reset()
	print("Team motion checks failed: ",errors)
	quit(1 if errors else 0)

func _exercise(worker: Worker) -> void:
	worker.animate(.5,"idle",false)
	var z := worker._head.rotation.z
	var hips := worker._spine.position
	var foot := worker._legs[5].transform
	var nod := {"seconds":1,"keys":[
		{"t":0,"head":[0,0,0],"hips":[.02,0,0],"body":[0,0,8],
			"hand_l":[-.2,.9,-.31],"hand_l_rotation":[0,0,35],"elbow_l":[0,-1,0],
			"foot_r":[.13,.19,-.28],"foot_r_rotation":[12,0,0],"knee_r":[0,0,-1]},
		{"t":1,"head":[0,0,30]}]}
	var step := {"keys":[{"t":0,"foot_l":[-.1,.1,0]},{"t":1,"foot_l":[-.1,.3,0]}]}
	Config.install({"animations":{
		"bindings":{"agent.pulse.idle":"nod","agents.walk":"step","agents.meeting":"nod"},
		"clips":{"nod":nod,"step":step}}}, {})
	for frame in 3:
		worker.animate(.5,"idle",false)
		_check(is_equal_approx(worker._head.rotation.z,z+deg_to_rad(15.)),"Head interpolation without drift")
		_check(worker._spine.position.is_equal_approx(hips+Vector3(.02,0,0)),"Hips offset")
		_check(is_equal_approx(worker._spine.rotation_degrees.z,8.),"Body rotation")
		_check(worker._arms[2].position.is_equal_approx(Vector3(-.2,.9,-.31)),"Hand target")
		_check(is_equal_approx(worker._arms[2].rotation_degrees.z,35.),"Hand rotation")
		_check(worker._legs[5].position.is_equal_approx(Vector3(.13,.19,-.28)),"Foot target")
		_check(is_equal_approx(worker._legs[5].rotation_degrees.x,12.),"Foot rotation")
	worker.animate(.5,"sales",false)
	_check(worker._legs[5].transform.is_equal_approx(foot),"Unbound job restores foot")
	worker.meeting_pose(Transform3D.IDENTITY,1.,1.,PI,0.,0.)
	worker.animate(.8,"idle",false)
	_check(worker._legs[2].position.is_equal_approx(Vector3(-.1,.2,0)),"Walk follows stride")
	worker.meeting_pose(Transform3D.IDENTITY,1.,0.,PI,1.,0.)
	worker.animate(.5,"sales",false)
	_check(is_equal_approx(worker._arms[2].rotation_degrees.z,35.),"Meeting overrides job")
	for target in [Vector3.ZERO,Vector3.RIGHT]:
		var joint := worker._bend(Vector3.ZERO,target,Vector3.ZERO,.285,.252)
		worker._place(worker._arms[0],Vector3.ZERO,joint,.285)
		worker._place(worker._arms[1],joint,target,.252)
		for i in 2:
			var basis := worker._arms[i].basis
			_check(basis.is_finite() and basis.determinant()>0.,"Degenerate IK is safe")
