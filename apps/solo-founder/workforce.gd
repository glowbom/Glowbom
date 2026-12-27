extends RefCounted
## Human contracts and the office belong to one company, across all its
## products. The AI roster and its overnight jobs live separately in Company.
const Config := preload("res://custom_config.gd")
const POLICIES := ["remote", "hybrid", "office"]
const START := 60 # Minutes from 07:00
const CLOSE := 600
const DUTIES := ["+%d project points/day", "+%d%% customers/day", "+%d points to 7-day retention", "+$%d/day in client fees"]
const OUTPUT := [[4,6], [10,18], [4,8], [145,220]]

# Positive salaries are active. Negative ones are final pay for a departure.
# Save financial commitments separately from the pack's mutable catalog.
var _book := {
	"contracts":[0,0,0,0], "policy":"remote", "venue":"home", "brand":0,
	"rate":0, "capacity":5, "booked":0, "met":false, "news":"",
}

static func _number(value: Variant, low: int, high: int) -> bool:
	return (value is float or value is int) and value>=low and value<=high and int(value)==value

static func _text(value: Variant, limit := 18) -> bool:
	return value is String and not value.is_empty() and value.length()<=limit and value.strip_edges()==value and value.strip_escapes()==value

static func validate(data: Dictionary) -> String:
	if data.get("default_policy") not in POLICIES:
		return "Use remote, hybrid or office for workplace.default_policy."
	for key in ["brands","candidates"]:
		var count := 3 if key=="brands" else 4
		if not data.get(key) is Array or data[key].size()!=count:
			return "Include exactly %d entries in workplace.%s."%[count,key]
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
			elif entry.size()!=5+int(entry.has("agenda")) or not _text(entry.get("role")) or entry.get("preference") not in POLICIES or not _number(entry.get("fee"),1,5000) or not _number(entry.get("salary"),1,500):
				return "Check every candidate’s role, preference, fee and salary in WORKPLACE.txt."
	return ""

func _office(policy: String, day: int) -> bool:
	return policy=="office" or (policy=="hybrid" and (day-1)%5 in [0,2,4])

func _seats(book: Dictionary) -> int:
	var count := 1
	for salary in book.contracts:
		count += int(salary>0)
	return count

func _price(book: Dictionary, day: int) -> int:
	if book.venue=="private":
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

func _move(book: Dictionary, venue: String, index: int) -> void:
	var brand: Dictionary = Config.section("workplace").brands[index]
	book.brand = index
	book.venue = venue
	book.capacity = int(brand.capacity) if venue=="private" else 5
	book.rate = int(brand.suite) if venue=="private" else (int(brand.desk) if venue=="shared" else 0)
	if venue=="home":
		book.policy = "remote"
	elif book.policy=="remote":
		book.policy = "office"

func setup(policy: String) -> bool:
	if policy not in POLICIES or _book.news or _book.policy!="remote":
		return false
	_book.policy = policy
	_move(_book,"home" if policy=="remote" else "shared",0)
	return true

func _output(id: int) -> int:
	var person: Dictionary = Config.section("workplace").candidates[id]
	return OUTPUT[id][int(person.preference==_book.policy)]

# Project once from the current product. Payment and delivery occur in the
# single daily settlement, before applying the AI jobs that run overnight.
func shift(sim, room: int) -> Dictionary:
	var summary := _bill(_book,sim.week)
	var jobs: Array = _book.contracts
	var notes := PackedStringArray()
	summary.points = mini(_output(0),sim.MAX_POINTS-sim.points) if jobs[0]>0 else 0
	summary.added = mini(ceili(sim.customers*_output(1)/100.),room) if jobs[1]>0 else 0
	summary.retention = _output(2) if jobs[2]>0 and sim.product else 0
	summary.income = _output(3) if jobs[3]>0 else 0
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
	_book.met = false
	_book.booked = 0
	_book.news = ""
	for i in _book.contracts.size():
		_book.contracts[i] = maxi(0,_book.contracts[i])

func _session(id: int, in_person: bool, sim) -> Dictionary:
	var cash := 0
	var points := int(in_person)
	var added := 0
	match id:
		0: points += 4
		1:
			var room := maxi(0,mini(sim.capacity,sim._market(sim.product))-sim.customers)
			added = mini(room,maxi(2,ceili(sim.customers*.1)))
			if not added:
				cash = 160
		2:
			cash = 125
			points += 2
		3: cash = 240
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
	var person: Dictionary = Config.section("workplace").candidates[id]
	return ("Meeting · " if kind=="meet" else "Call · ")+person.name

func finish(sim) -> Dictionary:
	var result := _session(sim.task.person,sim.task.id=="meet",sim)
	_book.met = true
	_book.news = sim.task_title()+" · "+result.effect
	result.title = _book.news
	return result

func _actions() -> Array:
	var actions := []
	for policy in POLICIES:
		actions.append("policy_"+policy)
	for i in 3:
		actions.append("shared_%d"%i)
		actions.append("private_%d"%i)
	for i in 4:
		for verb in ["hire","fire","call","meet"]:
			actions.append("%s_%d"%[verb,i])
	return actions

func _blocked(sim, kind: String, i: int, book: Dictionary) -> String:
	if sim.status!="playing" or sim._has_story():
		return "Finish the current decision."
	if sim.task:
		return "Finish your task first."
	if sim.clock.elapsed>=CLOSE:
		return "The team is off until tomorrow."
	if kind=="policy" and book.policy==_book.policy:
		return "Current policy"
	if kind in ["private","shared"] and _book.venue==kind and _book.brand==i:
		return "Current workspace"
	if kind=="hire" and _book.contracts[i]!=0:
		return "Already hired" if _book.contracts[i]>0 else "Available again tomorrow."
	if kind in ["fire","call","meet"] and _book.contracts[i]<=0:
		return "Hire this person first."
	if _seats(book)>book.capacity:
		return "You need %d seats including yours."%_seats(book)
	if kind in ["call","meet"]:
		if _book.met:
			return "One meeting per day."
		if sim.clock.elapsed<START or sim.clock.elapsed>CLOSE-60:
			return "Start between 08:00 and 16:00."
		if kind=="meet" and not _office(_book.policy,sim.week):
			return "In person on office days only."
		if i==0 and sim.points>=sim.MAX_POINTS:
			return "Project points full."
	return ""

# Both UI quotes and commands use the same prospective ledger. Preserve
# today's highest booking even when moving home, changing brands or firing.
func _quote(id: String, sim) -> Dictionary:
	var book := _book.duplicate(true)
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
		"hire":
			var person: Dictionary = Config.section("workplace").candidates[i]
			book.contracts[i] = int(person.salary)
			fee = int(person.fee)
			book.news = "Hired %s · $%d paid"%[person.name,fee]
		"fire":
			book.contracts[i] = -absi(book.contracts[i])
			book.news = "Final salary due today for "+Config.section("workplace").candidates[i].name+"."
		"call","meet": book.news = title(kind,i)
	if kind in ["policy","private","shared"]:
		var where := "Home" if book.venue=="home" else str(Config.section("workplace").brands[book.brand].name)
		book.news = where+" · "+book.policy.capitalize()+" policy"
	var reason := _blocked(sim,kind,i,book)
	var bill := _bill(book,day)
	if not reason and (fee or bill.total>cost(day)) and sim.cash<=fee+bill.total:
		reason = "Keep $%d for hiring and today’s team costs."%(fee+bill.total+1)
	return {"book":book,"fee":fee,"bill":bill,"blocked":reason}

func act(id: String, sim) -> bool:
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
	else:
		sim._record(_book.news,false)
	return true

func info(sim) -> Dictionary:
	var rules := Config.section("workplace")
	var policy: String = _book.policy
	var schedule := "Home every day" if policy=="remote" else "Office every day"
	if policy=="hybrid":
		schedule = "Office days 1, 3 & 5 · Today %d/5"%[(sim.week-1)%5+1]
	var result := _bill(_book,sim.week)
	result.merge({
		"policy":policy, "venue":_book.venue, "brand_index":_book.brand,
		"brand":rules.brands[_book.brand].name if _book.venue!="home" else "Home",
		"at_office":_office(policy,sim.week), "schedule":schedule, "met":_book.met,
		"staff":[], "candidates":[], "brands":[], "agents":sim.night_plan().agents,
		"quotes":{}, "blocked":{}, "news":_book.news,
	})
	for i in rules.candidates.size():
		var person: Dictionary = rules.candidates[i].duplicate()
		if not person.has("agenda"):
			person.agenda = Config.defaults("workplace").candidates[i].agenda
		person.id = i
		person.fee = int(person.fee)
		person.hired = _book.contracts[i]>0
		person.salary = _book.contracts[i] if person.hired else int(person.salary)
		person.matching = person.preference==policy
		person.effect = DUTIES[i]%_output(i)
		person.meeting = _session(i,false,sim).effect
		person.in_person = _session(i,true,sim).effect
		result.candidates.append(person)
		if person.hired:
			result.staff.append(person)
	for i in rules.brands.size():
		var brand: Dictionary = rules.brands[i]
		var current: bool = i==_book.brand
		var rate: int = _book.rate if current and _book.venue=="shared" else int(brand.desk)
		var suite: bool = current and _book.venue=="private"
		result.brands.append({"name":brand.name, "desks":rate*_seats(_book),
			"suite":_book.rate if suite else int(brand.suite),
			"capacity":_book.capacity if suite else int(brand.capacity)})
	for id in _actions():
		var quote := _quote(id,sim)
		result.quotes[id] = quote.bill
		result.blocked[id] = quote.blocked
	return result

func to_dict() -> Dictionary:
	return _book.duplicate(true)

func valid_session(kind: String, person: Variant, start: float, day: int) -> bool:
	return _number(person,0,3) and _book.contracts[int(person)]>0 and not _book.met and start>=START and start<=CLOSE-60 and (kind=="call" or _office(_book.policy,day))

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.size()!=_book.size() or not data.has_all(_book.keys()):
		return false
	if data.policy not in POLICIES or data.venue not in ["home","shared","private"] or not data.met is bool:
		return false
	if not data.news is String or data.news.length()>160 or data.news.strip_escapes()!=data.news:
		return false
	if not _number(data.brand,0,2) or not _number(data.booked,0,400) or not _number(data.capacity,2,5):
		return false
	if (data.policy=="remote")!=(data.venue=="home") or (data.venue=="home" and data.brand!=0):
		return false
	if data.venue!="private" and data.capacity!=5:
		return false
	var highest := 400 if data.venue=="private" else (80 if data.venue=="shared" else 0)
	if not _number(data.rate,mini(highest,1),highest):
		return false
	if not data.contracts is Array or data.contracts.size()!=4:
		return false
	var book: Dictionary = data.duplicate(true)
	for i in book.contracts.size():
		if not _number(book.contracts[i],-500,500):
			return false
		book.contracts[i] = int(book.contracts[i])
	if _seats(book)>book.capacity:
		return false
	for key in ["rate","booked","capacity","brand"]:
		book[key] = int(book[key])
	_book = book
	return true
