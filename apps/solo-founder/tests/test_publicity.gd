extends SceneTree
## No external accounts. Exercise the exact choices, forecasts and snapshots
## that the career and launch screens share.
const Publicity := preload("res://publicity.gd")
const Config := preload("res://custom_config.gd")
const Company := preload("res://company.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
var failures := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _clone(data: Publicity, day: int) -> Publicity:
	var copy := Publicity.new()
	var state := JSON.parse_string(JSON.stringify(data.to_dict())) as Dictionary
	_check(copy.restore(state,day) and copy.to_dict()==data.to_dict() and copy.info(day)==data.info(day),"Reload the exact audience and feed")
	return copy

func _fit() -> void:
	var audience := Publicity.new()
	var start := audience.info(1)
	_check(start.followers==0 and start.channels.size()==5 and start.angles.size()==3 and not start.recent,"Start small")
	var before := audience.to_dict()
	for channels in [[],["short","short"],["photo","forum","short","work"],["unknown"],[null]]:
		_check(not audience.post(1,"post",channels,"story",90,"App"),"Reject invalid channels")
	_check(not audience.post(1,"post",["short"],"bad",90,"App") and not audience.post(1,"bad",["short"],"demo",90,"App")
		and not audience.post(0,"post",["short"],"demo",90,"App") and audience.to_dict()==before,"Invalid posts never change the save")
	var cold := Publicity.new().post(1,"post",["short"],"demo",70,"App")
	var fit := audience.post(1,"post",["short"],"story",70,"App",false)
	_check(fit.views>cold.views and fit.gained>0 and fit.gained<6 and fit.rows[0].fit,"Stories help the short feed")
	_check(not fit.trials and not audience.pending,"Prelaunch followers without signups")
	_check(not audience.post(1,"post",["work"],"proof",70,"App") and audience.can_post(1,"launch"),"Each kind gets one slot a day")
	var launch := audience.post(1,"launch",["hunt","forum"],"demo",95,"App",true,"  Watch\nthis!  ")
	_check(launch.text=="Watch this!","Store the founder's post on one line")
	var focused := Publicity.new().post(1,"launch",["hunt"],"demo",95,"App")
	_check(launch.trials>0 and launch.trials==audience.pending and launch.rows[0].views<focused.views,"Split effort, bank product trials")
	_check(audience.take_trials()==launch.trials and not audience.take_trials(),"Only settle once")
	var update := audience.post(1,"update",["hunt"],"demo",97,"App")
	_check(update.rows[0].tired and update.rows[0].practice==launch.rows[0].practice,"Two posts on the same day cannot farm practice")
	audience.clear_trials()
	_check(not audience.pending and audience.info(1).followers>0,"A pivot keeps the following")
	launch.rows[0].name = "Outside edit"
	start.channels.clear()
	_check(audience.info(1).recent[1].rows[0].name=="Launch List","Returned snapshots are independent")
	_clone(audience,1)

func _momentum() -> void:
	var consistent := Publicity.new()
	var stale := Publicity.new()
	var spaced := Publicity.new()
	for i in 7:
		var angle := "proof" if i%2==0 else "story"
		var active := consistent.post(i+1,"post",["work"],angle,80,"Wave")
		var repeated := stale.post(i+1,"post",["work"],"proof",80,"Wave")
		var infrequent := spaced.post(1+4*i,"post",["work"],angle,80,"Wave")
		if i==6:
			_check(active.rows[0].streak==7 and active.views>infrequent.views and active.views>repeated.views,"Consistency and varied formats beat long gaps and repeated posts")
	var after: Dictionary = consistent.info(10).channels[3]
	_check(after.streak==0 and after.practice>0 and after.followers>0,"Practice and followers outlast a streak")
	var copy := _clone(consistent,10)
	var a := consistent.post(10,"salon",["work","hunt","forum"],"proof",85,"Dinner",false)
	var b := copy.post(10,"salon",["forum","hunt","work"],"proof",85,"Dinner",false)
	_check(a==b and a.leads and a.attending and not a.trials,"Event attendance, introductions and channel ordering")
	_check(consistent.post(11,"hackathon",["forum"],"proof",80,"Builders").attending>0,"Invite builders")
	_check(consistent.post(12,"podcast",["work"],"proof",95,"Show").leads>0,"Podcast can bring founders")
	_check(consistent.info(12).recent.size()==6 and consistent.info(12).posts==10,"Bounded feed")
	_clone(consistent,12)

func _customization() -> void:
	var defaults := Config.defaults("publicity")
	_check(not Publicity.validate(defaults),"Built-in settings")
	for bad in [{"repost_multiplier":99},{"repost_chance":-1},{"streak_gap":0},{"practice_gain":10.5},
			{"influencers":[]},{"influencers":["a\nb"]},{"crosspost":[4,20]},{"channels":{}},{"lessons":{}},
			{"lessons":defaults.lessons.merged({"demo_day":"Too long".repeat(16)},true)}]:
		_check(not Publicity.validate(defaults.merged(bad,true)).is_empty(),"Reject "+str(bad))
	var rules := defaults.duplicate(true)
	rules.channels.work.name = "Founders club"
	rules.channels.photo.best = "pitch"
	_check(not Publicity.validate(rules).is_empty(),"Only known angles")
	rules.channels.photo.best = "demo"
	rules.influencers = ["Jae Foo"]
	rules.repost_chance = 100
	rules.repost_multiplier = 12
	_check(not Publicity.validate(rules),"Customized defaults")
	Config.install({"publicity":rules},{})
	var network := Publicity.new()
	var first := network.post(1,"post",["work"],"proof",90,"Flow")
	_check(not first.repost and first.rows[0].name=="Founders club","Earn trust before a creator can amplify the work")
	network.post(2,"post",["work"],"demo",90,"Flow")
	var copy := _clone(network,2)
	var wave := network.post(3,"post",["work"],"proof",90,"Flow")
	_check(wave.repost=="Jae Foo" and wave.views>10*first.views and wave==copy.post(3,"post",["work"],"proof",90,"Flow"),"Creator lift is stable on reload")
	Config.reset()
	var changed := _clone(network,3)
	_check(changed.info(3).recent[0].rows[0].name=="Founders club" and changed.info(3).channels[3].name=="Work Circle","Old snapshots keep original network labels")
	var saved := network.to_dict()
	var broken := network.to_dict()
	broken.recent[0].erase("text")
	_check(network.restore(broken,3) and network.to_dict()==saved,"Old feed items can omit text")
	broken.recent[0].text = "x".repeat(281)
	_check(not network.restore(broken,3),"Reject unbounded copy on import")
	broken = network.to_dict()
	broken.recent[0].rows[0].views = -3
	_check(not network.restore(broken,3) and network.to_dict()==saved,"Reject bad rows atomically")
	broken = network.to_dict()
	broken.accounts.work.practice = 101
	_check(not network.restore(broken,3) and not network.restore(saved,2),"Reject malformed or future state")

func _zip() -> void:
	var files := {"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json")}
	var patch := {"channels":{"hunt":{"name":"Showcase","best":"story"}},"repost_chance":0}
	files["publicity.json"] = JSON.stringify(patch)
	var pack := Pack.new()
	var issue := pack.preview(Archive.encode(files))
	_check(not issue,"Import audience settings "+issue)
	if issue:
		return
	pack.accept()
	var report := Publicity.new().post(1,"launch",["hunt"],"story",75,"App")
	_check(report.rows[0].name=="Showcase" and report.rows[0].fit,"Renamed channel now rewards stories")
	var exported := Pack.parse(pack.editable())
	_check(not exported.error and exported.sections.publicity==Config.section("publicity"),"Re-export merged settings")
	Config.reset()
	patch.channels.hunt.name = " "
	files["publicity.json"] = JSON.stringify(patch)
	_check(not Pack.parse(Archive.encode(files)).error.is_empty(),"Reject malformed audience ZIP")

func _limits() -> void:
	var network := Publicity.new()
	for day in range(1,121):
		network.post(day,"post",["photo","short","work"],"story",100,"Long career",true,"","company")
		for kind in Publicity.KINDS:
			var report := network.post(day,kind,["photo","short","work"],"story" if day%2 else "proof",100,"Long career")
			_check(report and report.leads<=3 and report.attending<=50000,"Per-campaign limits")
	_check(network.info(120).followers<=30000000 and network.pending==Publicity.MAX_TRIALS,"Saturate without overflowing daily trial groups")
	for kind in Publicity.KINDS:
		_check(not network.can_post(120,kind),"Occupied same-day slots")
	_clone(network,120)

func _accounts() -> void:
	var network := Publicity.new()
	var solo := network.post(1,"post",["short"],"story",85,"Founder",false)
	var before := network.info(1)
	var legacy := network.to_dict()
	legacy.erase("company")
	legacy.erase("company_start")
	for key in ["account","shared","track"]:
		legacy.recent[0].erase(key)
	_check(network.restore(legacy,1) and network.info(1)==before,"Existing followers and history belong to the founder")
	var brand := network.post(1,"post",["short"],"story",85,"Vista",false,"Preview","company")
	var page := network.info(1,"company")
	_check(brand.gained==solo.gained and not brand.rows[0].tired and page.total_followers==solo.gained+brand.gained,"Company has independent reach and posting slot")
	_check(page.followers==brand.gained and page.recent[0].account=="company" and page.recent[1].account=="founder","One feed identifies both accounts")
	_clone(network,1)
	var saved := network.to_dict()
	for field in [["account","team"],["shared",123],["track","unknown"]]:
		var bad := saved.duplicate(true)
		bad.recent[0][field[0]] = field[1]
		_check(not network.restore(bad,1) and network.to_dict()==saved,"Reject invalid post identity")
	var bad := network.to_dict()
	bad.company.short.followers = -1
	_check(not network.restore(bad,1) and network.to_dict()==saved,"Reject invalid company audience")
	network.next_venture()
	var fresh := network.info(1)
	_check(fresh.founder_followers==solo.gained and not fresh.company_followers and not network.repost_source(""),"Company audience and repost opportunities reset")
	_check(network.can_post(1,"post","company") and not network.can_post(1),"A new company keeps the founder’s daily limit")
	_clone(network,1)

func _company() -> void:
	var sim := Company.new()
	sim.setup("Sam","Vista","ping")
	var opening := sim.appearances.publish(sim,"post",["short"],"story")
	_check(opening.gained>0 and not opening.trials,"Start posting before the product ships")
	sim.drafts = preload("res://tests/test_company.gd").DESIGNS[0].duplicate(true)
	_check(sim.launch(sim.Design.evaluate(sim.drafts,1,sim.track).score) and sim.finish_task() and sim.decide(1),"Release a real sketch")
	var organic: int = sim.night_plan().trials
	var launch := sim.appearances.publish(sim,"launch",["hunt"],"demo")
	_check(launch.trials>0 and sim.night_plan().trials==organic+launch.trials,"Social trials enter the forecast")
	var count: int = sim.night_plan().trials
	_check(sim.restore(JSON.parse_string(JSON.stringify(sim.to_dict()))) and sim.rest(),"Resume and close the day")
	_check(sim.audience.funnel(sim.track)[0].trials==count and sim.publicity.pending==0,"Social signups enter the product funnel once")
	sim.product = 2
	sim.customers = 35
	sim.capacity = 500
	sim.milestones = 2
	sim.career.check_buyers(sim)
	_check(not sim.appearances.publish(sim,"update",["forum"],"proof").is_empty() and sim.publicity.pending>0,"Post a product update")
	_check(sim.career_action("sell") and not sim.publicity.pending,"Sale clears old startup traffic")
	_check(not sim.appearances.publish(sim,"podcast",["work"],"proof").is_empty(),"Post an episode after an exit")
	var profile := sim.publicity.info(sim.career.day)
	_check(sim.next_venture("New Vista","rides",false) and sim.publicity.info(sim.career.day)==profile,"Accounts and podcast follow the founder")
	_check(sim.restore(JSON.parse_string(JSON.stringify(sim.to_dict()))) and sim.publicity.info(sim.career.day)==profile,"New venture keeps the career feed after reload")

func _initialize() -> void:
	_fit()
	_momentum()
	_customization()
	_zip()
	_limits()
	_accounts()
	_company()
	if not failures:
		print("Passed audience growth, post fit, replay safety, creator reposts, event responses, trial banking and customized networks.")
	quit(int(failures>0))
