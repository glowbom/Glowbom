extends SceneTree
## Exercise local views, the lunch calendar and legacy ZIP precedence.
const Locations := preload("res://locations.gd")
const Config := preload("res://custom_config.gd")
const Scene := preload("res://scene_pack.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Studio := preload("res://studio.gd")
const Company := preload("res://company.gd")
var failures := 0

func _check(ok: bool, reason: String) -> void:
	if not ok:
		printerr("FAIL ",reason)
		failures += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var data := Config.defaults("locations")
	_check(Locations.validate(data,{})=="","Default location data")
	var places := {
		"sf":["burger","burrito","avocado_toast"],
		"drama":["horiatiki","souvlaki","soutzoukakia","bougatsa"],
		"brazil":["churrasco","feijoada","pao_de_queijo"],
		"nyc":["salmon_bagel","pastrami"],"london":["fish_chips","cucumber_sandwich"],
		"stockholm":["swedish_meatballs","cinnamon_bun"],"tokyo":["katsu_sando","onigiri"],
		"singapore":["chicken_rice","kaya_toast"],"sydney":["meat_pie","lamington"],
	}
	var views := []
	for id in places:
		Locations.select(id)
		_check(Locations.current()==id and Locations.title()==data[id].title,"Regional title for "+id)
		var texture := Scene.sky_texture()
		_check(texture and texture.get_width()>=(900 if id in Scene.CITY_SHEETS else 1600) and texture not in views and Scene.sky_texture()==texture,"Distinct wide view for "+id)
		views.append(texture)
		var dishes: Array = places[id]
		for day in range(1,10):
			_check(Locations.menu(day).dish==dishes[(day-1)%dishes.size()],"Calendar for "+id)
	Locations.select("")
	_check(Locations.current()=="sf","Return to automatic")
	_preview()
	for broken in [
		{"default":"invalid"}, {"drama":{"sky":"res://art/bay.png"}},
		{"drama":{"framing":[0,0,0]}}, {"brazil":{"framing":[0,INF,0.3]}},
		{"brazil":{"title":"  "}}, {"sf":{"menu":[]}}, {"sf":{"menu":[null]}},
		{"sf":{"menu":[{"name":"Tea","dish":"burger","drink":"unknown"}]}},
		{"sf":{"menu":[{"name":"Toast","dish":"unknown","drink":"lemonade"}]}},
	]:
		var merged := data.duplicate(true)
		var key: String = broken.keys()[0]
		merged[key] = broken[key] if key=="default" else merged[key].merged(broken[key],true)
		_check(Locations.validate(merged,{})!="","Reject "+str(broken))
	_keyboard()
	_pack()
	Locations.select("")
	Config.reset()
	if not failures:
		print("Passed city views, lunch calendar, validation, ZIP preview and legacy skyline.")
	quit(1 if failures else 0)

func _keyboard() -> void:
	var game := preload("res://main.tscn").instantiate()
	game.store.file_path = "user://locations-test-%d.json"%randi()
	game.sound = false
	game.motion = false
	root.add_child(game)
	game._command("new")
	game._command("locations")
	for i in Locations.IDS.size():
		game._shortcut(KEY_1+i)
		_check(game._preview_place==Locations.IDS[i] and Locations.current()==Locations.IDS[i],"Preview city by number "+str(i+1))
	game._shortcut(KEY_ENTER)
	game._command("policy")
	game._command("start_policy_office")
	game._command("start")
	_check(game.sim.offices.city=="sydney" and game.sim.workforce._book.rate==14,"Settle in Sydney at the quoted rent")
	DirAccess.remove_absolute(game.store.file_path)
	game.free()
	Locations.select("")

func _preview() -> void:
	Locations.select("brazil")
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	root.add_child(viewport)
	var studio := Studio.new()
	viewport.add_child(studio)
	var sim := Company.new()
	studio.show_agents(false,sim.jobs,0)
	var sky := Scene.sky_texture()
	_check(studio.sky.get_shader_parameter("city")==sky,"Studio uses selected panorama")
	_check(studio.agents.room.sky.get_shader_parameter("city")==sky,"Agent offices share the panorama")
	_check(studio.agents._desks[0]._finish.get_shader_parameter("city")==sky,"Desk screens share the panorama")
	_check(studio.sky.get_shader_parameter("framing").is_equal_approx(Locations.framing()),"Use regional framing")
	for size in [Vector2i(1440,900),Vector2i(390,844)]:
		viewport.size = size
		studio.focus("city",sim,false)
		studio._process(0.)
		_check(studio.camera.position.z < -1.2 and studio.sky.get_shader_parameter("city_preview"),"Look past the desk at the city")
		studio.focus("office",sim,false)
		studio._process(0.)
		_check(studio.camera.position.z > 0. and not studio.sky.get_shader_parameter("city_preview"),"Restore the normal camera")
	viewport.free()
	Locations.select("")

func _pack() -> void:
	var photo := Image.create(32,18,false,Image.FORMAT_RGB8).save_png_to_buffer()
	var pack := Pack.new()
	var meal := {"dish":"churrasco","drink":"lemonade","name":"Grill & juice"}
	var files := {
		"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),
		"locations.json":JSON.stringify({"default":"brazil","brazil":{"title":"Mar","sky":"images/sea.png","menu":[meal]}}),
		"images/sea.png":photo,
	}
	var issue := pack.preview(Archive.encode(files))
	_check(issue=="",issue)
	if issue:
		return
	_check(Locations.title()=="Mar" and Locations.menu(7)==meal,"Preview regional override")
	_check(Scene.sky_texture()==Config.image("images/sea.png"),"Custom regional picture")
	pack.accept()
	files["locations.json"] = JSON.stringify({"brazil":{"sky":"images/missing.png"}})
	_check(pack.preview(Archive.encode(files))!="","Reject missing picture")
	_check(Locations.title()=="Mar","Failed preview leaves active city alone")
	files.erase("locations.json")
	files["profile.json"] = JSON.stringify({"location":"Harbor Park"})
	files["scene.json"] = JSON.stringify({"sky":"images/sea.png"})
	_check(pack.preview(Archive.encode(files))=="","Legacy pack")
	_check(Locations.title()=="Harbor Park" and Scene.sky_texture()==Config.image("images/sea.png"),"Legacy location and skyline")
	_check(Locations.framing().is_equal_approx(Vector3(.448,.528,.437)),"Legacy lens")
	Locations.select("drama")
	_check(Locations.title()=="Drama, Greece" and Scene.sky_texture()!=Config.image("images/sea.png"),"Explicit move")
	Locations.select("")
	pack.discard()
	_check(Locations.title()=="Mar" and Locations.menu(1)==meal,"Discard restores accepted pack")
