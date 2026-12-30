extends "res://scenery.gd"
## Street furniture and landmarks for imported maps. The caller has already
## placed the local origin at ground or sea level, with +Z facing the path.
## Draw into the same surface batch as the surrounding block.

const STUCCO := Color("#fff4db")
const TERRA := Color("#bd5a3b")
const SLATE := Color("#344857")
const LIMESTONE := Color("#d8c7a6")
const BARK := Color("#725b49")
const BLUE := Color("#1466aa")
const LIGHT := Color(1.0,0.86,0.52,0.6)
const SIDES := [-1.0,1.0]

# Retain the small rings of each hill until the buildings have been placed.
const HILL_SIZE := Vector3(24,13,17.5)
var _hills: Array[Dictionary] = []

func _prop(item: Dictionary) -> void:
	var kind: String = item.type
	var custom := item.has("color")
	var tint := Color(item.color) if custom else _paint[_rng.randi_range(0,_paint.size()-1)]
	var caption: String = item.get("label","")
	var foot := _frame.origin
	if kind in ["house","shop","apartment","tower","church","castle","arch"]:
		_frame.origin.y = _foundation_level(foot)
	match kind:
		"house": _house(tint)
		"shop": _shop(tint,caption)
		"apartment": _apartment(tint)
		"tower": _tower(tint)
		"arch": _arch(tint if custom else LIMESTONE)
		"church": _church(tint if custom else STUCCO)
		"castle": _castle(tint if custom else Color("#ba9064"))
		"hill", "rock":
			var hill := kind == "hill"
			var base := Color("#7d8d60") if hill else Color("#8b8883")
			_mound(hill,tint if custom else base)
		"tree", "olive":
			var leaves := Color("#84934f") if kind == "olive" else Color("#5e863e")
			_tree(kind == "olive",tint if custom else leaves)
		"pine": _pine(tint if custom else Color("#365846"))
		"palm": _palm(tint if custom else Color("#638342"))
		"hedge":
			var green := tint if custom else Color("#607a42")
			_box(UP*0.54,Vector3(5,1.52,0.78),green.darkened(0.18))
			for i in 5:
				_crown(Vector3(i-2,1.18,0),Vector3(0.73,0.28,0.48),green)
		"lamp": _lamp(tint if custom else SLATE)
		"bench": _seat(tint if custom else WOOD)
		"rail": _railing(tint if custom else SLATE)
		"wall":
			var stone := tint if custom else LIMESTONE
			_masonry(Vector3.ZERO,Vector3(5,1.4,0.5),stone,1.0)
			_box(UP*1.45,Vector3(5,0.12,0.58),stone.lightened(0.17))
		"boat", "sailboat": _vessel(kind == "sailboat",tint if custom else BLUE)
		"flag": _flag(tint if custom else BLUE,not custom)
		"sign": _street_sign(tint if custom else SLATE,caption)
		"pier": _pier(tint if custom else WOOD)
		"umbrella": _parasol(tint if custom else TERRA)
		"block": _box(UP*2,Vector3.ONE*4,tint)

	_frame.origin = foot

# A downhill house may be lifted by its author. Only raise it farther if the
# actual hilltop is higher. The rings share their polar angles, so a vertical
# ray needs only one sector of the hill, even when the prop is rotated.
func _foundation_level(foot: Vector3) -> float:
	var level := foot.y
	for hill in _hills:
		var local: Vector3 = hill.inverse * foot
		var uv := Vector2(local.x/HILL_SIZE.x,local.z/HILL_SIZE.z)
		if uv.length_squared()>1.7 or local.y>14:
			continue
		var rings: Array[PackedVector3Array] = hill.rings
		var sides := rings[0].size()
		var i := floori(fposmod(uv.angle(),TAU)*sides/TAU)%sides
		var j := (i+1)%sides
		var ray := Vector3(local.x,15,local.z)
		for k in range(3,-1,-1):
			var a := rings[k][i]
			var b := rings[k][j]
			var c := rings[k+1][j] if k<3 else UP*HILL_SIZE.y
			var hit = Geometry3D.ray_intersects_triangle(ray,Vector3.DOWN,a,c,b)
			if hit==null and k<3:
				hit = Geometry3D.ray_intersects_triangle(ray,Vector3.DOWN,a,rings[k+1][i],c)
			if hit!=null:
				var top: Vector3 = hill.frame * hit
				level = maxf(level,top.y)
				break
	return level

# Foundations reach below sloping streets. The surface shader uses alpha to
# select masonry on the vertical faces and warm light in selected windows.
func _masonry(base: Vector3, size: Vector3, tint: Color, depth := 3.0) -> void:
	_box(base + UP * (size.y-depth)*0.5,size+UP*depth,Color(tint,0.2))

func _window() -> Color:
	# Keep the same random sequence and silhouette across weather changes.
	var value := _rng.randf()
	if _rain and value<0.36:
		return LIGHT
	var glass := SLATE.lerp(Color("#82a5b9"),value*0.68)
	return Color(glass,0.6) if value<0.28 else glass

func _roof(p: Vector3, w: float, d: float, h: float, tint: Color) -> void:
	var a := p+X*w+Z*d
	var b := p-X*w+Z*d
	var c := p-X*w-Z*d
	var e := p+X*w-Z*d
	var left := p+UP*h-X*w*0.55
	var right := p+UP*h+X*w*0.55
	_face(b,a,right,left,tint)
	_face(a,e,right,right,tint.darkened(0.12))
	_face(e,c,left,right,tint)
	_face(c,b,left,left,tint.darkened(0.12))
	_box(p,Vector3(w*2,0.17,d*2),tint.darkened(0.2))
	_beam(left,right,0.16,tint.lightened(0.18))

func _house(tint: Color) -> void:
	var trim := Color("#376972") if _rng.randf()<0.5 else Color("#704335")
	_masonry(Vector3.ZERO,Vector3(8,0.62,7),tint.darkened(0.28))
	_box(UP*3.39,Vector3(8,5.56,7),tint)
	_roof(UP*6.2,4.28,3.8,1.73,TERRA.darkened(_rng.randf()*0.27))
	_box(Vector3(2.6,7,-1.5),Vector3(0.69,1.8,0.69),STUCCO)
	_box(Vector3(2.6,7.95,-1.5),Vector3(0.82,0.18,0.82),TERRA)
	_box(Vector3(0,1.28,3.56),Vector3(1.54,2.56,0.15),trim)
	_tile(Vector3(0,1.81,3.65),X*0.5,UP*0.42,GLASS)
	for side: float in SIDES:
		for y: float in [1.76,4.68]:
			var p := Vector3(2.38*side,y,3.53)
			_tile(p,X*0.68,UP*0.91,STUCCO)
			_tile(p+Z*0.02,X*0.54,UP*0.78,_window())
			_tile(p+Z*0.032,X*0.032,UP*0.78,WHITE)
			for s: float in SIDES:
				_tile(p+X*s*0.907+Z*0.03,X*0.24,UP*0.84,trim)
				_tile(Vector3(side*4.02,y,s*1.83),-Z*side*0.68,UP*0.77,_window())
			_tile(Vector3(side*2.38,y,-3.52),-X*0.58,UP*0.77,_window())
			_box(p-UP*0.89,Vector3(1.55,0.12,0.4),STUCCO)
	_tile(Vector3(0,4.52,3.55),X*0.78,UP*1.1,_window())
	_box(Vector3(0,3.35,3.91),Vector3(2.45,0.17,1.07),STUCCO)
	_box(Vector3(0,4.29,4.38),Vector3(2.41,0.074,0.08),SLATE)
	for i in 7:
		_box(Vector3((i-3)*0.38,3.84,4.38),Vector3(0.043,0.87,0.043),SLATE)

func _shop(tint: Color, caption: String) -> void:
	_masonry(Vector3.ZERO,Vector3(9,4.35,7),tint)
	_box(UP*4.37,Vector3(9.3,0.21,7.24),STUCCO)
	var accent := tint.darkened(0.54)
	_tile(Vector3(0,1.4,3.52),X*4.13,UP*1.44,accent)
	for i in 7:
		var p := Vector3(1.15*(i-3),1.43,3.55)
		_tile(p,X*0.53,UP*(1.44 if i==3 else 1.09),_window())
		_tile(p+UP*0.67+Z*0.024,X*0.57,UP*0.035,WHITE)
	for i in 15:
		var x := 0.58*(i-7)
		var cloth := accent if i%2 else STUCCO
		_box(Vector3(x,2.95,4.23),Vector3(0.58,0.07,1.59),cloth,Basis(X,0.36))
		_tile(Vector3(x,2.56,4.98),X*0.29,UP*0.14,cloth)
	if not caption.is_empty():
		_box(Vector3(0,3.78,3.6),Vector3(6.45,0.85,0.2),SLATE)
		_caption(caption,Vector3(0,3.79,3.72),6.2,STUCCO)

func _apartment(tint: Color) -> void:
	var floors := _rng.randi_range(4,6)
	var h := floors*3.0
	var accent := tint.darkened(0.39)
	_masonry(Vector3.ZERO,Vector3(12,2.9,10),accent)
	_box(UP*(h+2.9)*0.5,Vector3(12,h-2.9,10),tint)
	for i in floors:
		var y := i*3.0
		for j in 4:
			var x := (j-1.5)*2.84
			_tile(Vector3(x,y+1.35,5.03),X*1.03,UP*1.13,_window())
			_tile(Vector3(x,y+1.35,5.07),X*0.033,UP*1.13,WHITE)
			_tile(Vector3(x,y+1.5,-5.04),-X*0.73,UP*0.76,_window())
			for s: float in SIDES:
				_tile(Vector3(6.03*s,y+1.52,x*0.83),-Z*s*0.64,UP*0.78,_window())
		if i==0:
			continue
		_box(Vector3(0,y,5.58),Vector3(12.24,0.21,1.47),WHITE)
		_box(Vector3(0,y+0.54,6.2),Vector3(12.0,0.86,0.16),tint.lightened(0.26))
		_box(Vector3(0,y+1.13,6.23),Vector3(12.0,0.06,0.1),SLATE)
		for x: float in [-5.88,0.0,5.88]:
			_box(Vector3(x,y+0.61,5.6),Vector3(0.13,1.17,1.34),WHITE)
		if _rng.randf()<0.65:
			var cloth := STUCCO if _rng.randf()<0.6 else accent
			_box(Vector3(2.97,y+2.43,5.65),Vector3(5.81,0.07,1.63),cloth,Basis(X,0.48))
	_box(UP*h,Vector3(12.42,0.36,10.42),WHITE)
	_box(Vector3(1.58,h+0.9,-1.55),Vector3(4.12,1.8,3.9),tint)
	_box(Vector3(-3.4,h+0.68,1.04),Vector3(1.84,0.12,1.21),SLATE,Basis(X,0.5))
	_beam(Vector3(-4,h,-3),Vector3(-4,h+2.8,-3),0.06,METAL)

func _tower(tint: Color) -> void:
	_masonry(Vector3.ZERO,Vector3(7,24,7),tint)
	for i in 8:
		for s: float in SIDES:
			var p := UP*(i*3+1.65)
			_tile(p+Z*3.54*s,X*3.36*s,UP*1.1,_window())
			_tile(p+X*3.54*s,-Z*3.36*s,UP*1.1,_window())
	for i in 5:
		for s: float in SIDES:
			_box(Vector3(1.63*(i-2),12,s*3.57),Vector3(0.11,24,0.12),tint)
			_box(Vector3(s*3.57,12,1.63*(i-2)),Vector3(0.12,24,0.11),tint)
	_box(UP*24.72,Vector3(5,1.5,5),tint)
	_tube(UP*25,0.135,0.065,3.5,WHITE,6)

# Rings of stone surround a true semicircular opening, including the soffit.
func _arch(tint: Color) -> void:
	for side: float in SIDES:
		_masonry(X*3.33*side,Vector3(1.36,3.86,2),tint)
		_box(Vector3(3.33*side,3.73,0),Vector3(1.58,0.32,2.2),tint.lightened(0.12))
	for i in 13:
		var a := PI*i/13
		var b := PI*(i+1)/13
		var unit := Vector3(cos(a),sin(a),0)
		var next := Vector3(cos(b),sin(b),0)
		var p := UP*3.86+unit*2.65
		var q := UP*3.86+next*2.65
		var u := p + unit*0.72
		var v := q + next*0.72
		var stone := tint.darkened(_rng.randf()*0.14)
		_face(p+Z,u+Z,v+Z,q+Z,stone)
		_face(q-Z,v-Z,u-Z,p-Z,stone)
		_face(p-Z,p+Z,q+Z,q-Z,stone.darkened(0.18))
		_face(u+Z,u-Z,v-Z,v+Z,stone)

func _round_door(p: Vector3, radius: float, h: float, tint: Color) -> void:
	_tile(p+UP*(h*0.5),X*radius,UP*(h*0.5),tint)
	var center := p+UP*h
	var end := center+X*radius
	for i in 8:
		var angle := PI*(i+1)/8
		var q := center+Vector3(cos(angle),sin(angle),0)*radius
		_face(center,end,q,q,tint)
		end = q

func _church(tint: Color) -> void:
	_masonry(Vector3.ZERO,Vector3(10,6.12,11.5),tint)
	_roof(UP*6.18,5.34,6.01,1.55,TERRA)
	_tube(UP*6.86,3.22,3.22,2.37,tint,12)
	for i in 12:
		var u := X.rotated(UP,TAU*(i+0.5)/12)
		_tile(UP*8.29+u*3.14,UP.cross(u)*0.32,UP*0.65,_window())
	_tube(UP*9.2,3.37,3.22,0.72,RED,12)
	_tube(UP*9.92,3.22,2.45,1.05,TERRA,12)
	_tube(UP*10.97,2.45,0.22,0.91,TERRA,12)
	_box(UP*12.4,Vector3(0.16,1.72,0.16),STRIPE)
	_box(UP*12.69,Vector3(1.08,0.15,0.15),STRIPE)
	for x: float in [-3.4,-1.7,1.7,3.4]:
		_round_door(Vector3(x,1.8,5.78),0.53,2.46,_window())
	_round_door(Z*5.8,1.03,2.36,WOOD.darkened(0.26))
	_box(Vector3(-3.93,4.55,4.37),Vector3(2.46,9.1,2.77),tint)
	for i in 4:
		_box(Vector3(-3.93+(-1 if i%2 else 1),10,4.37+(-1 if i<2 else 1)),
			Vector3(0.38,2.4,0.38),tint)
	_tube(Vector3(-3.93,9.74,4.37),0.63,0.31,1.32,STRIPE.darkened(0.24),8)
	_roof(Vector3(-3.93,11.16,4.37),1.42,1.53,1.21,TERRA)

func _castle(tint: Color) -> void:
	_masonry(Vector3.ZERO,Vector3(21,6.22,8.7),tint,6)
	for i in 11:
		_box(Vector3((i-5)*1.8,6.68,3.86),Vector3(0.96,1,0.94),tint)
	_round_door(Z*4.38,1.64,2.45,WOOD.darkened(0.59))
	for i in 3:
		var p := [Vector3(-9.5,0,2.3),Vector3(9.5,0,2.3),Vector3(1.8,0,-1.8)][i] as Vector3
		var radius := 3.6 if i==2 else 3.2
		var h := 12.8 if i==2 else 8.8
		_tube(p-UP*6,radius+0.52,radius,h+6,Color(tint,0.23),12)
		_tube(p+UP*h,radius+0.22,radius+0.22,0.49,tint.lightened(0.08),12)
		for j in 12:
			var angle := TAU*j/12
			var u := Z.rotated(UP,angle)
			_box(p+UP*(h+0.87)+u*(radius-0.22),Vector3(0.87,0.81,0.67),tint,Basis(UP,angle))
			_tile(p+UP*(h-1.67)+u*(radius+0.092),UP.cross(u)*0.17,UP*0.54,SLATE)

func _radial(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

func _mound(hill: bool, tint: Color) -> void:
	var extent := HILL_SIZE if hill else Vector3(1,1.14,0.72)
	var sides := 17 if hill else 7
	var phase := _rng.randf()*TAU
	# A broad, nearly level crown gives houses and towers a place to sit.
	var rings: Array[PackedVector3Array] = []
	for tier: Vector2 in [Vector2(1.08,-0.55),Vector2(0.93,0.15),Vector2(0.66,0.74),Vector2(0.46,0.98)]:
		var ring := PackedVector3Array()
		for i in sides:
			var angle := TAU*i/sides
			var r := tier.x*(1+0.13*sin(phase+3*angle)+_rng.randf_range(-0.06,0.06))
			ring.append(extent*(_radial(angle)*r + UP*tier.y*_rng.randf_range(0.95,1.04)))
		rings.append(ring)
	if hill:
		_hills.append({"frame":_frame,"inverse":_frame.affine_inverse(),"rings":rings})
	for i in sides:
		var j := (i+1)%sides
		for k in 3:
			var shade := tint.darkened(_rng.randf_range(0.03,0.19)+(2-k)*0.084)
			_face(rings[k][i],rings[k+1][i],rings[k+1][j],rings[k][j],shade)
		_face(rings[3][j],rings[3][i],UP*extent.y,UP*extent.y,tint)

func _crown(p: Vector3, r: Vector3, tint: Color) -> void:
	var a := X
	for i in 6:
		var b := _radial(TAU*(i+1)/6)*_rng.randf_range(0.86,1.1)
		var c := tint.darkened(_rng.randf_range(0,0.16))
		var lo := p-UP*r.y
		var hi := p+UP*r.y
		var u := p+r*(a*0.77+UP*0.43)
		var v := p+r*(b*0.77+UP*0.43)
		_face(lo,p+r*a,p+r*b,p+r*b,c.darkened(0.37))
		_face(p+r*a,u,v,p+r*b,c)
		_face(v,u,hi,hi,c.lightened(0.05))
		a = b

func _tree(olive: bool, tint: Color) -> void:
	var dormant := not olive and tint.h<0.11 and tint.s>0.24 and tint.v<0.68
	var h := 1.55 if olive else 2.65
	var phase := _rng.randf()*TAU
	_tube(-UP*0.37,0.26,0.155,h+0.62,BARK,7)
	for i in 7:
		var dir := _radial(phase+i*2.4)
		var start := UP*h*(0.56+i*0.072)
		var bend := start+dir*(0.8 if olive else 1.13)+UP*0.64
		var end := bend + UP*(0.44+i*0.087 if olive else 0.93+i*0.21)+dir*0.42
		_beam(start,bend,0.18,BARK)
		_beam(bend,end,0.126,BARK)
		if dormant:
			for j in 3:
				var twig := end+_radial(phase+i+j*1.65)*0.89+UP*(0.56+j*0.23)
				_beam(end.lerp(bend,j*0.16),twig,0.052,tint)
				_beam(twig,twig+dir*0.28+UP*0.42,0.028,tint)
		else:
			var r := Vector3(1.39,0.73,1.2) if olive else Vector3(1.63,1.49,1.6)
			_crown(end,r,tint.lightened(i*0.014))
	if not dormant:
		_crown(UP*(3.31 if olive else 5.49),Vector3(1.72,1.07,1.56),tint)

func _pine(tint: Color) -> void:
	_tube(-UP*0.4,0.21,0.065,6.68,BARK,7)
	for i in 4:
		var p := UP*(1.41+i*1.20)
		var radius := 1.97-0.38*i
		var peak := p+UP*2.47
		for j in 12:
			var a := p+_radial(TAU*j/12)*radius
			var b := p+_radial(TAU*(j+1)/12)*radius
			var c := tint.darkened(_rng.randf()*0.13).lightened(i*0.018)
			_face(a,peak,b,b,c)
			_face(a,b,p,p,c.darkened(0.33))

func _fabric(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	_face(a,b,c,d,tint)
	_face(c,b,a,a,tint.darkened(0.14))
	if d!=c:
		_face(a,d,c,c,tint.darkened(0.14))

func _palm(tint: Color) -> void:
	_tube(UP*-0.45,0.25,0.15,6.41,BARK,8)
	for i in 7:
		_tube(UP*(1.05+i*0.75),0.23,0.19,0.13,WOOD,8)
	_tube(UP*5.66,0.2,0.39,0.66,WOOD.darkened(0.33),8)
	var phase := _rng.randf()*TAU
	var base := UP*6.18
	for i in 16:
		var axis := _radial(phase+i*2.4)
		var side := axis.cross(UP)*0.33
		var mid := base+axis*1.58+UP*(i*0.135-0.48)
		var tip := base+axis*2.92+UP*(i*0.185-1.78)
		var color := tint.lightened(i*0.008).darkened(_rng.randf()*0.17)
		for s: float in SIDES:
			var edge := mid+side*s-UP*0.23
			_fabric(base,mid,edge,edge,color)
			_fabric(mid,tip,edge,edge,color.darkened(0.09))

func _lamp(tint: Color) -> void:
	_tube(UP*-0.31,0.2,0.14,0.86,tint,8)
	_tube(UP*0.54,0.093,0.045,3.46,tint,7)
	_tube(UP*3.89,0.14,0.26,0.13,tint,8)
	_tube(UP*4,0.21,0.32,0.42,LIGHT,8)
	_tube(UP*4.42,0.38,0.038,0.21,tint,8)

func _seat(tint: Color) -> void:
	for i in 5:
		_box(Vector3(0,0.49,0.24-i*0.12),Vector3(2.1,0.058,0.108),tint)
	for i in 3:
		_box(Vector3(0,0.67+i*0.14,-0.25-i*0.032),Vector3(2.1,0.12,0.051),tint)
	for x: float in [-0.83,0.83]:
		_beam(Vector3(x,-0.2,-0.15),Vector3(x,1.02,-0.37),0.083,SLATE)
		_box(Vector3(x,0.23,0.19),Vector3(0.073,0.6,0.073),SLATE)
		_box(Vector3(x,0.43,0),Vector3(0.09,0.09,0.55),SLATE)

func _railing(tint: Color) -> void:
	for x: float in [-2.44,0,2.44]:
		_box(Vector3(x,0.42,0),Vector3(0.086,1.42,0.086),tint)
	for y: float in [0.48,1.065]:
		_box(UP*y,Vector3(5,0.069,0.074),tint)

func _caption(caption: String,p: Vector3,width: float,tint: Color) -> void:
	var px := minf(0.007,width/(65*caption.length()))
	_sign(caption,p,px,tint)

func _street_sign(tint: Color, caption: String) -> void:
	for side: float in SIDES:
		_box(Vector3(side*1.16,1.09,0),Vector3(0.11,2.7,0.12),SLATE)
	_box(UP*1.96,Vector3(3.2,0.94,0.16),tint)
	var ink := WHITE if tint.get_luminance()<0.52 else SLATE
	for y: float in [1.54,2.38]:
		_tile(UP*y+Z*0.091,X*1.54,UP*0.019,ink)
	if not caption.is_empty():
		_caption(caption,Vector3(0,1.96,0.111),2.94,ink)
	else:
		_tile(UP*1.96+Z*0.1,X*0.59,UP*0.06,ink)
		var head := Vector3(0.8,1.96,0.1)
		_face(head,head-X*0.34+UP*0.28,head-X*0.34-UP*0.28,head-X*0.34-UP*0.28,ink)

func _flag(tint: Color, striped: bool) -> void:
	_tube(-UP*0.31,0.08,0.047,6.39,METAL,7)
	_tube(UP*6.06,0.098,0.036,0.14,STRIPE,6)
	# Subdivide the same fabric along the cross and the nine stripe lines.
	for i in 12:
		var p := Vector3(0.19*i,6.01-i*0.008,0.17*sin(i*0.88))
		var q := Vector3(0.19*(i+1),6.01-(i+1)*0.008,0.17*sin((i+1)*0.88))
		for row in (9 if striped else 1):
			var h := 0.172 if striped else 1.548
			var white := row%2==1
			if i<5 and row<5:
				white = i==2 or row==2
			var a := p-UP*(row*h)
			var b := q-UP*(row*h)
			_fabric(a,b,b-UP*h,a-UP*h,WHITE if white and striped else tint)

func _pier(tint: Color) -> void:
	for i in 24:
		_box(Vector3(0,0.46,(i-11.5)*0.46),Vector3(3,0.18,0.448),tint.darkened(_rng.randf()*0.16))
	for side: float in SIDES:
		_box(Vector3(side*1.38,0.29,0),Vector3(0.22,0.22,11.0),BARK)
		for i in 4:
			var p := Vector3(side*1.38,-1.86,(i-1.5)*3.54)
			_tube(p,0.13,0.13,2.7,BARK,7)
			_tube(p+UP*2.7,0.137,0.137,0.18,WHITE,7)

func _parasol(tint: Color) -> void:
	_tube(UP*-0.38,0.048,0.042,3.09,WOOD,6)
	for i in 12:
		var a := UP*2.14+_radial(TAU*i/12)*1.64
		var b := UP*2.14+_radial(TAU*(i+1)/12)*1.64
		var cloth := tint if i%2 else WHITE
		_fabric(a,UP*2.72,b,b,cloth)
		_fabric(a,b,b-UP*0.15,a-UP*0.15,cloth)

# Waterline at the origin. Each station describes the longitudinal position,
# deck height and half beam of the hull from the stern to the raised bow.
func _vessel(sail: bool, stripe: Color) -> void:
	var span := 4.5 if sail else 3.5
	var beam := 1.45 if sail else 1.26
	var hull := [Vector3(-span,0.93,beam*0.76),Vector3(-span*0.7,0.83,beam),
		Vector3(span*0.36,0.81,beam),Vector3(span*0.76,0.91,beam*0.61),Vector3(span,1.21,0.07)]
	for i in hull.size()-1:
		var a: Vector3 = hull[i]
		var b: Vector3 = hull[i+1]
		_face(a,b,b*Vector3(1,1,-1),a*Vector3(1,1,-1),WHITE)
		for s: float in SIDES:
			var p := (a if s>0 else b)*Vector3(1,1,s)
			var q := (b if s>0 else a)*Vector3(1,1,s)
			var keel := Vector3(0.84,0,0.56)
			var u := p-UP*0.15
			var v := q-UP*0.15
			_face(p,u,v,q,stripe)
			_face(u,keel*p-UP*0.36,keel*q-UP*0.36,v,WHITE)
			_beam(p,q,0.082,WOOD if sail else stripe)
			if i==0 or i==3:
				_beam(p,p+UP*0.37,0.036,METAL)
				_beam(q,q+UP*0.37,0.036,METAL)
				_beam(p+UP*0.37,q+UP*0.37,0.036,WHITE)
	for i in [0,4]:
		var p: Vector3 = hull[i]
		var q := p*Vector3(1,1,-1)
		var u := (p if i==0 else q)
		var v := (q if i==0 else p)
		var bottom := Vector3(0.84,0,0.56)
		_face(v,v*bottom-UP*0.36,u*bottom-UP*0.36,u,WHITE)
	var cabin := 0.62 if sail else 1.54
	_box(Vector3(-0.47,0.74+cabin*0.5,0),Vector3(2.72,cabin,1.83),WHITE)
	_box(Vector3(-0.47,0.78+cabin,0),Vector3(3.07,0.15,2.04),stripe)
	for s: float in SIDES:
		for i in 3:
			var win := Vector3(-1.29+0.82*i,0.79+cabin*0.65,0.925*s)
			_tile(win,X*0.348*s,UP*cabin*0.214,GLASS)
		_tile(Vector3(-0.47+1.37*s,0.79+cabin*0.65,0),-Z*s*0.77,UP*cabin*0.22,GLASS)
	if sail:
		var head := Vector3(0.53,11,0)
		_beam(Vector3(0.53,1.31,0),head,0.1,WHITE)
		_beam(Vector3(-3.21,2.37,0),Vector3(0.53,2.37,0),0.072,SLATE)
		_beam(head,Vector3(4.4,1.17,0),0.038,SLATE)
		var foot := Vector3(-3.11,2.44,0)
		var root := Vector3(0.475,2.44,0)
		_fabric(foot,root,head,head,STUCCO)
		_fabric(Vector3(0.7,1.59,0),Vector3(3.97,1.52,0),Vector3(0.7,9.79,0),Vector3(0.7,9.79,0),WHITE)
	else:
		_beam(Vector3(-0.67,2.33,0),Vector3(-0.67,4.81,0),0.075,WHITE)
		_beam(Vector3(-1.39,3.63,0),Vector3(0.08,3.63,0),0.066,METAL)
		_beam(Vector3(-0.67,4.72,0),Vector3(3.4,1.22,0),0.028,SLATE)
		for s: float in SIDES:
			_tube(Vector3(-2.75,0.87,s*0.69),0.34,0.34,0.54,stripe,8)
			for j in 3:
				_tube(Vector3(j*1.43-1.81,0.38,1.24*s),0.11,0.12,0.56,SLATE,6)
