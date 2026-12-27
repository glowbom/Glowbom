extends RefCounted
## One pre-angel accelerator per company. Applications lock the terms and
## curriculum. Only admission photos persist when the founder starts over.
const Config := preload("res://custom_config.gd")
const OFFER_DAYS := 2
const ALBUM_LIMIT := 12
const SIGNED := ["active","graduated","closed"]
const RETRY := ["ready","rejected","declined","expired"]
const CRITERIA := [
	"Ship v2, reach 25 paying customers and score 80 or higher.",
	"Launch a game, highlights, fleet or fire watch app. Reach two paying customers and score 65 or higher.",
	"Ship a 75+ release, hire an engineer or have a prior investor return.",
	"Stay solo through admission. Assign an AI job or launch your first release.",
]
var _book := {
	"state":"ready", "index":-1, "applied":0, "current":{}, "topics":[],
	"news":"", "attended":[0,0,0], "album":[],
}

var busy: bool:
	get: return _book.state in ["pending","offer","active"]
var news: String:
	get: return _book.news
var album: Array:
	get: return _book.album.duplicate(true)

func carry_album(previous) -> void:
	_book.album = previous.album

static func _number(value: Variant, low: int, high: int) -> bool:
	return (value is float or value is int) and value>=low and value<=high and int(value)==value

static func _text(value: Variant, limit: int) -> bool:
	return value is String and not value.is_empty() and value.length()<=limit \
		and value.strip_edges()==value and value.strip_escapes()==value

static func _color(value: Variant) -> bool:
	return value is String and value.length()==7 and value.begins_with("#") and value.substr(1).is_valid_html_color()

static func _valid_program(item: Variant) -> bool:
	return item is Dictionary and item.size()==7 and _text(item.get("name"),32) and _color(item.get("color")) \
		and _number(item.get("cash"),1000,20000) and _number(item.get("equity"),1,15) \
		and _number(item.get("review"),1,4) and _number(item.get("duration"),3,10) and _text(item.get("description"),130)

static func _valid_topics(topics: Variant) -> bool:
	if not topics is Array or topics.size()!=3:
		return false
	for topic in topics:
		if not topic is Dictionary or topic.size()!=2 or not _text(topic.get("title"),30) or not _text(topic.get("lesson"),160):
			return false
	return true

static func validate(data: Dictionary) -> String:
	if not data.get("programs") is Array or data.programs.size()!=4:
		return "Keep all four programs in programs.json."
	var names := []
	for item in data.programs:
		if not _valid_program(item) or item.name.to_lower() in names:
			return "Use unique program names, #RRGGBB colors and the term limits in PROGRAMS.txt."
		names.append(item.name.to_lower())
	if not _valid_topics(data.get("topics")):
		return "Include three office hours topics with a title of 1–30 and lesson of 1–160 characters."
	return ""

func _terms(item: Dictionary) -> Dictionary:
	var terms := item.duplicate()
	for key in ["cash","equity","review","duration"]:
		terms[key] = int(terms[key])
	return terms

func _days(day: int) -> int:
	match _book.state:
		"pending": return _book.applied+_book.current.review-day
		"offer": return _book.applied+_book.current.review+OFFER_DAYS-day
		"active": return _book.album[0].day+_book.current.duration-day
		_: return 0

func _busy_reason(sim) -> String:
	if sim.status!="playing" or sim.career.is_public:
		return "Only active private companies can participate."
	if sim.task or sim._has_story() or sim.clock.elapsed>sim.clock.BEDTIME:
		return "Finish your current task or decision first."
	return ""

func _eligibility(i: int, sim) -> String:
	if i==1 and sim.track not in ["ping","clips","robots","orbit"]:
		return "Choose a supported game, entertainment or technology project."
	if i==3 and sim.work_info().staff:
		return "This fellowship is for solo founders with no employees."
	return ""

func _review(i: int, sim) -> String:
	var reason := _eligibility(i,sim)
	if reason:
		return reason
	match i:
		0:
			if sim.product<2 or sim.customers<25 or sim.rating<80:
				return CRITERIA[i]
		1:
			if not sim.product or sim.customers<2 or sim.rating<65:
				return CRITERIA[i]
		2:
			if not sim.funding.repeat_founder and sim.rating<75 and sim.jobs[3]=="vacant" \
					and sim.jobs[4]=="vacant" and not sim.work_info().candidates[0].hired:
				return CRITERIA[i]
		3:
			if not sim.product and sim.jobs.count("idle")+sim.jobs.count("vacant")==sim.jobs.size():
				return "Open Agents and assign a job before review, or ship your first release."
	return ""

func _application(i: int, sim) -> String:
	var reason := _busy_reason(sim)
	if reason:
		return reason
	if _book.state in SIGNED:
		return "One accelerator per venture."
	if busy:
		return "An application is already open."
	if sim.funding.rounds:
		return "Apply before the first angel round."
	if sim.funding.state!="ready":
		return "Wait for angel fundraising to reopen."
	return _eligibility(i,sim)

func _lesson(i: int, sim) -> Dictionary:
	var amount := 0
	var points := 0
	var added := 0
	var effect := ""
	match i:
		0:
			points = mini(5,sim.MAX_POINTS-sim.points)
			effect = "+%d project points"%points if points else "Project points full"
		1:
			var room := maxi(0,mini(sim.capacity,sim._market(sim.product))-sim.customers)
			added = mini(room,maxi(2,ceili(sim.customers*.10)))
			if added:
				effect = "+%s %s"%[sim._count(added),sim.unit(added)]
			else:
				amount = 160
				effect = "+$160 research fee"
		2:
			amount = 400
			effect = "+$400 vendor rebate"
	return {"net":amount,"added":added,"points":points,"effect":effect}

func _topic_reason(i: int, sim) -> String:
	if _book.state!="active":
		return "Join a program first."
	if _book.attended[i]:
		return "Completed on day %d"%_book.attended[i]
	if sim.week in _book.attended:
		return "One session per day."
	var reason := _busy_reason(sim)
	return reason if reason else sim.clock.schedule_error("mentor")

func _demo_hint(sim) -> String:
	if _book.state!="active":
		return "Join a program first."
	var reason := _busy_reason(sim)
	if reason:
		return reason
	if _book.attended.count(0)>1:
		return "Complete two different sessions before Demo Day."
	if not sim.product or not sim.customers:
		return "Launch and sign a paying customer before Demo Day."
	return ""

func info(sim) -> Dictionary:
	var rules := Config.section("programs")
	var signed: bool = _book.state in SIGNED
	var programs := []
	var topics := []
	var current := {}
	for i in rules.programs.size():
		var row := _terms(_book.current if _book.index==i and (busy or signed) else rules.programs[i])
		row.merge({"id":i,"criteria":CRITERIA[i],"blocked":_application(i,sim)})
		row.qualified = _review(i,sim).is_empty()
		programs.append(row)
		if _book.index==i:
			current = row
	var plan: Array = _book.topics if busy or signed else rules.topics
	for i in plan.size():
		var topic: Dictionary = plan[i].duplicate()
		topic.merge({"id":i,"done":_book.attended[i]>0,"blocked":_topic_reason(i,sim),"effect":_lesson(i,sim).effect})
		topics.append(topic)
	var offer: bool = _book.state=="offer" and not _busy_reason(sim)
	var reason := _eligibility(_book.index,sim) if offer else ""
	var hint := _demo_hint(sim)
	return {
		"state":_book.state, "index":_book.index, "programs":programs, "days":_days(sim.week),
		"news":reason if reason else news, "current":current, "sessions":3-_book.attended.count(0),
		"topics":topics,"mentor_today":sim.week in _book.attended,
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
		staff.append({"id":person.id,"name":person.name,"role":person.role})
	_book.album.push_front({"founder":sim.founder,"company":sim.name,"program":terms.name,
		"color":terms.color,"badge":_book.index,"staff":staff,"day":sim.week,"venture":sim.career_info().venture})
	if _book.album.size()>ALBUM_LIMIT:
		_book.album.pop_back()
	sim.cash += terms.cash
	_book.state = "active"
	_book.news = "%s invested $%s for %d%%. Attend two sessions and launch before Demo Day."%[terms.name,sim._count(terms.cash),terms.equity]
	return true

func act(id: String, sim) -> bool:
	if _busy_reason(sim):
		return false
	match id:
		"accept":
			return _book.state=="offer" and not _eligibility(_book.index,sim) and _admit(sim)
		"decline":
			if _book.state!="offer":
				return false
			_book.state = "declined"
			_book.news = "Declined the offer. You kept all your shares."
		"demo":
			if _demo_hint(sim) or not sim.funding.introduction(sim.metrics()):
				return false
			_book.state = "graduated"
			_book.news = "Graduated from %s and earned an angel introduction. Check Investors for updates."%_book.current.name
		"apply_0","apply_1","apply_2","apply_3":
			var i := id.right(1).to_int()
			if _application(i,sim):
				return false
			var rules := Config.section("programs")
			_book.index = i
			_book.current = _terms(rules.programs[i])
			_book.topics = rules.topics.duplicate(true)
			_book.applied = sim.week
			_book.state = "pending"
			_book.news = "%s will check the latest numbers on day %d."%[_book.current.name,sim.week+_book.current.review]
		"mentor_0","mentor_1","mentor_2":
			var i := id.right(1).to_int()
			if _topic_reason(i,sim):
				return false
			sim._start_task("mentor")
			sim.task.topic = i
			_book.news = "Office hours · "+title(i)
		_: return false
	return true

func title(topic: int) -> String:
	return _book.topics[topic].title

func finish(sim) -> Dictionary:
	var i: int = sim.task.topic
	var plan := _lesson(i,sim)
	_book.attended[i] = sim.week
	_book.news = "%s · %s. %s"%[title(i),plan.effect,_book.topics[i].lesson]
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
			var reason := _review(_book.index,sim)
			if reason:
				_book.state = "rejected"
				_book.news = "Application declined. "+reason
			else:
				_book.state = "offer"
				_book.news = "%s offered you a place. Decide by the end of day %d."%[_book.current.name,sim.week+OFFER_DAYS-1]
		"offer":
			_book.state = "expired"
			_book.news = "The offer expired. You kept your shares and can apply again."
		"active":
			_book.state = "closed"
			_book.news = "The cohort ended before your demo. You keep the funding and the program keeps its stake."

func to_dict() -> Dictionary:
	return _book.duplicate(true)

func valid_session(topic: Variant, day: int) -> bool:
	return _book.state=="active" and _number(topic,0,2) and not _book.attended[int(topic)] and day not in _book.attended

static func _valid_photo(photo: Variant, last: int, founder: String) -> bool:
	if not photo is Dictionary or photo.size()!=8 or not _number(photo.get("venture"),1,last):
		return false
	if not _number(photo.get("badge"),0,3):
		return false
	if photo.get("founder")!=founder or not _text(photo.get("program"),32) or not _color(photo.get("color")):
		return false
	if not photo.get("company") is String or photo.company.is_empty() or photo.company.length()>64:
		return false
	if not _number(photo.get("day"),2,9007199254740991) or not photo.get("staff") is Array or photo.staff.size()>4:
		return false
	var seen := []
	for p in photo.staff:
		if not p is Dictionary or p.size()!=3 or not _number(p.get("id"),0,3) or int(p.id) in seen:
			return false
		if not _text(p.get("name"),18) or not _text(p.get("role"),18):
			return false
		seen.append(int(p.id))
	return true

# A signed cohort, its photo and the investment in the cap table must agree.
# Never infer a cash transfer from a save or the currently installed pack.
func restore(data: Variant, company: Dictionary) -> bool:
	if not data is Dictionary or data.size()!=_book.size() or not data.has_all(_book.keys()):
		return false
	if data.state not in RETRY+SIGNED+["pending","offer"] or not data.news is String or data.news.length()>256:
		return false
	var day := int(company.week)
	var venture := int(company.get("career",{}).get("venture",1))
	var signed: bool = data.state in SIGNED
	if signed!=company.funding.has("program") or not data.album is Array or data.album.size()>ALBUM_LIMIT:
		return false
	var last := venture-int(not signed)
	var book: Dictionary = data.duplicate(true)
	for photo in book.album:
		if not _valid_photo(photo,last,company.founder):
			return false
		last = int(photo.venture)-1
		photo.venture = int(photo.venture)
		photo.day = int(photo.day)
		photo.badge = int(photo.badge)
		for member in photo.staff:
			member.id = int(member.id)
	if not book.attended is Array or book.attended.size()!=3:
		return false
	if data.state=="ready":
		if not _number(data.applied,0,0) or not _number(data.index,-1,-1) or data.current!={} or data.topics!=[]:
			return false
	else:
		if not _valid_program(data.current) or not _valid_topics(data.topics):
			return false
		if not _number(data.index,0,3) or not _number(data.applied,1,day):
			return false
		book.current = _terms(book.current)
	book.applied = int(book.applied)
	book.index = int(book.index)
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
		if start<decision or start>=decision+OFFER_DAYS or start>day or photo.company!=company.name:
			return false
		if photo.program!=book.current.name or photo.color!=book.current.color or photo.badge!=book.index:
			return false
		if book.index==3 and photo.staff:
			return false
		if grant.day!=start or grant.cash!=book.current.cash or grant.equity!=book.current.equity:
			return false
	var attended := []
	for i in 3:
		if not _number(book.attended[i],0,day):
			return false
		var session := int(book.attended[i])
		if session:
			if not signed or session<start or session>=end or session in attended:
				return false
			attended.append(session)
		book.attended[i] = session
	if book.state in ["pending","offer","active"]:
		if company.funding.state!="ready" or company.funding.deals or company.status in ["sold","lost"]:
			return false
		if book.state=="pending" and day>=decision:
			return false
		if book.state=="offer" and (day<decision or day>=decision+OFFER_DAYS):
			return false
		if book.state=="active" and day>=end:
			return false
	if book.state=="graduated" and attended.size()<2:
		return false
	_book = book
	return true
