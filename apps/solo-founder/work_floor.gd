extends "res://team_room.gd"
## Fit out the coworking floor with the same windows, furniture and light
## settings as the pack's AI offices. All dimensions are metres.
const UISkin := preload("res://ui_skin.gd")
const Lunch := preload("res://lunch.gd")
const Routine := preload("res://routine.gd")
const TABLE := Vector3(0,0,4.91)
const STOOL := TABLE-Vector3.RIGHT*1.24
const OFFSET := STOOL-Routine.CAFE
var venue: String
var brand: String
var meal: Node3D
var drinks: Array[Node3D] = []
var _fork: Node3D
var _bite: MeshInstance3D

func _floor() -> void:
	# The cafeteria extends past the farthest desk. Allow for the portrait
	# follow camera to look down beyond the stools without exposing the edge.
	var tiles := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(13.6,24.)
	tiles.mesh = surface
	tiles.position.z = 6.6
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://art/team_floor.gdshader")
	finish.set_shader_parameter("grain",preload("res://props/walnut.webp"))
	tiles.material_override = finish
	add_child(tiles)

func _ready() -> void:
	super._ready()
	# A lower viewpoint than the overhead agent office. Use the studio panorama
	# lens to keep the selected city's skyline in the windows.
	sky.shader = preload("res://art/day_sky.gdshader")
	ScenePack.configure_sky(sky)
	var framing := ScenePack.Locations.framing()
	framing.y -= .13
	sky.set_shader_parameter("framing",framing)
	set_hour(12.)
	if venue=="home":
		return
	var suite := venue=="private"
	# Backlit signage, green enamel for the common floor and walnut for the suite.
	var sign := Vector3(-.63,2.109,-4.43)
	var trim := Color("d19349").lerp(Color("74dcca"),(brand.hash()%11)*.1)
	var panel := Color("352726") if suite else Color("103637")
	if suite:
		# Oak battens and black steel rails enclose a smaller office.
		for i in 30:
			var x := sign.x-1.82+i*.125
			_box(Vector3(x,1.92,-4.69),Vector3(.086,3.84,.125),
				Color("834e34").lightened(.13*_rng.randf()))
		for side in [-1.,1.]:
			for i in 5:
				_box(Vector3(side*3.75,1.67,-3.79+1.21*i),Vector3(.078,3.34,.073),INK)
			for h in [.104,1.1,3.31]:
				_box(Vector3(side*3.75,h,-1.37),Vector3(.078,.048,4.91),BRASS if h==1.1 else INK)
			for i in 12:
				_box(Vector3(side*3.75,1.66,-3.77+i*.099),Vector3(.115,3.32,.074),Color("93553c"))
			_tree(Vector3(side*3.19,0,-2.79))
			_strip(Vector3(side*3.74,3.27,-1.36),Vector3(.053,.027,4.81))
		# A wool runner with contrasting selvedges in the meeting area.
		_box(Vector3(0,.003,2.52),Vector3(3.21,.011,1.92),Color("214147"))
		for side in [-1.,1.]:
			for dx in [1.48,1.52]:
				_box(Vector3(side*dx,.01,2.52),Vector3(.012,.002,1.92),trim)
		_glow(sign+Vector3(0,.75,.1))
	else:
		for side in [-1.,1.]:
			_box(sign+Vector3(1.02*side,1.44,0),Vector3(.018,2.31,.018),INK)
			# Paired planters separate booths on the open floor.
			for z in [-1.9,-1.25,-.59]:
				_tree(Vector3(side*3.84,0,z))
			for x in [3.71,4.64,5.57]:
				var anchor := Vector3(x*side,2.45,-1.67)
				_round(anchor+Vector3.UP*1.53,.012,3.,INK)
				_round(anchor,.198,.235,INK)
				_strip(anchor-Vector3.UP*.129,Vector3(.254,.026,.254))
	_box(sign,Vector3(2.68,.691,.069),panel.lerp(trim,.085))
	_box(sign+Vector3(0,-.329,.042),Vector3(2.68,.047,.018),trim)
	_strip(sign+Vector3(0,.317,.039),Vector3(2.62,.01,.009))
	caption(self,brand,sign+Vector3(0,.017,.041),.475,2.36,Color("ffe9cc"))
	_bake()

func set_hour(hour: float) -> void:
	var daylight := smoothstep(6.54,10.34,hour)*(1.-smoothstep(15.,18.4,hour))
	var night := 1.-smoothstep(5.42,7.14,hour)+smoothstep(18.48,20.79,hour)
	var suite := venue=="private"
	sky.set_shader_parameter("daylight",daylight*(.38 if suite else .72))
	sky.set_shader_parameter("evening",night)
	sun.position = Vector3(4.44-3.01*smoothstep(8.,17.,hour),1.93+1.91*daylight,-5.5)
	sun.look_at(Vector3.ZERO)
	sun.light_color = Color("ff9062").lerp(Color(_lighting.sun),daylight).lerp(Color("7294de"),night)
	sun.light_energy = lerpf(1.48 if suite else 1.74,.39,night)*_lighting.energy

static func lunch_seat(index: int, count: int) -> Transform3D:
	var angle := PI*.5+PI*index/maxi(1,count)
	var basis := Basis(Vector3.UP,angle)
	return Transform3D(basis,TABLE+basis.z*1.24)

func cafeteria(day: int, seats: int) -> void:
	shade(self,TABLE,3.,3.)
	_round(TABLE+Vector3.UP*.033,.48,.057,INK)
	_round(TABLE+Vector3.UP*.37,.184,.65,METAL)
	_round(TABLE+Vector3.UP*.63,.195,.052,BRASS)
	_round(TABLE+Vector3.UP*.695,.985,.024,BRASS)
	_round(TABLE+Vector3.UP*.72,.99,.042,Color("664030"))
	var menu := ScenePack.Locations.menu(day)
	var custom := Kit.has_model("meal")
	var dish := "meal" if custom else Lunch.dish(menu.dish)
	for i in range(-1,seats):
		var place := Transform3D(Basis(Vector3.UP,-PI*.5),STOOL) if i<0 else lunch_seat(i,seats)
		var seat := place.origin
		_round(seat+Vector3.UP*.039,.21,.07,INK)
		_round(seat+Vector3.UP*.217,.038,.4,BRASS)
		_round(seat+Vector3.UP*.403,.222,.069,Color("264746"))
		shade(self,seat,.92,.82)
		var plate := place*Vector3(0,.799,-.477)
		_round(plate-Vector3.UP*.052,.183,.011,Color("2d4e54"))
		_round(plate-Vector3.UP*.046,.165,.002,Color("dec7a0"))
		if Kit.path_for(dish)!="none":
			var serving := Kit.mount(self,dish)
			serving.position = plate
			if i<0:
				meal = serving
			else:
				serving.basis = place.basis*Basis(Vector3.UP,PI*.5)
		if Lunch.serves_drink(ScenePack.scene().models):
			var glass := Kit.mount(self,Lunch.drink(menu.drink))
			glass.transform = place.translated_local(Vector3(.206,.747,-.559))
			if i>=0:
				drinks.append(glass)
	# Keep bowls on the placemat. Handheld food follows the founder's grip.
	if not custom and menu.dish in ["horiatiki","soutzoukakia","feijoada","churrasco"] \
			and not preload("res://motion.gd").clip("founder.lunch",day-1):
		_utensil()
	_bake()

func _utensil() -> void:
	_fork = Node3D.new()
	add_child(_fork)
	var fork := preload("res://founder.gd").Form.new()
	fork.tube([Vector3.ZERO,Vector3.BACK*.166],.006,Color.WHITE,8,1.4,.61)
	for i in 4:
		var tine := Vector3((i-1.5)*.006,0,.022)
		fork.tube([Vector3.BACK*.03,tine,tine-Vector3.BACK*.039],.0024,Color.WHITE,6,.55)
	var finish := StandardMaterial3D.new()
	finish.metallic = .5
	fork.bake(_fork,finish,"Fork")
	var food := preload("res://founder.gd").Form.new()
	food.ball(Vector3.ZERO,Vector3(.018,.012,.015),Color.WHITE)
	var sauce := StandardMaterial3D.new()
	sauce.albedo_color = Color("cc5327")
	_bite = food.bake(_fork,sauce,"Bite")
	_fork.transform = Routine.new().fork_pose().translated(OFFSET)

func serve(pose: Routine) -> bool:
	if _fork:
		_fork.transform = pose.fork_pose().translated(OFFSET)
		_bite.visible = not pose.eaten
		return true
	if meal:
		meal.position = pose.plate_position()+OFFSET
		meal.rotation.z = -.124*pose.bite
	return false

static func caption(parent: Node, copy: String, at: Vector3, height: float, width: float, tint: Color) -> void:
	var label := Label3D.new()
	label.font = UISkin.current().body
	label.font_size = 76
	label.modulate = tint
	label.outline_size = 0
	label.pixel_size = minf(height/76.,width/maxf(1.,label.font.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1.,76).x))
	label.position = at
	label.text = copy
	parent.add_child(label)
