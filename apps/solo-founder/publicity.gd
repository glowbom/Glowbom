extends RefCounted
## Founder accounts use career days across ventures. Trial signups belong
## to the live product and enter the same activation funnel as organic users.
const Config := preload("res://custom_config.gd")
const CHANNELS := ["hunt","forum","short","work","photo"]
const ANGLES := ["demo","story","proof"]
const KINDS := ["post","launch","update","podcast","salon","hackathon"]
const MAX_TRIALS := 50000
const MAX_FOLLOWERS := 10000000
const MAX_VIEWS := 2000000
const MAX_STREAK := 7
const TOTALS := ["views","gained","trials","leads","attending"]
const TUNING := {
	"fit_bonus":[0,150],"repeat_penalty":[0,80],"streak_gap":[1,7],"streak_bonus":[0,50],
	"practice_gain":[0,100],"follower_reach":[0,100],"repost_chance":[0,100],"repost_multiplier":[1,50],
	"same_day_reach":[1,100],"repost_streak":[1,MAX_STREAK]
}
var _accounts := {}
var _recent := []
var _posts := 0
var pending := 0

func _init() -> void:
	for id in CHANNELS:
		_accounts[id] = {"followers":0,"practice":0,"streak":0,"last":0,"angle":"","repeats":0}

static func _whole(x: Variant, low: int, high: int) -> bool:
	return (x is int or x is float) and x>=low and x<=high and int(x)==x

static func _text(x: Variant, limit: int) -> bool:
	return x is String and x.length()<=limit and x.strip_edges()!="" and x.strip_escapes()==x

static func validate(data: Dictionary) -> String:
	for key in TUNING:
		var bounds: Array = TUNING[key]
		if not _whole(data.get(key),bounds[0],bounds[1]):
			return "Use %d–%d for publicity.%s."%[bounds[0],bounds[1],key]
	if not data.get("crosspost") is Array or data.crosspost.size()!=3 or not data.crosspost.all(func(n): return _whole(n,1,100)):
		return "Set publicity.crosspost to three whole percentages, 1–100."
	if not data.get("influencers") is Array or not data.influencers or data.influencers.size()>24:
		return "Include 1–24 names in publicity.influencers."
	for creator in data.influencers:
		if not _text(creator,24):
			return "Use 1–24 characters per creator in publicity.influencers."
	for group in ["channels","angles","kinds"]:
		var ids: Array = {"channels":CHANNELS,"angles":ANGLES,"kinds":KINDS}[group]
		var names := []
		if not data.get(group) is Dictionary or not data[group].has_all(ids) or data[group].size()!=ids.size():
			return "Keep the original IDs in publicity."+group+"."
		for id in ids:
			var row: Variant = data[group][id]
			if not row is Dictionary or not _text(row.get("name"),18) or row.name.to_lower() in names:
				return "Give each entry in publicity."+group+" a distinct name of 1–18 characters."
			names.append(row.name.to_lower())
			if group!="kinds" and not _text(row.get("tip"),90):
				return "Use a single line of 1–90 characters for publicity.%s.%s.tip."%[group,id]
			if group=="channels":
				if row.get("best") not in ANGLES or not _whole(row.get("reach"),1,1000):
					return "Use demo, story or proof for best and 1–1000 for channel reach."
				for key in ["follow","trial","leads","turnout"]:
					if not _whole(row.get(key),0,100):
						return "Use 0–100 for publicity.channels.%s.%s."%[id,key]
			elif group=="kinds":
				for key in ["reach","trial","leads"]:
					if not _whole(row.get(key),1 if key=="reach" else 0,1000):
						return "Check publicity.kinds.%s.%s in PUBLICITY.txt."%[id,key]
	return ""

# Keep the six latest results. There are only six post kinds per day,
# so the history is also a complete record of today's used slots.
func can_post(day: int, kind := "post") -> bool:
	if day<1 or kind not in KINDS or (_recent and day<_recent[0].day):
		return false
	return not _recent.any(func(entry): return entry.day==day and entry.kind==kind)

func info(day: int) -> Dictionary:
	var rules := Config.section("publicity")
	var total := 0
	var channels := []
	for id in CHANNELS:
		var network: Dictionary = rules.channels[id]
		var account: Dictionary = _accounts[id]
		var active: bool = day-account.last<=rules.streak_gap
		total += account.followers
		channels.append({"id":id,"name":network.name,"best":network.best,"tip":network.tip,
			"followers":account.followers,"practice":account.practice,"streak":account.streak if active else 0,
			"last_angle":account.angle if active else ""})
	var angles := []
	for id in ANGLES:
		angles.append({"id":id,"name":rules.angles[id].name,"tip":rules.angles[id].tip})
	var tip := "Match your format to the audience. Try one channel first."
	if _recent:
		tip = _recent[0].message
	return {"followers":total,"posts":_posts,"pending":pending,"can_post":can_post(day),
		"channels":channels,"angles":angles,"tip":tip,"recent":_recent.duplicate(true)}

func take_trials() -> int:
	var count := pending
	clear_trials()
	return count

func clear_trials() -> void:
	pending = 0

# The roll depends only on the day, network and occasion. Changing the
# order of selected channels, the format or the subject cannot reroll it.
func _publish(day: int, id: String, angle: String, kind: String, quality: int, count: int,
		live: bool, total: Dictionary, rules: Dictionary) -> Dictionary:
	var network: Dictionary = rules.channels[id]
	var occasion: Dictionary = rules.kinds[kind]
	var account: Dictionary = _accounts[id]
	var same_day: bool = account.last==day
	var active: bool = day-account.last<=rules.streak_gap
	var fit: bool = network.best==angle
	var repeats := mini(3,account.repeats+1) if active and account.angle==angle else 0
	var streak := mini(MAX_STREAK,account.streak+int(not same_day)) if active else 1
	var base: float = network.reach*(1.+account.practice/50.)+account.followers*rules.follower_reach/100.
	var reach: float = base*rules.crosspost[count-1]*occasion.reach/10000.
	reach *= (.65+.005*quality)*(1.+(streak-1)*rules.streak_bonus/100.)
	if fit:
		reach *= 1.+rules.fit_bonus/100.
	reach *= pow(1.-rules.repeat_penalty/100.,repeats)
	if same_day:
		reach *= rules.same_day_reach/100.
	var repost := ""
	var roll := ("%d/%s/%s"%[day,id,kind]).hash()
	if fit and not repeats and not same_day and streak>=rules.repost_streak and not total.repost and roll%100<rules.repost_chance:
		repost = rules.influencers[(roll>>8)%rules.influencers.size()]
		reach *= rules.repost_multiplier
	var views := clampi(roundi(reach),1,MAX_VIEWS)
	var gained := mini(MAX_FOLLOWERS-account.followers,roundi(views*network.follow/100.))
	var trials := 0
	if live:
		trials = mini(MAX_TRIALS-pending,mini(views,roundi(views*network.trial*occasion.trial/10000.)))
		pending += trials
	var leads := mini(3-total.leads,mini(views,roundi(views*network.leads*occasion.leads/10000.)))
	var attending := 0
	if kind in ["salon","hackathon"]:
		attending = mini(50000-total.attending,roundi(views*network.turnout/100.))
	account.followers += gained
	if not same_day:
		account.practice = mini(100,account.practice+int(rules.practice_gain))
	account.streak = streak
	account.last = day
	account.angle = angle
	account.repeats = repeats
	return {"id":id,"name":network.name,"views":views,"gained":gained,"trials":trials,"leads":leads,
		"attending":attending,"repost":repost,"fit":fit,"tired":same_day or repeats>0,
		"practice":account.practice,"streak":streak}

func _feedback(report: Dictionary, rules: Dictionary) -> String:
	if report.repost:
		return "%s reposted your work. Keep showing up on different days."%report.repost
	for row in report.rows:
		if row.tired:
			return "%s has seen this recently. Try a fresh format tomorrow."%row.name
	for row in report.rows:
		if not row.fit:
			var best: String = rules.channels[row.id].best
			return "Try %s on %s next time. %s"%[rules.angles[best].name.to_lower(),row.name,rules.angles[best].tip]
	if report.rows.size()>1:
		return "You split your effort across %d channels. Focus on one for more views there."%report.rows.size()
	return "Good fit. Vary your format and come back within %d day%s."%[rules.streak_gap,"" if rules.streak_gap==1 else "s"]

func post(day: int, kind: String, channels: Array, angle: String, quality: int, seed_text: String,
		live := true, copy := "") -> Dictionary:
	if not can_post(day,kind) or angle not in ANGLES or not channels or channels.size()>3:
		return {}
	for id in channels:
		if id not in CHANNELS or channels.count(id)!=1:
			return {}
	var rules := Config.section("publicity")
	var subject := seed_text.strip_escapes().strip_edges().left(64).strip_edges()
	var line := copy.replace("\n"," ").replace("\r"," ").replace("\t"," ").strip_escapes().strip_edges().left(280).strip_edges()
	var report := {"day":day,"kind":kind,"angle":angle,"subject":subject if subject else rules.kinds[kind].name,
		"text":line,"views":0,"gained":0,"trials":0,"leads":0,"attending":0,"repost":"","message":"","rows":[]}
	for id in CHANNELS:
		if id not in channels:
			continue
		var row := _publish(day,id,angle,kind,clampi(quality,0,100),channels.size(),live,report,rules)
		report.rows.append(row)
		for key in TOTALS:
			report[key] += row[key]
		if row.repost:
			report.repost = row.repost
	report.message = _feedback(report,rules)
	_posts += 1
	_recent.push_front(report.duplicate(true))
	if _recent.size()>KINDS.size():
		_recent.pop_back()
	return report

func to_dict() -> Dictionary:
	return {"accounts":_accounts.duplicate(true),"posts":_posts,"recent":_recent.duplicate(true),"pending":pending}

# Validate independently of the current ZIP. A saved recap can contain a
# previous network label or creator and should never change on pack import.
static func _account(row: Variant, day: int) -> bool:
	if not row is Dictionary or row.size()!=6 or not _whole(row.get("last"),0,day):
		return false
	if not row.last:
		return row.get("angle")=="" and row.get("practice")==0 and row.get("followers")==0 and row.get("streak")==0 and row.get("repeats")==0
	return row.get("angle") in ANGLES and _whole(row.get("followers"),0,MAX_FOLLOWERS) and _whole(row.get("practice"),0,100) \
		and _whole(row.get("streak"),1,MAX_STREAK) and _whole(row.get("repeats"),0,3)

static func _report(data: Variant) -> bool:
	if not data is Dictionary or data.size()!=12+int(data.has("text")) or data.get("kind") not in KINDS or data.get("angle") not in ANGLES:
		return false
	if data.get("text","")!="" and not _text(data.text,280):
		return false
	if not _text(data.get("subject"),64) or not _text(data.get("message"),180) or not data.get("rows") is Array:
		return false
	if data.rows.size()<1 or data.rows.size()>3 or not data.has_all(TOTALS):
		return false
	var sums := {"views":0,"gained":0,"trials":0,"leads":0,"attending":0}
	var seen := []
	var creator := ""
	for row in data.rows:
		if not row is Dictionary or row.size()!=12 or row.get("id") not in CHANNELS or row.id in seen or not _text(row.get("name"),18):
			return false
		if not row.get("fit") is bool or not row.get("tired") is bool or not _whole(row.get("practice"),0,100) or not _whole(row.get("streak"),1,MAX_STREAK):
			return false
		seen.append(row.id)
		if row.get("repost")!="":
			if creator or not _text(row.get("repost"),24):
				return false
			creator = row.repost
		if not _whole(row.get("views"),1,MAX_VIEWS):
			return false
		for key in TOTALS:
			if not _whole(row.get(key),0,int(row.views)):
				return false
			sums[key] += int(row[key])
	if data.get("repost")!=creator or sums.leads>3 or sums.trials>MAX_TRIALS or sums.attending>50000:
		return false
	for key in TOTALS:
		if not _whole(data[key],sums[key],sums[key]):
			return false
	return true

static func _integers(row: Dictionary) -> void:
	for key in row:
		if row[key] is float:
			row[key] = int(row[key])

func restore(data: Variant, day: int) -> bool:
	if not data is Dictionary or data.size()!=4 or not _whole(data.get("pending"),0,MAX_TRIALS) or not _whole(data.get("posts"),0,day*KINDS.size()):
		return false
	if not data.get("accounts") is Dictionary or data.accounts.size()!=CHANNELS.size():
		return false
	if not data.get("recent") is Array or data.recent.size()!=mini(int(data.posts),KINDS.size()):
		return false
	var latest := {}
	var used := []
	var until := day
	for report in data.recent:
		if not _report(report) or not _whole(report.get("day"),1,until):
			return false
		if report.day<until:
			used.clear()
			until = int(report.day)
		if report.kind in used:
			return false
		used.append(report.kind)
		for row in report.rows:
			if not latest.has(row.id):
				latest[row.id] = report
	for id in CHANNELS:
		var row: Variant = data.accounts.get(id)
		if not _account(row,day):
			return false
		if latest.has(id):
			if row.last!=latest[id].day or row.angle!=latest[id].angle:
				return false
		elif row.last>until or (row.last and data.posts<=KINDS.size()):
			return false
	if not data.posts and data.pending:
		return false
	_accounts = data.accounts.duplicate(true)
	_recent = data.recent.duplicate(true)
	for row in _accounts.values():
		_integers(row)
	for report in _recent:
		report.text = report.get("text","")
		_integers(report)
		for row in report.rows:
			_integers(row)
	_posts = int(data.posts)
	pending = int(data.pending)
	return true
