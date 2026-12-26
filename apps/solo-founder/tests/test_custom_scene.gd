extends SceneTree
## Test the merged scene on a real 3D stage, without a window or user save.
const Config := preload("res://custom_config.gd")
const Pack := preload("res://scene_pack.gd")
const Studio := preload("res://studio.gd")
const Company := preload("res://company.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",reason)

func _validate() -> void:
	var valid := Config.defaults("scene")
	_check(Pack.validate(valid,{})=="","Built-in layout")
	for change in [
		["sky","images/absent.png"], ["founder.hoodie","#ab88zz"], ["lighting.office.sun",null],
		["lighting.studio.energy",NAN], ["lighting.office.energy",2.01], ["desk.cup",[1,0,45]],
		["desk.frame",[0,-.98,true]], ["palms",[[2,-1,INF]]], ["palms",[false]],
		["offices",[[],[],[]]], ["portrait_offices",{}], ["props",[42]],
		["props",[{"shape":"light","room":"studio"}]]
	]:
		var data := valid.duplicate(true)
		var parts: PackedStringArray = change[0].split(".")
		var field := data
		for i in parts.size()-1:
			field = field[parts[i]]
		field[parts[-1]] = change[1]
		_check(Pack.validate(data,{})!="","Reject invalid "+change[0])
	var sample := valid.duplicate(true)
	sample.offices[1][1] = sample.offices[1][0]
	_check(Pack.validate(sample,{})!="","Overlapping stations")
	sample = valid.duplicate(true)
	sample.offices[2][0] = [-.622,1.17,0]
	_check(Pack.validate(sample,{})!="","Blocked meeting spot")
	var block := {"room":"office","shape":"box","position":[3,1,-2],"size":[1,2,1],"color":"#99AABB"}
	for key in ["size","position","color","yaw","metallic","roughness","extra"]:
		var broken := block.duplicate()
		broken[key] = -1
		if key=="yaw":
			broken[key] = 999
		sample = valid.duplicate(true)
		sample.props = [broken]
		_check(Pack.validate(sample,{})!="","Reject bad prop "+key)
	sample.props.resize(33)
	sample.props.fill(block)
	_check(Pack.validate(sample,{})!="","Prop limit")

func _run() -> void:
	_validate()
	var data := Config.defaults("scene").duplicate(true)
	var sky := GradientTexture2D.new()
	var portrait := GradientTexture2D.new()
	var images := {"images/city.jpg":sky,"images/portrait.png":portrait}
	data.sky = "images/city.jpg"
	data.lighting.studio = {"sun":"#ffe0e0","ambient":"#889966","energy":.6}
	data.lighting.office.energy = 1.25
	data.founder = {"hoodie":"#348880","jeans":"#987455"}
	data.desk.frame = [-.53,-.824,14]
	data.palms = []
	data.offices[0][0] = [-3.91,-1.22,-69]
	data.portrait_offices[0].reverse()
	data.props = [
		{"room":"studio","shape":"sphere","position":[1.3,.84,-.54],"size":[.2,.2,.2],"color":"#efdcbc","metallic":.8},
		{"room":"office","shape":"cylinder","position":[5.,.38,1.],"size":[.5,.76,.5],"color":"#416781","yaw":35}
	]
	var issue := Pack.validate(data,images)
	_check(issue.is_empty(),issue)
	Config.install({"scene":data,"profile":{"portrait":"images/portrait.png"}},images)
	var view := SubViewport.new()
	view.size = Vector2i(1200,780)
	view.own_world_3d = true
	root.add_child(view)
	var studio := Studio.new()
	view.add_child(studio)
	var sim := Company.new()
	studio.focus("office",sim,false)
	studio.show_agents(false,sim.jobs,0)
	studio.set_day(12.,"desk",0.)
	studio._process(0.)
	_check(studio.sky.get_shader_parameter("city")==sky,"Studio skyline")
	_check(studio.sun.light_color==Color("ffe0e0") and is_equal_approx(studio.sun.light_energy,1.81*.6),"Daylight")
	_check(studio.person._jersey==Color("348880") and studio.person._denim==Color("987455"),"Outfit")
	var photo := studio.desk.get_node("FounderPortrait") as MeshInstance3D
	_check(photo.material_override.albedo_texture==portrait and photo.position.x<-.5,"Framed portrait")
	var ball := studio.room.get_node("Prop0") as MeshInstance3D
	_check(ball.mesh is SphereMesh and ball.scale.is_equal_approx(Vector3.ONE*.2),"Studio prop")
	var office := studio.agents
	_check(office.room.sky.get_shader_parameter("city")==sky and office._desks[0]._finish.get_shader_parameter("city")==sky,"Office and display skyline")
	_check(is_equal_approx(office.room.sun.light_energy,1.78*1.25),"Office light")
	var pot := office.room.get_node("Prop1") as MeshInstance3D
	_check(pot.mesh is CylinderMesh and is_equal_approx(pot.rotation_degrees.y,35.),"Office prop")
	studio.show_agents(true,sim.jobs,0)
	for mobile in [false,true]:
		var size := Vector2i(390,844) if mobile else Vector2i(1200,780)
		studio.feed.size = size
		office.configure(sim.jobs,0,true)
		office.frame(Vector2(size),65,90)
		var station: Node3D = office._stations[0]
		var rows: Array = data.portrait_offices if mobile else data.offices
		_check(station.name=="Station0" and station.transform.is_equal_approx(Pack.pose(rows[0][0])),"Transformed desk")
		var point := office.camera.unproject_position(station.to_global(Vector3(0,1.13,-.12)))
		_check(office.pick(point)==0,"Click a moved desk")
		office.meet([0,7])
		_check(office._routes.size()==2 and office._routes[0].get_point_position(0).is_equal_approx(station.position),"Walk from moved seat")
		office.animate(7.)
		_check(Rect2(0,0,1,1).has_point(office.meeting_anchor(0)),"Speaker in frame")
		office.animate(7.)
		_check(office.meeting_pair.is_empty() and office._people[0]._body.transform==Transform3D.IDENTITY,"Back at moved desk")
	view.free()
	Config.reset()
	_check(Pack.scene().sky=="" and Pack.sky_texture()!=sky,"Reset restores built-in scene")
	if not errors:
		print("Passed custom scene validation, studio, office, photos, clothing, lighting and custom routes.")
	quit(1 if errors else 0)
