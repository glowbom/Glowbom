extends RefCounted
## Bounded data, shared by ZIP validation and pending-task save validation.
const Config := preload("res://custom_config.gd")
const Startups := preload("res://startups.gd")
const LIMITS := {
	"schedule":{"work_start":[8,17],"work_end":[10,21],"lunch_start":[9,20],
		"lunch_minutes":[1,240],"exercise_minutes":[1,240],"focus":[0,25],"pace":[1,60],"fast":[2,8]},
	"hours":{"work":[1,8],"pitch":[1,8],"scale":[1,8],"build":[1,8],"call":[1,8],"meet":[1,8]},
	"economy":{"starting_cash":[1,10000000],"starting_slots":[4,200000],"bills":[0,100000],
		"subscription":[1,1000],"freelance":[0,100000],"freelance_per_customer":[0,1000],
		"server_base":[0,100000],"server_per_slot":[0,1000],"server_multiplier":[2,20],
		"launch_base":[0,100000],"launch_per_customer":[0,1000],"minimum_score":[50,100],
		"point_value":[0,10000],"pilot_score":[1,25],"pilot_fee":[0,100000],
		"partner_bonus":[0,500],"event_every":[1,365],"event_bonus":[0,500],
		"meetup_growth":[0,100],"driver_discount":[0,100],"milestone_cash":[0,10000000,4]},
	"agents":{"first_hire":[0,1000000],"hire_step":[0,1000000],"meeting_points":[0,2],
		"cross_team_points":[0,3],"sales":[0,500,5],"contract":[0,1000,5],"hosting":[0,100,5],
		"contract_base":[0,100000],"contract_per_customer":[0,1000],"upgrade_at":[1,100]},
	"audience":{"base_trials":[1,10000],"rating_percent":[0,200],"customer_percent":[0,100],
		"per_sales_agent":[0,100],"retention_penalty":[0,100],"min_retention":[1,100],"max_retention":[1,100]},
	"metrics":{"activation_base":[0,100],"activation_per_score":[0,100],"paid_base":[0,100],
		"paid_per_score":[0,100],"upgrade_base":[0,40],"downgrade_base":[0,40],"churn_base":[0,25],
		"engineering_activation":[0,25],"design_activation":[0,25],"growth_paid":[0,25],
		"engineering_return":[0,25],"success_return":[0,25],"success_expansion":[0,25],
		"growth_expansion":[0,25],"priority_bonus":[0,20],"priority_cost":[0,10]},
	"fundraising":{"min_check":[100,10000000,3],"check_step":[1,1000000,3],
		"base_multiple":[3,25,3],"paying":[1,1000000,3],"users":[1,100000000,3],"rating":[0,100,3],
		"retention":[0,100,3],"stickiness":[0,100,3],"inbound_rating":[0,100],
		"inbound_retention":[0,100],"inbound_stickiness":[0,100]},
}
const ACTIVITY := {"hours":[1,8],"cost":[0,1000000],"cash":[0,1000000],"points":[0,10],
	"customers":[0,100000],"growth":[0,100],"min_customers":[0,1000000],"min_version":[0,100],
	"min_staff":[0,4],"min_agents":[0,12],"first_day":[1,10000],"every":[1,365]}

static func number(value: Variant, bounds: Array) -> bool:
	return (value is float or value is int) and value>=bounds[0] and value<=bounds[1] and int(value)==value

static func line(value: Variant, size: int) -> bool:
	return value is String and value.strip_edges()!="" and value.length()<=size and value.strip_escapes()==value

static func section(key: String, data: Variant) -> String:
	if not data is Dictionary or data.size()!=Config.defaults("gameplay")[key].size():
		return "Check gameplay."+key
	for field in LIMITS[key]:
		var value: Variant = data.get(field)
		var bounds: Array = LIMITS[key][field]
		var prefix := "gameplay.%s.%s needs "%[key,field]
		if bounds.size()==3 and (not value is Array or value.size()!=bounds[2]):
			return prefix+"%d entries."%bounds[2]
		for n in (value if bounds.size()==3 else [value]):
			if not number(n,bounds):
				return prefix+"whole numbers from %d to %d."%[bounds[0],bounds[1]]
	if key=="agents" and (data.sales[0] or data.contract[0] or data.hosting[0]):
		return "Agent output arrays must begin with zero."
	if key=="schedule" and (data.work_start>=data.lunch_start or data.lunch_start*60+data.lunch_minutes>=data.work_end*60 or data.work_end*60+data.exercise_minutes>=22*60):
		return "Schedule lunch within work hours and finish exercise before 22:00."
	if key=="audience" and data.min_retention>data.max_retention:
		return "Minimum audience retention exceeds the maximum."
	if key=="fundraising":
		if not data.get("names") is Array or data.names.size()!=3 or not data.get("prelaunch_repeat_boom") is bool:
			return "Supply three fundraising names and a boolean prelaunch_repeat_boom."
		for stage in data.names:
			if not line(stage,24):
				return "Use short fundraising names (1–24 characters)."
	return ""

static func activity(row: Variant) -> String:
	if not row is Dictionary or not line(row.get("title"),28) or not line(row.get("description"),140) or not row.has("hours"):
		return "Include a title (1–28), description (1–140) and hours."
	for field in row:
		if field in ACTIVITY:
			var bounds: Array = ACTIVITY[field]
			if not number(row[field],bounds):
				return "%s must be a whole number from %d to %d."%[field,bounds[0],bounds[1]]
		elif field not in ["title","description","outcome","tracks","policy","animation"]:
			return "Unknown field "+str(field).left(30)
	if row.get("animation","work") not in ["work","build","pitch","scale","idle","exercise","lunch"]:
		return "Use a desk, lunch or exercise animation from GAMEPLAY.txt."
	if row.has("outcome") and not line(row.outcome,80):
		return "Use 1–80 characters for the outcome."
	if row.get("policy","") not in ["","remote","office","hybrid"] or not row.get("tracks",[]) is Array or row.get("tracks",[]).size()>Startups.ALL_IDS.size():
		return "Check the policy or tracks list."
	for track in row.get("tracks",[]):
		if track not in Startups.ALL_IDS:
			return "Unknown startup track."
	return ""

static func challenge(item: Variant) -> String:
	if not item is Dictionary or item.size()!=6 or item.get("track") not in Startups.ALL_IDS or not number(item.get("release"),[1,6]):
		return "Use track, release (1–6), title, request, needs and hand."
	if not line(item.get("title"),28) or not line(item.get("request"),140) or not number(item.get("hand"),[-1,1]):
		return "Use a short title (1–28), request (1–140) and hand (-1, 0 or 1)."
	var needs: Variant = item.get("needs")
	if not needs is Array or needs.size()>6 or needs.count("order")!=1 or needs.count("card")<1 or needs.count("card")>3 or needs.count("save")>1 or needs.count("time")>1:
		return "Use one order, 1–3 cards and optionally one save and one time."
	for shape in needs:
		if shape not in ["card","order","save","time"]:
			return "Unknown sketch control."
	return ""

static func validate(data: Dictionary) -> String:
	for key in LIMITS:
		var issue := section(key,data.get(key))
		if issue:
			return issue
	if not data.get("challenges") is Array or data.challenges.size()>48:
		return "Use at most six challenges for each of the eight projects."
	var seen := []
	for i in data.challenges.size():
		var item: Variant = data.challenges[i]
		var issue := challenge(item)
		if issue:
			return "gameplay.challenges[%d] · "%i+issue
		var key := "%s/%d"%[item.track,item.release]
		if key in seen:
			return "Duplicate challenge "+key
		seen.append(key)
	if not data.get("activities") is Array or data.activities.size()>24:
		return "Use up to 24 activities."
	for i in data.activities.size():
		var issue := activity(data.activities[i])
		if issue:
			return "gameplay.activities[%d] · "%i+issue
	return ""
