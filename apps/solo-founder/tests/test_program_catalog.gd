extends SceneTree
## The example in the ZIP guide and higher-index selections use the real
## pack parser, application buttons and the same rehearsal flow as players.
const Config := preload("res://custom_config.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
var failures := 0
var game

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _tap(id: String) -> void:
	var b := game.ui.find_child(id,true,false) as Button
	_check(b!=null and not b.disabled,"Expected "+id)
	if b:
		b.pressed.emit()

func _run() -> void:
	var guide := FileAccess.get_file_as_string("res://custom/PROGRAMS.txt")
	var example := guide.substr(guide.find("{"),guide.rfind("}")-guide.find("{")+1)
	var docs := {"manifest.json":FileAccess.get_file_as_string("res://custom/manifest.json"),"programs.json":example}
	var sample := Pack.parse(Archive.encode(docs))
	_check(not sample.error,"Guide example is a playable pack")
	var config: Dictionary = JSON.parse_string(example)
	var row: Dictionary = config.programs[0]
	row.demo = {"version":0,"customers":0,"sessions":1,"cash":1200,"introduction":false}
	row.review = 1
	for i in range(1,11):
		var other := row.duplicate(true)
		other.name = "Program %d"%i
		config.programs.append(other)
	for i in range(2,11):
		config.topics.append({"title":"Session %d"%i,"lesson":"Ask about the first sale.","hours":3,"reward":{"points":2}})
	docs["programs.json"] = JSON.stringify(config)
	var pack := Pack.new()
	_check(not pack.preview(Archive.encode(docs)),"Import eleven programs and lessons")
	pack.accept()
	game = preload("res://main.tscn").instantiate()
	game.store.file_path = "user://catalog-%d.json"%randi()
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	Config.install(pack.active.sections,{})
	for id in ["new","start","skip","agents","job_contract","back","programs"]:
		game._command(id)
	var sim = game.sim
	game._command("program_detail_11")
	_check(game._program_detail==-1,"Unknown catalog selection ignored")
	_tap("program_detail_10")
	_tap("program_apply_10")
	game._shortcut(KEY_ESCAPE)
	for i in 6: game._shortcut(KEY_T)
	game._shortcut(KEY_S)
	game._shortcut(KEY_T)
	_check(game.panel=="programs","Custom offer arrives automatically")
	_tap("program_accept")
	game._shortcut(KEY_ESCAPE)
	_check(sim.program_info().current.name=="Program 10","Choose a program by multi-digit ID")
	_tap("program_detail_10")
	_tap("program_mentor_10")
	_check(sim.task.get("topic")==10 and sim.task_hours()==3,"Long custom session")
	game._shortcut(KEY_T)
	_check(game.panel=="programs","Custom Demo Day opens automatically")
	_tap("program_rehearse")
	_check(game.ui.find_child("DemoPhone",true,false)==null,"No phone before a release")
	var cash: int = sim.cash
	_tap("program_demo")
	_check(sim.program_info().state=="graduated" and sim.cash==cash+1200 and not sim.funding_info().inbound,"Custom graduation outcome")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.free()
	Config.reset()
	if not failures:
		print("Passed accelerator ZIP example, extended catalog controls and pre-launch Demo Day.")
	quit(1 if failures else 0)
