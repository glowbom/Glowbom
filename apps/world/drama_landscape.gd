extends "res://city_map.gd"
## Continuous inland terrain for Drama. The verge at every station is joined
## to the road mesh. Below it a single height field spans adjacent switchbacks.
var _stations := PackedFloat32Array()
var _survey := PackedVector3Array()

func _build_path(zones: Array) -> void:
	for i in _route.point_count:
		var p := _route.get_point_position(i)
		_survey.append(p)
		_stations.append(_route.get_closest_offset(p))
	super._build_path(zones)

func _at_station(k: float) -> float:
	var i := floori(k)
	return lerpf(_stations[i],_stations[mini(i+1,_stations.size()-1)],k-i)

func _beside(k: float, side: float) -> Vector3:
	var d := _at_station(k)
	return _route.sample_baked(d)+_direction(d).cross(UP)*side

func _local(k: float, side: float) -> Transform3D:
	var towards := _direction(_at_station(k)).cross(UP)*signf(-side)
	return Transform3D(Basis(UP,atan2(towards.x,towards.z)),_beside(k,side))

func _bank(a: Vector3,b: Vector3,u: Vector3,v: Vector3,kind: String) -> void:
	if a.y>44 or b.y>44:
		# Narrow shoulders on the mountain, with exposed pale aggregate at
		# the asphalt edge. The rest follows the shared contours below.
		var dirt := Color("#96846a")
		var grass := Color("#859254")
		var c := a+u*0.28
		var d := b+v*0.28
		_ground(a,c,d,b,Color("#c2b59e"))
		_ground(c,a+u*0.74-UP*0.045,b+v*0.74-UP*0.045,d,dirt)
		_ground(a+u*0.74-UP*0.045,a+u*3.5-UP*0.19,b+v*3.5-UP*0.19,b+v*0.74-UP*0.045,grass)
		_ground(a+u*3.5-UP*0.19,a+u*6-UP*2.9,b+v*6-UP*2.9,b+v*3.5-UP*0.19,grass.darkened(0.07))
		return
	if kind=="water":
		_box_cap(a,b)
		return
	var turf := kind=="grass"
	var tint := Color("#76894b") if turf else Color("#bfb4a4")
	var ramp := 12.0 if a.y<2.9 else 18.0
	var c := a+u*0.22
	var d := b+v*0.22
	_ground(a,c,d,b,Color("#e0cfb7"))
	if kind=="road":
		var far := 8.1
		var lane := Color("#77777b")
		_ground(c,a+u*far-UP*0.09,b+v*far-UP*0.09,d,lane)
		var n := maxi(1,roundi(a.distance_to(b)/7))
		for i in n:
			var left := a+u*4.2-UP*0.024
			var right := b+v*4.2-UP*0.024
			_beam(left.lerp(right,(i+0.26)/n),left.lerp(right,(i+0.7)/n),0.1,WHITE,0.012)
		c=a+u*far-UP*0.09
		d=b+v*far-UP*0.09
	_ground(c,a+u*ramp-UP*0.34,b+v*ramp-UP*0.34,d,tint)
	_ground(a+u*ramp-UP*0.34,a+u*(ramp+17)-UP*4.8,b+v*(ramp+17)-UP*4.8,b+v*ramp-UP*0.34,tint.darkened(0.1))

func _pine_tree(p: Vector3,h: float,lean:=Vector3.ZERO) -> void:
	# Broad, open Greek pines with irregular groups of needles high on the trunk.
	_frame = Transform3D(Basis.IDENTITY,p)
	_tube(-UP*1.9,0.027*h,0.018*h,h*0.4+1.9,Color("#725543"),6)
	_beam(UP*h*0.38,UP*h*0.82+lean,h*0.027,BARK)
	var start := _rng.randf()*TAU
	for j in 5:
		var d := _radial(start+j*2.4)*h*(0.19-0.027*j)
		var tip := UP*h*(0.57+0.078*j)+d+lean
		_beam(UP*h*(0.46+j*0.07)+lean*(0.25+j*0.12),tip,h*0.014,BARK)
		var leaf := Color("#294930").lerp(Color("#698242"),_rng.randf_range(0.0,0.6))
		_crown(tip,Vector3(0.19,0.13,0.172)*h,leaf)
	_frame = Transform3D.IDENTITY

func _landscape() -> void:
	_rng.seed=9023
	# The plain slopes away to the south, with the city below the forest.
	_tile(Vector3(0,-5,-100),X*2550,-Z*2550,Color("#84865c"))
	_ground(Vector3(-950,-0.1,250),Vector3(990,-0.1,250),Vector3(990,-0.1,-198),Vector3(-950,-0.1,-198),Color("#918c71"))
	_ground(Vector3(-950,-0.1,-198),Vector3(990,-0.1,-198),Vector3(990,18,-493),Vector3(-950,18,-493),Color("#7d894d"))
	_ground(Vector3(-950,18,-493),Vector3(990,18,-493),Vector3(990,34,-764),Vector3(-950,34,-764),Color("#899451"))
	_skyline()
	_fields()
	_rough_ground()
	_woodland()
	_orchards()

# Beyond the city blocks the view opens onto a patchwork of orchards and
# access roads. Match the underlying grade and leave gaps along the old road.
func _orchards() -> void:
	var earth := [Color("#797e51"),Color("#8b835c"),Color("#8f7657"),Color("#717c47")]
	var green := [Color("#35523a"),Color("#455c38"),Color("#526a3b")]
	for row in 5:
		var north := -482.0 + row*39
		for col in 12:
			var west := 159.0+col*45
			var origin := Vector3(west,(-north-198)*18.0/295.0+0.15,north)
			var step := Vector3(0,-37*18.0/295.0,37)
			_ground(origin,origin+X*43,origin+X*43+step,origin+step,earth[_rng.randi()%4])
			var along := _rng.randf()<0.46
			for i in 5:
				var p := origin+step*(0.13+i*0.186)+X*2
				if along:
					p = origin+step*0.91+X*(3+i*8)
				if _rng.randf()<0.77:
					_crown(p+UP*2.55,Vector3(4.8,4.95,4.6),green[_rng.randi()%3])
			if _rng.randf()<0.23:
				_frame.origin=origin+step*0.45+X*23
				_box(UP*2.25,Vector3(13,6,9),STUCCO)
				_roof(UP*5.24,6.81,5.1,1.55,TERRA)
				_frame=Transform3D.IDENTITY
	# Pale lanes and stands of trees around the hospital and residential blocks.
	for i in 12:
		var x := -457.0+i*86
		var a := Vector3(x,0.01,-197)
		var b := Vector3(x+0.6,17.99,-487)
		_ground(a,a+X*5,b+X*5,b,Color("#b5ad95"))
		for j in 20:
			var p := a.lerp(b,j*0.05)+X*8
			if not _inside_city_route(p):
				_crown(p+UP*3.2,Vector3(3.9,4.5,3.7),green[_rng.randi()%3])
	_flush()

func _skyline() -> void:
	# Successive ridges, including the snow on the north side of the descent.
	for layer in 2:
		var previous := PackedVector3Array()
		var center := Vector3(235,0,-430)
		for i in 241:
			var angle := TAU*i/240
			var unit := _radial(angle)
			var radius := 1135+layer*256+sin(9*angle)*47
			var contour := 0.37+0.21*cos(5*angle)+0.15*sin(11*angle)+0.035*sin(27*angle)+0.013*cos(81*angle)
			var snow_peak := exp(-pow((angle-4.32)/0.29,2))
			var south_peak := exp(-pow((angle-1.94)/0.37,2))
			var h := 27+85*contour if layer==0 else 55+119*contour+159*snow_peak+149*south_peak
			var ring := PackedVector3Array()
			for k in 5:
				var f := [0.0,0.41,0.7,0.9,1.0][k] as float
				var ridge := center+unit*(radius-(1-f)*(393+92*sin(22*angle+k)))
				ridge.y = -14+(h+14)*f+sin(63*angle+0.91*k)*7.0
				ring.append(ridge)
				if k>0 and i>0:
					var color := Color("#334f50") if layer==0 else Color("#273f56")
					if layer==1 and ridge.y>207+9*sin(angle*28) and k>=4:
						color=Color("#dfddd7")
					_ground(previous[k-1],previous[k],ridge,ring[k-1],color.lightened(_rng.randf()*0.07))
			previous=ring
	# Antenna masts on the neighbouring crest.
	for j in 4:
		var p := Vector3(720+j*13,152,-733+16*sin(j))
		var h := [41,53,37,68][j] as int
		for side: float in SIDES:
			_beam(p+X*side*3,p+UP*h,0.47,METAL)
		for i in 14:
			_beam(p+UP*h*i/14.0-X*(1-i*0.06)*2.9,p+UP*h*(i+1)/14.0+X*(1-i*0.06)*2.9,0.22,METAL)
		for i in 5:
			_box(p+UP*(h-8-i*4),Vector3(3.25,1.21,3.25),WHITE)
	_flush()

func _inside_city_route(p: Vector3) -> bool:
	for i in 47:
		var q := Geometry3D.get_closest_point_to_segment(p,_survey[i].slide(UP),_survey[i+1].slide(UP))
		if (q-p).length_squared()<32*32:
			return true
	return p.x> -269 and p.x< -114 and p.z> -162 and p.z< -51

func _fields() -> void:
	var fields := [Color("#8b895c"),Color("#a6805f"),Color("#7c8b60"),Color("#a9a069")]
	var roofs := [TERRA,Color("#b75b45"),Color("#bf795b"),Color("#ddc5a3"),Color("#b2aea5")]
	for j in 16:
		for i in 23:
			var p := Vector3(-860+i*89,-3.7,278+j*64)
			_tile(p,X*42,-Z*30,fields[_rng.randi()%4])
	# The white blocks are real distant geometry, so the angle of every view
	# changes as the player takes a new bend. Leave the park and course clear.
	for j in range(-21,24):
		for i in range(-30,34):
			var p := Vector3(i*20+3.4*sin(j*0.53)+_rng.randf_range(-3,3),0,j*19-78+_rng.randf_range(-2,2))
			if p.z>230 or (p.z< -325 and absf(p.x)>380) or (p.z< -280 and p.x>195 and p.x+0.33*p.z>130+53*cos(p.x*0.029)):
				continue
			if _inside_city_route(p):
				continue
			if _rng.randf()<0.16 or absf(p.x+0.9*p.z-330)<9:
				continue
			var base := maxf(0.0,(-p.z-195)*0.063)
			var h := _rng.randf_range(5,16)
			var w := _rng.randf_range(8,15)
			var d := _rng.randf_range(9,15)
			_frame = Transform3D(Basis(UP,0.1*sin(i*0.44)+0.12*sin(j*0.37)),p+UP*base)
			var color: Color = _paint[_rng.randi()%4].darkened(_rng.randf_range(0.08,0.26))
			_box(UP*(h-4)*0.5,Vector3(w,h+4,d),color)
			for k in range(1,ceili(h/3)):
				_tile(Vector3(0,k*3-1,-d*0.5-0.02),-X*w*0.42,UP*0.64,SLATE)
			if _rng.randf()<0.71:
				_roof(UP*h,w*0.52,d*0.52,1.6,roofs[_rng.randi()%5])
			else:
				_box(UP*(h+0.45),Vector3(3.4,0.9,2.67),STUCCO)
		if j%6==0:
			_flush()
	_flush()

# Weighted interpolation across the nearest road cuts, followed by a
# transition to the surrounding foothills outside the traced route.
func _height(p: Vector3) -> Vector2:
	var weighted := 0.0
	var weights := 0.0
	var near := INF
	for i in range(43,_survey.size()-1):
		var a := _survey[i]
		var b := _survey[i+1]
		var leg := b-a
		var flat := leg.slide(UP)
		var t := clampf((p-a).dot(flat)/flat.length_squared(),0.0,1.0)
		var foot := a+leg*t
		var d2 := (foot-p).slide(UP).length_squared()
		near=minf(near,d2)
		var w := 1.0/(25.0+d2)
		weighted+=foot.y*w*w
		weights+=w*w
	var gap := sqrt(near)
	var y := weighted/weights
	var broad := (1.0-smoothstep(-890,-500,p.z))*53+smoothstep(250,690,p.x)*126+37
	broad -= smoothstep(-698,-390,p.z)*218
	broad += 10*sin(p.x*0.035)+9*cos(p.z*0.027)
	y=lerpf(y,broad,smoothstep(14,149,gap))
	var crag := 3.6*sin(p.x*0.169)*sin(p.z*0.113)+2.6*cos(p.x*0.072+p.z*0.19)
	y += smoothstep(7,38,gap)*crag
	# The parapets look over a steep, wooded drop. Keep the shoulder
	# level while cutting the slope away just beyond it.
	for k in [64,70,77,80,85,90,92,95]:
		var dist := (p-_survey[k]).slide(UP).length()
		y-=smoothstep(7,31,gap)*(1.0-smoothstep(24,77,dist))*12
	return Vector2(maxf(0.0,y-0.68-0.44*maxf(0,5-gap)),gap)

func _rough_ground() -> void:
	var previous := PackedVector3Array()
	for j in 81:
		var row := PackedVector3Array()
		for i in 130:
			var p := Vector3(-36+i*6.6,0,-1005+j*7.4)
			var v := _height(p)
			p.y=v.x
			row.append(p)
			if i==0 or j==0:
				continue
			var tint := Color("#627343").lerp(Color("#889458"),_rng.randf()*0.8)
			if absf(p.y-previous[i].y)>4.3:
				tint=Color("#81775e")
			_ground(previous[i-1],previous[i],p,row[i-1],tint)
			if v.y>19 and p.y>29 and _rng.randf()<0.59:
				var r := _rng.randf_range(1.1,3.19)
				var leaves := Color("#334a34").lerp(Color("#687744"),_rng.randf()*0.88)
				_crown(p+UP*0.85,Vector3(r,r*0.62,r),leaves)
		previous=row
		if j%13==0 and j>0:
			_flush()
	_flush()

func _woodland() -> void:
	# Thin the trees on the exposed side at all seven stops. The third and
	# seventh openings also line up with the two portrait videos.
	for i in 245:
		var d := lerpf(_stations[51],_length-4,i/244.0)
		var forward := _direction(d)
		var p := _route.sample_baked(d)
		var bank := 1 if (d<_stations[64] or (d>_stations[71] and d<_stations[77]) or d>_stations[85]) else -1
		var clearing := false
		for k in [64,70,77,80,85,90,92,95]:
			if absf(_stations[k]-d)<28:
				clearing=true
		for side: float in SIDES:
			var across := forward.cross(UP)*side
			var v := p+across*_rng.randf_range(7.5,15.3)
			var h := _height(v)
			v.y=h.x
			if h.y<6:
				continue
			if (side==bank and clearing) or d>_stations[92]:
				continue
			if _rng.randf() < (0.79 if i<162 else 0.41):
				_pine_tree(v-UP*0.6,_rng.randf_range(7.5,14.7),across*_rng.randf_range(-1.3,0.5))
			var shrub := p+across*_rng.randf_range(4.2,5.9)
			if side!=bank and i>60:
				_frame = Transform3D(Basis(UP,i*1.43).scaled(Vector3.ONE*_rng.randf_range(1.5,3.1)),shrub+across*1.8-UP*0.57)
				_mound(false,Color("#9f9586"))
				_frame = Transform3D.IDENTITY
			if _rng.randf()<0.6:
				_crown(shrub+UP*0.16,Vector3(1.6,0.79,1.25),Color("#687638"))
		if i%22==0:
			_flush()
