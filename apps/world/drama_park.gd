extends RefCounted
## KTEL, the loop around the springs and the civic buildings on Ippokratous.
const Waterfowl = preload("res://drama_birds.gd")
const X := Vector3.RIGHT
const UP := Vector3.UP
const Z := Vector3.BACK
const GLASS := Color("#36424b")
const TRIM := Color("#f3ebd9")
const IRON := Color("#222e30")
const PALE := Color("#c5bda4")
const BRICK := Color("#aa5b45")
const WATER := 0.27

static func pool(r,config: Dictionary) -> void:
	var world = r.get_parent()
	var water := ShaderMaterial.new()
	water.shader=preload("res://springs.gdshader")
	water.set_shader_parameter("tint",Color(config.water))
	water.set_shader_parameter("speed",1.0 if world.motion else 0.0)
	water.set_shader_parameter("ripples",world.weathering)
	var mist := ShaderMaterial.new()
	mist.shader=preload("res://mist.gdshader")
	mist.set_shader_parameter("vapor",world.weathering)
	mist.set_shader_parameter("speed",1.0 if world.motion else 0.0)
	for i in 7:
		var mesh := PlaneMesh.new()
		mesh.size=Vector2(103,46) if i==0 else Vector2(79,32)
		mesh.material=water if i==0 else mist
		var layer := MeshInstance3D.new()
		layer.mesh=mesh
		layer.position=Vector3(-185,WATER+i*0.172,-110)
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(layer)

static func station(r) -> void:
	var wall := Color("#d8b78f")
	r._masonry(Vector3.ZERO,Vector3(14.8,6.8,6.7),wall)
	for j in 6:
		var p := Vector3((j-2.5)*2.21,1.49,3.37)
		r._tile(p, X*1.05,UP*1.45,GLASS)
		r._tile(p+UP*0.52+Z*0.03,X*1.05,UP*0.042,TRIM)
		r._tile(p+Z*0.04,X*0.036,UP*1.46,TRIM)
		r._tile(p+UP*3.38,X*1.01,UP*1.15,Color("#a05d4c"))
		r._tile(p+UP*3.24+Z*0.02,X*0.53,UP*0.63,GLASS)
		r._tile(p+UP*3.49+Z*0.035,X*0.54,UP*0.4,Color("#b37765"))
		r._box(p+UP*1.99,Vector3(2.2,0.47,0.33),Color("#765749"))
		for k in 7:
			r._box(p+Vector3((k-3)*0.27,1.98,0.21),Vector3(0.055,0.55,0.08),wall)
	r._box(Vector3(0,3.09,3.93),Vector3(14.96,0.17,1.82),IRON)
	r._box(UP*6.82,Vector3(15,0.24,6.97),TRIM)
	r._sign("ΚΤΕΛ   ΔΡΑΜΑΣ   Α.Ε.",Vector3(0,6.35,3.48),0.0095,Color("#11537c"))
	r._box(Vector3(0,1.42,3.45),Vector3(2.85,2.84,0.1),PALE)
	for s: float in [-1.0,1.0]:
		r._tile(Vector3(s*0.675,1.55,3.52),X*0.6,UP*1.16,GLASS)
		r._box(Vector3(s*0.18,1.24,3.61),Vector3(0.052,0.68,0.12),TRIM)
		r._tube(Vector3(s*6.71,-0.14,4.52),0.071,0.071,3.23,IRON,6)
		var old: Transform3D = r._frame
		r._frame=old.translated_local(Vector3(4.02*s,0,4))
		r._seat(IRON)
		r._frame=old
	r._box(Vector3(0,2.68,3.59),Vector3(2.89,0.46,0.12),Color("#125985"))
	r._caption("ΕΙΣΙΤΗΡΙΑ",Vector3(0,2.69,3.69),2.33,TRIM)

static func _hotel(r) -> void:
	# The lake façade has two blue-grey lower levels, three ochre storeys
	# above a white string course, a tiled roof and deep window reveals.
	r._frame=Transform3D(Basis.IDENTITY,Vector3(-166,1,-138.6))
	var stone := Color("#e1b580")
	var base := Color("#899595")
	r._masonry(Vector3.ZERO,Vector3(44.24,6.04,12.2),base)
	r._box(UP*10.36,Vector3(44.24,8.96,12.2),stone)
	r._roof(UP*14.95,22.62,6.53,1.92,Color("#955745"))
	for floor_y: float in [0.28,5.94,14.68]:
		r._box(UP*floor_y,Vector3(44.58,0.19,12.53),TRIM)
	for j in 17:
		var x := (j-8)*2.6
		for k in 5:
			var p := Vector3(x,1.44+k*2.98,6.13)
			r._tile(p,X*0.625,UP*0.874,TRIM)
			r._tile(p+Z*0.025,X*0.506,UP*0.755,GLASS)
			r._tile(p+Z*0.038,X*0.023,UP*0.75,IRON)
			r._tile(p+Z*0.04+UP*0.24,X*0.51,UP*0.025,IRON)
			r._box(p-UP*0.89,Vector3(1.48,0.1,0.36),TRIM)
			r._box(p+UP*0.89,Vector3(0.23,0.29,0.15),TRIM)
		if j%2==0:
			r._tube(Vector3(x-1.29,0,6.21),0.063,0.07,14.93,Color("#826954"),6)
	for side: float in [-1.0,1.0]:
		for j in 4:
			for k in 5:
				var p := Vector3(side*22.16,1.44+k*2.98,(j-1.5)*2.64)
				r._tile(p,-Z*side*0.61,UP*0.87,TRIM)
				r._tile(p+X*0.023*side,-Z*side*0.52,UP*0.76,GLASS)
	r._box(Vector3(-5.2,1.46,6.29),Vector3(3.3,2.95,0.43),IRON)
	r._box(Vector3(-5.2,3.44,7.25),Vector3(5.7,0.17,2.32),IRON)
	r._caption("THE HOTEL",Vector3(-5.2,3.96,6.44),5.7,TRIM)
	for side: float in [-1.0,1.0]:
		r._tube(Vector3(-5.2+side*2.49,0,8.24),0.059,0.059,3.45,IRON,7)
	# Low walled courtyard, brick surrounds and the small film centre.
	r._frame = r._local(17.92,-4.52)
	r._masonry(Vector3.ZERO,Vector3(9.05,2.73,0.63),Color("#cbb9a2"))
	for x: float in [-3.0,0.0,3.0]:
		r._tile(Vector3(x,1.44,0.33),X*1.15,UP*1.2,BRICK)
		r._tile(Vector3(x,1.44,0.35),X,UP*1.06,Color("#dcc6aa"))
	r._frame=r._local(18.72,-8.84)
	r._masonry(Vector3.ZERO,Vector3(12.6,5.34,8.6),Color("#eeede4"))
	r._box(UP*5.32,Vector3(12.75,0.15,8.73),PALE)
	r._sign("FILM FESTIVAL",Vector3(-1.05,3.15,4.35),0.0125,IRON)
	r._tile(Vector3(4.6,1.6,4.37),X*1.26,UP*1.6,GLASS)

static func _flock(r) -> void:
	var birds := Waterfowl.new()
	r.add_child(birds)
	var list := [[r._beside(15.19,2.49)+UP*0.586,1.0,"perched"]]
	for e in [[15.11,4.2,-1.1,"muscovy"],[15.32,5.7,2.3,"drake"],[15.36,6.6,2.7,"hen"],
			[15.38,5.1,1.8,"drake"],[15.39,8.1,2.4,"drake"],[15.33,8.5,2.05,"hen"],
			[15.44,7.3,2.55,"drake"],[15.43,5.79,2.61,"hen"],[15.56,4.2,0.83,"white"],
			[15.6,5.1,0.56,"white"],[15.62,3.74,0.4,"white"],[15.66,6.4,0.47,"white"],
			[15.76,8.7,-1.54,"goose"],[15.83,8.16,-1.49,"goose"],[15.85,10.3,-1.4,"gander"],
			[15.94,10.2,-1.74,"goose"],[11.74,5.6,-0.24,"white"],[11.95,5.3,0.57,"white"],
			[12.13,4.6,0.31,"white"],[8.16,5.14,1.2,"hen"],[8.21,6.8,1.93,"drake"]]:
		var p: Vector3 = r._beside(e[0],e[1])
		p.y=WATER
		list.append([p,e[2],e[3]])
	birds.build(list,r.get_parent().motion)

static func _civic(r) -> void:
	# Recessed portico of the courthouse.
	r._frame=r._local(38.1,-11.3)
	r._masonry(Vector3.ZERO,Vector3(26,7.7,10),Color("#beb69f"))
	for i in 12:
		var p := Vector3((i-5.5)*2.08,4.2,5.01)
		r._tile(p,X*0.78,UP*1.92,GLASS)
		r._tile(p+UP*0.75+Z*0.024,X*0.78,UP*0.038,TRIM)
		r._box(p+Z*0.57-X,Vector3(0.57,7.9,1.27),PALE)
	r._caption("ΔΙΚΑΣΤΙΚΟ  ΜΕΓΑΡΟ",Vector3(0,8.33,6.62),10,IRON)
	r._box(Vector3(0,8.33,4.97),Vector3(26.8,0.74,3.23),TRIM)
	r._box(Vector3(0,0.41,5.24),Vector3(26.6,0.74,3.41),PALE)
	r._frame=r._local(45.69,31)
	r._masonry(Vector3.ZERO,Vector3(68,16.1,16.5),Color("#f6edd7"))
	for i in 5:
		var p := Vector3(0,1.53+3.05*i,8.28)
		r._tile(p,X*33,UP*1.02,GLASS)
		r._tile(p-Z*16.56,-X*32.55,UP*0.87,GLASS)
		for s: float in [-1.0,1.0]:
			r._tile(Vector3(s*34.03,p.y,0),-Z*6.79*s,UP*0.82,GLASS)
		for j in 28:
			r._box(p+X*(j-13.5)*2.4,Vector3(0.15,2.31,0.18),TRIM)
		r._box(p+UP*1.1,Vector3(68.1,0.46,0.66),TRIM)
	r._box(Vector3(0,9.1,9.56),Vector3(10.9,18.2,3.39),Color("#ddd6c1"))
	r._box(Vector3(0,14.94,11.42),Vector3(3.1,0.83,0.23),Color("#ad3238"))
	r._box(Vector3(0,14.94,11.42),Vector3(0.83,3.1,0.23),Color("#ad3238"))
	r._box(Vector3(0,3.7,13.2),Vector3(11.4,0.37,5.73),Color("#6c9baf"))
	r._caption("ΓΕΝΙΚΟ ΝΟΣΟΚΟΜΕΙΟ",Vector3(0,5.21,11.32),9.8,GLASS)
	r._frame=Transform3D.IDENTITY

static func _bird_box(r) -> void:
	# White waterbird-shaped box by the cobbled parapet in IMG_9291.
	r._frame=r._local(14.84,-2.87)
	r._box(UP*0.23,Vector3(0.66,0.48,0.62),TRIM)
	for s: float in [-0.125,0.125]:
		r._tube(UP*0.45+X*s,0.031,0.024,0.37,Color("#f2bd4d"),6)
		r._box(Vector3(s,0.49,0.08),Vector3(0.15,0.024,0.21),Color("#eeba46"))
	r._crown(UP*1.07,Vector3(0.37,0.42,0.46),TRIM)
	r._box(Vector3(0,1.1,0.41),Vector3(0.4,0.25,0.12),Color("#203964"))
	r._tube(UP*1.35,0.14,0.087,0.61,TRIM,7)
	r._crown(UP*2,Vector3(0.17,0.14,0.17),TRIM)
	r._box(Vector3(0,1.97,0.17),Vector3(0.16,0.07,0.26),Color("#eeba46"))
	r._frame=Transform3D.IDENTITY

static func build(r) -> void:
	_hotel(r)
	_flock(r)
	_civic(r)
	_bird_box(r)
	# The southern island and the narrow canal underneath the footbridge.
	r._box(Vector3(-186,0.24,-96.4),Vector3(38,0.96,13),Color("#758552"))
	r._box(Vector3(-176,0.28,-103.1),Vector3(18,1.22,0.82),PALE)
	r._box(Vector3(-120,0.4,-87.9),Vector3(24,1.14,7.7),Color("#89934f"))
	for x in [-186,-180,-172,-168]:
		r._frame=Transform3D(Basis.IDENTITY,Vector3(x,0.68,-102))
		r._tree(false,Color("#755035"))
	r._frame=r._local(9.58,9.83)
	r._frame.basis=r._frame.basis.rotated(UP,PI)
	r._masonry(Vector3.ZERO,Vector3(8.3,6.8,5.8),TRIM)
	for x: float in [-2.9,0.0,2.9]:
		r._tile(Vector3(x,3.42,2.93),X*0.79,UP*2.77,GLASS)
	for i in 13:
		r._box(Vector3(4.51,i*0.31,2.58-i*0.42),Vector3(1.24,0.12,0.46),IRON)
	for x: float in [-2.85,0.0,2.85]:
		r._tile(Vector3(x,3.58,-2.96),-X*0.73,UP*2.32,GLASS)
		r._tile(Vector3(x,3.87,-2.99),-X*0.74,UP*0.042,TRIM)
	for s: float in [-1.0,1.0]:
		for z: float in [-1.42,1.42]:
			r._tile(Vector3(4.19*s,3.33,z),-Z*0.62*s,UP*1.82,GLASS)
	r._box(UP*6.91,Vector3(8.46,0.2,5.91),TRIM)
	# Café and restaurant tables beside the taverna.
	for i in 4:
		r._frame=r._local(12.88+i*0.23,-3.82)
		r._tube(Vector3.ZERO,0.082,0.06,0.82,IRON,7)
		r._box(UP*0.82,Vector3(1.03,0.085,0.83),TRIM)
		for s: float in [-1.0,1.0]:
			r._box(X*s*0.69+UP*0.3,Vector3(0.42,0.58,0.5),TRIM)
			r._box(X*s*0.91+UP*0.64,Vector3(0.089,0.54,0.51),TRIM)
	r._frame=Transform3D.IDENTITY
