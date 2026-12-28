extends SceneTree
## Click through a real save, from the spoken pitch to a settled contract.
const Config := preload("res://custom_config.gd")
const Opening := preload("res://opening.gd")
var game
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, note: String) -> void:
	if not ok:
		printerr("FAIL ", note)
		failures += 1

func _tap(ids: String, destination: String) -> void:
	for id in ids.split(" "):
		var b := game.ui.find_child(id,true,false) as Button
		if not b or b.disabled:
			_check(false,"Missing "+id+" in "+game.panel)
			return
		b.pressed.emit()
	_check(game.panel==destination,ids+" went to "+game.panel+" instead of "+destination)

func _run() -> void:
	game = preload("res://main.tscn").instantiate()
	game.store.file_path = "user://campaign-ui-%d.json"%randi()
	game.motion = false
	root.add_child(game)
	game.set_process(false)
	game.sound = true
	var data := Config.defaults("campaigns").duplicate(true)
	for track in data.tracks:
		var audio := load("res://narration/"+track+".mp3") as AudioStream
		_check(audio!=null and audio.get_length()>1.0 and Opening.has_voice(track,false),"Voice for "+track)
	data.tracks.model.opening = "A custom story."
	data.tracks.earth.cases = [data.tracks.earth.cases[1]]
	Config.install({"campaigns":data},{})
	_check(not Opening.has_voice("model",false),"Don't narrate a rewritten story")
	for id in ["new","earth","start"]:
		game._command(id)
	var sim = game.sim
	_check(game.panel=="intro" and sim.cash==7600 and game.narrator.playing and game.narrator.stream.resource_path.ends_with("/earth.mp3"),"Orbital setup")
	_tap("narrate","intro")
	_check(not game.narrator.playing,"Mute")
	_tap("narrate","intro")
	_check(game.narrator.playing,"Replay")
	_tap("advance advance","intro")
	_check(game.ui.find_children("*","Label",true,false).any(func(l): return l.size.y>=20 and l.text.contains("80+") and l.text.contains("50%")),"Visible day 1 target")
	_tap("skip skip_time","")
	_check(not game.narrator.playing,"Stop after opening line")
	game.sound = false
	_tap("goals goal_path_people goal_step_0","people")
	_check(game._people_tab=="hire","Show available teammates")
	_tap("back goal_path_agents goal_step_0","agents")
	_tap("back goal_path_solo goal_step_0 job_contract back","goals")
	_check(sim.restore(sim.to_dict()) and sim.journal.path=="solo","Saved solo path")
	_tap("goal_step_0","programs")
	_check(game._program_detail>=0 and sim.program_info().programs[game._program_detail].solo,"Selected the fellowship")
	_tap("back back","goals")
	_tap("goal_path_free back","")
	_check(sim.cash==7600,"Guidance did not spend money")
	sim.drafts = preload("res://tests/test_company.gd").DESIGNS[0].duplicate(true)
	var score = sim.Design.evaluate(sim.drafts,1,sim.track).score
	_check(sim.launch(score) and sim.finish_task() and sim.decide(0),"Release")
	for night in 2:
		_check(sim.rest(),"Advance to the offer")
		if sim.journal.active(sim): break
	game._save()
	game.redraw()
	_tap("skip_time project goals opportunity back back back","")
	var cash: int = sim.cash
	_tap("opportunity deal_accept","opportunity")
	_check(sim.week==2 and sim.cash==cash-625,"Day-one discount applied once")
	_tap("deal_step","")
	_check(game.action=="scale" and not sim.task,"Expansion quote, no automatic purchase")
	_tap("back","opportunity")
	_tap("deal_step commit skip_time","")
	_check(sim.rest() and sim.journal.active(sim).state=="won","Met the target at close")
	game._save()
	game.redraw()
	cash = sim.cash
	_tap("skip_time opportunity deal_collect","")
	_check(sim.cash==cash+5380 and not sim.journal.active(sim),"Paid and cleared")
	_tap("goals back","")
	DirAccess.remove_absolute(game.store.file_path)
	game.queue_free()
	await create_timer(.12).timeout
	Config.reset()
	if not failures:
		print("Passed campaign narration, path switching, eligibility, signup and payout.")
	quit(1 if failures else 0)
