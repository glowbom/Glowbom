extends SceneTree
## Sample the investor and public appearances on the same viewport. No clock,
## save or game session is needed to pose the actors.
const Encounter := preload("res://encounter_space.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",reason)

func _subjects(scene: Encounter) -> Array:
	if scene._stage:
		return [scene._stage._host._head.global_position,scene._stage._guest._head.global_position]
	if scene._cafe:
		return [scene._cafe._founder._head.global_position,scene._cafe._guest._head.global_position]
	if scene._office._feed:
		return [Encounter.Office.DISPLAY]
	var points := [scene._office._founder._head.global_position]
	if scene._office._team:
		points.append(scene._office._team[0]._head.global_position)
	return points

func _framing(view: SubViewport, scene: Encounter) -> void:
	for size in [Vector2i(990,375),Vector2i(355,545)]:
		view.size = size
		var bounds := Rect2(Vector2.ZERO,Vector2(size))
		scene.pose(.02)
		var start := scene.camera.transform
		for p in [.04,.35,.52,.83,.99]:
			scene.pose(p)
			for point in _subjects(scene):
				_check(bounds.has_point(scene.camera.unproject_position(point)),
					"%s framed at %s, %.2f"%[scene._kind,size,p])
		_check(not start.is_equal_approx(scene.camera.transform),"Camera moves through "+scene._kind)

func _run() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	var scene := Encounter.new()
	view.add_child(scene)
	var data := {"day":3,"hour":14.,"host":"Casey","guest":"Ana","look":1,"brand":"Starlight",
		"title":"Spotlight","accent":Color("83d6ba"),"objects":[{"model":"models/lantern.json","position":[2,0,0]}],
		"staff":[{"name":"Matteo","role":"Scout","look":0},{"name":"Dani","role":"Analyst","look":2}]}
	var city := Encounter.Locations.current()
	for kind in Encounter.KINDS:
		scene.build(kind,data)
		_check(scene.get_child_count()==1 and scene.camera.current,"Switch to "+kind)
		_framing(view,scene)
		scene.pose(.5)
		if scene._stage:
			var stage := scene._stage
			_check(stage.get_node("lantern_root").position==Vector3.RIGHT*2.,"Extra scene object")
			var signs := stage.find_children("*","Label3D",true,false)
			_check(signs.any(func(sign): return sign.text=="SPOTLIGHT"),"Pack title in the room")
			_check(stage._guest.get_meta("name")=="Ana","Pack guest")
			if kind=="podcast":
				_check(stage._meter.instance_count==41,"Waveform in studio")
			else:
				_check(stage._crowd.size()==6,"Live audience")
				_check(stage.drinks.size()==(2 if kind=="salon" else 0),"Drinks at supper")
				var before := stage._crowd[0]._arms[2].transform
				scene.pose(.94)
				_check(not before.is_equal_approx(stage._crowd[0]._arms[2].transform),"Audience applauds")
		elif scene._cafe:
			_check(scene._cafe._room.drinks.size()==2,"Two guests at the table")
		elif kind=="video":
			_check(scene._office._feed!=null and scene._office._team.size()==1 and scene._office._meters.size()==5,
				"Only the founder joins the call")
		else:
			var office := scene._office
			_check(office._team.size()==(2 if kind=="office" else 3),"Office roster for "+kind)
			_check(office._team[0].get_meta("name")==("Matteo" if kind=="office" else "Ana"),"Office cast")
			if kind=="check":
				var palm := office._founder._palms[1]
				var wrist := office._team[0]._arms[5]
				_check(palm.global_position.distance_to(wrist.global_position)<.17,"Handshake connects")
				scene.pose(.99)
				_check(palm.global_position.distance_to(wrist.global_position)>.44,"Handshake releases")
		_check(Encounter.Locations.current()==city,"Keep the founder's home")
		_check(data.staff.size()==2,"Keep staff list intact")
	scene.build("office",{"brand":"Starlight","host":"Casey","day":4,"hour":9.})
	_check(scene._office._team.is_empty(),"Solo fund before a first hire")
	view.free()
	if not failures:
		print("Passed investor scenes, handshake, live appearances, pack props and responsive cameras.")
	quit(int(failures>0))
