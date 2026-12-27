extends RefCounted
## The same data describes the rental, video calls, meetings and daily walk.
const Config := preload("res://custom_config.gd")
const Plan := preload("res://office_plan.gd")
const Scene := preload("res://scene_pack.gd")
const Model := preload("res://model_rules.gd")
const ROOMS := ["shared","private","hq"]
const CAMERAS := ["work","call","meeting","walk","lunch"]

static func room(venue: String) -> Dictionary:
	# Home video calls use the existing scene's furnishings.
	return Config.section("office")[venue] if venue in ROOMS else Config.defaults("office").shared

static func appearance(look: int, mentor := false, city := "sf") -> Dictionary:
	var office: Dictionary = Config.section("office")
	if not mentor and city in office.regional_staff:
		var regional: Dictionary = office.regional_staff[city][look]
		# An imported company-wide character still applies across sites.
		if not regional.model and office.staff[look].model:
			return office.staff[look]
		return regional
	return office["mentors" if mentor else "staff"][look]

static func models(data: Dictionary) -> Array:
	var paths := []
	var looks: Array = data.staff + data.mentors
	for region in data.regional_staff.values():
		looks.append_array(region)
	for look in looks:
		if look.model:
			paths.append(look.model)
	for venue in ROOMS:
		for path in data[venue].models.values():
			if path not in ["","none"]:
				paths.append(path)
		for item in data[venue].objects:
			paths.append(item.model)
	for venue in ["transit","car","gym","cafe"]:
		for item in data.journey[venue].objects:
			paths.append(item.model)
	for venue in ["bar","hawaii"]:
		for item in data.gatherings[venue].objects:
			paths.append(item.model)
	return paths

static func _point(row: Variant, x: float, low: float, high: float) -> bool:
	return row is Array and row.size()==2 and Model._num(row[0],-x,x) and Model._num(row[1],low,high)

static func _appearance(row: Variant, library: Dictionary) -> String:
	if not row is Dictionary or row.size()!=4 or not Model._num(row.get("rig"),0,11) or row.rig!=floorf(row.rig):
		return "needs an integer rig from 0 to 11."
	if not Scene._color(row.get("background")) or not row.get("colors") is Array or row.colors.size()!=5:
		return "needs a #RRGGBB video background and five appearance colors."
	for color in row.colors:
		if not Scene._color(color):
			return "uses a color outside #RRGGBB."
	if not row.get("model") is String or (row.model and not library.has(row.model)):
		return "needs an included character model or an empty string."
	if row.model:
		var joints := {}
		for part in library[row.model].parts:
			joints[part.get("joint","root")] = true
			if not Model._vec(part.position,-1.5,1.5) or not Model._vec(part.size,.001,2.):
				return "needs a character within ±1.5 m and pieces up to 2 m."
		if not joints.has_all(["head","body"]):
			return "requires head and body joints in its character model."
	return ""

static func _furniture(data: Dictionary, library: Dictionary) -> String:
	if not data.get("objects") is Array or data.objects.size()>32:
		return "place up to 32 objects."
	var counts := {}
	for slot in data.models:
		var path: Variant = data.models[slot]
		if path in ["","none"]:
			continue
		if not path is String or not library.has(path):
			return "missing furniture for "+str(slot)+". Choose a path in models/."
		var copies: int = {"stool":5,"office_plant":12}.get(slot,Model.REPEATS.get(slot,1))
		counts[path] = counts.get(path,0)+copies
	for i in data.objects.size():
		var obj: Variant = data.objects[i]
		if not obj is Dictionary or obj.has("room"):
			return "objects[%d] needs a placement without a room key."%i
		var issue := Model._placement(obj.merged({"room":"office"}))
		if issue:
			return "objects[%d] "%i+issue
		if not library.has(obj.model):
			return "objects[%d] needs an included model."%i
		counts[obj.model] = counts.get(obj.model,0)+1
	var total := 0
	for path in counts:
		var parts: Array = library[path].parts
		if parts.any(func(p): return p.get("joint","root")!="root"):
			return "use only root joints for office furniture and objects."
		total += parts.size()*counts[path]
	if total>6144:
		return "reduce the number of furniture pieces and copies to 6,144."
	return ""

static func _layout(data: Dictionary, library: Dictionary, scene: Dictionary, defaults: Dictionary) -> String:
	if not data.get("desks") is Array or data.desks.size()!=5:
		return "desks needs one layout for each team size from 1 to 5."
	if not _point(data.get("table"),1.35,4.05,5.28) or not _point(data.get("lunch_exit"),.95,-.8,.8):
		return "place the lunch table in the cafeteria and the exit next to the founder's seat."
	if not _point(data.get("meeting"),2.4,1.9,3.1) or not _point(data.get("team_stop"),3.3,-2.7,6.5):
		return "check the meeting point and team_stop in OFFICE.txt."
	if not data.get("wander") is Array or data.wander.size()!=2:
		return "set two walk destinations."
	for stop in data.wander:
		if not _point(stop,3.3,-2.7,6.5):
			return "keep wander stops on the office floor."
	# Avoid running ten path searches for a pack that only changes styling.
	var geometry: bool = data.desks!=defaults.desks or data.objects or data.table!=defaults.table \
		or data.lunch_exit!=defaults.lunch_exit or data.team_stop!=defaults.team_stop \
		or data.wander!=defaults.wander or data.models.office_desk or data.meeting!=defaults.meeting
	if not geometry:
		return ""
	var plan := Plan.new()
	for n in 5:
		var rows: Variant = data.desks[n]
		if not rows is Array or rows.size()!=n+1:
			return "desks[%d] requires exactly %d stations."%[n,n+1]
		for row in rows:
			if not Scene._triple(row,Vector2(-3.,3.),Vector2(-2.55,1.68),Vector2(-360.,360.)):
				return "use [x, z, yaw] inside the desk area in desks[%d]."%n
		var desks := Plan.stations(data,n+1)
		for i in desks.size():
			for j in i:
				if desks[i].origin.distance_to(desks[j].origin)<.9:
					return "desks[%d] has two seats too close together."%n
		plan.arrange(desks,data,scene,library)
		var stops := Plan.targets(data,desks[0])
		for target in [stops.lunch,stops.team,Plan.point(data.wander[0]),Plan.point(data.wander[1])]:
			if not plan.reachable(stops.desk,target):
				return "desks[%d] has a blocked walking route. Check the founder's chair, stops and objects."%n
	return ""

static func _venue(data: Dictionary, library: Dictionary, scene: Dictionary, defaults: Dictionary) -> String:
	if not Scene._triple(data.get("sign"),Vector2(-5.,5.),Vector2(.4,4.6),Vector2(-5.,6.)):
		return "use [x,y,z] inside the room for the sign."
	for key in ["sign_color","panel_color","table_color","stool_color"]:
		if not Scene._color(data.get(key)):
			return "use #RRGGBB for "+key+"."
	var lighting: Dictionary = data.lighting
	for key in ["ambient","sun"]:
		if lighting[key]!="" and not Scene._color(lighting[key]):
			return "choose #RRGGBB or an empty string for "+key+"."
	if not Model._num(lighting.energy,.25,2.) or lighting.lights.size()>6:
		return "choose lighting.energy from 0.25 to 2 and up to six extra lamps."
	for lamp in lighting.lights:
		if not lamp is Dictionary or lamp.size()!=4 or not Scene._color(lamp.get("color")) \
				or not Scene._triple(lamp.get("position"),Vector2(-6.5,6.5),Vector2(0,5),Vector2(-5,7.8)) \
				or not Model._num(lamp.get("range"),.25,8.) or not Model._num(lamp.get("energy"),0.,4.):
			return "each lamp needs position, color, range and energy. See OFFICE.txt."
	var issue := _furniture(data,library)
	return issue if issue else _layout(data,library,scene,defaults)

static func _journey(rules: Dictionary, library: Dictionary) -> String:
	if rules.transport not in ["tram","car"]:
		return "Choose tram or car for transport."
	if not Scene._color(rules.car.color):
		return "Use a #RRGGBB car color."
	var line: String = rules.departure_line
	if line.strip_edges()=="" or line.length()>56 or line.strip_escapes()!=line:
		return "Give the founder a single departure line of 1–56 characters."
	for key in ["to_work","to_gym","to_home","to_cafe"]:
		var n: Variant = rules.get(key)
		if not Model._num(n,1.,120.) or n!=floorf(n):
			return "Use 1–120 whole minutes for "+key+"."
	if rules.lunch not in ["office","terrace"]:
		return "Choose office or terrace for lunch."
	for venue in ["transit","car","gym","cafe"]:
		var label: Variant = rules[venue].name
		if not label is String or label.strip_edges()=="" or label.length()>24 or label.strip_escapes()!=label:
			return "Choose a short name for "+venue+" (1–24 characters)."
		var issue := _furniture({"objects":rules[venue].objects,"models":{}},library)
		if issue:
			return venue+" · "+issue
	for role in rules.coffee:
		var lines: Variant = rules.coffee[role]
		if not lines is Array or lines.size()!=2:
			return "Give each coffee chat two lines."
		for text in lines:
			if not text is String or text.strip_edges()=="" or text.length()>48 or text.strip_escapes()!=text:
				return "Keep each coffee line to 1–48 characters."
	return ""

# Called after the shared model validator has checked every supplied mesh,
# texture reference and part. Bindings here only reference that library.
static func validate(data: Dictionary, supplied := {}, scene := {}) -> String:
	var library := Config.catalog().merged(supplied,true)
	if not scene:
		scene = Config.defaults("scene")
	if not Scene._color(data.hq.accent) or not Scene._color(data.flight.color):
		return "Use #RRGGBB for office.hq.accent and office.flight.color."
	var destination: Dictionary = data.flight.retreat
	if not Model._num(data.flight.seconds,0.,12.) or not Model._num(destination.lat,-90.,90.) or not Model._num(destination.lon,-180.,180.):
		return "Use 0–12 seconds, latitude ±90 and longitude ±180 in office.flight."
	if destination.short.strip_edges()=="" or destination.short.length()>16 or destination.short.strip_escapes()!=destination.short:
		return "Use 1–16 characters on one line for office.flight.retreat.short."
	var event_issue := preload("res://gatherings.gd").validate(data.gatherings)
	if event_issue:
		return "office.gatherings · "+event_issue
	for kind in ["bar","hawaii"]:
		var issue := _furniture({"objects":data.gatherings[kind].objects,"models":{}},library)
		if issue:
			return "office.gatherings."+kind+" · "+issue
	var travel_issue := _journey(data.journey,library)
	if travel_issue:
		return "office.journey · "+travel_issue
	for city in data.regional_staff:
		if data.regional_staff[city].size()!=4:
			return "Include four appearances per region."
		for person in data.regional_staff[city]:
			var issue := _appearance(person,library)
			if issue:
				return "office.regional_staff."+city+" "+issue
	for group in ["staff","mentors"]:
		if not data.get(group) is Array or data[group].size()!=4:
			return "Keep four appearance options in office."+group+"."
		for i in 4:
			var issue := _appearance(data[group][i],library)
			if issue:
				return "office.%s[%d] "%[group,i]+issue
	for key in CAMERAS:
		var camera: Dictionary = data.cameras[key]
		for shot in ["angles","alternate"]:
			if not _point(camera[shot],90.,-15.,78.):
				return "office.cameras."+key+" needs [yaw,tilt] in degrees."
		if not Model._vec(camera.offset,-4.,4.) or not Model._num(camera.zoom,.5,1.8):
			return "office.cameras."+key+" needs offsets within ±4 m and zoom from 0.5 to 1.8."
	for venue in ROOMS:
		var issue := _venue(data[venue],library,scene,Config.defaults("office")[venue])
		if issue:
			return "office."+venue+" · "+issue
	return ""
