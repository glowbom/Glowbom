extends RefCounted
## One cohort per active product day. Each row records signups and how many
## will return seven days later, plus that day's active user total for the chart.
## Paid accounts are distinct daily users. Free trials taper off after two weeks.
const WINDOW := 14
var cohorts := {}
var rules: Dictionary:
	get: return preload("res://custom_config.gd").section("gameplay").audience

func signups(paid: int, rating: int, sales: int) -> int:
	var organic: float = float(rules.base_trials) + (rating*rules.rating_percent+paid*rules.customer_percent)/100.
	# Keep custom growth inside the save format’s per-cohort limits.
	return mini(120000 if paid<=200000 else 600000,roundi(organic*(1.+sales*rules.per_sales_agent/100.)))

func settle(track: String, paid: int, rating: int, sales: int, focus: int) -> void:
	if not cohorts.has(track):
		cohorts[track] = []
	var rows: Array = cohorts[track]
	var count := signups(paid, rating, sales)
	# More successful testers and a well-rested founder improve onboarding.
	var repeat := clampi(rating-int(rules.retention_penalty)+focus,int(rules.min_retention),int(rules.max_retention))
	rows.push_front([count, maxi(1,roundi(count * repeat / 100.0)), 0])
	if rows.size() > WINDOW:
		rows.pop_back()
	rows[0][2] = stats(track, paid).users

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
		daily += _active(rows[age], age)
		weekly += _active(rows[age], maxi(0, age-6))
	var mature := rows.size() >= 8
	return {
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
			if not row is Array or row.size() != 3:
				return false
			for n in row:
				if not (n is int or n is float) or not is_finite(n) or n < 1 or n > (10_000_000 if expansion else 2_000_000) or n != int(n):
					return false
			if row[0] > (600_000 if expansion else 120_000) or row[1] > row[0] or row[2] < row[0]:
				return false
			restored[id].append([int(row[0]), int(row[1]), int(row[2])])
	cohorts = restored
	return true
