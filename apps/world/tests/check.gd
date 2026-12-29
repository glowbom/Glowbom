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
	await physics_frame
	await physics_frame
	check(game.targets.size() == 3, "Expected three landmarks")
	check(game.visited == 0, "The new town must start unexplored")
	for frame in 30:
		if game.body.is_on_floor():
			break
		await physics_frame
	check(game.body.is_on_floor(), "Player should land on the street")
	var from: Vector3 = game.body.position
	Input.action_press("ui_accept")
	game.jumping = true
	await physics_frame
	await physics_frame
	check(game.body.position.y > from.y, "Jump failed")
	Input.action_release("ui_accept")
	# Walk the route through the actual colliders, including the entrance to the pier.
	var route := [
		Vector2(21,1.6), Vector2(21,-10), Vector2(29,-10), Vector2(21,-10),
		Vector2(21,3), Vector2(0,3), Vector2(0,-8), Vector2(-4.05,-8),
		Vector2(-4.05,-21.97), Vector2(-21,-21.97), Vector2(-21,-23)
	]
	game._respawn()
	for point in route:
		var offset: Vector3 = Vector3(point.x,game.START.y,point.y)-game.body.position
		var steps := ceili(offset.length()/0.1)
		for i in steps:
			var collision = game.body.move_and_collide(offset/steps)
			if collision:
				check(false,"Route blocked at %s near %s" % [game.body.position, point])
				break
			game._progress(0.02)
	check(game.visited == 7, "The walk must reach all three sights")
	for point in game.targets:
		var hit := root.world_3d.direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(point + Vector3.UP * 2, point - Vector3.UP))
		check(not hit.is_empty() and absf(hit.position.y) < 0.15, "Marker must be walkable")
		game.body.position = point + Vector3.UP * 0.03
		await physics_frame
		await physics_frame
	check(game.visited == 7, "All three markers should be collected")
	var other = JSON.parse_string(FileAccess.get_file_as_string("res://example.json"))
	game.load_world(other.config, {})
	await physics_frame
	check(game.config.district == "Sun Bay" and game.visited == 0, "Preview should have its own state")
	other.config.time = "rain"
	game.load_world(other.config, {})
	await physics_frame
	check(game.rain != null, "Rainy night should create a shower")
	var starter = JSON.parse_string(FileAccess.get_file_as_string("res://starter.json"))
	game.load_world(starter.config, {"x":2, "z":12, "visited":3})
	await physics_frame
	check(game.visited == 3 and game.body.position.x == 2, "Saved state should be restored")
	game.body.position.y = -6
	await physics_frame
	await physics_frame
	check(game.body.position.distance_to(game.START) < 1, "Return to start failed")
	check(game.visited == 3, "Returning must preserve collected sights")
	if not failed:
		print("World movement, landmarks, preview, progress and recovery passed.")
	quit(1 if failed else 0)
