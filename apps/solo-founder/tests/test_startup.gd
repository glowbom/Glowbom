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
	_expect(game._track=="ping", "New game opens with the one-tap pitch")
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
	game._shortcut(KEY_1)
	game.book.pad.edit([Fixtures.CARD,Fixtures.BUTTON])
	game._shortcut(KEY_ENTER)
	_expect(game.book.prototype is Flashcards,"Language phone")
	_expect(sim.launch_plan(game.book._report.score).pilot==150,"Brainstorm goal qualifies for a pilot")
	game._shortcut(KEY_ENTER)
	_expect(game.panel=="release" and sim.product==1,"Publish language app")
	game._shortcut(KEY_ENTER)
	game._shortcut(KEY_1)
	game._shortcut(KEY_A)
	game._command("job_sales")
	game._command("seat11")
	game._command("hire")
	_expect(sim.points==2 and game.studio.agents.meeting_pair==[0,11],"Cross-office onboarding")
	game._command("job_contract")
	_expect(not game.studio.agents.meeting_pair.is_empty(),"Assignment leaves discussion running")
	game._shortcut(KEY_M)
	_expect(game.studio.agents.meeting_pair.is_empty() and sim.points==2,"Skip does not spend points")
	game._shortcut(KEY_ESCAPE)
	game._shortcut(KEY_4)
	game._shortcut(KEY_ENTER)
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
		print("Passed all eight startup presets, prologue, playable pilots, meetings, pivots and reload.")
	quit(1 if failures else 0)
