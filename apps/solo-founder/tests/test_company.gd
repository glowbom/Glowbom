extends SceneTree

const Company := preload("res://company.gd")
const Team := preload("res://team.gd")
const Saves := preload("res://saves.gd")
const Design := preload("res://design.gd")
const Startups := preload("res://startups.gd")
const CARD := [30,32, 290,32, 290,140, 30,140, 30,32]
const BUTTON := [160,350, 210,400, 160,450, 110,400, 160,350]
const SLOT := [25,300, 295,300]
const STAR := [190,190, 220,240, 270,170]
const DESIGNS := [[CARD, BUTTON], [CARD, BUTTON, SLOT], [CARD, BUTTON, SLOT, STAR]]
const LESSONS := [[CARD, BUTTON], [CARD, BUTTON, STAR], [CARD, BUTTON, STAR, SLOT]]
var failures := 0


func _initialize() -> void:
	_test_start()
	_test_schedule()
	_test_task_reservations()
	_test_bakery()
	_test_language()
	_test_growth_choices()
	_test_pilots()
	_test_pivots()
	_test_all_projects()
	_test_v5_migration()
	_test_agents()
	_test_meetings()
	_test_roster()
	_test_legacy_roster()
	_test_bankruptcy()
	_test_campaign([1, 0, 1, 0], true)
	_test_campaign([0, 1, 0, 1], false, false, "rides", true)
	for id in Startups.ALL_IDS:
		_test_campaign([0, 1, 0, 1], false, false, id)
		_test_campaign([1, 0, 1, 0], true, true, id)
	_test_restore()
	_test_legacy_capacity()
	_test_saves()
	if failures == 0:
		print("Passed timed tasks, overnight settlements, sixteen markets, pivots, pilots, meetings, bankruptcy and saves.")
	quit(1 if failures else 0)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)


func _offer(sim: Company, id: String) -> Dictionary:
	for card in sim.offers():
		if card.id == id:
			return card
	return {}


func _perform(sim: Company, id: String) -> bool:
	var plan := _offer(sim, id)
	var before := sim.to_dict()
	if not sim.choose(id):
		_expect(false, "Start %s on day %d at %s" % [id, sim.week, sim.clock.hour])
		return false
	_expect(sim.task.get("id") == id and sim.cash == before.cash and sim.customers == before.customers, "Defer " + id)
	_expect(sim.offers().is_empty(), "No second offer until the current task finishes")
	_expect(sim.finish_task() and sim.task.is_empty(), "Finish " + id)
	var minutes := 180 if id == "work" else 120
	_expect(sim.week == before.week and sim.clock.elapsed == before.clock.elapsed + minutes, "Task duration for " + id)
	_expect(sim.cash == maxi(0, before.cash + plan.net) and sim.customers == before.customers + plan.added, "Task price and demand for " + id)
	_expect(sim.meeting == before.meeting and sim.funding.day == before.week, "Daily effects wait for sleep")
	return true


func _sleep(sim: Company) -> bool:
	var plan := sim.night_plan()
	var before := sim.to_dict()
	if not sim.rest():
		_expect(false, "End day %d" % sim.week)
		return false
	_expect(sim.week == before.week + 1 and sim.clock.elapsed == 0 and sim.funding.day == sim.week, "Start next day")
	_expect(sim.cash == maxi(0, before.cash + plan.net), "Overnight cash matches preview")
	_expect(sim.customers == before.customers + plan.added and sim.capacity == plan.capacity, "Overnight customer and server preview")
	return true


func _ship(sim: Company) -> bool:
	var designs := LESSONS if sim.track == "language" else DESIGNS
	sim.drafts = designs[sim.product].duplicate(true)
	var score: int = Design.evaluate(sim.drafts, sim.product + 1, sim.track).score
	var plan := sim.launch_plan(score)
	var before := sim.to_dict()
	if not sim.launch(score):
		_expect(false, "Publish v%d: %s" % [sim.product + 1, plan.disabled])
		return false
	_expect(sim.task.get("id") == "build" and sim.product == before.product and sim.points == before.points, "Reserve release")
	_expect(sim.drafts == before.drafts and sim.cash == before.cash and sim.customers == before.customers, "Defer launch settlement")
	_expect(sim.finish_task() and sim.task.is_empty() and sim.product == before.product + 1, "Complete release")
	_expect(sim.week == before.week and sim.clock.elapsed == before.clock.elapsed + 180, "Three-hour release")
	_expect(sim.published == before.drafts and sim.drafts.is_empty() and sim.rating == score, "Store last drawing")
	_expect(sim.customers == before.customers + plan.added and sim.cash == maxi(0, before.cash + plan.net), "Release preview")
	return true


func _test_start() -> void:
	var sim := Company.new()
	sim.setup("  Ayo ", " Early Bird  ")
	_expect(sim.founder == "Ayo" and sim.name == "Early Bird", "Trim names")
	_expect(sim.cash == 2_000 and sim.week == 1 and sim.daily_net == -250, "Eight days of runway")
	_expect(sim.valuation == 0 and sim.product == 0 and sim.capacity == 4, "No product before drawing")
	var before := sim.to_dict()
	var cards := sim.offers()
	_expect(cards.size() == 4, "Four actions")
	for i in cards.size():
		_expect(cards[i].id == ["build", "pitch", "scale", "work"][i], "Action order matches hotkeys")
	for id in ["build", "pitch", "scale", "unknown"]:
		_expect(not sim.choose(id) and sim.to_dict() == before, "No bypass via " + id)
	_expect(not sim.launch(100), "Empty submission")
	sim.drafts = [CARD]
	_expect(not sim.launch(100), "Forged score")
	sim.drafts = [CARD, BUTTON]
	_expect(not sim.launch(49) and not sim.launch(101), "Enforce score bounds")
	var saved := sim.to_dict()
	sim.drafts.clear()
	_expect(sim.restore(saved) and sim.drafts.size() == 2, "Resume a draft")
	_expect(_perform(sim, "work") and sim.cash == 2750 and sim.drafts == saved.drafts, "Freelance with draft")
	_expect(_sleep(sim) and sim.cash == 2500, "Bills only at bedtime")


func _test_schedule() -> void:
	var sim := Company.new()
	_expect(not sim.finish_task() and sim.task.is_empty(), "No payout when idle")
	_expect(sim.pitch_investors() and sim.choose("work"), "Begin freelance work during investor review")
	var pending := sim.to_dict()
	_expect(not sim.choose("work") and not sim.rest() and not sim.pivot("rides"), "Only one task at a time")
	_expect(sim.to_dict() == pending, "Blocked task changes are atomic")
	sim.clock.elapsed = 90.5
	pending = sim.to_dict()
	_expect(sim.restore(JSON.parse_string(JSON.stringify(pending))) and sim.to_dict() == pending, "Resume partway through work")
	_expect(sim.finish_task() and sim.clock.elapsed == 180 and sim.cash == 2750, "Resume to the original finish time")
	_expect(not sim.finish_task() and sim.cash == 2750, "No duplicate payment")
	sim.drafts = DESIGNS[0].duplicate(true)
	_expect(sim.launch(100) and not sim.launch(100) and not sim.rest(), "Cannot overlap a release or sleep through it")
	pending = sim.to_dict()
	_expect(sim.restore(JSON.parse_string(JSON.stringify(pending))) and sim.finish_task(), "Resume a release")
	_expect(sim.clock.elapsed == 360 and sim.cash == 2650 and sim.customers == 4, "Release bills only the design fee")
	_expect(not sim.rest() and sim.decide(0), "Answer the story before sleep")
	_expect(_perform(sim, "scale") and _perform(sim, "pitch"), "Multiple tasks in one day")
	_expect(sim.cash == 2950 and sim.customers == 8 and sim.clock.elapsed == 600, "Only immediate effects before bed")
	_expect(sim.metrics().samples == 0 and sim.funding.day == 1, "No cohort or review progress between tasks")
	sim.clock.elapsed = 720.1
	_expect(not sim.choose("work") and not _offer(sim, "work").disabled.is_empty(), "A three-hour task cannot cross bedtime")
	sim.clock.elapsed = 780.1
	_expect(not sim.choose("pitch"), "Block a two-hour task even a fraction of a minute too late")
	sim.clock.elapsed = 780
	_expect(_perform(sim, "pitch") and sim.clock.elapsed == 900 and sim.customers == 16, "Finish at exactly 22:00")
	_expect(not sim.choose("pitch") and not sim.choose("work"), "Stop at bedtime")
	_expect(_sleep(sim) and sim.cash == 2860 and sim.metrics().samples == 1, "Apply one day of subscriptions, bills and users")
	_expect(sim.funding.day == 2 and sim.funding.state == "pending", "Investor clock advances once")
	sim.clock.elapsed = 721
	sim.drafts = DESIGNS[1]
	var score: int = Design.evaluate(sim.drafts, 2).score
	_expect(not sim.launch(score) and not sim.launch_plan(score).disabled.is_empty(), "Block late launch")
	var old := sim.to_dict()
	old.version = 7
	for id in Startups.NEW_IDS:
		old.ideas.erase(id)
	old.erase("task")
	old.erase("pitched_today")
	_expect(sim.restore(old) and sim.task.is_empty() and sim.clock.elapsed == 721, "V7 resumes without an active task")
	sim.clock.elapsed = 719.75
	_expect(sim.choose("work") and is_equal_approx(sim.task_end(), 899.75), "Use the exact start for scheduling")
	sim.clock.elapsed = 899.5
	pending = sim.to_dict()
	_expect(sim.restore(JSON.parse_string(JSON.stringify(pending))) and sim.finish_task(), "Resume near a fractional deadline")
	_expect(is_equal_approx(sim.clock.elapsed, 899.75), "Preserve sub-minute precision across saves")


func _test_task_reservations() -> void:
	var sim := Company.new()
	sim.drafts = DESIGNS[0].duplicate(true)
	_expect(sim.launch(100) and sim.task_end() == 180 and sim.spendable_cash() == 1900, "Reserve the release fee")
	_expect(not sim.set_idea("bakery", "Change the pilot"), "Freeze pilot requirements")
	var saved := sim.to_dict()
	for invalid in [{"id":"build", "start":0, "points":1}, {"id":"work", "start":1},
			{"id":"pitch", "start":0}, {"id":"scale", "start":0, "hosts":1},
			{"id":"work", "start":0, "net":9999}, {"id":"other", "start":0}]:
		var bad := saved.duplicate(true)
		bad.task = invalid
		_expect(not sim.restore(bad) and sim.to_dict() == saved, "Reject fabricated task " + str(invalid))
	var late := saved.duplicate(true)
	late.clock.elapsed = 180
	_expect(not sim.restore(late), "Task cannot stay pending beyond the finish time")
	late.clock.elapsed = 721
	late.task.start = 721
	_expect(not sim.restore(late), "Reject saved work crossing bedtime")
	_expect(sim.hire(1) and sim.points == 2 and sim.restore(sim.to_dict()), "Hire during a reserved release")
	_expect(sim.finish_task() and sim.points == 2 and sim.cash == 700, "New meeting points go toward the next release")
	sim.decide(0)
	sim.assign(0, "hosting")
	sim.assign(1, "hosting")
	_expect(sim.choose("scale") and sim.spendable_cash() == 1030, "Reserve discounted server price")
	var fake := sim.to_dict()
	fake.task.hosts = 3
	_expect(not sim.restore(fake), "Cannot reserve more hosting staff than the company hired")
	_expect(sim.assign(0, "idle") and sim.restore(sim.to_dict()) and sim.finish_task(), "Reassign during server installation")
	_expect(sim.cash == 1030 and sim.capacity == 20, "Honor the original hosting discount")
	sim.setup("Jo", "Lab")
	sim.cash = 1300
	sim.drafts = DESIGNS[0].duplicate(true)
	_expect(sim.launch(100) and not sim.hire(1), "Hiring cannot spend funds already committed to a launch")


func _test_bakery() -> void:
	var sim := Company.new()
	_expect(sim.track == "bakery" and sim.unit() == "shops" and sim.unit(1) == "shop", "Default pickup company")
	_ship(sim)
	_expect(sim.customers == 4 and sim.cash == 1900, "Four subscriptions before billing")
	_expect(sim.valuation == 20_000 and sim.dilemma().options.size() == 2, "Bakery dilemma")
	var pilot := sim.to_dict()
	_expect(not sim.choose("work") and not sim.decide(-1) and not sim.decide(2), "Story pauses the clock")
	_expect(sim.to_dict() == pilot, "Invalid choices preserve the pilot")
	_expect(sim.decide(0) and sim.cash == 2500 and sim.week == 1, "Bakery consulting payment")
	_expect(_sleep(sim) and sim.cash == 2290, "Bill four launch subscriptions")
	_expect(sim.dilemma().is_empty() and not sim.decide(0), "One reward only")
	_expect(sim.restore(pilot) and sim.decide(1), "Restore pending bakery story")
	_expect(sim.capacity == 20 and sim.product == 1, "Free hosting, no free upgrade")
	sim.drafts = sim.published.duplicate(true)
	_expect(not sim.launch(100) and sim.launch_plan(100).disabled.contains("Change"), "Reject same drawing")
	_expect(_perform(sim, "pitch") and sim.customers == 8, "Normal referrals")
	_sleep(sim)
	_perform(sim, "work")
	_sleep(sim)
	_sleep(sim)
	_expect(sim.week == 4 and _perform(sim, "pitch") and sim.customers == 20, "Market day bonus")
	_expect(not sim.choose("scale") and not sim.choose("pitch"), "V1 gate")
	_expect(sim.assign(0, "sales") and _perform(sim, "work") and _sleep(sim) and sim.customers == 20, "Agents obey the gate")


func _test_language() -> void:
	var sim := Company.new()
	sim.setup("Emi", " ", "language")
	_expect(sim.name == "Lingo" and sim.unit(1) == "school" and sim.unit() == "schools", "Spanish startup defaults")
	_expect(_offer(sim, "build").detail.contains(Design.brief(1, "language").title), "First language brief")
	_expect(_offer(sim, "pitch").title == "Pilot in class" and sim.job_effect("sales").contains("schools"), "School sales")
	_ship(sim)
	_expect(sim.dilemma().title.contains("dice") and sim.decide(1), "Spanish first class")
	sim.drafts = DESIGNS[1]
	_expect(not sim.launch(Design.evaluate(sim.drafts, 2).score), "Bakery score cannot bypass the Spanish brief")
	_ship(sim)
	sim.customers = 25
	sim.capacity = 200
	sim.week = 5
	sim.funding.setup(false, false, sim.week)
	var before := sim.to_dict()
	_expect(sim.decide(0) and sim.partner and _offer(sim, "pitch").effect == "+75 schools", "School exchange leads")
	_expect(sim.restore(before) and sim.decide(1) and sim.cash == before.cash + 4500, "Paid language lesson")
	_expect(not sim.partner and _offer(sim, "pitch").effect == "+50 schools", "Regular school leads")
	sim.setup("Emi", "")
	_expect(sim.track == "bakery" and sim.name == "PickUp", "Reset to the bakery campaign")


func _test_growth_choices() -> void:
	for id in ["ping", "rides"]:
		var sim := Company.new()
		sim.setup("Jay", "", id)
		sim.week = 7
		sim.funding.setup(false, false, sim.week)
		sim.cash = 10_000
		sim.product = 2
		sim.milestones = 1
		sim.customers = 25
		sim.capacity = 100
		var pending := sim.to_dict()
		var options: Array = sim.dilemma().options
		_expect(options[0].effect == "+50% demand" and options[1].effect.contains("20%"), "Show growth trade-off")
		_expect(sim.decide(0) and sim.partner, "Choose a promotion partner")
		_expect(_offer(sim, "pitch").effect == "+75 " + sim.unit(), "Partnership boosts pitch leads")
		_expect(_offer(sim, "work").net == 900 and _offer(sim, "scale").net == -2700, "Promotion excludes other perks")
		_expect(sim.restore(pending) and sim.decide(1), "Choose returning groups or drivers")
		_expect(sim.pivot("bakery") and sim.restore(sim.to_dict()) and sim.pivot(id), "Resume after strategic choice")
		_expect(_offer(sim, "pitch").effect == "+50 " + sim.unit(), "No extra referrals during pitches")
		if id == "ping":
			_expect(_offer(sim, "scale").net == -2700, "Meetups stay out of the server price")
			sim.drafts = DESIGNS[2]
			var score: int = Design.evaluate(sim.drafts, 3, id).score
			_expect(sim.launch_plan(score).added == ceili(25 * score / 100.), "Release demand excludes referrals")
			var choice := sim.to_dict()
			_expect(_perform(sim, "pitch") and _perform(sim, "work") and sim.customers == 75, "Pitch then freelance")
			_expect(sim.restore(sim.to_dict()) and _sleep(sim) and sim.customers == 75, "A pitch suppresses referrals all day after reload")
			_expect(_sleep(sim) and sim.customers == 90, "Resume referrals next day")
			_expect(sim.restore(choice) and _perform(sim, "work") and sim.cash == 10_900, "Collect freelance fee only")
			_expect(_sleep(sim) and sim.customers == 30 and sim.cash == 10_950, "Referrals settle once")
			sim.customers = 98
			_expect(_sleep(sim) and sim.customers == 100, "Meetups respect server capacity")
		else:
			_expect(_offer(sim, "scale").net == -2160, "Driver co-op saves 20% on manual expansions")
			sim.hire(1)
			sim.assign(0, "hosting")
			sim.assign(1, "hosting")
			_expect(_offer(sim, "scale").net == -1890 and sim.job_effect("hosting").contains("30% off"), "Stack team savings")
			sim.customers = 80
			var balance := sim.cash
			_expect(_perform(sim, "work") and sim.capacity == 100, "Manual work cannot trigger automatic hosting")
			_expect(_sleep(sim) and sim.capacity == 500, "Driver discount applies to automatic hosting")
			_expect(sim.cash == balance + 550 + 1230 - 1890, "Automatic upgrade settles discounted price")


func _test_pilots() -> void:
	var sim := Company.new()
	_expect(sim.ideas == Startups.pitches() and not sim.set_idea("other", "text"), "Blank ideas for every startup")
	sim.set_idea("language", "á".repeat(130))
	_expect(sim.ideas.language.length() == 120, "Bound idea length")
	sim.set_idea("language", "  Make large word cards for beginners. ")
	_expect(sim.ideas.language == "Make large word cards for beginners.", "Edit the other project independently")
	sim.drafts = DESIGNS[0].duplicate(true)
	_expect(sim.launch_plan(100).pilot == 0 and sim.launch_plan(100).net == -100, "No pilot without an active idea")
	# A 167-pixel card works for 19 new visitors. Four more pixels reach 20.
	sim.drafts[0][2] = 197
	sim.drafts[0][4] = 197
	var report := Design.evaluate(sim.drafts, 1)
	_expect(report.group[0] == 19 and report.score >= 50, "Shippable layout below the selected audience goal")
	var baseline := sim.launch_plan(report.score)
	sim.set_idea("bakery", "Help a new visitor choose a pastry.")
	_expect(sim.launch_plan(report.score) == baseline, "Missed goal preserves the score and cash preview")
	sim.set_idea("bakery", "Allow one hand ordering.")
	_expect(sim.launch_plan(report.score).pilot == 150, "Same layout qualifies for another audience")
	sim.set_idea("bakery", "Help a new visitor choose a pastry.")
	sim.drafts[0][2] = 201
	sim.drafts[0][4] = 201
	report = Design.evaluate(sim.drafts, 1)
	var plan := sim.launch_plan(report.score)
	_expect(report.group[0] == 20 and plan.pilot == 150 and plan.net == 50, "Pilot at 20 out of 25")
	_expect(sim.launch_plan(100).pilot == 0 and not sim.launch(100), "Disabled plans cannot pay pilots")
	_expect(sim.launch(report.score) and sim.cash == 2000, "No pilot advance")
	_expect(sim.finish_task() and sim.cash == 2050 and sim.rating == report.score, "Pilot pays once on release")
	_expect(sim.history[0].contains("Pilot +$150") and not sim.launch(report.score), "Log pilot payout once")


func _test_pivots() -> void:
	var sim := Company.new()
	var empty := sim.to_dict()
	_expect(not sim.pivot("other") and not sim.pivot("bakery") and sim.to_dict() == empty, "Reject invalid pivots")
	_expect(sim.pivot("language") and sim.track == "language" and sim.parked.is_empty(), "Unstarted project has no snapshot")
	sim.drafts = [CARD]
	_expect(sim.pivot("bakery") and sim.parked.language.drafts == [CARD] and sim.drafts.is_empty(), "Park an unpublished draft")
	_expect(sim.restore(sim.to_dict()) and sim.pivot("language") and sim.drafts == [CARD], "Return to a saved draft")
	sim.setup("Jo", "Twin")
	sim.cash = 100_000
	sim.set_idea("language", "Make large word cards for beginners.")
	sim.hire(6)
	sim.assign(0, "contract")
	sim.assign(6, "sales")
	_ship(sim)
	var blocked := sim.to_dict()
	_expect(not sim.pivot("language") and sim.to_dict() == blocked, "Resolve milestones before a pivot")
	sim.decide(1)
	_ship(sim)
	_perform(sim, "scale")
	_sleep(sim)
	sim.drafts = DESIGNS[2]
	var bakery := sim.to_dict()
	_expect(sim.pivot("language") and sim.parked.bakery.customers == bakery.customers and sim.customers == 0, "Suspend bakery subscribers")
	_expect(sim.daily_net == -250 and sim.valuation == 0 and sim.points == bakery.points, "Pause revenue and retain points")
	_expect(sim.cash == bakery.cash and sim.week == bakery.week and sim.jobs == bakery.jobs, "Shared funds, clock and team")
	_expect(sim.capacity == 100 and sim.meeting.track == "bakery", "Keep prior meeting and shared servers")
	_ship(sim)
	_expect(sim.history[0].contains("Pilot +$150") and sim.meeting.track == "bakery", "Pilot before next meeting")
	sim.decide(0)
	_expect(_sleep(sim) and sim.meeting.track == "language", "Meet on the new project after sleep")
	_ship(sim)
	_expect(_perform(sim, "pitch") and sim.decide(0) and sim.partner, "School exchange is project-specific")
	_expect(_perform(sim, "scale") and sim.capacity == 500, "Expand shared capacity on the new project")
	sim.drafts = LESSONS[2]
	var language := sim.to_dict()
	_expect(sim.restore(JSON.parse_string(JSON.stringify(language))) and sim.to_dict() == language, "Reload both projects")
	_expect(sim.pivot("bakery") and sim.track == "bakery" and sim.capacity == 500, "Return without downsizing")
	_expect(sim.name == "Twin" and sim.meeting.track == "language" and sim.meeting == language.meeting, "Replay original meeting")
	_expect(sim.dilemma().is_empty() and sim.milestones == 1 and not sim.partner, "No repeated story or inherited partner")
	_expect(sim.valuation == bakery.customers * 5000 and sim.daily_net == bakery.customers * 10 - 250, "Resume billing")
	_expect(sim.drafts == bakery.drafts and sim.published == bakery.published and sim.rating == bakery.rating, "Restore both layouts")
	var back := sim.to_dict()
	for key in ["drafts", "published", "rating", "product", "milestones", "partner", "customers"]:
		_expect(back.parked.language[key] == language[key], "Parked " + key)
		var bad := back.duplicate(true)
		bad.parked.language.erase(key)
		_expect(not sim.restore(bad) and sim.to_dict() == back, "Reject missing parked " + key)
	var invalid := {"customers": 501, "drafts": [[8, 0, 351, 20]], "milestones": 0, "rating": 10, "partner": 1}
	for key in invalid:
		var bad := back.duplicate(true)
		bad.parked.language[key] = invalid[key]
		_expect(not sim.restore(bad), "Reject malformed parked " + key)
	_expect(sim.restore(back) and sim.pivot("language") and sim.partner and sim.dilemma().is_empty(), "Resume exchange once")
	_expect(sim.customers == language.customers and sim.cash == language.cash and sim.week == language.week, "No passive growth")
	_expect(sim.ideas == language.ideas and sim.set_idea("language", "") and sim.ideas.language.is_empty(), "Clear an idea")


func _test_all_projects() -> void:
	var sim := Company.new()
	sim.setup("Jo", "Lab", Startups.IDS[0])
	sim.cash = 20_000
	sim.hire(6)
	sim.assign(0, "contract")
	sim.assign(6, "contract")
	var names := ["group", "rider", "shop", "crew", "warehouse", "streamer", "shop", "school",
		"developer","studio","creator","club","shop","team","warehouse","site"]
	var tracks := Startups.IDS+Startups.NEW_IDS
	var stories := []
	var gigs := []
	for i in tracks.size():
		var id: String = tracks[i]
		if i:
			_expect(sim.pivot(id), "Move into " + id)
		_expect(sim.unit(1) == names[i] and sim.unit() == names[i] + "s", "Correct customer name for " + id)
		var catalog := sim.Config.section("business")
		var actions: Dictionary = catalog.terms[id].actions if id in Startups.NEW_IDS else catalog.classic[id]
		_expect(_offer(sim,"pitch").title==actions.growth and _offer(sim,"scale").title==actions.scale,
			"Offer the active market’s growth and expansion tasks")
		var gig: String = _offer(sim, "work").detail
		_expect(not gigs.has(gig), "Market-specific freelance assignment")
		gigs.append(gig)
		sim.set_idea(id, Startups.PITCHES[id])
		if not _ship(sim):
			return
		_expect(sim.history[0].contains("Pilot +$150"), "Pilot for " + id)
		var story: String = sim.dilemma().title
		_expect(not stories.has(story) and sim.decide(0), "Unique launch story for " + id)
		stories.append(story)
		sim.drafts = [[i, 0, 30, 40]]
		_expect(_sleep(sim) and sim.meeting.track == id, "Closing meeting for " + id)
	var saved := sim.to_dict()
	_expect(saved.parked.size() == tracks.size()-1 and not saved.parked.has(saved.track), "Only inactive projects are parked")
	_expect(sim.restore(JSON.parse_string(JSON.stringify(saved))) and sim.to_dict() == saved, "Reload all sixteen projects")
	for id in ["unknown", saved.track]:
		var bad := saved.duplicate(true)
		bad.parked[id] = bad.parked.inbox
		_expect(not sim.restore(bad), "Reject invalid parked id " + id)
	for value in [null, 0, {}, [], {"drafts": []}]:
		var bad := saved.duplicate(true)
		bad.parked.robots = value
		_expect(not sim.restore(bad), "Reject malformed project among valid parked projects")
	for value in [null, 0, "x".repeat(121)]:
		var bad := saved.duplicate(true)
		bad.ideas.clips = value
		_expect(not sim.restore(bad), "Reject invalid idea")
	_expect(sim.to_dict() == saved, "Rejected saves leave all projects untouched")
	for i in [3, 0, 4, 2, 6, 1, 5, 7, 9, 8, 12, 11, 14, 10, 13, 15]:
		var id: String = tracks[i]
		_expect(sim.pivot(id) and sim.parked.size() == tracks.size()-1 and not sim.parked.has(id), "Swap in " + id)
		_expect(sim.drafts == [[i, 0, 30, 40]] and sim.ideas[id] == Startups.PITCHES[id], "Recover draft and pitch for " + id)
		_expect(sim.product == 1 and sim.milestones == 1 and sim.dilemma().is_empty(), "Keep progress for " + id)
		_expect(sim.cash == saved.cash and sim.week == saved.week and sim.meeting == saved.meeting, "No rewards for pivoting")


func _test_v5_migration() -> void:
	for id in ["language", "bakery"]:
		var sim := Company.new()
		sim.setup("Jo", "Lab", id)
		sim.hire(11)
		_ship(sim)
		sim.decide(0)
		var old := sim.to_dict()
		old.version = 5
		old.ideas = {"bakery": "Pastries", "language": "Spanish"}
		var other := "bakery" if id == "language" else "language"
		_expect(sim.restore(old) and sim.parked.is_empty(), "Upgrade single-project v5")
		sim.pivot(other)
		sim.drafts = [CARD]
		sim.pivot(id)
		old.parked = sim.parked[other]
		_expect(sim.restore(JSON.parse_string(JSON.stringify(old))), "Upgrade a v5 project pair")
		_expect(sim.parked.size() == 1 and sim.parked.has(other) and sim.track == id, "Infer other v5 market")
		_expect(sim.ideas.language == "Spanish" and sim.ideas.bakery == "Pastries" and sim.ideas.inbox.is_empty(), "Migrate v5 ideas")
		_expect(sim.pivot(other) and sim.drafts == [CARD] and sim.parked[id].published == old.published, "Resume v5 draft")
		_expect(sim.meeting.track == id and sim.points == old.points, "Preserve v5 meeting and points")
		var bad := old.duplicate(true)
		bad.meeting.track = "orbit"
		_expect(not sim.restore(bad), "Reject new market in legacy meeting")
		bad = old.duplicate(true)
		bad.track = "inbox"
		_expect(not sim.restore(bad), "Reject new market in legacy campaign")
		bad = old.duplicate(true)
		bad.parked.drafts = [[0, 0, 0, 999]]
		_expect(not sim.restore(bad), "Reject malformed v5 snapshot")


func _test_agents() -> void:
	var sim := Company.new()
	_expect(sim.jobs.size() == 12 and sim.jobs[0] == "idle" and sim.jobs.count("vacant") == 11, "Pulse starts idle")
	_expect(not sim.hire(0) and not sim.hire(12) and not sim.hire(-1), "Guard invalid hires")
	_expect(not sim.assign(1, "sales") and not sim.assign(0, "other"), "Require a hired agent and valid job")
	_expect(sim.hire(1) and sim.cash == 800 and sim.week == 1 and not sim.hire(1), "One-time hiring fee")
	_expect(not sim.hire(2) and sim.hire_cost(2) == 12_000, "Cannot spend beyond the current balance")
	_expect(sim.assign(0, "contract") and sim.history[0].contains("Pulse"), "Name the assigned teammate")
	_expect(sim.assign(1, "sales") and _perform(sim, "work") and sim.cash == 1550, "Freelance fee independent of team")
	_expect(_sleep(sim) and sim.cash == 1450, "Contract fee settles at night")
	_expect(sim.customers == 0 and sim.assign(1, "hosting"), "No sales before launch")
	_ship(sim)
	_expect(sim.capacity == 4 and sim.cash == 1400, "Release applies the discount without billing servers")
	_expect(sim.points == 0 and sim.history[0].contains("Saved $50"), "Release spends existing points before the meeting")
	var sponsor := Company.new()
	var prepaid := sim.to_dict()
	prepaid.capacity = 20
	_expect(sponsor.restore(prepaid), "First launch with prepaid capacity")
	_expect(sponsor.dilemma().options[1].title.contains("Athina"), "Show whom the sponsor will hire")
	_expect(sponsor.decide(1) and sponsor.jobs[2] == "idle" and sponsor.cash == 1400, "Sponsored teammate is free")
	_expect(sponsor.meeting.pair == [0, 2] and sponsor.points == 2, "Sponsored hire also meets Pulse")
	_expect(sponsor.hire_cost(10) == 24_000, "Sponsored teammate counts in the next hiring tier")
	sim.decide(0)
	_expect(_sleep(sim) and sim.points == 3 and sim.capacity == 20 and sim.cash == 1648, "Hosting and contracts use closing customers")
	sim.assign(1, "sales")
	var net: int = _offer(sim, "work").net
	var cash := sim.cash
	_expect(_perform(sim, "work") and sim.customers == 4 and sim.cash == cash + net, "Sales wait until bedtime")
	_expect(_sleep(sim) and sim.customers == 5 and sim.cash == cash + net + 158 + 50 - 250, "Sales with contract income")
	_expect(sim.assign(0, "idle") and sim.assign(1, "idle"), "Jobs can be paused freely")
	sim.setup("A", "B")
	sim.cash = 1400
	sim.hire(1)
	sim.assign(0, "hosting")
	_ship(sim)
	sim.decide(0)
	_expect(_sleep(sim) and sim.capacity == 4 and sim.cash == 510, "Hosting protects the cash reserve")


func _test_meetings() -> void:
	var sim := Company.new()
	sim.cash = 100_000
	_expect(sim.meeting.is_empty() and sim.points == 0, "No meeting until the first hire")
	sim.hire(6)
	_expect(sim.meeting == {"kind": "hire", "gain": 2, "week": 1, "pair": [0, 6], "track": "bakery"}, "Onboarding across offices")
	_expect(sim.history[1].contains("Pulse") and sim.history[1].contains("Herakles"), "Meeting names")
	sim.hire(11)
	_expect(sim.points == 4 and not sim.hire(11), "One onboarding per new hire")
	sim.assign(0, "contract")
	sim.assign(6, "contract")
	sim.assign(11, "sales")
	var pairs := [[0, 6], [6, 11], [11, 0], [0, 6]]
	var gains := [2, 3, 1, 0]
	for i in pairs.size():
		var before := sim.to_dict()
		sim.offers()
		sim.launch_plan(100)
		_expect(not sim.launch(100) and sim.to_dict() == before, "Previews and failed actions cannot earn points")
		_expect(_perform(sim, "work") and sim.points == before.points, "No meeting from freelance work alone")
		_expect(_sleep(sim) and sim.points == before.points + gains[i], "One daily meeting, capped at ten")
		_expect(sim.meeting == {"kind": "work", "gain": gains[i], "week": i + 1, "pair": pairs[i], "track": "bakery"}, "Rotating pairs")
		var saved := sim.to_dict()
		_expect(sim.restore(JSON.parse_string(JSON.stringify(saved))) and sim.to_dict() == saved, "Reload never replays a meeting")
		saved.meeting.pair[0] = -1
		_expect(sim.meeting.pair == pairs[i], "Save does not alias meeting data")
	var last := sim.meeting
	sim.assign(0, "idle")
	sim.assign(6, "idle")
	_perform(sim, "work")
	_sleep(sim)
	_expect(sim.meeting == last and sim.savings() == 100, "One active teammate keeps the previous meeting visible")
	sim.drafts = DESIGNS[0]
	_expect(sim.launch_plan(100).net == 0 and sim.savings() == 100, "Preview includes the full launch discount")
	var cash := sim.cash
	_ship(sim)
	_expect(sim.cash == cash and sim.points == 0 and sim.meeting == last, "Spend exactly once, keep the last meeting")
	_expect(sim.decide(0) and _offer(sim, "build").detail.contains("$212"), "Next launch has no residual discount")


func _test_roster() -> void:
	var sim := Company.new()
	sim.cash = 2_000_000
	var order := [11, 8, 1, 10, 9, 2, 4, 3, 5, 6, 7]
	for n in order.size():
		var cost := 1_200 if n == 0 else 12_000 * n
		var i: int = order[n]
		_expect(sim.hire_cost(i) == cost and sim.hire(i), "Hire by headcount in any office")
		_expect(sim.history[0].contains(Team.NAMES[i]), "Log the teammate's name")
	_expect(sim.jobs.count("idle") == 12 and sim.cash == 1_338_800 and sim.week == 1, "Twelve available teammates")

	var launch := Company.new()
	launch.restore(sim.to_dict())
	for i in 4:
		launch.assign(i, "hosting")
		launch.assign(i + 4, "contract")
	var balance := launch.cash
	_ship(launch)
	_expect(launch.capacity == 4 and launch.cash == balance, "Launch defers hosting and contracts")
	launch.decide(0)
	_expect(_sleep(launch) and launch.capacity == 20 and launch.cash == balance + 600 - 210 + 395 - 210, "Team totals at bedtime")

	# Freeze the same market for each staff level to isolate each job's effect.
	sim.week = 10
	sim.funding.setup(false, false, sim.week)
	sim.product = 3
	sim.customers = 100
	sim.capacity = 500
	sim.milestones = 2
	for n in 4:
		var sales: int = [25, 40, 50, 60][n]
		var income: int = [350, 613, 788, 875][n]
		var price: int = [12_700, 11_430, 10_160, 8_890][n]
		var preview := sim.job_effect("sales", n)
		_expect(sim.assign(n, "sales") and sim.assign(n + 4, "contract") and sim.assign(n + 8, "hosting"), "Staff each job")
		_expect(preview == sim.job_effect("sales", n) and preview.contains("+%d%%" % sales), "Projected team total")
		_expect(sim.job_effect("contract", n + 4).contains("$%d/" % income), "Contract team total")
		for id in ["scale", "pitch", "work"]:
			var trial := Company.new()
			_expect(trial.restore(sim.to_dict()), "Restore staffed company")
			if id=="scale":
				_expect(trial.expansion_target()==200 and not trial.choose("scale"),"Staff discounts still require demand")
				trial.customers = 200 # Bakery expansion opens at 40% of 500.
			var immediate := 1_350 if id == "work" else (-price if id == "scale" else 0)
			_expect(_offer(trial, id).net == immediate, "Task preview excludes team jobs for " + id)
			_expect(_perform(trial, id) and trial.cash == sim.cash + immediate, "Task fee or price for " + id)
			_expect(trial.customers == {"pitch":400,"work":100,"scale":200}[id], "Direct customer growth")
			var closing := 500 if id == "pitch" else trial.customers + ceili(trial.customers*sales/100.)
			var contracts: int = [950, 1663, 2138, 2375][n] if id == "pitch" else income
			if id=="scale":
				contracts = [550,963,1238,1375][n]
			var overnight := closing * 10 - 250 + contracts - (price if id == "pitch" else 0)
			_expect(trial.night_plan().net == overnight, "Overnight team preview for " + id)
			_expect(_sleep(trial) and trial.cash == sim.cash + immediate + overnight, "Team settlement for " + id)
			_expect(trial.customers == closing, "Sales team growth")
			_expect(trial.capacity == (500 if id == "work" else 2500), "Negotiated manual and automatic hosting")
	var full := sim.to_dict()
	_expect(not sim.assign(8, "sales") and sim.to_dict() == full, "Reject fifth salesperson without losing assignment")
	_expect(sim.job_effect("sales", 8).contains("Full"), "Explain full jobs")
	_expect(sim.assign(0, "idle") and sim.assign(8, "sales") and sim.assign(0, "hosting"), "Switch roles for free")
	_expect(sim.cash == full.cash and sim.week == full.week, "No cost to rearrange a team")
	full.jobs[8] = "sales"
	_expect(not sim.restore(full), "Reject saved assignments exceeding the cap")

	# Stay pre-launch so no subscription milestones interrupt the rotation.
	var rotation := Company.new()
	rotation.jobs = sim.jobs.duplicate()
	var seen := []
	for step in 66:
		_sleep(rotation)
		var pair: Array = rotation.meeting.pair.duplicate()
		pair.sort()
		_expect(not seen.has(pair), "Each pair of the twelve colleagues meets before repeating")
		seen.append(pair)


func _test_legacy_roster() -> void:
	var sim := Company.new()
	sim.setup("Jo", "Lingo", "language")
	sim.hire(11)
	var prior := sim.to_dict()
	prior.version = 4
	prior.erase("ideas")
	prior.erase("parked")
	prior.meeting.erase("track")
	_expect(sim.restore(prior) and sim.meeting.track == "language" and sim.points == 2, "V4 meeting inherits project")
	_expect(sim.parked.is_empty() and sim.ideas == Startups.pitches(), "V4 starts without a second project")
	sim.setup("Jo", "Twin")
	_ship(sim)
	sim.decide(0)
	sim.drafts = DESIGNS[1]
	var old := sim.to_dict()
	for key in ["meeting", "points", "track", "ideas", "parked"]:
		old.erase(key)
	old.version = 3
	old.jobs[9] = "contract"
	sim.setup("Jo", "Lingo", "language")
	sim.hire(10)
	_expect(sim.restore(old) and sim.jobs == old.jobs, "Preserve all twelve seats from v3")
	_expect(sim.track == "bakery" and sim.points == 0 and sim.meeting.is_empty(), "Older saves start without meetings")
	old.version = 2
	old.jobs = ["contract", "vacant", "hosting"]
	_expect(sim.restore(JSON.parse_string(JSON.stringify(old))), "Read three-seat v2 save")
	_expect(sim.jobs.slice(0, 3) == old.jobs and sim.jobs.count("vacant") == 10, "Preserve original seat indices")
	_expect(sim.hire_cost(10) == 12_000, "Migrated hire tier counts hired teammates")
	_expect(sim.published == old.published and sim.drafts == old.drafts, "Keep sketches when expanding the roster")
	_expect(sim.to_dict().version == 8 and sim.to_dict().jobs.size() == 12, "Write the expanded save format")
	old.jobs = ["sales", "vacant", "sales"]
	_expect(not sim.restore(old), "Reject invalid duplicate assignment in legacy data")


func _test_bankruptcy() -> void:
	var sim := Company.new()
	sim.hire(1)
	_ship(sim)
	sim.decide(1)
	_ship(sim)
	var before := sim.to_dict()
	_expect(sim.cash > 0 and _perform(sim, "work") and sim.cash > before.cash, "Freelance rescue")
	_expect(sim.restore(before) and sim.choose("scale") and sim.cash == before.cash, "Overspending is deferred")
	_expect(sim.finish_task() and sim.week == before.week, "Apply the server bill at task completion")
	_expect(sim.cash == 0 and sim.status == "lost", "Bankruptcy")
	_test_terminal(sim)
	sim.setup("  ", "")
	_expect(sim.to_dict() == Company.new().to_dict(), "Setup clears all state")
	for i in 8:
		_sleep(sim)
	_expect(sim.cash == 0 and sim.status == "lost", "No work for eight days closes the company")
	_test_terminal(sim)


func _test_terminal(sim: Company) -> void:
	var before := sim.to_dict()
	_expect(sim.offers().is_empty() and sim.dilemma().is_empty(), "No further decisions")
	var next := "language" if sim.track == "bakery" else "bakery"
	_expect(not sim.pivot(next) and not sim.set_idea("language", "Reset"), "Finished campaigns stay closed")
	_expect(not sim.choose("work") and not sim.finish_task() and not sim.rest() and not sim.decide(0) and sim.to_dict() == before, "Ending stays fixed")
	_expect(Company.new().restore(before), "Save the ending")


func _test_campaign(answers: Array, use_agents: bool, full_team := false, track := "bakery", busy := false) -> void:
	var sim := Company.new()
	sim.setup("Alex", "", track)
	_expect(sim.track == track and sim.name == Startups.DEFAULTS[track], "Start company in " + track)
	var seen := []
	if full_team:
		sim.set_idea(track, Startups.PITCHES[track])
	if use_agents:
		sim.assign(0, "contract")
	for step in 90:
		if sim.status != "playing":
			break
		var before := sim.to_dict()
		var resumed := Company.new()
		_expect(resumed.restore(JSON.parse_string(JSON.stringify(before))), "Round-trip JSON numbers")
		_expect(resumed.to_dict() == before and resumed.offers() == sim.offers(), "Same choices after reload")
		sim = resumed
		var event := sim.dilemma()
		if track == "language":
			var copy := str(sim.history, sim.offers(), event).to_lower()
			_expect(not copy.contains("shop") and not copy.contains("bakery") and not copy.contains("pickup"), "Language campaign text")
		if not event.is_empty():
			_expect(not seen.has(event.title), "One visit to each milestone")
			_expect(sim.decide(answers[seen.size()]), "Answer milestone")
			seen.append(event.title)
			_expect(sim.week == before.week and sim.milestones == seen.size(), "Free milestone choice")
			_expect(sim.product == before.product, "Stories never upgrade the app")
			continue
		# Compare one main task per day with a founder who keeps working
		# while there is still time for any three-hour assignment.
		if sim.clock.elapsed > 0 and (not busy or sim.clock.elapsed > 720):
			if sim.cash + sim.night_plan().net <= 0:
				_perform(sim, "work")
			if not _sleep(sim):
				return
			continue
		if sim.capacity == 200_000:
			_expect(not _offer(sim, "scale").disabled.is_empty() and not sim.choose("scale"), "Server limit")
		if use_agents:
			for i in range(1, 12 if full_team else 3):
				if sim.jobs[i] == "vacant" and sim.cash > sim.hire_cost(i) * 2:
					sim.hire(i)
				if sim.jobs[i] == "idle":
					sim.assign(i, ["contract", "sales", "hosting"][i % 3])
		if sim.product == 0 or (sim.product < 3 and sim.customers == [0, 20, 500][sim.product]):
			if sim.product > 0:
				var hint := "Ship v%d" % (sim.product + 1)
				_expect(_offer(sim, "scale").effect == hint and _offer(sim, "pitch").effect == hint, "Release gate hint")
				_expect(not sim.choose("scale") and not sim.choose("pitch"), "Cannot outgrow a version")
			var layouts := LESSONS if sim.track == "language" else DESIGNS
			sim.drafts = layouts[sim.product].duplicate(true)
			var score: int = Design.evaluate(sim.drafts, sim.product + 1, sim.track).score
			if sim.cash + sim.launch_plan(score).net <= 0:
				_perform(sim, "work")
				if sim.clock.elapsed > 720:
					continue
			if not _ship(sim):
				return
			continue
		before = sim.to_dict()
		var id := "scale" if sim.customers == sim.capacity else "pitch"
		if _offer(sim, id).net + sim.cash <= 0:
			id = "work"
		var net: int = _offer(sim, id).net
		if not _perform(sim, id):
			return
		_expect(sim.cash == before.cash + net and sim.customers <= sim.capacity, "Settlement matches offer")
	_expect(seen.size() == 4 and sim.product == 3, "All four stories and three releases")
	var days := sim.week - int(sim.clock.elapsed == 0)
	_expect(days <= (12 if busy else 30), "Campaign can finish on schedule")
	if full_team:
		_expect(not sim.jobs.has("vacant") and not sim.jobs.has("idle"), "Assign all twelve during a normal campaign")
	print(sim.track, " teammates: ", sim.jobs.size() - sim.jobs.count("vacant") - sim.jobs.count("idle"), ", days: ", days)
	_expect(sim.status == "won" and sim.valuation == Company.GOAL, "Unicorn valuation")
	_test_terminal(sim)


func _test_restore() -> void:
	var sim := Company.new()
	for i in 100:
		_perform(sim, "work")
		_sleep(sim)
	_ship(sim)
	_expect(sim.week == 101 and sim.history.size() == 50 and sim.history[0].contains("Shipped"), "Latest results first")
	var before := sim.to_dict()
	var invalid := {
		"version": 0, "name": " ", "founder": 0, "week": 0, "cash": NAN, "product": -1,
		"customers": 5, "capacity": 4.5, "milestones": 2, "status": "won", "history": [false],
		"jobs": ["sales", "idle", "sales"], "drafts": [[-2, 0]], "published": [[1, 2, 3]],
		"rating": 101, "partner": 1, "track": "unknown", "points": 11, "meeting": [],
		"parked": [], "ideas": {"bakery": "x".repeat(121), "language": ""}, "task": [], "pitched_today": 1,
	}
	for key in invalid:
		var bad := before.duplicate()
		bad[key] = invalid[key]
		_expect(not sim.restore(bad), "Reject invalid " + key)
		bad.erase(key)
		_expect(not sim.restore(bad), "Reject missing " + key)
		_expect(sim.to_dict() == before, "Invalid save did not mutate the run")
	var bad_meetings := {"kind": "invalid", "pair": [0, 0], "gain": 3, "week": 103, "track": "invalid"}
	for key in bad_meetings:
		var bad := before.duplicate(true)
		bad.jobs[11] = "idle"
		bad.meeting = {"kind": "hire", "pair": [0, 11], "gain": 2, "week": 1, "track": "language"}
		bad.meeting[key] = bad_meetings[key]
		_expect(not sim.restore(bad), "Reject invalid meeting " + key)
		bad.meeting.erase(key)
		_expect(not sim.restore(bad), "Reject missing meeting " + key)
	for pair in [[0], [0, 11], [0, 12], [0, 2.5], [-1, 0]]:
		var bad := before.duplicate(true)
		bad.meeting = {"kind": "work", "pair": pair, "gain": 2, "week": 1, "track": "language"}
		_expect(not sim.restore(bad), "Meeting requires two valid hired teammates")
	var too_many := []
	too_many.resize(33)
	too_many.fill(CARD)
	var too_long := []
	too_long.resize(514)
	too_long.fill(10)
	for drawing in [too_many, [too_long], [[0, 0, 321, 18]], [[0, 0, 56, 481]], [[0, 0, NAN, 0]]]:
		var bad := before.duplicate()
		bad.drafts = drawing
		_expect(not sim.restore(bad), "Enforce stroke limits")


func _test_legacy_capacity() -> void:
	var sim := Company.new()
	var legacy := {
		"version": 1, "founder": "Jo", "name": "Counter", "week": 16, "cash": 10_000,
		"product": 1, "customers": 100, "capacity": 2500, "milestones": 2,
		"status": "playing", "history": [],
	}
	_expect(sim.restore(legacy) and sim.capacity == 2500 and sim.customers == 100, "Keep prepaid legacy capacity")
	_expect(not sim.choose("pitch") and _offer(sim, "pitch").effect == "Ship v2", "Guide legacy company")
	_expect(sim.assign(0, "sales") and _perform(sim, "work") and _sleep(sim) and sim.customers == 100, "Keep existing customers")
	_expect(_ship(sim) and _perform(sim, "pitch") and sim.customers == 500, "Unlock the next market")


func _test_saves() -> void:
	# Exercise the real desktop file code without touching the player's own slots.
	var temp := FileAccess.create_temp(FileAccess.WRITE, "solo-founder-test", "json", true)
	_expect(temp != null, "Temporary save file")
	if not temp:
		return
	var store := Saves.new()
	store.file_path = temp.get_path_absolute()
	temp.store_string('[null, {"id":"broken","company":{}}, {"id":"web","company":{"version":1,"founder":"Ayo","name":"Bakery","week":2,"cash":1760,"customers":1,"capacity":4,"product":1,"milestones":0,"status":"playing","history":["Bakery pilot"]}}]')
	temp.close()
	var slots := store.read_saves()
	_expect(slots.size() == 1 and slots[0].id == "web", "Accept a browser save and skip broken entries")
	var sim := Company.new()
	sim.setup("Aya", 'Café "Daybreak"')
	var id := store.new_id()
	_expect(not id.is_empty() and id != store.new_id(), "Distinct local save IDs")
	_expect(store.write_save(id, sim.to_dict()), "Add a new company")
	sim.assign(0, "contract")
	_ship(sim)
	sim.drafts = DESIGNS[1]
	_expect(store.write_save(id, sim.to_dict()), "Update in place")
	_expect(not store.write_save(id, {}), "Reject an invalid replacement")
	slots = store.read_saves()
	_expect(slots.size() == 2 and slots[0].company == sim.to_dict(), "Latest slot first, with intact names")
	_expect(sim.restore(slots[1].company) and sim.decide(1), "Resume the other slot independently")
	_expect(sim.product == 1 and sim.published.is_empty() and sim.jobs == Company.START_JOBS, "Migrate v1 save")
	DirAccess.remove_absolute(store.file_path)
