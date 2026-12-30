extends SceneTree
## Test new poses, selection and a complete timed crossing on the real runner.

const Motions = preload("res://motions.gd")
const Walker = preload("res://walker.gd")
const STEP := 1.0 / 60.0
var failed := false

func check(ok: bool, reason: String) -> void:
	if not ok:
		failed = true
		push_error(reason)

func _initialize() -> void:
	call_deferred("_test")

func _group(action: String) -> Dictionary:
	# This movement has never been defined in game code.
	return {"trigger":action,"mode":"fixed","clips":[{"name":"Look back","duration":0.4,
		"frames":[{"at":0,"pose":{"head":[0,0,0],"chest":[0,0,0]}},
			{"at":0.5,"pose":{"head":[0,49,0],"chest":[0,21,0]}},
			{"at":1,"pose":{"head":[0,0,0],"chest":[0,0,0]}}]}]}

func _test() -> void:
	var example: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://gestures.json")).config
	var group: Dictionary = example.game.motions[0]
	var controller := Motions.new()
	controller.configure([group])
	var prior := ""
	for i in 100:
		controller.takeoff(0.6)
		check(controller.clip.name != prior, "Avoid consecutive repeats")
		prior = controller.clip.name
	group.mode = "sequence"
	controller.configure([group])
	var actor := Walker.new()
	root.add_child(actor)
	actor.build(example)
	for i in group.clips.size() * 2:
		controller.takeoff(0.6)
		var expected: Dictionary = group.clips[i % group.clips.size()]
		check(controller.clip.name == expected.name, "Visit every choice, then wrap")
		for tick in 18:
			actor.animate(STEP, 6, false)
			controller.advance(actor, STEP, "")
		check(controller.clip.name == expected.name, "A jump chooses exactly once")
		var pose := Motions.sample(expected.frames, 0.5)
		for key in ["leftShoulder", "rightShoulder", "rightWrist"]:
			if pose.has(key):
				var joint: Node3D = actor.wrists[1] if key == "rightWrist" else actor.shoulders[0 if key == "leftShoulder" else 1]
				check(joint.quaternion.angle_to(Quaternion.from_euler(pose[key] * PI / 180.0)) < 0.003, "Apex matches " + key)
		if i == 1:
			check(actor.fingers[1][3].rotation.length() > actor.fingers[1][2].rotation.length(), "Peace sign fingers move independently")
		controller.advance(actor, 0.35, "")
		check(controller.trigger.is_empty(), "Jump fits airtime")
	controller.configure([_group("run"), _group("walk"), _group("idle")])
	for action in ["idle","walk","run"]:
		actor.animate(STEP, 4, true)
		controller.advance(actor, STEP, action)
		var leg := actor.thighs[0].rotation
		controller.advance(actor, 0.2, action)
		check(controller.trigger == action and absf(actor.head.rotation_degrees.y - 49) < 0.01, "Play " + action)
		check(actor.thighs[0].rotation == leg, "Untargeted joints keep their gait")
	var slow := _group("walk")
	slow.interval = 1.0
	controller.configure([slow])
	controller.advance(actor, 0.6, "walk")
	check(controller.trigger == "", "Respect the initial interval")
	controller.advance(actor, 0.41, "walk")
	check(controller.trigger == "walk", "Start after the interval")
	controller.configure([_group("finish"),_group("medal"),_group("title")])
	controller.finish(true)
	for action in ["finish","medal","title"]:
		check(controller.trigger == action, "Play the result queue in order")
		controller.advance(actor, 0.41, "")
	check(controller.trigger == "", "Show results after the last award")
	actor.animate(0.2, 0, true)
	actor.apply_pose({"leftKnee":Vector3(-135,0,0), "rightKnee":Vector3(-135,0,0)}, 1)
	check(actor.calves[0].global_position.y > 0.07, "Knees remain above ground in a kneeling pose")
	actor.queue_free()

	var game := preload("res://world.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	example.map = {"path":[[0,1,0],[0,1,-72]],"width":5,
		"zones":[{"from":0,"left":"grass","right":"grass","surface":"trail"}],"props":[]}
	var base := example.duplicate(true)
	base.game.erase("motions")
	game.load_world(base,{})
	await physics_frame
	await physics_frame
	var reference := _jump(game, false)
	example.game.motions.append_array([_group("marker"),_group("finish"),_group("land")])
	game.load_world(example,{})
	await physics_frame
	await physics_frame
	var variant := _jump(game,true)
	check(variant.size() == reference.size(), "Custom poses preserve landing time")
	for tick in mini(variant.size(), reference.size()):
		check(is_equal_approx(variant[tick], reference[tick]), "Preserve height at tick %d" % tick)
	game.movement.jumpHeight = 0.5
	game.movement.gravity = 12
	_jump(game, true)
	var pickups := 0
	var last := ""
	for frame in 2000:
		game._drive(Vector2.UP, true, STEP)
		game._progress(STEP)
		if game.motions.trigger == "marker" and last != "marker":
			pickups += 1
		last = game.motions.trigger
		if not game.career.result.is_empty():
			break
	check(pickups == 3 and game.visited == 7, "Perform a motion at each marker")
	for frame in 30:
		if game.motions.trigger == "finish":
			break
		game.motions.advance(game.avatar, STEP, "")
	check(game.motions.trigger == "finish" and not game.career.result.is_empty(), "Finish after the last pickup")
	check(not game._save_state().has("motions"), "Keep clips out of progress")
	game.load_world(example, game._save_state())
	check(game.motions.trigger == "", "Restoring results must not replay awards")
	for model in ["cat","dragon","robot"]:
		example.game.hero.model = model
		game.load_world(example,{})
		check(game.motions.groups.is_empty() == (model != "robot"), "Use the right skeleton for " + model)
	game.motion = false
	game.load_world(example,{})
	check(game.motions.groups.is_empty(), "Respect reduced motion")
	if not failed:
		print("World motion clips, independent hands, selection, gait, jump physics and timed run passed.")
	quit(1 if failed else 0)

func _jump(game, custom: bool) -> Array:
	var heights := []
	for frame in 20:
		game._drive(Vector2.ZERO, false, STEP)
	game.jumping = true
	for frame in 80:
		game._drive(Vector2.ZERO, false, STEP)
		if frame == 15 and custom:
			check(game.motions.trigger == "jump", "Jump input starts a pose")
		heights.append(game.body.position.y)
		if game.body.is_on_floor():
			break
	check(heights.size() > 20 and heights.size() < 80,"Leave the ground and land")
	if custom:
		check(game.motions.trigger == "land", "Play landing after jump")
	return heights
