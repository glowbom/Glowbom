extends SceneTree

const Loft := preload("res://loft_map.gd")
const Config := preload("res://custom_config.gd")
const TARGETS := [Vector3.ZERO,Vector3(1.83,0,1.01),Vector3(2.64,0,1.01),
	Vector3(-.98,0,1.96),Vector3(1.65,0,2.35),Vector3(.34,0,2.98)]
var failures := 0

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",reason)

func _routes(map: Loft) -> void:
	for start: Vector3 in TARGETS:
		_check(map.can_stand(start),"Open interaction at "+str(start))
		for target: Vector3 in TARGETS:
			var path := map.route(start,target)
			if target == start:
				_check(path.is_empty(),"Already at destination")
				continue
			var leg := str(start)+" to "+str(target)
			_check(not path.is_empty() and path[-1]==target,"Exact destination "+leg)
			var previous := start
			for waypoint in path:
				_check(previous != waypoint and waypoint.y==0,"Distinct floor waypoint "+leg)
				var steps := ceili(previous.distance_to(waypoint)/.01)
				for i in steps:
					if not map.can_stand(previous.lerp(waypoint,float(i)/steps)):
						_check(false,"Path cut through furniture "+leg)
						break
				previous = waypoint
	for side in [-1.,1.]:
		var exit := Vector3(side*.72,0,0)
		_check(map.move(Vector3.ZERO,exit).is_equal_approx(exit),"Walk past the rolled chair")

func _initialize() -> void:
	var map := Loft.new()
	_routes(map)
	for blocked in [Vector3(0,0,-.8),Vector3(0,0,.49),Vector3(-2,0,2),Vector3(2.8,0,2.4),
			Vector3(2.71,0,-1.17),Vector3(1.89,0,-.96),Vector3(-2.2,0,-1.3),Vector3(0,0,3.7)]:
		_check(not map.can_stand(blocked) and map.route(Vector3.ZERO,blocked).is_empty(),
			"Reject obstacle "+str(blocked))
	var slide := map.move(Vector3.ZERO,Vector3(1.,0,-2.))
	_check(is_equal_approx(slide.x,1.) and slide.z>-.3,"Slide along desk without tunnelling")
	var wall := map.move(TARGETS[5],Vector3(0,0,7))
	_check(wall.z<3.57 and wall.z>3.2 and map.can_stand(wall),"Stay within walls")
	_check(map.route(TARGETS[2],TARGETS[1]).size()==1,"Direct path across mat")
	var corner := Vector3(1.725,0,-.35)
	var around := map.route(corner,Vector3.ZERO)
	_check(around.size()>=2 and around[0]!=corner and around[-1]==Vector3.ZERO,
		"Leave a desk boundary without repeating the starting point")

	var scene := Config.defaults("scene").duplicate(true)
	scene.models.gym = "models/pullup_bar.json"
	scene.models.desk = "models/desk.json"
	for chair in ["chair","velvet_chair"]:
		scene.models.chair = "models/"+chair+".json"
		Config.install({"scene":scene},{})
		map = Loft.new()
		_check(not map.can_stand(Vector3(1.31,0,.01)),"Pull-up station upright")
		_routes(map)

	scene.models.chair = "none"
	scene.objects = [{"room":"studio","model":"models/crate.json","position":[.85,0,2.2],
		"rotation":[0,90,0],"scale":[2,1,1]}]
	scene.props = [{"room":"studio","position":[-1.2,.4,.3],"size":[.1,.8,.9],"yaw":90},
		{"room":"studio","position":[1.3,2.5,1.9],"size":[.4,.3,.4]},
		{"room":"office","position":[1.3,.5,1.9],"size":[.4,1.,.4]}]
	var crate := {"parts":[{"position":[0,.25,0],"size":[.6,.5,.15]}]}
	Config.install({"scene":scene,"models":{"models/crate.json":crate}},{})
	map = Loft.new()
	_check(map.can_stand(Vector3(0,0,.49)),"Hidden chair frees space")
	_check(not map.can_stand(Vector3(.85,0,2.8)),"Scaled and rotated ZIP object")
	_check(not map.can_stand(Vector3(-.8,0,.3)),"Rotated prop")
	_check(map.can_stand(Vector3(1.3,0,1.9)),"Ignore ceiling and office props")
	_routes(map)

	for x in [-2.,0.,2.]:
		scene.props.append({"room":"studio","position":[x,.6,1.55],"size":[2.,1.2,.1]})
	map = Loft.new()
	_check(map.can_stand(TARGETS[5]) and map.route(Vector3.ZERO,TARGETS[5]).is_empty(),
		"Do not return a partial path through a custom partition")
	scene.props = [{"room":"studio","position":[0,.3,0],"size":[.34,.6,.34]}]
	Config.install({"scene":scene,"models":{"models/crate.json":crate}},{})
	map = Loft.new()
	var start := map.desk_exit()
	_check(start!=Vector3.ZERO and map.can_stand(start) and not map.route(start,TARGETS[1]).is_empty(),"Alternate standing point by an obstructed chair")
	Config.reset()
	print("Loft map failures: ",failures)
	quit(1 if failures else 0)
