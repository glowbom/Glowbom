extends RefCounted
## One active day per close. Rates are game tuning, while displayed results
## use actual counts and a fixed opening group of paying accounts.
const Config := preload("res://custom_config.gd")
const PRIORITIES := ["balanced","onboarding","sales","success"]
const LABELS := ["Balanced","Onboarding","Early paywall","Customer care"]
const TRIAL_DAYS := 3
const PERIOD := 7

static func boosts(team: Dictionary) -> Dictionary:
	var rules: Dictionary = Config.section("gameplay").metrics
	return {
		"activation":roundi((team.engineering*rules.engineering_activation+team.design*rules.design_activation)/100.),
		"paid":roundi(team.growth*rules.growth_paid/100.),
		"retention":roundi((team.engineering*rules.engineering_return+team.success*rules.success_return)/100.),
		"expansion":roundi((team.success*rules.success_expansion+team.growth*rules.growth_expansion)/100.),
	}

static func impact(base: Dictionary, team: Dictionary) -> String:
	var before := boosts(base)
	var after := boosts(team)
	var names := {"activation":"activation","paid":"close rate","retention":"D7 retention","expansion":"upgrades"}
	var parts := PackedStringArray()
	for key in names:
		var n := int(after[key])-int(before[key])
		if n:
			parts.append("+%d pp %s"%[n,names[key]])
	return " · ".join(parts) if parts else "No skill bonus"


# Launch, pitch and sales accounts buy directly. Trial cohorts enter a
# separate path and only add accounts when their trial actually closes.
var projects := {}

func state(track: String) -> Dictionary:
	return projects.get(track,{"priority":0,"age":0,"accounts":0,"opening":0,
		"list_price":0,"up":0,"down":0,"churn":0,"last":{}})

func prioritize(track: String, key: String) -> bool:
	if key not in PRIORITIES:
		return false
	var project := state(track)
	project.priority = PRIORITIES.find(key)
	projects[track] = project
	return true

func rates(track: String, score: int, team: Dictionary, support: int, strategy := -1) -> Dictionary:
	var rules: Dictionary = Config.section("gameplay").metrics
	var bonuses := boosts(team)
	var activation := int(rules.activation_base)+roundi(score*rules.activation_per_score/100.)+int(bonuses.activation)
	var paid := int(rules.paid_base)+roundi(score*rules.paid_per_score/100.)+int(bonuses.paid)
	var returns := support+int(bonuses.retention)
	var upsell := int(rules.upgrade_base)+int(bonuses.expansion)
	var downsize := maxi(0,int(rules.downgrade_base)-floori(score/20.))
	var bonus := int(rules.priority_bonus)
	var cost := int(rules.priority_cost)
	if strategy<0:
		strategy = state(track).priority
	match PRIORITIES[strategy]:
		"onboarding":
			activation += bonus
			returns += ceili(bonus*.5)
			paid -= cost
		"sales":
			paid += bonus
			activation -= 2*cost
			returns -= 2*cost
			downsize += cost
		"success":
			returns += bonus
			upsell += ceili(bonus*.5)
			paid -= cost
	var audience: Dictionary = Config.section("gameplay").audience
	var retention := clampi(score-int(audience.retention_penalty)+returns,int(audience.min_retention),int(audience.max_retention))
	return {"activation":clampi(activation,0,100),"paid":clampi(paid,0,100),
		"retention":retention,"churn":roundi(rules.churn_base*(100-retention)/100.),
		"up":mini(100,upsell),"down":downsize,"priority":strategy}

func revenue(track: String, customers: int, fee: int) -> int:
	var book := state(track)
	return book.opening+(customers-book.accounts)*fee

# Quote a renewal without mutating the open period. The opening accounts
# keep their subscription terms. New accounts join the next week's base.
func forecast(track: String, customers: int, fee: int, offer: Dictionary) -> Dictionary:
	var book := state(track).duplicate(true)
	var incoming: int = (customers-book.accounts)*fee
	var total: int = book.opening+incoming
	var renewal := {}
	var churned := 0
	if book.accounts>0:
		book.up += offer.up
		book.down += offer.down
		book.churn += offer.churn
		book.age += 1
		if book.age==PERIOD:
			# Cancellations remove the same fraction of opening and list
			# revenue. Only surviving accounts change their plan.
			churned = floori(book.accounts*book.churn/(100.*PERIOD))
			var remaining: int = book.accounts-churned
			var share: float = float(remaining)/book.accounts
			book.list_price = roundi(book.list_price*share)
			var floor_price := maxi(remaining,ceili(book.list_price*.5))
			var kept := clampi(roundi(book.opening*share),floor_price,2*book.list_price)
			var contraction := mini(kept-floor_price,roundi(kept*book.down/(100.*PERIOD)))
			var expansion := mini(2*book.list_price-kept+contraction,roundi(kept*book.up/(100.*PERIOD)))
			var retained := kept+expansion-contraction
			renewal = {"opening":book.opening,"accounts":book.accounts,"expansion":expansion,"cancelled":churned,
				"loss":book.opening-kept,"contraction":contraction,"retained":retained,"new":incoming}
			book.last = renewal
			total = retained+incoming
	if (book.accounts==0 and customers>0) or renewal:
		book.opening = total
		book.accounts = customers-churned
		book.list_price += incoming
		book.age = 0
		book.up = 0
		book.down = 0
		book.churn = 0
	return {"churned":churned,"book":book,"total":total,"renewal":renewal}

func commit(track: String, forecasted: Dictionary) -> void:
	projects[track] = forecasted.book.duplicate(true)

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is float or value is int) and value>=low and value<=high and value==int(value)

static func _fields(data: Dictionary, limits: Dictionary) -> bool:
	for key in limits:
		if not _whole(data.get(key),0,limits[key]):
			return false
		data[key] = int(data[key])
	return true

func restore(source: Variant, company: Dictionary) -> bool:
	if not source is Dictionary or source.size()>preload("res://startups.gd").ALL_IDS.size():
		return false
	var parsed := {}
	for id in source:
		if id not in preload("res://startups.gd").ALL_IDS or not source[id] is Dictionary:
			return false
		var project: Dictionary = company if id==company.track else company.parked.get(id,{})
		var paid := int(project.get("customers",0))
		var b: Dictionary = source[id].duplicate(true)
		if b.size()!=9 or not b.get("last") is Dictionary or not _fields(b,{"priority":PRIORITIES.size()-1,
			"age":PERIOD-1,"accounts":paid,"opening":2000*paid,"list_price":1000*paid,"up":600,"down":600,"churn":150}):
			return false
		if b.up>b.age*100 or b.down>b.age*100 or b.churn>b.age*25 or b.list_price<b.accounts or b.list_price>b.accounts*1000:
			return false
		if b.opening<b.accounts or b.opening*2<b.list_price or b.opening>2*b.list_price or (not b.accounts and (b.age or b.last)):
			return false
		if b.accounts and (company.week<b.age+2 or not project.get("product",0)):
			return false
		var last: Dictionary = b.last
		if last:
			var peak := maxi(paid,int(project.get("prior_peak",0)))
			if last.size()!=8 or not _fields(last,{"opening":peak*2000,"accounts":peak,"loss":peak*2000,
				"cancelled":peak,"expansion":peak*2000,"contraction":peak*2000,"retained":b.opening,"new":b.opening}):
				return false
			var kept: int = last.accounts-last.cancelled
			if not last.accounts or last.opening<last.accounts or last.opening>last.accounts*2000 or last.cancelled*4>last.accounts:
				return false
			if kept>b.accounts or last.retained<kept or last.loss+last.contraction>last.opening-kept:
				return false
			if last.retained!=last.opening+last.expansion-last.contraction-last.loss:
				return false
			if last.new+last.retained!=b.opening or company.week<b.age+PERIOD+2:
				return false
		parsed[id] = b
	projects = parsed
	return true
