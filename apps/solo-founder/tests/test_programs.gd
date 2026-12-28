extends SceneTree
## Walk through the real buttons, including the clock, reload and ZIP paths.
const Game := preload("res://main.tscn")
const Phone := preload("res://sketch_phone.gd")
const Fixtures := preload("res://tests/test_company.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Config := preload("res://custom_config.gd")
var game
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, note: String) -> void:
	if not ok:
		printerr("FAIL ",note)
		failures += 1

func _tap(id: String) -> void:
	var b := game.ui.find_child(id,true,false) as Button
	_check(b!=null and not b.disabled,"Button available "+id)
	if b:
		b.pressed.emit()

func _sleep() -> void:
	for i in 6:
		if game.panel=="bedtime": break
		game._shortcut(KEY_T)
	_check(game.panel=="bedtime","Review day before sleeping")
	game._shortcut(KEY_S)
	game._shortcut(KEY_T)

func _run() -> void:
	game = Game.instantiate()
	game.store.file_path = "user://cohort-%d.json"%randi()
	game.sound = false
	game.motion = false
	root.add_child(game)
	game.set_process(false)
	var sim = game.sim
	for id in ["new","start","skip","agents","job_contract","back","investors"]:
		game._command(id)
	_tap("programs")
	_tap("program_detail_3")
	game._command("program_apply_0")
	_check(sim.program_info().state=="ready","Cannot send an application from another detail page")
	_tap("program_apply_3")
	_check(sim.program_info().state=="pending" and not sim.funding.raised,"No payment on application")
	game._shortcut(KEY_ESCAPE)
	_check(game.panel=="investors","Back to funding")
	game._shortcut(KEY_ESCAPE)
	_sleep()
	_check(game.panel=="programs" and not sim.funding.raised,"Admission appears automatically without signing")
	game._shortcut(KEY_ESCAPE)
	_check(not game.panel and not sim.funding.raised,"Dismissing the alert keeps the offer")
	_tap("programs")
	_check(sim.program_info().can_accept and sim.cash==1900,"First dawn")
	_tap("program_accept")
	_check(game.panel=="photo" and sim.funding.founder==96 and sim.cash==4400,"Accept, get cash and photograph")
	_check(game.ui.find_child("compose_acceptance",true,false)!=null,"Offer an optional admission post from the photo")
	_check(game.ui.find_child("photo_save",true,false)!=null and sim.accelerator.album[0].badge==3,"Printable program sign")
	game._shortcut(KEY_ESCAPE)
	_tap("program_album")
	game._shortcut(KEY_ESCAPE)
	_check(game.panel=="programs" and sim.accelerator.album.size()==1 and sim.cash==4400,"Replay without another investment")
	_check(game.ui.find_child("compose_acceptance",true,false)!=null,"Admission announcement stays available in the cohort")
	_tap("program_detail_0")
	_tap("program_mentor_0")
	_check(sim.task.get("id")=="mentor" and not sim.points,"No upfront reward")
	game._shortcut(KEY_R)
	_check(not game.studio.outing,"Cannot walk out mid-session")
	game._process(.25)
	for id in ["pause","home","continue","slot0"]:
		game._command(id)
	_check(sim.task.get("topic")==0 and sim.clock.elapsed>0 and game.saved,"Restore a mentor call")
	game._shortcut(KEY_T)
	_check(sim.points==5 and sim.program_info().mentor_today,"Mentor rewards recorded once")
	game._shortcut(KEY_G)
	_tap("program_detail_1")
	_check(not game.ui.find_child("program_mentor_1",true,false),"Only one session per day")
	game._shortcut(KEY_ESCAPE)
	game._shortcut(KEY_ESCAPE)
	_sleep()
	sim.drafts = Fixtures.DESIGNS[0].duplicate(true)
	_check(sim.launch(100) and sim.finish_task() and sim.decide(1),"Finish first live release")
	game.redraw()
	_tap("company")
	_tap("funding_menu")
	_tap("programs")
	_tap("program_detail_1")
	_tap("program_mentor_1")
	game._shortcut(KEY_T)
	_check(game.panel=="programs" and not sim.funding_info().inbound,"Demo Day appears without a pitch")
	_tap("program_rehearse")
	var preview := game.ui.find_child("DemoPhone",true,false) as Control
	_check(preview and sim.program_info().can_demo and not sim.funding_info().inbound,"Rehearse the live build without a pitch")
	var before: Dictionary = sim.to_dict()
	var feedback := []
	for child in preview.get_children():
		if child is Phone:
			child.feedback.connect(func(message): feedback.append(message))
			child._press(Vector2(160,400))
	_check(feedback.size()==1 and sim.to_dict()==before,"Rehearsal runs the published app without changing the company")
	game._shortcut(KEY_ESCAPE)
	_tap("program_rehearse")
	_tap("program_demo")
	_check(sim.program_info().state=="graduated" and sim.funding_info().inbound,"Demo Day earns an introduction")
	_check(game.ui.find_child("compose_demo_day",true,false)!=null,"Optional Demo Day announcement")
	_tap("inbox")
	_check(game.panel=="investors","Follow the angel review")
	game._shortcut(KEY_V)
	_tap("program_album")
	game._shortcut(KEY_ESCAPE)
	_check(game.panel=="career","Album returns to Career")
	game._shortcut(KEY_ESCAPE)
	game._shortcut(KEY_ESCAPE)
	_sleep()
	_check(sim.funding_info().state=="offer","Follow-on pitch reviewed overnight")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.free()
	_deadlines()
	_pack()
	if not failures:
		print("Passed accelerator menus, photos, mentor reload, Demo Day, investor review and ZIP customization.")
	quit(1 if failures else 0)

func _deadlines() -> void:
	game = Game.instantiate()
	game.store.file_path = "user://deadlines-%d.json"%randi()
	game.sound = false
	game.motion = false
	root.add_child(game)
	game.set_process(false)
	var sim = game.sim
	for id in ["new","start","skip","agents","job_contract","back","programs","program_detail_3","program_apply_3","back"]:
		game._command(id)
	_sleep()
	game._command("back")
	_sleep()
	_sleep()
	_check(game.panel=="programs" and sim.week==3 and sim.program_info().can_accept,"S cannot rush past expiring admission")
	_tap("program_review_deadline")
	_tap("program_accept")
	game._command("back")
	game._command("back")
	_check(game.panel=="bedtime" and sim.funding.founder==96,"Return to bedtime after signing")
	_sleep()
	_sleep()
	_check(game.panel=="programs" and sim.program_info().due_today==1,"Warn before the last possible start for mentoring")
	game._command("back")
	_sleep()
	_tap("program_skip_deadline")
	game._shortcut(KEY_T)
	_check(game.panel=="programs" and sim.program_info().days==1,"The last morning still opens the checklist")
	game._command("back")
	_sleep()
	game._shortcut(KEY_ESCAPE)
	_check(game.panel=="bedtime" and sim.week==6,"Cancel sleep after reviewing deadline")
	game._shortcut(KEY_S)
	_tap("program_skip_deadline")
	game._shortcut(KEY_T)
	_check(game.panel=="programs" and sim.program_info().state=="closed" and not sim.funding_info().inbound,"Show missed presentation without granting rewards")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.free()

func _pack() -> void:
	var pack := Pack.new()
	var starter := Archive.decode(Pack.starter())
	_check(starter.files.has_all(["programs.json","PROGRAMS.txt"]),"Deliver settings with guide")
	var rules := Config.defaults("programs").duplicate(true)
	rules.programs[3].name = "Studio Fellowship"
	rules.programs[3].cash = 3200.0
	rules.topics[0].title = "Watch a tester"
	var docs := {
		"manifest.json":starter.files["manifest.json"],"programs.json":JSON.stringify(rules),
		"ui.json":'{"shortcuts":[{"key":"Y","action":"programs"}]}'
	}
	_check(not pack.preview(Archive.encode(docs)),"Preview accelerator settings")
	pack.accept()
	var check := Pack.parse(pack.editable())
	_check(not check.error and check.sections.programs==rules,"Settings survive export and re-import")
	docs["programs.json"] = '{"topics":[]}'
	_check(not pack.preview(Archive.encode(docs)).is_empty() and Config.section("programs")==rules,"Reject malformed curriculum atomically")
	Config.reset()
