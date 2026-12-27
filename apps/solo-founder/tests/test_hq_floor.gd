extends SceneTree
## Company branding follows the 3D HQ and respects pack settings.

const Space := preload("res://work_space.gd")
const Config := preload("res://custom_config.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _framing(view: SubViewport, space: Space) -> void:
	var sign := Space.Kit._vec(space._room.settings.sign)
	for size in [Vector2i(1120,720),Vector2i(390,844)]:
		view.size = size
		var bounds := Rect2(0,86,size.x,size.y-170)
		for side in [-1.,1.]:
			for y in [-.65,.65]:
				var corner := sign+Vector3(side*2.56,y,.16)
				_check(bounds.has_point(space.camera.unproject_position(corner)),"Full sign clears the HUD at "+str(size))
		for person in space._team:
			_check(bounds.has_point(space.camera.unproject_position(person._head.global_position)),"Team in frame")
		var frame := space.camera.transform
		space.next_camera()
		_check(not space.camera.transform.is_equal_approx(frame),"Alternate angle")
		space.reset()
		_check(space.camera.transform.is_equal_approx(frame),"Back to company sign")

func _run() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	var space := Space.new()
	view.add_child(space)
	var logo := ImageTexture.create_from_image(Image.create_empty(64,64,false,Image.FORMAT_RGBA8))
	var team := []
	for i in 4:
		team.append({"id":i,"name":"Guest %d"%i})
		if team.size()<2:
			continue
		space.configure("hq","Court Call",team,"work",-1,"Alex",1,null,logo)
		var room := space._room
		_check(room.has_node("CompanyLogo") and room.get_node("CompanyLogo").texture==logo,"Custom wall logo")
		_check(room.find_children("*","Label3D",false,false).any(func(label): return label.text=="Court Call"),"Founder’s company name")
		_check(space._stations.size()==team.size()+1,"Founder and local team have desks")
		_framing(view,space)
	space.configure("hq","Studio",team,"work",-1,"Alex")
	_check(space._room.find_children("*","Label3D",false,false).any(func(label): return label.text=="S"),"Fallback initial")
	var custom := Config.defaults("office").duplicate(true)
	custom.hq.show_sign = false
	custom.hq.show_decor = false
	Config.install({"office":custom},{})
	space.configure("hq","Studio",team,"lunch",-1,"Alex",1,null,logo)
	_check(not space._room.has_node("CompanyLogo") and not space._room.find_children("*","Label3D",false,false),"Sign can be hidden")
	_check(space._room.meal!=null,"Lunch served at HQ")
	space.configure("private","Coworking Space",team,"work",-1,"Alex",1,null,logo)
	_check(not space._room.has_node("CompanyLogo"),"Rental has no company plaque")
	view.free()
	Config.reset()
	if not failures:
		print("Passed headquarters logo, company name, camera, lunch and pack visibility checks.")
	quit(int(failures>0))
