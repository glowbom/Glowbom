extends RefCounted
## Career days include the founder's time between companies. The company owns
## its operating cash. The founder and the fund each keep separate accounts.
const Config := preload("res://custom_config.gd")
const Fund := preload("res://fund_operations.gd")
const Invitations := preload("res://lp_invitations.gd")
const MAX_AMOUNT := 9_007_199_254_740_991
const DEAL_FIELDS := {"name":24, "founder":24, "pitch":110, "question":54, "answer":115}
const EXIT_FIELDS := {"name":64, "buyer":30}
const MAX_PORTFOLIO := 6
var _desk := Fund.new()
var _lp := Invitations.new()

var _book := {
	"day":1, "venture":1, "continued":false, "sold":false, "exits":0,
	"wealth":0, "returned":0, "proven":false, "news":"",
	"bid":{}, "bid_wait":0, "bids":0, "listing":{}, "receipt":{},
	"deal":{}, "portfolio":[], "seen":0, "wins":0,
	"fund":0, "fund_size":0, "ticket":0, "fund_returned":0,
}

var sold: bool:
	get: return _book.sold
var continued: bool:
	get: return _book.continued
var is_public: bool:
	get: return not _book.listing.is_empty()
var proven: bool:
	get: return _book.proven
var exits: int:
	get: return _book.exits
var news: String:
	get: return _book.news
var day: int:
	get: return _book.day

func _init(first_day := 1) -> void:
	_book.day = first_day

func pay_personal(cost: int) -> bool:
	if cost<0 or cost>_book.wealth:
		return false
	_book.wealth -= cost
	return true

func introduce(count: int) -> int:
	var added := _desk.introduce(count)
	if added and exits and not _book.deal:
		_meet()
	return added

static func _number(n: Variant, low: int, high := MAX_AMOUNT) -> bool:
	return (n is int or n is float) and n>=low and n<=high and int(n)==n

static func _text(d: Dictionary, fields: Dictionary) -> bool:
	for key in fields:
		var value: Variant = d.get(key)
		if not value is String or value.strip_edges().is_empty() or value.strip_escapes()!=value or value.length()>fields[key]:
			return false
	return true

static func _founder(d: Variant) -> bool:
	return d is Dictionary and _text(d,DEAL_FIELDS) and _number(d.get("chance"),0,100) and _number(d.get("hold"),2,6)

static func validate(data: Dictionary) -> String:
	var limits := {
		"offer_customers":[1,200_000], "offer_days":[1,14], "ipo_retention":[0,75],
		"ipo_equity":[5,40], "ipo_days":[1,14], "angel_check":[100,1_000_000],
		"fund_size":[10_000,100_000_000], "fund_checks":[2,20],
	}
	for key in limits:
		if not _number(data.get(key),limits[key][0],limits[key][1]):
			return "Set career.%s to a whole number from %d to %d."%[key,limits[key][0],limits[key][1]]
	if int(data.fund_size)%int(data.fund_checks)!=0:
		return "Split career.fund_size evenly across fund_checks."
	var issue := Fund.validate(data.get("investing",{}))
	if issue:
		return issue
	issue = Invitations.validate(data.get("lp"))
	if issue:
		return issue
	for key in ["buyers","founders"]:
		if not data.get(key) is Array or data[key].size()<1 or data[key].size()>16:
			return "Include 1–16 entries in career."+key+"."
	for buyer in data.buyers:
		if not buyer is Dictionary or buyer.size()!=2 or not _text(buyer,{"name":30}) or not _number(buyer.get("premium"),-40,40):
			return "Give each buyer a name up to 30 characters and a premium from -40 to 40."
	var names := []
	for founder in data.founders:
		if not _founder(founder) or founder.size()!=7 or founder.name in names:
			return "Use unique startup names and check each founder's pitch, answer, chance and hold in CAREER.txt."
		names.append(founder.name)
	return ""

func next_venture() -> void:
	_book.venture += 1
	_book.sold = false
	_book.continued = false
	_book.listing = {}
	_book.bid = {}
	_book.bid_wait = 0
	_book.news = "Your investor introductions carry over." if proven else "A fresh pitch for a new company."

func withdraw() -> void:
	if _book.bid:
		_book.bid = {}
		_book.bid_wait = 2
		_book.news = "A pivot ended the acquisition talks."

# A normalized $1,000 annual contract puts the game's $5,000 customer
# valuation at 5x. These scenarios and compressed terms are in docs/career.md.
func _bid_hint(sim, settings: Dictionary) -> String:
	if sold:
		return "The sale has closed."
	if is_public:
		return "Your original shareholders can sell after the lockup."
	if sim.product<2 or sim.customers<settings.offer_customers:
		return "Ship v2 and reach %d paying customers to attract buyers."%settings.offer_customers
	if _book.bid_wait:
		return "The next buyer checks in after %d more nights."%_book.bid_wait
	return ""

func check_buyers(sim) -> void:
	if _book.bid or sim.status not in ["playing","won"]:
		return
	var rules := Config.section("career")
	if _bid_hint(sim,rules):
		return
	var buyer: Dictionary = rules.buyers[_book.bids%rules.buyers.size()]
	var m: Dictionary = sim.metrics()
	var rate := 5300 if sim.funding.raised else 4800
	rate += 300*int(m.retention>=40) + 200*int(m.stickiness>=35) + 200*int(sim.funding.boom)
	_book.bid = {
		"buyer":buyer.name, "price":roundi(sim.customers*rate*(1.+buyer.premium/100.)),
		"days":int(rules.offer_days),
	}
	_book.bids += 1
	_book.news = "%s wants to buy %s."%[buyer.name,sim.name]

func stake(private_pct: float) -> float:
	return private_pct*(1.-_book.listing.get("equity",0)/100.)

func _offer(sim) -> Dictionary:
	if sold or sim.cash<=0:
		return {}
	var price: int
	var bid: Dictionary
	if is_public:
		if sim.valuation==0:
			return {}
		# Only the pre-IPO shareholders sell their block. The new public
		# shareholders keep their shares and receive no part of this sale.
		price = roundi(sim.valuation*stake(100.)/100.)
		bid = {"price":price,"buyer":"Public market","days":0}
	elif _book.bid:
		bid = _book.bid.duplicate()
		price = bid.price
	else:
		return {}
	var investors := price-roundi(price*sim.funding.founder/100.)
	if not is_public:
		# Pool private rounds as a single 1x non-participating preference.
		investors = mini(price,maxi(investors,sim.funding.raised))
	bid.investors = investors
	bid.founder = price-investors
	return bid

func _ipo_hint(sim, rules: Dictionary, free: bool) -> String:
	if sold:
		return "The sale has closed."
	if is_public:
		return "Your company is already listed."
	# This product already reached the unicorn milestone even if some
	# subscribers have since cancelled. Its D7 gate still uses live data.
	if not continued or maxi(sim.customers,sim.prior_peak)<200_000:
		return "Reach $1B and choose to keep growing."
	if not free:
		return "Finish the current task or decision first."
	var retention: int = sim.metrics().retention
	if retention<0:
		return "Wait for a full seven-day cohort."
	if retention<rules.ipo_retention:
		return "Reach %d%% seven-day retention. You have %d%%."%[rules.ipo_retention,retention]
	return ""

func _fund_hint(commitment: int) -> String:
	if _book.fund_size:
		return "Your fund is fully invested." if not _book.fund else "Your fund is open."
	if not proven and not _book.wins:
		return "Earn a track record through an exit or a profitable angel investment."
	if _book.wealth<commitment:
		return "You need more personal cash for the fund commitment."
	return ""

func _independent_hint(target: int) -> String:
	if _book.fund_size:
		return "You already manage a fund."
	if not exits:
		return "Sell a company first."
	if _book.wealth<target:
		return "Save more personal cash or start with an angel check."
	return ""

func info(sim) -> Dictionary:
	var rules := Config.section("career")
	var awake: bool = sim.status=="playing" and sim.clock.elapsed<=sim.clock.BEDTIME and not sim.dilemma()
	var free: bool = awake and not sim.task
	var offer := _offer(sim)
	var listing: Dictionary = _book.listing
	var equity: int = listing.get("equity",int(rules.ipo_equity))
	var lockup: int = listing.get("wait",0)
	var target: int = _book.fund_size if _book.fund_size else int(rules.fund_size)
	var bps: int = _desk.state.bps if _book.fund_size else int(rules.investing.commitment_bps)
	var commitment := roundi(target*bps/10000.)
	var deal: Dictionary = _book.deal.duplicate()
	var check: int = deal.get("check",int(rules.angel_check))
	if deal:
		if not deal.asked:
			deal.answer = ""
		deal.erase("chance")
		deal.hold = _desk.hold(deal)
	var active: bool = free or sold or (sim.status=="lost" and exits>0)
	var can_decide: bool = active and not deal.is_empty()
	var room: bool = _book.portfolio.size()<MAX_PORTFOLIO
	var positions := []
	for position in _book.portfolio:
		positions.append({"name":position.name,"amount":position.amount,"vc":position.vc,"due":position.due})
	return {
		"lp":_lp.describe(_book,active),
		"day":_book.day,"venture":_book.venture,"wealth":_book.wealth,"returned":_book.returned,
		"proven":proven,"exits":exits,"is_public":is_public,"sold":sold,"founder":stake(sim.funding.founder),
		"offer":offer,"offer_hint":_bid_hint(sim,rules),"raised":sim.funding.raised,
		"ipo_cash":listing.get("cash",roundi(sim.valuation*equity/(100.-equity))),
		"ipo_equity":equity,"ipo_after":sim.funding.founder*(1.-equity/100.),
		"lockup":lockup,"ipo_days":listing.get("days",int(rules.ipo_days)),
		"ipo_reason":_ipo_hint(sim,rules,free),"can_sell":free and not offer.is_empty() and not lockup,
		"can_finish_for_offer":awake and not sim.task.is_empty() and not offer.is_empty() and not lockup,
		"can_pass_offer":free and not _book.bid.is_empty(),"receipt":_book.receipt.duplicate(),
		"fund":_book.fund,"fund_size":_book.fund_size,"fund_returned":_book.fund_returned,
		"commitment":commitment,"target":target,"fund_reason":_fund_hint(commitment) if active else "Finish the current task first.",
		"independent_reason":_independent_hint(int(rules.investing.independent_size)) if active else "Finish the current task first.",
		"check":check,"ticket":_book.ticket if _book.ticket else roundi(float(target)/rules.fund_checks),
		"deal":deal,"can_ask":can_decide and not deal.asked,
		"can_angel":can_decide and room and _book.wealth>=check,"can_fund_deal":can_decide and room and _book.fund>0,
		"can_pass_deal":can_decide,"portfolio":positions,"news":news,"wins":_book.wins,
	}.merged(_desk.describe(_book,active))

func _meet(exclude := "") -> void:
	if _book.deal or not exits:
		return
	var rules := Config.section("career")
	var founders: Array = rules.founders
	for i in founders.size():
		var candidate: Dictionary = founders[_book.seen%founders.size()]
		_book.seen += 1
		if candidate.name==exclude or _book.portfolio.any(func(p: Dictionary): return p.name==candidate.name):
			continue
		_book.deal = candidate.duplicate()
		_book.deal.chance = int(candidate.chance)
		_book.deal.hold = int(candidate.hold)
		_book.deal.merge({"days":3,"asked":false,"check":int(rules.angel_check)})
		if _desk.state.leads:
			_desk.state.leads -= 1
			_desk.state.intro = int(rules.investing.intro_bonus)
		return

func _next_pitch() -> void:
	var prior: String = _book.deal.name
	_book.deal = {}
	_desk.reset_deal()
	if _desk.state.leads:
		_meet(prior)
		if _book.deal:
			_book.news += " Warm intro to "+_book.deal.founder+"."

func _invest(vc: bool) -> void:
	var deal: Dictionary = _book.deal
	var amount: int = _book.ticket if vc else deal.check
	if vc:
		_book.fund -= amount
	else:
		_book.wealth -= amount
	# A reload, a different pack or a later decision can't reroll this meeting.
	var roll: int = (String(deal.name).hash()+37*_book.seen)%100
	var multiple := 0
	var chance := _desk.chance(deal)
	if roll<chance:
		multiple = 5 if roll<10 else 2
	elif roll<chance+12:
		multiple = 1
	var due := _desk.hold(deal)
	_book.portfolio.append({"name":deal.name,"amount":amount,"vc":vc,"due":due,"multiple":multiple})
	_book.news = "Backed %s. Results in %d day%s."%[deal.name,due,"s" if due!=1 else ""]
	_next_pitch()

func _settle(position: Dictionary) -> String:
	var amount: int = position.amount*position.multiple
	var owner := amount
	if position.vc:
		var prior := _desk.manager(_book.fund_returned,_book.fund_size)
		_book.fund_returned += amount
		owner = _desk.manager(_book.fund_returned,_book.fund_size)-prior
	_book.wealth += owner
	_desk.record(position,day,amount,owner)
	if position.multiple>1:
		_book.wins += 1
	return "%s returned %d× to %s."%[position.name,position.multiple,"the fund" if position.vc else "you"]

func advance(sim) -> void:
	_book.day += 1
	if _book.bid_wait:
		_book.bid_wait -= 1
	if _book.bid:
		_book.bid.days -= 1
		if _book.bid.days<=0:
			_book.news = _book.bid.buyer+"’s offer expired."
			_book.bid = {}
			_book.bid_wait = 2
	if is_public and _book.listing.wait:
		_book.listing.wait -= 1
		if not _book.listing.wait:
			_book.news = "Lockup over. You can sell your shares."
	check_buyers(sim)
	if _book.deal:
		_book.deal.days -= 1
		if _book.deal.days<=0:
			_book.deal = {}
			_desk.reset_deal()
	var outcomes := PackedStringArray()
	for position in _book.portfolio.duplicate():
		position.due -= 1
		if not position.due:
			outcomes.append(_settle(position))
			_book.portfolio.erase(position)
	var distribution := _lp.advance(_book)
	if distribution:
		outcomes.append(distribution)
	var warning := _desk.advance(_book)
	if warning:
		outcomes.append(warning)
	if outcomes:
		_book.news = " ".join(outcomes).left(512)
	_meet()

func act(id: String, sim) -> bool:
	if id=="continue" and sim.status=="won":
		_book.continued = true
		_book.news = "Ship v4 to reach a million paying customers."
		check_buyers(sim)
		return true
	var details := info(sim)
	match id:
		"sell" when details.can_sell:
			var bid: Dictionary = details.offer
			_book.sold = true
			_book.bid = {}
			_book.exits += 1
			_book.wealth += bid.founder
			_book.returned += bid.investors
			_book.receipt = {"name":sim.name,"buyer":bid.buyer,"price":bid.price,
				"founder":bid.founder,"investors":bid.investors,"raised":sim.funding.raised}
			var proof: bool = bid.investors>=sim.funding.raised if sim.funding.raised else bid.price>=1_000_000
			_book.proven = proven or proof
			_meet()
			var invitation := _lp.invite(_book)
			_book.news = "Exited %s. "%sim.name+(invitation if invitation else "Meet a founder or start a new company.")
		"lp_commit","lp_pass":
			return details.active and _lp.act(id,_book)
		"pass_offer" when details.can_pass_offer:
			_book.bid = {}
			_book.bid_wait = 2
			_book.news = "Passed on the acquisition. You keep your stake."
		"ipo" when details.ipo_reason.is_empty():
			_book.listing = {"cash":details.ipo_cash,"days":details.ipo_days,"wait":details.ipo_days,"equity":details.ipo_equity}
			_book.bid = {}
			sim.cash += details.ipo_cash
			sim.funding.list_publicly()
			_book.news = "Shares listed. Your lockup ends in %d days."%details.ipo_days
		"ask" when details.can_ask:
			_book.deal.asked = true
		"angel" when details.can_angel:
			_invest(false)
		"fund_deal" when details.can_fund_deal:
			_invest(true)
		"pass_deal" when details.can_pass_deal:
			_book.news = "Passed."
			_next_pitch()
			if not _book.deal:
				_book.news += " Meet another founder tomorrow."
		"fund","independent":
			var solo := id=="independent"
			if not String(details.independent_reason if solo else details.fund_reason).is_empty():
				return false
			_desk.sign(solo)
			_book.fund_size = details.self_target if solo else details.target
			_book.fund = _book.fund_size
			_book.ticket = details.self_ticket if solo else details.ticket
			_book.wealth -= details.self_target if solo else details.commitment
			_book.news = details.fund_name+(" opened with your own capital." if solo else " opened with outside partners.")
		"advance" when sold or (sim.status=="lost" and exits>0):
			advance(sim)
		_: return details.active and _desk.act(id,_book)
	return true

func to_dict() -> Dictionary:
	return _book.merged({"desk":_desk.state,"lp":_lp.state}).duplicate(true)

# Validate snapshots against fixed safety bounds, never the current pack.
# A new buyer or founder roster must not invalidate yesterday's deal.
static func _valid_portfolio(data: Dictionary) -> bool:
	var size := int(data.fund_size)
	var ticket := int(data.ticket)
	if size:
		if not _number(size,10_000,100_000_000) or not _number(ticket,500,size) or size%ticket!=0:
			return false
		if not _number(data.fund,0,size) or int(data.fund)%ticket!=0 or size>ticket*20 or size<ticket*2:
			return false
	elif ticket or data.fund or data.fund_returned:
		return false
	if data.portfolio.size()>MAX_PORTFOLIO or (not data.exits and (data.portfolio or data.deal or size)):
		return false
	var unsettled := 0
	var names := []
	for p in data.portfolio:
		if not p is Dictionary or p.size()!=5 or not _text(p,{"name":24}) or p.name in names:
			return false
		if not p.get("vc") is bool or not _number(p.get("due"),1,6) or not _number(p.get("multiple"),0,5) or int(p.multiple) not in [0,1,2,5]:
			return false
		if p.vc:
			if not ticket or p.get("amount")!=ticket:
				return false
			unsettled += ticket
		elif not _number(p.get("amount"),100,1_000_000):
			return false
		names.append(p.name)
	var settled := size - int(data.fund) - unsettled
	if settled<0 or data.fund_returned>settled*5 or (ticket and int(data.fund_returned)%ticket):
		return false
	var deal: Dictionary = data.deal
	return deal.is_empty() or (_founder(deal) and deal.size()==10 and deal.name not in names and deal.get("asked") is bool \
		and _number(deal.get("days"),1,3) and _number(deal.get("check"),100,1_000_000))

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.size()!=_book.size()+int(data.has("desk"))+int(data.has("lp")):
		return false
	for key in _book:
		if _book[key] is int:
			if not _number(data.get(key),0):
				return false
		elif typeof(data.get(key))!=typeof(_book[key]):
			return false
	if data.news.length()>512 or data.day<1 or data.venture<1 or data.bid_wait>2 or data.wins>data.seen:
		return false
	if data.exits>data.venture-int(not data.sold) or (data.sold and not data.exits) or (data.proven and not data.exits):
		return false
	if not data.exits and (data.wealth or data.returned or data.receipt or data.seen):
		return false
	if data.exits:
		var receipt: Dictionary = data.receipt
		if receipt.size()!=6 or not _text(receipt,EXIT_FIELDS):
			return false
		for k in ["founder","investors","raised","price"]:
			if not _number(receipt.get(k),0,10_000_000_000):
				return false
		if receipt.price!=receipt.founder+receipt.investors or data.returned<receipt.investors:
			return false
	var bid: Dictionary = data.bid
	if bid:
		if data.sold or data.bid_wait or data.listing or bid.size()!=3 or not _text(bid,{"buyer":30}):
			return false
		if not _number(bid.get("days"),1,14) or not _number(bid.get("price"),1,10_000_000_000):
			return false
	var listing: Dictionary = data.listing
	if listing:
		if not data.continued or listing.size()!=4 or not _number(listing.get("equity"),5,40):
			return false
		if not _number(listing.get("days"),1,14) or not _number(listing.get("wait"),0,int(listing.days)):
			return false
		if not _number(listing.get("cash"),1,4_000_000_000):
			return false
	if not _valid_portfolio(data):
		return false
	var desk := Fund.new()
	if data.has("desk"):
		if not desk.restore(data.desk,data):
			return false
	elif data.fund_size:
		# Older LP funds always signed at a 1.7% commitment and 20% carry.
		desk.state.name = "Fund I"
	var lp := Invitations.new()
	if data.has("lp"):
		if not lp.restore(data.lp,data):
			return false
	elif data.exits:
		lp.invite(data)
	_lp = lp
	_desk = desk
	_book = data.duplicate(true)
	_book.erase("desk")
	_book.erase("lp")
	for row in [_book,_book.bid,_book.listing,_book.deal,_book.receipt]+_book.portfolio:
		for key in row:
			if row[key] is float:
				row[key] = int(row[key])
	return true
