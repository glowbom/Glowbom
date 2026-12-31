extends "res://drama_landscape.gd"
## The portable setup also runs in older players. The detailed scenery is
## surveyed against these exact stations. Editing the path switches back to
## the ordinary map renderer so the scenery cannot obstruct a new route.
const Park = preload("res://drama_park.gd")
const Sights = preload("res://drama_overlooks.gd")
const Cafe = preload("res://drama_cafe.gd")

static func matches(layout: Dictionary) -> bool:
	if layout.path.size() != 96 or not is_equal_approx(layout.width,4.4):
		return false
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://drama.json")).config.map
	return original.path == layout.path and original.zones == layout.zones

func _prop(item: Dictionary) -> void:
	# Replace only the proxy models for the surveyed landmarks. The city,
	# buildings, props and playable ground still come from the setup.
	var p := _frame.origin
	var tag: String = item.get("label","")
	if tag == "ΚΑΦΕ":
		var cafe := Cafe.new()
		add_child(cafe)
		cafe.build(self,get_parent().motion)
		return
	if tag == "ΚΤΕΛ ΔΡΑΜΑΣ":
		Park.station(self)
		return
	# Identify the two waterfront placeholders by position so older saved
	# copies also show just the signs on the detailed buildings.
	if item.type == "shop" and (p.distance_to(_beside(16.05,-8.2)) < 0.1 or
			p.distance_to(_beside(18.37,-7.9)) < 0.1):
		return
	if item.type == "apartment" and item.at > 10.8 and item.at < 13:
		return
	if item.type == "apartment" and item.at > 38 and item.at < 39:
		return
	if item.type == "bench" and item.at > 19 and item.at < 20:
		return
	if item.type in ["arch","block"] and item.at > 27 and item.at < 29:
		return
	if item.type == "flag" and p.y > 160:
		_frame.basis = Basis(UP,0.26).scaled(Vector3.ONE*1.65)
		_flag(BLUE,true)
		return
	if p.y > 43:
		match item.type:
			"arch":
				_frame.basis = _frame.basis.orthonormalized()
				Sights.fountain(self)
				return
			"church":
				_frame.basis = _frame.basis.orthonormalized()
				Sights.shrine(self)
				return
			"umbrella":
				_frame.basis = _frame.basis.orthonormalized()
				_tube(-UP*2,2.46,2.13,2.03,Color("#ab9e81"),10)
				Sights.shelter(self)
				return
			"bench","rail","hill","block": return
			"pine":
				_pine_tree(p,_frame.basis.get_scale().x*6.6)
				return
			"lamp":
				_frame.basis = _frame.basis.orthonormalized()
				_tube(-UP*0.58,0.098,0.046,6.7,Color("#eceadc"),7)
				_beam(UP*6.1, UP*6.45+Z*1.21,0.074,WHITE)
				_box(Vector3(0,6.44,1.32),Vector3(0.23,0.11,0.62),METAL)
				return
	super._prop(item)

func _open_water(config: Dictionary) -> void:
	Park.pool(self,config)

func _finish() -> void:
	_flush()
	Park.build(self)
	_flush()
	_landscape()
	_flush()
	_lookouts()
	super._finish()

func _lookouts() -> void:
	# Roadside furniture stays on the outside of the switchbacks on descent.
	for span in [[63.5,64.1,1],[70.23,72.13,-1],[75.51,76.42,1],
			[77.02,77.52,-1],[79.18,82.77,-1],[82.99,84.44,-1],
			[85.38,89.62,1],[90.35,91.51,1],[92.06,93.64,1]]:
		var n := ceili((_at_station(span[1])-_at_station(span[0]))/2.75)
		var last := Vector3.ZERO
		for j in n+1:
			var p := _beside(lerpf(span[0],span[1],float(j)/n),span[2]*2.71)
			_box(p+UP*0.34,Vector3(0.095,1.06,0.099),SLATE)
			if j>0:
				_beam(last+UP*0.71,p+UP*0.71,0.128,Color("#acb8b9"),0.27)
				_beam(last+UP*0.72,p+UP*0.72,0.16,Color("#818d8d"),0.047)
			last = p
	for i in 70:
		var p := _beside(lerpf(60.1,79.12,i/69.0),3.0 if i%2 else -3.0)
		_box(p+UP*0.22,Vector3(0.15,0.8,0.15),Color("#e6c568"))
		_box(p+UP*0.53,Vector3(0.155,0.048,0.16),WHITE)
	_frame = _local(77.33,-3.27)
	Sights.flowers(self)
	_frame = _local(77.39,-3.73)
	Sights.flowers(self)
	# A leaning tree overhangs the plain beside the second shelter.
	var foot := _beside(76.25,6.75)
	_pine_tree(foot,9.2,Vector3(-2.33,0,1.5))
	_frame = _local(94.25,-7.13)
	for i in 9:
		_frame.origin = _beside(94.25,-7.13)+_radial(i*TAU/9)*2.5
		_frame.basis = Basis(UP,i*2.3).scaled(Vector3.ONE*_rng.randf_range(1.3,2.55))
		_mound(false,Color("#aca8a1"))
	_frame = _local(94.25,-7.13)
	_frame.origin.y += 3.58
	Sights.cross_monument(self)
	_frame = Transform3D.IDENTITY
	# Overhead lines above the last long view of town.
	var prev := Vector3.ZERO
	for i in 5:
		var p := _beside(88.64+i*0.55,3.68)
		_beam(p-UP*1.2,p+UP*7.6,0.22,WOOD)
		_beam(p+UP*7-X*0.95,p+UP*7+X*0.95,0.12,WOOD)
		if i > 0:
			for j in 3:
				var a := prev+UP*7+X*(j-1)*0.86
				var b := p+UP*7+X*(j-1)*0.86
				var m := (a+b)*0.5-UP*0.47
				_beam(a,m,0.028,METAL)
				_beam(m,b,0.028,METAL)
		prev=p

func _process(_delta: float) -> void:
	var world := get_parent()
	var progress: float = 1.0 if world.career.reverse else world.distance_along/_length
	var phase := smoothstep(0,0.61,progress)
	if absf(phase-_phase)<0.003:
		return
	_phase = phase
	var env: Environment = world.camera.environment
	var sky: ShaderMaterial = env.sky.sky_material
	var haze := Color("#ead4c4").lerp(Color("#c0cddc"),phase)
	sky.set_shader_parameter("blue",Color("#667fa7").lerp(_start_sky,phase))
	sky.set_shader_parameter("horizon",haze)
	sky.set_shader_parameter("cloud_top",Color("#ffe1b9").lerp(Color("#fffdf7"),phase))
	sky.set_shader_parameter("cloud_base",Color("#a49ea9").lerp(Color("#bcc6d6"),phase))
	env.fog_light_color = haze
	env.fog_density = 0.00071
	env.ambient_light_energy = 0.55 + phase*0.12
	_surface.set_shader_parameter("lamplight",0.55*(1.0-smoothstep(0,0.28,phase)))
	world.sun.light_energy = 0.37 + phase*0.24
	world.sun.light_color = Color("#ffbc78").lerp(Color("#ffe1bb"),phase)
	var sun_dir := Vector3(0.926,0.17+phase*0.43,0.41).normalized()
	sky.set_shader_parameter("sun_direction",sun_dir)
	world.sun.look_at_from_position(Vector3.ZERO,-sun_dir)

# Nearby views can be visited from either direction. They share a fixed
# reference frame so a player can compare the same panorama on the way down.
# Each entry gives a station, reach in metres, caption and vertical FOV.
const VIEWS := [
	[0.4,16,"KTEL Drama",51],
	[8.0,23,"The Hotel",45],
	[13.18,12,"Taverna",57],
	[15.15,22,"Agia Varvara",51],
	[15.78,15,"Waterfowl",52],
	[18.07,20,"Film Festival",59],
	[24.78,16,"Coffee",51],
	[38.1,17,"Courthouse",63],
	[45.69,28,"General Hospital",46],
	[64.32,31,"1 · First bend",49],
	[69.87,26,"2 · Pine opening",35],
	[76.6,25,"3 · Wooden shelter",33],
	[80.13,32,"4 · City rail",31],
	[84.56,26,"5 · Hillside shrine",46],
	[89.55,28,"6 · Power lines",36],
	[91.89,25,"Snow ridges",35],
	[93.57,17,"Flag and cross",64],
	[94.88,17,"7 · Drama panorama",32],
]

func _nearest_view(d: float) -> int:
	var best := -1
	var gap := INF
	for i in VIEWS.size():
		var delta := absf(d-_at_station(VIEWS[i][0]))
		if delta<gap and delta<VIEWS[i][1]:
			best=i
			gap=delta
	return best

func view_name(d: float) -> String:
	var i := _nearest_view(d)
	return "" if i<0 else VIEWS[i][2]

func frame_view(camera: Camera3D,d: float) -> bool:
	var i := _nearest_view(d)
	if i<0:
		return false
	var k: float = VIEWS[i][0]
	var pos := _beside(k,0)+UP*1.85
	var city := Vector3(34,45,-105)
	var target := city
	match i:
		0:
			pos=_beside(0.91,6.9)+UP*2.12
			target=_beside(0.35,-7.4)+UP*3.34
		1:
			target=Vector3(-165,6,-132)
		2:
			pos=_beside(13.68,1.3)+UP*1.81
			target=_beside(13.42,-7.2)+UP*1.94
		3:
			pos=_beside(15.15,0.97)+UP*1.45
			target=_beside(15.25,4.83)-UP*0.05
		4:
			pos=_beside(15.71,1.04)+UP*2.01
			target=_beside(15.74,7.32)-UP*0.47
		5:
			pos=_beside(17.49,2.36)+UP*2.47
			target=_beside(18.24,-4.55)+UP*3.57
		6:
			pos=_beside(24.86,1.05)+UP*1.56
			target=_beside(24.78,-6.4)+UP*1.89
		7:
			pos=_beside(38.52,3.36)+UP*2.29
			target=_beside(38.1,-11.3)+UP*3.72
		8:
			pos=_beside(45.38,-1.6)+UP*2.15
			target=_beside(45.69,31)+UP*7.1
		9: pos=_beside(63.98,7.69)+UP*3.46
		10: pos=_beside(69.87,-10.0)+UP*4.41
		11: pos=_beside(76.38,9.4)+UP*2.19
		12: pos=_beside(80.13,-4.7)+UP*2.84
		13:
			pos=_beside(84.51,-3.52)+UP*2.17
			target=_beside(84.51,-8.85)+UP*1.59
		14: pos=_beside(89.55,4.37)+UP*2.9
		15:
			pos=_beside(91.89,8.84)+UP*3.44
			target=Vector3(28,263,-1444)
		16:
			pos=_beside(94.84,4.31)+UP*1.74
			target=_beside(93.62,-6.14)+UP*7.46
		17: pos=_beside(94.8,11.42)+UP*3.21
	camera.fov=VIEWS[i][3]
	camera.look_at_from_position(pos,target)
	return true
