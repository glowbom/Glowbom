extends RefCounted
## Narrative packs supply plain text and pictures. All save IDs, task effects,
## customer thresholds and rewards remain in the simulation.
const Config := preload("res://custom_config.gd")
const Locations := preload("res://locations.gd")
const Startups := preload("res://startups.gd")
const Team := preload("res://team.gd")
const CARD := {
	"title": 24, "short": 10, "sector": 14, "company": 25, "pitch": 120,
	"first_action": 64, "question": 98, "customer": 42, "request": 150, "plan": 150,
}
const MARKET := {"unit": 14, "event": 32, "pitch": 96, "rollout": 96, "gig": 96, "contract": 96}
const INTRO := {
	"scene": 64, "voice": 40, "first": 180, "repeat": 180,
	"inbox": 64, "message": 180, "chat": 64, "speaker": 40, "reply": 180,
}
const DECISION := {"title": 38, "text": 200, "primary": 30, "other": 30}

static func context(founder: String, company: String) -> Dictionary:
	var balance := str(int(Config.section("gameplay").economy.starting_cash))
	for index in range(balance.length()-3,0,-3):
		balance = balance.insert(index,",")
	return {"starting_cash":"$"+balance,"founder": founder, "company": company, "agent": Team.NAMES[0],
		"location": Locations.title()}

# Substitute each named token once in the original string. A name like
# "50% {company}" stays literal, even when inserted in another character's line.
static func render(template: String, values: Dictionary) -> String:
	var start := 0
	var text := ""
	while true:
		var left := template.find("{", start)
		if left < 0:
			break
		var right := template.find("}", left + 1)
		if right < 0:
			break
		var key := template.substr(left + 1, right - left - 1)
		text += template.substr(start, left - start)
		text += values.get(key, template.substr(left, right - left + 1))
		start = right + 1
	return text + template.substr(start)

static func _text(value: Variant, limit: int, multiline := false) -> bool:
	if not value is String or value.length() > limit or value.strip_edges().is_empty():
		return false
	for i in value.length():
		if value.unicode_at(i) < 32 and not (multiline and value[i] == "\n"):
			return false
	return true

static func _fields(path: String, data: Variant, limits: Dictionary) -> String:
	if not data is Dictionary:
		return path + " must be an object."
	for field in limits:
		var multiline: bool = path == "story.prologue" and field in ["first", "repeat", "message", "reply"]
		if not _text(data.get(field), limits[field], multiline):
			return "%s.%s needs text of 1–%d characters." % [path, field, limits[field]]
	return ""

static func _lines(value: Variant, count: int, limit: int) -> bool:
	if not value is Array or value.size() != count:
		return false
	for item in value:
		if not _text(item, limit):
			return false
	return true

# Called on fully merged sections. The importer checks unknown keys and types
# during the merge. Arrays are replaced whole, so check every inner value too.
static func validate(startups: Dictionary, story: Dictionary, images: Dictionary) -> String:
	var night := _fields("story.night", story.get("night"), {"title":20,"sleep":24,"morning":38,"subtitle":72})
	if night:
		return night
	var error := _fields("story.prologue", story.get("prologue"), INTRO)
	if error:
		return error
	if not story.get("milestones") is Dictionary:
		return "story.milestones must contain the customer stories."
	var meetings: Variant = story.get("meetings")
	error = _fields("story.meetings", meetings, {"comparing": 80, "greeting": 80})
	if error:
		return error
	if not meetings.get("welcome") is Dictionary or not meetings.get("chats") is Dictionary:
		return "Each startup needs a meeting welcome and chats."
	if not _lines(meetings.get("answers"), 12, 72):
		return "story.meetings.answers needs 12 replies of 1–72 characters."
	return _catalog(startups, story.milestones, meetings, images, Startups.IDS, "startups.")


static func validate_ventures(ventures: Dictionary, images: Dictionary) -> String:
	var story := {}
	var meetings := {"welcome":{}, "chats":{}}
	for id in Startups.NEW_IDS:
		var path: String = "ventures." + id
		var row: Variant = ventures.get(id)
		var error := _fields(path, row, {"advice":95,"review":95})
		if error:
			return error
		story[id] = row.get("milestones")
		meetings.welcome[id] = row.get("welcome")
		meetings.chats[id] = row.get("chats")
		error = _fields(path+".names",row.get("names"),{"card":17,"order":17,"time":17,"save":17})
		if error:
			return error
		if not _lines(row.get("audiences"),4,18):
			return path+".audiences needs four labels, up to 18 characters each."
		if not row.get("briefs") is Array or row.briefs.size()!=6:
			return path+".briefs needs six releases."
		for brief in row.briefs:
			if not _lines(brief,2,115) or brief[0].length()>28:
				return path+".briefs needs [title, request] pairs of up to 28 and 115 characters."
		var demo: Variant = row.get("demo")
		error = _fields(path+".demo",demo,{"title":20,"flag":10,"setting":10,"hint":60,"result":22})
		if error:
			return error
		if not _lines(demo.get("names"),3,16) or not _lines(demo.get("action"),3,10) or not _lines(demo.get("options"),3,10):
			return path+".demo needs three names (16 chars), three actions and three options (10 chars)."
		for field in ["bg","accent"]:
			var color: Variant = demo.get(field)
			if not color is String or color.length()!=7 or not color.begins_with("#") or not Color.html_is_valid(color):
				return path+".demo."+field+" must be a #RRGGBB color."
	return _catalog(ventures,story,meetings,images,Startups.NEW_IDS,"ventures.")


static func _catalog(startups: Dictionary, milestones: Dictionary, meetings: Dictionary, images: Dictionary, ids: Array, prefix: String) -> String:
	var error := ""
	for id in ids:
		var path: String = prefix + id
		var card: Variant = startups.get(id)
		error = _fields(path, card, CARD)
		if error:
			return error
		error = _fields(path + ".market", card.get("market"), MARKET)
		if error:
			return error
		if not _lines(card.get("ideas"), 4, 120):
			return path + ".ideas needs four pitches of 1–120 characters."
		if not card.get("image") is String or (card.image != "" and not images.get(card.image) is Texture2D):
			return path + ".image must be empty or name a picture in images/."
		if not milestones.get(id) is Dictionary:
			return "story.milestones." + id + " needs four decisions."
		for key in ["1", "25", "500", "10000"]:
			error = _fields(path+".milestones." + key, milestones[id].get(key), DECISION)
			if error:
				return error
		if not _text(meetings.welcome.get(id), 60):
			return "story.meetings.welcome." + id + " needs a line of 1–60 characters."
		var chats: Variant = meetings.chats.get(id)
		if not chats is Array or chats.is_empty() or chats.size() > 32:
			return "story.meetings.chats." + id + " needs 1–32 conversations."
		for pair in chats:
			if not _lines(pair, 2, 72):
				return "Each chat for " + id + " needs two lines of 1–72 characters."
	return ""
