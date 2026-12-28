extends RefCounted
## One accelerator per company before the first round. Freeze terms and lessons
## independently of later pack changes, including deleted programs.
const Config := preload("res://custom_config.gd")
const Funding := preload("res://funding.gd")
const Rules := preload("res://program_rules.gd")
const ALBUM_LIMIT := 12
const SIGNED := ["active","graduated","closed"]
const RETRY := ["ready","rejected","declined","expired"]
const NOTICES := ["offer","mentor_due","ready","last_day","missed"]
const LABELS := {
	"version":"v%d","customers":"%d paying customers","score":"%d release score",
	"agents":"%d AI teammates","assigned":"%d assigned AI","staff":"%d employees",
	"users":"%d active users","revenue":"$%d daily revenue",
	"retention":"%d%% D7 retention","stickiness":"%d%% daily use",
}
var _book := {
	"state":"ready", "index":-1, "applied":0, "current":{}, "topics":[],
	"news":"", "attended":[], "album":[], "notices":[],
}

var busy: bool:
	get: return _book.state in ["pending","offer","active"]
var news: String:
	get: return _book.news
var album: Array:
	get: return _book.album.duplicate(true)

func carry_album(previous) -> void:
	_book.album = previous.album

static func validate(data: Dictionary) -> String:
	return Rules.validate(data)

func _days(day: int) -> int:
	match _book.state:
		"pending": return _book.applied+_book.current.review-day
		"offer": return _book.applied+_book.current.review+_book.current.offer_days-day
		"active": return _book.album[0].day+_book.current.duration-day
		_: return 0

func _busy_reason(sim) -> String:
	if sim.status!="playing" or sim.career.is_public:
		return "Only active private companies can participate."
	if sim.task or sim._has_story() or sim.clock.elapsed>sim.clock.BEDTIME:
		return "Finish your current task or decision first."
	return ""

func _facts(sim) -> Dictionary:
	var data: Dictionary = sim.metrics()
	var people: Dictionary = sim.work_info()
	var hired := []
	for i in sim.jobs.size():
		if sim.jobs[i]!="vacant":
			hired.append(Rules.Team.IDS[i])
	var duties := []
	for person in sim.offices.guests():
		duties.append(person.duty)
	data.merge({
		"version":sim.product,"score":sim.rating,"agents":hired.size(),"assigned":hired.size()-sim.jobs.count("idle"),
		"staff":people.headcount,"policy":people.policy,"repeat":sim.funding.repeat_founder,
		"duty":duties,"agent":hired,
	})
	return data

func _eligibility(row: Dictionary, facts: Dictionary) -> String:
	if row.tracks and facts.track not in row.tracks:
		var titles := Rules.Startups.TITLES
		var choices := PackedStringArray()
		for id in row.tracks:
			choices.append(titles[id])
		return "Choose one of these projects to apply. "+", ".join(choices)+"."
	if row.solo and facts.staff:
		return "Stay solo through acceptance. This program requires no human employees."
	return ""

func _matches(path: Dictionary, facts: Dictionary) -> bool:
	for field in path:
		if field in ["agent","duty"]:
			if path[field] not in facts[field]: return false
		elif field in ["repeat","policy"]:
			if path[field]!=facts[field]: return false
		elif facts[field]<path[field]:
			return false
	return true

func _describe(path: Dictionary) -> String:
	var result := PackedStringArray()
	for field in LABELS.keys()+["repeat","duty","agent","policy"]:
		if not path.has(field): continue
		var value: Variant = path[field]
		match field:
			"repeat": result.append("prior investor return" if value else "first-time founder")
			"agent": result.append(Rules.Team.NAMES[Rules.Team.IDS.find(value)]+" on your team")
			"duty": result.append(value+" staff")
			"policy": result.append(value+" policy")
			_: result.append(LABELS[field]%value)
	return " + ".join(result)

func _criteria(row: Dictionary) -> String:
	var conditions := PackedStringArray()
	if row.solo:
		conditions.append("Stay solo through admission.")
	if row.tracks:
		var choices := PackedStringArray()
		var titles := Rules.Startups.TITLES
		for track in row.tracks:
			choices.append(titles[track])
		conditions.append("Eligible projects include "+", ".join(choices)+".")
	if row.requirements:
		var routes := PackedStringArray()
		for path in row.requirements:
			routes.append(_describe(path))
		conditions.append("Qualify with "+" or ".join(routes)+".")
	return " ".join(conditions) if conditions else "All early-stage companies can qualify."

func _review(row: Dictionary, facts: Dictionary) -> String:
	var reason := _eligibility(row,facts)
	if reason or row.requirements.is_empty():
		return reason
	for path in row.requirements:
		if _matches(path,facts):
			return ""
	return _criteria(row)

func _application(row: Dictionary, facts: Dictionary, sim) -> String:
	var reason := _busy_reason(sim)
	if reason:
		return reason
	if _book.state in SIGNED:
		return "One accelerator per venture."
	if busy:
		return "An application is already open."
	if sim.funding.rounds:
		return "Apply before closing the %s round."%Funding.STAGES[0]
	if sim.funding.state!="ready":
		return "Wait for %s fundraising to reopen."%Funding.STAGES[0]
	return _eligibility(row,facts)

func _reward(reward: Dictionary, sim) -> Dictionary:
	var points := mini(reward.points,sim.MAX_POINTS-sim.points)
	var target := maxi(reward.get("customers",0),ceili(sim.customers*reward.get("growth",0)/100.))
	var room := maxi(0,mini(sim.capacity,sim._market(sim.product))-sim.customers)
	var added := mini(room,target)
	var amount: int = reward.cash + (reward.get("fallback",0) if not added else 0)
	var notes := PackedStringArray()
	if points: notes.append("+%d project points"%points)
	elif reward.points: notes.append("Project points full")
	if added: notes.append("+%s %s"%[sim._count(added),sim.unit(added)])
	if amount: notes.append("+$%s"%sim._count(amount))
	return {"net":amount,"added":added,"points":points,"effect":" · ".join(notes)}

func _topic_reason(i: int, sim) -> String:
	if _book.state!="active":
		return "Join a program first."
	if _book.attended[i]:
		return "Completed on day %d"%_book.attended[i]
	if _book.attended.count(sim.week)>=_book.current.sessions_per_day:
		return "Daily sessions complete."
	var reason := _busy_reason(sim)
	if reason:
		return reason
	if sim.clock.hours_left()<hours(i):
		return "This lesson won’t fit before bedtime."
	return ""

func _sessions() -> int:
	return _book.attended.size()-_book.attended.count(0)

# Count the sessions that cannot be deferred without missing Demo Day.
func _lessons_due(day: int) -> int:
	if _book.state!="active":
		return 0
	var daily: int = _book.current.sessions_per_day
	var needed: int = _book.current.demo.sessions-_sessions()
	return maxi(0,needed-(_days(day)-1)*daily)

# Notices only open the program screen. No money, equity or appointments
# change hands until the player explicitly makes a decision.
func notice(sim) -> String:
	if _book.state not in ["offer","active","closed"] or _busy_reason(sim):
		return ""
	var seen: Array = _book.notices
	if _book.state=="offer":
		return "" if "offer" in seen else "offer"
	if _book.state=="closed":
		return "missed" if "missed" not in seen and sim.week>=_book.album[0].day+_book.current.duration else ""
	if "ready" not in seen and not _demo_hint(sim):
		return "ready"
	if _days(sim.week)==1:
		return "" if "last_day" in seen else "last_day"
	if "mentor_due" not in seen and _lessons_due(sim.week)>0:
		return "mentor_due"
	return ""

func acknowledge(sim) -> bool:
	var key := notice(sim)
	if not key:
		return false
	_book.notices.append(key)
	if key=="ready" and _days(sim.week)==1 and "last_day" not in _book.notices:
		_book.notices.append("last_day")
	return true

func sleep_warning(sim) -> String:
	if _book.state not in ["offer","active"] or _busy_reason(sim):
		return ""
	if _book.state=="offer":
		return "The offer from %s expires tonight. Sleeping gives up your place."%_book.current.name if _days(sim.week)==1 else ""
	if _days(sim.week)==1:
		return "Demo Day ends tonight. If you sleep now, you’ll miss the presentation. The investment and equity stay in place."
	var due := _lessons_due(sim.week)
	if due>0 and due<=_book.current.sessions_per_day-_book.attended.count(sim.week):
		return "You need %d more mentor session%s today to qualify for Demo Day. Tomorrow will be too late."%[due,"s" if due!=1 else ""]
	return ""

func _demo_hint(sim) -> String:
	if _book.state!="active":
		return "Join a program first."
	var reason := _busy_reason(sim)
	if reason:
		return reason
	var demo: Dictionary = _book.current.demo
	var opens: int = _book.album[0].day+demo.earliest_day-1
	if sim.week<opens:
		return "Demo Day opens on day %d."%opens
	var left: int = demo.sessions-_sessions()
	if left>0:
		return "Complete %d more session%s before Demo Day."%[left,"s" if left!=1 else ""]
	if sim.product<demo.version:
		return "Launch v%d before Demo Day."%demo.version
	if sim.customers<demo.customers:
		return "Reach %s paying customer%s before Demo Day."%[sim._count(demo.customers),"s" if demo.customers!=1 else ""]
	if sim.rating<demo.score:
		return "Ship with a score of at least %d."%demo.score
	return ""

func _demo_goal(demo: Dictionary) -> String:
	var goals := PackedStringArray()
	if demo.earliest_day>1: goals.append("Program day %d"%demo.earliest_day)
	if demo.sessions: goals.append("%d session%s"%[demo.sessions,"s" if demo.sessions!=1 else ""])
	if demo.version: goals.append("v%d"%demo.version)
	if demo.customers: goals.append("%d paying customer%s"%[demo.customers,"s" if demo.customers!=1 else ""])
	if demo.score: goals.append("%d+ score"%demo.score)
	return " · ".join(goals) if goals else "No minimum targets"

func _demo_reward(demo: Dictionary, sim) -> String:
	var benefits := PackedStringArray()
	if demo.introduction:
		benefits.append("%s introduction"%Funding.STAGES[0])
		if demo.bonus:
			benefits.append("+%d review score"%demo.bonus)
	var effect: String = _reward({"cash":demo.cash,"points":demo.points},sim).effect
	if effect:
		benefits.append(effect)
	return " · ".join(benefits) if benefits else "Graduate from the cohort"

func _catalog_entry(rules: Dictionary, i: int) -> Dictionary:
	var item: Dictionary = rules.programs[i]
	var plan: Array = item.get("topics",rules.topics)
	return Rules.program(item,i,plan.size(),rules.programs.size()==4)

func _row(item: Dictionary, i: int, facts: Dictionary, sim) -> Dictionary:
	var row := item.duplicate(true)
	row.merge({
		"id":i, "criteria":_criteria(item), "qualified":_review(item,facts).is_empty(),
		"blocked":_application(item,facts,sim),"demo_goal":_demo_goal(item.demo),"demo_reward":_demo_reward(item.demo,sim),
	})
	return row

func info(sim) -> Dictionary:
	var rules := Config.section("programs")
	var signed: bool = _book.state in SIGNED
	var programs := []
	var topics := []
	var facts := _facts(sim)
	var current := {}
	if busy or signed:
		current = _row(_book.current,_book.index,facts,sim)
	for i in rules.programs.size():
		var row := _row(_catalog_entry(rules,i),i,facts,sim)
		programs.append(current if current and i==_book.index else row)
	var plan: Array = _book.topics if current else Rules.topics(rules.topics)
	for i in plan.size():
		var topic: Dictionary = plan[i].duplicate(true)
		var effect: String = _reward(topic.reward,sim).effect
		topic.merge({"id":i,"done":_book.state in SIGNED and _book.attended[i]>0,
			"blocked":_topic_reason(i,sim),"effect":effect if effect else "Lesson credit"})
		topics.append(topic)
	var offer: bool = _book.state=="offer" and not _busy_reason(sim)
	var reason := _eligibility(current,facts) if offer else ""
	var hint := _demo_hint(sim)
	return {
		"state":_book.state, "index":_book.index, "programs":programs, "days":_days(sim.week),
		"news":reason if reason else news, "current":current, "sessions":_sessions(), "due_today":_lessons_due(sim.week),
		"topics":topics,"mentor_today":sim.week in _book.attended,"sessions_today":_book.attended.count(sim.week),
		"photo":_book.album[0].duplicate(true) if signed else {}, "album":album,
		"can_accept":offer and not reason, "can_decline":offer, "can_demo":not hint, "demo_hint":hint,
		"after":100.0-current.equity if _book.state=="offer" else sim.funding.founder,
	}

func _admit(sim) -> bool:
	var terms: Dictionary = _book.current
	if not sim.funding.sign_program(terms.cash,terms.equity):
		return false
	var staff := []
	for person in sim.work_info().staff:
		staff.append({"id":person.id,"name":person.name,"role":person.role,"look":person.get("look",person.id%4)})
	_book.album.push_front({"founder":sim.founder,"company":sim.name,"program":terms.name,
		"color":terms.color,"badge":terms.badge,"staff":staff,"day":sim.week,"venture":sim.career_info().venture})
	if _book.album.size()>ALBUM_LIMIT:
		_book.album.pop_back()
	sim.cash += terms.cash
	_book.state = "active"
	_book.news = "%s invested $%s for %d%%. Demo Day targets · %s."%[terms.name,sim._count(terms.cash),terms.equity,_demo_goal(terms.demo)]
	return true

func _graduate(sim) -> bool:
	if _demo_hint(sim):
		return false
	var demo: Dictionary = _book.current.demo
	if demo.introduction and not sim.funding.introduction(sim.metrics(),demo.bonus):
		return false
	var result := _reward({"cash":demo.cash,"points":demo.points},sim)
	sim.points += result.points
	sim.cash += result.net
	_book.state = "graduated"
	_book.news = "Graduated from %s."%_book.current.name
	if demo.introduction:
		_book.news += " Check Investors for your %s introduction."%Funding.STAGES[0]
	if result.effect:
		_book.news += " "+result.effect
	return true

func _apply(i: int, sim) -> bool:
	var rules := Config.section("programs")
	if i<0 or i>=rules.programs.size():
		return false
	var terms := _catalog_entry(rules,i)
	if _application(terms,_facts(sim),sim):
		return false
	_book.index = i
	_book.current = terms
	_book.topics = Rules.topics(rules.programs[i].get("topics",rules.topics))
	_book.attended.resize(_book.topics.size())
	_book.attended.fill(0)
	_book.applied = sim.week
	_book.notices.clear()
	_book.state = "pending"
	_book.news = "%s will check the latest numbers on day %d."%[terms.name,sim.week+terms.review]
	return true

func act(id: String, sim) -> bool:
	if _busy_reason(sim):
		return false
	match id:
		"accept":
			return _book.state=="offer" and not _eligibility(_book.current,_facts(sim)) and _admit(sim)
		"decline":
			if _book.state!="offer":
				return false
			_book.state = "declined"
			_book.news = "Declined the offer. You kept all your shares."
			return true
		"demo": return _graduate(sim)
	var index := id.get_slice("_",1).to_int()
	if id=="apply_%d"%index:
		return _apply(index,sim)
	if id!="mentor_%d"%index or index<0 or index>=_book.topics.size() or _topic_reason(index,sim):
		return false
	sim._start_task("mentor",hours(index))
	sim.task.topic = index
	_book.news = "Office hours · "+title(index)
	return true

func title(topic: int) -> String:
	return _book.topics[topic].title

func hours(topic: Variant) -> int:
	if not Rules.number(topic,0,_book.topics.size()-1):
		return 1
	return _book.topics[int(topic)].hours

func mentor(topic: int) -> Dictionary:
	var guest: Dictionary = _book.topics[topic].mentor.duplicate()
	guest.look = guest.id
	return guest

func finish(sim) -> Dictionary:
	var i: int = sim.task.topic
	var plan := _reward(_book.topics[i].reward,sim)
	_book.attended[i] = sim.week
	_book.news = title(i)
	if plan.effect:
		_book.news += " · "+plan.effect
	_book.news += ". "+_book.topics[i].lesson
	return plan

func close() -> void:
	if busy:
		_book.state = "closed" if _book.state=="active" else "expired"
		_book.news = "The program ended when the company changed hands, listed or closed."

func pivot() -> void:
	if _book.state in ["pending","offer"]:
		_book.state = "declined"
		_book.news = "The pivot withdrew your previous application. Apply with the new project."

func advance(sim) -> void:
	if sim.cash<=0:
		close()
		return
	if not busy or _days(sim.week)>0:
		return
	match _book.state:
		"pending":
			var reason := _review(_book.current,_facts(sim))
			if reason:
				_book.state = "rejected"
				_book.news = ("Application declined. "+reason).left(4096)
			else:
				_book.state = "offer"
				_book.news = "%s offered you a place. Decide by the end of day %d."%[_book.current.name,sim.week+_book.current.offer_days-1]
		"offer":
			_book.state = "expired"
			_book.news = "The offer expired. You kept your shares and can apply again."
		"active":
			_book.state = "closed"
			_book.news = "The cohort ended before your demo. You keep the funding and the program keeps its stake."

func to_dict() -> Dictionary:
	return _book.duplicate(true)

func valid_session(topic: Variant, day: int) -> bool:
	return _book.state=="active" and Rules.number(topic,0,_book.topics.size()-1) and not _book.attended[int(topic)] \
		and _book.attended.count(day)<_book.current.sessions_per_day

static func _valid_photo(photo: Variant, last: int, founder: String, fallback: int) -> bool:
	if not photo is Dictionary or not Rules.number(photo.get("venture"),1,last):
		return false
	photo.merge({"badge":fallback})
	if photo.size()!=8 or not Rules.number(photo.badge,0,15):
		return false
	if photo.get("founder")!=founder or not Rules.text(photo.get("program"),32) or not Rules.color(photo.get("color")):
		return false
	if not photo.get("company") is String or photo.company.is_empty() or photo.company.length()>64:
		return false
	if not Rules.number(photo.get("day"),2,9007199254740991) or not photo.get("staff") is Array or photo.staff.size()>4:
		return false
	var seen := []
	for p in photo.staff:
		if not p is Dictionary or not Rules.number(p.get("id"),0,15) or int(p.id) in seen:
			return false
		if not Rules.text(p.get("name"),18) or not Rules.text(p.get("role"),18):
			return false
		p.merge({"look":p.id})
		if p.size()!=4 or not Rules.number(p.look,0,3):
			return false
		p.id = int(p.id)
		p.look = int(p.look)
		seen.append(p.id)
	return true

# A signed cohort, its photo and the investment in the cap table must agree.
# Never infer a cash transfer from a save or the currently installed pack.
func restore(data: Variant, company: Dictionary) -> bool:
	if not data is Dictionary:
		return false
	# Earlier saves have no record of alerts the player has seen.
	data = data.merged({"notices":[]})
	if data.size()!=_book.size() or not data.has_all(_book.keys()):
		return false
	if not data.notices is Array or data.notices.size()>NOTICES.size():
		return false
	for key in data.notices:
		if key not in NOTICES or data.notices.count(key)!=1:
			return false
	if data.state not in RETRY+SIGNED+["pending","offer"] or not data.news is String or data.news.length()>4096:
		return false
	var day := int(company.week)
	var venture := int(company.get("career",{}).get("venture",1))
	var signed: bool = data.state in SIGNED
	if signed!=company.funding.has("program") or not data.album is Array or data.album.size()>ALBUM_LIMIT:
		return false
	var last := venture-int(not signed)
	var book: Dictionary = data.duplicate(true)
	if not book.attended is Array or book.attended.size()>Rules.TOPIC_LIMIT:
		return false
	if data.state=="ready":
		if not Rules.number(data.applied,0,0) or not Rules.number(data.index,-1,-1) or data.current!={} or data.topics!=[]:
			return false
	else:
		if not Rules.number(data.index,0,Rules.PROGRAM_LIMIT-1) or not Rules.number(data.applied,1,day):
			return false
		book.topics = Rules.topics(book.topics)
		if not book.topics or book.topics.size()!=book.attended.size():
			return false
		book.current = Rules.program(data.current,int(data.index),book.topics.size(),true)
		if not book.current:
			return false
	book.applied = int(book.applied)
	book.index = int(book.index)
	for photo in book.album:
		var fallback: int = book.current.badge if signed and last==venture else 0
		if not _valid_photo(photo,last,company.founder,fallback):
			return false
		last = int(photo.venture)-1
		photo.venture = int(photo.venture)
		photo.day = int(photo.day)
		photo.badge = int(photo.badge)
	var decision: int = book.applied+int(book.current.get("review",0))
	var start := 0
	var end := 0
	if signed:
		if not book.album or book.album[0].venture!=venture:
			return false
		var photo: Dictionary = book.album[0]
		var grant: Dictionary = company.funding.program
		start = photo.day
		end = start+book.current.duration
		if start<decision or start>=decision+book.current.offer_days or start>day or photo.company!=company.name:
			return false
		if photo.program!=book.current.name or photo.color!=book.current.color or photo.badge!=book.current.badge:
			return false
		if book.current.solo and photo.staff:
			return false
		if grant.day!=start or grant.cash!=book.current.cash or grant.equity!=book.current.equity:
			return false
	var attended := []
	for i in book.attended.size():
		if not Rules.number(book.attended[i],0,day):
			return false
		var session := int(book.attended[i])
		if session:
			if not signed or session<start or session>=end or attended.count(session)>=book.current.sessions_per_day:
				return false
			attended.append(session)
		book.attended[i] = session
	if book.state in ["pending","offer","active"]:
		if company.funding.state!="ready" or company.funding.deals or company.status in ["sold","lost"]:
			return false
		if book.state=="pending" and day>=decision:
			return false
		if book.state=="offer" and (day<decision or day>=decision+book.current.offer_days):
			return false
		if book.state=="active" and day>=end:
			return false
	if book.state=="graduated" and (attended.size()<book.current.demo.sessions or day<start+book.current.demo.earliest_day-1):
		return false
	if company.funding.has("intro_bonus") and (book.state!="graduated" or company.funding.intro_bonus!=book.current.demo.bonus):
		return false
	_book = book
	return true
