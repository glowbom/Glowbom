extends Node3D
# Shared drawing tools for the small buildings, shore, paths and hills.
const WHITE := Color("#eee8dc")
const GLASS := Color("#253849")
const METAL := Color("#41484b")
const WOOD := Color("#8e6547")
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const RED := Color("#933c30")
const STRIPE := Color("#ecbb47")
const ROAD := Color("#858383")
const PAVING := Color("#cec3ab")
const EARTH := Color("#c49f78")
const IRON := Color("#54403a")

var _mesh := SurfaceTool.new()
var _solid := StaticBody3D.new()
var _edges := StaticBody3D.new()
var _frame := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()
var _paint: Array[Color] = []
var _rain := false
var _light_direction: Vector3
var _floor_faces := PackedVector3Array()
var _surface := ShaderMaterial.new()

func _begin(config: Dictionary) -> void:
	_rng.seed = 8159
	_rain = config.time == "rain"
	_light_direction = Vector3(-0.79,0.39,0.47) if config.time == "sunset" else Vector3(0.56,0.74,0.38)
	for paint in config.buildings:
		_paint.append(Color(paint))
	add_child(_solid)
	# Path boundaries should keep the walker safe without pushing the camera in.
	_edges.collision_layer = 2
	add_child(_edges)
	_surface.shader = preload("res://surfaces.gdshader")
	_surface.set_shader_parameter("weathering", get_parent().weathering)
	_surface.set_shader_parameter("raining", _rain)
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

func _flush() -> void:
	var part := MeshInstance3D.new()
	_mesh.set_material(_surface)
	part.mesh = _mesh.commit()
	add_child(part)
	_mesh.clear()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_at(0,0)

func _finish() -> void:
	_flush()
	var floor_shape := ConcavePolygonShape3D.new()
	floor_shape.set_faces(_floor_faces)
	var collider := CollisionShape3D.new()
	collider.shape = floor_shape
	_solid.add_child(collider)
	_floor_faces.clear()

func _at(x: float, z: float, angle := 0.0) -> void:
	_frame = Transform3D(Basis(UP, angle), Vector3(x, 0, z))

func _wall(center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = _frame.translated_local(center)
	_solid.add_child(collision)

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	# Leave headroom for sunlit whites in the web renderer.
	var normal := (_frame.basis * (b-a).cross(c-a)).normalized()
	var light := maxf(0.0, normal.dot(_light_direction))
	_mesh.set_color(tint if _rain else tint.darkened(0.41 * light))
	_mesh.set_normal(normal)
	_mesh.add_vertex(_frame * a)
	_mesh.add_vertex(_frame * c)
	_mesh.add_vertex(_frame * b)
	if d != c:
		_mesh.add_vertex(_frame * a)
		_mesh.add_vertex(_frame * d)
		_mesh.add_vertex(_frame * c)

func _tile(center: Vector3, u: Vector3, v: Vector3, tint: Color) -> void:
	_face(center-u-v, center+u-v, center+u+v, center-u+v, tint)

func _box(center: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	var x := basis.x * size.x * 0.5
	var y := basis.y * size.y * 0.5
	var z := basis.z * size.z * 0.5
	_tile(center+z, x, y, tint)
	_tile(center-z, -x, y, tint)
	_tile(center+x, -z, y, tint)
	_tile(center-x, z, y, tint)
	_tile(center+y, x, -z, tint)
	_tile(center-y, x, z, tint)

func _tube(p: Vector3, r: float, top: float, height: float, tint: Color, sides := 10) -> void:
	var q := p + UP * height
	var a := X
	for i in range(1, sides + 1):
		var angle := TAU*i/sides
		var b := Vector3(cos(angle), 0, sin(angle))
		_face(p+r*a, q+top*a, q+top*b, p+r*b, tint)
		if top > 0:
			_face(q, q+top*b, q+top*a, q+top*a, tint)
		a = b

func _sign(caption: String, center: Vector3, scale_px: float, color: Color) -> void:
	var lettering := Label3D.new()
	lettering.transform = _frame.translated_local(center)
	lettering.text = caption
	lettering.font_size = 78
	lettering.outline_size = 0
	lettering.pixel_size = scale_px
	lettering.modulate = color
	lettering.double_sided = false
	lettering.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(lettering)


func _beam(a: Vector3, b: Vector3, width: float, tint: Color, height := 0.0) -> void:
	var direction := b-a
	var axis := UP if absf(direction.normalized().y) < 0.99 else X
	_box((a+b)*0.5, Vector3(width, height if height else width, direction.length()),
		tint, Basis.looking_at(direction, axis))

func _edge(a: Vector3, b: Vector3, height := 3.6) -> void:
	var direction := (b-a).slide(UP)
	var wall := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.08, height+absf(a.y-b.y)+0.5, direction.length()+0.04)
	wall.shape = shape
	wall.transform = Transform3D(Basis.looking_at(direction), (a+b)*0.5 + UP*(height*0.5-0.25))
	_edges.add_child(wall)

func _slab(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_floor_faces.append_array(PackedVector3Array([a,c,b, a,d,c]))

func _bench(p: Vector3, angle: float) -> void:
	_at(p.x,p.z,angle)
	var base := UP*p.y
	for i in 5:
		_box(base+Vector3(0,0.48,0.2-i*0.1),Vector3(2.04,0.055,0.085),WOOD)
	for i in 3:
		_box(base+Vector3(0,0.65+i*0.14,-0.25-i*0.027),Vector3(2.04,0.12,0.046),WOOD)
	for side in [-0.78,0.78]:
		var leg: Vector3 = base+X*side
		_beam(leg-Z*0.14,leg+UP-Z*0.32,0.065,METAL)
		_beam(leg+Z*0.2,leg+UP*0.47+Z*0.2,0.065,METAL)
		_box(leg+UP*0.425,Vector3(0.065,0.07,0.55),METAL)
	_at(0,0)

func _board(p: Vector3, angle: float, caption: String, width := 2.1) -> void:
	_at(p.x,p.z,angle)
	var dark := Color("#3c463b")
	for side in [-1,1]:
		_box(UP*(p.y+1.05)+X*side*width*0.38, Vector3(0.095,2.3,0.095),WOOD)
	_box(UP*(p.y+1.75), Vector3(width,0.78,0.15),dark)
	_box(UP*(p.y+2.16), Vector3(width+0.14,0.06,0.24),WOOD)
	_sign(caption,Vector3(0,p.y+1.76,0.085),0.0027,WHITE)
	_at(0,0)
