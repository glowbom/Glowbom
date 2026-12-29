extends "res://scenery.gd"
## The Embarcadero. The bay is on the left all the way from the wharf.
const FERRY := Vector3(1200,1.6,516)
const BAY := Vector3(1228,1.6,700)
const VIEW_ANGLE := -1.09
const POINTS := [
	Vector3(1030,1.6,250), Vector3(1052,1.6,250), Vector3(1068,1.6,252),
	Vector3(1086,1.6,258), Vector3(1102,1.6,268), Vector3(1115,1.6,281),
	Vector3(1125,1.6,297), Vector3(1134,1.6,315), Vector3(1149,1.6,345),
	Vector3(1164,1.6,375), Vector3(1179,1.6,405), Vector3(1190,1.6,427),
	Vector3(1197,1.6,445), Vector3(1200,1.6,463), Vector3(1200,1.6,489),
	FERRY, Vector3(1200,1.6,541), Vector3(1200,1.6,563),
	Vector3(1202,1.6,578), Vector3(1207,1.6,590), Vector3(1216,1.6,603),
	Vector3(1223,1.6,616), Vector3(1227,1.6,628), Vector3(1228,1.6,641),
	Vector3(1228,1.6,660), Vector3(1228,1.6,683), BAY
]

const Backdrop = preload("res://backdrop.gd")
const PAVEMENT := Color("#c6bfb0")
const PAVERS := Color("#ac9f92")
const ASPHALT := Color("#767675")
const STEEL_RAIL := Color("#818585")
const TEAL := Color("#224750")
const CYCLE := Color("#6ca98a")
const CEMENT := Color("#aea99d")
const MINT := Color("#c4d4cb")
const BLACK := Color("#222a30")
const BRICK := Color("#a65e43",0.19)
const ROOF := Color("#955342")
const GREEN := Color("#7c8d45")
const MOSS := Color("#445730")
const LIGHT := Color("#fff1c2",0.65)
const SIDES := [-1.0,1.0]
const DEPTH := 2.5
var corners: Array[Vector3] = []
var plants := preload("res://flora.gd").new()

func build(config: Dictionary) -> void:
	_begin(config)
	add_child(plants)
	_trusses()
	_promenade()
	_finish()
	_city_blocks()
	_south_pier()
	_avenue_details()
	_rincon()
	_piers()
	_ferry_building()
	plants.finish()

func _batch(distance: float) -> void:
	_flush()
	var part := get_child(-1) as MeshInstance3D
	part.visibility_range_end = distance
	part.visibility_range_end_margin = 10.0

# A positive offset always faces the water. Shared corners keep the bands
# of concrete, tracks and protective edges together through the curves.
func _offset(i: int, width: float, y := 0.0) -> Vector3:
	return POINTS[i]+corners[i]*width+UP*y

func _band(i: int, left: float, right: float, y: float, tint: Color, shift := 0.0) -> void:
	_face(_offset(i,left,y),_offset(i+1,left+shift,y),_offset(i+1,right+shift,y),_offset(i,right,y),tint)

func _sea(i: int) -> float:
	if i<4:
		return 10.0
	return 8.0 if i<19 else 3.84

func _avenue(i: int) -> float:
	return 3.0+1.43*smoothstep(0,3,i)+17.0*smoothstep(17,23,i)

func _promenade() -> void:
	for i in POINTS.size():
		var p: Vector3 = POINTS[i]
		var a := UP.cross(p-POINTS[maxi(0,i-1)]).normalized()
		var b := UP.cross(POINTS[mini(i+1,POINTS.size()-1)]-p).normalized()
		var n := (a+b).normalized()
		corners.append(n/maxf(n.dot(a),n.dot(b)))
	for i in POINTS.size()-1:
		var a := _offset(i,-DEPTH)
		var b := _offset(i+1,-DEPTH)
		var c := _offset(i+1,DEPTH)
		var d := _offset(i,DEPTH)
		_slab(a,b,c,d)
		_edge(a,b)
		_edge(c,d)
		_surface_strip(i)
	# Short walkable margin for stopping, then the rest of the waterfront.
	for s: float in SIDES:
		_edge(BAY+X*DEPTH*s,BAY+Z+X*DEPTH*s)
	_slab(BAY-X*DEPTH,BAY+Z-X*DEPTH,BAY+Z+X*DEPTH,BAY+X*DEPTH)
	_edge(BAY+Z-X*DEPTH,BAY+Z+X*DEPTH)
	_box(Vector3(1188,0.25,753),Vector3(87.66,2.7,106),PAVERS)
	_box(Vector3(1175,1.5,745),Vector3(26,0.26,90),GREEN)
	_box(Vector3(1067,0.24,336),Vector3(74,2.31,108),CEMENT)
	_box(Vector3(1111,0.23,543),Vector3(54,2.31,302),CEMENT)
	_box(Vector3(1155,0.23,616),Vector3(62,2.31,175),CEMENT)
	_box(Vector3(1183,0.23,658),Vector3(29,2.31,108),CEMENT)

func _surface_strip(i: int) -> void:
	var sea := _sea(i)
	var next := _sea(i+1)
	var road := _avenue(i)
	var far := _avenue(i+1)
	var taper := road-far
	var a := _offset(i,sea)
	var b := _offset(i+1,next)
	var c := _offset(i,-road)
	var d := _offset(i+1,-far)
	_face(c,d,b,a,PAVEMENT if i<2 else PAVERS)
	_face(a,b,b-UP*2.8,a-UP*2.8,CEMENT)
	_face(c,c-UP*0.21,d-UP*0.21,d,PAVEMENT)
	_band(i,-road-15,-road,-0.07,ASPHALT,taper)
	_band(i,-road-24,-road-15,-0.02,PAVEMENT,taper)
	_band(i,-road-0.24,-road,0.012,WHITE,taper)
	_band(i,-road-2.12,-road-0.22,-0.056,CYCLE,taper)
	_band(i,-road-2.21,-road-2.07,-0.036,WHITE,taper)
	_band(i,-road-9.17,-road-9.04,-0.044,STRIPE,taper)
	for offset: float in [2.5,6.5]:
		for s: float in SIDES:
			var t := -road-offset-0.71*s
			_band(i,t-0.083,t+0.083,-0.028,BLACK,taper)
			_band(i,t-0.042,t+0.042,-0.021,CEMENT,taper)
	# Fill in the land behind the avenue, leaving the buildings a flat base.
	var l := _offset(i,-road-24,-0.17)
	var r := _offset(i+1,-far-24,-0.17)
	_face(Vector3(1030,1.43,l.z),Vector3(1030,1.43,r.z),r,l,CEMENT)
	if i==0:
		_tile(Vector3(1041,1.43,292),X*11,-Z*14,CEMENT)
	if i>0:
		_band(i,1.34,2.29,0.012,WHITE)
		_band(i,1.75,1.92,0.023,METAL)
	# Slab joints and lane dashes follow the local tangent.
	var count := ceili(a.distance_to(b)/2.27)
	var normal := (b-a).normalized()*0.012
	for k in count:
		var u := float(k)/count
		var p := c.lerp(d,u)+UP*0.008
		var q := a.lerp(b,u)+UP*0.008
		_face(p,p+normal,q+normal,q,ROAD)
		if k%3==0:
			var lane := _offset(i,-road-11.7,-0.046).lerp(_offset(i+1,-far-11.7,-0.046),u)
			_tile(lane,normal*75,UP.cross(normal)*6,WHITE)
	for offset: float in [-1.44,0.65,2.91]:
		_band(i,offset,offset+0.021,0.007,ROAD)
	if i>=18:
		_band(i,2.05,2.47,0.066,PAVEMENT)
		_beam(_offset(i,2.25,0.065),_offset(i+1,2.25,0.065),0.47,CEMENT,0.12)
		_fence(a,b,count)

func _fence(a: Vector3,b: Vector3,count: int) -> void:
	_beam(a,b,0.31,CEMENT,0.25)
	_beam(a+UP*1.05,b+UP*1.05,0.13,STEEL_RAIL)
	_beam(a+UP*0.89,b+UP*0.89,0.065,STEEL_RAIL)
	for k in count:
		var p := a.lerp(b,float(k)/count)
		_box(p+UP*0.54,Vector3(0.14,1.12,0.14),CEMENT)
	for k in count*8:
		var p := a.lerp(b,float(k)/(count*8))
		_box(p+UP*0.51,Vector3(0.045,0.95,0.045),STEEL_RAIL)


# Nearer the bridge one can see sky through the open trusses between
# the two road decks, the finer suspenders and the tower foundations.
func _trusses() -> void:
	_frame = Transform3D(Basis(UP,Backdrop.BAY_YAW),Backdrop.BAY_BASE)
	for side: float in SIDES:
		var z := side*5.2
		for k in range(26,216):
			var p := Vector3(k*4,17.67,z)
			var crown := p+Vector3(2,2.96,0)
			_beam(p,crown,0.18,Backdrop.CABLE)
			_beam(crown,p+X*4,0.18,Backdrop.CABLE)
			if k%2==0:
				_beam(p,p+UP*2.83,0.18,Backdrop.STEEL)
			if k%3==0 and side<0:
				_box(p+Z*5.2,Vector3(0.29,0.46,11.4),Backdrop.CABLE)
		for span in [[140,236,24,53],[236,411,53,53],[411,504,53,24],
				[504,597,24,53],[597,772,53,53],[772,856,53,24]]:
			var count := 36 if span[2]==span[3] else 19
			var drop := 29.5 if count==36 else 6.5
			for i in range(1,count):
				if i%3==0:
					continue
				var t := float(i)/count
				var cable := Vector3(lerpf(span[0],span[1],t),lerpf(span[2],span[3],t)-drop*4*t*(1-t),z)
				_beam(cable,Vector3(cable.x,21,z),0.114,Backdrop.STEEL)
		for tower: int in Backdrop.TOWERS:
			var foot := Vector3(tower,0,side*6.05)
			for rail: float in SIDES:
				var start := foot+Vector3(1.02*rail,4,side*1.04)
				_beam(start,start+Vector3(0,48.4,-side*0.84),0.23,Backdrop.CABLE)
				_box(Vector3(tower+rail*1.32,53.5,z),Vector3(0.31,0.36,0.32),LIGHT)
			_box(foot+UP*2.11,Vector3(5.88,0.16,4.86),Backdrop.CABLE)
			_box(foot+UP*4.92,Vector3(5.26,0.28,4.28),CEMENT)
			for j in 16:
				var angle := PI*side*(j+0.5)/16
				var p := foot+Vector3(5.74*cos(angle),0.38,4.33*sin(angle))
				_box(p,Vector3(0.82,1.21,0.76),IRON,Basis(UP,-angle))
	_batch(660)


func _local(x: float, z: float, angle: float, y := 1.6) -> void:
	_frame = Transform3D(Basis(UP,angle),Vector3(x,y,z))

func _caption(text: String, p: Vector3, scale_px: float, tint: Color) -> void:
	_sign(text,p,scale_px,tint)
	var label := get_child(-1) as Label3D
	label.visibility_range_end = 84.0

# An arched opening with stone reveals, a projecting keystone and a
# glazed fanlight. The origin sits in the facade, just above the sill.
func _arch(origin: Vector3, radius: float, rise: float, tint: Color, trim: Color, panes := true) -> void:
	var center := origin+UP*rise
	_tile(origin+UP*rise*0.5,X*radius,UP*rise*0.5,tint)
	var thickness := 0.17*radius
	for s: float in SIDES:
		_box(origin+Vector3(s*(radius+thickness*0.5),rise*0.5,0.1),Vector3(thickness,rise,0.24),trim)
		_box(center+Vector3(s*(radius+thickness*0.5),0,0.11),Vector3(thickness+0.19,0.14,0.32),trim)
	var rim := 1.0+thickness/radius
	for i in 12:
		var a := X.rotated(Z,PI*i/12)*radius
		var b := X.rotated(Z,PI*(i+1)/12)*radius
		_face(center,center+a,center+b,center+b,tint)
		_face(center+a,center+a+Z*0.21,center+b+Z*0.21,center+b,trim.darkened(0.38))
		var lip := center+Z*0.21
		_face(lip+a,lip+a*rim,lip+b*rim,lip+b,trim.lightened(0.022*(i%2)))
		_face(center+a*rim,center+b*rim,lip+b*rim,lip+a*rim,trim)
		if panes and i%3==0:
			_beam(center+Z*0.054,center+a+Z*0.054,0.058,trim)
	_box(center+Vector3(0,radius+thickness*0.55,0.143),Vector3(radius*0.22,thickness*1.46,0.26),trim)
	if panes:
		for i in [-1,0,1]:
			_tile(origin+Vector3(i*radius*0.52,rise*0.5,0.04),X*0.038,UP*rise*0.5,trim)
		_tile(center+Z*0.05,X*radius,UP*0.062,trim)
		_tile(origin+UP*rise*0.63+Z*0.052,X*radius,UP*0.048,trim)

func _ferry_building() -> void:
	_local(1207.7,FERRY.z,-PI/2)
	var stone := Color("#b5afa5")
	var trim := Color("#d0c9b8")
	_box(Vector3(0,-0.89,-6),Vector3(95,1.69,27),CEMENT)
	_box(Vector3(0,6.55,-8),Vector3(84,13.1,16),stone)
	_wall(Vector3(0,6,-8),Vector3(84,12,16))
	_box(Vector3(0,13.15,-8),Vector3(84.6,0.38,16.6),trim)
	_box(Vector3(0,13.43,-8),Vector3(84.8,0.21,16.82),METAL)
	for h in [0.31,5.62,5.96,12.59]:
		_box(Vector3(0,h,0.1),Vector3(83.98,0.19,0.49),trim)
	# The two wings have a long low loggia and taller windows above.
	for s: float in SIDES:
		for k in 9:
			var x := s*(7.88+4.0*k)
			_arch(Vector3(x,0.01,0.051),1.61,3.21,BLACK,stone,false)
			_arch(Vector3(x,6.34,0.051),1.46,4.01,Color("#536064"),trim)
			for f: float in SIDES:
				var foot := Vector3(x+f*1.34,0.12,0.39)
				_box(foot,Vector3(0.39,0.31,0.51),trim)
				_box(Vector3(foot.x,8.15,0.29),Vector3(0.105,3.71,0.11),stone)
			if k%3==1:
				_box(Vector3(x,0.38,0.91),Vector3(2.42,0.77,1.21),TEAL)
				for j in [-1,0,1]:
					plants.plant("bush",_frame*Vector3(x+j*0.77,0.97,0.87),0.69)
		var old := _frame
		_frame = old*Transform3D(Basis(UP,s*PI/2),Vector3(s*42.05,0,-8))
		for j in [-1,0,1]:
			var x: float = j*5.08
			_arch(Vector3(x,0.07,0.04),1.77,2.54,GLASS,trim)
			_arch(Vector3(x,5.57,0.04),1.87,4.14,Color("#505960"),trim)
		_box(Vector3(0,5.19,0.03),Vector3(16.05,0.18,0.52),trim)
		_box(Vector3(0,13.4,0.07),Vector3(6.18,0.89,0.37),stone)
		_frame = old
	_box(Vector3(0,7.16,-5.96),Vector3(11.67,14.33,16.51),stone)
	_box(Vector3(0,14.35,-5.96),Vector3(12.64,0.43,17.32),trim)
	_arch(Vector3(0,0.01,2.34),3.21,7.31,Color("#3f494f"),trim)
	_box(Vector3(0,6.41,2.88),Vector3(7.27,0.28,1.74),METAL)
	_box(Vector3(0,11.76,2.36),Vector3(10.52,1.26,0.19),trim)
	_caption("FERRY BUILDING",Vector3(0,11.79,2.49),0.0133,BLACK)
	for s: float in SIDES:
		for f in [4.11,5.25]:
			var p := Vector3(s*f,0,2.37)
			_tube(p,0.47,0.39,12.82,trim)
			for h in [0.31,0.91,6.14,12.79,13.27]:
				_box(p+UP*h,Vector3(1.1,0.35,1.04),trim)
	_clock_tower()
	_batch(620)

func _clock_tower() -> void:
	var frame := _frame
	var charcoal := Color("#39424a")
	var trim := Color("#d9d6c9")
	# The tower's dark scaffolding in the walk, with the clock face kept clear.
	_box(Vector3(0,24.16,-5.89),Vector3(7.92,20.13,7.91),charcoal)
	for h in [15,24.8,25.39,26,32.96,33.52,34.51]:
		_box(Vector3(0,h,-5.89),Vector3(8.72,0.27,8.8),CEMENT if h>25 else METAL)
	for i in 4:
		_frame = frame*Transform3D(Basis(UP,i*PI/2),Vector3(0,0,-5.89))
		for j in 6:
			_box(Vector3((j-2.5)*1.54,20.44,4.01),Vector3(0.1,10.21,0.21),METAL)
		for j in 9:
			_box(Vector3(0,15.38+j*1.16,4.13),Vector3(7.92,0.072,0.13),STEEL_RAIL)
		for s: float in SIDES:
			_box(Vector3(s*3.57,30,4.02),Vector3(0.46,8.5,0.56),CEMENT)
		var center := Vector3(0,29.54,4.11)
		for k in 36:
			var a := X.rotated(Z,TAU*k/36)
			var b := X.rotated(Z,TAU*(k+1)/36)
			_face(center,center+a*2.75,center+b*2.75,center+b*2.75,WHITE)
			_beam(center+a*2.91,center+b*2.91,0.24,trim)
			if k%3==0:
				_beam(center+a*2.21+Z*0.14,center+a*2.58+Z*0.14,0.16,BLACK)
		_beam(center+Z*0.2,center+Vector3(1.36,0.74,0.2),0.22,BLACK)
		_beam(center+Z*0.27,center+Vector3(-1.73,1.26,0.27),0.15,BLACK)
		for j in [-1,0,1]:
			_arch(Vector3(j*1.69,34.75,2.95),0.58,1.65,BLACK,CEMENT,false)
	_frame = frame
	_box(Vector3(0,36.43,-5.89),Vector3(5.81,3.18,5.81),CEMENT)
	_box(Vector3(0,37.96,-5.89),Vector3(6.19,0.37,6.19),trim)
	_tube(Vector3(0,38,-5.89),3.93,0.45,7.94,Color("#425c5e"),8)
	_tube(Vector3(0,45.74,-5.89),0.26,0.08,3.81,STRIPE,6)


# Local X follows the quay and local +Z looks back toward the street.
func _front(a: Vector3, b: Vector3) -> float:
	var center := (a+b)*0.5
	_local(center.x,center.z,atan2(a.z-b.z,b.x-a.x))
	return a.distance_to(b)

func _piers() -> void:
	_harbor()
	_batch(320)
	_pier_hall(1,3,"33",true)
	_pier_hall(3,5,"31")
	_pier_hall(5,7,"29")
	_terminal()
	_pier_hall(9,10,"15")
	_pier_hall(10,11,"9",true)
	_pier_hall(12,13,"1")
	for i: int in [11,13,17]:
		_iron_rail(_offset(i,_sea(i)),_offset(i+1,_sea(i+1)))
	_batch(230)
	_agriculture()
	_batch(290)

func _iron_rail(a: Vector3,b: Vector3) -> void:
	for h in [0.18,0.96,1.14]:
		_beam(a+UP*h,b+UP*h,0.065,TEAL)
	var count := ceili(a.distance_to(b)/0.24)
	for i in count:
		var p := a.lerp(b,float(i)/count)
		var width := 0.091 if i%8==0 else 0.034
		_box(p+UP*0.57,Vector3(width,1.21,width),TEAL)
		if i%8==0:
			_tube(p+UP*1.15,0.088,0.036,0.126,STRIPE,6)

func _harbor() -> void:
	_iron_rail(_offset(0,9.4),_offset(1,9.4))
	for i in 3:
		_bench(Vector3(1034+i*6,1.6,245.1),0)
		var p := Vector3(1036+i*6,1.6,243.7)
		_box(p+UP*0.24,Vector3(2.08,0.49,1.94),CEMENT)
		for j in 5:
			plants.plant("bush",p+Vector3(sin(j*2.5)*0.79,0.72,cos(j*2.5)*0.77),0.71)
	# Moored gray Liberty ship. Bow, derricks, winches and aft wheelhouse.
	_local(1040,226,-PI/2,0)
	var hull := Color("#546069")
	var gray := Color("#899196")
	_box(Vector3(-0.5,1.13,0),Vector3(22.4,3,6.92),hull)
	_box(Vector3(-0.5,2.73,0),Vector3(22.44,0.25,7.08),gray)
	for s: float in SIDES:
		var rim := Vector3(10.7,2.86,s*3.47)
		var tip := Vector3(15,3.74,0)
		if s>0:
			_face(rim,rim-UP*3.2,tip-X-UP*4,tip,hull)
		else:
			_face(rim,tip,tip-X-UP*4,rim-UP*3.2,hull)
		_beam(rim,tip,0.21,gray)
		_box(Vector3(-4,4.93,s*2.54),Vector3(5.88,1.14,1.43),WHITE)
		for i in 20:
			var p := Vector3(i-10,2.9,s*3.45)
			_box(p,Vector3(0.051,1.15,0.051),gray)
		_box(Vector3(-0.55,3.48,s*3.45),Vector3(22.21,0.066,0.066),gray)
	for x: float in [-9.34,6.7]:
		var p := Vector3(x,2.8,0)
		_tube(p,0.186,0.084,8.02,gray,6)
		for s: float in SIDES:
			var end := p+Vector3(4.38*s,5.73,s)
			_beam(p,end,0.15,gray)
			_beam(end,p+UP*7.9,0.026,BLACK)
			_beam(p+UP*6.1,p+Vector3(s*2,0,3.23),0.025,BLACK)
	_box(Vector3(-2.7,4.89,0),Vector3(7.29,4.17,4.6),gray)
	_box(Vector3(-1.1,7.04,0),Vector3(4.04,0.82,5.22),GLASS)
	_box(Vector3(-1.1,7.55,0),Vector3(4.26,0.32,5.34),gray)
	_tube(Vector3(-4.38,6.71,0),0.86,0.86,2.78,hull)
	_tube(Vector3(-4.38,9.4,0),0.86,0.86,0.73,BLACK)
	_at(0,0)

func _pier_hall(i: int, j: int, number: String, cafe := false) -> void:
	var width := _front(_offset(i,7.54),_offset(j,7.54))-3.12
	var cream := Color("#d4d0c7")
	var bays := maxi(1,floori((width-9.2)/6.3))
	var interval := (width-9.2)/(bays*2)
	_box(Vector3(0,-0.76,-23),Vector3(width+2.21,1.48,48),CEMENT)
	_box(Vector3(0,4.52,-5.71),Vector3(width,9.04,11.42),cream)
	_box(Vector3(0,3.1,-29),Vector3(width*0.91,6.2,36),CEMENT)
	_wall(Vector3(0,4.2,-5.71),Vector3(width,8.4,11.42))
	for h in [0.44,6.1,8.39,9.16]:
		_box(Vector3(0,h,-5.59),Vector3(width+0.66,0.25,11.94),WHITE)
	for side: float in SIDES:
		for k in bays:
			var x := side*(4.6+(k+0.5)*interval)
			_tile(Vector3(x,3.08,0.041),X*interval*0.347,UP*2.24,GLASS)
			_tile(Vector3(x,7.35,0.041),X*interval*0.374,UP*0.79,GLASS)
			for h in [3.34,4.58,7.16]:
				_tile(Vector3(x,h,0.092),X*interval*0.39,UP*0.056,cream)
			for w in [-0.21,0,0.21]:
				_tile(Vector3(x+w*interval,4.32,0.11),X*0.057,UP*3.98,cream)
			_box(Vector3(x+side*interval*0.46,4.26,0.15),Vector3(0.35,8.32,0.47),WHITE)
			if cafe:
				var shade := Color("#8d273a") if number=="33" else MINT
				_box(Vector3(x,3.41,0.84),Vector3(interval*0.89,0.12,1.94),shade,Basis(X,0.29))
				_box(Vector3(x,3.03,1.71),Vector3(interval*0.89,0.31,0.11),shade)
				_tube(Vector3(x,0.03,1.49),0.071,0.066,0.77,METAL)
				_tube(Vector3(x,0.8,1.49),0.53,0.53,0.068,WOOD)
			elif k==0:
				_box(Vector3(x,0.46,0.87),Vector3(0.87,0.94,0.8),CEMENT)
				plants.plant("bush",_frame*Vector3(x,1.13,0.83),0.68)
		var frame := _frame
		_frame = frame*Transform3D(Basis(UP,side*PI/2),Vector3(side*width*0.5,0,-5.2))
		for k in 4:
			var x := 2.36*k-3.54
			_box(Vector3(x,7.29,0.036),Vector3(1.5,1.68,0.1),GLASS)
			_box(Vector3(x,3.25,0.041),Vector3(1.38,3.85,0.12),GLASS)
		_frame = frame
	# A large arched entrance and a shallow pediment mark each pier.
	_box(Vector3(0,5.07,0.41),Vector3(9.51,10.15,0.86),WHITE)
	_arch(Vector3(0,0.04,0.88),3.24,4.56,BLACK,cream)
	_box(Vector3(0,10.13,0.46),Vector3(10.02,0.28,1.48),cream)
	_face(Vector3(-4.86,10.18,1.02),Vector3(4.86,10.18,1.02),Vector3(0,11.58,1.02),Vector3(0,11.58,1.02),WHITE)
	for side: float in SIDES:
		var end := Vector3(side*5.06,10.18,1.02)
		_beam(end,Vector3(0,11.61,1.02),0.23,cream)
		var p := Vector3(side*3.77,0.1,1.31)
		_tube(p,0.163,0.1,0.74,BLACK,7)
		_tube(p+UP*0.69,0.24,0.19,0.15,METAL,7)
	_caption("PIER  "+number,Vector3(0,9.24,0.93),0.014,TEAL)
	_batch(325)

func _terminal() -> void:
	_front(_offset(7,8.75),_offset(9,8.75))
	_box(Vector3(0,-0.89,-20),Vector3(68,1.72,44),CEMENT)
	_box(Vector3(-21,2.79,-5.6),Vector3(14,5.59,10.5),PAVEMENT)
	for side: float in SIDES:
		_box(Vector3(-21,6.14,-5.61+side*2.82),Vector3(15.06,0.28,6),ROOF,Basis(X,side*0.33))
	for i in 4:
		_box(Vector3(-25.57+i*3.03,3.14,-0.24),Vector3(1.58,2.29,0.31),GLASS)
	_box(Vector3(-30,3.21,1.49),Vector3(2.33,6.5,0.48),CEMENT)
	_caption("27",Vector3(-30,5.05,1.78),0.023,Color("#386396"))
	_box(Vector3(-30,3.98,1.98),Vector3(3.76,0.82,0.73),BLACK)
	_caption("Park",Vector3(-30,4,2.39),0.007,WHITE)
	_box(Vector3(10,0.72,-7.98),Vector3(40.76,1.46,16.61),STEEL_RAIL)
	_box(Vector3(10,1.48,-7.98),Vector3(40.6,0.21,16.45),MOSS)
	for h in [0.24,0.66,1.08]:
		_box(Vector3(10,h,0.33),Vector3(40.76,0.031,0.034),METAL)
	for i in 40:
		plants.plant("bush",_frame*Vector3(i-9.5,1.51,-0.78),0.94)
		plants.plant("grass",_frame*Vector3(i-9.5,1.41,-0.21),0.61)
	_box(Vector3(3,3.32,-32),Vector3(53.5,6.63,19.31),CEMENT)
	_box(Vector3(3,4.29,-22.26),Vector3(51.83,3.53,0.24),Color("#557781"))
	_box(Vector3(3,6.78,-32),Vector3(55,0.34,20.2),WHITE)
	for i in 21:
		_box(Vector3(-22+i*2.5,4.26,-22.06),Vector3(0.085,3.58,0.26),WHITE)
	var frame := _frame
	for i in 7:
		var p := frame*Vector3(-8+i*5.8,0,1.61)
		_bench(p,frame.basis.get_euler().y)
	_batch(340)


func _agriculture() -> void:
	_front(_offset(17,9.1),_offset(19,9.1))
	var trim := Color("#cc9864")
	_box(Vector3(0,-0.91,-9),Vector3(24,1.77,22.58),PAVEMENT)
	_box(Vector3(0,3.61,-6),Vector3(19.4,7.21,12),BRICK)
	_wall(Vector3(0,3.61,-6),Vector3(19.4,7.21,12))
	_box(Vector3(0,7.29,-6),Vector3(20.44,0.23,12.61),IRON)
	for s: float in SIDES:
		_box(Vector3(0,8.17,-6+s*3.24),Vector3(20.49,0.27,6.86),ROOF,Basis(X,0.26*s))
	for i in 4:
		var frame := _frame
		_frame = frame*Transform3D(Basis(UP,i*PI/2),-Z*6)
		var front := 6.01 if i%2==0 else 9.71
		var count := 5 if i%2==0 else 3
		var size := 9.71 if i%2==0 else 6.01
		var step := size*2/count
		for k in count:
			var x := (k-(count-1)*0.5)*step
			_box(Vector3(x,2.46,front),Vector3(2.12,3.65,0.27),trim)
			_box(Vector3(x,2.42,front+0.12),Vector3(1.72,3.26,0.14),GLASS)
			_box(Vector3(x,4.24,front+0.12),Vector3(2.46,0.33,0.33),trim)
			_box(Vector3(x,6,front),Vector3(1.58,1.46,0.12),GLASS)
			_box(Vector3(x,6,front+0.07),Vector3(0.09,1.46,0.14),trim)
		for s: float in SIDES:
			for k in 13:
				_box(Vector3((size-0.33)*s,0.43+k*0.52,front),Vector3(0.93,0.42,0.37),trim)
		_frame = frame
	_at(0,0)


func _avenue_details() -> void:
	for i in POINTS.size()-1:
		var length: float = POINTS[i].distance_to(POINTS[i+1])
		var count := ceili(length/17.9)
		for k in count:
			var weight := (0.39+k)/count
			var p := _offset(i,0).lerp(_offset(i+1,0),weight)
			var side := corners[i].lerp(corners[i+1],weight).normalized()
			var road := lerpf(_avenue(i),_avenue(i+1),weight)
			if i<=18:
				_lamp(p-side*(road-0.66),i>12)
			elif i<25:
				_solar_lamp(p-side*3.84)
			if i in [4,8,12,15,18] and k==0:
				_crosswalk(p,side,road)
			if i<20 and i%3==0 and k==0:
				_hydrant(p-side*(road-0.67)+side.cross(UP)*3.81)
			if i in [1,3,6,7,9,10,13,15,16,17] and k==0:
				var bin := p-side*(road-0.68)-side.cross(UP)*2.77
				_tube(bin,0.37,0.39,0.93,TEAL,8)
				_tube(bin+UP*0.92,0.41,0.41,0.08,METAL,8)
				_tube(bin+UP*1.01,0.28,0.28,0.035,BLACK,8)
			var root := p-side*(road+16.7)-UP*0.07
			_palm(root,7.63+1.46*sin(i*0.7+k))
			if k==0:
				var pole := _offset(i,-_avenue(i)-14.8)
				side = corners[i]
				_tube(pole-UP*0.16,0.124,0.097,7.82,TEAL,7)
				_beam(pole+UP*7.48,pole+UP*7.48+side*12.4,0.073,METAL)
				_beam(pole+UP*6.47,pole+UP*7.48+side*3.54,0.083,METAL)
		for offset: float in [2.5,6.5]:
			if i<POINTS.size()-2:
				_beam(_offset(i,-_avenue(i)-offset,7.42),_offset(i+1,-_avenue(i+1)-offset,7.42),0.022,METAL)
		if i%4==3 or i==POINTS.size()-2:
			_batch(196)

func _lamp(p: Vector3, twin: bool) -> void:
	_tube(p,0.27,0.26,0.2,TEAL,8)
	_tube(p+UP*0.18,0.23,0.148,0.78,TEAL,8)
	_tube(p+UP*0.89,0.124,0.082,3.81,TEAL,8)
	for h in [0.94,1.08,4.24,4.61]:
		_tube(p+UP*h,0.159,0.155,0.083,TEAL,8)
	for s: float in SIDES:
		if not twin and s<0:
			continue
		var lamp := p+UP*4.68
		if twin:
			lamp += X*0.39*s
			_beam(p+UP*4.14,lamp,0.079,TEAL)
			_beam(lamp,p+UP*4.68,0.075,TEAL)
		_tube(lamp,0.12,0.181,0.16,TEAL,7)
		_tube(lamp+UP*0.15,0.149,0.251,0.48,LIGHT,7)
		_tube(lamp+UP*0.61,0.293,0.047,0.24,TEAL,7)
		_tube(lamp+UP*0.84,0.057,0.02,0.16,TEAL,5)
		for j in 4:
			var spoke := X.rotated(UP,PI*0.5*j)
			_beam(lamp+spoke*0.148+UP*0.15,lamp+spoke*0.256+UP*0.63,0.027,TEAL)

func _hydrant(p: Vector3) -> void:
	_tube(p,0.14,0.14,0.67,WHITE,7)
	_tube(p+UP*0.65,0.195,0.08,0.17,Color("#558ba3"),8)
	_box(p+UP*0.46,Vector3(0.53,0.16,0.19),WHITE)

func _crosswalk(p: Vector3, side: Vector3, width: float) -> void:
	var tangent := side.cross(UP)
	var origin := p-side*width+tangent*4.94
	for j in 12:
		_tile(origin-side*(0.67+j*1.23)-UP*0.009,tangent*1.84,side*0.27,WHITE)
	_tile(origin+side*0.41+UP*0.024,tangent*0.96,side*0.37,STRIPE)
	var pole := origin+tangent*2.04+side*0.51
	_tube(pole,0.09,0.076,4.63,TEAL,7)
	_beam(pole+UP*4.53,pole+UP*4.91-side*4.37,0.112,METAL)
	var head := pole+UP*4.52-side*4.1
	_box(head,Vector3(0.47,1.14,0.47),BLACK)
	_box(head-UP*0.34,Vector3(0.32,0.235,0.494),Color("#82be9b",0.6))

func _solar_lamp(p: Vector3) -> void:
	_tube(p,0.071,0.063,4.81,CEMENT,7)
	_box(p+UP*4.08,Vector3(0.26,0.47,0.22),STEEL_RAIL)
	_box(p+UP*4.78,Vector3(0.81,0.09,0.43),METAL,Basis(Z,0.24))
	_box(p+UP*4.724,Vector3(0.63,0.04,0.36),LIGHT,Basis(Z,0.24))

func _palm(p: Vector3, height: float) -> void:
	_tube(p,0.44,0.31,height,IRON,7)
	_tube(p+UP*(height-1.3),0.34,0.64,1.34,WOOD,8)
	var crown := p+UP*height
	plants.plant("bush",crown,1.27)
	for i in 22:
		var dir := X.rotated(UP,i*2.39)
		var edge := dir.cross(UP)*0.55
		var center := crown+dir*1.69+UP*(1.06-(i%5)*0.46)
		var tip := center+dir*1.39-UP*((i%5)*0.63+0.21)
		var green := MOSS.lightened(0.027*(i%4))
		_face(crown,center-edge,tip,center+edge,green)
		_face(crown,center+edge,tip,center-edge,green.darkened(0.22))

func _rincon() -> void:
	var last := Vector3(1217.5,1.63,625)
	for i in range(1,25):
		var p := Vector3(1220.74+1.89*sin(i*0.36),1.67,625+i*3.19)
		var border := p.lerp(last,0.5)
		_beam(last+UP*0.31,p+UP*0.31,0.42,PAVEMENT,0.67)
		_face(Vector3(1208,p.y,p.z),p,last,Vector3(1208,last.y,last.z),GREEN)
		var mound := Vector3(1214,1.72+1.78*sin(i*PI/24),p.z)
		var prior := Vector3(1214,1.72+1.78*sin((i-1)*PI/24),last.z)
		_face(last,prior,mound,p,GREEN)
		_face(mound,prior,Vector3(1208,1.69,last.z),Vector3(1208,1.69,p.z),GREEN)
		for j in 4:
			var sprig := border+Vector3(-0.52,0.63,(j-1.5)*0.91)
			plants.plant("bush",sprig,0.73+sin(i*2+j)*0.24)
			plants.plant("grass",sprig+X*0.46,0.57)
			if i%7<4:
				_tube(sprig+Vector3(-0.12,0.23,0),0.31,0.17,0.41,Color("#704065"),5)
		last = p
	for i in range(19,22):
		var a := _offset(i,-6.74)
		var b := _offset(i+1,-6.74)
		_planter(a.lerp(b,0.5),a.direction_to(b),a.distance_to(b)-1.27,2.38)
		var p := _offset(i,-10.68)
		plants.plant("tree",p-X*1.53,4.64)
		_bench(p+Z*2.22,1.92)
	_bow()
	# Frayed wooden piles in the water beside the low concrete curb.
	for i in 17:
		var p := Vector3(1235+5.2*(i%3)+0.57*sin(i*2.8),-0.21,614+i*1.73)
		var h := 0.91+0.34*sin(i*5.2)
		_tube(p,0.27,0.22,h,IRON,7)
		for j in 3:
			_tube(p+Vector3(sin(j)*0.15,h-0.1,cos(j)*0.15),0.082,0.046,0.22,WOOD,5)
	_batch(320)

func _bow() -> void:
	# Cupid's Span, partly buried in the grassy mound. The string runs from
	# the curved bronze tips to the white shaft just below the red vanes.
	_local(1215.3,659,-1.27,3.1)
	var bronze := Color("#bd6c29")
	var tail := Vector3(-6.7,13.6,-3.3)
	for s: float in SIDES:
		var previous := Vector3(s*1.93,-1.63,0)
		for i in range(1,17):
			var t := i/16.0
			var next := Vector3(s*(1.93+13.1*sin(t*1.75)),0.28+12.7*t*t-0.53*t,0)
			next = next.rotated(Z,-0.41)
			_beam(previous,next,0.99,bronze,1.08)
			_beam(previous+Z*0.48,next+Z*0.48,0.19,WOOD,0.85)
			previous = next
		_beam(previous,tail,0.087,BLACK)
	var begin := Vector3(1.75,-1.79,0)
	var shaft := begin.direction_to(tail)
	var axis := shaft.cross(X).normalized()
	_beam(begin,tail+shaft*0.7,0.43,WHITE)
	for s: float in SIDES:
		for j in 9:
			var p := tail-shaft*(j*0.59)
			var end := p+axis*1.22*s+shaft*0.82
			_beam(p,end,0.22,Color("#97213d"),0.56)
	_at(0,0)


func _city_blocks() -> void:
	for i in range(1,POINTS.size()-1):
		# Entrances face the bay across the railway and avenue.
		var a := _offset(i,-_avenue(i)-22.91)
		var b := _offset(i+1,-_avenue(i+1)-22.91)
		var width := _front(b,a)
		if i<6:
			for j in 3:
				plants.plant("tree",_frame*Vector3(width*0.32*(j-1),-0.19,-3),7.1+sin(j))
		else:
			var floors := 3+i%3
			var high := i in [8,10,11,12,13,15,16,21,22,24]
			if high:
				floors = 10+(i*13)%9
			var height := floors*3.21+3.46
			var tint := BRICK if i%3!=0 else Color("#d1b382")
			if high:
				tint = Color("#cfc7b6") if i%2==0 else Color("#7b9099")
			var depth := 14.0 if i<10 else 17.8
			var w := width-1.84
			_box(Vector3(0,height*0.5-0.33,-depth*0.5),Vector3(w,height+0.66,depth),tint)
			_box(Vector3(0,height,-depth*0.5),Vector3(w+0.57,0.43,depth+0.57),CEMENT)
			_box(Vector3(0,height+0.74,-depth*0.47),Vector3(w*0.68,1.52,depth*0.57),METAL)
			_box(Vector3(0,1.67,0.028),Vector3(w*0.96,2.89,0.13),GLASS)
			_box(Vector3(0,3.42,0.29),Vector3(w*1.02,0.33,1.38),PAVEMENT)
			for side: float in SIDES:
				_box(Vector3(side*w*0.49,1.76,0.29),Vector3(0.69,3.47,1.29),tint)
			var frame := _frame
			for j in [-1,0,1]:
				_frame = frame*Transform3D(Basis(UP,j*PI/2),Vector3(0,0,-depth*0.5))
				var edge := depth*0.5+0.06 if j==0 else w*0.5+0.06
				var size := w if j==0 else depth
				var panes := maxi(2,roundi(size/(2.43 if high else 3.4)))
				for k in floors:
					var row := Vector3(0,4.89+3.21*k,edge)
					var glass := Color("#3c515c").lightened(0.052*(k%3)) if high else GLASS
					_tile(row,X*size*0.49,UP*(1.41 if high else 1.06),glass)
				for k in panes-1:
					var x := size*((k+1)/float(panes)-0.5)
					var center := Vector3(x,3.39+floors*1.605,edge+0.067)
					_tile(center,X*(0.156 if high else 0.61),UP*(floors*1.605),tint)
			_frame = frame
		_at(0,0)
		if i%5==0:
			_batch(470)
	# The terracotta tower just inland from the sculpture.
	var base := Vector3(1181,1.22,709)
	_box(base+UP*14.32,Vector3(13.12,29.6,14.6),BRICK)
	for i in 4:
		var p := base+Vector3(6.61,25.7,i*2.84-4.26)
		_box(p,Vector3(0.19,4.36,1.52),BLACK)
	_box(base+UP*29.26,Vector3(14.3,0.39,15.2),PAVEMENT)
	for i in 4:
		var corner := base+Vector3(7.17,29.46,7.66).rotated(UP,PI*0.5*i)
		var end := base+Vector3(7.17,29.46,7.66).rotated(UP,PI*0.5*(i+1))
		_face(corner,end,base+UP*33,base+UP*33,ROOF)
	for j in 7:
		for k in 4:
			var p := base+Vector3((k-1.5)*2.77,3.79+j*3.11,-7.32)
			_box(p,Vector3(1.63,2.41,0.18),BLACK)
			_box(p-UP*1.13,Vector3(2.27,0.34,0.27),PAVEMENT)
	_batch(500)

func _south_pier() -> void:
	# Continue the promenade and its rail beyond the last viewpoint.
	_fence(BAY+X*3.84,BAY+X*3.84+Z*40,18)
	_tile(BAY+Vector3(1.82,0.019,20),X*0.47,-Z*20,WHITE)
	_tile(BAY+Vector3(1.84,0.026,20),X*0.07,-Z*20,METAL)
	_box(BAY+Vector3(2.25,0.065,20),Vector3(0.47,0.12,40),CEMENT)
	for k in 18:
		_tile(BAY+Vector3(-0.69,0.012,k*2.23),X*4.39,-Z*0.009,ROAD)
	for i in 8:
		var p := Vector3(1206+6*sin(i*1.55),1.6,703+i*5.1)
		plants.plant("tree",p,7.9+1.7*cos(i))
		plants.plant("bush",p+X*1.6,1.61)
	for i in 3:
		var p := Vector3(1220,1.6,708+11*i)
		_planter(p,Z,8.6,3.24)
		_bench(p+X*2.31,PI/2)
	_box(Vector3(1240,0.09,727),Vector3(22,0.72,2.26),WOOD)
	for x in [1233,1249]:
		_tube(Vector3(x,0,727.4),0.18,0.16,1.44,IRON)
		_beam(Vector3(x,1.32,727.4),Vector3(x+0.8,1.77,725.9),0.087,IRON)
	# The low sheds below the bridge and a moored red fireboat.
	_box(Vector3(1251,0.38,753),Vector3(72,2.17,23),STEEL_RAIL)
	_box(Vector3(1250,5.34,753),Vector3(68,7.83,20.71),CEMENT)
	for i in 11:
		var p := Vector3(1220+i*5.98,5.1,742.58)
		_box(p,Vector3(4.75,6.81,0.3),GLASS)
		for j in 6:
			_box(p+UP*(j-2.5)*1.01,Vector3(4.76,0.072,0.49),WHITE)
	_box(Vector3(1250,9.18,753),Vector3(69.19,0.49,21.4),WHITE)
	_box(Vector3(1242,0.64,724),Vector3(15,1.82,4.57),RED)
	_box(Vector3(1242,1.57,724),Vector3(15.1,0.52,4.69),BLACK)
	_box(Vector3(1241,2.91,724),Vector3(8.11,2.18,3.71),WHITE)
	_box(Vector3(1241,3.65,724),Vector3(8.15,0.82,3.76),GLASS)
	_box(Vector3(1241,4.14,724),Vector3(8.6,0.19,4.14),RED)
	_tube(Vector3(1240,4.15,724),0.183,0.086,4.4,RED)
	_box(Vector3(1240,7.8,724),Vector3(2.95,0.21,0.19),WHITE)
	for i in 8:
		_box(Vector3(1234.5+2*i,1.91,721.72),Vector3(0.078,1.52,0.078),STEEL_RAIL)
	_box(Vector3(1241.53,2.61,721.72),Vector3(14.2,0.073,0.069),STEEL_RAIL)
	_batch(480)


func _planter(p: Vector3, direction: Vector3, length: float, width: float) -> void:
	var right := UP.cross(direction)
	var start := p-direction*length*0.5
	var end := p+direction*length*0.5
	_beam(start+UP*0.14,end+UP*0.14,width,IRON,0.34)
	for side: float in SIDES:
		var delta := right*(side*width*0.5)+UP*0.24
		_beam(start+delta,end+delta,0.18,PAVEMENT,0.48)
		var cap := p+direction*(side*length*0.5)+UP*0.24
		_beam(cap-right*width*0.5,cap+right*width*0.5,0.18,PAVEMENT,0.48)
	for i in 23:
		var root := start.lerp(end,(i+0.5)/23)+UP*0.42
		plants.plant("bush",root,0.53+0.31*sin(i))
		for side: float in SIDES:
			var sprig := root+right*side*0.68
			plants.plant("grass",sprig,0.44)
			plants.plant("white" if side<0 else "yellow",sprig+UP*0.05,0.41)
			_tube(sprig+UP*0.14,0.14,0.061,0.33+0.11*sin(i),Color("#87387d"),5)
