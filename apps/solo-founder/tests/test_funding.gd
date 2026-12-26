extends SceneTree

const Funding := preload("res://funding.gd")
var failures := 0


func _initialize() -> void:
	_test_profiles()
	_test_review()
	_test_expiry()
	_test_inbound_and_pivots()
	_test_rounds()
	_test_validation()
	if failures == 0:
		print("Passed funding profiles, delayed reviews, inbound interest, pivots, dilution and saves.")
	quit(1 if failures else 0)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)


func _metrics(day: int, version := 0, paid := 0, active := 0, retention := -1, usage := -1) -> Dictionary:
	return {
		"day": day, "customers": paid, "users": maxi(active, paid), "revenue": paid * 10,
		"product": version, "cash": 2_000, "rating": 85 if version else 0,
		"retention": retention, "stickiness": usage, "track": "ping",
	}


func _reload(sim: Funding, metrics: Dictionary) -> void:
	var snapshot := sim.to_dict()
	var view := sim.info(metrics)
	_expect(sim.restore(JSON.parse_string(JSON.stringify(snapshot))), "Restore " + sim.state)
	_expect(sim.to_dict() == snapshot and sim.info(metrics) == view, "Preserve quote and clock on reload")


func _test_profiles() -> void:
	for boom in [false, true]:
		for repeat in [false, true]:
			var sim := Funding.new()
			sim.setup(boom, repeat)
			var m := _metrics(1)
			_expect(sim.pitch(m), "Every founder can try outreach")
			var delay := 3 - int(boom) - int(repeat)
			_expect(sim.info(m).days == delay and sim.state == "pending", "Market and reputation set wait")
			m.day += delay
			sim.advance(m)
			if boom and repeat:
				_expect(sim.info(m).amount == 3000 and sim.info(m).equity > 0, "Reputation opens a pre-launch round")
			else:
				_expect(sim.state == "cooldown" and sim.info(m).advice.contains("v1"), "Show a product first")
			sim.setup(boom, repeat, 22)
			m = _metrics(22, 1, 2)
			_expect(sim.day == 22 and sim.pitch(m), "Migrate an existing company at its current day")
			m.day += delay
			sim.advance(m)
			_expect((sim.state == "offer") == (boom or repeat), "Two paying pilots need a warmer introduction")


func _test_review() -> void:
	var sim := Funding.new()
	var m := _metrics(1)
	_expect(not sim.decline() and sim.accept() == 0 and sim.founder == 100.0, "No financing without a quote")
	_expect(sim.pitch(m) and not sim.pitch(m) and not sim.info(m).can_pitch, "One active review")
	sim.advance(m)
	_expect(sim.day == 1 and sim.info(m).days == 3, "Review advances only with the company clock")
	sim.advance(_metrics(3))
	_reload(sim, _metrics(3))
	m = _metrics(4, 1, 1)
	sim.advance(m)
	_expect(sim.state == "cooldown" and sim.info(m).advice.contains("$40"), "A pass names the revenue target")
	_expect(not sim.pitch(m) and sim.accept() == 0 and sim.raised == 0, "Pass gives no equity or cash")
	_reload(sim, m)
	m = _metrics(6, 1, 2)
	sim.advance(m)
	_expect(sim.pitch(m), "Retry after the cooldown")
	m = _metrics(9, 1, 4)
	sim.advance(m)
	var offer := sim.info(m)
	_expect(sim.state == "offer" and offer.days == 3, "Evaluate the latest numbers")
	_expect(offer.post == offer.pre + offer.amount and offer.pre >= 20_000, "Post-money adds the check to the pre-money price")
	_expect(is_equal_approx(offer.equity, 100.0 * offer.amount / offer.post), "Price determines dilution")
	m = _metrics(10, 2, 100)
	sim.advance(m)
	_expect(sim.info(m).amount == offer.amount and sim.info(m).pre == offer.pre, "Offers lock through market changes")
	_reload(sim, m)
	_expect(sim.decline() and not sim.decline() and sim.accept() == 0, "A declined offer cannot settle")
	_expect(sim.raised == 0 and sim.founder == 100.0 and sim.rounds == 0, "Declining costs no equity")


func _test_expiry() -> void:
	var sim := Funding.new()
	sim.setup(true, true)
	sim.pitch(_metrics(1))
	sim.advance(_metrics(2))
	sim.advance(_metrics(4))
	_expect(sim.state == "offer" and sim.info(_metrics(4)).days == 1, "Last day of validity")
	sim.advance(_metrics(5))
	_expect(sim.state == "cooldown" and sim.info(_metrics(5)).title.contains("expired"), "Deadline expires the offer")
	_expect(sim.accept() == 0 and not sim.pitch(_metrics(5)), "Cannot revive an expired offer")
	sim.advance(_metrics(6))
	sim.advance(_metrics(2))
	_expect(sim.day == 6 and sim.info(_metrics(6)).days == 1, "Clock cannot move backward")
	sim.advance(_metrics(7))
	_expect(sim.pitch(_metrics(7)), "Fresh outreach after expiry")
	sim.advance(_metrics(17))
	_expect(sim.state == "ready" and sim.accept() == 0, "Skipped days do not extend the window")


func _test_inbound_and_pivots() -> void:
	var sim := Funding.new()
	sim.advance(_metrics(7, 1, 0, 1000))
	sim.advance(_metrics(8, 1, 0, 1000, 39, 30))
	sim.advance(_metrics(9, 1, 0, 1000, 40, 29))
	_expect(sim.state == "ready", "Audience alone does not create interest")
	var m := _metrics(10, 1, 0, 80, 40, 30)
	sim.advance(m)
	_expect(sim.info(m).inbound and sim.state == "pending" and sim.info(m).days == 1, "Retained free users attract interest")
	_reload(sim, m)
	m.day = 11
	sim.advance(m)
	_expect(sim.info(m).inbound and sim.state == "offer", "Inbound review still takes a day")
	sim.pivot()
	_expect(sim.accept() == 0 and sim.track.is_empty() and sim.state == "cooldown", "Pivot withdraws term sheet")
	m.track = "rides"
	_reload(sim, m)
	sim.pivot()
	_expect(not sim.pitch(m), "Pivot cannot skip the cooldown")
	m.day += 2
	sim.advance(m)
	_expect(sim.state == "ready" and not sim.info(m).inbound, "No repeated inbound while swapping projects")
	_expect(sim.pitch(m), "Can still seek investment manually")
	sim.pivot()
	m.day += 2
	sim.advance(m)
	_expect(sim.pitch(m) and sim.track == "rides", "Reopen after a canceled review")
	m.track = "ping"
	m.day += 1
	sim.advance(m)
	_expect(sim.state == "cooldown" and sim.track.is_empty(), "Product mismatch also withdraws the pitch")


func _test_rounds() -> void:
	var sim := Funding.new()
	sim.setup(true, true)
	var ownership := 100.0
	var total := 0
	for stage in 3:
		var paid: int = [0, 25, 500][stage]
		var m := _metrics(sim.day, stage + 1, paid, paid, 45, 45)
		_expect(sim.pitch(m), "Pitch an eligible stage")
		m.day += 1
		sim.advance(m)
		var offer := sim.info(m)
		_expect(sim.state == "offer" and offer.round == Funding.STAGES[stage], "Reach each stage in order")
		_expect(offer.equity >= 10.0 and offer.equity <= 20.0 and offer.amount > 0, "Priced round sells a real stake")
		total += int(offer.amount)
		ownership *= float(offer.pre) / offer.post
		_expect(is_equal_approx(offer.after, ownership), "Show compounded ownership before signing")
		_expect(sim.accept() == offer.amount and sim.accept() == 0, "Credit a signed check once")
		sim.pivot()
		_reload(sim, m)
		_expect(sim.rounds == stage + 1 and sim.raised == total, "Preserve signed deals after pivot and reload")
		_expect(is_equal_approx(sim.founder, ownership), "Dilute remaining shares, not the original percentage")
		if stage == 0:
			_expect(not sim.pitch(m), "Do not stack same-day rounds")
			sim.advance(_metrics(4, 2, 25))
			_expect(sim.pitch(_metrics(4, 2, 25)), "Start seed review")
			sim.advance(_metrics(5, 2, 25))
			_expect(sim.info(_metrics(5)).advice.contains("seven"), "Missing cohort has distinct feedback")
			sim.advance(_metrics(7, 2, 25, 25, 10, 55))
			var advice: String = sim.info(_metrics(7, 2, 25, 25, 10, 55)).advice
			_expect(advice.contains("20%"), "Name the retention threshold")
			advice = sim.info(_metrics(7, 2, 25, 25, 55, 0)).advice
			_expect(advice.contains("DAU/WAU"), "Usage matters independently")
		elif stage == 1:
			sim.advance(_metrics(sim.day + 2, 3, 500))
	_expect(sim.state == "closed" and sim.founder < 100.0, "Funding cap")
	sim.advance(_metrics(30, 3, 5000, 10_000, 100, 100))
	_expect(not sim.pitch(_metrics(30)) and sim.state == "closed", "No unlimited equity rounds")
	sim.setup(false, false)
	_expect(sim.to_dict() == Funding.new().to_dict(), "New game resets fundraising")


func _test_validation() -> void:
	var sim := Funding.new()
	sim.setup(true, true)
	sim.pitch(_metrics(1))
	sim.advance(_metrics(2))
	sim.accept()
	sim.advance(_metrics(4, 2, 25))
	sim.pitch(_metrics(4, 2, 25))
	sim.advance(_metrics(5, 2, 25, 25, 45, 45))
	var saved := sim.to_dict()
	_expect(saved.state == "offer" and saved.deals.size() == 1, "Validation fixture")
	for key in saved:
		var bad := saved.duplicate(true)
		bad.erase(key)
		_expect(not sim.restore(bad), "Reject missing " + key)
	var invalid := {
		"version": 2, "day": 0, "boom": 1, "repeat_founder": "false", "inbound": 0, "contacted": null,
		"state": "ready", "reason": "signed", "until": saved.day, "track": "", "offer": {}, "deals": [1],
	}
	for key in invalid:
		var bad := saved.duplicate(true)
		bad[key] = invalid[key]
		_expect(not sim.restore(bad), "Reject inconsistent " + key)
	for key in ["multiple", "day", "customers"]:
		for value in [-1, 0.25, NAN, "7", 10_000_000]:
			var bad := saved.duplicate(true)
			bad.offer[key] = value
			_expect(not sim.restore(bad), "Reject invalid quote " + key)
			bad = saved.duplicate(true)
			bad.deals[0][key] = value
			_expect(not sim.restore(bad), "Reject invalid signed " + key)
	_expect(sim.to_dict() == saved, "Invalid restore is atomic")
	_expect(sim.restore(saved), "Accept consistent terms")
	saved.deals[0].multiple = 0
	saved.offer.clear()
	_expect(sim.founder > 0 and sim.accept() > 0, "External data cannot alter live terms")
