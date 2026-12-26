extends Node3D
## High-rise studio, in metres. The back window faces -Z.

const INK := Color("11141a")
const IRON := Color("292a2b")
const BRASS := Color("ba8341")
const WALNUT := Color("674131")
const WOOD := preload("res://props/walnut.webp")
var _surfaces := {}
var _boxes := {}
var _leds: Array[MeshInstance3D] = []
var _awards: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()
var _lamp := OmniLight3D.new()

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
	_box(Vector3(.32,3.2,.77),Vector3(6.5,.13,5.45),Color("494442"))
	for i in 30:
		_box(Vector3(.23,-.037,-1.88+.192*i),Vector3(6.69,.068,.191),WALNUT)
	# Low-pile wool under the desk and chair.
	_box(Vector3(0,.001,.38),Vector3(3.59,.009,2.45),Color("303338"))
	_box(Vector3(0,.006,.38),Vector3(3.49,.003,2.35),Color("665c51"))
	_box(Vector3(0,.008,.38),Vector3(3.45,.003,2.31),Color("383435"))
	for i in 26:
		_box(Vector3(-2.69+.027*i,1.55,-1.84),Vector3(.02,3.13,.08),WALNUT)

func _rack() -> void:
	var spill := OmniLight3D.new()
	spill.position = Vector3(2.16,.82,.07)
	spill.light_color = Color("99c3ff")
	spill.light_energy = 1.52
	spill.omni_range = 1.43
	add_child(spill)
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
		for x in [2.021,2.041,2.061]:
			var led := BoxMesh.new()
			led.size = Vector3(.012,.006,.006)
			var mat := _mat(Color("53e8db") if x < 2.05 else Color("ffaa41"),.0,1.27)
			_leds.append(_solid(self,led,mat,Vector3(x,y,-.611)))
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
	_lamp.position = Vector3(-2.22,1.78,-1.006)
	_lamp.omni_range = 1.24
	_lamp.light_color = Color("ffb073")
	_lamp.light_energy = 1.46
	add_child(_lamp)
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
	_windows()
	_library()
	_rack()
	_palm(Vector3(2.71,0,-1.17),1.65)
	_palm(Vector3(-2.43,0,-.34),.98)
	_bake()

func progress(capacity: int, milestones: int) -> void:
	var level := 1 + roundi(log(capacity/4.)/log(5.))
	for i in _leds.size():
		_leds[i].visible = i < level*3
	for i in _awards.size():
		_awards[i].visible = milestones > i
