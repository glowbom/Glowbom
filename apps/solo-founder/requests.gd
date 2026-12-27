extends RefCounted
## Requests follow the founder's career. Only a completed sketch release pays.
const Config := preload("res://custom_config.gd")
const Startups := preload("res://startups.gd")
const TEXT_LIMITS := {"title":34, "investor":42, "pitch":120}
const TERMS := {"version":[1,6], "score":[50,100], "cash":[1,100000]}

# A single payment date per track survives a pivot, sale or pack reorder.
var _paid := {}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and value>=low and value<=high and int(value)==value

static func validate(data: Dictionary) -> String:
	if not _whole(data.get("period_days"),1,30) or not _whole(data.get("count"),1,Startups.NEW_IDS.size()):
		return "Use whole numbers for requests.period_days (1–30) and count (1–%d)."%Startups.NEW_IDS.size()
	var ids := Startups.NEW_IDS
	if not data.get("rotation") is Array or data.rotation.size()!=ids.size():
		return "Include each new startup ID once in requests.rotation."
	if not data.get("offers") is Dictionary or data.offers.size()!=ids.size():
		return "Provide one offer per new startup in requests.offers."
	for id: String in ids:
		if id not in data.rotation:
			return "Include "+id+" once in requests.rotation."
		if not data.offers.get(id) is Dictionary:
			return "Include requests.offers."+id+"."
		var item: Dictionary = data.offers[id]
		for key: String in TEXT_LIMITS:
			var value: Variant = item.get(key)
			if not value is String or not value.strip_edges() or value.strip_escapes()!=value or value.length()>TEXT_LIMITS[key]:
				return "Use 1–%d characters on one line for requests.offers.%s.%s."%[TEXT_LIMITS[key],id,key]
		for key: String in TERMS:
			if not _whole(item.get(key),TERMS[key][0],TERMS[key][1]):
				return "Set requests.offers.%s.%s to a whole number from %d to %d."%[id,key,TERMS[key][0],TERMS[key][1]]
	return ""

func info(day: int) -> Dictionary:
	var settings := Config.section("requests")
	var span := int(settings.period_days)
	var count := int(settings.count)
	var start := day-(day-1)%span
	var deadline := start+span-1
	@warning_ignore("integer_division")
	var offset := ((start-1)/span)*count
	var rows := []
	for index in count:
		var track: String = settings.rotation[(offset+index)%settings.rotation.size()]
		var item: Dictionary = settings.offers[track]
		rows.append({
			"track":track, "title":item.title, "investor":item.investor, "pitch":item.pitch,
			"version":int(item.version), "score":int(item.score), "cash":int(item.cash),
			"paid":_paid.get(track,0)>=start, "deadline":deadline,
		})
	return {"start":start, "end":deadline, "rows":rows}

func find(day: int, track: String) -> Dictionary:
	for row: Dictionary in info(day).rows:
		if row.track==track:
			return row
	return {}

func preview(day: int, track: String, version: int, score: int) -> Dictionary:
	var row := find(day,track)
	if not row or row.paid:
		return {}
	if version<row.version or score<row.score:
		return {"cash":0, "message":"Grant needs v%d+ and %d/100 by day %d"%[row.version,row.score,row.deadline]}
	var name: String = row.investor.get_slice("·",0).strip_edges()
	var grant := "Grant +$%d"%row.cash
	if name and name.length()<=24:
		grant += " from "+name
	return {"cash":row.cash, "message":grant}

func complete(day: int, track: String, version: int, score: int) -> Dictionary:
	var result := preview(day,track,version,score)
	if result.get("cash",0)>0:
		_paid[track] = day
	return result

func to_dict() -> Dictionary:
	return _paid.duplicate()

func restore(data: Variant, day: int) -> bool:
	if not data is Dictionary or data.size()>Startups.NEW_IDS.size():
		return false
	var loaded := {}
	for key in data:
		if key not in Startups.NEW_IDS or not _whole(data[key],1,day):
			return false
		loaded[key] = int(data[key])
	_paid = loaded
	return true
