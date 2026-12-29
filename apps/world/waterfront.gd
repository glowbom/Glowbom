extends "res://scenery.gd"
## Eastbound from Marine Drive to the lawns at Fort Mason.
## Lower Z is the bay. Beach, marsh and marina share the bay's water plane.

const GREEN := Vector3(584,1.6,288)
const POINTS := [
	Vector3(155,1.6,256), Vector3(176,1.6,256), Vector3(202,1.6,258),
	Vector3(227,1.6,263), Vector3(261,1.6,265), Vector3(284,1.6,264),
	Vector3(306,1.6,265), Vector3(321,1.6,268), Vector3(345,1.6,268),
	Vector3(365,1.6,271), Vector3(379,1.6,271), Vector3(391,1.6,271),
	Vector3(414,1.6,272), Vector3(432,1.6,274), Vector3(452,1.6,274),
	Vector3(465,1.6,273), Vector3(472,1.6,275), Vector3(482,1.6,283),
	Vector3(489,1.6,287), Vector3(496,1.6,288), Vector3(547,1.6,288),
	GREEN, Vector3(605,1.6,288), Vector3(619,1.6,290), Vector3(638,1.6,290),
	Vector3(652,1.6,290), Vector3(658,1.6,290), Vector3(663,1.6,293),
	Vector3(668,1.6,297), Vector3(675,1.6,299), Vector3(684,1.6,300),
	Vector3(695,1.6,300)
]
const BEACH := Color("#dcc49d")
const DUNE := Color("#b09e6e")
const MEADOW := Color("#81934c")
const MASON := Color("#b5a76c")
const HUT := Color("#f0e6ce")
const SLATE := Color("#657376")
const STEEL := Color("#b4bbbf")
const CONCRETE := Color("#a79e90")
const LAMP := Color(1,0.93,0.76,0.6)
const WIDTH := 2.5
var _plants := preload("res://flora.gd").new()

func build(config: Dictionary) -> void:
	_begin(config)
	_rng.seed = 6301
	add_child(_plants)
	_promenade()
	_flush()
	_warming_hut()
	_batch(245)
	_airfield()
	_batch(300)
	_marsh()
	_batch(215)
	_east_beach()
	_batch(230)
	_yacht_basin()
	_batch(350)
	_marina_boulevard()
	_batch(300)
	_green()
	_batch(220)
	_park()
	_finish()
	_plants.finish()

func _batch(distance: float) -> void:
	_flush()
	var batch := get_child(-1) as MeshInstance3D
	batch.visibility_range_end = distance
	batch.visibility_range_end_margin = 9.0

# Offset from the center of the promenade, in metres toward the Presidio.
func _point(x: float, offset := 0.0, y := 1.55) -> Vector3:
	for i in range(1, POINTS.size()):
		var end: Vector3 = POINTS[i]
		if x <= end.x:
			var start: Vector3 = POINTS[i-1]
			return Vector3(x,y,lerpf(start.z,end.z,(x-start.x)/(end.x-start.x))+offset)
	return Vector3(x,y,300+offset)

func _promenade() -> void:
	for i in range(1, POINTS.size()):
		var a: Vector3 = POINTS[i-1]
		var b: Vector3 = POINTS[i]
		var side := Z*WIDTH
		_slab(a-side,a+side,b+side,b-side)
		_edge(a-side,b-side)
		_edge(a+side,b+side)
		var pavement := PAVING
		if a.x >= 176 and a.x < 452:
			pavement = Color("#d9bd92")
		elif a.x >= 482:
			pavement = ROAD
		if a.x != 379:
			_face(a-side,a+side,b+side,b-side,pavement)
		# Keep the beach profile smooth at bends and cut the tidal inlet
		# completely through the spit beneath the timber footbridge.
		var n := ceili((b.x-a.x)/3.0)
		for j in n:
			var p := a.lerp(b,float(j)/n)-UP*0.05
			var q := a.lerp(b,float(j+1)/n)-UP*0.05
			var turf := MEADOW if a.x < 658 else MASON
			if a.x < 321 or a.x >= 414:
				_face(p,Vector3(p.x,p.y,550),Vector3(q.x,q.y,550),q,turf)
			else:
				var near := Z*4.4
				var far := Z*34
				if a.x != 379:
					_face(p,p+near,q+near,q,DUNE)
					_face(p+near,p+near+Z*4-UP*2,q+near+Z*4-UP*2,q+near,DUNE)
				_face(p+far-Z*4-UP*2,p+far,q+far,q+far-Z*4-UP*2,MEADOW)
				_face(p+far,Vector3(p.x,p.y,550),Vector3(q.x,q.y,550),q+far,MEADOW)
			if a.x >= 176 and a.x < 452:
				if a.x != 379:
					_beach_band(p,q)
			else:
				var depth := 9.0
				if a.x >= 452 and a.x < 489:
					depth = 4.5
				if a.x >= 547:
					depth = 40.0
				var color := turf if a.x >= 547 else PAVING
				var l := p-Z*depth
				var r := q-Z*depth
				_face(l,p,q,r,color)
				_face(l,r,r-UP*2,l-UP*2,SLATE)
	# Return the vertical quay faces where the harbor opens into the green.
	for corner in [[489,4.5,9.0],[547,9.0,40.0]]:
		var bottom := _point(corner[0],-corner[2],-0.45)
		var top := _point(corner[0],-corner[1])
		_face(bottom,top-UP*2,top,bottom+UP*2,SLATE)
	# Taper the mouth of the lagoon and the two ends of the marsh into the water.
	for side: int in [-1,1]:
		var x := 385.0+6*side
		var a := _point(x,-23)
		var b := _point(x,4.4)
		var down := X*(-side*2.4)-UP*2.1
		_face(a,b,b+down,a+down,DUNE)
		_face(b,a,a+down,b+down,DUNE)
		var bank := _point(321 if side<0 else 414,0)
		down = X*(-side*4)-UP*2.1
		var end := bank+Z*34
		_face(bank,end,end+down,bank+down,DUNE)
		_face(end,bank,bank+down,end+down,DUNE)

func _beach_band(a: Vector3, b: Vector3) -> void:
	var l := a - Z*(10.5+1.6*sin(a.x*0.23))
	var r := b - Z*(10.5+1.6*sin(b.x*0.23))
	var color := DUNE if (a.x > 209 and a.x < 379) or a.x > 438 else BEACH
	_face(l,a,b,r,color)
	var p := a-Z*(19+1.8*cos(a.x*0.24))-UP*1.19
	var q := b-Z*(19+1.8*cos(b.x*0.24))-UP*1.19
	_face(p,l,r,q,BEACH)
	_face(p-Z*5-UP*0.58,p,q,q-Z*5-UP*0.58,Color("#a69476"))
	for j in 5:
		var at := a.lerp(b,_rng.randf())-Z*_rng.randf_range(2.7,8.76)
		if color == BEACH and j != 0:
			continue
		if j % 3 == 0:
			_plants.plant("bush",at-UP*0.11,_rng.randf_range(0.34,1.26))
		else:
			_plants.plant("grass",at,_rng.randf_range(0.23,0.63))
			if _rng.randf()<0.27:
				_plants.plant("yellow",at+X*0.24,_rng.randf_range(0.28,0.68))

func _warming_hut() -> void:
	var base := _point(164,7.1)
	_box(base+UP*2.4,Vector3(13,4.8,8),HUT)
	for i in 26:
		_box(base+Vector3(0,0.14+i*0.18,-4.013),Vector3(13.05,0.024,0.023),Color("#cbbea3"))
	_gable(base+UP*4.8,13,8,2.04,RED)
	for x in [-4.4,-1.61,1.61,4.4]:
		var p: Vector3 = base+Vector3(x,2.11,-4.08)
		_window(p,1.32,1.94)
	for sign: int in [-1,1]:
		_at(base.x+sign*6.57,base.z,sign*PI/2)
		_box(UP*3.01,Vector3(2.44,2.96,0.16),IRON)
		for side: int in [-1,1]:
			_box(Vector3(side*1.77,3.03,0.13),Vector3(1.13,2.98,0.18),WHITE)
			_box(Vector3(side*2.92,3.76,0.06),Vector3(0.9,1.48,0.11),GLASS)
		_box(UP*4.65,Vector3(2.74,0.16,0.8),WHITE)
		_box(Vector3(0,6.61,0.06),Vector3(0.91,1.49,0.13),GLASS)
		_sign("WARMING HUT",Vector3(0,5.13,0.12),0.0046,IRON)
	_at(0,0)
	_sign("WARMING HUT",base+Vector3(0,3.76,4.05),0.006,IRON)
	_box(Vector3(166,1.76,247.2),Vector3(22,0.47,0.42),CONCRETE)
	for i in 4:
		_bench(_point(176.5+i*5.3,3.06),PI)
		_picnic(_point(182+i*7,9+i%2*4))
		_plants.plant("tree",_point(159+i*5,15),_rng.randf_range(8.3,13.2))
	for i in 84:
		var at := _point(_rng.randf_range(155,176),_rng.randf_range(-11.7,-8.8))
		at.y = 0.24+0.33*(at.z-244.5)
		_plants.plant("rock",at,_rng.randf_range(0.58,1.31))
	_bin(_point(172,3.3))
	_board(_point(175,-4.4),0.67,"Crissy Field")

func _gable(at: Vector3, length: float, width: float, rise: float, tint: Color) -> void:
	var pitch := atan2(rise,width*0.5)
	for side: int in [-1,1]:
		var end := at+X*length*0.5*side
		_face(end+Z*side*width/2,end-Z*side*width/2,end+UP*rise,end+UP*rise,HUT)
		var panel := at+Vector3(0,rise*0.5,side*width*0.25)
		_box(panel,Vector3(length+0.75,0.17,width*0.5/cos(pitch)+0.71),tint,Basis(X,pitch*side))
		_box(at+Z*side*(width*0.5+0.21)-UP*0.15,Vector3(length+0.74,0.23,0.14),HUT)

func _window(p: Vector3, w: float, h: float) -> void:
	_box(p,Vector3(w+0.13,h+0.14,0.076),WHITE)
	_box(p-Z*0.05,Vector3(w,h,0.057),Color(GLASS,0.62))
	_box(p-Z*0.09,Vector3(0.052,h,0.062),HUT)
	_box(p-Z*0.09,Vector3(w,0.044,0.062),HUT)
	_box(p-UP*(h*0.5+0.04)-Z*0.09,Vector3(w+0.23,0.12,0.25),HUT)

func _picnic(p: Vector3) -> void:
	for x: float in [-0.73,0.73]:
		_box(p+X*x+UP*0.42,Vector3(0.082,0.07,1.94),METAL)
		for sign: int in [-1,1]:
			_beam(p+X*x+Z*sign*0.65,p+X*x-Z*sign*0.28+UP*0.79,0.079,METAL)
	for i in 5:
		_box(p+UP*0.8+Z*(i-2)*0.144,Vector3(1.94,0.054,0.136),WOOD)
	for sign: int in [-1,1]:
		_box(p+Z*sign*0.81+UP*0.492,Vector3(1.94,0.082,0.3),WOOD)

func _bin(p: Vector3) -> void:
	_box(p+UP*0.44,Vector3(0.57,0.88,0.57),METAL)
	for sign: int in [-1,1]:
		_box(p+UP*0.97+Z*sign*0.139,Vector3(0.6,0.045,0.35),SLATE,Basis(X,sign*0.64))
		for i in 6:
			_box(p+Vector3(sign*0.286,0.44,i*0.091-0.225),Vector3(0.022,0.77,0.075),SLATE)

func _airfield() -> void:
	# Former hangars on the inland side of the broad grass field.
	for i in 5:
		var x := 208+i*25.0
		var hangar := Vector3(x,1.55,310.0+i*1.35)
		_box(hangar+UP*3.5,Vector3(20.6,7,21.8),HUT)
		_at(x,hangar.z,PI/2)
		_gable(UP*8.55,21.8,20.6,2.77,Color("#b45d47"))
		_at(0,0)
		for pane in 6:
			var p := hangar+Vector3((pane-2.5)*2.75,3.04,-10.94)
			_window(p,2.57,5.62)
		_box(hangar+Vector3(0,7.73,-11.06),Vector3(5.75,1.25,0.12),HUT)
		_at(x,hangar.z-11.16,PI)
		_sign("CRISSY FIELD",UP*9.26,0.007,IRON)
		_at(0,0)
	for i in 48:
		var p := Vector3(_rng.randf_range(162,412),1.43,_rng.randf_range(332,362))
		_plants.plant("tree",p,_rng.randf_range(9,19))
	for x in [212,221,233,242]:
		_palm(_point(x,-7.6),_rng.randf_range(7.6,11.4))
		_lamp(_point(x,3.26))
	for x in [195,255,315]:
		_board(_point(x,-3.61),0.0,"Beach access",1.83)
	for i in 61:
		var x := 194+i*3.0
		var next := _point(x+3,-2.85)
		var p := _point(x,-2.85)
		_box(p+UP*0.42,Vector3(0.127,0.98,0.127),Color("#9d907c"))
		if i<60 and i%10 != 0:
			for height: float in [0.32,0.73]:
				var low := (p+next)*0.5+UP*(height-0.087)
				_beam(p+UP*height,low,0.019,IRON)
				_beam(low,next+UP*height,0.019,IRON)
	for i in 126:
		_plants.plant("grass",_point(_rng.randf_range(212,320),_rng.randf_range(2.63,5.41)),_rng.randf_range(0.24,0.61))

func _marsh() -> void:
	_bin(_point(305,-3.12))
	_bin(_point(347,-3.11))
	for i in 7:
		_plants.plant("tree",_point(350+i*1.96,-7.0+sin(i*3.8)*2.0),_rng.randf_range(6.08,10.88))
	for i in 130:
		var bank := 4.25 if i%2 else 34.16
		var x := _rng.randf_range(321,414)
		if absf(x-385)>6.3:
			_plants.plant("grass",_point(x,bank+_rng.randf_range(-0.41,0.43)),_rng.randf_range(0.49,1.11))
	for x in [334,362]:
		_bench(_point(x,3.47),0)
	# Low tidal hummocks, fringed with reeds along the sheltered shore.
	for i in 8:
		var center := _point(328+i*10.6,27.2+2.0*sin(i*2.4),0.24)
		var radius := Vector3(5.8+cos(i*1.4),0,4.2+1.87*cos(i))
		for j in 11:
			var a := X.rotated(UP,j*TAU/11)*radius
			var b := X.rotated(UP,(j+1)*TAU/11)*radius
			_face(center,center+a,center+b,center+b,MEADOW)
			_face(center+a,center+a*1.19-UP*0.62,center+b*1.19-UP*0.62,center+b,DUNE)
			_plants.plant("grass",center+a*0.87,0.84+0.36*sin(i+j))
	# Plank bridge and stainless railings across the tidal channel.
	for i in 48:
		_box(Vector3(379.125+0.25*i,1.51,271),Vector3(0.246,0.18,5.29),PAVING.darkened(0.12*_rng.randf()))
		_tile(Vector3(379.0+0.25*i,1.604,271),X*0.008,-Z*2.58,Color("#8a715e"))
	for side: int in [-1,1]:
		var center := Vector3(385,1.6,271+2.55*side)
		_box(center-UP*0.27,Vector3(12.6,0.34,0.18),METAL)
		for j in 5:
			_box(center+X*(j*3-6)-UP*0.42,Vector3(0.14,3.14,0.14),SLATE)
			if j != 4:
				_beam(center+X*(j*3-6),center+X*(j*3-3)+UP,0.047,SLATE)
		for j in 7:
			_box(center+UP*(0.15+j*0.133),Vector3(12,0.022,0.022),SLATE)
		_box(center+UP*1.11,Vector3(12.45,0.102,0.112),SLATE)
		var board := center+Vector3(side*3,1.13,-side*0.14)
		var slope := Basis(X,-0.53*side)
		_box(board,Vector3(1.33,0.081,0.72),METAL,slope)
		_box(board+slope.y*0.05,Vector3(1.27,0.02,0.65),Color("#5696a5"),slope)
		var map := board+slope.y*0.064
		_tile(map+slope.x*0.31,slope.x*0.28,-slope.z*0.27,Color("#abb679"))
		for i in 6:
			_tile(map-slope.x*0.31+slope.z*(0.18-i*0.07),slope.x*0.22,-slope.z*0.012,WHITE)
			var cove := map+slope.x*(0.1+0.08*i)+slope.y*0.005
			_tile(cove,slope.x*0.041,-slope.z*(0.13+0.05*sin(i*1.8)),Color("#5696a5"))

func _east_beach() -> void:
	_tile(Vector3(434,1.563,287),X*19,-Z*6.35,ROAD)
	for i in 14:
		var p := Vector3(415.2+i*2.65,1.576,283.36)
		_tile(p,X*0.042,-Z*2.34,WHITE)
		_box(p+Vector3(1.37,0.048,-1.91),Vector3(1.72,0.15,0.21),PAVING)
	for i in 45:
		_plants.plant("bush",_point(410+i,4.21),_rng.randf_range(0.58,1.12))
	for x in [414,421,429,436]:
		_bench(_point(x,3.14),PI)
		var p := _point(x,-2.96)
		_beam(p-X*2.49,p+X*2.49,0.47,CONCRETE,0.86)
	# Promontory, seawall and the little red-roofed station.
	_box(Vector3(465,0.61,269.09),Vector3(18,1.93,2.43),CONCRETE)
	_box(Vector3(465,1.85,270.02),Vector3(18,0.71,0.49),SLATE)
	_box(Vector3(465,2.28,270.02),Vector3(18.11,0.17,0.61),PAVING)
	_plants.plant("tree",Vector3(459,1.55,268.84),6.58)
	_kiosk(Vector3(470,1.57,268.77),3.24)
	for interval in [[472,482],[482,489]]:
		var a := _point(interval[0],-4.26,1.74)
		var b := _point(interval[1],-4.26,1.74)
		_beam(a,b,0.35,CONCRETE,0.42)
		_beam(a+UP*0.24,b+UP*0.24,0.42,PAVING,0.11)
	for i in 3:
		var start := Vector3(469+i*2,1.55,286)
		_plants.plant("tree",start,8.1+i)
		_bench(_point(459+i*3.3,3.21),PI)
	_tube(Vector3(465,1.55,279),0.08,0.04,7.7,WHITE)
	var flag := Vector3(465,9.02,279)
	_box(flag+X*0.84-UP*0.44,Vector3(1.66,0.86,0.025),HUT)
	_box(flag+X*0.78-UP*0.73,Vector3(1.54,0.16,0.035),RED)
	_stop(_point(486,3.27),PI/2)

func _kiosk(p: Vector3, size: float) -> void:
	_box(p+UP*1.41, Vector3(size,2.83,size),Color("#b0a082"))
	for i in 4:
		var d := Z.rotated(UP,PI*i/2)
		var across := UP.cross(d)
		var a := p+d*(size*0.5+0.38)+UP*2.76
		var peak := p+UP*(2.76+size*0.32)
		var w := across*(size*0.5+0.38)
		_face(a-w,a+w,peak,peak,Color("#be6948"))
		_beam(a-w,a+w,0.113,WOOD)
		_beam(a-w,peak,0.12,RED)
		for j in 8:
			var t := float(j+1)/9
			_beam(a.lerp(peak,t)-w*(1-t),a.lerp(peak,t)+w*(1-t),0.057,RED)
		var front := p+d*(size*0.5+0.02)+UP*1.82
		_beam(front-across*0.81,front+across*0.81,0.08,GLASS,1.24)
		_beam(front-across*0.91-UP*0.66,front+across*0.91-UP*0.66,0.32,WHITE,0.093)
		_box(p+d*size*0.5+across*(size*0.5-0.04)+UP*1.36,Vector3(0.16,2.74,0.16),WOOD)

func _yacht_basin() -> void:
	# Moorings sit below the running path, leaving a view of the rigging.
	_box(Vector3(517.9,0.43,277.33),Vector3(57.5,0.31,1.56),PAVING)
	_box(Vector3(517.9,1.69,279.38),Vector3(57.5,0.89,0.59),Color("#8a8071"))
	_box(Vector3(517.9,2.16,279.38),Vector3(57.5,0.135,0.68),PAVING)
	for i in 13:
		var x := 490+i*4.66
		_box(Vector3(x,0.45,271.64),Vector3(0.67,0.26,10.98),PAVING)
		for z in [266.69,276.64]:
			var p := Vector3(x,0,z)
			_box(p+UP*0.94,Vector3(0.29,2.28,0.29),SLATE)
			_tube(p+UP*2.04,0.24,0.022,0.29,WHITE,4)
		if i < 12 and i != 8:
			_sailboat(x+2.3,271.52,i)
	for i in 9:
		_sailboat(493+6*i,254.1,i+2)
	_box(Vector3(517.9,0.51,259.2),Vector3(55.6,0.38,1.48),PAVING)
	_box(Vector3(512,0.22,243),Vector3(71.8,1.64,4.5),SLATE)
	_box(Vector3(512,1.17,243),Vector3(72.2,0.42,4.86),CONCRETE)
	for x in [487,501,525,534,544]:
		_plants.plant("tree",Vector3(x,1.27,243),_rng.randf_range(8.91,13.5))
	for x in [492,506,520,534]:
		_lamp(Vector3(x,1.56,280.32))
	_tile(Vector3(518,1.568,282.34),X*28.95,-Z*3.15,Color("#4d555c"))
	for j in 10:
		var at := Vector3(491+j*5.84,1.586,282.73)
		_tile(at,X*0.042,-Z*1.78,Color("#b94e4c") if j%4==0 else WHITE)
		_tile(at+Z*1.75,X*0.41,-Z*0.045,WHITE)
		_box(at+X*2.83-Z*1.46,Vector3(2.18,0.17,0.26),STRIPE)

func _sailboat(x: float, z: float, index: int) -> void:
	_at(x,z,_rng.randf_range(-0.048,0.048))
	var color: Color = [Color("#334956"),WHITE,Color("#7d473c"),SLATE][index%4]
	var rings := [Vector2(1.13,-4.17),Vector2(1.38,-1.12),Vector2(1.07,2.31),Vector2(0.03,4.5)]
	for j in 3:
		var a: Vector2 = rings[j]
		var b: Vector2 = rings[j+1]
		var p := Vector3(a.x,0.87,a.y)
		var q := Vector3(b.x,0.87,b.y)
		var mirror := Vector3(-1,1,1)
		_face(p*mirror,q*mirror,q,p,WHITE)
		for side: int in [-1,1]:
			var left := p if side==1 else q*mirror
			var right := q if side==1 else p*mirror
			var shrink := Vector3(0.76,0,0.91)
			_face(left*shrink-UP*0.18,left,right,right*shrink-UP*0.18,color)
			_beam(left,right,0.116,WHITE,0.158)
	_box(Vector3(0,0.44,-4.15),Vector3(2.25,0.89,0.147),color)
	_box(Vector3(0,1.05,-0.71),Vector3(1.98,0.55,3.25),HUT)
	_box(Vector3(0,1.35,-0.69),Vector3(1.84,0.48,2.77),GLASS)
	_box(Vector3(0,1.64,-0.72),Vector3(2.07,0.13,3.0),WHITE)
	for side: int in [-1,1]:
		_box(Vector3(side*0.925,1.4,-0.71),Vector3(0.082,0.48,0.076),WHITE)
	var h := _rng.randf_range(9.51,14.6)
	if index%4 != 2:
		_tube(Vector3(0,1.59,0.51),0.079,0.039,h-1.52,WHITE,6)
		_box(Vector3(0,h*0.59,0.51),Vector3(2.11,0.12,0.12),WHITE)
		_box(Vector3(0,2.21,-1.41),Vector3(0.165,0.206,3.86),Color("#31567d"))
		for end in [4.37,-4.16]:
			_beam(Vector3(0,h,0.51),Vector3(0,0.95,end),0.028,STEEL)
		_beam(Vector3(0,h,0.51),Vector3(1.29,0.92,0.45),0.023,STEEL)
	_at(0,0)

func _marina_boulevard() -> void:
	for i in range(1,POINTS.size()):
		var a: Vector3 = POINTS[i-1]
		var b: Vector3 = POINTS[i]
		if a.x < 489 or a.x >= 658:
			continue
		_face(a+Z*2.51,a+Z*14.5,b+Z*14.5,b+Z*2.51,Color("#77797c"))
		_beam(a+Z*2.72,b+Z*2.72,0.43,PAVING,0.15)
		_beam(a+Z*8.6+UP*0.016,b+Z*8.6+UP*0.016,0.11,STRIPE,0.016)
		_beam(a+Z*13.8+UP*0.013,b+Z*13.8+UP*0.013,0.083,WHITE,0.017)
		_face(a+Z*14.5,a+Z*20.6,b+Z*20.6,b+Z*14.5,PAVING)
		_beam(a+Z*14.64,b+Z*14.64,0.28,WHITE,0.163)
	for x in range(490,656,4):
		_tile(_point(x,0.69,1.613),X*0.65,-Z*0.062,STRIPE)
	for x in [552,615,648]:
		var at := _point(x,0,1.624)
		for j in 17:
			_tile(at+Z*(j-2),X*1.59,-Z*0.216,WHITE)
		_stop(at+Vector3(2.39,0,2.79),PI/2)
		_stop(at+Vector3(-2.39,0,-2.79),-PI/2)
		_tile(at+Z*31,X*3.63,-Z*16,ROAD)
	for i in 18:
		var x := 494+i*9.04
		if absf(x-552)<7 or absf(x-615)<7 or absf(x-648)<6:
			continue
		_bay_house(_point(x,20.18,1.57),i)
		if i%2:
			_plants.plant("tree",_point(x+2.6,15.89),_rng.randf_range(4.48,6.82))
		if i%5 == 4:
			_batch(190)
	for x in range(495,652,16):
		_lamp(_point(x,15.35))
	# The traffic light and green street blade at Buchanan Street.
	var p := _point(651,2.96)
	_tube(p,0.117,0.072,5.46,SLATE)
	_at(p.x,p.z,PI/2)
	_box(UP*6.48,Vector3(2.17,0.44,0.12),Color("#20714e"))
	_sign("Buchanan",Vector3(0,6.48,0.072),0.0037,WHITE)
	_box(UP*5.31,Vector3(0.42,1.19,0.34),METAL)
	for i in 3:
		_box(Vector3(0,5.66-i*0.35,0.18),Vector3(0.224,0.21,0.056),Color("#e34b2d") if i==0 else GLASS)
	_at(0,0)

func _bay_house(p: Vector3, i: int) -> void:
	var paint: Color = [HUT,_paint[1],Color("#c69982"),WHITE,Color("#92a09e"),Color("#d7bd89")][i%6]
	var levels := 2+i%2
	var h := levels*2.76+2.74
	_box(p+Vector3(0,h*0.5,5.52),Vector3(8.66,h,11.05),paint)
	_box(p+Vector3(0,h+0.12,5.52),Vector3(8.86,0.26,11.37),HUT)
	_box(p+Vector3(3.2,h+0.74,5.71),Vector3(0.72,2.29,0.78),paint)
	if i%3:
		_at(p.x,p.z+5.52,PI/2)
		_gable(UP*(p.y+h+0.31),11.04,8.66,2.16,RED)
		_at(0,0)
	for side: int in [-1,1]:
		var front := p+X*side*2.06
		if side < 0:
			_box(front+UP*1.13,Vector3(3.59,2.26,0.13),WHITE)
			for stripe in 5:
				_box(front+UP*(0.4+0.37*stripe)-Z*0.07,Vector3(3.57,0.028,0.05),CONCRETE)
		else:
			_box(front+UP*1.34,Vector3(1.52,2.62,0.12),IRON)
			_box(front+UP*2.63,Vector3(2.04,0.22,0.49),WHITE)
			_box(front+UP*1.66-Z*0.08,Vector3(1.08,1.11,0.083),GLASS)
		for level in levels:
			var bay := front+UP*(4.14+level*2.76)
			_box(bay-Z*0.26,Vector3(3.45,2.8,0.66),paint)
			_box(bay-UP*1.27-Z*0.32,Vector3(3.62,0.206,0.82),WHITE)
			for k in 3:
				_window(bay+X*(k-1)*1.02-Z*0.625,0.83,1.79)
		_plants.plant("bush",front+X*1.88-Z*1.04,1.29)

func _green() -> void:
	# A striped lawn along the bay with a scattering of gold wildflowers.
	for stripe in 8:
		for interval in [[547,605],[605,619],[619,638]]:
			var a := _point(interval[0],-2.5-stripe*4.6,1.562)
			var b := _point(interval[1],-2.5-stripe*4.6,1.562)
			_face(a-Z*4.6,a,b,b-Z*4.6,MEADOW.darkened(0.045*(stripe%2)))
	for j in 318:
		var p := _point(_rng.randf_range(548,638),_rng.randf_range(-28,-3.12),1.554)
		_plants.plant("yellow",p,_rng.randf_range(0.14,0.27))
	_plants.plant("tree",_point(635,-31),9.32)
	_plants.plant("tree",_point(633,-36),8.87)
	for x in [560,592,629]:
		var p := _point(x,-3.88)
		_box(p+UP*0.16,Vector3(1.89,0.33,1.89),CONCRETE)
		_box(p+UP*0.71,Vector3(0.92,1.34,0.92),CONCRETE)
		_tube(p+UP*1.34,0.129,0.044,8.78,WHITE)
	_board(_point(579,-3.71),0.29,"Marina Green")
	_bin(_point(628,-3.26))

func _stop(p: Vector3, angle: float) -> void:
	_at(p.x,p.z,angle)
	_tube(UP*p.y,0.049,0.049,2.26,SLATE,6)
	var center := UP*(p.y+2.51)
	for i in 8:
		var t := TAU*(i+0.5)/8
		var next := t+PI/4
		var a := X*cos(t)+UP*sin(t)
		var b := X*cos(next)+UP*sin(next)
		_face(center,center+b*0.45,center+a*0.45,center+a*0.45,SLATE)
		_face(center,center+a*0.45,center+b*0.45,center+b*0.45,WHITE)
		_face(center+Z*0.011,center+a*0.414+Z*0.011,center+b*0.414+Z*0.011,center+b*0.414+Z*0.011,Color("#a61c22"))
	_sign("STOP",center+Z*0.024,0.00275,WHITE)
	_at(0,0)

func _lamp(p: Vector3) -> void:
	_tube(p,0.088,0.053,5.2,METAL,6)
	_box(p+Vector3(0,5.18,-0.32),Vector3(0.23,0.17,0.79),METAL)
	_box(p+Vector3(0,5.08,-0.49),Vector3(0.19,0.082,0.39),LAMP)

func _palm(p: Vector3, h: float) -> void:
	_tube(p,0.227,0.17,h,WOOD,8)
	var top := p+UP*h
	_tube(top-UP*1.54,0.19,0.56,1.6,IRON,8)
	for i in 19:
		var d := X.rotated(UP,2.4*i)
		var w := d.cross(UP)*0.457
		var bend := top+d*1.41+UP*(1.31-0.068*i)
		var tip := top+d*2.91+UP*(1.16-0.133*i)
		var leaf := Color("#374831").lerp(Color("#829543"),_rng.randf())
		for sign: int in [-1,1]:
			var edge := bend+w*sign-UP*0.21
			_face(top,bend,edge,edge,leaf)
			_face(edge,bend,top,top,leaf)
			_face(bend,tip,edge,edge,leaf)
			_face(edge,tip,bend,bend,leaf)

func _park() -> void:
	_tile(Vector3(654,1.57,277),X*13.1,-Z*10.25,PAVING)
	# Closed booth, striped bollards and yellow umbrella at the park entrance.
	_kiosk(_point(663,-7.4),4.39)
	var base := _point(655,-3.8)
	_box(base+UP*1.53,Vector3(2.94,3.14,2.08),SLATE)
	_box(base+UP*2.98,Vector3(3.19,0.24,2.38),WHITE)
	for i in 3:
		_box(base+Vector3((i-1)*0.9,2.29,1.06),Vector3(0.84,0.97,0.074),GLASS)
	var stall := _point(650,-6.3)
	_box(stall+UP*0.56,Vector3(1.43,1.18,0.79),RED)
	_box(stall+UP*1.16,Vector3(1.63,0.109,0.86),WHITE)
	_tube(stall,0.042,0.042,2.53,METAL)
	_tube(stall+UP*2.35,1.46,0.22,0.51,STRIPE,12)
	_tube(stall+UP*2.2,1.46,1.46,0.17,Color("#ec9816"),12)
	for i in 6:
		_tube(_point(659+i*0.87,-3.06),0.122,0.122,0.95,GLASS,8)
		_tube(_point(659+i*0.87,-3.06,2.08),0.131,0.131,0.25,WHITE,8)
	for x in [662,669,679,689]:
		for side: int in [-1,1]:
			_plants.plant("tree",_point(x,side*_rng.randf_range(7.35,15.8)),_rng.randf_range(7.5,12.1))
	for i in 126:
		_plants.plant("grass",_point(_rng.randf_range(668,695),_rng.randf_range(-12.34,-2.58)),_rng.randf_range(0.21,0.52))
