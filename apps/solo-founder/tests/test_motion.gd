extends SceneTree
## Use the real ZIP import, preview controls, rigs, daily routine and export.
const Config := preload("res://custom_config.gd")
const Archive := preload("res://pack_archive.gd")
const Pack := preload("res://custom_pack.gd")
const Motion := preload("res://motion.gd")
const Routine := preload("res://routine.gd")
const Game := preload("res://main.tscn")
const MANIFEST := '{"format":"solo-founder","version":1,"name":"My moves"}'
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _zip(doc: Dictionary, scene := {}) -> PackedByteArray:
	return Archive.encode({"manifest.json":MANIFEST,"animations.json":JSON.stringify(doc),"scene.json":JSON.stringify(scene)})

func _format() -> void:
	var clip := {"ease":"linear","cycles":2,"keys":[{"t":0,"body":[0,0,0]},
		{"t":.2,"hips":[0,.1,0]},{"t":1,"body":[360,0,0]}]}
	var pose := Motion.sample(clip,.75)
	_check(pose.body==Vector3(180,0,0) and pose.hips.is_equal_approx(Vector3(0,.1,0)),"Independent sparse channels and repetition")
	clip.ease = "step"
	_check(Motion.sample(clip,.75).body.x==0 and Motion.sample(clip,1.).body.x==360,"Step and final key")
	var scene := {"models":{"gym":"models/pullup_bar.json"}}
	for invalid in [
		{"script":"run.gd"},{"clips":[]},{"clips":{"test":{"keys":[]}}},
		{"bindings":{"founder.walk":"sway"}},{"bindings":{"founder.run":"dance"}},
		{"bindings":{"founder.exercise":[]}},{"bindings":{"agent.invalid.walk":"nod"}},
		{"bindings":{"agents.idle":["nod"]}},{"bindings":{"founder.exercise":"unknown"}},
		{"objects":[{"target":"objects.2","clip":"sway"}]},
		{"objects":[{"target":"gym","group":"missing","clip":"sway"}]},
		{"objects":[{"target":"gym","event":"meeting","clip":"sway"}]},
		{"objects":[{"target":"gym","clip":"sway"},{"target":"models/pullup_bar.json","clip":"sway"}]},
		{"objects":[{"target":"gym","clip":"nod"}]}]:
		_check(not Pack.parse(_zip(invalid,scene)).error.is_empty(),"Reject "+str(invalid))
	for patch in [{"cycles":1.5},{"seconds":.01},{"anchor":[100,0,0]},{"yaw":999},{"ease":"auto"},{"code":42},
		{"keys":[{"t":0,"head":[0,0,0]},{"t":0},{"t":1}]},{"keys":[{"t":0},{"t":1,"hand_l":[1,2]}]},
		{"keys":[{"t":0,"body":[0,0,0]},{"t":1,"position":[0,0,1]}]}]:
		var doc := {"clips":{"new_pose":Config.defaults("animations").clips.nod.merged(patch,true)}}
		_check(not Pack.parse(_zip(doc)).error.is_empty(),"Reject clip "+str(patch))

func _workouts(game: Node) -> void:
	var player = game._player
	var stage = game.studio
	var actor = stage.person
	_check(player.items.size()==9 and player.playing,"Show six workouts, a gait, a meeting and the lantern")
	game._shortcut(KEY_SPACE)
	var stopped: float = player.progress
	player._process(.1)
	_check(not player.playing and player.progress==stopped,"Pause")
	game._shortcut(KEY_RIGHT)
	_check(player.progress>stopped,"Step forward")
	for day in 6:
		var clip := Motion.clip("founder.exercise",day)
		_check(clip==Motion.clip("founder.exercise",day+6),"Repeat by day")
		var label: String = player.items[player.index].name
		var bar := label not in ["dance","push_ups"]
		var last := Vector3.ZERO
		var delta := 0.
		var error := 0.
		for i in 201:
			var phase := i/200.
			player.seek(.26+.48*phase)
			stage._process(0.)
			var palm: Vector3 = actor._palms[0].position
			if i:
				delta = maxf(delta,palm.distance_to(last))
			last = palm
			if bar and phase>=.145 and phase<=.855:
				for hand in 2:
					var grip := Vector3(-.32 if hand==0 else .32,1.99,-.162)
					error = maxf(error,actor._palms[hand].position.distance_to(grip))
		_check(delta<.13,label+" continuous reach "+str(delta))
		_check(error<.001,label+" fixed wrists "+str(error))
		_check(stage._routine.custom_exercise and stage._routine.spread==0.,label+" replaces jacks")
		player.seek(.42)
		stage._process(0.)
		var pose: Transform3D = actor._head.global_transform
		player.seek(.11)
		stage._process(0.)
		_check(stage._routine.pose.has("hand_l") and stage._routine.walk>0.,"Brisk stride")
		player._bar.value = .42
		stage._process(0.)
		_check(pose.is_equal_approx(actor._head.global_transform),label+" seek from walk")
		game._shortcut(KEY_N)
	_check(player.items[player.index].name=="brisk_walk","Next gait")
	game._shortcut(KEY_N)
	player.seek(.46)
	_check(stage.visiting and stage.agents.meeting_pair==[0,1] and is_equal_approx(stage.agents.meeting_phase,.46),"Preview office with temporary hires")
	game._shortcut(KEY_N)
	_check(not stage.visiting and not stage.agents.meeting_pair,"Leave the preview meeting")
	game._shortcut(KEY_N)
	_check(player.index==0,"Wrap to first clip")

func _resume(game: Node, demo: PackedByteArray) -> void:
	# Apply the pack to a running company. Finish any paid work and use
	# the same clock controls the player uses to reach the 17:00 workout.
	game._import_pack(demo,"")
	game._command("pack_apply")
	game._command("back")
	for i in 7:
		if game.sim.clock.activity=="exercise":
			break
		game._command("skip_time")
	_check(game.sim.clock.activity=="exercise","Reach a real workout")
	for i in 13:
		game._process(.25)
	game._command("clock")
	game.studio._process(0.)
	var palm: Transform3D = game.studio.person._palms[1].global_transform
	_check(game.sim.clock.paused and game.studio._routine.custom_exercise,"Pause during a ZIP workout")
	var before: Dictionary = game.sim.to_dict().duplicate(true)
	for id in ["pause","home","continue","slot0"]:
		game._command(id)
	game._process(.25)
	game.studio._process(0.)
	_check(game.sim.to_dict()==before and palm.is_equal_approx(game.studio.person._palms[1].global_transform),"Reload same pose during a rep")
	_check(not Pack.parse(game.packs.editable()).error,"Applied workout can be edited and reimported")
	game._command("skip_time")
	game._command("skip_time")
	game._command("sleep")
	game._command("skip_time")
	for i in 4:
		game._command("skip_time")
	game.studio._process(0.)
	_check(game.sim.week==2 and game.sim.clock.activity=="exercise" and game.studio._routine.workout==1,"Next day selects the next workout")

func _run() -> void:
	_format()
	var demo := FileAccess.get_file_as_bytes("res://dist/Motion Studio.zip")
	var game := Game.instantiate()
	var path := "user://motion-test-%d.json"%randi()
	game.store.file_path = path
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	for id in ["new","start","skip","work","commit"]:
		game._command(id)
	game._shortcut(KEY_K)
	var before: Dictionary = game.sim.to_dict().duplicate(true)
	game._import_pack(demo,"")
	game._command("pack_motion")
	if game.panel!="pack_motion":
		printerr("Build the example ZIPs first. ",game._notice)
		quit(1)
		return
	_workouts(game)
	game._process(.25)
	_check(before==game.sim.to_dict() and not game.pack_io.saved_pack(),"Preview preserves company, clock and jobs")
	game._shortcut(KEY_ESCAPE)
	game._command("back")
	_check(not Motion.workouts() and not game.studio.person._avatar,"Discard restores the original rig")
	var routine := Routine.new()
	routine.sample("exercise",.342)
	_check(routine.spread>.8 and not routine.pose,"Legacy jumping jacks")
	# A minimal follow-up ZIP animates the native founder with a new clip.
	var gesture := {"seconds":2,"keys":[{"t":0,"head":[0,0,0]},{"t":.5,"head":[0,0,34]},{"t":1,"head":[0,0,0]}]}
	var doc := {"bindings":{"founder.exercise":"pull_ups","founder.idle":"greet"},"clips":{"greet":gesture}}
	game._import_pack(_zip(doc,{"models":{"gym":"models/pullup_bar.json"}}),"")
	game._command("pack_apply")
	var actor = game.studio.person
	actor.animate(1.,"idle")
	_check(actor._moving and actor._head.rotation_degrees.z>30,"Native seated pose")
	actor.animate(1.,"work")
	_check(not actor._moving and actor._head.rotation_degrees.z<10,"Restore normal typing")
	routine.sample("exercise",.26+.48*.31)
	actor.pose_day(routine)
	_check(actor._palms[1].position.distance_to(Vector3(.32,1.99,-.162))<.001,"Native workout")
	var files: Dictionary = Archive.decode(game.packs.editable()).files
	var data: Dictionary = JSON.parse_string(files["animations.json"].get_string_from_utf8())
	_check(files.has("ANIMATIONS.txt") and files.has("models/pullup_bar.json"),"Follow-up ZIP contains guides and bar")
	_check(data.clips.has("pull_ups") and data.clips.greet==JSON.parse_string(JSON.stringify(gesture)) and not data.clips.pull_ups.has("_channels"),"Export library without runtime state")
	_check(not Pack.parse(Archive.encode(files)).error and game.sim.to_dict()==before,"Reimport edited ZIP with no day changes")
	_resume(game,demo)
	game.pack_io.remember(PackedByteArray())
	game.free()
	Config.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not failures:
		print("Passed motion ZIP validation, playback, grip, gait, meeting, follow-up and legacy checks.")
	quit(1 if failures else 0)
