extends SceneTree
## Exercise the real menu commands and draft/meeting flow against a temporary slot.
const Startups := preload("res://startups.gd")
const VenturePhone := preload("res://venture_phone.gd")
const Flashcards := preload("res://flashcards.gd")
const Fixtures := preload("res://tests/test_company.gd")
const Team := preload("res://team.gd")
const Hypothesis := preload("res://hypothesis.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func _finish_task(game: Node, id: String, hours: int) -> void:
	var sim: RefCounted = game.sim
	var day: int = sim.week
	var start: float = sim.clock.elapsed
	var saved: Dictionary = game.store.read_saves()[0].company
	_expect(sim.task.get("id")==id and not sim.clock.paused,id+" starts the clock")
	_expect(saved.version==8 and saved.task.get("id")==id and absf(saved.task.start-start)<.01,id+" saves the active task")
	var funding: Dictionary = sim.funding.to_dict().duplicate(true)
	game._shortcut(KEY_T)
	_expect(sim.task.is_empty() and sim.week==day,id+" finishes within the day")
	_expect(absf(sim.clock.elapsed-start-hours*60.)<.01,id+" advances only its scheduled hours")
	_expect(sim.funding.to_dict()==funding,id+" leaves investor deadlines alone")
	_expect(game.store.read_saves()[0].company.task.is_empty(),id+" clears the completed task from the save")

func _sleep(game: Node) -> void:
	var sim: RefCounted = game.sim
	var day: int = sim.week
	var cash: int = sim.cash
	var points: int = sim.points
	for i in 8:
		if game.panel=="bedtime":
			break
		game._shortcut(KEY_T)
	_expect(game.panel=="bedtime" and sim.week==day and sim.cash==cash,"Bedtime previews the night for free")
	var net: int = sim.night_plan().net
	game._shortcut(KEY_S)
	_expect(sim.clock.elapsed>sim.clock.BEDTIME and sim.week==day,"Going to bed starts the night")
	_expect(sim.cash==cash and sim.points==points,"No bills, agent income or meeting until morning")
	game._shortcut(KEY_T)
	_expect(sim.week==day+1 and sim.clock.hour==7. and sim.task.is_empty(),"Wake at 07:00 on the next day")
	_expect(sim.cash==cash+net,"Settle one night of income and costs")

func _run() -> void:
	var game := preload("res://main.tscn").instantiate()
	game.store.file_path = "user://startup-test-%d.json"%randi()
	game.motion = false
	game.sound = false
	root.add_child(game)
	var sim: RefCounted = game.sim
	_expect(Team.tool(4)=="Grok Build" and Team.tool(5)=="Grok Build" and Team.tool(6)=="Grok Bot","Updated tools")
	for track in Hypothesis.SEEDS:
		var tested := {}
		for prompt in Hypothesis.SEEDS[track]:
			tested[Hypothesis.group(prompt)] = true
		_expect(tested.size()==4,"Prompts cover all four test audiences in "+track)
	game._shortcut(KEY_N)
	_expect(game._track=="model", "New game opens with the model lab")
	for i in Startups.NEW_IDS.size():
		var id: String = Startups.NEW_IDS[i]
		game._shortcut(KEY_1+i)
		_expect(game._track==id and game._opening.company_field.text==Startups.DEFAULTS[id], "Select "+id)
	game._shortcut(KEY_I)
	game._board.command.emit("catalog")
	game._board.command.emit("accept_idea")
	_expect(game._track=="ping", "Classic collection starts with one-tap social")
	for i in Startups.IDS.size():
		var id: String = Startups.IDS[i]
		game._shortcut(KEY_1+i)
		_expect(game._track==id and game._opening.company_field.text==Startups.DEFAULTS[id], "Select "+id)
		_expect(game._ideas[id]==Startups.PITCHES[id] and not game._ideas[id].is_empty(), "Pitch preset "+id)
	game._shortcut(KEY_RIGHT)
	_expect(game._track=="ping", "Wrap through the list")
	game._opening.founder_field.text = "Mia"
	game._opening.company_field.text = "Sunrise"
	game._shortcut(KEY_I)
	for id in Startups.IDS:
		game._board.command.emit("idea_"+id)
		game._board.command.emit("suggest")
		_expect(game._board.ideas[id]!=Startups.PITCHES[id], "Try another pitch for "+id)
		game._board.command.emit("preset")
		_expect(game._board.ideas[id]==Startups.PITCHES[id], "Restore preset for "+id)
	game._board.command.emit("suggest")
	var idea: String = game._board.ideas.language
	_expect(not idea.is_empty(),"Suggestion generated")
	game._board.command.emit("accept_idea")
	_expect(game.panel=="new" and game._opening.company_field.text=="Sunrise","Keep custom company name through selection")
	game._shortcut(KEY_ENTER)
	_expect(game.panel=="intro" and sim.founder=="Mia" and sim.track=="language" and sim.ideas.language==idea,"Personalized intro")
	game._shortcut(KEY_ENTER)
	game._shortcut(KEY_SPACE)
	_expect(game._intro_step==2 and sim.week==1,"Reading the prologue is free")
	game._shortcut(KEY_ESCAPE)
	_expect(sim.clock.hour==7. and sim.task.is_empty(),"Start the first day at 07:00")
	game._shortcut(KEY_SPACE)
	game._shortcut(KEY_1)
	game.book.pad.edit([Fixtures.CARD,Fixtures.BUTTON])
	game._shortcut(KEY_ENTER)
	_expect(game.book.prototype is Flashcards,"Language phone")
	_expect(sim.launch_plan(game.book._report.score).pilot==150,"Brainstorm goal qualifies for a pilot")
	var first_plan: Dictionary = sim.launch_plan(game.book._report.score)
	_expect(sim.clock.paused and sim.clock.elapsed==0.,"Sketch and test while paused")
	game._shortcut(KEY_ENTER)
	_expect(sim.product==0 and sim.published.is_empty() and sim.cash==2000,"Build starts before publication")
	_finish_task(game,"build",3)
	_expect(game.panel=="release" and sim.product==1 and sim.clock.hour==10.,"Publish language app at 10:00")
	_expect(sim.cash==2000+first_plan.net and sim.week==1,"Pay the pilot at launch without a second day")
	game._shortcut(KEY_ENTER)
	_expect(not sim.dilemma().is_empty(),"Closing release reveals the customer story")
	game._shortcut(KEY_1)
	game._process(.12345)
	var elapsed: float = sim.clock.elapsed
	_expect(is_equal_approx(elapsed,181.2345),"Studio clock advances ten game minutes per second")
	game._shortcut(KEY_A)
	game._process(.2)
	_expect(sim.clock.elapsed==elapsed,"Agent management stops the clock")
	game._command("job_sales")
	game._command("seat11")
	game._command("hire")
	_expect(sim.points==2 and game.studio.agents.meeting_pair==[0,11],"Cross-office onboarding")
	game._command("job_contract")
	_expect(not game.studio.agents.meeting_pair.is_empty(),"Assignment leaves discussion running")
	game._shortcut(KEY_M)
	_expect(game.studio.agents.meeting_pair.is_empty() and sim.points==2,"Skip does not spend points")
	game._shortcut(KEY_ESCAPE)
	var paid: int = sim.cash
	var invoice: int = 750+sim.customers*6
	game._shortcut(KEY_4)
	game._shortcut(KEY_ENTER)
	_expect(sim.cash==paid and sim.meeting.kind=="hire","Freelance invoice stays pending")
	_finish_task(game,"work",3)
	_expect(sim.cash==paid+invoice and sim.points==2,"Freelance pays without agent income or a second meeting")
	var capacity: int = sim.capacity
	game._shortcut(KEY_3)
	game._shortcut(KEY_ENTER)
	_expect(sim.capacity==capacity,"Server upgrade stays pending")
	_finish_task(game,"scale",2)
	_expect(sim.capacity>capacity,"More capacity after two hours")
	var customers: int = sim.customers
	game._shortcut(KEY_2)
	game._shortcut(KEY_ENTER)
	_expect(sim.customers==customers,"Pitch leaves signups pending")
	_finish_task(game,"pitch",2)
	_expect(sim.customers>customers and sim.points==2 and sim.week==1,"Four tasks fit before the first night")
	_sleep(game)
	_expect(sim.meeting.kind=="work" and sim.points==5,"Workers with different jobs earn three points")
	game._shortcut(KEY_M)
	_expect(game.panel=="agents" and game.studio.agents.meeting_pair.size()==2 and sim.points==5,"Watch the work meeting for free")
	game.studio.agents.animate(15.)
	_expect(game.studio.agents.meeting_pair.is_empty(),"Meeting returns to desk")
	game._shortcut(KEY_ESCAPE)
	var balance: int = sim.cash
	var live: Array = sim.published.duplicate(true)
	game._shortcut(KEY_I)
	game._board.command.emit("borrow")
	game._board.command.emit("idea_bakery")
	_expect(game._board.track=="bakery" and game._board.ideas.bakery==idea,"Test the same pitch in a second market")
	game._shortcut(KEY_ESCAPE)
	_expect(sim.track=="language" and sim.ideas.bakery==Startups.PITCHES.bakery,"Cancel leaves pitches untouched")
	game._shortcut(KEY_I)
	game._board.command.emit("idea_bakery")
	game._board.command.emit("suggest")
	game._board.command.emit("accept_idea")
	_expect(sim.track=="bakery" and sim.product==0 and sim.parked.language.published==live and sim.cash==balance,"Park the language project")
	game._shortcut(KEY_1)
	game.book.pad.edit([Fixtures.CARD])
	game._shortcut(KEY_ESCAPE)
	game._command("home")
	game._command("continue")
	game._command("slot0")
	_expect(sim.track=="bakery" and sim.drafts.size()==1 and sim.parked.language.published==live,"Resume both projects")
	game._shortcut(KEY_I)
	game._board.command.emit("idea_language")
	game._board.command.emit("accept_idea")
	_expect(sim.track=="language" and sim.published==live and sim.parked.bakery.drafts.size()==1 and sim.points==5,"Return with layout and team intact")
	for id in ["ping", "rides", "inbox", "orbit", "robots", "clips"]:
		if sim.clock.elapsed+180.>=sim.clock.BEDTIME:
			_sleep(game)
		game._shortcut(KEY_I)
		game._board.command.emit("idea_"+id)
		game._board.command.emit("accept_idea")
		_expect(sim.track==id and sim.ideas[id]==Startups.PITCHES[id], "Pivot to "+id)
		game._shortcut(KEY_1)
		game.book.pad.edit([Fixtures.CARD,Fixtures.BUTTON])
		game._shortcut(KEY_ENTER)
		_expect(game.book.prototype is VenturePhone and game.book.prototype.track==id, "Interactive preview "+id)
		_expect(game.book._report.score>=50 and sim.launch_plan(game.book._report.score).pilot==150, "Reach pilot goal "+id)
		game._shortcut(KEY_ENTER)
		_finish_task(game,"build",3)
		_expect(game.panel=="release" and sim.product==1, "Publish "+id)
		game._shortcut(KEY_ENTER)
		game._shortcut(KEY_1)
	game._command("home")
	game._command("continue")
	game._command("slot0")
	_expect(sim.track=="clips" and sim.parked.size()==7 and sim.parked.language.published==live,"Reload all eight markets")
	_expect(game.saved and game.store.read_saves().size()==1,"Single company slot")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.queue_free()
	await process_frame
	await process_frame
	if not failures:
		print("Passed eight startups, four timed tasks, sleep, meetings, pivots and reload.")
	quit(1 if failures else 0)
