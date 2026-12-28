extends RefCounted
## A founder can take one outside LP position alongside their own fund.
## Distributions go straight to the personal balance. Everything needed to
## reproduce both events is locked when the manager sends the invitation.
const Config := preload("res://custom_config.gd")
const TERMS := {
	"commitment":[100,10000000],"hold":[2,60],"chance":[0,100],
	"upside_pct":[101,500],"downside_pct":[0,99],"carry_pct":[0,50],
}
var rules: Dictionary:
	get: return Config.section("career").lp
var state := {"seen":0,"wait":0,"invite":{},"position":{},"last":{}}

static func _whole(n: Variant, low: int, high: int) -> bool:
	return (n is int or n is float) and n>=low and n<=high and int(n)==n

static func _text(s: Variant, length: int) -> bool:
	return s is String and s.length()<=length and not s.strip_edges().is_empty() and s.strip_escapes()==s

static func _valid_fund(fund: Variant) -> bool:
	if not fund is Dictionary or fund.size()!=TERMS.size()+3:
		return false
	for key in TERMS:
		if not _whole(fund.get(key),TERMS[key][0],TERMS[key][1]):
			return false
	return _text(fund.get("name"),24) and _text(fund.get("manager"),24) and _text(fund.get("pitch"),120)

static func validate(data: Variant) -> String:
	if not data is Dictionary or not _whole(data.get("offer_days"),1,14) or not _whole(data.get("cooldown"),1,30):
		return "Use 1–14 offer_days and 1–30 cooldown days in career.lp."
	if not data.get("funds") is Array or data.funds.size()>12:
		return "List up to 12 outside funds in career.lp.funds."
	var names := []
	for fund in data.funds:
		if not _valid_fund(fund) or fund.name in names:
			return "Use distinct fund names and check each LP invitation against CAREER.txt."
		names.append(fund.name)
	return ""

static func _terms(source: Dictionary) -> Dictionary:
	var fund := source.duplicate()
	for key in TERMS:
		fund[key] = int(fund[key])
	return fund

func invite(book: Dictionary) -> String:
	if not book.exits or not rules.funds or state.wait or state.invite or state.position:
		return ""
	var fund := _terms(rules.funds[state.seen%rules.funds.size()])
	state.seen += 1
	# Two independent checks, locked before the player reviews the offer.
	state.invite = {"fund":fund,"days":int(rules.offer_days),"rolls":[randi_range(0,99),randi_range(0,99)]}
	return "%s invited you to invest in %s as an LP."%[fund.manager,fund.name]

func act(id: String, book: Dictionary) -> bool:
	if not state.invite:
		return false
	var fund: Dictionary = state.invite.fund
	if id=="lp_pass":
		book.news = "Passed on "+fund.name+"."
		state.wait = int(rules.cooldown)
	elif id=="lp_commit" and book.wealth>=fund.commitment:
		book.wealth -= fund.commitment
		state.position = {"fund":fund,"start":book.day,"series":state.seen,"rolls":state.invite.rolls}
		var days := _midpoint(fund)
		book.news = "Joined %s as a limited partner. First result in %d day%s."%[fund.name,days,"s" if days!=1 else ""]
	else:
		return false
	state.invite = {}
	return true

static func _midpoint(fund: Dictionary) -> int:
	return floori(fund.hold/2.)

static func _carry(fund: Dictionary, gross: int) -> int:
	# The manager earns carry only on cumulative profits above the whole
	# commitment, even if the first investment covers both checks.
	return roundi(maxi(0,gross-fund.commitment)*fund.carry_pct/100.)

# Follow two equal checks. Assign the spare dollar to the second check.
# A fixed draw for each invitation and each check prevents save rerolls.
static func _returns(position: Dictionary, age: int) -> Dictionary:
	var fund: Dictionary = position.fund
	var first := floori(fund.commitment/2.)
	var gross := 0
	for i in 2:
		if age<(_midpoint(fund) if i==0 else fund.hold):
			break
		var outcome: int = fund.upside_pct if position.rolls[i]<fund.chance else fund.downside_pct
		var check: int = first if i==0 else fund.commitment-first
		gross += roundi(check*outcome/100.)
	var fee := _carry(fund,gross)
	return {"name":fund.name,"manager":fund.manager,"amount":fund.commitment,"paid":gross-fee,
		"fee":fee,"net":gross-fee-fund.commitment,"day":position.start+fund.hold}

func describe(book: Dictionary, active: bool) -> Dictionary:
	var offer := {}
	var holding := {}
	var last := {}
	if state.invite:
		offer = state.invite.fund.duplicate()
		offer.days = state.invite.days
		offer.first_day = _midpoint(offer)
		offer.can_sign = active and book.wealth>=offer.commitment
		offer.can_pass = active
	if state.position:
		var age: int = book.day-state.position.start
		holding = _returns(state.position,age)
		var first := _midpoint(state.position.fund)
		holding.stage = 1 if age>=first else 0
		holding.due = (first if age<first else state.position.fund.hold)-age
	if state.last:
		last = _returns(state.last,state.last.fund.hold)
	return {"invite":offer,"holding":holding,"last":last,"wait":state.wait if rules.funds else 0}

func advance(book: Dictionary) -> String:
	if state.invite:
		state.invite.days -= 1
		if not state.invite.days:
			var name_: String = state.invite.fund.name
			state.invite = {}
			state.wait = int(rules.cooldown)
			return name_+" closed its LP round."
		return ""
	if not state.position:
		state.wait = maxi(0,state.wait-1)
		return invite(book)
	var position: Dictionary = state.position
	var age: int = book.day-position.start
	if age not in [_midpoint(position.fund),position.fund.hold]:
		return ""
	var result := _returns(position,age)
	var payout: int = result.paid-_returns(position,age-1).paid
	book.wealth += payout
	if age<position.fund.hold:
		return "%s’s first exit paid you $%d. One check remains."%[result.name,payout]
	state.last = position
	state.position = {}
	state.wait = int(rules.cooldown)
	var outcome := "broke even" if not result.net else ("earned" if result.net>0 else "lost")+" $%d"%absi(result.net)
	return "%s’s final payout was $%d. You %s as an LP."%[result.name,payout,outcome]

static func _locked(item: Dictionary) -> bool:
	return _valid_fund(item.get("fund")) and item.get("rolls") is Array and item.rolls.size()==2 and _whole(item.rolls[0],0,99) and _whole(item.rolls[1],0,99)

func restore(data: Variant, book: Dictionary) -> bool:
	if not data is Dictionary or data.size()!=state.size() or not data.has_all(state.keys()):
		return false
	if not _whole(data.seen,0,book.day) or not _whole(data.wait,0,30):
		return false
	if not data.seen:
		return data.wait==0 and data.invite=={} and data.position=={} and data.last=={}
	if not book.exits or not data.invite is Dictionary or (data.invite and data.position):
		return false
	if (data.invite or data.position) and data.wait:
		return false
	if data.invite and (data.invite.size()!=3 or not _locked(data.invite) or not _whole(data.invite.get("days"),1,14)):
		return false
	var copy: Dictionary = data.duplicate(true)
	copy.seen = int(copy.seen)
	copy.wait = int(copy.wait)
	if copy.invite:
		copy.invite.fund = _terms(copy.invite.fund)
		copy.invite.rolls = [int(copy.invite.rolls[0]),int(copy.invite.rolls[1])]
		copy.invite.days = int(copy.invite.days)
	for key in ["position","last"]:
		var item: Variant = copy[key]
		if not item is Dictionary:
			return false
		if item.is_empty():
			continue
		if item.size()!=4 or not _locked(item) or not _whole(item.get("start"),1,book.day) or not _whole(item.get("series"),1,copy.seen):
			return false
		item.start = int(item.start)
		item.series = int(item.series)
		item.fund = _terms(item.fund)
		item.rolls = [int(item.rolls[0]),int(item.rolls[1])]
		var settled: bool = item.start+item.fund.hold<=book.day
		if key=="position" and (settled or item.series!=copy.seen):
			return false
		if key=="last" and (not settled or ((copy.position or copy.invite) and item.series>=copy.seen)):
			return false
	if copy.last and copy.position and copy.last.start+copy.last.fund.hold>=copy.position.start:
		return false
	state = copy
	return true
