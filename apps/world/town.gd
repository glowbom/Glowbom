extends "res://marin.gd"

const Bridge = preload("res://bridge.gd")
const SHORE := 1.6

var gate: CollisionShape3D

func build(config: Dictionary) -> void:
	_begin(config)
	_terrain()
	_fort()
	_hands()
	_waterfront()
	_flush()
	_pier()
	_approach()
	_flush()
	_marin()
	# The flat apron lets players look around after the last marker.
	_box(Vector3(-87,41.66,-198), Vector3(10,0.62,7), EARTH)
	_wall(Vector3(-87,41.66,-198), Vector3(10,0.62,7))
	_edge(Vector3(-92,42,-194.6),Vector3(-82,42,-194.6))
	_edge(Vector3(-82,42,-194.6),Vector3(-82,42,-201.5))
	_edge(Vector3(-92,42,-194.6),Vector3(-92,42,-201.5))
	for i in 71:
		var p := Vector3(_rng.randf_range(-92,-82),41.85,-194.55)
		if i%2:
			p = Vector3(-82,41.85,_rng.randf_range(-201,-194.5))
		flora.plant("grass",p,_rng.randf_range(0.27,0.72))
		if i%3==0:
			flora.plant("bush",p-UP*0.19,_rng.randf_range(0.46,0.96))
	_finish()
	flora.finish()
	var span := Bridge.new()
	add_child(span)
	span.build(config)

func _fort() -> void:
	# Brick casemates, narrow gun ports, arched door and parapet under the arch.
	var brick := Color(_paint[0],0.22)
	var stone := Color("#cdb795")
	_box(Vector3(-1.5,5.18,222),Vector3(24,7.3,30),brick)
	_wall(Vector3(-1.5,5,222),Vector3(24,8,30))
	for pair in [[10.51,222,PI/2,15],[-1.5,237,0,12],[-1.5,207,PI,12]]:
		_at(pair[0],pair[1],pair[2])
		var width: float = pair[3]*2
		for j in 3:
			var y := 2.94+2.16*j
			for k in range(-pair[3]+1,pair[3],2):
				if k==0 and j==0:
					continue
				_box(Vector3(k,y,0.022),Vector3(0.49,1.03,0.1),Color("#372424"))
				_box(Vector3(k,y-0.5,0.09),Vector3(0.61,0.09,0.19),stone)
				_box(Vector3(k,y+0.48,0.055),Vector3(0.56,0.12,0.15),brick.lightened(0.15))
		_box(Vector3(0,8.39,0.11),Vector3(width,0.24,0.26),stone)
		_box(Vector3(0,9.04,-0.18),Vector3(width,0.53,0.52),brick)
		_box(Vector3(0,9.36,-0.18),Vector3(width+0.19,0.14,0.72),stone)
		for side: int in [-1,1]:
			_box(Vector3(side*(width/2-0.42),5.2,0.06),Vector3(0.84,7.5,0.38),brick.darkened(0.1))
	_at(10.51,222,PI/2)
	_box(Vector3(0,2.84,0.03),Vector3(2.71,2.47,0.14),IRON)
	for i in 16:
		var t := PI*i/15.0
		var axis := Vector3(cos(t),sin(t),0)
		_beam(UP*4.02,UP*4.02+axis*1.3,0.32,IRON)
		_box(UP*4.02 + axis*1.5,Vector3(0.44,0.31,0.46),stone,Basis(Z,t))
	_sign("FORT POINT",Vector3(0,5.97,0.28),0.0044,WHITE)
	_at(0,0)
	_box(Vector3(4.25,0.18,226),Vector3(42.5,2.84,42),PAVING)
	_wall(Vector3(4.25,0.18,226),Vector3(42.5,2.84,42))
	_edge(Vector3(11,SHORE,208),Vector3(25.5,SHORE,208))
	_edge(Vector3(25.5,SHORE,208),Vector3(25.5,SHORE,247))
	_edge(Vector3(10.4,SHORE,236),Vector3(10.4,SHORE,247))
	_edge(Vector3(1,SHORE,247),Vector3(10.4,SHORE,247))
	for j in 220:
		var at := Vector3(_rng.randf_range(25.4,28.2),0,_rng.randf_range(204,247))
		at.y = (28.4-at.x)*0.30
		flora.plant("rock",at,_rng.randf_range(0.55,1.58))
	_chain(Vector3(25.15,SHORE,208),Vector3(25.15,SHORE,246),12)

func _hands() -> void:
	# The two painted palms mark the turnaround on the Fort Point fence.
	var p := Vector3(17.95,SHORE,207.96)
	for i in range(-7,8,2):
		_box(p+X*i+UP,Vector3(0.09,2.1,0.09),METAL)
	for i in range(3):
		_box(p+UP*(0.22+i*0.83),Vector3(14,0.048,0.06),METAL)
	for i in range(94):
		var x := -7.0+0.15*i
		_beam(p+X*x+UP*0.17,p+X*x+UP*1.88,0.013,METAL)
	_box(p+UP*1.27+Z*0.08,Vector3(1.99,0.96,0.105),Color("#304c59"))
	_box(p+UP*1.27+Z*0.14,Vector3(1.92,0.89,0.033),Color("#f7edd7"))
	_sign("HOPPER’S HANDS",p+UP*1.52+Z*0.175,0.00245,Color("#202e47"))
	for side: int in [-1,1]:
		var palm := p+Vector3(side*0.41,1.088,0.168)
		var ink := Color("#263d55")
		_box(palm,Vector3(0.218,0.184,0.016),ink)
		for j in 4:
			var root := palm + Vector3((j-1.5)*0.056,0.064,0)
			_beam(root,root+Vector3((j-1.5)*0.022,0.16-absf(j-1.5)*0.02,0),0.042,ink)
		_beam(palm,palm+Vector3(-side*0.186,0.094,0),0.056,ink)

func _chain(a: Vector3,b: Vector3,count: int) -> void:
	# Rows of alternating iron links drape between the seawall posts.
	var link := TorusMesh.new()
	link.inner_radius = 0.027
	link.outer_radius = 0.053
	link.rings = 10
	link.ring_segments = 5
	var rust := StandardMaterial3D.new()
	rust.albedo_color = Color("#724535")
	rust.metallic = 0.28
	rust.roughness = 0.76
	link.material = rust
	var links := MultiMesh.new()
	links.mesh = link
	links.transform_format = MultiMesh.TRANSFORM_3D
	var per_span := ceili(a.distance_to(b)/count/0.106)
	links.instance_count = count*per_span
	var across := a.direction_to(b).cross(UP)
	for j in count+1:
		var p := a.lerp(b,float(j)/count)
		_box(p+UP*0.42,Vector3(0.17,0.84,0.17),IRON)
		_box(p+UP*0.82,Vector3(0.2,0.09,0.2),WOOD)
		_box(p+UP*0.095,Vector3(0.25,0.19,0.25),IRON)
		if j==count:
			break
		var q := a.lerp(b,float(j+1)/count)
		var prev := p+UP*0.74
		for k in per_span:
			var t := float(k+1)/per_span
			var next := p.lerp(q,t)+UP*(0.74-1.07*t*(1.0-t))
			var axis := prev.direction_to(next)
			var normal := across.rotated(axis,PI*0.25 if k%2 else -PI*0.25)
			var basis := Basis(axis*1.64,normal,axis.cross(normal))
			links.set_instance_transform(j*per_span+k,Transform3D(basis,(prev+next)*0.5))
			prev = next
	var chain := MultiMeshInstance3D.new()
	chain.multimesh = links
	chain.visibility_range_end = a.distance_to(b)*0.5 + 55
	add_child(chain)

func _waterfront() -> void:
	_box(Vector3(78,0.18,255),Vector3(154,2.84,16),ROAD)
	_wall(Vector3(78,0.18,255),Vector3(154,2.84,16))
	_edge(Vector3(25.5,SHORE,247),Vector3(105,SHORE,247))
	_edge(Vector3(109,SHORE,247),Vector3(155,SHORE,247))
	_edge(Vector3(155,SHORE,247),Vector3(155,SHORE,253.5))
	_edge(Vector3(155,SHORE,258.5),Vector3(155,SHORE,263))
	_edge(Vector3(155,SHORE,253.5),Vector3(155,SHORE,258.5))
	gate = _edges.get_child(-1)
	_edge(Vector3(1,SHORE,247),Vector3(1,SHORE,263))
	for x in [[1,94.45],[97.55,155]]:
		_edge(Vector3(x[0],SHORE,263),Vector3(x[1],SHORE,263))
	_chain(Vector3(25.5,SHORE,247.49),Vector3(99,SHORE,247.49),25)
	for j in 690:
		var at := Vector3(_rng.randf_range(25.5,155),0,_rng.randf_range(243.7,247))
		at.y = (at.z-244)*0.42
		flora.plant("rock",at,_rng.randf_range(0.53,1.58))
	for p in [Vector3(31,0,236),Vector3(58,0,238),Vector3(69,0,227),Vector3(94,0,240)]:
		flora.plant("rock",p,_rng.randf_range(2.5,4.5))
	for i in 37:
		_tile(Vector3(26.5+i*2,1.609,247.62),X*0.98,-Z*0.61,PAVING.darkened(_rng.randf()*0.12))
	for z in [258.78,259.02]:
		_tile(Vector3(87,1.614,z),X*68,-Z*0.043,STRIPE)
	for i in range(9):
		_tile(Vector3(96,1.619,255.5+0.83*i),X*1.62,-Z*0.187,WHITE)
	for i in 20:
		_beam(Vector3(31+i*2.7,1.618,250.95),Vector3(33+i*2.7,1.618,255.7),0.082,WHITE,0.017)
		_box(Vector3(32.6+i*2.7,1.666,251.23),Vector3(2.07,0.132,0.24),PAVING)
	_cottage(Vector3(32,1.62,267),0,5.0)
	# On the approach from the hut the water is on the right. The pale
	# concrete wall gives way to the heavy chains just beyond the pier.
	_cottage(Vector3(118,1.62,260),PI/2,5.9)
	_cottage(Vector3(132,1.62,261),PI/2,5.8)
	_box(Vector3(132,1.87,247.22),Vector3(46,0.54,0.44),PAVING)
	_box(Vector3(132,2.17,247.22),Vector3(46,0.085,0.5),Color("#e0d5bd"))
	for x in range(110,156,3):
		_tile(Vector3(x+1.5,1.612,250.05),X*1.495,-Z*2.59,PAVING.darkened(_rng.randf()*0.1))
	for x in [114,121,129,136]:
		_bench(Vector3(x,1.61,255.3),PI)
		_wall(Vector3(x,2.05,255.3),Vector3(2.0,0.91,0.57))
	_chain(Vector3(99,SHORE,247.49),Vector3(105,SHORE,247.49),2)
	for x in range(110,155,6):
		_box(Vector3(x,1.87,247.442),Vector3(0.023,0.54,0.012),Color("#9c917e"))
	# A timber apron joins the pier to the bayside promenade.
	for x in range(99,110):
		_tile(Vector3(x+0.5,1.61,250),X*0.497,-Z*2.48,PAVING)
	_board(Vector3(93.4,1.59,262.6),PI,"Bridge trail")
	for i in 4:
		_bench(Vector3(89+i*2.9,1.61,248.57),PI)
		_wall(Vector3(89+i*2.9,2.1,248.57),Vector3(2.0,1,0.56))
	for x in [29,61,88,121]:
		flora.plant("tree", Vector3(x,1.35,265),8.0)
	for i in 170:
		var x := _rng.randf_range(20,141)
		if absf(x-96)>3:
			flora.plant("white" if i%3==0 else "yellow",Vector3(x,1.4,_rng.randf_range(262.6,265)),_rng.randf_range(0.6,1.15))

func _cottage(p: Vector3, angle: float, width: float) -> void:
	_at(p.x,p.z,angle)
	var center := UP*p.y
	_box(center+UP*1.67,Vector3(width,3.34,6.5),_paint[1])
	_wall(center+UP*1.67,Vector3(width,3.34,6.5))
	for side: int in [-1,1]:
		var end := center+UP*3.34+X*side*width/2
		_face(end+Z*side*3.25,end-Z*side*3.25,end+UP*1.37,end+UP*1.37,_paint[1])
		_box(center+Vector3(0,4.02,side*1.64),Vector3(width+0.7,0.19,3.94),_paint[2],Basis(X,side*0.39))
		_box(center+Vector3(0,3.2,side*3.24),Vector3(width+0.44,0.16,0.22),METAL)
		for j in 3:
			var window := center+Vector3((j-1)*width*0.32,1.92,side*3.27)
			_box(window,Vector3(1.13,1.65,0.11),METAL)
			_box(window,Vector3(0.98,1.48,0.13),Color(GLASS,0.65))
			for y in [-0.33,0.33]:
				_box(window+UP*y,Vector3(1.03,0.046,0.15),WHITE)
			_box(window,Vector3(0.044,1.57,0.15),WHITE)
	_at(0,0)

func _pier() -> void:
	for i in 84:
		_box(Vector3(107,1.48,247-i*0.45),Vector3(4,0.21,0.443),WOOD.lightened(_rng.randf()*0.17))
	_wall(Vector3(107,1.48,228.4),Vector3(4,0.21,37.5))
	for x in [105.1,108.9]:
		for i in 15:
			_tube(Vector3(x,-1,247-i*2.65),0.18,0.18,3.4,IRON)
		_beam(Vector3(x,2.3,247),Vector3(x,2.3,209.9),0.11,WHITE)
		_edge(Vector3(x,1.6,247),Vector3(x,1.6,209.9))
	_edge(Vector3(105,1.6,209.85),Vector3(109,1.6,209.85))

func _approach() -> void:
	for side: int in [-1,1]:
		_box(Vector3(0,21.45,side*347),Vector3(11.2,0.97,94),ROAD)
		for x in [-3.8,-1.9,1.9,3.8]:
			for j in 18:
				_tile(Vector3(x,21.96,side*(302+5*j)),X*0.06,-Z*1.2,WHITE)
		_box(Vector3(0,22.22,side*347),Vector3(0.35,0.59,94),PAVING)
		for x in [-5.54,5.54]:
			_box(Vector3(x,22.32,side*347),Vector3(0.12,0.78,94),RED)
	for p in [Vector3(90,14.3,301), Vector3(68,15,294),Vector3(46,15.4,293),Vector3(27,16,288)]:
		_box(p+UP*3.7,Vector3(0.18,7.4,0.18),WOOD)
		_box(p+UP*7.1,Vector3(0.14,0.11,2.41),WOOD)
	for i in 20:
		var x := _rng.randf_range(30,90)
		flora.plant("tree",Vector3(x,13.5, _rng.randf_range(299,304)),_rng.randf_range(5,11))
	_board(Vector3(11.9,20.7,310.3),PI,"Golden Gate Bridge")
	# Flag plaza above the south approach
	_box(Vector3(22,17.2,298),Vector3(8.5,3.3,10),_paint[3])
	_tube(Vector3(22,18.6,298),0.088,0.06,11,WHITE)
	for j in 13:
		_box(Vector3(23.5,29.38-0.12*j,298),Vector3(3,0.122,0.018),WHITE if j%2 else RED)
	_box(Vector3(22.66,29.01,298),Vector3(1.35,0.84,0.034),Color("#283a61"))
	for i in 9:
		for j in 5:
			_box(Vector3(22.1+0.14*i,28.72+0.14*j,298),Vector3(0.047,0.048,0.039),WHITE)
