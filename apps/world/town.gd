extends Node3D

# All architecture and props share a vertex-colored surface. Each shop, car
# and tree has one simple walk/camera collider, independent of its detail.
const WHITE := Color("#f4eee4")
const GLASS := Color("#213344")
const METAL := Color("#203137")
const WOOD := Color("#754f37")
const ROOF := Color("#634535")
const ACCENTS := [Color("#8c2e2e"), Color("#23534b"), Color("#1b3957"), Color("#aa6c26")]
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

var _mesh := SurfaceTool.new()
var _solid := StaticBody3D.new()
var _frame := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()
var _paint: Array[Color] = []
var _sea: Color
var _rain := false
var _halo_mesh: QuadMesh
# The web renderer has a per-mesh light budget. Other lamps use only
# emissive glass and shared halos in the mist.
const LIT_POLES := [
	Vector2(16.6,-4.3), Vector2(24.4,-2.5), Vector2(24.98,-14), Vector2(16.6,-16),
	Vector2(-4.9,-3.4), Vector2(4.78,12.35), Vector2(-20.5,-18.9)
]
var _district: String
var _light_direction: Vector3

func landmarks() -> Array[Vector3]:
	return [Vector3(0, 0, -8), Vector3(29, 0, -10), Vector3(-21, 0, -23)]

func build(config: Dictionary) -> void:
	_rng.seed = 8159
	_sea = Color(config.water)
	_rain = config.time == "rain"
	_district = str(config.district).to_upper()
	_light_direction = Vector3(0.76, 0.39, 0.51) if config.time == "sunset" else Vector3(-0.38, 0.74, 0.55)
	for paint in config.buildings:
		_paint.append(Color(paint))
	add_child(_solid)
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ground()
	_harbor()
	_streets()
	_square()
	_gardens()
	_mesh.set_material(_material())
	var town := MeshInstance3D.new()
	town.mesh = _mesh.commit()
	add_child(town)
	move_child(town,1)
	_mesh.clear()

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
	var normal := _frame.basis * (b-a).cross(c-a).normalized()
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

func _ground() -> void:
	_wall(Vector3(0, -0.52, 0), Vector3(80, 1.04, 80))
	for z in [-36, 32]:
		_wall(Vector3(0, 4, z), Vector3(76, 10, 0.5))
	_wall(Vector3(-36, 4, 0), Vector3(0.5, 10, 74))
	# A narrow opening leads to the wooden pier.
	for z in [-24.0, 12.0]:
		_wall(Vector3(25.9, 3, z), Vector3(0.35, 7, 24 if z < 0 else 40))
	for z in [-12, -8]:
		_wall(Vector3(31, 3, z), Vector3(11, 7, 0.28))
	_wall(Vector3(36, 3, -10), Vector3(0.3, 7, 4))
	_box(Vector3(-6, -0.574, -2), Vector3(64, 1, 72), Color("#85807a"))
	var asphalt := Color("#697682")
	_tile(Vector3(0, -0.015, 20), X*4, -Z*14, asphalt)
	_tile(Vector3(-8, -0.013, 3), X*30, -Z*3.5, asphalt)
	for side in [-1, 1]:
		_box(Vector3(4.12*side, 0, 20.5), Vector3(0.24, 0.09, 28), WHITE)
		_tile(Vector3(3.7*side, 0, 20.5), X*0.05, -Z*13.8, WHITE)
	_box(Vector3(-8, 0, -0.61), Vector3(60, 0.08, 0.21), WHITE)
	for x in [-21, 13]:
		_box(Vector3(x, 0, 6.6), Vector3(2*absf(x)-8, 0.09, 0.21), WHITE)
	for i in range(11):
		_tile(Vector3((i-5)*0.7, 0.005, 8), X*0.21, -Z*1.12, WHITE)
		if i < 9:
			for x in [-5.4, 5.4]:
				_tile(Vector3(x, 0.005, 0.2+i*0.7), X, -Z*0.19, WHITE)
	for x in range(-34, 22, 4):
		if absf(x) > 7:
			_tile(Vector3(x, 0, 3), X*1.1, -Z*0.065, WHITE)
	for z in range(11, 33, 4):
		_tile(Vector3(0, 0, z), X*0.065, -Z*1.05, Color("#ffd584"))
	_promenade()

func _promenade() -> void:
	# Concrete slabs and gutter details.
	for x in range(-36,25,2):
		for z in range(-36,32,2):
			if (abs(x) >= 4 and z >= 6) or z < 0:
				var pavement := Color("#bbb6a9").lightened(_rng.randf_range(0.01,0.13))
				_tile(Vector3(x+1, -0.024, z+1),X*0.993,-Z*0.993,pavement)
	for side in [-1,1]:
		for z in range(7,32,2):
			var base := Vector3(side*4.11,0.02,z+0.45)
			var paint := Color("#993d39") if z <= 9 else Color("#aaa9a0")
			_box(base,Vector3(0.29,0.11,1.98),paint)
			if z%8 == 1:
				_tile(base-X*side*0.49,X*0.18,-Z*0.51,Color("#4f5152"))
				for k in range(9):
					_tile(base-X*side*0.49+Z*(k-4)*0.1+UP*0.01,X*0.14,-Z*0.029,Color("#20252a"))
	# Bollards and railing along the north edge of the waterfront.
	for i in range(11):
		var p := Vector3(4.5+2.14*i,0,-35.6)
		_tube(p,0.11,0.093,1.08,METAL)
		_box(p+UP*0.968,Vector3(0.24,0.08,0.24),WHITE)
		if i < 10:
			for h in [0.38,0.72,1.05]:
				_box(p+Vector3(1.07,h,0),Vector3(2.14,0.046,0.046),METAL)
	for side in [-1,1]:
		var p := Vector3(4.63*side,0,7.71)
		_wall(p+UP*0.52,Vector3(0.53,1.06,0.49))
		_tube(p,0.16,0.14,0.64,WHITE)
		_tube(p+UP*0.63,0.18,0.06,0.17,Color("#cf9638"))
		_tube(p+UP*0.3,0.18,0.18,0.07,Color("#c8bba3"))
		_box(p+UP*0.47,Vector3(0.49,0.13,0.11),WHITE)
	# Pier sign faces the promenade.
	_at(25,-10,-PI/2)
	for side in [-1,1]:
		_wall(Vector3(side*2.1,1.86,0),Vector3(0.26,3.72,0.22))
		_box(Vector3(side*2.1,1.86,0),Vector3(0.22,3.72,0.18),METAL)
	_box(UP*3.44,Vector3(4.52,0.92,0.21),_lit(Color("#eae6db"),0.39))
	for side in [-1,1]:
		var globe := Vector3(2.13*side,3.45,0.15)
		_disc(globe,0.082,0.05,_lit(WHITE,0.12),8)
		_halo(globe,1.08)
	_box(UP*3.94,Vector3(4.67,0.11,0.33),METAL)
	_sign("PIER  •  7",Vector3(0,3.45,0.117),0.007,METAL)
	_at(0,0)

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

func _harbor() -> void:
	for i in range(26):
		_box(Vector3(26.2+i*0.4, -0.1, -10), Vector3(0.389, 0.2, 4.4),
			WOOD.lightened(_rng.randf_range(0.12, 0.34)))
	for z in [-12, -8]:
		for x in [26, 29, 32, 35.9]:
			_tube(Vector3(x, -1, z), 0.16, 0.16, 1.8, WOOD)
			_tube(Vector3(x, 0.66, z), 0.17, 0.17, 0.16, _lit(WHITE,0.33))
			_halo(Vector3(x,0.74,z),1.3)
		_box(Vector3(31, 0.52, z), Vector3(10, 0.09, 0.09), WHITE)
	for z in range(-37, 34, 2):
		if z < -12 or z > -8:
			_box(Vector3(25.9, 0.12, z), Vector3(0.42, 0.35, 1.97), WHITE)
	for i in range(7):
		var x := [31, 32, 41, 32, 52, 58, 39]
		var z := [7, -19, -3, 17, 4, 24, -34]
		_at(x[i], z[i], i * 0.42)
		var stripe: Color = ACCENTS[i%4]
		_box(Vector3(0,-0.48,0), Vector3(2,0.68,5.4), WHITE)
		_box(Vector3(0,-0.52,0), Vector3(2.04,0.2,5.44), stripe)
		_box(Vector3(0,0.07,0.65), Vector3(1.5,0.65,2.2), WHITE)
		_box(Vector3(0,0.16,0.65), Vector3(1.52,0.26,2.26), _lit(GLASS,0.59 if i%2 else 0.75))
		_box(Vector3(0,3.55,0), Vector3(0.1,7.3,0.1), WOOD)
		for side in [-1, 1]:
			var a := Vector3(0,0.72,0.17*side)
			var b := Vector3(0,0.72,2.5*side)
			var c := Vector3(0,6.95 if side > 0 else 5.5,0.17*side)
			for t in range(3):
				var color: Color = stripe if t == 1 and side < 0 else WHITE
				var v := (c-a)/3.0
				var w := (c-b)/3.0
				_face(a+t*v,b+t*w,b+(t+1)*w,a+(t+1)*v,color)
				_face(b+t*w,a+t*v,a+(t+1)*v,b+(t+1)*w,color)
	_at(0, 0)

# Facades face local +Z, with shopfronts on the ground floor and painted
# shutters above. The awning is shallow enough to walk under.
func _house(x: float, z: float, angle: float, width: float, levels: int, index: int) -> void:
	_at(x, z, angle)
	var color := _paint[index%4].lerp(Color("#a29786"),0.19)
	var accent: Color = ACCENTS[(index+1)%4]
	var h := 3.6 + levels * 2.85
	var center := Vector3(0, h/2, -4.5)
	var size := Vector3(width-0.04, h, 9)
	_box(center, size, color)
	_wall(center+Z*0.12, size+Z*0.24)
	_wall(Vector3(0, 3.07, 0.7), Vector3(width-0.6, 0.71, 1.5))
	_box(Vector3(0, 0.22, -4.5), Vector3(width, 0.53, 9.1), color.darkened(0.24))
	_box(Vector3(0, 3.46, -4.5), Vector3(width+0.03, 0.21, 9.17), WHITE)
	_box(Vector3(0, h, -4.5), Vector3(width+0.12, 0.26, 9.3), WHITE)
	for side in [-1, 1]:
		_box(Vector3(0, h+0.75, -4.5+side*2.4), Vector3(width, 0.23, 5.0),
			Color("#394248").lightened((index%3)*0.048), Basis(X, 0.24*side))
	_box(Vector3(-width*0.27, h+1.25, -3), Vector3(0.86, 1.6, 0.88), color)
	_box(Vector3(-width*0.27, h+2.11, -3), Vector3(1.06, 0.17, 1.05), ROOF)
	# Painted clapboard, dentils and deep corner boards.
	for j in range(levels*14):
		_tile(UP*(3.62+0.201*j)+Z*0.016,X*width*0.496,UP*0.009,color.darkened(0.23))
	for side in [-1,1]:
		_box(Vector3(side*(width/2-0.15),h/2,0.05),Vector3(0.19,h,0.23),WHITE)
		_box(Vector3(side*(width/2-0.31),1.67,0.09),Vector3(0.16,3.31,0.24),accent)
	for j in range(16):
		_box(Vector3((j-7.5)*width/16,h-0.26,0.09),Vector3(0.14,0.29,0.31),WHITE)
	_box(Vector3(0,h-0.45,0.13),Vector3(width,0.092,0.31),accent)
	_box(Vector3(0,h+0.17,0.16),Vector3(width+0.05,0.09,0.42),accent)
	var columns := maxi(2, roundi(width/2.95))
	var spacing := width/columns
	for i in range(columns):
		var pos := X*((i+0.5)*spacing-width/2)
		var door := i == columns/2
		var height := 2.63 if door else 2.06
		var w := 1.47 if door else spacing-0.44
		_box(pos + Vector3(0, 2.64-height*0.5, 0.07), Vector3(w, height, 0.15), METAL)
		var dim := 0.58 if door else 0.42 + (i+index)%4*0.09
		_tile(pos + Vector3(0, 2.64-height*0.5, 0.152), X*(w/2-0.09), UP*(height/2-0.11), _lit(GLASS,dim))
		_tile(pos + Vector3(0, 2.25, 0.16), X*(w/2-0.09), UP*0.255, _lit(Color("#566775"),dim-0.12))
		_box(pos + Vector3(0, 2.64-height*0.5, 0.164), Vector3(0.065, height, 0.04), METAL)
		if door:
			_box(pos+Vector3(0.45, 1.16, 0.19), Vector3(0.065, 0.43, 0.09), Color("#ffd169"))
			_box(pos+Vector3(0, 0.03, 0.31), Vector3(1.82, 0.09, 0.65), accent)
		else:
			_box(pos+Vector3(0, 0.59, 0.14), Vector3(w+0.19, 0.14, 0.32), WHITE)
			# A small window display gives each storefront its own accent.
			_tile(pos+Vector3(-0.31,1.33,0.162),X*0.23,UP*0.34,WHITE)
			_tile(pos+Vector3(-0.31,1.4,0.166),X*0.184,UP*0.2,accent)
			_tile(pos+Vector3(-0.31,1.1,0.166),X*0.152,UP*0.029,METAL)
			for k in range(3):
				var block_height := 0.15+0.11*((k+i+index)%3)
				_tile(pos+Vector3(0.18+k*0.21,0.71+block_height/2,0.165),X*0.09,
					UP*(block_height/2),ACCENTS[(k+index)%4])
		var frame := _frame
		if i == 0 or i == columns-1:
			for side in [-1,1]:
				var roof_basis := Basis(Z,-side*0.55)
				_box(pos+Vector3(side*0.59,h+0.41,0.4),Vector3(1.53,0.15,1.08),WHITE,roof_basis)
				_box(pos+Vector3(side*0.59,h+0.51,0.4),Vector3(1.6,0.11,1.16),accent,roof_basis)
			_face(pos+Vector3(-1.15,h,0.69),pos+Vector3(1.15,h,0.69),pos+Vector3(0,h+0.69,0.69),pos+Vector3(0,h+0.69,0.69),color)
			_disc(pos+Vector3(0,h+0.27,0.71),0.17,0.03,WHITE,10)
			_disc(pos+Vector3(0,h+0.27,0.73),0.11,0.02,GLASS,10)
		for floor_index in range(levels):
			var p := pos+UP*(4.94+floor_index*2.85)
			if i == 0 or i == columns-1:
				_frame = frame.translated_local(p+Z*0.754)
				_window(1.15, color, accent)
				for side in [-1,1]:
					_frame = frame.translated_local(p+Vector3(0.84*side,0,0.377)).rotated_local(UP,side*0.959)
					_window(0.925,color,accent)
				_frame = frame
			else:
				_frame = frame.translated_local(p+Z*0.04)
				_window(1.43,color,accent)
				_frame = frame
	var stripe := (width-0.67)/15.0
	for j in range(15):
		var awning: Color = accent if j%2 == 0 or index%3 else WHITE
		var px := (j-7)*stripe
		_box(Vector3(px, 3.05, 0.71), Vector3(stripe, 0.085, 1.47), awning, Basis(X, 0.34))
		_box(Vector3(px, 2.68, 1.39), Vector3(stripe, 0.26, 0.09), awning.darkened(0.16))
	if x == -8 or x == 8 or (z == -28 and x < -12):
		_box(Vector3(0,3.59,0.3),Vector3(width-0.11,0.45,0.29),accent)
		var shops := ["M A R K E T", "B O O K S", "F L O W E R S", "C O F F E E"]
		_sign(shops[index%4], Vector3(0,3.57,0.462),0.0045,WHITE)
	_at(0,0)

func _window(w: float, color: Color, accent: Color) -> void:
	var variation := _rng.randf_range(0.14,0.49)
	var glass := GLASS.lerp(Color("#74889c"),variation)
	if variation > 0.29:
		glass = _lit(glass,0.64 + 0.16*cos(_frame.origin.x*2.6+_frame.origin.y*4.3))
	_tile(Vector3.ZERO,X*w/2,UP*1.43,color)
	_tile(Z*0.012,X*(w/2-0.04),UP*1.08,accent)
	_tile(Z*0.033,X*(w/2-0.11),UP*0.94,glass)
	_tile(Vector3(0,0.56,0.048),X*(w/2-0.115),UP*0.37,glass.lightened(0.24))
	var left := X*(w/2-0.12)
	var base := Z*0.055
	_face(base-left-UP*0.58,base+left-UP*0.18,base+left+UP*0.02,base-left-UP*0.29,glass.lightened(0.09))
	for side in [-1,1]:
		_tile(X*side*(w/2-0.061)+Z*0.068,X*0.044,UP*1.07,WHITE)
		_tile(UP*side*1.01+Z*0.068,X*w/2,UP*0.058,WHITE)
	_tile(Z*0.071+UP*0.17,X*w/2,UP*0.036,WHITE)
	_tile(Z*0.072,X*0.019,UP*0.97,WHITE)
	_box(Vector3(0,-1.16,0.02),Vector3(w+0.06,0.12,0.24),WHITE)
	_tile(UP*1.28+Z*0.057,X*w/2,UP*0.055,accent)
	_at(0, 0)

func _streets() -> void:
	for j in range(3):
		_house(-8, 12+8*j, PI/2, 8, [1,2,2][j], j+3)
		_house(8, 12+8*j, -PI/2, 8, [2,1,2][j], j+2)
		_house(-34+j*8, -2, 0, 8, [2,3,1][j], j+1)
		_house(-34+j*8, 8, PI, 8, [3,1,2][j], j)
	for i in range(4):
		_house(-31+i*9, -28, 0, 9, [1,2,1,2,1,2][i], i+1)
	_house(-28, -17, PI/2, 10.5, 2, 3)
	_house(-28, -33, PI/2, 9, 3, 2)
	_house(-21, 22, PI, 8, 1, 1)
	_house(-31, 22, PI, 11, 2, 0)
	_car(-2.93, 11.35, 0, Color("#7a3434"))
	_car(2.85, 25.5, PI, Color("#597b85"))
	_car(-12.3, 0.93, PI/2, Color("#dd5241"))
	_car(10.25, 5.05, -PI/2, Color("#ecdfbe"))
	_car(-28.0, 5.13, -PI/2, Color("#207fbc"))

func _disc(center: Vector3, radius: float, depth: float, color: Color, sides: int) -> void:
	var a := X * radius
	for i in range(1, sides+1):
		var b := a.rotated(Z, TAU/sides)
		_face(center,center+a,center+b,center+b,color)
		_face(center+a,center-Z*depth+a,center-Z*depth+b,center+b,color)
		a = b

func _car(x: float, z: float, angle: float, tint: Color) -> void:
	_at(x, z, angle)
	_wall(UP*0.76, Vector3(1.93, 1.53, 4.14))
	_tile(UP*0.018, X*0.99, -Z*2.08, Color("#4c5964"))
	_box(UP*0.63, Vector3(1.84, 0.68, 3.97), tint)
	_box(Vector3(0,1.16,-0.27), Vector3(1.65,0.47,1.54), GLASS)
	_box(Vector3(0,1.44,-0.27), Vector3(1.71,0.13,1.63), tint)
	for side in [-1,1]:
		var a := Vector3(0,0.96,-0.27+1.42*side)
		var b := Vector3(0,1.4,-0.27+0.77*side)
		var glass := Color("#384c5b")
		_tile((a+b)*0.5,X*side*0.832,(b-a)*0.5,glass)
		_tile(a.lerp(b,0.8)+UP*0.008,X*side*0.8,(b-a)*0.09,glass.lightened(0.21))
		for k in [-1,1]:
			var offset: Vector3 = X*(k*0.831)
			_face(a+offset,b+offset,b+offset-UP*0.45,b+offset-UP*0.45,glass)
			_face(b+offset,a+offset,b+offset-UP*0.45,b+offset-UP*0.45,glass)
			_box((a+b)*0.5+offset,Vector3(0.07,0.07,0.86),tint,Basis(X,side*0.596))
			_box(Vector3(0.925*k,0.78,-0.44+side*0.54),Vector3(0.025,0.046,0.16),WHITE)
			_box(Vector3(0.936*k,0.51,0),Vector3(0.023,0.047,2.1),METAL)
	_box(Vector3(0,0.44,2.061),Vector3(0.46,0.15,0.03),WHITE)
	_box(Vector3(0.0,0.98,1.55),Vector3(1.6,0.045,0.76),tint.lightened(0.075))
	_box(Vector3(0,0.68,2), Vector3(0.6,0.21,0.07), METAL)
	_box(Vector3(0,0.73,2.04), Vector3(0.46,0.03,0.02), WHITE)
	_box(Vector3(0,0.64,2.04), Vector3(0.46,0.03,0.02), WHITE)
	_box(Vector3(0,1.23,-0.42), Vector3(1.73, 0.57, 0.12), tint)
	for side in [-1, 1]:
		_box(Vector3(0.59*side,0.72,1.99), Vector3(0.46,0.22,0.06), WHITE)
		_box(Vector3(0.59*side,0.72,-1.99), Vector3(0.46,0.22,0.06), Color("#bd2a22"))
		_box(Vector3(0,0.42,1.99*side), Vector3(1.9,0.18,0.13), METAL)
		_box(Vector3(0.9*side,1.05,0.76),Vector3(0.26,0.15,0.13),tint)
	for side in [-1,1]:
		_at(x,z,angle+side*PI/2)
		for k in [-1,1]:
			var wheel := Vector3(1.29*k,0.37,1.02)
			_disc(wheel,0.38,0.27,Color("#202a35"),12)
			_disc(wheel+Z*0.012,0.21,0.02,WHITE,12)
			_disc(wheel+Z*0.026,0.076,0.03,METAL,8)
	_at(0, 0)

func _arch(base: Vector3, w: float, h: float) -> void:
	var p := base+UP*h
	_disc(p,w*0.612,0.04,WHITE,16)
	var dim := 0.59+0.16*sin(base.x*2.68+base.y)
	_disc(p+Z*0.018,w*0.5,0.04,_lit(GLASS,dim-0.13),16)
	_tile(base+UP*h/2.0+Z*0.021,X*w*0.5,UP*h/2.0,_lit(GLASS,dim))
	for side in [-1,1]:
		_box(base+Vector3(w*0.554*side,h/2.0,0.02),Vector3(w*0.108,h,0.14),WHITE)
	_tile(p+Z*0.028,X*w*0.5,UP*0.024,WHITE)
	_tile(base+UP*(h/2.0+w*0.24)+Z*0.032,X*0.018,UP*(h/2.0+w*0.24),WHITE)

func _square() -> void:
	# Clock tower and tiled dome above the piazza.
	_at(1,-26.2)
	var stone := Color("#c8b495")
	_box(UP*6, Vector3(5.1,12,5), stone)
	for i in range(32):
		_tile(Vector3(0,i*0.36,2.505),X*2.52,UP*0.011,stone.darkened(0.2))
	# Warm brick arcade and clock tower on the waterfront.
	for i in range(4):
		_at(1,-26.2,i*PI/2)
		for side in [-1,1]:
			_box(Vector3(side*2.32,5.78,2.51),Vector3(0.33,11.54,0.22),WHITE)
			_box(Vector3(side*1.96,5.8,2.53),Vector3(0.12,11.55,0.13),WHITE)
			_box(Vector3(side*2.32,11.5,2.59),Vector3(0.48,0.43,0.41),WHITE)
		for j in [-1,0,1]:
			_arch(Vector3(j*1.17,4.29,2.56),0.78,1.91)
	_at(1,-26.2)
	for side in [-1,1]:
		var p := Vector3(side*4.97,0,-0.2)
		_wall(p+UP*3.04,Vector3(4.85,6.08,5.13))
		_box(p+UP*2.94,Vector3(4.75,5.88,5.0),Color("#905144"))
		for h in [0.19,3.49,5.61,5.92]:
			_box(p+UP*h,Vector3(4.91,0.19,5.22),WHITE)
		for k in range(24):
			_tile(p+Vector3(0,0.23*k,2.506),X*2.35,UP*0.009,Color("#b37c62"))
		for col in [-1,0,1]:
			var x: float = col*1.54
			_arch(p+Vector3(x,0.16,2.52),1.13,2.14)
			_arch(p+Vector3(x,3.78,2.52),0.94,0.98)
		_box(p+UP*6.13,Vector3(4.84,0.32,5.14),Color("#53655e"))
	_box(Vector3(0,3.76,2.83),Vector3(9.52,1.05,0.23),_lit(WHITE,0.45))
	_box(Vector3(0,4.31,2.86),Vector3(9.83,0.1,0.38),METAL)
	_sign(_district,Vector3(0,3.76,2.96),minf(0.011,0.173/maxi(1,_district.length())),METAL)
	_wall(UP*6, Vector3(5.25,12,5.3))
	for y in [0.32, 3.6, 7.62, 11.65]:
		_box(UP*y, Vector3(5.41,0.38,5.43), WHITE)
	_box(Vector3(0,1.68,2.53), Vector3(2.4,3.4,0.12), WOOD.darkened(0.41))
	_arch(Vector3(0,0.08,2.61),2.34,1.93)
	for i in range(4):
		_at(1,-26.2,i*PI/2)
		var clock := Vector3(0,9.67,2.6)
		_disc(clock,1.64,0.15,METAL,24)
		_disc(clock+Z*0.08,1.47,0.08,_lit(WHITE,0.36),24)
		for tick in range(12):
			var rotation := Basis(Z,tick*PI/6)
			_box(clock+Z*0.11+rotation.y*1.29,Vector3(0.08,0.19,0.056),METAL,rotation)
		_box(clock+Vector3(0,0.53,0.17), Vector3(0.18,1.31,0.06), METAL)
		_box(clock+Vector3(-0.36,0.14,0.19), Vector3(0.94,0.21,0.06), METAL, Basis(Z,-0.4))
	_at(1,-26.2)
	_box(UP*12.81,Vector3(4.43,2.28,4.43),stone)
	for side in range(4):
		_at(1,-26.2,side*PI/2)
		for window in [-1,0,1]:
			_arch(Vector3(window*1.14,12.08,2.24),0.76,1.07)
		_box(Vector3(0,13.94,0),Vector3(4.83,0.13,4.75),WHITE)
		var top := UP*16.8
		var a := Vector3(-2.4,14,2.4)
		var b := Vector3(2.4,14,2.4)
		_face(a,b,top,top,Color("#536b65"))
		for i in range(-4,5):
			var pos := Vector3(i*0.59,14,2.41)
			_face(pos,pos+X*0.045,top,top,Color("#819692"))
	_tube(UP*16.75,0.22,0.072,1.65,Color("#465653"))
	_tube(UP*18.38,0.15,0.05,0.33,Color("#bb944a"))
	# Fountain's circular base leaves room to approach its marker.
	_at(0,-13)
	_wall(UP*0.33,Vector3(5.9,0.67,5.9))
	_wall(UP*1.9,Vector3(1.8,3.8,1.8))
	_tube(UP*-0.025, 6.26, 6.26, 0.04, Color("#b97753"), 24)
	_tube(UP*0.016, 5.95, 5.95, 0.015, Color("#ffe2b4"), 24)
	_tube(UP*0.032, 3.52, 3.52, 0.12, Color("#c6aa87"), 20)
	_tube(UP*0.15, 2.89, 3.2, 0.54, WHITE, 20)
	_tube(UP*0.69, 2.87, 2.87, 0.01, _sea, 20)
	_tube(UP*0.7, 0.58, 0.36, 1.18, WHITE)
	_tube(UP*1.88, 0.52, 1.48, 0.55, WHITE, 16)
	_tube(UP*2.43, 1.39, 1.39, 0.07, _sea.lightened(0.34), 16)
	_tube(UP*2.5, 0.31, 0.13, 1.08, WHITE)
	for i in range(10):
		_at(0,-13,i*TAU/10)
		_box(Vector3(1.61,1.56,0), Vector3(0.072,1.81,0.12), _sea.lightened(0.43), Basis(Z,0.19))
		_box(Vector3(0.51,3.1,0), Vector3(0.065,1.33,0.07), _sea.lightened(0.53), Basis(Z,0.73))
		_box(Vector3(1.86,0.72,0), Vector3(0.41,0.07,0.18), WHITE)
	_at(0,0)
	# Café terrace with sunshades and wooden tables.
	for x in [-25.0,-17.0]:
		for z in [-24.2,-17.2]:
			var p := Vector3(x,0,z)
			_wall(p+UP*1.5, Vector3(2.7,3,2.5))
			_tube(p,0.086,0.086,2.5,METAL)
			_tube(p+UP*0.84,0.85,0.85,0.13,WOOD)
			_tube(p+UP*2.47,1.89,0.13,0.66,ACCENTS[0] if z < -20 else ACCENTS[3],8)
			_tube(p+UP*2.88,0.81,0.24,0.26,WHITE,8)
			for side in [-1,1]:
				_box(p+Vector3(0,0.31,side*1.1),Vector3(0.53,0.62,0.46),WOOD)
				_box(p+Vector3(0,0.73,side*1.29),Vector3(0.53,0.66,0.07),WHITE)

func _palm(x: float, z: float, h: float) -> void:
	_at(x, z, _rng.randf_range(0, TAU))
	_wall(UP*h*0.5, Vector3(0.7, h, 0.7))
	_tube(UP*-0.03, 0.84, 0.84, 0.11, Color("#af946f"))
	_tube(UP*0.08, 0.69, 0.69, 0.04, Color("#855738"))
	_tube(UP*0.12, 0.29, 0.15, h, Color("#956341"), 7)
	for j in range(7):
		var r := 0.317-0.016*j
		_tube(UP*(0.29+j*h/7), r-0.03, r, 0.13, Color("#bc8251"), 7)
	var crown := UP*h
	for i in range(12):
		var out := X.rotated(UP, i*TAU/12)
		var side := out.cross(UP)
		var span := _rng.randf_range(2.12,2.94) if i%2 == 0 else 1.86
		var lift := _rng.randf_range(0.28,0.86) if i%2 == 0 else 1.47
		var tint := Color("#1a342b").lerp(Color("#738848"), lift/1.8)
		var middle := crown + out*span*0.51 + UP*lift
		var tip := crown + out*span + UP*(lift-1.13)
		for sign_side in [-1,1]:
			var rim: Vector3 = middle+side*0.44*sign_side-UP*0.19
			var a := crown if sign_side > 0 else tip
			var b := tip if sign_side > 0 else crown
			_face(a,rim,middle,middle,tint)
			_face(middle,rim,b,b,tint)
			_face(a,middle,rim,rim,tint.darkened(0.09))
			_face(middle,b,rim,rim,tint.darkened(0.09))
			tint = tint.darkened(0.17)
	_at(0,0)

# COLOR.a is a brightness mask for the surface shader, never transparency.
func _lit(base: Color, dim: float) -> Color:
	if not _rain:
		return base
	var glow := Color("#fff1cc").lerp(Color("#f0a153"),dim)
	glow.a = dim
	return glow

func _halo(center: Vector3, diameter: float) -> void:
	if not _rain:
		return
	if _halo_mesh == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0,0.11,0.24,0.49,0.73,1.0])
		ramp.colors = PackedColorArray([
			Color(1.0,0.84,0.58,0.66), Color(1.0,0.68,0.36,0.49),
			Color(1.0,0.57,0.24,0.26), Color(1.0,0.46,0.15,0.094),
			Color(1.0,0.42,0.13,0.026), Color(1.0,0.42,0.13,0.0)])
		var texture := GradientTexture2D.new()
		texture.width = 96
		texture.height = 96
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5,0.5)
		texture.fill_to = Vector2(1.0,0.5)
		texture.gradient = ramp
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = texture
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.disable_fog = true
		_halo_mesh = QuadMesh.new()
		_halo_mesh.size = Vector2.ONE
		_halo_mesh.material = mat
	var halo := MeshInstance3D.new()
	halo.mesh = _halo_mesh
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = _frame*center
	halo.scale = Vector3.ONE*diameter
	add_child(halo)

func _lamp(x: float, z: float) -> void:
	var p := Vector3(x,0,z)
	_wall(p+UP*1.91,Vector3(0.42,3.82,0.42))
	_tube(p,0.22,0.16,0.61,METAL,8)
	_tube(p+UP*0.61,0.076,0.055,2.7,METAL,8)
	_tube(p+UP*3.31,0.19,0.36,0.61,_lit(Color("#fff3b3"),0.15),6)
	_halo(p+UP*3.62,4.72)
	if _rain and Vector2(x,z) in LIT_POLES:
		var bulb := OmniLight3D.new()
		bulb.position = p+UP*3.4
		bulb.light_color = Color("#ffbc76")
		bulb.light_energy = 4.7
		bulb.omni_range = 8.15
		bulb.omni_attenuation = 1.37
		bulb.shadow_enabled = false
		add_child(bulb)
	_tube(p+UP*3.92,0.45,0.09,0.3,METAL,6)
	_tube(p+UP*4.22,0.052,0.043,0.16,METAL,6)

func _tree(x: float,z: float,h: float) -> void:
	var p := Vector3(x,0,z)
	_wall(p+UP*h/2,Vector3(0.43,h,0.43))
	_box(p,Vector3(1.32,0.065,1.32),Color("#42382e"))
	for i in range(-5,6):
		_box(p+Vector3(0.11*i,0.04,0),Vector3(0.043,0.012,1.24),METAL)
	_tube(p,0.19,0.083,h,Color("#523c2c"),7)
	for j in range(5):
		var theta := TAU*j/5.0
		var branch := Basis(UP,theta)*Basis(Z,0.64)
		_box(p+UP*(h-1.68)+branch.y*0.87,Vector3(0.122,1.85,0.122),Color("#59473b"),branch)
		for k in range(5):
			var offset := Vector3(_rng.randf_range(-0.95,0.95), _rng.randf_range(-0.39,1.23), _rng.randf_range(-0.79,0.79))
			var center := p+UP*(h-1.71)+branch.y*1.85+offset
			var r := _rng.randf_range(0.56,1.04)
			var leaves := Color("#203f23").lerp(Color("#8e9a49"),(offset.y+0.5)*0.49)
			_tube(center-UP*r*0.68,r*0.29,r,r*0.77,leaves.darkened(0.16),6)
			_tube(center+UP*r*0.09,r,r*0.56,r*0.73,leaves,6)
			for l in range(3):
				var leaf := center+X.rotated(UP,(k+l*3.0)*0.7)*r*0.92+UP*(l-1)*0.27
				_tube(leaf-UP*0.22,0.13,0.39,0.28,leaves.darkened(0.25),5)
				_tube(leaf+UP*0.06,0.39,0.17,0.35,leaves,5)

func _coffee_stand() -> void:
	# A low kiosk keeps the bridge visible above the counter.
	_at(12.96,-12.8,0.37)
	var enamel := Color("#21514a")
	_wall(UP*1.54,Vector3(4.4,3.1,2.4))
	_box(UP*0.58,Vector3(4.15,1.17,1.84),enamel)
	_box(UP*1.16,Vector3(4.49,0.13,2.29),WOOD)
	_box(Vector3(0,1.86,-0.86),Vector3(4.14,1.42,0.2),METAL)
	_box(Vector3(0,1.89,-0.73),Vector3(3.78,1.13,0.1),_lit(Color("#ad8b69"),0.55))
	for side in [-1,1]:
		_box(Vector3(1.95*side,1.84,0.82),Vector3(0.17,1.35,0.18),enamel)
		_box(Vector3(1.95*side,1.84,0),Vector3(0.1,1.35,1.56),_lit(GLASS,0.69))
		_box(Vector3(1.55*side,2.34,0.73),Vector3(0.48,0.095,0.28),_lit(WHITE,0.2))
		_halo(Vector3(1.55*side,2.31,0.78),1.8)
	for i in range(6):
		var p := Vector3(i*0.28-0.71,1.22,0.44)
		_tube(p,0.085,0.11,0.21,WHITE,8)
		_tube(p+UP*0.2,0.116,0.116,0.04,METAL,8)
	_box(UP*2.71,Vector3(4.33,0.6,2.18),enamel)
	_box(UP*3.07,Vector3(4.59,0.13,2.46),METAL)
	_box(Vector3(0,2.43,1.11),Vector3(4.28,0.038,0.05),_lit(WHITE,0.31))
	_sign("B A Y   C O F F E E",Vector3(0,2.73,1.11),0.0058,Color("#ffe2ad"))
	_box(Vector3(-1.33,1.77,0.66),Vector3(0.73,1.01,0.12),METAL)
	for i in range(5):
		_tile(Vector3(-1.33,2.03-i*0.13,0.73),X*(0.26-i*0.025),UP*0.013,WHITE)
	_at(0,0)

func _gardens() -> void:
	_coffee_stand()
	for p in [LIT_POLES[0],LIT_POLES[1],LIT_POLES[3],LIT_POLES[6]]:
		_lamp(p.x,p.y)
	for i in range(4):
		var p := Vector3(3.55-i*0.18,0,9.4+i*1.34)
		_wall(p+UP*0.36,Vector3(0.37,0.72,0.37))
		_box(p+UP*0.045,Vector3(0.49,0.086,0.49),Color("#2b3032"),Basis(UP,i*0.15))
		_tube(p+UP*0.083,0.196,0.046,0.64,Color("#f0661e"))
		_tube(p+UP*0.39,0.131,0.105,0.114,WHITE)
		_tube(p+UP*0.56,0.089,0.067,0.086,WHITE)

	for side in [-1,1]:
		for z in [8,18,28]:
			_tree(side*(6.36 if z == 8 else 5.15),z,_rng.randf_range(3.81,4.42))
			_lamp(side*4.78,z+4.35)
		if side == -1:
			_tree(-7.7,-7,4.3)
			_tree(-8.9,-19,4.9)
			_lamp(-4.9,-3.4)
			_lamp(-4.9,-20.2)
		for z in [-16,-10]:
			var p := Vector3(side*7.29,0,z)
			_wall(p+UP*0.56, Vector3(0.96,1.14,3.25))
			for f in [-1,1]:
				_box(p+Vector3(0,0.25,1.18*f),Vector3(0.57,0.49,0.18),METAL)
			for y in [0.58,0.79,1.0]:
				_box(p+Vector3(0.32*side,y,0),Vector3(0.09,0.17,3.19),WOOD)
			_box(p+UP*0.49,Vector3(0.74,0.1,3.18),WOOD.lightened(0.13))
	# A green edge to the promenade.
	for z in [-32,-21,-15,8,17,27]:
		_palm(22.83,z,_rng.randf_range(4.8,7.2))
		_lamp(24.98,z+1)
	for x in [-32,-25,-16,-10]:
		_palm(x,7.39,_rng.randf_range(4.1,5.9))
		_lamp(x-3,-1.12)
	for p in [Vector2(-13,-16),Vector2(-11,-23),Vector2(-26,29),Vector2(-20,26),Vector2(15,-28),Vector2(13,-31)]:
		_tree(p.x,p.y,4.21)
	for p in [Vector2(11,-17),Vector2(13,-23),Vector2(-13,-20),Vector2(-24,27),Vector2(-30,25)]:
		var pos := Vector3(p.x,0,p.y)
		_wall(pos+UP*0.67,Vector3(3.7,1.34,1.86))
		_box(pos+UP*0.32,Vector3(3.7,0.65,1.86),WHITE)
		for i in range(8):
			var q := pos+Vector3(-1.38+(i%4)*0.88,0.87,(i/4-0.5)*0.89)
			_tube(q-UP*0.31,0.71,0.49,_rng.randf_range(0.57,0.92),Color("#55993d").lightened(0.048*i),6)
			_box(q+UP*0.43, Vector3.ONE*0.22, Color("#ff7774"))

func _material() -> Material:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://surfaces.gdshader")
	mat.set_shader_parameter("weathering", get_parent().weathering)
	mat.set_shader_parameter("raining", _rain)
	return mat
