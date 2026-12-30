extends RefCounted

# The same route points drive the ground, directions, sight markers and camera.
# North is -Z. The sea is at y=0. Distances are shortened for the game.
const START := Vector3(22.5, 1.6, 234)
const VIEW := Vector3(-87, 42, -198)
const FORT := Vector3(19.5, 1.6, 211)
const SPAN := Vector3(7.5, 22, 0)
const Waterfront = preload("res://waterfront.gd")
const Wharf = preload("res://wharf.gd")
const Embarcadero = preload("res://embarcadero.gd")
const Streets = preload("res://streets.gd")
const HANDS := Vector3(17.95,1.6,208.77)
const END_OF_FORT := Vector3(23.5,1.6,242)
const QUAY := [HANDS, Vector3(17.95,1.6,213.4), START, Vector3(22.5,1.6,245.8), Vector3(23,1.6,248.3),
	Vector3(25.1,1.6,249.8), Vector3(29,1.6,250), Vector3(75,1.6,250),
	Vector3(91,1.6,250.7), Vector3(100,1.6,250.7), Vector3(110,1.6,250), Vector3(135,1.6,250),
	Vector3(141,1.6,251), Vector3(148,1.6,255), Vector3(152,1.6,256)]
const ROUTE := [
	# Fort Point and Marine Drive
	["quay", 0, START, FORT, Vector3(20.5,1.6,209.5), Vector3(22.5,1.6,209.5),
		Vector3(23.5,1.6,211), END_OF_FORT, Vector3(23.65,1.6,247.55), Vector3(24.94,1.6,249.25),
		Vector3(28.5,1.6,249.6), Vector3(74,1.6,249.6), Vector3(86,1.6,252),
		Vector3(94,1.6,254), Vector3(96,1.6,256), Vector3(96,1.6,263)],
	["wood", 1.55, Vector3(96,5.8,273), Vector3(96,5.8,276),
		Vector3(102,9.8,284), Vector3(102,9.8,287), Vector3(97,13.6,295)],
	["walk", 1.75, Vector3(94,14,298), Vector3(88,14.4,298),
		Vector3(77,15,290), Vector3(69,15,288)],
	["lane", 3.05, Vector3(55,15.2,290), Vector3(43,15.5,288),
		Vector3(28,15.7,282), Vector3(18,15.7,282), Vector3(12,15.8,286)],
	["walk", 2.05, Vector3(12,16,291), Vector3(16,18.5,297),
		Vector3(16,20.5,303), Vector3(13,22,307), Vector3(9,22,307),
		Vector3(7.5,22,304), Vector3(7.5,22,300)],
	# The east sidewalk widens out around each tower.
	["bridge", 1.9, Vector3(7.5,22,150), Vector3(11.3,22,144),
		Vector3(11.3,22,136), Vector3(7.5,22,130), SPAN,
		Vector3(7.5,22,-130), Vector3(11.3,22,-136), Vector3(11.3,22,-144),
		Vector3(7.5,22,-150), Vector3(7.5,22,-300)],
	# Vista Point, the enclosed path under the highway and the west lot
	["exit", 1.9, Vector3(7.5,22,-304), Vector3(10,22,-307),
		Vector3(24,22,-307), Vector3(28,22,-303), Vector3(28,22,-290),
		Vector3(25,22,-286)],
	["steps", 1.8, Vector3(11,15,-286)],
	["tunnel", 1.8, Vector3(-11,15,-286)],
	["steps", 1.8, Vector3(-25,22,-286)],
	["lot", 1.85, Vector3(-42,22,-286), Vector3(-47,22,-289), Vector3(-51,22,-289)],
	# Cypress grove, hillside trail and Conzelman Road
	["dirt", 1.55, Vector3(-56,22.7,-286), Vector3(-58,23,-281),
		Vector3(-55,24,-274), Vector3(-57,25.5,-269), Vector3(-62,27,-265),
		Vector3(-65,28,-259), Vector3(-72,30,-256), Vector3(-80,32,-258),
		Vector3(-89,34,-255), Vector3(-92,35,-250)],
	["road", 1.8, Vector3(-92,36,-243), Vector3(-96,37,-235), Vector3(-96,37,-228)],
	["plaza", 2.8, Vector3(-96,37,-221)],
	["wood", 1.85, Vector3(-96,39.5,-215)],
	["ridge", 1.85, Vector3(-95,40,-209), Vector3(-93,41,-205),
		Vector3(-91,42,-202)],
	["lookout", 3.2, VIEW]
]

var curve := Curve3D.new()
var sections: Array[Dictionary] = []
var sights: PackedFloat32Array
var length: float
var targets: Array[Vector3] = []
var names: Array = []
var route: String
var split_at := 0.0
var west: Curve3D
var east: Curve3D

func _init(kind := "bridge", reverse := false, path: Array = []) -> void:
	route = kind
	curve.bake_interval = 0.4
	if kind == "custom":
		# Keep one forward curve in both directions so scenery stays on its bank.
		for p in path:
			curve.add_point(Vector3(p[0],p[1],p[2]))
		length = curve.get_baked_length()
		names = [0,1,2]
		place_markers(reverse)
		return
	if kind == "bridge":
		_bridge(START)
		targets = [FORT, SPAN, VIEW]
		names = [0,1,2]
	else:
		var west_shore := QUAY + Waterfront.POINTS
		var city := west_shore + Streets.POINTS.slice(1)
		var california: Vector3 = city.back()
		if kind == "city":
			# Leave from the same line where the return from Marin finished.
			_add(city.slice(0 if reverse else city.find(START)))
			if reverse:
				targets = [HANDS, Waterfront.GREEN, Streets.STEPS]
				names = [0,3,4]
			else:
				targets = [Waterfront.GREEN, Streets.STEPS, california]
				names = [3,4,5]
		elif kind == "full":
			city.reverse()
			_to_overlook(city)
			targets = [Streets.STEPS, Waterfront.GREEN, HANDS, SPAN, VIEW]
			names = [4,3,0,1,2]
			if reverse:
				targets = [california, Streets.STEPS, Waterfront.GREEN, HANDS, SPAN]
				names = [5,4,3,0,1]
		else:
			var shore := [Streets.FORK] + Wharf.POINTS + Embarcadero.POINTS.slice(1)
			if kind == "bay":
				var hill := Streets.POINTS.slice(1)
				hill.reverse()
				_add(hill + shore)
				targets = [Wharf.AQUATIC, Wharf.PIER, Embarcadero.FERRY]
				names = [6,7,8]
			else:
				shore.reverse()
				west_shore.reverse()
				var waterfront := shore + west_shore
				targets = [Embarcadero.FERRY, Wharf.PIER, Wharf.AQUATIC, Waterfront.GREEN]
				names = [8,7,6,3]
				if reverse:
					targets.push_front(Embarcadero.BAY)
					names.push_front(9)
				if kind == "both":
					_to_overlook(waterfront)
					targets.append_array([HANDS, SPAN])
					names.append_array([0,1])
					if not reverse:
						targets.append(VIEW)
						names.append(2)
				else:
					_add(waterfront)
					if not reverse:
						targets.append(HANDS)
						names.append(0)
	length = curve.get_baked_length()
	for sight in targets:
		sights.append(curve.get_closest_offset(sight))

# Put the first checkpoint a little way down the path so standing at the
# start never earns one. The third checkpoint is the finish in each direction.
func place_markers(reverse: bool) -> void:
	sights = PackedFloat32Array([0.0 if reverse else length*0.1,length*0.5,length*0.9 if reverse else length])
	targets.clear()
	for offset in sights:
		targets.append(at(offset))

func _add(points: Array) -> void:
	for point in points:
		curve.add_point(point)

func _to_overlook(points: Array) -> void:
	_add(points)
	split_at = curve.get_baked_length()
	east = curve.duplicate()
	_bridge(HANDS)
	west = Curve3D.new()
	west.bake_interval = curve.bake_interval
	for i in range(points.size()-1,curve.point_count):
		west.add_point(curve.get_point_position(i))

func _bridge(origin: Vector3) -> void:
	if not curve.point_count:
		curve.add_point(origin)
	var last := origin
	if origin == HANDS:
		for p in [Vector3(18.35,1.6,211.2),Vector3(21.9,1.6,212.4),Vector3(23.5,1.6,214.6)]:
			curve.add_point(p)
			last = p
	for section in ROUTE:
		# Rejoin the original eastbound lane at the end of the fort wall.
		var start: int = section.find(END_OF_FORT) if origin == HANDS and section[0] == "quay" else 2
		for i in range(start,section.size()):
			var point: Vector3 = section[i]
			if last == point or point == START:
				continue
			sections.append({"a": last, "b": point, "width": section[1], "kind": section[0]})
			curve.add_point(point)
			last = point

# The same strip of pavement leads to the handprints and back out to the
# stairs. Project onto the active leg so the guide never skips the turn.
func locate(point: Vector3, bridge_leg: bool, previous := -1.0) -> float:
	if split_at == 0:
		var offset := curve.get_closest_offset(point)
		# Two parts of a photographed walk can meet. Stay on the current
		# leg at a crossing rather than jumping to the other end of the run.
		if route == "custom" and previous >= 0 and absf(offset-previous) > 6:
			var nearest := previous
			var best := at(previous).distance_squared_to(point)
			for i in range(-8,9):
				var sample := clampf(previous+i*0.25,0,length)
				var d := at(sample).distance_squared_to(point)
				if d < best:
					best = d
					nearest = sample
			return nearest
		return offset
	if bridge_leg:
		return split_at + west.get_closest_offset(point)
	return east.get_closest_offset(point)

func at(distance: float) -> Vector3:
	return curve.sample_baked(clampf(distance, 0, length))

func bearing(distance: float) -> float:
	var ahead := at(distance + 4.0) - at(distance - 1.5)
	return atan2(-ahead.x, -ahead.z)

func return_angle(distance: float) -> float:
	var ahead := at(distance - 4.0) - at(distance + 1.5)
	return atan2(-ahead.x, -ahead.z)

# Pause on the view from the seawall before turning back toward the pier.
func coast_view(distance: float) -> float:
	var point := at(distance)
	if point.z > 247 and point.z < 254:
		return smoothstep(32,50,point.x) * (1.0-smoothstep(63,82,point.x))
	return 0.0

func ridge_view(z: float) -> float:
	return smoothstep(-255,-247,z) * (1.0-smoothstep(-240,-225,z))

# Look across the bay and down the slope from Conzelman Road.
func view_angle(distance: float) -> float:
	var angle := bearing(distance)
	var point := at(distance)
	if route in ["city","custom"]:
		return angle
	if route == "bay" or route == "waterfront" or route == "both" and distance < split_at:
		return shore_angle(angle,point,route == "bay")
	if route == "full" and distance < split_at:
		return toward_fort(angle,point)
	if point.x > 23 and point.x < 25 and point.z < 247:
		var city := smoothstep(211,225,point.z) * (1.0-smoothstep(232,247,point.z))
		angle = lerp_angle(angle, -1.64, city)
	elif point.z > 247 and point.z < 254:
		angle = lerp_angle(angle, 0.69, coast_view(distance))
	elif point.z < 73 and point.z > 14 and point.x > 5:
		var bay := smoothstep(14,36,point.z) * (1.0-smoothstep(50,73,point.z))
		angle = lerp_angle(angle, -1.92, bay)
	elif point.x < -81 and point.z < -224:
		angle = lerp_angle(angle, -2.06, ridge_view(point.z))
	return lerp_angle(angle, -2.54, smoothstep(length-8,length-0.3,distance))

# Match the looks across the beach and toward the south tower in the walk.
func toward_fort(angle: float, point: Vector3) -> float:
	if point.x > 100 and point.x < 660:
		var glance := smoothstep(108,170,point.x) * (1.0-smoothstep(332,390,point.x))
		glance += 0.55*smoothstep(490,535,point.x)*(1.0-smoothstep(580,630,point.x))
		return lerp_angle(angle,atan2(point.x,point.z-55.0),glance*0.76)
	if point.x < 100:
		return lerp_angle(angle,0.65,0.82*smoothstep(32,50,point.x)*(1.0-smoothstep(68,99,point.x)))
	return angle

# A glance at the floating docks on the outside of Pier 39, then a turn
# across the water at Rincon Park. The runner stays on the trail.
func shore_angle(angle: float, point: Vector3, eastbound: bool) -> float:
	if point.x < Streets.FORK.x:
		return angle if eastbound else toward_fort(angle,point)
	if absf(point.x-Wharf.PIER.x) < 3.0:
		var docks := 1.0-smoothstep(3,11,absf(point.z-Wharf.PIER.z))
		return lerp_angle(angle,PI/2,docks*0.78)
	if point.x > Embarcadero.FERRY.x:
		var view := 1.0-smoothstep(2,23,point.distance_to(Embarcadero.BAY))
		return lerp_angle(angle,Embarcadero.VIEW_ANGLE,view)
	if absf(point.z-Wharf.AQUATIC.z) < 3:
		var beach := 1.0-smoothstep(5,28,absf(point.x-Wharf.AQUATIC.x))
		return lerp_angle(angle,0,beach*0.44)
	return angle
