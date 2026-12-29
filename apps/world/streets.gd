extends "res://scenery.gd"
## From the park up to California Street. Follow the points backwards to the bay.
const STEPS := Vector3(743,22,480)
const FORK := Vector3(699,1.6,300)
const POINTS := [
	Vector3(695,1.6,300), Vector3(713,1.6,300), Vector3(735,1.6,300),
	Vector3(738,1.6,301), Vector3(739,1.6,303), Vector3(739,1.6,305),
	Vector3(739,1.9,331), Vector3(739,1.9,341),
	Vector3(739,2.3,367), Vector3(739,2.3,377), Vector3(739,2.8,393),
	Vector3(738,2.8,396), Vector3(735,2.8,398), Vector3(727,2.8,398),
	Vector3(724,2.8,399), Vector3(723,2.8,401), Vector3(723,2.8,411),
	Vector3(723,8.5,438), Vector3(723,14.3,456), Vector3(724,15.1,460),
	Vector3(727,16.5,464), Vector3(734,18.5,467), Vector3(740,20.5,471),
	Vector3(742.5,21.9,475), STEPS, Vector3(743,25.5,488),
	Vector3(743,25.5,490), Vector3(743,29,498), Vector3(743,30,509),
	Vector3(743,31.5,526), Vector3(743,31.5,536),
	Vector3(743,34.5,556), Vector3(743,34.5,566),
	Vector3(743,39,594), Vector3(743,39,604), Vector3(743,40,621),
	Vector3(744,40,623), Vector3(747,40,624), Vector3(754,40,624),
	Vector3(757,40,625), Vector3(758,40,627), Vector3(758,40,637),
	Vector3(758,36,660), Vector3(758,36,670),
	Vector3(758,32,693), Vector3(758,32,703), Vector3(758,32,706)
]
const GRASS := Color("#b5a76c")
const STONE := Color("#c2bcb0")
const CURB := Color("#dfd4c1")
const ASPHALT := Color("#747471")
const BLACK := Color("#2f3235")
const FIRE := Color("#a11921")
const BLUE := Color("#7397b6")
const CREAM := Color("#e2ceac")
const SIDES := [-1.0,1.0]
const AVENUE := 750.5
var plants := preload("res://flora.gd").new()
var colors: Array[Color]
var blocks: Array[Dictionary] = []
var last_pole := Vector3.ZERO

func build(config: Dictionary) -> void:
	_begin(config)
	add_child(plants)
	colors = [CREAM, BLUE, Color("#b6bd9f"), Color("#b99681"), Color("#8f9a9b"),
		Color("#c8bbab"), Color("#c4ccd2"), Color("#dfdaae"), Color("#697075")]
	for paint in _paint:
		colors.append(paint.lerp(WHITE,0.36))
	_path()
	_park()
	_bend()
	_high_stairs()
	_flush()
	# Intersections are level. Each row gives the lower and upper sidewalk ends.
	for block in [[305,331,1.6,1.9],[341,367,1.9,2.3],[377,393,2.3,2.8],
			[411,438,2.8,8.5],[438,456,8.5,14.3],
			[509,526,30,31.5],[536,556,31.5,34.5],[566,594,34.5,39],
			[604,621,39,40],[637,660,40,36],[670,693,36,32],[703,730,32,33]]:
		var center := 731.0 if block[0] < 500 else AVENUE
		_block(center,block[0],block[1],block[2],block[3])
		_flush()
		_silhouette(blocks.back())
	for junction in [[336,1.9],[372,2.3],[406,2.8],[531,31.5],[561,34.5],
			[599,39],[632,40],[665,36],[698,32]]:
		_crossing(731 if junction[0]<500 else AVENUE, junction[0], junction[1])
	_flush()
	_california()
	_background()
	_finish()
	plants.finish()

# Match the 5 m park connection. Reuse each miter for the two adjacent
# collision faces, including the smooth ramp under the stair treads.
func _side(i: int) -> Vector3:
	var p: Vector3 = POINTS[i]
	var before: Vector3 = p - POINTS[maxi(0,i-1)]
	var after: Vector3 = POINTS[mini(i+1,POINTS.size()-1)] - p
	var u := before.cross(UP).normalized()
	var v := after.cross(UP).normalized()
	var normal := (u+v).normalized()
	var width := 2.5 if p.x <= 713 else 2.1
	return normal * width / maxf(maxf(normal.dot(u),normal.dot(v)),0.6)

func _path() -> void:
	for i in POINTS.size()-1:
		var a: Vector3 = POINTS[i]
		var b: Vector3 = POINTS[i+1]
		var u := _side(i)
		var v := _side(i+1)
		_slab(a-u,a+u,b+v,b-v)
		for s: float in SIDES:
			if i == 0 and s < 0:
				# Leave the five meter opening to Aquatic Park.
				_edge(a-u,FORK-u-X*2.5)
				_edge(FORK-u+X*2.5,b-v)
			else:
				_edge(a+s*u,b+s*v)
	var end: Vector3 = POINTS.back()
	var span := _side(POINTS.size()-1)
	var cap := end+Z*1.0
	_slab(end-span,end+span,cap+span,cap-span)
	_edge(cap-span,cap+span)
	for s: float in SIDES:
		_edge(end+span*s,cap+span*s)

func _ground(p: Vector3, width: float, depth: float, color: Color) -> void:
	_tile(p,X*width*0.5,-Z*depth*0.5,color)

func _strip(a: Vector3, b: Vector3, left: float, right: float, color: Color) -> void:
	_face(a+X*left,b+X*left,b+X*right,a+X*right,color)

func _pavement(x: float, z1: float, z2: float, y1: float, y2: float) -> void:
	var a := Vector3(x,y1,z1)
	var b := Vector3(x,y2,z2)
	_strip(a-UP*0.27,b-UP*0.27,695-x,817-x,GRASS)
	_strip(a-UP*0.05,b-UP*0.05,-5.15,5.15,ASPHALT)
	var divisions := ceili((z2-z1)/1.84)
	for s: float in SIDES:
		var off_x := 695-x if s<0 else 817-x
		var rim_a := a+X*off_x-UP*0.27
		var rim_b := b+X*off_x-UP*0.27
		var toe_a := Vector3(rim_a.x+s*26 if z1>410 else rim_a.x,1.2,z1)
		var toe_b := Vector3(toe_a.x,1.2,z2)
		if s<0:
			_face(toe_a,toe_b,rim_b,rim_a,Color("#96915c"))
		else:
			_face(rim_a,rim_b,toe_b,toe_a,Color("#96915c"))
		var tint := Color("#b9775a") if z1 == 377 and s > 0 else STONE
		_strip(a,b,minf(5.12*s,11.7*s),maxf(5.12*s,11.7*s),tint)
		_beam(a+X*5.15*s,b+X*5.15*s,0.22,CURB,0.1)
		_beam(a+X*0.11*s-UP*0.039,b+X*0.11*s-UP*0.039,0.084,STRIPE,0.01)
		for j in [6.48,9.2]:
			var off: Vector3 = X*j*s + UP*0.009
			_beam(a+off,b+off,0.016,METAL,0.006)
		for i in divisions:
			var q := a.lerp(b,float(i)/divisions)+UP*0.009
			var start := q+X*5.31*s
			_beam(start,q+X*11.46*s,0.017,METAL,0.006)
			if i%4==1:
				_box(start+X*0.68*s+UP*0.013,Vector3(0.52,0.018,0.41),METAL,Basis(X,-atan2(y2-y1,z2-z1)))
			if i==0 or i==divisions-1:
				_beam(start-X*0.17*s+UP*0.045,start-X*0.17*s+Z*1.32+UP*((y2-y1)*1.32/(z2-z1)+0.045),0.2,FIRE,0.029)

func _block(x: float, z1: float, z2: float, y1: float, y2: float) -> void:
	_pavement(x,z1,z2,y1,y2)
	var plots := []
	blocks.append({"center":Vector3(x,y1,(z1+z2)*0.5),"plots":plots,"detail":null})
	for s: float in SIDES:
		var front := x + s*11.7
		_wall(Vector3(front+s*6,(y1+y2)*0.5+4,(z1+z2)*0.5),Vector3(12,11,z2-z1))
		var houses := maxi(2,roundi((z2-z1)/8.85))
		var width := (z2-z1)/houses
		if z1 == 411 and s > 0:
			_school(front, z1, z2, y1, y2)
		else:
			for j in houses:
				var z := z1 + (j+0.5)*width
				var y := lerpf(y1,y2,(j+0.5)/houses)
				plots.append({"center":Vector3(front,y,z), "width":width, "side":s,
					"seed":_rng.randi(), "corner":z2==693 and j==houses-1,
					"end":1 if j==houses-1 else -1 if j==0 else 0})
		var verge := x + s*5.54
		if z2 != 693:
			var p := Vector3(verge,lerpf(y1,y2,0.32),lerpf(z1,z2,0.32))
			_tree(p, _rng.randf_range(3.7,5.2))
			if z1==536 and s<0:
				_barricade(p+Vector3(0.13,0.31,1.77))
			if z1 in [341.0,509.0,536.0,604.0]:
				for k in 3:
					plants.plant("bush",p+Vector3(0,0.16,(k-1)*0.47),0.44)
				var pot := p+X*4.82*s
				_box(pot+UP*0.4,Vector3(0.67,0.89,0.71),METAL)
				_tube(pot+UP*0.71,0.07,0.05,0.48,WOOD,5)
				plants.plant("bush",pot+UP*1.4,0.81)
			if z1 == 377 and s > 0:
				for k in 11:
					var leaves := p+Vector3(5.12,0.4+k*0.25,0.2*sin(k))
					plants.plant("bush",leaves,0.57)
					_box(leaves-X*0.31,Vector3(0.24,0.21,0.61),FIRE)
		if z1 >= 509 and s < 0:
			_pole(Vector3(verge,lerpf(y1,y2,0.76),lerpf(z1,z2,0.76)))
		if z2 != 693 and (s > 0 or z1 < 500):
			_tree(Vector3(verge,lerpf(y1,y2,0.79),lerpf(z1,z2,0.79)),4.1)
		if z1 in [341.0,411.0,536.0,604.0]:
			_hydrant(Vector3(verge,y1+0.21,z1+1.05))


# The shell matches the full house in height and color. Only nearby blocks
# allocate individual bay windows, stairs, awnings and fire escapes.
func _build_plots(block: Dictionary, simple: bool) -> MeshInstance3D:
	for plot in block.plots:
		_rng.seed = plot.seed
		_at(plot.center.x,plot.center.z,-plot.side*PI/2)
		_house(plot.center.y,plot.width,plot.side,plot.corner,simple,plot.end)
	_flush()
	return get_child(-1)

func _silhouette(block: Dictionary) -> void:
	block.shell = _build_plots(block,true)

func stream(pos: Vector3) -> void:
	for block in blocks:
		var gap := pos.distance_to(block.center)
		if gap < 150 and not block.detail:
			block.detail = _build_plots(block,false)
			block.shell.hide()
		elif gap > 200 and block.detail:
			block.shell.show()
			block.detail.hide()
			block.detail.queue_free()
			block.detail = null

# Fronts are drawn in local coordinates. The projecting bays carry a row
# of tall sash windows on each floor, with a narrow bevel at either end.
func _house(y: float, w: float, side: float, corner: bool, simple: bool, end: int) -> void:
	var tint := colors[_rng.randi_range(0,colors.size()-1)]
	var floors := _rng.randi_range(2,4)
	var brick := _rng.randf()<0.19
	if corner:
		tint = BLUE if side>0 else CREAM
		floors = 3
		brick = false
	elif brick:
		tint = Color("#a9624a",0.2)
	var trim := WHITE if _rng.randf()<0.68 or corner else Color("#4a5555")
	var base := y+3.55
	var roof := base+floors*3.15
	var dark := tint.darkened(0.31)
	var width := w-0.025
	_box(Vector3(0,(roof+y-4)*0.5,-7),Vector3(width,roof-y+4,14),tint)
	if simple:
		return
	_box(Vector3(0,y-0.14,0.05),Vector3(width,7.12,0.17),dark)
	for h in [base,roof-0.32,roof]:
		_box(Vector3(0,h,0.07),Vector3(w+0.05,0.19,0.61),trim)
	_box(Vector3(0,roof+0.14,-6.95),Vector3(w-0.16,0.19,13.8),METAL)
	for i in 9:
		_box(Vector3((i-4)*w*0.105,roof-0.19,0.33),Vector3(0.17,0.32,0.29),trim)
	var bay := _rng.randf()<0.83 or corner
	for side_bay: float in SIDES:
		var center := X*side_bay*w*0.242
		var half := w*0.187
		var points := [center-X*half,center-X*half*0.68+Z*0.77,
			center+X*half*0.68+Z*0.77,center+X*half]
		if bay:
			for j in 3:
				var a: Vector3 = points[j]
				var b: Vector3 = points[j+1]
				_face(a+UP*base,b+UP*base,b+UP*roof,a+UP*roof,tint)
				for floor_id in floors+1:
					_beam(a+UP*(base+3.15*floor_id),b+UP*(base+3.15*floor_id),0.26,trim,0.155)
			_box(center+UP*base+Z*0.4,Vector3(half*1.5,0.17,0.79),trim)
		for j in floors:
			var level := base+j*3.15+1.52
			var window := center+UP*level+Z*(0.785 if bay else 0.025)
			_sash(window,half*1.24,trim,3)
			if bay:
				for i in [0,2]:
					var a: Vector3 = points[i]
					var b: Vector3 = points[i+1]
					var unit := a.direction_to(b)
					var face := unit.cross(UP)
					_tile((a+b)*0.5+UP*level+face*0.018,unit*0.291,UP*0.94,GLASS)
					_tile((a+b)*0.5+UP*(level+0.16)+face*0.03,unit*0.29,UP*0.035,trim)
	# A few of the flatter fronts have fire escapes.
	if not bay:
		for i in floors:
			var p := UP*(base+i*3.15)+X*w*0.23
			_box(p+Z*0.5,Vector3(w*0.4,0.1,1.13),BLACK)
			_box(p+Z*1.04+UP*1.05,Vector3(w*0.4,0.05,0.05),BLACK)
			for k in range(-6,7):
				_box(p+Vector3(k*w*0.032,0.5,1.04),Vector3(0.038,1.06,0.038),BLACK)
			if i>0:
				_beam(p-X*w*0.16+Z*0.68,p+X*w*0.16+Z*0.68-UP*3.14,0.55,BLACK,0.09)
	if corner:
		var awning := Color("#992b42") if side<0 else Color("#c85b78")
		_box(Vector3(0,y+2.84,0.63),Vector3(w-0.04,0.14,1.15),awning,Basis(X,0.28))
		_box(Vector3(0,y+2.56,1.19),Vector3(w-0.04,0.28,0.09),awning)
		_sash(Vector3(0,y+1.32,0.17),w-0.45,WHITE if side>0 else BLACK,7)
		_corner(y,w,side,awning)
	else:
		if end:
			var old := _frame
			var normal := side * end
			_frame = old * Transform3D(Basis(UP,normal*PI/2),Vector3(normal*w*0.5,0,-7))
			for j in floors:
				for k in 4:
					var p := Vector3((k-1.5)*3.21,base+j*3.15+1.5,0.023)
					_tile(p,X*0.81,UP*1.1,trim)
					_tile(p+Z*0.02,X*0.74,UP*1.02,GLASS)
					_tile(p+Z*0.029+UP*0.31,X*0.78,UP*0.05,trim)
			_box(Vector3(0,base,0),Vector3(14.16,0.19,0.31),trim)
			_box(Vector3(0,roof,0),Vector3(14.22,0.24,0.47),trim)
			_frame = old
		var garage := Vector3(-0.155*w,y+1.24,0.186)
		_box(garage,Vector3(0.52*w,2.77,0.08),trim)
		_tile(garage+Z*0.05,X*(w*0.25),UP*1.28,tint.lightened(0.1))
		for j in 5:
			_tile(garage+Z*0.069+UP*(0.81-j*0.46),X*(0.248*w),UP*0.014,dark)
		for i in 4:
			_tile(garage+Vector3((i-1.5)*0.118*w,1.05,0.069),X*w*0.05,UP*0.127,GLASS)
		var door := Vector3(0.306*w,y+1.63,0.15)
		_box(door,Vector3(1.53,2.65,0.25),trim)
		_tile(door+Z*0.13,X*0.62,UP*1.21,IRON)
		_tile(door+Z*0.146+UP*0.45,X*0.4,UP*0.51,GLASS)
		_box(door+Vector3(0.44,-0.05,0.18),Vector3(0.07,0.18,0.07),STRIPE)
		for j in 3:
			_box(door+Vector3(0,-1.33-0.15*j,0.28+j*0.24),Vector3(1.72,0.18,0.25),STONE)
		for s: float in SIDES:
			_box(door+X*s*0.81+Z*0.3-UP*0.51,Vector3(0.18,2.62,0.2),trim)

func _sash(p: Vector3, width: float, trim: Color, panes: int) -> void:
	var glass := GLASS.lerp(Color("#889793"),_rng.randf_range(0.0,0.7))
	if _rain and _rng.randf()<0.44:
		glass = Color("#dfae6e",0.57)
	_tile(p,X*width*0.50,UP*1.08,trim)
	_tile(p+Z*0.009,X*width*0.47,UP*0.995,glass)
	_tile(p+Z*0.015+UP*0.15,X*width*0.48,UP*0.033,trim)
	for i in range(1,panes):
		_tile(p+Z*0.022+X*width*(i/float(panes)-0.5),X*0.047,UP*1.01,trim)
	_box(p-UP*1.09+Z*0.03,Vector3(width+0.17,0.12,0.23),trim)

func _corner(y: float,w: float,side: float,awning: Color) -> void:
	var old := _frame
	_frame = old * Transform3D(Basis(UP,side*PI/2),Vector3(side*w*0.5,0,-6.94))
	var tint := BLUE if side>0 else CREAM
	_box(Vector3(0,y+2.85,0.49),Vector3(13.8,0.18,1.17),awning,Basis(X,0.28))
	_box(Vector3(0,y+2.56,1.05),Vector3(13.8,0.27,0.09),awning)
	_sash(Vector3(0,y+1.29,0.07),13.4,WHITE if side>0 else BLACK,10)
	for i in 3:
		for j in 3:
			var p := Vector3((j-1)*4.4,y+5.05+i*3.15,0.32)
			_box(p,Vector3(3.65,3.16,0.68),tint)
			_box(p+UP*1.52,Vector3(3.84,0.17,1.02),WHITE)
			_sash(p+Z*0.36,3.14,WHITE,3)
	_frame = old

func _school(x: float,z1: float,z2: float,y1: float,y2: float) -> void:
	_at(x,(z1+z2)/2,-PI/2)
	var width := z2-z1
	_box(Vector3(0,y1+5.5,-10),Vector3(width,14,20),CREAM)
	_box(Vector3(0,y2+2.81,-10),Vector3(width,5.93,20.22),WHITE)
	for i in 11:
		_sash(Vector3((i-5)*2.4,y2+3.12,0.134),1.42,BLACK,2)
	_box(Vector3(0,y2+6.02,-10),Vector3(width+0.42,0.33,20.52),RED)
	_at(x+10,z1,PI)
	for j in 2:
		for i in 7:
			_sash(Vector3((i-3)*2.62,y1+5.13+j*3.6,0.19),1.94,BLACK,3)
	_at(0,0)

func _tree(p: Vector3, size: float) -> void:
	_box(p+UP*0.04,Vector3(0.84,0.11,0.85),IRON)
	_tube(p,0.21,0.12,size*0.76,WOOD,6)
	for s: float in SIDES:
		_beam(p+UP*size*0.38,p+Vector3(s*0.77,size*0.78,s*0.31),0.14,IRON)
		plants.plant("bush",p+Vector3(s*0.55,size*0.85,s*0.29),size*0.315)
	plants.plant("bush",p+UP*size*1.04,size*0.34)

func _hydrant(p: Vector3) -> void:
	_tube(p-UP*0.21,0.18,0.17,0.86,WHITE)
	_tube(p+UP*0.64,0.22,0.04,0.17,BLUE)
	_box(p+UP*0.36,Vector3(0.57,0.16,0.22),WHITE)

func _pole(p: Vector3) -> void:
	if last_pole != Vector3.ZERO:
		for offset in [Vector3(0,7.29,0),Vector3(1,8.94,0),Vector3(-1,8.94,0)]:
			var mid: Vector3 = last_pole.lerp(p,0.5)+offset-UP*0.37
			_beam(last_pole+offset,mid,0.03,BLACK)
			_beam(mid,p+offset,0.03,BLACK)
	last_pole = p
	_tube(p-UP*0.2,0.157,0.112,9.66,IRON,7)
	for h in [7.12,8.73]:
		_box(p+UP*h,Vector3(2.52,0.143,0.147),WOOD)
		for j in [-1,0,1]:
			_tube(p+X*j+UP*h,0.055,0.073,0.23,GLASS,5)


func _park() -> void:
	_ground(Vector3(710,1.56,283),30,46,GRASS)
	_ground(Vector3(707,1.56,358),24,104,GRASS)
	_ground(Vector3(709,1.6,300),28,5,ROAD)
	_directions()
	_ground(Vector3(731,1.6,300),22,10,ASPHALT)
	_ground(Vector3(724.2,1.61,300),3.6,10,STONE)
	for i in 8:
		_ground(Vector3(726.6+i*1.29,1.617,300),0.58,4.65,WHITE)
	_ground(Vector3(739.3,1.61,300),6.5,10,STONE)
	_pavement(731,270,295,1.6,1.6)
	_pavement(731,393,401,2.8,2.8)
	_pavement(AVENUE,621,627,40,40)
	for side: float in SIDES:
		_signal(Vector3(731+5.4*side,1.6,304.3),false)
		_ground(Vector3(731+7.8*side,1.627,302.6),2.35,0.65,STRIPE)
	for i in 5:
		var p := Vector3(705+i*3.65,1.44,288+sin(i*1.4)*3.5)
		_palm(p,6.45+sin(i)*1.4)
		for j in 10:
			plants.plant("bush",p+Vector3(_rng.randf_range(-2.8,2.8),0.03,_rng.randf_range(-2.1,2.1)),_rng.randf_range(0.54,1.3))
	for i in 25:
		plants.plant("grass",Vector3(_rng.randf_range(703,716),1.51,297+_rng.randf_range(-2,0)),0.56)
	for z in [313.0,334.0,368.0]:
		plants.plant("tree",Vector3(702,1.45,z),9.2)
	# The corner building faces the park.
	var corner := Vector3(749,6.5,281)
	_box(corner,Vector3(12,11,18),CREAM)
	for i in 3:
		for k in 3:
			_sash(corner+Vector3((k-1)*3.52,(i-1)*2.99,9.04),2.43,WHITE,3)
	_box(corner+UP*5.57,Vector3(12.61,0.29,18.6),RED)
	_hydrant(Vector3(736.51,1.58,307.1))
	for i in 2:
		var base := Vector3(741.47,1.56,306.39+i*3.84)
		_tube(base,0.245,0.22,3.8,WHITE)
		_tube(base,0.385,0.33,0.21,CURB)
		_tube(base+UP*3.4,0.305,0.38,0.32,CURB)
		var pot := base+Z*1.12
		_tube(pot,0.27,0.41,0.71,IRON)
		plants.plant("bush",pot+UP*0.79,0.58)
	_box(Vector3(742.28,5.36,308.27),Vector3(2.59,0.28,5.61),WHITE)

func _directions() -> void:
	# Read from all three approaches to the junction.
	_at(694.9,295.8,PI/4)
	var trail_green := Color("#16473d")
	_tube(UP*1.48,0.093,0.088,3.55,WOOD,8)
	for i in 3:
		var level := 4.57-i*0.61
		_box(UP*level,Vector3(3.14,0.56,0.20),trail_green)
		_box(UP*(level+0.244),Vector3(3.08,0.024,0.21),WHITE)
		var line: String = ["Golden Gate","Bay Bridge","California St"][i]
		var side := -1.0 if i == 0 else 1.0
		_sign(line,Vector3(-side*0.22,level,0.108),0.00395,WHITE)
		# Build arrows as geometry so they survive font subsetting on the web.
		var tip := Vector3(side*1.26,level,0.118)
		var aim := X.rotated(Z,-PI/4) if i == 2 else X*side
		_beam(tip-aim*0.18,tip+aim*0.18,0.053,STRIPE)
		for turn: float in SIDES:
			_beam(tip+aim*0.18,tip+aim.rotated(Z,PI/2)*0.14*turn,0.058,STRIPE)
	_at(0,0)

func _palm(p: Vector3,h: float) -> void:
	_tube(p,0.29,0.23,h,WOOD,8)
	var tip := p + UP*h
	for i in 16:
		var dir := X.rotated(UP,2.4*i)
		var across := dir.cross(UP)
		var elbow := tip+dir*1.17+UP*0.52*(i%3-1)
		var end := elbow+dir*1.05-UP*(1.0+i%3*0.34)
		var color := Color("#536d38").lightened((i%3)*0.063)
		_face(tip,elbow-across*0.43,end,elbow+across*0.43,color)
		_face(tip,elbow+across*0.43,end,elbow-across*0.43,color.darkened(0.22))
	plants.plant("bush",tip-UP*1.21,1.32)

# Curved hillside road. The outside wall opens to the north over the rooftops.
func _bend() -> void:
	var outer := [Vector2(736.2,456),Vector2(736.8,456.8),Vector2(737.5,458),
		Vector2(740,460.5),Vector2(744.5,462.3),Vector2(749,463.8)]
	for j in outer.size()-1:
		var idx := 18+j
		var a: Vector3 = POINTS[idx]
		var b: Vector3 = POINTS[idx+1]
		var u := _side(idx)/2.1
		var v := _side(idx+1)/2.1
		var c := Vector3(outer[j].x,a.y,outer[j].y)
		var d := Vector3(outer[j+1].x,b.y,outer[j+1].y)
		var left := a + u*4.15
		var right := b + v*4.15
		var start := a-u*2.68
		var stop := b-v*2.68
		_face(start,left,right,stop,STONE)
		_face(c,start,stop,d,Color("#b4ada1"))
		_face(c,d,d-UP*24,c-UP*24,STONE.darkened(0.16))
		_face(left,left-UP*23,right-UP*23,right,CREAM)
		_beam(start,stop,0.13,CURB)
		_beam(c.lerp(start,0.5),d.lerp(stop,0.5),0.093,STRIPE)
		_beam(c+UP*0.27,d+UP*0.27,0.24,METAL,0.54)
		_beam(c+UP,d+UP,0.057,METAL)
		_beam(c+UP*1.49,d+UP*1.49,0.055,METAL)
		for k in 6:
			var post := c.lerp(d,k/6.0)
			_beam(post,post+UP*1.51,0.04,METAL)
			plants.plant("bush",left.lerp(right,k/6.0)-UP*0.22,1.12)
	# Beyond the turn, the road skirts the base of the stairs.
	_face(Vector3(749,21.9,463.8),Vector3(742.5,21.9,475),
		Vector3(793,22.0,475),Vector3(793,22.0,463.8),STONE)
	_box(Vector3(772,10.4,470.1),Vector3(45,22.8,11.3),STONE)
	_beam(Vector3(746.5,21.96,469),Vector3(793,22.06,469),0.1,STRIPE)
	_box(Vector3(771,22.44,464),Vector3(44,0.84,0.36),METAL)
	for i in range(6):
		var base := Vector3(752+i*7,20.9,481)
		_box(base,Vector3(7,14,11.5),colors[i])
		_box(base+UP*7,Vector3(7.17,0.29,11.76),WHITE)
		_at(base.x,475.21,PI)
		_sash(UP*25,4.61,WHITE,4)
		_box(UP*22.98,Vector3(3.6,2.36,0.09),IRON)
		_at(0,0)
	for k in 16:
		plants.plant("bush",Vector3(749+k*1.86,22.53,464.2),1.21)
	var lantern := Vector3(747,21.33,463.54)
	_tube(lantern,0.108,0.08,7.01,METAL)
	for side: float in SIDES:
		var arm := lantern+Vector3(side*2.46,7.84,0)
		_beam(lantern+UP*6.82,arm,0.084,METAL)
		_box(arm,Vector3(0.73,0.16,0.36),WHITE)
	# The hill supports the descending row of homes and stairs.
	_box(Vector3(729,4,457.6),Vector3(60,19,3.8),Color("#9a917e"))
	_box(Vector3(723,10,483.8),Vector3(47,16.4,26.4),GRASS)
	_strip(Vector3(695,13.79,456),Vector3(695,18.17,470.6),0,24.14,GRASS)
	_strip(Vector3(695,12.9,456),Vector3(695,16.12,470.6),24.14,53.6,GRASS)
	_strip(Vector3(695,18.1,470.6),Vector3(695,29.6,509),0,44.8,GRASS)
	_strip(Vector3(695,17.8,475),Vector3(695,29.6,509),51.8,122,GRASS)
	_strip(Vector3(695,13.7,456),Vector3(695,20.9,464.6),54,122,GRASS)
	_strip(Vector3(695,8,456),Vector3(695,17.8,475),0,122,GRASS)
	for z in [462,470,474,483,490]:
		plants.plant("tree",Vector3(707,13+(z-456)*0.25,z),9.7)
	for i in 11:
		var p := Vector3(716+sin(i)*1.52,13.69+i*0.46,457+i*1.61)
		plants.plant("bush",p,2.26)
	for i in 6:
		var p := Vector3(712+cos(i)*5.6,14.3+(i%3)*1.15,461.5+i*1.4)
		plants.plant("tree",p,7.9)

func _high_stairs() -> void:
	for i in range(23,28):
		var a: Vector3 = POINTS[i]
		var b: Vector3 = POINTS[i+1]
		var raised := b.y-a.y>2
		if raised:
			for j in 21:
				var p := a.lerp(b,(j+0.5)/21.0)
				_box(p-UP*0.11,Vector3(4.68,0.21,0.384),STONE)
				_box(p+Vector3(0,0.002,-0.17),Vector3(4.68,0.032,0.063),CURB)
		else:
			_strip(a,b,-2.5,2.5,STONE)
		for s: float in SIDES:
			var start := a+X*2.36*s
			var end := b+X*2.36*s
			_face(start,end,end-UP*15,start-UP*15,STONE)
			_beam(start+UP*1.08,end+UP*1.08,0.088,METAL)
			_beam(start+UP*0.54,end+UP*0.54,0.065,METAL)
			var posts := ceili(start.distance_to(end)/2.03)
			for k in posts:
				var p := start.lerp(end,float(k)/posts)
				_box(p+UP*0.48,Vector3(0.22,1.35,0.21),Color("#716857"))
				if i<27:
					plants.plant("bush",p+X*1.06*s-UP*0.47,_rng.randf_range(1.35,1.78))
					plants.plant("grass",p+X*0.46*s,0.8)
			_box(start+Vector3(5.7*s,-7,2.5),Vector3(10.75,13,6),GRASS)
			if raised:
				_tree(start+X*s*2,5.8)
	for s: float in SIDES:
		var point := Vector3(743+s*8.1,29,504)
		_wall(point,Vector3(10.12,10.53,9.7))
		_box(point,Vector3(10.12,10.53,9.7),IRON if s<0 else STONE)
		_box(point+UP*5.29,Vector3(10.44,0.21,9.94),METAL)
		for i in 25:
			var p := Vector3(743+s*2.66,31.15,499+i*0.415)
			_box(p,Vector3(0.06,2.74,0.06),BLACK)
		_box(Vector3(743+s*2.66,32.46,504),Vector3(0.1,0.104,10.2),BLACK)


func _crossing(x: float,z: float,y: float) -> void:
	_ground(Vector3(756,y-0.043,z),122,10,ASPHALT)
	var paint := STRIPE if z in [336.0,372.0,406.0,632.0] else WHITE
	for side: float in SIDES:
		var mid := Vector3(x+side*(7.5 if x==AVENUE else 8.0),y,z)
		for j in 8:
			_ground(mid+Z*(j-3.5)*1.24,4.55,0.52,paint)
		for d: float in SIDES:
			_ground(mid+Z*d*5.39+UP*0.02,2.02,0.68,STRIPE)
		var pole := Vector3(x+side*5.42,y,z-5.37)
		if z in [336.0,406.0,531.0,599.0,665.0,698.0]:
			_signal(pole, z==698)
		else:
			_stop(pole)
		if z==698:
			_ground(Vector3(x+side*10.7,y,z),0.15,10,WHITE)
		else:
			var reach := x-695 if side<0 else 817-x
			_ground(Vector3(x+(reach+11)*0.5*side,y-0.023,z),reach-11,0.14,STRIPE)
	var across := z-8
	if z==406 or z==632 or z==698:
		for i in 8:
			_ground(Vector3(x+(i-3.5)*1.28,y+0.023,across),0.51,4.49,paint)
		for side: float in SIDES:
			_ground(Vector3(x+side*5.63,y+0.023,across),0.71,2.08,STRIPE)
	else:
		for side: float in SIDES:
			_ground(Vector3(x,y+0.017,z+side*5.72),9.55,0.24,WHITE)

func _barricade(p: Vector3) -> void:
	for side: float in SIDES:
		var top := p+Vector3(0.41*side,1.05,0)
		for sign_z: float in SIDES:
			_beam(top,p+Vector3(0.49*side,-0.09,sign_z*0.27),0.04,WHITE)
	_box(p+UP*0.89,Vector3(0.98,0.23,0.085),WHITE)
	_box(p+UP*0.33,Vector3(0.86,0.15,0.058),STONE)
	for i in 3:
		_box(p+Vector3((i-1)*0.32,0.89,0),Vector3(0.14,0.24,0.09),Color("#d46435"),Basis(Z,-0.56))

func _signal(p: Vector3, tall: bool) -> void:
	_tube(p-UP*0.1,0.115,0.078,7.52 if tall else 4.4,METAL)
	_tube(p,0.168,0.135,0.47,IRON)
	for side: float in SIDES:
		var q := p+Vector3(0.22*side,2.91,0.056*side)
		_box(q,Vector3(0.29,0.91,0.22),BLACK)
		for i in 3:
			var lens := q+Vector3(0,0.285-i*0.285,side*0.128)
			var tint := Color("#86db9a",0.57) if i==2 else IRON
			_box(lens,Vector3(0.17,0.176,0.044),tint)
			_box(lens+Vector3(0,0.1,side*0.056),Vector3(0.21,0.048,0.21),METAL)
	if tall:
		var lamp := p+Vector3(-2,7.92,0)
		_beam(p+UP*7.1,lamp,0.075,METAL)
		_box(lamp,Vector3(0.71,0.123,0.34),IRON)
		_box(lamp-UP*0.067,Vector3(0.52,0.054,0.29),WHITE)

func _stop(p: Vector3) -> void:
	_tube(p,0.045,0.043,2.72,METAL,6)
	var center := p+UP*2.39
	for j in 8:
		var dir := X.rotated(Z,(j+0.5)*PI/4)
		var end := dir.rotated(Z,PI/4)
		_face(center,center+dir*0.46,center+end*0.46,center+end*0.46,WHITE)
		var red := center+Z*0.032
		_face(red,red+dir*0.418,red+end*0.418,red+end*0.418,FIRE)
		_face(center,center+end*0.46,center+dir*0.46,center+dir*0.46,METAL)
	_sign("STOP",center+Z*0.05,0.0033,WHITE)

func _california() -> void:
	# Street blades and cable tracks at the start of the run.
	for side: float in SIDES:
		var p := Vector3(AVENUE+5.42*side,36.55,692.79)
		_box(p,Vector3(2.48,0.61,0.074),Color("#186446"))
		_sign("California" if side>0 else "Larkin",p+Z*0.051,0.0052,WHITE)
		_beam(p+UP*1.4,Vector3(695,37.94,692.6),0.024,BLACK)
		var track := Vector3(756,32.024,698+side*1.84)
		_ground(track,122,1.98,STONE)
		for rail in [-0.74,0,0.74]:
			_ground(track+Z*rail+UP*0.012,122,0.129,BLACK)
			_ground(track+Z*rail+UP*0.017,122,0.052,METAL)
	_ground(Vector3(758,32.078,703.88),1.94,0.67,STRIPE)
	for i in 12:
		_ground(Vector3(755.18+0.08*i,32.058,703.37),0.044,0.61,BLACK)
	# Street alarm box, with a pitched cap and a small inset pull handle.
	var foot := Vector3(755.6,32,704.58)
	_tube(foot,0.107,0.078,1.23,FIRE)
	_tube(foot,0.135,0.14,0.091,BLACK)
	var box := foot+UP*1.51
	_box(box,Vector3(0.48,0.651,0.39),FIRE)
	for s: float in SIDES:
		_box(box+Vector3(0.133*s,0.385,0),Vector3(0.36,0.073,0.52),FIRE,Basis(Z,-s*0.48))
		_box(box+Vector3(0.14*s,0,0.228),Vector3(0.032,0.419,0.044),RED)
		_box(box+Vector3(0,0.19*s,0.228),Vector3(0.29,0.044,0.044),RED)
	_box(box+Z*0.21,Vector3(0.251,0.36,0.051),IRON)
	_box(box+Z*0.246,Vector3(0.2,0.06,0.069),FIRE)

func _background() -> void:
	# Neighboring blocks and the rooftops beyond the street ends.
	_box(Vector3(756,-0.44,515),Vector3(122,3.36,510),GRASS)
	# Slopes around the back of the hill connect the upper streets to the park.
	for side: float in SIDES:
		var width := 152.0 if side<0 else 82.0
		var margin := 695 if side<0 else 817
		var edge := Vector3(margin,1.23,380)
		var top := Vector3(margin,26,521)
		var left := minf(0,width*side)
		var right := maxf(0,width*side)
		_strip(edge,top,left,right,Color("#96915c"))
		_strip(top,Vector3(margin,27,745),left,right,Color("#96915c"))
		for i in 10:
			var p := Vector3(margin+side*18,2.1+i*2.43,404+i*13.4)
			plants.plant("tree",p,10.8)
	_box(Vector3(756,13.77,631),Vector3(122,29.5,246),Color("#958263"))
	for i in range(1,9):
		var p := Vector3(698+i*6.53,1.13,263+sin(i)*2.7)
		plants.plant("bush",p,2.11)
		if i%2==1:
			plants.plant("tree",p,6.79+sin(i)*2)
	for z in [392.0,426.0,513.0,549.0,582.0,617.0,648.0,685.0,717.0]:
		var height := 3.1 if z<426 else 13.8 if z<500 else 35.5
		for s: float in SIDES:
			for i in 4:
				var x := 706.0 if s<0 else 788.0
				var p := Vector3(x,height+_rng.randf_range(6,21),z+(i-1.5)*8.1)
				_box(p-UP*p.y*0.5,Vector3(15,p.y,7.93),colors[_rng.randi_range(0,6)])
				_box(p,Vector3(15.4,0.48,8.06),WHITE)
				for j in 4:
					for k in [-1.0,1.0]:
						_box(p+Vector3(-s*7.54,-1.91-3.46*j,k*1.8),Vector3(0.19,2.21,2.44),GLASS)
	# Leave the street open beyond the call box, with smaller buildings
	# receding uphill when the runner approaches from the bay.
	_strip(Vector3(AVENUE,32.92,730),Vector3(AVENUE,44,825),-11,11,ASPHALT)
	for s: float in SIDES:
		_strip(Vector3(AVENUE,32.95,730),Vector3(AVENUE,44.03,825),s*0.14-0.04,s*0.14+0.04,STRIPE)
		for i in 9:
			var p := Vector3(AVENUE+15.5*s,32.5+i*1.16,735+10*i)
			var h := _rng.randf_range(9,18)
			_box(p+UP*(h*0.5-1),Vector3(12,h+2,9.9),colors[(i+3)%7])
			_box(p+UP*h,Vector3(12.52,0.43,10.0),WHITE)
			for j in 3:
				_box(p+Vector3(-s*6.04,h-2.4-3.05*j,0),Vector3(0.11,1.75,7.7),GLASS)
			if i%2==0:
				_tree(p-s*X*9.1,5.8)
	for i in 12:
		var peak := _rng.randf_range(46.5,74)
		var p := Vector3(702+i*10,peak*0.5,845+sin(i)*7)
		_box(p,Vector3(10.3,peak,14),colors[i%6])
		for floor_id in 12:
			var glass := Color(GLASS,0.67) if (i+floor_id*3)%7==0 else GLASS
			_box(Vector3(p.x,peak-2.2-floor_id*3.3,p.z-7.1),Vector3(8.93,1.73,0.16),glass)

