extends SceneTree

const Company := preload("res://company.gd")
const Team := preload("res://team.gd")
const Saves := preload("res://saves.gd")
const Design := preload("res://design.gd")
const CARD := [30,32, 290,32, 290,140, 30,140, 30,32]
const BUTTON := [160,350, 210,400, 160,450, 110,400, 160,350]
const SLOT := [25,300, 295,300]
const STAR := [190,190, 220,240, 270,170]
const DESIGNS := [[CARD, BUTTON], [CARD, BUTTON, SLOT], [CARD, BUTTON, SLOT, STAR]]
var failures := 0


func _initialize() -> void:
	_test_week()
	_test_bakery()
	_test_agents()
	_test_roster()
	_test_legacy_roster()
	_test_bankruptcy()
	_test_campaign([0, 1, 0, 1], false)
	_test_campaign([1, 0, 1, 0], true)
	_test_campaign([1, 0, 1, 0], true, true)
	_test_restore()
	_test_legacy_capacity()
	_test_saves()
	if failures == 0:
		print("Passed drawing releases, teammate jobs, three campaigns, bankruptcy, legacy saves and slot updates.")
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


func _ship(sim: Company) -> bool:
	sim.drafts = DESIGNS[sim.product].duplicate(true)
	var score: int = Design.evaluate(sim.drafts, sim.product + 1).score
	var plan := sim.launch_plan(score)
	var before := sim.to_dict()
	if not sim.launch(score):
		_expect(false, "Publish v%d: %s" % [sim.product + 1, plan.disabled])
		return false
	_expect(sim.week == before.week + 1 and sim.product == before.product + 1, "A release takes one week")
	_expect(sim.published == before.drafts and sim.drafts.is_empty() and sim.rating == score, "Store last drawing")
	_expect(sim.customers == before.customers + plan.added and sim.cash == maxi(0, before.cash + plan.net), "Release preview")
	return true


func _test_week() -> void:
	var sim := Company.new()
	sim.setup("  Ayo ", " Early Bird  ")
	_expect(sim.founder == "Ayo" and sim.name == "Early Bird", "Trim names")
	_expect(sim.cash == 2_000 and sim.week == 1 and sim.weekly_net == -250, "Eight weeks of runway")
	_expect(sim.valuation == 0 and sim.product == 0 and sim.capacity == 4, "No product before drawing")
	var before := sim.to_dict()
	var cards := sim.offers()
	_expect(cards.size() == 4, "Four actions")
	for i in cards.size():
		_expect(cards[i].id == ["build", "pitch", "scale", "work"][i], "Action order matches hotkeys")
	for id in ["build", "pitch", "scale", "unknown"]:
		_expect(not sim.choose(id) and sim.to_dict() == before, "No bypass via " + id)
	_expect(not sim.launch(100), "Empty submission")
	sim.drafts = [CARD]
	_expect(not sim.launch(100), "Forged score")
	sim.drafts = [CARD, BUTTON]
	_expect(not sim.launch(49) and not sim.launch(101), "Enforce score bounds")
	var saved := sim.to_dict()
	sim.drafts.clear()
	_expect(sim.restore(saved) and sim.drafts.size() == 2, "Resume a draft")
	_expect(sim.choose("work") and sim.cash == 2500 and sim.drafts == saved.drafts, "Freelance with draft")


func _test_bakery() -> void:
	var sim := Company.new()
	_ship(sim)
	_expect(sim.customers == 4 and sim.cash == 1690, "Four launch subscriptions")
	_expect(sim.valuation == 20_000 and sim.dilemma().options.size() == 2, "Bakery dilemma")
	var pilot := sim.to_dict()
	_expect(not sim.choose("work") and not sim.decide(-1) and not sim.decide(2), "Story pauses the clock")
	_expect(sim.to_dict() == pilot, "Invalid choices preserve the pilot")
	_expect(sim.decide(0) and sim.cash == 2290 and sim.week == 2, "Bakery consulting payment")
	_expect(sim.dilemma().is_empty() and not sim.decide(0), "One reward only")
	_expect(sim.restore(pilot) and sim.decide(1), "Restore pending bakery story")
	_expect(sim.capacity == 20 and sim.product == 1, "Free hosting, no free upgrade")
	sim.drafts = sim.published.duplicate(true)
	_expect(not sim.launch(100) and sim.launch_plan(100).disabled.contains("Change"), "Reject same drawing")
	_expect(sim.choose("pitch") and sim.customers == 8, "Normal referrals")
	sim.choose("work")
	_expect(sim.week == 4 and sim.choose("pitch") and sim.customers == 20, "Market week bonus")
	_expect(not sim.choose("scale") and not sim.choose("pitch"), "V1 gate")
	_expect(sim.assign(0, "sales") and sim.choose("work") and sim.customers == 20, "Agents obey the gate")


func _test_agents() -> void:
	var sim := Company.new()
	_expect(sim.jobs.size() == 12 and sim.jobs[0] == "idle" and sim.jobs.count("vacant") == 11, "Pulse starts idle")
	_expect(not sim.hire(0) and not sim.hire(12) and not sim.hire(-1), "Guard invalid hires")
	_expect(not sim.assign(1, "sales") and not sim.assign(0, "other"), "Require a hired agent and valid job")
	_expect(sim.hire(1) and sim.cash == 800 and sim.week == 1 and not sim.hire(1), "One-time hiring fee")
	_expect(not sim.hire(2) and sim.hire_cost(2) == 12_000, "Cannot spend beyond the current balance")
	_expect(sim.assign(0, "contract") and sim.history[0].contains("Pulse"), "Name the assigned teammate")
	_expect(sim.assign(1, "sales") and sim.choose("work") and sim.cash == 1450, "Contract fee while freelancing")
	_expect(sim.customers == 0 and sim.assign(1, "hosting"), "No sales before launch")
	_ship(sim)
	_expect(sim.capacity == 20 and sim.cash == 990, "Hosting fee and contract included at launch")
	var sponsor := Company.new()
	sponsor.restore(sim.to_dict())
	_expect(sponsor.dilemma().options[1].title.contains("Athina"), "Show whom the sponsor will hire")
	_expect(sponsor.decide(1) and sponsor.jobs[2] == "idle" and sponsor.cash == 990, "Sponsored teammate is free")
	_expect(sponsor.hire_cost(10) == 24_000, "Sponsored teammate counts in the next hiring tier")
	sim.decide(0)
	sim.assign(1, "sales")
	var net: int = _offer(sim, "work").net
	var cash := sim.cash
	_expect(sim.choose("work") and sim.customers == 5 and sim.cash == cash + net, "Sales with contract income")
	_expect(sim.assign(0, "idle") and sim.assign(1, "idle"), "Jobs can be paused freely")
	sim.setup("A", "B")
	sim.hire(1)
	sim.assign(0, "hosting")
	_ship(sim)
	_expect(sim.capacity == 4 and sim.cash == 490, "Hosting protects the cash reserve")


func _test_roster() -> void:
	var sim := Company.new()
	sim.cash = 2_000_000
	var order := [11, 8, 1, 10, 9, 2, 4, 3, 5, 6, 7]
	for n in order.size():
		var cost := 1_200 if n == 0 else 12_000 * n
		var i: int = order[n]
		_expect(sim.hire_cost(i) == cost and sim.hire(i), "Hire by headcount in any office")
		_expect(sim.history[0].contains(Team.NAMES[i]), "Log the teammate's name")
	_expect(sim.jobs.count("idle") == 12 and sim.cash == 1_338_800 and sim.week == 1, "Twelve available teammates")

	var launch := Company.new()
	launch.restore(sim.to_dict())
	for i in 4:
		launch.assign(i, "hosting")
		launch.assign(i + 4, "contract")
	var balance := launch.cash
	_ship(launch)
	_expect(launch.capacity == 20 and launch.cash == balance - 310 + 375 - 210, "Launch honors team totals")

	# Freeze the same market for each staff level to isolate each job's effect.
	sim.week = 10
	sim.product = 3
	sim.customers = 100
	sim.capacity = 500
	sim.milestones = 2
	for n in 4:
		var sales: int = [25, 40, 50, 60][n]
		var income: int = [350, 613, 788, 875][n]
		var price: int = [12_700, 11_430, 10_160, 8_890][n]
		var preview := sim.job_effect("sales", n)
		_expect(sim.assign(n, "sales") and sim.assign(n + 4, "contract") and sim.assign(n + 8, "hosting"), "Staff each job")
		_expect(preview == sim.job_effect("sales", n) and preview.contains("+%d%%" % sales), "Projected team total")
		_expect(sim.job_effect("contract", n + 4).contains("$%d/" % income), "Contract team total")
		for id in ["scale", "pitch", "work"]:
			var trial := Company.new()
			_expect(trial.restore(sim.to_dict()), "Restore staffed company")
			var net := sim.weekly_net + income + sales * 10
			if id == "work":
				net += 1_350
			else:
				net -= price
				if id == "pitch":
					net += 3_000
			_expect(_offer(trial, id).net == net, "Team preview for " + id)
			_expect(trial.choose(id) and trial.cash == sim.cash + net, "Team settlement for " + id)
			_expect(trial.customers == 100 + sales + (300 if id == "pitch" else 0), "Sales team growth")
			_expect(trial.capacity == (500 if id == "work" else 2500), "Negotiated manual and automatic hosting")
	var full := sim.to_dict()
	_expect(not sim.assign(8, "sales") and sim.to_dict() == full, "Reject fifth salesperson without losing assignment")
	_expect(sim.job_effect("sales", 8).contains("Full"), "Explain full jobs")
	_expect(sim.assign(0, "idle") and sim.assign(8, "sales") and sim.assign(0, "hosting"), "Switch roles for free")
	_expect(sim.cash == full.cash and sim.week == full.week, "No cost to rearrange a team")
	full.jobs[8] = "sales"
	_expect(not sim.restore(full), "Reject saved assignments exceeding the cap")


func _test_legacy_roster() -> void:
	var sim := Company.new()
	_ship(sim)
	sim.decide(0)
	sim.drafts = DESIGNS[1]
	var old := sim.to_dict()
	old.version = 2
	old.jobs = ["contract", "vacant", "hosting"]
	_expect(sim.restore(JSON.parse_string(JSON.stringify(old))), "Read three-seat v2 save")
	_expect(sim.jobs.slice(0, 3) == old.jobs and sim.jobs.count("vacant") == 10, "Preserve original seat indices")
	_expect(sim.hire_cost(10) == 12_000, "Migrated hire tier counts hired teammates")
	_expect(sim.published == old.published and sim.drafts == old.drafts, "Keep sketches when expanding the roster")
	_expect(sim.to_dict().version == 3 and sim.to_dict().jobs.size() == 12, "Write the expanded save format")
	old.jobs = ["sales", "vacant", "sales"]
	_expect(not sim.restore(old), "Reject invalid duplicate assignment in legacy data")


func _test_bankruptcy() -> void:
	var sim := Company.new()
	sim.hire(1)
	_ship(sim)
	sim.decide(1)
	_ship(sim)
	var before := sim.to_dict()
	_expect(sim.cash > 0 and sim.choose("work") and sim.cash > before.cash, "Freelance rescue")
	_expect(sim.restore(before) and sim.choose("scale"), "Overspend on servers")
	_expect(sim.cash == 0 and sim.status == "lost", "Bankruptcy")
	_test_terminal(sim)
	sim.setup("  ", "")
	_expect(sim.to_dict() == Company.new().to_dict(), "Setup clears all state")


func _test_terminal(sim: Company) -> void:
	var before := sim.to_dict()
	_expect(sim.offers().is_empty() and sim.dilemma().is_empty(), "No further decisions")
	_expect(not sim.choose("work") and not sim.decide(0) and sim.to_dict() == before, "Ending stays fixed")
	_expect(Company.new().restore(before), "Save the ending")


func _test_campaign(answers: Array, use_agents: bool, full_team := false) -> void:
	var sim := Company.new()
	var seen := []
	if use_agents:
		sim.assign(0, "contract")
	for step in 45:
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
			_expect(sim.product == before.product, "Stories never upgrade the app")
			continue
		if sim.capacity == 200_000:
			_expect(not _offer(sim, "scale").disabled.is_empty() and not sim.choose("scale"), "Server limit")
		if use_agents:
			for i in range(1, 12 if full_team else 3):
				if sim.jobs[i] == "vacant" and sim.cash > sim.hire_cost(i) * 2:
					sim.hire(i)
					sim.assign(i, ["contract", "sales", "hosting"][i % 3])
		if sim.product == 0 or (sim.product < 3 and sim.customers == [0, 20, 500][sim.product]):
			if sim.product > 0:
				var hint := "Ship v%d" % (sim.product + 1)
				_expect(_offer(sim, "scale").effect == hint and _offer(sim, "pitch").effect == hint, "Release gate hint")
				_expect(not sim.choose("scale") and not sim.choose("pitch"), "Cannot outgrow a version")
			if not _ship(sim):
				return
			continue
		before = sim.to_dict()
		var id := "scale" if sim.customers == sim.capacity else "pitch"
		if _offer(sim, id).net + sim.cash <= 0:
			id = "work"
		var net: int = _offer(sim, id).net
		_expect(sim.choose(id) and sim.week == before.week + 1, "Commit one week")
		_expect(sim.cash == before.cash + net and sim.customers <= sim.capacity, "Settlement matches offer")
	_expect(seen.size() == 4 and sim.product == 3, "All four stories and three releases")
	_expect(sim.week <= 31, "Win within 30 weeks")
	if full_team:
		_expect(not sim.jobs.has("vacant") and not sim.jobs.has("idle"), "Assign all twelve during a normal campaign")
	print("Assigned teammates: ", sim.jobs.size() - sim.jobs.count("vacant") - sim.jobs.count("idle"), ", weeks: ", sim.week - 1)
	_expect(sim.status == "won" and sim.valuation == Company.GOAL, "Unicorn valuation")
	_test_terminal(sim)


func _test_restore() -> void:
	var sim := Company.new()
	for i in 100:
		sim.choose("work")
	_ship(sim)
	_expect(sim.week == 102 and sim.history.size() == 50 and sim.history[0].contains("Shipped"), "Latest results first")
	var before := sim.to_dict()
	var invalid := {
		"version": 0, "name": " ", "founder": 0, "week": 0, "cash": NAN, "product": -1,
		"customers": 5, "capacity": 4.5, "milestones": 2, "status": "won", "history": [false],
		"jobs": ["sales", "idle", "sales"], "drafts": [[-2, 0]], "published": [[1, 2, 3]],
		"rating": 101, "partner": 1,
	}
	for key in invalid:
		var bad := before.duplicate()
		bad[key] = invalid[key]
		_expect(not sim.restore(bad), "Reject invalid " + key)
		bad.erase(key)
		_expect(not sim.restore(bad), "Reject missing " + key)
		_expect(sim.to_dict() == before, "Invalid save did not mutate the run")
	var too_many := []
	too_many.resize(33)
	too_many.fill(CARD)
	var too_long := []
	too_long.resize(514)
	too_long.fill(10)
	for drawing in [too_many, [too_long], [[0, 0, 321, 18]], [[0, 0, 56, 481]], [[0, 0, NAN, 0]]]:
		var bad := before.duplicate()
		bad.drafts = drawing
		_expect(not sim.restore(bad), "Enforce stroke limits")


func _test_legacy_capacity() -> void:
	var sim := Company.new()
	var legacy := {
		"version": 1, "founder": "Jo", "name": "Counter", "week": 16, "cash": 10_000,
		"product": 1, "customers": 100, "capacity": 2500, "milestones": 2,
		"status": "playing", "history": [],
	}
	_expect(sim.restore(legacy) and sim.capacity == 2500 and sim.customers == 100, "Keep prepaid legacy capacity")
	_expect(not sim.choose("pitch") and _offer(sim, "pitch").effect == "Ship v2", "Guide legacy company")
	_expect(sim.assign(0, "sales") and sim.choose("work") and sim.customers == 100, "Keep existing customers")
	_expect(_ship(sim) and sim.choose("pitch") and sim.customers == 500, "Unlock the next market")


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
	sim.assign(0, "contract")
	_ship(sim)
	sim.drafts = DESIGNS[1]
	_expect(store.write_save(id, sim.to_dict()), "Update in place")
	_expect(not store.write_save(id, {}), "Reject an invalid replacement")
	slots = store.read_saves()
	_expect(slots.size() == 2 and slots[0].company == sim.to_dict(), "Latest slot first, with intact names")
	_expect(sim.restore(slots[1].company) and sim.decide(1), "Resume the other slot independently")
	_expect(sim.product == 1 and sim.published.is_empty() and sim.jobs == Company.START_JOBS, "Migrate v1 save")
	DirAccess.remove_absolute(store.file_path)
