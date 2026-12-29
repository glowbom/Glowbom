extends Node3D

# Coordinates on the bridge run from the north tower along local X.
# Both towers, the headlands and distant city share one static mesh.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const NORTH := Vector3(21, 0, -77)
const SOUTH := Vector3(99, 0, -23)
const RED := Color("#d42009")
const SUNLIT := Color("#f1320f")
const SHADE := Color("#701708")
const STONE := Color("#9a958b")
const DECK := 7.8
const SEA := -0.78
var surface := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var frame := Transform3D.IDENTITY
var span := NORTH.distance_to(SOUTH)
var sunset := false
var rain := false
var lights := SurfaceTool.new()
var window_rng := RandomNumberGenerator.new()

func build(config: Dictionary) -> void:
	rng.seed = 36021
	sunset = config.time == "sunset"
	rain = config.time == "rain"
	if rain:
		window_rng.seed = 24920
		lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis := NORTH.direction_to(SOUTH)
	frame = Transform3D(Basis(axis, Y, axis.cross(Y)), NORTH)
	_bridge()
	_headland(Vector3(-67, 0, -9), Vector3(42, 18, 42))
	_headland(Vector3(span+69, 0, 7), Vector3(42, 15, 41))
	frame = Transform3D.IDENTITY
	_hills()
	_skyline()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.9
	surface.set_material(paint)
	var coast := MeshInstance3D.new()
	coast.mesh = surface.commit()
	coast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(coast)
	surface.clear()
	_water(Color(config.water), axis)
	if rain:
		_finish_lights()

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var normal := frame.basis * (b-a).cross(c-a).normalized()
	surface.set_normal(normal)
	var toward_light := Vector3(0.76, 0.39, 0.51) if sunset else Vector3(-0.38, 0.74, 0.55)
	surface.set_color(color.darkened(0.41 * maxf(0.0, normal.dot(toward_light))))
	surface.add_vertex(frame*a)
	surface.add_vertex(frame*c)
	surface.add_vertex(frame*b)
	if d != c:
		surface.add_vertex(frame*a)
		surface.add_vertex(frame*d)
		surface.add_vertex(frame*c)

func _panel(p: Vector3, u: Vector3, v: Vector3, color: Color) -> void:
	_face(p-u-v,p+u-v,p+u+v,p-u+v,color)

func _box(p: Vector3, size: Vector3, color: Color) -> void:
	var x := X * size.x * 0.5
	var y := Y * size.y * 0.5
	var z := Z * size.z * 0.5
	_panel(p+z,x,y,color)
	_panel(p-z,-x,y,color)
	_panel(p+x,-z,y,color.darkened(0.09))
	_panel(p-x,z,y,color.darkened(0.09))
	_panel(p+y,x,-z,color)
	_panel(p-y,x,z,color.darkened(0.34))

# A triangular section keeps the cables readable at a distance.
func _beam(a: Vector3, b: Vector3, radius: float, tint: Color) -> void:
	var side := (b-a).normalized().cross(Z) * radius
	var front := Z * radius
	_face(a-side,a+front,b+front,b-side,tint)
	_face(a+front,a+side,b+side,b+front,tint)
	_face(a+side,a-side,b-side,b+side,tint.darkened(0.18))

func _tower(x: float) -> void:
	var p := X*x
	_box(p+Y*0.12,Vector3(5.1,2.2,10.2),STONE)
	_box(p+Y*1.42,Vector3(3.45,0.5,8.8),Color("#beb8a8"))
	for sign_z: float in [-1.0,1.0]:
		# Narrow the Art Deco shafts in stages towards the saddles.
		for i in range(5):
			var h := 1.65+4.55*i
			var w := 1.48-0.145*i
			var post := p+Vector3(0,h+2.275,sign_z*(3.21-i*0.17))
			_box(post,Vector3(w+0.25,4.55,w),RED)
			if rain:
				# Uplights wash the stepped steel faces without dynamic lights.
				var warm := Color("#9b2b0c")
				_glow(post+Z*(w*0.5+0.025),X*(w*0.5+0.12),Y*2.18,warm,2)
				for edge in [-1.0,1.0]:
					_glow(post+X*edge*(w*0.5+0.15),Z*w*0.5,Y*2.18,warm,2)
			for side in [-1.0,1.0]:
				for strip in [-1.0,1.0]:
					_box(post+Vector3(side*(w+0.25)*0.5,0,strip*w*0.36),Vector3(0.09,4.5,0.12),SUNLIT)
			_box(post+Y*2.18,Vector3(w+0.4,0.19,w+0.18),SHADE)
		_box(p+Vector3(0,24.57,sign_z*2.53),Vector3(1.48,0.42,1.13),SUNLIT)
		_box(p+Vector3(0,24.94,sign_z*2.53),Vector3(0.39,0.34,0.32),RED)
		if rain:
			_glow(p+Vector3(0,25.17,sign_z*2.53),X*1.6,Y*1.6,Color("#ff4a27"))
			_glow(p+Vector3(0,1.83,sign_z*3.83),X*1.35,Y*1.35,Color("#ffb34d"))
	for i in range(5):
		var level := [4.0,7.12,14.2,19.22,23.48]
		var center: Vector3 = p+Y*level[i]
		var width := 6.47-0.31*i
		_box(center,Vector3(0.85,0.86,width),SHADE)
		for side in [-1.0,1.0]:
			_box(center+Y*side*0.39,Vector3(1.06,0.16,width),SUNLIT)
			_box(center+X*side*0.435,Vector3(0.08,0.47,width),RED)
	# Cross bracing below the roadway.
	for side in [-1.0,1.0]:
		_box(p+Vector3(side*0.32,5.4,0),Vector3(0.2,2.3,0.23),RED)

func _height(x: float) -> float:
	if x < 0.0 or x > span:
		var t := maxf(-x,x-span)/48.0
		return 24.55-15.86*(1.25*t-0.25*t*t)
	var offset := 2.0*x/span-1.0
	return 9.42+15.13*offset*offset

func _bridge() -> void:
	_tower(0.0)
	_tower(span)
	var length := span+96.0
	var center := Vector3(span*0.5,DECK,0)
	_box(center,Vector3(length,0.43,4.92),Color("#52494a"))
	for sign_z: float in [-1.0,1.0]:
		var side := center+Z*sign_z*2.49
		_box(side,Vector3(length,0.26,0.19),SUNLIT)
		_box(side+Y*0.46,Vector3(length,0.105,0.14),RED)
		_box(side-Y*1.19,Vector3(length,0.21,0.21),RED)
		# The deck has a continuous open Warren truss below its edge.
		for i in range(96):
			var a := side+X*(length*(i/96.0-0.5))
			var b := a+X*(length/96.0)
			_beam(a-Y*1.16 if i%2 else a,b if i%2 else b-Y*1.16,0.118,RED)
			_beam(a-Y*1.19,a+Y*0.45,0.072,SHADE)
			if rain and i%2==0 and sign_z>0:
				_glow(a+Vector3(0,0.53,0.12),X*1.65,Y*1.65,Color("#ffd080"))
		for i in range(-24,72):
			var x := 2.0*i if i<0 else (span*i/48.0 if i<48 else span+(i-48)*2.0)
			var end := x+(span/48.0 if i>=0 and i<48 else 2.0)
			var a := Vector3(x,_height(x),sign_z*2.5)
			var b := Vector3(end,_height(end),sign_z*2.5)
			_beam(a,b,0.20,SUNLIT)
			if rain and sign_z>0 and i%2==0:
				_glow(a+Y*0.15+Z*0.13,X*1.11,Y*1.11,Color("#ffd89c"))
			if i != 0 and i != 48:
				_beam(a,Vector3(x,DECK,sign_z*2.5),0.063,RED)
	for sign_x: float in [-1.0,1.0]:
		var end := X*(-48.0 if sign_x<0 else span+48.0)
		_box(end+Y*4.2,Vector3(6.25,9.3,7.5),STONE)
		_box(end+Y*8.76,Vector3(6.8,0.72,8),Color("#c7b5a2"))
		for i in range(1,3):
			var p := end-X*(sign_x*i*13.0)
			_box(p+Y*0.25,Vector3(2.4,2.3,7.7),STONE)
			for z in [-2.2,2.2]:
				_box(p+Vector3(0,3.97,z),Vector3(1.05,5.55,1.12),RED)
			_box(p+Y*6.48,Vector3(1.2,0.58,6.3),RED)

func _headland(center: Vector3, size: Vector3) -> void:
	var previous: Array[Vector3] = []
	for j in range(7):
		var row: Array[Vector3] = []
		var t := j/6.0
		for i in range(24):
			var a := TAU*i/24.0
			var r := (1.0-t)*rng.randf_range(0.91,1.08)
			var y := -2.0+size.y*(1.0-(1.0-t)*(1.0-t))*rng.randf_range(0.86,1.02)
			row.append(center+Vector3(r*size.x*cos(a),y,r*size.z*sin(a)))
		if j:
			for i in range(24):
				var k := (i+1)%24
				var tint := Color("#706a61") if j==1 else Color("#879058")
				tint = tint.lerp(Color("#d4b281"),rng.randf_range(0.0,0.36))
				if rain:
					tint = Color("#233547")
				_face(previous[i],row[i],row[k],previous[k],tint)
		previous = row

func _hills() -> void:
	# Layer several ridgelines, with broken shorelines and dry grass on top.
	for n in range(3):
		var previous: Array[Vector3] = []
		for j in range(7):
			var row: Array[Vector3] = []
			var t := j/6.0
			for i in range(144):
				var a := TAU*i/144.0
				var r := 157.0+69.0*n+55.0*t+17.0*cos(5*a)+rng.randf_range(-5.0,5.0)
				var h := 22.0+9.0*n+9.0*sin(4*a+n)+5.0*cos(11*a+n*2.0)+rng.randf_range(-2.1,2.1)
				if cos(a)>0.48 and sin(a)>0.0:
					r += 70.0
				row.append(Vector3(cos(a)*r,h*sin(t*PI*0.63)-3.0,sin(a)*r))
			if j:
				for i in range(144):
					var k := (i+1)%144
					var color := Color("#557567").lerp(Color("#b0a568"),0.60*t+0.12*sin(i*0.42))
					color = color.lerp(Color("#566579"),n*0.29)
					if rain:
						color = Color("#13202d").lerp(Color("#394555"),0.22*n)
					_face(previous[i],previous[k],row[k],row[i],color)
			previous = row

func _skyline() -> void:
	frame = Transform3D(Basis(Y, -2.10),Vector3(158,0,93))
	_box(Vector3(0,-0.5,0),Vector3(157,3,90),Color("#7d8079"))
	var palette := [Color("#688199"),Color("#526b80"),Color("#939a99"),Color("#9d9484")]
	for j in range(6):
		for i in range(-10,11):
			var p := Vector3(i*7.0+2.0,j*0.03,34.0-14*j)
			var h := rng.randf_range(5.0,15.0)+rng.randf_range(0.0,21.0)*maxf(0.0,1.0-absf(i*0.11)) if j>0 else rng.randf_range(3.0,7.2)
			var tint: Color = palette[rng.randi_range(0,3)]
			_box(p+Y*h*0.5,Vector3(6.1,h,9.0),tint)
			_box(p+Y*h,Vector3(4,1.2,5),tint.lightened(0.13))
			for floor_index in range(1,int(h/2)):
				var glass := Color("#ffc985") if sunset and rng.randf()<0.29 else tint.darkened(0.27)
				_panel(p+Vector3(0,floor_index*2,4.51),X*2.65,Y*0.31,glass)
				if rain:
					for column in range(4):
						if window_rng.randf()<0.37:
							var light := Color("#ffd692") if window_rng.randf()<0.74 else Color("#a6c5df")
							var window := p+Vector3((column-1.5)*1.39,floor_index*2,4.57)
							_glow(window,X*0.51,Y*0.37,light.darkened(window_rng.randf_range(0.0,0.53)),1)
	# A stepped glass crown and a slender spire break up the skyline.
	var crown := Vector3(13,0,3)
	for i in range(15):
		var radius := 5.54-0.014*i*i
		var y := i*3.1
		var tint := Color("#537d9a") if i<13 else Color("#a4b8be")
		_box(crown+Y*(y+1.55),Vector3(radius*2,3.1,radius*2),tint)
		_box(crown+Y*(y+3.01),Vector3(radius*2.04,0.18,radius*2.04),tint.lightened(0.3))
		if rain and (i>=12 or i%3==1):
			_glow(crown+Vector3(0,y+2.68,radius+0.18),X*radius,Y*0.28,Color("#97cbee"),1)
	var spire := Vector3(-20,0,9)
	for i in range(4):
		var side := Z.rotated(Y,PI*i/2)
		var across := X.rotated(Y,PI*i/2)
		var tip := spire+Y*40.0
		_face(spire+side*5-across*5,spire+side*5+across*5,tip,tip,Color("#d9cfc1"))
	_box(spire+Y*20,Vector3(6.8,17,2.9),Color("#c0b7a9"))
	_box(spire+Y*39,Vector3(0.32,6.5,0.32),Color("#bdb9ab"))

	if rain:
		_glow(spire+Y*42.0,X*2.9,Y*2.9,Color("#ff5142"))
		for i in range(-14,15):
			_glow(Vector3(5.4*i,1.2,45.1),X*2.9,Y*2.9,Color("#ffc986"))

# One additive surface for the whole bay. The texture coordinates distinguish
# lamp halos, windows and vertical floodlighting on the towers.
func _glow(p: Vector3, u: Vector3, v: Vector3, color: Color, kind := 0) -> void:
	lights.set_color(color)
	for corner in [Vector2(-1,-1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1),Vector2(1,1)]:
		lights.set_uv(corner+Vector2(kind*3.0,0))
		lights.add_vertex(frame*(p+u*corner.x+v*corner.y))

func _finish_lights() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
void fragment() {
	float glow = 0.85;
	if (UV.x<1.5) {
		float d = dot(UV,UV);
		glow = 1.65*exp(-110.0*d) + 0.42*exp(-12.0*d) + 0.105*exp(-3.5*d);
	} else if (UV.x>4.5) {
		glow = 0.31 + 0.66*pow(max(0.0,0.5-0.5*UV.y),2.0);
	}
	ALBEDO = COLOR.rgb*glow*exp(-0.0048*length(VERTEX));
	ALPHA = 1.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	lights.set_material(mat)
	var lamps := MeshInstance3D.new()
	lamps.mesh = lights.commit()
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lamps)
	lights.clear()

func _water(color: Color, axis: Vector3) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;
uniform vec3 sea : source_color;
uniform vec3 horizon : source_color;
uniform vec2 along;
uniform float speed;
uniform bool wet;
varying vec3 point;
void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 ray = point-eye;
	float dist = length(ray);
	float t = TIME*speed;
	vec2 p = point.xz;
	float chop = sin(dot(p,vec2(1.35,3.32))+t) + sin(dot(p,vec2(2.29,-2.65))-t*0.67);
	float ripple = sin(p.x*6.7+p.y*5.31+chop*2.0+t*1.4);
	float wave = chop*0.24+ripple*0.42;
	vec3 water = mix(sea*0.72,horizon,0.12+0.45*smoothstep(5.0,105.0,dist));
	water += vec3(0.029,0.044,0.056)*wave;
	// Mirror the bridge plane, perturbing the reflection with small waves.
	vec2 normal = vec2(-along.y,along.x);
	float scale = dot(eye.xz-vec2(21.0,-77.0),normal)/max(0.001,-dot(ray.xz,normal));
	if (scale>=1.0 && scale<14.0) {
		vec2 projected = eye.xz+ray.xz*scale;
		float x = dot(projected-vec2(21.0,-77.0),along)+wave*4.2;
		float h = -ray.y*(scale-1.0)+chop*1.25;
		float pillar = min(abs(x),abs(x-94.868));
		float reflection = (pillar<1.7 && h<24.5) || (x > -48.0 && x<143.0 && abs(h-7.5)<1.2) ? 1.0 : 0.0;
		if (wet) {
			// Broken vertical streaks under the roadway and lit tower faces.
			float lane = abs(fract((x-0.5*wave)*0.25)-0.5);
			float lamps = smoothstep(0.34,0.49,lane)*(1.0-smoothstep(0.0,9.0,abs(h-8.0)));
			float towers = (1.0-smoothstep(0.0,3.9,pillar))*(1.0-smoothstep(6.0,29.0,h));
			float glint = smoothstep(-0.29,0.75,ripple+0.27*chop);
			water += glint*(vec3(0.33,0.19,0.075)*lamps + vec3(0.56,0.12,0.025)*towers);
		} else {
			water = mix(water,vec3(0.72,0.27,0.16),reflection*0.22);
		}
	}
	if (wet) {
		vec2 city = normalize(vec2(158.0,93.0)-eye.xz);
		vec2 view = normalize(ray.xz);
		float angle = dot(view,vec2(-city.y,city.x));
		float facing = smoothstep(0.88,0.98,dot(city,view));
		float streak = sin(143.0*angle+wave*1.6)+0.42*sin(59.0*angle);
		float glint = smoothstep(0.67,1.23,streak)*smoothstep(0.02,0.67,wave);
		water += vec3(0.47,0.31,0.15)*glint*facing*smoothstep(6.0,27.0,dist);
	}
	float glitter = smoothstep(0.76,0.89,wave)*(1.0-smoothstep(6.0,58.0,dist));
	ALBEDO = water+0.32*glitter*horizon;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("wet",rain)
	mat.set_shader_parameter("sea",color.lerp(Color("#0b1b29"),0.73) if rain else color)
	var horizon := Color("#ffcc9a" if sunset else "#b2def4")
	mat.set_shader_parameter("horizon",Color("#45607d") if rain else horizon)
	mat.set_shader_parameter("along",Vector2(axis.x,axis.z))
	var reduced := false
	if OS.has_feature("web"):
		reduced = JavaScriptBridge.get_interface("window").worldReducedMotion
	mat.set_shader_parameter("speed",0.0 if reduced else 0.8)
	var plane := PlaneMesh.new()
	plane.size = Vector2(990,990)
	plane.material = mat
	var bay := MeshInstance3D.new()
	bay.mesh = plane
	bay.position.y = SEA
	bay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bay)
