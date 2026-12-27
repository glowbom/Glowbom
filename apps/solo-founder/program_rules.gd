extends RefCounted
## Untrusted ZIPs and historical offers use the same bounds. Decode the old
## positional format once, then freeze explicit rules with each application.
const Config := preload("res://custom_config.gd")
const Startups := preload("res://startups.gd")
const Team := preload("res://team.gd")
const PROGRAM_LIMIT := 16
const TOPIC_LIMIT := 24
const METRICS := {
	"version":100, "customers":1000000, "score":100, "staff":4, "agents":12, "assigned":12,
	"users":10000000, "revenue":100000000, "retention":100, "stickiness":100,
}
const PROGRAM_DEFAULTS := {
	"badge":0, "tracks":[], "solo":false, "offer_days":2, "requirements":[], "sessions_per_day":1,
}
const DEMO := {
	"sessions":2, "earliest_day":1, "version":1, "customers":1, "score":0,
	"introduction":true, "bonus":0, "cash":0, "points":0,
}
const REWARD := {"points":0,"cash":0,"customers":0,"growth":0,"fallback":0}

static func number(value: Variant, low: int, high: int) -> bool:
	return (value is float or value is int) and value>=low and value<=high and int(value)==value

static func text(value: Variant, limit: int) -> bool:
	return value is String and not value.is_empty() and value.length()<=limit \
		and value.strip_edges()==value and value.strip_escapes()==value

static func color(value: Variant) -> bool:
	return value is String and value.length()==7 and value.begins_with("#") and value.substr(1).is_valid_html_color()

static func _whole(d: Dictionary) -> Dictionary:
	for key in d:
		if d[key] is float:
			d[key] = int(d[key])
	return d

static func _valid_requirements(paths: Variant) -> bool:
	if not paths is Array or paths.size()>12:
		return false
	for route in paths:
		if not route is Dictionary or route.is_empty():
			return false
		for key in route:
			var value: Variant = route[key]
			match key:
				"repeat":
					if not value is bool: return false
				"agent":
					if value not in Team.IDS: return false
				"duty":
					if value not in ["engineering","design","sales","consulting"]: return false
				"policy":
					if value not in ["remote","hybrid","office"]: return false
				_:
					if not METRICS.has(key) or not number(value,0,METRICS[key]): return false
	return true

static func _demo(data: Variant, count: int, duration: int, daily: int) -> Dictionary:
	if not data is Dictionary or not DEMO.has_all(data.keys()):
		return {}
	var d := DEMO.merged(data,true)
	d.sessions = data.get("sessions",mini(2,count))
	if not number(d.sessions,0,mini(count,duration*daily)) or not number(d.earliest_day,1,duration):
		return {}
	for key in ["version","customers","score"]:
		if not number(d[key],0,METRICS[key]):
			return {}
	if not d.introduction is bool or not number(d.bonus,0,50 if d.introduction else 0):
		return {}
	if not number(d.cash,0,1000000) or not number(d.points,0,100):
		return {}
	return _whole(d)

static func program(raw: Variant, index: int, count: int, legacy := false) -> Dictionary:
	if not raw is Dictionary or not raw.has_all(["name","color","cash","equity","review","duration","description"]):
		return {}
	if not text(raw.name,32) or not color(raw.color) or not text(raw.description,130):
		return {}
	if not number(raw.cash,100,1000000) or not number(raw.equity,1,49) or not number(raw.review,1,60) or not number(raw.duration,3,365):
		return {}
	var row: Dictionary = raw.duplicate(true)
	row.erase("topics")
	if legacy and row.size()==7 and index<4:
		row.merge(Config.defaults("programs").programs[index].duplicate(true))
	row.badge = row.get("badge",index)
	row.merge(PROGRAM_DEFAULTS.duplicate(true))
	if not number(row.sessions_per_day,1,15):
		return {}
	row.demo = _demo(row.get("demo",{}),count,int(row.duration),int(row.sessions_per_day))
	if row.size()!=8+PROGRAM_DEFAULTS.size() or not row.demo:
		return {}
	if not number(row.badge,0,15) or not number(row.offer_days,1,30) or not row.solo is bool:
		return {}
	if not row.tracks is Array or row.tracks.size()>Startups.ALL_IDS.size() or not _valid_requirements(row.requirements):
		return {}
	var tracks := []
	for id in row.tracks:
		if id not in Startups.ALL_IDS or id in tracks: return {}
		tracks.append(id)
	var viable: bool = not row.solo or row.requirements.is_empty()
	for path in row.requirements:
		_whole(path)
		if not path.has("duty") and not path.get("staff",0):
			viable = true
	return _whole(row) if viable else {}

static func topics(raw: Variant) -> Array:
	if not raw is Array or raw.is_empty() or raw.size()>TOPIC_LIMIT:
		return []
	var result := []
	for i in raw.size():
		var entry: Variant = raw[i]
		if not entry is Dictionary or not text(entry.get("title"),30) or not text(entry.get("lesson"),160):
			return []
		var t: Dictionary = entry.duplicate(true)
		if raw.size()==3 and t.size()==2:
			t.merge(Config.defaults("programs").topics[i].duplicate(true))
		t.merge({"hours":1,"mentor":{},"reward":{}})
		if t.size()!=5 or not number(t.hours,1,8) or not t.mentor is Dictionary or not t.reward is Dictionary:
			return []
		t.mentor.merge({"id":i%4,"name":"Visiting mentor","role":"Mentor"})
		if t.mentor.size()!=3 or not number(t.mentor.id,0,3) or not text(t.mentor.name,24) or not text(t.mentor.role,24):
			return []
		t.reward.merge(REWARD)
		if t.reward.size()!=REWARD.size() or not number(t.reward.points,0,100) or not number(t.reward.cash,0,1000000):
			return []
		if not number(t.reward.growth,0,500) or not number(t.reward.customers,0,1000000) or not number(t.reward.fallback,0,1000000):
			return []
		_whole(t.reward)
		_whole(t.mentor)
		result.append(_whole(t))
	return result

static func validate(data: Dictionary) -> String:
	if not data.get("programs") is Array or data.programs.is_empty() or data.programs.size()>PROGRAM_LIMIT:
		return "Include 1–16 entries in programs.json."
	var common := topics(data.get("topics"))
	if common.is_empty():
		return "Check the 1–24 shared lessons, mentors, lengths and rewards in PROGRAMS.txt."
	var names := []
	for i in data.programs.size():
		var item: Variant = data.programs[i]
		if not item is Dictionary: return "Each accelerator must be an object."
		var lessons := topics(item.topics) if item.has("topics") else common
		if lessons.is_empty():
			return "Check the lessons for program %d in PROGRAMS.txt."%(i+1)
		var row := program(item,i,lessons.size(),data.programs.size()==4)
		if row.is_empty() or row.name.to_lower() in names:
			return "Check the unique name, terms, requirements and Demo Day settings for program %d in PROGRAMS.txt."%(i+1)
		names.append(row.name.to_lower())
	return ""
