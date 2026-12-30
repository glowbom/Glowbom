extends "res://map_props.gd"

# All positions use the forward path, including when the runner comes back.
# Each strip shares its two edge vertices with the next strip at a bend.
const SURFACES := {
	"tiles":Color("#d0c7b3"), "stone":Color("#c4bcb1"), "asphalt":Color("#89868a"),
	"sand":Color("#e8c78f"), "trail":Color("#c69e76"), "wood":Color("#ae7854")
}
var _sea_level := INF
var _half: float
var _length: float
var _ocean := ShaderMaterial.new()
var _route: Curve3D
var _start_sky: Color
var _water_tint: Color
var _phase := -1.0

func build(config: Dictionary, curve: Curve3D) -> void:
	_begin(config)
	_route = curve
	_length = curve.get_baked_length()
	_half = config.map.width * 0.5
	for i in curve.point_count:
		_sea_level = minf(_sea_level, curve.get_point_position(i).y - 1.0)
	_build_path(config.map.zones)
	_open_water(config)
	# Terrain must exist before a house can settle on a slope.
	var props: Array = config.map.props
	var hills := props.filter(func(item): return item.type == "hill")
	var others := props.filter(func(item): return item.type != "hill")
	var total := 0
	for item in hills+others:
		var count := int(item.get("count",1))
		for i in count:
			if total % 32 == 0:
				_flush()
			var fraction := float(i) / maxi(count-1,1)
			var distance := _length * lerpf(item.at,item.get("end",item.at),fraction) / 100.0
			var pos := curve.sample_baked(distance)
			var right := _direction(distance).cross(UP)
			pos += right * float(item.offset)
			if item.type in ["boat","sailboat"]:
				pos.y = _sea_level
			pos.y += float(item.get("lift",0))
			var facing := right * signf(-item.offset)
			var angle := atan2(facing.x,facing.z) + deg_to_rad(item.get("angle",0))
			_frame = Transform3D(Basis(UP,angle).scaled(Vector3.ONE * float(item.get("scale",1.0))),pos)
			_prop(item)
			total += 1
	_finish()
	var dawn: bool = config.map.get("dawn",false) and config.time == "day"
	set_process(dawn)
	if dawn:
		_start_sky = Color(config.sky)
		_process(0.0)

func _direction(distance: float) -> Vector3:
	return (_route.sample_baked(minf(distance+0.25,_length)) - _route.sample_baked(maxf(distance-0.25,0))).slide(UP).normalized()

func _build_path(zones: Array) -> void:
	var sections: Array[float] = [0.0]
	for i in range(1,_route.point_count):
		var segment := _route.get_point_position(i)-_route.get_point_position(i-1)
		sections.append(sections.back() + segment.length())
		# A short hairpin needs enough room for the inside edges of both bends.
		# Apply the same safe width along this trail so there is no sudden pinch.
		if _route.point_count > 2:
			var center := segment.slide(UP).normalized()
			var tightest := 1.0
			for j in [i-1,i+1]:
				if j>0 and j<_route.point_count:
					var other := _route.get_point_position(j)-_route.get_point_position(j-1)
					tightest = minf(tightest,center.dot(other.slide(UP).normalized()))
			if tightest < 0.999:
				var miter := sqrt((1.0-tightest)/maxf(0.01,1.0+tightest))
				_half = minf(_half,0.45*segment.slide(UP).length()/miter)
	# Add every change of paving or shoreline as a seam.
	for zone in zones:
		var d := _length * float(zone.from) / 100.0
		if sections.all(func(t: float): return absf(t-d) > 0.01):
			sections.append(d)
	sections.sort()
	sections[sections.size()-1] = _length
	sections.push_front(-9.0)
	sections.append(_length+9.0)
	var points: Array[Vector3] = []
	var sides: Array[Vector3] = []
	for d in sections:
		var point := _route.sample_baked(clampf(d,0,_length))
		if d < 0:
			point += _direction(0)*d
		if d > _length:
			point += _direction(_length)*(d-_length)
		points.append(point)
	for i in points.size():
		var before := (points[i]-points[maxi(0,i-1)]).slide(UP).normalized()
		var after := (points[mini(i+1,points.size()-1)]-points[i]).slide(UP).normalized()
		var tangent := (before+after).normalized()
		sides.append(tangent.cross(UP)/maxf(0.6,maxf(tangent.dot(before),tangent.dot(after))))
	for end in [0,points.size()-1]:
		var a: Vector3 = points[end]-sides[end]*_half
		var b: Vector3 = points[end]+sides[end]*_half
		_edge(a,b,6)
		_box_cap(a,b)
	var zone := 0
	for i in range(1,points.size()):
		var t := (sections[i-1]+sections[i]) * 50.0 / _length
		while zone+1 < zones.size() and t >= float(zones[zone+1].from):
			zone += 1
		var a := points[i-1]
		var b := points[i]
		var u := sides[i-1]
		var v := sides[i]
		var l := a-u*_half
		var r := a+u*_half
		var ln := b-v*_half
		var rn := b+v*_half
		_slab(l,r,rn,ln)
		if l.distance_squared_to(ln)>0.00001:
			_edge(l,ln,6)
		if r.distance_squared_to(rn)>0.00001:
			_edge(r,rn,6)
		_pave(l,r,ln,rn,zones[zone].surface)
		_bank(l,ln,-u,-v,zones[zone].left)
		_bank(r,rn,u,v,zones[zone].right)

func _box_cap(a: Vector3,b: Vector3) -> void:
	var base_a := Vector3(a.x,_sea_level-0.5,a.z)
	var base_b := Vector3(b.x,_sea_level-0.5,b.z)
	_face(a,b,base_b,base_a,METAL)
	_face(b,a,base_a,base_b,METAL)

func _pave(l: Vector3,r: Vector3,ln: Vector3,rn: Vector3,kind: String) -> void:
	var paint: Color = SURFACES[kind]
	var length := ((ln+rn-l-r)*0.5).length()
	_face(l,r,rn,ln,paint.darkened(0.24) if kind in ["wood","stone","tiles"] else paint)
	if kind not in ["wood","stone","tiles"]:
		return
	var columns := 1 if kind == "wood" else clampi(roundi(2*_half/1.05),3,8)
	var rows := maxi(1,roundi(length/(0.36 if kind == "wood" else 1.08)))
	var level := UP*0.012
	for i in rows:
		var start := (i+0.014)/rows
		var stop := (i+0.986)/rows
		var a := l.lerp(ln,start)+level
		var b := r.lerp(rn,start)+level
		var c := l.lerp(ln,stop)+level
		var d := r.lerp(rn,stop)+level
		for j in columns:
			var low := (j+0.01)/columns
			var high := (j+0.99)/columns
			var color := paint.darkened(_rng.randf_range(0,0.095))
			if kind == "tiles" and j == 1:
				color = color.lerp(STRIPE,0.42)
			_face(a.lerp(b,low),a.lerp(b,high),c.lerp(d,high),c.lerp(d,low),color)

func _ground(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	if (b-a).cross(c-a).y > 0:
		_face(a,b,c,d,tint)
	else:
		_face(d,c,b,a,tint)

func _bank(a: Vector3,b: Vector3,u: Vector3,v: Vector3,kind: String) -> void:
	_box_cap(a,b)
	var curb := Color("#efdebf")
	_ground(a,a+u*0.24,b+v*0.24,b,curb)
	a += 0.24*u
	b += 0.24*v
	_box_cap(a,b)
	if kind == "water":
		return
	if kind == "beach":
		var c := a + u*13
		var d := b + v*13
		c.y = _sea_level-0.18
		d.y = c.y
		_ground(a,c,d,b,Color("#e9cc9e"))
		return
	var tint := Color("#98a767") if kind in ["hills","grass"] else Color("#bdaf9a")
	var near := 0.0
	if kind == "road":
		near = 8.0
		_ground(a,a+u*near,b+v*near,b,Color("#76767b"))
		for offset in [0.22,7.68]:
			var start: Vector3 = a+u*offset+UP*0.022
			var stop: Vector3 = b+v*offset+UP*0.022
			_ground(start,start+u*0.1,stop+v*0.1,stop,WHITE)
		var n := maxi(1,roundi(a.distance_to(b)/7))
		for i in n:
			_beam((a+u*4).lerp(b+v*4,(i+0.22)/n)+UP*0.02,(a+u*4).lerp(b+v*4,(i+0.74)/n)+UP*0.02,0.12,WHITE,0.01)
	var outer_a := a+u*40
	var outer_b := b+v*40
	if kind == "hills":
		outer_a.y += 12
		outer_b.y += 12
	_ground(a+u*near,outer_a,outer_b,b+v*near,tint)
	_ground(outer_a,outer_a+u*34-UP*17,outer_b+v*34-UP*17,outer_b,tint.darkened(0.25))
	_box_cap(a+u*near,outer_a)
	_box_cap(b+v*near,outer_b)

func _open_water(config: Dictionary) -> void:
	var world := get_parent()
	_water_tint = Color(config.water)
	_ocean.shader = preload("res://tide.gdshader")
	_ocean.set_shader_parameter("open_water",true)
	_ocean.set_shader_parameter("waves",world.weathering)
	_ocean.set_shader_parameter("speed",1.0 if world.motion else 0.0)
	_ocean.set_shader_parameter("sea",_water_tint.lerp(Color("#0b1b29"),0.78) if _rain else _water_tint)
	_ocean.set_shader_parameter("horizon",Color("#45607d") if _rain else Color("#b2def4"))
	var plane := PlaneMesh.new()
	plane.size = Vector2(8400,8400)
	plane.material = _ocean
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.position.y = _sea_level
	add_child(sea)

# Timed by position so preview, reload and the return trip agree.
func _process(_delta: float) -> void:
	var world := get_parent()
	var progress: float = 1.0 if world.career.reverse else world.distance_along/_length
	var phase := smoothstep(0.0,0.68,progress)
	if absf(phase-_phase)<0.004:
		return
	_phase = phase
	var warm := sin(phase*PI)
	var env: Environment = world.camera.environment
	var sky: ShaderMaterial = env.sky.sky_material
	var haze := Color("#eba584").lerp(Color("#c0daef"),phase)
	sky.set_shader_parameter("blue",Color("#243d78").lerp(_start_sky,phase))
	sky.set_shader_parameter("horizon",haze)
	sky.set_shader_parameter("cloud_top",Color("#ffcfaa").lerp(Color("#fff8e8"),phase))
	sky.set_shader_parameter("cloud_base",Color("#946879").lerp(Color("#a5b4c9"),phase))
	env.fog_light_color = haze
	env.ambient_light_energy = 0.43 + phase*0.22
	_surface.set_shader_parameter("lamplight",1.2*(1.0-smoothstep(0.0,0.34,phase)))
	world.sun.light_energy = 0.21 + phase*0.37
	world.sun.light_color = Color("#ffa873").lerp(Color("#ffdeac"),phase)
	var sun_direction := Vector3(-0.58,0.08+phase*0.64,-0.8).normalized()
	sky.set_shader_parameter("sun_direction",sun_direction)
	world.sun.look_at_from_position(Vector3.ZERO,-sun_direction)
	_ocean.set_shader_parameter("sea",Color("#162e52").lerp(_water_tint,phase))
	_ocean.set_shader_parameter("horizon",haze.lerp(Color("#ffc48a"),warm*0.42))
