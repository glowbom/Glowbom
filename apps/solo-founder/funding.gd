extends RefCounted

## Optional priced rounds. The caller supplies the live product's metrics,
## advances the clock and credits only the value returned by accept().
## Thresholds, check sizes and compressed review times are game mechanics.
## Background on traction, retention, market cycles and priced rounds
## https://www.ycombinator.com/library/4A-a-guide-to-seed-fundraising
## https://articles.sequoiacap.com/measuring-product-health
## https://carta.com/data/state-of-private-markets-q4-2023/
## https://carta.com/learn/startups/equity-management/share-dilution/
const Config := preload("res://custom_config.gd")
static var targets: Dictionary:
	get: return Config.section("gameplay").fundraising
static var STAGES: Array:
	get: return targets.names
static var subscription: int:
	get: return int(Config.section("gameplay").economy.subscription)
const MIN_CHECK := [3_000, 30_000, 300_000]
const CHECK_STEP := [500, 5_000, 50_000]
const OFFER_DAYS := 3
const RETRY_DAYS := 2
const PASSES := {
	"release": "They want to see the next release.",
	"quality": "Too many testers got stuck.",
	"adoption": "The customer base is too small.",
	"cohort": "The first cohort is too recent.",
	"retention": "Too few people came back after a week.",
	"usage": "Daily use is too low.",
}
const MAX_INT := 9_007_199_254_740_991

var boom := false
var repeat_founder := false
var day := 1
var state := "ready"
var track := ""
var _until := 0
var _reason := ""
var _inbound := false
var _contacted := false
var _offer: Dictionary = {}
var _deals: Array = []
# A single pre-angel accelerator investment. It dilutes alongside the
# founder in every later round without changing the next priced stage.
var _program := {}
# A warm intro may help just the first review. It never changes a published
# app's test score, the check size calculation or any later investor pitch.
var _intro_bonus := 0

# Derive the cap table from signed deals. No balance or share percentage is
# accepted from a save file, and existing investors dilute alongside the founder.
var rounds: int:
	get:
		return _deals.size()

var raised: int:
	get:
		var total: int = _program.get("cash",0)
		for i in rounds:
			total += _amount(i, _deals[i])
		return total

var founder: float:
	get:
		var ownership: float = 100.0 - _program.get("equity",0)
		for deal in _deals:
			ownership *= 1.0 - 1.0 / deal.multiple
		return ownership


func setup(in_boom: bool, repeat: bool, current_day: int = 1) -> void:
	boom = in_boom
	repeat_founder = repeat
	day = maxi(current_day, 1)
	_deals = []
	_program = {}
	_contacted = false
	_reset("ready")


func _reset(next: String, why := "", until := 0) -> void:
	_intro_bonus = 0
	state = next
	_reason = why
	_until = until
	_offer = {}
	_inbound = false
	track = ""


func pivot() -> void:
	if state in ["pending", "offer"]:
		_reset("cooldown", "pivot", day + RETRY_DAYS)

func list_publicly() -> void:
	_contacted = false
	_reset("public")


func _wait() -> int:
	return 3 - int(boom) - int(repeat_founder)


func _paid() -> int:
	var target: int = int(targets.paying[rounds])
	if boom:
		target = ceili(target * 0.5)
	return 1 if repeat_founder and rounds == 0 else target


func _minimum_rating() -> int:
	return maxi(0,int(targets.rating[rounds]) - (10 if boom else 0))


func _minimum_retention() -> int:
	return maxi(0,int(targets.retention[rounds]) - (10 if boom else 0))


func _minimum_usage() -> int:
	return maxi(0,int(targets.stickiness[rounds]) - (5 if boom else 0))


func _problem(m: Dictionary) -> String:
	# A prior return to investors in the boom opens a single pre-launch route.
	# Later rounds always need fresh evidence from the current project.
	if targets.prelaunch_repeat_boom and rounds == 0 and repeat_founder and boom:
		return ""
	if m.product <= rounds:
		return "release"
	if m.rating + _intro_bonus < _minimum_rating():
		return "quality"
	var paid: bool = m.revenue >= _paid() * subscription
	if not paid and m.users < int(targets.users[rounds]):
		return "adoption"
	# An angel can back a paying pilot before a seven-day cohort exists.
	if rounds == 0 and paid:
		return ""
	if m.retention < 0 or m.stickiness < 0:
		return "cohort"
	if m.retention < _minimum_retention():
		return "retention"
	if m.stickiness < _minimum_usage():
		return "usage"
	return ""


func _advice(problem: String) -> String:
	match problem:
		"release":
			return "Draw and launch v%d to show investors a working product." % (rounds + 1)
		"quality":
			return "Test a clearer layout and ship a score of %d/100 or more." % maxi(0,_minimum_rating()-_intro_bonus)
		"adoption":
			return "Reach $%d in daily recurring revenue or %d active users." % [_paid() * subscription, int(targets.users[rounds])]
		"cohort":
			return "Keep users active for seven days so investors can measure retention."
		"retention":
			return "Improve the app until at least %d%% of users return after seven days." % _minimum_retention()
		"usage":
			return "Give people a daily reason to return. Aim for %d%% DAU/WAU." % _minimum_usage()
		_:
			return "The numbers support a pitch. Stronger usage can reduce dilution."


func _can_attract(m: Dictionary) -> bool:
	return not _contacted and m.product > rounds and m.users >= int(targets.users[rounds]) \
		and m.retention >= targets.inbound_retention and m.stickiness >= targets.inbound_stickiness and m.rating >= targets.inbound_rating


func _start(m: Dictionary, inbound: bool) -> void:
	_reset("pending", "", day + (1 if inbound else _wait()))
	track = m.track
	_inbound = inbound
	_contacted = _contacted or inbound


func pitch(metrics: Dictionary) -> bool:
	if state != "ready" or not _metrics_ok(metrics) or metrics.day != day or metrics.cash <= 0:
		return false
	_start(metrics, false)
	return true


func sign_program(cash: int, equity: int) -> bool:
	if state!="ready" or _program or rounds or day<2 or cash<100 or cash>1_000_000 or equity<1 or equity>49:
		return false
	_program = {"day":day,"cash":cash,"equity":equity}
	return true


func introduction(metrics: Dictionary, bonus := 0) -> bool:
	if bonus<0 or bonus>50:
		return false
	if state!="ready" or not _program or rounds or not _metrics_ok(metrics) or metrics.day!=day or metrics.cash<=0:
		return false
	_start(metrics,true)
	_intro_bonus = bonus
	return true


func advance(metrics: Dictionary, allow_inbound := true) -> void:
	if not _metrics_ok(metrics) or metrics.day <= day:
		return
	day = metrics.day
	if not track.is_empty() and track != metrics.track:
		pivot()
	if metrics.cash == 0 and state in ["pending", "offer"]:
		_reset("ready")
	if state == "pending" and day >= _until:
		var problem := _problem(metrics)
		if problem:
			_reset("cooldown", problem, _until + RETRY_DAYS)
		else:
			# Lock the quote for the whole decision window, including after reload.
			var base := int(targets.base_multiple[rounds])
			var multiple := base + int(boom) + int(repeat_founder)
			multiple += int(metrics.rating >= 85)
			multiple += int(metrics.retention >= 45 and metrics.stickiness >= 35)
			multiple += int(metrics.revenue >= _paid() * subscription * 2)
			_offer = {"day": _until, "customers": metrics.customers, "multiple": multiple}
			var minimum := int(targets.min_check[rounds])
			var step := int(targets.check_step[rounds])
			if base!=5 or minimum!=MIN_CHECK[rounds] or step!=CHECK_STEP[rounds]:
				_offer.pricing = {"base":base,"minimum":minimum,"step":step}
			state = "offer"
			_intro_bonus = 0
			_until += OFFER_DAYS
	if state == "offer" and day >= _until:
		_reset("cooldown", "expired", _until + RETRY_DAYS)
	if state == "cooldown" and day >= _until:
		_reset("ready")
	if allow_inbound and state == "ready" and metrics.cash > 0 and _can_attract(metrics):
		_start(metrics, true)


# Institutional checks scale with the business. A later first pitch uses
# the same $5,000 per paying customer floor as the campaign valuation.
# Post-money = check × multiple, so the investor buys 1 / multiple.
func _amount(stage: int, terms: Dictionary) -> int:
	var minimum: float = terms.customers * 5_000.0 / (terms.multiple - 1)
	var pricing: Dictionary = terms.get("pricing",{})
	var step := int(pricing.get("step",CHECK_STEP[stage]))
	return maxi(int(pricing.get("minimum",MIN_CHECK[stage])),ceili(minimum / step)*step)


func accept() -> int:
	if state != "offer":
		return 0
	var amount := _amount(rounds, _offer)
	_deals.append(_offer.merged({"day":day},true))
	_contacted = false
	if rounds == STAGES.size():
		_reset("closed")
	else:
		_reset("cooldown", "signed", day + RETRY_DAYS)
	return amount


func decline() -> bool:
	if state != "offer":
		return false
	_reset("cooldown", "declined", day + RETRY_DAYS)
	return true


func info(metrics: Dictionary) -> Dictionary:
	var valid: bool = _metrics_ok(metrics) and metrics.day == day and metrics.cash > 0
	var stage: String = STAGES[mini(rounds, STAGES.size() - 1)]
	var days := maxi(0, _until - day)
	var result := {
		"state": state, "title": "Meet investors", "text": "", "advice": "", "days": days,
		"can_pitch": state == "ready" and valid, "inbound": _inbound,
		"round": stage, "rounds": rounds, "raised": raised, "founder": founder,
		"amount": 0, "pre": 0, "post": 0, "equity": 0.0, "after": founder,
		"boom": boom, "repeat_founder": repeat_founder,
	}
	match state:
		"ready", "pending":
			if state == "pending":
				result.title = "Investors reached out" if _inbound else "Pitch under review"
				result.text = "They’ll check your latest numbers on day %d." % _until
			else:
				result.text = "Pitch today for a decision on day %d. You can keep building." % (day + _wait())
			if valid:
				result.advice = _advice(_problem(metrics))
				if targets.prelaunch_repeat_boom and rounds == 0 and repeat_founder and boom and metrics.product == 0:
					result.advice = "Your track record opens the door to a check before launch."
		"offer":
			result.title = "Inbound term sheet" if _inbound else "Term sheet received"
			result.text = "Decide by the end of day %d. The price is locked." % (_until - 1)
			result.advice = "The company gets cash. You and earlier investors keep smaller shares."
			result.amount = _amount(rounds, _offer)
			result.post = result.amount * _offer.multiple
			result.pre = result.post - result.amount
			result.equity = 100.0 / _offer.multiple
			result.after = founder * (1.0 - 1.0 / _offer.multiple)
		"cooldown":
			result.title = "Investors passed"
			result.text = "You can pitch again on day %d." % _until
			match _reason:
				"signed":
					result.title = "Round funded"
					result.advice = "Put the cash to work before your next raise."
				"declined":
					result.title = "You declined"
					result.advice = "You kept your stake. No cash changed hands."
				"expired":
					result.title = "Offer expired"
					result.advice = "The deadline passed. Your ownership stayed the same."
				"pivot":
					result.title = "Pitch withdrawn"
					result.advice = "The investors were evaluating your previous project."
				_:
					result.text = PASSES[_reason] + " " + result.text
					result.advice = _advice(_reason)
		"closed":
			result.title = "All rounds funded"
			result.text = "Your company has closed three rounds."
			result.advice = "Use recurring revenue to fund further growth."
		"public":
			result.title = "Public company"
			result.text = "Private fundraising is closed."
			result.advice = "Review the lockup and your stake in Career."
	return result


func _integer(value: Variant, low: int, high := MAX_INT) -> bool:
	return (value is float or value is int) and value >= low and value <= high and int(value) == value


func _metrics_ok(m: Dictionary) -> bool:
	if not m.get("track") is String or m.track.strip_edges().is_empty() or m.track.length() > 64:
		return false
	for key in ["cash", "users", "revenue", "product"]:
		if not _integer(m.get(key), 0):
			return false
	return _integer(m.get("day"), 1) and _integer(m.get("customers"), 0, 1_000_000) \
		and m.users >= m.customers and m.revenue >= m.customers and m.revenue <= m.customers * 2000 \
		and _integer(m.get("rating"), 0, 100) and _integer(m.get("retention"), -1, 100) \
		and _integer(m.get("stickiness"), -1, 100)


func to_dict() -> Dictionary:
	var data := {
		"version": 1, "boom": boom, "repeat_founder": repeat_founder, "day": day,
		"state": state, "track": track, "until": _until, "reason": _reason,
		"inbound": _inbound, "contacted": _contacted,
		"offer": _offer.duplicate(true), "deals": _deals.duplicate(true),
	}
	if _program:
		data.program = _program.duplicate()
	if _intro_bonus:
		data.intro_bonus = _intro_bonus
	return data


func _valid_terms(terms: Variant, earliest: int, latest: int, base: int) -> bool:
	if not terms is Dictionary:
		return false
	if terms.has("pricing"):
		var price: Variant = terms.pricing
		if not price is Dictionary or price.size()!=3 or not _integer(price.get("base"),3,25) or not _integer(price.get("step"),1,1000000) or not _integer(price.get("minimum"),100,10000000):
			return false
		base += int(price.base)-5
	return terms.size()==3+int(terms.has("pricing")) and _integer(terms.get("day"), earliest, latest) \
		and _integer(terms.get("customers"), 0, 1_000_000) and _integer(terms.get("multiple"), base, base + 3)


func _valid_save(data: Dictionary) -> bool:
	if not _integer(data.get("version"), 1, 1) or not _integer(data.get("day"), 1):
		return false
	if data.get("state") not in ["ready", "pending", "offer", "cooldown", "closed", "public"]:
		return false
	for key in ["boom", "repeat_founder", "inbound", "contacted"]:
		if not data.get(key) is bool:
			return false
	if not data.get("track") is String or data.track.length() > 64 or not data.get("reason") is String:
		return false
	if not _integer(data.get("until"), 0) or not data.get("deals") is Array or not data.get("offer") is Dictionary:
		return false
	var count: int = data.deals.size()
	if count > STAGES.size() or (data.state != "public" and (data.state == "closed") != (count == STAGES.size())):
		return false
	var advantages := int(data.boom) + int(data.repeat_founder)
	var earliest := 2
	if data.has("program"):
		var grant: Variant = data.program
		if not grant is Dictionary or grant.size()!=3 or not _integer(grant.get("day"),2,int(data.day)):
			return false
		if not _integer(grant.get("cash"),100,1_000_000) or not _integer(grant.get("equity"),1,49):
			return false
		earliest = int(grant.day)+1
	if data.has("intro_bonus") and (not _integer(data.intro_bonus,1,50) or count!=0 or not data.has("program") or not data.inbound or data.state!="pending"):
		return false
	for terms in data.deals:
		if not _valid_terms(terms, earliest, int(data.day), 5 + advantages):
			return false
		earliest = int(terms.day) + RETRY_DAYS + 1
	var open: bool = data.state in ["pending", "offer"]
	if open:
		if data.track.strip_edges().is_empty() or (data.inbound and not data.contacted):
			return false
	elif data.inbound or not data.track.is_empty():
		return false
	if data.state != "offer" and not data.offer.is_empty():
		return false
	if data.state != "cooldown" and not data.reason.is_empty():
		return false
	var days := int(data.until) - int(data.day)
	if count > 0 and data.day < earliest - 1 and data.state not in ["closed","public"]:
		if data.state != "cooldown" or data.reason != "signed":
			return false
	match data.state:
		"ready":
			return data.until == 0
		"closed","public":
			return data.until == 0 and not data.contacted
		"pending":
			var delay := 1 if data.inbound else 3 - advantages
			return days > 0 and days <= delay and data.until - delay >= earliest - 1
		"offer":
			return days > 0 and days <= OFFER_DAYS and _valid_terms(data.offer, earliest, int(data.day), 5 + advantages) \
				and data.offer.day + OFFER_DAYS == data.until
		"cooldown":
			if days < 1 or days > RETRY_DAYS:
				return false
			if data.reason == "signed":
				return count > 0 and data.until == earliest - 1 and not data.contacted
			return data.reason in PASSES or data.reason in ["expired", "declined", "pivot"]
	return false


func _terms(terms: Dictionary) -> Dictionary:
	var result := {"day":int(terms.day),"customers":int(terms.customers),"multiple":int(terms.multiple)}
	if terms.has("pricing"):
		var price: Dictionary = terms.pricing
		result.pricing = {"base":int(price.base),"minimum":int(price.minimum),"step":int(price.step)}
	return result


func restore(data: Dictionary) -> bool:
	if not _valid_save(data):
		return false
	boom = data.boom
	repeat_founder = data.repeat_founder
	day = int(data.day)
	state = data.state
	track = data.track
	_until = int(data.until)
	_reason = data.reason
	_inbound = data.inbound
	_contacted = data.contacted
	_offer = {} if data.offer.is_empty() else _terms(data.offer)
	_intro_bonus = int(data.get("intro_bonus",0))
	_program = {}
	if data.has("program"):
		_program = {"day":int(data.program.day),"cash":int(data.program.cash),"equity":int(data.program.equity)}
	_deals = []
	for terms in data.deals:
		_deals.append(_terms(terms))
	return true
