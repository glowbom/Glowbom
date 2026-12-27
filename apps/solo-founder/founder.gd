extends Node3D
## Founder, in metres. Local -Z points toward the monitor.
## Each connected surface is sampled once, then batched by moving part.

const Motion := preload("res://motion.gd")
const ScenePack := preload("res://scene_pack.gd")
const Kit := preload("res://model_kit.gd")
const AvatarRig := preload("res://avatar_rig.gd")
var _avatar: AvatarRig
var _jersey: Color
var _thread: Color
var _denim: Color
const SKIN := Color("b46f4b")
const STEEL := Color("464950")
const BLACK := Color("191a20")
const CHAIR := Color("27282e")
const PIVOT := Vector3(0, 1.195, -.224)
const HIP := Vector3(0,.535,-.021)
const Routine := preload("res://routine.gd")

var _rig := Node3D.new()
var _seat := Node3D.new()
var _head := Node3D.new()
var _eyes: Node3D
var _body := Node3D.new()
var _arms: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _digits: Array[Node3D] = []
var _limbs: Array[Node3D] = []
var _palms: Array[Node3D] = []
var _socks: Array[Node3D] = []
var _moving := false
var _last_time := -1.
var _lean := 0.
var _turn := 0.
var _explain := 0.
var _mouse := 0.
var _cloth := ShaderMaterial.new()
var _matte := StandardMaterial3D.new()
var _hair := StandardMaterial3D.new()

# A grid of connected contour rings with shared vertices and smooth normals.
class Form:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	func point(p: Vector3, color: Color, normal := Vector3.ZERO) -> void:
		vertices.append(p)
		colors.append(color)
		normals.append(normal)

	func quad(a: int, b: int, c: int, d: int) -> void:
		indices.append(a)
		indices.append(d)
		indices.append(b)
		indices.append(b)
		indices.append(d)
		indices.append(c)

	func rings(count: int, steps: int) -> void:
		var first := vertices.size() - count * steps
		for j in steps:
			for i in count:
				var p := first + j * count + i
				var left := p - 1 if i > 0 else p + count - 1
				var right := p + 1 if i < count - 1 else p - count + 1
				var top := p + count if j < steps - 1 else p
				var bottom := p - count if j > 0 else p
				normals[p] = (vertices[right] - vertices[left]).cross(vertices[top] - vertices[bottom]).normalized()
				if j < steps - 1:
					quad(p, right, right + count, p + count)

	func ball(center: Vector3, size: Vector3, color: Color, sides := 14, tilt := 0.) -> void:
		var steps := sides / 2 + 1
		var basis := Basis(Vector3.RIGHT, tilt)
		for j in steps:
			var phi := lerpf(-1.569, 1.569, float(j) / (steps - 1))
			for i in sides:
				var a := TAU * i / sides
				var p := Vector3(sin(a) * cos(phi), sin(phi), cos(a) * cos(phi))
				point(center + basis * (size * p), color)
		rings(sides, steps)

	# For a section of a tube, u and v follow the curve without twisting.
	func tube(path: PackedVector3Array, radius: float, color: Color, sides := 8, end := 1., squash := 1.) -> void:
		var axis := Vector3.RIGHT
		if absf((path[1] - path[0]).normalized().x) > .9:
			axis = Vector3.BACK
		for j in path.size():
			var delta := (path[mini(j+1, path.size()-1)] - path[maxi(j-1, 0)]).normalized()
			var v := axis.cross(delta).normalized()
			axis = delta.cross(v)
			var r := radius * lerpf(1., end, float(j) / (path.size()-1))
			for i in sides:
				var a := TAU * i / sides
				point(path[j] + (axis * sin(a) + v * cos(a) * squash) * r, color)
		rings(sides, path.size())

	func bake(parent: Node3D, material: Material, label: String, pivot := Vector3.ZERO) -> MeshInstance3D:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		if not uvs.is_empty():
			arrays[Mesh.ARRAY_TEX_UV] = uvs
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var part := MeshInstance3D.new()
		part.name = label
		part.mesh = mesh
		part.material_override = material
		part.position = -pivot
		parent.add_child(part)
		return part

# Catmull-Rom interpolation for a 3D line with a varying radius, or a profile
# of (height, half width, half depth, centre Z) for an elliptical cross section.
static func _at(path: Array[Vector4], ratio: float) -> Vector4:
	var u := clampf(ratio, 0., 1.) * (path.size()-1)
	var i := mini(floori(u), path.size()-2)
	var t := u - i
	var a := path[maxi(0, i-1)]
	var b := path[i]
	var c := path[i+1]
	var d := path[mini(path.size()-1, i+2)]
	return b + .5 * t * (c-a + t * (2.*a - 5.*b + 4.*c - d + t * (-a + 3.*b - 3.*c + d)))

static func _xyz(p: Vector4) -> Vector3:
	return Vector3(p.x, p.y, p.z)

static func _curve(points: Array[Vector4], steps: int) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i in steps:
		path.append(_xyz(_at(points, float(i) / (steps-1))))
	return path

func _ready() -> void:
	var outfit: Dictionary = ScenePack.scene().founder
	_jersey = Color(outfit.hoodie)
	_denim = Color(outfit.jeans)
	_thread = _jersey*Color(.79085,.78641,.76)
	_matte.vertex_color_use_as_albedo = true
	_matte.vertex_color_is_srgb = true
	_matte.roughness = .72
	_hair.vertex_color_use_as_albedo = true
	_hair.vertex_color_is_srgb = true
	_hair.roughness = .67
	_hair.metallic_specular = .15
	_cloth.shader = Shader.new()
	_cloth.shader.code = """
shader_type spatial;
varying vec3 cloth;
uniform sampler2D fleece : filter_linear_mipmap, repeat_enable;
void vertex() {
	cloth = VERTEX;
}
void fragment() {
	vec2 uv = cloth.xy + vec2(.61, .34) * cloth.z;
	float mottling = texture(fleece, uv * 3.9).r;
	float threads = texture(fleece, uv * 24.0).r;
	vec3 color = COLOR.rgb * (.82 + mottling * .24 + threads * .12);
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
	ROUGHNESS = .92;
	SPECULAR = .17;
	RIM = .06;
	RIM_TINT = .92;
}
"""
	var noise := FastNoiseLite.new()
	noise.seed = 22
	noise.frequency = .18
	var image := noise.get_image(192, 192)
	image.generate_mipmaps()
	_cloth.set_shader_parameter("fleece", ImageTexture.create_from_image(image))
	add_child(_seat)
	add_child(_rig)
	_rig.add_child(_body)
	_body.name = "Spine"
	_body.add_child(_head)
	_head.name = "Gaze"
	_head.position = PIVOT
	if Kit.has_model("chair"):
		Kit.mount(_seat,"chair")
	else:
		_chair()
	if Kit.has_model("founder"):
		_avatar = AvatarRig.new("founder",_rig,_body,_head,HIP)
		_eyes = _avatar.eyes
		_limbs = _avatar.limbs
		_palms = _avatar.palms
		# Empty sleeve and wrist pivots carry the same seated gestures as the
		# tailored mesh. Both poses use the same articulated replacement limbs.
		for s in [-1.,1.]:
			var arm := Node3D.new()
			arm.position = Vector3(.188*s,1.003,-.118)
			_body.add_child(arm)
			_arms.append(arm)
			var wrist := Node3D.new()
			wrist.position = Vector3(.141*s,.797,-.428)-arm.position
			arm.add_child(wrist)
			_hands.append(wrist)
	else:
		_face()
		_haircut()
		_sweater()
		_lower_body()
		for s in [-1., 1.]:
			_sleeve(s)
			_moving_limbs(s)
	_set_walking(false)
	if _avatar:
		animate(0.,"idle")

func _face() -> void:
	var skin := Form.new()
	var eyes := Form.new()
	var jaw: Array[Vector4] = [
		Vector4(-.109,.004,.006,-.072), Vector4(-.107,.024,.025,-.061),
		Vector4(-.101,.037,.042,-.049),Vector4(-.092,.049,.056,-.036),
		Vector4(-.079,.059,.071,-.021),Vector4(-.064,.065,.083,-.011),
		Vector4(-.056,.066,.085,-.009),Vector4(-.047,.069,.086,-.005),
		Vector4(-.023,.076,.091,-.003),Vector4(-.012,.078,.093,-.002),
		Vector4(.002,.078,.095,.001),Vector4(.013,.077,.098,.002),
		Vector4(.029,.077,.101,.003), Vector4(.062,.074,.09,.007),
		Vector4(.094,.051,.051,.008), Vector4(.11,.001,.001,.01)]
	for j in 57:
		var row := _at(jaw, j/56.)
		for i in 48:
			var a := TAU * i / 48.
			var p := Vector3(row.y * sin(a), row.x, row.w + row.z * cos(a))
			var ridge := exp(-pow(p.x/.014,2.)) * smoothstep(-.055,-.09,p.z)
			p.z -= ridge * (.017*exp(-pow((p.y+.029)/.011,2.))+.01*exp(-pow((p.y+.009)/.025,2.))+.006*exp(-pow((p.y+.056)/.008,2.)))
			var behind := smoothstep(-.02,.075,p.z)
			var stubble := 1. - smoothstep(-.076,-.027,p.y - .011 * sin(19.*p.z))
			var sideburn := smoothstep(-.055,-.008,p.y)*exp(-pow((p.z+.02)/.012,2.))
			var shade := SKIN.lerp(Color("462721"), .77*stubble + .24*behind + .56*sideburn)
			skin.point(p, shade)
	skin.rings(48,57)
	skin.tube([Vector3(-.023,-.057,-.089),Vector3(-.009,-.056,-.097),Vector3(0,-.057,-.101),
		Vector3(.009,-.056,-.097),Vector3(.023,-.057,-.089)],.0036,Color("813e30"),9,.74)
	skin.tube([Vector3(-.019,-.06,-.091),Vector3(0,-.062,-.098),Vector3(.019,-.06,-.091)],.004,Color("a15b45"),9,.64)
	for s in [-1.,1.]:
		var ear := Vector3(.075*s, -.012, -.002)
		var lid := [Vector3(s*.019,-.003,-.092),Vector3(s*.032,.001,-.088),Vector3(s*.047,-.002,-.075)]
		eyes.tube(lid,.0044,Color("c8a790"),9,.84)
		eyes.ball(Vector3(s*.032,-.001,-.091),Vector3(.0049,.0048,.0037),Color("241a16"),12)
		eyes.ball(Vector3(s*.033,.0004,-.094),Vector3.ONE*.0009,Color("e8c89a"),8)
		skin.ball(Vector3(s*.008,-.036,-.104),Vector3(.0032,.0018,.0014),Color("60301f"),8)
		skin.tube([Vector3(s*.014,.012,-.095), Vector3(s*.036,.016,-.086), Vector3(s*.056,.01,-.066)],.004,Color("352122"),9,.44)
		skin.tube([Vector3(s*.018,-.003,-.09),Vector3(s*.034,-.005,-.084),Vector3(s*.049,-.003,-.073)],.002,Color("4c302b"),8,.6)
		skin.ball(ear, Vector3(.012,.031,.018), Color("a45e42"), 22, .18)
		skin.ball(ear + Vector3(.008*s,-.002,0), Vector3(.007,.021,.011), Color("813e2d"), 16)
		var rim := PackedVector3Array()
		for i in 23:
			var a := -.47 + 4.56*i/22.
			rim.append(ear + Vector3(s * (.011+.003*sin(a)),.028*sin(a),-.014*cos(a)+.004*sin(a)))
		skin.tube(rim, .0042, Color("a75f41"), 8, .77)
		skin.ball(ear + Vector3(s*.007,-.023,-.003),Vector3(.007,.009,.008),SKIN)
		skin.tube([ear+Vector3(.014*s,.013,.004),ear+Vector3(.015*s,-.004,.005),ear+Vector3(.013*s,-.014,-.002)],.0026,SKIN)
	skin.bake(_head,_matte,"Profile")
	_eyes = eyes.bake(_head,_matte,"Eyes")
	var neck := Form.new()
	neck.tube([Vector3(0,1.016,-.149),Vector3(0,1.075,-.166),Vector3(0,1.13,-.179),Vector3(0,1.169,-.202)],.085,Color("93543b"),28,.67)
	neck.bake(_body,_matte,"Neck")

# The crown sits slightly behind the centre of the skull. At the hairline
# the base turns inward, meeting the forehead, temples and neck.
static func _hairline(a: float) -> float:
	return 1.82 + .48*cos(a) - .07*pow(sin(a),6) - .041*sin(3.*a) + .03*sin(7.*a+.8)

static func _scalp(a: float, b: float) -> Vector3:
	var crown := pow(maxf(0.,cos(b)), 2.)
	var edge := smoothstep(-.35,.15,b-_hairline(a))
	var radius := sin(b)*(1.-(.11+.20*maxf(0.,cos(a)))*edge)
	return Vector3(.085*sin(a)*radius+.021*crown, .022+.117*cos(b),
		.01+.115*cos(a)*radius+.024*crown)

# The grain follows each lock. Mipmaps soften individual fibres as the
# camera pulls away instead of rendering hundreds of subpixel triangles.
static func _hair_texture() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 4183
	noise.frequency = .48
	var image := Image.create(128,32,false,Image.FORMAT_RGB8)
	for y in image.get_height():
		for x in image.get_width():
			var value := .83 + .39*noise.get_noise_2d(x,y*.11)
			image.set_pixel(x,y,Color(value,value,value))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _haircut() -> void:
	const SIDES := 80
	const ROWS := 25
	const BASE := Color("392820")
	var hair := Form.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4183
	for j in ROWS:
		for i in SIDES:
			var a := TAU*i/SIDES
			var b := lerpf(_hairline(a)+.04,.025,float(j)/(ROWS-1))
			hair.point(_scalp(a,b),BASE)
	hair.rings(SIDES,ROWS)
	# Close the last ring with a fan so the crown stays covered from above.
	var pole := hair.vertices.size()
	var ring := pole-SIDES
	hair.point(_scalp(0.,0.),BASE,Vector3.UP)
	hair.uvs.resize(hair.vertices.size())
	for i in SIDES:
		hair.indices.append_array([ring+i,pole,ring+(i+1)%SIDES])
	# Stagger the ends of the crown, middle and lower layers.
	for layer in 3:
		var count := 38 + 5*layer
		var start := Vector3(.024,.23,.50)[layer]
		var end := Vector3(.61,.86,1.)[layer]
		var volume := Vector3(1.,.59,.32)[layer]
		for i in count:
			var a := TAU*(i+.38*layer+rng.randf_range(-.19,.19))/count
			var length := _hairline(a)
			var tip := length*end + rng.randf_range(-.18,.19)
			if layer == 0:
				tip += .53*smoothstep(-.15,.83,-cos(a))
			_hair_lock(hair,rng,a,start*length,tip,volume)
	_hair.albedo_texture = _hair_texture()
	hair.bake(_head,_hair,"SweptHair")

# Each curved lock is a shallow arch. Its edges, root and tip sink into
# the base so only the outward side needs to be lit.
static func _hair_lock(hair: Form, rng: RandomNumberGenerator, angle: float, start: float, end: float, volume: float) -> void:
	const COLUMNS := 7
	const ROWS := 15
	var sweep := (-.83 + .43*sin(angle))*volume + rng.randf_range(-.13,.13)
	var bend := rng.randf_range(-.11,.19) - .21*volume
	var width := rng.randf_range(.115,.23)
	var height := rng.randf_range(.013,.027)*volume
	var wave := rng.randf_range(.03,.175)*volume
	var shade := Color("35231d").lerp(Color("543b30"),rng.randf())
	var grain := rng.randf()
	for j in ROWS:
		var t := float(j)/(ROWS-1)
		var mid := angle + sweep*(1.-t) + bend*sin(PI*t) + wave*sin(TAU*t)
		var b := lerpf(start,end,t)
		var lift := height*sin(PI*t)*(1.-.3*t*t)
		for i in COLUMNS:
			var u := 2.*i/(COLUMNS-1)-1.
			var a := mid + u*width*(1.-.9*t*t)
			var n := Vector3(1.3*sin(a)*sin(b),cos(b),cos(a)*sin(b)).normalized()
			var side := Vector3(cos(a),0.,-sin(a))
			var p := _scalp(a,b) + n*(lift*(1.-u*u)-.0011)
			var color := shade.lerp(Color("211814"),.65*u*u)
			hair.point(p,color,(n+.25*u*side).normalized())
			hair.uvs.append(Vector2(grain+u*.18,t*.91))
			if i>0 and j>0:
				var k := hair.vertices.size()-1
				# These rows run downwards, opposite to the base rings.
				hair.quad(k-COLUMNS-1,k-1,k,k-COLUMNS)

func _sweater() -> void:
	var g := Form.new()
	var torso: Array[Vector4] = [
		Vector4(.532,.147,.119,-.005),Vector4(.555,.202,.156,-.008),
		Vector4(.583,.202,.153,-.011),Vector4(.623,.196,.148,-.015),
		Vector4(.723,.157,.139,-.029),Vector4(.842,.18,.138,-.055),
		Vector4(.923,.211,.149,-.09),Vector4(1.004,.228,.146,-.109),
		Vector4(1.05,.195,.117,-.121),Vector4(1.067,.149,.099,-.137),
		Vector4(1.085,.09,.087,-.151),Vector4(1.072,.044,.042,-.156)]
	for j in 75:
		var row := _at(torso,j/74.)
		for i in 72:
			var a := i * TAU / 72.
			var y := row.x
			var w := sin(a*7.+y*5.)*.003 + sin(a*14.+y*6.)*.001
			var crease := sin(y*92.+5.*sin(3.*a+y*4.))
			var tension := smoothstep(.91,.61,y) *.65
			w += .009 * tension * crease + .004*sin(y*53.+3.*sin(8.*a+y*7.))
			var tone := .88 + 5.*w - smoothstep(.87,1.05,y)*.15*maxf(cos(a),0.)
			g.point(Vector3((row.y+w)*sin(a),y,row.w+(row.z+w)*cos(a)),_jersey*tone)
	g.rings(72,75)

	# On the back the centre seam falls to a point. The lip folds twice before
	# turning inward to meet the darker jersey lining around the neck.
	var drape: Array[Vector4] = [
		Vector4(.001,.105,.111,0.), Vector4(.07,.133,.155,0.),
		Vector4(.22,.151,.199,0.), Vector4(.34,.153,.214,0.),
		Vector4(.42,.151,.204,0.), Vector4(.52,.161,.216,0.),
		Vector4(.57,.164,.208,0.), Vector4(.58,.154,.188,0.),
		Vector4(.68,.149,.184,0.), Vector4(.86,.142,.174,0.),
		Vector4(.99,.14,.177,0.), Vector4(1.,.135,.168,0.),
		Vector4(.93,.127,.156,0.), Vector4(.57,.107,.129,0.),
		Vector4(.38,.075,.094,0.)]
	var seam := PackedVector3Array()
	for j in 72:
		var r := _at(drape,j/71.)
		for i in 96:
			var a := TAU*i/96.
			var back := maxf(cos(a),0.)
			var fall := pow(back,2.)*(1.-.48*absf(sin(a)))
			var rumple := sin(5.*a+4.*r.x)+.45*sin(11.*a+5.*r.x)
			var y := 1.051-.144*fall + r.x*(.064+.152*fall)+.005*rumple+.008*sin(a)
			y += .02*(1.-back)*r.x
			var depth := lerpf(.108,r.z,back) - .017*r.x + .029*back*(1.-back)
			var p := Vector3((r.y+.003*rumple-.02*r.x)*sin(a), y, -.121+(depth+.003*rumple)*cos(a))
			if i == 0:
				seam.append(p+Vector3(0,0,.0012))
			var tone := .9 + .043*rumple + .078*sin(j*.39) - .42*smoothstep(51.,68.,float(j))
			g.point(p,_jersey*tone)
	g.rings(96,72)
	g.tube(seam,.00145,_thread,6)
	for s in [-1.,1.]:
		var line := _curve([Vector4(s*.081,1.067,-.196,0.),Vector4(s*.092,1.018,-.243,0.),Vector4(s*.095,.93,-.227,0.),Vector4(s*.075,.86,-.204,0.)],16)
		g.tube(line,.003,_thread)
		g.tube([line[-2],line[-1]],.0037,BLACK)
	g.bake(_body,_cloth,"HoodAndTorso")

func _sleeve(s: float) -> void:
	var shoulder := Vector3(s*.188,1.003,-.118)
	var arm := Node3D.new()
	arm.position = shoulder
	_body.add_child(arm)
	_arms.append(arm)
	var cuff := _jersey*Color(.96732,.93204,.84)
	var path: Array[Vector4] = [
		Vector4(.149,1.013,-.109,.038),Vector4(.183,1.006,-.109,.064),
		Vector4(.207,.983,-.108,.082),Vector4(.225,.95,-.119,.08),
		Vector4(.235,.889,-.148,.071),Vector4(.246,.825,-.179,.071),
		Vector4(.252,.793,-.209,.07),Vector4(.245,.789,-.25,.069),
		Vector4(.218,.807,-.307,.063),Vector4(.19,.808,-.359,.059),
		Vector4(.165,.801,-.398,.05),Vector4(.159,.799,-.407,.037),
		Vector4(.141,.797,-.435,.033),Vector4(.138,.797,-.44,.022)]
	var g := Form.new()
	var seam := PackedVector3Array()
	var armhole := PackedVector3Array()
	for j in 92:
		var t := j/91.
		var row := _at(path,t)
		var tangent := (_xyz(_at(path,t+.003))-_xyz(_at(path,t-.003))).normalized()
		var v := Vector3.RIGHT.cross(tangent).normalized()
		if t < .35:
			v = Vector3.FORWARD.slide(tangent).normalized().lerp(v,smoothstep(.12,.35,t)).normalized()
		var u := tangent.cross(v)
		for i in 44:
			var a := TAU*i/44.
			var fold := sin(73.*t+3.3*sin(a*2.+9.*t)+1.6*sin(31.*t+a))
			var tension := smoothstep(.06,.42,t) * (1.-smoothstep(.76,.86,t))
			var dr := .0019*sin(6.*a+16.*t) + .0012*sin(a*11.+25.*t)
			dr += tension * (.0041*fold + .0015*sin(121.*t+3.*sin(3.*a+t*8.)))
			var p := _xyz(row) + (u*sin(a)+v*cos(a))*(row.w+dr)
			p.x *= s
			if p.z < -.29:
				p.y = maxf(.743,p.y)
			if j == 16:
				armhole.append(p)
			if i==14:
				seam.append(p+Vector3(.0008*s,0,.0008))
			var tint := _jersey if t<.842 else cuff
			g.point(p,tint*(.94 + 9.*dr + .045*fold))
	g.rings(44,92)
	if s < 0.:
		g.indices.reverse()
		for i in g.normals.size():
			g.normals[i] = -g.normals[i]
	g.tube(seam,.0009,_jersey*Color(.86275,.82524,.8),6)
	armhole.append(armhole[0])
	g.tube(armhole,.00142,_jersey*Color(.83660,.83495,.84),7)
	g.bake(arm,_cloth,"Sleeve",shoulder)
	_hand(arm,shoulder,s)

func _hand(arm:Node3D, shoulder:Vector3,s:float) -> void:
	var wrist := Vector3(s*.141,.797,-.428)
	var hand := Node3D.new()
	hand.position = wrist - shoulder
	arm.add_child(hand)
	_hands.append(hand)
	var g := Form.new()
	g.tube([Vector3.ZERO,Vector3(-s*.01,0,-.022),Vector3(-s*.023,.006,-.061),Vector3(-s*.026,.005,-.072)],.031,SKIN,18,1.19,.53)
	g.ball(Vector3(-s*.026,.004,-.069),Vector3(.041,.018,.032),SKIN)
	g.tube([Vector3(-s*.033,0,-.035),Vector3(-s*.064,-.004,-.06),Vector3(-s*.08,-.013,-.093)],.017,SKIN,10,.55)
	g.ball(Vector3(-s*.08,-.013,-.093),Vector3(.009,.008,.011),SKIN)
	g.bake(hand,_matte,"Palm")
	for i in 4:
		var finger := Form.new()
		var length := float([.066,.077,.072,.057][i])
		var base := Vector3(s*(-.054+.018*i),.003,-.078)
		var end := Vector3(-s*.015,-.02,-length)
		var curve := _curve([Vector4(0,0,0,0),Vector4(-s*.009,.009,-length*.45,0),Vector4(-s*.014,-.002,-length*.82,0),Vector4(end.x,end.y,end.z,0)],10)
		finger.tube(curve,.0093,SKIN,9,.74)
		finger.ball(end,Vector3(.0067,.007,.008),SKIN,10)
		var pivot := finger.bake(hand,_matte,"Finger"+str(i))
		pivot.position = base
		_digits.append(pivot)

func _lower_body() -> void:
	var pants := Form.new()
	pants.ball(Vector3(0,.535,-.021),Vector3(.172,.126,.144),_denim,22)
	for s in [-1.,1.]:
		var knee := Vector3(s*.148,.508,-.399)
		pants.tube([Vector3(s*.079,.522,-.067),Vector3(s*.118,.539,-.221),knee],.109,_denim,22,.73,.89)
		pants.ball(knee,Vector3(.079,.078,.08),_denim,20)
		pants.tube([knee,Vector3(s*.152,.355,-.371),Vector3(s*.136,.148,-.336),Vector3(s*.136,.097,-.34)],.077,_denim,20,.78)
		var sole := Vector3(s*.135,.048,-.416)
		pants.ball(sole,Vector3(.067,.042,.135),BLACK,20)
		pants.ball(sole+Vector3(0,.031,.008),Vector3(.066,.063,.13),STEEL,20,.23)
	pants.bake(_rig,_cloth,"Denim")

static func _frame(x: float,y: float) -> Vector3:
	var width := .193+.036*smoothstep(.23,.88,y)-.015*exp(-pow((y-.37)*6.,2.))
	var z := .166 + .042*pow(y*1.6-.58,2.) - .029*x*x
	return Vector3(x*width,.463+y*.455,z)

func _chair() -> void:
	var g := Form.new()
	var mesh := Form.new()
	g.ball(Vector3(0,.382,-.03),Vector3(.272,.061,.26),BLACK,36)
	g.ball(Vector3(0,.351,-.033),Vector3(.255,.053,.25),CHAIR,30)
	g.tube([Vector3(0,.072,0),Vector3(0,.262,0)],.046,BLACK,24)
	g.tube([Vector3(0,.251,0),Vector3(0,.321,0)],.029,STEEL,24)
	for i in 5:
		var spoke := Vector3(sin(i*TAU/5.),0,cos(i*TAU/5.))
		var wheel := spoke*.337
		g.tube([Vector3(0,.126,0),spoke*.155+Vector3.UP*.115,wheel+Vector3.UP*.075],.035,CHAIR,12,.62,.64)
		g.ball(wheel+Vector3.UP*.039,Vector3(.035,.039,.038),BLACK)
	for s in [-1.,1.]:
		g.tube([Vector3(s*.027,.328,.014),Vector3(s*.057,.35,.216),Vector3(s*.075,.435,.226),_frame(s*.86,.36)],.024,CHAIR,12)
		g.tube([Vector3(s*.167,.336,.016),Vector3(s*.298,.407,.016),Vector3(s*.3,.639,-.012)],.023,BLACK,12)
		for j in 13:
			var phi := lerpf(-1.57079,1.57079,j/12.)
			var r := pow(cos(phi),.46)
			for i in 24:
				var angle := TAU*i/24.
				var x: float = .3+s*.042*r*signf(sin(angle))*pow(absf(sin(angle)),.48)
				var z := -.044+.139*r*signf(cos(angle))*pow(absf(cos(angle)),.48)
				var y := .647+.02*signf(sin(phi))*pow(absf(sin(phi)),.46)
				g.point(Vector3(s*x,y,z),CHAIR)
		g.rings(24,13)
	# The woven back displays the jersey through its gaps as the camera moves.
	for i in 93:
		var vertical := PackedVector3Array()
		for j in 20:
			vertical.append(_frame(-1.+2.*i/92.,j/19.))
		mesh.tube(vertical,.00135,BLACK,4)
	for i in 101:
		var horizontal := PackedVector3Array()
		for j in 13:
			horizontal.append(_frame(-1.+j/6.,i/100.))
		mesh.tube(horizontal,.00126,CHAIR,4)
	var rim := PackedVector3Array()
	for i in 129:
		var a := TAU*i/128.
		var x := signf(sin(a))*pow(absf(sin(a)),.18) if i%64 != 0 else 0.
		var y := .5+.5*signf(cos(a))*pow(absf(cos(a)),.18) if (i+32)%64!=0 else .5
		rim.append(_frame(x,y))
	g.tube(rim,.017,BLACK,14)
	g.ball(_frame(0.,1.),Vector3(.017,.017,.017),BLACK)
	g.bake(_seat,_matte,"Chair")
	mesh.bake(_seat,_matte,"WovenBack")

func animate(time: float, activity: String) -> void:
	if _moving:
		_set_walking(false)
	var custom := Motion.loop(Motion.clip("founder."+activity),time)
	var dt := time-_last_time if time>_last_time and _last_time>=0. else 1.
	_last_time = time
	var lost := activity=="lost"
	var won := activity=="won"
	var pitch := activity=="pitch"
	var build := activity=="build"
	var scale_up := activity=="scale"
	var blend := 1.-exp(-5.*dt)
	var next_lean := -.048 if lost else (.045 if won else 0.)
	var next_turn := 0.
	# Glance from the main display to the laptop on the left or the rack on the right.
	var check := smoothstep(-.67,.26,sin(time*1.72))
	if activity=="work":
		next_turn = .18+.57*check
		next_lean = -.028*check
	elif scale_up:
		next_turn = -.21-.65*check
		next_lean = -.039-.008*check
	elif pitch:
		next_turn = -.68
		next_lean = -.032
	elif build:
		next_lean = -.031-.009*sin(time*2.6)
	_lean = lerpf(_lean,next_lean,blend)
	_turn = lerpf(_turn,next_turn,blend)
	_explain = lerpf(_explain,smoothstep(-.82,.29,sin(time*2.19)) if pitch else 0.,blend)
	_mouse = lerpf(_mouse,1. if scale_up else 0.,blend)
	var typing := 0. if lost or won or pitch or scale_up else 1.
	if activity == "idle":
		typing *= smoothstep(-.5,.4,sin(time*1.83))
	var breath := sin(time*2.27)
	var glance := pow(maxf(0.,sin(time*.9)),8.)
	_body.position.y = breath*.0022
	_body.rotation.x = breath*.0025 + _lean*.49
	_body.position.z = _lean*.83
	_head.rotation.x = -.097 + breath*.012 - .106*glance + 4.*_lean + (.075*sin(5.*time) if pitch else 0.)
	_head.rotation.y = _turn + .047*sin(time*.86) + .014*sin(time*2.63)
	_head.rotation.z = .021*sin(time*.72) - .23*_lean
	for i in 2:
		var beat := sin(time*(16. if build else 12.4)+i*PI)
		_arms[i].rotation.x = -.72*_lean + (.023 if build else .007)*typing*(.5+.5*beat)
		_hands[i].rotation.x = .025*typing*beat
		_hands[i].rotation.y = .036*typing*sin(time*3.71+i)
	# Open the left hand to punctuate a speakerphone pitch. The right hand
	# sweeps over to the mouse for server work, then returns to the keys.
	_arms[0].rotation.x += _explain*(.59+.14*sin(time*5.6))
	_arms[0].rotation.y = .46*_explain
	_hands[0].rotation.z = 1.21*_explain
	_hands[0].rotation.y -= .48*_explain
	_arms[1].rotation.x += .014*_mouse
	_arms[1].rotation.y = -.55*_mouse
	_hands[1].rotation.y += .32*_mouse
	if custom:
		# Use the articulated limbs for a seated edit too. The original
		# character's tailored, pre-bent sleeves cannot reach a new target.
		_set_walking(true)
		if _avatar:
			_avatar.express(time,typing*.25)
		else:
			_rig.get_node("Hips").position = _body.transform*HIP
	if _avatar or custom:
		if _avatar and not custom:
			_avatar.express(time,typing*.25)
		for i in 2:
			var s := i*2.-1.
			var arm := _body.transform*_arms[i].transform
			var palm := _palms[i]
			palm.transform = arm*_hands[i].transform
			_bend(i*5+3,arm.origin,palm.position,Vector3(.41*s,-1.,.84),.294,.254)
			var shoe := _limbs[i*5+2]
			shoe.position = Vector3(.133*s,.114,-.341)
			shoe.rotation = Vector3(0.,-s*.112,0.)
			_bend(i*5,HIP+Vector3.RIGHT*.087*s,shoe.position,Vector3(.061*s,0.,-1.),.426,.428)
		if custom:
			_apply_pose(custom,1.)
		return
	for i in _digits.size():
		_digits[i].rotation.x = typing*.106*(.5+.5*sin(time*(15.+i*.43)+i*2.))
	_digits[4].rotation.x -= _mouse*.12*pow(maxf(0.,sin(time*7.)),8.)

# The close-up desk pose has a single tailored sleeve. Away from the desk,
# tapered upper and lower sections articulate around a gathered elbow.
func _sleeve_section(radius: float, length: float, cuff: bool) -> Form:
	var f := Form.new()
	for j in 35:
		var t := 1.-j/34.
		var r := radius*lerpf(1.,.685 if cuff else .87,t)
		var rib := cuff and t>.82
		if rib:
			r *= .855
		for k in 24:
			var a := k*TAU/24.
			var fold := .003*sin(32.*t+sin(a*3.+17.*t))+.002*cos(12.*a-9.*t)
			if rib:
				fold = .0008*sin(a*12.)
			var p := Vector3(sin(a)*(r+fold),-length*t,cos(a)*(r+fold))
			f.point(p,(_thread if rib else _jersey)*(.91+18.*fold))
	f.rings(24,35)
	f.ball(Vector3.ZERO,Vector3(1.,.89,1.)*radius,_jersey.darkened(.08),22)
	if cuff:
		f.ball(Vector3.DOWN*length,Vector3(.042,.016,.042),_thread,18)
	return f

func _moving_limbs(side: float) -> void:
	var thigh := Form.new()
	var shin := Form.new()
	var shoe := Form.new()
	thigh.ball(Vector3.ZERO,Vector3(.106,.116,.125),_denim,18)
	thigh.tube([Vector3.ZERO,Vector3.DOWN*.086,Vector3.DOWN*.237,Vector3.DOWN*.426],.106,_denim,20,.742,.94)
	shin.ball(Vector3.ZERO,Vector3(.078,.078,.08),_denim,18)
	shin.tube([Vector3.ZERO,Vector3(0,-.108,.011),Vector3(0,-.198,.017),Vector3.DOWN*.386,Vector3.DOWN*.428],.077,_denim,20,.72,.94)
	shin.tube([Vector3.DOWN*.382,Vector3.DOWN*.41],.06,_denim.darkened(.18),18)
	shoe.ball(Vector3(0,-.068,-.069),Vector3(.068,.033,.138),BLACK,22)
	shoe.ball(Vector3(0,-.03,-.057),Vector3(.066,.062,.127),STEEL,22,.21)
	for k in 5:
		var laces := Vector3(0,.027-k*.004,-.04-k*.014)
		shoe.tube([laces-Vector3.RIGHT*.032,laces+Vector3.UP*.004,laces+Vector3.RIGHT*.032],.0023,BLACK,6)
	for part in [thigh,shin,shoe,_sleeve_section(.082,.294,false),_sleeve_section(.071,.254,true)]:
		_limbs.append(part.bake(_rig,_cloth,"Limb"+str(_limbs.size())))
	var sock := Form.new()
	sock.ball(Vector3(0,-.029,-.049),Vector3(.055,.041,.121),Color("505363"),18,.18)
	sock.ball(Vector3(0,-.044,-.131),Vector3(.051,.033,.052),_denim,16)
	sock.ball(Vector3(0,-.006,.012),Vector3(.056,.065,.06),Color("505363"),16)
	_socks.append(sock.bake(_rig,_cloth,"Sock"+str(_socks.size())))
	if side<0.:
		var hips := Form.new()
		hips.ball(Vector3.ZERO,Vector3(.173,.129,.145),_denim,24)
		hips.bake(_rig,_cloth,"Hips")
	var palm := _hands[-1].duplicate() as Node3D
	_rig.add_child(palm)
	_palms.append(palm)

func _set_walking(on: bool) -> void:
	_moving = on
	if not _avatar:
		_rig.get_node("Denim").visible = not on
		_rig.get_node("Hips").visible = on
		for sleeve in _arms:
			sleeve.visible = not on
		for part in _limbs:
			part.visible = on
		for hand in _palms:
			hand.visible = on
		for sock in _socks:
			sock.visible = false
	if not on:
		_eyes.visible = true
		_seat.position = Vector3.ZERO
		_rig.transform = Transform3D.IDENTITY
		_body.transform = Transform3D.IDENTITY

# Two-bone inverse kinematics with a pole vector for the bend direction.
func _bend(first: int, a: Vector3, b: Vector3, pole: Vector3, upper: float, lower: float) -> void:
	var length := a.distance_to(b)
	if length<.0001:
		b = a+Vector3.DOWN*.0001
		length = .0001
	var axis := a.direction_to(b)
	var base := (length*length+upper*upper-lower*lower)/(2.*length)
	var height := sqrt(maxf(0.,upper*upper-base*base))
	var normal := pole.slide(axis)
	if normal.length_squared()<.000001:
		normal = (Vector3.BACK if absf(axis.z)<.9 else Vector3.RIGHT).slide(axis)
	var middle := a+axis*base+normal.normalized()*height
	_align(_limbs[first],a,middle,upper)
	_align(_limbs[first+1],middle,b,lower)

func _align(part: Node3D, a: Vector3, b: Vector3, length: float) -> void:
	var y := b.direction_to(a)
	var x := Vector3.RIGHT.slide(y)
	if x.length_squared()<.001:
		x = Vector3.BACK.slide(y)
	x = x.normalized()
	part.transform = Transform3D(Basis(x,y*a.distance_to(b)/length,x.cross(y)),a)

func _step(i: int, r: Routine, pelvis: Vector3) -> void:
	var side := i*2.-1.
	var swing := side*sin(r.stride)*r.walk
	var lift := maxf(0.,side*cos(r.stride))*r.walk
	var ankle := Vector3(side*.133,.114,-.341)
	var foot := Vector3(side*(.12+.246*r.spread),.114+.095*lift+.072*r.hop,.028*side-.213*swing)
	ankle = ankle.lerp(foot,r.rise)
	ankle = ankle.lerp(Vector3(side*.119,.581,-.854+side*.007),r.rest)
	ankle.y += .098*sin(PI*r.rest)
	_bend(i*5,pelvis+Vector3.RIGHT*side*.087,ankle,Vector3(.061*side,.46*r.rest,-1.),.426,.428)
	var shoe := _limbs[i*5+2]
	shoe.position = ankle
	shoe.rotation = Vector3(-.29*lift+1.03*r.rest,-side*(.112+.084*r.spread),0.)
	if not _avatar:
		_socks[i].transform = shoe.transform
		shoe.visible = r.rest<.07
		_socks[i].visible = not shoe.visible

func _gesture(i: int, r: Routine, pelvis: Vector3, fork: bool) -> void:
	var s := i*2.-1.
	var shoulder := _body.transform*Vector3(s*.188,1.003,-.118)
	var wrist := Vector3(s*.141,.797,-.428)
	var pose := Vector3.ZERO
	var swing := s*sin(r.stride)*r.walk
	var arc := .12+2.717*r.spread
	var moving := Vector3(s*(.191+.49*sin(arc)),shoulder.y-.49*cos(arc)+.032*absf(swing),-.077+.177*swing)
	wrist = wrist.lerp(moving,r.rise)
	wrist.y += .188*r.rise*(1.-r.rise)
	pose = pose.lerp(Vector3(-1.13+2.61*r.spread,.17*s,-s*1.3),r.rise)
	var seated := r.away*(1.-r.rise)
	var lap := pelvis+Vector3(.202*s,.097,-.251)
	wrist = wrist.lerp(lap,seated)
	pose = pose.lerp(Vector3(-.55,s*.27,0.),seated)
	if r.reach>0. and fork:
		if i==1:
			var grip := _rig.transform.affine_inverse()*(r.fork_pose()*Vector3(0,0,.119))
			var hold := Vector3(.04+.22*r.bite,.36,-1.08)
			wrist = wrist.lerp(grip-Basis.from_euler(hold)*Vector3(-.024,-.018,-.088),r.reach)
			pose = pose.lerp(hold,r.reach)
		else:
			wrist = wrist.lerp(Vector3(-.181,.774,-.332),r.reach)
			pose = pose.lerp(Vector3(0.,-.28,.14),r.reach)
	elif r.reach>0.:
		var meal := _rig.transform.affine_inverse()*r.plate_position()
		wrist = wrist.lerp(meal+Vector3(s*.099,-.016,.076),r.reach)
		pose = pose.lerp(Vector3(-.136+.33*r.bite,.315*s,-s*1.14),r.reach)
	if r.rest>0.:
		var folded := pelvis+Vector3(.124*s,.153,.212+.062*s)
		wrist = wrist.lerp(folded,r.recline)
		pose = pose.lerp(Vector3(-.08,1.19*s,-s*.5),r.recline)
	_bend(i*5+3,shoulder,wrist,Vector3(.41*s,-1.,.84),.294,.254)
	var palm := _palms[i]
	palm.position = wrist
	palm.rotation = pose
	if r.spread>0.:
		var fingertips := Vector3(s*sin(arc),-cos(arc),-.05).normalized()
		var extension := Basis(Quaternion(Vector3.FORWARD,fingertips))*Basis(Vector3.FORWARD,1.4*s)
		palm.basis = palm.basis.slerp(extension,smoothstep(0.,.14,r.spread))
	for finger in palm.get_children():
		if finger.name.begins_with("Finger"):
			var curl := (1.21 if i==1 else .17) if fork else .68
			finger.rotation.x = -.18*r.rise-curl*r.reach

func pose_day(r: Routine, fork := false) -> void:
	if r.away<=0.:
		animate(0.,"idle")
		return
	if not _moving:
		_set_walking(true)
	_rig.transform = Transform3D(Basis(Vector3.UP,r.yaw),r.origin)
	_seat.position.z = .49*r.away
	_eyes.visible = r.recline<.82
	var bend := r.rise*(1.-r.rise)
	var sway := sin(r.stride)*r.walk
	var pelvis := Vector3(.017*sway,.535+.414*r.rise-.022*sway*sway,-.021-.356*bend)
	pelvis.y += .067*r.hop-.044*r.spread+.062*r.rest
	if _avatar:
		_avatar.express(r.stride*.48+r.breath*.34+r.spread*.61,maxf(r.walk,r.spread),r.recline)
	else:
		_rig.get_node("Hips").position = pelvis
	var lean := .235*r.rise-.872*bend-.061*r.walk-.093*r.bite+.036*r.spread
	lean = lerpf(lean,1.734,r.recline)+.006*r.breath
	var body_basis := Basis(Vector3.RIGHT,lean)*Basis(Vector3.UP,.1*sway-.235*r.recline)
	_body.transform = Transform3D(body_basis,pelvis-body_basis*HIP)
	_head.rotation = Vector3(-.104-.165*r.rise-.124*r.reach+.149*r.bite+.037*r.breath,
		-.077*sway+.097*r.spread-.216*r.recline,-.024*sway+.063*r.bite-.077*r.recline)
	for i in 2:
		_step(i,r,pelvis)
		_gesture(i,r,pelvis,fork)
	if r.pose:
		_apply_pose(r.pose,r.weight)

# A wrist/ankle is in the actor's floor frame. The solver works from the
# animated shoulder or hip, so a raised torso can leave a hand fixed in space.
func _apply_pose(pose: Dictionary, weight: float) -> void:
	var degrees := PI/180.
	var pelvis: Vector3 = _body.transform*HIP+pose.get("hips",Vector3.ZERO)*weight
	# Interpolate the sampled orientation when blending out a full turn.
	# Scaling a 360-degree key by the weight would unwind the entire move.
	var spine := _body.basis*Basis.IDENTITY.slerp(Basis.from_euler(pose.get("body",Vector3.ZERO)*degrees),weight)
	_body.transform = Transform3D(spine,pelvis-spine*HIP)
	_head.basis *= Basis.IDENTITY.slerp(Basis.from_euler(pose.get("head",Vector3.ZERO)*degrees),weight)
	if not _avatar:
		_rig.get_node("Hips").position = pelvis
	for i in 2:
		var side := i*2.-1.
		var suffix := "_l" if i==0 else "_r"
		var wrist := _palms[i]
		var ankle := _limbs[i*5+2]
		var shoulder := _body.transform*Vector3(.188*side,1.003,-.118)
		var hip := pelvis+spine*Vector3.RIGHT*.087*side
		_target(wrist,shoulder,pose,"hand"+suffix,weight,.294,.254)
		_target(ankle,hip,pose,"foot"+suffix,weight,.426,.428)
		var elbow := Vector3(.41*side,-1.,.84)
		var knee := Vector3(.061*side,0.,-1.)
		_bend(i*5+3,shoulder,wrist.position,elbow.lerp(pose.get("elbow"+suffix,elbow),weight),.294,.254)
		_bend(i*5,hip,ankle.position,knee.lerp(pose.get("knee"+suffix,knee),weight),.426,.428)
		if not _avatar:
			_socks[i].transform = ankle.transform

static func _target(end: Node3D, origin: Vector3, pose: Dictionary, key: String, weight: float, a: float, b: float) -> void:
	if pose.has(key):
		var offset: Vector3 = pose[key]-origin
		var length := offset.length()
		var direction := offset/length if length>.0001 else Vector3.DOWN
		var target := origin+direction*clampf(length,absf(a-b)+.001,a+b-.0001)
		end.position = end.position.lerp(target,weight)
	if pose.has(key+"_rotation"):
		end.basis = end.basis.slerp(Basis.from_euler(pose[key+"_rotation"]*(PI/180.)),weight)
