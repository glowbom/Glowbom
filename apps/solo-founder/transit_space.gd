extends "res://team_room.gd"
## A seat by the window or a short walk outside. Travel uses trip progress, so
## restoring a save, skipping or pausing leaves the scenery in the right place.
const FLOOR := Color("172a30")
const BENCH := Color("206465")
const HANDLE := Color("f4ac44")
const ALLOY := Color("90a7b0")
const FRAME := Color("d7ccb1")
const SPAN := 24.
const Founder := preload("res://founder.gd")
const Routine := preload("res://routine.gd")
const Motion := preload("res://motion.gd")
var camera := Camera3D.new()
var motion := true
var _founder: Founder
var _pose := Routine.new()
var _bridge: Node3D
var _film := ShaderMaterial.new()
var _panorama := Vector3.ZERO
var _distance := 0.
var _trip := 0
var _leg := ""
var _walking := false
var _side := 1.
var _sunset := false
var _night := 0.
var _pan := 0.
var _tilt := 0.
var _zoom := 1.
var _pov := false

func _ready() -> void:
	# Reuse the team's batched geometry and light rig without its office.
	_light()
	sky.shader = preload("res://art/day_sky.gdshader")
	ScenePack.configure_sky(sky)
	_panorama = ScenePack.Locations.framing()
	_sunset = ScenePack.Locations.current()=="sf" and not ScenePack.Locations.sky_path()
	sun.directional_shadow_max_distance = 9.
	_contact.shader = preload("res://art/contact.gdshader")
	add_child(camera)
	camera.current = true
	camera.near = .028
	camera.far = 40.
	get_viewport().size_changed.connect(_frame)
	var grade := ColorRect.new()
	_film.shader = preload("res://art/film.gdshader")
	_film.set_shader_parameter("menu",.04)
	grade.material = _film
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grade)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_frame)

func configure(day: int, founder: String, settings: Dictionary) -> void:
	_trip = day
	_leg = settings.get("leg","")
	_walking = _leg in ["to_cafe","from_cafe"]
	set_meta("passenger",founder)
	set_meta("line",settings.get("name",""))
	_founder = Founder.new()
	_founder.name = "Founder"
	_founder.visible = not _pov
	add_child(_founder)
	_founder._seat.visible = false
	_pose.away = 1.
	_pose.weight = 1.
	_pose.rise = 1. if _walking else 0.
	_pose.walk = _pose.rise
	_pose.yaw = 0. if _walking else PI+.16
	shade(_founder,Vector3.ZERO if _walking else Vector3(0,0,.33),.94,.76)
	if _walking:
		_side = 1. if _leg=="to_cafe" else -1.
		_promenade()
		_bake()
		seek(12.,0.)
		return
	_cabin()
	_bake()
	_glow(Vector3(.48,1.88,1.46))
	for item in settings.get("objects",[]):
		var prop := Kit.mount(self,item.model)
		prop.transform = Kit._pose(item,Kit._vec(item.get("scale",[1,1,1])))
	_bridge = Node3D.new()
	add_child(_bridge)
	var start := get_child_count()
	_viaduct()
	_bake()
	# The whole street moves in one transform. Both ends repeat out of view.
	for batch in get_children().slice(start):
		batch.reparent(_bridge,false)
	seek(7.5,0.)

func _promenade() -> void:
	# Returning to the office puts the row of shopfronts on the other side.
	_rng.seed = 416
	_box(Vector3(0,-.089,0),Vector3(5.4,.12,16.),METAL)
	for row in 32:
		for col in 6:
			var at := Vector3(col-2.75+.5*(row%2),-.016,row*.5-7.75)
			_box(at,Vector3(.993,.032,.494),Color("99654c").lerp(Color("d8ab80"),_rng.randf_range(.18,.72)))
	# Elevated promenade balustrade, with a clear view down the path.
	for i in 16:
		_box(Vector3(_side*2.37,.544,i-7.8),Vector3(.047,1.09,.047),INK)
	for y in [.08,.39,.71,1.06]:
		_box(Vector3(_side*2.37,y,0),Vector3(.027,.025,16.),INK)
		_box(Vector3(0,y,-7.8),Vector3(4.74,.025,.027),INK)
	for i in range(-2,2):
		_box(Vector3(_side*i*1.185,.544,-7.8),Vector3(.047,1.09,.047),INK)
	_box(Vector3(0,1.1,-7.8),Vector3(4.74,.065,.081),LEATHER)
	_box(Vector3(_side*2.37,1.1,0),Vector3(.081,.065,16.),LEATHER)
	# Café tables on the way out. Turn towards the office doors on return.
	if _leg=="to_cafe":
		for i in 2:
			var table := Vector3(i*1.83-.88,0,-6.2)
			shade(self,table,1.6,1.6)
			_round(table+Vector3.UP*.347,.052,.694,INK)
			_round(table+Vector3.UP*.73,.514,.072,LEATHER)
			for z in [-.71,.71]:
				var seat := table+Vector3(0,0,z)
				_round(seat+Vector3.UP*.214,.063,.428,INK)
				_round(seat+Vector3.UP*.435,.249,.067,BENCH)
				for dx in [-.182,.182]:
					_round(seat+Vector3(dx,.654,z*.24),.017,.452,LEATHER)
				_box(seat+Vector3(0,.825,z*.24),Vector3(.411,.111,.035),LEATHER)
	else:
		_box(Vector3(.65,1.44,-6.8),Vector3(3.18,2.88,.23),FLOOR)
		_strip(Vector3(.65,2.326,-6.665),Vector3(2.1,.029,.036))
		for x in [.145,1.155]:
			_box(Vector3(x,1.117,-6.658),Vector3(.989,2.234,.065),METAL)
			_box(Vector3(x,1.22,-6.619),Vector3(.86,1.862,.035),Color("354756"))
			_round(Vector3(lerpf(x,.65,.78),1.075,-6.544),.026,.588,HANDLE)
	for j in 6:
		var base := Vector3(-_side*2.28,0,j*2.6-6.51)
		_box(base+Vector3.UP*1.65,Vector3(.14,3.3,2.6),Color("1e4044"))
		_box(base+Vector3(_side*.089,1.52,0),Vector3(.063,1.72,2.34),Color("36484f"))
		for y in [.66,2.36]:
			_box(base+Vector3(_side*.17,y,0),Vector3(.15,.075,2.41),LEATHER)
			_strip(base+Vector3(_side*.22,y-.056,0),Vector3(.024,.021,2.36))
		for dz in [-1.18,0.,1.18]:
			_box(base+Vector3(_side*.139,1.53,dz),Vector3(.04,1.7,.043),INK)
		# Striped canvas matches the terrace kiosk.
		for i in 12:
			var tint := Color("bc4d34") if i%2==0 else Color("f9e1b6")
			var z := (i-5.5)*2.6/12.
			_part("block",base+Vector3(_side*.755,2.72,z),Vector3(1.52,.038,2.6/12.),tint,Basis(Vector3.BACK,-.27*_side))
			_box(base+Vector3(_side*1.472,2.442,z),Vector3(.041,.174,2.6/12.),tint)
		_tree(base+Vector3(_side*.64,0,1.16))
	for i in 5:
		var base := Vector3(_side*2.,0,4.98-i*2.99)
		_tree(base)
		_round(base+Vector3.UP*1.14,.031,2.28,INK)
		_round(base+Vector3.UP*2.198,.106,.083,INK)
		_part("shade",base+Vector3.UP*2.354,Vector3.ONE*.277,Color("ffe290"))
		_round(base+Vector3.UP*2.476,.127,.039,INK)

func _rail(a: Vector3, b: Vector3, diameter: float, tint: Color) -> void:
	var axis := Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	_part("cylinder",a.lerp(b,.5),Vector3(diameter,a.distance_to(b),diameter),tint,axis)

func _cabin() -> void:
	_box(Vector3(0,-.05,1.4),Vector3(12,.1,3.),FLOOR)
	_box(Vector3(0,2.45,1.4),Vector3(12,.1,3.),FRAME)
	_box(Vector3(0,.411,0),Vector3(12,.822,.16),FLOOR)
	_box(Vector3(0,2.28,0),Vector3(12,.474,.16),FRAME)
	# Soft seat backs with piping, moulded window reveal and rubber gasket.
	for i in range(-6,7):
		var x := i*.51
		_part("cushion",Vector3(x,.432,.373),Vector3(.51,.126,.49),BENCH)
		_part("cushion",Vector3(x,.662,.193),Vector3(.51,.398,.122),BENCH,Basis(Vector3.RIGHT,-.14))
		_rail(Vector3(x-.201,.828,.219),Vector3(x+.201,.828,.219),.009,Color("87afa1"))
		for j in range(-2,3):
			_box(Vector3(x+j*.051,.704,.251),Vector3(.004,.16,.004),Color("286f6a"))
	_box(Vector3(0,.305,.399),Vector3(10,.145,.448),METAL)
	for y in [.836,2.033]:
		_box(Vector3(0,y,.014),Vector3(12,.04,.126),INK)
		_box(Vector3(0,y,.097),Vector3(12,.025,.078),ALLOY)
	_box(Vector3(0,.803,.12),Vector3(12,.067,.157),FRAME)
	_box(Vector3(0,2.113,.112),Vector3(12,.085,.152),FLOOR)
	_strip(Vector3(0,2.085,.198),Vector3(12,.013,.018))
	for i in range(-2,2):
		var x := (i+.5)*2.494
		_box(Vector3(x,1.436,0),Vector3(.218,1.266,.15),INK)
		_box(Vector3(x,1.441,.069),Vector3(.18,1.286,.081),FRAME)
		_box(Vector3(x,1.444,.112),Vector3(.132,1.29,.013),FLOOR)
		for y in [.847,2.016]:
			for side in [-1.,1.]:
				var sign_y := 1. if y<1. else -1.
				_part("block",Vector3(x+side*.123,y+.024*sign_y,.025),Vector3(.14,.05,.063),INK,
					Basis(Vector3.BACK,-sign_y*side*PI*.25))
		_round(Vector3(x,1.19,.666),.022,2.38,HANDLE)
		for y in [.39,.858,1.96,2.31]:
			_round(Vector3(x,y,.666),.028,.057,METAL)
			_round(Vector3(x,y+.016,.666),.029,.009,ALLOY)
		_rail(Vector3(x,.858,.18),Vector3(x,.858,.666),.031,ALLOY)
		_rail(Vector3(x,1.96,.112),Vector3(x,1.96,.666),.028,ALLOY)
	_rail(Vector3(-5,1.96,.666),Vector3(5,1.96,.666),.037,ALLOY)
	for x in [-1.79,-.776,-.429,.779,1.696]:
		_grip(x)
	# Faint reflections of the warm cabin strips on the inside of the glass.
	var sheen := StandardMaterial3D.new()
	sheen.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheen.albedo_color = Color(1.,.93,.77,.14)
	for x in [-.833,.833]:
		for y in [1.881,1.906]:
			var glint := MeshInstance3D.new()
			var face := QuadMesh.new()
			face.size = Vector2(.476,.013)
			glint.mesh = face
			glint.position = Vector3(x,y,.013)
			glint.material_override = sheen
			glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(glint)

func _grip(x: float) -> void:
	_rail(Vector3(x-.034,1.96,.666),Vector3(x+.034,1.96,.666),.054,INK)
	_box(Vector3(x,1.895,.666),Vector3(.045,.137,.021),METAL)
	_rail(Vector3(x,1.876,.666),Vector3(x,1.876,.681),.012,ALLOY)
	# Rounded triangle grip under a leather strap.
	for side in [-1.,1.]:
		_rail(Vector3(x,1.836,.666),Vector3(x+side*.068,1.728,.666),.019,HANDLE)
	for dx in [-.068,.068]:
		_part("leaf",Vector3(x+dx,1.728,.666),Vector3.ONE*.027,HANDLE)
	_rail(Vector3(x-.068,1.728,.666),Vector3(x+.068,1.728,.666),.026,HANDLE)

func _viaduct() -> void:
	# The parapet near the train passes faster than lights across the road.
	_box(Vector3(0,.027,-2.56),Vector3(104,.18,.18),METAL)
	_box(Vector3(0,.396,-2.56),Vector3(104,.054,.089),INK)
	_box(Vector3(0,.429,-2.56),Vector3(104,.012,.089),ALLOY)
	for i in range(-30,31):
		var x := float(i)*1.5
		_box(Vector3(x,.224,-2.56),Vector3(.049,.333,.064),FLOOR)
		_box(Vector3(x,.305,-2.52),Vector3(.079,.038,.011),HANDLE)
	for i in range(-2,3):
		var x := float(i)*SPAN
		for k in [0.,12.]:
			var post := Vector3(x+k,0,-7.2)
			_rail(post-Vector3.UP,post+Vector3.UP*3.41,.117,FLOOR)
			_rail(post+Vector3.UP*3.38,post+Vector3(0,3.68,1.17),.077,FLOOR)
			_box(post+Vector3(0,3.68,1.24),Vector3(.341,.111,.81),METAL)
			_strip(post+Vector3(0,3.618,1.24),Vector3(.303,.033,.75))
		_box(Vector3(x+4.8,1.88,-3.68),Vector3(.159,5.71,.22),FLOOR)
		_box(Vector3(x+4.741,1.88,-3.565),Vector3(.031,5.71,.011),ALLOY)
		_box(Vector3(x+4.8,1.12,-3.521),Vector3(.222,.478,.11),INK)
		_strip(Vector3(x+4.8,1.184,-3.459),Vector3(.086,.087,.023))

func seek(hour: float, progress: float) -> void:
	var daylight := smoothstep(6.19,9.41,hour)*(1.-smoothstep(15.,18.4,hour))
	_night = smoothstep(18.48,20.79,hour)
	var reverse := _leg in ["to_gym","homebound"] if _leg else hour>=14.
	var p := clampf(progress,0.,1.) if motion else .32
	var travel := (.68*p+.32*smoothstep(0.,1.,p))*(1. if reverse else -1.)
	var framing := _panorama
	if _walking:
		_distance = 2.18*p
		framing.y -= .081
	else:
		_distance = travel*19.
		_bridge.position.x = fposmod(_distance+_trip*5.9,SPAN)-SPAN*.5
		framing.x -= travel*.048
	sky.set_shader_parameter("framing",framing)
	sky.set_shader_parameter("daylight",daylight*.94)
	sky.set_shader_parameter("evening",_night)
	sun.position = Vector3(-1.43 if reverse else 2.1,1.09+2.87*daylight,-3.2)
	sun.look_at(Vector3.ZERO)
	sun.light_color = Color("ff9257").lerp(Color(_lighting.sun),daylight).lerp(Color("7294de"),_night)
	sun.light_energy = lerpf(2.,.37,_night)*_lighting.energy
	_film.set_shader_parameter("seconds",p*3.)
	Kit.MovingParts.update(self,p*3.,"idle",p)
	_pose.breath = sin(p*TAU)
	if _walking:
		_founder.position = Vector3(0,0,3.47-_distance)
		_pose.stride = _distance*5.62
		_pose.pose = Motion.sample(Motion.clip("founder.walk"),fposmod(_pose.stride/TAU,1.))
	else:
		# Sit on the integrated bench with wrists on the knees. The rider
		# turns to watch the passing scenery and balances with the tram.
		_founder.position = Vector3(-.51,0,.419)
		_pose.pose = {"head":Vector3(-1.,13.+20.*sin(p*PI),1.),
			"body":Vector3(-4.,5.,1.2*sin(_distance*1.1)),
			"hand_l":Vector3(-.173,.668,-.263),"hand_r":Vector3(.173,.668,-.263),
			"hand_l_rotation":Vector3(-15.,-19.,0.),"hand_r_rotation":Vector3(-15.,19.,0.)}
	_founder.pose_day(_pose)
	_frame()

func zoom(amount: float) -> void:
	_zoom = clampf(_zoom+amount,.68,1.25)
	_frame()

func orbit(delta: Vector2) -> void:
	var ratio := delta/get_viewport().get_visible_rect().size
	_pan = clampf(_pan-ratio.x*1.51,-.46,.46)
	_tilt = clampf(_tilt+ratio.y,-.21,.21)
	_frame()

func next_camera() -> void:
	set_pov(not _pov)

func set_pov(first_person: bool) -> void:
	if _pov!=first_person:
		_pov = first_person
		_center()

func is_pov() -> bool:
	return _pov

func reset() -> void:
	_pov = false
	_center()

func _center() -> void:
	_zoom = 1.
	_tilt = 0.
	_pan = 0.
	if _founder:
		_founder.visible = not _pov
		_frame()

func _follow(portrait: bool) -> void:
	# Keep room for the clock and work controls above and below the actor.
	# Narrow screens place the shot directly behind or across from the rider.
	var target := _founder.position
	var yaw := _pan
	var distance: float
	if _walking:
		target += Vector3(0. if portrait else _side*.234,.864,0)
		distance = 3.01
		yaw += .17*_side
	else:
		target += Vector3(0. if portrait else .342,.744,.27)
		distance = 2.52
		yaw -= .154
	var basis := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-.168+_tilt)
	camera.fov = (56. if portrait else 52.)*_zoom
	camera.transform = Transform3D(basis,target+basis.z*distance)

func _frame() -> void:
	if not _founder:
		return
	var size := get_viewport().get_visible_rect().size
	var portrait := size.aspect()<.8
	if not _pov:
		_follow(portrait)
	elif _walking:
		camera.fov = (62. if portrait else 56.)*_zoom
		camera.position = Vector3(.028*sin(_distance*4.),1.565+.023*cos(_distance*8.),3.47-_distance)
		camera.rotation = Vector3(_tilt-.154,_pan-.068*_side,.003*sin(_distance*4.))
	else:
		camera.fov = (60. if portrait else 52.)*_zoom
		var pan := -.333 if portrait else -.161
		var height := 1.397+.004*sin(_distance*1.9)+.001*sin(_distance*4.67)
		camera.position = Vector3(-.61 if portrait else -.329,height,1.953)
		camera.rotation = Vector3(_tilt-.026,_pan+pan,.002*sin(_distance*.95))
	if _sunset and not _walking:
		# Keep the flare centred on the Bay panorama's sun as the train moves.
		var ray := Vector3(.389,.014,-.921).rotated(Vector3.UP,-_distance*.048/(19.*_panorama.z))
		var source := camera.unproject_position(camera.position+ray*20.)/size
		var margin := minf(minf(source.x,1.-source.x),minf(source.y,1.-source.y))
		_film.set_shader_parameter("source",source)
		_film.set_shader_parameter("glare",.9*(1.-_night)*smoothstep(0.,.14,margin))
