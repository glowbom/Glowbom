extends RefCounted
## Corporate events use the same clock as work. Costs are paid at booking.
## Keep the agreed reward and script even when a ZIP changes mid-event.
const Config := preload("res://custom_config.gd")
const KINDS := ["allhands","bar","hawaii"]
const AGENDAS := ["launch","care"]
const LIMITS := {
	"hours":[1,8],"base":[0,100000],"per_person":[0,10000],
	"min_people":[1,12],"min_cities":[1,3],"cooldown":[1,90],
	"points":[1,10],"retention":[1,25],"days":[1,14]
}
var last := {}
var celebrated := {}
var care := 0
var remaining := 0
var news := ""

static func _number(n: Variant, low: int, high: int) -> bool:
	return (n is int or n is float) and n>=low and n<=high and int(n)==n

static func _text(s: Variant, limit: int) -> bool:
	return s is String and not s.strip_edges().is_empty() and s.strip_escapes()==s and s.length()<=limit

static func _script(lines: Variant) -> bool:
	return lines is Array and lines.size()==3 and lines.all(func(s): return _text(s,72))

static func validate(rows: Dictionary) -> String:
	for kind in KINDS:
		var row: Dictionary = rows[kind]
		if not _text(row.title,24):
			return "Use a title of 1–24 characters for "+kind+"."
		for key in LIMITS:
			var bounds: Array = LIMITS[key]
			if not _number(row.get(key),bounds[0],bounds[1]):
				return "Use %d–%d for %s.%s."%[bounds[0],bounds[1],kind,key]
	for agenda in AGENDAS:
		if not _script(rows.allhands.lines[agenda]):
			return "Give each all-hands agenda three lines of 1–72 characters."
	return ""

func _milestone(sim) -> String:
	var old: Array = celebrated.get(sim.track,[0,0])
	if sim.product>old[0]:
		return "Version %d launch"%sim.product
	if sim.milestones>old[1]:
		return "%s paying %s"%[sim._count(sim.THRESHOLDS[sim.milestones-1]),sim.unit()]
	return ""

func _blocked(sim, kind: String, rule: Dictionary, cost: int) -> String:
	if sim.task or sim.status!="playing" or sim._has_story():
		return "Finish the current task or decision first."
	if sim.week in last.values():
		return "One event per day. Come back tomorrow."
	if last.has(kind) and last[kind]+rule.cooldown>sim.week:
		return "Next available on day %d."%(last[kind]+rule.cooldown)
	if sim.offices.headcount()<rule.min_people:
		return "Hire %d people across the company."%rule.min_people if rule.min_people>1 else "Hire your first teammate."
	if sim.offices.staffed()<rule.min_cities:
		return "Hire in %d different cities."%rule.min_cities
	if kind=="bar" and not _milestone(sim):
		return "Ship a release or reach a new customer milestone."
	if sim.cash<=cost+sim.offices.cost(sim.week):
		return "Keep enough cash for the event, payroll and rent."
	if kind=="allhands" and (sim.clock.elapsed<sim.clock.STARTS[1] or sim.clock.elapsed+rule.hours*60>sim.clock.STARTS[4]):
		return "Meet during work hours, %02d:00–%02d:00."%[sim.clock.schedule.work_start,sim.clock.schedule.work_end]
	return sim.clock.schedule_error("gathering",int(rule.hours))

func offer(sim, kind: String) -> Dictionary:
	var rule: Dictionary = Config.section("office").gatherings[kind]
	var cost := int(rule.base+rule.per_person*sim.offices.headcount())
	var occasion := _milestone(sim) if kind=="bar" else ""
	if not occasion:
		occasion = {"allhands":"Video meeting","bar":"Launch or milestone","hawaii":"Company getaway"}[kind]
	return {"kind":kind,"title":rule.title,"occasion":occasion,"hours":int(rule.hours),"cost":cost,
		"blocked":_blocked(sim,kind,rule,cost),"points":mini(sim.MAX_POINTS-sim.points,int(rule.points)),
		"retention":int(rule.retention),"days":int(rule.days)}

func reason(sim, item: Dictionary, agenda: String) -> String:
	if item.blocked:
		return item.blocked
	if agenda=="launch" and not item.points:
		return "Project points are full."
	if agenda=="care":
		if not sim.product:
			return "Launch a product first."
		if remaining and (care>item.retention or remaining>item.days or (care==item.retention and remaining==item.days)):
			return "Your current retention bonus is still active."
	return ""

func start(sim, kind: String, agenda: String) -> bool:
	if kind not in KINDS or agenda not in AGENDAS:
		return false
	var item := offer(sim,kind)
	if reason(sim,item,agenda):
		return false
	sim._start_task("gathering",item.hours)
	item.erase("blocked")
	item.erase("hours")
	item.agenda = agenda
	if kind=="allhands":
		item.lines = Config.section("office").gatherings.allhands.lines[agenda].duplicate()
	sim.task.event = item
	sim.cash -= item.cost
	sim._record("%s · %s · $%d booked"%[item.title,item.occasion,item.cost],false)
	return true

func finish(sim) -> Dictionary:
	var event: Dictionary = sim.task.event
	last[event.kind] = sim.week
	if event.kind=="bar":
		celebrated[sim.track] = [sim.product,sim.milestones]
	var points := 0
	var effect := ""
	if event.agenda=="launch":
		points = mini(event.points,sim.MAX_POINTS-sim.points)
		effect = "+%d project points"%points
	else:
		care = int(event.retention)
		remaining = int(event.days)
		effect = benefit()
	news = "%s · %s · %s"%[event.title,event.occasion,effect]
	return {"net":0,"added":0,"points":points,"title":news}

func benefit() -> String:
	return "+%d pp D7 retention for %d day%s"%[care,remaining,"s" if remaining!=1 else ""] if remaining else ""

func advance() -> void:
	news = ""
	remaining = maxi(0,remaining-1)
	if not remaining:
		care = 0

static func presentation(sim) -> Dictionary:
	var item: Dictionary = sim.task.event.duplicate()
	item.founder = sim.founder
	item.company = sim.name
	item.guests = sim.offices.guests()
	item.objects = Config.section("office").gatherings[item.kind].get("objects",[])
	if item.kind=="allhands":
		item.occasion = "Release planning" if item.agenda=="launch" else "Customer care"
	return item

static func valid_task(task: Dictionary) -> bool:
	if task.size()!=3 or not task.get("event") is Dictionary:
		return false
	var item: Dictionary = task.event
	if item.get("kind") not in KINDS or item.get("agenda") not in AGENDAS:
		return false
	if not _text(item.get("title"),24) or not _text(item.get("occasion"),64) or not _number(item.get("cost"),0,220000):
		return false
	if not _number(item.get("points"),0,10) or not _number(item.get("retention"),1,25) or not _number(item.get("days"),1,14):
		return false
	return (item.size()==9 and _script(item.get("lines"))) if item.kind=="allhands" else item.size()==8

func to_dict() -> Dictionary:
	return {"last":last.duplicate(),"celebrated":celebrated.duplicate(true),"care":care,"remaining":remaining,"news":news}

func restore(data: Variant, day: int, tracks: Array) -> bool:
	if not data is Dictionary or data.size()!=5 or not data.get("last") is Dictionary or not data.get("celebrated") is Dictionary:
		return false
	if not _number(data.get("care"),0,25) or not _number(data.get("remaining"),0,14) or (data.care>0)!=(data.remaining>0):
		return false
	if not data.get("news") is String or (data.news and not _text(data.news,160)):
		return false
	for kind in data.last:
		if kind not in KINDS or not _number(data.last[kind],1,day):
			return false
		last[kind] = int(data.last[kind])
	for track in data.celebrated:
		var entry: Variant = data.celebrated[track]
		if track not in tracks or not entry is Array or entry.size()!=2 or not _number(entry[0],1,1000000) or not _number(entry[1],0,4):
			return false
		celebrated[track] = [int(entry[0]),int(entry[1])]
	care = int(data.care)
	remaining = int(data.remaining)
	news = data.news
	return true
