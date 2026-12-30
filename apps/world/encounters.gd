extends Node3D
## Encounters use the trail's absolute offsets, even when starting in Marin.
## They only report a time penalty. No physics bodies block the runner.

const Walker = preload("res://walker.gd")
const Trail = preload("res://trail.gd")
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const INK := Color("#203141")
const STEEL := Color("#bbc6c9")
const ORANGE := Color("#eda335")
var _trail: Trail
var _motion := true
var _direction := 1.0
var _entries: Array[Dictionary] = []
var _builder := Walker.new()

func build(trail: Trail, entries: Array, reverse: bool, motion: bool) -> void:
	_trail = trail
	_direction = -1.0 if reverse else 1.0
	_motion = motion
	if not _builder.get_parent():
		add_child(_builder)
		_builder.cloth.vertex_color_use_as_albedo = true
	for entry in _entries:
		if entry.node:
			entry.node.queue_free()
	_entries.clear()
	# Place actors on straight stretches with room for a clear passing lane.
	var sites := _sites(trail)
	if reverse:
		sites.reverse()
	for i in entries.size():
		var index := roundi(float(i)*(sites.size()-1)/maxi(1,entries.size()-1))
		_entries.append({"kind": entries[i].type, "color": Color(entries[i].color),
			"offset": sites[index], "node": null, "people": [], "wings": [], "wheels": []})

func _sites(trail: Trail) -> PackedFloat32Array:
	if trail.route == "custom":
		# Use both halves of any length of path, leaving the start, gold
		# markers and finish clear even on a very short walk.
		var positions := PackedFloat32Array()
		var count := maxi(1,floori(trail.length / 32.0))
		for i in count:
			var along := (i+0.5)/count*0.32
			positions.append(trail.length*(0.14+along))
			positions.append(trail.length*(0.54+along))
		positions.sort()
		return positions
	if trail.route != "bridge":
		var candidates := PackedFloat32Array()
		# Keep the handprints, stairs, hairpins and gold markers clear.
		for d in range(20,int(trail.length)-20,19):
			var p := trail.at(d)
			if p.x < 110 and p.z > 225 or absf(d-trail.split_at) < 40:
				continue
			var rise := trail.at(d+7)-trail.at(d-7)
			if rise.length() < 13.8 or absf(rise.y) > 2.2:
				continue
			var clear := true
			for offset in trail.sights:
				if absf(offset-d) < 10:
					clear = false
			if clear:
				candidates.append(d)
		return candidates
	var sites := PackedFloat32Array([14.0])
	for point in [Vector3(82,1.6,251), Vector3(51,15.3,289)]:
		sites.append(trail.curve.get_closest_offset(point))
	for z in range(270,-281,-14):
		if absf(absf(z)-140) > 20 and not (z >= 8 and z <= 80):
			sites.append(trail.curve.get_closest_offset(Vector3(7.5,22,z)))
	sites.append(trail.curve.get_closest_offset(Vector3(-37,22,-286)))
	sites.append(trail.curve.get_closest_offset(Vector3(-96,37,-231)))
	return sites

func update_run(delta: float, player: Vector3, distance_along: float, clock: float, hit: Array) -> int:
	for i in _entries.size():
		var entry := _entries[i]
		var gap: float = (entry.offset-distance_along)*_direction
		if gap < -8 or gap > 48 or hit.has(i):
			if entry.node:
				entry.node.queue_free()
				entry.node = null
				entry.people.clear()
				entry.wings.clear()
				entry.wheels.clear()
			continue
		if not entry.node:
			_spawn(entry)
		var actor: Node3D = entry.node
		var kind: String = entry.kind
		var time := clock if _motion else 0.0
		var lateral: float = [0.0,-0.69,0.63,-0.28,0.25][i%5]
		var travel := 0.0
		if kind == "gull":
			lateral = sin(time*1.61+i)*0.91
		elif kind == "bike":
			lateral += sin(time*1.35+i)*0.19
			# Couple oncoming motion to the runner's advance so a pause or a
			# slow approach never makes a cyclist turn around inside a barrier.
			travel = 5.0*tanh(gap*0.08) if _motion else 0.0
		elif kind == "tourists":
			lateral = clampf(lateral+sin(time*0.92+i)*0.23,-0.72,0.72)
			travel = gap*0.075 if _motion else 0.0
		var station: float = entry.offset+_direction*travel
		var at := _trail.at(station)
		var axis := (_trail.at(station+0.35)-_trail.at(station-0.35)).slide(UP).normalized()*_direction
		actor.rotation.y = atan2(axis.x,axis.z)
		actor.position = at + axis.cross(UP)*lateral
		if _motion:
			_animate(entry,delta,time,travel)
		var relative := player-actor.position
		var half_width := 0.77 if kind == "tourists" else 0.53
		var half_depth := 0.84 if kind == "bike" else 0.5
		if absf(gap) < 1.5 and absf(relative.y) < 0.44 and absf(relative.dot(axis)) < half_depth \
				and absf(relative.dot(axis.cross(UP))) < half_width:
			actor.visible = false
			return i
	return -1

func _spawn(entry: Dictionary) -> void:
	var actor := Node3D.new()
	entry.node = actor
	add_child(actor)
	var color: Color = entry.color
	match entry.kind:
		"bike":
			_cyclist(entry,color)
		"tourists":
			var left := _visitor(entry,color,Color("#f1bd46"))
			_builder._begin()
			_builder._piece(left.cap, Vector3(0,0.24,-0.006),Vector3(0.62,0.045,0.648))
			for side: int in [-1,1]:
				_builder._piece(Walker.HAIR, Vector3(side*0.152,0.026,0.064),Vector3(0.13,0.39,0.243))
			_builder._finish(left.head,Vector3(0.57,0.61,0.6))
			left.position.x = -0.345
			left.rotation.y = -0.12
			var right := _visitor(entry,color.lerp(Color("#f2b34a"),0.72),INK)
			_glasses(right)
			right.position.x = 0.345
			right.rotation.y = 0.12
			right.scale = Vector3.ONE*0.94
			right.phase = PI
		"photo":
			_photographer(entry,color)
		"gull":
			_gull(entry,color)
	_animate(entry,0.0,0.0,0.0)

func _visitor(entry: Dictionary, color: Color, cap: Color) -> Walker:
	var person := Walker.new()
	entry.node.add_child(person)
	entry.people.append(person)
	var cycling: bool = entry.kind == "bike"
	var touring: bool = entry.kind == "tourists"
	person.beard = touring and entry.people.size()==2
	if cycling:
		person.skin = Color("#945a41")
	elif touring:
		person.skin = Color("#e5ad84") if person.beard else Color("#8a5842")
	person.build({"jacket": color.to_html(false)}, {
		"capColor": cap.to_html(false), "backpack": touring, "shorts": cycling,
		"shirt": cycling or touring, "shoes": true, "shoeColor": "#eef2df"})
	return person

func _glasses(person: Walker) -> void:
	_builder._begin()
	_builder._piece(INK,Vector3(0,0.161,-0.177),Vector3(0.321,0.029,0.034),4)
	for side: int in [-1,1]:
		_builder._piece(INK,Vector3(side*0.076,0.135,-0.185),Vector3(0.13,0.083,0.043))
		_builder._piece(Color("#5da4b7"),Vector3(side*0.076,0.141,-0.201),Vector3(0.109,0.06,0.021))
	_builder._finish(person.head,Vector3(0.57,0.61,0.6))

func _animate(entry: Dictionary, delta: float, time: float, travel: float) -> void:
	match entry.kind:
		"tourists":
			for person: Walker in entry.people:
				person.animate(delta,1.05,true)
		"photo":
			var photographer: Walker = entry.people[0]
			photographer.animate(delta,0,true)
			photographer.shoulders[0].rotation = Vector3(0.43,0,-2.29+0.21*sin(time*4.8))
			photographer.elbows[0].rotation.x = 0.33
			photographer.shoulders[1].rotation = Vector3(0.52,0,0.035)
			photographer.elbows[1].rotation = Vector3(1.94,0,-0.35)
		"bike":
			_pedal(entry,-travel)
		"gull":
			for wing: Node3D in entry.wings:
				wing.rotation.z = signf(wing.position.x)*(0.19+sin(time*7.4)*0.51)
			entry.flock.position.y = 0.75+0.12*sin(time*3.7)

func _photographer(entry: Dictionary, color: Color) -> void:
	var person := _visitor(entry,color,Color("#d6be8d"))
	_builder._begin()
	for side: int in [-1,1]:
		_builder._piece(INK,Vector3(side*0.093,0.364,-0.155),Vector3(0.024,0.221,0.022),4,1.0,0.06,-side*0.37)
	_builder._piece(INK,Vector3(0,0.267,-0.234),Vector3(0.318,0.189,0.13),4)
	_builder._piece(STEEL,Vector3(0,0.327,-0.239),Vector3(0.327,0.05,0.137),4)
	_builder._piece(INK,Vector3(0,0.367,-0.23),Vector3(0.13,0.067,0.111),4)
	_builder._piece(STEEL,Vector3(0,0.258,-0.312),Vector3(0.176,0.174,0.123))
	_builder._piece(INK,Vector3(0,0.258,-0.352),Vector3(0.143,0.139,0.099))
	_builder._piece(Color("#87cbd5"),Vector3(0.022,0.278,-0.399),Vector3(0.048,0.046,0.016))
	_builder._finish(person.chest)
	# A speech bubble in the scene travels with the visitor.
	_builder._begin()
	_builder._piece(Color.WHITE,Vector3(0,2.18,0),Vector3(1.26,0.44,0.11),4,1.0,0.24)
	_builder._piece(Color.WHITE,Vector3(0.14,1.95,0),Vector3(0.18,0.17,0.076),4,1.0,0.08,PI/4)
	_builder._finish(entry.node)
	var words := Label3D.new()
	words.position = Vector3(0,2.18,-0.071)
	words.rotation.y = PI
	words.font_size = 64
	words.pixel_size = 0.0048
	words.modulate = INK
	words.outline_size = 0
	words.text = "Photo?"
	words.double_sided = false
	entry.node.add_child(words)

func _cyclist(entry: Dictionary, color: Color) -> void:
	var person := _visitor(entry,color,color)
	_glasses(person)
	_builder._begin()
	_builder._piece(color,Vector3(0,0.337,0.013),Vector3(0.456,0.239,0.538),12,0.87,0.39)
	for side: int in [-1,1]:
		_builder._piece(INK,Vector3(side*0.078,0.433,0.015),Vector3(0.048,0.047,0.345))
		_builder._piece(INK,Vector3(side*0.183,0.125,-0.057),Vector3(0.031,0.251,0.027),4)
	_builder._finish(person.head,Vector3(0.57,0.61,0.6))
	person.hips.position = Vector3(0,0.995,0.158)
	person.chest.rotation.x = -0.61
	person.head.rotation.x = 0.46
	person.shade.visible = false
	for i in 2:
		person.shoulders[i].rotation.x = 1.035
		person.elbows[i].rotation.x = 0.91
	# Front and rear wheels rotate independently of the diamond frame.
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = INK
	var tire := TorusMesh.new()
	tire.inner_radius = 0.291
	tire.outer_radius = 0.346
	tire.rings = 24
	tire.ring_segments = 6
	tire.material = rubber
	var rear := Vector3(0,0.347,0.52)
	var front := Vector3(0,0.347,-0.52)
	for hub: Vector3 in [rear,front]:
		var wheel := Node3D.new()
		entry.node.add_child(wheel)
		entry.wheels.append(wheel)
		wheel.position = hub
		var rim := MeshInstance3D.new()
		rim.mesh = tire
		rim.rotation.z = PI/2
		wheel.add_child(rim)
		_builder._begin()
		for i in 6:
			var axle := UP.rotated(X,i*PI/6)*0.302
			_strut(-axle,axle,0.009,STEEL)
		_builder._finish(wheel)
	var seat := Vector3(0,0.907,0.164)
	var center := Vector3(0,0.343,0.02)
	var stem := Vector3(0,0.813,-0.39)
	var handle := Vector3(0,1.039,-0.488)
	_builder._begin()
	for pair in [[seat,center],[center,stem],[stem,seat-UP*0.14],[stem,handle]]:
		_strut(pair[0],pair[1],0.057,color)
	for side: int in [-1,1]:
		var x := X*0.04*side
		_strut(rear+x,center+x,0.024,INK)
		_strut(rear+x,seat-UP*0.122,0.024,color)
		_strut(front+x,stem,0.035,color)
		_strut(handle+X*side*0.17,handle+X*side*0.31,0.046,INK)
	_strut(handle-X*0.19,handle+X*0.19,0.033,STEEL)
	_builder._piece(INK,seat,Vector3(0.19,0.055,0.265))
	_builder._piece(Color("#fff5bd"),handle-UP*0.069,Vector3(0.087,0.087,0.12))
	_builder._finish(entry.node)

# Two-link inverse kinematics keeps both shoes on opposite pedals.
func _pedal(entry: Dictionary, distance: float) -> void:
	var person: Walker = entry.people[0]
	for i in 2:
		entry.wheels[i].rotation.x = -distance/0.346
		var phase := distance*1.94+i*PI
		var foot := Vector2(-0.56+0.147*cos(phase),-0.074+0.147*sin(phase))
		var reach := foot.length()
		var a := Walker.THIGH
		var b := Walker.SHIN
		var hip := atan2(-foot.y,-foot.x)+acos((a*a+reach*reach-b*b)/(2*a*reach))
		var knee := -acos((reach*reach-a*a-b*b)/(2*a*b))
		person.thighs[i].rotation.x = hip
		person.calves[i].rotation.x = knee
		person.shoes[i].rotation.x = -hip-knee

func _strut(a: Vector3, b: Vector3, width: float, paint: Color) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(UP if absf(axis.y)<0.99 else X).normalized()
	_builder.batch.set_color(paint)
	for i in 5:
		var p := side.rotated(axis,i*TAU/5)*width*0.5
		var q := side.rotated(axis,(i+1)*TAU/5)*width*0.5
		_builder._triangle(a+p,b+p,b+q)
		_builder._triangle(a+p,b+q,a+q)

func _gull(entry: Dictionary, color: Color) -> void:
	var body := Node3D.new()
	entry.node.add_child(body)
	entry.flock = body
	_builder._begin()
	_builder._piece(color,Vector3.ZERO,Vector3(0.206,0.197,0.55))
	_builder._piece(color,Vector3(0,0.069,-0.223),Vector3(0.167,0.17,0.201))
	_builder._piece(ORANGE,Vector3(0,0.052,-0.349),Vector3(0.063,0.046,0.141))
	_builder._piece(color.darkened(0.09),Vector3(0,0.039,0.274),Vector3(0.24,0.035,0.222),4)
	for side: float in [-1.0,1.0]:
		_builder._piece(INK,Vector3(side*0.068,0.098,-0.277),Vector3.ONE*0.032)
		_builder._piece(ORANGE,Vector3(side*0.047,-0.063,0.176),Vector3(0.043,0.029,0.151),4)
	_builder._finish(body)
	for side: float in [-1.0,1.0]:
		var wing := Node3D.new()
		body.add_child(wing)
		entry.wings.append(wing)
		wing.position.x = side*0.069
		_builder._begin()
		_builder._piece(color.darkened(0.13),Vector3(side*0.163,0.04,0),Vector3(0.366,0.056,0.26),6,1.0,0.19,side*0.2)
		_builder._piece(color.darkened(0.19),Vector3(side*0.438,0.045,0.053),Vector3(0.31,0.044,0.186),6,1.0,0.2,-side*0.24)
		for i in 3:
			_builder._piece(INK,Vector3(side*(0.615-i*0.034),0,i*0.062),Vector3(0.195,0.027,0.058),4,1.0,0.13,-side*0.18)
		_builder._finish(wing)
