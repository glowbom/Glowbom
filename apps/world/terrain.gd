extends "res://scenery.gd"

var flora := preload("res://flora.gd").new()
var trail := preload("res://trail.gd").new()
var _noise := FastNoiseLite.new()

func _terrain() -> void:
	add_child(flora)
	_noise.seed = 3731
	_noise.frequency = 0.023
	_noise.fractal_octaves = 3
	_hill(-107, 160, 247, 389)
	_hill(-146, 66, -380, -173)
	_paths()
	_flush()

func _height(x: float, z: float) -> float:
	var crags := _noise.get_noise_2d(x,z)
	if z > 0:
		var slope := smoothstep(260,299,z)
		var h := lerpf(1.2, 17.2 + 7.5 * crags, slope)
		h += smoothstep(320,380,z) * 13.0 + smoothstep(0.0,90.0,-x) * 9.0
		if x < 0:
			h *= smoothstep(245,265,z)
		return h
	var summit := smoothstep(20,100,-x)
	var h := 21.0 + 18.0*summit + (4.0+3.0*summit)*crags
	h += 20.0*smoothstep(89,144,-x) + 17.0*smoothstep(310,380,-z)
	# The east side of the headlands drops steeply to the north anchorage.
	var gully := smoothstep(-274,-251,z) * (1.0-smoothstep(-233,-205,z))
	h -= gully * smoothstep(-93,-60,x) * (1.0-smoothstep(-48,-12,x)) * 17.0
	var coast := -244.0 + 64.0*smoothstep(34,90,-x) + 9.0*crags
	h *= smoothstep(coast,coast-45,z)
	h *= 1.0-0.55*smoothstep(-310,-269,z)*(1.0-smoothstep(10,54,absf(x)))
	return h - 1.6

# Carve the route into the hillside. A small uniform grid is also used to
# scatter plants at the same heights as their ground.
func _hill(x0: int, x1: int, z0: int, z1: int) -> void:
	var step := 2
	var cols := (x1-x0)/step + 1
	var rows := (z1-z0)/step + 1
	var terrain := PackedVector3Array()
	var clearance := PackedFloat32Array()
	terrain.resize(cols*rows)
	clearance.resize(cols*rows)
	clearance.fill(100.0)
	for j in rows:
		for i in cols:
			var x := x0+i*step
			var z := z0+j*step
			terrain[j*cols+i] = Vector3(x, _height(x,z), z)
	for s in trail.sections:
		var a: Vector3 = s.a
		var b: Vector3 = s.b
		if s.kind in ["quay","bridge"] or a.z < z0 or a.z > z1:
			continue
		var bounds := Rect2(Vector2(a.x,a.z),Vector2.ZERO).expand(Vector2(b.x,b.z)).grow(17)
		for j in range(maxi(0,floori((bounds.position.y-z0)/step)),mini(rows,ceili((bounds.end.y-z0)/step))):
			for i in range(maxi(0,floori((bounds.position.x-x0)/step)),mini(cols,ceili((bounds.end.x-x0)/step))):
				var id := j*cols+i
				var pos := terrain[id]
				var axis := (b-a).slide(UP)
				var closest := a.lerp(b,clampf((pos-a).dot(axis)/axis.length_squared(),0,1))
				var gap: float = (pos-closest).slide(UP).length()-s.width
				if gap >= clearance[id]:
					continue
				clearance[id] = gap
				var blend := smoothstep(1,12,gap)
				var carved := closest.y - 0.24 - absf(axis.normalized().dot((pos-closest).slide(UP)))*0.45
				pos.y = lerpf(carved,_height(pos.x,pos.z),blend)
				terrain[id] = pos
	# Keep the empty lots level. The highway continues beyond the footbridge.
	for k in terrain.size():
		var v := terrain[k]
		if v.z > 0 and v.x > -1 and v.z < 263:
			v.y = 1.36
		if v.z < 0 and v.x > -55 and v.x < -24 and v.z > -304 and v.z < -283:
			v.y = minf(21.7,v.y)
		# Cut a shelf into the hill for the road and its pullout.
		if v.z >= -272 and v.z <= -218 and v.x < -93:
			var road_height := 35.0 + clampf((v.z+250)/7,0,1) + clampf((v.z+243)/8,0,1)
			road_height += 0.1 * minf(0,v.z+250)
			var bank := lerpf(106,119,smoothstep(-239,-231,v.z))
			var cut := smoothstep(bank,bank+9,-v.x)
			v.y = lerpf(minf(road_height-0.52,v.y),v.y,cut)
		# Blend the lookout into the rock bluff below its edge.
		var rim := Vector2(maxf(0,absf(v.x+87)-6.0),maxf(0,absf(v.z+198)-5.1))
		if rim.length() < 16.0:
			v.y = lerpf(41.78,minf(v.y,41.6),smoothstep(0,16,rim.length()))
		if absf(v.x) < 11.0 and absf(v.z) >= 296.0:
			v.y = minf(v.y,21.6)
		terrain[k] = v
	for j in rows-1:
		for i in cols-1:
			var index := j*cols+i
			var p := terrain[index]
			var q := terrain[index+cols]
			var r := terrain[index+cols+1]
			var t := terrain[index+1]
			var green := smoothstep(-0.6,0.52,_noise.get_noise_2d(p.x+100,p.z))
			var tint := Color("#7b8249").lerp(Color("#bba16a"),green)
			if absf(p.y-q.y)>2.4 or p.y < 2:
				tint = Color("#847360")
			_face(p,q,r,r,tint)
			_face(p,r,t,t,tint)
			if clearance[index]<2.6 or p.y < 1.5 or absf(p.x)<12 or p.z < -321:
				continue
			if p.z > 0 and (p.z < 265 or p.z>324 or p.x>121):
				continue
			if p.z < 0 and ((p.x>-55 and p.z < -282) or (p.x < -85 and p.z > -260)):
				continue
			if _rng.randf() < 0.12:
				flora.plant("bush",p-UP*0.22,_rng.randf_range(0.9,2.1))
			if _rng.randf() < 0.018 and (p.z>300 or p.z< -270 or p.x>20):
				flora.plant("tree",p-UP*0.4,_rng.randf_range(5.0,10.5))
	_flush()

func _right(s: Dictionary) -> Vector3:
	return (s.b-s.a).cross(UP).normalized()

# Mitred joints connect the whole route, including ramps beneath stair treads.
func _joint(index: int) -> Vector3:
	var prev := trail.sections[index-1]
	var next := trail.sections[mini(index,trail.sections.size()-1)]
	var bisector := (_right(prev)+_right(next)).normalized()
	return bisector * minf(prev.width,next.width)/maxf(bisector.dot(_right(next)),0.6)

func _paths() -> void:
	for i in trail.sections.size():
		var s := trail.sections[i]
		if s.kind in ["quay","bridge"]:
			continue
		var a: Vector3 = s.a
		var b: Vector3 = s.b
		var u: Vector3 = _joint(i) if trail.sections[i-1].kind != "quay" else _right(s)*s.width
		var v := _joint(i+1)
		var dirt: bool = s.kind in ["wood","dirt","road","ridge","lookout","plaza"]
		var tint := EARTH if dirt else PAVING
		if s.kind == "lane":
			tint = ROAD
		_slab(a-u,a+u,b+v,b-v)
		var stairs: bool = s.kind in ["wood","steps"] and absf(a.y-b.y)>1.0
		if stairs:
			_stairs(a,b,u,v,tint)
		else:
			_face(a-u,a+u,b+v,b-v,tint)
		for side: int in [-1,1]:
			var start := a+u*side
			var end := b+v*side
			_edge(start,end)
			var drop := UP*(0.35 if s.kind=="tunnel" else 3.5)
			var face := tint.darkened(0.25)
			if side == 1:
				_face(start-drop,end-drop,end,start,face)
			else:
				_face(end-drop,start-drop,start,end,face)
			var outside := _right(s)*side
			if dirt or s.kind in ["walk","lane"]:
				_verge(start,end,outside,s.kind,side)
			if s.kind in ["wood","ridge","walk","lane","steps","plaza"]:
				_beam(start,end,0.14,WOOD if dirt else PAVING,0.19)
			if s.kind in ["wood","steps","walk"] and a.z < 299:
				_fence(start,end,s.kind=="steps")
		if s.kind=="lane":
			_beam(a+u*0.35+UP*0.012,b+v*0.35+UP*0.012,0.09,WHITE,0.014)
			var n := ceili(a.distance_to(b)/3)
			for k in n:
				var p := a-u*0.33+UP*0.012
				var q := b-v*0.33+UP*0.012
				_beam(p.lerp(q,(k+0.15)/n),p.lerp(q,(k+0.55)/n),0.11,WHITE,0.016)

func _stairs(a: Vector3,b: Vector3,u: Vector3,v: Vector3,tint: Color) -> void:
	var count := roundi(absf(b.y-a.y)/0.155)
	for j in count:
		var t := float(j)/count
		var next := float(j+1)/count
		var left := (a-u).lerp(b-v,t)
		var right := (a+u).lerp(b+v,t)
		var far_left := (a-u).lerp(b-v,next)
		var far_right := (a+u).lerp(b+v,next)
		var y := (left.y+far_left.y)*0.5
		left.y = y
		right.y = y
		far_left.y = y
		far_right.y = y
		_face(left,right,far_right,far_left,tint)
		var rise := UP * (b.y-a.y)/count
		var edge := WOOD if tint==EARTH else Color("#a69783")
		_beam(left-rise/2,right-rise/2,0.061,edge,rise.length()+0.02)
		_beam(left,right,0.088,edge.lightened(0.18),0.025)

func _verge(a: Vector3,b: Vector3,outside: Vector3,kind: String,side: int) -> void:
	if kind == "road" and side==1:
		if a.z < -248:
			var bend := a + Vector3(-1.25,-1.15,-11.5)
			_road(bend,a)
			_road(bend+Vector3(-4,-1.35,-13.5),bend)
		_road(a,b)
		_beam(a+UP*0.63,b+UP*0.63,0.22,WOOD,0.27)
		var n := ceili(a.distance_to(b)/2.6)
		for i in n:
			_box(a.lerp(b,float(i)/n)+UP*0.32,Vector3(0.25,0.79,0.25),WOOD)
		return
	if kind=="plaza" and side==1:
		_face(a-UP*0.045,a-X*1.5-UP*0.045,b-X*1.5-UP*0.045,b-UP*0.045,PAVING)
		return
	if kind=="lookout":
		return
	var fall := UP*0.94
	var edge := outside*3.0 - fall
	var tint := Color("#9a9555") if a.z < 0 else Color("#7e8845")
	if side==1:
		_face(a,a+edge,b+edge,b,tint)
	else:
		_face(a+edge,a,b,b+edge,tint)
	var hillside := a.z<0 and side == -1
	var count := ceili(a.distance_to(b)*(11 if hillside else 5))
	for j in count:
		var p := a.lerp(b,_rng.randf()) + edge*_rng.randf_range(0.035,0.86)
		var chance := _rng.randf()
		if chance < (0.68 if hillside else 0.52):
			flora.plant("grass",p,_rng.randf_range(0.18,0.69))
		elif chance < 0.84:
			flora.plant("bush",p-UP*0.1,_rng.randf_range(0.45,1.24))
		else:
			flora.plant("yellow" if chance>0.93 or a.z<0 else "white",p,_rng.randf_range(0.53,1.04))

# Share both endpoints and paint lines across each bend.
func _road(a: Vector3,b: Vector3) -> void:
	var left := a-UP*0.045
	var right := b-UP*0.045
	_face(left,left-X*7.8,right-X*7.8,right,ROAD)
	for x: float in [0,7.8]:
		var p := left-X*x
		var q := right-X*x
		_face(p,p-UP*3,q-UP*3,q,IRON)
	for line: float in [0.8,3.94,4.12,7.35]:
		var across := X*line + UP*0.028
		_beam(a-across,b-across,0.1,STRIPE if line>3 and line<5 else WHITE,0.013)

func _fence(a: Vector3,b: Vector3,steel: bool) -> void:
	var n := ceili(a.distance_to(b)/2.7)
	var color := METAL if steel else WOOD
	for j in n+1:
		var p := a.lerp(b,float(j)/n)
		var thick := 0.063 if steel else 0.13
		_box(p+UP*0.5,Vector3(thick,1.08,thick),color)
	for height in [0.46,1.0]:
		_beam(a+UP*height,b+UP*height,0.058 if steel else 0.021,METAL)
