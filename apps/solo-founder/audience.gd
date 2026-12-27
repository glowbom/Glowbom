extends RefCounted
## One cohort per active product day. Each row records signups and how many
## will return seven days later, plus that day's active user total for the chart.
## The first three fields remain compatible with older saves. Extended rows
## add activated users, purchase intent, paid conversions, strategy and day.
## Paid users leave the free pool, but stay in their original D7 cohort.
const Metrics := preload("res://product_metrics.gd")
const WINDOW := 14
var cohorts := {}
var rules: Dictionary:
	get: return preload("res://custom_config.gd").section("gameplay").audience

func signups(paid: int, rating: int, sales: int) -> int:
	var organic: float = float(rules.base_trials) + (rating*rules.rating_percent+paid*rules.customer_percent)/100.
	# Keep custom growth inside the save format’s per-cohort limits.
	return mini(120000 if paid<=200000 else 600000,roundi(organic*(1.+sales*rules.per_sales_agent/100.)))

func due(track: String) -> int:
	var rows: Array = cohorts.get(track,[])
	if rows.size()<Metrics.TRIAL_DAYS:
		return 0
	var trial: Array = rows[Metrics.TRIAL_DAYS-1]
	return trial[4] if trial.size()==8 else 0

func settle(track: String, paid: int, count: int, rates: Dictionary, converted: int, day: int) -> void:
	if not cohorts.has(track):
		cohorts[track] = []
	var rows: Array = cohorts[track]
	var activated := roundi(count*rates.activation/100.)
	var interested := roundi(activated*rates.paid/100.)
	var returning := maxi(1,roundi(count*rates.retention/100.))
	rows.push_front([count,returning,0,activated,interested,-1,rates.priority,day])
	if rows.size()>Metrics.TRIAL_DAYS:
		var trial: Array = rows[Metrics.TRIAL_DAYS]
		if trial.size()==8:
			trial[5] = converted
			trial[1] = maxi(trial[1],converted)
	if rows.size()>WINDOW:
		rows.pop_back()
	rows[0][2] = stats(track, paid).users

# Show both the denominator and numerator, and never label an unobserved
# cohort as zero. The same signup group can be followed across all stages.
func funnel(track: String) -> Array:
	var groups := []
	var rows: Array = cohorts.get(track,[])
	for age in mini(rows.size(),11):
		var row: Array = rows[age]
		if row.size()!=8:
			continue
		groups.append({"age":age,"day":row[7],"priority":row[6],"trials":row[0],"activated":row[3],
			"paid":row[5],"lost":maxi(0,row[4]-row[5]) if row[5]>=0 else 0,
			"returned":row[1] if age>=Metrics.PERIOD else -1})
	return groups

func recent_users(track: String) -> Array[int]:
	var series: Array[int] = []
	var rows: Array = cohorts.get(track, [])
	for i in mini(7, rows.size()):
		series.push_front(rows[i][2])
	return series

# The subset returning each day is nested. The highest count seen in
# a seven-day window is therefore the distinct weekly count for that cohort.
func _active(row: Array, age: int) -> int:
	if age <= 7:
		return roundi(lerpf(row[0], row[1], age / 7.0))
	return roundi(row[1] * (14 - age) / 7.0)

func stats(track: String, paid: int) -> Dictionary:
	var rows: Array = cohorts.get(track, [])
	var daily := paid
	var weekly := paid
	for age in rows.size():
		var row: Array = rows[age]
		var paid_from_trial := maxi(0,row[5]) if row.size()==8 else 0
		daily += maxi(0,_active(row,age)-paid_from_trial)
		weekly += maxi(0,_active(row,maxi(0,age-6))-paid_from_trial)
	var mature := rows.size() >= 8
	var recent: Array = rows[0] if rows else []
	var due_row: Array = rows[Metrics.TRIAL_DAYS] if rows.size()>Metrics.TRIAL_DAYS else []
	return {
		"activation":roundi(100.*recent[3]/recent[0]) if recent.size()==8 else -1,
		"conversion":roundi(100.*due_row[5]/due_row[0]) if due_row.size()==8 else -1,
		"users": daily, "weekly": weekly, "samples": rows.size(),
		"retention": roundi(100.0 * rows[7][1] / rows[7][0]) if mature else -1,
		"stickiness": roundi(100.0 * daily / weekly) if mature else -1,
	}

func restore(data: Variant, company: Dictionary, expansion := false) -> bool:
	if not data is Dictionary:
		return false
	var remaining := int(company.week)-1
	var restored := {}
	for id in data:
		var project: Dictionary = company if id == company.track else company.parked.get(id, {})
		if not project.get("product") or not data[id] is Array or data[id].is_empty() or data[id].size() > WINDOW:
			return false
		remaining -= data[id].size()
		if remaining < 0:
			return false
		restored[id] = []
		for row in data[id]:
			if not row is Array or row.size() not in [3,8]:
				return false
			for n in row.slice(0,3):
				if not (n is int or n is float) or not is_finite(n) or n < 1 or n > (10_000_000 if expansion else 2_000_000) or n != int(n):
					return false
			if row[0] > (600_000 if expansion else 120_000) or row[1] > row[0] or row[2] < row[0]:
				return false
			var copy := [int(row[0]),int(row[1]),int(row[2])]
			if row.size()==8:
				var age: int = restored[id].size()
				var group_closed := age>=Metrics.TRIAL_DAYS
				if not Metrics._whole(row[3],0,copy[0]) or not Metrics._whole(row[4],0,int(row[3])):
					return false
				if not Metrics._whole(row[5],0 if group_closed else -1,mini(row[4],row[1]) if group_closed else -1):
					return false
				if not Metrics._whole(row[6],0,Metrics.PRIORITIES.size()-1) or not Metrics._whole(row[7],1,int(company.week)-1):
					return false
				if age and (restored[id].back().size()!=8 or restored[id].back()[7]<=row[7]):
					return false
				copy.append_array([int(row[3]),int(row[4]),int(row[5]),int(row[6]),int(row[7])])
			restored[id].append(copy)
	cohorts = restored
	return true
