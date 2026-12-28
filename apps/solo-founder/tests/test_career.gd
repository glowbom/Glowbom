extends SceneTree
## End-to-end career transactions use in-memory companies and ZIP defaults.
const Company := preload("res://company.gd")
const Career := preload("res://career.gd")
const Config := preload("res://custom_config.gd")
const Design := preload("res://design.gd")
const Sketch := preload("res://tests/test_design.gd")
var failures := 0

func _check(ok: bool, title: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",title)

func _round_trip(sim: Company) -> void:
	var data := sim.to_dict()
	var view := sim.career_info()
	var restored := Company.new()
	_check(restored.restore(JSON.parse_string(JSON.stringify(data))),"Load career state "+str(data.status))
	_check(restored.to_dict()==data and restored.career_info()==view,"Stable deals and actions on reload")
	_check(sim.restore(data),"In-place save restore")

func _company(paid: int, backed: bool) -> Company:
	var sim := Company.new()
	sim.setup("Leo","First Light","ping")
	sim.location = "drama"
	if backed:
		sim.funding.setup(true,true)
		_check(sim.pitch_investors() and sim.rest() and sim.respond(true),"Accept angel check")
	sim.product = 3 if paid>500 else 2
	sim.rating = 95
	sim.published = [Sketch.CARD,Sketch.BUTTON,Sketch.SLOT]
	if sim.product==3:
		sim.published.append(Sketch.SAVE)
	sim.customers = paid
	sim.capacity = 200_000 if paid>500 else 500
	sim.milestones = 4 if paid>=10_000 else (3 if paid>=500 else 2)
	sim.career.check_buyers(sim)
	return sim

func _private_exit() -> void:
	var sim := _company(25,true)
	var quote: Dictionary = sim.career_info().offer
	_check(quote.days==3 and quote.founder+quote.investors==quote.price and quote.investors>3000,"Quoted pro rata exit")
	_check(sim.choose("pitch") and not sim.career_action("sell"),"No exit from an active job")
	_check(sim.finish_task() and sim.career_info().offer==quote,"Growth does not reprice a live quote")
	_round_trip(sim)
	_check(sim.rest() and sim.career_info().offer.days==2,"One night passes")
	var cash := sim.cash
	_check(sim.career_action("sell") and sim.status=="sold","Close an acquisition")
	var receipt := sim.career_info()
	_check(receipt.wealth==quote.founder and receipt.returned==quote.investors and receipt.proven,"Separate founder and investor proceeds")
	_check(sim.cash==cash and not sim.rest() and not sim.career_action("sell"),"No second payout or company activity")
	_round_trip(sim)
	_check(sim.career_action("ask") and not sim.career_action("ask") and sim.career_info().deal.answer,"Founder answers the question once")
	_check(sim.career_action("angel") and not sim.career_action("angel"),"One personal check per meeting")
	_check(sim.career_info().wealth==receipt.wealth-receipt.check and sim.cash==cash,"Investment uses personal cash")
	_round_trip(sim)
	_check(sim.next_venture("Second","orbit",false) and not sim.next_venture("Again","rides",false),"New company only after exit")
	_check(sim.founder=="Leo" and sim.location=="drama" and sim.cash==3700 and sim.product==0 and sim.customers==0,"Fresh startup with the same founder")
	_check(sim.career_info().venture==2 and sim.career_info().portfolio.size()==1 and sim.funding.repeat_founder,"Keep investments and reputation")
	_check(sim.pitch_investors() and sim.funding_info().days==2,"Prior cash return accelerates review")
	for i in receipt.deal.hold:
		_check(sim.rest(),"Hold investment overnight")
	_check(sim.career_info().portfolio.is_empty() and sim.career_info().news.contains("returned"),"Investment resolves in the new company")
	_round_trip(sim)
	for i in 12:
		sim.rest()
	_check(sim.status=="lost" and sim.career_action("advance") and sim.next_venture("Third","ping",true),"A later failure preserves the career")
	_round_trip(sim)

func _preference_and_expiry() -> void:
	var sim := _company(500,false)
	_check(sim.pitch_investors() and sim.rest() and sim.rest() and sim.rest() and sim.respond(true),"Raise on a large customer base")
	_check(sim.pivot("rides"),"Pivot after accepting capital")
	sim.customers = 25
	sim.product = 2
	sim.milestones = 2
	_check(sim.rest() and sim.rest(),"Receive a lower bid after a pivot")
	var offer: Dictionary = sim.career_info().offer
	_check(offer.investors==offer.price and offer.founder==0 and offer.price<sim.funding.raised,"Preference capped at sale price")
	_round_trip(sim)
	_check(sim.career_action("sell") and not sim.career.proven,"Failed return grants no track record")
	sim = _company(25,false)
	_check(sim.rest() and sim.rest() and sim.rest(),"Wait out offer")
	_check(sim.career_info().offer.is_empty() and not sim.career_action("sell"),"Expired bids cannot settle")
	_check(sim.rest() and sim.rest() and sim.career_action("pass_offer") and not sim.career_action("sell"),"Decline the next buyer")
	_check(sim.rest() and sim.rest() and sim.pivot("inbox") and sim.career_info().offer.is_empty(),"Pivot clears bid")
	_round_trip(sim)

func _public_market() -> void:
	var sim := _company(200_000,true)
	_check(sim.status=="won" and not sim.career_action("ipo"),"Stop at unicorn")
	_round_trip(sim)
	_check(sim.career_action("continue") and sim.status=="playing" and not sim.career_action("continue"),"Continue only once")
	_check(not sim.career_action("ipo") and not sim.choose("scale"),"Retention gate and v4 gate")
	for i in 8:
		sim.clock.elapsed = 900.
		_check(sim.rest(),"Build cohort history")
	_check(sim.choose("work") and not sim.career_action("ipo") and sim.finish_task(),"Finish a job before IPO")
	var before := sim.career_info()
	var cash := sim.cash
	_check(sim.career_action("ipo") and not sim.career_action("ipo") and sim.cash==cash+before.ipo_cash,"Company gets primary issuance once")
	_check(sim.career.is_public and sim.funding_info().founder==before.ipo_after and not sim.pitch_investors() and not sim.respond(true),"Listing dilutes and closes funding")
	_check(not sim.career_action("sell") and sim.career_info().wealth==0,"No insider sales during lockup")
	_round_trip(sim)
	sim.drafts = [Sketch.CARD,Sketch.SECOND,Sketch.SLOT,Sketch.BUTTON]
	_check(sim.launch(Design.evaluate(sim.drafts,4,sim.track).score) and sim.finish_task(),"Draw and ship the expansion release")
	_check(sim.choose("scale"),"Expand beyond unicorn")
	_round_trip(sim)
	_check(sim.finish_task() and sim.capacity==1_000_000 and sim.choose("pitch"),"New capacity and market")
	_round_trip(sim)
	_check(sim.finish_task() and sim.customers==1_000_000 and sim.valuation>5_000_000_000,"Public stock responds to traction")
	for i in 3:
		_check(not sim.career_action("sell") and sim.rest(),"Hold shares")
		_round_trip(sim)
	var block: Dictionary = sim.career_info().offer
	_check(block.price<sim.valuation and block.price==block.investors+block.founder,"Only the original block trades")
	_check(sim.career_action("sell") and sim.career_info().wealth==block.founder and sim.status=="sold","Public exit")
	_round_trip(sim)

func _fund() -> void:
	var rules := Config.defaults("career").duplicate(true)
	for founder in rules.founders:
		founder.chance = 100
		founder.hold = 2
	Config.install({"career":rules},{})
	var sim := _company(500,false)
	_check(not sim.career_action("fund") and sim.career_action("sell"),"Earn a bootstrapped track record")
	var first := sim.career_info()
	_check(sim.career_action("fund") and not sim.career_action("fund"),"Raise a single fund")
	var opening: int = first.wealth-first.commitment
	_check(sim.career_info().wealth==opening and sim.career_info().fund==first.target,"Commitment is the only personal outflow")
	for i in 4:
		_check(sim.career_action("fund_deal") and not sim.career_action("angel") and sim.career_action("advance"),"One deal per day across both accounts")
		_round_trip(sim)
	_check(sim.career_action("advance") and not sim.career_action("fund_deal"),"No overdraft or recycling")
	var final := sim.career_info()
	var payout := roundi(.017*final.fund_returned + .20*.983*(final.fund_returned-first.target))
	_check(final.wealth==opening+payout and final.wins==4 and final.portfolio.is_empty(),"Carry only on fund profit")
	Config.reset()
	_round_trip(sim)

func _validation() -> void:
	var valid := Config.defaults("career")
	_check(Career.validate(valid).is_empty(),"Default rules")
	var bad := valid.duplicate(true)
	bad.founders[0].hold = 0
	_check(not Career.validate(bad).is_empty(),"Disallow same-day payouts")
	bad = valid.duplicate(true)
	bad.buyers[0].premium = 41
	_check(not Career.validate(bad).is_empty(),"Bound premiums")
	var sim := _company(500,false)
	_check(sim.rest(),"Advance before migrating")
	var legacy := sim.to_dict()
	legacy.erase("career")
	legacy.erase("location")
	_check(sim.restore(legacy) and sim.location=="" and not sim.career.exits and sim.career_info().day==sim.week,"Load v8 saves without a career")
	_check(sim.rest() and sim.career_action("sell"),"Resume in a new career")
	var data := sim.to_dict()
	for field in ["day","fund","ticket","wealth","portfolio","sold","receipt","deal","listing","exits"]:
		var invalid := data.duplicate(true)
		invalid.career[field] = -1
		_check(not sim.restore(invalid) and sim.to_dict()==data,"Reject invalid "+field)
	var invalid := data.duplicate(true)
	invalid.location = "somewhere"
	_check(not sim.restore(invalid) and sim.to_dict()==data,"Reject unknown location")

func _initialize() -> void:
	_private_exit()
	_preference_and_expiry()
	_public_market()
	_fund()
	_validation()
	if not failures:
		print("Passed buyouts, investor payouts, IPO, expansion, angel and fund deals, next ventures and saves.")
	quit(1 if failures else 0)
