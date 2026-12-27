extends Node3D
## Golden-hour coworking loft. All fittings are built in metres.
const INK := Color("202429")
const METAL := Color("393539")
const BRASS := Color("cc8850")
const LIGHT := Color("ffbf71")
const LEATHER := Color("965131")
const ScenePack := preload("res://scene_pack.gd")
const Kit := preload("res://model_kit.gd")
var _lighting: Dictionary
var _parts := {}
var _contact := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()
var sky := ShaderMaterial.new()
var sun := DirectionalLight3D.new()

func _ready() -> void:
	_rng.seed = 224
	_contact.shader = preload("res://art/contact.gdshader")
	_light()
	if not _replace("office_floor"):
		_floor()
	if not _replace("office_windows"):
		_windows()
	if not _replace("lounge", Vector3(3.22,0,-3.89)):
		_lounge()
	if not _replace("office_bookcase", Vector3(-3.35,0,-4.65)):
		_stacks()
	if _path("office_bookcase")!="none":
		_glow(Vector3(-3.35,1,-4.14))
	_lamp(Vector3(5.,0,-3.89))
	_lamp(Vector3(-1.27,0,-4.47))
	for p in [Vector2(-5.5,-4.48),Vector2(5.53,-4.47),Vector2(-5.92,-.6),Vector2(6.,1.5),Vector2(1.11,-4.6),Vector2(-5.15,3.44)]:
		var base := Vector3(p.x,0,p.y)
		if not _replace("office_plant", base):
			_tree(base)
	_bake()
	ScenePack.add_props(self,"office")

func _path(slot: String) -> String:
	return Kit.path_for(slot)

func _replace(slot: String, anchor := Vector3.ZERO) -> bool:
	var path := _path(slot)
	if not path:
		return false
	# Keep the original slot pivot, including when the scene hides its model.
	if path==Kit.path_for(slot):
		Kit.mount(self,slot).position = anchor
	elif path!="none":
		Kit.mount(self,path,"root",slot).position = anchor
	return true

func _light_settings() -> Dictionary:
	return ScenePack.scene().lighting.office

func _light() -> void:
	_lighting = _light_settings()
	var world := WorldEnvironment.new()
	var env := Environment.new()
	sky.shader = preload("res://art/team_sky.gdshader")
	sky.set_shader_parameter("city",ScenePack.sky_texture())
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(_lighting.ambient)
	env.ambient_light_energy = .57*_lighting.energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	world.environment = env
	add_child(world)
	add_child(sun)
	sun.position = Vector3(4.05,3.1,-5.5)
	sun.look_at(Vector3.ZERO)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 29.
	sun.shadow_bias = .06
	sun.shadow_normal_bias = .88
	sun.shadow_opacity = .89
	sun.light_angular_distance = 2.
	var fill := DirectionalLight3D.new()
	add_child(fill)
	fill.position = Vector3(-2,4,3)
	fill.look_at(Vector3.ZERO)
	fill.light_color = Color("b1d3ff")
	fill.light_energy = .37
	set_dusk(0.)

func set_dusk(dusk: float) -> void:
	sky.set_shader_parameter("dusk",dusk)
	sun.light_color = Color(_lighting.sun).lerp(Color("ff9062"),dusk)
	sun.light_energy = lerpf(1.78,1.22,dusk)*_lighting.energy

func _glow(at: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = LIGHT
	lamp.light_energy = 1.36
	lamp.omni_range = 2.7
	add_child(lamp)

# One MultiMesh per finish, including the leaves and the books.
func _part(shape: String, pos: Vector3, dims: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	if not _parts.has(shape):
		_parts[shape] = []
	_parts[shape].append([Transform3D(basis.scaled_local(dims),pos),tint])

func _box(pos: Vector3, dims: Vector3, tint: Color, yaw := 0.) -> void:
	_part("block",pos,dims,tint,Basis(Vector3.UP,yaw))

func _round(pos: Vector3, radius: float, height: float, tint: Color) -> void:
	_part("cylinder",pos,Vector3(radius*2,height,radius*2),tint)

func _strip(pos: Vector3, dims: Vector3) -> void:
	_part("lit",pos,dims,LIGHT)

func _bake() -> void:
	if _parts.is_empty():
		return
	var ball := SphereMesh.new()
	ball.radial_segments = 10
	ball.rings = 5
	var tube := CylinderMesh.new()
	tube.radial_segments = 24
	tube.height = 1.
	var cube := BoxMesh.new()
	var meshes := {"block":cube,"leaf":ball,"cylinder":tube,"lit":cube,"cushion":_cushion(),"shade":tube}
	for group in _parts:
		var items: Array = _parts[group]
		var batch := MultiMesh.new()
		batch.mesh = meshes[group]
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.instance_count = items.size()
		for i in items.size():
			batch.set_instance_transform(i,items[i][0])
			batch.set_instance_color(i,items[i][1])
		var instance := MultiMeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = .71
		if group in ["lit","shade"]:
			mat.emission_enabled = true
			mat.emission = LIGHT
			mat.emission_energy_multiplier = 1.16 if group=="lit" else .44
		instance.material_override = mat
		instance.multimesh = batch
		add_child(instance)
	_parts.clear()

func shade(parent: Node3D, pos: Vector3, width: float, depth: float) -> void:
	if _path("office_floor")=="none":
		return
	var disc := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width,depth)
	disc.mesh = plane
	disc.material_override = _contact
	disc.position = pos+Vector3.UP*.012
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(disc)

func _floor() -> void:
	var base := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(13.6,14.)
	base.mesh = surface
	base.position.z = 1.6
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://art/team_floor.gdshader")
	finish.set_shader_parameter("grain",preload("res://props/walnut.webp"))
	base.material_override = finish
	add_child(base)

func _windows() -> void:
	# Steel curtain wall wrapping both sides of the corner suite.
	for i in range(-5,6):
		var x := i*1.34
		_box(Vector3(x,2.6,-5.29),Vector3(.065,5.2,.125),INK)
		_box(Vector3(x+.044,2.6,-5.25),Vector3(.012,5.2,.044),BRASS)
	for y in [.11,3.27,4.85]:
		_box(Vector3(0,y,-5.29),Vector3(13.55,.107,.133),INK)
	_box(Vector3(0,.122,-5.17),Vector3(13.57,.244,.26),METAL)
	_strip(Vector3(0,.175,-5.032),Vector3(13.55,.028,.012))
	for side in [-1.,1.]:
		var x: float = side*6.67
		_box(Vector3(x,.156,1.4),Vector3(.28,.312,13.5),METAL)
		for i in 11:
			_box(Vector3(x,2.52,i*1.34-5.28),Vector3(.16,5.04,.073),INK)
		for i in [0.,5.36,10.72]:
			_box(Vector3(x,2.52,i-5.28),Vector3(.42,5.04,.42),Color("a09487"))
			_box(Vector3(x,.09,i-5.28),Vector3(.47,.18,.47),INK)
			_strip(Vector3(x-side*.22,2.52,i-5.28),Vector3(.012,5.04,.038))

# A softly rounded box with a small convex crown on each upholstered face.
func _cushion() -> ArrayMesh:
	var cube := BoxMesh.new()
	cube.subdivide_width = 9
	cube.subdivide_height = 9
	cube.subdivide_depth = 9
	var data := cube.get_mesh_arrays()
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	for i in points.size():
		var v := points[i]
		var center := v.clamp(-.38*Vector3.ONE,.38*Vector3.ONE)
		var n := (v-center).normalized()
		points[i] = center+n*(.136-.163*center.length_squared())
		normals[i] = (n+.23*center).normalized()
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	var pillow := ArrayMesh.new()
	pillow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return pillow

func _lounge() -> void:
	# Rust leather sectional, woven rug, low marble table.
	var center := Vector3(3.22,0,-3.89)
	_box(center,Vector3(3.98,.016,2.16),Color("35464e"))
	for z in [-.97,-.89,.89,.97]:
		_box(center+Vector3(0,.009,z),Vector3(3.97,.002,.015),Color("c49c79"))
	for i in 32:
		_box(center+Vector3(i*.117-1.81,.01,0),Vector3(.02,.002,1.56),Color("41585d") if i%2 else Color("283f48"),.18)
	shade(self,center+Vector3(0,0,-.49),4.8,2.1)
	_box(center+Vector3(0,.21,-.54),Vector3(3.23,.29,.81),Color("512b1c"))
	for i in 4:
		var x := (i-1.5)*.728
		_part("cushion",center+Vector3(x,.387,-.524),Vector3(.739,.178,.754),LEATHER)
		_part("cushion",center+Vector3(x,.655,-.85),Vector3(.731,.597,.261),LEATHER,Basis(Vector3.RIGHT,-.15))
	for side in [-1.,1.]:
		_part("cushion",center+Vector3(side*1.542,.417,-.529),Vector3(.166,.42,.84),LEATHER)
		_part("cushion",center+Vector3(side*1.15,.679,-.545),Vector3(.443,.445,.19),Color("d1aa71") if side>0 else Color("21404a"),Basis.from_euler(Vector3(-.31,-side*.34,side*.23)))
	_round(center+Vector3(0,.197,.39),.264,.38,INK)
	_round(center+Vector3(0,.381,.39),.51,.039,Color("cdc5b8"))
	_box(center+Vector3(0,.42,.37),Vector3(.26,.038,.32),Color("435665"),.39)
	_round(center+Vector3(.266,.471,.32),.052,.133,BRASS)

func _lamp(pos: Vector3) -> void:
	if _path("office_lamp")!="none":
		_glow(pos+Vector3.UP*1.32)
	if _replace("office_lamp", pos):
		return
	_round(pos+Vector3.UP*.03,.22,.06,INK)
	_round(pos+Vector3.UP*.775,.022,1.55,BRASS)
	_part("shade",pos+Vector3.UP*1.53,Vector3(.578,.367,.578),Color("ffe6b4"))
	for h in [1.346,1.716]:
		_round(pos+Vector3.UP*h,.293,.014,BRASS)
	_strip(pos+Vector3.UP*1.338,Vector3(.17,.06,.17))

func _stacks() -> void:
	var center := Vector3(-3.35,0,-4.65)
	var palette := ["434956","ae562f","bca884","766548","275455","1f282e"]
	for i in 4:
		_box(center+Vector3(0,.06+.36*i,0),Vector3(3.44,.044,.48),Color("694333"))
		_strip(center+Vector3(0,.03+.36*i,.204),Vector3(3.37,.015,.022))
	for i in 5:
		_box(center+Vector3(.846*(i-2),.59,0),Vector3(.033,1.165,.48),INK)
	for row in 3:
		for col in 4:
			var x := (col-2)*.846+.06
			for i in _rng.randi_range(4,12):
				var h := _rng.randf_range(.194,.296)
				_box(center+Vector3(x+i*.054,.081+row*.36+h*.5,.025),Vector3(.05,h,.26),Color(palette[_rng.randi()%palette.size()]))

func _tree(base: Vector3) -> void:
	shade(self,base,1.3,1.3)
	_round(base+Vector3.UP*.274,.277,.543,Color("363537"))
	_round(base+Vector3.UP*.505,.287,.036,BRASS)
	_round(base+Vector3.UP*.552,.238,.018,INK)
	for i in 22:
		var angle := i*2.4
		var rise := _rng.randf_range(.62,1.52)
		var tilt := _rng.randf_range(.18,.99)
		var basis := Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,tilt)
		var col := Color("15422f").lerp(Color("94ac55"),_rng.randf()*.81)
		var root := base+Vector3.UP*.535
		_part("leaf",root+basis.y*rise*.5,Vector3(.146,rise,.032),col,basis)
