extends "res://loft_walk.gd"
## The same movement controller as the loft, with a local route grid. Human
## workstations are rotated, so sample the top in strips to leave clear aisles.
const Plan := preload("res://office_plan.gd")
const Rules := preload("res://office_rules.gd")
const Config := preload("res://custom_config.gd")
var stations: Array[Transform3D] = []
var seat: Transform3D
var _settings: Dictionary
var _offset: Vector3

func enter(day: int, desks: Array[Transform3D], lunch_phase := -1., settings := {}) -> void:
	_settings = settings if settings else Rules.room("shared")
	stations = desks
	seat = desks[0]
	var floor_plan := Plan.new()
	floor_plan.arrange(desks,_settings,Config.section("scene"))
	map = floor_plan
	stops = Plan.targets(_settings,seat)
	_offset = Plan.lunch_seat(_settings,-1,0).origin-Routine.CAFE
	point = stops.desk
	_angle = seat.basis.get_euler().y
	routine.workout = day-1
	if lunch_phase>=0.:
		point = stops.lunch
		_angle = -PI*.5
		_begin("lunch")
		progress = clampf((lunch_phase-.29)/.42,0.,1.)
	else:
		_begin("stand")
	step(0.,Vector3.ZERO)

func prompt(bedtime: bool) -> String:
	if not action and not path and not wandering and nearby()=="team":
		return "See team"
	return super.prompt(bedtime)

func status() -> String:
	if _queued=="team":
		return "Up next · Team"
	if path and destination=="team":
		return "Walking to team"
	return super.status()

func _visit(place: String) -> void:
	if wandering:
		if _next==1:
			_route(stops.lunch,"lunch")
		else:
			_route(stops.team if _next==0 else Plan.point(_settings.wander[_next-2]),"")
	elif place in stops:
		super._visit(place)

func _begin(id: String) -> void:
	if id=="team":
		after = "people"
		finished = true
	else:
		super._begin(id)

func _sample() -> void:
	if action=="lunch":
		# The meal clip uses the loft table's local coordinate frame.
		_swing = 0.
		clip_progress = lerpf(.29,.71,progress)
		routine.sample("lunch",clip_progress)
		var contact := smoothstep(0.,.1,minf(progress,1.-progress))
		routine.origin = (point-_offset).lerp(Routine.CAFE,contact)
		routine.yaw = lerp_angle(_angle,-PI*.5,smoothstep(0.,.1,progress))
	else:
		super._sample()
		if action in ["stand","desk"]:
			routine.origin = seat.origin
			routine.yaw = lerp_angle(_angle,seat.basis.get_euler().y,smoothstep(0.,.35,progress))

func tap(camera: Camera3D, screen: Vector2, _device: String) -> void:
	var origin := camera.project_ray_origin(screen)
	var ray := camera.project_ray_normal(screen)
	var ground: Variant = Plane(Vector3.UP,0.).intersects_ray(origin,ray)
	var depth := origin.distance_to(ground) if ground is Vector3 else INF
	var target := ""
	var top := AABB(Vector3(-.96,.51,-1.13),Vector3(1.92,.95,1.18))
	for i in stations.size():
		var inv := stations[i].affine_inverse()
		var hit: Variant = top.intersects_ray(inv*origin,inv.basis*ray)
		if hit is Vector3 and hit.distance_to(inv*origin)<depth:
			depth = hit.distance_to(inv*origin)
			target = "desk" if i==0 else "team"
	var cafe := AABB(Plan.point(_settings.table)-Vector3(1.43,0,1.),Vector3(2.54,.95,2.))
	var hit: Variant = cafe.intersects_ray(origin,ray)
	if hit is Vector3 and origin.distance_to(hit)<depth:
		target = "lunch"
	if target:
		go(target)
	elif ground is Vector3:
		wandering = false
		after = ""
		if action:
			_queued = "floor"
			_floor_target = ground
		else:
			_route(ground,"")
