extends SceneTree

# Drive the same body and checkpoints as the shipped game.
const CityMap = preload("res://city_map.gd")
var failed := false
var step := 1.0 / Engine.physics_ticks_per_second

func check(condition: bool, reason: String) -> void:
	if not condition:
		failed = true
		push_error(reason)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := preload("res://world.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var starter: Dictionary = game.setup.duplicate(true)
	var original: Dictionary = game._save_state()
	var kavala: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://kavala.json")).config
	game.load_world(kavala,{})
	await physics_frame
	await physics_frame
	check(not game.town and not game.streets and not game.wharf,"Keep San Francisco out of a custom map")
	check(game.scenery is CityMap and game.trail.route == "custom","Build the custom city")
	check(game.marker_names == kavala.landmarks and game.targets.size()==3,"Show the three map names")
	var start: Vector3 = game.trail.at(0)
	var finish: Vector3 = game.trail.at(game.trail.length)
	check(game.body.position.distance_to(start)<0.1 and game.visited==0,"Begin at the custom start")
	for i in game.targets.size():
		var p: Vector3 = game.targets[i]
		var hit := root.world_3d.direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2, p - Vector3.UP))
		check(not hit.is_empty() and absf(hit.position.y-p.y)<0.25,"The custom path supports marker %d"%i)
	if not _cross(game,true):
		quit(1)
		return
	check(game.body.position.distance_to(finish)<1.4 and game.career.points>0,"Earn points at the custom finish")
	game._action("next:"+game.career.suggested())
	check(game.career.reverse and game.body.position.distance_to(finish)<0.1,"Start the return at the finish")
	if not _cross(game,true):
		quit(1)
		return
	check(game.body.position.distance_to(start)<1.4 and game.career.records.size()==2,"Finish the return")
	check(game.career.display().allowed==["bridge","bridgeBack"],"Never unlock SF branches on a custom route")
	game._action("next")
	game._action("course:city")
	game._action("free:bay")
	check(game.career.destination=="" and game.career.course=="bridge","Ignore SF shortcuts")
	game._action("replay",2)
	check(game.career.reverse and game.career.replay and game.trail.route=="custom","Replay the return in the same city")

	# A separate walk below sea level with an eastward start and a right turn.
	var second := starter.duplicate(true)
	second.district = "Hill trail"
	second.map = {"path":[[0,-5,0],[22,-2,0],[22,-5,22]],"width":3,
		"zones":[{"from":0,"left":"grass","right":"grass","surface":"trail"}],"props":[]}
	second.game.characters[0].first = 1
	game.load_world(second,{})
	check(absf(angle_difference(game.yaw,-PI/2))<0.01,"Face the new route at spawn")
	check(not game.encounters._entries.is_empty(),"Place encounters without SF coordinates")
	_cross(game,false)
	# A fast runner can be airborne over the finish and slide well past
	# it on landing. Guidance must stop on the line in the return direction.
	second.time = "rain"
	second.game = {"miles":1.11,"runSpeed":16,"characters":[],
		"weather":[{"time":"rain","grip":0.1,"speed":1.25}]}
	game.load_world(second,{"career":{"course":"bridgeBack"}})
	check(game.career.rules.miles==1.11 and game.career.rules.characters.is_empty()
		and game.career.rules.stamina==starter.game.stamina,"Fill missing rules without overriding supplied ones")
	_cross(game,false,true)
	game.load_world(starter,original)
	check(game.town != null and game.trail == game.town.trail and game.body.position.distance_to(game.START)<0.1,
		"Restore San Francisco after the custom preview")
	if not failed:
		print("Custom route, landmarks, both directions, replay, saved state and SF restoration passed.")
	quit(1 if failed else 0)

func _cross(game, resume_midway: bool, jump_at_finish := false) -> bool:
	var before := 0
	var previous: float = game.distance_along
	for i in 58000:
		if jump_at_finish and game.distance_along<6:
			game.jumping = true
			jump_at_finish = false
		game._drive(Vector2.UP,true,step)
		game._progress(step)
		if game.visited != before:
			before = game.visited
			check(before in ([4,6,7] if game.career.reverse else [1,3,7]),"Take the markers in travel order")
		if resume_midway and game.visited in [1,4] and game.body.is_on_floor():
			var state: Dictionary = JSON.parse_string(JSON.stringify(game._save_state()))
			var position: Vector3 = game.body.position
			game.load_world(game.setup,state)
			check(game.visited==before and game.body.position.distance_to(position)<0.1 and game.career.clock>0,
				"Resume the right path with the clock and collected marker")
			resume_midway = false
		if not game.career.result.is_empty():
			check(game.visited==7 and not resume_midway,"Complete all markers and restore the midway save")
			print("%s, %.1f m, %.2fs" % [game.config.district,game.trail.length,game.career.clock])
			return true
		if i%180==179:
			if absf(previous-game.distance_along)<1:
				check(false,"Runner stopped at %s, %.2f m, mask %d" % [game.body.position,game.distance_along,game.visited])
				return false
			previous = game.distance_along
	check(false,"Timed out driving a custom map")
	return false
