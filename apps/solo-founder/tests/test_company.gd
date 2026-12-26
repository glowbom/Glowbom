extends SceneTree

const Company := preload("res://company.gd")
const Saves := preload("res://saves.gd")
var failures := 0


func _initialize() -> void:
	_test_week()
	_test_bakery()
	_test_market()
	_test_bankruptcy()
	_test_campaign([0, 1, 0, 1], 2, 24)
	_test_campaign([1, 0, 1, 0], 3, 20)
	_test_restore()
	_test_saves()
	if failures == 0:
		print("Passed weekly decisions, both campaigns, bankruptcy, restoration and save slots.")
	quit(1 if failures else 0)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)


func _offer(sim: Company, id: String) -> Dictionary:
	for card in sim.offers():
		if card.id == id:
			return card
	return {}


func _test_week() -> void:
	var sim := Company.new()
	sim.setup("  Ayo ", " Early Bird  ")
	_expect(sim.founder == "Ayo" and sim.name == "Early Bird", "Trim names")
	_expect(sim.cash == 2_000 and sim.week == 1 and sim.weekly_net == -250, "Eight weeks of runway")
	_expect(sim.valuation == 0 and sim.product == 1 and sim.capacity == 4, "Initial product")
	var before := sim.to_dict()
	var cards := sim.offers()
	_expect(cards.size() == 4, "Four actions")
	for i in cards.size():
		var card: Dictionary = cards[i]
		_expect(card.id == ["build", "pitch", "scale", "work"][i], "Action order matches hotkeys")
		_expect(card.net == [-350, -240, -550, 500][i], "Starting cost for " + card.id)
		_expect(card.disabled == "" and not card.detail.is_empty(), "Available action")
		var branch := Company.new()
		_expect(branch.restore(before) and branch.choose(card.id), "Commit " + card.id)
		_expect(branch.week == 2 and branch.history.size() == 1, "Record one weekly result")
		_expect(branch.cash == sim.cash + card.net, "Exact net preview")
	_expect(not sim.choose("unknown") and sim.to_dict() == before, "Preview and invalid actions are free")


func _test_bakery() -> void:
	var sim := Company.new()
	_expect(sim.choose("pitch") and sim.customers == 1 and sim.cash == 1_760, "First subscription")
	_expect(sim.valuation == 5_000 and sim.dilemma().options.size() == 2, "Bakery dilemma")
	var pilot := sim.to_dict()
	_expect(not sim.choose("pitch") and not sim.decide(-1) and not sim.decide(2), "Wait for a valid choice")
	_expect(sim.to_dict() == pilot, "Invalid choices preserve the pilot")
	_expect(sim.decide(0) and sim.cash == 2_360 and sim.week == 2, "Bakery consulting payment")
	_expect(sim.history.size() == 2 and sim.dilemma().is_empty() and not sim.decide(0), "One reward only")
	_expect(sim.choose("pitch") and sim.customers == 2, "Default referrals")
	_expect(sim.restore(pilot) and sim.decide(1), "Restore pending bakery story")
	_expect(sim.cash == 1_760 and sim.product == 2 and sim.week == 2, "Free product upgrade")
	_expect(sim.choose("pitch") and sim.customers == 3, "Pickup codes generate referrals")


func _test_market() -> void:
	var sim := Company.new()
	sim.choose("pitch")
	sim.decide(0)
	sim.choose("build")
	var built := sim.to_dict()
	_expect(sim.choose("pitch") and sim.customers == 3, "Product attracts two leads")
	_expect(sim.choose("pitch") and sim.customers == sim.capacity, "Clip demand to server space")
	_expect(not _offer(sim, "pitch").disabled.is_empty() and not sim.choose("pitch"), "No overselling")
	_expect(sim.restore(built) and sim.choose("scale"), "Expand one week earlier")
	_expect(sim.week == 4 and sim.capacity == 20 and sim.choose("pitch"), "Market week")
	_expect(sim.customers == 4, "Market adds 50 percent more leads")


func _test_bankruptcy() -> void:
	var sim := Company.new()
	for i in 3:
		sim.choose("build")
	var before := sim.to_dict()
	_expect(sim.cash > 0 and sim.choose("work") and sim.cash > before.cash, "Freelance rescue")
	_expect(sim.restore(before) and sim.choose("build"), "Spend the last savings")
	_expect(sim.cash == 0 and sim.status == "lost", "Bankruptcy")
	_test_terminal(sim)
	sim.setup("  ", "")
	_expect(sim.to_dict() == Company.new().to_dict(), "Setup clears all state")


func _test_terminal(sim: Company) -> void:
	var before := sim.to_dict()
	_expect(sim.offers().is_empty() and sim.dilemma().is_empty(), "No further decisions")
	_expect(not sim.choose("work") and not sim.decide(0) and sim.to_dict() == before, "Ending stays fixed")
	_expect(Company.new().restore(before), "Save the ending")


func _test_campaign(answers: Array, level: int, weeks: int) -> void:
	var sim := Company.new()
	var seen := []
	for step in 32:
		if sim.status != "playing":
			break
		var before := sim.to_dict()
		var resumed := Company.new()
		_expect(resumed.restore(JSON.parse_string(JSON.stringify(before))), "Round-trip JSON numbers")
		_expect(resumed.to_dict() == before and resumed.offers() == sim.offers(), "Same choices after reload")
		sim = resumed
		var event := sim.dilemma()
		if not event.is_empty():
			_expect(not seen.has(event.title), "One visit to each milestone")
			_expect(sim.decide(answers[seen.size()]), "Answer milestone")
			seen.append(event.title)
			_expect(sim.week == before.week and sim.milestones == seen.size(), "Free milestone choice")
			continue
		if sim.capacity == 200_000:
			_expect(not _offer(sim, "scale").disabled.is_empty() and not sim.choose("scale"), "Server limit")
		var id := "pitch"
		if sim.customers == sim.capacity:
			id = "scale"
		elif sim.customers > 0 and sim.product < level:
			id = "build"
		if _offer(sim, id).net + sim.cash <= 0:
			id = "work"
		var net: int = _offer(sim, id).net
		_expect(sim.choose(id) and sim.week == before.week + 1, "Commit one week")
		_expect(sim.cash == before.cash + net and sim.customers <= sim.capacity, "Settlement matches offer")
	_expect(seen.size() == 4 and sim.week == weeks + 1, "Finish a %d-week route" % weeks)
	_expect(sim.status == "won" and sim.valuation == Company.GOAL, "Unicorn valuation")
	_test_terminal(sim)


func _test_restore() -> void:
	var sim := Company.new()
	for i in 100:
		sim.choose("work")
	sim.choose("pitch")
	_expect(sim.week == 102 and sim.history.size() == 50 and sim.history[0].contains("bakery"), "Latest results first")
	var before := sim.to_dict()
	var invalid := {
		"version": 0, "name": " ", "founder": 0, "week": 0, "cash": NAN, "product": -1,
		"customers": 5, "capacity": 4.5, "milestones": 2, "status": "won", "history": [false],
	}
	for key in invalid:
		var bad := before.duplicate()
		bad[key] = invalid[key]
		_expect(not sim.restore(bad), "Reject invalid " + key)
		bad.erase(key)
		_expect(not sim.restore(bad), "Reject missing " + key)
		_expect(sim.to_dict() == before, "Invalid save did not mutate the run")


func _test_saves() -> void:
	# Exercise the real desktop file code without touching the player's own slots.
	var temp := FileAccess.create_temp(FileAccess.WRITE, "solo-founder-test", "json", true)
	_expect(temp != null, "Temporary save file")
	if not temp:
		return
	var store := Saves.new()
	store.file_path = temp.get_path_absolute()
	temp.store_string('[null, {"id":"broken","company":{}}, {"id":"web","company":{"version":1,"founder":"Ayo","name":"Bakery","week":2,"cash":1760,"customers":1,"capacity":4,"product":1,"milestones":0,"status":"playing","history":["Bakery pilot"]}}]')
	temp.close()
	var slots := store.read_saves()
	_expect(slots.size() == 1 and slots[0].id == "web", "Accept a browser save and skip broken entries")
	var sim := Company.new()
	sim.setup("Aya", 'Café "Daybreak"')
	var id := store.new_id()
	_expect(not id.is_empty() and id != store.new_id(), "Distinct local save IDs")
	_expect(store.write_save(id, sim.to_dict()), "Add a new company")
	sim.choose("build")
	_expect(store.write_save(id, sim.to_dict()), "Update in place")
	_expect(not store.write_save(id, {}), "Reject an invalid replacement")
	slots = store.read_saves()
	_expect(slots.size() == 2 and slots[0].company == sim.to_dict(), "Latest slot first, with intact names")
	_expect(sim.restore(slots[1].company) and sim.decide(1), "Resume the other slot independently")
	DirAccess.remove_absolute(store.file_path)
