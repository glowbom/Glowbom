extends RefCounted

# The same route points drive the ground, directions, sight markers and camera.
# North is -Z. The sea is at y=0. Distances are shortened for the game.
const START := Vector3(22.5, 1.6, 234)
const VIEW := Vector3(-87, 42, -198)
const FORT := Vector3(19.5, 1.6, 211)
const SPAN := Vector3(7.5, 22, 0)
const ROUTE := [
	# Fort Point and Marine Drive
	["quay", 0, START, FORT, Vector3(20.5,1.6,209.5), Vector3(22.5,1.6,209.5),
		Vector3(23.5,1.6,211), Vector3(23.5,1.6,242), Vector3(24.5,1.6,247),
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

func _init() -> void:
	curve.bake_interval = 0.4
	curve.add_point(START)
	var last := START
	for section in ROUTE:
		for i in range(2,section.size()):
			var point: Vector3 = section[i]
			if last == point:
				continue
			sections.append({"a": last, "b": point, "width": section[1], "kind": section[0]})
			curve.add_point(point)
			last = point
	length = curve.get_baked_length()
	for sight in [FORT, SPAN, VIEW]:
		sights.append(curve.get_closest_offset(sight))

func at(distance: float) -> Vector3:
	return curve.sample_baked(clampf(distance, 0, length))

func bearing(distance: float) -> float:
	var ahead := at(distance + 4.0) - at(distance - 1.5)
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
