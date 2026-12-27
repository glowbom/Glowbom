extends RefCounted
## A visit is local to the room. Only the company clock can pay for work,
## award focus or end a day. Poses reuse the active pack's walking and gym clips.
const Map := preload("res://loft_map.gd")
const Routine := preload("res://routine.gd")
const Motion := preload("res://motion.gd")
const SPEED := 1.53
const STOPS := {
	"desk":Vector3.ZERO, "bed":Vector3(-.98,0,1.96), "restroom":Vector3(.34,0,2.98),
	"lunch":Vector3(1.65,0,2.35), "exercise":Routine.MAT
}
const NAMES := {"exercise":"Gym","lunch":"Table","bed":"Bed","restroom":"Restroom","desk":"Desk"}
const PROMPTS := {"exercise":"Exercise","lunch":"Eat lunch","bed":"Take a rest","restroom":"Use restroom","desk":"Sit at desk"}
const TIMES := {"stand":.65,"wake":1.3,"desk":.65,"exercise":4.8,"lunch":4.2,"bed":4.8,"restroom":3.2}
const VERBS := {"stand":"Standing up","wake":"Getting up","desk":"Sitting down","exercise":"Exercising","lunch":"Lunch break","bed":"Resting","restroom":"Taking a break"}
const TOUR := ["exercise","lunch","restroom","bed"]
const HITS := {
	"desk":AABB(Vector3(-1.53,.59,-1.37),Vector3(3.06,.22,1.08)),
	"bed":AABB(Vector3(-2.72,0,.84),Vector3(1.43,.62,2.22)),
	"lunch":AABB(Vector3(1.9,0,2.),Vector3(1.31,.88,.87)),
	"restroom":AABB(Vector3(-.16,0,3.43),Vector3(1,2.28,.16)),
	"exercise":AABB(Vector3(.91,0,.603),Vector3(1.85,.1,.814))
}
var map := Map.new()
var routine := Routine.new()
var stops := STOPS.duplicate()
var point := Vector3.ZERO
var path := PackedVector3Array()
var destination := ""
var action := ""
var progress := 0.
var clip_progress := 0.
var finished := false
var after := ""
var wandering := false
var private_break := false
var _delay := 0.
var _angle := 0.
var _time := 0.
var _swing := 0.
var _stride := 0.
var _next := 0
var _queued := ""
var _floor_target := Vector3.INF
var _blocked := 0.
var blocked: bool:
	get: return _blocked>0.

func start(day: int, activity: String, phase: float) -> void:
	stops.desk = map.desk_exit()
	point = stops.desk
	routine.workout = day-1
	var source := Motion.clip("founder.exercise",routine.workout)
	if source.has("anchor"):
		var a: Array = source.anchor
		stops.exercise = Vector3(a[0],0,a[2])
	if activity=="arrive" and phase<.54 and map.can_stand(stops.bed):
		point = stops.bed
		_begin("wake")
		progress = phase/.54
	elif activity in ["lunch","exercise"] and phase>=.26 and phase<=.74 and map.can_stand(stops[activity]):
		point = stops[activity]
		_begin(activity)
		progress = clampf((phase-.24)/.52,0.,1.) if activity=="exercise" else clampf((phase-.29)/.42,0.,1.)
	else:
		_begin("stand")
	step(0.,Vector3.ZERO)

func start_standing(day: int, at: Vector3, yaw: float) -> void:
	start(day,"desk",0.)
	at.z = minf(at.z,3.22)
	if map.can_stand(at):
		action = ""
		point = at
		_angle = yaw
		_stand()

func nearby() -> String:
	var best := ""
	var radius := .82
	for key in stops:
		var distance := point.distance_to(stops[key])
		if distance<radius:
			best = key
			radius = distance
	return best

func prompt(bedtime: bool) -> String:
	if action or path or wandering:
		return ""
	var key := nearby()
	return "End day" if bedtime and key=="bed" else PROMPTS.get(key,"")

func status() -> String:
	if blocked:
		return "No clear path"
	if _queued in NAMES:
		return "Up next · "+NAMES[_queued]
	if action:
		return VERBS[action]
	if path:
		return "Walking to "+NAMES[destination] if destination else "Walking"
	return "Wandering" if wandering else ""

func toggle_wander() -> void:
	wandering = not wandering
	_delay = .1
	_queued = ""
	path.clear()
	destination = ""
	after = ""

func go(place: String, command := "") -> void:
	if not stops.has(place):
		return
	wandering = false
	after = command
	_visit(place)

func _visit(place: String) -> void:
	if action:
		_queued = place
		return
	_route(stops[place],place)

func _route(target: Vector3, place: String) -> void:
	path = map.route(point,target)
	destination = place
	_blocked = 0.
	if not path:
		if point.distance_to(target)<.035 and place:
			_begin(place)
		elif not point.is_equal_approx(target):
			_blocked = 1.4
			_delay = 1.5
			destination = ""
			after = ""

func tap(camera: Camera3D, screen: Vector2, device: String) -> void:
	var ray := camera.project_ray_normal(screen)
	var origin := camera.project_ray_origin(screen)
	var hit: Variant = Plane(Vector3.UP,0.).intersects_ray(origin,ray)
	var nearest := origin.distance_to(hit) if hit is Vector3 else INF
	var place := ""
	var volumes := HITS.duplicate()
	if Motion.clip("founder.exercise",routine.workout).has("anchor"):
		volumes["bar"] = AABB(stops.exercise-Vector3(.48,0,.42),Vector3(.96,2.36,.84))
	for key in volumes:
		var intersection: Variant = volumes[key].intersects_ray(origin,ray)
		if intersection is Vector3 and origin.distance_to(intersection)<nearest:
			nearest = origin.distance_to(intersection)
			place = "exercise" if key=="bar" else key
	if place and place!="desk":
		go(place)
	elif device or place=="desk":
		go("desk",device)
	elif hit is Vector3:
		wandering = false
		after = ""
		if action:
			_queued = "floor"
			_floor_target = hit
		else:
			_route(hit,"")

func _begin(id: String) -> void:
	action = id
	progress = 0.
	destination = ""
	path.clear()

func _finish() -> void:
	finished = action=="desk"
	if action=="restroom":
		_angle = 0.
	elif action=="wake" or action=="bed" or action=="lunch":
		_angle = -PI*.5
	elif action=="exercise":
		_angle = routine.yaw
	action = ""
	private_break = false
	var day := routine.workout
	routine = Routine.new()
	routine.workout = day
	_stand(0. if finished else 1.)
	_delay = 1.3
	if _queued and not finished:
		var place := _queued
		_queued = ""
		if place=="floor":
			_route(_floor_target,"")
		else:
			_visit(place)

func _stand(amount := 1.) -> void:
	routine.away = amount
	routine.rise = amount
	routine.origin = point
	routine.yaw = _angle
	routine.stride = _stride
	routine.walk = _swing
	routine.breath = sin(_time*2.45)
	var gait := Motion.clip("founder.walk")
	routine.pose = Motion.sample(gait,fposmod(_stride/TAU,1.)) if gait and _swing>0. else {}
	routine.weight = _swing

func _sample() -> void:
	var p := progress
	_swing = 0.
	match action:
		"desk","stand":
			_stand(smoothstep(0.,1.,p) if action=="stand" else 1.-smoothstep(.18,1.,p))
			routine.yaw = lerp_angle(_angle,0.,smoothstep(0.,.35,p))
			routine.origin *= routine.rise
		"wake":
			routine.sample("arrive",p*.54)
			routine.origin = routine.origin.lerp(point,smoothstep(.74,1.,p))
		"exercise","lunch":
			var start := .24 if action=="exercise" else .29
			clip_progress = lerpf(start,1.-start,p)
			routine.sample(action,clip_progress)
			var contact := smoothstep(0.,.09,minf(p,1.-p))
			routine.origin = point.lerp(routine.origin,contact)
			routine.yaw = lerp_angle(_angle,routine.yaw,smoothstep(0.,.085,p))
		"bed":
			routine.sample("sleep",.37+.51*smoothstep(0.,.41,minf(p,1.-p)))
			routine.origin = point.lerp(routine.origin,smoothstep(0.,.14,minf(p,1.-p)))
			routine.yaw = lerp_angle(_angle,routine.yaw,smoothstep(0.,.1,p))
		"restroom":
			private_break = p>.22 and p<.78
			_stand()
			routine.yaw = lerp_angle(_angle,PI,smoothstep(0.,.17,p)) + PI*smoothstep(.78,1.,p)
			routine.origin.z += .38*smoothstep(.08,.25,minf(p,1.-p))

func step(delta: float, input: Vector3) -> void:
	_time += delta
	_blocked = maxf(0.,_blocked-delta)
	_delay = maxf(0.,_delay-delta)
	if input.length_squared()>.01:
		wandering = false
		path.clear()
		destination = ""
		_queued = ""
		if action!="desk":
			after = ""
	if action:
		progress = minf(1.,progress+delta/TIMES[action])
		_sample()
		if progress>=1.:
			_finish()
		return
	if wandering and not path and _delay<=0.:
		_visit(TOUR[_next])
		_next = (_next+1)%TOUR.size()
	var before := point
	if path:
		var travel := delta*SPEED
		while path and travel>0.:
			var distance := point.distance_to(path[0])
			point = point.move_toward(path[0],travel)
			travel -= distance
			if travel>=0.:
				path.remove_at(0)
	elif input.length_squared()>.01:
		point = map.move(point,input.limit_length()*delta*SPEED)
	var moved := point-before
	if moved.length()>.00001:
		_angle = lerp_angle(_angle,atan2(-moved.x,-moved.z),minf(1.,delta*12.))
		_stride += moved.length()*5.62
	_swing = move_toward(_swing,1. if moved.length()>.00001 else 0.,delta*8.)
	_stand()
	if not path and destination:
		_begin(destination)
