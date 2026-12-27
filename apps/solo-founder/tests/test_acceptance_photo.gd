extends SceneTree
## Album replay, team framing, small-screen controls and desk frame lifecycle.
const Album := preload("res://acceptance_photo.gd")
const Desk := preload("res://desk.gd")
const Config := preload("res://custom_config.gd")
const PHOTOS := [
	{"program":"The Academy","color":"#69ACF1","badge":0,"founder":"Alex","company":"Moon","venture":2,"day":9,
	"staff":[{"id":2,"name":"Mara","role":"Engineer"},{"id":1,"name":"Kit","role":"Sales"},
		{"id":0,"name":"Lee","role":"Designer"},{"id":3,"name":"Jo","role":"Consulting"}]},
	{"program":"One Desk Fellowship","color":"#E5BA58","badge":3,"founder":"Alex","company":"Sun","venture":1,"day":3,"staff":[]}
]
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		printerr("FAIL ",reason)
		failures += 1

func _run() -> void:
	var sent := []
	for i in PHOTOS.size():
		if i==1:
			var scene := Config.defaults("scene").duplicate(true)
			scene.models.founder = "models/cat.json"
			Config.install({"scene":scene},{})
		var view := Album.new()
		view.size = Vector2(375,580) if i==0 else Vector2(800,474)
		root.add_child(view)
		view.command.connect(func(id: String): sent.append(id))
		view.open(PHOTOS,i,false)
		var shot := view._shot
		_check(shot.own_world_3d and shot.get_node("Sign").text==PHOTOS[i].program.to_upper(),"Independent stage with the saved sign")
		var camera := shot.get_camera_3d()
		var frame := Rect2(20,50,1400,650)
		_check(frame.has_point(shot.get_node("Badge").position),"Photograph the program badge")
		var founder: Node3D = shot.get_node("Founder")
		_check(frame.has_point(camera.unproject_position(founder._head.global_position)),"Founder centred in photo area")
		_check((founder._avatar!=null)==(i==1),"Apply the current founder model to the print")
		var people := shot.find_children("Teammate*","Node3D",false,false)
		_check(people.size()==PHOTOS[i].staff.size(),"Only the team present on acceptance day")
		for j in people.size():
			var person := people[j]
			_check(person.get_meta("name")==PHOTOS[i].staff[j].name,"Names follow photo order")
			_check(frame.has_point(camera.unproject_position(person.meeting_head())),"Teammate fits above caption")
		var buttons := view.find_children("*","Button",false,false)
		for b in buttons:
			_check(Rect2(Vector2.ZERO,view.size).encloses(b.get_rect()),"Keep all controls on screen")
			for other in buttons:
				_check(b==other or not b.get_rect().intersects(other.get_rect()),"Separate controls")
		_check(view.has_node("photo_save"),"Offer PNG export")
		for id in ["photo_next","photo_previous","back"]:
			view.get_node(id).pressed.emit()
			_check(sent.back()==id,"Emit "+id)
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			var printout := shot.get_texture().get_image()
			_check(printout.get_size()==Album.Shot.PRINT and printout.save_png_to_buffer().size()>4096,"Download the full print")
		view.free()

	Config.reset()
	var desk := Desk.new()
	root.add_child(desk)
	desk.souvenir(PHOTOS[0])
	var frame := desk.get_node("AcceptanceFrame")
	desk.souvenir(PHOTOS[0].duplicate(true))
	_check(desk._souvenir==frame,"Repeated redraws keep the same print")
	desk.souvenir({})
	await process_frame
	_check(not is_instance_valid(frame) and not desk._souvenir,"Remove the keepsake when leaving the save")
	desk.free()
	var custom := Config.defaults("scene").duplicate(true)
	custom.models.frame = "none"
	Config.install({"scene":custom},{})
	desk = Desk.new()
	root.add_child(desk)
	desk.souvenir(PHOTOS[1])
	_check(not desk._souvenir,"A custom scene can hide the desk frame")
	desk.free()
	Config.reset()
	print("Acceptance photo · ",failures," failures")
	quit(int(failures>0))
