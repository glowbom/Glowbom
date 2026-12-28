extends SceneTree
## Exercise the regular controls and clock with a disposable company.
const Game := preload("res://main.tscn")
const Config := preload("res://custom_config.gd")
const Walk := preload("res://loft_walk.gd")
var game: Node
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",why)

func advance(count: int) -> void:
	for i in count:
		game._process(.05)
		game.studio._process(.05)

func _travel(visit: Walk, place: String) -> void:
	game._command("go_"+place)
	for i in 150:
		advance(1)
		if visit.action==place and visit.progress>=.41:
			break
	check(visit.action==place,"Reach "+place)
	check(visit.point.is_equal_approx(visit.stops[place]),"Stand at "+place)
	match place:
		"restroom":
			check(game.studio.room._occupied and not game.studio.person._rig.visible,"Private break")
		"exercise":
			check(visit.routine.custom_exercise and visit.routine.pose.has("hand_l"),"Use the imported exercise")
		"bed":
			check(visit.routine.recline>.9,"Lie down on bed")
		"lunch":
			check(visit.routine.lift>.5,"Pick up food")
	check(game.studio.camera.transform.is_finite(),"Finite shot at "+place)
	for i in 130:
		if not visit.action:
			break
		advance(1)
	check(not visit.action and not game.studio.room._occupied and game.studio.person._rig.visible,"Ready after "+place)

func _run() -> void:
	var file := "user://loft-walk-%d.json"%randi()
	game = Game.instantiate()
	game.store.file_path = file
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	for id in ["new","start","skip","skip_time"]:
		game._command(id)
	var world = game.studio
	advance(1)
	var before: float = world.camera.fov
	game.ui.get_node("pause").pressed.emit()
	game.ui.find_child("view_tools",true,false).pressed.emit()
	for i in 12:
		game.ui.get_node("zoom_out").pressed.emit()
	game.ui.get_node("back").pressed.emit()
	advance(1)
	check(world._zoom>1.9 and world.camera.fov>before+15 and world.camera.position.z<3.5,"Widen view inside walls")
	game._shortcut(KEY_EQUAL)
	check(world._zoom<2.,"Keyboard zoom in")
	game._command("reset")
	check(world._zoom==1.,"Recenter")
	game._shortcut(KEY_K)
	game._import_pack(FileAccess.get_file_as_bytes("res://dist/Motion Studio.zip"),"")
	if game.panel!="pack_preview":
		printerr("Generate Motion Studio.zip first")
		quit(1)
		return
	game._command("pack_apply")
	game._command("back")
	world = game.studio
	var cash: int = game.sim.cash
	game.ui.get_node("pause").pressed.emit()
	game.ui.find_child("walk",true,false).pressed.emit()
	var visit: Walk = world.outing
	advance(18)
	check(visit.nearby()=="desk" and visit.routine.rise==1.,"Leave chair")
	# Move with keys, then tap a free patch of floor.
	for i in 10:
		visit.step(.05,Vector3.LEFT)
	check(visit.point.x<-.6 and visit.routine.pose.has("body"),"Keyboard movement follows imported gait")
	var floor_spot := Vector3(.77,0,1.68)
	var touch := InputEventMouseButton.new()
	touch.button_index = MOUSE_BUTTON_LEFT
	touch.position = world.camera.unproject_position(floor_spot)
	touch.pressed = true
	game._unhandled_input(touch)
	touch.pressed = false
	game._unhandled_input(touch)
	check(not visit.path.is_empty(),"Tap floor to walk")
	advance(60)
	check(visit.point.distance_to(floor_spot)<.02,"Reach tap target")
	game._shortcut(KEY_G)
	advance(3)
	check(visit.wandering and not visit.path.is_empty(),"Wander independently")
	game._shortcut(KEY_SPACE)
	var pos := visit.point
	var minute: float = game.sim.clock.elapsed
	advance(10)
	check(visit.point==pos and game.sim.clock.elapsed==minute,"Pause walking and world clock together")
	game._shortcut(KEY_SPACE)
	visit.step(.05,Vector3.LEFT)
	check(not visit.wandering and visit.path.is_empty(),"Steer to interrupt wandering")
	for id in ["exercise","lunch","restroom","bed"]:
		_travel(visit,id)
	check(game.sim.week==1 and game.sim.cash==cash,"Breaks cannot settle bills or skip days")
	game._command("leave_walk")
	advance(95)
	check(not world.outing and not world.person._moving and game.ui.has_node("project"),"Sit and regain work controls")
	game._command("work")
	game._command("commit")
	game._shortcut(KEY_R)
	advance(19)
	game._command("wander")
	advance(395)
	check(not game.sim.task and game.sim.cash>cash and world.outing.wandering,"Paid work finishes while wandering")
	game._shortcut(KEY_ESCAPE)
	check(not world.outing and world.person._rig.visible,"Leave walking from any stop")
	game._shortcut(KEY_R)
	advance(28)
	game._shortcut(KEY_E)
	advance(19)
	check(not world.outing,"Context action at desk")
	game.sim.clock.elapsed = game.sim.clock.BEDTIME
	game.redraw()
	game._shortcut(KEY_R)
	game._command("go_bed")
	advance(100)
	check(game.panel=="bedtime" and not world.outing and game.sim.week==1,"Walk to bed for the night review without accepting expenses")
	game.pack_io.remember(PackedByteArray())
	game.free()
	Config.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	if not failures:
		print("Passed zoom, movement, floor tap, Wander, room interactions, ZIP exercise, clock and paid work.")
	quit(1 if failures else 0)
