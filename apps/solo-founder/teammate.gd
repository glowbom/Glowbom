extends Node3D
## Low-detail human figures for the overhead office. Reuse the founder's
## indexed surface builder, batching each rigid joint into a single mesh.
const Form := preload("res://founder.gd").Form
const Kit := preload("res://model_kit.gd")
const Config := preload("res://custom_config.gd")
const Team := preload("res://team.gd")
const Motion := preload("res://motion.gd")
const RADIANS := PI/180.
const AvatarRig := preload("res://avatar_rig.gd")
var _avatar: AvatarRig
const SIDES := [-1., 1.]
const INK := Color("171d27")
const FRAME := Color("363c46")
const GOLD := Color("deb276")
# Skin, hair roots, highlights, garment and trim in portrait order.
const LOOKS := [
	["bf8062","211617","493225","1a2232","131a27"], # Pulse
	["a16349","261719","573126","c69c7e","ae8261"], # Bruna
	["ce8a64","805132","e7b67f","fff0d7","385897"], # Athina
	["b77955","301f17","67432e","334862","ada69d"], # G
	["c78562","45271c","936447","aa8562","c3a47f"], # Glowbi
	["be795b","171319","37231b","ffc222","125a39"], # Luiza
	["ad6f52","4e433c","b8afa3","ad421e","85311a"], # Herakles
	["c38769","806958","e9d4bb","b74b1b","15253b"], # Calliope
	["bb7a59","34251e","735140","446282","819ab6"], # Aristotle
	["b67556","20171a","432920","c44638","a33127"], # Fernanda
	["ce8e73","7c4642","db9185","1e504f","252327"], # Jessica
	["865039","291e1e","514743","353333","b2c6dd"], # Gilberto
]

var _id: int
var _human := false
var _skin: Color
var _roots: Color
var _tips: Color
var _shirt: Color
var _trim: Color
var _slim: bool
var _width: float
var _height: float
var _body := Node3D.new()
var _chair: Node3D
var _spine := Node3D.new()
var _head := Node3D.new()
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _pose_legs := true
var _finish := StandardMaterial3D.new()
var _last := -1.
var _rest := 0.
var _mouse := 0.
var _nod := 0.
var _active := 0.
var _rise := 0.
var _walk := 0.
var _stride := 0.
var _chat := 0.
var _speak := 0.

func setup(index: int, visiting := false, human_colors := [], human_model := "", chair_model := "") -> void:
	_id = index
	# Human colleagues borrow a body rig, never another teammate's pack identity.
	_human = not human_colors.is_empty()
	var look: Array = human_colors if _human else LOOKS[index]
	_skin = Color(look[0])
	_roots = Color(look[1])
	_tips = Color(look[2])
	_shirt = Color(look[3])
	_trim = Color(look[4])
	_slim = index in [1,2,5,7,9,10]
	_width = .171 if _slim else (.21 if index in [6,8,11] else .197)
	_height = 1.01 if _slim else 1.048
	_height += .012*sin(index*5.1)
	_finish.vertex_color_use_as_albedo = true
	_finish.vertex_color_is_srgb = true
	_finish.roughness = .76
	_finish.metallic_specular = .28
	add_child(_body)
	_body.add_child(_spine)
	_spine.position.y = .53
	_spine.add_child(_head)
	_head.position = Vector3(0, _height+.176-.53, -.137)
	if not visiting and chair_model:
		_chair = Kit.mount(self,chair_model,"root","office_chair") if chair_model!="none" else null
	elif not visiting:
		_seat()
	var model: String = human_model if _human else Config.section("team").members[Team.IDS[index]].get("model","")
	if model:
		# Visitors and desk workers share the same rig and existing IK targets.
		_width = .199
		_height = 1.
		_head.position = Vector3(0,.66,-.203)
		_avatar = AvatarRig.new(model,_body,_spine,_head)
		for i in 2:
			for j in 3:
				_legs.append(_avatar.limbs[i*5+j])
			_arms.append(_avatar.limbs[i*5+3])
			_arms.append(_avatar.limbs[i*5+4])
			_arms.append(_avatar.palms[i])
	else:
		_make_legs()
		_outfit()
		_portrait()
		for s in SIDES:
			_arm(s)
	animate(0., "idle", false)
	_last = -1.

func _seat() -> void:
	if Kit.has_model("office_chair"):
		_chair = Kit.mount(self, "office_chair")
		return
	var g := Form.new()
	# Swivel column, five spokes and casters.
	g.tube([Vector3(0,.087,0),Vector3(0,.22,0),Vector3(0,.387,0)],.051,INK,10,.76)
	g.tube([Vector3(0,.214,0),Vector3(0,.321,0)],.047,Color("8d9293"),10)
	for i in 5:
		var dir := Vector3(sin(TAU*i/5.),0,cos(TAU*i/5.))
		var edge := dir*.324
		g.tube([Vector3.UP*.133,dir*.21+Vector3.UP*.108,edge+Vector3.UP*.077],.031,FRAME,6,.67)
		g.ball(edge+Vector3.UP*.042,Vector3(.038,.042,.036),INK,6)
	g.ball(Vector3(0,.408,-.045),Vector3(.267,.069,.266),INK,16)
	g.ball(Vector3(0,.379,-.055),Vector3(.245,.047,.24),FRAME,12)
	# Contoured back, pinched at the lumbar support.
	for row in [Vector4(.391,.128,.022,.151), Vector4(.491,.192,.039,.155),
			Vector4(.638,.206,.031,.144),Vector4(.783,.217,.026,.182),
			Vector4(.935,.231,.028,.212),Vector4(.983,.202,.026,.217),
			Vector4(.991,.184,.001,.215)]:
		for j in 18:
			var a := TAU*j/18.
			var x := signf(sin(a))*pow(absf(sin(a)),.65)
			g.point(Vector3(row.y*x,row.x,row.w+row.z*cos(a)-.037*x*x),FRAME if j in [4,5,13,14] else INK)
	g.rings(18,7)
	g.tube([Vector3(0,.34,.04),Vector3(0,.424,.217),Vector3(0,.638,.197)],.045,FRAME,8,.75,.6)
	for s in SIDES:
		g.tube([Vector3(0,.54,.206),Vector3(.165*s,.695,.162),Vector3(.217*s,.907,.178)],.022,FRAME,7,.68)
		g.tube([Vector3(.15*s,.365,0),Vector3(.281*s,.415,0),Vector3(.281*s,.648,-.037)],.022,FRAME,7)
		g.ball(Vector3(.281*s,.65,-.061),Vector3(.04,.025,.134),INK,10)
	_chair = g.bake(self,_finish,"Chair")

func _make_legs() -> void:
	var jeans := Color("262d3b") if _id != 11 else Color("252228")
	var thigh := Form.new()
	var calf := Form.new()
	var foot := Form.new()
	thigh.ball(Vector3.ZERO,Vector3(.106,.109,.108),jeans,10)
	thigh.tube([Vector3.ZERO,Vector3.DOWN*.16,Vector3.DOWN*.424],.102,jeans,12,.72,.95)
	calf.ball(Vector3.ZERO,Vector3(.076,.073,.073),jeans,10)
	calf.tube([Vector3.ZERO,Vector3(0,-.148,.014),Vector3(0,-.411,.004)],.071,jeans,10,.67)
	foot.ball(Vector3(0,-.08,-.053),Vector3(.066,.034,.138),Color("b7afa5"),10)
	foot.ball(Vector3(0,-.038,-.053),Vector3(.065,.059,.135),FRAME,10,.21)
	for part in [thigh,calf,foot]:
		_legs.append(part.bake(_body,_finish,"Leg"+str(_legs.size())))
	# Both legs share the same three ArrayMeshes.
	for i in 3:
		var copy := _legs[i].duplicate() as MeshInstance3D
		_body.add_child(copy)
		_legs.append(copy)

func _pose_leg(i: int, suffix: String, pose: Dictionary) -> void:
	var s: float = SIDES[i]
	var spread := .093 if _slim else .148
	var hip := _spine.position + Vector3(s*.088,0.,.026)
	var foot := Vector3(s*spread,.117,-.348+s*.037)
	# Alternate a planted foot with a lifted one. Stride follows distance,
	# so longer routes produce extra steps instead of gliding faster.
	var swing := s*sin(_stride)*_walk
	var lift := maxf(0.,s*cos(_stride))*_walk
	foot = foot.lerp(Vector3(.119*s,.117+.109*lift,-.218*swing+.029*s),_rise)
	foot = pose.get("foot"+suffix,foot)
	var pole: Vector3 = pose.get("knee"+suffix,Vector3(.083*s,0.,-1.))
	var knee := _bend(hip,foot,pole,.424,.411)
	_place(_legs[i*3],hip,knee,.426 if _avatar else .424)
	_place(_legs[i*3+1],knee,foot,.428 if _avatar else .411)
	_legs[i*3+2].position = foot
	_legs[i*3+2].rotation = Vector3(-.24*lift,-s*.09,0.)
	if pose.has("foot"+suffix+"_rotation"):
		_legs[i*3+2].rotation = pose["foot"+suffix+"_rotation"]*RADIANS

func _collar(g: Form, center: Vector3, width: float, depth: float, fall: float, radius: float, tint: Color) -> void:
	var path := PackedVector3Array()
	for i in 23:
		var a := i*TAU/22.
		path.append(center+Vector3(width*sin(a),fall*minf(cos(a),0.),depth*cos(a)))
	g.tube(path,radius,tint,6)

func _outfit() -> void:
	var g := Form.new()
	var w := _width
	var h := _height
	var neckline := Vector3(0,h+.043,-.103)
	g.tube([Vector3(0,h-.066,-.095),neckline,Vector3(0,h+.152,-.134)],.071,_skin.darkened(.13),12,.71)
	# Torso loft. The centre of each progressively narrower cross section
	# leans toward the workstation, with fabric gathered at the waist.
	var rings := [
		Vector4(.475,.137,.098,.002),Vector4(.508,.178,.137,.003),
		Vector4(.566,.187,.139,.001),Vector4(.628,.17,.132,-.016),
		Vector4(.672,.17,.128,-.02),Vector4(.731,.155,.119,-.028),
		Vector4(h-.212,w*.94,.132,-.049),Vector4(h-.135,w*.99,.142,-.069),
		Vector4(h-.074,w*1.11,.138,-.084),Vector4(h-.014,w*1.146,.122,-.094),
		Vector4(h+.028,w*1.077,.103,-.099),Vector4(h+.044,w*.75,.091,-.101),
		Vector4(h+.061,.057,.066,-.109)]
	for j in rings.size():
		var row: Vector4 = rings[j]
		for i in 28:
			var a := TAU*i/28.
			var fold := .0035*sin(8.*a+1.69*j)+.002*sin(5.*j+3.*a)
			var p := Vector3((row.y+fold)*sin(a),row.x,row.w+(row.z+fold)*cos(a))
			var tint := _shirt
			if j>=11 and cos(a)<-.89:
				tint = _skin.darkened(.15)
			if _id in [3,10,11] and cos(a)<-.81:
				tint = _trim if cos(a)<-.87 else _shirt.darkened(.23)
			if _id==2 and j>=9:
				tint = _skin
				if i in [8,9,19,20] and j<11:
					tint = _shirt
			if _id==7 and (j<7 or j>=11):
				tint = _trim
			var shadow := .73 if j==0 else (.87 if j in [3,6,12] else 1.)
			g.point(p,tint*(shadow+fold*10.))
	g.rings(28,rings.size())
	if _id in [4,8]:
		g.ball(Vector3(0,h-.009,.018),Vector3(.146,.119,.087),_shirt.darkened(.17),12,.39)
		_collar(g,neckline,.129,.141,.075,.03,_shirt)
		for s in SIDES:
			g.tube([Vector3(.046*s,h-.013,-.225),Vector3(.052*s,h-.125,-.215),Vector3(.052*s,h-.18,-.198)],.004,_trim,5)
	elif _id==7:
		g.tube([neckline-Vector3.UP*.031,neckline+Vector3.UP*.066],.071,_trim,12)
		for i in 3:
			_collar(g,neckline-Vector3.UP*(.042*i),.142+.031*i,.108+.02*i,.116-.024*i,.034,_shirt.lightened(.042*i))
	elif _id==2:
		for s in SIDES:
			g.tube([Vector3(.124*s,h-.03,-.005),Vector3(.132*s,h+.037,-.113),Vector3(.13*s,h-.02,-.182),Vector3(0,h-.106,-.219)],.009,_shirt,6)
			g.tube([Vector3(.131*s,h-.028,-.187),Vector3(0,h-.12,-.223)],.005,_trim,6)
	elif _id in [3,11,10]:
		_collar(g,neckline,.085,.084,.071,.015,_trim)
		for s in SIDES:
			g.tube([Vector3(.082*s,h+.05,-.16),Vector3(.1*s,h-.035,-.216),Vector3(.075*s,h-.175,-.199),Vector3(.051*s,.63,-.144)],.021,_shirt.lightened(.09),7,.52,.45)
		if _id==10:
			_collar(g,neckline,.094,.112,.121,.01,INK)
			for s in SIDES:
				g.ball(Vector3(.061*s,h-.006,-.2),Vector3(.035,.048,.026),INK,10)
	else:
		_collar(g,neckline+Vector3.UP*.006,.092,.121,.05,.011,_trim)
	g.bake(_spine,_finish,"Wardrobe",_spine.position)

func _portrait() -> void:
	var g := Form.new()
	var rows := [Vector4(-.109,.011,.018,-.062),Vector4(-.099,.039,.041,-.043),
		Vector4(-.079,.057,.061,-.026),Vector4(-.056,.068,.078,-.013),
		Vector4(-.037,.072,.085,-.006),Vector4(-.019,.076,.094,-.002),
		Vector4(-.003,.078,.094,.001),Vector4(.017,.08,.098,.001),
		Vector4(.042,.08,.101,.003),Vector4(.076,.063,.085,.007),
		Vector4(.098,.046,.063,.008),Vector4(.112,.009,.01,.008)]
	for j in rows.size():
		var row: Vector4 = rows[j]
		for i in 24:
			var a := TAU*i/24.
			var p := Vector3(row.y*sin(a),row.x,row.w+row.z*cos(a))
			if _slim and j<5:
				p.x *= .91
			var c := _skin.darkened(.1) if j==6 and cos(a)<-.68 else _skin
			if j<=3 and _id in [3,6,8,11]:
				c = c.lerp(_roots,.49)
			g.point(p,c)
	g.rings(24,rows.size())
	g.tube([Vector3(0,.007,-.089),Vector3(0,-.031,-.106),Vector3(0,-.037,-.094)],.008,_skin,7,1.53)
	g.tube([Vector3(-.021,-.059,-.087),Vector3(0,-.063,-.093),Vector3(.021,-.059,-.087)],.0034,_skin.lerp(Color("882d2d"),.65),6)
	for s in SIDES:
		g.ball(Vector3(.075*s,-.014,.003),Vector3(.012,.028,.017),_skin.darkened(.085),8)
		g.tube([Vector3(.014*s,.018,-.097),Vector3(.036*s,.019,-.088),Vector3(.056*s,.011,-.069)],.0038,_roots,6,.61)
		g.ball(Vector3(.032*s,-.005,-.086),Vector3(.014,.005,.004),Color("be9f89"),6)
		g.ball(Vector3(.032*s,-.005,-.089),Vector3(.006,.005,.005),INK,6)
		if _slim and _id!=9:
			g.ball(Vector3(.085*s,-.047,0),Vector3(.006,.012,.009),Color("1ca4a4") if _id==7 else GOLD,8)
		if _id in [6,8,11]:
			var beard := _tips.darkened(.19) if _id==6 else _roots
			var length := .124 if _id==8 else .102
			g.tube([Vector3(s*.067,-.023,-.028),Vector3(s*.052,-.073,-.06),Vector3(0,-length,-.074)],.012,beard,8,2.55)
			g.tube([Vector3(0,-.049,-.098),Vector3(.02*s,-.051,-.093),Vector3(.035*s,-.065,-.079)],.008, _roots,6,.48)
		if _id==8:
			var frame := PackedVector3Array()
			for i in 13:
				var a := TAU*i/12.
				frame.append(Vector3(s*(.037+.03*sin(a)),.023*cos(a)-.005,-.102+.008*sin(a)))
			g.tube(frame,.0034,INK,5)
			g.tube([Vector3(s*.064,.004,-.095),Vector3(s*.084,.008,.006)],.004,INK,5)
	if _id==8:
		g.tube([Vector3(-.009,0,-.103),Vector3(.009,0,-.103)],.003,INK,5)
	if _id==9:
		for s in SIDES:
			g.ball(Vector3(.105*s,-.009,.01),Vector3(.032,.052,.049),INK,10)
			g.ball(Vector3(.132*s,-.009,.01),Vector3(.011,.043,.038),Color("2b4680"),10)
		var band := PackedVector3Array()
		for i in 15:
			var a := PI*i/14.
			band.append(Vector3(.123*cos(a),.149*sin(a),.004))
		g.tube(band,.009,INK,6)
		g.tube([Vector3(.132,-.016,.004),Vector3(.116,-.057,-.072),Vector3(.035,-.072,-.12)],.004,INK,6)
		g.ball(Vector3(.033,-.072,-.119),Vector3(.016,.009,.01),INK,8)
	_hair(g)
	g.bake(_head,_finish,"Head")

func _hair(g: Form) -> void:
	var long := _id in [1,2,5,7,9,10]
	var curly := _id in [1,6,7,11]
	var bulk := 1.17 if long or _id==6 else 1.
	for j in 9:
		for i in 24:
			var a := TAU*i/24.
			var b := lerpf(1.77+.66*cos(a),.003,j/8.)
			var r := bulk+.045*cos(6.*a+1.18*j)
			g.point(Vector3(.087*sin(a)*sin(b)*r,.014+.114*cos(b),.009+.108*cos(a)*sin(b)*r),_roots)
	g.rings(24,9)
	# Sections swept from the crown to the nape, with deeper curls along
	# the outer edge and a varying part and length for each portrait.
	var length := .29 if _id in [2,5] else (.168 if _id in [1,9] else .123)
	for i in 32:
		var angle := TAU*i/32.
		var extend := long and cos(angle)>-.61
		var path := PackedVector3Array()
		var noise := sin(i*27.06)
		var color := _roots.lerp(_tips,.58+.18*noise)
		for j in 14:
			var t := j/13.
			var a := angle + (.54 if _id % 2==0 else -.47)*(1.-t)
			var b := lerpf(.045, 1.75+.67*cos(angle), t)
			if extend:
				b = minf(1.69, t*3.28)
			var curl := sin((17. if curly else 8.)*t+i*.75)
			var r := sin(b)*bulk + curl*(.089 if curly else .046)
			var p := Vector3(.087*sin(a)*r,.018+.112*cos(b)+.007*curl,.007+.103*cos(a)*r)
			if extend:
				var f := maxf(0.,(t-.5)*2.)
				var forward := smoothstep(.36,.9,sin(angle)) if _id in [2,5] else 0.
				p += Vector3(.025*sin(a),-length*(1.+.155*noise),.072)*f
				p.x += (.014*curl + .027*forward)*f
				p.z += f*(.018*curl - forward*.243)
			elif _id in [3,4,8] and cos(angle)<-.34:
				p.x += .025*(1.-t)
				p.y += .021
			if _id in [1,7,10]:
				p.x *= 1.1
			path.append(p)
		var u := Vector3(sin(angle),0.,cos(angle))
		for j in path.size():
			var t := j/13.
			var axis := (path[mini(j+1,13)]-path[maxi(j-1,0)]).normalized()
			var v := u.cross(axis).normalized()
			u = axis.cross(v)
			var radius := .022 if long or _id==6 else .015
			radius *= (.8+.2*sin(PI*t)) * (1.-pow(t,7)*.98)
			for k in 7:
				var theta := TAU*k/7.
				var p := path[j]+radius*(u*sin(theta)+v*cos(theta))
				var shade := color.lerp(_roots,.33-.19*cos(theta))
				g.point(p,shade)
		g.rings(7,14)

# Both arm bones run down local Y. The wrist target keeps the hands aligned
# with the keyboard and mouse as the spine rocks and the shoulders rise.
func _arm(s: float) -> void:
	var upper := Form.new()
	var fore := Form.new()
	var hand := Form.new()
	var bare := _id in [0,2,5]
	var radius := .055 if _slim else .066
	if _id==2:
		radius = .048
	for i in 13:
		var t := i/12.
		var r := radius * (1.-.225*t+.041*sin(i*2.5))
		if bare and t>.55:
			r *= .84
		var c := _skin if _id==2 or (bare and t>.5) else _shirt
		if _id==5 and i==6:
			c = _trim
		for j in 12:
			var a := j*TAU/12.
			var fold := 1.+.035*sin(3.*a+i)
			upper.point(Vector3(r*sin(a)*fold,-.285*t,r*cos(a)*fold),c)
		var short_sleeve := .79 if _slim else .84
		var rf := radius*(short_sleeve-.25*t+.045*sin(i*2.2))
		for j in 12:
			var a := j*TAU/12.
			fore.point(Vector3(rf*sin(a),-.252*t,rf*cos(a)), _skin if bare else _shirt.darkened(.15 if i>=11 else 0.))
	upper.rings(12,13)
	fore.rings(12,13)
	for part in [upper,fore]:
		part.indices.reverse()
		for j in part.normals.size():
			part.normals[j] = -part.normals[j]
	var width := radius * (.7 if bare else .84)
	upper.ball(Vector3.ZERO,Vector3(radius*1.02,radius*.795,radius),_skin if _id==2 else _shirt,12)
	fore.ball(Vector3.ZERO,Vector3(width,width,width),_skin if bare else _shirt,10)
	hand.ball(Vector3(0,0,-.035),Vector3(.039,.023,.061),_skin,10)
	hand.tube([Vector3(0,0,.018),Vector3(0,0,-.025)],.027,_skin,10,.98,.74)
	if _id in [0,3,5,8,10,11] and s<0:
		fore.tube([Vector3(0,-.225,0),Vector3(0,-.244,0)],.038,FRAME,10)
		fore.ball(Vector3(0,-.234,.036),Vector3(.015,.017,.007),GOLD,8)
	hand.tube([Vector3(-.023*s,-.004,-.025),Vector3(-.047*s,-.014,-.086)],.014,_skin,6,.63)
	for i in 4:
		var x := (i-1.5)*.018
		var length := .12+.019*sin(i*.96)
		hand.tube([Vector3(x,.006,-.075),Vector3(x,.005,-.109),Vector3(x,-.017,-length)],.01,_skin,6,.66)
	for part in [upper,fore,hand]:
		_arms.append(part.bake(_body,_finish,"Joint"+str(_arms.size())))

func meeting_pose(pose: Transform3D, rise: float, walk: float, stride: float, chat: float, speak: float) -> void:
	_body.transform = pose
	_pose_legs = true
	_rise = rise
	_walk = walk
	_stride = stride
	_chat = chat
	_speak = speak
	if _chair:
		# Push the chair back as the hips lift. It stays at this desk.
		_chair.position.z = .454*smoothstep(0.,.83,rise)

func meeting_head() -> Vector3:
	return _head.global_position + Vector3.UP*.205

func _bend(a: Vector3, b: Vector3, pole: Vector3, upper: float, lower: float) -> Vector3:
	# A clip can fold the limb completely, or align its pole with the target.
	var reach := b-a
	var distance := reach.length()
	var axis := reach/distance if distance>.00001 else Vector3.DOWN
	var bend := pole.slide(axis)
	if bend.length_squared()<.000001:
		bend = Vector3.BACK.slide(axis) if absf(axis.z)<.9 else Vector3.RIGHT.slide(axis)
	var span := maxf(distance,absf(upper-lower)+.0001)
	var along := (span*span+upper*upper-lower*lower)/(2.*span)
	return a+axis*along+bend.normalized()*sqrt(maxf(0.,upper*upper-along*along))

func _place(part: Node3D, a: Vector3, b: Vector3, length: float) -> void:
	var vector := b-a
	var y := -vector.normalized()
	var x := Vector3.RIGHT.slide(y)
	if x.length_squared()<.000001:
		x = Vector3.BACK.slide(y)
	x = x.normalized()
	part.transform = Transform3D(Basis(x,y*vector.length()/length,x.cross(y)),a)

func animate(t: float, job: String, selected: bool) -> void:
	var dt := t-_last if _last>=0. and t>_last else 1.
	_last = t
	var ease := 1.-exp(-5.*dt)
	var phase := t+_id*1.832
	_rest = lerpf(_rest,1. if job=="vacant" else (.04 if job=="idle" else 0.),ease)
	_active = lerpf(_active,0. if job in ["idle","vacant"] else 1.,ease)
	_mouse = lerpf(_mouse,1. if job=="hosting" or job=="sales" else 0.,ease)
	_nod = lerpf(_nod,1. if selected else 0.,ease)
	var breath := sin(phase*2.44)
	var sway := sin(_stride)*_walk
	var bow := _rise*(1.-_rise)
	var lean := lerpf(_rest*.204-.046*_active,.163-.052*_walk-.047*_speak,_rise)
	_spine.rotation = Vector3(lean-.83*bow+.008*breath,.104*sway+.052*_chat*sin(phase*2.),-.035*sway)
	_spine.position = Vector3(.019*sway,.53+.0028*breath+.408*_rise-.028*sway*sway,-.26*bow)
	var nod := -.098-.111*_active+.021*breath+.065*_nod*sin(phase*3.2)
	var glance := (.069+.29*_rest)*sin(phase*1.37)+_mouse*.14
	_head.rotation.x = lerpf(nod,-lean+.025*breath+.067*_chat*sin(phase*4.7),_rise)
	_head.rotation.y = lerpf(glance,.095*sin(phase*1.7)-.074*sway,_rise)
	_head.rotation.z = (.038+.053*_chat)*cos(phase*.92)
	var pose := {} if _human else Motion.agent(_id,job,t,_walk>.01,_rise>.01,_stride)
	if pose:
		_spine.position += pose.get("hips",Vector3.ZERO)
		_spine.rotation += pose.get("body",Vector3.ZERO)*RADIANS
		_head.rotation += pose.get("head",Vector3.ZERO)*RADIANS
	for i in 2:
		var s: float = SIDES[i]
		var suffix := "_l" if i==0 else "_r"
		if _pose_legs or pose:
			_pose_leg(i,suffix,pose)
		var mouse := _mouse*i
		var typing := _active*(1.-mouse)*sin(phase*15.+i*PI)
		var shoulder := _spine.transform*Vector3(s*_width*.943,_height-.532,-.093)
		var wrist := Vector3(s*.109-.042,.797+.004*typing,-.426+.006*sin(phase*3.1))
		wrist = wrist.lerp(Vector3(.235+.01*sin(phase*2.44),.811,-.46),mouse)
		wrist = wrist.lerp(Vector3(.118*s,.676,-.151),_rest)
		# Open-palm beats for the speaker. The listener rests one arm
		# across the waist and nods, then their roles switch.
		var lift := 0.
		if _rise>0.:
			var dominant := i==_id%2
			var beat := sin(phase*5.1+s)
			var gesture := _speak if dominant else .49*_speak
			var arm := Vector3(s*(_width+.055),.016+.039*absf(sway),-.074+s*.164*sway)
			if not dominant:
				arm = arm.lerp(Vector3(s*.046,.135,-.211),_chat)
			arm = arm.lerp(Vector3(s*(.163+.073*beat),.306+.082*beat,-.352+.061*cos(phase*4.2)),gesture)
			wrist = wrist.lerp(_spine.position+arm,_rise)+Vector3.UP*.17*bow
			lift = gesture if dominant else maxf(gesture,_chat*.65)
		wrist = pose.get("hand"+suffix,wrist)
		var pole: Vector3 = pose.get("elbow"+suffix,Vector3(.33*s,-1.,.41))
		var elbow := _bend(shoulder,wrist,pole,.285,.252)
		_place(_arms[i*3],shoulder,elbow,.294 if _avatar else .285)
		_place(_arms[i*3+1],elbow,wrist,.254 if _avatar else .252)
		var hand := _arms[i*3+2]
		hand.position = wrist
		var desk_pose := Vector3(-.038+.037*typing-.17*_rest,s*(.29-.28*mouse+.59*_rest),0.)
		var palm := Vector3(-1.29+lift*1.54,.36*s,-s*(1.19+lift*.96))
		hand.rotation = desk_pose.lerp(palm,_rise)
		if pose.has("hand"+suffix+"_rotation"):
			hand.rotation = pose["hand"+suffix+"_rotation"]*RADIANS
	if _avatar:
		_avatar.express(phase,maxf(_speak,_active*.6))
	# Rebuild the default seated legs once when a clip stops.
	_pose_legs = not pose.is_empty()
