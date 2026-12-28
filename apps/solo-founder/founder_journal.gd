extends RefCounted
## Optional contracts follow active product days. Opening a panel never rolls a
## new opportunity. A booked challenge keeps its original terms across packs.
const Config := preload("res://custom_config.gd")
const Startups := preload("res://startups.gd")
const Goals := preload("res://founder_goals.gd")
const GOALS := ["quality","grow","expand","operations"]
const STATES := ["offer","active","won","missed"]
var path := ""
var tracks := {}

static func opening_capital(track: String) -> int:
	var base: int = Config.section("gameplay").economy.starting_cash
	# Existing packs may have set a specific common opening balance.
	if base!=Config.defaults("gameplay").economy.starting_cash:
		return base
	return int(Config.section("campaigns").tracks[track].capital)

# Checked on the first night of the company. A pivot never restarts day 1.
static func debut(track: String) -> Dictionary:
	var settings := Config.section("campaigns")
	var row: Dictionary = settings.tracks[track]
	if not settings.events or not settings.debut_discount_pct or not row.cases.any(func(c): return c.stake>0):
		return {}
	return {"title":row.debut,"score":maxi(row.debut_score,Config.section("gameplay").economy.minimum_score),
		"percent":int(settings.debut_discount_pct)}

static func debut_hint(track: String) -> String:
	var goal := debut(track)
	if not goal: return ""
	return "%s. End day 1 with a live score of %d+ for %d%% off your first stake."%[goal.title,goal.score,goal.percent]

static func _number(n: Variant, lo: int, hi: int) -> bool:
	return (n is float or n is int) and n>=lo and n<=hi and int(n)==n

static func _line(s: Variant, max_len: int) -> bool:
	return s is String and not s.strip_edges().is_empty() and s.strip_escapes()==s and s.length()<=max_len

static func _case_ok(c: Variant) -> bool:
	if not c is Dictionary or c.size()!=9 or c.get("goal") not in GOALS:
		return false
	var maximum := 100 if c.goal=="quality" else (100000 if c.goal=="grow" else 1)
	return _line(c.get("title"),40) and _line(c.get("pitch"),200) and _line(c.get("win"),140) \
		and _line(c.get("miss"),140) and _number(c.get("days"),1,10) and _number(c.get("target"),1,maximum) \
		and _number(c.get("stake"),0,1000000) and _number(c.get("prize"),1,5000000) and c.prize>c.stake

static func validate(data: Dictionary) -> String:
	if not data.get("narration") is bool or not data.get("events") is bool or not data.get("tracks") is Dictionary:
		return "Keep narration, events and tracks in campaigns.json."
	if not _number(data.get("debut_discount_pct"),0,100):
		return "Use 0–100 for debut_discount_pct."
	for id in Startups.ALL_IDS:
		var row: Variant = data.tracks.get(id)
		if not row is Dictionary or not _number(row.get("capital"),1,10000000) or not _line(row.get("opening"),180) or not _line(row.get("source"),70):
			return "Check opening, source and capital in campaigns.tracks."+id
		if not _line(row.get("debut"),56) or not _number(row.get("debut_score"),1,100):
			return "Check debut and debut_score in campaigns.tracks."+id
		if not row.get("cases") is Array or row.cases.size()>8:
			return "Use at most eight cases for "+id
		for c in row.cases:
			if not _case_ok(c):
				return "Check the goal, deadline, stake, prize and text in campaigns.tracks."+id+".cases."
	return ""

func active(sim) -> Dictionary:
	var record: Dictionary = tracks.get(sim.track,{})
	if not record.get("deal"):
		return {}
	var row: Dictionary = record.deal.duplicate()
	var remaining: int = record.left
	row.credit = record.get("credit",0)
	row.stake = int(row.stake)-int(row.credit)
	row.merge({"state":record.state,"left":remaining,"baseline":record.baseline})
	return row

func _conclude(sim, message: String) -> void:
	var record: Dictionary = tracks[sim.track]
	record.erase("credit")
	record.deal = {}
	record.left = 0
	record.baseline = 0
	record.state = ""
	record.wait = randi_range(2,4)
	sim._record(message,false)

func decide(sim, choice: String) -> bool:
	if sim.status!="playing" or sim.task or sim.dilemma() or sim.clock.elapsed>sim.clock.BEDTIME:
		return false
	var c := active(sim)
	if not c:
		return false
	var record: Dictionary = tracks[sim.track]
	if choice=="pass" and c.state=="offer":
		_conclude(sim,"Passed · "+c.title)
	elif choice=="accept" and c.state=="offer" and sim.cash>c.stake:
		sim.cash -= int(c.stake)
		record.state = "active"
		record.left = int(c.days)
		record.baseline = _measure(sim,c.goal)
		sim._record("%s · $%s committed for %d days"%[c.title,sim._count(int(c.stake)),c.days],false)
	elif choice=="collect" and c.state=="won":
		sim.cash += int(c.prize)
		_conclude(sim,"+$%s · %s"%[sim._count(int(c.prize)),c.win])
	elif choice=="close" and c.state=="missed":
		_conclude(sim,c.miss)
	else:
		return false
	return true

func _measure(sim, goal: String) -> int:
	match goal:
		"quality": return sim.product
		"grow": return sim.customers
		"expand": return sim.capacity
		_: return 0

func achieved(sim, c: Dictionary) -> bool:
	match c.goal:
		"quality": return sim.product>c.baseline and sim.rating>=c.target
		"operations": return sim.jobs.has("hosting")
		_: return _measure(sim,c.goal)>=c.baseline+c.target

func advance(sim) -> void:
	if not sim.product or sim.status!="playing":
		return
	var settings := Config.section("campaigns")
	var cases: Array = settings.tracks[sim.track].cases
	var record: Dictionary = tracks.get(sim.track,{})
	if record and record.deal:
		if record.state in ["won","missed"]:
			return
		record.left -= 1
		if record.state=="active" and achieved(sim,active(sim)):
			record.state = "won"
			sim._record("Won · "+record.deal.win,false)
		elif record.left<=0:
			if record.state=="offer":
				_conclude(sim,"Offer expired · "+record.deal.title)
			else:
				record.state = "missed"
				sim._record("Missed · "+record.deal.miss,false)
		return
	if not settings.events or not cases:
		return
	var debut_goal := debut(sim.track) if not record and sim.week==2 else {}
	var sponsor: bool = not debut_goal.is_empty() and sim.rating>=debut_goal.score
	if not record:
		record = {"seen":[],"wait":1 if sponsor else randi_range(1,2),"deal":{},"left":0,"baseline":0,"state":""}
		tracks[sim.track] = record
	if record.wait>0:
		record.wait -= 1
		if record.wait>0:
			return
	var choices := []
	for i in cases.size():
		if i in record.seen: continue
		var c: Dictionary = cases[i]
		if c.goal=="expand" and sim.capacity>=sim.MAX_SHOPS: continue
		if c.goal=="grow" and sim.customers+c.target>sim.MAX_SHOPS: continue
		choices.append(i)
	if choices:
		if sponsor:
			var paid := choices.filter(func(i): return cases[i].stake>0)
			if paid: choices = paid
		var index: int = choices.pick_random()
		record.seen.append(index)
		record.deal = cases[index].duplicate()
		record.state = "offer"
		record.left = 2
		if sponsor and record.deal.stake:
			record.credit = roundi(record.deal.stake*debut_goal.percent/100.)
			sim._record("Day 1 · "+debut_goal.title+" · "+str(debut_goal.percent)+"% off the stake for "+record.deal.title,false)
		else:
			sim._record("New offer · "+record.deal.title,false)

func to_dict() -> Dictionary:
	return {"path":path,"tracks":tracks.duplicate(true)}

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.size()!=2 or data.get("path") not in Goals.PATHS or not data.get("tracks") is Dictionary:
		return false
	var copy: Dictionary = data.tracks.duplicate(true)
	for id in copy:
		var row: Variant = copy[id]
		if id not in Startups.ALL_IDS or not row is Dictionary or row.size()!=(7 if row.has("credit") else 6) or not row.get("seen") is Array or row.seen.size()>8:
			return false
		var seen := []
		for n in row.seen:
			if not _number(n,0,7) or int(n) in seen: return false
			seen.append(int(n))
		row.seen = seen
		for field in ["wait","baseline","left"]:
			if not _number(row.get(field),0,1000000 if field=="baseline" else 10): return false
			row[field] = int(row[field])
		if not row.get("deal") is Dictionary: return false
		if row.has("credit"):
			if not row.deal or not _number(row.deal.get("stake"),1,1000000) or not _number(row.credit,0,row.deal.stake) or seen.size()!=1: return false
			row.credit = int(row.credit)
		if row.deal:
			if not _case_ok(row.deal) or row.get("state") not in STATES: return false
			if row.wait or not seen: return false
			if row.state=="offer" and (row.baseline or row.left not in [1,2]): return false
			if row.state=="active" and (row.left<1 or row.left>row.deal.days): return false
			if row.state=="missed" and row.left!=0: return false
			if row.state=="won" and row.left>=row.deal.days: return false
			if row.deal.goal=="operations" and row.baseline: return false
		elif row.get("state")!="" or row.left or row.baseline or row.wait>4:
			return false
	path = data.path
	tracks = copy
	return true
