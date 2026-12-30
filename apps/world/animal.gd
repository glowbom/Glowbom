extends "res://walker.gd"
## Local -Z is forward. A four-paw runner keeps the same gameplay capsule.
const SEGMENT := 0.342
const PAW := 0.071
var dragon := false
var coat: Color
var cream: Color
var stripe: Color
var gait: Dictionary
var ears: Array[Node3D] = []
var wings: Array[Node3D] = []
var tail: Array[Node3D] = []
var eyes: Node3D
var impact := 0.0
var airborne := false


func build(config: Dictionary, look: Dictionary = {}) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for parts in [thighs, calves, shoes, ears, wings, tail]:
		parts.clear()
	var game: Dictionary = config.get("game",{})
	var hero: Dictionary = game.get("hero",{})
	gait = game.get("animation",{})
	dragon = hero.get("model") == "dragon"
	coat = Color.from_string(hero.get("coatColor",""),Color("#d87932"))
	cream = Color.from_string(hero.get("accentColor",""),Color("#ffe0a1"))
	stripe = coat.darkened(0.47)
	jacket = Color.from_string(config.get("jacket",""),Color("#ab4926"))
	var accessory: String = hero.get("accessory","auto")
	backpack = accessory == "backpack" or (accessory == "auto" and look.get("backpack",true))
	shorts = look.get("shorts",false)
	shorts_color = Color.from_string(look.get("shortsColor",""),DENIM)
	running_top = look.get("shirt",false)
	fabric = Color.from_string(look.get("shirtColor",""), jacket)
	trainers = look.get("shoes",false)
	shoe = Color.from_string(look.get("shoeColor",""),SHOE)
	band = Color.from_string(look.get("bandColor",""),jacket)
	sock = Color.from_string(look.get("sockColor",""),cream)
	phase = 0.0
	jump = 0.0
	impact = 0.0
	airborne = false
	pace = 0.0
	scale = Vector3(hero.get("width",1.0),hero.get("height",1.0),1)
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = 0.84
	hips = _joint(self,"Spine",Vector3.UP*0.61)
	chest = _joint(hips,"Chest",Vector3(0,0,-0.29))
	head = _joint(chest,"Head",Vector3(0,0.344,-0.245))
	head.scale = Vector3.ONE * float(hero.get("headSize",1))
	pack = _joint(hips,"Pack",Vector3(0,0.19,0.025))
	_contact()
	shade.scale = Vector3(0.87,1.0,1.73)
	_trunk(accessory)
	_muzzle(look)
	for i in 4:
		_paw(i)
	if dragon:
		for side in [-1.0,1.0]:
			_wing(side)
	_tail()
	animate(0.0,0.0,true)


# A tapered strut between arbitrary points, for horns, whiskers and wing fingers.
func _strut(tint: Color, a: Vector3, b: Vector3, base: float, tip: float) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y)<0.95 else Vector3.BACK).normalized()
	var v := axis.cross(u)
	batch.set_color(tint)
	var last := u
	for i in range(1,8):
		var angle := i * TAU / 7
		var edge := u*cos(angle)+v*sin(angle)
		_triangle(a+last*base,b+last*tip,a+edge*base)
		_triangle(a+edge*base,b+last*tip,b+edge*tip)
		_triangle(b,b+edge*tip,b+last*tip)
		last = edge


func _trunk(accessory: String) -> void:
	var top := fabric if running_top else coat
	_begin()
	_piece(top,Vector3.ZERO,Vector3(0.473,0.49,1.0),10,0.97,0.46)
	_piece(cream,Vector3(0,-0.108,-0.106),Vector3(0.4,0.36,0.82),10,0.9,0.48)
	_piece(shorts_color if shorts else coat,Vector3(0,0,0.304),Vector3(0.49,0.49,0.49),10,0.92,0.45)
	for side in [-1.0,1.0]:
		for i in 3:
			_piece(cream if running_top else stripe,Vector3(side*(0.21-i*0.012),0.08,0.018+0.084*i),
				Vector3(0.047,0.18,0.046),6,1.19,0.23,side*0.33)
		if backpack:
			_piece(WEBBING,Vector3(0.207*side,0.084,-0.10),Vector3(0.059,0.3,0.052),6,1,0.1,side*0.25)
	_finish(hips)

	_begin()
	_piece(top,Vector3(0,0.078,-0.08),Vector3(0.472,0.55,0.485),10,0.88,0.45)
	_piece(cream,Vector3(0,0.012,-0.224),Vector3(0.363,0.47,0.27),8,1.13,0.41)
	_piece(band,Vector3(0,0.149,-0.13),Vector3(0.46,0.078,0.48),10,1,0.17)
	_piece(Color("#ebad45"),Vector3(0,0.092,-0.37),Vector3(0.088,0.088,0.037),6)
	if accessory == "scarf":
		_piece(band,Vector3(0,0.198,-0.122),Vector3(0.5,0.116,0.52),10,0.89,0.26)
		_piece(band.darkened(0.12),Vector3(-0.137,0.219,0.076),Vector3(0.16,0.147,0.137))
		_strut(band,Vector3(-0.14,0.227,0.076),Vector3(-0.157,0.226,0.515),0.062,0.027)
		_strut(band,Vector3(-0.14,0.227,0.076),Vector3(-0.026,0.246,0.38),0.052,0.03)
	_finish(chest)
	if backpack:
		_begin()
		_piece(CANVAS,Vector3(0,0.088,0),Vector3(0.371,0.236,0.39),8,0.88,0.28)
		_piece(SHOE,Vector3(0,0.032,0.165),Vector3(0.324,0.086,0.097))
		_piece(CANVAS.lightened(0.12),Vector3(0,0.117,0.164),Vector3(0.31,0.151,0.118))
		_piece(TRIM,Vector3(0,0.105,0.224),Vector3(0.082,0.048,0.019),4)
		for side in [-1.0,1.0]:
			_piece(WEBBING,Vector3(side*0.098,0.194,0),Vector3(0.029,0.029,0.274))
		_finish(pack)


func _muzzle(look: Dictionary) -> void:
	_begin()
	_piece(coat,Vector3.ZERO,Vector3(0.645,0.506,0.565),10,0.92,0.5)
	for side in [-1.0,1.0]:
		_piece(cream,Vector3(side*0.078,-0.097,-0.245),Vector3(0.20,0.16,0.134),8,0.9,0.44)
		_piece(stripe,Vector3(side*0.245,-0.019,-0.147),Vector3(0.131,0.033,0.136),6,0.95,0.15,side*0.26)
		_piece(stripe,Vector3(side*0.106,0.142,0.164),Vector3(0.064,0.19,0.186),6,0.93,0.36,-side*0.19)
		if dragon:
			_strut(cream,Vector3(side*0.169,0.148,0.068),Vector3(side*0.277,0.412,0.297),0.098,0.009)
		else:
			for j in [-1,1]:
				_strut(LINEN,Vector3(side*0.107,-0.086,-0.29),
					Vector3(side*0.392,-0.08+0.049*j,-0.31),0.006,0.002)
		var ear := _joint(head,"Ear",Vector3(side*0.194,0.142,0))
		ears.append(ear)
	_piece(stripe,Vector3(0,0.15,0.165),Vector3(0.07,0.228,0.201),6,0.8,0.44)
	if dragon:
		_piece(cream,Vector3(0,-0.139,-0.291),Vector3(0.33,0.115,0.33),8,1,0.29)
		_piece(coat,Vector3(0,-0.055,-0.32),Vector3(0.354,0.15,0.325),8,0.92,0.31)
		for side in [-1.0,1.0]:
			_piece(stripe,Vector3(side*0.087,-0.028,-0.48),Vector3(0.048,0.031,0.018))
	else:
		_piece(Color("#773d3d"),Vector3(0,-0.058,-0.317),Vector3(0.045,0.051,0.038),6,1.8,0.22)
	if look.has("capColor"):
		_piece(Color.from_string(look.capColor,NAVY),Vector3(0,0.111,0),Vector3(0.625,0.061,0.559),12,0.95)
	_finish(head)
	for ear in ears:
		_begin()
		_piece(stripe,Vector3(0,0.131,0),Vector3(0.236,0.314,0.158),6,0.08,0.12)
		_piece(coat,Vector3(0,0.094,0.007),Vector3(0.221,0.243,0.162),6,0.19,0.14)
		_piece(cream if dragon else Color("#f59283"),Vector3(0,0.113,-0.049),Vector3(0.153,0.19,0.087),6,0.07,0.12)
		_finish(ear)
	eyes = _joint(head,"Eyes",Vector3(0,0.023,-0.245))
	_begin()
	for side in [-1.0,1.0]:
		var x: float = side*0.14
		_piece(Color("#243136"),Vector3(x,0,0),Vector3(0.128,0.146,0.066),10,0.97,0.38)
		_piece(Color("#f9b541" if dragon else "#83c498"),Vector3(x,-0.002,-0.014),Vector3(0.105,0.12,0.061),10,0.96,0.35)
		_piece(Color("#182532"),Vector3(x,-0.001,-0.027),Vector3(0.057,0.114,0.043),8,0.99,0.34)
		_piece(Color.WHITE,Vector3(x-0.024,0.027,-0.047),Vector3.ONE*0.033)
	_finish(eyes)


func _wing(side: float) -> void:
	var wing := _joint(hips,"Wing",Vector3(side*0.187,0.131,-0.185))
	wings.append(wing)
	var wrist := Vector3(side*0.398,0.452,-0.076)
	var fingers := [Vector3(side*0.683,0.325,0.42),Vector3(side*0.522,0.101,0.47),
		Vector3(side*0.305,0.042,0.399),Vector3(side*0.025,0.029,0.31)]
	_begin()
	_strut(stripe,Vector3.ZERO,wrist,0.058,0.044)
	_strut(cream,wrist,wrist+Vector3(side*0.06,0.132,-0.033),0.041,0.006)
	var last := Vector3.ZERO
	for end: Vector3 in fingers:
		_strut(stripe,wrist,end,0.031,0.008)
		var fold := last.lerp(end,0.5).lerp(wrist,0.174)
		batch.set_color(coat.lightened(0.18))
		_triangle(wrist,last,fold)
		_triangle(wrist,fold,last)
		batch.set_color(coat)
		_triangle(wrist,fold,end)
		_triangle(wrist,end,fold)
		last = end
	_finish(wing)


func _tail() -> void:
	var parent := hips
	for i in 8:
		var bone := _joint(parent,"Tail",Vector3(0,0.027,0.432) if not i else Vector3.BACK*0.121)
		tail.append(bone)
		_begin()
		var radius := (0.117 if dragon else 0.076) - i*(0.012 if dragon else 0.003)
		var tint := cream if i==7 else (stripe if i%2 else coat)
		_strut(coat if dragon else tint,Vector3(0,0,-0.024),Vector3(0,0,0.14),radius,radius*0.95)
		if dragon:
			_strut(cream,Vector3(0,radius*0.61,0.05),Vector3(0,radius*2.18,0.126),radius*0.58,0.002)
		if i==7:
			_piece(cream,Vector3(0,0,0.122),Vector3(0.159,0.084,0.207) if dragon else Vector3.ONE*0.112,8,1,0.49)
		_finish(bone)
		parent = bone


func _paw(i: int) -> void:
	var side := -1.0 if i%2==0 else 1.0
	var rear := i>=2
	var upper := _joint(hips,"Hip" if rear else "Shoulder",Vector3(0.151*side,0,0.313 if rear else -0.312))
	var lower := _joint(upper,"Hock" if rear else "Foreleg",Vector3.DOWN*SEGMENT)
	var paw := _joint(lower,"Paw",Vector3.DOWN*SEGMENT)
	thighs.append(upper)
	calves.append(lower)
	shoes.append(paw)
	var tone := (shorts_color if shorts else coat) if rear else (fabric if running_top else coat)
	_begin()
	_piece(tone,Vector3(0,-0.108,0),Vector3(0.182,0.397,0.209),8,1.23 if rear else 1.1,0.37)
	_piece(coat,Vector3(0,-0.278,0),Vector3(0.127,0.196,0.145),8,1.12,0.34)
	_finish(upper)
	_begin()
	_piece(coat,Vector3(0,-0.125,0),Vector3(0.115,0.318,0.124),8,1.22,0.31)
	_piece(stripe,Vector3(0,-0.125,0),Vector3(0.135,0.044,0.15))
	_piece(sock,Vector3(0,-0.279,0),Vector3(0.123,0.171,0.131),8,0.86,0.23)
	if trainers:
		_piece(band,Vector3(0,-0.296,0),Vector3(0.14,0.047,0.141))
	_finish(lower)
	_begin()
	_piece(shoe if trainers else cream,Vector3(0,-0.012,-0.036),Vector3(0.151,0.118,0.219),8,0.89,0.36)
	if trainers:
		_piece(NAVY,Vector3(0,-0.058,-0.033),Vector3(0.153,0.026,0.222))
	elif dragon:
		for j in [-1,0,1]:
			_strut(cream,Vector3(j*0.045,-0.021,-0.097),Vector3(j*0.051,-0.046,-0.195),0.027,0.002)
	_finish(paw)


func animate(delta: float, speed: float, grounded: bool) -> void:
	time += delta
	if airborne and grounded:
		impact = jump * float(gait.get("landing",0))
	airborne = not grounded
	impact = move_toward(impact,0,delta*4.5)
	pace = lerpf(pace, maxf(speed,0), 1.0-exp(-14.0*delta))
	jump = move_toward(jump,0.0 if grounded else 1.0,delta*8.0)
	var moving := smoothstep(0.0,3.6,pace)
	var run := smoothstep(4.7,8.5,pace)
	var cadence := lerpf(gait.get("walkCadence",1),gait.get("runCadence",1),run)
	var beat := minf(3.1,pace/(1.8+1.24*run))*cadence
	phase = fposmod(phase+TAU*delta*beat*(1.0-jump),TAU)
	var walk := moving*(1.0-jump)
	var rest := (1.0-moving)*(1.0-jump)*float(gait.get("idle",1))
	var breath := sin(2.7*time)*rest
	var bounce := (0.016+0.019*run)*cos(2*phase)*walk*float(gait.get("bounce",1))
	var lean := float(gait.get("lean",1))
	hips.position.y = 0.608+0.009*breath+bounce-0.103*impact-0.036*walk*lean
	hips.rotation.x = (-0.042+0.154*run*cos(phase))*walk*lean+0.159*jump-0.125*impact
	head.rotation = Vector3(-0.32*hips.rotation.x+0.027*breath+0.082*jump,
		0.184*sin(time*1.27)*rest+0.038*sin(phase)*walk,0.032*walk*cos(phase))
	pack.rotation.x = 0.059*walk*sin(phase*2.0-0.3)
	eyes.scale.y = 1.0-0.93*smoothstep(0.993,1.0,sin(1.88*time+0.43*sin(time*1.4)))
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var flick := smoothstep(0.956,1.0,sin(3.45*time+1.53*side))*rest
		ears[i].rotation = Vector3(0.12+0.35*moving+0.41*jump+0.145*flick,0,
			-side*((0.75 if dragon else 0.235)+0.23*flick))
		if dragon:
			wings[i].rotation.z = side*(0.32+0.042*breath+0.132*walk*sin(phase)-0.95*jump)
	var sway := float(gait.get("tailSwing",1))
	for i in tail.size():
		var wave := sin(time*2.25-0.49*i)*rest+0.54*sin(phase-0.31*i)*walk
		if i==0:
			tail[i].rotation = Vector3(0.08 if dragon else -0.24+0.12*moving,0.72+0.14*wave*sway,0)
		else:
			var curl := (0.02 if dragon else (-0.19 if i<6 else 0.24))*(1.0-moving)
			tail[i].rotation = Vector3(curl-0.046*wave*sway,-0.025+0.08*wave*sway,0)
	for i in 4:
		_step(i,walk,run)
	shade.visible = grounded


# Diagonal pairs at a trot become staggered front and rear pairs at a gallop.
func _step(i: int, walk: float, run: float) -> void:
	var rear := i>=2
	var trot := 0.5 if i==1 or i==2 else 0.0
	var gallop := (0.5 if rear else 0.0) + (0.147 if i%2 else 0.0)
	if i==3:
		gallop -= 1.0
	var t := fposmod(phase/TAU + lerpf(trot,gallop,run),1.0)
	var stance := 0.48-0.15*run
	var swing := maxf(0,(t-stance)/(1.0-stance))
	var reach := minf(t/stance,1)*2-1-2*smoothstep(0,1,swing)
	var stride := float(gait.get("stride",1))
	if not rear:
		stride *= float(gait.get("armSwing",1))
	var tuck := jump*float(gait.get("jumpTuck",1))
	var z := reach*walk*stride*(0.339+0.073*run)+(0.24 if rear else -0.115)*jump
	var lift := walk*sin(PI*swing)*(0.135+0.08*run)+(0.18 if rear else 0.262)*tuck
	_plant(i,z,lift)


# Solve both links from the target paw, keeping the sole level during stance.
func _plant(i: int, z: float, lift: float) -> void:
	var drop := maxf(0.081,(hips.transform*thighs[i].position).y-PAW-lift)
	var angle := atan2(-z,drop)
	var bend := acos(clampf(Vector2(z,drop).length()/(2*SEGMENT),0.0,1.0))
	if i<2:
		bend = -bend
	thighs[i].rotation.x = angle+bend-hips.rotation.x
	calves[i].rotation.x = -2*bend
	shoes[i].rotation.x = bend-angle


func touch_sign(weight: float) -> void:
	rotation.y = lerp_angle(rotation.y,0.0,weight)
	head.rotation.x = lerpf(head.rotation.x,0.34,weight)
	_plant(1,-0.54*weight,0.54*weight)
