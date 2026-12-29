extends SceneTree

var failed := false

func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := preload("res://world.tscn").instantiate()
	root.add_child(game)
	for frame in 30:
		await physics_frame
		if game.body.is_on_floor():
			break
	check(game.targets.size() == 3, "Expected three landmarks")
	check(game.visited == 0, "The trail must start unexplored")
	check(game.body.is_on_floor(), "Player should land by the fort")
	var origin: Vector3 = game.body.position
	game.jumping = true
	await physics_frame
	await physics_frame
	check(game.body.position.y > origin.y, "Jump failed")
	game._respawn()
	await physics_frame
	game.set_physics_process(false)
	# Drive the real capsule through the hairpin, stair flights, tower detours,
	# north underpass and last climb. No teleporting between checkpoints.
	var dt := 1.0 / Engine.physics_ticks_per_second
	game._drive(Vector2.RIGHT, false, dt)
	check(not game.guiding, "Sideways movement must release the camera")
	game._respawn()
	var previous := 0.0
	var progress := 0
	var underpass := false
	for i in 12000:
		game._drive(Vector2.UP, i%500<400, dt)
		game._progress(dt)
		if absf(game.body.position.x) < 1 and game.body.position.z < -282 and game.body.position.y < 16:
			underpass = true
		if progress != game.visited:
			progress = game.visited
			check(progress in [1,3,7], "Sights should be reachable in route order")
		if game.distance_along > game.trail.length - 0.4:
			break
		if i%90 == 89:
			if game.distance_along - previous < 1:
				check(false,"Walk stopped at %s after %.1f m" % [game.body.position, game.distance_along])
				break
			previous = game.distance_along
	check(underpass,"The path should cross under the north end")
	check(game.body.position.distance_to(game.trail.VIEW)<0.6,"The walk must end at Battery Spencer")
	check(game.visited == 7, "The walk must reach all three sights")
	for point in game.targets:
		var hit := root.world_3d.direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(point + Vector3.UP * 2, point - Vector3.UP))
		check(not hit.is_empty() and absf(hit.position.y-point.y) < 0.15, "Marker must be walkable")
	game.set_physics_process(true)
	var other = JSON.parse_string(FileAccess.get_file_as_string("res://example.json"))
	game.load_world(other.config, {})
	await physics_frame
	check(game.config.district == "Sun Bay" and game.visited == 0, "Preview should have its own state")
	other.config.time = "rain"
	game.load_world(other.config, {})
	await physics_frame
	check(game.rain != null, "Rainy night should create a shower")
	var starter = JSON.parse_string(FileAccess.get_file_as_string("res://starter.json"))
	game.load_world(starter.config, {"x":0,"y":15,"z":-286,"yaw":1.6,"visited":3})
	await physics_frame
	await physics_frame
	check(game.visited == 3 and absf(game.body.position.y-15.0)<0.1, "Restore below the upper deck")
	game.body.position.y = -6
	await physics_frame
	await physics_frame
	check(game.body.position.distance_to(game.START) < 1, "Return to start failed")
	check(game.visited == 3, "Returning must preserve collected sights")
	if not failed:
		print("Golden Gate walk, markers, jump, preview, progress and recovery passed.")
	quit(1 if failed else 0)
