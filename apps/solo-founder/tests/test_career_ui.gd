extends SceneTree
## Exercise the actual review, picker and career commands in a temporary slot.
const Game := preload("res://main.tscn")
const Company := preload("res://company.gd")
const Locations := preload("res://locations.gd")
const Archive := preload("res://pack_archive.gd")
const Pack := preload("res://custom_pack.gd")
var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _initialize() -> void:
	call_deferred("_run")

func _click(game: Node, id: String) -> void:
	var button := game.ui.find_child(id,true,false) as Button
	_check(button!=null and button.is_visible_in_tree() and not button.disabled,"Clickable "+id)
	if button:
		button.pressed.emit()

func _run() -> void:
	var game := Game.instantiate()
	game.store.file_path = "user://career-ui-%d.json"%randi()
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	var sim: Company = game.sim
	game._shortcut(KEY_N)
	game._opening.company_field.text = "Harbor"
	game._shortcut(KEY_L)
	game._shortcut(KEY_3)
	_check(Locations.current()=="brazil" and game.studio.shot=="city","Preview Brazilian skyline")
	game._shortcut(KEY_ENTER)
	game._shortcut(KEY_ENTER)
	game._shortcut(KEY_ESCAPE)
	_check(sim.name=="Harbor" and sim.location=="brazil" and game.studio.room.meal_name.contains("Churrasco"),"Keep name and apply location")
	sim.clock.elapsed = 720.
	game._command("work")
	game._command("commit")
	game._shortcut(KEY_L)
	game._shortcut(KEY_2)
	game._shortcut(KEY_ESCAPE)
	_check(sim.location=="brazil" and Locations.current()=="brazil" and not sim.task.is_empty(),"Discard move during work")
	sim.clock.elapsed = 899.
	game._process(.2)
	_check(game.panel=="bedtime" and sim.cash==2750 and not sim.task,"Pay final invoice before automatic review")
	game._shortcut(KEY_ESCAPE)
	game._process(.25)
	game.redraw()
	_check(not game.panel and sim.week==1,"Review stays dismissed and day waits")
	for id in ["pause","home","continue","slot0"]:
		game._command(id)
	_check(game.panel=="bedtime" and sim.location=="brazil","Reload at 22:00")
	game._shortcut(KEY_S)
	sim.clock.elapsed = 969.
	game._process(.1)
	_check(game.ui.night._black.modulate.a==1. and sim.week==1 and sim.cash==2750,"Day card before settlement")
	game._shortcut(KEY_T)
	_check(sim.week==2 and sim.cash==2500 and game.studio.room.meal_name.contains("Feijoada"),"Advance exactly once and rotate menu")
	game._shortcut(KEY_R)
	sim.clock.elapsed = 899.
	game._process(.2)
	_check(game.panel=="bedtime" and not game.studio.outing,"Automatic review while walking")
	game._shortcut(KEY_S)
	game._shortcut(KEY_T)
	sim.product = 2
	sim.rating = 95
	sim.published = [[20,30,40,50]]
	sim.customers = 25
	sim.capacity = 500
	sim.milestones = 2
	sim.career.check_buyers(sim)
	sim.rest()
	sim.rest()
	game.redraw()
	_check(game.ui.day_hud.has_node("career"),"Buyer shows up in studio")
	var today := sim.week
	var offer: Dictionary = sim.career_info().offer
	game._command("work")
	game._command("commit")
	var finish := sim.task_end()
	var start := sim.clock.elapsed
	_click(game,"career")
	game._process(.25)
	_check(sim.clock.elapsed==start and offer.days==1,"Last-day review pauses the clock")
	_check(not game.ui.find_child("tab_confirm_sell",true,false),"Finish booked work before sale")
	for id in ["tab_confirm_sell","career_sell","career_pass_offer"]:
		game._command(id)
	_check(game._career_tab=="company" and sim.career_info().offer==offer,"Busy founder cannot sign or pass")
	_click(game,"finish_for_offer")
	var paid := sim.cash
	game._command("finish_for_offer")
	_check(game.panel=="career" and not sim.task and sim.clock.elapsed==finish and sim.cash==paid,"Finish work once and return to buyer")
	_check(sim.week==today and sim.career_info().offer==offer and game.saved,"Keep last-day offer and save without sleeping")
	_click(game,"tab_confirm_pass_offer")
	_check(game.ui.find_child("career_pass_offer",true,false)!=null,"Separate confirmation for declining")
	game._shortcut(KEY_ESCAPE)
	_check(sim.career_info().offer==offer,"Cancel decline keeps the offer")
	_check(game.ui.find_child("inbox",true,false)!=null,"Funding stays reachable during a buyout")
	game._command("inbox")
	_check(game.panel=="investors","Touch access to the investor inbox")
	game._command("back")
	game._shortcut(KEY_V)
	game._command("career_sell")
	_check(not sim.career.sold,"Confirm before sale")
	_click(game,"tab_confirm_sell")
	_check(game.ui.find_child("career_sell",true,false)!=null and not sim.career.sold,"Review is not a sale")
	game._shortcut(KEY_ESCAPE)
	_check(game.panel=="career" and not sim.career.sold,"Cancel signs nothing")
	game._shortcut(KEY_ESCAPE)
	# A launch that reaches 500 customers at 22:00 must show results and
	# the milestone choice before the buyer, then the normal evening review.
	sim.clock.elapsed = sim.clock.BEDTIME-60.*sim.clock.hours("build")
	sim.customers = 499
	sim.drafts = preload("res://tests/test_company.gd").DESIGNS[2].duplicate(true)
	_check(sim.launch(sim.Design.evaluate(sim.drafts,3,sim.track).score),"Book launch until bedtime")
	game.redraw()
	game._shortcut(KEY_V)
	_click(game,"finish_for_offer")
	_check(game.panel=="release" and sim.clock.elapsed==sim.clock.BEDTIME,"Launch receipt before sale")
	game._command("back")
	_check(not game.panel and not sim.dilemma().is_empty(),"Customer decision before sale")
	game._command("option0")
	_check(game.panel=="career" and sim.career_info().can_sell and sim.week==today,"Reopen offer before bedtime")
	game._shortcut(KEY_ESCAPE)
	_check(game.panel=="bedtime" and game.ui.find_child("career",true,false)!=null,"Last evening warns about expiring sale")
	for id in ["career","tab_confirm_sell","career_sell"]:
		game._command(id)
	_check(sim.career.sold and game.saved and game.panel=="career","Receipt committed")
	game._command("back")
	game._command("continue")
	game._command("slot0")
	_check(game.panel=="career" and sim.career.sold,"Resume as investor")
	var net: int = sim.career_info().wealth
	for id in ["tab_calls","career_ask","career_angel","career_advance","another"]:
		game._command(id)
	_check(game.panel=="new" and not game._opening.founder_field.editable,"Identity carries to the next startup")
	game._command("start")
	game._command("skip")
	_check(sim.cash==sim.Journal.opening_capital(sim.track) and sim.career_info().wealth==net-10000 and sim.career_info().portfolio.size()==1,"Portfolio follows the founder")
	_check(game.store.read_saves().size()==1 and game.saved,"One saved career")
	sim.product = 3
	sim.rating = 95
	sim.published = [[20,30,40,50]]
	sim.customers = 200000
	sim.capacity = 200000
	sim.milestones = 4
	game.redraw()
	game._command("grow")
	_check(sim.status=="playing" and game.saved,"Continue unicorn")
	for day in 8:
		sim.clock.elapsed = 900.
		sim.rest()
	game.redraw()
	for id in ["career","tab_confirm_ipo","career_ipo"]:
		game._command(id)
	_check(game.saved and sim.career.is_public and sim.career_info().lockup>0,"IPO, ownership and trading delay")
	game._command("inbox")
	_check(game.panel=="investors","Touch access to metrics after listing")
	game._command("back")
	game._shortcut(KEY_F)
	_check(game.panel=="investors" and not sim.funding_info().can_pitch,"Listed company can inspect usage")
	var file: String = game.store.file_path
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	_check_pack()
	if not failures:
		print("Passed review, night transition, cities, sale, investor days, second venture and IPO controls.")
	quit(1 if failures else 0)

func _check_pack() -> void:
	var files := {"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),
		"story.json":'{"night":{"sleep":"Call it a night"}}',
		"career.json":'{"offer_days":8}'}
	var data := Pack.parse(Archive.encode(files))
	_check(data.error=="" and data.sections.career.offer_days==8 and data.sections.story.night.sleep=="Call it a night","Merge optional career and night settings")
	files["story.json"] = '{"night":{"sleep":""}}'
	_check(Pack.parse(Archive.encode(files)).error!="","Reject a blank action")
	files.erase("story.json")
	files["career.json"] = '{"offer_days":100}'
	_check(Pack.parse(Archive.encode(files)).error!="","Reject impossible offer period")
