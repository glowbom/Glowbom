extends Node3D
## High-rise studio, in metres. The back window faces -Z.

const INK := Color("11141a")
const IRON := Color("292a2b")
const BRASS := Color("ba8341")
const WALNUT := Color("674131")
const WOOD := preload("res://props/walnut.webp")
const FrontDoor := preload("res://front_door.gd")
const Routine := preload("res://routine.gd")
const Form := preload("res://founder.gd").Form
const ScenePack := preload("res://scene_pack.gd")
const Kit := preload("res://model_kit.gd")
const Lunch := preload("res://lunch.gd")
const Locations := preload("res://locations.gd")
const Config := preload("res://custom_config.gd")
const Motion := preload("res://motion.gd")
const FORK_BITES := {
	"horiatiki":Color("df4129"), "soutzoukakia":Color("a94721"),
	"feijoada":Color("bb5633"), "churrasco":Color("9a4528"),
}
var front_door := FrontDoor.new()
var _surfaces := {}
var _boxes := {}
var _leds: Array[MeshInstance3D] = []
var _awards: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()
var _lamp := OmniLight3D.new()
var _reading := OmniLight3D.new()
var _meal := Node3D.new()
var _drink: Node3D
var _fork: Node3D
var _resting_fork: Transform3D
var _bite: MeshInstance3D
var _meal_day := 0
var _meal_place := ""
var meal_name := ""
var _contact := ShaderMaterial.new()
var _plate_shade: MeshInstance3D
var _foot_shade: MeshInstance3D
var _occupied := false
var _privacy_label: Label3D
var _privacy_strip: MeshInstance3D
var _privacy_light := OmniLight3D.new()

func _mat(color: Color, metal := 0.0, light := 0.0) -> StandardMaterial3D:
	var key := Vector2i(color.to_rgba32(),int(100*metal+1000*light))
	if _surfaces.has(key):
		return _surfaces[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = .72 - .46*metal
	if color == WALNUT:
		m.albedo_texture = WOOD
		m.albedo_color = Color("d2beb0")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if light > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = light
	_surfaces[key] = m
	return m

func _solid(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = pos
	item.material_override = material
	parent.add_child(item)
	return item

# Batch stationary parts of the room by material.
func _box(pos: Vector3, size: Vector3, color: Color, metal := 0., tilt := 0.) -> void:
	var mat := _mat(color,metal)
	if not _boxes.has(mat):
		_boxes[mat] = []
	_boxes[mat].append(Transform3D(Basis(Vector3.UP,tilt).scaled_local(size),pos))

func _bake() -> void:
	for mat in _boxes:
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = BoxMesh.new()
		instances.instance_count = _boxes[mat].size()
		for i in instances.instance_count:
			instances.set_instance_transform(i,_boxes[mat][i])
		var group := MultiMeshInstance3D.new()
		group.multimesh = instances
		group.material_override = mat
		add_child(group)
	_boxes.clear()

func _cylinder(parent: Node3D, pos: Vector3, top: float, bottom: float, height: float, material: Material) -> MeshInstance3D:
	var geo := CylinderMesh.new()
	geo.top_radius = top
	geo.bottom_radius = bottom
	geo.height = height
	geo.radial_segments = 28
	geo.rings = 1
	return _solid(parent,geo,material,pos)

func _replace(slot: String, anchor := Vector3.ZERO) -> bool:
	if not Kit.has_model(slot):
		return false
	Kit.mount(self, slot).position = anchor
	return true

func _windows() -> void:
	# Slim aluminum mullions, deep reveals, two walls of glass.
	for x in [-2.76,-1.46,-.376,2.896,3.53]:
		_box(Vector3(x,1.59,-1.91),Vector3(.041,3.2,.117),IRON,.65)
		_box(Vector3(x+.021,1.59,-1.907),Vector3(.007,3.2,.112),Color("514338"),.58)
	for z in [-1.92,-.19,1.53,3.25]:
		_box(Vector3(3.53,1.59,z),Vector3(.123,3.2,.047),IRON,.62)
	for y in [.114,3.086]:
		_box(Vector3(.26,y,-1.95),Vector3(6.6,.28,.151),INK,.33)
		_box(Vector3(3.56,y,.74),Vector3(.151,.28,5.43),INK,.33)
	_box(Vector3(.26,.278,-1.878),Vector3(6.6,.033,.25),WALNUT)
	_box(Vector3(3.49,.278,.74),Vector3(.22,.033,5.43),WALNUT)
	_box(Vector3(-2.91,1.62,.72),Vector3(.24,3.3,5.65),Color("59534d"))
	_rear_wall(-3.06,3.54,Color("443f3d"))
	_box(Vector3(.32,3.2,.77),Vector3(6.5,.13,5.45),Color("494442"))
	for i in 26:
		_box(Vector3(-2.69+.027*i,1.55,-1.84),Vector3(.02,3.13,.08),WALNUT)

func _rear_wall(left: float, right: float, color: Color, inset := 0.) -> void:
	var door := FrontDoor.THRESHOLD
	var z := door.z+.08+inset
	var edges := [door.x-FrontDoor.WIDTH*.5,door.x+FrontDoor.WIDTH*.5]
	for span in [[left,edges[0]],[edges[1],right]]:
		_box(Vector3((span[0]+span[1])*.5,1.62,z),Vector3(span[1]-span[0],3.3,.16),color)
	var lintel := 3.27-FrontDoor.HEIGHT
	_box(Vector3(door.x,FrontDoor.HEIGHT+lintel*.5,z),Vector3(FrontDoor.WIDTH,lintel,.16),color)

func _restroom() -> void:
	# The closed door has its own jamb and backing so a replaced wall can omit the opening.
	const X := .34
	const ENAMEL := Color("285456")
	# An open-backed ZIP loft needs a wall behind the frame. Keep this
	# partition behind the normal rear wall plane in furnished rooms.
	if Kit.has_model("walls"):
		_rear_wall(-.77,2.24,Color("c8bba8"),.006)
		_box(Vector3(.09,.041,3.565),Vector3(1.71,.095,.022),WALNUT)
		for side in [-.76,2.23]:
			_box(Vector3(side,1.57,3.605),Vector3(.04,3.14,.112),WALNUT)
	_box(Vector3(X,1.1,3.571),Vector3(1.02,2.2,.032),INK)
	_box(Vector3(X,1.087,3.546),Vector3(.91,2.15,.028),ENAMEL)
	for side in [-1.,1.]:
		_box(Vector3(X+side*.495,1.085,3.545),Vector3(.064,2.17,.063),WALNUT)
		_box(Vector3(X+side*.47,1.09,3.512),Vector3(.006,2.18,.005),BRASS,.53)
	_box(Vector3(X,2.204,3.545),Vector3(1.054,.068,.063),WALNUT)
	_box(Vector3(X,2.18,3.512),Vector3(.946,.006,.005),BRASS,.53)
	# Reeded lower panel and an inset border around the painted upper panel.
	_box(Vector3(X,.487,3.53),Vector3(.728,.738,.006),INK)
	for i in 24:
		_box(Vector3(X+(i-11.5)*.03,.487,3.524),Vector3(.025,.728,.013),ENAMEL)
	_box(Vector3(X,1.512,3.53),Vector3(.728,1.102,.006),BRASS,.5)
	_box(Vector3(X,1.512,3.526),Vector3(.712,1.086,.006),ENAMEL)
	var latch := Vector3(X+.402,1.023,3.525)
	_cylinder(self,latch,.039,.039,.015,_mat(BRASS,.58)).rotation.x = PI*.5
	_cylinder(self,latch-Vector3.BACK*.012,.014,.014,.019,_mat(BRASS,.58)).rotation.x = PI*.5
	_box(latch+Vector3(-.067,0,-.018),Vector3(.158,.024,.013),BRASS,.58)
	# Lettering faces inward (-Z). Both the wording and the illuminated bar change.
	_box(Vector3(X,1.574,3.52),Vector3(.51,.246,.01),BRASS,.53)
	_box(Vector3(X,1.574,3.514),Vector3(.496,.232,.005),INK)
	var title := _door_label(Vector3(X,1.619,3.507),.00129)
	title.text = "RESTROOM"
	title.modulate = Color("ffedc8")
	_privacy_label = _door_label(Vector3(X,1.53,3.507),.00097)
	var bar := BoxMesh.new()
	bar.size = Vector3(.331,.009,.006)
	_privacy_strip = _solid(self,bar,null,Vector3(X,1.478,3.509))
	_privacy_light.position = Vector3(X,1.482,3.368)
	_privacy_light.omni_range = .483
	add_child(_privacy_light)
	_update_privacy_sign()

func _door_label(at: Vector3, pixel: float) -> Label3D:
	var label := Label3D.new()
	label.font = preload("res://fonts/Barlow-SemiBold.ttf")
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = pixel
	label.position = at
	label.rotation.y = PI
	add_child(label)
	return label

func restroom_busy(busy: bool) -> void:
	if busy == _occupied:
		return
	_occupied = busy
	if _privacy_label:
		_update_privacy_sign()
	if busy and _foot_shade:
		_foot_shade.visible = false

func _update_privacy_sign() -> void:
	var tint := Color("ff995c") if _occupied else Color("76f4cf")
	_privacy_label.text = "OCCUPIED" if _occupied else "VACANT"
	_privacy_label.modulate = tint
	_privacy_strip.material_override = _mat(tint,0.,1.3)
	_privacy_light.light_color = tint
	_privacy_light.light_energy = .56 if _occupied else .18

func _floor() -> void:
	for i in 30:
		_box(Vector3(.23,-.037,-1.88+.192*i),Vector3(6.69,.068,.192),WALNUT)
	# Low-pile wool under the desk and chair.
	_box(Vector3(0,.001,.38),Vector3(3.59,.009,2.45),Color("303338"))
	_box(Vector3(0,.006,.38),Vector3(3.49,.003,2.35),Color("665c51"))
	_box(Vector3(0,.008,.38),Vector3(3.45,.003,2.31),Color("383435"))

func _rack() -> void:
	var custom := _replace("servers", Vector3(1.897,0,-.953))
	if Kit.path_for("servers") == "none":
		return
	var spill := OmniLight3D.new()
	spill.position = Vector3(2.16,.82,.07)
	spill.light_color = Color("99c3ff")
	spill.light_energy = 1.52
	spill.omni_range = 1.43
	add_child(spill)
	if not custom:
		_cabinet()
	# Capacity LEDs remain active on the face of an alternate server rack.
	for i in 8:
		var y := .114 + .109*i
		for x in [2.021,2.041,2.061]:
			var led := BoxMesh.new()
			led.size = Vector3(.012,.006,.006)
			var mat := _mat(Color("53e8db") if x < 2.05 else Color("ffaa41"),.0,1.27)
			_leds.append(_solid(self,led,mat,Vector3(x,y,-.611)))

func _cabinet() -> void:
	_box(Vector3(1.897,.494,-.953),Vector3(.52,.981,.59),INK,.39)
	for x in [1.657,2.14]:
		_box(Vector3(x,.51,-.648),Vector3(.028,.933,.029),IRON,.61)
	for i in 8:
		var y := .114 + .109*i
		_box(Vector3(1.897,y,-.635), Vector3(.438,.099,.042),Color("303339"),.57)
		for j in 28:
			_box(Vector3(1.732+j*.0096,y,-.613),Vector3(.005,.06,.003),INK)
		for x in [1.696,2.098]:
			_box(Vector3(x,y,-.607),Vector3(.014,.064,.027),Color("515157"),.78)
	for i in 5:
		var cylinder := _cylinder(self,Vector3(1.89,1.004+.009*i,-1.032),.123,.122,.008,_mat(IRON,.34))
		cylinder.rotation.y = .2

func _library() -> void:
	for x in [-2.63, -1.78]:
		for z in [-1.56,-1.095]:
			_box(Vector3(x,1.28,z),Vector3(.033,2.56,.033),INK,.67)
	for j in 6:
		var y := .163 + .44*j
		_box(Vector3(-2.204,y,-1.321),Vector3(.898,.034,.515),WALNUT)
		if j == 3:
			continue
		for i in _rng.randi_range(6,15):
			var h := _rng.randf_range(.198,.331)
			var x := -2.555 + i*.046
			var z := _rng.randf_range(-1.247,-1.204)
			var color: Color = [Color("b88b68"),Color("254347"),IRON,INK,Color("964830"),Color("c5af95")][_rng.randi_range(0,5)]
			_box(Vector3(x,y+h*.5+.018,z),Vector3(.042,h,.176),color)
			_box(Vector3(x,y+h*.73,z+.089),Vector3(.028,.004,.003),BRASS,.5)
	var strip := BoxMesh.new()
	strip.size = Vector3(.79,.012,.028)
	_solid(self,strip,_mat(Color("ffac62"),.0,1.5),Vector3(-2.188,1.895,-1.18))
	for i in 4:
		var base := Node3D.new()
		add_child(base)
		base.position = Vector3(-2.49+.19*i,1.503,-1.164)
		var enamel := _mat([Color("b77a5c"),Color("c8d1d6"),BRASS,Color("83afc7")][i],.84)
		_cylinder(base,Vector3(0,.017,0),.07,.077,.034,_mat(INK))
		_cylinder(base,Vector3(0,.062,0),.024,.041,.07,enamel)
		_cylinder(base,Vector3(0,.135,0),.074,.074,.02,enamel).rotation.x = PI*.5
		_cylinder(base,Vector3(0,.135,.012),.062,.061,.008,_mat(IRON)).rotation.x = PI*.5
		_cylinder(base,Vector3(0,.135,.021),.036,.036,.009,enamel).rotation.x = PI*.5
		base.rotation.y = .36
		_awards.append(base)

func _palm(center: Vector3, height: float) -> void:
	_cylinder(self,center+Vector3.UP*.255,.239,.156,.51,_mat(Color("3b3531"),.14))
	_cylinder(self,center+Vector3.UP*.51,.226,.226,.009,_mat(INK))
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 36:
		var azimuth := i*2.399
		var radius := _rng.randf_range(.21,.75)
		var high := _rng.randf_range(.72,1.25)*height
		var reach := Vector3(cos(azimuth),0,sin(azimuth))
		var side := reach.cross(Vector3.UP)
		var width := _rng.randf_range(.026,.065)
		var start := center + Vector3.UP*.47 + reach*radius*.08
		var color := Color("467043").lerp(Color("162b20"),_rng.randf())
		var before: Array[Vector3] = []
		for j in 16:
			var t := float(j)/15.
			var stem := start + reach*radius*pow(t,1.6) + Vector3.UP*high*(1.7*t-.95*t*t)
			var span := sin(PI * t) * width
			var row: Array[Vector3] = [stem-side*span,stem+Vector3.UP*span*.33,stem+side*span]
			if j > 0:
				for k in 2:
					for v in [before[k],row[k],row[k+1],row[k+1],before[k+1],before[k]]:
						leaves.set_color(color)
						leaves.add_vertex(v)
			before = row
	leaves.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = .5
	_solid(self,leaves.commit(),m,Vector3.ZERO)

func _ready() -> void:
	_rng.seed = 190
	_contact.shader = preload("res://art/contact.gdshader")
	if not _replace("walls"):
		_windows()
	_restroom()
	add_child(front_door)
	if not _replace("floor"):
		_floor()
	if not _replace("bookcase", Vector3(-2.204,0,-1.321)):
		_library()
	_lamp.visible = Kit.path_for("bookcase") != "none"
	_lamp.position = Vector3(-2.22,1.78,-1.006)
	_lamp.omni_range = 1.24
	_lamp.light_color = Color("ffb073")
	_lamp.light_energy = 1.46
	add_child(_lamp)
	_rack()
	for palm in ScenePack.scene().palms:
		var at := Vector3(palm[0],0,palm[1])
		if Kit.has_model("palm"):
			var plant := Kit.mount(self, "palm")
			plant.position = at
			plant.scale = Vector3.ONE * palm[2]
		else:
			_palm(at,palm[2])
	_bedroom()
	if not _replace("cafe", Routine.CAFE):
		_breakfast_bar()
	add_child(_meal)
	_meal.position = Routine.CAFE + Routine.PLATE
	if Kit.has_model("meal"):
		Kit.mount(_meal,"meal")
		_meal.visible = Kit.path_for("meal") != "none"
		if _meal.visible:
			meal_name = "Fresh pita" if Kit.path_for("meal")=="models/greek_lunch.json" else "Lunch"
	set_meal(1)
	if not _replace("gym", Routine.MAT):
		_gym()
	_foot_shade = _shade(Vector3.ZERO,Vector2(.95,.61))
	_foot_shade.visible = false
	_bake()
	ScenePack.add_props(self,"studio")

func progress(capacity: int, milestones: int) -> void:
	var level := 1 + roundi(log(capacity/4.)/log(5.))
	for i in _leds.size():
		_leds[i].visible = i < level*3
	for i in _awards.size():
		_awards[i].visible = milestones > i

func _shade(p: Vector3, size: Vector2) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var shadow := _solid(self,mesh,_contact,p)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shadow

# Rounded linen panels with a shallow crown, edge gathers and long folds.
func _linen(p: Vector3, dims: Vector3, tint: Color, radius: float, folds := 0.) -> MeshInstance3D:
	var cube := BoxMesh.new()
	cube.size = dims
	cube.subdivide_width = 36
	cube.subdivide_depth = 32
	cube.subdivide_height = 6
	var data := cube.get_mesh_arrays()
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var inset := dims*.5 - Vector3.ONE*radius
	for i in points.size():
		var v := points[i]
		var base := v.clamp(-inset,inset)
		var normal := (v-base).normalized()
		var u := Vector2(v.x/dims.x,v.z/dims.z)
		var weave := sin(17.*u.x+cos(9.*u.y))+.49*sin(36.*u.x+22.*u.y)+.4*cos(26.*u.y)
		var gather := 1.-u.length_squared()*2.+weave*.33
		points[i] = base + normal*(radius+gather*folds)
		normals[i] = normal.lerp(Vector3(u.x*.7,normal.y,u.y*.7),.35).normalized()
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	var geo := ArrayMesh.new()
	geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return _solid(self,geo,_mat(tint),p)

func _bedroom() -> void:
	if not _replace("bed", Routine.BED):
		_bed()
	var table := Vector3(-.915,0,2.932)
	var lamp := table+Vector3(-.074,0,.069)
	if not _replace("nightstand", table):
		_nightstand(table, lamp)
	_reading.visible = Kit.path_for("nightstand") != "none"
	_reading.position = lamp+Vector3(.055,.888,-.19)
	_reading.omni_range = 2.05
	_reading.omni_attenuation = 1.25
	_reading.light_color = Color("ffad6a")
	_reading.light_energy = .65
	add_child(_reading)
	if Kit.has_model("wall_art"):
		Kit.mount(self, "wall_art").transform = Transform3D(Basis(Vector3.UP, PI*.5), Vector3(-2.742,1.59,1.74))
	else:
		_wall_art()

func _bed() -> void:
	var bed := Routine.BED
	_shade(bed+Vector3.UP*.016,Vector2(2.5,3.18))
	_box(bed+Vector3.UP*.123,Vector3(1.11,.217,1.95),INK)
	_box(bed+Vector3.UP*.234,Vector3(1.407,.126,2.257),WALNUT)
	_box(bed+Vector3(0,.505,1.136),Vector3(1.397,.958,.074),WALNUT)
	for i in 7:
		_box(bed+Vector3((i-3)*.19,.654,1.083),Vector3(.185,.52,.037),Color("3c5556"))
	_linen(bed+Vector3.UP*.332,Vector3(1.29,.18,2.137),Color("b9b8ac"),.066)
	_linen(bed+Vector3(0,.401,-.035),Vector3(1.345,.055,2.096),Color("d8cbbc"),.025,.014)
	_linen(bed+Vector3(.041,.497,.707),Vector3(.774,.137,.528),Color("f1e5d6"),.066,.024).rotation.y = .07
	_linen(bed+Vector3(-.44,.51,.622),Vector3(.382,.19,.46),Color("805634"),.082,.024).rotation.y = -.14
	_linen(bed+Vector3(0,.459,-.736),Vector3(1.37,.052,.642),Color("315055"),.022,.009)
	for z in [-.957,-.908,-.479]:
		_box(bed+Vector3(0,.491,z),Vector3(1.332,.005,.017),Color("c29868"))

func _nightstand(table: Vector3, lamp: Vector3) -> void:
	_box(table+Vector3.UP*.244,Vector3(.522,.49,.52),WALNUT)
	_box(table+Vector3(0,.372,-.261),Vector3(.486,.164,.016),Color("583c30"))
	_box(table+Vector3(0,.371,-.281),Vector3(.111,.014,.022),BRASS,.55)
	_box(table+Vector3(.019,.515,-.121),Vector3(.219,.037,.137),Color("284348"),0.,.16)
	_box(table+Vector3(.019,.52,-.119),Vector3(.207,.018,.146),Color("d5bc94"),0.,.16)
	_cylinder(self,lamp+Vector3.UP*.514,.089,.094,.054,_mat(INK))
	_cylinder(self,lamp+Vector3.UP*.603,.018,.021,.15,_mat(BRASS,.61))
	_cylinder(self,lamp+Vector3.UP*.754,.121,.157,.204,_mat(Color("ffe2af"),0.,.73))

func _wall_art() -> void:
	for i in 16:
		_box(Vector3(-2.775,1.557,2.788+i*.039),Vector3(.049,3.09,.03),WALNUT)
	# Layered screen print on the wall above the bed.
	_box(Vector3(-2.742,1.59,1.74),Vector3(.062,1.003,1.4),INK)
	_box(Vector3(-2.707,1.59,1.74),Vector3(.012,.972,1.37),Color("ddd1b5"))
	var panel := QuadMesh.new()
	panel.size = Vector2(1.22,.83)
	var print_mat := ShaderMaterial.new()
	print_mat.shader = Shader.new()
	print_mat.shader.code = """
shader_type spatial;
void fragment(){
	vec2 p = UV * vec2(1.47,1.);
	vec3 tint = vec3(.78,.47,.28);
	if(distance(p,vec2(.92,.35))<.2) tint=vec3(1.,.836,.52);
	for(int i=0;i<4;i++) {
		float q = float(i);
		float ridge = .37+q*.135+.075*sin(p.x*6.+q*2.)+.041*sin(p.x*13.+q);
		if(p.y>ridge) tint = mix(vec3(.52,.234,.16),vec3(.045,.135,.14),q/3.);
	}
	ALBEDO=OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	ROUGHNESS=.95;
}"""
	_solid(self,panel,print_mat,Vector3(-2.698,1.59,1.74)).rotation.y = PI*.5

func _breakfast_bar() -> void:
	var cafe := Routine.CAFE
	var table := cafe+Vector3(.665,0,0)
	for point in [cafe,table]:
		_shade(point+Vector3.UP*.014,Vector2(1.08,1.04))
		var seat: bool = point==cafe
		var h := .409 if seat else .705
		_cylinder(self,point+Vector3.UP*.022,.195,.214,.04,_mat(IRON,.55))
		_cylinder(self,point+Vector3.UP*(h*.5),.035,.048,h,_mat(IRON,.58))
		_cylinder(self,point+Vector3.UP*(h-.061),.064,.049,.042,_mat(BRASS,.6))
		if seat:
			_cylinder(self,point+Vector3.UP*h,.213,.199,.069,_mat(Color("945432")))
			_cylinder(self,point+Vector3.UP*(h-.034),.203,.208,.012,_mat(BRASS,.44))
		else:
			_cylinder(self,point+Vector3.UP*h,.485,.484,.063,_mat(WALNUT))
			_cylinder(self,point+Vector3.UP*(h-.03),.485,.476,.009,_mat(BRASS,.52))
	var plate := cafe+Routine.PLATE
	_cylinder(self,plate-Vector3.UP*.054,.178,.147,.013,_mat(Color("254445")))
	_cylinder(self,plate-Vector3.UP*.048,.165,.164,.002,_mat(Color("b2a390")))
	_plate_shade = _shade(plate-Vector3.UP*.046,Vector2(.348,.331))
	_box(table+Vector3(.098,.742,.055),Vector3(.198,.006,.244),Color("c9a985"),0.,.12)
	_cylinder(self,table+Vector3(.136,.776,-.23),.102,.071,.079,_mat(Color("40646a")))
	var fruit := Form.new()
	for i in 9:
		var a := i*TAU/9.
		var c := table+Vector3(.136+.06*sin(a),.807+.009*sin(a*3.),-.23+.06*cos(a))
		fruit.ball(c,Vector3(.03,.03,.031),Color("c64721") if i%2 else Color("e0952e"),12)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .71
	fruit.bake(self,mat,"Fruit")

# A complete replacement meal or lunch clip keeps its original two-hand grip.
func uses_fork() -> bool:
	return _fork != null

func _set_fork(dish: String, day: int) -> void:
	if _fork:
		_fork.free()
		_fork = null
	if not FORK_BITES.has(dish) or Motion.clip("founder.lunch",day-1):
		return
	var path := Lunch.dish(dish)
	if Config.model(path)!=Config.catalog()[path]:
		return
	_fork = Node3D.new()
	add_child(_fork)
	var silver := _mat(Color("d0d6da"),.56)
	var handle := Form.new()
	handle.tube([Vector3.BACK*.017,Vector3.BACK*.051,Vector3.BACK*.17],.006,Color.WHITE,8,1.38,.55)
	for i in 4:
		var base := Vector3((i-1.5)*.006,0,.022)
		handle.tube([Vector3(0,0,.027),base,base+Vector3.FORWARD*.034],.0026,Color.WHITE,6,.42)
	handle.bake(_fork,silver,"Fork")
	var serving := Form.new()
	serving.ball(Vector3.ZERO,Vector3(.016,.014,.019),Color.WHITE)
	_bite = serving.bake(_fork,_mat(FORK_BITES[dish]),"Bite")
	_resting_fork = Routine.new().fork_pose()
	_fork.transform = _resting_fork

# The drink stays on the table, including during manual visits.
func set_meal(day: int) -> void:
	var place := Locations.current()
	if day==_meal_day and place==_meal_place:
		return
	_meal_day = day
	_meal_place = place
	var menu := Locations.menu(day)
	if not Kit.has_model("meal"):
		for previous in _meal.get_children():
			previous.free()
		Kit.mount(_meal,Lunch.dish(menu.dish))
		_set_fork(menu.dish,day)
		meal_name = menu.name
	if not Lunch.serves_drink(ScenePack.scene().models):
		return
	if _drink:
		_drink.free()
	_drink = Kit.mount(self,Lunch.drink(menu.drink))
	_drink.position = Routine.CAFE+Vector3(.72,.737 if Kit.has_model("cafe") else .747,.054)

func _gym() -> void:
	var mat := Routine.MAT
	_linen(mat+Vector3.UP*.015,Vector3(1.82,.014,.782),Color("17464b"),.006)
	for z in [-.362,.362]:
		_box(mat+Vector3(0,.023,z),Vector3(1.74,.002,.006),Color("68a4a0"))
	for x in [-.792,.792]:
		_box(mat+Vector3(x,.023,0),Vector3(.012,.002,.715),Color("68a4a0"))
	for z in [.717,1.038]:
		var handle := Vector3(2.964,.07,z)
		_cylinder(self,handle,.014,.014,.294,_mat(BRASS,.55)).rotation.z = PI*.5
		for s in [-1.,1.]:
			_cylinder(self,handle+Vector3.RIGHT*.091*s,.066,.066,.084,_mat(IRON,.43)).rotation.z = PI*.5
	var bottle := Vector3(3.141,0,1.321)
	_cylinder(self,bottle+Vector3.UP*.099,.042,.043,.201,_mat(Color("487685"),.3))
	_cylinder(self,bottle+Vector3.UP*.218,.031,.045,.039,_mat(INK,.32))
	_cylinder(self,bottle+Vector3.UP*.248,.029,.029,.026,_mat(BRASS,.4))

func set_day(night: float, routine: Routine) -> void:
	_reading.light_energy = lerpf(.118,.793,night)
	_lamp.light_energy = lerpf(.92,1.54,night)
	if _fork:
		_fork.transform = routine.fork_pose() if routine else _resting_fork
		_bite.visible = not routine or not routine.eaten
	var carry := routine!=null and not uses_fork()
	_meal.position = routine.plate_position() if carry else Routine.CAFE+Routine.PLATE
	_meal.rotation.z = -.124*routine.bite if carry else 0.
	if _plate_shade:
		_plate_shade.visible = _meal.visible and (not carry or routine.lift<.16)
	_foot_shade.visible = not _occupied and routine!=null and routine.rise>.35 and Kit.path_for("floor")!="none"
	if _foot_shade.visible:
		_foot_shade.position = routine.origin+Vector3.UP*.024
		_foot_shade.rotation.y = routine.yaw
		_foot_shade.scale.x = 1.+.44*routine.spread
