extends Node3D
## A company toast. Guests come from the booked roster and the scene can
## be reconstructed at any saved minute, including before or after the toast.
const Founder := preload("res://founder.gd")
const Routine := preload("res://routine.gd")
const Office := preload("res://work_space.gd")
const MovingParts := preload("res://moving_parts.gd")
var motion := true
var camera := Camera3D.new()
var _room: Venue
var _founder: Founder
var _pose := Routine.new()
var _team: Array[Office.Colleague] = []
var _cup := Node3D.new()
var _confetti := MultiMeshInstance3D.new()
var _island := false
var _yaw := 0.
var _tilt := 0.
var _zoom := 1.
var _angle := 0

class Venue extends "res://work_floor.gd":
	const CREAM := Color("ffe8be")
	const OAK := Color("95502a")
	const JADE := Color("09595d")
	const SKY := preload("res://art/island_sky.gdshader")
	var island := false
	var halos: Array[Transform3D] = []

	func _ready() -> void:
		settings = Rules.room("shared")
		_rng.seed = 491
		_contact.shader = preload("res://art/contact.gdshader")
		_light()
		if island:
			sky.shader = SKY
			sun.light_energy = 2.26*_lighting.energy
			sun.light_color = Color("ffcc8b")
			sun.position = Vector3(4.2,3.9,-4.8)
		else:
			sky.shader = preload("res://art/day_sky.gdshader")
			ScenePack.configure_sky(sky)
			var lens := ScenePack.Locations.framing()
			lens.y -= .068
			sky.set_shader_parameter("framing",lens)
			sky.set_shader_parameter("evening",.91)
			sun.light_color = Color("a4baff")
			sun.light_energy = .91*_lighting.energy
			sun.position = Vector3(5.85,2.96,-4.93)
		sun.look_at(Vector3.ZERO)

	func arrange(data: Dictionary) -> void:
		# A planked boardwalk at the water's edge or dark slate pavers.
		if island:
			var deck := MeshInstance3D.new()
			var floor_mesh := PlaneMesh.new()
			floor_mesh.size = Vector2(12.,11.)
			deck.mesh = floor_mesh
			deck.position.z = 3.64
			var grain := ShaderMaterial.new()
			grain.shader = preload("res://art/team_floor.gdshader")
			grain.set_shader_parameter("grain",preload("res://props/walnut.webp"))
			deck.material_override = grain
			add_child(deck)
			_beach()
		else:
			_box(Vector3(0,-.055,2.),Vector3(13.,.07,12.),INK)
			for z in 22:
				for x in 12:
					var p := Vector3(x-5.75+.5*(z%2),-.016,z*.5-3.75)
					_box(p,Vector3(.996,.032,.496),Color("393445").lightened(_rng.randf()*.08))
			_rooftop(data.company)
		_table(data.company if island else data.get("occasion",data.company))
		_bake()
		_bulbs()
		for item in data.get("objects",[]):
			var prop := Kit.mount(self,item.model)
			prop.transform = Kit._pose(item,Kit._vec(item.get("scale",[1,1,1])))

	func _table(inscription: String) -> void:
		var base := Vector3(0,0,.42)
		shade(self,base,1.23,1.1)
		_round(base+Vector3.UP*.042,.296,.069,INK)
		_round(base+Vector3.UP*.445,.062,.81,BRASS)
		_round(base+Vector3.UP*.834,.432,.064,OAK)
		_round(base+Vector3.UP*.851,.443,.022,BRASS)
		_round(base+Vector3.UP*.881,.425,.027,Color("a76537") if island else Color("363248"))
		# A brass-framed event plaque marks the actual release or sales milestone.
		var plaque := base+Vector3(0,.763,.426)
		_box(plaque,Vector3(.727,.202,.018),BRASS)
		_box(plaque+Vector3.BACK*.012,Vector3(.712,.188,.016),JADE.darkened(.44) if island else INK)
		caption(self,inscription,plaque+Vector3.BACK*.024,.107,.628,CREAM)
		_round(base+Vector3.UP*.955,.043,.121,CREAM)
		_flame(base+Vector3.UP*1.036,.036)
		for i in 3:
			var cup := base+Vector3(.233,.895,0).rotated(Vector3.UP,i*2.23-.38)
			_round(cup,.064,.005,JADE if island else BRASS)
			_round(cup+Vector3.UP*.077,.043,.146,Color("de6937") if i==1 else Color("ffa744"))
			_round(cup+Vector3.UP*.146,.046,.011,CREAM)
			_part("cylinder",cup+Vector3(.021,.19,0),Vector3(.009,.151,.009),JADE,Basis(Vector3.BACK,-.35))
			_part("cylinder",cup+Vector3(-.042,.15,0),Vector3(.057,.012,.057),Color("c5d355"),Basis(Vector3.RIGHT,1.27))

	func _spot(at: Vector3, tint: Color, energy: float, radius: float) -> void:
		var lamp := OmniLight3D.new()
		lamp.position = at
		lamp.light_color = tint
		lamp.light_energy = energy
		lamp.omni_range = radius
		add_child(lamp)

	func _flame(at: Vector3, radius: float) -> void:
		_part("shade",at,Vector3(radius,radius*1.39,radius),CREAM)
		halos.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*radius*6.),at))

	func _bulbs() -> void:
		var batch := MultiMesh.new()
		batch.mesh = QuadMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.instance_count = halos.size()
		for i in halos.size():
			batch.set_instance_transform(i,halos[i])
		var flares := MultiMeshInstance3D.new()
		flares.multimesh = batch
		flares.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow := ShaderMaterial.new()
		glow.shader = preload("res://art/lantern.gdshader")
		flares.material_override = glow
		add_child(flares)

	func _line(a: Vector3, b: Vector3, thickness: float, color: Color, shape := "block") -> void:
		var edge := b-a
		var axis := Basis(Quaternion(Vector3.UP,edge.normalized()))
		_part(shape,(a+b)*.5,Vector3(thickness,edge.length(),thickness),color,axis)

	func _garland(a: Vector3, b: Vector3, droop: float, count: int) -> void:
		var last := a
		for i in range(1,count+1):
			var t := float(i)/count
			var knot := a.lerp(b,t)-Vector3.UP*(4.*droop*t*(1.-t))
			_line(last,knot,.013,INK)
			_round(knot-Vector3.UP*.045,.017,.09,INK)
			_flame(knot-Vector3.UP*.121,.061)
			last = knot

	func _rooftop(company: String) -> void:
		var base := Vector3(-2.57,0,-2.91)
		# Walnut bar with uplighting reflected off the brass rails and labels.
		_box(base+Vector3.UP*1.4,Vector3(2.69,2.8,.36),Color("271c31"))
		for i in 33:
			_box(base+Vector3((i-16)*.081,1.4,.194),Vector3(.049,2.77,.042),OAK)
		for j in 3:
			var shelf := base+Vector3(0,.931+j*.396,.329)
			_box(shelf,Vector3(2.66,.049,.24),BRASS)
			_strip(shelf+Vector3.UP*.034,Vector3(2.56,.023,.104))
			for i in 14:
				var p := shelf+Vector3((i-6.5)*.174,.029,.003)
				var h := _rng.randf_range(.124,.199)
				var bottle: Color = [Color("196957"),Color("db632c"),Color("1b8794"),Color("d4a754")][_rng.randi_range(0,3)]
				_round(p+Vector3.UP*h*.5,.054,h,bottle)
				_round(p+Vector3.UP*(h+.046),.024,.093,bottle)
				_round(p+Vector3.UP*(h+.094),.027,.018,INK)
				_round(p+Vector3.UP*(h*.6),.055,.06,CREAM)
		_box(base+Vector3(0,.479,1.06),Vector3(2.81,.958,.588),Color("20203b"))
		for i in 41:
			_box(base+Vector3((i-20)*.068,.492,1.365),Vector3(.044,.86,.04),Color("673543"))
		_box(base+Vector3(0,.998,1.06),Vector3(2.97,.087,.695),Color("9e7360"))
		_strip(base+Vector3(0,.939,1.388),Vector3(2.79,.034,.033))
		_line(base+Vector3(-1.4,.18,1.57),base+Vector3(1.4,.18,1.57),.036,BRASS)
		for x in [-.936,0.,.936]:
			var foot := base+Vector3(x,0,1.91)
			_round(foot+Vector3.UP*.035,.223,.04,INK)
			_round(foot+Vector3.UP*.351,.032,.66,BRASS)
			_round(foot+Vector3.UP*.658,.194,.083,JADE)
			shade(self,foot,.77,.74)
		_box(base+Vector3(0,2.37,.263),Vector3(2.57,.54,.097),Color("201c3c"))
		caption(self,company.to_upper(),base+Vector3(0,2.38,.325),.36,2.21,Color("ffcbda"))
		for h in [2.125,2.616]:
			_strip(base+Vector3(0,h,.331),Vector3(2.54,.016,.018))
		_spot(base+Vector3(0,2.,1.),Color("ff4a96"),2.26,3.)
		_spot(Vector3(-1.73,2.31,1.),Color("ff9679"),1.73,4.9)
		_spot(Vector3(1.96,1.93,-.08),Color("51cdff"),1.75,3.69)
		_glow(Vector3(0,1.61,1.53))
		for i in range(-5,6):
			_box(Vector3(i, .534,-3.32),Vector3(.035,1.068,.035),INK)
		for h in [.093,.42,.76,1.056]:
			_box(Vector3(0,h,-3.32),Vector3(11.,.023,.029),INK)
		_strip(Vector3(0,.075,-3.296),Vector3(11.,.028,.03))
		for x in [-4.,.58,4.]:
			_round(Vector3(x,1.475,-3.),.027,2.95,INK)
		_garland(Vector3(-4.,2.94,-3.),Vector3(4.,2.94,-3.),.834,30)
		_garland(Vector3(-4.,3.33,.43),Vector3(.58,2.94,-3.),.371,17)
		_garland(Vector3(4.,3.44,.22),Vector3(.58,2.94,-3.),.993,17)
		for x in [2.27,3.16,4.08]:
			_tree(Vector3(x,0,-2.71))
			var p := Vector3(x,0,-1.94)
			_box(p+Vector3.UP*.24,Vector3(.875,.38,.83),INK)
			_part("cushion",p+Vector3.UP*.46,Vector3(.864,.174,.82),Color("8d3953"))
			_part("cushion",p+Vector3(0,.758,-.349),Vector3(.867,.606,.189),Color("873049"),Basis(Vector3.RIGHT,-.16))
			_strip(p+Vector3(0,.088,.424),Vector3(.858,.021,.026))

	func _beach() -> void:
		for x in [-1.,1.]:
			_palm(Vector3(2.7*x,0,-1.27),x)
			var stand := Vector3(2.09*x,0,-.79)
			_round(stand+Vector3.UP*.806,.039,1.612,OAK)
			for i in 6:
				_round(stand+Vector3.UP*(1.331+i*.053),.063+i*.008,.048,LEATHER)
			_flame(stand+Vector3.UP*1.648,.111)
			_glow(stand+Vector3.UP*1.72)
			for i in 18:
				var axis := Basis(Vector3.UP,i*2.4)*Basis(Vector3.RIGHT,_rng.randf_range(.2,1.36))
				var tint := Color("104c35").lerp(Color("a1bb43"),_rng.randf()*.85)
				_part("leaf",stand+axis.y*.29,Vector3(.137,.725,.037),tint,axis)
		# A surfboard props against the left palm.
		var board := Vector3(-2.71,.947,-.361)
		var axis := Basis(Vector3.BACK,.222)
		_part("leaf",board,Vector3(.559,2.015,.129),JADE,axis)
		_part("leaf",board+Vector3.BACK*.034,Vector3(.054,1.965,.084),CREAM,axis)
		_spot(Vector3(-.73,2.24,2.24),Color("ffe6b9"),1.8,5.1)

	func _palm(base: Vector3, side: float) -> void:
		var crown := base
		for i in 21:
			var axis := Basis(Vector3.BACK,side*(.12+i*.019))
			var r := .331-i*.008
			_part("cylinder",crown+axis.y*.071,Vector3(r,.149,r),LEATHER.lightened(.13*_rng.randf()),axis)
			_part("cylinder",crown+axis.y*.126,Vector3(r+.006,.02,r+.006),OAK.darkened(.32),axis)
			crown += axis.y*.143
		# Each tapered leaflet follows a curved rib. Bake each crown once.
		var fronds := Founder.Form.new()
		for i in 13:
			var heading := Basis(Vector3.UP,2.4*i)
			var length := _rng.randf_range(1.37,2.12)
			var drop := _rng.randf_range(.53,1.25)
			var last := crown
			for j in range(1,26):
				var t := j/25.
				var point := crown+heading*Vector3(0,1.96*t-(1.35+drop)*t*t,length*t)
				_line(last,point,.024-.019*t,Color("6c8527"))
				var along := (point-last).normalized()
				for s: float in [-1.,1.]:
					var span := (.337+.193*sin(t*PI))*(1.-t*.73)
					var tip := point+heading.x*s*span*.61-Vector3.UP*span*.895+along*span*.83
					var bend := (point+tip)*.5+Vector3.UP*.079
					var green := Color("15492d").lerp(Color("bdd04b"),_rng.randf()*.65)
					var n := along.cross(tip-point).normalized()*s
					var start := fronds.vertices.size()
					for pos in [last,point,bend-along*.036,bend+along*.036,tip]:
						fronds.point(pos,green,n)
					fronds.quad(start,start+1,start+3,start+2)
					fronds.indices.append_array([start+2,start+4,start+3])
				last = point
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		fronds.bake(self,paint,"Canopy")

func _ready() -> void:
	add_child(camera)
	camera.near = .045
	camera.far = 105.
	camera.current = true
	get_viewport().size_changed.connect(_frame)
	var grade := ColorRect.new()
	var film := ShaderMaterial.new()
	film.shader = preload("res://art/film.gdshader")
	film.set_shader_parameter("menu",.085)
	grade.material = film
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grade)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_cup)
	var glass := CylinderMesh.new()
	glass.top_radius = .045
	glass.bottom_radius = .039
	glass.height = .145
	var body := MeshInstance3D.new()
	body.mesh = glass
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("f5ac4f")
	paint.roughness = .28
	body.material_override = paint
	_cup.add_child(body)
	var rim := Founder.Form.new()
	rim.ball(Vector3(0,.073,0),Vector3(.047,.01,.047),Color("fff6dc"))
	rim.tube([Vector3(0,.03,0),Vector3(-.063,.166,.031)],.004,Color("24615b"))
	rim.ball(Vector3(.039,.09,0),Vector3(.031,.031,.006),Color("aedc3e"))
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	rim.bake(_cup,finish,"Garnish")
	var batch := MultiMesh.new()
	batch.mesh = BoxMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.instance_count = 107
	var colors := [Color("ff9d5f"),Color("fbd858"),Color("61fff4"),Color("f738a3")]
	for i in batch.instance_count:
		batch.set_instance_color(i,colors[i%4])
	var foil := StandardMaterial3D.new()
	foil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foil.vertex_color_use_as_albedo = true
	foil.vertex_color_is_srgb = true
	_confetti.material_override = foil
	_confetti.multimesh = batch
	_confetti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_confetti)

func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_frame)

# The necklace follows the torso so it stays in place through applause.
# Custom rigs own their clothing and accessories.
static func _lei(parent: Node3D, collar: Vector3, hue: Color) -> void:
	var flowers := Founder.Form.new()
	for i in 31:
		var angle := i*TAU/31.
		var drape := maxf(cos(angle),0.)
		var center := collar+Vector3(.149*sin(angle),-.207*drape*drape,-.151*cos(angle))
		var tint := hue if i%3 else Color("fff4c9")
		for j in 5:
			var phi := j*TAU/5.+angle
			flowers.ball(center+Vector3(sin(phi),cos(phi),0)*.012,Vector3(.016,.016,.013),tint,6)
		flowers.ball(center-Vector3.BACK*.013,Vector3.ONE*.012,Color("ffb330"),6)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	flowers.bake(parent,material,"Lei")

func configure(day: int, founder: String, data: Dictionary) -> void:
	if _room:
		_room.free()
	_team.clear()
	_island = data.kind=="hawaii"
	_room = Venue.new()
	_room.island = _island
	add_child(_room)
	_room.arrange(data)
	# OfficeNetwork interleaves the roster by branch. Frame its first four.
	var guests: Array = data.guests.slice(0,4)
	_founder = Founder.new()
	_founder.name = "Founder"
	_founder.set_meta("name",founder)
	_room.add_child(_founder)
	_founder._seat.visible = false
	if _island and not _founder._avatar:
		_lei(_founder._body,Vector3(0,1.079,-.114),Color("fb3d63"))
	_pose = Routine.new()
	_pose.workout = day-1
	_pose.away = 1.
	_pose.rise = 1.
	_pose.weight = 1.
	_pose.reach = .72
	_pose.origin = Vector3(-.606,0,-.15)
	_pose.yaw = -2.164
	_room.shade(_room,_pose.origin,.87,.76)
	# Leave room behind the high table for a fifth person.
	var marks := [Vector3(.601,0,-.15),Vector3(-1.258,0,.313),Vector3(1.258,0,.313),Vector3(0,0,-.692)]
	var angles := [2.15,-1.449,1.449,PI-.234]
	if guests.size()==2:
		marks[1] = marks[3]
		angles[1] = angles[3]
	for i in guests.size():
		var person := Office.Colleague.new()
		person.name = "Guest%d"%i
		person.set_meta("name",guests[i].name)
		person.set_meta("city",guests[i].city)
		_room.add_child(person)
		Office.dress(person,int(guests[i].look),true,false,"",guests[i].get("city","sf"))
		if _island and not person._avatar:
			var tint := Color("fa6587") if i%2 else Color("ffb430")
			_lei(person._spine,Vector3(0,person._height-.481,-.095),tint)
		person.position = marks[i]
		person.rotation.y = angles[i]
		_room.shade(_room,person.position,.83,.71)
		_team.append(person)
	reset()
	seek(12.,0.)

# Both hands meet at chest height. Blend through the normal conversation
# pose at either end so a guest never snaps into the applause.
static func _applaud(person: Office.Colleague, amount: float, phase: float) -> void:
	var gap: float = .028+.159*pow(.5+.5*sin(phase),1.5)
	for i in 2:
		var side := 2.*i-1.
		var hand := person._arms[i*3+2]
		var shoulder := person._spine.transform*Vector3(side*person._width*.943,person._height-.532,-.093)
		var wrist := hand.position.lerp(Vector3(gap*side,person._height+.235+.014*cos(phase),-.447),amount)
		var upper := .294 if person._avatar else .285
		var lower := .254 if person._avatar else .252
		var elbow := person._bend(shoulder,wrist,Vector3(.49*side,-1.,.41),upper,lower)
		person._place(person._arms[i*3],shoulder,elbow,upper)
		person._place(person._arms[i*3+1],elbow,wrist,lower)
		hand.position = wrist
		hand.basis = hand.basis.slerp(Basis.from_euler(Vector3(.88,0.,-side*PI*.5)),amount)

func seek(_hour: float, progress: float) -> void:
	var p := clampf(progress,0.,1.) if motion else .41
	var t := p*TAU
	var beat := sin(t*4.4)
	var toast := smoothstep(.19,.375,p)*(1.-smoothstep(.52,.697,p))
	_pose.breath = sin(3.2*t)
	_pose.pose = {
		"head":Vector3(7.+2.6*beat,6.*sin(t*1.76)+8.,1.7),
		"hand_l":Vector3(-.203,1.16,-.355).lerp(Vector3(-.113,1.48+.041*beat,-.439),toast),
		"hand_l_rotation":Vector3(3.,-7.,76.),
		"hand_r":Vector3(.254,.977,-.126).lerp(Vector3(.23,1.231+.087*beat,-.4),.5+.5*cos(t*2.2)),
		"hand_r_rotation":Vector3(-38.,11.,-76.)
	}
	_founder.pose_day(_pose)
	_cup.global_position = _founder._palms[0].global_position+_founder._rig.global_basis*Vector3(.032,.013,-.085)
	for i in _team.size():
		var guest := _team[i]
		var speak := smoothstep(-.04,.74,sin(t*1.8-i*1.94))
		guest.meeting_pose(Transform3D.IDENTITY,1.,0.,0.,1.,maxf(speak,toast*.85))
		guest.animate(t+i*1.36,"idle",false)
		guest._head.rotation.y += -.173 if i==0 else .076
		if toast>0.:
			_applaud(guest,toast,t*14.1+i*1.54)
	if _island:
		_room.sky.set_shader_parameter("tide",t)
	_confetti.visible = not _island and motion and p>=.295 and p<.944
	if _confetti.visible:
		for i in _confetti.multimesh.instance_count:
			var age := (p-.295)*2.4
			var angle := t*8.+i*2.4
			var pos := Vector3(sin(i*21.32)*2.84+cos(angle*.26)*.23,
				3.3+sin(i*245.6)*.68-age*(3.21+.63*sin(i*7.74)),cos(i*4.33)-.34)
			var axis := Basis.from_euler(Vector3(i,angle*.61,angle))
			var dims := Vector3(.018,.048,.003)
			if pos.y<.025:
				pos.y = .009
				axis = Basis(Vector3.UP,i*.53)*Basis(Vector3.RIGHT,PI*.5)
			_confetti.multimesh.set_instance_transform(i,Transform3D(axis.scaled_local(dims),pos))
	MovingParts.update(_room,t,"meeting",p)

func orbit(delta: Vector2) -> void:
	var relative := delta/get_viewport().get_visible_rect().size
	_yaw = clampf(_yaw-1.85*relative.x,-.87,.91)
	_tilt = clampf(_tilt+relative.y,-.135,.64)
	_frame()

func zoom(amount: float) -> void:
	_zoom = clampf(_zoom+amount,.64,1.45)
	_frame()

func reset() -> void:
	_angle = 0
	_reset_view()

func next_camera() -> void:
	_angle = (_angle+1)%3
	_reset_view()

func _reset_view() -> void:
	_zoom = 1.
	_yaw = 0.
	_tilt = 0.
	_frame()

func _frame() -> void:
	if not _room:
		return
	var aspect := maxf(.4,get_viewport().get_visible_rect().size.aspect())
	var close := _angle==1
	var subject := Vector3(0.,1.174,0.)
	if close:
		subject = Vector3(-.114,1.403,.04)
	var pan := (.549 if close else (-.34 if _angle==2 else .028))+_yaw
	var tilt := (.081 if close else (.38 if _angle==2 else .155))+_tilt
	var axis := Basis(Vector3.UP,pan)*Basis(Vector3.RIGHT,-tilt)
	camera.fov = 42.
	var width := 3.62 if _team.size()>2 else 2.88
	var span := maxf(1.63,2.1/aspect) if close else maxf(3.237,width/aspect)
	var distance := .5*span*_zoom/tan(deg_to_rad(camera.fov*.5))
	camera.transform = Transform3D(axis,subject+axis.z*distance)
