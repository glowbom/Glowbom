extends "res://work_floor.gd"
## Podcast booth, fireside chat and build night. The hosts and attendees use
## the existing founder and employee rigs and the selected city's wardrobe.
const Founder := preload("res://founder.gd")
const Office := preload("res://work_space.gd")
const Gathering := preload("res://gathering_space.gd")
const MovingParts := preload("res://moving_parts.gd")
const NAVY := Color("111526")
const OAK := Color("935534")
const CREAM := Color("fff4de")
const ROSE := Color("f55063")
var camera := Camera3D.new()
var _host: Founder
var _guest: Office.Colleague
var _crowd: Array[Office.Colleague] = []
var _routine := Routine.new()
var _accent: Color
var _kind: String
var _meter: MultiMesh
var _mouths: Array[MeshInstance3D] = []
var _guest_mark: Vector3
var _guest_yaw: float

func _ready() -> void:
	settings = Rules.room("shared")
	_rng.seed = 278
	_contact.shader = preload("res://art/contact.gdshader")
	_light()
	sky.shader = preload("res://art/day_sky.gdshader")
	ScenePack.configure_sky(sky)
	sky.set_shader_parameter("evening",.96)
	sun.position = Vector3(2.4,3.6,2.35)
	sun.look_at(Vector3.ZERO)
	sun.light_color = Color("ffce9b")
	sun.light_energy = 1.31*_lighting.energy
	_floor()
	_windows()
	camera.near = .04
	camera.current = true
	add_child(camera)
	var grade := ColorRect.new()
	var film := ShaderMaterial.new()
	film.shader = preload("res://art/film.gdshader")
	film.set_shader_parameter("menu",.06)
	grade.material = film
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grade)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _wash(at: Vector3, tint: Color, power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.omni_range = 3.
	lamp.light_color = tint
	lamp.light_energy = power*_lighting.energy
	add_child(lamp)

func arrange(kind: String, data: Dictionary) -> void:
	_kind = kind
	_accent = data.accent
	_host = Founder.new()
	_host.name = "Founder"
	_host.set_meta("name",data.host)
	add_child(_host)
	_host._seat.visible = false
	_guest = _member(data.guest,data.look)
	_routine.workout = int(data.day)-1
	_routine.away = 1.
	_routine.weight = 1.
	var podcast := kind=="podcast"
	var heading: String = data.get("title","")
	if not heading:
		heading = {"podcast":"Open Mic","salon":"Founder Night","hackathon":"Build Night"}[kind]
	if podcast:
		_studio(heading)
	else:
		_live(heading,data)
	for actor in [_host,_guest]:
		# Keep replacement characters' faces and headwear intact.
		if actor._avatar:
			_mouths.append(null)
			continue
		if podcast:
			_headphones(actor._head)
		var mouth := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = .015
		shape.height = .012
		mouth.mesh = shape
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("592227")
		mouth.material_override = paint
		actor._head.add_child(mouth)
		mouth.position = Vector3(0,-.061,-.099 if actor==_host else -.094)
		_mouths.append(mouth)
	_guest.position = _guest_mark
	_guest.rotation.y = _guest_yaw
	_bake()
	for item in data.get("objects",[]):
		var prop := Kit.mount(self,item.model)
		prop.transform = Kit._pose(item,Kit._vec(item.get("scale",[1,1,1])))

func _member(label: String, look: int, city := "") -> Office.Colleague:
	var member := Office.Colleague.new()
	add_child(member)
	Office.dress(member,posmod(look,4),true,false,"",city if city else ScenePack.Locations.current())
	member.set_meta("name",label)
	return member

func _armchair(pos: Vector3, yaw: float, tint: Color) -> void:
	var axis := Basis(Vector3.UP,yaw)
	shade(self,pos,1.,.88)
	for x in [-.19,.19]:
		for z in [-.16,.16]:
			_round(pos+axis*Vector3(x,.186,z),.022,.372,BRASS)
	_part("cushion",pos+Vector3.UP*.402,Vector3(.594,.132,.549),tint,axis)
	_part("cushion",pos+axis*Vector3(0,.703,.217),Vector3(.613,.642,.174),tint,
		axis*Basis(Vector3.RIGHT,.098))

func _studio(heading: String) -> void:
	_routine.origin = Vector3(-.818,0,0)
	_routine.yaw = -1.84
	_guest_mark = Vector3(.818,0,0)
	_guest_yaw = 1.84
	_box(Vector3(0,1.7,-1.67),Vector3(7.8,3.4,.16),NAVY)
	# Acoustic wood fins alternate with vertical bars of light.
	for i in 69:
		var x := (i-34)*.109
		_box(Vector3(x,1.5,-1.578),Vector3(.065,3.,.064),OAK.darkened(.25+_rng.randf()*.32))
		if i%6==4:
			_strip(Vector3(x+.053,1.5,-1.533),Vector3(.019,2.71,.02))
	_box(Vector3(0,1.44,-1.431),Vector3(1.59,.829,.089),NAVY)
	_box(Vector3(0,1.823,-1.378),Vector3(1.54,.011,.01),ROSE)
	caption(self,heading.to_upper(),Vector3(0,1.583,-1.373),.174,1.455,CREAM)
	_box(Vector3(0,1.178,-1.362),Vector3(.403,.123,.035),Color("bb1826"))
	caption(self,"ON AIR",Vector3(0,1.18,-1.336),.082,.36,Color.WHITE)
	_waveform()
	for s: float in [-1.,1.]:
		_tree(Vector3(s*1.7,0,-1.058))
		_armchair(Vector3(.818*s,0,0),1.84*s,Color("325766"))
		_wash(Vector3(1.133*s,1.42,-1.),ROSE if s<0 else _accent,2.51)
		_mic(s)
	# Studio desk, edge trim and fader console.
	_box(Vector3(0,.367,.063),Vector3(.763,.723,.914),NAVY)
	_box(Vector3(0,.689,.063),Vector3(1.12,.079,1.05),OAK)
	_box(Vector3(0,.741,.063),Vector3(1.12,.026,1.05),Color("513434"))
	_strip(Vector3(0,.71,.594),Vector3(1.1,.009,.016))
	_box(Vector3(0,.78,.355),Vector3(.414,.055,.267),INK)
	for i in 8:
		var x := .047*(i-3.5)
		_box(Vector3(x,.81,.355),Vector3(.008,.009,.182),NAVY)
		_box(Vector3(x,.821,.35+.052*sin(i*2.4)),Vector3(.032,.018,.03),CREAM)
		_box(Vector3(x,.812,.464),Vector3(.026,.008,.022),ROSE if i%2 else _accent)

func _mic(side: float) -> void:
	# Two sprung boom arms are fixed to the far side of the desk.
	var mount := Vector3(side*.183,.76,-.338)
	var joint := Vector3(side*.204,1.11,-.175)
	var tip := Vector3(side*.388,1.093,.05)
	for offset in [-.017,.017]:
		var path := [mount,joint,tip]
		for i in 2:
			var delta: Vector3 = path[i+1]-path[i]
			var axis := Basis(Quaternion(Vector3.UP,delta.normalized()))
			_part("cylinder",path[i]+delta*.5+Vector3(offset,0,0),Vector3(.013,delta.length(),.013),INK,axis)
	for pos in [mount,joint,tip]:
		_part("leaf",pos,Vector3(.052,.052,.052),BRASS)
	var axis := Basis(Vector3.BACK,PI*.46*side)
	_part("cylinder",tip,Vector3(.076,.145,.076),METAL,axis)
	_part("cylinder",tip+Vector3.RIGHT*side*.034,Vector3(.079,.01,.079),_accent,axis)
	_part("leaf",tip+Vector3.RIGHT*side*.08,Vector3(.103,.087,.087),INK)

func _headphones(head: Node3D) -> void:
	var shape := Founder.Form.new()
	var path := PackedVector3Array()
	for i in 25:
		var angle := PI*i/24.
		path.append(Vector3(.11*cos(angle),.011+.151*sin(angle),.009))
	shape.tube(path,.013,NAVY,8,1.,1.33)
	for s: float in [-1.,1.]:
		shape.ball(Vector3(s*.1,0,.01),Vector3(.033,.066,.055),INK)
		shape.ball(Vector3(s*.124,0,.01),Vector3(.019,.057,.046),_accent)
		shape.ball(Vector3(s*.13,0,.01),Vector3(.017,.044,.038),NAVY)
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	shape.bake(head,finish,"Headphones")

func _waveform() -> void:
	var strip := MultiMeshInstance3D.new()
	strip.name = "LiveWave"
	_meter = MultiMesh.new()
	_meter.transform_format = MultiMesh.TRANSFORM_3D
	_meter.mesh = BoxMesh.new()
	_meter.instance_count = 41
	var material := StandardMaterial3D.new()
	material.albedo_color = _accent
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip.material_override = material
	strip.multimesh = _meter
	add_child(strip)

func _live(heading: String, data: Dictionary) -> void:
	var coding := _kind=="hackathon"
	var textile := Color("194049") if coding else Color("672b3e")
	# Set the hosts on a raised platform, with an audience on the floor.
	_box(Vector3(0,.119,-.867),Vector3(6.8,.238,3.51),INK)
	_box(Vector3(0,.253,-.867),Vector3(6.8,.03,3.51),textile)
	_strip(Vector3(0,.21,.893),Vector3(6.75,.026,.013))
	_box(Vector3(0,1.93,-2.472),Vector3(4.66,3.39,.169),NAVY)
	for side: float in [-1.,1.]:
		for i in 9:
			var h := 1.43+.89*cos(i*.73)
			_box(Vector3(side*(1.59+.078*i),.63+h*.5,-2.351),Vector3(.041,h,.048),
				BRASS if i%3 else _accent)
		_tree(Vector3(side*2.12,.268,-1.104))
		_wash(Vector3(side*1.61,1.77,-1.4),_accent if side>0 else ROSE,3.21)
		_strip(Vector3(side*2.347,1.9,-2.421),Vector3(.034,3.31,.047))
	for y in [1.927,2.852]:
		_box(Vector3(0,y,-2.371),Vector3(2.974,.011,.013),_accent)
	caption(self,heading.to_upper(),Vector3(0,2.544,-2.353),.319,2.872,CREAM)
	caption(self,data.brand,Vector3(0,2.174,-2.353),.234,2.45,_accent)
	_routine.origin = Vector3(-.594,.268,-.404)
	_routine.yaw = -2.354
	_routine.rise = 1.
	_guest_mark = Vector3(.594,.268,-.404)
	_guest_yaw = 2.354
	var visiting := ScenePack.Locations.IDS.duplicate()
	visiting.erase(ScenePack.Locations.current())
	for i in 6:
		var side := -1. if i%2==0 else 1.
		var coord := Vector3(side*(.609+.639*floori(i*.5)),0,1.61+.182*(i%3))
		if coding:
			coord.x = side*(.646+.768*floori(i*.5))
			coord.z = 1.78
			_laptop(coord)
		var city: String = visiting[i-4] if i>=4 else ""
		var listener := _member("Attendee %d"%(i+1),i+int(data.look)+1,city)
		listener.position = coord
		listener.rotation.y = 0. if coding else atan2(coord.x,coord.z+.4)
		_armchair(coord,listener.rotation.y,textile)
		_crowd.append(listener)
	if coding:
		for s: float in [-1.,1.]:
			_box(Vector3(1.44*s,.717,1.285),Vector3(2.31,.066,.74),OAK)
			for dx in [-.979,.979]:
				_box(Vector3(1.44*s+dx,.355,1.285),Vector3(.071,.703,.607),INK)
		# A brass trophy waits on the stage between the teams.
		_round(Vector3(0,.549,.077),.218,.56,NAVY)
		_round(Vector3(0,.846,.077),.223,.036,BRASS)
		_round(Vector3(0,.892,.077),.113,.061,INK)
		_round(Vector3(0,.995,.077),.033,.16,BRASS)
		_part("leaf",Vector3(0,1.125,.077),Vector3(.274,.294,.274),BRASS)
		_round(Vector3(0,1.186,.077),.141,.085,BRASS)
	else:
		for x in [-2.93,2.93]:
			_lamp(Vector3(x,.268,-1.84))
		_supper(data.day)

func _supper(day: int) -> void:
	_round(Vector3(0,.681,.137),.065,.825,BRASS)
	_round(Vector3(0,1.113,.137),.39,.041,OAK)
	var menu := ScenePack.Locations.menu(day)
	var dish := "meal" if Kit.has_model("meal") else Lunch.dish(menu.dish)
	for x in [-.181,.181]:
		_round(Vector3(x,1.14,.204),.153,.013,CREAM)
		if Kit.path_for(dish)!="none":
			Kit.mount(self,dish).position = Vector3(x,1.195,.204)
		if Lunch.serves_drink(ScenePack.scene().models):
			var glass := Kit.mount(self,Lunch.drink(menu.drink))
			glass.position = Vector3(x,1.136,-.049)
			drinks.append(glass)

func _laptop(at: Vector3) -> void:
	_box(at+Vector3(0,.764,-.493),Vector3(.399,.023,.257),Color("898993"))
	_box(at+Vector3(0,.777,-.52),Vector3(.378,.006,.136),INK)
	_box(at+Vector3(0,.882,-.61),Vector3(.395,.249,.019),METAL)
	_box(at+Vector3(0,.882,-.597),Vector3(.373,.222,.01),NAVY)
	for i in 11:
		var w := _rng.randf_range(.048,.234)
		_box(at+Vector3(-.169+w*.5+.017*(i%3),.969-.017*i,-.59),
			Vector3(w,.008,.007),[CREAM,_accent,ROSE][i%3])

static func hand(person: Office.Colleague, i: int, wrist: Vector3, rotation: Vector3) -> void:
	var side := 2.*i-1.
	var shoulder := person._spine.transform*Vector3(side*person._width*.943,person._height-.532,-.093)
	var upper := .294 if person._avatar else .285
	var lower := .254 if person._avatar else .252
	var arm := (wrist-shoulder).limit_length(upper+lower-.001)
	var end := shoulder+arm
	var elbow := person._bend(shoulder,end,Vector3(.49*side,-1.,.41),upper,lower)
	person._place(person._arms[i*3],shoulder,elbow,upper)
	person._place(person._arms[i*3+1],elbow,end,lower)
	person._arms[i*3+2].position = end
	person._arms[i*3+2].rotation = rotation

func sample(p: float) -> void:
	var t := p*TAU
	# The guest asks first, the player answers and the guest responds.
	var speaking := smoothstep(.305,.36,p)*(1.-smoothstep(.64,.695,p))
	var beat := sin(t*5.1)
	var podcast := _kind=="podcast"
	var base := .797 if podcast else 1.05
	_routine.breath = sin(t*2.78)
	_routine.pose = {
		"head":Vector3(6.+4.1*beat*speaking,-13.+10.*cos(t*2.),.93),
		"hand_r":Vector3(.185,base,-.379).lerp(Vector3(.208,base+.25+.044*beat,-.344),speaking),
		"hand_r_rotation":Vector3(-5.,4.,-51.*speaking),
		"hand_l":Vector3(-.185,base,-.385).lerp(Vector3(-.224,base+.173+.063*cos(t*4.),-.331),speaking),
		"hand_l_rotation":Vector3(-4.,-2.,41.*speaking)
	}
	_host.pose_day(_routine)
	_guest.meeting_pose(Transform3D.IDENTITY,0. if podcast else 1.,0.,0.,1.,1.-speaking)
	_guest.animate(t,"idle",true)
	_guest._head.rotation.y += .29+.135*cos(t*1.35)
	for i in 2:
		if _mouths[i]:
			var level := speaking if i==0 else 1.-speaking
			_mouths[i].visible = level>.25
			_mouths[i].scale.y = level*(1.+.59*sin(t*29.))
	if podcast:
		hand(_guest,1,Vector3(.145,.797,-.408),Vector3.ZERO)
		hand(_guest,0,Vector3(-.18,.807,-.381).lerp(Vector3(-.18,1.011+.059*beat,-.405),1.-speaking),
			Vector3(0.,0.,1.-speaking))
		for i in _meter.instance_count:
			var height := .013+.159*absf(cos(i*1.67+t*9.)*sin(i*.45-t*6.))
			_meter.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(.022,height,.015)),
				Vector3((i-20.)*.032,1.369,-1.36)))
	else:
		var applause := smoothstep(.713,.81,p)
		for i in _crowd.size():
			var person := _crowd[i]
			var coding := _kind=="hackathon"
			person.animate(t+i,"contract" if coding else "vacant",false)
			person._head.rotation.x += .17 if not coding else .33*applause
			if applause:
				Gathering._applaud(person,applause,t*12.+i*1.43)
	MovingParts.update(self,t,"meeting",p)
	_frame(p)

func _frame(p: float) -> void:
	var aspect := maxf(.43,get_viewport().get_visible_rect().size.aspect())
	var podcast := _kind=="podcast"
	var pan := lerpf(-.283,.262,smoothstep(0.,1.,p))
	var tilt := .119 if podcast else .245
	var center := Vector3(0,1.02,0.) if podcast else Vector3(0,1.48,0.)
	var width := 2.79 if podcast else 4.98
	var height := 1.66 if podcast else 3.371
	var span := maxf(width/aspect,height)*(1.-(.122 if podcast else .113)*sin(p*PI))
	var axis := Basis(Vector3.UP,pan)*Basis(Vector3.RIGHT,-tilt)
	camera.fov = 39.
	camera.transform = Transform3D(axis,center+axis.z*.5*span/tan(deg_to_rad(camera.fov*.5)))
