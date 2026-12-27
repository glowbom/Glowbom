extends Node3D
## The terrace shares the current city, daily menu and avatar rigs. Every sip
## and gesture can be reconstructed from the outing's clock, including a reload.
const Founder := preload("res://founder.gd")
const Routine := preload("res://routine.gd")
const Office := preload("res://work_space.gd")
const MovingParts := preload("res://moving_parts.gd")
const SEAT := .83
var camera := Camera3D.new()
var motion := true
var _room: Terrace
var _founder: Founder
var _guest: Office.Colleague
var _pose := Routine.new()
var _coffee := false
var _yaw := 0.
var _tilt := 0.
var _zoom := 1.
var _alternate := false

# Use the office renderer's batched primitives and lunch utensils without
# constructing an office, desks, walls, or windows around the terrace.
class Terrace extends "res://work_floor.gd":
	const WOOD := Color("9c5d39")
	const TEAL := Color("16645c")
	const CREAM := Color("f9e1b6")

	func _ready() -> void:
		settings = Rules.room("shared")
		_rng.seed = 441
		_contact.shader = preload("res://art/contact.gdshader")
		_light()
		sky.shader = preload("res://art/day_sky.gdshader")
		ScenePack.configure_sky(sky)
		var framing := ScenePack.Locations.framing()
		framing.y -= .084
		sky.set_shader_parameter("framing",framing)
		_glow(Vector3(-.38,1.98,1.43))

	func arrange(day: int, coffee: bool, pair: bool, decor: Dictionary) -> void:
		# Warm, staggered paving with a continuous grout bed.
		_box(Vector3(0,-.069,2),Vector3(12.,.08,10.),Color("63534b"))
		for row in 20:
			for col in 13:
				_box(Vector3(col-6.+.5*(row%2),-.016,row*.5-2.75),Vector3(.993,.032,.494),
					Color("99654c").lerp(Color("d8ab80"),_rng.randf_range(.18,.72)))
		for i in 11:
			_box(Vector3(i-5.,.54,-2.85),Vector3(.041,1.06,.051),INK)
		for h in [.08,.35,.62,.89,1.05]:
			_box(Vector3(0,h,-2.85),Vector3(11.,.019,.019),INK)
		_box(Vector3(0,1.1,-2.85),Vector3(11.,.06,.075),WOOD)
		_kiosk(decor.get("name","Café"))
		_lights()
		for x in [-3.92,2.14,3.5]:
			_tree(Vector3(x,0,-2.32))
		for x in [-2.76,2.76]:
			var pos := Vector3(x,0,-.43)
			_table(pos,.45)
			for i in 2:
				_chair(pos+Vector3(0,0,.7 if i else -.7),.37 if i else PI-.17)
		_table(Vector3.ZERO,.589)
		_chair(Vector3.LEFT*SEAT,-PI*.5)
		_chair(Vector3.RIGHT*SEAT,PI*.5)
		offset = Vector3.LEFT*SEAT-Routine.CAFE
		_serve(day,coffee,pair)
		_bake()
		for item in decor.get("objects",[]):
			var prop := Kit.mount(self,item.model)
			prop.transform = Kit._pose(item,Kit._vec(item.get("scale",[1,1,1])))

	func _kiosk(title: String) -> void:
		var base := Vector3(-2.88,0,-2.31)
		_box(base+Vector3.UP*1.13,Vector3(1.87,2.26,.48),TEAL.darkened(.58))
		for h in [1.13,1.67]:
			_box(base+Vector3(0,h,.26),Vector3(1.86,.051,.28),WOOD)
			_strip(base+Vector3(0,h-.044,.382),Vector3(1.63,.013,.015))
			for i in 7:
				var cup := base+Vector3(i*.22-.65,h+.085,.31)
				_round(cup,.068,.122,CREAM if i%2 else BRASS)
				_round(cup+Vector3.UP*.043,.075,.015,INK)
		_box(base+Vector3(0,.49,.6),Vector3(1.79,.98,.56),TEAL)
		for i in 28:
			_box(base+Vector3(i*.064-.863,.49,.884),Vector3(.042,.96,.026),TEAL.lightened(.09))
		_box(base+Vector3(0,.99,.59),Vector3(1.93,.077,.71),CREAM)
		_box(base+Vector3(0,2.,.25),Vector3(1.86,.4,.055),TEAL)
		caption(self,title.to_upper(),base+Vector3(0,2.,.287),.206,1.65,CREAM)
		for i in 13:
			var color := Color("bc4d34") if i%2==0 else CREAM
			_part("block",base+Vector3((i-6)*.166,2.35,.48),Vector3(.166,.04,1.37),color,Basis(Vector3.RIGHT,.18))
			_box(base+Vector3((i-6)*.166,2.162,1.143),Vector3(.166,.15,.034),color)

	func _lights() -> void:
		for x in [-3.6,3.6]:
			_round(Vector3(x,1.4,-2.04),.033,2.8,INK)
		var previous := Vector3(-3.6,2.8,-2.04)
		for i in range(1,25):
			var x := i*.3-3.6
			var point := Vector3(x,2.13+.67*pow(x/3.6,2.),-2.04)
			var cord := point-previous
			_part("block",previous+cord*.5,Vector3(cord.length(),.014,.014),INK,
				Basis(Vector3.BACK,atan2(cord.y,cord.x)))
			if i%2:
				_round(point-Vector3.UP*.055,.024,.106,INK)
				_part("shade",point-Vector3.UP*.139,Vector3(.087,.103,.087),Color("ffe290"))
			previous = point

	func _table(at: Vector3, radius: float) -> void:
		shade(self,at,1.61,1.61)
		_round(at+Vector3.UP*.031,.313,.05,INK)
		_round(at+Vector3.UP*.362,.074,.64,INK)
		_round(at+Vector3.UP*.621,.081,.051,BRASS)
		_round(at+Vector3.UP*.688,radius,.056,WOOD)
		_round(at+Vector3.UP*.713,radius+.005,.013,BRASS)
		_round(at+Vector3.UP*.732,radius,.023,Color("b07d53"))
		# A low succulent leaves a clear line of sight between the two faces.
		var pot := at+Vector3(0,.749,-radius*.56)
		_round(pot+Vector3.UP*.06,.063,.12,TEAL)
		_round(pot+Vector3.UP*.11,.069,.015,BRASS)
		for i in 13:
			var axis := Basis(Vector3.UP,i*2.4)*Basis(Vector3.RIGHT,i*.102)
			_part("leaf",pot+Vector3.UP*.11+axis.y*.062,Vector3(.04,.142,.015),
				Color("346742").lerp(Color("a5b763"),i/14.),axis)

	func _chair(at: Vector3, yaw: float) -> void:
		var facing := Basis(Vector3.UP,yaw)
		shade(self,at,.87,.85)
		for x in [-.164,.164]:
			for z in [-.154,.154]:
				var h := .91 if z>0 else .44
				_round(at+facing*Vector3(x,h*.5,z),.018,h,WOOD)
		_round(at+Vector3.UP*.404,.231,.044,WOOD)
		_round(at+Vector3.UP*.441,.215,.047,TEAL)
		for h in [.773,.873]:
			_box(at+facing*Vector3(0,h,.188),Vector3(.453,.084,.055),WOOD,yaw)

	func _serve(day: int, coffee: bool, pair: bool) -> void:
		var menu := ScenePack.Locations.menu(day)
		var drink := "freddo_espresso" if ScenePack.Locations.current()=="drama" else "cold_brew"
		var dish := "meal" if Kit.has_model("meal") else Lunch.dish(menu.dish)
		for i in (2 if pair else 1):
			var sign_x := -1. if i==0 else 1.
			var place := Transform3D(Basis(Vector3.UP,sign_x*PI*.5),Vector3.RIGHT*SEAT*sign_x)
			if coffee or Lunch.serves_drink(ScenePack.scene().models):
				var glass := Kit.mount(self,Lunch.drink(drink if coffee else menu.drink))
				glass.transform = place.translated_local(Vector3(.206,.747,-.559))
				drinks.append(glass)
			if not coffee:
				var plate := place*Vector3(0,.799,-.477)
				_round(plate-Vector3.UP*.052,.18,.007,TEAL)
				_round(plate-Vector3.UP*.047,.168,.003,CREAM)
				if Kit.path_for(dish)!="none":
					var serving := Kit.mount(self,dish)
					serving.position = plate
					if i==0:
						meal = serving
					else:
						serving.rotation.y = PI
		if coffee:
			# Notebook and pencil between the drinks.
			_box(Vector3(0,.75,.08),Vector3(.223,.012,.25),TEAL,.12)
			_box(Vector3(0,.76,.08),Vector3(.213,.01,.242),CREAM,.12)
			_box(Vector3(.021,.771,.07),Vector3(.014,.012,.167),WOOD,.58)
		elif dish!="meal" and menu.dish in ["horiatiki","soutzoukakia","feijoada","churrasco"] \
				and not preload("res://motion.gd").clip("founder.lunch",day-1):
			_utensil()

func _ready() -> void:
	add_child(camera)
	camera.near = .04
	camera.current = true
	get_viewport().size_changed.connect(_frame)
	var grade := ColorRect.new()
	var film := ShaderMaterial.new()
	film.shader = preload("res://art/film.gdshader")
	film.set_shader_parameter("menu",.075)
	grade.material = film
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grade)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_frame)

func configure(day: int, founder: String, guest: Dictionary, coffee: bool, settings: Dictionary) -> void:
	if _room:
		_room.free()
	_guest = null
	_coffee = coffee
	_pose = Routine.new()
	_pose.workout = day-1
	_room = Terrace.new()
	add_child(_room)
	_room.arrange(day,coffee,not guest.is_empty(),settings)
	_founder = Founder.new()
	_founder.name = "Founder"
	_founder.set_meta("name",founder)
	_room.add_child(_founder)
	_founder._seat.visible = false
	_founder.position = _room.offset
	if guest:
		_guest = Office.Colleague.new()
		_room.add_child(_guest)
		_guest.name = "Human%d"%guest.id
		Office.dress(_guest,Office._look(guest),true,false,"",guest.get("city","sf"))
		_guest.transform = Transform3D(Basis(Vector3.UP,PI*.5),Vector3.RIGHT*SEAT)
	reset()
	seek(12.,0.)

func seek(hour: float, progress: float) -> void:
	_room.set_hour(hour)
	var p := clampf(progress,0.,1.)
	var t := p*TAU
	var beat := sin(t*5.)
	var talk := smoothstep(-.18,.18,sin(t*1.7))
	_pose.sample("lunch",.397+.206*fposmod(p*2.,1.))
	if _coffee:
		# Match the seated lunch pose but trade turns talking and sipping.
		var sip := smoothstep(.3,.92,-sin(t*1.7))
		var cup := Vector3(.206,.747,-.559).lerp(Vector3(.012,.962,-.321),sip)
		var place := Transform3D(Basis(Vector3.UP,-PI*.5),Vector3.LEFT*SEAT)
		_room.drinks[0].transform = place.translated_local(cup)
		_pose.bite = 0.
		_pose.reach = 0.
		_pose.weight = 1.
		_pose.pose = {
			"head":Vector3(4.+beat*4.,3.*sin(t*2.),1.),
			"hand_r":cup+Vector3(.065,.082,.056),
			"hand_r_rotation":Vector3(-6.,30.,-75.),
			"hand_l":Vector3(-.14,.806,-.413).lerp(Vector3(-.18,1.+.078*beat,-.387),talk),
			"hand_l_rotation":Vector3(0.,-14.,-50.*talk)
		}
	_founder.pose_day(_pose,false if _coffee else _room.serve(_pose))
	if _guest:
		_guest.meeting_pose(Transform3D.IDENTITY,0.,0.,0.,1.,1.-talk)
		_guest.animate(t,"idle",true)
		_guest._head.rotation.y += .39
		var cup: Node3D = _room.drinks[1] if _room.drinks.size()>1 else null
		_guest.drink(cup,_guest.transform,smoothstep(.28,.95,sin(t*1.7)) if cup else 0.)
	MovingParts.update(_room,t if motion else 0.,"meeting" if _coffee else "lunch",p)

func orbit(delta: Vector2) -> void:
	var relative := delta/get_viewport().get_visible_rect().size
	_yaw = clampf(_yaw-1.9*relative.x,-1.1,1.1)
	_tilt = clampf(_tilt+relative.y,-.13,.61)
	_frame()

func zoom(amount: float) -> void:
	_zoom = clampf(_zoom+amount,.64,1.5)
	_frame()

func reset() -> void:
	_alternate = false
	_reset_view()

func next_camera() -> void:
	_alternate = not _alternate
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
	var subject := Vector3(0. if _guest else -.28,.94,0)
	var pan := (.37 if _alternate else .21) + _yaw
	var tilt := (.42 if _alternate else .15) + _tilt
	var axis := Basis(Vector3.UP,pan)*Basis(Vector3.RIGHT,-tilt)
	camera.fov = 38.
	var span := maxf(2.32,(2.95 if _guest else 2.38)/aspect)
	var distance := .5*span*_zoom/tan(deg_to_rad(camera.fov*.5))
	camera.transform = Transform3D(axis,subject+axis.z*distance)
