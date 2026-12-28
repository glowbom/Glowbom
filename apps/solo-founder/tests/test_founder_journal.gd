extends SceneTree
## Use real launches, tasks and overnight settlement. Allow either random
## offer order and every valid wait, without relying on a particular seed.
const Company := preload("res://company.gd")
const Config := Company.Config
const Journal := Company.Journal
const Pack := preload("res://custom_pack.gd")
const Sketch := preload("res://tests/test_company.gd")
const Saves := preload("res://saves.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _start(id := "earth") -> Company:
	var sim := Company.new()
	sim.setup("Ada","",id)
	return sim

func _ship(sim: Company) -> void:
	var sketches := Sketch.LESSONS if sim.track=="language" else Sketch.DESIGNS
	sim.drafts = sketches[sim.product].duplicate(true)
	var report := Company.Design.evaluate(sim.drafts,sim.product+1,sim.track)
	_check(sim.launch(report.score) and sim.finish_task(),"Launch "+sim.track)
	if sim.dilemma():
		_check(sim.decide(0),"First buyer for "+sim.track)

func _wait(sim: Company, first := true) -> Dictionary:
	var start := sim.week
	for night in (2 if first else 4):
		_check(sim.rest(),"Advance "+sim.track)
		var offer := sim.journal.active(sim)
		if offer:
			_check(sim.week-start>=(1 if first else 2) and offer.state=="offer" and offer.left==2,
				"Offer cadence for "+sim.track)
			return offer
	_check(false,"Expected a contract for "+sim.track)
	return {}

func _resume(sim: Company) -> void:
	var data := sim.to_dict()
	_check(sim.restore(JSON.parse_string(JSON.stringify(data))) and sim.journal.to_dict()==data.journal
		and sim.cash==data.cash,"Resume "+sim.track+" contract and balance")

func _catalog() -> void:
	var campaigns := Config.defaults("campaigns")
	_check(not Journal.validate(campaigns) and campaigns.tracks.size()==16,"Valid opening catalog")
	var budgets := {}
	for id in Company.Startups.ALL_IDS:
		var sim := _start(id)
		var row: Dictionary = campaigns.tracks[id]
		budgets[sim.cash] = true
		_check(sim.cash==row.capital and sim.setup_work("remote"),"Opening balance and policy for "+id)
		_ship(sim)
		_check(not sim.journal.tracks,"Launching alone does not roll an offer")
		var offer := _wait(sim)
		_check(row.cases.any(func(c): return offer.title==c.title and offer.prize==c.prize),"Local terms for "+id)
		_resume(sim)
		var before := sim.cash
		_check(sim.journal.decide(sim,"pass") and sim.cash==before and not sim.journal.decide(sim,"pass"),
			"Pass once without a charge on "+id)
	_check(budgets.size()>1 and _start("earth").cash>_start("sketch").cash,"Different levels of initial funding")

func _case(goal: String) -> Dictionary:
	var terms: Dictionary = Config.defaults("campaigns").tracks.earth.cases[0].duplicate()
	terms.goal = goal
	terms.target = {"quality":80.,"grow":4.,"expand":1.,"operations":1.}[goal]
	return terms

func _offer(goal: String) -> Company:
	var campaigns := Config.defaults("campaigns").duplicate(true)
	campaigns.tracks.earth.cases = [_case(goal)]
	Config.install({"campaigns":campaigns},{})
	var sim := _start()
	_ship(sim)
	_wait(sim)
	return sim

func _debut() -> void:
	var campaigns := Config.defaults("campaigns").duplicate(true)
	campaigns.tracks.model.debut_score = 80
	campaigns.tracks.model.cases = [campaigns.tracks.model.cases[0]]
	Config.install({"campaigns":campaigns},{})
	var sim := _start("model")
	_ship(sim)
	_check(sim.rating>=80 and sim.rest(),"Meet the score on the first night")
	var deal := sim.journal.active(sim)
	_check(deal.get("credit")==140 and deal.get("stake")==140,"Unlock the discounted offer immediately")
	_resume(sim)
	var bad := sim.to_dict()
	bad.journal.tracks.model.credit = 281
	_check(not sim.restore(bad),"Discount cannot create cash")
	campaigns.debut_discount_pct = 0
	Config.install({"campaigns":campaigns},{})
	var cash := sim.cash
	_check(sim.journal.decide(sim,"accept") and sim.cash==cash-140,"Discount survives pack change")
	_resume(sim)
	campaigns.debut_discount_pct = 50
	Config.install({"campaigns":campaigns},{})
	sim = _start("model")
	_check(sim.rest(),"Wait until day 2")
	_ship(sim)
	_check(_wait(sim).stake==280,"A late launch has no discount")
	Config.reset()

func _winning_contracts() -> void:
	for goal in Journal.GOALS:
		var sim := _offer(goal)
		var c := sim.journal.active(sim)
		var before := sim.cash
		_check(sim.journal.decide(sim,"accept") and not sim.journal.decide(sim,"accept")
			and not sim.journal.decide(sim,"pass") and sim.cash==before-c.stake,"Reserve one stake for "+goal)
		var signed := sim.journal.active(sim)
		_check(signed.state=="active" and signed.left==c.days and not sim.journal.decide(sim,"collect"),
			"No advance payment on "+goal)
		_resume(sim)
		# An existing good rating, customer base or capacity cannot by itself qualify.
		if goal=="operations":
			_check(sim.assign(0,"hosting") and sim.assign(0,"idle"),"Only the closing assignment counts")
		_check(sim.rest() and sim.journal.active(sim).state=="active" and sim.journal.active(sim).left==1,
			"Wait for new progress on "+goal)
		match goal:
			"quality": _ship(sim)
			"operations": _check(sim.assign(0,"hosting"),"Staff operations")
			"grow","expand":
				_check(sim.choose("scale") and sim.finish_task(),"Reserve hardware")
				if goal=="grow":
					_check(sim.choose("pitch") and sim.finish_task(),"Acquire new sites")
		var closing := sim.cash+int(sim.night_plan().net)
		_check(not sim.journal.decide(sim,"collect") and sim.rest() and sim.cash==closing
			and sim.journal.active(sim).state=="won","Resolve "+goal+" on the last night without autopay")
		_resume(sim)
		_check(sim.journal.decide(sim,"collect") and sim.cash==closing+c.prize and sim.history[0].contains(c.win),
			"Collect the gross prize for "+goal)
		_resume(sim)
		_check(not sim.journal.active(sim) and not sim.journal.decide(sim,"collect"),"No double claim after reload")
	Config.reset()

func _deadlines() -> void:
	var sim := _start()
	_check(sim.rest() and not sim.journal.tracks,"No offer before launch")
	_ship(sim)
	var offer := _wait(sim)
	var old_cash := sim.cash
	sim.cash = int(offer.stake)
	_check(not sim.journal.decide(sim,"accept") and sim.cash==offer.stake,"Keep a dollar in reserve")
	sim.cash = old_cash
	_check(sim.choose("work") and not sim.journal.decide(sim,"accept") and sim.finish_task()
		and sim.journal.active(sim)==offer,"Busy founder cannot sign and tasks do not consume nights")
	offer.title = "Edited copy"
	var first_title: String = sim.journal.active(sim).title
	_check(sim.rest() and sim.journal.active(sim).left==1 and sim.journal.active(sim).title!=offer.title,
		"Reading an offer cannot alter its terms")
	_check(sim.rest() and not sim.journal.active(sim) and sim.history.has("Offer expired · "+first_title)
		and not sim.journal.decide(sim,"accept"),"Unanswered offer expires")
	_resume(sim)
	var second := _wait(sim,false)
	_check(second.title!=first_title and sim.journal.tracks.earth.seen.size()==2
		and sim.journal.decide(sim,"pass"),"Second offer uses a new case")
	for n in 5:
		_check(sim.rest() and not sim.journal.active(sim),"An exhausted catalog never repeats "+second.title)
	sim = _offer("quality")
	_check(sim.rest() and sim.journal.active(sim).left==1 and sim.journal.decide(sim,"accept")
		and sim.journal.active(sim).left==2,"Signing on the last offer day gives the full contract term")
	_check(sim.rest() and sim.rest() and sim.journal.active(sim).state=="missed",
		"Old scores cannot win a new release contract")
	_resume(sim)
	old_cash = sim.cash
	_check(not sim.journal.decide(sim,"collect") and sim.journal.decide(sim,"close") and sim.cash==old_cash
		and not sim.journal.decide(sim,"close"),"A missed deadline forfeits exactly one stake")
	Config.reset()

func _pivot_and_saves() -> void:
	var sim := _offer("operations")
	sim.journal.path = "agents"
	_check(sim.journal.decide(sim,"accept"),"Sign before pivot")
	var signed := sim.journal.active(sim)
	var cash := sim.cash
	_check(sim.pivot("model") and sim.cash==cash and not sim.journal.active(sim),"Pivot cannot refill cash or transfer a deal")
	_ship(sim)
	_wait(sim)
	var temp := FileAccess.create_temp(FileAccess.WRITE,"journal","json",true)
	_check(temp!=null,"Temporary save slot")
	if not temp: return
	var store := Saves.new()
	store.file_path = temp.get_path_absolute()
	temp.close()
	_check(store.write_save("journal",sim.to_dict()),"Persist both projects")
	var slots := store.read_saves()
	DirAccess.remove_absolute(store.file_path)
	var resumed := Company.new()
	_check(slots.size()==1 and resumed.restore(slots[0].company) and resumed.journal.path=="agents"
		and resumed.journal.tracks.size()==2,"Reopen active and parked contracts")
	_check(resumed.pivot("earth") and resumed.journal.active(resumed)==signed,"Parked deadline and baseline stay frozen")
	_check(resumed.assign(0,"hosting") and resumed.rest() and resumed.journal.active(resumed).state=="won"
		and resumed.journal.tracks.model.left==2,"Resolve only the current product")
	var legacy := resumed.to_dict()
	legacy.erase("journal")
	_check(resumed.restore(legacy) and not resumed.journal.tracks and not resumed.journal.path
		and resumed.cash==legacy.cash,"A legacy save starts with a clean journal and preserves cash")
	Config.reset()

func _career() -> void:
	var sim := _offer("expand")
	_check(sim.journal.decide(sim,"accept"),"Sign before sale")
	sim.journal.path = "solo"
	sim.product = 2
	sim.customers = 25
	sim.capacity = 500
	sim.milestones = 2
	sim.career.check_buyers(sim)
	_check(sim.career_action("sell") and sim.career_action("advance") and sim.next_venture("Second","voice",false),
		"Sell with an open contract and found another company")
	_check(not sim.journal.tracks and not sim.journal.path and sim.cash==Journal.opening_capital("voice"),
		"New company starts its own journal and receives the new budget")
	_resume(sim)
	Config.reset()

func _invalid_saves() -> void:
	var sim := _offer("operations")
	var before := sim.to_dict()
	for bad in [null,[],{},{"path":"fake","tracks":{}},{"path":"","tracks":{"unknown":{}}}]:
		_check(not sim.restore(before.merged({"journal":bad},true)) and sim.to_dict()==before,
			"Reject malformed journal without changing the live company")
	for patch in [{"seen":[]},{"seen":[0,0]},{"seen":[8]},{"seen":[1.5]},{"left":0},{"left":3},
			{"wait":1},{"baseline":1},{"state":"paid"},{"deal":{}},{"state":"missed","left":1},
			{"state":"active","left":3},{"state":"active","baseline":5},{"state":"won","left":2},
			{"state":"","deal":{},"left":0,"wait":5},{"deal":{"prize":100}},
			{"deal":_case("grow").merged({"stake":-1},true)}]:
		var corrupted := before.duplicate(true)
		corrupted.journal.tracks.earth.merge(patch,true)
		_check(not sim.restore(corrupted) and sim.to_dict()==before,"Reject invalid contract "+str(patch))
	Config.reset()

func _zip(campaigns: Dictionary, starting_cash := 0) -> PackedByteArray:
	var files := {"manifest.json":FileAccess.get_file_as_string("res://custom/manifest.json"),
		"campaigns.json":JSON.stringify(campaigns)}
	if starting_cash:
		files["gameplay.json"] = JSON.stringify({"economy":{"starting_cash":starting_cash}})
	return Pack.Archive.encode(files)

func _packs() -> void:
	var pack := Pack.new()
	var custom := _case("operations").merged({"title":"Night watch","stake":0,"prize":777,"days":1},true)
	var patch := {"narration":false,"tracks":{"earth":{"capital":4321,"source":"A local lab",
		"opening":"Your shift begins at sunset.","cases":[custom]},"model":{"cases":[]}}}
	var error := pack.preview(_zip(patch))
	_check(not error,"Install partial campaign ZIP "+error)
	if error: return
	pack.accept()
	var settings := Config.section("campaigns")
	var editable := pack.editable()
	var copy := Pack.parse(editable)
	_check(not copy.error and copy.sections.campaigns==settings and not settings.narration
		and Pack.Archive.decode(editable).files.has("CAMPAIGNS.txt"),"Export terms with instructions")
	var sim := _start()
	_check(sim.cash==4321 and _start("model").cash==Config.defaults("campaigns").tracks.model.capital,
		"Unchanged products retain their own budget")
	var empty := _start("model")
	_ship(empty)
	_check(empty.rest() and empty.rest() and not empty.journal.tracks,"No cases means no offers")
	_ship(sim)
	var offer := _wait(sim)
	var cash := sim.cash
	_check(offer.title==custom.title and sim.journal.decide(sim,"accept") and sim.cash==cash,"Custom free contract")
	_check(not pack.preview(_zip({"events":false},3333)) and pack.can_combine() and not pack.combine(),
		"Layer a campaign patch and legacy starting cash")
	_check(_start().cash==3333 and _start("inbox").cash==3333 and sim.cash==cash
		and Config.section("campaigns").tracks.earth.capital==4321,"Shared legacy cash overrides only new companies")
	pack.accept()
	var muted := _start()
	_ship(muted)
	_check(muted.rest() and muted.rest() and not muted.journal.tracks,"Disabled events suppress new offers")
	_check(not pack.preview(_zip({"events":false,"tracks":{"earth":{"cases":[]}}})),"Replace the signed catalog")
	_resume(sim)
	_check(sim.assign(0,"hosting") and sim.rest() and sim.journal.active(sim).state=="won","Finish removed contract")
	cash = sim.cash
	_check(sim.journal.decide(sim,"collect") and sim.cash==cash+777,"Keep the original prize after ZIP replacement")
	pack.discard()
	for invalid in [{"debut_discount_pct":101},{"tracks":{"earth":{"debut_score":-1}}},{"events":1},{"narration":"silent"},{"tracks":{"unknown":{}}},
			{"tracks":{"earth":{"capital":0}}},{"tracks":{"model":{"opening":" "}}},
			{"tracks":{"voice":{"cases":[custom,custom,custom,custom,custom,custom,custom,custom,custom]}}}]:
		_check(not pack.preview(_zip(invalid)).is_empty() and _start().cash==3333,"Reject malformed campaign patch")
	for invalid in [{"title":" "},{"win":"line\nbreak"},{"miss":"x".repeat(141)},{"prize":0},{"days":11},{"days":1.5},
			{"goal":"pay"},{"goal":"quality","target":101},{"goal":"grow","target":0},{"target":2},
			{"goal":"expand","target":2},{"stake":777},{"prize":5000001},{"extra":true}]:
		var bad := custom.merged(invalid,true)
		_check(not pack.preview(_zip({"tracks":{"earth":{"cases":[bad]}}})).is_empty()
			and _start().cash==3333,"Reject invalid offer terms "+str(invalid))
	Config.reset()

func _run() -> void:
	_catalog()
	_debut()
	_winning_contracts()
	_deadlines()
	_pivot_and_saves()
	_career()
	_invalid_saves()
	_packs()
	if not failures:
		print("Passed opening capital, contracts, active nights, pivots, journal saves and campaign ZIPs.")
	quit(int(failures>0))
