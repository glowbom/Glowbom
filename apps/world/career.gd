extends RefCounted
## A copy owns its own best finishes. Only a new crossing advances the journey.

var rules: Dictionary
var records: Array = []
var points := 0
var owned := 0
var crossing := 1
var replay := false
var reverse := false
var clock := 0.0
var remaining := 0.0
var capacity := 0.0
var extra_speed := 0.0
var grip := 1.0
var gold := 0.0
var silver := 0.0
var title := ""
var look := {}
var weather: Dictionary
var start_weather := 0
var entries: Array = []
var hit: Array = []
var result := {}
const COURSES := ["bridge","bridgeBack","city","cityBack","full","fullBack",
	"bay","bayBack","waterfront","waterfrontBack","both","bothBack"]
const MARKERS := {"bridge":3,"city":3,"full":5,"bay":3,"waterfront":5,"both":7}
var course := "bridge"
var route := "bridge"
var split := 0.0
var mason := 0.0
var best := {}
var quiet := false
var destination := ""
# A filmed walk reuses the two crossing slots and the common medal rules.
var custom_map := false

func _init(config: Dictionary, state: Dictionary = {}) -> void:
	rules = config.game
	custom_map = config.has("map")
	# Preserve each supplied setting when opening a race from an older version.
	var defaults: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://starter.json")).config.game
	for section in ["routes","hero","animation","movement"]:
		if not rules.has(section):
			rules[section] = {}
		rules[section].merge(defaults[section])
	for i in rules.weather.size():
		if rules.weather[i].time == config.time:
			start_weather = i
	for record in state.get("records",[]):
		if not record is Dictionary or not record.get("medal") in ["bronze","silver","gold"]:
			break
		if not record.has("time") or float(record.time) <= 0:
			break
		# Before routes were introduced every other crossing came back from Marin.
		if not record.get("course") in COURSES or (custom_map and not allowed(record.course)):
			record.course = COURSES[records.size()%2]
		records.append(record)
		_note_best(record)
	points = maxi(0,int(state.get("points",0)))
	owned = clampi(int(state.get("owned",0)),0,rules.upgrades.size())
	var saved_result = state.get("result")
	var number := int(state.get("crossing",records.size()+1))
	var finished: bool = saved_result is Dictionary and saved_result.has_all(
		["time","best","medal","title","celebrate","purchased","earned","improved"])
	var repeat: bool = state.get("replay",false) == true and number >= 1 and number <= records.size()
	if repeat or (finished and number == records.size() and number > 0):
		_start(number,repeat)
		if finished:
			result = saved_result
	else:
		var saved: String = str(state.get("course", ""))
		_start(records.size()+1,false, saved if allowed(saved) else "")
	clock = maxf(0.0,float(state.get("time",0.0)))
	if route in ["full","both"]:
		split = clampf(float(state.get("split",0)),0,clock)
	if route in ["waterfront","both"]:
		mason = clampf(float(state.get("mason",0)),0,clock)
	remaining = clampf(float(state.get("energy",1.0)),0,1)*capacity
	for index in state.get("hit",[]):
		if int(index) >= 0 and int(index) < entries.size():
			hit.append(int(index))
	for milestone in rules.titles:
		if int(milestone.crossings) <= records.size():
			title = milestone.name

func weather_for(number: int) -> Dictionary:
	return rules.weather[(start_weather + number - 1) % rules.weather.size()]

func _note_best(record: Dictionary) -> void:
	best[record.course] = minf(best.get(record.course, INF), record.time)

func allowed(choice: String) -> bool:
	if not choice in COURSES:
		return false
	var kind := choice.trim_suffix("Back")
	if kind == "bridge":
		return true
	if custom_map or records.size() < rules.routes[kind].unlock:
		return false
	if kind == "full":
		return best.has("city") and best.has("cityBack")
	if kind == "waterfront":
		return best.has("bay") or best.has("bayBack")
	if kind == "both":
		return best.has("waterfront") or best.has("waterfrontBack")
	return true

func suggested() -> String:
	if records.is_empty():
		return "bridge"
	var last: String = records.back().course
	if last.trim_suffix("Back") in ["bay","waterfront","both"]:
		if allowed("both") and not best.has("both") and not best.has("bothBack"):
			return "both"
		if allowed("waterfront") and not best.has("waterfront") and not best.has("waterfrontBack"):
			return "waterfront"
		return COURSES[COURSES.find(last) ^ 1]
	if allowed("full") and not best.has("full"):
		return "full"
	if allowed("city"):
		if not best.has("city"):
			return "city"
		if not best.has("cityBack"):
			return "cityBack"
	return COURSES[COURSES.find(last) ^ 1]

func _start(number: int, is_replay: bool, choice := "") -> void:
	crossing = number
	replay = is_replay
	if crossing <= records.size():
		course = records[crossing-1].course
	elif choice != "":
		course = choice
	else:
		course = COURSES[(number-1)%2]
	reverse = course.ends_with("Back")
	route = course.trim_suffix("Back")
	# Replays keep the same obstacles, including a quiet first exploration.
	quiet = rules.routes.quietFirst and route != "bridge" and not best.has(course)
	if crossing <= records.size():
		quiet = records[crossing-1].get("quiet",false)
	weather = weather_for(crossing)
	clock = 0.0
	split = 0.0
	mason = 0.0
	hit.clear()
	result = {}
	_equipment()
	remaining = capacity
	var cut: float = rules.difficulty.seconds * (number-1)
	var target: Dictionary = rules.medals if route == "bridge" else rules.routes[route]
	gold = maxf(target.gold * rules.difficulty.minimum, target.gold - cut)
	silver = maxf(target.silver * rules.difficulty.minimum, target.silver - cut)
	entries.clear()
	if quiet:
		return
	var first := number
	for actor in rules.characters:
		if number >= int(actor.first):
			first = mini(first,int(actor.first))
			for i in int(actor.count):
				entries.append(actor)
	var base := entries.size()
	var limit := int(rules.difficulty.maxCharacters)
	if base > limit:
		entries.resize(limit)
	elif base > 0:
		var extra := floori(float(number-first)/rules.difficulty.extraEvery)
		for i in mini(limit-base,extra):
			entries.append(entries[i % base])

func _equipment() -> void:
	look = {}
	extra_speed = 0.0
	capacity = rules.stamina
	grip = weather.grip
	for i in owned:
		var item: Dictionary = rules.upgrades[i]
		look.merge(item.look,true)
		extra_speed += item.speed
		capacity += item.stamina
		grip = minf(1,grip + item.grip)

func speed(sprint: bool, moving: bool, delta: float) -> float:
	var pace: float = rules.walkSpeed
	if sprint and moving:
		pace = rules.runSpeed if remaining > 0 else rules.tiredSpeed
		remaining = maxf(0,remaining - delta)
	else:
		remaining = minf(capacity,remaining + rules.recovery * delta)
	# Limit travel per physics tick to keep the capsule on narrow hairpins.
	return minf(20.0, (pace + extra_speed) * weather.speed)

func collect(index: int) -> float:
	if index < 0 or index >= entries.size() or index in hit:
		return 0.0
	hit.append(index)
	var cost: float = entries[index].seconds
	clock += cost
	return cost

func finish() -> void:
	if not result.is_empty() or clock <= 0:
		return
	var total := snappedf(clock,0.01)
	var medal := "gold" if total <= gold else ("silver" if total <= silver else "bronze")
	var earned := int(rules.points.finish) + floori(maxf(0,silver-total)*rules.points.perSecond)
	points += earned
	var record := {"time":total, "medal":medal, "course":course, "quiet":quiet}
	if split > 0:
		record.split = split
	if mason > 0:
		record.mason = mason
	var improved := not replay or total < float(records[crossing-1].time)
	var unlocked := ""
	var celebrate := false
	var new_routes: Array = []
	var available := COURSES.filter(allowed)
	if not replay:
		records.append(record)
		for item in rules.titles:
			if crossing == int(item.crossings):
				title = item.name
				unlocked = title
				celebrate = item.celebrate
	elif improved:
		records[crossing-1] = record
	_note_best(record)
	for option: String in COURSES:
		if not option.ends_with("Back") and option not in available and allowed(option):
			new_routes.append(option)
	result = {"time":total,"medal":medal,"best":records[crossing-1].time,
		"earned":earned,"title":unlocked,"celebrate":celebrate,"improved":improved,"purchased":"",
		"unlocked":new_routes}

func buy() -> bool:
	if result.is_empty() or result.purchased != "" or owned >= rules.upgrades.size():
		return false
	var upgrade: Dictionary = rules.upgrades[owned]
	if points < int(upgrade.price):
		return false
	points -= int(upgrade.price)
	owned += 1
	result.purchased = upgrade.name
	_equipment()
	return true

func advance(choice := "") -> bool:
	if result.is_empty() or (choice != "" and not allowed(choice)):
		return false
	_start(records.size()+1,false,choice)
	return true

func select_course(choice: String) -> bool:
	if not result.is_empty() or not allowed(choice):
		return false
	_start(records.size()+1,false,choice)
	return true

# Free runs can use any part of the connected trail without starting
# a crossing, spending points or recording a result.
func explore(place: String, choice: String) -> void:
	destination = place
	course = choice
	route = choice.trim_suffix("Back")
	reverse = choice.ends_with("Back")
	entries.clear()
	clock = 0
	mason = 0
	split = 0
	remaining = capacity

func retry(number: int) -> bool:
	if number < 1 or number > records.size():
		return false
	_start(number,true)
	return true

# This state is local to the player. It never enters config or the setup ZIP.
func snapshot() -> Dictionary:
	return {"records":records, "points":points, "owned":owned, "crossing":crossing,
		"course":course, "split":split, "mason":mason,
		"replay":replay, "result":null if result.is_empty() else result, "time":clock,
		"energy":remaining/capacity, "hit":hit}

func display() -> Dictionary:
	var data := snapshot()
	data.merge({"weather":weather.time, "nextWeather":weather_for(records.size()+1).time,
		"allowed":COURSES.filter(allowed), "suggested":suggested(), "best":best, "quiet":quiet,
		"markers":MARKERS[route], "markerCounts":MARKERS, "destination":destination,
		"gold":gold, "silver":silver, "title":title, "finished":records.size()})
	return data
