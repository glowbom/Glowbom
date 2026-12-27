extends Node3D
## An original short-haul twinjet. The fuselage, nacelles and wings are one
## mesh. All camera, airplane and cloud motion is seekable by trip progress.
const WHITE := Color("f8f9fe")
const SLATE := Color("162a45")
const SILVER := Color("b0bbc9")
const GLASS := Color("0e1c37")
const GOLD := Color("ffb653")
const INTAKE := Color("091124")
var camera := Camera3D.new()
var airliner := MeshInstance3D.new()
var _clouds := ShaderMaterial.new()
var _tool := SurfaceTool.new()
var _paint: Color

func build(company: String, color: Color, logo: Texture2D = null) -> void:
	_paint = color
	camera.name = "Chase"
	camera.current = true
	camera.near = .2
	camera.far = 120.
	add_child(camera)
	# A backdrop rather than a dynamic sky radiance cubemap on WebGL.
	var backdrop := MeshInstance3D.new()
	var screen := QuadMesh.new()
	screen.size = Vector2(140.,140.)
	backdrop.mesh = screen
	backdrop.position.z = -66.
	_clouds.shader = preload("res://art/flight_sky.gdshader")
	backdrop.material_override = _clouds
	camera.add_child(backdrop)
	airliner.name = "Airliner"
	add_child(airliner)
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_hull()
	for side: float in [-1.,1.]:
		_cabin(side)
		_wing(side)
		_engine(side)
	_tail(logo)
	_tool.index()
	airliner.mesh = _tool.commit()
	_tool.clear()
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("res://art/flight_paint.gdshader")
	airliner.material_override = enamel
	var lettering := Label3D.new()
	lettering.text = company
	lettering.font = preload("res://fonts/Barlow-SemiBold.ttf")
	lettering.font_size = 96
	lettering.outline_size = 0
	lettering.modulate = SLATE
	var width := lettering.font.get_string_size(company,HORIZONTAL_ALIGNMENT_LEFT,-1.,96).x
	lettering.pixel_size = minf(.31/96.,4.1/maxf(1.,width))
	lettering.position = Vector3(1.4,.34,.612)
	lettering.rotation.x = -.50
	airliner.add_child(lettering)
	pose(0.)

func pose(t: float) -> void:
	t = clampf(t,0.,1.)
	var phase := t*PI
	var bank := sin(phase*1.34-.48)
	airliner.rotation = Vector3(.286*bank,-.69+1.28*t,.056+.048*cos(phase))
	airliner.position = Vector3(lerpf(-1.08,1.28,t),.22*sin(phase*1.48)+.065,0.)
	_clouds.set_shader_parameter("travel",t)
	var view := get_viewport() if is_inside_tree() else null
	var size := view.get_visible_rect().size if view else Vector2(16,9)
	var aspect := size.x/maxf(1.,size.y)
	# Fit wingspan and tail with extra room for the bank near mid-flight.
	var distance := 21.-4.*sin(phase)
	camera.fov = rad_to_deg(2.*atan(.5*maxf(7.4,17.6/maxf(.2,aspect))/distance))
	camera.position = Vector3(0,distance*(.046+.055*sin(phase)),distance)
	camera.rotation.x = -atan(camera.position.y/distance)

func _vertex(p: Vector3, n: Vector3, color: Color) -> void:
	_tool.set_color(color)
	_tool.set_normal(n)
	_tool.add_vertex(p)

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	var normal := (b-a).cross(c-a).normalized()
	for point: Vector3 in [a,b,c,a,c,d]:
		_vertex(point,normal,col)

# Each station is [x, radius, centre height]. Align successive rings
# to round the top of the nose and taper the tail cone upwards.
func _skin(stations: Array, at: Vector3, colors: Array) -> void:
	for i in stations.size()-1:
		var left: Array = stations[i]
		var right: Array = stations[i+1]
		var rise: float = (right[2]-left[2])/(right[0]-left[0])
		var slope: float = (right[1]-left[1])/(right[0]-left[0])
		for j in 40:
			var col: Color = colors[i]
			if at==Vector3.ZERO:
				if j>=22 and j<38:
					col = _paint
				if j in [22,37]:
					col = SLATE
			for k in [0,1,2,0,2,3]:
				var row: Array = right if k in [1,2] else left
				var angle: float = (j+int(k>=2))*TAU/40.
				var norm := Vector3(-slope-rise*sin(angle),sin(angle),cos(angle)).normalized()
				_vertex(at+Vector3(row[0],row[2]+sin(angle)*row[1],cos(angle)*row[1]),norm,col)

func _hull() -> void:
	var profile := [[-6.19,.01,.31],[-5.82,.178,.29],[-4.55,.533,.118],
		[-3.86,.651,.025],[-3.32,.677,0.],[4.06,.677,0.],[4.55,.655,.0],
		[4.91,.607,-.024],[5.18,.534,-.08],[5.4,.425,-.15],[5.76,.346,-.184],
		[5.97,.235,-.199],[6.069,.125,-.2],[6.09,.01,-.2]]
	var colors := []
	colors.resize(profile.size()-1)
	colors.fill(WHITE)
	_skin(profile,Vector3.ZERO,colors)

func _cabin(s: float) -> void:
	# Oval port windows and fine metal rims.
	for i in 30:
		var x := -3.16+.24*i
		if i in [1,14,15,28]:
			continue
		for edge in 2:
			var center := Vector3(x,.05,(.679+.003*edge)*s)
			var radius := .068 if edge else .082
			var ring := PackedVector3Array()
			for j in 12:
				var a := TAU*j/12.
				ring.append(center+Vector3(cos(a)*radius,sin(a)*radius*1.38,0.))
			for j in range(0,12,2):
				_face(center,ring[j],ring[j+1],ring[(j+2)%12],GLASS if edge else SILVER)
	# The windscreen follows the nose profile around the centre post.
	var top := [Vector3(4.75,.31,s*.567),Vector3(5.012,.334,s*.475),
		Vector3(5.201,.338,s*.352),Vector3(5.302,.337,s*.217),Vector3(5.343,.334,s*.013)]
	var bottom := [Vector3(4.8,.082,s*.64),Vector3(5.109,.092,s*.582),
		Vector3(5.362,.101,s*.418),Vector3(5.542,.128,s*.277),Vector3(5.687,.137,s*.013)]
	for i in 4:
		var f := .939 if i in [0,1] else 1.
		_face(top[i],top[i].lerp(top[i+1],f),bottom[i].lerp(bottom[i+1],f),bottom[i],GLASS)
	for x: float in [-2.92,.32,3.56]:
		var w := .171 if x>0. and x<1. else .109
		for j in 10:
			var a := -.42+.084*j
			var b := a+.084
			var v := Vector3(x,sin(a)*.68,s*cos(a)*.68)
			var u := Vector3(x,sin(b)*.68,s*cos(b)*.68)
			var width := Vector3.RIGHT*w
			if j in [0,9]:
				var line := v.lerp(u,.18)
				_face(v-width,line-width,line+width,v+width,SILVER)
			elif j==6:
				_face(v-width*.63,u-width*.63,u+width*.63,v+width*.63,SILVER)
			for edge: float in [-1.,1.]:
				var offset := width*edge
				_face(v+offset,u+offset,u+offset+Vector3.RIGHT*.013,v+offset+Vector3.RIGHT*.013,SILVER)

# Connect tapered airfoil sections. The first edge faces the oncoming air.
func _foil(stations: Array, colors: Array) -> void:
	var last := PackedVector3Array()
	for i in stations.size():
		var row: Array = stations[i]
		var ring := PackedVector3Array()
		for uv: Vector2 in [Vector2(0.,0.),Vector2(.07,.7),Vector2(.28,1.),
				Vector2(.78,.43),Vector2(1.,0.),Vector2(.66,-.46),Vector2(.12,-.64)]:
			ring.append(Vector3(lerpf(row[0],row[1],uv.x),row[2]+uv.y*row[3],row[4]))
		if i>0:
			for j in ring.size():
				var k := (j+1)%ring.size()
				var col: Color = colors[i-1]
				if col==WHITE:
					col = SILVER if j in [0,6] else (Color("d8deea") if j==3 else WHITE)
				_face(last[j],last[k],ring[k],ring[j],col)
		last = ring

func _wing(s: float) -> void:
	_foil([[1.48,-1.71,-.33,.27,.27*s],[.82,-1.917,-.283,.184,1.61*s],
		[-1.62,-2.39,.18,.058,5.78*s],[-1.81,-2.405,.226,.049,5.925*s],
		[-1.955,-2.421,.342,.04,6.014*s],[-2.321,-2.53,.83,.019,6.19*s]],
		[WHITE,WHITE,SLATE,_paint,_paint])
	_foil([[-3.815,-5.535,.23,.132,.085*s],[-5.32,-5.92,.55,.043,2.12*s],
		[-5.45,-5.966,.58,.021,2.24*s]],[WHITE,_paint])
	# Streamlined pylon blends the engine into the wing.
	_foil([[1.72,-.59,-.438,.14,1.742*s],[1.69,-.62,-.41,.28,1.87*s],
		[1.72,-.59,-.438,.14,1.998*s]],[SILVER,SILVER])

func _engine(s: float) -> void:
	var at := Vector3(0.,-.879,1.87*s)
	_skin([[-.32,.015,0.],[.15,.232,0.],[.385,.289,0.],[.565,.474,0.],
		[.72,.497,0.],[1.633,.53,0.],[1.777,.532,0.],[1.847,.499,0.],
		[1.864,.451,0.],[1.811,.411,0.],[1.695,.403,0.],[1.676,.001,0.]],
		at,[INTAKE,SILVER,SLATE,SLATE,_paint,WHITE,SILVER,SILVER,SILVER,GLASS,INTAKE])
	var center := at+Vector3.RIGHT*1.726
	for j in 18:
		var angle := j*TAU/18.
		var hub := Vector3(0.,.083,0.).rotated(Vector3.RIGHT,angle)
		var edge := Vector3(0.,.401,0.).rotated(Vector3.RIGHT,angle+.43)
		_face(center+hub,center+edge,center+edge.rotated(Vector3.RIGHT,.16),
			center+hub.rotated(Vector3.RIGHT,.32),Color("344257"))
	_skin([[1.713,.116,0.],[1.853,.072,0.],[1.905,.001,0.]],at,[SILVER,WHITE])

func _tail(logo: Texture2D) -> void:
	var profile := [[-2.99,-5.442,.37,.128],[-4.427,-5.504,1.531,.068],
		[-4.829,-5.533,1.669,.051],[-5.223,-5.612,2.279,.022]]
	for s: float in [-1.,1.]:
		for i in 3:
			var a: Array = profile[i]
			var b: Array = profile[i+1]
			var front := Vector3(a[0],a[2],s*a[3])
			var rear := Vector3(a[1],a[2],s*a[3])
			var top := Vector3(b[0],b[2],s*b[3])
			var back := Vector3(b[1],b[2],s*b[3])
			_face(front,top,back,rear,[SLATE,WHITE,_paint][i])
			_face(front,top,Vector3(top.x,top.y,0.),Vector3(front.x,front.y,0.),SILVER)
			_face(rear,back,Vector3(back.x,back.y,0.),Vector3(rear.x,rear.y,0.),SLATE)
		if logo:
			var mark := Sprite3D.new()
			mark.texture = logo
			mark.pixel_size = .86/float(logo.get_width())
			mark.position = Vector3(-4.928,.967,.14*s)
			mark.rotation.y = PI if s<0. else 0.
			mark.double_sided = false
			airliner.add_child(mark)
			continue
		var z := .14*s
		_face(Vector3(-4.22,.75,z),Vector3(-4.69,1.24,z),Vector3(-5.19,1.15,z),
			Vector3(-4.7,1.026,z),GOLD)
