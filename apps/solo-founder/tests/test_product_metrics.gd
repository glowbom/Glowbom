extends SceneTree
## Real company settlement, saved cohorts and configurable pricing.
const Company := preload("res://company.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const MANIFEST := '{"format":"solo-founder","version":1,"name":"Retention lab"}'
var failures := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _live(customers := 10, slots := 120) -> Company:
	var sim := Company.new()
	sim.setup("Sam","Postbox","inbox")
	sim.product = 2
	sim.customers = customers
	sim.capacity = slots
	sim.milestones = 2 if customers>=25 else 1
	sim.cash = 50000
	sim.rating = 80
	sim.published = [[0,0,2,2]]
	return sim

func _reload(sim: Company) -> void:
	var snapshot := sim.to_dict()
	var other := Company.new()
	_check(other.restore(JSON.parse_string(JSON.stringify(snapshot))),"Load JSON on day %d"%sim.week)
	_check(other.to_dict()==snapshot and other.night_plan()==sim.night_plan(),"Saved quotes and cohorts round trip")

func _night(sim: Company) -> void:
	var saved := sim.to_dict()
	var plan := sim.night_plan()
	_check(sim.night_plan()==plan and sim.to_dict()==saved,"Repeated forecasts leave the ledger untouched")
	_check(sim.rest(),"Settle")
	_check(sim.cash==saved.cash+plan.net and sim.customers==saved.customers+plan.added,"Cash and customers settle once")
	_check(sim.recurring==plan.billing.total and sim.metrics().revenue==sim.recurring,"Revenue matches the quote")
	_reload(sim)
	if sim.dilemma():
		sim.decide(0)

func _funnel() -> void:
	var sim := _live()
	_check(sim.metrics().activation==-1 and sim.metrics().nrr==-1,"Pending before first close")
	_night(sim)
	var initial: Dictionary = sim.audience.funnel("inbox")[0]
	_check(initial.trials==38 and initial.activated==23 and sim.metrics().activation==61,"Count first use before rounding the percentage")
	_check(initial.paid==-1 and initial.returned==-1,"Hide pending outcomes")
	_check(sim.prioritize("sales") and not sim.prioritize("unknown"),"Set a valid priority")
	for day in 2:
		_night(sim)
		_check(sim.metrics().conversion==-1,"Wait for the whole trial")
	_night(sim)
	var group: Dictionary = sim.audience.funnel("inbox")[3]
	_check(group.paid==2 and sim.customers==12 and sim.metrics().conversion==5,"Buyers divided by all trials under original terms")
	_check(sim.metrics().users==sim.customers-2+29+31+35+39,"Count each converted user once")
	for day in 3:
		_night(sim)
		_check(sim.metrics().retention==-1 and sim.metrics().nrr==-1,"Wait seven full days")
	_night(sim)
	_check(sim.metrics().retention==45,"Return rate for original cohort")
	var last: Dictionary = sim.product_metrics.state("inbox").last
	_check(last.opening==100 and last.new>0 and last.retained<100,"New purchases excluded from declining retention")
	_check(last.retained==sim.metrics().nrr and last.retained+last.new==sim.recurring,"Same-account NRR and total revenue")
	var record := sim.to_dict()
	_check(sim.pivot("ping"),"Pause inbox")
	_check(sim.metrics().activation==-1 and sim.metrics().nrr==-1 and sim.recurring==0,"Separate product results")
	_night(sim)
	_check(sim.pivot("inbox") and sim.product_metrics.projects==record.product_metrics and sim.audience.cohorts==record.audience,"Resume with same priority and results")
	_reload(sim)
	for key in ["priority","age","last","day","paid"]:
		var before := sim.to_dict()
		var bad := before.duplicate(true)
		match key:
			"last": bad.product_metrics.inbox.last.retained += 1
			"day": bad.audience.inbox[0][7] = sim.week
			"paid": bad.audience.inbox[0][5] = 1
			_: bad.product_metrics.inbox[key] = 90
		_check(not sim.restore(bad) and sim.to_dict()==before,"Reject forged "+key+" without partially loading")
	var legacy := record.duplicate(true)
	legacy.erase("prior_peak")
	legacy.erase("product_metrics")
	for row in legacy.audience.inbox:
		row.resize(3)
	_check(sim.restore(legacy) and sim.metrics().activation==-1 and sim.metrics().retention==45,"Older trial history stays usable")
	for day in 4:
		_night(sim)
	_check(sim.metrics().conversion>=0,"Extended and original cohorts coexist")

func _choices() -> void:
	var sim := _live()
	var base: Dictionary = sim.night_plan().rates
	_check(sim.work_action("hire_0") and sim.skill_impact(0).contains("activation"),"Hire an engineer")
	var engineer: Dictionary = sim.night_plan().rates
	_check(engineer.activation>base.activation and engineer.retention>base.retention,"Engineering helps activation and D7")
	_check(sim.work_action("fire_0") and sim.night_plan().rates==base,"Removing skills removes their contribution")
	sim.prioritize("onboarding")
	var guide: Dictionary = sim.night_plan().rates
	sim.prioritize("sales")
	var sales: Dictionary = sim.night_plan().rates
	_check(guide.activation>sales.activation and sales.paid>guide.paid and sales.retention<guide.retention,"Paywall tradeoff")
	_check(sim.work_action("hire_3") and sim.prioritize("success"),"Hire a consultant and choose customer care")
	for day in 8:
		_night(sim)
	_check(sim.metrics().nrr>100,"Expansion can exceed 100% even without counting new accounts")
	sim = _live(25,25)
	for day in 8:
		_night(sim)
	var last: Dictionary = sim.product_metrics.state("inbox").last
	_check(sim.metrics().conversion==0 and sim.audience.funnel("inbox")[3].lost>0,"No conversions without capacity")
	_check(last.cancelled==1 and last.loss==10 and sim.customers==24 and sim.milestones==2,"Cancellations can take accounts below a cleared milestone")
	_check(sim.pivot("ping"),"Park a product below a cleared milestone")
	_reload(sim)

func _pack(rules: Dictionary) -> PackedByteArray:
	return Archive.encode({"manifest.json":MANIFEST,"gameplay.json":JSON.stringify({"metrics":rules})})

func _custom() -> void:
	for bad in [{"churn_base":26},{"activation_base":-1},{"priority_bonus":2.4},{"paid_base":"3"}]:
		_check(not Pack.parse(_pack(bad)).error.is_empty(),"Reject invalid pack")
	var manager := Pack.new()
	_check(manager.preview(_pack({"activation_base":100,"paid_base":100,"churn_base":0}))=="","Preview full activation")
	var sim := _live()
	_night(sim)
	manager.discard()
	for day in 3:
		_night(sim)
	_check(sim.metrics().activation<100 and sim.metrics().conversion==100,"Changing packs affects only new groups")
	_check(sim.audience.funnel("inbox")[3].paid==38,"Overlapping trials preserve locked intent")
	_reload(sim)

func _initialize() -> void:
	_funnel()
	_choices()
	_custom()
	if not failures:
		print("Passed hiring effects, trial cohorts, capacity, NRR, cancellations, pivots, packs and saves.")
	quit(1 if failures else 0)
