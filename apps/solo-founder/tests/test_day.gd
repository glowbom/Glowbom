extends SceneTree
## End-to-end tests use a throwaway slot and a deterministic clock.
const Company := preload("res://company.gd")
const Fixtures := preload("res://tests/test_company.gd")
const Design := preload("res://design.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func _round_trip(sim: Company) -> void:
	var data := sim.to_dict()
	_expect(sim.restore(JSON.parse_string(JSON.stringify(data))),"Restore day %d"%sim.week)
	_expect(data==sim.to_dict(),"Restoring does not advance the company")

func _growth() -> void:
	var sim := Company.new()
	sim.setup("Victoria","Court Call","ping")
	sim.drafts = Fixtures.DESIGNS[0].duplicate(true)
	var score: int = Design.evaluate(sim.drafts,1,sim.track).score
	_expect(sim.launch(score) and sim.finish_task() and sim.decide(0) and sim.rest(),"Ship and resolve first customer")
	_expect(sim.metrics().revenue==sim.customers*10 and sim.metrics().users>sim.customers,"Free users and paying customers")
	var first := sim.metrics()
	var first_signups := sim.live_signups()
	sim.clock.tick(30.)
	_expect(sim.clock.activity=="lunch" and sim.live_signups()>first_signups,"Signups accrue before lunch")
	var noon := sim.live_signups()
	sim.clock.tick(30.)
	_expect(sim.clock.activity=="exercise" and sim.live_signups()>noon,"Audience grows away from keyboard")
	sim.clock.tick(8.)
	_expect(sim.clock.focus==10,"Both breaks improve retention")
	_round_trip(sim)
	_expect(sim.pivot("rides") and sim.metrics().users==0 and sim.metrics().retention==-1,"A pivot needs new traction")
	_expect(sim.pivot("ping") and sim.metrics()==first,"Returning to a paused project preserves metrics")
	for i in 7:
		_expect(sim.metrics().retention==-1 and sim.metrics().stickiness==-1,"Only report mature cohorts")
		_expect(sim.choose("work") and sim.finish_task() and sim.rest(),"Accrue a day of usage")
		_round_trip(sim)
	var m := sim.metrics()
	_expect(m.retention>=40 and m.stickiness==roundi(100.*m.users/m.weekly),"Measure D7 and distinct weekly activity")
	_expect(sim.audience.recent_users(sim.track).size()==7,"Seven days of chart data")
	_expect(sim.funding.info(m).inbound and sim.funding.state=="pending","Strong usage attracts an investor")
	_expect(sim.choose("work") and sim.finish_task() and sim.rest() and sim.funding.state=="offer","Inbound term sheet appears next morning")
	_expect(sim.metrics().retention>m.retention,"Breaks benefited the next cohort")
	var pending := sim.to_dict()
	var balance := sim.cash
	_expect(sim.respond(false) and sim.cash==balance and sim.funding.founder==100.,"Decline without changing capital")
	_expect(sim.restore(pending) and sim.pivot("language") and not sim.respond(true),"Pivot cancels the term sheet")
	_expect(sim.restore(pending) and sim.respond(true) and sim.cash>balance,"Can fund the company")
	_expect(sim.cash-balance==sim.funding.raised and not sim.respond(true),"Payment credited only once")
	_expect(sim.valuation==sim.customers*5000,"Cash injection alone cannot win")
	var stake := sim.funding.founder
	_expect(sim.pivot("orbit") and sim.funding.founder==stake and stake<100.,"Ownership stays diluted across pivots")
	_round_trip(sim)
	var good := sim.to_dict()
	for field in ["clock","audience","funding"]:
		var bad := good.duplicate(true)
		match field:
			"clock": bad.clock.elapsed = 980
			"audience": bad.audience.ping[0][0] = -1
			"funding": bad.funding.day += 1
		_expect(not sim.restore(bad) and sim.to_dict()==good,"Reject malformed "+field+" atomically")
	var legacy := good.duplicate(true)
	legacy.version = 6
	for id in preload("res://startups.gd").NEW_IDS:
		legacy.ideas.erase(id)
	for key in ["audience","clock","funding"]:
		legacy.erase(key)
	_expect(sim.restore(legacy) and sim.funding.day==legacy.week and sim.funding.founder==100.,"Migrate v6 without invented history")
	_expect(sim.audience.cohorts.is_empty() and sim.clock.hour==7.0,"Migrate to dawn")
	_round_trip(sim)

func _run() -> void:
	_growth()
	var game := preload("res://main.tscn").instantiate()
	game.store.file_path = "user://day-test-%d.json"%randi()
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	game._shortcut(KEY_N)
	game._opening.founder_field.text = "Al"
	game._shortcut(KEY_F)
	game._command("boom")
	game._command("repeat")
	game._shortcut(KEY_ESCAPE)
	game._shortcut(KEY_ENTER)
	var sim: Company = game.sim
	_expect(sim.founder=="Al" and sim.funding.boom and sim.funding.repeat_founder,"Configure market and founder")
	game._process(.25)
	_expect(sim.clock.elapsed==0.,"Prologue pauses clock")
	game._shortcut(KEY_ESCAPE)
	_check_view(game)
	game._shortcut(KEY_F)
	game._command("raise")
	game._process(.25)
	_expect(sim.clock.elapsed==0. and sim.funding.state=="pending","Fundraising menus pause clock")
	game._shortcut(KEY_F)
	game._shortcut(KEY_A)
	game._command("job_contract")
	game._shortcut(KEY_A)
	game._shortcut(KEY_SPACE)
	game._process(.25)
	_expect(sim.clock.elapsed==0. and sim.clock.paused,"Pause studio time")
	game._shortcut(KEY_SPACE)
	game._command("speed")
	game._process(.25)
	_expect(sim.clock.elapsed==10.,"4× speed")
	for phase in ["desk","lunch","desk","exercise","desk"]:
		game._shortcut(KEY_T)
		_expect(sim.clock.activity==phase and sim.week==1,"Jump to "+phase)
	for i in 80:
		game._process(.25)
	_expect(sim.clock.elapsed==900 and sim.cash==2000,"No idle bankruptcy")
	game._shortcut(KEY_T)
	_expect(game.panel=="bedtime","Show daily balance first")
	game._command("sleep")
	game._process(.25)
	_expect(sim.clock.activity=="sleep","Begin overnight scene")
	game._shortcut(KEY_4)
	game._shortcut(KEY_SPACE)
	_expect(not game.action and not sim.clock.paused,"No new work or stalled sleep")
	game._command("pause")
	game._command("home")
	game._command("continue")
	game._command("slot0")
	_expect(sim.clock.activity=="sleep","Reload in bed")
	for i in 7:
		game._process(.25)
	_expect(sim.cash==1900 and sim.week==2 and sim.clock.activity=="arrive","One set of bills, one contract and sunrise")
	game._shortcut(KEY_F)
	game._command("accept_round")
	_expect(sim.cash==4900 and sim.funding.raised==3000,"Angel round from a returning founder")
	game._shortcut(KEY_F)
	game._command("build")
	game._process(.25)
	_expect(sim.clock.elapsed<1.,"Time stops while drawing")
	_expect(game.saved,"Slot persisted across the entire routine")
	game._shortcut(KEY_ESCAPE)
	_realtime(game)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.queue_free()
	await process_frame
	if failures==0:
		print("Passed daily routine, sleep, delegation, cohort growth, funding, pivots and v6 migration.")
	quit(1 if failures else 0)

func _check_view(game: Node) -> void:
	for viewport in [Vector2(375,580),Vector2(390,844),Vector2(890,1100)]:
		game.ui.clear_view()
		game.ui.resize_to(viewport)
		game.ui.office(game.sim,true)
		var dock: Control = game.ui.day_hud
		_expect(dock.size.x<=184 and dock.position.x>game.ui.size.x*.25,"Clock stays on the right edge")
		var skip: Control = dock.get_node("skip_time")
		_expect(skip.size.x<=80 and skip.size.y>=44,"Next activity keeps a compact touch target")
		for child in game.ui.get_children():
			if child is Button:
				var rect: Rect2 = child.get_rect()
				_expect(not rect.has_point(game.ui.size*.5),"Center stays clear of "+child.name)
				_expect(Rect2(Vector2.ZERO,game.ui.size).encloses(rect),"Visible control "+child.name)
		var settings := Company.Config.defaults("ui").duplicate(true)
		settings.hud = "expanded"
		Company.Config.install({"ui":settings},{})
		_check_phone_rail(game.ui)
		Company.Config.reset()
	game.redraw()
	game.ui.get_node("pause").pressed.emit()
	game.ui.find_child("toggle_hud",true,false).pressed.emit()
	_expect(game._hud_hidden and not game.ui.day_hud,"Eye hides controls")
	game._shortcut(KEY_T)
	_expect(game._hud_hidden and game.ui.get_child_count()==0 and game.sim.clock.elapsed==60.,"Activity changes preserve clear view")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	game._unhandled_input(tap)
	tap.pressed = false
	game._unhandled_input(tap)
	_expect(not game._hud_hidden and game.ui.day_hud!=null and not game.panel,"Tap restores controls without opening a desk item")
	game._shortcut(KEY_H)
	game._shortcut(KEY_H)
	_expect(not game._hud_hidden and game.ui.day_hud!=null,"Keyboard can restore controls")
	game.sim.clock.elapsed = 0.
	game.redraw()

func _check_phone_rail(ui: Control) -> void:
	var rail := Rect2(12,0,98,ui.size.y)
	for live in [false,true]:
		for meeting in [false,true]:
			var sim := Company.new()
			if live:
				sim.published = Fixtures.DESIGNS[0].duplicate(true)
			if meeting:
				sim.hire(1)
			ui.clear_view()
			ui.office(sim,true)
			var state := "%s live=%s meeting=%s"%[ui.size,live,meeting]
			_expect(ui.has_node("live")==live and ui.has_node("meeting")==meeting,"Optional controls "+state)
			for id in ["walk","zoom_in","zoom_out"]:
				var button := ui.get_node_or_null(id) as Button
				_expect(button!=null and button.is_visible_in_tree(),"Visible "+id+" "+state)
				if not button:
					continue
				var rect := button.get_rect()
				_expect(rect.has_area() and rail.encloses(rect),id+" stays in left rail "+state)
				for other in ui.get_children():
					if other is Control and other!=button and other.is_visible_in_tree():
						_expect(not rect.intersects(other.get_rect()),"%s overlaps %s %s"%[id,other.name,state])

# Let the actual studio clock complete work. No T jumps or manual settlement.
func _realtime(game: Node) -> void:
	var sim: Company = game.sim
	var day := sim.week
	var initial := sim.cash
	sim.clock.elapsed = 210.0
	sim.clock.fast = false
	game.redraw()
	game._shortcut(KEY_4)
	game._shortcut(KEY_ENTER)
	_expect(game.ui.has_node("TaskProgress") and sim.task.get("id")=="work","Show task progress")
	for i in 36:
		game._process(.25)
	_expect(sim.clock.activity=="lunch" and game.ui.day_hud._percent.text=="50%","Continue through lunch")
	_expect(sim.cash==initial and sim.week==day,"No early cash or overnight changes")
	game._shortcut(KEY_SPACE)
	game._process(.25)
	_expect(sim.clock.elapsed==300.,"Pause the active job")
	game._shortcut(KEY_3)
	game._shortcut(KEY_1)
	game._shortcut(KEY_I)
	_expect(game.panel=="" and game.action=="" and sim.task.id=="work","Cannot overlap or pivot while working")
	game._command("pause")
	game._command("home")
	game._command("continue")
	game._command("slot0")
	_expect(sim.task.id=="work" and sim.clock.paused and sim.clock.elapsed==300.,"Reload the paused task")
	game._shortcut(KEY_SPACE)
	game._command("speed")
	for i in 8:
		game._process(.25)
	_expect(sim.task.id=="work" and sim.cash==initial,"4× clock stops short of payment")
	game._process(.25)
	_expect(not sim.task and not game.ui.has_node("TaskProgress") and sim.cash==initial+750,"Pay invoice on completion")
	_expect(day==sim.week and sim.funding.day==day and sim.clock.elapsed==390.,"13:30, same business day")
	game._command("build")
	game.book.pad.edit([Fixtures.CARD, Fixtures.BUTTON])
	game._shortcut(KEY_ENTER)
	game._shortcut(KEY_ENTER)
	for i in 18:
		game._process(.25)
	_expect(sim.product==1 and game.panel=="release","Clock fires a release once")
	game._shortcut(KEY_ENTER)
	game._shortcut(KEY_1)
	game._command("scale")
	game._command("commit")
	var balance := sim.cash
	for i in 11:
		game._process(.25)
	_expect(sim.task.id=="scale" and sim.capacity==4 and sim.cash==balance,"Capacity remains pending through workout")
	game._process(.25)
	_expect(sim.task.is_empty() and sim.capacity==20 and sim.cash==balance-300 and sim.week==day,"Activate new servers at 18:30")
	_expect(game.store.read_saves()[0].company.task.is_empty(),"Save automatically cleared task")
