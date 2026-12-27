extends RefCounted
## Human contracts and the office belong to one company, across all its
## products. The AI roster and its overnight jobs live separately in Company.
const Config := preload("res://custom_config.gd")
var city := "sf"
const MAX_COST_PCT := 200
# Same order as the four entries in the daily work summary.
const SPECIALTIES := ["engineering","growth","design","success"]
const SPECIALTY_LIMITS := [10,100,25,1000]
const POLICIES := ["remote", "hybrid", "office"]
const ROLES := ["engineering","sales","design","consulting"]
const SKILLS := ["engineering","design","growth","success"]
const MEETINGS := [{"points":4},{"customers":2,"growth":10,"fallback":160},{"cash":125,"points":2},{"cash":240}]
const REWARDS := {"points":10,"customers":10000,"growth":100,"cash":100000,"fallback":100000}
var rules: Dictionary:
	get: return Config.section("workplace")
const DUTIES := ["+%d project points/day", "+%d%% customers/day", "+%d points to 7-day retention", "+$%d/day in client fees"]
const OUTPUT := [[4,6], [10,18], [4,8], [145,220]]

# Positive salaries are active. Negative ones are final pay for a departure.
# Save financial commitments separately from the pack's mutable catalog.
var _book := {
	"contracts":[0,0,0,0], "policy":"remote", "venue":"home", "brand":0,
	"rate":0, "capacity":5, "booked":0, "met":false, "news":"",
	"sessions":0, "roster":{}, "brand_name":"", "lunch":"",
	"transport":"", "next_transport":"", "travel_pov":false,
}

static func _number(value: Variant, low: int, high: int) -> bool:
	return (value is float or value is int) and value>=low and value<=high and int(value)==value

static func _text(value: Variant, limit := 18) -> bool:
	return value is String and not value.is_empty() and value.length()<=limit and value.strip_edges()==value and value.strip_escapes()==value

static func _skills_valid(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key in value:
		if key not in SKILLS or not _number(value[key],0,100):
			return false
	return true

static func _portrait_valid(path: Variant) -> bool:
	return path is String and (path.is_empty() or (_text(path,107) and path=="images/"+path.get_file() \
		and path.get_extension().to_lower() in ["png","jpg","jpeg"]))

static func _candidate(entry: Dictionary) -> bool:
	for field in entry:
		if field not in ["name","role","fee","salary","preference","agenda","look","duty","output","meeting","portrait","skills"]:
			return false
	if not _skills_valid(entry.get("skills",{})) or not _portrait_valid(entry.get("portrait","")):
		return false
	if not _text(entry.get("name")) or not _text(entry.get("role")) or entry.get("preference") not in POLICIES or not _number(entry.get("fee"),1,5000) or not _number(entry.get("salary"),1,500):
		return false
	if not _text(entry.get("agenda","Work"),48) or not _number(entry.get("look",0),0,3) or entry.get("duty","sales") not in ROLES:
		return false
	if entry.has("output"):
		if not entry.output is Array or entry.output.size()!=2:
			return false
		for n in entry.output:
			if not _number(n,0,100000 if entry.get("duty")=="consulting" else 100):
				return false
	if not entry.get("meeting",{}) is Dictionary:
		return false
	for key in entry.get("meeting",{}):
		if key not in REWARDS or not _number(entry.meeting[key],0,REWARDS[key]):
			return false
	return true

static func _cycle(data: Dictionary) -> bool:
	if not _number(data.get("cycle_days"),1,14) or not data.get("hybrid_days") is Array or not data.hybrid_days:
		return false
	var days := []
	for d in data.hybrid_days:
		if not _number(d,1,int(data.cycle_days)) or d in days:
			return false
		days.append(d)
	return true

static func validate(data: Dictionary, images := {}) -> String:
	var hq: Dictionary = data.headquarters
	if not _number(hq.min_people,0,4) or not _number(hq.setup,0,100000) or not _number(hq.rent,0,400) or not _number(hq.points,0,10):
		return "Use 0–4 hires, setup up to 100000, rent up to 400 and 0–10 points in workplace.headquarters."
	if not _portrait_valid(hq.logo) or (hq.logo and not images.has(hq.logo)):
		return "Include your headquarters logo as a PNG or JPEG in images/."
	if not _number(data.get("office_limit"),1,preload("res://locations.gd").IDS.size()):
		return "Use a workplace.office_limit of 1 to 9 locations."
	for region in data.regions.values():
		if not _text(region.short,16) or not is_finite(region.lat) or not is_finite(region.lon) or absf(region.lat)>90. or absf(region.lon)>180.:
			return "Check the map label, latitude and longitude in workplace.regions."
		if region.skill not in SKILLS or not _number(region.bonus,0,25) or region.names.size()>16 or region.portraits.size()>16:
			return "Use a skill, bonus of 0–25 and up to 16 names and portraits in each region."
		if not _number(region.get("cost_pct"),50,MAX_COST_PCT):
			return "Use a regional cost_pct of 50 to 200 for rent."
		var maximum: int = SPECIALTY_LIMITS[SPECIALTIES.find(region.skill)]
		if not _number(region.get("office_effect"),0,maximum):
			return "Use an office_effect of 0 to %d for %s."%[maximum,region.short]
		var locals := []
		for person in region.names:
			if not _text(person) or person.to_lower() in locals:
				return "Use distinct names of 1–18 characters for each region."
			locals.append(person.to_lower())
		for path in region.portraits:
			if not _portrait_valid(path) or (path and not images.has(path)):
				return "Include each regional portrait as a PNG or JPEG in images/."
	if not _cycle(data) or not _number(data.get("meetings_per_day"),1,12) or not _number(data.get("max_hires"),1,4) or not _number(data.get("in_person_points"),0,10):
		return "Check the hybrid schedule, meeting limits and team size in WORKPLACE.txt."
	if data.get("default_policy") not in POLICIES:
		return "Use remote, hybrid or office for workplace.default_policy."
	for key in ["brands","candidates"]:
		var count := 12 if key=="brands" else 16
		if not data.get(key) is Array or not data[key] or data[key].size()>count:
			return "Include 1 to %d entries in workplace.%s."%[count,key]
		var names := []
		for entry in data[key]:
			if not entry is Dictionary or not _text(entry.get("name")) or entry.name.to_lower() in names:
				return "Use unique names of 1–18 characters in workplace."+key+"."
			names.append(entry.name.to_lower())
			if key=="brands":
				if entry.size()!=4 or not _number(entry.get("desk"),1,80) or not _number(entry.get("suite"),1,400) or not _number(entry.get("capacity"),2,5):
					return "Use a desk rate of 1–80, a suite rate of 1–400 and 2–5 seats in workplace.brands."
			elif entry.has("agenda") and not _text(entry.agenda,48):
				return "Use 1–48 characters on one line for each meeting agenda."
			elif not _skills_valid(entry.get("skills",{})):
				return "Check %s’s skills. Use whole numbers from 0 to 100 for engineering, design, growth and success."%entry.name
			elif not _portrait_valid(entry.get("portrait","")) or (entry.get("portrait","") and not images.has(entry.portrait)):
				return "Include %s’s portrait as a PNG or JPEG in images/ or leave portrait empty."%entry.name
			elif not _candidate(entry):
				return "Check every candidate’s role, preference, fee and salary in WORKPLACE.txt."
	return ""

func _office(policy: String, day: int) -> bool:
	return policy=="office" or (policy=="hybrid" and rules.hybrid_days.any(func(d): return int(d)==(day-1)%int(rules.cycle_days)+1))

func office_day(day: int) -> bool:
	return _office(_book.policy,day)

func transport() -> String:
	return _book.transport if _book.transport else Config.section("office").journey.transport

func first_person() -> bool:
	return _book.travel_pov

func set_first_person(enabled: bool) -> void:
	_book.travel_pov = enabled

func _departed(sim) -> bool:
	return office_day(sim.week) and sim.journey().get("key","")!="wake"

func lunch_place() -> String:
	return _book.lunch if _book.lunch else Config.section("office").journey.lunch

func office_name() -> String:
	return _brand(_book)

func _salary(id: int) -> int:
	return _book.contracts[id] if id<_book.contracts.size() else 0

func _person(id: int) -> Dictionary:
	if id<rules.candidates.size():
		var region: Dictionary = rules.regions[city]
		var person: Dictionary = rules.candidates[id].duplicate()
		if id<region.names.size():
			person.name = region.names[id]
		if id<region.portraits.size():
			person.portrait = region.portraits[id]
		return person
	return _book.roster.get(str(id),Config.defaults("workplace").candidates[id%4])

func _role(id: int) -> int:
	return ROLES.find(_person(id).get("duty",ROLES[id%4]))

# Each duty inherits the corresponding starter profile when a pack leaves
# out some or all ratings. Keep returned values independent of pack data.
func person_skills(id: int) -> Dictionary:
	var base: Dictionary = Config.defaults("workplace").candidates[_role(id)].skills
	var supplied: Dictionary = _person(id).get("skills",{})
	var ratings := {}
	for key in SKILLS:
		ratings[key] = int(supplied.get(key,base[key]))
	var region: Dictionary = rules.regions[city]
	ratings[region.skill] = mini(100,ratings[region.skill]+int(region.bonus))
	return ratings

func skills(extra_id := -1) -> Dictionary:
	var total := {"engineering":0,"design":0,"growth":0,"success":0}
	for i in _ids():
		if _salary(i)>0 or i==extra_id:
			var ratings := person_skills(i)
			for key in SKILLS:
				total[key] += ratings[key]
	return total

func _ids() -> Array:
	var ids := range(rules.candidates.size())
	for i in range(ids.size(),_book.contracts.size()):
		if _salary(i)>0:
			ids.append(i)
	return ids

func headcount() -> int:
	return _seats(_book)-1

func guests() -> Array:
	var people := []
	for id in _ids():
		if _salary(id)>0:
			var person := _person(id).duplicate()
			person.city = city
			person.place = rules.regions[city].short
			person.look = int(person.get("look",id%4))
			person.duty = ROLES[_role(id)]
			person.portrait = person.get("portrait","") if id<rules.candidates.size() else ""
			people.append(person)
	return people

func _seats(book: Dictionary) -> int:
	var count := 1
	for salary in book.contracts:
		count += int(salary>0)
	return count

func _price(book: Dictionary, day: int) -> int:
	if book.venue in ["private","hq"]:
		return book.rate
	return book.rate*_seats(book) if _office(book.policy,day) else 0

func _bill(book: Dictionary, day: int) -> Dictionary:
	var payroll := 0
	for salary in book.contracts:
		payroll += absi(salary)
	var rent := maxi(book.booked,_price(book,day))
	return {"payroll":payroll,"rent":rent,"total":payroll+rent}

func cost(day: int) -> int:
	return _bill(_book,day).total

# Set the rate on a new lease only. Existing leases retain their price
# even when the player applies a different pack or changes work policy.
static func rent_for(id: String, base: float) -> int:
	var region: Dictionary = Config.section("workplace").regions[id]
	return roundi(base*region.cost_pct/100.0)

func office_perk() -> String:
	var region: Dictionary = rules.regions[city]
	var n := int(region.office_effect)
	if not n:
		return ""
	match region.skill:
		"engineering": return "+%d project point%s"%[n,"" if n==1 else "s"]
		"growth": return "+%d%% customers"%n
		"design": return "+%d pp D7 retention"%n
		_: return "+$%d client fees"%n

func _move(book: Dictionary, venue: String, index: int) -> void:
	var brand: Dictionary = Config.section("workplace").brands[index]
	book.brand = index
	book.brand_name = brand.name if venue!="home" else ""
	book.venue = venue
	book.capacity = int(brand.capacity) if venue=="private" else 5
	book.rate = rent_for(city,brand.suite) if venue=="private" else (rent_for(city,brand.desk) if venue=="shared" else 0)
	if venue=="hq":
		book.brand_name = ""
		book.rate = rent_for(city,rules.headquarters.rent)
	if venue=="home":
		book.policy = "remote"
	elif book.policy=="remote":
		book.policy = "office"

func setup(policy: String, commute := "") -> bool:
	if commute not in ["","tram","car"] or policy not in POLICIES or _book.news or _book.policy!="remote":
		return false
	_book.policy = policy
	_book.transport = commute
	_move(_book,"home" if policy=="remote" else "shared",0)
	return true

func _output(id: int) -> int:
	var person := _person(id)
	var output: Array = person.get("output",OUTPUT[_role(id)])
	return int(output[int(person.preference==_book.policy)])

# Project once from the current product across all cities.
func add_output(totals: Array, day: int, launched: bool) -> void:
	if launched and headcount()>0 and office_day(day):
		var region: Dictionary = rules.regions[city]
		totals[SPECIALTIES.find(region.skill)] += int(region.office_effect)
	for i in _book.contracts.size():
		if _salary(i)>0:
			totals[_role(i)] += _output(i)

func summarize(sim, room: int, summary: Dictionary, totals: Array) -> Dictionary:
	var notes := PackedStringArray()
	summary.points = mini(totals[0],sim.MAX_POINTS-sim.points)
	summary.added = mini(ceili(sim.customers*totals[1]/100.),room)
	summary.retention = mini(100,totals[2]) if sim.product else 0
	summary.income = totals[3]
	if summary.points:
		notes.append("+%d pts"%summary.points)
	if summary.added:
		notes.append("+%s %s"%[sim._count(summary.added),sim.unit(summary.added)])
	if summary.retention:
		notes.append("+%d pp retention"%summary.retention)
	if summary.income:
		notes.append("+$%d fees"%summary.income)
	summary.people = " · ".join(notes)
	return summary

func advance() -> void:
	if _book.next_transport:
		_book.transport = _book.next_transport
		_book.next_transport = ""
	_book.met = false
	_book.sessions = 0
	_book.booked = 0
	_book.news = ""
	for i in _book.contracts.size():
		_book.contracts[i] = maxi(0,_book.contracts[i])
		if not _book.contracts[i]:
			_book.roster.erase(str(i))

func _session(id: int, in_person: bool, sim, saved := {}) -> Dictionary:
	var reward: Dictionary = saved.get("reward",_person(id).get("meeting",MEETINGS[_role(id)]))
	var cash := int(reward.get("cash",0))
	var points := int(reward.get("points",0))
	if in_person:
		points += int(saved.get("bonus",rules.in_person_points))
	var room := maxi(0,mini(sim.capacity,sim._market(sim.product))-sim.customers)
	var added := mini(room,maxi(int(reward.get("customers",0)),ceili(sim.customers*reward.get("growth",0)/100.)))
	if not added:
		cash += int(reward.get("fallback",0))
	points = mini(points,sim.MAX_POINTS-sim.points)
	var notes := PackedStringArray()
	if points:
		notes.append("+%d project point%s"%[points,"" if points==1 else "s"])
	if added:
		notes.append("+%s %s"%[sim._count(added),sim.unit(added)])
	if cash:
		notes.append("+$%d client fee"%cash)
	return {"net":cash,"added":added,"points":points,"effect":" · ".join(notes) if notes else "Project points full"}

func title(kind: String, id: int) -> String:
	var person := _person(id)
	return {"coffee":"Coffee · ","meet":"Meeting · ","call":"Call · "}[kind]+person.name

func finish(sim) -> Dictionary:
	var result := _session(sim.task.person,sim.task.id=="meet",sim,sim.task.get("session",{}))
	_book.sessions += 1
	_book.met = _book.sessions>=rules.meetings_per_day
	_book.news = sim.task_title()+" · "+result.effect
	result.title = _book.news
	return result

func _actions() -> Array:
	var actions := ["hq"]
	for policy in POLICIES:
		actions.append("policy_"+policy)
	for i in rules.brands.size():
		actions.append("shared_%d"%i)
		actions.append("private_%d"%i)
	for i in _ids():
		for verb in ["hire","fire","call","meet"]:
			if verb!="hire" or i<rules.candidates.size():
				actions.append("%s_%d"%[verb,i])
	return actions

func _blocked(sim, kind: String, i: int, book: Dictionary) -> String:
	if sim.status!="playing" or sim._has_story():
		return "Finish the current decision."
	if sim.task:
		return "Finish your task first."
	var start: int = sim.clock.STARTS[1]
	var close: int = sim.clock.STARTS[4]
	if sim.clock.elapsed>=close:
		return "The team is off until tomorrow."
	# Use the proposed venue, including leases created by a policy change.
	# Upgrading a staffed location never occupies a second office slot.
	if _book.venue=="home" and book.venue!="home" and sim.offices.open_count()>=sim.offices.limit():
		return "Office limit reached. Switch an existing office to Remote to free a slot."
	if kind=="policy" and book.policy==_book.policy:
		return "Current policy"
	if kind in ["private","shared"] and _book.venue==kind and _book.brand==i:
		return "Current workspace"
	if kind=="hq":
		if _book.venue=="hq":
			return "Current headquarters"
		var existing: String = sim.offices.headquarters()
		if existing:
			return "Leave your current HQ in "+rules.regions[existing].short+" first."
		if rules.headquarters.require_launch and not sim.product and not sim.parked.values().any(func(project): return project.product>0):
			return "Launch your first product to unlock HQ."
		if headcount()<rules.headquarters.min_people:
			return "Grow your local team to %d to unlock HQ."%rules.headquarters.min_people
	if kind=="hire" and _seats(book)>int(rules.max_hires)+1:
		return "Team limit reached."
	if kind=="hire" and _salary(i)!=0:
		return "Already hired" if _salary(i)>0 else "Available again tomorrow."
	if kind in ["fire","call","meet"] and _salary(i)<=0:
		return "Hire this person first."
	if _seats(book)>book.capacity:
		return "You need %d seats including yours."%_seats(book)
	if kind in ["call","meet"]:
		if sim.offices.sessions()>=rules.meetings_per_day:
			return "No more meetings today."
		var latest: int = close-60*sim.clock.hours(kind)
		if latest<start:
			return "The meeting is longer than the workday."
		if sim.clock.elapsed<start or sim.clock.elapsed>latest:
			return "Start between %02d:00 and %02d:00."%[7+start/60.,7+latest/60.]
		if _office(_book.policy,sim.week) and lunch_place()=="terrace" and sim.clock.elapsed<sim.clock.STARTS[3] \
				and sim.clock.elapsed+60*sim.clock.hours(kind)>sim.clock.STARTS[2]:
			return "Outside lunch overlaps this meeting. Try after lunch."
		if kind=="meet" and not _office(_book.policy,sim.week):
			return "In person on office days only."
		var plan := _session(i,kind=="meet",sim)
		if not (plan.points or plan.net or plan.added):
			return "Project points full."
	return ""

# Both UI quotes and commands use the same prospective ledger. Preserve
# today's highest booking even when moving home, changing brands or firing.
func _quote(id: String, sim) -> Dictionary:
	var book := _book.duplicate(true)
	while book.contracts.size()<rules.candidates.size():
		book.contracts.append(0)
	var day: int = sim.week
	book.booked = maxi(book.booked,_price(book,day))
	var kind := id.get_slice("_",0)
	var arg := id.get_slice("_",1)
	var i := arg.to_int()
	var fee := 0
	match kind:
		"policy":
			book.policy = arg
			if arg=="remote":
				_move(book,"home",0)
			elif book.venue=="home":
				_move(book,"shared",0)
		"private","shared": _move(book,kind,i)
		"hq":
			_move(book,"hq",0)
			fee = int(rules.headquarters.setup)
			book.news = "Opened HQ in %s · $%d setup"%[rules.regions[city].short,fee]
		"hire":
			var person := _person(i)
			book.roster[str(i)] = person.duplicate(true)
			book.contracts[i] = int(person.salary)
			fee = int(person.fee)
			book.news = "Hired %s · $%d paid"%[person.name,fee]
		"fire":
			book.contracts[i] = -absi(book.contracts[i])
			book.news = "Final salary due today for "+_person(i).name+"."
		"call","meet": book.news = title(kind,i)
	if kind in ["policy","private","shared"]:
		var where := "Home" if book.venue=="home" else _brand(book)
		book.news = where+" · "+book.policy.capitalize()+" policy"
	var reason := _blocked(sim,kind,i,book)
	var bill := _bill(book,day)
	var raised: bool = bill.total>cost(day)
	sim.offices.include_others(bill,self,day)
	if not reason and (fee or raised) and sim.cash<=fee+bill.total:
		reason = "Keep $%d for setup and today’s team costs."%(fee+bill.total+1) if kind=="hq" else "Keep $%d for hiring and today’s team costs."%(fee+bill.total+1)
	return {"book":book,"fee":fee,"bill":bill,"blocked":reason}

func _lunch_conflict(sim) -> bool:
	return sim.task.get("id") in ["call","meet"] and sim.task_end()>sim.clock.STARTS[2]

func act(id: String, sim) -> bool:
	if id in ["transport_car","transport_tram"]:
		if sim.status!="playing" or sim._has_story():
			return false
		# Keep the same vehicle for the entire round trip.
		var mode := id.get_slice("_",1)
		if _departed(sim):
			_book.next_transport = mode if mode!=transport() else ""
		else:
			_book.transport = mode
			_book.next_transport = ""
		return true
	if id in ["lunch_terrace","lunch_office"]:
		if sim.status!="playing" or sim._has_story() or not office_day(sim.week) or sim.clock.elapsed>=sim.clock.STARTS[2]:
			return false
		if id=="lunch_terrace" and _lunch_conflict(sim):
			return false
		_book.lunch = id.get_slice("_",1)
		_book.news = "Office lunches at "+(Config.section("office").journey.cafe.name if _book.lunch=="terrace" else "the team table")
		return true
	# Coffee is an in-person meeting. Use the same availability checks,
	# time limit, daily allowance and rewards as the office meeting.
	var coffee := id.begins_with("coffee_")
	if coffee:
		id = "meet_"+id.trim_prefix("coffee_")
	if id not in _actions():
		return false
	var quote := _quote(id,sim)
	if quote.blocked:
		return false
	_book = quote.book
	sim.cash -= quote.fee
	var kind := id.get_slice("_",0)
	if kind in ["call","meet"]:
		sim._start_task(kind)
		sim.task.person = id.get_slice("_",1).to_int()
		var i: int = sim.task.person
		sim.task.session = {"start":float(sim.clock.STARTS[1]),"close":float(sim.clock.STARTS[4]),
			"limit":rules.meetings_per_day,"on_site":_office(_book.policy,sim.week),
			"bonus":rules.in_person_points,"reward":_person(i).get("meeting",MEETINGS[_role(i)]).duplicate()}
		if coffee:
			sim.task.session.coffee = true
			_book.news = title("coffee",i)
	else:
		sim._record(_book.news,false)
	return true

func _brand(book: Dictionary) -> String:
	if book.venue=="hq":
		return "Headquarters"
	if book.brand<rules.brands.size():
		return rules.brands[book.brand].name
	return book.brand_name if book.brand_name else "Office"

func info(sim) -> Dictionary:
	var policy: String = _book.policy
	var schedule := "Home every day" if policy=="remote" else "Office every day"
	if policy=="hybrid":
		schedule = "Office days %s · Today %d/%d"%[", ".join(rules.hybrid_days.map(func(d): return str(int(d)))),(sim.week-1)%int(rules.cycle_days)+1,rules.cycle_days]
	var result := _bill(_book,sim.week)
	sim.offices.include_others(result,self,sim.week)
	result.merge({
		"city":city,"place":rules.regions[city].short,"headcount":sim.offices.headcount(),
		"policy":policy, "venue":_book.venue, "brand_index":_book.brand,
		"transport":_book.next_transport if _book.next_transport else transport(), "departed":_departed(sim),
		"brand":_brand(_book) if _book.venue!="home" else "Home",
		"at_office":_office(policy,sim.week), "lunch":lunch_place(), "lunch_conflict":_lunch_conflict(sim), "schedule":schedule, "met":sim.offices.sessions()>=rules.meetings_per_day,"sessions":sim.offices.sessions(),
		"staff":[], "candidates":[], "brands":[], "agents":sim.night_plan().agents,
		"hq":rules.headquarters.merged({"rent":rent_for(city,rules.headquarters.rent)},true),"rate":_book.rate,
		"quotes":{}, "blocked":{}, "news":_book.news,
	})
	for i in _ids():
		var person := _person(i).duplicate()
		person.look = int(person.get("look",i%4))
		# A removed slot must never pick up an unrelated photo with the
		# same filename in the replacement pack.
		person.portrait = person.get("portrait","") if i<rules.candidates.size() else ""
		person.skills = person_skills(i)
		person.impact = sim.skill_impact(i)
		person.duty = ROLES[_role(i)]
		if not person.has("agenda"):
			person.agenda = Config.defaults("workplace").candidates[_role(i)].agenda
		person.city = city
		person.id = i
		person.fee = int(person.fee)
		person.hired = _salary(i)>0
		person.salary = _book.contracts[i] if person.hired else int(person.salary)
		person.matching = person.preference==policy
		person.effect = DUTIES[_role(i)]%_output(i)
		person.meeting = _session(i,false,sim).effect
		person.in_person = _session(i,true,sim).effect
		result.candidates.append(person)
		if person.hired:
			result.staff.append(person)
	for i in rules.brands.size():
		var brand: Dictionary = rules.brands[i]
		var current: bool = i==_book.brand
		var rate: int = _book.rate if current and _book.venue=="shared" else rent_for(city,brand.desk)
		var suite: bool = current and _book.venue=="private"
		result.brands.append({"name":brand.name, "desks":rate*_seats(_book),
			"suite":_book.rate if suite else rent_for(city,brand.suite),
			"capacity":_book.capacity if suite else int(brand.capacity)})
	for id in _actions():
		var quote := _quote(id,sim)
		result.quotes[id] = quote.bill
		result.blocked[id] = quote.blocked
	return result

func to_dict() -> Dictionary:
	return _book.duplicate(true)

func valid_session(kind: String, person: Variant, start: float, day: int, duration := 1, session: Variant = {}) -> bool:
	if not _number(person,0,15) or _salary(int(person))<=0 or not session is Dictionary:
		return false
	if session.is_empty():
		return not _book.sessions and start>=60 and start<=540 and duration==1 and (kind=="call" or _book.policy=="office" or (_book.policy=="hybrid" and (day-1)%5 in [0,2,4]))
	if session.has("coffee") and (kind!="meet" or not session.coffee is bool or not session.coffee):
		return false
	if session.size()!=6+int(session.has("coffee")) or not _number(session.get("start"),60,600) or not _number(session.get("close"),180,840) or not _number(session.get("limit"),1,12) or not session.get("on_site") is bool or not _number(session.get("bonus"),0,10) or not session.get("reward") is Dictionary:
		return false
	for field in session.reward:
		if field not in REWARDS or not _number(session.reward[field],0,REWARDS[field]):
			return false
	return _book.sessions<session.limit and start>=session.start and start+60*duration<=session.close and (kind=="call" or (session.on_site and _book.policy!="remote"))

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("met") is bool:
		return false
	data = {"sessions":int(data.met),"roster":{},"brand_name":"","lunch":"",
		"transport":"","next_transport":"","travel_pov":false}.merged(data,true)
	if data.transport not in ["","tram","car"] or data.next_transport not in ["","tram","car"] or not data.travel_pov is bool:
		return false
	if data.lunch not in ["","office","terrace"]:
		return false
	if data.size()!=_book.size() or not data.has_all(_book.keys()) or not _number(data.sessions,0,12) or not data.roster is Dictionary or (data.brand_name!="" and not _text(data.brand_name)):
		return false
	if data.policy not in POLICIES or data.venue not in ["home","shared","private","hq"] or not data.met is bool:
		return false
	if not data.news is String or data.news.length()>160 or data.news.strip_escapes()!=data.news:
		return false
	if not _number(data.brand,0,11) or not _number(data.booked,0,4*MAX_COST_PCT) or not _number(data.capacity,2,5):
		return false
	if (data.policy=="remote")!=(data.venue=="home") or (data.venue in ["home","hq"] and data.brand!=0):
		return false
	if data.venue!="private" and data.capacity!=5:
		return false
	var highest := 4*MAX_COST_PCT if data.venue in ["private","hq"] else (roundi(.8*MAX_COST_PCT) if data.venue=="shared" else 0)
	if not _number(data.rate,0 if data.venue=="hq" else mini(highest,1),highest):
		return false
	if not data.contracts is Array or data.contracts.size()<4 or data.contracts.size()>16:
		return false
	var book: Dictionary = data.duplicate(true)
	for i in book.contracts.size():
		if not _number(book.contracts[i],-500,500):
			return false
		book.contracts[i] = int(book.contracts[i])
	if _seats(book)>book.capacity:
		return false
	for id in book.roster:
		if not id is String or not id.is_valid_int() or str(int(id))!=id or int(id)<0 or int(id)>=book.contracts.size() or not book.contracts[int(id)] or not book.roster[id] is Dictionary or not _candidate(book.roster[id]):
			return false
	for key in ["rate","booked","capacity","brand","sessions"]:
		book[key] = int(book[key])
	_book = book
	return true
