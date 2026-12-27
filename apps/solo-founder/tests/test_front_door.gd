extends SceneTree
## The studio exit is a real opening beside the restroom, with a seekable
## latch and hinge. Changing the camera or seeking cannot move the founder.
const Apartment := preload("res://apartment.gd")
const Door := preload("res://front_door.gd")
const Loft := preload("res://loft_map.gd")
const Config := preload("res://custom_config.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",reason)

func _run() -> void:
	var map := Loft.new()
	var start := Vector3(-.98,0,1.96)
	_check(map.route(start,Door.APPROACH).size()==1,"Clear walk from the bedside")
	_check(map.route(Door.APPROACH,Vector3(1.48,0,3.35)).size()==1,"Approach stays clear of breakfast stool")
	for original in [true,false]:
		if not original:
			var scene := Config.defaults("scene").duplicate(true)
			scene.models.walls = "none"
			Config.install({"scene":scene},{})
		var room := Apartment.new()
		root.add_child(room)
		var door := room.front_door
		_check(door.position==Door.THRESHOLD and not door._hall.visible,"Closed at startup")
		for group in room.get_children():
			if group is MultiMeshInstance3D:
				for i in group.multimesh.instance_count:
					var box: AABB = group.multimesh.get_instance_transform(i)*group.multimesh.mesh.get_aabb()
					_check(not box.intersects(AABB(Door.THRESHOLD+Vector3(-.39,.05,0),Vector3(.78,2.,.16))),"Open passage through rear partition")
		door.seek(.4)
		var intermediate := door._hinge.transform
		door.seek(1.)
		_check(door._hinge.rotation.y>PI*.5 and door._hall.visible and door._spill.light_energy>0.,"Open outward and light the hallway")
		door.seek(.4)
		_check(door._hinge.transform==intermediate,"Reconstruct the same opening from either direction")
		door.seek(0.)
		_check(not door._hall.visible and door._spill.light_energy==0. and door._hinge.rotation.y==0.,"Close and extinguish spill")
		room.free()
	Config.reset()
	if not failures:
		print("Passed bedside walk, loft entry, hallway, pack walls and seekable hinge.")
	quit(int(failures>0))
