extends RefCounted
## Calendar and financial choices belong to the founder. Release invitations
## are per product, so pivoting away and back never grants another premiere.
const Config := preload("res://custom_config.gd")
const Rules := preload("res://office_rules.gd")
const Scene := preload("res://scene_pack.gd")
const MILESTONES := {"acceptance":"active","demo_day":"graduated"}
const EVENTS := ["podcast","salon","hackathon"]
const LIMITS := {"cost":[0,100000],"cooldown":[1,60],"followers":[0,100000],
	"look":[0,3],"base_guests":[1,5000],"seats":[1,50000],"introductions":[0,12]}
var dates := {}
var releases := {}
var milestones := {}
var last := {}

static func _text(value: Variant, limit: int) -> bool:
	return value is String and value.strip_edges()!="" and value.strip_escapes()==value and value.length()<=limit

static func _whole(n: Variant, a: int, b: int) -> bool:
	return (n is int or n is float) and n>=a and n<=b and int(n)==n

static func validate(data: Dictionary, models: Dictionary) -> String:
	if not Scene._color(data.accent) or not is_finite(data.seconds) or data.seconds<0 or data.seconds>20:
		return "Use #RRGGBB for the stage accent and 0–20 seconds per scene."
	for group in data.posts.values():
		for line in group.values():
			if not _text(line,190):
				return "Use up to 190 characters per post template."
	for value in data.meetings.values():
		if not _text(value,32):
			return "Use up to 32 characters per meeting name."
	var library := Config.catalog().merged(models,true)
	for key in EVENTS:
		var row: Dictionary = data.events[key]
		if not _text(row.post,140) or not _text(row.title,24) or not _text(row.guest,24) or not _text(row.invite,32) or not _text(row.question,95):
			return "Check the title, guest, invitation and question for "+key+"."
		for line in row.answers.values():
			if not _text(line,115):
				return "Use up to 115 characters per answer for "+key+"."
		for field in LIMITS:
			var bounds: Array = LIMITS[field]
			if not _whole(row[field],bounds[0],bounds[1]):
				return "Use %d–%d for %s.%s."%[bounds[0],bounds[1],key,field]
		if row.base_guests>row.seats:
			return "Allow enough seats for your initial guests."
		var issue := Rules._furniture({"objects":row.objects,"models":{}},library)
		if issue:
			return key+" · "+issue
	return ""

func counted(n: int, noun: String) -> String:
	return "%d %s"%[n,noun]+("" if n==1 else "s")

func release_kind(sim) -> String:
	if sim.status!="playing" or not sim.product or sim.product<=releases.get(sim.track,0):
		return ""
	return "launch" if sim.product==1 else "update"

func repost_source(sim) -> Dictionary:
	if sim.status!="playing":
		return {}
	return sim.publicity.repost_source(sim.track)

func reason(sim, kind: String, account := "founder") -> String:
	var active: bool = sim.status=="playing"
	if sim.task or (not active and not (sim.career.exits and sim.status in ["sold","lost"])):
		return "Finish your current activity first."
	if account not in ["founder","company"] or (account=="company" and (not active or kind not in sim.Publicity.COMPANY_KINDS)):
		return "Use your founder account."
	if active and sim.clock.elapsed>sim.clock.BEDTIME:
		return "Wait until morning."
	if kind in ["launch","update"]:
		if release_kind(sim)!=kind:
			return "Ship a new release to announce it."
	elif kind=="repost":
		if not repost_source(sim):
			return "Share a company post first."
	elif active and sim.dilemma():
		return "Finish your current decision first."
	elif kind in MILESTONES:
		if milestones.has(kind):
			return "Already announced."
		if not active or sim.program_info().state!=MILESTONES[kind]:
			return "Join an accelerator first." if kind=="acceptance" else "Present at Demo Day first."
	elif kind!="post" and kind not in EVENTS:
		return "Choose an activity."
	var day: int = sim.career.day
	if not sim.publicity.can_post(day,kind,account,sim.track):
		return "Already shared today. Try tomorrow."
	if kind in EVENTS:
		if day in dates.values():
			return "One appearance per day. Come back tomorrow."
		var event: Dictionary = Config.section("appearances").events[kind]
		if day<dates.get(kind,-100)+event.cooldown:
			return "Next available on day %d."%(dates[kind]+event.cooldown)
		if not sim.career.exits and sim.publicity.info(day).total_followers<event.followers:
			return "Reach %d followers or sell a company."%event.followers
		if active and sim.cash<=event.cost+sim.offices.cost(sim.week):
			return "Cover the event, payroll and rent first."
		if not active and sim.career_info().wealth<event.cost:
			return "You need $%d in personal cash."%event.cost
	return ""

func copy_for(sim, kind: String, angle: String, account := "founder") -> String:
	var settings := Config.section("appearances")
	if kind in EVENTS:
		var event: Dictionary = settings.events[kind]
		return String(event.post).format({"guest":event.guest,"title":event.title,"question":event.question,
			"answer":event.answers[angle],"company":sim.name,"founder":sim.founder}).left(280)
	var role := "investor" if sim.status!="playing" else ("live" if sim.product else "building")
	if kind in MILESTONES or kind=="repost":
		role = kind
	if role=="demo_day" and not sim.product:
		role = "preview_day"
	elif account=="company":
		role = "company_"+role
	var pattern: String = settings.posts[role][angle]
	var program: String = sim.program_info().current.get("name","") if kind in MILESTONES else ""
	var traction := "We have %d paying customer%s."%[sim.customers,"" if sim.customers==1 else "s"] if sim.customers else "We’re looking for our first paying customer."
	var product: Dictionary = sim.Startups.card(sim.track)
	var company: String = sim.career_info().receipt.get("name",sim.name) if role=="investor" else sim.name
	return pattern.format({"company":company,"day":sim.career.day,"version":sim.product,
		"exits":sim.career.exits,"score":sim.rating,"product":product.title,"action":product.first_action,
		"program":program,"users":sim.unit(),"customers":sim.customers,"traction":traction}).strip_escapes().left(280)

func publish(sim, kind: String, channels: Array, angle: String, account := "founder") -> Dictionary:
	if angle not in ["demo","story","proof"] or reason(sim,kind,account):
		return {}
	var day: int = sim.career.day
	var business: bool = sim.status=="playing"
	var live: bool = business and sim.product>0
	var subject: String = sim.name if business else sim.founder
	var event: Dictionary = Config.section("appearances").events.get(kind,{})
	if event:
		subject = event.title
	elif kind in ["launch","update"]:
		subject += " v%d"%sim.product
	elif kind=="repost":
		subject = repost_source(sim).subject
	elif kind in MILESTONES:
		subject += " · "+Config.section("publicity").kinds[kind].name
	var quality: int = sim.rating if live else 45+mini(35,10*sim.career.exits)
	var copy := copy_for(sim,kind,angle,account)
	var result: Dictionary = sim.publicity.post(day,kind,channels,angle,quality,subject,live,copy,account,sim.track)
	if not result:
		return {}
	var leads: int = result.leads
	if event:
		dates[kind] = day
		if business:
			sim.cash -= int(event.cost)
		else:
			sim.career.pay_personal(int(event.cost))
		var extra: int = result.views/5 if kind=="podcast" else result.attending
		result.attending = mini(event.seats,int(event.base_guests)+extra)
		leads += int(event.introductions)
		last = {"day":day,"kind":kind,"attending":result.attending,"cost":int(event.cost),"title":event.title}
	elif kind in ["launch","update"]:
		releases[sim.track] = sim.product
	elif kind in MILESTONES:
		milestones[kind] = day
	result.leads = sim.career.introduce(leads)
	if event:
		last.leads = result.leads
	var note := "%s · %s · +%s"%[subject,counted(result.views,"view"),counted(result.gained,"follower")]
	if result.trials:
		note += " · "+counted(result.trials,"trial")
	if result.leads:
		note += " · "+counted(result.leads,"introduction")
	sim._record(note,false)
	return result

func to_dict() -> Dictionary:
	return {"dates":dates.duplicate(),"releases":releases.duplicate(),"last":last.duplicate(),"milestones":milestones.duplicate()}

func restore(snapshot: Variant, day: int, tracks: Array) -> bool:
	if not snapshot is Dictionary or snapshot.size()!=3+int(snapshot.has("milestones")) or not snapshot.get("dates") is Dictionary \
			or not snapshot.get("releases") is Dictionary or not snapshot.get("last") is Dictionary:
		return false
	if not snapshot.get("milestones",{}) is Dictionary:
		return false
	for key in snapshot.get("milestones",{}):
		if key not in MILESTONES or not _whole(snapshot.milestones[key],1,day):
			return false
		milestones[key] = int(snapshot.milestones[key])
	if milestones.get("acceptance",0)>milestones.get("demo_day",day):
		return false
	for key in snapshot.dates:
		if key not in EVENTS or not _whole(snapshot.dates[key],1,day) or int(snapshot.dates[key]) in dates.values():
			return false
		dates[key] = int(snapshot.dates[key])
	for key in snapshot.releases:
		if key not in tracks or not _whole(snapshot.releases[key],1,1000000):
			return false
		releases[key] = int(snapshot.releases[key])
	if snapshot.last.is_empty()!=dates.is_empty():
		return false
	if snapshot.last:
		var entry: Dictionary = snapshot.last
		if entry.size()!=6 or entry.get("kind") not in EVENTS or not _text(entry.get("title"),24) \
				or not _whole(entry.get("day"),1,day) or dates.get(entry.kind)!=entry.day or entry.day!=dates.values().max() \
				or not _whole(entry.get("attending"),1,50000) or not _whole(entry.get("leads"),0,12) or not _whole(entry.get("cost"),0,100000):
			return false
		last = entry.duplicate()
		for key in ["attending","leads","day","cost"]:
			last[key] = int(entry[key])
	return true
