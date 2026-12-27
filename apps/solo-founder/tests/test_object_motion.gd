extends SceneTree
## Exercise real model instances and transforms without rendering frames.
const Config := preload("res://custom_config.gd")
const Kit := preload("res://model_kit.gd")
const MovingParts := preload("res://moving_parts.gd")
const CUP := "models/mug.json"
const SIGN := "models/sign.json"
const ACTOR := "models/person.json"
const BOX := {"shape":"box","color":"#FECA65","size":[0.1,0.1,0.1],"position":[0.1,0,0]}
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _install() -> void:
	var scene := Config.defaults("scene").duplicate(true)
	scene.models.merge({"cup":CUP,"plant":CUP,"founder":ACTOR},true)
	scene.objects = [
		{"model":SIGN,"room":"studio","position":[2,0,0]},
		{"model":SIGN,"room":"office","position":[-1,0,0]},
		{"model":SIGN,"room":"office","position":[1,0,0]}
	]
	# The two pieces have the same material. Split the batch only where trim moves.
	var prop := {"parts":[BOX,BOX.merged({"group":"trim","position":[0.7,0,0]},true)]}
	var actor := {"parts":[BOX,BOX.merged({"joint":"body"}),BOX.merged({"joint":"head"})]}
	var clips := {
		"spin":{"seconds":2,"keys":[{"t":0,"rotation":[0,0,0]},{"t":1,"rotation":[0,360,0]}]},
		"lift":{"seconds":1,"keys":[{"t":0,"position":[0,0,0]},{"t":1,"position":[0,0.2,0]}]}
	}
	var tracks := [
		{"target":"cup","group":"trim","pivot":[0.2,0,0],"clip":"spin"},
		{"target":"cup","clip":"lift","event":"exercise"},
		{"target":SIGN,"clip":"lift","event":"exercise"},
		{"target":"objects.1","group":"trim","clip":"spin"},
		{"target":ACTOR,"clip":"spin"}
	]
	Config.install({"scene":scene,"models":{CUP:prop,SIGN:prop,ACTOR:actor},
		"animations":{"objects":tracks,"clips":clips}}, {})

func _run() -> void:
	_install()
	var studio := Node3D.new()
	root.add_child(studio)
	var feed := SubViewport.new()
	studio.add_child(feed)
	var office := Node3D.new()
	feed.add_child(office)
	_test_slots(studio)
	_test_placements(studio,office)
	office.free()
	_check(not feed.has_meta(MovingParts.REGISTRY),"Release the office registry")
	studio.free()
	_check(not root.has_meta(MovingParts.REGISTRY),"Release the studio registry")
	Config.reset()
	if not failures:
		print("Passed object tracks, batch separation, pivot rotation, event reset and viewport isolation.")
	quit(1 if failures else 0)

func _test_slots(studio: Node3D) -> void:
	var plant := Kit.mount(studio,"plant")
	_check(plant.get_child_count()==1 and plant.get_child(0) is MultiMeshInstance3D,"Keep static copies batched")
	_check(not root.has_meta(MovingParts.REGISTRY),"No registry for static models")
	var cup := Kit.mount(studio,"cup")
	cup.position = Vector3(-1,2,3)
	cup.rotation_degrees.y = 90
	cup.scale = Vector3(2,1,3)
	var anchor := cup.transform
	var trim := cup.get_node_or_null("Motion/trim") as Node3D
	_check(trim!=null and trim.get_child(0) is MeshInstance3D,"Separate animated group from cached static geometry")
	if trim:
		var piece := trim.get_child(0) as Node3D
		var base := cup.get_node("Motion").get_child(1) as Node3D
		for i in 100:
			MovingParts.update(studio,1.,"exercise",.5)
		_check(piece.global_position.is_equal_approx(anchor*Vector3(-.3,.1,0)),"Combine pivot rotation with parent lift without drift")
		_check(base.global_position.is_equal_approx(anchor*Vector3(.1,.1,0)),"Keep the base out of the rotating group")
		_check(cup.transform.is_equal_approx(anchor),"Preserve the placement transform")
		MovingParts.update(studio,2.,"work",.5)
		_check(piece.global_position.is_equal_approx(anchor*Vector3(.7,0,0)),"End event and wrap the clip back to rest")
	# Object motion must leave the animated skeleton in charge of every joint.
	for slot in ["founder",ACTOR]:
		for joint in ["root","body","head"]:
			var part := Kit.mount(studio,slot,joint)
			_check(not part.has_node("Motion"),"Skip character "+slot+" "+joint)

func _test_placements(studio: Node3D, office: Node3D) -> void:
	var room := Node3D.new()
	studio.add_child(room)
	Kit.decorate(room,"studio")
	Kit.decorate(office,"office")
	var first := room.get_child(0).get_node("Motion") as Node3D
	var second := office.get_child(0).get_node("Motion") as Node3D
	var third := office.get_child(1).get_node("Motion") as Node3D
	_check(not first.has_node("trim") and second.has_node("trim") and not third.has_node("trim"),
		"Use the original scene.objects index across both rooms")
	MovingParts.update(studio,1.,"exercise",.5)
	_check(first.position.is_equal_approx(Vector3(0,.1,0)) and second.position==Vector3.ZERO,
		"Studio never advances its nested office viewport")
	MovingParts.update(office,1.,"exercise",1.)
	_check(second.position.is_equal_approx(Vector3(0,.2,0)) and third.position.is_equal_approx(second.position),
		"Shared file target drives every office instance")
	_check(first.position.is_equal_approx(Vector3(0,.1,0)),"Office leaves studio time unchanged")
	if second.has_node("trim"):
		var trim := second.get_node("trim") as Node3D
		_check((trim.basis*Vector3.RIGHT).is_equal_approx(Vector3.LEFT),"Indexed spin combines with shared lift")
	MovingParts.update(office,1.,"idle",0.)
	_check(second.transform==Transform3D.IDENTITY and third.transform==Transform3D.IDENTITY,"Clear inactive motion")
