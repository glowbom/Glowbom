extends "res://scenery.gd"
## Beyond the two walkable shores. All distances share the bridge's coordinates.

const FREIGHTER := Vector2(137, 37)
const FERRY := Vector2(225, -96)
var lights := SurfaceTool.new()
var ridge := FastNoiseLite.new()
var evening := false


func build(config: Dictionary) -> void:
	_rng.seed = 7689
	ridge.seed = 1922
	ridge.frequency = 0.019
	ridge.fractal_octaves = 4
	evening = config.time == "sunset"
	add_child(_solid)
	add_child(_edges)
	_rain = get_parent()._rain
	_light_direction = get_parent()._light_direction
	_surface = get_parent()._surface
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	if _rain:
		lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	_headlands()
	_islands()
	_city()
	_ship(FREIGHTER, Vector2(-0.6, 0.8), true)
	_ship(FERRY, Vector2(-0.8, -0.6), false)
	_coast(_mesh, _surface)
	if _rain:
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		_coast(lights, paint)
	_water(Color(config.water))


func _coast(batch: SurfaceTool, material: Material) -> void:
	batch.set_material(material)
	var coast := MeshInstance3D.new()
	coast.mesh = batch.commit()
	coast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(coast)
	batch.clear()


func _glow(p: Vector3, u: Vector3, v: Vector3, color: Color) -> void:
	lights.set_color(color)
	for point in [p-u-v, p+u+v, p+u-v, p-u-v, p-u+v, p+u+v]:
		lights.add_vertex(_frame * point)


# Irregular contours cut into cliffs at the waterline and round off at the crest.
func _hill(center: Vector3, width: float, height: float, depth: float, tint: Color, rings := 10, village := false) -> void:
	var sides := rings * 5
	var last := PackedVector3Array()
	for j in rings + 1:
		var row := PackedVector3Array()
		var t := j / float(rings)
		for i in sides:
			var angle := TAU * i / sides
			var offset := Vector3(width*cos(angle), 0, depth*sin(angle)) * (1.0-t)
			var p := center + offset
			var n := ridge.get_noise_2d(p.x, p.z)
			p += offset * (n*0.16 + 0.035*cos(7.0*angle))
			p.y += height * (sin(t*1.84) + n*0.245*smoothstep(0.0, 0.4, t)) - 2.0
			row.append(p)
		if j > 0:
			for i in sides:
				var k := (i + 1) % sides
				var p := last[i]
				var scrub := ridge.get_noise_2d(p.x*1.4, p.z*1.4)
				var color := tint.lerp(Color("#cbad80"), clampf(0.35+scrub*0.64, 0.0, 0.86))
				if j <= 2:
					color = color.lerp(Color("#625952"), 0.65-0.43*scrub)
				color = color.darkened(_rng.randf_range(0.0, 0.08))
				if j < rings:
					_face(p, row[i], row[k], last[k], color)
				else:
					_face(p, row[i], last[k], last[k], color)
				if village and j in [2,3] and i*2 < sides:
					# Anchor the hillside houses at the actual terrain vertices.
					_box(p, Vector3(4.2, 3.8, 4.6), Color("#d4c3ab"))
					_box(p+UP*1.8, Vector3(4.4, 0.6, 4.9), Color("#964b35"))
				if j == 1 and height > 18.0:
					# A narrow line of breakers along the foot of the rocks.
					var a := p.lerp(row[i], -p.y/(row[i].y-p.y))
					var b := last[k].lerp(row[k], -last[k].y/(row[k].y-last[k].y))
					var shore := (p-center).normalized() * _rng.randf_range(0.4, 1.65)
					_face(a+shore, a+UP*0.16, b+UP*0.16, b+shore, Color("#aec7c5"))
		last = row


func _headlands() -> void:
	# East Bay and the hazy hills above Sausalito.
	for i in range(-4, 6):
		_hill(Vector3(2255, 0, i*248), 225, _rng.randf_range(25, 47), 300, Color("#526074"), 5)
	for i in range(-3, 4):
		_hill(Vector3(i*209, 0, -657), 218, _rng.randf_range(49, 95), 213, Color("#57604b"), 6)
	# The valley between the two ridges of Marin opens toward the highway.
	_hill(Vector3(-356,0,-369), 210, 94, 182, Color("#6f7043"))
	_hill(Vector3(-240,0,-312), 113, 68, 126, Color("#646937"))
	_hill(Vector3(-90,0,-487), 193, 56, 111, Color("#70713e"))
	_hill(Vector3(88,0,-458), 103, 56, 113, Color("#7c713d"))
	_hill(Vector3(205,0,-372), 120, 47, 136, Color("#595e35"))
	_hill(Vector3(153,0,-282), 91, 23, 57, Color("#545c32"))
	_hill(Vector3(332,0,-520), 130, 28, 230, Color("#566137"), 9, true)
	_hill(Vector3(461,0,-466), 120, 34, 140, Color("#657348"), 9, true)
	# Presidio bluffs, the shorter ridges behind Fort Point and the city coast.
	_hill(Vector3(-288,0,391), 169, 39, 162, Color("#4f663e"))
	_hill(Vector3(-145,0,324), 94, 46, 122, Color("#435a38"))
	_hill(Vector3(-50,0,472), 228, 34, 115, Color("#3d5030"))
	_hill(Vector3(126,0,451), 126, 25, 74, Color("#3f583a"))
	_hill(Vector3(235,0,476), 107, 28, 94, Color("#647042"))
	_harbor()


func _harbor() -> void:
	# The curving shore road, pier and breakwater below the Marin hills.
	var point := Vector3(55,1.3,-249)
	for next in [Vector3(87,1.3,-252),Vector3(125,1.3,-229),Vector3(162,1.3,-222),
			Vector3(186,1.3,-230),Vector3(217,1.3,-250)]:
		_beam(point-UP, next-UP, 9, Color("#645e55"), 2.0)
		_beam(point, next, 4.5, Color("#b2aa94"), 0.2)
		point = next
	_box(Vector3(90,0.4,-231),Vector3(3,1.2,41),Color("#92816b"))
	for i in 26:
		var p := Vector3(86+i*1.95,0.24,-212-0.023*i*i)
		_box(p, Vector3(2.9, 1.15+sin(i)*0.28, 2.9), Color("#867f75"))
	# Slender masts rise above the floating docks.
	for row in 2:
		var start := Vector3(90,0.36,-222-9*row)
		_box(start+X*8, Vector3(17,0.55,1.2), Color("#ac9885"))
		for i in 6:
			var p := start + X*(2+2.3*i) + Z*2.8
			_box(p, Vector3(1.48,0.87,4.2), Color("#eee7d8"))
			_box(p+UP*2.7, Vector3(0.13,5.8+0.72*sin(i),0.13), Color("#cac9bb"))


func _islands() -> void:
	_hill(Vector3(619,0,-124), 126, 29, 96, Color("#647049"))
	_hill(Vector3(1855,0,413), 99, 29, 78, Color("#536245"), 7)
	# Alcatraz, the pale cellhouse and lighthouse against the farther hills.
	var rock := Vector3(418,0,96)
	_hill(rock, 13, 6, 26, Color("#747359"), 6)
	_box(rock+UP*4.2, Vector3(6, 2.6, 15), Color("#bab59c"))
	_box(rock+Vector3(-3,3,11), Vector3(5, 2.8, 6), Color("#998b73"))
	var tower := rock+Vector3(-3,5,6)
	_box(tower, Vector3(1.3, 7.5, 1.3), Color("#f1e9d4"))
	_box(tower+UP*4, Vector3(1.65, 0.9, 1.65), Color("#484b4f"))
	_bay_bridge()


# West span, looking out from Rincon Point toward Yerba Buena Island.
# The long spans share a concrete anchorage between the second and third towers.
const STEEL := Color("#505a63")
const GIRDER := Color("#37424c")
const CABLE := Color("#74808b")
const PIER := Color("#948e80")
const TOWERS := [236,411,597,772]
const BAY_BASE := Vector3(1102,0,843)
const BAY_YAW := 0.505

func _bay_bridge() -> void:
	_frame = Transform3D(Basis(UP,BAY_YAW),BAY_BASE)
	for h in [17.8,20.48]:
		_box(Vector3(430,h,0),Vector3(880,0.52,10.1),GIRDER)
	for s: int in [22,62,102,140,178,504,856]:
		var anchor := s==504 or s==140 or s==856
		var width := 10.6 if anchor else 3.4
		_box(Vector3(s,9,0),Vector3(width,18,12.2),PIER)
		_box(Vector3(s,17.66,0),Vector3(width+0.54,0.84,12.8),STEEL)
		_box(Vector3(s,1.05,0),Vector3(width+1.04,2.41,13.5),GIRDER)
		if anchor:
			_box(Vector3(s,21.7,0),Vector3(9,3.7,12.8),PIER)
			_box(Vector3(s,23.64,0),Vector3(9.6,0.36,13.41),GIRDER)
	for tower: int in TOWERS:
		_bay_tower(tower)
	for side: float in [-1.0,1.0]:
		var edge := side*5.19
		for h in [17.52,20.74,21.18]:
			_box(Vector3(430,h,edge),Vector3(880,0.26,0.4),CABLE)
		for span in [[140,236,24,53],[236,411,53,53],[411,504,53,24],
				[504,597,24,53],[597,772,53,53],[772,856,53,24]]:
			var count := 36 if span[2]==span[3] else 19
			var last := Vector3(span[0],span[2],edge)
			for i in range(1,count+1):
				var t := float(i)/count
				var drop := 29.5 if count==36 else 6.5
				var cable := Vector3(lerpf(span[0],span[1],t),lerpf(span[2],span[3],t)-drop*4*t*(1-t),edge)
				_beam(last,cable,0.32,STEEL)
				if i%3==0:
					_beam(cable,Vector3(cable.x,21,edge),0.124,STEEL)
				last = cable
	_frame = Transform3D.IDENTITY


func _bay_tower(s: int) -> void:
	var base := X*s
	_box(base+UP*1.04,Vector3(8.8,2.71,18),GIRDER)
	_box(base+UP*2.35,Vector3(7,1.42,16.2),PIER)
	for side: float in [-1.0,1.0]:
		var foot := base+Z*side*6.05
		_box(foot+UP*3.46,Vector3(5.1,3.17,4.18),PIER)
		_beam(foot+UP*4,base+UP*53+Z*side*5.21,2.1,STEEL)
		_box(base+UP*52.87+Z*side*5.21,Vector3(2.24,1.19,2.06),GIRDER)
	for h in [5,15,21,31,41,51]:
		_box(base+UP*h,Vector3(1.78,0.91,11.51),STEEL)
		if h==15 or h==51:
			continue
		for side: float in [-1.0,1.0]:
			_beam(base+Vector3(0,h,side*5.45),base+Vector3(0,h+10,-side*5.45),0.71,STEEL)


func _city() -> void:
	_hill(Vector3(430,0,564), 240, 20, 171, Color("#847362"))
	_hill(Vector3(440,0,695), 218, 42, 157, Color("#4f5a44"), 7)
	# Lower residential blocks along the Marina shoreline.
	_box(Vector3(386,0.1,435), Vector3(198,2.2,123), Color("#747861"))
	for i in 35:
		var p := Vector3(304+i*5,0,390-8*sin(i*0.19))
		var h := _rng.randf_range(6,11)
		_box(p + UP*(h*0.5), Vector3(5.1,h,13), Color("#a9a293"))
	# The rise behind Telegraph Hill leaves room for the piers to the north.
	_box(Vector3(967,0.07,559),Vector3(301,2.38,482),Color("#89867a"))
	_box(Vector3(1085,0.1,777),Vector3(244,2.41,161),Color("#877c6a"))
	_hill(Vector3(1042,0,904),178,37,114,Color("#848469"),5,true)
	_box(Vector3(1180,0.16,831),Vector3(116,2.46,102),Color("#947d65"))
	for i in 11:
		var p := Vector3(1117+i*10.1,0,847+sin(i)*11.4)
		var height := 13.69+11.2*(cos(2.58*i)+1)
		_box(p+UP*height*0.5,Vector3(10.4,height,19),Color("#a58871"))
		_box(p+UP*height,Vector3(10.53,0.38,19.3),WHITE)
		for j in range(3,int(height),4):
			_box(p+Vector3(0,j,-9.57),Vector3(8.9,1.72,0.18),GLASS)
	_hill(Vector3(945,0,378), 96, 31, 58,Color("#798155"),6,true)
	_tube(Vector3(945,27,378),2.92,2.1,18,WHITE)
	_tube(Vector3(945,43.75,378),2.8,2.8,3.25,WHITE)
	_tube(Vector3(945,46.9,378),3.01,2.85,0.39,METAL)
	# Telegraph Hill, the downtown office towers and the financial district.
	var windows := RandomNumberGenerator.new()
	windows.seed = 559
	var palette := [Color("#69798b"),Color("#384955"),Color("#b1b0a7"),Color("#8b8173")]
	for j in 6:
		for i in range(-12,13):
			var p := Vector3(915+j*31,0,565+i*14.6)
			var center := 1.0-smoothstep(6,169,absf(p.z-553))
			var h := _rng.randf_range(8,20)+center*_rng.randf_range(3,21+j*5)
			var color: Color = palette[_rng.randi_range(0,3)]
			_box(p+UP*h*0.5,Vector3(15.4,h,12.3),color)
			_box(p+UP*h,Vector3(10,1.7,8.5),color.lightened(0.13))
			for floor_index in range(5,int(h),4):
				if _rain and windows.randf()<0.35:
					_glow(p+UP*floor_index+X*7.75,Z*5.71,UP*0.89,Color("#ffd692"))
				else:
					_tile(p+UP*floor_index+X*7.75,-Z*5.71,UP*1.16,color.darkened(0.37))
	# The pale stepped crown of Salesforce Tower.
	var foot := Vector3(1054,0,592)
	for i in 24:
		var width := 9.82-0.009*i*i
		var next := 9.82-0.009*(i+1)*(i+1)
		var tint := Color("#526b7e") if i<21 else Color("#abbccc")
		_tube(foot+UP*i*3.62,width,next,3.62,tint,10)
		_tube(foot+UP*i*3.62,width+0.08,width+0.062,0.28,WHITE,10)
	var spire := Vector3(1022,0,434)
	var tip := spire + UP*69
	for i in 4:
		var side := Z.rotated(UP,PI*i/2)
		var across := X.rotated(UP,PI*i/2)
		_face(spire+side*9-across*9,spire+side*9+across*9,tip,tip,Color("#d9cfc1"))
	_box(spire+UP*26, Vector3(9.1,45,4.7), Color("#c0b7a9"))
	_box(tip,Vector3(0.54,11,0.54),WHITE)


func _ship(center: Vector2, heading: Vector2, cargo: bool) -> void:
	var forward := Vector3(heading.x, 0, heading.y)
	_frame = Transform3D(Basis(forward,UP,forward.cross(UP)), Vector3(center.x,0,center.y))
	var size := 1.0 if cargo else 0.4
	_frame.basis = _frame.basis.scaled(Vector3.ONE*size)
	var hull := Color("#262c33") if cargo else Color("#e6e5db")
	var cabin := Color("#e4e2d2")
	_box(Vector3(-1.5,0.72,0),Vector3(19,1.78,4.5),hull)
	_box(Vector3(-1.5,0.04,0),Vector3(19.1,0.43,4.54),Color("#873832"))
	var bow := Vector3(12,2.05,0)
	for side in [-1.0,1.0]:
		var rim := Vector3(8,1.6,side*2.25)
		var start := rim-UP*1.75
		var end := bow-Vector3(1,2.2,0)
		if side > 0:
			_face(start,end,bow,rim,hull)
			_face(rim,bow,Vector3(8,1.6,-2.25),Vector3(8,1.6,-2.25),hull)
		else:
			_face(end,start,rim,bow,hull)
	var cabin_x := -7.5 if cargo else 0.0
	var length := 3.3 if cargo else 15.5
	_box(Vector3(cabin_x,2.85,0), Vector3(length,2.8,3.5), cabin)
	_box(Vector3(cabin_x,3.58,0), Vector3(length+0.1,0.72,3.62), Color("#34414b"))
	_box(Vector3(cabin_x,4.32,0), Vector3(length+0.6,0.28,4.1), cabin)
	_box(Vector3(cabin_x,5.02,0), Vector3(0.2,2.4,0.2), cabin)
	if cargo:
		_box(Vector3(-9.8,3.3,0), Vector3(1.2,3.6,2.1), Color("#201f23"))
		for row in 2:
			for i in 4:
				var tint := Color("#934435") if i%3 else Color("#5b6769")
				_box(Vector3(-4+i*3.3,2.12,row*2-1), Vector3(3.1,1.08,1.9), tint)
		_box(Vector3(1,3.3,0),Vector3(0.32,3.6,0.32),Color("#312f2d"))
	if _rain:
		_glow(Vector3(cabin_x,5.8,0),X*0.65,UP*0.4,Color("#f7da97"))
	_frame = Transform3D.IDENTITY


func _water(color: Color) -> void:
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://tide.gdshader")
	var world := get_parent().get_parent()
	shader.set_shader_parameter("waves", world.weathering)
	shader.set_shader_parameter("speed", 1.0 if world.motion else 0.0)
	shader.set_shader_parameter("sea", color.lerp(Color("#0b1b29"),0.78) if _rain else color)
	var horizon := Color("#ffcc9a" if evening else "#b2def4")
	shader.set_shader_parameter("horizon", Color("#45607d") if _rain else horizon)
	shader.set_shader_parameter("freighter", FREIGHTER)
	shader.set_shader_parameter("ferry", FERRY)
	shader.set_shader_parameter("rain", _rain)
	shader.set_shader_parameter("sunset", evening)
	var plane := PlaneMesh.new()
	plane.size = Vector2(5400,5400)
	plane.material = shader
	var bay := MeshInstance3D.new()
	bay.mesh = plane
	bay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bay)
