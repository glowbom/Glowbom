extends RefCounted
## All legs use the existing saved minute and reservation. No second
## simulation clock, bills or focus rewards. Only office days take this route.
const Config := preload("res://custom_config.gd")
const Clock := preload("res://day_clock.gd")
const Workforce := preload("res://workforce.gd")

static func time(minute: float) -> String:
	var n := roundi(minute)
	return "%02d:%02d"%[7+floori(n/60.),n%60]

static func _leg(scene: String, key: String, start: float, end: float, now: float,
		label: String, next: String, hint: String) -> Dictionary:
	return {"scene":scene,"key":key,"end":end,"progress":clampf(inverse_lerp(start,end,now),0.,1.),
		"label":label,"next":next,"hint":hint}

static func _ride(key: String, start: float, end: float, now: float, origin: String,
		destination: String, next: String, mode := "tram") -> Dictionary:
	var on_foot := key in ["to_cafe","from_cafe"]
	var scene := "car" if mode=="car" and not on_foot else "transit"
	var line: String = Config.section("office").journey[scene].name
	var label := "On foot" if on_foot else ("Driving" if scene=="car" else "Tram ride")
	var stop := _leg(scene,key,start,end,now,label,next,
		"%s  →  %s    ·    Arrive %s"%[origin,destination,time(end)])
	stop.direction = "To "+next.to_lower()
	if not on_foot:
		stop.hint = line+"    /    "+stop.hint
	return stop

# Match the precision of the saved clock even when a short break
# splits into fractional minutes or a coffee starts mid-minute.
static func _boundary(minute: float) -> float:
	return roundi(minute*1000.)/1000.

static func _terrace(now: float, start: float, end: float, coffee: bool, office: String, rules: Dictionary) -> Dictionary:
	var cafe: String = rules.cafe.name
	# Cap each walk to leave at least half the reservation at the table.
	var travel := minf(rules.to_cafe,(end-start)*.25)
	var arrival := _boundary(start+travel)
	var leave := _boundary(end-travel)
	if now<arrival:
		return _ride("to_cafe",start,arrival,now,office,cafe,"Café")
	if now>=leave:
		return _ride("from_cafe",leave,end,now,cafe,office,"Office")
	return _leg("cafe","coffee" if coffee else "terrace",arrival,leave,now,
		"Coffee" if coffee else "Lunch out","Leave café",cafe)

static func current(sim) -> Dictionary:
	var clock: Clock = sim.clock
	var task: Dictionary = sim.task
	var now := clock.elapsed
	if task.get("id")=="gathering":
		var event: Dictionary = task.event
		var label: String = {"allhands":"All-hands","bar":"Rooftop","hawaii":Config.section("office").flight.retreat.short}[event.kind]
		var agenda := "Release planning" if event.agenda=="launch" else "Customer care"
		return _leg("allhands" if event.kind=="allhands" else "gathering",event.kind,task.start,sim.task_end(),now,
			label,"Finish",event.occasion+"   /   "+agenda)
	var rules: Dictionary = Config.section("office").journey
	var team: Workforce = sim.workforce
	if task.get("session",{}).get("coffee",false):
		return _terrace(now,task.start,sim.task_end(),true,team.office_name(),rules)
	if not team.office_day(sim.week) or now>=clock.BEDTIME or task.get("id") in ["meet","call"]:
		return {}
	var times := clock.STARTS
	var office := team.office_name()
	if now<times[1]:
		var depart: float = times[1]-minf(rules.to_work,times[1]*.75)
		if now<depart:
			return _leg("home","wake",0.,depart,now,"At home","Leave home",
				"%s at %s    /    %s"%["Drive" if team.transport()=="car" else "Tram",time(depart),office])
		return _ride("commute",depart,times[1],now,"Home",office,"Office",team.transport())
	if now>=times[2] and now<times[3] and team.lunch_place()=="terrace":
		return _terrace(now,times[2],times[3],false,office,rules)
	if now>=times[4] and now<times[5]:
		# Short custom breaks scale both legs in proportion. The workout
		# always gets at least half of the original exercise interval.
		var scale := minf(1.,(times[5]-times[4])*.5/(rules.to_gym+rules.to_home))
		var arrival := _boundary(times[4]+rules.to_gym*scale)
		var leave := _boundary(times[5]-rules.to_home*scale)
		var gym: String = rules.gym.name
		if now<arrival:
			return _ride("to_gym",times[4],arrival,now,office,gym,"Gym",team.transport())
		if now<leave:
			return _leg("gym","workout",arrival,leave,now,"At the gym","Go home",
				"%s    ·    Train until %s    ·    Home at %s"%[gym,time(leave),time(times[5])])
		return _ride("homebound",leave,times[5],now,gym,"Home","Home",team.transport())
	return {}
