extends SceneTree
## Play through the live UI with a disposable slot, including skips and reloads.
const Company := preload("res://company.gd")
const Fixture := preload("res://tests/test_company.gd")
const Composer := preload("res://campaign_view.gd")
var game
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",reason)

func _press(ids: String) -> void:
	for id in ids.split(" "):
		game._command(id)

func _sizes(sim: Company) -> void:
	for extent in [Vector2(360,580),Vector2(800,474),Vector2(1120,720)]:
		var parent := Control.new()
		parent.size = extent
		root.add_child(parent)
		var draft := Composer.new()
		parent.add_child(draft)
		draft.configure(sim,"podcast","short",true)
		draft.choose("channel_work")
		draft.choose("channel_photo")
		draft.choose("channel_hunt")
		_check(draft.channels==["short","work","photo"],"Up to three channels")
		await process_frame
		await process_frame
		for b: Button in draft._frame.find_children("*","Button",true,false):
			var rect := b.get_global_rect()
			_check(rect.position.x>=0 and rect.end.x<=extent.x+1 and rect.size.y>=42.,"Button bounds "+str(b.name)+" "+str(extent))
		var submit := draft._frame.find_child("submit",true,false)
		_check(submit!=null and submit.get_global_rect().end.y<=extent.y,"Submit stays visible")
		parent.free()

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game.store.file_path = "user://test-campaign-%d.json"%randi()
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	_press("new start skip")
	var sim: Company = game.sim
	await _sizes(sim)
	_press("compose_podcast")
	_check(not game._campaign,"Draft requires the right screen")
	game._shortcut(KEY_B)
	_check(game._career_tab=="public" and game.ui.find_child("compose_post",true,false)!=null,"Accessible from a new company")
	game._shortcut(KEY_ENTER)
	game._shortcut(KEY_ESCAPE)
	_check(not game._campaign and sim.publicity.info(1).posts==0,"Cancel keeps daily slot")
	game._shortcut(KEY_1)
	game._campaign.choose("angle_proof")
	game._campaign.choose("channel_work")
	game._shortcut(KEY_ENTER)
	_check(game.saved and game._encounter.stage._kind=="podcast" and not game.ui.visible,"Save before recording")
	var state := sim.to_dict()
	game._background = false
	game._process(3.8)
	_check(game._encounter._beat==1,"Answer during episode")
	_press("career_advance compose_post")
	game._shortcut(KEY_SPACE)
	_check(not game._encounter and game._campaign.report.attending>=18,"Skip to event recap")
	game._shortcut(KEY_ENTER)
	_press("compose_podcast")
	_check(not game._campaign and game.ui.visible and sim.to_dict()==state,"Skip and double input never duplicate rewards")
	_press("back")
	sim.drafts = Fixture.DESIGNS[0].duplicate(true)
	_check(sim.launch(sim.Design.evaluate(sim.drafts,1,sim.track).score) and sim.finish_task(),"Ship the first release")
	game.panel = "release"
	game.redraw()
	var launch: Button = game.ui.find_child("compose_launch",true,false)
	_check(launch!=null,"Launch from release while next decision is pending")
	launch.pressed.emit()
	game._campaign.choose("channel_photo")
	game._shortcut(KEY_ENTER)
	_check(game._campaign.report.trials>0 and game.saved and not game._encounter,"Social trials committed before recap")
	game._shortcut(KEY_ENTER)
	_press("compose_launch")
	_check(not game._campaign and game.panel=="release","Return to release without a duplicate")
	if sim.dilemma():
		sim.decide(1)
	_press("back")
	sim.product = 2
	sim.rating = 95
	sim.customers = 500
	sim.capacity = 500
	sim.milestones = 3
	sim.career.check_buyers(sim)
	_press("career tab_confirm_sell career_sell tab_fund career_independent")
	_check(sim.career.sold and not sim.career_info().fund_size,"Confirmation required")
	_press("tab_confirm_independent back")
	_check(game._career_tab=="fund","Cancel returns to portfolio")
	_press("tab_confirm_independent career_independent career_office")
	_check(game._encounter.stage._kind=="office" and sim.career_info().independent,"Open independent office")
	_press("skip_encounter career_staff_0")
	game._process(8.)
	_check(not game._encounter and sim.career_info().staff.size()==1,"Finish office tour naturally")
	_press("tab_calls career_visit")
	_check(game._encounter.stage._kind=="visit" and sim.career_info().profit_chance>=0,"Analyst attends meeting")
	var guest: String = sim.career_info().deal.founder
	_press("skip_encounter career_fund_deal")
	_check(game._encounter._speaker.text==guest and game._encounter.stage._kind=="check","Sign with the correct founder even after a new introduction")
	_press("skip_encounter career_close_office")
	_check(sim.career_info().office,"Cannot close without confirmation")
	_press("tab_confirm_close_office career_close_office")
	_check(game._career_tab=="fund" and not sim.career_info().office,"Confirmed close")
	game.motion = false
	_press("career_advance tab_public compose_hackathon")
	game._shortcut(KEY_ENTER)
	_check(not game._encounter and game._campaign.report.attending>=12,"Reduced motion goes straight to results")
	game._shortcut(KEY_ENTER)
	_check(game.saved and game.store.read_saves().size()==1,"Valid saved game")
	var snapshot := sim.to_dict()
	_press("back continue slot0")
	_check(sim.to_dict()==snapshot,"Whole career restored from disk")
	var file: String = game.store.file_path
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	await process_frame
	if not failures:
		print("Passed keyboard and phone publishing, animated appearances, independent investment, meetings, skips and reload.")
	quit(int(failures>0))
