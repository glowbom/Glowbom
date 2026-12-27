extends Node3D
## Studio metres. The short final walk crosses the collision boundary at
## the rear wall. Use the approach point as the last indoor path target.
const APPROACH := Vector3(1.48,0,2.46)
const THRESHOLD := Vector3(1.48,0,3.57)
const WIDTH := 1.04
const HEIGHT := 2.20
const INK := Color("21232a")
const BRASS := Color("d9a462")
const OAK := Color("ac7653")
const IVORY := Color("ebd7bc")
const LIGHT := Color("ffe3af")

var _hinge := Node3D.new()
var _lever := Node3D.new()
var _hall := Node3D.new()
var _spill := OmniLight3D.new()
var _open := -1.
var _surfaces := {}
var _parts := {}

func _ready() -> void:
	name = "FrontDoor"
	position = THRESHOLD
	_frame()
	_bake(self)
	# Pivot on the corridor side of the reveal so the slab clears the
	# jamb, the founder, and the studio furniture through the whole swing.
	_hinge.name = "Hinge"
	_hinge.position = Vector3(.48,0,.174)
	add_child(_hinge)
	_leaf()
	_bake(_hinge)
	_lever.position = Vector3(-.85,1.02,-.073)
	_hinge.add_child(_lever)
	_box(Vector3(.066,0,-.026),Vector3(.165,.024,.021),BRASS)
	_bake(_lever)
	_hall.name = "Landing"
	add_child(_hall)
	_landing()
	_bake(_hall)
	seek(0.)

func _frame() -> void:
	for side in [-1.,1.]:
		_box(Vector3(side*.501,1.1,.081),Vector3(.042,2.2,.185),INK)
		_box(Vector3(side*.515,1.11,-.019),Vector3(.087,2.22,.043),OAK)
		_box(Vector3(side*.48,1.11,-.043),Vector3(.011,2.22,.009),BRASS)
		_box(Vector3(side*.463,1.075,.101),Vector3(.034,2.15,.017),INK)
	_box(Vector3(0,2.19,.072),Vector3(1.045,.066,.194),INK)
	_box(Vector3(0,2.197,-.019),Vector3(1.12,.088,.043),OAK)
	_box(Vector3(0,2.16,-.043),Vector3(.97,.011,.009),BRASS)
	_box(Vector3(0,.004,.072),Vector3(.98,.013,.22),BRASS)
	# The mat sits above both the original planks and thin pack tiles.
	if preload("res://model_kit.gd").path_for("floor")!="none":
		_box(Vector3(0,.004,-.324),Vector3(.846,.018,.495),Color("293937"))
		for side in [-1.,1.]:
			_box(Vector3(side*.382,.014,-.324),Vector3(.012,.003,.428),IVORY)
			_box(Vector3(0,.014,-.324+side*.209),Vector3(.77,.003,.01),IVORY)

func _leaf() -> void:
	_box(Vector3(-.48,1.086,-.027),Vector3(.955,2.145,.055),INK)
	# Matched vertical walnut boards with fine shadow gaps and bronze inlay.
	for i in 7:
		_box(Vector3(-.48+(i-3)*.128,1.09,-.061),Vector3(.125,2.04,.013),OAK)
	for h in [.201,1.897]:
		_box(Vector3(-.48,h,-.069),Vector3(.89,.008,.005),BRASS)
	for h in [.22,1.1,1.97]:
		_pin(Vector3.UP*h,.012,.115,BRASS)
	_box(Vector3(-.48,.085,-.069),Vector3(.895,.07,.006),BRASS)
	_pin(Vector3(-.48,1.56,-.077),.022,.021,BRASS,true)
	_pin(Vector3(-.48,1.56,-.089),.013,.009,INK,true)
	_box(Vector3(-.85,1.089,-.075),Vector3(.093,.256,.021),INK)
	_box(Vector3(-.85,1.155,-.087),Vector3(.049,.009,.006),LIGHT)
	_pin(Vector3(-.85,1.02,-.091),.021,.033,BRASS,true)

func _landing() -> void:
	# A real alcove beyond the wall gives the elevator depth from both
	# over-the-shoulder views. The landing and lights sleep when closed.
	_box(Vector3(0,-.032,1.1),Vector3(4.2,.064,1.88),Color("b4a68e"))
	_box(Vector3(0,2.413,1.1),Vector3(4.2,.084,1.88),IVORY)
	_box(Vector3(0,1.18,2.03),Vector3(4.2,2.4,.1),IVORY)
	for side in [-1.,1.]:
		_box(Vector3(side*2.07,1.19,1.1),Vector3(.074,2.4,1.88),IVORY)
		_box(Vector3(0,.002,1.06+side*.47),Vector3(4.,.004,.025),INK)
	_box(Vector3(0,.065,1.97),Vector3(4.14,.13,.038),INK)
	_box(Vector3(.46,1.081,1.931),Vector3(1.464,2.161,.089),INK)
	for side in [-1.,1.]:
		var x: float = .46+side*.313
		_box(Vector3(x,1.014,1.878),Vector3(.617,2.028,.031),Color("6c7476"))
		_box(Vector3(.46+side*.66,1.053,1.877),Vector3(.027,2.109,.038),BRASS)
		_box(Vector3(.46+side*.991,1.42,1.934),Vector3(.065,.67,.09),LIGHT)
	_box(Vector3(.46,2.094,1.875),Vector3(.155,.018,.032),LIGHT)
	_box(Vector3(-.369,1.07,1.962),Vector3(.091,.212,.035),INK)
	_box(Vector3(-.369,1.07,1.939),Vector3(.041,.041,.014),BRASS)
	_box(Vector3(0,2.334,1.14),Vector3(2.6,.03,.241),LIGHT)
	_spill.position = Vector3(0,1.75,.578)
	_spill.omni_range = 3.12
	_spill.light_color = Color("ffdaa1")
	_hall.add_child(_spill)

func seek(open_fraction: float) -> void:
	var t := clampf(open_fraction,0.,1.)
	if t==_open:
		return
	_open = t
	_lever.rotation.z = -.34*smoothstep(0.,.13,t)*(1.-smoothstep(.24,.51,t))
	_hinge.rotation.y = deg_to_rad(111.)*smoothstep(.09,1.,t)
	_hall.visible = t>.09
	_spill.light_energy = 2.43*smoothstep(.09,.63,t)

func _finish(tint: Color) -> StandardMaterial3D:
	if not _surfaces.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = .65
		if tint==OAK:
			mat.albedo_texture = preload("res://props/walnut.webp")
			mat.albedo_color = Color("edc8a3")
			mat.uv1_scale = Vector3(.57,2.,1.)
		elif tint==BRASS:
			mat.metallic = .48
			mat.roughness = .31
		elif tint==LIGHT:
			mat.emission_enabled = true
			mat.emission = tint
			mat.emission_energy_multiplier = 1.74
		_surfaces[tint] = mat
	return _surfaces[tint]

func _pin(at: Vector3, radius: float, length: float, tint: Color, horizontal := false) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	cylinder.radial_segments = 16
	var pin := MeshInstance3D.new()
	pin.mesh = cylinder
	pin.position = at
	pin.rotation.x = PI*.5 if horizontal else 0.
	pin.material_override = _finish(tint)
	_hinge.add_child(pin)

func _box(at: Vector3, size: Vector3, tint: Color) -> void:
	if not _parts.has(tint):
		_parts[tint] = []
	_parts[tint].append(Transform3D(Basis.from_scale(size),at))

func _bake(parent: Node3D) -> void:
	for tint in _parts:
		var batch := MultiMesh.new()
		batch.mesh = BoxMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.instance_count = _parts[tint].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,_parts[tint][i])
		var element := MultiMeshInstance3D.new()
		element.multimesh = batch
		element.material_override = _finish(tint)
		parent.add_child(element)
	_parts.clear()
