extends RefCounted
## Career owns the balances. This ledger remembers fixed terms, paid working
## days, the active conversation and the last six actual distributions.
const Config := preload("res://custom_config.gd")
const LIMIT := 12
const MEETINGS := ["coffee","lunch","video","visit"]
const RANGES := {
	"independent_size":[10000,100000000], "independent_checks":[2,20],
	"commitment_bps":[1,10000], "carry_percent":[0,50], "office_rent":[0,100000],
	"coffee_cost":[0,10000], "lunch_cost":[0,10000], "intro_bonus":[0,25],
	"visit_bonus":[0,25], "lunch_days":[1,3],
}
var rules: Dictionary:
	get: return Config.section("career").investing
var state := {
	"name":"", "independent":false, "bps":170, "carry":20, "rent":-1, "team":{},
	"leads":0, "intro":-1, "meeting":"", "last_meeting":0, "boost":0, "cut":0,
	"settlements":[],
}

static func _whole(n: Variant, low: int, high: int) -> bool:
	return (n is float or n is int) and n>=low and n<=high and int(n)==n

static func _name(text: Variant) -> bool:
	return text is String and text.length()<=24 and text.strip_edges()!="" and text.strip_escapes()==text

static func _worker(row: Variant, index: int) -> bool:
	return row is Dictionary and row.size()==5 and _name(row.get("name")) and _name(row.get("role")) \
		and _whole(row.get("look"),0,3) and _whole(row.get("cost"),0,100000) and _whole(row.get("bonus"),1,[25,3,3][index])

static func validate(settings: Dictionary) -> String:
	for key in RANGES:
		if not _whole(settings.get(key),RANGES[key][0],RANGES[key][1]):
			return "Use %d–%d for investing.%s."%[RANGES[key][0],RANGES[key][1],key]
	if not _name(settings.get("fund_name")):
		return "Use a fund name of 1–24 characters."
	if int(settings.independent_size)%int(settings.independent_checks)!=0:
		return "Split independent_size evenly across independent_checks."
	if not settings.get("staff") is Array or settings.staff.size()!=3:
		return "Use three fund staff roles in career.investing.staff."
	for i in 3:
		if not _worker(settings.staff[i],i):
			return "Check investing.staff[%d] name, role, look, cost and bonus in CAREER.txt."%i
	return ""

func sign(independent: bool) -> void:
	state.name = rules.fund_name
	state.independent = independent
	state.bps = 10000 if independent else int(rules.commitment_bps)
	state.carry = 0 if independent else int(rules.carry_percent)

func manager(gross: int, size: int) -> int:
	# Compute the cumulative split. Deal-by-deal rounding can otherwise
	# move a dollar between the manager and limited partners.
	var share: float = state.bps/10000.
	return roundi(gross*share + maxi(0,gross-size)*(1.-share)*state.carry/100.)

func record(position: Dictionary, today: int, gross: int, owner: int) -> void:
	state.settlements.push_front({"day":today,"name":position.name,"vc":position.vc,
		"amount":position.amount,"gross":gross,"owner":owner,"lp":gross-owner})
	if state.settlements.size()>6:
		state.settlements.pop_back()

func introduce(count: int) -> int:
	var added := clampi(count,0,LIMIT-state.leads)
	state.leads += added
	return added

func _bonus(i: int) -> int:
	return state.team.get(str(i),{}).get("bonus",0)

func _daily() -> int:
	var total := maxi(0,state.rent)
	for person in state.team.values():
		total += person.cost
	return total

func _fee(id: String) -> int:
	return int(rules.get(id+"_cost",0))

func _close() -> void:
	state.team.clear()
	state.rent = -1

func advance(book: Dictionary) -> String:
	if state.rent<0:
		return ""
	var amount := _daily()
	if book.wealth<amount:
		_close()
		return "Personal cash ran short. The office closed and staff left."
	book.wealth -= amount
	introduce(_bonus(1))
	return ""

func reset_deal() -> void:
	state.meeting = ""
	state.intro = -1
	state.boost = 0
	state.cut = 0

func chance(deal: Dictionary) -> int:
	return mini(100,deal.chance+maxi(0,state.intro)+state.boost)

func hold(deal: Dictionary) -> int:
	return maxi(1,deal.hold-state.cut-_bonus(2))

func _block(id: String, book: Dictionary) -> String:
	if not book.deal:
		return "Wait for a pitch."
	if state.meeting:
		return "Already met."
	if state.last_meeting==book.day:
		return "Meet again tomorrow."
	if id=="visit" and state.rent<0:
		return "Open a fund office."
	if book.wealth<_fee(id):
		return "Not enough personal cash."
	return ""

func _hire(index: int) -> Dictionary:
	var row: Dictionary = rules.staff[index].duplicate()
	for key in ["cost","look","bonus"]:
		row[key] = int(row[key])
	return row

func describe(book: Dictionary, active: bool) -> Dictionary:
	var team := []
	var candidates := []
	for i in 3:
		if state.team.has(str(i)):
			team.append(state.team[str(i)].merged({"slot":i}))
		else:
			candidates.append(_hire(i).merged({"slot":i}))
	var choices := {}
	for id in MEETINGS:
		var reason := _block(id,book) if active else "Finish your task first."
		choices[id] = {"cost":_fee(id),"blocked":reason}
	var manager_cash := manager(book.fund_returned,book.fund_size)
	return {
		"active":active,"office":state.rent>=0,"upkeep":_daily(),"staff":team,"candidates":candidates,
		"office_rent":state.rent if state.rent>=0 else int(rules.office_rent),
		"independent":state.independent,"fund_name":state.name if state.name else rules.fund_name,
		"lp_paid":book.fund_returned-manager_cash,"gp_paid":manager_cash,
		"carry":state.carry if book.fund_size else int(rules.carry_percent),
		"self_target":int(rules.independent_size),"self_ticket":int(rules.independent_size/rules.independent_checks),
		"settlements":state.settlements.duplicate(true),"leads":state.leads,"warm":state.intro>=0,
		"intro_bonus":maxi(state.intro,0),"meeting":state.meeting,"meetings":choices,
		"boost":state.boost,"cut":state.cut,"visit_bonus":int(rules.visit_bonus),
		"lunch_days":int(rules.lunch_days),"analyst":_bonus(0),"speed":_bonus(2),
		"profit_chance":chance(book.deal) if book.deal and state.meeting and _bonus(0) else -1,
	}

func act(id: String, book: Dictionary) -> bool:
	if id in MEETINGS:
		if _block(id,book):
			return false
		book.wealth -= _fee(id)
		book.deal.asked = true
		state.meeting = id
		state.last_meeting = book.day
		state.boost = _bonus(0) + (int(rules.visit_bonus) if id=="visit" else 0)
		state.cut = int(rules.lunch_days) if id=="lunch" else 0
		if id=="coffee":
			introduce(1)
		book.news = "Met %s about %s."%[book.deal.founder,book.deal.name]
		return true
	if not book.fund_size:
		return false
	if id=="office" and state.rent<0 and book.wealth>=rules.office_rent:
		state.rent = int(rules.office_rent)
		book.wealth -= state.rent
		book.news = "Opened the "+state.name+" office."
		return true
	if state.rent<0:
		return false
	if id=="tour":
		return true
	if id=="close_office":
		_close()
		book.news = "Office closed. Staff released. The fund stays open."
		return true
	for i in 3:
		var slot := str(i)
		if id=="staff_"+slot and not state.team.has(slot):
			var person := _hire(i)
			if book.wealth<person.cost:
				return false
			book.wealth -= person.cost
			state.team[slot] = person
			book.news = person.name+" joined "+state.name+"."
			return true
		if id=="dismiss_"+slot and state.team.has(slot):
			book.news = state.team[slot].name+" left the fund team."
			state.team.erase(slot)
			return true
	return false

func restore(snapshot: Variant, book: Dictionary) -> bool:
	if not snapshot is Dictionary or snapshot.size()!=state.size():
		return false
	var copy: Dictionary = snapshot.duplicate(true)
	for key in state:
		if state[key] is int:
			if not _whole(copy.get(key),-1,9007199254740991):
				return false
			copy[key] = int(copy[key])
		elif typeof(copy.get(key))!=typeof(state[key]):
			return false
	if book.fund_size:
		if not _name(copy.name) or not _whole(copy.bps,1,10000) or not _whole(copy.carry,0,50):
			return false
		if copy.independent and (copy.bps!=10000 or copy.carry):
			return false
	elif copy.name or copy.independent or copy.rent!=-1 or copy.bps!=170 or copy.carry!=20:
		return false
	if copy.rent>100000 or (copy.rent<0 and copy.team):
		return false
	for id in copy.team:
		if id not in ["0","1","2"] or not _worker(copy.team[id],int(id)):
			return false
		for key in ["look","cost","bonus"]:
			copy.team[id][key] = int(copy.team[id][key])
	if not _whole(copy.leads,0,LIMIT) or copy.intro>25 or (not book.deal and copy.intro!=-1):
		return false
	if not _whole(copy.last_meeting,0,book.day) or not _whole(copy.boost,0,50) or not _whole(copy.cut,0,3):
		return false
	if copy.meeting:
		if copy.meeting not in MEETINGS or not book.deal.get("asked",false) or not copy.last_meeting:
			return false
	elif copy.boost or copy.cut:
		return false
	if copy.settlements.size()>6 or (not book.exits and (copy.settlements or copy.last_meeting)):
		return false
	var latest: int = book.day
	for row in copy.settlements:
		if not row is Dictionary or row.size()!=7 or not _name(row.get("name")) or not row.get("vc") is bool:
			return false
		if not _whole(row.get("day"),1,latest) or not _whole(row.get("amount"),100,100000000):
			return false
		for key in ["gross","owner","lp"]:
			if not _whole(row.get(key),0,500000000):
				return false
		if row.owner+row.lp!=row.gross or row.gross>row.amount*5 or (row.lp and (not row.vc or copy.independent)):
			return false
		if row.vc and (not book.fund_size or row.amount!=book.ticket):
			return false
		for key in ["amount","day","gross","owner","lp"]:
			row[key] = int(row[key])
		latest = row.day
	state = copy
	return true
