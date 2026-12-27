extends SceneTree
## Exercise both physical events with a mixed-office roster, including
## a saved moment, a different city, phone framing and a custom prop.
const Gathering := preload("res://gathering_space.gd")
const Locations := preload("res://locations.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",reason)

func _framing(view: SubViewport, scene: Gathering) -> void:
	var lens := scene.camera
	for size in [Vector2i(1120,720),Vector2i(390,844)]:
		view.size = size
		var bounds := Rect2(Vector2.ZERO,Vector2(size))
		var first := lens.transform
		for i in 11:
			scene.seek(16.,.1*i)
			var heads := [scene._founder._head.global_position]
			for guest in scene._team:
				heads.append(guest._head.global_position)
			for head in heads:
				_check(bounds.has_point(lens.unproject_position(head)),"All faces in frame at "+str(size))
		scene.next_camera()
		_check(not lens.transform.is_equal_approx(first),"Close-up available")
		scene.orbit(Vector2(34,8))
		scene.zoom(.19)
		scene.reset()
		_check(lens.transform.is_equal_approx(first),"Reset restores framing")

func _run() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	var scene := Gathering.new()
	view.add_child(scene)
	Locations.select("brazil")
	var guests := []
	for i in 12:
		guests.append({"name":"Person %d"%i,"look":i%4,"city":Locations.IDS[i%3]})
	var data := {"company":"Court Call","occasion":"Version 2 launch","guests":guests,
		"objects":[{"model":"models/lantern.json","position":[2.,0.,0.]}]}
	for kind in ["bar","hawaii"]:
		data.kind = kind
		scene.motion = true
		scene.configure(2,"Alex",data)
		_check(Locations.current()=="brazil","A getaway never moves the founder’s home")
		_check(scene._team.size()==4 and guests.size()==12,"A representative group leaves the roster intact")
		_check(scene._founder.get_meta("name")=="Alex" and not scene._founder._seat.visible,"Founder has left the desk")
		_check(scene._room.get_node("lantern_root").position==Vector3(2.,0.,0.),"Additional pack prop")
		_check((scene._founder._body.find_child("Lei",false,false)!=null)==(kind=="hawaii"),"Island attire")
		var inscription: String = data.company if kind=="hawaii" else data.occasion
		var signs := scene._room.find_children("*","Label3D",true,false)
		_check(signs.any(func(sign): return sign.text==inscription),"Company or milestone on the plaque")
		for i in 3:
			_check(scene._team[i]._human and scene._team[i].get_meta("city")==Locations.IDS[i],"Each office represented")
		var resting := scene._cup.position
		scene.seek(16.,.44)
		var toast := scene._cup.position
		var applause := scene._team[1]._arms[2].transform
		_check(toast.y>resting.y+.16,"Raise a toast")
		_check(scene._confetti.visible==(kind=="bar"),"Confetti falls at rooftop launch")
		scene.seek(16.,.97)
		_check(not scene._confetti.visible,"Confetti clears")
		scene.seek(16.,.44)
		_check(scene._cup.position.is_equal_approx(toast) and scene._team[1]._arms[2].transform.is_equal_approx(applause),"Seek to the same toast")
		_framing(view,scene)
		scene.motion = false
		scene.seek(17.,.09)
		var still := scene._cup.position
		scene.seek(20.,.86)
		_check(scene._cup.position==still and not scene._confetti.visible,"Reduced motion keeps the celebration still")
	data.guests = guests.slice(0,1)
	scene.configure(3,"Sam",data)
	_check(scene._team.size()==1 and scene._team[0].get_meta("name")=="Person 0","First milestone with one hire")
	Locations.select("")
	view.free()
	if not failures:
		print("Passed rooftop and island events, representative guests, custom props, camera framing, motion and seeking.")
	quit(int(failures>0))
