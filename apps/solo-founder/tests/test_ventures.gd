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
		{"ventures":{"model":{"demo":{"bg":"wrong"}}}}, {"ventures":{"cinema":{"briefs":[[]]}}},
		{"ventures":{"dex":{"names":{"order":""}}}}, {"business":{"order":["voice"]}},
		{"business":{"terms":{"service":{"price":5,"cost":5}}}}, {"business":{"terms":{"earth":{"offers":[]}}}},
		{"business":{"terms":{"model":{"offers":[{"cash":-1,"points":0,"trials":0,"outcome":"A"},{"cash":-2,"points":1,"trials":0,"outcome":"B"}]}}}}]:
		_check(pack.preview(_zip(invalid))!="" and sim.unit_price==45,"Reject malformed patch atomically")
	_check(not pack.preview(_zip({"startups":{"ping":{"title":"Courts"}}})),"Classic-only patch")
	pack.accept()
	var edited := Pack.parse(pack.editable())
	_check(Config.section("profile").startup=="ping" and not edited.error and edited.sections.profile.startup=="ping","Preserve old default on re-export")
	Config.reset()

func _run() -> void:
	_deals()
	_legacy()
	_packs()
	if not failures:
		print("Passed first deals, operating expenses, all 48 briefs, referrals, pivots, old saves and ZIP customization.")
	quit(1 if failures else 0)
