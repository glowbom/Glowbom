extends "res://scenery.gd"
## Fort Mason to Aquatic Park, Jefferson Street and the Pier 39 loop.

const AQUATIC := Vector3(741,1.6,251)
const PIER := Vector3(942,1.6,177)
const POINTS := [
	Vector3(699,1.6,297.5), Vector3(699,1.6,267), Vector3(700,1.6,260),
	Vector3(703,1.6,255), Vector3(708,1.6,252), Vector3(715,1.6,251),
	AQUATIC, Vector3(764,1.6,251), Vector3(773,1.6,250),
	Vector3(793,1.6,250), Vector3(815,1.6,250), Vector3(844,1.6,250),
	Vector3(869,1.6,250), Vector3(898,1.6,250), Vector3(928,1.6,250),
	Vector3(934,1.6,249), Vector3(939,1.6,246), Vector3(942,1.6,241),
	Vector3(942,1.6,230), Vector3(942,1.6,197), PIER, Vector3(942,1.6,170),
	Vector3(943,1.6,164), Vector3(946,1.6,160), Vector3(951,1.6,158),
	Vector3(958,1.6,158), Vector3(962,1.6,160), Vector3(964,1.6,164),
	Vector3(964,1.6,176), Vector3(962,1.6,181), Vector3(959,1.6,186),
	Vector3(958,1.6,192), Vector3(958,1.6,230), Vector3(959,1.6,239),
	Vector3(961,1.6,244), Vector3(966,1.6,247), Vector3(974,1.6,248),
	Vector3(986,1.6,250), Vector3(1005,1.6,250), Vector3(1030,1.6,250)
]

const CONCRETE := Color("#c6bfb0")
const PAVERS := Color("#a79f93")
const TAR := Color("#767675")
const SAND := Color("#d6c198")
const LAWN := Color("#b5a76c")
const STEEL := Color("#a6afb2")
const TIMBER := Color("#776253")
const PLANK := Color("#bba892")
const NAVY := Color("#21507a")
const SKY := Color("#368dbe")
const MAROON := Color("#9d2940")
const BRICK := Color(0.63,0.36,0.28,0.2)
const GOLD := Color("#d3a147")
const LIT := Color(1,0.91,0.76,0.65)
const SIGNS := [NAVY, MAROON, SKY, Color("#487063"), RED, IRON]
var _garden := preload("res://flora.gd").new()

func build(config: Dictionary) -> void:
	_begin(config)
	_rng.seed = 3967
	add_child(_garden)
	_trail()
	_ground()
	_flush()
	_aquatic_park()
	_batch(185)
	_hyde_pier()
	_batch(340)
	_jefferson()
	_batch(215)
	_shops()
	_batch(175)
	_deck()
	_batch(245)
	_rafts()
	_batch(112)
	_arcade()
	_batch(140)
	_carousel()
	_batch(110)
	_plaza()
	_finish()
	_garden.finish()
	for child in get_children():
		if child is Label3D:
			child.visibility_range_end = 120
			child.visibility_range_end_margin = 6
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _batch(distance: float) -> void:
	_flush()
	var part := get_child(-1) as MeshInstance3D
	part.visibility_range_end = distance
	part.visibility_range_end_margin = 8.0

func _trail() -> void:
	var start := X*2.5
	for i in range(1,POINTS.size()):
		var a: Vector3 = POINTS[i-1]
		var b: Vector3 = POINTS[i]
		var left := (b-a).cross(UP).normalized()
		var right := left
		if i+1 < POINTS.size():
			right = (POINTS[i+1]-b).cross(UP).normalized()
		var direction := (left+right).normalized()
		var end := direction*2.5/direction.dot(left)
		_slab(a-start,a+start,b+end,b-end)
		_edge(a-start,b-end)
		_edge(a+start,b+end)
		if a.x < 715:
			_face(a-start,a+start,b+end,b-end,ROAD)
		start = end

func _span(west: float, east: float, north: float, south: float, y: float, color: Color) -> void:
	_tile(Vector3((west+east)*0.5,y,(north+south)*0.5),X*(east-west)*0.5,-Z*(south-north)*0.5,color)

func _ground() -> void:
	_span(695,715,246,260,1.55,LAWN)
	_span(715,773,248,270,1.54,LAWN)
	_span(715,773,247.3,254.8,1.60,CONCRETE)
	_span(773,1030,240,318,1.49,ROAD)
	_span(773,1030,240,253,1.6,CONCRETE)
	_span(773,1030,253,268,1.53,TAR)
	_span(773,1030,268,274,1.6,PAVING)
	_span(773,817,274,295,1.55,CONCRETE)
	for wharf in [[774.86,828],[848.96,892.1]]:
		_box(Vector3((wharf[0]+wharf[1])*0.5,0.61,237.05),Vector3(wharf[1]-wharf[0],1.96,5.9),PAVERS)
	_box(Vector3(901.5,0.61,240),Vector3(257,1.96,0.24),PAVERS)
	_box(Vector3(773,0.6,244),Vector3(0.13,1.95,8),PAVERS)
	_box(Vector3(705,0.55,246),Vector3(20,1.97,0.31),PAVERS)
	# Upper beach, a wet band and a crescent sloping into the bay.
	for i in 29:
		var a := Vector3(715+i*2,1.59,247.3)
		var b := a+X*2
		var p := a-Z*(6.2+sin(i*PI/29)*3.5)-UP*1.24
		var q := b-Z*(6.2+sin((i+1)*PI/29)*3.5)-UP*1.24
		_face(p,a,b,q,SAND)
		_face(p-Z*2.2-UP*0.68,p,q,q-Z*2.2-UP*0.68,PAVERS)
	# Keep pier silhouettes and pilings visible from the beach.
	_box(Vector3(955,1.31,197),Vector3(32,0.55,86.1),PAVERS)
	_box(Vector3(972.5,1.21,213),Vector3(3,0.49,54),TIMBER)
	for x in [939.5,970.41]:
		for i in 24:
			_box(Vector3(x,0.48,155+i*3.62),Vector3(0.47,1.78,0.47),IRON)

func _aquatic_park() -> void:
	for z in [273,261]:
		_garden.plant("tree",Vector3(707,1.51,z),9.12)
	for i in 58:
		var p := Vector3(_rng.randf_range(702.7,711),1.52,_rng.randf_range(263,285))
		_garden.plant("grass",p,_rng.randf_range(0.29,0.72))
		if i%3==0:
			_garden.plant("yellow",p+X*0.24,0.62)
	_board(Vector3(708,1.55,257),-1.05,"Aquatic Park")
	_palm(Vector3(704,1.5,248),9.2)
	_palm(Vector3(712,1.5,248),7.8)
	# The elevated gallery and tiered seating run parallel to the promenade.
	for i in 6:
		_box(Vector3(732,1.55+0.17*i,254.45+0.61*i),Vector3(33,0.33,0.63),PAVING)
	_box(Vector3(732,2.05,259.35),Vector3(33,1.17,3.12),WHITE)
	_box(Vector3(732,2.97,260.87),Vector3(33,0.98,0.26),WHITE)
	_rail(Vector3(715.6,2.64,257.84),Vector3(748.36,2.64,257.84),STEEL,false)
	_rail(Vector3(716,1.6,248),Vector3(727,1.6,248),STEEL,false)
	for i in 36:
		_span(715+i*1.61,715.016+i*1.61,247.3,254.19,1.606,PAVERS)
	for z in [248.7,250.51,252.32,254.13]:
		_span(715,773,z,z+0.017,1.607,PAVERS)
	for i in 4:
		var p := Vector3(730+i*13.18,1.6,247.95)
		_lamp(p,true)
		_box(p+Vector3(-0.43,3.47,0),Vector3(0.65,0.9,0.082),NAVY)
		_bench(Vector3(724+i*6.8,1.6,253.93),PI)
	for i in 5:
		var p := Vector3(752+i*4.1,1.54,255.75)
		_garden.plant("tree",p,_rng.randf_range(3.44,4.19))
		_bed(p,3.85,1.21)
	# Brick chocolate factory, square tower and rooftop letters.
	var base := Vector3(769,1.54,267.6)
	_box(base+UP*5.09,Vector3(26,10.19,13),BRICK)
	_box(base+UP*10.23,Vector3(26.72,0.57,13.26),PAVING)
	for i in 5:
		for floor_id in 3:
			var p := base+Vector3(-13.04,2.26+floor_id*2.96,(i-2)*2.34)
			_box(p,Vector3(0.12,2.02,1.39),GLASS)
			_box(p-UP*1.06,Vector3(0.22,0.13,1.55),PAVING)
			_box(p-X*0.08,Vector3(0.074,2.08,0.072),WHITE)
	for i in 11:
		for floor_id in 3:
			var p := base+Vector3((i-5)*2.35,2.26+floor_id*2.96,-6.54)
			_box(p,Vector3(1.43,2.02,0.12),GLASS)
			_box(p-UP*1.06,Vector3(1.59,0.13,0.22),PAVING)
			_box(p-Z*0.08,Vector3(0.072,2.08,0.074),WHITE)
	var tower := Vector3(780,1.55,264.08)
	_box(tower+UP*8.36,Vector3(5.65,16.72,5.65),BRICK)
	for y in [11.65,16.45]:
		_box(tower+UP*y,Vector3(6.22,0.43,6.22),PAVING)
	for i in 4:
		var d := Z.rotated(UP,PI*0.5*i)
		var across := d.cross(UP)
		for j in 3:
			_box(tower+UP*14.04+d*2.82+across*(j-1)*1.47,Vector3(0.97,3.05,0.97),GLASS)
	_tube(tower+UP*16.7,4.29,0.19,3.35,RED,4)
	_at(756,267.66,-PI/2)
	_box(UP*8.19,Vector3(11.97,0.85,0.33),IRON)
	_sign("CHOCOLATE",UP*8.19+Z*0.18,0.011,GOLD)
	_at(756.19,267.57,-PI/2)
	for i in 6:
		_box(Vector3((i-2.5)*2.34,13.34,0),Vector3(0.11,2.74,0.12),METAL)
	_box(UP*14.09,Vector3(13.01,2.15,0.23),IRON)
	for y in [13.07,15.1]:
		_box(UP*y+Z*0.14,Vector3(13.02,0.088,0.092),GOLD)
	_sign("GHIRARDELLI",Vector3(0,14.09,0.16),0.023,LIT)
	_at(0,0)

func _hyde_pier() -> void:
	_box(Vector3(778,1.16,211),Vector3(6.42,0.8,58),TIMBER)
	for i in 18:
		for x in [775.3,780.7]:
			_box(Vector3(x,0.49,183+3.28*i),Vector3(0.33,2.08,0.32),IRON)
	for x in [775,781]:
		_rail(Vector3(x,1.55,182),Vector3(x,1.55,240),TIMBER,true)
	# Preserved square-rigged masts and rigging along Hyde Street Pier.
	for i in 2:
		var p := Vector3(772,0.72,199+24*i)
		var hull := RED if not i else IRON
		var rim := [Vector3(0.72,1.63,-11.7),Vector3(2.36,1.16,-7.53),Vector3(2.36,1.16,6.9),Vector3(0.09,1.72,11.83)]
		for sign_x: int in [-1,1]:
			var scale_x := Vector3(sign_x,1,1)
			for j in 3:
				var a: Vector3 = rim[j if sign_x==1 else j+1]*scale_x
				var b: Vector3 = rim[j+1 if sign_x==1 else j]*scale_x
				var floor_scale := Vector3(0.66,0,0.86)
				_face(p+a*floor_scale-UP*1.06,p+a,p+b,p+b*floor_scale-UP*1.06,hull)
				_beam(p+a,p+b,0.16,WHITE,0.37)
				_beam(p+a+UP*0.63,p+b+UP*0.63,0.056,TIMBER)
				for k in 4:
					var post := p+a.lerp(b,k*0.25)
					_beam(post,post+UP*0.66,0.053,WHITE)
		_box(p+UP*1.12,Vector3(4.52,0.16,14.35),TIMBER)
		_beam(p+Vector3(0,1.17,8.11),p+Vector3(0,2.31,13.8),0.119,TIMBER)
		_box(p+UP*2,Vector3(3.11,1.31,7.3),PAVING)
		for j in 3:
			var base := p+Z*6.85*(j-1)
			var h := 15.9-absf(j-1)*2.11-i*2.67
			_tube(base,0.17,0.062,h,IRON,7)
			var tip := base+UP*h
			for side: int in [-1,1]:
				_beam(tip,base+UP*1.48+X*side*2.31,0.049,IRON)
				_beam(tip,p+UP*1.48+Z*side*10.72,0.037,METAL)
			if i==0:
				for k in 4:
					_box(tip-UP*(1.44+2.19*k),Vector3(3.45+k*1.23,0.091,0.093),TIMBER)
	_board(Vector3(775,1.6,246.88),0.0,"Hyde St Pier")

func _rail(a: Vector3,b: Vector3,tint: Color,slats: bool) -> void:
	var count := ceili(a.distance_to(b)/2.28)
	for i in count+1:
		var p := a.lerp(b,float(i)/count)
		_box(p+UP*0.54,Vector3(0.12,1.18,0.12),tint)
	if slats:
		for y in [0.23,0.51,0.79,1.07]:
			_beam(a+UP*y,b+UP*y,0.105,tint,0.185)
	else:
		for y in [0.29,0.69,1.08]:
			_beam(a+UP*y,b+UP*y,0.072,tint)

func _palm(p: Vector3,h: float) -> void:
	_tube(p,0.26,0.159,h,TIMBER,7)
	var top := p+UP*h
	_tube(top-UP*1.04,0.18,0.51,1.11,IRON,7)
	for i in 19:
		var d := X.rotated(UP,2.4*i)
		var w := d.cross(UP)*0.42
		var elbow := top+d*1.18+UP*(1.09-0.061*i)
		var end := top+d*2.48+UP*(0.87-0.12*i)
		var green := Color("#4b5934").lerp(Color("#85934a"),_rng.randf())
		for side: int in [-1,1]:
			var edge := elbow+w*side-UP*0.23
			_face(top,elbow,edge,edge,green)
			_face(edge,elbow,top,top,green)
			_face(elbow,end,edge,edge,green)
			_face(edge,end,elbow,elbow,green)

func _bed(p: Vector3,w: float,d: float) -> void:
	_box(p+UP*0.26,Vector3(w,0.49,d),PAVERS)
	_box(p+UP*0.53,Vector3(w+0.11,0.14,d+0.11),PAVING)
	_box(p+UP*0.61,Vector3(w-0.19,0.07,d-0.19),IRON)
	for i in ceili(w*d*1.2):
		var pt := p+UP*0.58+X*_rng.randf_range(-0.41,0.41)*w+Z*_rng.randf_range(-0.41,0.41)*d
		_garden.plant("bush",pt,_rng.randf_range(0.51,1.03))
		if i%2:
			_garden.plant("yellow" if i%4==1 else "white",pt+UP*0.33,0.54)

func _lamp(p: Vector3,vintage: bool) -> void:
	_tube(p,0.22,0.14,0.69,METAL,7)
	_tube(p+UP*0.63,0.082,0.062,3.62,METAL,7)
	var q := p+UP*4.24
	if vintage:
		_tube(q,0.11,0.214,0.43,LIT,7)
		_tube(q+UP*0.43,0.23,0.06,0.21,METAL,7)
	else:
		_tube(q,0.136,0.245,0.27,LIT,7)
		_tube(q+UP*0.27,0.48,0.11,0.13,METAL,9)

func _signal(x: float) -> void:
	var base := Vector3(x,1.6,252.77)
	_tube(base,0.117,0.079,5.6,METAL)
	_box(base+UP*4.44,Vector3(0.45,1.6,0.43),METAL)
	for side: int in [-1,1]:
		for j in 3:
			var at := base+UP*(4.94-j*0.47)+X*side*0.23
			_box(at,Vector3(0.047,0.284,0.284),Color("#e64133") if j==0 else GLASS)
			_box(at+UP*0.16+X*side*0.067,Vector3(0.18,0.059,0.31),METAL)
	_box(base+UP*3.34,Vector3(0.55,0.52,0.55),METAL)
	_box(base+UP*3.34-X*0.29,Vector3(0.08,0.23,0.16),Color("#ed6428"))

func _jefferson() -> void:
	# Rail slots and trolley wire begin outside the old fishing basin.
	for z: float in [255.5,259.5]:
		_beam(Vector3(830,7.67,z),Vector3(1030,7.67,z),0.031,METAL)
		for side: int in [-1,1]:
			var rail := z+side*0.71
			_span(830,1030,rail-0.107,rail+0.107,1.546,METAL)
			_span(830,1030,rail-0.038,rail+0.04,1.554,STEEL)
	for i in 12:
		var p := Vector3(834+17.1*i,1.53,261.32)
		_tube(p,0.127,0.073,7.35,METAL,7)
		_beam(p+UP*6.21,p+UP*6.21-Z*6.47,0.061,METAL)
		_beam(p+UP*7.24,p+UP*6.21-Z*5.6,0.038,METAL)
	_span(830,1030,262.69,262.81,1.544,STRIPE)
	_span(997,1030,253.24,255.12,1.546,Color("#6ca98a"))
	_span(997,1030,255.07,255.21,1.57,WHITE)
	for i in 41:
		_span(778+6.2*i,780.1+6.2*i,265.14,265.25,1.542,WHITE)
	for z in [253.0,268.0]:
		_box(Vector3(901.5,1.565,z),Vector3(257,0.152,0.24),PAVING)
	for x in [791,828,879,925,993]:
		_signal(x-2.67)
		for j in 12:
			_span(x-2.25,x+2.25,253.65+j*1.2,254.19+j*1.2,1.565,WHITE)
		_span(x-2.25,x+2.25,252.12,252.77,1.62,STRIPE)
		_box(Vector3(x-5.11,1.67,253),Vector3(4.68,0.11,0.262),RED)
	for i in 76:
		var x := 774+2.0*i
		_span(x,x+0.021,246.1,253,1.607,PAVERS)
	for z in [247.33,249.1,251.01,252.87]:
		_span(773,926,z,z+0.022,1.608,PAVERS)
	for i in 23:
		var x := 780+6.42*i
		if absf(x-788)<1 or absf(x-825)<1:
			continue
		var p := Vector3(x,1.6,252.81)
		if i%2 or i<9:
			_lamp(p,false)
		else:
			_garden.plant("tree",p,_rng.randf_range(5.84,8.61))
			_tile(p+UP*0.017,X*0.58,-Z*0.56,TIMBER)
	for x in [797,807,815]:
		_bed(Vector3(x,1.6,246.74),5.62,1.21)
	for x in [803,804,805]:
		var p := Vector3(x,1.6,246.91)
		_beam(p,p+UP*0.82,0.05,STEEL)
		_beam(p-Z*0.99,p+UP*0.82-Z*0.99,0.05,STEEL)
		_beam(p+UP*0.82,p+UP*0.82-Z*0.99,0.05,STEEL)
	# White railing and mooring posts at the opening between warehouses.
	_rail(Vector3(831,1.6,246.96),Vector3(849,1.6,246.96),WHITE,false)
	_box(Vector3(840,1.74,252.88),Vector3(18,0.45,0.44),PAVERS)
	for i in 8:
		var p := Vector3(829+i*3.21,0.37,225)
		_box(p,Vector3(0.63,0.28,29.8),PAVERS)
		for z in [211,223,236]:
			_tube(Vector3(p.x,-0.35,z),0.17,0.14,3.02,TIMBER,6)
			_tube(Vector3(p.x,2.67,z),0.19,0.04,0.29,WHITE,6)
		if i%3:
			_tube(p,0.105,0.04,_rng.randf_range(9.4,15),STEEL,6)
	# Open paved apron and twin shelters at the ferry landside.
	_box(Vector3(911,1.34,220),Vector3(25,0.49,40.16),PAVERS)
	for z in [201,215,229]:
		for side: int in [-1,1]:
			_box(Vector3(911+side*12,0.49,z),Vector3(0.63,1.94,0.63),IRON)
	for x in [903,918]:
		_box(Vector3(x,4.4,231.1),Vector3(5.41,5.67,3.83),PAVING)
		_box(Vector3(x,7.27,231.1),Vector3(5.99,0.41,4.17),WHITE)
		_box(Vector3(x,4.3,233.06),Vector3(2.61,5.27,0.15),GLASS)
		_gable(Vector3(x,7.38,231.1),6.18,4.49,1.23,METAL)
	_rail(Vector3(899,1.6,246.7),Vector3(916,1.6,246.7),TIMBER,true)
	for i in 15:
		var p := Vector3(784+i*9.3,1.59,269.53)
		_garden.plant("tree",p,_rng.randf_range(6.1,8.86))

# A gable facing positive local Z. The ridgeline runs toward the harbor.
func _gable(p: Vector3,width: float,depth: float,rise: float,tint: Color) -> void:
	var ridge := p+UP*rise
	var side := Z*depth*0.5
	for s: int in [-1,1]:
		var a := p+X*width*s*0.5
		_face(a-side*s,ridge-side*s,ridge+side*s,a+side*s,tint)
		_face(p+side*s-X*width*0.5*s,p+side*s+X*width*0.5*s,ridge+side*s,ridge+side*s,WHITE)
		_beam(a+side,ridge+side,0.15,tint)

func _shops() -> void:
	# Jefferson's fish markets, striped awnings and bakery terraces.
	var captions := ["SEAFOOD","SOUVENIRS","FISH MARKET","CHOWDER","FISH & CHIPS","CRAB","BAKERY","COFFEE","GIFTS"]
	var fronts := [779.4,788,799.7,810.4,822.4,854,864,875.8,887]
	for i in fronts.size():
		var w := 8.48 if i<2 else 9.97
		var tint: Color = [WHITE,WHITE,WHITE,PAVING,BRICK,PAVING,BRICK,WHITE,TIMBER][i]
		_shop(Vector3(fronts[i],1.6,244.64 if i in [2,3,4] else 246.11),0,w,tint,SIGNS[i%6],captions[i],i%4)
	for x in [858,862,874,886]:
		var p := Vector3(x,1.61,246.94)
		_tube(p,0.096,0.096,0.73,IRON,5)
		_tube(p+UP*0.72,0.58,0.58,0.064,TIMBER,9)
		for s in [-1,1]:
			_box(p+X*s*0.88+UP*0.23,Vector3(0.51,0.49,0.5),IRON)
	for wall in [[774.99,241.3],[849.01,241.3],[891.99,241.3]]:
		for level in [3.41,7.34]:
			for k in 3:
				var p := Vector3(wall[0],level,wall[1]+(k-1)*2.64)
				_box(p,Vector3(0.24,2.06,1.51),NAVY)
				_box(p,Vector3(0.29,0.098,1.51),WHITE)
				_box(p,Vector3(0.29,2.06,0.081),WHITE)
				_box(p-UP*1.02,Vector3(0.39,0.13,1.86),PAVING)
	_at(774.9,241.3,-PI/2)
	_box(UP*5.43,Vector3(8.17,0.95,0.18),NAVY)
	_sign("HYDE STREET PIER",UP*5.43+Z*0.11,0.009,WHITE)
	_at(0,0)
	# A red crab inside the old round Wharf sign at the entrance to the basin.
	_at(847.58,246.48,-PI/2)
	_tube(UP*1.6,0.108,0.083,3.83,NAVY,8)
	var badge := UP*6.36
	for j in 20:
		var a := X.rotated(Z,j*TAU/20)
		var b := X.rotated(Z,(j+1)*TAU/20)
		_face(badge,badge+a*1.48,badge+b*1.48,badge+b*1.48,NAVY)
		_face(badge,badge+b*1.48,badge+a*1.48,badge+a*1.48,WHITE)
		_beam(badge+a*1.47,badge+b*1.47,0.11,GOLD)
		var crab := badge+Z*0.11
		var radii := Vector3(0.53,0.32,0)
		_face(crab,crab+a*radii,crab+b*radii,crab+b*radii,Color("#fa5b35"))
	for s: int in [-1,1]:
		for j in 4:
			var joint := badge+Z*0.11+X*0.69*s+UP*(j*0.2-0.41)
			_beam(badge+Z*0.11,joint,0.079,RED)
			_beam(joint,joint+X*0.164*s+UP*(-0.09 if j<3 else 0.21),0.087,RED)
		_box(badge+Vector3(s*0.88,0.442,0.11),Vector3(0.25,0.19,0.11),RED)
	_sign("FISHERMAN’S",badge+UP*0.81+Z*0.095,0.0037,WHITE)
	_sign("WHARF",badge-UP*0.87+Z*0.095,0.0051,WHITE)
	_at(0,0)
	_batch(180)
	for i in 12:
		var x := 792+i*11.32
		var p := Vector3(x,1.61,273)
		var tint: Color = BRICK if i<4 else [RED,WHITE,PLANK,TIMBER,CONCRETE][i%5]
		var caption: String = {4:"EAT CRAB",8:"SOURDOUGH",10:"MUSEUM"}.get(i,"")
		_shop(p,PI,11.23,tint,SIGNS[(i+1)%6],caption,3 if i<4 else i%3)
	for i in 6:
		var x := 931+i*17
		_box(Vector3(x,8,282),Vector3(16.87,13.42,23),PAVERS)
		for j in 4:
			_box(Vector3(x,3.49+j*3.12,270.45),Vector3(16.93,2.46,0.23),GLASS)
		for j in 3:
			_box(Vector3(x+(j-1)*6.98,8,270.2),Vector3(0.67,13.5,0.62),CONCRETE)
		_garden.plant("tree",Vector3(x-5.6,1.59,268.97),6.65+1.3*sin(i))
		_bed(Vector3(x+3.23,1.6,269.16),5.85,1.37)
	# Elevated footbridge from the pier entrance to the parking structure.
	var deck := Vector3(949.63,9.26,254.81)
	_box(deck,Vector3(3.48,0.71,31.79),TIMBER)
	for side: int in [-1,1]:
		var edge := deck+X*1.67*side+UP*0.35
		_rail(edge-Z*15.75,edge+Z*15.75,TIMBER,false)
		for i in 40:
			_box(edge+UP*0.51+Z*(i-19.5)*0.8,Vector3(0.1,1.09,0.12),TIMBER)
		for z in [243.05,252.68,268.72]:
			var pillar := Vector3(edge.x,1.6,z)
			_box(pillar+UP*3.73,Vector3(0.38,7.5,0.38),IRON)
			_beam(pillar+UP*5.26,pillar+UP*7.41+Z*2.4,0.28,WOOD)
			_beam(pillar+UP*5.26,pillar+UP*7.41-Z*2.4,0.28,WOOD)

func _shop(p: Vector3,angle: float,w: float,paint: Color,trim: Color,caption: String,style: int) -> void:
	_at(p.x,p.z,angle)
	var depth := 6.87 if p.z<240 else 10.24
	var h := 10.71 if style==3 else 7.49
	var base := UP*p.y
	var center := base-Z*depth*0.5
	_box(center+UP*(h*0.5),Vector3(w,h,depth),paint)
	if p.z<260:
		_wall(center+UP*(h*0.5),Vector3(w,h,depth+0.4))
	_box(center+UP*h,Vector3(w+0.17,0.23,depth+0.35),WHITE)
	if style==0:
		_gable(center+UP*h,w+0.41,depth+0.53,1.88,METAL)
	for i in 3:
		var pos := base+X*(i-1)*w*0.311
		var pane := pos+UP*1.56+Z*0.042
		var width := w*0.27
		_box(pane,Vector3(width,2.73,0.12),trim)
		var glazing := GLASS if i==1 else GLASS.lerp(STEEL,0.12*(style%3))
		_box(pane+Z*0.09,Vector3(width-0.2,2.46,0.08),glazing)
		_box(pane+Z*0.14,Vector3(0.088,2.54,0.08),WHITE)
		_box(pane+Z*0.14+UP*0.69,Vector3(width,0.075,0.09),WHITE)
		if i!=1 and caption!="":
			_box(pos+Vector3(0,0.74,0.19),Vector3(width,0.35,0.29),trim)
			for j in 4:
				var color: Color = [STRIPE,WHITE,MAROON,SKY,STEEL][(i+j+int(p.x))%5]
				var item := pos+Vector3((j-1.5)*0.19*width,0.923,0.18)
				if int(p.x)%2:
					_tube(item,0.124,0.173,_rng.randf_range(0.17,0.47),color,6)
				else:
					var height := _rng.randf_range(0.24,0.69)
					_box(item+UP*height*0.5,Vector3(width*0.14,height,0.16),color)
		elif i==1:
			_box(pane+Vector3(0.12,-0.29,0.186),Vector3(0.063,0.61,0.069),GOLD)
		for j in (2 if style==3 else 1):
			var at := pos+UP*(5.54+3.32*j)+Z*0.046
			_box(at,Vector3(width*0.73,2.09,0.112),WHITE)
			_box(at+Z*0.086,Vector3(width*0.73-0.18,1.87,0.077),GLASS)
			_box(at+Z*0.14,Vector3(0.06,1.97,0.051),WHITE)
			_box(at+Z*0.14,Vector3(width*0.73,0.081,0.051),WHITE)
			_box(at-UP*1.05,Vector3(width*0.73+0.14,0.14,0.36),PAVING)
	if style<3:
		var pitch := Basis(X,0.36)
		_box(base+Vector3(0,3.42,0.92),Vector3(w*0.94,0.107,2.08),trim,pitch)
		_box(base+Vector3(0,2.86,1.91),Vector3(w*0.94,0.48,0.13),trim)
		if style==0:
			for i in 9:
				_box(base+Vector3((i-4)*w*0.104,3.48,0.92),Vector3(w*0.045,0.027,2.09),WHITE,pitch)
	if caption!="":
		if style==3:
			_box(base+Vector3(0,4.04,0.23),Vector3(w*0.83,0.75,0.38),trim)
			_sign(caption,base+Vector3(0,4.04,0.44),0.0077,LIT)
		else:
			_sign(caption,base+Vector3(0,2.86,2.005),0.006,LIT)
	_at(0,0)

func _deck() -> void:
	_span(939,946,164,240,1.598,PAVERS)
	_span(939,946,154,164,1.6,PLANK)
	_span(946,971,154,240,1.6,PLANK)
	# Long planks and staggered butt joints on the interior promenade.
	for i in 334:
		var z := 154+0.257*i
		var x := 939.0 if z<164 else 946.0
		_span(x,971,z,z+0.013,1.605,TIMBER)
		for j in 3:
			var seam := 946.4+j*7.55+fmod(i*2.34,7.5)
			_span(seam,seam+0.017,z,z+0.253,1.606,TIMBER)
	_rail(Vector3(939.23,1.6,154.31),Vector3(939.23,1.6,172.45),TIMBER,true)
	_rail(Vector3(939.23,1.6,172.45),Vector3(939.23,1.6,182.14),STEEL,false)
	_rail(Vector3(939.23,1.6,182.14),Vector3(939.23,1.6,240),TIMBER,true)
	_rail(Vector3(939.23,1.6,154.31),Vector3(970.71,1.6,154.31),TIMBER,true)
	_rail(Vector3(970.71,1.6,154.31),Vector3(970.71,1.6,240),TIMBER,true)
	# The cantilevered dining room and its wooden braces project over the west walk.
	_shop(Vector3(946.12,1.6,215),-PI/2,26.74,WHITE,MAROON,"",0)
	_box(Vector3(943.21,7.42,213.2),Vector3(6.66,3.22,15.1),WHITE)
	_box(Vector3(943.21,9.14,213.2),Vector3(7.26,0.33,15.86),IRON)
	_box(Vector3(943.21,5.88,213.2),Vector3(7.04,0.37,15.77),MAROON)
	for i in 5:
		var p := Vector3(939.81,1.6,206.03+i*3.51)
		_box(p+UP*2.11,Vector3(0.23,4.22,0.23),TIMBER)
		_beam(p+UP*2.82,p+UP*4.09+X*1.59,0.134,TIMBER)
		_box(p+Vector3(0.055,5.91,0),Vector3(0.078,1.89,2.44),GLASS)
		_box(p+Vector3(0,5.91,0),Vector3(0.068,1.95,0.096),WHITE)
	for z in [205.52,220.84]:
		_box(Vector3(943.1,7.52,z),Vector3(4.65,1.71,0.12),GLASS)
		for i in 4:
			_box(Vector3(941.76+i*0.95,7.52,z),Vector3(0.088,1.84,0.18),WHITE)
	_shop(Vector3(946.31,1.6,192.53),-PI/2,17.56,PLANK,NAVY,"",1)
	_box(Vector3(942.43,6.18,168.2),Vector3(6.51,0.55,9.03),TIMBER)
	for x in [939.67,945.33]:
		_rail(Vector3(x,6.45,163.8),Vector3(x,6.45,172.57),TIMBER,false)
		for z in [164.1,168.2,172.3]:
			if x>940 and z<165:
				continue
			var p := Vector3(x,1.6,z)
			_box(p+UP*2.2,Vector3(0.23,4.43,0.23),TIMBER)
			_beam(p+UP*2.82,p+UP*4.33+X*(1.78 if x<940 else -1.78),0.17,WOOD)
	for z in [163.81,172.55]:
		_rail(Vector3(939.67,6.45,z),Vector3(945.33,6.45,z),TIMBER,false)
	_box(Vector3(942.45,6.25,172.79),Vector3(4.16,0.71,0.27),NAVY)
	_sign("SEA LIONS",Vector3(942.45,6.25,172.96),0.0076,LIT)
	for x in [943.1,950.2,962.1,969.42]:
		_lamp(Vector3(x,1.6,154.85),true)
	_bench(Vector3(967.4,1.6,155.06),0)
	_bench(Vector3(966.74,1.6,160.33),-PI/2)
	# Breakwater and marina fingers leave open water to the west.
	_box(Vector3(904,0.43,191),Vector3(3,1.31,78),TIMBER)
	_box(Vector3(915,0.67,152.4),Vector3(25,1.31,2.1),PAVERS)
	for i in 26:
		var p := Vector3(905.69,0.36,152.5+3*i)
		_box(p,Vector3(0.58,1.81,0.53),IRON)
	for i in 9:
		var x := 907+i*3.77
		_box(Vector3(x,0.46,216),Vector3(0.68,0.26,26),PLANK)
		for z in [203.4,216.7,228]:
			_tube(Vector3(x,-0.45,z),0.164,0.16,3.13,IRON,6)
			_tube(Vector3(x,2.65,z),0.177,0.048,0.44,WHITE,6)
	_box(Vector3(922,0.46,202.58),Vector3(31,0.26,0.87),PLANK)
	# Narrow ticket shack and the western entrance.
	_shop(Vector3(949.21,1.6,239.39),0,9.11,Color("#dfc487"),NAVY,"TICKETS",0)
	_at(944.58,235.99,-PI/2)
	_box(UP*7.32,Vector3(5.67,1.29,0.23),NAVY)
	_sign("PIER 39",UP*7.32+Z*0.14,0.0128,WHITE)
	for i in 3:
		var opening := Vector3((i-1)*1.89,3.86,0)
		_box(opening,Vector3(1.65,2.42,0.21),WHITE)
		_box(opening+Z*0.1,Vector3(1.44,2.24,0.087),GLASS)
		_box(opening+Z*0.17+UP*0.39,Vector3(1.49,0.078,0.094),WHITE)
	_box(UP*2.63,Vector3(5.87,0.22,0.87),NAVY)
	_at(0,0)
	_at(947.83,247.91,-PI/2)
	_box(UP*9.47,Vector3(4.27,1.24,0.19),NAVY)
	_sign("PARKING",UP*9.47+Z*0.107,0.0084,LIT)
	_at(0,0)
	_bed(Vector3(933.21,1.6,242.26),8.61,3.27)
	for x in [931,935]:
		_palm(Vector3(x,1.6,242),_rng.randf_range(4.77,6.21))
	for z in [234,224,195,183]:
		_lamp(Vector3(939.55,1.6,z),true)

func _rafts() -> void:
	# The floating platforms fan out toward the breakwater.
	for ix in 4:
		for iz in 5:
			if (ix+2*iz)%6==3:
				continue
			var x := 934.66-ix*5.97+_rng.randf_range(-0.25,0.21)
			var z := 167.81+iz*4.58+_rng.randf_range(-0.41,0.31)
			var color := PLANK.darkened(_rng.randf_range(0.02,0.27))
			_at(x,z,_rng.randf_range(-0.069,0.069))
			_box(UP*0.17,Vector3(5.17,0.39,3.83),TIMBER)
			_box(UP*0.41,Vector3(5.44,0.17,4),color)
			for j in 16:
				_tile(Vector3(0,0.501,-1.91+0.25*j),X*2.71,-Z*0.013,IRON)
			_box(Vector3(2.49,1.34,1.77),Vector3(0.24,3.02,0.24),IRON)
			_at(0,0)
			var count := _rng.randi_range(1,4)
			for j in count:
				var p := Vector3(x+(j%2-0.5)*2.36,0.51,z+(floori(j*0.5)-0.5)*1.76)
				var angle := _rng.randf_range(-1.29,1.29)+PI*(j%2)
				_sea_lion(p,angle,_rng.randf_range(0.71,1.2),_rng.randf()<0.33)
	_at(0,0)

func _sea_lion(p: Vector3,angle: float,scale_by: float,upright: bool) -> void:
	# Each ring narrows toward the hind flippers. Raised chests give the rookery
	# an irregular silhouette, with a few resting animals curled beside them.
	_frame = Transform3D(Basis(UP,angle).scaled(Vector3.ONE*scale_by),p)
	var coat := Color("#362825").lerp(Color("#8b6847"),_rng.randf())
	var rise := 0.41 if upright else 0.0
	var profile := [
		Vector3(-0.96,0.063,0.032),Vector3(-0.61,0.158,0.163),
		Vector3(-0.16,0.29,0.304),Vector3(0.23,0.329,0.372),
		Vector3(0.45,0.33+rise*0.44,0.26),Vector3(0.54,0.39+rise,0.211),
		Vector3(0.71,0.434+rise,0.199),Vector3(0.91,0.427+rise,0.123),
		Vector3(1.031,0.424+rise,0.048)
	]
	var prev := PackedVector3Array()
	for ring: Vector3 in profile:
		var row := PackedVector3Array()
		for i in 8:
			var a := i*TAU/8
			row.append(Vector3(ring.x,ring.y+ring.z*0.92*cos(a),ring.z*sin(a)))
		if not prev.is_empty():
			for i in 8:
				var next := (i+1)%8
				_face(prev[i],prev[next],row[next],row[i],coat)
		prev = row
	for s: int in [-1,1]:
		_beam(Vector3(0.23,0.21,0.26*s),Vector3(-0.13,0.055,0.52*s),0.16,coat.darkened(0.15),0.074)
		_beam(Vector3(-0.64,0.081,0),Vector3(-1.014,0.033,0.22*s),0.14,coat,0.057)
		_box(Vector3(0.763,0.497+rise,s*0.164),Vector3(0.056,0.057,0.047),METAL.darkened(0.64))
	_box(Vector3(1.022,0.442+rise,0),Vector3(0.06,0.095,0.108),IRON.darkened(0.51))

func _arcade() -> void:
	_california_mural()
	var west := ["PLAYLAND","CANDY","BAY GIFTS","SOUVENIRS","THE PIER"]
	var east := ["ICE CREAM","TOYS","CHOCOLATE","BAY CAFE","FISH & CHIPS"]
	for i in 5:
		var z := 191.23+i*9.36
		_shop(Vector3(953.46,1.6,z),PI/2,9.26,[NAVY,WHITE,BRICK,MAROON,PAVING][i],SIGNS[(i+1)%6],west[i],i%3)
		_shop(Vector3(962.8,1.6,z),-PI/2,9.26,[WHITE,TIMBER,PLANK,WHITE,BRICK][i],SIGNS[(i+2)%6],east[i],(i+2)%3)
	_batch(124)
	# Catwalks and diagonal braces above the inner boardwalk.
	for z in [191.1,208.6,225.63]:
		var p := Vector3(958,6.37,z)
		_box(p,Vector3(10.72,0.49,3.15),TIMBER)
		for side: int in [-1,1]:
			var edge := p+Z*1.48*side+UP*0.2
			_rail(edge-X*5.28,edge+X*5.28,TIMBER,false)
			for i in 38:
				_box(edge+Vector3(i*0.274-5.07,0.55,0),Vector3(0.073,1.04,0.071),TIMBER)
			for sign_x: int in [-1,1]:
				var pillar := edge+X*3.66*sign_x
				_box(pillar-UP*2.47,Vector3(0.23,5.04,0.23),TIMBER)
				_beam(pillar-UP*1.67,pillar-UP*0.46-X*1.29*sign_x,0.17,TIMBER)
			_box(edge-UP*0.35,Vector3(11.08,0.34,0.28),IRON)
		for i in 8:
			_box(p+X*(i-3.5)*1.29-UP*0.32,Vector3(0.23,0.27,3.61),TIMBER)
	for z in [186,201,215,232]:
		var a := Vector3(953.62,7.91,z)
		var b := Vector3(962.69,7.91,z)
		var low := (a+b)*0.5-UP*0.76
		_beam(a,low,0.029,IRON)
		_beam(low,b,0.029,IRON)
		for i in 15:
			var t := i/14.0
			_box(a.lerp(b,t)-UP*(0.126+minf(t,1-t)*1.52),Vector3(0.104,0.185,0.104),LIT)
	for z in [188,202,214,231]:
		var p := Vector3(954.27,1.6,z)
		_tube(p,0.47,0.54,0.87,TIMBER,10)
		for y in [0.14,0.69]:
			_tube(p+UP*y,0.541,0.542,0.075,STEEL,10)
		_garden.plant("bush",p+UP*0.86,0.98)
		_garden.plant("white",p+UP*1.1,0.59)
		_pennant(Vector3(961.36,1.6,z))
	for z in [198,220]:
		var p := Vector3(961.74,1.6,z)
		_bench(p,-PI/2)
		_bench(p+Z*2.26,-PI/2)
	_board(Vector3(954.91,1.6,236),0.54,"Pier 39",1.43)

func _california_mural() -> void:
	# Sunset colors and two silhouettes on the wall beside the carousel.
	_at(966.23,186.57,PI)
	var base := UP*1.79
	var colors := [NAVY,SKY,Color("#5eb5c5"),Color("#f9cf92"),Color("#f4ab88"),Color("#ce7492"),Color("#8e668f")]
	_box(base+UP*2.67,Vector3(6.67,5.49,0.07),WHITE)
	for i in 7:
		_tile(base+UP*(0.41+i*0.75)+Z*0.046,X*3.23,UP*0.381,colors[i])
	var sun := base+Vector3(1.5,2.31,0.057)
	for i in 14:
		var a := sun+X.rotated(Z,i*PI/14)*1.19
		var b := sun+X.rotated(Z,(i+1)*PI/14)*1.19
		_face(sun,a,b,b,GOLD)
	for i in 11:
		var stripe := base+Vector3(1.5+0.22*sin(i*8.65),2.16-i*0.17,0.061)
		_tile(stripe,X*(0.83-0.051*i),UP*0.049,Color("#ffe6a5"))
	for j in 2:
		var foot := base+Vector3(-2.72+0.56*j,0.09,0.065)
		var top := foot+Vector3(0.64+0.24*j,3.93-1.46*j,0)
		_beam(foot,top,0.11,GLASS)
		for i in 8:
			var d := X.rotated(Z,i*TAU/8)
			var elbow := top+d*0.64
			var tip := top+d*1.12-UP*0.42
			_face(top,elbow,tip,tip,GLASS)
			_face(top,tip,elbow,elbow,GLASS)
	_sign("California",base+Vector3(0.41,4.2,0.119),0.0125,WHITE)
	_sign("PIER 39",base+Vector3(0,0.42,0.121),0.004,WHITE)
	for i in 3:
		var window := base+Vector3(1.88*(i-1),6.33,0.074)
		_box(window,Vector3(1.44,1.37,0.086),GLASS)
		_box(window+Z*0.065,Vector3(0.072,1.43,0.095),WHITE)
		_box(window+Z*0.065,Vector3(1.46,0.083,0.098),WHITE)
	_at(949.74,183.7,PI)
	_box(UP*5.19,Vector3(6.33,5.14,0.18),NAVY)
	_sign("BAY ARCADE",UP*6.62+Z*0.114,0.0102,WHITE)
	for i in 9:
		var p := Vector3((i-4)*0.66,4.13,0.105)
		for j in 3:
			_tile(p+UP*(sin(i*0.86+j*0.5)*0.54+j*0.49),X*0.34,UP*0.17,colors[j+1])
	_at(0,0)

func _pennant(p: Vector3) -> void:
	_lamp(p,true)
	for side: int in [-1,1]:
		var base := p+UP*3.66+X*0.48*side
		_box(base,Vector3(0.78,1.19,0.076),NAVY)
		_box(base+UP*0.61,Vector3(1.05,0.066,0.07),STEEL)
		_at(base.x,base.z,PI)
		_sign("PIER\n39",UP*base.y+Z*0.057,0.0036,WHITE)
		_at(0,0)

func _carousel() -> void:
	var p := Vector3(955.36,1.6,172.14)
	_tube(p,5.21,5.21,0.35,MAROON,32)
	_tube(p+UP*0.35,5.24,5.24,0.153,GOLD,32)
	_tube(p+UP*0.5,5.18,5.18,0.108,TIMBER,32)
	_tube(p+UP*0.52,2.18,2.18,4.46,MAROON,16)
	_tube(p+UP*4.41,5.44,5.44,0.77,GOLD,32)
	_tube(p+UP*4.29,5.51,5.51,0.163,MAROON,32)
	_canopy(p+UP*5.16,5.71,2.19,2.41,32)
	_tube(p+UP*7.5,2.17,2.17,0.42,SKY,20)
	_canopy(p+UP*7.91,2.28,0.19,2.85,20)
	_tube(p+UP*10.71,0.32,0.065,0.59,MAROON,7)
	for i in 16:
		var a := i*TAU/16
		var dir := X.rotated(UP,a)
		var p1 := p+UP*4.43+dir*5.38
		_box(p1+UP*0.36,Vector3(2.03,0.52,0.15),NAVY,Basis(UP,a-PI*0.5))
		for j in 5:
			var bulb := p1+dir*0.108+dir.cross(UP)*(j-2)*0.415
			_box(bulb+UP*(0.23+0.17*cos((j-2)*0.74)),Vector3(0.135,0.135,0.135),LIT)
		var pole := p+dir*4.24
		_tube(pole+UP*0.61,0.047,0.047,3.85,GOLD,6)
		_frame = Transform3D(Basis(UP,a+PI*0.5),pole+UP*(1.57+0.39*(i%2)))
		var tint: Color = [WHITE,PLANK,WOOD,WHITE][i%4]
		# Painted horses with bridles, bent legs and gold stirrups.
		_box(Vector3.ZERO,Vector3(1.16,0.41,0.368),tint)
		_beam(Vector3(0.38,0,0),Vector3(0.58,0.61,0),0.293,tint,0.33)
		_beam(Vector3(0.5,0.65,0),Vector3(0.92,0.53,0),0.24,tint,0.25)
		_beam(Vector3(0.23,0.13,0),Vector3(0.47,0.79,0),0.21,IRON,0.17)
		_beam(Vector3(-0.47,0.11,0),Vector3(-0.89,-0.47,0),0.11,TIMBER,0.23)
		_box(Vector3(0,0.17,0),Vector3(0.51,0.23,0.437),SIGNS[i%6])
		for side: int in [-1,1]:
			var front := Vector3(0.36,-0.12,side*0.129)
			var knee := front+Vector3(0.29,-0.21,0)
			_beam(front,knee,0.11,tint)
			_beam(knee,knee+Vector3(-0.12,-0.29,0),0.109,tint)
			_beam(front-X*0.74,front-X*0.89-UP*0.64,0.128,tint)
			_box(Vector3(0.665,0.67,side*0.12),Vector3(0.069,0.054,0.031),IRON)
			_box(Vector3(0,-0.021,0.205*side),Vector3(0.082,0.27,0.08),GOLD)
		_at(0,0)
	var kiosk := Vector3(948.34,1.6,172.53)
	_tube(kiosk,1.64,1.64,0.87,GOLD,10)
	_tube(kiosk+UP*0.87,1.63,1.63,1.78,GLASS,10)
	for i in 10:
		_tube(kiosk+X.rotated(UP,i*TAU/10)*1.62,0.079,0.079,2.72,GOLD,5)
	_tube(kiosk+UP*2.64,1.96,1.96,0.39,MAROON,16)
	_canopy(kiosk+UP*3,2.03,0.19,1.32,16)
	_box(Vector3(955.7,3.43,180.56),Vector3(5.12,3.74,0.38),MAROON)
	_box(Vector3(955.7,3.39,180.77),Vector3(4.33,3.53,0.16),GLASS)
	_box(Vector3(955.7,5.45,180.56),Vector3(5.65,0.67,0.71),NAVY)
	_sign("CAROUSEL",Vector3(955.7,5.45,180.95),0.009,LIT)
	_bench(Vector3(949.53,1.6,180.67),PI)
	_bench(Vector3(949.53,1.6,182.56),PI)
	_bed(Vector3(956.93,1.6,162.91),3.94,1.55)

func _canopy(p: Vector3,r: float,top: float,h: float,panels: int) -> void:
	for i in panels:
		var a := X.rotated(UP,i*TAU/panels)
		var b := X.rotated(UP,(i+1)*TAU/panels)
		var q := p+UP*h
		var color := SKY if i%2 else WHITE
		_face(p+a*r,p+b*r,q+b*top,q+a*top,color)
		_face(p+b*r,p+a*r,q+a*top,q+b*top,color.darkened(0.21))
		_beam(p+a*r,q+a*top,0.063,GOLD)

func _plaza() -> void:
	# Glazed entrance, red guitar outline and the long border of flower beds.
	_shop(Vector3(968.85,1.61,240.74),0,10.51,NAVY,MAROON,"",4)
	_box(Vector3(968.66,5.21,241.12),Vector3(6.58,7.39,0.68),GLASS)
	var center := Vector3(968.64,5.02,241.51)
	var curve := [Vector2(0,-1.8),Vector2(1.14,-1.71),Vector2(1.63,-0.81),
		Vector2(1.47,-0.19),Vector2(0.83,0.44),Vector2(1.14,1.19),
		Vector2(0.83,1.71),Vector2(0.24,1.62),Vector2(0.24,5.89),
		Vector2(0.43,6.04),Vector2(0.43,6.88),Vector2(0,6.91)]
	for side: int in [-1,1]:
		for i in range(1,curve.size()):
			var a: Vector2 = curve[i-1]
			var b: Vector2 = curve[i]
			_beam(center+X*a.x*side+UP*a.y,center+X*b.x*side+UP*b.y,0.227,MAROON)
		_beam(center+X*side*0.11,center+X*side*0.11+UP*6,0.033,GOLD)
	_box(center+Z*0.22,Vector3(1.39,0.71,0.11),GOLD)
	_sign("MUSIC",center+Z*0.29,0.0048,MAROON)
	_pennant(Vector3(955.29,1.6,241.11))
	_palm(Vector3(949.76,1.6,244.64),7.2)
	_bed(Vector3(949.54,1.6,244.68),7.69,2.1)
	for i in 3:
		_bed(Vector3(977.6+5.21*i,1.6,243.11),4.67,2.03)
		_palm(Vector3(977.6+5.21*i,1.6,243.11),_rng.randf_range(4.18,7.14))
	_bed(Vector3(975.1,1.6,252.13),7.92,1.24)
	for i in 5:
		_lamp(Vector3(964+13.71*i,1.6,252.65),true)
		_garden.plant("tree",Vector3(975+11.22*i,1.58,252.85),_rng.randf_range(4.94,6.97))
	# Lawn and raised walkway beside the last row of pilings.
	_span(994,1030,252.62,252.85,1.614,PAVERS)
	_span(995,1016,241,247.18,1.62,LAWN)
	_span(1010,1030,247.5,252.5,1.618,TAR)
	_rail(Vector3(1009,1.6,247.11),Vector3(1029.96,1.6,247.11),TIMBER,true)
	_rail(Vector3(975,1.6,240.12),Vector3(1029.96,1.6,240.12),STEEL,false)
	for x in [992,995,1002,1005]:
		_bench(Vector3(x,1.6,246.79),0)
	for x in [998,1009]:
		_bed(Vector3(x,1.61,243.64),4.81,2.36)
		_palm(Vector3(x,1.64,243.64),4.09)
	_box(Vector3(990.4,2.97,244.12),Vector3(3.31,2.74,2.03),RED)
	_box(Vector3(990.4,3.19,245.18),Vector3(2.75,1.31,0.123),GLASS)
	_box(Vector3(990.4,4.38,244.31),Vector3(3.71,0.28,2.72),MAROON)
	for i in 6:
		_box(Vector3(981+8.33*i,0.47,231),Vector3(0.55,0.31,18.09),TIMBER)
		_tube(Vector3(981+8.33*i,-0.12,222),0.156,0.143,2.09,IRON,7)
