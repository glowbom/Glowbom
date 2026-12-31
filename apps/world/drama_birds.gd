extends Node3D
## Agia Varvara. Each entry is [waterline or ledge position, yaw in radians,
## plumage]. Local +Z points from the tail to the bill. These are scenery only.

const SNOW := Color("#fffaf1")
const INK := Color("#192634")
const ORANGE := Color("#f3933c")
const CHESTNUT := Color("#8e4a34")
const EMERALD := Color("#096654")
const SILVER := Color("#b1ada5")
const TAWNY := Color("#bd9160")
const GREY := Color("#726761")
const PIE := Color("#23373d")
const SIDES := [-1.0, 1.0]

class Bird:
	var anchor: Transform3D
	var body: MeshInstance3D
	var head: MeshInstance3D
	var perched: bool
	var phase: float

var _birds: Array[Bird] = []
var _time := 0.0
var _mesh := SurfaceTool.new()
var _plumage := StandardMaterial3D.new()
var _waterline := StandardMaterial3D.new()
var _bounds := AABB()


func build(flock: Array, animate: bool) -> void:
	_plumage.vertex_color_use_as_albedo = true
	_plumage.roughness = 0.83
	_waterline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_waterline.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_waterline.cull_mode = BaseMaterial3D.CULL_DISABLED
	_waterline.vertex_color_use_as_albedo = true
	var shapes := {}
	for entry in flock:
		var kind: String = entry[2]
		var bird := Bird.new()
		bird.perched = kind == "perched"
		var goose := kind in ["goose","gander"]
		var scale_factor := 1.4 if goose else (1.17 if kind in ["muscovy","perched"] else 1.0)
		bird.phase = 2.4 * _birds.size()
		scale_factor *= 1.0 + 0.045 * cos(bird.phase)
		bird.anchor = Transform3D(Basis(Vector3.UP, entry[1]).scaled(Vector3.ONE * scale_factor), entry[0])
		_bounds = AABB(entry[0],Vector3.ZERO) if _birds.is_empty() else _bounds.expand(entry[0])
		if not shapes.has(kind):
			shapes[kind] = [_body(kind), _head(kind)]
		bird.body = MeshInstance3D.new()
		bird.body.mesh = shapes[kind][0]
		bird.body.transform = bird.anchor
		add_child(bird.body)
		bird.head = MeshInstance3D.new()
		bird.head.mesh = shapes[kind][1]
		bird.head.position = Vector3(0,0.31 if bird.perched else 0.135,0.14)
		bird.body.add_child(bird.head)
		_birds.append(bird)
	_bounds = _bounds.grow(65)
	set_process(animate and not _birds.is_empty())


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		visible = _bounds.has_point(to_local(camera.global_position))
		if not visible:
			return
	_time += delta
	for bird in _birds:
		var t := _time + bird.phase
		if not bird.perched:
			var drift := Vector3(0.095 * cos(t * 0.63),0.003 * sin(t * 2.8),0.19 * sin(t * 0.48))
			bird.body.transform = bird.anchor.translated_local(drift).rotated_local(Vector3.UP,0.22 * sin(t * 0.73))
		# Short turns to look around, separated by still intervals.
		var turn := maxf(0,sin(t * 1.34)) * sin(t * 0.82)
		bird.head.rotation.y = turn * (1.87 if bird.perched else 0.72)
		bird.head.rotation.x = 0.07 * cos(t * 1.9) + 0.32 * pow(maxf(0,cos(t * 0.89)),8)


# Make a smooth oval or a flattened feather, with an optional pitch about X.
func _oval(tint: Color, center: Vector3, radii: Vector3, pitch := 0.0, sides := 8) -> void:
	_mesh.set_color(tint)
	var basis := Basis(Vector3.RIGHT,pitch)
	var rows := sides >> 1
	var ring: Array[Vector3] = []
	for row in rows + 1:
		var a := PI * (float(row) / rows - 0.5)
		for i in sides:
			var b := TAU * i / sides
			var unit := Vector3(cos(a)*cos(b),sin(a),cos(a)*sin(b))
			ring.append(center + basis * (radii * unit))
	for row in rows:
		for i in sides:
			var p := row * sides + i
			var q := row * sides + (i+1) % sides
			if row > 0:
				_triangle(ring[p],ring[q],ring[q+sides])
			if row < rows-1:
				_triangle(ring[p],ring[q+sides],ring[p+sides])


func _triangle(a: Vector3, b: Vector3, c: Vector3) -> void:
	_mesh.add_vertex(a)
	_mesh.add_vertex(b)
	_mesh.add_vertex(c)


func _bake() -> ArrayMesh:
	_mesh.set_material(_plumage)
	_mesh.generate_normals()
	_mesh.index()
	var part := _mesh.commit()
	_mesh.clear()
	return part


func _body(kind: String) -> ArrayMesh:
	var pied := kind in ["muscovy","perched"]
	var drake := kind == "drake"
	var hen := kind == "hen"
	var belly := SILVER if drake else (TAWNY if hen else SNOW)
	var wing := PIE if pied else (GREY if kind == "goose" else belly.darkened(0.09))
	var tail := INK if drake or pied else wing
	var perch := kind == "perched"
	var torso := Vector3(0,0.203 if perch else 0.052,0)
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_oval(belly,torso,Vector3(0.137,0.126,0.252),-0.24 if perch else 0.0,12)
	_oval(CHESTNUT if drake else belly,torso+Vector3(0,0.021,0.134),Vector3(0.119,0.119,0.126),0,10)
	_oval(wing,torso+Vector3(0,0.06,-0.038),Vector3(0.126,0.084,0.178),0,10)
	for side: float in SIDES:
		_oval(tail,torso+Vector3(side*0.034,-0.048 if perch else 0.074,-0.213),
			Vector3(0.058,0.037,0.133),-0.49 if perch else 0.32)
		_oval(wing,torso+Vector3(side*0.093,0.046,-0.044),Vector3(0.054,0.071,0.165),0,10)
		# White panels on the pied bird and a blue flash on the folded mallard wing.
		var patch := Color("#344587") if drake or hen else SNOW
		_oval(patch,torso+Vector3(side*0.129,0.044,-0.111),Vector3(0.013,0.03,0.068),0.19)
		for i in 4:
			var stripe := wing.darkened(0.22) if hen else wing.lightened(0.22)
			if pied and i % 2 == 0:
				stripe = SNOW
			_oval(stripe,torso+Vector3(side*0.135,0.069,0.034-i*0.033),Vector3(0.011,0.031,0.013),0.64,6)
		if perch:
			_oval(GREY,Vector3(side*0.052,0.068,0),Vector3(0.016,0.068,0.014))
			_oval(Color("#e6ae65"),Vector3(side*0.052,0.013,0.024),Vector3(0.039,0.014,0.061))
	var result := _bake()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mesh.set_material(_waterline)
	_shadow(perch)
	if not perch:
		_wake()
	_mesh.commit(result)
	_mesh.clear()
	return result


func _head(kind: String) -> ArrayMesh:
	var pied := kind in ["muscovy","perched"]
	var grey := kind == "goose"
	var tall := grey or kind == "gander"
	var drake := kind == "drake"
	var hen := kind == "hen"
	var crown := EMERALD if drake else (GREY if grey else (TAWNY if hen else SNOW))
	var bill := Color("#ecbf42") if drake else (Color("#ed9981") if pied else ORANGE)
	var head := Vector3(0,0.291 if tall else 0.15,0.038)
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_oval(crown,head*0.47,Vector3(0.062,head.y*0.68,0.065),0.15,10)
	if drake:
		_oval(SNOW,Vector3(0,0.065,0.014),Vector3(0.071,0.025,0.074))
	_oval(crown,head,Vector3(0.076,0.078,0.083),0,12)
	_oval(bill,head+Vector3(0,-0.025,0.099),Vector3(0.044,0.026,0.066),0.13)
	_oval(bill.darkened(0.24),head+Vector3(0,-0.042,0.107),Vector3(0.042,0.012,0.056),0.09)
	if pied:
		_oval(PIE,head+Vector3(0,0.013,-0.037),Vector3(0.07,0.069,0.064))
		_oval(Color("#c54239"),head+Vector3(0,0.003,0.074),Vector3(0.042,0.03,0.029))
	for side: float in SIDES:
		var eye := head+Vector3(side*0.071,0.015,0.021)
		if pied:
			_oval(Color("#c54239"),eye+Vector3(0,-0.009,0.011),Vector3(0.009,0.028,0.042))
		if hen:
			_oval(CHESTNUT,eye-Vector3(0,0,0.025),Vector3(0.009,0.012,0.045))
		_oval(INK,eye+Vector3(side*0.005,0,0),Vector3.ONE*0.012)
		_oval(SNOW,eye+Vector3(side*0.015,0.004,0.003),Vector3.ONE*0.0037,6)
	return _bake()


func _shadow(perch: bool) -> void:
	var center := Vector3.UP * 0.008
	var radius := 0.18 if perch else 0.23
	for i in 16:
		_mesh.set_color(Color(0.018,0.047,0.081,0.42))
		_mesh.add_vertex(center)
		_mesh.set_color(Color(0.018,0.047,0.081,0.0))
		for j in [i,i+1]:
			var a: float = TAU * j / 16
			_mesh.add_vertex(center + Vector3(radius*cos(a),0,0.36*sin(a)))


# Two curves of light spreading aft. These share the body's transform and
# need no new nodes or per-frame mesh updates.
func _wake() -> void:
	for side: float in SIDES:
		for arc in 2:
			var previous := Vector3.ZERO
			for i in 15:
				var f := i/14.0
				var point := Vector3(side*(0.086+0.28*sqrt(f)+arc*0.046),0.015,0.23-f*0.89-arc*0.064)
				if i:
					var edge := Vector3.RIGHT * side * 0.019
					_mesh.set_color(Color(0.82,0.92,1,0.42*sin(f*PI)))
					_triangle(previous,point,previous+edge)
					_triangle(previous+edge,point,point+edge)
				previous = point
