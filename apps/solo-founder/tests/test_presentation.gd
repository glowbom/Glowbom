extends SceneTree
## Stage settings must survive export and reload without changing a company.
const Config := preload("res://custom_config.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Shot := preload("res://acceptance_shot.gd")
const Demo := preload("res://demo_stage.gd")
const Rules := preload("res://presentation_rules.gd")
const IMAGE := "images/venue.png"
var failures := 0

class Presenter:
	var week := 17
	var founder := "Ari"
	var name := "Orbit"
	func program_info() -> Dictionary:
		return {"current":{"name":"Night School","color":"#ffbe72","badge":12}}

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failures += 1

func _run() -> void:
	var source := Config.defaults("presentation")
	_check(Rules.validate(source,{})=="","Built-in staging is valid")
	var candidate := source.duplicate(true)
	candidate.demo.wide.pose.head = "tilt"
	_check(Rules.validate(candidate,{})!="","Reject malformed joint data")
	candidate = source.duplicate(true)
	candidate.photo.lighting.direction = [0,1,0]
	_check(Rules.validate(candidate,{})!="","Reject a light parallel to its up axis")
	candidate = source.duplicate(true)
	candidate.demo.props[0].texture = IMAGE
	_check(Rules.validate(candidate,{})!="","Reject a missing stage texture")

	var image := Image.create_empty(112,64,false,Image.FORMAT_RGB8)
	image.fill(Color("137785"))
	var patch := {"badges":{"12":IMAGE},
		"photo":{"background":IMAGE,"solo":{"camera":[0,1.28,4],"sign":[-.77,1.49,-.9],"pose":{"head":[-6,21,4]}},
			"caption":{"company":"{company} at {program}"}},
		"demo":{"background":IMAGE,"title":"{company} Live","subtitle":"Day {day}",
			"props":[{"shape":"box","size":[6,.1,2],"position":[0,-.05,0],"color":"#cccccc"}]}}
	var files := {"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),
		"presentation.json":JSON.stringify(patch),IMAGE:image.save_png_to_buffer()}
	var pack := Pack.new()
	var error := pack.preview(Archive.encode(files))
	_check(error=="","Import a sparse stage, camera, prop, pose and custom emblem. "+error)
	if error:
		quit(1)
		return
	pack.accept()
	var output := Pack.parse(pack.editable())
	_check(not output.error and output.sections.presentation==Config.section("presentation"),"Round trip the stage ZIP")
	var sim := Presenter.new()
	var photo := {"founder":sim.founder,"program":"Night School","company":sim.name,"venture":2,
		"day":sim.week,"staff":[],"color":"#ffbe72","badge":12}
	var single := Shot.new()
	root.add_child(single)
	single.expose(photo)
	_check(single.get_node("Backdrop").material_override.albedo_texture==Config.image(IMAGE),"Use the ZIP backdrop")
	_check(single.get_node("Sign").position.x<-.76 and single.get_camera_3d().position.z==4.,"Move the camera and plaque")
	_check(single.find_children("*","Label",true,false)[0].text=="ORBIT AT NIGHT SCHOOL","Apply the chosen print caption")
	_check(Shot.filled("{company}",{"company":"{day}","day":5})=="{day}","Player names remain literal")
	photo.staff = [{"id":15,"look":0,"name":"Mira","role":"Designer"}]
	var group := Shot.new()
	root.add_child(group)
	group.expose(photo,true)
	_check(group.get_node("Teammate0").get_meta("name")=="Mira","Look up the wardrobe independently of the staff ID")
	for layout in [[1440,900,965.,0.],[375,650,360.,130.]]:
		var stage := Demo.new()
		stage.size = Vector2(layout[0],layout[1])
		root.add_child(stage)
		stage.open(sim,layout[2],layout[3])
		var room := stage.get_node("DemoRoof") as SubViewport
		_check(room.get_node("Sign").text=="Orbit Live" and room.get_node("Subtitle").text=="Day 17","Fill the rehearsal sign")
		var point := room.get_camera_3d().unproject_position(room.get_node("Founder")._head.global_position)
		_check(Rect2(Vector2.ZERO,Vector2(room.size)).has_point(point),"Frame the founder at both aspect ratios")
		if layout[3]==0.:
			_check(point.x/room.size.x>layout[2]/layout[0],"Keep the founder clear of the desktop panel")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			_check(not room.get_texture().get_image().is_empty(),"Render the custom stage")
		stage.free()
	group.free()
	single.free()
	files.erase(IMAGE)
	_check(pack.preview(Archive.encode(files))!="" and Config.image(IMAGE)!=null,"Missing art cannot replace a working pack")
	Config.reset()
	print("Presentation settings · ",failures," failures")
	quit(int(failures>0))
