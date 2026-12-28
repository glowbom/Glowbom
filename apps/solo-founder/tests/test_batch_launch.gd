extends SceneTree
## Play a batch with both accounts, real launch results and a disposable save.
const Company := preload("res://company.gd")
const Sketches := preload("res://tests/test_company.gd")
var game
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL ",detail)
		failures += 1

func _click(id: String) -> void:
	var surface: Node = game._campaign._frame if game._campaign else game.ui
	var b := surface.find_child(id,true,false) as Button
	_check(b!=null and b.is_visible_in_tree() and not b.disabled,"Available "+id+" on "+game.panel)
	if b:
		b.pressed.emit()

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game.store.file_path = "user://batch-launch-%d.json"%randi()
	game.sound = false
	game.motion = false
	root.add_child(game)
	game.set_process(false)
	var sim: Company = game.sim
	for id in ["new","start","skip","agents","job_contract","back","programs","program_detail_3","program_apply_3","back"]:
		game._command(id)
	game._morning()
	_check(game.panel=="programs" and sim.program_info().can_accept,"Admission opens before the new day starts")
	game._command("compose_acceptance")
	_check(not game._campaign,"No announcement before accepting terms")
	for id in ["back","pause","home","continue","slot0"]:
		game._command(id)
	_check(not game.panel and sim.program_info().can_accept,"Acknowledged offer stays available after reload")
	_click("tasks")
	_click("programs")
	_click("program_accept")
	_click("compose_acceptance")
	_check(game._campaign and game._campaign.account=="founder","Admission preview uses personal voice")
	game._shortcut(KEY_ESCAPE)
	_check(game.panel=="photo" and sim.publicity.info(2).posts==0,"Drafting does not publish")
	_click("compose_acceptance")
	_click("submit")
	_click("submit")
	var admitted := sim.publicity.info(sim.career.day)
	_check(admitted.founder_followers>0 and admitted.company_followers==0,"Personal announcement grows personal audience")
	_check(not game.ui.find_child("compose_acceptance",true,false),"Photo cannot repeat announcement")
	game._command("back")
	_click("program_detail_0")
	_click("program_mentor_0")
	game._shortcut(KEY_T)
	game._morning()
	sim.drafts = Sketches.DESIGNS[0].duplicate(true)
	_check(sim.launch(sim.Design.evaluate(sim.drafts,1,sim.track).score),"Launch during the batch")
	game.redraw()
	game._shortcut(KEY_T)
	_click("compose_launch")
	_check(game._campaign and game._campaign.account=="company","Product defaults to company")
	_click("submit")
	var launch := sim.publicity.info(sim.career.day)
	_check(launch.company_followers>0 and launch.founder_followers==admitted.founder_followers,"Company post credits only the company")
	_click("quote_post")
	_click("submit")
	_click("submit")
	var shared := sim.publicity.info(sim.career.day)
	_check(shared.posts==3 and shared.company_followers==launch.company_followers and shared.recent[0].kind=="repost","Founder repost is a new post")
	_check(sim.appearances.repost_source(sim).is_empty(),"Cannot double share the same post")
	game._command("back")
	_check(not sim.dilemma().is_empty(),"Social activity does not clear a release decision")
	game._command("option1")
	_click("tasks")
	_click("programs")
	_click("program_detail_1")
	_click("program_mentor_1")
	game._shortcut(KEY_T)
	_check(game.panel=="programs" and sim.program_info().can_demo,"Demo Day opens when ready")
	_click("program_rehearse")
	_click("program_demo")
	_click("compose_demo_day")
	_check(game._campaign and game._campaign.account=="company","Pitch has its own company announcement")
	_click("submit")
	_click("submit")
	var after := sim.publicity.info(sim.career.day)
	_check(after.posts==4 and after.recent[0].kind=="demo_day","Demo Day and release are separate occasions")
	game._command("compose_demo_day")
	_check(not game._campaign,"Presentation cannot be announced twice")
	for id in ["back","pause","home","continue","slot0"]:
		game._command(id)
	_check(sim.program_info().state=="graduated" and sim.publicity.info(sim.career.day)==after,"Graduation and both audiences survive reload")
	_check(game.ui.get_node("followers").get_child(2).text==game.ui.number(after.total_followers),"Desk counts both accounts")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.free()
	if not failures:
		print("Passed admission, personal announcement, company launch, repost, customer decision, Demo Day and reload.")
	quit(1 if failures else 0)
