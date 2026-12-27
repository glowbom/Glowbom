extends SceneTree
## Test the deadline at release time, the founder's receipt and the two
## paths into brainstorming (day-one preview and a later venture).
const Requests := preload("res://requests.gd")
const Company := preload("res://company.gd")
const Sketch := preload("res://tests/test_design.gd")
const Pack := preload("res://custom_pack.gd")
const View := preload("res://requests_view.gd")
const Config := preload("res://custom_config.gd")
var failures := 0
var selected := ""

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _board() -> void:
	var board := Requests.new()
	var first := board.info(1)
	_check(not Requests.validate(Config.defaults("requests")),"Default briefs")
	_check(first==board.info(7) and first.rows.size()==3 and first.end==7,"Inclusive first week")
	var seen := []
	for week in 8:
		var today := board.info(1+week*7)
		_check(today.start==1+week*7 and today.end==7+week*7,"Career week")
		for item: Dictionary in today.rows:
			seen.append(item.track)
			_check(not item.paid and item.deadline==today.end,"Fresh terms")
	for id in Requests.Startups.NEW_IDS:
		_check(seen.count(id)==3,"Equal exposure for "+id)
	_check(not board.complete(8,"model",2,100),"Expired")
	_check(not board.complete(1,"ping",2,100),"Legacy startup has no grant")
	var offer := board.find(1,"model")
	_check(board.complete(1,"model",offer.version-1,100).cash==0,"Version gate")
	var miss := board.complete(6,"model",offer.version,offer.score-1)
	_check(miss.cash==0 and miss.message.contains(str(offer.score)),"Retry after a low score")
	var expected := board.preview(7,"model",offer.version,offer.score)
	_check(expected.cash==offer.cash and not board.to_dict(),"Preview never claims")
	_check(board.complete(7,"model",offer.version,offer.score)==expected,"Last-day grant")
	_check(not board.complete(7,"model",9,100),"One grant per track in this round")
	var resumed := Requests.new()
	_check(resumed.restore(JSON.parse_string(JSON.stringify(board.to_dict())),7),"Receipt loads")
	for invalid in [null,[],{"model":8},{"model":2.5},{"model":0},{"model":true},{"old":1}]:
		_check(not resumed.restore(invalid,7),"Reject corrupt receipt")
	_check(resumed.find(7,"model").paid and not resumed.complete(7,"model",3,100),"Reload keeps claim")
	_check(resumed.complete(57,"model",3,100).cash==offer.cash,"New grant when the round repeats")

func _launch() -> void:
	var sim := Company.new()
	sim.setup("Ada","Bench","sketch")
	sim.drafts = [Sketch.CARD,Sketch.BUTTON]
	var score: int = Company.Design.evaluate(sim.drafts,1,sim.track).score
	var quote := sim.launch_plan(score)
	var before := sim.cash
	_check(quote.get("grant",{}).get("cash")==300 and quote.net==200,"Launch price includes grant and drawing cost")
	_check(sim.launch(score) and not sim.requests.to_dict() and sim.cash==before,"No award during build")
	_check(sim.restore(JSON.parse_string(JSON.stringify(sim.to_dict()))),"Resume pending launch")
	_check(sim.finish_task() and sim.cash==before+quote.net and sim.grant_news.contains("$300"),"Pay on completion")
	_check(sim.decide(0) and sim.pivot("model") and sim.pivot("sketch"),"Pivot away and return")
	_check(sim.restore(JSON.parse_string(JSON.stringify(sim.to_dict()))) and sim.requests.find(1,"sketch").paid,"Keep grant after pivot and reload")
	sim.drafts = [Sketch.CARD,Sketch.BUTTON,Sketch.SLOT]
	var next: int = Company.Design.evaluate(sim.drafts,2,sim.track).score
	_check(not sim.launch_plan(next).grant,"No duplicate credit in next release quote")
	sim.product = 2
	sim.customers = 25
	sim.capacity = 500
	sim.milestones = 2
	sim.career.check_buyers(sim)
	_check(sim.career_action("sell") and sim.career_action("advance") and sim.next_venture("New Bench","sketch",false),"Start a second company")
	_check(sim.week==1 and sim.career.day==2 and sim.requests.find(sim.career.day,"sketch").paid,"New company keeps the career day and receipt")

func _rules() -> void:
	var data := Config.defaults("requests").duplicate(true)
	data.period_days = 2
	data.count = 1
	data.rotation.reverse()
	data.offers.earth.cash = 411
	_check(not Requests.validate(data),"Custom terms")
	Config.install({"requests":data},{})
	var board := Requests.new()
	_check(board.info(1).rows.size()==1 and board.complete(2,"earth",4,100).cash==411,"Custom grant")
	_check(not board.find(3,"earth"),"Custom deadline")
	Config.reset()
	for patch in [{"count":0},{"count":9},{"period_days":1.5},{"period_days":31},{"rotation":[]},
			{"rotation":["model","model","model","model","model","model","model","model"]}]:
		_check(not Requests.validate(data.merged(patch,true)).is_empty(),"Reject bad calendar")
	for patch in [{"investor":" "},{"pitch":"abc\ndef"},{"title":"x".repeat(35)},{"score":101},
			{"version":0},{"cash":0},{"cash":1.5}]:
		var bad := data.duplicate(true)
		bad.offers.voice.merge(patch,true)
		_check(not Requests.validate(bad).is_empty(),"Reject bad terms")

func _zip() -> void:
	var original := Config.defaults("requests").duplicate(true)
	var files := {"manifest.json":FileAccess.get_file_as_string("res://custom/manifest.json"),
		"requests.json":'{"period_days":4,"offers":{"sketch":{"cash":888}}}'}
	var pack := Pack.new()
	var error := pack.preview(Pack.Archive.encode(files))
	_check(not error,"Preview requests ZIP "+error)
	if error:
		return
	pack.accept()
	_check(Requests.new().info(1).end==4 and Requests.new().find(1,"sketch").cash==888,"Partial changes take effect")
	var bytes := pack.editable()
	var saved := Pack.Archive.decode(bytes)
	_check(not saved.error and saved.files.has("REQUESTS.txt"),"Bundle editing instructions")
	var parsed := Pack.parse(bytes)
	_check(not parsed.error and parsed.sections.requests==Config.section("requests"),"Custom terms roundtrip")
	files["requests.json"] = '{"offers":{"sketch":{"score":76}}}'
	_check(not pack.preview(Pack.Archive.encode(files)) and pack.can_combine() and not pack.combine(),"Layer another request patch")
	var combined := Requests.new().find(1,"sketch")
	_check(combined.cash==888 and combined.score==76 and combined.deadline==4,"Keep prior settings when combining")
	pack.discard()
	files["requests.json"] = '{"offers":{"model":{"score":109}}}'
	_check(not pack.preview(Pack.Archive.encode(files)).is_empty(),"Reject invalid threshold")
	_check(Requests.new().find(1,"sketch").cash==888,"Rejected import keeps grants")
	Config.reset()
	_check(Config.section("requests")==original,"Original board after reset")

func _screen(extent: Vector2, preview: bool) -> void:
	var view := View.new()
	view.size = extent
	root.add_child(view)
	view.command.connect(func(id): selected = id)
	var sim := {"requests":Requests.new(),"career":{"day":8},"track":"service","status":"playing"}
	sim.requests.complete(8,"dex",3,100)
	view.open(null if preview else sim,preview)
	await process_frame
	await process_frame
	var panel: Panel = view.find_children("*","Panel",true,false)[0]
	_check(Rect2(Vector2.ZERO,extent).encloses(panel.get_rect()),"Visible request board")
	var buttons := ["back","request_idea_sketch","request_idea_cinema","request_idea_model"] if preview else ["back","request_idea_service","request_idea_voice"]
	_check(view.find_children("*","Button",true,false).size()==buttons.size(),"Only open grants are actionable")
	for id: String in buttons:
		var control := view.find_child(id,true,false) as Button
		_check(control!=null,"Button "+id)
		if control:
			var bounds := control.get_global_rect()
			_check(bounds.position.x>=panel.position.x and bounds.end.x<=panel.get_rect().end.x+1. and bounds.size.y>=42.,"Bounds "+id+" "+str(extent))
			selected = ""
			control.pressed.emit()
			_check(selected==id,"Route "+id)
	view.free()

func _press(game: Node, id: String) -> bool:
	var button := game.ui.find_child(id,true,false) as Button
	if not button:
		_check(false,"Missing "+id+" in "+game.panel)
		return false
	button.pressed.emit()
	return true

func _chooser() -> bool:
	var game := preload("res://main.tscn").instantiate()
	game.store.file_path = "user://requests-test-%d.json"%randi()
	game.motion = false
	game.sound = false
	root.add_child(game)
	game._command("new")
	var initial: String = game._track
	var before: Dictionary = game._ideas.duplicate()
	game._opening.company_field.text = "Signal"
	if _press(game,"requests") and _press(game,"request_idea_cinema") and _press(game,"back"):
		_check(game._track==initial and game._ideas==before,"Back keeps original startup and pitches")
		if game.panel=="new":
			_press(game,"requests")
		if _press(game,"request_idea_sketch"):
			var pitch := Requests.new().find(1,"sketch")
			_check(game.panel=="ideas" and game._board.track=="sketch" and game._board.ideas.sketch==pitch.pitch,"Brief opens in editable brainstorm")
			if _press(game,"accept_idea"):
				_check(game.panel=="new" and game._track=="sketch" and game._ideas.sketch==pitch.pitch,"Apply selected pitch")
				_check(game._opening.company_field.text=="Signal","Keep custom company name")
	game.queue_free()
	await process_frame
	await process_frame
	return true

func _run() -> void:
	_board()
	_launch()
	_rules()
	_zip()
	for extent in [Vector2(375,580),Vector2(800,474),Vector2(1120,720)]:
		await _screen(extent,true)
		await _screen(extent,false)
	Config.reset()
	_check(await _chooser()==true,"Chooser completed")
	if not failures:
		print("PASS investor requests, release grants, receipts, ZIP round trip and chooser")
	quit(1 if failures else 0)
