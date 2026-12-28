extends SceneTree
## A passive LP and the manager of an unrelated fund can be the same founder.
const Config := preload("res://custom_config.gd")
const Company := preload("res://company.gd")
const Pack := preload("res://custom_pack.gd")
const Fixture := preload("res://tests/test_fund_operations.gd")
const View := preload("res://career_view.gd")
var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failures += 1

func _initialize() -> void:
	call_deferred("_run")

func _sale() -> Company:
	var fixture := Fixture.new()
	var sim := fixture._sale()
	fixture.free()
	return sim

func _reload(sim: Company) -> void:
	var data := sim.to_dict()
	var quote := sim.career_info()
	_check(sim.restore(JSON.parse_string(JSON.stringify(data))) and sim.to_dict()==data and sim.career_info()==quote,"Reload locked LP terms, cash and timing")

func _offer() -> void:
	var fresh := Company.new()
	fresh.setup("Sam","Sundown","model")
	_check(not fresh.career_info().lp.invite and not fresh.career_action("lp_commit"),"No access before an exit")
	var sim := _sale()
	var opening := sim.career_info()
	_check(opening.lp.invite.name=="Tidal Works I" and opening.lp.invite.days==3 and not opening.lp.invite.has("rolls"),"Manager invites founder on first exit")
	_check(sim.career_action("lp_pass") and not sim.career_action("lp_commit") and not sim.career_action("lp_pass"),"Pass once")
	_reload(sim)
	for i in 4:
		_check(not sim.career_info().lp.invite and sim.career_action("advance"),"Respect time between invitations")
	var second: Dictionary = sim.career_info().lp.invite
	_check(second.name=="Parallax Seed" and sim.career_info().wealth==opening.wealth,"New manager with fresh terms, no charge")
	for i in second.days:
		_check(sim.career_action("advance"),"Wait a day")
	_check(not sim.career_info().lp.invite and not sim.career_action("lp_commit") and sim.career_info().wealth==opening.wealth,"Decline by expiry")
	var legacy := sim.to_dict()
	legacy.career.erase("lp")
	_check(sim.restore(legacy) and sim.career_info().lp.invite,"Earlier post-exit saves get the invitation")
	_check(sim.next_venture("New","voice",false) and sim.choose("work") and not sim.career_action("lp_commit"),"No signing during an active task")
	_check(sim.finish_task() and sim.career.pay_personal(sim.career_info().wealth-1),"Spend down personal cash")
	_check(not sim.career_info().lp.invite.can_sign and not sim.career_action("lp_commit") and sim.career_action("lp_pass"),"No personal overdraft")

func _terms() -> void:
	var rules := Config.defaults("career").duplicate(true)
	var fund: Dictionary = rules.lp.funds[0]
	fund.merge({"commitment":10001,"hold":4,"chance":100,"upside_pct":300,"carry_pct":20},true)
	Config.install({"career":rules},{})
	var sim := _sale()
	Config.reset()
	var opening := sim.career_info()
	var cash := sim.cash
	_check(sim.career_action("lp_commit") and not sim.career_action("lp_commit"),"Sign an invitation across a pack change once")
	_check(sim.career_info().wealth==opening.wealth-10001 and sim.cash==cash,"Charge only personal cash")
	_check(sim.career_action("fund") and sim.career_action("angel"),"Simultaneously manage a fund and angel invest")
	_check(sim.career_info().fund==opening.target and sim.career_info().portfolio.size()==1,"LP capital doesn't change either portfolio")
	_check(sim.career_action("advance"),"Before first check")
	_reload(sim)
	var remaining: int = sim.career_info().wealth
	_check(sim.next_venture("New idea","voice",false) and sim.rest(),"Second venture settles first check")
	var mid := sim.career_info()
	# $15,000 gross minus carry on $4,999. The second check is already funded.
	_check(mid.wealth==remaining+14000 and mid.lp.holding.paid==14000 and mid.lp.holding.stage==1 and mid.lp.holding.due==2,"Cumulative carry on first distribution")
	_reload(sim)
	_check(sim.rest(),"Settle angel check separately")
	var before: int = sim.career_info().wealth
	_check(sim.rest(),"Settle LP investment")
	var end := sim.career_info()
	_check(end.lp.last.paid==26003 and end.lp.last.net==16002 and end.lp.last.fee==4000,"Final split handles odd check and no duplicate carry")
	_check(end.wealth==before+12003 and not end.lp.holding and end.fund==opening.target,"Second distribution settles only incremental amount to owner")
	_reload(sim)
	_check(sim.rest() and sim.career_info().wealth==end.wealth,"Settlement cannot replay")
	var bad := sim.to_dict()
	bad.career.lp.last.start = bad.career.day
	_check(not sim.restore(bad),"A closed position cannot be in the future")

func _risk() -> void:
	var rules := Config.defaults("career").duplicate(true)
	rules.lp.funds[0].merge({"chance":0,"hold":2,"downside_pct":0},true)
	Config.install({"career":rules},{})
	var sim := _sale()
	var original: int = sim.career_info().wealth
	_check(sim.career_action("lp_commit"),"Accept a risky LP position")
	var saved := sim.to_dict()
	var corrupt := saved.duplicate(true)
	corrupt.career.lp.position.rolls[0] = -1
	_check(not sim.restore(corrupt) and sim.to_dict()==saved,"Reject out-of-range outcomes")
	for patch in [{"seen":0},{"wait":2},{"position":[]},{"position":{"fund":{},"start":1,"series":1}},{"last":{"start":1}}]:
		var invalid := saved.duplicate(true)
		invalid.career.lp.merge(patch,true)
		_check(not sim.restore(invalid) and sim.to_dict()==saved,"Reject malformed LP state atomically")
	Config.reset()
	for i in 2:
		_check(sim.career_action("advance"),"Hold to loss")
		_reload(sim)
	var d := sim.career_info()
	_check(d.lp.last.net==-15000 and d.wealth==original-15000 and not d.lp.last.fee and d.news.contains("lost"),"Complete loss, no manager carry")
	var second := Company.new()
	_check(second.restore(saved) and second.career_action("advance") and second.career_action("advance") and second.career_info()==d,"A reload preserves both outcomes")

func _zip(lp: Dictionary) -> Dictionary:
	var files := {"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),"career.json":JSON.stringify({"lp":lp})}
	return Pack.parse(Pack.Archive.encode(files))

func _rules() -> void:
	var good := _zip({"offer_days":5})
	_check(not good.error and good.sections.career.lp.funds.size()==3 and good.sections.career.lp.offer_days==5,"Partial ZIP patch")
	var sample: Dictionary = Config.defaults("career").lp.funds[0]
	for patch in [{"commitment":0},{"hold":1},{"hold":2.5},{"chance":101},{"name":""},{"manager":""},{"pitch":12},{"upside_pct":100},{"downside_pct":110},{"carry_pct":51},{"instant":true}]:
		_check(not _zip({"funds":[sample.merged(patch,true)]}).error.is_empty(),"Reject LP terms "+str(patch))
	for patch in [{"offer_days":0},{"cooldown":31},{"funds":[sample,sample]},{"funds":"unknown"}]:
		_check(not _zip(patch).error.is_empty(),"Reject LP schedule "+str(patch))
	var disabled := _zip({"funds":[]})
	_check(not disabled.error,"Allow a pack without future LP offers")
	Config.install(disabled.sections,{})
	var sim := _sale()
	_check(not sim.career_info().lp.invite and not sim.career_action("lp_commit"),"Honor disabled invitations")
	Config.reset()

func _ui() -> void:
	var sim := _sale()
	for extent in [Vector2(375,580),Vector2(1120,720)]:
		for tab in ["company","fund","confirm_lp_commit"]:
			var view := View.new()
			view.size = extent
			root.add_child(view)
			view.open(sim,tab,false)
			await process_frame
			await process_frame
			var ids := ["career_lp_commit","career_lp_pass"] if tab=="confirm_lp_commit" else ["tab_confirm_lp_commit"]
			for id in ids:
				var b := view.find_child(id,true,false) as Button
				_check(b and not b.disabled and b.size.y>=44 and b.get_global_rect().end.x<=extent.x,"Reachable LP controls "+id)
			view.free()

func _commands() -> void:
	var game := preload("res://main.tscn").instantiate()
	game.store.file_path = "user://lp-ui-%d.json"%randi()
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	for id in ["new","start","skip"]:
		game._command(id)
	var sim: Company = game.sim
	sim.product = 2
	sim.rating = 95
	sim.published = [[20,30,40,50]]
	sim.customers = 25
	sim.capacity = 500
	sim.milestones = 2
	sim.career.check_buyers(sim)
	for id in ["career","tab_confirm_sell","career_sell","tab_fund"]:
		game._command(id)
	_check(game.saved and sim.career.sold and sim.career_info().lp.invite,"First invitation appears after exit")
	var wealth: int = sim.career_info().wealth
	for id in ["career_lp_commit","career_lp_pass","tab_confirm_lp_commit","back"]:
		game._command(id)
	_check(game._career_tab=="fund" and sim.career_info().lp.invite and sim.career_info().wealth==wealth,"Reject unconfirmed actions and return safely from review")
	for id in ["tab_confirm_lp_commit","career_lp_commit"]:
		game._command(id)
	_check(game.saved and game._career_tab=="fund" and sim.career_info().lp.holding and sim.career_info().wealth==wealth-15000,"Confirm LP commitment from portfolio")
	for id in ["back","continue","slot0"]:
		game._command(id)
	_check(sim.career_info().lp.holding and sim.career_info().wealth==wealth-15000,"Resume career with a signed LP position")
	for day in 10:
		game._command("career_advance")
	for id in ["another","start","skip"]:
		game._command(id)
	_check(game.ui.day_hud.has_node("career") and sim.career_info().lp.invite.name=="Parallax Seed","Surface a new manager's invitation at the next startup")
	wealth = sim.career_info().wealth
	for id in ["career","tab_confirm_lp_commit","career_lp_pass"]:
		game._command(id)
	_check(game.saved and game._career_tab=="fund" and not sim.career_info().lp.invite and sim.career_info().wealth==wealth,"Pass after reviewing the terms without spending")
	var file: String = game.store.file_path
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

func _run() -> void:
	_offer()
	_terms()
	_risk()
	_rules()
	await _ui()
	_commands()
	if not failures:
		print("Passed passive fund invitations, review, risk, two payouts, concurrency, ZIP rules, expiry and save migration.")
	quit(int(failures>0))
