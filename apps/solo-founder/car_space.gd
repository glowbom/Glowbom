extends "res://team_room.gd"
## A two-seat roadster, facing -Z. The camera follows the driver while the
## road moves underneath. Trip distance drives the tires, scenery and hands.
const Founder := preload("res://founder.gd")
const Routine := preload("res://routine.gd")
const TIRE := Color("11151c")
const CHROME := Color("b4bdc6")
const DASH := Color("202432")
const TRIM := Color("c68145")
const DRIVER := Vector3(-.405,-.033,.127)
const WHEEL := Vector3(-.405,.801,-.367)
const RADIUS := .343
const AXLE := 1.319
const SPAN := 24.
const MARKINGS := Color("ec9c3f")
var camera := Camera3D.new()
var motion := true
var _driver := Founder.new()
var _pose := Routine.new()
var _road := Node3D.new()
var _span := Node3D.new()
var _tires: Array[Node3D] = []
var _steering := Node3D.new()
var _film := ShaderMaterial.new()
var _panorama := Vector3.ZERO
var _leg := ""
var _trip := 0
var _paint: Color
var _distance := 0.
var _first := false
var _pan := 0.
var _tilt := 0.
var _zoom := 1.

func _ready() -> void:
	_contact.shader = preload("res://art/contact.gdshader")
	_light()
	sky.shader = preload("res://art/day_sky.gdshader")
	ScenePack.configure_sky(sky)
	_panorama = ScenePack.Locations.framing()
	sun.directional_shadow_max_distance = 16.
	add_child(camera)
	camera.current = true
	camera.near = .022
	camera.far = 160.
	get_viewport().size_changed.connect(_frame)
	var grade := ColorRect.new()
	_film.shader = preload("res://art/film.gdshader")
	_film.set_shader_parameter("menu",.03)
	grade.material = _film
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grade)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_frame)

func configure(day: int, founder: String, settings: Dictionary) -> void:
	_trip = day
	_leg = settings.get("leg","commute")
	_paint = Color(settings.get("color","#bf3529"))
	set_meta("car",settings.get("name",""))
	_bodywork()
	_cabin()
	for s: float in [-1.,1.]:
		for z: float in [-AXLE,AXLE]:
			_tire(s,z)
	_driver.name = "Founder"
	_driver.set_meta("name",founder)
	add_child(_driver)
	_driver.position = DRIVER
	_driver._seat.hide()
	_pose.away = 1.
	_pose.weight = 1.
	for item: Dictionary in settings.get("objects",[]):
		var prop := Kit.mount(self,item.model)
		prop.transform = Kit._pose(item,Kit._vec(item.get("scale",[1,1,1])))
	add_child(_road)
	_highway()
	_mount(_road)
	add_child(_span)
	if ScenePack.Locations.current()=="sf":
		_bridge()
		_mount(_span)
	reset()
	seek(7.5,0.)

func _mount(parent: Node3D) -> void:
	var start := get_child_count()
	_bake()
	for batch in get_children().slice(start):
		batch.reparent(parent,false)

func _rod(a: Vector3, b: Vector3, diameter: float, tint: Color) -> void:
	_part("cylinder",a.lerp(b,.5),Vector3(diameter,a.distance_to(b),diameter),tint,
		Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func _mesh(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	parent.add_child(node)
	return node

func _lightbar(at: Vector3, dims: Vector3, tint: Color) -> void:
	var bar := BoxMesh.new()
	bar.size = dims
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	_mesh(self,bar,material).position = at

func _clearcoat() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	# Curved panels mirror a slice of the selected city's sky. No extra
	# viewport or reflection probe is needed on mobile and web.
	paint.shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 finish : source_color;
uniform sampler2D city : source_color, filter_linear_mipmap, repeat_disable;
void fragment(){
	vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	float rim = pow(1.-max(dot(VIEW,NORMAL),0.),3.);
	vec2 uv = vec2(.5+ray.x*.46,.55-ray.y*.39);
	vec3 shine = textureLod(city,uv,2.).rgb;
	shine *= smoothstep(-.28,.04,ray.y);
	ALBEDO = finish;
	ROUGHNESS = .24;
	METALLIC = .26;
	EMISSION = shine*(.12+.48*rim)+vec3(.14,.13,.14)*smoothstep(.963,1.,ray.y);
}"""
	paint.set_shader_parameter("finish",_paint)
	paint.set_shader_parameter("city",ScenePack.sky_texture())
	return paint

func _bodywork() -> void:
	# Join transverse profiles along the deck, cutting away the cockpit and
	# tracing circular arches above both axles. Lower sills tuck under the car.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for side: float in [-1.,1.]:
		for i in 161:
			var z := (i-80)*.026
			var fender := absf(absf(z)-AXLE)
			var taper := smoothstep(1.79,2.14,absf(z))
			var bulge := exp(-fender*fender*3.69)
			var half_width := .919+.061*bulge-.155*taper
			var h := .794+.049*smoothstep(.26,1.04,z)-.21*smoothstep(-.76,-2.08,z)
			var lip := h+.061+bulge*.058
			var bottom := .153
			if fender<.38:
				bottom = RADIUS+sqrt(.38*.38-fender*fender)
			var row := [Vector2(0,h+.014),Vector2(.44,h),Vector2(.745,h+.012),
				Vector2(.817,lip-.022),Vector2(.91,lip),Vector2(.971,lip-.016),
				Vector2(1.,lerpf(lip,bottom,.29)),Vector2(.996,lerpf(lip,bottom,.64)),
				Vector2(.949,bottom+.013),Vector2(.873,bottom),Vector2(.69,bottom)]
			for j in row.size():
				var p: Vector2 = row[j]
				mesh.add_vertex(Vector3(side*p.x*half_width,p.y,z))
				if i and j and (j>2 or z<-.69 or z>.49):
					var a := count-row.size()-1
					var b := a+1 if side>0 else count-1
					var c := count-1 if side>0 else a+1
					for index in [a,b,count,count,c,a]:
						mesh.add_index(index)
				count += 1
	mesh.generate_normals()
	_mesh(self,mesh.commit(),_clearcoat())
	_box(Vector3(0,.312,0),Vector3(1.485,.302,4.036),TIRE)
	_box(Vector3(0,.454,-1.916),Vector3(1.594,.244,.29),_paint)
	_box(Vector3(0,.451,-2.079),Vector3(1.514,.267,.055),_paint)
	_box(Vector3(0,.362,-2.113),Vector3(.974,.155,.037),INK)
	_box(Vector3(0,.194,-2.044),Vector3(1.618,.072,.255),TIRE)
	_box(Vector3(0,.498,1.984),Vector3(1.598,.636,.198),_paint)
	_box(Vector3(0,.555,2.081),Vector3(1.555,.584,.058),_paint)
	_box(Vector3(0,.739,2.113),Vector3(1.548,.147,.038),TIRE)
	_lightbar(Vector3(0,.748,2.134),Vector3(1.481,.031,.009),Color("f62b14"))
	_box(Vector3(0,.236,2.048),Vector3(1.628,.139,.184),INK)
	_box(Vector3(0,.87,2.027),Vector3(1.47,.045,.133),INK)
	_box(Vector3(0,.491,2.115),Vector3(.446,.187,.021),TIRE)
	_box(Vector3(0,.491,2.13),Vector3(.378,.135,.013),Color("e1dcc5"))
	var plate := Label3D.new()
	plate.text = "SOLO  01"
	plate.font_size = 72
	plate.pixel_size = .00087
	plate.modulate = INK
	plate.outline_size = 0
	plate.position = Vector3(0,.492,2.14)
	add_child(plate)
	for i in range(-3,4):
		_box(Vector3(i*.142,.177,2.08),Vector3(.017,.11,.234),INK)
	for i in 9:
		_box(Vector3(0,.883,1.142+i*.053),Vector3(.954,.018,.028),INK)
	for s: float in [-1.,1.]:
		_lightbar(Vector3(s*.604,.724,2.138),Vector3(.275,.052,.01),Color("ff5736"))
		_lightbar(Vector3(s*.617,.568,-2.114),Vector3(.266,.053,.009),Color("ecfaff"))
		_rod(Vector3(s*.627,.247,2.02),Vector3(s*.627,.247,2.176),.137,CHROME)
		_rod(Vector3(s*.627,.247,2.16),Vector3(s*.627,.247,2.18),.108,TIRE)
		_box(Vector3(s*.883,.176,0),Vector3(.131,.087,1.962),INK)
		_box(Vector3(s*.633,.397,2.112),Vector3(.202,.061,.012),DASH)
		_lightbar(Vector3(s*.633,.396,2.122),Vector3(.163,.024,.007),Color("b32013"))
		_rod(Vector3(s*.87,.181,-.79),Vector3(s*.87,.181,.79),.028,CHROME)
		_box(Vector3(s*.927,.659,.367),Vector3(.016,.033,.176),CHROME)
		_rod(Vector3(s*.839,.832,-.483),Vector3(s*1.038,.91,-.467),.038,INK)
		_part("cushion",Vector3(s*1.038,.925,-.468),Vector3(.242,.127,.128),_paint)
		_part("cushion",Vector3(s*1.038,.926,-.395),Vector3(.207,.1,.013),CHROME)
	shade(self,Vector3.ZERO,3.24,6.18)

func _tire(s: float, z: float) -> void:
	var tire := Node3D.new()
	add_child(tire)
	tire.position = Vector3(.841*s,RADIUS,z)
	_tires.append(tire)
	shade(self,Vector3(.841*s,0,z),.552,1.12)
	for spec in [[.247,.206,CHROME],[.226,.208,INK],[.061,.235,CHROME],[.044,.238,TIRE]]:
		_rod(Vector3.LEFT*spec[1]*.5,Vector3.RIGHT*spec[1]*.5,2.*spec[0],spec[2])
	for offset in [-.055,0.,.055]:
		var ring := TorusMesh.new()
		ring.inner_radius = .206
		ring.outer_radius = RADIUS
		ring.rings = 44
		ring.ring_segments = 12
		var rubber := StandardMaterial3D.new()
		rubber.albedo_color = TIRE
		var tread := _mesh(tire,ring,rubber)
		tread.rotation.z = PI*.5
		tread.position.x = offset
	for i in 10:
		var axis := Basis(Vector3.RIGHT,i*TAU/10.)
		_part("block",axis*Vector3(s*.11,.141,0),Vector3(.018,.182,.026),CHROME,axis*Basis(Vector3.RIGHT,.132))
	_mount(tire)

func _cabin() -> void:
	_box(Vector3(0,.401,-.09),Vector3(1.382,.073,1.396),DASH)
	_box(Vector3(0,.657,-.647),Vector3(1.494,.316,.276),DASH)
	_box(Vector3(0,.682,-.514),Vector3(1.411,.038,.025),TRIM)
	_box(Vector3(0,.495,-.1),Vector3(.217,.235,1.137),INK)
	_box(Vector3(0,.677,.495),Vector3(1.47,.46,.099),DASH)
	for s: float in [-1.,1.]:
		_box(Vector3(.736*s,.629,-.094),Vector3(.103,.394,1.264),DASH)
		var seat := Vector3(s*.405,.367,.097)
		_part("cushion",seat,Vector3(.504,.119,.527),LEATHER)
		_part("cushion",seat+Vector3(0,.286,.237),Vector3(.493,.628,.136),LEATHER,Basis(Vector3.RIGHT,.12))
		_part("cushion",seat+Vector3(0,.674,.264),Vector3(.256,.223,.129),LEATHER)
		for dx in [-.16,.16]:
			_rod(Vector3(s*.405+dx,.876,.59),Vector3(s*.405+dx,1.143,.59),.043,CHROME)
		_rod(Vector3(s*.405-.16,1.143,.59),Vector3(s*.405+.16,1.143,.59),.048,CHROME)
		_rod(Vector3(s*.763,.804,-.747),Vector3(s*.674,1.362,-.327),.058,DASH)
	_rod(Vector3(-.686,1.361,-.327),Vector3(.686,1.361,-.327),.042,INK)
	var pane := QuadMesh.new()
	pane.size = Vector2(1.404,.706)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(.24,.45,.6,.105)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var screen := _mesh(self,pane,glass)
	screen.position = Vector3(0,1.084,-.536)
	screen.rotation.x = .645
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod(Vector3(0,1.35,-.34),Vector3(0,1.284,-.31),.012,INK)
	_part("cushion",Vector3(0,1.276,-.307),Vector3(.227,.068,.038),INK)
	var mirror := QuadMesh.new()
	mirror.size = Vector2(.204,.054)
	var finish := StandardMaterial3D.new()
	finish.albedo_texture = ScenePack.sky_texture()
	finish.uv1_scale = Vector3(-.37,.168,1)
	finish.uv1_offset = Vector3(.524,.427,0)
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh(self,mirror,finish).position = Vector3(0,1.276,-.279)
	# Twin analog dials and air vents under the windscreen.
	for s: float in [-1.,1.]:
		_box(Vector3(s*.268,.821,-.692),Vector3(.342,.009,.089),TIRE)
		for i in 6:
			_box(Vector3(s*.268,.825,-.724+.013*i),Vector3(.336,.008,.004),METAL)
	for x in [-.487,-.321]:
		_rod(Vector3(x,.768,-.529),Vector3(x,.768,-.487),.16,TIRE)
		for i in 23:
			var axis := Basis(Vector3.BACK,2.3-i*.211)
			var p := Vector3(x,.768,-.462)
			_part("block",p+axis.y*.062,Vector3(.003,.012,.003),LIGHT if i>18 else CHROME,axis)
		var hub := Vector3(x,.768,-.46)
		_rod(hub,hub+Vector3(.033 if x<-.4 else -.043,.037,.001),.006,Color("ff5936"))
		_rod(hub,hub+Vector3.BACK*.009,.014,CHROME)
	_rod(Vector3(-.405,.733,-.583),WHEEL,.061,TIRE)
	_bake()
	add_child(_steering)
	_steering.position = WHEEL
	var wheel := TorusMesh.new()
	wheel.inner_radius = .163
	wheel.outer_radius = .199
	wheel.rings = 60
	var wrap := StandardMaterial3D.new()
	wrap.albedo_color = TIRE
	_mesh(_steering,wheel,wrap).rotation.x = PI*.5
	for p in [Vector3.LEFT,Vector3.RIGHT,Vector3.DOWN]:
		_rod(Vector3.ZERO,p*.181,.038,DASH)
	_rod(Vector3.FORWARD*.02,Vector3.BACK*.027,.138,INK)
	_mount(_steering)

func _highway() -> void:
	var asphalt := PlaneMesh.new()
	asphalt.size = Vector2(11.92,240)
	var grain := FastNoiseLite.new()
	grain.seed = 35
	grain.frequency = .76
	var source := grain.get_seamless_image(256,256)
	source.generate_mipmaps()
	var surface := ShaderMaterial.new()
	surface.shader = Shader.new()
	surface.shader.code = """
shader_type spatial;
uniform sampler2D grit : filter_linear_mipmap_anisotropic,repeat_enable;
void fragment(){
	vec2 at = UV*vec2(11.92,240.);
	// A 24-metre road repeat must also be seamless in the asphalt.
	float gravel = texture(grit,at*21./24.).r;
	float patch = texture(grit,at/24.).r;
	float track = abs(mod(at.x-5.96+1.88,3.76)-1.88);
	float worn = smoothstep(.08,.5,abs(track-.84));
	ALBEDO = vec3(.238,.239,.269)*(.46+.45*gravel+.31*patch+.14*worn);
	ROUGHNESS = .67+.14*worn;
	SPECULAR = .18;
}"""
	surface.set_shader_parameter("grit",ImageTexture.create_from_image(source))
	_mesh(_road,asphalt,surface).position.y = -.003
	for i in range(-20,20):
		for s: float in [-1.,1.]:
			_box(Vector3(1.88*s,.001,6.*i),Vector3(.105,.006,2.77),Color("d3cfbf"))
			var x := s*5.669
			_box(Vector3(x,.367,6.*i),Vector3(.091,.73,.099),INK)
			_box(Vector3(x-s*.051,.48,6.*i),Vector3(.029,.138,.079),MARKINGS)
			if i%4==0:
				var post := Vector3(x,.04,6.*i)
				_rod(post,post+Vector3.UP*5.12,.118,INK)
				_rod(post+Vector3.UP*5.12,post+Vector3(-1.128*s,5.487,0),.08,INK)
				_box(post+Vector3(-1.33*s,5.493,0),Vector3(.666,.126,.343),INK)
				_strip(post+Vector3(-1.33*s,5.426,0),Vector3(.632,.023,.294))
	for s: float in [-1.,1.]:
		_box(Vector3(5.237*s,.001,0),Vector3(.112,.006,240),MARKINGS if s<0 else CHROME)
		_box(Vector3(5.791*s,.124,0),Vector3(.376,.268,240),Color("69696a"))
		_box(Vector3(5.646*s,.697,0),Vector3(.125,.157,240),CHROME)
		_box(Vector3(5.634*s,.58,0),Vector3(.147,.066,240),CHROME)


# A longer repeat keeps the cable spans and the approach lights in sync.
func _bridge() -> void:
	var tower := Color("984630")
	for span in range(-2,3):
		var z := 72.*span
		for side: float in [-1.,1.]:
			var x := side*6.296
			var foot := Vector3(x,0,z)
			_box(foot+Vector3.UP*3.9,Vector3(.818,12.8,1.15),tower)
			for dx in [-.392,.392]:
				_box(foot+Vector3(dx,3.9,0),Vector3(.129,12.8,1.294),tower)
			var cable := foot+Vector3.UP*10.
			for i in range(1,19):
				var knot := foot+Vector3(0,2.97+7.03*pow((i-9)/9.,2.),i*4.)
				_rod(cable,knot,.151,tower)
				_rod(knot,Vector3(x,0,knot.z),.048,tower)
				cable = knot
		for y in [7.37,9.146]:
			_box(Vector3(0,y,z),Vector3(12.4,.585,.883),tower)
			_box(Vector3(0,y-.306,z),Vector3(12.4,.066,.946),Color("623527"))
			for x in [-3.5,0.,3.5]:
				_strip(Vector3(x,y-.374,z),Vector3(.507,.071,.115))

func _drive(p: float) -> void:
	var angle := .054*sin(p*TAU*1.3)
	_steering.basis = Basis(Vector3.RIGHT,-.27)*Basis(Vector3.BACK,angle)
	for i in 2:
		var side := 2.*i-1.
		var key := "_l" if i==0 else "_r"
		var grip := _steering.transform*Vector3(side*.173,.061,.057)
		_pose.pose["hand"+key] = grip-DRIVER
		_pose.pose["hand"+key+"_rotation"] = Vector3(15.,0.,-side*71.)
		_pose.pose["foot"+key] = Vector3(side*.144,.213,-.594)
	_pose.pose.head = Vector3(5.,angle*35.,0.)
	_driver.pose_day(_pose)
	for palm in _driver._palms:
		for digit in palm.get_children():
			if digit.name.begins_with("Finger"):
				digit.rotation.x = -1.18

func seek(hour: float, progress: float) -> void:
	var p := clampf(progress,0.,1.) if motion else .32
	var daylight := smoothstep(6.19,9.41,hour)*(1.-smoothstep(15.,18.4,hour))
	var night := smoothstep(18.48,20.79,hour)
	var returning := _leg!="commute"
	_distance = (.78*p+.22*smoothstep(0.,1.,p))*(24. if _leg=="to_gym" else 54.)
	_road.position.z = fposmod(_distance+_trip*6.47,SPAN)-.5*SPAN
	_span.position.z = fposmod(_distance+_trip*6.47,3.*SPAN)-1.5*SPAN
	for tire in _tires:
		tire.rotation.x = -_distance/RADIUS
	_drive(p)
	var framing := _panorama
	framing.x += (.036 if returning else -.036)*(p-.5)
	framing.y -= .068
	sky.set_shader_parameter("framing",framing)
	sky.set_shader_parameter("daylight",daylight*.91)
	sky.set_shader_parameter("evening",night)
	sun.position = Vector3(-1.84 if returning else 2.1,1.569+2.87*daylight,-3.2)
	sun.look_at(Vector3.ZERO)
	sun.light_color = Color("ff975c").lerp(Color(_lighting.sun),daylight).lerp(Color("7294de"),night)
	sun.light_energy = lerpf(2.,.37,night)*_lighting.energy
	_film.set_shader_parameter("seconds",p*3.)
	Kit.MovingParts.update(self,p*3.,"idle",p)
	_frame()

func zoom(amount: float) -> void:
	_zoom = clampf(_zoom+amount,.72,1.35)
	_frame()

func orbit(delta: Vector2) -> void:
	var ratio := delta/get_viewport().get_visible_rect().size
	_pan = clampf(_pan-2.62*ratio.x,-.76,.76)
	_tilt = clampf(_tilt+ratio.y,-.18,.32)
	_frame()

func next_camera() -> void:
	set_pov(not _first)

func is_pov() -> bool:
	return _first

func set_pov(first_person: bool) -> void:
	_first = first_person
	_driver._head.visible = not _first
	_pan = 0.
	_tilt = 0.
	_zoom = 1.
	_frame()

func reset() -> void:
	set_pov(false)

func _frame() -> void:
	if not is_inside_tree():
		return
	var aspect := maxf(.4,get_viewport().get_visible_rect().size.aspect())
	var sway := .008*sin(_distance*1.73)
	if _first:
		camera.position = DRIVER+Vector3(0,1.257+sway,-.176)
		camera.rotation = Vector3(-.232+_tilt,-.123+_pan,0)
		camera.fov = clampf((89. if aspect>1. else 109.)*_zoom,63.,125.)
	else:
		var pan := _pan+(-.323 if aspect>1. else -.145)+.027*sin(_distance*.098)
		var tilt := (.176 if aspect>1. else .137)+_tilt
		var center := Vector3(0,.676+sway,-.08)
		camera.fov = 37.
		var distance := .5*_zoom*maxf(3.977/aspect,4.998)/tan(deg_to_rad(camera.fov*.5))
		# Keep the chase camera inside the barriers even on tall phones.
		var limit := asin(minf(1.,5.14/(distance*cos(tilt))))
		var axis := Basis(Vector3.UP,clampf(pan,-limit,limit))*Basis(Vector3.RIGHT,-tilt)
		camera.transform = Transform3D(axis,center+axis.z*distance)
