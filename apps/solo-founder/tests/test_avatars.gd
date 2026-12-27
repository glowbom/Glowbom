extends SceneTree
## Replacement actors use both the seated task poses and the seekable daily
## timeline. Verify attachment points as well as the files themselves.
const Config := preload("res://custom_config.gd")
const Rules := preload("res://model_rules.gd")
const Founder := preload("res://founder.gd")
const Teammate := preload("res://teammate.gd")
const Routine := preload("res://routine.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func _attached(actor: Founder) -> bool:
	for i in 2:
		var start := i*5
		var chain := actor._limbs
		for pair in [[0,1,.426],[1,2,.428],[3,4,.294],[4,-1,.254]]:
			var first: Node3D = chain[start+pair[0]]
			var next: Node3D = actor._palms[i] if pair[1]<0 else chain[start+pair[1]]
			var end: Vector3 = first.transform*(Vector3.DOWN*pair[2])
			if not first.transform.is_finite() or end.distance_to(next.position)>.0001:
				return false
	return true

func _check_hair(actor: Founder) -> void:
	var hair := actor._head.get_node("SweptHair") as MeshInstance3D
	var arrays := hair.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	_check(hair.material_override.cull_mode==BaseMaterial3D.CULL_BACK,"Light only the outside of the hair")
	_check(not indices.is_empty() and arrays[Mesh.ARRAY_TEX_UV].size()==points.size(),"Texture coordinates cover the hair")
	# Godot uses clockwise front faces. A reversed lock can look fine from
	# the front but catch highlights from inside the head at the desk.
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		var face := (points[c]-points[a]).cross(points[b]-points[a])
		if face.dot(normals[a]+normals[b]+normals[c])<=0.:
			_check(false,"Hair triangle at index %d disagrees with its normals"%i)
			return

func _exercise_model(id: String) -> void:
	var path := "models/"+id+".json"
	var scene := Config.defaults("scene").duplicate(true)
	var team := Config.defaults("team").duplicate(true)
	scene.models.founder = path
	scene.models.chair = "models/chair.json"
	team.members.pulse.model = path
	var issue := Rules.validate(scene,team,{path:Config.model(path)},{})
	_check(issue=="",id+" "+issue)
	if issue:
		return
	Config.install({"scene":scene,"team":team},{})
	var actor := Founder.new()
	root.add_child(actor)
	var rig := actor._avatar
	_check(rig!=null and not actor._rig.has_node("Denim"),id+" replaces the original body")
	_check(not actor._head.has_node("SweptHair"),id+" replaces the original hair")
	_check(actor._seat.has_node("chair_root") and not actor._seat.has_node("Chair"),"Replace chair")
	_check(rig.eyes.get_child_count()>0 and rig.ears[0].get_child_count()>0,id+" expression joints")
	for part in rig.limbs+rig.palms:
		_check(part.get_child_count()>0 and part.is_visible_in_tree(),id+" limb visible")
	var tail := rig.tail.transform
	var wing := rig.wings[0].transform
	var ear := rig.ears[0].transform
	actor.animate(.48,"pitch")
	_check(actor._palms[0].position.y>.95 and _attached(actor),id+" pitch gesture")
	_check(not ear.is_equal_approx(rig.ears[0].transform),id+" ear motion")
	if not id.begins_with("woman"):
		_check(rig.tail.get_child_count()>0 and not rig.tail.transform.is_equal_approx(tail),id+" tail")
	if id=="dragon":
		_check(rig.wings[0].get_child_count()>0 and not rig.wings[0].transform.is_equal_approx(wing),"Wingbeat")
	actor.animate(2.4,"scale")
	_check(actor._palms[1].position.x>.27 and _attached(actor),id+" mouse")
	var day := Routine.new()
	for activity in ["arrive","lunch","exercise","sleep"]:
		for frame in range(0,101,2):
			day.sample(activity,frame*.01)
			actor.pose_day(day)
			_check(_attached(actor),"%s connected joints in %s frame %d"%[id,activity,frame])
			if frame==50 and activity=="lunch":
				_check(actor._palms[0].global_position.distance_to(day.plate_position())<.16,id+" meal")
	_check(not actor._eyes.is_visible_in_tree() and actor._seat.position.z>.4,id+" asleep")
	actor.animate(8.,"build")
	_check(actor._eyes.is_visible_in_tree() and actor._seat.position==Vector3.ZERO and _attached(actor),id+" return to work")
	actor.free()
	var worker := Teammate.new()
	root.add_child(worker)
	worker.setup(0)
	worker.meeting_pose(Transform3D.IDENTITY,1.,.8,2.,0.,0.)
	worker.animate(1.,"sales",false)
	_check(worker._avatar!=null and worker.meeting_head().y>1.7 and worker._avatar.limbs[0].visible,id+" team meeting")
	worker.free()

func _run() -> void:
	for id in ["woman","woman_bob","cat","dragon"]:
		_exercise_model(id)
	Config.reset()
	var original := Founder.new()
	root.add_child(original)
	original.animate(1.,"work")
	_check(original._avatar==null and original._rig.has_node("Denim") and original._seat.has_node("Chair"),"Restore original founder and chair")
	_check_hair(original)
	original.free()
	if not failures:
		print("Passed four avatar templates, chair, desk gestures, daily poses, team meetings and reset.")
	quit(1 if failures else 0)
