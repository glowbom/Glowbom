extends RefCounted
## Guidance is a read-only view. Only the original hiring, release, grant
## and funding actions award anything. Switching paths cannot replay them.
const PATHS := ["","solo","agents","people"]
const Team := preload("res://team.gd")
const Design := preload("res://design.gd")

static func _goal(id: String, title: String, detail: String, action: String, button: String, reward: String, progress := 0, target := 1) -> Dictionary:
	return {"id":id,"title":title,"detail":detail,"action":action,"button":button,"reward":reward,
		"progress":progress,"target":target,"done":progress>=target}

static func _path(id: String, title: String, detail: String, reason := "") -> Dictionary:
	return {"id":id,"title":title,"detail":detail,"eligible":reason.is_empty(),"reason":reason}

static func _terms(sim, program: Dictionary) -> String:
	return "$%s for %d%% equity"%[sim._count(program.cash),program.equity]

# A pack can rename, move or remove the solo program. While enrolled the
# previously signed program remains authoritative, even after a ZIP change.
static func _solo(book: Dictionary) -> Dictionary:
	if book.current:
		return book.current if book.current.solo else {}
	var best := {}
	for row in book.programs:
		if row.solo and (not best or (best.blocked and not row.blocked) or (row.qualified and not row.blocked)):
			best = row
	return best

static func _paths(sim, book: Dictionary, solo: Dictionary) -> Array:
	var restriction := "You already employ people. A solo team can include AI agents only." if sim.offices.headcount() else ""
	var detail := "Build without human employees. AI agents can work overnight."
	if solo and not restriction:
		if book.current:
			detail = "%s · %s. AI teammates are allowed."%[solo.name,book.state.capitalize()]
		elif not solo.blocked:
			detail = "%s offers %s. %s"%[solo.name,_terms(sim,solo),"You qualify now." if solo.qualified else solo.criteria]
		elif not sim.task:
			detail = solo.name+" · "+solo.blocked
	var people := "Hire a teammate, pay a salary and meet to improve your product."
	if book.state in ["pending","offer"] and book.current.solo:
		people = "Hiring before acceptance makes you ineligible for "+book.current.name+"."
	return [
		_path("","Free play","Follow your product. Switch paths whenever you like."),
		_path("solo","Stay solo",detail,restriction),
		_path("agents","Scale with AI","Give agents overnight jobs. They meet to earn project points."),
		_path("people","Hire people",people),
	]

static func _tomorrow(sim) -> Dictionary:
	return _goal("tomorrow","Plan the night","Review payroll, rent and AI jobs before you sleep.",
		"skip_time","Review day" if sim.clock.phase>=5 else "Next activity","Tomorrow starts at 07:00")

static func _cash(sim, plans: Array, minimum: int) -> Dictionary:
	var work: Dictionary = plans[3]
	if work.disabled:
		return _tomorrow(sim)
	return _goal("cash","Earn cash first","Keep at least $%s for your next move. "%sim._count(minimum)+work.detail,
		"work",work.title,work.effect,sim.cash,minimum)

static func _launch(sim, plans: Array) -> Dictionary:
	if sim.clock.schedule_error("build"):
		return _tomorrow(sim)
	var version: int = sim.product+1
	var price: int = sim._launch_cost(sim.points)
	var score := 0
	if sim.drafts:
		score = int(Design.evaluate(sim.drafts,version,sim.track).score)
		var quote: Dictionary = sim.launch_plan(score)
		if not quote.disabled:
			price = maxi(0,-quote.net)
	if sim.cash<=price:
		return _cash(sim,plans,price+1)
	var target: int = sim.economy.minimum_score
	var detail := "“%s” Test your sketch and score %d or higher."%[Design.brief(version,sim.track).request,target]
	var title := "Ship your first sketch" if version==1 else "Launch v%d"%version
	var benefit := "Reach up to %s %s"%[sim._count(sim._market(version)),sim.unit()]
	if score>=target:
		detail = "Your sketch scored %d. Review the release and ship v%d."%[score,version]
		if sim.published and Design.same_layout(sim.drafts,sim.published):
			detail = "Change the layout or draw a new feature before shipping."
	# Completion is publication, never just obtaining a passing test score.
	if sim.week==1 and not sim.product:
		var first: Dictionary = sim.journal.debut(sim.track)
		if first:
			title = first.title
			detail += " Finish today with a live score of %d+ for %d%% off your first stake."%[first.score,first.percent]
	return _goal("launch",title,detail,"build","Resume sketch" if sim.drafts else "Sketch v%d"%version,benefit,sim.product,version)

static func _product(sim, plans: Array) -> Dictionary:
	var limit: int = sim._market(sim.product)
	if sim.career.continued and sim.customers>=sim.GLOBAL_MARKET:
		return _goal("exit","Plan your next move","Review your company value and available exit options.","career","Career","Explore future ventures")
	if not sim.product or sim.drafts or sim.customers>=limit:
		return _launch(sim,plans)
	var growth: Dictionary = plans[1]
	var expand: Dictionary = plans[2]
	var cheaper: bool = growth.net<0 and expand.net>growth.net and sim._next_capacity(sim.product)>=sim.customers+growth.added
	if sim.customers>=sim.capacity and not expand.disabled and (growth.disabled or cheaper):
		if sim.cash<=-expand.net:
			return _cash(sim,plans,1-expand.net)
		return _goal("expand","Make room to grow",expand.detail,"scale",expand.title,expand.effect,sim.capacity,sim._next_capacity(sim.product))
	if growth.disabled:
		return _tomorrow(sim)
	if sim.cash<=-growth.net:
		return _cash(sim,plans,1-growth.net)
	var target := limit
	if sim.milestones<sim.THRESHOLDS.size():
		target = mini(target,sim.THRESHOLDS[sim.milestones])
	elif not sim.career.continued:
		target = mini(target,int(sim.GOAL / sim.SHOP_VALUE))
	var detail: String = growth.detail
	var unlock: int = sim.expansion_target()
	if sim.capacity<limit and sim.customers<unlock and unlock<=target:
		target = unlock
		detail = "Reach %s to unlock %s. "%[sim._count(unlock),expand.title]+detail
	var title := "Reach %s %s"%[sim._count(target),sim.unit(target)]
	return _goal("customers",title,detail,"pitch",growth.title,growth.effect,sim.customers,target)

static func _assign(sim, target: int) -> Dictionary:
	var index: int = sim.jobs.find("idle")
	var assigned: int = sim.jobs.size()-sim.jobs.count("vacant")-sim.jobs.count("idle")
	var role := "contract" if not sim.jobs.count("contract") else "sales"
	if sim.jobs.count(role)>=sim.JOB_LIMIT:
		role = "hosting" if sim.jobs.count("hosting")<sim.JOB_LIMIT else "contract"
	var caption: String = {"contract":"Contract","sales":"Growth","hosting":"Operations"}[role]
	var detail := "Choose %s and set %s. The job runs while you sleep."%[Team.NAMES[index],caption]
	return _goal("assign","Assign an AI job",detail,"agents","AI agents",sim.job_effect(role,index).get_slice(" · ",1),assigned,target)

static func _agents(sim, plans: Array) -> Dictionary:
	var hired: int = sim.jobs.size()-sim.jobs.count("vacant")
	var assigned: int = hired-sim.jobs.count("idle")
	if assigned<2 and assigned<hired:
		return _assign(sim,assigned+1)
	if hired<2:
		var fee: int = sim.hire_cost(sim.jobs.find("vacant"))
		if sim.spendable_cash()<=fee:
			return _cash(sim,plans,fee+1)
		var points: int = mini(sim.MAX_POINTS-sim.points,sim.agents.meeting_points)
		return _goal("agent","Hire a second agent","Pick an empty desk. The one-time fee is $%s."%sim._count(fee),
			"agents","AI agents","+%d project points"%points if points else "A second overnight job",hired,2)
	if not sim.product or assigned!=2 or sim.points>=sim.MAX_POINTS:
		return {}
	var same_job: bool = sim.jobs.count("sales")==2 or sim.jobs.count("contract")==2 or sim.jobs.count("hosting")==2
	if same_job and sim.agents.cross_team_points>sim.agents.meeting_points:
		return _goal("pair","Split the AI jobs","Give the two working agents different jobs before the night shift.",
			"agents","AI agents","Up to %d points at their meeting"%sim.agents.cross_team_points,1,2)
	return {}

static func _people(sim, plans: Array) -> Dictionary:
	var team: Dictionary = sim.work_info()
	if not team.headcount:
		if sim.clock.elapsed>=sim.clock.STARTS[4]:
			return {}
		var minimum := 0
		for p in team.candidates:
			var id := "hire_%d"%p.id
			if not team.quotes.has(id):
				continue
			var cost: int = p.fee+team.quotes[id].total+1
			if not team.blocked[id]:
				var detail := "Open Hire in %s. %s costs $%d upfront and $%d a day."%[team.place,p.name,p.fee,p.salary]
				return _goal("hire","Hire your first teammate",detail,"people","People",p.effect)
			if cost>sim.cash:
				minimum = mini(minimum,cost) if minimum else cost
		if minimum and not plans[3].disabled:
			return _cash(sim,plans,minimum)
	elif not team.sessions:
		for p in team.staff:
			for kind in ["meet","call"]:
				if not team.blocked["%s_%d"%[kind,p.id]]:
					var method := "Meet" if kind=="meet" else "Call"
					return _goal("meeting","Meet your teammate","%s %s for %dh today."%[method,p.name,sim.clock.hours(kind)],
						"people","People",p.in_person if kind=="meet" else p.meeting)
	return {}

static func _cohort(sim, book: Dictionary, solo: Dictionary, path: String) -> Dictionary:
	var current: Dictionary = book.current
	# The application is reviewed at the deadline, not when submitted.
	# Use only single-condition routes here. Custom combinations remain
	# visible verbatim in the criteria without promising qualification.
	var reviewing: bool = book.state=="pending"
	var applying: bool = path=="solo" and solo and not solo.blocked and book.state not in ["declined","expired"]
	if (reviewing or applying) and solo and not solo.qualified and not sim.offices.headcount() and "idle" in sim.jobs:
		for route in solo.requirements:
			if route.size()==1 and route.get("assigned")==1:
				var goal := _assign(sim,1)
				if reviewing:
					goal.detail += " Review on day %d."%(sim.week+book.days)
				return goal
	match book.state:
		"offer":
			if book.can_accept:
				return _goal("offer","Review your offer","%s needs your answer by day %d."%[current.name,sim.week+book.days-1],"programs","View offer",_terms(sim,current))
			return _goal("offer","Check eligibility",book.news,"programs","View offer","Offer unavailable")
		"active":
			if book.can_demo:
				return _goal("demo","Present on Demo Day",current.name+" · "+current.demo_goal,"programs","Demo Day",current.demo_reward)
			if book.sessions<current.demo.sessions:
				for topic in book.topics:
					if not topic.blocked:
						return _goal("mentor","Attend office hours","%s · %s (%dh)."%[current.name,topic.title,topic.hours],
							"programs","Office hours",topic.effect,book.sessions,current.demo.sessions)
			return _goal("review","Prepare for Demo Day",book.demo_hint,"programs","See targets",current.demo_reward)
		"pending":
			return _goal("review","Application in review","%s checks again on day %d. "%[current.name,sim.week+book.days]+current.criteria,
				"programs","Application","Review in %d day%s"%[book.days,"s" if book.days!=1 else ""])
	if not applying:
		return {}
	var row := _goal("apply" if solo.qualified else "qualify","Apply as a solo founder" if solo.qualified else "Check solo requirements",
		solo.name+". "+solo.criteria,"programs","Accelerators",_terms(sim,solo))
	row.program = solo.id
	return row

static func info(sim, path := "") -> Dictionary:
	var book: Dictionary = sim.program_info()
	var solo := _solo(book)
	var paths := _paths(sim,book,solo)
	if path not in PATHS or (path=="solo" and sim.offices.headcount()):
		path = ""
	var suggested := "people" if sim.offices.headcount() else ("agents" if sim.jobs.count("vacant")<sim.jobs.size()-1 else "solo")
	var goals := []
	var result := {"path":path,"suggested":suggested,"paths":paths,"goals":goals,"next":{}}
	if sim.status!="playing" or sim._has_story() or sim.clock.elapsed>sim.clock.BEDTIME:
		return result
	if sim.task:
		var finish: String = sim.clock.finish_time(sim.task.id,sim.task.start,sim.task_hours())
		goals.append(_goal("task","Finish your task",sim.task_title()+" ends at "+finish+".","skip_time","Advance time","Return to work"))
	else:
		var plans: Array = sim.offers()
		var program := _cohort(sim,book,solo,path)
		var project := _product(sim,plans)
		var route := {}
		if path=="agents":
			route = _agents(sim,plans)
		elif path=="people":
			route = _people(sim,plans)
		if sim.funding.state=="offer":
			var offer: Dictionary = sim.funding_info()
			goals.append(_goal("term_sheet","Review investor terms",offer.text,"investors","Investors","$%s for %.1f%% equity"%[sim._count(offer.amount),offer.equity]))
		if program and program.id not in ["review","qualify"]:
			goals.append(program)
		if route and route.id!=project.id and (not program or program.action!=route.action):
			goals.append(route)
		goals.append(project)
		if program and program.id in ["review","qualify"]:
			goals.append(program)
		var grant: Dictionary = sim.requests.find(sim.career.day,sim.track)
		if grant and not grant.paid and project.id not in ["cash","tomorrow"] and not sim.clock.schedule_error("build") and goals.size()<3:
			var detail := "%s. Ship v%d or later with %d+ by career day %d."%[grant.title,grant.version,maxi(grant.score,sim.economy.minimum_score),grant.deadline]
			goals.append(_goal("grant","Earn a release grant",detail,"build","Sketch","$%s once this round"%sim._count(grant.cash)))
	result.next = goals[0]
	return result
