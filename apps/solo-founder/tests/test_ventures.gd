extends SceneTree
## Check customer decisions, unit economics, legacy compatibility and agent-written patches.
const Company := preload("res://company.gd")
const Startups := Company.Startups
const Config := Company.Config
const Pack := preload("res://custom_pack.gd")
const Fixtures := preload("res://tests/test_company.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _launch(id: String) -> Company:
	var sim := Company.new()
	sim.setup("Lee","",id)
	sim.drafts = Fixtures.DESIGNS[0].duplicate(true)
	var report := Company.Design.evaluate(sim.drafts,1,id)
	_check(report.score>=90 and sim.launch(report.score) and sim.finish_task(),"Draw and launch "+id)
	return sim

func _deals() -> void:
	for id in Startups.NEW_IDS:
		var terms: Dictionary = Config.section("business").terms[id]
		var card := Startups.card(id)
		for n in 6:
			var brief := Company.Design.brief(n+1,id)
			_check(brief.request==card.briefs[n][1] and brief.names==card.names,"Drawing brief "+id)
		for index in 2:
			var offer: Dictionary = terms.offers[index]
			var sim := _launch(id)
			var initial := sim.cash
			_check(sim.dilemma().title==card.milestones["1"].title and sim.decide(index),"Decision "+id)
			_check(sim.cash==initial+offer.cash and sim.points==offer.points and sim.referrals==offer.trials,"Settle "+id)
			_check(not sim.decide(index) and sim.history[0]==offer.outcome,"One decision per milestone")
			_check(sim.pivot("ping") and not sim.referrals and sim.restore(JSON.parse_string(JSON.stringify(sim.to_dict()))),"Park "+id)
			_check(sim.pivot(id) and sim.referrals==offer.trials,"Referrals travel with the product")
			var plan := sim.night_plan()
			var customers: int = sim.customers+plan.added
			_check(plan.serving==customers*terms.cost and plan.billing.total==customers*terms.price,"Price and delivery "+id)
			_check(plan.net==plan.billing.total-plan.serving-sim.BILLS,"Overnight margin "+id)
			_check(plan.trials>=offer.trials and sim.rest() and not sim.referrals,"Settle referred trials once")
			_check(sim.restore(sim.to_dict()),"Reopen after sleep")
	var short := _launch("model")
	short.cash = 600
	_check(short.dilemma().options[1].locked and not short.decide(1) and short.decide(0),"An unaffordable bid leaves another choice")

func _legacy() -> void:
	var sim := _launch("ping")
	var saved := sim.to_dict()
	saved.erase("requests")
	saved.erase("referrals")
	for id in Startups.NEW_IDS:
		saved.ideas.erase(id)
	_check(sim.restore(saved) and sim.ideas.size()==16 and sim.track=="ping","Import original v8")
	_check(sim.decide(0) and sim.pivot("earth") and sim.pivot("ping") and sim.product==1,"Play both catalogs in one save")
	var bad := sim.to_dict()
	bad.ideas.erase("model")
	_check(not sim.restore(bad),"Reject a partially missing catalog")
	bad = sim.to_dict()
	bad.referrals = -1
	_check(not sim.restore(bad),"Reject negative trial counts")

func _zip(patch: Dictionary) -> PackedByteArray:
	var files := {"manifest.json":FileAccess.get_file_as_string("res://custom/manifest.json")}
	for key in patch:
		files[key+".json"] = JSON.stringify(patch[key])
	return Pack.Archive.encode(files)

func _operations() -> void:
	var labels := []
	for id in Startups.ALL_IDS:
		var sim := Company.new()
		sim.setup("Lee","",id)
		_check(sim.offers()[1].disabled and sim.offers()[2].disabled,"Launch required before growth or expansion")
		for label in [sim.growth_title(),sim.scale_title()]:
			_check(label not in labels and not label.contains("Pitch") and not label.contains("servers"),"Distinct operation "+label)
			labels.append(label)
		sim.product = 1
		sim.capacity = 20
		sim.customers = 2
		sim.milestones = 1
		if id in Startups.IDS:
			sim.capacity = 4
			_check(sim.offers()[1].added==2 and sim.offers()[2].net==-300 and not sim.can_grow_directly(),"Classic rates for "+id)
			var title := sim.scale_title()
			_check(sim.choose("scale") and sim.task_title()==title and not sim.task.has("actions"),"Classic task format for "+id)
			_check(sim.restore(sim.to_dict()) and sim.finish_task() and sim.capacity==20 and sim.cash==sim.Journal.opening_capital(id)-300
				and sim.history[0].contains(title),"Resume classic expansion for "+id)
			continue
		if id=="voice": sim.clock.elapsed = 360.
		if id=="sketch": sim.pitched_today = true
		var base: Dictionary = sim.offers()[1]
		_check(not base.detail.contains("(active)") and base.added==2,"Base demand for "+id)
		match id:
			"model": sim.rating = 80
			"voice": sim.clock.elapsed = 240.
			"cinema": sim.publicity.pending = 1
			"sketch": sim.pitched_today = false
			"service": sim.clock.elapsed = 600.
			"replay": sim.product = 2
			"dex": sim.assign(0,"hosting")
			"earth": sim.week = 2
		var offer: Dictionary = sim.offers()[1]
		_check(offer.detail.contains("(active)") and offer.added>sim.customers*sim.product,"Venture bonus on "+id)
		_check(sim.choose("pitch") and sim.task_title()==offer.title,"Label follows the active task")
		if id=="dex": sim.assign(0,"idle")
		if id=="cinema": sim.publicity.pending = 0
		_check(sim.finish_task() and sim.customers==2+offer.added and sim.history[0].contains(offer.title),
			"Apply the quoted bonus at completion for "+id)

func _capacity() -> void:
	var pack := Pack.new()
	var patch := {"growth":"Host a workshop","on_demand":10,"batch":7,"cost_pct":50,"bonus_pct":25}
	_check(not pack.preview(_zip({"business":{"terms":{"sketch":{"actions":patch}}}})),"Install custom growth terms")
	var sim := _launch("sketch")
	_check(sim.decide(0) and sim.capacity==sim.customers and sim.can_grow_directly(),"Full but available on demand")
	var offer: Dictionary = sim.offers()[1]
	var initial := sim.cash
	_check(offer.title==patch.growth and offer.added==5 and offer.net==-50 and sim.choose("pitch"),"Price only incremental club seats")
	var booked := sim.to_dict()
	pack.discard()
	_check(sim.restore(JSON.parse_string(JSON.stringify(booked))) and sim.task_title()==patch.growth
		and sim.spendable_cash()==initial-50,"Reserve the agreed additional spend across a ZIP reset")
	for field in ["cost_pct","on_demand","batch","growth","bonus_if","min_fill_pct","bridge_pct"]:
		var broken := booked.duplicate(true)
		broken.task.actions[field] = -1
		_check(not sim.restore(broken) and sim.to_dict()==booked,"Reject bad saved action "+field)
	_check(sim.finish_task() and sim.customers==9 and sim.capacity==9 and sim.cash==initial-50,"Expand during growth, settle once")
	_check(not sim.offers()[1].detail.contains("(active)"),"Only the first template share today gets the bonus")
	_check(sim.restore(sim.to_dict()),"Reload after on-demand expansion")
	sim.capacity = 11
	_check(sim.offers()[1].net==0 and sim.offers()[1].added==2 and sim.choose("pitch")
		and sim.finish_task() and sim.customers==11 and sim.cash==initial-50,"Use paid seats before spending on extras")
	var lab := _launch("model")
	_check(lab.decide(0) and not lab.can_grow_directly() and lab.offers()[1].disabled.contains(lab.scale_title()),"Compute bottleneck explains how to fix it")
	_check(lab.choose("scale") and lab.task_title()=="Reserve GPUs","Book GPU time")
	var old := lab.to_dict()
	old.task.erase("actions")
	var cost := lab.cash-300
	_check(lab.restore(old) and lab.finish_task() and lab.capacity==20 and lab.cash==cost,"Already-booked generic job still settles")
	_check(not pack.preview(_zip({"business":{"terms":{"model":{"actions":{"cost_pct":50,"batch":2}}}}})),"Discount GPU rental")
	lab = _launch("model")
	_check(lab.decide(0) and lab.offers()[2].net==-150 and lab.choose("scale"),"Book discounted GPUs")
	var price := lab.spendable_cash()
	pack.discard()
	_check(lab.restore(lab.to_dict()) and lab.finish_task() and lab.capacity==8 and lab.cash==price,"Honor old batch size and price")

func _demand() -> void:
	for id in Startups.ALL_IDS:
		var sim := Company.new()
		sim.setup("Lee","",id)
		sim.product = 2
		sim.capacity = 100
		sim.cash = 10000
		var target := sim.expansion_target()
		sim.customers = target-1
		sim.milestones = 2 if sim.customers>=25 else 1
		var plans := sim.offers()
		_check(plans[2].disabled.contains(str(target)) and plans[2].disabled.contains(sim.growth_title())
			and not sim.choose("scale") and not plans[1].disabled,"Demand unlock explained for "+id)
		sim.customers = target
		sim.milestones = 2 if sim.customers>=25 else 1
		_check(sim.choose("scale") and sim.finish_task() and sim.capacity>100 and not sim.choose("scale")
			and sim.choose("pitch"),"Fill the new batch before buying another for "+id)
	var voice := _launch("voice")
	_check(voice.decide(0),"First studio")
	voice.customers = 2
	voice.clock.elapsed = 300.
	_check(voice.expansion_target()==3 and not voice.choose("scale"),"No morning discount at noon")
	voice.clock.elapsed = 270.
	_check(voice.expansion_target()==2 and voice.choose("scale"),"Early booking during demand bonus")
	var remaining := voice.spendable_cash()
	_check(voice.restore(voice.to_dict()) and voice.finish_task() and voice.capacity==20 and voice.cash==remaining,
		"Completing a booked expansion after noon still charges the agreed price")
	var pack := Pack.new()
	var patch := {"business":{"terms":{"voice":{"actions":{"min_fill_pct":100,"bonus_pct":0}}}},
		"gameplay":{"agents":{"upgrade_at":1}}}
	_check(not pack.preview(_zip(patch)),"Custom utilization target")
	voice = _launch("voice")
	voice.customers = 1
	_check(voice.decide(0) and voice.assign(0,"hosting") and voice.night_plan().capacity==4,
		"Automatic operations respect the higher opportunity threshold")
	voice.customers = 4
	_check(voice.night_plan().capacity==20,"Automatic expansion once demand is proven")
	pack.discard()

func _bridges() -> void:
	for id in ["sketch","replay"]:
		var sim := _launch(id)
		var limit := 9 if id=="sketch" else 8
		_check(sim.decide(0) and sim.direct_limit()==limit and sim.choose("pitch") and sim.finish_task()
			and sim.capacity==limit and sim.customers==limit,"Limit paid extras per market for "+id)
		_check(sim.restore(sim.to_dict()) and not sim.choose("pitch") and sim.offers()[1].disabled.contains(sim.scale_title())
			and sim.offers()[1].net==0 and sim.choose("scale") and sim.finish_task() and sim.capacity==20,
			"Switch from overflow to a batch for "+id)
		sim.customers = 20
		_check(not sim.choose("pitch") and not sim.choose("scale") and sim.offers()[1].effect=="Ship v2",
			"Full market requires another release for "+id)
		sim.product = 2
		_check(sim.direct_limit()==limit*5,"New market allowance for "+id)
		sim.product = 3
		_check(not sim.can_grow_directly() and sim.direct_limit()==0,"Extra release cannot bypass the previous market's capacity")
		sim.capacity = 500
		_check(sim.direct_limit()==limit*125,"Larger market allowance for "+id)
		sim.product = 4
		_check(sim.direct_limit()==limit*125,"Releases in the same market do not reset overflow")
	var previous := _launch("sketch")
	_check(previous.decide(0) and previous.choose("pitch"),"Book a legacy quote")
	var saved := previous.to_dict()
	saved.task.actions.erase("min_fill_pct")
	saved.task.actions.erase("bridge_pct")
	var original_cash := previous.cash
	_check(previous.restore(saved) and previous.finish_task() and previous.customers==11
		and previous.cash==original_cash-7*saved.task.actions.on_demand and not previous.choose("pitch"),
		"Honor existing uncapped quotes once")

func _packs() -> void:
	var order := Startups.NEW_IDS.duplicate()
	order.reverse()
	var patch := {"ventures":{"sketch":{"demo":{"title":"Field day"},"title":"Class planner"}},
		"profile":{"startup":"sketch"},"business":{"order":order,"terms":{"sketch":{"price":45,"cost":12}}}}
	var pack := Pack.new()
	var error := pack.preview(_zip(patch))
	_check(not error,"Partial patch "+error)
	if error: return
	pack.accept()
	_check(Startups.lineup("sketch")[0]=="earth" and Startups.TITLES.sketch=="Class planner","Reorder and rename")
	var sim := _launch("sketch")
	_check(sim.unit_price==45 and sim.unit_cost==12,"Use custom costs")
	var copy := Pack.parse(pack.editable())
	_check(not copy.error and copy.sections.ventures.sketch.demo.title=="Field day","Export an editable follow-up ZIP")
	for invalid in [
		{"business":{"classic":{"rides":{"scale":" "}}}},
		{"business":{"classic":{"ping":{"growth":"x".repeat(19)}}}},
		{"business":{"classic":{"orbit":{"scale_note":"x".repeat(101)}}}},
		{"business":{"classic":{"clips":{"on_demand":10}}}},
		{"business":{"classic":{"rides":{"min_fill_pct":101}}}},
		{"business":{"terms":{"model":{"actions":{"min_fill_pct":0}}}}},
		{"business":{"terms":{"replay":{"actions":{"bridge_pct":201}}}}},
		{"business":{"terms":{"sketch":{"actions":{"bridge_pct":0.5}}}}},
		{"ventures":{"model":{"demo":{"bg":"wrong"}}}}, {"ventures":{"cinema":{"briefs":[[]]}}},
		{"ventures":{"dex":{"names":{"order":""}}}}, {"business":{"order":["voice"]}},
		{"business":{"terms":{"voice":{"actions":{"bonus_if":"script"}}}}},
		{"business":{"terms":{"dex":{"actions":{"batch":1}}}}},
		{"business":{"terms":{"earth":{"actions":{"on_demand":2.5}}}}},
		{"business":{"terms":{"service":{"price":5,"cost":5}}}}, {"business":{"terms":{"earth":{"offers":[]}}}},
		{"business":{"terms":{"model":{"offers":[{"cash":-1,"points":0,"trials":0,"outcome":"A"},{"cash":-2,"points":1,"trials":0,"outcome":"B"}]}}}}]:
		_check(pack.preview(_zip(invalid))!="" and sim.unit_price==45,"Reject malformed patch atomically")
	_check(not pack.preview(_zip({"startups":{"ping":{"title":"Courts"}},"business":{"classic":{"ping":{"growth":"Invite neighbors"}}}})),"Classic-only patch")
	pack.accept()
	var edited := Pack.parse(pack.editable())
	_check(Config.section("profile").startup=="ping" and not edited.error and edited.sections.profile.startup=="ping","Preserve old default on re-export")
	var local := _launch("ping")
	_check(local.growth_title()=="Invite neighbors" and edited.sections.business.classic.ping.growth=="Invite neighbors",
		"Customize a classic label and export it without changing the business rules")
	Config.reset()

func _run() -> void:
	_deals()
	_legacy()
	_operations()
	_capacity()
	_demand()
	_bridges()
	_packs()
	if not failures:
		print("Passed venture growth bonuses, prepaid and on-demand expansion, first deals, 48 briefs, referrals, pivots, saves and ZIPs.")
	quit(1 if failures else 0)
